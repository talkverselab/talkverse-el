import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vietnamese_universe/account/purchase.dart';
import 'package:vietnamese_universe/screens/paywall_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(() => Purchase.products.value = const {});
  testWidgets('결제 시트 — 스토어 가격만·평생 문구·복원·약관(PAYWALL_SPEC §3)', (t) async {
    t.view.physicalSize = const Size(360, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    Purchase.plans = const [
      Plan('lang_vi_1m', 1, 3900, 5500), Plan('lang_vi_3m', 3, 9000, 12900), Plan('lang_vi_1y', 12, 19900, 28500),
      Plan('lang_vi_life', 0, 65000, 92900), Plan('all_1y', 12, 79000, 112900, bundle: true), Plan('all_life', 0, 329000, 469000, bundle: true),
    ];
    // 스토어에서 받은 값만 보인다(코드의 원화·정가 줄은 쓰지 않음)
    ProductDetails pd(String id, String price) => ProductDetails(id: id, title: id, description: '', price: price, rawPrice: 0, currencyCode: 'KRW');
    Purchase.products.value = {
      for (final e in {'lang_vi_1m': '₩3,900', 'lang_vi_3m': '₩9,000', 'lang_vi_1y': '₩19,900', 'lang_vi_life': '₩65,000', 'all_1y': '₩79,000', 'all_life': '₩329,000'}.entries) e.key: pd(e.key, e.value),
    };
    await t.pumpWidget(const MaterialApp(home: Scaffold(body: PaywallScreen())));
    await t.pump();
    expect(find.text('₩5,500'), findsNothing);
    for (final s in ['₩3,900', '₩9,000', '₩19,900', '₩65,000', '₩79,000', '₩329,000', '이전 구매 복원', '이용약관', '개인정보처리방침', '평생 이용권(서비스 운영 기간 동안)', '이용권을 골라 주세요', 'L1~L4 회화 전체(무료는 L1 절반·L2~L4 다섯 편씩)']) {
      expect(find.text(s), findsWidgets, reason: s);
    }
    expect(find.textContaining('이용 기록이 스토어에 제공될 수 있습니다'), findsOneWidget);
    await t.tap(find.text('1개월'));
    await t.pump();
    expect(find.textContaining('갱신 24시간 전까지 해지'), findsOneWidget);
  });

  testWidgets('결제 시트 — 상품을 못 받으면 다시 시도·닫기(끝없이 돌지 않음)', (t) async {
    t.view.physicalSize = const Size(360, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    Purchase.products.value = const {};
    await t.pumpWidget(const MaterialApp(home: Scaffold(body: PaywallScreen())));
    await t.pump();
    expect(find.textContaining('불러오지 못했어요'), findsOneWidget);
    expect(find.text('다시 시도'), findsOneWidget);
    expect(find.text('닫기'), findsOneWidget);
  });
}
