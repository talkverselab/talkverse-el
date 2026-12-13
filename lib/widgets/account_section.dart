import 'usage_rate_tile.dart';
import 'package:flutter/material.dart' hide Text;
import '../core/tr_text.dart';

import '../account/account.dart';
import '../account/entitlement.dart';
import '../account/purchase.dart';
import '../core/theme.dart';
import '../screens/account_login_screen.dart';

/// 「나」 탭 맨 위 계정 칸 — 로그인 전: 로그인 타일 / 후: 이름·이메일·로그아웃·계정 삭제(스토어 심사 요구).
/// 아래에 평생 이용권·구매 복원 타일. 한자 앱 me_screen 의 계정 칸과 같은 구성(2026-11-02).
class AccountSection extends StatelessWidget {
  const AccountSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      ValueListenableBuilder<Map<String, dynamic>?>(
        valueListenable: Account.user,
        builder: (context, u, _) => _card(u == null
            ? ListTile(
                leading: const Icon(Icons.account_circle_outlined,
                    color: AppTheme.accent),
                title: const Text('로그인'),
                subtitle: const Text('Talkverse 계정 하나로 모든 앱에서 (선택)',
                    style: TextStyle(fontSize: 12)),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => AccountLoginScreen.open(context),
              )
            : Column(children: [
                ListTile(
                  leading: const Icon(Icons.account_circle,
                      color: AppTheme.accent),
                  title: Text((u['display_name'] as String?) ?? '이름 없음'),
                  subtitle: u['email'] == null
                      ? null
                      : Text(u['email'] as String,
                          style: const TextStyle(fontSize: 12)),
                ),
                const UsageRateTile(),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.logout, color: AppTheme.muted),
                  title: const Text('로그아웃'),
                  onTap: () => Account.signOut(),
                ),
                ListTile(
                  leading: const Icon(Icons.person_remove_outlined,
                      color: AppTheme.muted),
                  title: const Text('계정 삭제'),
                  onTap: () => _confirmDelete(context),
                ),
              ])),
      ),
      const SizedBox(height: 8),
      ListenableBuilder(
        listenable: Listenable.merge([Purchase.owned, Account.entitlements]),
        builder: (context, _) => _card(ListTile(
          leading: Icon(
              Entitlement.premium ? Icons.verified : Icons.workspace_premium,
              color: AppTheme.langVi),
          title: Text(Entitlement.premium ? '이용권 사용 중' : '이용권'),
          trailing: Entitlement.premium ? null : const Icon(Icons.chevron_right),
          onTap: Entitlement.premium
              ? null
              : () => Entitlement.showPaywall(context),
        )),
      ),
      // 「구매 복원」 줄은 뺐다 — 이용권 화면 안에 「이전 구매 복원」이 있다(사용자 2026-12-03)
    ]);
  }

  Widget _card(Widget child) => Material(
        color: AppTheme.paper,
        borderRadius: BorderRadius.circular(AppTheme.rLg),
        clipBehavior: Clip.antiAlias,
        child: child,
      );

  Future<void> _confirmDelete(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('계정을 삭제할까요?'),
        content: const Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Talkverse 계정과 이름·이메일·로그인 정보가 지워지고 모든 기기에서 로그아웃됩니다. 이 기기의 학습 기록은 그대로 남습니다. 되돌릴 수 없습니다.'),
          SizedBox(height: 10),
          // 외부 리뷰 12-13 — 계정을 지워도 스토어 구독은 남는다
          Text('구독은 계정을 지워도 해지되지 않아요. App Store·Google Play 에서 따로 해지해 주세요.', style: TextStyle(fontWeight: FontWeight.w700)),
        ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('취소')),
          TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('삭제',
                  style: TextStyle(color: Colors.redAccent))),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await Account.deleteAccount();
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('삭제하지 못했습니다. 네트워크를 확인하고 다시 시도해 주세요.')));
      }
    }
  }
}
