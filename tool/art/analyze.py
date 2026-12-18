"""Find sprite boxes on a Gemini sheet and draw a numbered preview.

usage: python3 -I analyze.py IN.png OUT_preview.png [gap_cells]
Prints one line per box: index x0 y0 x1 y1
"""
import sys
from collections import deque

import numpy as np
from PIL import Image, ImageDraw


def bg_mask(arr):
    r, g, b = arr[..., 0].astype(int), arr[..., 1].astype(int), arr[..., 2].astype(int)
    corner = arr[2, 2].astype(int)
    if corner[0] > 180 and corner[1] < 90 and corner[2] > 180:
        # magenta key, with a soft edge
        return (r > 150) & (b > 150) & (g < 120) & (np.abs(r - b) < 80)
    d = np.abs(r - corner[0]) + np.abs(g - corner[1]) + np.abs(b - corner[2])
    return d < 40


def boxes(arr, cell=4, gap=2):
    fg = ~bg_mask(arr)
    h, w = fg.shape
    gh, gw = h // cell, w // cell
    grid = fg[: gh * cell, : gw * cell].reshape(gh, cell, gw, cell).sum(axis=(1, 3)) > 2
    dil = grid.copy()
    for dy in range(-gap, gap + 1):
        for dx in range(-gap, gap + 1):
            dil |= np.roll(np.roll(grid, dy, 0), dx, 1)
    seen = np.zeros_like(dil)
    out = []
    for y in range(gh):
        for x in range(gw):
            if dil[y, x] and not seen[y, x]:
                q = deque([(y, x)])
                seen[y, x] = True
                ys, xs = [], []
                while q:
                    cy, cx = q.popleft()
                    if grid[cy, cx]:
                        ys.append(cy)
                        xs.append(cx)
                    for ny, nx in ((cy + 1, cx), (cy - 1, cx), (cy, cx + 1), (cy, cx - 1)):
                        if 0 <= ny < gh and 0 <= nx < gw and dil[ny, nx] and not seen[ny, nx]:
                            seen[ny, nx] = True
                            q.append((ny, nx))
                if len(ys) < 6:
                    continue
                out.append((min(xs) * cell, min(ys) * cell, (max(xs) + 1) * cell, (max(ys) + 1) * cell))
    out.sort(key=lambda b: (b[1] // 60, b[0]))
    return out


def main():
    src, dst = sys.argv[1], sys.argv[2]
    gap = int(sys.argv[3]) if len(sys.argv) > 3 else 2
    im = Image.open(src).convert("RGB")
    arr = np.array(im)
    bs = boxes(arr, gap=gap)
    prev = im.copy()
    dr = ImageDraw.Draw(prev)
    for i, b in enumerate(bs):
        print(i, *b)
        dr.rectangle(b, outline=(0, 255, 0), width=2)
        dr.text((b[0] + 3, b[1] + 3), str(i), fill=(0, 255, 0))
    prev.thumbnail((1000, 1000))
    prev.save(dst)


if __name__ == "__main__":
    main()
