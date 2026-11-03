import 'package:flutter/material.dart';

import '../account/account.dart';
import '../account/entitlement.dart';
import '../account/purchase.dart';
import '../core/theme.dart';
import 'account_login_screen.dart';

/// 평생 이용권 시트 — 스토어 가격 + 인앱 결제 + 구매 복원. 한자 앱 paywall_screen 을 베트남어앱 톤으로 옮김(2026-11-02).
/// 사거나 복원되면 닫힌다. 로그인은 선택(다른 기기에서 열기용).
class PaywallScreen extends StatelessWidget {
  const PaywallScreen({super.key});

  static Future<void> show(BuildContext context) {
    Purchase.status.value = null;
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppTheme.paper,
      builder: (_) => const PaywallScreen(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String?>(
      valueListenable: Purchase.status,
      builder: (c, st, _) {
        if (st == 'done' || st == 'restored') {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (Navigator.canPop(c)) Navigator.pop(c);
          });
        }
        final busy = st == 'pending';
        return ValueListenableBuilder<Map<String, dynamic>>(
          valueListenable: Purchase.products,
          builder: (c, _, _) {
            final price = Purchase.price(Entitlement.lang);
            return SafeArea(
              top: false,
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                    24, 4, 24, 20 + MediaQuery.of(context).viewInsets.bottom),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text('베트남어 유니버스',
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.langVi)),
                      const Text('평생 이용권',
                          style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w900,
                              color: AppTheme.ink)),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                        decoration: BoxDecoration(
                            color: AppTheme.ink,
                            borderRadius: BorderRadius.circular(AppTheme.rXl)),
                        child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(price ?? '—',
                                  style: const TextStyle(
                                      fontSize: 34,
                                      fontWeight: FontWeight.w900,
                                      color: Colors.white,
                                      height: 1)),
                              const SizedBox(width: 10),
                              const Expanded(
                                  child: Text('한 번 결제 · 구독 아님 · 평생',
                                      style: TextStyle(
                                          fontSize: 12.5,
                                          color: Colors.white70,
                                          fontWeight: FontWeight.w700))),
                            ]),
                      ),
                      const SizedBox(height: 16),
                      _row('베트남어 유니버스의 모든 과정'),
                      _row('앞으로 추가되는 과정도 추가 결제 없이'),
                      _row('남부·북부 회화와 음성 모두'),
                      const SizedBox(height: 14),
                      if (st == 'error')
                        const Padding(
                            padding: EdgeInsets.only(bottom: 10),
                            child: Text('결제를 마치지 못했습니다. 다시 시도해 주세요.',
                                style: TextStyle(
                                    color: Colors.redAccent,
                                    fontWeight: FontWeight.w700))),
                      if (st == 'nothing')
                        const Padding(
                            padding: EdgeInsets.only(bottom: 10),
                            child: Text('복원할 구매가 없습니다.',
                                style: TextStyle(
                                    color: AppTheme.muted,
                                    fontWeight: FontWeight.w700))),
                      FilledButton(
                        style: FilledButton.styleFrom(
                            backgroundColor: AppTheme.accent,
                            minimumSize: const Size.fromHeight(54),
                            textStyle: const TextStyle(
                                fontSize: 17, fontWeight: FontWeight.w900)),
                        onPressed: busy || price == null
                            ? null
                            : () => Purchase.buy(Entitlement.lang),
                        child: busy
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2.5, color: Colors.white))
                            : Text(price == null
                                ? '스토어에 연결하는 중…'
                                : '평생 이용권 구매 · $price'),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton(
                          onPressed: busy ? null : () => Purchase.restore(),
                          child: const Text('이전 구매 복원')),
                      const SizedBox(height: 12),
                      ValueListenableBuilder(
                        valueListenable: Account.user,
                        builder: (c, u, _) => u == null
                            ? TextButton(
                                onPressed: () => AccountLoginScreen.open(context),
                                child: const Text(
                                    '로그인하면 다른 기기에서도 이용권이 열립니다 (선택)',
                                    style: TextStyle(fontSize: 12.5)),
                              )
                            : const Text(
                                '로그인됨 — 구매는 Talkverse 계정에 기록되어 다른 기기에서도 열립니다.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    fontSize: 12.5, color: AppTheme.muted)),
                      ),
                      const Text(
                        '결제는 App Store / Google Play 에서 처리됩니다. 표시 가격은 스토어 가격을 따르며 세금이 포함될 수 있습니다.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 11, color: AppTheme.muted, height: 1.4),
                      ),
                    ]),
              ),
            );
          },
        );
      },
    );
  }

  Widget _row(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.check_circle, size: 18, color: AppTheme.langVi),
          const SizedBox(width: 8),
          Expanded(
              child: Text(text,
                  style: const TextStyle(
                      fontSize: 14,
                      height: 1.35,
                      color: AppTheme.ink,
                      fontWeight: FontWeight.w600))),
        ]),
      );
}
