#!/usr/bin/python3
"""(일본어앱 grok_scene_batch.py 를 베트남어판으로, 2026-11-03) 회화 장면 컷(만화 1컷, A·B 한 쌍 = 1컷, 글자·말풍선 없음)을 Grok UXUI 방에 편마다 4장씩 요청하고,
받은 그림을 1168×784 로 맞춰 그림 저장소 sparse 클론(~/talkverse/vi-art)의 talkverse_art/scene/vi/<편id>/cut<N>.jpg 에 둔다.
  /usr/bin/python3 tools/grok_scene_batch.py <편id|편.json> ... [--push] [--tab project/832d5dbe]
16턴 편은 8컷 = 요청 2번. 이미 컷 파일이 있으면 건너뛴다. 사용자 지시 2026-11-03 "대화 컷그림도 요청해"."""
import base64, glob, json, os, re, subprocess, sys, time
sys.path.insert(0, '/Users/talkverse/Hanja/tools'); import grok_cdp as g
g.BASE = 'http://127.0.0.1:' + os.environ.get('GROK_CDP_PORT', '9226')
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ART = os.path.expanduser('~/talkverse/vi-art')
SHEET = '/tmp/grok_att/vi/char_vi_03_sheet.jpg'  # M4 경로(scp macmini4:/tmp/grok_att/) — 주인공 시트
TONE = '/tmp/grok_att/vi/cast_vi_01_sheet.jpg'  # 조연 6명 시트
# Grok 은 M4 Chrome(2026-11-03 사용자 지시, ~/talkverse/GROK_M4_LOGIN.md) — 첨부는 브라우저가 있는 M4 경로여야 한다(scp macmini4:/tmp/grok_att/)
if os.environ.get('GROK_ATT_DIR'):
    SHEET = os.path.join(os.environ['GROK_ATT_DIR'], 'char_vi_03_sheet.jpg'); TONE = os.path.join(os.environ['GROK_ATT_DIR'], 'cast_vi_01_sheet.jpg')
a = sys.argv[1:]
tab = a[a.index('--tab') + 1] if '--tab' in a else 'project/ea655da2'
push = '--push' in a
fetch_only = '--fetch-only' in a  # 이미 보낸 요청의 그림만 현재 대화에서 받는다(보내지 않음)
ids = [x for x in a if not x.startswith('--') and x != tab]
CAST = {'{name}': '첨부 1 오른쪽 남자 주인공(베이지 셔츠·갈색 바지, 한국인 학습자 역)',
        'em(카페 점원)': '첨부 2 위 줄 오른쪽 카페 점원(갈색 앞치마)', 'cô(시장 과일가게 아주머니)': '첨부 2 위 줄 왼쪽 시장 아주머니(논라·앞치마)',
        'chú(그랩 기사)': '첨부 2 위 줄 가운데 그랩 기사 아저씨(초록 재킷·헬멧)', 'chị(회사 선배)': '첨부 2 아래 줄 왼쪽 회사 선배(하늘색 블라우스·사원증)', 'chị(회사 직원)': '첨부 2 아래 줄 왼쪽 회사 선배(하늘색 블라우스·사원증)',
        'bà(집주인 할머니)': '첨부 2 아래 줄 가운데 할머니(보라색 áo bà ba)', 'bạn(학교 친구)': '첨부 2 아래 줄 오른쪽 학교 친구(포니테일·후드티)',
        'em(여자 주인공)': '첨부 1 여자 주인공(긴 흑발, 아오자이 또는 운동복)'}

