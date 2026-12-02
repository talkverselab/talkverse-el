#!/usr/bin/env python3
"""절벽구간과 진행률 페이지(레벨의 뜻·회화 목표·낱말 목표·구간 특징·그래프·낱말 목록)를 만든다. 회화별 커버율 구역은 뺐다(사용자 12-02) → 인자로 준 HTML 파일(아티팩트로 올린다).
  ~/.venvs/vi-seg2/bin/python tools/review/progress_vi.py <머리(스타일) HTML> <출력 HTML>
먼저 tools/freq/cliff_classify_vi.py 를 돌려 둘 것."""
import csv, json, glob, re, os, sys, html, collections, datetime
from underthesea import word_tokenize
os.chdir(os.path.join(os.path.dirname(__file__), '..', '..'))
e = html.escape
W = list(csv.DictReader(open('data/review/cliff_words_2888.csv', encoding='utf-8-sig')))
LV = ['L0', 'L1', 'L2', 'L3', 'L4']; lvw = lambda r: 'L0' if r['level'] in ('L0A', 'L0B') else r['level']
col = {'L0': 'c0', 'L1': 'c2', 'L2': 'c3', 'L3': 'c5', 'L4': 'c6', '밖': 'c4'}
MERGE = {'culture': 'friends', 'chat': 'friends', 'study': 'work'}   # 주제 다섯 개로 묶기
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
    l = d.get('cliff', 'L4'); c = D[l]; dom[i] = MERGE.get(d['domain'][0], d['domain'][0]); c['n'] += 1; c['chat'] += d['domain'] == ['chat']; c['love'] += 'love' in d['domain']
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
GOAL = {'L0': ('화자들이 가장 많이 쓰는 문장', '자주 쓰는 문장', None), 'L1': ('챗으로 갈 수 있는 교두보', '짧은 채팅(8줄)', 40), 'L2': ('친구를 만들 수 있는 교두보', '연애 위주의 긴 채팅·대화(8~12줄)', 30),
        'L3': ('일상 회화 가능', '장면 회화(12~16줄)', 40), 'L4': ('원하는 분야의 이야기 가능', '다섯 주제로 나눔', None)}   # 2026-12-02 사용자 확정. 편 수는 기준일 뿐(조금 적거나 많아도 됨)
PCT = 95
meter = lambda a, b, c: f'<div class="mt"><span class="{c}" style="width:{(a / b * 100 if b else 0):.0f}%"></span></div><span class="mv">{a}/{b} · {(a / b * 100 if b else 0):.0f}%</span>'
def drow(l):
    g = GOAL[l]; n = D[l]["n"]
    if l == 'L0': return f'<tr><th><span class="dot {col[l]}"></span>L0</th><td class="tx">{g[0]}</td><td class="tx">{g[1]}</td><td>문장 235개</td><td class="m">—</td><td class="tx">끝(남·북 음성 포함)</td></tr>'
    new = D[l]["chat"] if l != 'L4' else 0
    goal = meter(new, g[2], col[l]) if g[2] else '—'
    return f'<tr><th><span class="dot {col[l]}"></span>{l}</th><td class="tx">{g[0]}</td><td class="tx">{g[1]}</td><td>{n}편<span class="sub">옛 {n - D[l]["chat"]} · 새 {D[l]["chat"]}</span></td><td class="m">{goal}</td><td class="tx">북부판 {D[l]["north"]}편 · 북부 음성 {D[l]["naudio"]}편</td></tr>'


dr = ''.join(drow(l) for l in LV)
dn = lambda l: '문장 235개' if l == 'L0' else f'{D[l]["n"]}편'
def plan(l):
    """예정 편 수 = 남긴 옛 회화 + 새로 쓸 목표 편 수."""
    if l == 'L0': return '문장 235개'
    old = D[l]['n'] - D[l]['chat']
    if not GOAL[l][2]: return f'{D[l]["n"]}편<span class="sub">그대로</span>'
    return f'{old + GOAL[l][2]}편<span class="sub">옛 {old} + 새 {GOAL[l][2]}</span>'


