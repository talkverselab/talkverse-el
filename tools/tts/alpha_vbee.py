#!/usr/bin/env python3
"""알파벳·발음 메뉴 소리를 vbee 로(사용자 지시 2026-11-22 「VBEE로 남부 북부 나눠서」) — 옛 VieNeu 판(alpha_audio.py)을 덮어쓴다.
vi_sounds.json 예시 낱말을 「Chữ ý. ý.」 틀로 남부·북부 여성 목소리로 읽어 assets/audio/alpha/<south|north>/<key>.mp3.
  doppler run -p keys -c prd -- python3 tools/tts/alpha_vbee.py [--force]   (VBEE_TOKEN, VBEE_APP_ID; 있는 파일은 --force 없으면 건너뜀)"""
import json, os, subprocess, sys, tempfile
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from vbee_make import synth
R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
VOICE = {'south': 'sg_female_thaotrinh_full_48k-fhg', 'north': 'hn_female_ngochuyen_full_48k-fhg'}
FORCE = '--force' in sys.argv
token = os.environ['VBEE_TOKEN']; app = os.environ.get('VBEE_APP_ID', ''); n = 0
for u in json.load(open(f'{R}/assets/data/alphabet/vi_sounds.json', encoding='utf-8'))['units']:
    for d, v in VOICE.items():
        out = f'{R}/assets/audio/alpha/{d}/{u["key"]}.mp3'
        if os.path.exists(out) and not FORCE:
            continue
        with tempfile.TemporaryDirectory() as td:
            w = f'{td}/a.wav'
            synth(token, app, v, f"Chữ {u['example']}. {u['example']}.", w)
            subprocess.run(['ffmpeg', '-y', '-i', w, '-af', 'silenceremove=start_periods=1:start_threshold=-50dB,areverse,silenceremove=start_periods=1:start_threshold=-50dB,areverse,loudnorm=I=-18:TP=-1.5',
                            '-ar', '24000', '-ac', '1', '-b:a', '64k', out], check=True, capture_output=True)
        n += 1
        print(d, u['key'], flush=True)
print('만듦', n)
