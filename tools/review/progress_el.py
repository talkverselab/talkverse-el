#!/usr/bin/env python3
"""그리스어 절벽구간과 진행률 페이지 — 베트남어 페이지(vi tools/review/progress_vi.py)와 같은 틀.
  ~/corpus/el/venv/bin/python tools/review/progress_el.py <출력 HTML>   (simplemma 필요 — 회화 커버율)
자료: tools/freq/cliff_el.py 의 빈도표(~/corpus/el/el_lemma.csv)·assets/data/cliff/words_el.json·tools/freq/cliff_el_options.json.
절벽구간이 사용자 확정 전이라 「고를 안」 표를 맨 앞에 둔다. 회화·L0 문장이 생기면 ①② 칸을 채운다."""
import csv, json, sys, html, datetime, pathlib, importlib.util
ROOT = pathlib.Path(__file__).resolve().parents[2]
OUTF = sys.argv[1]; sys.argv = sys.argv[:1]   # cliff_el 이 argv 를 읽지 않게
spec = importlib.util.spec_from_file_location('cliff_el', ROOT / 'tools/freq/cliff_el.py'); C = importlib.util.module_from_spec(spec); spec.loader.exec_module(C)
e = html.escape
G = C.load_gloss()
rows = [(r['lemma'], int(r['freq'])) for r in csv.DictReader(open(C.SRC, encoding='utf-8'))]
rows = [(w, c) for w, c in rows if not G.get(w, {}).get('name')]
FQ = [c for _, c in rows]; TOT = sum(FQ)
OPT = json.load(open(ROOT / 'tools/freq/cliff_el_options.json', encoding='utf-8'))
N = OPT['N']; A, B, E1, E2, E3 = OPT['ends']
W = json.load(open(ROOT / 'assets/data/cliff/words_el.json', encoding='utf-8'))['words']
LV = [('L0', 'c0', 1, B), ('L1', 'c2', B + 1, E1), ('L2', 'c3', E1 + 1, E2), ('L3', 'c5', E2 + 1, E3)]
cum = lambda r: sum(FQ[:r]) / TOT * 100
OUT = '학습범위 밖'
learn = lambda a, b: [x for x in W if a <= x['rank'] <= b and not x.get('x')]
excl = lambda a, b: [x for x in W if a <= x['rank'] <= b and x.get('x') and x['x'] != OUT]
n = lambda v: f'{v:,}'
# 회화 커버율(확정 후보 data/newconv/review/l*.txt — coverage_el.py 와 같은 셈)
spec = importlib.util.spec_from_file_location('cov', ROOT / 'tools/newconv/coverage_el.py'); V = importlib.util.module_from_spec(spec); spec.loader.exec_module(V)
import unicodedata
EPS = V.episodes(sorted(str(p) for p in (ROOT / 'data/newconv/review').glob('l*.txt')))
SEEN = set()
for ep in EPS: SEEN |= set(V.lemmas(' '.join(ep['lines']), {unicodedata.normalize('NFC', ep['b'].lower())}))
NEP = {k: sum(ep['id'].startswith(k.lower()) for ep in EPS) for k in ('L1', 'L2', 'L3')}

# ① 레벨의 뜻과 회화 목표(소수언어: L3 까지, L1 20편·L2 30편, L3 주제별)
GOAL = [('L0', 'c0', '화자들이 가장 많이 쓰는 문장', '자주 쓰는 문장', '아직 없음', '절벽구간 확정 뒤 초안'),
        ('L1', 'c2', '챗으로 갈 수 있는 교두보', '짧은 채팅(8턴)', f"{NEP['L1']}편(검수 끝, 앱 반영 전)", f"{NEP['L1']} / 20편"),
        ('L2', 'c3', '친구를 만들 수 있는 교두보', '연애 위주의 긴 채팅·대화(12턴)', f"{NEP['L2']}편", f"{NEP['L2']} / 30편"),
        ('L3', 'c5', '일상 회화 가능', '장면 회화 — 턴 수 제한 없이 주제별로', '0편', '주제별(편 수 미정)')]
