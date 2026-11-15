"""Generate clearly-marked PLACEHOLDER pixel art for Echoes of Rain.

These images are programmer art produced by this script (own work, no third-party
sources). They exist only so gameplay systems can be built and tested before the
GPT-produced original art is delivered. They must NOT be presented as final art.

Usage:  python -I tools/gen_placeholders.py <output_dir>
"""
import random
import sys
from pathlib import Path

from PIL import Image, ImageDraw

OUT = Path(sys.argv[1]) if len(sys.argv) > 1 else Path("game/assets/placeholder")
OUT.mkdir(parents=True, exist_ok=True)
rng = random.Random(20261114)

# Palette: cold rain + warm lamps (Art_Production_Guide §1)
STONE_D = (38, 46, 58)
STONE_M = (58, 70, 86)
STONE_L = (84, 100, 118)
WET = (120, 150, 176)
WOOD_D = (66, 46, 34)
WOOD_M = (98, 70, 48)
WOOD_L = (130, 96, 64)
ROOF = (52, 42, 60)
LAMP = (232, 176, 90)
LAMP_GLOW = (255, 214, 140)
SILVER = (196, 202, 210)
SILVER_D = (150, 156, 168)
NAVY = (34, 48, 92)
NAVY_L = (52, 70, 124)
SKIN = (232, 200, 176)
EYE = (110, 132, 156)


def px(d, x, y, c):
    d.point((x, y), fill=c)


