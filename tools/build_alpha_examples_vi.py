#!/usr/bin/env python3
"""글자와 발음 예시 낱말(사용자 2026-12-02 「L0 L1 단어를 아주 많이」「성조별 예시단어를 다」「없으면 L2 L3 L4에서라도」「되도록이면 L1까지만」).
vi_sounds.json 칸마다 examples(그 글자가 든 한 음절 낱말, L0·L1 우선 최대 12개)와 tones(성조 여섯 개마다 한 낱말)를 채운다.
낱말 = data/review/cliff_words_2888.csv 의 학습 낱말. 소리 파일 이름 f = w<번호>(tools/tts/alpha_vbee.py 가 만든다)."""
import csv, json, os, unicodedata as U
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MAX = 12
PER = 4  # 성조 하나에 보여 줄 낱말 수
rows = [x for x in csv.DictReader(open(f'{R}/data/review/cliff_words_2888.csv', encoding='utf-8-sig')) if x['status'] == '학습']
one = [x for x in rows if ' ' not in x['word'] and x['word'].isalpha() and x['word'] == x['word'].lower()]
low = lambda x: x['level'] in ('L0A', 'L0B', 'L1')
TONES = [('ngang', None), ('huyen', '̀'), ('sac', '́'), ('hoi', '̉'), ('nga', '̃'), ('nang', '̣')]
MARK = {m: k for k, m in TONES if m}


def nob(s):  # 성조 부호만 뗀다(ă â ê ô ơ ư 의 부호는 둔다)
    return U.normalize('NFC', ''.join(c for c in U.normalize('NFD', s) if c not in MARK))


def tone(s):
    for c in U.normalize('NFD', s):
        if c in MARK:
            return MARK[c]
    return 'ngang'


INI = ['ngh', 'ng', 'nh', 'gh', 'gi', 'kh', 'ph', 'qu', 'th', 'tr', 'ch', 'b', 'c', 'd', 'đ', 'g', 'h', 'k', 'l', 'm', 'n', 'p', 'q', 'r', 's', 't', 'v', 'x']
FIN = ['ng', 'nh', 'ch', 'n', 'm', 't', 'c', 'p']


def ini(w):
    b = nob(w)
    return next((i for i in INI if b.startswith(i)), '')


def fin(w):
    b = nob(w)
    return next((f for f in FIN if b.endswith(f) and len(b) > len(f)), '')


def nuc(w):
    b = nob(w); i = ini(w); f = fin(w)
    if i == 'gi' and len(b) - len(f) == 2:  # gì = g + i
        i = 'g'
    return b[len(i):len(b) - len(f) if f else len(b)]


def ko(x):
    s = x['ko'].split('·')[0].split('(')[0].strip()
    return s or x['ko']


p = f'{R}/assets/data/alphabet/vi_sounds.json'; raw = open(p, encoding='utf-8').read(); d = json.loads(raw)
ids = {}
def item(x):
    f = ids.setdefault(x['word'], f'w{len(ids):03d}')
    return {'w': x['word'], 'ko': ko(x), 'rd': x['reading'], 'lv': x['level'][:2], 'f': f}

stat = []
for u in d['units']:
    g, gl = u['group'], u['glyph']
    if g == 'vowel':
        ok = lambda w: nuc(w) == gl
    elif g in ('consonant', 'digraph'):
        ok = lambda w: ini(w) == ('qu' if gl == 'q' else gl)  # q 는 늘 qu 로만 쓴다
    elif g == 'final':
        ok = lambda w: fin(w) == gl[1:]
    else:
        tk = u['key'][2:]
        ok = lambda w: tone(w) == tk
    c = [x for x in one if ok(x['word'])]
    first = [x for x in c if x['word'] == u['example']]
    pool = first + [x for x in c if low(x) and x not in first]
    if len(pool) < 4:  # L0·L1 에 모자라면 L2~L4 에서
        pool += [x for x in c if not low(x)][:4 - len(pool)]
    u['examples'] = [item(x) for x in pool[:MAX]]
    if g == 'tone':
        u['tones'] = {}
    else:
        t = {}
        for k, _ in TONES:
            if g == 'final' and gl in ('-t', '-c', '-ch', '-p') and k not in ('sac', 'nang'):
                continue  # 막히는 받침은 sắc·nặng 두 성조뿐
            cc = [x for x in c if tone(x['word']) == k]
            pick = [x for x in cc if low(x)][:PER] or cc[:1]  # L0·L1 에서 PER 개까지, 없으면 L2~L4 에서 하나
            if pick:
                t[k] = [item(x) for x in pick]
        u['tones'] = t
    stat.append((gl, len(u['examples']), sum(1 for e in u['examples'] if e['lv'] not in ('L0', 'L1')), ''.join('o' if k in u['tones'] else '-' for k, _ in TONES)))
d['meta']['words'] = {v: k for k, v in ids.items()}  # 소리 파일 이름 → 낱말
open(p, 'w', encoding='utf-8').write(json.dumps(d, ensure_ascii=False, indent=2 if raw.startswith('{\n  ') else 1) + '\n')
print('낱말', len(ids))
for s in stat:
    print(s)
