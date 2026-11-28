import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vietnamese_universe/services/usage.dart';

void main() {
  test('화면 목록 — ID 꼴·겹침 없음·유료 화면이 있다', () {
    final j = json.decode(File('tool/usage_catalog.json').readAsStringSync()) as Map<String, dynamic>;
    final pages = (j['pages'] as List).cast<Map<String, dynamic>>();
    final re = RegExp(r'^[\w./:#-]{1,120}$');
    expect(pages.every((p) => re.hasMatch(p['page'] as String) && ['free', 'pro'].contains(p['tier'])), isTrue);
    expect({for (final p in pages) p['page']}.length, pages.length);
    expect(pages.where((p) => p['tier'] == 'pro'), isNotEmpty);
    // 앱이 보내는 ID 와 같은 꼴
    expect(pages.any((p) => p['page'] == 'r1_cafe_s1' && p['tier'] == 'free'), isTrue);
    expect(pages.any((p) => p['page'] == 'r2_1' && p['tier'] == 'pro'), isTrue);
    expect(pages.any((p) => p['page'] == 'sense/L1-talk' && p['tier'] == 'free'), isTrue);
    expect(pages.any((p) => p['page'] == 'sense/L2-talk' && p['tier'] == 'pro'), isTrue);
    expect(pages.any((p) => p['page'] == 'l0/day1'), isTrue);
  });

  test('환불 기준 문구 — 숫자는 한 곳', () {
    expect(Usage.refundLine(), contains('${Usage.refundCutPct}%'));
    expect(Usage.refundLine(40), contains('40%'));
  });
}
