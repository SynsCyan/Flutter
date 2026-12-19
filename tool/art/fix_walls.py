"""벽 타일이 이어 붙였을 때 끊겨 보이던 것을 고쳐요 (첫 테스트 후기 12/19).

- wall_side_l / wall_side_r: 아래 4줄의 어두운 띠 때문에 세로로 쌓으면 줄무늬가 생겼어요.
  아래 4줄을 맨 위 4줄 무늬로 바꿔서 위아래로 이어지게 해요.
- wall_face_moss: 밝은 윗선이 보통 벽(wall_face)보다 4픽셀 위에 있어서 한 칸만 튀어 보였어요.
  4픽셀 내려서 보통 벽과 높이를 맞추고, 위 6줄은 보통 벽 것을 써요.
- wall_bricks: 왼쪽 끝 한 줄이 밝아서 칸마다 세로선이 보였어요. 옆 줄 무늬로 바꿔요.

slice.py 다음에 한 번 돌려요: python3 -I tool/art/fix_walls.py assets/sprites
"""
import os
import sys

from PIL import Image

OUT = sys.argv[1]


def load(n):
    return Image.open(os.path.join(OUT, n + ".png")).convert("RGBA")


for side in ("wall_side_l", "wall_side_r"):
    im = load(side)
    px = im.load()
    for y in range(12, 16):
        for x in range(16):
            px[x, y] = px[x, y - 12]
    im.save(os.path.join(OUT, side + ".png"))

face = load("wall_face")
moss = load("wall_face_moss")
fixed = Image.new("RGBA", (16, 16))
fixed.paste(face.crop((0, 0, 16, 6)), (0, 0))
fixed.paste(moss.crop((0, 2, 16, 12)), (0, 6))
fixed.save(os.path.join(OUT, "wall_face_moss.png"))

bricks = load("wall_bricks")
bp = bricks.load()
for y in range(16):
    bp[0, y] = bp[2, y]
bricks.save(os.path.join(OUT, "wall_bricks.png"))
print("done")
