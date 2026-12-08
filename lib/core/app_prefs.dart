import '../services/achievements.dart';
import 'package:flutter/material.dart' hide Text;
import 'tr_text.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'embed_env.dart';

/// 방언 — 모든 화면은 공통, 콘텐츠(DB)만 이 값으로 북/남 열을 골라 참조한다.
enum Dialect { south, north }

/// 앱 전역 설정(방언·한글독음 표시). shared_preferences로 영속.
class AppPrefs {
  AppPrefs._();

  static Dialect dialect = Dialect.south; // 기본 남부

  /// 방언 변경 알림 — 화면 위 [DialectToggle] 로 언제든 바꾸면 듣고 있는 화면이 다시 그린다.
  static final ValueNotifier<Dialect> dialectNotifier =
      ValueNotifier<Dialect>(Dialect.south);
  static bool dialectChosen = false;

  static final _key = pk('dialect');
  // 2026-11-07 기본값을 미표시로 바꾸면서 키도 새로 뒀다(옛 저장값 true 를 끌고 오지 않게)
  static final _readKey = pk('show_ko_reading_v2');

  /// 한글독음 표시 여부 — 모든 화면 공용 (토글 시 즉시 반영).
  static final ValueNotifier<bool> showRead = ValueNotifier<bool>(false);

  /// 어느 화면의 토글이든 같은 안내를 띄우려고 MaterialApp 에 건다.
  static final messengerKey = GlobalKey<ScaffoldMessengerState>();

