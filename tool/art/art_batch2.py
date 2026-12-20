"""잼민이 두 번째 그림 묶음(12/20 밤)을 잘라 게임 그림으로 만들어요.

usage: python3 -I tool/art/art_batch2.py IN_DIR assets/sprites
IN_DIR 안 파일(드라이브 이름 → 여기 이름):
  06_올빼미상인방_장식시트 → props_owl.png      07_보물방_장식시트 → props_treasure.png
  04_골든리트리버_루멘_양손검 → lumen_2h.png    11_드롭템_무기특수아이콘_촛농 → drops_icons.png
  12_전투VFX → vfx.png                          13_무기베기궤적 → slash.png
  14_유물아이콘_v2 → relics_v2.png
"""
import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
IN, OUT = sys.argv[1], sys.argv[2]


def keyed(name):
    """마젠타 바탕을 투명하게, 가장자리 분홍 번짐을 빼요."""
    a = np.array(Image.open(os.path.join(IN, name)).convert("RGBA")).astype(int)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    bg = (r > 110) & (b > 110) & (r - g > 55) & (b - g > 55)
    band = bg.copy()
    for d in range(1, 4):
        band |= np.roll(bg, d, 0) | np.roll(bg, -d, 0) | np.roll(bg, d, 1) | np.roll(bg, -d, 1)
    band &= ~bg
    m = np.minimum(r, b)
    spill = band & (m > g + 10)
    a[..., 0] = np.where(spill, np.clip(r - (m - g) * 0.8, 0, 255), r)
    a[..., 2] = np.where(spill, np.clip(b - (m - g) * 0.8, 0, 255), b)
    a[..., 3] = np.where(bg, 0, 255)
    return Image.fromarray(a.astype(np.uint8), "RGBA")


def trim(im):
    bb = im.getchannel("A").getbbox()
    return im.crop(bb) if bb else im


def scale(im, s, soft=False):
    """미리 곱한 알파로 줄이고, 가장자리를 딱 끊어요(soft면 반투명 그대로)."""
    tw, th = max(1, round(im.width * s)), max(1, round(im.height * s))
    arr = np.array(im).astype(np.float32)
    al = arr[..., 3:4] / 255.0
    pre = np.concatenate([arr[..., :3] * al, arr[..., 3:4]], axis=2)
    sm = np.array(Image.fromarray(pre.astype(np.uint8), "RGBA").resize((tw, th), Image.Resampling.BOX)).astype(np.float32)
    alpha = sm[..., 3:4]
    rgb = np.where(alpha > 0, sm[..., :3] / np.maximum(alpha, 1) * 255.0, 0)
    out_a = alpha if soft else np.where(alpha > 110, 255, 0)
    return Image.fromarray(np.concatenate([np.clip(rgb, 0, 255), out_a], axis=2).astype(np.uint8), "RGBA")


def save(im, name):
    im.save(os.path.join(OUT, name + ".png"))


def by_boxes(sheet, names, s, pad=6, soft=False):
    """조각마다 따로 떨어진 시트: 덩어리를 찾아 줄 순서(위→아래, 왼→오른)로 이름을 붙여요."""
    import cv2
    im = keyed(sheet)
    m = (np.array(im)[..., 3] > 0).astype(np.uint8)
    m = cv2.dilate(m, np.ones((2 * pad + 1, 2 * pad + 1), np.uint8))
    n, _, st, _ = cv2.connectedComponentsWithStats(m)
    bx = [(x, y, x + w, y + h) for x, y, w, h, _ in st[1:] if w * h > 2500]
    rows = sorted(bx, key=lambda b: b[1])
    out, cur = [], []
    for b in rows:  # 줄 나누기: 위쪽 끝이 120픽셀 넘게 떨어지면 새 줄
        if cur and b[1] - cur[0][1] > 120:
            out += sorted(cur, key=lambda c: c[0])
            cur = []
        cur.append(b)
    out += sorted(cur, key=lambda c: c[0])
    assert len(out) == len(names), (sheet, len(out))
    for b, nm in zip(out, names):
        if nm:
            save(scale(trim(im.crop(b)), s, soft), nm)


def by_grid(sheet, cols, rows, names, s, soft=False, box=None):
    im = keyed(sheet)
    x0, y0, x1, y1 = box or (0, 0, im.width, im.height)
    cw, ch = (x1 - x0) / cols, (y1 - y0) / rows
    for i, nm in enumerate(names):
        if not nm:
            continue
        c, r = i % cols, i // cols
        cell = im.crop((round(x0 + c * cw), round(y0 + r * ch), round(x0 + (c + 1) * cw), round(y0 + (r + 1) * ch)))
        save(scale(trim(cell), s, soft), nm)


