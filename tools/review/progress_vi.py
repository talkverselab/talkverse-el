#!/usr/bin/env python3
"""진행률 페이지(레벨별 회화·낱말, 회화별 구간 낱말 커버율)를 만든다 → 인자로 준 HTML 파일(아티팩트로 올린다).
  ~/.venvs/vi-seg2/bin/python tools/review/progress_vi.py <머리(스타일) HTML> <출력 HTML>
먼저 tools/freq/cliff_classify_vi.py 를 돌려 둘 것."""
import csv, json, glob, re, os, sys, html, collections, datetime
from underthesea import word_tokenize
os.chdir(os.path.join(os.path.dirname(__file__), '..', '..'))
e = html.escape
W = list(csv.DictReader(open('data/review/cliff_words_2888.csv', encoding='utf-8-sig')))
LV = ['L0', 'L1', 'L2', 'L3', 'L4']; lvw = lambda r: 'L0' if r['level'] in ('L0A', 'L0B') else r['level']
col = {'L0': 'c0', 'L1': 'c2', 'L2': 'c3', 'L3': 'c5', 'L4': 'c6', '밖': 'c4'}
al = {'hông': 'không', 'hổng': 'không', 'tui': 'tôi', 'thiệt': 'thật'}


def toks(t):
    o = []
    for s in re.split(r'[.!?…;:,"“”()\[\]—–]+', re.sub(r'\{name\}', '', t)):
        for w in (word_tokenize(s.strip()) if s.strip() else []):
            w = w.strip(" -'").lower()
            if w: o.append(al.get(w, w))
    return o


C = {r['id']: r for r in csv.DictReader(open('data/review/cliff_classify_south.csv', encoding='utf-8-sig'))}
done = set(open(os.path.expanduser('~/tts_work/vin/done.txt')).read().split())
north = {os.path.basename(f)[:-5] for f in glob.glob('assets/data/dialogues/north/R1/*/*.json')}
idx = [os.path.basename(p)[:-5] for p in json.load(open('assets/data/dialogues/south/index.json'))['episodes']]
D = {l: collections.Counter() for l in LV}; seen = {l: set() for l in LV}; eps = []; dom = {}
for fn in glob.glob('assets/data/dialogues/south/R1/*/*.json'):
    d = json.load(open(fn)); i = d['id']
    if i not in idx: continue
    l = d.get('cliff', 'L4'); c = D[l]; dom[i] = d['domain'][0]; c['n'] += 1; c['chat'] += d['domain'] == ['chat']; c['love'] += 'love' in d['domain']
    c['north'] += i in north; c['naudio'] += (i in north and i in done)
    for t in d['turns']: seen[l] |= set(toks(t['tl']))
    eps.append((l, C[i]))
l0 = set()
for st in json.load(open('assets/data/sentences/vi_l0_sentences.json'))['sets']:
    for x in st['sentences']: l0 |= set(toks(x['vi']))
allseen = set().union(*seen.values()) | l0; cum = set(l0); WS = {}
for l in LV:
    ws = [r for r in W if lvw(r) == l]; learn = [r['word'] for r in ws if r['status'] == '학습']; cum |= seen[l]
    WS[l] = dict(total=len(ws), learn=len(learn), ex=len(ws) - len(learn), upto=sum(w in cum for w in learn), any=sum(w in allseen for w in learn))
