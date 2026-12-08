// 심사용 화면 찍기(uk 12-08, uz 판을 그리스어앱에 맞춤) — 실행: python3 tools/pane_shots.py <UDID> <출력폴더> integration_test/review_shots_test.dart
// 'SHOT:<이름>' 줄이 나오면 호스트가 시뮬레이터 화면을 찍는다. 저장소에는 결과 그림을 두지 않는다.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:greek_universe/core/ui_lang.dart';
import 'package:greek_universe/embed.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  Future<void> wait(WidgetTester t, int ms) async {
    final end = DateTime.now().add(Duration(milliseconds: ms));
    while (DateTime.now().isBefore(end)) {
      await t.pump(const Duration(milliseconds: 100));
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
  }

  var n = 0;
  Future<void> shot(WidgetTester t, String name, String lang) async {
    await wait(t, 1500);
    n++;
    // ignore: avoid_print
    print('SHOT:${n.toString().padLeft(2, '0')}_${name}_$lang');
    await wait(t, 2000);
  }

  Future<bool> tap(WidgetTester t, Finder f, {int ms = 1500}) async {
    if (f.evaluate().isEmpty) {
      // ignore: avoid_print
      print('MISS: $f');
      return false;
    }
    await t.tap(f.first, warnIfMissed: false);
    await wait(t, ms);
    return true;
  }

  Future<void> scroll(WidgetTester t, double dy) async {
    final f = find.byType(Scrollable);
    if (f.evaluate().isEmpty) return;
    await t.drag(f.last, Offset(0, dy), warnIfMissed: false);
  }

  Future<void> back(WidgetTester t) async {
    final nav = t.state<NavigatorState>(find.byType(Navigator).last);
    nav.maybePop();
    await wait(t, 1000);
  }

  Future<void> tab(WidgetTester t, IconData icon) => tap(t, find.byIcon(icon), ms: 1200);

  testWidgets('review shots', timeout: const Timeout(Duration(minutes: 20)), (t) async {
    SharedPreferences.setMockInitialValues({});
    (await SharedPreferences.getInstance()).clear();
    await embedInit();
    await t.pumpWidget(embedApp());
    await wait(t, 1200);
    // 첫 실행: 내용 내려받기 화면(받을 것이 있을 때만) → 화면 언어 고르기
    if (find.text('한국어').evaluate().isEmpty) {
      await shot(t, 'first_run_download', 'ko');
      for (var i = 0; i < 180 && find.text('한국어').evaluate().isEmpty; i++) {
        await wait(t, 1000);
      }
    }
    await wait(t, 1500);
    await shot(t, 'first_run_ui_lang', 'ko');
    await tap(t, find.text('한국어'));
    await tap(t, find.textContaining('OK'), ms: 3000);
    await shot(t, 'home_learn', 'ko');
    await t.drag(find.byType(Scrollable).first, const Offset(0, -500));
    await shot(t, 'home_learn_lower', 'ko');
    await t.drag(find.byType(Scrollable).first, const Offset(0, 500));
    await wait(t, 800);

    // 언어감각
    if (await tap(t, find.byKey(const ValueKey('home-sense')), ms: 2500)) await shot(t, 'sense_course', 'ko');
    await back(t);
    // 절벽 단어
    if (await tap(t, find.byKey(const ValueKey('home-cliff-words')), ms: 2500)) await shot(t, 'cliff_words', 'ko');
    if (await tap(t, find.byType(ListTile), ms: 2500)) await shot(t, 'cliff_words_unit', 'ko');
    await back(t);
    await back(t);

    // 회화 L1 → 주제 → 편 목록 → 편
    await tap(t, find.byKey(const ValueKey('home-L1')));
    await shot(t, 'dialogue_L1_topics', 'ko');
    await tap(t, find.byKey(const ValueKey('dlg-domain-friends')));
    await shot(t, 'dialogue_list_friends', 'ko');
    if (!await tap(t, find.text('언어교류앱 첫 인사'), ms: 3000)) await tap(t, find.byType(ListTile), ms: 3000);
    if (find.text('나중에').evaluate().isNotEmpty) {
      await shot(t, 'episode_name_dialog', 'ko');
      await tap(t, find.text('나중에'));
    }
    await shot(t, 'episode_L1', 'ko');
    if (await tap(t, find.text('재생'), ms: 3000)) await shot(t, 'episode_play_tts', 'ko');
    await tap(t, find.text('일시정지'), ms: 500);
    await back(t);
    await tap(t, find.byIcon(Icons.lock_rounded), ms: 3000);
    await shot(t, 'episode_locked_tap', 'ko');
    await scroll(t, -900);
    await shot(t, 'episode_locked_paywall_bottom', 'ko');
    await back(t);
    await back(t);
    await back(t);
    await wait(t, 800);
    // L2
    if (await tap(t, find.byKey(const ValueKey('home-L2')))) {
      await shot(t, 'dialogue_L2_topics', 'ko');
      await tap(t, find.byKey(const ValueKey('dlg-domain-love')));
      await tap(t, find.text('꿈에서 봤어'), ms: 3000);
      await tap(t, find.text('나중에'));
      await shot(t, 'episode_L2_grammar', 'ko');
      if (await tap(t, find.text('회화 보기'), ms: 2500)) {
        await shot(t, 'episode_L2', 'ko');
        await back(t);
      }
      await back(t);
      await back(t);
      await back(t);
    }
    // 글자와 발음
    await t.drag(find.byType(Scrollable).first, const Offset(0, -500));
    await wait(t, 800);
    if (await tap(t, find.text('글자와 발음'), ms: 2500)) await shot(t, 'alphabet', 'ko');
    await back(t);

    await tab(t, Icons.style_outlined);
    await shot(t, 'tab_review', 'ko');
    await tap(t, find.text('단어 퀴즈'), ms: 2500);
    await shot(t, 'word_quiz', 'ko');
    await back(t);
    await tab(t, Icons.explore_outlined);
    await shot(t, 'tab_explore', 'ko');
    await tab(t, Icons.emoji_events_outlined);
    await shot(t, 'tab_achievement', 'ko');
    await tab(t, Icons.person_outline);
    await shot(t, 'tab_settings', 'ko');
    await tap(t, find.text('화면 언어'), ms: 1500);
    await shot(t, 'ui_lang_settings', 'ko');
    await back(t);
    if (await tap(t, find.textContaining('이용권'), ms: 2500)) {
      await shot(t, 'paywall_top', 'ko');
      await scroll(t, -900);
      await shot(t, 'paywall_bottom', 'ko');
    }
    await back(t);
    await tap(t, find.textContaining('로그인'), ms: 2000);
    await shot(t, 'account_login', 'ko');
    await back(t);

    // 영어 화면으로 같은 길
    await UiLang.set('en');
    await wait(t, 4000);
    await shot(t, 'home_learn', 'en');
    await tap(t, find.byKey(const ValueKey('home-L1')));
    await tap(t, find.byKey(const ValueKey('dlg-domain-friends')));
    await shot(t, 'dialogue_list_friends', 'en');
    await tap(t, find.byType(ListTile), ms: 3000);
    await tap(t, find.text('Later'));
    await tap(t, find.text('나중에'));
    await shot(t, 'episode_L1', 'en');
    await back(t);
    await tap(t, find.byIcon(Icons.lock_rounded), ms: 3000);
    await shot(t, 'episode_locked_tap', 'en');
    await back(t);
    await back(t);
    await back(t);
    if (await tap(t, find.byKey(const ValueKey('home-cliff-words')), ms: 2500)) {
      await shot(t, 'cliff_words', 'en');
      if (await tap(t, find.byType(ListTile), ms: 2500)) {
        await shot(t, 'cliff_words_unit', 'en');
        await back(t);
      }
      await back(t);
    }
    if (await tap(t, find.byKey(const ValueKey('home-sense')), ms: 2500)) {
      await shot(t, 'sense_course', 'en');
      await back(t);
    }
    await tab(t, Icons.person_outline);
    await shot(t, 'tab_settings', 'en');
    if (await tap(t, find.textContaining('ass'), ms: 2500)) {
      await shot(t, 'paywall_top', 'en');
      await scroll(t, -900);
      await shot(t, 'paywall_bottom', 'en');
    }
  });
}
