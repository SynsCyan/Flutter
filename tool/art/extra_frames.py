"""시트에 없는 리트리버 그림 3장을 기존 그림에서 만들어요 (첫 테스트 후기 12/19).

- hero_left_1 / hero_right_1: 옆으로 걷는 둘째 칸. 몸을 1픽셀 내리고 발을 엇갈려요.
- hero_pickup: 아이템을 머리 위로 드는 포즈. 정면 그림에 두 팔을 위로 올려 그려요.

제미나이가 새 시트를 그려 주면 slice.py로 바꿔 넣으면 돼요.
사용: python3 -I tool/art/extra_frames.py assets/sprites
"""
import os
import sys

from PIL import Image

OUT = sys.argv[1]


def load(n):
    return Image.open(os.path.join(OUT, n + ".png")).convert("RGBA")


def walk_frame(src):
    w, h = src.size
    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    body = src.crop((0, 0, w, h - 3))
    out.paste(body, (0, 1), body)  # 몸을 1픽셀 아래로(걸을 때 출렁임)
    feet = src.crop((0, h - 3, w, h))
    # 발 줄을 반으로 나눠 앞발은 앞으로, 뒷발은 뒤로 1픽셀씩 엇갈려요.
    half = w // 2
    front = feet.crop((0, 0, half, 3))
    back = feet.crop((half, 0, w, 3))
    out.paste(front, (-1, h - 3), front)
    out.paste(back, (half + 1, h - 3), back)
    return out


left1 = walk_frame(load("hero_left_0"))
left1.save(os.path.join(OUT, "hero_left_1.png"))
left1.transpose(Image.Transpose.FLIP_LEFT_RIGHT).save(os.path.join(OUT, "hero_right_1.png"))

# 아이템 드는 포즈: 정면 그림 + 위로 올린 두 팔
p = load("hero_down_0")
px = p.load()
w, h = p.size
fur = px[8, 13]
dark = (88, 52, 30, 255)
# 어깨(y=9)에서 머리 옆으로 올라가는 팔. 바깥쪽 한 줄은 진한 테두리예요.
for y in range(2, 10):
    px[2, y] = dark
    px[3, y] = fur
    px[13, y] = dark
    px[12, y] = fur
# 머리 위에서 물건을 받치는 손(2×2)
for x, y in ((3, 0), (4, 0), (3, 1), (4, 1), (11, 0), (12, 0), (11, 1), (12, 1)):
    px[x, y] = fur
for x, y in ((2, 1), (5, 0), (13, 1), (10, 0)):
    px[x, y] = dark
p.save(os.path.join(OUT, "hero_pickup.png"))
print("done")
