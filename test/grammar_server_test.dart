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

  test('서버 원고의 급 목록을 그대로 — 빠지면 안 보이고 더해지면 보인다(묶음 목록은 서버를 못 받을 때만)', () {
    Map<String, dynamic> lv(String id, int n) => {'id': id, 'title': id, 'lessons': [for (var i = 0; i < n; i++) {'id': '$id-$i'}]};
    final bundled = {'levels': [lv('L1', 1), lv('L2', 1), lv('L3', 1)]};
    final serverFewer = {'levels': [lv('L1', 1), lv('L3', 1)]};
    final serverMore = {'levels': [lv('L1', 1), lv('L2', 1), lv('L3', 1), lv('L16', 2)]};
    // ScriptSync 는 서버 판을 받으면 그 파일 전체를 돌려준다 — 화면은 받은 파일의 급만 그린다
    expect(SenseCourse.visibleLevels(serverFewer).map((l) => l['id']), ['L1', 'L3']);
    expect(SenseCourse.visibleLevels(serverMore).map((l) => l['id']), ['L1', 'L2', 'L3', 'L16']);
    expect(SenseCourse.visibleLevels(bundled).map((l) => l['id']), ['L1', 'L2', 'L3']);
  });

  test('앱 안 원고: 언어감각 15급 틀이 있고, 문법 파일이 서버 원고 기준표에 들어 있다', () {
    final d = json.decode(File('assets/data/grammar/sense_course.json').readAsStringSync()) as Map<String, dynamic>;
    expect((d['levels'] as List).length, 15); // 틀 15급(11-23), 회차 없는 급은 숨김
    expect(SenseCourse.visibleLevels(d).length, 10);
    final base = json.decode(File('assets/data/script_rev.json').readAsStringSync()) as Map<String, dynamic>;
    final files = (base['files'] as Map).keys;
    expect(files, containsAll(['grammar/sense_course.json', 'particles/vi_particles.json', 'functionwords/vi_functionwords.json']));
  });

  test('앱 묶음 원고에 작업 기록 칸(AI 이름·출처)이 없다 — 심사 점검 11-23', () {
    const keys = {'review', 'grok', 'grok_rewrite', 'draft', 'prev', 'src', '_note'};
    final bad = <String>[];
    void walk(Object? o, String f) {
      if (o is Map) {
        for (final e in o.entries) {
          if (keys.contains(e.key)) bad.add('$f#${e.key}');
          walk(e.value, f);
        }
      } else if (o is List) {
        for (final v in o) {
          walk(v, f);
        }
      }
    }
    for (final f in Directory('assets/data').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.json') && !f.path.endsWith('script_rev.json'))) {
      walk(json.decode(f.readAsStringSync().replaceFirst('\uFEFF', '')), f.path);
    }
    expect(bad, isEmpty);
  });
}
