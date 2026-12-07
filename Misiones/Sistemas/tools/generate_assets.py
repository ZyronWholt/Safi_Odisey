#!/usr/bin/env python3
"""
Genera TODOS los gráficos 2D (pixel art, vista cenital) de Mecatrónica Quest.
Uso:  python3 tools/generate_assets.py
Salida: assets/sprites/*.png  (los PNG ya vienen incluidos en el proyecto)
"""
import math
import os
import random

from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "assets", "sprites")
os.makedirs(OUT, exist_ok=True)

OL = "#14141e"  # color de contorno


# ----------------------------------------------------------------- utilidades
def rgb(c):
    if isinstance(c, tuple):
        return c[:3]
    c = c.lstrip("#")
    return tuple(int(c[i:i + 2], 16) for i in (0, 2, 4))


def tint(c, f):
    """f>0 aclara, f<0 oscurece."""
    r, g, b = rgb(c)
    if f >= 0:
        return (int(r + (255 - r) * f), int(g + (255 - g) * f), int(b + (255 - b) * f))
    return (int(r * (1 + f)), int(g * (1 + f)), int(b * (1 + f)))


def canvas(w=32, h=32):
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)


def box(d, x0, y0, x1, y1, fill, outline=OL):
    d.rectangle([x0, y0, x1, y1], fill=fill, outline=outline)


def save(im, name):
    im.save(os.path.join(OUT, name + ".png"))


def font(size):
    try:
        return ImageFont.load_default(size=size)
    except TypeError:
        return ImageFont.load_default()


def shadow(d, x0=7, y0=25, x1=24, y1=31):
    d.ellipse([x0, y0, x1, y1], fill=(0, 0, 0, 70))


# ------------------------------------------------------------------- temas
THEMES = {
    "lab": dict(f1="#e9eff3", f2="#dde6ec", line="#c2cfd8", w1="#2f7384", w2="#44a0b4", w3="#1c4752"),
    "server": dict(f1="#1e2a46", f2="#233255", line="#34457a", w1="#101830", w2="#1d2a4c", w3="#08101f"),
    "taller": dict(f1="#908e86", f2="#88867e", line="#6d6b64", w1="#74503d", w2="#946a52", w3="#4a3226"),
    "circuit": dict(f1="#0f3d2a", f2="#12482f", line="#0a2c1e", w1="#0b2a1e", w2="#145238", w3="#06170f"),
    "gear": dict(f1="#7c8794", f2="#738090", line="#5a6672", w1="#4d5865", w2="#6c7a8a", w3="#2d343d"),
}