g_rows = ''.join(f'<tr><th><span class="dot {c}"></span>{l}</th><td class="tx">{m}</td><td class="tx">{f}</td><td>{now}</td><td class="tx">{goal}</td><td class="tx">기기 음성</td></tr>' for l, c, m, f, now, goal in GOAL)

# 줄 출처(확정 후보 파일의 넷째 칸)와 지금 상태 표
import collections
SRC = collections.Counter()
for f in sorted((ROOT / 'data/newconv/review').glob('l*.txt')):
    for l in open(f, encoding='utf-8'):
        if l[:1] in 'AB' and l[1:2] == '|': SRC[l.rstrip('\n').split('|')[3]] += 1
NL = sum(SRC.values()); GM = sum(v for k, v in SRC.items() if k.endswith('+gemini'))
G0 = sum(v for k, v in SRC.items() if k.startswith('gemma') and not k.startswith('gemma+claude')); GC = sum(v for k, v in SRC.items() if k.startswith('gemma+claude')); D0 = NL - G0 - GC
SRC_NOTE = f'{NL}줄 가운데 바꿔쓰기 모델 문장 그대로 {G0} · 그 문장을 고친 것 {GC} · 밑글 {D0}, 검수 모델 지적으로 고친 줄 {GM}.'
CAT = json.load(open(ROOT / 'tool/usage_catalog.json', encoding='utf-8'))['pages']
UI = json.load(open(ROOT / 'data/i18n/ui_src.json', encoding='utf-8'))
NUI = len(UI['s']) + len(UI['t']); NLANG = len(list((ROOT / 'assets/data/i18n').glob('*.json')))
VER = [l.split(':')[1].strip() for l in open(ROOT / 'pubspec.yaml', encoding='utf-8') if l.startswith('version:')][0]
# 맨 위 두 줄(NOTICES 12-03 밤 「끝난 것은 알림 대신 진행률 아티팩트로」) — 바뀔 때마다 고쳐 다시 올린다
TOP_CONV = '쓰는 중 20/50편 — L1 20편은 앱에 들어감 · L2 30편은 다 쓰고 검수 중 · L3 는 아직 쓰지 않기로 함'
TOP_BUILD = '3 끝 — <a href="https://apps.talkverse.uk/3CRLK/935">https://apps.talkverse.uk/3CRLK/935</a> · L2 가 들어간 빌드 4 는 아직'
STATE = [
 ('회화', f"앱에 든 것 L1 {NEP['L1']}편(8턴, 앞 10편 무료) · L2 밑글 30 / 30편(12턴, 검수 중 — 밑글까지 넣으면 L1 100% · L2 67.7%) · L3 0편"),
 ('L0 문장', '0개 — 아직 쓰지 않음'),
 ('무료 범위', 'L0 전부 · L1 절반(앞 10편) · L2·L3 다섯 편씩, 나머지는 이용권. 언어감각은 S5 까지 무료'),
 ('화면 목록', f"{len(CAT)}쪽(무료 {sum(x['tier'] == 'free' for x in CAT)} · 유료 {sum(x['tier'] == 'pro' for x in CAT)}) — 회화 20 · 언어감각 20"),
 ('화면 언어', f'22개 가운데 고름(한국어 + 번역 {NLANG}개) · 화면 문구 {NUI}개 번역 끝 · 뜻풀이 번역은 학습 자료가 들어온 뒤'),
 ('음성', f'녹음 있는 줄 0 · 지금은 기기 음성 · 녹음 대기 {NL}줄(음성은 맨 나중 순서)'),
 ('낱말 그림', f'없음 — 학습 낱말 {n(len(learn(1, E3)))}개 모두 그림 전'),
 ('마지막 빌드', '설치본 0.1.0+3(안드로이드) — L1 회화 20편 · 화면 언어 고르기 · 이용권 상품 번호. iOS 는 나중에(스토어 앱 등록 전)'),
 ('정해진 것', 'OPI·OPIc 메뉴는 넣지 않음 · 부록은 빼고 자판 연습만 · 학습자 대사는 남자판·여자판 따로(L2 부터, 여자판의 연인은 다른 여성) · L3 는 아직 쓰지 않음 · L1 무료는 앞 10편'),
]
ASK = ['뜻풀이·회화 번역(20개 언어)을 언제 시작할지', 'iOS 스토어 앱 등록(나중에 하기로 함)']
state_rows = ''.join(f'<tr><th style="white-space:nowrap">{e(a)}</th><td class="tx">{e(b)}</td></tr>' for a, b in STATE)
ask_rows = ''.join(f'<li>{e(x)}</li>' for x in ASK)

