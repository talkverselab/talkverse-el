import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../core/app_prefs.dart';
import '../core/speech_service.dart';
import '../core/theme.dart';
import '../services/art_service.dart';
import '../services/content_sync.dart';

/// 절벽 단어 — 회화 빈도 1~2,000위를 절벽구간(R1~R5)별 20어 단원으로, 낱말은 네모 타일로 보여 준다(2026-11-07 공통 개편).
/// 「회화 단어 포함」이면 회화 레마 중 2,000위 밖이고 단어 DB 에 있는 것이 「회화」 구간으로 뒤에 붙는다.
/// 빈도표와 회화 레마 목록은 합치지 않고 화면에서만 잇는다. 자료 = `tools/freq/build_word_freq_vi.py`.
class WordFreqScreen extends StatefulWidget {
  const WordFreqScreen({super.key});

  @override
  State<WordFreqScreen> createState() => _WordFreqScreenState();
}

/// 절벽 v2 절대 기준(누적 55/60/70/80%) 끝 순위, 음절 단위. R5 는 2,000위에서 끊는다.
const kCliffs = [89, 115, 199, 362];
const kWordCap = 2000;
const kCapPct = 97.9;
const kUnit = 20;

const _regionColors = {
  'R1': Color(0xFFE5484D),
  'R2': Color(0xFFF08C2E),
  'R3': Color(0xFFC79A00),
  'R4': AppTheme.langVi,
  'R5': AppTheme.muted,
  'C': AppTheme.accent,
};

String regionOf(int rank) {
  for (var i = 0; i < kCliffs.length; i++) {
    if (rank <= kCliffs[i]) return 'R${i + 1}';
  }
  return 'R5';
}

class _Word {
  final int rank;
  final String word, reading, ko, region;
  const _Word(this.rank, this.word, this.reading, this.ko, this.region);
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
    final j = jsonDecode(await rootBundle.loadString('assets/data/freq/$name.json')) as Map<String, dynamic>;
    return (j['words'] as List).cast<Map<String, dynamic>>();
  }

  Future<void> _load() async {
    final words = [
      for (final w in await _read('freq_vi'))
        _Word(w['rank'] as int, w['word'] as String, w['reading'] as String, w['ko'] as String, regionOf(w['rank'] as int)),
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
      m['R${i + 1}'] = 'R${i + 1} · ${prev + 1}-${kCliffs[i]}';
      prev = kCliffs[i];
    }
    m['R5'] = 'R5 · ${prev + 1}-$kWordCap';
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
            Text('회화 빈도 2,000위 · 20어 단원 · 탭하면 발음', style: TextStyle(color: AppTheme.muted, fontSize: 10.5)),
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
                      return _Unit(index: i + 1, words: shown.sublist(i * kUnit, end));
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
    final cols = (MediaQuery.sizeOf(context).width / 112).floor().clamp(3, 8);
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
                child: Text(conv ? '회화' : a.region,
                    style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800)),
              ),
            ]),
          ),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: cols, mainAxisSpacing: 6, crossAxisSpacing: 6),
            itemCount: words.length,
            itemBuilder: (context, i) => _Tile(w: words[i]),
          ),
        ],
      ),
    );
  }
}

/// 네모 타일: 순위·독음 / 그림(있으면) / 낱말 / 뜻 한 줄. 탭하면 발음.
class _Tile extends StatelessWidget {
  final _Word w;
  const _Tile({required this.w});

  @override
  Widget build(BuildContext context) {
    final color = _regionColors[w.region] ?? AppTheme.ink;
    return GestureDetector(
      onTap: () => SpeechService.instance.speak(w.word),
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: AppTheme.paper,
          border: Border.all(color: AppTheme.line),
          borderRadius: BorderRadius.circular(AppTheme.rMd),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(children: [
              Text(w.region == 'C' ? '회화' : '#${w.rank}',
                  style: TextStyle(fontSize: 9, color: color, fontWeight: FontWeight.w800)),
              const Spacer(),
              Flexible(
                child: ValueListenableBuilder<bool>(
                  valueListenable: AppPrefs.showRead,
                  builder: (context, on, _) => Text(on ? w.reading : '',
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 9, color: AppTheme.muted)),
                ),
              ),
            ]),
            Expanded(
              child: FutureBuilder<String?>(
                future: ArtService.instance.urlFor(w.word),
                builder: (context, s) => s.data == null
                    ? const SizedBox.shrink()
                    : Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Image(
                            image: artProvider(s.data!),
                            fit: BoxFit.contain,
                            errorBuilder: (_, _, _) => const SizedBox.shrink()),
                      ),
              ),
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(w.word, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppTheme.ink)),
            ),
            if (w.ko.isNotEmpty)
              Text(w.ko,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 10, color: AppTheme.muted)),
          ],
        ),
      ),
    );
  }
}
