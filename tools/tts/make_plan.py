#!/usr/bin/python3
import sys as _s; _s.exit("그리스어앱: 베트남어 복사본 도구(voices_vi.json·vi 계획용) — 그리스어 음성은 plan_from_dialogue.py·run_all.py(TTS_ENGINE=vox). 12-13")
"""회화 파일의 감정 열 → 감정 계획 자동 생성. 감정을 손으로 다시 적지 않게 한다(사용자 지시 2026-11-07).
  python3 tools/tts/make_plan.py [편id...]    (없으면 감정 열이 있는 남부 편 전부)
턴의 `segs`([감정, 본문] 목록)가 있으면 그 감정들, 없으면 `emotion`. 여자판은 `segs_f`·`emotion_f` 가 있으면 `turns_f` 에 넣는다.
목소리는 B 표기·b_gender 로 정한다(PLAN_GUIDE). 턴 하나라도 감정 열이 없는 편은 건너뛴다(손으로 쓴 옛 계획은 그대로 둔다).
남부·북부가 같은 계획을 쓴다. 북부판 감정 열은 읽지 않는다."""
import json, sys
import ttslib as L


def voice(label, male):
    k = label.split('(')[0].strip(); note = label[len(k):]
    if '주인공' in note:
        return 'khoa' if male else 'thu'
    if k == 'bé':
        return 'kid'
    if k in ('chú', 'cán bộ'):
        return 'man_m'
    if k == 'cô':
        return 'woman_m'
    if k in ('bà', 'ông') and '친구' not in note:
        return 'man_o' if male else 'woman_o'
    return 'man_y' if male else 'woman_y'


def emos(t, fx=''):
    s = t.get('segs' + fx)
    if s:
        return [x[0] for x in s]
    e = t.get('emotion' + fx)
    return [e] if e else None


def plan(d):
    turns = {str(t['num']): emos(t) for t in d['turns']}
    if not all(turns.values()):
        return None
    bad = {e for v in turns.values() for e in v if e not in L.V['emotions']}
    if bad:
        sys.exit(f"{d['id']} 없는 감정 {sorted(bad)}")
    male = d.get('b_gender') == 'male'; P = {'ep': d['id'], 'cast': {'B': voice(d['speakers']['B'], male)}}
    if d.get('b_gender_f') and d['b_gender_f'] != d.get('b_gender'):
        P['cast_f'] = {'B': voice(d.get('speakers_f', d['speakers'])['B'], d['b_gender_f'] == 'male')}
    P['turns'] = turns
    tf = {str(t['num']): emos(t, '_f') for t in d['turns'] if emos(t, '_f')}
    if tf:
        P['turns_f'] = tf
    return P


def main():
    n = 0
    for ep in sys.argv[1:] or sorted(L.EP):
        P = plan(json.load(open(L.EP[ep], encoding='utf-8')))
        if P:
            json.dump(P, open(f'{L.R}/data/tts/plan/{ep}.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=1); n += 1
    print('계획', n)


if __name__ == '__main__':
    main()
