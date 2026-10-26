# 베트남어유니버스

> 베트남어 학습 앱 (한국 화자용)
> 2026-05-17 시작 · Flutter · git local-only
> 기술명: vi_app · 디렉토리: D:/OneDrive/talkverse/vi/

---

## 한 줄 정리

한국 화자 → 베트남어. **Flutter** 단일 앱. **git local-only**.

---

## 폴더 구조

```
vi/
├── .git/                    ← local only (push 안 함)
├── app/                     ← Flutter 앱 (flutter create 완료)
│   ├── lib/                   Dart 소스
│   ├── android/
│   ├── assets/
│   │   ├── audio/             dialogue mp3
│   │   ├── data/              JSON (L1-L3, wordsets, annotations)
│   │   ├── fonts/
│   │   └── images/
│   ├── test/
│   └── pubspec.yaml
│
├── content/                 ← 학습 콘텐츠 SOT (앱이 참조)
│   ├── north/
│   │   └── dialogues/         L1-L3 json (text only)
│   ├── south/
│   │   ├── dialogues/         L1-L3 json
│   │   └── audio/             ElevenLabs turbo_v2_5 합성 mp3
│   │       ├── south_male/
│   │       └── south_female/
│   ├── wordsets/              words_base / delta / chat_additions
│   └── annotations/           빨간펜 annotation JSON
│
├── db/                      ← 분석 자료 / 옛 데이터 보존
│   ├── corpus/                freq_5k.txt, freq_50k.txt
│   ├── scripts/               분석·합성 .py
│   ├── notes/                 particles.md, honorifics.md, REPORT_*.md
│   └── legacy/                옛 자료 (archive)
│
├── .gitignore
└── README.md

# 메모는 별도 폴더
# D:/OneDrive/memo/vi/   ← ADR + 결정 + 작업 로그
```

---

## 원칙

### 1. git local-only
- `git init` 후 local commit 만. push X.
- 백업 = OneDrive sync.

### 2. 차별화
- "영어 우회 X" — 영어 통하는 phrase 안 가르침
- 한국 화자 한정 — 번역·예시 모두 한국어 기반
- 데이팅 narrative (L1) / 카오스 채팅 (L2) / 사랑 (L3)

### 3. 방언 = north/south split 유지
- 음성 합성 = south 만 (ElevenLabs turbo_v2_5)
- north 는 text 만 제공

---

## Stack

| | |
|---|---|
| Framework | Flutter 3.41+ |
| Language | Dart 3.11+ |
| State | Riverpod (예정) |
| Audio | just_audio |
| Storage | shared_preferences |
| Routing | go_router (예정) |
| Targets | Android 우선 |

---

## 다음 단계

- `git init` (local)
- Phase A cherry-pick: L1.json + south audio + words_base.json + particles.md
- M1 MVP 화면: conversation_200 (200 turn) + 오디오 토글
- M2: 빨간펜 (AnnotatedText 재구현)
- M3: L2/L3 + 검수 cycle

자세: `D:/OneDrive/memo/vi/decisions/`

---

_갱신: 2026-05-17_

## 배포 · 앱 업데이트 (2026-09-10 통일)

- **리포 이름**: `talkverselab/talkverse-vi` (이전 `talkverse-vi` — GitHub 리다이렉트되지만 remote를 새 이름으로 바꿔 두세요)
  ```
  git remote set-url origin https://github.com/talkverselab/talkverse-vi.git
  ```
- **푸시하면 자동 배포**: master 푸시 → GitHub Actions가 서명된 APK와 `latest.json`을 `latest` 릴리스에 올립니다.
  `**.md`만 바꾼 푸시는 빌드하지 않습니다.
- **폰에서 업데이트**: 앱의 설정(프로필) 화면 → **「앱 업데이트」** → 최신 빌드 확인 → 내려받아 설치.
  케이블·adb 없이 갱신됩니다. 첫 설치 때 한 번 「출처를 알 수 없는 앱 설치」 허용이 필요합니다.
- **빌드 번호**는 CI 실행 번호(`--build-number`)입니다. 로컬 `flutter build apk`로 만든 APK는
  pubspec의 작은 번호를 쓰므로 앱이 늘 "새 빌드 있음"으로 표시합니다 — 정상입니다.
- 관련 파일: `lib/services/update_service.dart`, `lib/screens/update_screen.dart`,
  `android/app/src/main/kotlin/**/MainActivity.kt`, `android/app/src/main/res/xml/file_paths.xml`,
  `.github/workflows/release.yml`
- 구현 안내서: https://github.com/talkverselab/talkverse-th/blob/master/docs/in-app-update-via-github.md
