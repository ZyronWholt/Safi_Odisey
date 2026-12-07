#!/usr/bin/env python3
"""
Genera TODOS los gráficos 2D (pixel art, vista cenital) de Biología Quest.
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


def bench(top, front, w=64):
    im, d = canvas(w, 32)
    box(d, 1, 4, w - 2, 19, top)
    d.line([(2, 5), (w - 3, 5)], fill=tint(top, 0.5))
    box(d, 1, 19, w - 2, 30, front)
    for x in range(4, w - 4, 20):
        d.rectangle([x, 22, x + 14, 27], outline=tint(front, -0.35))
        d.rectangle([x + 6, 24, x + 8, 25], fill="#e8e8ee")
    return im


def plant():
    im, d = canvas()
    shadow(d)
    box(d, 10, 20, 21, 29, "#b5653a")
    d.rectangle([10, 20, 21, 22], fill="#d0804e")
    for (x0, y0, x1, y1) in [(8, 8, 15, 19), (16, 6, 24, 18), (12, 3, 19, 14)]:
        d.ellipse([x0, y0, x1, y1], fill="#3fa14f", outline="#1c5a2a")
    return im


def slot():
    im, d = canvas()
    d.rounded_rectangle([3, 3, 28, 28], radius=4, outline="#ffe14a", width=2, fill=(255, 225, 74, 40))
    for k in range(0, 24, 6):
        d.line([(5 + k, 3), (8 + k, 3)], fill="#0f3d2a")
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


SRC = os.path.join(HERE, "character_source")
PAL_COLORS = 22

# ------------------------------------------------------------------- temas
THEMES = {
    "campo": dict(f1="#5f9d3b", f2="#579433", line="#4b8a2c", w1="#2c6a2a", w2="#3f8a38", w3="#1c4a1d", c="#b08a5c"),
    "bio": dict(f1="#e4f4eb", f2="#d7ede2", line="#b6d5c5", w1="#2a6a56", w2="#3f9478", w3="#163f33", c="#bfe3f0"),
    "celula": dict(f1="#ecbcd8", f2="#e5aed0", line="#d99ac3", w1="#8d3a8d", w2="#c562b8", w3="#582060", c="#f4cfe4"),
}


def make_floor(theme, variant):
    p = THEMES[theme]
    im, d = canvas()
    rnd = random.Random(f"{theme}{variant}")
    base = p["f1"] if variant == 0 else (p["f2"] if variant == 1 else p["c"])
    d.rectangle([0, 0, 31, 31], fill=base)
    if theme == "campo":
        if variant == 2:
            for _ in range(18):
                x, y = rnd.randint(1, 30), rnd.randint(1, 30)
                d.point((x, y), fill=tint(p["c"], -0.25))
                d.point((x + 1, y), fill=tint(p["c"], 0.2))
        else:
            for _ in range(16):
                x, y = rnd.randint(1, 30), rnd.randint(3, 30)
                d.line([(x, y), (x, y - 2)], fill=tint(p["f1"], 0.25 if rnd.random() < 0.5 else -0.2))
            if variant == 1 and rnd.random() < 0.9:
                x, y = rnd.randint(4, 27), rnd.randint(4, 27)
                d.point((x, y), fill="#ffe14a")
                d.point((x + 1, y), fill="#ffffff")
    elif theme == "bio":
        d.line([(31, 0), (31, 31)], fill=p["line"])
        d.line([(0, 31), (31, 31)], fill=p["line"])
        d.line([(0, 0), (31, 0)], fill=tint(base, 0.5))
        for _ in range(4):
            d.point((rnd.randint(2, 28), rnd.randint(2, 28)), fill=tint(p["line"], 0.15))
    else:
        for _ in range(9):
            x, y = rnd.randint(2, 28), rnd.randint(2, 28)
            d.ellipse([x, y, x + 2, y + 1], fill=tint(p["line"], -0.1))
        for _ in range(3):
            x, y = rnd.randint(2, 28), rnd.randint(2, 28)
            d.point((x, y), fill="#8f4a9a")
    return im


def make_wall(theme):
    p = THEMES[theme]
    im, d = canvas()
    rnd = random.Random("wall" + theme)
    d.rectangle([0, 0, 31, 31], fill=p["w1"])
    if theme == "campo":
        for _ in range(7):
            x, y = rnd.randint(2, 28), rnd.randint(2, 24)
            d.ellipse([x - 5, y - 4, x + 5, y + 4], fill=p["w2"], outline=p["w3"])
        d.rectangle([0, 27, 31, 31], fill=p["w3"])
        for _ in range(6):
            d.point((rnd.randint(2, 29), rnd.randint(2, 25)), fill=tint(p["w2"], 0.35))
    elif theme == "bio":
        d.rectangle([0, 0, 31, 7], fill=p["w2"])
        d.rectangle([0, 28, 31, 31], fill=p["w3"])
        d.line([(0, 8), (31, 8)], fill=p["w3"])
        for x in range(0, 32, 8):
            d.line([(x, 9), (x, 27)], fill=p["w3"])
        for y in (16, 22):
            d.line([(0, y), (31, y)], fill=tint(p["w1"], -0.2))
    else:
        d.rectangle([0, 0, 31, 7], fill=p["w2"])
        d.rectangle([0, 28, 31, 31], fill=p["w3"])
        for x in range(4, 32, 8):
            for y in (13, 21):
                d.ellipse([x - 3, y - 3, x + 3, y + 3], fill="#e6a0dc", outline=p["w3"])
        d.line([(0, 8), (31, 8)], fill=p["w3"])
    return im


# ------------------------------------------------------------ nivel 1: suelo
def tree():
    im, d = canvas(64, 64)
    d.ellipse([10, 50, 54, 63], fill=(0, 0, 0, 70))
    d.rectangle([28, 38, 35, 57], fill="#7a4b24", outline=OL)
    for (cx, cy, r, c) in [(32, 24, 21, "#2f7a2c"), (19, 32, 14, "#348534"), (45, 32, 14, "#348534"), (32, 17, 14, "#3f9a3a")]:
        d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=c, outline="#1c4a1d")
    for (x, y) in [(24, 14), (38, 20), (18, 30), (44, 28), (32, 28)]:
        d.ellipse([x - 3, y - 2, x + 3, y + 2], fill="#5cc24f")
    return im


def auger():
    im, d = canvas()
    shadow(d)
    box(d, 5, 4, 26, 8, "#8b5a2b")
    box(d, 14, 8, 17, 27, "#aab4c0")
    for y in range(11, 27, 4):
        d.line([(11, y), (20, y + 2)], fill="#6c7683", width=2)
    d.polygon([(14, 27), (17, 27), (15.5, 31)], fill="#6c7683", outline=OL)
    return im


def bag():
    im, d = canvas()
    shadow(d)
    d.polygon([(6, 9), (26, 9), (28, 28), (4, 28)], fill="#d8c08e", outline=OL)
    d.rectangle([10, 5, 22, 10], fill="#b89a60", outline=OL)
    d.rectangle([9, 16, 23, 24], fill="#ffffff", outline="#8a7a50")
    d.line([(11, 19), (21, 19)], fill="#6a5a30")
    d.line([(11, 22), (18, 22)], fill="#6a5a30")
    return im


def soil_spot():
    im, d = canvas()
    d.ellipse([3, 14, 29, 29], fill="#6b4a2b", outline="#3e2a16")
    d.ellipse([8, 17, 24, 25], fill="#4b321b")
    d.line([(16, 4), (16, 17)], fill="#e8e8ee", width=2)
    d.polygon([(17, 4), (27, 7), (17, 11)], fill="#e03a30", outline=OL)
    return im


def ph_kit():
    im, d = canvas()
    shadow(d)
    box(d, 3, 15, 28, 28, "#3b4350")
    for i, c in enumerate(("#e0442f", "#f2c200", "#3fae4a", "#2f6bd8")):
        x = 6 + i * 6
        d.rectangle([x, 4, x + 4, 18], fill="#dfeaf2", outline=OL)
        d.rectangle([x + 1, 9, x + 3, 17], fill=c)
    d.rectangle([5, 21, 26, 24], fill="#f4f4f0")
    for i, c in enumerate(("#e0442f", "#f08a2e", "#f2c200", "#8fc43a", "#3fae4a", "#2f6bd8")):
        d.rectangle([5 + i * 3 + i, 21, 7 + i * 3 + i, 24], fill=c)
    return im


def sieve():
    im, d = canvas()
    shadow(d)
    d.ellipse([3, 7, 28, 28], fill="#b9c3cc", outline=OL, width=2)
    d.ellipse([7, 11, 24, 24], fill="#6c7683")
    for y in range(12, 24, 3):
        for x in range(9, 23, 3):
            d.point((x, y), fill="#d8dee6")
    return im


def soil_profile():
    im, d = canvas(64, 48)
    box(d, 1, 1, 62, 46, "#6b4a2b")
    d.rectangle([3, 3, 60, 15], fill="#3a2514")
    d.rectangle([3, 16, 60, 29], fill="#8a5a30")
    d.rectangle([3, 30, 60, 44], fill="#c9a66b")
    for (x, y) in ((12, 36), (30, 40), (46, 34), (52, 41)):
        d.ellipse([x, y, x + 4, y + 3], fill="#8f8a80")
    for x in (14, 30, 48):
        d.line([(x, 4), (x - 2, 12), (x + 1, 19)], fill="#d8c08a")
    f = font(10)
    for txt, y in (("A", 4), ("B", 18), ("C", 32)):
        d.text((6, y), txt, fill="#ffffff", font=f)
    return im


def wasp():
    im, d = canvas()
    d.ellipse([3, 6, 16, 16], fill=(230, 245, 255, 150), outline=(150, 190, 210, 200))
    d.ellipse([16, 6, 29, 16], fill=(230, 245, 255, 150), outline=(150, 190, 210, 200))
    d.ellipse([9, 12, 23, 29], fill="#f2c200", outline=OL)
    for y in (17, 22):
        d.rectangle([10, y, 22, y + 2], fill=OL)
    d.ellipse([11, 6, 21, 14], fill="#2d2d3a", outline=OL)
    d.rectangle([13, 8, 14, 9], fill="#ff5a4a")
    d.rectangle([18, 8, 19, 9], fill="#ff5a4a")
    d.polygon([(14, 28), (18, 28), (16, 31)], fill=OL)
    return im


def mud():
    im, d = canvas()
    d.ellipse([2, 9, 30, 28], fill="#5b3e22", outline="#2e1e0e")
    d.ellipse([6, 12, 20, 19], fill="#7a5530")
    for (x, y, r) in ((21, 18, 2), (12, 22, 2), (24, 14, 1)):
        d.ellipse([x - r, y - r, x + r, y + r], outline="#a8845a")
    return im


# ------------------------------------------------------ nivel 2: microscopía
def vial():
    im, d = canvas()
    shadow(d)
    d.rounded_rectangle([11, 8, 20, 28], radius=4, fill="#e4f2f8", outline=OL)
    d.rounded_rectangle([12, 15, 19, 27], radius=3, fill="#58b0d8")
    d.rectangle([10, 5, 21, 9], fill="#8b5a2b", outline=OL)
    d.line([(13, 17), (13, 25)], fill="#bfe8f8")
    return im


def slide_glass():
    im, d = canvas()
    shadow(d)
    d.rectangle([3, 11, 28, 22], fill=(210, 235, 245, 255), outline=OL)
    d.rectangle([4, 12, 27, 21], fill=(225, 245, 252, 255))
    d.ellipse([12, 14, 19, 19], fill="#5bb8e8", outline="#2a7aa8")
    d.rectangle([22, 13, 27, 20], fill="#ffffff")
    return im


def microscope():
    im, d = canvas()
    shadow(d)
    box(d, 6, 24, 25, 29, "#3b4350")
    d.polygon([(21, 24), (25, 24), (24, 10), (19, 8), (20, 12)], fill="#4a5362", outline=OL)
    box(d, 11, 5, 17, 17, "#c9d1db")
    d.rectangle([12, 2, 16, 6], fill="#222831", outline=OL)
    d.rectangle([12, 17, 16, 20], fill="#6c7683", outline=OL)
    box(d, 8, 21, 20, 23, "#8a95a5")
    d.ellipse([22, 17, 26, 21], fill="#e8b32a", outline=OL)
    return im


def pond():
    im, d = canvas(96, 64)
    d.ellipse([2, 4, 93, 61], fill="#8f8a80", outline=OL)
    d.ellipse([6, 8, 89, 57], fill="#3f9bd0")
    d.ellipse([12, 12, 80, 40], fill="#58b2e0")
    for (x, y, r) in ((26, 30, 9), (62, 24, 8), (50, 44, 7)):
        d.ellipse([x - r, y - r // 2 - 1, x + r, y + r // 2 + 1], fill="#3fae4a", outline="#1c6a2a")
        d.line([(x, y), (x + r, y - 2)], fill="#58b2e0")
    d.arc([36, 14, 60, 26], 200, 340, fill="#bfe8f8", width=1)
    d.arc([66, 38, 82, 48], 200, 340, fill="#bfe8f8", width=1)
    return im


def germ():
    im, d = canvas()
    for k in range(12):
        a = k * math.pi / 6
        d.line([(16 + math.cos(a) * 8, 16 + math.sin(a) * 8), (16 + math.cos(a) * 14, 16 + math.sin(a) * 14)], fill="#8a2a9a", width=2)
    d.ellipse([6, 6, 26, 26], fill="#c25fd0", outline=OL)
    d.ellipse([9, 8, 20, 15], fill="#dd8fe8")
    d.rectangle([11, 13, 14, 17], fill="#ffffff", outline=OL)
    d.rectangle([18, 13, 21, 17], fill="#ffffff", outline=OL)
    d.rectangle([12, 15, 13, 16], fill=OL)
    d.rectangle([19, 15, 20, 16], fill=OL)
    d.line([(12, 21), (20, 21)], fill=OL)
    return im


def stain():
    im, d = canvas()
    d.ellipse([3, 11, 29, 27], fill=(140, 60, 190, 215), outline=(70, 20, 110, 255))
    d.ellipse([8, 14, 16, 18], fill=(210, 150, 250, 230))
    d.ellipse([20, 20, 25, 23], fill=(90, 30, 140, 230))
    return im


# ------------------------------------------------------------ nivel 3: célula
def org_nucleus():
    im, d = canvas()
    shadow(d)
    d.ellipse([4, 4, 28, 28], fill="#a77ce0", outline=OL, width=2)
    d.ellipse([7, 7, 25, 25], fill="#b995ea")
    d.ellipse([12, 12, 20, 20], fill="#4a2a7a", outline=OL)
    for (x, y) in ((8, 15), (24, 17), (16, 7), (15, 25)):
        d.ellipse([x - 1, y - 1, x + 1, y + 1], fill="#6a3fa0")
    return im


def org_mito():
    im, d = canvas()
    shadow(d)
    d.ellipse([3, 8, 28, 24], fill="#f08a2e", outline=OL, width=2)
    d.ellipse([6, 11, 25, 21], fill="#f9b36b")
    d.line([(8, 16), (11, 12), (14, 20), (17, 12), (20, 20), (23, 15)], fill="#b4560f", width=2)
    return im


def org_ribo():
    im, d = canvas()
    shadow(d)
    for (x, y) in ((9, 11), (21, 12), (14, 21)):
        d.ellipse([x - 5, y - 4, x + 5, y + 4], fill="#3b73d6", outline=OL)
        d.ellipse([x - 3, y - 7, x + 3, y - 2], fill="#6a9af0", outline=OL)
    return im


def org_chloro():
    im, d = canvas()
    shadow(d)
    d.ellipse([3, 8, 28, 24], fill="#3fae4a", outline=OL, width=2)
    d.ellipse([6, 10, 25, 22], fill="#5cc24f")
    for x in (8, 14, 20):
        for y in (12, 15, 18):
            d.rectangle([x, y, x + 4, y + 1], fill="#1c6a2a")
    return im


def org_centriole():
    im, d = canvas()
    shadow(d)
    box(d, 5, 9, 26, 16, "#a8743c")
    box(d, 12, 14, 19, 28, "#8a5a2b")
    for x in range(8, 25, 4):
        d.line([(x, 10), (x, 15)], fill="#6a4318")
    for y in range(17, 28, 4):
        d.line([(13, y), (18, y)], fill="#6a4318")
    return im


def org_flag():
    im, d = canvas()
    shadow(d)
    d.ellipse([3, 11, 14, 22], fill="#d9a05b", outline=OL)
    d.line([(14, 16), (18, 11), (22, 20), (26, 12), (30, 18)], fill="#a8743c", width=3)
    return im


def virus():
    im, d = canvas()
    for k in range(14):
        a = k * math.pi * 2 / 14
        x1, y1 = 16 + math.cos(a) * 10, 16 + math.sin(a) * 10
        x2, y2 = 16 + math.cos(a) * 15, 16 + math.sin(a) * 15
        d.line([(x1, y1), (x2, y2)], fill="#2a7a30", width=2)
        d.ellipse([x2 - 2, y2 - 2, x2 + 2, y2 + 2], fill="#e8442f")
    d.ellipse([7, 7, 25, 25], fill="#5cc24f", outline=OL)
    d.ellipse([10, 9, 18, 15], fill="#8fe07a")
    d.rectangle([11, 14, 14, 18], fill="#ffffff", outline=OL)
    d.rectangle([18, 14, 21, 18], fill="#ffffff", outline=OL)
    d.rectangle([12, 16, 13, 17], fill=OL)
    d.rectangle([19, 16, 20, 17], fill=OL)
    d.line([(12, 22), (20, 21)], fill=OL)
    return im


def board_cell():
    im, d = canvas(64, 32)
    box(d, 1, 2, 62, 26, "#1f4a3a")
    d.rectangle([1, 26, 62, 29], fill="#8a6a42", outline=OL)
    d.ellipse([10, 6, 44, 23], outline="#f2f2f2", width=2)
    d.ellipse([22, 11, 32, 19], outline="#f2f2f2", width=2)
    d.ellipse([47, 9, 57, 16], outline="#a7e0ff")
    d.line([(46, 20), (58, 20)], fill="#ffe14a")
    return im


def glow_green():
    im = Image.new("RGBA", (96, 96), (0, 0, 0, 0))
    px = im.load()
    for y in range(96):
        for x in range(96):
            dist = math.hypot(x - 47.5, y - 47.5) / 48.0
            if dist < 1:
                px[x, y] = (120, 255, 140, int(255 * (1 - dist) ** 2))
    return im


# ------------------------------------------------------- personaje y portada
def import_character():
    frames, boxes, flat = {}, [], []
    for d in ("down", "up", "left", "right"):
        sheet = _key_black(Image.open(os.path.join(SRC, d + ".png")))
        frames[d] = [sheet.crop((i * 64, 0, i * 64 + 64, 64)) for i in range(5)]
        for fr in frames[d]:
            b = fr.getbbox()
            if b:
                boxes.append(b)
            flat.append(fr)
    pal = _make_palette(flat)
    x0, y0 = min(b[0] for b in boxes), min(b[1] for b in boxes)
    x1, y1 = max(b[2] for b in boxes), max(b[3] for b in boxes)
    k = 42.0 / (y1 - y0)
    for d, lst in frames.items():
        for i, fr in enumerate(lst):
            clean = _remap(fr, pal).crop((x0, y0, x1, y1))
            small = clean.resize((max(1, round(clean.width * k)), max(1, round(clean.height * k))), Image.LANCZOS)
            save(_remap(small, pal), f"player_{d}_{i}")
    save(_remap(frames["down"][0], pal).crop((x0, y0, x1, y1)), "mascot_menu")


def make_logo():
    f = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 60)
    text = "BIOLOGÍA"
    W, H = 480, 104
    im = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    bb = d.textbbox((0, 0), text, font=f)
    x = (W - (bb[2] - bb[0])) // 2 - bb[0]
    y = 14
    for k in range(8, 0, -1):
        d.text((x, y + k), text, font=f, fill="#1f6b2a", stroke_width=3, stroke_fill="#10261a")
    d.text((x, y), text, font=f, fill="#8fe07a", stroke_width=3, stroke_fill="#10261a")
    mask = Image.new("L", (W, H), 0)
    ImageDraw.Draw(mask).text((x, y), text, font=f, fill=255)
    grad = Image.new("RGBA", (W, H))
    gp = grad.load()
    for yy in range(H):
        t = min(1.0, max(0.0, (yy - y) / 60.0))
        c = (int(235 - 150 * t), int(255 - 60 * t), int(150 - 70 * t), 255)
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
    fa, fb, fc, wl = up(load("floor_campo_a")), up(load("floor_campo_b")), up(load("floor_campo_c")), up(load("wall_campo"))
    for r in range(12):
        for c in range(20):
            im.paste(fa if (c + r) % 2 == 0 else fb, (c * 64, r * 64))
    for c in range(20):
        im.paste(wl, (c * 64, 0))
    for c in range(20):  # sendero de tierra
        im.paste(fc, (c * 64, 5 * 64))

    def put(name, cx, cy, s=2):
        sp = up(load(name), s)
        im.alpha_composite(sp, (cx - sp.width // 2, cy - sp.height // 2))

    put("tree", 90, 150)
    put("tree", 590, 160)
    put("plant", 330, 110)
    put("bench_lab", 440, 120)
    put("microscope", 420, 98)
    put("flask", 470, 98)
    put("soil_spot", 560, 300)
    put("mud", 90, 420)
    put("pond", 560, 600, 1)
    sh = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    sd = ImageDraw.Draw(sh)
    sd.ellipse([140, 522, 380, 568], fill=(0, 0, 0, 80))
    for i in range(3):
        cx = 100 + 160 * i
        sd.ellipse([cx - 44, 664, cx + 44, 686], fill=(0, 0, 0, 70))
    im.alpha_composite(sh)
    arr = np.array(im).astype(np.float32)
    yy, xx = np.mgrid[0:H, 0:W]
    light = np.clip(1.0 - np.sqrt((xx - 260) ** 2 + (yy - 390) ** 2) / 420.0, 0, 1) ** 2
    for ch, v in enumerate((255, 245, 190)):
        arr[..., ch] = arr[..., ch] + (v - arr[..., ch]) * light * 0.25
    vig = 1.0 - 0.55 * np.clip(np.sqrt(((xx - 380) / 760.0) ** 2 + ((yy - 360) / 520.0) ** 2), 0, 1) ** 2
    arr[..., :3] *= vig[..., None]
    save(Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA"), "bg_menu")


def flask(liquid="#6fd0ff"):
    im, d = canvas()
    shadow(d)
    d.polygon([(13, 5), (19, 5), (19, 13), (27, 27), (5, 27), (13, 13)], fill="#d6eef8", outline=OL)
    d.polygon([(11, 17), (21, 17), (27, 27), (5, 27)], fill=liquid)
    d.rectangle([13, 3, 19, 5], fill="#5b3b24", outline=OL)
    d.line([(14, 8), (14, 12)], fill="#fff")
    d.rectangle([12, 21, 19, 25], fill="#fff")
    return im


def main():
    for theme in THEMES:
        save(make_floor(theme, 0), f"floor_{theme}_a")
        save(make_floor(theme, 1), f"floor_{theme}_b")
        save(make_floor(theme, 2), f"floor_{theme}_c")
        save(make_wall(theme), f"wall_{theme}")
    save(person("down", 0, shirt="#f4f4f6", pants="#3a3f55", hair="#b9b9c4", hat_on=False, glasses=True, coat=True), "npc_prof")
    for fn, name in [(tree, "tree"), (auger, "auger"), (bag, "bag"), (soil_spot, "soil_spot"), (ph_kit, "ph_kit"),
                     (sieve, "sieve"), (soil_profile, "soil_profile"), (wasp, "wasp"), (mud, "mud"),
                     (vial, "vial"), (slide_glass, "slide"), (microscope, "microscope"), (pond, "pond"),
                     (germ, "germ"), (stain, "stain"), (org_nucleus, "org_nucleus"), (org_mito, "org_mito"),
                     (org_ribo, "org_ribo"), (org_chloro, "org_chloro"), (org_centriole, "org_centriole"),
                     (org_flag, "org_flag"), (virus, "virus"), (board_cell, "board_cell"), (glow_green, "glow_green"),
                     (locker, "locker"), (flask, "flask"), (plant, "plant"), (slot, "slot"), (glow, "glow"), (dot, "dot")]:
        save(fn(), name)
    save(bench("#dfe7ec", "#4b8da0"), "bench_lab")
    save(heart(True), "heart")
    save(heart(False), "heart_empty")
    save(check(True), "check_on")
    save(check(False), "check_off")
    save(star(True), "star_on")
    save(star(False), "star_off")
    import_character()
    make_logo()
    menu_background()
    print("Sprites generados:", len(os.listdir(OUT)))


if __name__ == "__main__":
    main()
