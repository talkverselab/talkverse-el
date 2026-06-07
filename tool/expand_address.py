# -*- coding: utf-8 -*-
"""호칭별 변형(variants) 생성: 정규화된 Tôi/bạn 베이스를 관계 프리셋으로 치환.

전제: normalize_address.py 로 자기자신=Tôi·상대방=bạn(복수 các bạn) 통일 완료.
각 문장의 addr{self?,other?} 슬롯만 프리셋 단어로 바꿔 코어 5종 변형을 만든다.
호칭 없는 문장(addr 없음)은 변형 없이 그대로.

- vi(기존)=peer 그대로 유지 → 현재 앱 호환.
- variants=[{rel,self,other,vi}] 5개(슬롯 없는 쪽은 생략, vi가 같아도 rel별로 보존).
- 음성 합성은 하지 않음(데이터만). 변형 vi 의 슬러그는 앱이 런타임에 도출.

사용: python tool/expand_address.py   (--dry 미리보기)
"""
import argparse
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / 'assets/data/sentences/vi_r1_sentences.json'

# (rel, self, other, 한국어 라벨)
PRESETS = [
    ('peer',   'tôi', 'bạn', '또래·중립'),
    ('to_anh', 'em',  'anh', '손위 남성에게'),
    ('to_chi', 'em',  'chị', '손위 여성에게'),
    ('as_anh', 'anh', 'em',  '내가 손위 남성'),
    ('as_chi', 'chị', 'em',  '내가 손위 여성'),
]


def cap(w):
    return w[:1].upper() + w[1:]


def apply(base, has_self, has_other, pself, pother):
    s = base
    if has_self:
        s = re.sub(r'\bTôi\b', cap(pself), s)
        s = re.sub(r'\btôi\b', pself, s)
    if has_other:
        s = re.sub(r'\bCác bạn\b', cap('các ' + pother), s)
        s = re.sub(r'\bcác bạn\b', 'các ' + pother, s)
        s = re.sub(r'\bBạn\b', cap(pother), s)
        s = re.sub(r'\bbạn\b', pother, s)
    return s


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--dry', action='store_true')
    a = ap.parse_args()

    data = json.loads(SRC.read_text(encoding='utf-8'))
    sents = data['sentences']
    n_var = n_sent = 0
    sample = []
    for s in sents:
        addr = s.get('addr')
        if not addr:
            s.pop('variants', None)
            continue
        has_self = 'self' in addr
        has_other = 'other' in addr
        base = s['vi']
        variants = []
        for rel, pself, pother, _label in PRESETS:
            vi = apply(base, has_self, has_other, pself, pother)
            v = {'rel': rel, 'vi': vi}
            if has_self:
                v['self'] = cap(pself) if vi[:len(pself)].istitle() else pself
            if has_other:
                v['other'] = pother
            variants.append(v)
        s['base'] = base
        s['variants'] = variants
        n_sent += 1
        n_var += len(variants)
        if len(sample) < 6:
            sample.append((base, [x['vi'] for x in variants]))

    data['_addr_presets'] = [
        {'rel': r, 'self': sf, 'other': ot, 'label': lb}
        for r, sf, ot, lb in PRESETS
    ]

    print(f'호칭 문장 {n_sent} × 변형 {len(PRESETS)} = {n_var}개 variant')
    for base, vs in sample:
        print(f'  base: {base}')
        for v in vs:
            print(f'      {v}')
    if a.dry:
        return
    SRC.write_text(json.dumps(data, ensure_ascii=False, indent=2) + '\n',
                   encoding='utf-8')
    print(f'저장: {SRC.name}')


if __name__ == '__main__':
    main()
