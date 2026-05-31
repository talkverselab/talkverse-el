import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../models/skill_tree.dart';
import '../widgets/starfield.dart';
import '../widgets/character_avatar.dart';
import 'skill_tree_screen.dart';
import 'level_journey_screen.dart';

/// 메인 화면.
/// - 상단 절반: 캐릭터 상반신 + 좌우 스킬트리 노드. 탭하면 줌인 → SkillTreeScreen.
/// - 하단 절반: 회화 레벨(우주). 우주 탭하면 줌인 → LevelJourneyScreen.
class MainHomeScreen extends StatefulWidget {
  const MainHomeScreen({super.key});

  @override
  State<MainHomeScreen> createState() => _MainHomeScreenState();
}

class _MainHomeScreenState extends State<MainHomeScreen> {
  final tree = SkillTree.demo;

  void _zoomTo(Widget screen, Alignment from) {
    Navigator.of(context).push(PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 480),
      pageBuilder: (context, anim, secondary) => screen,
      transitionsBuilder: (context, anim, secondary, child) {
        final curved =
            CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween(begin: 0.7, end: 1.0).animate(curved),
            alignment: from,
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
      body: Starfield(
        starCount: 80,
        gradient: AppTheme.purpleGradient,
        child: SafeArea(
          child: Column(
            children: [
              _topBar(tier),
              // ── 상단 절반: 캐릭터 + 좌우 스킬 ──
              Expanded(
                flex: 5,
                child: GestureDetector(
                  onTap: () => _zoomTo(
                      SkillTreeScreen(tree: tree), Alignment.topCenter),
                  child: _characterArea(tier),
                ),
              ),
              // ── 하단 절반: 회화 우주 ──
              Expanded(
                flex: 5,
                child: GestureDetector(
                  onTap: () => _zoomTo(
                      const LevelJourneyScreen(level: 1, completedStages: 1),
                      Alignment.bottomCenter),
                  child: _universeArea(),
                ),
              ),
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
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  fontFamilyFallback: AppTheme.serifFallback)),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
            ),
            child: Row(children: [
              const Icon(Icons.star_rounded, color: AppTheme.gold, size: 18),
              const SizedBox(width: 4),
              Text('$tier/5',
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w800)),
            ]),
          ),
        ],
      ),
    );
  }

  Widget _characterArea(int tier) {
    return LayoutBuilder(builder: (context, cons) {
      final w = cons.maxWidth;
      return Stack(
        alignment: Alignment.center,
        children: [
          // 캐릭터 상반신(아래로 잘려 상반신만 보이도록 정렬)
          Positioned(
            top: 0,
            bottom: -90,
            left: w * 0.22,
            right: w * 0.22,
            child: const CharacterAvatar(),
          ),
          // 좌우 스킬 노드
          Positioned.fill(
            child: _skillRing(w),
          ),
          // 안내 칩
          Positioned(
            bottom: 6,
            child: _hintChip('캐릭터를 누르면 스킬트리'),
          ),
        ],
      );
    });
  }

  Widget _skillRing(double w) {
    // 좌3 / 우2 배치
    final left = [tree.skills[0], tree.skills[1], tree.skills[2]];
    final right = [tree.skills[3], tree.skills[4]];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                for (int i = 0; i < left.length; i++)
                  _skillChip(left[i], alignLeft: true),
              ],
            ),
          ),
          const Spacer(flex: 2),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                for (int i = 0; i < right.length; i++)
                  _skillChip(right[i], alignLeft: false),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _skillChip(Skill s, {required bool alignLeft}) {
    final row = [
      Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withValues(alpha: 0.12),
          border: Border.all(
              color: s.done ? AppTheme.gold : Colors.white24, width: 2),
        ),
        child: Icon(s.done ? Icons.check_rounded : s.icon,
            color: s.done ? AppTheme.gold : Colors.white, size: 22),
      ),
      const SizedBox(width: 8),
      Flexible(
        child: Text(s.name,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w700)),
      ),
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment:
            alignLeft ? MainAxisAlignment.start : MainAxisAlignment.end,
        children: alignLeft ? row : row.reversed.toList(),
      ),
    );
  }

  Widget _universeArea() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            AppTheme.violetDeep.withValues(alpha: 0.6),
            AppTheme.spaceBottom.withValues(alpha: 0.6),
          ],
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // 미니 솔라(회화 레벨)
          CustomPaint(
            size: Size.infinite,
            painter: _MiniSolarPainter(),
          ),
          const Positioned(
            top: 14,
            child: Text('회화 우주',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w700)),
          ),
          _hintChip('우주를 누르면 Level 1 여정'),
        ],
      ),
    );
  }

  Widget _hintChip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.30),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(text,
          style: TextStyle(
              color: Colors.white.withValues(alpha: 0.85), fontSize: 12)),
    );
  }
}

/// 하단 회화 우주 미니 일러스트 (정적).
class _MiniSolarPainter extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    final center = Offset(s.width / 2, s.height * 0.55);
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = Colors.white.withValues(alpha: 0.10);
    for (final r in [s.width * 0.18, s.width * 0.30, s.width * 0.42]) {
      c.drawCircle(center, r, ring);
    }
    // 항성
    c.drawCircle(
      center,
      18,
      Paint()
        ..shader = const RadialGradient(
                colors: [Colors.white, AppTheme.gold, Color(0xFFFF8A6B)])
            .createShader(Rect.fromCircle(center: center, radius: 18)),
    );
    // 행성 3개
    final palette = AppTheme.planetPalette;
    final angles = [0.6, 2.4, 4.3];
    final radii = [s.width * 0.18, s.width * 0.30, s.width * 0.42];
    for (int i = 0; i < 3; i++) {
      final p = Offset(center.dx + radii[i] * math.cos(angles[i]),
          center.dy + radii[i] * math.sin(angles[i]));
      c.drawCircle(p, 11, Paint()..color = palette[i]);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
