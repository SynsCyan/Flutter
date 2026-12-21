"""잼민이 WICK 앱 아이콘(1024×1024)으로 안드로이드·iOS·웹·맥 아이콘을 만들어요(12/20).

usage: python3 -I tool/art/app_icon.py ICON_1024.png
- 안드로이드: 예전 방식 ic_launcher(정사각) + 8.0 이상용 적응형 아이콘(바탕색 + 가운데 그림)
- iOS: AppIcon 모든 크기(투명 없음) · 웹: favicon, Icon-192/512, maskable · 맥: app_icon_*
"""
import json
import os
import sys

from PIL import Image

src = Image.open(sys.argv[1]).convert("RGB")
BG = src.getpixel((8, 8))  # 아이콘 가장자리 밤색


def put(size, path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    src.resize((size, size), Image.Resampling.LANCZOS).save(path)


# 안드로이드
res = "android/app/src/main/res"
for d, px in {"mdpi": 48, "hdpi": 72, "xhdpi": 96, "xxhdpi": 144, "xxxhdpi": 192}.items():
    put(px, f"{res}/mipmap-{d}/ic_launcher.png")
    # 적응형 앞 그림: 108dp 칸의 가운데 72dp(안전 구역)에 아이콘을 둬요.
    full = round(px * 108 / 48)
    fg = Image.new("RGBA", (full, full), (0, 0, 0, 0))
    inner = round(full * 72 / 108)
    fg.paste(src.resize((inner, inner), Image.Resampling.LANCZOS), ((full - inner) // 2, (full - inner) // 2))
    fg.save(f"{res}/mipmap-{d}/ic_launcher_foreground.png")
os.makedirs(f"{res}/mipmap-anydpi-v26", exist_ok=True)
open(f"{res}/mipmap-anydpi-v26/ic_launcher.xml", "w").write(
    '<?xml version="1.0" encoding="utf-8"?>\n'
    '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
    '    <background android:drawable="@color/ic_launcher_background"/>\n'
    '    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>\n'
    '</adaptive-icon>\n')
os.makedirs(f"{res}/values", exist_ok=True)
open(f"{res}/values/ic_launcher_background.xml", "w").write(
    '<?xml version="1.0" encoding="utf-8"?>\n<resources>\n'
    f'    <color name="ic_launcher_background">#{BG[0]:02X}{BG[1]:02X}{BG[2]:02X}</color>\n</resources>\n')

# iOS
ios = "ios/Runner/Assets.xcassets/AppIcon.appiconset"
for im in json.load(open(f"{ios}/Contents.json"))["images"]:
    if "filename" not in im:
        continue
    pt = float(im["size"].split("x")[0])
    sc = int(im["scale"][0])
    put(round(pt * sc), f"{ios}/{im['filename']}")

# 웹
put(32, "web/favicon.png")
for n in (192, 512):
    put(n, f"web/icons/Icon-{n}.png")
    m = Image.new("RGB", (n, n), BG)
    inner = round(n * 0.8)  # maskable: 가운데 80%가 안전 구역
    m.paste(src.resize((inner, inner), Image.Resampling.LANCZOS), ((n - inner) // 2, (n - inner) // 2))
    m.save(f"web/icons/Icon-maskable-{n}.png")

# 맥
mac = "macos/Runner/Assets.xcassets/AppIcon.appiconset"
for n in (16, 32, 64, 128, 256, 512, 1024):
    put(n, f"{mac}/app_icon_{n}.png")
print("icons done", BG)
