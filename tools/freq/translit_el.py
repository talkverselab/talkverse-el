#!/usr/bin/env python3
"""그리스어 낱말 → 한글 발음(현대 그리스어). 강세 표시는 하지 않는다.
규칙: π·τ 는 된소리(ㅃ·ㄸ, 모음 없이 자음끼리 붙으면 프·트), κ 는 ㄲ(자음 앞·끝은 크), θ 는 ㅆ, χ 는 ㅎ, β 는 ㅂ, δ 는 ㄷ, γ 는 ㄱ(ε·ι 소리 앞에서는 「이」 반모음).
μπ·ντ·γκ 는 첫머리에서 ㅂ·ㄷ·ㄱ, 가운데서 ㅁㅂ·ㄴㄷ·ㅇㄱ. αυ·ευ 는 무성 자음 앞·끝에서 「아프·에프」, 그 밖에 「아브·에브」.
모음 사이 λ 는 앞 음절 받침 ㄹ + ㄹ(καλημέρα → 칼리메라). 낱말 끝 ν 는 받침 ㄴ.
  python3 translit_el.py <낱말…>
"""
import sys, unicodedata

ACC = str.maketrans('άέήίόύώ', 'αεηιουω')
VOICELESS = set('θκξπστφχψ')
FRONT = ('e', 'i')
ONSET = {'v': 'ㅂ', 'b': 'ㅂ', 'ɣ': 'ㄱ', 'g': 'ㄱ', 'ð': 'ㄷ', 'd': 'ㄷ', 'z': 'ㅈ', 'dz': 'ㅈ', 'θ': 'ㅆ', 'k': 'ㄲ', 'l': 'ㄹ', 'm': 'ㅁ',
         'n': 'ㄴ', 'p': 'ㅃ', 'r': 'ㄹ', 's': 'ㅅ', 't': 'ㄸ', 'f': 'ㅍ', 'x': 'ㅎ', 'ts': 'ㅊ', 'ŋ': 'ㅇ'}
CHO = 'ㄱㄲㄴㄷㄸㄹㅁㅂㅃㅅㅆㅇㅈㅉㅊㅋㅌㅍㅎ'
JUNG = 'ㅏㅐㅑㅒㅓㅔㅕㅖㅗㅘㅙㅚㅛㅜㅝㅞㅟㅠㅡㅢㅣ'
JONG = ['', 'ㄱ', 'ㄲ', 'ㄳ', 'ㄴ', 'ㄵ', 'ㄶ', 'ㄷ', 'ㄹ', 'ㄺ', 'ㄻ', 'ㄼ', 'ㄽ', 'ㄾ', 'ㄿ', 'ㅀ', 'ㅁ', 'ㅂ', 'ㅄ', 'ㅅ', 'ㅆ', 'ㅇ', 'ㅈ', 'ㅊ', 'ㅋ', 'ㅌ', 'ㅍ', 'ㅎ']
VOW = {'a': 'ㅏ', 'e': 'ㅔ', 'i': 'ㅣ', 'o': 'ㅗ', 'u': 'ㅜ', 'ɯ': 'ㅡ', 'ja': 'ㅑ', 'je': 'ㅖ', 'jo': 'ㅛ', 'ju': 'ㅠ', 'ji': 'ㅣ'}


def syl(c, v, j=''):
    return chr(0xAC00 + (CHO.index(c) * 21 + JUNG.index(v)) * 28 + JONG.index(j))


