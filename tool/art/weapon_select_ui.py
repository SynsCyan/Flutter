"""잼민이 무기 선택 화면 조각 그림(weapon_select_ui.png, 12/23)을 잘라 써요.

시트 한 장에 조각이 따로따로 있어요(분홍 배경).
  - 왼쪽 큰 판: 무기 선택 판. 위에 이름표 판이 붙어 있어서, 이름표는 따로 떼고
    판 윗변은 옆 레일로 메워요(게임에서 판 가운데를 늘려도 이름표가 안 늘어나게).
  - 가운데: 무기 칸(보통 / 고름, 금빛 테두리)
  - 오른쪽 위: 무기 그림 틀(보통 / 고름)
  - 오른쪽 가운데: 진행 버튼(보통 / 누름, 오른쪽에 화살표 홈)
  - 오른쪽 아래: 장점(초록)·단점(빨강) 꼬리표
시트는 게임보다 크게 그려져 있어서 반으로 줄여요(가장 가까운 픽셀).

usage: python3 -I tool/art/weapon_select_ui.py weapon_select_ui.png assets/ui/weapon_select
"""
import os
import sys

import cv2
import numpy as np
from PIL import Image

SRC, OUT = sys.argv[1], sys.argv[2]
os.makedirs(OUT, exist_ok=True)


def clear_magenta(im):
    a = np.array(im.convert("RGBA")).astype(int)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    pink = (r > 110) & (b > 110) & (r - g > 55) & (b - g > 55)
    tint = (r - g > 35) & (b - g > 35) & (r > 90) & (b > 90)
    near = cv2.dilate(pink.astype(np.uint8), np.ones((3, 3), np.uint8)) > 0
    a[..., 3] = np.where(pink | (tint & near), 0, 255)
    return Image.fromarray(a.astype(np.uint8))


def half(im):
    return im.resize((im.width // 2, im.height // 2), Image.NEAREST)


def save(im, name):
    half(im).save(os.path.join(OUT, name + ".png"))


sheet = clear_magenta(Image.open(SRC))

# 1) 판: 레일 윗변(y 118)부터 잘라요. 이름표가 덮은 윗변은 이름표 왼쪽 레일 한 줄로 메워요.
frame = np.array(sheet.crop((45, 118, 448, 666)))
plaque_x0, plaque_x1, rail_bottom = 145 - 45, 350 - 45, 176 - 118
frame[:rail_bottom, plaque_x0:plaque_x1] = frame[:rail_bottom, plaque_x0 - 5:plaque_x0 - 4]
save(Image.fromarray(frame), "panel")
save(sheet.crop((145, 88, 350, 178)), "plaque")

# 2) 무기 칸 보통 / 고름
save(sheet.crop((489, 206, 987, 364)), "row")
save(sheet.crop((489, 394, 987, 552)), "row_selected")

# 3) 무기 그림 틀 보통 / 고름
save(sheet.crop((1028, 119, 1146, 237)), "icon_frame")
save(sheet.crop((1176, 119, 1294, 237)), "icon_frame_selected")

# 4) 진행 버튼 보통 / 누름
save(sheet.crop((1028, 278, 1294, 402)), "button")
save(sheet.crop((1028, 432, 1294, 557)), "button_down")

# 5) 장점 / 단점 꼬리표
save(sheet.crop((1028, 591, 1148, 647)), "tag_pro")
save(sheet.crop((1176, 591, 1294, 647)), "tag_con")
