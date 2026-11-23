"""R25: the quest-log button icon (ui/icons/hud/quests.png), drawn on the same
32x32 grid as the other HUD icons (2x2 pixels at 64x64), in their palette:
a sheet of paper with a binding strip and three rows: a gold diamond (the
tracked quest), a ticked box (a finished one) and an open box. Original grid
drawing, no reference image. Usage: python tools/art/draw_quest_icon.py [out]"""
import sys
from PIL import Image

OUT = sys.argv[1] if len(sys.argv) > 1 else "game/assets/art/ui/icons/hud/quests.png"
CLEAR = (0, 0, 0, 0)
LINE = (0x20, 0x24, 0x31, 255)
PAPER = (0xc0, 0xad, 0x88, 255)
SHADE = (0x92, 0x87, 0x75, 255)
LIGHT = (0xcf, 0xb6, 0x8a, 255)
INK = (0x65, 0x78, 0x77, 255)
RED = (0x96, 0x6c, 0x58, 255)
RED_LIGHT = (0xad, 0x78, 0x5c, 255)
GOLD = (0xe0, 0xb0, 0x5a, 255)

g = Image.new("RGBA", (32, 32), CLEAR)
px = g.load()


def rect(x0, y0, x1, y1, c):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            px[x, y] = c


# the sheet: outline, paper, a shaded right edge
rect(6, 5, 25, 29, LINE)
rect(7, 6, 24, 28, PAPER)
rect(23, 6, 24, 28, SHADE)
# folded lower-right corner (a 4-pixel triangle cut out, its flap shaded)
for i in range(5):
    for x in range(25 - i, 26):
        px[x, 29 - (4 - i)] = CLEAR if x > 25 - i else LINE
for i in range(4):
    for x in range(21 + i, 25):
        if x - 21 - i < 1:
            px[x, 25 + i] = LINE
rect(21, 25, 21, 28, LINE)
rect(21, 25, 24, 25, LINE)
rect(22, 26, 23, 27, SHADE)
px[22, 28] = SHADE
# binding strip across the top
rect(5, 3, 26, 7, LINE)
rect(6, 4, 25, 6, RED)
rect(6, 4, 25, 4, RED_LIGHT)
# row 1: the tracked quest, a gold diamond
for (x, y) in ((11, 9), (10, 10), (12, 10), (9, 11), (13, 11), (10, 12), (12, 12), (11, 13)):
    px[x, y] = LINE
for (x, y) in ((11, 10), (10, 11), (11, 11), (12, 11), (11, 12)):
    px[x, y] = GOLD
rect(15, 10, 21, 12, INK)
rect(15, 10, 21, 10, PAPER)
# row 2: a finished one, ticked
rect(9, 15, 13, 19, LINE)
rect(10, 16, 12, 18, PAPER)
for (x, y) in ((10, 16), (10, 17), (11, 17), (11, 18), (12, 17), (12, 16), (13, 15), (13, 16), (14, 14)):
    px[x, y] = RED
rect(15, 17, 21, 18, INK)
# row 3: still open
rect(9, 21, 13, 25, LINE)
rect(10, 22, 12, 24, PAPER)
rect(15, 23, 19, 24, INK)

g.resize((64, 64), Image.NEAREST).save(OUT)
print("wrote", OUT)
