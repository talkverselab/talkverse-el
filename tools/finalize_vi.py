#!/usr/bin/env python3
"""Grok 재작성본을 골라 확정한 대사를 편 파일에 쓴다(남녀 두 벌 + 턴 감정, 2026-11-09).
  python3 tools/finalize_vi.py data/review/final/<편id>.txt ...
명세 파일(줄 단위):
  twist 5                       반전 턴 번호
  expr còn|đúng không           핵심 표현(대사에 있어야 함, 없으면 경고)
  read từ=뜨 lạ=라              독음 사전에 없는 낱말의 남부 독음(필요할 때만)
  [m]                           남자 학습자판 8줄: 번호 화자 감정 | 베트남어 | 한국어   (감정 둘 = surprised>gentle)
  [f]                           여자 학습자판 8줄(같은 형식)
독음은 기존 회화의 낱말-독음 짝으로 만들고 tool/viet_read_south.fix_read 로 남부식 보정. 사전에 없는 낱말은 모아서 멈춘다.
편 파일에는 tl·rd·ko·emotion(또는 segs)과, 여자판이 다를 때 tl_f·rd_f·ko_f·emotion_f(segs_f) 를 쓰고 f_written=true 로 표시한다
(make_female_vi.py 가 이 편의 *_f 를 덮어쓰지 않는다).
  --north : 북부판(assets/data/dialogues/north/R1) 에 쓴다. 독음은 같은 사전에서 만들고 초성을 북부식으로(r·d·gi → ㅈ).
           북부 정본은 Gemini 재작성본(사용자 지시 2026-11-10 — Claude 초안 → Gemini 가 AI 지문 없이 다시 씀). 그다음: make_female_vi.py → add_lemmas_vi.py → add_emoji_vi.py → tools/tts/make_plan.py."""
import collections, glob, json, re, sys
from pathlib import Path
R = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(R / 'tool'))
from viet_read_south import fix_read  # noqa: E402
EMO = set(json.load(open(R / 'data/tts/voices.json', encoding='utf-8'))['emotions'])
P = '"\'“”().,!?…:;—-'


def core(w):
    return w.strip(P).lower()


def build_dict():
    c = collections.defaultdict(collections.Counter)
    for f in glob.glob(str(R / 'assets/data/dialogues/south/R1/*/*.json')):
        for t in json.load(open(f, encoding='utf-8'))['turns']:
            for a, b in ((t.get('tl', ''), t.get('rd', '')), (t.get('tl_f', ''), t.get('rd_f', ''))):
                x, y = a.split(), b.split()
                if x and len(x) == len(y):
                    for u, v in zip(x, y):
                        if core(u) and v.strip(P) and v.strip(P) != '·':  # 초안의 자리표시 독음 제외
                            c[core(u)][v.strip(P)] += 1
    return {k: v.most_common(1)[0][0] for k, v in c.items()}


def reading(tl, D, miss):
    out = []
    for w in tl.split():
        k = core(w)
        if k in ('{name}',):
            out.append(w); continue
        r = D.get(k)
        if r is None:
            miss.add(k); r = '?'
        m = re.match(r'^([' + re.escape(P) + r']*)(.*?)([' + re.escape(P) + r']*)$', w)
        out.append(m.group(1) + r + m.group(3))
    return fix_read(tl, ' '.join(out))[0]


_Y2A = {2: 0, 6: 4, 12: 8, 17: 13, 3: 1, 7: 5}  # ㅑ→ㅏ ㅕ→ㅓ ㅛ→ㅗ ㅠ→ㅜ ㅒ→ㅐ ㅖ→ㅔ


def north_read(tl, rd):
    """남부식 독음의 초성을 북부식으로: r → ㅈ, d·gi → ㅈ(활음 제거). 토큰 수가 다르면 그대로."""
    vt, rt = tl.split(), rd.split()
    if len(vt) != len(rt):
        return rd
    out = []
    for w, r in zip(vt, rt):
        wl = w.strip(P).lower()
        si = ord(r[0]) - 0xAC00 if r else -1
        if wl and 0 <= si < 11172 and (wl[0] in 'rd' or (wl[0] == 'g' and len(wl) > 1 and wl[1] in 'iìíỉĩị')):
            l, v, t = si // 588, (si // 28) % 21, si % 28
            if wl[0] == 'r' and l == 5:
                l = 12
            elif wl[0] != 'r' and l == 11:
                l, v = 12, _Y2A.get(v, v)
            r = chr(0xAC00 + (l * 21 + v) * 28 + t) + r[1:]
        out.append(r)
    return ' '.join(out)


