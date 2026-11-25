import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vietnamese_universe/screens/north_diff_screen.dart';

/// 북부 발음과의 차이 — 자료가 지금 문장 200개에서 나왔고, 갈리는 음절의 독음이 규칙대로다.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final (total, count, items) = NsDiff.parse(File(NsDiff.asset).readAsStringSync());

  test('자료: 문장 200개에서 뽑음, 문장·남부 독음이 원본과 같고, d·gi·r 은 북부 독음이 ㅈ 으로 시작', () {
    final src = <String, Map<String, dynamic>>{
      for (final s in (jsonDecode(File('assets/data/sentences/vi_l0_sentences.json').readAsStringSync())['sets'] as List))
        for (final x in (s['sentences'] as List).cast<Map<String, dynamic>>()) x['id'] as String: x,
    };
    expect(total, 200);
    expect(src.length, 200);
    expect(items.length, inInclusiveRange(40, 90));
    expect(count['dgi']! + count['r']! + count['nga']!, greaterThan(40));
    for (final x in items) {
      expect(src[x.id]!['vi'], x.vi, reason: x.id);
      expect(src[x.id]!['rd'], x.south, reason: x.id);
      expect(x.north.split(' ').length, x.south.split(' ').length, reason: x.vi);
      expect(x.diffs, isNotEmpty);
      for (final d in x.diffs) {
        final jieut = ((d.$3.runes.first - 0xAC00) ~/ 588) == 12; // 초성 ㅈ
        if (d.$4.contains('dgi') || d.$4.contains('r')) {
          expect(jieut, isTrue, reason: '${d.$1} ${d.$2} → ${d.$3}');
          expect(d.$3, isNot(d.$2));
        } else {
          expect(d.$3, d.$2, reason: 'ngã 는 독음이 같다: ${d.$1}');
        }
      }
    }
    final rd = {for (final x in items) for (final d in x.diffs) d.$1.toLowerCase(): (d.$2, d.$3)};
    expect(rd['dạ'], ('야', '자'));
    expect(rd['rồi'], ('로이', '조이'));
    expect(rd['gì'], ('이', '지'));
    expect(rd['giờ'], ('여', '저'));
  });

  testWidgets('화면: 안내와 목록이 뜨고 거르기가 된다', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.runAsync(() => NsDiff.load());
    await t.pumpWidget(const MaterialApp(home: NorthDiffScreen()));
    for (var i = 0; i < 5; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
      await t.pump();
    }
    expect(find.textContaining('남부와 북부에서 다르게 들려요'), findsOneWidget);
    expect(find.text('전체 ${items.length}'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('ns-r')));
    await t.pump();
    expect(find.text('남부'), findsWidgets);
    expect(t.takeException(), isNull);
  });
}
