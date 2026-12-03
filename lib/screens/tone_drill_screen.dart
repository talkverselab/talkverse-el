import 'dart:math' as math;

import 'package:flutter/material.dart' hide Text;
import '../core/tr_text.dart';
import 'package:talkverse_pitch/talkverse_pitch.dart';

import '../core/app_prefs.dart';
import '../core/pane.dart';
import '../core/platform.dart';
import '../core/speech_service.dart';
import '../core/theme.dart';
import '../services/dialogue_audio.dart';
import '../services/pitch_coach.dart';
import '../services/tone_recorder.dart';
import '../widgets/dialect_toggle.dart';
import 'alphabet_screen.dart';

/// 성조연습(2026-11-25 사용자 지시 — 중국어앱 성조연습을 베트남어 6성에 맞게, ~/talkverse/TONE_DRILL_PORT.md).
/// - 메뉴 = 성조 조합(앞 성조별로 묶은 36칸), 조합마다 2음절 낱말 4~12개 = 묶음 1~3개(낱말 4 + 문장).
/// - 묶음 안: 낱말 2개 → 3개 → 4개 → 문장. 말하고 나면 바로 다음 낱말.
/// - 판정은 참고용: 빨강·「틀렸어요」·「다시」 없음. 진도 = 연습한 날(낱말마다 하루 한 번, 5일이면 완료).
/// - 그래프: 목표 = 아래가 채워진 곡선, 내 소리 = 그 위의 선. 방언에 따라 다르게 나는 성조(hỏi·ngã·nặng)는 화면에 드러낸다.
/// 채점: 낱말은 목표 곡선과, 문장은 회화 음성 곡선과 모양만 견준다(talkverse_pitch — 여기서 고치지 말 것).
const _toneColors = [
  AppTheme.muted,
  Color(0xFF1E88E5), // ngang
  Color(0xFF6D4C41), // huyền
  Color(0xFFE53935), // sắc
  Color(0xFF8E24AA), // hỏi
  Color(0xFFEF6C00), // ngã
  Color(0xFF2E7D32), // nặng
];
Color toneColor(int t) => _toneColors[t.clamp(0, 6)];

/// '1-3' → 「ngang + sắc」.
String comboName(String k) => '${kToneNames[int.parse(k[0])]} + ${kToneNames[int.parse(k[2])]}';

/// 조합을 실제로 읽는 법 — 남부에서 ngã 가 든 조합만.
String? comboReading(String k, {required bool south}) => south && k.contains('5') ? '남부에서는 ngã 를 hỏi 처럼 내요' : null;

class ToneDrillHubScreen extends StatefulWidget {
  const ToneDrillHubScreen({super.key});

  @override
  State<ToneDrillHubScreen> createState() => _ToneDrillHubScreenState();
}

class _ToneDrillHubScreenState extends State<ToneDrillHubScreen> {
  ToneDrillData? _d;
  final Map<String, int> _days = {};

  @override
  void initState() {
    super.initState();
    AppPrefs.dialectNotifier.addListener(_onDialect);
    AppPrefs.selfAddr.addListener(_reload);
    _reload();
  }

  @override
  void dispose() {
    AppPrefs.dialectNotifier.removeListener(_onDialect);
    AppPrefs.selfAddr.removeListener(_reload);
    super.dispose();
  }

  void _onDialect() {
    if (mounted) setState(() {});
  }

  Future<void> _reload() async {
    final d = await PitchCoach.instance.data();
    for (final c in d.combos) {
      for (final w in c.words) {
        _days[w.vi] = await PitchCoach.instance.days(w.vi);
      }
    }
    for (final p in [...d.allPhrases, ...d.tri]) {
      for (final w in p.words) {
        _days[w.vi] = await PitchCoach.instance.days(w.vi);
      }
    }
    if (mounted) setState(() => _d = d);
  }

