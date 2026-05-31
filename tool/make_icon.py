# -*- coding: utf-8 -*-
"""Talkverse 앱 아이콘 생성: 흰 배경 + "Tv" 진보라→연보라 세로 그라데이션."""
import os
from PIL import Image, ImageDraw, ImageFont

SIZE = 1024
OUT_DIR = "assets/icon"
os.makedirs(OUT_DIR, exist_ok=True)

# 배경: 연한 자주색 보라 그라데이션, 글자: 흰색
BG_TOP = (155, 111, 176)  # #9B6FB0 연한 자주
BG_BOT = (199, 155, 214)  # #C79BD6 더 연한 라일락
TEXT = (255, 255, 255)


def find_font(size):
    # 더 뚱뚱한(블랙/헤비) 폰트 우선
    candidates = [
        "C:/Windows/Fonts/ariblk.ttf",   # Arial Black (가장 뚱뚱)
        "C:/Windows/Fonts/seguibl.ttf",  # Segoe UI Black
        "C:/Windows/Fonts/arialbd.ttf",
        "C:/Windows/Fonts/segoeuib.ttf",
    ]
    for p in candidates:
        if os.path.exists(p):
            return ImageFont.truetype(p, size)
    return ImageFont.load_default()


def vgrad(w, h, top, bot):
    """세로 그라데이션 RGBA 이미지."""
    img = Image.new("RGBA", (w, h))
    px = img.load()
    for y in range(h):
        t = y / (h - 1)
        r = int(top[0] + (bot[0] - top[0]) * t)
        g = int(top[1] + (bot[1] - top[1]) * t)
        b = int(top[2] + (bot[2] - top[2]) * t)
        for x in range(w):
            px[x, y] = (r, g, b, 255)
    return img


def text_mask(text, font, w, h):
    mask = Image.new("L", (w, h), 0)
    md = ImageDraw.Draw(mask)
    bbox = md.textbbox((0, 0), text, font=font)
    tw, th = bbox[2] - bbox[0], bbox[3] - bbox[1]
    tx = (w - tw) / 2 - bbox[0]
    ty = (h - th) / 2 - bbox[1]
    md.text((tx, ty), text, fill=255, font=font)
    return mask


def main():
    # 풀아이콘: 자주색 그라데이션 배경 + 흰 "Tv" (더 뚱뚱한 폰트)
    img = vgrad(SIZE, SIZE, BG_TOP, BG_BOT)
    mask = text_mask("Tv", find_font(int(SIZE * 0.60)), SIZE, SIZE)
    white = Image.new("RGBA", (SIZE, SIZE), TEXT + (255,))
    img.paste(white, (0, 0), mask)
    full = os.path.join(OUT_DIR, "talkverse_icon.png")
    img.convert("RGBA").save(full)

    # adaptive foreground: 투명 배경 + 흰 Tv (배경은 자주색을 별도 지정)
    fg = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    fmask = text_mask("Tv", find_font(int(SIZE * 0.46)), SIZE, SIZE)
    fg.paste(white, (0, 0), fmask)
    fg.save(os.path.join(OUT_DIR, "talkverse_icon_fg.png"))
    print("saved:", full)


main()
