import 'package:flutter/material.dart';

import '../core/theme.dart';

/// 화면 바탕 — talkverse.uk 첫 화면의 파스텔 메시 그라데이션.
/// 흰 바탕에 복숭아·분홍·라벤더·하늘색 원을 번지게 깔고, 위 15% → 아래 55% 흰 막을 덮는다.
/// (구 코스믹 하늘 → Daydream 종이 배경을 대체. 이름은 호출부 호환을 위해 유지)
class DreamSky extends StatelessWidget {
  final Widget? child;
  const DreamSky({super.key, this.child});

  // 사이트 .mesh 색
  static const _peach = Color(0xFFFFD39B);
  static const _pink = Color(0xFFF5B8E6);
  static const _lavender = Color(0xFFA9A4FF);
  static const _sky = Color(0xFF8FE3FF);

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppTheme.washed,
      child: SizedBox.expand(
        child: Stack(
          children: [
            Positioned(top: -120, left: -110, child: _blob(320, _peach)),
            Positioned(top: -150, left: 60, child: _blob(300, _pink)),
            Positioned(top: -90, right: -120, child: _blob(340, _lavender)),
            Positioned(top: 120, right: -140, child: _blob(300, _sky)),
            // 흰 막 — 위는 옅게, 아래로 갈수록 진하게(본문 가독성)
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x26FFFFFF), Color(0x8CFFFFFF), Colors.white],
                    stops: [0.0, 0.35, 0.6],
                  ),
                ),
              ),
            ),
            ?child,
          ],
        ),
      ),
    );
  }

  Widget _blob(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [color.withValues(alpha: 0.75), color.withValues(alpha: 0)],
        ),
      ),
    );
  }
}
