#!/usr/bin/env python3
"""확정 회화(data/newconv/review/l*.txt) → 앱 편 파일 assets/data/dialogues/south/R1/<주제>/<id>.json + index.json + 커리큘럼 1단계 편 목록.
  ~/corpus/el/venv/bin/python tools/newconv/app_build_el.py     (simplemma 필요 — 낱말 칩)
편 형식은 vi 새 회화 스키마(turns[{num,speaker,tl,rd,ko,lemmas}]). 그리스어는 방언이 없어 south 자리를 기본으로 쓴다.
한글 독음 = tools/freq/translit_el.py 의 hangul(낱말마다). 낱말 칩 = 그 줄의 L1~L3 학습 낱말(L0 는 뺌).
무료(free) = L1 앞 절반(1~10편) — 「L0 전부 · L1 절반 · L2~ 다섯 편씩」(NOTICES 12-03). 사용자 리뷰로 줄이 바뀌면 다시 돌린다."""
import json, re, sys, pathlib, importlib.util, unicodedata
R = pathlib.Path(__file__).resolve().parents[2]
sys.path.insert(0, str(R / 'tools/freq')); from translit_el import hangul
sys.argv = sys.argv[:1]
spec = importlib.util.spec_from_file_location('cov', R / 'tools/newconv/coverage_el.py'); V = importlib.util.module_from_spec(spec); spec.loader.exec_module(V)
OUT = R / 'assets/data/dialogues/south'
MALE = {'Νίκος', 'Γιώργος', 'Δημήτρης', 'Κώστας', 'Γιάννης', 'Μιχάλης', 'Θανάσης', 'Πέτρος', 'Βασίλης'}
B_KO = {'Ελένη': '엘레니', 'Νίκος': '니코스(이웃)', 'Μαρία': '마리아(카페 점원)', 'Γιώργος': '요르고스(행인)', 'Κατερίνα': '카테리나(친구)', 'Δημήτρης': '디미트리스(친구)', 'Σοφία': '소피아',
        'Κώστας': '코스타스(택시 기사)', 'Άννα': '안나(친구)', 'Γιάννης': '야니스(이웃)', 'Χριστίνα': '크리스티나(친구)', 'Βούλα': '불라 아주머니(빵집)', 'Μιχάλης': '미할리스(친구)',
        'Θανάσης': '타나시스(선생님)', 'Λένα': '레나(친구)', 'Ρένα': '레나 아주머니', 'Πέτρος': '페트로스(동료)', 'Βασίλης': '바실리스(행인)'}
GR = re.compile(r"[α-ωάέήίόύώϊϋΐΰςΑ-ΩΆΈΉΊΌΎΏ]+")
EMOJI = {'chat': '💬', 'life': '🏠', 'travel': '🚕', 'friends': '☕', 'love': '💗', 'work': '📚'}
DOMAIN = {'01': 'chat', '02': 'life', '03': 'life', '04': 'travel', '05': 'chat', '06': 'chat', '07': 'friends', '08': 'travel', '09': 'chat', '10': 'life', '11': 'chat', '12': 'life',
          '13': 'chat', '14': 'work', '15': 'chat', '16': 'friends', '17': 'chat', '18': 'travel', '19': 'love', '20': 'love'}


def reading(el):
    return GR.sub(lambda m: hangul(m.group(0)), el).replace(';', '?')   # 그리스어 물음표 ; → 독음에서는 ?


def chips(el, names):
    out, seen = [], set()
    for tok in GR.findall(unicodedata.normalize('NFC', el.replace('{name}', ' '))):
        lm = V.lemmas(tok.lower(), names)
        if len(lm) != 1 or lm[0] in seen: continue
        w = lm[0]
        if any(w in V.POOL[b] for b in ('L1', 'L2', 'L3')): seen.add(w); out.append([tok.rstrip("'"), w, hangul(w)])
    return out


eps, cur = [], None
for f in sorted((R / 'data/newconv/review').glob('l*.txt')):
    for l in open(f, encoding='utf-8'):
        l = l.rstrip('\n')
        if not l or l.startswith('#'): continue
        if l.startswith('@'):
            i, b, title, scene = l[1:].split('|'); cur = {'id': i, 'b': b, 'title': title, 'scene': scene, 'turns': [], 'expr': []}; eps.append(cur)
        elif l.startswith('+|'): cur['expr'].append(l.split('|')[1:])
        else: cur['turns'].append(l.split('|'))
files = []
for old in OUT.glob('R1/*/l1_sh_*.json'): old.unlink()
for n, ep in enumerate(eps, 1):
    k = ep['id'][-2:]; dom = DOMAIN[k]; names = {unicodedata.normalize('NFC', ep['b'].lower())}
    chat = ep['scene'].startswith(('메신저', '언어교류앱'))
    j = {'id': ep['id'], 'region': 'R1', 'variant': 'south', 'place': 'chat' if chat else dom, 'domain': [dom], 'title': ep['title'], 'emoji': EMOJI[dom] if not chat else '💬',
         'scene': ep['scene'], 'speakers': {'A': '{name}', 'B': B_KO.get(ep['b'], ep['b'])}, 'register': 'polite', 'flags': [],
         'expressions': [x[0] for x in ep['expr']], 'expr_notes': [{'el': x[0], 'ko': x[1], 'use': x[2]} for x in ep['expr']],
         'b_gender': 'male' if ep['b'] in MALE else 'female', 'written_by': 'cg', 'cliff': 'L1', 'free': n <= len(eps) // 2,
         'turns': [{'num': i, 'speaker': s, 'tl': el, 'rd': reading(el), 'ko': ko, 'note': '', 'tags': [], 'twist': False, 'lemmas': chips(el, names), 'src': src}
                   for i, (s, el, ko, src) in enumerate(ep['turns'], 1)]}
    p = OUT / 'R1' / dom / f"{ep['id']}.json"; p.parent.mkdir(parents=True, exist_ok=True)
    p.write_text(json.dumps(j, ensure_ascii=False, indent=1) + '\n', encoding='utf-8'); files.append(f"R1/{dom}/{ep['id']}.json")
(OUT / 'index.json').write_text(json.dumps({'episodes': files}, ensure_ascii=False, indent=1) + '\n', encoding='utf-8')
c = json.load(open(R / 'assets/data/curriculum_el.json', encoding='utf-8'))
ids = [e['id'] for e in eps]
if c['stages'][0]['dialogueIds'] != ids:
    c['stages'][0].update(dialogueIds=ids, desc='L1 · 짧은 채팅과 대화'); c['rev'] = c.get('rev', 1) + 1
    json.dump(c, open(R / 'assets/data/curriculum_el.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
print(len(files), '편', '무료', sum(1 for n in range(1, len(eps) + 1) if n <= len(eps) // 2), '커리큘럼 rev', c['rev'], sorted({f.split('/')[1] for f in files}))
