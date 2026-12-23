"""잼민이 캐릭터 자세 시트(6x4)와 무기 시트(5x3)를 게임 그림으로 바꿔요(12/22).

usage: python3 -I char_layers.py IN_DIR SPRITES_OUT DART_OUT
  IN_DIR 안에: <캐릭터>_<자세>.png (캐릭터 lumen·ember·silk·bern, 자세 one·two·bow·staff·scythe·spear)
              weapons.png
  12/22: 루멘 말고 엠버(여우)·실크(고양이)·베른(곰) 시트도 같은 방식으로 잘라요.
- 캐릭터 시트 1장 -> 한 장짜리 그림(아틀라스) layer_<캐릭터>_<자세>.png
  칸 크기 CELL_W x CELL_H, 줄 = 아래·위·왼쪽·오른쪽, 칸 = 서기·걷기·준비·공격·구르기·(아래 줄 맞음, 위 줄 줍기)
- 무기 13종 -> wpn_<이름>.png (모두 위쪽을 가리켜요)
- 초록 점(무기 쥐는 손)·파랑 점(랜턴 드는 손)은 위치만 기억하고 그림에서는 지워요.
  점이 빠진 칸은 같은 줄 첫 칸, 그다음 한손 자세 같은 칸, 그다음 기본 자리로 채워요.
- 위치 표는 DART_OUT(lib/infrastructure/game/layer_data.dart)에 Dart 상수로 써요.
"""
import os
import sys

import numpy as np
from PIL import Image

IN, OUT, DART = sys.argv[1], sys.argv[2], sys.argv[3]
os.makedirs(OUT, exist_ok=True)

CELL_W, CELL_H = 22, 21  # 게임 크기(픽셀). 몸 높이가 19쯤이에요.
SRC = 208  # 시트 한 칸(픽셀)
INSET = 4  # 칸 테두리 선(대형낫 시트)을 피해요
DIRS = ["down", "up", "left", "right"]
FRAMES = ["0", "1", "wind", "hit", "dodge", "extra"]
POSES = ["one", "two", "bow", "staff", "scythe", "spear"]
CHARS = ["lumen", "ember", "silk", "bern"]


def masks(arr):
    r, g, b = (arr[..., i].astype(int) for i in range(3))
    # 분홍 배경과, 배경과 섞인 보라·분홍 가장자리까지 배경으로 봐요.
    bg = ((r > 150) & (b > 150) & (g < 120) & (np.abs(r - b) < 80)) | (
        (r > 110) & (b > 110) & (g < np.minimum(r, b) - 45) & (np.abs(r - b) < 90))
    green = (g > 120) & (g > r + 45) & (g > b + 45)
    blue = (b > 120) & (b > r + 60) & (b > g + 40)
    return bg, grow(green, 2), grow(blue, 2)


def grow(m, n):
    """점 둘레 번진 칸까지 넓혀요."""
    out = m.copy()
    for _ in range(n):
        out = out | np.roll(out, 1, 0) | np.roll(out, -1, 0) | np.roll(out, 1, 1) | np.roll(out, -1, 1)
    return out


def inpaint(arr, hole, keep):
    """점 자리를 둘레 색으로 메워요. keep(배경 아님) 쪽 색만 써요."""
    arr = arr.astype(float).copy()
    hole = hole.copy()
    ok = keep & ~hole
    for _ in range(30):
        if not hole.any():
            break
        acc = np.zeros(arr.shape)
        cnt = np.zeros(hole.shape)
        for dy, dx in [(-1, 0), (1, 0), (0, -1), (0, 1), (-1, -1), (1, 1), (-1, 1), (1, -1)]:
            sh_ok = np.roll(np.roll(ok, dy, 0), dx, 1)
            sh = np.roll(np.roll(arr, dy, 0), dx, 1)
            acc += sh * sh_ok[..., None]
            cnt += sh_ok
        fill = hole & (cnt > 0)
        arr[fill] = acc[fill] / cnt[fill][..., None]
        ok |= fill
        hole &= ~fill
    return arr.astype(np.uint8)


def keyed(rgb, bg):
    """배경을 투명하게. 배경 바로 옆 분홍 번짐을 덜어요."""
    r, g, b = (rgb[..., i].astype(int) for i in range(3))
    band = bg.copy()
    for d in range(1, 4):
        band |= np.roll(bg, d, 0) | np.roll(bg, -d, 0) | np.roll(bg, d, 1) | np.roll(bg, -d, 1)
    band &= ~bg
    m = np.minimum(r, b)
    spill = band & (m > g + 10)
    rr = np.where(spill, np.clip(r - (m - g) * 0.8, 0, 255), r)
    bb = np.where(spill, np.clip(b - (m - g) * 0.8, 0, 255), b)
    out = np.dstack([rr, g, bb, np.where(bg, 0, 255)]).astype(np.uint8)
    return out


