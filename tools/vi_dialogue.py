#!/usr/bin/env python3
"""베트남어 회화 편 도구(2026-11-03).
  prompt <편.json>            Grok 재작성 프롬프트 출력(tools/prompts/rewrite_grok_vi.md 틀)
  gemini <편.json>            Gemini 남부 방언 검수 프롬프트 출력(tools/prompts/review_gemini_vi.md 틀)
  check  <편.json ...>        턴 수·음절(3~12)·독음 토큰 수·반전·한 단어 턴 검사
"""
import json, re, sys, pathlib
ROOT = pathlib.Path(__file__).resolve().parent.parent

def load(p): return json.load(open(p, encoding='utf-8'))
def tmpl(name):
    t = (ROOT / 'tools/prompts' / name).read_text(encoding='utf-8')
    return t.split('```', 2)[1].strip('\n')

def lines(e, ko=True, f=False):
    g = lambda t, k: (t.get(k + '_f') or t[k]) if f else t[k]
    return '\n'.join(f"{t['num']} {t['speaker']}: {g(t, 'tl')}" + (f" / {g(t, 'ko')}" if ko else '') for t in e['turns'])

def roles(e, f=False):
    sp = (e.get('speakers_f') or e['speakers']) if f else e['speakers']
    return ', '.join(f"{k} = {v}" for k, v in sp.items()).replace('{name}', f"학습자(한국인 {'여성' if f else '남성'} 20대, 이름 변수 {{name}})")

def prompt(e, name):
    return (tmpl(name).replace('{code}', e['id']).replace('{roles_f}', roles(e, True)).replace('{roles}', roles(e)).replace('{scene}', e['scene'])
            .replace('{register}', e['register']).replace('{twist}', str(e['twist']))
            .replace('{twist_type}', e.get('twist_type','chaos')).replace('{targets}', '·'.join(e['expressions'])).replace('{lines_f}', lines(e, f=True)).replace('{lines}', lines(e)).replace('{{name}}', '{name}'))

def short(e, g):
    """짧은 요청(사용자 지시 2026-11-09 "프롬프터 최소화") — 규칙은 방 지시 사항에 있고 여기엔 편 정보만."""
    f = g == 'f'
    return (f"[{e['id']}] {'여자' if f else '남자'} 학습자판 재작성(방 지시 사항 규칙대로). 인물: {roles(e, f)}. 장면: {(e.get('scene_f') or e['scene']) if f else e['scene']}. "
            f"말투 {e['register']}. 반전 {e['twist']}턴({e.get('twist_type', 'chaos')}). 표현: {'·'.join(e['expressions']) or '-'}.\n초안:\n{lines(e, f=f)}")

def half(s, g):
    """두 벌 프롬프트를 한 판만 받는 프롬프트로(g = m|f)."""
    s = s.replace('`[남자판]` 한 줄 뒤 8줄, `[여자판]` 한 줄 뒤 8줄.', ('이번에는 **남자 학습자판만** 8줄.' if g == 'm' else '이번에는 **여자 학습자판만** 8줄.'))
    s = s.replace('⑨ **남자 학습자판과 여자 학습자판을 따로 써 주세요.**', '⑨ 남자 학습자판·여자 학습자판을 따로 받습니다(이번 답은 한 판만).')
    i, j = s.find('초안(남자판):'), s.find('초안(여자판):')
    return (s[:j].rstrip() if g == 'm' else s[:i] + s[j:]).rstrip()

def check(e):
    errs = []
    if not 6 <= len(e['turns']) <= 8: errs.append(f"턴 수 {len(e['turns'])}")
    if not any(t.get('twist') for t in e['turns']): errs.append('반전 없음')
    for t in e['turns']:
        n = len(t['tl'].split()); r = len(t['rd'].split())
        if not 3 <= n <= 12: errs.append(f"{t['num']}턴 음절 {n}")
        if n != r: errs.append(f"{t['num']}턴 독음 토큰 {r}≠{n}")
        if not t.get('ko'): errs.append(f"{t['num']}턴 한국어 없음")
    return errs

# 절벽 구간 일치률(사용자 요청 2026-11-03) — 남·북 짝은 같은 단어로 센다
PAIRS = {'hông': 'không', 'ừa': 'ừ', 'giùm': 'giúp', 'mắc': 'đắt', 'tui': 'tôi', 'coi': 'xem', 'vô': 'vào',
         'thiệt': 'thật', 'ốm': 'gầy', 'mập': 'béo', 'chén': 'bát', 'ký': 'cân', 'ngàn': 'nghìn', 'lầu': 'tầng',
         'nhé': 'nha', 'thế': 'vậy', 'đấy': 'đó', 'cháu': 'con'}
def tiers():
    out = {}
    for line in open(ROOT / 'corpus/analysis_vi/vi_app_tiers.csv', encoding='utf-8-sig'):
        p = line.strip().split(',')
        if p[0] != 'rank': out.setdefault(p[1].lower(), p[4])
    return out
def toks(s):
    s = re.sub(r'\{name\}', '', s.lower())
    return [t for t in re.split(r"[\s,.!?…:;\"'()“”‘’\-]+", s) if t]
def coverage(e, T):
    ws = [PAIRS.get(w, w) for t in e['turns'] for w in toks(t['tl'])]
    if not ws: return 0
    return 100 * sum(1 for w in ws if T.get(w) in ('R1', 'R2', 'R3', 'R4')) / len(ws)

if __name__ == '__main__':
    cmd, files = sys.argv[1], sys.argv[2:]
    T = tiers()
    for f in files:
        e = load(f)
        if cmd == 'prompt': raise SystemExit('옛 재작성 프롬프트는 없앴다(2026-12-03) — 새 회화 요청은 tools/dialogue_prompt_vi.py')
        elif cmd in ('prompt_m', 'prompt_f'):  # 2026-11-09: 판마다 따로 짧게 — 규칙은 Grok 방 「지시 사항」(tools/prompts/grok_project_instructions_vi.md)에 한 번
            print(short(e, cmd[-1]))
        elif cmd == 'gemini': print(prompt(e, 'review_gemini_vi_north.md' if e.get('variant') == 'north' else 'review_gemini_vi.md'))
        elif cmd == 'check':
            errs = check(e)
            if e.get('twist_type') not in ('chaos', 'slip', 'reveal', 'emotion', 'ignore'): errs.append('twist_type 없음')
            cov = coverage(e, T)
            warn = '' if cov >= 80 else f' (절벽 R1~R4 {cov:.0f}% < 80% 목표, 경고)'
            print(f"{e['id']}: {'OK' if not errs else '; '.join(errs)} · R1~R4 {cov:.0f}%{warn}")
    if cmd == 'check' and files:
        from collections import Counter
        c = Counter(load(f).get('twist_type') for f in files)
        print('반전 비율', dict(c), f"chaos {100 * c['chaos'] // len(files)}% (목표 30%+)")
        used = {PAIRS.get(w, w) for f in files for t in load(f)['turns'] for w in toks(t['tl'])}
        skip = {'mày', 'tao', 'ta'}  # R1 여행 장면에 안 맞는 하대·반말
        miss = [w for w, l in T.items() if l == 'R1' and w not in used and w not in skip]
        print(f'아직 안 쓴 R1 단어 {len(miss)}개:', ' '.join(miss))
