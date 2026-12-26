import 'package:flutter_test/flutter_test.dart';
import 'package:greek_universe/services/art_service.dart';

/// 장면 그림은 대화를 컷 수로 고르게 나눠 보인다(2026-12-26).
void main() {
  List<int> cuts(int total, int n) => [for (var t = 1; t <= total; t++) ArtService.cutNo(t, total, n)];

  test('대사를 컷 수로 고르게 나눈다', () {
    expect(cuts(8, 4), [1, 1, 2, 2, 3, 3, 4, 4]);
    expect(cuts(10, 4), [1, 1, 1, 2, 2, 3, 3, 3, 4, 4]);
    expect(cuts(12, 4), [1, 1, 1, 2, 2, 2, 3, 3, 3, 4, 4, 4]);
    expect(cuts(14, 4), [1, 1, 1, 1, 2, 2, 2, 3, 3, 3, 3, 4, 4, 4]);
    expect(cuts(5, 1), [1, 1, 1, 1, 1]);
  });

  test('빠진 컷은 가장 가까운 컷, 그림이 없으면 null', () {
    const m = {1: 'a', 2: 'b', 4: 'd'};
    expect([for (var t = 1; t <= 8; t++) ArtService.pickCut(m, t, 8)], ['a', 'a', 'b', 'b', 'b', 'b', 'd', 'd']);
    expect(ArtService.pickCut(const {}, 1, 8), isNull);
  });
}
