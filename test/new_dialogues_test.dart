import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:greek_universe/data/models/dialogue.dart';

/// 새 회화(L1 20편 2026-12-03 · L2 23편 12-08) — 편 파일이 앱 모델로 읽히고 무료 범위(L1 절반)가 맞는지.
void main() {
  test('L1 20편 8턴 · L2 23편 12턴: 독음·뜻이 다 있고 무료는 L1 앞 10편 · L2 앞 5편', () {
    const base = 'assets/data/dialogues/south/';
    final files = ((jsonDecode(File('${base}index.json').readAsStringSync()) as Map)['episodes'] as List).cast<String>();
    expect(files.length, 53); // 필수 회화 10편(12-25) 포함
    final free = <String, int>{};
    for (var i = 0; i < files.length; i++) {
      final essential = files[i].contains('/essential/');
      final d = Dialogue.fromEpisode(jsonDecode(File('$base${files[i]}').readAsStringSync()) as Map<String, dynamic>, i + 1, domain: files[i].split('/')[1]);
      expect(d.cliff, anyOf('L1', 'L2'));
      expect(d.lines.length, essential ? anyOf(14, 15) : d.cliff == 'L1' ? 8 : 12, reason: d.ref);
      if (essential) expect(d.free, isTrue, reason: d.ref); // 필수 회화는 모두 무료
      if (d.free && !essential) free[d.cliff] = (free[d.cliff] ?? 0) + 1;
      for (final l in d.lines) {
        expect(l.vi.isNotEmpty && l.ko.isNotEmpty && l.read.isNotEmpty, isTrue, reason: '${d.ref} ${l.num}');
        expect(RegExp('[A-Za-zА-Яа-я]').hasMatch(l.vi.replaceAll('{name}', '')), isFalse, reason: l.vi);
        expect(l.read.contains(RegExp('[α-ωά-ώ;]')), isFalse, reason: l.read);
      }
    }
    expect(free, {'L1': 10, 'L2': 5});
  });
}
