import 'package:flutter/material.dart' hide Text;
import '../core/tr_text.dart';

import '../core/theme.dart';
import '../core/embed_env.dart';
import 'home_shell_screen.dart';
import 'login_screen.dart';

/// 첫 화면 — daydream 종이톤: 브랜드 마크 + 잔잔한 로딩. 일정 시간 후 로그인으로.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spin;

  @override
  void initState() {
    super.initState();
    _spin = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900))
      ..repeat();

    Future<void>.delayed(const Duration(milliseconds: 1800), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        PageRouteBuilder<void>(
          transitionDuration: const Duration(milliseconds: 600),
          // 통합 앱에서는 로그인 화면(실제 로그인 없는 시작 화면)을 건너뛴다 — 심사 점검 11-23(통합 앱 계정은 Talkverse 쪽에서)
          pageBuilder: (context, a, secondary) => Embed.embedded ? const HomeShellScreen() : const LoginScreen(),
          transitionsBuilder: (context, a, secondary, child) =>
              FadeTransition(opacity: a, child: child),
        ),
      );
    });
  }

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.washed,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Spacer(flex: 3),
            // 브랜드 마크 — 잉크 점 + 워드마크
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: const BoxDecoration(
                      color: AppTheme.ink, shape: BoxShape.circle),
                ),
                const SizedBox(width: 9),
                const Text('그리스어 유니버스',
                    style: TextStyle(
                        color: AppTheme.ink,
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -1.2)),
              ],
            ),
            const SizedBox(height: 10),
            const Text('현지 말투로, 오늘의 5분',
                style: TextStyle(
                    color: AppTheme.muted,
                    fontSize: 14,
                    fontWeight: FontWeight.w500)),
            const Spacer(flex: 3),
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: AppTheme.paper,
                shape: BoxShape.circle,
                border: Border.all(color: AppTheme.line),
                boxShadow: AppTheme.shadow,
              ),
              child: Center(
                child: RotationTransition(
                  turns: _spin,
                  child: const Icon(Icons.autorenew_rounded,
                      color: AppTheme.ink2, size: 24),
                ),
              ),
            ),
            const Spacer(flex: 1),
          ],
        ),
      ),
    );
  }
}
