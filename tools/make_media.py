#!/usr/bin/env python3
"""Generates the textures used by Ondur's Shoals (TGA, 32-bit, power-of-two).

Every texture is drawn at 4x then downsampled for clean anti-aliasing.
Most are white so the addon can tint them with SetVertexColor().

Usage:  python3 tools/make_media.py
"""
import math
import os

from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(__file__), "..", "AnglersGuildForever", "Media")
SS = 4  # supersampling factor


def canvas(size):
    return Image.new("RGBA", (size * SS, size * SS), (0, 0, 0, 0))


def save(img, size, name):
    img = img.resize((size, size), Image.LANCZOS)
    path = os.path.join(OUT, name + ".tga")
    img.save(path)
    print("wrote", os.path.relpath(path))


def ring(size=64, thickness=5):
    """Coloured outline of the circle (tinted in game)."""
    img = canvas(size)
    d = ImageDraw.Draw(img)
    s = size * SS
    m = 2 * SS
    t = thickness * SS
    d.ellipse([m, m, s - m, s - m], fill=(255, 255, 255, 255))
    d.ellipse([m + t, m + t, s - m - t, s - m - t], fill=(0, 0, 0, 0))
    # soft inner fade just inside the ring ("dégradé")
    fade = Image.new("RGBA", img.size, (0, 0, 0, 0))
    fd = ImageDraw.Draw(fade)
    steps = 4 * SS
    for i in range(steps):
        a = int(110 * (1 - i / steps))
        r = m + t + i
        fd.ellipse([r, r, s - r, s - r], outline=(255, 255, 255, a), width=1)
    img = Image.alpha_composite(fade, img)
    save(img, size, "ring")


def ring_dashed(size=64, thickness=5, dashes=12):
    """Dashed outline: spot spotted from a distance (approximate position)."""
    img = canvas(size)
    d = ImageDraw.Draw(img)
    s = size * SS
    m = 2 * SS
    step = 360 / dashes
    for i in range(dashes):
        d.arc([m, m, s - m, s - m], start=i * step, end=i * step + step * 0.6,
              fill=(255, 255, 255, 255), width=thickness * SS)
    save(img, size, "ring_dashed")


def fill(size=64):
    """Translucent radial veil inside the circle (stronger near the edge)."""
    img = canvas(size)
    px = img.load()
    s = size * SS
    c = (s - 1) / 2
    rmax = c - 2 * SS
    for y in range(s):
        for x in range(s):
            r = math.hypot(x - c, y - c) / rmax
            if r <= 1:
                a = 0.25 + 0.75 * (r ** 2)  # 25% in the centre -> 100% at the edge
                px[x, y] = (255, 255, 255, int(255 * a))
    save(img, size, "fill")


def dot(size=32):
    """Small dot used when the map is zoomed out (continent view)."""
    img = canvas(size)
    d = ImageDraw.Draw(img)
    s = size * SS
    m = 2 * SS
    d.ellipse([m, m, s - m, s - m], fill=(20, 20, 20, 190))
    b = m + 3 * SS
    d.ellipse([b, b, s - b, s - b], fill=(255, 255, 255, 255))
    save(img, size, "dot")


def cross(size=64):
    img = canvas(size)
    d = ImageDraw.Draw(img)
    s = size * SS
    m = 14 * SS
    w = 7 * SS
    d.line([m, m, s - m, s - m], fill=(255, 255, 255, 255), width=w)
    d.line([m, s - m, s - m, m], fill=(255, 255, 255, 255), width=w)
    save(img, size, "cross")


def glyph_fish(size=32):
    img = canvas(size)
    d = ImageDraw.Draw(img)
    s = size * SS
    W = (255, 255, 255, 255)
    d.ellipse([3 * SS, 9 * SS, 23 * SS, 23 * SS], fill=W)                       # body
    d.polygon([(20 * SS, 16 * SS), (30 * SS, 8 * SS), (30 * SS, 24 * SS)], fill=W)  # tail
    d.ellipse([7 * SS, 13 * SS, 10 * SS, 16 * SS], fill=(0, 0, 0, 0))          # eye
    save(img, size, "glyph_fish")


def glyph_debris(size=32):
    img = canvas(size)
    d = ImageDraw.Draw(img)
    W = (255, 255, 255, 255)
    w = 3 * SS
    d.rectangle([5 * SS, 7 * SS, 27 * SS, 25 * SS], outline=W, width=w)
    d.line([5 * SS, 16 * SS, 27 * SS, 16 * SS], fill=W, width=w)
    d.line([7 * SS, 9 * SS, 25 * SS, 23 * SS], fill=W, width=w)
    save(img, size, "glyph_debris")


