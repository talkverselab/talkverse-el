import 'achievements.dart';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:talkverse_pitch/talkverse_pitch.dart';

import '../core/app_prefs.dart';
import '../core/embed_env.dart';
import 'tone_recorder.dart';

/// 성조연습(중국어앱 기준 구현을 베트남어 6성에 맞게, 2026-11-25 — ~/talkverse/TONE_DRILL_PORT.md).
/// 성조 번호: 1 ngang · 2 huyền · 3 sắc · 4 hỏi · 5 ngã · 6 nặng. 자료 tools/build_tone_drill_vi.py → assets/data/tone_drill.json.
const kToneNames = ['', 'ngang', 'huyền', 'sắc', 'hỏi', 'ngã', 'nặng'];
const kToneHints = ['', '평평하게', '낮게 내려요', '위로 올려요', '내렸다 살짝 올려요', '끊었다 높이 올려요', '짧게 눌러 끊어요'];

/// 목표 곡선의 꺾이는 점(평소 음높이 기준 반음) — 그림과 참고 점수에 같이 쓰는 대표 모양.
/// 남부는 hỏi·ngã 를 같은 소리(낮게 내렸다 올림)로 내고, nặng 이 북부보다 길고 끝이 살짝 올라온다.
List<double> toneKnots(int tone, {required bool south}) => switch (tone) {
      1 => const [2.0, 2.0],
      2 => const [-1.0, -3.5],
      3 => const [0.0, 0.5, 4.5],
      4 => south ? const [-1.0, -4.5, -4.0, 1.0] : const [-1.0, -4.5, -5.0, -2.5],
      5 => south ? const [-1.0, -4.5, -4.0, 1.0] : const [1.0, -1.0, 2.0, 5.0],
      _ => south ? const [-2.0, -5.0, -4.5, -2.5] : const [-1.0, -4.0, -6.0],
    };

/// [toneKnots] 를 [n] 점으로 편 곡선.
List<double> idealTone(int tone, {required bool south, int n = 20}) {
  final k = toneKnots(tone, south: south);
  return [
    for (var i = 0; i < n; i++)
      () {
        final p = i / (n - 1) * (k.length - 1), j = p.floor().clamp(0, k.length - 2);
        return k[j] + (k[j + 1] - k[j]) * (p - j);
      }(),
  ];
}

/// 실제로 내는 성조 이름 — 남부의 ngã 는 hỏi 처럼 낸다는 것을 그대로 적는다.
String surfaceLabel(int tone, {required bool south}) => tone == 5 && south ? 'ngã → hỏi처럼' : kToneNames[tone];

/// 낱말 아래 한 줄 안내 — 방언에 따라 다르게 나는 성조가 있을 때만.
String? dialectNote(List<int> tones, {required bool south}) {
  final out = <String>[];
  if (south && (tones.contains(4) || tones.contains(5))) out.add('남부에서는 hỏi 와 ngã 를 같은 소리로 내요(낮게 내렸다 올림)');
  if (!south && tones.contains(5)) out.add('ngã: 가운데서 목이 잠깐 끊겼다가 높이 올라가요 — 곡선이 끊겨 보일 수 있어요');
  if (tones.contains(6)) out.add(south ? 'nặng: 낮게 눌러요' : 'nặng: 짧게 눌러 끊어요 — 곡선이 짧게 보여요');
  return out.isEmpty ? null : out.join('\n');
}

class DrillWord {
  DrillWord(this.vi, this.rd, this.ko, this.tones);
  final String vi, rd, ko;
  final List<int> tones;
  List<String> get syllables => vi.split(' ');
  String get cell => tones.join('-');
  factory DrillWord.fromJson(Map<String, dynamic> j) => DrillWord(j['vi'] as String, j['rd'] as String, j['ko'] as String, [for (final t in j['t'] as List) t as int]);
}

class DrillSentence {
  DrillSentence(this.ep, this.turn, this.vi, this.rd, this.ko, this.ref);
  final String ep, vi, rd, ko;
  final int turn;

  /// 기준 음성 곡선(가운뎃값 기준 반음 50점).
  final Contour ref;
  static DrillSentence? fromJson(Map<String, dynamic>? j) => j == null
      ? null
      : DrillSentence(j['ep'] as String, j['turn'] as int, j['vi'] as String, j['rd'] as String? ?? '', j['ko'] as String? ?? '',
          Contour([for (final v in (j['ref'] as Map)['st'] as List) (v as num).toDouble()], ((j['ref'] as Map)['dur'] as num).toDouble()));
}

/// 묶음 = 낱말 4개(처음 2개 → 3개 → 4개) + 문장(방언별 — 북부는 없는 묶음이 있다).
class DrillRound {
  DrillRound(this.words, this.south, this.north);
  final List<DrillWord> words;
  final DrillSentence? south, north;
  DrillSentence? get sentence => AppPrefs.isSouth ? south : north;
}

