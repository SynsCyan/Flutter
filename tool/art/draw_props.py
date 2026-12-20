"""묘비 3종과 내려가는 계단을 방 테두리(09 목업)와 같은 색으로 다시 그려요(12/20, 다섯째 테스트 후기).

후기: "지하 내려가는 계단이나 묘비 같은 오브젝트들은 따로 노는 것 같네"
→ 테두리 돌벽과 같은 남보라 돌색, 진한 외곽선, 바닥 그림자를 넣어요.
쓰는 법: python3 tool/art/draw_props.py  (assets/sprites/ 에 덮어써요)
"""
from PIL import Image

OUT = 'assets/sprites/'
INK = (13, 15, 29, 255)       # 외곽선(테두리 틈 색)
DARK = (37, 40, 72, 255)      # 그늘
MID = (72, 76, 114, 255)      # 돌
LIGHT = (98, 104, 142, 255)   # 빛 받는 면
SHINE = (128, 134, 168, 255)  # 모서리 하이라이트
CRACK = (28, 30, 54, 255)
MOSS = (63, 92, 70, 255)
MOSS2 = (88, 122, 84, 255)
SHADOW = (14, 13, 26, 150)
CLEAR = (0, 0, 0, 0)


def grid(rows, pal):
    h, w = len(rows), len(rows[0])
    im = Image.new('RGBA', (w, h), CLEAR)
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch in pal:
                im.putpixel((x, y), pal[ch])
    return im


PAL = {'#': INK, 'd': DARK, 'm': MID, 'l': LIGHT, 's': SHINE, 'c': CRACK, 'g': MOSS, 'G': MOSS2, '_': SHADOW}

# 16x18, 바닥(아래 2줄)은 그림자예요.
GRAVE_ROUND = [
    "................",
    ".....######.....",
    "....#ssllmm#....",
    "...#sllllmmd#...",
    "...#slmmmmmd#...",
    "...#lmcccmmd#...",
    "...#lmmcmmmd#...",
    "...#lmmcmmmd#...",
    "...#lmmmmmmd#...",
    "...#lmccccmd#...",
    "...#lmmmmmmd#...",
    "...#lmmmmmdd#...",
    "...#lmmmmmdd#...",
    "..##gmmmmmddG#..",
    "..#GGgmmmddgG#..",
    "..############..",
    "..____________..",
    "...__________...",
]
GRAVE_CROSS = [
    "......####......",
    "......#sl#......",
    "......#lm#......",
    "...####lm####...",
    "...#ssllmmmdd#..",
    "...#lmmmmmmdd#..",
    "...####lm####...",
    "......#lm#......",
    "......#lm#......",
    "......#lmd#.....",
    "......#lmd#.....",
    ".....##lmd##....",
    "....#slmmmdd#...",
    "....#lmmmmdd#...",
    "...#GgmmmmddG#..",
    "...###########..",
    "...___________..",
    "....________....",
]
GRAVE_BROKEN = [
    "................",
    "................",
    "................",
    "........###.....",
    ".....####ld#....",
    "....#sllmmd#....",
    "...#sllmmmmd#...",
    "...#lmcmmmmd#...",
    "...#lmmcmmmd#...",
    "...#lmmmcmmd#...",
    "...#lmmmmmmd#...",
    "...#lmmcccmd#...",
    "...#lmmmmmdd#.#.",
    "..##gmmmmmddG#s#",
    "..#GGgmmmddgG#d#",
    "..##############",
    "..______________",
    "...___________..",
]

# 계단: 바닥에 난 네모난 구멍, 돌 테두리 안으로 계단이 어둠 속으로 내려가요. 16x16
STAIRS = [
    "################",
    "#ssllllllllllmd#",
    "#l#############d",
    "#l#dSSSSSSSSd#dd",
    "#l#dLLLLLLLLd#dd",
    "#l#cccccccccc#dd",
    "#l#dMMMMMMMMd#dd",
    "#l#dMMMMMMMMd#dd",
    "#l#cccccccccc#dd",
    "#l#dNNNNNNNNd#dd",
    "#l#dNNNNNNNNd#dd",
    "#l#c########c#dd",
    "#l#c########c#dd",
    "#ldddddddddddddd",
    "################",
    "________________",
]

if __name__ == '__main__':
    for name, rows in [('grave_0', GRAVE_ROUND), ('grave_1', GRAVE_CROSS), ('grave_2', GRAVE_BROKEN)]:
        grid(rows, PAL).save(OUT + name + '.png')
    # 계단 디딤판: 아래(깊은 곳)로 갈수록 어두워요.
    st = dict(PAL, S=SHINE, L=LIGHT, M=(62, 66, 100, 255), N=(44, 47, 78, 255))
    grid(STAIRS, st).save(OUT + 'stairs.png')
    print('ok')
