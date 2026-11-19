"""vi_r2_dialogues.json 은 손으로 맞춘 촘촘한 꼴(편 머리 한 줄 · 대사 한 줄씩) — 같은 꼴로 다시 쓴다."""
import json


def dump(d):
    j = lambda v: json.dumps(v, ensure_ascii=False)  # noqa: E731
    top = [f'  {j(k)}: {j(v)}' for k, v in d.items() if k != 'dialogues']
    eps = []
    for x in d['dialogues']:
        head = ', '.join(f'{j(k)}: {j(v)}' for k, v in x.items() if k != 'lines')
        lines = ',\n'.join('        ' + json.dumps(l, ensure_ascii=False, separators=(',', ':')) for l in x['lines'])
        eps.append(f'    {{ {head},\n      "lines": [\n{lines}\n      ]\n    }}')
    return '{\n' + ',\n'.join(top + ['  "dialogues": [\n' + ',\n'.join(eps) + '\n  ]']) + '\n}\n'
