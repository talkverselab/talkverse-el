import 'package:flutter/material.dart';

/// 베트남어 스킬트리 노드 종류.
enum SkillKind { alphabet, tone, grammar1, grammar2, grammar3 }

class Skill {
  final SkillKind kind;
  final String name;
  final String desc;
  final IconData icon;
  final double progress; // 0.0 ~ 1.0
  const Skill({
    required this.kind,
    required this.name,
    required this.desc,
    required this.icon,
    this.progress = 0,
  });

  bool get done => progress >= 1.0;
}

/// 스킬트리 전체 상태. weaponTier = 완료한 스킬 수(0~5) → 캐릭터 장비 단계.
class SkillTree {
  final List<Skill> skills;
  const SkillTree(this.skills);

  int get weaponTier => skills.where((s) => s.done).length;

  /// 데모 상태: 알파벳 완료, 성조 진행 중.
  static const demo = SkillTree([
    Skill(
        kind: SkillKind.alphabet,
        name: '알파벳',
        desc: 'Quốc ngữ 29자',
        icon: Icons.abc_rounded,
        progress: 1.0),
    Skill(
        kind: SkillKind.tone,
        name: '성조 연습',
        desc: '6성조 듣기·발음',
        icon: Icons.graphic_eq_rounded,
        progress: 0.5),
    Skill(
        kind: SkillKind.grammar1,
        name: '문법 1',
        desc: '기본 어순·호칭',
        icon: Icons.looks_one_rounded,
        progress: 0),
    Skill(
        kind: SkillKind.grammar2,
        name: '문법 2',
        desc: '종결사·의문',
        icon: Icons.looks_two_rounded,
        progress: 0),
    Skill(
        kind: SkillKind.grammar3,
        name: '문법 3',
        desc: '시제·복문',
        icon: Icons.looks_3_rounded,
        progress: 0),
  ]);
}
