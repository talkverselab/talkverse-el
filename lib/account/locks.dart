import '../data/models/dialogue.dart';
import '../data/repositories/dialogue_repository.dart';
import '../services/curriculum_config.dart';
import 'entitlement.dart';

/// 이용권 잠금(PAYWALL_SPEC §2, 2026-11-23 · 회화는 2026-12-02 사용자 「L0 L1(반)은 무료, L2 L3 L4(여행)는 제일 재밌는 걸로 5개씩만」).
/// 무료 = L0 자주 쓰는 문장 전부 · 회화 편 파일에 `free` 가 붙은 편(L1 절반 · L2·L3·L4 여행 다섯 편씩) · 언어감각 S5 까지.
/// 유료 = 그 밖의 회화 편 · 옛 챗 대화(R2) · 플러팅 팩 · 언어감각 S6 이상 · 커리큘럼 2단계 이상.
/// 잠긴 곳은 숨기지 않고 자물쇠 → 결제 화면.
class Locks {
  static bool get premium => Entitlement.premium;

  /// 이 회화 묶음이 통째로 잠겼는가 — 옛 챗 대화(R2)·플러팅 팩.
  static bool repo(DialogueRepository r) => !premium && (r.key == 'r2' || r.key == 'flirt');

  /// 이 편이 잠겼는가 — 새 회화는 편 파일의 `free` 가 붙은 편만 열린다.
  static bool episode(DialogueRepository r, Dialogue d) => !premium && (repo(r) || (r.key == 'new' && !d.free));

  /// 언어감각 급(0부터)이 잠겼는가.
  static bool senseLevel(int index) => !premium && index >= CurriculumConfig.instance.freeSenseLevels;

  /// 말하기 시험(OPI·OPIc) 메뉴의 묶음(0부터)이 잠겼는가 — 첫 묶음만 맛보기로 열린다.
  static bool opiUnit(int index) => !Entitlement.exam && index >= 1;

  /// 커리큘럼 단계가 잠겼는가.
  static bool stage(bool free) => !premium && !free;
}
