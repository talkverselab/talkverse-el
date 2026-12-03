/// 베트남어 알파벳 한 글자.
class AlphabetLetter {
  final String upper;
  final String lower;
  final String name; // 베트남어 글자 이름 (예: "bê")
  final String ko; // 한국어 근사 발음
  final String type; // 'vowel' | 'consonant'
  final String example; // 예시 단어
  final String exampleKo; // 예시 단어 뜻
  final String audio; // mp3 경로 (vbee 합성 후)

  const AlphabetLetter({
    required this.upper,
    required this.lower,
    required this.name,
    required this.ko,
    required this.type,
    required this.example,
    required this.exampleKo,
    required this.audio,
  });

  bool get isVowel => type == 'vowel';

  factory AlphabetLetter.fromJson(Map<String, dynamic> j) => AlphabetLetter(
        upper: j['upper'] as String? ?? '',
        lower: j['lower'] as String? ?? '',
        name: j['name'] as String? ?? '',
        ko: j['ko'] as String? ?? '',
        type: j['type'] as String? ?? 'consonant',
        example: j['example'] as String? ?? '',
        exampleKo: j['exampleKo'] as String? ?? '',
        audio: j['audio'] as String? ?? '',
      );
}

/// 베트남어 6성조.
class ToneMark {
  final String name; // ngang, huyền, ...
  final String mark; // 결합용 성조 부호
  final String sample; // 예: "mà"
  final String ko; // 한국어 근사
  final String desc; // 설명
  final String descShort; // 짧은 라벨
  final String audio;

  const ToneMark({
    required this.name,
    required this.mark,
    required this.sample,
    required this.ko,
    required this.desc,
    required this.descShort,
    required this.audio,
  });

  factory ToneMark.fromJson(Map<String, dynamic> j) => ToneMark(
        name: j['name'] as String? ?? '',
        mark: j['mark'] as String? ?? '',
        sample: j['sample'] as String? ?? '',
        ko: j['ko'] as String? ?? '',
        desc: j['desc'] as String? ?? '',
        descShort: j['descShort'] as String? ?? '',
        audio: j['audio'] as String? ?? '',
      );
}

/// 알파벳 데이터 묶음 (글자 + 성조).
class AlphabetData {
  final List<AlphabetLetter> letters;
  final List<ToneMark> tones;

  const AlphabetData({required this.letters, required this.tones});

  List<AlphabetLetter> get vowels =>
      letters.where((l) => l.isVowel).toList(growable: false);
  List<AlphabetLetter> get consonants =>
      letters.where((l) => !l.isVowel).toList(growable: false);
}

/// 알파벳·발음 메뉴 한 칸(`el_sounds.json`) — 모음·자음·겹자음·끝소리·성조.
/// ipaS·ipaN = 남부·북부 대표 발음, dialect = 남북 차이 한 줄(같으면 빈 값), place = 조음 위치.
/// 예시 낱말 하나 — f = 소리 파일 이름(audio/alpha/<south|north>/<f>.mp3), lv = 절벽 구간.
class SoundWord {
  final String w, ko, rd, lv, f;
  const SoundWord(this.w, this.ko, this.rd, this.lv, this.f);
  factory SoundWord.fromJson(Map<String, dynamic> j) =>
      SoundWord(j['w'] as String? ?? '', j['ko'] as String? ?? '', j['rd'] as String? ?? '', j['lv'] as String? ?? '', j['f'] as String? ?? '');
  String audio(bool south) => 'audio/alpha/${south ? 'south' : 'north'}/$f.mp3';
}

class SoundUnit {
  final String key, group, glyph, name, example, exampleKo, ipaS, ipaN, place, koSim, koDiff, dialect, why, placeN;
  final List<SoundWord> examples; // 그 글자가 든 낱말(L0·L1 우선)
  final Map<String, List<SoundWord>> tones; // 성조(ngang·huyen·sac·hoi·nga·nang)마다 낱말 몇 개
  final int step; // 가르치는 차례: 1 모양이 다른 글자 · 2 소리가 다른 글자 · 3 비슷한 글자 · 4 끝소리 · 5 성조
  const SoundUnit({this.why = '', this.step = 3, this.placeN = '', this.examples = const [], this.tones = const {}, required this.key, required this.group, required this.glyph, required this.name, required this.example, required this.exampleKo,
      required this.ipaS, required this.ipaN, required this.place, required this.koSim, required this.koDiff, required this.dialect});

  factory SoundUnit.fromJson(Map<String, dynamic> j) {
    String s(String k) => j[k] as String? ?? '';
    return SoundUnit(key: s('key'), group: s('group'), glyph: s('glyph'), name: s('name'), example: s('example'), exampleKo: s('exampleKo'),
        ipaS: s('ipaS'), ipaN: s('ipaN'), place: s('place'), koSim: s('koSim'), koDiff: s('koDiff'), dialect: s('dialect'),
        why: s('why'), placeN: s('placeN'),
        examples: [for (final e in (j['examples'] as List? ?? const [])) SoundWord.fromJson(e as Map<String, dynamic>)],
        tones: {for (final e in ((j['tones'] as Map?) ?? const {}).entries) e.key as String: [for (final w in (e.value as List)) SoundWord.fromJson(w as Map<String, dynamic>)]},
        step: (j['step'] as num?)?.toInt() ?? 3);
  }

  bool get differs => ipaS != ipaN;
  String ipa(bool south) => south ? ipaS : ipaN;
  /// 조음 위치 — 남부·북부에서 자리가 다른 글자가 있다(d·gi·r·s·tr·v·qu, 끝소리 -n·-nh·-t·-ch).
  String placeOf(bool south) => south || placeN.isEmpty ? place : placeN;
  String audio(bool south) => 'audio/alpha/${south ? 'south' : 'north'}/$key.mp3';
}
