"""잼민이 통합 목업(09_던전_벽문장식_통합목업_프레임)을 잘라 방 테두리 그림으로 써요 (12/20).

한 칸씩 붙인 벽이 서로 이어지지 않아서(시안님 후기 12/20), 목업의 벽을 통째로 조각내요.
  - 네 모서리, 위·아래·왼쪽·오른쪽 벽(이어 붙이는 조각)
  - 문: 위·아래·왼쪽·오른쪽 x 닫힘·열림
  - 위쪽 벽 장식: 촛불 벽감, 사슬, 횃불, 깃발, 해골 벽감
  - 바닥 칸 5장(보통 둘, 금 간 것, 부서진 것, 이끼 낀 것)
목업 1344x756 전체를 같은 비율(위 벽 높이 290 -> 48픽셀)로 줄여요.
오른쪽 아래 잼민이 별 표시는 왼쪽 아래 모서리를 뒤집어 덮어서 지워요.
위 문 열림은 07 시트(doors_top.png) 둘째 칸을 같은 크기로 잘라 써요.
아래 문 닫힘은 목업에 없어서, 열린 아래 문 위에 쇠창살을 그려 넣어요.

usage: python3 -I tool/art/slice_frame.py IN_DIR assets/sprites
  IN_DIR에 frame_mockup.png(09번)와 doors_top.png(07번)가 있어야 해요.
"""
import os
import sys

from PIL import Image, ImageDraw

IN, OUT = sys.argv[1], sys.argv[2]
S = 48 / 290  # 위 벽(테두리 포함) 290픽셀 -> 48픽셀

mock = Image.open(os.path.join(IN, "frame_mockup.png")).convert("RGBA")
top_sheet = Image.open(os.path.join(IN, "doors_top.png")).convert("RGBA")


def cut(src, box, size=None):
    piece = src.crop(box)
    if size is None:
        size = (max(1, round((box[2] - box[0]) * S)), max(1, round((box[3] - box[1]) * S)))
    return piece.resize(size, Image.BOX)


def keep_alpha(im):
    """줄이면서 생긴 반투명 가장자리를 0 또는 255로 정리해요."""
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            px[x, y] = (r, g, b, 255 if a >= 128 else 0)
    return im


def save(im, name):
    keep_alpha(im).save(os.path.join(OUT, name + ".png"))


def mirror(im):
    return im.transpose(Image.FLIP_LEFT_RIGHT)


# 모서리와 이어 붙이는 벽 조각
save(cut(mock, (0, 0, 165, 290)), "frame_tl")
save(cut(mock, (1180, 0, 1344, 290)), "frame_tr")
bl = cut(mock, (0, 632, 165, 756))
save(bl.copy(), "frame_bl")
save(mirror(bl), "frame_br")  # 별 표시가 있는 오른쪽 아래 대신 왼쪽 아래를 뒤집어요
save(cut(mock, (425, 0, 505, 290)), "frame_top")
save(cut(mock, (180, 632, 560, 756)), "frame_bottom")
left = cut(mock, (0, 540, 165, 625))
save(left.copy(), "frame_left")
save(mirror(left), "frame_right")

# 문
top_closed = cut(mock, (575, 80, 770, 292))
save(top_closed.copy(), "door_up_closed")
save(top_sheet.crop((405, 136, 600, 348)).resize(top_closed.size, Image.BOX), "door_up_open")
bottom_open = cut(mock, (570, 628, 775, 735))
save(bottom_open.copy(), "door_down_open")
bars = bottom_open.copy()
d = ImageDraw.Draw(bars)
w, h = bars.size
for x in range(9, w - 8, 4):  # 어두운 입구 위에 녹슨 쇠창살
    d.line([(x, 3), (x, h - 6)], fill=(110, 78, 58, 255))
d.line([(9, 7), (w - 9, 7)], fill=(90, 64, 50, 255))
save(bars, "door_down_closed")
left_open = cut(mock, (75, 312, 172, 538))
right_closed = cut(mock, (1172, 312, 1269, 538))
save(left_open.copy(), "door_left_open")
save(mirror(right_closed), "door_left_closed")
save(right_closed.copy(), "door_right_closed")
save(mirror(left_open), "door_right_open")

# 위쪽 벽 장식
for box, name in (((200, 118, 305, 238), "wall_candle_niche"), ((375, 55, 420, 228), "wall_chain"),
                  ((505, 78, 570, 240), "wall_torch"), ((900, 125, 975, 228), "wall_banner"),
                  ((1040, 118, 1145, 238), "wall_skull_niche")):
    save(cut(mock, box), name)
# 바닥: 목업 바닥은 84픽셀 석판이 바둑판처럼 깔려 있어요(줄눈 x=165+84i, y=294+84j).
# 석판 하나를 16x16 바닥 칸 하나로 줄여요. 왼쪽·위 줄눈이 들어가서 이어 붙이면 바둑판이 돼요(12/20).
for (i, j), name in (((1, 0), "floor_0"), ((3, 0), "floor_1"), ((4, 0), "floor_cracked"),
                     ((11, 1), "floor_rubble"), ((1, 1), "floor_moss")):
    x0, y0 = 165 + 84 * i, 294 + 84 * j
    save(mock.crop((x0, y0, x0 + 84, y0 + 84)).resize((16, 16), Image.BOX), name)
print("ok")
