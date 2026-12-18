"""Contact sheet: python sheet.py <dir> [cols] [width] -> <dir>/_sheet.png (labels each tile)."""
import os, sys
from PIL import Image, ImageDraw
d = sys.argv[1]; cols = int(sys.argv[2]) if len(sys.argv) > 2 else 4; w = int(sys.argv[3]) if len(sys.argv) > 3 else 480
files = sorted(f for f in os.listdir(d) if f.endswith(".png") and not f.startswith("_"))
ims = [Image.open(os.path.join(d, f)).convert("RGB") for f in files]
h = int(w * ims[0].height / ims[0].width)
rows = (len(ims) + cols - 1) // cols
sheet = Image.new("RGB", (cols * w, rows * h), (10, 10, 12))
for i, (f, im) in enumerate(zip(files, ims)):
    t = im.resize((w, h), Image.LANCZOS)
    ImageDraw.Draw(t).text((6, h - 16), f[:-4], fill=(255, 220, 120))
    sheet.paste(t, ((i % cols) * w, (i // cols) * h))
sheet.save(os.path.join(d, "_sheet.png")); print("sheet", len(ims))
