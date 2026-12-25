#!/usr/bin/env python3
"""토크버스 필수 회화(data/newconv/tv/tv.txt + tv_06_10.txt, 12-25 두 파일) → 앱 편 파일 assets/data/dialogues/south/R1/essential/tv_0N.json + index.json 맨 앞.
  <simplemma 가 있는 python> tools/newconv/tv_build_el.py
편마다 cliff L1 · series 「토크버스 필수 회화」(앱이 이 값으로 L1 주제 목록 맨 위 줄·★ 필수 뱃지를 붙인다 — 편 id 는 코드에 없음) · free · 끝줄 twist.
독음·낱말 칩은 app_build_el.py 와 같은 규칙(translit_el.hangul · coverage_el.lemmas). 2026-12-14 uk 전달 사용자 지시."""
import json, re, sys, pathlib, importlib.util, unicodedata
R = pathlib.Path(__file__).resolve().parents[2]
sys.path.insert(0, str(R / 'tools/freq')); from translit_el import hangul
sys.argv = sys.argv[:1]
spec = importlib.util.spec_from_file_location('cov', R / 'tools/newconv/coverage_el.py'); V = importlib.util.module_from_spec(spec); spec.loader.exec_module(V)
OUT = R / 'assets/data/dialogues/south'
SERIES = '토크버스 필수 회화'
GR = re.compile(r"[α-ωάέήίόύώϊϋΐΰςΑ-ΩΆΈΉΊΌΎΏ]+")


def reading(el):
    return GR.sub(lambda m: hangul(m.group(0)), el).replace(';', '?')


def chips(el, names):
    out, seen = [], set()
    for tok in GR.findall(unicodedata.normalize('NFC', el.replace('{name}', ' '))):
        lm = V.lemmas(tok.lower(), names)
        if len(lm) != 1 or lm[0] in seen: continue
        w = lm[0]
        if any(w in V.POOL[b] for b in ('L1', 'L2', 'L3')): seen.add(w); out.append([tok.rstrip("'"), w, hangul(w)])
    return out


eps, cur = [], None
lines = [l for f in ('tv.txt', 'tv_06_10.txt') if (R / 'data/newconv/tv' / f).exists()
         for l in open(R / 'data/newconv/tv' / f, encoding='utf-8')]
for l in lines:
    l = l.rstrip('\n')
    if l.startswith('#주제|') and cur: cur['level'] = l.split('|')[3].strip() if len(l.split('|')) > 3 else 'L1'; continue
    if not l or l.startswith('#'): continue
    if l.startswith('@'):
        i, b, bko, bg, title, scene = l[1:].split('|')
        cur = {'id': i, 'b': b, 'bko': bko, 'bg': bg, 'title': title, 'scene': scene, 'turns': [], 'expr': [], 'level': 'L1'}; eps.append(cur)
    elif l.startswith('+|'): cur['expr'].append(l.split('|')[1:])
    else:
        s, el, ko = l.split('|'); cur['turns'].append((s, el, ko))
files = []
for ep in eps:
    names = {unicodedata.normalize('NFC', ep['b'].lower())}
    n = len(ep['turns'])
    turns = [{'num': k, 'speaker': s, 'tl': el, 'rd': reading(el), 'ko': ko, 'note': '', 'tags': [], 'twist': k == n, 'lemmas': chips(el, names)}
             for k, (s, el, ko) in enumerate(ep['turns'], 1)]
    j = {'id': ep['id'], 'region': 'R1', 'variant': 'south', 'place': 'life', 'domain': ['life'], 'title': ep['title'], 'emoji': '⭐',
         'scene': ep['scene'], 'speakers': {'A': '{name}', 'B': ep['bko']}, 'register': 'polite', 'flags': [],
         'expressions': [x[0] for x in ep['expr']], 'expr_notes': [{'el': x[0], 'ko': x[1], 'use': x[2]} for x in ep['expr']],
         'b_gender': ep['bg'], 'cliff': 'L1',  # 필수 회화는 단계와 상관없이 L1 맨 위 한 줄에 모은다 (주제 줄의 L2 는 원고 메모)
         'series': SERIES, 'free': True, 'turns': turns}
    p = OUT / 'R1/essential' / f"{ep['id']}.json"; p.parent.mkdir(parents=True, exist_ok=True)
    p.write_text(json.dumps(j, ensure_ascii=False, indent=1) + '\n', encoding='utf-8'); files.append(f"R1/essential/{ep['id']}.json")
idx = json.load(open(OUT / 'index.json', encoding='utf-8'))
rest = [e for e in idx['episodes'] if not e.startswith('R1/essential/')]
(OUT / 'index.json').write_text(json.dumps({'episodes': files + rest}, ensure_ascii=False, indent=1) + '\n', encoding='utf-8')
print(len(files), '편', [len(e['turns']) for e in eps], '칩', [sum(len(t[1].split()) for t in e['turns']) for e in eps])
