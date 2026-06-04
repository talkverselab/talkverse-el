# -*- coding: utf-8 -*-
"""R1 문장의 호칭(인칭대명사)을 1차 통일: 자기자신→Tôi, 상대방→bạn(복수 các bạn).

- 한국어 뜻을 기준으로 각 문장의 1인칭/2인칭을 사람이 판별한 매핑(MAP).
- 실제 가족 지칭(Mẹ·Ba·Má·chú·자녀호칭 con)과 3인칭(nó·thằng·cô ta·동물 con)은 유지.
- 원문은 vi_orig 로 보존, addr{self,other} 메타 추가(확장용), 바뀐 건 changed=true.
- vi 가 바뀌면 슬러그가 바뀌므로 synth_r1_tts.py / synth_r1_south.py 재실행 시
  바뀐 문장만 새로 합성된다(나머지는 기존 mp3 스킵).

사용: python tool/normalize_address.py        (--dry 로 미리보기)
"""
import argparse
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / 'assets/data/sentences/vi_r1_sentences.json'
PUNCT = re.compile(r'[\\/?!.,;:"*<>|…“”\'`()\[\]{}]')
WS = re.compile(r'\s+')


def norm(s):
    return ' '.join(s.split())


def slug(vi):
    return WS.sub('_', PUNCT.sub('', vi.strip()))


