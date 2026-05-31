import 'package:flutter_test/flutter_test.dart';

import 'package:vietnamese_universe/main.dart';
import 'package:vietnamese_universe/screens/splash_screen.dart';

void main() {
  group('Universe 앱', () {
    testWidgets('앱이 스플래시 화면으로 부팅된다', (tester) async {
      await tester.pumpWidget(const UniverseApp());
      // 스플래시는 타이머로 전환되므로 settle 대신 단발 pump.
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(SplashScreen), findsOneWidget);
    });
  });
}
