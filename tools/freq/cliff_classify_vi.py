#!/usr/bin/env python3
"""회화를 절벽구간으로 분류한다(2026-12-01). 편마다 「그 구간까지 익히면 대사 낱말의 몇 %를 아는가」를 재고,
PASS(기본 90)% 를 처음 넘는 구간을 그 편의 단계로 본다. 새 대사를 받을 때 구간 검사로도 쓴다.

  python3 tools/freq/cliff_classify_vi.py [--pass 90] [--variant south] [편.json ...]   → data/review/cliff_classify_<variant>.csv

낱말 = 띄어 쓴 단위(빈도표에 여러 음절 낱말이 있으면 긴 것부터). 남부형은 표준형과 같은 낱말로 센다(ALIAS).
"""
import csv, glob, json, os, re, sys

ENDS = [('L0A', 89), ('L0B', 115), ('L1', 413), ('L2', 983), ('L3', 1195), ('L4', 1528)]
ALIAS = {'hông': 'không', 'hổng': 'không', 'tui': 'tôi', 'thiệt': 'thật'}
os.chdir(os.path.join(os.path.dirname(__file__), '..', '..'))
a = sys.argv[1:]
PASS = float(a[a.index('--pass') + 1]) if '--pass' in a else 90
VAR = a[a.index('--variant') + 1] if '--variant' in a else 'south'
files = [x for x in a if x.endswith('.json')] or sorted(glob.glob(f'assets/data/dialogues/{VAR}/R1/*/*.json'))
rank = {w['word'].lower(): w['rank'] for w in json.load(open('assets/data/freq/freq_vi.json', encoding='utf-8'))['words']}
for k, v in ALIAS.items():
    if v in rank: rank[k] = min(rank.get(k, 99999), rank[v])
maxn = max(len(k.split()) for k in rank)


def toks(t):
    syl = re.sub(r"[^\w\s]", ' ', re.sub(r'\{name\}', '', t).lower()).split(); o = []; i = 0
    while i < len(syl):
        for n in range(min(maxn, len(syl) - i), 0, -1):
            c = ' '.join(syl[i:i + n])
            if c in rank or n == 1: o.append((c, rank.get(c, 99999))); i += n; break
    return o


rows = []
for fn in files:
    d = json.load(open(fn, encoding='utf-8'))
    T = [x for t in d['turns'] for x in toks(t['tl'])]
    cov = [round(sum(r <= e for _, r in T) / len(T) * 100, 1) for _, e in ENDS]
    lv = next((n for (n, _), c in zip(ENDS, cov) if c >= PASS), 'L4 밖')
    out = sorted({w for w, r in T if r > 1528})
    rows.append([d['id'], d.get('title', ''), '·'.join(d.get('domain', [])), len(d['turns']), len(T), lv, *cov, len(out), ' '.join(out)])
rows.sort(key=lambda r: ([n for n, _ in ENDS] + ['L4 밖']).index(r[5]) * 1000 - r[8])
dst = f'data/review/cliff_classify_{VAR}.csv'
csv.writer(open(dst, 'w', encoding='utf-8-sig', newline='')).writerows(
    [['id', 'title', 'domain', 'turns', 'words', 'level', *[n + '%' for n, _ in ENDS], 'beyond_L4', 'beyond_words']] + rows)
from collections import Counter
c = Counter(r[5] for r in rows)
print(f'{len(rows)}편 · 기준 {PASS:g}% →', ' · '.join(f'{n} {c[n]}' for n in [x for x, _ in ENDS] + ['L4 밖'] if c[n]), '→', dst)
