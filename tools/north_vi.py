#!/usr/bin/env python3
"""북부판 회화(2026-11-10 사용자 지시 — Claude 초안 → Gemini 가 AI 지문 없이 다시 씀 → Gemini 답이 정본).
  python3 tools/north_vi.py prompt <편id>            Gemini 재작성 프롬프트 출력(tools/prompts/gemini_north_rewrite_vi.md)
  python3 tools/north_vi.py take <편id> <gemini.md>   Gemini 답 → data/review/final/<편id>_north.txt (twist·read 는 초안에서)
초안 = data/review/north/<편id>.txt (finalize_vi.py 명세 형식). 남부 확정본 = data/review/final/<편id>.txt.
그다음 python3 tools/finalize_vi.py --north data/review/final/<편id>_north.txt → make_female_vi → add_lemmas_vi → add_emoji_vi."""
import glob, json, re, sys
from pathlib import Path
R = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(R / 'tools'))
from vi_dialogue import roles, tmpl  # noqa: E402

EMO = json.load(open(R / 'data/tts/voices.json', encoding='utf-8'))['emotions']
LINE = re.compile(r'^\s*\**\s*([1-8])\s+([AB])\s+([a-z>]+)\s*\|\s*(.+?)\s*\|\s*(.+?)\s*\**\s*$')


def body(p):
    return '\n'.join(l for l in open(p, encoding='utf-8').read().split('\n') if l.strip() and not l.startswith(('twist', 'read', 'expr', 'note', '#')))


def prompt(eid):
    e = json.load(open(glob.glob(str(R / f'assets/data/dialogues/north/R1/*/{eid}.json'))[0], encoding='utf-8'))
    tw = next(l.split()[1] for l in open(R / f'data/review/north/{eid}.txt', encoding='utf-8') if l.startswith('twist '))
    return (tmpl('gemini_north_rewrite_vi.md').replace('{code}', eid).replace('{twist}', tw).replace('{emotions}', ', '.join(EMO))
            .replace('{roles}', roles(e)).replace('{scene}', e['scene'])
            .replace('{south}', body(R / f'data/review/final/{eid}.txt')).replace('{draft}', body(R / f'data/review/north/{eid}.txt')))


def take(eid, md):
    S = {'m': {}, 'f': {}}; cur = None
    for l in open(md, encoding='utf-8').read().split('\n'):
        s = l.strip().strip('`*').strip()
        if s in ('[m]', '[f]'):
            cur = s[1]; continue
        m = LINE.match(l.replace('**', ''))
        if cur and m:
            S[cur].setdefault(int(m[1]), f'{m[1]} {m[2]} {m[3]} | {m[4]} | {m[5]}')
    if len(S['m']) != 8 or len(S['f']) != 8:
        raise SystemExit(f'{eid}: 줄 수 m{len(S["m"])} f{len(S["f"])} — Gemini 답 확인')
    head = [l.rstrip('\n') for l in open(R / f'data/review/north/{eid}.txt', encoding='utf-8') if l.startswith(('twist', 'read', 'expr', 'note'))]
    out = head + ['[m]'] + [S['m'][n] for n in range(1, 9)] + ['[f]'] + [S['f'][n] for n in range(1, 9)]
    (R / f'data/review/final/{eid}_north.txt').write_text('\n'.join(out) + '\n', encoding='utf-8')
    print(eid, 'ok')


if __name__ == '__main__':
    if sys.argv[1] == 'prompt':
        print(prompt(sys.argv[2]))
    elif sys.argv[1] == 'take':
        take(sys.argv[2], sys.argv[3])
