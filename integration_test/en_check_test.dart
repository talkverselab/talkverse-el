// 영어 화면 네 곳 확인(uk 12-10 EN_SCREEN_CHECK, english 판을 그리스어앱에 맞춤).
// 실행: python3 tools/pane_shots.py <UDID> <출력폴더> integration_test/en_check_test.dart
// 컷마다 화면에 남은 한글을 `HANGUL:<컷>:<글>` 로 찍는다(로그에서 grep).
// 그리스어앱에 없는 메뉴: 어근·접사·활용 사전, 커리큘럼 화면(홈에서 열 수 없음).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:greek_universe/core/ui_lang.dart';
import 'package:greek_universe/embed.dart';
import 'package:greek_universe/screens/alphabet_screen.dart';
import 'package:greek_universe/screens/sense_course_screen.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  final hangul = RegExp(r'[가-힣]');

  Future<void> wait(WidgetTester t, int ms) async {
    final end = DateTime.now().add(Duration(milliseconds: ms));
    while (DateTime.now().isBefore(end)) {
      await t.pump(const Duration(milliseconds: 100));
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
  }

  void scan(String name) {
    final seen = <String>{};
    for (final e in find.byType(RichText).evaluate()) {
      final s = (e.widget as RichText).text.toPlainText();
      if (hangul.hasMatch(s) && seen.add(s)) {
        // ignore: avoid_print
        print('HANGUL:$name:${s.replaceAll('\n', ' ')}');
      }
    }
  }

  Future<void> shot(WidgetTester t, String name) async {
    await wait(t, 1800);
    scan(name);
    // ignore: avoid_print
    print('SHOT:$name');
    await wait(t, 2500);
  }

  Future<void> step(String name, Future<void> Function() f) async {
    try {
      await f();
    } catch (e) {
      // ignore: avoid_print
      print('SKIP:$name $e');
    }
  }

  NavigatorState nav(WidgetTester t) => t.state<NavigatorState>(find.byType(Navigator).first);
  Future<void> back(WidgetTester t) async {
    while (nav(t).canPop()) {
      nav(t).pop();
      await wait(t, 500);
    }
  }

  Future<void> push(WidgetTester t, Widget w, {int ms = 3000}) async {
    nav(t).push(MaterialPageRoute<void>(builder: (_) => w));
    await wait(t, ms);
  }

  testWidgets('en check', timeout: const Timeout(Duration(minutes: 15)), (t) async {
    await embedInit();
    await t.pumpWidget(embedApp());
    await wait(t, 2000);
    for (var i = 0; i < 180 && find.text('English').evaluate().isEmpty && find.byType(BottomNavigationBar).evaluate().isEmpty && find.byType(NavigationBar).evaluate().isEmpty; i++) {
      await wait(t, 1000);
    }
    await step('pick-en', () async {
      if (find.text('English').evaluate().isEmpty) return;
      await t.tap(find.text('English').first);
      await wait(t, 500);
      await t.tap(find.textContaining('OK').first);
      await wait(t, 3000);
    });
    await UiLang.set('en');
    await wait(t, 12000); // 서버 뜻풀이 묶음(i18n_content/en) 받기

    await step('sense', () async {
      await push(t, const SenseCourseScreen(), ms: 4000);
      await shot(t, '01_sense_list_en');
      await back(t);
      await push(t, const SenseLessonScreen(index: 0), ms: 5000);
      await shot(t, '02_sense_lesson_en');
      await t.drag(find.byType(Scrollable).first, const Offset(0, -700));
      await wait(t, 800);
      await shot(t, '03_sense_lesson_mid_en');
      await t.drag(find.byType(Scrollable).first, const Offset(0, -1400));
      await wait(t, 800);
      await shot(t, '04_sense_lesson_lower_en');
      await back(t);
    });
    await step('alphabet', () async {
      await push(t, const AlphabetScreen(), ms: 3000);
      await shot(t, '05_alphabet_en');
      final pick = find.byWidgetPredicate((w) => w.key is ValueKey && '${(w.key as ValueKey).value}'.startsWith('alpha-pick-'));
      await t.tap(pick.at(1), warnIfMissed: false);
      await wait(t, 2000);
      await shot(t, '06_alphabet_letter_en');
      await t.drag(find.byType(Scrollable).last, const Offset(0, -600));
      await wait(t, 800);
      await shot(t, '07_alphabet_letter_lower_en');
      await back(t);
    });
  });
}
