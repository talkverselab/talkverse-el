import 'package:flutter/material.dart';

import '../core/app_prefs.dart';
import '../core/theme.dart';
import '../data/models/dialogue.dart';
import '../data/repositories/dialogue_repository.dart';
import '../widgets/dialect_toggle.dart';
import '../widgets/episode_play_pane.dart';

/// 편 화면 — 위 바(← · 제목 · 「남부 | 북부」) + [EpisodePlayPane]. 전체 화면(아이패드도 왼쪽 목록을 감춘다).
/// 연 편은 「이어서 읽기」용으로 저장한다.
class EpisodeScreen extends StatefulWidget {
  final Dialogue dialogue;
  final DialogueRepository repository;
  final String emoji;
  final bool autoPlay;
  const EpisodeScreen({super.key, required this.dialogue, required this.repository, this.emoji = '💬', this.autoPlay = false});

  @override
  State<EpisodeScreen> createState() => _EpisodeScreenState();
}

class _EpisodeScreenState extends State<EpisodeScreen> {
  @override
  void initState() {
    super.initState();
    // 홈 「이어서 읽기」가 듣고 있으므로 빌드가 끝난 뒤에 알린다
    WidgetsBinding.instance.addPostFrameCallback((_) => AppPrefs.setLastEpisode(widget.repository.key, widget.dialogue.ref));
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.dialogue;
    return Scaffold(
      backgroundColor: AppTheme.washed,
      body: SafeArea(
        bottom: false,
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 4, 14, 2),
            child: Row(children: [
              IconButton(
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.arrow_back_rounded, color: AppTheme.ink),
              ),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(d.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppTheme.ink, fontSize: 17, fontWeight: FontWeight.w800, letterSpacing: -0.4)),
                  Text('${widget.repository.label} · ${d.topic} · ${d.id}', style: const TextStyle(color: AppTheme.muted, fontSize: 12)),
                ]),
              ),
              const SizedBox(width: 8),
              // 방언 전환 — 바꾸면 그 방언의 음성으로 읽는다(회화 DB 는 목록에서 다시 읽음)
              const DialectToggle(),
            ]),
          ),
          const Divider(height: 1, color: AppTheme.line),
          Expanded(child: EpisodePlayPane(dialogue: d, emoji: widget.emoji, autoPlay: widget.autoPlay, onDone: () => AppPrefs.markDone(widget.repository.key, d.ref))),
        ]),
      ),
    );
  }
}