meter = lambda a, b, c: f'<div class="mt"><span class="{c}" style="width:{(a / b * 100 if b else 0):.0f}%"></span></div><span class="mv">{a}/{b} · {(a / b * 100 if b else 0):.0f}%</span>'
dr = ''.join(f'<tr><th><span class="dot {col[l]}"></span>{l}</th><td>{D[l]["n"]}</td><td>{D[l]["n"] - D[l]["chat"]} · {D[l]["chat"]}</td><td>{D[l]["love"]}</td><td class="m">{meter(D[l]["north"], D[l]["n"], col[l])}</td><td class="m">{meter(D[l]["naudio"], D[l]["n"], col[l])}</td></tr>' for l in LV[1:])
dn = lambda l: '문장 235개' if l == 'L0' else f'{D[l]["n"]}편'
wr = ''.join(f'<tr><th><span class="dot {col[l]}"></span>{l}</th><td>{dn(l)}</td><td>{WS[l]["learn"]:,}</td><td>{WS[l]["ex"]}</td><td class="m">{meter(WS[l]["upto"], WS[l]["learn"], col[l])}</td><td class="m">{meter(WS[l]["any"], WS[l]["learn"], col[l])}</td></tr>' for l in LV)
DK = {'travel': '여행', 'life': '생활', 'love': '연애', 'friends': '친구', 'work': '일', 'culture': '문화', 'study': '공부', 'chat': '채팅'}


def eprow(r):
    a = [float(r[k]) for k in ('L0B%', 'L1%', 'L2%', 'L3%', 'L4%')]; sh = [a[0], a[1] - a[0], a[2] - a[1], a[3] - a[2], a[4] - a[3], 100 - a[4]]
    bar = ''.join(f'<span class="{col[k]}" style="width:{v:.1f}%" title="{k} {v:.0f}%"></span>' for k, v in zip(LV + ['밖'], sh) if v > 0)
    return f'<tr><th>{e(r["title"])}<span class="sub">낱말 {r["words"]}개</span></th><td class="bw"><div class="sb">{bar}</div></td>' + ''.join(f'<td>{v:.0f}</td>' for v in sh) + '</tr>'


TH = '<thead><tr><th>편</th><th style="text-align:left">낱말이 속한 구간</th><th>L0</th><th>L1</th><th>L2</th><th>L3</th><th>L4</th><th>밖</th></tr></thead>'
secs = ''
for l in LV[1:]:
    x = [r for ll, r in eps if ll == l]
    if not x:
        secs += f'<details class="lv"><summary><span class="dot {col[l]}"></span><b>{l} 회화</b><span class="sm">0편</span></summary></details>'; continue
    if l != 'L4':
        rows = ''.join(eprow(r) for r in sorted(x, key=lambda z: -float(z['L1%'])))
        secs += f'<details class="lv"{" open" if l == "L1" else ""}><summary><span class="dot {col[l]}"></span><b>{l} 회화</b><span class="sm">{len(x)}편</span></summary><div class="tw"><table class="ep">{TH}<tbody>{rows}</tbody></table></div></details>'
        continue
    inner = ''
    for k, name in DK.items():
        y = [r for r in x if dom[r['id']] == k]
        if not y: continue
        rows = ''.join(eprow(r) for r in sorted(y, key=lambda z: -float(z['L1%'])))
        inner += f'<details class="lv" style="margin-left:14px"><summary><b>{name}</b><span class="sm">{len(y)}편</span></summary><div class="tw"><table class="ep">{TH}<tbody>{rows}</tbody></table></div></details>'
    dsum = ' · '.join(f'{name} {sum(dom[r["id"]] == k for r in x)}' for k, name in DK.items() if any(dom[r["id"]] == k for r in x))
    secs += f'<details class="lv" open><summary><span class="dot {col[l]}"></span><b>{l} 회화</b><span class="sm">{len(x)}편 · {dsum}</span></summary>{inner}</details>'
