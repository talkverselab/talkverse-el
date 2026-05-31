import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../models/skill_tree.dart';
import '../widgets/starfield.dart';
import '../widgets/character_avatar.dart';
import 'skill_tree_screen.dart';
import 'solar_system_screen.dart';

/// 메인 화면 (코스믹 다크 톤 유지).
/// - 상단(작게): 캐릭터 상반신 + 좌우 스킬 노드. 탭 → SkillTreeScreen.
/// - 하단(크게): 회화 우주. 탭 → SolarSystemScreen(레벨 선택) → 레벨 탭 → 여정.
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
        starCount: 100, // 코스믹 다크 배경(원래 톤)
        child: SafeArea(
          child: Column(
            children: [
              _topBar(tier),
              // ── 상단: 캐릭터 (작게) ──
              Expanded(
                flex: 4,
                child: GestureDetector(
                  onTap: () =>
                      _zoomTo(SkillTreeScreen(tree: tree), Alignment.topCenter),
                  child: _characterArea(),
                ),
              ),
              // ── 하단: 회화 우주 (크게) ──
              Expanded(
                flex: 6,
                child: GestureDetector(
                  onTap: () => _zoomTo(
                      const SolarSystemScreen(), Alignment.bottomCenter),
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
                  fontSize: 20,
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
              const Icon(Icons.star_rounded, color: AppTheme.gold, size: 16),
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

  Widget _characterArea() {
    return LayoutBuilder(builder: (context, cons) {
      final w = cons.maxWidth;
      final h = cons.maxHeight;
      // 캐릭터를 작게: 중앙에 폭 제한, 아래로 잘려 상반신만
      final charW = math.min(w * 0.42, h * 0.95);
      return Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            top: 4,
            bottom: -h * 0.45, // 아래로 잘림 → 상반신만
            width: charW,
            child: const CharacterAvatar(),
          ),
          Positioned.fill(child: _skillRing()),
          Positioned(
            bottom: 2,
            child: _hintChip('캐릭터 탭 → 스킬트리'),
          ),
        ],
      );
    });
  }

  Widget _skillRing() {
    final left = [tree.skills[0], tree.skills[1], tree.skills[2]];
    final right = [tree.skills[3], tree.skills[4]];
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 22),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [for (final s in left) _skillChip(s, alignLeft: true)],
            ),
          ),
          const Spacer(flex: 2),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                for (final s in right) _skillChip(s, alignLeft: false)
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
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withValues(alpha: 0.12),
          border: Border.all(
              color: s.done ? AppTheme.gold : Colors.white24, width: 2),
        ),
        child: Icon(s.done ? Icons.check_rounded : s.icon,
            color: s.done ? AppTheme.gold : Colors.white, size: 18),
      ),
      const SizedBox(width: 6),
      Flexible(
        child: Text(s.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w700)),
      ),
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment:
            alignLeft ? MainAxisAlignment.start : MainAxisAlignment.end,
        children: alignLeft ? row : row.reversed.toList(),
      ),
    );
  }

  Widget _universeArea() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.white.withValues(alpha: 0.04),
            Colors.white.withValues(alpha: 0.01),
          ],
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(size: Size.infinite, painter: _MiniSolarPainter()),
          const Positioned(
            top: 14,
            child: Text('회화 우주',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w800)),
          ),
          Positioned(
            bottom: 14,
            child: _hintChip('우주 탭 → 레벨 선택'),
          ),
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

/// 하단 회화 우주 미니 일러스트 (큰 영역, 정적).
class _MiniSolarPainter extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    final center = Offset(s.width / 2, s.height * 0.52);
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = Colors.white.withValues(alpha: 0.10);
    final radii = [
      s.width * 0.16,
      s.width * 0.26,
      s.width * 0.36,
      s.width * 0.45
    ];
    for (final r in radii) {
      c.drawCircle(center, r, ring);
    }
    // 항성
    c.drawCircle(
      center,
      22,
      Paint()
        ..shader = const RadialGradient(
                colors: [Colors.white, AppTheme.gold, Color(0xFFFF8A6B)])
            .createShader(Rect.fromCircle(center: center, radius: 22)),
    );
    // 레벨 행성 5개
    final palette = AppTheme.planetPalette;
    final angles = [0.5, 1.9, 3.0, 4.2, 5.4];
    for (int i = 0; i < 5; i++) {
      final p = Offset(center.dx + radii[i.clamp(0, 3)] * math.cos(angles[i]),
          center.dy + radii[i.clamp(0, 3)] * math.sin(angles[i]));
      c.drawCircle(p, 13, Paint()..color = palette[i]);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
