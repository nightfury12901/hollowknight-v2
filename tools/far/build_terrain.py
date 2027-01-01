"""The land of the two far regions, one authored 1 m height map each.

  python tools/far/build_terrain.py ashen|drowned|frost|depths [preview.png]

Local axes: +X east, +Z south (the way Kael walks in), Y up. Godot adds the region's own z (far_terrain.gd).
Writes assets/environments/<region>/height.png (R,G = 16-bit height, B = paving) and mask.png
(ashen: R heat, G soot, B walkable; drowned: R silt, G weed, B walkable).
"""
import os
import sys

import numpy as np
from scipy import ndimage
from PIL import Image

WHO = sys.argv[1]
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "environments", WHO)
X0, X1, Z0, Z1 = -200, 200, 0, 520
LOW, SPAN = -40.0, 280.0
X, Z = np.meshgrid(np.arange(X0, X1 + 1, dtype=float), np.arange(Z0, Z1 + 1, dtype=float))
TAB = np.random.RandomState({"ashen": 91, "drowned": 57, "frost": 23, "depths": 71}[WHO]).rand(256, 256)


def vn(x, z, size, seed=0):
    x, z = x / size + seed * 17.3 + 400, z / size + seed * 9.7 + 400
    i, j = np.floor(x).astype(int), np.floor(z).astype(int)
    f, g = x - i, z - j
    f, g = f * f * f * (f * (f * 6 - 15) + 10), g * g * g * (g * (g * 6 - 15) + 10)
    a = lambda p, q: TAB[(i + p) & 255, (j + q) & 255]
    return (a(0, 0) * (1 - f) + a(1, 0) * f) * (1 - g) + (a(0, 1) * (1 - f) + a(1, 1) * f) * g


def fbm(x, z, size, seed=0, octs=5):
    s, a, t = 0, 1.0, 0
    for k in range(octs):
        s, t, a = s + a * vn(x, z, size / 2.03 ** k, seed + k), t + a, a * .5
    return s / t


def ridged(x, z, size, seed=0, octs=5):
    s, a, t, w = 0, 1.0, 0, 1.0
    for k in range(octs):
        n = (1 - np.abs(vn(x, z, size / 2.1 ** k, seed + k) * 2 - 1)) ** 2
        s, t = s + a * n * w, t + a
        w, a = np.clip(n * 1.6, 0, 1), a * .5
    return s / t


