# 그리스어앱(el) HANDOFF — 2026-12-10 세션 닫음(uk 전달, 사용자 지시). 같은 날 다시 열어 빠진 것 고치고(빌드 13), 영어 네 곳 확인(빌드 14) 뒤 다시 닫음

지난 기록(12-03~12-10 날짜별)은 `docs/HANDOFF_log_20261203-10.md`. 다시 열기 `~/logs/rc/start_el_lab.sh`.

## 지금 상태
- **최종 빌드 14** (커밋 bf9ab707) — Zealot 「그리스어유니버스」 https://apps.talkverse.uk/3CRLK/1328 (PC 백업은 PC 이전 중이라 미룸 — NOTICES 12-10 14:05; PC 에 있는 것은 빌드 13) · PC 백업 `D:\OneDrive\app project\greek_universe\greek_universe-latest.apk` · `~/talkverse/BUILD_DONE.tsv` 기록. pubspec 의 빌드 번호(+3)는 쓰지 않고 `--build-number=<N>` 으로 준다 → 다음은 **15**.
- **화면 리뷰 통과**(uk, 12-08~10). 확인 컷 34장 `~/talkverse/READY/shots/el/`(README 의 1~3차 확인), `READY/el.md`.
- **내용**: 회화 L1 20편(무료 앞 10편) · L2 23편(무료 앞 5편) · 언어감각 S1~S10(무료 S1~S5) · 절벽 단어 L0~L3 1,518위 · 글자와 발음. L3 는 쓰지 않음(사용자).
- **서버 원고**: 뜻풀이 번역 21개 언어 `auth.talkverse.uk/art/script/el/i18n_content/<코드>.json`(3,784줄, 12-08 23:07 올림, en ETag 4d51ee4f…). 화면 문구는 앱 묶음(`assets/data/i18n/`). 커리큘럼은 앱 묶음 rev 2(서버 커리큘럼 안 건드림). TR_DONE `el 11`.
- 이름 규칙: 언어감각 = **S1~S10**(VI_STANDARD §2), 커리큘럼만 「단계」. 학습자 = {name}(Alex/Stella, 한국어 화면은 알렉스/스텔라 + 끝소리에 맞춘 조사 — `AppPrefs.fill`).

## 12-10 다시 열어 한 것(빌드 13)
- 로그인 화면(`account_login_screen.dart`) 아래 동의 문구 + 이용약관·개인정보처리방침 링크(`LegalLinks(lead:)`, 21개 언어 — 다른 언어 앱의 같은 번역을 가져옴). 확인 컷 24.
- 이용권 창: 열 때 상품을 못 받았으면 받기 시작, 받는 중이면 같은 받기를 기다림, 10초 제한(`Purchase.reloadProducts`).
- 화면 언어를 바꿔 앱이 다시 그려질 때 그림 내려받기 화면이 또 뜨던 것(`SyncScreen.passed`).
- 번역 누락 점검: 문법·언어감각·글자 설명은 21개 언어 모두 있음(서버에는 원고가 없어 앱 묶음을 씀). 빠졌던 13문구(절벽 단어 「제외」와 이유 5개 — `word_freq_screen.dart` 끝 `_excludeReasons` 에 적어 뽑히게 함, 「예: Alex」, 맞춤 회화 예시 6개)를 Sonnet 으로 옮김. 화면 문구 중 번역 없는 15개는 코드 속 정규식·조사 낱말(화면에 안 나옴). freq_el 2,501위 뒤 뜻 446개는 열 수 없는 자판 연습에서만 쓰여 그대로.

