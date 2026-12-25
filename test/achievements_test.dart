import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:greek_universe/core/app_prefs.dart';
import 'package:greek_universe/screens/achievement_screen.dart';
import 'package:greek_universe/services/achievements.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('달성률: 갈래별 전체 수가 잡히고 배지는 20개 넘게, 기록하면 오른다', () async {
    SharedPreferences.setMockInitialValues({});
    await AppPrefs.load();
    final s0 = await Achieve.snapshot();
    expect(s0.badges.length, greaterThanOrEqualTo(20));
    expect(s0.earned, 0);
    expect(s0.overall, 0);
    for (final a in s0.areas) {
      expect(a.total, greaterThan(0), reason: a.key);
    }
    expect(s0.areas.map((a) => a.key), containsAll(['alpha', 'sense', 'dlg_L1', 'dlg_L2', 'cliff']));
    expect(s0.area('alpha')!.total, 40);
    expect(s0.badges.where((b) => b.id.startsWith('l0') || b.id.startsWith('kb')), isEmpty); // 받을 길이 없는 배지는 없다
    await Achieve.mark('cliff_unit', '1');
    await Achieve.mark('alpha', 'v_alpha');
    final s1 = await Achieve.snapshot();
    expect(s1.badges.firstWhere((b) => b.id == 'cliff1').earned, isTrue);
    expect(s1.area('alpha')!.done, 1);
    expect(s1.streak, 1);
    expect(Achieve.streakOf({'2026-12-01', '2026-12-02', '2026-12-03'}, DateTime(2026, 12, 3)), 3);
    expect(Achieve.streakOf({'2026-12-01', '2026-12-02'}, DateTime(2026, 12, 3)), 2); // 오늘 아직 안 했어도 어제까지 이어짐
    expect(Achieve.streakOf({'2026-12-01'}, DateTime(2026, 12, 3)), 0);
  });

  testWidgets('달성률 탭: 전체 %·갈래 막대·배지 20칸', (t) async {
    SharedPreferences.setMockInitialValues({});
    t.view.physicalSize = const Size(390, 2600);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.runAsync(() => Achieve.snapshot());
    await t.pumpWidget(const MaterialApp(home: Scaffold(body: AchievementPane())));
    for (var i = 0; i < 8; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 60)));
      await t.pump();
    }
    expect(find.byKey(const ValueKey('ach-overall')), findsOneWidget);
    expect(find.byKey(const ValueKey('ach-area-dlg_L1')), findsOneWidget);
    expect(find.byKey(const ValueKey('ach-badge-streak7'), skipOffstage: false), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