def make_floor(theme, variant):
    p = THEMES[theme]
    im, d = canvas()
    rnd = random.Random(f"{theme}{variant}")
    d.rectangle([0, 0, 31, 31], fill=p["f1"] if variant == 0 else p["f2"])
    d.line([(31, 0), (31, 31)], fill=p["line"])
    d.line([(0, 31), (31, 31)], fill=p["line"])
    if theme == "lab":
        for _ in range(5):
            x, y = rnd.randint(2, 28), rnd.randint(2, 28)
            d.point((x, y), fill=tint(p["line"], 0.1))
        d.line([(0, 0), (31, 0)], fill=tint(p["f1"], 0.5))
    elif theme == "server":
        d.rectangle([2, 2, 29, 29], outline=p["line"])
        for (x, y) in ((4, 4), (27, 4), (4, 27), (27, 27)):
            d.point((x, y), fill="#5a6fa8")
    elif theme == "taller":
        for _ in range(14):
            x, y = rnd.randint(1, 30), rnd.randint(1, 30)
            d.point((x, y), fill=tint(p["f1"], -0.18))
        if variant == 1:
            d.line([(6, 20), (14, 24), (20, 23)], fill=tint(p["f1"], -0.25))
    elif theme == "circuit":
        col = "#c9a227" if variant == 0 else "#a88a1c"
        if variant == 0:
            d.line([(0, 10), (12, 10), (16, 14), (31, 14)], fill=col, width=1)
            d.ellipse([22, 20, 26, 24], outline=col)
        else:
            d.line([(8, 0), (8, 18), (14, 24), (14, 31)], fill=col, width=1)
            d.rectangle([20, 6, 24, 10], outline=col)
    elif theme == "gear":
        for yy in range(2, 32, 8):
            for xx in range(2, 32, 8):
                off = 4 if (yy // 8) % 2 else 0
                x = (xx + off) % 32
                d.line([(x, yy), (x + 3, yy + 3)], fill=tint(p["f1"], 0.25))
                d.line([(x + 1, yy), (x + 4, yy + 3)], fill=tint(p["f1"], -0.25))
    return im


def make_wall(theme):
    p = THEMES[theme]
    im, d = canvas()
    d.rectangle([0, 0, 31, 31], fill=p["w1"])
    d.rectangle([0, 0, 31, 7], fill=p["w2"])
    d.rectangle([0, 28, 31, 31], fill=p["w3"])
    d.line([(0, 8), (31, 8)], fill=p["w3"])
    if theme == "lab":
        for x in range(0, 32, 8):
            d.line([(x, 9), (x, 27)], fill=p["w3"])
        for y in (16, 22):
            d.line([(0, y), (31, y)], fill=tint(p["w1"], -0.2))
    elif theme == "server":
        for i, y in enumerate(range(11, 27, 5)):
            d.rectangle([3, y, 28, y + 3], fill="#0a1224", outline="#2a3b6b")
            d.rectangle([5, y + 1, 6, y + 2], fill="#3be37a" if i % 2 == 0 else "#3bd0ff")
            d.rectangle([9, y + 1, 10, y + 2], fill="#ffb13b" if i == 1 else "#3be37a")
    elif theme == "taller":
        for y, off in ((9, 0), (15, 8), (21, 0)):
            for x in range(-8 + off, 32, 16):
                d.rectangle([x, y, x + 14, y + 4], outline=p["w3"])
    elif theme == "circuit":
        d.line([(2, 14), (14, 14), (18, 20), (30, 20)], fill="#c9a227")
        d.ellipse([4, 22, 8, 26], outline="#c9a227")
        d.rectangle([22, 11, 26, 15], outline="#c9a227")
    elif theme == "gear":
        for (x, y) in ((3, 12), (28, 12), (3, 25), (28, 25)):
            d.ellipse([x - 2, y - 2, x + 2, y + 2], fill="#9aa6b4", outline=p["w3"])
        d.line([(0, 18), (31, 18)], fill=p["w3"])
    return im


def make_stripe():
    im, d = canvas()
    d.rectangle([0, 0, 31, 31], fill="#2a2a2e")
    for k in range(-32, 40, 16):
        d.polygon([(k, 31), (k + 8, 31), (k + 40, -1), (k + 32, -1)], fill="#f2c200")
    d.rectangle([0, 0, 31, 31], outline="#3a3a40")
    return im


# ----------------------------------------------------------------- personas
def person(direction, frame, shirt="#2f6fbd", pants="#2a2f4a", skin="#f0c49c", hair="#3a2a20",
           hat="#f5c518", hat_on=True, glasses=False, coat=False):
    im, d = canvas()
    shadow(d, 8, 26, 23, 31)
    s1 = 1 if frame == 1 else 0
    s2 = 1 if frame == 2 else 0
    if direction in ("down", "up"):
        d.rectangle([11, 22, 14, 26 + s1 - s2], fill=pants, outline=OL)
        d.rectangle([17, 22, 20, 26 + s2 - s1], fill=pants, outline=OL)
        d.rectangle([11, 26 + s1 - s2, 14, 27 + s1 - s2], fill="#1b1b24")
        d.rectangle([17, 26 + s2 - s1, 20, 27 + s2 - s1], fill="#1b1b24")
        box(d, 10, 13, 21, 22, shirt)
        if coat:
            d.line([(15, 14), (15, 21)], fill="#c9ccd4")
            d.line([(16, 14), (16, 21)], fill="#c9ccd4")
        a1 = 14 + (1 if frame == 1 else (-1 if frame == 2 else 0))
        a2 = 14 + (1 if frame == 2 else (-1 if frame == 1 else 0))
        box(d, 7, a1, 9, a1 + 7, shirt)
        box(d, 22, a2, 24, a2 + 7, shirt)
        d.rectangle([7, a1 + 6, 9, a1 + 8], fill=skin)
        d.rectangle([22, a2 + 6, 24, a2 + 8], fill=skin)
        if direction == "down":
            box(d, 11, 4, 20, 13, skin)
            d.rectangle([13, 8, 14, 9], fill=OL)
            d.rectangle([17, 8, 18, 9], fill=OL)
            if glasses:
                d.rectangle([12, 7, 15, 10], outline="#222233")
                d.rectangle([16, 7, 19, 10], outline="#222233")
            d.line([(14, 12), (17, 12)], fill=tint(skin, -0.3))
        else:
            box(d, 11, 4, 20, 13, hair)
    else:
        sgn = -1 if direction == "left" else 1
        la = {0: 0, 1: -2, 2: 2}[frame]
        lb = -la
        d.rectangle([14 + la, 22, 17 + la, 27], fill=pants, outline=OL)
        d.rectangle([14 + lb, 22, 17 + lb, 27], fill=tint(pants, -0.15), outline=OL)
        d.rectangle([14 + la, 26, 17 + la, 27], fill="#1b1b24")
        d.rectangle([14 + lb, 26, 17 + lb, 27], fill="#1b1b24")
        box(d, 12, 13, 19, 22, shirt)
        if coat:
            d.line([(15, 14), (15, 21)], fill="#c9ccd4")
        ax = 14 + (2 if frame == 1 else (-2 if frame == 2 else 0))
        box(d, ax, 14, ax + 3, 21, tint(shirt, 0.1))
        d.rectangle([ax, 20, ax + 3, 22], fill=skin)
        box(d, 11, 4, 20, 13, skin)
        if direction == "left":
            d.rectangle([16, 5, 20, 13], fill=hair, outline=OL)
            d.rectangle([12, 8, 13, 9], fill=OL)
            if glasses:
                d.rectangle([11, 7, 14, 10], outline="#222233")
        else:
            d.rectangle([11, 5, 15, 13], fill=hair, outline=OL)
            d.rectangle([18, 8, 19, 9], fill=OL)
            if glasses:
                d.rectangle([17, 7, 20, 10], outline="#222233")
    # casco / pelo superior
    if hat_on:
        dark = tint(hat, -0.25)
        if direction == "down":
            box(d, 10, 2, 21, 6, hat)
            d.rectangle([9, 6, 22, 7], fill=dark, outline=OL)
        elif direction == "up":
            box(d, 10, 2, 21, 7, hat)
            d.line([(16, 3), (16, 6)], fill=dark)
        elif direction == "left":
            box(d, 10, 2, 20, 6, hat)
            d.rectangle([7, 6, 19, 7], fill=dark, outline=OL)
        else:
            box(d, 11, 2, 21, 6, hat)
            d.rectangle([12, 6, 24, 7], fill=dark, outline=OL)
    else:
        if direction in ("down", "left", "right"):
            d.rectangle([11, 3, 20, 6], fill=hair, outline=OL)
    return im


# --------------------------------------------------------------- laboratorio
def locker():
    im, d = canvas()
    box(d, 5, 2, 26, 30, "#3f74b5")
    box(d, 5, 2, 26, 8, "#5b93d6")
    d.line([(16, 9), (16, 29)], fill=OL)
    for y in (12, 15, 18):
        d.line([(8, y), (13, y)], fill="#1d3b63")
        d.line([(19, y), (24, y)], fill="#1d3b63")
    d.rectangle([14, 22, 15, 25], fill="#e8e8ee")
    d.rectangle([17, 22, 18, 25], fill="#e8e8ee")
    return im


def bottle(col):
    im, d = canvas()
    shadow(d, 8, 26, 24, 31)
    box(d, 10, 13, 21, 27, col)
    d.rectangle([11, 14, 12, 26], fill=tint(col, 0.55))
    box(d, 13, 7, 18, 13, tint(col, 0.25))
    box(d, 12, 4, 19, 7, "#5b3b24")
    d.rectangle([12, 18, 19, 23], fill="#f6f6f6")
    d.line([(13, 20), (18, 20)], fill="#888")
    return im


def bench(top, front, w=64):
    im, d = canvas(w, 32)
    box(d, 1, 4, w - 2, 19, top)
    d.line([(2, 5), (w - 3, 5)], fill=tint(top, 0.5))
    box(d, 1, 19, w - 2, 30, front)
    for x in range(4, w - 4, 20):
        d.rectangle([x, 22, x + 14, 27], outline=tint(front, -0.35))
        d.rectangle([x + 6, 24, x + 8, 25], fill="#e8e8ee")
    return im


def scale_lab():
    im, d = canvas()
    shadow(d)
    box(d, 5, 17, 26, 28, "#b9c3cc")
    box(d, 8, 20, 17, 25, "#10281a")
    d.rectangle([10, 22, 15, 23], fill="#46ff8a")
    d.ellipse([20, 21, 24, 25], fill="#d04a3a", outline=OL)
    box(d, 8, 9, 23, 15, "#e6ebf0")
    d.ellipse([9, 6, 22, 12], fill="#f4f6f8", outline=OL)
    return im


def mixer():
    im, d = canvas()
    shadow(d)
    box(d, 5, 20, 26, 29, "#3b4350")
    d.ellipse([20, 22, 24, 26], fill="#f2c200", outline=OL)
    d.rectangle([8, 23, 15, 25], fill="#101820")
    box(d, 9, 6, 22, 20, "#bfe6f5")
    d.rectangle([10, 12, 21, 19], fill="#5bb8e8")
    d.line([(10, 12), (21, 12)], fill="#a7e0ff")
    d.rectangle([13, 17, 18, 18], fill="#fff")
    return im


def flask(liquid="#6fd0ff"):
    im, d = canvas()
    shadow(d)
    d.polygon([(13, 5), (19, 5), (19, 13), (27, 27), (5, 27), (13, 13)], fill="#d6eef8", outline=OL)
    d.polygon([(11, 17), (21, 17), (27, 27), (5, 27)], fill=liquid)
    d.rectangle([13, 3, 19, 5], fill="#5b3b24", outline=OL)
    d.line([(14, 8), (14, 12)], fill="#fff")
    d.rectangle([12, 21, 19, 25], fill="#fff")
    return im


def gas():
    im, d = canvas()
    for (cx, cy, r, a) in [(16, 17, 10, 160), (9, 14, 7, 140), (23, 14, 7, 140), (13, 22, 7, 130), (22, 22, 6, 130)]:
        d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=(110, 230, 90, a))
    d.rectangle([11, 13, 14, 18], fill=(25, 70, 25, 255))
    d.rectangle([18, 13, 21, 18], fill=(25, 70, 25, 255))
    d.rectangle([13, 21, 19, 23], fill=(25, 70, 25, 255))
    return im