  Future<void> _open(Widget w) async {
    await openFull(context, (_) => w); // 연습은 전체 화면
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    final d = _d;
    return Scaffold(
      backgroundColor: AppTheme.washed,
      appBar: AppBar(
        backgroundColor: AppTheme.washed,
        foregroundColor: AppTheme.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: const Text('성조연습', style: TextStyle(color: AppTheme.ink, fontSize: 17, fontWeight: FontWeight.w800)),
        actions: const [Padding(padding: EdgeInsets.only(right: 14), child: Center(child: DialectToggle()))],
      ),
      body: d == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(padding: EdgeInsets.fromLTRB(16, 8, 16, 24 + bottomInset(context)), children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: AppTheme.card, borderRadius: BorderRadius.circular(AppTheme.rLg), border: Border.all(color: AppTheme.line)),
                child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('낱말 2개 → 3개 → 4개 → 문장', style: TextStyle(color: AppTheme.ink, fontSize: 15, fontWeight: FontWeight.w800)),
                  SizedBox(height: 6),
                  Text(
                    '성조 조합을 골라 두 음절 낱말을 따라 말해요. 처음엔 2개만 번갈아 나오고, 몇 번 말하면 하나씩 늘어나요. 마지막엔 문장이에요.\n'
                    '곡선과 점수는 참고용이에요. 낱말마다 하루 한 번씩, 5일 동안 말해 보면 완료예요.\n'
                    '녹음은 이 기기 안에서만 분석해요.',
                    style: TextStyle(color: AppTheme.ink2, fontSize: 12.5, height: 1.5),
                  ),
                ]),
              ),
              const SizedBox(height: 6),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(radius: 18, backgroundColor: AppTheme.blue, child: Text('🔤', style: TextStyle(fontSize: 16))),
                title: const Text('준비: 한 음절 성조', style: TextStyle(fontWeight: FontWeight.w700, color: AppTheme.ink)),
                subtitle: const Text('글자와 발음에서 성조를 하나씩 들어 보기', style: TextStyle(fontSize: 12)),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => openPane(context, (_) => const AlphabetScreen()),
              ),
              // 「자주 쓰는 짧은 문장」 묶음은 뺐다(사용자 2026-12-03) — L0 과정·문장 말하기에서 연습한다
              const Padding(
                padding: EdgeInsets.fromLTRB(2, 18, 2, 0),
                child: Text('성조 조합(두 음절 낱말)', style: TextStyle(color: AppTheme.muted, fontSize: 12.5, fontWeight: FontWeight.w700, letterSpacing: 0.5)),
              ),
              for (final t in [for (var t = 1; t <= 6; t++) if (!(AppPrefs.isSouth && t == 5)) t]) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(2, 14, 2, 4),
                  child: Row(children: [
                    Container(width: 10, height: 10, decoration: BoxDecoration(color: toneColor(t), shape: BoxShape.circle)),
                    const SizedBox(width: 8),
                    Text('앞 음절 ${kToneNames[t]}', style: const TextStyle(color: AppTheme.ink, fontSize: 13.5, fontWeight: FontWeight.w800)),
                    const SizedBox(width: 6),
                    Text(kToneHints[t], style: const TextStyle(color: AppTheme.muted, fontSize: 11.5)),
                  ]),
                ),
                for (final c in d.combos.where((c) => c.first == t && !(AppPrefs.isSouth && c.second == 5))) _comboTile(c),
              ],
              // 세 음절 연습(사용자 2026-12-03) — 두 음절 조합 다음 단계. 앞 음절 성조별 묶음.
              if (d.tri.isNotEmpty) ...[
                const Padding(
                  padding: EdgeInsets.fromLTRB(2, 22, 2, 2),
                  child: Text('세 음절 연습', style: TextStyle(color: AppTheme.muted, fontSize: 12.5, fontWeight: FontWeight.w700, letterSpacing: 0.5)),
                ),
                for (final p in d.tri) _triTile(p),
              ],
            ]),
    );
  }

  // ignore: unused_element
  Widget _phraseTile(DrillPhraseSet p) {
    final ws = p.words;
    final done = ws.where((w) => (_days[w.vi] ?? 0) >= PitchCoach.daysToFinish).length;
    final all = done == ws.length;
    return ListTile(
      key: ValueKey('tone-phrase-${p.title}'),
      contentPadding: EdgeInsets.zero,
      leading: Container(
        width: 42,
        height: 42,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: AppTheme.green, borderRadius: BorderRadius.circular(10), border: Border.all(color: all ? AppTheme.langVi : AppTheme.line, width: all ? 2 : 1)),
        child: all ? const Icon(Icons.check, color: AppTheme.langVi) : const Text('💬', style: TextStyle(fontSize: 18)),
      ),
      title: Text('${p.title} · ${ws.length}개', style: const TextStyle(fontWeight: FontWeight.w800, color: AppTheme.ink)),
      subtitle: Text('${ws.take(3).map((w) => w.vi).join(' · ')} …  완료 $done/${ws.length}', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => _open(TonePhraseScreen(set: p)),
    );
  }

  Widget _triTile(DrillPhraseSet p) {
    final ws = p.words;
    final t = int.tryParse(p.title) ?? 1;
    final done = ws.where((w) => (_days[w.vi] ?? 0) >= PitchCoach.daysToFinish).length;
    final all = done == ws.length;
    return ListTile(
      key: ValueKey('tone-tri-$t'),
      contentPadding: EdgeInsets.zero,
      leading: Container(
        width: 42,
        height: 42,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: toneColor(t).withValues(alpha: 0.3), borderRadius: BorderRadius.circular(10), border: Border.all(color: all ? AppTheme.langVi : AppTheme.line, width: all ? 2 : 1)),
        child: all ? const Icon(Icons.check, color: AppTheme.langVi) : Text('$t··', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppTheme.ink)),
      ),
      title: Text('앞 음절 ${kToneNames[t]} · ${ws.length}개', style: const TextStyle(fontWeight: FontWeight.w800, color: AppTheme.ink)),
      subtitle: Text('${ws.take(3).map((w) => w.vi).join(' · ')} …  완료 $done/${ws.length}', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => _open(TonePhraseScreen(set: DrillPhraseSet('세 음절 · 앞 ${kToneNames[t]}', p.rounds), unit: '말')),
    );
  }

  Widget _comboTile(DrillCombo c) {
    final ws = c.words;
    final done = ws.where((w) => (_days[w.vi] ?? 0) >= PitchCoach.daysToFinish).length;
    final all = done == ws.length;
    final reading = comboReading(c.cell, south: AppPrefs.isSouth);
    return ListTile(
      key: ValueKey('tone-combo-${c.cell}'),
      contentPadding: EdgeInsets.zero,
      leading: Container(
        width: 42,
        height: 42,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          gradient: LinearGradient(colors: [toneColor(c.first).withValues(alpha: 0.3), toneColor(c.second).withValues(alpha: 0.3)]),
          border: Border.all(color: all ? AppTheme.langVi : AppTheme.line, width: all ? 2 : 1),
        ),
        child: all ? const Icon(Icons.check, color: AppTheme.langVi) : Text('${c.first}·${c.second}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppTheme.ink)),
      ),
      title: Text(comboName(c.cell), style: const TextStyle(fontWeight: FontWeight.w800, color: AppTheme.ink)),
      subtitle: Text('${reading == null ? '' : '$reading\n'}${ws.take(4).map((w) => w.vi).join(' · ')}${ws.length > 4 ? ' …' : ''}  완료 $done/${ws.length}', style: const TextStyle(fontSize: 12)),
      isThreeLine: reading != null,
      trailing: const Icon(Icons.chevron_right),
      onTap: () => _open(ToneComboScreen(combo: c)),
    );
  }
}

