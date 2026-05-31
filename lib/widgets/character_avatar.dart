import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../core/theme.dart';

/// 자주색(라일락) 젠더-뉴트럴 캐릭터 — refapp풍 단순·통일.
/// 얼굴+몸+망토는 항상 동일한 한 개체. tier(0~5)에 따라 **손의 무기만** 바뀐다.
///   0 없음 · 1 지팡이(오브) · 2 단검 · 3 검 · 4 큰 검 · 5 마법 스태프(빛기둥)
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
      builder: (context, _) => Opacity(
        opacity: 0.82, // 전체적으로 반투명(은은하게)
        child: CustomPaint(
          painter: _CharPainter(
            tier: widget.tier,
            cape: _capeCtrl.value,
            breathe: _breatheCtrl.value,
          ),
          size: Size.infinite,
        ),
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

    _aura(c, w, h, cx);
    _cape(c, w, h, cx, sway);
    _body(c, w, h, cx, by); // 얼굴+몸 = 항상 동일한 한 덩어리
    _face(c, w, h, cx, by);
    _weapon(c, w, h, cx, by); // 손의 무기만 tier로 교체
  }

  void _aura(Canvas c, double w, double h, double cx) {
    final center = Offset(cx, h * 0.32);
    final r = w * 0.6;
    c.drawCircle(
      center,
      r,
      Paint()
        ..shader = RadialGradient(colors: [
          AppTheme.violetLight.withValues(alpha: 0.28),
          AppTheme.violet.withValues(alpha: 0.0),
        ]).createShader(Rect.fromCircle(center: center, radius: r)),
    );
  }

  void _cape(Canvas c, double w, double h, double cx, double sway) {
    final shY = h * 0.40;
    final startX = cx - w * 0.36 + sway * w * 0.05;
    final p = Path()..moveTo(cx - w * 0.18, shY);
    p.quadraticBezierTo(
        cx - w * 0.40 + sway * w * 0.04, h * 0.66, startX, h * 1.04);
    const segs = 6;
    for (int i = 1; i <= segs; i++) {
      final x = startX + (w * 0.72) * (i / segs);
      final y = h * 1.04 + math.sin(i * 1.2 + sway * 2.2) * h * 0.022;
      p.lineTo(x, y);
    }
    p.quadraticBezierTo(
        cx + w * 0.40 + sway * w * 0.04, h * 0.66, cx + w * 0.18, shY);
    p.close();
    c.drawPath(
      p,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppTheme.violet, AppTheme.violetDeep],
        ).createShader(Rect.fromLTWH(0, shY, w, h * 0.7)),
    );
  }

  /// 얼굴+몸을 하나의 둥근 실루엣으로(refapp풍 통짜 바디).
  void _body(Canvas c, double w, double h, double cx, double by) {
    final shY = h * 0.40 + by;
    final shHalf = w * 0.22;
    final hipHalf = w * 0.18;
    final botY = h * 1.02;
    final bodyPaint = Paint()
      ..shader = const RadialGradient(
        center: Alignment(-0.3, -0.5),
        radius: 1.1,
        colors: [AppTheme.violetLight, AppTheme.violet, AppTheme.violetDeep],
        stops: [0.0, 0.6, 1.0],
      ).createShader(Rect.fromLTWH(cx - shHalf, shY - h * 0.05, shHalf * 2, h * 0.7));

    // 몸통
    final p = Path()..moveTo(cx - shHalf, shY);
    p.quadraticBezierTo(cx - shHalf, shY + h * 0.10, cx - hipHalf, botY);
    p.lineTo(cx + hipHalf, botY);
    p.quadraticBezierTo(cx + shHalf, shY + h * 0.10, cx + shHalf, shY);
    p.quadraticBezierTo(cx, shY - h * 0.03, cx - shHalf, shY);
    p.close();
    c.drawPath(p, bodyPaint);

    // 머리(같은 그라데이션 → 한 덩어리로 보임)
    final hc = Offset(cx, h * 0.21 + by);
    c.drawCircle(
      hc,
      w * 0.17,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.3, -0.4),
          radius: 1.0,
          colors: [AppTheme.violetLight, AppTheme.violet],
        ).createShader(Rect.fromCircle(center: hc, radius: w * 0.18)),
    );
    // 머리-몸 연결(목 없이 자연스럽게)
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
            center: Offset(cx, h * 0.355 + by),
            width: w * 0.20,
            height: h * 0.10),
        Radius.circular(w * 0.10),
      ),
      bodyPaint,
    );
  }

  void _face(Canvas c, double w, double h, double cx, double by) {
    final hc = Offset(cx, h * 0.21 + by);
    final eyeY = hc.dy + h * 0.004;
    final eyeDx = w * 0.058;
    final eyeR = w * 0.028;
    for (final sgn in [-1.0, 1.0]) {
      final ec = Offset(cx + sgn * eyeDx, eyeY);
      c.drawCircle(ec, eyeR, Paint()..color = Colors.white);
      c.drawCircle(ec.translate(sgn * w * 0.004, h * 0.003), eyeR * 0.55,
          Paint()..color = const Color(0xFF3A2360));
      c.drawCircle(ec.translate(-sgn * w * 0.006, -h * 0.005), eyeR * 0.2,
          Paint()..color = Colors.white);
    }
    // 볼터치
    for (final sgn in [-1.0, 1.0]) {
      c.drawCircle(Offset(cx + sgn * w * 0.095, eyeY + h * 0.028), w * 0.02,
          Paint()..color = AppTheme.auroraPink.withValues(alpha: 0.5));
    }
    // 미소
    final sm = Path()..moveTo(cx - w * 0.03, eyeY + h * 0.035);
    sm.quadraticBezierTo(cx, eyeY + h * 0.055, cx + w * 0.03, eyeY + h * 0.035);
    c.drawPath(
      sm,
      Paint()
        ..color = const Color(0xFF3A2360)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.012
        ..strokeCap = StrokeCap.round,
    );
  }

  /// 손(오른쪽)에 쥔 무기만 tier로 교체.
  void _weapon(Canvas c, double w, double h, double cx, double by) {
    if (tier < 1) return;
    final hx = cx + w * 0.24;
    final handY = h * 0.62 + by;
    // 손
    c.drawCircle(Offset(hx, handY), w * 0.04, Paint()..color = AppTheme.violet);

    if (tier == 1) {
      _staff(c, w, h, hx, AppTheme.auroraCyan); // 지팡이+오브
    } else if (tier == 2) {
      _blade(c, w, h, hx, by, lenF: 0.30, color: AppTheme.violetLight); // 단검
    } else if (tier == 3) {
      _blade(c, w, h, hx, by, lenF: 0.42, color: Colors.white); // 검
    } else if (tier == 4) {
      _blade(c, w, h, hx, by, lenF: 0.52, color: Colors.white, wide: true); // 대검
    } else {
      _staff(c, w, h, hx, AppTheme.gold, beam: true); // 마법 스태프(빛기둥)
    }
  }

  void _staff(Canvas c, double w, double h, double hx, Color orb,
      {bool beam = false}) {
    final topY = h * 0.22;
    c.drawLine(
        Offset(hx, topY + w * 0.04),
        Offset(hx, h * 0.82),
        Paint()
          ..color = AppTheme.violetDeep
          ..strokeWidth = w * 0.022
          ..strokeCap = StrokeCap.round);
    final orbC = Offset(hx, topY);
    if (beam) {
      c.drawRect(
        Rect.fromCenter(center: Offset(hx, h * 0.45), width: w * 0.05, height: h * 0.5),
        Paint()..shader = LinearGradient(
          begin: Alignment.topCenter, end: Alignment.bottomCenter,
          colors: [orb.withValues(alpha: 0.5), orb.withValues(alpha: 0.0)],
        ).createShader(Rect.fromLTWH(hx - w * 0.025, h * 0.2, w * 0.05, h * 0.5)),
      );
    }
    c.drawCircle(orbC, w * 0.085, Paint()..color = orb.withValues(alpha: 0.35));
    c.drawCircle(
      orbC,
      w * 0.055,
      Paint()
        ..shader = RadialGradient(colors: [Colors.white, orb])
            .createShader(Rect.fromCircle(center: orbC, radius: w * 0.055)),
    );
  }

  void _blade(Canvas c, double w, double h, double hx, double by,
      {required double lenF, required Color color, bool wide = false}) {
    final guardY = h * 0.58 + by;
    final topY = guardY - h * lenF;
    final halfW = w * (wide ? 0.04 : 0.025);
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
    // 가드
    c.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromCenter(
              center: Offset(hx, guardY), width: w * 0.14, height: h * 0.018),
          Radius.circular(w * 0.01)),
      Paint()..color = AppTheme.gold,
    );
    // 손잡이
    c.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromCenter(
              center: Offset(hx, guardY + h * 0.035),
              width: w * 0.025,
              height: h * 0.06),
          Radius.circular(w * 0.01)),
      Paint()..color = AppTheme.violetDeep,
    );
  }

  @override
  bool shouldRepaint(covariant _CharPainter old) =>
      old.cape != cape || old.breathe != breathe || old.tier != tier;
}
