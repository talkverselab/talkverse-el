# CLAUDE.md — talkverselab/talkverse-vi

이 폴더에서 작업하는 모든 세션이 먼저 읽는 규칙. **빌드·배포를 건드리기 전에 반드시 확인할 것.**

## 1. 서명 (가장 자주 사고 나는 곳)

이 앱은 GitHub 릴리스로 **앱 안에서 스스로 업데이트**한다.
폰에 이미 깔린 앱과 **서명 키가 같아야만** 덮어쓰기 설치가 된다.

### 쓰는 키 — 새로 만들지 말 것

- 폰에 깔린 앱과 같은 키: 로컬 `~/.android/debug.keystore`
  (alias `androiddebugkey`, store/key 비밀번호 `android`)
- SHA-1 `9C:C4:BC:93:26:38:BE:43:A3:98:2D:F2:0B:71:C4:75:02:88:47:6B`
- 같은 키가 리포 시크릿 **`ANDROID_DEBUG_KEYSTORE_BASE64`** 에 base64로 들어 있고, CI가 이걸 복원해 서명한다.
- 로컬에서 릴리스 빌드할 때도 같은 키를 쓴다. `android/key.properties`가 없으면 이렇게 만든다:

```bash
cp ~/.android/debug.keystore android/app/signing-key.jks
printf 'storePassword=android\nkeyPassword=android\nkeyAlias=androiddebugkey\nstoreFile=signing-key.jks\n' > android/key.properties
```

### 절대 하지 말 것

- **새 키스토어를 만들지 말 것.** 서명이 바뀌면 폰에서 앱을 지웠다 다시 깔아야 하고, **학습 기록이 전부 사라진다.**
- CI의 `Restore signing key` 단계를 지우거나, `build.gradle.kts`의 release 서명을
  `signingConfigs.getByName("debug")` 로 되돌리지 말 것.
  GitHub 러너는 빌드할 때마다 debug 키를 **새로 만들어** 서명이 매번 달라진다.
  (2026-09-10에 실제로 겪은 문제 — 17개 앱 설치가 전부 `INSTALL_FAILED_UPDATE_INCOMPATIBLE`로 실패했다.)
- `android/key.properties`, `android/app/signing-key.jks`를 커밋하지 말 것 (`.gitignore`에 있음).

### 설치가 실패하면

```
INSTALL_FAILED_UPDATE_INCOMPATIBLE: signatures do not match
```

→ 앱을 지우지 말고 **서명부터 확인**한다:

```bash
apksigner verify --print-certs <apk> | grep SHA-1   # 9cc4bc932638be43a3982df20b71c4750288476b 여야 한다
```

## 폰에 설치할 때 (PC에서 케이블로)

폰에 **듀얼 메신저 프로필(user 95)** 과 보안 폴더(user 150)가 있다. `adb install` 은 프로필을 지정하지 않으면
**모든 프로필에 설치**해서 앱 아이콘이 두 개(파란 말풍선 배지 달린 복제본)가 생긴다. 반드시 기본 프로필만 지정한다:

```bash
adb -s R3CY20HDN2K install --user 0 -r <apk>
```

(2026-09-11에 24개 앱이 전부 두 개씩 깔려 있던 것을 정리함. 앱 안의 「앱 업데이트」로 설치하면 이 문제는 생기지 않는다.)

## 2. 배포 흐름

- `master`(또는 기본 브랜치) 푸시 → GitHub Actions(`.github/workflows/release.yml`)가
  서명된 APK와 `latest.json`을 `latest` 릴리스에 올린다.
- **빌드 번호 = 워크플로 실행 번호 + 100**(`release.yml` 의 `BUILD`, 2026-10-26 — 폰에 깔린 로컬 빌드 41 보다 커야 덮어 설치된다).
  앱은 자기 빌드 번호와 `latest.json`의 `build`를 견주어 새 빌드를 판단한다.
  로컬 `flutter build apk`로 만든 APK는 pubspec의 작은 번호를 써서 앱이 늘 "새 빌드 있음"으로 보인다 — 정상.
