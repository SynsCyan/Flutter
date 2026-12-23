"""잼민이 최종 인트로(wick_intro_최종_사운드포함.html, 12/20 밤)에서 그림·글자 모양을 꺼내요.

usage: node tool/art/intro_data.js INTRO_HTML data.json && python3 -I tool/art/intro_final.py INTRO_HTML data.json
- 골든 리트리버 배경(글자 지운 원본 1280x720) → assets/ui/intro/retriever.webp (나머지 3장은 HTML에만 있어요)
- 제목(WICK·심지) 글자 모양, 작은 글꼴, 색 → lib/presentation/intro/intro_glyphs.dart
"""
import base64
import io
import json
import os
import re
import sys

import cv2
import numpy as np
from PIL import Image

html, data = sys.argv[1], json.load(open(sys.argv[2]))
s = open(html, encoding="utf-8").read()
os.makedirs("assets/ui/intro", exist_ok=True)
heroes = json.loads(re.search(r"const HERO_IMAGES = (\{.*?\});", s).group(1))
for hid, uri in heroes.items():
    if hid != "retriever":
        continue  # 데모 인트로는 골든 리트리버(루멘)만 써요(12/20 시안님 결정)
    im = Image.open(io.BytesIO(base64.b64decode(uri.split(",", 1)[1]))).convert("RGB")
    # 오른쪽 아래 잼민이 별 표시를 주변 색으로 메워요(예전 lobby_layers.py와 같은 방법).
    a = np.array(im)
    x0, y0, x1, y1 = 1138, 578, 1192, 632
    c = a[y0:y1, x0:x1].astype(int)
    m = ((c.mean(axis=2) > 95) & (c[..., 1] >= c[..., 0] - 3) & (np.abs(c[..., 1] - c[..., 2]) < 30)).astype(np.uint8)
    mask = np.zeros(a.shape[:2], np.uint8)
    mask[y0:y1, x0:x1] = m
    keep = mask[y0:592, 1155:1176].copy()  # 별 윗꼭지만 남기고
    mask[y0:592, :] = 0  # 위쪽 묘비 받침은 그대로
    mask[y0:592, 1155:1176] = keep
    mask = cv2.dilate(mask, np.ones((5, 5), np.uint8))
    a = cv2.inpaint(cv2.cvtColor(a, cv2.COLOR_RGB2BGR), mask * 255, 5, cv2.INPAINT_TELEA)
    im = Image.fromarray(cv2.cvtColor(a, cv2.COLOR_BGR2RGB))
    im.save(f"assets/ui/intro/{hid}.webp", quality=92)
    print(hid, im.size)


def lst(rows):
    return "[" + ", ".join("'" + r + "'" for r in rows) + "]"


def font(d):
    return "{\n" + "".join(f"  '{k}': {lst(v)},\n" for k, v in sorted(d.items())) + "}"


pal = data["PAL"]
out = ["// presentation 계층: 인트로 제목 글자 모양(잼민이 최종 인트로 HTML에서 그대로 꺼냈어요)",
       "//", "// tool/art/intro_final.py가 만들어요. 손으로 고치지 말고 스크립트를 다시 돌려요.",
       "// ignore_for_file: constant_identifier_names", ""]
out.append("const Map<String, int> introPal = {")
for k, v in pal.items():
    out.append(f"  '{k}': 0xFF{v[1:].upper()},")
out.append("};\n")
out.append("const List<List<int>> introBayer = [" + ", ".join("[" + ", ".join(map(str, r)) + "]" for r in data["BAYER4"]) + "];\n")
for k in ["W", "I", "C", "K"]:
    out.append(f"const List<String> serifWick{k} = {lst(data['SERIF_WICK'][k])};")
out.append(f"const List<String> serifShim = {lst(data['SERIF_SHIM'])};")
out.append(f"const List<String> serifJi = {lst(data['SERIF_JI'])};\n")
out.append("const Map<String, List<String>> font5 = " + font(data["FONT5"]) + ";\n")
out.append("const Map<String, List<String>> koSmall = " + font(data["KO_SMALL"]) + ";\n")
out.append("const Map<String, List<String>> font4 = " + font(data["FONT4"]) + ";\n")
lc = data["LIGHT_COORDS"]
out.append("/// 캐릭터별 손에 든 등불 자리(1280x720)")
out.append("const Map<String, (double, double)> introLantern = {")
for k, v in lc.items():
    out.append(f"  '{k}': ({v['lantern'][0]}, {v['lantern'][1]}),")
out.append("};")
open("lib/presentation/intro/intro_glyphs.dart", "w").write("\n".join(out) + "\n")
print("glyphs done")
