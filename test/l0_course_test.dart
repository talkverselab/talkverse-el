import 'package:vietnamese_universe/widgets/episode_grammar_intro.dart';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vietnamese_universe/screens/keyboard_practice_screen.dart';
import 'package:vietnamese_universe/screens/l0_course_screen.dart';

/// 토크버스 커리큘럼 L0 — 하루 20문장 10일, 2일차부터 누적 복습, 달성률.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final all = L0Data.arrange(
    L0Data.parse(File(KeyboardData.sentenceAsset('em', true)).readAsStringSync()),
    L0Data.parseSits(File('assets/data/sentences/l0_situations.json').readAsStringSync()),
  );

  test('235문장을 상황 19묶음으로 — 빠지는 문장 없이, 누적 복습은 앞 묶음 전부', () {
    expect(all.length, 235);
    expect(all.map((x) => x.id).toSet().length, 235);
    expect(L0Data.dayCount(all), 19);
    expect(L0Data.titleOf(all, 1), '첫 인사');
    expect(L0Data.newOf(all, 1).length, 12);
    expect(L0Data.newOf(all, 1).first.id, 's01');
    expect(L0Data.reviewOf(all, 1), isEmpty);
    expect(L0Data.reviewOf(all, 2).length, 12);
    expect([for (var d = 1; d <= 19; d++) L0Data.newOf(all, d).length].reduce((a, b) => a + b), 235);
    for (var d = 1; d <= 19; d++) {
      expect(L0Data.newOf(all, d).length, inInclusiveRange(12, 14));
    }
    // 상황 표가 없는 목록은 12문장씩 자른다
    final plain = [for (var i = 0; i < 30; i++) L0Item('x$i', 'a', '', '')];
    expect(L0Data.dayCount(plain), 3);
    expect(L0Data.newOf(plain, 3).length, 6);
  });

  test('묶음마다 새 단어(앞 묶음에 나온 것은 빼고)와 문법 사항이 뽑힌다', () async {
    SharedPreferences.setMockInitialValues({});
    final w1 = await L0Data.wordsOf(all, 1), w2 = await L0Data.wordsOf(all, 2);
    expect(w1, isNotEmpty);
    expect(w1.map((w) => w.word).toSet().intersection(w2.map((w) => w.word).toSet()), isEmpty);
    final pts = await EpisodeGrammarIntro.points();
    var none = 0;
    for (var d = 1; d <= L0Data.dayCount(all); d++) {
      if (EpisodeGrammarIntro.hitsOf(L0Data.asDialogue(L0Data.newOf(all, d), d), pts).isEmpty) none++;
    }
    expect(none, lessThanOrEqualTo(2));
  });

  test('달성률과 안내 문구', () {
    final prev = L0Data.reviewOf(all, 2);
    expect(L0Data.rate({prev[0].id, prev[1].id}, prev), 17);
    expect(L0Data.rate({}, prev), 0);
    expect(L0Data.message(2), contains('10%가 나와도 괜찮아요'));
    expect(L0Data.message(8), contains('50%'));
    expect(L0Data.message(10), contains('80%'));
    expect(L0Data.message(17), contains('200문장'));
  });

  test('칭찬 — 10% 고지마다, 그리고 얼마 만에 오든', () async {
    expect(L0Cheer.rate(0, 9), isNull);
    expect(L0Cheer.rate(0, 10), contains('10% 달성'));
    expect(L0Cheer.rate(10, 15), isNull); // 같은 고지는 한 번만
    expect(L0Cheer.rate(10, 24), contains('20% 달성'));
    expect(L0Cheer.rate(40, 55), contains('50% 달성'));
    expect(L0Cheer.rate(70, 83), contains('80%'));
    expect(L0Cheer.gap(null, 1), contains('첫 복습'));
    expect(L0Cheer.gap(1, 4), contains('4일째 매일'));
    expect(L0Cheer.gap(3, 1), contains('3일 안에'));
    expect(L0Cheer.gap(6, 1), contains('일주일 안에'));
    expect(L0Cheer.gap(30, 1), contains('다시 돌아왔어요'));
    SharedPreferences.setMockInitialValues({});
    final d = DateTime(2026, 11, 25);
    expect(await L0Cheer.record(10, now: d), hasLength(2));
    expect((await L0Cheer.record(12, now: d.add(const Duration(days: 1)))).single, contains('2일째 매일'));
    expect(await L0Cheer.streak(), 2);
    expect((await L0Cheer.record(30, now: d.add(const Duration(days: 4)))).first, contains('30% 달성'));
    expect(await L0Cheer.streak(), 1);
  });

  testWidgets('누적 복습 — 플래시카드에서 아는 문장만 체크하고 달성률 보기', (t) async {
    SharedPreferences.setMockInitialValues({});
    final items = all.take(2).toList();
    await t.pumpWidget(MaterialApp(home: L0ReviewScreen(day: 2, items: items)));
    expect(find.byKey(const ValueKey('l0-q-ko')), findsOneWidget);
    expect(find.byKey(const ValueKey('l0-q-vi')), findsNothing);
    await t.tap(find.byKey(const ValueKey('l0-flashcard'))); // 카드를 눌러 뒤집는다
    await t.pump();
    expect(find.byKey(const ValueKey('l0-q-vi')), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('l0-know'))); // 아는 문장만 체크
    await t.pump();
    await t.tap(find.byKey(const ValueKey('l0-next')));
    await t.pumpAndSettle();
    expect(find.text('달성률 보기'), findsOneWidget); // 마지막 장 — 체크하지 않고 넘어간다
    await t.tap(find.byKey(const ValueKey('l0-next')));
    await t.pumpAndSettle();
    expect(find.text('2문장 중 1문장을 알아요'), findsOneWidget);
    expect(find.text('50%'), findsOneWidget);
    expect(find.textContaining('50% 달성'), findsOneWidget);
    expect(find.textContaining('첫 복습'), findsOneWidget);
    expect((await L0Progress.known()).length, 1);
    expect(await L0Progress.reviewed(), {'2'});
  });
}
