#!/usr/bin/env python3
"""절벽구간 끝 순위 계산(2026-12-01 사용자 확정 방식). 어느 언어든 빈도표 CSV(열: word,freq — 빈도 내림차순) 하나면 된다.

  python3 tools/freq/cliff_levels.py <빈도표.csv> [--json]

끊는 법(끝 순위 = 문턱을 넘기 직전 순위):
  ① 전체 빈도 합의 55%·60%            → L0A·L0B 끝
  ② L0 를 뺀 나머지를 100% 로 놓고 55%  → L1 끝
  ③ L0·L1 을 뺀 나머지를 100% 로 놓고 60·70·80% → L2·L3·L4 끝(55~60% 좁은 구간은 L2 에 합침)
출력: 구간 · 순위 범위 · 낱말 수 · 덮는 몫(%p) · 전체 누적(%) · 낱말 100개당 %p(경사도)
"""
import csv, json, sys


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
    l2, l3, l4 = ends(f, l1, [60, 70, 80])
    return list(zip(['L0A', 'L0B', 'L1', 'L2', 'L3', 'L4'], [a, b, l1, l2, l3, l4]))


if __name__ == '__main__':
    rows = list(csv.DictReader(open(sys.argv[1], encoding='utf-8-sig')))
    f = [int(r['freq']) for r in rows]
    tot, prev, out = sum(f), 0, []
    for name, end in levels(f):
        share = sum(f[prev:end]) / tot * 100
        out.append({'level': name, 'from': prev + 1, 'to': end, 'words': end - prev, 'share': round(share, 2),
                    'cum': round(sum(f[:end]) / tot * 100, 2), 'per100': round(share / (end - prev) * 100, 2)})
        prev = end
    if '--json' in sys.argv:
        print(json.dumps(out, ensure_ascii=False))
    else:
        for o in out:
            print(f"{o['level']:4} {o['from']:>5}~{o['to']:<5} {o['words']:>4}개  {o['share']:>5}%p  누적 {o['cum']:>5}%  100개당 {o['per100']}")
