import 'package:flutter/material.dart';

import '../screens/paywall_screen.dart';
import 'account.dart';
import 'purchase.dart';

/// 유료 이용권 판정 — Talkverse 계정 이용권(lang 'vi', auth.talkverse.uk) OR 이 기기에서 산·복원한 평생 이용권(스토어).
/// 한자 앱과 같은 구성(2026-11-02). 무엇을 잠글지는 아직 정하지 않았다 — 지금은 아무것도 잠그지 않는다.
class Entitlement {
  Entitlement._();
  static const lang = 'vi';
  static bool get premium => Account.has(lang) || Purchase.owns(lang);

  static Future<void> showPaywall(BuildContext context) =>
      PaywallScreen.show(context);
}
