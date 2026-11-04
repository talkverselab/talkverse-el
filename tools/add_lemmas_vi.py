#!/usr/bin/env python3
"""회화 편 JSON 의 턴마다 `lemmas`(내용어 [표면형, 기본형, 한글 독음]) 를 채운다 — 문장 레마 ↔ 단어장 연결(2026-11-04, 일본어앱 전달 사용자 지시).
단어 나누기 = underthesea(word_tokenize). 대명사·종결사·감탄사는 뺀다. 독음은 같은 자리의 rd 토큰(tl 음절 수 = rd 토큰 수).
단어장 = uk 그림 DB 매니페스트(/art/vi/manifest)의 word. 없는 레마는 빈도순으로 data/review/write/missing_lemmas.csv(uk 세션에 넘김).
  ~/.venvs/vi/bin/python tools/add_lemmas_vi.py          (venv: python3.12 -m venv ~/.venvs/vi && ~/.venvs/vi/bin/pip install underthesea)"""
import csv, glob, json, re, sys, urllib.request
from collections import Counter
from pathlib import Path
from underthesea import word_tokenize

ROOT = Path(__file__).resolve().parent.parent
PUNCT = "\"'“”‘’()…,.!?:;"
# 대명사·호칭·종결사·감탄사·순수 기능어 — 칩으로 보이면 소음이라 뺀다(단어장 연결 대상 아님)
STOP = set('''tui tôi anh em chị chú cô bà ông con cháu bạn mình tụi bọn nó họ cậu tớ ai
ơi à ạ nha nhé nè này hả hông vậy thế thì mà là rồi luôn đó đấy kìa chứ nhỉ dạ vâng ừ ừa ờ ủa ơ trời giời ui ê ha haha hihi
cũng và với của cho thôi lắm quá ghê hết nữa đã sẽ đang các những mấy cái một hai ba bốn năm sáu bảy tám chín mười
không có được đi lại ra vô vào lên xuống tới đến về'''.split())
VAR = re.compile(r'\{[a-z_]+\}')


def manifest_words():
    try:
        req = urllib.request.Request('https://auth.talkverse.uk/art/vi/manifest', headers={'User-Agent': 'talkverse-vi-tools/0.1'})
        j = json.load(urllib.request.urlopen(req, timeout=15))
        return {i['word'].lower() for i in j['items']}
    except Exception as e:
        print('manifest 실패', e, file=sys.stderr)
        return set()


def clean(t):
    return t.strip(PUNCT).lower()


def lemmas_of(tl, rd):
    syl = tl.split()
    rds = rd.split()
    if len(rds) != len(syl):
        rds = [''] * len(syl)
    norm = [clean(s) for s in syl]
    spaced = ' '.join('_' if VAR.search(s) else re.sub(r'([' + re.escape(PUNCT) + '])', r' \1 ', s) for s in syl)
    words = []
    for w in word_tokenize(spaced):
        parts = [clean(p) for p in w.split()]
        parts = [p for p in parts if p]
        if not parts:
            continue
        # 종결사·호칭이 복합어 앞뒤에 붙어 나오면 떼어 낸다(예 'Bến Thành hông')
        while len(parts) > 1 and parts[-1] in STOP:
            words.append(parts[:-1]); parts = [parts[-1]]
        words.append(parts)
    out, i = [], 0
    for ws in words:
        # 음절 자리 맞추기(원문 음절과 순서대로 대조)
        while i < len(norm) and not norm[i]:
            i += 1
        if i >= len(norm):
            break
        if norm[i:i + len(ws)] != ws:
            # 자리가 어긋나면(구두점 단독 토큰 등) 다음 음절에서 다시
            if ws == [norm[i]]:
                pass
            else:
                j = next((k for k in range(i, len(norm)) if norm[k:k + len(ws)] == ws), None)
                if j is None:
                    continue
                i = j
        surf = ' '.join(syl[i + k].strip(PUNCT) for k in range(len(ws)))
        base = ' '.join(ws)
        r = ' '.join(rds[i + k].strip(PUNCT) for k in range(len(ws)))
        i += len(ws)
        if base == '_' or VAR.search(surf) or base in STOP or re.fullmatch(r'[0-9a-z]+', base) and base.isascii():
            continue
        out.append([surf, base, r])
    return out


def main():
    db = manifest_words()
    miss, ex = Counter(), {}
    tot = hit = 0
    for f in sorted(glob.glob(str(ROOT / 'assets/data/dialogues/*/R*/*/*.json'))):
        d = json.load(open(f, encoding='utf-8'))
        ch = False
        for t in d['turns']:
            ls = lemmas_of(t['tl'], t.get('rd', ''))
            for _, b, r in ls:
                tot += 1
                if b in db:
                    hit += 1
                else:
                    miss[b] += 1
                    ex.setdefault(b, (r, t['tl'], d.get('variant', '')))
            if t.get('lemmas') != ls:
                t['lemmas'] = ls
                ch = True
            # 여자 학습자판 줄(tools/make_female_vi.py)이 있으면 그 레마도 따로
            if 'tl_f' in t:
                lf = lemmas_of(t['tl_f'], t.get('rd_f', t.get('rd', '')))
                for _, b, r in lf:
                    if b not in db and b not in miss:
                        miss[b] += 1; ex.setdefault(b, (r, t['tl_f'], d.get('variant', '')))
                if lf != ls and t.get('lemmas_f') != lf:
                    t['lemmas_f'] = lf; ch = True
                elif lf == ls and 'lemmas_f' in t:
                    t.pop('lemmas_f'); ch = True
            elif 'lemmas_f' in t:
                t.pop('lemmas_f'); ch = True
        if ch:
            open(f, 'w', encoding='utf-8').write(json.dumps(d, ensure_ascii=False, indent=1) + '\n')
    out = ROOT / 'data/review/write/missing_lemmas.csv'
    out.parent.mkdir(parents=True, exist_ok=True)
    with open(out, 'w', encoding='utf-8', newline='') as fo:
        w = csv.writer(fo)
        w.writerow(['lemma', 'reading', 'count', 'example', 'variant'])
        for b, n in miss.most_common():
            w.writerow([b, ex[b][0], n, ex[b][1], ex[b][2]])
    print(f'내용어 {tot} · 단어장 있음 {hit / max(tot, 1):.0%} · 없는 레마 {len(miss)} → {out.relative_to(ROOT)}')


if __name__ == '__main__':
    main()
