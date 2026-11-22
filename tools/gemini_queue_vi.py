#!/usr/bin/env python3
"""11-19 Grok 새로 쓴 북부 30편 + 옛 묶음 70편의 Gemini 검수 프롬프트를 만들고 목록(gemini_batch 형식)을 쓴다(2026-11-22).
  python3 tools/gemini_queue_vi.py [목록=~/tts_work/vi/gemini_queue.tsv]   답이 이미 있는 편은 목록에서 뺀다.
프롬프트·답 = data/review/dialogues/<편>_north2_{prompt,gemini}.md · bundle_<묶음>_<번호>_{prompt,gemini}.md."""
import glob, json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import vi_dialogue as V
R = str(V.ROOT); D = f'{R}/data/review/dialogues'
out = sys.argv[1] if len(sys.argv) > 1 else os.path.expanduser('~/tts_work/vi/gemini_queue.tsv')
jobs = []
for f in sorted(glob.glob(f'{R}/assets/data/dialogues/north/R1/**/*.json', recursive=True)):
    e = V.load(f); p = f"{D}/{e['id']}_north2_prompt.md"; a = f"{D}/{e['id']}_north2_gemini.md"
    open(p, 'w', encoding='utf-8').write(V.prompt(e, 'review_gemini_vi_north2.md')); jobs.append((p, a))
T = V.tmpl('review_gemini_vi_bundle.md')
KIND = {'r1': 'R1 기초 회화', 'flirt': '연애 회화', 'r2': 'R2 데이팅앱 채팅'}
for key in ['r1', 'flirt', 'r2']:
    for x in json.load(open(f'{R}/assets/data/dialogues/vi_{key}_dialogues.json', encoding='utf-8-sig'))['dialogues']:
        code = f"bundle_{key}_{x['id']}"
        ls = '\n'.join(f"{i + 1} {l['sp']}: {l['vi']} / {l['ko']}" for i, l in enumerate(x['lines']))
        p, a = f'{D}/{code}_prompt.md', f'{D}/{code}_gemini.md'
        open(p, 'w', encoding='utf-8').write(T.replace('{code}', code).replace('{kind}', KIND[key]).replace('{topic}', x.get('topic', '')).replace('{title}', x.get('title', '')).replace('{lines}', ls))
        jobs.append((p, a))
left = [j for j in jobs if not os.path.exists(j[1])]
open(out, 'w', encoding='utf-8').write(''.join(f'{p}\t{a}\n' for p, a in left))
print('전체', len(jobs), '남은', len(left), '→', out)