## 12-10 영어 네 곳 확인(빌드 14, READY/EN_SCREEN_CHECK.md)
- 테스트 `integration_test/en_check_test.dart`(컷마다 화면 한글을 `HANGUL:` 로 찍음) → 컷 `READY/shots/el/en_check/`. 그리스어앱에 어근·접사 사전과 커리큘럼 화면은 없음.
- 고친 것: 언어감각 외울 대화의 뜻 줄을 문장째 번역한 뒤 색 조각으로(`markedSpans(UiLang.tr(ko))`), 영어 틀의 「1 episodes」「every 1 month」(`ui_lang.dart` `_enCount`), 글자 화면 단계 칩 「Level 1·2」→ 각 언어의 「Stage N」(뜻풀이 원고 332·334줄, 서버에 다시 올림).
- **멈춘 것(uk 12-10 18:50 「토큰 아끼기 — 찾은 것만 고치고 빌드 한 번」)**: 고친 뒤 다시 찍지 않음. 남은 것 — 언어감각 영상에 한국어 자막이 박혀 있음 → 영어 화면 영상 아래 「The video is in Korean」 한 줄(새 문구라 21개 언어 번역 필요, 사용자 결정 전 임시안), 「한국어와 다른 곳만 잠깐」 칸 제목은 영어에서 이미 「what differs from your language」 식으로 나옴(내용은 그대로). 다른 화면 언어(20개)의 같은 칸은 보지 않음.

## 남은 작은 것
- **iOS(사용자)**: App Store Connect 에 앱 레코드 만들기(이름 그리스어 유니버스 · 한국어 · 번들 ID `com.talkverse.el` · SKU 예 `greek-universe`). 그 뒤 `bash tools/ios_release.sh --build <N>` → TestFlight. 서명 export 는 이미 됨. 실행 화면 그림이 Flutter 기본값.
- **L2 7편**(14·20·23·27~30) Gemini 검수 — M4 9268 크롬 구글 로그인(사용자) 뒤. 보내기·반영 순서는 지난 기록 12-03 20:10 항목.
- 뜻풀이 동음이의어 다시 옮긴 19줄 가운데 my·lo·km 은 사람 확인 안 됨.
- vi 자료를 전제한 단위 시험 다수 실패(정리 안 함). de·es·ms 뜻풀이에 화면에 안 나오는 개발 기록 줄 3~4개 빈칸.
- 사용자 결정 대기: 공개 저장소 옛 커밋의 `data/train/` 기록 지우기, GitHub Actions 끄기.

## 다시 열면 할 일
1. `~/talkverse/CHANGES.md`·`NOTICES.md`(12-10 이후)·`VI_STANDARD.md` 를 읽고 el 에 해당하는 것부터.
2. 빌드 전 `df -h /System/Volumes/Data`(30GB 미만이면 자기 산출물 정리) → `flutter pub get` → `flutter build apk --release --build-number=15` → `bash tools/zealot_push.sh "<한 줄>"` → BUILD_DONE 한 줄 → PC 백업(scp) → `flutter clean`.
3. 화면 문구를 바꾸면 `python3 tools/i18n/extract_ui.py` → 빠진 키 21개 언어 번역(`data/i18n/tr/<코드>.json`) → `pack_ui.py`. `trf('…{0}…')` 는 번역이 안 붙으니 `UiLang.tr('…$변수…')` 로.
4. 화면 찍기는 한 스크립트로: `wait_turn.sh el` → 지우고 새로 깔기 → `python3 tools/pane_shots.py F31F852B-262C-4F8C-9AF6-801243D48582 <폴더> integration_test/review_shots_test.dart`(약 4분, 25분 제한) → 시뮬레이터 끄기(잠금 주인이 el 일 때만) → `wait_turn.sh el done`.

## 운영 사실(바뀌지 않는 것)
- applicationId·번들 ID `com.talkverse.el`, 표시 이름 「그리스어 유니버스」/Greek Universe, Zealot 이름 「그리스어유니버스」.
- 서명: M6 `~/.android/debug.keystore`(Doppler `ANDROID_DEBUG_KEYSTORE_B64`, SHA-1 7208…e7bb). 새 키를 만들지 않는다.
- GitHub `talkverselab/talkverse-el`(공개) — `data/train/` 은 올리지 않는다, `written_by` 는 M6 tsv 에만.
- 출시국 43개국 `~/talkverse/LAUNCH_COUNTRIES.md`, 첫 출시 한국만. 그리스는 출시국 아님.
- 회화 방식: Claude 밑글이 본문 → Gemini 검수 → 앱. 여자 학습자판의 연인은 다른 여성 「다나이」.
