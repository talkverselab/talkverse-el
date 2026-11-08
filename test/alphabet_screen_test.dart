import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vietnamese_universe/data/repositories/alphabet_repository.dart';
import 'package:vietnamese_universe/screens/alphabet_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));
  for (final w in [360.0, 820.0]) {
    testWidgets('알파벳·발음 화면 $w', (t) async {
      t.view.physicalSize = Size(w, 800);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.runAsync(() => AlphabetRepository.instance.sounds());
      await t.pumpWidget(const MaterialApp(home: AlphabetScreen()));
      await t.runAsync(() => Future.delayed(const Duration(milliseconds: 50)));
      await t.pump(const Duration(milliseconds: 400));
      expect(find.text('ă'), findsOneWidget);
      for (final g in ['자음', '겹자음', '끝소리', '성조']) {
        await t.tap(find.text(g));
        await t.pump(const Duration(milliseconds: 400));
      }
      expect(find.text('ba'), findsOneWidget);
      await t.tap(find.text('IPA'));
      await t.pump(const Duration(milliseconds: 400));
      await t.tap(find.text('끝소리'));
      await t.pump(const Duration(milliseconds: 400));
      await t.tap(find.text('-nh'));
      await t.pump(const Duration(milliseconds: 500));
      expect(find.text('남북 차이: 남부 -n / 북부 -ɲ'), findsOneWidget);
      await t.tap(find.text('북부 발음'));
      await t.pump(const Duration(seconds: 2));
      SystemChannels.platform; // keep import
    });
  }
}
