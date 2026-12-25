## 다음 빌드(18) 몫 — 12-25 밤 내려받기 덧고침(uk 공지 23:50)
- 받기·멈춤을 빨리 번갈아 눌러도 마지막 누름대로(`ContentSync._resume`), 멈추는 중에는 정리된 뒤 목록을 다시 셈. 버전 번호는 서버 목록 전체로 세어 성별·화면 크기가 바뀌어도 「나중에」 뒤 다시 묻지 않음(바뀐 성별의 음성은 설정에서 받기). 빌드 17 에서 「나중에」를 고른 폰은 번호 세는 법이 바뀌어 한 번 더 물음. 시험 `test/sync_screen_test.dart`.
- **12-26 단어표 고침·거친 말 빼기**(uk 전달, 사용자 결정): 표제어 9개(βιάζω→βιάζομαι 등)와 πίσω·παίρνω 뜻을 고치고, 거친 말 24개를 절벽 단어 목록에서 뺌(순위 번호는 비워 둠). 서버 rev 6 과 뜻 번역 21개 언어 올림 → 깔린 앱의 단어 목록에도 적용, 퀴즈(앱 안 `freq_el.json`)는 다음 빌드부터. 틀린 단어 기록은 `kRenamedWords` 로 이어 줌. 빈도표 원본 csv 가 M6 에 없어 자료를 직접 고쳤고, 생성기 `cliff_el.py`(W: 표시)에도 같은 규칙을 넣었으나 돌려 보지는 못함.
- **12-26 섞인 뜻 가르기**(uk 전달): 번역을 한국어 뜻 글자로 찾아서, 메뉴 글자와 같거나(선택→Optional, 약속→Making plans) 두 낱말이 한 뜻을 나눠 쓰던 것 20개를 갈라 적고 21개 언어로 번역. 이어서 배우는 낱말 1,466개를 21개 언어에서 그리스어와 대조(Opus 5.6)해 뜻이 틀린 번역 306곳을 고침. 서버 rev 7. 번역 빠진 낱말 0(퀴즈·목록에 안 나오는 2,501위 뒤 443개만 번역 없음). 옛 뜻의 번역은 깔린 앱을 위해 남김.
- **12-26 이름이 든 문장이 영어로 나오던 것**(uk 전달): 「{0}의 아파트…」 같은 틀 54개(지금 회화에 쓰는 것 52개)가 영어 말고 20개 언어 화면에서 영어로 나왔음. 앱은 `UiLang.merge` 가 틀을 화면 문구 → 고른 언어 → 영어 차례로 쌓음(다음 빌드부터). 깔린 앱은 `pack_ui.py` 가 이름 틀을 화면 문구 묶음 뒤에 함께 실어 서버 rev 8 로 고침 — 이 부분을 지우지 말 것. 이름 틀을 새로 번역하면 `pack_ui.py` 도 다시 돌리기. 시험 `ui_lang_test.dart`.
- 안 고침: ποιος·κάποιος·πιο 읽기(「삐오스」「삐오」) — πιάνω 삐아노, φωτιά 포띠아처럼 표 전체가 쓰는 표기라 몇 개만 바꾸지 않음.
- 남음: 태블릿 장면 컷 크기(장당 120KB 계산은 작음)는 그리스어 그림이 서버에 올라오면 재서 맞추기.

## 12-25 빌드 17 (안드로이드) · TestFlight 2612252310 — 사용자 「빌드해」
- 둘 다 커밋 4c52bc25(서버 원고 rev 5 와 같음). Zealot https://apps.talkverse.uk/3CRLK/1554 · App Store Connect 올림 성공(23:14), 심사 제출 안 함.
- 새로 담긴 것: 시작 화면 바로 나옴, 내려받기 먼저 묻기 + 설정에서 이어 받기, 아이콘 Ω, 필수 회화 1편 전화번호.
- 확인 안 한 것: 기기 실행, 애플 처리 뒤 TestFlight 표시, 스토어 실구매. PC 백업은 PC 재개 뒤(빌드 산출물은 지움 — APK 는 Zealot 에 있음).

