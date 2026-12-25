import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart' hide Text;
import '../core/tr_text.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/embed_env.dart';
import '../core/platform.dart';
import '../core/speech_service.dart';
import '../core/theme.dart';

/// 단어 퀴즈 복습(일본어앱 외국어 단어 3단계·4지선다 퀴즈를 베트남어판으로, 2026-11-18 사용자 지시 「일본어 앱만큼」).
/// 3단계 = 핵심(R1~R2) → 중급까지(R1~R4) → 전체(2,000위). 문제 두 꼴, 보기 1~4, 10문제, 틀린 단어 먼저.
///  · 뜻 — 베트남어를 보고 한국어 뜻 고르기
///  · 성조 — 한국어 뜻을 보고 성조 표기가 맞는 베트남어 고르기(틀린 보기 = 한 음절의 성조만 바꾼 꼴)
const int kWordQuizSize = 10;
const String _kWrong = 'word_quiz_wrong';

class QWord {
  final int rank;
  final String vi, rd, ko;
  const QWord(this.rank, this.vi, this.rd, this.ko);
}

/// 퀴즈 결과의 틀린 단어 한 줄. 그리스어와 섞인 줄은 통째로 옮겨지지 않으므로 독음과 뜻을 따로 옮긴다.
String missedLine(QWord w) {
  final rd = UiLang.show(w.rd);
  return '${w.vi}  ${rd.isEmpty ? '' : '[$rd] '}${UiLang.show(w.ko)}';
}

/// 표제어를 고친 낱말(옛 글자 → 새 글자, 12-26) — 틀린 단어 기록의 열쇠가 글자라, 고쳐도 기록이 이어지게 한다.
const kRenamedWords = {
  'βιάζω': 'βιάζομαι',
  'ανάμεσος': 'ανάμεσα',
  'υποτίθεμαι': 'υποτίθεται',
  'μέσης': 'μέση',
  'κόλπος': 'κόλπο',
  'πλάτος': 'πλάτη',
  'παρασκευή': 'Παρασκευή',
  'προσποιώ': 'προσποιούμαι',
  'γερμανός': 'Γερμανός',
};
Set<String> _wrongSet(SharedPreferences p) => {for (final w in p.getStringList(pk(_kWrong)) ?? const <String>[]) kRenamedWords[w] ?? w};

/// 단계별 끝 순위(그리스어 절벽 — word_freq_screen kCliffs: L1 끝 253, L2 끝 824, L3 끝 1,518).
const kQuizStages = [('L0~L1', '1-253위', 253), ('L2까지', '1-824위', 824), ('전체', '1-1,518위', 1518)];

// 성조: 0 없음 · 1 huyền(`) · 2 sắc(´) · 3 hỏi(?) · 4 ngã(~) · 5 nặng(.)
const _toneRows = [
  'aàáảãạ', 'ăằắẳẵặ', 'âầấẩẫậ', 'eèéẻẽẹ', 'êềếểễệ', 'iìíỉĩị',
  'oòóỏõọ', 'ôồốổỗộ', 'ơờớởỡợ', 'uùúủũụ', 'ưừứửữự', 'yỳýỷỹỵ',
];
final Map<String, (int, int)> _toneOf = {
  for (var r = 0; r < _toneRows.length; r++)
    for (var t = 0; t < 6; t++) _toneRows[r][t]: (r, t),
};

/// 한 음절의 성조만 바꾼 꼴들(실제 단어와 겹치는 것은 뺀다).
List<String> toneMisspellings(String vi, Set<String> real) {
  final out = <String>{};
  final chars = vi.split('');
  for (var i = 0; i < chars.length; i++) {
    final lower = chars[i].toLowerCase();
    final rt = _toneOf[lower];
    if (rt == null) continue;
    final (row, tone) = rt;
    // 성조가 붙은 모음(또는 음절에 성조가 없을 때의 모음)만 바꾼다
    if (tone == 0 && _syllableHasTone(chars, i)) continue;
    for (var t = 0; t < 6; t++) {
      if (t == tone) continue;
      var c = _toneRows[row][t];
      if (chars[i] != lower) c = c.toUpperCase();
      out.add(([...chars]..[i] = c).join());
    }
  }
  return out.where((s) => s != vi && !real.contains(s)).toList();
}

