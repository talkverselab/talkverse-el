# -*- coding: utf-8 -*-
"""branding/icons/A-vietnamese.svg 를 Pillow로 재현해 런처 아이콘 PNG 생성.

SVG 사양(1024² viewBox):
  - 배경 라운드 사각 rx224, fill #C7FFD6 (daydream green2)
  - 다크 그룹 #232323: 말풍선 rect x96 y88 w832 h720 rx180 + 꼬리 삼각형
  - 흰 "Vt" Arial Black, font-size 380, 중앙(512,436), fill #FCFCF8

출력:
  assets/icon/vi_icon.png     (전체 아이콘: 배경+말풍선+Vt) — legacy/iOS
  assets/icon/vi_icon_fg.png  (전경: 말풍선+Vt만, 투명배경, adaptive 세이프존 ~70%)
"""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / 'assets' / 'icon'
OUT.mkdir(parents=True, exist_ok=True)

S = 1024
BG = (199, 255, 214, 255)      # #C7FFD6
DARK = (35, 35, 35, 255)       # #232323
WHITE = (252, 252, 248, 255)   # #FCFCF8

# Arial Black (Windows 기본). 없으면 굵은 폴백.
def load_font(px):
    for name in ('ariblk.ttf', 'arialbd.ttf', 'segoeuib.ttf'):
        try:
            return ImageFont.truetype(name, px)
        except OSError:
            continue
    return ImageFont.load_default()


def draw_bubble(d: ImageDraw.ImageDraw, ox=0, oy=0):
    """말풍선(라운드 rect) + 꼬리 삼각형 + Vt 텍스트를 그린다."""
    # 말풍선 본체
    d.rounded_rectangle([96 + ox, 88 + oy, 96 + 832 + ox, 88 + 720 + oy],
                        radius=180, fill=DARK)
    # 꼬리: M298 770 L240 908 L440 784 Z
    d.polygon([(298 + ox, 770 + oy), (240 + ox, 908 + oy), (440 + ox, 784 + oy)],
              fill=DARK)
    # "Vt" — 말풍선 중앙(시각 중심 y=436)
    f = load_font(380)
    txt = 'Vt'
    bbox = d.textbbox((0, 0), txt, font=f)
    tw = bbox[2] - bbox[0]
    th = bbox[3] - bbox[1]
    tx = 512 + ox - tw / 2 - bbox[0]
    ty = 436 + oy - th / 2 - bbox[1]
    d.text((tx, ty), txt, font=f, fill=WHITE)


def build_full():
    img = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle([0, 0, S, S], radius=224, fill=BG)
    draw_bubble(d)
    img.save(OUT / 'vi_icon.png')
    print('saved vi_icon.png')


def build_foreground():
    """adaptive 전경: 말풍선+Vt만 투명배경. 세이프존 위해 ~70%로 축소·중앙."""
    big = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(big)
    draw_bubble(d)
    # 내용 경계(대략 x96~928, y88~908)를 잡아 정사각 크롭
    bbox = big.getbbox()  # (l,t,r,b)
    content = big.crop(bbox)
    # 정사각 캔버스에 패딩
    cw, ch = content.size
    side = max(cw, ch)
    sq = Image.new('RGBA', (side, side), (0, 0, 0, 0))
    sq.paste(content, ((side - cw) // 2, (side - ch) // 2))
    # 세이프존: 1024 중 70% 차지
    target = int(S * 0.70)
    sq = sq.resize((target, target), Image.LANCZOS)
    fg = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    off = (S - target) // 2
    fg.paste(sq, (off, off), sq)
    fg.save(OUT / 'vi_icon_fg.png')
    print('saved vi_icon_fg.png')


if __name__ == '__main__':
    build_full()
    build_foreground()
