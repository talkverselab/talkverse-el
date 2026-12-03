#!/usr/bin/env python3
"""앱에 든 회화 줄 → ~/talkverse/train/moss_pending/el.tsv (편id·턴·목소리 m/f·본문·까닭). 지금은 만들지 않고 표시만(NOTICES 12-03 밤).
B 줄 = 그 인물 성별 한 줄. A(학습자) 줄 = 남자판 m + 여자판 f 두 줄(여자판 문장이 따로 있으면 그 문장)."""
import json, pathlib
R = pathlib.Path(__file__).resolve().parents[2]; rows = []
for f in json.load(open(R / 'assets/data/dialogues/south/index.json'))['episodes']:
    j = json.load(open(R / 'assets/data/dialogues/south' / f, encoding='utf-8')); bv = 'm' if j['b_gender'] == 'male' else 'f'
    for t in j['turns']:
        if t['speaker'] == 'A':
            rows += [(j['id'], t['num'], 'm', t['tl'], 'new'), (j['id'], f"{t['num']}F", 'f', t.get('tl_f', t['tl']), 'new')]
        else:
            rows.append((j['id'], t['num'], bv, t['tl'], 'new'))
            if 'tl_f' in t: rows.append((j['id'], f"{t['num']}F", bv, t['tl_f'], 'new'))
out = pathlib.Path.home() / 'talkverse/train/moss_pending/el.tsv'
out.write_text(''.join('\t'.join(map(str, r)) + '\n' for r in rows), encoding='utf-8'); print(len(rows), '줄', out)
