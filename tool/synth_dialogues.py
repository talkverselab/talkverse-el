import sys as _s
_s.exit("그리스어앱: 이 도구는 아직 베트남어 자리(audio/vi · D1 lang vi/vin)에 쓴다 — el 자리로 고치기 전에는 돌리지 않는다(12-03, uk 확인 요청). HANDOFF.md 참고.")
# -*- coding: utf-8 -*-
"""R2 챗 다이얼로그 TTS 합성 (남부 vbee, 화자별 성별).

A(anh) → assets/audio/south/male/{slug}.mp3   (sg_male_minhhoang)
B(em)  → assets/audio/south/female/{slug}.mp3  (sg_female_thaotrinh)

슬러그 = vi 원어(speech_service.dart 규칙). 기존 파일은 건너뜀 → 청크 진행/누락 보충에 그대로 재실행.
키는 환경변수에서만(커밋 금지):
  $env:VBEE_TOKEN="..."; $env:VBEE_APP_ID="..."
  python tool/synth_dialogues.py                 # 누락분 전체
  python tool/synth_dialogues.py --ids 1-10       # 다이얼로그 id 범위만(청크)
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
SRCS = {
    'r2': ROOT / 'assets/data/dialogues/vi_r2_dialogues.json',
    'r1': ROOT / 'assets/data/dialogues/vi_r1_dialogues.json',
    'flirt': ROOT / 'assets/data/dialogues/vi_flirt_dialogues.json',
}
SRC = SRCS['r2']  # main()에서 --src 로 교체
OUT_M = ROOT / 'assets/audio/south/male'
OUT_F = ROOT / 'assets/audio/south/female'
PUNCT = re.compile(r'[\\/?!.,;:"*<>|…“”\'`()\[\]{}]')
WS = re.compile(r'\s+')


def slug(vi):
    return WS.sub('_', PUNCT.sub('', vi.strip()))


def parse_ids(spec):
    if not spec:
        return None
    out = set()
    for part in spec.split(','):
        if '-' in part:
            a, b = part.split('-')
            out.update(range(int(a), int(b) + 1))
        else:
            out.add(int(part))
    return out


def collect(ids):
    d = json.loads(SRC.read_text(encoding='utf-8'))
    items = []  # (gender, slug, vi)
    seen = set()
    for dlg in d['dialogues']:
        if ids and dlg['id'] not in ids:
            continue
        for ln in dlg['lines']:
            vi = (ln.get('vi') or '').strip()
            if not vi:
                continue
            g = 'male' if ln.get('sp') == 'A' else 'female'
            key = (g, slug(vi))
            if key in seen:
                continue
            seen.add(key)
            items.append((g, slug(vi), vi))
    return items


def _download(url, out: Path, tries=30, wait=1.2):
    for _ in range(tries):
        a = requests.get(url)
        if a.status_code == 200 and (a.content[:3] == b'ID3'
                                     or a.content[:2] in (b'\xff\xfb', b'\xff\xf3', b'\xff\xf2')):
            out.write_bytes(a.content)
            return True
        time.sleep(wait)
    return False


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
            if _download(res['audio_link'], out):
                return
            raise RuntimeError('다운로드 실패')
        if res.get('status') in ('FAILURE', 'ERROR'):
            raise RuntimeError(f'상태 {res}')
    raise TimeoutError('타임아웃')


def main():
    global SRC
    ap = argparse.ArgumentParser()
    ap.add_argument('--src', default='r2', choices=['r1', 'r2', 'flirt'],
                    help='r1=기초회화, r2=챗, flirt=플러팅')
    ap.add_argument('--voice-male', default='sg_male_minhhoang_full_48k-fhg')
    ap.add_argument('--voice-female', default='sg_female_thaotrinh_full_48k-fhg')
    ap.add_argument('--speed', default='1.0')
    ap.add_argument('--ids', default='', help='다이얼로그 id 범위(예: 1-10,12)')
    ap.add_argument('--force', action='store_true')
    a = ap.parse_args()
    SRC = SRCS[a.src]

    OUT_M.mkdir(parents=True, exist_ok=True)
    OUT_F.mkdir(parents=True, exist_ok=True)
    token = os.environ.get('VBEE_TOKEN')
    app_id = os.environ.get('VBEE_APP_ID', '')
    if not token:
        sys.exit('VBEE_TOKEN 없음')

    items = collect(parse_ids(a.ids))
    todo = []
    for g, sl, vi in items:
        out = (OUT_M if g == 'male' else OUT_F) / f'{sl}.mp3'
        if a.force or not out.exists():
            todo.append((g, vi, out))
    nm = sum(1 for g, _, _ in todo if g == 'male')
    nf = len(todo) - nm
    print(f'대상 {len(items)} / 합성 {len(todo)} (male {nm}, female {nf})')
    fail = 0
    for i, (g, vi, out) in enumerate(todo, 1):
        voice = a.voice_male if g == 'male' else a.voice_female
        try:
            vbee_one(token, app_id, voice, a.speed, vi, out)
        except Exception as e:
            fail += 1
            print(f'  [실패] ({g}) {vi!r}: {e}')
        if i % 10 == 0 or i == len(todo):
            print(f'  {i}/{len(todo)} 실패 {fail}')
    print(f'완료 (실패 {fail})')


if __name__ == '__main__':
    main()
