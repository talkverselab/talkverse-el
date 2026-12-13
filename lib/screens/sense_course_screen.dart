import '../services/achievements.dart';
import '../core/app_prefs.dart';
import '../services/usage.dart';
import '../account/entitlement.dart';
import '../account/locks.dart';
import '../services/curriculum_config.dart';
import 'dart:convert';

import 'package:flutter/material.dart' hide Text;
import '../core/tr_text.dart';
import '../core/ui_lang.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';

import '../core/embed_env.dart';
import '../core/platform.dart';
import '../core/speech_service.dart';
import '../core/theme.dart';
import '../services/script_sync.dart';

/// 일본어앱 sense_course_screen 을 베트남어판으로(2026-11-18 사용자 지시 「일본어 앱만큼」). 문장 키 = tl(베트남어)·rd(한글 독음)·ko.
/// 원고 = tools/sense_course_vi.py → assets/data/grammar/sense_course.json(서버 판이 있으면 ScriptSync 로 그것).
String tr(String s) => s;
String trf(String s, List<Object> a) {
  var o = s;
  for (var i = 0; i < a.length; i++) {
    o = o.replaceAll('{$i}', '${a[i]}');
  }
  return o;
}

class _C {
  static const washi = AppTheme.washed,
      washiDeep = AppTheme.card,
      sumi = AppTheme.ink,
      sumiLight = AppTheme.muted,
      muted = AppTheme.muted;
  static const ai = AppTheme.accent,
      line = AppTheme.line,
      matcha = AppTheme.langVi,
      beni = AppTheme.accentInk;
}

final kCardShadow = AppTheme.shadow;

Future<T?> _openFull<T>(BuildContext c, WidgetBuilder b) =>
    Navigator.of(c).push<T>(MaterialPageRoute(builder: b));

/// 언어감각 익히기 — 정규과정(2026-11-11 사용자 지시). L1~L10, 급마다 외울 대화 1회 + 참고(2026-11-17 전면 수정).
/// 회차 = 문법 짧은 설명(points.tip) → 감 익히는 문장(points.sentences). 데이터 `assets/data/grammar/sense_course.json`.
/// 내용은 간단하게 시작해 차차 늘린다 — 회차를 늘리려면 JSON 에 lessons 만 더하면 된다.
const _kDoneKey = 'sense_course_done';
const _kAsset = 'assets/data/grammar/sense_course.json';

class SenseCourse {
  static Map<String, dynamic>? _cache;

  /// 서버 원고가 새로 들어오면 읽어 둔 것을 버린다 — 새로 올라온 회차가 앱을 다시 켜지 않아도 보이게(사용자 2026-12-03).
  static void clear() => _cache = null;
  static Future<Map<String, dynamic>> load() async =>
      // loadString 은 큰 파일을 다른 isolate 에서 풀어 위젯 테스트가 멈춘다 — 바이트로 읽어 여기서 푼다.
      _cache ??=
          json.decode(
                await ScriptSync.instance.load(
                  _kAsset.substring('assets/data/'.length),
                ),
              )
              as Map<String, dynamic>;

  static Future<Set<String>> done() async =>
      ((await SharedPreferences.getInstance()).getStringList(pk(_kDoneKey)) ??
              const [])
          .toSet();

  static Future<void> markDone(String id) async {
    final p = await SharedPreferences.getInstance();
    final s = (p.getStringList(pk(_kDoneKey)) ?? <String>[]).toSet()..add(id);
    await p.setStringList(pk(_kDoneKey), s.toList());
    // 읽은 횟수 — 세 번 읽어야 그 회가 100%(사용자 2026-12-03). 하루에 한 번만 센다.
    final n = await reads();
    final t = DateTime.now(), day = '${t.year}-${t.month}-${t.day}';
    if (p.getString(pk('sense_last_$id')) != day) {
      n[id] = (n[id] ?? 0) + 1;
      await p.setString(pk('sense_reads_v1'), json.encode(n));
      await p.setString(pk('sense_last_$id'), day);
    }
    Achieve.touch();
  }

  static const readsToFinish = 3;

  /// 회차별 읽은 횟수. 횟수를 세기 전에 끝낸 회는 한 번 읽은 것으로 친다.
  static Future<Map<String, int>> reads() async {
    final p = await SharedPreferences.getInstance();
    final m = <String, int>{for (final id in p.getStringList(pk(_kDoneKey)) ?? const <String>[]) id: 1};
    try {
      for (final e in (json.decode(p.getString(pk('sense_reads_v1')) ?? '{}') as Map<String, dynamic>).entries) {
        m[e.key] = e.value as int;
      }
    } catch (_) {}
    return m;
  }

