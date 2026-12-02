import 'package:flutter/material.dart';

import '../core/theme.dart';

/// 조음 위치 6곳.
enum Artic { lips, teeth, alveolar, retroflex, palate, velum, glottis }

// 미얀마어 앱 「글자와 발음」에서 옮겨 옴(사용자 2026-12-02 「미얀마어의 글자와 발음 메뉴를 베껴와서」).
// 「글자와 발음」 카드의 그림 — 입 단면(조음 위치)·모음 위치·성조 높낮이. 출시 전 공용 그림으로 바뀐다.

/// 입 단면(왼쪽 = 입술, 오른쪽 = 목) 에 조음 위치 하나를 강조.
class MouthSection extends StatelessWidget {
  final Artic place;
  final Color color;
  const MouthSection({super.key, required this.place, required this.color});

  @override
  Widget build(BuildContext context) => AspectRatio(
        aspectRatio: 220 / 170,
        child: CustomPaint(painter: _MouthPainter(place, color, _labels())),
      );

  static Map<Artic, String> _labels() => {
        Artic.lips: '입술',
        Artic.teeth: '이',
        Artic.alveolar: '잇몸',
        Artic.retroflex: '잇몸 뒤',
        Artic.palate: '센입천장',
        Artic.velum: '여린입천장',
        Artic.glottis: '성문',
      };
}

class _MouthPainter extends CustomPainter {
  final Artic place;
  final Color color;
  final Map<Artic, String> labels;
  _MouthPainter(this.place, this.color, this.labels);

