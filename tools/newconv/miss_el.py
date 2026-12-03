#!/usr/bin/env python3
"""아직 회화에 안 나온 구간 낱말을 뜻과 함께 보여 준다.  venv python tools/newconv/miss_el.py <파일…> [--lv L2,L3]"""
import sys, importlib.util, unicodedata, pathlib
a = sys.argv[1:]; lv = ['L2', 'L3']
if '--lv' in a: i = a.index('--lv'); lv = a[i + 1].split(','); del a[i:i + 2]
sys.argv = sys.argv[:1]
spec = importlib.util.spec_from_file_location('cov', pathlib.Path(__file__).with_name('coverage_el.py')); V = importlib.util.module_from_spec(spec); spec.loader.exec_module(V)
seen = set()
for ep in V.episodes(a): seen |= set(V.lemmas(' '.join(ep['lines']), {unicodedata.normalize('NFC', ep['b'].lower())}))
W = {x['word']: x for x in V.W}
for b in lv:
    m = sorted(V.POOL[b] - seen, key=lambda w: V.RANK[w]); print(b, len(m))
    print(' '.join(f"{w}({W[w]['ko'].split(',')[0].split('·')[0].split('(')[0][:5]})" for w in m))
