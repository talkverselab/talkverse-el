import sys as _s
_s.exit("그리스어앱: 이 도구는 아직 베트남어 자리(audio/vi · D1 lang vi/vin)에 쓴다 — el 자리로 고치기 전에는 돌리지 않는다(12-03, uk 확인 요청). HANDOFF.md 참고.")
# -*- coding: utf-8 -*-
"""종결사·기능어 화면의 베트남어(예문·기능어) TTS 합성.

수집:
  - assets/data/particles/vi_particles.json   → 각 example.vi
  - assets/data/functionwords/vi_functionwords.json → 각 word.ex(있으면) + word.w
파일명 = 베트남어 원어 슬러그(speech_service.dart 와 동일).

엔진:
  edge : 북부 여성(무료) → assets/audio/north/female/
  vbee : 남부 여성(유료) → assets/audio/south/female/   (VBEE_TOKEN[, VBEE_APP_ID] 필요)

사용:
  python tool/synth_grammar_tts.py --engine edge
  $env:VBEE_TOKEN=...; $env:VBEE_APP_ID=...
  python tool/synth_grammar_tts.py --engine vbee --voice sg_female_thaotrinh_full_48k-fhg
"""
import argparse
import asyncio
import json
import os
import re
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PUNCT = re.compile(r'[\\/?!.,;:"*<>|…“”\'`()\[\]{}]')
WS = re.compile(r'\s+')


def slug(vi: str) -> str:
    return WS.sub('_', PUNCT.sub('', vi.strip()))


def collect():
    out = {}
    p = ROOT / 'assets/data/particles/vi_particles.json'
    if p.exists():
        d = json.loads(p.read_text(encoding='utf-8'))
        for it in (d if isinstance(d, list) else d.get('particles', d.get('items', []))):
            for ex in it.get('examples', []):
                vi = (ex.get('vi') or '').strip()
                if vi:
                    out.setdefault(slug(vi), vi)
    p = ROOT / 'assets/data/functionwords/vi_functionwords.json'
    if p.exists():
        d = json.loads(p.read_text(encoding='utf-8'))
        groups = d if isinstance(d, list) else d.get('groups', d.get('items', []))
        for g in groups:
            for w in g.get('words', []):
                for key in ('ex', 'w'):
                    vi = (w.get(key) or '').strip()
                    if vi:
                        out.setdefault(slug(vi), vi)
    return list(out.items())


# ---- edge (북부, 무료) ----
async def edge_run(items, out_dir: Path, voice, rate, force):
    import edge_tts
    out_dir.mkdir(parents=True, exist_ok=True)
    sem = asyncio.Semaphore(6)

    async def one(sl, vi):
        out = out_dir / f'{sl}.mp3'
        if out.exists() and not force:
            return
        async with sem:
            await edge_tts.Communicate(vi, voice, rate=rate).save(str(out))

    todo = [one(sl, vi) for sl, vi in items]
    print(f'edge todo≈{len(todo)}')
    done = 0
    for fut in asyncio.as_completed(todo):
        await fut
        done += 1
        if done % 20 == 0 or done == len(todo):
            print(f'  {done}/{len(todo)}')


# ---- vbee (남부, 유료) ----
def vbee_run(items, out_dir: Path, voice, speed, force):
    import requests
    out_dir.mkdir(parents=True, exist_ok=True)
    token = os.environ.get('VBEE_TOKEN')
    app_id = os.environ.get('VBEE_APP_ID', '')
    if not token:
        sys.exit('VBEE_TOKEN 없음')
    h = {'Authorization': f'Bearer {token}', 'Content-Type': 'application/json'}
    todo = [(sl, vi) for sl, vi in items
            if force or not (out_dir / f'{sl}.mp3').exists()]
    print(f'vbee todo={len(todo)}')
    fail = 0
    for i, (sl, vi) in enumerate(todo, 1):
        try:
            body = {'app_id': app_id, 'callback_url': 'https://example.com/cb',
                    'input_text': vi, 'voice_code': voice, 'audio_type': 'mp3',
                    'bitrate': 128, 'speed_rate': str(speed)}
            r = requests.post('https://vbee.vn/api/v1/tts', json=body, headers=h).json()
            rid = (r.get('result') or {}).get('request_id')
            if not rid:
                raise RuntimeError(r)
            for _ in range(40):
                time.sleep(1.0)
                res = (requests.get(f'https://vbee.vn/api/v1/tts/{rid}', headers=h)
                       .json().get('result') or {})
                if res.get('status') == 'SUCCESS' and res.get('audio_link'):
                    a = requests.get(res['audio_link'])
                    (out_dir / f'{sl}.mp3').write_bytes(a.content)
                    break
                if res.get('status') in ('FAILURE', 'ERROR'):
                    raise RuntimeError(res)
            else:
                raise TimeoutError()
        except Exception as e:
            fail += 1
            print(f'  [실패] {vi!r}: {e}')
        if i % 10 == 0 or i == len(todo):
            print(f'  {i}/{len(todo)} 실패 {fail}')
    print(f'완료 실패 {fail}')


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--engine', choices=['edge', 'vbee'], required=True)
    ap.add_argument('--voice', default='')
    ap.add_argument('--rate', default='-8%')      # edge
    ap.add_argument('--speed', default='1.0')     # vbee
    ap.add_argument('--force', action='store_true')
    a = ap.parse_args()
    items = collect()
    print(f'수집 {len(items)}개 (종결사 예문 + 기능어 예문/단어)')
    if a.engine == 'edge':
        voice = a.voice or 'vi-VN-HoaiMyNeural'
        asyncio.run(edge_run(items, ROOT / 'assets/audio/north/female', voice, a.rate, a.force))
    else:
        voice = a.voice or 'sg_female_thaotrinh_full_48k-fhg'
        vbee_run(items, ROOT / 'assets/audio/south/female', voice, a.speed, a.force)


if __name__ == '__main__':
    main()