// 판정은 참고용 — 빨강·「다시」 없이.
const _good = Color(0xFF2E7D32), _close = Color(0xFFF9A825), _off = Color(0xFF78909C);
Color _scoreColor(double? s) => s == null ? _off : s >= 0.7 ? _good : s >= 0.4 ? _close : _off;

/// 조합 하나: 아직 완료 안 된 낱말이 있는 첫 묶음부터 바로 시작.
class ToneComboScreen extends StatefulWidget {
  const ToneComboScreen({super.key, required this.combo});
  final DrillCombo combo;

  @override
  State<ToneComboScreen> createState() => _ToneComboScreenState();
}

class _ToneComboScreenState extends State<ToneComboScreen> {
  int? _i;

  @override
  void initState() {
    super.initState();
    () async {
      final rs = widget.combo.rounds;
      var i = 0;
      for (; i < rs.length; i++) {
        var open = false;
        for (final w in rs[i].words) {
          if (await PitchCoach.instance.days(w.vi) < PitchCoach.daysToFinish) open = true;
        }
        if (open) break;
      }
      if (mounted) setState(() => _i = i < rs.length ? i : 0);
    }();
  }

  @override
  Widget build(BuildContext context) {
    final i = _i;
    if (i == null) return const Scaffold(backgroundColor: AppTheme.washed, body: Center(child: CircularProgressIndicator()));
    final n = widget.combo.rounds.length;
    return ToneRoundScreen(
      key: ValueKey(i),
      title: '${comboName(widget.combo.cell)} · 묶음 ${i + 1}/$n',
      round: widget.combo.rounds[i],
      last: i == n - 1,
      onNext: () => setState(() => _i = (i + 1) % n),
    );
  }
}

