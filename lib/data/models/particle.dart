/// 어감종결사 예문 (베트남어 → 한국어).
class ParticleExample {
  final String vi;
  final String ko;
  const ParticleExample({required this.vi, required this.ko});

  factory ParticleExample.fromJson(Map<String, dynamic> j) => ParticleExample(
        vi: j['vi'] as String? ?? '',
        ko: j['ko'] as String? ?? '',
      );
}

/// 베트남어 어감종결사 한 개 (남부 기준).
class Particle {
  final String particle; // 종결사 (예: "nha")
  final String emoji; // 어감 이모지
  final String region; // 'common' | 'south'
  final String nuance; // 어감 (한국어)
  final String ko; // 한국어 기본 번역/말끝
  final List<ParticleExample> examples;

  const Particle({
    required this.particle,
    required this.emoji,
    required this.region,
    required this.nuance,
    required this.ko,
    required this.examples,
  });

  bool get isSouth => region == 'south';

  /// 방언 라벨.
  String get regionLabel => isSouth ? '남부' : '공통';

  factory Particle.fromJson(Map<String, dynamic> j) => Particle(
        particle: j['particle'] as String? ?? '',
        emoji: j['emoji'] as String? ?? '',
        region: j['region'] as String? ?? 'common',
        nuance: j['nuance'] as String? ?? '',
        ko: j['ko'] as String? ?? '',
        examples: (j['examples'] as List<dynamic>? ?? const [])
            .map((e) => ParticleExample.fromJson(e as Map<String, dynamic>))
            .toList(growable: false),
      );
}