def emo_fields(e, tl):
    es = e.split('>')
    bad = [x for x in es if x not in EMO]
    if bad:
        raise SystemExit(f'없는 감정 {bad} — {tl}')
    if len(es) > 1:
        parts = []
        for x in re.split(r'(?<=[.?!…])\s+', tl):  # 말줄임 뒤 소문자는 같은 문장(ttslib 와 같은 규칙)
            if parts and x[:1].islower():
                parts[-1] += ' ' + x
            elif x:
                parts.append(x)
        if len(parts) >= 2:
            return {'segs': [[es[0], parts[0]], [es[1], ' '.join(parts[1:])]]}
    return {'emotion': es[0]}


def parse(p):
    S = {'m': [], 'f': [], 'read': {}, 'expr': [], 'twist': None, 'note': {}}; cur = None
    for raw in open(p, encoding='utf-8'):
        line = raw.strip()
        if not line or line.startswith('#'):
            continue
        if line in ('[m]', '[f]'):
            cur = line[1]; continue
        if line.startswith('twist '):
            S['twist'] = int(line.split()[1]); continue
        if line.startswith('note '):  # note <턴> <설명> — 북부판은 여기 적은 설명만 남긴다(남부 설명이 넘어오지 않게)
            n, txt = line[5:].split(' ', 1); S['note'][int(n)] = txt.strip(); continue
        if line.startswith('expr '):
            S['expr'] = [x.strip() for x in line[5:].split('|') if x.strip()]; continue
        if line.startswith('read '):
            for kv in line[5:].split():
                k, v = kv.split('='); S['read'][k.lower()] = v
            continue
        head, tl, ko = [x.strip() for x in line.split('|')]
        num, sp, emo = head.split()
        S[cur].append((int(num), sp, emo, tl, ko))
    return S


def main():
    global reading
    north = '--north' in sys.argv
    if north:
        _south = reading
        reading = lambda tl, D, miss: north_read(tl, _south(tl, D, miss))  # noqa: E731
    D = build_dict(); todo = []; miss = set()
    for p in [a for a in sys.argv[1:] if a != '--north']:
        S = parse(p); D.update(S['read']); eid = Path(p).stem.removesuffix('_north')
        f = glob.glob(str(R / f"assets/data/dialogues/{'north' if north else 'south'}/R1/*/{eid}.json"))[0]
        for g in 'mf':
            for _, _, _, tl, _ in S[g]:
                reading(tl, D, miss)
        todo.append((p, S, f))
    if miss:
        raise SystemExit('독음 없음(명세에 read 로 추가): ' + ' '.join(sorted(miss)))
    for p, S, f in todo:
        d = json.load(open(f, encoding='utf-8'))
        if len(S['m']) != len(d['turns']) or len(S['f']) != len(d['turns']):
            raise SystemExit(f"{d['id']} 턴 수 다름")
        for t, m, w in zip(d['turns'], S['m'], S['f']):
            assert t['num'] == m[0] == w[0] and t['speaker'] == m[1] == w[1], (d['id'], t['num'])
            for k in ('tl_f', 'rd_f', 'ko_f', 'emotion', 'segs', 'emotion_f', 'segs_f', 'lemmas_f'):
                t.pop(k, None)
            t['tl'], t['rd'], t['ko'] = m[3], reading(m[3], D, set()), m[4]
            t.update(emo_fields(m[2], m[3]))
            t['twist'] = t['num'] == S['twist']
            if t['num'] in S['note']:
                t['note'] = S['note'][t['num']]
            elif north:
                t.pop('note', None)
            if w[3] != m[3]:
                t['tl_f'] = w[3]; t['rd_f'] = reading(w[3], D, set())
            if w[4] != m[4]:
                t['ko_f'] = w[4]
            if w[2] != m[2] or w[3] != m[3]:
                ef = emo_fields(w[2], w[3])
                if ef != emo_fields(m[2], m[3]) or 'segs' in ef:
                    t.update({k + '_f': v for k, v in ef.items()})
        d['twist'] = S['twist']
        if S['expr']:
            d['expressions'] = S['expr']
        if north:  # 턴 tags 의 expr: 를 지금 대사·표현에 맞춘다(남부 표현 태그가 남지 않게)
            for t in d['turns']:
                t['tags'] = [g for g in t.get('tags', []) if not g.startswith('expr:')] + ['expr:' + x for x in d['expressions'] if x.lower() in t['tl'].lower()]
        lost = [x for x in d['expressions'] if not any(x.lower() in t['tl'].lower() for t in d['turns'])]
        d['f_written'] = True
        note = '2026-11-10 Gemini 재작성(북부, 남녀 두 벌·감정) 확정' if north else '2026-11-09 Grok 재작성(남녀 두 벌·감정) 확정'
        if north:
            d.pop('draft', None)
        if note not in d.get('review', ''):
            d['review'] = (d.get('review', '') + ' / ' + note).strip(' /')
        open(f, 'w', encoding='utf-8').write(json.dumps(d, ensure_ascii=False, indent=1) + '\n')
        print(d['id'], '확정', '· 표현 없음 ' + ','.join(lost) if lost else '')


if __name__ == '__main__':
    main()
