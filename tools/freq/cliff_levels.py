#!/usr/bin/env python3
"""절벽구간 끝 순위 계산(2026-12-02 사용자 확정 방식). 빈도표 CSV(열: word,freq — 빈도 내림차순, **낱말 단위**) 하나면 된다.
낱말 단위 = 그 언어의 낱말 하나를 1개로(베트남어 cà phê = 1개 — 띄어 쓴 음절로 세지 않는다).

  python3 tools/freq/cliff_levels.py <빈도표.csv> [--json]

끊는 법(끝 순위 = 문턱을 넘기 직전 순위):
  L0  : 전체 빈도 합의 60%(안쪽 55% 자리는 계산에만 씀 — 화면·자료에는 L0 하나, 12-03 통합)
  L1  : L0 를 뺀 나머지를 100% 로 놓고 55%
  L2·L3 : L0·L1 을 뺀 나머지를 100% 로 놓고 60% 까지를 덮는 몫이 같게 둘로(30% · 60%)
  L4  : 그 뒤 낱말 1,200개. L4 끝이 학습 범위의 끝이고 그 뒤는 「학습범위 밖」.
출력: 구간 · 순위 범위 · 낱말 수 · 덮는 몫(%p) · 전체 누적(%) · 낱말 100개당 %p(경사도)
"""
import csv, json, sys

L4_WORDS = 1200


def ends(f, start, targets):
    base, s, out, ti = sum(f[start:]), 0, [], 0
    for i in range(start, len(f)):
        s += f[i]
        while ti < len(targets) and s / base * 100 >= targets[ti]:
            out.append(i); ti += 1      # i = 넘기 직전 순위(1부터 셈)
    return out


def levels(f):
    a, b = ends(f, 0, [55, 60])
    (l1,) = ends(f, b, [55])
    l2, l3 = ends(f, l1, [30, 60])
    return list(zip(['L0A', 'L0B', 'L1', 'L2', 'L3', 'L4'], [a, b, l1, l2, l3, min(l3 + L4_WORDS, len(f))]))


def table(f):
    tot, prev, out = sum(f), 0, []
    for name, end in levels(f):
        share = sum(f[prev:end]) / tot * 100
        out.append({'level': name, 'from': prev + 1, 'to': end, 'words': end - prev, 'share': round(share, 2),
                    'cum': round(sum(f[:end]) / tot * 100, 2), 'per100': round(share / (end - prev) * 100, 2)})
        prev = end
    return out


if __name__ == '__main__':
    rows = list(csv.DictReader(open(sys.argv[1], encoding='utf-8-sig')))
    out = table([int(r['freq']) for r in rows])
    if '--json' in sys.argv:
        print(json.dumps(out, ensure_ascii=False))
    else:
        for o in out:
            print(f"{o['level']:4} {o['from']:>5}~{o['to']:<5} {o['words']:>4}개  {o['share']:>5}%p  누적 {o['cum']:>5}%  100개당 {o['per100']}")