/// 짧은 문장 묶음: 아직 완료 안 된 문장이 있는 첫 묶음부터.
class TonePhraseScreen extends StatefulWidget {
  const TonePhraseScreen({super.key, required this.set, this.unit = '문장'});
  final DrillPhraseSet set;
  final String unit;

  @override
  State<TonePhraseScreen> createState() => _TonePhraseScreenState();
}

class _TonePhraseScreenState extends State<TonePhraseScreen> {
  int? _i;

  @override
  void initState() {
    super.initState();
    () async {
      final rs = widget.set.rounds;
      var i = 0;
      for (; i < rs.length; i++) {
        var open = false;
        for (final w in rs[i].words) {
          if (await PitchCoach.instance.days(w.vi) < PitchCoach.daysToFinish) open = true;
        }
        if (open) break;
      }
      if (mounted) setState(() => _i = i < rs.length ? i : 0);
    }();
  }

  @override
  Widget build(BuildContext context) {
    final i = _i;
    if (i == null) return const Scaffold(backgroundColor: AppTheme.washed, body: Center(child: CircularProgressIndicator()));
    final n = widget.set.rounds.length;
    return ToneRoundScreen(
      key: ValueKey(i),
      title: '${widget.set.title} · 묶음 ${i + 1}/$n',
      round: widget.set.rounds[i],
      last: i == n - 1,
      unit: widget.unit,
      onNext: () => setState(() => _i = (i + 1) % n),
    );
  }
}

/// 묶음 하나: 낱말 2개 → 3개 → 4개(낱말마다 이번에 [_perStep]번 말하면 하나 추가) → 문장(그 방언에 있으면).
class ToneRoundScreen extends StatefulWidget {
  const ToneRoundScreen({super.key, required this.title, required this.round, required this.onNext, this.last = false, this.unit = '낱말'});

  /// 화면에 적는 이름 — 낱말 묶음은 「낱말」, 짧은 문장 묶음은 「문장」.
  final String unit;
  final String title;
  final DrillRound round;
  final VoidCallback onNext;
  final bool last;

  @override
  State<ToneRoundScreen> createState() => _ToneRoundScreenState();
}

class _ToneRoundScreenState extends State<ToneRoundScreen> {
  static const _perStep = 3; // 이번 연습에서 낱말마다 이만큼 말하면 다음 낱말을 넣는다(판정과 무관)
  final _rnd = math.Random();
  int _active = 2;
  late final List<int> _tries = List.filled(widget.round.words.length, 0);
  final Map<String, int> _days = {};
  int _cur = 0;
  int? _last;
  bool _sentence = false;
  bool _recording = false;
  double _level = 0;
  DrillWord? _prevWord;
  WordResult? _prev;
  SentenceResult? _sres;
  String? _note;

  List<DrillWord> get _ws => widget.round.words;
  DrillWord get _w => _ws[_cur];
  bool get _south => AppPrefs.isSouth;

  @override
  void initState() {
    super.initState();
    () async {
      for (final w in _ws) {
        _days[w.vi] = await PitchCoach.instance.days(w.vi);
      }
      if (mounted) setState(() {});
    }();
    WidgetsBinding.instance.addPostFrameCallback((_) => _say());
  }

  /// 낱말이 바뀔 때마다 먼저 들려준다.
  void _say() {
    if (mounted && !_sentence && !_recording) speakPhrase(_w.vi);
  }

  @override
  void dispose() {
    ToneRecorder.instance.cancel();
    DialogueAudio.instance.stop();
    SpeechService.instance.stop();
    super.dispose();
  }

  /// 앞 낱말도 계속 섞되, 이번에 덜 말한 낱말을 더 자주.
  int _pick() {
    final idx = [for (var i = 0; i < _active; i++) if (i != _last || _active == 1) i];
    final wt = [for (final i in idx) 1.0 + 2 * math.max(0, _perStep - _tries[i])];
    var x = _rnd.nextDouble() * wt.reduce((a, b) => a + b);
    for (var k = 0; k < idx.length; k++) {
      x -= wt[k];
      if (x <= 0) return idx[k];
    }
    return idx.last;
  }

  void _next() {
    setState(() {
      _last = _cur;
      _cur = _pick();
    });
    _say();
  }

