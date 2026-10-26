import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../data/models/function_word.dart';
import '../data/repositories/function_word_repository.dart';
import '../widgets/dream_sky.dart';
import '../widgets/speak_button.dart';

/// 기능어 학습 화면 (문법 3). 부류별(부정·의문사·시제…)로 묶어 보여준다.
class FunctionWordScreen extends StatelessWidget {
  const FunctionWordScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SizedBox.expand(
        child: DreamSky(
          child: SafeArea(
            child: Column(
              children: [
                _bar(context),
                const Padding(
                  padding: EdgeInsets.fromLTRB(22, 2, 22, 10),
                  child: Text(
                    '문장을 짜는 \'기능어\' — 부류별로 묶었어요. (호칭 대명사는 호칭에서 따로)',
                    style: TextStyle(color: AppTheme.muted, fontSize: 13),
                  ),
                ),
                Expanded(
                  child: FutureBuilder<List<FunctionGroup>>(
                    future: FunctionWordRepository.instance.load(),
                    builder: (context, snap) {
                      if (!snap.hasData) {
                        return const Center(
                            child: CircularProgressIndicator());
                      }
                      final groups = snap.data!;
                      return ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                        itemCount: groups.length,
                        itemBuilder: (context, i) =>
                            _GroupCard(group: groups[i], index: i),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _bar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 16, 0),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.close_rounded, color: AppTheme.ink),
          ),
          const Spacer(),
          const Text('기능어',
              style: TextStyle(
                  color: AppTheme.ink,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4)),
          const Spacer(),
          const SizedBox(width: 48),
        ],
      ),
    );
  }
}

class _GroupCard extends StatelessWidget {
  final FunctionGroup group;
  final int index;
  const _GroupCard({required this.group, required this.index});

  // daydream 파스텔 아이콘 배경(부류별 순환).
  static const _accents = <Color>[
    AppTheme.sky,
    AppTheme.green,
    AppTheme.orange,
    AppTheme.purple,
    AppTheme.pink,
    AppTheme.blue,
  ];

  @override
  Widget build(BuildContext context) {
    final color = _accents[index % _accents.length];
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
      decoration: BoxDecoration(
        color: AppTheme.paper,
        borderRadius: BorderRadius.circular(AppTheme.rLg),
        border: Border.all(color: AppTheme.line),
        boxShadow: AppTheme.shadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 부류 헤더
          Row(
            children: [
              Text(group.emoji, style: const TextStyle(fontSize: 20)),
              const SizedBox(width: 8),
              Text(group.title,
                  style: const TextStyle(
                      color: AppTheme.ink,
                      fontSize: 17,
                      fontWeight: FontWeight.w900)),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text('${group.words.length}',
                    style: const TextStyle(
                        color: AppTheme.ink,
                        fontSize: 12,
                        fontWeight: FontWeight.w800)),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Divider(height: 14),
          // 단어들
          for (final word in group.words) _wordRow(word, color),
        ],
      ),
    );
  }

  Widget _wordRow(FunctionWord word, Color _) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SpeakButton(word.ex.isNotEmpty ? word.ex : word.w, size: 28),
              const SizedBox(width: 6),
              SizedBox(
                width: 90,
                child: Text(word.w,
                    style: const TextStyle(
                        color: AppTheme.ink,
                        fontSize: 16,
                        fontWeight: FontWeight.w800)),
              ),
              Expanded(
                child: Text(word.ko,
                    style: const TextStyle(
                        color: AppTheme.ink2, fontSize: 14)),
              ),
            ],
          ),
          if (word.ex.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 34, top: 1),
              child: Text(word.ex,
                  style: const TextStyle(
                      color: AppTheme.muted,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600)),
            ),
        ],
      ),
    );
  }
}
