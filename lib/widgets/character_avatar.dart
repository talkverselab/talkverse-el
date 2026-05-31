import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../core/theme.dart';

/// 밝은 보라색 젠더-뉴트럴 캐릭터 (반-3D 느낌의 벡터 + 그라데이션 음영).
/// - 항상 찰랑이는 망토(cape) 애니메이션
/// - tier(완료 스킬 수 0~5)에 따라 무기/갑옷/왕관 추가:
///   1 지팡이 · 2 어깨갑옷 · 3 검 · 4 가슴갑옷 · 5 왕관+오라
class CharacterAvatar extends StatefulWidget {
  final int tier;
  final bool animate;
  const CharacterAvatar({super.key, this.tier = 0, this.animate = true});

  @override
  State<CharacterAvatar> createState() => _CharacterAvatarState();
}

class _CharacterAvatarState extends State<CharacterAvatar>
    with TickerProviderStateMixin {
  late final AnimationController _capeCtrl;
  late final AnimationController _breatheCtrl;

  @override
  void initState() {
    super.initState();
    _capeCtrl =
        AnimationController(vsync: this, duration: const Duration(seconds: 3))
          ..repeat();
    _breatheCtrl =
        AnimationController(vsync: this, duration: const Duration(seconds: 4))
          ..repeat();
    if (!widget.animate) {
      _capeCtrl.stop();
      _breatheCtrl.stop();
    }
  }

  @override
  void dispose() {
    _capeCtrl.dispose();
    _breatheCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_capeCtrl, _breatheCtrl]),
      builder: (context, _) => CustomPaint(
        painter: _CharPainter(
          tier: widget.tier,
          cape: _capeCtrl.value,
          breathe: _breatheCtrl.value,
        ),
        size: Size.infinite,
      ),
    );
  }
}

class _CharPainter extends CustomPainter {
  final int tier;
  final double cape;
  final double breathe;
  _CharPainter({required this.tier, required this.cape, required this.breathe});

  @override
  void paint(Canvas c, Size s) {
    final w = s.width;
    final h = s.height;
    final cx = w / 2;
    final sway = math.sin(cape * 2 * math.pi);
    final by = math.sin(breathe * 2 * math.pi) * h * 0.006;

    _drawAura(c, w, h, cx);
    _drawCape(c, w, h, cx, sway);
    _drawTorso(c, w, h, cx, by);
    if (tier >= 4) _drawChest(c, w, h, cx, by);
    _drawNeckHead(c, w, h, cx, by);
    _drawFace(c, w, h, cx, by);
    if (tier >= 2) _drawPauldron(c, w, h, cx, by);
    _drawWeapon(c, w, h, cx);
    if (tier >= 5) _drawCrown(c, w, h, cx, by);
  }

  void _drawAura(Canvas c, double w, double h, double cx) {
    final center = Offset(cx, h * 0.30);
    final r = w * 0.62;
    final paint = Paint()
      ..shader = RadialGradient(colors: [
        AppTheme.violetLight.withValues(alpha: 0.40),
        AppTheme.aurora.withValues(alpha: 0.0),
      ]).createShader(Rect.fromCircle(center: center, radius: r));
    c.drawCircle(center, r, paint);
  }

