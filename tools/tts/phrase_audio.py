#!/usr/bin/env python3
import sys as _s
_s.exit("그리스어앱: 이 도구는 아직 베트남어 자리(audio/vi · D1 lang vi/vin)에 쓴다 — el 자리로 고치기 전에는 돌리지 않는다(12-03, uk 확인 요청). HANDOFF.md 참고.")
"""자주 쓰는 짧은 문장 음성(vbee) → 서버(R2 + D1 audio_lines) — 앱은 음성 목록을 받아 저절로 쓴다(새 빌드 없이).
사용자 지시 2026-11-25 「VBEE는 서버에 넣으면 자동으로 가져오게 만들어서 심사에 무리없게」「남부음성으로」「북부까지」.
  doppler run -p keys -c prd --no-check-version -- python3 tools/tts/phrase_audio.py [--dry] [--no-upload]
문장 = assets/data/sentences/addr/vi_l0_<호칭>.json(남부, lang vi) · vi_l0_north_<호칭>.json(북부, lang vin).
서버 목록의 편 id = `l0_<호칭>`, 턴 = 문장 번호(s019 → 19), 판 = m·f(학습자 성별). 호칭이 anh 이면 두 판 다 남자 목소리, chị 면 여자 목소리.
같은 글·같은 목소리는 한 번만 만들고 R2 파일 하나를 여러 줄이 같이 가리킨다(`audio/<lang>/l0/<sha1 앞 16>.mp4`).
만든 mp3 는 ~/tts_work/vi_phrase/<lang>/<목소리>/ 에 남겨 다시 돌리면 건너뛴다."""
import datetime, glob, hashlib, json, os, re, subprocess, sys, tempfile, time
from concurrent.futures import ThreadPoolExecutor
import requests
R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
WORK = os.path.expanduser('~/tts_work/vi_phrase')
# 2026-12-02 남부: 여자 Lan Trinh, 속도 0.8(사용자 지시). 북부는 그대로.
SPEED = {'vi': '0.8', 'vin': '1.0'}
DIR = {'vi': 'vi_08', 'vin': 'vin'}  # 만든 mp3 를 두는 폴더(남부는 새 목소리·속도라 따로)
VOICE = {'vi': {'m': 'sg_male_minhhoang_full_48k-fhg', 'f': 'sg_female_lantrinh_vdts_48k-fhg'},
         'vin': {'m': 'hn_male_thanhlong_talk_48k-fhg', 'f': 'hn_female_ngochuyen_full_48k-fhg'}}
W = ['npx', '-y', 'wrangler@4']
TRIM = ('silenceremove=start_periods=1:start_threshold=-45dB:start_silence=0.03,areverse,'
        'silenceremove=start_periods=1:start_threshold=-45dB:start_silence=0.05,areverse')
PUNCT = re.compile(r'[\\/?!.,;:"*<>|…“”\'`()\[\]{}]')


def slug(s):
    return re.sub(r'\s+', '_', PUNCT.sub('', s.strip()))


def rows():
    """(lang, 호칭, 문장번호, 판, 목소리 성별, vi, rd, ko)"""
    out = []
    for f in sorted(glob.glob(f'{R}/assets/data/sentences/addr/vi_l0_*.json')):
        k = os.path.basename(f)[len('vi_l0_'):-len('.json')]
        lang = 'vin' if k.startswith('north_') else 'vi'; addr = k.replace('north_', '')
        for st in json.load(open(f, encoding='utf-8'))['sets']:
            for x in st['sentences']:
                for g in 'mf':
                    vg = 'm' if addr == 'anh' else 'f' if addr == 'chi' else g
                    out.append((lang, addr, int(x['id'][1:]), g, vg, x['vi'], x['rd'], x['ko']))
    return out


def vbee(token, app_id, voice, text, out, speed='1.0'):
    h = {'Authorization': f'Bearer {token}', 'Content-Type': 'application/json'}
    body = {'app_id': app_id, 'callback_url': 'https://example.com/callback', 'input_text': text, 'voice_code': voice, 'audio_type': 'mp3', 'bitrate': 128, 'speed_rate': speed}
    for attempt in range(3):
        try:
            j = requests.post('https://vbee.vn/api/v1/tts', json=body, headers=h, timeout=30).json()
            rid = (j.get('result') or {}).get('request_id')
            if not rid:
                raise RuntimeError(str(j.get('error_message') or j.get('status'))[:80])
            for _ in range(60):
                time.sleep(1.0)
                r = (requests.get(f'https://vbee.vn/api/v1/tts/{rid}', headers=h, timeout=30).json().get('result') or {})
                if r.get('status') == 'SUCCESS' and r.get('audio_link'):
                    a = requests.get(r['audio_link'], timeout=60); a.raise_for_status()
                    if len(a.content) < 2000:
                        raise RuntimeError('짧은 파일')
                    open(out, 'wb').write(a.content); return None
                if r.get('status') in ('FAILURE', 'ERROR'):
                    raise RuntimeError('합성 실패')
            raise RuntimeError('시간 초과')
        except Exception as e:
            err = f'{text} [{voice[:14]}] {e}'
            time.sleep(3 + 3 * attempt)
    return err


