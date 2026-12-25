import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'account.dart';
import '../core/embed_env.dart';

/// 판매 상품 하나(가격은 스토어가 정한다 — [krw] 는 스토어 가격을 못 받았을 때의 참고가).
/// 가격·상품 ID 규칙 = Talkverse 공통(2026-11-09 사용자 결정): 언어 1개 `lang_<코드>_1m`·`_3m`·`_1y`(자동 갱신 구독)·`_life`(비소모성),
/// 종합 패키지(모든 언어) `all_1y`·`all_life`. 앱 안에서는 사이트 가격을 안내·유도하지 않는다(스토어 규정).
class Plan {
  final String id;
  final int months; // 0 = 평생
  final bool bundle;
  final int krw; // 앱 할인가(출시 기념·정기 할인 30%)
  final int listKrw; // 앱 정가 — 할인가 옆에 취소선으로
  final bool exam; // 프로+OPI(말하기 시험 메뉴 포함) 구독 — 언어 평생·종합도 함께 연다(~/talkverse/NOTICES.md 12-03)
  const Plan(this.id, this.months, this.krw, this.listKrw, {this.bundle = false, this.exam = false});
  bool get lifetime => months == 0;
}

/// 앱 안 결제 — Talkverse 공용 클라이언트(한자앱 방식, 일본어앱 2026-11-09 판을 옮김). 가격표 ~/talkverse/PRICING.md. 결제는 스토어(iOS StoreKit 2 · Android Play Billing),
/// 이용권 기록은 Talkverse ID(auth.talkverse.uk POST /me/purchases).
/// - 로그인 없이도 사고 복원할 수 있다(스토어가 기억 → 이 기기에 저장).
/// - 로그인돼 있으면 서버가 스토어에 확인해 계정 이용권으로 기록 → 다른 기기·다른 플랫폼에서도 열림. 로그인 전에 산 것은 로그인할 때 서버로 보낸다.
/// - 구독은 기기에 「구매 시각 + 기간 + 3일」까지만 열어 둔다. 자동 갱신되면 스토어가 새 거래를 보내 기한이 늘어난다(해지하면 그 기한에 닫힘).
///   기간의 최종 판단은 서버(계정 이용권)가 한다.
class Purchase {
  Purchase._();

  static String lang = 'el';
  static List<Plan> plans = const [];
  /// 상품 ID → 만료 시각(ms, 평생이면 0)
  static final owned = ValueNotifier<Map<String, int>>(const {});
  static final products = ValueNotifier<Map<String, ProductDetails>>(const {});
  /// 구매 진행 상태 알림(화면이 듣고 안내): null = 없음, 'pending' · 'error' · 'done' · 'restored' · 'nothing'
  static final status = ValueNotifier<String?>(null);
  static StreamSubscription<List<PurchaseDetails>>? _sub;
  static bool _restoring = false, _restoredAny = false;
  /// 옛 평생 상품 ID(2026-11-02 첫 판) — 복원·영수증에 오면 `lang_<코드>_life` 로 친다.
  static const _legacy = <String, String>{};

  static Plan? plan(String id) => plans.where((p) => p.id == id).firstOrNull;

  /// 이 언어를 열 수 있는가 — 언어 상품(lang_<코드>_*) 또는 종합(all_*) 중 기한이 남은 것이 있으면.
  static bool owns(String code) {
    final now = DateTime.now().millisecondsSinceEpoch;
    return owned.value.entries.any((e) => (e.key.startsWith('lang_${code}_') || e.key.startsWith('all_')) && (e.value == 0 || e.value > now));
  }

  /// 말하기 시험(OPI·OPIc) 메뉴를 여는 상품이 있는가 — 프로+OPI(lang_<코드>_exam_*)·언어 평생·종합 중 기한이 남은 것. 프로만으로는 안 열린다.
  static bool ownsExam(String code) {
    final now = DateTime.now().millisecondsSinceEpoch;
    return owned.value.entries.any((e) => (e.key.startsWith('lang_${code}_exam_') || e.key == 'lang_${code}_life' || e.key.startsWith('all_')) && (e.value == 0 || e.value > now));
  }

