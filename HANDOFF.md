# 그리스어앱(el) HANDOFF

_2026-12-03 시작. 사용자 지시 「베트남어 최신 빌드 가져와서 빌드하세요」로 베트남어앱(vi) 7690f90 을 통째로 복사해 이름만 바꿨다. **앱 안 내용(회화·단어·언어감각 등)은 아직 전부 베트남어다.**_

## 운영 사실
- 이름: Android applicationId `com.talkverse.el`(namespace·Kotlin 패키지는 vi 것 그대로) · iOS 번들 ID `com.talkverse.el` · 표시 이름 「그리스어 유니버스」 / Greek Universe.
- Zealot 앱 이름 **「그리스어유니버스」** — 빌드 1(베트남어 내용): https://apps.talkverse.uk/3CRLK/887 · 빌드 2(그리스어 내용, 12-03): https://apps.talkverse.uk/3CRLK/890 · PC 백업 `D:\OneDrive\app project\greek_universe\greek_universe-latest.apk`
- 서명: `android/key.properties` 없음 → M6 `~/.android/debug.keystore`(Doppler `ANDROID_DEBUG_KEYSTORE_B64`)로 서명. 새 키를 만들지 않았다.
- 빌드: `flutter build apk --release --build-number=<N>` → `~/bin/zealot-upload build/app/outputs/flutter-apk/app-release.apk "그리스어유니버스" -c "<한 줄>"`.
- git: 원격 `origin` = GitHub `talkverselab/talkverse-el`(12-03 만듦, 같은 날 사용자 「공개로 해」로 공개). 앱 안 업데이트 확인은 그 주소를 보게 바꿔 두었다(릴리스를 아직 올리지 않아 조용히 실패).
- Gemini 크롬: M4 9268 `~/chrome-gemini-el`(이 세션 전용, 구글 로그인은 사용자가 직접). 작업이 끝나면 직접 끈다.

## 정해진 것
- 소수언어 범위(2026-12-03): 절벽 낱말 약 1,500 · 회화 150편 · L3 까지 · 내용 검수에 Gemini.
- 회화: 섀도잉 책 기준 새 프롬프트 → Gemini 에 한 편씩(NOTICES 65497f6c).
- **출시국 43개국 — ~/talkverse/LAUNCH_COUNTRIES.md**. 그리스는 출시국이 아니다(가르치는 언어와 별개). 첫 출시는 한국 1개국, 스토어 설명문·등록 문서의 나라는 이 목록 그대로.

## 아직 vi 것 그대로인 것(그리스어로 바꿀 일)
- 회화·단어·언어감각·L0·OPI 등 모든 내용, 서버 원고 언어 코드(`vi`), 그림 매니페스트 경로, 로그인 client_id·딥링크, 통합 앱 패키지 이름(`vietnamese_universe`), 아이콘.

