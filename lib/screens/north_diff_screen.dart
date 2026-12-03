import 'dart:convert';

import 'package:flutter/material.dart' hide Text;
import '../core/tr_text.dart';

import '../core/app_prefs.dart';
import '../core/embed_env.dart';
import '../core/platform.dart';
import '../services/dialogue_audio.dart';
import '../core/theme.dart';

/// 북부 발음과의 차이(사용자 지시 2026-11-25) — 자주 쓰는 짧은 문장 200개 중 남부·북부 발음이 갈리는 문장만 모아
/// 남부 독음과 북부 독음을 나란히 보여 준다. 자료 = tools/build_ns_diff_vi.py → assets/data/sentences/vi_ns_diff.json.
/// 앱의 한글 독음에 드러나는 차이(d·gi, r)와 성조(ngã)만 목록으로 뽑고, 한글로 갈리지 않는 차이는 위 안내에만 적는다.
class NsDiff {
  final String id, vi, ko, south, north;
  final List<(String syl, String south, String north, List<String> why)> diffs;
  const NsDiff(this.id, this.vi, this.ko, this.south, this.north, this.diffs);

  static const asset = 'assets/data/sentences/vi_ns_diff.json';
  static const whyLabel = {'dgi': 'd·gi', 'r': 'r', 'nga': 'ngã'};

  static (int total, Map<String, int> count, List<NsDiff> items) parse(String raw, [String addr = 'em']) {
    final all = (json.decode(raw) as Map<String, dynamic>)['addr'] as Map<String, dynamic>;
    final j = (all[addr] ?? all['em']) as Map<String, dynamic>;
    return (
      j['total'] as int,
      {for (final e in (j['count'] as Map<String, dynamic>).entries) e.key: e.value as int},
      [
        for (final x in (j['items'] as List).cast<Map<String, dynamic>>())
          NsDiff(x['id'] as String, x['vi'] as String, x['ko'] as String, x['south'] as String, x['north'] as String, [
            for (final d in (x['diffs'] as List).cast<Map<String, dynamic>>())
              (d['syl'] as String, d['south'] as String, d['north'] as String, [for (final w in d['why'] as List) '$w']),
          ]),
      ],
    );
  }

  static final Map<String, Future<(int, Map<String, int>, List<NsDiff>)>> _f = {};
  static Future<(int, Map<String, int>, List<NsDiff>)> load() {
    final k = AppPrefs.addr;
    return _f[k] ??= loadAssetString(asset).then((r) => parse(r, k));
  }
}

class NorthDiffScreen extends StatefulWidget {
  const NorthDiffScreen({super.key});

  @override
  State<NorthDiffScreen> createState() => _NorthDiffScreenState();
}

class _NorthDiffScreenState extends State<NorthDiffScreen> {
  String _f = 'all';