  static Future<void> configure(String code, List<Plan> list) async {
    lang = code;
    plans = list;
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(pk('iap_owned2'));
    final m = <String, int>{if (raw != null) ...(jsonDecode(raw) as Map).map((k, v) => MapEntry('$k', (v as num).toInt()))};
    if ((p.getStringList(pk('iap_owned')) ?? const []).contains(code)) m['lang_${code}_life'] = 0; // 옛 저장 방식(평생 하나)
    // PAYWALL_SPEC §4(11-23): <언어>_entitlement_v1 · 종합은 언어 공통 all_entitlement_v1 에도 — 통합 앱에서 언어를 바꿔도 유효
    for (final k in [pk('entitlement_v1'), 'all_entitlement_v1']) {
      final r = p.getString(k);
      if (r == null) continue;
      try {
        (jsonDecode(r) as Map).forEach((id, v) => m['$id'] = (v as num).toInt());
      } catch (_) {}
    }
    owned.value = m;
    Account.user.addListener(_onAccount);
    if (kIsWeb || !(Platform.isIOS || Platform.isAndroid)) return;
    // 통합 앱에서는 구매 스트림을 통합 앱 하나만 듣고 [onUpdates] 로 넘겨준다(EMBED_GUIDE §5)
    if (!Embed.embedded) _sub ??= InAppPurchase.instance.purchaseStream.listen(_onUpdates, onError: (_) => status.value = 'error');
    try {
      if (!await InAppPurchase.instance.isAvailable()) return;
      final r = await InAppPurchase.instance.queryProductDetails({for (final x in list) x.id});
      products.value = {for (final d in r.productDetails) d.id: d};
      // 시작 때 복원 조회(§4) — 안드로이드만 조용히. iOS 는 Apple ID 확인 창이 뜰 수 있어 「구매 복원」 단추로만
      if (Platform.isAndroid && !Embed.embedded) await InAppPurchase.instance.restorePurchases();
    } catch (_) {}
  }

  /// 상품 정보를 스토어에서 다시 받는다(결제 화면 「다시 시도」). 받은 상품 수.
  /// 이용권 창을 열 때도 부른다 — 받는 중이면 같은 받기를 기다리고(겹침 방지), 스토어 확인은 10초에서 끊는다(NOTICES 12-10 04:30).
  static Future<int> reloadProducts() => _reload ??= _reloadOnce().whenComplete(() => _reload = null);
  static Future<int>? _reload;
  static Future<int> _reloadOnce() async {
    if (kIsWeb || !(Platform.isIOS || Platform.isAndroid)) return 0;
    try {
      await () async {
        if (!await InAppPurchase.instance.isAvailable()) return;
        final r = await InAppPurchase.instance.queryProductDetails({for (final x in plans) x.id});
        products.value = {for (final d in r.productDetails) d.id: d};
      }().timeout(const Duration(seconds: 10));
    } catch (_) {}
    return products.value.length;
  }

  /// 스토어 표시 가격(예 ₩3,900). 상품을 못 받았으면 null.
  static String? price(String id) => products.value[id]?.price;

  /// 이 언어의 자동 갱신 구독인가(1·3개월·1년). 평생·종합·다른 언어는 아님.
  @visibleForTesting
  static bool isLangSub(String id) => RegExp('^lang_${RegExp.escape(lang)}_(exam_)?\\d+[my]\$').hasMatch(id);

  /// [id] 를 살 때 대신 끝낼 옛 구독 — Play 가 준 살아 있는 구매 중 이 언어의 다른 기간 구독(가장 최근 것). 없으면 null.
  @visibleForTesting
  static GooglePlayPurchaseDetails? subToReplace(String id, List<GooglePlayPurchaseDetails> live) {
    if (!isLangSub(id)) return null;
    final subs = [
      for (final p in live)
        if (p.productID != id && isLangSub(p.productID) && p.billingClientPurchase.purchaseState == PurchaseStateWrapper.purchased) p,
    ]..sort((a, b) => b.billingClientPurchase.purchaseTime.compareTo(a.billingClientPurchase.purchaseTime));
    return subs.firstOrNull;
  }

  /// 새로 산 구독 [id] 가 들어오면 기억해 둔 이 언어의 다른 구독은 지운다(바꾸기로 끝난 것). 평생·종합은 그대로.
  @visibleForTesting
  static Map<String, int> withoutReplaced(String id, Map<String, int> have) =>
      isLangSub(id) ? {for (final e in have.entries) if (e.key == id || !isLangSub(e.key)) e.key: e.value} : have;