# ② 레벨별 낱말 목표
def wrow(l, c, a, b, plan):
    L = len(learn(a, b)); X = len(excl(a, b)); goal = round(L * 0.95)
    hit = len(V.POOL[l] & SEEN); pg = min(hit / goal * 100, 100) if goal else 0; pl = hit / L * 100 if L else 0
    have = '문장 0개 · 회화에서 만남' if l == 'L0' else f"{NEP[l]}편"
    return (f'<tr><th><span class="dot {c}"></span>{l}</th><td>{have}</td><td>{plan}</td><td>{n(L)}</td><td>{X}</td><td>{n(goal)}</td>'
            f'<td class="m"><div class="mt"><span class="{c}" style="width:{pg:.1f}%"></span></div><span class="mv">{n(hit)}/{n(goal)} · {pg:.0f}%</span></td><td>{n(max(goal - hit, 0))}</td>'
            f'<td class="m"><div class="mt"><span class="{c}" style="width:{pl:.1f}%"></span></div><span class="mv">{n(hit)}/{n(L)} · {pl:.1f}%</span></td></tr>')
w_rows = wrow('L0', 'c0', 1, B, '문장(개수 미정)') + wrow('L1', 'c2', B + 1, E1, '20편<span class="sub">새 20</span>') + wrow('L2', 'c3', E1 + 1, E2, '30편<span class="sub">새 30</span>') + wrow('L3', 'c5', E2 + 1, E3, '주제별')

# ③ 고를 안
o_rows = ''
for o in OPT['options']:
    on = o['N'] == N; ee = o['ends']
    o_rows += (f'<tr{" class=on" if on else ""}><th>상위 {n(o["N"])}개{" · 확정" if on else ""}</th><td>{ee[1]}</td><td>{ee[2]}</td><td>{n(ee[3])}</td><td><b>{n(ee[4])}</b></td>'
               f'<td><b>{n(o["learn_to_L3"])}</b></td><td>{o["cum_all"][1]} · {o["cum_all"][2]} · {o["cum_all"][3]} · {o["cum_all"][4]}%</td><td>{o["pop_cov"]}%</td></tr>')
it = ' · '.join(f'상위 {n(o["N"])}개 → {n(o["it_style"][4])}위' for o in OPT['options'])

# 구간 표 + 막대
prev = 0; t_rows = ''; bw = ''; bc = ''
for l, c, a, b in LV:
    share = cum(b) - cum(a - 1); L = len(learn(a, b)); X = len(excl(a, b))
    t_rows += f'<tr><th><span class="dot {c}"></span>{l}</th><td>{n(a)}~{n(b)}위</td><td>{n(b - a + 1)}</td><td>{L}{f"<span class=sub>제외 {X}</span>" if X else ""}</td><td>{share:.1f}%p</td><td>{cum(b):.1f}%</td><td>{share / (b - a + 1) * 100:.1f}</td></tr>'
    bw += f'<span class="{c}" style="flex:{b - a + 1}" title="{l}"></span>'; bc += f'<span class="{c}" style="flex:{share:.1f}" title="{l}"><b>{l}</b></span>'
