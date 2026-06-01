import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../models/skill_tree.dart';
import '../widgets/dream_sky.dart';
import '../widgets/character_avatar.dart';
import 'function_word_screen.dart';
import 'particle_screen.dart';

/// 캐릭터를 누르면 줌인되는 화면 — 게임형 스킬(탤런트) 트리.
/// 노드가 척추선으로 이어지고, 깬 스킬까지 골드로 차오른다.
class SkillTreeScreen extends StatelessWidget {
  final SkillTree tree;
  const SkillTreeScreen({super.key, this.tree = SkillTree.demo});

  static const _rewards = [
    '🪄 마법 지팡이',
    '🗡️ 단검',
    '⚔️ 검',
    '🤺 대검',
    '🔮 마법 스태프',
    '👑 왕관',
  ];

  @override
  Widget build(BuildContext context) {
    final tier = tree.weaponTier;
    return Scaffold(
      body: DreamSky(
        child: SafeArea(
          child: Column(
            children: [
              _bar(context, tier),
              SizedBox(height: 196, child: CharacterAvatar(tier: tier)),
              _statusCard(tier),
              const SizedBox(height: 6),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                  itemCount: tree.skills.length,
                  itemBuilder: (context, i) {
                    final s = tree.skills[i];
                    final prevDone = i == 0 || tree.skills[i - 1].done;
                    final unlocked = prevDone;
                    return _SkillNodeRow(
                      skill: s,
                      index: i,
                      reward: _rewards[i],
                      isFirst: i == 0,
                      isLast: i == tree.skills.length - 1,
                      unlocked: unlocked,
                      prevDone: prevDone,
                      onTap: () {
                        // 콘텐츠 있는 노드는 잠금과 무관하게 열어 미리보기.
                        // 어감종결사 → 종결사 화면.
                        if (s.kind == SkillKind.particles) {
                          Navigator.of(context).push(MaterialPageRoute<void>(
                              builder: (_) => const ParticleScreen()));
                          return;
                        }
                        // 문법(기초문법·기능어)은 아직 안 나눔 → 모두 기능어(문법) 화면.
                        if (s.kind == SkillKind.grammarBasic ||
                            s.kind == SkillKind.grammarFunc) {
                          Navigator.of(context).push(MaterialPageRoute<void>(
                              builder: (_) => const FunctionWordScreen()));
                          return;
                        }
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(s.done
                                ? '${s.name} — 완료! 보상 ${_rewards[i]}'
                                : unlocked
                                    ? '${s.name} — 학습 준비 중'
                                    : '이전 스킬을 먼저 완료하세요'),
                            duration: const Duration(milliseconds: 1100),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bar(BuildContext context, int tier) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 16, 0),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.close_rounded, color: AppTheme.spaceTop),
          ),
          const Spacer(),
          const Text('나의 캐릭터',
              style: TextStyle(
                  color: AppTheme.spaceTop,
                  fontSize: 18,
                  fontWeight: FontWeight.w800)),
          const Spacer(),
          const SizedBox(width: 48),
        ],
      ),
    );
  }

  Widget _statusCard(int tier) {
    const titles = ['견습생', '수련생', '주문술사', '검사', '기사', '대마법사', '전설'];
    final t = tier.clamp(0, titles.length - 1);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.black.withValues(alpha: 0.06)),
      ),
      child: Row(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(titles[t],
                  style: const TextStyle(
                      color: AppTheme.spaceTop,
                      fontSize: 18,
                      fontWeight: FontWeight.w800)),
              Text('장비 단계 $tier / 5',
                  style: const TextStyle(color: Colors.black54, fontSize: 13)),
            ],
          ),
          const Spacer(),
          for (int i = 0; i < 5; i++)
            Padding(
              padding: const EdgeInsets.only(left: 4),
              child: Icon(
                i < tier ? Icons.star_rounded : Icons.star_border_rounded,
                color: i < tier ? AppTheme.gold : Colors.black26,
                size: 22,
              ),
            ),
        ],
      ),
    );
  }
}

