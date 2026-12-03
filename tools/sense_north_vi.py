#!/usr/bin/env python3
"""언어감각 원고(assets/data/grammar/sense_course.json)의 문장마다 북부판(tl_n·rd_n)을 붙인다 — 원고는 그대로 두고 덧붙이기만.
  python3 tools/sense_north_vi.py
남부와 글자가 같으면 독음만 북부식으로. 원고를 고친 뒤 다시 돌리면 북부판도 다시 만든다."""
import json, re, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
from north_words_vi import north
from finalize_vi import build_dict, reading, north_read
R = Path(__file__).resolve().parent.parent
MARK = re.compile(r'\{([^|}]+)\|\d+\}')
# 손으로 정한 것(북부 영상 문장과 맞춤): 부모에게 답 = vâng, 반미 세는 말 = cái, 지명은 북쪽 것, 무게 = cân
FIX = [('Dạ {con|2} ra đây rồi.', 'Vâng, {con|2} ra đây rồi ạ.'), ('{ổ|1}', '{cái|1}'), ('ổ bánh mì', 'cái bánh mì'), ('Vũng Tàu', 'Hạ Long'), ('mấy ký', 'mấy cân'), ('hai ký', 'hai cân')]
READ = {'cốc': '꼭', 'vâng': '벙', 'hạ': '하', 'long': '롱', 'bát': '밧', 'quả': '꾸아', 'lợn': '런', 'đấy': '더이', 'nhỉ': '니', 'muộn': '무온', 'bố': '보', 'ấy': '어이', 'ơ': '어', 'ngõ': '응오', 'tao': '따오', 'tắc': '딱', 'cân': '껀',
        'tầng': '떵', 'nghìn': '응인', 'mũ': '무', 'thìa': '티어', 'béo': '배오', 'ngã': '응아', 'thuyền': '투옌', 'tìm': '띰', 'mãi': '마이', 'đỗ': '도', 'rẽ': '래', 'dùng': '융', 'ngô': '응오', 'lễ': '레', 'tớ': '떠'}
plain = lambda t: MARK.sub(r'\1', t)


def main():
    p = R / 'assets/data/grammar/sense_course.json'; j = json.loads(p.read_text(encoding='utf-8'))
    D = build_dict()
    for k, v in READ.items():
        D.setdefault(k, v)
    P = '"\'“”().,!?…:;—-'
    for lv in j['levels']:   # 이 원고에 이미 있는 독음(남부)을 먼저 쓴다
        for ls in lv['lessons']:
            for x in ls.get('sentences', []) + [y for q in ls.get('points', []) for y in q['sentences']]:
                a, b = plain(x['tl']).split(), x.get('rd', '').split()
                if len(a) == len(b):
                    for u, v in zip(a, b):
                        if u.strip(P) and v.strip(P):
                            D[u.strip(P).lower()] = v.strip(P)
    n = 0; miss = set()
    for lv in j['levels']:
        for ls in lv['lessons']:
            talk = ls.get('sentences', []); rough = any(re.search(r'\bm[àầ]y\b', x['tl'].lower()) for x in talk)
            for s in talk + [y for q in ls.get('points', []) for y in q['sentences']]:
                s.pop('tl_n', None); s.pop('rd_n', None)
                tl = s['tl']
                if rough and s in talk:   # mày 와 짝이 되는 말은 북부에서 tao
                    tl = re.sub(r'\btui\b', 'tao', tl); tl = re.sub(r'\bTui\b', 'Tao', tl)
                for a, b in FIX:
                    tl = tl.replace(a, b)
                tl = north(tl); m = set()
                rd = north_read(plain(tl), reading(plain(tl), D, m))
                if m:   # 독음을 못 붙인 문장은 남부 독음을 북부식으로만
                    miss |= m; rd = north_read(plain(s['tl']), s.get('rd', '')) if tl == s['tl'] else None
                if tl != s['tl']:
                    s['tl_n'] = tl; n += 1
                if rd and rd != s.get('rd'):
                    s['rd_n'] = rd
    p.write_text(json.dumps(j, ensure_ascii=False, indent=1) + '\n', encoding='utf-8')
    print('북부판 문장', n, '독음 없는 음절', sorted(miss))


if __name__ == '__main__':
    main()
