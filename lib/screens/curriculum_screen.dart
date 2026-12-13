import '../services/usage.dart';
import 'dart:math';

import 'package:flutter/material.dart' hide Text;
import '../core/tr_text.dart';

import '../account/entitlement.dart';
import '../account/locks.dart';
import '../core/app_prefs.dart';
import '../core/theme.dart';
import '../data/models/dialogue.dart';
import '../data/repositories/dialogue_repository.dart';
import '../services/curriculum_config.dart';
import '../services/curriculum_store.dart';
import '../services/dialogue_audio.dart';
import '../widgets/episode_play_pane.dart';

/// 토크버스 커리큘럼 — 기준 `~/talkverse/CURRICULUM_SPEC.md`(전 언어 같은 메뉴).
/// 레벨 고르기 → 다이얼로그 3·5·10개 골라 코스 → 편마다 듣기·확인 문제 → 복습(1·3·7일) → 코스 시험 80% 이상 통과.

/// 단계(CURRICULUM_SPEC §12): 서버·앱 안 JSON 의 stages 를 그대로 — [ids] = 그 단계 편 id(앱에 없는 id 는 건너뜀).
/// JSON 이 없거나 비면 옛 회화 레벨(R1 새 회화 전부 · R2 챗 전부, [ids] = null)로.
class CurLevel {
  final String code, label, desc;
  final List<String>? ids;
  final List<int> pick;
  final int pass;
  final bool free; // 이용권 없이 열림(PAYWALL_SPEC §2)
  const CurLevel(this.code, this.label, {this.desc = '', this.ids, this.pick = const [3, 5, 10], this.pass = 80, this.free = true});
  bool get locked => Locks.stage(free);
}

const _legacyLevels = [CurLevel('1', '기초 회화'), CurLevel('2', '언어교류앱 채팅', free: false)];

List<CurLevel> get curLevels {
  final st = CurriculumConfig.instance.stages;
  if (st.isEmpty) return _legacyLevels;
  return [for (final s in st) CurLevel('${s.n}', s.title, desc: s.desc, ids: s.dialogueIds, pick: s.pick, pass: s.pass, free: s.free)];
}

CurLevel _levelOf(String? code) => curLevels.firstWhere((l) => l.code == code, orElse: () => curLevels.first);

/// 편 id = 새 회화는 편 id(r1_cafe_s1), 챗 대화는 r2_<번호>. lineId = `<편id>#<턴번호>`(일본어 기준 §10).
String dialogueIdOf(DialogueRepository r, Dialogue d) => d.key ?? '${r.key}_${d.id}';
int turnOf(DialogueLine l, int i) => l.num > 0 ? l.num : i + 1;
DialogueRepository repoOfDialogueId(String did) => did.startsWith('r2_') ? DialogueRepository.r2 : DialogueRepository.fresh;

// ───────────────────────── 문제 ─────────────────────────

class CurQ {
  final String lineId, dialogueId;
  final DialogueLine line;
  final bool blank; // false = 뜻 고르기(4지선다), true = 빈칸 낱말 고르기
  final String prompt; // 보여 줄 줄(빈칸이면 ＿＿)
  final List<String> options;
  final int answer;
  const CurQ(this.lineId, this.dialogueId, this.line, this.blank, this.prompt, this.options, this.answer);
}