def phonemes(word):
    w = unicodedata.normalize('NFC', word.lower())
    out, i, n = [], 0, len(w)
    hiatus = set()  # 강세가 있는 「이」 — 뒤 모음과 줄여 읽지 않는다
    plain = w.translate(ACC)
    while i < n:
        c, p = w[i], plain[i]
        nx = plain[i + 1] if i + 1 < n else ''
        nx_raw = w[i + 1] if i + 1 < n else ''
        nn = plain[i + 2] if i + 2 < n else ''
        start = not out
        if p in 'αεο' and nx == 'υ' and nx_raw not in 'ϋΰ':
            if p == 'ο':
                out.append(('V', 'u')); i += 2; continue
            out.append(('V', 'a' if p == 'α' else 'e'))
            out.append(('C', 'f' if (nn == '' or nn in VOICELESS) else 'v')); i += 2; continue
        if p == 'η' and nx == 'υ':
            out.append(('V', 'i')); out.append(('C', 'f' if (nn == '' or nn in VOICELESS) else 'v')); i += 2; continue
        if p in 'αεου' and nx == 'ι' and nx_raw not in 'ϊΐ' and c not in 'άέόύ':
            out.append(('V', 'e' if p == 'α' else 'i')); i += 2; continue
        if p == 'ε' and nx == 'ι' and nx_raw not in 'ϊΐ' and c != 'έ':
            out.append(('V', 'i')); i += 2; continue
        if p in 'ιηυϊϋΐΰ' or c in 'ϊϋΐΰ':
            out.append(('V', 'i')); i += 1; continue
        if p in 'αεοω':
            out.append(('V', {'α': 'a', 'ε': 'e', 'ο': 'o', 'ω': 'o'}[p])); i += 1; continue
        two = p + nx
        if two == 'μπ':
            out += [('C', 'b')] if start else [('C', 'm'), ('C', 'b')]; i += 2; continue
        if two == 'ντ':
            out += [('C', 'd')] if start else [('C', 'n'), ('C', 'd')]; i += 2; continue
        if two == 'γκ':
            out += [('C', 'g')] if start else [('C', 'ŋ'), ('C', 'g')]; i += 2; continue
        if two == 'γγ':
            out += [('C', 'ŋ'), ('C', 'g')]; i += 2; continue
        if two in ('γχ', 'γξ'):
            out.append(('C', 'ŋ')); i += 1; continue
        if two == 'τσ':
            out.append(('C', 'ts')); i += 2; continue
        if two == 'τζ':
            out.append(('C', 'dz')); i += 2; continue
        if p == nx and p in 'βλσςτπκμνρ':
            i += 1; continue
        if p == 'γ':
            # ε·ι 소리 앞 = 반모음 j
            rest = plain[i + 1:i + 3]
            if rest[:1] in ('ε', 'ι', 'η', 'υ') or rest in ('ει', 'οι', 'αι'):
                out.append(('C', 'j'))
                if nx_raw in 'ίήύ' or (rest in ('ει', 'οι') and w[i + 2] == 'ί'):
                    hiatus.add(len(out))
                i += 1; continue
            out.append(('C', 'ɣ')); i += 1; continue
        m = {'β': 'v', 'δ': 'ð', 'ζ': 'z', 'θ': 'θ', 'κ': 'k', 'λ': 'l', 'μ': 'm', 'ν': 'n', 'π': 'p', 'ρ': 'r', 'σ': 's', 'ς': 's',
             'τ': 't', 'φ': 'f', 'χ': 'x'}.get(p)
        if m:
            out.append(('C', m)); i += 1; continue
        if p == 'ξ':
            out += [('C', 'k'), ('C', 's')]; i += 1; continue
        if p == 'ψ':
            out += [('C', 'p'), ('C', 's')]; i += 1; continue
        i += 1
    # j + i(반모음 뒤 ι) + 모음: γιατί → j a. 강세가 그 ι 에 있으면 줄지 않는다: υγεία → 이이아, ψυγείο → 프시이오
    res = []
    for k, (t, v) in enumerate(out):
        if t == 'V' and v == 'i' and res and res[-1] == ('C', 'j') and k not in hiatus and k + 1 < len(out) and out[k + 1][0] == 'V':
            continue
        res.append((t, v))
    return res


def hangul(word):
    ph = phonemes(word)
    sy = []          # [cho, jung, jong]
    i, n = 0, len(ph)
    while i < n:
        t, v = ph[i]
        if t == 'V':
            sy.append(['ㅇ', VOW[v], '']); i += 1; continue
        nxt = ph[i + 1] if i + 1 < n else None
        if v == 'j':
            if nxt and nxt[0] == 'V':
                sy.append(['ㅇ', VOW.get('j' + nxt[1], VOW[nxt[1]]), '']); i += 2; continue
            sy.append(['ㅇ', 'ㅣ', '']); i += 1; continue
        if nxt and nxt[0] == 'V':
            if v == 'l' and sy and sy[-1][2] == '' and i > 0 and (ph[i - 1][0] == 'V' or sy[-1][1] == 'ㅡ'):
                sy[-1][2] = 'ㄹ'
            sy.append([ONSET[v], VOW[nxt[1]], '']); i += 2; continue
        # 자음 뒤에 모음이 없다(자음 앞·낱말 끝)
        prev_v = sy and sy[-1][2] == '' and i > 0 and ph[i - 1][0] == 'V'
        follow = nxt[1] if nxt else ''
        if prev_v and v in ('n', 'm', 'ŋ', 'l'):
            sy[-1][2] = {'n': 'ㄴ', 'm': 'ㅁ', 'ŋ': 'ㅇ', 'l': 'ㄹ'}[v]; i += 1; continue
        if prev_v and v == 'k' and follow in ('t', 's', 'θ'):
            sy[-1][2] = 'ㄱ'; i += 1; continue
        if prev_v and v == 'p' and follow in ('t', 's', 'θ'):
            sy[-1][2] = 'ㅂ'; i += 1; continue
        if v == 'ŋ':
            sy.append(['ㅇ', 'ㅡ', 'ㅇ']) if not sy else sy[-1].__setitem__(2, sy[-1][2] or 'ㅇ'); i += 1; continue
        sy.append([{'p': 'ㅍ', 't': 'ㅌ', 'k': 'ㅋ'}.get(v, ONSET[v]), 'ㅡ', '']); i += 1
    return ''.join(syl(*s) for s in sy)


if __name__ == '__main__':
    for w in sys.argv[1:]:
        print(w, hangul(w))
