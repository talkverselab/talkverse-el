import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vietnamese_universe/screens/appendix_screen.dart';
import 'package:vietnamese_universe/screens/opi_practice_screen.dart';
import 'package:vietnamese_universe/screens/sense_course_screen.dart';

void main() {
  test('실전연습: 고른 답으로 베트남어·한국어 답안이 채워지고 조사가 받침에 맞는다', () {
    final j = jsonDecode(File('assets/data/opi/practice_vi.json').readAsStringSync()) as Map<String, dynamic>;
    final topics = (j['topics'] as List).cast<Map<String, dynamic>>();
    expect(topics.length, greaterThanOrEqualTo(8));
    for (final t in topics) {
      final slots = {for (final s in t['slots'] as List) (s as Map)['id'] as String: s};
      // 보기를 차례로 돌려 가며 모든 꼴을 채워 본다 — 빈 칸·중괄호가 남으면 안 된다
      for (var k = 0; k < 7; k++) {
        final ans = {
          for (final s in t['slots'] as List)
            (s as Map)['id'] as String: s['options'] == null ? 'Minsu' : ((s['options'] as List)[k % (s['options'] as List).length] as Map)['ko'] as String,
        };
        for (final lv in ['basic', 'upgraded']) {
          for (final l in t[lv] as List) {
            final vi = OpiPractice.fillVi((l as Map)['vi'] as String, slots, ans), ko = OpiPractice.fillKo(l['ko'] as String, slots, ans);
            expect(RegExp(r'[{}\[\]]').hasMatch('$vi $ko'), false, reason: '$vi | $ko');
            expect(vi.trim().isNotEmpty && ko.trim().isNotEmpty, true);
          }
        }
      }
    }
    final home = topics.firstWhere((t) => t['id'] == 'home');
    final slots = {for (final s in home['slots'] as List) (s as Map)['id'] as String: s};
    final line = (home['basic'] as List).cast<Map>().firstWhere((l) => (l['ko'] as String).contains('{near}'));
    expect(OpiPractice.fillKo(line['ko'] as String, slots, {'near': '공원'}), '집 근처에는 공원이 있습니다.');
    expect(OpiPractice.fillKo(line['ko'] as String, slots, {'near': '큰 마트'}), '집 근처에는 큰 마트가 있습니다.');
    expect(OpiPractice.batchim('10년'), isNot(0));
    expect(OpiPractice.batchim('서울'), 8);
  });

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
