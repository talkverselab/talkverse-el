import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../widgets/starfield.dart';
import '../widgets/character_avatar.dart';

/// 하단 우주를 누르면 줌인되어 들어오는 화면.
/// 레벨1로 "가고 있는" 작은 캐릭터 + 회화 다이얼로그 4단계 진행.
class LevelJourneyScreen extends StatelessWidget {
  final int level;
  final int completedStages; // 0~4
  const LevelJourneyScreen(
      {super.key, this.level = 1, this.completedStages = 1});

  static const _stages = [
    ('첫 인사', 'Chào hỏi'),
    ('자기소개', 'Giới thiệu'),
    ('일상 질문', 'Hỏi thăm'),
    ('마무리 인사', 'Tạm biệt'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Starfield(
        starCount: 110,
        gradient: AppTheme.purpleGradient,
        child: SafeArea(
          child: Column(
            children: [
              _bar(context),
              Expanded(child: _path(context)),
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
          Text('Level $level · 회화 여정',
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

  Widget _path(BuildContext context) {
    return LayoutBuilder(builder: (context, cons) {
      final h = cons.maxHeight;
      final w = cons.maxWidth;
      // 4단계 노드 위치(지그재그로 올라감, 아래→위)
      final nodes = <Offset>[];
      for (int i = 0; i < 4; i++) {
        final t = i / 3;
        final y = h * (0.86 - t * 0.66);
        final x = w * (0.5 + (i.isEven ? -0.22 : 0.22));
        nodes.add(Offset(x, y));
      }
      // 작은 캐릭터: 현재 진행 노드로 "가고 있는" 위치(노드 사이 보간)
      final progress = completedStages.clamp(0, 4).toDouble();
      final segT = progress / 4;
      final charPos = Offset(
        w * (0.5 + (segT < 0.99 ? 0.1 : 0.0)),
        h * (0.86 - segT * 0.66),
      );

      return Stack(
        children: [
          // 경로 선
          Positioned.fill(
            child: CustomPaint(
              painter: _PathPainter(nodes, completedStages),
            ),
          ),
          // 단계 노드
          for (int i = 0; i < 4; i++)
            Positioned(
              left: nodes[i].dx - 34,
              top: nodes[i].dy - 34,
              child: _StageNode(
                index: i,
                title: _stages[i].$1,
                sub: _stages[i].$2,
                done: i < completedStages,
                current: i == completedStages,
                onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('${_stages[i].$1} — 회화 다이얼로그 준비 중'),
                    duration: const Duration(milliseconds: 1000),
                  ),
                ),
              ),
            ),
          // 가고 있는 작은 캐릭터
          Positioned(
            left: charPos.dx - 34,
            top: charPos.dy - 92,
            child: const SizedBox(
              width: 68,
              height: 92,
              child: CharacterAvatar(tier: 1),
            ),
          ),
          // 하단 진행 요약
          Positioned(
            left: 20,
            right: 20,
            bottom: 16,
            child: Container(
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
                  Text('회화 $completedStages / 4 완료',
                      style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 15)),
                  const Spacer(),
                  Text('${(completedStages / 4 * 100).round()}%',
                      style: const TextStyle(
                          color: AppTheme.gold,
                          fontWeight: FontWeight.w800,
                          fontSize: 16)),
                ],
              ),
            ),
          ),
        ],
      );
    });
  }
}

class _StageNode extends StatelessWidget {
  final int index;
  final String title, sub;
  final bool done, current;
  final VoidCallback onTap;
  const _StageNode({
    required this.index,
    required this.title,
    required this.sub,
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
