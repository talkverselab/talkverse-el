#!/usr/bin/env python3
"""젬마 바꿔쓰기 학습셋 — data/train/paraphrase/el.jsonl (+ ~/talkverse/train/paraphrase/el.jsonl 복사). 규격 = NOTICES 172447bd(12-03).
  python3 tools/newconv/train_export_el.py
한 줄 = 회화 한 턴. base = Claude 밑글(draft), variants = 젬마 답(gemma/<id>.json), final = 확정 후보(review/l1.txt),
source g|gc|d, dropped = 쓰지 않은 변형과 까닭, review = Gemini 검수로 고친 줄의 고치기 전 문장(없으면 null).
gc 줄의 from = 고친 바탕이 된 변형 번호(확정 문장과 가장 닮은 변형으로 셈). 회화를 다시 고르면(review_build_el.py) 다시 돌린다."""
import json, re, shutil, subprocess, sys, difflib, pathlib, datetime
R = pathlib.Path(__file__).resolve().parents[2]
RV = R / 'data/newconv/review/l1.txt'
BADW = ('λέγνομαι', 'γλιτρώνει', 'Λειτουργώ', 'ανύπερφακτα', 'λείγει', 'Ένταξα', 'λατρέβω', 'φάγες', 'Γύρε', 'το κει', 'Μιας λέξη', 'φάγημα', 'Φάγαινες', 'διαλέγεια', 'Κούτουα', 'Πιάσα', 'πάθες', 'υποσχέζεσαι', 'μόνο του;', 'Δεν όχι', 'Λένε Άρη', 'φωτός', 'Στιγμές...')
GENDER = ('Είμαι ο {name}', 'είμαι ο {name}', 'σίγουρος', 'καλυμμένος')


def read(text):
    out, cur, n = {}, None, 0
    for l in text.splitlines():
        if l.startswith('@'): cur = l[1:].split('|')[0]; n = 0
        elif l and not l.startswith(('#', '+|')):
            n += 1; out[(cur, n)] = l.split('|')
    return out


def why(v, speaker):
    if re.search(r'[A-Za-zА-Яа-яЁёąćęłńóśźż฀-๿가-힣]', v.replace('{name}', '')): return '다른 글자 섞임'
    if any(b in v for b in BADW): return '비문'
    if speaker == 'A' and any(g in v for g in GENDER): return '학습자 성별이 드러남'
    return '고르지 않음(다른 변형을 씀)'


keep = RV.read_text(encoding='utf-8')
subprocess.run([sys.executable, str(R / 'tools/newconv/review_build_el.py')], check=True, capture_output=True)
pre = read(RV.read_text(encoding='utf-8'))            # Gemini 반영 전
RV.write_text(keep, encoding='utf-8'); post = read(keep)   # 확정 후보(지금 파일 그대로 되돌림)
draft = read((R / 'data/newconv/draft/l1.txt').read_text(encoding='utf-8'))
rows, cnt, nd = [], {'g': 0, 'gc': 0, 'd': 0}, 0
date = datetime.date.fromtimestamp((R / 'data/newconv/gemma/l1_sh_01.json').stat().st_mtime).isoformat()
for (ep, n), (s, el, ko, src) in post.items():
    V = json.load(open(R / f'data/newconv/gemma/{ep}.json', encoding='utf-8'))['turns'][n - 1]['v']
    base_src = pre[(ep, n)][3]; pre_el = pre[(ep, n)][1]
    source = {'gemma': 'g', 'gemma+claude': 'gc', 'draft': 'd'}[base_src]; cnt[source] += 1
    used = max(range(len(V)), key=lambda i: difflib.SequenceMatcher(None, V[i], pre_el).ratio()) if source != 'd' else None
    dropped = [{'text': v, 'why': why(v, s)} for i, v in enumerate(V) if i != used]
    if source == 'gc' and why(V[used], s) != '고르지 않음(다른 변형을 씀)': pass
    nd += len(dropped)
    row = {'lang': 'el', 'dialogue': ep, 'turn': n, 'level': 'L1', 'speaker': s, 'base': draft[(ep, n)][1], 'ko': ko, 'variants': V, 'final': el, 'source': source}
    if source == 'gc': row['from'] = used + 1; row['fix_why'] = why(V[used], s).replace('고르지 않음(다른 변형을 씀)', '레벨 밖 낱말·익힐 표현 되살림')
    row.update({'dropped': dropped, 'review': pre_el if pre_el != el else None, 'model': 'gemma4:31b-it-qat', 'date': date})
    rows.append(row)
out = R / 'data/train/paraphrase/el.jsonl'; out.parent.mkdir(parents=True, exist_ok=True)
out.write_text(''.join(json.dumps(r, ensure_ascii=False) + '\n' for r in rows), encoding='utf-8')
dst = pathlib.Path.home() / 'talkverse/train/paraphrase'; dst.mkdir(parents=True, exist_ok=True); shutil.copy(out, dst / 'el.jsonl')
print(f'{len(rows)}줄', cnt, '버린 변형', nd, 'Gemini 로 고친 줄', sum(1 for r in rows if r['review']))
