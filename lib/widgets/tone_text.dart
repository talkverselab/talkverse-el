import 'package:flutter/material.dart' hide Text;
import '../core/tr_text.dart';

import '../core/app_prefs.dart';
import '../core/speech_service.dart';
import '../core/theme.dart';
import '../data/models/alphabet.dart';
import '../data/models/dialogue.dart';
import '../data/repositories/alphabet_repository.dart';
import '../services/art_service.dart';
import 'episode_word_intro.dart' show EpisodeWordIntro;
import 'lemma_chips.dart' show showWordSheet;

/// 베트남어 문장에서 **성조가 붙은 글자·특수 글자(ă â đ ê ô ơ ư)** 를 탭하면 작은 팝업으로 성조 이름·설명이 뜬다
/// — Grok UX 시안 01 「성조 팝업」(일본어앱 한자 팝업 자리). 데이터는 `el_alphabet.json` 의 tones·letters 를 그대로 쓴다.
/// [lemmas] 를 주면 문장을 레마 단위로 쪼갠다: 탭 = 단어창, 길게 누름 = 성조 팝업(2026-11-07 공통 개편 §6).
/// 단어장에 없는 레마는 탭해도 성조 팝업이 뜬다.
class ToneText extends StatelessWidget {
  final String text;
  final TextStyle style;
  final TextAlign textAlign;
  final int? maxLines;
  final List<Lemma> lemmas;
  const ToneText({super.key, required this.text, required this.style, this.textAlign = TextAlign.start, this.maxLines, this.lemmas = const []});

  // 성조 부호(결합) → tones[].name
  static const _marks = {'̀': 'huyền', '́': 'sắc', '̉': 'hỏi', '̃': 'ngã', '̣': 'nặng'};
  static const _special = {'ă', 'â', 'đ', 'ê', 'ô', 'ơ', 'ư'};

  /// 글자 하나(NFC)를 분해해 성조 이름을 찾는다. 성조 없으면 null.
  static String? toneOf(String ch) {
    final d = _decompose(ch.toLowerCase());
    for (final m in _marks.entries) {
      if (d.contains(m.key)) return m.value;
    }
    return null;
  }

  static bool isSpecial(String ch) => _special.contains(_stripTone(ch.toLowerCase()));

  // 베트남어에서 쓰는 성조 글자 → 기본 글자 + 결합 부호 (dart:core 에 NFD 가 없어 표로)
  static String _decompose(String ch) {
    const table = {
      'à': 'à', 'á': 'á', 'ả': 'ả', 'ã': 'ã', 'ạ': 'ạ',
      'ằ': 'ằ', 'ắ': 'ắ', 'ẳ': 'ẳ', 'ẵ': 'ẵ', 'ặ': 'ặ',
      'ầ': 'ầ', 'ấ': 'ấ', 'ẩ': 'ẩ', 'ẫ': 'ẫ', 'ậ': 'ậ',
      'è': 'è', 'é': 'é', 'ẻ': 'ẻ', 'ẽ': 'ẽ', 'ẹ': 'ẹ',
      'ề': 'ề', 'ế': 'ế', 'ể': 'ể', 'ễ': 'ễ', 'ệ': 'ệ',
      'ì': 'ì', 'í': 'í', 'ỉ': 'ỉ', 'ĩ': 'ĩ', 'ị': 'ị',
      'ò': 'ò', 'ó': 'ó', 'ỏ': 'ỏ', 'õ': 'õ', 'ọ': 'ọ',
      'ồ': 'ồ', 'ố': 'ố', 'ổ': 'ổ', 'ỗ': 'ỗ', 'ộ': 'ộ',
      'ờ': 'ờ', 'ớ': 'ớ', 'ở': 'ở', 'ỡ': 'ỡ', 'ợ': 'ợ',
      'ù': 'ù', 'ú': 'ú', 'ủ': 'ủ', 'ũ': 'ũ', 'ụ': 'ụ',
      'ừ': 'ừ', 'ứ': 'ứ', 'ử': 'ử', 'ữ': 'ữ', 'ự': 'ự',
      'ỳ': 'ỳ', 'ý': 'ý', 'ỷ': 'ỷ', 'ỹ': 'ỹ', 'ỵ': 'ỵ',
    };
    return table[ch] ?? ch;
  }

  static String _stripTone(String ch) => _decompose(ch).replaceAll(RegExp('[̣̀́̉̃]'), '');

  static final _letter = RegExp(r'[\p{L}\p{N}]', unicode: true);

