#!/usr/bin/env python3
"""알파벳·발음 메뉴 소리를 vbee 로(사용자 지시 2026-11-22 「VBEE로 남부 북부 나눠서」) — 옛 VieNeu 판(alpha_audio.py)을 덮어쓴다.
vi_sounds.json 의 say(소리 이름 + 예시 낱말, 예 「bờ. bạn.」 — 2026-12-02 「Chữ …」 틀을 버림)를 남부·북부 여성 목소리로 읽어 assets/audio/alpha/<south|north>/<key>.mp3.
  doppler run -p keys -c prd -- python3 tools/tts/alpha_vbee.py [--force]   (VBEE_TOKEN, VBEE_APP_ID; 있는 파일은 --force 없으면 건너뜀)"""
import json, os, subprocess, sys, tempfile
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from vbee_make import synth
R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
# 2026-12-02 사용자 「남부 음성 너무 빨리 0.8로 하고 여성음성 바꿔 딱딱 끊어서 읽네」 → 남부 Lan Trinh, 속도 0.8
VOICE = {'south': 'sg_female_lantrinh_vdts_48k-fhg', 'north': 'hn_female_ngochuyen_full_48k-fhg'}
SPEED = '0.8'
FORCE = '--force' in sys.argv
token = os.environ['VBEE_TOKEN']; app = os.environ.get('VBEE_APP_ID', ''); n = 0
from concurrent.futures import ThreadPoolExecutor
D = json.load(open(f'{R}/assets/data/alphabet/vi_sounds.json', encoding='utf-8'))
# 글자 소리(소리 이름 + 예시) = <key>.mp3, 예시 낱말 소리 = <w번호>.mp3(meta.words — tools/build_alpha_examples_vi.py)
jobs = [(u['key'], u.get('say') or f"{u['example']}.", True) for u in D['units']] + [(f, w + '.', False) for f, w in D['meta'].get('words', {}).items()]
todo = [(d, v, name, text) for name, text, letter in jobs for d, v in VOICE.items()
        if not os.path.exists(f'{R}/assets/audio/alpha/{d}/{name}.mp3') or FORCE]


def make(j):
    d, v, name, text = j
    try:
        with tempfile.TemporaryDirectory() as td:
            w = f'{td}/a.wav'
            synth(token, app, v, text, w, SPEED)
            subprocess.run(['ffmpeg', '-y', '-i', w, '-af', 'silenceremove=start_periods=1:start_threshold=-50dB,areverse,silenceremove=start_periods=1:start_threshold=-50dB,areverse,loudnorm=I=-18:TP=-1.5',
                            '-ar', '24000', '-ac', '1', '-b:a', '48k', f'{R}/assets/audio/alpha/{d}/{name}.mp3'], check=True, capture_output=True)
        return None
    except Exception as e:
        return f'{d}/{name} {text} {str(e)[:80]}'


with ThreadPoolExecutor(6) as ex:
    errs = [e for e in ex.map(make, todo) if e]
print('만듦', len(todo) - len(errs), '실패', len(errs), errs[:5])
