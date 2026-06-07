/// R1 회화 문장 (플래시카드).
class Sentence {
  final String vi; // 기본 표시(=peer: tôi/bạn)
  final String ko;
  final int freq; // 코퍼스 실사용 빈도
  final int len; // 음절 수(난이도)
  final int stage; // 1=기능어만 · 2=종결사포함
  final Map<String, String> variants; // 호칭 관계(rel) → 변형 vi. 없으면 빈 맵.

  const Sentence({
    required this.vi,
    required this.ko,
    required this.freq,
    required this.len,
    required this.stage,
    this.variants = const {},
  });

  /// 선택한 호칭 관계의 문장. 변형이 없으면 기본 vi.
  String viFor(String rel) => variants[rel] ?? vi;

  /// 이 문장이 호칭에 따라 바뀌는가(선택 칩 노출 여부 판단용).
  bool get hasVariants => variants.isNotEmpty;

  factory Sentence.fromJson(Map<String, dynamic> j) {
    final vs = <String, String>{};
    final raw = j['variants'];
    if (raw is List) {
      for (final e in raw) {
        if (e is Map && e['rel'] is String && e['vi'] is String) {
          vs[e['rel'] as String] = e['vi'] as String;
        }
      }
    }
    return Sentence(
      vi: j['vi'] as String? ?? '',
      ko: j['ko'] as String? ?? '',
      freq: (j['freq'] as num?)?.toInt() ?? 0,
      len: (j['len'] as num?)?.toInt() ?? 0,
      stage: (j['stage'] as num?)?.toInt() ?? 1,
      variants: vs,
    );
  }
}
