#!/usr/bin/env python3
"""2026-12-02 묶음 33편(L1 채팅 23 · L2 연애 10) — 사용자 리뷰(12-03) 반영본 → 앱 편 파일(남부·북부).
  python3 tools/batch1202_build_vi.py
원고 data/review/batch_1202/final_33.json(리뷰 페이지에 실었던 것 + 리뷰에서 고친 줄). 틀은 l1chat_build_vi.py 와 같다.
뒤에 add_lemmas_vi.py · add_emoji_vi.py 를 돌릴 것."""
import json, re, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
import finalize_vi as F
import l1chat_build_vi as L
R = F.R
READ = dict(kv.split('=') for kv in (R / 'data/review/batch_1202/read_extra.txt').read_text(encoding='utf-8').split()) if (R / 'data/review/batch_1202/read_extra.txt').exists() else {}


def main():
    eps = json.load(open(R / 'data/review/batch_1202/final_33.json', encoding='utf-8'))
    D = F.build_dict(); D.update(L.READ); D.update(READ); miss = set(); n = {'L1': 0, 'L2': 0}
    out = {'south': [], 'north': []}
    for e in eps:
        lv = 'L2' if e['id'].startswith('l2_') else 'L1'; n[lv] += 1
        eid = f"r1_date_s{n[lv]}" if lv == 'L2' else f"r1_msg_s{n[lv]}"
        folder = 'love' if lv == 'L2' else 'chat'
        text = ' '.join(t['v'] for t in e['turns'])
        if re.search(r'\b(anh|em)\b', text, re.I) and not re.search(r'\bbạn\b', text, re.I): L.SWAP.add(eid)
        scene = re.sub(r'^반전:\s*', '', e['sc'].split('  ·  ')[0])
        for var in ('south', 'north'):
            turns = []
            for i, t in enumerate(e['turns'], 1):
                tl = t['v'] if var == 'south' else t.get('vn') or t['v']
                rd = F.reading(tl, D, miss)
                if var == 'north': rd = F.north_read(tl, rd)
                turns.append({'num': i, 'speaker': t['s'], 'tl': tl, 'rd': rd, 'ko': t['k'], 'note': '', 'tags': [], 'twist': False, 'lemmas': [], 'emotion': L.emo(tl)})
            d = {'id': eid, 'region': 'R1', 'variant': var, 'place': 'chat', 'purpose': ['love' if lv == 'L2' else 'chat'], 'domain': ['love'] if lv == 'L2' else ['chat'],
                 'title': e['t'], 'emoji': e['e'], 'scene': ('채팅. ' if lv == 'L1' else '') + scene, 'speakers': {'A': '{name}', 'B': 'em(베트남 여자)' if lv == 'L2' else '채팅 상대'},
                 'register': 'casual', 'twist': 0, 'twist_type': '', 'flags': ['chat'] if lv == 'L1' else [], 'expressions': [], 'b_gender': 'female', 'turns': turns, 'f_written': False, 'cliff': lv}
            L.female(d, D, var == 'north')
            p = R / f'assets/data/dialogues/{var}/R1/{folder}/{eid}.json'
            out[var].append((p, d, f'R1/{folder}/{eid}.json'))
    if miss:
        raise SystemExit('독음 없음(data/review/batch_1202/read_extra.txt 에 추가): ' + ' '.join(sorted(miss)))
    for var, Ls in out.items():
        ip = R / f'assets/data/dialogues/{var}/index.json'; idx = json.load(open(ip, encoding='utf-8'))
        for p, d, rel in Ls:
            p.write_text(json.dumps(d, ensure_ascii=False, indent=1) + '\n', encoding='utf-8')
            if rel not in idx['episodes']: idx['episodes'].append(rel)
        raw = ip.read_text(encoding='utf-8'); ind = 1 if raw.startswith('{\n "') else 2 if raw.startswith('{\n  "') else None
        ip.write_text(json.dumps(idx, ensure_ascii=False, indent=ind) + ('\n' if raw.endswith('\n') else ''), encoding='utf-8')
        print(var, len(Ls), '편')
    json.dump({e['id']: (f"r1_date_s{i}" if e['id'].startswith('l2_') else None) for i, e in enumerate(eps, 1)}, open('/dev/null', 'w'))


if __name__ == '__main__':
    main()