  /// 보일 급 — 회차가 없는 급은 숨긴다(「준비 중」을 보이지 않음). 서버 원고에 회차가 생기면 저절로 나타난다(2026-11-23 사용자 지시 「스텝 10까지 미리 만들고 DB 업데이트로 갱신」).
  static List<Map<String, dynamic>> visibleLevels(Map<String, dynamic> d) => [
    for (final lv
        in (d['levels'] as List? ?? const []).cast<Map<String, dynamic>>())
      if ((lv['lessons'] as List? ?? const []).isNotEmpty) lv,
  ];

  /// 모든 회차를 순서대로 (레벨, 회차) 쌍으로.
  static List<(Map<String, dynamic>, Map<String, dynamic>)> flat(
    Map<String, dynamic> d,
  ) => [
    for (final lv in visibleLevels(d))
      for (final ls in (lv['lessons'] as List).cast<Map<String, dynamic>>())
        (lv, ls),
  ];
}

class SenseCourseScreen extends StatefulWidget {
  const SenseCourseScreen({super.key});

  @override
  State<SenseCourseScreen> createState() => _SenseCourseScreenState();
}

class _SenseCourseScreenState extends State<SenseCourseScreen> {
  Map<String, dynamic>? _data;
  Set<String> _done = {};
  Map<String, int> _reads = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    await CurriculumConfig.instance
        .ensureLoaded(); // 무료 급 수(서버 freeSenseLevels)
    final d = await SenseCourse.load();
    final done = await SenseCourse.done();
    final reads = await SenseCourse.reads();
    if (!mounted) return;
    setState(() {
      _data = d;
      _done = done;
      _reads = reads;
    });
  }

  Future<void> _open(int index) async {
    // 이용권 잠금(PAYWALL_SPEC §2): 언어감각 2급부터 — 잠긴 급은 결제 화면
    final d = _data;
    if (d != null) {
      final lv = SenseCourse.flat(d)[index].$1;
      if (Locks.senseLevel(SenseCourse.visibleLevels(d).indexOf(lv))) {
        await Entitlement.showPaywall(context);
        if (mounted) setState(() {});
        return;
      }
    }
    if (!mounted) return;
    await _openFull(context, (_) => SenseLessonScreen(index: index));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final d = _data;
    return Scaffold(
      backgroundColor: _C.washi,
      appBar: AppBar(title: Text(tr('언어감각 익히기'))),
      body: d == null
          ? const Center(child: CircularProgressIndicator())
          : _body(d),
    );
  }

  Widget _body(Map<String, dynamic> d) {
    final all = SenseCourse.flat(d);
    bool isRef(Map<String, dynamic> l) => l['kind'] == 'ref';
    final next = all.indexWhere(
      (e) => !isRef(e.$2) && !_done.contains(e.$2['id']),
    );
    final real = all.where((e) => !isRef(e.$2)).toList();
    final children = <Widget>[
      Text(
        tr('영상을 보고, 대화를 통째로 외워요. 규칙은 참고에만 있어요.'),
        style: const TextStyle(fontSize: 13, color: _C.sumiLight),
      ),
      const SizedBox(height: 4),
      Text(
        () {
          final p = '${real.where((e) => _done.contains(e.$2['id'])).length}/${real.length}';
          return UiLang.tr('$p · 세 번씩 읽으면 100%');
        }(),
        style: const TextStyle(fontSize: 12, color: _C.muted),
      ),
    ];
    var i = 0;
    var li = 0;
    for (final lv in SenseCourse.visibleLevels(d)) {
      final locked = Locks.senseLevel(li++);
      children.add(
        Padding(
          padding: const EdgeInsets.fromLTRB(2, 18, 2, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'S$li  ${UiLang.tr(lv['title'] as String)}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: _C.sumi,
                  ),
                ),
              ),
              if (locked)
                const Icon(Icons.lock_rounded, size: 18, color: _C.muted),
            ],
          ),
        ),
      );
      var n = 1;
      for (final ls in (lv['lessons'] as List).cast<Map<String, dynamic>>()) {
        final idx = i;
        final isDone = _done.contains(ls['id']);
        final isNext = idx == next;
        if (ls['open'] != null) {
          // 다른 메뉴로 가는 버튼(회차 아님)
          children.add(
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: OutlinedButton.icon(
                key: ValueKey('sense-${ls['id']}'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _C.ai,
                  side: const BorderSide(color: _C.ai),
                  minimumSize: const Size.fromHeight(46),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: () => _open(idx),
                icon: const Icon(Icons.open_in_new, size: 18),
                label: Text(
                  tr(ls['title'] as String),
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ),
          );
          i++;
          continue;
        }
        children.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Material(
              color: isNext ? _C.washiDeep : _C.washi,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(
                  color: isNext ? _C.ai : _C.line,
                  width: isNext ? 1.4 : 1,
                ),
              ),
              child: InkWell(
                key: ValueKey('sense-${ls['id']}'),
                borderRadius: BorderRadius.circular(12),
                onTap: () => _open(idx),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 64,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: Text(
                              isRef(ls) ? tr('참고') : UiLang.tr('${n}회'),
                              maxLines: 1,
                              softWrap: false,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: _C.ai,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          ls['title'] as String,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: _C.sumi,
                          ),
                        ),
                      ),
                      if (isDone && !isRef(ls)) ...[
                        Text(
                          '${(_reads[ls['id']] ?? 1).clamp(1, SenseCourse.readsToFinish)}/${SenseCourse.readsToFinish}',
                          key: ValueKey('sense-reads-${ls['id']}'),
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: _C.muted),
                        ),
                        const SizedBox(width: 4),
                      ],
                      if (isDone)
                        const Icon(
                          Icons.check_circle,
                          color: _C.matcha,
                          size: 20,
                        )
                      else if (isNext)
                        Text(
                          tr('다음'),
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: _C.ai,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        i++;
        if (!isRef(ls)) n++;
      }
    }
    return ListView(
      padding: EdgeInsets.fromLTRB(16, 12, 16, 24 + bottomInset(context)),
      children: children,
    );
  }
}

