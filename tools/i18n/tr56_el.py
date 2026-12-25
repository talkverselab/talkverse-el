#!/usr/bin/env python3
"""뜻풀이 묶음을 Opus 5.6 새 프로세스로 번역(12-25 NOTICES 덧붙임 방법). 언어 하나씩 차례로.
  python3 tools/i18n/tr56_el.py <묶음 번호 NN> <코드…>   — 추가 번호는 EXTRA=3793,3873
결과 work/<코드>/NN.tsv. modelUsage 가 claude-opus-5-6 이 아니면 쓰지 않고 멈춘다."""
import json, os, pathlib, re, subprocess, sys, tempfile
R = pathlib.Path(__file__).resolve().parents[2]; I = R / 'data/i18n'
NAMES = {'de':'German','en':'English','es':'Spanish','fil':'Filipino','fr':'French','hi':'Hindi','id':'Indonesian','it':'Italian','ja':'Japanese','kk':'Kazakh (Cyrillic)','km':'Khmer','lo':'Lao','mn':'Mongolian (Cyrillic)','ms':'Malay','my':'Burmese','nl':'Dutch','pt':'Portuguese (Brazil)','th':'Thai','uz':'Uzbek (Latin)','vi':'Vietnamese','zh-Hant':'Traditional Chinese (Taiwan)'}
nn = sys.argv[1]; codes = sys.argv[2:]
rows = [l.split('\t') for l in (I / f'chunks/{nn}.tsv').read_text().split('\n') if l]
extra = set(os.environ.get('EXTRA', '').split(',')) - {''}
if extra:
    for p in sorted((I / 'chunks').glob('*.tsv')):
        rows += [l.split('\t') for l in p.read_text().split('\n') if l and l.split('\t')[0] in extra]
brief = (I / 'TRANSLATE_CONTENT_BRIEF.md').read_text()
src = '\n'.join(f"{r[0]}\t{r[1]}\t{r[2] if len(r) > 2 else ''}" for r in rows)
wd = pathlib.Path(tempfile.mkdtemp(dir=os.environ.get('TMPD')))
for c in codes:
    out = I / 'work' / c / f'{nn}.tsv'
    if out.exists(): print(c, 'skip (있음)'); continue
    tr = json.loads((I / f'tr/{c}.json').read_text()) if (I / f'tr/{c}.json').exists() else {}
    menu = {k: tr.get('s', {}).get(k) for k in ('절벽 단어', '회화', '언어감각', '복습', '토크버스 필수 회화', '★ 필수') if tr.get('s', {}).get(k)}
    prompt = f"""Translate rows for a Greek-learning app into {NAMES[c]} (code {c}). Follow this brief exactly (Korean):
{brief}
Menu terms already used in this app's {c} UI (match them): {json.dumps(menu, ensure_ascii=False)}
Input rows: number<TAB>Korean<TAB>Greek (if any). \\n inside text means a line break — keep it as the two characters \\n.
{src}

Output JSON only, no other text: {{"<number>": "<translation>", ...}} with every number above. Empty string only if rule 4 says it cannot be translated."""
    (wd / 'p.txt').write_text(prompt)
    r = subprocess.run('CLAUDE_CONFIG_DIR="${CLAUDE_CONFIG_DIR:-$HOME/.claude-world}" ~/.local/bin/claude -p --model claude-opus-5-6 --output-format json < p.txt', shell=True, cwd=wd, capture_output=True, text=True)
    try:
        j = json.loads(r.stdout); mu = list(j.get('modelUsage', {}))
        t = j['result']; d = json.loads(t[t.find('{'):t.rfind('}') + 1])
    except Exception as e:
        print(c, 'FAIL', e, r.stderr[-300:]); sys.exit(1)
    if mu != ['claude-opus-5-6']: print(c, 'MODEL', mu); sys.exit(1)
    miss = [x[0] for x in rows if x[0] not in d]
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(''.join(f"{x[0]}\t{str(d.get(x[0], '')).replace(chr(9), ' ').replace(chr(10), chr(92) + 'n')}\n" for x in rows if x[0] in d))
    print(c, len(d), 'rows', 'missing', len(miss), miss[:5], flush=True)
