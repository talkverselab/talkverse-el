import 'package:flutter/material.dart' hide Text;
import '../core/tr_text.dart';

import '../core/theme.dart';
import 'home_shell_screen.dart';
import 'ui_lang_select_screen.dart';

/// 로그인/온보딩 — daydream 종이톤: 잉크 워드마크 + 둥근 인증 버튼.
class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  void _enter(BuildContext context) {
    // 처음이면 화면 언어부터 고른다(43개국 출시, 2026-12-03, vi d0b2495) — 고르면 이 함수로 돌아와 메인으로.
    if (!UiLang.chosen) {
      Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (c) => UiLangSelectScreen(onDone: () => _enter(c)),
      ));
      return;
    }
    // 그리스어는 방언 선택 없이 바로 메인으로.
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 600),
        pageBuilder: (context, a, secondary) => const HomeShellScreen(),
        transitionsBuilder: (context, a, secondary, child) =>
            FadeTransition(opacity: a, child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.washed,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            children: [
              const Spacer(flex: 3),
              Container(
                width: 12,
                height: 12,
                decoration: const BoxDecoration(
                    color: AppTheme.ink, shape: BoxShape.circle),
              ),
              const SizedBox(height: 18),
              const Text(
                '그리스어\n유니버스',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppTheme.ink,
                  fontSize: 40,
                  height: 1.1,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1.6,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                '교과서 말고, 현지 또래의 말로.',
                style: TextStyle(
                    color: AppTheme.muted,
                    fontSize: 15,
                    fontWeight: FontWeight.w500),
              ),
              const Spacer(flex: 4),
              // 인증 버튼들
              _AuthButton(
                label: 'Continue with Google',
                icon: _googleG(),
                background: AppTheme.ink,
                foreground: AppTheme.washed,
                onTap: () => _enter(context),
              ),
              const SizedBox(height: 14),
              _AuthButton(
                label: 'Continue with Apple',
                icon: const Icon(Icons.apple, size: 22, color: AppTheme.ink),
                background: AppTheme.paper,
                foreground: AppTheme.ink,
                outlined: true,
                onTap: () => _enter(context),
              ),
              const SizedBox(height: 20),
              TextButton.icon(
                onPressed: () => _enter(context),
                icon: const Icon(Icons.mail_outline_rounded,
                    size: 20, color: AppTheme.ink2),
                label: const Text(
                  'Continue with Email',
                  style: TextStyle(
                      color: AppTheme.ink2,
                      fontSize: 15,
                      fontWeight: FontWeight.w600),
                ),
              ),
              const Spacer(flex: 1),
            ],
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
  final bool outlined;
  final VoidCallback onTap;

  const _AuthButton({
    required this.label,
    required this.icon,
    required this.background,
    required this.foreground,
    required this.onTap,
    this.outlined = false,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: background,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Container(
          height: 56,
          decoration: outlined
              ? BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: AppTheme.line),
                )
              : null,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              icon,
              const SizedBox(width: 12),
              Text(
                label,
                style: TextStyle(
                  color: foreground,
                  fontSize: 15,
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
