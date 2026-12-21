"""잼민이 통합 목업(09_던전_벽문장식_통합목업_프레임)을 잘라 방 테두리 그림으로 써요 (12/20).

한 칸씩 붙인 벽이 서로 이어지지 않아서(시안님 후기 12/20), 목업의 벽을 통째로 조각내요.
  - 네 모서리, 위·아래·왼쪽·오른쪽 벽(이어 붙이는 조각)
  - 문: 위·아래·왼쪽·오른쪽 x 닫힘·열림
  - 위쪽 벽 장식: 촛불 벽감, 사슬, 횃불, 깃발, 해골 벽감
  - 바닥 칸 5장(보통 둘, 금 간 것, 부서진 것, 이끼 낀 것)
목업 1344x756 전체를 같은 비율(S = 48/290)로 줄여요. 위 벽은 벽돌 세 줄을 빼서 32픽셀이에요.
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

# 위쪽 벽이 너무 두껍다는 후기(12/20 오후)로, 위 벽 벽돌 세 줄(y 93~191, 줄눈에서 줄눈까지)을 빼서
# 위 테두리를 48 -> 32픽셀로 줄여요. 위쪽 조각은 이 짧은 그림에서 잘라요.
CUT0, CUT1 = 93, 191
short = Image.new("RGBA", (mock.width, mock.height - (CUT1 - CUT0)))
short.paste(mock.crop((0, 0, mock.width, CUT0)), (0, 0))
short.paste(mock.crop((0, CUT1, mock.width, mock.height)), (0, CUT0))
TOP_H = 292 - (CUT1 - CUT0)  # 짧은 그림에서 위 벽이 끝나는 곳(194)


def magenta_clear(im):
    """07 시트처럼 분홍 배경이 있는 그림은 분홍을 투명하게 해요."""
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = px[x, y]
            if r > 110 and b > 110 and r - g > 55 and b - g > 55:
                px[x, y] = (0, 0, 0, 0)
    return im


def mirror_v(im):
    """조각과 위아래 뒤집은 조각을 이어 붙여서, 이어 붙여도 끊긴 자리가 안 보이게 해요."""
    out = Image.new("RGBA", (im.width, im.height * 2))
    out.paste(im, (0, 0))
    out.paste(im.transpose(Image.FLIP_TOP_BOTTOM), (0, im.height))
    return out


def flip_v(im):
    """위아래만 뒤집어요."""
    return im.transpose(Image.FLIP_TOP_BOTTOM)


def mirror_h(im):
    out = Image.new("RGBA", (im.width * 2, im.height))
    out.paste(im, (0, 0))
    out.paste(im.transpose(Image.FLIP_LEFT_RIGHT), (im.width, 0))
    return out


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


# 위·아래 벽(12/20 다섯째 후기): 구석이 안 이어져서 모서리 그림을 없앴어요.
# 위 벽 조각을 테두리 돌(위 8줄)과 벽돌 면(아래 24줄)으로 나누고, 아래 벽은 같은 조각을 위아래로 뒤집어 써요.
# 게임은 이 띠들을 이어 그리고, 구석에서 벽돌 면끼리 45도로 맞물리게 잘라요(world_painter._frame).
top = mirror_h(cut(short, (425, 0, 505, TOP_H)))
RIM = 8
save(top.crop((0, 0, top.width, RIM)), "frame_top_rim")
save(top.crop((0, RIM, top.width, top.height)), "frame_top_face")
save(flip_v(top.crop((0, 0, top.width, RIM))), "frame_bottom_rim")
save(flip_v(top.crop((0, RIM, top.width, top.height))), "frame_bottom_face")
outer = cut(mock, (0, 449, 60, 529))
inner = mirror_v(cut(mock, (60, 562, 165, 626)))
save(outer.copy(), "frame_left_outer")
save(inner.copy(), "frame_left_inner")
save(mirror(outer), "frame_right_outer")
save(mirror(inner), "frame_right_inner")
# 거미줄: 목업 그림은 뒤 벽돌이 딸려 와서, 구석에 맞게 줄만 새로 그려요(12/20).
import math
web = Image.new("RGBA", (22, 22), (0, 0, 0, 0))
wd = ImageDraw.Draw(web)
SILK, FAINT = (214, 218, 232, 255), (150, 156, 182, 255)
angles = [0, 24, 46, 68, 90]
ends = [(round(21 * math.cos(math.radians(t))), round(21 * math.sin(math.radians(t)))) for t in angles]
for e in ends:
    wd.line([(0, 0), e], fill=SILK)
for rad, col in ((6, FAINT), (11, SILK), (16, FAINT)):
    pts = [(round(rad * math.cos(math.radians(t))), round(rad * math.sin(math.radians(t)))) for t in angles]
    for p0, p1 in zip(pts, pts[1:]):
        wd.line([p0, p1], fill=col)
save(web.copy(), "wall_cobweb")
save(mirror(web), "wall_cobweb_r")
save(flip_v(web), "wall_cobweb_bl")
save(flip_v(mirror(web)), "wall_cobweb_br")

# 문
# 위 문: 위 테두리가 얇아져서 0.8배로 줄여요. 열린 문은 07 시트에서 분홍을 지우고 아래 분홍 줄을 빼서 잘라요.
dw, dh = round(195 * S * 0.8), round(212 * S * 0.8)
top_closed = cut(mock, (575, 80, 770, 292), (dw, dh))
save(top_closed.copy(), "door_up_closed")
opened = magenta_clear(top_sheet.crop((405, 136, 600, 344)))
save(opened.resize((dw, dh), Image.BOX), "door_up_open")
# 아래 문: 아래 벽이 위 벽과 같은 두께가 되어서(12/20), 위 문을 위아래로 뒤집어 써요.
save(flip_v(top_closed), "door_down_closed")
save(flip_v(opened.resize((dw, dh), Image.BOX)), "door_down_open")
# 옆문: "좌우 문은 너무 낮다"(12/20) → 3칸(48픽셀) 높이로 키워요.
# "옆문 폭을 줄이자"(12/21) → 높이는 그대로 두고 가로 폭을 21에서 벽 두께인 16픽셀로 줄여요.
SIDE = 48 / 226
sw, sh = 16, 48
left_open = cut(mock, (75, 312, 172, 538), (sw, sh))
right_closed = cut(mock, (1172, 312, 1269, 538), (sw, sh))
save(left_open.copy(), "door_left_open")
save(mirror(right_closed), "door_left_closed")
save(right_closed.copy(), "door_right_closed")
save(mirror(left_open), "door_right_open")

# 위쪽 벽 장식: 짧아진 위 벽(벽돌 면 높이 약 22픽셀)에 들어가게 높이를 맞춰요.
for box, name, h in (((200, 118, 305, 238), "wall_candle_niche", 18), ((375, 55, 420, 228), "wall_chain", 20),
                     ((505, 78, 570, 240), "wall_torch", 20), ((900, 125, 975, 228), "wall_banner", 16),
                     ((1040, 118, 1145, 238), "wall_skull_niche", 18)):
    w = max(1, round((box[2] - box[0]) * h / (box[3] - box[1])))
    save(mock.crop(box).resize((w, h), Image.BOX), name)
# 바닥: 목업 바닥은 84픽셀 석판이 바둑판처럼 깔려 있어요(줄눈 x=165+84i, y=294+84j).
# 석판 하나를 16x16 바닥 칸 하나로 줄여요. 왼쪽·위 줄눈이 들어가서 이어 붙이면 바둑판이 돼요(12/20).
for (i, j), name in (((1, 0), "floor_0"), ((3, 0), "floor_1"), ((4, 0), "floor_cracked"),
                     ((11, 1), "floor_rubble"), ((1, 1), "floor_moss")):
    x0, y0 = 165 + 84 * i, 294 + 84 * j
    save(mock.crop((x0, y0, x0 + 84, y0 + 84)).resize((16, 16), Image.BOX), name)
print("ok")
