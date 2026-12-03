#!/usr/bin/env python3
"""L2 밑글(data/newconv/draft/l2.txt) → 검수 모델에 보낼 편별 프롬프트(data/newconv/gemini/l2_prompts/<id>.md).
줄 번호: 대사 1~12, 여자 학습자판은 「7F」. 표현 줄은 E1~E3."""
import os
SRC = 'data/newconv/draft/l2.txt'; OUT = 'data/newconv/gemini/l2_prompts'
HEAD = '''그리스어 원어민 검수를 부탁합니다. 한국인용 그리스어 학습 앱의 초중급(L2) 회화입니다.
A = 그리스어를 배우는 외국인 학습자(기본은 남자), B = {b}(그리스 사람; 여자 학습자판에서는 B 가 엘레니 대신 다른 여성 Δανάη 이고 둘은 여성끼리 사귀는 사이). 장면: {scene}
{{name}} 은 학습자 이름이 들어갈 자리라 그대로 둡니다. 번호 뒤에 F 가 붙은 줄은 바로 윗줄의 「학습자가 여자일 때」 판입니다(학습자 자신을 가리키는 꼴만 여성형이어야 함).

줄마다 보고 틀린 것만 알려 주세요:
1) 문법·철자·강세 표시가 틀린 곳
2) 그리스 사람이 실제로 이렇게 말하지 않는 어색한 표현(메신저·일상 말씨 기준)
3) 그리스 문자가 아닌 글자(라틴·키릴 등)가 섞인 곳
4) 성·수·격이 안 맞는 곳, F 줄에서 여성형으로 안 바뀐 곳이나 잘못 바뀐 곳
5) 존댓말(εσείς)과 반말(εσύ)이 한 사람 안에서 까닭 없이 섞인 곳
6) 괄호 안 한국어 뜻이 그리스어와 다른 곳
고칠 때는 학습자용이니 쉬운 낱말을 그대로 두고 최소한만 바꿔 주세요. 내용·농담은 바꾸지 않습니다.

답은 JSON 하나만(총평은 꼭 한국어 한두 문장): {{"ok": true, "note": "총평"}} 또는 {{"ok": false, "note": "총평", "fix": [{{"n": "줄번호(예: 3, 7F, E2)", "why": "이유(한국어)", "el": "고친 그리스어", "ko": "고친 한국어(바뀔 때만)"}}]}}
'''
def episodes():
    eps = []; cur = None
    for l in open(SRC, encoding='utf-8'):
        l = l.rstrip('\n')
        if l.startswith('@'):
            i, b, t, sc = l[1:].split('|'); cur = dict(id=i, b=b, title=t, scene=sc, rows=[]); eps.append(cur); n = 0; e = 0
        elif cur is None or not l or l.startswith('#'): continue
        elif l[:2] in ('A|', 'B|'):
            n += 1; s, el, ko = l.split('|'); cur['rows'].append((str(n), s, el, ko))
        elif l.startswith('=F|'):
            _, el, ko = l.split('|'); cur['rows'].append((f'{n}F', cur['rows'][-1][1], el, ko))
        elif l.startswith('+|'):
            e += 1; _, el, ko, use = l.split('|'); cur['rows'].append((f'E{e}', '표현', el, f'{ko} — {use}'))
    return eps
if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    for ep in episodes():
        body = HEAD.format(b=ep['b'], scene=ep['scene']) + '\n' + '\n'.join(f'{n}. {s}: {el}  ({ko})' for n, s, el, ko in ep['rows']) + '\n'
        open(f"{OUT}/{ep['id']}.md", 'w', encoding='utf-8').write(body)
    print(len(episodes()), '편')
