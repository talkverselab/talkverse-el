#!/usr/bin/env python3
"""「북부 발음과의 차이」 자료 → assets/data/sentences/vi_ns_diff.json (사용자 지시 2026-11-25).
  python3 tools/build_ns_diff_vi.py
자주 쓰는 짧은 문장(자기 호칭별 assets/data/sentences/addr/vi_l0_<키>.json, 남부 독음)에서 남부·북부 발음이 갈리는 음절만 뽑는다.
앱의 한글 독음에 드러나는 차이만 센다:
  d·gi  남부 [y](ㅇ + 이중모음) / 북부 [z](ㅈ)
  r     남부 [r](ㄹ) / 북부 [z](ㅈ)
  ngã   남부는 hỏi 와 같은 소리 / 북부는 끊겼다 올라감(독음은 같고 성조만 다름)
끝소리(-n → -ng, -t → -k), s·x, tr·ch 처럼 한글로 갈리지 않는 차이는 화면의 안내 글에만 적는다."""
import json, os, re, unicodedata
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
Y2A = {2: 0, 3: 1, 6: 4, 7: 5, 12: 8, 17: 13}   # ㅑ→ㅏ ㅒ→ㅐ ㅕ→ㅓ ㅖ→ㅔ ㅛ→ㅗ ㅠ→ㅜ
P = '.,!?…'


def north_hangul(rd, to):
    """남부 독음의 첫 글자 초성을 ㅈ 으로(d·gi 는 이중모음도 홑모음으로)."""
    c = ord(rd[0]) - 0xAC00
    if not 0 <= c < 11172:
        return rd
    ini, med, fin = c // 588, (c % 588) // 28, c % 28
    if to == 'dgi' and ini == 11:
        return chr(0xAC00 + 12 * 588 + Y2A.get(med, med) * 28 + fin) + rd[1:]
    if to == 'r' and ini == 5:
        return chr(0xAC00 + 12 * 588 + med * 28 + fin) + rd[1:]
    return rd


def kind(syl):
    s = syl.lower()
    base = ''.join(c for c in unicodedata.normalize('NFD', s) if not unicodedata.combining(c))   # 성조·모양 부호를 뗀 글자(gì → gi)
    out = []
    if re.match(r'^(gi|d)', base) and not s.startswith('đ'):
        out.append('dgi')
    elif s.startswith('r'):
        out.append('r')
    if '̃' in unicodedata.normalize('NFD', s):
        out.append('nga')
    return out


def build(path):
    src = json.load(open(path, encoding='utf-8'))
    items, count = [], {'dgi': 0, 'r': 0, 'nga': 0}
    for st in src['sets']:
        for x in st['sentences']:
            vi, rd = x['vi'].split(), x['rd'].split()
            if len(vi) != len(rd):
                continue
            north, diffs = [], []
            for w, r in zip(vi, rd):
                core, tail = w.strip(P), r[len(r.rstrip(P)):]
                k = kind(core); n = r.rstrip(P)
                for t in k:
                    if t != 'nga':
                        n = north_hangul(n, t)
                if k:
                    diffs.append({'syl': core, 'south': r.rstrip(P), 'north': n, 'why': k})
                    for t in k:
                        count[t] += 1
                north.append(n + tail)
            if diffs:
                items.append({'id': x['id'], 'set': st['id'], 'vi': x['vi'], 'ko': x['ko'], 'south': x['rd'], 'north': ' '.join(north), 'diffs': diffs})
    return {'total': sum(len(s['sentences']) for s in src['sets']), 'count': count, 'items': items}


def main():
    import glob
    out = {'_meta': '북부 발음과의 차이 — tools/build_ns_diff_vi.py 가 만든다(손으로 고치지 말 것). 자기 호칭별(addr).', 'addr': {}}
    for f in sorted(glob.glob(f'{ROOT}/assets/data/sentences/addr/vi_l0_*.json')):
        key = os.path.basename(f)[len('vi_l0_'):-len('.json')]
        if key.startswith('north_'):   # 같은 문장을 두 방언으로 읽어 견주는 자료라 남부판 문장만 쓴다(남부·북부 화면이 함께 씀)
            continue
        out['addr'][key] = build(f)
        print(key, '문장', out['addr'][key]['total'], '발음이 갈리는 문장', len(out['addr'][key]['items']), out['addr'][key]['count'])
    json.dump(out, open(f'{ROOT}/assets/data/sentences/vi_ns_diff.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=1)


if __name__ == '__main__':
    main()
