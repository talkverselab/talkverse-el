import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vietnamese_universe/screens/word_quiz_screen.dart';

void main() {
  test('성조 틀린 보기 — 한 음절의 성조만 바꾸고, 실제 단어와 겹치면 뺀다', () {
    final m = toneMisspellings('cà phê', {'cá phê'});
    expect(m, isNotEmpty);
    expect(m, isNot(contains('cà phê')));
    expect(m, isNot(contains('cá phê')));
    expect(m, contains('ca phê'));
    expect(m.every((s) => s.length == 'cà phê'.length), isTrue);
  });

  test('언어감각 원고 — 내용 있는 10급(틀 15급), 급마다 외울 대화 10줄(L1 은 두 문장), 표시 번호가 양쪽 같음', () {
    final d = json.decode(File('assets/data/grammar/sense_course.json').readAsStringSync()) as Map<String, dynamic>;
    final levels = [for (final lv in (d['levels'] as List).cast<Map<String, dynamic>>()) if ((lv['lessons'] as List? ?? const []).isNotEmpty) lv];
    expect(levels.length, 10);
    final mark = RegExp(r'\{[^|}]+\|(\d+)\}');
    for (final lv in levels) {
      final mem = (lv['lessons'] as List).cast<Map<String, dynamic>>().firstWhere((l) => l['kind'] == 'memorize');
      final ss = (mem['sentences'] as List).cast<Map<String, dynamic>>();
      expect(ss.length, lv['id'] == 'L1' ? 2 : 10, reason: lv['id'] as String); // L1 = 긴 두 문장(사용자 11-29)
      for (final s in ss) {
        final a = mark.allMatches(s['tl'] as String).map((m) => m.group(1)).toSet();
        final b = mark.allMatches(s['ko'] as String).map((m) => m.group(1)).toSet();
        expect(a, b, reason: s['tl'] as String);
        expect((s['rd'] as String).isNotEmpty, isTrue);
      }
    }
  });
}
