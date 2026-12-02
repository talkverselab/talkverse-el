import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vietnamese_universe/data/repositories/alphabet_repository.dart';
import 'package:vietnamese_universe/screens/alphabet_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('가르치는 차례: 모양이 다른 글자 7 → 소리가 다른 글자 → 나머지, 까닭 한 줄', () async {
    final (_, units) = await AlphabetRepository.instance.sounds();
    expect(AlphabetRepository.instance.steps.map((s) => s.$1), [1, 2, 3, 4, 5]);
    expect(units.where((u) => u.step == 1).map((u) => u.glyph), ['ă', 'â', 'ê', 'ô', 'ơ', 'ư', 'đ']);
    expect(units.where((u) => u.step == 2).map((u) => u.glyph).take(3), ['d', 'gi', 'r']);
    for (final u in units.where((u) => u.step <= 2)) {
      expect(u.why, isNotEmpty, reason: u.key);
    }
    expect(units.length, 54);
  });

  for (final w in [360.0, 820.0]) {
    testWidgets('글자와 발음 화면 $w', (t) async {
      t.view.physicalSize = Size(w, 800);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      AlphabetScreen.muted = true;
      await t.runAsync(() => AlphabetRepository.instance.sounds());
      await t.pumpWidget(const MaterialApp(home: AlphabetScreen()));
      await t.runAsync(() => Future.delayed(const Duration(milliseconds: 50)));
      await t.pump(const Duration(milliseconds: 400));
      expect(find.text('ă'), findsNWidgets(2)); // 글자 띠 + 작은 글자 칸
      expect(find.text('Ă'), findsOneWidget); // 큰 글자 칸
      expect(find.text('a 위에 반달(˘). 짧은 「아」.'), findsOneWidget);
      expect(find.text('이렇게 읽어요'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('alpha-pick-v_aa'))); // 글자 띠에서 â 를 고르면 본문이 바뀐다
      await t.pump(const Duration(milliseconds: 400));
      expect(find.text('a 위에 고깔(^). 「아」가 아니라 짧은 「어」.'), findsOneWidget);
      await t.scrollUntilVisible(find.byKey(const ValueKey('alpha-pick-c_dd')), 120, scrollable: find.byType(Scrollable).first);
      await t.pump(const Duration(milliseconds: 300));
      await t.tap(find.byKey(const ValueKey('alpha-pick-c_dd'))); // đ = 입 단면 그림(d)
      await t.pump(const Duration(milliseconds: 400));
      expect(find.byKey(const ValueKey('sagittal-d'), skipOffstage: false), findsOneWidget);
      await t.tap(find.text('북부'));
      await t.pump(const Duration(milliseconds: 400));
      expect(t.takeException(), isNull);
    });
  }
}
