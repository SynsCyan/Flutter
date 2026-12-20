"""잼민이 상점 화면 그림을 잘라 상점 조각 그림으로 써요 (12/20).

까마귀 상인(로비)과 올빼미 상인(던전)이 같은 상점 화면을 써요. 모양은 같고 강조색만 달라요.
  - 07 조각 시트: 판 테두리, 물건 칸 3종, 사기·닫기 버튼, 재·구슬·열쇠 아이콘, 가격표, 화살표, 초상화 창
    (왼쪽 절반 청록 = 까마귀, 오른쪽 절반 금색 = 올빼미, 같은 조각이 651픽셀 옆에 있어요)
  - 08 올빼미 완성 예시: 오른쪽 아래 상점 방 배경(돌바닥, 촛불, 선반)만 잘라요. 별 표시는 지워요.
  - 02 올빼미 시트, 05 까마귀 마차 시트: 위 2x2 칸 = 초상화 표정 4개, 아래 줄 = 물건 아이콘
  - 06 올빼미 초상화 시트 아래 줄: 기름병 아이콘 등

usage: python3 -I tool/art/shop_ui.py IN_DIR assets/ui/shop
  IN_DIR: ui_sheet.png(07), owl_example.png(08 원본시트적용), owl_sheet.png(02 램프최종),
          raven_cutout.png(05 마차컷아웃 최종시트), owl_items.png(06 배경통일)
"""
import os
import sys

import cv2
import numpy as np
from PIL import Image

IN, OUT = sys.argv[1], sys.argv[2]
os.makedirs(OUT, exist_ok=True)


def load(name):
    return Image.open(os.path.join(IN, name)).convert("RGBA")


def clear_magenta(im):
    """분홍 배경을 투명하게 하고, 가장자리에 남은 분홍 기운을 1픽셀 깎아요."""
    a = np.array(im).astype(int)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    pink = (r > 110) & (b > 110) & (r - g > 55) & (b - g > 55)
    tint = (r - g > 35) & (b - g > 35) & (r > 90) & (b > 90)
    near = cv2.dilate(pink.astype(np.uint8), np.ones((3, 3), np.uint8)) > 0
    gone = pink | (tint & near)
    a[..., 3] = np.where(gone, 0, 255)
    return Image.fromarray(a.astype(np.uint8))


def fill_seams(im, xs, ys, width=3):
    """조각을 이어 붙인 자리에 생긴 분홍빛 줄을 지워요.

    세로 이음매는 바로 왼쪽 깨끗한 열로, 가로 이음매는 바로 위 깨끗한 행으로 덮어요.
    이음매 자리는 변 무늬가 이음매 방향으로 똑같아서 이렇게 덮어도 티가 안 나요.
    """
    a = np.array(im)
    for x in xs:
        a[:, x - width:x + width] = a[:, x - width - 1:x - width]
    for y in ys:
        a[y - width:y + width, :] = a[y - width - 1:y - width, :]
    return Image.fromarray(a)


def save(im, name):
    im.save(os.path.join(OUT, name + ".png"))


sheet = clear_magenta(load("ui_sheet.png"))
GOLD_DX = 651  # 금색 조각은 청록 조각보다 651픽셀 오른쪽에 있어요.

for color, dx in (("teal", 0), ("gold", GOLD_DX)):
    def c(box):
        x0, y0, x1, y1 = box
        return sheet.crop((x0 + dx, y0, x1 + dx, y1))

    # 판 테두리: 위 3칸 + 아래 3칸을 붙여 한 장으로 만들고, 게임에서 가운데를 늘려 써요.
    cols = [(41, 131), (151, 240), (260, 350)]
    rows = [(41, 132), (152, 243)]
    w = sum(x1 - x0 for x0, x1 in cols)
    h = sum(y1 - y0 for y0, y1 in rows)
    panel = Image.new("RGBA", (w, h))
    oy = 0
    for y0, y1 in rows:
        ox = 0
        for x0, x1 in cols:
            panel.paste(c((x0, y0, x1, y1)), (ox, oy))
            ox += x1 - x0
        oy += y1 - y0
    save(fill_seams(panel, [90, 179], [91]), f"panel_{color}")

    save(c((41, 263, 231, 358)), f"row_{color}")
    save(c((251, 262, 442, 358)), f"row_selected_{color}")
    save(c((462, 263, 652, 358)), f"row_sold_{color}")
    save(c((41, 377, 180, 444)), f"button_{color}")
    save(c((199, 378, 338, 444)), f"button_down_{color}")

    # 초상화 창 테두리: 안쪽(분홍과 별 표시)을 모두 비워요.
    frame = c((41, 565, 652, 715))
    fa = np.array(frame)
    fa[34:-34, 34:-34, 3] = 0
    save(Image.fromarray(fa), f"window_{color}")

# 색이 같은 조각은 한 번만 저장해요.
save(sheet.crop((357, 378, 423, 444)), "close")
save(sheet.crop((47, 483, 112, 528)), "icon_ash")
save(sheet.crop((144, 473, 205, 533)), "icon_orb")
save(sheet.crop((237, 471, 296, 534)), "icon_key")
save(sheet.crop((323, 468, 463, 538)), "price_tag")
save(sheet.crop((495, 475, 546, 530)), "arrow_up")
save(sheet.crop((587, 476, 639, 530)), "arrow_down")

# 상점 방 배경: 08 완성 예시의 초상화 창 아래쪽. 오른쪽 아래 별 표시는 주변 색으로 메워요.
ex = cv2.imread(os.path.join(IN, "owl_example.png"))
mask = np.zeros(ex.shape[:2], np.uint8)
mask[606:664, 1196:1252] = 255
ex = cv2.inpaint(ex, mask, 6, cv2.INPAINT_TELEA)
room = ex[448:756, 575:1344]
cv2.imwrite(os.path.join(OUT, "room_bg.png"), room)

# 초상화 표정 4개: 0 보통, 1 눈 감음(깜빡임), 2 손짓, 3 웃음
owl = clear_magenta(load("owl_sheet.png"))
for i, box in enumerate([(168, 64, 474, 385), (550, 64, 856, 385), (168, 448, 474, 769), (550, 448, 856, 769)]):
    save(owl.crop(box), f"owl_{i}")
raven = clear_magenta(load("raven_cutout.png"))
for i, box in enumerate([(165, 50, 477, 385), (546, 50, 858, 385), (165, 434, 477, 769), (546, 434, 858, 769)]):
    save(raven.crop(box), f"raven_{i}")

# 물건 아이콘
items = clear_magenta(load("owl_items.png"))
save(items.crop((658, 842, 746, 972)), "item_oil")  # 기름병
save(items.crop((436, 842, 589, 974)), "item_book")  # 유물(책)
save(raven.crop((841, 861, 936, 956)), "item_orb")  # 영혼 구슬
save(raven.crop((659, 830, 751, 982)), "item_lantern")  # 청록 등불
save(raven.crop((86, 835, 190, 980)), "item_jar")  # 구슬 병