def spill():
    im, d = canvas()
    d.ellipse([3, 11, 29, 27], fill=(90, 200, 70, 215), outline=(30, 110, 30, 255))
    d.ellipse([8, 14, 16, 18], fill=(170, 255, 140, 230))
    d.ellipse([20, 20, 25, 23], fill=(50, 140, 40, 230))
    return im


def plant():
    im, d = canvas()
    shadow(d)
    box(d, 10, 20, 21, 29, "#b5653a")
    d.rectangle([10, 20, 21, 22], fill="#d0804e")
    for (x0, y0, x1, y1) in [(8, 8, 15, 19), (16, 6, 24, 18), (12, 3, 19, 14)]:
        d.ellipse([x0, y0, x1, y1], fill="#3fa14f", outline="#1c5a2a")
    return im


# -------------------------------------------------------------- sala servidores
def terminal():
    im, d = canvas()
    shadow(d)
    box(d, 3, 4, 28, 22, "#2b303b")
    box(d, 5, 6, 26, 19, "#0b1a2e")
    for i, y in enumerate((8, 11, 14, 17)):
        d.line([(7, y), (7 + 6 + (i * 5) % 11, y)], fill="#46ff8a")
    box(d, 12, 22, 19, 25, "#3a404c")
    box(d, 7, 25, 24, 29, "#4a5160")
    return im


def code_block():
    im, d = canvas()
    shadow(d)
    box(d, 3, 5, 28, 27, "#6a4bd1")
    d.rectangle([4, 6, 27, 9], fill="#8a6bf0")
    for k in range(3):
        d.ellipse([6 + k * 4, 7, 8 + k * 4, 8], fill="#ffffff")
    f = font(11)
    d.text((7, 12), "</>", fill="#ffffff", font=f)
    d.line([(7, 24), (24, 24)], fill="#b9a5ff")
    return im


def manual():
    im, d = canvas()
    shadow(d)
    box(d, 5, 6, 27, 27, "#b3342e")
    d.rectangle([7, 8, 25, 25], outline="#e6c25a")
    d.rectangle([11, 12, 21, 17], fill="#f3e3b0")
    d.line([(11, 21), (21, 21)], fill="#f3e3b0")
    f = font(9)
    d.text((12, 11), "C", fill="#b3342e", font=f)
    return im


def bug():
    im, d = canvas()
    shadow(d, 6, 24, 25, 31)
    for k in (-1, 0, 1):
        d.line([(10, 17 + k * 5), (4, 14 + k * 7)], fill="#222", width=1)
        d.line([(22, 17 + k * 5), (28, 14 + k * 7)], fill="#222", width=1)
    d.ellipse([9, 10, 23, 27], fill="#d6382c", outline=OL)
    d.line([(16, 11), (16, 26)], fill=OL)
    for (x, y) in ((12, 15), (19, 15), (12, 21), (19, 21)):
        d.ellipse([x - 1, y - 1, x + 1, y + 1], fill=OL)
    d.ellipse([11, 5, 21, 12], fill="#2d2d3a", outline=OL)
    d.rectangle([13, 7, 14, 8], fill="#ffec6a")
    d.rectangle([18, 7, 19, 8], fill="#ffec6a")
    d.line([(13, 5), (10, 1)], fill="#222")
    d.line([(19, 5), (22, 1)], fill="#222")
    return im


