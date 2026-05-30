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
