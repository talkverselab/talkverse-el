import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../widgets/starfield.dart';
import '../widgets/glow_planet.dart';

/// 레벨/스킬 노드 모델.
class LevelNode {
  final String title; // 레벨명
  final String subtitle; // 한 줄 설명
  final int lessons; // 레슨 수
  final double orbitRadius; // 궤도 반지름 (0~1, 화면폭 기준 비율)
  final double planetSize;
  final Color color;
  final double speed; // 공전 속도 (음수면 반대방향)
  final double phase; // 시작 각도
  final bool locked;
  final double progress; // 0~1

  const LevelNode({
    required this.title,
    required this.subtitle,
    required this.lessons,
    required this.orbitRadius,
    required this.planetSize,
    required this.color,
    required this.speed,
    required this.phase,
    this.locked = false,
    this.progress = 0,
  });
}

/// 메인 화면 — 레벨별 회화·스킬트리가 태양계처럼 공전.
class SolarSystemScreen extends StatefulWidget {
  const SolarSystemScreen({super.key});

  @override
  State<SolarSystemScreen> createState() => _SolarSystemScreenState();
}

class _SolarSystemScreenState extends State<SolarSystemScreen>
    with TickerProviderStateMixin {
  late final AnimationController _orbit; // 공전 (0..1 무한)
  late final AnimationController _pulse; // 항성 맥동

  static const _levels = <LevelNode>[
    LevelNode(
      title: 'Level 1',
      subtitle: '첫 인사 · 자기소개',
      lessons: 8,
      orbitRadius: 0.30,
      planetSize: 44,
      color: AppTheme.auroraPink,
      speed: 1.0,
      phase: 0.2,
      progress: 0.6,
    ),
    LevelNode(
      title: 'Level 2',
      subtitle: '일상 · 감정 표현',
      lessons: 10,
      orbitRadius: 0.44,
      planetSize: 52,
      color: AppTheme.aurora,
      speed: -0.7,
      phase: 1.6,
      progress: 0.25,
    ),
    LevelNode(
      title: 'Level 3',
      subtitle: '관계 · 부탁/제안',
      lessons: 12,
      orbitRadius: 0.60,
      planetSize: 40,
      color: AppTheme.auroraCyan,
      speed: 0.5,
      phase: 3.1,
    ),
    LevelNode(
      title: 'Level 4',
      subtitle: '상황별 회화 심화',
      lessons: 14,
      orbitRadius: 0.74,
      planetSize: 58,
      color: AppTheme.gold,
      speed: -0.36,
      phase: 4.7,
      locked: true,
    ),
    LevelNode(
      title: 'Level 5',
      subtitle: '자유 대화',
      lessons: 16,
      orbitRadius: 0.90,
      planetSize: 46,
      color: Color(0xFF7FD1A6),
      speed: 0.28,
      phase: 5.9,
      locked: true,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _orbit = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 40), // 한 바퀴 기준 시간
    )..repeat();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);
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
      extendBody: true,
      body: Starfield(
        starCount: 120,
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              const _TopBar(),
              Expanded(child: _buildSolarSystem()),
            ],
          ),
        ),
      ),
      bottomNavigationBar: const _GlassNavBar(),
    );
  }

  Widget _buildSolarSystem() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;
        final center = Offset(w / 2, h / 2);
        // 궤도 최대 반지름 = 짧은 변 기준
        final maxR = math.min(w, h) / 2 - 24;

        return AnimatedBuilder(
          animation: Listenable.merge([_orbit, _pulse]),
          builder: (context, _) {
            final children = <Widget>[];

            // 1) 궤도 링
            children.add(Positioned.fill(
              child: CustomPaint(
                painter: _OrbitPainter(
                  center: center,
                  radii: [for (final l in _levels) l.orbitRadius * maxR],
                ),
              ),
            ));

            // 2) 중심 항성(코어)
            final pulse = 1.0 + 0.06 * math.sin(_pulse.value * math.pi * 2);
            children.add(Positioned(
              left: center.dx - 50,
              top: center.dy - 50,
              child: GestureDetector(
                onTap: () => _showCore(context),
                child: Transform.scale(
                  scale: pulse,
                  child: const _Sun(size: 100),
                ),
              ),
            ));

            // 3) 공전 행성들
            for (final l in _levels) {
              final angle =
                  l.phase + _orbit.value * 2 * math.pi * l.speed;
              final r = l.orbitRadius * maxR;
              final px = center.dx + r * math.cos(angle);
              final py = center.dy + r * math.sin(angle);
              children.add(Positioned(
                left: px - l.planetSize / 2,
                top: py - l.planetSize / 2 - 18, // 라벨 공간
                child: _PlanetNode(
                  node: l,
                  onTap: () => _showLevel(context, l),
                ),
              ));
            }

            return Stack(children: children);
          },
        );
      },
    );
  }

  void _showCore(BuildContext context) {
    _sheet(
      context,
      color: AppTheme.gold,
      title: '나의 우주',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: const [
          _StatRow('전체 진행도', '32%'),
          _StatRow('연속 학습', '5일 🔥'),
          _StatRow('완료한 레슨', '11 / 60'),
        ],
      ),
    );
  }

  void _showLevel(BuildContext context, LevelNode l) {
    _sheet(
      context,
      color: l.color,
      title: l.title,
      subtitle: l.subtitle,
      locked: l.locked,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _StatRow('레슨', '${l.lessons}개'),
          _StatRow('진행도', '${(l.progress * 100).round()}%'),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: l.locked ? Colors.white24 : l.color,
                foregroundColor: l.locked ? Colors.white54 : Colors.black87,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              onPressed: l.locked
                  ? null
                  : () {
                      Navigator.of(context).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('${l.title} 시작 — 회화 화면 준비 중'),
                          duration: const Duration(milliseconds: 1100),
                        ),
                      );
                    },
              icon: Icon(l.locked
                  ? Icons.lock_rounded
                  : Icons.play_arrow_rounded),
              label: Text(l.locked ? '잠김 (이전 레벨 완료 필요)' : '회화 시작'),
            ),
          ),
        ],
      ),
    );
  }

  void _sheet(
    BuildContext context, {
    required Color color,
    required String title,
    String? subtitle,
    bool locked = false,
    required Widget body,
  }) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppTheme.spaceMid,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 18, 24, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                GlowPlanet(size: 38, color: color, glowStrength: 0.6),
                const SizedBox(width: 14),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: Colors.white)),
                    if (subtitle != null)
                      Text(subtitle,
                          style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.7))),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 20),
            body,
          ],
        ),
      ),
    );
  }
}

