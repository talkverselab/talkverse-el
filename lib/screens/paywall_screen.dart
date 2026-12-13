import 'package:flutter/material.dart' hide Text;
import '../core/tr_text.dart';

import '../services/curriculum_config.dart';
import '../services/usage.dart';
import '../account/account.dart';
import '../account/purchase.dart';
import 'custom_script_screen.dart' show kCustomScriptLive;
import '../core/platform.dart';
import '../core/theme.dart';
import '../widgets/legal_links.dart';
import 'account_login_screen.dart';

/// 이용권 시트 — 상품 고르기 + 인앱 결제(가격표 ~/talkverse/PRICING.md, 2026-11-09 확정. 일본어앱 판을 베트남어앱 톤으로).
/// 스토어 규정: 가격·기간·자동 갱신·해지 방법을 구매 버튼 가까이, 평생은 「서비스 운영 기간 동안」, 구매 복원, 미리 선택된 상품 없음,
/// 약관·개인정보처리방침 링크. 앱 안에서 사이트 가격을 안내·유도하지 않는다.
class PaywallScreen extends StatefulWidget {
  const PaywallScreen({super.key});

  static Future<void> show(BuildContext context) {
    Purchase.status.value = null;
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppTheme.paper,
      constraints: const BoxConstraints(maxWidth: 640),
      builder: (_) => const PaywallScreen(),
    );
  }

  @override
  State<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends State<PaywallScreen> {
  String? _sel; // 미리 고르지 않는다
  bool _retrying = false;

  @override
  void initState() {
    super.initState();
    // 창을 열 때 상품을 아직 못 받았으면 그때 받기 시작(NOTICES 12-10 04:30) — 받는 동안 「불러오는 중…」, 10초 안에 실패 안내로
    if (Purchase.products.value.isEmpty) {
      _retrying = true;
      Purchase.reloadProducts().whenComplete(() {
        if (mounted) setState(() => _retrying = false);
      });
    }
  }

  static String title(Plan p) => p.exam ? '프로+OPI ${_span(p)} · OPI·OPIc 포함' : _span(p);

  static String _span(Plan p) => switch ((p.bundle, p.months)) {
        (false, 1) => '1개월',
        (false, 3) => '3개월',
        (false, 12) => '1년',
        (false, _) => '평생 이용권(서비스 운영 기간 동안)',
        (true, 12) => '종합 패키지 1년 — 모든 언어',
        (true, _) => '종합 패키지 평생 — 모든 언어(서비스 운영 기간 동안)',
      };

  static String terms(Plan p) => p.lifetime ? '한 번 결제 · 자동 갱신 없음' : '${p.months == 12 ? '1년' : '${p.months}개월'}마다 자동 갱신 · 언제든 해지';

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
        return ValueListenableBuilder(
          valueListenable: Purchase.products,
          builder: (c, _, _) {
            final sel = _sel == null ? null : Purchase.plan(_sel!);
            final selPrice = sel == null ? null : Purchase.price(sel.id);
            return SafeArea(
              top: false,
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(20, 0, 20, 16 + bottomInset(context)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Row(children: [
                    const Expanded(child: Text('Talkverse', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppTheme.langVi))),
                    // 닫기 단추는 언제나 보이게(스토어 심사, 외부 리뷰 12-13)
                    IconButton(tooltip: '닫기', icon: const Icon(Icons.close, color: AppTheme.ink), onPressed: () => Navigator.maybePop(context)),
                  ]),
                  const Text('이용권 선택', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: AppTheme.ink)),
                  const SizedBox(height: 10),
                  // 혜택 = 유료 범위(PAYWALL_SPEC §2, 11-23)
                  _row('L1·L2 회화 전체(무료는 L1 절반·L2 다섯 편)'),
                  _row('언어감각 익히기 S${CurriculumConfig.instance.freeSenseLevels + 1}부터'),
                  if (kCustomScriptLive) _row('나만의 맞춤 회화 만들기'),
                  _row('로그인하면 다른 기기에서도'),
                  const SizedBox(height: 8),
                  // 가격은 스토어에서 받은 상품만(코드에 원화를 두지 않음). 하나도 못 받으면 다시 시도·닫기 — 끝없이 돌지 않는다
                  if (Purchase.products.value.isEmpty) ...[
                    const Padding(padding: EdgeInsets.symmetric(vertical: 10), child: Text('상품 정보를 불러오지 못했어요. 잠시 뒤 다시 시도해 주세요.', textAlign: TextAlign.center, style: TextStyle(color: AppTheme.muted, fontWeight: FontWeight.w700))),
                    Row(children: [
                      Expanded(child: OutlinedButton(onPressed: () => Navigator.maybePop(context), child: const Text('닫기'))),
                      const SizedBox(width: 10),
                      Expanded(
                        child: FilledButton(
                          onPressed: _retrying
                              ? null
                              : () async {
                                  setState(() => _retrying = true);
                                  await Purchase.reloadProducts();
                                  if (mounted) setState(() => _retrying = false);
                                },
                          child: Text(_retrying ? '불러오는 중…' : '다시 시도'),
                        ),
                      ),
                    ]),
                  ] else ...[
                    const Text('그리스어', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppTheme.muted)),
                    const SizedBox(height: 6),
                    for (final p in Purchase.plans.where((x) => !x.bundle && Purchase.price(x.id) != null)) _planTile(p, busy),
                    const SizedBox(height: 8),
                    const Text('종합 패키지 — Talkverse 모든 언어 앱', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppTheme.muted)),
                    const SizedBox(height: 6),
                    for (final p in Purchase.plans.where((x) => x.bundle && Purchase.price(x.id) != null)) _planTile(p, busy),
                  ],
                  const SizedBox(height: 10),
                  if (st == 'error')
                    const Padding(padding: EdgeInsets.only(bottom: 8), child: Text('결제를 마치지 못했습니다. 다시 시도해 주세요.', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w700))),
                  if (st == 'nothing')
                    const Padding(padding: EdgeInsets.only(bottom: 8), child: Text('복원할 구매가 없습니다.', style: TextStyle(color: AppTheme.muted, fontWeight: FontWeight.w700))),
                  if (sel != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        sel.lifetime
                            ? '${title(sel)} · ${selPrice ?? ''} · 한 번 결제, 자동 갱신 없음'
                            : '${title(sel)} · ${selPrice ?? ''} · 기간이 끝나면 같은 가격으로 자동 갱신됩니다. 갱신 24시간 전까지 해지하면 다음 결제가 되지 않습니다.',
                        style: const TextStyle(fontSize: 12, color: AppTheme.ink, height: 1.45, fontWeight: FontWeight.w600),
                      ),
                    ),
                  // 상품을 못 받았으면 구매 단추·해지 안내를 숨긴다(위 「다시 시도」·「닫기」만)
                  if (Purchase.products.value.isNotEmpty) ...[
                  FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: AppTheme.accent, minimumSize: const Size.fromHeight(54), textStyle: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w900)),
                    onPressed: busy || sel == null || selPrice == null ? null : () => Purchase.buy(sel.id),
                    child: busy
                        ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                        : Text(sel == null ? '이용권을 골라 주세요' : selPrice == null ? '스토어에 연결하는 중…' : '구매 · $selPrice'),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isIOS
                        ? '구독 해지: 설정 → 내 이름(Apple ID) → 구독 → Talkverse → 구독 취소'
                        : '구독 해지: Google Play → 프로필 → 결제 및 정기 결제 → 정기 결제 → Talkverse → 해지',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 11.5, color: AppTheme.muted, height: 1.4),
                  ),
                  ],
                  const SizedBox(height: 6),
                  OutlinedButton(onPressed: busy ? null : () => Purchase.restore(), child: const Text('이전 구매 복원')),
                  const SizedBox(height: 6),
                  ValueListenableBuilder(
                    valueListenable: Account.user,
                    builder: (c, u, _) => u == null
                        ? TextButton(onPressed: () => AccountLoginScreen.open(context), child: const Text('로그인하면 다른 기기에서도 이용권이 열립니다 (선택)', style: TextStyle(fontSize: 12.5)))
                        : const Text('로그인됨 — 구매는 Talkverse 계정에 기록되어 다른 기기에서도 열립니다.', textAlign: TextAlign.center, style: TextStyle(fontSize: 12.5, color: AppTheme.muted)),
                  ),
                  Text(
                    '결제는 ${isIOS ? 'App Store' : 'Google Play'} 에서 처리됩니다. 표시 가격은 스토어 가격을 따르며 세금이 포함될 수 있습니다. 숨은 요금은 없습니다. ${Usage.storeRefundLine}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 11, color: AppTheme.muted, height: 1.4),
                  ),
                  const LegalLinks(),
                ]),
              ),
            );
          },
        );
      },
    );
  }

  Widget _planTile(Plan p, bool busy) {
    final on = _sel == p.id;
    final price = Purchase.price(p.id) ?? '';
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Semantics(
        selected: on,
        button: true,
        label: '${title(p)} $price ${terms(p)}',
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: busy ? null : () => setState(() => _sel = p.id),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              color: on ? AppTheme.accent.withValues(alpha: 0.07) : AppTheme.paper,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: on ? AppTheme.accent : AppTheme.line, width: on ? 2 : 1),
            ),
            child: Row(children: [
              Icon(on ? Icons.radio_button_checked : Icons.radio_button_off, size: 20, color: on ? AppTheme.accent : AppTheme.muted),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title(p), style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: AppTheme.ink)),
                  Text(terms(p), style: const TextStyle(fontSize: 11.5, color: AppTheme.muted)),
                ]),
              ),
              Text(price, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppTheme.ink)),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _row(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.check_circle, size: 18, color: AppTheme.langVi),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13.5, height: 1.35, color: AppTheme.ink, fontWeight: FontWeight.w600))),
        ]),
      );
}