def coffee():
    im, d = canvas()
    shadow(d)
    box(d, 9, 13, 21, 26, "#f2f2f2")
    d.rectangle([10, 14, 20, 17], fill="#7b4a2a")
    d.arc([19, 15, 27, 23], 270, 90, fill=OL, width=2)
    d.rectangle([8, 26, 22, 27], fill="#cfcfcf", outline=OL)
    for x in (12, 16, 19):
        d.line([(x, 4), (x + 2, 8), (x, 11)], fill=(255, 255, 255, 200))
    return im


def monitor_big():
    im, d = canvas(192, 80)
    box(d, 1, 1, 190, 78, "#232a38")
    box(d, 5, 5, 186, 72, "#07121f", outline="#46647a")
    for y in range(8, 70, 4):
        d.line([(7, y), (184, y)], fill=(255, 255, 255, 10))
    box(d, 80, 72, 111, 78, "#3a4254")
    d.rectangle([160, 74, 164, 76], fill="#46ff8a")
    return im


def server_rack():
    im, d = canvas()
    box(d, 4, 2, 27, 30, "#2b3550")
    for i, y in enumerate(range(5, 28, 5)):
        d.rectangle([6, y, 25, y + 3], fill="#0a1224", outline="#3c4c7d")
        d.rectangle([8, y + 1, 9, y + 2], fill="#3be37a" if i % 2 == 0 else "#3bd0ff")
    return im


# --------------------------------------------------------------- manufactura
def bar(base, hl, wood=False):
    im, d = canvas()
    shadow(d, 3, 22, 29, 30)
    box(d, 3, 11, 28, 21, base)
    d.line([(4, 13), (27, 13)], fill=hl)
    d.line([(4, 19), (27, 19)], fill=tint(base, -0.3))
    d.ellipse([1, 10, 6, 22], fill=tint(base, 0.15), outline=OL)
    if wood:
        for x in (9, 15, 21):
            d.line([(x, 12), (x + 3, 20)], fill=tint(base, -0.3))
    return im


def lathe():
    im, d = canvas(64, 32)
    box(d, 2, 16, 61, 29, "#5a6575")
    d.rectangle([3, 17, 60, 19], fill="#8591a2")
    box(d, 3, 6, 20, 26, "#e07b22")
    d.ellipse([7, 9, 17, 19], fill="#2a2f38", outline=OL)
    d.ellipse([10, 12, 14, 16], fill="#9aa5b4")
    box(d, 24, 12, 38, 21, "#3b4350")
    d.rectangle([25, 13, 37, 15], fill="#6a7587")
    box(d, 47, 10, 59, 22, "#e07b22")
    d.rectangle([40, 15, 47, 17], fill="#aab4c2")
    d.rectangle([20, 14, 30, 16], fill="#cfd6df", outline=OL)
    return im


def drill():
    im, d = canvas()
    shadow(d)
    box(d, 5, 24, 26, 29, "#4a5362")
    box(d, 13, 4, 18, 25, "#8c97a6")
    box(d, 7, 4, 24, 12, "#e07b22")
    d.rectangle([14, 12, 17, 20], fill="#c9d1db", outline=OL)
    d.rectangle([15, 20, 16, 24], fill="#55606f")
    d.ellipse([22, 6, 27, 11], fill="#c33", outline=OL)
    return im


def inspect_bench():
    im = bench("#b9c3cf", "#4f5a69")
    d = ImageDraw.Draw(im)
    box(d, 14, 6, 49, 11, "#d9dee6")
    for x in range(16, 48, 3):
        d.line([(x, 7), (x, 9 if x % 6 else 10)], fill=OL)
    box(d, 20, 11, 24, 17, "#aab4c2")
    box(d, 36, 11, 40, 15, "#aab4c2")
    return im


def qc_table():
    im = bench("#8fd19e", "#2f7a46")
    d = ImageDraw.Draw(im)
    box(d, 26, 6, 38, 17, "#ffffff")
    d.line([(29, 12), (32, 15), (36, 8)], fill="#1fa24a", width=2)
    return im


def forklift():
    im, d = canvas(64, 32)
    d.ellipse([6, 26, 56, 31], fill=(0, 0, 0, 60))
    box(d, 8, 12, 38, 25, "#f2b705")
    box(d, 12, 6, 28, 14, "#f6c935")
    d.rectangle([14, 8, 26, 12], fill="#7fc4e8")
    box(d, 38, 4, 42, 26, "#3a3a44")
    d.rectangle([43, 20, 62, 23], fill="#8a8f99", outline=OL)
    d.rectangle([43, 11, 62, 14], fill="#8a8f99", outline=OL)
    for x in (12, 32):
        d.ellipse([x, 21, x + 9, 30], fill="#222", outline=OL)
        d.ellipse([x + 3, 24, x + 6, 27], fill="#888")
    d.rectangle([9, 14, 12, 18], fill="#ff3b30")
    return im


def shaft():
    im, d = canvas()
    shadow(d, 3, 22, 29, 30)
    box(d, 2, 13, 9, 20, "#a9b3bf")
    box(d, 9, 11, 22, 22, "#c3ccd6")
    box(d, 22, 14, 29, 19, "#a9b3bf")
    d.line([(10, 13), (21, 13)], fill="#ffffff")
    d.rectangle([12, 15, 19, 17], fill="#6c7683")
    return im


def crate():
    im, d = canvas()
    shadow(d, 3, 25, 29, 31)
    box(d, 3, 4, 28, 28, "#a8743c")
    d.rectangle([5, 6, 26, 26], outline="#7a5129")
    d.line([(5, 6), (26, 26)], fill="#7a5129")
    d.line([(26, 6), (5, 26)], fill="#7a5129")
    return im


def barrel():
    im, d = canvas()
    shadow(d, 5, 25, 27, 31)
    d.ellipse([6, 4, 25, 27], fill="#c0392b", outline=OL)
    d.ellipse([9, 7, 22, 14], fill="#e55b4b")
    d.arc([6, 10, 25, 22], 0, 180, fill=OL, width=1)
    return im