  static const _rules = [
    ('d · gi', '남부는 「야·여」처럼 [y], 북부는 「자·저」처럼 [z]', 'dạ  야 / 자 · gì  이 / 지'),
    ('r', '남부는 [r](ㄹ), 북부는 [z](ㅈ)', 'rồi  로이 / 조이'),
    ('ngã', '남부는 hỏi 와 같은 소리, 북부는 가운데서 끊겼다 높이 올라감(한글 독음은 같음)', 'cũng · nữa · đã'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.washed,
      appBar: AppBar(
        backgroundColor: AppTheme.washed,
        foregroundColor: AppTheme.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(AppPrefs.isSouth ? '북부 발음과의 차이' : '남부 발음과의 차이', style: const TextStyle(color: AppTheme.ink, fontSize: 17, fontWeight: FontWeight.w800)),
      ),
      body: FutureBuilder<(int, Map<String, int>, List<NsDiff>)>(
        future: NsDiff.load(),
        builder: (context, snap) {
          final d = snap.data;
          if (d == null) return const Center(child: CircularProgressIndicator());
          final (total, count, all) = d;
          final items = _f == 'all' ? all : all.where((x) => x.diffs.any((y) => y.$4.contains(_f))).toList();
          return ListView(padding: EdgeInsets.fromLTRB(16, 8, 16, 24 + bottomInset(context)), children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: AppTheme.card, borderRadius: BorderRadius.circular(AppTheme.rLg), border: Border.all(color: AppTheme.line)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('자주 쓰는 문장 $total개 중 ${all.length}개가 남부와 북부에서 다르게 들려요', style: const TextStyle(color: AppTheme.ink, fontSize: 15, fontWeight: FontWeight.w800)),
                const SizedBox(height: 8),
                for (final r in _rules)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${r.$1} — ${r.$2}', style: const TextStyle(color: AppTheme.ink2, fontSize: 12.5, height: 1.45)),
                      Text(r.$3, style: const TextStyle(color: AppTheme.accentInk, fontSize: 12.5, fontWeight: FontWeight.w700)),
                    ]),
                  ),
                const Text('끝소리(남부는 -n 을 -ng, -t 를 -k 처럼)나 s·x, tr·ch 는 한글 독음으로 갈리지 않아 목록에는 넣지 않았어요.', style: TextStyle(color: AppTheme.muted, fontSize: 11.5, height: 1.45)),
              ]),
            ),
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 6, children: [
              _chip('all', '전체 ${all.length}'),
              for (final k in const ['dgi', 'r', 'nga']) _chip(k, '${NsDiff.whyLabel[k]} ${all.where((x) => x.diffs.any((y) => y.$4.contains(k))).length}'),
            ]),
            const SizedBox(height: 10),
            for (final x in items) _card(x),
          ]);
        },
      ),
    );
  }

  Widget _chip(String k, String label) => ChoiceChip(
        key: ValueKey('ns-$k'),
        label: Text(label),
        selected: _f == k,
        onSelected: (_) => setState(() => _f = k),
        selectedColor: AppTheme.purple,
        backgroundColor: AppTheme.card,
        side: const BorderSide(color: AppTheme.line),
        labelStyle: const TextStyle(color: AppTheme.ink, fontSize: 12.5, fontWeight: FontWeight.w700),
      );

  Widget _card(NsDiff x) {
    final hot = {for (final d in x.diffs) d.$1.toLowerCase()};
    final words = x.vi.split(' ');
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
        decoration: BoxDecoration(color: AppTheme.paper, borderRadius: BorderRadius.circular(12), border: Border.all(color: AppTheme.line), boxShadow: AppTheme.shadow),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text.rich(TextSpan(children: [
                for (var i = 0; i < words.length; i++)
                  TextSpan(
                    text: '${words[i]}${i < words.length - 1 ? ' ' : ''}',
                    style: TextStyle(color: hot.contains(words[i].replaceAll(RegExp(r'[.,!?…]'), '').toLowerCase()) ? AppTheme.accent : AppTheme.ink),
                  ),
              ]), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, height: 1.35)),
              Text(x.ko, style: const TextStyle(fontSize: 12.5, color: AppTheme.ink2)),
              const SizedBox(height: 6),
              // 지금 고른 방언을 먼저, 견줄 방언을 그 아래에(남부·북부가 같은 자료를 함께 쓴다)
              if (AppPrefs.isSouth) ...[_line('남부', x.south, AppTheme.langVi), _line('북부', x.north, AppTheme.accentInk)] else ...[_line('북부', x.north, AppTheme.langVi), _line('남부', x.south, AppTheme.accentInk)],
              const SizedBox(height: 4),
              Wrap(spacing: 6, runSpacing: 4, children: [
                for (final d in x.diffs)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(color: AppTheme.card, borderRadius: BorderRadius.circular(999)),
                    child: Text('${d.$1} · ${d.$4.map((w) => NsDiff.whyLabel[w] ?? w).join('·')}', style: const TextStyle(fontSize: 11, color: AppTheme.muted, fontWeight: FontWeight.w700)),
                  ),
              ]),
            ]),
          ),
          IconButton(
            tooltip: UiLang.tr('듣기'),
            onPressed: () => speakPhrase(x.vi),
            icon: const Icon(Icons.volume_up, color: AppTheme.muted, size: 20),
          ),
        ]),
      ),
    );
  }

  Widget _line(String who, String rd, Color c) => Padding(
        padding: const EdgeInsets.only(top: 1),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(width: 34, child: Text(who, style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: c))),
          Expanded(child: Text(rd, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: c))),
        ]),
      );
}