def wrow(l):
    w = WS[l]; goal = round(w["learn"] * PCT / 100); left = max(goal - w["upto"], 0)
    if l == 'L4':   # L4 는 주제별로 골라 배우는 단계라 낱말 목표를 두지 않는다(사용자 12-02 「딱히 필요없어」)
        return (f'<tr><th><span class="dot {col[l]}"></span>{l}</th><td>{dn(l)}</td><td>{plan(l)}</td><td>{w["learn"]:,}</td><td>{w["ex"]}</td><td>—</td>'
                f'<td class="m"><span class="mv">{w["upto"]}개 · 목표 없음</span></td><td>—</td><td class="m">{meter(w["any"], w["learn"], col[l])}</td></tr>')
    return (f'<tr><th><span class="dot {col[l]}"></span>{l}</th><td>{dn(l)}</td><td>{plan(l)}</td><td>{w["learn"]:,}</td><td>{w["ex"]}</td><td>{goal:,}</td>'
            f'<td class="m">{meter(w["upto"], goal, col[l])}</td><td>{left:,}</td><td class="m">{meter(w["any"], w["learn"], col[l])}</td></tr>')


wr = ''.join(wrow(l) for l in LV)
# 주제 다섯 개
DK = {'travel': '여행', 'life': '생활', 'love': '연애', 'friends': '친구·문화', 'work': '일·공부'}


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
RV = json.load(open('data/review/review_status_vi.json', encoding='utf-8'))
ST = {'done': ('리뷰 끝', 'c3'), 'wait': ('리뷰 기다림', 'c1'), 'ready': ('다음 묶음', 'c2'), 'none': ('리뷰 전', 'c4'), 'skip': ('리뷰 없음', 'c4')}
dl = [r for r in RV['rows'] if r['state'] != 'skip']
rdone = sum(r['n'] for r in dl if r['state'] == 'done'); rall = sum(r['n'] for r in dl)
rrows = ''.join(f'<tr><th>{e(r["name"])}</th><td>{r["level"]}</td><td>{r["n"]}</td><td class="tx"><span class="dot {ST[r["state"]][1]}"></span>{ST[r["state"]][0]}</td><td class="tx">{e(r["note"])}</td></tr>' for r in RV['rows'])
nv = lambda v: '—' if v is None else str(v)
nrows = ''.join(f'<tr><th>{r["level"]}</th><td class="tx">{e(r["form"])}</td><td>{r["written"]}{"" if r["goal"] is None else " / " + str(r["goal"])}</td><td>{nv(r["reviewed"])}</td><td>{nv(r["inapp"])}</td><td class="tx">{e(r["note"])}</td></tr>' for r in RV['new'])
newtab = f'<h2 style="margin-top:20px">새 회화 리뷰 진행</h2><div class="tw"><table><thead><tr><th>레벨</th><th style="text-align:left">형식</th><th>쓴 편 수 / 목표</th><th>리뷰 마친 편</th><th>앱에 넣은 편</th><th style="text-align:left">메모</th></tr></thead><tbody>{nrows}</tbody></table></div><p class="mut" style="margin-top:8px">L1은 쓴 의도(채팅)로 센 수입니다. 앱 안에서는 낱말 범위에 따라 일부가 L2~L4에 놓여 있습니다.</p>'
review = f'''<section><h2>리뷰 진행</h2>
<p class="mut">회화 {rall}편 가운데 {rdone}편의 리뷰가 끝났습니다. 지금 볼 것은 「리뷰 기다림」 {sum(r["n"] for r in dl if r["state"] == "wait")}편입니다. 리뷰 페이지: <a href="{RV["link"]}">{RV["link"]}</a></p>
<div class="bars" style="margin-top:10px"><span class="lab">회화 리뷰</span><div class="bar">{"".join(f'<span class="{ST[k][1]}" style="flex:{sum(r["n"] for r in dl if r["state"] == k)}" title="{ST[k][0]}"></span>' for k in ("done", "wait", "ready", "none"))}</div></div>
<div class="leg">{"".join(f'<span><span class="dot {ST[k][1]}"></span>{ST[k][0]} {sum(r["n"] for r in dl if r["state"] == k)}편</span>' for k in ("done", "wait", "ready", "none"))}</div>
<div class="tw" style="margin-top:12px"><table><thead><tr><th>묶음</th><th>레벨</th><th>편 수</th><th style="text-align:left">상태</th><th style="text-align:left">메모</th></tr></thead><tbody>{rrows}</tbody></table></div>{newtab}</section>'''
head = open(sys.argv[1], encoding='utf-8').read(); style = head[head.index('<meta'):head.index('<main>')]
body = head[head.index('<main>') + 6:head.rindex('</main>')]
body = body[body.index('</header>') + 9:]                                   # 머리글 빼고
i = body.find('<section><h2>회화 배치'); j = body.find('<section>', i + 10)
if i >= 0: body = body[:i] + body[j:]                                        # 옛 회화 배치 구역은 이 페이지의 것으로 대신한다
XM = 3000                                                                     # 그래프는 3,000 낱말까지만(사용자 12-02)
FQ = [int(r['freq']) for r in csv.DictReader(open('data/review/cliff_words_all.csv', encoding='utf-8-sig'))]


