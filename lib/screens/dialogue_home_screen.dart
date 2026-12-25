import 'dart:convert';
import 'package:flutter/material.dart' hide Text;
import '../core/tr_text.dart';

import '../account/locks.dart';
import '../core/app_prefs.dart';
import '../core/ui_lang.dart';
import '../core/pane.dart';
import '../core/platform.dart';
import '../core/theme.dart';
import '../data/models/dialogue.dart';
import '../data/repositories/dialogue_repository.dart';
import '../data/repositories/scene_card_repository.dart';
import '../widgets/dialect_toggle.dart';
import '../widgets/today_cut.dart';
import 'custom_script_screen.dart' show kCustomScriptLive, CustomScriptEntryCard;
import '../services/script_sync.dart';
import 'episode_screen.dart';
import 'scene_flashcard_screen.dart';

/// 회화 — 단계(L1~L4) → 주제(도메인) → 편. 단계는 절벽구간(2026-12-02 확정)이고 편 파일의 `cliff` 로 나뉜다.
/// L1 챗으로 갈 수 있는 교두보 · L2 친구를 만들 수 있는 교두보 · L3 일상 회화 가능 · L4 원하는 분야의 이야기 가능.
/// 옛 묶음(챗 대화 50편·플러팅 팩·문장 카드)은 따로 메뉴를 두지 않고 L2 의 주제 목록 안에 끼운다.
class DialogueLevel {
  final String code, title, sub, emoji;
  final DialogueRepository repo;
  const DialogueLevel(this.code, this.title, this.sub, this.emoji, this.repo);

  /// 옛 묶음을 함께 보여 주는 단계.
  bool get withLegacy => code == 'L2';

  /// 이 단계의 지도에 보일 회화 묶음(지도 자료 map_places.json 의 저장소 키).
  Set<String> get mapRepos => withLegacy ? const {'new', 'flirt', 'r1', 'r2'} : const {'new'};

  static final all = [
    DialogueLevel('L1', 'L1 · 챗으로 갈 수 있는 교두보', '짧은 채팅 · 한 편 8줄', '🌱', DialogueRepository.fresh),
    DialogueLevel('L2', 'L2 · 친구를 만들 수 있는 교두보', '친구와의 긴 대화', '💬', DialogueRepository.fresh),
    DialogueLevel('L3', 'L3 · 일상 회화 가능', '카페·가게·길·회사의 장면 회화', '☕', DialogueRepository.fresh),
  ];
}

/// 주제 다섯 개(사용자 2026-12-02 「우리가 먼저 정한 5개 도메인으로 주제목록」): 여행 · 생활 · 연애 · 친구·문화 · 일·공부.
/// 편의 주제 = 편 파일 폴더 이름(옛 챗 대화는 topic)이고, 여기서 다섯 주제 가운데 하나로 묶는다.
/// 기본값은 아래 표, 서버 원고 `cliff/levels_el.json` 의 `domains` 가 있으면 그것을 쓴다(새 빌드 없이 이름·순서·묶음을 바꿈).
class Domains {
  static List<String> order = ['travel', 'life', 'love', 'friends', 'work'];
  static Map<String, String> label = {'travel': '여행', 'life': '생활', 'love': '연애', 'friends': '친구·문화', 'work': '일·공부'};
  static Map<String, String> emoji = {'travel': '🛵', 'life': '🏠', 'love': '💗', 'friends': '☕', 'work': '💼'};
  static Map<String, String> merge = {
    'culture': 'friends', 'chat': 'friends', 'study': 'work',
    '언어교류앱': 'friends', '채팅': 'friends', '약속': 'love', '직장': 'work',
  };
  static bool _loaded = false;

  /// 서버 원고가 새로 들어오면 다시 읽는다.
  static void clear() => _loaded = false;

  static String of(String raw) => merge[raw] ?? raw;

