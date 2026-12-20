"""로비에서 고른 캐릭터 둘레선을 캐릭터 모양대로 따요(12/20, 시안님 요청).

"선택했을 때 외형선을 캐릭터 외형선보다 살짝 크게 따서 표시해줘"
→ 로비 그림(assets/ui/lobby_bg.webp)에서 누를 곳 다각형(lobby_hotspots.dart의 poly) 안의 캐릭터를
   GrabCut으로 떼어 내고, 4픽셀 넓혀 윤곽을 따서 outline 목록으로 lobby_hotspots.dart에 써 넣어요.
   철문(gate)은 원래 다각형을 그대로 써요.
쓰는 법: python3 -m pip install opencv-python-headless && python3 tool/art/lobby_outlines.py
"""
import re

import cv2
import numpy as np

DART = 'lib/presentation/main/lobby_hotspots.dart'
W, H = 1280, 720
GROW = 4  # 캐릭터보다 이만큼(그림 픽셀) 크게


def silhouette(img, pts):
    mask = np.full(img.shape[:2], cv2.GC_BGD, np.uint8)
    inner = np.zeros(img.shape[:2], np.uint8)
    cv2.fillPoly(inner, [pts], 1)
    mask[cv2.dilate(inner, np.ones((25, 25), np.uint8)) == 1] = cv2.GC_PR_BGD
    mask[inner == 1] = cv2.GC_PR_FGD
    mask[cv2.erode(inner, np.ones((31, 31), np.uint8)) == 1] = cv2.GC_FGD
    bgd, fgd = np.zeros((1, 65)), np.zeros((1, 65))
    cv2.setRNGSeed(7)
    cv2.grabCut(img, mask, None, bgd, fgd, 6, cv2.GC_INIT_WITH_MASK)
    fg = np.isin(mask, (cv2.GC_FGD, cv2.GC_PR_FGD)).astype(np.uint8)
    fg = cv2.morphologyEx(fg, cv2.MORPH_CLOSE, np.ones((9, 9), np.uint8))
    fg = cv2.morphologyEx(fg, cv2.MORPH_OPEN, np.ones((5, 5), np.uint8))
    n, lab, st, _ = cv2.connectedComponentsWithStats(fg)
    if n > 1:
        fg = (lab == 1 + np.argmax(st[1:, cv2.CC_STAT_AREA])).astype(np.uint8)
    return fg


def outline(fg):
    k = 2 * GROW + 1
    grown = cv2.dilate(fg, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (k, k)))
    cs, _ = cv2.findContours(grown, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
    c = max(cs, key=cv2.contourArea)
    return cv2.approxPolyDP(c, 1.5, True)[:, 0, :]


def main():
    src = open(DART, encoding='utf-8').read()
    img = cv2.imread('assets/ui/lobby_bg.webp')
    src = re.sub(r"\n    outline: \[.*?\],", "", src, flags=re.S)  # 다시 돌릴 때 옛 값 지우기

    def fill(m):
        hid, body = m.group(1), m.group(0)
        pb = re.search(r"poly: \[(.*?)\]", body, re.S).group(1)
        pts = np.array([[float(a) * W, float(b) * H] for a, b in re.findall(r"Offset\(([\d.]+), ([\d.]+)\)", pb)],
                       np.int32)
        if hid == 'gate':
            return body
        ol = outline(silhouette(img, pts))
        items = ', '.join(f'Offset({x / W:.4f}, {y / H:.4f})' for x, y in ol)
        print(hid, len(ol))
        return body.replace("    scaleTarget:", f"    outline: [{items}],\n    scaleTarget:", 1)

    src = re.sub(r"LobbyHotspot\(\n    id: '(\w+)'.*?scaleTarget:", fill, src, flags=re.S)
    open(DART, 'w', encoding='utf-8').write(src)


main()