  static Future<bool> buy(String id) async {
    final d = products.value[id];
    if (d == null) {
      status.value = 'error';
      return false;
    }
    status.value = 'pending';
    // 자동 갱신 구독도 이 호출로 산다(in_app_purchase 는 구독·비소모성을 같은 경로로 처리).
    try {
      // 안드로이드: 이 언어의 다른 기간 구독이 살아 있으면 그 구독을 「바꾸는」 것으로 산다 — 두 구독이 겹쳐 결제되지 않게(12-25).
      // 살아 있는지는 사기 직전에 Play 에 묻는다(Play 의 구매 시각은 자동 갱신돼도 그대로라 「구매 시각+기간」으로는 알 수 없음). iOS 는 구독 그룹이 알아서 바꾼다.
      GooglePlayPurchaseDetails? old;
      if (!kIsWeb && Platform.isAndroid && isLangSub(id)) {
        final past = await InAppPurchase.instance.getPlatformAddition<InAppPurchaseAndroidPlatformAddition>().queryPastPurchases().timeout(const Duration(seconds: 10));
        if (past.error != null) {
          status.value = 'error'; // 옛 구독이 있는지 모르는 채로 새 구독을 팔지 않는다
          return false;
        }
        old = subToReplace(id, past.pastPurchases);
      }
      final ok = await InAppPurchase.instance.buyNonConsumable(purchaseParam: old == null
          ? PurchaseParam(productDetails: d)
          : GooglePlayPurchaseParam(productDetails: d, changeSubscriptionParam: ChangeSubscriptionParam(oldPurchaseDetails: old)));
      if (!ok) status.value = 'error';
      return ok;
    } catch (_) {
      status.value = 'error'; // 스토어 호출 예외 — 'pending' 에 멈추지 않게
      return false;
    }
  }

  /// 구매 복원(스토어 심사 요구). 결과는 [status] 로: 'restored' 또는 'nothing'.
  static Future<void> restore() async {
    _restoring = true;
    _restoredAny = false;
    status.value = 'pending';
    try {
      await InAppPurchase.instance.restorePurchases().timeout(const Duration(seconds: 30));
    } catch (_) {
      _restoring = false;
      status.value = 'error'; // 스토어 예외·시간 초과
      return;
    }
    // 복원할 것이 없으면 스트림에 아무것도 안 오는 플랫폼이 있다 — 잠시 뒤 결과를 정한다
    Future.delayed(const Duration(seconds: 4), () {
      if (_restoring) {
        _restoring = false;
        status.value = _restoredAny ? 'restored' : 'nothing';
      }
    });
  }

  static String? _known(String productId) {
    final id = _legacy[productId] ?? productId;
    return plan(id) != null || id.startsWith('lang_') || id.startsWith('all_') ? id : null;
  }

  /// 통합 앱의 공용 결제가 받은 구매 갱신을 넘기는 입구(이 언어 상품만 처리된다).
  static Future<void> onUpdates(List<PurchaseDetails> list) => _onUpdates(list);
  static Future<void> onPurchaseUpdates(List<PurchaseDetails> list) => _onUpdates(list);

  /// 단독 앱 구매 스트림 수신을 끊는다.
  static Future<void> detachStream() async {
    await _sub?.cancel();
    _sub = null;
  }

  static Future<void> _onUpdates(List<PurchaseDetails> list) async {
    for (final pd in list) {
      final id = _known(pd.productID);
      switch (pd.status) {
        case PurchaseStatus.pending:
          status.value = 'pending';
        case PurchaseStatus.error:
          status.value = 'error';
        case PurchaseStatus.canceled:
          status.value = null;
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          if (id != null) {
            final exp = await _grant(id, pd);
            final live = exp == 0 || exp > DateTime.now().millisecondsSinceEpoch;
            if (pd.status == PurchaseStatus.purchased) {
              status.value = 'done';
            } else if (live) {
              // 기한이 남은 것만 「복원됨」으로 센다
              _restoredAny = true;
              status.value = 'restored';
              if (_restoring) _restoring = false;
            }
          }
      }
      if (pd.pendingCompletePurchase && !Embed.embedded) await InAppPurchase.instance.completePurchase(pd); // 통합 앱이면 완료 처리는 통합 앱이
    }
  }

