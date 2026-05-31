import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../core/theme.dart';

/// Talkverse 마스코트 "Comet Ranger" — 연보라 라일락 꼬마 영웅.
/// 코멧 불꽃 머리 + 큰 눈 + 빨간 망토 + 흰 부츠/장갑 + 가슴 별 엠블럼 + 전신(다리/부츠).
/// 모든 치수는 h(높이) 기준으로 잡아 컨테이너 가로폭과 무관하게 비율 유지.
/// tier(0~5) = 손의 무기만 교체: 1 지팡이 · 2 단검 · 3 검 · 4 대검 · 5 마법 스태프.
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

    _aura(c, h, cx);
    _cape(c, h, cx, sway);
    _legs(c, h, cx, by);
    _body(c, h, cx, by);
    _arms(c, h, cx, by);
    _emblem(c, h, cx, by);
    _hair(c, h, cx, by, sway);
    _head(c, h, cx, by);
    _face(c, h, cx, by);
    _weapon(c, h, cx, by);
  }

  void _aura(Canvas c, double h, double cx) {
    final center = Offset(cx, h * 0.42);
    final r = h * 0.42;
    c.drawCircle(
      center,
      r,
      Paint()
        ..shader = RadialGradient(colors: [
          AppTheme.violetBright.withValues(alpha: 0.30),
          AppTheme.violet.withValues(alpha: 0.0),
        ]).createShader(Rect.fromCircle(center: center, radius: r)),
    );
  }

  void _cape(Canvas c, double h, double cx, double sway) {
    final shY = h * 0.42;
    final startX = cx - h * 0.16 + sway * h * 0.03;
    final p = Path()..moveTo(cx - h * 0.10, shY);
    p.quadraticBezierTo(
        cx - h * 0.26 + sway * h * 0.03, h * 0.62, startX, h * 0.86);
    const segs = 5;
    for (int i = 1; i <= segs; i++) {
      final x = startX + (h * 0.34) * (i / segs);
      final y = h * 0.86 + math.sin(i * 1.2 + sway * 2.0) * h * 0.012;
      p.lineTo(x, y);
    }
    p.quadraticBezierTo(
        cx + h * 0.26 + sway * h * 0.03, h * 0.60, cx + h * 0.10, shY);
    p.close();
    c.drawPath(
      p,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppTheme.capeRed, AppTheme.capeRedDeep],
        ).createShader(Rect.fromLTWH(cx - h * 0.3, shY, h * 0.6, h * 0.5)),
    );
  }

  void _legs(Canvas c, double h, double cx, double by) {
    final legPaint = Paint()..color = AppTheme.violet;
    final boot = Paint()..color = Colors.white;
    final bootSh = Paint()..color = const Color(0xFFD8CFF0);
    for (final sgn in [-1.0, 1.0]) {
      final x = cx + sgn * h * 0.075;
      // 다리
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
              center: Offset(x, h * 0.76 + by),
              width: h * 0.10,
              height: h * 0.22),
          Radius.circular(h * 0.05),
        ),
        legPaint,
      );
      // 부츠
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
              center: Offset(x + sgn * h * 0.015, h * 0.875 + by),
              width: h * 0.135,
              height: h * 0.085),
          Radius.circular(h * 0.04),
        ),
        boot,
      );
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
              center: Offset(x + sgn * h * 0.02, h * 0.905 + by),
              width: h * 0.145,
              height: h * 0.03),
          Radius.circular(h * 0.015),
        ),
        bootSh,
      );
    }
  }

  void _body(Canvas c, double h, double cx, double by) {
    final shY = h * 0.44 + by;
    final shHalf = h * 0.17;
    final hipHalf = h * 0.15;
    final botY = h * 0.72 + by;
    final paint = Paint()
      ..shader = const RadialGradient(
        center: Alignment(-0.3, -0.5),
        radius: 1.1,
        colors: [AppTheme.violetBright, AppTheme.violet, AppTheme.violetDeep],
        stops: [0.0, 0.6, 1.0],
      ).createShader(Rect.fromLTWH(cx - shHalf, shY - h * 0.05, shHalf * 2, h * 0.4));
    final p = Path()..moveTo(cx - shHalf, shY);
    p.quadraticBezierTo(cx - shHalf, shY + h * 0.08, cx - hipHalf, botY);
    p.lineTo(cx + hipHalf, botY);
    p.quadraticBezierTo(cx + shHalf, shY + h * 0.08, cx + shHalf, shY);
    p.quadraticBezierTo(cx, shY - h * 0.03, cx - shHalf, shY);
    p.close();
    c.drawPath(p, paint);
    // 벨트
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
            center: Offset(cx, h * 0.665 + by), width: hipHalf * 2.1, height: h * 0.05),
        Radius.circular(h * 0.015),
      ),
      Paint()..color = AppTheme.violetDeep,
    );
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
            center: Offset(cx, h * 0.665 + by), width: h * 0.07, height: h * 0.05),
        Radius.circular(h * 0.012),
      ),
      Paint()..color = AppTheme.gold,
    );
  }

  void _arms(Canvas c, double h, double cx, double by) {
    final arm = Paint()
      ..color = AppTheme.violet
      ..strokeWidth = h * 0.085
      ..strokeCap = StrokeCap.round;
    final glove = Paint()..color = Colors.white;
    // 왼팔
    c.drawLine(Offset(cx - h * 0.16, h * 0.48 + by),
        Offset(cx - h * 0.24, h * 0.60 + by), arm);
    c.drawCircle(Offset(cx - h * 0.24, h * 0.60 + by), h * 0.05, glove);
    // 오른팔 (무기 쥠)
    c.drawLine(Offset(cx + h * 0.16, h * 0.48 + by),
        Offset(cx + h * 0.23, h * 0.56 + by), arm);
    c.drawCircle(Offset(cx + h * 0.23, h * 0.56 + by), h * 0.05, glove);
  }

  void _emblem(Canvas c, double h, double cx, double by) {
    final center = Offset(cx, h * 0.53 + by);
    c.drawCircle(center, h * 0.058,
        Paint()..color = AppTheme.violetLight.withValues(alpha: 0.95));
    // 4각 별(다이아몬드)
    final r = h * 0.045;
    final star = Path()
      ..moveTo(center.dx, center.dy - r)
      ..quadraticBezierTo(center.dx, center.dy, center.dx + r, center.dy)
      ..quadraticBezierTo(center.dx, center.dy, center.dx, center.dy + r)
      ..quadraticBezierTo(center.dx, center.dy, center.dx - r, center.dy)
      ..quadraticBezierTo(center.dx, center.dy, center.dx, center.dy - r)
      ..close();
    c.drawPath(star, Paint()..color = AppTheme.violet);
  }

  // 코멧 불꽃 머리(머리 위로 솟아 뒤로 흐름)
  void _hair(Canvas c, double h, double cx, double by, double sway) {
    final headCy = h * 0.28 + by;
    final baseL = Offset(cx - h * 0.115, headCy - h * 0.07);
    final baseR = Offset(cx + h * 0.115, headCy - h * 0.07);
    final tip = Offset(cx + h * 0.05 + sway * h * 0.025, h * 0.03 + by);
    final p = Path()
      ..moveTo(baseL.dx, baseL.dy)
      ..quadraticBezierTo(cx - h * 0.11, headCy - h * 0.24, tip.dx, tip.dy)
      ..quadraticBezierTo(cx + h * 0.16, headCy - h * 0.20, baseR.dx, baseR.dy)
      ..quadraticBezierTo(cx, headCy + h * 0.01, baseL.dx, baseL.dy)
      ..close();
    c.drawPath(
      p,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppTheme.violetLight, AppTheme.violetBright],
        ).createShader(Rect.fromLTWH(cx - h * 0.2, 0, h * 0.4, h * 0.32)),
    );
  }

  void _head(Canvas c, double h, double cx, double by) {
    final hc = Offset(cx, h * 0.28 + by);
    c.drawCircle(
      hc,
      h * 0.155,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.3, -0.4),
          radius: 1.0,
          colors: [AppTheme.violetBright, AppTheme.violet],
        ).createShader(Rect.fromCircle(center: hc, radius: h * 0.17)),
    );
  }

  void _face(Canvas c, double h, double cx, double by) {
    final hc = Offset(cx, h * 0.29 + by);
    final eyeY = hc.dy + h * 0.006;
    final eyeDx = h * 0.06;
    final eyeR = h * 0.038;
    // 눈썹(살짝 결연한)
    final brow = Paint()
      ..color = AppTheme.eyeDark
      ..strokeWidth = h * 0.012
      ..strokeCap = StrokeCap.round;
    for (final sgn in [-1.0, 1.0]) {
      c.drawLine(
        Offset(cx + sgn * (eyeDx + h * 0.025), eyeY - h * 0.055),
        Offset(cx + sgn * (eyeDx - h * 0.02), eyeY - h * 0.04),
        brow,
      );
    }
    // 눈
    for (final sgn in [-1.0, 1.0]) {
      final ec = Offset(cx + sgn * eyeDx, eyeY);
      c.drawCircle(ec, eyeR, Paint()..color = Colors.white);
      c.drawCircle(ec.translate(sgn * h * 0.004, h * 0.004), eyeR * 0.72,
          Paint()..color = AppTheme.eyeDark);
      c.drawCircle(ec.translate(-sgn * h * 0.008, -h * 0.01), eyeR * 0.26,
          Paint()..color = Colors.white);
    }
    // 볼터치
    for (final sgn in [-1.0, 1.0]) {
      c.drawCircle(Offset(cx + sgn * h * 0.10, eyeY + h * 0.03), h * 0.022,
          Paint()..color = AppTheme.capeRed.withValues(alpha: 0.35));
    }
    // 미소
    final sm = Path()..moveTo(cx - h * 0.03, eyeY + h * 0.045);
    sm.quadraticBezierTo(
        cx, eyeY + h * 0.07, cx + h * 0.03, eyeY + h * 0.045);
    c.drawPath(
      sm,
      Paint()
        ..color = AppTheme.eyeDark
        ..style = PaintingStyle.stroke
        ..strokeWidth = h * 0.012
        ..strokeCap = StrokeCap.round,
    );
  }

  void _weapon(Canvas c, double h, double cx, double by) {
    if (tier < 1) return;
    final hx = cx + h * 0.23;
    if (tier == 1) {
      _staff(c, h, hx, AppTheme.auroraCyan);
    } else if (tier == 2) {
      _blade(c, h, hx, by, lenF: 0.22, color: AppTheme.violetLight);
    } else if (tier == 3) {
      _blade(c, h, hx, by, lenF: 0.30, color: Colors.white);
    } else if (tier == 4) {
      _blade(c, h, hx, by, lenF: 0.38, color: Colors.white, wide: true);
    } else {
      _staff(c, h, hx, AppTheme.gold, beam: true);
    }
  }

  void _staff(Canvas c, double h, double hx, Color orb, {bool beam = false}) {
    final topY = h * 0.18;
    c.drawLine(
        Offset(hx, topY + h * 0.04),
        Offset(hx, h * 0.62),
        Paint()
          ..color = AppTheme.violetDeep
          ..strokeWidth = h * 0.022
          ..strokeCap = StrokeCap.round);
    final orbC = Offset(hx, topY);
    if (beam) {
      c.drawRect(
        Rect.fromCenter(
            center: Offset(hx, h * 0.4), width: h * 0.05, height: h * 0.45),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [orb.withValues(alpha: 0.5), orb.withValues(alpha: 0.0)],
          ).createShader(Rect.fromLTWH(hx - h * 0.025, h * 0.17, h * 0.05, h * 0.45)),
      );
    }
    c.drawCircle(orbC, h * 0.075, Paint()..color = orb.withValues(alpha: 0.35));
    c.drawCircle(
      orbC,
      h * 0.05,
      Paint()
        ..shader = RadialGradient(colors: [Colors.white, orb])
            .createShader(Rect.fromCircle(center: orbC, radius: h * 0.05)),
    );
  }

  void _blade(Canvas c, double h, double hx, double by,
      {required double lenF, required Color color, bool wide = false}) {
    final guardY = h * 0.52 + by;
    final topY = guardY - h * lenF * 2.2;
    final halfW = h * (wide ? 0.04 : 0.026);
    final bp = Path()
      ..moveTo(hx, topY)
      ..lineTo(hx - halfW, topY + h * 0.04)
      ..lineTo(hx - halfW, guardY)
      ..lineTo(hx + halfW, guardY)
      ..lineTo(hx + halfW, topY + h * 0.04)
      ..close();
    c.drawPath(
      bp,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [AppTheme.violetLight, color],
        ).createShader(Rect.fromLTWH(hx - halfW, topY, halfW * 2, guardY - topY)),
    );
    c.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromCenter(
              center: Offset(hx, guardY), width: h * 0.13, height: h * 0.02),
          Radius.circular(h * 0.01)),
      Paint()..color = AppTheme.gold,
    );
    c.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromCenter(
              center: Offset(hx, guardY + h * 0.035),
              width: h * 0.025,
              height: h * 0.06),
          Radius.circular(h * 0.01)),
      Paint()..color = AppTheme.violetDeep,
    );
  }

  @override
  bool shouldRepaint(covariant _CharPainter old) =>
      old.cape != cape || old.breathe != breathe || old.tier != tier;
}
