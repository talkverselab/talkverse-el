import 'dart:convert';

import 'package:flutter/material.dart' hide Text;
import '../core/tr_text.dart';

import '../account/entitlement.dart';
import '../account/locks.dart';
import '../core/theme.dart';
import '../services/script_sync.dart';
import 'opi_practice_screen.dart';
import 'word_flashcard_screen.dart';
import 'word_freq_screen.dart' show WordCardGrid;

/// 부록 — 정규과정 밖의 자료 모음(사용자 2026-12-03 「부록 메뉴 하나 만들어서 거기 넣어줘」).
/// 첫 자료: 수능 베트남어 기본 어휘(교육부 고시 교육과정 [별책 16] 기본 어휘표의 표제어. 뜻·독음은 이 앱에서 붙였다).
class AppendixScreen extends StatelessWidget {
  const AppendixScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppTheme.washed,
        appBar: AppBar(title: const Text('부록')),
        body: ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 24), children: [
          _tile(context, '📝', '수능 베트남어 기본 어휘', '교육과정 기본 어휘표 · 2028학년도부터 856낱말 · 2027학년도까지 828낱말',
              const ValueKey('appendix-csat'), (_) => const CsatWordsScreen()),
        ]),
      );

  Widget _tile(BuildContext context, String emoji, String title, String sub, Key key, WidgetBuilder to) => Material(
        color: AppTheme.paper,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: AppTheme.line)),
        child: ListTile(
          key: key,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          leading: Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: AppTheme.purple, borderRadius: BorderRadius.circular(12)),
            child: Text(emoji, style: const TextStyle(fontSize: 22)),
          ),
          title: Text(title, style: const TextStyle(color: AppTheme.ink, fontSize: 15.5, fontWeight: FontWeight.w800)),
          subtitle: Text(sub, style: const TextStyle(color: AppTheme.muted, fontSize: 12.5)),
          trailing: const Icon(Icons.chevron_right, color: AppTheme.muted),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => to(context))),
        ),
      );
}

class CsatWord {
  final String word, ko, reading;
  final bool y15, y22;
  const CsatWord(this.word, this.ko, this.reading, this.y15, this.y22);

  static List<CsatWord> parse(String raw) => [
        for (final w in ((jsonDecode(raw) as Map<String, dynamic>)['words'] as List).cast<Map<String, dynamic>>())
          CsatWord(w['word'] as String, w['ko'] as String, w['reading'] as String? ?? '', w['y15'] == true, w['y22'] == true),
      ];
  static Future<List<CsatWord>> load() async => parse(await ScriptSync.instance.load('wordsets/csat_el.json'));
}

/// 수능 기본 어휘 — 판(2028학년도부터 / 2027학년도까지)을 고르고 20낱말 묶음으로 본다. 묶음마다 플래시카드.
class CsatWordsScreen extends StatefulWidget {
  const CsatWordsScreen({super.key});
  @override
  State<CsatWordsScreen> createState() => _CsatWordsScreenState();
}

class _CsatWordsScreenState extends State<CsatWordsScreen> {
  static const unit = 20;
  List<CsatWord>? _all;
  bool _new = true; // 2022 개정(2028학년도 수능부터)

  @override
  void initState() {
    super.initState();
    CsatWord.load().then((w) {
      if (mounted) setState(() => _all = w);
    });
  }

