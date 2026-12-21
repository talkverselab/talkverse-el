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
DOMAIN = {'l1': {'01': 'chat', '02': 'life', '03': 'life', '04': 'travel', '05': 'chat', '06': 'chat', '07': 'friends', '08': 'travel', '09': 'chat', '10': 'life', '11': 'chat', '12': 'life',
                 '13': 'chat', '14': 'work', '15': 'chat', '16': 'friends', '17': 'chat', '18': 'travel', '19': 'love', '20': 'love'},
          'l2': {'01': 'love', '02': 'love', '03': 'love', '04': 'love', '05': 'life', '06': 'life', '07': 'life', '08': 'friends', '09': 'work', '10': 'love', '11': 'friends', '12': 'life',
                 '13': 'life', '14': 'travel', '15': 'travel', '16': 'love', '17': 'work', '18': 'life', '19': 'friends', '20': 'life', '21': 'work', '22': 'life', '23': 'travel',
                 '24': 'travel', '25': 'love', '26': 'friends', '27': 'friends', '28': 'love', '29': 'travel', '30': 'love'}}
FREE = {'l1': 10, 'l2': 5, 'l3': 5}          # 무료 편 수(앞에서부터) — L1 절반 · L2~ 다섯 편씩
# 글쓴이 표시(c/cg)는 앱 자료에 넣지 않는다(NOTICES 12-03) — ~/talkverse/train/written_by/el.tsv 에만
WRITER = {'l1': 'cg', 'l2': 'c', 'l3': 'c'}  # l1 = 바꿔쓰기 거침, l2~ = 밑글이 본문(NOTICES 12-03 밤)
B_KO.update({'Παναγιώτης': '파나요티스(연인의 아버지)', 'Δήμητρα': '디미트라 아주머니(집주인)', 'Αλέξης': '알렉시스(의사)', 'Όλγα': '올가(사장)', 'Τάσος': '타소스(은행 직원)',
             'Κυριάκος': '키리아코스(호텔 직원)', 'Στέλιος': '스텔리오스(경찰관)'})
MALE |= {'Παναγιώτης', 'Αλέξης', 'Τάσος', 'Κυριάκος', 'Στέλιος'}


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


eps, cur, FN = [], None, None   # FN = (그리스어 이름, 여자판 이름, 한국어 이름, 여자판 한국어 이름)
for f in sorted((R / 'data/newconv/review').glob('l*.txt')):
    FN = None
    for l in open(f, encoding='utf-8'):
        l = l.rstrip('\n')
        if l.startswith('#F-NAME|'): FN = tuple(x.split(' ')[0] for x in l.split('|')[1:5])
        if not l or l.startswith('#'): continue
        if l.startswith('@'):
            i, b, title, scene = l[1:].split('|'); cur = {'id': i, 'b': b, 'title': title, 'scene': scene, 'turns': [], 'expr': [], 'fn': FN}; eps.append(cur)
        elif l.startswith('+|'): cur['expr'].append(l.split('|')[1:])
        elif l.startswith('=F|'): cur['turns'][-1]['f'] = l.split('|')[1:3]     # 바로 앞줄의 여자 학습자판
        else:
            x = l.split('|'); cur['turns'].append({'s': x[0], 'el': x[1], 'ko': x[2], 'src': x[3] if len(x) > 3 else 'claude'})
files, nfree, ids = [], 0, {}
for old in OUT.glob('R1/*/l[123]_*.json'): old.unlink()
count = {}
for ep in eps:
    lv = ep['id'][:2]; count[lv] = n = count.get(lv, 0) + 1; ids.setdefault(lv, []).append(ep['id'])
    k = ep['id'][-2:]; dom = DOMAIN[lv][k]; fn = ep['fn']
    names = {unicodedata.normalize('NFC', x.lower()) for x in ([ep['b']] + ([fn[0], fn[1]] if fn else []))}
    chat = ep['scene'].startswith(('메신저', '언어교류앱', '전화')); free = n <= FREE[lv]; nfree += free
    kof = (lambda t: t.replace(fn[2], fn[3])) if fn else (lambda t: t)
    turns = []
    for i, t in enumerate(ep['turns'], 1):
        d = {'num': i, 'speaker': t['s'], 'tl': t['el'], 'rd': reading(t['el']), 'ko': t['ko'], 'note': '', 'tags': [], 'twist': False, 'lemmas': chips(t['el'], names)}
        fel, fko = t.get('f') or (t['el'], kof(t['ko']))
        if fel != t['el'] or fko != t['ko']:
            d.update(tl_f=fel, rd_f=reading(fel), ko_f=fko, lemmas_f=chips(fel, names))
        turns.append(d)
    j = {'id': ep['id'], 'region': 'R1', 'variant': 'south', 'place': 'chat' if chat else dom, 'domain': [dom], 'title': ep['title'], 'emoji': EMOJI[dom] if not chat else '💬',
         'scene': ep['scene'], 'speakers': {'A': '{name}', 'B': B_KO.get(ep['b'], ep['b'])}, 'register': 'polite', 'flags': [],
         'expressions': [x[0] for x in ep['expr']], 'expr_notes': [{'el': x[0], 'ko': x[1], 'use': x[2]} for x in ep['expr']],
         'b_gender': 'male' if ep['b'] in MALE else 'female', 'cliff': lv.upper(), 'free': free, 'turns': turns}
    if kof(ep['scene']) != ep['scene']: j['scene_f'] = kof(ep['scene'])
    if fn and ep['b'] == fn[0]: j['speakers_f'] = {'A': '{name}', 'B': fn[3]}
    p = OUT / 'R1' / dom / f"{ep['id']}.json"; p.parent.mkdir(parents=True, exist_ok=True)
    p.write_text(json.dumps(j, ensure_ascii=False, indent=1) + '\n', encoding='utf-8'); files.append(f"R1/{dom}/{ep['id']}.json")
keep = [e for e in json.load(open(OUT / 'index.json', encoding='utf-8'))['episodes'] if e.startswith('R1/essential/')]  # 필수 회화(tv_build_el.py)는 맨 앞에 남긴다
(OUT / 'index.json').write_text(json.dumps({'episodes': keep + files}, ensure_ascii=False, indent=1) + '\n', encoding='utf-8')
c = json.load(open(R / 'assets/data/curriculum_el.json', encoding='utf-8')); ch = False
for k, (lv, desc) in enumerate((('l1', 'L1 · 짧은 채팅과 대화'), ('l2', 'L2 · 긴 채팅과 대화'))):
    if ids.get(lv) and c['stages'][k].get('dialogueIds') != ids[lv]: c['stages'][k].update(dialogueIds=ids[lv], desc=desc); ch = True
if ch:
    c['rev'] = c.get('rev', 1) + 1
    json.dump(c, open(R / 'assets/data/curriculum_el.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
print(len(files), '편', count, '무료', nfree, '커리큘럼 rev', c['rev'], sorted({f.split('/')[1] for f in files}))
