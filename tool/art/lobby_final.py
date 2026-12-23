"""잼민이 최종 로비(wick_lobby_최종_레이어.html, 12/20 밤)에서 그림을 꺼내요.

usage: python3 -I tool/art/lobby_final.py LOBBY_HTML
- 빈 배경 1280x720 → assets/ui/lobby/bg.webp
- 캐릭터·까마귀 5장(SPRITES 자리 그대로) → assets/ui/lobby/<id>.png
- 고르면 그리는 둘레: HTML처럼 그림 모양을 8방향으로 4픽셀(바깥)·2픽셀(안쪽) 넓혀 색을 칠해요
  → assets/ui/lobby/<id>_outer.png, <id>_inner.png (사방 PAD픽셀 크게)
- 화면 위 버튼·영혼 구슬 칸·정보 카드 틀·동작 버튼·설정 창 부품 → assets/ui/lobby/ui_*.png
"""
import base64
import io
import os
import re
import sys

import numpy as np
from PIL import Image

OUT = "assets/ui/lobby"
PAD = 8
os.makedirs(OUT, exist_ok=True)
s = open(sys.argv[1], encoding="utf-8").read()
uris = [m.group(1) for m in re.finditer(r"data:image/png;base64,([A-Za-z0-9+/=]+)", s)]
# HTML 안에 나오는 순서 그대로예요.
names = ["home", None, "settings", None, "sound", None, "muted", None, "soul_badge", "soul", "pill", "check",
         "card_gold", "card_cyan", "close", "btn_gold", None, "btn_cyan", None,
         # 12/23 환경 설정 창: 볼륨 막대, 손잡이(배경음 금색·효과음 청록), 켜기/끄기 단추
         "track", "thumb_gold", None, "thumb_cyan", None, "toggle_off", "toggle_on", "toggle_on_cyan", "bg", "fox", "retriever", "cat", "bear", "raven"]
assert len(uris) == len(names), len(uris)
GOLD = ((255, 199, 90), (255, 246, 210))
CYAN = ((92, 225, 230), (226, 254, 255))


def grow(mask, r):
    out = mask.copy()
    h, w = mask.shape
    for k in range(1, r + 1):
        for dx, dy in ((-k, 0), (k, 0), (0, -k), (0, k), (-k, -k), (k, -k), (-k, k), (k, k)):
            sh = np.zeros_like(mask)
            sh[max(0, dy):h + min(0, dy), max(0, dx):w + min(0, dx)] = mask[max(0, -dy):h - max(0, dy),
                                                                              max(0, -dx):w - max(0, dx)]
            out |= sh
    return out


for uri, nm in zip(uris, names):
    if nm is None:
        continue
    im = Image.open(io.BytesIO(base64.b64decode(uri))).convert("RGBA")
    if nm == "bg":
        im.convert("RGB").save(f"{OUT}/bg.webp", quality=92)
    elif nm in ("fox", "retriever", "cat", "bear", "raven"):
        im.save(f"{OUT}/{nm}.png", optimize=True)
        a = np.array(im)[:, :, 3] > 20
        m = np.zeros((a.shape[0] + 2 * PAD, a.shape[1] + 2 * PAD), bool)
        m[PAD:-PAD, PAD:-PAD] = a
        col = CYAN if nm == "raven" else GOLD
        for part, r, c in (("outer", 4, col[0]), ("inner", 2, col[1])):
            g = grow(m, r)
            o = np.zeros(m.shape + (4,), np.uint8)
            o[g] = c + (255,)
            Image.fromarray(o).save(f"{OUT}/{nm}_{part}.png", optimize=True)
    else:
        im.save(f"{OUT}/ui_{nm}.png", optimize=True)
print("lobby done")
