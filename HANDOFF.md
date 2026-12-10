# 그리스어앱(el) HANDOFF — 2026-12-10 세션 닫음(uk 전달, 사용자 지시: 화면 리뷰가 끝난 세션은 일단 닫는다)

지난 기록(12-03~12-10 날짜별)은 `docs/HANDOFF_log_20261203-10.md`. 다시 열기 `~/logs/rc/start_el_lab.sh`.

## 지금 상태
- **최종 빌드 12** (커밋 9039f55a) — Zealot 「그리스어유니버스」 https://apps.talkverse.uk/3CRLK/1203 · PC 백업 `D:\OneDrive\app project\greek_universe\greek_universe-latest.apk` · `~/talkverse/BUILD_DONE.tsv` 기록. pubspec 의 빌드 번호(+3)는 쓰지 않고 `--build-number=<N>` 으로 준다 → 다음은 **13**.
- **화면 리뷰 통과**(uk, 12-08~10). 확인 컷 34장 `~/talkverse/READY/shots/el/`(README 의 1~3차 확인), `READY/el.md`.
- **내용**: 회화 L1 20편(무료 앞 10편) · L2 23편(무료 앞 5편) · 언어감각 S1~S10(무료 S1~S5) · 절벽 단어 L0~L3 1,518위 · 글자와 발음. L3 는 쓰지 않음(사용자).
- **서버 원고**: 뜻풀이 번역 21개 언어 `auth.talkverse.uk/art/script/el/i18n_content/<코드>.json`(3,784줄, 12-08 23:07 올림, en ETag 4d51ee4f…). 화면 문구는 앱 묶음(`assets/data/i18n/`). 커리큘럼은 앱 묶음 rev 2(서버 커리큘럼 안 건드림). TR_DONE `el 11`.
- 이름 규칙: 언어감각 = **S1~S10**(VI_STANDARD §2), 커리큘럼만 「단계」. 학습자 = {name}(Alex/Stella, 한국어 화면은 알렉스/스텔라 + 끝소리에 맞춘 조사 — `AppPrefs.fill`).

## 남은 작은 것
- **iOS(사용자)**: App Store Connect 에 앱 레코드 만들기(이름 그리스어 유니버스 · 한국어 · 번들 ID `com.talkverse.el` · SKU 예 `greek-universe`). 그 뒤 `bash tools/ios_release.sh --build <N>` → TestFlight. 서명 export 는 이미 됨. 실행 화면 그림이 Flutter 기본값.
- **L2 7편**(14·20·23·27~30) Gemini 검수 — M4 9268 크롬 구글 로그인(사용자) 뒤. 보내기·반영 순서는 지난 기록 12-03 20:10 항목.
- 뜻풀이 동음이의어 다시 옮긴 19줄 가운데 my·lo·km 은 사람 확인 안 됨.
- vi 자료를 전제한 단위 시험 다수 실패(정리 안 함). de·es·ms 뜻풀이에 화면에 안 나오는 개발 기록 줄 3~4개 빈칸.
- 사용자 결정 대기: 공개 저장소 옛 커밋의 `data/train/` 기록 지우기, GitHub Actions 끄기.

## 다시 열면 할 일
1. `~/talkverse/CHANGES.md`·`NOTICES.md`(12-10 이후)·`VI_STANDARD.md` 를 읽고 el 에 해당하는 것부터.
2. 빌드 전 `df -h /System/Volumes/Data`(30GB 미만이면 자기 산출물 정리) → `flutter pub get` → `flutter build apk --release --build-number=13` → `bash tools/zealot_push.sh "<한 줄>"` → BUILD_DONE 한 줄 → PC 백업(scp) → `flutter clean`.
3. 화면 문구를 바꾸면 `python3 tools/i18n/extract_ui.py` → 빠진 키 21개 언어 번역(`data/i18n/tr/<코드>.json`) → `pack_ui.py`. `trf('…{0}…')` 는 번역이 안 붙으니 `UiLang.tr('…$변수…')` 로.
4. 화면 찍기는 한 스크립트로: `wait_turn.sh el` → 지우고 새로 깔기 → `python3 tools/pane_shots.py F31F852B-262C-4F8C-9AF6-801243D48582 <폴더> integration_test/review_shots_test.dart`(약 4분, 25분 제한) → 시뮬레이터 끄기(잠금 주인이 el 일 때만) → `wait_turn.sh el done`.

## 운영 사실(바뀌지 않는 것)
- applicationId·번들 ID `com.talkverse.el`, 표시 이름 「그리스어 유니버스」/Greek Universe, Zealot 이름 「그리스어유니버스」.
- 서명: M6 `~/.android/debug.keystore`(Doppler `ANDROID_DEBUG_KEYSTORE_B64`, SHA-1 7208…e7bb). 새 키를 만들지 않는다.
- GitHub `talkverselab/talkverse-el`(공개) — `data/train/` 은 올리지 않는다, `written_by` 는 M6 tsv 에만.
- 출시국 43개국 `~/talkverse/LAUNCH_COUNTRIES.md`, 첫 출시 한국만. 그리스는 출시국 아님.
- 회화 방식: Claude 밑글이 본문 → Gemini 검수 → 앱. 여자 학습자판의 연인은 다른 여성 「다나이」.
