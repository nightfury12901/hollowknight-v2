"""Aetherion's land: one authored height map (1 m grid) for the eastern escarpment.

  python tools/aetherion/build_terrain.py [preview.png]

Writes assets/environments/aetherion/aeth_height.png (R,G = 16-bit height, B = paving mask) and
aeth_mask.png (R = wet, G = corruption, B = turf). Read by scripts/world/aetherion/aetherion_terrain.gd.
World axes: +X east, +Z south, Y up; the cloud sea lies at y = 30. Heights here are the single source
of truth for the shelves the places stand on, so scripts read them back instead of repeating them.
"""
import os
import sys

import numpy as np
from scipy import ndimage
from PIL import Image

X0, X1, Z0, Z1 = 128, 612, -210, 210
LOW, SPAN = -40.0, 280.0          # height = LOW + v / 65535 * SPAN
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "environments", "aetherion")
xs, zs = np.arange(X0, X1 + 1, dtype=float), np.arange(Z0, Z1 + 1, dtype=float)
X, Z = np.meshgrid(xs, zs)        # [z, x]
rs = np.random.RandomState(77)
TAB = rs.rand(256, 256)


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


def poly(pts, x=X, z=Z):
    """Signed distance to a polygon, negative inside."""
    d, inside = np.full(x.shape, 1e9), np.zeros(x.shape, bool)
    n = len(pts)
    for i in range(n):
        ax, az = pts[i]
        bx, bz = pts[(i + 1) % n]
        ex, ez = bx - ax, bz - az
        t = np.clip(((x - ax) * ex + (z - az) * ez) / (ex * ex + ez * ez), 0, 1)
        d = np.minimum(d, np.hypot(x - ax - ex * t, z - az - ez * t))
        c = (az > z) != (bz > z)
        inside ^= c & (x < ax + (z - az) * ex / np.where(ez == 0, 1e-9, ez))
    return np.where(inside, -d, d)


def disc(cx, cz, r):
    return np.hypot(X - cx, Z - cz) - r


def line(pts):
    """Distance to a 3D polyline [(x, z, y)] and the height along it."""
    d, h = np.full(X.shape, 1e9), np.zeros(X.shape)
    for (ax, az, ay), (bx, bz, by) in zip(pts, pts[1:]):
        ex, ez = bx - ax, bz - az
        t = np.clip(((X - ax) * ex + (Z - az) * ez) / (ex * ex + ez * ez), 0, 1)
        q = np.hypot(X - ax - ex * t, Z - az - ez * t)
        h = np.where(q < d, ay + (by - ay) * t, h)
        d = np.minimum(d, q)
    return d, h


