import '../data/models/dialogue.dart';
import '../services/art_service.dart';
import '../services/dialogue_audio.dart';
import '../widgets/episode_grammar_intro.dart';
import '../widgets/episode_word_intro.dart';
import '../services/achievements.dart';
import 'speaking_practice_screen.dart';
import '../services/script_sync.dart';
import '../services/usage.dart';
import 'dart:convert';

import 'package:flutter/material.dart' hide Text;
import '../core/tr_text.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/app_prefs.dart';
import '../core/embed_env.dart';
import '../core/pane.dart';
import '../core/theme.dart';
import '../widgets/self_addr.dart';
import '../widgets/home_map.dart';
import 'sense_course_screen.dart' show LessonVideo;
import 'keyboard_practice_screen.dart' show KeyboardData;

/// 토크버스 커리큘럼 L0 — 자주 쓰는 문장 200개, 하루 20문장 × 10일(첫 100 = L0 5일, 둘째 100 = 둘째 주).
/// 11·12일째 = 보충 35문장(2026-12-01, L0 낱말 120개 중 앞 200문장에 없던 것을 채움).
/// 사용자 확정 2026-11-25(시안 「맞어 좋아」): 2일차부터 **맨 위에 누적 복습(필수)**, 달성률은 낮아도 그대로 보여 준다.
/// 누적 복습 = 플래시카드. 한국어 뜻을 보고 말해 본 뒤 카드를 뒤집고, **아는 문장만 체크**한다. 「달성률 보기」로 언제든 끝낸다.
/// 달성률 = 복습한 문장 묶음 가운데 체크한(아는) 문장의 비율.
/// 자료는 자기 호칭·방언 판(assets/data/sentences/addr/) — 키보드 연습·성조연습과 같은 파일.
class L0Item {
  final String id, vi, rd, ko;
  const L0Item(this.id, this.vi, this.rd, this.ko);
}

/// 상황 묶음 — 문장을 상황(인사·시장·길 묻기…)별로 묶고 동네 지도의 장소에 건다(사용자 2026-12-03).
class L0Sit {
  final String id, title, place;
  final List<String> ids;
  const L0Sit(this.id, this.title, this.place, this.ids);
}

class L0Data {
  static const sitAsset = 'sentences/l0_situations.json';
  static List<L0Sit> sits = const [];
  static List<int> _sizes = const [];

  static List<L0Sit> parseSits(String raw) => [
    for (final s in ((jsonDecode(raw) as Map<String, dynamic>)['sets'] as List).cast<Map<String, dynamic>>())
      L0Sit(s['id'] as String, s['title'] as String, s['place'] as String, (s['ids'] as List).cast<String>()),
  ];

  /// 문장을 상황 차례로 다시 늘어놓는다. 표에 없는 문장은 맨 뒤 묶음에 붙인다.
  static List<L0Item> arrange(List<L0Item> all, List<L0Sit> table) {
    final by = {for (final x in all) x.id: x};
    final out = <L0Item>[], sizes = <int>[], kept = <L0Sit>[];
    for (final t in table) {
      final part = [for (final id in t.ids) if (by.remove(id) case final x?) x];
      if (part.isEmpty) continue;
      out.addAll(part);
      sizes.add(part.length);
      kept.add(t);
    }
    if (by.isNotEmpty && sizes.isNotEmpty) {
      out.addAll(by.values);
      sizes[sizes.length - 1] += by.length;
    }
    if (sizes.isEmpty) return all;
    sits = kept;
    _sizes = sizes;
    return out;
  }

  static bool _bySit(List<L0Item> all) => _sizes.isNotEmpty && _sizes.fold<int>(0, (a, b) => a + b) == all.length;
  static int _start(int day) => _sizes.take(day - 1).fold<int>(0, (a, b) => a + b);

  /// 묶음 이름(상황). 상황 표가 없으면 「n묶음」.
  static String titleOf(List<L0Item> all, int day) => _bySit(all) && day >= 1 && day <= sits.length ? sits[day - 1].title : '$day묶음';