def glyph_other(size=32):
    img = canvas(size)
    d = ImageDraw.Draw(img)
    c = 16 * SS
    pts = []
    for i in range(8):
        ang = math.pi / 4 * i - math.pi / 2
        r = (14 if i % 2 == 0 else 5) * SS
        pts.append((c + r * math.cos(ang), c + r * math.sin(ang)))
    d.polygon(pts, fill=(255, 255, 255, 255))
    save(img, size, "glyph_other")


def glow(size=64):
    """Soft halo drawn behind the circles matching a search."""
    img = canvas(size)
    px = img.load()
    s = size * SS
    c = (s - 1) / 2
    for y in range(s):
        for x in range(s):
            r = math.hypot(x - c, y - c) / c
            if r <= 1:
                a = max(0.0, 1 - abs(r - 0.62) / 0.38)  # bright ring at ~60% radius, fading both ways
                px[x, y] = (255, 255, 255, int(255 * a ** 1.6))
    save(img, size, "glow")


def speaker(size=32, on=False):
    """Speaker icon for the "movie mode" button (waves when active)."""
    img = canvas(size)
    d = ImageDraw.Draw(img)
    W = (255, 255, 255, 255)
    d.rectangle([4 * SS, 12 * SS, 10 * SS, 20 * SS], fill=W)
    d.polygon([(10 * SS, 12 * SS), (17 * SS, 5 * SS), (17 * SS, 27 * SS), (10 * SS, 20 * SS)], fill=W)
    if on:
        for r in (6, 10):
            box = [17 * SS - r * SS, 16 * SS - r * SS, 17 * SS + r * SS, 16 * SS + r * SS]
            d.arc(box, start=-50, end=50, fill=W, width=2 * SS)
    else:
        d.line([21 * SS, 12 * SS, 29 * SS, 20 * SS], fill=W, width=2 * SS)
        d.line([21 * SS, 20 * SS, 29 * SS, 12 * SS], fill=W, width=2 * SS)
    save(img, size, "speaker_on" if on else "speaker_off")


def book(size=32):
    img = canvas(size)
    d = ImageDraw.Draw(img)
    W = (255, 255, 255, 255)
    w = 2 * SS
    d.polygon([(3 * SS, 8 * SS), (15 * SS, 10 * SS), (15 * SS, 27 * SS), (3 * SS, 25 * SS)], outline=W, width=w)
    d.polygon([(29 * SS, 8 * SS), (17 * SS, 10 * SS), (17 * SS, 27 * SS), (29 * SS, 25 * SS)], outline=W, width=w)
    for i in range(3):
        y = (14 + i * 4) * SS
        d.line([6 * SS, y, 12 * SS, y + SS], fill=W, width=SS)
        d.line([20 * SS, y + SS, 26 * SS, y], fill=W, width=SS)
    save(img, size, "book")


def reset(size=32):
    """Circular arrow: new session."""
    img = canvas(size)
    d = ImageDraw.Draw(img)
    W = (255, 255, 255, 255)
    d.arc([5 * SS, 5 * SS, 27 * SS, 27 * SS], start=60, end=360, fill=W, width=3 * SS)
    d.polygon([(27 * SS, 6 * SS), (27 * SS, 16 * SS), (18 * SS, 11 * SS)], fill=W)
    save(img, size, "reset")


def swap(size=32):
    """Two arrows: change the lure."""
    img = canvas(size)
    d = ImageDraw.Draw(img)
    W = (255, 255, 255, 255)
    d.line([5 * SS, 11 * SS, 24 * SS, 11 * SS], fill=W, width=3 * SS)
    d.polygon([(22 * SS, 5 * SS), (29 * SS, 11 * SS), (22 * SS, 17 * SS)], fill=W)
    d.line([8 * SS, 22 * SS, 27 * SS, 22 * SS], fill=W, width=3 * SS)
    d.polygon([(10 * SS, 16 * SS), (3 * SS, 22 * SS), (10 * SS, 28 * SS)], fill=W)
    save(img, size, "swap")


def magnifier(size=32):
    img = canvas(size)
    d = ImageDraw.Draw(img)
    W = (255, 255, 255, 255)
    d.ellipse([4 * SS, 4 * SS, 20 * SS, 20 * SS], outline=W, width=3 * SS)
    d.line([18 * SS, 18 * SS, 28 * SS, 28 * SS], fill=W, width=4 * SS)
    save(img, size, "magnifier")


