import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../widgets/starfield.dart';
import '../widgets/glow_planet.dart';
import 'login_screen.dart';

/// 첫 화면: 별필드 + 빛나는 행성 + 둥근 로딩. 일정 시간 후 로그인으로 전환.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _float;
  late final AnimationController _spin;

  @override
  void initState() {
    super.initState();
    _float = AnimationController(
        vsync: this, duration: const Duration(seconds: 4))
      ..repeat(reverse: true);
    _spin = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900))
      ..repeat();

    Future<void>.delayed(const Duration(milliseconds: 2600), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        PageRouteBuilder<void>(
          transitionDuration: const Duration(milliseconds: 700),
          pageBuilder: (context, a, secondary) => const LoginScreen(),
          transitionsBuilder: (context, a, secondary, child) =>
              FadeTransition(opacity: a, child: child),
        ),
      );
    });
  }

  @override
  void dispose() {
    _float.dispose();
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Starfield(
        starCount: 110,
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Spacer(flex: 3),
              // 연한 자주색 행성 (은은한 글로우)
              Center(
                child: AnimatedBuilder(
                  animation: _float,
                  builder: (context, child) {
                    final dy = (_float.value - 0.5) * 22;
                    return Transform.translate(
                        offset: Offset(0, dy), child: child);
                  },
                  child: const GlowPlanet(
                    size: 170,
                    color: AppTheme.violetLight,
                    glowColor: AppTheme.violetBright,
                    glowStrength: 0.4,
                  ),
                ),
              ),
              const Spacer(flex: 3),
              Center(
                child: Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.92),
                      shape: BoxShape.circle),
                  child: Center(
                    child: RotationTransition(
                      turns: _spin,
                      child: const Icon(Icons.autorenew_rounded,
                          color: AppTheme.violet, size: 28),
                    ),
                  ),
                ),
              ),
              const Spacer(flex: 1),
            ],
          ),
        ),
      ),
    );
  }
}
