#!/usr/bin/env python3
"""성조연습 자료 → assets/data/tone_drill.json (중국어앱 tools/build_tone_drill.py 를 베트남어 6성에 맞게, 2026-11-25 사용자 지시·~/talkverse/TONE_DRILL_PORT.md).
  python3 tools/build_tone_drill_vi.py
- 성조 번호: 1 ngang(부호 없음) · 2 huyền(`) · 3 sắc(´) · 4 hỏi(?) · 5 ngã(~) · 6 nặng(.) — 음절의 성조 부호에서 바로 읽는다.
- 메뉴 = 성조 조합 36칸(앞 6 × 뒤 6). 칸마다 2음절 낱말 4·8·12개 = 묶음 1~3개(낱말 4 + 문장 1). 낱말이 4개 못 되는 칸은 뺀다.
- 낱말: 단어 DB(assets/data/words/vi_conv_words.json)의 2음절 낱말 — 회화에 나오는 것 먼저 — + 보충 목록(tools/tone_drill_extra_vi.json).
- 문장: 방언별로 R1 회화에서 3~9음절 줄 중 남·여 판 대사가 같고 음성 조각이 하나(`_0_c`)이며 받아쓰기 검사 0.9 이상인 것.
  그 wav 에서 기준 곡선(talkverse_pitch:contour 50)을 뽑는다. 음성은 새로 만들지 않는다 — 있는 조각(~/tts_work/vi_vbee, ~/tts_work/vin/wav)만 읽는다.
  북부는 회화가 적어 문장이 없는 묶음이 있다(sentence.north = null → 앱은 낱말까지만)."""
import collections, glob, json, os, re, subprocess, sys, unicodedata

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PITCH = os.path.join(ROOT, 'packages', 'talkverse_pitch')
WAV = {'south': os.path.expanduser('~/tts_work/vi_vbee08'),  # 2026-12-02 남부 새 목소리·속도 0.8 판
       'north': os.path.expanduser('~/tts_work/vin/wav')}
MARK = (('̀', 2), ('́', 3), ('̉', 4), ('̃', 5), ('̣', 6))
PER = 12
# 12세 이용가 — 술자리 낱말·줄은 연습 자료에 넣지 않는다
SKIP = {'cụng ly', 'cạn ly', 'chạm cốc', 'nhậu ốc'}
ADULT = re.compile(r'\b(bia|rượu|nhậu|say|cụng|bar|club)\b')
# 단어표·회화에 없는 음절의 독음(남부)
EXTRA_READ = {'ngôn': '응온', 'ngữ': '응으', 'điển': '디엔', 'lưỡng': '르엉', 'bỡ': '버', 'ngỡ': '응어', 'đẽ': '대', 'lẽo': '래오'}
PROPER = {'việt nam': 'Việt Nam', 'hàn quốc': 'Hàn Quốc', 'người mỹ': 'người Mỹ'}
P = '"\'“”().,!?…:;—-'


def tone(syl):
    d = unicodedata.normalize('NFD', syl)
    for ch, t in MARK:
        if ch in d:
            return t
    return 1


def core(w):
    return w.strip(P).lower()


def readings():
    """음절 → 한글 독음(남부). 절벽 단어표 + 남부 회화 독음."""
    D = {}
    for w in json.load(open(f'{ROOT}/assets/data/freq/freq_vi.json', encoding='utf-8'))['words']:
        if w.get('reading'):
            D[w['word']] = w['reading']
    c = collections.defaultdict(collections.Counter)
    for f in glob.glob(f'{ROOT}/assets/data/dialogues/south/R1/*/*.json'):
        for t in json.load(open(f, encoding='utf-8'))['turns']:
            x, y = t.get('tl', '').split(), t.get('rd', '').split()
            if x and len(x) == len(y):
                for u, v in zip(x, y):
                    if core(u) and v.strip(P):
                        c[core(u)][v.strip(P)] += 1
    for k, v in c.items():
        D[k] = v.most_common(1)[0][0]
    for k, v in EXTRA_READ.items():
        D.setdefault(k, v)
    return D


