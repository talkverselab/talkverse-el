#!/usr/bin/env python3
"""Grok 이 대사를 처음부터 쓰는 도구(2026-11-19 — 「클로드 초안 → 그록 작성, 클로드 지문 없애기」, uk: 첨부는 뼈대만·초안 한국어 옮겨 적지 말 것).
  python3 tools/grok_write_vi.py prompt <편id> m|f --north     뼈대 요청(장면·인물·말투·반전 줄·화자 순서·표현) 출력
  python3 tools/grok_write_vi.py take <편id> <m답> <f답> --north  Grok 답 → data/review/final/<편id>_north.txt (예전 것은 _north_gemini.txt 로 보관)
가져올 때 줄 수·화자 순서를 뼈대와 견준다. 메모(note)는 예전 낱말 풀이 중 새 대사에 그 낱말이 있는 것만 남기고 clean_notes_vi.clean 을 거친다.
그다음 finalize_vi.py --north → make_female_vi → add_lemmas_vi → add_emoji_vi."""
import glob, json, re, shutil, sys
from pathlib import Path
R = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(R / 'tools'))
from vi_dialogue import roles  # noqa: E402
from clean_notes_vi import clean  # noqa: E402
EMO = set(json.load(open(R / 'data/tts/voices.json', encoding='utf-8'))['emotions'])
LINE = re.compile(r'^[\s*`#-]*([1-8])\s*[.)]?\s*\**\s*([AB])\s*\**\s*\(\s*([a-z>]+)\s*\)\s*\**\s*:\s*\**\s*(.+?)\s+/\s+(.+?)\s*\**\s*$')


def ep(eid, north):
    return json.load(open(glob.glob(str(R / f"assets/data/dialogues/{'north' if north else 'south'}/R1/*/{eid}.json"))[0], encoding='utf-8'))


def prompt(eid, g, north):
    e = ep(eid, north); f = g == 'f'
    scene = (e.get('scene_f') or e['scene']) if f else e['scene']
    order = ' '.join(f"{t['num']}{t['speaker']}" for t in e['turns'])
    return (f"[{eid}-{'N' if north else 'S'}-{g.upper()}] {'여자' if f else '남자'} 학습자판 8줄 새로 쓰기(채팅 첫 메시지 규칙대로).\n"
            f"인물: {roles(e, f)}\n장면: {scene}\n말투: {e['register']}\n"
            f"반전: {e['twist']}번 줄({e.get('twist_type', 'chaos')})\n화자 순서: {order}\n"
            f"넣을 표현: {' · '.join(e.get('expressions') or []) or '-'}")


def grab(p):
    out = {}
    for l in open(p, encoding='utf-8').read().split('\n'):
        m = LINE.match(l.replace('**', ''))
        if m:
            out.setdefault(int(m[1]), (m[2], m[3], m[4].strip(' "“”'), m[5].strip(' "“”')))
    return out


def take(eid, pm, pf, north):
    e = ep(eid, north); want = [(t['num'], t['speaker']) for t in e['turns']]
    S = {'m': grab(pm), 'f': grab(pf)}
    for g in 'mf':
        got = [(n, S[g][n][0]) for n in sorted(S[g])]
        if got != want:
            raise SystemExit(f'{eid} {g}: 줄·화자 {got} ≠ 뼈대 {want}')
        for n, (sp, emo, tl, ko) in S[g].items():
            if any(x not in EMO for x in emo.split('>')):
                S[g][n] = (sp, 'neutral', tl, ko)
    out = R / f"data/review/final/{eid}{'_north' if north else ''}.txt"
    old = out.read_text(encoding='utf-8').split('\n') if out.exists() else []
    if out.exists():
        bak = out.with_name(out.stem + '_gemini.txt' if north else out.stem + '_grok1.txt')
        if not bak.exists():
            shutil.copy(out, bak)
    head = [l for l in old if l.startswith('read ')]
    allm = ' '.join(S['m'][n][2] + ' ' + S['f'][n][2] for n in S['m']).lower()
    expr = [x for x in (e.get('expressions') or []) if x.lower() in allm]
    notes = []
    for l in old:
        if not l.startswith('note '):
            continue
        n, txt = l[5:].split(' ', 1); n = int(n)
        line = (S['m'][n][2] + ' ' + S['f'][n][2]).lower()
        keep = []
        for part in clean(txt).split(' · '):
            term = part.split('=')[0].strip() if '=' in part else ''
            term = re.sub(r'\(.*?\)', '', term).replace('…', ' ').strip().lower()
            if term and all(w in line for w in term.split()):
                keep.append(part)
        if keep:
            notes.append(f'note {n} ' + ' · '.join(keep))
    body = [f"twist {e['twist']}", *head, 'expr ' + '|'.join(expr) if expr else '', *notes]
    for g in 'mf':
        body.append(f'[{g}]')
        body += [f"{n} {sp} {emo} | {tl} | {ko}" for n, (sp, emo, tl, ko) in sorted(S[g].items())]
    out.write_text('\n'.join(x for x in body if x) + '\n', encoding='utf-8')
    lost = [x for x in (e.get('expressions') or []) if x not in expr]
    print(f"{eid} 가져옴 · 메모 {len(notes)}줄" + (f" · 빠진 표현 {','.join(lost)}" if lost else ''))