def chart(x0, cuts, cols, lab):
    base = sum(FQ[x0:]); cum = []; t_ = 0
    for x in FQ[x0:XM]: t_ += x; cum.append(t_ / base * 100)
    Wd, H, l, r, t, b = 720, 300, 44, 14, 16, 34; pw = Wd - l - r; ph = H - t - b
    X = lambda rk: l + (rk - x0) / (XM - x0) * pw; Y = lambda p: t + ph - p / 100 * ph
    o = f'<svg viewBox="0 0 {Wd} {H}" role="img" aria-label="{lab}">'
    for p in (0, 20, 40, 60, 80, 100): o += f'<line x1="{l}" x2="{Wd - r}" y1="{Y(p):.1f}" y2="{Y(p):.1f}" class="g"/><text x="{l - 6}" y="{Y(p) + 4:.1f}" class="ax" text-anchor="end">{p}%</text>'
    prev = x0
    for i, c in enumerate(cuts + [XM]):
        pts = [(X(prev), Y(0))] + [(X(k), Y(cum[k - x0 - 1] if k > x0 else 0)) for k in range(prev, c + 1, 2)] + [(X(c), Y(cum[c - x0 - 1])), (X(c), Y(0))]
        o += f'<polygon points="{" ".join(f"{a:.1f},{q:.1f}" for a, q in pts)}" fill="var(--{cols[i]})" opacity=".8"/>'
        if i < len(cuts): o += f'<line x1="{X(c):.1f}" x2="{X(c):.1f}" y1="{Y(cum[c - x0 - 1]) - 22:.1f}" y2="{Y(0):.1f}" class="cut"/><text x="{X(c):.1f}" y="{Y(cum[c - x0 - 1]) - 26:.1f}" class="ax" text-anchor="middle">{c:,}위 · {cum[c - x0 - 1]:.0f}%</text>'
        prev = c
    o += f'<polyline points="{" ".join(f"{X(k):.1f},{Y(cum[k - x0 - 1]):.1f}" for k in range(x0 + 1, XM + 1, 3))}" fill="none" stroke="var(--fg)" stroke-width="1.6"/>'
    for xt in (x0 + 1, 1000, 2000, XM):
        if xt > x0: o += f'<text x="{X(xt):.1f}" y="{H - 12}" class="ax" text-anchor="middle">{xt:,}위</text>'
    return o + '</svg>'


