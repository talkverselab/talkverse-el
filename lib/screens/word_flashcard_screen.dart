import '../services/achievements.dart';
import 'package:flutter/material.dart' hide Text;
import '../core/tr_text.dart';

import '../core/app_prefs.dart';
import '../core/speech_service.dart';
import '../core/theme.dart';
import '../services/art_service.dart';
import '../services/content_sync.dart' show artProvider;

class WordCard {
  final String vi, rd, ko;
  const WordCard(this.vi, this.rd, this.ko);
}

/// 낱말 플래시카드 — 한국어 뜻을 보고 떠올린 뒤 카드를 누르면 베트남어가 나오고 읽어 준다.
/// 「알아요」/「몰라요」로 넘기고, 모르는 낱말은 한 바퀴 뒤에 다시 나온다.
class WordFlashcardScreen extends StatefulWidget {
  final String title;
  final List<WordCard> cards;
  final String? achId; // 절벽 단어 묶음 번호 — 끝내면 달성률에 적는다
  const WordFlashcardScreen({super.key, required this.title, required this.cards, this.achId});

  @override
  State<WordFlashcardScreen> createState() => _WordFlashcardScreenState();
}

class _WordFlashcardScreenState extends State<WordFlashcardScreen> {
  late List<WordCard> _q = [...widget.cards]..shuffle();
  final List<WordCard> _again = [];
  int _i = 0, _round = 1;
  bool _open = false;

  void _flip() {
    setState(() => _open = !_open);
    if (_open) SpeechService.instance.speak(_q[_i].vi);
  }

  void _next(bool know) {
    if (!know) _again.add(_q[_i]);
    setState(() {
      _open = false;
      if (_i + 1 < _q.length) {
        _i++;
      } else if (_again.isNotEmpty) {
        _q = [..._again]..shuffle();
        _again.clear();
        _i = 0;
        _round++;
      } else {
        _i = _q.length; // 끝
        if (widget.achId != null) Achieve.mark('cliff_unit', widget.achId!);
      }
    });
  }

  void _restart() => setState(() {
        _q = [...widget.cards]..shuffle();
        _again.clear();
        _i = 0;
        _round = 1;
        _open = false;
      });

  @override
  Widget build(BuildContext context) {
    final done = _i >= _q.length;
    return Scaffold(
      backgroundColor: AppTheme.washed,
      appBar: AppBar(
        backgroundColor: AppTheme.washed,
        foregroundColor: AppTheme.ink,
        elevation: 0,
        title: Text(done ? '${widget.title} 끝' : '${widget.title} ${_i + 1} / ${_q.length}${_round > 1 ? ' · 다시 $_round바퀴' : ''}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: done ? _result() : _card(_q[_i]),
        ),
      ),
    );
  }

  Widget _result() => Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text('🎉', textAlign: TextAlign.center, style: TextStyle(fontSize: 48)),
        const SizedBox(height: 8),
        Text('${widget.cards.length}낱말을 모두 알아요', textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppTheme.ink)),
        const SizedBox(height: 24),
        FilledButton(key: const ValueKey('wordflash-close'), onPressed: () => Navigator.pop(context), child: const Text('닫기')),
        const SizedBox(height: 8),
        OutlinedButton(onPressed: _restart, child: const Text('처음부터 다시')),
      ]);

  Widget _card(WordCard c) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        LinearProgressIndicator(value: _i / _q.length, minHeight: 4, color: AppTheme.accent, backgroundColor: AppTheme.card),
        const SizedBox(height: 16),
        Expanded(
          child: Material(
            key: const ValueKey('wordflash-card'),
            color: _open ? AppTheme.ink : AppTheme.paper,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: const BorderSide(color: AppTheme.line)),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: _flip,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: _open
                      ? Column(mainAxisSize: MainAxisSize.min, children: [
                          Text(c.vi, textAlign: TextAlign.center, style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w900, color: Colors.white)),
                          if (c.rd.isNotEmpty && AppPrefs.showRead.value) Padding(padding: const EdgeInsets.only(top: 6), child: Text(c.rd, style: const TextStyle(fontSize: 15, color: Colors.white70))),
                          const SizedBox(height: 12),
                          Text(c.ko, textAlign: TextAlign.center, style: const TextStyle(fontSize: 16, color: Colors.white70)),
                          const SizedBox(height: 14),
                          const Icon(Icons.volume_up, color: Colors.white54),
                        ])
                      : Column(mainAxisSize: MainAxisSize.min, children: [
                          const Text('뜻을 보고 그리스어로 말해 보기', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppTheme.muted)),
                          const SizedBox(height: 14),
                          // 낱말 그림이 있으면 뜻 위에(없으면 글자만)
                          FutureBuilder<String?>(
                            key: ValueKey('wordflash-art-${c.vi}'),
                            future: ArtService.instance.urlFor(c.vi),
                            builder: (context, s) => s.data == null
                                ? const SizedBox.shrink()
                                : Padding(
                                    padding: const EdgeInsets.only(bottom: 14),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(16),
                                      child: Image(image: artProvider(s.data!), width: 190, height: 190, fit: BoxFit.cover, errorBuilder: (_, _, _) => const SizedBox.shrink()),
                                    ),
                                  ),
                          ),
                          Text(c.ko, textAlign: TextAlign.center, style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: AppTheme.ink)),
                          const SizedBox(height: 14),
                          const Text('누르면 뒤집어요', style: TextStyle(fontSize: 12, color: AppTheme.muted)),
                        ]),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(child: SizedBox(height: 50, child: OutlinedButton(key: const ValueKey('wordflash-no'), onPressed: () => _next(false), child: const Text('몰라요', style: TextStyle(fontWeight: FontWeight.w800))))),
          const SizedBox(width: 10),
          Expanded(child: SizedBox(height: 50, child: FilledButton(key: const ValueKey('wordflash-yes'), onPressed: () => _next(true), child: const Text('알아요', style: TextStyle(fontWeight: FontWeight.w800))))),
        ]),
      ]);
}
