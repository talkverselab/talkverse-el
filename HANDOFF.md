# 그리스어앱(el) HANDOFF

_2026-12-03 시작. 사용자 지시 「베트남어 최신 빌드 가져와서 빌드하세요」로 베트남어앱(vi) 7690f90 을 통째로 복사해 이름만 바꿨다. **앱 안 내용(회화·단어·언어감각 등)은 아직 전부 베트남어다.**_

## 운영 사실
- 이름: Android applicationId `com.talkverse.el`(namespace·Kotlin 패키지는 vi 것 그대로) · iOS 번들 ID `com.talkverse.el` · 표시 이름 「그리스어 유니버스」 / Greek Universe.
- Zealot 앱 이름 **「그리스어유니버스」** — 빌드 1: https://apps.talkverse.uk/3CRLK/887
- 서명: `android/key.properties` 없음 → M6 `~/.android/debug.keystore`(Doppler `ANDROID_DEBUG_KEYSTORE_B64`)로 서명. 새 키를 만들지 않았다.
- 빌드: `flutter build apk --release --build-number=<N>` → `~/bin/zealot-upload build/app/outputs/flutter-apk/app-release.apk "그리스어유니버스" -c "<한 줄>"`.
- git: 로컬 저장소만 있다(원격 없음). GitHub `talkverselab/talkverse-el` 은 아직 없다 — 만들지는 사용자가 정한다. 앱 안 업데이트 확인은 그 주소를 보게 바꿔 두었다(지금은 없는 주소라 조용히 실패).
- Gemini 크롬: M4 9268 `~/chrome-gemini-el`(이 세션 전용, 구글 로그인은 사용자가 직접). 작업이 끝나면 직접 끈다.

## 정해진 것
- 소수언어 범위(2026-12-03): 절벽 낱말 약 1,500 · 회화 150편 · L3 까지 · 내용 검수에 Gemini.
- 회화: 섀도잉 책 기준 새 프롬프트 → Gemini 에 한 편씩(NOTICES 65497f6c).
- **출시국 43개국 — ~/talkverse/LAUNCH_COUNTRIES.md**. 그리스는 출시국이 아니다(가르치는 언어와 별개). 첫 출시는 한국 1개국, 스토어 설명문·등록 문서의 나라는 이 목록 그대로.

## 아직 vi 것 그대로인 것(그리스어로 바꿀 일)
- 회화·단어·언어감각·L0·OPI 등 모든 내용, 서버 원고 언어 코드(`vi`), 그림 매니페스트 경로, 로그인 client_id·딥링크, 통합 앱 패키지 이름(`vietnamese_universe`), 아이콘.