  void _advance() {
    if (_active < _ws.length) {
      setState(() {
        _active++;
        _last = _cur;
        _cur = _active - 1; // 새 낱말을 먼저 한 번
        _note = '새 ${widget.unit} 추가 — 이제 $_active개';
      });
      _say();
    } else if (widget.round.sentence != null) {
      setState(() {
        _sentence = true;
        _note = null;
      });
      _playSentence();
    } else {
      setState(() => _note = '이 묶음의 ${widget.unit}을 다 말해 봤어요');
    }
  }

  Future<bool> _mic() async {
    if (await ToneRecorder.instance.hasPermission()) return true;
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('마이크 권한이 필요해요.')));
    }
    return false;
  }

  Future<void> _recordWord() async {
    if (_recording || !await _mic()) return;
    await SpeechService.instance.stop();
    final w = _w;
    setState(() => (_recording = true, _note = null));
    WordResult r;
    try {
      r = await PitchCoach.instance.scoreWord(w, onLevel: (l) => mounted ? setState(() => _level = l) : null);
    } catch (_) {
      r = const WordResult([]);
    }
    if (!mounted) return;
    if (!r.valid) {
      setState(() => (_recording = false, _note = '소리를 잘 못 들었어요 — 또렷하게 한 번 더 말해 봐요'));
      return;
    }
    await PitchCoach.instance.countPractice(w.vi); // 판정과 무관하게 연습으로 센다(하루 한 번)
    final days = await PitchCoach.instance.days(w.vi);
    if (!mounted) return;
    setState(() {
      _recording = false;
      _prevWord = w;
      _prev = r;
      _days[w.vi] = days;
      _tries[_cur]++;
    });
    if ([for (var i = 0; i < _active; i++) _tries[i]].every((t) => t >= _perStep)) {
      _advance();
    } else {
      _next(); // 말하고 나면 바로 다음 낱말
    }
  }

  Future<void> _recordSentence() async {
    final s = widget.round.sentence;
    if (s == null || _recording || !await _mic()) return;
    await DialogueAudio.instance.stop();
    setState(() => (_recording = true, _sres = null));
    SentenceResult r;
    try {
      r = await PitchCoach.instance.scoreSentence(s, onLevel: (l) => mounted ? setState(() => _level = l) : null);
    } catch (_) {
      r = SentenceResult(null, null);
    }
    if (mounted) setState(() => (_recording = false, _sres = r));
  }

  Future<void> _playSentence() async {
    final s = widget.round.sentence;
    if (s == null) return;
    if (!await DialogueAudio.instance.play(s.ep, s.turn)) await SpeechService.instance.speak(s.vi);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.washed,
      appBar: AppBar(
        backgroundColor: AppTheme.washed,
        foregroundColor: AppTheme.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(widget.title, style: const TextStyle(color: AppTheme.ink, fontSize: 16, fontWeight: FontWeight.w800)),
      ),
      body: SafeArea(
        top: false,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          _steps(),
          const SizedBox(height: 12),
          if (_note != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(_note!, style: const TextStyle(color: AppTheme.accentInk, fontWeight: FontWeight.w700)),
            ),
          if (!_sentence) ..._wordView() else ..._sentenceView(),
        ]),
      ),
    );
  }

  Widget _steps() {
    final hasSentence = widget.round.sentence != null;
    final labels = ['${widget.unit} 2개', '3개', '4개', if (hasSentence) '문장'];
    final at = _sentence ? 3 : _active - 2;
    return Row(children: [
      for (var i = 0; i < labels.length; i++) ...[
        Expanded(
          child: InkWell(
            // 잠금 없음 — 단계를 눌러 옮겨 갈 수 있다
            onTap: _recording
                ? null
                : () => setState(() {
                      _sentence = i == 3;
                      if (i < 3) {
                        _active = math.min(i + 2, _ws.length);
                        if (_cur >= _active) _cur = 0;
                      } else {
                        _playSentence();
                      }
                    }),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 7),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                color: i < at ? AppTheme.green : i == at ? AppTheme.purple : AppTheme.card,
                border: Border.all(color: i == at ? AppTheme.accent : AppTheme.line),
              ),
              child: Text(labels[i], style: TextStyle(fontSize: 12, fontWeight: i == at ? FontWeight.w800 : FontWeight.w500, color: AppTheme.ink)),
            ),
          ),
        ),
        if (i < labels.length - 1) const SizedBox(width: 4),
      ],
    ]);
  }

  /// 낱말 칩: 연습한 날 ●(5일이면 완료).
  Widget _wordChip(int i) {
    final w = _ws[i], d = _days[w.vi] ?? 0;
    const n = PitchCoach.daysToFinish;
    return Chip(
      visualDensity: VisualDensity.compact,
      backgroundColor: i == _cur ? AppTheme.purple : AppTheme.card,
      side: const BorderSide(color: AppTheme.line),
      label: Text(d >= n ? '${w.vi}  ✓' : '${w.vi}  ${'●' * d}${'○' * (n - d)}', style: const TextStyle(fontSize: 12, color: AppTheme.ink)),
    );
  }

  Widget _buttons({required VoidCallback onListen, required VoidCallback onRecord}) => Row(children: [
        Expanded(child: OutlinedButton.icon(onPressed: _recording ? null : onListen, icon: const Icon(Icons.volume_up), label: const Text('듣기'))),
        const SizedBox(width: 8),
        Expanded(
          flex: 2,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: _recording ? AppTheme.accentInk : AppTheme.accent),
            onPressed: _recording ? null : onRecord,
            icon: Icon(_recording ? Icons.graphic_eq : Icons.mic),
            label: Text(_recording ? '말하세요…' : '따라 말하기'),
          ),
        ),
      ]);

  List<Widget> _wordView() {
    final w = _w, syl = w.syllables;
    final note = dialectNote(w.tones, south: _south);
    final hasSentence = widget.round.sentence != null;
    return [
      Wrap(spacing: 6, runSpacing: 6, children: [for (var i = 0; i < _active && i < _ws.length; i++) _wordChip(i)]),
      const SizedBox(height: 4),
      const Text('● = 연습한 날(하루 한 번 셈) · 5일이면 완료', style: TextStyle(fontSize: 10.5, color: AppTheme.muted)),
      const SizedBox(height: 14),
      Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            for (var i = 0; i < syl.length; i++)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Text(syl[i], style: TextStyle(fontSize: 46, fontWeight: FontWeight.w800, color: toneColor(w.tones[i]))),
              ),
          ]),
        ),
      ),
      Center(child: Text(w.rd, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppTheme.accentInk))),
      Center(child: Text(w.ko, style: const TextStyle(fontSize: 13, color: AppTheme.ink2))),
      if (note != null)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(note, key: const ValueKey('dialect-note'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, height: 1.4, fontWeight: FontWeight.w600, color: AppTheme.accentInk)),
        ),
      const SizedBox(height: 10),
      // 말하기 전에 이 낱말의 목표 곡선부터 보여 준다(지금 방언에서 실제로 내는 모양)
      SizedBox(height: 116, child: CustomPaint(key: const ValueKey('target-graph'), painter: _SylPainter(w.tones, null, _south), size: Size.infinite)),
      const SizedBox(height: 12),
      _buttons(onListen: () => speakPhrase(w.vi), onRecord: _recordWord),
      if (_recording) Padding(padding: const EdgeInsets.only(top: 8), child: LinearProgressIndicator(value: (_level * 6).clamp(0.0, 1.0))),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        TextButton(onPressed: _recording ? null : _next, child: Text('다음 ${widget.unit}')),
        TextButton(
          onPressed: _recording ? null : (_active < _ws.length || hasSentence ? _advance : widget.onNext),
          child: Text(_active < _ws.length ? '${widget.unit} 하나 더' : hasSentence ? '문장으로' : (widget.last ? '처음 묶음으로' : '다음 묶음')),
        ),
      ]),
      if (_prev != null && _prevWord != null) ..._prevView(_prevWord!, _prev!),
    ];
  }

  /// 방금 말한 낱말 — 참고용 곡선·점수.
  List<Widget> _prevView(DrillWord w, WordResult r) {
    final syl = w.syllables;
    return [
      const SizedBox(height: 8),
      const Divider(height: 1, color: AppTheme.line),
      const SizedBox(height: 10),
      Row(children: [
        Text('방금: ${w.vi}', style: const TextStyle(fontWeight: FontWeight.w800, color: AppTheme.ink)),
        const SizedBox(width: 8),
        const Text('(참고용)', style: TextStyle(fontSize: 11, color: AppTheme.muted)),
      ]),
      const SizedBox(height: 6),
      Builder(builder: (_) {
        final sc = [for (final x in r.syllables) if (x.score != null) x.score!];
        final good = sc.isNotEmpty && sc.length == r.syllables.length && sc.every((v) => v >= 0.7);
        return Container(
          key: const ValueKey('tone-verdict'),
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(color: (good ? _good : _close).withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
          child: Text(good ? '잘했어요! 👏' : '조금 더 연습해요 💪', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: good ? _good : _close)),
        );
      }),
      SizedBox(height: 120, child: CustomPaint(painter: _SylPainter(w.tones, r, _south), size: Size.infinite)),
      const SizedBox(height: 4),
      const Text('채운 곡선 = 목표 · 선 = 내 소리(평소 내 음높이 기준)', style: TextStyle(fontSize: 10.5, color: AppTheme.muted)),
      const SizedBox(height: 6),
      Wrap(spacing: 6, runSpacing: 6, children: [
        for (var i = 0; i < r.syllables.length && i < syl.length; i++)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              color: _scoreColor(r.syllables[i].score).withValues(alpha: 0.12),
              border: Border.all(color: _scoreColor(r.syllables[i].score)),
            ),
            child: Text(
              r.syllables[i].score == null ? '${syl[i]} · 소리가 짧았어요' : '${syl[i]} · 모양 ${(r.syllables[i].score! * 100).round()}',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _scoreColor(r.syllables[i].score)),
            ),
          ),
      ]),
    ];
  }

  List<Widget> _sentenceView() {
    final s = widget.round.sentence!;
    final r = _sres;
    return [
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: AppTheme.card, borderRadius: BorderRadius.circular(AppTheme.rLg), border: Border.all(color: AppTheme.line)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(s.vi, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppTheme.ink, height: 1.3)),
          const SizedBox(height: 4),
          if (s.rd.isNotEmpty) Text(s.rd, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: AppTheme.accentInk)),
          Text(s.ko, style: const TextStyle(fontSize: 13, color: AppTheme.ink2)),
        ]),
      ),
      const SizedBox(height: 12),
      SizedBox(height: 150, child: CustomPaint(painter: _SentPainter(s.ref, r?.mine), size: Size.infinite)),
      const SizedBox(height: 4),
      const Text('채운 곡선 = 회화 음성 · 선 = 내 소리 — 문장은 판정 없이 겹쳐 보기만 해요', style: TextStyle(fontSize: 10.5, color: AppTheme.muted)),
      if (r != null)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            r.match == null
                ? '소리를 잘 못 들었어요 — 또렷하게 한 번 더 말해 봐요'
                : '${r.match!.score >= 0.7 ? '잘했어요! 👏' : '조금 더 연습해요 💪'}  참고 점수 ${(r.match!.score * 100).round()}',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppTheme.ink),
          ),
        ),
      const SizedBox(height: 14),
      _buttons(onListen: _playSentence, onRecord: _recordSentence),
      if (_recording) Padding(padding: const EdgeInsets.only(top: 8), child: LinearProgressIndicator(value: (_level * 6).clamp(0.0, 1.0))),
      const SizedBox(height: 8),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        TextButton(onPressed: _recording ? null : () => setState(() => (_sentence = false, _sres = null)), child: const Text('낱말로 돌아가기')),
        FilledButton(onPressed: _recording ? null : widget.onNext, child: Text(widget.last ? '처음 묶음으로' : '다음 묶음')),
      ]),
    ];
  }
}

