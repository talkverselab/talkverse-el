import 'package:flutter_test/flutter_test.dart';
import 'package:vietnamese_universe/account/locks.dart';
import 'package:vietnamese_universe/account/purchase.dart';
import 'package:vietnamese_universe/data/repositories/dialogue_repository.dart';
import 'package:vietnamese_universe/services/curriculum_config.dart';

void main() {
  tearDown(() => Purchase.owned.value = const {});

  test('잠금 경계 — 1단계 열림·2단계 잠김·이용권 있으면 열림(PAYWALL_SPEC §5)', () {
    final p = CurriculumConfig.parseAll('{"rev":2,"freeSenseLevels":1,"stages":[{"n":1,"dialogueIds":["a"],"free":true},{"n":2,"dialogueIds":["b"],"free":false},{"n":3,"dialogueIds":["c"]}]}')!;
    final st = p.$2;
    expect(Locks.stage(st[0].free), isFalse);
    expect(Locks.stage(st[1].free), isTrue);
    expect(Locks.stage(st[2].free), isTrue); // 값 없으면 1단계만 무료
    expect(Locks.repo(DialogueRepository.fresh), isFalse);
    expect(Locks.repo(DialogueRepository.r2), isTrue);
    expect(Locks.senseLevel(0), isFalse);
    expect(Locks.senseLevel(1), isTrue);

    Purchase.owned.value = {'lang_vi_life': 0};
    expect(Locks.stage(st[1].free), isFalse);
    expect(Locks.repo(DialogueRepository.r2), isFalse);
    expect(Locks.senseLevel(5), isFalse);

    Purchase.owned.value = {'all_1y': DateTime.now().add(const Duration(days: 30)).millisecondsSinceEpoch};
    expect(Locks.repo(DialogueRepository.r2), isFalse); // 종합 이용권도 유효
    Purchase.owned.value = {'lang_vi_1m': DateTime.now().subtract(const Duration(days: 1)).millisecondsSinceEpoch};
    expect(Locks.repo(DialogueRepository.r2), isTrue); // 기한 지난 구독은 잠김
  });
}