  /// 문장 속 레마 자리. 띄어 쓴 조각마다 한 칸(복합어도 줄바꿈되게). 앞에서부터 차례로 찾는다.
  List<({int start, int end, String base})> _lemmaRanges() {
    final low = text.toLowerCase();
    final out = <({int start, int end, String base})>[];
    var from = 0;
    bool edge(int i) => i < 0 || i >= low.length || !_letter.hasMatch(low[i]);
    for (final l in lemmas) {
      final sf = l.surface.toLowerCase();
      if (sf.isEmpty) continue;
      var i = low.indexOf(sf, from);
      while (i >= 0 && !(edge(i - 1) && edge(i + sf.length))) {
        i = low.indexOf(sf, i + 1);
      }
      if (i < 0) continue;
      var p = i;
      for (final part in sf.split(' ')) {
        out.add((start: p, end: p + part.length, base: l.base));
        p += part.length + 1;
      }
      from = i + sf.length;
    }
    return out;
  }

  void _addChars(BuildContext context, String part, List<InlineSpan> spans) {
    final buf = StringBuffer();
    void flush() {
      if (buf.isNotEmpty) {
        spans.add(TextSpan(text: buf.toString()));
        buf.clear();
      }
    }

    for (final ch in part.characters) {
      final tone = toneOf(ch);
      if (tone == null && !isSpecial(ch)) {
        buf.write(ch);
        continue;
      }
      flush();
      spans.add(WidgetSpan(
        alignment: PlaceholderAlignment.baseline,
        baseline: TextBaseline.alphabetic,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _showPopup(context, ch, tone),
          child: Text(ch,
              style: style.copyWith(
                  decoration: TextDecoration.underline,
                  decorationColor: AppTheme.accent.withValues(alpha: 0.55),
                  decorationStyle: TextDecorationStyle.dotted,
                  decorationThickness: 1.5)),
        ),
      ));
    }
    flush();
  }

  /// 조각에서 성조 팝업에 띄울 글자: 성조 글자 → 특수 글자 → 없으면 null.
  String? _popupChar(String token) {
    String? special;
    for (final ch in token.characters) {
      if (toneOf(ch) != null) return ch;
      if (isSpecial(ch)) special ??= ch;
    }
    return special;
  }

  void _tonePopup(BuildContext context, String token) {
    final ch = _popupChar(token);
    if (ch != null) _showPopup(context, ch, toneOf(ch));
  }

  static final _word = RegExp(r'[\p{L}\p{M}]+', unicode: true);

  /// 레마가 아닌 자리 — 「누적 단어 포함」이 켜져 있으면 절벽 낱말(앞 단계에서 배운 것으로 치는 말)에 노란 줄을 긋고
  /// 누르면 단어 창을 띄운다. 두세 음절 낱말(예: cảm ơn)을 먼저 맞춘다.
  void _addGap(BuildContext context, String part, List<InlineSpan> spans, Map<String, WordArt>? cum) {
    if (cum == null || cum.isEmpty) return _addChars(context, part, spans);
    final ms = _word.allMatches(part).toList();
    var at = 0, i = 0;
    while (i < ms.length) {
      WordArt? hit;
      var n = 3;
      for (; n >= 1; n--) {
        if (i + n > ms.length) continue;
        // 사이가 빈칸 하나일 때만 한 낱말로 본다
        var ok = true;
        for (var k = i; k < i + n - 1; k++) {
          if (part.substring(ms[k].end, ms[k + 1].start) != ' ') ok = false;
        }
        if (!ok) continue;
        hit = cum[part.substring(ms[i].start, ms[i + n - 1].end).toLowerCase()];
        if (hit != null) break;
      }
      if (hit == null) {
        i++;
        continue;
      }
      _addChars(context, part.substring(at, ms[i].start), spans);
      for (var k = i; k < i + n; k++) {
        if (k > i) spans.add(const TextSpan(text: ' '));
        final token = part.substring(ms[k].start, ms[k].end);
        spans.add(WidgetSpan(
          alignment: PlaceholderAlignment.baseline,
          baseline: TextBaseline.alphabetic,
          child: _CumToken(token: token, word: hit, style: style, onLongPress: () => _tonePopup(context, token)),
        ));
      }
      at = ms[i + n - 1].end;
      i += n;
    }
    _addChars(context, part.substring(at), spans);
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: AppPrefs.showCum,
      builder: (context, on, _) => !on
          ? _build(context, null)
          : FutureBuilder<Map<String, WordArt>>(future: EpisodeWordIntro.cliffWords(), builder: (context, s) => _build(context, s.data)),
    );
  }

  Widget _build(BuildContext context, Map<String, WordArt>? cum) {
    final spans = <InlineSpan>[];
    var at = 0;
    for (final r in _lemmaRanges()) {
      if (r.start < at) continue;
      _addGap(context, text.substring(at, r.start), spans, cum);
      final token = text.substring(r.start, r.end);
      spans.add(WidgetSpan(
        alignment: PlaceholderAlignment.baseline,
        baseline: TextBaseline.alphabetic,
        child: _LemmaToken(
          token: token,
          base: r.base,
          style: style,
          onMissing: () => _tonePopup(context, token),
          onLongPress: () => _tonePopup(context, token),
        ),
      ));
      at = r.end;
    }
    _addGap(context, text.substring(at), spans, cum);
    return Text.rich(TextSpan(style: style, children: spans), textAlign: textAlign, maxLines: maxLines, overflow: maxLines == null ? TextOverflow.clip : TextOverflow.ellipsis);
  }

  Future<void> _showPopup(BuildContext context, String ch, String? tone) async {
    final data = await AlphabetRepository.instance.load();
    if (!context.mounted) return;
    ToneMark? t;
    if (tone != null) {
      for (final x in data.tones) {
        if (x.name == tone) t = x;
      }
    }
    final base = _stripTone(ch.toLowerCase());
    AlphabetLetter? letter;
    for (final l in data.letters) {
      if (l.lower == base) letter = l;
    }
    showDialog<void>(
      context: context,
      builder: (c) => _TonePopup(ch: ch, tone: t, letter: letter),
    );
  }
}

