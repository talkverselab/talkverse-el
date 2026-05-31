import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../widgets/dream_sky.dart';
import 'dialect_select_screen.dart';

/// 로그인/온보딩 (Image #1 참고): 몽환적 하늘 + serif 타이틀 + 둥근 인증 버튼.
class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  void _enter(BuildContext context) {
    // 메인 진입 전 방언 선택 (북부 하노이 / 남부 호치민).
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 700),
        pageBuilder: (context, a, secondary) => const DialectSelectScreen(),
        transitionsBuilder: (context, a, secondary, child) =>
            FadeTransition(opacity: a, child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DreamSky(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Column(
              children: [
                const Spacer(flex: 3),
                // 로고 마크 (임시 — 추후 브랜드 에셋 교체)
                const Icon(Icons.auto_awesome,
                    size: 44, color: Colors.white),
                const SizedBox(height: 18),
                // serif 히어로 타이틀
                const Text(
                  'Talkverse',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamilyFallback: AppTheme.serifFallback,
                    fontSize: 46,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                    letterSpacing: 0.5,
                    shadows: [
                      Shadow(
                        color: Colors.black26,
                        blurRadius: 12,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  '오늘도 한 걸음, 별처럼',
                  style: TextStyle(
                    fontSize: 15,
                    color: Colors.white.withValues(alpha: 0.92),
                  ),
                ),
                const Spacer(flex: 4),
                // 인증 버튼들
                _AuthButton(
                  label: 'Continue with Google',
                  icon: _googleG(),
                  background: const Color(0xFF111317),
                  foreground: Colors.white,
                  onTap: () => _enter(context),
                ),
                const SizedBox(height: 14),
                _AuthButton(
                  label: 'Continue with Apple',
                  icon: const Icon(Icons.apple, size: 22, color: Colors.black),
                  background: Colors.white.withValues(alpha: 0.85),
                  foreground: Colors.black,
                  onTap: () => _enter(context),
                ),
                const SizedBox(height: 20),
                TextButton.icon(
                  onPressed: () => _enter(context),
                  icon: const Icon(Icons.mail_outline_rounded,
                      size: 20, color: Colors.black87),
                  label: const Text(
                    'Continue with Email',
                    style: TextStyle(
                        color: Colors.black87,
                        fontSize: 15,
                        fontWeight: FontWeight.w600),
                  ),
                ),
                const Spacer(flex: 1),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _googleG() => Container(
        width: 22,
        height: 22,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
        ),
        child: const Text(
          'G',
          style: TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: 15,
            color: Color(0xFF4285F4),
          ),
        ),
      );
}

class _AuthButton extends StatelessWidget {
  final String label;
  final Widget icon;
  final Color background;
  final Color foreground;
  final VoidCallback onTap;

  const _AuthButton({
    required this.label,
    required this.icon,
    required this.background,
    required this.foreground,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: background,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: SizedBox(
          height: 58,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              icon,
              const SizedBox(width: 12),
              Text(
                label,
                style: TextStyle(
                  color: foreground,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