class _SkillNodeRow extends StatelessWidget {
  final Skill skill;
  final int index;
  final String reward;
  final bool isFirst, isLast, unlocked, prevDone;
  final VoidCallback onTap;
  const _SkillNodeRow({
    required this.skill,
    required this.index,
    required this.reward,
    required this.isFirst,
    required this.isLast,
    required this.unlocked,
    required this.prevDone,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = AppTheme.planetPalette[index % AppTheme.planetPalette.length];
    final current = unlocked && !skill.done;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        height: 100,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 좌측: 척추선 + 노드
            SizedBox(
              width: 58,
              child: CustomPaint(
                painter: _SpinePainter(
                  topGold: !isFirst && prevDone,
                  bottomGold: skill.done,
                  drawTop: !isFirst,
                  drawBottom: !isLast,
                ),
                child: Center(
                  child: _node(color, current),
                ),
              ),
            ),
            // 우측: 정보 카드
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Opacity(
                  opacity: unlocked ? 1 : 0.55,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.6),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color: skill.done
                              ? AppTheme.gold.withValues(alpha: 0.7)
                              : current
                                  ? color.withValues(alpha: 0.6)
                                  : Colors.black.withValues(alpha: 0.06),
                          width: skill.done || current ? 1.6 : 1),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(skill.name,
                                style: const TextStyle(
                                    color: AppTheme.spaceTop,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800)),
                            const SizedBox(width: 8),
                            if (skill.done)
                              _tag('완료', AppTheme.gold)
                            else if (current)
                              _tag('도전', color)
                            else
                              _tag('잠김', Colors.black38),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text('보상 $reward',
                            style: const TextStyle(
                                color: Colors.black54, fontSize: 12)),
                        const SizedBox(height: 7),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: skill.progress,
                            minHeight: 6,
                            backgroundColor:
                                Colors.black.withValues(alpha: 0.08),
                            valueColor: AlwaysStoppedAnimation(
                                skill.done ? AppTheme.gold : color),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _node(Color color, bool current) {
    final Widget inner;
    final Gradient grad;
    if (skill.done) {
      grad = const LinearGradient(
          colors: [AppTheme.gold, Color(0xFFF0A93C)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight);
      inner = const Icon(Icons.check_rounded, color: Colors.white, size: 24);
    } else if (current) {
      grad = LinearGradient(
          colors: [Color.lerp(color, Colors.white, 0.3)!, color],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight);
      inner = Icon(skill.icon, color: Colors.white, size: 22);
    } else {
      grad = const LinearGradient(colors: [Color(0xFFC2C8D4), Color(0xFF9AA2B2)]);
      inner = const Icon(Icons.lock_rounded, color: Colors.white, size: 18);
    }
    return Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: grad,
        border: Border.all(color: Colors.white.withValues(alpha: 0.85), width: 2),
        boxShadow: [
          if (skill.done || current)
            BoxShadow(
                color: (skill.done ? AppTheme.gold : color)
                    .withValues(alpha: 0.5),
                blurRadius: 14)
        ],
      ),
      child: Center(child: inner),
    );
  }

  Widget _tag(String text, Color c) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(text,
          style: TextStyle(
              color: c == AppTheme.gold ? const Color(0xFF9A6A12) : c,
              fontSize: 11,
              fontWeight: FontWeight.w800)),
    );
  }
}

class _SpinePainter extends CustomPainter {
  final bool topGold, bottomGold, drawTop, drawBottom;
  _SpinePainter({
    required this.topGold,
    required this.bottomGold,
    required this.drawTop,
    required this.drawBottom,
  });

  @override
  void paint(Canvas c, Size s) {
    final cx = s.width / 2;
    final cy = s.height / 2;
    Paint line(bool gold) => Paint()
      ..color = gold ? AppTheme.gold : Colors.black.withValues(alpha: 0.14)
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    if (drawTop) {
      c.drawLine(Offset(cx, 0), Offset(cx, cy - 22), line(topGold));
    }
    if (drawBottom) {
      c.drawLine(Offset(cx, cy + 22), Offset(cx, s.height), line(bottomGold));
    }
  }

  @override
  bool shouldRepaint(covariant _SpinePainter old) =>
      old.topGold != topGold || old.bottomGold != bottomGold;
}
