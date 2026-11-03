#!/usr/bin/python3
"""Gemini(M4 Chrome, GEMINI_CDP_PORT 기본 9226 — ssh -L 터널)에 프롬프트 파일을 보내고 답을 저장한다(2026-11-03).
  /usr/bin/python3 tools/gemini_send.py <프롬프트> <저장> [--new]   --new = 새 채팅에서
마지막 줄: OK <저장> | TIMEOUT | NOINPUT"""
import os, sys, time
sys.path.insert(0, '/Users/talkverse/Hanja/tools'); import grok_cdp as g
g.BASE = 'http://127.0.0.1:' + os.environ.get('GEMINI_CDP_PORT', '9226')
src, dst = sys.argv[1], sys.argv[2]
c = g.CDP(g.tab('gemini.google.com')); c.call('Page.bringToFront')
if '--new' in sys.argv:
    c.call('Page.navigate', url='https://gemini.google.com/app'); time.sleep(6)
ANS = "[...document.querySelectorAll('model-response')].map(e=>e.innerText)"

box = "document.querySelector('rich-textarea .ql-editor, div[contenteditable=true]')"
if c.ev(box) is None: print('NOINPUT'); sys.exit(2)
c.ev(box + ".focus()")
c.call('Input.insertText', text=open(src, encoding='utf-8').read().strip()); time.sleep(1)
c.ev("(()=>{const b=document.querySelector('button.send-button, button[aria-label*=\"보내기\"], button[aria-label*=\"Send\"]');if(b)b.click()})()")
last, stable = '', 0
for k in range(120):
    time.sleep(5)
    if k and k % 12 == 0:  # 답이 화면에 안 그려지는 경우가 있어(2026-11-03) 1분마다 새로 고침
        c.call('Page.reload'); time.sleep(6); c = g.CDP(g.tab('gemini.google.com'))
    els = [x for x in (c.ev(ANS) or []) if len(x.strip()) > 40]
    busy = c.ev("!!document.querySelector('button[aria-label*=\"중지\"], button[aria-label*=\"Stop\"]')")
    cur = els[-1] if els else ''
    if cur and cur == last and not busy:
        stable += 1
        if stable >= 2: break
    else: stable = 0
    last = cur
if not last: print('TIMEOUT'); sys.exit(1)
open(dst, 'w', encoding='utf-8').write(last.strip() + '\n')
print('OK', dst)
