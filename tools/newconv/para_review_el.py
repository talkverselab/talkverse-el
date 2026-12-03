#!/usr/bin/env python3
"""젬마 변형 검토 보조: 편마다 줄별로 밑글과 변형 2개를 늘어놓고, 변형마다 레벨 밖 낱말(+)·밑글에서 빠진 구간 낱말(-)·라틴 글자를 표시한다.
  ~/corpus/el/venv/bin/python tools/newconv/para_review_el.py [id…]"""
import json, glob, re, sys, pathlib, importlib.util
ROOT = pathlib.Path(__file__).resolve().parents[2]
spec = importlib.util.spec_from_file_location('cov', ROOT / 'tools/newconv/coverage_el.py'); C = importlib.util.module_from_spec(spec); spec.loader.exec_module(C)
LV = C.LV
def outw(text, top, names):
    return {w for w in C.lemmas(text, names) if w not in C.RANK or C.band(C.RANK[w]) == '밖' or LV.index(C.band(C.RANK[w])) > top}
def keyw(text, top, names):
    return {w for w in C.lemmas(text, names) if w in C.RANK and C.band(C.RANK[w]) in LV and LV.index(C.band(C.RANK[w])) <= top}
for f in sorted(glob.glob(str(ROOT / 'data/newconv/gemma/*.json'))):
    ep = json.load(open(f, encoding='utf-8'))
    if sys.argv[1:] and ep['id'] not in sys.argv[1:]: continue
    top = 1 if ep['id'].startswith('l1') else 2; names = {ep['b'].lower()}
    print(f"## {ep['id']} {ep['title']}")
    for n, t in enumerate(ep['turns'], 1):
        o_out = outw(t['el'], top, names); o_key = keyw(t['el'], top, names)
        print(f"{n} {t['s']} D  {t['el']}")
        for k, v in enumerate(t['v'], 1):
            add = outw(v, top, names) - o_out; miss = o_key - keyw(v, top, names); lat = re.findall(r'[A-Za-z]{2,}', v.replace('{name}', ''))
            flag = (f" +{','.join(sorted(add))}" if add else '') + (f" -{','.join(sorted(miss))}" if miss else '') + (f" LAT{lat}" if lat else '')
            print(f"   {k}{' ✓' if not flag else ''}{flag}  {v}")