/// 한 회차 — 문법 설명 → 문장. 아래 「마침 · 다음 회」 버튼.
class SenseLessonScreen extends StatefulWidget {
  final int index;
  const SenseLessonScreen({super.key, required this.index});

  @override
  State<SenseLessonScreen> createState() => _SenseLessonScreenState();
}

class _SenseLessonScreenState extends State<SenseLessonScreen> {
  List<(Map<String, dynamic>, Map<String, dynamic>)>? _all;

  @override
  void initState() {
    super.initState();
    SenseCourse.load().then((d) {
      if (!mounted) return;
      final all = SenseCourse.flat(d);
      setState(() => _all = all);
      if (widget.index < all.length) Usage.sense('${all[widget.index].$2['id']}');
    });
  }

  Future<void> _finish() async {
    final all = _all!;
    if (all[widget.index].$2['kind'] == 'ref') {
      Navigator.of(context).pop(); // 참고는 기록하지 않는다
      return;
    }
    await SenseCourse.markDone(all[widget.index].$2['id'] as String);
    if (!mounted) return;
    var nextIdx = widget.index + 1;
    while (nextIdx < all.length && all[nextIdx].$2['kind'] == 'ref') {
      nextIdx++;
    }
    final d = SenseCourse._cache;
    final lockedNext =
        d != null &&
        nextIdx < all.length &&
        Locks.senseLevel(SenseCourse.visibleLevels(d).indexOf(all[nextIdx].$1));
    if (nextIdx < all.length && !lockedNext) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => SenseLessonScreen(index: nextIdx)),
      );
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final all = _all;
    if (all == null) {
      return const Scaffold(
        backgroundColor: _C.washi,
        body: Center(child: CircularProgressIndicator()),
      );
    }
    final (lv, ls) = all[widget.index];
    final lessons = (lv['lessons'] as List);
    final isRef = ls['kind'] == 'ref';
    final n = lessons
        .take(lessons.indexOf(ls) + 1)
        .where((l) => (l as Map)['kind'] != 'ref')
        .length;
    final points = ((ls['points'] as List?) ?? const [])
        .cast<Map<String, dynamic>>();
    final memorize = ls['kind'] == 'memorize';
    final last = !all.skip(widget.index + 1).any((e) => e.$2['kind'] != 'ref');
    return Scaffold(
      backgroundColor: _C.washi,
      appBar: AppBar(
        title: Text(
          'S${sensePos(all, lv)} · ${isRef ? UiLang.tr('참고') : '$n'}  ${UiLang.tr(ls['title'] as String)}',
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        children: memorize
            ? [_Memorize(lesson: ls)]
            : [for (final p in points) _Point(point: p)],
      ),
      bottomNavigationBar: Padding(
        padding: EdgeInsets.fromLTRB(16, 8, 16, 16 + bottomInset(context)),
        child: FilledButton(
          key: const ValueKey('sense-finish'),
          style: FilledButton.styleFrom(
            backgroundColor: _C.ai,
            minimumSize: const Size.fromHeight(48),
          ),
          onPressed: _finish,
          child: Text(isRef ? tr('닫기') : (last ? tr('마침') : tr('마침 · 다음 회'))),
        ),
      ),
    );
  }
}