def ss(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def poly(pts):
    d, inside = np.full(X.shape, 1e9), np.zeros(X.shape, bool)
    for (ax, az), (bx, bz) in zip(pts, pts[1:] + pts[:1]):
        ex, ez = bx - ax, bz - az
        t = np.clip(((X - ax) * ex + (Z - az) * ez) / (ex * ex + ez * ez), 0, 1)
        d = np.minimum(d, np.hypot(X - ax - ex * t, Z - az - ez * t))
        inside ^= ((az > Z) != (bz > Z)) & (X < ax + (Z - az) * ex / np.where(ez == 0, 1e-9, ez))
    return np.where(inside, -d, d)


def box(x0, z0, x1, z1):
    return poly([(x0, z0), (x1, z0), (x1, z1), (x0, z1)])


def disc(cx, cz, r):
    return np.hypot(X - cx, Z - cz) - r


def line(pts):
    d, h = np.full(X.shape, 1e9), np.zeros(X.shape)
    for (ax, az, ay), (bx, bz, by) in zip(pts, pts[1:]):
        ex, ez = bx - ax, bz - az
        t = np.clip(((X - ax) * ex + (Z - az) * ez) / (ex * ex + ez * ez), 0, 1)
        q = np.hypot(X - ax - ex * t, Z - az - ez * t)
        h = np.where(q < d, ay + (by - ay) * t, h)
        d = np.minimum(d, q)
    return d, h


if WHO == "ashen":
    BED = -4.0                       # under the lava, whose skin lies at y = 2
    SHELVES = {                      # name: (distance, height, roughness)
        "arrive": (poly([(-14, 2), (14, 2), (20, 26), (-18, 28)]), 34, .3),
        "farm": (poly([(-58, 34), (-22, 26), (-10, 46), (-20, 70), (-56, 68)]), 32, .7),
        "wagons": (poly([(-4, 62), (34, 56), (44, 84), (20, 100), (-8, 92)]), 30, .6),
        "outlook": (poly([(-22, 100), (26, 98), (30, 122), (-24, 124)]), 30, .25),
        "town": (poly([(-72, 146), (-18, 138), (24, 146), (26, 216), (-20, 224), (-74, 214)]), 20, .08),
        "east_bank": (poly([(62, 160), (102, 158), (108, 206), (64, 204)]), 20, .3),
        "step": (poly([(66, 228), (98, 222), (104, 250), (72, 254)]), 25, .3),
        "harrow": (poly([(-134, 200), (-98, 196), (-90, 232), (-128, 238)]), 27, .4),
        "anvil_1": (box(100, 262, 164, 294), 31, .04),
        "anvil_2": (box(100, 294, 164, 322), 37, .04),
        "anvil_3": (box(100, 322, 164, 352), 43, .04),
        "fallen": (poly([(-142, 268), (-84, 268), (-80, 340), (-146, 340)]), 40, .1),
        "bridgehead": (box(-14, 234, 14, 262), 26, .08),
        "court": (box(-34, 344, 34, 400), 30, .04),
        "hall": (box(-26, 400, 26, 444), 36, .02),
        "arena": (disc(0, 472, 30), 22, .02),
    }
    WAYS = [(4.0, [(0, 24, 34), (-12, 48, 32), (4, 66, 30.5), (12, 78, 30)]), (4.0, [(12, 90, 30), (4, 108, 30)]),
            (4.2, [(6, 120, 30), (18, 132, 26), (2, 146, 20)]), (3.6, [(70, 200, 20), (84, 230, 25)]), (3.6, [(90, 246, 25), (108, 262, 31)]),
            (3.4, [(-70, 206, 20), (-100, 214, 27)]), (3.4, [(-112, 234, 27), (-112, 268, 40)]), (4.0, [(0, 218, 20), (0, 238, 26)])]
    PEAKS = [(-70, 6, 96, 60), (70, 14, 88, 50), (-130, 60, 120, 70), (112, 78, 110, 58), (-150, 140, 104, 58), (160, 150, 118, 56), (186, 250, 150, 56), (196, 330, 170, 62), (-186, 260, 130, 50),
             (-190, 350, 150, 60), (150, 430, 206, 92), (-140, 440, 160, 78), (70, 512, 120, 46), (-64, 516, 112, 46), (-60, 112, 58, 24), (66, 116, 60, 24)]
    NEEDLES = [(44, 238, 30, 5), (-44, 262, 34, 6), (40, 300, 40, 6), (-46, 312, 30, 5), (58, 330, 46, 7), (-58, 372, 52, 8), (56, 392, 48, 7), (36, 262, 22, 4), (-30, 296, 24, 4), (52, 140, 34, 5), (-62, 420, 58, 8), (60, 440, 62, 9)]
    ROADS = [[(0, 6), (0, 24), (-12, 48), (4, 66), (12, 84), (4, 108), (6, 120), (18, 132), (2, 146), (0, 180), (0, 260)], [(0, 180), (28, 180)], [(64, 180), (70, 199), (84, 230), (108, 262)], [(-20, 190), (-70, 206), (-112, 220), (-112, 300)]]
    PAVED = ("town", "anvil_1", "anvil_2", "anvil_3", "fallen", "bridgehead", "court", "hall", "arena")
    SEEDS = [(0, 12), (-36, 50), (12, 84), (0, 112), (-10, 190), (80, 180), (84, 238), (-112, 216), (120, 280), (120, 310), (120, 340), (-112, 300), (0, 250), (0, 380), (0, 420), (0, 470)]
    SLOPE, BENCH = 4.6, 8.0
elif WHO == "frost":
    BED = 6.0                        # the gorges; the lake's ice lies at y = 20
    SHELVES = {
        "arrive": (poly([(-12, 0), (12, 0), (16, 22), (-14, 26)]), 62, .5),
        "ledge": (poly([(-34, 40), (-8, 34), (2, 50), (-10, 62), (-32, 60)]), 57, .5),
        "ward": (poly([(-6, 62), (20, 60), (24, 82), (-4, 86)]), 50, .4),
        "sunna": (disc(-58, 92, 17), 45, .4),
        "head_n": (poly([(-24, 92), (12, 94), (12, 108), (-20, 108)]), 42, .25),
        "head_s": (poly([(-20, 140), (12, 140), (18, 154), (-22, 154)]), 36, .3),
        "lake": (poly([(-96, 172), (-40, 160), (40, 162), (96, 176), (108, 214), (70, 246), (18, 238), (-30, 240), (-86, 244), (-108, 212)]), 20, 0),
        "village": (poly([(-104, 176), (-70, 166), (-60, 190), (-76, 206), (-102, 204)]), 23.5, .5),
        "field": (poly([(44, 172), (84, 180), (88, 204), (60, 208), (42, 192)]), 22.4, .6),
        "isle": (disc(4, 200, 9), 22.6, .5),
        "cave": (poly([(-128, 226), (-96, 224), (-94, 250), (-126, 254)]), 19, .15),
        "sanctum": (disc(-122, 304, 33), 4, .0),
        "spires": (disc(128, 268, 33), 46, .05),
        "city_1": (box(-60, 262, 60, 300), 34, .05), "city_2": (box(-64, 304, 64, 338), 44, .05), "city_3": (box(-60, 342, 60, 376), 54, .05),
        "court": (box(-30, 398, 30, 424), 72, .03), "hall": (box(-22, 424, 22, 462), 72, .0), "arena": (disc(0, 484, 29), 72, .0),
        "edge": (disc(150, 424, 33), 40, .0),
        "wrong": (poly([(-184, 372), (-134, 372), (-130, 506), (-188, 506)]), 50, .7),
    }
    WAYS = [(4.0, [(0, 18, 62), (-14, 32, 59), (-18, 46, 57)]), (4.0, [(-6, 54, 57), (6, 64, 51)]), (3.6, [(4, 82, 50), (-6, 98, 42)]), (3.6, [(-44, 92, 45), (-18, 98, 42)]),
            (4.4, [(-2, 152, 36), (10, 160, 28), (4, 172, 20.2)]), (4.4, [(0, 234, 20.1), (0, 264, 34)]), (3.8, [(82, 210, 20.4), (100, 226, 32), (112, 244, 46)]),
            (4.0, [(-94, 224, 20.1), (-108, 232, 19)]), (4.4, [(-112, 250, 19), (-120, 262, 13), (-122, 276, 4)]),
            (4.6, [(0, 298, 34), (0, 306, 44)]), (4.6, [(-40, 298, 34), (-40, 306, 44)]), (4.6, [(0, 336, 44), (0, 344, 54)]), (4.6, [(40, 336, 44), (40, 344, 54)]), (9.0, [(0, 374, 54), (0, 400, 72)]),
            (3.4, [(26, 484, 72), (58, 482, 66), (92, 464, 54), (124, 440, 41)]), (3.4, [(150, 394, 40), (150, 360, 44), (136, 330, 48), (130, 298, 46)])]
    PEAKS = [(-66, 14, 128, 52), (64, 18, 120, 50), (-128, 60, 150, 66), (118, 84, 138, 58), (-190, 150, 150, 60), (196, 170, 156, 62), (-176, 254, 140, 52), (-122, 304, 96, 66), (190, 310, 150, 50), (62, 122, 84, 34),
             (0, 452, 74, 84), (0, 300, 34, 78), (-98, 420, 150, 58), (72, 416, 60, 34), (196, 440, 74, 34), (100, 512, 130, 50), (-60, 512, 120, 44), (196, 508, 120, 44)]
    NEEDLES = [(40, 110, 62, 7), (-42, 122, 58, 7), (30, 132, 50, 6), (-104, 160, 46, 6), (106, 190, 48, 6), (92, 240, 60, 8), (166, 246, 70, 8), (150, 306, 72, 7), (98, 296, 62, 7), (-80, 258, 50, 7), (74, 330, 58, 7), (-78, 336, 66, 8)]
    ROADS = [[(0, 6), (0, 18), (-14, 32), (-18, 46), (-6, 54), (6, 64), (4, 82), (-6, 98), (-4, 106)], [(-4, 142), (10, 160), (4, 172)], [(0, 238), (0, 372)], [(100, 226), (112, 244)]]
    PAVED = ("head_n", "head_s", "spires", "city_1", "city_2", "city_3", "court", "hall", "arena")
    SEEDS = [(0, 12), (-20, 50), (8, 72), (-58, 92), (0, 100), (0, 148), (0, 184), (-84, 186), (64, 192), (-110, 240), (-122, 304), (128, 268), (0, 280), (0, 320), (0, 360), (0, 410), (0, 440), (0, 484), (150, 424), (-158, 440), (150, 370)]
    SLOPE, BENCH = 4.4, 9.0
elif WHO == "depths":
    BED = -36.0                      # still water at y = -18. The ledge, the quay side and the light line up with docs/briefs/ref_b.jpg, panel VII
    SHELVES = {
        "stair": (box(-7, 0, 7, 20), 46, .04), "nursery": (disc(34, 44, 11), 40, .3), "ledge": (poly([(50, 84), (30, 76), (13, 77), (13, 84), (17.5, 90), (17.5, 104), (28, 109), (48, 108)]), 24, .12),
        "mine": (poly([(122, 96), (78, 92), (74, 146), (118, 150)]), 14, .25),
        "quay": (poly([(58, 158), (30, 154), (26, 180), (56, 184)]), 6, .1),
        "city_e": (box(34, 196, 90, 256), 8, .05), "city_w": (box(-112, 196, -60, 262), 8, .05),
        "archive": (box(-84, 288, -34, 346), 28, .02), "walk": (poly([(34, 286), (92, 284), (104, 356), (40, 362)]), 24, .2),
        "root": (disc(0, 330, 30), 20, .02), "hall": (box(-16, 380, 16, 424), 32, .0), "throne": (disc(0, 462, 33), 32, .0),
        "rings": (disc(-136, 150, 12), 40, .2), "rock_r": (disc(-19, 204, 7), 17, .5), "rock_l": (disc(21, 218, 6), 13, .5),
    }
    WAYS = [(4.2, [(0, 18, 46), (10, 30, 43), (24, 40, 40)]), (3.6, [(36, 54, 40), (46, 68, 31), (40, 84, 24)]), (3.6, [(46, 100, 24), (64, 112, 18), (80, 118, 14)]), (3.8, [(80, 140, 14), (66, 160, 9), (54, 168, 6)]),
            (4.6, [(42, 180, 6), (46, 198, 8)]), (4.4, [(-96, 258, 8), (-104, 280, 18), (-82, 302, 28)]), (4.4, [(79, 252, 8), (79, 274, 9), (92, 290, 17), (84, 306, 24)]),
            (4.4, [(-40, 322, 28), (-20, 330, 20)]), (4.4, [(44, 330, 24), (24, 330, 20)]), (4.8, [(0, 356, 20), (0, 382, 32)]), (4.8, [(0, 420, 32), (0, 434, 32)]), (3.4, [(-84, 214, 8), (-110, 188, 24), (-130, 160, 40)])]
    PEAKS = [(70, 10, 110, 48), (-66, 14, 110, 52), (140, 44, 90, 48), (190, 110, 110, 50), (190, 220, 90, 46), (180, 330, 90, 50), (-128, 60, 84, 42), (-194, 110, 110, 48), (-198, 230, 90, 46), (-186, 340, 90, 50), (130, 430, 80, 56),
             (-130, 440, 80, 56), (0, 520, 60, 40), (-46, 100, 17, 15), (70, 516, 70, 44), (-80, 516, 70, 44)]
    NEEDLES = [(96, 76, 42, 8), (70, 70, 46, 7), (-30, 60, 36, 8), (62, 142, 25, 6), (-100, 116, 36, 8), (-24, 142, 5, 4), (-30, 170, 9, 5), (104, 180, 14, 7), (-122, 250, 24, 7), (112, 270, 26, 8), (-8, 150, 7, 4), (14, 180, 6, 4), (-36, 232, 12, 5)]
    ROADS = [[(0, 2), (0, 18), (24, 40)], [(37, 84), (32, 100)], [(42, 180), (46, 198), (46, 240), (36, 250), (0, 270), (-62, 250), (-86, 230), (-96, 258)], [(79, 200), (79, 274)], [(0, 356), (0, 462)]]
    PAVED = ("stair", "quay", "city_w", "city_e", "archive", "root", "hall", "throne")
    SEEDS = [(0, 10), (34, 44), (30, 84), (96, 120), (42, 170), (58, 230), (-86, 230), (-58, 310), (66, 320), (0, 330), (0, 400), (0, 462), (-136, 150)]
    SLOPE, BENCH = 4.2, 9.0
else:
    BED = -9.0                       # the sea lies at y = 12 at the high tide
    SHELVES = {
        "coast": (poly([(-26, 0), (28, 0), (34, 22), (12, 36), (-16, 36), (-30, 20)]), 24, .6),
        "fore": (box(-22, 48, 22, 64), 13.2, .06),
        "gate_well": (box(-20, 66, 20, 106), 3.5, .1),
        "town": (poly([(-64, 112), (64, 112), (70, 196), (-70, 196)]), 11.7, .03),
        "cath": (poly([(-168, 176), (-92, 176), (-92, 262), (-168, 262)]), 13.2, .04),
        "garden": (disc(124, 224, 46), 1.0, 1.6),
        "garden_n": (disc(82, 200, 9), 13.0, .2), "garden_i": (disc(124, 224, 11), 13.4, .2), "garden_s": (disc(118, 268, 10), 13.0, .2),
        "yard": (box(-46, 246, 46, 296), 13.0, .04),
        "fore_p": (box(-20, 316, 20, 344), 14.4, .04),
        "palace": (box(-36, 344, 36, 404), 14.4, .02),
        "arena": (disc(0, 432, 30), 13.6, .0),
        "beach": (poly([(-22, 474), (24, 472), (40, 500), (-34, 504)]), 12.6, .5),
    }
    WAYS = [(4.0, [(0, 30, 24), (0, 50, 13.2)]), (6.0, [(0, 458, 13.55), (0, 480, 12.65)]), (4.0, [(0, 194, 11.7), (0, 248, 13.0)]), (3.6, [(-66, 178, 11.7), (-94, 190, 13.2)]), (3.6, [(66, 180, 11.7), (78, 196, 13.0)]),
            (3.6, [(108, 268, 13.0), (44, 272, 13.0)]), (4.2, [(0, 294, 13.0), (0, 318, 14.4)]), (4.0, [(0, 460, 13.4), (0, 476, 12.7)])]
    PEAKS = [(-70, 4, 70, 46), (76, 6, 76, 48), (-140, 30, 60, 46), (150, 24, 64, 50), (-190, 110, 40, 30), (196, 120, 44, 30), (-120, 506, 46, 40), (130, 506, 52, 44)]
    NEEDLES = [(-60, 70, 22, 5), (52, 84, 26, 5), (-96, 120, 18, 5), (96, 130, 20, 5), (60, 330, 24, 6), (-70, 320, 26, 7), (74, 400, 22, 6), (-78, 430, 26, 7), (176, 300, 30, 8), (-180, 330, 34, 8), (44, 96, 18, 3)]
    ROADS = [[(0, 6), (0, 30), (0, 62)], [(0, 106), (0, 330)], [(-66, 178), (-120, 200)], [(66, 180), (78, 196)], [(108, 268), (44, 272)]]
    PAVED = ("fore", "gate_well", "town", "cath", "yard", "fore_p", "palace", "arena")
    SEEDS = [(0, 12), (0, 56), (0, 150), (-120, 200), (0, 270), (0, 330), (0, 380), (0, 432), (0, 486), (82, 200), (124, 224), (118, 268), (0, 86), (-34, 130), (34, 130), (0, 152), (-130, 220)]
    SLOPE, BENCH = 3.4, 7.0

warp = (fbm(X, Z, 26, 3) - .5) * 9 + (fbm(X, Z, 8, 9) - .5) * 3.4 + (ridged(X, Z, 14, 21, 3) - .4) * 2.4


def face(d, slope=SLOPE, bench=BENCH, lift=0.0):
    q = np.maximum(d, 0) * slope
    k = q / bench + (fbm(X, Z, 40, 31) - .5) * 2.2 + lift
    f = k - np.floor(k)
    return np.maximum(q + (ss(.0, .62, f) - f) * bench * .55 * ss(0, 6, q), 0)


H = BED + (fbm(X, Z, 46, 2) - .5) * (4 if WHO == "ashen" else 10)
for cx, cz, top, reach in PEAKS:
    r = np.maximum(np.hypot(X - cx, Z - cz) + (fbm(X, Z, 48, int(cx) + 300) - .5) * reach * 1.0 + (ridged(X, Z, 30, int(cx) % 70 + 3) - .45) * 20, 0)
    cone = BED + (top - BED) * np.maximum(1 - (r / reach / 1.25) ** .9, -.2) + ((ridged(X, Z, 58, int(cx) % 50) - .45) * 40 + (ridged(X, Z, 17, int(cx) % 50 + 9) - .45) * 16) * ss(1.25, .3, r / reach)
    if WHO == "ashen" and top > 150:                       # a crater
        cone = np.where(r < reach * .16, np.minimum(cone, top * .80 + r * 1.2), cone)
    H = np.maximum(H, cone)
k = H / 13 + (fbm(X, Z, 45, 14) - .5) * 2.2
H = np.where(H > BED + 8, H + (ss(.1, .75, k - np.floor(k)) - (k - np.floor(k))) * 9 + (fbm(X, Z, 6, 40, 3) - .5) * 2.4, H)
for cx, cz, top, r in NEEDLES:
    d = np.hypot((X - cx) * np.cos(cx) + (Z - cz) * np.sin(cx), ((Z - cz) * np.cos(cx) - (X - cx) * np.sin(cx)) * 1.35) - r * (.5 + 1.1 * fbm(X, Z, 7, 80, 3)) + warp * .7
    H = np.maximum(H, top - face(d, 6.5, 6.0, cx) + (ridged(X, Z, 9, abs(int(cx)) % 60) - .5) * 7 * ss(1, -3, d))
ways = [(w,) + line(p) for w, p in WAYS]
order = [(d, y + 0 * X, rough, 0) for d, y, rough in SHELVES.values()] + [(d - w, y, 0, 1) for w, d, y in ways]
for d, y, rough, way in order:
    H = np.maximum(H, y - face(d + warp * (.35 if way else (1.4 if rough >= .3 else .5)) * ss(-3, 3, d)))
for d, y, rough, way in order:
    H = np.minimum(H, np.where(d > 0, np.maximum(y + np.maximum(d - .5 + warp * .3 * ss(0, 4, d), 0) * 3.6, y), 1e9))
for d, y, rough, way in sorted(order, key=lambda o: (o[3], float(np.mean(o[1])))):
    und = (fbm(X, Z, 13, 5) - .5) * 2 * rough * ss(0, 7, -d)
    H = H + (y + und - H) * (1 - ss(-.4, .9 if way else .5, d))
if WHO == "ashen":                                         # the river between the town and the east bank, and the lake
    river = line([(46, 128, 0), (45, 230, 0), (0, 300, 0), (0, 330, 0)])[0]
    H = np.where((river < 15 + warp * .5) & (np.min([o[0] for o in order], 0) > 1.2), np.minimum(H, BED + np.maximum(river - 11, 0) * 2.4), H)
    H = np.where((np.abs(X) < 60) & (Z > 266) & (Z < 340) & (np.min([o[0] for o in order], 0) > 1.2) & (H < 18), BED, H)
elif WHO == "frost":                                       # the gorge under the broken viaduct, and a mountain hollowed out
    g = line([(-190, 122, 0), (-60, 124, 0), (60, 124, 0), (190, 116, 0)])[0]
    H = np.where((g < 13 + warp * .4) & (np.min([o[0] for o in order], 0) > .8), np.minimum(H, BED + np.maximum(g - 8, 0) * 5), H)
elif WHO == "drowned":                                     # canals through the town: walkable when the tide is out
    for pts in ([(-34, 108, 0), (-34, 200, 0)], [(34, 108, 0), (34, 200, 0)], [(-70, 152, 0), (70, 152, 0)]):
        c = line(pts)[0]
        H = np.where(c < 5.2, np.minimum(H, 6.4 + ss(3.6, 5.2, c) * 5.3), H)
    H[(np.abs(X) < 4.4) & (np.abs(Z - 152) < 5.4)] = 6.4
    H = np.where(box(-143, 198, -117, 249) < 0, 3.0, H)      # the nave of the cathedral, a long way down

road = np.zeros(X.shape)
for r in ROADS:
    road = np.maximum(road, 1 - ss(1.6, 3.8, line([(a, b, 0) for a, b in r])[0] + (fbm(X, Z, 5, 60) - .5) * 2.6))
for n in PAVED:
    road = np.maximum(road, (1 - ss(-3.5, -1, SHELVES[n][0] + (fbm(X, Z, 6, 61) - .5) * 4)) * .85)
gy, gx = np.gradient(H)
slope = np.hypot(gx, gy)
if WHO == "ashen":
    a = np.clip(ss(9, 2, H) + ss(.62, .8, ridged(X, Z, 34, 71)) * ss(30, 0, H - 20) * .5 + sum(np.exp(-((X - cx) ** 2 + (Z - cz) ** 2) / 900) * .8 for cx, cz, t, _ in PEAKS if t > 150), 0, 1)
    b = np.clip((1 - ss(.35, .9, slope)) * ss(.30, .62, fbm(X, Z, 19, 70)), 0, 1)
elif WHO == "frost":                                       # R bare ice, G blown thin (rock and grit showing)
    a = np.clip(1 - ss(-1.5, 1.0, SHELVES["lake"][0] + (fbm(X, Z, 9, 71) - .5) * 5), 0, 1)
    a = np.maximum(a, (1 - ss(-2, 0, SHELVES["edge"][0])) * .98) * (H < 40.6)
    b = np.clip(ss(.52, .72, fbm(X, Z, 19, 70)) * ss(.15, .6, slope), 0, 1)
elif WHO == "depths":
    a = np.clip((1 - ss(.3, .9, slope)) * ss(3, -2, H), 0, 1)
    b = np.clip(ss(.40, .62, fbm(X, Z, 15, 70)), 0, 1)
else:
    a = np.clip((1 - ss(.3, .9, slope)) * ss(13.4, 9, H), 0, 1)
    b = np.clip(ss(.40, .62, fbm(X, Z, 15, 70)) * ss(14.5, 11, H), 0, 1)
lab, _ = ndimage.label((slope < .95) & (H > {"ashen": 6, "depths": -3}.get(WHO, -30)))
good = {lab[int(z) - Z0, int(x) - X0] for x, z in SEEDS} - {0}
safe = ndimage.binary_dilation(np.isin(lab, list(good)))
print("seeds on walkable ground", [(s, round(float(H[s[1] - Z0, s[0] - X0]), 1)) for s in SEEDS if not lab[s[1] - Z0, s[0] - X0]], "parts", len(good))

v = np.clip((H - LOW) / SPAN * 65535, 0, 65535).astype(np.uint16)
b8 = lambda q: np.clip(q * 255, 0, 255).astype(np.uint8)
Image.fromarray(np.dstack([(v >> 8).astype(np.uint8), (v & 255).astype(np.uint8), b8(road)])).save(os.path.join(OUT, "height.png"))
Image.fromarray(np.dstack([b8(a), b8(b), (safe * 255).astype(np.uint8)])).save(os.path.join(OUT, "mask.png"))
print(WHO, X.shape, "min %.1f max %.1f" % (H.min(), H.max()))
if len(sys.argv) > 2:
    lit = np.clip(.55 + (-gx * .8 - gy * .5) / np.sqrt(slope ** 2 + 1) * .55, .1, 1)
    c = np.dstack([np.interp(H, [-10, 2, 3, 40, 200], q) for q in (([255, 255, 70, 120, 200], [120, 140, 60, 105, 190], [20, 30, 60, 100, 180]) if WHO == "ashen" else ([20, 60, 70, 170, 200], [60, 120, 130, 170, 200], [90, 140, 140, 150, 190]))]) * lit[..., None]
    c[road > .5] = c[road > .5] * .6 + np.array([210, 160, 90]) * .4
    Image.fromarray(np.clip(c, 0, 255).astype(np.uint8)).resize((X.shape[1] * 2, X.shape[0] * 2), Image.BICUBIC).save(sys.argv[2])