# ── 옛 묶음(vi_r1·vi_r2·vi_flirt, 남부·남자 학습자 한 벌) ──
BUNDLE = {'r1': 'vi_r1_dialogues.json', 'r2': 'vi_r2_dialogues.json', 'flirt': 'vi_flirt_dialogues.json'}
BREADS = R / 'data/review/bundle_reads.txt'  # 사전에 없는 낱말 독음(read k=v …)


def bload(b):
    p = R / 'assets/data/dialogues' / BUNDLE[b]
    return p, json.load(open(p, encoding='utf-8'))


def bprompt(b, i):
    _, d = bload(b); x = next(x for x in d['dialogues'] if x['id'] == int(i))
    who = {'A': '학습자(한국인 남성 20대, anh)', 'B': '베트남 여성 20대(em)'}
    order = ' '.join(f"{n}{l['sp']}" for n, l in enumerate(x['lines'], 1))
    kind = {'r1': '여행 기초 회화(R1, 한 줄 3~12음절)', 'r2': '데이팅앱·언어교환앱 채팅 메시지(R2, 한 줄 최대 2문장, 채팅 말투)',
            'flirt': '작업·플러팅 회화(R1, 한 줄 3~12음절)'}[b]
    tw = x.get('twist')
    return (f"[{b}-{i}] 남자 학습자판 8줄 새로 쓰기(채팅 첫 메시지 규칙대로). 종류: {kind}\n"
            f"인물: A = {who['A']}, B = {who['B']}\n상황: {x['topic']} — {x['title']}\n"
            + (f"반전: 마지막 쪽에서 {tw}\n" if tw else '반전: 마지막 쪽에 한 번(유형은 자유)\n')
            + f"화자 순서: {order}\n" + (f"넣을 낱말: {' · '.join(x['targets'])}\n" if x.get('targets') else '')
            + "출력: 줄마다 `번호 화자 (감정): 베트남어 / 한국어` — 한국어 뜻을 꼭 ` / ` 뒤에 붙일 것.")


def btake(b, i, ans):
    sys.path.insert(0, str(R / 'tools'))
    from finalize_vi import build_dict, reading
    p, d = bload(b); x = next(x for x in d['dialogues'] if x['id'] == int(i))
    g = grab(ans); want = [(n, l['sp']) for n, l in enumerate(x['lines'], 1)]
    got = [(n, g[n][0]) for n in sorted(g)]
    if got != want:
        raise SystemExit(f'{b}-{i}: 줄·화자 {got} ≠ 뼈대 {want}')
    rd = 'read' in x['lines'][0]
    if rd:
        D = build_dict()
        for bb in BUNDLE:  # 옛 묶음 독음도 사전에
            for y in bload(bb)[1]['dialogues']:
                for l in y['lines']:
                    if l.get('read') and len(l['read'].split()) == len(l['vi'].split()):
                        for u, v in zip(l['vi'].split(), l['read'].split()):
                            D.setdefault(u.strip('"\'“”().,!?…:;—-').lower(), v.strip('"\'“”().,!?…:;—-'))
        if BREADS.exists():
            for kv in BREADS.read_text(encoding='utf-8').split():
                if '=' in kv:
                    k, v = kv.split('=', 1); D[k.lower()] = v
        miss = set()
        for n in g:
            reading(g[n][2], D, miss)
        if miss:
            raise SystemExit(f'{b}-{i} 독음 없음: ' + ' '.join(sorted(miss)))
    x['lines'] = [{'sp': g[n][0], 'vi': g[n][2], 'ko': g[n][3], **({'read': reading(g[n][2], D, set())} if rd else {})} for n in sorted(g)]
    x['grok'] = '2026-11-19 Grok 작성(뼈대만 주고 새로 씀)'
    nl = '\r\n' if b'\r\n' in open(p, 'rb').read(4096) else '\n'  # 옛 묶음은 CRLF — 줄 끝을 그대로 둔다
    if b == 'r2':  # 손으로 맞춘 촘촘한 꼴 그대로
        from r2_json_vi import dump
        open(p, 'w', encoding='utf-8', newline=nl).write(dump(d))
    else:
        open(p, 'w', encoding='utf-8', newline=nl).write(json.dumps(d, ensure_ascii=False, indent=1) + '\n')
    print(f'{b}-{i} 가져옴')


if __name__ == '__main__':
    a = [x for x in sys.argv[1:] if x != '--north']; north = '--north' in sys.argv
    if a[0] == 'prompt':
        print(prompt(a[1], a[2], north))
    elif a[0] == 'check':  # 줄 수·화자 순서가 뼈대와 같으면 0
        e = ep(a[1], north); g = grab(a[2])
        sys.exit(0 if [(n, g[n][0]) for n in sorted(g)] == [(t['num'], t['speaker']) for t in e['turns']] else 1)
    elif a[0] == 'bprompt':
        print(bprompt(a[1], a[2]))
    elif a[0] == 'bcheck':
        _, d = bload(a[1]); x = next(x for x in d['dialogues'] if x['id'] == int(a[2])); g = grab(a[3])
        sys.exit(0 if [(n, g[n][0]) for n in sorted(g)] == [(n, l['sp']) for n, l in enumerate(x['lines'], 1)] else 1)
    elif a[0] == 'btake':
        btake(a[1], a[2], a[3])
    elif a[0] == 'take':
        take(a[1], a[2], a[3], north)
