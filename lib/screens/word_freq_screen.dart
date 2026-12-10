import 'word_flashcard_screen.dart';
import 'dart:convert';

import 'package:flutter/material.dart' hide Text;
import '../core/tr_text.dart';

import '../core/app_prefs.dart';
import '../core/speech_service.dart';
import '../services/script_sync.dart';
import '../core/theme.dart';
import '../services/art_service.dart';
import '../widgets/abstract_glyph.dart';
import '../services/content_sync.dart';
import '../core/embed_env.dart';
import '../services/achievements.dart';

/// 절벽 단어 — 자주 쓰는 낱말 1~1,518위를 절벽구간(L0~L3, 내부 키 R1~R4)별 20어 단원으로, 낱말은 네모 타일로 보여 준다(2026-11-07 공통 개편).
/// 「회화 단어 포함」이면 회화 레마 중 2,000위 밖이고 단어 DB 에 있는 것이 「회화」 구간으로 뒤에 붙는다.
/// 빈도표와 회화 레마 목록은 합치지 않고 화면에서만 잇는다. 자료 = `tools/freq/build_word_freq_vi.py`.
class WordFreqScreen extends StatefulWidget {
  const WordFreqScreen({super.key});

  @override
  State<WordFreqScreen> createState() => _WordFreqScreenState();
}

/// 그리스어 절벽구간 끝 순위(2026-12-03, 모집단 상위 2,500 원형 — 사용자 확정 12-03): L0 41 · L1 253 · L2 824 · L3 1,518(학습 범위 끝). 소수언어라 L4 없음.
/// 자료 = assets/data/cliff/(tools/freq/cliff_el.py, 서버 원고로도 받는다). 모집단을 바꾸면 이 숫자도 함께 바꾼다.
const kCliffs = [41, 253, 824]; // L0 · L1 · L2 끝 순위(L3 = 1,518까지)
const kWordCap = 1518;
const kCapPct = 92.6;
const kUnit = 20;

/// 단계 색 — 앱 톤의 파스텔(바탕) + 같은 계열 진한 글자.
const _regionColors = {
  'R1': AppTheme.langVi,
  'R2': Color(0xFF3B82C4),
  'R3': AppTheme.accent,
  'R4': Color(0xFFD9619B),
  'R5': Color(0xFFD98A2B),
  'C': AppTheme.ink2,
};

/// 화면 이름: 내부 키 R1~R5 → L0·L1·L2·L3·L4.
const kCliffNames = ['L0', 'L1', 'L2', 'L3'];
String cliffLabel(String region) => region.startsWith('R')
    ? kCliffNames[int.parse(region.substring(1)) - 1]
    : region;

String regionOf(int rank) {
  for (var i = 0; i < kCliffs.length; i++) {
    if (rank <= kCliffs[i]) return 'R${i + 1}';
  }
  return 'R${kCliffs.length + 1}';
}

/// 낱말 분야(사용자 2026-12-03 「도메인별로 묶자」) — 자료 assets/data/cliff/domains_el.json(순위 → 분야 키).
const kDomains = <String, (String, String)>{
  'glue': ('🧩', '뼈대 말'),
  'people': ('🙋', '사람·호칭'),
  'time': ('⏰', '시간·수'),
  'talk': ('💬', '말·생각'),
  'feel': ('💗', '마음·성격'),
  'action': ('🏃', '동작'),
  'state': ('✨', '모양·상태'),
  'food': ('🍜', '음식'),
  'place': ('🛵', '장소·이동'),
  'home': ('🏠', '집·생활'),
  'things': ('🛍️', '물건·쇼핑·돈'),
  'body': ('💪', '몸·건강'),
  'work': ('💼', '일·공부'),
  'nature': ('🌿', '자연·날씨'),
  'society': ('🏛️', '사회·세상'),
  'etc': ('🔖', '그 밖의 말'),
};

