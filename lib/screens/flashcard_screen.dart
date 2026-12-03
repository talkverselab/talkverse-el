import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart' hide Text;
import '../core/tr_text.dart';

import '../core/speech_service.dart';
import '../core/theme.dart';
import '../data/models/sentence.dart';
import '../data/repositories/sentence_repository.dart';
import '../widgets/dream_sky.dart';

/// R1 회화 플래시카드 — 1·2단계=기능어+종결사 통합(빈도순), 3·4단계=응용,
/// 5~8단계=플러팅(첫만남, anh→em 고정).
/// 앞=한국어(뜻) → 탭하면 3D 플립 → 뒤=베트남어(정답). 빈도순·난이도순.
class FlashcardScreen extends StatefulWidget {
  final int initialStage; // 여정에서 장애물 단계로 진입
  const FlashcardScreen({super.key, this.initialStage = 5});

  @override
  State<FlashcardScreen> createState() => _FlashcardScreenState();
}

class _FlashcardScreenState extends State<FlashcardScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _flip;
  List<Sentence> _all = [];
  List<Sentence> _deck = [];
  int _stage = 5;
  int _idx = 0;
  bool _front = true; // true=한국어 보임
  Timer? _ttsTimer; // 뒤집기 후 1초 지연 발음용
  int _known = 0; // 이번 단계에서 '알아요' 처리한 수
  String _rel = 'peer'; // 선택한 호칭 관계(자기자신·상대방)

  // 옛 1~4단계(기초·응용)는 2026-11-02 저작권 정리로 삭제 — 자체 작문으로 다시 채우면 여기에 되살린다.
  static const _stages = [
    (5, '5단계 · 첫인사'),
    (6, '6단계 · 칭찬'),
    (7, '7단계 · 질문'),
    (8, '8단계 · 데이트'),
  ];

  // 호칭 관계 프리셋(코어 5종). el_r1_sentences.json 의 variants.rel 과 일치.
  // (rel, 칩라벨=베트남어 짝, 한국어 설명)
  static const _rels = [
    ('peer', 'tôi·bạn', '또래·중립'),
    ('to_anh', 'em·anh', '내가 손아래 → 손위 남성'),
    ('to_chi', 'em·chị', '내가 손아래 → 손위 여성'),
    ('as_anh', 'anh·em', '내가 손위 남성 → 손아래'),
    ('as_chi', 'chị·em', '내가 손위 여성 → 손아래'),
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
        final has = _stages.map((t) => t.$1).where((s) => v.any((e) => e.stage == s)).toList();
        _selectStage(has.isEmpty || has.contains(widget.initialStage) ? widget.initialStage : has.first);
      });
    });
  }

  @override
  void dispose() {
    _ttsTimer?.cancel();
    SpeechService.instance.stop();
    _flip.dispose();
    super.dispose();
  }

  void _stopAudio() {
    _ttsTimer?.cancel();
    SpeechService.instance.stop();
  }

  void _selectStage(int s) {
    _stopAudio();
    _stage = s;
    _deck = _all.where((e) => e.stage == s).toList();
    _idx = 0;
    _known = 0;
    _front = true;
    _flip.value = 0;
    setState(() {});
  }

  /// 뒤집어 베트남어가 보이면 1초 뒤 자동 발음.
  void _speakSoon() {
    _ttsTimer?.cancel();
    if (_deck.isEmpty) return;
    final vi = _deck[_idx].viFor(_rel);
    _ttsTimer = Timer(const Duration(seconds: 1), () {
      SpeechService.instance.speak(vi);
    });
  }

  /// 호칭 관계 변경 — 뒷면(정답)이 보이는 중이면 새 호칭으로 다시 발음.
  void _selectRel(String rel) {
    if (rel == _rel) return;
    setState(() => _rel = rel);
    if (!_front) _speakSoon();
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

  /// '알아요' — 현재 카드를 이번 단계에서 빼고 다음으로.
  void _know() {
    if (_deck.isEmpty) return;
    _stopAudio();
    setState(() {
      _deck.removeAt(_idx);
      _known++;
      if (_deck.isNotEmpty) _idx = _idx % _deck.length;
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
                _relTabs(),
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
            icon: const Icon(Icons.close_rounded, color: AppTheme.ink),
          ),
          const Spacer(),
          const Text('회화 · 플래시카드',
              style: TextStyle(
                  color: AppTheme.ink,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4)),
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
        children: _stages.where((t) => countOf(t.$1) > 0).map((t) { // 문장 없는 단계는 숨김(심사 2.1)
          final active = t.$1 == _stage;
          final cnt = countOf(t.$1);
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text('${t.$2} ($cnt)'),
              selected: active,
              onSelected: (_) => _selectStage(t.$1),
            ),
          );
        }).toList(),
      ),
    );
  }

  /// 호칭 관계 선택(코어 5종). 자기자신·상대방 호칭이 함께 바뀐다.
  /// 5~8단계(플러팅)는 anh→em 고정이라 칩을 숨긴다.
  Widget _relTabs() {
    if (_stage >= 5) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(18, 0, 18, 2),
          child: Text('호칭 (나·상대)',
              style: TextStyle(
                  color: AppTheme.muted,
                  fontSize: 11,
                  fontWeight: FontWeight.w800)),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 4),
          child: Row(
            children: _rels.map((r) {
              final active = r.$1 == _rel;
              return Padding(
                padding: const EdgeInsets.only(right: 7),
                child: Tooltip(
                  message: r.$3,
                  child: ChoiceChip(
                    label: Text(r.$2),
                    labelStyle: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: active ? AppTheme.washed : AppTheme.ink2),
                    selectedColor: AppTheme.ink,
                    visualDensity: VisualDensity.compact,
                    selected: active,
                    onSelected: (_) => _selectRel(r.$1),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _cardArea() {
    if (_deck.isEmpty) {
      final done = _known > 0;
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Text(
              done
                  ? '이 단계 $_known문장 다 알아요! 🎉\n단계 탭을 다시 누르면 처음부터.'
                  : '',
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: AppTheme.ink2, fontSize: 16, height: 1.5)),
        ),
      );
    }
    final s = _deck[_idx];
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

  Widget _face(Sentence s, {required bool front}) {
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
              const Text('한국어',
                  style: TextStyle(
                      color: AppTheme.muted,
                      fontSize: 13,
                      fontWeight: FontWeight.w800)),
              const SizedBox(height: 14),
              Text(s.ko,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: AppTheme.ink,
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                      height: 1.3)),
              const SizedBox(height: 16),
              Text('탭 → 그리스어',
                  style: TextStyle(
                      color: AppTheme.muted.withValues(alpha: 0.7),
                      fontSize: 13)),
            ],
          ),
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
            // freq=0 은 코퍼스 빈도가 없는 문장(플러팅 팩) — 횟수 숨김.
            Text(s.freq > 0 ? 'Ελληνικά · ${s.freq}회' : 'Ελληνικά',
                style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.7),
                    fontSize: 12,
                    fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            Text(s.viFor(_rel),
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
          // TTS: vbee.ai mp3 우선, 없으면 기기 내장 베트남어 음성.
          _roundBtn(Icons.volume_up_rounded,
              hasDeck
                  ? () => SpeechService.instance.speak(_deck[_idx].viFor(_rel))
                  : null),
          // 알아요 — 현재 카드를 빼고 다음으로.
          _knowBtn(hasDeck ? _know : null),
          _roundBtn(Icons.chevron_right_rounded, hasDeck ? () => _go(1) : null,
              primary: true),
        ],
      ),
    );
  }

  /// '알아요' 알약 버튼 — 체크 + 라벨 (daydream 파스텔 그린 + 잉크).
  Widget _knowBtn(VoidCallback? onTap) {
    final enabled = onTap != null;
    return Material(
      color: enabled ? AppTheme.green : AppTheme.line,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.check_rounded,
                  color: enabled ? AppTheme.ink : AppTheme.muted, size: 22),
              const SizedBox(width: 5),
              Text('알아요',
                  style: TextStyle(
                      color: enabled ? AppTheme.ink : AppTheme.muted,
                      fontSize: 15,
                      fontWeight: FontWeight.w800)),
            ],
          ),
        ),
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
          padding: const EdgeInsets.all(12),
          child: Icon(icon,
              color: primary ? AppTheme.washed : AppTheme.ink2, size: 26),
        ),
      ),
    );
  }
}
