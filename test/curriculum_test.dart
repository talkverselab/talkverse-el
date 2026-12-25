import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:greek_universe/services/curriculum_config.dart';

void main() {
  test('단계 JSON — 편 없는 단계 숨김, n 순서, 깨진 JSON 은 null(옛 동작으로)', () {
    final p = CurriculumConfig.parse('{"rev":3,"stages":[{"n":2,"title":"2단계","dialogueIds":["r2_1"]},{"n":3,"dialogueIds":[]},{"n":1,"title":"1단계","dialogueIds":["r1_cafe_s1"],"pick":[3,5]}],"prep":[]}')!;
    expect(p.$1, 3);
    expect(p.$2.map((s) => s.n), [1, 2]);
    expect(p.$2.first.pick, [3, 5]);
    expect(CurriculumConfig.parse('not json'), isNull);
  });

  test('앱 안 단계 JSON 이 앱 편 id 와 맞는다', () {
    final p = CurriculumConfig.parse(File('assets/data/curriculum_el.json').readAsStringSync())!;
    final south = File('assets/data/dialogues/south/index.json').readAsStringSync();
    for (final id in p.$2.firstWhere((s) => s.n == 1).dialogueIds) {
      expect(south.contains('/$id.json'), isTrue, reason: id);
    }
    expect(p.$2.firstWhere((s) => s.n == 2).dialogueIds.length, 23); // L2 검수 끝난 23편(12-08)
  });
}
