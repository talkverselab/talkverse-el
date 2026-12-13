"""회화 음성 공통(그리스어, 12-13 VoxCPM2 준비 — 폴란드어앱 tools/tts/ttslib.py 와 같은 구조, pl 52286c5).
감정 계획 data/tts/plan/<편id>.json = {ep, cast, cast_f?, turns:{"1":{segs:[[감정, 본문]], f:{segs}}}} + 편 JSON(assets/data/dialogues/south/R1/*/*.json) → 턴별 남성판·여성판.
D1 audio_lines 열: text = 그리스어 본문(남성판 tl, 여성판 tl_f), reading = 빈 값, rd = 한글 독음, ko = 한국어 뜻.
모든 턴에 m·f 두 판, 판마다 본문과 mp4 하나. 계획의 턴 f 는 tl_f 가 있는 턴의 여성판 조각. cast_f = 여성 학습자판 B(speakers_f — 다나이 등)의 목소리.
data/tts/plan/ 의 r1_*_s* 189개는 베트남어 복사본(편 id 가 앱에 없어 planned() 에서 빠진다) — 지우지 않고 둔다."""
import glob, json, os, re
R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
V = json.load(open(f'{R}/data/tts/voices.json', encoding='utf-8'))
EP = {os.path.basename(p)[:-5]: p for p in glob.glob(f'{R}/assets/data/dialogues/south/*/*/*.json')}
SIL = re.compile(r'[\s….,!?~;:«»"\'—-]|\([^)]*\)')
ENGINE = os.environ.get('TTS_ENGINE', 'moss')   # vox = 문장도 2060 VoxCPM2(참고 음성 복제, 언어 칸 없음)
_KO = {'이': '가', '가': '가', '을': '를', '를': '를', '은': '는', '는': '는', '과': '와', '와': '와'}   # Alex·Stella(알렉스·스텔라)는 받침 없음 — 앱 AppPrefs.fill 과 같은 조사 고르기


def lang():
    """문장 작업의 언어 칸 — MOSS 는 'Greek', VoxCPM2(TTS_ENGINE=vox)는 없음."""
    return {} if ENGINE == 'vox' else {'language': 'Greek'}


def fill(s, g, key):
    for k, x in V['fill'].items():
        if key == 'ko':
            s = re.sub(re.escape(k) + r'(이|가|을|를|은|는|과|와)(?=[\s,.!?])', lambda m: k + _KO[m[1]], s)
        s = s.replace(k, (x.get(g) or x)[key])
    return s


def turns(ep):
    """[{num, speaker, m:{voice,text,reading,rd,ko,segs:[(감정,읽기)]}, f:{…}, same:bool}]"""
    P = json.load(open(f'{R}/data/tts/plan/{ep}.json', encoding='utf-8')); d = json.load(open(EP[ep], encoding='utf-8'))
    out = []
    for t in d['turns']:
        T = P['turns'][str(t['num'])]; row = {'num': t['num'], 'speaker': t['speaker']}
        for g in 'mf':
            X = (T.get('f') or {}) if g == 'f' else {}
            segs = [(s[0], fill(s[-1], g, 'text').strip()) for s in (X.get('segs') or T['segs'])]
            segs = [s for s in segs if SIL.sub('', s[1])]
            fem = g == 'f' and t.get('tl_f')
            cast = P.get('cast_f', P['cast']) if g == 'f' else P['cast']
            row[g] = {'voice': ('am' if g == 'm' else 'af') if t['speaker'] == 'A' else cast[t['speaker']],
                      'text': fill(t['tl_f'] if fem else t['tl'], g, 'text'), 'reading': '',
                      'rd': fill(t.get('rd_f') if fem and t.get('rd_f') else t['rd'], g, 'rd'),
                      'ko': fill(t.get('ko_f') if fem and t.get('ko_f') else t['ko'], g, 'ko'), 'segs': segs}
        if not row['m']['segs'] or not row['f']['segs']:
            continue
        row['same'] = row['m']['voice'] == row['f']['voice'] and row['m']['segs'] == row['f']['segs']
        out.append(row)
    return out


def seg_files(ep):
    """생성할 조각 [(파일이름, 목소리, 감정, 읽기)] — 두 판이 같으면 c 하나, 다르면 m·f."""
    out = []
    for r in turns(ep):
        for tag in (['c'] if r['same'] else ['m', 'f']):
            x = r['m' if tag == 'c' else tag]
            for i, (emo, text) in enumerate(x['segs']):
                out.append((f"{r['num']:02d}_{i}_{tag}.wav", x['voice'], emo, text))
    return out


def planned():
    return sorted(os.path.basename(p)[:-5] for p in glob.glob(f'{R}/data/tts/plan/*.json') if os.path.basename(p)[:-5] in EP)
