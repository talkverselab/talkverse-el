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
FIXED = {'s220', 's307'}                      # Chú ơi, cho con xuống đây.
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
    's302': '아세요?', 's305': '엄마, 배고파요.', 's307': '언니, 저 주세요.', 's308': '할아버지, 저 여기요.', 's309': '아빠, 저 왔어요.', 's313': '할머니, 건강하세요?',  # 어른에게 하는 말은 그대로
    's315': '우리 가자.', 's325': '우리 가자.', 's326': '우리 먼저 갈게.', 's333': '저기 봐, 예쁘다.', 's335': '놀러 가자.',
    's104': '방금 왔어?', 's13': '응.', 's14': '아니.', 's08': '고마워.', 's09': '정말 고마워.', 's16': '됐어. · 알겠어.', 's27': '언제?', 's62': '어느 거?', 's38': '천천히.',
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
            part = part.replace(a, b) if a.startswith(',') else re.sub(r'(?<![가-힣])' + re.escape(a), b, part)   # 낱말 첫머리에서만(「언제」「먼저」의 제·저 는 건드리지 않는다)
        for pat, rep in RULES:
            new = re.sub(pat, rep, part)
            if new != part:
                part = new; break
        out.append(part)
    return ' · '.join(out)


def neutral(ko):
    return re.sub(r'(?<![가-힣])오빠 ', '', ko.replace(', 오빠', ''))


# ── 북부판(사용자 2026-11-25 「북부까지 만들어서」「짧은 문장이니 니가 북부문장으로 잘 바꿀거야」) ──
# 남부판에서 말끝·낱말이 북부와 다른 문장만 id 로 바꿔 적는다(나머지는 같은 문장). Claude 가 옮긴 것 — 북부 원어민 검수 전.
NORTH = {
    's302': 'Cô biết không?', 's303': 'Mày đi đâu thế?', 's304': 'Như thế hả?', 's309': 'Bố ơi, con về rồi.', 's313': 'Bà khỏe không?', 's315': 'Chúng mình đi nhé.', 's316': 'Cái này và cái kia.', 's318': 'Đi luôn nhé.', 's320': 'Thằng bé đâu rồi?', 's325': 'Chúng ta đi nhé.', 's326': 'Chúng tôi về trước nhé.', 's327': 'Cái ấy đắt quá.', 's328': 'Mọi người đến rồi.', 's331': 'Họ đi đâu thế?',  # 2026-12-01 보충 35문장 — Gemini 가 쓴 북부판
    's87': 'Lát nữa gặp nhé.',  # 2026-11-29 Gemini 북부 검수 — Chút nữa gặp 은 하노이 구어가 아님(사용자 「고쳐」)
    's13': 'Vâng.', 's14': 'Không ạ.', 's24': 'Sao thế?', 's26': 'Ai thế?', 's31': 'Thế à?', 's43': 'Về nhé.', 's71': 'Đến chưa?', 's84': 'Đến rồi.',
    's23': 'Cái gì thế?', 's25': 'Ở đâu thế?', 's40': 'Đi đâu thế?', 's63': 'Của ai thế?', 's64': 'Làm gì thế?', 's75': 'Lại đây nào.', 's244': 'Em cũng thế.',
    's245': 'Ai nói thế?', 's252': 'Hai cái nhé.', 's09': 'Cảm ơn nhiều nhé.', 's32': 'Có chuyện gì thế?', 's83': 'Em về rồi đây.', 's104': 'Anh mới đến à?',
    's112': 'Em cũng nghĩ thế.', 's130': 'Thế thì thôi nhé.', 's146': 'Anh nói gì thế?', 's147': 'Sao anh biết thế?', 's162': 'Ăn nhiều vào nhé.', 's163': 'Đừng nói thế mà.',
    's167': 'Vào nhà đi anh.', 's242': 'Không có ai cả.', 's248': 'Thế được chưa?', 's249': 'Để đấy cho em.', 's250': 'Nghe em nói này.', 's184': 'Em chưa ăn gì cả.',
    's235': 'Thế giờ mình đi đâu?', 's238': 'Nhà em ở đây này.', 's210': 'Nó nói thế đấy anh.', 's211': 'Em không nghe gì cả.', 's214': 'Trong này có gì thế anh?',
    's222': 'Bọn mình đi ăn gì đi.', 's11': 'Xin lỗi nhé.', 's21': 'Chắc thế.', 's30': 'Thật à?', 's37': 'Chờ chút nhé.', 's91': 'Đắt quá!', 's10': 'Không có gì.',
    's34': 'Tính tiền nhé.', 's39': 'Để em xem.', 's44': 'Mai gặp nhé.', 's80': 'Cẩn thận nhé.', 's85': 'Em đến ngay.', 's100': 'Chúc mừng nhé.', 's42': 'Em đi trước nhé.',
    's108': 'Cuối tuần vui nhé.', 's120': 'Em nói thật mà.', 's127': 'Em nhớ rồi nhé.', 's149': 'Đi bằng gì thế?', 's161': 'Mình đi cùng nhé.', 's168': 'Cẩn thận xe nhé.',
    's169': 'Nhớ gọi cho em nhé.', 's171': 'Cho em xem thử.', 's172': 'Ít đá thôi nhé.', 's173': 'Gói mang về hộ em.', 's175': 'Em sắp đến rồi.', 's176': 'Em đến muộn chút nhé.',
    's186': 'Em đi ngủ nhé.', 's188': 'Tắc đường quá.', 's195': 'Buồn cười quá.', 's137': 'Hôm nay thứ mấy thế?', 's154': 'Cho em cốc nước nhé.', 's170': 'Nhắn tin cho em nhé.',
    's213': 'Từ đây đến đó bao xa?', 's215': 'Em đi đường nào thế?', 's218': 'Cho em hai cốc cà phê nhé.', 's220': 'Chú ơi, cho cháu xuống đây ạ.', 's225': 'Em muốn đến chỗ này.',
    's227': 'Em ra ngoài chút nhé.', 's228': 'Em đau bụng rồi.',
}
# 북부 독음: 북부 회화의 독음을 먼저 쓰고, 없으면 남부 독음의 첫소리를 북부식으로(d·gi·r → ㅈ).
NORTH_READ = {'vâng': '벙', 'ạ': '아', 'thế': '테', 'nhé': '녜', 'nào': '나오', 'đấy': '더이', 'cả': '까', 'đến': '덴', 'ngay': '응아이', 'xem': '쌤', 'thật': '텃', 'đắt': '닷',
              'muộn': '무온', 'cốc': '꼭', 'cháu': '짜우', 'gói': '고이', 'hộ': '호', 'tắc': '딱', 'bọn': '본', 'cùng': '꿍', 'à': '아', 'này': '나이', 'vào': '바오', 'buồn': '부온'}


