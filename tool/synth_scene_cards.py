import sys as _s
_s.exit("그리스어앱: 이 도구는 아직 베트남어 자리(audio/vi · D1 lang vi/vin)에 쓴다 — el 자리로 고치기 전에는 돌리지 않는다(12-03, uk 확인 요청). HANDOFF.md 참고.")
# -*- coding: utf-8 -*-
"""카페·펍·클럽 회화 카드 200문장 TTS 합성 (남부 여성 vbee).

출력: assets/audio/south/female/{slug}.mp3 (slug=vi 원어, speech_service 규칙).
기존 파일은 건너뜀 → 재실행 시 누락만 보충. 키는 환경변수(커밋 금지):
  $env:VBEE_TOKEN=...; $env:VBEE_APP_ID=...
  python tool/synth_scene_cards.py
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
SRC = ROOT / 'assets/data/sentences/vi_scene_cards.json'
OUT_F = ROOT / 'assets/audio/south/female'
PUNCT = re.compile(r'[\\/?!.,;:"*<>|…“”\'`()\[\]{}]')
WS = re.compile(r'\s+')


def slug(vi):
    return WS.sub('_', PUNCT.sub('', vi.strip()))


def vbee_one(token, app_id, voice, speed, text, out: Path):
    h = {'Authorization': f'Bearer {token}', 'Content-Type': 'application/json'}
    body = {'app_id': app_id, 'callback_url': 'https://example.com/callback',
            'input_text': text, 'voice_code': voice, 'audio_type': 'mp3',
            'bitrate': 128, 'speed_rate': str(speed)}
    j = requests.post('https://vbee.vn/api/v1/tts', json=body, headers=h).json()
    rid = (j.get('result') or {}).get('request_id')
    if not rid:
        raise RuntimeError(f'생성 실패: {j}')
    for _ in range(40):
        time.sleep(1.0)
        res = (requests.get(f'https://vbee.vn/api/v1/tts/{rid}', headers=h).json().get('result') or {})
        if res.get('status') == 'SUCCESS' and res.get('audio_link'):
            a = requests.get(res['audio_link'])
            if a.status_code == 200 and (a.content[:3] == b'ID3' or a.content[:2] in (b'\xff\xfb', b'\xff\xf3', b'\xff\xf2')):
                out.write_bytes(a.content)
                return
            raise RuntimeError('mp3 다운로드 실패')
        if res.get('status') in ('FAILURE', 'ERROR'):
            raise RuntimeError(f'상태 {res}')
    raise TimeoutError('타임아웃')


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--voice', default='sg_female_thaotrinh_full_48k-fhg')
    ap.add_argument('--speed', default='1.0')
    ap.add_argument('--force', action='store_true')
    a = ap.parse_args()

    OUT_F.mkdir(parents=True, exist_ok=True)
    token = os.environ.get('VBEE_TOKEN')
    app_id = os.environ.get('VBEE_APP_ID', '')
    if not token:
        sys.exit('VBEE_TOKEN 없음')

    cards = json.loads(SRC.read_text(encoding='utf-8'))['cards']
    seen = {}
    for c in cards:
        seen.setdefault(slug(c['vi']), c['vi'])
    todo = [(sl, vi) for sl, vi in seen.items()
            if a.force or not (OUT_F / f'{sl}.mp3').exists()]
    print(f'대상 {len(seen)} / 합성 {len(todo)}')
    fail = 0
    for i, (sl, vi) in enumerate(todo, 1):
        try:
            vbee_one(token, app_id, a.voice, a.speed, vi, OUT_F / f'{sl}.mp3')
        except Exception as e:
            fail += 1
            print(f'  [실패] {vi!r}: {e}')
        if i % 10 == 0 or i == len(todo):
            print(f'  {i}/{len(todo)} 실패 {fail}')
    print(f'완료 (실패 {fail})')


if __name__ == '__main__':
    main()