def spark():
    im, d = canvas()
    d.ellipse([4, 4, 27, 27], fill=(255, 240, 120, 70))
    d.polygon([(18, 2), (8, 17), (15, 17), (12, 30), (24, 12), (17, 12)], fill="#ffe14a", outline="#c27b00")
    d.line([(14, 12), (13, 17)], fill="#ffffff")
    return im


# ------------------------------------------------------------------ circuitos
def board_white():
    im, d = canvas(64, 32)
    box(d, 2, 3, 61, 25, "#f4f6f8")
    d.rectangle([2, 25, 61, 28], fill="#9aa4b0", outline=OL)
    f = font(13)
    d.text((7, 6), "V = I R", fill="#1f4fbf", font=f)
    d.line([(8, 21), (40, 21)], fill="#c33")
    d.ellipse([46, 11, 56, 20], outline="#1f9f4f")
    return im


def comp_battery(col, label):
    im, d = canvas()
    shadow(d)
    box(d, 5, 9, 26, 25, col)
    d.rectangle([6, 10, 25, 13], fill=tint(col, 0.35))
    box(d, 26, 14, 28, 20, "#c9ced6")
    d.rectangle([5, 9, 8, 25], fill="#222831")
    f = font(10)
    d.text((10, 14), label, fill="#ffffff", font=f)
    return im


def comp_switch():
    im, d = canvas()
    shadow(d)
    box(d, 4, 12, 27, 27, "#3b4350")
    d.ellipse([6, 17, 10, 21], fill="#c9a227", outline=OL)
    d.ellipse([21, 17, 25, 21], fill="#c9a227", outline=OL)
    d.line([(8, 19), (20, 8)], fill="#dfe5ec", width=3)
    d.ellipse([18, 5, 23, 10], fill="#c33", outline=OL)
    return im


def comp_led(on=False):
    im, d = canvas()
    shadow(d)
    if on:
        d.ellipse([2, 0, 29, 27], fill=(255, 80, 70, 80))
    col = "#ff4a3d" if on else "#9c2a24"
    d.rectangle([10, 14, 21, 25], fill=col, outline=OL)
    d.ellipse([10, 5, 21, 17], fill=col, outline=OL)
    d.rectangle([12, 8, 14, 13], fill="#ffd0cc" if on else "#c45a54")
    d.line([(13, 25), (13, 30)], fill="#c9ced6")
    d.line([(18, 25), (18, 29)], fill="#c9ced6")
    return im


def comp_resistor():
    im, d = canvas()
    shadow(d, 4, 22, 28, 30)
    d.line([(1, 16), (31, 16)], fill="#c9ced6", width=2)
    d.rounded_rectangle([6, 10, 25, 22], radius=4, fill="#e4c590", outline=OL)
    for x, c in ((10, "#c33"), (14, "#222"), (18, "#8a4b14"), (22, "#d4af37")):
        d.rectangle([x, 11, x + 1, 21], fill=c)
    return im


def comp_cap():
    im, d = canvas()
    shadow(d)
    box(d, 9, 8, 22, 25, "#2d5bd1")
    d.rectangle([9, 8, 11, 25], fill="#9bb4f0")
    d.ellipse([9, 5, 22, 11], fill="#4a79f0", outline=OL)
    d.line([(13, 25), (13, 30)], fill="#c9ced6")
    d.line([(18, 25), (18, 30)], fill="#c9ced6")
    return im


def slot():
    im, d = canvas()
    d.rounded_rectangle([3, 3, 28, 28], radius=4, outline="#ffe14a", width=2, fill=(255, 225, 74, 40))
    for k in range(0, 24, 6):
        d.line([(5 + k, 3), (8 + k, 3)], fill="#0f3d2a")
    return im


def breadboard():
    im, d = canvas(224, 64)
    box(d, 1, 1, 222, 62, "#e8e4d6")
    d.rectangle([1, 28, 222, 35], fill="#cfcab8")
    for y in list(range(6, 26, 5)) + list(range(39, 59, 5)):
        for x in range(8, 218, 8):
            d.rectangle([x, y, x + 2, y + 2], fill="#4a4a44")
    d.line([(4, 3), (219, 3)], fill="#d33")
    d.line([(4, 60), (219, 60)], fill="#2a5bd1")
    return im


def glow():
    im = Image.new("RGBA", (96, 96), (0, 0, 0, 0))
    px = im.load()
    for y in range(96):
        for x in range(96):
            dist = math.hypot(x - 47.5, y - 47.5) / 48.0
            if dist < 1:
                a = int(255 * (1 - dist) ** 2)
                px[x, y] = (255, 120, 90, a)
    return im


def dot():
    im, d = canvas(8, 8)
    d.ellipse([0, 0, 7, 7], fill="#ffe14a", outline="#c27b00")
    return im


# ------------------------------------------------------------------ mecanismos
def gear_img(n, size, body, hub=True):
    S = size * 4
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    k = S / 64.0
    rp = (3 + n * 0.42) * k
    tooth = 3.4 * k
    rr, rt = rp - tooth / 2, rp + tooth / 2
    cx = cy = S / 2
    pts = []
    step = 2 * math.pi / n
    for i in range(n):
        a0 = step * i
        for frac, rad in ((0.0, rr), (0.2, rt), (0.5, rt), (0.72, rr)):
            a = a0 + step * frac
            pts.append((cx + math.cos(a) * rad, cy + math.sin(a) * rad))
    d.polygon(pts, fill=body, outline=tint(body, -0.55))
    d.ellipse([cx - rr * 0.82, cy - rr * 0.82, cx + rr * 0.82, cy + rr * 0.82], outline=tint(body, -0.4), width=max(2, int(k)))
    if hub:
        # 4 radios + eje
        for j in range(4):
            a = j * math.pi / 2 + math.pi / 4
            d.line([(cx, cy), (cx + math.cos(a) * rr * 0.8, cy + math.sin(a) * rr * 0.8)], fill=tint(body, -0.35), width=max(2, int(k * 1.2)))
        d.ellipse([cx - rr * 0.28, cy - rr * 0.28, cx + rr * 0.28, cy + rr * 0.28], fill=tint(body, 0.3), outline=tint(body, -0.55), width=max(2, int(k)))
        d.ellipse([cx - rr * 0.1, cy - rr * 0.1, cx + rr * 0.1, cy + rr * 0.1], fill=(30, 30, 40, 255))
    return im.resize((size, size), Image.LANCZOS)


