#!/usr/bin/env python3
"""아직 Gemini 가 보지 않은 글의 검수 프롬프트를 만들고 목록(gemini_batch 형식)을 쓴다(2026-11-29, 사용자 「제미나이 검수 … 매일 알아서 진행해줘」).
  python3 tools/gemini_daily_vi.py [목록=~/tts_work/vi/gemini_daily.tsv]   답이 이미 있는 건은 뺀다.
차례: ① 언어감각 10급 ② 예전 R1 문장 99 ③ 문장 카드 200(주제별) ④ 자주 쓰는 문장 북부판 ⑤ 여자판을 안 본 회화 편.
프롬프트·답 = data/review/daily/<코드>.prompt.txt · <코드>.gemini.md  (답은 ①~⑤ 항목이 있어야 저장된다 — gemini_send.py)"""
import glob, json, os, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import vi_dialogue as V
R = str(V.ROOT); D = f'{R}/data/review/daily'; DD = f'{R}/data/review/dialogues'
os.makedirs(D, exist_ok=True)
out = sys.argv[1] if len(sys.argv) > 1 else os.path.expanduser('~/tts_work/vi/gemini_daily.tsv')
MARK = re.compile(r'\{([^|{}]*)\|\d+\}')
plain = lambda s: MARK.sub(r'\1', s)

HEAD = '''[{code}] 아래는 한국인 학습자용 베트남어 학습 자료입니다({kind}). 기준 말투는 **{dialect}**입니다.
당신은 {who} 원어민 검수자입니다. **문장을 고쳐 쓰지 말고 지적만** 해 주세요. 항목마다 개수를 먼저 쓰고, 해당 줄 번호와 이유를 짧게(고친 형태는 한 가지만 제안):
① {other} 표현(종결사·어휘)이 섞인 줄 — 개수·줄·바꿀 형태.
② 원어민이 실제로 이렇게 말하지 않는 줄(문법 오류·교과서체·번역투·어색한 어순) — 개수·줄·이유.
③ 호칭(anh/em/chị/cô/chú/con/tui/tôi…)과 dạ/ạ 사용이 상황에 맞지 않는 줄 — 개수·줄·이유.
④ 한국어 번역이 뜻·어감과 어긋나는 줄 — 개수·줄·이유.
⑤ 외국인이 그대로 쓰면 무례하거나 오해를 살 줄 — 개수·줄·이유.
없으면 "0개". 답은 한국어로, 간결하게.
{extra}
{lines}
'''
S = dict(dialect='호찌민(남부) 구어', who='남부 베트남어', other='북부색')
N = dict(dialect='하노이(북부) 구어', who='북부 베트남어', other='남부색')
jobs = []


def job(code, kind, lines, reg=S, extra=''):
    p, a = f'{D}/{code}.prompt.txt', f'{D}/{code}.gemini.md'
    body = '\n'.join(f'{i + 1} {l}' for i, l in enumerate(lines))
    open(p, 'w', encoding='utf-8').write(HEAD.format(code=code, kind=kind, lines=body, extra=extra, **reg))
    jobs.append((p, a))


# ① 언어감각 10급 — 대화 10줄 + 한눈에 문장
for lv in json.load(open(f'{R}/assets/data/grammar/sense_course.json', encoding='utf-8'))['levels']:
    ls = []
    for le in lv.get('lessons', []):
        for s in le.get('sentences', []):
            ls.append(f"{s.get('who', '')}: {plain(s['tl'])} / {plain(s['ko'])}")
        for pt in le.get('points', []):
            for s in pt.get('sentences', []):
                ls.append(f"(예문) {plain(s['tl'])} / {plain(s['ko'])}")
    if ls:
        # 급 순서·내용이 바뀌면(11-29 S1~S10 재배치) 번호 대신 내용 지문으로 묶는다 — 같은 줄의 옛 답이 있으면 그대로 쓴다
        import hashlib, glob as _g
        body = '\n'.join(f'{i + 1} {l}' for i, l in enumerate(ls))
        code = 'sense_' + hashlib.sha1(body.encode()).hexdigest()[:8]
        if not os.path.exists(f'{D}/{code}.gemini.md'):
            for op in _g.glob(f'{D}/sense_L*.prompt.txt'):
                if body in open(op, encoding='utf-8').read() and os.path.exists(op.replace('.prompt.txt', '.gemini.md')):
                    open(f'{D}/{code}.gemini.md', 'w', encoding='utf-8').write(open(op.replace('.prompt.txt', '.gemini.md'), encoding='utf-8').read())
                    break
        job(code, f"문법 감각 과정 「{lv['title']}」 — 앞쪽은 두 사람의 짧은 대화, (예문) 은 따로 떨어진 문장",
            ls, extra='한국어 뜻은 일부러 베트남어 어순을 따라 적은 직역입니다 — ④ 는 뜻이 틀린 경우만 지적해 주세요.')

# ② 예전 R1 문장
ss = json.load(open(f'{R}/assets/data/sentences/vi_r1_sentences.json', encoding='utf-8'))['sentences']
for k in range(0, len(ss), 50):
    job(f'r1sent_{k // 50 + 1}', '기초 문장 모음(문장마다 따로)', [f"{s['vi']} / {s['ko']}" for s in ss[k:k + 50]])

# ③ 문장 카드
cards = json.load(open(f'{R}/assets/data/sentences/vi_scene_cards.json', encoding='utf-8'))['cards']
for cat in dict.fromkeys(c['cat'] for c in cards):
    job(f'cards_{cat}', f'상황별 문장 카드(주제 {cat}, 문장마다 따로)', [f"{c['vi']} / {c['ko']}" for c in cards if c['cat'] == cat])

# ④ 자주 쓰는 문장 북부판(나 tôi)
nt = json.load(open(f'{R}/assets/data/sentences/addr/vi_l0_north_toi.json', encoding='utf-8'))
for st in nt['sets']:
    x = st['sentences']
    for k in range(0, len(x), 50):
        job(f"l0north_{st['id']}_{k // 50 + 1}", '여행자가 자주 쓰는 짧은 문장(문장마다 따로, 말하는 사람은 tôi)', [f"{s['vi']} / {s['ko']}" for s in x[k:k + 50]], reg=N)

# ⑤ 여자판이 있는데 검수 답에 여자판 지적 흔적이 없는 남부 회화 편
for f in sorted(glob.glob(f'{R}/assets/data/dialogues/south/R1/**/*.json', recursive=True)):
    e = V.load(f)
    if not any(t.get('tl_f') for t in e['turns']):
        continue
    seen = os.path.exists(f"{DD}/{e['id']}_f_gemini.md")
    g = f"{DD}/{e['id']}_gemini.md"
    if not seen and os.path.exists(g):
        seen = '여자' in open(g, encoding='utf-8').read() or '여 ' in open(g, encoding='utf-8').read()
    if seen:
        continue
    p, a = f"{D}/f_{e['id']}.prompt.txt", f"{D}/f_{e['id']}.gemini.md"
    open(p, 'w', encoding='utf-8').write(V.prompt(e, 'review_gemini_vi.md'))
    jobs.append((p, a))

left = [j for j in jobs if not os.path.exists(j[1])]
open(out, 'w', encoding='utf-8').write(''.join(f'{p}\t{a}\n' for p, a in left))
print('전체', len(jobs), '남은', len(left), '→', out)
