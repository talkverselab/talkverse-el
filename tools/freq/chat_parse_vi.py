#!/usr/bin/env python3
"""받아 온 회화 원고(## 제목 / 반전: / A: 남부 // 북부 | 한국어) → JSON, 편마다 절벽구간 낱말 범위를 잰다.
  ~/.venvs/vi-seg2/bin/python tools/freq/chat_parse_vi.py <묶음 이름> <끝 순위> <원고.md ...>   → data/review/<묶음>/parsed.json"""
import csv, json, re, sys, os
from underthesea import word_tokenize
os.chdir(os.path.join(os.path.dirname(__file__), '..', '..'))
name, cap, files = sys.argv[1], int(sys.argv[2]), sys.argv[3:]
rank = {r['word']: int(r['rank']) for r in csv.DictReader(open('data/review/cliff_words_all.csv', encoding='utf-8-sig'))}
for k, v in {'hông': 'không', 'hổng': 'không', 'tui': 'tôi', 'thiệt': 'thật'}.items(): rank[k] = min(rank.get(k, 10**6), rank[v])


def toks(t):
    o = []
    for s in re.split(r'[.!?…;:,"“”()\[\]—–]+', t):
        for w in (word_tokenize(s.strip()) if s.strip() else []):
            w = w.strip(" -'").lower()
            if w and re.match(r"^[a-zA-ZÀ-ỹĐđ]+(?:[-' ][a-zA-ZÀ-ỹĐđ]+)*$", w): o.append(w)
    return o


eps = []
for f in files:
    L = [l.strip() for l in open(f, encoding='utf-8').read().split('\n')]
    for i, l in enumerate(L):
        if not l.startswith('반전:'): continue
        j = i - 1
        while j >= 0 and not L[j]: j -= 1
        turns = []
        for m in L[i + 1:]:
            if m.startswith('반전:'): break
            g = re.match(r'^([AB]):\s*(.+?)\s*//\s*(.+?)\s*\|\s*(.+)$', m)
            if g: turns.append({'sp': g.group(1), 'vi': g.group(2), 'vi_n': g.group(3), 'ko': g.group(4)})
        T = [w for t in turns for w in toks(t['vi'])]
        e = {'src': os.path.basename(f), 'title': re.sub(r'^[#\d.\s]+', '', L[j]), 'twist': l[3:].strip(), 'lines': turns, 'words': len(T),
             'cov': round(sum(rank.get(w, 10**6) <= cap for w in T) / max(len(T), 1) * 100), 'out': sorted({w for w in T if rank.get(w, 10**6) > cap})}
        eps.append(e)
json.dump(eps, open(f'data/review/{name}/parsed.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
for e in eps: print(len(e['lines']), e['words'], f"{e['cov']}%", e['title'], '|', ' '.join(e['out']))
print(len(eps), '편')
