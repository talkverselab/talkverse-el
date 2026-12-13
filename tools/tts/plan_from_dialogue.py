#!/usr/bin/python3
"""감정 계획 data/tts/plan/<편id>.json 만들기(그리스어, 12-13 VoxCPM2 준비).
  python3 tools/tts/plan_from_dialogue.py [편id...]   (없으면 아래 EMO 에 있는 편 전부)
그리스어 회화 파일에는 감정 칸이 없어서 턴마다 감정 하나를 EMO 에 적었다(한국어 뜻을 읽고 Claude 가 고름, 12-13). 턴 본문 전체가 조각 하나.
여성판 tl_f 가 있는 턴은 f.segs 도 같은 감정으로. 회화 파일은 고치지 않는다.
목소리: B 이름표(괄호 앞 이름 + 괄호 안 역할)를 CAST 에서 찾는다. speakers_f(여성 학습자판 B, 예: 다나이)가 다르면 cast_f.
한 번만 나오는 인물은 나이·역할이 맞는 목소리에 차례로 돌려 배정(pl 52286c5 방식). 찾지 못하면 멈춘다."""
import json, sys
import ttslib as L
CAST = {'엘레니': 'eleni', '다나이': 'danai', '디미트리스(친구)': 'dimitris', '소피아': 'woman_y2',
        # 한 번 나오는 또래(20대) — 여자 woman_y → woman_y2, 남자 man_y → man_y2 를 편 순서대로
        '카테리나(친구)': 'woman_y', '마리아(카페 점원)': 'woman_y2', '안나(친구)': 'woman_y', '크리스티나(친구)': 'woman_y2', '레나(친구)': 'woman_y',
        '미할리스(친구)': 'man_y', '페트로스(동료)': 'man_y2', '키리아코스(호텔 직원)': 'man_y', '타소스(은행 직원)': 'man_y2',
        # 중년·윗사람(아주머니·사장·직업인·이웃·행인)
        '불라 아주머니(빵집)': 'woman_m', '레나 아주머니': 'woman_m', '디미트라 아주머니(집주인)': 'woman_m', '올가(사장)': 'woman_m',
        '니코스(이웃)': 'man_m', '요르고스(행인)': 'man_m', '코스타스(택시 기사)': 'man_m', '타나시스(선생님)': 'man_m', '바실리스(행인)': 'man_m',
        '알렉시스(의사)': 'man_m', '스텔리오스(경찰관)': 'man_m', '야니스(이웃)': 'man_o', '파나요티스(연인의 아버지)': 'man_o'}
K = {'n': 'neutral', 'p': 'polite', 'st': 'stiff', 'c': 'cheerful', 'a': 'amused', 't': 'teasing', 'x': 'excited', 's': 'surprised',
     'k': 'tsukkomi', 'an': 'annoyed', 'sd': 'sad', 'w': 'worried', 'f': 'flustered', 'sh': 'shy', 'g': 'gentle'}
EMO = {
    'l1_sh_01': 'c x sh c c n x c', 'l1_sh_02': 'p p a n s f g c', 'l1_sh_03': 'p p f p p p n f', 'l1_sh_04': 'p p c s sh p n c',
    'l1_sh_05': 'c n x w c c c x', 'l1_sh_06': 'an f an f an t s t', 'l1_sh_07': 'c f n f a a c c', 'l1_sh_08': 'p s sh c x c f a',
    'l1_sh_09': 'g f f t f s sh t', 'l1_sh_10': 'w p w n w n x a', 'l1_sh_11': 'c x c a c c c c', 'l1_sh_12': 'c t a c c t x t',
    'l1_sh_13': 'c w g n n s n c', 'l1_sh_14': 'p f g p c n c f', 'l1_sh_15': 'c x x n t sh t x', 'l1_sh_16': 'p g c c c a a x',
    'l1_sh_17': 'w sd w n g a g a', 'l1_sh_18': 'p n w n w x s x', 'l1_sh_19': 'sh sh sh x t c g c', 'l1_sh_20': 'g sd sd g sd g c c',
    'l2_lg_01': 'c g t g sd sd t sh g g t a', 'l2_lg_02': 'n c x f t k a c x n g sh', 'l2_lg_03': 'an n an w an g an x f g sd c',
    'l2_lg_04': 's x s g f g sh a c g t t', 'l2_lg_05': 'n st n st n st n st t f a a', 'l2_lg_06': 'p c p n p n p w g x n k',
    'l2_lg_07': 'p sd n n g w g w n s a t', 'l2_lg_08': 'c k t k s n a c a a a t', 'l2_lg_09': 'c st n n n p n p n f a a',
    'l2_lg_10': 'sd f an sd sd g sd w t g g a', 'l2_lg_11': 'c s n n x f a an c a k a', 'l2_lg_12': 'x f c g c n x s c n t sh',
    'l2_lg_13': 'p p p p p f p n p a a a', 'l2_lg_15': 'p p p c f an st an p n c a', 'l2_lg_16': 'sh g g g sh g g g sd g g g',
    'l2_lg_17': 'n w t f a f c sh g an g a', 'l2_lg_18': 's n s n n n sd c s c n t', 'l2_lg_19': 'f n w n x t f t sd a x t',
    'l2_lg_21': 'p st p st p st g st p st p a', 'l2_lg_22': 'c w x w g s n x a s t a', 'l2_lg_24': 'p w p w p w p sd p w g a',
    'l2_lg_25': 'n w sd w sd g sd g w g sd g', 'l2_lg_26': 'x c f t sh t k n w g t a',
}


def voice(d, label):
    v = CAST.get(label) or CAST.get(label.split('(')[0].strip())
    if not v:
        sys.exit(f"{d['id']}: B={label} 목소리 없음 — CAST 에 적을 것")
    return v


def plan(ep):
    d = json.load(open(L.EP[ep], encoding='utf-8')); e = EMO[ep].split()
    if len(e) != len(d['turns']):
        sys.exit(f'{ep}: 감정 {len(e)}개, 턴 {len(d["turns"])}개')
    P = {'ep': ep, 'cast': {'B': voice(d, d['speakers']['B'])}}
    if d.get('speakers_f') and d['speakers_f']['B'] != d['speakers']['B']:
        P['cast_f'] = {'B': voice(d, d['speakers_f']['B'])}
    P['turns'] = {}
    for t, k in zip(d['turns'], e):
        T = {'segs': [[K[k], t['tl']]]}
        if t.get('tl_f'):
            T['f'] = {'segs': [[K[k], t['tl_f']]]}
        P['turns'][str(t['num'])] = T
    return P


def main():
    for ep in sys.argv[1:] or sorted(EMO):
        P = plan(ep)
        json.dump(P, open(f'{L.R}/data/tts/plan/{ep}.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
        print(ep, len(P['turns']), '턴', P['cast'], P.get('cast_f', ''))


if __name__ == '__main__':
    main()
