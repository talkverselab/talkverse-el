import sys as _s
_s.exit("그리스어앱: 이 도구는 아직 베트남어 자리(audio/vi · D1 lang vi/vin)에 쓴다 — el 자리로 고치기 전에는 돌리지 않는다(12-03, uk 확인 요청). HANDOFF.md 참고.")
# -*- coding: utf-8 -*-
"""R1 문장 **남부(사이공) 여성** TTS 합성 (R1은 모두 여성).

엔진:
  - vbee (유료, 결제됨): 남부 여성 voice_code 지정. VBEE_TOKEN(+VBEE_APP_ID) 필요.
  - fpt  (무료 대안):    남부 여성 linhsan/lannhi. FPT_TTS_KEY 필요.

키는 환경변수에서만 읽는다(커밋 금지):
  vbee:  $env:VBEE_TOKEN="..."; $env:VBEE_APP_ID="..."
         python tool/synth_r1_south.py --engine vbee --voice <남부여성_voice_code>
  fpt :  $env:FPT_TTS_KEY="..."
         python tool/synth_r1_south.py --engine fpt --voice linhsan

출력: assets/audio/south/female/{slug}.mp3
"""
import argparse
import json
import os
import re
import sys
import time
from pathlib import Path

import requests

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / 'assets' / 'audio' / 'south' / 'female'
PUNCT = re.compile(r'[\\/?!.,;:"*<>|…“”\'`()\[\]{}]')
WS = re.compile(r'\s+')
_MP3_MAGIC = (b'ID3', b'\xff\xfb', b'\xff\xf3', b'\xff\xf2')


def slug(vi: str) -> str:
    return WS.sub('_', PUNCT.sub('', vi.strip()))


def load_r1():
    p = ROOT / 'assets/data/sentences/vi_r1_sentences.json'
    seen = {}
    for s in json.loads(p.read_text(encoding='utf-8'))['sentences']:
        seen.setdefault(slug(s['vi']), s['vi'])
    return list(seen.items())


def _download(url: str, out: Path, tries=30, wait=1.2) -> bool:
    for _ in range(tries):
        a = requests.get(url)
        if a.status_code == 200 and a.content[:3] in (b'ID3',) or \
           (a.status_code == 200 and a.content[:2] in (b'\xff\xfb', b'\xff\xf3', b'\xff\xf2')):
            out.write_bytes(a.content)
            return True
        time.sleep(wait)
    return False


# ---- vbee ----
def vbee_one(token, app_id, voice, speed, text, out: Path):
    h = {'Authorization': f'Bearer {token}', 'Content-Type': 'application/json'}
    body = {
        'app_id': app_id,
        'callback_url': 'https://example.com/callback',
        'input_text': text,
        'voice_code': voice,
        'audio_type': 'mp3',
        'bitrate': 128,
        'speed_rate': str(speed),
    }
    r = requests.post('https://vbee.vn/api/v1/tts', json=body, headers=h)
    j = r.json()
    rid = (j.get('result') or {}).get('request_id')
    if not rid:
        raise RuntimeError(f'vbee 생성 실패: {j}')
    for _ in range(40):
        time.sleep(1.0)
        s = requests.get(f'https://vbee.vn/api/v1/tts/{rid}', headers=h).json()
        res = s.get('result') or {}
        if res.get('status') == 'SUCCESS' and res.get('audio_link'):
            if _download(res['audio_link'], out):
                return
            raise RuntimeError('audio_link 다운로드 실패')
        if res.get('status') in ('FAILURE', 'ERROR'):
            raise RuntimeError(f'vbee 상태 {res}')
    raise TimeoutError('vbee 타임아웃')


# ---- fpt (무료 대안) ----
def fpt_one(key, voice, speed, text, out: Path):
    r = requests.post('https://api.fpt.ai/hmi/tts/v5', data=text.encode('utf-8'),
                      headers={'api-key': key, 'voice': voice,
                               'speed': str(speed), 'format': 'mp3'})
    url = r.json().get('async')
    if not url:
        raise RuntimeError(f'FPT 응답: {r.json()}')
    if not _download(url, out):
        raise TimeoutError(f'FPT mp3 미생성: {url}')


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--engine', choices=['vbee', 'fpt'], default='vbee')
    ap.add_argument('--voice', required=True, help='남부 여성 voice_code (vbee) 또는 linhsan/lannhi (fpt)')
    ap.add_argument('--speed', default='1.0')
    ap.add_argument('--force', action='store_true')
    ap.add_argument('--limit', type=int, default=0)
    a = ap.parse_args()

    OUT.mkdir(parents=True, exist_ok=True)
    items = load_r1()
    if a.limit:
        items = items[:a.limit]

    if a.engine == 'vbee':
        token = os.environ.get('VBEE_TOKEN')
        app_id = os.environ.get('VBEE_APP_ID', '')
        if not token:
            sys.exit('환경변수 VBEE_TOKEN 이 없습니다. (vbee 대시보드 → API 토큰)')
        gen = lambda vi, out: vbee_one(token, app_id, a.voice, a.speed, vi, out)
    else:
        key = os.environ.get('FPT_TTS_KEY')
        if not key:
            sys.exit('환경변수 FPT_TTS_KEY 가 없습니다.')
        gen = lambda vi, out: fpt_one(key, a.voice, a.speed, vi, out)

    todo = [(sl, vi) for sl, vi in items
            if a.force or not (OUT / f'{sl}.mp3').exists()]
    print(f'engine={a.engine} voice={a.voice} todo={len(todo)} (총 {len(items)})')
    fail = 0
    for i, (sl, vi) in enumerate(todo, 1):
        try:
            gen(vi, OUT / f'{sl}.mp3')
        except Exception as e:
            fail += 1
            print(f'  [실패] {vi!r}: {e}')
            continue
        if i % 10 == 0 or i == len(todo):
            print(f'  {i}/{len(todo)}  실패 {fail}')
    print(f'완료 (실패 {fail})')


if __name__ == '__main__':
    main()
