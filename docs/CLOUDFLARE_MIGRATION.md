# Supabase → Cloudflare 이관 — 베트남어앱 조사

2026-10-26 작성. 지침 `~/cloudflare-migration/GUIDE.md`, 설계 `talkverse/th/docs/CLOUDFLARE_MIGRATION.md` §2. **아무것도 만들거나 지우지 않았다**(D1·R2·Worker 생성, 코드 변경 없음).

## 결론 — 앱은 Supabase 를 쓰지 않는다 (확인 2026-10-26)

- `lib/`·`pubspec.yaml`·`android/`·`ios/`·`tool/`·`tools/`·`scripts/`·CI 워크플로에 Supabase 주소·키·패키지가 없다(git 기록 전체에도 없음, 커밋 안 된 작업 트리에도 없음).
- 콘텐츠는 앱 안 자산(`assets/data/`·`assets/audio/`), 학습 기록은 기기 안, 앱 업데이트는 GitHub 릴리스.
- 로그인·계정·구독·동기화 기능 없음 → `talkverse-accounts`·`talkverse-auth`·`talkverse-db` 로 옮길 것 없음.

## 공용 Supabase 안의 베트남어 행 (SELECT 만, 2026-10-26)

| 표 | `vi` 행 | 비고 |
|---|---|---|
| `public.items` (`language_code='vi'`) | 3,086 (sentence 1,566 · word 1,520, 약 0.8 MB) | 옛 공용 템플릿 시절 행. 지금 앱은 읽지 않는다 |
| `tv_course_answers` · `tv_course_progress` · `tv_dev_notes` (`app_lang='vi'`) | 0 · 0 · 0 | |
| 저장소 버킷 | 베트남어 파일 0 | |

→ Cloudflare 로 옮길 데이터 없음. `items` 의 `vi` 3,086행은 보관(내보내기)할지·삭제할지 사용자 결정 — 세션은 지우지 않는다.

## 앞으로
- 콘텐츠를 서버로 옮기거나 로그인·동기화를 붙일 때는 공용 규칙을 따른다: 학습 데이터 → `talkverse-db`(`lang='vi'`), 계정 → `talkverse-accounts` + `talkverse-auth`, 파일 → R2.
- 지금 할 일 없음. 대기: `items` vi 행 처리(사용자).