t_rows += f'<tr><th><span class="dot c4"></span>{OUT}</th><td>{n(E3 + 1)}~{n(N)}위</td><td>{n(N - E3)}</td><td>—</td><td>{cum(N) - cum(E3):.1f}%p</td><td>{cum(N):.1f}%</td><td>{(cum(N) - cum(E3)) / (N - E3) * 100:.1f}</td></tr>'
bc += f'<span class="rest" style="flex:{100 - cum(E3):.1f}"></span>'

ex = lambda a, b, k=8: ' · '.join(x['word'] for x in learn(a, b)[:k])
FEAT = [('L0', 'c0', '말의 뼈대', f'관사·부정·미래(θα)·접속(να)과 「나·너·우리」, 「이다·있다·하다·말하다·알다·원하다」, 「해야 한다·하지 마·왜·지금·여기」. 대화의 57%가 이 {B}개입니다. 여기까지가 「자주 쓰는 문장」으로 배우는 범위입니다.', ex(1, B)),
        ('L1', 'c2', '기본 동사·대답 말', f'괜찮아·고마워 같은 대답, 누구·누군가·아무도, 생각하다·떠나다·듣다·주다 같은 기본 동사. {n(FQ[E1 - 1])}번 넘게 나옵니다.', ex(B + 1, E1)),
        ('L2', 'c3', '생활 낱말', f'내일·오늘 밤, 방·의사·도움, 열다·닫다·앉다·자다·지불하다처럼 하루를 말하는 낱말. {n(FQ[E2 - 1])}번 넘게.', ex(E1 + 1, E2)),
        ('L3', 'c5', '장면 낱말', f'바다·신발·가방·약·신문처럼 장면마다 다른 물건 이름과 성격·감정을 말하는 낱말. 영화 대사라 보안관·악마 같은 낱말도 섞여 있어 회화에는 쓰지 않습니다. {n(FQ[E3 - 1])}번 넘게.', ex(E2 + 1, E3))]
f_rows = ''.join(f'<tr><th><span class="dot {c}"></span>{l}</th><td class="tx"><b>{t}</b></td><td class="tx">{d}</td><td class="tx" lang="el">{e(x)}</td></tr>' for l, c, t, d, x in FEAT)

XM = 3000
def chart(x0, cuts, cols, lab):
    base = sum(FQ[x0:]); cm = []; t_ = 0
    for x in FQ[x0:XM]: t_ += x; cm.append(t_ / base * 100)
    Wd, H, l, r, t, b = 720, 300, 44, 14, 16, 34; pw = Wd - l - r; ph = H - t - b
    X = lambda rk: l + (rk - x0) / (XM - x0) * pw; Y = lambda p: t + ph - p / 100 * ph
    o = f'<svg viewBox="0 0 {Wd} {H}" role="img" aria-label="{lab}">'
    for p in (0, 20, 40, 60, 80, 100): o += f'<line x1="{l}" x2="{Wd - r}" y1="{Y(p):.1f}" y2="{Y(p):.1f}" class="g"/><text x="{l - 6}" y="{Y(p) + 4:.1f}" class="ax" text-anchor="end">{p}%</text>'
    prev = x0
    for i, c in enumerate(cuts + [XM]):
        pts = [(X(prev), Y(0))] + [(X(k), Y(cm[k - x0 - 1] if k > x0 else 0)) for k in range(prev, c + 1, 2)] + [(X(c), Y(cm[c - x0 - 1])), (X(c), Y(0))]
        o += f'<polygon points="{" ".join(f"{a:.1f},{q:.1f}" for a, q in pts)}" fill="var(--{cols[i]})" opacity=".8"/>'
        if i < len(cuts):
            dy = 22 + (14 if i % 2 else 0)
            o += f'<line x1="{X(c):.1f}" x2="{X(c):.1f}" y1="{Y(cm[c - x0 - 1]) - dy:.1f}" y2="{Y(0):.1f}" class="cut"/><text x="{X(c):.1f}" y="{max(Y(cm[c - x0 - 1]) - dy - 4, 12):.1f}" class="ax" text-anchor="middle">{c:,}위 · {cm[c - x0 - 1]:.0f}%</text>'
        prev = c
    o += f'<polyline points="{" ".join(f"{X(k):.1f},{Y(cm[k - x0 - 1]):.1f}" for k in range(x0 + 1, XM + 1, 3))}" fill="none" stroke="var(--fg)" stroke-width="1.6"/>'
    for xt in (x0 + 1, 1000, 2000, XM):
        if xt > x0 and (xt == x0 + 1 or xt - x0 > 250): o += f'<text x="{X(xt):.1f}" y="{H - 12}" class="ax" text-anchor="middle">{xt:,}위</text>'
    return o + '</svg>'