def words():
    D = readings()
    lem = collections.Counter()
    for f in glob.glob(f'{ROOT}/assets/data/dialogues/south/R1/*/*.json'):
        for t in json.load(open(f, encoding='utf-8'))['turns']:
            for l in (t.get('lemmas') or []):
                lem[l[1].lower()] += 1
    out, seen, miss = [], set(), []

    def add(w, rd, ko, src):
        w = unicodedata.normalize('NFC', w.lower().strip()); p = w.split()
        if w in seen or w in SKIP or len(p) != 2 or not ko or not all(re.match(r'^[^\W\d_]+$', x) for x in p):
            return
        if not rd or len(rd.split()) != 2:
            if not all(x in D for x in p):
                miss.append(w); return
            rd = ' '.join(D[x] for x in p)
        seen.add(w)
        out.append({'vi': PROPER.get(w, w), 'rd': rd, 'ko': ko, 't': [tone(p[0]), tone(p[1])], 'n': lem[w], 'src': src})

    # 사용자 2026-12-02 「성조연습 L0 L1 단어들로 구성, 필요하면 L2~L4 가져와도 됨」 — 절벽 낱말을 순위 차례로(L0·L1 먼저),
    # 그래도 4개가 안 되는 칸만 옛 단어 DB·보충 목록에서 채운다.
    import csv
    for x in csv.DictReader(open(f'{ROOT}/data/review/cliff_words_2888.csv', encoding='utf-8-sig')):
        if x['status'] == '학습':
            ko = x['ko'].split('·')[0].split('(')[0].strip() or x['ko']
            add(x['word'], x.get('reading', ''), ko, 0 if x['level'] in ('L0A', 'L0B', 'L1') else 1)
            if out and out[-1]['vi'].lower() == x['word'].lower():
                out[-1]['n'] = -int(x['rank'])
    for e in json.load(open(f'{ROOT}/assets/data/words/vi_conv_words.json', encoding='utf-8'))['entries']:
        add(e['word'], e.get('reading', ''), e.get('ko', ''), 2)
    for w, ko in json.load(open(f'{ROOT}/tools/tone_drill_extra_vi.json', encoding='utf-8'))['words']:
        add(w, '', ko, 3)
    return out, miss


def contour(wav):
    raw = subprocess.run(['ffmpeg', '-v', 'error', '-i', wav, '-f', 's16le', '-ar', '16000', '-ac', '1', '-'], capture_output=True).stdout
    r = subprocess.run(['dart', 'run', 'talkverse_pitch:contour', '50'], input=raw, capture_output=True, cwd=PITCH)
    s = r.stdout.decode().strip().splitlines()[-1] if r.stdout.strip() else 'null'
    try:
        return json.loads(s)
    except ValueError:
        return None


def candidates(dialect):
    """그 방언 R1 회화에서 본보기로 쓸 줄."""
    W = WAV[dialect]; Q = json.load(open(f'{W}/qa.json', encoding='utf-8')) if os.path.exists(f'{W}/qa.json') else None   # 검사 기록이 없는 폴더는 검사 없이 쓴다
    out = []
    for p in sorted(glob.glob(f'{ROOT}/assets/data/dialogues/{dialect}/R1/*/*.json')):
        e = json.load(open(p, encoding='utf-8')); ep = e['id']
        for t in e['turns']:
            tl = t.get('tl', ''); n = len(tl.split())
            if '{name}' in tl or '…' in tl or '...' in tl or '—' in tl or re.search(r'[0-9"“]', tl) or not 3 <= n <= 9:
                continue
            if t.get('tl_f') and t['tl_f'] != tl:
                continue
            if ADULT.search(tl.lower()):
                continue
            segs = glob.glob(f"{W}/{ep}/{t['num']:02d}_*.wav")
            if len(segs) != 1 or not segs[0].endswith('_0_c.wav'):
                continue
            if Q is not None and Q.get(f'{ep}/{os.path.basename(segs[0])}', {}).get('sim', 0) < 0.9:
                continue
            syl = [core(x) for x in tl.split()]
            out.append({'ep': ep, 'turn': t['num'], 'vi': tl, 'rd': t.get('rd', ''), 'ko': t.get('ko', ''), 'wav': segs[0], 'n': n,
                        'pairs': {f'{tone(a)}-{tone(b)}' for a, b in zip(syl, syl[1:])}, 'text': ' '.join(syl)})
    return out