  static const perDay = 12; // 2026-12-03 사용자: 12문장씩 묶어 L1 처럼(새 단어 → 문법 한 장 → 문장 → 플래시카드 → 말하기)
  static final Map<String, Future<List<L0Item>>> _f = {};
  static void clear() => _f.clear();
  static Future<List<L0Item>> load() =>
      _f['${AppPrefs.regionKey}:${AppPrefs.addr}'] ??= () async {
        final all = parse(await ScriptSync.instance.load(KeyboardData.sentenceAsset().replaceFirst('assets/data/', '')));
        try {
          return arrange(all, parseSits(await ScriptSync.instance.load(sitAsset)));
        } catch (_) {
          return all;
        }
      }();   // 서버 원고가 새것이면 그것을(새 빌드 없이 문장 고침)

  /// 2일차 맨 위에 트는 「누적 복습」 소개 영상 — 서버에 올라와 있을 때만 보인다(새 빌드 없이 넣고 바꾼다).
  static const reviewVideoUrl =
      'https://auth.talkverse.uk/art/video/el/cumulative_review.mp4';

  static List<L0Item> parse(String raw) => [
    for (final s in (jsonDecode(raw) as Map<String, dynamic>)['sets'] as List)
      for (final x in (s as Map<String, dynamic>)['sentences'] as List)
        L0Item(
          x['id'] as String,
          x['vi'] as String,
          x['rd'] as String? ?? '',
          x['ko'] as String? ?? '',
        ),
  ];

  /// 묶음을 회화 한 편처럼 다루기 위한 틀(문법 한 장이 대사에서 문법 사항을 뽑는다).
  static Dialogue asDialogue(List<L0Item> items, int day) => Dialogue(
        id: day,
        topic: 'L0',
        title: '$day묶음',
        twist: '',
        lines: [for (final (i, x) in items.indexed) DialogueLine(sp: i.isEven ? 'A' : 'B', vi: x.vi, ko: x.ko, read: x.rd)],
      );

  static final _tok = RegExp(r'[\p{L}\p{M}]+', unicode: true);

  /// 이 묶음에서 처음 만나는 L0 낱말(절벽 1~120위) — 앞 묶음에 나온 것은 뺀다. 두세 음절 낱말을 먼저 맞춘다.
  static Future<List<WordArt>> wordsOf(List<L0Item> all, int day) async {
    final cliff = await EpisodeWordIntro.cliffWords(), rank = await EpisodeWordIntro.ranks();
    List<String> find(L0Item x) {
      final t = [for (final m in _tok.allMatches(x.vi.toLowerCase())) m.group(0)!];
      final out = <String>[];
      for (var i = 0; i < t.length;) {
        var hit = 1;
        for (var n = 3; n >= 1; n--) {
          if (i + n > t.length) continue;
          final w = t.sublist(i, i + n).join(' ');
          if (cliff.containsKey(w) && (rank[w] ?? 99999) <= EpisodeWordIntro.l0End) {
            out.add(w);
            hit = n;
            break;
          }
        }
        i += hit;
      }
      return out;
    }

    final before = {for (final x in reviewOf(all, day)) ...find(x)};
    final seen = <String>{};
    final out = <WordArt>[];
    for (final x in newOf(all, day)) {
      for (final w in find(x)) {
        if (before.contains(w) || !seen.add(w)) continue;
        final c = cliff[w]!;
        // 그림은 단어 그림 표에서(절벽 단어표에는 그림 주소가 없다)
        String? url;
        try {
          url = (await ArtService.instance.word(w))?.url;
        } catch (_) {}
        out.add(WordArt(c.word, c.ko, c.reading, url));
      }
    }
    return out;
  }

  static int dayCount(List<L0Item> all) => _bySit(all) ? _sizes.length : (all.length / perDay).ceil();
  static List<L0Item> newOf(List<L0Item> all, int day) => _bySit(all)
      ? (day < 1 || day > _sizes.length ? const [] : all.skip(_start(day)).take(_sizes[day - 1]).toList())
      : all.skip((day - 1) * perDay).take(perDay).toList();
  static List<L0Item> reviewOf(List<L0Item> all, int day) =>
      all.take(_bySit(all) ? _start(day.clamp(1, _sizes.length + 1)) : (day - 1) * perDay).toList();

