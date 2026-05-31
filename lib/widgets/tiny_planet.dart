import 'dart:math' as math;
import 'package:flutter/material.dart';

/// 귀여운 "작은 행성(tiny planet)" — 단색 입체 구 + 비스듬한 길(밴드) + 작은 나무.
/// (대륙이 빽빽한 지구가 아니라, 깔끔한 미니 월드 느낌)
class TinyPlanet extends StatelessWidget {
  final double size;
  final Color color;
  final double glowStrength;
  const TinyPlanet({
    super.key,
    required this.size,
    required this.color,
    this.glowStrength = 0.5,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _TinyPlanetPainter(color: color, glow: glowStrength),
      ),
    );
  }
}

class _TinyPlanetPainter extends CustomPainter {
  final Color color;
  final double glow;
  _TinyPlanetPainter({required this.color, required this.glow});

  @override
  void paint(Canvas c, Size s) {
    final r = s.width / 2;
    final center = Offset(r, r);

    final hi = Color.lerp(color, Colors.white, 0.55)!;
    final dark = Color.lerp(color, const Color(0xFF1A1030), 0.32)!;

    // 1) 부드러운 글로우(구 둘레)
    if (glow > 0) {
      c.drawCircle(
        center,
        r * 1.32,
        Paint()
          ..shader = RadialGradient(
            colors: [
              color.withValues(alpha: 0.0),
              color.withValues(alpha: 0.0),
              color.withValues(alpha: 0.42 * glow),
              color.withValues(alpha: 0.0),
            ],
            stops: const [0.0, 0.58, 0.74, 1.0],
          ).createShader(Rect.fromCircle(center: center, radius: r * 1.32)),
      );
    }

    // 2) 입체 구(좌상단 하이라이트 → 우하단 그림자)
    c.drawCircle(
      center,
      r,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.42, -0.46),
          radius: 1.05,
          colors: [hi, color, dark],
          stops: const [0.0, 0.55, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: r)),
    );

    // 3) 비스듬한 길(밴드) — 구 안에 클립
    c.save();
    c.clipPath(Path()..addOval(Rect.fromCircle(center: center, radius: r)));
    c.translate(center.dx, center.dy);
    c.rotate(-0.55);
    final bw = r * 0.22;
    c.drawRect(
      Rect.fromCenter(center: Offset.zero, width: r * 2.6, height: bw),
      Paint()..color = const Color(0xFFCBD5E8).withValues(alpha: 0.6),
    );
    final edge = Paint()
      ..color = Colors.white.withValues(alpha: 0.75)
      ..strokeWidth = r * 0.03
      ..strokeCap = StrokeCap.round;
    c.drawLine(Offset(-r * 1.3, -bw / 2), Offset(r * 1.3, -bw / 2), edge);
    c.drawLine(Offset(-r * 1.3, bw / 2), Offset(r * 1.3, bw / 2), edge);
    c.restore();

    // 4) 위쪽 가장자리에 작은 나무 몇 그루(구 밖으로 살짝 돌출)
    _tree(c, center, r, -68);
    _tree(c, center, r, -96);
    _tree(c, center, r, -122);

    // 5) 살짝 윗쪽 스페큘러 하이라이트
    c.drawCircle(
      center.translate(-r * 0.34, -r * 0.38),
      r * 0.16,
      Paint()..color = Colors.white.withValues(alpha: 0.28),
    );
  }

  void _tree(Canvas c, Offset center, double r, double deg) {
    final a = deg * math.pi / 180;
    final dir = Offset(math.cos(a), math.sin(a));
    final base = center + dir * (r * 0.95);
    // 줄기
    c.drawLine(
      base,
      center + dir * (r * 1.04),
      Paint()
        ..color = const Color(0xFF8A5A3B)
        ..strokeWidth = r * 0.055
        ..strokeCap = StrokeCap.round,
    );
    // 잎(귀여운 둥근 두 덩이)
    final fol = center + dir * (r * 1.14);
    final green = Paint()..color = const Color(0xFF49B36B);
    c.drawCircle(fol, r * 0.135, green);
    c.drawCircle(fol.translate(-r * 0.085, r * 0.02), r * 0.10, green);
    c.drawCircle(
      fol.translate(-r * 0.04, -r * 0.05),
      r * 0.055,
      Paint()..color = const Color(0xFF74D193),
    );
  }

  @override
  bool shouldRepaint(covariant _TinyPlanetPainter old) =>
      old.color != color || old.glow != glow;
}
