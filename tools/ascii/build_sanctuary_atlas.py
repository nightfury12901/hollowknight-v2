"""Builds assets/ui/sanctuary_glyph_atlas.png: material glyph families for the Sanctuary ASCII pass.

Layout: 16 x 8 cells of 16 x 24 px (white glyph in alpha). Each family is 8 glyphs sorted from
empty to dense by measured ink coverage, two families per row. Row 6 holds the edge glyphs.
Family order must match FAMILY_* in assets/shaders/sanctuary_ascii.gdshader.
Usage: python tools/ascii/build_sanctuary_atlas.py
"""
from PIL import Image, ImageDraw, ImageFont
import os, sys

CW, CH = 16, 24
FAMILIES = [
    ("stone",    " .:-=+#%"),
    ("marble",   " .`-~=oO"),
    ("metal",    " ,:;!|H#"),
    ("wood",     " .-_~=:%"),
    ("ice",      " .'^/\\*X"),
    ("snow",     " .`',:*o"),
    ("foliage",  " ,.;v*%&"),
    ("water",    " .-~=swW"),
    ("magic",    " .'+*xX#"),
    ("corrupt",  " .;%&$8@"),
    ("emissive", " .:o*O0@"),
    ("figure",   " .:+xX#@"),
]
EDGES = "|-/\\_=+."
font = ImageFont.truetype("C:/Windows/Fonts/consolab.ttf", 22)

def glyph(ch):
    im = Image.new("L", (CW, CH), 0)
    d = ImageDraw.Draw(im)
    if ch != " ":
        bb = d.textbbox((0, 0), ch, font=font)
        w, h = bb[2] - bb[0], bb[3] - bb[1]
        d.text(((CW - w) / 2 - bb[0], (CH - h) / 2 - bb[1]), ch, fill=255, font=font)
    return im

def coverage(im):
    return sum(im.getdata()) / (CW * CH * 255.0)

atlas = Image.new("RGBA", (16 * CW, 8 * CH), (255, 255, 255, 0))
report = []
for f, (name, chars) in enumerate(FAMILIES):
    gl = [(c, glyph(c)) for c in chars]
    gl = [gl[0]] + sorted(gl[1:], key=lambda g: coverage(g[1]))
    report.append(name + ": " + "".join(c for c, _ in gl))
    for i, (c, im) in enumerate(gl):
        idx = f * 8 + i
        x, y = (idx % 16) * CW, (idx // 16) * CH
        a = Image.new("RGBA", (CW, CH), (255, 255, 255, 0))
        a.putalpha(im)
        atlas.alpha_composite(a, (x, y))
for i, c in enumerate(EDGES):
    idx = 96 + i
    a = Image.new("RGBA", (CW, CH), (255, 255, 255, 0))
    a.putalpha(glyph(c))
    atlas.alpha_composite(a, ((idx % 16) * CW, (idx // 16) * CH))
out = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "ui", "sanctuary_glyph_atlas.png")
atlas.save(out)
print("\n".join(report))
print("saved", os.path.abspath(out))
