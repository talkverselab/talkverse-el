import 'dart:convert';

import 'package:flutter/material.dart';

import '../core/app_prefs.dart';
import '../core/speech_service.dart';
import '../core/theme.dart';
import '../services/script_sync.dart';
import 'word_flashcard_screen.dart';

/// 부록 — 정규과정 밖의 자료 모음(사용자 2026-12-03 「부록 메뉴 하나 만들어서 거기 넣어줘」).
/// 첫 자료: 수능 베트남어 기본 어휘(교육부 고시 교육과정 [별책 16] 기본 어휘표의 표제어. 뜻·독음은 이 앱에서 붙였다).
class AppendixScreen extends StatelessWidget {
  const AppendixScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppTheme.washed,
        appBar: AppBar(title: const Text('부록')),
        body: ListView(padding: const EdgeInsets.fromLTRB(16, 12, 16, 24), children: [
          _tile(context, '📝', '수능 베트남어 기본 어휘', '교육과정 기본 어휘표 · 2028학년도부터 856낱말 · 2027학년도까지 828낱말',
              const ValueKey('appendix-csat'), (_) => const CsatWordsScreen()),
        ]),
      );

  Widget _tile(BuildContext context, String emoji, String title, String sub, Key key, WidgetBuilder to) => Material(
        color: AppTheme.paper,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: AppTheme.line)),
        child: ListTile(
          key: key,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          leading: Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: AppTheme.purple, borderRadius: BorderRadius.circular(12)),
            child: Text(emoji, style: const TextStyle(fontSize: 22)),
          ),
          title: Text(title, style: const TextStyle(color: AppTheme.ink, fontSize: 15.5, fontWeight: FontWeight.w800)),
          subtitle: Text(sub, style: const TextStyle(color: AppTheme.muted, fontSize: 12.5)),
          trailing: const Icon(Icons.chevron_right, color: AppTheme.muted),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => to(context))),
        ),
      );
}

class CsatWord {
  final String word, ko, reading;
  final bool y15, y22;
  const CsatWord(this.word, this.ko, this.reading, this.y15, this.y22);

  static List<CsatWord> parse(String raw) => [
        for (final w in ((jsonDecode(raw) as Map<String, dynamic>)['words'] as List).cast<Map<String, dynamic>>())
          CsatWord(w['word'] as String, w['ko'] as String, w['reading'] as String? ?? '', w['y15'] == true, w['y22'] == true),
      ];
  static Future<List<CsatWord>> load() async => parse(await ScriptSync.instance.load('wordsets/csat_vi.json'));
}

/// 수능 기본 어휘 — 판(2028학년도부터 / 2027학년도까지)을 고르고 20낱말 묶음으로 본다. 묶음마다 플래시카드.
class CsatWordsScreen extends StatefulWidget {
  const CsatWordsScreen({super.key});
  @override
  State<CsatWordsScreen> createState() => _CsatWordsScreenState();
}

class _CsatWordsScreenState extends State<CsatWordsScreen> {
  static const unit = 20;
  List<CsatWord>? _all;
  bool _new = true; // 2022 개정(2028학년도 수능부터)

  @override
  void initState() {
    super.initState();
    CsatWord.load().then((w) {
      if (mounted) setState(() => _all = w);
    });
  }