  /// 누적 복습 안내(사용자 원문 2026-11-25).
  static String message(int day) {
    // 묶음이 12문장이 되어(2026-12-03) 고비를 묶음 수로 옮김: 8묶음 ≈ 100문장, 17묶음 ≈ 200문장
    if (day >= 17) return '놀랍지 않나요? 하루 10~20분이면 200문장을 80% 이상 말할 수 있어요.';
    if (day >= 9) return '계속 복습하면 80%가 돼요.';
    if (day >= 8) return '여덟 묶음을 채웠어요. 달성률이 50% 이상 올라갈 거예요.';
    return '달성률이 10%가 나와도 괜찮아요. 믿고 묶음마다 누적 복습해 보세요.';
  }

  static int rate(Set<String> known, List<L0Item> items) => items.isEmpty
      ? 0
      : (items.where((x) => known.contains(x.id)).length * 100 / items.length)
            .round();
}

/// 칭찬(사용자 지시 2026-11-25 「달성률을 달성할 때마다 축하해 주고 계속 치얼업 — 매일 해도 칭찬, 3일 안에 해도 칭찬, 7일 안에 해도 칭찬, 10% 달성해도 칭찬, 20% 달성해도 칭찬」).
/// 꾸짖는 말은 없다 — 얼마 만에 오든, 몇 %든 칭찬한다.
class L0Cheer {
  /// 달성률 10% 단위 고지(10·20·…·100). [best] = 지금까지 넘은 가장 높은 고지.
  static int step(int pct) => pct ~/ 10 * 10;
  static String? rate(int best, int pct) {
    final s = step(pct);
    if (s <= best || s == 0) return null;
    if (s >= 100) return '🏆 달성률 100%! 전부 말했어요. 정말 대단해요!';
    if (s >= 80) return '🎉 달성률 $s% 달성! 목표였던 80%를 넘었어요!';
    if (s >= 50) return '🎉 달성률 $s% 달성! 절반을 넘었어요. 입에 붙기 시작했어요.';
    if (s >= 20) return '👏 달성률 $s% 달성! 지난번보다 더 많이 말했어요.';
    return '👏 달성률 10% 달성! 첫 고지를 넘었어요. 이대로만 하면 돼요.';
  }

  /// 지난번 복습한 날과 오늘 사이([gap]일, 처음이면 null).
  static String gap(int? gap, int streak) {
    if (gap == null) return '🌱 첫 복습을 해냈어요. 시작이 제일 어려운 거예요!';
    if (gap <= 0) return '💪 오늘 또 했어요! 한 번 더 한 만큼 입에 더 붙어요.';
    if (gap == 1) return '🔥 $streak일째 매일 하고 있어요. 최고예요!';
    if (gap <= 3) return '👍 3일 안에 돌아왔어요. 잊기 전에 딱 맞춰 왔어요!';
    if (gap <= 7) return '😊 일주일 안에 돌아왔어요. 다시 온 게 제일 잘한 거예요!';
    return '🤗 다시 돌아왔어요! 돌아온 것만으로 충분히 잘했어요.';
  }

