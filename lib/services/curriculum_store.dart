import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/embed_env.dart';

/// 토크버스 커리큘럼 — 전 언어 공통 기준 `~/talkverse/CURRICULUM_SPEC.md`(2026-11-22, uk 정함).
/// 회화 레벨에서 다이얼로그를 골라 코스 → 편마다 연습·확인 문제 → 간격 반복 복습(1·3·7일) → 코스 시험 80% 이상이면 통과.
/// 저장 키 `vi_curriculum_v1`([pk]). 형식은 문서 §7 + §10 `today:{day,new,review}` — 일본어 기준 구현(ja ceb91c3)과 같다.
/// lineId = `<편id>#<턴번호>`. 레벨 잠금 없음.
class CurriculumStore {
  CurriculumStore._();
  static final CurriculumStore instance = CurriculumStore._();

  static const intervals = [1, 3, 7]; // 간격 반복(일)
  static const passPercent = 80;
  static const goalLabels = {1: '가볍게', 2: '보통', 3: '집중'}; // dailyGoal = 하루 새 편 수

  /// 시계 — 시험에서 바꾼다.
  DateTime Function() now = DateTime.now;

  final ValueNotifier<int> changed = ValueNotifier<int>(0);
  Map<String, dynamic> _s = _empty();

  static Map<String, dynamic> _empty() => {
        'level': null,
        'dailyGoal': 2,
        'course': null,
        'passedDialogues': <String>[],
        'review': <Map<String, dynamic>>[],
        'streak': {'count': 0, 'lastDay': null},
        'today': {'day': null, 'new': 0, 'review': 0},
      };

  static String get _key => pk('curriculum_v1');

