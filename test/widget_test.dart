import 'package:flutter_test/flutter_test.dart';

import 'package:vietnamese_universe/embed.dart';
import 'package:vietnamese_universe/screens/splash_screen.dart';

void main() {
  group('Talkverse 앱', () {
    testWidgets('앱이 스플래시 화면으로 부팅된다', (tester) async {
      await tester.pumpWidget(const TalkverseApp());
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(SplashScreen), findsOneWidget);
    });
  });
}
