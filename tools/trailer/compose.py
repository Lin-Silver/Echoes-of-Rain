"""Frame compositor for the 《雨界回声》 PV. Renders 1920x1080 @ 30 fps frame by
frame (numpy + PIL), pipes them to ffmpeg and muxes the score.
Usage: python -I tools/trailer/compose.py [--from SEC --to SEC] [--out PATH] [--stills t1,t2,...]
Shots are timed on the score's beat grid (tools/trailer/score.py: 100 BPM, bar 2.4 s)."""
import math, os, subprocess, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = "D:/Echoes of Rain"
RAW = ROOT + "/build/video/raw/"
ART = ROOT + "/game/assets/art/"
W, H, FPS = 1920, 1080, 30
BAR, BEAT = 2.4, 0.6
SERIF = "C:/Windows/Fonts/NotoSerifSC-VF.ttf"
PIXEL = ROOT + "/game/assets/fonts/fusion-pixel-12px-proportional-zh_hans.ttf"
LB = 138  # 2.39:1 letterbox bars
GOLD = (226, 190, 120)
INK = (243, 231, 201)


def T(bar, beat=0.0):
    return (bar - 1) * BAR + beat * BEAT


# --- easing -----------------------------------------------------------------------
def clamp(x, a=0.0, b=1.0):
    return max(a, min(b, x))


def ease_out(x):
    x = clamp(x)
    return 1 - (1 - x) ** 3


def ease_in_out(x):
    x = clamp(x)
    return x * x * (3 - 2 * x)


# --- fonts and text sprites -----------------------------------------------------------
_fonts = {}


def font(kind, size, weight="Bold"):
    k = (kind, size, weight)
    if k not in _fonts:
        if kind == "serif":
            f = ImageFont.truetype(SERIF, size)
            f.set_variation_by_name(weight.encode())
        else:
            f = ImageFont.truetype(PIXEL, size)
        _fonts[k] = f
    return _fonts[k]


_sprites = {}


