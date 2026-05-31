# -*- coding: utf-8 -*-
"""vbee.ai 합성용 파일명 매니페스트 생성.

파일명은 **베트남어 원어**에서 결정론적으로 만든다(인덱스 무관).
lib/core/speech_service.dart 의 slug() 와 규칙이 동일해야 한다.
  - 구두점/파일명 불가 문자 제거: \\ / ? ! . , ; : " * < > | … " " ' ` ( ) [ ] { }
  - 연속 공백 → _
  - 베트남어 글자·성조 유지, 대소문자 유지
출력: assets/audio/_filenames.md (vi → 파일명 표)
"""
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PUNCT = re.compile(r'[\\/?!.,;:"*<>|…“”\'`()\[\]{}]')
WS = re.compile(r'\s+')


def slug(vi: str) -> str:
    s = vi.strip()
    s = PUNCT.sub('', s)
    s = WS.sub('_', s)
    return s


def collect():
    items = []  # (source, vi, ko)
    # R1 문장
    p = ROOT / 'assets/data/sentences/vi_r1_sentences.json'
    if p.exists():
        for s in json.loads(p.read_text(encoding='utf-8'))['sentences']:
            items.append(('R1', s['vi'], s.get('ko', '')))
    # 알파벳 (글자이름 + 예시단어)
    p = ROOT / 'assets/data/alphabet'
    for f in p.glob('*.json') if p.exists() else []:
        try:
            d = json.loads(f.read_text(encoding='utf-8'))
        except Exception:
            continue
        for l in d.get('letters', []):
            phrase = f"{l.get('name','')}. {l.get('example','')}".strip('. ')
            if phrase:
                items.append(('알파벳', phrase, l.get('exampleKo', '')))
    return items


def main():
    items = collect()
    seen = {}
    rows = []
    dup = 0
    for src, vi, ko in items:
        fn = slug(vi) + '.mp3'
        if fn in seen:
            dup += 1
            continue
        seen[fn] = vi
        rows.append((src, vi, ko, fn))
    out = ROOT / 'assets/audio/_filenames.md'
    lines = [
        '# vbee.ai 합성 파일명 매니페스트',
        '',
        '> 파일명 = 베트남어 원어 슬러그(순서 무관). 이 이름 그대로 `assets/audio/`에 mp3를 넣으면',
        '> 앱이 자동으로 재생한다. 없으면 기기 내장 TTS(vi-VN)로 폴백.',
        f'> 총 {len(rows)}개 (중복 {dup}개 제거).',
        '',
        '| 출처 | 베트남어 | 뜻 | 파일명 |',
        '|---|---|---|---|',
    ]
    for src, vi, ko, fn in rows:
        v = vi.replace('|', '\\|')
        k = ko.replace('|', '\\|')
        lines.append(f'| {src} | {v} | {k} | `{fn}` |')
    out.write_text('\n'.join(lines) + '\n', encoding='utf-8')
    print(f'wrote {out}  ({len(rows)} files, {dup} dup skipped)')


if __name__ == '__main__':
    main()
