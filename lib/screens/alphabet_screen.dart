import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../data/models/alphabet.dart';
import '../data/repositories/alphabet_repository.dart';

class AlphabetScreen extends StatefulWidget {
  const AlphabetScreen({super.key});

  @override
  State<AlphabetScreen> createState() => _AlphabetScreenState();
}

class _AlphabetScreenState extends State<AlphabetScreen> {
  late final Future<AlphabetData> _future;

  @override
  void initState() {
    super.initState();
    _future = AlphabetRepository.instance.load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.mintBottom,
      appBar: AppBar(
        title: const Text('알파벳 · Quốc ngữ',
            style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: FutureBuilder<AlphabetData>(
        future: _future,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError || !snap.hasData) {
            return Center(child: Text('데이터를 불러오지 못했어요\n${snap.error ?? ''}'));
          }
          final data = snap.data!;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            children: [
              const _SectionHeader('모음 (Nguyên âm)', '12자'),
              _LetterGrid(letters: data.vowels),
              const SizedBox(height: 20),
              _SectionHeader('자음 (Phụ âm)', '${data.consonants.length}자'),
              _LetterGrid(letters: data.consonants),
              const SizedBox(height: 24),
              const _SectionHeader('성조 (Thanh điệu)', '6개'),
              _ToneList(tones: data.tones),
              const SizedBox(height: 12),
              Text(
                '※ 발음은 남부(호치민) 기준 근사 표기입니다. 오디오는 추후 추가됩니다.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.black45,
                    ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String trailing;
  const _SectionHeader(this.title, this.trailing);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Container(width: 4, height: 18, color: AppTheme.brand),
          const SizedBox(width: 8),
          Text(title,
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800)),
          const Spacer(),
          Text(trailing,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: Colors.black45)),
        ],
      ),
    );
  }
}

class _LetterGrid extends StatelessWidget {
  final List<AlphabetLetter> letters;
  const _LetterGrid({required this.letters});

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 4,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 0.82,
      children: [for (final l in letters) _LetterCard(letter: l)],
    );
  }
}

class _LetterCard extends StatelessWidget {
  final AlphabetLetter letter;
  const _LetterCard({required this.letter});

  @override
  Widget build(BuildContext context) {
    final accent = letter.isVowel ? AppTheme.teal : AppTheme.brand;
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      elevation: 1,
      shadowColor: Colors.black12,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _showDetail(context, letter),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '${letter.upper} ${letter.lower}',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: accent,
              ),
            ),
            const SizedBox(height: 4),
            Text(letter.ko,
                style: const TextStyle(fontSize: 12, color: Colors.black54)),
          ],
        ),
      ),
    );
  }
}

void _showDetail(BuildContext context, AlphabetLetter l) {
  final accent = l.isVowel ? AppTheme.teal : AppTheme.brand;
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Text('${l.upper} ${l.lower}',
                style: TextStyle(
                    fontSize: 56,
                    fontWeight: FontWeight.w900,
                    color: accent)),
          ),
          Center(
            child: Text('글자 이름: ${l.name}',
                style: const TextStyle(color: Colors.black54)),
          ),
          const SizedBox(height: 20),
          _DetailRow('발음 (한국어 근사)', l.ko),
          _DetailRow('분류', l.isVowel ? '모음' : '자음'),
          _DetailRow('예시 단어', '${l.example}  ·  ${l.exampleKo}'),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: accent),
              onPressed: () {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  const SnackBar(
                    content: Text('발음 오디오 — 준비 중 (vbee.ai 합성 예정)'),
                    duration: Duration(milliseconds: 1000),
                  ),
                );
              },
              icon: const Icon(Icons.volume_up_rounded),
              label: const Text('발음 듣기'),
            ),
          ),
        ],
      ),
    ),
  );
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  const _DetailRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(label,
                style: const TextStyle(color: Colors.black45, fontSize: 13)),
          ),
          Expanded(
            child: Text(value,
                style: const TextStyle(
                    fontWeight: FontWeight.w600, fontSize: 15)),
          ),
        ],
      ),
    );
  }
}

class _ToneList extends StatelessWidget {
  final List<ToneMark> tones;
  const _ToneList({required this.tones});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final t in tones)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            elevation: 0,
            color: Colors.white,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14)),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: AppTheme.star.withValues(alpha: 0.25),
                child: Text(t.sample,
                    style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: Colors.black87)),
              ),
              title: Text('${t.name}  (${t.descShort})',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(t.desc),
              trailing: Text(t.ko,
                  style: const TextStyle(
                      color: Colors.black45, fontWeight: FontWeight.w600)),
            ),
          ),
      ],
    );
  }
}
