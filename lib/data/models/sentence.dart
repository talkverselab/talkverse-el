/// R1 회화 문장 (플래시카드).
class Sentence {
  final String vi;
  final String ko;
  final int freq; // 코퍼스 실사용 빈도
  final int len; // 음절 수(난이도)
  final int stage; // 1=기능어만 · 2=종결사포함

  const Sentence({
    required this.vi,
    required this.ko,
    required this.freq,
    required this.len,
    required this.stage,
  });

  factory Sentence.fromJson(Map<String, dynamic> j) => Sentence(
        vi: j['vi'] as String? ?? '',
        ko: j['ko'] as String? ?? '',
        freq: (j['freq'] as num?)?.toInt() ?? 0,
        len: (j['len'] as num?)?.toInt() ?? 0,
        stage: (j['stage'] as num?)?.toInt() ?? 1,
      );
}
