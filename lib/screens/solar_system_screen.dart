import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../widgets/starfield.dart';
import '../widgets/glow_planet.dart';
import 'level_journey_screen.dart';

/// 회화 레벨 선택 — 레벨 행성이 항성 둘레를 공전. 레벨 탭 → 여정 화면.
class SolarSystemScreen extends StatefulWidget {
  const SolarSystemScreen({super.key});

  @override
  State<SolarSystemScreen> createState() => _SolarSystemScreenState();
}

class _LevelNode {
  final int level;
  final String subtitle;
  final double orbitRadius; // 0~1
  final double planetSize;
  final Color color;
  final double speed;
  final double phase;
  final bool locked;
  final int completedStages; // 0~4
  const _LevelNode({
    required this.level,
    required this.subtitle,
    required this.orbitRadius,
    required this.planetSize,
    required this.color,
    required this.speed,
    required this.phase,
    this.locked = false,
    this.completedStages = 0,
  });
}

class _SolarSystemScreenState extends State<SolarSystemScreen>
    with TickerProviderStateMixin {
  late final AnimationController _orbit;
  late final AnimationController _pulse;

  static const _levels = <_LevelNode>[
    _LevelNode(
        level: 1,
        subtitle: '첫 인사 · 자기소개',
        orbitRadius: 0.30,
        planetSize: 44,
        color: AppTheme.auroraPink,
        speed: 1.0,
        phase: 0.2,
        completedStages: 1),
    _LevelNode(
        level: 2,
        subtitle: '일상 · 감정 표현',
        orbitRadius: 0.46,
        planetSize: 52,
        color: AppTheme.aurora,
        speed: -0.7,
        phase: 1.6),
    _LevelNode(
        level: 3,
        subtitle: '관계 · 부탁/제안',
        orbitRadius: 0.62,
        planetSize: 40,
        color: AppTheme.auroraCyan,
        speed: 0.5,
        phase: 3.1,
        locked: true),
    _LevelNode(
        level: 4,
        subtitle: '상황별 회화 심화',
        orbitRadius: 0.78,
        planetSize: 56,
        color: AppTheme.gold,
        speed: -0.36,
        phase: 4.7,
        locked: true),
    _LevelNode(
        level: 5,
        subtitle: '자유 대화',
        orbitRadius: 0.92,
        planetSize: 46,
        color: Color(0xFF7FD1A6),
        speed: 0.28,
        phase: 5.9,
        locked: true),
  ];

  @override
  void initState() {
    super.initState();
    _orbit = AnimationController(
        vsync: this, duration: const Duration(seconds: 40))
      ..repeat();
    _pulse = AnimationController(
        vsync: this, duration: const Duration(seconds: 3))
      ..repeat(reverse: true);
  }

  @override
  void dispose() {
    _orbit.dispose();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Starfield(
        starCount: 120,
        child: SafeArea(
          child: Column(
            children: [
              _bar(context),
              Expanded(child: _solar()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 16, 0),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.close_rounded, color: Colors.white),
          ),
          const Spacer(),
          const Text('회화 우주',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w800)),
          const Spacer(),
          const SizedBox(width: 48),
        ],
      ),
    );
  }

  Widget _solar() {
    return LayoutBuilder(builder: (context, cons) {
      final w = cons.maxWidth;
      final h = cons.maxHeight;
      final center = Offset(w / 2, h / 2);
      final maxR = math.min(w, h) / 2 - 24;
      return AnimatedBuilder(
        animation: Listenable.merge([_orbit, _pulse]),
        builder: (context, _) {
          final children = <Widget>[
            Positioned.fill(
              child: CustomPaint(
                painter: _OrbitPainter(
                  center: center,
                  radii: [for (final l in _levels) l.orbitRadius * maxR],
                ),
              ),
            ),
          ];
          final pulse = 1.0 + 0.06 * math.sin(_pulse.value * math.pi * 2);
          children.add(Positioned(
            left: center.dx - 50,
            top: center.dy - 50,
            child: Transform.scale(scale: pulse, child: const _Sun(size: 100)),
          ));
          for (final l in _levels) {
            final angle = l.phase + _orbit.value * 2 * math.pi * l.speed;
            final r = l.orbitRadius * maxR;
            final px = center.dx + r * math.cos(angle);
            final py = center.dy + r * math.sin(angle);
            children.add(Positioned(
              left: px - l.planetSize / 2,
              top: py - l.planetSize / 2 - 18,
              child: _PlanetNode(node: l, onTap: () => _openLevel(l)),
            ));
          }
          return Stack(children: children);
        },
      );
    });
  }

  void _openLevel(_LevelNode l) {
    if (l.locked) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Level ${l.level} — 이전 레벨 완료 필요'),
          duration: const Duration(milliseconds: 1000),
        ),
      );
      return;
    }
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => LevelJourneyScreen(
          level: l.level, completedStages: l.completedStages),
    ));
  }
}

class _Sun extends StatelessWidget {
  final double size;
  const _Sun({required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const RadialGradient(
          colors: [Colors.white, AppTheme.gold, Color(0xFFFF8A6B)],
          stops: [0.0, 0.5, 1.0],
        ),
        boxShadow: [
          BoxShadow(
              color: AppTheme.gold.withValues(alpha: 0.6),
              blurRadius: size * 0.7,
              spreadRadius: size * 0.12),
        ],
      ),
      child: const Center(
        child: Text('✦', style: TextStyle(fontSize: 28, color: Colors.white)),
      ),
    );
  }
}

class _PlanetNode extends StatelessWidget {
  final _LevelNode node;
  final VoidCallback onTap;
  const _PlanetNode({required this.node, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            alignment: Alignment.center,
            children: [
              Opacity(
                opacity: node.locked ? 0.45 : 1.0,
                child: GlowPlanet(
                    size: node.planetSize,
                    color: node.color,
                    glowStrength: node.locked ? 0.2 : 0.5),
              ),
              if (node.locked)
                const Icon(Icons.lock_rounded, size: 18, color: Colors.white70),
            ],
          ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text('Level ${node.level}',
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}

class _OrbitPainter extends CustomPainter {
  final Offset center;
  final List<double> radii;
  _OrbitPainter({required this.center, required this.radii});

  @override
  void paint(Canvas c, Size s) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = Colors.white.withValues(alpha: 0.10);
    for (final r in radii) {
      c.drawCircle(center, r, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _OrbitPainter old) => old.center != center;
}