# 여자 학습자판(2026-11-04, 일본어앱 전달 사용자 지시) — 결과는 <편id>_f/ 폴더, 앱은 프로필 성별이 여자면 이쪽을 먼저 쓴다.
# 옷·머리색을 정확히 고정(흔들림 방지). 시트 = 첨부 3(learner_f_vi_01_sheet.jpg, 사용자 확정 뒤).
FEMALE = '--female' in a
FSHEET = os.path.join(os.path.dirname(SHEET), 'learner_f_vi_01_sheet.jpg')
if FEMALE:
    CAST['{name}'] = ('첨부 3 여자 학습자(한국인 20대 여행객 — 검은 단발 보브·앞머리 없음, 민트색 반팔 린넨 셔츠, 베이지 와이드 바지, 흰 운동화, '
                      '갈색 가죽 크로스백 — 다른 색·다른 머리 금지) — 남자 학습자 대신 이 여자 학습자로')

# 연애편 여자판(2026-11-04 사용자 결정 "B 를 남자 캐릭터로") — B = 남자 주인공 시트(첨부 4, hero_m_vi_01_sheet.jpg 사용자 확정)
HSHEET = os.path.join(os.path.dirname(SHEET), 'hero_m_vi_01_sheet.jpg')
CAST['anh(남자 주인공)'] = ('첨부 4 남자 주인공(호찌민 20대 중반 — 옆으로 넘긴 살짝 긴 흑발, 구릿빛 피부, 흰 반팔 린넨 셔츠 소매 걷음, 남색 치노 바지, '
                         '갈색 로퍼, 가죽 손목시계 — 첨부 1 의 남자와 다른 사람)')


def who(name):
    if name in CAST: return CAST[name]
    return f'{name}(시트에 없는 조연 — 역할에 맞는 차림의 호찌민 사람, 같은 점토 톤, 실존 인물 닮지 않게)'

def find(eid):
    if eid.endswith('.json'): return eid
    fs = glob.glob(os.path.join(ROOT, f'assets/data/dialogues/*/R*/*/{eid}.json'))
    return fs[0] if fs else None

def hero(ep):
    return FEMALE and 'speakers_f' in ep


def prompt(ep, cuts, part):
    sp = ep['speakers_f'] if hero(ep) else ep['speakers']
    lines = []
    for n, pair in cuts:
        ds = ' / '.join(f"{t['speaker']}「{t.get('tl_f', t['tl']) if FEMALE else t['tl']}」({t.get('ko_f', t['ko']) if FEMALE else t['ko']})" for t in pair)
        lines.append(f'컷{n}: {ds}')
    cast = ', '.join(f'{k} = {who(v)}' for k, v in sp.items())
    return (f"[SC-{ep['id']}{'-F' if FEMALE else ''}-{part}] **이미지 {len(cuts)}장을 생성해 주세요**(글 설명 없이 그림만, 컷마다 한 장씩 따로 {len(cuts)}장). 베트남어 학습 앱 회화의 장면 컷입니다.\n"
            f"첨부 1 = 주인공 시트(여자·남자), 첨부 2 = 조연 6명 시트{', 첨부 3 = 여자 학습자 시트' if FEMALE else ''}{', 첨부 4 = 남자 주인공 시트' if hero(ep) else ''} — 이 인물들의 얼굴·눈·머리·옷을 그대로.\n"
            f"톤: 부드러운 펠트·점토 인형, 파스텔·크림 배경, 둥근 얼굴, 따뜻한 조명, 호찌민의 실제 동네 느낌. 3:2 가로. "
            f"**그림 안에 글자·말풍선·간판 글씨·로고 없음**(말풍선은 앱이 얹습니다) — 간판·수레·표지판은 무늬만, 어떤 문자·숫자도 쓰지 말 것. 실존 인물·브랜드 금지.\n"
            f"장면: {ep.get('scene_f', ep['scene']) if FEMALE else ep['scene']}\n등장: {cast}\n"
            f"각 컷은 아래 두 대사가 오가는 순간의 표정·동작·장소를 한 장으로(대사는 그리지 말고 상황만):\n" + '\n'.join(lines) +
            f"\n지금 바로 이미지 {len(cuts)}장을 생성하세요.")