/// 그래프 세로 범위(반음, 위아래). 내 소리가 이 밖으로 나가면 범위를 넓혀 모양이 납작하게 잘리지 않게 한다.
double _yMax = 8.0;
const _labelH = 16.0; // 칸 위 성조 이름 자리
double _y(double st, Size s) {
  final half = (s.height - _labelH) / 2 - 6;
  return _labelH + (s.height - _labelH) / 2 - (st.clamp(-_yMax, _yMax) / _yMax) * half;
}

double _rangeFor(Iterable<double> mine) {
  var m = 8.0;
  for (final v in mine) {
    if (v.abs() > m) m = v.abs();
  }
  return m.clamp(8.0, 24.0) + (m > 8 ? 1 : 0);
}

void _frame(Canvas c, Size s) {
  c.drawRRect(RRect.fromRectAndRadius(Offset.zero & s, const Radius.circular(10)), Paint()..color = AppTheme.card);
  c.drawLine(Offset(0, _y(0, s)), Offset(s.width, _y(0, s)), Paint()..color = AppTheme.line..strokeWidth = 1);
}

void _boxLabel(Canvas c, String text, Rect box, Color color) {
  final tp = TextPainter(text: TextSpan(text: text, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: color)), textDirection: TextDirection.ltr, maxLines: 1, ellipsis: '…')
    ..layout(maxWidth: box.width);
  tp.paint(c, Offset(box.left + (box.width - tp.width) / 2, 2));
}