# (원문, 새 vi, self, other) — self/other 는 해당 역할이 있을 때만.
# new == 원문이면 vi 변경 없이 addr 메타만 부여(재합성 안 함).
T, B, BB = 'Tôi', 'bạn', 'các bạn'
MAP = [
    # ── 변경 (2인칭 → bạn) ──
    ('Mày biết gì không?', 'Bạn biết gì không?', None, B),
    ('Anh làm gì vậy?', 'Bạn làm gì vậy?', None, B),
    ('Không có như anh.', 'Không có như bạn.', None, B),
    ('Cô nói cái gì?', 'Bạn nói cái gì?', None, B),
    ('Có sao không chị?', 'Có sao không bạn?', None, B),
    ('Không phải tại mày.', 'Không phải tại bạn.', None, B),
    ('Còn cô thì sao?', 'Còn bạn thì sao?', None, B),
    ('Bà làm gì vậy?', 'Bạn làm gì vậy?', None, B),
    ('Có chuyện gì vậy em?', 'Có chuyện gì vậy bạn?', None, B),
    ('Cô ơi! Cô có sao không?', 'Bạn ơi! Bạn có sao không?', None, B),
    ('Anh có thể làm được mà.', 'Bạn có thể làm được mà.', None, B),
    ('Mày làm cái gì vậy hả?', 'Bạn làm cái gì vậy hả?', None, B),
    ('Nói cho mày nghe.', 'Nói cho bạn nghe.', None, B),
    ('Ông cũng không biết.', 'Bạn cũng không biết.', None, B),
    ('Anh ở với mẹ?', 'Bạn ở với mẹ?', None, B),          # mẹ(엄마) 유지
    ('Thì ra là bà.', 'Thì ra là bạn.', None, B),
    ('Mày là thằng nào?', 'Bạn là thằng nào?', None, B),  # thằng(3인칭) 유지
    ('Anh muốn ăn không?', 'Bạn muốn ăn không?', None, B),
    ('Mày mới nói gì?', 'Bạn mới nói gì?', None, B),
    ('Anh đang ở đâu?', 'Bạn đang ở đâu?', None, B),
    ('Nói bà nghe nè.', 'Nói bạn nghe nè.', None, B),
    ('Anh không sao chứ?', 'Bạn không sao chứ?', None, B),
    ('Là gì vậy anh?', 'Là gì vậy bạn?', None, B),
    ('Mày nghĩ nhiều vậy.', 'Bạn nghĩ nhiều vậy.', None, B),
    ('mày biết không? Hả?', 'bạn biết không? Hả?', None, B),
    ('Ông làm gì vậy?', 'Bạn làm gì vậy?', None, B),
    ('Mày bị gì vậy?', 'Bạn bị gì vậy?', None, B),
    ('Ông là ai vậy?', 'Bạn là ai vậy?', None, B),
    ('Anh nói gì vậy?', 'Bạn nói gì vậy?', None, B),
    ('Chuyện gì vậy em?', 'Chuyện gì vậy bạn?', None, B),
    ('Chị là ai vậy?', 'Bạn là ai vậy?', None, B),
    ('Mày làm gì vậy?', 'Bạn làm gì vậy?', None, B),
    ('Cảm ơn cô nhiều lắm.', 'Cảm ơn bạn nhiều lắm.', None, B),
    ('Sao anh biết là anh chưa bị?', 'Sao bạn biết là bạn chưa bị?', None, B),
    ('Cô có sao không?', 'Bạn có sao không?', None, B),
    ('Mày không được chết.', 'Bạn không được chết.', None, B),
    ('Cô có ở đây không?', 'Bạn có ở đây không?', None, B),
    ('Thì em làm sao?', 'Thì bạn làm sao?', None, B),
    ('Nói cho anh biết.', 'Nói cho bạn biết.', None, B),
    ('Anh bị làm sao vậy?', 'Bạn bị làm sao vậy?', None, B),
    ('Cũng tại ông không à.', 'Cũng tại bạn không à.', None, B),
    ('Bà làm gì được tôi?', 'Bạn làm gì được tôi?', T, B),   # tôi(나) 이미
    ('Anh nói vậy là sao?', 'Bạn nói vậy là sao?', None, B),
    ('Cảm ơn anh nhiều nha, cảm ơn anh!', 'Cảm ơn bạn nhiều nha, cảm ơn bạn!', None, B),
    ('Cô có gì đó cho chúng tôi phải không?', 'Bạn có gì đó cho chúng tôi phải không?', None, B),
    ('Được rồi. Còn anh thì sao? Anh thì sao?', 'Được rồi. Còn bạn thì sao? Bạn thì sao?', None, B),
    ('Bây giờ em còn muốn cái gì nữa? Hả?', 'Bây giờ bạn còn muốn cái gì nữa? Hả?', None, B),
    ('Hả? Mày muốn gì, mày muốn nói gì hả?', 'Hả? Bạn muốn gì, bạn muốn nói gì hả?', None, B),
    ('Mày có sao không?', 'Bạn có sao không?', None, B),
    ('Muốn cái gì mày?', 'Muốn cái gì bạn?', None, B),
    ('Mày đừng đi được không?', 'Bạn đừng đi được không?', None, B),
    ('Nhưng mà mày nghĩ đi.', 'Nhưng mà bạn nghĩ đi.', None, B),
    ('Sao mày không nói nữa?', 'Sao bạn không nói nữa?', None, B),
    ('-   -   Em nghe rồi phải không?', '-   -   Bạn nghe rồi phải không?', None, B),
    ('Mà bà nói đúng đó.', 'Mà bạn nói đúng đó.', None, B),
    ('Mày thì biết cái gì?', 'Bạn thì biết cái gì?', None, B),
    ('- Mày ở đâu? Vô đây. - Thôi, đi về!', '- Bạn ở đâu? Vô đây. - Thôi, đi về!', None, B),
    ('Cảm ơn em, cảm ơn em rất nhiều!', 'Cảm ơn bạn, cảm ơn bạn rất nhiều!', None, B),
    ('Hai ông ở đâu? Ở đâu ra vậy?', 'Hai bạn ở đâu? Ở đâu ra vậy?', None, B),
    ('Chỉ có mình anh là không biết thôi.', 'Chỉ có mình bạn là không biết thôi.', None, B),
    ('Để tôi ở đây tôi ở với anh.', 'Để tôi ở đây tôi ở với bạn.', T, B),

    # ── 변경 (1인칭 → Tôi) ──
    ('nhưng tao thì không.', 'nhưng tôi thì không.', T, None),
    ('Dạ em biết rồi.', 'Dạ tôi biết rồi.', T, None),
    ('Dạ, con biết rồi.', 'Dạ, tôi biết rồi.', T, None),
    ('Con muốn có hai người.', 'Tôi muốn có hai người.', T, None),
    ('Em không biết gì hết.', 'Tôi không biết gì hết.', T, None),
    ('Em đâu biết đâu.', 'Tôi đâu biết đâu.', T, None),
    ('Em chỉ muốn về.', 'Tôi chỉ muốn về.', T, None),
    ('Và em chỉ có', 'Và tôi chỉ có', T, None),
    ('Con cảm ơn chú!', 'Tôi cảm ơn chú!', T, None),       # chú 유지
    ('Đi về cho tao!', 'Đi về cho tôi!', T, None),
    ('Con nói với ba má rồi.', 'Tôi nói với ba má rồi.', T, None),  # ba má 유지
    ('thì tao cho nó ăn.', 'thì tôi cho nó ăn.', T, None),  # nó 유지
    ('làm gì được tao?', 'làm gì được tôi?', T, None),
    ('Anh không biết nữa.', 'Tôi không biết nữa.', T, None),
    ('Con cảm ơn ba!', 'Tôi cảm ơn ba!', T, None),         # ba 유지
    ('Con đâu phải mẹ đâu.', 'Tôi đâu phải mẹ đâu.', T, None),  # mẹ 유지
    ('Nghe tao nè. Không nghe thằng nào hết.', 'Nghe tôi nè. Không nghe thằng nào hết.', T, None),
    ('- Nói nghe nè, tao nghe nói là - Gì?', '- Nói nghe nè, tôi nghe nói là - Gì?', T, None),
    ('Nhà này không phải là nhà của tao.', 'Nhà này không phải là nhà của tôi.', T, None),
    ('Không muốn thôi, chứ con biết sao giờ.', 'Không muốn thôi, chứ tôi biết sao giờ.', T, None),
    ('Anh đã nói là không có gì mà.', 'Tôi đã nói là không có gì mà.', T, None),

    # ── 변경 (1·2인칭 동시) ──
    ('Em cảm ơn chị.', 'Tôi cảm ơn bạn.', T, B),
    ('Tao nói cho mày nghe.', 'Tôi nói cho bạn nghe.', T, B),
    ('Bây giờ em phải làm sao hả anh?', 'Bây giờ tôi phải làm sao hả bạn?', T, B),
    ('- Vậy tao phải làm cái gì đây? Hả? -', '- Vậy tôi phải làm cái gì đây? Hả? -', T, None),
    ('Không phải là em à? Tôi không biết nữa.', 'Không phải là bạn à? Tôi không biết nữa.', T, B),
    ('Em nghe anh nói nè.', 'Bạn nghe tôi nói nè.', T, B),
    ('Ở đây chỉ có tao với mày thôi.', 'Ở đây chỉ có tôi với bạn thôi.', T, B),
    ('Tao vậy đó, giờ mày làm gì tao?', 'Tôi vậy đó, giờ bạn làm gì tôi?', T, B),

    # ── 변경 (2인칭 복수 → các bạn) ──
    ('Tụi bây đã tới chưa?', 'Các bạn đã tới chưa?', None, BB),
    ('Chúng mày thấy không?', 'Các bạn thấy không?', None, BB),
    ('Thôi, tụi mày đi đi. Tao không đi đâu.', 'Thôi, các bạn đi đi. Tôi không đi đâu.', T, BB),
    ('Thôi, tao không đi đâu. Tụi mày đi đi.', 'Thôi, tôi không đi đâu. Các bạn đi đi.', T, BB),

    # ── 변경 없음 · addr 메타만(이미 Tôi) ──
    ('Tôi không làm được.', 'Tôi không làm được.', T, None),
    ('Không, tôi không thấy.', 'Không, tôi không thấy.', T, None),
    ('Tôi nhiều chuyện quá.', 'Tôi nhiều chuyện quá.', T, None),
    ('Tôi không thấy nha!', 'Tôi không thấy nha!', T, None),
    ('Tôi làm được rồi.', 'Tôi làm được rồi.', T, None),
    ('Tôi không thể ở đây. Tôi phải đi.', 'Tôi không thể ở đây. Tôi phải đi.', T, None),
    ('Tôi cũng không biết tôi nói gì nữa.', 'Tôi cũng không biết tôi nói gì nữa.', T, None),
    ('Tôi có làm gì đâu mà tại tôi?', 'Tôi có làm gì đâu mà tại tôi?', T, None),
    ('Tôi không biết chúng là để làm gì.', 'Tôi không biết chúng là để làm gì.', T, None),
    ('Tôi không nghĩ là chúng ta sẽ làm được.', 'Tôi không nghĩ là chúng ta sẽ làm được.', T, None),
]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--dry', action='store_true')
    a = ap.parse_args()

    data = json.loads(SRC.read_text(encoding='utf-8'))
    sents = data['sentences']
    by_norm = {}
    for s in sents:
        by_norm.setdefault(norm(s['vi']), []).append(s)

    # MAP 키 중복/미존재 검사
    seen = set()
    missing = []
    for orig, *_ in MAP:
        k = norm(orig)
        if k in seen:
            print(f'  [경고] MAP 중복 키: {orig!r}')
        seen.add(k)
        if k not in by_norm:
            missing.append(orig)
    if missing:
        print('  [에러] json 에 없는 MAP 원문:')
        for m in missing:
            print(f'    {m!r}')
        return

    changed, meta_only = [], 0
    for orig, new, self_, other in MAP:
        for s in by_norm[norm(orig)]:
            addr = {}
            if self_:
                addr['self'] = self_
            if other:
                addr['other'] = other
            s['addr'] = addr
            if new != s['vi']:
                s['vi_orig'] = orig
                old_slug = slug(s['vi'])
                s['vi'] = new
                s['changed'] = True
                changed.append((orig, new, old_slug, slug(new)))
            else:
                meta_only += 1

    # 미커버 위험 토큰 점검(놓친 호칭 있나)
    risky = re.compile(r'\b(mày|tao|tụi mày|chúng mày|tụi bây)\b', re.IGNORECASE)
    leftover = [s['vi'] for s in sents
                if 'changed' not in s and risky.search(s['vi'])]

    print(f'변경 {len(changed)}개 · addr메타만 {meta_only}개 · 총 MAP {len(MAP)}')
    if leftover:
        print(f'  [점검] 미변경인데 mày/tao 류 남은 문장 {len(leftover)}:')
        for v in leftover:
            print(f'    {v!r}')
    if a.dry:
        for o, n, os_, ns in changed[:999]:
            print(f'  {os_}.mp3 → {ns}.mp3   {o!r} → {n!r}')
        return

    SRC.write_text(json.dumps(data, ensure_ascii=False, indent=2) + '\n',
                   encoding='utf-8')
    # 재합성 대상(새 슬러그) 목록 저장
    rpt = ROOT / 'assets/data/sentences/_address_changed.txt'
    rpt.write_text('\n'.join(f'{ns}\t{n}' for _, n, _, ns in changed) + '\n',
                   encoding='utf-8')
    print(f'저장: {SRC.name}, {rpt.name} (재합성 대상 {len(changed)})')


if __name__ == '__main__':
    main()
