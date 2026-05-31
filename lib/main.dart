import 'package:flutter/material.dart';

import 'core/theme.dart';
import 'screens/splash_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const TalkverseApp());
}

class TalkverseApp extends StatelessWidget {
  const TalkverseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Talkverse',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.dark,
      // 흐름: 스플래시 → 로그인 → 메인(캐릭터+회화우주)
      home: const SplashScreen(),
    );
  }
}
