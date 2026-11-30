#!/usr/bin/env python3
"""Welcome picture of the tutorial (Media/tuto_0.tga): bgR's angler on the pier, with the motto
"Where calm meets the catch." in an old-style letter (IM FELL English, SIL Open Font License)."""
import os
from PIL import Image, ImageDraw, ImageFont, ImageFilter

ROOT = os.path.join(os.path.dirname(__file__), "..")
im = Image.open(os.path.join(ROOT, "art", "backgrounds", "human_pier.webp")).convert("RGB")
W, H = im.size
c = im.crop((0, 130, W, 130 + W // 2)).resize((1024, 512), Image.LANCZOS).convert("RGBA")
font = ImageFont.truetype(os.path.join(ROOT, "art", "IMFellEnglish-Italic.ttf"), 46)
text = "Where calm meets the catch."
tw = ImageDraw.Draw(c).textlength(text, font=font)
x, y = 1024 - tw - 26, 250
glow = Image.new("RGBA", c.size, (0, 0, 0, 0))
gd = ImageDraw.Draw(glow)
for dx, dy in ((0, 0), (2, 3), (-2, 2), (3, -1)):
    gd.text((x + dx, y + dy), text, font=font, fill=(25, 12, 0, 255))
glow = glow.filter(ImageFilter.GaussianBlur(7))
c = Image.alpha_composite(Image.alpha_composite(c, glow), glow)
ImageDraw.Draw(c).text((x, y), text, font=font, fill=(255, 238, 196, 255))
c = c.resize((512, 256), Image.LANCZOS)
c.convert("RGB").save(os.path.join(ROOT, "AnglersGuildForever", "Media", "tuto_0.tga"))
c.save(os.path.join(ROOT, "docs", "tuto0_preview.png"))
print("tuto_0 written")
