"""(12/20 오후부터) 방 바깥 배경 벽돌(wall_bricks)만 이 스크립트로 만들어요.
방 테두리·문·위쪽 벽 장식은 tool/art/slice_frame.py가 통합 목업에서 잘라요.
아래 설명은 처음 만들 때 것이에요. 이 스크립트를 다시 돌리면 frame 스크립트를 그 뒤에 꼭 다시 돌려요
(문 그림 이름이 겹쳐요). 쓰지 않게 된 그림은 지웠어요.

새 벽·문·벽 장식 시트를 잘라 게임 그림으로 넣어요 (12/20).

시트 세 장을 한 폴더에 이 이름으로 받아요(시안님 개인 드라이브의 제미나이 그림):
  walls_v2.png   06_던전_벽코너장식_8x3타일시트_v2_굵은도트 (8칸 x 3줄)
  doors_top.png  07_던전_문_4x2스프라이트시트 (위 줄의 위 문 닫힘·열림만 써요)
  doors_side.png 08_던전_하좌우문_6x1스프라이트시트 (좌우 문만 써요)

usage: python3 -I tool/art/slice_walls_doors.py IN_DIR assets/sprites

- 벽은 16x16 타일로 줄여요. 방 왼쪽 벽은 wall_west, 오른쪽 벽은 wall_east예요.
  예전 wall_side_l/r·door_open/door_barred는 이 그림으로 바뀌었어요.
- 벽 줄이고, 회보라빛을 문 쪽 남색에 맞춰 색을 옮겨요.
- 장식과 문은 분홍 배경을 투명하게 해요.
- 문은 아치 틀까지 잘라서 위 문 32x26, 옆 문 20x32로 줄여요.
  통로는 한 칸 그대로고, 그림만 양옆 벽 칸에 겹쳐 그려요.
- 아래 문은 위 문 그림을 돌려 써요(코드에서). 제미나이 별 표시는 쓰지 않는 칸에 있어요.
- 모서리 4칸(둘째 줄 1~4)은 칸끼리 이어진 틀이라 쓰지 않아요.
"""
import os
import sys

import numpy as np
from PIL import Image

IN, OUT = sys.argv[1], sys.argv[2]


def load(n):
    return Image.open(os.path.join(IN, n)).convert("RGB")


def magenta(arr):
    r, g, b = (arr[..., i].astype(int) for i in range(3))
    # 제미나이 그림은 분홍이 가장자리에 번져 있어서, 빨강·파랑이 초록보다 확 높은 칸을 다 배경으로 봐요.
    return (r > 110) & (b > 110) & (r - g > 55) & (b - g > 55)


def recolor(img):
    """회보라 벽을 문과 같은 남색으로: 색상 -6, 채도 x1.35, 밝기 대비 x1.25(가운데 90)."""
    hsv = np.array(img.convert("HSV")).astype(float)
    hsv[..., 0] = (hsv[..., 0] - 6) % 256
    hsv[..., 1] = np.clip(hsv[..., 1] * 1.35, 0, 255)
    hsv[..., 2] = np.clip((hsv[..., 2] - 100) * 1.25 + 90, 0, 255)
    return Image.fromarray(hsv.astype(np.uint8), "HSV").convert("RGB")


def shrink_rgb(cell, size, colors=10):
    t = cell.resize(size, Image.BOX)
    return t.quantize(colors, method=Image.Quantize.MEDIANCUT).convert("RGBA")


