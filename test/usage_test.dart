import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:greek_universe/services/usage.dart';

void main() {
  test('화면 목록 — ID 꼴·겹침 없음·유료 화면이 있다', () {
    final j = json.decode(File('tool/usage_catalog.json').readAsStringSync()) as Map<String, dynamic>;
    final pages = (j['pages'] as List).cast<Map<String, dynamic>>();
    final re = RegExp(r'^[\w./:#-]{1,120}$');
    expect(pages.every((p) => re.hasMatch(p['page'] as String) && ['free', 'pro'].contains(p['tier'])), isTrue);
    expect({for (final p in pages) p['page']}.length, pages.length);
    expect(pages.where((p) => p['tier'] == 'pro'), isNotEmpty);
    // 앱이 보내는 ID 와 같은 꼴
    expect(pages.any((p) => p['page'] == 'l1_sh_01' && p['tier'] == 'free'), isTrue);
    expect(pages.any((p) => p['page'] == 'l2_lg_26' && p['tier'] == 'pro'), isTrue);
    expect(pages.any((p) => p['page'] == 'sense/L1-talk' && p['tier'] == 'free'), isTrue);
    expect(pages.any((p) => p['page'] == 'sense/L6-talk' && p['tier'] == 'pro'), isTrue);
    // L0 문장은 아직 없다 — 있는 편은 모두 목록에 있어야 한다
    final eps = ((json.decode(File('assets/data/dialogues/south/index.json').readAsStringSync()) as Map)['episodes'] as List).cast<String>();
    expect({for (final e in eps) e.split('/').last.replaceAll('.json', '')}.difference({for (final p in pages) p['page']}), isEmpty);
  });

  test('환불 문구 — 스토어 정책으로 안내하고 숫자를 못 박지 않는다(외부 리뷰 12-13)', () {
    expect(Usage.refundLine(), contains('스토어'));
    expect(Usage.refundLine(40), isNot(contains('%')));
  });
}
