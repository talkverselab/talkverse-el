#!/usr/bin/env python3
"""앱에 넣는 절벽구간 자료를 만든다(2026-12-02). 서버 원고(script_publish)로도 나가므로 새 빌드 없이 고칠 수 있다.
  python3 tools/freq/build_cliff_app_vi.py
  data/review/cliff_words_2888.csv → assets/data/cliff/words_vi.json   {words:[{rank,word,reading,ko,x?}]}  x = 가르치지 않는 까닭(있으면 제외 낱말)
  아래 LEVELS·글              → assets/data/cliff/levels_vi.json  소개 화면·절벽 단어 화면이 읽는다"""
import csv, json, os
os.chdir(os.path.join(os.path.dirname(__file__), '..', '..'))
W = list(csv.DictReader(open('data/review/cliff_words_2888.csv', encoding='utf-8-sig')))
tot = sum(int(r['freq']) for r in csv.DictReader(open('data/review/cliff_words_all.csv', encoding='utf-8-sig')))
words = []
for r in W:
    w = {'rank': int(r['rank']), 'word': r['word'], 'reading': r['reading'], 'ko': r['ko']}
    if r['status'] == '제외': w['x'] = r['reason']
    words.append(w)
json.dump({'words': words}, open('assets/data/cliff/words_vi.json', 'w', encoding='utf-8'), ensure_ascii=False, separators=(',', ':'))

LEVELS = [   # 뜻·형식 = 사용자 확정 문구(2026-12-02)
    ('L0', 1, 120, '화자들이 가장 많이 쓰는 문장', '자주 쓰는 문장을 12개씩 한 묶음, 누적 복습', '말의 뼈대입니다. 부정·의문·대답과 호칭, 문장을 잇는 말이고 거의 다 한 음절입니다.', 'không · rồi · gì · sao · đừng · cảm ơn'),
    ('L1', 121, 525, '챗으로 갈 수 있는 교두보', '짧은 채팅(8줄)', '기본 동사와 형용사입니다. 몸으로 하는 동작, 가족·시간·수, 기분을 말합니다.', 'có thể · tại sao · đứng · trả · điện thoại'),
    ('L2', 526, 879, '친구를 만들 수 있는 교두보', '연애 위주의 긴 채팅·대화(8~12줄)', '생활 낱말입니다. 가게·음식·여행, 사람 사이의 일을 말합니다.', 'chợ · quán · nhà hàng · du lịch · người thân'),
    ('L3', 880, 1688, '일상 회화 가능', '장면 회화', '장면 낱말입니다. 직업·성격·생각과, 장면마다 다른 물건 이름입니다.', 'phát hiện · tính cách · nhân viên · cà phê · taxi'),
    ('L4', 1689, 2888, '원하는 분야의 이야기 가능', '다섯 주제로 나눈 회화', '분야 낱말입니다. 여행·일·음식 같은 분야에 들어가야 쓰는 말입니다.', 'hộ chiếu · khách sạn · xe máy · phở'),
]
f = [int(r['freq']) for r in W]
levels = []
for key, a, b, meaning, form, feature, ex in LEVELS:
    seg = W[a - 1:b]
    levels.append({'key': key, 'from': a, 'to': b, 'words': b - a + 1, 'learn': sum(r['status'] == '학습' for r in seg),
                   'cum': round(sum(f[:b]) / tot * 100, 1), 'meaning': meaning, 'form': form, 'feature': feature, 'examples': ex})
doc = {
    'lead': '베트남 사람들이 주고받는 말에서 자주 나오는 낱말은 아주 적습니다. 처음 120개가 대화의 60%를 차지하고, 525개면 82%입니다. '
            '그 뒤로는 낱말을 아무리 더 외워도 들리는 비율이 조금씩만 오릅니다. 이 급한 경사를 「절벽」이라 부르고, 절벽이 꺾이는 자리마다 단계를 나눴습니다.',
    'sub': ['L0A', 93, 'L0B', 120],
    'levels': levels,
    'cap': 2888,
    # 주제 다섯 개(사용자 2026-12-02). merge = 편 폴더·옛 topic → 다섯 주제. 앱은 이 값을 서버 원고로 받는다.
    'domains': {
        'list': [{'key': 'travel', 'label': '여행', 'emoji': '🛵'}, {'key': 'life', 'label': '생활', 'emoji': '🏠'}, {'key': 'love', 'label': '연애', 'emoji': '💗'},
                 {'key': 'friends', 'label': '친구·문화', 'emoji': '☕'}, {'key': 'work', 'label': '일·공부', 'emoji': '💼'}],
        'merge': {'culture': 'friends', 'chat': 'friends', 'study': 'work', '언어교류앱': 'friends', '채팅': 'friends', '약속': 'love', '직장': 'work'},
    },
    'method': [
        '말뭉치: 베트남 드라마·예능 대사, 낱말 23만 개.',
        '단위: 낱말 하나를 1개로 셉니다. cà phê(커피)는 두 음절이지만 낱말 하나입니다.',
        '빈도: 각 낱말의 등장 횟수 ÷ 전체 등장 횟수. 가중치는 없습니다.',
        '끊는 법: L0는 전체의 60%에 닿는 자리(앞쪽 55%까지를 L0A, 나머지를 L0B로 나눕니다). L1은 L0를 뺀 나머지의 55%. '
        'L2·L3는 L0·L1을 뺀 나머지의 60%까지를 덮는 몫이 같게 둘로. L4는 그 뒤 낱말 1,200개입니다.',
        '학습 범위는 2,888개까지입니다. 영어 표기, 사람 이름, 12세 기준에 맞지 않는 말은 목록에 「제외」로 남겨 두고 가르치지 않습니다.',
    ],
    'use': [
        '자주 쓰는 문장: L0 낱말을 문장으로 익힙니다. 한 묶음 12문장, 둘째 묶음부터는 그 앞까지 배운 문장을 모두 다시 봅니다.',
        '회화: 단계마다 형식이 다릅니다. L1은 짧은 채팅, L2는 연애 위주의 긴 대화, L3는 장면 회화, L4는 주제별 회화입니다.',
        '절벽 단어: L0부터 L4까지 20개씩 한 단원입니다. 「회화 단어 포함」을 누르면 이 앱의 회화에 나오는 말이 뒤에 붙습니다.',
    ],
}
json.dump(doc, open('assets/data/cliff/levels_vi.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
print(len(words), '낱말 · 제외', sum('x' in w for w in words), [(l['key'], l['words'], l['learn'], l['cum']) for l in levels])