## 12-25 빌드 16 (안드로이드) — world 계정으로 옮긴 뒤
- **빌드 16** · 커밋 21a0ff1d · Zealot https://apps.talkverse.uk/3CRLK/1532 (17:03). 담은 것: 필수 회화 10편, 문화 점검 고침, 첫 화면 기기 언어, 안드로이드 구독 바꾸기.
- 확인 안 한 것: 폰에서 실제 실행, 스토어 실구매(구독 바꾸기). PC 백업은 PC 재개 뒤.
- 다른 쪽을 기다리는 것: 영상 찻잔 바꾸기, 25줄 다시 녹음(READY/rerecord/el.tsv), 필수 회화 음성 — PC 재개 뒤, uk 경유.
- **12-25 저녁 필수 회화 1편 전화번호(사용자 결정)**: 끝 두 자리를 말하지 않게 8·9번 줄과 제목을 고침(대사 Fable, 제미나이 검수, 번역 Opus 5.6). 서버 rev 4, 다시 읽어 확인. 올리기 전 사본 `data/newconv/tv/server_backup_rev3_20261225/`(M6 에만). 필수 회화는 아직 녹음이 없어 다시 녹음할 줄 없음.
- **아이폰 TestFlight 2612251834** (0.1.0, 커밋 21a0ff1d = 안드로이드 16 과 같음) 12-25 18:37 App Store Connect 올림 성공 → 앱 레코드 com.talkverse.el 있음 확인. 애플 처리 뒤 TestFlight 에 뜨는지·내부 테스트 그룹·기기 실행은 확인 안 함. 심사 제출 안 함. PC 백업 없음.
- **12-25 밤 앱 아이콘 Ω**(uk f7094bdf): 다음 빌드부터. 안 쓰던 옛 「Vt」 그림·아이콘 생성 설정은 지움(다시 돌리면 V 로 되돌아가므로).
- **12-25 밤 켜기 빠르게**(다음 빌드부터): `embedInit` 은 기기 안 것만 읽고 끝나고 `StartingScreen`(Ελληνικά + 도는 표시)을 바로 그림. 서버 원고(3초까지)·그림 목록(8초까지)은 함께 뒤에서. 늦게 온 원고는 `DialogueRepository.revision` 으로 열린 회화 목록이 다시 읽음. 시험 `startup_embedded_test`·`startup_standalone_test`·`late_script_test`. 기기에서 켜 보지는 않음.
- **12-25 밤 내려받기를 먼저 묻기**(uk 전달, 다음 빌드부터): 첫 실행 때 개수·크기·와이파이 권장을 보이고 「지금 받기 / 나중에」. 누르기 전에는 파일을 받지 않고, 「나중에」·「그만 받기」는 받던 연결까지 끊음. 고른 버전은 켤 때 다시 묻지 않고 설정 「그림·음성 내려받기」에서 이어 받음. 서버에 그리스어 그림은 0장이고 받는 것은 음성 436개(한 성별, 약 19MB)라 글을 「그림·음성」「파일 N개」로 적음. 새 문구 14개 21개 언어 번역. 화면 문구 묶음 21개는 서버 rev 5 로 올림(uk 요청, 다시 읽어 일치 확인). 옛 문구는 깔린 빌드가 써서 남김. 시험 `test/sync_screen_test.dart`. 기기에서 켜 보지는 않음.

# 그리스어앱(el) HANDOFF — 2026-12-13 외부 리뷰 수정(빌드 15) · 2026-12-10 세션 닫음(uk 전달, 사용자 지시). 같은 날 다시 열어 빠진 것 고치고(빌드 13), 영어 네 곳 확인(빌드 14) 뒤 다시 닫음

지난 기록(12-03~12-10 날짜별)은 `docs/HANDOFF_log_20261203-10.md`. 다시 열기 `~/logs/rc/start_el_lab.sh`.

