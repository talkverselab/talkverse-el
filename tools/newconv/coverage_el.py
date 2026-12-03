#!/usr/bin/env python3
"""회화 밑글·검토본의 절벽구간 커버율을 센다(uk 공지 12-03 3f9a82f5).
  ~/corpus/el/venv/bin/python tools/newconv/coverage_el.py data/newconv/draft/l1.txt [더 많은 파일…] [--ep] [--miss L1]
- 낱말은 원형(기본형)으로 센다: tools/freq/lemma_el.py 의 OVERRIDE → simplemma(el). 빈도표와 같은 묶기.
- 구간 = assets/data/cliff/words_el.json 의 순위(확정 12-03: L0 1~41 · L1 ~253 · L2 ~824 · L3 ~1,518). 제외 낱말은 분모에서 뺀다.
- --ep: 편마다 레벨 밖 낱말(그 편 레벨보다 위 구간 + 목록에 없는 낱말)을 보인다. 이름·{name} 은 빼고 센다.
- --miss L1: 그 구간에서 아직 안 나온 낱말을 보인다(다음 편에 넣을 것).
파일 줄 형식(uz 와 같음): @id|B|제목|장면 · 화자|그리스어|한국어[|출처] · +|표현|뜻|쓰임."""
import json, re, sys, unicodedata, pathlib, importlib.util
import simplemma
ROOT = pathlib.Path(__file__).resolve().parents[2]
spec = importlib.util.spec_from_file_location('lemma_el', ROOT / 'tools/freq/lemma_el.py'); L = importlib.util.module_from_spec(spec); spec.loader.exec_module(L)
W = json.load(open(ROOT / 'assets/data/cliff/words_el.json', encoding='utf-8'))['words']
ENDS = [('L0', 41), ('L1', 253), ('L2', 824), ('L3', 1518)]
def band(rank):
    for n, e in ENDS:
        if rank <= e: return n
    return '밖'
RANK = {x['word']: x['rank'] for x in W}
EXCL = {x['word'] for x in W if x.get('x') and x['x'] != '학습범위 밖'}
LV = ['L0', 'L1', 'L2', 'L3']
POOL = {n: {x['word'] for x in W if band(x['rank']) == n and not x.get('x')} for n in LV}
NAMES = {w for l in open(ROOT / 'data/newconv/names.txt', encoding='utf-8') if not l.startswith('#') for w in l.split()}
ALIAS = {'φέρω': 'φέρνω', 'ακούγω': 'ακούω', 'περνώ': 'περνάω', 'στέλλω': 'στέλνω', 'κακό': 'κακός', 'βρίσκομαι': 'βρίσκω', 'καθίζω': 'κάθομαι',
         'αδέλφια': 'αδελφός', 'σάββατο': 'σάββατο', 'ελληνικά': 'ελληνικός'}
SKIP = {'χαχα', 'μμμ'}
TOK = re.compile(r"[α-ωάέήίόύώϊϋΐΰς]+(?:'(?=\s|$))?")


def lemmas(text, names=()):
    text = re.sub(r'\{name\}', ' ', text)
    out = []
    for t in TOK.findall(unicodedata.normalize('NFC', text.lower())):
        t = t.rstrip("'")
        if t in names or t in NAMES or t in SKIP: continue
        if t in L.OVERRIDE: out += L.OVERRIDE[t]; continue
        cand = [t]
        acc = [i for i, ch in enumerate(t) if ch in L.ACCENTED]
        if len(acc) >= 2: i = acc[-1]; cand.append(t[:i] + L.deacc(t[i]) + t[i + 1:])
        for c in cand:
            if c in RANK: out.append(c); break
            lm = simplemma.lemmatize(c, lang='el').lower(); lm = ALIAS.get(lm, lm)
            if lm in RANK or c == cand[-1]:
                out.append(lm); break
    return out


def episodes(paths):
    eps, cur = [], None
    for p in paths:
        for l in open(p, encoding='utf-8'):
            l = l.rstrip('\n')
            if not l or l.startswith('#'): continue
            if l.startswith('@'):
                i, b, title, scene = l[1:].split('|')[:4]
                cur = {'id': i, 'b': b, 'title': title, 'lines': []}; eps.append(cur)
            elif l.startswith('+|'): continue
            else: cur['lines'].append(l.split('|')[1])
    return eps


def main(a):
    paths = [x for x in a if not x.startswith('--') and x not in LV]
    eps = episodes(paths); seen = set(); lvl_of = lambda i: 'L1' if i.startswith('l1') else 'L2' if i.startswith('l2') else 'L3'
    for ep in eps:
        names = {unicodedata.normalize('NFC', ep['b'].lower())}
        ls = lemmas(' '.join(ep['lines']), names); seen |= set(ls)
        if '--ep' in a:
            top = LV.index(lvl_of(ep['id']))
            out = sorted({w for w in ls if w not in RANK or (band(RANK[w]) in LV and LV.index(band(RANK[w])) > top) or band(RANK.get(w, 99999)) == '밖'})
            new = sorted({w for w in ls if w in POOL[lvl_of(ep['id'])]})
            ow = ' '.join(f'{w}({RANK.get(w, "-")})' for w in out)
            print(f"{ep['id']}: 밖 {len(out)} {ow} | {lvl_of(ep['id'])} 낱말 {len(new)}")
    print(f'편 {len(eps)}')
    for n in LV:
        hit = len(POOL[n] & seen); print(f'{n}: {hit}/{len(POOL[n])} = {hit / len(POOL[n]) * 100:.1f}%')
    if '--miss' in a:
        n = a[a.index('--miss') + 1]
        print(f'{n} 안 나온 낱말:', ' '.join(sorted(POOL[n] - seen, key=lambda w: RANK[w])))


if __name__ == '__main__':
    main(sys.argv[1:])
