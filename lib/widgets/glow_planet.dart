import 'package:flutter/material.dart';

/// 빛나는 행성(구체) — refapp 스타일.
/// 라디얼 그라데이션 + 외곽 글로우 + 살짝 하이라이트.
class GlowPlanet extends StatelessWidget {
  final double size;
  final Color color;
  final Color? glowColor;
  final double glowStrength;

  const GlowPlanet({
    super.key,
    required this.size,
    required this.color,
    this.glowColor,
    this.glowStrength = 0.55,
  });

  @override
  Widget build(BuildContext context) {
    final glow = glowColor ?? color;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          center: const Alignment(-0.35, -0.4),
          radius: 0.95,
          colors: [
            Color.lerp(color, Colors.white, 0.55)!,
            color,
            Color.lerp(color, Colors.black, 0.28)!,
          ],
          stops: const [0.0, 0.55, 1.0],
        ),
        boxShadow: [
          BoxShadow(
            color: glow.withValues(alpha: glowStrength),
            blurRadius: size * 0.6,
            spreadRadius: size * 0.08,
          ),
        ],
      ),
    );
  }
}
