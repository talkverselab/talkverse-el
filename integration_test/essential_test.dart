// 토크버스 필수 회화 줄·뱃지 확인 컷(2026-12-14, vi 것을 옮김).
//   python3 tools/pane_shots.py <기기 UDID> <폴더> integration_test/essential_test.dart
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:greek_universe/core/app_prefs.dart';
import 'package:greek_universe/core/display_feature_inset.dart';
import 'package:greek_universe/core/theme.dart';
import 'package:greek_universe/core/ui_lang.dart';
import 'package:greek_universe/screens/dialogue_home_screen.dart';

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

  testWidgets('essential', timeout: const Timeout(Duration(minutes: 5)), (t) async {
    await AppPrefs.load();
    await UiLang.init();
    await UiLang.set('ko');
    await t.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      builder: (c, child) => DisplayFeatureInset(child: child!),
      home: Builder(builder: (c) => DialogueDomainScreen(level: DialogueLevel.all.first, domain: kEssential)),
    ));
    await wait(t, 6000);
    // ignore: avoid_print
    print('SHOT:essential_list');
    await wait(t, 2500);
    await t.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      builder: (c, child) => DisplayFeatureInset(child: child!),
      home: DialogueLevelScreen(level: DialogueLevel.all.first),
    ));
    await wait(t, 6000);
    await t.scrollUntilVisible(find.byKey(const ValueKey('dlg-domain-essential')), 300, scrollable: find.byType(Scrollable).first);
    await wait(t, 1500);
    // ignore: avoid_print
    print('SHOT:essential_row');
    await wait(t, 2500);
  });
}
