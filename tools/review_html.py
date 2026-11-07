#!/usr/bin/env python3
"""회화 리뷰 페이지(폰 열람, 단일 HTML) — 일본어·한국어앱 tools/review_html.py 를 베트남어 남부·북부용으로.
  python3 tools/review_html.py [편id...]   → data/review/REVIEW_vi.html (편을 안 주면 음성이 있는 편)
편마다 남부판 뒤에 북부판을 잇고, 방언마다 전체 듣기(남/여 학습자)와 턴별 재생 버튼을 그린다. 음성 파일이 없는 방언·턴은 버튼을 그리지 않는다.
리뷰 키: <편id>:all, <편id>:audio(남부), <편id>:n:audio(북부), <편id>:<턴>, <편id>:n:<턴>. 게시는 uk 세션(tools/publish_review.sh vi)."""
import datetime, glob, html, json, os, sys
from pathlib import Path
R = Path(__file__).resolve().parent.parent
AUD = {g: json.load(open(R / f'data/tts/audio_{g}.json', encoding='utf-8')) if (R / f'data/tts/audio_{g}.json').exists() else {} for g in ('vi', 'vin')}
EMO = {'stiff': '긴장·딱딱', 'flustered': '당황', 'excited': '흥분', 'amused': '유쾌', 'teasing': '놀림', 'shout': '버럭', 'cheerful': '밝음', 'tsukkomi': '받아치기', 'gentle': '다정',
       'neutral': '담담', 'polite': '공손', 'sad': '슬픔', 'annoyed': '짜증', 'surprised': '놀람', 'shy': '수줍음', 'worried': '걱정'}
LANGS = (('vi', 'south', '남부', ''), ('vin', 'north', '북부', 'n:'))
esc = html.escape


def load(dialect, ep):
    p = glob.glob(str(R / f'assets/data/dialogues/{dialect}/R1/*/{ep}.json'))
    return json.load(open(p[0], encoding='utf-8')) if p else None


def aurl(r):
    return f"https://auth.talkverse.uk/art/{r['key']}?v={r['sha1'][:8]}"


def play(g, eid, n):
    rs = {r['voice']: r for r in AUD[g].get(eid, []) if r['turn'] == n}
    if not rs:
        return ''
    m, f = rs.get('m'), rs.get('f')
    em = lambda x: ' → '.join(EMO.get(e, e) for e in x['emotion'].split('+'))
    bs = ''.join(f"<button class='pl v{k}' data-u='{aurl(x)}' onclick='p1(this)'>▶ {lb}</button>" for k, x, lb in (('m', m, '남자 학습자판'), ('f', f, '여자 학습자판')) if x)
    return f"<div class=au>{bs}<span class=em>감정: {em(m or f)}</span></div>"


def box(k):
    return f"<div class=rv><textarea data-k='{k}' placeholder='리뷰…'></textarea><button onclick=\"sv(this)\">저장</button></div><div class=rs data-s='{k}'></div>"


def block(g, dialect, label, pre, e):
    eid = e['id']; o = [f"<section class=d><h3>{label}판</h3>"]
    if eid in AUD[g]:
        o.append(f"<div class=aubox><b>🔊 {label} 음성</b><div class=au><button class=pl onclick=\"pa(this,'m')\">▶ 전체 듣기(남자 학습자)</button><button class=pl onclick=\"pa(this,'f')\">▶ 전체 듣기(여자 학습자)</button></div>{box(f'{eid}:{pre}audio')}</div>")
    for t in e['turns']:
        n = t['num']; alt = ''
        if t.get('tl_f') and t['tl_f'] != t['tl']:
            alt = f"<div class=fv>여자판: {esc(t['tl_f'])} {t.get('emoji_f', t.get('emoji', ''))}<br><span class=rd>{esc(t.get('rd_f', ''))}</span>{'<br>' + esc(t['ko_f']) if t.get('ko_f') else ''}</div>"
        o.append(f"<div class='t {t['speaker']}'><div class=sp>{n} {t['speaker']}</div><div class=tl>{esc(t['tl'])} {t.get('emoji', '')}</div><div class=rd>{esc(t.get('rd', ''))}</div><div class=ko>{esc(t.get('ko', ''))}</div>{alt}{play(g, eid, n)}{box(f'{eid}:{pre}{n}')}</div>")
    o.append('</section>')
    return ''.join(o)