/// 메뉴 한 줄 = 성조 조합(ngang + sắc …) — 묶음 1~3개.
class DrillCombo {
  DrillCombo(this.cell, this.rounds);
  final String cell;
  final List<DrillRound> rounds;
  int get first => int.parse(cell[0]);
  int get second => int.parse(cell[2]);
  List<DrillWord> get words => [for (final r in rounds) ...r.words];
}

/// 자주 쓰는 짧은 문장 묶음(길이별) — 문장도 낱말처럼 음절별 목표 곡선과 견준다(본보기 음성 없음).
class DrillPhraseSet {
  DrillPhraseSet(this.title, this.rounds);
  final String title;
  final List<DrillRound> rounds;
  List<DrillWord> get words => [for (final r in rounds) ...r.words];
}

class ToneDrillData {
  ToneDrillData(this.combos, [this.phrasesBy = const {}, this.tri = const []]);
  final List<DrillCombo> combos;

  /// 세 음절 연습 — 앞 음절 성조별 묶음(title = 성조 번호 글자).
  final List<DrillPhraseSet> tri;

  /// 자주 쓰는 짧은 문장 — 방언(south·north) → 자기 호칭 판(em·anh·chi·toi)마다 따로.
  final Map<String, Map<String, List<DrillPhraseSet>>> phrasesBy;
  Map<String, List<DrillPhraseSet>> get phrasesByAddr => phrasesBy[AppPrefs.regionKey] ?? phrasesBy['south'] ?? const {};
  List<DrillPhraseSet> get phrases => phrasesByAddr[AppPrefs.addr] ?? phrasesByAddr['em'] ?? const [];
  Iterable<DrillPhraseSet> get allPhrases => phrasesBy.values.expand((m) => m.values).expand((l) => l);

  static ToneDrillData parse(String raw) {
    final j = jsonDecode(raw) as Map<String, dynamic>;
    final phrases = {
      for (final d in (j['phrases'] as Map<String, dynamic>? ?? const {}).entries)
        d.key: {
          for (final e in (d.value as Map<String, dynamic>).entries)
            e.key: [
              for (final p in e.value as List)
                DrillPhraseSet(p['title'] as String, [
                  for (final r in p['rounds'] as List) DrillRound([for (final w in r['words'] as List) DrillWord.fromJson(w as Map<String, dynamic>)], null, null),
                ]),
            ],
        },
    };
    return ToneDrillData([
      for (final c in j['combos'] as List)
        DrillCombo(c['cell'] as String, [
          for (final r in c['rounds'] as List)
            DrillRound([for (final w in r['words'] as List) DrillWord.fromJson(w as Map<String, dynamic>)],
                DrillSentence.fromJson((r['sentence'] as Map)['south'] as Map<String, dynamic>?), DrillSentence.fromJson((r['sentence'] as Map)['north'] as Map<String, dynamic>?)),
        ]),
    ], phrases, [
      for (final p in (j['tri'] as List? ?? const []))
        DrillPhraseSet('${p['first']}', [
          for (final r in p['rounds'] as List) DrillRound([for (final w in r['words'] as List) DrillWord.fromJson(w as Map<String, dynamic>)], null, null),
        ]),
    ]);
  }
}

/// 음절 하나의 참고 결과 — 성조 이름을 가리지 않고 목표 곡선과 모양만 견준다(중국어 낱말 본보기 모델은 베트남어에 없다).
class SyllableResult {
  SyllableResult(this.contour, this.score);
  final Contour? contour;
  final double? score; // 0~1
}

class WordResult {
  const WordResult(this.syllables);
  final List<SyllableResult> syllables;
  bool get valid => syllables.isNotEmpty && syllables.any((s) => s.contour != null);
}

class SentenceResult {
  SentenceResult(this.mine, this.match);
  final Contour? mine;
  final ContourMatch? match;
}

/// 마이크 녹음 → talkverse_pitch 로 음높이 곡선. 녹음은 기기 안에서만 처리한다(서버 전송 없음).
class PitchCoach {
  PitchCoach._();
  static final PitchCoach instance = PitchCoach._();

  static const asset = 'assets/data/tone_drill.json';
  // 저장 키는 언어 접두(pk) — 통합 앱에서 다른 언어와 섞이지 않게
  static String get _kHz => pk('pitch_coach_hz_v1'); // 그 사람 평소 음높이 — 최근 유성 칸 Hz(최대 3000개)
  static String get _kDays => pk('pitch_coach_days_v1'); // {낱말: [yyyy-mm-dd …]}
  static const daysToFinish = 5; // 판정은 참고용 — 진도는 연습한 날(낱말마다 하루 한 번, 5일이면 완료)

