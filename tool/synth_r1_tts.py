# -*- coding: utf-8 -*-
"""R1 문장 TTS 합성 (edge-tts, 무료 뉴럴 보이스).

파일명은 베트남어 원어 슬러그(lib/core/speech_service.dart 와 동일 규칙).
출력: assets/audio/{slug}.mp3  (이미 있으면 건너뜀 → --force 로 재생성)

사용:
  python tool/synth_r1_tts.py                 # R1 200개, 여성 HoaiMy
  python tool/synth_r1_tts.py --voice male    # 남성 NamMinh
  python tool/synth_r1_tts.py --force         # 기존 파일 덮어쓰기
"""
import argparse
import asyncio
import json
import re
import sys
from pathlib import Path

import edge_tts

ROOT = Path(__file__).resolve().parent.parent
# 북부(하노이) 여성 — edge-tts. 지역/성별 분리 보관.
AUDIO = ROOT / 'assets' / 'audio' / 'north' / 'female'
PUNCT = re.compile(r'[\\/?!.,;:"*<>|…“”\'`()\[\]{}]')
WS = re.compile(r'\s+')
VOICES = {'female': 'vi-VN-HoaiMyNeural', 'male': 'vi-VN-NamMinhNeural'}


def slug(vi: str) -> str:
    s = PUNCT.sub('', vi.strip())
    return WS.sub('_', s)


def load_sentences():
    p = ROOT / 'assets/data/sentences/vi_r1_sentences.json'
    return json.loads(p.read_text(encoding='utf-8'))['sentences']


async def synth_one(sem, voice, vi, out: Path, rate: str, tries: int = 4):
    async with sem:
        last = None
        for t in range(tries):
            try:
                c = edge_tts.Communicate(vi, voice, rate=rate)
                await c.save(str(out))
                if out.exists() and out.stat().st_size > 0:
                    return out.name
            except Exception as e:  # NoAudioReceived 등 간헐 오류 → 재시도
                last = e
            await asyncio.sleep(0.8 * (t + 1))
        return f'[실패] {vi!r}: {last}'


async def run(voice, force, rate, limit):
    AUDIO.mkdir(parents=True, exist_ok=True)
    seen = {}
    for s in load_sentences():
        seen.setdefault(slug(s['vi']), s['vi'])  # 중복 슬러그 제거
    items = list(seen.items())
    if limit:
        items = items[:limit]
    sem = asyncio.Semaphore(6)
    todo, skipped = [], 0
    for sl, vi in items:
        out = AUDIO / f'{sl}.mp3'
        if out.exists() and not force:
            skipped += 1
            continue
        todo.append(synth_one(sem, voice, vi, out, rate))
    print(f'voice={voice} todo={len(todo)} skip={skipped} (총 {len(items)})')
    done = fail = 0
    for fut in asyncio.as_completed(todo):
        name = await fut
        done += 1
        if name and name.startswith('[실패]'):
            fail += 1
            print(f'  {name}')
        if done % 20 == 0 or done == len(todo):
            print(f'  {done}/{len(todo)}  실패 {fail}  ({name})')
    print(f'완료 (실패 {fail})')


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--voice', choices=list(VOICES), default='female')
    ap.add_argument('--force', action='store_true')
    ap.add_argument('--rate', default='-8%', help='말 속도 (학습용 약간 느리게)')
    ap.add_argument('--limit', type=int, default=0)
    a = ap.parse_args()
    asyncio.run(run(VOICES[a.voice], a.force, a.rate, a.limit))


if __name__ == '__main__':
    sys.exit(main())
