import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/embed_env.dart';
import '../core/theme.dart';

/// 추상어 그림 — 점토 그림으로 그리기 어려운 기능어(là·của·thì·đã…)를 선·화살표 도식으로 보여 준다
/// (사용자 지시 2026-11-25 「추상화 단어는 줄과 화살표로 그려봐」). 원고 = `assets/data/words/abstract_glyphs.json`:
/// 100×100 칸 위의 도형 목록. 이름 끝의 `!` 는 강조색.
///   line·arrow·dash·darrow x1 y1 x2 y2 / dot·ring·dring cx cy r / rect·fill x y w h / loop cx cy r / text x y "글자"
class AbstractGlyphs {
  AbstractGlyphs._();
  static final AbstractGlyphs instance = AbstractGlyphs._();
  static const asset = 'assets/data/words/abstract_glyphs.json';

  Map<String, List<List<dynamic>>> _g = const {};
  Future<void>? _loading;
  Future<void> ensureLoaded() => _loading ??= _load();

  Future<void> _load() async {
    try {
      _g = parse(await loadAssetString(asset));
    } catch (_) {}
  }

  static Map<String, List<List<dynamic>>> parse(String raw) {
    final j = (json.decode(raw) as Map<String, dynamic>)['glyphs'] as Map<String, dynamic>;
    return {
      for (final e in j.entries) e.key: [for (final s in e.value as List) (s as List).toList()],
    };
  }

  List<List<dynamic>>? of(String word) => _g[word.toLowerCase()];
  bool has(String word) => _g.containsKey(word.toLowerCase());
}

class AbstractGlyph extends StatelessWidget {
  final List<List<dynamic>> shapes;
  const AbstractGlyph({super.key, required this.shapes});

  @override
  Widget build(BuildContext context) => Container(
        color: AppTheme.card,
        child: Center(
          child: AspectRatio(aspectRatio: 1, child: CustomPaint(painter: GlyphPainter(shapes))),
        ),
      );
}

class GlyphPainter extends CustomPainter {
  final List<List<dynamic>> shapes;
  GlyphPainter(this.shapes);

  @override
  void paint(Canvas canvas, Size size) {
    final k = size.shortestSide / 100;
    double n(dynamic v) => (v as num).toDouble() * k;
    for (final s in shapes) {
      if (s.isEmpty) continue;
      var op = '${s[0]}';
      final hl = op.endsWith('!');
      if (hl) op = op.substring(0, op.length - 1);
      final color = hl ? AppTheme.accent : AppTheme.ink2;
      final stroke = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2 * k
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      final fill = Paint()..color = color;
      try {
        switch (op) {
          case 'line':
            canvas.drawLine(Offset(n(s[1]), n(s[2])), Offset(n(s[3]), n(s[4])), stroke);
          case 'dash':
            _dashed(canvas, Offset(n(s[1]), n(s[2])), Offset(n(s[3]), n(s[4])), stroke, k);
          case 'arrow':
          case 'darrow':
            final a = Offset(n(s[1]), n(s[2])), b = Offset(n(s[3]), n(s[4]));
            if (op == 'arrow') {
              canvas.drawLine(a, b, stroke);
            } else {
              _dashed(canvas, a, b, stroke, k);
            }
            _head(canvas, a, b, stroke, k);
          case 'dot':
            canvas.drawCircle(Offset(n(s[1]), n(s[2])), n(s[3]), fill);
          case 'ring':
            canvas.drawCircle(Offset(n(s[1]), n(s[2])), n(s[3]), stroke);
          case 'dring':
            final c = Offset(n(s[1]), n(s[2])), r = n(s[3]);
            for (var i = 0; i < 10; i++) {
              canvas.drawArc(Rect.fromCircle(center: c, radius: r), i * math.pi / 5, math.pi / 9, false, stroke..strokeWidth = 2 * k);
            }
          case 'rect':
            canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(n(s[1]), n(s[2]), n(s[3]), n(s[4])), Radius.circular(4 * k)), stroke);
          case 'fill':
            canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(n(s[1]), n(s[2]), n(s[3]), n(s[4])), Radius.circular(3 * k)), fill);
          case 'loop':
            final c = Offset(n(s[1]), n(s[2])), r = n(s[3]);
            const start = -math.pi * 0.35, sweep = math.pi * 1.7;
            canvas.drawArc(Rect.fromCircle(center: c, radius: r), start, sweep, false, stroke);
            final end = start + sweep;
            final tip = c + Offset(math.cos(end), math.sin(end)) * r;
            final from = tip - Offset(-math.sin(end), math.cos(end)) * (10 * k);
            _head(canvas, from, tip, stroke, k);
          case 'text':
            final big = '${s[3]}'.length <= 1;
            final tp = TextPainter(
              text: TextSpan(text: '${s[3]}', style: TextStyle(color: color, fontSize: (big ? 26 : 11) * k, fontWeight: FontWeight.w800, height: 1)),
              textDirection: TextDirection.ltr,
            )..layout();
            tp.paint(canvas, Offset(n(s[1]) - tp.width / 2, n(s[2]) - tp.height / 2));
        }
      } catch (_) {} // 원고 한 줄이 틀려도 나머지는 그린다
    }
  }

  void _head(Canvas c, Offset a, Offset b, Paint p, double k) {
    final d = b - a;
    if (d.distance == 0) return;
    final u = d / d.distance, v = Offset(-u.dy, u.dx);
    final h = 8 * k;
    final path = Path()
      ..moveTo((b - u * h + v * h * 0.6).dx, (b - u * h + v * h * 0.6).dy)
      ..lineTo(b.dx, b.dy)
      ..lineTo((b - u * h - v * h * 0.6).dx, (b - u * h - v * h * 0.6).dy);
    c.drawPath(path, p);
  }

  void _dashed(Canvas c, Offset a, Offset b, Paint p, double k) {
    final d = b - a, len = d.distance;
    if (len == 0) return;
    final u = d / len;
    for (var t = 0.0; t < len; t += 8 * k) {
      c.drawLine(a + u * t, a + u * math.min(t + 4.5 * k, len), p);
    }
  }

  @override
  bool shouldRepaint(GlyphPainter old) => old.shapes != shapes;
}