def gear(size=32):
    img = canvas(size)
    d = ImageDraw.Draw(img)
    W = (255, 255, 255, 255)
    c = 16 * SS
    for i in range(8):
        a = math.pi / 4 * i
        x, y = c + 12 * SS * math.cos(a), c + 12 * SS * math.sin(a)
        d.ellipse([x - 3.2 * SS, y - 3.2 * SS, x + 3.2 * SS, y + 3.2 * SS], fill=W)
    d.ellipse([c - 10 * SS, c - 10 * SS, c + 10 * SS, c + 10 * SS], fill=W)
    d.ellipse([c - 4 * SS, c - 4 * SS, c + 4 * SS, c + 4 * SS], fill=(0, 0, 0, 0))
    save(img, size, "gear")


def plus(size=32):
    img = canvas(size)
    d = ImageDraw.Draw(img)
    W = (255, 255, 255, 255)
    d.rectangle([13 * SS, 4 * SS, 19 * SS, 28 * SS], fill=W)
    d.rectangle([4 * SS, 13 * SS, 28 * SS, 19 * SS], fill=W)
    save(img, size, "plus")


def logo(size=128):
    """Ondur's Shoals logo: a fish leaping from rippling water inside a gold ring."""
    s = size * SS
    c = s / 2
    img = canvas(size)
    # background: deep water radial gradient
    bg = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    px = bg.load()
    R = c - 4 * SS
    for y in range(s):
        for x in range(s):
            r = math.hypot(x - c, y - c)
            if r <= R:
                t = r / R
                vy = y / s
                col = (
                    int(14 + 20 * (1 - t)),
                    int(60 + 70 * (1 - t) - 30 * vy),
                    int(95 + 80 * (1 - t) - 30 * vy),
                    255,
                )
                px[x, y] = col
    img = Image.alpha_composite(img, bg)
    d = ImageDraw.Draw(img)
    # ripples (the "shoal" circles)
    for i, (rw, rh) in enumerate([(40, 12), (28, 8), (15, 4)]):
        a = 200 - i * 30
        box = [c - rw * SS, c + 24 * SS - rh * SS, c + rw * SS, c + 24 * SS + rh * SS]
        d.ellipse(box, outline=(120, 220, 200, a), width=3 * SS)
    # leaping fish (arched body)
    fish = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    fd = ImageDraw.Draw(fish)
    body = [c - 30 * SS, c - 34 * SS, c + 30 * SS, c - 4 * SS]
    fd.ellipse(body, fill=(245, 248, 250, 255))
    fd.polygon([(c + 24 * SS, c - 19 * SS), (c + 44 * SS, c - 34 * SS), (c + 42 * SS, c - 4 * SS)],
               fill=(245, 248, 250, 255))
    fd.polygon([(c - 6 * SS, c - 33 * SS), (c + 8 * SS, c - 46 * SS), (c + 12 * SS, c - 31 * SS)],
               fill=(225, 235, 240, 255))  # dorsal fin
    fd.ellipse([c - 22 * SS, c - 24 * SS, c - 15 * SS, c - 17 * SS], fill=(20, 50, 70, 255))  # eye
    fish = fish.rotate(18, center=(c, c - 18 * SS), resample=Image.BICUBIC)
    shadow = fish.split()[3].filter(ImageFilter.GaussianBlur(3 * SS))
    sh = Image.new("RGBA", (s, s), (0, 20, 30, 0))
    sh.putalpha(shadow.point(lambda v: int(v * 0.6)))
    img = Image.alpha_composite(img, sh)
    img = Image.alpha_composite(img, fish)
    d = ImageDraw.Draw(img)
    # gold ring border
    m = 4 * SS
    d.ellipse([m, m, s - m, s - m], outline=(212, 170, 70, 255), width=7 * SS)
    d.ellipse([m + 7 * SS, m + 7 * SS, s - m - 7 * SS, s - m - 7 * SS], outline=(120, 90, 30, 255), width=2 * SS)
    # green accent ring (the colour of a validated spot)
    d.ellipse([m - 1 * SS, m - 1 * SS, s - m + 1 * SS, s - m + 1 * SS], outline=(40, 25, 5, 255), width=2 * SS)
    save(img, size, "logo")


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    ring()
    ring_dashed()
    fill()
    dot()
    cross()
    glyph_fish()
    glyph_debris()
    glyph_other()
    glow()
    speaker(on=False)
    speaker(on=True)
    book()
    reset()
    swap()
    magnifier()
    gear()
    plus()
    # the logo is made by tools/make_logo.py (design A chosen by bgR)
