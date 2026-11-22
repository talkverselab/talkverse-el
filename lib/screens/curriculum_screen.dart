import 'dart:math';

import 'package:flutter/material.dart';

import '../core/app_prefs.dart';
import '../core/theme.dart';
import '../data/models/dialogue.dart';
import '../data/repositories/dialogue_repository.dart';
import '../services/curriculum_store.dart';
import '../services/dialogue_audio.dart';
import '../widgets/episode_play_pane.dart';

/// 토크버스 커리큘럼 — 기준 `~/talkverse/CURRICULUM_SPEC.md`(전 언어 같은 메뉴).
/// 레벨 고르기 → 다이얼로그 3·5·10개 골라 코스 → 편마다 듣기·확인 문제 → 복습(1·3·7일) → 코스 시험 80% 이상 통과.

/// 이 앱의 회화 레벨(있는 것만). R1 = 새 회화(방언별), R2 = 챗 대화.
class CurLevel {
  final String code, label;
  final DialogueRepository repo;
  const CurLevel(this.code, this.label, this.repo);
}

final curLevels = [
  CurLevel('R1', '기초 회화', DialogueRepository.fresh),
  CurLevel('R2', '챗 대화', DialogueRepository.r2),
];

CurLevel _levelOf(String? code) => curLevels.firstWhere((l) => l.code == code, orElse: () => curLevels.first);
String? _nextLevel(String code) {
  final i = curLevels.indexWhere((l) => l.code == code);
  return i >= 0 && i + 1 < curLevels.length ? curLevels[i + 1].code : null;
}

String dialogueIdOf(DialogueRepository r, Dialogue d) => '${r.key}:${d.ref}';
String lineIdOf(String did, int i) => '$did#$i';

// ───────────────────────── 문제 ─────────────────────────

class CurQ {
  final String lineId, dialogueId;
  final DialogueLine line;
  final bool viToKo; // true = 베트남어 보고 뜻 고르기, false = 뜻 보고 베트남어 고르기
  final List<String> options;
  final int answer;
  const CurQ(this.lineId, this.dialogueId, this.line, this.viToKo, this.options, this.answer);
}

/// 줄들로 4지선다 문제를 만든다. 오답 보기는 [pool] 의 다른 줄에서.
List<CurQ> makeQuestions(List<(String lineId, String did, DialogueLine line)> lines, List<DialogueLine> pool, int max, Random rnd) {
  final usable = lines.where((e) => e.$3.viText.trim().isNotEmpty && e.$3.koText.trim().isNotEmpty).toList()..shuffle(rnd);
  final out = <CurQ>[];
  for (final e in usable.take(max)) {
    final viToKo = out.length.isEven;
    String text(DialogueLine l) => viToKo ? l.koText : l.viText;
    final ans = text(e.$3);
    final others = <String>{};
    final cand = [...pool]..shuffle(rnd);
    for (final l in cand) {
      final t = text(l);
      if (t.trim().isEmpty || t == ans) continue;
      others.add(t);
      if (others.length >= 3) break;
    }
    final opts = [ans, ...others]..shuffle(rnd);
    out.add(CurQ(e.$1, e.$2, e.$3, viToKo, opts, opts.indexOf(ans)));
  }
  return out;
}

List<(String, String, DialogueLine)> _linesOf(DialogueRepository r, Dialogue d) {
  final did = dialogueIdOf(r, d);
  return [for (var i = 0; i < d.lines.length; i++) (lineIdOf(did, i), did, d.lines[i])];
}

// ───────────────────────── 메인 화면 ─────────────────────────

class CurriculumScreen extends StatefulWidget {
  const CurriculumScreen({super.key});

  @override
  State<CurriculumScreen> createState() => _CurriculumScreenState();
}

class _CurriculumScreenState extends State<CurriculumScreen> {
  final st = CurriculumStore.instance;
  bool _loading = true;
  bool _pickLevel = false;
  bool _confirmNew = false; // 「새 코스」 — 지금 코스를 버릴지 화면 안에서 묻기
  List<Dialogue> _all = const [];
  int _pickN = 5;
  final Set<String> _picked = {};

