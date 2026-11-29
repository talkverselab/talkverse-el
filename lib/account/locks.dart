import '../data/repositories/dialogue_repository.dart';
import '../services/curriculum_config.dart';
import 'entitlement.dart';

/// 이용권 잠금(PAYWALL_SPEC §2, 2026-11-23). 무료 = 커리큘럼 1단계·회화 1단계(새 회화·옛 R1·플러팅)·언어감각 1급.
/// 유료 = 커리큘럼 2단계 이상(서버 JSON 단계마다 free)·회화 2단계(챗 대화 R2)·언어감각 S6 이상(서버 freeSenseLevels = 5, 사용자 11-29 「레벨 5까지 열어놔」).
/// 잠긴 곳은 숨기지 않고 자물쇠 → 결제 화면.
class Locks {
  static bool get premium => Entitlement.premium;

  /// 이 회화 묶음이 잠겼는가 — R2 챗 대화만 유료.
  static bool repo(DialogueRepository r) => !premium && r.key == 'r2';

  /// 언어감각 급(0부터)이 잠겼는가.
  static bool senseLevel(int index) => !premium && index >= CurriculumConfig.instance.freeSenseLevels;

  /// 커리큘럼 단계가 잠겼는가.
  static bool stage(bool free) => !premium && !free;
}
