import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Talkverse 마스코트 "Comet Ranger" — GPT 생성 스프라이트(빈손 영웅) + tier 무기 PNG 오버레이.
///
/// - 본체: `assets/character/comet_ranger.png` (699×938, 빈손·들린 주먹).
/// - tier(0~5) = 든 손의 무기: 0 빈손 · 1 지팡이 · 2 검 · 3 도끼 · 4 낫검 · 5 마법스태프.
///   무기는 `assets/weapons/w{n}_*.png` 를 주먹 위치에 얹는다.
/// - 모든 배치는 LayoutBuilder로 contain-fit 프레임을 계산해 박스 비율과 무관하게 비율 유지.
class CharacterAvatar extends StatefulWidget {
  final int tier;
  final bool animate;
  const CharacterAvatar({super.key, this.tier = 0, this.animate = true});

  @override
  State<CharacterAvatar> createState() => _CharacterAvatarState();
}

class _CharacterAvatarState extends State<CharacterAvatar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _bob;

  @override
  void initState() {
    super.initState();
    _bob = AnimationController(
        vsync: this, duration: const Duration(seconds: 4))
      ..repeat();
    if (!widget.animate) _bob.stop();
  }

  @override
  void dispose() {
    _bob.dispose();
    super.dispose();
  }

  // 캐릭터 스프라이트 비율(가로/세로). 새 플랫 마스코트(803×1278).
  static const double _charAspect = 803 / 1278;

  // 든 주먹(그립) 위치 — 캐릭터 프레임 기준 분수 좌표(새 캐릭터 우하단 주먹).
  static const double _gripFx = 0.60;
  static const double _gripFy = 0.70;

  // tier별 무기: 에셋 경로 · 가로세로비 · 캐릭터높이 대비 무기높이 · 그립 앵커(무기 세로에서 위에서부터 비율, 1=핸들끝).
  static const Map<int, _Weapon> _weapons = {
    1: _Weapon('assets/weapons/w1_staff.png', 96 / 424, 0.52, 0.88),
    2: _Weapon('assets/weapons/w2_sword.png', 200 / 607, 0.50, 0.85),
    3: _Weapon('assets/weapons/w3_axe.png', 248 / 572, 0.50, 0.85),
    4: _Weapon('assets/weapons/w4_scimitar.png', 190 / 720, 0.58, 0.86),
    5: _Weapon('assets/weapons/w5_grandstaff.png', 286 / 735, 0.60, 0.88),
  };

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final w = c.maxWidth.isFinite ? c.maxWidth : 120.0;
        final h = c.maxHeight.isFinite ? c.maxHeight : 168.0;
        // contain-fit 프레임 계산.
        double fw, fh, ox, oy;
        if (w / h >= _charAspect) {
          fh = h;
          fw = h * _charAspect;
          ox = (w - fw) / 2;
          oy = 0;
        } else {
          fw = w;
          fh = w / _charAspect;
          ox = 0;
          oy = (h - fh) / 2;
        }

        final weapon = _weapons[widget.tier];

        return AnimatedBuilder(
          animation: _bob,
          builder: (context, _) {
            final bob = math.sin(_bob.value * 2 * math.pi) * fh * 0.012;
            return Stack(
              clipBehavior: Clip.none,
              children: [
                // 본체
                Positioned(
                  left: ox,
                  top: oy + bob,
                  width: fw,
                  height: fh,
                  child: Image.asset(
                    'assets/character/comet_ranger.png',
                    fit: BoxFit.fill,
                    filterQuality: FilterQuality.medium,
                  ),
                ),
                // 무기 (tier 1~5)
                if (weapon != null)
                  _buildWeapon(weapon, fw, fh, ox, oy + bob),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildWeapon(
      _Weapon weapon, double fw, double fh, double ox, double oy) {
    final wh = fh * weapon.heightFactor;
    final ww = wh * weapon.aspect;
    final gripX = ox + fw * _gripFx;
    final gripY = oy + fh * _gripFy;
    // 무기를 그립점에 맞춰 배치(무기의 gripFromBottom 지점이 주먹에 오도록).
    final left = gripX - ww / 2;
    final top = gripY - wh * weapon.gripAnchor;
    return Positioned(
      left: left,
      top: top,
      width: ww,
      height: wh,
      child: Transform.rotate(
        angle: -0.12, // 들린 손 각도에 맞춰 살짝 기울임
        alignment: Alignment.bottomCenter,
        child: Image.asset(
          weapon.path,
          fit: BoxFit.contain,
          filterQuality: FilterQuality.medium,
        ),
      ),
    );
  }
}

class _Weapon {
  final String path;
  final double aspect; // 가로/세로
  final double heightFactor; // 캐릭터 프레임 높이 대비
  final double gripAnchor; // 그립점 = 무기 세로에서 위에서부터의 비율(1=핸들 끝)
  const _Weapon(this.path, this.aspect, this.heightFactor, this.gripAnchor);
}