def motor():
    im, d = canvas(64, 32)
    shadow(d, 4, 25, 58, 31)
    box(d, 4, 7, 44, 26, "#2f6fbd")
    for x in range(10, 40, 6):
        d.line([(x, 8), (x, 25)], fill="#214f8a")
    box(d, 44, 11, 52, 22, "#3a4350")
    d.rectangle([52, 14, 63, 18], fill="#c9d1db", outline=OL)
    d.rectangle([13, 3, 32, 7], fill="#e8e8ee", outline=OL)
    f = font(9)
    d.text((16, 14), "MOTOR", fill="#ffffff", font=f)
    d.rectangle([5, 12, 8, 21], fill="#f2c200")
    return im


def oilcan():
    im, d = canvas()
    shadow(d)
    box(d, 7, 14, 21, 27, "#c0392b")
    d.rectangle([8, 15, 11, 26], fill="#e66a5a")
    d.polygon([(21, 16), (30, 8), (31, 10), (22, 19)], fill="#9aa6b4", outline=OL)
    d.rectangle([9, 9, 19, 14], fill="#9aa6b4", outline=OL)
    d.ellipse([24, 11, 27, 15], fill="#f2c200")
    return im


def spec_sheet():
    im, d = canvas()
    shadow(d)
    box(d, 6, 4, 25, 28, "#8a6a42")
    box(d, 8, 7, 23, 26, "#f6f6f2")
    box(d, 12, 3, 19, 7, "#9aa6b4")
    for y in (11, 14, 17, 20):
        d.line([(10, y), (21, y)], fill="#5a6a80")
    return im


def saw():
    im, d = canvas()
    n = 12
    cx = cy = 15.5
    pts = []
    for i in range(n):
        a = 2 * math.pi * i / n
        pts.append((cx + math.cos(a) * 15, cy + math.sin(a) * 15))
        a2 = a + math.pi / n
        pts.append((cx + math.cos(a2) * 10, cy + math.sin(a2) * 10))
    d.polygon(pts, fill="#c9d1db", outline=OL)
    d.ellipse([9, 9, 22, 22], outline="#6a7587", width=2)
    d.ellipse([13, 13, 18, 18], fill="#c33", outline=OL)
    return im


def box_pkg():
    im, d = canvas()
    shadow(d, 3, 25, 29, 31)
    box(d, 4, 8, 27, 27, "#c89a5b")
    d.rectangle([13, 8, 18, 27], fill="#e4c590")
    d.rectangle([4, 8, 27, 11], fill="#dcb170")
    return im


def switch_big():
    im, d = canvas()
    shadow(d)
    box(d, 6, 4, 25, 28, "#4a5362")
    d.rectangle([9, 7, 22, 12], fill="#10281a")
    d.rectangle([11, 9, 14, 10], fill="#46ff8a")
    d.ellipse([10, 15, 21, 26], fill="#d33", outline=OL)
    d.ellipse([12, 17, 16, 21], fill="#ff8a80")
    return im


def grease_point():
    im, d = canvas()
    shadow(d)
    d.ellipse([7, 12, 24, 27], fill="#8a95a5", outline=OL)
    d.ellipse([11, 15, 20, 24], fill="#3a4350", outline=OL)
    box(d, 13, 6, 18, 14, "#d33")
    d.rectangle([14, 4, 17, 6], fill="#f2f2f2", outline=OL)
    return im


# ------------------------------------------------------------------------ UI
def heart(full=True):
    im, d = canvas(24, 24)
    col = "#e8344e" if full else "#3a2a35"
    out = "#7a1626" if full else "#5a4650"
    d.ellipse([2, 4, 13, 15], fill=col, outline=out)
    d.ellipse([11, 4, 22, 15], fill=col, outline=out)
    d.polygon([(3, 12), (21, 12), (12, 22)], fill=col, outline=out)
    d.rectangle([5, 7, 12, 14], fill=col)
    d.rectangle([12, 7, 19, 14], fill=col)
    if full:
        d.ellipse([5, 6, 8, 9], fill="#ff9aa8")
    return im


def check(on):
    im, d = canvas(20, 20)
    d.rounded_rectangle([2, 2, 17, 17], radius=3, fill="#1f6b3a" if on else "#1b2740", outline="#6cf09a" if on else "#5a7aa8", width=2)
    if on:
        d.line([(5, 10), (9, 14), (15, 6)], fill="#ffffff", width=3)
    return im


def star(on):
    im, d = canvas(32, 32)
    pts = []
    for i in range(10):
        r = 14 if i % 2 == 0 else 6
        a = -math.pi / 2 + i * math.pi / 5
        pts.append((16 + math.cos(a) * r, 17 + math.sin(a) * r))
    d.polygon(pts, fill="#ffd23a" if on else "#2a3350", outline="#a8780a" if on else "#46527a")
    return im


