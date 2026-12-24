"""잼민이 12/24 그림 묶음 중 1층에서 보이는 3장을 잘라 게임 그림으로 만들어요.

usage: python3 -I tool/art/art_1224.py IN_DIR assets/sprites
IN_DIR 안 파일(드라이브 이름 그대로):
  start_room_props.png  빈 시작 방 장식(층 표시 바닥 문양 6개, 등불 기둥, 벤치, 촛대 선반, 양탄자, 구석 돌무더기 4개)
  ui_boss_bar.png       보스 체력 막대 틀, 채움 3색(빨강·청록·크림), 이름판, 해골·왕관 해골
  floor_banner.png      층 바뀜 안내 판(보통 / 서리)
시트는 크게 그려져 있어서 조각마다 게임 크기(프롬프트에 적은 크기)로 줄여요.
"""
import os
import sys

import cv2
import numpy as np
from PIL import Image, ImageOps

IN, OUT = sys.argv[1], sys.argv[2]
os.makedirs(OUT, exist_ok=True)


def keyed(name):
    """마젠타 바탕을 투명하게, 가장자리 분홍 번짐을 빼요(art_batch2.py와 같은 방법)."""
    a = np.array(Image.open(os.path.join(IN, name)).convert("RGBA")).astype(int)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    bg = (r > 110) & (b > 110) & (r - g > 55) & (b - g > 55)
    band = bg.copy()
    for d in range(1, 4):
        band |= np.roll(bg, d, 0) | np.roll(bg, -d, 0) | np.roll(bg, d, 1) | np.roll(bg, -d, 1)
    band &= ~bg
    m = np.minimum(r, b)
    spill = band & (m > g + 10)
    a[..., 0] = np.where(spill, np.clip(r - (m - g) * 0.8, 0, 255), r)
    a[..., 2] = np.where(spill, np.clip(b - (m - g) * 0.8, 0, 255), b)
    a[..., 3] = np.where(bg, 0, 255)
    return Image.fromarray(a.astype(np.uint8), "RGBA")


def trim(im):
    bb = im.getchannel("A").getbbox()
    return im.crop(bb) if bb else im


def scale_to(im, w=None, h=None):
    """가로 [w] 또는 세로 [h]에 맞춰 줄여요. 미리 곱한 알파로 줄이고 가장자리는 딱 끊어요."""
    s = (w / im.width) if w else (h / im.height)
    tw, th = max(1, round(im.width * s)), max(1, round(im.height * s))
    arr = np.array(im).astype(np.float32)
    al = arr[..., 3:4] / 255.0
    pre = np.concatenate([arr[..., :3] * al, arr[..., 3:4]], axis=2)
    sm = np.array(Image.fromarray(pre.astype(np.uint8), "RGBA").resize((tw, th), Image.Resampling.BOX)).astype(np.float32)
    alpha = sm[..., 3:4]
    rgb = np.where(alpha > 0, sm[..., :3] / np.maximum(alpha, 1) * 255.0, 0)
    out_a = np.where(alpha > 110, 255, 0)
    return Image.fromarray(np.concatenate([np.clip(rgb, 0, 255), out_a], axis=2).astype(np.uint8), "RGBA")


def save(im, name):
    im.save(os.path.join(OUT, name + ".png"))


def piece(sheet, box):
    return trim(sheet.crop(box))


# ── 빈 시작 방 장식 ──
st = keyed("start_room_props.png")
seals = [(19, 65, 204, 212), (244, 65, 428, 212), (468, 65, 652, 212),
         (692, 65, 876, 212), (916, 65, 1100, 212), (1140, 65, 1324, 212)]
for i, b in enumerate(seals):  # 바깥 고리의 빛나는 홈 수 = 층(0은 빈 문양)
    save(scale_to(piece(st, b), w=48), f"decor_st_seal_{i}")
save(scale_to(piece(st, (127, 264, 233, 488)), h=32), "decor_st_lamp")
save(scale_to(piece(st, (420, 310, 595, 472)), w=32), "decor_st_bench")
save(scale_to(piece(st, (743, 323, 931, 460)), w=24), "decor_st_candles")
save(scale_to(piece(st, (1060, 346, 1270, 434)), w=40), "decor_st_rug")
corners = [(73, 541, 282, 728), (401, 541, 606, 728), (739, 541, 943, 728)]
for nm, b in zip(("tl", "tr", "bl"), corners):
    save(scale_to(piece(st, b), w=24), f"decor_st_ruin_{nm}")
# 오른쪽 아래 조각에는 반짝이 표시가 그려져 있어서, 모양이 같은 왼쪽 아래 조각을 뒤집어 써요.
save(scale_to(ImageOps.mirror(piece(st, corners[2])), w=24), "decor_st_ruin_br")

# ── 보스 체력 막대 ──
bb = keyed("ui_boss_bar.png")
k = 160 / (1294 - 50)  # 틀을 가로 160으로 줄이는 비율을 모든 조각에 같이 써요(크기가 서로 맞게).
def scaled(box, nm):
    p = piece(bb, box)
    save(scale_to(p, w=max(1, round(p.width * k))), nm)
scaled((50, 62, 1294, 210), "ui_boss_frame")
scaled((137, 250, 1207, 304), "ui_boss_fill")
scaled((137, 350, 1207, 405), "ui_boss_fill_teal")
scaled((138, 452, 1207, 506), "ui_boss_lost")
scaled((138, 558, 805, 693), "ui_boss_plate")
scaled((914, 582, 990, 669), "ui_boss_skull")
scaled((1049, 561, 1128, 669), "ui_boss_skull_crown")

# ── 층 바뀜 안내 판 ──
fb = keyed("floor_banner.png")
a = np.array(fb)
a[612:632, 1196:1224, 3] = 0  # 서리 판 오른쪽 아래 반짝이 표시 지우기(등불 아래 빈 곳)
a[632:664, 1196:1252, 3] = 0
fb = Image.fromarray(a)
save(scale_to(piece(fb, (52, 73, 1292, 323)), w=160), "ui_floor_banner")
save(scale_to(piece(fb, (52, 424, 1292, 688)), w=160), "ui_floor_banner_frost")