def tiles(a, b):
    o = ''
    for x in W:
        if not a <= x['rank'] <= b: continue
        xx = x.get('x'); cls = ' class="x"' if xx and xx != OUT else ''
        ko = e(x['ko']) if not (xx and xx != OUT) else f'{e(xx)}로 제외'
        o += f'<li{cls}><span class="rk">{x["rank"]}</span><span class="vi" lang="el">{e(x["word"])}</span><span class="rd">{e(x.get("reading", ""))}</span><span class="ko">{ko}</span></li>'
    return o
lists = ''.join(f'<details class="lv"><summary><span class="dot {c}"></span><b>{l}</b><span class="sm">{n(a)}~{n(b)}위 · 학습 {len(learn(a, b))}개{f" · 제외 {len(excl(a, b))}개" if excl(a, b) else ""}</span></summary><ul class="tiles">{tiles(a, b)}</ul></details>' for l, c, a, b in LV)
lists += f'<details class="lv"><summary><span class="dot c4"></span><b>{OUT}</b><span class="sm">{n(E3 + 1)}~{n(N)}위 · {n(N - E3)}개</span></summary><ul class="tiles">{tiles(E3 + 1, N)}</ul></details>'

samp = open(pathlib.Path.home() / 'talkverse/_shared/cliff_progress_sample_vi.html', encoding='utf-8').read()
i = samp.rindex('<style>', 0, samp.index(':root{')); css = samp[i:samp.index('</style>', i) + 8]   # :root 색 변수가 든 블록
css = css.replace('family=Be+Vietnam+Pro', 'family=Inter').replace('"Be Vietnam Pro"', '"Inter"')
css += '''<style>.mt{display:inline-block;width:70px;height:8px;border-radius:4px;background:var(--line);overflow:hidden;vertical-align:middle;margin-right:6px}.mt span{display:block;height:100%}.mv{font-size:12px;color:var(--mut)}td.m{white-space:nowrap;text-align:left}
.sub{display:block;font-size:11px;color:var(--mut);font-weight:400}td.tx{text-align:left;white-space:normal;min-width:120px}tr.on th,tr.on td{background:color-mix(in srgb,var(--c3) 12%,transparent)}
.note{background:var(--card);border:1px solid var(--line);border-left:4px solid var(--c1);border-radius:6px;padding:12px 14px}a{color:var(--c3)}</style>'''
REVIEW_NOTE = f"L1 {NEP['L1']}편 확정 후보 — 앱·음성 반영 전. {SRC_NOTE}" if EPS else '리뷰 페이지 없음 — 초안 0편.'
now = datetime.datetime.now().strftime('%Y년 %-m월 %-d일 %H:%M')
page = f'''<!DOCTYPE html>
<html lang="ko"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>그리스어 절벽구간과 진행률</title>
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Inter:wght@400;600;800&family=Noto+Sans+KR:wght@400;500;700;900&display=swap">{css}</head><body><main>
<header><h1>그리스어 절벽구간과 진행률</h1>
<p style="font-size:1.05em;margin:.6em 0 .2em"><b>회화</b>: {TOP_CONV}</p>
<p style="font-size:1.05em;margin:.2em 0 .8em"><b>빌드</b>: {TOP_BUILD}</p>
<p class="mut">{now} 기준입니다. 그리스어는 소수언어라 L3 까지(L4 없음), 학습 낱말 약 1,500개를 목표로 합니다. <b>절벽구간 확정(12월 3일)</b>: 상위 {n(N)}개 안 — L0 1~{B}위 · L1 ~{E1} · L2 ~{E2} · L3 ~{n(E3)}위(원형 단위). {n(E3 + 1)}위부터는 모두 학습범위 밖입니다. 이 구간으로 L0 문장과 회화를 씁니다.</p></header>
<section><h2>지금 상태</h2>
<div class="tw"><table><tbody>{state_rows}</tbody></table></div>
<h2 style="margin-top:20px">사용자가 정할 것</h2><ol class="mut" style="margin:6px 0 0 18px;padding:0">{ask_rows}</ol></section>
<section><h2>레벨의 뜻과 회화 목표</h2>
<div class="tw"><table><thead><tr><th>레벨</th><th style="text-align:left">뜻</th><th style="text-align:left">형식</th><th>지금 있는 것</th><th style="text-align:left">새로 쓰는 회화 / 목표</th><th style="text-align:left">음성</th></tr></thead><tbody>{g_rows}</tbody></table></div>
<p class="mut" style="margin-top:10px">소수언어 계획(L1 20편 × 8턴 · L2 30편 × 12턴 · L3 는 턴 수 제한 없이 주제별)을 따릅니다. 그리스어는 옛 회화가 없어 모두 새로 씁니다. 회화는 밑글 → 바꿔쓰기 모델 → 검토 → 검수 모델 순서로 씁니다. 녹음이 없어 지금은 기기 음성으로 읽습니다.</p>
<h2 style="margin-top:20px">새 회화 리뷰 진행</h2><p class="mut">{e(REVIEW_NOTE)}</p></section>
<section><h2>레벨별 낱말 목표</h2>
<div class="tw"><table><thead><tr><th>레벨</th><th>회화 편 수(지금)</th><th>회화 편 수(예정)</th><th>학습 낱말</th><th>제외</th><th>목표(95%)</th><th style="text-align:left">그 레벨까지 배우면서 만나는 낱말 / 목표</th><th>더 넣을 낱말</th><th style="text-align:left">전체 회화 어디에든 나오는 낱말</th></tr></thead><tbody>{w_rows}</tbody></table></div>
<p class="mut" style="margin-top:10px">「그 레벨까지 배우면서 만나는 낱말」은 L0 문장과 그 레벨까지의 회화를 모두 공부한 사람이 그 레벨 학습 낱말 가운데 한 번이라도 본 낱말 수입니다. 지금은 L1 회화 확정 후보 20편(밑글 → 바꿔쓰기 모델 → 검토 → 검수 모델)으로 셉니다. L0 문장은 아직 없습니다.</p></section>
<h1 style="margin-top:14px">절벽구간</h1>
<section><h2>견준 안 — 상위 {n(N)}개 안으로 확정</h2>
<div class="tw"><table><thead><tr><th>모집단</th><th>L0 끝</th><th>L1 끝</th><th>L2 끝</th><th>L3 끝</th><th>L3 까지 학습 낱말</th><th>전체 누적 L0 · L1 · L2 · L3</th><th>모집단이 덮는 몫</th></tr></thead><tbody>{o_rows}</tbody></table></div>
<p class="mut" style="margin-top:10px">끊는 법은 몽골어·카자흐어에서 확정한 소수언어 방식입니다: 상위 N개 원형의 빈도 합을 100%로 놓고 L0 는 60% 직전, L1 은 L0 를 뺀 나머지의 55%, L2 는 L0·L1 을 뺀 나머지의 60%, L3 는 L2 까지 뺀 나머지의 60%입니다. 세 안 모두 모집단 안에서는 L0 60% · L1 82% · L2 93% · L3 97% 근처로 같고, 모집단을 크게 잡을수록 L3 가 길어집니다. 견줄 값 — 이탈리아어 조건(L1 뒤 나머지의 60·70%)으로 끊으면 L3 끝은 {it}이라 1,500 에 못 미칩니다.</p></section>
<section><h2>구간 — L0 · L1 · L2 · L3 (상위 {n(N)}개 안)</h2>
<div class="bars" style="margin-top:6px"><span class="lab">낱말 수</span><div class="bar">{bw}</div><span class="lab">덮는 몫</span><div class="bar">{bc}</div></div>
<div class="tw" style="margin-top:14px"><table><thead><tr><th>구간</th><th>빈도 순위</th><th>낱말 수</th><th>학습</th><th>덮는 몫</th><th>전체 누적</th><th>낱말 100개당 %p</th></tr></thead><tbody>{t_rows}</tbody></table></div>
<h2 style="margin-top:22px">구간별 특징</h2><div class="tw"><table><thead><tr><th>구간</th><th style="text-align:left">성격</th><th style="text-align:left">어떤 낱말인가</th><th style="text-align:left">보기</th></tr></thead><tbody>{f_rows}</tbody></table></div>
<p class="mut" style="margin-top:10px">세는 단위는 원형(기본형)입니다. 관사 ο·η·το·τον·την… 은 ο 하나로, μου 는 εγώ, σου 는 εσύ 로, στο·στην 은 σε + ο 로 묶어 셌습니다. 원형 약 6만 종(낱말꼴 148만 종)으로 묶였습니다. 사전 밖 꼴(외국 이름·오타)·라틴 문자·숫자와 손으로 고른 사람·땅 이름 164종을 빼고 셌고, 「전체 누적」은 그렇게 뺀 말 전체를 100%로 놓은 값입니다.</p></section>
<section><h2>그래프 1 — L0 포함, 전체 낱말로</h2><div class="fig">{chart(0, [B], ['c0', 'c4'], 'L0 포함')}<div class="leg"><span><span class="dot c0"></span>L0</span><span><span class="dot c4"></span>그 뒤</span></div></div>
<p class="mut" style="margin-top:8px">세로는 전체 대사에서 차지하는 누적 몫입니다. 낱말 {B}개가 {cum(B):.0f}%를 덮습니다.</p></section>
<section><h2>그래프 2 — L0 제외, {B + 1}위부터 남은 낱말로</h2><div class="fig">{chart(B, [E1], ['c2', 'c4'], 'L0 제외')}<div class="leg"><span><span class="dot c2"></span>L1</span><span><span class="dot c4"></span>그 뒤</span></div></div>
<p class="mut" style="margin-top:8px">L0 가 덮는 몫을 빼고 남은 것을 100%로 놓았습니다(가로축은 3,000위까지).</p></section>
<section><h2>그래프 3 — L0 · L1 제외, {E1 + 1}위부터 남은 낱말로</h2><div class="fig">{chart(E1, [E2, E3], ['c3', 'c5', 'c4'], 'L0·L1 제외')}<div class="leg"><span><span class="dot c3"></span>L2</span><span><span class="dot c5"></span>L3</span><span><span class="dot c4"></span>학습범위 밖</span></div></div>
<p class="mut" style="margin-top:8px">L0 · L1 이 덮는 몫을 빼고 남은 것을 100%로 놓았습니다. L3 뒤는 학습범위 밖입니다.</p></section>
<section><h2>낱말 목록 — 상위 {n(N)}개가 기준</h2>
<p class="mut">가르치지 않을 낱말은 지우지 않고 「○○로 제외」라고 적었습니다(12세 기준·자막 제작 표시·잘못 붙은 조각 등). {n(E3 + 1)}위부터는 「학습범위 밖」입니다. 한글 독음은 규칙으로 적은 것이라 강세는 표시하지 않았습니다.</p>
<div style="margin-top:14px">{lists}</div></section>
</main></body></html>'''
open(OUTF, 'w', encoding='utf-8').write(page)
print(len(page), 'bytes', N, OPT['ends'])
