#!/usr/bin/python3
"""Grok 에 그림 1장을 요청해 받는다(새 대화에서). 사용자 2026-11-26 예외 허용: 지역 선택 화면 그림 2장만.
  /usr/bin/python3 tools/grok_image_vi.py <프롬프트> <저장.jpg>
마지막 줄: OK <저장> | LIMIT … | FAIL …"""
import base64, json, os, subprocess, sys, time, urllib.request
sys.path.insert(0, '/Users/talkverse/Hanja/tools'); import grok_cdp as g
PORT = os.environ.get('GROK_CDP_PORT', '9226'); g.PORT = PORT; g.BASE = 'http://127.0.0.1:' + PORT
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
src, dst = sys.argv[1], sys.argv[2]
IMGS = "[...document.querySelectorAll('img')].filter(i=>i.src.includes('assets.grok.com')&&i.src.includes('/generated/')&&i.naturalWidth>=300).map(i=>i.src)"
t = [x for x in g.tabs() if 'grok.com' in x['url']]
if not t:
    urllib.request.urlopen(urllib.request.Request(g.BASE + '/json/new?https://grok.com/', method='PUT')); time.sleep(8)
c = g.CDP(g.tab('grok.com')); c.call('Page.navigate', url='https://grok.com/'); time.sleep(8)
r = subprocess.run(['/usr/bin/python3', os.path.join(ROOT, 'tools/grok_send.py'), src, dst + '.answer.md', '--tab', 'grok.com', '--wait', '120'], capture_output=True, text=True)
last = (r.stdout.strip().splitlines() or [r.stderr.strip()[-200:]])[-1]
print(last, flush=True)
if last.startswith(('LIMIT', 'NOINPUT')): sys.exit(1)
new, idle = [], 0
for _ in range(60):
    c = g.CDP(g.tab('grok.com'))
    new = list(dict.fromkeys(c.ev(IMGS) or []))
    busy = c.ev("!![...document.querySelectorAll('button')].find(e=>(e.getAttribute('aria-label')||'')==='응답 중지')") or c.ev("[...document.querySelectorAll('img')].some(i=>i.src.startsWith('data:image')&&i.naturalWidth>200)")
    if new and not busy: break
    idle = idle + 1 if not busy else 0
    if idle >= 6: break
    time.sleep(15)
if not new: print('FAIL 그림 없음'); sys.exit(1)
for k, u in enumerate(new):
    d = c.ev("fetch(%s,{credentials:'include'}).then(r=>r.blob()).then(b=>new Promise(ok=>{const f=new FileReader();f.onload=()=>ok(f.result);f.readAsDataURL(b)}))" % json.dumps(u))
    if not (isinstance(d, str) and d.startswith('data:')): continue
    out = dst if k == 0 else dst.replace('.jpg', f'_{k + 1}.jpg')
    open(out + '.raw', 'wb').write(base64.b64decode(d.split(',', 1)[1]))
    subprocess.run(['sips', '-s', 'format', 'jpeg', '-s', 'formatOptions', '90', out + '.raw', '--out', out], capture_output=True); os.remove(out + '.raw')
print('OK', dst, len(new))
