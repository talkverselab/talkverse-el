import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../widgets/starfield.dart';
import '../widgets/character_avatar.dart';

/// 회화 여정: 레벨 안 4단계를 경로로. 작은 캐릭터가 다음 단계로 "걸어가는" 느낌.
class LevelJourneyScreen extends StatefulWidget {
  final int level;
  final int completedStages; // 0~4
  const LevelJourneyScreen(
      {super.key, this.level = 1, this.completedStages = 1});

  @override
  State<LevelJourneyScreen> createState() => _LevelJourneyScreenState();
}

class _LevelJourneyScreenState extends State<LevelJourneyScreen>
    with TickerProviderStateMixin {
  late final AnimationController _walk; // 다음 노드로 걸어가는 진행
  late final AnimationController _bob; // 위아래 걸음 흔들림

  static const _stages = [
    ('첫 인사', 'Chào hỏi'),
    ('자기소개', 'Giới thiệu'),
    ('일상 질문', 'Hỏi thăm'),
    ('마무리 인사', 'Tạm biệt'),
  ];

  @override
  void initState() {
    super.initState();
    _walk = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 2600))
      ..repeat(reverse: true); // 완료노드 ↔ 다음노드 사이를 천천히 왕복(걷는 느낌)
    _bob = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600))
      ..repeat(reverse: true);
  }

  @override
  void dispose() {
    _walk.dispose();
    _bob.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Starfield(
        starCount: 110,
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
            icon: const Icon(Icons.close_rounded, color: Colors.white),
          ),
          const Spacer(),
          Text('Level ${widget.level} · 회화 여정',
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w800)),
          const Spacer(),
          const SizedBox(width: 48),
        ],
      ),
    );
  }

  Widget _path() {
    return LayoutBuilder(builder: (context, cons) {
      final h = cons.maxHeight;
      final w = cons.maxWidth;
      // 4단계 노드(아래→위 지그재그)
      final nodes = <Offset>[];
      for (int i = 0; i < 4; i++) {
        final t = i / 3;
        final y = h * (0.84 - t * 0.62);
        final x = w * (0.5 + (i.isEven ? -0.22 : 0.22));
        nodes.add(Offset(x, y));
      }
      final done = widget.completedStages.clamp(0, 4);

      return AnimatedBuilder(
        animation: Listenable.merge([_walk, _bob]),
        builder: (context, _) {
          // 걷는 위치: 마지막 완료 노드 → 다음 노드 사이를 _walk 비율로 보간
          final fromIdx = (done - 1).clamp(0, 3);
          final toIdx = done.clamp(0, 3);
          final segT = (fromIdx == toIdx) ? 0.0 : Curves.easeInOut
              .transform(_walk.value);
          final base = Offset.lerp(nodes[fromIdx], nodes[toIdx], segT)!;
          final bob = -math.sin(_bob.value * math.pi) * 4; // 걸음 흔들림
          final charPos = base.translate(0, bob);

          return Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(painter: _PathPainter(nodes, done)),
              ),
              for (int i = 0; i < 4; i++)
                Positioned(
                  left: nodes[i].dx - 34,
                  top: nodes[i].dy - 34,
                  child: _StageNode(
                    index: i,
                    title: _stages[i].$1,
                    done: i < done,
                    current: i == done,
                    onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('${_stages[i].$1} — 회화 다이얼로그 준비 중'),
                        duration: const Duration(milliseconds: 1000),
                      ),
                    ),
                  ),
                ),
              // 걸어가는 작은 캐릭터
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

  Widget _summary(int done) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
      ),
      child: Row(
        children: [
          const Icon(Icons.forum_rounded, color: AppTheme.auroraCyan),
          const SizedBox(width: 12),
          Text('회화 $done / 4 완료',
              style: const TextStyle(
                  color: Colors.white,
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

class _StageNode extends StatelessWidget {
  final int index;
  final String title;
  final bool done, current;
  final VoidCallback onTap;
  const _StageNode({
    required this.index,
    required this.title,
    required this.done,
    required this.current,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = done
        ? AppTheme.gold
        : current
            ? AppTheme.auroraCyan
            : Colors.white38;
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.10),
              border: Border.all(color: color, width: 3),
              boxShadow: current
                  ? [
                      BoxShadow(
                          color: AppTheme.auroraCyan.withValues(alpha: 0.5),
                          blurRadius: 16)
                    ]
                  : null,
            ),
            child: Center(
              child: done
                  ? const Icon(Icons.check_rounded,
                      color: AppTheme.gold, size: 30)
                  : Text('${index + 1}',
                      style: TextStyle(
                          color: color,
                          fontSize: 24,
                          fontWeight: FontWeight.w800)),
            ),
          ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.3),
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

class _PathPainter extends CustomPainter {
  final List<Offset> nodes;
  final int completed;
  _PathPainter(this.nodes, this.completed);

  @override
  void paint(Canvas c, Size s) {
    for (int i = 0; i < nodes.length - 1; i++) {
      final paint = Paint()
        ..color = (i < completed - 1
            ? AppTheme.gold
            : Colors.white.withValues(alpha: 0.25))
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;
      c.drawLine(nodes[i], nodes[i + 1], paint);
    }
  }

  @override
  bool shouldRepaint(covariant _PathPainter old) => old.completed != completed;
}
