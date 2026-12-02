#!/usr/bin/env python3
"""회화를 절벽구간으로 분류한다(2026-12-01). 편마다 「그 구간까지 익히면 대사 낱말의 몇 %를 아는가」를 재고,
PASS(기본 90)% 를 넘고 그 구간 밖 낱말 종류가 MAXOUT(기본 4)개 이하인 첫 구간을 그 편의 단계로 본다. 새 대사를 받을 때 구간 검사로도 쓴다.

  python3 tools/freq/cliff_classify_vi.py [--pass 90] [--variant south] [편.json ...]   → data/review/cliff_classify_<variant>.csv

낱말 = 빈도표의 낱말 단위(여러 음절 낱말은 긴 것부터 맞춤, 표에 없는 조각은 음절 하나씩). 남부형은 표준형과 같은 낱말로 센다(ALIAS).
"""
import csv, glob, json, os, re, sys

ENDS = [('L0A', 93), ('L0B', 120), ('L1', 525), ('L2', 879), ('L3', 1688), ('L4', 2888)]   # 2026-12-02 확정(낱말 단위)
ALIAS = {'hông': 'không', 'hổng': 'không', 'tui': 'tôi', 'thiệt': 'thật'}
os.chdir(os.path.join(os.path.dirname(__file__), '..', '..'))
a = sys.argv[1:]
PASS = float(a[a.index('--pass') + 1]) if '--pass' in a else 90
MAXOUT = int(a[a.index('--maxout') + 1]) if '--maxout' in a else 4   # 그 구간 밖 낱말 종류가 이보다 많으면 위 구간으로(2026-12-02 사용자 「절벽구간 외의 단어가 많이 나오니 L3·L4 에」)
VAR = a[a.index('--variant') + 1] if '--variant' in a else 'south'
files = [x for x in a if x.endswith('.json')] or sorted(glob.glob(f'assets/data/dialogues/{VAR}/R1/*/*.json'))
rank = {r['word']: int(r['rank']) for r in csv.DictReader(open('data/review/cliff_words_all.csv', encoding='utf-8-sig'))}   # 낱말 단위 빈도표(tools/freq/cliff_levels.py 와 같은 표)
for k, v in ALIAS.items():
    if v in rank: rank[k] = min(rank.get(k, 99999), rank[v])


try:
    from underthesea import word_tokenize          # 빈도표를 만든 것과 같은 낱말 나누기(~/.venvs/vi-seg2/bin/python 으로 돌릴 것)
except ImportError:
    sys.exit('underthesea 가 없습니다 — ~/.venvs/vi-seg2/bin/python tools/freq/cliff_classify_vi.py 로 돌리세요')


def toks(t):
    o = []
    for sent in re.split(r'[.!?…;:,"“”()\[\]—–]+', re.sub(r'\{name\}', '', t)):
        for w in word_tokenize(sent.strip()) if sent.strip() else []:
            w = w.strip(" -'").lower()
            if w and re.match(r"^[a-zA-ZÀ-ỹĐđ]+(?:[-' ][a-zA-ZÀ-ỹĐđ]+)*$", w): o.append((w, rank.get(w, 99999)))
    return o


rows = []
for fn in files:
    d = json.load(open(fn, encoding='utf-8'))
    T = [x for t in d['turns'] for x in toks(t['tl'])]
    cov = [round(sum(r <= e for _, r in T) / len(T) * 100, 1) for _, e in ENDS]
    outs = [len({w for w, r in T if r > e}) for _, e in ENDS]
    lv = next((n for (n, _), c, o in zip(ENDS, cov, outs) if c >= PASS and o <= MAXOUT), 'L4 밖')
    out = sorted({w for w, r in T if r > 2888})
    rows.append([d['id'], d.get('title', ''), '·'.join(d.get('domain', [])), len(d['turns']), len(T), lv, *cov, len(out), ' '.join(out)])
rows.sort(key=lambda r: ([n for n, _ in ENDS] + ['L4 밖']).index(r[5]) * 1000 - r[8])
dst = f'data/review/cliff_classify_{VAR}.csv'
csv.writer(open(dst, 'w', encoding='utf-8-sig', newline='')).writerows(
    [['id', 'title', 'domain', 'turns', 'words', 'level', *[n + '%' for n, _ in ENDS], 'beyond_L4', 'beyond_words']] + rows)
from collections import Counter
c = Counter(r[5] for r in rows)
print(f'{len(rows)}편 · 기준 {PASS:g}% · 구간 밖 {MAXOUT}종 이하 →', ' · '.join(f'{n} {c[n]}' for n in [x for x, _ in ENDS] + ['L4 밖'] if c[n]), '→', dst)
