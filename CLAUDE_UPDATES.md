# Claude 업데이트 메모 — vietnamese_universe (vi)

> 기준 앱: chinese_universe(zh). 이식 세부 규격은 `zh/docs/PORTING_GUIDE_2026-09.md` 참고.
> 작성: 2026-09-05 (Claude Code 세션). 이후 변경은 git log 참고.

## 변경 이력
- `1948da0` (2026-09-02) 한글독음 전역 토글 통합 + 외움 체크

## 변경 내용
### 독음 토글 → 전역 영구 설정으로 통합
- 기존에 챗(`chat_screen.dart`)·씬 플래시카드(`scene_flashcard_screen.dart`)에 각자 있던 `_showRead` 상태를 `AppPrefs.showRead`(ValueNotifier, SharedPreferences `show_ko_reading`)로 통합 — 한 화면에서 끄면 전 화면 동기화.
- `dialogue_flashcard_screen.dart`에 독음 토글 칩 신설(이전엔 없었음). 카드 뒷면 `[독음]`이 토글에 연동.
- `core/app_prefs.dart`에 `showRead`/`toggleShowRead()` 추가, `load()`에서 복원.

### 외움 체크
- `core/memorized_store.dart` 신설. 씬 플래시카드 하단 컨트롤에 체크 버튼(◯/✓) 추가 — 원문(`vi`) 키로 영구 저장.

## 건드리지 않은 것
- 작업 전부터 있던 미커밋 변경(런처 아이콘 PNG·AndroidManifest) — 사용자 작업분이라 커밋하지 않음.
- 독음 데이터 자체(`read` 필드)는 그대로. 외우기 모드(가림)는 미적용 — 이 앱의 플래시카드 자체가 이미 앞/뒤 가림 구조라 중복.
