#!/usr/bin/env python3
"""L1 채팅 회화(랜덤 챗방·SNS·친구 문자) 원고 → 앱 편 파일(남부·북부). 2026-12-01.
  python3 tools/l1chat_build_vi.py            # data/review/l1chat/final_30.json → assets/data/dialogues/{south,north}/R1/chat/
원고 = Grok 작성 → Gemini 판 → 사용자 리뷰 반영 → Gemini 2차(남·북). 여자 학습자판은 아직 없다(f_written false).
독음은 지금 회화의 독음 사전에서 붙이고, 없는 낱말은 READ 에 적는다. 뒤에 add_lemmas_vi.py · add_emoji_vi.py 를 돌릴 것."""
import json, re, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
import finalize_vi as F
R = F.R
READ = dict(kv.split('=') for kv in '''buông=부옹 chat=챗 chiều=찌에우 chính=찐 chơi=쩌이 cuộc=꾸옥 cún=꾼 cũ=꾸 cơ=꺼 cậu=꺼우 dì=이 haha=하하 hòa=화 hẹn=핸 hứng=흥 lan=란 loa=로아 lạnh=란 ma=마 min=민 mong=몽 mãi=마이 ngay=응아이 nghìn=응인 nhé=녜 nhầm=념 nhỉ=니 nản=난 ok=오케이 pha=파 rất=럿 sang=쌍 seoul=서울 sổ=쏘 thèm=탬 thật=텃 thế=테 to=또 trẻ=째 tôi=또이 tớ=떠 từng=뜽 view=뷰 vào=바오 vật=벗 xem=쌤 ô=오 ôi=오이 điều=디에우 đấy=더이 đắt=닷 ơ=어 ướt=으엇 ảnh=안 ổn=온'''.split())
FMT = {'rand': ('랜덤 챗방', '랜덤 챗방에서 처음 만난 사람', 'r1_rand_s'), 'sns': ('SNS', 'SNS 에서 댓글·디엠을 주고받는 사람', 'r1_sns_s'), 'text': ('문자', '문자하는 친구', 'r1_text_s')}


def emo(tl):
    if re.match(r'^(Ủa|Ơ|Ô|Hả|Thiệt hả|Thật)', tl): return 'surprised'
    if tl.endswith('!'): return 'cheerful'
    if tl.endswith('?'): return 'gentle'
    return 'cheerful' if re.search(r'\b(nha|nhé|nè|ghê)\b', tl) else 'gentle'


def main():
    eps = json.load(open(R / 'data/review/l1chat/final_30.json', encoding='utf-8'))
    D = F.build_dict(); D.update(READ); miss = set(); n = {}
    out = {'south': [], 'north': []}
    for e in eps:
        label, who, pre = FMT[e['fmt']]; n[e['fmt']] = n.get(e['fmt'], 0) + 1; eid = f"{pre}{n[e['fmt']]}"
        male_b = any('형' in t['ko'] for t in e['lines']) and not any('오빠' in t['ko'] for t in e['lines'])
        for var in ('south', 'north'):
            turns = []
            for i, t in enumerate(e['lines'], 1):
                tl = t['vi'] if var == 'south' else t.get('vi_n') or t['vi']
                rd = F.reading(tl, D, miss)
                if var == 'north': rd = F.north_read(tl, rd)
                turns.append({'num': i, 'speaker': t['sp'], 'tl': tl, 'rd': rd, 'ko': t['ko'], 'note': '', 'tags': [], 'twist': i == 7, 'lemmas': [], 'emotion': emo(tl)})
            d = {'id': eid, 'region': 'R1', 'variant': var, 'place': 'chat', 'purpose': ['chat'], 'domain': ['chat'], 'title': e['title'], 'emoji': '💬',
                 'scene': f"{label}. {e['twist']}", 'speakers': {'A': '{name}', 'B': who}, 'register': 'casual', 'twist': 7, 'twist_type': 'reveal', 'flags': [], 'expressions': [],
                 'b_gender': 'male' if male_b else 'female', 'turns': turns, 'f_written': False, 'cliff': 'L1'}   # 작업 기록(누가 썼는지)은 앱 묶음에 넣지 않는다 — 심사 점검
            p = R / f'assets/data/dialogues/{var}/R1/chat/{eid}.json'; p.parent.mkdir(parents=True, exist_ok=True)
            out[var].append((p, d))
    if miss:
        raise SystemExit('독음 없음(READ 에 추가): ' + ' '.join(sorted(miss)))
    for var, L in out.items():
        for p, d in L:
            p.write_text(json.dumps(d, ensure_ascii=False, indent=1) + '\n', encoding='utf-8')
        ip = R / f'assets/data/dialogues/{var}/index.json'; idx = json.load(open(ip, encoding='utf-8'))
        for p, d in L:
            rel = f"R1/chat/{d['id']}.json"
            if rel not in idx['episodes']: idx['episodes'].append(rel)
        raw = ip.read_text(encoding='utf-8'); ind = 1 if raw.startswith('{\n "') else 2 if raw.startswith('{\n  "') else None
        ip.write_text(json.dumps(idx, ensure_ascii=False, indent=ind) + ('\n' if raw.endswith('\n') else ''), encoding='utf-8')
        print(var, len(L), '편')


if __name__ == '__main__':
    main()