class _Point extends StatelessWidget {
  final Map<String, dynamic> point;
  const _Point({required this.point});

  @override
  Widget build(BuildContext context) {
    final sentences = (point['sentences'] as List).cast<Map<String, dynamic>>();
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: _C.washi,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _C.line),
        boxShadow: kCardShadow,
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            point['head'] as String,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: _C.ai,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: _C.washiDeep,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '💡 ${point['tip']}',
              style: const TextStyle(
                fontSize: 13,
                color: _C.sumi,
                height: 1.45,
              ),
            ),
          ),
          const SizedBox(height: 6),
          for (final s in sentences)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          senseTl(s),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: _C.sumi,
                            height: 1.35,
                          ),
                        ),
                        if (senseRd(s) != null)
                          Text(
                            senseRd(s)!,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: _C.sumiLight,
                            ),
                          ),
                        Text(
                          s['ko'] as String,
                          style: const TextStyle(
                            fontSize: 13,
                            color: _C.ai,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: tr('듣기'),
                    icon: const Icon(Icons.volume_up, color: _C.beni, size: 22),
                    onPressed: () =>
                        SpeechService.instance.speak(senseTl(s)),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// 「외울 대화」 회차 — 영상 → 안내 한 줄 → 문장만(문법 설명 없음).
/// 문장 표시 `{글자|번호}` = 조사·て형 자리. 같은 번호는 일본어·한국어에서 같은 색 — 두 말의 조사를 견줘 보게(사용자 지시 2026-11-11).
const _kMarkColors = [
  Color(0xFFD83A3A),
  Color(0xFF2F6FDB),
  Color(0xFF1E9E5A),
  Color(0xFFE08A00),
  Color(0xFF8E44AD),
  Color(0xFF00897B),
  Color(0xFFC2185B),
  Color(0xFF5D4037),
  Color(0xFF3949AB),
  Color(0xFF7CB342),
];

/// 화면 이름: 언어감각 급은 S1~S10(세션) — 커리큘럼 L 단계와 헷갈리지 않게(사용자 11-29). 내부 id·영상 주소는 `L<n>` 그대로.
/// 문장 본문·독음 — 북부를 고른 사람에게는 북부판(tl_n·rd_n)이 있으면 그것(사용자 2026-12-03).
String senseTl(Map<String, dynamic> s) => (AppPrefs.dialect == Dialect.north ? s['tl_n'] as String? : null) ?? s['tl'] as String;
String? senseRd(Map<String, dynamic> s) => (AppPrefs.dialect == Dialect.north ? s['rd_n'] as String? : null) ?? s['rd'] as String?;

String senseLabel(String id) => id.replaceFirst(RegExp(r'^L'), 'S');

/// 화면에 보이는 세션 번호 = 원고에 놓인 차례(1부터). 서버 원고에서 차례를 바꾸거나 새 세션을 끼워도 번호가 차례대로 붙는다.
int sensePos(List<(Map<String, dynamic>, Map<String, dynamic>)> all, Map<String, dynamic> lv) {
  final ids = <String>[];
  for (final e in all) {
    final id = e.$1['id'] as String;
    if (!ids.contains(id)) ids.add(id);
  }
  return ids.indexOf(lv['id'] as String) + 1;
}

final _kMark = RegExp(r'\{([^|}]+)\|(\d+)\}');

/// 표시 없앤 본문(듣기용).
String plainMarked(String s) => s.replaceAllMapped(_kMark, (m) => m.group(1)!);

List<InlineSpan> markedSpans(String s, TextStyle base) {
  final out = <InlineSpan>[];
  var i = 0;
  for (final m in _kMark.allMatches(s)) {
    if (m.start > i) out.add(TextSpan(text: s.substring(i, m.start)));
    final c = _kMarkColors[(int.parse(m.group(2)!) - 1) % _kMarkColors.length];
    out.add(
      TextSpan(
        text: m.group(1),
        style: TextStyle(
          color: c,
          fontWeight: FontWeight.w900,
          decoration: TextDecoration.underline,
          decorationColor: c.withValues(alpha: 0.5),
          decorationThickness: 2,
        ),
      ),
    );
    i = m.end;
  }
  if (i < s.length) out.add(TextSpan(text: s.substring(i)));
  return out;
}

class _Memorize extends StatelessWidget {
  final Map<String, dynamic> lesson;
  const _Memorize({required this.lesson});

  @override
  Widget build(BuildContext context) {
    final sentences = (lesson['sentences'] as List)
        .cast<Map<String, dynamic>>();
    final video = (lesson['video'] as String?) ?? '';
    const jaStyle = TextStyle(
      fontSize: 19,
      fontWeight: FontWeight.w800,
      color: _C.sumi,
      height: 1.45,
    );
    const koStyle = TextStyle(fontSize: 14, color: _C.sumi, height: 1.45);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 영상 자리 = 원고의 video(서버 파일 이름 「sense_L3」 또는 전체 주소)가 먼저, 없으면 회차 id 에서(sense_L<급>.mp4).
        // 차례를 바꾸거나 새 세션을 넣어도 원고의 주소만 맞으면 새 빌드 없이 그 영상이 나온다(사용자 2026-12-03).
        // 서버에 올리기만 하면 보이고, 없으면 칸째 숨긴다(심사 2.1).
        _ServerLessonVideo(key: ValueKey('sense-video-${lesson['id']}-$video'), lessonId: (lesson['id'] as String?) ?? '', video: video),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: _C.washiDeep,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            '💡 ${lesson['note'] ?? ''}',
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: _C.sumi,
              height: 1.45,
            ),
          ),
        ),
        const SizedBox(height: 6),
        for (var i = 0; i < sentences.length; i++)
          Container(
            margin: const EdgeInsets.only(top: 10),
            padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
            decoration: BoxDecoration(
              color: _C.washi,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: _C.line),
              boxShadow: kCardShadow,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${i + 1}',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: _C.ai,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (sentences[i]['who'] != null)
                        Text(
                          sentences[i]['who'] as String,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: _C.sumiLight,
                          ),
                        ),
                      Text.rich(
                        TextSpan(
                          style: jaStyle,
                          children: markedSpans(
                            senseTl(sentences[i]),
                            jaStyle,
                          ),
                        ),
                      ),
                      if (senseRd(sentences[i]) != null)
                        Text(
                          senseRd(sentences[i])!,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: _C.sumiLight,
                          ),
                        ),
                      const SizedBox(height: 4),
                      Text.rich(
                        TextSpan(
                          style: koStyle,
                          // 문장째 번역한 뒤 조각낸다(번역 원고도 {낱말|번호} 표시를 지닌다) — 조각마다 찾으면 한국어로 남는다
                          children: markedSpans(
                            UiLang.tr(sentences[i]['ko'] as String),
                            koStyle,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: tr('듣기'),
                  icon: const Icon(Icons.volume_up, color: _C.beni, size: 22),
                  onPressed: () => SpeechService.instance.speak(
                    plainMarked(senseTl(sentences[i])),
                  ),
                ),
              ],
            ),
          ),
        if ((lesson['footnotes'] as List?)?.isNotEmpty ?? false) ...[
          const SizedBox(height: 16),
          Text(
            tr('한국어와 다른 곳만 잠깐'),
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: _C.sumiLight,
            ),
          ),
          const SizedBox(height: 4),
          for (final f in (lesson['footnotes'] as List).cast<String>())
            Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(
                '· $f',
                style: const TextStyle(
                  fontSize: 11.5,
                  color: _C.sumiLight,
                  height: 1.45,
                ),
              ),
            ),
        ],
      ],
    );
  }
}

