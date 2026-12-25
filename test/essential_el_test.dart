import 'package:flutter_test/flutter_test.dart';
import 'package:greek_universe/screens/dialogue_home_screen.dart';

/// 그리스어 필수 회화 열 편이 L1 맨 위 한 줄에 모두 읽히는지(12-25).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('필수 회화 10편 = L1 맨 위 줄, 다른 단계에는 없음', () async {
    final all = [for (final l in DialogueLevel.all) await loadDomains(l)];
    expect(all[0].keys.first, kEssential);
    expect(all[0][kEssential]!.length, 10);
    for (final by in all.skip(1)) {
      expect(by.containsKey(kEssential), isFalse);
    }
  });
}