- `**.md`만 고친 푸시는 빌드하지 않는다(`paths-ignore`). 헛된 업데이트 알림 방지.
- **폰 업데이트**: 앱 → 설정(프로필) 화면 → **「앱 업데이트」** → 내려받아 설치. 케이블·adb 불필요.
  첫 설치 때 「출처를 알 수 없는 앱 설치」 허용이 한 번 필요하다(안드로이드 강제).

관련 파일: `lib/services/update_service.dart`, `lib/screens/update_screen.dart`,
`android/app/src/main/kotlin/**/MainActivity.kt`(설치 메서드 채널),
`android/app/src/main/res/xml/file_paths.xml`, `.github/workflows/release.yml`

구현 안내서: https://github.com/talkverselab/talkverse-th/blob/master/docs/in-app-update-via-github.md

## 3. 리포

- 이름은 **`talkverselab/talkverse-<언어코드>`** 로 통일(2026-09-10). 옛 이름(`vi-universe` 등)은 리다이렉트되지만
  remote는 새 이름으로 바꿔 둘 것: `git remote set-url origin https://github.com/talkverselab/talkverse-vi.git`
- **공개(PUBLIC) 저장소**다. 앱이 토큰 없이 APK를 받으려면 공개여야 한다.
- 다운로드 허브: https://github.com/talkverselab/talkverse-releases

## 4. 공개 저장소라서 지킬 것

- **출처를 드러내지 말 것.** 자막·말뭉치 제공처 이름(스트리밍 서비스, 공개 자막 데이터셋 등), 책 이름·쪽수,
  드라마·영화 제목을 코드·에셋·문서·파일명·화면 문구 어디에도 남기지 않는다.
- 저작권 있는 원문(자막 대본, 원서 전사)을 리포에 넣지 않는다. 단어·빈도 통계만 쓰고 문장은 자체 제작한다.
- 새 파일을 추가할 때 위 두 가지를 먼저 확인할 것. 한 번 공개 커밋되면 히스토리에 남는다.

## 5. Zealot (무선 설치, https://apps.talkverse.uk)

- **Zealot 앱이름: 베트남어유니버스** (2026-10-11 정함 — 바꾸면 Zealot 에 다른 앱이 새로 생기므로 그대로 둔다.)
- **폰에 보이는 앱 이름**(2026-11-03 사용자 지시 "한국에서는 베트남어 유니버스"): 한국어 기기 = 「베트남어 유니버스」, 그 외 = 「Vietnamese Universe」. 안드로이드 `res/values(-ko)/strings.xml` `app_name`, iOS `ios/Runner/{ko,en}.lproj/InfoPlist.strings` `CFBundleDisplayName`.
- 올리기: `bash tools/zealot_push.sh ["변경 내용 한 줄"]` — 가장 최근 release APK(`build/app/outputs/flutter-apk/`)를 올린다.
  빌드는 하지 않고, 변경 내용을 안 주면 최근 커밋 제목을 쓴다. 서명 SHA-1 이 §1 값과 다르면 올리지 않는다.
- **덮어 설치 조건 상태(2026-10-11 확인)**: 서명 = `android/key.properties` → `android/app/signing-key.jks`, SHA-1 `9C:C4:…:47:6B` 로 §1 과 일치(정상).
  버전 = CI 빌드 번호(실행 번호 + 100, 101 부터). 로컬 빌드로 올릴 땐 `--build-number` 를 마지막 CI 번호보다 크게.
- 2026-10-26 부터 Zealot 업로드는 CI APK(`gh release download latest`)로 한다 — M6 로컬 Flutter 빌드가 멈춰 있어서.
- ⚠ **이 맥미니의 `~/.android/debug.keystore` 는 다른 키다**(SHA-1 `BE:B3:…:0B:81`). §1 의 `cp ~/.android/debug.keystore …` 를
  이 맥에서 실행하면 서명이 바뀐다 — 이미 있는 `android/app/signing-key.jks` 를 덮어쓰지 말 것.

