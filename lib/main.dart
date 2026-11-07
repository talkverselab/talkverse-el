import 'dart:ui' show PlatformDispatcher;

import 'package:flutter/material.dart';

import 'account/account.dart';
import 'account/purchase.dart';
import 'core/app_prefs.dart';
import 'core/theme.dart';
import 'screens/splash_screen.dart';
import 'screens/sync_screen.dart';
import 'services/content_sync.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppPrefs.load();
  Account.load(); // 저장된 로그인 표시 + 뒤에서 토큰 갱신(기다리지 않음)
  Purchase.configure({
    'vi': ('com.talkverse.vietnameseUniverse.lifetime', 'lang_vi'),
  });
  // 그림(장면 컷·단어 그림) 기기 내려받기: 그림 버전이 다르면 로딩 화면에서 받고 시작(사용자 지시 2026-11-04)
  final v = PlatformDispatcher.instance.views.first;
  final large = (v.physicalSize / v.devicePixelRatio).shortestSide >= 600; // 태블릿 = 큰 컷(1168)
  final needSync = await ContentSync.instance.init(large: large, region: AppPrefs.regionKey, female: AppPrefs.isFemale);
  runApp(TalkverseApp(syncFirst: needSync));
}

class TalkverseApp extends StatelessWidget {
  final bool syncFirst;
  const TalkverseApp({super.key, this.syncFirst = false});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '베트남어 유니버스',
      scaffoldMessengerKey: AppPrefs.messengerKey,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      themeMode: ThemeMode.light,
      // 흐름: 스플래시 → 로그인 → 방언 선택 → 홈(daydream 셸)
      home: syncFirst ? const SyncScreen(next: SplashScreen()) : const SplashScreen(),
    );
  }
}
