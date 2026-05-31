import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../core/theme.dart';

/// 낮의 꿈 하늘(daydream sky) 배경.
/// 검은 우주 대신 파스텔 하늘 + 부드럽게 흐르는 구름 + 은은한 반짝임.
/// 태양/행성을 이 위에 올리면 "밝은 우주" 톤이 된다.
class DreamSky extends StatefulWidget {
  final Widget? child;
  const DreamSky({super.key, this.child});

  @override
  State<DreamSky> createState() => _DreamSkyState();
}

class _DreamSkyState extends State<DreamSky>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;
  late final List<_Cloud> _clouds;
  late final List<_Spark> _sparks;

  @override
  void initState() {
    super.initState();
    final rnd = math.Random(7);
    _clouds = List.generate(6, (_) {
      return _Cloud(
        y: rnd.nextDouble() * 0.7 + 0.05,
        scale: rnd.nextDouble() * 0.6 + 0.7,
        speed: rnd.nextDouble() * 0.5 + 0.3,
        base: rnd.nextDouble(),
        alpha: rnd.nextDouble() * 0.25 + 0.45,
      );
    });
    final r2 = math.Random(11);
    _sparks = List.generate(40, (_) {
      return _Spark(
        dx: r2.nextDouble(),
        dy: r2.nextDouble(),
        r: r2.nextDouble() * 1.3 + 0.4,
        phase: r2.nextDouble() * math.pi * 2,
        gold: r2.nextBool(),
      );
    });
    _c = AnimationController(vsync: this, duration: const Duration(seconds: 40))
      ..repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Scaffold body는 loose 제약 → SizedBox.expand로 항상 풀스크린.
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: AppTheme.skyGradient),
      child: SizedBox.expand(
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, child) {
            return CustomPaint(
              painter: _SkyPainter(_clouds, _sparks, _c.value),
              child: child,
            );
          },
          child: widget.child,
        ),
      ),
    );
  }
}

class _Cloud {
  final double y, scale, speed, base, alpha;
  const _Cloud({
    required this.y,
    required this.scale,
    required this.speed,
    required this.base,
    required this.alpha,
  });
}

class _Spark {
  final double dx, dy, r, phase;
  final bool gold;
  const _Spark({
    required this.dx,
    required this.dy,
    required this.r,
    required this.phase,
    required this.gold,
  });
}

class _SkyPainter extends CustomPainter {
  final List<_Cloud> clouds;
  final List<_Spark> sparks;
  final double t; // 0..1
  _SkyPainter(this.clouds, this.sparks, this.t);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 부드러운 구름
    for (final cl in clouds) {
      final span = w * 1.4;
      final x = ((cl.base + t * cl.speed) % 1.0) * span - w * 0.2;
      final cy = cl.y * h;
      final s = cl.scale;
      final paint = Paint()
        ..color = Colors.white.withValues(alpha: cl.alpha)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 18 * s);
      // 구름 한 덩이 = 겹친 타원 클러스터
      _puff(canvas, x, cy, 70 * s, 34 * s, paint);
      _puff(canvas, x + 50 * s, cy + 8 * s, 54 * s, 28 * s, paint);
      _puff(canvas, x - 46 * s, cy + 10 * s, 48 * s, 26 * s, paint);
      _puff(canvas, x + 16 * s, cy - 16 * s, 46 * s, 28 * s, paint);
    }

    // 은은한 반짝임(낮의 먼지/별빛 느낌)
    for (final sp in sparks) {
      final tw =
          0.4 + 0.6 * (0.5 + 0.5 * math.sin(t * math.pi * 2 * 2 + sp.phase));
      final base = sp.gold ? AppTheme.gold : Colors.white;
      canvas.drawCircle(
        Offset(sp.dx * w, sp.dy * h),
        sp.r,
        Paint()..color = base.withValues(alpha: 0.10 + 0.35 * tw),
      );
    }
  }

  void _puff(Canvas c, double cx, double cy, double rx, double ry, Paint p) {
    c.drawOval(Rect.fromCenter(center: Offset(cx, cy), width: rx * 2, height: ry * 2), p);
  }

  @override
  bool shouldRepaint(covariant _SkyPainter old) => old.t != t;
}