css = """:root{--bg:#fff;--fg:#0a2540;--mut:#6b7c93;--card:#f6f8fb;--a:#f0f8f6;--line:#e6ebf1;--pri:#635bff;--warm:#b77548}
@media(prefers-color-scheme:dark){:root{--bg:#10151c;--fg:#e8edf3;--mut:#93a1b3;--card:#1a212b;--a:#17262a;--line:#2b3542;--pri:#8f88ff;--warm:#e0a878}}
body{font-family:-apple-system,'Noto Sans KR',sans-serif;max-width:860px;margin:0 auto;padding:16px;background:var(--bg);color:var(--fg);line-height:1.5}
h1{font-size:20px}h2{font-size:17px;margin:28px 0 4px}h3{font-size:15px;margin:18px 0 6px;color:var(--warm)}.meta{font-size:12px;color:var(--mut);margin-bottom:12px}
.t{margin:10px 0;padding:10px 12px;border-radius:12px;background:var(--card);border:1px solid var(--line)}.t.A{background:var(--a)}.t.now{outline:2px solid var(--pri)}
.sp{font-size:11px;color:var(--mut)}.tl{font-size:17px;font-weight:600}.rd{font-size:13px;color:var(--pri)}.ko{font-size:14px}.fv{font-size:13px;color:var(--mut);margin-top:6px;border-top:1px dashed var(--line);padding-top:4px}
.nav a{display:inline-block;margin:2px 6px 2px 0;font-size:12px;color:var(--pri)}
.rv{display:flex;gap:6px;margin-top:8px}.rv textarea{flex:1;min-width:0;min-height:38px;border:1px solid var(--line);border-radius:8px;padding:6px 8px;font:inherit;font-size:14px;background:var(--bg);color:var(--fg);resize:vertical}
.rv button{border:0;border-radius:8px;padding:0 12px;background:var(--pri);color:#fff;font-size:13px;cursor:pointer}.rv button.ok{background:#1b7f3b}.rv button.err{background:#b42318}.rs{font-size:11px;color:var(--mut);margin-top:2px}
.au{display:flex;flex-wrap:wrap;align-items:center;gap:6px;margin-top:6px}.pl{border:1px solid var(--line);border-radius:16px;padding:5px 12px;background:var(--bg);color:var(--fg);font-size:13px;cursor:pointer}.pl.on{background:var(--pri);border-color:var(--pri);color:#fff}
.em{font-size:12px;color:var(--warm)}.aubox{margin:10px 0;padding:10px 12px;border:1px solid var(--warm);border-radius:12px;font-size:14px}"""
JS = """const API='https://talkverse.uk/api/review/vi',LS='review_vi_v1';
function ld(){try{return JSON.parse(localStorage.getItem(LS)||'{}')}catch(e){return {}}}
function st(k,m,c){const el=document.querySelector(`[data-s="${k}"]`);if(el)el.textContent=m;document.querySelector(`[data-k="${k}"]`).nextElementSibling.className=c||'';}
function fill(d){for(const k in d){const t=document.querySelector(`[data-k="${k}"]`);if(t&&!t.value){t.value=d[k].text||'';const s=document.querySelector(`[data-s="${k}"]`);if(s)s.textContent='저장됨 '+(d[k].at||'');}}}
async function sv(b){const ta=b.previousElementSibling,k=ta.dataset.k,text=ta.value.trim(),at=new Date().toLocaleString('ko-KR',{hour12:false});
 const d=ld();d[k]={text,at};try{localStorage.setItem(LS,JSON.stringify(d))}catch(e){}st(k,'저장 중…','');
 try{const r=await fetch(API,{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({key:k,text,at})});if(!r.ok)throw new Error(r.status);st(k,'서버 저장됨 '+at,'ok');}
 catch(e){st(k,'폰에만 저장됨 '+at+' (서버 연결 안 됨)','err');}}
const AU=new Audio();AU.preload='auto';let Q=[],B=null;
function off(){if(B)B.classList.remove('on');document.querySelectorAll('.t.now').forEach(x=>x.classList.remove('now'));}
function stop(){Q=[];AU.pause();off();B=null;}
function p1(b){if(B===b&&!AU.paused){stop();return;}stop();B=b;b.classList.add('on');AU.src=b.dataset.u;AU.play().catch(stop);}
function pa(b,g){if(B===b){stop();return;}stop();Q=[...b.closest('section').querySelectorAll('.t .pl.v'+g)];B=b;b.classList.add('on');nx();}
function nx(){const x=Q.shift();if(!x){stop();return;}const t=x.closest('.t');document.querySelectorAll('.t.now').forEach(y=>y.classList.remove('now'));t.classList.add('now');t.scrollIntoView({block:'center',behavior:'smooth'});AU.src=x.dataset.u;AU.play().catch(stop);}
AU.onended=()=>{if(Q.length)setTimeout(nx,350);else stop();};
(async()=>{fill(ld());try{const r=await fetch(API);if(r.ok)fill(await r.json());}catch(e){}})();"""
ids = sys.argv[1:] or sorted(set(AUD['vi']) | set(AUD['vin']))
head = f"<!doctype html><html lang=ko><head><meta charset=utf-8><meta name=viewport content='width=device-width,initial-scale=1'><title>베트남어 회화 리뷰</title><style>{css}</style></head><body>"
parts = [head, f"<h1>베트남어 회화 리뷰</h1><div class=meta>갱신 {datetime.datetime.now():%Y-%m-%d %H:%M} · 편마다 남부판 다음에 북부판 · 음성 시험: 억양이 남부·북부로 구분되는지, 목소리·감정·속도를 들어 주세요</div>{('<div class=aubox>' + esc(os.environ['REVIEW_NOTE']) + '</div>') if os.environ.get('REVIEW_NOTE') else ''}<div class=nav>"]
eps = [(i, load('south', i), load('north', i)) for i in ids]
parts += [f"<a href='#{i}'>{esc((s or n)['title'])}</a>" for i, s, n in eps] + ['</div>']
for i, s, n in eps:
    e = s or n
    parts.append(f"<h2 id='{i}'>{esc(e.get('emoji', ''))} {esc(e['title'])} <small>{i}</small></h2><div class=meta>{esc(e['scene'])}</div>{box(f'{i}:all')}")
    for (g, d, lb, pre), x in zip(LANGS, (s, n)):
        if x:
            parts.append(block(g, d, lb, pre, x))
parts.append(f"<script>{JS}</script></body></html>")
out = R / 'data/review/REVIEW_vi.html'; out.write_text('\n'.join(parts), encoding='utf-8'); print(out, len(eps))
