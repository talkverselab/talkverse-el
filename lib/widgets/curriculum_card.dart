import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../screens/curriculum_screen.dart';
import '../services/curriculum_store.dart';

/// 홈 「토크버스 커리큘럼」 카드 — 오늘: 복습 N · 새 편 N + 진행 막대, 다 하면 「오늘 분량 끝」·연속 일수.
class CurriculumCard extends StatefulWidget {
  const CurriculumCard({super.key});

  @override
  State<CurriculumCard> createState() => _CurriculumCardState();
}

class _CurriculumCardState extends State<CurriculumCard> {
  final st = CurriculumStore.instance;

  @override
  void initState() {
    super.initState();
    st.changed.addListener(_rebuild);
    st.ensureLoaded().then((_) => _rebuild());
  }

  @override
  void dispose() {
    st.changed.removeListener(_rebuild);
    super.dispose();
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final started = st.level != null;
    final due = st.dueToday.length;
    final newLeft = st.newLeftToday();
    final doneN = st.reviewDoneToday + st.newDoneToday;
    final total = doneN + due + newLeft;
    final finished = started && due == 0 && newLeft == 0;
    final sub = !started
        ? '레벨에서 다이얼로그를 골라 연습·복습 · 80% 넘으면 다음 코스'
        : finished
            ? '오늘 분량 끝${st.streak > 0 ? ' · 🔥 ${st.streak}일 연속' : ''}'
            : '오늘: 복습 $due · 새 편 $newLeft${st.streak > 0 ? ' · 🔥 ${st.streak}일' : ''}';
    return GestureDetector(
      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const CurriculumScreen())),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppTheme.card,
          borderRadius: BorderRadius.circular(AppTheme.rLg),
          border: Border.all(color: AppTheme.ink.withValues(alpha: 0.05)),
          boxShadow: AppTheme.shadow,
        ),
        child: Row(children: [
          Container(
            width: 42,
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: AppTheme.green, borderRadius: BorderRadius.circular(12)),
            child: const Text('🗺️', style: TextStyle(fontSize: 22)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('토크버스 커리큘럼', style: TextStyle(color: AppTheme.ink, fontSize: 15.5, fontWeight: FontWeight.w700, letterSpacing: -0.3)),
              const SizedBox(height: 2),
              Text(sub, style: const TextStyle(color: AppTheme.muted, fontSize: 11.5, fontWeight: FontWeight.w500, height: 1.35)),
              if (started) ...[
                const SizedBox(height: 7),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(value: total == 0 ? 1 : doneN / total, minHeight: 5, backgroundColor: AppTheme.line, color: AppTheme.langVi),
                ),
              ],
            ]),
          ),
        ]),
      ),
    );
  }
}