def text_sprite(text, kind="serif", size=60, color=INK, weight="Bold", spacing=0, glow=0, outline=0, alpha=255):
    key = (text, kind, size, color, weight, spacing, glow, outline, alpha)
    if key in _sprites:
        return _sprites[key]
    f = font(kind, size, weight)
    chars = list(text)
    widths = [f.getbbox(c)[2] - f.getbbox(c)[0] if c.strip() else size // 3 for c in chars]
    asc, desc = f.getmetrics()
    w = sum(widths) + spacing * (len(chars) - 1) + 2 * (glow + outline) + 8
    h = asc + desc + 2 * (glow + outline) + 8
    img = Image.new("RGBA", (int(w), int(h)), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    x = glow + outline + 4
    for c, cw in zip(chars, widths):
        if c.strip():
            bx = f.getbbox(c)[0]
            if outline:
                d.text((x - bx, glow + outline + 4), c, font=f, fill=(0, 0, 0, 0), stroke_width=outline, stroke_fill=color + (alpha,))
            else:
                d.text((x - bx, glow + outline + 4), c, font=f, fill=color + (alpha,))
        x += cw + spacing
    if glow:
        g = img.filter(ImageFilter.GaussianBlur(glow))
        a = np.asarray(g).astype(np.float32)
        a[..., 3] *= 1.6
        g = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
        base = Image.new("RGBA", img.size, (0, 0, 0, 0))
        base = Image.alpha_composite(base, g)
        img = Image.alpha_composite(base, img)
    _sprites[key] = img
    return img


def shadow_sprite(text, kind, size, weight, spacing):
    key = ("shadow", text, kind, size, weight, spacing)
    if key not in _sprites:
        base = text_sprite(text, kind, size, (0, 0, 0), weight, spacing)
        pad = 14
        big = Image.new("RGBA", (base.size[0] + 2 * pad, base.size[1] + 2 * pad), (0, 0, 0, 0))
        big.paste(base, (pad, pad), base)
        g = big.filter(ImageFilter.GaussianBlur(9))
        a = np.asarray(g).astype(np.float32)
        a[..., 3] = np.clip(a[..., 3] * 2.6, 0, 255)
        _sprites[key] = Image.fromarray(a.astype(np.uint8))
    return _sprites[key]


# --- sources ----------------------------------------------------------------------
class VideoSrc:
    """Sequential reader of a source clip: frames from src_in at `speed`."""
    def __init__(self, name, src_in, speed=1.0):
        vf = f"setpts=PTS/{speed},fps={FPS},scale={W}:{H}:flags=bicubic"
        self.p = subprocess.Popen(["ffmpeg", "-v", "error", "-ss", str(src_in), "-i", RAW + name + ".avi", "-vf", vf,
                                   "-f", "rawvideo", "-pix_fmt", "rgb24", "-"], stdout=subprocess.PIPE)
        self.last = np.zeros((H, W, 3), np.uint8)

    def next(self):
        b = self.p.stdout.read(W * H * 3)
        if len(b) == W * H * 3:
            self.last = np.frombuffer(b, np.uint8).reshape(H, W, 3)
        return self.last

    def close(self):
        self.p.kill()


_images = {}


def image(path):
    if path not in _images:
        _images[path] = Image.open(path).convert("RGB")
    return _images[path]


def crop_zoom(img, scale, fx=0.5, fy=0.5, dx=0.0, dy=0.0):
    """img: PIL RGB (W x H). Zoom `scale` (>=1) around focus (fx, fy), shifted by (dx, dy) px."""
    iw, ih = img.size
    cw, ch = iw / scale, ih / scale
    x0 = clamp(fx * iw - cw / 2 + dx, 0, iw - cw)
    y0 = clamp(fy * ih - ch / 2 + dy, 0, ih - ch)
    return img.resize((W, H), Image.BICUBIC, box=(x0, y0, x0 + cw, y0 + ch))


# --- overlays -------------------------------------------------------------------------
def paste(frame, sprite, x, y, opacity=1.0):
    """frame: PIL RGB; sprite RGBA; alpha-blend at (x, y) (top-left)."""
    if opacity <= 0.001:
        return
    if opacity < 0.999:
        a = np.asarray(sprite).copy()
        a[..., 3] = (a[..., 3] * opacity).astype(np.uint8)
        sprite = Image.fromarray(a)
    frame.paste(sprite, (int(x), int(y)), sprite)


def center_x(sprite):
    return (W - sprite.size[0]) / 2


_grain = [((np.random.default_rng(i).standard_normal((H // 2, W // 2)) * 6)).astype(np.float32) for i in range(6)]
_yy, _xx = np.mgrid[0:H, 0:W]
_vig = np.clip(1.15 - 0.55 * (((_xx - W / 2) / (W / 2)) ** 2 + ((_yy - H / 2) / (H / 2)) ** 2), 0.55, 1.0).astype(np.float32)[..., None]


def finish(frame, i, flash=0.0, fade=0.0, letterbox=1.0):
    a = np.asarray(frame).astype(np.float32)
    a *= _vig
    g = _grain[i % 6]
    a += np.repeat(np.repeat(g, 2, 0), 2, 1)[..., None]
    if flash > 0:
        a = a + (255 - a) * flash
    if fade > 0:
        a *= (1 - fade)
    a = np.clip(a, 0, 255).astype(np.uint8)
    if letterbox > 0:
        lb = int(LB * letterbox)
        if lb:
            a[:lb] = 0
            a[H - lb:] = 0
    return a


# --- shot builders -------------------------------------------------------------------
class Shot:
    def __init__(self, t0, t1, render, flash_in=0.0, fade_in=0.0, fade_out=0.0, letterbox=1.0, shake=0.0):
        self.t0, self.t1, self.render = t0, t1, render
        self.flash_in, self.fade_in, self.fade_out, self.letterbox, self.shake = flash_in, fade_in, fade_out, letterbox, shake
        self.src = None


def vid(name, src_in, speed=1.0, zoom0=1.0, zoom1=1.0, fx=0.5, fy=0.5, texts=None):
    def r(shot, lt, dur):
        if shot.src is None:
            shot.src = VideoSrc(name, src_in, speed)
        fr = Image.fromarray(np.clip(shot.src.next().astype(np.float32) * 1.14 + 4, 0, 255).astype(np.uint8))
        z = zoom0 + (zoom1 - zoom0) * ease_in_out(lt / max(dur, 1e-6))
        sx = sy = 0.0
        if shot.shake and lt < 0.35:
            k = (0.35 - lt) / 0.35 * shot.shake
            sx, sy = math.sin(lt * 90) * k, math.cos(lt * 77) * k
        if z > 1.001 or sx or sy:
            fr = crop_zoom(fr, max(z, 1.0 + abs(sx) / W * 4 + 0.01), fx, fy, sx, sy)
        draw_texts(fr, texts, lt, dur)
        return fr
    return r


def img(path, zoom0=1.0, zoom1=1.08, fx=0.5, fy=0.5, pan=(0, 0), texts=None, dim=1.0):
    def r(shot, lt, dur):
        k = ease_in_out(lt / max(dur, 1e-6))
        fr = crop_zoom(image(path), zoom0 + (zoom1 - zoom0) * k, fx, fy, pan[0] * k, pan[1] * k)
        if dim < 1.0:
            fr = Image.fromarray((np.asarray(fr) * dim).astype(np.uint8))
        draw_texts(fr, texts, lt, dur)
        return fr
    return r


def solid(color=(0, 0, 0), texts=None):
    def r(shot, lt, dur):
        fr = Image.new("RGB", (W, H), color)
        draw_texts(fr, texts, lt, dur)
        return fr
    return r


def draw_texts(fr, texts, lt, dur):
    for t in texts or []:
        t(fr, lt, dur)


# text animations -------------------------------------------------------------------------
def line(text, y, start=0.3, end=None, size=58, kind="serif", color=INK, weight="Medium", spacing=6, rise=18, glow=0, x=None):
    """Fades and rises in at `start`, fades out before `end` (seconds into the shot)."""
    def d(fr, lt, dur):
        e = (dur - 0.35) if end is None else end
        a = ease_out((lt - start) / 0.6) * (1 - clamp((lt - e) / 0.35))
        if a <= 0:
            return
        sp = text_sprite(text, kind, size, color, weight, spacing, glow)
        sh = shadow_sprite(text, kind, size, weight, spacing)
        xx = center_x(sp) if x is None else x
        paste(fr, sh, xx - 14, y + rise * (1 - a) - 14, a * 0.85)
        paste(fr, sp, xx, y + rise * (1 - a), a)
    return d


def place_title(cn, en, start=0.15):
    """Location title: big serif name sliding from the left, gold rule, pixel subtitle."""
    def d(fr, lt, dur):
        a = ease_out((lt - start) / 0.5) * (1 - clamp((lt - dur + 0.3) / 0.3))
        if a <= 0:
            return
        big = text_sprite(cn, "serif", 104, INK, "Black", 14, glow=10)
        x = 150 - 80 * (1 - a)
        paste(fr, big, x, 650, a)
        dr = ImageDraw.Draw(fr)
        L = int(420 * ease_out((lt - start - 0.15) / 0.5))
        if L > 0:
            dr.rectangle([150, 800, 150 + L, 803], fill=GOLD)
        sub = text_sprite(en, "pixel", 30, GOLD, spacing=6)
        paste(fr, sub, 152, 818, a)
    return d


def tag(text, sub="", start=0.1, pos="tl"):
    """Small corner badge (combat labels, AI notes)."""
    def d(fr, lt, dur):
        a = ease_out((lt - start) / 0.35) * (1 - clamp((lt - dur + 0.25) / 0.25))
        if a <= 0:
            return
        sp = text_sprite(text, "serif", 44, INK, "Bold", 6, glow=6)
        x = 120 if pos in ("tl", "ai") else W - 120 - sp.size[0]
        y = 470 if pos == "ai" else 186
        dr = ImageDraw.Draw(fr)
        bx = x - 24 + (40 if pos == "tr" else -40) * (1 - a)
        dr.rectangle([bx, y + 4, bx + 8, y + 68], fill=GOLD)
        paste(fr, sp, x + (40 if pos == "tr" else -40) * (1 - a), y, a)
        if sub:
            s2 = text_sprite(sub, "pixel", 26, GOLD, spacing=3)
            paste(fr, s2, x + (40 if pos == "tr" else -40) * (1 - a), y + 66, a)
    return d


# --- character cards --------------------------------------------------------------------
CHARS = [
    ("lian/determined", "璃安", "旅人", "LIAN", "我不会把不知道的事情写成答案。", (74, 92, 150)),
    ("ling/worried", "铃", "钟塔见习值守", "LING", "我不想连寻找他的理由都弄丢。", (168, 92, 70)),
    ("qi/neutral", "祈", "档案馆管理员", "QI", "雨偷不走纸。", (96, 70, 104)),
    ("yan/neutral", "岩", "铁匠", "YAN", "别带着猜测回来。带数值，带零件。", (150, 104, 52)),
    ("li/guarded", "黎", "森林巡护人", "LI", "做得到再说。", (60, 110, 82)),
    ("gu/neutral", "顾", "退休钟匠", "GU", "钟？我早就不碰钟了。", (120, 112, 88)),
    ("ache/relieved", "阿澈", "修理师学徒", "A-CHE", "我该找人一起进来的。", (64, 104, 140)),
]
_bgs = {}


def card_bg(color, seed):
    k = (color, seed)
    if k not in _bgs:
        base = image(ROOT + "/art_source/promo/cover_16x9.png").filter(ImageFilter.GaussianBlur(26))
        a = np.asarray(base).astype(np.float32) * 0.32
        tint = np.array(color, np.float32)[None, None, :]
        a = a * 0.6 + tint * 0.35
        # diagonal energy stripes (thin, low contrast)
        stripes = ((_xx + _yy * 0.45 + seed * 40) % 90 < 3)[..., None] * 18
        _bgs[k] = Image.fromarray(np.clip(a + stripes, 0, 255).astype(np.uint8))
    return _bgs[k].copy()


def char_card(i):
    port, name, role, en, quote, color = CHARS[i]
    pimg = Image.open(ART + "portraits/" + port + ".png").convert("RGBA")
    pimg = pimg.resize((pimg.size[0] * 3, pimg.size[1] * 3), Image.NEAREST)  # pixel portrait, crisp

    def r(shot, lt, dur):
        fr = card_bg(color, i)
        dr = ImageDraw.Draw(fr, "RGBA")
        # big outline English name drifting behind
        ghost = text_sprite(en, "serif", 330, (255, 255, 255), "Black", 20, outline=2, alpha=60)
        paste(fr, ghost, 620 - lt * 40, 330, 1.0)
        # diagonal colour slash wiping in
        k = ease_out(lt / 0.28)
        x_end = -200 + 1500 * k
        pts = [(-200, 760), (x_end, 520), (x_end, 640), (-200, 880)]
        dr.polygon(pts, fill=color + (215,))
        dr.line([(-200, 900), (-200 + 1700 * k, 650)], fill=GOLD + (255,), width=4)
        # portrait sliding in from the right
        pk = ease_out((lt - 0.05) / 0.35)
        px = 1060 + 260 * (1 - pk) - lt * 14
        paste(fr, pimg, px, 1080 - LB - pimg.size[1] + 20, pk)
        # role, name, quote
        a1 = ease_out((lt - 0.12) / 0.3)
        paste(fr, text_sprite(role, "pixel", 36, GOLD, spacing=4), 170 - 30 * (1 - a1), 470, a1)
        nm = text_sprite(name, "serif", 168, INK, "Black", 16, glow=12)
        paste(fr, nm, 160 - 60 * (1 - a1), 510, a1)
        a2 = ease_out((lt - 0.55) / 0.45) * (1 - clamp((lt - dur + 0.2) / 0.2))
        qs = text_sprite("「" + quote + "」", "serif", 44, INK, "Medium", 2)
        paste(fr, qs, 170, 770, a2)
        return fr
    return r


# --- AI panel: the real game screen inside a frame -----------------------------------------
def ai_panel(src_in, speed, notes):
    inner = vid("ai", src_in, speed)
    bg = image(ROOT + "/art_source/promo/cover_16x9.png").filter(ImageFilter.GaussianBlur(30))
    bg = Image.fromarray((np.asarray(bg) * 0.28).astype(np.uint8))

    def r(shot, lt, dur):
        fr = bg.copy()
        g = inner(shot, lt, dur)
        s = 0.62
        sw, sh = int(W * s), int(H * s)
        gx, gy = W - sw - 110, 150 + (H - 2 * 150 - sh) // 2 + 20
        dr = ImageDraw.Draw(fr)
        dr.rectangle([gx - 6, gy - 6, gx + sw + 6, gy + sh + 6], outline=GOLD, width=3)
        fr.paste(g.resize((sw, sh), Image.BICUBIC), (gx, gy))
        badge = text_sprite("实机录制 · 真实模型 SenseNova 6.8-flash", "pixel", 28, GOLD, spacing=2)
        paste(fr, badge, gx, gy - 46, 1.0)
        draw_texts(fr, notes, lt, dur)
        return fr
    return r


# --- the timeline -------------------------------------------------------------------------
def build():
    S = []
    add = lambda *a, **k: S.append(Shot(*a, **k))
    # INTRO 1-6
    add(0.0, T(1, 1), solid())
    add(T(1, 1), T(3), img(ART + "cutscenes/C00.png", 1.02, 1.12, 0.52, 0.42,
        texts=[line("钟声响起的时候，", 860, 0.6, None, 56)]), flash_in=0.35)
    add(T(3), T(5), vid("t_town", 1.0, 1.0, 1.0, 1.06, 0.5, 0.55, texts=[line("有人会忘记昨天。", 860, 0.5, None, 56)]), flash_in=0.25)
    add(T(5), T(6, 3), img(ART + "cutscenes/C00_pendant.png", 1.05, 1.2, 0.42, 0.6,
        texts=[line("她在追寻那一声钟响", 860, 0.5, None, 50)]), flash_in=0.2, fade_out=0.6)
    add(T(6, 3), T(7), solid())
    # WORLD 7-14
    add(T(7), T(9), vid("t_town_close", 0.8, 1.0, 1.0, 1.05, texts=[place_title("雨眠镇", "RAINSLEEP · 终年落雨的小镇")]), flash_in=0.5)
    add(T(9), T(10), vid("t_forest", 0.6, 1.0, 1.0, 1.06, texts=[place_title("沉没森林", "SUNKEN FOREST")]), flash_in=0.25)
    add(T(10), T(11), vid("t_mine", 1.2, 1.0, 1.0, 1.05, texts=[place_title("旧矿坑", "OLD MINE")]), flash_in=0.25)
    add(T(11), T(12), img(ART + "cutscenes/C32.png", 1.04, 1.12, 0.5, 0.5, texts=[place_title("档案馆", "ARCHIVE")]), flash_in=0.25)
    add(T(12), T(13), vid("t_tower", 1.0, 1.0, 1.0, 1.06, texts=[place_title("钟塔", "BELL TOWER")]), flash_in=0.25)
    add(T(13), T(15), img(ART + "cutscenes/C26.png", 1.0, 1.14, 0.5, 0.45,
        texts=[line("三条调查线，任选两类物证", 840, 0.3, 2.3, 52), line("解开封塔令", 840, 2.6, None, 60, weight="Bold")]), flash_in=0.4)
    # CHARACTERS 15-22
    for i in range(7):
        add(T(15 + i), T(16 + i), char_card(i), flash_in=0.45 if i == 0 else 0.3)
    add(T(22), T(23), img(ROOT + "/art_source/promo/cover_16x9.png", 1.04, 1.12, 0.5, 0.45,
        texts=[line("每一位镇民，都有自己的主意", 860, 0.3, None, 52)]), flash_in=0.3)
    # AI 23-28
    add(T(23), T(24), solid((6, 8, 12), texts=[line("他们会记住你说过的话", 500, 0.2, None, 76, weight="Bold", glow=10)]))
    add(T(24), T(26), ai_panel(0.8, 7.9 / 4.8, [tag("你可以自由输入", "FREE INPUT", 0.2, "ai")]), fade_in=0.2)
    add(T(26), T(27), ai_panel(21.0, 1.0, [tag("AI 自己拿主意", "DECISION", 0.1, "ai")]))
    add(T(27), T(28), ai_panel(28.5, 2.0, [tag("校验后，真的去做", "VALIDATED ACTION", 0.1, "ai")]))
    add(T(28), T(28, 3.35), ai_panel(38.4, 1.0, [tag("还留下了纸条", "WORLD STATE", 0.1, "ai")]))
    add(T(28, 3.35), T(29), solid())
    # DROP 29-36 (filled from cut lists)
    for (t0, t1, name, sin, z0, z1, label) in DROP:
        texts = [tag(*label)] if label else None
        add(t0, t1, vid(name, sin, 1.0, z0, z1, 0.5, 0.55, texts=texts), flash_in=0.35, shake=10.0)
    # BREATH 37-40
    add(T(37), T(37, 1.5), solid(), flash_in=1.0)
    add(T(37, 1.5), T(39), img(ART + "cutscenes/E03.png", 1.03, 1.12, 0.5, 0.45,
        texts=[line("璃安……别再回来……", 830, 1.0, None, 62, color=(214, 226, 248), weight="Regular", spacing=14, glow=6)]),
        fade_in=0.8)
    add(T(39), T(41), img(ART + "cutscenes/E01.png", 1.02, 1.1, 0.5, 0.5,
        texts=[line("三种结局，都有代价", 840, 0.4, None, 54)]), fade_out=0.4)
    # LOGO 41-44 + tail
    def logo(shot, lt, dur):
        fr = img(ROOT + "/art_source/promo/cover_16x9.png", 1.0, 1.07, 0.5, 0.42)(shot, lt, dur)
        grad = np.clip((_yy - 380) / 420.0, 0, 1).astype(np.float32)[..., None]
        k = ease_out((lt - 0.3) / 1.0)
        fr = Image.fromarray((np.asarray(fr) * (1 - 0.18 * k - 0.55 * k * grad)).astype(np.uint8))
        a = ease_out((lt - 0.6) / 1.2)
        title = text_sprite("雨界回声", "serif", 190, INK, "Black", 30, glow=18)
        sc = 1.06 - 0.06 * a
        t2 = title.resize((int(title.size[0] * sc), int(title.size[1] * sc)), Image.LANCZOS)
        paste(fr, t2, center_x(t2), 455 - (t2.size[1] - title.size[1]) / 2, a)
        b = ease_out((lt - 1.6) / 0.8)
        paste(fr, text_sprite("ECHOES  OF  RAIN", "pixel", 40, GOLD, spacing=10), center_x(text_sprite("ECHOES  OF  RAIN", "pixel", 40, GOLD, spacing=10)), 712, b)
        c = ease_out((lt - 2.6) / 0.8)
        s3 = text_sprite("第一章 · 钟声与失踪者", "serif", 50, INK, "Medium", 10)
        paste(fr, s3, center_x(s3), 762, c)
        d = ease_out((lt - 5.0) / 0.8)
        s4 = text_sprite("魔搭创空间 · 现已可玩", "serif", 46, GOLD, "Bold", 8, glow=6)
        paste(fr, s4, center_x(s4), 832, d)
        s5 = text_sprite("modelscope.cn/studios/RaidenSilver/echoes-of-rain", "pixel", 30, INK, spacing=1)
        paste(fr, s5, center_x(s5), 893, d)
        return fr
    add(T(41), T(44) + 5.0, logo, flash_in=0.6, fade_out=1.4)
    return S


DROP = []  # filled in by main from the cut list


def render(shots, t_from, t_to, out_path, stills=None):
    n0, n1 = int(round(t_from * FPS)), int(round(t_to * FPS))
    enc = None
    if not stills:
        enc = subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-",
                                "-ss", f"{t_from:.3f}", "-to", f"{t_to:.3f}", "-i", ROOT + "/build/trailer/score.wav",
                                "-map", "0:v", "-map", "1:a", "-c:v", "libx264", "-preset", "slow", "-crf", "16", "-pix_fmt", "yuv420p",
                                "-c:a", "aac", "-b:a", "320k", "-ar", "48000", "-movflags", "+faststart", "-shortest", out_path],
                               stdin=subprocess.PIPE)
    want = {int(round(s * FPS)) for s in stills or []}
    cur = None
    for i in range(n0, n1):
        t = i / FPS
        shot = next((s for s in shots if s.t0 <= t < s.t1), None)
        if shot is not cur and cur is not None and cur.src:
            cur.src.close()
            cur.src = None
        cur = shot
        if shot is None:
            fr = Image.new("RGB", (W, H))
            flash = fade = 0.0
            lbx = 1.0
        else:
            lt, dur = t - shot.t0, shot.t1 - shot.t0
            fr = shot.render(shot, lt, dur)
            flash = shot.flash_in * clamp(1 - lt / 0.18) if shot.flash_in else 0.0
            fade = 0.0
            if shot.fade_in:
                fade = max(fade, 1 - clamp(lt / shot.fade_in))
            if shot.fade_out:
                fade = max(fade, clamp((lt - (dur - shot.fade_out)) / shot.fade_out))
            lbx = shot.letterbox
        a = finish(fr, i, flash, fade, lbx)
        if stills:
            if i in want:
                Image.fromarray(a).save(f"{ROOT}/build/trailer/check/still_{t:07.2f}.png")
        else:
            enc.stdin.write(a.tobytes())
        if i % 150 == 0:
            print(f"  t={t:6.1f}s", flush=True)
    if enc:
        enc.stdin.close()
        enc.wait()


if __name__ == "__main__":
    import json
    args = sys.argv[1:]
    t_from = float(args[args.index("--from") + 1]) if "--from" in args else 0.0
    t_to = float(args[args.index("--to") + 1]) if "--to" in args else T(44) + 5.0
    out = args[args.index("--out") + 1] if "--out" in args else ROOT + "/build/trailer/Echoes_of_Rain_PV.mp4"
    stills = [float(x) for x in args[args.index("--stills") + 1].split(",")] if "--stills" in args else None
    cuts = json.load(open(ROOT + "/build/trailer/drop_cuts.json", encoding="utf-8"))
    for c in cuts:
        DROP.append((T(c["bar"], c["beat"]), T(c["bar"], c["beat"]) + c["beats"] * BEAT, c["src"], c["in"], c.get("z0", 1.0), c.get("z1", 1.08),
                     tuple(c["label"]) if c.get("label") else None))
    render(build(), t_from, t_to, out, stills)
    print("done", out)