  void _drawCape(Canvas c, double w, double h, double cx, double sway) {
    final shY = h * 0.34;
    final startX = cx - w * 0.42 + sway * w * 0.06;
    final p = Path()..moveTo(cx - w * 0.20, shY);
    p.quadraticBezierTo(
        cx - w * 0.46 + sway * w * 0.04, h * 0.64, startX, h * 1.05);
    const segs = 6;
    for (int i = 1; i <= segs; i++) {
      final x = startX + (w * 0.84) * (i / segs);
      final y = h * 1.05 + math.sin(i * 1.2 + sway * 2.2) * h * 0.025;
      p.lineTo(x, y);
    }
    p.quadraticBezierTo(
        cx + w * 0.46 + sway * w * 0.04, h * 0.64, cx + w * 0.20, shY);
    p.close();
    c.drawPath(
      p,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppTheme.aurora, AppTheme.violetDeep],
        ).createShader(Rect.fromLTWH(0, shY, w, h * 0.75)),
    );
    final inner = Path()..moveTo(cx - w * 0.12, shY + h * 0.01);
    inner.quadraticBezierTo(cx - w * 0.20 + sway * w * 0.05, h * 0.70,
        cx - w * 0.16 + sway * w * 0.06, h * 1.02);
    inner.lineTo(cx + w * 0.16 + sway * w * 0.06, h * 1.02);
    inner.quadraticBezierTo(cx + w * 0.20 + sway * w * 0.05, h * 0.70,
        cx + w * 0.12, shY + h * 0.01);
    inner.close();
    c.drawPath(inner,
        Paint()..color = AppTheme.violetLight.withValues(alpha: 0.20));
  }

  void _drawTorso(Canvas c, double w, double h, double cx, double by) {
    final shY = h * 0.37 + by;
    final shHalf = w * 0.30;
    final hipHalf = w * 0.23;
    final botY = h * 1.02;
    final p = Path()..moveTo(cx - shHalf, shY);
    p.quadraticBezierTo(cx - shHalf, shY + h * 0.10, cx - hipHalf, botY);
    p.lineTo(cx + hipHalf, botY);
    p.quadraticBezierTo(cx + shHalf, shY + h * 0.10, cx + shHalf, shY);
    p.quadraticBezierTo(cx, shY - h * 0.035, cx - shHalf, shY);
    p.close();
    c.drawPath(
      p,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.3, -0.4),
          radius: 1.1,
          colors: [AppTheme.violetLight, AppTheme.violet, AppTheme.violetDeep],
          stops: [0.0, 0.6, 1.0],
        ).createShader(Rect.fromLTWH(cx - shHalf, shY, shHalf * 2, h * 0.65)),
    );
  }

  void _drawChest(Canvas c, double w, double h, double cx, double by) {
    final r = Rect.fromCenter(
        center: Offset(cx, h * 0.52 + by), width: w * 0.34, height: h * 0.26);
    c.drawRRect(
      RRect.fromRectAndRadius(r, Radius.circular(w * 0.06)),
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.3, -0.4),
          radius: 1.0,
          colors: [AppTheme.violetLight, AppTheme.violetBright],
        ).createShader(r),
    );
    final gem = Offset(cx, h * 0.50 + by);
    c.drawCircle(gem, w * 0.04, Paint()..color = AppTheme.auroraCyan);
    c.drawCircle(
        gem,
        w * 0.04,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.5)
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.006);
  }

  void _drawNeckHead(Canvas c, double w, double h, double cx, double by) {
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
            center: Offset(cx, h * 0.345 + by),
            width: w * 0.14,
            height: h * 0.06),
        Radius.circular(w * 0.05),
      ),
      Paint()..color = AppTheme.violet,
    );
    final hc = Offset(cx, h * 0.20 + by);
    c.drawCircle(hc, w * 0.205, Paint()..color = AppTheme.violetDeep);
    c.drawCircle(
      hc,
      w * 0.175,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.3, -0.4),
          radius: 1.0,
          colors: [AppTheme.violetLight, AppTheme.violet],
        ).createShader(Rect.fromCircle(center: hc, radius: w * 0.18)),
    );
    c.drawArc(
      Rect.fromCircle(center: hc, radius: w * 0.178),
      math.pi + 0.25,
      math.pi - 0.5,
      false,
      Paint()
        ..color = AppTheme.violetDeep
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.07
        ..strokeCap = StrokeCap.round,
    );
  }

  void _drawFace(Canvas c, double w, double h, double cx, double by) {
    final hc = Offset(cx, h * 0.20 + by);
    final eyeY = hc.dy + h * 0.006;
    final eyeDx = w * 0.062;
    final eyeR = w * 0.030;
    for (final sgn in [-1.0, 1.0]) {
      final ec = Offset(cx + sgn * eyeDx, eyeY);
      c.drawCircle(ec, eyeR, Paint()..color = Colors.white);
      c.drawCircle(ec.translate(sgn * w * 0.004, h * 0.004), eyeR * 0.55,
          Paint()..color = const Color(0xFF2A1A4E));
      c.drawCircle(ec.translate(-sgn * w * 0.006, -h * 0.006), eyeR * 0.20,
          Paint()..color = Colors.white);
    }
    for (final sgn in [-1.0, 1.0]) {
      c.drawCircle(Offset(cx + sgn * w * 0.10, eyeY + h * 0.03), w * 0.022,
          Paint()..color = AppTheme.auroraPink.withValues(alpha: 0.45));
    }
    final sm = Path()..moveTo(cx - w * 0.035, eyeY + h * 0.04);
    sm.quadraticBezierTo(cx, eyeY + h * 0.062, cx + w * 0.035, eyeY + h * 0.04);
    c.drawPath(
      sm,
      Paint()
        ..color = const Color(0xFF3A2360)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.013
        ..strokeCap = StrokeCap.round,
    );
  }

  void _drawPauldron(Canvas c, double w, double h, double cx, double by) {
    final shY = h * 0.37 + by;
    final paint = Paint()
      ..shader = const LinearGradient(
        colors: [AppTheme.violetLight, AppTheme.violetBright],
      ).createShader(
          Rect.fromLTWH(cx - w * 0.36, shY - h * 0.04, w * 0.72, h * 0.1));
    for (final sgn in [-1.0, 1.0]) {
      final r = Rect.fromCenter(
          center: Offset(cx + sgn * w * 0.28, shY + h * 0.006),
          width: w * 0.18,
          height: h * 0.07);
      c.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(w * 0.05)), paint);
      c.drawRRect(
          RRect.fromRectAndRadius(r, Radius.circular(w * 0.05)),
          Paint()
            ..color = Colors.white.withValues(alpha: 0.35)
            ..style = PaintingStyle.stroke
            ..strokeWidth = w * 0.006);
    }
  }

  void _drawWeapon(Canvas c, double w, double h, double cx) {
    if (tier < 1) return;
    final hx = cx + w * 0.34;
    final handY = h * 0.62;
    c.drawCircle(Offset(hx, handY), w * 0.045, Paint()..color = AppTheme.violet);
    if (tier >= 3) {
      final topY = h * 0.18;
      final guardY = h * 0.55;
      final bp = Path()
        ..moveTo(hx, topY)
        ..lineTo(hx - w * 0.028, guardY)
        ..lineTo(hx + w * 0.028, guardY)
        ..close();
      c.drawPath(
        bp,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [AppTheme.violetLight, Colors.white],
          ).createShader(
              Rect.fromLTWH(hx - w * 0.03, topY, w * 0.06, guardY - topY)),
      );
      c.drawPath(
          bp,
          Paint()
            ..color = AppTheme.auroraCyan.withValues(alpha: 0.5)
            ..style = PaintingStyle.stroke
            ..strokeWidth = w * 0.01);
      c.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromCenter(
                  center: Offset(hx, guardY), width: w * 0.16, height: h * 0.02),
              Radius.circular(w * 0.01)),
          Paint()..color = AppTheme.gold);
      c.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromCenter(
                  center: Offset(hx, guardY + h * 0.04),
                  width: w * 0.03,
                  height: h * 0.07),
              Radius.circular(w * 0.01)),
          Paint()..color = AppTheme.violetDeep);
    } else {
      final topY = h * 0.20;
      c.drawLine(
          Offset(hx, topY + w * 0.05),
          Offset(hx, h * 0.80),
          Paint()
            ..color = AppTheme.violetDeep
            ..strokeWidth = w * 0.025
            ..strokeCap = StrokeCap.round);
      final orbC = Offset(hx, topY);
      c.drawCircle(orbC, w * 0.09,
          Paint()..color = AppTheme.auroraCyan.withValues(alpha: 0.35));
      c.drawCircle(
        orbC,
        w * 0.06,
        Paint()
          ..shader = const RadialGradient(
            colors: [Colors.white, AppTheme.auroraCyan],
          ).createShader(Rect.fromCircle(center: orbC, radius: w * 0.06)),
      );
    }
  }

  void _drawCrown(Canvas c, double w, double h, double cx, double by) {
    final baseY = h * 0.058 + by;
    final pts = [-0.11, -0.055, 0.0, 0.055, 0.11];
    final p = Path()..moveTo(cx - w * 0.12, baseY);
    for (int i = 0; i < pts.length; i++) {
      p.lineTo(cx + w * pts[i], baseY - h * 0.035);
      if (i < pts.length - 1) {
        p.lineTo(cx + w * ((pts[i] + pts[i + 1]) / 2), baseY);
      }
    }
    p.lineTo(cx + w * 0.12, baseY);
    p.close();
    c.drawPath(p, Paint()..color = AppTheme.gold);
    c.drawPath(
        p,
        Paint()
          ..color = Colors.white.withValues(alpha: 0.4)
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.006);
    final hc = Offset(cx, h * 0.20 + by);
    c.drawCircle(
      hc,
      w * 0.24,
      Paint()
        ..shader = RadialGradient(colors: [
          AppTheme.gold.withValues(alpha: 0.0),
          AppTheme.gold.withValues(alpha: 0.25),
          AppTheme.gold.withValues(alpha: 0.0),
        ], stops: const [
          0.6,
          0.82,
          1.0
        ]).createShader(Rect.fromCircle(center: hc, radius: w * 0.24)),
    );
  }

  @override
  bool shouldRepaint(covariant _CharPainter old) =>
      old.cape != cape || old.breathe != breathe || old.tier != tier;
}
