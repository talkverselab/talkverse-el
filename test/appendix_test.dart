import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:vietnamese_universe/screens/appendix_screen.dart';

void main() {
  test('수능 기본 어휘: 두 판의 낱말 수와 뜻·독음', () {
    final all = CsatWord.parse(File('assets/data/wordsets/csat_vi.json').readAsStringSync());
    expect(all.where((w) => w.y22).length, 856);
    expect(all.where((w) => w.y15).length, 828);
    expect(all.every((w) => w.ko.isNotEmpty && w.reading.isNotEmpty && !w.reading.contains('?')), isTrue);
    expect(all.firstWhere((w) => w.word == 'khẩu trang').y15, isFalse);
  });
}
