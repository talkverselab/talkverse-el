#!/usr/bin/env python3
import sys as _s; _s.exit("그리스어앱: 베트남어 복사본 도구(voices_vi.json·vi 계획용) — 그리스어 음성은 plan_from_dialogue.py·run_all.py(TTS_ENGINE=vox). 12-13")
"""남부 회화 음성을 VieNeu-TTS 남부 프리셋으로 만든다(2026-11-08 결정: MOSS 남부 억양 실패 → VieNeu, Apache 2.0·상업 사용 명시·남부 목소리 8개). 북부는 MOSS 그대로.
조각 목록은 ttslib.seg_files 를 그대로 써서 pack.py 가 턴별 mp4·R2·D1 로 올린다. 감정은 지시할 수 없어 감정 열은 기록으로만 남는다.
  <vieneu venv>/bin/python tools/tts/vieneu_make.py --lang vi <wav폴더> <편id>...    (pip install vieneu, onnxruntime==1.22.1 — 1.31 은 HF 캐시 경로 검사로 실패)
  python3 tools/tts/pack.py --lang vi <wav폴더> <편id>... --upload
있는 wav 는 건너뛴다. CPU 로 돈다(M6, 턴당 1~2초)."""
import os, subprocess, sys, tempfile
import ttslib as L
VOICE = {'am': 'Adam', 'af': 'Thục Đoan', 'thu': 'Kim Thanh', 'khoa': 'Thái Sơn', 'man_y': 'Đức Trí', 'man_m': 'Minh Triết', 'man_o': 'Minh Triết',
         'woman_y': 'Mỹ Duyên', 'woman_m': 'Thùy Dung', 'woman_o': 'Thùy Dung', 'kid': 'Mỹ Duyên', 'announce': 'Thùy Dung', 'robot': 'Minh Triết'}


def main():
    if L.LANG != 'vi':
        sys.exit('VieNeu 는 남부(vi) 전용')
    from vieneu import Vieneu
    t = Vieneu(); wav, eps = sys.argv[1], sys.argv[2:]; n = 0
    for ep in eps:
        os.makedirs(f'{wav}/{ep}', exist_ok=True)
        for name, v, e, text in L.seg_files(ep):
            f = f'{wav}/{ep}/{name}'
            if os.path.exists(f):
                continue
            with tempfile.NamedTemporaryFile(suffix='.wav') as tmp:
                t.save(t.infer(text, voice=VOICE[v]), tmp.name)
                subprocess.run(['ffmpeg', '-y', '-i', tmp.name, '-ar', '24000', '-ac', '1', f], check=True, capture_output=True)
            n += 1
    print('조각', n)


if __name__ == '__main__':
    main()
