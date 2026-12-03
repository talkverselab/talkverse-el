import 'package:flutter/material.dart' hide Text;
import '../core/tr_text.dart';

import '../core/platform.dart';
import '../core/theme.dart';
import '../services/achievements.dart';

/// 기록이 바뀌면 다시 읽어 그리는 틀.
class AchBuilder extends StatelessWidget {
  final Widget Function(BuildContext, AchSnapshot?) builder;
  const AchBuilder({super.key, required this.builder});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
        valueListenable: Achieve.tick,
        builder: (context, n, _) => FutureBuilder<AchSnapshot>(key: ValueKey(n), future: Achieve.cached(), builder: (context, s) => builder(context, s.data)),
      );
}

/// 동그란 달성률 — 줄 오른쪽에 붙인다. 다 하면 배지(🏅).
class AchRing extends StatelessWidget {
  final AchArea? area;
  final double size;
  const AchRing(this.area, {super.key, this.size = 38});
  @override
  Widget build(BuildContext context) {
    final a = area;
    if (a == null || a.total <= 0) return SizedBox(width: size, height: size);
    final color = a.complete ? const Color(0xFFF5B800) : AppTheme.accent;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(alignment: Alignment.center, children: [
        SizedBox(width: size, height: size, child: CircularProgressIndicator(value: a.rate, strokeWidth: 3.4, backgroundColor: AppTheme.line, color: color)),
        a.complete ? Text('🏅', style: TextStyle(fontSize: size * 0.42)) : Text('${a.pct}', style: TextStyle(fontSize: size * 0.3, fontWeight: FontWeight.w800, color: a.done == 0 ? AppTheme.muted : AppTheme.ink)),
      ]),
    );
  }
}

/// 배우기 맨 위의 요약 띠 — 전체 달성률 · 배지 수 · 연속 일수. 누르면 달성률 탭으로.
class AchSummaryCard extends StatelessWidget {
  final VoidCallback? onTap;
  const AchSummaryCard({super.key, this.onTap});
  @override
  Widget build(BuildContext context) => AchBuilder(
        builder: (context, s) => s == null
            ? const SizedBox(height: 64)
            : InkWell(
                key: const ValueKey('ach-summary'),
                borderRadius: BorderRadius.circular(14),
                onTap: onTap,
                child: Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(color: AppTheme.paper, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppTheme.line), boxShadow: AppTheme.shadow),
                  child: Row(children: [
                    SizedBox(
                      width: 46,
                      height: 46,
                      child: Stack(alignment: Alignment.center, children: [
                        SizedBox(width: 46, height: 46, child: CircularProgressIndicator(value: s.overall / 100, strokeWidth: 4.5, backgroundColor: AppTheme.line, color: AppTheme.accent)),
                        Text('${s.overall}%', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w900, color: AppTheme.ink)),
                      ]),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('배지 ${s.earned} / ${s.badges.length}${s.streak > 1 ? ' · 🔥 ${s.streak}일 연속' : ''}', style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: AppTheme.ink)),
                        const SizedBox(height: 4),
                        Text([for (final b in s.badges) if (b.earned) b.emoji].take(12).join(' ').isEmpty ? '첫 배지를 받아 보세요' : [for (final b in s.badges) if (b.earned) b.emoji].take(12).join(' '),
                            maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, color: AppTheme.muted)),
                      ]),
                    ),
                    const Icon(Icons.chevron_right, color: AppTheme.muted),
                  ]),
                ),
              ),
      );
}

/// 달성률 탭 — 전체 요약 · 갈래별 막대 · 배지 20개.
class AchievementPane extends StatelessWidget {
  const AchievementPane({super.key});