  @override
  Widget build(BuildContext context) {
    final all = _all;
    final shown = [for (final w in all ?? const <CsatWord>[]) if (_new ? w.y22 : w.y15) w];
    return Scaffold(
      backgroundColor: AppTheme.washed,
      appBar: AppBar(title: const Text('수능 베트남어 기본 어휘')),
      body: all == null
          ? const Center(child: CircularProgressIndicator(color: AppTheme.accent))
          : ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
              Row(children: [
                _mode('2028학년도 수능부터', true),
                const SizedBox(width: 8),
                _mode('2027학년도 수능까지', false),
              ]),
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 10, 4, 12),
                child: Text(
                  '${_new ? '2022 개정' : '2015 개정'} 교육과정 기본 어휘표의 낱말 ${shown.length}개입니다. 수능은 이 낱말을 중심으로 출제합니다. '
                  '수·요일·나라 이름과, 표의 낱말끼리 합친 말(xe + đạp = xe đạp)은 표에 없어도 기본 어휘로 봅니다.',
                  style: const TextStyle(fontSize: 12.5, color: AppTheme.muted, height: 1.5),
                ),
              ),
              for (var i = 0; i * unit < shown.length; i++) _unitRow(i + 1, shown.sublist(i * unit, ((i + 1) * unit).clamp(0, shown.length))),
            ]),
    );
  }

  Widget _mode(String label, bool isNew) {
    final on = _new == isNew;
    return Expanded(
      child: GestureDetector(
        key: ValueKey('csat-mode-${isNew ? 22 : 15}'),
        onTap: () => setState(() => _new = isNew),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: on ? AppTheme.purple : AppTheme.paper,
            border: Border.all(color: on ? AppTheme.accent : AppTheme.line),
            borderRadius: BorderRadius.circular(AppTheme.rMd),
          ),
          child: Text(label, style: TextStyle(color: on ? AppTheme.accentInk : AppTheme.ink, fontSize: 12.5, fontWeight: FontWeight.w700)),
        ),
      ),
    );
  }

  Widget _unitRow(int n, List<CsatWord> words) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Material(
          color: AppTheme.paper,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: AppTheme.line)),
          child: ListTile(
            key: ValueKey('csat-unit-$n'),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            leading: Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: AppTheme.card, borderRadius: BorderRadius.circular(12)),
              child: Text('$n', style: const TextStyle(color: AppTheme.ink, fontSize: 15, fontWeight: FontWeight.w800)),
            ),
            title: Text('${words.first.word} ~ ${words.last.word}',
                maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppTheme.ink, fontSize: 14.5, fontWeight: FontWeight.w800)),
            subtitle: Text('${words.length}낱말', style: const TextStyle(color: AppTheme.muted, fontSize: 12.5)),
            trailing: const Icon(Icons.chevron_right, color: AppTheme.muted),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => WordUnitScreen(title: '수능 어휘 $n묶음', words: [for (final w in words) (csatHead(w.word), w.reading.split(' / ').first, w.ko)]))),
          ),
        ),
      );
}

/// 표제어에서 카드에 쓸 한 낱말만 — 「a / b」는 앞의 것, 괄호 설명은 뺀다(그림·발음을 이 낱말로 찾는다).
String csatHead(String w) => w.replaceAll(RegExp(r'\(.*?\)'), '').split('/').first.trim();   // 괄호를 먼저 — 「phở(bò/gà)」가 「phở(bò」로 잘리지 않게

