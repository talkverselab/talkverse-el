import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../core/app_prefs.dart';
import '../core/theme.dart';
import '../models/skill_tree.dart';
import '../widgets/dream_sky.dart';
import '../widgets/tiny_planet.dart';
import '../widgets/character_avatar.dart';
import 'chat_list_screen.dart';
import 'dialect_select_screen.dart';
import 'level_journey_screen.dart';
import 'skill_tree_screen.dart';

/// 메인 화면 = 회화 우주.
/// 레벨 행성이 항성 둘레를 공전. 우측 상단에 캐릭터(한 개체) → 탭하면 스킬트리.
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
  final tree = SkillTree.demo;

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
    _orbit =
        AnimationController(vsync: this, duration: const Duration(seconds: 40))
          ..repeat();
    _pulse =
        AnimationController(vsync: this, duration: const Duration(seconds: 3))
          ..repeat(reverse: true);
  }

  @override
  void dispose() {
    _orbit.dispose();
    _pulse.dispose();
    super.dispose();
  }

  void _openSkillTree() {
    Navigator.of(context).push(PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 420),
      pageBuilder: (context, anim, secondary) => SkillTreeScreen(tree: tree),
      transitionsBuilder: (context, a, secondary, child) {
        final cv = CurvedAnimation(parent: a, curve: Curves.easeOutCubic);
        return FadeTransition(
          opacity: cv,
          child: ScaleTransition(
            scale: Tween(begin: 0.7, end: 1.0).animate(cv),
            alignment: Alignment.topRight,
            child: child,
          ),
        );
      },
    ));
  }

  @override
  Widget build(BuildContext context) {
    final tier = tree.weaponTier;
    return Scaffold(
      bottomNavigationBar: _bottomMenu(),
      body: DreamSky(
        child: SafeArea(
          child: Stack(
            children: [
              // 회화 우주(전체)
              Positioned.fill(
                child: Column(
                  children: [
                    const SizedBox(height: 52), // 상단바 공간
                    Expanded(child: _solar()),
                  ],
                ),
              ),
              // 상단바: 타이틀 + 스트릭
              _topBar(tier),
            ],
          ),
        ),
      ),
    );
  }

  Widget _topBar(int tier) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
      child: Row(
        children: [
          const Text('Talkverse',
              style: TextStyle(
                  color: AppTheme.spaceTop,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  fontFamilyFallback: AppTheme.serifFallback)),
          const SizedBox(width: 10),
          const Text('회화 우주',
              style: TextStyle(color: Colors.black54, fontSize: 13)),
          const Spacer(),
          // 방언 전환 칩 (현재 남부/북부 표시 → 탭하면 재선택)
          GestureDetector(
            onTap: () async {
              await Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => const DialectSelectScreen(reselect: true)));
              if (mounted) setState(() {});
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: Colors.white.withValues(alpha: 0.8)),
              ),
              child: Row(children: [
                const Icon(Icons.public_rounded,
                    size: 14, color: AppTheme.spaceTop),
                const SizedBox(width: 4),
                Text(AppPrefs.label,
                    style: const TextStyle(
                        color: Colors.black87,
                        fontSize: 13,
                        fontWeight: FontWeight.w800)),
                const Icon(Icons.expand_more_rounded,
                    size: 16, color: Colors.black54),
              ]),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white.withValues(alpha: 0.8)),
            ),
            child: const Row(children: [
              Text('🔥', style: TextStyle(fontSize: 14)),
              SizedBox(width: 4),
              Text('5',
                  style: TextStyle(
                      color: Colors.black87, fontWeight: FontWeight.w800)),
            ]),
          ),
        ],
      ),
    );
  }

  /// 우측 상단 캐릭터 + 장비단계 뱃지. 탭하면 스킬트리.
  // ignore: unused_element
  Widget _cornerCharacter(int tier) {
    return GestureDetector(
      onTap: _openSkillTree,
      child: Column(
        children: [
          SizedBox(
            width: 96,
            height: 110,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                CharacterAvatar(tier: tier),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(children: [
                      const Icon(Icons.star_rounded,
                          color: AppTheme.gold, size: 13),
                      const SizedBox(width: 3),
                      Text('$tier/5',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w700)),
                    ]),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // 하단 메뉴(글래스) — 회화우주 / 스킬트리 / 여정 / 프로필
  Widget _bottomMenu() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.65),
        border: Border(
            top: BorderSide(color: Colors.black.withValues(alpha: 0.06))),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _menuItem(Icons.public_rounded, '회화우주', true, () {}),
              _menuItem(Icons.account_tree_rounded, '스킬트리', false,
                  _openSkillTree),
              _menuItem(Icons.map_rounded, '여정', false,
                  () => _openLevel(_levels.first)),
              _menuItem(Icons.person_rounded, '프로필', false, () {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                    content: Text('프로필 — 준비 중'),
                    duration: Duration(milliseconds: 900)));
              }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _menuItem(IconData icon, String label, bool active, VoidCallback onTap) {
    final color = active ? AppTheme.violet : Colors.black54;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 3),
            Text(label,
                style: TextStyle(
                    color: color,
                    fontSize: 11,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w500)),
          ],
        ),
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
          // 가운데: 홈 행성 + 그 위에 선 캐릭터(refapp풍). 탭하면 스킬트리.
          final bobC = math.sin(_pulse.value * math.pi * 2) * 3;
          const homeR = 60.0;
          children.add(Positioned(
            left: center.dx - homeR,
            top: center.dy - homeR,
            child: GestureDetector(
              onTap: _openSkillTree,
              behavior: HitTestBehavior.opaque,
              child: const TinyPlanet(size: homeR * 2, color: Color(0xFF8FD9FF)),
            ),
          ));
          children.add(Positioned(
            left: center.dx - 50,
            top: center.dy - homeR - 104 + bobC,
            child: GestureDetector(
              onTap: _openSkillTree,
              behavior: HitTestBehavior.opaque,
              child: SizedBox(
                width: 100,
                height: 138,
                child: CharacterAvatar(tier: tree.weaponTier),
              ),
            ),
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
    // Level 2 = R2 챗 대화(데이팅앱/언어교류앱 첫 접촉) 목록.
    if (l.level == 2) {
      Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => const ChatListScreen()));
      return;
    }
    // 행성 탭 = 해당 레벨의 회화 여정. Level 1은 여정 장애물이 R1 플래시카드 단계.
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => LevelJourneyScreen(
          level: l.level,
          completedStages: l.completedStages,
          color: l.color,
          usesFlashcards: l.level == 1),
    ));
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
                opacity: node.locked ? 0.5 : 1.0,
                child: TinyPlanet(
                    size: node.planetSize,
                    color: node.color,
                    glowStrength: node.locked ? 0.15 : 0.45),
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
      ..color = Colors.black.withValues(alpha: 0.07);
    for (final r in radii) {
      c.drawCircle(center, r, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _OrbitPainter old) => old.center != center;
}