/// 회차 영상 — 주소가 비었으면 「영상 준비 중」 칸, 있으면 서버에서 바로 틀기(앱에 넣지 않는다). 탭 = 재생/멈춤.
/// 서버의 정해진 자리에 영상이 있으면 보여 준다 — 없으면 아무것도 안 그린다.
class _ServerLessonVideo extends StatefulWidget {
  final String lessonId; // 'L3-talk'
  final String video; // 원고의 video — 서버 파일 이름 또는 전체 주소(비면 id 에서)
  const _ServerLessonVideo({super.key, required this.lessonId, this.video = ''});

  static const _root = 'https://auth.talkverse.uk/art/video/el/';

  static String? urlFor(String lessonId, [String video = '']) {
    if (video.startsWith('http')) return video;
    if (video.isNotEmpty) return '$_root${video.endsWith('.mp4') ? video : '$video.mp4'}';
    final m = RegExp(r'^L(\d+)-talk$').firstMatch(lessonId);
    if (m == null) return null;
    return 'https://auth.talkverse.uk/art/video/el/sense_L${m.group(1)}.mp4';
  }

  @override
  State<_ServerLessonVideo> createState() => _ServerLessonVideoState();
}

class _ServerLessonVideoState extends State<_ServerLessonVideo> {
  String? _url;

