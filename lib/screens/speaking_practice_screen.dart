import '../services/achievements.dart';
import 'dart:async';

import 'package:flutter/material.dart' hide Text;
import '../core/tr_text.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/app_prefs.dart';
import '../core/embed_env.dart';
import '../core/platform.dart';
import '../core/theme.dart';
import '../data/models/dialogue.dart';
import '../data/repositories/dialogue_repository.dart';
import '../services/dialogue_audio.dart';
import '../services/speak_match.dart';
import '../services/stt_service.dart';
import 'dialogue_home_screen.dart' show domainEmoji, domainLabel;

/// 학습한 회화가 없을 때의 예시 10문장 — 자주 쓰는 문장(L0)에서 고른, 남부·북부가 같은 말.
const _samples = [
  SpeakLine(1, 'Πώς σε λένε;', '포스 세 레네?', '이름이 뭐예요?'),
  SpeakLine(2, 'Τι θέλεις να φας;', '띠 쎌리스 나 파스?', '뭐 먹고 싶어요?'),
  SpeakLine(3, 'Πού είναι η τουαλέτα;', '뿌 이네 이 뚜알레따?', '화장실 어디예요?'),
  SpeakLine(4, 'Μπορώ να το φάω αυτό;', '보로 나 또 파오 아프또?', '이거 먹어도 돼요?'),
  SpeakLine(5, 'Λίγο ακόμα, παρακαλώ.', '리고 아꼬마, 빠라깔로.', '조금만 더 주세요.'),
  SpeakLine(6, 'Είναι κανείς στο σπίτι;', '이네 까니스 스또 스삐띠?', '집에 누구 있어요?'),
  SpeakLine(7, 'Μπορείς να μιλάς πιο αργά;', '보리스 나 밀라스 삐오 아르가?', '좀 천천히 말해 줄래요?'),
  SpeakLine(8, 'Είμαι από το εξωτερικό.', '이메 아뽀 또 엑소떼리꼬.', '저는 외국에서 왔어요.'),
  SpeakLine(9, 'Δεν μιλάω καλά ελληνικά.', '덴 밀라오 깔라 엘리니까.', '그리스어를 잘 못 해요.'),
  SpeakLine(10, 'Μιλάς αγγλικά;', '밀라스 앙글리까?', '영어 할 줄 알아요?'),
];

/// 단계별 제한 시간(초).
const _stageSeconds = {1: 10, 2: 5, 3: 3};

/// 메달: 단계마다 통과율 80% 이상 🎉 축하 · 100% 🏅 클리어.
/// 세 단계(10·5·3초)를 모두 80% 이상 👍 투썸 · 모두 100% 👑 마스터.
/// 저장 = 세트·단계별 최고 통과율(%) `speak_rate_<세트>_<단계>`.
class SpeakMedals {
  SpeakMedals._();
  static String key(String set, int stage) => pk('speak_rate_${set}_$stage');

  static Future<Map<int, int>> rates(String set) async {
    final p = await SharedPreferences.getInstance();
    return {for (final st in _stageSeconds.keys) st: p.getInt(key(set, st)) ?? -1};
  }

  /// 최고 기록이면 저장. 새로 받은 메달 이름 목록을 돌려준다.
  static Future<List<String>> record(String set, int stage, int pct) async {
    final p = await SharedPreferences.getInstance();
    final before = await rates(set);
    final old = before[stage] ?? -1;
    if (pct <= old) return const [];
    await p.setInt(key(set, stage), pct);
    Achieve.touch();
    final after = {...before, stage: pct};
    final got = <String>[];
    if (stageMedal(after[stage]!) != stageMedal(old)) got.add(stageMedal(pct));
    final o1 = overall(before), o2 = overall(after);
    if (o2.isNotEmpty && o2 != o1) got.add(o2);
    return got.where((x) => x.isNotEmpty).toList();
  }

