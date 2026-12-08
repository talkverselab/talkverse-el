import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:greek_universe/services/curriculum_store.dart';
import 'package:greek_universe/services/curriculum_config.dart';
import 'dart:io';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late CurriculumStore st;
  var clock = DateTime(2026, 11, 22, 10);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    st = CurriculumStore.instance
      ..fromJson(null)
      ..now = () => clock;
    clock = DateTime(2026, 11, 22, 10);
  });

  test('점수는 소수점 버림, 80% 경계', () {
    expect(CurriculumStore.score(8, 10), 80);
    expect(CurriculumStore.passes(8, 10), isTrue);
    expect(CurriculumStore.score(23, 29), 79); // 79.3
    expect(CurriculumStore.passes(23, 29), isFalse);
    expect(CurriculumStore.passes(24, 30), isTrue);
    expect(CurriculumStore.passes(0, 0), isFalse);
  });

  test('간격 반복 1→3→7일, 틀리면 1일, 7일 뒤 맞히면 졸업', () async {
    await st.startCourse(['r:a']);
    await st.finishPractice('r:a', ['r:a#0', 'r:a#1'], {'r:a#1'});
    expect(st.dueToday, isEmpty);
    clock = DateTime(2026, 11, 23, 9);
    expect(st.dueToday.toSet(), {'r:a#0', 'r:a#1'});
    await st.answerReview('r:a#0', true); // → 3일 뒤
    await st.answerReview('r:a#1', false); // → 1일 뒤
    clock = DateTime(2026, 11, 24, 9);
    expect(st.dueToday, ['r:a#1']);
    clock = DateTime(2026, 11, 26, 9);
    expect(st.dueToday.toSet(), {'r:a#0', 'r:a#1'});
    await st.answerReview('r:a#0', true); // → 7일 뒤
    clock = DateTime(2026, 12, 2, 9);
    expect(st.dueToday.contains('r:a#0'), isFalse);
    clock = DateTime(2026, 12, 3, 9);
    expect(st.dueToday.contains('r:a#0'), isTrue);
    await st.answerReview('r:a#0', true); // 졸업
    expect(st.reviewQueueSize, 1);
  });

  test('시험 80% 통과면 코스 완료, 미달이면 틀린 편만 다시', () async {
    await st.setLevel('R1');
    await st.startCourse(['r:a', 'r:b']);
    await st.finishPractice('r:a', [], {});
    await st.finishPractice('r:b', [], {});
    expect(st.readyForExam, isTrue);
    expect(await st.finishExam(7, 10, {'r:b'}), 70);
    expect(st.practiced, {'r:a'});
    expect(st.readyForExam, isFalse);
    await st.finishPractice('r:b', [], {});
    expect(await st.finishExam(8, 10, {}), 80);
    expect(st.hasCourse, isFalse);
    expect(st.passedDialogues, {'r:a', 'r:b'});
    expect(st.level, '1'); // 레벨 잠금·자동 이동 없음(옛 R1 = 1단계)
  });

  test('오늘 분량·연속 일수', () async {
    await st.setDailyGoal(1);
    await st.startCourse(['r:a', 'r:b']);
    expect(st.todayDone, isFalse);
    await st.finishPractice('r:a', ['r:a#0'], {});
    expect(st.todayDone, isTrue);
    expect(st.streak, 1);
    clock = DateTime(2026, 11, 23, 9);
    expect(st.todayDone, isFalse); // 복습 1 남음
    await st.answerReview('r:a#0', true);
    await st.finishPractice('r:b', [], {});
    expect(st.streak, 2);
    clock = DateTime(2026, 11, 25, 9);
    expect(st.streak, 0);
  });

  test('시험 문제 수·저장 형식(today:{day,new,review})', () async {
    expect(CurriculumStore.examPerDialogue(3), 10);
    expect(CurriculumStore.examPerDialogue(5), 6);
    expect(CurriculumStore.examPerDialogue(10), 3);
    expect(CurriculumStore.examPerDialogue(20), 3);
    await st.startCourse(['r:a']);
    await st.finishPractice('r:a', ['r:a#1'], {});
    final j = st.toJson();
    expect(j.contains('"today":{"day":"2026-11-22","new":1,"review":0}'), isTrue);
    expect(j.contains('"dailyGoal":2'), isTrue);
  });

  test('단계 pass 값을 따른다(없으면 80)', () async {
    await st.startCourse(['r:a']);
    await st.finishPractice('r:a', [], {});
    expect(await st.finishExam(7, 10, {}, pass: 70), 70);
    expect(st.hasCourse, isFalse);
    expect(CurriculumConfig.parse('{"stages":[{"n":1,"dialogueIds":["x"],"pass":70},{"n":2,"dialogueIds":["y"]}]}')!.$2.map((s) => s.pass), [70, 80]);
  });

  test('단계 번호 — 옛 R 값은 1~5 로 읽는다', () async {
    st.fromJson('{"level":"R1"}');
    expect(st.level, '1');
    st.fromJson('{"level":"R2"}');
    expect(st.level, '2');
    st.fromJson('{"level":"R0"}');
    expect(st.level, '1');
    await st.setLevel('2');
    expect(st.toJson().contains('"level":2'), isTrue);
    expect(st.level, '2');
  });

  test('추천 = 통과 안 한 편, 주제 겹치지 않게', () {
    final all = [('a', 'cafe'), ('b', 'cafe'), ('c', 'market'), ('d', 'park')];
    expect(CurriculumStore.recommend(all, {'c'}, 2), ['a', 'd']);
    expect(CurriculumStore.recommend(all, {}, 4), ['a', 'c', 'd', 'b']);
  });

  test('단계 JSON — 편 없는 단계 숨김, n 순서, 깨진 JSON 은 null(옛 동작으로)', () {
    final p = CurriculumConfig.parse('{"rev":3,"stages":[{"n":2,"title":"2단계","dialogueIds":["r2_1"]},{"n":3,"dialogueIds":[]},{"n":1,"title":"1단계","dialogueIds":["r1_cafe_s1"],"pick":[3,5]}],"prep":[]}')!;
    expect(p.$1, 3);
    expect(p.$2.map((s) => s.n), [1, 2]);
    expect(p.$2.first.pick, [3, 5]);
    expect(CurriculumConfig.parse('not json'), isNull);
  });

  test('앱 안 단계 JSON 이 앱 편 id 와 맞는다', () {
    final p = CurriculumConfig.parse(File('assets/data/curriculum_el.json').readAsStringSync())!;
    final south = File('assets/data/dialogues/south/index.json').readAsStringSync();
    for (final id in p.$2.firstWhere((s) => s.n == 1).dialogueIds) {
      expect(south.contains('/$id.json'), isTrue, reason: id);
    }
    expect(p.$2.firstWhere((s) => s.n == 2).dialogueIds.length, 23); // L2 검수 끝난 23편(12-08)
  });
}
