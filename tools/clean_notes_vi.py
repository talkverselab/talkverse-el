"""회화 메모(note)에서 작성용 표시만 지운다(2026-11-19 uk 공통 알림). 대사 줄은 건드리지 않는다.
학습자에게 뜻이 되는 풀이(낱말 = 뜻, 발음 차이 설명)는 남긴다."""
import json, glob, re, sys
MARK = re.compile(r'심쿵|카오스|반전|콜백|여운|약속|다가감|말을 검|마음을 들킴|말실수|다정한 끝|한 방|Gemini|패러디|외우고 싶은|당황한|r1_\w+')
LABEL = re.compile(r'^(반전|카오스|심쿵|콜백)[^:.=]*?[:.]\s*')
LATIN = re.compile(r'[A-Za-zÀ-ỹ]')

def clean(n):
    parts = re.split(r' — (?![^()]*\))', n)
    head, tail = parts[0], parts[1:]
    had = bool(LABEL.match(head))
    head = LABEL.sub('', head)
    out = []
    for i, p in enumerate([head] + tail):
        sents = [s for s in re.split(r'(?<=[.)])\s+(?=\S)', p) if s]
        if i == 0 and had:  # 이름표 뒤 줄거리 설명(라틴 글자·= 없음)은 · 단위로 뺀다
            sents = [' · '.join(x for x in s.split(' · ') if LATIN.search(x) or '=' in x) for s in sents]
            sents = [s for s in sents if s]
        keep = []
        for s in sents:
            if MARK.search(s) and not ('=' in s and not re.match(r'^\s*(반전|카오스|심쿵)', s)):
                continue
            if (i == 0 and had or i > 0) and not LATIN.search(s) and '=' not in s and s not in ('성조·받침 차이', '받침 하나 차이', '따지지 않고 부드럽게', '오토바이가 아님'):
                continue
            keep.append(s)
        if keep: out.append(' '.join(keep))
    return ' — '.join(out).strip(' ·.')

def main(apply):
    total = 0
    for f in sorted(glob.glob('assets/data/dialogues/**/*.json', recursive=True)):
        raw = open(f, encoding='utf-8').read(); d = json.loads(raw); n = 0
        def walk(o):
            nonlocal n
            if isinstance(o, dict):
                if 'speaker' in o:
                    for k in ('note', 'note_f'):
                        v = o.get(k)
                        if v and clean(v) != v:
                            print(f'{f.split("dialogues/")[1]}#{o.get("num")}: {v!r} -> {clean(v)!r}'); o[k] = clean(v); n += 1
                for x in o.values(): walk(x)
            elif isinstance(o, list):
                for x in o: walk(x)
        walk(d); total += n
        if n and apply:
            ind = len(raw.split('\n',2)[1]) - len(raw.split('\n',2)[1].lstrip(' ')) if raw[:1] in '{[' and raw[1:2] == '\n' else None
            open(f, 'w', encoding='utf-8').write(json.dumps(d, ensure_ascii=False, indent=ind) + ('\n' if raw.endswith('\n') else ''))
    print('줄', total)

if __name__ == '__main__': main('--apply' in sys.argv)
