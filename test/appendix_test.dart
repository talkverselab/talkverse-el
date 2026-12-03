import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vietnamese_universe/screens/appendix_screen.dart';
import 'package:vietnamese_universe/screens/sense_course_screen.dart';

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

  test('수능 기본 어휘: 두 판의 낱말 수와 뜻·독음', () {
    final all = CsatWord.parse(File('assets/data/wordsets/csat_vi.json').readAsStringSync());
    expect(all.where((w) => w.y22).length, 856);
    expect(all.where((w) => w.y15).length, 828);
    expect(all.every((w) => w.ko.isNotEmpty && w.reading.isNotEmpty && !w.reading.contains('?')), isTrue);
    expect(all.firstWhere((w) => w.word == 'khẩu trang').y15, isFalse);
  });
}
