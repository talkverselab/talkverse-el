import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:greek_universe/screens/sense_course_screen.dart';

void main() {
  test('언어감각: 원고에 회차가 늘면 목록과 영상 자리가 따라 늘어난다(회차 수가 코드에 박혀 있지 않다)', () {
    final j = jsonDecode(File('assets/data/grammar/sense_course.json').readAsStringSync()) as Map<String, dynamic>;
    final before = SenseCourse.flat(j).length;
    (j['levels'] as List).add({
      'id': 'L11',
      'title': '새 회차',
      'lessons': [
        {'id': 'L11-talk', 'title': '새 회차', 'kind': 'memorize', 'video': '', 'sentences': []},
      ],
    });
    expect(SenseCourse.flat(j).length, before + 1);
    expect(SenseCourse.flat(j).last.$2['id'], 'L11-talk');
  });
}
