"""인트로 프레임 153장(render_intro_frames.js가 뽑은 f000~f152.png)을 언어별 그림 한 장으로 묶어요(12/20).

웹 데모가 그림 300여 장을 따로 받으면 느려서, 13칸 x 12줄(320x180 한 칸) 한 장으로 합쳐요.
쓰는 법: python3 tool/art/pack_intro_atlas.py FRAMES_DIR assets/intro/intro_ko.png
"""
import os
import sys

from PIL import Image

COLS = 13
src, out = sys.argv[1], sys.argv[2]
fs = sorted(f for f in os.listdir(src) if f.endswith('.png'))
rows = (len(fs) + COLS - 1) // COLS
atlas = Image.new('RGBA', (320 * COLS, 180 * rows))
for i, f in enumerate(fs):
    atlas.paste(Image.open(os.path.join(src, f)).convert('RGBA'), ((i % COLS) * 320, (i // COLS) * 180))
atlas.save(out, optimize=True)
print(len(fs), atlas.size)
