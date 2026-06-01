import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../widgets/dream_sky.dart';
import '../widgets/character_avatar.dart';
import '../widgets/tiny_planet.dart';
import 'flashcard_screen.dart';

/// 회화 여정: 용사가 길을 따라 **목적지 행성**까지 올라간다.
/// 한 단계(레벨)를 깰 때마다 길목의 **장애물(바위/나무)을 하나씩 부수며** 전진.
class LevelJourneyScreen extends StatefulWidget {
  final int level;
  final int completedStages; // 0~4
  final Color color; // 목적지 행성 색(레벨 색)
  final bool usesFlashcards; // Level 1: 장애물 = R1 플래시카드 단계
  const LevelJourneyScreen({
    super.key,
    this.level = 1,
    this.completedStages = 1,
    this.color = AppTheme.auroraPink,
    this.usesFlashcards = false,
  });

  @override
  State<LevelJourneyScreen> createState() => _LevelJourneyScreenState();
}

class _LevelJourneyScreenState extends State<LevelJourneyScreen>
    with TickerProviderStateMixin {
  late final AnimationController _walk; // 다음 장애물로 걸어가는 진행
  late final AnimationController _bob; // 걸음 흔들림
  late final AnimationController _pulse; // 현재 장애물 강조 펄스

  static const _stagesDefault = [
    ('첫 인사', 'Chào hỏi'),
    ('자기소개', 'Giới thiệu'),
    ('일상 질문', 'Hỏi thăm'),
    ('마무리 인사', 'Tạm biệt'),
  ];
  // Level 1: 4 장애물 = R1 플래시카드 4단계.
  static const _stagesFlash = [
    ('기초 ①', '기능어·종결사'),
    ('기초 ②', '기능어·종결사'),
    ('응용 ③', 'R1 응용'),
    ('응용 ④', 'R1 응용'),
  ];
  List<(String, String)> get _stages =>
      widget.usesFlashcards ? _stagesFlash : _stagesDefault;

  @override
  void initState() {
    super.initState();
    _walk = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 2600))
      ..repeat(reverse: true);
    _bob = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600))
      ..repeat(reverse: true);
    _pulse = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1100))
      ..repeat(reverse: true);
  }

  @override
  void dispose() {
    _walk.dispose();
    _bob.dispose();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: DreamSky(
        child: SafeArea(
          child: Column(
            children: [
              _bar(context),
              Expanded(child: _path()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 16, 0),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.close_rounded, color: AppTheme.spaceTop),
          ),
          const Spacer(),
          Text('Level ${widget.level} · 회화 여정',
              style: const TextStyle(
                  color: AppTheme.spaceTop,
                  fontSize: 18,
                  fontWeight: FontWeight.w800)),
          const Spacer(),
          const SizedBox(width: 48),
        ],
      ),
    );
  }

  void _tapObstacle(int i, int done) {
    // Level 1: 어느 장애물이든 해당 R1 플래시카드 단계로(학습 자유).
    if (widget.usesFlashcards) {
      Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => FlashcardScreen(initialStage: i + 1)));
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(i < done
            ? '${_stages[i].$1} — 이미 클리어! (복습 준비 중)'
            : i == done
                ? '${_stages[i].$1} — 회화 다이얼로그 준비 중'
                : '이전 단계를 먼저 깨야 해요'),
        duration: const Duration(milliseconds: 1100),
      ),
    );
  }

  Widget _path() {
    return LayoutBuilder(builder: (context, cons) {
      final h = cons.maxHeight;
      final w = cons.maxWidth;

      // 장애물 노드 4개(아래→위 지그재그)
      final nodes = <Offset>[];
      for (int i = 0; i < 4; i++) {
        final t = i / 3;
        final y = h * (0.80 - t * 0.52);
        final x = w * (0.5 + (i.isEven ? -0.20 : 0.20));
        nodes.add(Offset(x, y));
      }
      final start = Offset(w * 0.5, h * 0.93);
      final planet = Offset(w * 0.5, h * 0.13);
      // 경로 점들: 출발 → 장애물4 → 행성
      final pts = <Offset>[start, ...nodes, planet];
      final done = widget.completedStages.clamp(0, 4);

      return AnimatedBuilder(
        animation: Listenable.merge([_walk, _bob, _pulse]),
        builder: (context, _) {
          // 용사 위치: pts[done] → pts[done+1] 사이 보간(걷는 느낌)
          final fromIdx = done.clamp(0, pts.length - 2);
          final toIdx = (done + 1).clamp(0, pts.length - 1);
          final segT = Curves.easeInOut.transform(_walk.value);
          final base = Offset.lerp(pts[fromIdx], pts[toIdx], segT)!;
          final bob = -math.sin(_bob.value * math.pi) * 4;
          final charPos = base.translate(0, bob);

          return Stack(
            children: [
              // 길
              Positioned.fill(
                child: CustomPaint(painter: _PathPainter(pts, done)),
              ),
              // 목적지 행성 + 라벨
              Positioned(
                left: planet.dx - 48,
                top: planet.dy - 48,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TinyPlanet(size: 96, color: widget.color),
                    const SizedBox(height: 2),
                    _chip('목적지', strong: true),
                  ],
                ),
              ),
              // 장애물 4개
              for (int i = 0; i < 4; i++)
                Positioned(
                  left: nodes[i].dx - 38,
                  top: nodes[i].dy - 46,
                  child: _ObstacleNode(
                    title: _stages[i].$1,
                    type: i.isEven ? _ObsType.rock : _ObsType.tree,
                    state: i < done
                        ? _ObsState.broken
                        : (i == done || widget.usesFlashcards
                            ? _ObsState.current
                            : _ObsState.locked),
                    pulse: _pulse.value,
                    onTap: () => _tapObstacle(i, done),
                  ),
                ),
              // 걸어가는 용사
              Positioned(
                left: charPos.dx - 30,
                top: charPos.dy - 96,
                child: const SizedBox(
                  width: 60,
                  height: 84,
                  child: CharacterAvatar(tier: 1),
                ),
              ),
              Positioned(
                left: 20,
                right: 20,
                bottom: 16,
                child: _summary(done),
              ),
            ],
          );
        },
      );
    });
  }

  Widget _chip(String text, {bool strong = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: strong
            ? AppTheme.spaceTop.withValues(alpha: 0.85)
            : Colors.black.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(text,
          style: const TextStyle(
              color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
    );
  }

  Widget _summary(int done) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.black.withValues(alpha: 0.06)),
      ),
      child: Row(
        children: [
          const Icon(Icons.flag_rounded, color: AppTheme.violet),
          const SizedBox(width: 12),
          Text('장애물 $done / 4 격파',
              style: const TextStyle(
                  color: AppTheme.spaceTop,
                  fontWeight: FontWeight.w700,
                  fontSize: 15)),
          const Spacer(),
          Text('${(done / 4 * 100).round()}%',
              style: const TextStyle(
                  color: AppTheme.gold,
                  fontWeight: FontWeight.w800,
                  fontSize: 16)),
        ],
      ),
    );
  }
}

