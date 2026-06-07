/// R2 챗 대화 한 줄. sp = 화자(A=anh 남, B=em 여).
class DialogueLine {
  final String sp;
  final String vi;
  final String ko;
  const DialogueLine({required this.sp, required this.vi, required this.ko});

  bool get isA => sp == 'A';

  factory DialogueLine.fromJson(Map<String, dynamic> j) => DialogueLine(
        sp: (j['sp'] as String? ?? 'A').toUpperCase(),
        vi: j['vi'] as String? ?? '',
        ko: j['ko'] as String? ?? '',
      );
}

/// R2 챗 대화(데이팅앱/언어교류앱 첫 접촉, 8줄, 마지막 반전).
class Dialogue {
  final int id;
  final String topic;
  final String title;
  final String twist; // 반전 요점(스포일러 — 끝나면 노출)
  final List<DialogueLine> lines;

  const Dialogue({
    required this.id,
    required this.topic,
    required this.title,
    required this.twist,
    required this.lines,
  });

  factory Dialogue.fromJson(Map<String, dynamic> j) => Dialogue(
        id: (j['id'] as num?)?.toInt() ?? 0,
        topic: j['topic'] as String? ?? '',
        title: j['title'] as String? ?? '',
        twist: j['twist'] as String? ?? '',
        lines: ((j['lines'] as List<dynamic>?) ?? const [])
            .map((e) => DialogueLine.fromJson(e as Map<String, dynamic>))
            .toList(growable: false),
      );
}