  static Future<void> ensure() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final j = (jsonDecode(await ScriptSync.instance.load('cliff/levels_el.json')) as Map<String, dynamic>)['domains'] as Map<String, dynamic>?;
      if (j == null) return;
      final list = (j['list'] as List).cast<Map<String, dynamic>>();
      order = [for (final d in list) d['key'] as String];
      label = {for (final d in list) d['key'] as String: d['label'] as String};
      emoji = {for (final d in list) d['key'] as String: d['emoji'] as String? ?? '💬'};
      merge = {for (final e in (j['merge'] as Map<String, dynamic>).entries) e.key: e.value as String};
    } catch (_) {}
  }
}

/// 주제 목록 한 줄 — 회화 편이거나, 사이에 낀 문장 카드 묶음.
class DomainItem {
  final Dialogue? dialogue;
  final DialogueRepository? repo;
  final String? cardCat, cardLabel, cardEmoji; // 문장 카드 묶음(카테고리)
  final int cardCount;
  const DomainItem.episode(Dialogue d, DialogueRepository r)
      : dialogue = d,
        repo = r,
        cardCat = null,
        cardLabel = null,
        cardEmoji = null,
        cardCount = 0;
  const DomainItem.cards(String cat, String label, String emoji, int count)
      : dialogue = null,
        repo = null,
        cardCat = cat,
        cardLabel = label,
        cardEmoji = emoji,
        cardCount = count;
}

/// 문장 카드 카테고리가 끼어드는 주제.
const _cardDomain = {'cafe': 'friends', 'pub': 'friends', 'club': 'culture', 'praise': 'love', 'date': 'love'};

/// 본편 [base] 사이사이에 [extra] 를 고르게 끼운다(본편 [every] 편마다 하나, 남으면 끝에).
List<DomainItem> interleave(List<DomainItem> base, List<DomainItem> extra, {int every = 4}) {
  if (extra.isEmpty) return base;
  final out = <DomainItem>[];
  var k = 0;
  for (var i = 0; i < base.length; i++) {
    out.add(base[i]);
    if ((i + 1) % every == 0 && k < extra.length) out.add(extra[k++]);
  }
  out.addAll(extra.skip(k));
  return out;
}

/// 레벨의 주제 → 줄 목록. 방언을 바꾸면 다시 읽는다.
Future<Map<String, List<DomainItem>>> loadDomains(DialogueLevel lv) async {
  await Domains.ensure();
  final list = (await lv.repo.load()).where((d) => d.cliff == lv.code);
  final by = <String, List<DomainItem>>{};
  for (final d in list) {
    final key = d.essential ? kEssential : Domains.of(d.domain.isNotEmpty ? d.domain : d.topic);
    by.putIfAbsent(key, () => []).add(DomainItem.episode(d, lv.repo));
  }
  if (lv.withLegacy) {
    try {
      for (final d in await DialogueRepository.r2.load()) {
        by.putIfAbsent(Domains.of(d.topic), () => []).add(DomainItem.episode(d, DialogueRepository.r2));
      }
    } catch (_) {}
    final extra = <String, List<DomainItem>>{};
    try {
      for (final d in await DialogueRepository.flirt.load()) {
        extra.putIfAbsent('love', () => []).add(DomainItem.episode(d, DialogueRepository.flirt));
      }
    } catch (_) {}
    try {
      final deck = await SceneCardRepository.instance.load();
      for (final c in deck.cats) {
        final n = deck.cards.where((x) => x.cat == c.key).length;
        final raw = _cardDomain[c.key];
        if (n == 0 || raw == null) continue;
        final dom = Domains.of(raw);
        extra.putIfAbsent(dom, () => []).add(DomainItem.cards(c.key, c.label, c.emoji, n));
      }
    } catch (_) {}
    for (final e in extra.entries) {
      by[e.key] = interleave(by[e.key] ?? const [], e.value);
    }
  }
  final keys = by.keys.toList()
    ..sort((a, b) {
      if (a == kEssential || b == kEssential) return a == kEssential ? (b == kEssential ? 0 : -1) : 1; // 필수 회화는 늘 맨 위
      final ia = Domains.order.indexOf(a), ib = Domains.order.indexOf(b);
      if (ia >= 0 || ib >= 0) return (ia < 0 ? 99 : ia).compareTo(ib < 0 ? 99 : ib);
      return by[b]!.length.compareTo(by[a]!.length);
    });
  return {for (final k in keys) k: by[k]!};
}

