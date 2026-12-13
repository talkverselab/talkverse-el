#!/usr/bin/env python3
import sys as _s; _s.exit("그리스어앱: 베트남어 복사본 도구(voices_vi.json·vi 계획용) — 그리스어 음성은 plan_from_dialogue.py·run_all.py(TTS_ENGINE=vox). 12-13")
"""남부 회화 음성을 vbee 합성으로 만든다(사용자 지시 2026-11-07, 남부는 MOSS 억양 시험 실패). 북부는 MOSS 그대로.
조각 목록은 ttslib.seg_files 를 그대로 써서 pack.py 가 같은 방식으로 턴별 mp4·R2·D1 로 올린다. vbee 에는 감정 지시가 없어 감정 열은 기록으로만 남는다.
  doppler run -p keys -c prd -- python3 tools/tts/vbee_make.py --lang vi <wav폴더> <편id>...   (VBEE_TOKEN, VBEE_APP_ID)
  python3 tools/tts/pack.py --lang vi <wav폴더> <편id>... --upload
  --dry 를 주면 토큰 없이 조각·목소리만 출력한다. 있는 wav 는 건너뛴다."""
import os, subprocess, sys, tempfile, time
import requests
import ttslib as L
# 2026-12-02 사용자 「남부 음성 너무 빨리 0.8로 하고 여성음성 바꿔 딱딱 끊어서 읽네」 → 여자 Lan Trinh(전 Thảo Trinh), 남녀 모두 속도 0.8
MALE = 'sg_male_minhhoang_full_48k-fhg'; FEMALE = 'sg_female_lantrinh_vdts_48k-fhg'; SPEED = '0.8'
MEN = {'am', 'khoa', 'man_y', 'man_m', 'man_o'}


def code(v):
    return MALE if v in MEN else FEMALE


def synth(token, app_id, voice, text, out, speed='1.0'):
    for attempt in range(3):
        try:
            return _synth(token, app_id, voice, text, out, speed)
        except (SystemExit, Exception) as e:
            if attempt == 2:
                raise
            time.sleep(4 + 4 * attempt)


def _synth(token, app_id, voice, text, out, speed='1.0'):
    h = {'Authorization': f'Bearer {token}', 'Content-Type': 'application/json'}
    body = {'app_id': app_id, 'callback_url': 'https://example.com/callback', 'input_text': text, 'voice_code': voice, 'audio_type': 'mp3', 'bitrate': 128, 'speed_rate': speed}
    j = requests.post('https://vbee.vn/api/v1/tts', json=body, headers=h, timeout=30).json()
    rid = (j.get('result') or {}).get('request_id')
    if not rid:
        sys.exit(f"vbee 요청 실패: {j.get('error_message') or j.get('status') or 'request_id 없음'}")
    for _ in range(60):
        time.sleep(1.0)
        r = (requests.get(f'https://vbee.vn/api/v1/tts/{rid}', headers=h, timeout=30).json().get('result') or {})
        if r.get('status') == 'SUCCESS' and r.get('audio_link'):
            a = requests.get(r['audio_link'], timeout=60); a.raise_for_status()
            with tempfile.NamedTemporaryFile(suffix='.mp3') as t:
                t.write(a.content); t.flush()
                subprocess.run(['ffmpeg', '-y', '-i', t.name, '-ar', '24000', '-ac', '1', out], check=True, capture_output=True)
            return
        if r.get('status') in ('FAILURE', 'ERROR'):
            sys.exit(f'vbee 합성 실패 {rid}')
    sys.exit(f'vbee 시간 초과 {rid}')


def main():
    a = sys.argv[1:]; dry = '--dry' in a; a = [x for x in a if x != '--dry']; wav, eps = a[0], a[1:]
    token = os.environ.get('VBEE_TOKEN'); app_id = os.environ.get('VBEE_APP_ID', '')
    if not dry and not token:
        sys.exit('VBEE_TOKEN 없음')
    n = 0
    for ep in eps:
        os.makedirs(f'{wav}/{ep}', exist_ok=True)
        for name, v, e, text in L.seg_files(ep):
            f = f'{wav}/{ep}/{name}'
            if dry:
                print(ep, name, code(v)[:12], text); n += 1; continue
            if not os.path.exists(f):
                synth(token, app_id, code(v), text, f, SPEED); n += 1
    print('조각', n)


if __name__ == '__main__':
    main()