- **12-25 첫 실행 언어**: 화면 언어를 고르기 전에도 내려받기 화면이 기기 언어(없는 말은 영어)로 나옴(`UiLang.init`, 시험 `test/ui_lang_first_run_test.dart`). 빌드 16 부터.
- **12-25 문화 점검에서 고친 것 — 서버 rev 3**(사용자 고르는 창 「둘 다 고치기」): 회화 7편(l2_lg_03·05·11·12·15·17·26, 줄 25개 — 와인→레모네이드·과일 바구니, 개 농담→집 농담, 전쟁 게임→자동차 경주, 교회→정원, 헬스장 쳐다보기→서로 인사, 바→카페), 언어감각 8과 끝줄(맥주→아이스크림), 낱말 제외(μπάτσος·μπαρ·καπνίζω·τσιγάρο, τζιν 은 「청바지」만), 알파벳 본보기에서 κρασί·μπύρα·τσιγάρο 뺌(알파벳은 다음 빌드에). 제미나이 검수(`data/newconv/review_culture/`) → Opus 5.6 번역 21개 언어(17번 묶음 27줄). 원본 = `data/newconv/review/l2.txt`. 되돌리기 사본 `data/newconv/server_backup_rev2_20261225/`. **다시 녹음할 줄 25개 = `~/talkverse/READY/rerecord/el.tsv`** — 그때까지 앱이 그 줄만 기기 음성으로 읽음(`DialogueAudio.sameText`).
- **12-25 사용자 결정(고르는 창)**: ① 언어감각 영상 10편의 튀르키예식 찻잔 → **작은 흰 그리스 커피잔**(영상은 문법 세션이 PC 에서 만듦 → PC 재개 뒤, uk 에 부탁함) ② 여성 학습자판의 여성 연인은 **모든 나라에서 그대로** ③ 필수 회화의 일부러 틀린 줄 4개도 **녹음**.
- **12-25 베트남어앱에서 온 옛것 정리**: 안 열리는 화면·도구 14개 + 키보드 연습(Telex)·호칭 고르기·동네 지도 삭제, 국기가 든 home_map.jpg·방언 그림 2장·성조/수능 자료 삭제. 받을 길 없는 배지(키보드 2)는 없앰, L0 배지 4개는 L0 문장이 들어오면 저절로 나옴. `assets/data/opi/`·`map_places.json`(빈 파일)은 서버 목록에 있어 남김(빼면 「빠짐」). 화면 문구 번역의 옛 줄도 남김(깔린 옛 빌드가 씀).
- **12-25 안드로이드 구독**: 월↔연 바꿀 때 사기 직전 Play 에 물어 옛 구독을 넘김 · 새 구독이 오면 옛 구독 기억 지움 · 스토어가 돌려준 구독은 지금부터 3일 엶(`lib/account/purchase.dart`, 시험 `test/purchase_replace_test.dart`). 스토어 실구매로는 확인 못 함.
- **12-25 시험 전부 통과(52건)**: 고치기 전 26건이 베트남어 기대값으로 실패하던 것을 그리스어 내용으로 다시 씀. 그 과정에서 `tool/usage_catalog.json`(화면 열람 목록)에 L2 23편·필수 10편이 빠진 것을 찾아 다시 냄(40→73) — 서버 올리기는 uk.
- **12-25 필수 회화 10편 서버 올림 — rev 2**(uk 전달 사용자 승인): 제미나이 검수(두 건, 받아들인 것 8 — `data/newconv/tv/review/`) → Opus 5.6 번역 21개 언어(16번 묶음 227줄 + 옛 두 줄, `tools/i18n/tr56_el.py`) → 뜻풀이·원고 올림, 서버에서 다시 읽어 10편 일치 확인. 되돌리기 사본 `data/newconv/tv/server_backup_rev1_20261225/`(원고; 뜻풀이 옛 판은 이 커밋 앞 content_tr). 옛 Opus 판 15번 묶음 번역은 합치지 않음(빠짐 107 은 이것이라 정상). 열 편 모두 cliff L1 — 단계가 cliff 로 나뉘어 L2 로 두면 맨 위 줄에서 갈라짐. **홈·회화 시험(`test/home_dialogue_nav_test.dart`) 5건 실패 고침**: 앱 잘못이 아니라 베트남어앱에서 온 기대값(L4·L0·편 수 193·옛 묶음·지도)이었음 — 그리스어 실제 구성(L1 30편·L2 23편·L3 비어 숨김)으로 바꿔 7건 모두 통과. **조연 이름 규칙(사용자 12-25)**: 53편 모두 이미 그리스 이름이 있고 이름표 번역도 21개 언어에 다 있음 — 고친 것 없음(앱 화면은 말풍선에 「A · 나」「B」만 보임). 남음: 그림 요청서·음성·빌드(사용자 말할 때).
- **12-21 필수 회화 10편 전부 Fable 작성(uk 전달 RELAY_tv_from_ko_20261221.md)**: `data/newconv/tv/tv.txt`(tv_01~05 다시 씀 — 피자 주문 전화번호·점심은 세 시에·월요일부터·5분 더·3천 유로짜리 집) + `tv_06_10.txt`(새 5편 — 성·관사, εσύ/εσείς, 격, 시제, 동사의 상). 한 장 보기 아티팩트 https://claude.ai/artifact/1qgK8o5Z3criAfMwsUNTu5 (생성기 `tools/newconv/tv_artifact_el.py`). **앱 묶음 `R1/essential/tv_0N.json` 과 서버 원고 rev 1 은 아직 12-14 Opus 판 그대로** — 사용자가 말하면 `tv_build_el.py`(06~10 은 파일 두 개를 읽게 고쳐야 함) → script_publish. 검수 못 함. 사용자 결정 대기: 일부러 틀린 말 4줄 음성, tv_10 플러팅 규칙, 가상 번호 601 234 5789. 아래 12-14 줄의 「12-19 Fable 재작성」은 이것으로 끝남(서버 올림만 남음). 하위 에이전트는 전부 Fable(12-21). 빌드는 사용자가 「빌드」 할 때만.
- **12-21 회화 장면 그림 계획**: 43편 `~/talkverse/grammar-anim/anim/conv_new/plans_1221/el.json`(ref 전부 null). 그림이 `READY/grok_conv_el_20261221/` 에 차면 uk 가 대사 대조 검수를 부탁함.
- **12-14 토크버스 필수 회화(uk 전달 TV_ESSENTIAL_ROLLOUT_20261214.md)**: 5편 `R1/essential/tv_01~05`(전화번호·그리스 시간·요일·장터 돈·아테네 집세, 14줄씩, 원본 `data/newconv/tv/tv.txt` → `tools/newconv/tv_build_el.py`, simplemma venv 필요). 앱은 `series` 태그를 읽어 L1 맨 위 줄·「★ 필수」 뱃지(커밋 7567eca6, 테스트 통과). **서버 원고 rev 1 올림 — 지금 원고는 Opus 판**(uk: 그대로 둠). **12-19 13:00 Fable 한도 풀리면** 같은 Fable 에이전트(af56f98e6b7a7b62e)로 tv.txt 다시 씀 → tv_build_el → `tools/script_publish.py --publish` → 커밋 → 그림 요청서 첫 줄 「Fable 작성 원고」 → uk 에 「el 필수 회화 Fable 재작성 끝」. Opus 로 대신 쓰지 않음. 제미나이 검수 못 함(M4 에 el 크롬 프로필 없음). 번역 남음 — 15번 묶음(3785~3893줄) 21개 언어 tsv 는 커밋만, merge·업로드 안 함(번역 정지, 사용자 말 있을 때). vi 묶음에 「★ 필수」 자체 번역 없음. **빌드 16 은 안 함**(NOTICES 12-14 12:20 사용자 「빌드는 내가 말할 때 한 번에」) — 확인 컷 `integration_test/essential_test.dart` 도 그때. 12-15 남아 있던 빌드 잠금(12-14 10:51, el 기다리던 스크립트가 세션과 함께 죽은 것으로 보임)을 풀었음.
- **12-13 21시 회화 음성 VoxCPM2 시작(문법 세션 에이전트)**: 앱 회화 43편(L1 l1_sh 20·L2 l2_lg 23, 436턴·872줄·722조각), 2060 + 후처리 2단계, 실행 폴더 `~/tts_work/el/run_1213/`(go.sh·run.log·done.txt, 멈춤 touch PAUSE). 도구 `tools/tts/` 를 pl 방식으로 다시 씀(plan_from_dialogue.py 에 턴별 감정·목소리 배정, voices.json 은 그리스어 새로 — 베트남어 복사본은 voices_vi.json, vi 계획 189개는 그대로·쓰이지 않음). 끝나면 `data/tts/audio_el.json` 커밋. 들어 보지 않음.