  @override
  Widget build(BuildContext context) {
    final all = _all;
    final shown = [for (final w in all ?? const <CsatWord>[]) if (_new ? w.y22 : w.y15) w];
    return Scaffold(
      backgroundColor: AppTheme.washed,
      appBar: AppBar(title: const Text('수능 베트남어 기본 어휘')),
      body: all == null
          ? const Center(child: CircularProgressIndicator(color: AppTheme.accent))
          : ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
              Row(children: [
                _mode('2028학년도 수능부터', true),
                const SizedBox(width: 8),
                _mode('2027학년도 수능까지', false),
              ]),
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 10, 4, 12),
                child: Text(
                  '${_new ? '2022 개정' : '2015 개정'} 교육과정 기본 어휘표의 낱말 ${shown.length}개입니다. 수능은 이 낱말을 중심으로 출제합니다. '
                  '수·요일·나라 이름과, 표의 낱말끼리 합친 말(xe + đạp = xe đạp)은 표에 없어도 기본 어휘로 봅니다.',
                  style: const TextStyle(fontSize: 12.5, color: AppTheme.muted, height: 1.5),
                ),
              ),
              for (var i = 0; i * unit < shown.length; i++) _unitRow(i + 1, shown.sublist(i * unit, ((i + 1) * unit).clamp(0, shown.length))),
            ]),
    );
  }

  Widget _mode(String label, bool isNew) {
    final on = _new == isNew;
    return Expanded(
      child: GestureDetector(
        key: ValueKey('csat-mode-${isNew ? 22 : 15}'),
        onTap: () => setState(() => _new = isNew),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: on ? AppTheme.purple : AppTheme.paper,
            border: Border.all(color: on ? AppTheme.accent : AppTheme.line),
            borderRadius: BorderRadius.circular(AppTheme.rMd),
          ),
          child: Text(label, style: TextStyle(color: on ? AppTheme.accentInk : AppTheme.ink, fontSize: 12.5, fontWeight: FontWeight.w700)),
        ),
      ),
    );
  }

  Widget _unitRow(int n, List<CsatWord> words) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Material(
          color: AppTheme.paper,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: AppTheme.line)),
          child: ListTile(
            key: ValueKey('csat-unit-$n'),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            leading: Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: AppTheme.card, borderRadius: BorderRadius.circular(12)),
              child: Text('$n', style: const TextStyle(color: AppTheme.ink, fontSize: 15, fontWeight: FontWeight.w800)),
            ),
            title: Text('${words.first.word} ~ ${words.last.word}',
                maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppTheme.ink, fontSize: 14.5, fontWeight: FontWeight.w800)),
            subtitle: Text('${words.length}낱말', style: const TextStyle(color: AppTheme.muted, fontSize: 12.5)),
            trailing: const Icon(Icons.chevron_right, color: AppTheme.muted),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => _CsatUnitScreen(n: n, words: words))),
          ),
        ),
      );
}

class _CsatUnitScreen extends StatelessWidget {
  final int n;
  final List<CsatWord> words;
  const _CsatUnitScreen({required this.n, required this.words});

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppTheme.washed,
        appBar: AppBar(title: Text('수능 어휘 $n묶음')),
        body: ValueListenableBuilder<bool>(
          valueListenable: AppPrefs.showRead,
          builder: (context, showRead, _) => ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            itemCount: words.length,
            separatorBuilder: (_, _) => const SizedBox(height: 6),
            itemBuilder: (context, i) {
              final w = words[i];
              return Material(
                color: AppTheme.paper,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: AppTheme.line)),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => SpeechService.instance.speak(w.word.split('/').first.replaceAll(RegExp(r'\(.*?\)'), '').trim()),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 9, 12, 9),
                    child: Row(children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(w.word, style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800, color: AppTheme.ink)),
                          if (showRead && w.reading.isNotEmpty)
                            Text(w.reading, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppTheme.accentInk)),
                        ]),
                      ),
                      const SizedBox(width: 10),
                      Flexible(child: Text(w.ko, textAlign: TextAlign.right, style: const TextStyle(fontSize: 13.5, color: AppTheme.ink2))),
                    ]),
                  ),
                ),
              );
            },
          ),
        ),
        bottomNavigationBar: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
            child: SizedBox(
              height: 50,
              child: FilledButton.icon(
                key: const ValueKey('csat-flash'),
                icon: const Icon(Icons.style, size: 18),
                label: Text('플래시카드 ${words.length}낱말'),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => WordFlashcardScreen(
                        title: '수능 어휘 $n묶음', cards: [for (final w in words) WordCard(w.word.split('/').first.trim(), w.reading.split(' / ').first, w.ko)]),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}
