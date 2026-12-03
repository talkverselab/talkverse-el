#!/usr/bin/env python3
"""뜻풀이 번역 묶음.
  python3 tools/i18n/chunk_content_el.py make            # content_src → data/i18n/chunks/NN.tsv (번호<TAB>한국어<TAB>그리스어)
  python3 tools/i18n/chunk_content_el.py merge <코드>     # data/i18n/work/<코드>/NN.tsv (번호<TAB>번역) → data/i18n/content_tr/<코드>/all.json + 검사
번호는 전 묶음에 걸쳐 하나뿐이다. 원문 목록(chunks)은 저장소에 남긴다."""
import json, pathlib, re, sys
R = pathlib.Path(__file__).resolve().parents[2]; I = R / 'data/i18n'; CH = I / 'chunks'
AREAS = ['dialogues', 'curriculum_el', 'grammar', 'alphabet', 'words', 'cliff']
HAN = re.compile('[가-힣ㄱ-ㅎㅏ-ㅣ]'); PH = re.compile(r'\{[^{}]*\}'); SIZE = 300
def rows():
    out = []
    for a in AREAS: out += json.loads((I / f'content_src/{a}.json').read_text(encoding='utf-8'))
    return out
def esc(s): return s.replace('\\', '\\\\').replace('\n', '\\n').replace('\t', ' ')
def unesc(s): return re.sub(r'\\(n|\\)', lambda m: '\n' if m.group(1) == 'n' else '\\', s)
def ph(s): return sorted('|' + x.rsplit('|', 1)[1] if '|' in x else x for x in PH.findall(s))
def chunk_rows():
    """이미 만든 묶음의 (번호 → 한국어)."""
    d = {}
    for p in sorted(CH.glob('*.tsv')):
        for l in p.read_text(encoding='utf-8').split('\n'):
            if l: n, ko = l.split('\t')[:2]; d[int(n)] = unesc(ko)
    return d
if sys.argv[1] == 'make':      # 새 원문만 뒤 묶음으로 덧붙인다(번호가 밀리지 않게)
    CH.mkdir(parents=True, exist_ok=True); have = chunk_rows(); seen = set(have.values())
    r = [x for x in rows() if x['ko'] not in seen]; n0 = max(have, default=0); f0 = len(list(CH.glob('*.tsv')))
    for k in range(0, len(r), SIZE):
        (CH / f'{f0 + k // SIZE + 1:02d}.tsv').write_text(''.join(f"{n0 + k + i + 1}\t{esc(x['ko'])}\t{esc(x.get('vi', ''))}\n" for i, x in enumerate(r[k:k + SIZE])), encoding='utf-8')
    print('새 원문', len(r), '· 묶음', len(list(CH.glob('*.tsv'))))
else:
    code = sys.argv[2]; src = chunk_rows(); r = [{'ko': src[i]} for i in range(1, len(src) + 1)]; got = {}
    for p in sorted((I / 'work' / code).glob('*.tsv')):
        for l in p.read_text(encoding='utf-8').split('\n'):
            if '\t' in l:
                n, v = l.split('\t', 1)
                if n.strip().isdigit(): got[int(n)] = unesc(v.strip())
    miss = [i for i in range(1, len(r) + 1) if i not in got]
    han = [i for i, v in got.items() if v and HAN.search(PH.sub('', v))]
    bad = [i for i, v in got.items() if v and 0 < i <= len(r) and ph(r[i - 1]['ko']) != ph(v)]
    empty = sum(1 for v in got.values() if not v)
    out = I / 'content_tr' / code; out.mkdir(parents=True, exist_ok=True)
    (out / 'all.json').write_text(json.dumps({r[i - 1]['ko']: got[i] for i in sorted(got) if 0 < i <= len(r)}, ensure_ascii=False, indent=0) + '\n', encoding='utf-8')
    print(f'{code}: {len(got)}/{len(r)} · 빠짐 {len(miss)} {miss[:15]} · 한글 {len(han)} {han[:15]} · 자리표 {len(bad)} {bad[:15]} · 빈 값 {empty}')
