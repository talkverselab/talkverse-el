import '../../core/app_prefs.dart';

/// 문장 내용어 하나 — 표면형(문장 속 철자)·기본형(소문자, 단어장 조회 키)·한글 독음. `tools/add_lemmas_vi.py` 가 채운다(2026-11-04).
class Lemma {
  final String surface, base, read;
  const Lemma(this.surface, this.base, this.read);
}

/// 다이얼로그 한 줄. sp = 화자(A=anh 남, B=em 여).
/// read = 한글 독음(R1 기초회화). R2는 빈 문자열.
/// 화면·음성에는 [viText]·[koText]·[readText](`{name}` → 학습자 이름)를 쓴다.
class DialogueLine {
  final String sp;
  final String vi;
  final String ko;
  final String read;
  final List<Lemma> lemmas;
  const DialogueLine({
    required this.sp,
    required this.vi,
    required this.ko,
    this.read = '',
    this.lemmas = const [],
  });

  bool get isA => sp == 'A';
  bool get hasName => vi.contains('{name}') || ko.contains('{name}');
  String get viText => AppPrefs.fill(vi);
  String get koText => AppPrefs.fill(ko, hangul: true);
  String get readText => AppPrefs.fill(read, hangul: true);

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

  /// 새 회화(2026-11-03~, 공통 원칙 스키마)의 편 id 문자열(예 r1_cafe_s1). 옛 편은 null.
  final String? key;
  final String scene;

  /// 편 참조 문자열 — 지도·이어서 읽기·장면 컷 매니페스트가 쓰는 값.
  String get ref => key ?? '$id';

  const Dialogue({
    this.key,
    this.scene = '',
    required this.id,
    required this.topic,
    required this.title,
    required this.twist,
    required this.lines,
    this.targets = const [],
  });

  static const _placeLabel = {
    'cafe': '길가 카페', 'market': '시장', 'school': '학교', 'office': '회사',
    'park': '공원', 'home': '집', 'moto': '오토바이 정류장', 'rooftop': '밤거리 루프탑',
  };

  /// 새 스키마 편(turns[{num,speaker,tl,rd,ko,…}]). [n] = 목록 안 순번(정수 id 대용).
  factory Dialogue.fromEpisode(Map<String, dynamic> j, int n) {
    final turns = (j['turns'] as List<dynamic>? ?? const []).cast<Map<String, dynamic>>();
    final tw = turns.where((t) => t['twist'] == true).firstOrNull;
    return Dialogue(
      key: j['id'] as String,
      scene: j['scene'] as String? ?? '',
      id: n,
      topic: _placeLabel[j['place']] ?? (j['place'] as String? ?? ''),
      title: j['title'] as String? ?? '',
      twist: tw == null ? '' : (tw['ko'] as String? ?? ''),
      targets: ((j['expressions'] as List<dynamic>?) ?? const []).map((e) => e.toString()).toList(growable: false),
      lines: [
        for (final t in turns)
          DialogueLine(
            sp: (t['speaker'] as String? ?? 'A').toUpperCase(),
            vi: t['tl'] as String? ?? '',
            ko: t['ko'] as String? ?? '',
            read: t['rd'] as String? ?? '',
            lemmas: [for (final l in (t['lemmas'] as List? ?? const [])) if (l is List && l.length >= 2) Lemma('${l[0]}', '${l[1]}', l.length > 2 ? '${l[2]}' : '')],
          ),
      ],
    );
  }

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