## 2026-12-03 절벽구간 확정
- 사용자 확정: 상위 2,500 원형 안 — L0 1~41 · L1 ~253 (L0A·L0B 구분 없음, 12-03 전 세션 통합) · L2 ~824 · L3 ~1,518위, 1,519위부터 학습범위 밖(학습 낱말 1,471). 근거·방법 `docs/CLIFF_EL.md`.
- 진행률 페이지 「그리스어 절벽구간과 진행률」 https://claude.ai/artifact/QzRQKfNv1MgypjKbD8uHUQ (slug c2469f55-7480-4727-8241-86f91a1ec105) — `python3 tools/review/progress_el.py <출력.html>` 로 만들고 publish_files 로 올린다.
- 회화 방식: Claude 밑글 → GB10 젬마(uk 「젬마 시작」 뒤, 소수언어 차례) → 젬마 변형을 Claude 가 고쳐 확정(줄마다 출처) → Gemini 검수(M4 크롬 9268 `~/chrome-gemini-el`) → 커밋. 절벽 커버율을 편마다 세고, 끝나면 진행률 페이지에 구간별 커버율 표.
- 글꼴은 Inter(그리스 문자 포함). 독음 κ π τ = ㄲ ㅃ ㄸ.
- 12-03 L1 밑글 20편(160줄) `data/newconv/draft/l1.txt`, 계획 `data/newconv/plan_l1.tsv`. 커버율 `~/corpus/el/venv/bin/python tools/newconv/coverage_el.py data/newconv/draft/l1.txt --ep --miss L1` → L0 95.1% · L1 81.0%(170/210). 이름은 `data/newconv/names.txt` 에 넣어 셈에서 뺀다.
- 젬마: `python3 tools/newconv/gemma_para_el.py data/newconv/draft/l1.txt` → `data/newconv/gemma/<id>.json`. **uk 「젬마 시작」 뒤에만** 돌리고, 다 받으면 uk 에 「젬마 끝」. 검토본은 `data/newconv/review/l1.txt`(줄 끝에 출처 gemma / gemma+claude / draft) → Gemini 검수 → 커밋.
- 12-03 vi 일주일 체크리스트(`~/talkverse/vi/docs/WEEK_CHECKLIST_20261203.md`) 확인: 1장 서버 갱신 11가지는 vi 7690f90 복사본이라 코드가 다 있음(서버 자리 `art/el`·`script/el`·`api/curriculum/el`·`video/el` — 12-03 기준 비어 있음). 빠져 있던 것: 원고 올리기 도구가 `script/vi` 를 가리킴 → `script/el` + `opi` 폴더 추가, 영상 올리기 `video/el`, Zealot 이름, iOS 번들 ID 주석. 그리스어에 없는 것(사용자 확인 대기): OPI·OPIc 메뉴, 부록(수능 어휘), 남자판·여자판, iOS 앱 레코드.
- 12-03 무료 범위(uk NOTICES 6ad76506, PAYWALL_SPEC §2 개정): 무료 = L0 전부 · L1 절반 · L2·L3 는 구간마다 다섯 편, 나머지 이용권. 언어감각 무료 S5 그대로. 회화를 앱에 넣을 때 vi 방식(편 자료 free 표시 → 서버 원고)으로 적용.
- 12-03 M6 디스크 부족(uk 요청): `flutter clean` 으로 build·.dart_tool 1.3GB 비움. 빌드는 여유 30GB 이상일 때만.
- 12-03 L1 20편 Gemini 검수 끝 → `data/newconv/review/l1.txt` 가 확정 후보(앱·서버·음성에는 아직 안 넣음, 사용자 리뷰 뒤). 다시 만들 때 순서: `review_build_el.py`(젬마 고르기) → `gemini_apply_el.py`(받은 Gemini 지적, 받지 않은 것은 REJECT 에 이유). 커버율 L0 95.1% · L1 75.2% · L2 8.6% · L3 2.2%. Gemini 는 M4 9268 자동 모드(`GEMINI_AUTO=1 GEMINI_RAW=1 GEMINI_CDP_PORT=9268`, ssh -L 터널), 답에 총평(note)을 꼭 넣게 해야 짧은 답도 읽힘.
- 12-03 화면 언어 고르기(vi d0b2495 이식): 22개(ko + 20 + vi), 화면 문구 785개(문장 640 · 틀 145). 번역 원고 `data/i18n/tr/<코드>.json` → `python3 tools/i18n/pack_ui.py` → `assets/data/i18n/`. 새 문구가 생기면 `extract_ui.py` → 빠진 키만 번역. 한글 독음 예문 10개는 로마자(`data/i18n/romanized_el.json`). 빈 값은 개발용 기록 문구(틀 12)뿐. 남은 것: 서버 원고 올리기(script/el 아직 없음)·뜻풀이 번역(학습 자료가 아직 없어 뒤로)·빌드(디스크 30GB 미만이라 미룸). `test/keyboard_practice_test.dart` 3개는 vi 자료 전제라 이식 전부터 실패.
- 12-03 화면 열람 목록 `tool/usage_catalog.json` = `python3 tools/usage_catalog_el.py <빌드>` (언어감각 20쪽, 회화·L0 가 앱에 들어오면 다시 내고 uk 에 알림).
- 12-03 vi 복제 흔적 점검(uk 요청): Embed.code = el, 저장 키 접두 el_, 열람 기록·이용권 lang = el, 서버 주소(art/el · script/el · video/el · api/curriculum/el · api/script/el)는 모두 el 자리. **고친 것**: 상품 ID 가 `lang_vi_*` 였음 → `lang_el_*`(프로+OPI 상품은 뺌 — OPI 메뉴 없음). **막아 둔 것**: 음성 도구 `tools/tts/{pack,phrase_audio,ttslib}.py`·`tool/synth_*.py` 는 아직 audio/vi·D1 lang vi 에 쓰는 코드라 맨 앞에서 멈추게 함 — 그리스어 음성을 만들 때 el 자리로 고친 뒤 푼다.
- 12-03 젬마 바꿔쓰기 학습셋(NOTICES 172447bd): `python3 tools/newconv/train_export_el.py` → `data/train/paraphrase/el.jsonl` + `~/talkverse/train/paraphrase/` 복사. 회화를 다시 고르거나 Gemini 지적을 더 받으면 다시 돌린다. L2 부터는 젬마를 받을 때마다 돌린다.
- 12-03 저녁(vi 전달, 사용자 「다른 20개 언어로 바꾸는 빌드랑 DB파일 … 메뉴는 FABLE … 내용은 Sonnet 인데 나중에」): 뜻풀이 번역 도구를 옮김 — `tools/i18n/extract_content.py`(원본 `data/i18n/content_src/` 2,947문장: 문법 362 · 글자 331 · 절벽 낱말 2,249 · 기타 5) → 번역 원고 `data/i18n/content_tr/<코드>/` → `pack_content.py [--upload]`(서버 script/el/i18n_content, vi 자리로 가던 주소를 고침). **번역은 아직 안 함**(Sonnet 으로 나중에). 앱: 번역 언어에서는 한글 독음을 숨기고 뜻풀이가 없는 언어는 영어 뜻풀이로(vi 5286523). 화면 문구 가운데 그리스어앱 새 36개×20개 언어와 베트남어 한 벌은 Sonnet 이 옮긴 것 — Fable 로 다시 볼지는 사용자에게 물음.
- 12-03 밤 사용자 결정(선택 질문): ① **학습자 대사는 남자판·여자판을 따로 둔다**(vi 처럼 줄마다 `tl_f`·`rd_f`·`ko_f`). L1 20편은 성별 꼴이 없는 문장이라 한 벌 그대로 쓰고, **L2 부터** 성별이 갈리는 줄에 여자판을 쓴다(밑글 줄 형식에 여자판 칸 추가, 검수·음성도 두 판). ② L2 30편 밑글 지금 시작. ③ 화면 문구 가운데 Sonnet 이 옮긴 부분은 Fable 로 다시. ④ 디스크 18GB 여도 지금 빌드(끝나면 산출물 지움).
- 12-03 밤 L1 20편 앱 반영(uk 전달 「넘어가라고 해」): `~/corpus/el/venv/bin/python tools/newconv/app_build_el.py` → `assets/data/dialogues/south/R1/<주제>/l1_sh_NN.json` + index + 커리큘럼 1단계 편 목록(앱 묶음 rev 2 — 서버 커리큘럼은 안 건드림). 무료 = 1~10편. 글쓴이 표시 `written_by`(편 cg · 언어감각 c), 목록 `~/talkverse/train/written_by/el.tsv`. 시험 `test/new_dialogues_test.dart`. 다른 시험 30여 개는 vi 자료 전제라 이식 때부터 실패(정리 필요).
- 12-03 밤 사용자 선택(2차): OPI·OPIc 메뉴는 뺀 채로 둠 · 부록은 빼고 자판 연습만(지금 상태 그대로) · iOS 는 나중에 · L1 무료는 앞 10편.
- 12-03 밤 L2 밑글 30편 끝: `data/newconv/draft/l2.txt`(12턴 × 30편, 표현 90줄). 커버율(L1 20편 + L2 밑글) L0 100% · L1 100% · L2 67.7%(371/548) · L3 9.4%. 여자판은 `=F|그리스어|한국어` 줄(바로 앞줄의 여자 학습자판, 16줄) — 학습자 자신을 가리키는 꼴만 바꾸고 연인(엘레니)의 성별은 그대로 둠. **다음: uk 의 「젬마 시작」을 받으면 한 편씩 젬마 → 검토 → Gemini 검수.** 젬마·검토·앱 반영 도구(`review_build_el.py`·`app_build_el.py`)는 8턴·`=F` 없는 L1 형식만 읽으니 L2 를 넘기기 전에 `=F` 줄과 12턴을 읽도록 고쳐야 함.
- 12-03 밤 방식 바뀜(NOTICES 「젬마 바꿔쓰기를 그만둔다」): L2 부터는 **밑글이 곧 본문**(젬마 없음) → 한 번 더 읽고 → 검수 모델 검수 → 끝난 편은 사용자 검토를 기다리지 않고 앱으로. written_by 는 `c`.
- 12-03 밤 사용자(el 창) 「딴 여성으로 해줘」「여성 여성 데이트」: **여자 학습자판의 연인은 다른 여성 「다나이(Δανάη)」**. `data/newconv/draft/l2.txt` 4번째 줄 `#F-NAME` 지시줄 + 이름이 든 줄의 `=F` 줄. 앱 반영 도구가 장면·한국어의 엘레니를 다나이로 바꿔 `scene_f`·`ko_f` 에 넣는다(앱 모델은 `speakers_f` 를 아직 안 읽음 — 화자 이름을 화면에 쓰게 되면 읽게 고칠 것).
- L2 검수 준비됨: `tools/newconv/gemini_prompt_l2_el.py` → `data/newconv/gemini/l2_prompts/`(30편, 줄 번호 1~12 · 여자판 7F · 표현 E1~E3). 보내기 = 스크래치패드의 반복문(편마다 `gemini_send.py`, 결과 `data/newconv/gemini/l2_raw/<id>.txt`). **12-03 19:30 M4 9268 크롬이 구글 로그아웃 상태라 0편에서 멈춤 — 사용자 로그인 뒤 다시.** 검수 뒤: 받은 지적을 `data/newconv/review/l2.txt`(밑글과 같은 형식)로 확정 → `app_build_el.py`(L2 12턴·`=F`·무료 앞 5편·커리큘럼 2단계 지원하게 고침, L1 결과는 그대로) → 테스트 → 빌드 4.
- **12-03 밤 멈춤(uk 전달, 사용자 「언어세션에 지금 하던 작업 다 멈추고」)**: 뒤에서 도는 작업 없음. M4 9268 크롬·터널을 껐다. 멈춘 자리 = L2 30편 검수 0편(크롬 구글 로그아웃). 이어 할 때: 크롬 켜기 → 사용자 로그인 → 검수 → `data/newconv/review/l2.txt` 확정 → 앱 반영 → 빌드 4. 다음 지시가 올 때까지 새 작업·빌드·올리기를 시작하지 않는다.
- 12-03 밤 MOSS 는 며칠 뒤 한 번에: 만들 줄을 `~/talkverse/train/moss_pending/el.tsv` 에 표시만(도구 `tools/tts/moss_pending_el.py`, 지금 L1 240줄 — B 160줄 가운데 80 + 학습자 줄은 남·여 목소리 두 벌). L2 가 앱에 들어가면 다시 돌려 덧붙인다. 그리스어 MOSS 지원 여부는 아직 모름(nomoss 표시 안 함). 앱은 음성 파일이 없으면 기기 음성으로 읽는다.
- 12-03 밤 사용자(el 창) 「L3는 아직 안써도되겠네」: L3 는 쓰지 않고 둔다. 안 쓴 구간 낱말 보기 = `tools/newconv/miss_el.py`(L2 177 · L3 609 남음).
- **12-03 20:10 세션 닫음(허브 전달 사용자 지시). 다음 할 일**: ① L2 검수 답은 23편 받음(`data/newconv/gemini/l2_raw/`, 아직 반영 전). **14·20·23편은 답을 받았으나 정리하다 실수로 지움 → 27~30편과 함께 다시 보낼 것**(7편. M4 9268 크롬 켜고 로그인 확인 → 편마다 `GEMINI_RAW=1 GEMINI_AUTO=1 GEMINI_CDP_PORT=9268 /usr/bin/python3 tools/gemini_send.py data/newconv/gemini/l2_prompts/<id>.md data/newconv/gemini/l2_raw/<id>.txt`). ② 답을 읽고 받을 지적만 반영해 `data/newconv/review/l2.txt`(밑글과 같은 형식, `#F-NAME` 줄 포함)로 확정 → `~/corpus/el/venv/bin/python tools/newconv/app_build_el.py` → pubspec 빌드 번호 4 → `test/new_dialogues_test.dart` 를 L2(12턴·무료 5편)에 맞게 고쳐 통과 확인 → 빌드 → `bash tools/zealot_push.sh` → PC 백업 → `flutter clean`. ③ 끝나면 `~/talkverse/CONV_DONE.tsv`(el·50편) · `BUILD_DONE.tsv`(빌드 4) 한 줄씩, 진행률 페이지 맨 위 두 줄(`progress_el.py` 의 TOP_CONV·TOP_BUILD)을 고쳐 다시 올림, `tools/tts/moss_pending_el.py` 다시 돌림. ④ L3 는 쓰지 않음(사용자). 크롬·터널은 껐고 뒤에서 도는 작업 없음. 이 프로젝트 캐시(build·.dart_tool·android/.gradle)를 지웠으니 다음 빌드 전에 `flutter pub get`.
- 12-03 사용자 「git만들고 푸쉬」: GitHub `talkverselab/talkverse-el`(비공개) 를 만들고 main 을 올림. 앞으로 커밋 뒤 push.
- **12-04 새 작업 중지(uk 전달, 사용자 「지금 에이전트만 마무리하고 추가 작업은 중지.... 토큰 없음」). 다시 시작은 사용자가 말할 때.** 한 것: 공용 번역표 반영(`tools/i18n/apply_menu_el.py`, MENU_DONE.tsv), 뜻풀이 번역 **5/21 끝(en · ja · zh-Hant · th · id, 각 3,278문장, 검사 통과·커밋)** — 서버 올리기·빌드는 아직.
- 뜻풀이 남은 일: 16개(ms fil my km lo hi uz kk mn es pt de fr it nl vi) — Sonnet 에이전트 2개씩, 지침 `data/i18n/TRANSLATE_CONTENT_BRIEF.md`, 합치기 `tools/i18n/chunk_content_el.py merge <코드>`. L2 가 앱에 들어가면 `extract_content.py` → `chunk_content_el.py make`(새 원문만 뒤 묶음) → 모든 언어 추가분 번역(`extract_content.py` 의 `ko_f` 짝은 `tl_f` 로 잡도록 먼저 고칠 것). 다 되면 `pack_content.py --upload` → 빌드(번호 4) → Zealot → `~/talkverse/TR_DONE.tsv` 한 줄 → uk 알림.
- 번역 담당이 짚은 원문 문제(번역 전에 고치면 좋음): cliff 낱말 뜻이 괄호 예만 있는 것(μαστός 「(μάστορα 기술자)」, περιοδικός, θαυμαστός, κάρυ 등 — 기본형 추정 오류로 보임), `el_sounds.json` 의 개발용 설명 문장이 뜻풀이로 뽑힘, cliff 의 「이 구간은 임시 값입니다(사용자 확정 전)」 문구(구간은 확정됨 — 지울 것), 번역 언어용 글자 소리 설명이 앱의 `rd` 표시와 맞는지 화면 확인.
- 공개 저장소: `data/train/` 은 저장소에서 내렸지만 옛 커밋에 남아 있음(지우려면 기록 다시 쓰기 — 사용자 결정, uk 가 사용자에게 알림).
- **12-08 한 일**: 뜻풀이 번역 21개 언어 끝(각 3,765줄, 서버 올림, TR_DONE `el 5`). 빌드 6·7·8·9 → Zealot(빌드 9 = b3ed1204, https://apps.talkverse.uk/3CRLK/1157, BUILD_DONE 에 6·8·9 기록). 화면 34컷을 두 번 찍어 `~/talkverse/READY/shots/el/`(README.md 에 컷 설명, REVIEW.md 는 uk 리뷰). 찍으며 고친 것: 절벽 단어 목록이 안 열림(`conv_words_vi` 경로), 베트남어 인사말, 영어 화면에 남은 한국어(급 이름·묶음 이름·진도 줄·「탭해서 변경」·이용권 혜택 줄), 「Reference」 딱지 꺾임, 줄거리 `{name}`, 한국어 이름 뒤 조사(`AppPrefs.fill` — 「{name}이」→「알렉스가」), 그림 없는 편의 빈 그림 판, 맞춤 회화 예시(그리스 배경, 메뉴는 꺼져 있음).
- 화면 문구 주의: `trf('…{0}…')` 로 쓴 글은 틀(t)이 아니라 문장(s)으로 뽑혀 번역이 안 붙는다 → `Text`/`UiLang.tr` 안에서 Dart `$변수` 로 쓴다. 변수 둘을 이어 쓰면(`$a/$b · …`) 틀 키가 바뀌어 기존 번역과 어긋나니 먼저 한 변수로 묶는다.
- 시뮬레이터 화면 찍기: `~/talkverse/READY/shots/wait_turn.sh el`(뒤에서, 차례가 오면 「잡음: el」) → `xcrun simctl uninstall <UDID> com.talkverse.el` → `python3 tools/pane_shots.py F31F852B-262C-4F8C-9AF6-801243D48582 <새 폴더> integration_test/review_shots_test.dart`(약 4분) → jpg 로 바꿔(`sips -Z 1099`) 모음판 `/usr/bin/python3 ~/talkverse/hu/tools/shot_sheets.py <폴더>` → 시뮬레이터 끄고 `wait_turn.sh el done`.
- **iOS(12-08 사용자 「그래 그럼 진행해」)**: 서명 export 까지 됨(`bash tools/ios_release.sh --no-upload`, 번들 ID `com.talkverse.el` 포털 등록). **남은 것 = 사용자가 App Store Connect 에 앱 레코드 생성**(이름 그리스어 유니버스 · 한국어 · `com.talkverse.el` · SKU 예 `greek-universe`) → `bash tools/ios_release.sh --build <새 번호>` 로 올림 → TestFlight. 실행 화면 그림이 Flutter 기본값(경고). `ios/` 의 xcscheme·xcworkspace 변경은 Flutter·CocoaPods 가 iOS 빌드 때 자동으로 넣은 것(빌드 전 준비 스크립트, Pods 연결)이라 함께 커밋함.
- 남은 것: L2 7편(14·20·23·27~30) 검수 — M4 크롬 구글 로그인(사용자) 뒤. vi 자료 전제 단위 시험 다수 실패(정리 안 함). de·es·ms 뜻풀이에 화면에 안 나오는 개발 기록 줄 3~4개 빈칸.