  CurLevel get lv => _levelOf(st.level);

  @override
  void initState() {
    super.initState();
    st.changed.addListener(_rebuild);
    AppPrefs.dialectNotifier.addListener(_reload);
    _init();
  }

  @override
  void dispose() {
    st.changed.removeListener(_rebuild);
    AppPrefs.dialectNotifier.removeListener(_reload);
    super.dispose();
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  Future<void> _init() async {
    await st.ensureLoaded();
    _pickLevel = st.level == null;
    await _reload();
  }

  Future<void> _reload() async {
    setState(() => _loading = true);
    List<Dialogue> all;
    try {
      all = await lv.repo.load();
    } catch (_) {
      all = const [];
    }
    if (!mounted) return;
    setState(() {
      _all = all;
      _loading = false;
    });
  }

  Dialogue? _byId(String did) {
    for (final d in _all) {
      if (dialogueIdOf(lv.repo, d) == did) return d;
    }
    return null;
  }

  List<String> get _levelIds => [for (final d in _all) dialogueIdOf(lv.repo, d)];

  Future<void> _chooseLevel(CurLevel l) async {
    await st.setLevel(l.code);
    _picked.clear();
    setState(() => _pickLevel = false);
    await _reload();
  }

  void _recommend() {
    final ids = CurriculumStore.recommend([for (final d in _all) (dialogueIdOf(lv.repo, d), d.topic)], st.passedDialogues, _pickN);
    setState(() => _picked
      ..clear()
      ..addAll(ids));
  }

  Future<void> _start() async {
    final ids = [for (final d in _all) if (_picked.contains(dialogueIdOf(lv.repo, d))) dialogueIdOf(lv.repo, d)];
    if (ids.isEmpty) return;
    await st.startCourse(ids);
    setState(() {
      _picked.clear();
      _confirmNew = false;
    });
  }

  Future<void> _open(Widget w) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => w));
    if (mounted) setState(() {});
  }

  Future<void> _exam() async {
    final ds = [for (final id in st.courseIds) _byId(id)].whereType<Dialogue>().toList();
    if (ds.isEmpty) return;
    final rnd = Random();
    final per = (30 ~/ ds.length).clamp(3, 10);
    final pool = [for (final d in _all) ...d.lines];
    final qs = <CurQ>[for (final d in ds) ...makeQuestions(_linesOf(lv.repo, d), pool, per, rnd)]..shuffle(rnd);
    final qs30 = qs.take(30).toList();
    await _open(_QuizScreen(
      title: '코스 시험',
      questions: qs30,
      onFinish: (wrong) async {
        final wrongD = {for (final q in wrong) q.dialogueId};
        return st.finishExam(qs30.length - wrong.length, qs30.length, wrongD,
            levelIds: _levelIds, nextLevel: _nextLevel(lv.code));
      },
      resultText: (score) => score >= CurriculumStore.passPercent
          ? '통과! $score점 — 코스 완료. 다음 코스를 골라 보세요.'
          : '$score점 — 80점부터 통과예요. 틀린 편을 다시 연습한 뒤 다시 시험을 봐요.',
    ));
    if (st.level != lv.code) await _reload();
  }

  Future<void> _review() async {
    final due = st.dueToday;
    if (due.isEmpty) return;
    // 줄 id = 저장소키:편ref#줄번호 — 저장소별로 원고를 읽어 찾는다
    final found = <(String, String, DialogueLine)>[];
    final pool = <DialogueLine>[];
    final missing = <String>[];
    final byRepo = <String, List<Dialogue>>{};
    for (final id in due) {
      final hash = id.lastIndexOf('#');
      final did = hash < 0 ? id : id.substring(0, hash);
      final idx = int.tryParse(hash < 0 ? '' : id.substring(hash + 1));
      final colon = did.indexOf(':');
      final repo = colon < 0 ? null : DialogueRepository.byKey(did.substring(0, colon));
      if (repo == null || idx == null) {
        missing.add(id);
        continue;
      }
      var ds = byRepo[repo.key];
      if (ds == null) {
        ds = byRepo[repo.key] = await repo.load().catchError((_) => <Dialogue>[]);
        pool.addAll([for (final d in ds) ...d.lines]);
      }
      final d = ds.where((d) => dialogueIdOf(repo, d) == did).firstOrNull;
      if (d == null || idx >= d.lines.length) {
        missing.add(id);
        continue;
      }
      found.add((id, did, d.lines[idx]));
    }
    if (missing.isNotEmpty) await st.dropReview(missing);
    final qs = makeQuestions(found, pool, found.length, Random());
    // 화면에 낼 수 없는 줄(빈 글)은 맞힌 것으로 넘긴다
    final asked = {for (final q in qs) q.lineId};
    for (final f in found) {
      if (!asked.contains(f.$1)) await st.answerReview(f.$1, true, save: false);
    }
    if (qs.isEmpty) {
      await st.flush();
      return;
    }
    await _open(_QuizScreen(
      title: '오늘 복습',
      questions: qs,
      onAnswer: (q, ok) => st.answerReview(q.lineId, ok),
      onFinish: (wrong) async => CurriculumStore.score(qs.length - wrong.length, qs.length),
      resultText: (score) => '복습 끝 — $score점. 틀린 줄은 내일 다시 나와요.',
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.washed,
      appBar: AppBar(
        backgroundColor: AppTheme.washed,
        foregroundColor: AppTheme.ink,
        elevation: 0,
        title: const Text('토크버스 커리큘럼', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
      ),
      body: _loading && !_pickLevel
          ? const Center(child: CircularProgressIndicator())
          : _pickLevel
              ? _levelPicker()
              : _main(),
    );
  }

  Widget _levelPicker() {
    final first = st.level == null;
    return ListView(padding: const EdgeInsets.all(20), children: [
      const Text('회화 레벨을 고르세요', style: TextStyle(color: AppTheme.ink, fontSize: 20, fontWeight: FontWeight.w800)),
      const SizedBox(height: 6),
      const Text('레벨 안에서 다이얼로그를 골라 코스를 만들어요. 처음이면 가장 낮은 레벨부터.', style: TextStyle(color: AppTheme.muted, fontSize: 13)),
      const SizedBox(height: 16),
      for (final l in curLevels)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _card(
            onTap: () => _chooseLevel(l),
            child: Row(children: [
              _badge(l.code),
              const SizedBox(width: 12),
              Expanded(child: Text(l.label, style: const TextStyle(color: AppTheme.ink, fontSize: 16, fontWeight: FontWeight.w700))),
              if (first && l == curLevels.first) _chip('추천', AppTheme.green),
              if (!first && st.level == l.code) _chip('지금', AppTheme.purple),
            ]),
          ),
        ),
    ]);
  }

  Widget _main() {
    return ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 28), children: [
      Row(children: [
        GestureDetector(onTap: () => setState(() => _pickLevel = true), child: Row(children: [_badge(lv.code), const SizedBox(width: 8), Text(lv.label, style: const TextStyle(color: AppTheme.ink, fontWeight: FontWeight.w700)), const Icon(Icons.expand_more, color: AppTheme.muted)])),
        const Spacer(),
        Text('통과 ${_levelIds.where(st.passedDialogues.contains).length}/${_all.length}편', style: const TextStyle(color: AppTheme.muted, fontSize: 12)),
      ]),
      const SizedBox(height: 14),
      _today(),
      const SizedBox(height: 18),
      if (st.hasCourse && !_confirmNew) ..._course() else if (_confirmNew) _confirm() else ..._picker(),
    ]);
  }

  Widget _today() {
    final due = st.dueToday.length;
    final avail = _levelIds.where((id) => !st.passedDialogues.contains(id)).length;
    final newLeft = st.newLeftToday(available: avail);
    final doneN = st.reviewDoneToday + st.newDoneToday;
    final total = doneN + due + newLeft;
    return _card(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text(due == 0 && newLeft == 0 ? '오늘 분량 끝' : '오늘: 복습 $due · 새 편 $newLeft', style: const TextStyle(color: AppTheme.ink, fontSize: 16, fontWeight: FontWeight.w800)),
          const Spacer(),
          if (st.streak > 0) Text('🔥 ${st.streak}일 연속', style: const TextStyle(color: AppTheme.ink2, fontSize: 12.5, fontWeight: FontWeight.w600)),
        ]),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(value: total == 0 ? 1 : doneN / total, minHeight: 8, backgroundColor: AppTheme.line, color: AppTheme.langVi),
        ),
        const SizedBox(height: 12),
        Row(children: [
          const Text('하루 목표', style: TextStyle(color: AppTheme.muted, fontSize: 12)),
          const SizedBox(width: 8),
          for (final g in CurriculumStore.goals.keys)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: ChoiceChip(
                label: Text('${CurriculumStore.goalLabels[g]} ${CurriculumStore.goals[g]}', style: const TextStyle(fontSize: 12)),
                selected: st.dailyGoal == g,
                onSelected: (_) => st.setDailyGoal(g),
                visualDensity: VisualDensity.compact,
              ),
            ),
        ]),
        if (due > 0) ...[
          const SizedBox(height: 8),
          SizedBox(width: double.infinity, child: FilledButton(onPressed: _review, child: Text('복습 $due줄 하기'))),
        ],
      ]),
    );
  }

  List<Widget> _course() {
    final ids = st.courseIds;
    final pr = st.practiced;
    final scores = st.examScores;
    return [
      Row(children: [
        Text('지금 코스 · ${ids.length}편', style: const TextStyle(color: AppTheme.ink, fontSize: 16, fontWeight: FontWeight.w800)),
        const Spacer(),
        TextButton(onPressed: () => setState(() => _confirmNew = true), child: const Text('새 코스')),
      ]),
      if (scores.isNotEmpty) Text('지난 시험 ${scores.last}점 — 틀린 편을 다시 연습하세요', style: const TextStyle(color: AppTheme.muted, fontSize: 12.5)),
      const SizedBox(height: 8),
      for (final id in ids)
        Builder(builder: (_) {
          final d = _byId(id);
          final done = pr.contains(id);
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _card(
              onTap: d == null ? null : () => _open(_PracticeScreen(repo: lv.repo, dialogue: d, pool: [for (final x in _all) ...x.lines])),
              child: Row(children: [
                Icon(done ? Icons.check_circle : Icons.radio_button_unchecked, color: done ? AppTheme.langVi : AppTheme.muted),
                const SizedBox(width: 12),
                Expanded(child: Text(d?.title ?? '(이 방언에 없는 편)', style: const TextStyle(color: AppTheme.ink, fontWeight: FontWeight.w700))),
                Text(done ? '연습 끝' : '연습하기', style: TextStyle(color: done ? AppTheme.muted : AppTheme.accent, fontSize: 12.5, fontWeight: FontWeight.w600)),
              ]),
            ),
          );
        }),
      const SizedBox(height: 8),
      SizedBox(
        width: double.infinity,
        child: FilledButton(
          onPressed: st.readyForExam ? _exam : null,
          child: Text(st.readyForExam ? '코스 시험 보기' : '모든 편을 연습하면 코스 시험이 열려요'),
        ),
      ),
    ];
  }

  Widget _confirm() => _card(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('지금 코스를 그만두고 새로 고를까요?', style: TextStyle(color: AppTheme.ink, fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          const Text('연습한 기록과 복습 줄은 남고, 이 코스의 시험 기록만 사라져요.', style: TextStyle(color: AppTheme.muted, fontSize: 13)),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: OutlinedButton(onPressed: () => setState(() => _confirmNew = false), child: const Text('계속하기'))),
            const SizedBox(width: 10),
            Expanded(
                child: FilledButton(
                    onPressed: () async {
                      await st.abandonCourse();
                      setState(() => _confirmNew = false);
                    },
                    child: const Text('새로 고르기'))),
          ]),
        ]),
      );

  List<Widget> _picker() {
    final passed = st.passedDialogues;
    if (_all.isEmpty) return [const Text('이 레벨에 회화가 아직 없어요.', style: TextStyle(color: AppTheme.muted))];
    return [
      const Text('다이얼로그 고르기', style: TextStyle(color: AppTheme.ink, fontSize: 16, fontWeight: FontWeight.w800)),
      const SizedBox(height: 8),
      Row(children: [
        for (final n in const [3, 5, 10])
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: ChoiceChip(label: Text('$n개'), selected: _pickN == n, onSelected: (_) => setState(() => _pickN = n)),
          ),
        const Spacer(),
        TextButton(onPressed: _recommend, child: const Text('추천으로 채우기')),
      ]),
      const SizedBox(height: 4),
      for (final d in _all)
        Builder(builder: (_) {
          final id = dialogueIdOf(lv.repo, d);
          final on = _picked.contains(id);
          return CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            value: on,
            onChanged: (v) => setState(() {
              if (v == true && _picked.length < _pickN) {
                _picked.add(id);
              } else {
                _picked.remove(id);
              }
            }),
            title: Text(d.title, style: const TextStyle(color: AppTheme.ink, fontWeight: FontWeight.w600)),
            subtitle: Text('${d.topic}${passed.contains(id) ? ' · ✓ 통과' : ''}', style: const TextStyle(color: AppTheme.muted, fontSize: 12)),
          );
        }),
      const SizedBox(height: 10),
      SizedBox(
        width: double.infinity,
        child: FilledButton(onPressed: _picked.isEmpty ? null : _start, child: Text('코스 시작 (${_picked.length}/$_pickN)')),
      ),
    ];
  }

  Widget _card({required Widget child, VoidCallback? onTap}) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.card,
            borderRadius: BorderRadius.circular(AppTheme.rLg),
            border: Border.all(color: AppTheme.ink.withValues(alpha: 0.05)),
          ),
          child: child,
        ),
      );

  Widget _badge(String code) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(color: AppTheme.ink, borderRadius: BorderRadius.circular(6)),
        child: Text(code, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800)),
      );

  Widget _chip(String t, Color bg) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
        child: Text(t, style: const TextStyle(color: AppTheme.ink, fontSize: 11.5, fontWeight: FontWeight.w700)),
      );
}

