import 'dart:convert';

import 'package:flutter/material.dart' hide Text;
import '../core/tr_text.dart';

import '../core/embed_env.dart';
import '../core/platform.dart';
import '../core/theme.dart';
import '../data/models/dialogue.dart';
import '../services/dialogue_audio.dart';

class GrammarPoint {
  final String id, title, ko;
  final List<String> words;
  final bool end;
  const GrammarPoint(this.id, this.title, this.ko, this.words, this.end);
}

/// 그 편에서 뽑은 문법 사항 하나 + 그 말이 든 대사.
class GrammarHit {
  final GrammarPoint point;
  final DialogueLine line;
  final String word;
  final int count;
  const GrammarHit(this.point, this.line, this.word, this.count);
}

/// 회화 앞의 「문법 한 장」(사용자 2026-12-02 「단어 - 문법설명 한장 - 회화」) — 이 편 대사에 나오는 문법 사항을 짧게 보여 준다.
/// 많이 나오는 것부터 [max]개. 같은 사항이 편마다 되풀이해 나오는 것이 뜻한 바다.
class EpisodeGrammarIntro extends StatefulWidget {
  final Dialogue dialogue;
  final VoidCallback onDone;
  /// 예문을 읽는 법 — 없으면 회화 음성([speakLine]).
  final void Function(DialogueLine line)? speak;
  final String nextLabel;
  const EpisodeGrammarIntro({super.key, required this.dialogue, required this.onDone, this.speak, this.nextLabel = '회화 보기'});

  static const max = 5;
  static List<GrammarPoint>? _points;
  static String note = '';

  static Future<List<GrammarPoint>> points() async {
    if (_points != null) return _points!;
    final j = jsonDecode(await loadAssetString('assets/data/grammar/points_el.json')) as Map<String, dynamic>;
    note = j['note'] as String? ?? '';
    return _points = [
      for (final p in (j['points'] as List).cast<Map<String, dynamic>>())
        GrammarPoint(p['id'] as String, p['title'] as String, p['ko'] as String, (p['words'] as List).cast<String>(), p['end'] == true),
    ];
  }

  static final _clause = RegExp(r'[.!?…,;:·]+');
  static final _tok = RegExp(r'[\p{L}\p{M}]+', unicode: true);
  static const _voc = <String>{}; // 그리스어: 문장 끝 부름말 예외 없음

  /// 이 편의 문법 사항 — 나온 횟수가 많은 것부터, 같으면 표의 차례대로.
  static List<GrammarHit> hitsOf(Dialogue d, List<GrammarPoint> points) {
    final hits = <GrammarHit>[];
    for (final p in points) {
      DialogueLine? first;
      String word = '';
      var n = 0;
      for (final line in d.lines) {
        for (final c in line.viText.toLowerCase().split(_clause)) {
          final t = [for (final m in _tok.allMatches(c)) m.group(0)!];
          if (t.isEmpty) continue;
          // 마디 끝 = 마지막 낱말, 또는 호칭 하나를 뺀 마지막 낱말
          final ends = {t.last, if (t.length > 1 && _voc.contains(t.last)) t[t.length - 2]};
          final found = p.end ? p.words.where(ends.contains) : p.words.where((w) => p.id == 'khong_neg' ? t.sublist(0, t.length - 1).contains(w) : t.contains(w));
          if (found.isEmpty) continue;
          n++;
          if (first == null) {
            first = line;
            word = found.first;
          }
        }
      }
      if (first != null) hits.add(GrammarHit(p, first, word, n));
    }
    final order = {for (var i = 0; i < points.length; i++) points[i].id: i};
    hits.sort((a, b) => a.count != b.count ? b.count.compareTo(a.count) : order[a.point.id]!.compareTo(order[b.point.id]!));
    return hits.take(max).toList();
  }

  @override
  State<EpisodeGrammarIntro> createState() => _EpisodeGrammarIntroState();
}

class _EpisodeGrammarIntroState extends State<EpisodeGrammarIntro> {
  List<GrammarHit>? _hits;

  @override
  void initState() {
    super.initState();
    EpisodeGrammarIntro.points().then((p) {
      if (!mounted) return;
      final h = EpisodeGrammarIntro.hitsOf(widget.dialogue, p);
      if (h.isEmpty) return widget.onDone();
      setState(() => _hits = h);
    }).catchError((_) {
      if (mounted) widget.onDone();
    });
  }

  @override
  Widget build(BuildContext context) {
    final hits = _hits;
    if (hits == null) return const Center(child: CircularProgressIndicator());
    return Column(children: [
      Expanded(
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 14, 16, 8), children: [
          const Text('이 회화의 문법', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppTheme.ink)),
          const SizedBox(height: 10),
          for (final h in hits)
            Container(
              key: ValueKey('grammar-${h.point.id}'),
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: AppTheme.paper, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppTheme.line)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(h.point.title, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, color: AppTheme.accentInk)),
                const SizedBox(height: 4),
                Text(h.point.ko, style: const TextStyle(fontSize: 13.5, height: 1.5, color: AppTheme.ink2)),
                const SizedBox(height: 8),
                InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => widget.speak != null ? widget.speak!(h.line) : speakLine(h.line),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(color: AppTheme.card, borderRadius: BorderRadius.circular(10)),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Padding(padding: EdgeInsets.only(top: 2, right: 6), child: Icon(Icons.volume_up, size: 16, color: AppTheme.accent)),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          _marked(h.line.viText, h.word),
                          Text(h.line.koText, style: const TextStyle(fontSize: 12.5, color: AppTheme.muted)),
                        ]),
                      ),
                    ]),
                  ),
                ),
              ]),
            ),
          if (EpisodeGrammarIntro.note.isNotEmpty)
            Container(
              key: const ValueKey('grammar-note'),
              margin: const EdgeInsets.only(top: 4),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: const Color(0xFFFFF3C4), borderRadius: BorderRadius.circular(12)),
              child: Text(EpisodeGrammarIntro.note, style: const TextStyle(fontSize: 13.5, height: 1.55, fontWeight: FontWeight.w700, color: AppTheme.ink)),
            ),
        ]),
      ),
      Padding(
        padding: EdgeInsets.fromLTRB(16, 6, 16, 12 + bottomInset(context)),
        child: SizedBox(
          width: double.infinity,
          height: 50,
          child: FilledButton(key: const ValueKey('grammar-next'), onPressed: widget.onDone, child: Text(widget.nextLabel, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800))),
        ),
      ),
    ]);
  }

  /// 예문에서 그 말만 굵게·색으로.
  Widget _marked(String vi, String word) {
    const base = TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.ink, height: 1.4);
    final i = RegExp('(?<![\\p{L}\\p{M}])${RegExp.escape(word)}(?![\\p{L}\\p{M}])', unicode: true, caseSensitive: false).firstMatch(vi);
    if (i == null) return Text(vi, style: base);
    return Text.rich(TextSpan(style: base, children: [
      TextSpan(text: vi.substring(0, i.start)),
      TextSpan(text: vi.substring(i.start, i.end), style: const TextStyle(color: AppTheme.accent, fontWeight: FontWeight.w900, backgroundColor: Color(0x22635BFF))),
      TextSpan(text: vi.substring(i.end)),
    ]));
  }
}