/// 일본어 기준(ja buildQuestions)과 같게: 뜻 고르기와 빈칸 낱말을 번갈아(빈칸은 낱말 표면형이 있는 줄만),
/// 오답 보기는 같은 레벨 다른 편([pool])에서. 오답 보기가 3개 안 되면 그 줄은 건너뛴다.
List<CurQ> makeQuestions(List<(String lineId, String did, DialogueLine line)> lines, List<DialogueLine> pool, int max, Random rnd) {
  final usable = lines.where((e) => e.$3.viText.trim().isNotEmpty && e.$3.koText.trim().isNotEmpty).toList()..shuffle(rnd);
  final kos = <String>{for (final e in lines) e.$3.koText.trim(), for (final l in pool) l.koText.trim()}..removeWhere((x) => x.isEmpty);
  final words = <String>{for (final e in lines) for (final m in e.$3.lemmas) m.surface, for (final l in pool) for (final m in l.lemmas) m.surface}
    ..removeWhere((x) => x.trim().isEmpty);
  final out = <CurQ>[];
  for (final e in usable) {
    if (out.length >= max) break;
    final vi = e.$3.viText;
    final lem = e.$3.lemmas.where((m) => m.surface.length >= 2 && vi.contains(m.surface)).toList();
    if (out.length.isOdd && lem.isNotEmpty && words.length >= 4) {
      final m = lem[rnd.nextInt(lem.length)];
      final wrong = (words.toList()..removeWhere((w) => w.toLowerCase() == m.surface.toLowerCase())..shuffle(rnd)).take(3).toList();
      final ch = [m.surface, ...wrong]..shuffle(rnd);
      out.add(CurQ(e.$1, e.$2, e.$3, true, vi.replaceFirst(m.surface, '＿＿'), ch, ch.indexOf(m.surface)));
      continue;
    }
    final right = e.$3.koText.trim();
    final wrong = (kos.toList()..remove(right)..shuffle(rnd)).take(3).toList();
    if (wrong.length < 3) continue;
    final ch = [right, ...wrong]..shuffle(rnd);
    out.add(CurQ(e.$1, e.$2, e.$3, false, e.$3.viShow, ch, ch.indexOf(right)));
  }
  return out;
}

