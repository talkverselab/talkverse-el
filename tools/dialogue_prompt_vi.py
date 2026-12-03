#!/usr/bin/env python3
"""회화를 새로 쓸 때 Grok 에 보내는 요청 — 편마다 하나(2026-12-03 사용자 「프롬프트는 새로 써」: 옛 규칙 묶음을 지우고 처음부터).
  python3 tools/dialogue_prompt_vi.py list                 주제·상황 표(data/review/write/dialogue_plan_vi.json)
  python3 tools/dialogue_prompt_vi.py <상황 id> [L1|L2|L3]  그 편의 요청 출력
짜임: 따라 말하기(듣기 → 읽기 → 보며 따라 말하기 → 안 보고 따라 말하기 → 녹음)에 맞는 회화 = 주제 6개 × 상황 10개,
편마다 두 사람의 한 장면, 한 호흡에 말할 수 있는 줄, 현지 사람이 입에 달고 쓰는 표현 몇 개(굵게 → 앱의 「표현」 칸).
요청은 몇 줄로 끝낸다 — 낱말 범위·12세 기준·북부판은 받은 뒤 이쪽에서 본다(북부판은 남부 확정본에서 바꿔 쓴다)."""
import json, sys
from pathlib import Path
R = Path(__file__).resolve().parent.parent
PLAN = json.loads((R / 'data/review/write/dialogue_plan_vi.json').read_text(encoding='utf-8'))
TPL = (R / 'tools/prompts/grok_dialogue_vi.md').read_text(encoding='utf-8').strip()
# 단계별 꼴: 줄 수 · 줄 길이 · 표현 개수
FORM = {'L1': (8, '휴대폰 문자로 주고받는 짧은 메시지, 한 줄은 한 호흡에 읽을 길이.', 4),
        'L2': (12, '마주 보고 하는 말, 한 줄은 한 호흡에 말할 길이(한두 문장).', 6),
        'L3': (16, '마주 보고 하는 말, 이유와 사정을 붙여 조금 길게 말해도 좋아요(한 줄 두세 문장까지).', 8)}


def who(s):
    return f"A = 호찌민에 온 여행자(남자면 Alex, 여자면 Stella), B = {s['b']}."


def prompt(sid, level):
    for p in PLAN['parts']:
        for s in p['situations']:
            if s['id'] == sid:
                n, form, k = FORM[level]
                return TPL.format(part=p['title'], title=s['title'], who=who(s), n=n, form=form, k=k)
    raise SystemExit(f'상황 없음: {sid}')


if __name__ == '__main__':
    a = sys.argv[1:]
    if not a or a[0] == 'list':
        for p in PLAN['parts']:
            print(f"## {p['title']}")
            for s in p['situations']:
                print(f"  {s['id']:<12} {s['title']}  — B: {s['b']}")
    else:
        print(prompt(a[0], a[1] if len(a) > 1 else 'L2'))
