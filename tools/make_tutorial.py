#!/usr/bin/env python3
"""Builds the pictures of the tutorial (Media/tuto_*.tga) from in-game screenshots by bgR.

Each crop is fitted into a 512x256 picture over a blurred, darkened copy of itself.
Usage:  python3 tools/make_tutorial.py <folder with the screenshots>
"""
import os
import sys

from PIL import Image, ImageEnhance, ImageFilter

SRC = sys.argv[1] if len(sys.argv) > 1 else "."
OUT = os.path.join(os.path.dirname(__file__), "..", "AnglersGuildForever", "Media")

# name: (screenshot, crop box) -- crops avoid the "screenshot saved" message
PAGES = {
    "tuto_1": ("88.webp", (40, 30, 630, 325)),     # Eastern Kingdoms full of circles
    "tuto_2": ("80.png", (0, 20, 638, 339)),      # Swamp of Sorrows: coloured circles
    "tuto_3": ("tuto3_clean.png", (190, 330, 857, 690)),  # player fishing, the bobber and the panel (zoomed)
    "tuto_4": ("86.png", (170, 55, 805, 228)),    # fishing journal
    "tuto_5": ("tuto_market.webp", (175, 255, 790, 452)),  # market calculation: loot, prices, total, per hour
}
SHEET = ("87.png", (0, 0, 467, 482))              # spot sheet, small picture of page 2


def fit(img, w, h):
    """img fitted in w x h, over a blurred darkened fill."""
    bg = img.resize((w, h), Image.LANCZOS).filter(ImageFilter.GaussianBlur(14))
    bg = ImageEnhance.Brightness(bg).enhance(0.45)
    scale = min(w / img.width, h / img.height)
    fg = img.resize((round(img.width * scale), round(img.height * scale)), Image.LANCZOS)
    bg.paste(fg, ((w - fg.width) // 2, (h - fg.height) // 2))
    return bg


ART = os.path.join(os.path.dirname(__file__), "..", "art")


def main():
    for name, (file, box) in PAGES.items():
        path = os.path.join(ART, file) if os.path.exists(os.path.join(ART, file)) else os.path.join(SRC, file)
        img = Image.open(path).convert("RGB").crop(box)
        fit(img, 512, 256).save(os.path.join(OUT, name + ".tga"))
        print("wrote", name)
    file, box = SHEET
    img = Image.open(os.path.join(SRC, file)).convert("RGB").crop(box)
    fit(img, 256, 256).save(os.path.join(OUT, "tuto_sheet.tga"))
    print("wrote tuto_sheet")


if __name__ == "__main__":
    main()
