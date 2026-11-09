import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vietnamese_universe/account/purchase.dart';
import 'package:vietnamese_universe/screens/paywall_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));
  testWidgets('결제 시트 — 가격표·평생 문구·복원·약관', (t) async {
    t.view.physicalSize = const Size(360, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    Purchase.plans = const [
      Plan('lang_vi_1m', 1, 3900, 5500), Plan('lang_vi_3m', 3, 9000, 12900), Plan('lang_vi_1y', 12, 19900, 28500),
      Plan('lang_vi_life', 0, 49000, 69900), Plan('all_1y', 12, 79000, 112900, bundle: true), Plan('all_life', 0, 329000, 469000, bundle: true),
    ];
    await t.pumpWidget(const MaterialApp(home: Scaffold(body: PaywallScreen())));
    await t.pump();
    for (final s in ['₩3,900', '₩5,500', '₩9,000', '₩19,900', '₩49,000', '₩79,000', '₩329,000', '₩469,000', '이전 구매 복원', '이용약관', '개인정보처리방침', '평생 이용권(서비스 운영 기간 동안)', '이용권을 골라 주세요']) {
      expect(find.text(s), findsWidgets, reason: s);
    }
    await t.tap(find.text('1개월'));
    await t.pump();
    expect(find.textContaining('갱신 24시간 전까지 해지'), findsOneWidget);
  });
}