/// 「토크버스 필수 회화」 묶음의 주제 키 — 편 파일에 series 가 있는 편이 모인다(vi·ko 와 같은 이름).
const kEssential = 'essential';

String domainLabel(String key) => key == kEssential ? '토크버스 필수 회화' : Domains.label[key] ?? key;
String domainEmoji(String key) => key == kEssential ? '⭐' : Domains.emoji[key] ?? '💬';

/// 필수 회화 편 카드의 붉은 뱃지.
class EssentialBadge extends StatelessWidget {
  const EssentialBadge({super.key});
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 3),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
        decoration: BoxDecoration(color: const Color(0xFFD64545), borderRadius: BorderRadius.circular(6)),
        child: const Text('★ 필수', style: TextStyle(color: Colors.white, fontSize: 10.5, fontWeight: FontWeight.w800)),
      );
}

AppBar _bar(BuildContext context, String title, {String? sub}) => AppBar(
      backgroundColor: AppTheme.washed,
      foregroundColor: AppTheme.ink,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      titleSpacing: 0,
      title: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Text(title, style: const TextStyle(color: AppTheme.ink, fontSize: 17, fontWeight: FontWeight.w800, letterSpacing: -0.4)),
        if (sub != null) Text(sub, style: const TextStyle(color: AppTheme.muted, fontSize: 11)),
      ]),
      actions: const [Padding(padding: EdgeInsets.only(right: 14), child: Center(child: DialectToggle()))],
    );

BoxDecoration _card() => BoxDecoration(
      color: AppTheme.paper,
      borderRadius: BorderRadius.circular(AppTheme.rLg),
      border: Border.all(color: AppTheme.line),
      boxShadow: AppTheme.shadow,
    );

/// 회화 첫 화면 — 「오늘의 컷」 + 레벨 목록. 주제는 레벨을 눌러 들어가야 나온다.
class DialogueHomeScreen extends StatelessWidget {
  const DialogueHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.washed,
      appBar: _bar(context, '회화'),
      body: ListenableBuilder(
        listenable: DialogueRepository.changes,
        builder: (context, _) => ListView(
          padding: EdgeInsets.fromLTRB(16, 8, 16, 24 + bottomInset(context)),
          children: [
            const TodayCut(),
            const SizedBox(height: 12),
            if (kCustomScriptLive) ...[const CustomScriptEntryCard(), const SizedBox(height: 12)],
            for (final lv in DialogueLevel.all) _LevelRow(key: ValueKey('${lv.code}:${AppPrefs.regionKey}'), level: lv),
          ],
        ),
      ),
    );
  }
}

