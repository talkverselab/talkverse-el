import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vietnamese_universe/screens/sense_course_screen.dart';

void main() {
  test('언어감각: 회차 없는 급은 숨기고, 회차가 생기면 보인다', () {
    final d = {
      'levels': [
        {'id': 'L1', 'title': 'a', 'lessons': [{'id': 'l1'}]},
        {'id': 'L2', 'title': 'b', 'lessons': []},
        {'id': 'L3', 'title': 'c'},
      ]
    };
    expect(SenseCourse.visibleLevels(d).map((l) => l['id']), ['L1']);
    (d['levels']![1]['lessons'] as List).add({'id': 'l2'});
    expect(SenseCourse.visibleLevels(d).map((l) => l['id']), ['L1', 'L2']);
    expect(SenseCourse.flat(d).length, 2);
  });

  test('앱 안 원고: 언어감각 10급 틀이 있고, 문법 파일이 서버 원고 기준표에 들어 있다', () {
    final d = json.decode(File('assets/data/grammar/sense_course.json').readAsStringSync()) as Map<String, dynamic>;
    expect((d['levels'] as List).length, 10);
    final base = json.decode(File('assets/data/script_rev.json').readAsStringSync()) as Map<String, dynamic>;
    final files = (base['files'] as Map).keys;
    expect(files, containsAll(['grammar/sense_course.json', 'particles/vi_particles.json', 'functionwords/vi_functionwords.json']));
  });
}