def north_dict(D):
    import collections, glob
    import build_ns_diff_vi as N
    c = collections.defaultdict(collections.Counter)
    for f in glob.glob(f'{ROOT}/assets/data/dialogues/north/R1/*/*.json'):
        for t in json.load(open(f, encoding='utf-8'))['turns']:
            x, y = t.get('tl', '').split(), t.get('rd', '').split()
            if x and len(x) == len(y):
                for u, v in zip(x, y):
                    if u.strip(P + '"') and v.strip(P + '"'):
                        c[u.strip(P + '"').lower()][v.strip(P + '"')] += 1
    out = {}
    for k, v in D.items():            # 남부 독음 → 북부식 첫소리
        r = v
        for t in N.kind(k):
            if t != 'nga':
                r = N.north_hangul(r, t)
        out[k] = r
    out.update(NORTH_READ)
    out.update({k: v.most_common(1)[0][0] for k, v in c.items()})
    return out


def main():
    src = json.load(open(f'{ROOT}/assets/data/sentences/vi_l0_sentences.json', encoding='utf-8'))
    D = B.readings(); D.update({'tôi': '또이', 'bạn': '반', 'chị': '찌', 'em': '엠', 'anh': '안'})
    DN = north_dict(D)
    os.makedirs(f'{ROOT}/assets/data/sentences/addr', exist_ok=True)
    ids = {x['id'] for st in src['sets'] for x in st['sentences']}
    assert set(NORTH) <= ids, sorted(set(NORTH) - ids)
    for dialect, dic in (('south', D), ('north', DN)):
        for key, (me, you, label, low) in PRESETS.items():
            sets = []; changed = 0; n = 0; miss = set()
            for st in src['sets']:
                ss = []
                for x in st['sentences']:
                    if low and x['id'] in JUNIOR_ONLY:
                        continue
                    base = NORTH.get(x['id'], x['vi']) if dialect == 'north' else x['vi']
                    vi = base if key == 'em' or x['id'] in FIXED else swap(base, me, you)
                    changed += vi != base; n += 1
                    ko = x['ko'] if key == 'em' else casual(x['id'], x['ko']) if low else neutral(x['ko'])
                    rd = []
                    for w in vi.split():
                        c = w.strip(P).lower()
                        if c not in dic:
                            miss.add(c)
                        rd.append(dic.get(c, '?') + w[len(w.rstrip(P)):])
                    ss.append({'id': x['id'], 'vi': vi, 'rd': ' '.join(rd), 'ko': ko})
                sets.append({'id': st['id'], 'title': st['title'], 'sentences': ss})
            name = f'vi_l0_{key}.json' if dialect == 'south' else f'vi_l0_north_{key}.json'
            out = {'_meta': f'자주 쓰는 짧은 문장 — {"남부" if dialect == "south" else "북부"} · 자기 호칭 「{me}」 판(상대 {you}, {label}). tools/build_l0_addr_vi.py 가 만든다(손으로 고치지 말 것).',
                   'dialect': dialect, 'self': me, 'other': you, 'label': label, 'sets': sets}
            json.dump(out, open(f'{ROOT}/assets/data/sentences/addr/{name}', 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
            print(dialect, key, me, you, '문장', n, '호칭이 바뀐 문장', changed, '독음 없음', sorted(miss))


if __name__ == '__main__':
    main()
