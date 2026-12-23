"""잼민이 그림 세 장을 잘라 게임 화면 양옆 판(HUD) 그림으로 써요 (12/20).

  - 02 인게임 HUD 프레임(4면벽문_가운데비움): 판 테두리, 칸 테두리, 기름 막대 틀,
    공격·랜턴·구르기·일시정지 버튼, 조이스틱 받침과 손잡이 -> assets/ui/hud/
  - 04 유물 아이콘 13종 -> assets/sprites/relic_<이름>.png (높이 32픽셀; 12/20 밤 v2로 바뀜: art_batch2.py)
  - 05 미니맵 특수방 아이콘 5종 -> assets/sprites/mm_<방>.png (16픽셀 도트 칸)

usage: python3 -I tool/art/hud_parts.py IN_DIR assets
  IN_DIR: hud_mock.png(02), relics.png(04), minimap.png(05)
"""
import os
import sys

import numpy as np
from PIL import Image, ImageDraw

IN, OUT = sys.argv[1], sys.argv[2]
HUD = os.path.join(OUT, "ui", "hud")
SPR = os.path.join(OUT, "sprites")
os.makedirs(HUD, exist_ok=True)


def load(name):
    return Image.open(os.path.join(IN, name)).convert("RGBA")


def clear_magenta(im):
    a = np.array(im).astype(int)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    pink = (r > 110) & (b > 110) & (r - g > 55) & (b - g > 55)
    a[..., 3] = np.where(pink, 0, 255)
    return Image.fromarray(a.astype(np.uint8))


def hard_alpha(im):
    a = np.array(im)
    a[..., 3] = np.where(a[..., 3] >= 128, 255, 0)
    return Image.fromarray(a)


def circle(im, cx, cy, r):
    """둥근 버튼: 원 밖을 투명하게 해요."""
    mask = Image.new("L", im.size, 0)
    ImageDraw.Draw(mask).ellipse((cx - r, cy - r, cx + r, cy + r), fill=255)
    out = im.copy()
    out.putalpha(mask)
    return out


def fill_disc(im, cx, cy, r, color):
    out = im.copy()
    ImageDraw.Draw(out).ellipse((cx - r, cy - r, cx + r, cy + r), fill=color)
    return out


mock = load("hud_mock.png")

# 판 테두리: 왼쪽 판(0~182) 맨 위 20줄 + 깨끗한 가운데 2줄(y 470) + 맨 아래 20줄로 182x42 한 장을 만들어요.
# 게임에서 가운데 2줄을 세로로, 모서리 판(가로 32픽셀) 사이를 가로로 늘려요. 아래 20줄에 걸친 조이스틱 테두리는 판 바탕색으로 덮어요.
L = mock.crop((0, 0, 182, 640))
bg = L.getpixel((90, 470))
bottom = L.crop((0, 620, 182, 640))
ImageDraw.Draw(bottom).rectangle((32, 0, 150, 9), fill=bg)
panel = Image.new("RGBA", (182, 42))
panel.paste(L.crop((0, 0, 182, 20)), (0, 0))
panel.paste(L.crop((0, 470, 182, 472)), (0, 20))
panel.paste(bottom, (0, 22))
panel.save(os.path.join(SPR, "hud_panel.png"))  # 화면 그리기에서 9칸으로 늘려 그려요

# 칸 테두리: 미니맵 칸. 안쪽 그림(지도)은 안쪽 색으로 덮어요.
box = mock.crop((1326, 56, 1481, 212))
inner = box.getpixel((30, 30))
ImageDraw.Draw(box).rectangle((16, 16, box.width - 17, box.height - 17), fill=inner)
box.save(os.path.join(SPR, "hud_box.png"))  # 12/21: 웹에서 늘림이 깨져서 직접 9칸으로 그려요

