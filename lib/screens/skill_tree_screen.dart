import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../models/skill_tree.dart';
import '../widgets/starfield.dart';
import '../widgets/character_avatar.dart';

/// 캐릭터를 누르면 줌인되어 들어오는 화면.
/// 캐릭터 status + 스킬트리(알파벳·성조·문법1~3)를 보여준다.
class SkillTreeScreen extends StatelessWidget {
  final SkillTree tree;
  const SkillTreeScreen({super.key, this.tree = SkillTree.demo});

  @override
  Widget build(BuildContext context) {
    final tier = tree.weaponTier;
    return Scaffold(
      body: Starfield(
        starCount: 90,
        gradient: AppTheme.purpleGradient,
        child: SafeArea(
          child: Column(
            children: [
              _bar(context, tier),
              // 캐릭터 (full body, 장비 tier 반영)
              SizedBox(
                height: 230,
                child: CharacterAvatar(tier: tier),
              ),
              _statusCard(tier),
              const SizedBox(height: 8),
              Expanded(child: _skillList(context)),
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
            icon: const Icon(Icons.close_rounded, color: Colors.white),
          ),
          const Spacer(),
          const Text('나의 캐릭터',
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

  Widget _statusCard(int tier) {
    const titles = ['견습생', '수련생', '주문술사', '검사', '기사', '대마법사'];
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
      ),
      child: Row(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(titles[tier],
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w800)),
              Text('장비 단계 $tier / 5',
                  style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.7),
                      fontSize: 13)),
            ],
          ),
          const Spacer(),
          for (int i = 0; i < 5; i++)
            Padding(
              padding: const EdgeInsets.only(left: 4),
              child: Icon(
                i < tier ? Icons.star_rounded : Icons.star_border_rounded,
                color: i < tier ? AppTheme.gold : Colors.white38,
                size: 22,
              ),
            ),
        ],
      ),
    );
  }

  Widget _skillList(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      itemCount: tree.skills.length,
      separatorBuilder: (context, i) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        final s = tree.skills[i];
        final unlocked = i == 0 || tree.skills[i - 1].done;
        return _SkillRow(skill: s, unlocked: unlocked, index: i);
      },
    );
  }
}

class _SkillRow extends StatelessWidget {
  final Skill skill;
  final bool unlocked;
  final int index;
  const _SkillRow(
      {required this.skill, required this.unlocked, required this.index});

  static const _rewards = [
    '🪄 마법 지팡이',
    '🛡️ 어깨 갑옷',
    '⚔️ 검',
    '🦺 가슴 갑옷',
    '👑 왕관 + 오라',
  ];

  @override
  Widget build(BuildContext context) {
    final c = AppTheme.planetPalette[index % AppTheme.planetPalette.length];
    return Opacity(
      opacity: unlocked ? 1 : 0.5,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
              color: skill.done
                  ? AppTheme.gold.withValues(alpha: 0.6)
                  : Colors.white.withValues(alpha: 0.12)),
        ),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: c.withValues(alpha: 0.25),
                shape: BoxShape.circle,
              ),
              child: Icon(
                  skill.done
                      ? Icons.check_rounded
                      : (unlocked ? skill.icon : Icons.lock_rounded),
                  color: skill.done ? AppTheme.gold : Colors.white,
                  size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(skill.name,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700)),
                  Text('${skill.desc}  ·  보상 ${_rewards[index]}',
                      style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.65),
                          fontSize: 12)),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: skill.progress,
                      minHeight: 6,
                      backgroundColor: Colors.white.withValues(alpha: 0.12),
                      valueColor: AlwaysStoppedAnimation(
                          skill.done ? AppTheme.gold : c),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