def imgs_ready(c, want):
    srcs = c.ev("(()=>{const r=[...document.querySelectorAll('.response-content-markdown')];const e=r[r.length-1];if(!e)return [];return [...e.closest('[class*=message],[class*=response]')?.querySelectorAll('img')||e.querySelectorAll('img')].map(i=>i.src)})()") or []
    busy = c.ev("!![...document.querySelectorAll('button')].find(e=>(e.getAttribute('aria-label')||'')==='응답 중지')")
    real = [s for s in srcs if s.startswith('http') and 'assets.grok.com' in s]
    data = [s for s in srcs if s.startswith('data:')]
    return real, (busy or data)

def last_imgs(c):
    # 마지막 답 근처의 생성 그림(assets.grok.com) — 답 요소 밖 갤러리에 붙는 경우가 있어 문서 전체에서 마지막 것들을 본다
    # 첨부 썸네일(64px 안팎)은 빼고, 생성 그림(가로 300px 이상)만
    return c.ev("[...document.querySelectorAll('img')].filter(i=>i.src.includes('assets.grok.com')&&i.naturalWidth>=300).map(i=>i.src)") or []

def fetch_b64(c, url):
    js = ("fetch(%s,{credentials:'include'}).then(r=>r.blob()).then(b=>new Promise(ok=>{const f=new FileReader();f.onload=()=>ok(f.result);f.readAsDataURL(b)}))" % json.dumps(url))
    d = c.ev(js)
    return base64.b64decode(d.split(',', 1)[1]) if isinstance(d, str) and d.startswith('data:') else None

def fit(src, dst):
    # 3:2 로 가운데 자르고 1168×784
    w = int(subprocess.run(['sips', '-g', 'pixelWidth', src], capture_output=True, text=True).stdout.split()[-1])
    h = int(subprocess.run(['sips', '-g', 'pixelHeight', src], capture_output=True, text=True).stdout.split()[-1])
    if w / h > 1.5: cw, ch = int(h * 1.5), h
    else: cw, ch = w, int(w / 1.5)
    subprocess.run(['sips', '-s', 'format', 'jpeg', '-s', 'formatOptions', '88', '--cropToHeightWidth', str(ch), str(cw), src, '--out', dst], capture_output=True)
    subprocess.run(['sips', '-z', '784', '1168', dst], capture_output=True)

