import '../widgets/episode_grammar_intro.dart';
import 'dialogue_flashcard_screen.dart';
import 'speaking_practice_screen.dart';
import '../services/usage.dart';
import 'dialogue_home_screen.dart' show Domains;
import 'package:flutter/material.dart' hide Text;
import '../core/tr_text.dart';

import '../account/entitlement.dart';
import '../account/locks.dart';
import '../core/app_prefs.dart';
import '../core/theme.dart';
import '../data/models/dialogue.dart';
import '../data/repositories/dialogue_repository.dart';
import '../widgets/dialect_toggle.dart';
import '../widgets/episode_play_pane.dart';
import '../widgets/episode_word_intro.dart';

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
  int _stage = 0; // 0 새 단어 → 1 문법 한 장 → 2 회화

  @override
  void initState() {
    super.initState();
    // 홈 「이어서 읽기」가 듣고 있으므로 빌드가 끝난 뒤에 알린다
    WidgetsBinding.instance.addPostFrameCallback((_) => AppPrefs.setLastEpisode(widget.repository.key, widget.dialogue.ref));
    _logView();
  }

  /// 열람 기록 — 잠겨서 안내만 본 편은 세지 않는다.
  void _logView() {
    if (!Locks.episode(widget.repository, widget.dialogue)) Usage.dialogue(widget.repository, widget.dialogue);
  }

  /// 플래시카드로 — 거기서 「다음: 문장 말하기」로 이어진다.
  void _flashcards() {
    final d = widget.dialogue;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (c) => DialogueFlashcardScreen(
          dialogue: d,
          onSpeak: () => Navigator.pushReplacement(c, MaterialPageRoute(builder: (_) => SpeakingPracticeScreen(focus: '${widget.repository.key}:${d.ref}'))),
        ),
      ),
    );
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
                  if (Domains.label[d.topic] != null) Text(Domains.label[d.topic]!, style: const TextStyle(color: AppTheme.muted, fontSize: 12)),
                ]),
              ),
              IconButton(
                key: const ValueKey('episode-flashcard'),
                tooltip: UiLang.tr('플래시카드'),
                icon: const Icon(Icons.style_outlined, color: AppTheme.ink),
                onPressed: _flashcards,
              ),
              // 방언 전환 — 바꾸면 그 방언의 음성으로 읽는다(회화 DB 는 목록에서 다시 읽음)
              const DialectToggle(),
            ]),
          ),
          const Divider(height: 1, color: AppTheme.line),
          // 이용권 잠금(PAYWALL_SPEC §2) — 잠긴 편은 리더 대신 안내와 결제 단추
          if (Locks.episode(widget.repository, widget.dialogue))
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.lock_rounded, size: 40, color: AppTheme.muted),
                    const SizedBox(height: 12),
                    const Text('이용권으로 열리는 회화예요', style: TextStyle(color: AppTheme.ink, fontSize: 17, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () async {
                        await Entitlement.showPaywall(context);
                        if (mounted) setState(_logView);
                      },
                      child: const Text('이용권 보기'),
                    ),
                  ]),
                ),
              ),
            )
          else
          if (_stage == 0)
            Expanded(child: EpisodeWordIntro(dialogue: d, onDone: () => setState(() => _stage = 1)))
          else if (_stage == 1)
            Expanded(child: EpisodeGrammarIntro(dialogue: d, onDone: () => setState(() => _stage = 2)))
          else
            Expanded(child: EpisodePlayPane(dialogue: d, emoji: widget.emoji, autoPlay: widget.autoPlay, onDone: () => AppPrefs.markDone(widget.repository.key, d.ref), onSpeak: _flashcards,
            )),
        ]),
      ),
    );
  }
}
