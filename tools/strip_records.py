#!/usr/bin/env python3
"""앱 묶음·서버 공개 원고에서 작업 기록 칸(review·grok·grok_rewrite·draft·prev·src·_note)을 빼고, 기록은 로컬 data/review/records.json 에 모은다(2026-11-23 심사 점검 F — 출처·AI 이름 공개 금지).
  python3 tools/strip_records.py [--check]   --check = 빼야 할 칸이 남았으면 실패(올리기 도구가 부른다)"""
import glob, json, sys
from pathlib import Path
ROOT = Path(__file__).resolve().parents[1]; DATA = ROOT / 'assets/data'
KEYS = {'review', 'grok', 'grok_rewrite', 'draft', 'prev', 'src', '_note'}
REC = ROOT / 'data/review/records.json'


def strip(o, path, found):
    if isinstance(o, dict):
        for k in [k for k in o if k in KEYS]:
            found[path + '/' + (str(o.get('id', '')) or '') + '#' + k] = o.pop(k)
        for k, v in o.items(): strip(v, path, found)
    elif isinstance(o, list):
        for v in o: strip(v, path, found)


def main():
    check = '--check' in sys.argv
    rec = json.loads(REC.read_text(encoding='utf-8')) if REC.exists() else {}
    bad = []
    for p in sorted(glob.glob(str(DATA / '**/*.json'), recursive=True)):
        if p.endswith('script_rev.json'): continue
        raw = Path(p).read_text(encoding='utf-8-sig'); d = json.loads(raw); found = {}
        strip(d, str(Path(p).relative_to(DATA)), found)
        if not found: continue
        bad.append(p)
        if check: continue
        rec.update(found)
        crlf = '\r\n' in raw; compact = '\n ' not in raw[:200] and '\n' not in raw.strip()[:200]
        s = json.dumps(d, ensure_ascii=False, separators=(',', ':')) if compact else json.dumps(d, ensure_ascii=False, indent=1 if raw.startswith('{\n "') else 2)
        if crlf: s = s.replace('\n', '\r\n')
        Path(p).write_text(s + ('\r\n' if crlf else '\n'), encoding='utf-8')
    if check:
        if bad: sys.exit('작업 기록 칸이 남은 원고: ' + ' '.join(Path(b).name for b in bad[:10]) + ' — python3 tools/strip_records.py')
        return
    REC.write_text(json.dumps(rec, ensure_ascii=False, indent=1) + '\n', encoding='utf-8')
    print('뺀 파일', len(bad), '기록', len(rec), '→', REC)


if __name__ == '__main__':
    main()