/// 한 묶음 — 같은 단계·같은 분야의 낱말 20개 안팎.
class CliffUnit {
  final String id, title, emoji, region;
  final List<_Word> words;
  const CliffUnit(this.id, this.title, this.emoji, this.region, this.words);
}

/// 낱말을 단계 → 분야 → 20개 안팎 묶음으로 나눈다. 한 단계에서 6개가 안 되는 분야는 「그 밖의 말」로 모은다.
List<CliffUnit> cliffUnits(List<_Word> words) {
  final out = <CliffUnit>[];
  final regions = <String>[];
  for (final w in words) {
    if (!regions.contains(w.region)) regions.add(w.region);
  }
  for (final r in regions) {
    final inR = words.where((w) => w.region == r).toList();
    final by = <String, List<_Word>>{};
    for (final w in inR) {
      (by[kDomains.containsKey(w.domain) ? w.domain : 'etc'] ??= []).add(w);
    }
    if (r != 'C') {
      for (final k in by.keys.toList()) {
        if (k != 'etc' && by[k]!.length < 6)
          (by['etc'] ??= []).addAll(by.remove(k)!);
      }
    }
    for (final k in kDomains.keys) {
      final list = by[k];
      if (list == null || list.isEmpty) continue;
      list.sort((a, b) => a.rank.compareTo(b.rank));
      final n = (list.length / kUnit).ceil(), per = (list.length / n).ceil();
      for (var i = 0; i < n; i++) {
        final part = list.sublist(
          i * per,
          ((i + 1) * per).clamp(0, list.length),
        );
        if (part.isEmpty) continue;
        final name = r == 'C' ? '회화 단어' : kDomains[k]!.$2;
        out.add(
          CliffUnit(
            '$r-$k-${i + 1}',
            n > 1 ? '${UiLang.tr(name)} ${i + 1}' : UiLang.tr(name),
            r == 'C' ? '💬' : kDomains[k]!.$1,
            r,
            part,
          ),
        );
      }
    }
  }
  return out;
}

Future<List<_Word>> _loadCliffWords() async {
  final cliff =
      ((jsonDecode(await ScriptSync.instance.load('cliff/words_el.json'))
                  as Map<String, dynamic>)['words']
              as List)
          .cast<Map<String, dynamic>>();
  var dom = const <String, dynamic>{};
  try {
    dom =
        (jsonDecode(await ScriptSync.instance.load('cliff/domains_el.json'))
                as Map<String, dynamic>)['domains']
            as Map<String, dynamic>;
  } catch (_) {}
  return [
    for (final w in cliff)
      _Word(
        w['rank'] as int,
        w['word'] as String,
        w['reading'] as String? ?? '',
        w['x'] == null ? (w['ko'] as String? ?? '') : '${UiLang.tr('제외')} · ${UiLang.tr(w['x'] as String)}',
        regionOf(w['rank'] as int),
        excluded: w['x'] != null,
        domain: dom['${w['rank']}'] as String? ?? 'etc',
      ),
  ];
}

/// 절벽 단어 묶음 수(달성률의 전체 수).
Future<int> cliffUnitCount() async =>
    cliffUnits(await _loadCliffWords()).length;

class _Word {
  final int rank;
  final String word, reading, ko, region;
  final bool excluded; // 가르치지 않는 낱말(영어 표기·이름 등) — 지우지 않고 까닭을 적어 보여 준다
  final String domain;
  const _Word(
    this.rank,
    this.word,
    this.reading,
    this.ko,
    this.region, {
    this.excluded = false,
    this.domain = 'etc',
  });
}

class _WordFreqScreenState extends State<WordFreqScreen> {
  List<_Word> _words = const [], _conv = const [];
  bool _loading = true, _withConv = false;
  String _filter = 'ALL';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<List<Map<String, dynamic>>> _read(String name) async {
    final j =
        jsonDecode(await loadAssetString('assets/data/freq/$name.json'))
            as Map<String, dynamic>;
    return (j['words'] as List).cast<Map<String, dynamic>>();
  }