List<(String, String, DialogueLine)> _linesOf(DialogueRepository r, Dialogue d) {
  final did = dialogueIdOf(r, d);
  return [for (var i = 0; i < d.lines.length; i++) ('$did#${turnOf(d.lines[i], i)}', did, d.lines[i])];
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
  final Map<Dialogue, DialogueRepository> _repoOf = Map.identity();
  DialogueRepository _r(Dialogue d) => _repoOf[d] ?? DialogueRepository.fresh;
  String _id(Dialogue d) => dialogueIdOf(_r(d), d);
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
    await CurriculumConfig.instance.ensureLoaded();
    _pickLevel = st.level == null;
    await _reload();
  }

  Future<void> _reload() async {
    setState(() => _loading = true);
    // 단계 편 = 새 회화(방언별)·챗 대화에서 id 로 찾는다. 옛 레벨(ids 없음)은 1 = 새 회화 전부, 2 = 챗 전부
    final all = <Dialogue>[];
    _repoOf.clear();
    final l = lv;
    Future<List<Dialogue>> load(DialogueRepository r) => r.load().catchError((_) => <Dialogue>[]);
    if (l.ids == null) {
      final r = l.code == '2' ? DialogueRepository.r2 : DialogueRepository.fresh;
      for (final d in await load(r)) {
        if (Locks.episode(r, d)) continue;
        all.add(d);
        _repoOf[d] = r;
      }
    } else {
      final byId = <String, (DialogueRepository, Dialogue)>{};
      for (final r in [DialogueRepository.fresh, DialogueRepository.r2]) {
        for (final d in await load(r)) {
          byId[dialogueIdOf(r, d)] = (r, d);
        }
      }
      for (final id in l.ids!) {
        final e = byId[id];
        if (e == null) continue; // 앱에 없는 편(북부판 없음 등)은 건너뜀
        if (Locks.episode(e.$1, e.$2)) continue; // 잠긴 편은 코스 고르기·연습·시험에서 뺀다 — 이용권이 없으면 열 수 있는 편만으로 단계를 마친다(2026-12-03)
        all.add(e.$2);
        _repoOf[e.$2] = e.$1;
      }
    }
    if (!mounted) return;
    setState(() {
      _all = all;
      _loading = false;
    });
  }

  Dialogue? _byId(String did) {
    for (final d in _all) {
      if (_id(d) == did) return d;
    }
    return null;
  }

  List<String> get _levelIds => [for (final d in _all) _id(d)];

  Future<void> _chooseLevel(CurLevel l) async {
    if (l.locked) {
      // 잠긴 단계 — 숨기지 않고 결제 화면으로(PAYWALL_SPEC §3)
      await Entitlement.showPaywall(context);
      if (!mounted || l.locked) return setState(() {});
    }
    await st.setLevel(l.code);
    _picked.clear();
    setState(() => _pickLevel = false);
    await _reload();
  }

  void _recommend() {
    final ids = CurriculumStore.recommend([for (final d in _all) (_id(d), d.topic)], st.passedDialogues, _pickN);
    setState(() => _picked
      ..clear()
      ..addAll(ids));
  }

  Future<void> _start() async {
    final ids = [for (final d in _all) if (_picked.contains(_id(d))) _id(d)];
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
    final per = CurriculumStore.examPerDialogue(ds.length);
    final pass = lv.pass; // 단계 JSON 의 pass(없으면 80)
    final qs = <CurQ>[for (final d in ds) ...makeQuestions(_linesOf(_r(d), d), _poolExcept(d), per, rnd)]..shuffle(rnd);
    final qs30 = qs.take(30).toList();
    await _open(_QuizScreen(
      title: '코스 시험',
      questions: qs30,
      onFinish: (wrong) async {
        final wrongD = {for (final q in wrong) q.dialogueId};
        return st.finishExam(qs30.length - wrong.length, qs30.length, wrongD, pass: pass);
      },
      resultTitle: (score) => score >= pass ? '코스 통과!' : '조금만 더',
      resultText: (score, _) => score >= pass
          ? '$score점 — $pass점을 넘었어요. 다음 코스를 골라요.'
          : '$score점 — $pass점이 넘어야 통과예요. 틀린 편만 다시 연습하고 시험을 봐요.',
    ));
  }

  /// 오답 보기 = 같은 레벨 다른 편의 줄.
  List<DialogueLine> _poolExcept(Dialogue d) => [for (final x in _all) if (!identical(x, d)) ...x.lines];

  bool get _levelDone => _all.isNotEmpty && _levelIds.every(st.passedDialogues.contains);
  CurLevel? get _next {
    final i = curLevels.indexWhere((l) => l.code == lv.code);
    return i >= 0 && i + 1 < curLevels.length ? curLevels[i + 1] : null;
  }

  Widget _nextLevelCard() {
    final n = _next;
    if (!_levelDone || n == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: _card(
        onTap: () => _chooseLevel(n),
        child: Text('${lv.label} 편을 모두 통과했어요 → ${n.label} 로', style: const TextStyle(color: AppTheme.langVi, fontWeight: FontWeight.w800)),
      ),
    );
  }

  Future<void> _review() async {
    final due = st.dueToday;
    if (due.isEmpty) return;
    // lineId = <편id>#<턴번호> — 편 id 로 저장소(새 회화·챗)를 정해 원고를 읽어 찾는다
    final found = <(String, String, DialogueLine)>[];
    final pool = <DialogueLine>[];
    final missing = <String>[];
    final byRepo = <String, List<Dialogue>>{};
    for (final id in due) {
      final hash = id.lastIndexOf('#');
      final did = hash < 0 ? id : id.substring(0, hash);
      final turn = int.tryParse(hash < 0 ? '' : id.substring(hash + 1));
      final repo = repoOfDialogueId(did);
      var ds = byRepo[repo.key];
      if (ds == null) {
        ds = byRepo[repo.key] = await repo.load().catchError((_) => <Dialogue>[]);
        pool.addAll([for (final d in ds) ...d.lines]);
      }
      final d = ds.where((d) => dialogueIdOf(repo, d) == did).firstOrNull;
      final i = d == null || turn == null ? -1 : [for (var k = 0; k < d.lines.length; k++) turnOf(d.lines[k], k)].indexOf(turn);
      if (d == null || i < 0) {
        missing.add(id);
        continue;
      }
      found.add((id, did, d.lines[i]));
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
      resultText: (_, _) => '복습 끝 — 틀린 줄은 내일 다시 나와요.',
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
          : _pickLevel || lv.locked // 지금 단계가 잠겼으면(이용권 끝남 등) 단계 고르기로
              ? _levelPicker()
              : _main(),
    );
  }

  Widget _levelPicker() {
    final first = st.level == null;
    return ListView(padding: const EdgeInsets.all(20), children: [
      const Text('단계를 골라요', style: TextStyle(color: AppTheme.ink, fontSize: 20, fontWeight: FontWeight.w800)),
      const SizedBox(height: 6),
      const Text('처음이면 가장 낮은 레벨부터 권해요. 문법 레벨과는 따로예요.', style: TextStyle(color: AppTheme.muted, fontSize: 13)),
      const SizedBox(height: 16),
      for (final l in curLevels)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: _card(
            onTap: () => _chooseLevel(l),
            child: Row(children: [
              _badge(l.code),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(l.label, style: const TextStyle(color: AppTheme.ink, fontSize: 16, fontWeight: FontWeight.w700)),
                  if (l.desc.isNotEmpty) Text(l.desc, style: const TextStyle(color: AppTheme.muted, fontSize: 12)),
                ]),
              ),
              if (l.locked) const Icon(Icons.lock_rounded, color: AppTheme.muted, size: 20),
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
          Text(due == 0 && newLeft == 0 ? '오늘 분량 끝' : '오늘 분량', style: const TextStyle(color: AppTheme.ink, fontSize: 16, fontWeight: FontWeight.w800)),
          const Spacer(),
          if (st.streak > 0) Text('🔥 ${st.streak}일 연속', style: const TextStyle(color: AppTheme.ink2, fontSize: 12.5, fontWeight: FontWeight.w600)),
        ]),
        const SizedBox(height: 4),
        Text('오늘: 복습 $due · 새 편 $newLeft', style: const TextStyle(color: AppTheme.ink2, fontSize: 13)),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(value: total == 0 ? 1 : doneN / total, minHeight: 8, backgroundColor: AppTheme.line, color: AppTheme.langVi),
        ),
        const SizedBox(height: 12),
        DailyGoalBar(goal: st.dailyGoal, onGoal: st.setDailyGoal),
        if (due > 0) ...[
          const SizedBox(height: 8),
          SizedBox(width: double.infinity, child: FilledButton(onPressed: _review, child: Text('복습 $due줄 시작'))),
        ],
      ]),
    );
  }

  /// 시험이 열렸는가 — 코스에 든 편 가운데 지금 열 수 있는 편을 모두 연습했으면(잠긴 편이 섞인 옛 코스도 막히지 않게).
  bool get _examReady {
    final open = [for (final id in st.courseIds) if (_byId(id) != null) id];
    return st.hasCourse && open.isNotEmpty && open.every(st.practiced.contains);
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
      Text('연습 ${pr.where(ids.contains).length}/${ids.length}${scores.isEmpty ? '' : ' · 지난 시험 ${scores.last}점'}', style: const TextStyle(color: AppTheme.muted, fontSize: 12.5)),
      const SizedBox(height: 8),
      for (final id in ids)
        Builder(builder: (_) {
          final d = _byId(id);
          final done = pr.contains(id);
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _card(
              onTap: d == null
                  ? null
                  : () {
                      Usage.dialogue(_r(d), d);
                      _open(_PracticeScreen(repo: _r(d), dialogue: d, pool: _poolExcept(d)));
                    },
              child: Row(children: [
                Icon(done ? Icons.check_circle : Icons.radio_button_unchecked, color: done ? AppTheme.langVi : AppTheme.muted),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(d?.title ?? '(이 방언에 없는 편)', style: const TextStyle(color: AppTheme.ink, fontWeight: FontWeight.w700)),
                    if (d != null) Text('${d.topic} · ${d.lines.length}줄', style: const TextStyle(color: AppTheme.muted, fontSize: 12)),
                  ]),
                ),
                if (!done) _chip('연습', AppTheme.pink),
              ]),
            ),
          );
        }),
      const SizedBox(height: 8),
      SizedBox(
        width: double.infinity,
        child: FilledButton(
          onPressed: _examReady ? _exam : null,
          child: Text(_examReady ? '코스 시험 보기 (${lv.pass}% 이상 통과)' : '모든 편을 연습하면 시험이 열려요'),
        ),
      ),
    ];
  }

  Widget _confirm() => _card(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('지금 코스를 그만두고 새로 고를까요?', style: TextStyle(color: AppTheme.ink, fontSize: 16, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          const Text('연습한 표시와 시험 점수는 사라져요. 통과한 편과 복습 줄은 남아요.', style: TextStyle(color: AppTheme.muted, fontSize: 13)),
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
      _nextLevelCard(),
      const Text('다이얼로그 고르기', style: TextStyle(color: AppTheme.ink, fontSize: 16, fontWeight: FontWeight.w800)),
      const SizedBox(height: 4),
      Text('이 편들로 연습하고, 코스 시험에서 ${lv.pass}% 이상이면 다음 코스로 넘어가요.', style: const TextStyle(color: AppTheme.muted, fontSize: 12.5)),
      const SizedBox(height: 8),
      CoursePickBar(count: _pickN, options: lv.pick, onCount: (n) => setState(() => _pickN = n), onRecommend: _recommend),
      const SizedBox(height: 4),
      for (final d in _all)
        Builder(builder: (_) {
          final id = _id(d);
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
            subtitle: Text('${d.topic} · ${d.lines.length}줄${passed.contains(id) ? ' · 통과' : ''}', style: const TextStyle(color: AppTheme.muted, fontSize: 12)),
          );
        }),
      const SizedBox(height: 10),
      SizedBox(
        width: double.infinity,
        child: FilledButton(onPressed: _picked.isEmpty ? null : _start, child: Text('${_picked.length}/$_pickN편으로 코스 시작')),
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
        child: Text(RegExp(r'^\d+$').hasMatch(code) ? 'L$code' : code, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800)),
      );

  Widget _chip(String t, Color bg) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
        child: Text(t, style: const TextStyle(color: AppTheme.ink, fontSize: 11.5, fontWeight: FontWeight.w700)),
      );
}

