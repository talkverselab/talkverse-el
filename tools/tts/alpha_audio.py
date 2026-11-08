#!/usr/bin/env python3
"""알파벳·발음 메뉴 소리: vi_sounds.json 의 예시 낱말을 「Chữ ý. ý.」(글자 ~, ~) 틀로 VieNeu 남부·북부 프리셋으로 읽어 assets/audio/alpha/<south|north>/<key>.mp3.
  ~/.venvs/vieneu/bin/python tools/tts/alpha_audio.py   (있는 파일은 건너뜀)"""
import json, os, subprocess, tempfile
from vieneu import Vieneu
R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
VOICE = {'south': 'Thục Đoan', 'north': 'Ngọc Huyền'}
t = Vieneu(); n = 0
for u in json.load(open(f'{R}/assets/data/alphabet/vi_sounds.json', encoding='utf-8'))['units']:
    for d, v in VOICE.items():
        out = f'{R}/assets/audio/alpha/{d}/{u["key"]}.mp3'
        if os.path.exists(out):
            continue
        with tempfile.NamedTemporaryFile(suffix='.wav') as tmp:
            t.save(t.infer(f"Chữ {u['example']}. {u['example']}.", voice=v), tmp.name)
            subprocess.run(['ffmpeg', '-y', '-i', tmp.name, '-af', 'silenceremove=start_periods=1:start_threshold=-50dB,areverse,silenceremove=start_periods=1:start_threshold=-50dB,areverse,loudnorm=I=-18:TP=-1.5',
                            '-ar', '24000', '-ac', '1', '-b:a', '64k', out], check=True, capture_output=True)
        n += 1
print('만듦', n)
