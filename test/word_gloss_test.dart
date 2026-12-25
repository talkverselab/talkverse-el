import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:greek_universe/core/ui_lang.dart';
import 'package:greek_universe/screens/word_quiz_screen.dart';
import 'package:greek_universe/widgets/lemma_chips.dart';

/// 낱말 뜻이 화면 문구나 다른 낱말의 번역으로 나오지 않는지(12-26).
void main() {
  Map<String, dynamic> read(String f) => json.decode(File(f).readAsStringSync()) as Map<String, dynamic>;
  final langs = [for (final l in UiLang.langs) if (l.$1 != 'ko') l.$1];
  final tr = {for (final c in langs) c: read('data/i18n/content_tr/$c/all.json').cast<String, String>()};
  String low(String s) => s.toLowerCase();

  void use(String c) {
    final m = tr[c]!, ui = read('assets/data/i18n/$c.json')['s'] as Map<String, dynamic>; // pack_content 처럼 화면 문구와 겹친 것은 뺀다
    UiLang.debugUse(c, File('assets/data/i18n/$c.json').readAsStringSync(), [
      json.encode({'s': {for (final e in m.entries) if (!ui.containsKey(e.key)) e.key: e.value}, 't': const []}),
    ]);
  }

  // 화면 문구와 겹쳐도 되는 뜻 — 21개 언어를 읽어 보고 뜻이 같다고 본 것
  const same = {'학교', '속도', '공원', '연습', '일', '영어', '그리스어', '발음', '전체'};

  final glosses = <String>{};
  for (final f in ['cliff/words_el', 'freq/freq_el']) {
    for (final w in (read('assets/data/$f.json')['words'] as List).cast<Map<String, dynamic>>()) {
      if ((w['rank'] as int) <= 2500 && w['ko'] is String) glosses.add(w['ko'] as String);
    }
  }
  for (final u in (read('assets/data/alphabet/el_sounds.json')['units'] as List).cast<Map<String, dynamic>>()) {
    if (u['exampleKo'] is String && u['exampleKo'] != '') glosses.add(u['exampleKo'] as String);
    for (final e in (u['examples'] as List? ?? const [])) {
      glosses.add((e as Map)['ko'] as String);
    }
  }
  for (final l in (read('assets/data/alphabet/el_alphabet.json')['letters'] as List)) {
    glosses.add((l as Map)['exampleKo'] as String);
  }

  glosses.remove('');

  tearDown(() => UiLang.debugUse('ko', null, const []));

  test('화면에 나올 글자 = 낱말 뜻 번역', () {
    for (final c in langs) {
      final ui = read('assets/data/i18n/$c.json')['s'] as Map<String, dynamic>;
      expect({for (final g in glosses) if (ui.containsKey(g)) g}.difference(same), isEmpty, reason: '$c 화면 문구와 겹치는 뜻');
      use(c);
      for (final g in glosses.difference(same)) {
        expect(tr[c]![g], isNotNull, reason: '$c $g 번역 없음');
        expect(low(UiLang.show(g)), low(tr[c]![g]!), reason: '$c $g');
      }
    }
  });

  test('회화 칩 — 칩의 낱말은 문장에 있고, 짧은 뜻은 옮긴 뜻에서 자른다', () {
    var n = 0;
    void walk(Object? o) {
      if (o is Map) {
        for (final (t, l) in [('tl', 'lemmas'), ('tl_f', 'lemmas_f')]) {
          final text = o[t] ?? o['tl'];
          if (o[l] is! List || text is! String) continue;
          for (final x in o[l] as List) {
            expect(low(text), contains(low((x as List)[0] as String)));
            n++;
            // 요일이 「두 번째의」「세 번째의」로 이어지지 않는다
            expect(['δεύτερος', 'τρίτος'].contains(x[1]) && ['Δευτέρα', 'Τρίτη'].contains(x[0]), isFalse, reason: text);
          }
        }
        o.values.forEach(walk);
      } else if (o is List) {
        o.forEach(walk);
      }
    }

    for (final f in Directory('assets/data/dialogues').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.json'))) {
      walk(json.decode(f.readAsStringSync()));
    }
    expect(n, greaterThan(2000));
    expect(firstGloss('천(1,000) 단위'), '천 단위');
    use('en');
    expect(firstGloss('이름·성함'), 'name');
    expect(firstGloss('돌아가다·돌다'), isNot(matches(RegExp('[가-힣]'))));
  });

  test('퀴즈 결과의 틀린 단어 줄 — 뜻이 화면 언어로 나온다', () {
    const w = QWord(1, 'γάτα', '가따', '고양이');
    expect(missedLine(w), 'γάτα  [가따] 고양이');
    use('en');
    expect(missedLine(w), 'γάτα  cat');
  });
}