bool _syllableHasTone(List<String> c, int i) {
  var a = i, b = i;
  while (a > 0 && c[a - 1] != ' ') {
    a--;
  }
  while (b < c.length - 1 && c[b + 1] != ' ') {
    b++;
  }
  for (var k = a; k <= b; k++) {
    final t = _toneOf[c[k].toLowerCase()];
    if (t != null && t.$2 != 0) return true;
  }
  return false;
}

Future<List<QWord>> loadQuizWords() async {
  final j = jsonDecode(await loadAssetString('assets/data/freq/freq_el.json')) as Map<String, dynamic>;
  return [
    for (final w in (j['words'] as List).cast<Map<String, dynamic>>())
      if ((w['ko'] as String).trim().isNotEmpty) QWord(w['rank'] as int, w['word'] as String, (w['reading'] as String?) ?? '', w['ko'] as String),
  ];
}

/// 단계 고르기 → 퀴즈.
class WordQuizHome extends StatelessWidget {
  const WordQuizHome({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.washed,
      appBar: AppBar(backgroundColor: AppTheme.washed, foregroundColor: AppTheme.ink, elevation: 0, title: const Text('단어 퀴즈')),
      body: ListView(padding: EdgeInsets.fromLTRB(16, 8, 16, 24 + bottomInset(context)), children: [
        const Text('뜻 고르기 10문제씩. 틀린 단어는 다음에 먼저 나와요.', style: TextStyle(fontSize: 13, color: AppTheme.muted)),
        const SizedBox(height: 14),
        for (var i = 0; i < kQuizStages.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: OutlinedButton(
              key: ValueKey('wq-stage-$i'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                alignment: Alignment.centerLeft,
                side: const BorderSide(color: AppTheme.line, width: 1.2),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () async {
                final all = await loadQuizWords();
                if (!context.mounted) return;
                final words = all.where((w) => w.rank <= kQuizStages[i].$3).toList();
                Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => WordQuizScreen(words: words, all: all)));
              },
              child: Row(children: [
                Text('${i + 1}단계', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppTheme.accent)),
                const SizedBox(width: 12),
                Expanded(child: Text(kQuizStages[i].$1, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppTheme.ink))),
                Text(kQuizStages[i].$2, style: const TextStyle(fontSize: 12, color: AppTheme.muted)),
              ]),
            ),
          ),
      ]),
    );
  }
}

class _Q {
  final QWord w;
  final bool tone; // true = 성조 표기, false = 뜻
  final List<String> options;
  const _Q(this.w, this.tone, this.options);
  String get answer => tone ? w.vi : w.ko;
}

class WordQuizScreen extends StatefulWidget {
  final List<QWord> words;
  final List<QWord>? all; // 성조 틀린 보기가 실제 단어와 겹치지 않게 볼 전체 목록
  final int? seed;
  const WordQuizScreen({super.key, required this.words, this.all, this.seed});
  @override
  State<WordQuizScreen> createState() => _WordQuizScreenState();
}

class _WordQuizScreenState extends State<WordQuizScreen> {
  late final _rnd = Random(widget.seed);
  List<_Q>? _qs;
  int _i = 0;
  String? _picked;
  int _right = 0;
  final List<QWord> _missed = [];

  @override
  void initState() {
    super.initState();
    _build();
  }

  Future<void> _build() async {
    final p = await SharedPreferences.getInstance();
    final wrong = _wrongSet(p);
    final uniq = <String, QWord>{for (final w in widget.words) w.vi: w}.values.toList()..shuffle(_rnd);
    uniq.sort((a, b) => (wrong.contains(b.vi) ? 1 : 0) - (wrong.contains(a.vi) ? 1 : 0));
    final picked = uniq.take(kWordQuizSize).toList()..shuffle(_rnd);
    final real = {for (final w in widget.all ?? widget.words) w.vi.toLowerCase()};
    final qs = <_Q>[];
    for (var k = 0; k < picked.length; k++) {
      final w = picked[k];
      final miss = (toneMisspellings(w.vi, real)..shuffle(_rnd)).take(3).toList();
      if (k.isEven && miss.length == 3) {
        qs.add(_Q(w, true, [w.vi, ...miss]..shuffle(_rnd)));
      } else {
        final others = ({for (final o in uniq) if (o.ko != w.ko) o.ko}.toList()..shuffle(_rnd)).take(3);
        qs.add(_Q(w, false, [w.ko, ...others]..shuffle(_rnd)));
      }
    }
    if (mounted) setState(() => _qs = qs);
  }