  static String _day(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// 복습 한 번을 기록하고 칭찬 줄들을 돌려준다.
  static Future<List<String>> record(int pct, {DateTime? now}) async {
    final p = await SharedPreferences.getInstance();
    final today = now ?? DateTime.now();
    final last = DateTime.tryParse(p.getString(pk('l0_last_v1')) ?? '');
    final g = last == null
        ? null
        : DateTime(
            today.year,
            today.month,
            today.day,
          ).difference(DateTime(last.year, last.month, last.day)).inDays;
    var streak = p.getInt(pk('l0_streak_v1')) ?? 0;
    streak = g == null
        ? 1
        : g == 0
        ? (streak < 1 ? 1 : streak)
        : g == 1
        ? streak + 1
        : 1;
    final best = p.getInt(pk('l0_best_v1')) ?? 0;
    final r = rate(best, pct);
    await p.setString(pk('l0_last_v1'), _day(today));
    await p.setInt(pk('l0_streak_v1'), streak);
    if (step(pct) > best) await p.setInt(pk('l0_best_v1'), step(pct));
    return [if (r != null) r, gap(g, streak)];
  }

  static Future<int> streak() async =>
      (await SharedPreferences.getInstance()).getInt(pk('l0_streak_v1')) ?? 0;
}

/// 기록 — 말할 수 있는 문장(문장 번호), 새 문장을 본 날, 누적 복습을 마친 날. 문장 번호로 적어 호칭·방언을 바꿔도 이어진다.
class L0Progress {
  static String get _known => pk('l0_known_v1');
  static String get _days => pk('l0_days_v1');
  static String get _reviewed => pk('l0_reviewed_v1');
  static Future<Set<String>> _get(String k) async =>
      ((await SharedPreferences.getInstance()).getStringList(k) ?? const [])
          .toSet();
  static Future<Set<String>> known() => _get(_known);
  static Future<Set<String>> days() => _get(_days);
  static Future<Set<String>> reviewed() => _get(_reviewed);
  static Future<void> _add(String k, String v) async {
    final p = await SharedPreferences.getInstance();
    await p.setStringList(k, ({...?p.getStringList(k), v}).toList());
    Achieve.touch();
  }

  static Future<void> markDay(int day) => _add(_days, '$day');
  static Future<void> markReviewed(int day) => _add(_reviewed, '$day');
  static Future<void> setKnown(String id, bool ok) async {
    final p = await SharedPreferences.getInstance();
    final s = (p.getStringList(_known) ?? const []).toSet();
    ok ? s.add(id) : s.remove(id);
    await p.setStringList(_known, s.toList());
  }
}

const _green = Color(0xFF2A9D74);
const _greenBg = Color(0xFFE2F5EC);

/// 달성률 막대 — 왼쪽 「달성률」, 가운데 막대, 오른쪽 %.
class L0Meter extends StatelessWidget {
  final int pct;
  const L0Meter(this.pct, {super.key});
  @override
  Widget build(BuildContext context) => Row(
    children: [
      const Text(
        '달성률',
        style: TextStyle(
          fontSize: 12.5,
          color: AppTheme.muted,
          fontWeight: FontWeight.w700,
        ),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: pct / 100,
            minHeight: 10,
            backgroundColor: Colors.white,
            color: _green,
          ),
        ),
      ),
      const SizedBox(width: 10),
      Text(
        '$pct%',
        key: const ValueKey('l0-rate'),
        style: const TextStyle(
          fontSize: 14,
          color: AppTheme.ink,
          fontWeight: FontWeight.w800,
        ),
      ),
    ],
  );
}

/// 첫 화면 — 날짜 목록(1주·2주).
class L0CourseScreen extends StatefulWidget {
  const L0CourseScreen({super.key});
  @override
  State<L0CourseScreen> createState() => _L0CourseScreenState();
}

