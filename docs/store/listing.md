# 스토어 설명·스크린샷 — 베트남어 유니버스 (2026-11-09, ~/talkverse/STORE_DIFFERENTIATION.md 기준)

> 애플 지침 4.3(같은 틀 앱 여러 개) 대비. 이 앱에만 있는 것을 앞에 둔다. **숫자는 출시 빌드에서 다시 센다**(아래는 2026-11-09 값, 출처 = 앱 번들).
> 출시 순서: 지금은 한자앱만 심사. 베트남어 앱은 아래 「출시 전 막는 것」이 다 없어진 뒤 차례가 오면 낸다.

## 스토어 설명(한국어)

**첫 줄**
> 같은 베트남어도 호치민과 하노이는 소리가 다릅니다 — 남부·북부를 한 번에 바꿔 가며, 호칭(xưng hô)과 말끝 한 글자로 바뀌는 어감까지 익히는 여행자용 베트남어.

**이 앱에만 있는 학습 도구**
1. 남부·북부 전환 — 회화·발음을 위쪽 토글 하나로 바꿉니다. 같은 대화의 남부판·북부판을 비교해 들을 수 있습니다.
2. 알파벳·발음 54칸 — 모음 12·자음 17·겹자음 11·끝소리 8·성조 6. 칸마다 남부·북부 IPA와 소리, 조음 위치, 한국어 소리와의 차이.
3. 호칭(xưng hô) 회화 — 학습자가 남자인지 여자인지에 따라 anh·em·chị 가 바뀐 대사와 목소리로 따로 연습합니다.
4. 어감 종결사 22개 — nha·nè·hả·hông 같은 말끝 한 글자의 어감을, 이모지와 함께.
5. 성조 팝업 — 문장의 글자를 길게 누르면 그 글자의 성조를 바로 보여 줍니다.

**숫자로 보는 베트남어 유니버스**
- 회화 남부 126편(그중 30편 공개, 나머지 검수 중)·북부 30편, 편마다 반전이 있는 8턴 짧은 대화.
- 절벽구간 단어: 베트남어 회화 말뭉치 52만 토큰에서 잰 음절 순위, 4단계 끝 362위 · 2,000위까지 누적 97.9%.
- 카페·펍·클럽 회화 카드 200장, 기능어 9묶음.
- (출시 때 채움) 회화 음성 ___줄.

**공통(짧게)**
Talkverse 계정은 선택 — 로그인하면 아이폰·아이패드·안드로이드에서 이용권이 함께 열립니다. 결제는 App Store·Google Play.

## 심사 메모(App Review Notes)에 넣을 문단

```
This app is one of a family of language-specific apps by Universal Talking Lab (Talkverse). Each app is built from scratch for one target language for Korean speakers and is NOT a re-skin: the Vietnamese app has its own script & pronunciation module (54 units: 12 vowels, 17 consonants, 11 digraphs, 8 final consonants and 6 tones, each with Southern and Northern IPA and audio), its own grammar tools (a Southern/Northern dialect switch, gendered address terms (xưng hô) that change the dialogue for male and female learners, and 22 sentence-final mood particles), [N] original conversation episodes with recorded audio written for this language, and a vocabulary list measured from a Vietnamese conversation corpus (cliff ranks 89/115/199/362 syllables; top 2,000 cover 97.9%). Content, curriculum and UI flows differ between apps; we keep them separate because learners search for and buy one language at a time.
```

## 스크린샷 순서(고유 화면부터)
1. 알파벳·발음 — 성조 묶음 + 발음 시트(남부/북부 IPA·조음 위치)
2. 회화 재생 — 같은 장면의 남부판·북부판(토글이 보이게), 성조 팝업
3. 호칭 — 여자 학습자판 대사(anh↔em)가 보이는 회화
4. 어감 종결사 화면
5. 절벽 단어
6. (마지막) 홈·이용권

## 출시 전 막는 것(지침 2.1 — 준비 중 화면·빈 메뉴 금지)
- 회화 목록 「북부판 회화는 준비 중이에요」·「준비 중이에요」(`chat_list_screen.dart`) — 북부판이 다 생기거나 문구·메뉴를 빼야 함.
- 낱말 카드 「이 단계는 준비 중이에요」(`flashcard_screen.dart`).
- 로그인 화면 Google·네이버·카카오 「준비 중」 — 서버에 없는 제공자는 빼고 낼 것.
- 회화 남부 96편 미공개(검수·남녀 두 벌 재작성 중), 장면 그림 대부분 없음, 회화 음성 시험 2편뿐.
- 조음 위치 그림은 임시(Grok 그림으로 교체 예정).
- 스토어판에서 GitHub 자체 업데이트 제거(review_notes.md 참고).
