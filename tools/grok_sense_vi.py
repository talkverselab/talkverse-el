#!/usr/bin/env python3
"""언어감각 익히기 외울 대화 — Grok 이 뼈대만 받고 10줄을 새로 쓴다(2026-11-19, 원칙 grok-writes-dialogue).

  python3 tools/grok_sense_vi.py prompt L3          # 뼈대(급 이름·익힐 말·인물·상황·화자 순서·표시할 말)
  python3 tools/grok_sense_vi.py check L3 <답.md>   # 10줄·표시 번호 짝 확인(종료 코드 0 = 통과)
  python3 tools/grok_sense_vi.py take L3 <답.md>    # data/review/sense/grok_talk.json 에 넣음 → sense_course_vi.py 가 이걸 우선 씀
"""
import json
import re
import sys
from pathlib import Path

R = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(R / 'tools'))
import sense_course_vi as S  # noqa: E402

OUT = R / 'data/review/sense/grok_talk.json'
LINE = re.compile(r'^[\s*`#-]*(\d{1,2})\s*[.)]?\s*\**\s*([^:：*]+?)\s*\**\s*[:：]\s*\**\s*(.+?)\s+/\s+(.+?)\s*\**\s*$')

SCENE = {
    'L1': '한국인 여행자가 사이공에 온 첫날 작은 카페에서 음료를 주문하다가 점원과 이야기가 이어진다. 끝에 점원 쪽에서 뜻밖의 친절이 나온다.',
    'L2': '시장 과일 가게에서 학습자가 주인 아주머니에게 과일을 사다가, 아주머니가 옆에 있는 십대 딸을 부르면서 같은 사람인데도 부르는 말이 바뀐다.',
    'L3': '저녁에 친구가 한잔하러 가자고 조르고, 피곤한 학습자는 버티다가 결국 넘어간다. 말끝마다 기분이 실린다.',
    'L4': '아침에 친구가 전화로 지금 뭐 하냐고 묻는다. 학습자는 반미 줄을 서 있다가 약속에 늦어서, 이미 한 일·하고 있는 일·할 일이 계속 엇갈린다.',
    'L5': '편의점 계산대에서 점원이 봉투·적립 카드·할인 같은 것을 계속 묻고, 학습자는 물 한 병만 사려다 질문 공세를 받는다.',
    'L6': '길거리 가게에서 학습자가 반미와 사탕수수 주스를 사면서 개수를 세고, 주인이 이것저것 더 권한다. 마지막에 엉뚱한 것을 세게 된다.',
    'L7': '비 오는 날 오토바이 택시 기사에게 내릴 곳·속도·짐을 부탁하는데, 기사가 길을 헷갈린다.',
    'L8': '친구가 어제 왜 안 왔냐고 따지고, 학습자는 이유를 대며 다음 약속의 조건을 건다.',
    'L9': '쌀국수 가게에서 친구와 어제 간 가게와 맛·값·매운 정도를 비교한다.',
    'L10': '학습자가 휴대폰을 잃어버렸다가 되찾은 일을 친구에게 이야기한다. 당한 일과 받은 일이 번갈아 나온다.',
}


def level(lid):
    for x in S.LEVELS:
        if x[0] == lid:
            return x
    sys.exit('급 없음 ' + lid)


def marks(talk):
    """옛 대화에서 표시 번호마다 베트남어 낱말(소문자, 처음 나온 꼴)만 — 한국어 문장은 넘기지 않는다."""
    m = {}
    for _, tl, _ in talk:
        for w, n in S.MARK.findall(tl):
            m.setdefault(int(n), []).append(w.lower())
    return {n: sorted(set(v), key=v.index) for n, v in sorted(m.items())}


def prompt(lid):
    lid, ltitle, title, what, talk, foot, ref = level(lid)
    who = [w for w, _, _ in talk]
    cast = sorted(set(who), key=who.index)
    mk = marks(talk)
    return '\n'.join([
        f'[{lid}] 외울 대화 10줄 새로 쓰기(채팅 첫 메시지 규칙대로). 익힐 말: {title}',
        f'인물: 나 = 학습자(한국인 남성 20대 여행자), ' + ', '.join(c for c in cast if c != '나') + ' = 호찌민 사람',
        f'상황: {SCENE[lid]}',
        '화자 순서: ' + ' '.join(f'{i}{w}' for i, w in enumerate(who, 1)),
        '표시할 말(같은 번호 = 베트남어 낱말과 그 뜻의 한국어 낱말 짝, 새로 고르거나 더해도 됨): ' + ' · '.join(f'{n} ' + '/'.join(v) for n, v in mk.items()),
    ])


def grab(p, n_need):
    out = {}
    for l in Path(p).read_text(encoding='utf-8').splitlines():
        m = LINE.match(l.strip())
        if m and 1 <= int(m[1]) <= n_need:
            out[int(m[1])] = (m[2].strip(), m[3].strip(), m[4].strip())
    return out


def check(lid, p):
    talk = level(lid)[4]
    g = grab(p, len(talk))
    bad = []
    if len(g) != len(talk):
        bad.append(f'줄 {len(g)}/{len(talk)}')
    for i, (w, tl, ko) in g.items():
        a, b = {n for _, n in S.MARK.findall(tl)}, {n for _, n in S.MARK.findall(ko)}
        if a != b:
            bad.append(f'{i}줄 표시 번호 다름')
        if re.search(r'\{[^}]*\|\s*\}', tl + ko):
            bad.append(f'{i}줄 번호 빈 표시')
        if len(S.plain(tl).split()) > 12:
            bad.append(f'{i}줄 {len(S.plain(tl).split())}음절')
    return g, bad


def main():
    cmd, lid = sys.argv[1], sys.argv[2]
    if cmd == 'prompt':
        print(prompt(lid))
    elif cmd in ('check', 'take'):
        g, bad = check(lid, sys.argv[3])
        if bad:
            print(lid, ' · '.join(bad))
            sys.exit(1)
        if cmd == 'take':
            talk = level(lid)[4]
            d = json.loads(OUT.read_text(encoding='utf-8')) if OUT.exists() else {}
            d[lid] = [[talk[i - 1][0], g[i][1], g[i][2]] for i in range(1, len(talk) + 1)]  # 화자 이름은 뼈대 그대로
            OUT.parent.mkdir(parents=True, exist_ok=True)
            OUT.write_text(json.dumps(d, ensure_ascii=False, indent=1) + '\n', encoding='utf-8')
            print('가져옴', lid)


if __name__ == '__main__':
    main()