  static String stageMedal(int pct) => pct >= 100 ? '🏅 클리어 메달' : (pct >= 80 ? '🎉 축하 메달' : '');
  static String stageIcon(int pct) => pct >= 100 ? '🏅' : (pct >= 80 ? '🎉' : (pct >= 0 ? '·' : '–'));

  static String overall(Map<int, int> r) {
    if (r.values.every((v) => v >= 100)) return '👑 마스터 메달';
    if (r.values.every((v) => v >= 80)) return '👍 투썸 메달';
    return '';
  }

  static bool master(Map<int, int> r) => r.values.every((v) => v >= 100);
}

/// 문장 말하기 — 한국어앱의 같은 화면을 옮김(2026-12-02 사용자 지시).
/// 한국어 뜻을 보고 그리스어로 말한다. 세트 = 내가 학습한 회화(끝까지 들은 편 + 마지막으로 연 편)마다 하나.
class SpeakingPracticeScreen extends StatefulWidget {
  /// 회화를 막 끝내고 들어왔을 때 그 편(`저장소키:id`)을 맨 위에 둔다.
  final String? focus;
  const SpeakingPracticeScreen({super.key, this.focus});

  @override
  State<SpeakingPracticeScreen> createState() => _SpeakingPracticeScreenState();
}

class _EpItem {
  final String key; // '<저장소키>:<id>'
  final Dialogue ep;
  final Map<int, int> rates;
  const _EpItem(this.key, this.ep, this.rates);
}

