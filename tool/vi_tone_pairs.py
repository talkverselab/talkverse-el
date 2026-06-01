# -*- coding: utf-8 -*-
"""2음절(2-syllable) 베트남어 발화를 코퍼스에서 추출 → 성조쌍 통계.

성조(성조부호 → 6성, 북부):
  1 ngang(무표) · 2 huyền(̀) · 3 sắc(́) · 4 hỏi(̉) · 5 ngã(̃) · 6 nặng(̣)
남부는 hỏi·ngã 병합 → 5성: 1 ngang · 2 huyền · 3 sắc · 4 hỏi~ngã · 5 nặng
(â ê ô ă ơ ư 의 모자/뿔/낫표는 성조 아님 → 무시)

소스: corpus/extsrc_vi/_pairs_clean.jsonl (src) + corpus/analysis_vi/corpus/*.txt
출력: corpus/analysis_vi/vi_tone_pairs_2syllable.md (통계+예시)
      corpus/analysis_vi/vi_tone_pairs_2syllable.json (앱용 리스트)
"""
import json
import re
import unicodedata
from collections import Counter, defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
extsrc = ROOT / 'corpus/extsrc_vi/_pairs_clean.jsonl'
ASR_DIR = ROOT / 'corpus/analysis_vi/corpus'

TONE_MARK = {'̀': 2, '́': 3, '̉': 4, '̃': 5, '̣': 6}
NORTH_NAME = {1: 'ngang', 2: 'huyền', 3: 'sắc', 4: 'hỏi', 5: 'ngã', 6: 'nặng'}
NORTH_KO = {1: '평성', 2: '낮내림', 3: '올림', 4: '물음', 5: '꺾임', 6: '떨굼'}
# 남부 5성 인덱스(1..5): hỏi(4)·ngã(5) → 4(hỏi~ngã), nặng → 5
SOUTH_OF = {1: 1, 2: 2, 3: 3, 4: 4, 5: 4, 6: 5}
SOUTH_NAME = {1: 'ngang', 2: 'huyền', 3: 'sắc', 4: 'hỏi~ngã', 5: 'nặng'}


def tone(syll: str) -> int:
    for ch in unicodedata.normalize('NFD', syll):
        if ch in TONE_MARK:
            return TONE_MARK[ch]
    return 1


def is_viet_syllable(tok: str) -> bool:
    """성조·모음표 제거 후 a-z(+đ)만 남으면 베트남어 음절."""
    base = ''.join(c for c in unicodedata.normalize('NFD', tok.lower())
                   if unicodedata.category(c) != 'Mn')
    base = base.replace('đ', 'd').replace('đ', 'd')
    return len(base) >= 1 and re.fullmatch(r'[a-z]+', base) is not None


SPLIT = re.compile(r'[^\wÀ-ỹ]+', re.UNICODE)


def two_syllable(line: str):
    """라인이 정확히 2개 베트남어 음절이면 (s1,s2) 반환, 아니면 None."""
    toks = [t for t in SPLIT.split(line.strip()) if t]
    if len(toks) != 2:
        return None
    if all(is_viet_syllable(t) for t in toks):
        return (toks[0], toks[1])
    return None


def collect():
    freq = Counter()
    display = {}
    # extsrc src
    if extsrc.exists():
        for ln in extsrc.read_text(encoding='utf-8').splitlines():
            ln = ln.strip()
            if not ln:
                continue
            try:
                src = json.loads(ln).get('src', '')
            except Exception:
                continue
            for part in re.split(r'[.!?…\n]', src):
                pair = two_syllable(part)
                if pair:
                    key = (pair[0].lower(), pair[1].lower())
                    freq[key] += 1
                    display.setdefault(key, f'{pair[0]} {pair[1]}')
    # ASR txt
    for f in sorted(ASR_DIR.glob('*.txt')) if ASR_DIR.exists() else []:
        try:
            txt = f.read_text(encoding='utf-8')
        except Exception:
            continue
        for part in re.split(r'[.!?…\n]', txt):
            pair = two_syllable(part)
            if pair:
                key = (pair[0].lower(), pair[1].lower())
                freq[key] += 1
                display.setdefault(key, f'{pair[0]} {pair[1]}')
    return freq, display


