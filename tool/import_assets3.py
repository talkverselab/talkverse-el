# Talkverse vi — GPT 생성 캐릭터/무기 PNG를 앱 스프라이트로 변환.
# - 흰 배경(거의 #FFFFFF)을 테두리에서 flood-fill로 제거 → 투명화 (무기 내부 흰 하이라이트는 보존).
# - 무기 시트는 색상 콘텐츠 기준 컬럼 분할로 5개 무기 추출.
# 사용: python tool/import_assets3.py
import os
import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))  # 스크립트 위치 기준(경로 독립)
CHAR_SRC = r"C:\Users\Johnjeon\Desktop\5a5bad5d-0d50-41a7-9228-f56d4878a081.png"
WEAP_SRC = r"C:\Users\Johnjeon\Desktop\ebcecf5a-038f-4802-adab-ded917cc11d2.png"
CHAR_DIR = os.path.join(ROOT, "assets", "character")
WEAP_DIR = os.path.join(ROOT, "assets", "weapons")
os.makedirs(CHAR_DIR, exist_ok=True)
os.makedirs(WEAP_DIR, exist_ok=True)


def remove_white_bg(rgb):
    """테두리에 연결된 near-white 영역만 투명화. 내부 흰 하이라이트는 유지."""
    arr = np.array(rgb).astype(int)
    mn = arr.min(axis=2)
    mx = arr.max(axis=2)
    nearwhite = (mn > 232) & ((mx - mn) < 14)  # 밝고 무채색 = 배경 후보
    lbl, n = ndimage.label(nearwhite)
    border = set(lbl[0, :]) | set(lbl[-1, :]) | set(lbl[:, 0]) | set(lbl[:, -1])
    border.discard(0)
    bg = np.isin(lbl, list(border))  # 테두리에 닿은 흰 덩어리만 진짜 배경
    alpha = np.where(bg, 0, 255).astype(np.uint8)
    out = np.dstack([np.array(rgb).astype(np.uint8), alpha])
    return Image.fromarray(out, "RGBA"), ~bg  # (RGBA, 콘텐츠 마스크)


def crop_to_content(img, mask):
    ys, xs = np.where(mask)
    return img.crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1))


# 1) 캐릭터
ch_rgb = Image.open(CHAR_SRC).convert("RGB")
ch_rgba, ch_mask = remove_white_bg(ch_rgb)
crop_to_content(ch_rgba, ch_mask).save(os.path.join(CHAR_DIR, "comet_ranger.png"))
print("character saved")

# 2) 무기 시트 → 5개 컬럼 분할.
#    분할은 "강한 색상" 마스크(채도/명도)로 — 무기 사이 약한 흰 글로우는 무시해 5개가 안 뭉치게.
#    투명화·크롭은 배경 제거 결과(글로우 포함)로 — 무기 본체+글로우를 온전히 살림.
wp_rgb = Image.open(WEAP_SRC).convert("RGB")
wp_rgba, wp_mask = remove_white_bg(wp_rgb)
hsv = np.array(wp_rgb.convert("HSV")).astype(int)
strong = (hsv[:, :, 1] > 45) | (hsv[:, :, 2] < 170)  # 채도 높거나(컬러) 어두운(테두리) = 무기 본체
W = wp_mask.shape[1]
colcnt = strong.sum(axis=0)
active = colcnt > 10
GAP = 12  # 무기 사이 최소 간격(실측 ≥19)보다 작게 → 병합 안 함
runs = []
x = 0
while x < W:
    if active[x]:
        x0 = x
        while x < W and active[x]:
            x += 1
        if runs and x0 - runs[-1][1] <= GAP:
            runs[-1][1] = x
        else:
            runs.append([x0, x])
    else:
        x += 1
print("segments:", len(runs), runs)

names = ["w1_staff", "w2_sword", "w3_axe", "w4_scimitar", "w5_grandstaff"]
PAD = 6
for i, (x0, x1) in enumerate(runs[:5]):
    seg_rgba = wp_rgba.crop((max(0, x0 - PAD), 0, min(W, x1 + PAD), wp_mask.shape[0]))
    seg_mask = wp_mask[:, max(0, x0 - PAD):min(W, x1 + PAD)]
    crop_to_content(seg_rgba, seg_mask).save(os.path.join(WEAP_DIR, names[i] + ".png"))
    print("weapon", names[i])
print("DONE_IMPORT")