# ------------------------------------------------------------------ the places
# name: (signed distance, height, rough): rough = undulation of open ground in metres
SHELVES = {
    "arrival": (poly([(126, -13), (148, -28), (178, -28), (183, -18), (183, 9), (173, 17), (150, 18), (126, 6)]), 52.0, .15),
    "gate": (poly([(208, -30), (232, -32), (240, -20), (240, 14), (232, 24), (208, 22)]), 66.0, .15),
    "west_shelf": (poly([(222, -72), (242, -80), (253, -58), (249, -30), (253, 0), (249, 26), (253, 46), (240, 60), (224, 50), (218, 10), (219, -36)]), 66.0, 1.5),
    "overlook": (disc(232, -104, 13), 84.0, .05),
    "low_ledge": (poly([(222, 74), (240, 66), (258, 76), (258, 96), (240, 106), (222, 98)]), 54.0, 1.2),
    "south_isle": (poly([(277, 76), (294, 68), (308, 78), (308, 96), (292, 104), (278, 98)]), 57.0, .15),
    "east_shelf": (poly([(275, -44), (298, -52), (316, -38), (322, -14), (322, 12), (314, 38), (292, 48), (277, 28), (273, 0)]), 66.0, 1.2),
    "aqueduct": (poly([(270, -118), (308, -122), (316, -98), (306, -76), (274, -78)]), 74.0, .05),
    "orison_low": (poly([(324, -38), (356, -38), (356, 22), (324, 20)]), 78.0, .1),
    "orison_plaza": (poly([(352, -44), (406, -44), (410, -20), (410, 18), (398, 32), (352, 32)]), 84.0, .1),
    "orison_up": (poly([(346, -84), (404, -84), (408, -50), (346, -50)]), 93.0, .1),
    "observatory": (disc(374, -138, 37), 110.0, .05),
    "forecourt": (poly([(440, -30), (474, -30), (474, 12), (440, 10)]), 84.0, .1),
    "mine": (disc(484, 62, 15), 72.0, .05),
    "massif": (poly([(477, -40), (500, -54), (548, -58), (584, -44), (592, -8), (582, 26), (548, 38), (506, 34), (477, 24)]), 121.0, 4.0),
    "arena": (disc(544, -10, 35), 128.0, .2),
}
# half-width and points (x, z, y)
WAYS = [
    (6.5, [(180, -4, 52), (216, -4, 66)]),
    (3.0, [(238, -68, 66), (246, -84, 74), (236, -96, 83.5)]),
    (3.0, [(238, 48, 66), (228, 62, 61), (236, 76, 54)]),
    (3.0, [(294, 74, 57), (300, 58, 61), (298, 40, 66)]),
    (3.4, [(294, -46, 66), (290, -64, 71), (290, -80, 74)]),
    (4.5, [(312, -8, 66), (327, -8, 78)]),
    (5.2, [(347, -8, 77.7), (357, -8, 83.8)]),
    (5.0, [(374, -46, 84), (374, -60, 93)]),
    (5.0, [(374, -80, 93), (374, -106, 110)]),
    (3.0, [(458, 8, 84), (464, 30, 78), (480, 54, 72)]),
]
# x, z, top, reach: mountains
PEAKS = [(158, -92, 118, 62), (205, -96, 126, 50), (262, -170, 176, 80), (330, -200, 205, 85), (430, -196, 214, 95), (486, -120, 172, 74), (560, -140, 190, 80), (606, -40, 196, 74),
         (604, 60, 178, 70), (520, 30, 118, 34), (508, -50, 134, 40), (540, 110, 150, 60)]
# free-standing pinnacles in the cloud sea: x, z, top, radius
NEEDLES = [(196, 78, 60, 8), (172, 116, 48, 12), (212, 142, 66, 10), (262, 146, 52, 13), (318, 134, 70, 9), (300, 184, 78, 16), (438, 150, 88, 15), (400, 178, 62, 11), (470, 186, 96, 19),
           (262, 62, 44, 5), (264, -26, 47, 5), (424, 46, 64, 7), (430, -52, 70, 8), (425, -12, 58, 6),
           (372, 60, 60, 6.5), (404, 88, 64, 7), (346, 98, 66, 6), (380, 126, 70, 6), (374, 92, 48, 6)]
RIM = [(-130, 97), (-120, 110), (-100, 97), (-75, 112), (-60, 100), (-45, 97), (-35, 80), (-25, 64), (-15, 52), (-5, 46), (5, 44), (20, 51), (25, 56), (35, 48), (45, 37), (60, 36), (80, 38), (100, 32), (130, 35)]

warp = (fbm(X, Z, 26, 3) - .5) * 9 + (fbm(X, Z, 8, 9) - .5) * 3.4 + (ridged(X, Z, 14, 21, 3) - .4) * 2.4


def face(d, slope=4.4, bench=9.5, lift=0.0):
    """How far a limestone cliff has dropped, d metres out from its lip: sheer beds, narrow ledges."""
    q = np.maximum(d, 0) * slope
    k = q / bench + (fbm(X, Z, 40, 31) - .5) * 2.2 + lift
    f = k - np.floor(k)
    return np.maximum(q + (ss(.0, .62, f) - f) * bench * .55 * ss(0, 6, q), 0)