# 기름 막대 틀: 주황 기름을 빈 홈 색으로 덮어요(게임이 기름 양만큼 다시 채워 그려요).
oil = mock.crop((10, 320, 168, 385))
trough = oil.getpixel((143, 35))
ImageDraw.Draw(oil).rectangle((11, 25, 136, 45), fill=trough)
oil.save(os.path.join(SPR, "hud_oil_frame.png"))  # 화면 그리기에서 바로 쓰려고 sprites에 둬요

# 둥근 버튼
dodge = circle(mock.crop((1324, 410, 1402, 487)), 39, 38, 36)
dodge.save(os.path.join(HUD, "button_dodge.png"))
# 그림 없는 둥근 버튼(대화·선택 아이콘을 위에 얹어요): 구르기 버튼 가운데를 바탕색으로 덮어요.
blank = fill_disc(dodge, 39, 38, 25, dodge.getpixel((39, 14)))
blank.save(os.path.join(HUD, "button_blank.png"))
circle(mock.crop((1402, 410, 1482, 487)), 40, 38, 36).save(os.path.join(HUD, "button_lantern.png"))
circle(mock.crop((1334, 487, 1472, 625)), 69, 69, 66).save(os.path.join(HUD, "button_attack.png"))
circle(mock.crop((1434, 2, 1490, 57)), 28, 28, 25).save(os.path.join(HUD, "button_pause.png"))

# 조이스틱: 받침(가운데 손잡이를 받침 안쪽 색으로 덮어요)과 손잡이
stick = mock.crop((15, 478, 160, 625))
base = fill_disc(stick, 74, 73, 34, stick.getpixel((74, 30)))
circle(base, 72, 73, 70).save(os.path.join(HUD, "stick_base.png"))
circle(mock.crop((52, 516, 127, 587)), 37, 35, 33).save(os.path.join(HUD, "stick_knob.png"))

# 유물 아이콘 13종(시트 순서: 일반 10, 강한 3). 이름 앞 6개는 지금 게임에 있는 유물이에요.
relics = clear_magenta(load("relics.png"))
RELICS = [
    ("thickWick", (58, 58, 216, 205)),  # 두꺼운 심지(감은 심지)
    ("bigOilCan", (321, 58, 483, 200)),  # 큰 기름통
    ("pilgrimHeart", (624, 68, 719, 184)),  # 순례자의 심장
    ("glassShade", (887, 48, 992, 205)),  # 유리 갓
    ("lightBoots", (1129, 47, 1286, 205)),  # 가벼운 장화
    ("ashPouch", (68, 299, 200, 457)),  # 재를 모으는 주머니
    ("oldKey", (331, 299, 478, 457)),
    ("moth", (583, 326, 761, 431)),
    ("inkBottle", (898, 299, 982, 457)),
    ("waxSeal", (1144, 304, 1276, 446)),
    ("flameCage", (52, 536, 220, 719)),  # 강한 유물
    ("redWick", (325, 556, 483, 714)),
    ("spiritLantern", (604, 530, 740, 730)),
]
for name, b in RELICS:
    im = relics.crop(b)
    s = 32 / max(im.width, im.height)
    im = im.resize((max(1, round(im.width * s)), max(1, round(im.height * s))), Image.LANCZOS)
    hard_alpha(im).save(os.path.join(SPR, f"relic_{name}.png"))

# 미니맵 특수방 아이콘: 도트 한 칸이 약 13.7픽셀이라 칸 수대로 줄여요.
mm = clear_magenta(load("minimap.png"))
for name, b in [
    ("treasure", (96, 160, 320, 352)),
    ("owlShop", (509, 156, 724, 356)),
    ("boss", (925, 143, 1122, 369)),
    ("trap", (1324, 160, 1538, 352)),
    ("fog", (1728, 160, 1952, 352)),
]:
    im = mm.crop(b)
    im = im.resize((max(1, round(im.width / 13.7)), max(1, round(im.height / 13.7))), Image.BOX)
    hard_alpha(im).save(os.path.join(SPR, f"mm_{name}.png"))