  Future<void> _load() async {
    final words = await _loadCliffWords();
    final raw = await _read('conv_words_el');
    final conv = [
      for (var i = 0; i < raw.length; i++)
        _Word(
          i + 1,
          raw[i]['word'] as String,
          raw[i]['reading'] as String,
          raw[i]['ko'] as String,
          'C',
        ),
    ];
    if (!mounted) return;
    setState(() {
      _words = words;
      _conv = conv;
      _loading = false;
    });
  }

  Map<String, String> get _chips {
    var prev = 0;
    final m = <String, String>{'ALL': '전체'};
    for (var i = 0; i < kCliffs.length; i++) {
      m['R${i + 1}'] = '${kCliffNames[i]} · ${prev + 1}-${kCliffs[i]}';
      prev = kCliffs[i];
    }
    m['R${kCliffs.length + 1}'] =
        '${kCliffNames[kCliffs.length]} · ${prev + 1}-$kWordCap';
    if (_withConv) m['C'] = '회화';
    return m;
  }

  void _mode(bool conv) => setState(() {
    _withConv = conv;
    if (!conv && _filter == 'C') _filter = 'ALL';
  });

  @override
  Widget build(BuildContext context) {
    final pool = _withConv ? [..._words, ..._conv] : _words;
    final shown = _filter == 'ALL'
        ? pool
        : pool.where((w) => w.region == _filter).toList();
    final chips = _chips;
    final units = cliffUnits(shown);
    return Scaffold(
      backgroundColor: AppTheme.washed,
      appBar: AppBar(
        backgroundColor: AppTheme.washed,
        foregroundColor: AppTheme.ink,
        elevation: 0,
        actions: [
          ValueListenableBuilder<bool>(
            valueListenable: AppPrefs.showRead,
            builder: (context, on, _) => TextButton(
              onPressed: AppPrefs.toggleShowRead,
              child: Text(
                '독음',
                style: TextStyle(
                  color: on ? AppTheme.accent : AppTheme.muted,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
        title: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '절벽 단어',
              style: TextStyle(
                color: AppTheme.ink,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            SizedBox(height: 2),
            Text(
              '자주 쓰는 낱말 1,518위까지 · 분야별 묶음 · 묶음마다 플래시카드',
              style: TextStyle(color: AppTheme.muted, fontSize: 10.5),
            ),
          ],
        ),
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.accent),
            )
          : Column(
              children: [
                if (_conv.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
                    child: Row(
                      children: [
                        _ModeButton(
                          label: UiLang.tr('절벽구간 단어만'),
                          selected: !_withConv,
                          onTap: () => _mode(false),
                        ),
                        const SizedBox(width: 8),
                        _ModeButton(
                          label: '회화 단어 포함 (+${_conv.length})',
                          selected: _withConv,
                          onTap: () => _mode(true),
                        ),
                      ],
                    ),
                  ),
                SizedBox(
                  height: 32,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    children: [
                      for (final e in chips.entries)
                        _Chip(
                          label: e.value,
                          color: _regionColors[e.key] ?? AppTheme.ink,
                          selected: _filter == e.key,
                          onTap: () => setState(() => _filter = e.key),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Expanded(
                  child: ListView.builder(
                    padding: EdgeInsets.fromLTRB(
                      12,
                      4,
                      12,
                      16 + MediaQuery.paddingOf(context).bottom,
                    ),
                    itemCount: units.length,
                    itemBuilder: (context, i) {
                      final u = units[i];
                      final head = i == 0 || units[i - 1].region != u.region;
                      if (!head) return _UnitRow(index: i + 1, unit: u);
                      final inR = shown
                          .where((w) => w.region == u.region)
                          .toList();
                      final color = _regionColors[u.region] ?? AppTheme.ink;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: EdgeInsets.fromLTRB(
                              4,
                              i == 0 ? 4 : 16,
                              4,
                              8,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: color.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    u.region == 'C'
                                        ? '회화'
                                        : cliffLabel(u.region),
                                    style: TextStyle(
                                      color: color,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  u.region == 'C'
                                      ? '${inR.length}낱말'
                                      : '${inR.first.rank}~${inR.last.rank}위 · ${inR.length}낱말',
                                  style: const TextStyle(
                                    color: AppTheme.muted,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          _UnitRow(index: i + 1, unit: u),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }
}

class _ModeButton extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _ModeButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Expanded(
    child: GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppTheme.purple : AppTheme.paper,
          border: Border.all(color: selected ? AppTheme.accent : AppTheme.line),
          borderRadius: BorderRadius.circular(AppTheme.rMd),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? AppTheme.accentInk : AppTheme.ink,
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    ),
  );
}

class _Chip extends StatelessWidget {
  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onTap;
  const _Chip({
    required this.label,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.14) : AppTheme.card,
          border: Border.all(
            color: selected ? color : Colors.transparent,
            width: 1.2,
          ),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? color : AppTheme.ink2,
            fontSize: 12,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w700,
          ),
        ),
      ),
    ),
  );
}

/// 묶음 목록의 한 줄 — 누르면 그 묶음(20어) 화면으로.
class _UnitRow extends StatelessWidget {
  final int index;
  final CliffUnit unit;
  const _UnitRow({required this.index, required this.unit});

  @override
  Widget build(BuildContext context) {
    final words = unit.words;
    final color = _regionColors[unit.region] ?? AppTheme.ink;
    final teach = words.where((w) => !w.excluded).toList();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: AppTheme.paper,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppTheme.line),
        ),
        child: FutureBuilder<Set<String>>(
          future: Achieve.marks('cliff_unit'),
          builder: (context, snap) {
            final done = snap.data?.contains(unit.id) ?? false;
            return ListTile(
              key: ValueKey('cliff-unit-$index'),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              leading: Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(unit.emoji, style: const TextStyle(fontSize: 22)),
              ),
              title: Row(
                children: [
                  Flexible(
                    child: Text(
                      unit.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppTheme.ink,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '${teach.length}낱말',
                    style: const TextStyle(
                      color: AppTheme.muted,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              subtitle: Text(
                teach.take(6).map((w) => w.word).join(' · '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: AppTheme.ink2, fontSize: 12.5),
              ),
              trailing: Icon(
                done ? Icons.check_circle_rounded : Icons.chevron_right,
                color: done ? AppTheme.langVi : AppTheme.muted,
              ),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => _UnitScreen(unit: unit)),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// 한 묶음(20어) 화면 — 낱말 격자, 아래에 플래시카드.
class _UnitScreen extends StatelessWidget {
  final CliffUnit unit;
  const _UnitScreen({required this.unit});

  @override
  Widget build(BuildContext context) {
    final words = unit.words;
    final teach = words.where((w) => !w.excluded).toList();
    return Scaffold(
      backgroundColor: AppTheme.washed,
      appBar: AppBar(
        backgroundColor: AppTheme.washed,
        foregroundColor: AppTheme.ink,
        elevation: 0,
        title: Text(
          '${unit.emoji} ${cliffLabel(unit.region)} · ${unit.title}',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
        children: [_Unit(unit: unit)],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
          child: SizedBox(
            height: 50,
            child: FilledButton.icon(
              key: const ValueKey('cliff-flash'),
              icon: const Icon(Icons.style, size: 18),
              label: Text('플래시카드 ${teach.length}낱말'),
              onPressed: teach.isEmpty
                  ? null
                  : () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => WordFlashcardScreen(
                          title: '${unit.title} 플래시카드',
                          achId: unit.id,
                          cards: [
                            for (final w in teach)
                              WordCard(w.word, w.reading, w.ko),
                          ],
                        ),
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 한 단원 = 20어. 머리줄 + 네모 타일 격자.
class _Unit extends StatelessWidget {
  final CliffUnit unit;
  const _Unit({required this.unit});

  @override
  Widget build(BuildContext context) {
    final words = unit.words;
    final a = words.first;
    final conv = a.region == 'C';
    final color = _regionColors[a.region] ?? AppTheme.ink;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(2, 6, 2, 6),
            child: Row(
              children: [
                Text(
                  unit.title,
                  style: const TextStyle(
                    color: AppTheme.ink,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${words.length}낱말',
                  style: const TextStyle(color: AppTheme.muted, fontSize: 11),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(AppTheme.rSm),
                  ),
                  child: Text(
                    conv ? '회화' : cliffLabel(a.region),
                    style: TextStyle(
                      color: color,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
          _CardGrid(words: words),
        ],
      ),
    );
  }
}

/// 다른 화면(부록 수능 어휘 등)에서 쓰는 단어 카드 격자 — 그림 있는 낱말은 큰 그림 카드, 없으면 낮은 카드. (낱말, 독음, 뜻)
class WordCardGrid extends StatelessWidget {
  final List<(String, String, String)> words;
  const WordCardGrid({super.key, required this.words});

  @override
  Widget build(BuildContext context) => _CardGrid(
    words: [for (final w in words) _Word(0, w.$1, w.$2, w.$3, 'X')],
  );
}

/// 단어 카드 묶음(일본어앱 단어장과 같은 꼴, 사용자 지시 2026-11-25 「그림을 더 크게」) —
/// 그림 있는 낱말은 큰 그림 카드 격자, 그림 없는 낱말은 그 아래 낮은 카드 격자(큰 빈칸을 남기지 않는다).
class _CardGrid extends StatefulWidget {
  final List<_Word> words;
  const _CardGrid({required this.words});

  static const picGrid = SliverGridDelegateWithMaxCrossAxisExtent(
    maxCrossAxisExtent: 210,
    mainAxisSpacing: 10,
    crossAxisSpacing: 10,
    childAspectRatio: 0.74,
  );
  static const plainGrid = SliverGridDelegateWithMaxCrossAxisExtent(
    maxCrossAxisExtent: 210,
    mainAxisSpacing: 8,
    crossAxisSpacing: 10,
    mainAxisExtent: 80,
  );

  @override
  State<_CardGrid> createState() => _CardGridState();
}

class _CardGridState extends State<_CardGrid> {
  List<String?>? _urls;
  int _gen = 0;

  @override
  void initState() {
    super.initState();
    _resolve();
  }

  @override
  void didUpdateWidget(_CardGrid old) {
    super.didUpdateWidget(old);
    final same =
        old.words.length == widget.words.length &&
        [
          for (var i = 0; i < old.words.length; i++)
            old.words[i].word == widget.words[i].word,
        ].every((x) => x);
    if (!same) _resolve();
  }

  Future<void> _resolve() async {
    final gen = ++_gen;
    await AbstractGlyphs.instance.ensureLoaded();
    final urls = await Future.wait(
      widget.words.map((w) => ArtService.instance.urlFor(w.word)),
    );
    if (mounted && gen == _gen) setState(() => _urls = urls);
  }

  @override
  Widget build(BuildContext context) {
    final urls = _urls, words = widget.words;
    if (urls == null || urls.length != words.length)
      return const SizedBox(height: 74);
    // 그림이 없어도 선·화살표 도식이 있는 추상어는 그림 카드로
    bool big(int i) =>
        urls[i] != null || AbstractGlyphs.instance.has(words[i].word);
    final pic = [
      for (var i = 0; i < words.length; i++)
        if (big(i)) i,
    ];
    final plain = [
      for (var i = 0; i < words.length; i++)
        if (!big(i)) i,
    ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (pic.isNotEmpty)
          GridView.builder(
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: _CardGrid.picGrid,
            itemCount: pic.length,
            itemBuilder: (context, i) =>
                _Tile(w: words[pic[i]], url: urls[pic[i]]),
          ),
        if (pic.isNotEmpty && plain.isNotEmpty) const SizedBox(height: 10),
        if (plain.isNotEmpty)
          GridView.builder(
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: _CardGrid.plainGrid,
            itemCount: plain.length,
            itemBuilder: (context, i) => _Tile(w: words[plain[i]], url: null),
          ),
      ],
    );
  }
}

/// 단어 카드: 그림이 있으면 위에 큰 그림(순위 배지) + 아래 낱말·독음·뜻, 없으면 낮은 카드. 탭하면 발음.
class _Tile extends StatelessWidget {
  final _Word w;
  final String? url;
  const _Tile({required this.w, required this.url});

  @override
  Widget build(BuildContext context) {
    final color = _regionColors[w.region] ?? AppTheme.ink;
    // 순위 번호는 오른쪽 아래에 옅게(사용자 지시 2026-11-25 — 번호보다 낱말·독음이 먼저 보이게)
    final badge = Text(
      w.region == 'C' ? '회화' : (w.rank > 0 ? '#${w.rank}' : ''),
      style: TextStyle(
        fontSize: 9.5,
        fontWeight: FontWeight.w700,
        color: color.withValues(alpha: 0.45),
      ),
    );
    final reading = ValueListenableBuilder<bool>(
      valueListenable: AppPrefs.showRead,
      builder: (context, on, _) => on && w.reading.isNotEmpty
          ? Text(
              w.reading,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppTheme.accentInk,
              ),
            )
          : const SizedBox.shrink(),
    );
    Widget word(double size) => FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Text(
        w.word,
        style: TextStyle(
          fontSize: size,
          fontWeight: FontWeight.w800,
          color: w.excluded ? AppTheme.muted : AppTheme.ink,
        ),
      ),
    );
    final gloss = Text(
      w.ko,
      maxLines: url == null && !AbstractGlyphs.instance.has(w.word) ? 1 : 2,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: w.excluded ? 11.5 : 13,
        fontWeight: FontWeight.w700,
        color: w.excluded ? AppTheme.muted : AppTheme.ink2,
        height: 1.3,
      ),
    );
    // 추상어는 점토 그림이 연결돼 있어도 선·화살표 도식을 먼저 쓴다(사용자 지시 2026-11-25)
    final glyph = AbstractGlyphs.instance.of(w.word);
    final u = glyph == null ? url : null;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppTheme.paper,
        border: Border.all(color: AppTheme.line),
        borderRadius: BorderRadius.circular(AppTheme.rLg),
        boxShadow: AppTheme.shadow,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => SpeechService.instance.speak(w.word),
          child: u == null && glyph == null
              ? Padding(
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [word(19), reading, gloss],
                        ),
                      ),
                      const SizedBox(width: 6),
                      Align(alignment: Alignment.bottomRight, child: badge),
                    ],
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          if (u == null)
                            AbstractGlyph(shapes: glyph!)
                          else
                            Image(
                              image: artProvider(u),
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Container(
                                color: AppTheme.card,
                                alignment: Alignment.center,
                                child: word(30),
                              ),
                            ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(10, 7, 10, 7),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          word(19),
                          reading,
                          const SizedBox(height: 2),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Expanded(child: gloss),
                              const SizedBox(width: 4),
                              badge,
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

/// 절벽 단어의 「제외」 이유(cliff/words_el.json 의 x) — 화면 문구 번역에 실리도록 여기 적어 둔다(extract_ui 가 뽑는다).
// ignore: unused_element
const _excludeReasons = ['제외', '12세 기준(폭력·술·성)', '12세 기준(욕설)', '자막 제작 표시', '잘못 붙은 조각', '줄임 표기'];