// ───────────────────────── 편 연습 ─────────────────────────

class _PracticeScreen extends StatelessWidget {
  final DialogueRepository repo;
  final Dialogue dialogue;
  final List<DialogueLine> pool;
  const _PracticeScreen({required this.repo, required this.dialogue, required this.pool});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.washed,
      appBar: AppBar(
        backgroundColor: AppTheme.washed,
        foregroundColor: AppTheme.ink,
        elevation: 0,
        title: Text(dialogue.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
      ),
      body: Column(children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 0, 16, 6),
          child: Text('① 전체 듣기 → 줄을 눌러 따라 말하기 → ② 확인 문제', style: TextStyle(color: AppTheme.muted, fontSize: 12.5)),
        ),
        Expanded(child: EpisodePlayPane(dialogue: dialogue, autoPlay: false)),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () {
                  final lines = _linesOf(repo, dialogue);
                  final qs = makeQuestions(lines, pool, 10, Random());
                  final did = dialogueIdOf(repo, dialogue);
                  Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
                    builder: (_) => _QuizScreen(
                      title: '확인 문제',
                      questions: qs,
                      onFinish: (wrong) async {
                        await CurriculumStore.instance.finishPractice(did, [for (final l in lines) l.$1], {for (final q in wrong) q.lineId});
                        return CurriculumStore.score(qs.length - wrong.length, qs.length);
                      },
                      resultText: (s) => '연습 끝 — $s점. 이 편의 줄은 내일부터 복습에 나와요.',
                    ),
                  ));
                },
                child: const Text('② 확인 문제 풀기'),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}