// ───────────────────────── 줄 위젯(좁은 폭에서 줄바꿈) ─────────────────────────

/// 코스 고르기 3·5·10편 칩 + 「추천으로 채우기」 — 300px 폭(아이패드 분할 등)에서 넘치지 않게 Wrap(mn c774c05 지적, 2026-11-22).
class CoursePickBar extends StatelessWidget {
  final int count;
  final List<int> options;
  final ValueChanged<int> onCount;
  final VoidCallback onRecommend;
  const CoursePickBar({super.key, required this.count, this.options = const [3, 5, 10], required this.onCount, required this.onRecommend});

  @override
  Widget build(BuildContext context) => Wrap(
        spacing: 6,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          for (final n in options) ChoiceChip(label: Text('$n편'), selected: count == n, onSelected: (_) => onCount(n)),
          TextButton(onPressed: onRecommend, child: const Text('추천으로 채우기')),
        ],
      );
}

/// 하루 목표(가볍게·보통·집중) — 같은 이유로 Wrap.
class DailyGoalBar extends StatelessWidget {
  final int goal;
  final ValueChanged<int> onGoal;
  const DailyGoalBar({super.key, required this.goal, required this.onGoal});

  @override
  Widget build(BuildContext context) => Wrap(
        spacing: 6,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          const Text('하루 목표', style: TextStyle(color: AppTheme.muted, fontSize: 12)),
          for (final g in CurriculumStore.goalLabels.keys)
            ChoiceChip(
              label: Text(CurriculumStore.goalLabels[g]!, style: const TextStyle(fontSize: 12)),
              selected: goal == g,
              onSelected: (_) => onGoal(g),
              visualDensity: VisualDensity.compact,
            ),
        ],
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
          child: Text('① 전체 듣기 ② 줄을 눌러 따라 말하기 ③ 확인 문제', style: TextStyle(color: AppTheme.muted, fontSize: 12.5)),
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
                      resultText: (s, c) => '${qs.length}문제 중 $c개 맞힘 · $s점',
                    ),
                  ));
                },
                child: const Text('확인 문제'),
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
  final String Function(int score, int correct) resultText;
  final String Function(int score)? resultTitle;
  const _QuizScreen({required this.title, required this.questions, this.onAnswer, required this.onFinish, required this.resultText, this.resultTitle});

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
    return PopScope(
      // 풀던 중 뒤로 가기는 한 번 묻는다(외부 리뷰 12-13, lo 와 같은 문구)
      canPop: !(_score == null && (_i > 0 || _chosen != null)),
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final leave = await showDialog<bool>(
          context: context,
          builder: (c) => AlertDialog(
            content: const Text('풀던 문제를 그만둘까요? 지금까지 푼 것은 결과에 들어가지 않아요.'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('계속 풀기')),
              TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('그만두기')),
            ],
          ),
        );
        if (leave == true && context.mounted) Navigator.pop(context);
      },
      child: Scaffold(
      backgroundColor: AppTheme.washed,
      appBar: AppBar(
        backgroundColor: AppTheme.washed,
        foregroundColor: AppTheme.ink,
        elevation: 0,
        title: Text(widget.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
      ),
      body: SafeArea(child: _score != null ? _result() : (widget.questions.isEmpty ? const SizedBox.shrink() : _question())),
    ),
    );
  }

  Widget _result() => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          if (widget.questions.isEmpty)
            const Text('이 편은 만들 문제가 없어요.', style: TextStyle(color: AppTheme.ink2, fontSize: 15))
          else ...[
            if (widget.resultTitle != null) Text(widget.resultTitle!(_score!), style: const TextStyle(color: AppTheme.ink, fontSize: 22, fontWeight: FontWeight.w800)),
            Text('${_score!}점', style: const TextStyle(color: AppTheme.ink, fontSize: 44, fontWeight: FontWeight.w900)),
          ],
          const SizedBox(height: 10),
          if (widget.questions.isNotEmpty) Text(widget.resultText(_score!, widget.questions.length - _wrong.length), textAlign: TextAlign.center, style: const TextStyle(color: AppTheme.ink2, fontSize: 15, height: 1.45)),
          const SizedBox(height: 24),
          FilledButton(onPressed: () => Navigator.of(context).maybePop(), child: const Text('마침')),
        ]),
      );

  Widget _question() {
    final prompt = q.prompt;
    return ListView(padding: const EdgeInsets.all(20), children: [
      LinearProgressIndicator(value: (_i + 1) / widget.questions.length, backgroundColor: AppTheme.line, color: AppTheme.langVi),
      const SizedBox(height: 6),
      Text('${_i + 1} / ${widget.questions.length} · ${q.blank ? '빈칸에 들어갈 말은?' : '뜻으로 맞는 것을 고르세요.'}', style: const TextStyle(color: AppTheme.muted, fontSize: 12)),
      const SizedBox(height: 16),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(prompt, style: const TextStyle(color: AppTheme.ink, fontSize: 21, fontWeight: FontWeight.w800, height: 1.35)),
            if (q.blank) Padding(padding: const EdgeInsets.only(top: 4), child: Text(q.line.koText, style: const TextStyle(color: AppTheme.muted, fontSize: 13))),
            if (!q.blank && AppPrefs.showRead.value && q.line.readText.isNotEmpty)
              Padding(padding: const EdgeInsets.only(top: 4), child: Text(q.line.readText, style: const TextStyle(color: AppTheme.muted, fontSize: 13))),
          ]),
        ),
        if (!q.blank) IconButton(onPressed: () => speakLine(q.line), icon: const Icon(Icons.volume_up_rounded, color: AppTheme.accent)),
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
        if (q.blank) Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(q.line.viText, style: const TextStyle(color: AppTheme.ink2, fontSize: 14, fontWeight: FontWeight.w600))),
        FilledButton(onPressed: _next, child: Text(_i + 1 < widget.questions.length ? '다음' : '결과 보기')),
      ],
    ]);
  }
}
