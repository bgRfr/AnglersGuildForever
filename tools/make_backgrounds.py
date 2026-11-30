#!/usr/bin/env python3
"""Background pictures of the windows (journal, options, search) from bgR's pictures in art/backgrounds.

Each picture is darkened (the texts stay readable over it) and stored as a 512x512 TGA: the game shows it
with its real proportions (Look.BG_ASPECT), cropped to each window. Black and white is made by the game.
Usage:  python3 tools/make_backgrounds.py
"""
import glob, os
from PIL import Image, ImageEnhance

ROOT = os.path.join(os.path.dirname(__file__), "..")
OUT = os.path.join(ROOT, "AnglersGuildForever", "Media")
files = sorted(glob.glob(os.path.join(ROOT, "art", "backgrounds", "*.webp")))
for n, f in enumerate(files, 1):
    img = Image.open(f).convert("RGB")
    aspect = img.width / img.height
    img = ImageEnhance.Brightness(img).enhance(0.40)
    img = ImageEnhance.Color(img).enhance(0.85)
    img = img.resize((512, 512), Image.LANCZOS).convert("RGBA")
    img.save(os.path.join(OUT, "bg_pic%d.tga" % n))
    print("bg_pic%d" % n, os.path.basename(f), "aspect %.3f" % aspect)
