# 보스방 위쪽 벽 계단 문(12/21 시안님 결정 "새 문틀"): 잼민이 그림이 오기 전 임시 그림.
# 위 문(열림) 그림의 어두운 안쪽에 아래로 내려가는 계단을 그리고, 깊은 쪽에 주황빛을 넣어요.
# 아치 꼭대기에는 금색 불꽃 표시를 새겨요.
# 쓰는 법: python3 tool/art/stairs_door.py assets/sprites/door_up_open.png assets/sprites/door_stairs.png
import sys

from PIL import Image

src, dst = sys.argv[1], sys.argv[2]
im = Image.open(src).convert("RGBA")
W, H = im.size
px = im.load()


def lum(p):
    return 0.3 * p[0] + 0.59 * p[1] + 0.11 * p[2]


# 안쪽(어두운 칸) 찾기: 가운데 줄에서 위아래로 어두운 칸 범위
inside = [[False] * W for _ in range(H)]
for y in range(H):
    for x in range(W):
        p = px[x, y]
        if p[3] > 200 and lum(p) < 34 and 4 <= x <= W - 5 and y >= 4:
            inside[y][x] = True
rows = [y for y in range(H) if any(inside[y])]
top, bottom = min(rows), max(rows)
steps = 5
span = bottom - top + 1


def mix(a, b, k):
    return tuple(round(a[i] + (b[i] - a[i]) * k) for i in range(3)) + (255,)


STONE, RISER, DEEP = (92, 88, 120), (40, 36, 58), (12, 10, 22)
GLOW = (255, 160, 70)
for y in range(top, bottom + 1):
    d = (bottom - y) / max(1, span - 1)  # 0 = 문 앞(가까움), 1 = 깊은 곳
    i = int(d * steps)
    local = (d * steps) - i
    base = STONE if local < 0.45 else RISER
    c = mix(base, DEEP, d * 0.85)
    c = mix(c, GLOW, max(0.0, d - 0.35) * 0.9)  # 깊을수록 주황빛
    # 계단이 멀어질수록 좁아져요
    xs = [x for x in range(W) if inside[y][x]]
    if not xs:
        continue
    cx = (min(xs) + max(xs)) / 2
    half = (max(xs) - min(xs) + 1) / 2 * (1 - d * 0.35)
    for x in xs:
        if abs(x + 0.5 - (cx + 0.5)) <= half:
            px[x, y] = c
        else:
            px[x, y] = mix(DEEP, GLOW, d * 0.25)
# 꼭대기 불꽃 표시(금색)
GOLD, LIGHT = (214, 160, 72, 255), (255, 220, 140, 255)
mx = W // 2
for x, y, c in ((mx, 0, LIGHT), (mx - 1, 1, GOLD), (mx, 1, LIGHT), (mx, 2, GOLD), (mx - 1, 2, GOLD), (mx + 1, 2, GOLD)):
    if 0 <= x < W:
        px[x, y] = c
im.save(dst)
print("saved", dst, im.size, "inside rows", top, bottom)
