#!/usr/bin/env python3
"""자주 쓰는 짧은 문장을 「자기 호칭」별 DB 로 나눈다(사용자 지시 2026-11-25 「베트남어는 호칭이 중요하므로 자기 호칭을 미리 정하게 해서 다른 DB로 저장」
「호칭은 em anh chi 그리고 자주쓰는 하나 더 정도로 4개만 선택하게」).
  python3 tools/build_l0_addr_vi.py
원본 = assets/data/sentences/vi_l0_sentences.json(나 = em, 상대 = anh 로 쓴 한 벌).
만드는 것 = assets/data/sentences/addr/vi_l0_<em|anh|chi|toi>.json — 같은 id, 호칭만 바꾼 베트남어 + 그 관계에 맞는 한국어 뜻.
  em  : 나 em  · 상대 anh  (손위에게 — 존댓말)        원본 그대로
  anh : 나 anh · 상대 em   (내가 손위 남자 — 반말)
  chi : 나 chị · 상대 em   (내가 손위 여자 — 반말)
  toi : 나 tôi · 상대 bạn  (또래·처음 보는 사이 — 존댓말)
손위에게만 쓰는 말(Dạ …)은 anh·chi 판에서 뺀다. 어른을 부르는 고정 문장(Chú ơi, cho con …)은 그대로 둔다."""
import json, os, re, sys
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
import build_tone_drill_vi as B
PRESETS = {'em': ('em', 'anh', '손위에게', False), 'anh': ('anh', 'em', '내가 손위(남자)', True), 'chi': ('chị', 'em', '내가 손위(여자)', True), 'toi': ('tôi', 'bạn', '또래·처음 보는 사이', False)}
JUNIOR_ONLY = {'s13', 's14'}          # Dạ. / Dạ không. — 손위에게 하는 대답
FIXED = {'s220'}                      # Chú ơi, cho con xuống đây.
P = '.,!?…'


def swap(vi, me, you):
    out = []
    words = vi.split()
    for i, w in enumerate(words):
        core = w.rstrip(P); tail = w[len(core):]; low = core.lower()
        prev = words[i - 1].lower().rstrip(P) if i else ''
        if low == 'em':
            new = me
        elif low == 'anh' and prev != 'tiếng':      # tiếng Anh = 영어
            new = you
        else:
            out.append(w); continue
        out.append((new[0].upper() + new[1:] if core[0].isupper() else new) + tail)
    return ' '.join(out)


