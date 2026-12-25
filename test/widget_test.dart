import 'package:flutter_test/flutter_test.dart';

import 'package:flutter/foundation.dart';
import 'package:greek_universe/embed.dart';
import 'package:greek_universe/screens/splash_screen.dart';

void main() {
  group('Talkverse 앱', () {
    testWidgets('앱이 스플래시 화면으로 부팅된다', (tester) async {
      await tester.pumpWidget(TalkverseApp(startup: ValueNotifier(false)));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byType(SplashScreen), findsOneWidget);
    });
  });
}