class _LevelRow extends StatelessWidget {
  final DialogueLevel level;
  const _LevelRow({super.key, required this.level});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, List<DomainItem>>>(
      future: loadDomains(level),
      builder: (context, snap) {
        final by = snap.data;
        final n = by == null ? 0 : by.values.fold<int>(0, (a, l) => a + l.where((x) => x.dialogue != null).length);
        if (by != null && n == 0) return const SizedBox.shrink(); // 편이 없는 레벨은 보이지 않는다
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Container(
            decoration: _card(),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                key: ValueKey('dlg-level-${level.code}'),
                borderRadius: BorderRadius.circular(AppTheme.rLg),
                onTap: by == null ? null : () => openPane(context, (_) => DialogueLevelScreen(level: level)),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 14, 10, 14),
                  child: Row(children: [
                    Container(
                      width: 46,
                      height: 46,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: AppTheme.green, borderRadius: BorderRadius.circular(12)),
                      child: Text(level.emoji, style: const TextStyle(fontSize: 24)),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(level.title, style: const TextStyle(color: AppTheme.ink, fontSize: 16, fontWeight: FontWeight.w800, letterSpacing: -0.3)),
                        const SizedBox(height: 2),
                        Text(level.sub, style: const TextStyle(color: AppTheme.muted, fontSize: 12)),
                        const SizedBox(height: 2),
                        Text(by == null ? ' ' : '주제 ${by.length}개 · $n편', style: const TextStyle(color: AppTheme.langVi, fontSize: 12, fontWeight: FontWeight.w700)),
                      ]),
                    ),
                    const Icon(Icons.chevron_right_rounded, color: AppTheme.muted) /* 단계마다 무료 편이 있어 단계에는 자물쇠를 달지 않는다 — 편마다 표시 */,
                  ]),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// 레벨 안 — 주제(도메인) 목록.
