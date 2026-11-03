import 'package:flutter/material.dart';

import 'account/account.dart';
import 'account/purchase.dart';
import 'core/app_prefs.dart';
import 'core/theme.dart';
import 'screens/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppPrefs.load();
  Account.load(); // 저장된 로그인 표시 + 뒤에서 토큰 갱신(기다리지 않음)
  Purchase.configure({
    'vi': ('com.talkverse.vietnameseUniverse.lifetime', 'lang_vi'),
  });
  runApp(const TalkverseApp());
}

class TalkverseApp extends StatelessWidget {
  const TalkverseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '베트남어 유니버스',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      themeMode: ThemeMode.light,
      // 흐름: 스플래시 → 로그인 → 방언 선택 → 홈(daydream 셸)
      home: const SplashScreen(),
    );
  }
}
