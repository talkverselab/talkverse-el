import 'package:flutter/material.dart';

import '../core/app_prefs.dart';
import '../core/theme.dart';
import '../data/models/alphabet.dart';
import '../data/repositories/alphabet_repository.dart';
import '../widgets/sound_sheet.dart';

/// 알파벳·발음 — 일본어앱 「50음도와 발음」과 같은 틀(2026-11-08 공통 §5-3).
/// 묶음 칩(모음·자음·겹자음·끝소리·성조) + 남부/북부 + 한글 근사/IPA 토글, 칸 탭 = 발음 시트(1초 뒤 자동 재생).
class AlphabetScreen extends StatefulWidget {
  const AlphabetScreen({super.key});
  @override
  State<AlphabetScreen> createState() => _AlphabetScreenState();
}

class _AlphabetScreenState extends State<AlphabetScreen> {
  final _future = AlphabetRepository.instance.sounds();
  String _group = 'vowel';
  bool _south = AppPrefs.isSouth;
  bool _ipa = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.washed,
      appBar: AppBar(title: const Text('알파벳·발음', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: -0.4))),
      body: FutureBuilder<(List<(String, String)>, List<SoundUnit>)>(
        future: _future,
        builder: (context, snap) {
          if (!snap.hasData) {
            return Center(child: snap.hasError ? Text('데이터를 불러오지 못했어요\n${snap.error}') : const CircularProgressIndicator());
          }
          final (groups, units) = snap.data!;
          final list = units.where((u) => u.group == _group).toList();
          final cols = _group == 'tone' ? 3 : 4;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
            children: [
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final (id, label) in groups)
                  ChoiceChip(label: Text(label), selected: _group == id, showCheckmark: false, onSelected: (_) => setState(() => _group = id)),
              ]),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: SegmentedButton<bool>(
                    segments: const [ButtonSegment(value: true, label: Text('남부')), ButtonSegment(value: false, label: Text('북부'))],
                    selected: {_south},
                    showSelectedIcon: false,
                    onSelectionChanged: (s) => setState(() => _south = s.first),
                  ),
                ),
                const SizedBox(width: 10),
                FilterChip(label: const Text('IPA'), selected: _ipa, onSelected: (v) => setState(() => _ipa = v)),
              ]),
              const SizedBox(height: 14),
              GridView.count(
                crossAxisCount: cols,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: cols == 3 ? 1.0 : 0.86,
                children: [for (final u in list) _Cell(u: u, south: _south, ipa: _ipa)],
              ),
              const SizedBox(height: 14),
              Text(
                _group == 'final'
                    ? '※ 끝소리는 남부에서 합쳐지는 것이 많습니다(-n·-ng, -t·-c). 점 표시 = 남부·북부 발음이 다름.'
                    : _group == 'tone'
                        ? '※ 남부는 hỏi 와 ngã 를 같은 소리로 냅니다. 점 표시 = 남부·북부 발음이 다름.'
                        : '※ 칸을 누르면 1초 뒤 소리가 나요. 점 표시 = 남부·북부 발음이 다름.',
                style: const TextStyle(fontSize: 12.5, color: AppTheme.muted, height: 1.5),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  final SoundUnit u;
  final bool south, ipa;
  const _Cell({required this.u, required this.south, required this.ipa});

  @override
  Widget build(BuildContext context) {
    final vowel = u.group == 'vowel' || u.group == 'tone';
    final sub = ipa ? '[${u.ipa(south)}]' : (u.group == 'tone' ? u.koSim : u.koSim.replaceAll(RegExp(r'^남부 |·.*$'), ''));
    return Material(
      color: vowel ? AppTheme.blue : AppTheme.paper,
      borderRadius: BorderRadius.circular(AppTheme.rLg),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppTheme.rLg),
        onTap: () => showSoundSheet(context, u, south: south),
        child: Container(
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(AppTheme.rLg), border: Border.all(color: vowel ? Colors.transparent : AppTheme.line)),
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          child: Stack(children: [
            Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                FittedBox(child: Text(u.glyph, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppTheme.ink))),
                const SizedBox(height: 3),
                FittedBox(child: Text(sub, maxLines: 1, style: TextStyle(fontSize: 12, color: AppTheme.ink2, fontFamily: ipa ? AppTheme.mono : null))),
              ]),
            ),
            if (u.differs) const Positioned(right: 2, top: 2, child: CircleAvatar(radius: 3.5, backgroundColor: AppTheme.accent)),
          ]),
        ),
      ),
    );
  }
}
