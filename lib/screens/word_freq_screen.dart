import 'word_flashcard_screen.dart';
import 'dart:convert';

import 'package:flutter/material.dart';

import '../core/app_prefs.dart';
import '../core/speech_service.dart';
import '../services/script_sync.dart';
import '../core/theme.dart';
import '../services/art_service.dart';
import '../widgets/abstract_glyph.dart';
import '../services/content_sync.dart';
import '../core/embed_env.dart';

/// 절벽 단어 — 자주 쓰는 낱말 1~2,888위를 절벽구간(L0A·L0B·L1~L4, 내부 키 R1~R6)별 20어 단원으로, 낱말은 네모 타일로 보여 준다(2026-11-07 공통 개편).
/// 「회화 단어 포함」이면 회화 레마 중 2,000위 밖이고 단어 DB 에 있는 것이 「회화」 구간으로 뒤에 붙는다.
/// 빈도표와 회화 레마 목록은 합치지 않고 화면에서만 잇는다. 자료 = `tools/freq/build_word_freq_vi.py`.
class WordFreqScreen extends StatefulWidget {
  const WordFreqScreen({super.key});

  @override
  State<WordFreqScreen> createState() => _WordFreqScreenState();
}

/// 절벽구간 끝 순위(2026-12-02 확정, 낱말 단위): L0A 93 · L0B 120 · L1 525 · L2 879 · L3 1,688 · L4 2,888(학습 범위 끝).
/// 자료 = assets/data/cliff/(tools/freq/build_cliff_app_vi.py, 서버 원고로도 받는다).
const kCliffs = [93, 120, 525, 879, 1688];
const kWordCap = 2888;
const kCapPct = 95.9;
const kUnit = 20;

const _regionColors = {
  'R1': Color(0xFFE5484D),
  'R2': Color(0xFFF08C2E),
  'R3': Color(0xFFC79A00),
  'R4': AppTheme.langVi,
  'R5': Color(0xFF3B82C4),
  'R6': Color(0xFF7A55B8),
  'C': AppTheme.accent,
};

/// 화면 이름: 내부 키 R1~R6 → L0A·L0B·L1·L2·L3·L4.
const kCliffNames = ['L0A', 'L0B', 'L1', 'L2', 'L3', 'L4'];
String cliffLabel(String region) => region.startsWith('R') ? kCliffNames[int.parse(region.substring(1)) - 1] : region;

String regionOf(int rank) {
  for (var i = 0; i < kCliffs.length; i++) {
    if (rank <= kCliffs[i]) return 'R${i + 1}';
  }
  return 'R${kCliffs.length + 1}';
}

class _Word {
  final int rank;
  final String word, reading, ko, region;
  final bool excluded; // 가르치지 않는 낱말(영어 표기·이름 등) — 지우지 않고 까닭을 적어 보여 준다
  const _Word(this.rank, this.word, this.reading, this.ko, this.region, {this.excluded = false});
}

class _WordFreqScreenState extends State<WordFreqScreen> {
  List<_Word> _words = const [], _conv = const [];
  bool _loading = true, _withConv = false;
  String _filter = 'ALL';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<List<Map<String, dynamic>>> _read(String name) async {
    final j = jsonDecode(await loadAssetString('assets/data/freq/$name.json')) as Map<String, dynamic>;
    return (j['words'] as List).cast<Map<String, dynamic>>();
  }

  Future<void> _load() async {
    final cliff = ((jsonDecode(await ScriptSync.instance.load('cliff/words_vi.json')) as Map<String, dynamic>)['words'] as List).cast<Map<String, dynamic>>();
    final words = [
      for (final w in cliff)
        _Word(w['rank'] as int, w['word'] as String, w['reading'] as String? ?? '', w['x'] == null ? (w['ko'] as String? ?? '') : '제외 · ${w['x']}',
            regionOf(w['rank'] as int), excluded: w['x'] != null),
    ];
    final raw = await _read('conv_words_vi');
    final conv = [
      for (var i = 0; i < raw.length; i++)
        _Word(i + 1, raw[i]['word'] as String, raw[i]['reading'] as String, raw[i]['ko'] as String, 'C'),
    ];
    if (!mounted) return;
    setState(() {
      _words = words;
      _conv = conv;
      _loading = false;
    });
  }