## 12-13 외부 앱 리뷰 수정(uk 전달 RELAY_from_uk_20261213.md, 사용자 지시) — 빌드 15
- 커밋 1e5664eb · **빌드 15** Zealot https://apps.talkverse.uk/3CRLK/1383 (12-13 11:56) · PC 백업 됨. 확인 컷 `integration_test/review13_test.dart`(홈·결제창) — Flutter 3.50 에서 SHOT 신호가 안 나와 컷 없음(NOTICES 12-13 대로 건너뜀). 본보기 vi 3b89e4ac·56b85532, ko dd2fca9, lo 1e8a8ba·3f1dfca(Gradle).
- 고친 것: 구매·복원 예외(복원 30초)·기한 지난 구독은 「복원됨」 아님 · 영수증은 400 만 버림 · 종합 이용권 공용 칸(all_entitlement_v1) 합치기 · 서버 'all' 이용권도 엶 · usage_log 공용 원본(로그인 때만, 로그아웃·탈퇴 때 `UsageLog.clear()`) · 결제창 X·해지 안내 「설정」·상품 없으면 구매 단추 숨김 · 환불 문구 「스토어 정책」 · 계정 삭제 창에 구독 따로 해지 · 로그인·탈퇴 15초 제한 · 이메일 로그인 「(심사·테스트용)」 · 하단 탭 흰 띠 · 듀오 좌우 여백(`core/display_feature_inset.dart`, embed builder 한 곳) · 시작 대기 15→6·8초 · 앱이 뒤로 가면 소리·음성 인식·영상 멈춤 · 코스 문제 풀던 중 뒤로 가기 확인 · 그리스어 말하기 판정(강세·끝 시그마·; « ») · 글자와 발음 그리스어 음성 없음 안내 · REQUEST_INSTALL_PACKAGES·설치 코드·업데이트 화면 삭제 · Gradle 9.3.1·AGP 9.1.1·Kotlin 2.4.0 · iOS 앱 이름(영어 기기 Greek Universe)·마이크/음성 인식 문구(영어+한국어) · PrivacyInfo.xcprivacy · 스토어 문서 3개 다시 씀.
- 그대로 둔 것: 안드로이드 RECORD_AUDIO·음성 인식 queries(문장 말하기가 씀). 성조연습 화면은 열리지 않아 그대로.
- 해당 없음: 홈 연속 칩(el 홈에 없음) · L0 상황 지도(el 에 L0 과정·문장이 없음 — 앱·서버 문장 파일 비어 있고 화면이 열리지 않음).
- 남김: 앱 아이콘(베트남어 「V」 — 새 그림) · 구독 기한 기기 계산·안드로이드 구독 바꿀 때 기존 구매 넘기기(서버 검증 기한 필요, ko·vi 본보기에도 없음) · 디버그 키 서명 폴백(새 서명 키 금지 — 사용자 결정) · 내려받기 묻지 않고 시작·「나중에」도 계속 받음(사용자 11-04 지시와 충돌 — 사용자 결정).

## 지금 상태
- **최종 빌드 15** (12-13, 위 절) · 그 전 빌드 14 (커밋 bf9ab707) — Zealot 「그리스어유니버스」 https://apps.talkverse.uk/3CRLK/1328 (PC 백업은 PC 이전 중이라 미룸 — NOTICES 12-10 14:05; PC 에 있는 것은 빌드 13) · PC 백업 `D:\OneDrive\app project\greek_universe\greek_universe-latest.apk` · `~/talkverse/BUILD_DONE.tsv` 기록. pubspec 의 빌드 번호(+3)는 쓰지 않고 `--build-number=<N>` 으로 준다 → 다음은 **16**.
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
