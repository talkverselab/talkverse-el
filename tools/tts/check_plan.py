#!/usr/bin/python3
"""감정 계획 검사. python3 tools/tts/check_plan.py --lang vi|vin [편id...] — 문제 있는 편만 출력하고 끝에 합계."""
import json, os, sys
import ttslib as L
ids = sys.argv[1:] or L.planned(); bad = 0
for ep in ids:
    errs = []; P = json.load(open(f'{L.R}/data/tts/plan/{ep}.json', encoding='utf-8')); d = json.load(open(L.EP[ep], encoding='utf-8'))
    for k in d['speakers']:
        for c in ('cast', 'cast_f'):
            if k != 'A' and P.get(c, P['cast']).get(k) not in L.V['voices']:
                errs.append(f'{c} {k}')
    for t in d['turns']:
        E = P['turns'].get(str(t['num']))
        if not E:
            errs.append(f"턴 {t['num']} 없음"); continue
        errs += [f"턴 {t['num']} 감정 {e}" for e in E if e not in L.V['emotions']]
    if not errs:
        for r in L.turns(ep):
            for g in 'mf':
                got = ' '.join(s[1] for s in r[g]['segs'])
                if [w for w in L.WORD.split(got) if w] != [w for w in L.WORD.split(r[g]['text']) if w]:
                    errs.append(f"턴 {r['num']} {g} 본문 다름: {got}")
    if errs:
        bad += 1; print(ep, *errs[:8], sep='\n  ')
print(L.LANG, '검사', len(ids), '문제', bad)