  @override
  void initState() {
    super.initState();
    final base = _ServerLessonVideo.urlFor(widget.lessonId, widget.video);
    if (base == null) return;
    // 북부를 고른 사람에게는 북부판(sense_L<n>_north.mp4)을 먼저 — 없으면 공통판(2026-11-30 사용자: 방언별 영상 제작).
    final tries = [if (AppPrefs.dialect == Dialect.north) base.replaceFirst('.mp4', '_north.mp4'), base];
    () async {
      for (final u in tries) {
        try {
          // 서버가 영상을 1년 캐시로 내려 주므로, 물어볼 때는 시각을 붙여 캐시를 피하고
          // 재생 주소에는 파일의 지문(etag)을 붙인다 — 영상을 바꿔 올리면 주소가 달라져 새 영상이 나온다.
          final r = await http.head(Uri.parse('$u?t=${DateTime.now().millisecondsSinceEpoch ~/ 60000}')).timeout(const Duration(seconds: 6));
          if (r.statusCode == 200) {
            final tag = (r.headers['etag'] ?? r.headers['content-length'] ?? '').replaceAll(RegExp(r'[^A-Za-z0-9]'), '');
            if (mounted) setState(() => _url = tag.isEmpty ? u : '$u?v=${tag.length > 12 ? tag.substring(0, 12) : tag}');
            return;
          }
        } catch (_) {}
      }
    }();
  }

  @override
  Widget build(BuildContext context) {
    final url = _url;
    if (url == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: LessonVideo(url: url),
    );
  }
}

class LessonVideo extends StatefulWidget {
  final String url;
  const LessonVideo({super.key, required this.url});
  @override
  State<LessonVideo> createState() => _LessonVideoState();
}

class _LessonVideoState extends State<LessonVideo> with WidgetsBindingObserver {
  VideoPlayerController? _c;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    if (widget.url.isEmpty) return;
    WidgetsBinding.instance.addObserver(this);
    final c = VideoPlayerController.networkUrl(Uri.parse(widget.url));
    _c = c;
    c
        .initialize()
        .then((_) {
          if (mounted) setState(() {});
        })
        .catchError((Object e) {
          debugPrint('LessonVideo: $e');
          if (mounted) setState(() => _failed = true);
        });
    c.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _c?.pause(); // 앱이 뒤로 가면 영상 멈춤(외부 리뷰 12-13)
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _c?.dispose();
    super.dispose();
  }

  Widget _box(Widget child) => Container(
    key: const ValueKey('memorize-video'),
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: _C.washiDeep,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: _C.line),
    ),
    alignment: Alignment.center,
    child: child,
  );

  @override
  Widget build(BuildContext context) {
    final c = _c;
    if (c == null || _failed) {
      return AspectRatio(
        aspectRatio: 16 / 9,
        child: _box(
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('🎬', style: TextStyle(fontSize: 36)),
              const SizedBox(height: 6),
              Text(
                _failed ? tr('영상을 불러오지 못했어요') : tr('영상 준비 중'),
                style: const TextStyle(fontSize: 12, color: _C.sumiLight),
              ),
            ],
          ),
        ),
      );
    }
    final v = c.value;
    if (!v.isInitialized)
      return AspectRatio(
        aspectRatio: 16 / 9,
        child: _box(const CircularProgressIndicator()),
      );
    return AspectRatio(
      aspectRatio: v.aspectRatio,
      child: GestureDetector(
        onTap: () {
          if (v.position >= v.duration) c.seekTo(Duration.zero);
          v.isPlaying ? c.pause() : c.play();
        },
        child: _box(
          Stack(
            fit: StackFit.expand,
            children: [
              VideoPlayer(c),
              if (!v.isPlaying)
                const Center(
                  child: Icon(
                    Icons.play_circle_fill,
                    size: 64,
                    color: Colors.white70,
                  ),
                ),
              Align(
                alignment: Alignment.bottomCenter,
                child: VideoProgressIndicator(c, allowScrubbing: true),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