  Map<String, String> get _chips {
    var prev = 0;
    final m = <String, String>{'ALL': '전체'};
    for (var i = 0; i < kCliffs.length; i++) {
      m['R${i + 1}'] = '${kCliffNames[i]} · ${prev + 1}-${kCliffs[i]}';
      prev = kCliffs[i];
    }
    m['R${kCliffs.length + 1}'] = '${kCliffNames[kCliffs.length]} · ${prev + 1}-$kWordCap';
    if (_withConv) m['C'] = '회화';
    return m;
  }

  void _mode(bool conv) => setState(() {
        _withConv = conv;
        if (!conv && _filter == 'C') _filter = 'ALL';
      });

  @override
  Widget build(BuildContext context) {
    final pool = _withConv ? [..._words, ..._conv] : _words;
    final shown = _filter == 'ALL' ? pool : pool.where((w) => w.region == _filter).toList();
    final chips = _chips;
    return Scaffold(
      backgroundColor: AppTheme.washed,
      appBar: AppBar(
        backgroundColor: AppTheme.washed,
        foregroundColor: AppTheme.ink,
        elevation: 0,
        actions: [
          ValueListenableBuilder<bool>(
            valueListenable: AppPrefs.showRead,
            builder: (context, on, _) => TextButton(
              onPressed: AppPrefs.toggleShowRead,
              child: Text('독음', style: TextStyle(color: on ? AppTheme.accent : AppTheme.muted, fontWeight: FontWeight.w700)),
            ),
          ),
        ],
        title: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('절벽 단어', style: TextStyle(color: AppTheme.ink, fontSize: 16, fontWeight: FontWeight.w800)),
            SizedBox(height: 2),
            Text('자주 쓰는 낱말 2,888개 · 20어 묶음 · 묶음마다 플래시카드', style: TextStyle(color: AppTheme.muted, fontSize: 10.5)),
          ],
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.accent))
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
                  child: Row(children: [
                    _ModeButton(label: '절벽구간 단어만', selected: !_withConv, onTap: () => _mode(false)),
                    const SizedBox(width: 8),
                    _ModeButton(label: '회화 단어 포함 (+${_conv.length})', selected: _withConv, onTap: () => _mode(true)),
                  ]),
                ),
                SizedBox(
                  height: 32,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    children: [
                      for (final e in chips.entries)
                        _Chip(
                          label: e.value,
                          color: _regionColors[e.key] ?? AppTheme.ink,
                          selected: _filter == e.key,
                          onTap: () => setState(() => _filter = e.key),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Expanded(
                  child: ListView.builder(
                    padding: EdgeInsets.fromLTRB(12, 4, 12, 16 + MediaQuery.paddingOf(context).bottom),
                    itemCount: (shown.length + kUnit - 1) ~/ kUnit,
                    itemBuilder: (context, i) {
                      final end = (i * kUnit + kUnit).clamp(0, shown.length);
                      return _UnitRow(index: i + 1, words: shown.sublist(i * kUnit, end));
                    },
                  ),
                ),
              ],
            ),
    );
  }
}

class _ModeButton extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _ModeButton({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) => Expanded(
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 9),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? AppTheme.ink : AppTheme.paper,
              border: Border.all(color: selected ? AppTheme.ink : AppTheme.line),
              borderRadius: BorderRadius.circular(AppTheme.rMd),
            ),
            child: Text(label,
                style: TextStyle(
                    color: selected ? AppTheme.washed : AppTheme.ink, fontSize: 12.5, fontWeight: FontWeight.w700)),
          ),
        ),
      );
}

class _Chip extends StatelessWidget {
  final String label;
  final Color color;
  final bool selected;
  final VoidCallback onTap;
  const _Chip({required this.label, required this.color, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: selected ? color : AppTheme.paper,
              border: Border.all(color: color, width: selected ? 1.5 : 0.8),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(label,
                style: TextStyle(color: selected ? Colors.white : color, fontSize: 12, fontWeight: FontWeight.w700)),
          ),
        ),
      );
}

/// 묶음 목록의 한 줄 — 누르면 그 묶음(20어) 화면으로.
class _UnitRow extends StatelessWidget {
  final int index;
  final List<_Word> words;
  const _UnitRow({required this.index, required this.words});

