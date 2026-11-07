# 회화 음성 감정 계획 작성법 (베트남어)

**새 회화는 손으로 쓰지 않는다**: 회화 파일 턴의 `emotion`·`segs`(여자판 `emotion_f`·`segs_f`)에서 `python3 tools/tts/make_plan.py` 가 계획을 만든다. 아래는 그 결과 형식이다.

편마다 `data/tts/plan/<편id>.json` 한 파일을 **남부·북부가 함께** 쓴다. 본문은 그 방언의 편 파일에서 도구가 읽으므로 계획에 적지 않는다. 검사 `python3 tools/tts/check_plan.py --lang vi` · `--lang vin`.

```json
{"ep":"r1_x_s1",
 "cast":{"B":"thu"},
 "cast_f":{"B":"khoa"},
 "turns":{"1":["polite"],"2":["neutral","gentle"]},
 "turns_f":{"2":["shy"]}}
```

- **turns**: 턴마다 문장 차례대로 감정. 문장이 더 많으면 마지막 감정을 이어 쓰고, 이웃한 같은 감정은 한 조각으로 합친다. 말줄임 뒤는 다음 글자가 대문자일 때만 문장 경계다.
- **cast**: 남자 학습자판의 상대 목소리. 여자 학습자판이 다르면 `cast_f`(연애편 B 남자 등). A 는 쓰지 않는다(자동 am/af).
- **목소리**: 젊은 주인공 thu(여)·khoa(남). 그 밖은 나이·성별로 man_y/man_m/man_o/woman_y/woman_m/woman_o/kid, 안내 방송 announce, 기계 robot.
- **감정**: neutral polite stiff cheerful amused teasing excited surprised shout tsukkomi annoyed sad worried flustered shy gentle. 대사 맥락으로 정하고 neutral 만 쓰지 말 것 — 점원은 polite, 받아치기는 tsukkomi, 심쿵 턴은 gentle·shy.
- **이름**: `{name}` 은 음성에서 「Min」(독음·뜻 「민」). 앱 기본 이름과 같다. 음성이 있는 줄은 학습자가 넣은 이름 대신 이 본문이 보인다.
