import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vietnamese_universe/screens/curriculum_screen.dart';

void main() {
  for (final w in [300.0, 390.0]) {
    testWidgets('코스 고르기·하루 목표 줄이 ${w.toInt()}px 폭에서 넘치지 않는다', (t) async {
      t.view.physicalSize = Size(w, 800);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(children: [
              CoursePickBar(count: 5, onCount: (_) {}, onRecommend: () {}),
              DailyGoalBar(goal: 2, onGoal: (_) {}),
            ]),
          ),
        ),
      ));
      expect(t.takeException(), isNull);
      expect(find.text('추천으로 채우기'), findsOneWidget);
      expect(find.text('집중'), findsOneWidget);
    });
  }
}
