import 'package:flutter/material.dart' hide Text;

import '../core/embed_env.dart';
import '../core/ui_lang.dart';
import 'home_shell_screen.dart';
import 'ui_lang_select_screen.dart';

/// 첫 실행 갈림길 — 앱 이름·로그인 단추 화면 없이 바로 간다(사용자 확정 12-08, NOTICES 「첫 실행 흐름 통일」).
/// 흐름: (처음이면 내용 내려받기 = SyncScreen) → 화면 언어 고르기(처음 한 번, 기본 = 기기 언어) → 홈.
/// 로그인은 프로필에서만(선택). 통합 앱 안에서는 지금처럼 바로 홈.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  late bool _pickLang = !Embed.embedded && !UiLang.chosen;

  @override
  Widget build(BuildContext context) {
    if (_pickLang) {
      // 고르면 UiLang.set 이 앱을 새 언어로 다시 그린다 — 그때는 chosen 이라 홈으로 온다.
      return UiLangSelectScreen(onDone: () {
        if (mounted) setState(() => _pickLang = false);
      });
    }
    return const HomeShellScreen();
  }
}