FEAT = [   # 구간별 특징(2026-12-02) — 숫자는 빈도표에서, 설명은 낱말을 보고 적은 것
    ('L0A', 'c0', '말의 뼈대', '부정·의문·대답과 호칭, 문장을 잇는 말. 거의 다 한 음절입니다. 낱말 하나가 5,551~513번 나옵니다.', 'không · rồi · gì · cho · đây · sao · nói · dạ'),
    ('L0B', 'c1', '뼈대 마무리', '금지·때·이유를 말하는 틀과 인사. 여기까지가 「자주 쓰는 문장」으로 배우는 범위입니다.', 'đừng · khi · nhưng · các · bạn · cảm ơn · tìm'),
    ('L1', 'c2', '기본 동사·형용사', '몸으로 하는 동작, 가족·시간·수, 기분을 말하는 낱말. 여러 음절 낱말이 나오기 시작합니다(17%). 356~49번.', 'nhưng mà · có thể · tại sao · đứng · trả · thương · ly · điện thoại'),
    ('L2', 'c3', '생활 낱말', '가게·음식·여행·사람 사이를 말하는 낱말. 여러 음절 낱말이 셋 중 하나(30%). 49~26번.', 'chợ · quán · nhà hàng · du lịch · an toàn · thế giới · người thân'),
    ('L3', 'c5', '장면 낱말', '직업·성격·생각을 말하는 낱말과 장면마다 다른 물건 이름. 여러 음절 낱말이 41%. 26~10번이라 한 편에 한두 번만 나옵니다.', 'phát hiện · thành viên · tính cách · tương lai · nhân viên · cà phê · taxi'),
    ('L4', 'c6', '분야 낱말', '여행·일·음식 같은 분야에 들어가야 쓰는 낱말. 절반 넘게 여러 음절(54%). 10~4번뿐이라 순위가 우연에 가깝습니다.', 'hộ chiếu · khách sạn · xe máy · phở · phong cách · mục đích · nước đá'),
]
frow = ''.join(f'<tr><th><span class="dot {c}"></span>{n}</th><td class="tx"><b>{t}</b></td><td class="tx">{d}</td><td class="tx" lang="vi">{x}</td></tr>' for n, c, t, d, x in FEAT)
feat = f'<h2 style="margin-top:22px">구간별 특징</h2><div class="tw"><table><thead><tr><th>구간</th><th style="text-align:left">성격</th><th style="text-align:left">어떤 낱말인가</th><th style="text-align:left">보기</th></tr></thead><tbody>{frow}</tbody></table></div>'
k = body.find('</table></div>')
body = body[:k + 14] + feat + body[k + 14:]
svgs = iter([chart(0, [93, 120], ['c0', 'c1', 'c4'], 'L0 포함'), chart(120, [525], ['c2', 'c4'], 'L0 제외'), chart(525, [879, 1688, 2888], ['c3', 'c5', 'c6', 'c4'], 'L0·L1 제외')])
body = re.sub(r'<svg.*?</svg>', lambda m: next(svgs), body, count=3, flags=re.S)
cliff = '<h1 style="margin-top:14px">절벽구간</h1>' + body
css = '''<style>.mt{display:inline-block;width:70px;height:8px;border-radius:4px;background:var(--line);overflow:hidden;vertical-align:middle;margin-right:6px}.mt span{display:block;height:100%}.mv{font-size:12px;color:var(--mut)}td.m{white-space:nowrap;text-align:left}
.sb{display:flex;height:12px;border-radius:3px;overflow:hidden;min-width:160px}.sb span{display:block;height:100%}td.bw{width:38%;min-width:170px}table.ep th{font-weight:500;white-space:normal;min-width:150px}.sub{display:block;font-size:11px;color:var(--mut);font-weight:400}table.ep td{font-size:12px;color:var(--mut)}td.tx{text-align:left;white-space:normal;min-width:120px}td .sub{display:block;font-size:11px;color:var(--mut)}</style>'''
legend = '<div class="leg">' + ''.join(f'<span><span class="dot {col[k]}"></span>{k if k != "밖" else "학습범위 밖"}</span>' for k in LV + ['밖']) + '</div>'
now = datetime.datetime.now().strftime('%Y년 %-m월 %-d일 %H:%M')
tot = sum(D[l]['n'] for l in LV)
page = '<title>베트남어 절벽구간과 진행률</title>\n' + re.sub(r'<title>.*?</title>', '', style) + css + f'''<main>
<header><h1>베트남어 절벽구간과 진행률</h1>
<p class="mut">{now} 기준입니다. 확정한 절벽구간 다섯 단계(L0 1~120위 · L1 ~525 · L2 ~879 · L3 ~1,688 · L4 ~2,888위, 낱말 단위)로 회화와 낱말이 어디까지 됐는지 정리했고, 아래쪽에 구간을 끊은 방법과 그래프, 낱말 목록을 붙였습니다. 회화는 남부 {tot}편입니다.</p></header>
<section><h2>레벨의 뜻과 회화 목표</h2>
<div class="tw"><table><thead><tr><th>레벨</th><th style="text-align:left">뜻</th><th style="text-align:left">형식</th><th>지금 있는 것</th><th style="text-align:left">새로 쓰는 회화 / 목표</th><th style="text-align:left">북부</th></tr></thead><tbody>{dr}</tbody></table></div>
<p class="mut" style="margin-top:10px">옛 회화 125편은 장면(여행·생활·연애 등)을 먼저 정하고 쓴 것이라 대부분 L4에 두고 주제별로 나눴습니다. 그중 쓸 만한 편만 L1~L3에 남겼습니다. 낱말의 90% 이상을 알고 그 레벨 밖 낱말이 4종류 이하이면서, 그 레벨 구간의 낱말을 L2는 3종류 이상, L3는 4종류 이상 쓰는 편입니다. L1~L3의 나머지는 절벽구간 낱말에 맞춰 새로 씁니다. 남부 대사와 음성은 모든 편에 있습니다. 「새로 쓰는 회화 / 목표」는 절벽구간 낱말에 맞춰 새로 쓴 편 수와 목표 편 수입니다. 목표 편 수(L1 40 · L2 30 · L3 40)는 기준일 뿐이라 조금 적거나 많아도 됩니다. 리뷰 중이거나 검수 중인 편은 앱에 들어간 뒤에 셉니다.</p></section>
{review}
<section><h2>레벨별 낱말 목표</h2>
<div class="tw"><table><thead><tr><th>레벨</th><th>회화 편 수(지금)</th><th>회화 편 수(예정)</th><th>학습 낱말</th><th>제외</th><th>목표(95%)</th><th style="text-align:left">그 레벨까지 배우면서 만나는 낱말 / 목표</th><th>더 넣을 낱말</th><th style="text-align:left">전체 회화 어디에든 나오는 낱말</th></tr></thead><tbody>{wr}</tbody></table></div>
<p class="mut" style="margin-top:10px">「그 레벨까지 배우면서 만나는 낱말」은 이런 뜻입니다. 예를 들어 L1 줄은, L0 문장과 L1 회화를 모두 공부한 사람이 L1 낱말 {WS["L1"]["learn"]}개 가운데 실제로 한 번이라도 본 낱말 수입니다. 목표는 학습 낱말의 95%입니다. 「더 넣을 낱말」이 목표까지 남은 수이고, 새 회화와 L1 「자주 쓰는 문장」으로 채웁니다. L4는 주제별로 골라 배우는 단계라 낱말 목표를 두지 않습니다. 오른쪽 칸은 레벨과 상관없이 앱의 어느 회화에든 나오는 낱말 수입니다. 뜻풀이와 독음은 학습 낱말 모두에 붙어 있습니다.</p></section>
{cliff}
</main>'''
page = page.replace('랜덤 챗방', '언어교류앱')
m = re.search(r'<title>.*?</title>', page); title = m.group(0); body_ = page.replace(title, '', 1)
doc = ('<!DOCTYPE html>\n<html lang="ko"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover">'
       + title + '<style>a{color:var(--c3)}</style></head><body>' + body_ + '</body></html>')
open(sys.argv[2], 'w', encoding='utf-8').write(doc)
print({l: (D[l]['n'], D[l]['n'] - D[l]['chat'], D[l]['chat'], D[l]['north'], D[l]['naudio']) for l in LV[1:]}); print({l: (WS[l]['learn'], WS[l]['upto'], WS[l]['any']) for l in LV})