# ── 한국어 뜻: 존댓말 → 반말(내가 손위일 때). 규칙으로 바꾸고, 규칙이 못 잡는 줄은 아래 표로 ──
CASUAL = {
    's13': '응.', 's14': '아니.', 's08': '고마워.', 's09': '정말 고마워.', 's16': '됐어. · 알겠어.', 's27': '언제?', 's62': '어느 거?', 's38': '천천히.',
    's252': '두 개.', 's244': '나도.', 's53': '그럼.', 's68': '맞지?', 's65': '어떡하지?', 's01': '안녕.', 's02': '안녕.', 's30': '진짜?', 's37': '잠깐만.',
    's79': '빨리!', 's59': '물론이지.', 's10': '천만에.', 's172': '얼음 조금만.', 's33': '이거 줘.', 's73': '하나 줘.', 's34': '계산해 줘.', 's35': '도와줘.',
    's74': '좀 깎아 줘.', 's72': '좀 물어볼게.', 's159': '좀 알려 줘.', 's167': '들어와.', 's171': '한번 보여 줘.', 's173': '포장해 줘.', 's153': '조금만 더 줘.',
    's154': '물 한 잔 줘.', 's218': '커피 두 잔 줘.', 's249': '거기 둬, 내가 할게.', 's132': '무슨 일 해?', 's251': '타.', 's179': '이제 가자.', 's123': '너 편한 대로.',
    's41': '가자.', 's160': '우리 밥 먹으러 가자.', 's222': '우리 뭐 먹으러 가자.', 's161': '같이 가자.', 's19': '나는 몰라.', 's82': '내가 해 줄게.', 's83': '나 왔어.',
    's112': '나도 그렇게 생각해.', 's125': '나 할 수 있어.', 's232': '이건 내 거야.', 's250': '내 말 좀 들어 봐.', 's165': '내가 낼게.', 's169': '나한테 꼭 전화해.',
    's86': '나 좀 기다려.', 's109': '나는 한국 사람이야.', 's105': '만나서 반가워.', 's220': '아저씨, 여기서 내려 주세요.', 's110': '이름이 뭐야?', 's111': '몇 살이야?',
    's155': '좀 천천히 말해 줄래?', 's212': '영어 할 줄 알아?', 's45': '세상에!', 's46': '멋지다! · 재밌다!', 's50': '다 떨어졌어. · 끝났어.', 's56': '글쎄, 모르겠어.',
    's140': '뭐 먹고 싶어?', 's78': '뭐 마실래?', 's88': '또 봐.', 's99': '잘 자.', 's100': '축하해.', 's108': '주말 잘 보내.', 's05': '오랜만이야.', 's11': '미안해.',
}
RULES = [(r'이에요([.?!])', r'이야\1'), (r'예요([.?!])', r'야\1'), (r'에요([.?!])', r'야\1'), (r'죠([.?!])', r'지\1'), (r'세요([.?!])', r'어\1'), (r'요([.?!])', r'\1')]
PRON = [('저는 ', '나는 '), ('저도 ', '나도 '), ('저한테 ', '나한테 '), ('제가 ', '내가 '), ('제 ', '내 '), ('저 ', '나 '), (', 오빠', ''), ('오빠 ', '너 ')]


def casual(sid, ko):
    if sid in CASUAL:
        return CASUAL[sid]
    out = []
    for part in ko.split(' · '):
        for a, b in PRON:
            part = re.sub(r'(?<![가-힣])' + re.escape(a), b, part)   # 낱말 첫머리에서만(「언제」「먼저」의 제·저 는 건드리지 않는다)
        for pat, rep in RULES:
            new = re.sub(pat, rep, part)
            if new != part:
                part = new; break
        out.append(part)
    return ' · '.join(out)


def neutral(ko):
    return ko.replace(', 오빠', '').replace('오빠 편한 대로요', '편한 대로 하세요')


def main():
    src = json.load(open(f'{ROOT}/assets/data/sentences/vi_l0_sentences.json', encoding='utf-8'))
    D = B.readings(); D.update({'tôi': '또이', 'bạn': '반', 'chị': '찌', 'em': '엠', 'anh': '안'})
    os.makedirs(f'{ROOT}/assets/data/sentences/addr', exist_ok=True)
    for key, (me, you, label, low) in PRESETS.items():
        sets = []; changed = 0; n = 0
        for st in src['sets']:
            ss = []
            for x in st['sentences']:
                if low and x['id'] in JUNIOR_ONLY:
                    continue
                vi = x['vi'] if key == 'em' or x['id'] in FIXED else swap(x['vi'], me, you)
                changed += vi != x['vi']; n += 1
                ko = x['ko'] if key == 'em' else casual(x['id'], x['ko']) if low else neutral(x['ko'])
                rd = ' '.join(D[w.strip(P).lower()] + w[len(w.rstrip(P)):] for w in vi.split())
                ss.append({'id': x['id'], 'vi': vi, 'rd': rd, 'ko': ko})
            sets.append({'id': st['id'], 'title': st['title'], 'sentences': ss})
        out = {'_meta': f'자주 쓰는 짧은 문장 — 자기 호칭 「{me}」 판(상대 {you}, {label}). tools/build_l0_addr_vi.py 가 만든다(손으로 고치지 말 것).', 'self': me, 'other': you, 'label': label, 'sets': sets}
        json.dump(out, open(f'{ROOT}/assets/data/sentences/addr/vi_l0_{key}.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
        print(key, me, you, '문장', n, '호칭이 바뀐 문장', changed)


if __name__ == '__main__':
    main()