  static Future<void> toggleShowRead() async {
    showRead.value = !showRead.value;
    if (showRead.value) {
      messengerKey.currentState
        ?..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('힘들어도 독음을 보지 않고 익혀보세요')));
    }
    final p = await SharedPreferences.getInstance();
    await p.setBool(_readKey, showRead.value);
  }

  /// 회화에서 「누적 단어 포함」 — 앞 단계에서 이미 배웠다고 치는 낱말(절벽 낱말)에도 노란 줄을 긋고 누르면 단어 창을 띄운다.
  /// 자주 쓰는 문장(L0)을 건너뛰고 회화부터 보는 사람을 위한 것(사용자 2026-12-02).
  static final _cumKey = pk('show_cum_words');
  static final ValueNotifier<bool> showCum = ValueNotifier<bool>(false);
  static Future<void> toggleShowCum() async {
    showCum.value = !showCum.value;
    (await SharedPreferences.getInstance()).setBool(_cumKey, showCum.value);
  }

  /// 앱 시작 시 1회 로드 (main에서 runApp 전에 호출).
  static Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    showRead.value = p.getBool(_readKey) ?? false;
    showCum.value = p.getBool(_cumKey) ?? false;
    final v = p.getString(_key);
    if (v == 'north') {
      dialect = Dialect.north;
      dialectChosen = true;
    } else if (v == 'south') {
      dialect = Dialect.south;
      dialectChosen = true;
    }
    dialectNotifier.value = dialect;
    lastEpisode.value = p.getString(_lastKey);
    learnerName.value = p.getString(_nameKey) ?? '';
    learnerGender.value = p.getString(_genderKey) ?? 'male';
    doneEpisodes.value = {...?p.getStringList(_doneKey)};
    selfAddr.value = p.getString(_addrKey) ?? '';
  }

  static Future<void> setDialect(Dialect d) async {
    dialect = d;
    dialectChosen = true;
    dialectNotifier.value = d;
    final p = await SharedPreferences.getInstance();
    await p.setString(_key, d == Dialect.north ? 'north' : 'south');
  }

  // 마지막으로 연 편(회화) — 홈 「이어서 읽기」용. 값 = '<저장소키>:<id>'
  static final _lastKey = pk('last_episode');
  static final ValueNotifier<String?> lastEpisode = ValueNotifier<String?>(null);

  static Future<void> setLastEpisode(String repoKey, String id) async {
    lastEpisode.value = '$repoKey:$id';
    final p = await SharedPreferences.getInstance();
    await p.setString(_lastKey, lastEpisode.value!);
  }

  // 끝까지 들은 편 — 지도 핀 위 완주 표시('<저장소키>:<id>')
  static final _doneKey = pk('done_episodes');
  static final ValueNotifier<Set<String>> doneEpisodes = ValueNotifier<Set<String>>(const {});

  static Future<void> markDone(String repoKey, String id) async {
    final k = '$repoKey:$id';
    if (doneEpisodes.value.contains(k)) return;
    doneEpisodes.value = {...doneEpisodes.value, k};
    final p = await SharedPreferences.getInstance();
    await p.setStringList(_doneKey, doneEpisodes.value.toList());
    Achieve.touch();
  }

  // 자기 호칭(2026-11-25 사용자 지시 「호칭이 중요하므로 자기 호칭을 미리 정하게 해서 다른 DB로」 「em anh chi 그리고 하나 더, 4개만」).
  // '' = 아직 안 정함(그동안은 em 판). 자주 쓰는 문장 DB 가 호칭별로 따로 있다(assets/data/sentences/addr/vi_l0_<키>.json).
  static const selfAddrs = ['em', 'anh', 'chi', 'toi'];
  static const _addrKey = 'self_addr';
  static final ValueNotifier<String> selfAddr = ValueNotifier<String>('');
  static String get addr => selfAddrs.contains(selfAddr.value) ? selfAddr.value : 'em';
  static Future<void> setSelfAddr(String k) async {
    if (!selfAddrs.contains(k)) return;
    selfAddr.value = k;
    await (await SharedPreferences.getInstance()).setString(_addrKey, k);
  }

  // 학습자 이름·성별(2026-11-04, 일본어앱 전달 사용자 지시) — 회화 `{name}` 자리에 들어가고, 성별이 여자면 여자판 장면 컷(`<편id>_f`)을 먼저 쓴다.
  static const _nameKey = 'learner_name';
  static const _genderKey = 'learner_gender';
  static final ValueNotifier<String> learnerName = ValueNotifier<String>('');
  static final ValueNotifier<String> learnerGender = ValueNotifier<String>('male'); // 'male' | 'female'
  static bool get isFemale => learnerGender.value == 'female';

  static Future<void> setLearner({String? name, String? gender}) async {
    final p = await SharedPreferences.getInstance();
    if (name != null) {
      learnerName.value = name.trim();
      await p.setString(_nameKey, learnerName.value);
    }
    if (gender != null) {
      learnerGender.value = gender;
      await p.setString(_genderKey, gender);
    }
  }

  /// 대사의 `{name}` 을 학습자 이름으로. 이름이 비면 전 언어 공통 기본 이름 Alex(남)·Stella(여) — 한국 이름은 쓰지 않는다(2026-12-02 uk 공지).
  static String fill(String text, {bool hangul = false}) {
    if (!text.contains('{name}')) return text;
    final n = learnerName.value;
    final f = learnerGender.value == 'female';
    if (UiLang.code != 'ko') hangul = false; // 뜻풀이가 번역돼 나오는 언어에서는 한글 이름을 쓰지 않는다
    final name = n.isNotEmpty ? n : (hangul ? (f ? '스텔라' : '알렉스') : (f ? 'Stella' : 'Alex'));
    // 한국어 글에서는 이름 끝소리에 맞춰 조사를 고른다(「{name}이」가 「알렉스이」로 나오던 것).
    if (UiLang.code == 'ko') {
      final b = _endsClosed(name);
      text = text.replaceAllMapped(RegExp(r'\{name\}(이|가|을|를|은|는|과|와)(?=[\s,.!?])'), (m) {
        const pairs = {'이': '이가', '가': '이가', '을': '을를', '를': '을를', '은': '은는', '는': '은는', '과': '과와', '와': '과와'};
        final pr = pairs[m[1]]!;
        return '{name}${b ? pr[0] : pr[1]}';
      });
    }
    return text.replaceAll('{name}', name);
  }

  /// 이름이 받침(닫힌 소리)으로 끝나는가. 한글은 받침으로, 로마자는 끝 글자로 어림한다(Alex·Stella 는 열린 소리).
  static bool _endsClosed(String name) {
    if (name.isEmpty) return false;
    final c = name.runes.last;
    if (c >= 0xAC00 && c <= 0xD7A3) return (c - 0xAC00) % 28 != 0;
    final ch = String.fromCharCode(c).toLowerCase();
    return 'lmnr'.contains(ch);
  }

  static bool get isSouth => dialect == Dialect.south;

  /// 'south' | 'north' — 콘텐츠 region 필드와 비교용.
  static String get regionKey => isSouth ? 'south' : 'north';

  static String get label => isSouth ? '남부' : '북부';
}
