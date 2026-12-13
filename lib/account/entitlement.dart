import 'package:flutter/material.dart';

import '../screens/paywall_screen.dart';
import 'account.dart';
import 'purchase.dart';

/// 유료 이용권 판정 — Talkverse 계정 이용권(lang 'el', auth.talkverse.uk) OR 이 기기에서 산·복원한 이용권(언어 1m·3m·1y·평생, 종합 1y·평생).
/// 한자 앱과 같은 구성(2026-11-02). 무엇을 잠글지는 아직 정하지 않았다 — 지금은 아무것도 잠그지 않는다.
class Entitlement {
  Entitlement._();
  static const lang = 'el';
  // 서버가 종합 이용권을 'all' 로 내려주는 경우도 연다(외부 리뷰 12-13)
  static bool get premium => Account.has(lang) || Account.has('all') || Purchase.owns(lang);

  /// 말하기 시험(OPI·OPIc) 메뉴 권한 — 「프로+OPI」·언어 평생·종합이 연다. 프로만으로는 안 열린다.
  static bool get exam => Account.hasExam(lang) || Purchase.ownsExam(lang);

  static Future<void> showPaywall(BuildContext context) =>
      PaywallScreen.show(context);
}
