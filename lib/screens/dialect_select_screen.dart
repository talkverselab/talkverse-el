import 'package:flutter/material.dart' hide Text;
import '../core/tr_text.dart';

import '../core/app_prefs.dart';
import '../core/theme.dart';
import '../widgets/dream_sky.dart';
import 'home_shell_screen.dart';
import 'login_screen.dart';

/// 방언 선택. 북부=하노이 / 남부=호치민.
/// 선택값은 전역 [AppPrefs.dialect]에 저장되고, 모든 콘텐츠는 이 값으로 북/남 열을 골라 참조한다.
/// [reselect]=true 면 메인에서 다시 고르기(선택 시 pop, 뒤로=메인). false면 온보딩(뒤로=로그인).
class DialectSelectScreen extends StatelessWidget {
  final bool reselect;
  const DialectSelectScreen({super.key, this.reselect = false});

  Future<void> _choose(BuildContext context, Dialect d) async {
    await AppPrefs.setDialect(d);
    if (!context.mounted) return;
    if (reselect) {
      Navigator.of(context).pop();
      return;
    }
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 600),
        pageBuilder: (context, a, secondary) => const HomeShellScreen(),
        transitionsBuilder: (context, a, secondary, child) =>
            FadeTransition(opacity: a, child: child),
      ),
    );
  }

  void _back(BuildContext context) {
    if (reselect) {
      Navigator.of(context).pop();
    } else {
      // 온보딩 경로: 로그인으로 되돌아가기
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SizedBox.expand(
        child: DreamSky(
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
              child: Column(
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: IconButton(
                      onPressed: () => _back(context),
                      icon: const Icon(
                        Icons.arrow_back_rounded,
                        color: AppTheme.ink,
                      ),
                    ),
                  ),
                  const Text(
                    '어느 지역 말투로 배울까요?',
                    style: TextStyle(
                      color: AppTheme.ink,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    '메뉴는 같고, 회화·어감만 선택한 지역 기준으로 나와요. (나중에 변경 가능)',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.black54, fontSize: 13),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: _RegionCard(
                      isSouth: false,
                      city: '하노이',
                      region: '북부',
                      sample: 'nhé 😊 · nhỉ 🤔',
                      onTap: () => _choose(context, Dialect.north),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: _RegionCard(
                      isSouth: true,
                      city: '호치민',
                      region: '남부',
                      sample: 'nha 🥰 · nghen 🥺',
                      onTap: () => _choose(context, Dialect.south),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RegionCard extends StatelessWidget {
  final bool isSouth;
  final String city;
  final String region;
  final String sample;
  final VoidCallback onTap;
  const _RegionCard({
    required this.isSouth,
    required this.city,
    required this.region,
    required this.sample,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final accent = isSouth ? const Color(0xFF2BB7B3) : const Color(0xFFD7263D);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.8),
            width: 2,
          ),
          boxShadow: [
            BoxShadow(
              color: accent.withValues(alpha: 0.22),
              blurRadius: 18,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // 하늘 + 스카이라인
            // 그림(없으면 옛 스카이라인)
            Image.asset(
              isSouth
                  ? 'assets/images/dialect_hcmc.jpg'
                  : 'assets/images/dialect_hanoi.jpg',
              fit: BoxFit.cover,
              alignment: const Alignment(0.3, 1),
              errorBuilder: (_, _, _) =>
                  CustomPaint(painter: _SkylinePainter(isSouth: isSouth)),
            ),
            // 텍스트 오버레이
            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: accent,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      region,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    city,
                    style: TextStyle(
                      color: AppTheme.ink,
                      fontSize: 30,
                      fontWeight: FontWeight.w900,
                      shadows: [
                        Shadow(
                          color: Colors.white.withValues(alpha: 0.7),
                          blurRadius: 8,
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.75),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          sample,
                          style: const TextStyle(
                            color: AppTheme.ink,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: accent,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Row(
                          children: [
                            Text(
                              '선택',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            SizedBox(width: 4),
                            Icon(
                              Icons.arrow_forward_rounded,
                              color: Colors.white,
                              size: 18,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 플랫 일러스트 스카이라인. 남부=호치민(비텍스코+콜로니얼+노트르담), 북부=하노이(국기탑+탑+탑루).
class _SkylinePainter extends CustomPainter {
  final bool isSouth;
  _SkylinePainter({required this.isSouth});

  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height;
    // 하늘 그라데이션
    final sky = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: isSouth
            ? [const Color(0xFFD9F2EC), const Color(0xFFF3FBF6)]
            : [const Color(0xFFFBE6E6), const Color(0xFFFDF4F2)],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    c.drawRect(Rect.fromLTWH(0, 0, w, h), sky);

    final groundY = h * 0.82;
    Paint fill(Color col) => Paint()..color = col;

    if (isSouth) {
      // 비텍스코 타워(청록, 위로 갈수록 좁아지고 헬리패드 디스크)
      final tx = w * 0.30;
      final tower = Path()
        ..moveTo(tx - 16, groundY)
        ..lineTo(tx - 10, h * 0.34)
        ..lineTo(tx + 10, h * 0.34)
        ..lineTo(tx + 16, groundY)
        ..close();
      c.drawPath(tower, fill(const Color(0xFF1FA6A0)));
      c.drawOval(
        Rect.fromCenter(
          center: Offset(tx + 14, h * 0.40),
          width: 34,
          height: 12,
        ),
        fill(const Color(0xFF7FD6D0)),
      );
      // 콜로니얼(노란 건물 + 빨간 지붕 + 국기)
      final bx = w * 0.52;
      c.drawRect(
        Rect.fromLTWH(bx - 40, h * 0.58, 80, groundY - h * 0.58),
        fill(const Color(0xFFF6D365)),
      );
      final roof = Path()
        ..moveTo(bx - 46, h * 0.58)
        ..lineTo(bx, h * 0.50)
        ..lineTo(bx + 46, h * 0.58)
        ..close();
      c.drawPath(roof, fill(const Color(0xFFE05B49)));
      c.drawRect(
        Rect.fromLTWH(bx - 1.5, h * 0.43, 3, h * 0.07),
        fill(const Color(0xFF8A5A2B)),
      );
      _flag(c, Rect.fromLTWH(bx + 1.5, h * 0.43, 14, 9));
      // 유리 타워(파랑)
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 0.68, h * 0.44, 30, groundY - h * 0.44),
          const Radius.circular(4),
        ),
        fill(const Color(0xFF7FB4E6)),
      );
      // 노트르담(빨강 쌍탑)
      for (final dx in [w * 0.83, w * 0.88]) {
        c.drawRect(
          Rect.fromLTWH(dx - 7, h * 0.55, 14, groundY - h * 0.55),
          fill(const Color(0xFFC0392B)),
        );
        final sp = Path()
          ..moveTo(dx - 7, h * 0.55)
          ..lineTo(dx, h * 0.47)
          ..lineTo(dx + 7, h * 0.55)
          ..close();
        c.drawPath(sp, fill(const Color(0xFF96281B)));
      }
    } else {
      // 하노이 국기탑(Cột cờ) — 높고 좁아지는 탑
      final fx = w * 0.26;
      final flagTower = Path()
        ..moveTo(fx - 14, groundY)
        ..lineTo(fx - 7, h * 0.30)
        ..lineTo(fx + 7, h * 0.30)
        ..lineTo(fx + 14, groundY)
        ..close();
      c.drawPath(flagTower, fill(const Color(0xFFC98A3C)));
      c.drawRect(
        Rect.fromLTWH(fx - 1.5, h * 0.22, 3, h * 0.09),
        fill(const Color(0xFF8A5A2B)),
      );
      _flag(c, Rect.fromLTWH(fx + 1.5, h * 0.22, 14, 9));
      // 탑 루아(거북탑) — 3단 누각
      final tx = w * 0.55;
      double ty = h * 0.50;
      double tw = 88;
      for (int i = 0; i < 3; i++) {
        c.drawRect(
          Rect.fromLTWH(tx - tw / 2, ty, tw, h * 0.10),
          fill(const Color(0xFFB8763A)),
        );
        // 처마 지붕
        final eave = Path()
          ..moveTo(tx - tw / 2 - 8, ty)
          ..lineTo(tx, ty - 14)
          ..lineTo(tx + tw / 2 + 8, ty)
          ..close();
        c.drawPath(eave, fill(const Color(0xFF7A4A22)));
        ty += h * 0.10;
        tw -= 22;
      }
      // 빨간 정자(One Pillar 느낌)
      final px = w * 0.82;
      c.drawRect(
        Rect.fromLTWH(px - 5, h * 0.60, 10, groundY - h * 0.60),
        fill(const Color(0xFF8A5A2B)),
      );
      c.drawRect(
        Rect.fromLTWH(px - 26, h * 0.52, 52, h * 0.09),
        fill(const Color(0xFFD7263D)),
      );
      final pr = Path()
        ..moveTo(px - 32, h * 0.52)
        ..lineTo(px, h * 0.45)
        ..lineTo(px + 32, h * 0.52)
        ..close();
      c.drawPath(pr, fill(const Color(0xFFA01B2E)));
    }

    // 땅 + 나무 (공통)
    c.drawRect(
      Rect.fromLTWH(0, groundY, w, h - groundY),
      fill(const Color(0xFFCBE3A8)),
    );
    for (final tx in [w * 0.08, w * 0.44, w * 0.74, w * 0.95]) {
      c.drawCircle(Offset(tx, groundY - 10), 12, fill(const Color(0xFF8BC34A)));
      c.drawRect(
        Rect.fromLTWH(tx - 2, groundY - 10, 4, 12),
        fill(const Color(0xFF7A5230)),
      );
    }
  }

  void _flag(Canvas c, Rect r) {
    c.drawRect(r, Paint()..color = const Color(0xFFDA251D));
  }

  @override
  bool shouldRepaint(covariant _SkylinePainter old) => old.isSouth != isSouth;
}
