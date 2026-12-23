"""문 그림 다듬기(12/22 시안님 후기).

usage: python3 -I tool/art/door_fix.py assets/sprites

1) 위·아래 문: 아치 바깥 모서리에 목업 배경의 어두운 점이 남아 있어서, 벽돌 위에 얹으면 깨져 보였어요.
   아치 바깥(위 모서리와 양옆 맨 끝 줄)의 어두운 점만 투명하게 빼서 뒤의 벽이 보이게 해요.
2) 옆문: "윗문처럼 타일 한 칸보다 조금 크게, 높이는 끝까지" → 위 문 그림을 90도 돌려 써요.
   벽을 따라 26픽셀(위 문 폭과 같음), 벽 안쪽으로 28픽셀(벽 바깥 끝까지)이에요.
"""
import os
import sys

from PIL import Image

D = sys.argv[1]


def dark(p):
    return p[3] > 0 and p[0] + p[1] + p[2] <= 200


def clear_outside(im, stop_y):
    """모서리에서 시작해 어두운 점을 따라 번지며 투명하게(아치 안쪽은 stop_y 위에서 막혀요)."""
    w, h = im.size
    px = im.load()
    seen = set()
    todo = [(x, 0) for x in range(w)] + [(0, y) for y in range(stop_y)] + [(w - 1, y) for y in range(stop_y)]
    while todo:
        x, y = todo.pop()
        if (x, y) in seen or not (0 <= x < w and 0 <= y < stop_y):
            continue
        seen.add((x, y))
        if not dark(px[x, y]):
            continue
        px[x, y] = (0, 0, 0, 0)
        todo += [(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)]
    return im


for st in ("closed", "open"):
    up = Image.open(os.path.join(D, f"door_up_{st}.png")).convert("RGBA")
    # 아치 안쪽이 열리는 아래쪽(문턱 줄)은 건드리지 않아요.
    up = clear_outside(up, up.height - 4)
    up.save(os.path.join(D, f"door_up_{st}.png"))
    up.transpose(Image.FLIP_TOP_BOTTOM).save(os.path.join(D, f"door_down_{st}.png"))
    # 왼쪽 문: 아치 꼭대기가 벽 바깥(왼쪽)을 보게 돌려요. 오른쪽 문은 그 거울.
    left = up.rotate(90, expand=True)
    left.save(os.path.join(D, f"door_left_{st}.png"))
    left.transpose(Image.FLIP_LEFT_RIGHT).save(os.path.join(D, f"door_right_{st}.png"))
print("ok")
