import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/app_prefs.dart';
import '../core/embed_env.dart';
import '../data/repositories/alphabet_repository.dart';
import '../data/repositories/dialogue_repository.dart';
import '../screens/keyboard_practice_screen.dart';
import '../screens/l0_course_screen.dart';
import '../screens/sense_course_screen.dart';
import '../screens/word_freq_screen.dart' show cliffUnitCount;
import 'pitch_coach.dart';

/// 한 갈래의 달성률 — 한 것 / 전체.
class AchArea {
  final String key, emoji, title, unit;
  final int done, total;
  const AchArea(this.key, this.emoji, this.title, this.done, this.total, this.unit);
  double get rate => total <= 0 ? 0 : (done / total).clamp(0, 1).toDouble();
  int get pct => (rate * 100).round();
  bool get complete => total > 0 && done >= total;
}

class AchBadge {
  final String id, emoji, title, how;
  final bool earned;
  const AchBadge(this.id, this.emoji, this.title, this.how, this.earned);
}

class AchSnapshot {
  final List<AchArea> areas;
  final List<AchBadge> badges;
  final int streak, studyDays;
  const AchSnapshot(this.areas, this.badges, this.streak, this.studyDays);
  AchArea? area(String key) {
    for (final a in areas) {
      if (a.key == key) return a;
    }
    return null;
  }

  int get earned => badges.where((b) => b.earned).length;

  /// 전체 달성률 — 갈래마다 같은 무게.
  int get overall => areas.isEmpty ? 0 : (areas.fold<double>(0, (s, a) => s + a.rate) / areas.length * 100).round();
}

/// 달성률과 배지(사용자 2026-12-03 「많은 부분에 달성률」 「배지를 한 20개」).
/// 기록은 저마다의 저장소(L0·회화·말하기·키보드·성조·언어감각)를 그대로 읽고,
/// 저장소가 없던 곳(글자와 발음·절벽 단어 묶음)은 여기 [mark] 로 적는다.
class Achieve {
  Achieve._();

  /// 기록이 바뀔 때마다 오른다 — 화면이 이걸 듣고 다시 그린다.
  static final ValueNotifier<int> tick = ValueNotifier<int>(0);

  static String _k(String area) => pk('ach_$area');
  static String get _kDays => pk('ach_days');

  static Future<Set<String>> marks(String area) async => {...?(await SharedPreferences.getInstance()).getStringList(_k(area))};

  static Future<void> mark(String area, String id) async {
    final p = await SharedPreferences.getInstance();
    final s = {...?p.getStringList(_k(area))};
    if (s.add(id)) await p.setStringList(_k(area), s.toList());
    await touch();
  }