/// 낱말 묶음 하나 — 그림 단어 카드 + 플래시카드. (낱말, 독음, 뜻)
class WordUnitScreen extends StatelessWidget {
  final String title;
  final List<(String, String, String)> words;
  const WordUnitScreen({super.key, required this.title, required this.words});

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppTheme.washed,
        appBar: AppBar(title: Text(title)),
        // 절벽 단어와 같은 단어 카드 — 그림 있는 낱말은 큰 그림 카드, 누르면 발음(사용자 2026-12-03 「그림까지 나오게」).
        body: ListView(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
          children: [
            WordCardGrid(key: const ValueKey('csat-cards'), words: words),
          ],
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
            child: SizedBox(
              height: 50,
              child: FilledButton.icon(
                key: const ValueKey('csat-flash'),
                icon: const Icon(Icons.style, size: 18),
                label: Text('플래시카드 ${words.length}낱말'),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => WordFlashcardScreen(
                        title: title, cards: [for (final w in words) WordCard(w.$1, w.$2, w.$3)]),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}


/// 말하기 시험(OPI·OPIc) 준비 — 주제별 낱말(사용자 2026-12-03). 문장·실전연습은 원고가 되는 대로 이 화면에 붙는다.
/// 자료 `wordsets/opi_el.json`(서버 판이 있으면 그것) = {units:[{group,title,words:[{word,ko,reading}]}]}.
class OpiScreen extends StatefulWidget {
  const OpiScreen({super.key});
  @override
  State<OpiScreen> createState() => _OpiScreenState();
}

class _OpiScreenState extends State<OpiScreen> {
  static const unit = 20;
  List<Map<String, dynamic>>? _units;
  List<Map<String, dynamic>> _topics = const [];

  @override
  void initState() {
    super.initState();
    OpiPractice.load().then((t) {
      if (mounted) setState(() => _topics = t);
    }).catchError((_) {});
    ScriptSync.instance.load('wordsets/opi_el.json').then((raw) {
      if (mounted) setState(() => _units = ((jsonDecode(raw) as Map<String, dynamic>)['units'] as List).cast<Map<String, dynamic>>());
    });
  }

  @override
  Widget build(BuildContext context) {
    final units = _units;
    final rows = <Widget>[];
    String? group;
    var ui = 0, ci = 0; // ci = 묶음 차례(잠금 판단)
    // 실전연습 — 주제마다: 기본/업그레이드 고르기 → 한국어 질문 → 내 답안 → 외우기. 첫 주제만 맛보기.
    if (_topics.isNotEmpty) {
      rows.add(const Padding(
        padding: EdgeInsets.fromLTRB(4, 16, 4, 8),
        child: Text('실전연습 · 내 답안 만들기', style: TextStyle(color: AppTheme.muted, fontSize: 12.5, fontWeight: FontWeight.w700, letterSpacing: 0.5)),
      ));
      for (var i = 0; i < _topics.length; i++) {
        final t = _topics[i];
        final locked = Locks.opiUnit(i);
        rows.add(Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Material(
            color: AppTheme.paper,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: AppTheme.line)),
            child: ListTile(
              key: ValueKey('opi-practice-${t['id']}'),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              leading: const Text('🎤', style: TextStyle(fontSize: 22)),
              title: Text(t['title'] as String, style: const TextStyle(color: AppTheme.ink, fontSize: 14.5, fontWeight: FontWeight.w800)),
              subtitle: Text((t['q'] as Map)['ko'] as String, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppTheme.muted, fontSize: 12.5)),
              trailing: Icon(locked ? Icons.lock_outline : Icons.chevron_right, color: AppTheme.muted),
              onTap: () async {
                if (locked) {
                  await Entitlement.showPaywall(context);
                  if (mounted) setState(() {});
                  return;
                }
                Navigator.push(context, MaterialPageRoute(builder: (_) => OpiPracticeScreen(topic: t)));
              },
            ),
          ),
        ));
      }
      rows.add(const Padding(
        padding: EdgeInsets.fromLTRB(4, 14, 4, 0),
        child: Text('주제별 낱말', style: TextStyle(color: AppTheme.ink, fontSize: 14, fontWeight: FontWeight.w800)),
      ));
    }
    for (final u in units ?? const <Map<String, dynamic>>[]) {
      ui++;
      if (u['group'] != group) {
        group = u['group'] as String?;
        rows.add(Padding(
          padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
          child: Text(group ?? '', style: const TextStyle(color: AppTheme.muted, fontSize: 12.5, fontWeight: FontWeight.w700, letterSpacing: 0.5)),
        ));
      }
      final ws = [for (final w in (u['words'] as List).cast<Map<String, dynamic>>()) (w['word'] as String, (w['reading'] as String?) ?? '', w['ko'] as String)];
      final parts = (ws.length / unit).ceil();
      for (var i = 0; i < parts; i++) {
        final part = ws.sublist(i * unit, ((i + 1) * unit).clamp(0, ws.length));
        final title = parts == 1 ? u['title'] as String : '${u['title']} ${i + 1}';
        final locked = Locks.opiUnit(ci++);
        rows.add(Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Material(
            color: AppTheme.paper,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: AppTheme.line)),
            child: ListTile(
              key: ValueKey('opi-unit-$ui-${i + 1}'),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppTheme.ink, fontSize: 14.5, fontWeight: FontWeight.w800)),
              subtitle: Text('${part.take(3).map((w) => w.$1).join(' · ')} …  ${part.length}낱말',
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppTheme.muted, fontSize: 12.5)),
              trailing: Icon(locked ? Icons.lock_outline : Icons.chevron_right, color: AppTheme.muted),
              onTap: () async {
                // 프로만으로는 안 열린다 — 프로+OPI·평생·종합이 연다. 첫 묶음은 맛보기.
                if (locked) {
                  await Entitlement.showPaywall(context);
                  if (mounted) setState(() {});
                  return;
                }
                Navigator.push(context, MaterialPageRoute(builder: (_) => WordUnitScreen(title: title, words: part)));
              },
            ),
          ),
        ));
      }
    }
    return Scaffold(
      backgroundColor: AppTheme.washed,
      appBar: AppBar(title: const Text('OPI · OPIc')),
      body: units == null
          ? const Center(child: CircularProgressIndicator(color: AppTheme.accent))
          : ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(4, 4, 4, 0),
                child: Text('실전연습에서는 한국어 질문에 답하면 내 답안이 만들어지고, 그 답안을 외워요. 낱말 묶음은 그림 카드와 플래시카드로 익혀요. 첫 주제와 첫 묶음은 누구나, 나머지는 「프로+OPI」 이용권으로 열려요.',
                    style: TextStyle(fontSize: 12.5, color: AppTheme.muted, height: 1.5)),
              ),
              ...rows,
            ]),
    );
  }
}