  Future<void> _record(String vi, bool ok) async {
    final p = await SharedPreferences.getInstance();
    final s = _wrongSet(p);
    ok ? s.remove(vi) : s.add(vi);
    await p.setStringList(pk(_kWrong), s.toList());
  }

  void _again() => setState(() {
        _qs = null;
        _i = 0;
        _picked = null;
        _right = 0;
        _missed.clear();
        _build();
      });

  @override
  Widget build(BuildContext context) {
    final qs = _qs;
    return Scaffold(
      backgroundColor: AppTheme.washed,
      appBar: AppBar(backgroundColor: AppTheme.washed, foregroundColor: AppTheme.ink, elevation: 0, title: const Text('퀴즈 복습')),
      body: qs == null
          ? const Center(child: CircularProgressIndicator())
          : _i >= qs.length
              ? _summary(qs.length)
              : _question(qs[_i], qs.length),
    );
  }

  Widget _summary(int n) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('🎉', style: TextStyle(fontSize: 44)),
            const SizedBox(height: 10),
            Text('$n문제 중 $_right개 맞힘', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppTheme.ink)),
            if (_missed.isNotEmpty) ...[
              const SizedBox(height: 10),
              const Text('틀린 단어 — 다음 복습에 먼저 나와요', style: TextStyle(fontSize: 12, color: AppTheme.muted)),
              const SizedBox(height: 6),
              for (final w in _missed)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Text(missedLine(w), textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppTheme.ink)),
                ),
            ],
            const SizedBox(height: 16),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              OutlinedButton(key: const ValueKey('wq-again'), onPressed: _again, child: const Text('한 번 더')),
              const SizedBox(width: 10),
              FilledButton(onPressed: () => Navigator.of(context).maybePop(), style: FilledButton.styleFrom(backgroundColor: AppTheme.ink), child: const Text('나가기')),
            ]),
          ]),
        ),
      );

  Widget _question(_Q q, int n) {
    final w = q.w;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottomInset(context)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('${q.tone ? '성조' : '뜻'} · ${_i + 1} / $n', style: const TextStyle(fontSize: 12, color: AppTheme.muted)),
        const SizedBox(height: 14),
        Text(
          q.tone ? w.ko : w.vi,
          key: const ValueKey('wq-stem'),
          style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900, color: AppTheme.ink, decoration: TextDecoration.underline, decorationColor: AppTheme.muted),
        ),
        const SizedBox(height: 8),
        Text(q.tone ? '성조 표기가 맞는 것을 고르세요.' : '뜻으로 맞는 것을 고르세요.', style: const TextStyle(fontSize: 14, color: AppTheme.ink)),
        if (_picked != null && w.rd.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text('${w.vi} [${w.rd}]', style: const TextStyle(fontSize: 13, color: AppTheme.accent, fontWeight: FontWeight.w700)),
        ],
        const SizedBox(height: 14),
        for (var k = 0; k < q.options.length; k++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: OutlinedButton(
              key: ValueKey('wq-opt-$k'),
              style: OutlinedButton.styleFrom(
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                backgroundColor: _picked == null ? null : (q.options[k] == q.answer ? const Color(0x3336A35B) : (q.options[k] == _picked ? const Color(0x33D83A3A) : null)),
                side: BorderSide(color: _picked != null && q.options[k] == q.answer ? AppTheme.langVi : AppTheme.line, width: 1.4),
              ),
              onPressed: _picked != null
                  ? null
                  : () {
                      final ok = q.options[k] == q.answer;
                      SpeechService.instance.speak(w.vi);
                      _record(w.vi, ok);
                      setState(() {
                        _picked = q.options[k];
                        ok ? _right++ : _missed.add(w);
                      });
                    },
              child: Row(children: [
                SizedBox(width: 26, child: Text('${k + 1}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppTheme.muted))),
                Expanded(child: Text(q.options[k], style: TextStyle(fontSize: q.tone ? 20 : 16, fontWeight: FontWeight.w800, color: AppTheme.ink))),
              ]),
            ),
          ),
        if (_picked != null)
          FilledButton(
            key: const ValueKey('wq-next'),
            style: FilledButton.styleFrom(backgroundColor: AppTheme.ink, minimumSize: const Size.fromHeight(48)),
            onPressed: () => setState(() {
              _i++;
              _picked = null;
            }),
            child: const Text('다음 →'),
          ),
      ]),
    );
  }
}
