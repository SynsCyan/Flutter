"""Cut the Gemini sheets into small game sprites.

usage: python3 -I slice.py IN_DIR OUT_DIR
- magenta (or the sheet's plain corner colour) becomes transparent
- the Gemini star in the lower-right corner is left out or painted over
- every piece is shrunk to 16px-based sizes for the 320x180 screen
"""
import os
import sys

import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from analyze import bg_mask, boxes  # noqa: E402

IN, OUT = sys.argv[1], sys.argv[2]
os.makedirs(OUT, exist_ok=True)


def load(name):
    return Image.open(os.path.join(IN, name)).convert("RGB")


def keyed(im):
    """RGB sheet -> RGBA with the background made clear and the pink edge removed."""
    arr = np.array(im)
    r, g, b = arr[..., 0].astype(int), arr[..., 1].astype(int), arr[..., 2].astype(int)
    bg = bg_mask(arr)
    corner = arr[2, 2].astype(int)
    if corner[0] > 180 and corner[1] < 90 and corner[2] > 180:
        bg |= (r > 110) & (b > 110) & (g < 0.55 * np.minimum(r, b))
    # band of pixels next to the background (anti-aliased edge)
    band = bg.copy()
    for d in range(1, 5):
        band |= np.roll(bg, d, 0) | np.roll(bg, -d, 0) | np.roll(bg, d, 1) | np.roll(bg, -d, 1)
    band &= ~bg
    m = np.minimum(r, b)
    spill = band & (m > g + 10)
    rr = np.where(spill, np.clip(r - (m - g) * 0.8, 0, 255), r)
    bb = np.where(spill, np.clip(b - (m - g) * 0.8, 0, 255), b)
    rgb = np.dstack([rr, g, bb]).astype(np.uint8)
    a = np.where(bg, 0, 255).astype(np.uint8)
    return Image.fromarray(np.dstack([rgb, a]), "RGBA")


def trim(im):
    bbox = im.getchannel("A").getbbox()
    return im.crop(bbox) if bbox else im