  ToneDrillData? _data;
  List<double> _hz = [];
  Map<String, List<String>> _days = {};
  bool _loaded = false;

  /// 시계 — 시험에서 바꾼다.
  DateTime Function() now = DateTime.now;

  Future<ToneDrillData> data() async => _data ??= ToneDrillData.parse(await loadAssetString(asset));

  Future<void> _load() async {
    if (_loaded) return;
    final p = await SharedPreferences.getInstance();
    _hz = [for (final v in p.getStringList(_kHz) ?? const <String>[]) double.tryParse(v) ?? 0]..removeWhere((v) => v <= 0);
    try {
      final j = jsonDecode(p.getString(_kDays) ?? '{}') as Map<String, dynamic>;
      _days = {for (final e in j.entries) e.key: [for (final d in e.value as List) d as String]};
    } catch (_) {
      _days = {};
    }
    _loaded = true;
  }

  /// 저장된 기록을 다시 읽게 한다(시험용).
  void resetForTest() {
    _loaded = false;
    _days = {};
    _hz = [];
  }

  String _today() {
    final n = now();
    return '${n.year}-${n.month.toString().padLeft(2, '0')}-${n.day.toString().padLeft(2, '0')}';
  }

  /// 연습한 날 수(최대 5).
  Future<int> days(String word) async {
    await _load();
    return (_days[word]?.length ?? 0).clamp(0, daysToFinish);
  }

  /// 한 번 말해 보면(판정과 무관하게) 오늘 연습으로 센다 — 하루 한 번만.
  Future<void> countPractice(String word) async {
    await _load();
    final l = _days.putIfAbsent(word, () => []);
    if (l.contains(_today())) return;
    l.add(_today());
    (await SharedPreferences.getInstance()).setString(_kDays, jsonEncode(_days));
    Achieve.touch();
  }

  /// 기기에 모인 평소 음높이. 처음 몇 번은 없다(그때는 발화 가운뎃값으로 대신).
  double? get medianHz => _hz.length < 60 ? null : SpeakerRange.fromHz(_hz).medianHz;

  Future<void> _remember(PitchTrack t) async {
    final v = t.voicedHz;
    if (v.length < 10) return;
    _hz = [..._hz, ...v];
    if (_hz.length > 3000) _hz = _hz.sublist(_hz.length - 3000);
    (await SharedPreferences.getInstance()).setStringList(_kHz, [for (final x in _hz) x.toStringAsFixed(1)]);
  }

  Future<PitchTrack> _record(double seconds, void Function(double)? onLevel) async {
    final b = await ToneRecorder.instance.recordPcm(seconds: seconds, onLevel: onLevel);
    return const PitchTracker().track(pcm16ToFloat(b));
  }

  /// 낱말 녹음 길이 = 0.8초 + 음절당 0.5초.
  static double wordSeconds(int syllables) => 0.8 + 0.5 * syllables;

  /// 음높이 기록을 음절로 나눠 음절마다 목표 곡선과 모양을 견준다(참고 점수). 소리가 없으면 빈 결과.
  static WordResult scoreTrack(PitchTrack t, List<int> tones, {required bool south, double? speakerMedianHz}) {
    final hz = t.voicedHz;
    if (hz.length < 8) return const WordResult([]);
    final ref = speakerMedianHz ?? (([...hz]..sort())[hz.length ~/ 2]);
    final parts = splitSyllables(t, tones.length);
    if (parts.length != tones.length) return const WordResult([]);
    return WordResult([
      for (var i = 0; i < tones.length; i++)
        () {
          final c = Contour.fromTrack(parts[i], refHz: ref, points: 20, minVoicedFrames: 3);
          if (c == null) return SyllableResult(null, null);
          return SyllableResult(c, compareContours(c, Contour(idealTone(tones[i], south: south), c.duration)).score);
        }(),
    ]);
  }

  Future<WordResult> scoreWord(DrillWord w, {void Function(double)? onLevel}) async {
    await _load();
    final t = await _record(wordSeconds(w.tones.length), onLevel);
    final r = scoreTrack(t, w.tones, south: AppPrefs.isSouth, speakerMedianHz: medianHz);
    await _remember(t);
    return r;
  }

  /// 문장: 음절별 판정 없이 기준 음성 곡선과 모양만 견준다(참고 점수).
  Future<SentenceResult> scoreSentence(DrillSentence s, {void Function(double)? onLevel}) async {
    await _load();
    final t = await _record(s.ref.duration + 1.5, onLevel);
    final hz = t.voicedHz;
    if (hz.length < 10) return SentenceResult(null, null);
    final med = ([...hz]..sort())[hz.length ~/ 2];
    final mine = Contour.fromTrack(t, refHz: med, points: s.ref.st.length);
    await _remember(t);
    return SentenceResult(mine, mine == null ? null : compareContoursWarped(mine, s.ref));
  }
}
