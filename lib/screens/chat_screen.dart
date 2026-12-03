import 'dart:async';
import 'package:flutter/material.dart' hide Text;
import '../core/tr_text.dart';

import '../core/app_prefs.dart';
import '../core/speech_service.dart';
import '../core/theme.dart';
import '../data/models/dialogue.dart';
import '../widgets/dialect_toggle.dart';
import '../widgets/dream_sky.dart';
import 'dialogue_flashcard_screen.dart';

/// R2 챗 — 말풍선을 한 줄씩 공개(반전은 마지막 줄). A=anh(남)·B=em(여).
/// 공개되면 화자 성별 보이스로 자동 발음. 말풍선 탭 → 한국어 뜻 토글.
class ChatScreen extends StatefulWidget {
  final Dialogue dialogue;
  const ChatScreen({super.key, required this.dialogue});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _scroll = ScrollController();
  int _shown = 0; // 공개된 줄 수
  bool _showKo = true; // 한국어 뜻 전체 표시
  Timer? _delay;

  // 한글 독음 — 전역 설정(AppPrefs)과 동기화 (모든 메뉴 공용 토글).
  bool get _showRead => AppPrefs.showRead.value;

  List<DialogueLine> get _lines => widget.dialogue.lines;
  bool get _done => _shown >= _lines.length;
  // R1 기초회화(독음 있음)만 토글 노출.
  bool get _hasRead => _lines.any((l) => l.read.isNotEmpty);

  void _onReadChanged() => setState(() {});