def shrink(rgba, w, h):
    """미리 곱한 상자 평균으로 줄이고, 가장자리는 딱 끊어요(도트가 번지지 않게)."""
    arr = rgba.astype(np.float32)
    a = arr[..., 3:4] / 255.0
    pre = np.concatenate([arr[..., :3] * a, arr[..., 3:4]], axis=2)
    small = np.array(Image.fromarray(pre.astype(np.uint8), "RGBA").resize((w, h), Image.Resampling.BOX)).astype(
        np.float32)
    alpha = small[..., 3:4]
    rgb = np.where(alpha > 0, small[..., :3] / np.maximum(alpha, 1) * 255.0, 0)
    out_a = np.where(alpha > 100, 255, 0)
    return np.concatenate([np.clip(rgb, 0, 255), out_a], axis=2).astype(np.uint8)


def centroid(m):
    ys, xs = np.nonzero(m)
    if len(xs) < 4:
        return None
    return float(xs.mean()), float(ys.mean())


# ───────── 캐릭터 시트 ─────────
grips = {}  # (char, pose, dir, frame) -> {"g": (x, y), "b": (x, y)} 게임 픽셀, 칸 왼쪽 위 기준


def do_sheet(char, pose):
    path = os.path.join(IN, f"{char}_{pose}.png")
    if not os.path.exists(path):
        return False
    arr = np.array(Image.open(path).convert("RGB"))
    bg, green, blue = masks(arr)
    clean = inpaint(arr, green | blue, ~bg)
    rgba = keyed(clean, bg)
    atlas = Image.new("RGBA", (CELL_W * len(FRAMES), CELL_H * len(DIRS)), (0, 0, 0, 0))
    cw, ch = SRC - 2 * INSET, SRC - 2 * INSET - 6  # 발밑 아래 빈칸을 조금 잘라요
    sx, sy = CELL_W / cw, CELL_H / ch
    for r, d in enumerate(DIRS):
        for c, f in enumerate(FRAMES):
            x0, y0 = c * SRC + INSET, r * SRC + INSET
            box = (slice(y0, y0 + ch), slice(x0, x0 + cw))
            piece = rgba[box]
            if (piece[..., 3] > 0).sum() < 200:
                continue  # 빈 칸
            small = shrink(piece, CELL_W, CELL_H)
            atlas.paste(Image.fromarray(small, "RGBA"), (c * CELL_W, r * CELL_H))
            entry = {}
            for key, m in (("g", green[box]), ("b", blue[box])):
                p = centroid(m)
                if p:
                    entry[key] = (round(p[0] * sx, 1), round(p[1] * sy, 1))
            grips[(char, pose, d, f)] = entry
    atlas.save(os.path.join(OUT, f"layer_{char}_{pose}.png"))
    return True


done = {c: [p for p in POSES if do_sheet(c, p)] for c in CHARS}
done = {c: ps for c, ps in done.items() if ps}

# 빠진 점 채우기: 같은 줄 첫 칸 → 한손 자세의 같은 칸 → 기본 자리(아래를 볼 때 몸 왼쪽 손)
DEFAULT_G = {"down": (6.5, 14.5), "up": (15.5, 14.5), "left": (6.5, 14.5), "right": (11.5, 14.5)}
DEFAULT_B = {"down": (14.5, 14.5), "up": (6.5, 14.5), "left": (11.0, 14.5), "right": (14.5, 14.5)}
for char, poses in done.items():
  for pose in poses:
    for d in DIRS:
        for f in FRAMES:
            e = grips.get((char, pose, d, f))
            if e is None:
                continue
            for key, default in (("g", DEFAULT_G), ("b", DEFAULT_B)):
                if key in e:
                    continue
                for alt in [(char, pose, d, "0"), (char, "one", d, f), (char, "one", d, "0")]:
                    if key in grips.get(alt, {}):
                        e[key] = grips[alt][key]
                        break
                else:
                    e[key] = default[d]

