import 'package:flutter/material.dart' hide Text;
import '../core/tr_text.dart';

import '../core/app_prefs.dart';
import '../core/speech_service.dart';
import '../core/theme.dart';
import '../data/models/dialogue.dart';
import '../services/art_service.dart';
import '../services/content_sync.dart';

/// 문장의 내용어(레마) 칩 — 단어장(그림 DB)에 있는 말은 누르면 단어 시트, 없는 말은 회색(2026-11-04, 일본어앱 전달 사용자 지시
/// "문장 레마별로 단어장이랑 연결"). 같은 기본형은 한 번만. 단어장에 없는 레마는 uk 세션이 채운다(`data/review/write/missing_lemmas.csv`).
class LemmaChips extends StatelessWidget {
  final DialogueLine line;
  final bool compact;
  const LemmaChips({super.key, required this.line, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final seen = <String>{};
    final lemmas = [for (final l in line.lemmas) if (seen.add(l.base)) l];
    if (lemmas.isEmpty) return const SizedBox.shrink();
    return FutureBuilder<Map<String, WordArt>>(
      key: ValueKey('lemma:${line.vi}'),
      future: () async {
        final out = <String, WordArt>{};
        for (final l in lemmas) {
          final w = await ArtService.instance.word(l.base);
          if (w != null) out[l.base] = w;
        }
        return out;
      }(),
      builder: (context, snap) {
        final found = snap.data ?? const {};
        return Wrap(spacing: 6, runSpacing: 6, children: [
          for (final l in lemmas)
            _Chip(
              label: l.surface.toLowerCase() == l.base ? l.base : l.surface,
              gloss: found[l.base]?.ko,
              compact: compact,
              onTap: found[l.base] == null ? null : () => showWordSheet(context, found[l.base]!),
            ),
        ]);
      },
    );
  }
}

/// 칩에 싣는 짧은 뜻 — 먼저 옮기고 나서 첫 뜻만 자른다. 자른 한국어를 옮기면 표에 없거나
/// 화면 문구(「이름」「일」 따위)의 번역이 나온다(12-26). 괄호 안의 설명은 뺀다.
String firstGloss(String ko) {
  final t = UiLang.show(ko).replaceAll(RegExp(r'\s*[(（][^()（）]*[)）]'), '');
  return t.split(RegExp(r'[,;·/]')).map((x) => x.trim()).firstWhere((x) => x.isNotEmpty, orElse: () => t.trim());
}

class _Chip extends StatelessWidget {
  final String label;
  final String? gloss;
  final bool compact;
  final VoidCallback? onTap;
  const _Chip({required this.label, this.gloss, this.compact = false, this.onTap});

  @override
  Widget build(BuildContext context) {
    final on = onTap != null;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: compact ? 7 : 9, vertical: compact ? 3 : 4),
          decoration: BoxDecoration(
            color: on ? AppTheme.paper : AppTheme.card,
            border: Border.all(color: on ? AppTheme.langVi.withValues(alpha: 0.7) : AppTheme.line),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Text(label, style: TextStyle(fontSize: compact ? 12 : 13.5, fontWeight: FontWeight.w800, color: on ? AppTheme.ink : AppTheme.muted)),
            if (gloss != null && gloss!.isNotEmpty) ...[
              const SizedBox(width: 5),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 110),
                child: Text(firstGloss(gloss!), maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: compact ? 10 : 11, color: AppTheme.ink2)),
              ),
            ],
          ]),
        ),
      ),
    );
  }
}

/// 단어 시트 — 그림 + 단어 + 뜻 + 🔊(지금 방언 음성).
Future<void> showWordSheet(BuildContext context, WordArt w) => showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppTheme.paper,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            if (w.url != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: SizedBox(width: 180, height: 180, child: Image(image: artProvider(w.url!), fit: BoxFit.contain, errorBuilder: (_, _, _) => const SizedBox.shrink())),
              ),
            const SizedBox(height: 12),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Text(w.word, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: AppTheme.ink)),
              IconButton(
                onPressed: () => SpeechService.instance.speakAndWait(w.word, gender: Gender.female),
                icon: const Icon(Icons.volume_up, color: AppTheme.langVi),
              ),
            ]),
            if (w.ko.isNotEmpty) Text(w.ko, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, color: AppTheme.ink2, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text(AppPrefs.label, style: const TextStyle(fontSize: 11, color: AppTheme.muted)),
          ]),
        ),
      ),
    );