enum _ObsType { rock, tree }

enum _ObsState { broken, current, locked }

class _ObstacleNode extends StatelessWidget {
  final String title;
  final _ObsType type;
  final _ObsState state;
  final double pulse;
  final VoidCallback onTap;
  const _ObstacleNode({
    required this.title,
    required this.type,
    required this.state,
    required this.pulse,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isCurrent = state == _ObsState.current;
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 76,
            height: 76,
            child: CustomPaint(
              painter: _ObstaclePainter(type: type, state: state, pulse: pulse),
            ),
          ),
          const SizedBox(height: 2),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: isCurrent
                  ? AppTheme.violet.withValues(alpha: 0.9)
                  : Colors.black.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(title,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}

class _ObstaclePainter extends CustomPainter {
  final _ObsType type;
  final _ObsState state;
  final double pulse;
  _ObstaclePainter(
      {required this.type, required this.state, required this.pulse});

  @override
  void paint(Canvas c, Size s) {
    final w = s.width;
    final h = s.height;
    final cx = w / 2;
    final groundY = h * 0.82;

    // 현재 장애물: 펄스 글로우 링
    if (state == _ObsState.current) {
      final rg = w * (0.42 + 0.05 * math.sin(pulse * math.pi));
      c.drawCircle(
        Offset(cx, groundY - h * 0.12),
        rg,
        Paint()
          ..shader = RadialGradient(colors: [
            AppTheme.gold.withValues(alpha: 0.0),
            AppTheme.gold.withValues(alpha: 0.45),
            AppTheme.gold.withValues(alpha: 0.0),
          ], stops: const [
            0.0,
            0.7,
            1.0
          ]).createShader(Rect.fromCircle(
              center: Offset(cx, groundY - h * 0.12), radius: rg)),
      );
    }

    // 땅 그림자
    c.drawOval(
      Rect.fromCenter(
          center: Offset(cx, groundY), width: w * 0.6, height: h * 0.12),
      Paint()..color = Colors.black.withValues(alpha: 0.10),
    );

    final dim = state == _ObsState.locked;
    if (type == _ObsType.rock) {
      _rock(c, w, h, cx, groundY, broken: state == _ObsState.broken, dim: dim);
    } else {
      _tree(c, w, h, cx, groundY, broken: state == _ObsState.broken, dim: dim);
    }

    // 격파 완료 체크
    if (state == _ObsState.broken) {
      final cc = Offset(w * 0.74, h * 0.26);
      c.drawCircle(cc, w * 0.13, Paint()..color = AppTheme.gold);
      final p = Path()
        ..moveTo(cc.dx - w * 0.06, cc.dy)
        ..lineTo(cc.dx - w * 0.01, cc.dy + w * 0.05)
        ..lineTo(cc.dx + w * 0.07, cc.dy - w * 0.05);
      c.drawPath(
        p,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.03
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }
  }

  Color _g(Color base, bool dim) =>
      dim ? Color.lerp(base, const Color(0xFF9AA0B0), 0.6)! : base;

  void _rock(Canvas c, double w, double h, double cx, double gy,
      {required bool broken, required bool dim}) {
    final light = _g(const Color(0xFFB9C0CC), dim);
    final mid = _g(const Color(0xFF8C95A6), dim);
    final dark = _g(const Color(0xFF646E80), dim);
    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [light, mid, dark],
      ).createShader(Rect.fromLTWH(cx - w * 0.3, gy - h * 0.5, w * 0.6, h * 0.5));

    if (!broken) {
      // 온전한 바위(둥근 다각형)
      final p = Path()
        ..moveTo(cx - w * 0.26, gy)
        ..lineTo(cx - w * 0.30, gy - h * 0.22)
        ..lineTo(cx - w * 0.12, gy - h * 0.42)
        ..lineTo(cx + w * 0.14, gy - h * 0.40)
        ..lineTo(cx + w * 0.30, gy - h * 0.18)
        ..lineTo(cx + w * 0.26, gy)
        ..close();
      c.drawPath(p, paint);
      // 하이라이트
      c.drawCircle(Offset(cx - w * 0.08, gy - h * 0.28), w * 0.05,
          Paint()..color = Colors.white.withValues(alpha: 0.25));
    } else {
      // 부서진 바위(조각들)
      c.drawPath(
        Path()
          ..moveTo(cx - w * 0.24, gy)
          ..lineTo(cx - w * 0.26, gy - h * 0.16)
          ..lineTo(cx - w * 0.10, gy - h * 0.20)
          ..lineTo(cx - w * 0.04, gy)
          ..close(),
        paint,
      );
      c.drawPath(
        Path()
          ..moveTo(cx + w * 0.02, gy)
          ..lineTo(cx + w * 0.06, gy - h * 0.14)
          ..lineTo(cx + w * 0.22, gy - h * 0.12)
          ..lineTo(cx + w * 0.24, gy)
          ..close(),
        paint,
      );
    }
  }

  void _tree(Canvas c, double w, double h, double cx, double gy,
      {required bool broken, required bool dim}) {
    final trunk = _g(const Color(0xFF8A5A3B), dim);
    final leaf = _g(const Color(0xFF49B36B), dim);
    final leafHi = _g(const Color(0xFF74D193), dim);

    if (!broken) {
      // 줄기
      c.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromCenter(
                center: Offset(cx, gy - h * 0.12),
                width: w * 0.09,
                height: h * 0.30),
            Radius.circular(w * 0.04)),
        Paint()..color = trunk,
      );
      // 잎(둥근 세 덩이)
      c.drawCircle(Offset(cx, gy - h * 0.42), w * 0.20, Paint()..color = leaf);
      c.drawCircle(
          Offset(cx - w * 0.15, gy - h * 0.32), w * 0.13, Paint()..color = leaf);
      c.drawCircle(
          Offset(cx + w * 0.15, gy - h * 0.32), w * 0.13, Paint()..color = leaf);
      c.drawCircle(Offset(cx - w * 0.06, gy - h * 0.48), w * 0.07,
          Paint()..color = leafHi);
    } else {
      // 그루터기 + 떨어진 잎
      c.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromCenter(
                center: Offset(cx, gy - h * 0.07),
                width: w * 0.16,
                height: h * 0.16),
            Radius.circular(w * 0.03)),
        Paint()..color = trunk,
      );
      c.drawCircle(Offset(cx, gy - h * 0.15), w * 0.07,
          Paint()..color = const Color(0xFFB07A4F));
      c.drawCircle(
          Offset(cx - w * 0.22, gy - h * 0.02), w * 0.05, Paint()..color = leaf);
      c.drawCircle(
          Offset(cx + w * 0.20, gy - h * 0.01), w * 0.045, Paint()..color = leaf);
    }
  }

  @override
  bool shouldRepaint(covariant _ObstaclePainter old) =>
      old.state != state || old.type != type || old.pulse != pulse;
}

class _PathPainter extends CustomPainter {
  final List<Offset> pts;
  final int done; // 격파한 장애물 수
  _PathPainter(this.pts, this.done);

  @override
  void paint(Canvas c, Size s) {
    for (int i = 0; i < pts.length - 1; i++) {
      // pts: [start, obs0, obs1, obs2, obs3, planet]
      // i번째 구간이 obs(i)에 도달하는 구간. i<done 이면 통과 완료(골드).
      final passed = i < done;
      final paint = Paint()
        ..color = passed
            ? AppTheme.gold
            : Colors.black.withValues(alpha: 0.16)
        ..strokeWidth = passed ? 6 : 5
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;
      c.drawLine(pts[i], pts[i + 1], paint);
    }
  }

  @override
  bool shouldRepaint(covariant _PathPainter old) => old.done != done;
}