H = np.full(X.shape, -34.0) + fbm(X, Z, 50, 2) * 10
for cx, cz, top, reach in PEAKS:
    r = np.maximum(np.hypot(X - cx, Z - cz) + (fbm(X, Z, 48, int(cx)) - .5) * reach * 1.15 + (ridged(X, Z, 30, int(cx) % 70 + 3) - .45) * 22, 0)
    cone = top + 34 - (r / reach) ** .8 * (top + 34) * .98 + (ridged(X, Z, 58, int(cx) % 50) - .45) * 74 * ss(-6, 30, r) + (ridged(X, Z, 21, int(cx) % 50 + 9) - .45) * 24
    H = np.maximum(H, cone)
# bedded faces on the mountains
k = H / 17 + (fbm(X, Z, 45, 14) - .5) * 2.2
H = H + (ss(.1, .75, k - np.floor(k)) - (k - np.floor(k))) * 15 + (fbm(X, Z, 6, 40, 3) - .5) * 2.4
for cx, cz, top, r in NEEDLES:
    a = np.arctan2(Z - cz, X - cx)
    lob = fbm(np.cos(a) * 9 + cx, np.sin(a) * 9 + cz, 7, 80, 3)          # broken outline, one long side
    d = np.hypot((X - cx) * np.cos(cx) + (Z - cz) * np.sin(cx), ((Z - cz) * np.cos(cx) - (X - cx) * np.sin(cx)) * 1.35) - r * (.35 + 1.5 * lob) + warp * .8
    H = np.maximum(H, top - face(d, 7.0, 8.0, cx) + (ridged(X, Z, 9, int(cx) % 60) - .5) * 9 * ss(1, -3, d))
# The Sanctuary's own rim: this land starts where that one ends.
rim = np.interp(Z, [a for a, _ in RIM], [b for _, b in RIM])
H = np.maximum(H, rim - 1.2 - np.maximum(X - 131, 0) ** 1.25 * 2.1 + (fbm(X, Z, 12, 8) - .5) * 5 * ss(131, 136, X))
H = np.where(X < 132, rim - 1.2, H)

natural = H.copy()
for n, (d, y, rough) in SHELVES.items():
    H = np.maximum(H, y - face(d + warp * (1.5 if rough >= .5 else .8) * ss(-3, 3, d)))
ways = [(w,) + line(p) for w, p in WAYS]
for w, d, y in ways:
    H = np.maximum(H, y - face(d - w + warp * .5 * ss(w - 2, w + 3, d)))
# carve: nothing stands on a shelf or a way, and what rises beside one rises steeply
order = [(d, y + 0 * X, rough, 0) for d, y, rough in SHELVES.values()] + [(d - w, y, 0, 1) for w, d, y in ways]
for d, y, rough, way in order:
    up = y + np.maximum(d + warp * .3 * ss(0, 4, d), 0) * 4.6
    H = np.minimum(H, np.where(d > 0, np.maximum(up, y), 1e9))
for d, y, rough, way in sorted(order, key=lambda o: (o[3], float(np.mean(o[1])))):
    und = (fbm(X, Z, 13, 5) - .5) * 2 * rough * ss(0, 7, -d)
    H = H + (y + und - H) * (1 - ss(-.4, .9 if way else .5, d))
H[:, X[0] < 132] = (rim - 1.2)[:, X[0] < 132]
arr = SHELVES["arrival"][0]
H = np.where((X < 136) & (arr < 3), np.minimum(H, 49.5), H)       # the causeway crosses the rim here

# ------------------------------------------------------------------ masks
ROADS = [[(150, -4), (180, -4), (216, -4), (246, -4)], [(276, -4), (312, -8), (327, -8), (354, -8), (374, -8)], [(374, -8), (374, -46), (374, -110)], [(230, -4), (238, -68), (246, -84), (236, -96)],
         [(232, 0), (238, 48), (228, 62), (236, 76), (256, 86)], [(278, 86), (294, 74), (300, 58), (298, 40), (292, 0)], [(292, -10), (294, -46), (290, -64), (290, -90)], [(374, -8), (408, -10)],
         [(442, -10), (472, -10)], [(458, 0), (464, 30), (480, 54)]]