  static String _day(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// 오늘 공부했음을 적는다 — 어떤 연습이든 한 번 하면 부른다.
  static Future<void> touch({DateTime? now}) async {
    final p = await SharedPreferences.getInstance();
    final s = {...?p.getStringList(_kDays)};
    if (s.add(_day(now ?? DateTime.now()))) await p.setStringList(_kDays, s.toList());
    tick.value++;
  }

  /// 오늘(또는 어제)까지 이어진 날 수.
  static int streakOf(Set<String> days, DateTime now) {
    var d = DateTime(now.year, now.month, now.day);
    if (!days.contains(_day(d))) d = d.subtract(const Duration(days: 1));
    var n = 0;
    while (days.contains(_day(d))) {
      n++;
      d = d.subtract(const Duration(days: 1));
    }
    return n;
  }

  static Future<T> _safe<T>(Future<T> Function() f, T fallback) async {
    try {
      return await f();
    } catch (_) {
      return fallback;
    }
  }

  static (String, Future<AchSnapshot>)? _cache;

  /// 같은 기록 상태에서는 한 번만 계산한다(줄마다 동그라미가 같은 것을 읽는다).
  static Future<AchSnapshot> cached() {
    final k = '${tick.value}:${AppPrefs.regionKey}:${AppPrefs.doneEpisodes.value.length}';
    if (_cache?.$1 == k) return _cache!.$2;
    final f = snapshot();
    _cache = (k, f);
    return f;
  }

  static Future<AchSnapshot> snapshot({DateTime? now}) async {
    final p = await SharedPreferences.getInstance();
    final south = AppPrefs.isSouth;

    // 글자와 발음 — 들어 본 칸
    final units = await _safe(() async => (await AlphabetRepository.instance.sounds()).$2, const []);
    final alphaAll = {for (final u in units) if (!(south && u.key == 't_nga')) u.key as String};
    final alphaSeen = (await marks('alpha')).intersection(alphaAll);
    final step1 = {for (final u in units) if (u.step == 1) u.key as String};

    // L0 — 본 날, 말할 수 있는 문장
    final l0 = await _safe(() => L0Data.load(), const <L0Item>[]);
    final l0Days = l0.isEmpty ? 12 : L0Data.dayCount(l0);
    final l0Done = (await L0Progress.days()).length.clamp(0, l0Days);
    final l0Known = (await L0Progress.known()).length.clamp(0, l0.isEmpty ? 235 : l0.length);

    // 회화 — 끝까지 본 편(레벨별)
    final done = AppPrefs.doneEpisodes.value;
    final byLv = <String, List<bool>>{};
    final seen = <String>{};
    for (final repo in DialogueRepository.all) {
      for (final d in await _safe(() => repo.load(), const [])) {
        if (!seen.add(d.ref as String)) continue;
        byLv.putIfAbsent((d.cliff as String).isEmpty ? 'L4' : d.cliff as String, () => []).add(done.contains('${repo.key}:${d.ref}'));
      }
    }
    int dn(String lv) => byLv[lv]?.where((x) => x).length ?? 0;
    int tt(String lv) => byLv[lv]?.length ?? 0;
    final dlgDone = byLv.values.fold<int>(0, (s, l) => s + l.where((x) => x).length);
    final dlgAll = byLv.values.fold<int>(0, (s, l) => s + l.length);

    // 문장 말하기 — 80% 이상으로 받은 메달 수(묶음 × 단계)
    final medals = p.getKeys().where((k) => k.startsWith(pk('speak_rate_')) && (p.getInt(k) ?? -1) >= 80).length;

    // 언어감각
    // 언어감각 — 회마다 세 번 읽어야 100%
    final senseIds = await _safe(() async => [for (final x in SenseCourse.flat(await SenseCourse.load())) if (x.$2['kind'] != 'ref' && x.$2['open'] == null) x.$2['id'] as String], const <String>[]);
    final reads = await _safe(() => SenseCourse.reads(), <String, int>{});
    final sense = senseIds.length * SenseCourse.readsToFinish;
    final senseDone = senseIds.fold<int>(0, (s, id) => s + (reads[id] ?? 0).clamp(0, SenseCourse.readsToFinish));
    final senseOnce = senseIds.where((id) => (reads[id] ?? 0) >= 1).length;

    // 키보드
    final kb = await _safe(() async => (await KeyboardData.load()).length, 0);
    final kbDone = (await KeyboardProgress.done()).length.clamp(0, kb == 0 ? 9999 : kb);

    // 성조연습 — 한 번이라도 말해 본 낱말
    final tone = await _safe(() => PitchCoach.instance.data(), null);
    final toneWords = <String>{
      if (tone != null)
        for (final c in tone.combos)
          if (!(south && c.cell.contains('5')))
            for (final w in c.words) w.vi,
    };
    var toneDone = 0;
    try {
      final j = jsonDecode(p.getString(pk('pitch_coach_days_v1')) ?? '{}') as Map<String, dynamic>;
      toneDone = toneWords.where((w) => (j[w] as List?)?.isNotEmpty ?? false).length;
    } catch (_) {}

    // 절벽 단어 — 플래시카드를 끝낸 묶음
    final cliffUnits = (await marks('cliff_unit')).length;
    final cliffAll = await _safe(() => cliffUnitCount(), 145); // 단계·분야별 묶음 수

    final days = {...?p.getStringList(_kDays)};
    final streak = streakOf(days, now ?? DateTime.now());

    final areas = [
      AchArea('alpha', '🔤', '글자와 발음', alphaSeen.length, alphaAll.length, '칸'),
      AchArea('tone', '🎙️', '성조연습', toneDone, toneWords.length, '낱말'),
      AchArea('keyboard', '⌨️', '키보드 연습', kbDone, kb, '묶음'),
      AchArea('sense', '🧠', '언어감각 익히기(3번씩)', senseDone, sense, '번'),
      AchArea('l0', '🗣️', 'L0 자주 쓰는 문장', l0Done, l0Days, '일'),
      for (final lv in ['L1', 'L2', 'L3', 'L4'])
        if (tt(lv) > 0) AchArea('dlg_$lv', '💬', '$lv 회화', dn(lv), tt(lv), '편'),
      AchArea('cliff', '⛰️', '절벽 단어', cliffUnits.clamp(0, cliffAll), cliffAll, '묶음'),
    ];
    bool has(String k) => areas.any((a) => a.key == k && a.complete);
    final badges = [
      AchBadge('alpha1', '🔡', '낯선 글자 7개', '글자와 발음 1단계를 모두 듣기', step1.isNotEmpty && alphaSeen.containsAll(step1)),
      AchBadge('alpha', '🔤', '글자 박사', '글자와 발음을 모두 듣기', has('alpha')),
      AchBadge('tone1', '🎙️', '첫 성조', '성조연습에서 낱말 하나 말하기', toneDone >= 1),
      AchBadge('tone20', '🎶', '성조 스무 낱말', '성조연습 낱말 20개 말하기', toneDone >= 20),
      AchBadge('kb1', '⌨️', '첫 타자', '키보드 연습 한 묶음 끝내기', kbDone >= 1),
      AchBadge('kb', '🖋️', '타자 완주', '키보드 연습을 모두 끝내기', has('keyboard')),
      AchBadge('sense1', '🧠', '감각의 시작', '언어감각 한 회 읽기', senseDone >= 1),
      AchBadge('sense1x', '📖', '언어감각 한 바퀴', '언어감각을 한 번씩 모두 읽기', senseIds.isNotEmpty && senseOnce >= senseIds.length),
      AchBadge('sense', '🎓', '언어감각 완주', '언어감각을 세 번씩 모두 읽기', has('sense')),
      AchBadge('l0d1', '🌱', 'L0 첫날', 'L0 첫날 문장 보기', l0Done >= 1),
      AchBadge('l0half', '🌿', 'L0 절반', 'L0 묶음을 절반 보기', l0Done * 2 >= l0Days),
      AchBadge('l0', '🌳', 'L0 완주', 'L0 문장을 끝까지 보기', has('l0')),
      AchBadge('l0k100', '💯', '문장 100개', '말할 수 있는 L0 문장 100개', l0Known >= 100),
      AchBadge('dlg1', '💬', '첫 회화', '회화 한 편 끝까지 보기', dlgDone >= 1),
      AchBadge('dlg10', '🗨️', '회화 10편', '회화 10편 끝까지 보기', dlgDone >= 10),
      AchBadge('dlg50', '📚', '회화 50편', '회화 50편 끝까지 보기', dlgDone >= 50),
      AchBadge('dlgL1', '🥉', 'L1 정복', 'L1 회화를 모두 보기', has('dlg_L1')),
      AchBadge('dlgAll', '🏆', '회화 정복', '회화를 모두 보기', dlgAll > 0 && dlgDone >= dlgAll),
      AchBadge('speak1', '🎉', '첫 말하기 메달', '문장 말하기에서 80% 넘기기', medals >= 1),
      AchBadge('speak10', '🏅', '말하기 메달 10개', '문장 말하기 메달 10개 모으기', medals >= 10),
      AchBadge('speak30', '🎖️', '말하기 메달 30개', '문장 말하기 메달 30개 모으기', medals >= 30),
      AchBadge('cliff1', '⛰️', '첫 낱말 묶음', '절벽 단어 플래시카드 한 묶음 끝내기', cliffUnits >= 1),
      AchBadge('cliff6', '🏔️', '낱말 수집가', '절벽 단어 6묶음 끝내기', cliffUnits >= 6),
      AchBadge('cliff26', '🗻', '낱말 부자', '절벽 단어 26묶음 끝내기', cliffUnits >= 26),
      AchBadge('tone', '🎼', '성조 박사', '성조연습 낱말을 모두 말하기', has('tone')),
      AchBadge('streak3', '✨', '3일 연속', '3일 이어서 공부하기', streak >= 3),
      AchBadge('streak7', '🔥', '7일 연속', '7일 이어서 공부하기', streak >= 7),
      AchBadge('streak30', '🌟', '30일 연속', '30일 이어서 공부하기', streak >= 30),
      AchBadge('all', '👑', '베트남어 유니버스', '모든 갈래를 100% 채우기', areas.every((a) => a.complete)),
    ];
    return AchSnapshot(areas, badges, streak, days.length);
  }
}