def pick(cell, group, cands, used):
    """묶음 낱말이 든 줄 → 그 성조 조합이 이어 나오는 줄 → 아무 줄(짧은 것부터)."""
    order = sorted(cands, key=lambda c: c['n'])
    for test in (lambda c: any(w['vi'].lower() in c['text'] for w in group), lambda c: cell in c['pairs'], lambda c: True):
        for c in order:
            if (c['ep'], c['turn']) in used or not test(c):
                continue
            r = contour(c['wav'])
            if r and r.get('dur', 0) >= 0.5 and len(r.get('st', [])) == 50:
                used.add((c['ep'], c['turn']))
                return {'ep': c['ep'], 'turn': c['turn'], 'vi': c['vi'], 'rd': c['rd'], 'ko': c['ko'], 'ref': {'dur': r['dur'], 'st': r['st']}}
            used.add((c['ep'], c['turn']))   # 곡선이 안 나오는 조각은 다시 보지 않는다
    return None


def phrases():
    """자주 쓰는 짧은 문장 첫 100개(사용자 2026-11-25 「짧은 문장 100개는 성조연습에도 넣어」) — 자기 호칭별로(addr/vi_l0_<키>.json), 길이별 묶음, 묶음마다 문장 4개.
    본보기 음성이 없어 낱말처럼 음절별 목표 곡선과 견준다. 호칭별 자료는 tools/build_l0_addr_vi.py 가 먼저 만든다."""
    out = {'south': {}, 'north': {}}
    for f in sorted(glob.glob(f'{ROOT}/assets/data/sentences/addr/vi_l0_*.json')):
        key = os.path.basename(f)[len('vi_l0_'):-len('.json')]
        dialect = 'north' if key.startswith('north_') else 'south'
        key = key[len('north_'):] if dialect == 'north' else key
        by = collections.defaultdict(list)
        for x in json.load(open(f, encoding='utf-8'))['sets'][0]['sentences']:
            syl = [core(w) for w in x['vi'].split()]
            n = 2 if len(syl) < 2 else 5 if len(syl) > 5 else len(syl)   # 1음절은 2음절 묶음에, 6음절은 5음절 묶음에
            by[n].append({'vi': x['vi'], 'rd': x['rd'], 'ko': x['ko'], 't': [tone(w) for w in syl]})
        sets = []
        for n in sorted(by):
            g = by[n]; rounds = [g[j:j + 4] for j in range(0, len(g), 4)]
            if len(rounds) > 1 and len(rounds[-1]) < 2:   # 하나만 남으면 앞 묶음에 붙인다
                last = rounds.pop(); rounds[-1] = rounds[-1] + last
            sets.append({'title': f'{n}음절 문장' if n < 5 else '5–6음절 문장', 'rounds': [{'words': r} for r in rounds]})
        out[dialect][key] = sets
    return out


