/// 다이얼로그 한 줄. sp = 화자(A=anh 남, B=em 여).
/// read = 한글 독음(R1 기초회화). R2는 빈 문자열.
class DialogueLine {
  final String sp;
  final String vi;
  final String ko;
  final String read;
  const DialogueLine({
    required this.sp,
    required this.vi,
    required this.ko,
    this.read = '',
  });

  bool get isA => sp == 'A';

  factory DialogueLine.fromJson(Map<String, dynamic> j) => DialogueLine(
        sp: (j['sp'] as String? ?? 'A').toUpperCase(),
        vi: j['vi'] as String? ?? '',
        ko: j['ko'] as String? ?? '',
        read: j['read'] as String? ?? '',
      );
}

/// 8줄 다이얼로그.
/// - R2(챗): 마지막 [twist] 반전 노출.
/// - R1(기초회화): [twist] 없이 [targets](이 장면 핵심 기능어·종결사) 노출.
class Dialogue {
  final int id;
  final String topic;
  final String title;
  final String twist; // 반전 요점(R2 스포일러 — 끝나면 노출). R1은 빈 문자열.
  final List<String> targets; // R1 핵심표현(기능어·종결사). R2는 빈 리스트.
  final List<DialogueLine> lines;

  const Dialogue({
    required this.id,
    required this.topic,
    required this.title,
    required this.twist,
    required this.lines,
    this.targets = const [],
  });

  factory Dialogue.fromJson(Map<String, dynamic> j) => Dialogue(
        id: (j['id'] as num?)?.toInt() ?? 0,
        topic: j['topic'] as String? ?? '',
        title: j['title'] as String? ?? '',
        twist: j['twist'] as String? ?? '',
        targets: ((j['targets'] as List<dynamic>?) ?? const [])
            .map((e) => e.toString())
            .toList(growable: false),
        lines: ((j['lines'] as List<dynamic>?) ?? const [])
            .map((e) => DialogueLine.fromJson(e as Map<String, dynamic>))
            .toList(growable: false),
      );
}
