import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../widgets/starfield.dart';
import '../widgets/glow_planet.dart';
import 'login_screen.dart';

/// 첫 화면 (Image #2 참고): 별필드 + 빛나는 행성 + 둥근 로딩.
/// 일정 시간 후 로그인 화면으로 자동 전환.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _float; // 행성 부유
  late final AnimationController _spin; // 로딩 스피너

  @override
  void initState() {
    super.initState();
    _float = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat(reverse: true);
    _spin = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();

    // 자동 전환 (프로토타입). 추후 인증 체크로 대체.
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
            children: [
              const Spacer(flex: 3),
              // 부유하는 빛나는 행성
              AnimatedBuilder(
                animation: _float,
                builder: (context, child) {
                  final dy = (_float.value - 0.5) * 22;
                  return Transform.translate(
                    offset: Offset(0, dy),
                    child: child,
                  );
                },
                child: const GlowPlanet(
                  size: 180,
                  color: AppTheme.auroraCyan,
                  glowColor: Color(0xFF3AA0FF),
                  glowStrength: 0.7,
                ),
              ),
              const Spacer(flex: 3),
              // 둥근 흰 로딩 버튼
              Container(
                width: 72,
                height: 72,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: RotationTransition(
                    turns: _spin,
                    child: const Icon(
                      Icons.autorenew_rounded,
                      color: AppTheme.spaceMid,
                      size: 30,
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