void _curve(Canvas c, List<double> v, Rect box, Size s, Paint p) {
  if (v.length < 2) return;
  final pts = [for (var i = 0; i < v.length; i++) Offset(box.left + box.width * i / (v.length - 1), _y(v[i], s))];
  final path = Path()..moveTo(pts.first.dx, pts.first.dy);
  for (final o in pts.skip(1)) {
    path.lineTo(o.dx, o.dy);
  }
  c.drawPath(path, p..style = PaintingStyle.stroke..strokeJoin = StrokeJoin.round);
}

/// 목표 곡선 = 아래가 채워진 그래프(사용자 지시 「긴 막대선 말고 아래가 채워진 그래프」).
void _area(Canvas c, List<double> v, Rect box, Size s, Color color) {
  if (v.length < 2) return;
  final pts = [for (var i = 0; i < v.length; i++) Offset(box.left + box.width * i / (v.length - 1), _y(v[i], s))];
  final line = Path()..moveTo(pts.first.dx, pts.first.dy);
  for (var i = 0; i + 1 < pts.length; i++) {
    final m = Offset((pts[i].dx + pts[i + 1].dx) / 2, (pts[i].dy + pts[i + 1].dy) / 2);
    line.quadraticBezierTo(pts[i].dx, pts[i].dy, m.dx, m.dy);
  }
  line.lineTo(pts.last.dx, pts.last.dy);
  final fill = Path.from(line)
    ..lineTo(pts.last.dx, s.height)
    ..lineTo(pts.first.dx, s.height)
    ..close();
  c.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [color.withValues(alpha: 0.45), color.withValues(alpha: 0.08)])
            .createShader(Offset.zero & s));
  c.drawPath(
      line,
      Paint()
        ..color = color.withValues(alpha: 0.9)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round);
}

