#!/usr/bin/env python3
"""절벽 낱말 뜻풀이 더하기. 뜻 파일(낱말=뜻|낱말=뜻 …)과 제외 파일(낱말=이유|…)을 data/review/cliff_gloss_vi.csv 에 더하고
cliff_words_2888.csv · cliff_words_all.csv 에 반영한다. 독음은 음절 독음(assets/data/freq/freq_vi.json·지금 뜻 파일)에서 이어 붙인다.
  python3 tools/freq/cliff_gloss_add_vi.py <뜻.txt> [<제외.txt>]"""
import csv, json, sys, os
os.chdir(os.path.join(os.path.dirname(__file__), '..', '..'))
GP = 'data/review/cliff_gloss_vi.csv'
g = {r['word']: r for r in csv.DictReader(open(GP, encoding='utf-8-sig'))}
rd = {w['word'].lower(): w['reading'] for w in json.load(open('assets/data/freq/freq_vi.json', encoding='utf-8'))['words']}
for r in g.values():                               # 한 음절 낱말의 독음도 쓴다
    if r['reading'] and ' ' not in r['word']: rd.setdefault(r['word'], r['reading'])
EXTRA = dict(kv.split('=') for kv in (open(sys.argv[3], encoding='utf-8').read().split() if len(sys.argv) > 3 else []))   # 음절=독음
rd.update(EXTRA)
pairs = lambda p: [x.split('=', 1) for x in open(p, encoding='utf-8').read().replace('\n', '').split('|') if '=' in x]
miss = set()
for w, k in pairs(sys.argv[1]):
    parts = w.replace('-', ' ').split(); miss |= {x for x in parts if x not in rd}
    g[w] = {'word': w, 'reading': ' '.join(rd.get(x, '?') for x in parts), 'ko': k, 'exclude': ''}
for w, y in (pairs(sys.argv[2]) if len(sys.argv) > 2 else []):
    g[w] = {'word': w, 'reading': '', 'ko': '', 'exclude': y}
if miss: sys.exit('독음 없는 음절(셋째 인자 파일에 음절=독음 으로): ' + ' '.join(sorted(miss)))
w_ = csv.DictWriter(open(GP, 'w', encoding='utf-8-sig', newline=''), fieldnames=['word', 'reading', 'ko', 'exclude']); w_.writeheader(); w_.writerows(g.values())
for p in ('data/review/cliff_words_all.csv', 'data/review/cliff_words_2888.csv'):
    R = list(csv.DictReader(open(p, encoding='utf-8-sig')))
    for r in R:
        x = g.get(r['word'])
        if not x or r['status'] == '학습범위 밖': continue
        if x['exclude']: r['status'] = '제외'; r['reason'] = x['exclude']; r['reading'] = r['ko'] = ''
        else: r['reading'] = x['reading']; r['ko'] = x['ko']
    with open(p, 'w', encoding='utf-8-sig', newline='') as fh:
        o = csv.DictWriter(fh, fieldnames=R[0].keys()); o.writeheader(); o.writerows(R)
R = list(csv.DictReader(open('data/review/cliff_words_2888.csv', encoding='utf-8-sig')))
print({l: (sum(r['level'] == l and r['status'] == '학습' for r in R), sum(r['level'] == l and r['status'] == '학습' and not r['ko'] for r in R)) for l in ('L0A', 'L0B', 'L1', 'L2', 'L3', 'L4')}, '제외', sum(r['status'] == '제외' for r in R))