class DialogueLevelScreen extends StatelessWidget {
  final DialogueLevel level;
  const DialogueLevelScreen({super.key, required this.level});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.washed,
      appBar: _bar(context, level.title, sub: level.sub),
      body: ListenableBuilder(
        listenable: DialogueRepository.changes,
        builder: (context, _) => FutureBuilder<Map<String, List<DomainItem>>>(
          key: ValueKey(AppPrefs.regionKey),
          future: loadDomains(level),
          builder: (context, snap) {
            final by = snap.data;
            if (by == null) return const Center(child: CircularProgressIndicator());
            return ValueListenableBuilder<Set<String>>(
              valueListenable: AppPrefs.doneEpisodes,
              builder: (context, done, _) => ListView(
                padding: EdgeInsets.fromLTRB(16, 8, 16, 24 + bottomInset(context)),
                children: [
                  if (!AppPrefs.isSouth && level.repo.northMissing)
                    const Padding(
                      padding: EdgeInsets.fromLTRB(4, 0, 4, 8),
                      child: Text('이 레벨은 남부판만 있어요.', style: TextStyle(color: AppTheme.muted, fontSize: 12)),
                    ),
                  // 레벨에 들어오면 먼저 동네 지도 — 장소 핀 = 주제(사용자 지시 2026-11-25 「레벨에 들어가면 도메인 지도가 나와야 해」)
                  // 그리스어: 동네 지도 자료가 없다(베트남어 지도 그림) — 지도 없이 주제 목록만(12-08).
                  const Padding(
                    padding: EdgeInsets.fromLTRB(4, 18, 4, 8),
                    child: Text('주제 목록으로 보기', style: TextStyle(color: AppTheme.muted, fontSize: 12.5, fontWeight: FontWeight.w700, letterSpacing: 0.5)),
                  ),
                  for (final e in by.entries)
                    _DomainRow(
                      domain: e.key,
                      items: e.value,
                      done: e.value.where((x) => x.dialogue != null && done.contains('${x.repo!.key}:${x.dialogue!.ref}')).length,
                      onTap: () => openPane(context, (_) => DialogueDomainScreen(level: level, domain: e.key)),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _DomainRow extends StatelessWidget {
  final String domain;
  final List<DomainItem> items;
  final int done;
  final VoidCallback onTap;
  const _DomainRow({required this.domain, required this.items, required this.done, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final eps = items.where((x) => x.dialogue != null).length;
    final cards = items.where((x) => x.dialogue == null).fold<int>(0, (a, x) => a + x.cardCount);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        decoration: _card(),
        child: Material(
          color: Colors.transparent,
          child: ListTile(
            key: ValueKey('dlg-domain-$domain'),
            onTap: onTap,
            leading: Text(domainEmoji(domain), style: const TextStyle(fontSize: 26)),
            title: Text(domainLabel(domain), style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: AppTheme.ink)),
            subtitle: Text('$eps편${cards > 0 ? ' · 문장 카드 $cards' : ''}${done > 0 ? ' · 들은 편 $done' : ''}', style: const TextStyle(fontSize: 12, color: AppTheme.muted)),
            trailing: const Icon(Icons.chevron_right_rounded, color: AppTheme.muted),
          ),
        ),
      ),
    );
  }
}

/// 주제의 편 목록 — 회화 편 사이사이에 플러팅 편·문장 카드 묶음이 낀다.
class DialogueDomainScreen extends StatelessWidget {
  final DialogueLevel level;
  final String domain;
  const DialogueDomainScreen({super.key, required this.level, required this.domain});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.washed,
      appBar: _bar(context, '${domainEmoji(domain)} ${domainLabel(domain)}'.trim(), sub: level.title),
      body: ListenableBuilder(
        listenable: DialogueRepository.changes,
        builder: (context, _) => FutureBuilder<Map<String, List<DomainItem>>>(
          key: ValueKey(AppPrefs.regionKey),
          future: loadDomains(level),
          builder: (context, snap) {
            final by = snap.data;
            if (by == null) return const Center(child: CircularProgressIndicator());
            final items = by[domain] ?? const <DomainItem>[];
            return ValueListenableBuilder<Set<String>>(
              valueListenable: AppPrefs.doneEpisodes,
              builder: (context, done, _) => ListView.separated(
                padding: EdgeInsets.fromLTRB(16, 8, 16, 24 + bottomInset(context)),
                itemCount: items.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, i) {
                  final it = items[i];
                  final d = it.dialogue;
                  if (d == null) return _cardsRow(context, it);
                  final repo = it.repo!;
                  final isDone = done.contains('${repo.key}:${d.ref}');
                  return Container(
                    decoration: _card(),
                    child: Material(
                      color: Colors.transparent,
                      child: ListTile(
                        // 편 화면 = 만화책 읽기형 리더 — 전체 화면
                        onTap: () => openFull(context, (_) => EpisodeScreen(dialogue: d, repository: repo, emoji: TodayCut.emojiOf(repo))),
                        leading: Text(TodayCut.emojiOf(repo), style: const TextStyle(fontSize: 22)),
                        title: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                          if (d.essential) const EssentialBadge(),
                          Text(d.title, maxLines: d.essential ? 2 : 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppTheme.ink)),
                        ]),
                        subtitle: Text(AppPrefs.fill(UiLang.tr(d.scene.isNotEmpty ? d.scene : d.lines.first.vi), hangul: true),
                            maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, color: AppTheme.muted, height: 1.3)),
                        trailing: Locks.episode(repo, d)
                            ? const Icon(Icons.lock_rounded, color: AppTheme.muted)
                            : isDone
                                ? const Icon(Icons.check_circle_rounded, color: AppTheme.langVi)
                                : Text('${d.lines.length}줄', style: const TextStyle(fontSize: 11, color: AppTheme.muted)),
                      ),
                    ),
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _cardsRow(BuildContext context, DomainItem it) => Container(
        decoration: BoxDecoration(color: AppTheme.card, borderRadius: BorderRadius.circular(AppTheme.rLg), border: Border.all(color: AppTheme.line)),
        child: Material(
          color: Colors.transparent,
          child: ListTile(
            onTap: () => openFull(context, (_) => SceneFlashcardScreen(initialCat: it.cardCat!)),
            leading: Text(it.cardEmoji ?? '🗂️', style: const TextStyle(fontSize: 22)),
            title: Text('${it.cardLabel} 문장 카드', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppTheme.ink)),
            subtitle: Text('자주 쓰는 ${it.cardCount}문장 · 한글 보고 말하기', style: const TextStyle(fontSize: 11.5, color: AppTheme.muted)),
            trailing: const Icon(Icons.style_outlined, color: AppTheme.muted),
          ),
        ),
      );
}