  @override
  Widget build(BuildContext context) => AchBuilder(builder: (context, s) {
        if (s == null) return const Center(child: CircularProgressIndicator());
        return ListView(key: const ValueKey('ach-pane'), padding: EdgeInsets.fromLTRB(16, 12, 16, 24 + bottomInset(context)), children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: AppTheme.card, borderRadius: BorderRadius.circular(AppTheme.rLg), border: Border.all(color: AppTheme.line)),
            child: Row(children: [
              SizedBox(
                width: 84,
                height: 84,
                child: Stack(alignment: Alignment.center, children: [
                  SizedBox(width: 84, height: 84, child: CircularProgressIndicator(value: s.overall / 100, strokeWidth: 8, backgroundColor: AppTheme.line, color: AppTheme.accent)),
                  Text('${s.overall}%', key: const ValueKey('ach-overall'), style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w900, color: AppTheme.ink)),
                ]),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('전체 달성률', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppTheme.muted)),
                  const SizedBox(height: 6),
                  _stat('🏅', '배지', '${s.earned} / ${s.badges.length}'),
                  _stat('🔥', '연속', '${s.streak}일'),
                  _stat('📅', '공부한 날', '${s.studyDays}일'),
                ]),
              ),
            ]),
          ),
          const SizedBox(height: 18),
          const Text('갈래별 달성률', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppTheme.muted)),
          const SizedBox(height: 8),
          for (final a in s.areas) _bar(a),
          const SizedBox(height: 18),
          Text('배지 ${s.earned} / ${s.badges.length}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppTheme.muted)),
          const SizedBox(height: 8),
          GridView.count(
            crossAxisCount: MediaQuery.sizeOf(context).width > 560 ? 5 : 4,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 0.82,
            children: [for (final b in s.badges) _badge(context, b)],
          ),
        ]);
      });

  Widget _stat(String e, String k, String v) => Padding(
        padding: const EdgeInsets.only(bottom: 3),
        child: Row(children: [
          Text(e, style: const TextStyle(fontSize: 14)),
          const SizedBox(width: 6),
          Text(k, style: const TextStyle(fontSize: 13, color: AppTheme.ink2)),
          const Spacer(),
          Text(v, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: AppTheme.ink)),
        ]),
      );

  Widget _bar(AchArea a) => Container(
        key: ValueKey('ach-area-${a.key}'),
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        decoration: BoxDecoration(color: AppTheme.paper, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppTheme.line)),
        child: Column(children: [
          Row(children: [
            Text(a.emoji, style: const TextStyle(fontSize: 16)),
            const SizedBox(width: 8),
            Expanded(child: Text(a.title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppTheme.ink))),
            Text('${a.done} / ${a.total}${UiLang.code == 'ko' ? a.unit : ' ${UiLang.tr(a.unit == '일' ? '일(날)' : a.unit)}'}', style: const TextStyle(fontSize: 12, color: AppTheme.muted)),
            const SizedBox(width: 8),
            SizedBox(width: 44, child: Text(a.complete ? '🏅' : '${a.pct}%', textAlign: TextAlign.right, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: a.done == 0 ? AppTheme.muted : AppTheme.accentInk))),
          ]),
          const SizedBox(height: 7),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(value: a.rate, minHeight: 7, backgroundColor: AppTheme.line, color: a.complete ? const Color(0xFFF5B800) : AppTheme.accent),
          ),
        ]),
      );

  Widget _badge(BuildContext context, AchBadge b) => InkWell(
        key: ValueKey('ach-badge-${b.id}'),
        borderRadius: BorderRadius.circular(12),
        onTap: () => ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(duration: const Duration(seconds: 2), content: Text('${b.emoji} ${b.title} — ${b.how}${b.earned ? ' (받음)' : ''}'))),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          decoration: BoxDecoration(
            color: b.earned ? const Color(0xFFFFF6D6) : AppTheme.card,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: b.earned ? const Color(0xFFF5B800) : AppTheme.line),
          ),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Opacity(opacity: b.earned ? 1 : 0.25, child: Text(b.emoji, style: const TextStyle(fontSize: 26))),
            const SizedBox(height: 4),
            Text(b.title, textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 10.5, height: 1.2, fontWeight: FontWeight.w700, color: b.earned ? AppTheme.ink : AppTheme.muted)),
          ]),
        ),
      );
}