def to_mp4(mp3, out):
    subprocess.run(['ffmpeg', '-y', '-i', mp3, '-af', TRIM + ',apad=pad_dur=0.12,loudnorm=I=-18:TP=-1.5:LRA=11,aresample=44100', '-ac', '1',
                    '-c:a', 'aac', '-b:a', '80k', '-movflags', '+faststart', '-f', 'mp4', '-map_metadata', '-1', out], check=True, capture_output=True)
    return float(subprocess.run(['ffprobe', '-v', 'error', '-show_entries', 'format=duration', '-of', 'csv=p=0', out], capture_output=True, text=True).stdout)


def put(kf):
    key, f = kf
    for _ in range(3):
        x = subprocess.run(W + ['r2', 'object', 'put', f'talkverse-art/{key}', '--file', f, '--content-type', 'audio/mp4', '--remote'], cwd=R, capture_output=True, text=True)
        if x.returncode == 0:
            return None
    return key + ' ' + x.stderr[-160:]


def main():
    dry = '--dry' in sys.argv; upload = '--no-upload' not in sys.argv
    rs = rows()
    uniq = sorted({(lang, vg, vi) for lang, _, _, _, vg, vi, _, _ in rs})
    print('줄', len(rs), '만들 음성(글·목소리)', len(uniq), {l: sum(1 for u in uniq if u[0] == l) for l in VOICE}, '글자', sum(len(u[2]) for u in uniq))
    if dry:
        return
    token = os.environ.get('VBEE_TOKEN'); app_id = os.environ.get('VBEE_APP_ID', '')
    if not token:
        sys.exit('VBEE_TOKEN 없음')
    path = lambda lang, vg, vi: f'{WORK}/{DIR[lang]}/{vg}/{slug(vi)}.mp3'
    todo = [u for u in uniq if not os.path.exists(path(*u))]
    for lang in VOICE:
        for vg in 'mf':
            os.makedirs(f'{WORK}/{DIR[lang]}/{vg}', exist_ok=True)
    print('새로 만들 것', len(todo), flush=True)
    with ThreadPoolExecutor(6) as ex:
        errs = [e for e in ex.map(lambda u: vbee(token, app_id, VOICE[u[0]][u[1]], u[2], path(*u), SPEED[u[0]]), todo) if e]
    print('합성 실패', len(errs), errs[:5], flush=True)
    tmp = tempfile.mkdtemp(); meta = {}
    for u in uniq:
        if not os.path.exists(path(*u)):
            continue
        o = f'{tmp}/{len(meta)}.mp4'; ms = int(to_mp4(path(*u), o) * 1000)
        sha = hashlib.sha1(open(o, 'rb').read()).hexdigest()
        meta[u] = (f'audio/{u[0]}/l0/{sha[:16]}.mp4', ms, sha, o)
    print('mp4', len(meta), flush=True)
    json.dump({'|'.join(k): v[:3] for k, v in meta.items()}, open(f'{WORK}/meta.json', 'w', encoding='utf-8'), ensure_ascii=False)
    if not upload:
        return
    with ThreadPoolExecutor(8) as ex:
        perr = [e for e in ex.map(put, sorted({(v[0], v[3]) for v in meta.values()})) if e]
    if perr:
        sys.exit('R2 실패 ' + ' | '.join(perr[:3]))
    q = lambda s: "'" + s.replace("'", "''") + "'"
    now = datetime.datetime.now(datetime.UTC).strftime('%Y-%m-%d %H:%M:%S')
    n = 0
    for lang in VOICE:
        sql = [f"DELETE FROM audio_lines WHERE lang='{lang}' AND episode LIKE 'l0\\_%' ESCAPE '\\';"]
        for l, addr, num, g, vg, vi, rd, ko in rs:
            m = meta.get((l, vg, vi))
            if l != lang or not m:
                continue
            sql.append("INSERT INTO audio_lines (lang,episode,turn,voice,speaker,emotion,key,ms,sha1,text,reading,rd,ko,created_at) VALUES "
                       f"('{lang}','l0_{addr}',{num},'{g}','{'am' if vg == 'm' else 'af'}','neutral','{m[0]}',{m[1]},'{m[2]}',{q(vi)},'',{q(rd)},{q(ko)},'{now}');")
            n += 1
        sf = f'{tmp}/{lang}.sql'; open(sf, 'w', encoding='utf-8').write('\n'.join(sql) + '\n')
        x = subprocess.run(W + ['d1', 'execute', 'talkverse-db', '--remote', '--file', sf, '-y'], cwd=R, capture_output=True, text=True)
        if x.returncode:
            sys.exit('D1 실패 ' + lang + x.stderr[-400:] + x.stdout[-300:])
    print('올림: R2', len({v[0] for v in meta.values()}), '파일 · D1', n, '줄 · 합성 실패', len(errs))


if __name__ == '__main__':
    main()