# 세 음절 연습(사용자 2026-12-03 「성조연습에 3음절 연습도」) — 자주 쓰는 세 음절 덩어리, 앞 음절 성조별 8개(묶음 2개). 남·북 어디서나 쓰는 말만.
TRI = """bao nhiêu tiền|얼마예요
không có gì|천만에요
cà phê sữa|연유 커피
đi làm về|일 마치고 오다
ăn cơm chưa|밥 먹었어?
ra sân bay|공항에 가다
ba mươi phút|삼십 분
đi du lịch|여행 가다
nhà vệ sinh|화장실
người Hàn Quốc|한국 사람
người Việt Nam|베트남 사람
bình thường thôi|그냥 그래
mười lăm phút|십오 분
bàn bên kia|저쪽 테이블
rồi tính sau|나중에 생각하자
về nhà thôi|집에 가자
nói tiếng Việt|베트남어를 하다
cái này ngon|이거 맛있다
sáng mai gặp|내일 아침에 봐
bánh mì thịt|고기 반미
khách sạn này|이 호텔
tính tiền đi|계산해 주세요
chúc ngủ ngon|잘 자
số điện thoại|전화번호
cảm ơn nhiều|정말 고마워
phở bò tái|살짝 익힌 소고기 쌀국수
hỏi một chút|좀 물어볼게요
để xem sao|어디 보자
chỉ đường giúp|길 좀 알려 줘
ở gần đây|이 근처에
cả ngày nay|오늘 하루 종일
thử một lần|한번 해 보다
cũng được thôi|그래도 돼
đã ăn rồi|이미 먹었어
sẽ quay lại|다시 올게
mỗi buổi sáng|매일 아침
sữa đậu nành|두유
vẫn còn sớm|아직 일러
dễ thương quá|너무 귀엽다
nghĩ lại đi|다시 생각해 봐
một chút thôi|조금만
đẹp quá đi|너무 예쁘다
được không ạ|될까요?
chợ Bến Thành|벤탄 시장
hẹn gặp lại|또 만나
bạn tên gì|이름이 뭐야?
mệt quá rồi|너무 피곤해
một cái nữa|하나 더"""
TRI_READ = {'bến': '벤', 'thành': '탄', 'nành': '난', 'lịch': '릭', 'tái': '따이', 'vệ': '베'}


def tri(D):
    by = collections.defaultdict(list); miss = []
    for line in TRI.split('\n'):
        vi, ko = line.split('|'); syl = [core(w) for w in vi.split()]
        rd = [D.get(x) or TRI_READ.get(x) for x in syl]
        if None in rd:
            miss.append(vi); continue
        by[tone(syl[0])].append({'vi': vi, 'rd': ' '.join(rd), 'ko': ko, 't': [tone(x) for x in syl]})
    if miss:
        sys.exit('세 음절 독음 없음: ' + ', '.join(miss))
    return [{'first': t, 'rounds': [{'words': by[t][j:j + 4]} for j in range(0, len(by[t]), 4)]} for t in sorted(by)]


def main():
    ws, miss = words()
    cells = collections.defaultdict(list)
    for w in sorted(ws, key=lambda w: (w['src'], -w['n'])):   # 단어 DB 먼저, 회화에 자주 나오는 것 먼저
        cells[f"{w['t'][0]}-{w['t'][1]}"].append(w)
    cands = {d: candidates(d) for d in WAV}
    used = {d: set() for d in WAV}
    combos, skipped = [], []
    for k in [f'{a}-{b}' for a in range(1, 7) for b in range(1, 7)]:
        g = cells[k][:PER]; g = g[:len(g) // 4 * 4]
        if not g:
            skipped.append(f'{k}({len(cells[k])})'); continue
        rounds = []
        for j in range(0, len(g), 4):
            grp = g[j:j + 4]
            rounds.append({'words': [{x: w[x] for x in ('vi', 'rd', 'ko', 't')} for w in grp],
                           'sentence': {d: pick(k, grp, cands[d], used[d]) for d in WAV}})
        combos.append({'cell': k, 'rounds': rounds})
    out = {'_meta': '성조연습 자료 — tools/build_tone_drill_vi.py 가 만든다(손으로 고치지 말 것)', 'phrases': phrases(), 'tri': tri(readings()), 'combos': combos}
    json.dump(out, open(f'{ROOT}/assets/data/tone_drill.json', 'w', encoding='utf-8'), ensure_ascii=False, separators=(',', ':'))
    nr = sum(len(c['rounds']) for c in combos)
    print('낱말', len(ws), '독음 없어 뺌', miss, '| 조합', len(combos), '묶음', nr, '뺀 칸', skipped)
    for d in WAV:
        print(d, '문장 후보', len(cands[d]), '붙인 묶음', sum(1 for c in combos for r in c['rounds'] if r['sentence'][d]))
    for c in combos:
        print(c['cell'], ' / '.join(' · '.join(w['vi'] for w in r['words']) + ' | ' + ((r['sentence']['south'] or {}).get('vi', '-')) for r in c['rounds']))


if __name__ == '__main__':
    main()
