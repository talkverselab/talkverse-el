import sys as _s
_s.exit("그리스어앱: 이 도구는 아직 베트남어 자리(audio/vi · D1 lang vi/vin)에 쓴다 — el 자리로 고치기 전에는 돌리지 않는다(12-03, uk 확인 요청). HANDOFF.md 참고.")
"""회화 음성 공통(베트남어 남부·북부). 일본어앱 tools/tts/ttslib.py 와 같은 구조, 절차는 일본어앱 docs/DIALOGUE_AUDIO.md.
모든 도구는 `--lang vi`(남부, 기본) 또는 `--lang vin`(북부)을 받는다 — D1 lang·R2 경로·PC 폴더가 이 값으로 갈린다.
감정 계획은 두 방언이 함께 쓴다: data/tts/plan/<편id>.json = {cast, cast_f, turns:{"1":["감정",…]}}.
본문은 그 방언의 편 파일(tl·tl_f)에서 바로 읽고, 문장마다 감정을 차례로 준다(감정 수보다 문장이 많으면 마지막 감정을 이어 쓴다).
audio_lines 열: text = 베트남어 본문, reading = 빈 값, rd = 한글 독음, ko = 한국어 뜻."""
import glob, json, os, re, sys
R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
LANG = 'vi'
if '--lang' in sys.argv:
    _i = sys.argv.index('--lang'); LANG = sys.argv[_i + 1]; del sys.argv[_i:_i + 2]
DIALECT = {'vi': 'south', 'vin': 'north'}[LANG]
V = json.load(open(f'{R}/data/tts/voices.json', encoding='utf-8'))
EP = {os.path.basename(p)[:-5]: p for p in glob.glob(f'{R}/assets/data/dialogues/{DIALECT}/R1/*/*.json')}
SENT = re.compile(r'(?<=[.?!…])\s+')
WORD = re.compile(r'[^\w]+', re.U)


def desc(v):
    return V['voices'][v]['desc'] + ', ' + V['accent'][DIALECT]


def fill(s, key):
    for k, x in V['fill'].items():
        s = s.replace(k, x[key])
    return s


def spoken(s):
    """모델이 읽을 글: 말줄임은 쉼표로(끝이면 마침표) — 말줄임을 그대로 주면 뒤에 헛소리가 붙기 쉽다."""
    s = re.sub(r'\s*(…|\.\.\.)\s*$', '.', s.strip())
    return re.sub(r'\s*(…|\.\.\.)\s*', ', ', s)


def split(tl, emos):
    """본문을 문장으로 나눠 감정을 붙이고, 이웃한 같은 감정·한 음절 문장은 합친다."""
    out = []; parts = []
    for x in SENT.split(tl.strip()):                   # 말줄임 뒤는 다음 글자가 대문자일 때만 문장 경계
        if parts and x[:1].islower():
            parts[-1] += ' ' + x
        elif x:
            parts.append(x)
    carry = ''                                         # 두 음절 이하 조각은 뒤에 헛소리가 붙는다(시험 2026-11-07) — 앞뒤 문장에 합친다
    for i, s in enumerate(parts):
        e = emos[min(i, len(emos) - 1)]; s = (carry + ' ' + s).strip(); carry = ''
        if out and (out[-1][0] == e or len(s.split()) <= 2):
            out[-1] = (out[-1][0], out[-1][1] + ' ' + s)
        elif len(s.split()) <= 2 and i < len(parts) - 1:
            carry = s
        else:
            out.append((e, s))
    return [(e, spoken(s)) for e, s in out]


def turns(ep):
    """[{num, speaker, m:{voice,text,reading,rd,ko,segs}, f:{…}, same}] — 소리 낼 글이 없는 턴은 뺀다."""
    P = json.load(open(f'{R}/data/tts/plan/{ep}.json', encoding='utf-8')); d = json.load(open(EP[ep], encoding='utf-8'))
    out = []
    for t in d['turns']:
        row = {'num': t['num'], 'speaker': t['speaker']}
        for g in 'mf':
            fx = '_f' if g == 'f' else ''
            emos = (P.get('turns_f', {}).get(str(t['num'])) if g == 'f' else None) or P['turns'][str(t['num'])]
            tl = fill(t.get('tl' + fx) or t['tl'], 'tl')
            cast = P.get('cast_f', P['cast']) if g == 'f' else P['cast']
            row[g] = {'voice': ('am' if g == 'm' else 'af') if t['speaker'] == 'A' else cast[t['speaker']], 'text': tl, 'reading': '',
                      'rd': fill(t.get('rd' + fx) or t.get('rd', ''), 'ko'), 'ko': fill(t.get('ko' + fx) or t.get('ko', ''), 'ko'), 'segs': split(tl, emos)}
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
