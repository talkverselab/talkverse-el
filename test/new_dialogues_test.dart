import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:greek_universe/data/models/dialogue.dart';

/// 새 회화(L1 20편, 2026-12-03) — 편 파일이 앱 모델로 읽히고 무료 범위(L1 절반)가 맞는지.
void main() {
  test('L1 20편: 8턴씩, 독음·뜻이 다 있고 무료는 앞 10편', () {
    const base = 'assets/data/dialogues/south/';
    final files = ((jsonDecode(File('${base}index.json').readAsStringSync()) as Map)['episodes'] as List).cast<String>();
    expect(files.length, 20);
    var free = 0;
    for (var i = 0; i < files.length; i++) {
      final d = Dialogue.fromEpisode(jsonDecode(File('$base${files[i]}').readAsStringSync()) as Map<String, dynamic>, i + 1, domain: files[i].split('/')[1]);
      expect(d.cliff, 'L1');
      expect(d.lines.length, 8, reason: d.ref);
      if (d.free) free++;
      for (final l in d.lines) {
        expect(l.vi.isNotEmpty && l.ko.isNotEmpty && l.read.isNotEmpty, isTrue, reason: '${d.ref} ${l.num}');
        expect(RegExp('[A-Za-zА-Яа-я]').hasMatch(l.vi.replaceAll('{name}', '')), isFalse, reason: l.vi);
        expect(l.read.contains(RegExp('[α-ωά-ώ;]')), isFalse, reason: l.read);
      }
    }
    expect(free, 10);
  });
}