// ───────────────────────── 문제 풀기 ─────────────────────────

class _QuizScreen extends StatefulWidget {
  final String title;
  final List<CurQ> questions;
  final Future<void> Function(CurQ q, bool ok)? onAnswer;
  final Future<int> Function(List<CurQ> wrong) onFinish;
  final String Function(int score) resultText;
  const _QuizScreen({required this.title, required this.questions, this.onAnswer, required this.onFinish, required this.resultText});

  @override
  State<_QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<_QuizScreen> {
  int _i = 0;
  int? _chosen;
  final List<CurQ> _wrong = [];
  int? _score;

  CurQ get q => widget.questions[_i];

  @override
  void initState() {
    super.initState();
    if (widget.questions.isEmpty) WidgetsBinding.instance.addPostFrameCallback((_) => _finish());
  }

  @override
  void dispose() {
    DialogueAudio.instance.stop();
    super.dispose();
  }

  Future<void> _pick(int k) async {
    if (_chosen != null) return;
    final ok = k == q.answer;
    setState(() => _chosen = k);
    if (!ok) _wrong.add(q);
    await widget.onAnswer?.call(q, ok);
    speakLine(q.line);
  }

  Future<void> _next() async {
    if (_i + 1 < widget.questions.length) {
      setState(() {
        _i++;
        _chosen = null;
      });
    } else {
      await _finish();
    }
  }

  Future<void> _finish() async {
    final s = await widget.onFinish(_wrong);
    if (mounted) setState(() => _score = s);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.washed,
      appBar: AppBar(
        backgroundColor: AppTheme.washed,
        foregroundColor: AppTheme.ink,
        elevation: 0,
        title: Text(widget.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
      ),
      body: SafeArea(child: _score != null ? _result() : (widget.questions.isEmpty ? const SizedBox.shrink() : _question())),
    );
  }

  Widget _result() => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Text('${_score!}점', style: const TextStyle(color: AppTheme.ink, fontSize: 44, fontWeight: FontWeight.w900)),
          const SizedBox(height: 10),
          Text(widget.resultText(_score!), textAlign: TextAlign.center, style: const TextStyle(color: AppTheme.ink2, fontSize: 15, height: 1.45)),
          const SizedBox(height: 24),
          FilledButton(onPressed: () => Navigator.of(context).maybePop(), child: const Text('돌아가기')),
        ]),
      );

  Widget _question() {
    final prompt = q.viToKo ? q.line.viShow : q.line.koText;
    return ListView(padding: const EdgeInsets.all(20), children: [
      LinearProgressIndicator(value: (_i + 1) / widget.questions.length, backgroundColor: AppTheme.line, color: AppTheme.langVi),
      const SizedBox(height: 6),
      Text('${_i + 1} / ${widget.questions.length} · ${q.viToKo ? '뜻 고르기' : '베트남어 고르기'}', style: const TextStyle(color: AppTheme.muted, fontSize: 12)),
      const SizedBox(height: 16),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(prompt, style: const TextStyle(color: AppTheme.ink, fontSize: 21, fontWeight: FontWeight.w800, height: 1.35)),
            if (q.viToKo && AppPrefs.showRead.value && q.line.readText.isNotEmpty)
              Padding(padding: const EdgeInsets.only(top: 4), child: Text(q.line.readText, style: const TextStyle(color: AppTheme.muted, fontSize: 13))),
          ]),
        ),
        if (q.viToKo) IconButton(onPressed: () => speakLine(q.line), icon: const Icon(Icons.volume_up_rounded, color: AppTheme.accent)),
      ]),
      const SizedBox(height: 18),
      for (var k = 0; k < q.options.length; k++)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: GestureDetector(
            onTap: () => _pick(k),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _chosen == null
                    ? AppTheme.card
                    : k == q.answer
                        ? AppTheme.green
                        : k == _chosen
                            ? const Color(0xFFFFE0E0)
                            : AppTheme.card,
                borderRadius: BorderRadius.circular(AppTheme.rMd),
                border: Border.all(color: AppTheme.line),
              ),
              child: Text(q.options[k], style: const TextStyle(color: AppTheme.ink, fontSize: 15.5, fontWeight: FontWeight.w600)),
            ),
          ),
        ),
      if (_chosen != null) ...[
        if (!q.viToKo) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(q.line.koText, style: const TextStyle(color: AppTheme.muted, fontSize: 13))),
        FilledButton(onPressed: _next, child: Text(_i + 1 < widget.questions.length ? '다음' : '결과 보기')),
      ],
    ]);
  }
}