class _L0CourseScreenState extends State<L0CourseScreen> {
  List<L0Item>? _all;
  Set<String> _known = {}, _days = {}, _rev = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await ensureSelfAddr(context);
      _load();
    });
  }

  Future<void> _load() async {
    final all = await L0Data.load();
    final k = await L0Progress.known(),
        d = await L0Progress.days(),
        r = await L0Progress.reviewed();
    if (mounted)
      setState(() {
        _all = all;
        _known = k;
        _days = d;
        _rev = r;
      });
  }

  @override
  Widget build(BuildContext context) {
    final all = _all;
    return Scaffold(
      appBar: AppBar(title: const Text('자주 쓰는 문장 200')),
      body: all == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.paper,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppTheme.line),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '하루 10~20분, 2주 만에 200문장',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.ink,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        '한 묶음 12문장. 새 단어 → 문법 한 장 → 문장 → 플래시카드 → 말하기 차례로 배워요. 둘째 묶음부터는 누적 복습이 맨 위에 옵니다. 처음엔 달성률이 10%여도 괜찮아요 — 5일이면 50% 이상, 한 주 더 복습하면 80%가 됩니다.',
                        style: TextStyle(
                          fontSize: 13.5,
                          color: AppTheme.ink2,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 10),
                      L0Meter(L0Data.rate(_known, all)),
                      const SizedBox(height: 10),
                      Builder(
                        builder: (context) {
                          final seen = [
                            for (var d = 1; d <= L0Data.dayCount(all); d++)
                              if (_days.contains('$d')) ...L0Data.newOf(all, d),
                          ];
                          return SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              key: const ValueKey('l0-review-all'),
                              onPressed: seen.isEmpty
                                  ? null
                                  : () async {
                                      await openFull(
                                        context,
                                        (_) =>
                                            L0ReviewScreen(day: 0, items: seen),
                                      );
                                      _load();
                                    },
                              icon: const Icon(Icons.style_rounded, size: 18),
                              label: Text(
                                seen.isEmpty
                                    ? '복습 — 1묶음을 먼저 열어 보세요'
                                    : '복습 · 플래시카드 ${seen.length}문장',
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                if (L0Data.sits.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  _map(all),
                  const Padding(
                    padding: EdgeInsets.fromLTRB(4, 8, 4, 0),
                    child: Text('장소를 누르면 그곳의 상황이 펼쳐져요', style: TextStyle(fontSize: 12, color: AppTheme.muted)),
                  ),
                ],
                for (var d = 1; d <= L0Data.dayCount(all); d++) ...[
                  if (d == 1)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
                      child: Text(
                        L0Data.sits.isNotEmpty ? '상황 목록으로 보기 · 위에서부터 차례로' : '묶음 목록',
                        style: const TextStyle(
                          color: AppTheme.muted,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  _dayRow(all, d),
                ],
              ],
            ),
    );
  }

  bool _doneDay(int d) => _days.contains('$d') && (d == 1 || _rev.contains('$d'));

  /// 동네 지도 — 장소 핀 = 그곳에서 쓰는 상황 묶음들. 핀 위 숫자 = 끝낸 묶음 수.
  Widget _map(List<L0Item> all) => FutureBuilder<List<MapPlace>>(
        future: MapPlace.load(),
        builder: (context, snap) {
          final days = <String, List<int>>{};
          for (final (i, t) in L0Data.sits.indexed) {
            (days[t.place] ??= []).add(i + 1);
          }
          final places = [for (final p in snap.data ?? const <MapPlace>[]) if (days.containsKey(p.id)) p];
          return PlaceMap(
            key: const ValueKey('l0-map'),
            places: places,
            done: {for (final p in places) p.id: days[p.id]!.where(_doneDay).length},
            onTap: (p) => showModalBottomSheet<void>(
              context: context,
              showDragHandle: true,
              backgroundColor: AppTheme.paper,
              builder: (sheet) => SafeArea(
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(children: [
                        Text(p.emoji, style: const TextStyle(fontSize: 26)),
                        const SizedBox(width: 10),
                        Text('${p.name} · 상황 ${days[p.id]!.length}개',
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppTheme.ink)),
                      ]),
                    ),
                    for (final d in days[p.id]!) _dayRow(all, d, before: () => Navigator.pop(sheet)),
                  ],
                ),
              ),
            ),
          );
        },
      );

  Widget _dayRow(List<L0Item> all, int d, {VoidCallback? before}) {
    final done = _days.contains('$d') && (d == 1 || _rev.contains('$d'));
    final nw = L0Data.newOf(all, d);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: AppTheme.paper,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppTheme.line),
        ),
        child: InkWell(
          key: before == null ? ValueKey('l0-day-$d') : ValueKey('l0-map-day-$d'),
          borderRadius: BorderRadius.circular(12),
          onTap: () async {
            before?.call();
            await openPane(context, (_) => L0DayScreen(day: d));
            _load();
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: done ? _greenBg : AppTheme.card,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: done
                      ? const Icon(Icons.check_rounded, color: _green)
                      : Text(
                          '$d',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: AppTheme.ink,
                            fontSize: 16,
                          ),
                        ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        L0Data.titleOf(all, d),
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.ink,
                        ),
                      ),
                      Text(
                        d == 1
                            ? '새 문장 ${nw.length}개'
                            : '누적 복습 ${L0Data.reviewOf(all, d).length}문장 → 새 문장 ${nw.length}개',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppTheme.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: AppTheme.muted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 하루 화면 — (2일차부터) 누적 복습 상자가 맨 위, 그 아래 새 문장 카드.
class L0DayScreen extends StatefulWidget {
  final int day;
  const L0DayScreen({super.key, required this.day});
  @override
  State<L0DayScreen> createState() => _L0DayScreenState();
}

class _L0DayScreenState extends State<L0DayScreen> {
  List<L0Item>? _all;
  Set<String> _known = {}, _rev = {};
  int _stage = 0; // 0 새 단어 → 1 문법 한 장 → 2 문장
  // ignore: unnecessary_getters_setters
  set stageForTest(int v) => _stage = v;

  @override
  void initState() {
    super.initState();
    _load();
    L0Progress.markDay(widget.day);
    Usage.l0Day(widget.day);
  }

  Future<void> _load() async {
    final all = await L0Data.load();
    final k = await L0Progress.known(), r = await L0Progress.reviewed();
    if (mounted)
      setState(() {
        _all = all;
        _known = k;
        _rev = r;
      });
  }

  @override
  Widget build(BuildContext context) {
    final all = _all, d = widget.day;
    if (all == null)
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final nw = L0Data.newOf(all, d), prev = L0Data.reviewOf(all, d);
    final prevCount = prev.length;
    if (_stage < 2) {
      final dlg = L0Data.asDialogue(nw, d);
      return Scaffold(
        backgroundColor: AppTheme.washed,
        appBar: AppBar(title: Text('${L0Data.titleOf(all, d)} · ${_stage == 0 ? '새 단어' : '문법'}')),
        body: _stage == 0
            ? EpisodeWordIntro(key: const ValueKey('l0-words'), dialogue: dlg, words: () => L0Data.wordsOf(all, d), onDone: () => setState(() => _stage = 1))
            : EpisodeGrammarIntro(key: const ValueKey('l0-grammar'), dialogue: dlg, speak: (l) => speakPhrase(l.vi), nextLabel: '문장 보기', onDone: () => setState(() => _stage = 2)),
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(L0Data.titleOf(all, d))),
      body: CustomScrollView(
        slivers: [
          if (d == 2) const SliverToBoxAdapter(child: L0IntroVideo()),
          if (prev.isNotEmpty)
            SliverToBoxAdapter(
              child: Container(
                key: const ValueKey('l0-review-box'),
                margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _greenBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _green),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Text(
                          '누적 복습',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.ink,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: _green,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: const Text(
                            '필수',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const Spacer(),
                        if (_rev.contains('$d'))
                          const Icon(
                            Icons.check_circle_rounded,
                            color: _green,
                            size: 20,
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      L0Data.message(d),
                      style: const TextStyle(
                        fontSize: 13.5,
                        color: AppTheme.ink,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 10),
                    L0Meter(L0Data.rate(_known, prev)),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        key: const ValueKey('l0-review-start'),
                        style: FilledButton.styleFrom(backgroundColor: _green),
                        onPressed: () async {
                          await openFull(
                            context,
                            (_) => L0ReviewScreen(day: d, items: prev),
                          );
                          _load();
                        },
                        child: Text('지금까지 배운 ${prev.length}문장 다시 말해 보기'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '새 문장 ${nw.length}개 · 누르면 들려요',
                      style: const TextStyle(
                        color: AppTheme.muted,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  OutlinedButton.icon(
                    key: const ValueKey('l0-day-review'),
                    onPressed: () async {
                      await openFull(
                        context,
                        (_) => L0ReviewScreen(day: 0, items: nw),
                      );
                      _load();
                    },
                    icon: const Icon(Icons.style_rounded, size: 18),
                    label: const Text('복습'),
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (_, i) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: L0Card(nw[i], n: prevCount + i + 1),
                ),
                childCount: nw.length,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 문장 카드 — 가로로 긴 꼴(왼쪽 그림, 오른쪽 문장·독음·뜻; 사용자 2026-12-03 「1×1 이 아닌 0.5×2」). 그림이 아직 없으면 옅은 바탕만.
class L0Card extends StatelessWidget {
  final L0Item item;
  final int n;
  const L0Card(this.item, {super.key, required this.n});
  @override
  Widget build(BuildContext context) => Material(
    color: AppTheme.paper,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: const BorderSide(color: AppTheme.line),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: () => speakPhrase(item.vi),
      child: SizedBox(
        height: 108,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(width: 108, child: L0Picture(item.id)),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 8, 10, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(item.vi,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppTheme.ink, height: 1.25)),
                    Text(item.rd,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppTheme.accentInk)),
                    Text(item.ko,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.ink2)),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 8, bottom: 5),
              child: Align(
                alignment: Alignment.bottomRight,
                child: Text('$n', style: TextStyle(fontSize: 10, color: AppTheme.muted.withValues(alpha: 0.6))),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class L0Picture extends StatelessWidget {
  final String id;
  const L0Picture(this.id, {super.key});
  @override
  Widget build(BuildContext context) => FutureBuilder<String?>(
    future: ArtService.instance.phraseUrl(id),
    builder: (_, s) => s.data == null
        ? const ColoredBox(
            color: AppTheme.card,
            child: Center(child: Text('💬', style: TextStyle(fontSize: 34))),
          )
        : Image.network(
            s.data!,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => const ColoredBox(color: AppTheme.card),
          ),
  );
}

/// 누적 복습 — 한국어 뜻(과 그림)을 보고 말해 본 뒤 답을 열고 스스로 고른다. 끝나면 달성률.
class L0ReviewScreen extends StatefulWidget {
  final int day;
  final List<L0Item> items;
  const L0ReviewScreen({super.key, required this.day, required this.items});
  @override
  State<L0ReviewScreen> createState() => _L0ReviewScreenState();
}

class _L0ReviewScreenState extends State<L0ReviewScreen> {
  late final List<L0Item> _q = [...widget.items]..shuffle();
  int _i = 0, _ok = 0;
  List<String> _cheer = const [];
  bool _open = false, _know = false;

  Future<void> _next({bool finish = false}) async {
    await L0Progress.setKnown(_q[_i].id, _know);
    if (_know) _ok++;
    final end = finish || _i + 1 >= _q.length;
    if (end) {
      if (widget.day > 0) await L0Progress.markReviewed(widget.day);
      _cheer = await L0Cheer.record((_ok * 100 / _q.length).round());
    }
    if (!mounted) return;
    setState(() {
      _i = end ? _q.length : _i + 1;
      _open = false;
      _know = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final done = _i >= _q.length;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          done
              ? '${widget.day > 0 ? '누적 복습' : '복습'} 끝'
              : '${widget.day > 0 ? '누적 복습' : '복습'} ${_i + 1} / ${_q.length}',
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: done ? _result() : _card(_q[_i]),
        ),
      ),
    );
  }

  Widget _result() {
    final pct = (_ok * 100 / _q.length).round();
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          '${_q.length}문장 중 $_ok문장을 알아요',
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: AppTheme.ink,
          ),
        ),
        const SizedBox(height: 16),
        L0Meter(pct),
        const SizedBox(height: 14),
        for (final c in _cheer)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: _greenBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              c,
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: AppTheme.ink,
                height: 1.4,
              ),
            ),
          ),
        const SizedBox(height: 8),
        Text(
          L0Data.message(widget.day > 0 ? widget.day : 2),
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 14,
            color: AppTheme.ink2,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 24),
        FilledButton.icon(
          key: const ValueKey('l0-review-speak'),
          icon: const Icon(Icons.mic, size: 18),
          label: const Text('다음: 문장 말하기'),
          onPressed: () => Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (_) => SpeakingTestScreen.lines(
                title: widget.day > 0 ? '${widget.day}묶음 복습' : '자주 쓰는 문장',
                keyId: 'l0_${widget.day}_${widget.items.length}',
                lines: [for (var i = 0; i < widget.items.length; i++) SpeakLine(i + 1, widget.items[i].vi, widget.items[i].rd, widget.items[i].ko)],
                stage: 1,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        OutlinedButton(
          key: const ValueKey('l0-review-done'),
          onPressed: () => Navigator.of(context).pop(),
          child: Text(widget.day > 0 ? '새 문장 보러 가기' : '닫기'),
        ),
      ],
    );
  }

  Widget _card(L0Item x) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      LinearProgressIndicator(
        value: _i / _q.length,
        minHeight: 4,
        color: _green,
        backgroundColor: AppTheme.card,
      ),
      const SizedBox(height: 16),
      Expanded(
        child: Material(
          key: const ValueKey('l0-flashcard'),
          color: AppTheme.paper,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: AppTheme.line),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () {
              setState(() => _open = !_open);
              if (_open) speakPhrase(x.vi);
            },
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 180,
                  height: 180,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: L0Picture(x.id),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  x.ko,
                  key: const ValueKey('l0-q-ko'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.ink,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  '그리스어로 말해 보세요',
                  style: TextStyle(fontSize: 13, color: AppTheme.muted),
                ),
                const SizedBox(height: 18),
                if (_open) ...[
                  Text(
                    x.vi,
                    key: const ValueKey('l0-q-vi'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: _green,
                    ),
                  ),
                  Text(
                    x.rd,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.accentInk,
                    ),
                  ),
                  IconButton(
                    onPressed: () => speakPhrase(x.vi),
                    icon: const Icon(Icons.volume_up_rounded),
                    tooltip: UiLang.tr('다시 듣기'),
                  ),
                ] else
                  const Text(
                    '카드를 누르면 뒤집혀요',
                    style: TextStyle(fontSize: 12, color: AppTheme.muted),
                  ),
              ],
            ),
          ),
        ),
      ),
      const SizedBox(height: 14),
      // 아는 문장만 체크한다 — 체크하지 않은 문장은 그냥 넘어간다(사용자 지시 2026-11-25 「아는 것만 체크하게 하고 달성률 보기 버튼」)
      Row(
        children: [
          Expanded(
            child: FilledButton.icon(
              key: const ValueKey('l0-know'),
              style: FilledButton.styleFrom(
                backgroundColor: _know ? _green : AppTheme.card,
                foregroundColor: _know ? Colors.white : AppTheme.ink,
              ),
              onPressed: () => setState(() => _know = !_know),
              icon: Icon(
                _know ? Icons.check_circle_rounded : Icons.circle_outlined,
                size: 20,
              ),
              label: const Padding(
                padding: EdgeInsets.symmetric(vertical: 6),
                child: Text('아는 문장'),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: OutlinedButton(
              key: const ValueKey('l0-next'),
              onPressed: () => _next(),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text(_i + 1 >= _q.length ? '달성률 보기' : '다음'),
              ),
            ),
          ),
        ],
      ),
      if (_i + 1 < _q.length)
        TextButton(
          key: const ValueKey('l0-rate-now'),
          onPressed: () => _next(finish: true),
          child: const Text('여기까지 하고 달성률 보기'),
        ),
    ],
  );
}

/// 2일차 맨 위의 「누적 복습」 소개 영상. 서버에 파일이 없으면 자리째 숨긴다(빈 칸을 보이지 않게).
class L0IntroVideo extends StatefulWidget {
  const L0IntroVideo({super.key});
  @override
  State<L0IntroVideo> createState() => _L0IntroVideoState();
}

class _L0IntroVideoState extends State<L0IntroVideo> {
  bool _has = false;
  @override
  void initState() {
    super.initState();
    () async {
      try {
        final r = await http
            .head(Uri.parse(L0Data.reviewVideoUrl))
            .timeout(const Duration(seconds: 6));
        if (r.statusCode == 200 && mounted) setState(() => _has = true);
      } catch (_) {}
    }();
  }

  @override
  Widget build(BuildContext context) => !_has
      ? const SizedBox.shrink()
      : const Padding(
          padding: EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: LessonVideo(
            key: ValueKey('l0-intro-video'),
            url: L0Data.reviewVideoUrl,
          ),
        );
}
