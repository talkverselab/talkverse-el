import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vietnamese_universe/widgets/abstract_glyph.dart';

/// 추상어 선·화살표 그림 원고 — 모든 낱말이 그려지고(예외 없음), 아는 도형 이름만 쓴다.
void main() {
  final g = AbstractGlyphs.parse(File('assets/data/words/abstract_glyphs.json').readAsStringSync());
  test('원고: 도형 이름·숫자 개수', () {
    const argc = {'line': 4, 'dash': 4, 'arrow': 4, 'darrow': 4, 'dot': 3, 'ring': 3, 'dring': 3, 'rect': 4, 'fill': 4, 'loop': 3, 'text': 3};
    expect(g.length, greaterThan(30));
    for (final e in g.entries) {
      for (final s in e.value) {
        final op = '${s[0]}'.replaceAll('!', '');
        expect(argc.containsKey(op), isTrue, reason: '${e.key}: $op');
        expect(s.length - 1, argc[op], reason: '${e.key}: $s');
        for (final v in s.skip(1).take(op == 'text' ? 2 : 9)) {
          expect(v is num && v >= 0 && v <= 100, isTrue, reason: '${e.key}: $s');
        }
      }
    }
  });
  testWidgets('모든 낱말이 예외 없이 그려진다', (t) async {
    await t.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: Wrap(children: [for (final e in g.values) SizedBox(width: 120, height: 120, child: AbstractGlyph(shapes: e))]),
        ),
      ),
    ));
    expect(t.takeException(), isNull);
    expect(find.byType(AbstractGlyph), findsNWidgets(g.length));
  });
}