def main():
    freq, display = collect()
    phrases = []
    for key, f in freq.items():
        t1, t2 = tone(key[0]), tone(key[1])
        phrases.append({
            'vi': display[key], 'freq': f,
            'n1': t1, 'n2': t2,                       # 북부 성조(1..6)
            's1': SOUTH_OF[t1], 's2': SOUTH_OF[t2],   # 남부 성조(1..5)
        })
    phrases.sort(key=lambda p: -p['freq'])

    north = defaultdict(list)   # (n1,n2) -> [phrase,...]
    south = defaultdict(list)
    for p in phrases:
        north[(p['n1'], p['n2'])].append(p)
        south[(p['s1'], p['s2'])].append(p)

    total = len(phrases)
    n_cells = sum(1 for a in range(1, 7) for b in range(1, 7) if north[(a, b)])
    s_cells = sum(1 for a in range(1, 6) for b in range(1, 6) if south[(a, b)])

    def matrix(cells, n, names):
        # 헤더
        head = '| ↓1째\\2째→ | ' + ' | '.join(f'{b} {names[b]}' for b in range(1, n + 1)) + ' |'
        sep = '|' + '---|' * (n + 1)
        rows = [head, sep]
        for a in range(1, n + 1):
            cs = []
            for b in range(1, n + 1):
                lst = cells[(a, b)]
                cs.append(str(len(lst)) if lst else '·')
            rows.append(f'| **{a} {names[a]}** | ' + ' | '.join(cs) + ' |')
        return '\n'.join(rows)

    def examples(cells, n, names):
        out = []
        for a in range(1, n + 1):
            for b in range(1, n + 1):
                lst = cells[(a, b)]
                ex = lst[0]['vi'] if lst else '—(없음)'
                out.append(f'- **{a}-{b}** ({names[a]}+{names[b]}): {len(lst)}개  예: {ex}')
        return '\n'.join(out)

    md = []
    md.append('# 2음절 베트남어 성조쌍 통계')
    md.append('')
    md.append(f'> 소스: extsrc 자막 + ASR 73편에서 **정확히 2음절** 발화 추출.')
    total_occ = sum(p['freq'] for p in phrases)
    md.append(f'> 서로 다른 2음절 구 **{total}개**(중복 병합), 총 출현 {total_occ}회.')
    md.append('')
    md.append(f'## 커버리지')
    md.append(f'- **북부 6×6 = 36칸 중 {n_cells}칸** 채움 (빈 {36 - n_cells}칸)')
    md.append(f'- **남부 5×5 = 25칸 중 {s_cells}칸** 채움 (빈 {25 - s_cells}칸)')
    md.append('')
    md.append('## 북부 6성 행렬 (칸=구 개수)')
    md.append(matrix(north, 6, NORTH_KO))
    md.append('')
    md.append('## 남부 5성 행렬 (hỏi·ngã 병합)')
    md.append(matrix(south, 5, SOUTH_NAME))
    md.append('')
    md.append('## 북부 36칸 예시')
    md.append(examples(north, 6, NORTH_KO))
    md.append('')
    md.append('## 빈도 상위 40')
    for p in phrases[:40]:
        md.append('- {vi} ({freq}회) — 북{n1}-{n2} / 남{s1}-{s2}'.format(**p))

    out_md = ROOT / 'corpus/analysis_vi/vi_tone_pairs_2syllable.md'
    out_md.write_text('\n'.join(md) + '\n', encoding='utf-8')
    out_json = ROOT / 'corpus/analysis_vi/vi_tone_pairs_2syllable.json'
    out_json.write_text(json.dumps({
        'note': '2음절 성조쌍. n=북부6성, s=남부5성',
        'north_tones': NORTH_NAME, 'south_tones': SOUTH_NAME,
        'total': total, 'north_cells_filled': n_cells, 'south_cells_filled': s_cells,
        'phrases': phrases,
    }, ensure_ascii=False, indent=2), encoding='utf-8')

    # 콘솔 요약
    print(f'2음절 구 {total}개 / 북부 {n_cells}/36칸 / 남부 {s_cells}/25칸')
    print('— 북부 6×6 —')
    print(matrix(north, 6, NORTH_KO))
    print('— 남부 5×5 —')
    print(matrix(south, 5, SOUTH_NAME))
    print(f'\n저장: {out_md.name}, {out_json.name}')


if __name__ == '__main__':
    main()
