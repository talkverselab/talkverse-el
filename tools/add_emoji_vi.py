#!/usr/bin/env python3
"""문장 끝 어조사가 있는 턴에 감정에 맞는 이모지를 넣는다(사용자 지시 2026-11-07, 기존 회화 포함).
턴 칸 `emoji`(남자판)·`emoji_f`(여자판이 다를 때, 어조사가 없으면 빈 값). 대사 본문에는 넣지 않아 독음·레마·음성이 그대로다.
감정은 turn 의 `emotion`·`segs` 또는 data/tts/plan/<편id>.json 의 마지막 감정. 감정이 없는 편은 건너뛴다.
  python3 tools/add_emoji_vi.py   — make_female_vi.py 뒤에 돌린다."""
import glob, hashlib, json, re
from pathlib import Path
R = Path(__file__).resolve().parent.parent
PART = set('nha nhen nghen nè hông hả á à ạ ha hen nhé nhỉ thế vậy đấy đó ấy cơ này mà chứ ư ghê'.split())
EMOJI = {'neutral': ['🙂'], 'polite': ['😊', '🙏'], 'stiff': ['😬'], 'cheerful': ['😄', '😊'], 'amused': ['😆', '😂'], 'teasing': ['😏', '😜'], 'excited': ['🤩', '😆'],
         'surprised': ['😮', '😲'], 'shout': ['😱'], 'tsukkomi': ['🙄', '😅'], 'annoyed': ['😒', '😤'], 'sad': ['😢'], 'worried': ['😟'], 'flustered': ['😳', '😅'], 'shy': ['☺️', '😳'], 'gentle': ['🥰', '😌']}


def has_particle(tl):
    w = [x for x in re.split(r'[^\w]+', tl.lower(), flags=re.U) if x]
    return bool(w) and w[-1] in PART


def pick(emo, key):
    c = EMOJI[emo]
    return c[int(hashlib.sha1(key.encode()).hexdigest(), 16) % len(c)]


n = t_n = 0
for f in sorted(glob.glob(str(R / 'assets/data/dialogues/*/R1/*/*.json'))):
    src = open(f, encoding='utf-8').read(); d = json.loads(src); pf = R / f"data/tts/plan/{d['id']}.json"
    plan = json.load(open(pf, encoding='utf-8'))['turns'] if pf.exists() else {}
    for t in d['turns']:
        s = t.get('segs'); e = s[-1][0] if s else t.get('emotion') or (plan.get(str(t['num'])) or [None])[-1]
        t.pop('emoji', None); t.pop('emoji_f', None)
        if not e:
            continue
        key = f"{d['id']}:{t['num']}"; m = pick(e, key) if has_particle(t['tl']) else ''
        w = pick(e, key) if has_particle(t.get('tl_f') or t['tl']) else ''
        if m:
            t['emoji'] = m; t_n += 1
        if w != m:
            t['emoji_f'] = w
    out = json.dumps(d, ensure_ascii=False, indent=1) + '\n'
    if out != src:
        open(f, 'w', encoding='utf-8').write(out); n += 1
print('바뀐 편', n, '이모지 턴', t_n)