class _SpeakingPracticeScreenState extends State<SpeakingPracticeScreen> {
  static final _kStage = pk('speak_stage');
  int _stage = 1;
  bool _loading = true;
  List<_EpItem> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    _stage = prefs.getInt(_kStage) ?? 1;
    final keys = <String>{...AppPrefs.doneEpisodes.value, if (AppPrefs.lastEpisode.value != null) AppPrefs.lastEpisode.value!, if (widget.focus != null) widget.focus!};
    final items = <_EpItem>[];
    final repos = <String, List<Dialogue>>{};
    for (final k in keys) {
      final i = k.indexOf(':');
      if (i < 0) continue;
      final rk = k.substring(0, i), id = k.substring(i + 1);
      final repo = DialogueRepository.byKey(rk);
      if (repo == null) continue;
      try {
        final list = repos[rk] ??= await repo.load();
        final d = list.where((x) => x.ref == id).firstOrNull;
        if (d != null && d.lines.isNotEmpty) items.add(_EpItem(k, d, await SpeakMedals.rates(k)));
      } catch (_) {}
    }
    items.sort((a, b) => a.ep.cliff != b.ep.cliff ? a.ep.cliff.compareTo(b.ep.cliff) : a.ep.title.compareTo(b.ep.title));
    _sort(items);
    if (!mounted) return;
    setState(() {
      _items = items;
      _loading = false;
    });
  }

  /// 순서: 방금 끝낸 편 → 고른 단계를 아직 클리어 못 한 편 → 클리어한 편 → 마스터(맨 아래). 같은 무리 안에서는 레벨 순.
  void _sort(List<_EpItem> items) {
    int rank(_EpItem e) {
      if (SpeakMedals.master(e.rates)) return 3;
      if ((e.rates[_stage] ?? -1) >= 100) return 2;
      return e.key == widget.focus ? 0 : 1;
    }

    final order = {for (var i = 0; i < items.length; i++) items[i].key: i};
    items.sort((a, b) {
      final c = rank(a).compareTo(rank(b));
      return c != 0 ? c : order[a.key]!.compareTo(order[b.key]!);
    });
  }

  Future<void> _setStage(int s) async {
    (await SharedPreferences.getInstance()).setInt(_kStage, s);
    setState(() {
      _stage = s;
      _sort(_items);
    });
  }

  Future<void> _open(Widget screen) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.washed,
      appBar: AppBar(title: const Text('문장 말하기')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 24 + bottomInset(context)),
              children: [
                const Text('단계', style: TextStyle(fontWeight: FontWeight.w800, color: AppTheme.ink)),
                const SizedBox(height: 8),
                Row(children: [
                  for (final s in _stageSeconds.keys) ...[
                    Expanded(
                      child: _StageChip(key: ValueKey('speak-stage-$s'), label: '$s단계', sub: '${_stageSeconds[s]}초', selected: _stage == s, onTap: () => _setStage(s)),
                    ),
                    if (s != 3) const SizedBox(width: 8),
                  ],
                ]),
                const SizedBox(height: 16),
                const Text('내가 학습한 회화 세트 — 누르면 바로 시작합니다', style: TextStyle(fontSize: 12, color: AppTheme.muted)),
                const SizedBox(height: 8),
                if (_items.isEmpty) ...[
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Text('아직 학습한 회화가 없습니다. 회화를 끝까지 들으면 여기에 그 회화의 세트가 생깁니다.',
                        textAlign: TextAlign.center, style: TextStyle(color: AppTheme.muted, height: 1.5)),
                  ),
                  _tile(
                    key: const ValueKey('speak-sample'),
                    emoji: '🎙',
                    title: '예시 10문장',
                    sub: '회화를 학습하기 전 미리 해 보기',
                    trailing: const Icon(Icons.mic, color: AppTheme.accent),
                    tint: true,
                    onTap: () => _open(SpeakingTestScreen.lines(title: '예시 10문장', keyId: 'sample', lines: _samples, stage: _stage)),
                  ),
                ],
                for (final e in _items)
                  _tile(
                    emoji: domainEmoji(e.ep.domain),
                    title: e.ep.title,
                    sub: '${[if (e.ep.cliff.isNotEmpty) e.ep.cliff, if (e.ep.domain.isNotEmpty) domainLabel(e.ep.domain), '${e.ep.lines.length}문장'].join(' · ')}\n'
                        '${[for (final st in _stageSeconds.keys) '${_stageSeconds[st]}초 ${SpeakMedals.stageIcon(e.rates[st]!)}${e.rates[st]! >= 0 ? ' ${e.rates[st]}%' : ''}'].join('  ')}',
                    trailing: SpeakMedals.overall(e.rates).isNotEmpty
                        ? Text(SpeakMedals.overall(e.rates).characters.first, style: const TextStyle(fontSize: 26))
                        : const Icon(Icons.mic, color: AppTheme.accent),
                    onTap: () => _open(SpeakingTestScreen(ep: e.ep, keyId: e.key, stage: _stage)),
                  ),
              ],
            ),
    );
  }

  Widget _tile({Key? key, required String emoji, required String title, required String sub, required Widget trailing, required VoidCallback onTap, bool tint = false}) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Material(
          color: tint ? AppTheme.green2 : AppTheme.paper,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: AppTheme.line)),
          child: ListTile(
            key: key,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            leading: Text(emoji, style: const TextStyle(fontSize: 26)),
            title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700, color: AppTheme.ink)),
            subtitle: Text(sub, style: const TextStyle(fontSize: 12, height: 1.4, color: AppTheme.ink2)),
            isThreeLine: sub.contains('\n'),
            trailing: trailing,
            onTap: onTap,
          ),
        ),
      );
}

class _StageChip extends StatelessWidget {
  final String label, sub;
  final bool selected;
  final VoidCallback onTap;
  const _StageChip({super.key, required this.label, required this.sub, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppTheme.accent : AppTheme.paper,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: selected ? AppTheme.accent : AppTheme.line),
        ),
        child: Column(children: [
          Text(label, style: TextStyle(fontWeight: FontWeight.w800, color: selected ? Colors.white : AppTheme.ink)),
          Text(sub, style: TextStyle(fontSize: 11, color: selected ? Colors.white70 : AppTheme.muted)),
        ]),
      ),
    );
  }
}

// ─── 말하기 시험 ───────────────────────────────────────────────────────────

