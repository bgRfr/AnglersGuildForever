"""Ondur's Shoals logo (choice "A"): a white fish biting a golden hook, teal round badge.
Usage: python3 tools/make_logo.py"""
import math
from PIL import Image, ImageDraw, ImageFilter
S = 512

def radial(size, inner, outer, center=None, radius=None):
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    px = img.load()
    c = center or (size / 2, size / 2)
    R = radius or size / 2
    for y in range(size):
        for x in range(size):
            r = math.hypot(x - c[0], y - c[1]) / R
            if r <= 1:
                t = r
                px[x, y] = tuple(int(inner[i] * (1 - t) + outer[i] * t) for i in range(3)) + (255,)
    return img

def fish(d, cx, cy, L, H, col, angle=0, eye=(20, 40, 60)):
    """fish body + tail as a polygon, rotated"""
    pts_body = []
    for i in range(60):
        a = 2 * math.pi * i / 60
        pts_body.append((L / 2 * math.cos(a), H / 2 * math.sin(a) * (0.85 + 0.15 * math.cos(a))))
    tail = [(L * 0.38, 0), (L * 0.72, -H * 0.55), (L * 0.62, 0), (L * 0.72, H * 0.55)]
    fin = [(-L * 0.05, -H * 0.42), (L * 0.12, -H * 0.78), (L * 0.2, -H * 0.38)]
    ca, sa = math.cos(angle), math.sin(angle)
    rot = lambda p: (cx + p[0] * ca - p[1] * sa, cy + p[0] * sa + p[1] * ca)
    d.polygon([rot(p) for p in tail], fill=col)
    d.polygon([rot(p) for p in fin], fill=col)
    d.polygon([rot(p) for p in pts_body], fill=col)
    ex, ey = rot((-L * 0.3, -H * 0.08))
    r = H * 0.09
    d.ellipse([ex - r, ey - r, ex + r, ey + r], fill=eye)

def hook(d, x, top, bottom, r, col, w):
    """fishing hook: shank, bend, barb point, eye"""
    d.line([x, top, x, bottom - r], fill=col, width=w)
    d.arc([x - 2 * r, bottom - 2 * r, x, bottom], start=0, end=200, fill=col, width=w)
    # point going up on the left
    px, py = x - 2 * r + w * 0.1, bottom - r - r * 0.35
    d.polygon([(px - w * 0.6, py), (px + w * 0.9, py), (px - w * 0.2, py - r * 0.75)], fill=col)
    d.ellipse([x - w * 1.2, top - w * 2.2, x + w * 1.2, top + w * 0.2], outline=col, width=int(w * 0.6))

def ring(img, col_out, col_in, w):
    d = ImageDraw.Draw(img)
    m = 10
    d.ellipse([m, m, S - m, S - m], outline=col_out, width=w)
    d.ellipse([m + w, m + w, S - m - w, S - m - w], outline=col_in, width=6)

def save(img, name):
    return img.resize((128, 128), Image.LANCZOS)

# A: round teal badge, white fish biting a golden hook on a line
A = radial(S, (40, 150, 170), (8, 45, 70), radius=S / 2 - 12)
d = ImageDraw.Draw(A)
d.line([300, 20, 300, 150], fill=(230, 230, 230, 255), width=6)
hook(d, 300, 150, 300, 44, (235, 190, 70, 255), 16)
fish(d, 200, 330, 250, 120, (240, 246, 250, 255), angle=-0.35)
for i, (rw, rh) in enumerate([(150, 26), (100, 16)]):
    d.ellipse([256 - rw, 420 - rh, 256 + rw, 420 + rh], outline=(140, 230, 215, 170 - i * 40), width=8)
ring(A, (215, 172, 70, 255), (110, 80, 25, 255), 22)
a = save(A, "A")

import os
root = os.path.join(os.path.dirname(__file__), "..")
a.save(os.path.join(root, "AnglersGuildForever", "Media", "logo.tga"))
a.save(os.path.join(root, "docs", "logo.png"))
# project picture for CurseForge (400 x 400) and GitHub
A.resize((400, 400), Image.LANCZOS).save(os.path.join(root, "release", "avatar_400.png"))
print("logo A written")
