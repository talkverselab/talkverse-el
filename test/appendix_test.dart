import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vietnamese_universe/screens/appendix_screen.dart';
import 'package:vietnamese_universe/screens/sense_course_screen.dart';

void main() {
  test('언어감각: 북부판 문장은 표시 번호가 남부와 같고 남부 어미가 남지 않는다', () {
    final j = jsonDecode(File('assets/data/grammar/sense_course.json').readAsStringSync()) as Map<String, dynamic>;
    final mark = RegExp(r'\{[^|}]+\|(\d+)\}');
    var n = 0;
    for (final lv in j['levels'] as List) {
      for (final ls in (lv as Map)['lessons'] as List) {
        for (final s in ((ls as Map)['sentences'] as List? ?? const [])) {
          final tn = (s as Map)['tl_n'] as String?;
          if (tn == null) continue;
          n++;
          expect([for (final m in mark.allMatches(tn)) m.group(1)], [for (final m in mark.allMatches(s['tl'] as String)) m.group(1)], reason: tn);
          expect(RegExp(r'(^|[ {])(nha|hông|vậy|nè|tui)([ |}.,!?]|\$)', caseSensitive: false).hasMatch(tn), false, reason: tn);
        }
      }
    }
    expect(n, greaterThan(50));
  });

  test('말하기 시험 낱말: 단원마다 묶음 이름과 낱말·뜻이 있다', () {
    final j = jsonDecode(File('assets/data/wordsets/opi_vi.json').readAsStringSync()) as Map<String, dynamic>;
    final units = (j['units'] as List).cast<Map<String, dynamic>>();
    expect(units.length, greaterThan(20));
    for (final u in units) {
      expect((u['group'] as String).isNotEmpty && (u['title'] as String).isNotEmpty, true);
      for (final w in (u['words'] as List).cast<Map<String, dynamic>>()) {
        expect((w['word'] as String).isNotEmpty && (w['ko'] as String).isNotEmpty, true, reason: '$w');
      }
    }
  });

  test('성조연습: 세 음절 연습 묶음이 앞 음절 성조별로 있고 음절마다 성조가 셋이다', () {
    final j = jsonDecode(File('assets/data/tone_drill.json').readAsStringSync()) as Map<String, dynamic>;
    final tri = (j['tri'] as List).cast<Map<String, dynamic>>();
    expect(tri.length, 6);
    for (final g in tri) {
      for (final r in g['rounds'] as List) {
        for (final w in (r as Map)['words'] as List) {
          expect(((w as Map)['t'] as List).length, 3, reason: '${w['vi']}');
          expect((w['t'] as List).first, g['first']);
        }
      }
    }
  });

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