  @override
  void initState() {
    super.initState();
    AppPrefs.showRead.addListener(_onReadChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) => _revealNext());
  }

  @override
  void dispose() {
    AppPrefs.showRead.removeListener(_onReadChanged);
    _delay?.cancel();
    SpeechService.instance.stop();
    _scroll.dispose();
    super.dispose();
  }

  void _speak(DialogueLine l) {
    SpeechService.instance
        .speak(l.viText, gender: l.maleVoice ? Gender.male : Gender.female);
  }

  void _revealNext() {
    if (_done) return;
    setState(() => _shown++);
    _speak(_lines[_shown - 1]);
    _delay?.cancel();
    _delay = Timer(const Duration(milliseconds: 250), () {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent + 240,
            duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
      }
    });
  }

  void _restart() {
    SpeechService.instance.stop();
    setState(() {
      _shown = 0;
    });
    _revealNext();
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.dialogue;
    return Scaffold(
      body: SizedBox.expand(
        child: DreamSky(
          child: SafeArea(
            child: Column(
              children: [
                _bar(d),
                _toggleBar(),
                Expanded(
                  child: ListView(
                    controller: _scroll,
                    padding: const EdgeInsets.fromLTRB(14, 8, 14, 16),
                    children: [
                      for (int i = 0; i < _shown; i++) _bubble(i, _lines[i]),
                      if (_done) _endCard(d),
                    ],
                  ),
                ),
                _controls(),
                const SizedBox(height: 10),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _bar(Dialogue d) => Padding(
        padding: const EdgeInsets.fromLTRB(6, 4, 14, 2),
        child: Row(children: [
          IconButton(
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.arrow_back_rounded, color: AppTheme.ink),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(d.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: AppTheme.ink,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4)),
                Text('${d.topic} · 챗 ${d.id}',
                    style: const TextStyle(color: AppTheme.muted, fontSize: 12)),
              ],
            ),
          ),
          IconButton(
            onPressed: _restart,
            icon: const Icon(Icons.replay_rounded, color: AppTheme.ink2),
            tooltip: UiLang.tr('처음부터'),
          ),
        ]),
      );

  /// 뜻·독음 표시 토글 (R1 기초회화). 독음 없는 R2 챗은 '뜻'만.
  Widget _toggleBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
      child: Row(
        children: [
          _toggleChip('뜻', _showKo, () => setState(() => _showKo = !_showKo)),
          if (_hasRead) ...[
            const SizedBox(width: 8),
            _toggleChip('독음', _showRead, AppPrefs.toggleShowRead),
          ],
          const Spacer(),
          const Text('말풍선 톡 = 발음',
              style: TextStyle(color: AppTheme.muted, fontSize: 11)),
          const SizedBox(width: 8),
          const DialectToggle(),
        ],
      ),
    );
  }

  Widget _toggleChip(String label, bool on, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: on ? AppTheme.ink : AppTheme.paper,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: on ? AppTheme.ink : AppTheme.line),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(on ? Icons.visibility_rounded : Icons.visibility_off_rounded,
              size: 14, color: on ? AppTheme.washed : AppTheme.muted),
          const SizedBox(width: 5),
          Text(label,
              style: TextStyle(
                  color: on ? AppTheme.washed : AppTheme.ink2,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700)),
        ]),
      ),
    );
  }

  Widget _bubble(int i, DialogueLine l) {
    final isA = l.isA;
    // A(상대)=종이 말풍선, B(나)=잉크 말풍선 — daydream btn-primary 톤.
    final bubbleColor = isA ? AppTheme.paper : AppTheme.ink;
    final viColor = isA ? AppTheme.ink : AppTheme.washed;
    final koColor =
        isA ? AppTheme.muted : AppTheme.washed.withValues(alpha: 0.85);
    final radius = BorderRadius.only(
      topLeft: const Radius.circular(18),
      topRight: const Radius.circular(18),
      bottomLeft: Radius.circular(isA ? 4 : 18),
      bottomRight: Radius.circular(isA ? 18 : 4),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment:
            isA ? MainAxisAlignment.start : MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (isA) _miniAvatar(true),
          if (isA) const SizedBox(width: 6),
          Flexible(
            child: GestureDetector(
              onTap: () => _speak(l),
              child: Container(
                constraints: BoxConstraints(
                    maxWidth: MediaQuery.of(context).size.width * 0.74),
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                decoration: BoxDecoration(
                  color: bubbleColor,
                  borderRadius: radius,
                  border: isA ? Border.all(color: AppTheme.line) : null,
                  boxShadow: AppTheme.shadow,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Flexible(
                          child: Text(l.viText,
                              style: TextStyle(
                                  color: viColor,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  height: 1.25)),
                        ),
                        const SizedBox(width: 6),
                        GestureDetector(
                          onTap: () => _speak(l),
                          child: Icon(Icons.volume_up_rounded,
                              size: 18,
                              color: viColor.withValues(alpha: 0.7)),
                        ),
                      ],
                    ),
                    if (_showRead && l.read.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(l.readText,
                          style: TextStyle(
                              color: isA
                                  ? AppTheme.ink2.withValues(alpha: 0.65)
                                  : AppTheme.green2,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              height: 1.2)),
                    ],
                    if (_showKo) ...[
                      const SizedBox(height: 5),
                      Text(l.koText,
                          style: TextStyle(
                              color: koColor, fontSize: 13.5, height: 1.2)),
                    ],
                  ],
                ),
              ),
            ),
          ),
          if (!isA) const SizedBox(width: 6),
          if (!isA) _miniAvatar(false),
        ],
      ),
    );
  }

  Widget _miniAvatar(bool isA) => CircleAvatar(
        radius: 15,
        backgroundColor: isA ? AppTheme.sky : AppTheme.pink,
        child: Text(isA ? '🧑' : '👩', style: const TextStyle(fontSize: 15)),
      );

  /// 끝 카드: R2=반전(twist), R1=핵심 표현(targets).
  Widget _endCard(Dialogue d) {
    if (d.twist.isNotEmpty) return _twistCard(d);
    if (d.targets.isNotEmpty) return _targetsCard(d);
    return const SizedBox.shrink();
  }

  /// R1 기초회화 — 이 장면에서 익힌 기능어·종결사 칩.
  Widget _targetsCard(Dialogue d) => Padding(
        padding: const EdgeInsets.fromLTRB(8, 14, 8, 4),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.green,
            borderRadius: BorderRadius.circular(AppTheme.rLg),
            border: Border.all(color: AppTheme.green2),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const Text('💬 이 장면 핵심 표현',
                  style: TextStyle(
                      color: AppTheme.ink,
                      fontSize: 13,
                      fontWeight: FontWeight.w800)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 7,
                runSpacing: 7,
                alignment: WrapAlignment.center,
                children: [
                  for (final t in d.targets)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 11, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppTheme.paper,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: AppTheme.line),
                      ),
                      child: Text(t,
                          style: const TextStyle(
                              color: AppTheme.ink,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700)),
                    ),
                ],
              ),
            ],
          ),
        ),
      );

  Widget _twistCard(Dialogue d) => Padding(
        padding: const EdgeInsets.fromLTRB(8, 14, 8, 4),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.orange,
            borderRadius: BorderRadius.circular(AppTheme.rLg),
            border: Border.all(color: AppTheme.orange2),
          ),
          child: Column(
            children: [
              const Text('🎭 반전',
                  style: TextStyle(
                      color: AppTheme.ink,
                      fontSize: 13,
                      fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text(d.twist,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: AppTheme.ink,
                      fontSize: 15,
                      fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      );

  void _openFlashcards() {
    SpeechService.instance.stop();
    Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => DialogueFlashcardScreen(dialogue: widget.dialogue)));
  }

  Widget _controls() {
    if (!_done) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: _revealNext,
            style: FilledButton.styleFrom(
                backgroundColor: AppTheme.ink,
                foregroundColor: AppTheme.washed,
                padding: const EdgeInsets.symmetric(vertical: 14)),
            child: Text('다음  ($_shown / ${_lines.length})',
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          ),
        ),
      );
    }
    // 완료: 다시 듣기 + (R1 기초회화면) 말하기 플래시카드.
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _restart,
              icon: const Icon(Icons.replay_rounded, size: 20),
              style: OutlinedButton.styleFrom(
                  foregroundColor: AppTheme.ink,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  side: const BorderSide(color: AppTheme.line)),
              label: const Text('다시 듣기',
                  style: TextStyle(fontWeight: FontWeight.w800)),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 3,
            child: FilledButton.icon(
              onPressed: _openFlashcards,
              icon: const Icon(Icons.style_rounded, size: 20),
              style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.ink,
                  foregroundColor: AppTheme.washed,
                  padding: const EdgeInsets.symmetric(vertical: 14)),
              label: const Text('한글 보고 말하기 →',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
            ),
          ),
        ],
      ),
    );
  }
}
