// 영어 화면 네 곳 확인(uk 12-10 EN_SCREEN_CHECK, english 판을 그리스어앱에 맞춤).
// 외부 리뷰 수정(12-13) 확인 두 컷 — 홈(탭 아래 흰 띠·듀오 여백), 결제창(닫기 X).
// 실행: python3 tools/pane_shots.py <UDID> <출력폴더> integration_test/review13_test.dart
// 컷마다 화면에 남은 한글을 `HANGUL:<컷>:<글>` 로 찍는다(로그에서 grep).
// 그리스어앱에 없는 메뉴: 어근·접사·활용 사전, 커리큘럼 화면(홈에서 열 수 없음).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:greek_universe/core/ui_lang.dart';
import 'package:greek_universe/embed.dart';
import 'package:greek_universe/screens/paywall_screen.dart';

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

  testWidgets('review13', timeout: const Timeout(Duration(minutes: 10)), (t) async {
    await embedInit();
    await t.pumpWidget(embedApp());
    await wait(t, 2000);
    for (var i = 0; i < 180 && find.byType(NavigationBar).evaluate().isEmpty; i++) {
      if (find.textContaining('나중에').evaluate().isNotEmpty) {
        await t.tap(find.textContaining('나중에').first);
      } else if (find.text('한국어').evaluate().isNotEmpty) {
        await t.tap(find.text('한국어').first);
        await wait(t, 500);
        if (find.textContaining('확인').evaluate().isNotEmpty) await t.tap(find.textContaining('확인').first);
      }
      await wait(t, 1000);
    }
    await shot(t, '01_home');
    await step('paywall', () async {
      PaywallScreen.show(nav(t).context);
      await wait(t, 4000);
      await shot(t, '02_paywall');
    });
  });
}