def tiles():
    """Atlas row of 32x32 tiles: 0 ground-top, 1 fill, 2 platform, 3 roof, 4 brick wall bg."""
    img = Image.new("RGBA", (32 * 5, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # 0 cobble top
    d.rectangle([0, 0, 31, 31], fill=STONE_M)
    for y in range(4, 32, 8):
        off = 0 if (y // 8) % 2 == 0 else 6
        for x in range(-6 + off, 32, 12):
            d.rectangle([max(x, 0), y, min(x + 10, 31), y + 6], fill=STONE_L if rng.random() < 0.5 else STONE_M, outline=STONE_D)
    d.rectangle([0, 0, 31, 3], fill=STONE_L)
    for x in range(0, 32, 3):
        if rng.random() < 0.5:
            px(d, x, 1, WET)
    # 1 fill
    d.rectangle([32, 0, 63, 31], fill=STONE_D)
    for _ in range(30):
        px(d, 32 + rng.randrange(32), rng.randrange(32), STONE_M)
    # 2 wooden plank platform (top 8px solid)
    d.rectangle([64, 0, 95, 7], fill=WOOD_M, outline=WOOD_D)
    d.line([64, 2, 95, 2], fill=WOOD_L)
    d.rectangle([66, 8, 68, 20], fill=WOOD_D)
    d.rectangle([91, 8, 93, 20], fill=WOOD_D)
    # 3 roof tile
    d.rectangle([96, 0, 127, 31], fill=ROOF)
    for y in range(0, 32, 6):
        d.line([96, y, 127, y], fill=(70, 58, 80))
    # 4 brick wall (background, no collision)
    d.rectangle([128, 0, 159, 31], fill=(48, 52, 64))
    for y in range(0, 32, 8):
        off = 0 if (y // 8) % 2 == 0 else 8
        for x in range(off, 32, 16):
            d.rectangle([128 + x, y, 128 + min(x + 15, 31), y + 7], outline=(36, 40, 50))
    img.save(OUT / "placeholder_tiles_town.png")


def lian():
    """Lian sheet: 48x64 frames. idle0 idle1 run0..3 jump fall dodge (9 frames)."""
    fw, fh = 48, 64
    img = Image.new("RGBA", (fw * 9, fh), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    def body(ox, bob=0, leg=0, lean=0, crouch=0):
        top = 10 + bob + crouch
        cx = ox + 24 + lean
        # long silver-gray hair behind (falls to mid back)
        d.rectangle([cx - 7, top, cx + 6, top + 26 - crouch], fill=SILVER_D)
        # cape (deep navy, short)
        d.polygon([(cx - 8, top + 14), (cx + 7, top + 14), (cx + 10 - lean, top + 32), (cx - 11 - lean, top + 32)], fill=NAVY)
        # torso / travel clothes
        d.rectangle([cx - 5, top + 14, cx + 4, top + 34], fill=(70, 78, 96))
        d.rectangle([cx - 5, top + 30, cx + 4, top + 33], fill=(52, 40, 34))  # belt
        # legs
        l1 = leg
        d.rectangle([cx - 4 + l1, top + 34, cx - 1 + l1, top + 50 - crouch], fill=(44, 48, 60))
        d.rectangle([cx + 1 - l1, top + 34, cx + 4 - l1, top + 50 - crouch], fill=(44, 48, 60))
        d.rectangle([cx - 5 + l1, top + 50 - crouch, cx - 1 + l1, top + 52 - crouch], fill=(30, 26, 26))
        d.rectangle([cx + 1 - l1, top + 50 - crouch, cx + 5 - l1, top + 52 - crouch], fill=(30, 26, 26))
        # head
        d.rectangle([cx - 5, top + 2, cx + 4, top + 12], fill=SKIN)
        # hair top + bangs
        d.rectangle([cx - 6, top, cx + 5, top + 3], fill=SILVER)
        d.rectangle([cx - 6, top + 3, cx - 4, top + 12], fill=SILVER)
        d.rectangle([cx + 2, top + 3, cx + 5, top + 6], fill=SILVER)
        # eye (gray-blue), facing right
        px(d, cx + 2, top + 7, EYE)
        px(d, cx + 3, top + 7, EYE)
        # old silver pendant
        d.rectangle([cx, top + 16, cx + 1, top + 17], fill=(220, 226, 236))

    body(0)
    body(fw, bob=1)
    for i, (leg, bob) in enumerate([(-3, 0), (0, 1), (3, 0), (0, 1)]):
        body(fw * (2 + i), bob=bob, leg=leg, lean=1)
    body(fw * 6, bob=-2, leg=2)
    body(fw * 7, bob=0, leg=-1)
    body(fw * 8, crouch=8, lean=4)
    img.save(OUT / "placeholder_lian.png")


def npc(name, coat, hair, accent, prop=None):
    fw, fh = 48, 64
    img = Image.new("RGBA", (fw * 2, fh), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    for f in range(2):
        ox = f * fw
        top = 10 + f
        cx = ox + 24
        d.rectangle([cx - 6, top + 14, cx + 5, top + 38], fill=coat)
        d.rectangle([cx - 6, top + 26, cx + 5, top + 27], fill=accent)
        d.rectangle([cx - 4, top + 38, cx - 1, top + 52], fill=(44, 44, 52))
        d.rectangle([cx + 1, top + 38, cx + 4, top + 52], fill=(44, 44, 52))
        d.rectangle([cx - 5, top + 2, cx + 4, top + 12], fill=SKIN)
        d.rectangle([cx - 6, top, cx + 5, top + 4], fill=hair)
        d.rectangle([cx - 6, top + 4, cx - 5, top + 10], fill=hair)
        px(d, cx - 2, top + 7, (40, 40, 48))
        if prop == "notebook":
            d.rectangle([cx + 4, top + 22, cx + 9, top + 28], fill=(220, 210, 180), outline=(120, 100, 80))
        if prop == "glasses":
            d.rectangle([cx - 4, top + 6, cx + 3, top + 7], outline=(30, 30, 30))
        if prop == "hammer":
            d.rectangle([cx + 6, top + 18, cx + 7, top + 34], fill=WOOD_M)
            d.rectangle([cx + 4, top + 16, cx + 10, top + 19], fill=(110, 110, 120))
    img.save(OUT / f"placeholder_npc_{name}.png")


def backgrounds():
    w, h = 960, 540
    # far: sky gradient + rain haze + distant bell tower silhouette
    far = Image.new("RGBA", (w, h))
    d = ImageDraw.Draw(far)
    for y in range(h):
        t = y / h
        c = (int(18 + 20 * t), int(26 + 26 * t), int(38 + 30 * t), 255)
        d.line([0, y, w, y], fill=c)
    tx = 640
    d.rectangle([tx, 120, tx + 60, 540], fill=(28, 34, 48))
    d.polygon([(tx - 10, 120), (tx + 30, 60), (tx + 70, 120)], fill=(28, 34, 48))
    d.ellipse([tx + 18, 150, tx + 42, 174], outline=(70, 90, 110))
    for x in range(0, w, 70):
        hh = rng.randrange(60, 140)
        d.rectangle([x, h - 140 - hh, x + 60, h], fill=(30, 36, 50))
    far.save(OUT / "placeholder_bg_far.png")
    # mid: houses with warm windows (tileable horizontally)
    mid = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(mid)
    x = 0
    while x < w:
        bw = rng.randrange(90, 150)
        bh = rng.randrange(150, 240)
        y0 = h - 60 - bh
        d.rectangle([x, y0, x + bw, h], fill=(40, 46, 60))
        d.polygon([(x - 6, y0), (x + bw // 2, y0 - 40), (x + bw + 6, y0)], fill=(46, 38, 54))
        for wx in range(x + 14, x + bw - 18, 30):
            for wy in range(y0 + 20, h - 90, 46):
                if rng.random() < 0.55:
                    d.rectangle([wx, wy, wx + 12, wy + 16], fill=LAMP)
                    d.rectangle([wx + 2, wy + 2, wx + 10, wy + 6], fill=LAMP_GLOW)
                else:
                    d.rectangle([wx, wy, wx + 12, wy + 16], fill=(24, 28, 36))
        x += bw + rng.randrange(10, 30)
    mid.save(OUT / "placeholder_bg_mid.png")


def props():
    # notice board 64x64
    img = Image.new("RGBA", (64, 80), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([6, 30, 9, 79], fill=WOOD_D)
    d.rectangle([54, 30, 57, 79], fill=WOOD_D)
    d.rectangle([2, 8, 61, 52], fill=WOOD_M, outline=WOOD_D)
    d.rectangle([10, 14, 30, 40], fill=(214, 206, 180))
    d.rectangle([34, 16, 54, 36], fill=(196, 188, 164))
    for y in range(18, 38, 4):
        d.line([13, y, 27, y], fill=(120, 110, 100))
    img.save(OUT / "placeholder_prop_notice_board.png")
    # stall 96x80
    img = Image.new("RGBA", (96, 80), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([4, 46, 91, 79], fill=WOOD_M, outline=WOOD_D)
    for x in range(0, 96, 16):
        d.rectangle([x, 8, x + 7, 22], fill=(150, 60, 50))
        d.rectangle([x + 8, 8, x + 15, 22], fill=(210, 200, 180))
    d.rectangle([6, 22, 8, 46], fill=WOOD_D)
    d.rectangle([87, 22, 89, 46], fill=WOOD_D)
    d.rectangle([30, 40, 50, 46], fill=(200, 160, 90))
    img.save(OUT / "placeholder_prop_stall.png")
    # building facade 192x224 (library) and smithy
    for name, sign in (("library", (90, 120, 160)), ("smithy", (170, 90, 50))):
        img = Image.new("RGBA", (192, 224), (0, 0, 0, 0))
        d = ImageDraw.Draw(img)
        d.rectangle([8, 48, 183, 223], fill=(56, 60, 74), outline=(34, 36, 46))
        d.polygon([(0, 52), (96, 0), (191, 52)], fill=ROOF)
        d.rectangle([76, 150, 116, 223], fill=WOOD_D)
        d.rectangle([80, 154, 112, 219], fill=WOOD_M)
        d.rectangle([84, 140, 108, 148], fill=sign)
        for wx in (28, 140):
            d.rectangle([wx, 90, wx + 24, 120], fill=LAMP)
            d.rectangle([wx + 3, 93, wx + 21, 100], fill=LAMP_GLOW)
        d.rectangle([70, 64, 122, 80], fill=sign)
        img.save(OUT / f"placeholder_building_{name}.png")
    # lamp post 16x96
    img = Image.new("RGBA", (24, 96), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([10, 16, 13, 95], fill=(40, 40, 46))
    d.rectangle([5, 4, 18, 18], fill=(40, 40, 46))
    d.rectangle([7, 6, 16, 16], fill=LAMP_GLOW)
    img.save(OUT / "placeholder_prop_lamp.png")
    # note paper 16x16
    img = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([2, 2, 13, 14], fill=(236, 228, 200), outline=(140, 120, 90))
    for y in (5, 8, 11):
        d.line([4, y, 11, y], fill=(120, 110, 100))
    img.save(OUT / "placeholder_prop_note.png")
    # supply crate 48x40
    img = Image.new("RGBA", (48, 40), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 4, 47, 39], fill=WOOD_M, outline=WOOD_D)
    d.line([0, 4, 47, 39], fill=WOOD_D)
    d.line([0, 39, 47, 4], fill=WOOD_D)
    d.rectangle([0, 0, 47, 6], fill=WOOD_L, outline=WOOD_D)
    d.rectangle([30, 10, 44, 18], fill=(214, 206, 180))
    img.save(OUT / "placeholder_prop_crate.png")


tiles()
lian()
npc("ling", (150, 84, 60), (60, 40, 34), (230, 190, 120), "notebook")
npc("qi", (48, 56, 70), (30, 30, 34), (180, 170, 140), "glasses")
npc("yan", (90, 66, 50), (40, 34, 30), (170, 120, 70), "hammer")
npc("townsfolk", (80, 92, 84), (70, 56, 44), (150, 140, 110))
backgrounds()
props()
(OUT / "PLACEHOLDER_README.txt").write_text(
    "All PNG files in this folder are TEMPORARY programmer art generated by tools/gen_placeholders.py.\n"
    "Own work of the project (no third-party sources). Not final art; replace with approved original assets.\n",
    encoding="utf-8",
)
print("generated", sorted(p.name for p in OUT.glob("*.png")))


# ---- Forest set (added for the F00-F04 slice) ----
MOSS = (56, 84, 62)
MOSS_L = (84, 118, 84)
BARK = (60, 46, 38)


def forest():
    img = Image.new("RGBA", (32 * 5, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, 31, 31], fill=(46, 40, 36))
    d.rectangle([0, 0, 31, 6], fill=MOSS)
    for x in range(0, 32, 4):
        d.rectangle([x, 4, x + 2, 8], fill=MOSS_L)
    d.rectangle([32, 0, 63, 31], fill=(38, 32, 30))
    for _ in range(30):
        px(d, 32 + rng.randrange(32), rng.randrange(32), (52, 44, 40))
    d.rectangle([64, 0, 95, 7], fill=WOOD_M, outline=WOOD_D)
    d.line([64, 3, 95, 3], fill=(80, 110, 76))
    img.save(OUT / "placeholder_tiles_forest.png")
    w, h = 960, 540
    far = Image.new("RGBA", (w, h))
    d = ImageDraw.Draw(far)
    for y in range(h):
        t = y / h
        d.line([0, y, w, y], fill=(int(16 + 14 * t), int(26 + 26 * t), int(28 + 22 * t), 255))
    for x in range(0, w, 46):
        hh = rng.randrange(200, 420)
        d.rectangle([x, h - hh, x + rng.randrange(14, 26), h], fill=(22, 34, 32))
    far.save(OUT / "placeholder_bg_forest_far.png")
    mid = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(mid)
    for x in range(0, w, 120):
        tw = rng.randrange(28, 44)
        d.rectangle([x, 80, x + tw, h], fill=(32, 44, 38))
        d.ellipse([x - 60, 20, x + tw + 60, 160], fill=(30, 52, 40))
    mid.save(OUT / "placeholder_bg_forest_mid.png")
    npc("li", (58, 86, 60), (36, 30, 26), (140, 160, 110))
    # sign 48x64
    img = Image.new("RGBA", (48, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([21, 20, 26, 63], fill=BARK)
    d.rectangle([2, 4, 45, 28], fill=WOOD_M, outline=WOOD_D)
    for y in (10, 16, 22):
        d.line([7, y, 40, y], fill=(200, 190, 160))
    img.save(OUT / "placeholder_prop_sign.png")
    # broken bridge stub 64x40
    img = Image.new("RGBA", (64, 40), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.polygon([(0, 30), (40, 26), (64, 34), (64, 40), (0, 40)], fill=WOOD_D)
    d.line([30, 0, 34, 30], fill=BARK, width=3)
    img.save(OUT / "placeholder_prop_bridge_broken.png")
    # collector 96x128
    img = Image.new("RGBA", (96, 128), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([30, 20, 66, 127], fill=(70, 78, 84), outline=(40, 44, 50))
    d.ellipse([22, 0, 74, 40], fill=(86, 96, 104), outline=(40, 44, 50))
    d.ellipse([38, 10, 58, 30], fill=(120, 200, 220))
    d.rectangle([40, 60, 56, 76], fill=(220, 210, 170))
    d.line([48, 68, 54, 62], fill=(180, 40, 40), width=2)
    for x in (10, 86):
        d.line([48, 100, x, 127], fill=(110, 90, 60), width=3)
    img.save(OUT / "placeholder_prop_collector.png")
    # vine node 32x40
    img = Image.new("RGBA", (32, 40), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    for i in range(5):
        d.line([6 + i * 5, 39, 10 + i * 4, 4 + i * 3], fill=MOSS_L, width=2)
    img.save(OUT / "placeholder_prop_vine.png")
    # chest 40x32
    img = Image.new("RGBA", (40, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 8, 39, 31], fill=WOOD_M, outline=WOOD_D)
    d.rectangle([0, 0, 39, 10], fill=WOOD_L, outline=WOOD_D)
    d.rectangle([17, 8, 22, 16], fill=LAMP)
    img.save(OUT / "placeholder_prop_chest.png")
    # library skill desk 48x40
    img = Image.new("RGBA", (48, 40), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 14, 47, 20], fill=WOOD_M, outline=WOOD_D)
    d.rectangle([4, 20, 8, 39], fill=WOOD_D)
    d.rectangle([40, 20, 44, 39], fill=WOOD_D)
    d.rectangle([10, 4, 30, 14], fill=(200, 190, 160), outline=(120, 100, 80))
    d.rectangle([34, 6, 40, 14], fill=LAMP_GLOW)
    img.save(OUT / "placeholder_prop_desk.png")
    # dropped coins 20x12
    img = Image.new("RGBA", (20, 12), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    for x in (2, 8, 13):
        d.ellipse([x, 4, x + 5, 9], fill=LAMP, outline=(150, 100, 40))
    img.save(OUT / "placeholder_prop_coins.png")


forest()
print("forest placeholders done")


# ---- Mine set (added for the M00-M04 slice) ----
COPPER = (150, 98, 60)
ROCK_D = (40, 34, 32)
ROCK_M = (64, 54, 48)
CRYSTAL = (110, 190, 220)


def mine():
    img = Image.new("RGBA", (32 * 5, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, 31, 31], fill=ROCK_M)
    d.rectangle([0, 0, 31, 4], fill=(96, 82, 70))
    for _ in range(12):
        px(d, rng.randrange(32), 5 + rng.randrange(26), ROCK_D)
    d.rectangle([32, 0, 63, 31], fill=ROCK_D)
    for _ in range(25):
        px(d, 32 + rng.randrange(32), rng.randrange(32), ROCK_M)
    d.rectangle([64, 0, 95, 7], fill=WOOD_M, outline=WOOD_D)
    d.rectangle([66, 2, 93, 3], fill=COPPER)
    img.save(OUT / "placeholder_tiles_mine.png")
    w, h = 960, 540
    far = Image.new("RGBA", (w, h))
    d = ImageDraw.Draw(far)
    for y in range(h):
        t = y / h
        d.line([0, y, w, y], fill=(int(20 + 10 * t), int(18 + 10 * t), int(22 + 16 * t), 255))
    for _ in range(40):
        x, y = rng.randrange(w), rng.randrange(h)
        d.polygon([(x, y), (x + 4, y - 10), (x + 8, y)], fill=(60, 110, 130))
    far.save(OUT / "placeholder_bg_mine_far.png")
    mid = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(mid)
    for x in range(0, w, 160):
        d.rectangle([x + 20, 0, x + 32, h], fill=(70, 52, 36))
        d.rectangle([x, 120, x + 150, 132], fill=(70, 52, 36))
    mid.save(OUT / "placeholder_bg_mine_mid.png")
    # tool cabinet 40x56
    img = Image.new("RGBA", (40, 56), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, 39, 55], fill=(70, 86, 74), outline=(36, 44, 38))
    d.line([20, 2, 20, 53], fill=(36, 44, 38))
    d.rectangle([6, 20, 14, 26], fill=LAMP)
    d.rectangle([24, 8, 34, 12], fill=(220, 220, 200))
    img.save(OUT / "placeholder_prop_cabinet.png")
    # machine 96x96
    img = Image.new("RGBA", (96, 96), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([10, 20, 86, 95], fill=(78, 70, 64), outline=(40, 34, 30))
    d.ellipse([28, 30, 68, 70], outline=COPPER, width=4)
    d.rectangle([40, 0, 56, 22], fill=(60, 54, 50))
    img.save(OUT / "placeholder_prop_machine.png")
    # prism 80x112
    img = Image.new("RGBA", (80, 112), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([10, 96, 70, 111], fill=(70, 60, 56))
    d.polygon([(40, 4), (68, 52), (40, 96), (12, 52)], fill=CRYSTAL, outline=(40, 80, 100))
    d.line([(30, 20), (44, 52), (36, 90)], fill=(240, 250, 255), width=2)
    img.save(OUT / "placeholder_prop_prism.png")
    # ore node 32x28
    img = Image.new("RGBA", (32, 28), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.polygon([(2, 27), (8, 8), (18, 2), (28, 10), (30, 27)], fill=ROCK_M, outline=ROCK_D)
    for p in [(10, 14), (18, 9), (22, 18)]:
        d.rectangle([p[0], p[1], p[0] + 3, p[1] + 3], fill=COPPER)
    img.save(OUT / "placeholder_prop_ore.png")
    # gear 24x24, fuse 20x14
    img = Image.new("RGBA", (24, 24), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.ellipse([2, 2, 21, 21], fill=(150, 150, 160), outline=(80, 80, 90))
    d.ellipse([8, 8, 15, 15], fill=(60, 60, 70))
    img.save(OUT / "placeholder_prop_gear.png")
    img = Image.new("RGBA", (20, 14), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 2, 19, 11], fill=(200, 180, 120), outline=(100, 80, 40))
    d.rectangle([7, 0, 12, 13], fill=(160, 60, 50))
    img.save(OUT / "placeholder_prop_fuse.png")
    # lift platform 96x16
    img = Image.new("RGBA", (96, 16), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, 95, 15], fill=(84, 80, 76), outline=(40, 36, 34))
    for x in range(4, 96, 12):
        d.rectangle([x, 4, x + 6, 10], fill=(110, 104, 98))
    img.save(OUT / "placeholder_prop_lift.png")


mine()
print("mine placeholders done")


def archive_tower_dream():
    """Archive (S00-S01), tower forecourt (C21) and dream (C00) props."""
    npc("gu", (72, 70, 66), (150, 150, 150), (120, 140, 160), "glasses")
    # bookshelf 64x96
    img = Image.new("RGBA", (64, 96), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, 63, 95], fill=WOOD_D, outline=(36, 24, 18))
    for y in range(6, 90, 22):
        d.rectangle([3, y + 16, 60, y + 18], fill=WOOD_L)
        x = 5
        while x < 56:
            w = rng.randint(3, 6)
            d.rectangle([x, y, x + w - 1, y + 15], fill=rng.choice([(120, 60, 50), (60, 80, 110), (90, 100, 70), (150, 130, 90)]))
            x += w + 1
    img.save(OUT / "placeholder_prop_shelf.png")
    # framed stone rubbing 48x64
    img = Image.new("RGBA", (48, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, 47, 63], fill=WOOD_M, outline=WOOD_D)
    d.rectangle([5, 5, 42, 58], fill=(40, 42, 48))
    for y in range(10, 54, 6):
        d.line([9, y, 38, y], fill=(200, 200, 196))
    img.save(OUT / "placeholder_prop_rubbing.png")
    # lectern with open log book 32x48
    img = Image.new("RGBA", (32, 48), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([13, 16, 18, 47], fill=WOOD_D)
    d.polygon([(2, 16), (30, 10), (30, 18), (2, 22)], fill=(226, 216, 190), outline=(120, 100, 80))
    d.line([16, 12, 16, 20], fill=(120, 100, 80))
    img.save(OUT / "placeholder_prop_logbook.png")
    # round instrument (dream) 96x96
    img = Image.new("RGBA", (96, 96), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([30, 70, 66, 95], fill=STONE_M, outline=STONE_D)
    d.ellipse([8, 4, 88, 84], outline=SILVER, width=4)
    d.ellipse([28, 24, 68, 64], outline=(140, 190, 230), width=3)
    d.line([48, 8, 48, 80], fill=SILVER_D)
    img.save(OUT / "placeholder_prop_instrument.png")
    # tower gate 96x128
    img = Image.new("RGBA", (96, 128), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 20, 95, 127], fill=STONE_M, outline=STONE_D)
    d.pieslice([12, 0, 84, 72], 180, 360, fill=STONE_D)
    d.rectangle([12, 36, 84, 127], fill=(34, 30, 34))
    d.rectangle([44, 36, 52, 127], fill=(70, 60, 50))
    d.rectangle([40, 80, 56, 88], fill=COPPER)
    img.save(OUT / "placeholder_prop_tower_gate.png")
    # fixed travel node pillar 32x64
    img = Image.new("RGBA", (32, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([8, 12, 23, 63], fill=STONE_L, outline=STONE_D)
    d.ellipse([6, 0, 25, 19], fill=(110, 170, 210), outline=(40, 80, 100))
    img.save(OUT / "placeholder_prop_anchor.png")


archive_tower_dream()
print("archive/tower/dream placeholders done")


def tower_interior():
    """Tower interior (C22-C24): A-Che, receiver, levers, breaker, safety door."""
    npc("che", (88, 92, 70), (60, 44, 34), (150, 98, 60), "notebook")
    # hand-cranked receiver with needle dial and indicator lamp 48x64
    img = Image.new("RGBA", (48, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([4, 16, 43, 63], fill=WOOD_D, outline=(36, 24, 18))
    d.ellipse([10, 22, 37, 49], fill=(220, 214, 196), outline=STONE_D)
    d.line([24, 36, 32, 26], fill=(150, 40, 40), width=2)
    d.rectangle([20, 52, 27, 58], fill=COPPER)
    d.line([43, 40, 47, 40], fill=SILVER_D, width=2)
    d.rectangle([45, 40, 47, 50], fill=SILVER_D)
    d.ellipse([18, 4, 29, 15], fill=(60, 50, 40), outline=(30, 26, 22))
    img.save(OUT / "placeholder_prop_receiver.png")
    # timing record clipboard 32x48
    img = Image.new("RGBA", (32, 48), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([13, 20, 18, 47], fill=STONE_D)
    d.rectangle([4, 2, 27, 24], fill=(226, 216, 190), outline=WOOD_D)
    for y in range(6, 22, 4):
        d.line([7, y, 24, y], fill=(90, 90, 100))
    img.save(OUT / "placeholder_prop_record.png")
    # wall lever 32x48
    img = Image.new("RGBA", (32, 48), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([6, 10, 25, 47], fill=STONE_M, outline=STONE_D)
    d.line([16, 30, 16, 4], fill=SILVER, width=3)
    d.ellipse([12, 0, 20, 8], fill=(160, 50, 40))
    img.save(OUT / "placeholder_prop_lever.png")
    # breaker panel with backflow meter 48x64
    img = Image.new("RGBA", (48, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([2, 4, 45, 63], fill=STONE_M, outline=STONE_D)
    d.pieslice([8, 10, 39, 41], 180, 360, fill=(220, 214, 196), outline=STONE_D)
    d.line([24, 26, 14, 16], fill=(150, 40, 40), width=2)
    d.rectangle([14, 42, 33, 56], fill=STONE_D)
    d.rectangle([21, 44, 26, 54], fill=COPPER)
    img.save(OUT / "placeholder_prop_breaker.png")
    # round safety door rim 64x96 (decor beside the door column)
    img = Image.new("RGBA", (64, 96), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, 63, 95], fill=STONE_D)
    d.ellipse([4, 14, 59, 69], fill=(48, 56, 66), outline=COPPER, width=3)
    d.line([31, 18, 31, 66], fill=COPPER, width=2)
    d.line([8, 42, 56, 42], fill=COPPER, width=2)
    img.save(OUT / "placeholder_prop_safety_door.png")


tower_interior()
print("tower interior placeholders done")
