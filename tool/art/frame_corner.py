# 방 바깥 테두리 네 모서리 덮개(12/21 시안님 "모서리가 깨지니 정사각형으로 가리면"):
# 옆 큰 돌(frame_right_outer, 10x13) 가운데 줄을 늘려 13x13 정사각형 돌을 만들어요.
# 쓰는 법: python3 tool/art/frame_corner.py assets/sprites
import os
import sys

from PIL import Image

d = sys.argv[1]
stone = Image.open(os.path.join(d, "frame_right_outer.png")).convert("RGBA")
w, h = stone.size
out = Image.new("RGBA", (13, 13))
cols = list(range(0, 5)) + [5, 5, 5] + list(range(5, 10))
for nx, sx in enumerate(cols):
    out.paste(stone.crop((sx, 0, sx + 1, h)), (nx, 0))
out.save(os.path.join(d, "frame_corner.png"))
print(out.size)
