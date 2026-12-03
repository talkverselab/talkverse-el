import 'package:flutter/material.dart' hide Text;
import '../core/tr_text.dart';

import '../core/app_prefs.dart';
import '../core/platform.dart';
import '../core/theme.dart';
import '../data/models/dialogue.dart';
import '../data/repositories/dialogue_repository.dart';
import '../screens/episode_screen.dart';
import 'episode_play_pane.dart';

/// 홈 맨 위 「오늘의 컷 / 이어서 읽기」 — 마지막으로 연 편(없으면 기초 회화 첫 편)의 장면 컷 + 읽기 시작(Grok UX 시안 01 홈).
class TodayCut extends StatelessWidget {
  const TodayCut({super.key});

  static String emojiOf(DialogueRepository r) => switch (r.key) { 'r1' => '🗣️', 'flirt' => '💘', 'new' => '🌟', _ => '💬' };

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String?>(
      valueListenable: AppPrefs.lastEpisode,
      builder: (context, last, _) {
        final parts = last?.split(':');
        final repo = (parts != null && parts.length == 2 ? DialogueRepository.byKey(parts[0]) : null) ?? DialogueRepository.r1;
        final id = parts != null && parts.length == 2 ? parts[1] : null;
        return ValueListenableBuilder<Dialect>(
          valueListenable: AppPrefs.dialectNotifier,
          builder: (context, _, _) => FutureBuilder<List<Dialogue>>(
            future: repo.load(),
            builder: (context, snap) {
              final list = snap.data;
              if (list == null || list.isEmpty) return const SizedBox.shrink();
              final d = list.where((x) => x.ref == id).firstOrNull ?? list.first;
              final resume = id != null && d.ref == id;
              return _card(context, repo, d, resume);
            },
          ),
        );
      },
    );
  }

  Widget _card(BuildContext context, DialogueRepository repo, Dialogue d, bool resume) {
    final wide = isWide(context);
    final emoji = emojiOf(repo);
    final info = Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      Text(resume ? '이어서 읽기' : '오늘의 컷', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppTheme.langVi, letterSpacing: 1)),
      const SizedBox(height: 4),
      Text('$emoji ${d.title}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppTheme.ink)),
      const SizedBox(height: 2),
      Text('${repo.label} · ${d.topic} · ${d.lines.length}줄 · ${AppPrefs.label}', style: const TextStyle(fontSize: 12, color: AppTheme.muted)),
      const SizedBox(height: 10),
      FilledButton.icon(
        style: FilledButton.styleFrom(backgroundColor: AppTheme.langVi, visualDensity: VisualDensity.compact),
        onPressed: () => Navigator.of(context, rootNavigator: true).push(MaterialPageRoute<void>(builder: (_) => EpisodeScreen(dialogue: d, repository: repo, emoji: emoji, autoPlay: true))),
        icon: const Icon(Icons.play_arrow_rounded, size: 20),
        label: const Text('모든 문장 듣기'),
      ),
    ]);
    final cut = SizedBox(
      height: wide ? 150 : 130,
      child: SceneCut(dialogue: d, line: d.lines.first, index: 0, emoji: emoji, bubble: true),
    );
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: AppTheme.paper, borderRadius: BorderRadius.circular(AppTheme.rXl), border: Border.all(color: AppTheme.line), boxShadow: AppTheme.shadow),
      child: wide
          ? Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
              Expanded(flex: 5, child: cut),
              const SizedBox(width: 16),
              Expanded(flex: 6, child: info),
            ])
          : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [cut, const SizedBox(height: 12), info]),
    );
  }
}
