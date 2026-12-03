#!/usr/bin/env python3
"""전 언어 공용 화면 문구표(~/talkverse/_shared/menu) → data/i18n/tr/<코드>.json. shared 먼저, app/de_el 이 우선.
원문(키)이 같은 것만 바꾼다. 표의 "" 는 일부러 비운 것 — 지금 값을 그대로 둔다. 자리표가 원문과 다른 값은 넣지 않고 알린다."""
import json, pathlib, re
R = pathlib.Path(__file__).resolve().parents[2]; M = pathlib.Path.home() / 'talkverse/_shared/menu'
PH = re.compile(r'\{\d+\}'); total = 0
for p in sorted((R / 'data/i18n/tr').glob('*.json')):
    d = json.loads(p.read_text(encoding='utf-8')); t = {}
    for f in ('shared', 'app/de_el'):
        q = M / f / p.name
        if q.exists(): t.update({k: v for k, v in json.loads(q.read_text(encoding='utf-8')).items() if v})
    n = bad = 0
    for k, v in t.items():
        for sec in ('s', 't'):
            if k in d.get(sec, {}) and d[sec][k] != v:
                if sec == 't' and sorted(PH.findall(k)) != sorted(PH.findall(v)): bad += 1; continue
                d[sec][k] = v; n += 1
    p.write_text(json.dumps(d, ensure_ascii=False, indent=0) + '\n', encoding='utf-8'); total += n
    print(p.stem, n, 'bad', bad, end=' | ')
print('\n바꾼 값', total)
