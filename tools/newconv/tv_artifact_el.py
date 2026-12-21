#!/usr/bin/env python3
"""그리스어 필수 회화 tv_01~10 원고(tv.txt·tv_06_10.txt)를 한 장짜리 HTML 로 — 한 화면 한 편, 채팅형."""
import html, json, pathlib, re, sys
D = pathlib.Path(__file__).resolve().parents[2] / 'data/newconv/tv'
TOPIC5 = {  # tv_01~05 주제·까닭(12-14 공통 다섯 주제)
 'tv_01': ('숫자', '그리스 휴대폰 번호는 열 자리 — 0~9 를 한 자리씩 또박또박 말하고 받아 적는 연습.', 'L1'),
 'tv_02': ('시간 읽기', '「και τέταρτο·παρά·μισή」 처럼 그리스어 시간 말은 몇 분 전·후로 센다.', 'L1'),
 'tv_03': ('요일', '요일 이름 대부분이 숫자(Δευτέρα=둘째)에서 왔다 — 숫자를 알면 요일이 보인다.', 'L1'),
 'tv_04': ('돈', '유로·센트, 값 묻기(Πόσο κάνει;)와 거스름돈 — 장터에서 바로 쓰는 말.', 'L1'),
 'tv_05': ('큰 숫자', '집세·월급 같은 백·천 단위(εκατό·χίλια·χιλιάδες)는 성·수에 따라 꼴이 바뀐다.', 'L2'),
}
def parse(p):
    eps = []
    for ln in p.read_text().splitlines():
        if not ln.strip() or ln.startswith('# '): continue
        f = ln.split('|')
        if ln.startswith('@'):
            eps.append(dict(id=f[0][1:], b=f[1], bko=f[2], bg=f[3], title=f[4], scene=f[5] if len(f) > 5 else '', turns=[], expr=[], topic=None))
        elif ln.startswith('#주제|'):
            eps[-1]['topic'] = (f[1], f[2], f[3] if len(f) > 3 else '')
        elif f[0] in ('A', 'B') and len(f) >= 3:
            eps[-1]['turns'].append((f[0], f[1], f[2]))
        elif f[0] == '+' and len(f) >= 3:
            eps[-1]['expr'].append((f[1], f[2], f[3] if len(f) > 3 else ''))
    return eps
eps = parse(D / 'tv.txt') + (parse(D / 'tv_06_10.txt') if (D / 'tv_06_10.txt').exists() else [])
for e in eps:
    if not e['topic'] and e['id'] in TOPIC5: e['topic'] = TOPIC5[e['id']]
notes = {}
np_ = D / 'tv_01_05_notes.md'
if np_.exists():
    cur = None
    for ln in np_.read_text().splitlines():
        m = re.search(r'tv_0([1-5])', ln)
        if ln.startswith('#') and m: cur = 'tv_0' + m.group(1); notes[cur] = []; continue
        if cur and ln.strip().startswith(('-', '*')): notes[cur].append(ln.strip().lstrip('-* ').strip())
json.dump({'eps': eps, 'notes': notes}, open(D / 'artifact/data.json', 'w'), ensure_ascii=False)
print(len(eps), 'eps', sum(len(e['turns']) for e in eps), 'turns', len(notes), 'notes')
tpl = (D / 'artifact/template.html').read_text()
data = json.dumps({'eps': eps, 'notes': notes}, ensure_ascii=False).replace('</', '<\\/')
(D / 'artifact/index.html').write_text(tpl.replace('__DATA__', data))
print('wrote', D / 'artifact/index.html')
