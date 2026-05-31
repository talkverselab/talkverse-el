import 'dart:math' as math;
import 'package:flutter/material.dart';

import '../core/theme.dart';

/// 자주색(마젠타-퍼플) 젠더-뉴트럴 캐릭터 — refapp풍 통짜 블롭.
/// 머리+몸은 항상 하나의 매끈한 실루엣(겹친 도형 union). 빨간 망토는 항상.
/// tier(0~5)에 따라 **손의 무기만** 바뀐다.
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
        opacity: 0.92,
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
    final by = math.sin(breathe * 2 * math.pi) * h * 0.008;

    _aura(c, w, h, cx);
    _cape(c, w, h, cx, sway); // 빨간 망토(몸 뒤)
    _arms(c, w, h, cx, by); // 같은 색 팔(몸과 일체감)
    _blob(c, w, h, cx, by); // 머리+몸 = 매끈한 한 덩어리
    _face(c, w, h, cx, by);
    _weapon(c, w, h, cx, by); // 손의 무기만 tier로 교체
  }

  // 부드러운 자주빛 후광
  void _aura(Canvas c, double w, double h, double cx) {
    final center = Offset(cx, h * 0.40);
    final r = w * 0.62;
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

  // 완전 빨간 망토 — 몸 뒤에서 펄럭임
  void _cape(Canvas c, double w, double h, double cx, double sway) {
    final shY = h * 0.40;
    final startX = cx - w * 0.30 + sway * w * 0.05;
    final p = Path()..moveTo(cx - w * 0.20, shY);
    p.quadraticBezierTo(
        cx - w * 0.48 + sway * w * 0.05, h * 0.72, startX, h * 1.02);
    const segs = 6;
    for (int i = 1; i <= segs; i++) {
      final x = startX + (w * 0.60) * (i / segs);
      final y = h * 1.02 + math.sin(i * 1.2 + sway * 2.2) * h * 0.020;
      p.lineTo(x, y);
    }
    p.quadraticBezierTo(
        cx + w * 0.48 + sway * w * 0.05, h * 0.72, cx + w * 0.20, shY);
    p.close();
    c.drawPath(
      p,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppTheme.capeRed, AppTheme.capeRedDeep],
        ).createShader(Rect.fromLTWH(0, shY, w, h * 0.7)),
    );
  }

  // 머리+몸을 겹친 도형 union으로 그려 "한 덩어리"로 보이게.
  void _blob(Canvas c, double w, double h, double cx, double by) {
    final hc = Offset(cx, h * 0.30 + by); // 머리 중심
    final hr = w * 0.28; // 머리 반경
    final bodyTop = h * 0.42 + by;
    final bodyRect = Rect.fromLTRB(
        cx - w * 0.30, bodyTop, cx + w * 0.30, h * 0.95); // 몸(둥근 알약)

    final path = Path()
      ..addOval(Rect.fromCircle(center: hc, radius: hr))
      ..addRRect(RRect.fromRectAndRadius(bodyRect, Radius.circular(w * 0.30)));
    path.fillType = PathFillType.nonZero; // 겹친 영역 = 한 번만 채움 → 이음새 없음

    final shadeRect = Rect.fromLTWH(cx - w * 0.34, h * 0.04 + by, w * 0.68, h * 0.95);
    c.drawPath(
      path,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-0.35, -0.55),
          radius: 1.15,
          colors: [
            AppTheme.violetLight,
            AppTheme.violetBright,
            AppTheme.violet,
            AppTheme.violetDeep,
          ],
          stops: [0.0, 0.40, 0.72, 1.0],
        ).createShader(shadeRect),
    );
  }

  // 몸과 같은 색의 짧은 팔(일체감). 오른팔 끝이 무기를 쥔다.
  void _arms(Canvas c, double w, double h, double cx, double by) {
    final paint = Paint()
      ..color = AppTheme.violet
      ..strokeWidth = w * 0.11
      ..strokeCap = StrokeCap.round;
    // 왼팔
    c.drawLine(Offset(cx - w * 0.20, h * 0.54 + by),
        Offset(cx - w * 0.28, h * 0.66 + by), paint);
    // 오른팔(무기 쪽)
    c.drawLine(Offset(cx + w * 0.20, h * 0.54 + by),
        Offset(cx + w * 0.30, h * 0.64 + by), paint);
  }

  void _face(Canvas c, double w, double h, double cx, double by) {
    final hc = Offset(cx, h * 0.30 + by);
    final eyeY = hc.dy + h * 0.005;
    final eyeDx = w * 0.085;
    final eyeR = w * 0.044; // 큼직하고 귀엽게
    for (final sgn in [-1.0, 1.0]) {
      final ec = Offset(cx + sgn * eyeDx, eyeY);
      c.drawCircle(ec, eyeR, Paint()..color = Colors.white);
      c.drawCircle(ec.translate(sgn * w * 0.006, h * 0.004), eyeR * 0.55,
          Paint()..color = const Color(0xFF3A1A52));
      c.drawCircle(ec.translate(-sgn * w * 0.010, -h * 0.006), eyeR * 0.22,
          Paint()..color = Colors.white);
    }
    // 볼터치
    for (final sgn in [-1.0, 1.0]) {
      c.drawCircle(Offset(cx + sgn * w * 0.135, eyeY + h * 0.035), w * 0.028,
          Paint()..color = AppTheme.auroraPink.withValues(alpha: 0.45));
    }
    // 미소
    final sm = Path()..moveTo(cx - w * 0.05, eyeY + h * 0.045);
    sm.quadraticBezierTo(cx, eyeY + h * 0.075, cx + w * 0.05, eyeY + h * 0.045);
    c.drawPath(
      sm,
      Paint()
        ..color = const Color(0xFF3A1A52)
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.014
        ..strokeCap = StrokeCap.round,
    );
  }

  /// 손(오른쪽)에 쥔 무기만 tier로 교체.
  void _weapon(Canvas c, double w, double h, double cx, double by) {
    if (tier < 1) return;
    final hx = cx + w * 0.30;
    final handY = h * 0.64 + by;
    // 손
    c.drawCircle(
        Offset(hx, handY), w * 0.055, Paint()..color = AppTheme.violetBright);

    if (tier == 1) {
      _staff(c, w, h, hx, AppTheme.auroraCyan);
    } else if (tier == 2) {
      _blade(c, w, h, hx, by, lenF: 0.30, color: AppTheme.violetLight);
    } else if (tier == 3) {
      _blade(c, w, h, hx, by, lenF: 0.42, color: Colors.white);
    } else if (tier == 4) {
      _blade(c, w, h, hx, by, lenF: 0.52, color: Colors.white, wide: true);
    } else {
      _staff(c, w, h, hx, AppTheme.gold, beam: true);
    }
  }

  void _staff(Canvas c, double w, double h, double hx, Color orb,
      {bool beam = false}) {
    final topY = h * 0.24;
    c.drawLine(
        Offset(hx, topY + w * 0.04),
        Offset(hx, h * 0.80),
        Paint()
          ..color = AppTheme.violetDeep
          ..strokeWidth = w * 0.024
          ..strokeCap = StrokeCap.round);
    final orbC = Offset(hx, topY);
    if (beam) {
      c.drawRect(
        Rect.fromCenter(
            center: Offset(hx, h * 0.46), width: w * 0.05, height: h * 0.5),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [orb.withValues(alpha: 0.5), orb.withValues(alpha: 0.0)],
          ).createShader(Rect.fromLTWH(hx - w * 0.025, h * 0.2, w * 0.05, h * 0.5)),
      );
    }
    c.drawCircle(orbC, w * 0.090, Paint()..color = orb.withValues(alpha: 0.35));
    c.drawCircle(
      orbC,
      w * 0.058,
      Paint()
        ..shader = RadialGradient(colors: [Colors.white, orb])
            .createShader(Rect.fromCircle(center: orbC, radius: w * 0.058)),
    );
  }

  void _blade(Canvas c, double w, double h, double hx, double by,
      {required double lenF, required Color color, bool wide = false}) {
    final guardY = h * 0.60 + by;
    final topY = guardY - h * lenF;
    final halfW = w * (wide ? 0.045 : 0.028);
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
              center: Offset(hx, guardY), width: w * 0.15, height: h * 0.018),
          Radius.circular(w * 0.01)),
      Paint()..color = AppTheme.gold,
    );
    // 손잡이
    c.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromCenter(
              center: Offset(hx, guardY + h * 0.035),
              width: w * 0.028,
              height: h * 0.06),
          Radius.circular(w * 0.01)),
      Paint()..color = AppTheme.violetDeep,
    );
  }

  @override
  bool shouldRepaint(covariant _CharPainter old) =>
      old.cape != cape || old.breathe != breathe || old.tier != tier;
}