## 6. 회화(다이얼로그) — 공통 원칙 + 베트남어 특이점

- **공통 원칙(2026-11-02 확정)**: https://talkverse.uk/talkverse/dialogue-rules/ — 레벨·턴 수·반전·수위·검수는 여기를 따른다. 절벽 기준표 https://talkverse.uk/cliff/18/
- 아이콘·로고는 talkverse.uk 세션 담당 — 직접 고치지 말고 그 세션에 요청(2026-11-02).
- 아래는 베트남어만의 규칙이다.

**기본 변이 = 남부(호치민) 구어.** 남부형 우선(vậy·nha·hông·thiệt·qua), 북부색 종결사(nhé·nhỉ·thế·đấy·cơ)는 쓰지 않는다.
음성: 회화 생성 음성은 남부 = **vbee**(`tools/tts/vbee_make.py` → `pack.py --upload`, 묶음 실행 `~/tts_work/vi/vbee_all.sh`. 2026-11-23 df1c4ad 에 126편을 vbee 로 다시 올림 — 그 전 VieNeu 는 안 씀. 남자 목소리 하나·여자 목소리 하나뿐이라 같은 성별 두 화자는 목소리가 같다. 사용자 11-25 「지금 만들지 마, 나중에 한 번에」), 북부 = MOSS(`tools/tts/run_all.py --lang vin`). 옛 문장 음성은 vbee(`sg_male_minhhoang` / `sg_female_thaotrinh`, 키 Doppler `VBEE_TOKEN`·`VBEE_APP_ID`). 북부판 대사는 별도 파일로 둔다.

**한글 독음(`read`)**: 줄마다 필수. 단어 단위로 공백을 맞춰 적고(vi 단어 수 = read 토큰 수), 남부 발음으로 적는다.
`tool/viet_read_south.py` 가 북부식 초성을 남부식으로 고친다:
| 철자 | 북부식 | 남부식(이 앱) | 예 |
|---|---|---|---|
| r | ㅈ | ㄹ | rồi 로이 |
| d, gi | ㅈ·ㄷ | ㅇ(y 활음) | dạ 야, giờ 여 |
| v | ㅂ | ㅂ(유지) | vậy 버이 |
성조는 표기하지 않는다. R2 데이팅 챗(`vi_r2_dialogues.json`)은 `read` 가 비어 있어 보강해야 한다.

**턴 길이(음절 = 띄어쓴 단위)**: R1 한 턴 3~12음절, 한 단어 응답 금지(단 「Ăn đi!」 같은 종결사 결합형은 허용). R2 이상 한 턴 최대 2문장.

**성별판(학습자 성별)**: 베트남어는 성별 대신 **호칭(xưng hô)으로 말이 바뀐다.** 기본판은 남성 학습자 A = `anh`(자칭), 상대 B = `em`.
여성 학습자판은 상대와의 나이 관계에 따라 A 의 자칭·호칭만 규칙으로 바꾼다: 상대가 손위 남성이면 A `em` ↔ B `anh`, 손위 여성이면 A `em` ↔ B `chị`, A 가 손위면 A `chị` ↔ B `em`.
문장 나머지는 그대로 두고, 한국어 뜻은 관계에 맞춰 존댓말·반말을 다시 맞춘다. 호칭 치환 프리셋은 `tool/expand_address.py` 의 5종(peer·to_anh·to_chi·as_anh·as_chi)을 쓴다.

**남녀 두 벌(2026-11-07 사용자 결정, 아래 11-04 자동 치환보다 우선)**: 한 편에 같은 장면·반전으로 남자판·여자판 대사를 따로 쓴다(`tl`·`tl_f`). 두 판 다 Grok·Gemini 를 거친다. 친구 `ông(` 편의 B 는 남자 학습자판 남자, 여자 학습자판 여자(`bà`).