/// 레마 한 조각. 단어장에 있으면 밑줄 색이 진하다.
class _LemmaToken extends StatelessWidget {
  final String token, base;
  final TextStyle style;
  final VoidCallback onMissing, onLongPress;
  const _LemmaToken({required this.token, required this.base, required this.style, required this.onMissing, required this.onLongPress});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<WordArt?>(
      future: ArtService.instance.word(base),
      builder: (context, s) {
        final w = s.data;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => w == null ? onMissing() : showWordSheet(context, w),
          onLongPress: onLongPress,
          child: Text(token,
              style: style.copyWith(
                  decoration: TextDecoration.underline,
                  decorationColor: w == null ? AppTheme.line : AppTheme.accent,
                  decorationThickness: 1.5)),
        );
      },
    );
  }
}

/// 누적 단어 한 조각 — 노란 줄. 누르면 단어 창(그림 DB 에 있으면 그림까지), 길게 누르면 성조 팝업.
class _CumToken extends StatelessWidget {
  final String token;
  final WordArt word;
  final TextStyle style;
  final VoidCallback onLongPress;
  const _CumToken({required this.token, required this.word, required this.style, required this.onLongPress});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () async {
        final art = await ArtService.instance.word(word.word);
        if (!context.mounted) return;
        showWordSheet(context, art == null || art.ko.isEmpty ? word : WordArt(word.word, art.ko, art.reading.isNotEmpty ? art.reading : word.reading, art.url));
      },
      onLongPress: onLongPress,
      child: Text(token,
          style: style.copyWith(decoration: TextDecoration.underline, decorationColor: const Color(0xFFF5B800), decorationThickness: 2.6)),
    );
  }
}

class _TonePopup extends StatelessWidget {
  final String ch;
  final ToneMark? tone;
  final AlphabetLetter? letter;
  const _TonePopup({required this.ch, this.tone, this.letter});

  @override
  Widget build(BuildContext context) {
    final t = tone;
    final l = letter;
    return Dialog(
      backgroundColor: AppTheme.paper,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.rXl)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 340),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 14),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text(ch, style: const TextStyle(fontSize: 44, fontWeight: FontWeight.w900, color: AppTheme.ink, height: 1)),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  if (t != null) ...[
                    Text('성조 ${t.name} · ${t.descShort}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppTheme.accent)),
                    Text('${t.sample} $arrowFwd ${t.ko}', style: const TextStyle(fontSize: 13, color: AppTheme.ink2)),
                  ] else if (l != null)
                    Text('글자 ${l.lower} · ${l.ko}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppTheme.accent)),
                ]),
              ),
            ]),
            const SizedBox(height: 12),
            if (t != null) Text(t.desc, style: const TextStyle(fontSize: 14, color: AppTheme.ink, height: 1.45)),
            if (l != null) ...[
              if (t != null) const SizedBox(height: 8),
              Text('${l.lower} = ${l.ko}  ·  예: ${l.example} (${l.exampleKo})', style: const TextStyle(fontSize: 13, color: AppTheme.ink2, height: 1.4)),
            ],
            const SizedBox(height: 10),
            Row(children: [
              if (t != null)
                TextButton.icon(
                  onPressed: () => SpeechService.instance.speak(t.sample),
                  icon: const Icon(Icons.volume_up_rounded, size: 18),
                  label: Text(t.sample),
                ),
              const Spacer(),
              TextButton(onPressed: () => Navigator.pop(context), child: const Text('닫기')),
            ]),
          ]),
        ),
      ),
    );
  }
}