road = np.zeros(X.shape)
for r in ROADS:
    road = np.maximum(road, 1 - ss(1.4, 3.6, line([(a, b, 0) for a, b in r])[0] + (fbm(X, Z, 5, 60) - .5) * 2.6))
for n in ("arrival", "gate", "orison_low", "orison_plaza", "orison_up", "observatory", "forecourt", "arena", "aqueduct"):
    road = np.maximum(road, (1 - ss(-6, -2.5, SHELVES[n][0] + (fbm(X, Z, 6, 61) - .5) * 5)) * .8)
wet = np.zeros(X.shape)
for r, w in (([(262, -78), (263, -20), (264, 60)], 7), ([(290, -128), (290, -112)], 6), ([(330, 40), (334, 90)], 5)):
    wet = np.maximum(wet, 1 - ss(w * .5, w * 1.6, line([(a, b, 0) for a, b in r])[0]))
cor = np.zeros(X.shape)
for cx, cz, r in ((544, -10, 34), (468, -10, 12), (484, 62, 13), (374, 92, 8)):
    cor = np.maximum(cor, (1 - ss(r * .5, r, np.hypot(X - cx, Z - cz))) * .75)
gy, gx = np.gradient(H)
turf = (1 - ss(.35, .9, np.hypot(gx, gy))) * ss(.24, .46, fbm(X, Z, 17, 70)) * (1 - ss(118, 140, H)) * ss(34, 46, H)

os.makedirs(OUT, exist_ok=True)
v = np.clip((H - LOW) / SPAN * 65535, 0, 65535).astype(np.uint16)
b8 = lambda a: np.clip(a * 255, 0, 255).astype(np.uint8)
Image.fromarray(np.dstack([(v >> 8).astype(np.uint8), (v & 255).astype(np.uint8), b8(road)])).save(os.path.join(OUT, "aeth_height.png"))
Image.fromarray(np.dstack([b8(wet), b8(cor), b8(turf)])).save(os.path.join(OUT, "aeth_mask.png"))
# Ground Kael can leave on foot: a flood from every shelf over slopes he can climb. Everything else
# (chasm floors, ledges with no way back up) sets him back on the last safe ground instead of trapping him.
climb = np.hypot(gx, gy) < .92
lab, _ = ndimage.label(climb & (H > 38))
seeds = [(160, -4), (222, -4), (232, -104), (240, 84), (292, 84), (296, 0), (290, -100), (340, -5), (380, -8), (376, -66), (374, -160), (456, -10), (484, 66), (544, -10)]
safe = np.isin(lab, [q for q in {lab[z - Z0, x - X0] for x, z in seeds} if q])
safe = ndimage.binary_dilation(safe, iterations=1)
Image.fromarray((safe * 255).astype(np.uint8)).save(os.path.join(OUT, "aeth_safe.png"))
print("safe %.0f%%" % (safe.mean() * 100), [bool(safe[z - Z0, x - X0]) for x, z in seeds])
print("terrain", X.shape, "min %.1f max %.1f" % (H.min(), H.max()))
if len(sys.argv) > 1:
    lit = np.clip(.55 + (-gx * .8 - gy * .5) / np.sqrt(gx ** 2 + gy ** 2 + 1) * .55, .1, 1)
    c = np.dstack([np.interp(H, [-30, 30, 31, 90, 200], q) for q in ([90, 225, 150, 215, 245], [110, 232, 140, 205, 245], [130, 240, 110, 180, 250])]) * lit[..., None]
    c[road > .5] = c[road > .5] * .6 + np.array([210, 160, 90]) * .4
    im = Image.fromarray(np.clip(c, 0, 255).astype(np.uint8)).resize((X.shape[1] * 3, X.shape[0] * 3), Image.BICUBIC)
    im.save(sys.argv[1])