# 1) 올빼미 상점방·보물방 장식: 타일(16픽셀) 기준으로 0.13배
S_PROP = 0.13
by_boxes("props_owl.png", [
    "decor_owl_shelf", "decor_owl_barrels", "decor_owl_crates", "decor_owl_sack",
    "decor_owl_table", "decor_owl_candles", "decor_owl_books", "decor_owl_sign",
    "decor_owl_rug", "decor_owl_cage", "decor_owl_scale", "decor_owl_papers"], S_PROP)
by_grid("props_treasure.png", 4, 3, [
    "decor_tr_coins", "decor_tr_coins_small", "decor_tr_brazier", "decor_tr_pillar",
    "decor_tr_statue", "decor_tr_vases", "decor_tr_jar", "decor_tr_banner",
    "decor_tr_rug", "decor_tr_skull", "decor_tr_chests", "decor_tr_chain"], S_PROP)

# 2) 드롭템·무기 아이콘·특수 버튼 아이콘·촛농 웅덩이
im = keyed("drops_icons.png")
for b, nm, h in [
    ((95, 216, 193, 360), "drop_oil", 9), ((343, 248, 521, 345), "drop_ash", 6),
    ((639, 208, 801, 369), "weapon_one", 16), ((909, 190, 1107, 387), "weapon_two", 20),
    ((63, 513, 225, 652), "icon_talk", 28), ((356, 504, 508, 652), "icon_pick", 28),
    ((617, 514, 823, 639), "wax_0", 10), ((928, 514, 1089, 638), "wax_1", 10)]:
    piece = trim(im.crop(b))
    save(scale(piece, h / piece.height), nm)

# 3) 유물 아이콘 v2(13종). 앞 6개 말고도 앞으로 쓸 유물 이름을 붙여 둬요.
im = keyed("relics_v2.png")
by_grid_names = [
    "relic_thickWick", "relic_glassShade", "relic_bigOilCan", "relic_emberPouch", "relic_pilgrimHeart",
    "relic_whetstone", "relic_dagger", "relic_lightBoots", "relic_skullCoin", "relic_ashPouch",
    None, "relic_flameCage", "relic_redWick", "relic_spiritLantern", None]
for i, nm in enumerate(by_grid_names):
    if not nm:
        continue
    c, r = i % 5, i // 5
    if r == 2:  # 마지막 줄 3개는 가운데로 모여 있어요
        cell = im.crop((230 + (c - 1) * 230, 540, 230 + c * 230, 800))
    else:
        cell = im.crop((c * 230, 60 + r * 240, (c + 1) * 230, 60 + (r + 1) * 240))
    piece = trim(cell)
    save(scale(piece, 32 / max(piece.width, piece.height)), nm)

# 4) 전투 효과: 불꽃 투사체 3장, 맞음 불꽃 3장, 처치 연기 4장(반투명 그대로)
by_grid("vfx.png", 3, 1, ["fx_bolt_0", "fx_bolt_1", "fx_bolt_2"], 0.05, soft=True, box=(0, 30, 1152, 260))
by_grid("vfx.png", 3, 1, ["fx_hit_0", "fx_hit_1", "fx_hit_2"], 0.07, soft=True, box=(0, 280, 1152, 590))
by_grid("vfx.png", 4, 1, ["fx_smoke_0", "fx_smoke_1", "fx_smoke_2", "fx_smoke_3"], 0.11, soft=True, box=(0, 620, 1152, 850))

# 5) 베기 궤적: 위 줄 한손검, 아래 줄 양손검. 볼록한 쪽이 왼쪽(게임에서 돌려 써요).
for r, who in enumerate(["slash1", "slash2"]):
    im = keyed("slash.png")
    for c in range(3):
        cell = im.crop((c * 384, r * 432, (c + 1) * 384, (r + 1) * 432))
        save(scale(trim(cell), 0.125, soft=True), f"fx_{who}_{c}")  # 궤적만 남겨 줄여요

# 6) 양손검 루멘: 줄 1 서기, 줄 2 걷기, 줄 3 공격 / 칸: 앞, 뒤, 왼쪽 보기, 오른쪽 보기
im = keyed("lumen_2h.png")
cell = lambda c, r: im.crop((c * 288, r * 288, (c + 1) * 288, (r + 1) * 288))
body_h = trim(cell(0, 0)).height
s = 18 / body_h
dirs = ["down", "up", "left", "right"]
for r, kind in enumerate(["0", "1", "attack"]):
    for c, d in enumerate(dirs):
        cl = cell(c, r)
        bb = cl.getchannel("A").getbbox()
        cl = cl.crop((0, 0, 288, bb[3]))  # 발밑을 아래 끝에 맞춰요
        nm = f"hero2h_attack_{d}" if kind == "attack" else f"hero2h_{d}_{kind}"
        save(scale(cl, s), nm)
print("done")