  @visibleForTesting
  static int expiryOf(String id, PurchaseDetails pd) {
    final months = plan(id)?.months ?? (id.endsWith('_1m') ? 1 : id.endsWith('_3m') ? 3 : id.endsWith('_1y') ? 12 : 0);
    if (months == 0) return 0;
    final t = DateTime.fromMillisecondsSinceEpoch(int.tryParse(pd.transactionDate ?? '') ?? DateTime.now().millisecondsSinceEpoch);
    final byTxn = DateTime(t.year, t.month + months, t.day + 3, t.hour, t.minute).millisecondsSinceEpoch;
    // 안드로이드: 스토어가 돌려준 구독 = 지금 가진 구독(끝난 것은 돌려주지 않음) → 갱신된 구독이 잠기지 않게 지금부터 3일은 연다
    if (pd is! GooglePlayPurchaseDetails) return byTxn;
    final live = DateTime.now().add(const Duration(days: 3)).millisecondsSinceEpoch;
    return live > byTxn ? live : byTxn;
  }

  /// 이용권을 기록하고 그 기한(ms, 평생 0)을 돌려준다.
  static Future<int> _grant(String id, PurchaseDetails pd) async {
    final exp = expiryOf(id, pd);
    if (pd.status == PurchaseStatus.purchased) owned.value = withoutReplaced(id, owned.value);
    final cur = owned.value[id];
    final keep = cur != null && (cur == 0 || (exp != 0 && cur > exp)); // 더 긴 기한이 있으면 유지
    if (!keep) owned.value = {...owned.value, id: exp};
    final p = await SharedPreferences.getInstance();
    await p.setString(pk('iap_owned2'), jsonEncode(owned.value));
    await p.setString(pk('entitlement_v1'), jsonEncode({for (final e in owned.value.entries) if (e.key.startsWith('lang_$lang') || e.key.startsWith('all_')) e.key: e.value}));
    final all = {for (final e in owned.value.entries) if (e.key.startsWith('all_')) e.key: e.value};
    // 다른 언어 앱이 적어 둔 값과 합친다 — 같은 상품은 더 긴 기한(0 = 평생)을 남긴다(외부 리뷰 12-13)
    if (all.isNotEmpty) {
      final merged = <String, int>{};
      try {
        final old = p.getString('all_entitlement_v1');
        if (old != null) (jsonDecode(old) as Map).forEach((k, v) => merged['$k'] = (v as num).toInt());
      } catch (_) {}
      all.forEach((k, v) {
        final o = merged[k];
        merged[k] = (o == null) ? v : (o == 0 || v == 0) ? 0 : (o > v ? o : v);
      });
      await p.setString('all_entitlement_v1', jsonEncode(merged));
    }
    // 서버로 보낼 영수증 — 로그인 전이면 쌓아 두었다가 로그인 때 보낸다
    final rec = {
      'platform': Platform.isIOS ? 'ios' : 'android',
      'product_id': pd.productID,
      if (Platform.isIOS) 'transaction_id': pd.purchaseID,
      if (Platform.isAndroid) 'purchase_token': pd.verificationData.serverVerificationData,
    };
    await p.setStringList(pk('iap_pending'), {...?p.getStringList(pk('iap_pending')), jsonEncode(rec)}.toList());
    await _flush();
    return exp;
  }

  static void _onAccount() {
    if (Account.signedIn) _flush();
  }

  /// 쌓인 영수증을 계정에 붙인다. 실패한 것은 남겨 두고 다음에 다시.
  static Future<void> _flush() async {
    final at = Account.signedIn ? await Account.accessToken() : null;
    if (at == null) return;
    final p = await SharedPreferences.getInstance();
    final left = <String>[];
    var sent = false;
    for (final s in [...?p.getStringList(pk('iap_pending'))]) {
      try {
        final r = await http.post(Uri.parse('${Account.base}/me/purchases'),
            headers: {'Authorization': 'Bearer $at', 'Content-Type': 'application/json'},
            body: jsonEncode({...jsonDecode(s) as Map<String, dynamic>, 'client_id': Account.clientId})).timeout(const Duration(seconds: 15));
        if (r.statusCode == 200) {
          sent = true;
        } else if (r.statusCode != 400) {
          left.add(s); // 401·403·404·409·429·5xx = 일시 오류일 수 있음 → 다시
        } // 400(잘못된 영수증)만 버린다
      } catch (_) {
        left.add(s);
      }
    }
    await p.setStringList(pk('iap_pending'), left);
    if (sent) await Account.refresh(); // 이용권 다시 받기
  }
}
