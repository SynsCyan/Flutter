# 잼민이 08번 시트(12/21): 보스방 계단 문 3단계(닫힘·열리는 중·열림)를 잘라요.
# 위 문(26x28)과 어울리게 높이 30픽셀로 줄여요.
# 쓰는 법: python3 tool/art/stairs_door_art.py 시트.png assets/sprites
import os
import sys

import numpy as np
from PIL import Image

src, out = sys.argv[1], sys.argv[2]
a = np.array(Image.open(src).convert("RGBA")).astype(int)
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
sheet = Image.fromarray(a.astype(np.uint8), "RGBA")
W = sheet.width
H_OUT = 30


def scale(im, th):
    tw = max(1, round(im.width * th / im.height))
    arr = np.array(im).astype(np.float32)
    al = arr[..., 3:4] / 255.0
    pre = np.concatenate([arr[..., :3] * al, arr[..., 3:4]], axis=2)
    sm = np.array(Image.fromarray(pre.astype(np.uint8), "RGBA").resize((tw, th), Image.Resampling.BOX)).astype(np.float32)
    alpha = sm[..., 3:4]
    rgb = np.where(alpha > 0, sm[..., :3] / np.maximum(alpha, 1) * 255.0, 0)
    hard = np.where(alpha > 110, 255, 0)
    return Image.fromarray(np.concatenate([np.clip(rgb, 0, 255), hard], axis=2).astype(np.uint8), "RGBA")


names = ["door_stairs_closed", "door_stairs_opening", "door_stairs"]
for i, name in enumerate(names):
    part = sheet.crop((i * W // 3, 0, (i + 1) * W // 3, sheet.height))
    part = part.crop(part.getchannel("A").getbbox())
    piece = scale(part, H_OUT)
    piece.save(os.path.join(out, name + ".png"))
    print(name, part.size, "->", piece.size)
