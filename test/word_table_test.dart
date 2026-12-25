import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:greek_universe/core/embed_env.dart';
import 'package:greek_universe/screens/word_quiz_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 단어표 고침과 거친 말 빼기(사용자 결정 2026-12-26).
void main() {
  List<Map<String, dynamic>> read(String f) => ((json.decode(File(f).readAsStringSync()) as Map<String, dynamic>)['words'] as List).cast();
  final cliff = read('assets/data/cliff/words_el.json'), freq = read('assets/data/freq/freq_el.json');

  test('거친 말은 절벽 단어 목록과 퀴즈 낱말에 없다', () {
    for (final list in [cliff, freq]) {
      final ws = {for (final w in list) w['word']};
      for (final bad in ['γαμώτο', 'σκατά', 'μαλάκας', 'μαλακία', 'κώλος', 'κάθαρμα', 'πουτάνα', 'πόρνη', 'βλάκας', 'κόπανος']) {
        expect(ws, isNot(contains(bad)));
      }
      expect(list.where((w) => '${w['x']}'.contains('욕설')), isEmpty);
    }
  });

  test('고친 표제어 — 옛 글자는 없고 새 글자가 한 번, 순위는 겹치지 않는다', () {
    for (final list in [cliff, freq]) {
      final ws = [for (final w in list) w['word'] as String];
      kRenamedWords.forEach((a, b) {
        expect(ws, isNot(contains(a)));
        expect(ws.where((w) => w == b).length, 1, reason: b);
      });
      final ranks = [for (final w in list) w['rank'] as int];
      expect(ranks.toSet().length, ranks.length);
    }
  });

  testWidgets('틀린 단어 기록 — 옛 글자로 남은 기록이 새 글자로 이어져 먼저 나오고, 맞히면 지워진다', (t) async {
    final key = pk('word_quiz_wrong');
    SharedPreferences.setMockInitialValues({key: ['βιάζω']});
    // 낱말 201개 가운데 10개만 나온다 — 기록이 이어져야 반드시 들어 있다
    final words = [for (var i = 0; i < 200; i++) QWord(i + 1, 'x$i', '', '뜻$i'), const QWord(499, 'βιάζομαι', '', '서두르다')];
    await t.pumpWidget(MaterialApp(home: WordQuizScreen(words: words, seed: 1)));
    await t.pumpAndSettle();
    var seen = false;
    for (var i = 0; i < kWordQuizSize; i++) {
      final hit = find.text('βιάζομαι').evaluate().isNotEmpty;
      final option = hit ? find.text('서두르다') : find.byKey(const ValueKey('wq-opt-0'));
      await t.tap(option);
      await t.pumpAndSettle();
      if (hit) {
        seen = true;
        final left = (await SharedPreferences.getInstance()).getStringList(key)!;
        expect(left, isNot(contains('βιάζω')));
        expect(left, isNot(contains('βιάζομαι')));
        break;
      }
      await t.tap(find.byKey(const ValueKey('wq-next')));
      await t.pumpAndSettle();
    }
    expect(seen, isTrue);
  });
}
