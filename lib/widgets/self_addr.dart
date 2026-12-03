import 'package:flutter/material.dart' hide Text;
import '../core/tr_text.dart';

import '../core/app_prefs.dart';
import '../core/theme.dart';

/// 자기 호칭 고르기(사용자 지시 2026-11-25) — 베트남어는 「나·너」가 관계로 정해지므로 먼저 내 호칭을 정하고,
/// 자주 쓰는 문장은 그 호칭 판 DB(assets/data/sentences/addr/vi_l0_<키>.json)로 본다. 4개만: em · anh · chị · tôi.
const kSelfAddrInfo = {
  'em': ('em', 'anh', '손위에게 말할 때', '나보다 나이 많은 사람과 — 가장 흔해요'),
  'anh': ('anh', 'em', '내가 손위 남자일 때', '나보다 어린 사람과(남자)'),
  'chi': ('chị', 'em', '내가 손위 여자일 때', '나보다 어린 사람과(여자)'),
  'toi': ('tôi', 'bạn', '또래·처음 보는 사이', '격식 있게, 나이를 모를 때'),
};

String selfAddrLabel([String? key]) {
  final i = kSelfAddrInfo[key ?? AppPrefs.addr]!;
  return '나 ${i.$1} · 상대 ${i.$2}';
}

bool _askedThisRun = false;

/// 아직 호칭을 안 정했으면 한 번 묻는다(앱을 켠 뒤 한 번만). 「나중에」면 em 판으로 본다.
Future<void> ensureSelfAddr(BuildContext context) async {
  if (_askedThisRun || AppPrefs.selfAddr.value.isNotEmpty) return;
  _askedThisRun = true;
  await showSelfAddrDialog(context);
}

Future<void> showSelfAddrDialog(BuildContext context) async {
  var pick = AppPrefs.addr;
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setS) => AlertDialog(
        backgroundColor: AppTheme.paper,
        title: const Text('내 호칭 정하기', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: AppTheme.ink)),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('베트남어는 「나」와 「너」를 나이·관계에 맞는 호칭으로 말해요. 내가 주로 쓸 호칭을 고르면 문장이 그 호칭으로 바뀝니다. 설정에서 언제든 바꿀 수 있어요.',
                style: TextStyle(fontSize: 12.5, color: AppTheme.ink2, height: 1.45)),
            const SizedBox(height: 10),
            for (final k in AppPrefs.selfAddrs)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: InkWell(
                  key: ValueKey('addr-$k'),
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => setS(() => pick = k),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(12, 9, 12, 9),
                    decoration: BoxDecoration(
                      color: pick == k ? AppTheme.green2 : AppTheme.card,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: pick == k ? AppTheme.langVi : AppTheme.line, width: pick == k ? 2 : 1),
                    ),
                    child: Row(children: [
                      SizedBox(width: 44, child: Text(kSelfAddrInfo[k]!.$1, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: AppTheme.ink))),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('${kSelfAddrInfo[k]!.$3} · 상대는 ${kSelfAddrInfo[k]!.$2}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppTheme.ink)),
                          Text(kSelfAddrInfo[k]!.$4, style: const TextStyle(fontSize: 11.5, color: AppTheme.muted)),
                        ]),
                      ),
                      if (pick == k) const Icon(Icons.check_circle_rounded, color: AppTheme.langVi, size: 20),
                    ]),
                  ),
                ),
              ),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('나중에')),
          FilledButton(style: FilledButton.styleFrom(backgroundColor: AppTheme.langVi), onPressed: () => Navigator.pop(ctx, true), child: const Text('이 호칭으로')),
        ],
      ),
    ),
  );
  if (ok == true) await AppPrefs.setSelfAddr(pick);
}