/// 상단 인사 + 스트릭 (refapp/Ahead UX).
class _TopBar extends StatelessWidget {
  const _TopBar();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('안녕하세요 👋',
                    style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.7),
                        fontSize: 14)),
                const SizedBox(height: 2),
                const Text('오늘의 우주를 탐험해요',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w800)),
              ],
            ),
          ),
          _StreakChip(),
        ],
      ),
    );
  }
}

class _StreakChip extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
      ),
      child: const Row(
        children: [
          Text('🔥', style: TextStyle(fontSize: 16)),
          SizedBox(width: 6),
          Text('5',
              style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 16)),
        ],
      ),
    );
  }
}

/// 중심 항성.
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
            spreadRadius: size * 0.12,
          ),
          BoxShadow(
            color: const Color(0xFFFF8A6B).withValues(alpha: 0.35),
            blurRadius: size * 1.1,
            spreadRadius: size * 0.2,
          ),
        ],
      ),
      child: const Center(
        child: Text('✦',
            style: TextStyle(fontSize: 28, color: Colors.white)),
      ),
    );
  }
}

/// 공전하는 행성 노드 (행성 + 라벨).
class _PlanetNode extends StatelessWidget {
  final LevelNode node;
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
                  glowStrength: node.locked ? 0.2 : 0.5,
                ),
              ),
              if (node.locked)
                const Icon(Icons.lock_rounded,
                    size: 18, color: Colors.white70),
            ],
          ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              node.title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 궤도 링 페인터.
class _OrbitPainter extends CustomPainter {
  final Offset center;
  final List<double> radii;
  _OrbitPainter({required this.center, required this.radii});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = Colors.white.withValues(alpha: 0.10);
    for (final r in radii) {
      canvas.drawCircle(center, r, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _OrbitPainter old) =>
      old.center != center || !_listEq(old.radii, radii);

  static bool _listEq(List<double> a, List<double> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

class _StatRow extends StatelessWidget {
  final String label;
  final String value;
  const _StatRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: TextStyle(color: Colors.white.withValues(alpha: 0.65))),
          Text(value,
              style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 15)),
        ],
      ),
    );
  }
}

/// 하단 글래스 내비게이션 바.
class _GlassNavBar extends StatelessWidget {
  const _GlassNavBar();

  @override
  Widget build(BuildContext context) {
    const items = [
      (Icons.public_rounded, '우주'),
      (Icons.forum_rounded, '회화'),
      (Icons.style_rounded, '단어'),
      (Icons.person_rounded, '나'),
    ];
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          for (var i = 0; i < items.length; i++)
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(items[i].$1,
                    color: i == 0 ? AppTheme.gold : Colors.white60, size: 26),
                const SizedBox(height: 2),
                Text(items[i].$2,
                    style: TextStyle(
                        color: i == 0 ? AppTheme.gold : Colors.white60,
                        fontSize: 11,
                        fontWeight: FontWeight.w600)),
              ],
            ),
        ],
      ),
    );
  }
}
