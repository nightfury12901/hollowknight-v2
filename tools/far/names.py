"""The names cut into Sorn's floor and into the memorial wall: names.png (rings about the island) and wall.png (columns). White = cut."""
import math, random, sys
from PIL import Image, ImageDraw, ImageFont
random.seed(4011); F = lambda n: ImageFont.truetype(sys.argv[1], n) if len(sys.argv) > 1 else ImageFont.load_default(n)      # Pillow's own free face
A = "Ada Bern Cass Dorr Edda Finn Gerd Hale Ina Jory Kell Lise Marn Nils Orla Perr Quill Runo Sile Tove Una Vren Wyn Ysa Anders Birgit Colm Dagny Emric Freya Garrick Hild Ivo Jarl Katla Leif Maren Nessa Osric Petra Ragna Sten Thora Ulf Vida Wilmar Yrsa Mother Little Old".split()
B = "Ashby Barrow Cairn Dunmere Eld Farrow Greave Harrow Ismay Jessop Kiln Lowe Marsh Nettle Orchard Pike Quarry Rusk Sorn Tarn Under Vale Weir Yarrow Collier Potter Weaver Miller Smith Cooper Bellows Carter Hearth Stair".split()
name = lambda: random.choice(A) + " " + random.choice(B) + (", " + str(random.choice([2, 4, 6, 7, 9, 11, 15, 19, 23, 28, 31, 36, 40, 44, 52, 60, 67, 71, 80])) if random.random() < .7 else "")
N = 2048; im = Image.new("L", (N, N), 0); c = N / 2
f = F(30)
r = 150
while r < c - 30:
    a = random.random() * math.tau; end = a + math.tau * .985
    while a < end:
        t = name(); w = f.getlength(t); s = Image.new("L", (int(w) + 8, 44), 0); ImageDraw.Draw(s).text((4, 4), t, font=f, fill=random.randint(150, 255))
        m = a + (w / 2) / r
        if m + (w / 2) / r > end: break
        s = s.rotate(-math.degrees(m) - 90, expand=True, resample=Image.BICUBIC); x, y = c + math.cos(m) * r, c + math.sin(m) * r; im.paste(255, (int(x - s.width / 2), int(y - s.height / 2)), s); a += (w + 26) / r
    r += 41
im.save("assets/environments/ashen/names.png")
W = Image.new("L", (2048, 1024), 0); d = ImageDraw.Draw(W); f2 = F(26)
for i in range(7):
    y = 24
    while y < 980: d.text((30 + i * 288, y), name(), font=f2, fill=random.randint(140, 255)); y += 35
W.save("assets/environments/ashen/wall.png")
