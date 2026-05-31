import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../data/models/sentence.dart';
import '../data/repositories/sentence_repository.dart';
import '../widgets/dream_sky.dart';

/// R1 회화 플래시카드 — 단계별(1 기능어 / 2 종결사 / 3·4 응용).
/// 앞=한국어(뜻) → 탭하면 3D 플립 → 뒤=베트남어(정답). 빈도순·난이도순.
class FlashcardScreen extends StatefulWidget {
  const FlashcardScreen({super.key});

  @override
  State<FlashcardScreen> createState() => _FlashcardScreenState();
}

class _FlashcardScreenState extends State<FlashcardScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _flip;
  List<Sentence> _all = [];
  List<Sentence> _deck = [];
  int _stage = 1;
  int _idx = 0;
  bool _front = true; // true=한국어 보임

  static const _stages = [
    (1, '1단계 · 기능어'),
    (2, '2단계 · 종결사'),
    (3, '응용 (준비중)'),
  ];

  @override
  void initState() {
    super.initState();
    _flip = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 360));
    SentenceRepository.instance.load().then((v) {
      if (!mounted) return;
      setState(() {
        _all = v;
        _selectStage(1);
      });
    });
  }

  @override
  void dispose() {
    _flip.dispose();
    super.dispose();
  }

  void _selectStage(int s) {
    _stage = s;
    _deck = _all.where((e) => e.stage == s).toList();
    _idx = 0;
    _front = true;
    _flip.value = 0;
    setState(() {});
  }

  void _tapCard() {
    _front = !_front;
    if (_front) {
      _flip.reverse();
    } else {
      _flip.forward();
    }
  }

  void _go(int delta) {
    if (_deck.isEmpty) return;
    setState(() {
      _idx = (_idx + delta) % _deck.length;
      if (_idx < 0) _idx += _deck.length;
      _front = true;
      _flip.value = 0;
    });
  }

  void _shuffle() {
    setState(() {
      _deck.shuffle(math.Random(_idx + 7));
      _idx = 0;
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
                _stageTabs(),
                Expanded(child: _cardArea()),
                _controls(),
                const SizedBox(height: 10),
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
            icon: const Icon(Icons.close_rounded, color: AppTheme.spaceTop),
          ),
          const Spacer(),
          const Text('회화 · 레벨 1',
              style: TextStyle(
                  color: AppTheme.spaceTop,
                  fontSize: 18,
                  fontWeight: FontWeight.w800)),
          const Spacer(),
          const SizedBox(width: 48),
        ]),
      );

  Widget _stageTabs() {
    int countOf(int s) => _all.where((e) => e.stage == s).length;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      child: Row(
        children: _stages.map((t) {
          final active = t.$1 == _stage;
          final disabled = t.$1 == 3; // 응용 아직
          final cnt = countOf(t.$1);
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(disabled ? t.$2 : '${t.$2} ($cnt)'),
              selected: active,
              onSelected: disabled ? null : (_) => _selectStage(t.$1),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _cardArea() {
    if (_deck.isEmpty) {
      return const Center(
          child: Text('이 단계는 준비 중이에요.',
              style: TextStyle(color: Colors.black54, fontSize: 15)));
    }
    final s = _deck[_idx];
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 6, 22, 6),
      child: Column(
        children: [
          const SizedBox(height: 6),
          Text('${_idx + 1} / ${_deck.length}',
              style: const TextStyle(color: Colors.black45, fontSize: 13)),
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
                            child: _face(s, front: false),
                          )
                        : _face(s, front: true),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  // 프로토타입: 모든 앞면에 이 실사 1장(호치민 석양). 검증 후 문장별 이미지로 교체.
  static const _protoImage = 'assets/images/proto_scene.jpg';

  Widget _face(Sentence s, {required bool front}) {
    final deco = BoxDecoration(
      color: front
          ? Colors.white.withValues(alpha: 0.72)
          : AppTheme.violet.withValues(alpha: 0.92),
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: Colors.white.withValues(alpha: 0.85), width: 2),
      boxShadow: [
        BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 18,
            offset: const Offset(0, 8)),
      ],
    );

    if (front) {
      return Container(
        width: double.infinity,
        clipBehavior: Clip.antiAlias,
        decoration: deco,
        child: Column(
          children: [
            // 사진 윈도우 (상단)
            Expanded(
              flex: 5,
              child: Image.asset(_protoImage,
                  width: double.infinity, fit: BoxFit.cover),
            ),
            // 텍스트 (하단)
            Expanded(
              flex: 4,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('한국어',
                          style: TextStyle(
                              color: Colors.black38,
                              fontSize: 12,
                              fontWeight: FontWeight.w800)),
                      const SizedBox(height: 8),
                      Text(s.ko,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              color: AppTheme.spaceTop,
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              height: 1.3)),
                      const SizedBox(height: 10),
                      const Text('탭 → 베트남어',
                          style: TextStyle(color: Colors.black26, fontSize: 13)),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }
    // 뒷면 (정답)
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: deco,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('Tiếng Việt · ${s.freq}회',
                style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.7),
                    fontSize: 12,
                    fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            Text(s.vi,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 30,
                    fontWeight: FontWeight.w900,
                    height: 1.25)),
            const SizedBox(height: 12),
            Text(s.ko,
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85), fontSize: 15)),
          ],
        ),
      ),
    );
  }

  Widget _controls() {
    final hasDeck = _deck.isNotEmpty;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _roundBtn(Icons.chevron_left_rounded, hasDeck ? () => _go(-1) : null),
          _roundBtn(Icons.shuffle_rounded, hasDeck ? _shuffle : null),
          // TTS (vbee.ai) — 추후 연결
          _roundBtn(Icons.volume_up_rounded, hasDeck
              ? () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                  content: Text('음성(vbee.ai) 준비 중'),
                  duration: Duration(milliseconds: 900)))
              : null),
          _roundBtn(Icons.chevron_right_rounded, hasDeck ? () => _go(1) : null,
              primary: true),
        ],
      ),
    );
  }

  Widget _roundBtn(IconData icon, VoidCallback? onTap, {bool primary = false}) {
    return Material(
      color: onTap == null
          ? Colors.black12
          : primary
              ? AppTheme.violet
              : Colors.white.withValues(alpha: 0.7),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Icon(icon,
              color: primary ? Colors.white : AppTheme.spaceTop, size: 26),
        ),
      ),
    );
  }
}
