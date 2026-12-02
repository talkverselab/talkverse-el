#!/usr/bin/env python3
"""L1 채팅 회화(언어교류앱·SNS·친구 문자) 원고 → 앱 편 파일(남부·북부). 2026-12-01.
  python3 tools/l1chat_build_vi.py            # data/review/l1chat/final_30.json → assets/data/dialogues/{south,north}/R1/chat/
원고 = Grok 작성 → Gemini 판 → 사용자 리뷰 반영 → Gemini 2차(남·북). 여자 학습자판은 호칭만 규칙으로 바꾼다(female()).
독음은 지금 회화의 독음 사전에서 붙이고, 없는 낱말은 READ 에 적는다. 뒤에 add_lemmas_vi.py · add_emoji_vi.py 를 돌릴 것."""
import json, re, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
import finalize_vi as F
R = F.R
READ = dict(kv.split('=') for kv in '''buông=부옹 chat=챗 chiều=찌에우 chính=찐 chơi=쩌이 cuộc=꾸옥 cún=꾼 cũ=꾸 cơ=꺼 cậu=꺼우 dì=이 haha=하하 hòa=화 hẹn=핸 hứng=흥 lan=란 loa=로아 lạnh=란 ma=마 min=민 mong=몽 mãi=마이 ngay=응아이 nghìn=응인 nhé=녜 nhầm=념 nhỉ=니 nản=난 ok=오케이 pha=파 rất=럿 sang=쌍 seoul=서울 sổ=쏘 thèm=탬 thật=텃 thế=테 to=또 trẻ=째 tôi=또이 tớ=떠 từng=뜽 view=뷰 vào=바오 vật=벗 xem=쌤 ô=오 ôi=오이 điều=디에우 đấy=더이 đắt=닷 ơ=어 ướt=으엇 ảnh=안 ổn=온'''.split())
FMT = {'rand': ('언어교류앱', '언어교류앱에서 처음 만난 사람', 'r1_rand_s'), 'sns': ('SNS', 'SNS 에서 댓글·디엠을 주고받는 사람', 'r1_sns_s'), 'text': ('문자', '문자하는 친구', 'r1_text_s')}


def emo(tl):
    if re.match(r'^(Ủa|Ơ|Ô|Hả|Thiệt hả|Thật)', tl): return 'surprised'
    if tl.endswith('!'): return 'cheerful'
    if tl.endswith('?'): return 'gentle'
    return 'cheerful' if re.search(r'\b(nha|nhé|nè|ghê)\b', tl) else 'gentle'


# ── 여자 학습자판(2026-12-01 사용자 「니가 바꿔 몇개만 바꾸면 되잖아」) — 호칭만 바꾼다 ──
SWAP = {'r1_rand_s6', 'r1_rand_s7', 'r1_rand_s8', 'r1_rand_s9', 'r1_rand_s10'} | {f'r1_text_s{i}' for i in range(1, 11)}   # A anh ↔ B em → 여자판 A em ↔ B anh(남자)
B_CALLS_A = {f'r1_sns_s{i}' for i in range(1, 11)}                                                                        # B 가 A 를 anh 이라 부르는 줄 → chị
HAND = {('r1_rand_s1', 5): ('Mình ở Seoul. Bạn hay đi quán nào?', None)}
KEEP = re.compile(r'anh chị em|em gái|tiếng anh', re.I)


def swap(tl):
    if KEEP.search(tl): return tl
    def f(m):
        w = m.group(0); n = 'em' if w.lower() == 'anh' else 'anh'
        return n.capitalize() if w[0].isupper() else n
    return re.sub(r'\b(anh|em)\b', f, tl, flags=re.I)


def ko_f(eid, sp, ko):
    if eid in SWAP:
        if sp == 'B':
            ko = ko.replace('오빠는요?', '그쪽은요?').replace('오빠 말이', '네 말이').replace(', 오빠.', '.').replace('오빠는 ', '너는 ').replace('오빠 ', '너 ').replace('오빠가 ', '네가 ')
        else:
            ko = ko.replace('오빠가 사 줄까', '내가 사 줄까').replace('네가 ', '오빠가 ').replace('너 ', '오빠 ').replace('네 ', '오빠 ')
    elif eid in B_CALLS_A and sp == 'B':
        ko = ko.replace('형', '누나')
    return ko


def female(d, D, north):
    eid = d['id']
    for t in d['turns']:
        tl = t['tl']
        if (eid, t['num']) in HAND: new = HAND[(eid, t['num'])][0]
        elif eid in SWAP: new = swap(tl)
        elif eid in B_CALLS_A and t['speaker'] == 'B': new = re.sub(r'\banh\b', 'chị', re.sub(r'\bAnh\b', 'Chị', tl))
        else: new = tl
        k = ko_f(eid, t['speaker'], t['ko'])
        if new != tl:
            rd = F.reading(new, D, set()); t['tl_f'] = new; t['rd_f'] = F.north_read(new, rd) if north else rd
        if k != t['ko']: t['ko_f'] = k
    if eid in SWAP:
        d['speakers_f'] = {'A': '{name}', 'B': d['speakers']['B'] + '(남자)'}; d['b_gender_f'] = 'male'
    d['f_written'] = True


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
                 'b_gender': 'male' if male_b else 'female', 'turns': turns, 'f_written': False, 'cliff': 'L1'}
            female(d, D, var == 'north')   # 작업 기록(누가 썼는지)은 앱 묶음에 넣지 않는다 — 심사 점검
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