/// 말할 문장 하나 — vi 학습 언어, rd 한글 읽기, ko 뜻. [src] 는 회화 대사(녹음 음성 재생용).
class SpeakLine {
  final int num;
  final String vi, rd, ko;
  final DialogueLine? src;
  const SpeakLine(this.num, this.vi, this.rd, this.ko, [this.src]);
}

class _Result {
  final SpeakLine line;
  final bool pass;
  final String heard;
  const _Result(this.line, this.pass, this.heard);
}

enum _Phase { ready, listening, judged, batchResult, done, error }

class SpeakingTestScreen extends StatefulWidget {
  final Dialogue? ep;
  final String title, keyId;
  final List<SpeakLine>? fixed;
  final int stage;
  SpeakingTestScreen({super.key, required Dialogue this.ep, required this.keyId, required this.stage}) : title = ep.title, fixed = null;
  const SpeakingTestScreen.lines({super.key, required this.title, required this.keyId, required List<SpeakLine> lines, required this.stage}) : ep = null, fixed = lines;

  @override
  State<SpeakingTestScreen> createState() => _SpeakingTestScreenState();
}

class _SpeakingTestScreenState extends State<SpeakingTestScreen> {
  static const _batch = 4;

  List<SpeakLine> _lines = [];
  int _i = 0;
  _Phase _phase = _Phase.ready;
  String _heard = '';
  bool _pass = false;
  int _left = 0;
  final List<_Result> _results = [];
  Timer? _timer;
  Timer? _delay;
  bool _disposed = false;
  String? _error;