# ───────── 무기 시트(5x3) ─────────
WEAPONS = [
    ["sword", "dagger", "whip", "hammer", None],
    ["greatsword", "axe", "bow", "scythe", "spear"],
    ["staff", "lantern", "torch", "arrow", None],
]
LENGTH = {  # 게임에서 그릴 세로 길이(픽셀)
    "sword": 13, "dagger": 9, "whip": 12, "hammer": 12, "greatsword": 19, "axe": 17, "bow": 16,
    "scythe": 19, "spear": 21, "staff": 19, "lantern": 8, "torch": 10, "arrow": 10,
}
warr = np.array(Image.open(os.path.join(IN, "weapons.png")).convert("RGB"))
wbg, wgreen, _ = masks(warr)
wclean = inpaint(warr, wgreen, ~wbg)
wrgba = keyed(wclean, wbg)
H, W = warr.shape[:2]
cw, ch = W / 5, H / 3
wgrip = {}
for r, row in enumerate(WEAPONS):
    for c, name in enumerate(row):
        if not name:
            continue
        x0, y0, x1, y1 = int(c * cw), int(r * ch), int((c + 1) * cw), int((r + 1) * ch)
        a = wrgba[y0:y1, x0:x1]
        ys, xs = np.nonzero(a[..., 3] > 0)
        bx0, by0, bx1, by1 = xs.min(), ys.min(), xs.max() + 1, ys.max() + 1
        piece = a[by0:by1, bx0:bx1]
        s = LENGTH[name] / piece.shape[0]
        tw, th = max(1, round(piece.shape[1] * s)), LENGTH[name]
        small = shrink(piece, tw, th)
        Image.fromarray(small, "RGBA").save(os.path.join(OUT, f"wpn_{name}.png"))
        g = centroid(wgreen[y0:y1, x0:x1][by0:by1, bx0:bx1])
        if g is None:  # 점이 없으면 손잡이 아래쪽 1/5 자리
            g = (piece.shape[1] / 2, piece.shape[0] * 0.8)
        wgrip[name] = (round(g[0] * tw / piece.shape[1], 1), round(g[1] * th / piece.shape[0], 1))

# 화살: 잼민이 그림의 가는 화살대가 줄이면서 사라져서(12/23 시안님 후기), 점으로 직접 그려요.
H, S, F = (214, 214, 236, 255), (139, 94, 60, 255), (196, 72, 64, 255)
ARROW = [".H.", "HHH", ".H.", ".S.", ".S.", ".S.", ".S.", ".S.", ".S.", "FSF", "F.F"]
arrow = Image.new("RGBA", (3, len(ARROW)), (0, 0, 0, 0))
for y, row in enumerate(ARROW):
    for x, ch in enumerate(row):
        if ch != ".":
            arrow.putpixel((x, y), {"H": H, "S": S, "F": F}[ch])
arrow.save(os.path.join(OUT, "wpn_arrow.png"))
wgrip["arrow"] = (1.5, 6.0)

# ───────── Dart 상수 ─────────
lines = [
    "// infrastructure 계층: 캐릭터·무기 겹쳐 그리기에 쓰는 손 위치 표.",
    "// tool/art/char_layers.py가 잼민이 시트의 초록·파랑 점에서 만들어요. 손으로 고치지 마세요.",
    "// 값은 게임 픽셀이고, 캐릭터는 칸 왼쪽 위, 무기는 그림 왼쪽 위가 (0, 0)이에요.",
    "",
    f"const int layerCellW = {CELL_W};",
    f"const int layerCellH = {CELL_H};",
    "const List<String> layerDirs = [" + ", ".join(f"'{d}'" for d in DIRS) + "];",
    "const List<String> layerFrames = [" + ", ".join(f"'{f}'" for f in FRAMES) + "];",
    "const List<String> layerPoses = [" + ", ".join(f"'{p}'" for p in POSES) + "];",
    "const List<String> layerChars = [" + ", ".join(f"'{c}'" for c in done) + "];",
    "",
    "/// '캐릭터/자세/방향/칸' -> [무기 손 x, y, 랜턴 손 x, y]",
    "const Map<String, List<double>> layerHands = {",
]
for (char, pose, d, f), e in sorted(grips.items()):
    g, b = e["g"], e["b"]
    lines.append(f"  '{char}/{pose}/{d}/{f}': [{g[0]}, {g[1]}, {b[0]}, {b[1]}],")
lines += ["};", "", "/// 무기 이름 -> 쥐는 자리 [x, y]", "const Map<String, List<double>> weaponGrips = {"]
for n, g in wgrip.items():
    lines.append(f"  '{n}': [{g[0]}, {g[1]}],")
lines += ["};", ""]
open(DART, "w").write("\n".join(lines))
print("poses", done, "frames", len(grips), "weapons", len(wgrip))