  @override
  Widget build(BuildContext context) {
    final a = words.first, b = words.last;
    final conv = a.region == 'C';
    final color = _regionColors[a.region] ?? AppTheme.ink;
    final teach = words.where((w) => !w.excluded).toList();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: AppTheme.paper,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: AppTheme.line)),
        child: ListTile(
          key: ValueKey('cliff-unit-$index'),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          leading: Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(10)),
            child: Text('$index', style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w900)),
          ),
          title: Text('$index묶음 · ${conv ? '회화' : cliffLabel(a.region)} #${a.rank}-${b.rank}', style: const TextStyle(color: AppTheme.ink, fontSize: 14.5, fontWeight: FontWeight.w800)),
          subtitle: Text(teach.take(6).map((w) => w.word).join(' · '), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppTheme.ink2, fontSize: 12.5)),
          trailing: const Icon(Icons.chevron_right, color: AppTheme.muted),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => _UnitScreen(index: index, words: words))),
        ),
      ),
    );
  }
}

/// 한 묶음(20어) 화면 — 낱말 격자, 아래에 플래시카드.
class _UnitScreen extends StatelessWidget {
  final int index;
  final List<_Word> words;
  const _UnitScreen({required this.index, required this.words});

  @override
  Widget build(BuildContext context) {
    final teach = words.where((w) => !w.excluded).toList();
    return Scaffold(
      backgroundColor: AppTheme.washed,
      appBar: AppBar(backgroundColor: AppTheme.washed, foregroundColor: AppTheme.ink, elevation: 0, title: Text('$index묶음', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800))),
      body: ListView(padding: const EdgeInsets.fromLTRB(12, 4, 12, 12), children: [_Unit(index: index, words: words)]),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
          child: SizedBox(
            height: 50,
            child: FilledButton.icon(
              key: const ValueKey('cliff-flash'),
              icon: const Icon(Icons.style, size: 18),
              label: Text('플래시카드 ${teach.length}낱말'),
              onPressed: teach.isEmpty
                  ? null
                  : () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => WordFlashcardScreen(title: '$index묶음 플래시카드', achId: '$index', cards: [for (final w in teach) WordCard(w.word, w.reading, w.ko)]),
                        ),
                      ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 한 단원 = 20어. 머리줄 + 네모 타일 격자.
class _Unit extends StatelessWidget {
  final int index;
  final List<_Word> words;
  const _Unit({required this.index, required this.words});

  @override
  Widget build(BuildContext context) {
    final a = words.first, b = words.last;
    final conv = a.region == 'C';
    final color = _regionColors[a.region] ?? AppTheme.ink;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(2, 6, 2, 6),
            child: Row(children: [
              Text('$index단원', style: const TextStyle(color: AppTheme.ink, fontSize: 14, fontWeight: FontWeight.w800)),
              const SizedBox(width: 8),
              Text(conv ? '회화 ${a.rank}-${b.rank}' : '#${a.rank}-${b.rank}',
                  style: const TextStyle(color: AppTheme.muted, fontSize: 11)),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(AppTheme.rSm)),
                child: Text(conv ? '회화' : cliffLabel(a.region),
                    style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800)),
              ),
            ]),
          ),
          _CardGrid(words: words),
        ],
      ),
    );
  }
}

/// 단어 카드 묶음(일본어앱 단어장과 같은 꼴, 사용자 지시 2026-11-25 「그림을 더 크게」) —
/// 그림 있는 낱말은 큰 그림 카드 격자, 그림 없는 낱말은 그 아래 낮은 카드 격자(큰 빈칸을 남기지 않는다).
class _CardGrid extends StatefulWidget {
  final List<_Word> words;
  const _CardGrid({required this.words});

  static const picGrid = SliverGridDelegateWithMaxCrossAxisExtent(
      maxCrossAxisExtent: 210, mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: 0.74);
  static const plainGrid = SliverGridDelegateWithMaxCrossAxisExtent(
      maxCrossAxisExtent: 210, mainAxisSpacing: 8, crossAxisSpacing: 10, mainAxisExtent: 80);

  @override
  State<_CardGrid> createState() => _CardGridState();
}

class _CardGridState extends State<_CardGrid> {
  List<String?>? _urls;
  int _gen = 0;

  @override
  void initState() {
    super.initState();
    _resolve();
  }

  @override
  void didUpdateWidget(_CardGrid old) {
    super.didUpdateWidget(old);
    final same = old.words.length == widget.words.length &&
        [for (var i = 0; i < old.words.length; i++) old.words[i].word == widget.words[i].word].every((x) => x);
    if (!same) _resolve();
  }