  int get _seconds => _stageSeconds[widget.stage] ?? 10;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _delay?.cancel();
    SttService.instance.cancel();
    DialogueAudio.instance.stop();
    super.dispose();
  }

  Future<void> _load() async {
    _lines = widget.fixed ??
        [
          for (final l in widget.ep!.lines)
            if (l.viText.trim().isNotEmpty) SpeakLine(l.num, l.viText, l.readText, l.koText, l),
        ];
    if (!mounted) return;
    setState(() {});
    if (_lines.isEmpty) return;
    final ok = await SttService.instance.init();
    if (!ok) {
      if (!mounted) return;
      setState(() {
        _phase = _Phase.error;
        _error = '음성 인식을 쓸 수 없습니다. 마이크 권한과 기기의 음성 인식(그리스어) 설치를 확인해 주세요.';
      });
      return;
    }
    _startTurn();
  }

  void _startTurn() {
    if (_disposed) return;
    setState(() {
      _phase = _Phase.ready;
      _heard = '';
      _pass = false;
      _left = _seconds;
    });
    _delay = Timer(const Duration(milliseconds: 1200), _listen);
  }

  Future<void> _listen() async {
    if (_disposed) return;
    final target = _lines[_i].vi;
    final started = await SttService.instance.listen(
      maxFor: Duration(seconds: _seconds + 2),
      onResult: (words, isFinal) {
        if (_disposed || _phase != _Phase.listening) return;
        setState(() => _heard = words);
        if (SpeakMatch.pass(target, words)) _judge(true);
      },
    );
    if (!started) {
      if (_disposed) return;
      setState(() {
        _phase = _Phase.error;
        _error = SttService.instance.lastError ?? '녹음을 시작하지 못했습니다.';
      });
      return;
    }
    if (_disposed) return;
    setState(() => _phase = _Phase.listening);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) async {
      if (_disposed || _phase != _Phase.listening) return t.cancel();
      setState(() => _left--);
      if (_left <= 0) {
        t.cancel();
        await SttService.instance.stop();
        // 최종 결과가 늦게 올 수 있어 잠깐 기다린다.
        await Future.delayed(const Duration(milliseconds: 1200));
        if (_phase == _Phase.listening) _judge(SpeakMatch.pass(target, _heard));
      }
    });
  }

  Future<void> _judge(bool pass) async {
    if (_phase != _Phase.listening) return;
    _timer?.cancel();
    await SttService.instance.cancel();
    final line = _lines[_i];
    if (pass) {
      final prefs = await SharedPreferences.getInstance();
      final key = pk('speak_best_${widget.keyId}_${line.num}');
      if ((prefs.getInt(key) ?? 0) < widget.stage) await prefs.setInt(key, widget.stage);
    }
    _results.add(_Result(line, pass, _heard));
    if (_disposed) return;
    setState(() {
      _pass = pass;
      _phase = _Phase.judged;
    });
    _delay = Timer(const Duration(seconds: 3), _next); // 판정 문구와 그리스어 문장을 3초 보여 준다
  }

  /// 건너뛰기 — 이 문장은 틀린 것으로 적고 바로 다음 문장으로.
  Future<void> _skip() async {
    if (_phase != _Phase.listening && _phase != _Phase.ready) return;
    _timer?.cancel();
    _delay?.cancel();
    final heard = _heard;
    setState(() => _phase = _Phase.judged); // 늦게 오는 인식 결과를 막는다
    await SttService.instance.cancel();
    _results.add(_Result(_lines[_i], false, heard));
    if (_disposed) return;
    _next();
  }

  void _next() {
    if (_disposed) return;
    if (_i >= _lines.length - 1) {
      _finish();
    } else if ((_i + 1) % _batch == 0) {
      setState(() => _phase = _Phase.batchResult);
    } else {
      _i++;
      _startTurn();
    }
  }

  int _pct = 0;
  List<String> _medals = const [];
  Map<int, int> _rates = const {};

  Future<void> _finish() async {
    final passed = _results.where((r) => r.pass).length;
    _pct = _results.isEmpty ? 0 : (passed * 100 / _results.length).floor();
    _medals = await SpeakMedals.record(widget.keyId, widget.stage, _pct);
    _rates = await SpeakMedals.rates(widget.keyId);
    if (_disposed) return;
    setState(() => _phase = _Phase.done);
  }

  void _continue() {
    _i++;
    _startTurn();
  }

  void _restart() {
    _results.clear();
    _medals = const [];
    _i = 0;
    _startTurn();
  }

  /// 녹음 음성이 있으면 그것, 없으면 앱 안 음성·기기 음성.
  Future<void> _say(SpeakLine l) async {
    if (l.src != null) return speakLine(l.src!);
    return speakPhrase(l.vi);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.washed,
      appBar: AppBar(
        title: Text('${widget.title} · ${widget.stage}단계'),
      ),
      body: _lines.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : switch (_phase) {
              _Phase.error => _message(_error ?? '오류'),
              _Phase.batchResult => _resultView(_results.sublist(_results.length - _batch.clamp(0, _results.length)), button: '계속', onTap: _continue),
              _Phase.done => _resultView(_results, button: '목록으로', onTap: () => Navigator.pop(context), summary: true),
              _ => _testView(),
            },
    );
  }

  Widget _message(String text) => Center(
        child: Padding(padding: const EdgeInsets.all(32), child: Text(text, textAlign: TextAlign.center, style: const TextStyle(height: 1.6, color: AppTheme.ink2))),
      );

  Widget _testView() {
    final l = _lines[_i];
    final judged = _phase == _Phase.judged;
    final color = judged ? (_pass ? AppTheme.langVi : Colors.redAccent) : AppTheme.ink;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + bottomInset(context)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text('${_i + 1} / ${_lines.length}', style: const TextStyle(fontWeight: FontWeight.w800, color: AppTheme.muted)),
        const SizedBox(height: 24),
        // 말하는 동안에는 한국어 뜻만 — 베트남어 문장은 판정 문구가 뜨는 3초 동안만 보인다(사용자 2026-12-02).
        Text(l.ko, textAlign: TextAlign.center, style: const TextStyle(fontSize: 24, height: 1.4, fontWeight: FontWeight.w800, color: AppTheme.ink)),
        const SizedBox(height: 14),
        if (judged) ...[
          Text(l.vi, textAlign: TextAlign.center, style: const TextStyle(fontSize: 17, height: 1.4, color: AppTheme.accentInk, fontWeight: FontWeight.w700)),
          if (l.rd.isNotEmpty && AppPrefs.showRead.value) Text(l.rd, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: AppTheme.muted)),
        ],
        const Spacer(),
        Icon(judged ? (_pass ? Icons.check_circle : Icons.cancel) : Icons.mic, size: 72, color: _phase == _Phase.listening ? Colors.redAccent : color),
        const SizedBox(height: 8),
        Text(
          switch (_phase) {
            _Phase.ready => '곧 녹음합니다…',
            _Phase.listening => '말해 보세요 · $_left초',
            _Phase.judged => _pass ? '잘했어요! 👏' : '아쉬워요, 다시 해 봐요',
            _ => '',
          },
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: color),
        ),
        const SizedBox(height: 10),
        Text(_heard.isEmpty ? ' ' : '「$_heard」', textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, color: AppTheme.muted)),
        const SizedBox(height: 6),
        Center(
          child: Visibility(
            visible: !judged,
            maintainSize: true,
            maintainAnimation: true,
            maintainState: true,
            child: OutlinedButton.icon(key: const ValueKey('speak-skip'), onPressed: _skip, icon: const Icon(Icons.skip_next, size: 18), label: const Text('건너뛰기')),
          ),
        ),
        const Spacer(),
      ]),
    );
  }

  Widget _resultView(List<_Result> list, {required String button, required VoidCallback onTap, bool summary = false}) {
    final passed = list.where((r) => r.pass).length;
    return Column(children: [
      Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          Text(summary ? '전체 결과 · $passed / ${list.length} ($_pct%)' : '결과 · $passed / ${list.length}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppTheme.ink)),
          if (summary) ...[
            const SizedBox(height: 8),
            for (final m in _medals.isNotEmpty ? _medals : [SpeakMedals.stageMedal(_pct)].where((x) => x.isNotEmpty))
              Text(m, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppTheme.accentInk)),
            if (_pct < 80) const Text('80% 이상이면 축하 메달, 100%면 클리어 메달', style: TextStyle(fontSize: 12, color: AppTheme.muted)),
            const SizedBox(height: 6),
            Text([for (final st in _stageSeconds.keys) '${_stageSeconds[st]}초 ${SpeakMedals.stageIcon(_rates[st] ?? -1)}'].join('   '), style: const TextStyle(fontSize: 13, color: AppTheme.muted)),
            if (SpeakMedals.overall(_rates).isNotEmpty) Text(SpeakMedals.overall(_rates), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: AppTheme.ink)),
          ],
        ]),
      ),
      const Divider(height: 1),
      Expanded(
        child: ListView(padding: const EdgeInsets.all(12), children: [
          for (final r in list)
            Card(
              color: AppTheme.paper,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: AppTheme.line)),
              child: ListTile(
                leading: Icon(r.pass ? Icons.check_circle : Icons.cancel, color: r.pass ? AppTheme.langVi : Colors.redAccent),
                title: Text(r.line.vi, style: const TextStyle(fontWeight: FontWeight.w700, color: AppTheme.ink)),
                subtitle: Text('${r.line.ko}\n인식: ${r.heard.isEmpty ? '(없음)' : r.heard}', style: const TextStyle(fontSize: 12, height: 1.4)),
                isThreeLine: true,
                trailing: IconButton(icon: const Icon(Icons.volume_up, color: AppTheme.accent), onPressed: () => _say(r.line)),
              ),
            ),
        ]),
      ),
      Padding(
        padding: EdgeInsets.fromLTRB(16, 4, 16, 20 + bottomInset(context)),
        child: Row(children: [
          if (summary) ...[
            Expanded(child: SizedBox(height: 50, child: OutlinedButton(onPressed: _restart, child: const Text('다시 하기', style: TextStyle(fontWeight: FontWeight.w800)))),),
            const SizedBox(width: 10),
          ],
          Expanded(child: SizedBox(height: 50, child: FilledButton(onPressed: onTap, child: Text(button, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16))))),
        ]),
      ),
    ]);
  }
}
