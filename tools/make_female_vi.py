#!/usr/bin/env python3
"""여자 학습자판 대사 만들기(2026-11-04 사용자 결정: 호칭만 자동 치환 + 연애편은 B 를 남자로).
턴마다 tl_f·rd_f(·ko_f) 를 남자판과 다를 때만 넣고, 편에 speakers_f·scene_f·b_gender(_f) 를 넣는다. 앱은 학습자가 여자면 *_f 를 먼저 쓴다.
- 일반 편: A 를 가리키는 anh → chị(A 가 손위 — 점원·직원·심사관 편), 남부 친구 호칭 ông → bà. 제3자 'anh chủ' 는 그대로.
- 연애편(B = 여자 주인공 → 남자 주인공): anh ↔ em 맞바꿈(A em ↔ B anh) 뒤 data/female/overrides.json 의 손질 줄을 얹는다.
- 성별이 드러나는 낱말(bạn gái·đẹp trai 등)도 overrides 로.
  python3 tools/make_female_vi.py        → 바뀐 편 수 출력. 그다음 ~/.venvs/vi/bin/python tools/add_lemmas_vi.py(lemmas_f)"""
import glob, json, re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
OV = json.loads((ROOT / 'data/female/overrides.json').read_text(encoding='utf-8'))
AS_CHI = {'r1_airport_s2', 'r1_cafe_s1', 'r1_cafe_s2', 'r1_home_s3', 'r1_moto_s2', 'r1_moto_s3', 'r1_store_s1', 'r1_barber_s1', 'r1_sim_s1', 'r1_bakery_s1', 'r1_chat_s14', 'r1_gym_s1', 'r1_pharmacy_s1', 'r1_midautumn_s1', 'r1_office_s8', 'r1_lixi_s1', 'r1_blackout_s1', 'r1_interview_s1'}  # A 를 anh 으로 부르는 편 → chị
FRIEND_ONG = {'r1_school_s5', 'r1_rooftop_s1', 'r1_rooftop_s3', 'r1_rooftop_s4', 'r1_school_s2', 'r1_chat_s2', 'r1_chat_s8', 'r1_karaoke_s1', 'r1_chat_s15', 'r1_photo_s1', 'r1_birthday_s1', 'r1_durian_s1'}  # 남부 친구가 A 를 ông → bà
LOVE = {'r1_cafe_s3', 'r1_cafe_s4', 'r1_park_s1', 'r1_park_s3', 'r1_chat_s1', 'r1_chat_s4', 'r1_cafe_s5', 'r1_park_s4', 'r1_hotel_s1', 'r1_chat_s7', 'r1_chat_s9', 'r1_beach_s1', 'r1_chat_s10', 'r1_chat_s11', 'r1_food_s2', 'r1_rain_s2', 'r1_rooftop_s5', 'r1_chat_s13', 'r1_moto_s8', 'r1_chat_s16', 'r1_cinema_s1', 'r1_chat_s17', 'r1_park_s5', 'r1_bookstore_s1', 'r1_beach_s2', 'r1_grab_s1', 'r1_bus_s3', 'r1_tutor_s1', 'r1_flower_s1', 'r1_library_s1', 'r1_river_s1', 'r1_tailor_s2'}
READ = {'anh': '안', 'chị': '찌', 'em': '엠', 'ông': '옹', 'bà': '바'}
MALE_B = ('chú', 'cán bộ', 'ông(', 'em(카페', 'em(퍼', 'em(호텔', 'em(공항')  # 조연 시트: 점원 em = 10대 후반 남
P = '"\'“”().,!?…:;'


def swap(tl, rd, table, skip_next=()):
    a, b = tl.split(), rd.split()
    ok = len(a) == len(b)
    for i, w in enumerate(a):
        core = w.strip(P)
        lo = core.lower()
        if lo not in table:
            continue
        nxt = a[i + 1].strip(P).lower() if i + 1 < len(a) else ''
        if nxt in skip_next:
            continue
        new = table[lo]
        new = new[0].upper() + new[1:] if core[:1].isupper() else new
        a[i] = w.replace(core, new, 1)
        if ok:
            b[i] = b[i].replace(READ[lo], READ[table[lo]], 1)
    return ' '.join(a), ' '.join(b) if ok else rd


def main():
    n = 0
    for f in sorted(glob.glob(str(ROOT / 'assets/data/dialogues/*/R1/*/*.json'))):
        d = json.loads(open(f, encoding='utf-8').read())
        eid, var = d['id'], d.get('variant', 'south')
        bsp = d['speakers'].get('B', '')
        d['b_gender'] = 'male' if bsp.startswith(MALE_B) else 'female'
        ov = OV.get(f'{var}:{eid}', {})
        # 남녀 두 벌로 따로 쓴 편(2026-11-07 사용자 결정, tools/finalize_vi.py 가 f_written 표시)은 대사 *_f 를 건드리지 않는다
        for t in ([] if d.get('f_written') else d['turns']):
            for k in ('tl_f', 'rd_f', 'ko_f'):
                t.pop(k, None)
            tl, rd = t['tl'], t.get('rd', '')
            if eid in LOVE:
                tl, rd = swap(tl, rd, {'anh': 'em', 'em': 'anh'})
            elif eid in AS_CHI:
                tl, rd = swap(tl, rd, {'anh': 'chị'}, skip_next=('chủ',))
            elif eid in FRIEND_ONG and var == 'south':
                tl, rd = swap(tl, rd, {'ông': 'bà'}, skip_next=('minh',))
            o = ov.get(str(t['num']), {})
            tl, rd = o.get('tl', tl), o.get('rd', rd)
            if tl != t['tl']:
                t['tl_f'] = tl
            if rd != t.get('rd', ''):
                t['rd_f'] = rd
            if 'ko' in o and o['ko'] != t['ko']:
                t['ko_f'] = o['ko']
        for k in ('speakers_f', 'scene_f', 'b_gender_f'):
            if not d.get('f_written'):
                d.pop(k, None)
        if d.get('f_written'):
            pass
        elif eid in LOVE:
            d['speakers_f'] = {'A': '{name}', 'B': 'anh(남자 주인공)'}
            d['scene_f'] = ov.get('scene') or d['scene'].replace('그녀', '그')
            d['b_gender_f'] = 'male'
        if bsp.startswith('ông(') and not d.get('f_written'):  # 남자 학습자의 남자 친구 ↔ 여자 학습자의 여자 친구(bà)
            d['speakers_f'] = {'A': '{name}', 'B': bsp.replace('ông(', 'bà(', 1)}
            d['b_gender_f'] = 'female'
        out = json.dumps(d, ensure_ascii=False, indent=1) + '\n'
        if out != open(f, encoding='utf-8').read():
            open(f, 'w', encoding='utf-8').write(out); n += 1
    print('바뀐 편', n)


if __name__ == '__main__':
    main()
