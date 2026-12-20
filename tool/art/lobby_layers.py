"""잼민이 새 로비(wick_lobby_원본그래픽_레이어.html)와 새 인트로(wick_intro_원본기반.html)에서 그림을 꺼내요(12/20).

- 로비 배경 1장(오른쪽 아래 별 표시는 옆 수풀로 덮어요) → assets/ui/lobby_bg.webp
- 떼어 낸 그림 6장(여우·리트리버·고양이·곰·까마귀·철문) → assets/ui/lobby_layer_<id>.png
- 고른 곳 둘레 빛: 그림 모양을 그대로 넓힌 테두리(HTML과 같게 바깥 5픽셀 + 안쪽 2픽셀, 빛 번짐 10픽셀)
  → assets/ui/lobby_rim_<id>.png, lobby_glow_<id>.png (그림보다 사방 PAD픽셀 크게)
- 인트로 리트리버 타이틀 1장(별 표시를 주변 색으로 메워요) → assets/ui/intro_title.webp
쓰는 법: python3 tool/art/lobby_layers.py LOBBY_HTML INTRO_HTML
"""
import base64
import io
import json
import re
import sys

import cv2
import numpy as np
from PIL import Image

PAD = 12
GOLD = ((255, 199, 90), (255, 246, 210), (255, 199, 90, 82))
CYAN = ((92, 225, 230), (226, 254, 255), (92, 225, 230, 90))


def data_image(uri):
    return Image.open(io.BytesIO(base64.b64decode(uri.split(',', 1)[1]))).convert('RGBA')


def grow(mask, r):
    """HTML처럼 8방향으로 1..r픽셀씩 밀어 겹쳐요."""
    out = mask.copy()
    h, w = mask.shape
    for k in range(1, r + 1):
        for dx, dy in ((-k, 0), (k, 0), (0, -k), (0, k), (-k, -k), (k, -k), (-k, k), (k, k)):
            sh = np.zeros_like(mask)
            sh[max(0, dy):h + min(0, dy), max(0, dx):w + min(0, dx)] = mask[max(0, -dy):h - max(0, dy), max(0, -dx):w - max(0, dx)]
            out |= sh
    return out


def rim_images(sprite, colors):
    a = np.array(sprite)[:, :, 3] > 128
    m = np.zeros((a.shape[0] + 2 * PAD, a.shape[1] + 2 * PAD), bool)
    m[PAD:-PAD, PAD:-PAD] = a
    outer, inner, glow = grow(m, 5), grow(m, 2), grow(m, 10)
    rim = np.zeros(m.shape + (4,), np.uint8)
    rim[outer] = colors[0] + (255,)
    rim[inner] = colors[1] + (255,)
    gl = np.zeros(m.shape + (4,), np.uint8)
    gl[glow] = colors[2]
    return Image.fromarray(rim), Image.fromarray(gl)


def lobby(path):
    s = open(path, encoding='utf-8').read()
    bg = data_image(re.search(r"LOBBY_IMAGE_SRC = '([^']+)'", s).group(1)).convert('RGB')
    bg.paste(bg.crop((1208, 684, 1240, 714)), (1208, 648))  # 잼민이 별 표시 덮기
    bg.save('assets/ui/lobby_bg.webp', quality=92)
    data = json.loads(re.search(r"const SPRITE_DATA = (\{.*?\});", s).group(1))
    for hid, d in data.items():
        sp = data_image(d['uri'])
        sp.save(f'assets/ui/lobby_layer_{hid}.png', optimize=True)
        rim, glow = rim_images(sp, CYAN if hid == 'raven' else GOLD)
        rim.save(f'assets/ui/lobby_rim_{hid}.png', optimize=True)
        glow.save(f'assets/ui/lobby_glow_{hid}.png', optimize=True)
        print(hid, d['x'], d['y'], sp.size)


def intro(path):
    s = open(path, encoding='utf-8').read()
    im = np.array(data_image(json.loads(re.search(r"const HERO_IMAGES = (\{.*?\});", s).group(1))['retriever'])
                  .convert('RGB'))
    x0, y0, x1, y1 = 1138, 578, 1192, 632  # 잼민이 별 표시 자리
    c = im[y0:y1, x0:x1].astype(int)
    m = ((c.mean(axis=2) > 95) & (c[..., 1] >= c[..., 0] - 3) & (np.abs(c[..., 1] - c[..., 2]) < 30)).astype(np.uint8)
    mask = np.zeros(im.shape[:2], np.uint8)
    mask[y0:y1, x0:x1] = m
    mask[y0:592, :] = 0  # 위쪽 묘비 받침은 그대로
    mask = cv2.dilate(mask, np.ones((5, 5), np.uint8))
    out = cv2.inpaint(cv2.cvtColor(im, cv2.COLOR_RGB2BGR), mask * 255, 5, cv2.INPAINT_TELEA)
    Image.fromarray(cv2.cvtColor(out, cv2.COLOR_BGR2RGB)).save('assets/ui/intro_title.webp', quality=92)


lobby(sys.argv[1])
intro(sys.argv[2])
