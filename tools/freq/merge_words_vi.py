#!/usr/bin/env python3
"""uk 세션이 채운 뜻을 번들 단어장(assets/data/words/vi_conv_words.json)에 합치고 독음을 남부식으로 고친다.

  python3 tools/freq/merge_words_vi.py <단어 그림 매니페스트.json>

매니페스트 독음이 북부식인 낱말도 고친 독음으로 번들에 넣는다(앱은 번들 독음을 먼저 쓴다).
"""
import csv, json, os, sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')
os.chdir(ROOT)
sys.path.insert(0, 'tool')
from viet_read_south import fix_read

P = 'assets/data/words/vi_conv_words.json'
d = json.load(open(P, encoding='utf-8'))
ent = {e['word'].lower(): e for e in d['entries']}
for f in ('data/review/write/words_conv_vi_2.csv', 'data/review/write/gloss_vi_filled.csv'):
    for r in csv.DictReader(open(f, encoding='utf-8-sig')):
        ent.setdefault(r['word'].lower(), {'word': r['word'], 'reading': r['reading'], 'ko': r['ko'], 'pos': r['pos']})
fixed = 0
for e in ent.values():
    new = fix_read(e['word'], e.get('reading') or '')[0]
    fixed += new != e.get('reading')
    e['reading'] = new
art = 0
for m in json.load(open(sys.argv[1], encoding='utf-8'))['items']:
    w, rd = (m.get('word') or '').lower(), m.get('reading') or ''
    new = fix_read(w, rd)[0]
    if rd and new != rd and w not in ent:
        ent[w] = {'word': w, 'reading': new, 'ko': m.get('ko') or '', 'pos': m.get('pos') or ''}
        art += 1
d['_note'] = '회화·절벽 낱말 단어장(그림 없는 낱말 포함). 그림 DB 뜻이 비었거나 독음이 다를 때 ArtService.word 가 이걸 먼저 본다. 독음은 남부식.'
d['entries'] = list(ent.values())
with open(P, 'w', encoding='utf-8') as o:
    json.dump(d, o, ensure_ascii=False, separators=(',', ':'))
print(f'{len(ent)}어 · 독음 고침 {fixed} · 매니페스트에서 고쳐 넣음 {art}')
