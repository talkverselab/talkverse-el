import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:greek_universe/core/ui_lang.dart';

void main() {
  test('한국어일 때는 그대로', () {
    expect(UiLang.tr('저장'), '저장');
  });
  test('한글이 없으면 그대로', () {
    expect('Γεια σου'.tr, 'Γεια σου');
  });

  // 이름이 든 회화 문장이 영어로 나오던 것(12-26)
  Map<String, String> content(String c) =>
      (json.decode(File('data/i18n/content_tr/$c/all.json').readAsStringSync()) as Map<String, dynamic>).cast<String, String>();
  String pack(Map<String, String> m) => json.encode({
        's': {for (final e in m.entries) if (!e.key.contains('{name}')) e.key: e.value},
        't': [for (final e in m.entries) if (e.key.contains('{name}')) [e.key.replaceAll('{name}', '{0}'), e.value.replaceAll('{name}', '{0}')]],
      });
  final names = <String>{};
  void walk(Object? o) {
    if (o is Map) {
      o.forEach((k, v) => v is String ? (RegExp('[가-힣]').hasMatch(v) && v.contains('{name}') && !'$k'.startsWith('rd') ? names.add(v) : null) : walk(v));
    } else if (o is List) {
      o.forEach(walk);
    }
  }

  test('이름이 든 문장 — 모든 화면 언어에서 고른 언어로 나온다(새 앱, 깔린 앱)', () {
    for (final f in Directory('assets/data/dialogues').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.json'))) {
      walk(json.decode(f.readAsStringSync()));
    }
    expect(names.length, greaterThan(40));
    final en = content('en');
    for (final (c, _, _) in UiLang.langs.where((l) => l.$1 != 'ko')) {
      final m = content(c), ui = File('assets/data/i18n/$c.json').readAsStringSync();
      final j = json.decode(ui) as Map<String, dynamic>;
      final noNames = json.encode({'s': j['s'], 't': [for (final e in j['t'] as List) if (!m.containsKey((e[0] as String).replaceAll('{0}', '{name}'))) e]});
      void check(String how) {
        for (final k in names) {
          expect(UiLang.tr(k.replaceAll('{name}', 'Alex')), m[k]!.replaceAll('{name}', 'Alex'), reason: '$how $c $k');
        }
      }

      UiLang.debugUse(c, noNames, [if (c != 'en') pack(en), pack(m)]);
      check('새 앱(틀 차례만으로)');
      // 빌드 17 까지의 앱은 틀을 화면 문구 → 영어 → 고른 언어 차례로 쓴다
      UiLang.debugUse(c, ui, [pack(m), if (c != 'en') pack(en)]);
      check('깔린 앱(화면 문구 묶음으로)');
    }
    UiLang.debugUse('ko', null, const []);
  });
}
