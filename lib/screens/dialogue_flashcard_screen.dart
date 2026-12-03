import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart' hide Text;
import '../core/tr_text.dart';

import '../core/app_prefs.dart';
import '../core/theme.dart';
import '../data/models/dialogue.dart';
import '../services/dialogue_audio.dart';
import '../widgets/dialect_toggle.dart';
import '../widgets/dream_sky.dart';

/// 다이얼로그 1개를 플래시카드로 연습.
/// 앞=한국어(뜻) → 탭 플립 → 뒤=베트남어 + 한글 독음(+발음).
/// "한글을 보고 베트남어를 말할 수 있나" 산출형 연습.
class DialogueFlashcardScreen extends StatefulWidget {
  final Dialogue dialogue;
  /// 있으면 아래에 「다음: 문장 말하기」 버튼을 둔다(회화 → 플래시카드 → 말하기 차례).
  final VoidCallback? onSpeak;
  const DialogueFlashcardScreen({super.key, required this.dialogue, this.onSpeak});

  @override
  State<DialogueFlashcardScreen> createState() =>
      _DialogueFlashcardScreenState();
}

class _DialogueFlashcardScreenState extends State<DialogueFlashcardScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _flip;
  late final List<DialogueLine> _deck;
  int _idx = 0;
  bool _front = true; // true=한국어
  Timer? _ttsTimer;

  @override
  void initState() {
    super.initState();
    _deck = widget.dialogue.lines;
    _flip = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 360));
  }

  @override
  void dispose() {
    _ttsTimer?.cancel();
    DialogueAudio.instance.stop();
    _flip.dispose();
    super.dispose();
  }

  void _stopAudio() {
    _ttsTimer?.cancel();
    DialogueAudio.instance.stop();
  }

  DialogueLine get _cur => _deck[_idx];

  void _speakSoon() {
    _ttsTimer?.cancel();
    final l = _cur;
    _ttsTimer = Timer(const Duration(seconds: 1), () {
      speakLine(l);
    });
  }

  void _tapCard() {
    _front = !_front;
    if (_front) {
      _flip.reverse();
      _stopAudio();
    } else {
      _flip.forward();
      _speakSoon();
    }
    setState(() {});
  }

  void _go(int delta) {
    _stopAudio();
    setState(() {
      _idx = (_idx + delta) % _deck.length;
      if (_idx < 0) _idx += _deck.length;
      _front = true;
      _flip.value = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SizedBox.expand(
        child: DreamSky(
          child: SafeArea(
            child: Column(
              children: [
                _bar(context),
                Expanded(child: _cardArea()),
                _controls(),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _bar(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(8, 4, 16, 0),
        child: Row(children: [
          IconButton(
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.close_rounded, color: AppTheme.ink),
          ),
          Expanded(
            child: Text('말하기 연습 · ${widget.dialogue.title}',
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: AppTheme.ink,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4)),
          ),
          const DialectToggle(),
          const SizedBox(width: 6),
          ValueListenableBuilder<bool>(
            valueListenable: AppPrefs.showRead,
            builder: (context, on, _) => GestureDetector(
              onTap: AppPrefs.toggleShowRead,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: on ? AppTheme.ink : AppTheme.paper,
                  borderRadius: BorderRadius.circular(999),
                  border:
                      Border.all(color: on ? AppTheme.ink : AppTheme.line),
                ),
                child: Text('독음',
                    style: TextStyle(
                        color: on ? AppTheme.washed : AppTheme.ink2,
                        fontSize: 12,
                        fontWeight: FontWeight.w700)),
              ),
            ),
          ),
        ]),
      );

  Widget _cardArea() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 6, 22, 6),
      child: Column(
        children: [
          const SizedBox(height: 6),
          Text('${_idx + 1} / ${_deck.length}',
              style: const TextStyle(color: AppTheme.muted, fontSize: 13)),
          const SizedBox(height: 10),
          Expanded(
            child: GestureDetector(
              onTap: _tapCard,
              child: AnimatedBuilder(
                animation: _flip,
                builder: (context, _) {
                  final angle = _flip.value * math.pi;
                  final isBack = angle > math.pi / 2;
                  return Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.0012)
                      ..rotateY(angle),
                    child: isBack
                        ? Transform(
                            alignment: Alignment.center,
                            transform: Matrix4.identity()..rotateY(math.pi),
                            child: _face(front: false),
                          )
                        : _face(front: true),
                  );
                },
              ),
            ),
          ),
          if (widget.onSpeak != null) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                key: const ValueKey('flash-speak'),
                onPressed: widget.onSpeak,
                icon: const Icon(Icons.mic, size: 18),
                label: const Text('다음: 문장 말하기'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _face({required bool front}) {
    final deco = BoxDecoration(
      color: front ? AppTheme.paper : AppTheme.ink,
      borderRadius: BorderRadius.circular(AppTheme.rXl),
      border: Border.all(
          color: front ? AppTheme.line : Colors.transparent, width: 1.5),
      boxShadow: AppTheme.shadow,
    );
    final l = _cur;
    if (front) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(28),
        decoration: deco,
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('한국어 → 그리스어로 말해보기',
                  style: TextStyle(
                      color: AppTheme.muted,
                      fontSize: 13,
                      fontWeight: FontWeight.w800)),
              const SizedBox(height: 14),
              Text(l.koText,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: AppTheme.ink,
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      height: 1.3)),
              const SizedBox(height: 16),
              Text('탭 → 정답 확인',
                  style: TextStyle(
                      color: AppTheme.muted.withValues(alpha: 0.7),
                      fontSize: 13)),
            ],
          ),
        ),
      );
    }
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: deco,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(l.isA ? 'Ελληνικά · 남성' : 'Ελληνικά · 여성',
                style: TextStyle(
                    color: AppTheme.washed.withValues(alpha: 0.7),
                    fontSize: 12,
                    fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            Text(l.viShow,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: AppTheme.washed,
                    fontSize: 25,
                    fontWeight: FontWeight.w900,
                    height: 1.25)),
            if (l.read.isNotEmpty)
              ValueListenableBuilder<bool>(
                valueListenable: AppPrefs.showRead,
                builder: (context, on, _) => !on
                    ? const SizedBox.shrink()
                    : Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: Text('[ ${l.readText} ]',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                color: AppTheme.green2,
                                fontSize: 15,
                                fontWeight: FontWeight.w700)),
                      ),
              ),
            const SizedBox(height: 12),
            Text(l.koText,
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: AppTheme.washed.withValues(alpha: 0.85),
                    fontSize: 14)),
          ],
        ),
      ),
    );
  }

  Widget _controls() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _roundBtn(Icons.chevron_left_rounded, () => _go(-1)),
          _roundBtn(Icons.volume_up_rounded, () {
            final l = _cur;
            speakLine(l);
          }),
          _roundBtn(Icons.chevron_right_rounded, () => _go(1), primary: true),
        ],
      ),
    );
  }

  Widget _roundBtn(IconData icon, VoidCallback onTap, {bool primary = false}) {
    return Material(
      color: primary ? AppTheme.ink : AppTheme.paper,
      shape: primary
          ? const CircleBorder()
          : const CircleBorder(side: BorderSide(color: AppTheme.line)),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Icon(icon,
              color: primary ? AppTheme.washed : AppTheme.ink2, size: 26),
        ),
      ),
    );
  }
}
