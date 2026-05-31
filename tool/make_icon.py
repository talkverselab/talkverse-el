# -*- coding: utf-8 -*-
"""Talkverse 앱 아이콘 생성: 흰 배경 + "Tv" 진보라→연보라 세로 그라데이션."""
import os
from PIL import Image, ImageDraw, ImageFont

SIZE = 1024
OUT_DIR = "assets/icon"
os.makedirs(OUT_DIR, exist_ok=True)

# 색 (진보라 → 연보라)
TOP = (42, 26, 94)      # #2A1A5E violetDeep
BOT = (196, 176, 255)   # #C4B0FF violetLight


def find_font(size):
    candidates = [
        "C:/Windows/Fonts/arialbd.ttf",
        "C:/Windows/Fonts/segoeuib.ttf",
        "C:/Windows/Fonts/ariblk.ttf",
        "C:/Windows/Fonts/calibrib.ttf",
    ]
    for p in candidates:
        if os.path.exists(p):
            return ImageFont.truetype(p, size)
    return ImageFont.load_default()


def gradient_text(text, font, w, h):
    """텍스트 모양 마스크에 세로 그라데이션을 채워 RGBA 이미지 반환."""
    # 텍스트 마스크
    mask = Image.new("L", (w, h), 0)
    md = ImageDraw.Draw(mask)
    bbox = md.textbbox((0, 0), text, font=font)
    tw, th = bbox[2] - bbox[0], bbox[3] - bbox[1]
    tx = (w - tw) / 2 - bbox[0]
    ty = (h - th) / 2 - bbox[1]
    md.text((tx, ty), text, fill=255, font=font)

    # 세로 그라데이션
    grad = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    gp = grad.load()
    for y in range(h):
        t = y / (h - 1)
        r = int(TOP[0] + (BOT[0] - TOP[0]) * t)
        g = int(TOP[1] + (BOT[1] - TOP[1]) * t)
        b = int(TOP[2] + (BOT[2] - TOP[2]) * t)
        for x in range(w):
            gp[x, y] = (r, g, b, 255)
    grad.putalpha(mask)
    return grad


def main():
    # 흰 배경(라운드 사각형 느낌은 런처가 마스킹하므로 풀 화이트)
    img = Image.new("RGBA", (SIZE, SIZE), (255, 255, 255, 255))
    font = find_font(int(SIZE * 0.55))
    txt = gradient_text("Tv", font, SIZE, SIZE)
    img.alpha_composite(txt)

    full = os.path.join(OUT_DIR, "talkverse_icon.png")
    img.convert("RGBA").save(full)
    # 둥근 배경 버전(adaptive foreground용: 투명 배경 + Tv만)
    fg = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    font2 = find_font(int(SIZE * 0.42))
    fg.alpha_composite(gradient_text("Tv", font2, SIZE, SIZE))
    fg.save(os.path.join(OUT_DIR, "talkverse_icon_fg.png"))
    print("saved:", full)


main()