def shrink_keyed(cell, size, colors=14):
    """분홍 배경을 투명하게 하고 줄여요. 가장자리 분홍빛이 남지 않게 알파로 미리 곱해요."""
    arr = np.array(cell).astype(float)
    a = (~magenta(arr.astype(np.uint8))).astype(float)
    rgba = np.dstack([arr * a[..., None], a * 255]).astype(np.uint8)
    im = Image.fromarray(rgba, "RGBA").resize(size, Image.BOX)
    out = np.array(im).astype(float)
    al = out[..., 3:4] / 255
    rgb = np.where(al > 0, out[..., :3] / np.maximum(al, 1e-6), 0)
    keep = out[..., 3] >= 110
    rgb_img = Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8), "RGB")
    rgb_img = rgb_img.quantize(colors, method=Image.Quantize.MEDIANCUT).convert("RGB")
    res = np.dstack([np.array(rgb_img), np.where(keep, 255, 0)]).astype(np.uint8)
    return Image.fromarray(res, "RGBA")


def save(im, name):
    im.save(os.path.join(OUT, name + ".png"))


# ── 벽 시트 (8 x 3, 칸 크기가 정수가 아니라 비율로 잘라요) ──
walls = load("walls_v2.png")
W, H = walls.size
cw, ch = W / 8, H / 3


def cell(c, r, inset=3):
    return walls.crop((int(c * cw) + inset, int(r * ch) + inset,
                       int((c + 1) * cw) - inset, int((r + 1) * ch) - inset))


wall_names = {
    (0, 0): "wall_face", (1, 0): "wall_face_b", (2, 0): "wall_face_moss", (3, 0): "wall_face_crack",
    (4, 0): "wall_bottom", (5, 0): "wall_west", (6, 0): "wall_east", (7, 0): "wall_bricks",
    (4, 1): "wall_bottom_moss", (5, 1): "wall_west_moss", (6, 1): "wall_east_moss",
    (7, 1): "wall_bricks_crack",
}
for (c, r), n in wall_names.items():
    save(shrink_rgb(recolor(cell(c, r)), (16, 16)), n)

deco_names = ["deco_torch_lit", "deco_torch_off", "deco_candle_niche", "deco_chain",
              "deco_cobweb", "deco_roots", "deco_banner", "deco_skull_niche"]
for c, n in enumerate(deco_names):
    save(shrink_keyed(cell(c, 2, inset=4), (16, 16)), n)

# ── 위 문 (07 시트 위 줄 1·2칸): 아치 틀만 잘라요 ──
top = load("doors_top.png")
# 칸 x 8~328, y 43~351. 아치 틀은 칸 안 x 55~275, 위 벽 띠 아래 y 75부터 바닥까지.
for x0, name in ((8, "door_up_closed"), (344, "door_up_open")):
    arch = top.crop((x0 + 55, 43 + 75, x0 + 275, 346))  # 맨 아래 분홍 줄은 빼요
    save(shrink_rgb(arch, (32, 26), colors=16), name)

# ── 옆 문 (08 시트): 왼쪽 문은 683~857, 1023~1199 / 오른쪽 문은 1531~1707, 1873~2048 ──
side = load("doors_side.png")
for x0, x1, name in ((683, 857, "door_left_closed"), (1023, 1199, "door_left_open"),
                     (1531, 1707, "door_right_closed"), (1873, 2048, "door_right_open")):
    # 아치는 세로 가운데쯤(y 140~410). 위아래 조금 여유를 둬요.
    piece = side.crop((x0, 120, x1, 430))
    save(shrink_keyed(piece, (20, 32), colors=16), name)

# 오른쪽 열린 문 칸의 제미나이 별 표시(오른쪽 아래)는 벽돌 부분이라, 같은 칸 위쪽 벽돌로 덮어요.
p = os.path.join(OUT, "door_right_open.png")
im = Image.open(p).convert("RGBA")
im.paste(im.crop((12, 2, 20, 8)), (12, 24))
im.save(p)
# 거미줄은 흰 선이 너무 튀어서 반쯤 비치게 해요.
p = os.path.join(OUT, "deco_cobweb.png")
im = Image.open(p).convert("RGBA")
a = np.array(im)
a[..., 3] = (a[..., 3] * 0.45).astype(np.uint8)
Image.fromarray(a, "RGBA").save(p)
print("ok")
