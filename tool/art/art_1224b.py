"""잼민이 12/24 그림 묶음 중 2층 적·보스·박쥐 화부 4장을 잘라 게임 그림으로 만들어요.

usage: python3 -I tool/art/art_1224b.py IN_DIR assets/sprites
IN_DIR 안 파일(드라이브 이름 그대로):
  skeleton_guard.png  해골 파수꾼 6×4(아래·위·왼·오른 × 걷기2·뼈 들기·던지기·아파함·물러섬) + 뼈 4 + 뼈 부서짐 3
  shadow_moth.png     그림자 나방 날기4 / 기름 빨기4 / 아파함1·타서 사라짐3 + 기름 방울 3
  boss_wax_giant.png  촛농 거인 5×4(걷기2·팔 들기·내려치기·아파함) + 녹아 쓰러짐5 + 촛농 웅덩이4 + 촛농 덩이4
  bat_stoker.png      박쥐 화부 4×2(가만히2·말하기·끄덕임 / 영혼 넣기 4) + 화로·뼈 항아리 조각
한 시트 안에서는 같은 비율로 줄여서 프레임끼리 크기가 같아요.
"""
import os
import sys

import cv2
import numpy as np
from PIL import Image

IN, OUT = sys.argv[1], sys.argv[2]
os.makedirs(OUT, exist_ok=True)
DIRS = ("down", "up", "left", "right")


def keyed(name):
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


def shrink(im, s):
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


def grid(sheet, x0, x1, bands, cols):
    """band 하나 = 한 줄. 줄 안을 cols칸으로 똑같이 나눠요."""
    cw = (x1 - x0) / cols
    return [[sheet.crop((round(x0 + c * cw), y0, round(x0 + (c + 1) * cw), y1)) for c in range(cols)] for y0, y1 in bands]


# ── 해골 파수꾼: 몸 높이 약 141px → 게임 17px ──
sk = keyed("skeleton_guard.png")
S = 17 / 141
poses = ("walk0", "walk1", "windup", "throw", "hurt", "back")
for d, row in zip(DIRS, grid(sk, 0, 1152, [(5, 170), (172, 334), (336, 498), (500, 664)], 6)):
    for p, cell in zip(poses, row):
        save(shrink(trim(cell), S), f"skel_{d}_{p}")
for i, c in enumerate(grid(sk, 380, 770, [(676, 750)], 4)[0]):
    save(shrink(trim(c), 8 / 56), f"bone_{i}")
for i, c in enumerate(grid(sk, 410, 770, [(770, 860)], 3)[0]):
    save(shrink(trim(c), 12 / 85), f"bonebreak_{i}")

# ── 그림자 나방: 날개 폭 약 140px → 게임 15px. 몸이 칸마다 같은 자리에 오게 칸을 고정해서 잘라요 ──
mo = keyed("shadow_moth.png")
S = 15 / 140
def moth_row(cxs, y0, y1, names):
    for cx, nm in zip(cxs, names):
        save(shrink(mo.crop((cx - 90, y0, cx + 90, y1)), S), nm)
moth_row([281, 480, 672, 876], 70, 230, [f"moth_fly_{i}" for i in range(4)])
moth_row([276, 476, 676, 876], 262, 440, [f"moth_drain_{i}" for i in range(4)])
moth_row([277, 479, 678, 876], 452, 612, ["moth_hurt", "moth_burn_0", "moth_burn_1", "moth_burn_2"])
for i, c in enumerate(grid(mo, 400, 760, [(690, 795)], 3)[0]):
    save(shrink(trim(c), 8 / 60), f"oildrop_{i}")

# ── 촛농 거인: 몸 높이 약 135px → 게임 32px ──
gi = keyed("boss_wax_giant.png")
S = 32 / 135
gposes = ("walk0", "walk1", "raise", "slam", "hurt")
for d, row in zip(DIRS, grid(gi, 0, 1152, [(5, 148), (150, 292), (294, 436), (438, 582)], 5)):
    for p, cell in zip(gposes, row):
        save(shrink(trim(cell), S), f"giant_{d}_{p}")
for i, c in enumerate(grid(gi, 0, 1152, [(590, 722)], 5)[0]):
    save(shrink(trim(c), S), f"giant_die_{i}")
for i, c in enumerate(grid(gi, 0, 1152, [(725, 796)], 5)[0][:4]):  # 5번째 칸은 비어 있고 반짝이 표시만 있어요
    save(shrink(trim(c), S), f"giantpuddle_{i}")
for i, c in enumerate(grid(gi, 40, 900, [(798, 862)], 4)[0]):
    save(shrink(trim(c), 12 / 60), f"glob_{i}")

# ── 박쥐 화부: 칸 235×220px → 게임 32px ──
bt = keyed("bat_stoker.png")
S = 32 / 235
names = ["bat_idle_0", "bat_idle_1", "bat_talk", "bat_nod", "bat_ex_0", "bat_ex_1", "bat_ex_2", "bat_ex_3"]
rows = grid(bt, 0, 1152, [(30, 290), (300, 580)], 4)
for nm, cell in zip(names, rows[0] + rows[1]):
    # 칸마다 몸이 같은 자리에 있어서, 칸 아래쪽(발)에 맞춰 같은 크기로 잘라요.
    save(shrink(cell.crop((10, 0, 278, 260)), S), nm)
save(shrink(trim(bt.crop((380, 630, 490, 810))), S), "bat_brazier")
save(shrink(trim(bt.crop((630, 680, 820, 800))), S), "bat_rubble")

# ── 촛농 거인 돌진 자세(12/25, boss_wax_giant_charge.png): 4×4(아래·위·왼·오른 × 움츠림·달리기2·벽에 부딪힘) ──
if os.path.exists(os.path.join(IN, "boss_wax_giant_charge.png")):
    gc = keyed("boss_wax_giant_charge.png")
    cells = grid(gc, 0, 1024, [(0, 256), (256, 512), (512, 768), (768, 1024)], 4)
    # 달리기 그림 키를 걷는 그림(32px)과 같게 맞춰요.
    run_h = sorted(trim(cells[r][c]).height for r in range(4) for c in (1, 2))[4]
    S = 32 / run_h
    for d, row in zip(DIRS, cells):
        for p, cell in zip(("crouch", "run0", "run1", "dazed"), row):
            save(shrink(trim(cell), S), f"giant_{d}_{p}")