**R1 회화 여자판(2026-11-04 사용자 결정 "호칭만 자동 치환" + "연애편 B 를 남자 캐릭터로")**: `python3 tools/make_female_vi.py` 가 턴마다 `tl_f`·`rd_f`(·`ko_f`)를 남자판과 다를 때만 넣는다 — 점원·직원·심사관 편은 A 를 가리키는 anh→chị(제3자 anh chủ 제외), 남부 친구 ông→bà, 연애편 4개(cafe_s3·s4, park_s1·s3)는 anh↔em 맞바꿈 + B = 남자 주인공(`speakers_f`·`scene_f`·`b_gender_f`). 성별이 드러나는 낱말·손질 줄은 `data/female/overrides.json`. 대사를 고치면 이 도구 → `tools/add_lemmas_vi.py`(lemmas_f) → `tools/add_emoji_vi.py`(어조사 이모지) 순으로 다시 돌린다. 앱은 학습자가 여자면 `*_f` 를 먼저 쓰고, 목소리는 A = 학습자 성별·B = `b_gender(_f)`.

---

## ⚠ 이 리포만의 미결 사항 (2026-09-11)

다른 세션이 **아이콘·브랜딩 개편 작업 중**이라 커밋하지 않은 파일이 694개(미추적 639 · 수정 55) 있습니다.
그 작업을 덮어쓰지 않으려고 **앱 업데이트 기능을 적용만 해 두고 커밋·푸시하지 않았습니다.**

### 적용돼 있지만 커밋 안 된 것
- `lib/services/update_service.dart`, `lib/screens/update_screen.dart` (새 파일)
- `lib/screens/home_shell_screen.dart` 「나」 탭 첫 줄에 `const UpdateEntryTile(),`
- `android/app/src/main/kotlin/**/MainActivity.kt` 설치 메서드 채널
- `android/app/src/main/AndroidManifest.xml` 권한 2개 + FileProvider
- `android/app/src/main/res/xml/file_paths.xml` (새 파일)
- `android/app/build.gradle.kts` key.properties 기반 서명 설정
- `pubspec.yaml` `package_info_plus` 추가, `.gitignore` 서명 키 제외
- `.github/workflows/release.yml` (새 파일), 이 `CLAUDE.md`

### 마무리하려면
1. 진행 중인 브랜딩 작업을 먼저 커밋한다.
2. 위 파일들을 커밋·푸시하면 CI가 APK를 만든다.
3. **리포를 공개로 바꾸기 전에** `corpus/` 를 반드시 정리한다 — 작품 제목이 파일명에 그대로 드러난
   대본 텍스트 180개가 추적되고 있고, git 이력에도 남아 있다. 이력까지 지우려면 `git filter-repo` 가 필요하다.
   정리 전에는 공개로 바꾸지 말 것. (공개가 아니면 앱이 APK를 받을 수 없어 업데이트 기능도 동작하지 않는다)

### 2026-09-11 말뭉치 원문 삭제 · git 이력 재작성

대본 원문 73편(작품 제목이 파일명에 드러남)을 삭제하고 `corpus/` 를 추적에서 뺐습니다.
그다음 **`git filter-repo` 로 git 이력에서도 `corpus/` 를 통째로 제거하고 강제 푸시**했습니다.

이 리포를 이미 클론해 두고 작업 중이었다면 **로컬 브랜치가 원격과 갈라집니다.**
작업 중인 파일을 지키면서 맞추려면 `--hard` 가 아니라 **`--soft`** 를 쓰세요:

```bash
git fetch origin
git reset --soft origin/main   # 워킹트리·수정분 그대로, HEAD만 새 이력으로
git status                     # 내 변경분이 그대로 있는지 확인
```

`git reset --hard` 를 쓰면 커밋하지 않은 수정분이 사라집니다. 쓰지 마세요.
`corpus/` 폴더는 로컬 디스크에 그대로 있고(대본 원문 73편만 삭제됨) 이제 `.gitignore` 대상입니다.
