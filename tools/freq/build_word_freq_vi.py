#!/usr/bin/env python3
"""절벽 단어 화면 자료 생성. 로컬 빈도표(리포 밖) + 단어 DB + 회화 레마 → assets/data/freq/.

  python3 tools/freq/build_word_freq_vi.py <빈도표.csv> <단어 그림 매니페스트.json>

freq_vi.json       {words:[{rank,word,reading,ko}]}  1~2,000위. 순위는 원본 그대로(뺀 낱말 자리는 빈다)
conv_words_vi.json {words:[{word,reading,ko,n}]}     회화 레마 중 2,000위 밖이고 단어 DB 에 뜻이 있는 것, 등장 횟수순
missing_gloss_vi.csv(data/review/write/)             뜻이 없는 1~2,000위 낱말. 단어 DB 담당 세션에 넘긴다
"""
import csv, glob, json, os, re, sys, unicodedata
from collections import Counter

CAP = 2000
V = 'aàáảãạăằắẳẵặâầấẩẫậeèéẻẽẹêềếểễệiìíỉĩịoòóỏõọôồốổỗộơờớởỡợuùúủũụưừứửữựyỳýỷỹỵ'
SYL = re.compile(rf'^(ngh|ng|nh|ch|gh|gi|kh|ph|qu|th|tr|[bcdđghklmnprstvx])?[{V}]{{1,3}}(ng|nh|ch|[cmnpt])?$')
TONE = 'àáảãạằắẳẵặầấẩẫậèéẻẽẹềếểễệìíỉĩịòóỏõọồốổỗộờớởỡợùúủũụừứửữựỳýỷỹỵ'
# 12세 이상 앱이라 비속어는 뺀다
DROP = {'đụ', 'địt', 'đéo', 'lồn', 'cặc', 'buồi', 'đĩ', 'cứt', 'đit', 'dit', 'ỉa'}


def ok(w):
    return SYL.match(w) and sum(c in TONE for c in w) <= 1 and w not in DROP


def main(freq_csv, manifest):
    root = os.path.join(os.path.dirname(__file__), '..', '..')
    os.chdir(root)
    gloss, reading = {}, {}
    for e in json.load(open(manifest, encoding='utf-8'))['items']:
        w = (e.get('word') or '').lower()
        if e.get('ko'): gloss[w] = e['ko']
        if e.get('reading'): reading[w] = e['reading']
    for e in json.load(open('assets/data/words/vi_conv_words.json', encoding='utf-8'))['entries']:
        w = e['word'].lower()
        if e.get('ko'): gloss.setdefault(w, e['ko'])
        if e.get('reading'): reading[w] = e['reading']  # 번들 독음은 남부식으로 고친 것

    # 회화 전 편: 독음 표 + 레마 등장 횟수
    idx = json.load(open('assets/data/dialogues/south/index.json', encoding='utf-8'))['episodes']
    files = [f'assets/data/dialogues/south/{p}' for p in idx]
    files += sorted(glob.glob('assets/data/dialogues/north/R1/*/*.json'))
    lem = Counter()
    for f in files:
        for t in json.load(open(f, encoding='utf-8')).get('turns', []):
            a = re.findall(r'[^\s,.!?…:;"()]+', t.get('tl', '').lower())
            b = re.findall(r'[^\s,.!?…:;"()]+', t.get('rd', ''))
            south = '/south/' in f  # 독음은 남부 회화 것이 우선(단어 DB 에는 북부식이 섞여 있다)
            if len(a) == len(b) and south:
                for x, y in zip(a, b): reading[x] = y
            for l in (t.get('lemmas') or []):
                lem[l[1].lower()] += 1  # [표면형, 기본형, 독음]
                if south: reading[l[1].lower()] = l[2]

    words, dropped, missing = [], [], []
    for r in csv.DictReader(open(freq_csv, encoding='utf-8-sig')):
        rank, w = int(r['rank']), r['word'].lower()
        if rank > CAP: break
        if not ok(w):
            dropped.append(w); continue
        words.append({'rank': rank, 'word': w, 'reading': reading.get(w, ''), 'ko': gloss.get(w, '')})
        if w not in gloss: missing.append((rank, w))
    top = {x['word'] for x in words} | set(dropped)
    conv = [{'word': w, 'reading': reading.get(w, ''), 'ko': gloss[w], 'n': n}
            for w, n in lem.most_common() if w not in top and w in gloss]

    os.makedirs('assets/data/freq', exist_ok=True)
    for name, data in (('freq_vi', words), ('conv_words_vi', conv)):
        with open(f'assets/data/freq/{name}.json', 'w', encoding='utf-8') as o:
            json.dump({'words': data}, o, ensure_ascii=False, separators=(',', ':'))
    with open('data/review/write/missing_gloss_vi.csv', 'w', encoding='utf-8', newline='') as o:
        c = csv.writer(o); c.writerow(['rank', 'word']); c.writerows(missing)
    print(f'{len(words)}어(뺀 것 {len(dropped)}: {" ".join(dropped[:60])})')
    print(f'뜻 있음 {len(words) - len(missing)} · 독음 있음 {sum(1 for x in words if x["reading"])} · 회화 추가 {len(conv)} · 회화 파일 {len(files)}')


if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2])
