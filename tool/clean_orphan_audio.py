# -*- coding: utf-8 -*-
"""현재 데이터에서 더 이상 참조되지 않는 오디오(mp3) 정리.

유효 슬러그 = R1 문장(vi) ∪ 종결사 예문 ∪ 기능어(ex/w). 이 집합에 없는
north/female·south/female·(기타 등록 폴더)의 mp3 를 orphan 으로 보고 삭제.
호칭 정규화 등으로 vi 가 바뀌어 옛 슬러그 파일이 남았을 때 사용.

사용: python tool/clean_orphan_audio.py        (--dry 로 목록만)
"""
import argparse
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PUNCT = re.compile(r'[\\/?!.,;:"*<>|…“”\'`()\[\]{}]')
WS = re.compile(r'\s+')
AUDIO_DIRS = ['north/female', 'north/male', 'south/female', 'south/male']


def slug(v):
    return WS.sub('_', PUNCT.sub('', v.strip()))


def valid_slugs():
    out = set()
    p = ROOT / 'assets/data/sentences/vi_r1_sentences.json'
    for s in json.loads(p.read_text(encoding='utf-8'))['sentences']:
        out.add(slug(s['vi']))
    p = ROOT / 'assets/data/particles/vi_particles.json'
    if p.exists():
        d = json.loads(p.read_text(encoding='utf-8'))
        for it in (d if isinstance(d, list) else d.get('particles', d.get('items', []))):
            for ex in it.get('examples', []):
                v = (ex.get('vi') or '').strip()
                if v:
                    out.add(slug(v))
    p = ROOT / 'assets/data/functionwords/vi_functionwords.json'
    if p.exists():
        d = json.loads(p.read_text(encoding='utf-8'))
        for g in (d if isinstance(d, list) else d.get('groups', d.get('items', []))):
            for w in g.get('words', []):
                for k in ('ex', 'w'):
                    v = (w.get(k) or '').strip()
                    if v:
                        out.add(slug(v))
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--dry', action='store_true')
    a = ap.parse_args()
    valid = valid_slugs()
    print(f'유효 슬러그 {len(valid)}')
    total = 0
    for sub in AUDIO_DIRS:
        d = ROOT / 'assets/audio' / sub
        if not d.exists():
            continue
        orphans = [f for f in d.glob('*.mp3') if f.stem not in valid]
        print(f'{sub}: mp3 {len(list(d.glob("*.mp3")))}  orphan {len(orphans)}')
        for f in orphans:
            total += 1
            if a.dry:
                print(f'   - {f.name}')
            else:
                f.unlink()
    print(('[dry] ' if a.dry else '') + f'orphan 총 {total}'
          + ('' if a.dry else ' 삭제'))


if __name__ == '__main__':
    main()
