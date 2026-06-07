import 'dart:async';
import 'package:flutter/material.dart';

import '../core/speech_service.dart';
import '../core/theme.dart';
import '../data/models/dialogue.dart';
import '../widgets/dream_sky.dart';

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
  final _showKo = <int>{}; // 한국어 공개된 줄 index
  int _shown = 0; // 공개된 줄 수
  Timer? _delay;

  List<DialogueLine> get _lines => widget.dialogue.lines;
  bool get _done => _shown >= _lines.length;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _revealNext());
  }

  @override
  void dispose() {
    _delay?.cancel();
    SpeechService.instance.stop();
    _scroll.dispose();
    super.dispose();
  }

  void _speak(DialogueLine l) {
    SpeechService.instance
        .speak(l.vi, gender: l.isA ? Gender.male : Gender.female);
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
      _showKo.clear();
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
                Expanded(
                  child: ListView(
                    controller: _scroll,
                    padding: const EdgeInsets.fromLTRB(14, 8, 14, 16),
                    children: [
                      for (int i = 0; i < _shown; i++) _bubble(i, _lines[i]),
                      if (_done) _twistCard(d),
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
            icon: const Icon(Icons.arrow_back_rounded, color: AppTheme.spaceTop),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(d.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: AppTheme.spaceTop,
                        fontSize: 17,
                        fontWeight: FontWeight.w800)),
                Text('${d.topic} · 챗 ${d.id}',
                    style: const TextStyle(color: Colors.black45, fontSize: 12)),
              ],
            ),
          ),
          IconButton(
            onPressed: _restart,
            icon: const Icon(Icons.replay_rounded, color: AppTheme.violet),
            tooltip: '처음부터',
          ),
        ]),
      );

  Widget _bubble(int i, DialogueLine l) {
    final isA = l.isA;
    final showKo = _showKo.contains(i);
    final bubbleColor = isA
        ? Colors.white.withValues(alpha: 0.92)
        : AppTheme.violet.withValues(alpha: 0.92);
    final viColor = isA ? AppTheme.spaceTop : Colors.white;
    final koColor = isA ? Colors.black54 : Colors.white.withValues(alpha: 0.9);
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
              onTap: () => setState(
                  () => showKo ? _showKo.remove(i) : _showKo.add(i)),
              child: Container(
                constraints: BoxConstraints(
                    maxWidth: MediaQuery.of(context).size.width * 0.74),
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                decoration: BoxDecoration(
                  color: bubbleColor,
                  borderRadius: radius,
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        blurRadius: 8,
                        offset: const Offset(0, 3)),
                  ],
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
                          child: Text(l.vi,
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
                    if (showKo) ...[
                      const SizedBox(height: 5),
                      Text(l.ko,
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
        backgroundColor:
            isA ? AppTheme.auroraCyan : AppTheme.auroraPink,
        child: Text(isA ? '🧑' : '👩', style: const TextStyle(fontSize: 15)),
      );

  Widget _twistCard(Dialogue d) => Padding(
        padding: const EdgeInsets.fromLTRB(8, 14, 8, 4),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.gold.withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.gold.withValues(alpha: 0.6)),
          ),
          child: Column(
            children: [
              const Text('🎭 반전',
                  style: TextStyle(
                      color: AppTheme.spaceTop,
                      fontSize: 13,
                      fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text(d.twist,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: AppTheme.spaceTop,
                      fontSize: 15,
                      fontWeight: FontWeight.w700)),
            ],
          ),
        ),
      );

  Widget _controls() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: SizedBox(
        width: double.infinity,
        child: _done
            ? OutlinedButton.icon(
                onPressed: _restart,
                icon: const Icon(Icons.replay_rounded),
                style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.violet,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    side: const BorderSide(color: AppTheme.violet)),
                label: const Text('다시 듣기',
                    style: TextStyle(fontWeight: FontWeight.w800)),
              )
            : FilledButton(
                onPressed: _revealNext,
                style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.violet,
                    padding: const EdgeInsets.symmetric(vertical: 14)),
                child: Text('다음  ($_shown / ${_lines.length})',
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w800)),
              ),
      ),
    );
  }
}
