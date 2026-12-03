import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart' hide Text;
import '../core/tr_text.dart';

import '../core/app_prefs.dart';
import '../core/memorized_store.dart';
import '../core/speech_service.dart';
import '../core/theme.dart';
import '../data/models/scene_card.dart';
import '../data/repositories/scene_card_repository.dart';
import '../widgets/dialect_toggle.dart';
import '../widgets/dream_sky.dart';

/// 카페·펍·클럽 회화 플래시카드 — 자주 쓰는 200문장.
/// 카테고리 칩으로 필터. 앞=한국어 → 탭 플립 → 뒤=베트남어 + [독음] + 발음(남부 여성).
/// "한글 보고 베트남어 말하기" 산출형.
class SceneFlashcardScreen extends StatefulWidget {
  /// 처음 고를 카테고리(cafe·pub·club·praise·date) — 회화 주제 목록 사이에 낀 문장 카드에서 열 때.
  final String initialCat;
  const SceneFlashcardScreen({super.key, this.initialCat = 'all'});

  @override
  State<SceneFlashcardScreen> createState() => _SceneFlashcardScreenState();
}

class _SceneFlashcardScreenState extends State<SceneFlashcardScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _flip;
  List<SceneCat> _cats = [];
  List<SceneCard> _all = [];
  List<SceneCard> _deck = [];
  String _cat = 'all';
  int _idx = 0;
  bool _front = true;
  Timer? _ttsTimer;

  // 한글 독음 — 전역 설정(AppPrefs)과 동기화 (모든 메뉴 공용 토글).
  bool get _showRead => AppPrefs.showRead.value;
  void _onReadChanged() => setState(() {});

  @override
  void initState() {
    super.initState();
    MemorizedStore.load().then((_) {
      if (mounted) setState(() {});
    });
    AppPrefs.showRead.addListener(_onReadChanged);
    _flip = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 360));
    SceneCardRepository.instance.load().then((deck) {
      if (!mounted) return;
      setState(() {
        _cats = deck.cats;
        _all = deck.cards;
        _selectCat(deck.cats.any((c) => c.key == widget.initialCat) ? widget.initialCat : 'all');
      });
    });
  }

  @override
  void dispose() {
    AppPrefs.showRead.removeListener(_onReadChanged);
    _ttsTimer?.cancel();
    SpeechService.instance.stop();
    _flip.dispose();
    super.dispose();
  }

  void _stopAudio() {
    _ttsTimer?.cancel();
    SpeechService.instance.stop();
  }

  void _selectCat(String cat) {
    _stopAudio();
    _cat = cat;
    _deck = cat == 'all'
        ? List.of(_all)
        : _all.where((c) => c.cat == cat).toList();
    _idx = 0;
    _front = true;
    _flip.value = 0;
    setState(() {});
  }

  SceneCard? get _cur => _deck.isEmpty ? null : _deck[_idx];

  void _speakSoon() {
    _ttsTimer?.cancel();
    final c = _cur;
    if (c == null) return;
    _ttsTimer = Timer(const Duration(seconds: 1),
        () => SpeechService.instance.speak(c.vi));
  }

  void _tapCard() {
    if (_deck.isEmpty) return;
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
    if (_deck.isEmpty) return;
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
                _catTabs(),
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
          const Spacer(),
          const Text('문장 카드',
              style: TextStyle(
                  color: AppTheme.ink,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4)),
          const Spacer(),
          const SizedBox(width: 48),
        ]),
      );

  Widget _catTabs() {
    int countOf(String key) =>
        key == 'all' ? _all.length : _all.where((c) => c.cat == key).length;
    final tabs = <(String, String)>[
      ('all', '전체'),
      for (final c in _cats) (c.key, '${c.emoji} ${c.label}'),
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Row(
        children: tabs.map((t) {
          final active = t.$1 == _cat;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text('${t.$2} (${countOf(t.$1)})'),
              selected: active,
              onSelected: (_) => _selectCat(t.$1),
              labelStyle: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: active ? AppTheme.washed : AppTheme.ink2),
              selectedColor: AppTheme.ink,
              visualDensity: VisualDensity.compact,
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _cardArea() {
    final c = _cur;
    if (c == null) {
      return const Center(
        child: Text('카드가 없어요.',
            style: TextStyle(color: AppTheme.muted, fontSize: 15)),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 4, 22, 6),
      child: Column(
        children: [
          Row(
            children: [
              Text('${_idx + 1} / ${_deck.length}',
                  style: const TextStyle(color: AppTheme.muted, fontSize: 13)),
              const Spacer(),
              const DialectToggle(),
              const SizedBox(width: 6),
              _readToggle(),
            ],
          ),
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
                            child: _face(c, front: false),
                          )
                        : _face(c, front: true),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _readToggle() {
    return GestureDetector(
      onTap: AppPrefs.toggleShowRead,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: _showRead ? AppTheme.ink : AppTheme.paper,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: _showRead ? AppTheme.ink : AppTheme.line),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(
              _showRead
                  ? Icons.visibility_rounded
                  : Icons.visibility_off_rounded,
              size: 14,
              color: _showRead ? AppTheme.washed : AppTheme.muted),
          const SizedBox(width: 5),
          Text('독음',
              style: TextStyle(
                  color: _showRead ? AppTheme.washed : AppTheme.ink2,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700)),
        ]),
      ),
    );
  }

  Widget _face(SceneCard c, {required bool front}) {
    final deco = BoxDecoration(
      color: front ? AppTheme.paper : AppTheme.ink,
      borderRadius: BorderRadius.circular(AppTheme.rXl),
      border: Border.all(
          color: front ? AppTheme.line : Colors.transparent, width: 1.5),
      boxShadow: AppTheme.shadow,
    );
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
              Text(c.ko,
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
            Text('Ελληνικά · ${c.focus}',
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: AppTheme.washed.withValues(alpha: 0.7),
                    fontSize: 12,
                    fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            Text(c.vi,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: AppTheme.washed,
                    fontSize: 25,
                    fontWeight: FontWeight.w900,
                    height: 1.25)),
            if (_showRead && c.read.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text('[ ${c.read} ]',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: AppTheme.green2,
                      fontSize: 15,
                      fontWeight: FontWeight.w700)),
            ],
            const SizedBox(height: 12),
            Text(c.ko,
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
    final has = _deck.isNotEmpty;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _roundBtn(Icons.chevron_left_rounded, has ? () => _go(-1) : null),
          _roundBtn(
              Icons.volume_up_rounded,
              has ? () => SpeechService.instance.speak(_cur!.vi) : null),
          ValueListenableBuilder<int>(
            valueListenable: MemorizedStore.version,
            builder: (context, _, _) {
              final memorized =
                  has && MemorizedStore.contains(_cur!.vi);
              return _roundBtn(
                memorized
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                has ? () => MemorizedStore.toggle(_cur!.vi) : null,
              );
            },
          ),
          _roundBtn(Icons.chevron_right_rounded, has ? () => _go(1) : null,
              primary: true),
        ],
      ),
    );
  }

  Widget _roundBtn(IconData icon, VoidCallback? onTap, {bool primary = false}) {
    return Material(
      color: onTap == null
          ? AppTheme.line
          : primary
              ? AppTheme.ink
              : AppTheme.paper,
      shape: onTap != null && !primary
          ? const CircleBorder(side: BorderSide(color: AppTheme.line))
          : const CircleBorder(),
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
