# -*- coding: utf-8 -*-
"""한글 독음을 남부(사이공) 발음으로 정정.

북부↔남부 자음 차이만 초성 교체로 반영(모음·종성은 유지):
  - r  → ㄹ    (북부 z계열 ㅈ/ㅉ/ㅊ 로 적힌 것을 교정. rồi 조이→로이, riêng 지엥→리엥)
  - d, gi → ㅇ(y)  (북부 ㅈ/ㄷ 로 적힌 것을 교정 + 모음에 y활음 부여.
                    dạ 자→야, giờ 저→여, giỏi 조이→요이, dễ 제→예, da 다→야)
  - đ, v 등은 건드리지 않음(v는 ㅂ 유지).

정렬: read 는 vi 를 공백 단어 단위로 옮겨 적었으므로, 토큰 수가 같을 때만
각 (vi단어, read토큰) 쌍을 맞춰 vi 초성에 따라 read 토큰의 **첫 음절 초성만** 교체.
토큰 수가 안 맞으면 원본 유지(수동 검토 대상).
"""
import re

_SBASE = 0xAC00
_GLIDE = {0: 2, 4: 6, 8: 12, 13: 17, 1: 3, 5: 7}  # ㅏ→ㅑ ㅓ→ㅕ ㅗ→ㅛ ㅜ→ㅠ ㅐ→ㅒ ㅔ→ㅖ
_Z = {12, 13, 14}          # ㅈ ㅉ ㅊ
_DZ = {12, 13, 14, 3, 4}   # + ㄷ ㄸ
_GI_I = set('iìíỉĩị')


def _first_syl(token, mode):
    if not token:
        return token
    si = ord(token[0]) - _SBASE
    if si < 0 or si >= 11172:
        return token  # 첫 글자가 완성형 한글이 아님
    l, v, t = si // 588, (si // 28) % 21, si % 28
    if mode == 'r':
        if l in _Z:
            l = 5  # ㄹ
    else:  # 'y' (d/gi)
        if l in _DZ:
            l = 11  # ㅇ
            v = _GLIDE.get(v, v)
    return chr(_SBASE + (l * 21 + v) * 28 + t) + token[1:]


def fix_read(vi, read):
    """(정정된 read, 정렬성공여부) 반환."""
    vt, rt = vi.split(), read.split()
    if len(vt) != len(rt):
        return read, False
    out = []
    for w, r in zip(vt, rt):
        wl = w.strip('.,!?…"\'') .lower()
        if not wl:
            out.append(r)
            continue
        is_gi = wl[0] == 'g' and len(wl) > 1 and wl[1] in _GI_I
        is_d = wl[0] == 'd'   # ASCII d (đ 는 U+0111 이라 제외됨)
        is_r = wl[0] == 'r'
        if is_r:
            out.append(_first_syl(r, 'r'))
        elif is_gi or is_d:
            out.append(_first_syl(r, 'y'))
        else:
            out.append(r)
    return ' '.join(out), True


if __name__ == '__main__':  # 간이 테스트
    for vi, rd in [('Dạ được chứ!', '자 득 쯔!'),
                   ('Anh bao lâu rồi?', '안 바오 러우 조이?'),
                   ('em giỏi quá', '엠 조이 꽈'),
                   ('nét riêng', '넷 지엥'),
                   ('Da em đẹp', '다 엠 데쁘')]:
        print(vi, '/', rd, '→', fix_read(vi, rd)[0])