def bg_menu():
    W, H = 1280, 720
    im = Image.new("RGBA", (W, H))
    px = im.load()
    for y in range(H):
        t = y / H
        c = (int(9 + 14 * t), int(14 + 28 * t), int(32 + 44 * t), 255)
        for x in range(W):
            px[x, y] = c
    d = ImageDraw.Draw(im, "RGBA")
    rnd = random.Random(42)
    for _ in range(90):
        x, y = rnd.randrange(0, W, 40), rnd.randrange(0, H, 40)
        pts = [(x, y)]
        for _ in range(rnd.randint(2, 4)):
            dx, dy = rnd.choice([(40, 0), (0, 40), (40, 40), (-40, 0), (0, -40), (40, -40)])
            ln = rnd.randint(1, 4)
            x, y = x + dx * ln, y + dy * ln
            pts.append((x, y))
        col = (60, 130, 200, 70)
        d.line(pts, fill=col, width=3)
        d.ellipse([x - 6, y - 6, x + 6, y + 6], outline=(90, 190, 255, 110), width=2)
    for (n, size, cx, cy, a) in ((40, 420, 140, 600, 36), (20, 300, 1140, 120, 30), (30, 360, 1180, 640, 26)):
        g = gear_img(n, size, (70, 130, 200, a))
        im.alpha_composite(g, (cx - size // 2, cy - size // 2))
    return im


def icon_svg():
    return """<svg xmlns="http://www.w3.org/2000/svg" width="128" height="128" viewBox="0 0 128 128">
<rect width="128" height="128" rx="22" fill="#10203d"/>
<circle cx="64" cy="64" r="40" fill="none" stroke="#5fb4ff" stroke-width="10" stroke-dasharray="14 7"/>
<circle cx="64" cy="64" r="22" fill="#ffd23a" stroke="#a8780a" stroke-width="4"/>
<circle cx="64" cy="64" r="8" fill="#10203d"/>
</svg>
"""



# ------------------------------------------------- personaje (sprites propios)
SRC = os.path.join(HERE, "character_source")
PAL_COLORS = 22


def _key_black(img):
    """Quita el fondo negro: componentes casi negros conectados al borde (o grandes)."""
    from collections import deque
    a = img.convert("RGBA")
    W, H = a.size
    px = a.load()
    dark = [[max(px[x, y][:3]) <= 20 for x in range(W)] for y in range(H)]
    seen = [[False] * W for _ in range(H)]
    for y in range(H):
        for x in range(W):
            if not dark[y][x] or seen[y][x]:
                continue
            comp, q, border = [], deque([(x, y)]), False
            seen[y][x] = True
            while q:
                cx, cy = q.popleft()
                comp.append((cx, cy))
                if cx in (0, W - 1) or cy in (0, H - 1):
                    border = True
                for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                    nx, ny = cx + dx, cy + dy
                    if 0 <= nx < W and 0 <= ny < H and dark[ny][nx] and not seen[ny][nx]:
                        seen[ny][nx] = True
                        q.append((nx, ny))
            if border or len(comp) >= 15:
                for cx, cy in comp:
                    px[cx, cy] = (0, 0, 0, 0)
    return a


def _make_palette(frames):
    """Paleta común (misma para todas las direcciones): limpia el ruido sin cambiar los colores."""
    import numpy as np
    cols = []
    for fr in frames:
        arr = np.array(fr)
        cols.append(arr[arr[..., 3] > 128][:, :3])
    allc = np.concatenate(cols).astype(np.uint8)
    strip = Image.fromarray(allc.reshape(1, -1, 3), "RGB")
    return strip.quantize(colors=PAL_COLORS, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)


def _remap(fr, pal):
    import numpy as np
    arr = np.array(fr.convert("RGBA"))
    rgb = Image.fromarray(arr[..., :3], "RGB").quantize(palette=pal, dither=Image.Dither.NONE).convert("RGB")
    out = np.array(rgb)
    alpha = np.where(arr[..., 3] >= 128, 255, 0).astype(np.uint8)
    res = np.dstack([out, alpha])
    res[alpha == 0] = 0
    return Image.fromarray(res, "RGBA")


def import_character():
    frames = {}
    boxes = []
    flat = []
    for d in ("down", "up", "left", "right"):
        sheet = _key_black(Image.open(os.path.join(SRC, d + ".png")))
        frames[d] = [sheet.crop((i * 64, 0, i * 64 + 64, 64)) for i in range(5)]
        for fr in frames[d]:
            b = fr.getbbox()
            if b:
                boxes.append(b)
            flat.append(fr)
    pal = _make_palette(flat)
    x0 = min(b[0] for b in boxes)
    y0 = min(b[1] for b in boxes)
    x1 = max(b[2] for b in boxes)
    y1 = max(b[3] for b in boxes)
    k = 42.0 / (y1 - y0)  # altura final aprox. 42 px (el mundo usa casillas de 32 px)
    for d, lst in frames.items():
        for i, fr in enumerate(lst):
            clean = _remap(fr, pal).crop((x0, y0, x1, y1))
            small = clean.resize((max(1, round(clean.width * k)), max(1, round(clean.height * k))), Image.LANCZOS)
            save(_remap(small, pal), f"player_{d}_{i}")
    mascot = _remap(frames["down"][0], pal).crop((x0, y0, x1, y1))
    save(mascot, "mascot_menu")
    # icono del proyecto (se ve en el administrador de proyectos de Godot)
    ic = Image.new("RGBA", (128, 128), (0, 0, 0, 0))
    d = ImageDraw.Draw(ic)
    d.rounded_rectangle([0, 0, 127, 127], radius=24, fill="#12213f")
    d.rounded_rectangle([3, 3, 124, 124], radius=21, outline="#3f78c4", width=2)
    big = mascot.resize((mascot.width * 2, mascot.height * 2), Image.NEAREST)
    ic.alpha_composite(big, ((128 - big.width) // 2, 128 - big.height - 2))
    ic.save(os.path.join(HERE, "icon_mascota.png"))  # opcional: ícono alterno


def make_logo():
    """Logo 'MECATRÓNICA' con extrusión, contorno y degradado."""
    f = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 54)
    text = "MECATRÓNICA"
    W, H = 480, 104
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    bb = d.textbbox((0, 0), text, font=f)
    x = (W - (bb[2] - bb[0])) // 2 - bb[0]
    y = 18
    for k in range(8, 0, -1):
        d.text((x, y + k), text, font=f, fill="#b86a00", stroke_width=3, stroke_fill="#1b1224")
    d.text((x, y), text, font=f, fill="#ffd93d", stroke_width=3, stroke_fill="#1b1224")
    mask = Image.new("L", (W, H), 0)
    ImageDraw.Draw(mask).text((x, y), text, font=f, fill=255)
    grad = Image.new("RGBA", (W, H))
    gp = grad.load()
    for yy in range(H):
        t = min(1.0, max(0.0, (yy - y) / 54.0))
        c = (255, int(244 - 70 * t), int(150 - 150 * t), 255)
        for xx in range(W):
            gp[xx, yy] = c
    im.paste(grad, (0, 0), mask)
    save(im, "logo")


def menu_background():
    import numpy as np
    W, H = 1280, 720

    def up(img, s=2):
        return img.resize((img.width * s, img.height * s), Image.NEAREST)

    def load(n):
        return Image.open(os.path.join(OUT, n + ".png")).convert("RGBA")

    im = Image.new("RGBA", (W, H))
    fa, fb, wl = up(load("floor_lab_a")), up(load("floor_lab_b")), up(load("wall_lab"))
    for r in range(12):
        for c in range(20):
            im.paste(fa if (c + r) % 2 == 0 else fb, (c * 64, r * 64))
    for c in range(20):
        im.paste(wl, (c * 64, 0))

    def put(name, cx, cy, s=2):
        sp = up(load(name), s)
        im.alpha_composite(sp, (cx - sp.width // 2, cy - sp.height // 2))

    for x in (90, 154, 218):
        put("locker", x, 96)
    put("plant", 296, 100)
    put("bench_lab", 470, 100)
    put("bottle_cyan", 440, 80)
    put("bottle_white", 478, 80)
    put("scale_lab", 520, 78)
    put("plant", 640, 100)
    # sombras: mascota y pedestales de las 5 materias
    sh = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    sd = ImageDraw.Draw(sh)
    sd.ellipse([140, 522, 380, 568], fill=(0, 0, 0, 80))
    for i in range(5):
        cx = 70 + 130 * i
        sd.ellipse([cx - 44, 664, cx + 44, 686], fill=(0, 0, 0, 70))
    im.alpha_composite(sh)
    # luz cálida detrás de la mascota + viñeta
    arr = np.array(im).astype(np.float32)
    yy, xx = np.mgrid[0:H, 0:W]
    d_l = np.sqrt((xx - 260) ** 2 + (yy - 390) ** 2) / 420.0
    light = np.clip(1.0 - d_l, 0, 1) ** 2
    for ch, v in enumerate((255, 236, 190)):
        arr[..., ch] = arr[..., ch] + (v - arr[..., ch]) * light * 0.28
    d_v = np.sqrt(((xx - 380) / 760.0) ** 2 + ((yy - 360) / 520.0) ** 2)
    vig = 1.0 - 0.55 * np.clip(d_v, 0, 1) ** 2
    arr[..., :3] *= vig[..., None]
    arr[..., :3] *= np.array([0.93, 0.97, 1.0])
    save(Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA"), "bg_menu")


# ---------------------------------------------------------------------- build
def main():
    for theme in THEMES:
        save(make_floor(theme, 0), f"floor_{theme}_a")
        save(make_floor(theme, 1), f"floor_{theme}_b")
        save(make_wall(theme), f"wall_{theme}")
    save(make_stripe(), "stripe")

    save(person("down", 0, shirt="#f4f4f6", pants="#3a3f55", hair="#b9b9c4", hat_on=False, glasses=True, coat=True), "npc_prof")

    # laboratorio
    save(locker(), "locker")
    for name, col in (("yellow", "#e6c229"), ("white", "#e9edf2"), ("cyan", "#4cc3e8"),
                      ("purple", "#9b59c9"), ("orange", "#e8892b"), ("blue", "#2f6bd8")):
        save(bottle(col), f"bottle_{name}")
    save(bench("#dfe7ec", "#4b8da0"), "bench_lab")
    save(bench("#aab4bf", "#5c6672"), "table_metal")
    save(scale_lab(), "scale_lab")
    save(mixer(), "mixer")
    save(flask(), "flask")
    save(gas(), "gas")
    save(spill(), "spill")
    save(plant(), "plant")

    # servidores
    save(terminal(), "terminal")
    save(code_block(), "code_block")
    save(manual(), "manual")
    save(bug(), "bug")
    save(coffee(), "coffee")
    save(monitor_big(), "monitor_big")
    save(server_rack(), "server_rack")

    # manufactura
    save(bar("#8b94a0", "#d8dee6"), "bar_acero")
    save(bar("#cfd6dd", "#ffffff"), "bar_aluminio")
    save(bar("#e07b39", "#ffc08f"), "bar_plastico")
    save(bar("#8b5a2b", "#c28a52", wood=True), "bar_madera")
    save(lathe(), "lathe")
    save(drill(), "drill")
    save(inspect_bench(), "inspect_bench")
    save(qc_table(), "qc_table")
    save(forklift(), "forklift")
    save(shaft(), "shaft")
    save(crate(), "crate")
    save(barrel(), "barrel")

    # circuitos
    save(spark(), "spark")
    save(board_white(), "board_white")
    save(comp_battery("#2d9c4f", "6V"), "comp_batt6")
    save(comp_battery("#2a2d36", "12V"), "comp_batt12")
    save(comp_switch(), "comp_switch")
    save(comp_led(False), "comp_led")
    save(comp_led(True), "comp_led_on")
    save(comp_resistor(), "comp_resistor")
    save(comp_cap(), "comp_cap")
    save(slot(), "slot")
    save(breadboard(), "breadboard")
    save(glow(), "glow")
    save(dot(), "dot")

    # mecanismos
    palette = {10: "#e0b030", 20: "#4a90d9", 30: "#4cb86a", 40: "#e07a3a", 60: "#a35fd0"}
    for n, col in palette.items():
        save(gear_img(n, 64, col), f"gear_{n}")
    save(motor(), "motor")
    save(oilcan(), "oilcan")
    save(spec_sheet(), "spec_sheet")
    save(saw(), "saw")
    save(box_pkg(), "box_pkg")
    save(switch_big(), "switch_big")
    save(grease_point(), "grease_point")

    # UI
    save(heart(True), "heart")
    save(heart(False), "heart_empty")
    save(check(True), "check_on")
    save(check(False), "check_off")
    save(star(True), "star_on")
    save(star(False), "star_off")

    import_character()
    make_logo()
    menu_background()
    print("Sprites generados en", os.path.abspath(OUT), "->", len(os.listdir(OUT)), "archivos")


if __name__ == "__main__":
    main()
