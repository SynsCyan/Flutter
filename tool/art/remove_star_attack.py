# 공격 버튼 왼쪽 위에 남은 잼민이(제미나이) 별표를 지워요(12/21 시안님 요청).
# 별표 픽셀(밝고 색이 옅은 칸)을 찾아, 같은 반지름의 왼쪽(서쪽) 빈 자리 색으로 채워요.
# 쓰는 법: python3 tool/art/remove_star_attack.py 원본.png 결과.png
import colorsys
import math
import sys

from PIL import Image

src, dst = sys.argv[1], sys.argv[2]
im = Image.open(src).convert("RGBA")
W, H = im.size
px = im.load()
cx, cy = (W - 1) / 2, (H - 1) / 2


def hsv(p):
    r, g, b, _ = p
    h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
    return h * 360, s, v


def streak(q):
    hd, s, _ = hsv(px[q])
    return 20 <= hd <= 60 and s > 0.3 and math.hypot(q[0] - cx, q[1] - cy) < 53


mask = set()
for y in range(0, 66):
    for x in range(0, 70):
        if px[x, y][3] < 10:
            continue
        hd, s, v = hsv(px[x, y])
        if math.hypot(x - cx, y - cy) > 53:  # 금색 테두리 위
            if s < 0.42 and v > 0.5:
                mask.add((x, y))
        elif v > 0.5 and ((150 <= hd <= 270 and s < 0.4) or s < 0.1):  # 안쪽 판 위
            mask.add((x, y))
for _ in range(2):  # 가장자리 2칸 더(베기 빛줄기는 지키기)
    grown = set(mask)
    for x, y in mask:
        for dx in (-1, 0, 1):
            for dy in (-1, 0, 1):
                q = (x + dx, y + dy)
                if 0 <= q[0] < W and 0 <= q[1] < H and px[q][3] > 10 and not streak(q):
                    grown.add(q)
    mask = grown
out = im.copy()
op = out.load()
for x, y in mask:
    r = math.hypot(x - cx, y - cy)
    th = math.degrees(math.atan2(y - cy, x - cx)) % 360
    t = math.radians(168 + (th - 180) * 0.35)
    op[x, y] = px[int(round(cx + r * math.cos(t))), int(round(cy + r * math.sin(t)))]
out.save(dst)