  Future<void> _resolve() async {
    final gen = ++_gen;
    await AbstractGlyphs.instance.ensureLoaded();
    final urls = await Future.wait(widget.words.map((w) => ArtService.instance.urlFor(w.word)));
    if (mounted && gen == _gen) setState(() => _urls = urls);
  }

  @override
  Widget build(BuildContext context) {
    final urls = _urls, words = widget.words;
    if (urls == null || urls.length != words.length) return const SizedBox(height: 74);
    // 그림이 없어도 선·화살표 도식이 있는 추상어는 그림 카드로
    bool big(int i) => urls[i] != null || AbstractGlyphs.instance.has(words[i].word);
    final pic = [for (var i = 0; i < words.length; i++) if (big(i)) i];
    final plain = [for (var i = 0; i < words.length; i++) if (!big(i)) i];
    return Column(mainAxisSize: MainAxisSize.min, children: [
      if (pic.isNotEmpty)
        GridView.builder(
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: _CardGrid.picGrid,
          itemCount: pic.length,
          itemBuilder: (context, i) => _Tile(w: words[pic[i]], url: urls[pic[i]]),
        ),
      if (pic.isNotEmpty && plain.isNotEmpty) const SizedBox(height: 10),
      if (plain.isNotEmpty)
        GridView.builder(
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: _CardGrid.plainGrid,
          itemCount: plain.length,
          itemBuilder: (context, i) => _Tile(w: words[plain[i]], url: null),
        ),
    ]);
  }
}

/// 단어 카드: 그림이 있으면 위에 큰 그림(순위 배지) + 아래 낱말·독음·뜻, 없으면 낮은 카드. 탭하면 발음.
class _Tile extends StatelessWidget {
  final _Word w;
  final String? url;
  const _Tile({required this.w, required this.url});

  @override
  Widget build(BuildContext context) {
    final color = _regionColors[w.region] ?? AppTheme.ink;
    // 순위 번호는 오른쪽 아래에 옅게(사용자 지시 2026-11-25 — 번호보다 낱말·독음이 먼저 보이게)
    final badge = Text(w.region == 'C' ? '회화' : '#${w.rank}',
        style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w700, color: color.withValues(alpha: 0.45)));
    final reading = ValueListenableBuilder<bool>(
      valueListenable: AppPrefs.showRead,
      builder: (context, on, _) => on && w.reading.isNotEmpty
          ? Text(w.reading,
              maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppTheme.accentInk))
          : const SizedBox.shrink(),
    );
    Widget word(double size) => FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(w.word, style: TextStyle(fontSize: size, fontWeight: FontWeight.w800, color: w.excluded ? AppTheme.muted : AppTheme.ink)),
        );
    final gloss = Text(w.ko,
        maxLines: url == null && !AbstractGlyphs.instance.has(w.word) ? 1 : 2,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(fontSize: w.excluded ? 11.5 : 13, fontWeight: FontWeight.w700, color: w.excluded ? AppTheme.muted : AppTheme.ink2, height: 1.3));
    // 추상어는 점토 그림이 연결돼 있어도 선·화살표 도식을 먼저 쓴다(사용자 지시 2026-11-25)
    final glyph = AbstractGlyphs.instance.of(w.word);
    final u = glyph == null ? url : null;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppTheme.paper,
        border: Border.all(color: AppTheme.line),
        borderRadius: BorderRadius.circular(AppTheme.rLg),
        boxShadow: AppTheme.shadow,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => SpeechService.instance.speak(w.word),
          child: u == null && glyph == null
              ? Padding(
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                  child: Row(children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                        word(19),
                        reading,
                        gloss,
                      ]),
                    ),
                    const SizedBox(width: 6),
                    Align(alignment: Alignment.bottomRight, child: badge),
                  ]),
                )
              : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Expanded(
                    child: Stack(fit: StackFit.expand, children: [
                      if (u == null)
                        AbstractGlyph(shapes: glyph!)
                      else
                        Image(
                          image: artProvider(u),
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Container(color: AppTheme.card, alignment: Alignment.center, child: word(30)),
                        ),
                    ]),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(10, 7, 10, 7),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                      word(19),
                      reading,
                      const SizedBox(height: 2),
                      Row(crossAxisAlignment: CrossAxisAlignment.end, children: [Expanded(child: gloss), const SizedBox(width: 4), badge]),
                    ]),
                  ),
                ]),
        ),
      ),
    );
  }
}
