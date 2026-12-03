import 'package:flutter/material.dart' hide Text;
import '../core/tr_text.dart';

import '../core/app_prefs.dart';
import '../core/theme.dart';

bool _askedThisRun = false;

/// 회화에 `{name}` 자리가 있는데 학습자 이름이 비어 있으면 이름·성별을 묻는다(2026-11-04, 일본어앱 전달 사용자 지시 —
/// 「〇〇 로 나오는 건 싫다」). 앱을 켠 뒤 한 번만 묻고, 「나중에」면 기본 이름(Min)으로 읽는다.
Future<void> ensureLearnerName(BuildContext context, {required bool needed}) async {
  if (!needed || _askedThisRun || AppPrefs.learnerName.value.isNotEmpty) return;
  _askedThisRun = true;
  await showLearnerSetupDialog(context);
}

/// 이름·성별 창 — 「나」 탭의 「회화 속 나」 줄에서도 연다.
Future<void> showLearnerSetupDialog(BuildContext context) async {
  final c = TextEditingController(text: AppPrefs.learnerName.value);
  var gender = AppPrefs.learnerGender.value;
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setS) => AlertDialog(
        backgroundColor: AppTheme.paper,
        title: const Text('회화 속 「나」 이름', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: AppTheme.ink)),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('대사에서 내 이름이 나오는 자리에 들어갑니다. 「나」 탭에서 언제든 바꿀 수 있어요.', style: TextStyle(fontSize: 12.5, color: AppTheme.ink2, height: 1.4)),
          const SizedBox(height: 12),
          TextField(controller: c, maxLength: 20, autofocus: true, decoration: InputDecoration(hintText: UiLang.tr('이름 (예: Alex, Stella)'), counterText: '')),
          const SizedBox(height: 10),
          SegmentedButton<String>(
            segments: const [ButtonSegment(value: 'male', label: Text('남')), ButtonSegment(value: 'female', label: Text('여'))],
            selected: {gender},
            onSelectionChanged: (s) => setS(() => gender = s.first),
            style: SegmentedButton.styleFrom(selectedBackgroundColor: AppTheme.langVi.withValues(alpha: 0.15), selectedForegroundColor: AppTheme.langVi),
          ),
          const SizedBox(height: 4),
          const Text('성별 = 회화 그림 속 「나」', style: TextStyle(fontSize: 11, color: AppTheme.muted)),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('나중에')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.langVi),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('저장'),
          ),
        ],
      ),
    ),
  );
  if (ok == true) {
    final name = c.text.trim();
    await AppPrefs.setLearner(name: name.isEmpty ? null : name, gender: gender);
  }
}

/// 「나」 탭 줄 — 지금 이름·성별을 보여 주고 누르면 창을 연다.
class LearnerTile extends StatelessWidget {
  const LearnerTile({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: AppPrefs.learnerName,
      builder: (context, name, _) => ValueListenableBuilder<String>(
        valueListenable: AppPrefs.learnerGender,
        builder: (context, g, _) => Material(
          color: Colors.transparent,
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 4),
            leading: const Icon(Icons.badge_outlined, color: AppTheme.ink),
            title: const Text('회화 속 「나」', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppTheme.ink)),
            subtitle: Text('${name.isEmpty ? '이름 없음(Min)' : name} · ${g == 'female' ? '여' : '남'}', style: const TextStyle(fontSize: 12, color: AppTheme.muted)),
            trailing: const Icon(Icons.chevron_right, color: AppTheme.muted),
            onTap: () => showLearnerSetupDialog(context),
          ),
        ),
      ),
    );
  }
}