class _SylPainter extends CustomPainter {
  _SylPainter(this.tones, this.result, this.south);
  final List<int> tones;
  final WordResult? result;
  final bool south;

  @override
  void paint(Canvas c, Size s) {
    final r = result;
    _yMax = _rangeFor([
      if (r != null)
        for (final x in r.syllables) ...?x.contour?.st,
    ]);
    _frame(c, s);
    final n = tones.length, w = s.width / n;
    for (var i = 0; i < n; i++) {
      final box = Rect.fromLTWH(i * w + 8, 0, w - 16, s.height);
      if (i > 0) c.drawLine(Offset(i * w, 0), Offset(i * w, s.height), Paint()..color = AppTheme.line);
      // 남부에서 ngã 는 hỏi 모양·색으로 그린다
      final shown = south && tones[i] == 5 ? 4 : tones[i];
      _area(c, idealTone(tones[i], south: south), box, s, toneColor(shown));
      _boxLabel(c, surfaceLabel(tones[i], south: south), box, toneColor(shown));
      if (r != null && i < r.syllables.length && r.syllables[i].contour != null) {
        _curve(c, r.syllables[i].contour!.st, box, s,
            Paint()
              ..color = _scoreColor(r.syllables[i].score)
              ..strokeWidth = 3.5
              ..strokeCap = StrokeCap.round);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SylPainter o) => o.result != result || o.tones != tones || o.south != south;
}

class _SentPainter extends CustomPainter {
  _SentPainter(this.ref, this.mine);
  final Contour ref;
  final Contour? mine;

  @override
  void paint(Canvas c, Size s) {
    _yMax = _rangeFor([...ref.centered().st, ...?mine?.centered().st]);
    _frame(c, s);
    final box = Rect.fromLTWH(8, 0, s.width - 16, s.height);
    _area(c, ref.centered().st, box, s, AppTheme.muted);
    final m = mine;
    if (m != null) _curve(c, m.centered().st, box, s, Paint()..color = AppTheme.accent..strokeWidth = 3..strokeCap = StrokeCap.round);
  }

  @override
  bool shouldRepaint(covariant _SentPainter o) => o.mine != mine || o.ref != ref;
}
