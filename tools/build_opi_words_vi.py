#!/usr/bin/env python3
"""말하기 시험(OPI·OPIc) 낱말 묶음 → assets/data/wordsets/opi_vi.json.
  python3 tools/build_opi_words_vi.py <단원별 낱말 json>
입력(저장소 밖 작업 폴더): {"units":[{"group","title","words":[{"vi","ko","lv"}]}]}. 독음은 회화·단어표에서 음절별로 붙이고, 없는 음절이 있으면 비운다."""
import json, os, re, sys, glob, collections
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
P = '"\'“”().,!?…:;—-~'
D = {}
for w in json.load(open(f'{R}/assets/data/freq/freq_vi.json', encoding='utf-8'))['words']:
    if w.get('reading') and ' ' not in w['word']:
        D[w['word'].lower()] = w['reading']
c = collections.defaultdict(collections.Counter)
for f in glob.glob(f'{R}/assets/data/dialogues/south/R1/*/*.json'):
    for t in json.load(open(f, encoding='utf-8'))['turns']:
        x, y = t.get('tl', '').split(), t.get('rd', '').split()
        if x and len(x) == len(y):
            for u, v in zip(x, y):
                if u.strip(P) and v.strip(P):
                    c[u.strip(P).lower()][v.strip(P)] += 1
for k, v in c.items():
    D[k] = v.most_common(1)[0][0]

D.update({'đọc': '독'})   # 회화 독음이 어긋나 있는 음절


def read(vi):
    out = []
    for s in re.sub(r'\(.*?\)', '', vi).split():
        k = s.strip(P).lower()
        if not k:
            continue
        if k not in D:
            return ''
        out.append(D[k])
    return ' '.join(out)


src = json.load(open(sys.argv[1], encoding='utf-8'))['units']
units = []; n = miss = 0
for u in src:
    seen = set(); ws = []
    for w in u.get('words', []):
        vi = w['vi'].strip(); ko = w.get('ko', '').strip()
        if not vi or not ko or vi.lower() in seen:
            continue
        seen.add(vi.lower()); rd = read(vi); n += 1; miss += not rd
        ws.append({'word': vi, 'ko': ko, 'reading': rd})
    if ws:
        units.append({'group': u['group'], 'title': u['title'], 'words': ws})
json.dump({'units': units}, open(f'{R}/assets/data/wordsets/opi_vi.json', 'w', encoding='utf-8'), ensure_ascii=False, separators=(',', ':'))
print('단원', len(units), '낱말', n, '독음 없음', miss)