def do(eid):
    path = find(eid)
    if not path: print('편 없음', eid); return False
    ep = json.load(open(path, encoding='utf-8'))
    turns = ep['turns']
    cuts = [((i // 2) + 1, turns[i:i + 2]) for i in range(0, len(turns), 2)]
    out = os.path.join(ART, 'talkverse_art/scene/vi', ep['id'] + ('_f' if FEMALE else ''))
    os.makedirs(out, exist_ok=True)
    for part, k in enumerate(range(0, len(cuts), 4), 1):
        chunk = cuts[k:k + 4]
        if all(os.path.exists(os.path.join(out, f'cut{n}.jpg')) for n, _ in chunk):
            print('SKIP', ep['id'], part, flush=True); continue
        pf = os.path.join(ROOT, 'data/review/dialogues', f"{ep['id']}_scene{part}_prompt.md")
        open(pf, 'w', encoding='utf-8').write(prompt(ep, chunk, part))
        c = g.CDP(g.tab(tab)); c.call('Page.bringToFront')
        before = set() if fetch_only else set(last_imgs(c))
        if fetch_only:
            last = 'OK'
        else:
          # 그림은 새 대화에서만 안정적으로 나온다(2026-11-03: 긴 대화에서 그림 없이 "완료"만 답함) → 요청마다 프로젝트 첫 화면으로
          c.call('Page.navigate', url='https://grok.com/' + tab.split('?')[0] if tab.startswith('project/') and len(tab) > 20 else 'https://grok.com/project/ea655da2-d58a-4d8b-a1c5-e7890da9d116'); time.sleep(8)
          r = subprocess.run(['/usr/bin/python3', os.path.join(ROOT, 'tools/grok_send.py'), pf, pf.replace('_prompt.md', '_answer.md'),
                            '--tab', tab, '--wait', '90', '--attach', f'{SHEET},{TONE}' + (f',{FSHEET}' if FEMALE else '') + (f',{HSHEET}' if hero(ep) else '')], capture_output=True, text=True)
          last = (r.stdout.strip().splitlines() or [''])[-1]
        if last.startswith('LIMIT'):
            print('LIMIT', ep['id'], last, flush=True); return False
        new = []
        idle = 0
        for _ in range(80):  # 그림은 글보다 늦게 온다 — 새 assets 그림이 컷 수만큼 될 때까지(최대 20분)
            c = g.CDP(g.tab(tab))
            cur = [s for s in last_imgs(c) if s not in before]
            seen = []
            for s in cur:
                if s not in seen: seen.append(s)
            busy = c.ev("!![...document.querySelectorAll('button')].find(e=>(e.getAttribute('aria-label')||'')==='응답 중지')") or \
                   c.ev("[...document.querySelectorAll('img')].some(i=>i.src.startsWith('data:image')&&i.naturalWidth>200)")
            new = seen
            if len(new) >= len(chunk) and not busy: break
            # 답이 끝났는데 그림이 1분 넘게 0장이면 그림 없이 끝난 것(2026-11-03 여러 번) → 빨리 실패하고 새 대화로 재시도
            idle = (idle + 1) if (not busy and not new) else 0
            if idle >= 5: break
            time.sleep(15)
        print(ep['id'], part, 'imgs', len(new), flush=True)
        if len(new) < len(chunk):
            print('FAIL', ep['id'], part, '그림 수 부족', len(new), flush=True); return False
        for (n, _), url in zip(chunk, new[:len(chunk)]):
            b = fetch_b64(c, url)
            if not b: print('FAIL 받기', url[:80]); return False
            tmp = os.path.join(out, f'.raw{n}')
            open(tmp, 'wb').write(b)
            fit(tmp, os.path.join(out, f'cut{n}.jpg')); os.remove(tmp)
        print('OK', ep['id'], part, [n for n, _ in chunk], flush=True)
    return True

def git_push(msg):
    subprocess.run(['git', '-C', ART, 'add', 'talkverse_art/scene/vi'], check=True)
    if subprocess.run(['git', '-C', ART, 'diff', '--cached', '--quiet']).returncode == 0: return
    subprocess.run(['git', '-C', ART, 'commit', '-q', '-m', msg], check=True)
    for _ in range(4):  # 다른 세션이 같은 저장소에 자주 푸시한다 — 밀리면 다시 받고 재시도
        subprocess.run(['git', '-C', ART, 'pull', '-q', '--rebase'])
        if subprocess.run(['git', '-C', ART, 'push', '-q']).returncode == 0: break
        time.sleep(5)
    print('PUSHED', msg, flush=True)

done, failed = [], []
for eid in ids:
    ok = do(eid) or do(eid)  # 그림이 안 오면 새 대화로 한 번 더(2026-11-03 r1_culture_b5: 그림 대신 다른 경로로 1장만 옴)
    if ok: done.append(eid)
    else:
        failed.append(eid); print('SKIPFAIL', eid, flush=True)
        if open(os.path.join(ROOT, 'data/review/dialogues/scene_batch.log')).read().count('LIMIT'): break
        if len(failed) >= 5 and not done[-3:]: print('STOP 연속 실패', flush=True); break
        continue
    if push and len(done) % 5 == 0: git_push(f'scene/vi: {", ".join(done[-5:])}')
if push and done: git_push(f'scene/vi: {", ".join(done[-(len(done) % 5 or 5):])}')
print('DONE', len(done), 'FAILED', ' '.join(failed), flush=True)
