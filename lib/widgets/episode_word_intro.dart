import 'dart:convert';

import 'package:flutter/material.dart' hide Text;
import '../core/tr_text.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/speech_service.dart';
import '../core/theme.dart';
import '../data/models/dialogue.dart';
import '../services/art_service.dart';
import '../services/script_sync.dart';

/// 회화 앞의 「새 단어」 — 이 편에 나오는 새 낱말을 한 칸씩 보여 주고 소리를 자동으로 들려준다(사용자 지시 2026-12-02
/// 「모든 회화전에 회화에 나오는 새단어들은 한칸씩 보여주고 음성도 자동으로 나오게 … 음성은 끌 수 있음」).
/// 새 낱말 = 편의 내용어 가운데 L0(자주 쓰는 문장으로 이미 배우는 1~120위)가 아닌 것. 뜻이 없는 낱말은 건너뛴다.
class EpisodeWordIntro extends StatefulWidget {
  final Dialogue dialogue;
  final VoidCallback onDone;
  /// 회화가 아닌 곳(L0 문장 묶음)은 낱말을 직접 넘긴다.
  final Future<List<WordArt>> Function()? words;
  const EpisodeWordIntro({super.key, required this.dialogue, required this.onDone, this.words});

  static const _soundKey = 'word_intro_sound';
  static const l0End = 41; // 그리스어 L0 끝 순위
  static Map<String, int>? _rank;

  /// 절벽 낱말 순위(낱말 → 순위). 서버 원고가 새것이면 그것을 쓴다.
  static Future<Map<String, int>> ranks() async {
    if (_rank != null) return _rank!;
    final m = <String, int>{};
    try {
      final j = jsonDecode(await ScriptSync.instance.load('cliff/words_el.json')) as Map<String, dynamic>;
      for (final w in (j['words'] as List).cast<Map<String, dynamic>>()) {
        m[(w['word'] as String).toLowerCase()] = w['rank'] as int;
      }
    } catch (_) {}
    return _rank = m;
  }

  static Map<String, WordArt>? _cliff;

  /// 절벽 낱말 전체(낱말 → 뜻·독음) — 회화의 「누적 단어 포함」이 쓴다.
  static Future<Map<String, WordArt>> cliffWords() async {
    if (_cliff != null) return _cliff!;
    final m = <String, WordArt>{};
    try {
      final j = jsonDecode(await ScriptSync.instance.load('cliff/words_el.json')) as Map<String, dynamic>;
      for (final w in (j['words'] as List).cast<Map<String, dynamic>>()) {
        final ko = w['ko'] as String? ?? '';
        if (ko.isEmpty || w['excluded'] == true) continue;
        final k = (w['word'] as String).toLowerCase();
        m[k] = WordArt(k, ko, w['reading'] as String? ?? '', null);
      }
    } catch (_) {}
    return _cliff = m;
  }

  /// 이 편의 새 낱말(나오는 차례, 겹침 없이).
  static Future<List<WordArt>> wordsOf(Dialogue d) async {
    final rank = await ranks();
    final seen = <String>{};
    final out = <WordArt>[];
    for (final line in d.lines) {
      for (final l in line.lemmas) {
        final base = l.base.toLowerCase();
        if (base.isEmpty || !seen.add(base) || (rank[base] ?? 99999) <= l0End) continue;
        final w = await ArtService.instance.word(base);
        if (w == null || w.ko.isEmpty) continue;
        out.add(WordArt(base, w.ko, w.reading.isNotEmpty ? w.reading : l.read, w.url));
      }
    }
    return out;
  }

  @override
  State<EpisodeWordIntro> createState() => _EpisodeWordIntroState();
}

