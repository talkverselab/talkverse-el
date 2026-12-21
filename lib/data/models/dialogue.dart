import '../../core/app_prefs.dart';
import '../../services/dialogue_audio.dart';
import '../../services/content_sync.dart' show AudioLine;

/// 문장 내용어 하나 — 표면형(문장 속 철자)·기본형(소문자, 단어장 조회 키)·한글 독음. `tools/add_lemmas_vi.py` 가 채운다(2026-11-04).
class Lemma {
  final String surface, base, read;
  const Lemma(this.surface, this.base, this.read);
}

/// 다이얼로그 한 줄. sp = 화자(A = 학습자, B = 상대).
/// read = 한글 독음(R1 기초회화). R2는 빈 문자열.
/// 화면·음성에는 [viText]·[koText]·[readText](`{name}` → 학습자 이름)를 쓴다.
/// 학습자가 여자면 여자판 줄(viF·koF·readF·lemmasF — `tools/make_female_vi.py`, 호칭 anh→chị·연애편 B 남자)을 먼저 쓴다(2026-11-04 사용자 결정).
class DialogueLine {
  final String sp;
  final String vi;
  final String ko;
  final String read;
  final List<Lemma> lemmasM;
  final String? viF, koF, readF;
  final List<Lemma>? lemmasF;

  /// 문장 끝 어조사에 맞춘 이모지(`tools/add_emoji_vi.py`). 화면에만 쓴다 — 음성·단어 조회에는 [viText].
  final String? emojiM, emojiF;

  /// B 음성 성별(남자판·여자판). A 는 학습자 성별을 따른다.
  final bool bMale, bMaleF;

  /// 음성 조회용 편 id·턴 번호(새 회화만). 음성이 있는 줄은 그 음성의 본문을 보여 준다 — 듣는 말과 글이 같아야 한다.
  final String? ep;
  final int num;
  const DialogueLine({
    this.ep,
    this.num = 0,
    required this.sp,
    required this.vi,
    required this.ko,
    this.read = '',
    List<Lemma> lemmas = const [],
    this.viF,
    this.koF,
    this.readF,
    this.lemmasF,
    this.emojiM,
    this.emojiF,
    this.bMale = false,
    bool? bMaleF,
  })  : lemmasM = lemmas,
        bMaleF = bMaleF ?? bMale;

  static bool get _f => AppPrefs.isFemale;
  bool get isA => sp == 'A';
  /// 지금 대사와 맞는 녹음 한 줄 — 녹음이 없거나 대사가 바뀌어 옛 녹음과 다르면 null(기기 TTS·지금 대사로 넘어감).
  AudioLine? get audio {
    final a = DialogueAudio.line(ep, num);
    return a != null && DialogueAudio.sameText(a.text, _f ? (viF ?? vi) : vi) ? a : null;
  }

  bool get hasName => audio == null && (vi.contains('{name}') || ko.contains('{name}'));
  String get viText => audio?.text ?? AppPrefs.fill(_f ? (viF ?? vi) : vi);
  String get viShow {
    final e = _f ? (emojiF ?? emojiM) : emojiM;
    return e == null || e.isEmpty ? viText : '$viText $e';
  }

  String get koText => audio?.ko ?? AppPrefs.fill(_f ? (koF ?? ko) : ko, hangul: true);
  String get readText => audio?.rd ?? AppPrefs.fill(_f ? (readF ?? read) : read, hangul: true);
  List<Lemma> get lemmas => _f ? (lemmasF ?? lemmasM) : lemmasM;

  /// 이 줄을 남자 목소리로 읽을지.
  bool get maleVoice => isA ? !_f : (_f ? bMaleF : bMale);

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
  final String sceneM;
  final String? sceneF;
  String get scene => AppPrefs.isFemale ? (sceneF ?? sceneM) : sceneM;

  /// 주제 묶음(새 회화: 편 파일 폴더 이름 friends·life·love·travel·work·culture·study). 옛 묶음은 빈 문자열.
  final String domain;

  /// 절벽구간 단계(L1~L4, 편 파일의 `cliff`). 옛 묶음은 빈 문자열.
  final String cliff;

  /// 묶음 이름(편 파일의 `series`, 서버 원고). 값이 있는 편(「토크버스 필수 회화」)은 L1 주제 목록 맨 위 줄로 모이고 「★ 필수」 뱃지가 붙는다 — 편 id 는 코드에 두지 않는다(2026-12-14, vi b8ba227d).
  final String series;
  bool get essential => series.isNotEmpty;

  /// 이용권 없이 열리는 편(편 파일의 `free`). L1 의 절반과 L2·L3·L4(여행) 다섯 편씩 — 서버 원고로 바꿀 수 있다.
  final bool free;

  /// 편 참조 문자열 — 지도·이어서 읽기·장면 컷 매니페스트가 쓰는 값.
  String get ref => key ?? '$id';

  const Dialogue({
    this.key,
    String scene = '',
    this.sceneF,
    required this.id,
    required this.topic,
    required this.title,
    required this.twist,
    required this.lines,
    this.targets = const [],
    this.domain = '',
    this.cliff = '',
    this.series = '',
    this.free = false,
  }) : sceneM = scene;

  static List<Lemma>? _lemmas(dynamic v) =>
      v is List ? [for (final l in v) if (l is List && l.length >= 2) Lemma('${l[0]}', '${l[1]}', l.length > 2 ? '${l[2]}' : '')] : null;

  static const _placeLabel = {
    'cafe': '길가 카페', 'market': '시장', 'school': '학교', 'office': '회사',
    'park': '공원', 'home': '집', 'moto': '여행', 'rooftop': '밤거리 루프탑',
  };

  /// 새 스키마 편(turns[{num,speaker,tl,rd,ko,…}]). [n] = 목록 안 순번(정수 id 대용).
  factory Dialogue.fromEpisode(Map<String, dynamic> j, int n, {String domain = ''}) {
    final turns = (j['turns'] as List<dynamic>? ?? const []).cast<Map<String, dynamic>>();
    final tw = turns.where((t) => t['twist'] == true).firstOrNull;
    return Dialogue(
      domain: domain,
      cliff: j['cliff'] as String? ?? '',
      series: j['series'] as String? ?? '',
      free: j['free'] == true,
      key: j['id'] as String,
      scene: j['scene'] as String? ?? '',
      sceneF: j['scene_f'] as String?,
      id: n,
      topic: _placeLabel[j['place']] ?? (j['place'] as String? ?? ''),
      title: j['title'] as String? ?? '',
      twist: tw == null ? '' : (tw['ko'] as String? ?? ''),
      targets: ((j['expressions'] as List<dynamic>?) ?? const []).map((e) => e.toString()).toList(growable: false),
      lines: [
        for (final t in turns)
          DialogueLine(
            ep: j['id'] as String,
            num: (t['num'] as num?)?.toInt() ?? 0,
            sp: (t['speaker'] as String? ?? 'A').toUpperCase(),
            vi: t['tl'] as String? ?? '',
            ko: t['ko'] as String? ?? '',
            read: t['rd'] as String? ?? '',
            lemmas: _lemmas(t['lemmas']) ?? const [],
            viF: t['tl_f'] as String?,
            koF: t['ko_f'] as String?,
            readF: t['rd_f'] as String?,
            lemmasF: _lemmas(t['lemmas_f']),
            emojiM: t['emoji'] as String?,
            emojiF: t['emoji_f'] as String?,
            bMale: j['b_gender'] == 'male',
            bMaleF: j['b_gender_f'] == null ? null : j['b_gender_f'] == 'male',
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