def shrink(im, w, h, fit=True):
    """Premultiplied box shrink, then hard alpha so edges stay pixel-crisp."""
    if fit:
        s = min(w / im.width, h / im.height)
        tw, th = max(1, round(im.width * s)), max(1, round(im.height * s))
    else:
        tw, th = w, h
    arr = np.array(im).astype(np.float32)
    a = arr[..., 3:4] / 255.0
    pre = np.concatenate([arr[..., :3] * a, arr[..., 3:4]], axis=2)
    small = np.array(Image.fromarray(pre.astype(np.uint8), "RGBA").resize((tw, th), Image.Resampling.BOX)).astype(np.float32)
    alpha = small[..., 3:4]
    rgb = np.where(alpha > 0, small[..., :3] / np.maximum(alpha, 1) * 255.0, 0)
    out_a = np.where(alpha > 110, 255, 0)
    out = np.concatenate([np.clip(rgb, 0, 255), out_a], axis=2).astype(np.uint8)
    res = Image.fromarray(out, "RGBA")
    if fit and (tw, th) != (w, h):
        canvas = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        canvas.paste(res, ((w - tw) // 2, h - th), res)  # stand on the bottom
        res = canvas
    return res


def save(im, name):
    im.save(os.path.join(OUT, name))


def tile_rgb(im, box, inset=3):
    x0, y0, x1, y1 = box
    return im.crop((x0 + inset, y0 + inset, x1 - inset, y1 - inset)).resize((16, 16), Image.Resampling.BOX)


# ---------- dungeon tiles (6 x 3 squares) ----------
tiles = load("tiles.png")
tb = boxes(np.array(tiles))
assert len(tb) == 18, len(tb)
# stairs: the star sits on the right half, the stairs are mirror-symmetric
x0, y0, x1, y1 = tb[17]
st = tiles.crop((x0, y0, x1, y1))
half = st.width // 2
left = st.crop((0, 0, half, st.height)).transpose(Image.Transpose.FLIP_LEFT_RIGHT)
st.paste(left, (st.width - half, 0))
tiles.paste(st, (x0, y0))
names = {0: "floor_0", 1: "floor_1", 2: "floor_rubble", 3: "floor_cracked", 4: "floor_moss",
         5: "wall_face", 6: "wall_face_moss", 13: "wall_side_l", 14: "wall_side_r",
         15: "door_open", 16: "door_barred", 17: "stairs"}
for i, n in names.items():
    save(tile_rgb(tiles, tb[i]).convert("RGBA"), f"{n}.png")
# plain bricks (from the lower part of the wall face) for thick walls
x0, y0, x1, y1 = tb[13]
bricks = tiles.crop((x0 + 40, y0 + 40, x1 - 6, y1 - 30)).resize((16, 16), Image.Resampling.BOX)
save(bricks.convert("RGBA"), "wall_bricks.png")

# ---------- objects ----------
obj = keyed(load("objects.png"))
ob = boxes(np.array(load("objects.png")))
pick = {2: ("pedestal_off", 14, 16), 3: ("pedestal_on", 14, 16), 5: ("chest", 16, 14), 4: ("chest_open", 16, 16),
        0: ("altar_off", 28, 32), 1: ("altar_on", 28, 32), 12: ("spring", 16, 16), 13: ("spring_dry", 16, 16)}
for i, (n, w, h) in pick.items():
    save(shrink(trim(obj.crop(ob[i])), w, h), f"{n}.png")
for i, n in {6: "crumble", 8: "crumble_cracking", 9: "pit", 10: "spike_down", 11: "spike_up"}.items():
    x0, y0, x1, y1 = ob[i]
    sq = obj.crop((x0 + 2, y0 + 2, x1 - 2, y1 - 2))
    save(shrink(sq, 16, 16, fit=False), f"{n}.png")

# ---------- graveyard props ----------
props = keyed(load("props.png"))
pb = boxes(np.array(load("props.png")))
for i, (n, w, h) in {0: ("grave_0", 14, 16), 1: ("grave_1", 14, 16), 2: ("grave_2", 14, 16),
                     4: ("candles", 12, 16), 6: ("bones", 14, 10)}.items():
    save(shrink(trim(props.crop(pb[i])), w, h), f"{n}.png")

# ---------- flames (HUD hearts) ----------
fl = keyed(load("flames.png"))
fb = boxes(np.array(load("flames.png")))
for i, n in {0: "flame_lit", 1: "flame_lit2", 2: "flame_shield", 3: "flame_empty"}.items():
    save(shrink(trim(fl.crop(fb[i])), 32, 32), f"{n}.png")


# ---------- characters: 4 x 4 grids ----------
def grid(name, cols, rows, frames, w, h, prefix):
    im = keyed(load(name))
    cw, ch = im.width // cols, im.height // rows
    for (c, r), n in frames.items():
        cell = trim(im.crop((c * cw, r * ch, (c + 1) * cw, (r + 1) * ch)))
        save(shrink(cell, w, h), f"{prefix}_{n}.png")


# rows: 0 front, 1 back, 2 side facing left, 3 side facing right (frame 3,3 has the star: unused)
four_dirs = {(0, 0): "down_0", (1, 0): "down_1", (0, 1): "up_0", (1, 1): "up_1",
             (0, 2): "left_0", (1, 2): "left_1", (0, 3): "right_0", (1, 3): "right_1"}
grid("rat.png", 4, 4, four_dirs, 14, 12, "rat")
grid("ratking.png", 4, 4, four_dirs, 30, 28, "ratking")
grid("blob.png", 4, 4, {(0, 0): "0", (1, 0): "1", (2, 0): "squash"}, 14, 14, "blob")
# hero: row 0 idle (down, up, left, right), row 1 walk/dash, row 2 hurt, row 3 attack; (3,3) has the star
grid("hero.png", 4, 4, {(0, 0): "down_0", (1, 0): "up_0", (2, 0): "left_0", (3, 0): "right_0",
                        (0, 1): "down_1", (1, 1): "up_1", (2, 1): "dash_left", (3, 1): "dash_right",
                        (0, 2): "hurt", (0, 3): "attack_down", (1, 3): "attack_up", (2, 3): "attack_left"},
     16, 18, "hero")
# owl shop counter: 2 x 3 grid, top two rows are the counter poses; the star is in row 3
owl = keyed(load("owl.png"))
obx = boxes(np.array(load("owl.png")), gap=3)
obx = sorted(obx, key=lambda b: (b[1] // 200, b[0]))
for i, n in {0: "idle", 1: "blink"}.items():
    save(shrink(trim(owl.crop(obx[i])), 28, 26), f"owl_{n}.png")

print("done", len(os.listdir(OUT)))
# attack facing right is the mirror of attack facing left (the sheet's own one has the star)
Image.open(os.path.join(OUT, "hero_attack_left.png")).transpose(Image.Transpose.FLIP_LEFT_RIGHT).save(
    os.path.join(OUT, "hero_attack_right.png"))
