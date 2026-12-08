import 'package:flutter/material.dart' hide Text;
import '../core/tr_text.dart';

import '../core/app_prefs.dart';
import '../core/theme.dart';

/// 화면 위 「남부 | 북부」 전환 버튼 — 탭 한 번으로 언제든 방언을 바꾼다.
/// 그림·단어 DB 는 공용, 회화 DB·음성·독음은 방언별로 갈린다(2026-11-02 사용자 결정).
class DialectToggle extends StatelessWidget {
  const DialectToggle({super.key});
  static const _hidden = true;

  @override
  Widget build(BuildContext context) {
    // 그리스어는 방언을 가르지 않는다 — 남부/북부 버튼을 보이지 않는다(uk 심사 판정 12-08).
    if (_hidden) return const SizedBox.shrink();
    return ValueListenableBuilder<Dialect>(
      valueListenable: AppPrefs.dialectNotifier,
      builder: (context, d, _) => Container(
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: AppTheme.paper,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: AppTheme.line),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _seg('남부', d == Dialect.south, Dialect.south),
            _seg('북부', d == Dialect.north, Dialect.north),
          ],
        ),
      ),
    );
  }

  Widget _seg(String label, bool on, Dialect value) {
    return Semantics(
      button: true,
      selected: on,
      label: '$label 방언',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: on ? null : () => AppPrefs.setDialect(value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: on ? AppTheme.ink : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: on ? AppTheme.washed : AppTheme.ink2,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}