  Future<void>? _loading;
  Future<void> ensureLoaded() => _loading ??= load();

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    fromJson(p.getString(_key));
  }

  Future<void> _save() async {
    changed.value++;
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString(_key, toJson());
    } catch (_) {}
  }

  String toJson() => json.encode(_s);

  void fromJson(String? raw) {
    _s = _empty();
    if (raw == null) return;
    try {
      final m = json.decode(raw) as Map<String, dynamic>;
      _s.addAll(m);
    } catch (_) {}
  }

  // ───── 날짜 ─────
  static String dayOf(DateTime t) =>
      '${t.year.toString().padLeft(4, '0')}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')}';
  String get today => dayOf(now());
  String _plusDays(int n) => dayOf(DateTime(now().year, now().month, now().day + n));

  // ───── 레벨·목표 ─────
  /// 단계 번호(1~5, §12). 옛 값 R0·R1 → 1, R2 → 2 … 로 읽는다.
  String? get level {
    final v = _s['level'];
    if (v == null) return null;
    if (v is num) return '${v.toInt()}';
    final m = RegExp(r'^R(\d)$').firstMatch('$v');
    if (m != null) return '${int.parse(m.group(1)!).clamp(1, 5)}';
    return '$v';
  }

  Future<void> setLevel(String l) async {
    _s['level'] = int.tryParse(l) ?? l;
    await _save();
  }

  int get dailyGoal {
    final g = _s['dailyGoal'];
    return g is num && goalLabels.containsKey(g.toInt()) ? g.toInt() : 2;
  }

  int get dailyNew => dailyGoal;
  Future<void> setDailyGoal(int g) async {
    if (!goalLabels.containsKey(g)) return;
    _s['dailyGoal'] = g;
    await _save();
  }

  // ───── 코스 ─────
  Map<String, dynamic>? get _course => _s['course'] as Map<String, dynamic>?;
  bool get hasCourse => _course != null && _course!['passedAt'] == null;
  List<String> get courseIds => [for (final x in (_course?['dialogueIds'] as List? ?? const [])) '$x'];
  Set<String> get practiced => {for (final x in (_course?['practiced'] as List? ?? const [])) '$x'};
  List<int> get examScores => [for (final x in (_course?['examScores'] as List? ?? const [])) (x as num).toInt()];
  Set<String> get passedDialogues => {for (final x in (_s['passedDialogues'] as List? ?? const [])) '$x'};
  bool get readyForExam => hasCourse && courseIds.isNotEmpty && courseIds.every(practiced.contains);

  Future<void> startCourse(List<String> ids) async {
    _s['course'] = {
      'id': 'c${now().millisecondsSinceEpoch}',
      'dialogueIds': ids,
      'practiced': <String>[],
      'examScores': <int>[],
      'passedAt': null,
    };
    await _save();
  }

  Future<void> abandonCourse() async {
    _s['course'] = null;
    await _save();
  }

  /// 「추천으로 채우기」 — 아직 통과하지 않은 편에서 주제(topic)가 겹치지 않게 [n]개. 모자라면 겹쳐도 채운다.
  static List<String> recommend(List<(String id, String topic)> all, Set<String> passed, int n) {
    final fresh = all.where((e) => !passed.contains(e.$1)).toList();
    final out = <String>[];
    final topics = <String>{};
    for (final e in fresh) {
      if (out.length >= n) break;
      if (topics.add(e.$2)) out.add(e.$1);
    }
    for (final e in fresh) {
      if (out.length >= n) break;
      if (!out.contains(e.$1)) out.add(e.$1);
    }
    return out;
  }

  /// 편 하나 연습(확인 문제까지) 끝 — 줄은 모두 복습 대기열에, 틀린 줄은 내일로.
  Future<void> finishPractice(String dialogueId, List<String> lineIds, Set<String> wrong) async {
    final c = _course;
    if (c == null) return;
    final pr = practiced;
    final isNew = courseIds.contains(dialogueId) && !pr.contains(dialogueId);
    pr.add(dialogueId);
    c['practiced'] = pr.toList();
    for (final l in lineIds) {
      _enqueue(l, reset: wrong.contains(l));
    }
    _rollToday();
    if (isNew) (_s['today'] as Map)['new'] = newDoneToday + 1;
    _checkStreak();
    await _save();
  }

  /// 코스 시험 편당 문제 수 = max(3, min(10, 30÷편수)), 전체 30 상한.
  static int examPerDialogue(int n) => n <= 0 ? 0 : (30 ~/ n).clamp(3, 10);

  /// 점수 = 정답 수 / 문제 수, 소수점 버림.
  static int score(int correct, int total) => total <= 0 ? 0 : (correct * 100) ~/ total;
  static bool passes(int correct, int total) => score(correct, total) >= passPercent;

  /// 코스 시험 결과. 통과면 코스 완료·통과 편 기록(레벨은 바꾸지 않음 — 다 통과하면 화면에 「→ 다음 레벨로」 카드).
  /// 미달이면 틀린 편([wrongDialogues])만 다시 연습하게 practiced 에서 뺀다. 반환 = 점수.
  Future<int> finishExam(int correct, int total, Set<String> wrongDialogues, {int pass = passPercent}) async {
    final c = _course;
    if (c == null) return 0;
    final sc = score(correct, total);
    c['examScores'] = [...examScores, sc];
    if (sc >= pass) {
      c['passedAt'] = today;
      final passed = passedDialogues..addAll(courseIds);
      _s['passedDialogues'] = passed.toList();
    } else {
      c['practiced'] = practiced.where((d) => !wrongDialogues.contains(d)).toList();
    }
    await _save();
    return sc;
  }

  // ───── 복습(간격 반복) ─────
  List<Map<String, dynamic>> get _review => [for (final r in (_s['review'] as List? ?? const [])) Map<String, dynamic>.from(r as Map)];

  void _enqueue(String lineId, {bool reset = false}) {
    final q = _review;
    final i = q.indexWhere((r) => r['lineId'] == lineId);
    if (i >= 0 && !reset) return; // 이미 대기 중이면 그 간격 그대로
    final item = {'lineId': lineId, 'due': _plusDays(intervals[0]), 'step': 0};
    if (i >= 0) {
      q[i] = item;
    } else {
      q.add(item);
    }
    _s['review'] = q;
  }

  /// 오늘(또는 지난) 복습할 줄.
  List<String> get dueToday {
    final t = today;
    return [for (final r in _review) if ((r['due'] as String).compareTo(t) <= 0) r['lineId'] as String];
  }

  int get reviewQueueSize => _review.length;

  /// 복습 한 줄 답함 — 맞히면 다음 간격(7일 뒤까지 맞히면 졸업), 틀리면 1일로.
  Future<void> answerReview(String lineId, bool correct, {bool save = true}) async {
    final q = _review;
    final i = q.indexWhere((r) => r['lineId'] == lineId);
    if (i < 0) return;
    final step = (q[i]['step'] as num).toInt();
    if (!correct) {
      q[i] = {'lineId': lineId, 'due': _plusDays(intervals[0]), 'step': 0};
    } else if (step + 1 >= intervals.length) {
      q.removeAt(i);
    } else {
      q[i] = {'lineId': lineId, 'due': _plusDays(intervals[step + 1]), 'step': step + 1};
    }
    _s['review'] = q;
    _rollToday();
    (_s['today'] as Map)['review'] = reviewDoneToday + 1;
    _checkStreak();
    if (save) await _save();
  }

  Future<void> flush() => _save();

  /// 복습 대기열에서 빼기 — 원고에서 사라진 줄.
  Future<void> dropReview(Iterable<String> ids) async {
    final s = ids.toSet();
    _s['review'] = _review.where((r) => !s.contains(r['lineId'])).toList();
    await _save();
  }

  // ───── 오늘 분량·연속 ─────
  void _rollToday() {
    final t = _s['today'] as Map? ?? {};
    if (t['day'] != today) _s['today'] = {'day': today, 'new': 0, 'review': 0};
  }

  int get newDoneToday {
    final t = _s['today'] as Map?;
    return t == null || t['day'] != today ? 0 : ((t['new'] as num?) ?? 0).toInt();
  }

  int get reviewDoneToday {
    final t = _s['today'] as Map?;
    return t == null || t['day'] != today ? 0 : ((t['review'] as num?) ?? 0).toInt();
  }

  /// 오늘 남은 새 편(목표 − 한 것). 남은 편이 없으면(레벨 끝) 0.
  int newLeftToday({int available = 1 << 30}) {
    final left = dailyNew - newDoneToday;
    return left.clamp(0, available);
  }

  bool get todayDone => dueToday.isEmpty && newDoneToday >= dailyNew;

  int get streak {
    final st = _s['streak'] as Map? ?? {};
    final last = st['lastDay'] as String?;
    if (last == null) return 0;
    if (last == today || last == _plusDays(-1)) return (st['count'] as num? ?? 0).toInt();
    return 0;
  }

  void _checkStreak() {
    if (!todayDone) return;
    final st = Map<String, dynamic>.from(_s['streak'] as Map? ?? {});
    if (st['lastDay'] == today) return;
    final cont = st['lastDay'] == _plusDays(-1);
    _s['streak'] = {'count': cont ? (st['count'] as num? ?? 0).toInt() + 1 : 1, 'lastDay': today};
  }
}
