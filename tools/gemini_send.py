#!/usr/bin/python3
"""Gemini(M4 Chrome, GEMINI_CDP_PORT 기본 9226 — ssh -L 터널)에 프롬프트 파일을 보내고 답을 저장한다(2026-11-03).
  /usr/bin/python3 tools/gemini_send.py <프롬프트> <저장> [--new]   --new = 새 채팅에서
마지막 줄: OK <저장> | TIMEOUT | NOINPUT | BADMODEL <모델> | REFUSED <답 앞부분>
모델은 Pro 여야 한다(2026-11-06: 기본 Flash-Lite 는 "저는 언어 모델일 뿐" 거절·끊긴 답이 많았다 — 화면 왼쪽 아래 선택기에서 3.1 Pro). 저장 파일 첫 줄에 모델을 남긴다."""
import os, sys, time
sys.path.insert(0, '/Users/talkverse/Hanja/tools'); import grok_cdp as g
g.BASE = 'http://127.0.0.1:' + os.environ.get('GEMINI_CDP_PORT', '9226')
src, dst = sys.argv[1], sys.argv[2]
c = g.CDP(g.tab('gemini.google.com')); c.call('Page.bringToFront')
if '--new' in sys.argv:
    c.call('Page.navigate', url='https://gemini.google.com/app'); time.sleep(6)
ANS = "[...document.querySelectorAll('model-response')].map(e=>e.innerText)"
model = (c.ev("[...document.querySelectorAll('button')].map(b=>b.innerText.trim()).filter(t=>/Flash|Pro|Argon/.test(t))[0]||''") or '').strip()
if 'Lite' in model or not model: print('BADMODEL', model); sys.exit(3)

box = "document.querySelector('rich-textarea .ql-editor, div[contenteditable=true]')"
if c.ev(box) is None: print('NOINPUT'); sys.exit(2)
c.ev(box + ".focus()")
c.call('Input.insertText', text=open(src, encoding='utf-8').read().strip()); time.sleep(1)
c.ev("(()=>{const b=document.querySelector('button.send-button, button[aria-label*=\"보내기\"], button[aria-label*=\"Send\"]');if(b)b.click()})()")
last, stable = '', 0
for k in range(60):  # Gemini 가 답을 아예 안 만드는 때가 있어(질문만 남음) 오래 기다리지 않고 다시 보낸다
    time.sleep(5)
    # 답이 화면에 안 그려지는 경우가 있어(2026-11-03) 새로 고친다. 단 채팅 주소가 생긴 뒤에만 —
    # Pro 는 첫 답까지 75초쯤 걸리고 그동안 주소가 /app 이라, 그때 고치면 채팅이 통째로 사라진다(2026-11-06).
    if k and k % 24 == 0 and '/app/' in (c.ev('location.pathname') or ''):
        c.call('Page.reload'); time.sleep(6); c = g.CDP(g.tab('gemini.google.com'))
    els = [x for x in (c.ev(ANS) or []) if len(x.strip()) > 40]
    busy = c.ev("!!document.querySelector('button[aria-label*=\"중지\"], button[aria-label*=\"Stop\"]')")
    cur = els[-1] if els else ''
    if cur and cur == last and not busy:
        stable += 1
        if stable >= 2: break
    else: stable = 0
    last = cur
if not last:
    print('TIMEOUT', c.ev("location.pathname"), 'q', c.ev("document.querySelectorAll('user-query').length"), 'r', c.ev("document.querySelectorAll('model-response').length")); sys.exit(1)
if sum(m in last for m in '①②③④⑤') < 5: print('REFUSED', last.strip()[:60].replace('\n', ' ')); sys.exit(4)  # 검수 항목이 없는 답은 저장하지 않는다
open(dst, 'w', encoding='utf-8').write(f'<!-- Gemini 모델: {model} -->\n' + last.strip() + '\n')
print('OK', dst)