  // 220×170 기준 좌표 — 조음 위치 점.
  static const _spot = {
    Artic.lips: Offset(22, 84),
    Artic.teeth: Offset(40, 76),
    Artic.alveolar: Offset(58, 64),
    Artic.retroflex: Offset(76, 53),
    Artic.palate: Offset(104, 49),
    Artic.velum: Offset(140, 58),
    Artic.glottis: Offset(170, 146),
  };
  static const _labelAt = {
    Artic.lips: Offset(2, 104),
    Artic.teeth: Offset(30, 20),
    Artic.alveolar: Offset(46, 34),
    Artic.retroflex: Offset(66, 4),
    Artic.palate: Offset(98, 18),
    Artic.velum: Offset(134, 28),
    Artic.glottis: Offset(120, 152),
  };

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 220, size.height / 170);
    final line = Paint()
      ..color = AppTheme.ink2.withValues(alpha: 0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    final soft = Paint()..color = const Color(0xFFFBE3E0);

    // 입천장 ~ 목 뒷벽(위 선)
    final roof = Path()
      ..moveTo(26, 70) // 윗입술 안
      ..quadraticBezierTo(16, 72, 14, 80) // 윗입술
      ..moveTo(34, 70)
      ..lineTo(40, 78) // 윗니
      ..lineTo(46, 68)
      ..quadraticBezierTo(56, 56, 70, 52) // 잇몸
      ..quadraticBezierTo(100, 40, 128, 48) // 센입천장
      ..quadraticBezierTo(146, 54, 152, 74) // 여린입천장·목젖
      ..moveTo(176, 40)
      ..lineTo(176, 160); // 목 뒷벽
    // 아래(입술·혀·후두)
    final tongue = Path()
      ..moveTo(14, 90)
      ..quadraticBezierTo(16, 98, 26, 98) // 아랫입술
      ..lineTo(36, 96)
      ..quadraticBezierTo(70, 70, 110, 74) // 혀끝 ~ 혓등
      ..quadraticBezierTo(150, 80, 156, 116) // 혀뿌리
      ..lineTo(160, 140) // 후두 앞
      ..lineTo(160, 160);
    final tongueFill = Path()
      ..moveTo(36, 96)
      ..quadraticBezierTo(70, 70, 110, 74)
      ..quadraticBezierTo(150, 80, 156, 116)
      ..lineTo(156, 130)
      ..quadraticBezierTo(90, 132, 36, 104)
      ..close();
    canvas.drawPath(tongueFill, soft);
    canvas.drawPath(roof, line);
    canvas.drawPath(tongue, line);
    // 코 안 (위 칸)
    canvas.drawPath(
        Path()
          ..moveTo(50, 40)
          ..quadraticBezierTo(110, 22, 176, 40),
        line..color = AppTheme.ink2.withValues(alpha: 0.35));
    // 성대
    canvas.drawLine(const Offset(160, 146), const Offset(176, 146), line..color = AppTheme.ink2.withValues(alpha: 0.75));

    final p = _spot[place]!;
    canvas.drawCircle(p, 11, Paint()..color = color.withValues(alpha: 0.22));
    canvas.drawCircle(p, 5, Paint()..color = color);

    for (final e in _labelAt.entries) {
      final on = e.key == place;
      final tp = TextPainter(
        text: TextSpan(
          text: labels[e.key],
          style: TextStyle(fontSize: on ? 11 : 9, fontWeight: on ? FontWeight.w800 : FontWeight.w500, color: on ? color : AppTheme.muted),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: 90);
      tp.paint(canvas, e.value);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_MouthPainter old) => old.place != place || old.color != color;
}

/// 모음 위치(앞↔뒤, 높↔낮) — 7모음 중 하나를 강조.
class VowelChart extends StatelessWidget {
  final String vowel;
  final Color color;
  const VowelChart({super.key, required this.vowel, required this.color});

  @override
  Widget build(BuildContext context) => AspectRatio(
        aspectRatio: 1.6,
        child: CustomPaint(painter: _VowelPainter(vowel, color, '앞', '뒤', '높음', '낮음')),
      );
}

class _VowelPainter extends CustomPainter {
  final String vowel;
  final Color color;
  final String front, back, high, low;
  _VowelPainter(this.vowel, this.color, this.front, this.back, this.high, this.low);

  static const _pos = {
    'i': Offset(0.12, 0.1),
    'e': Offset(0.22, 0.4),
    'ɛ': Offset(0.32, 0.68),
    'a': Offset(0.52, 0.94),
    'ɔ': Offset(0.86, 0.66),
    'o': Offset(0.88, 0.38),
    'u': Offset(0.9, 0.1),
    'ɯ': Offset(0.7, 0.1), // ư — u 자리에서 입술을 펴고
    'ɤ': Offset(0.68, 0.4), // ơ
    'ə': Offset(0.56, 0.5), // â
  };

  @override
  void paint(Canvas canvas, Size size) {
    const pad = 22.0;
    final w = size.width - pad * 2, h = size.height - pad * 2;
    Offset at(Offset f) => Offset(pad + f.dx * w, pad + f.dy * h);
    final frame = Path()
      ..moveTo(pad, pad)
      ..lineTo(pad + w, pad)
      ..lineTo(pad + w, pad + h)
      ..lineTo(pad + w * 0.35, pad + h)
      ..close();
    canvas.drawPath(frame, Paint()
      ..color = AppTheme.line
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5);
    void label(String s, Offset o, {Color c = AppTheme.muted, double fs = 9, FontWeight fw = FontWeight.w500}) {
      final tp = TextPainter(text: TextSpan(text: s, style: TextStyle(fontSize: fs, color: c, fontWeight: fw)), textDirection: TextDirection.ltr)
        ..layout();
      tp.paint(canvas, o - Offset(tp.width / 2, tp.height / 2));
    }

    label(front, Offset(pad, 8));
    label(back, Offset(pad + w, 8));
    label(high, Offset(pad - 2, pad + h / 2 - 10));
    label(low, Offset(pad + w * 0.25, pad + h + 12));
    for (final e in _pos.entries) {
      final on = e.key == vowel;
      final c = at(e.value);
      canvas.drawCircle(c, on ? 13 : 9, Paint()..color = on ? color : AppTheme.card);
      if (!on) {
        canvas.drawCircle(c, 9, Paint()
          ..color = AppTheme.line
          ..style = PaintingStyle.stroke);
      }
      label(e.key, c, c: on ? AppTheme.paper : AppTheme.ink2, fs: on ? 13 : 10, fw: FontWeight.w800);
    }
  }

  @override
  bool shouldRepaint(_VowelPainter old) => old.vowel != vowel || old.color != color;
}

/// 성조 높낮이 — 네 성조를 나란히, 지금 성조를 강조.