class _EpisodeWordIntroState extends State<EpisodeWordIntro> {
  List<WordArt>? _words;
  final _page = PageController();
  int _i = 0;
  bool _sound = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    final words = widget.words != null ? await widget.words!() : await EpisodeWordIntro.wordsOf(widget.dialogue);
    if (!mounted) return;
    if (words.isEmpty) {
      widget.onDone();
      return;
    }
    setState(() {
      _sound = p.getBool(EpisodeWordIntro._soundKey) ?? true;
      _words = words;
    });
    _say(0);
  }

  void _say(int i) {
    final w = _words;
    if (_sound && w != null && i < w.length) SpeechService.instance.speak(w[i].word);
  }

  Future<void> _toggleSound() async {
    setState(() => _sound = !_sound);
    (await SharedPreferences.getInstance()).setBool(EpisodeWordIntro._soundKey, _sound);
    if (_sound) {
      _say(_i);
    } else {
      SpeechService.instance.stop();
    }
  }

  void _next() {
    final n = _words!.length;
    if (_i >= n - 1) {
      _finish();
    } else {
      _page.nextPage(duration: const Duration(milliseconds: 220), curve: Curves.easeOut);
    }
  }

  void _finish() {
    SpeechService.instance.stop();
    widget.onDone();
  }

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final words = _words;
    if (words == null) return const Center(child: CircularProgressIndicator(color: AppTheme.accent));
    final last = _i >= words.length - 1;
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(18, 10, 10, 0),
        child: Row(children: [
          Text('새 단어 ${_i + 1} / ${words.length}',
              key: const ValueKey('word-intro-count'), style: const TextStyle(color: AppTheme.ink, fontSize: 14, fontWeight: FontWeight.w800)),
          const Spacer(),
          IconButton(
            key: const ValueKey('word-intro-sound'),
            tooltip: _sound ? '소리 끄기' : '소리 켜기',
            onPressed: _toggleSound,
            icon: Icon(_sound ? Icons.volume_up_rounded : Icons.volume_off_rounded, color: _sound ? AppTheme.accent : AppTheme.muted),
          ),
          TextButton(
            key: const ValueKey('word-intro-skip'),
            onPressed: _finish,
            child: const Text('건너뛰기', style: TextStyle(color: AppTheme.muted, fontWeight: FontWeight.w700)),
          ),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(18, 2, 18, 0),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: LinearProgressIndicator(
              value: (_i + 1) / words.length, minHeight: 5, backgroundColor: AppTheme.line, color: AppTheme.langVi),
        ),
      ),
      Expanded(
        child: PageView.builder(
          controller: _page,
          itemCount: words.length,
          onPageChanged: (i) {
            setState(() => _i = i);
            _say(i);
          },
          itemBuilder: (context, i) => _WordCard(words[i], onTap: () => SpeechService.instance.speak(words[i].word)),
        ),
      ),
      Padding(
        padding: EdgeInsets.fromLTRB(18, 0, 18, 16 + MediaQuery.paddingOf(context).bottom),
        child: SizedBox(
          width: double.infinity,
          height: 50,
          child: FilledButton(
            key: const ValueKey('word-intro-next'),
            onPressed: _next,
            style: FilledButton.styleFrom(backgroundColor: AppTheme.ink, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.rMd))),
            child: Text(last ? '회화 시작' : '다음', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
          ),
        ),
      ),
    ]);
  }
}

class _WordCard extends StatelessWidget {
  final WordArt w;
  final VoidCallback onTap;
  const _WordCard(this.w, {required this.onTap});

  @override
  Widget build(BuildContext context) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          child: GestureDetector(
            onTap: onTap,
            child: Container(
              constraints: const BoxConstraints(maxWidth: 420),
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
              decoration: BoxDecoration(
                color: AppTheme.paper,
                border: Border.all(color: AppTheme.line),
                borderRadius: BorderRadius.circular(AppTheme.rLg),
              ),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                if (w.url != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(AppTheme.rMd),
                    child: Image.network(w.url!, height: 190, fit: BoxFit.contain, errorBuilder: (_, _, _) => const SizedBox.shrink()),
                  ),
                if (w.url != null) const SizedBox(height: 16),
                Text(w.word, textAlign: TextAlign.center, style: const TextStyle(color: AppTheme.ink, fontSize: 34, fontWeight: FontWeight.w800, height: 1.2)),
                if (w.reading.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(w.reading, textAlign: TextAlign.center, style: const TextStyle(color: AppTheme.accentInk, fontSize: 16, fontWeight: FontWeight.w700)),
                ],
                const SizedBox(height: 12),
                Text(w.ko, textAlign: TextAlign.center, style: const TextStyle(color: AppTheme.ink2, fontSize: 18, fontWeight: FontWeight.w700, height: 1.35)),
                const SizedBox(height: 14),
                const Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.touch_app_rounded, size: 14, color: AppTheme.muted),
                  SizedBox(width: 4),
                  Text('누르면 다시 들려줘요', style: TextStyle(color: AppTheme.muted, fontSize: 11.5)),
                ]),
              ]),
            ),
          ),
        ),
      );
}