head = open(sys.argv[1], encoding='utf-8').read(); style = head[head.index('<meta'):head.index('<main>')]
css = '''<style>.mt{display:inline-block;width:70px;height:8px;border-radius:4px;background:var(--line);overflow:hidden;vertical-align:middle;margin-right:6px}.mt span{display:block;height:100%}.mv{font-size:12px;color:var(--mut)}td.m{white-space:nowrap;text-align:left}
.sb{display:flex;height:12px;border-radius:3px;overflow:hidden;min-width:160px}.sb span{display:block;height:100%}td.bw{width:38%;min-width:170px}table.ep th{font-weight:500;white-space:normal;min-width:150px}.sub{display:block;font-size:11px;color:var(--mut);font-weight:400}table.ep td{font-size:12px;color:var(--mut)}</style>'''
legend = '<div class="leg">' + ''.join(f'<span><span class="dot {col[k]}"></span>{k if k != "밖" else "학습범위 밖"}</span>' for k in LV + ['밖']) + '</div>'
now = datetime.datetime.now().strftime('%Y년 %-m월 %-d일 %H:%M')
tot = sum(D[l]['n'] for l in LV)
page = '<title>베트남어 진행률</title>\n' + re.sub(r'<title>.*?</title>', '', style) + css + f'''<main>
<header><h1>베트남어 진행률</h1>
<p class="mut">{now} 기준입니다. 확정한 절벽구간 다섯 단계(L0 1~120위 · L1 ~525 · L2 ~879 · L3 ~1,688 · L4 ~2,888위, 낱말 단위)로 회화와 낱말이 어디까지 됐는지 정리했습니다. 회화는 남부 {tot}편입니다.</p></header>
<section><h2>레벨별 회화</h2>
<div class="tw"><table><thead><tr><th>레벨</th><th>편 수</th><th>기존 · 새 채팅</th><th>연애 편</th><th style="text-align:left">북부판 대사</th><th style="text-align:left">북부 음성</th></tr></thead><tbody>{dr}</tbody></table></div>
<p class="mut" style="margin-top:10px">옛 회화 125편은 장면(여행·생활·연애 등)을 먼저 정하고 쓴 것이라 대부분 L4에 두고 주제별로 나눴습니다. 그중 쓸 만한 편만 L1~L3에 남겼습니다. 낱말의 90% 이상을 알고 그 레벨 밖 낱말이 4종류 이하이면서, 그 레벨 구간의 낱말을 L2는 3종류 이상, L3는 4종류 이상 쓰는 편입니다. L1~L3의 나머지는 절벽구간 낱말에 맞춰 새로 씁니다. 남부 대사와 음성은 모든 편에 있습니다. L0에는 회화가 없고 「자주 쓰는 문장」 235개가 있습니다.</p></section>
<section><h2>레벨별 낱말</h2>
<div class="tw"><table><thead><tr><th>레벨</th><th>회화 편 수</th><th>학습 낱말</th><th>제외</th><th style="text-align:left">그 레벨까지 배우면서 만나는 낱말</th><th style="text-align:left">전체 회화 어디에든 나오는 낱말</th></tr></thead><tbody>{wr}</tbody></table></div>
<p class="mut" style="margin-top:10px">「그 레벨까지 배우면서 만나는 낱말」은 이런 뜻입니다. 예를 들어 L1 줄은, L0 문장과 L1 회화를 모두 공부한 사람이 L1 낱말 {WS["L1"]["learn"]}개 가운데 실제로 한 번이라도 본 낱말 수입니다. 100%가 아니면 그 레벨 낱말 중 일부를 그 레벨에서 가르치지 못한다는 뜻입니다. 오른쪽 칸은 레벨과 상관없이 앱의 어느 회화에든 나오는 낱말 수입니다. 뜻풀이와 독음은 학습 낱말 모두에 붙어 있습니다.</p></section>
<section><h2>회화별 절벽구간 낱말 커버율</h2>
<p class="mut">편마다 대사 낱말이 어느 구간에 속하는지 나눈 것입니다. 숫자는 %입니다. 「밖」은 2,888위 밖 낱말과 이름입니다.</p>{legend}
<div style="margin-top:10px">{secs}</div></section>
</main>'''
open(sys.argv[2], 'w', encoding='utf-8').write(page)
print({l: (D[l]['n'], D[l]['n'] - D[l]['chat'], D[l]['chat'], D[l]['north'], D[l]['naudio']) for l in LV[1:]}); print({l: (WS[l]['learn'], WS[l]['upto'], WS[l]['any']) for l in LV})
