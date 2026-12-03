#!/usr/bin/env python3
"""화면 열람 기록의 화면 목록을 tool/usage_catalog.json 으로 내보낸다(USAGE_LOG.md §앱 5, 2026-11-28). 그리스어앱 판 — vi tools/usage_catalog_vi.py 를 베낌(12-03).
  python3 tools/usage_catalog_el.py [빌드 번호]
화면 ID 와 tier 는 앱과 같은 기준이어야 한다 — lib/services/usage.dart(ID) · lib/account/locks.dart(잠금).
  회화: 편 id 또는 <묶음>_<번호>. 유료 = 챗 대화(r2) 묶음.
  언어감각: sense/<회 id>. 유료 = 무료 급 수(curriculum_el.json freeSenseLevels) 뒤의 급.
  자주 쓰는 문장: l0/day<일차>(20문장씩). 무료.
회화·언어감각이 늘거나 잠금 범위가 바뀌면 다시 내보내고 uk 세션에 알린다(올리기는 uk)."""
import json, os, re, sys
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
A = f'{R}/assets/data'
J = lambda p: json.load(open(f'{A}/{p}', encoding='utf-8'))
pages = []
add = lambda page, tier, title: pages.append({'page': page, 'tier': tier, 'title': title})

for rel in J('dialogues/south/index.json')['episodes']:   # 그리스어는 방언이 없어 south 자리를 기본으로 씀(12-03 현재 0편)
    e = J(f'dialogues/south/{rel}')
    add(e['id'], 'free' if e.get('free') else 'pro', e.get('title_ko') or e.get('title') or e['id'])   # 편 파일의 free(2026-12-02: L1 절반 · L2·L3·L4 여행 다섯 편씩)
for key, f, tier in (('r1', 'el_r1_dialogues', 'free'), ('flirt', 'el_flirt_dialogues', 'pro'), ('r2', 'el_r2_dialogues', 'pro')):
    d = J(f'dialogues/{f}.json')
    for x in (d['dialogues'] if isinstance(d, dict) else d):
        add(x.get('key') or f"{key}_{x['id']}", tier, x.get('title', ''))

free_sense = J('curriculum_el.json').get('freeSenseLevels', 1)
levels = [l for l in J('grammar/sense_course.json')['levels'] if l.get('lessons')]
for i, lv in enumerate(levels):
    for ls in lv['lessons']:
        add(f"sense/{ls['id']}", 'free' if i < free_sense else 'pro', f"{lv['id']} {ls.get('title', '')}".strip())

n = sum(len(s['sentences']) for s in J('sentences/el_l0_sentences.json')['sets'])
for d in range(1, -(-n // 20) + 1):
    add(f'l0/day{d}', 'free', f'자주 쓰는 문장 {d}일차')

ok = re.compile(r'^[\w./:#-]{1,120}$', re.A)
bad = [p['page'] for p in pages if not ok.match(p['page'])]
assert not bad, bad
assert len({p['page'] for p in pages}) == len(pages), '겹치는 화면 ID'
out = {'pages': pages}
if len(sys.argv) > 1:
    out = {'build': int(sys.argv[1]), **out}
os.makedirs(f'{R}/tool', exist_ok=True)
json.dump(out, open(f'{R}/tool/usage_catalog.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
print('화면', len(pages), {t: sum(p['tier'] == t for p in pages) for t in ('free', 'pro')})
