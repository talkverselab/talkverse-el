import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../core/theme.dart';

/// 딥 네이비 우주 배경 + 은은하게 반짝이는 별필드.
/// 시드 고정으로 별 위치는 일정, 밝기만 부드럽게 트윙클.
class Starfield extends StatefulWidget {
  final int starCount;
  final Widget? child;
  final Gradient? gradient;
  const Starfield({super.key, this.starCount = 90, this.child, this.gradient});

  @override
  State<Starfield> createState() => _StarfieldState();
}

class _StarfieldState extends State<Starfield>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final List<_Star> _stars;

  @override
  void initState() {
    super.initState();
    final rnd = math.Random(42); // 시드 고정
    _stars = List.generate(widget.starCount, (_) {
      return _Star(
        dx: rnd.nextDouble(),
        dy: rnd.nextDouble(),
        radius: rnd.nextDouble() * 1.4 + 0.4,
        phase: rnd.nextDouble() * math.pi * 2,
        speed: rnd.nextDouble() * 0.6 + 0.4,
      );
    });
    _c = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Scaffold body는 loose 제약을 주므로 SizedBox.expand로 항상 화면을 꽉 채운다.
    // (없으면 CustomPaint가 자식 크기에 맞춰 쪼그라들어 별/본문이 상단 띠만 렌더됨)
    return DecoratedBox(
      decoration: BoxDecoration(gradient: widget.gradient ?? AppTheme.spaceGradient),
      child: SizedBox.expand(
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, child) {
            return CustomPaint(
              painter: _StarPainter(_stars, _c.value),
              child: child,
            );
          },
          child: widget.child,
        ),
      ),
    );
  }
}

class _Star {
  final double dx, dy, radius, phase, speed;
  const _Star({
    required this.dx,
    required this.dy,
    required this.radius,
    required this.phase,
    required this.speed,
  });
}

class _StarPainter extends CustomPainter {
  final List<_Star> stars;
  final double t; // 0..1
  _StarPainter(this.stars, this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white;
    for (final s in stars) {
      final twinkle =
          0.45 + 0.55 * (0.5 + 0.5 * math.sin(t * math.pi * 2 * s.speed + s.phase));
      paint.color = Colors.white.withValues(alpha: 0.20 + 0.55 * twinkle);
      canvas.drawCircle(
        Offset(s.dx * size.width, s.dy * size.height),
        s.radius,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _StarPainter old) => old.t != t;
}
