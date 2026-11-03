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

def lines(e, ko=True):
    return '\n'.join(f"{t['num']} {t['speaker']}: {t['tl']}" + (f" / {t['ko']}" if ko else '') for t in e['turns'])

def roles(e): return ', '.join(f"{k} = {v}" for k, v in e['speakers'].items()).replace('{name}', '학습자(한국인 남성 20대, 이름 변수 {name})')

def prompt(e, name):
    return (tmpl(name).replace('{code}', e['id']).replace('{roles}', roles(e)).replace('{scene}', e['scene'])
            .replace('{register}', e['register']).replace('{twist}', str(e['twist']))
            .replace('{twist_type}', e.get('twist_type','chaos')).replace('{targets}', '·'.join(e['expressions'])).replace('{lines}', lines(e)).replace('{{name}}', '{name}'))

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

if __name__ == '__main__':
    cmd, files = sys.argv[1], sys.argv[2:]
    for f in files:
        e = load(f)
        if cmd == 'prompt': print(prompt(e, 'rewrite_grok_vi.md'))
        elif cmd == 'gemini': print(prompt(e, 'review_gemini_vi_north.md' if e.get('variant') == 'north' else 'review_gemini_vi.md'))
        elif cmd == 'check':
            errs = check(e)
            if e.get('twist_type') not in ('chaos', 'slip', 'reveal', 'emotion', 'ignore'): errs.append('twist_type 없음')
            print(f"{e['id']}: {'OK' if not errs else '; '.join(errs)}")
    if cmd == 'check' and files:
        from collections import Counter
        c = Counter(load(f).get('twist_type') for f in files)
        print('반전 비율', dict(c), f"chaos {100 * c['chaos'] // len(files)}% (목표 30%+)")
