import 'package:flutter/material.dart';

/// 베트남어 스킬트리 노드 종류 (학습 순서대로).
/// 알파벳 → 호칭 → 기초문법 → 어감종결사 → 기능어 → 성조연습.
enum SkillKind { alphabet, address, grammarBasic, particles, grammarFunc, tone }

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

  /// 데모 상태: 알파벳 완료, 호칭 진행 중, 이후 잠김.
  static const demo = SkillTree([
    Skill(
        kind: SkillKind.alphabet,
        name: '알파벳',
        desc: 'Quốc ngữ 29자',
        icon: Icons.abc_rounded,
        progress: 1.0),
    Skill(
        kind: SkillKind.address,
        name: '호칭',
        desc: 'xưng hô — anh·em·con 관계 호칭',
        icon: Icons.groups_rounded,
        progress: 0.45),
    Skill(
        kind: SkillKind.grammarBasic,
        name: '문법 1',
        desc: '기초 문법 — 어순·기본 문형',
        icon: Icons.short_text_rounded,
        progress: 0),
    Skill(
        kind: SkillKind.particles,
        name: '문법 2',
        desc: '어감 종결사 — 말끝 뉘앙스 nha·hả·à',
        icon: Icons.emoji_emotions_rounded,
        progress: 0),
    Skill(
        kind: SkillKind.grammarFunc,
        name: '문법 3',
        desc: '기능어 — 부정·의문·시제·전치사 등',
        icon: Icons.extension_rounded,
        progress: 0),
    Skill(
        kind: SkillKind.tone,
        name: '성조 연습',
        desc: '6성조 듣기·발음',
        icon: Icons.graphic_eq_rounded,
        progress: 0),
  ]);
}
