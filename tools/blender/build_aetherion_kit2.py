"""Aetherion's second kit (visual upgrade, 2026-12): vaulted chambers in place of box rooms, wind-bent trees,
heath, field instruments, the crews' canvas, stoa and way-marks. Same style and materials as build_aetherion_kit.py.

  blender -b --factory-startup --python tools/blender/build_aetherion_kit2.py -- <job>[,<job>...]
"""
import math
import os
import random
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import build_aetherion_kit as ak
from build_aetherion_kit import BIG, R, TAU, box, cb, clear, cone, courses, dome, drum, ell, finial, ledge, spoke, fbm, hcyl, lathe, mn, mx, noise, opening, out, ringset, S, sstep, star, torus, U, weather
from sculpt import Grid
import sculpt as sc
import build_courtyard_overhaul as co

cb.COL.update({"ae_bark": ("#6b5a4b", .9, 0), "ae_leaf": ("#8d8f5a", .9, 0), "ae_heath": ("#7f7aa8", .9, 0)})


def ceiling(x, y, W, D, nx, ny, spring, rise):
    """Groin vault of nx by ny bays: underside height, and how close to a rib."""
    a, b = W / nx, D / ny
    u = np.abs((x + W / 2) % a - a / 2) / (a / 2)
    v = np.abs((y + D / 2) % b - b / 2) / (b / 2)
    hu, hv = np.sqrt(np.clip(1 - u * u, 0, 1)), np.sqrt(np.clip(1 - v * v, 0, 1))
    z = spring + rise * mx(hu, hv)
    rib = mn(np.abs(u - v) * min(a, b) * .36, mn((1 - u) * a / 2, (1 - v) * b / 2))
    return z, rib, u, v


def chamber(name, W, D, H, gaps, wall="ae_lime", bays=None, res=.075, tris=15000, spring=None, walls=True):
    """Room W (x) by D (y), H high, floor at 0; walls .8 thick outside that. gaps: (side, centre, width, height)."""
    T = .8
    nx, ny = bays or (max(1, round(W / max(D, 1) * .9)), max(1, round(D / max(W, 1) * .9)))
    spring = spring or H * .56
    g = Grid((-W / 2 - T - .1, -D / 2 - T - .1, -.05 if walls else spring - .7), (W / 2 + T + .1, D / 2 + T + .1, H + .7), res)
    x, y, z = p = g.p
    ax, ay = np.abs(x), np.abs(y)
    cz, rib, _, _ = ceiling(x, y, W, D, nx, ny, spring, H - spring - .02)
    rr = sstep(.24, .12, rib)
    inside = mx(ax - W / 2, ay - D / 2)
    web = (cz - .16 * rr - z) * .8
    outer = mx(mx(ax - W / 2 - T, ay - D / 2 - T), z - H - .6)
    roof = mx(mx(web, inside), outer)
    parts = {}
    # stars on the webs, thicker toward the crown
    rng = np.random.RandomState(int(W * 7 + D))
    stars = BIG
    if min(W, D) > 5:
        for i in range(int(W * D * .4)):
            sx, sy = rng.uniform(-W / 2 + .4, W / 2 - .4), rng.uniform(-D / 2 + .4, D / 2 - .4)
            c0, rb, _, _ = ceiling(np.float32(sx), np.float32(sy), W, D, nx, ny, spring, H - spring - .02)
            if rb < .3:
                continue
            s = rng.choice([.06, .09, .15], p=[.45, .35, .2])
            i0 = np.searchsorted(g.X[:, 0, 0], sx); j0 = np.searchsorted(g.Y[0, :, 0], sy); q = int(s / res) + 3
            sl = (slice(max(i0 - q, 0), i0 + q), slice(max(j0 - q, 0), j0 + q), slice(None))
            if stars is BIG:
                stars = np.full_like(x, 9.0)
            stars[sl] = mn(stars[sl], np.sqrt((x[sl] - sx) ** 2 + (y[sl] - sy) ** 2 + (z[sl] - c0) ** 2) - max(s, res * 1.15))
    stone = mx(roof, mn(.11 - rr * .2, cz + .2 - z))          # ribs and the hidden back
    blue = mx(mx(web + .03, inside), z - cz - .3)
    gold = stars
    if walls:
        w = mx(outer, -inside)
        for ns in (True, False):
            L, half, n = (W, D / 2, nx) if ns else (D, W / 2, ny)
            u, q = (x, ay) if ns else (y, ax)
            m = max(1, round(L / n / 2.6)) * n
            pitch = L / m
            lu = (u + L / 2) % pitch - pitch / 2
            a = pitch / 2 - .42
            nic = mx(mx(opening(lu, z, a, max(spring - a - .55, 1.2)), .55 - z), mx(q - half - .42, -(q - half + .2)))
            w = mx(w, -mx(nic, np.abs(u) - L / 2))
            ed = np.abs(opening(lu, z, a, max(spring - a - .55, 1.2)) - .1) - .07       # raised archivolts
            w = mn(w, mx(mx(mx(ed, np.abs(q - half) - .07), .55 - z), np.abs(u) - L / 2 + .1))
            shaft = np.abs((u + L / 2) % (L / n) - L / n * (0 if n == 1 else 1) * 0) if False else mn((u + L / 2) % (L / n), L / n - (u + L / 2) % (L / n))
            w = mn(w, mx(mx(np.hypot(shaft, q - half) - .24, z - spring - .05), np.abs(u) - L / 2))
            w = mn(w, mx(mx(np.hypot(shaft, q - half) - .24 - .16 * sstep(spring - .5, spring - .1, z), np.abs(z - spring + .28) - .26), np.abs(u) - L / 2))
            w = mn(w, mx(mx(np.hypot(shaft, q - half) - .34, z - .45), np.abs(u) - L / 2))
            jo = courses(u, z, 1.15, .5, .03, .03, .012, 5)
            w = w + jo * (np.abs(q - half) < .5)
            for z0, h, o in ((.2, .22, .1), (spring - .12, .12, .13)):
                w = mn(w, mx(mx(np.abs(z - z0) - h, np.abs(q - half) - o), np.abs(u) - L / 2))
            gold = mn(gold, mx(np.hypot(z - spring + .36, q - half + .03) - .11, np.abs(u) - L / 2))
        cutr = BIG
        for side, c, gw, gh in gaps:
            u = x if side in "ns" else y
            q = {"n": y, "s": -y, "e": x, "w": -x}[side] - (D / 2 if side in "ns" else W / 2)
            r = min(gw / 2, .9)
            uu = np.abs(u - c)
            k = mx(mx(uu - gw / 2, z - gh), np.where((uu > gw / 2 - r) & (z > gh - r), np.hypot(uu - gw / 2 + r, z - gh + r) - r, -9))
            cutr = mn(cutr, mx(k, -(q + .6)))
            w = mn(w, mx(mx(np.abs(k - .16) - .15, np.abs(q) - .13), -z))
        w = mx(w, -cutr)
        gold = mx(gold, -cutr)
        stone = mn(stone, w)
    parts[wall] = weather(p, stone, .06, 7, .008)
    parts["ae_lapis"] = blue
    if gold is not BIG:
        parts["ae_gold"] = gold
    out(name, g, parts, tris, .9, .8)


def rooms(which):
    a = {"cistern": lambda: chamber("ae_room_cistern", 13.4, 9.6, 5.4, [("w", -1.4, 3.2, 4.2)], "ae_dark"),
         "gallery": lambda: chamber("ae_room_gallery", 23.0, 8.4, 4.5, [("s", 9.4, 3.9, 4.4)], "ae_dark", (4, 1), .08, 17000),
         "cell": lambda: chamber("ae_room_cell", 6.6, 6.0, 4.6, [("s", 0.0, 4.2, 4.4)], "ae_dark", (1, 1), .06, 8000),
         "archive": lambda: chamber("ae_room_archive", 12.0, 8.6, 5.6, [("s", 0.0, 3.2, 5.0)], "ae_lime", (1, 1)),
         "north": lambda: chamber("ae_room_north", 17.0, 15.6, 7.4, [("s", 0.0, 4.2, 5.6), ("e", 4.4, 2.4, 3.4)], "ae_lime", (1, 1), .09, 19000),
         "reliquary": lambda: chamber("ae_room_reliquary", 7.8, 6.2, 4.4, [("w", 0.0, 2.4, 3.4)], "ae_dark", (1, 1), .06, 9000),
         "south": lambda: chamber("ae_room_south", 17.0, 14.6, 7.4, [("n", 0.0, 4.2, 5.6)], "ae_lime", (1, 1), .09, 19000),
         "charts": lambda: chamber("ae_vault_charts", 18.0, 12.0, 7.4, [], "ae_lime", (3, 2), .08, 16000, 5.7, False)}
    a[which]()


# ------------------------------------------------------------------------------------------- growing things
def windtree(i):
    """Old thorn of the high ledges: every limb has given way to the same wind (toward +X)."""
    rs = random.Random(70 + i)
    H = (5.2, 3.6, 7.0)[i]
    k0 = H / 5.2
    segs, puffs = [], []

    def limb(a, d, L, r, r1, n, bend, wind, up=0.0):
        q, d = np.array(a, float), np.array(d, float)
        d /= np.linalg.norm(d)
        pts = [q]
        for k in range(n):
            d = d + np.array([rs.uniform(-bend, bend) + wind, rs.uniform(-bend, bend), rs.uniform(-bend, bend) * .5 + up])
            d /= np.linalg.norm(d)
            e = q + d * L / n
            segs.append((tuple(q), tuple(e), r + (r1 - r) * k / n, r + (r1 - r) * (k + 1) / n))
            q = e
            pts.append(q)
        return pts
    tr = limb((0, 0, .1), (-.35, rs.uniform(-.2, .2), 1), H * .72, .34 * k0, .15 * k0, 7, .3, .17, .06)
    for b in range(9):
        st = tr[2 + min(5, int(b * .62))]
        t = rs.uniform(-1.5, 1.5) + (math.pi if b == 2 else 0)
        arm = limb(st, (math.cos(t), math.sin(t) * 1.1, rs.uniform(.25, .8)), H * rs.uniform(.3, .52), .13 * k0, .04 * k0, 5, .34, .2)
        for q in (3, 4, 5):
            if b == 2:
                break                       # one bare, dead limb
            puffs.append(((arm[q][0] + .15, arm[q][1], arm[q][2] + .16 * k0), k0 * rs.uniform(.42, .72)))
        for s2 in (-1, 1):
            tw = limb(arm[3], (.8, s2 * rs.uniform(.5, 1.1), rs.uniform(.0, .5)), H * .17, .05 * k0, .02 * k0, 3, .4, .2)
            if b != 2:
                puffs.append(((tw[3][0], tw[3][1], tw[3][2] + .1 * k0), k0 * rs.uniform(.36, .6)))
    lo = np.min([np.minimum(s[0], s[1]) for s in segs], 0) - .4
    hi = np.max([np.maximum(s[0], s[1]) for s in segs], 0) + .4
    lo = np.minimum(lo, (-1.6, -1.6, -.6)); hi = np.maximum(hi, (1.6, 1.6, 1))
    g = Grid(lo, hi, .05 * max(1, k0))
    p = g.p
    d = np.full_like(p[0], 9.0)
    for a, q, r0, r1 in segs:
        d = S(d, cone(p, a, q, max(r0, .04), max(r1, .032)), .09)
    for k in range(7):
        t = TAU * k / 7 + rs.uniform(-.3, .3)
        L = rs.uniform(.8, 1.5) * k0
        m = (math.cos(t) * L * .5, math.sin(t) * L * .5, .1)
        d = S(d, S(cone(p, (0, 0, .5), m, .22, .13), cone(p, m, (math.cos(t + .4) * L, math.sin(t + .4) * L, -.3), .13, .05), .1), .13)
    an = np.arctan2(p[1], p[0]) + p[2] * 1.1
    d = d + .024 * np.sin(an * 9 + 3 * noise(*p, size=.6, seed=9)) * sstep(H * .6, .4, p[2]) + .02 * (fbm(*p, size=.16, seed=4) - .5)
    tr = sc.to_object("Trunk", g, d, [co.M("ae_bark")], None, 5200, 1.0)
    lf = co.leaf_cloud("Leaves", puffs, 105, .15 * (1 + .25 * (k0 - 1)), co.M("ae_leaf"), 90 + i, .1, .5, (1.35, 1.1, .5))
    co.save("ae_thorn_%d" % i, [tr, lf])


def heath():
    """Cushions of heather and juniper that hug the rock."""
    for i, (n, r) in enumerate(((5, .42), (9, .55), (3, .3))):
        clear()
        rs = random.Random(i + 5)
        puffs = []
        for k in range(n):
            t, q = rs.uniform(0, TAU), rs.uniform(0, r * 1.7)
            puffs.append(((math.cos(t) * q * 1.3, math.sin(t) * q, r * .12), r * rs.uniform(.6, 1.1)))
        co.save("ae_heath_%d" % i, [co.leaf_cloud("Leaves", puffs, 260, .085, co.M("ae_heath" if i != 1 else "ae_leaf"), 30 + i, -.5, .9, (1, 1, .55))])


def shrubs():
    """Wild shrubs for cliff ledges, and a spill of creeper for their faces. _far copies: a few big leaves."""
    for i, (n, r) in enumerate(((7, .75), (5, .6), (9, .8))):
        rs = random.Random(i + 50)
        puffs = []
        for k in range(n):
            t, q = rs.uniform(0, TAU), rs.uniform(0, r * 1.6)
            puffs.append(((math.cos(t) * q, math.sin(t) * q, r * rs.uniform(.35, 1.35 - .5 * q / r / 1.6)), r * rs.uniform(.6, 1.0)))
        if i == 2:                                              # creeper: hangs down -Z against a wall at y = 0
            puffs = [((rs.uniform(-1.1, 1.1) * (1 - .1 * k), -.15 - .1 * rs.random(), .3 - .72 * k), rs.uniform(.42, .75) * (1 - .05 * k)) for k in range(10)]
        for far in (False, True):
            clear()
            co.save("ae_shrub_%d%s" % (i, "_far" if far else ""), [co.leaf_cloud("Leaves", puffs, 13 if far else 120, .46 if far else .16, co.M("ae_leaf"), 60 + i, .5 if i == 2 else .05, .5, (1, 1, .8))])


# ------------------------------------------------------------------------------------------- built things
def meridian():
    """The Meridian: a graduated half-circle of stone 17 m high with a bronze sighting limb across it."""
    g = Grid((-10.6, -2.6, -1.2), (10.6, 2.6, 18.5), .105)
    x, y, z = p = g.p
    ay = np.abs(y)
    q = np.hypot(x, z - 7.4)
    an = np.arctan2(z - 7.4, x)
    vs = TAU / 40
    f = np.abs(((an + 50 * vs) % vs) - vs / 2)
    ring = mx(np.abs(q - 8.7) - .95, ay - .85) + .05 * (f * 8.7 < .06)
    ring = mx(ring, -mx(np.abs(q - 8.7) - .42, .62 - ay))                     # sunk scale on both faces
    kx = x + 1.6 * (fbm(x, y, z, 1.7, 4) - .5)
    broke = mx(mx(6.6 - kx - .28 * (z - 12), 9.6 - z), -99)
    ring = mx(ring, -mx(broke, -99))
    ring = mx(ring, -.6 - z)
    base = BIG
    for s in (-1, 1):
        b = mx(mx(np.abs(x - s * 7.3) - np.interp(z, [0, 7], [2.6, 1.9]), ay - np.interp(z, [0, 7], [2.1, 1.4])), z - 6.2) + courses(x + y, z, 1.5, .7, .05, .05, .02, 6)
        b = mn(b, mx(mx(np.abs(x - s * 7.3) - 2.35, ay - 1.8), np.abs(z - 6.4) - .32))
        b = mn(b, mx(mx(np.abs(x - s * 7.3) - 3.0, ay - 2.4), z - .7))
        b = mx(b, -mx(opening(x - s * 7.3, z, .85, 3.0), .7 - z))
        base = mn(base, b)
    st = mn(base, ring)
    tick = mx(mx(np.abs(q - 8.5) - np.where(((an + 50 * vs) / vs).astype(int) % 5 == 0, .4, .22), f * 8.7 - .05), np.abs(ay - .62) - .08)
    go = mx(U(tick, mx(np.abs(q - 9.2) - .07, np.abs(ay - .64) - .08)), -mn(broke, 9))
    go = mx(go, 2.0 - z)
    b = R(p, (0, 0, 7.4), math.radians(-37), 1)
    limb = mx(mx(np.abs(b[2]) - .2, np.abs(b[1]) - .2), np.abs(b[0]) - 8.2)
    limb = U(limb, hcyl(p, (0, 0, 7.4), .85, 1.1, 1), torus(p, (0, 0, 7.4), 2.2, .11, 1))
    for t in range(6):
        c = math.cos(t * TAU / 6), math.sin(t * TAU / 6)
        limb = mn(limb, cone(p, (0, 0, 7.4), (c[0] * 2.2, 0, 7.4 + c[1] * 2.2), .09, .09))
    post = mx(np.hypot(x, y) - np.interp(z, [0, 1, 6.8], [.9, .55, .4]), z - 7.0)
    for e in (-7.4, 7.4):
        limb = mn(limb, hcyl(b, (e, 0, 0), .42, 1.0, 0))
    out("ae_meridian", g, {"ae_lime": weather(p, st, .16, 6, .018), "ae_bronze": U(limb, post), "ae_gold": go}, 15000, 1.6, 1.0)


def stoa(name, ruined=False):
    """Four bays of open colonnade, 12 m long, deep enough to shelter in; open toward +Y."""
    g = Grid((-6.6, -2.5, -.05), (6.6, 2.7, 6.6), .062)
    x, y, z = p = g.p
    ax = np.abs(x)
    u = (x + 6) % 3 - 1.5
    v = 1.5 - np.abs(u)
    col = lathe((v, y - 1.7, z), (0, 0, .3), [(0, .42), (.15, .44), (.3, .3), (.5, .29), (2.9, .24), (3.0, .33), (3.15, .3), (3.3, .42), (3.45, .44), (3.5, .44)]) + .016 * np.cos(np.arctan2(y - 1.7, v) * 12)
    col = mx(col, ax - 6.5)
    arch = mx(mx(np.abs(y - 1.7) - .3, mx(3.75 - z, z - 5.4)), ax - 6.4)
    arch = mx(arch, -mx(np.hypot(u, (z - 3.75) * 1.05) - 1.14, 3.0 - z))
    back = mx(mx(np.abs(y + 2.0) - .38, z - 5.4), ax - 6.4) + courses(x, z, 1.1, .5, .03, .03, .012, 5)
    back = mx(back, -mx(mx(opening(u, z, .95, 2.6), .8 - z), -1.85 - y))
    roof = mx(mx(np.abs(y + .15) - 2.45, np.abs(z - 5.62) - .24), ax - 6.5) + .06 * ((np.abs(((x + 60) % .4) - .2) > .11) & (z < 5.55))
    vault = mx(mx(5.4 - z + 1.2 * np.sqrt(np.clip(1 - (u / 1.5) ** 2, 0, 1)) - 1.2, np.abs(y + .15) - 2.0), mx(z - 5.6, ax - 6.4))
    st = U(col, arch, back, roof, vault, mx(mx(ax - 6.55, np.abs(y + .1) - 2.4), z - .3), box(p, (0, -1.35, .55), (5.6, .32, .27), .03))
    go = mx(mx(np.abs(z - 5.36) - .05, np.abs(y - 1.7) - .34), ax - 6.44)
    lap = mx(mx(np.abs(y + .15) - 2.3 + (z - 5.85) * 1.5, mx(5.86 - z, z - 6.45)), ax - 6.35 + (z - 5.85) * .5) + .03 * (np.abs(((x + 60) % .5) - .25) > .21)
    parts = {"ae_lime": st, "ae_gold": go, "ae_lapis": lap}
    if ruined:
        k = z - 3.4 + .62 * x + 2.2 * (fbm(x, y, z, 1.1, 5) - .5) - .7 * (y < -1)
        parts = {a: mx(b, k) for a, b in parts.items() if a != "ae_lapis"}
    parts["ae_lime"] = weather(p, parts["ae_lime"], .08, 5, .01)
    out(name, g, parts, 11000, .7, .7)


def tent():
    """Survey crews' canvas: a ridge fly on ash poles, one flap tied back."""
    g = Grid((-2.7, -2.3, -.03), (2.7, 2.3, 2.75), .036)
    x, y, z = p = g.p
    ax, ay = np.abs(x), np.abs(y)
    sag = .22 * (1 - (x / 2.1) ** 2) * (1 - ay / 2.0)
    ridge = 2.32 - sag * .8 + .05 * np.sin(x * 5 + y * 2)
    f = z - (ridge - ay * 1.12 + .16 * np.sin(np.clip(ay / 1.95, 0, 1) * math.pi) * -1.0)
    d = mx(mx(np.abs(f) * .66 - .026, ax - 2.05 - .05 * np.sin(z * 6)), mx(ay - 1.95, .16 - z))
    end = mx(mx(np.abs(x + 1.98 + .06 * np.sin(y * 7)) - .026, f * .66), .04 - z)
    fl = mx(mx(np.abs(x - 1.98 + .1 * np.sin(y * 9)) - .028, f * .66), mx(.25 - z, .55 + .35 * (z - 1) - y))
    wd = U(cone(p, (-1.98, 0, 0), (-1.98, 0, 2.5), .05, .04), cone(p, (1.98, 0, 0), (1.98, 0, 2.5), .05, .04), cone(p, (-2.05, 0, 2.36), (2.05, 0, 2.36), .042, .042))
    for sx in (-1, 1):
        for sy in (-1, 1):
            wd = mn(wd, cone(p, (sx * 2.45, sy * 2.15, .22), (sx * 2.5, sy * 2.2, -.1), .035, .02))
            wd = mn(wd, cone(p, (sx * 2.0, sy * 1.9, .24), (sx * 2.45, sy * 2.15, .14), .02, .02))
    out("ae_tent", g, {"ae_paper": U(d, end, fl), "ae_wood": wd, "ae_cloth": mx(mx(ax - .85, np.abs(y - .75) - .38), z - .16 - .03 * np.sin(x * 9))}, 5200, .3, .5)


def waymark():
    """Road shaft with a gilt star, 4.6 m; the same mark stands wherever the astronomers measured from."""
    g = Grid((-.95, -.95, -.3), (.95, .95, 5.1), .032)
    x, y, z = p = g.p
    m = mx(np.abs(x), np.abs(y))
    d = mx(m - np.interp(z, [.8, 3.9, 4.3], [.4, .27, .02]), mx(.5 - z, z - 4.3))
    d = mx(d, -mx(mx(m - .28, np.abs(z - 2.2) - 1.0), -(m - .3)))
    d = U(d, mx(m - .62, z - .55), mx(m - .84, z - .22), mx(m - .5 + .1 * (z - .55), np.abs(z - .68) - .13))
    k = mn(np.abs(x), np.abs(y))
    go = U(mx(star(x, z - 3.35, .26, 8), np.abs(np.abs(y) - .3) - .05), ell(p, (0, 0, 4.42), (.14, .14, .18)), mx(np.abs(z - 1.0) - .035, m - .4))
    out("ae_waymark", g, {"ae_lime": weather(p, d, .06, 5, .008), "ae_gold": go}, 2200, .5, .3)


def liftshed():
    """Wheel-house for the cable lifts: four battered posts, a lapis cap, the sheave hung in the gable. 5 m square clear."""
    g = Grid((-3.7, -3.7, -.05), (3.7, 3.7, 8.7), .075)
    x, y, z = p = g.p
    ax, ay = np.abs(x), np.abs(y)
    post = mx(mx(np.abs(ax - 2.95), np.abs(ay - 2.95)) - np.interp(z, [0, 5], [.5, .36]), z - 5.4) + courses(x + y, z, 9, .55, .035, .03, .01, 5)
    m = mx(ax, ay)
    beam = mx(mx(m - 3.35, 2.45 - m), np.abs(z - 5.3) - .42)
    br = mx(mx(np.abs(m - 2.95) - .22, np.hypot(mn(ax, ay), z - 2.6) * -1 + 2.62), mx(z - 5.0, 3.2 - z))
    cor = mx(m - 3.35 - .3 * sstep(5.6, 6.0, z), np.abs(z - 5.85) - .16)
    st = U(post, beam, br, mx(cor, 2.3 - m), mx(mx(np.abs(ax - 2.95), np.abs(ay - 2.95)) - .62, z - .4))
    q = np.sqrt(x * x + y * y + ((z - 5.9) / .62) ** 2)
    lap = mx(mx(m - 3.4 * np.sqrt(np.clip(1 - ((z - 6.0) / 2.2) ** 2, 0, 1)), 6.0 - z), 0 - mx(m - 3.15 * np.sqrt(np.clip(1 - ((z - 6.0) / 1.95) ** 2, 0, 1)), 5.9 - z)) + .03 * (np.abs(((z + mn(ax, ay)) % .5) - .25) > .21)
    go = U(lathe(p, (0, 0, 8.0), [(0, .3), (.15, .32), (.25, .12), (.6, .03)]), mx(np.abs(ax - ay) - .08, mx(np.abs(m - 3.4 * np.sqrt(np.clip(1 - ((z - 6.0) / 2.2) ** 2, 0, 1))) - .08, 6.0 - z)), mx(np.abs(m - 3.4) - .05, np.abs(z - 5.25) - .06))
    out("ae_liftshed", g, {"ae_lime": weather(p, st, .07, 4, .01), "ae_lapis": lap, "ae_gold": go}, 8000, .7, .7)


def spire(name, r, h, seed, lean, mesa=False):
    """Distant needle of chalk: buttressed, bedded, cleft. Colour comes from aeth_rock in the game."""
    g = Grid((-r * 1.5, -r * 1.5, -6), (r * 1.5, r * 1.5, h * 1.04), h / 170)
    x, y, z = p = g.p
    t = np.clip(z / h, 0, 1)
    cx, cy = lean * r * t * t, lean * .4 * r * np.sin(t * 3)
    a = np.arctan2(y - cy, x - cx)
    q = np.hypot((x - cx) * (1 + .25 * np.sin(seed)), y - cy)
    prof = r * (1.0 - (.42 * t ** .8 if mesa else .55 * t ** .8 + .42 * t ** 5))
    but = r * .2 * (1 - .5 * t) * np.abs(np.sin(a * 2.5 + seed + 2.2 * noise(x, y, z, h * .3, seed))) ** .7
    n = fbm(x, y, z * .5, r * .55, seed) - .5
    bed = noise(x * .15, y * .15, z, h * .05, seed + 3) - .5
    d = (q - prof - but + r * .55 * n - r * .13 * np.round(bed * 6) / 6) * .8
    d = mx(d, z - h + 1.2 * noise(x, y, 0 * z, 4, seed + 7)) if mesa else mx(d, z - h * (.9 + .16 * noise(x, y, 0 * z, r * .5, seed + 7)))
    cleft = np.abs(np.sin(a - 1.0 - seed) * q + 1.2 * r * (noise(x, y, z, h * .25, seed + 5) - .5)) - r * .07
    d = mx(d, -mx(cleft, prof * .5 - q))
    d = d + r * .06 * (fbm(x, y, z, r * .14, seed + 9) - .5)
    out(name, g, {"ae_rock": d}, 9000, 3.0, 4.0)


def regulator():
    """Load post of the Crown Engine: battered stone, bronze straps, five dished sockets up the face (toward +Y)."""
    g = Grid((-.95, -.8, -.03), (.95, .8, 4.1), .03)
    x, y, z = p = g.p
    ax, ay = np.abs(x), np.abs(y)
    k = np.interp(z, [0, 3.4], [1.06, .94])
    d = mx(mx(ax - .55 * k, ay - .45 * k), z - 3.4) + courses(x + y, z, 9, .68, .03, .025, .01, 4)
    d = mx(d, -mx(ax - .27, mx(mx(.6 - z, z - 3.2), .40 - y)))
    d = U(d, mx(mx(ax - .72, ay - .62), z - .3), mx(mx(ax - .64, ay - .54), z - .46), mx(mx(ax - .74, ay - .64), np.abs(z - 3.55) - .13))
    b = BIG
    for q in range(5):
        b = mn(b, torus(p, (0, .44, .9 + .5 * q), .2, .035, 1))
    b = U(b, mx(mx(ax - .6, ay - .5), np.abs(z - 3.28) - .06), mx(mx(ax - .62, ay - .52), np.abs(z - .62) - .06))
    go = U(lathe(p, (0, 0, 3.66), [(0, .42), (.1, .4), (.18, .2), (.3, .16)]), torus(p, (0, 0, 3.98), .1, .03, 0))
    out("ae_regulator", g, {"ae_dark": weather(p, d, .05, 4, .007), "ae_bronze": b, "ae_gold": go}, 3600, .5, .3)


# ------------------------------------------------------------------------------------------- the Crown of Glass
# What stands over the Observatory and is seen from the whole region: eight ribs, a stage, an open dome with
# the Great Glass in it, and the sky-rings. Rib and stage share the rotunda's centre as origin.
def sky_rib():
    g = Grid((11.5, -2.5, -2.5), (27.6, 2.5, 44), .13)
    x, y, z = p = g.p
    ay = np.abs(y)
    kz, kr = [-2.5, 16, 20, 25, 30, 34, 37.5, 40.5, 44], [23.8, 23.6, 23.4, 22.5, 20.7, 18.5, 16.0, 13.2, 10.0]
    rc = np.interp(z, kz, kr); sl = np.interp(z, kz, [1, 1, .99, .95, .9, .84, .77, .7, .7])
    hw = np.interp(z, [0, 17, 24, 41], [1.5, 1.25, 1.1, 1.0]); ht = np.interp(z, [0, 17, 41], [1.05, .9, .75])
    u = (x - rc) * sl
    body = mx(mx(np.abs(u) - hw, ay - ht), np.abs(z - 20.4) - 22.6)
    body = body + courses(z * .6 + x, z, 9, 1.05, .05, .04, .02, 7)
    flute = mx(mx(np.abs(u) - hw * .5, (z - 40)), 20.6 - z)                 # sunk panel up each cheek
    body = mx(body, -mx(flute, ht - .22 - ay))
    low = mx(opening(u, z - 3.2, .62, 9.0), 3.2 - z)
    body = mx(body, -mx(low, ht - .3 - ay))
    st = U(body, box(p, (23.8, 0, -.6), (2.2, 1.75, 1.9), .1), box(p, (23.8, 0, 1.55), (1.95, 1.5, .28), .06),
           box(p, (23.5, 0, 17.6), (1.95, 1.5, .42), .08), box(p, (23.4, 0, 16.9), (1.7, 1.25, .4), .06), box(p, (21.6, 0, 15.6), (2.0, .7, .6), .06),
           box(p, (24.7, 0, 18.9), (.85, .85, 1.1), .06))
    pin = cone(p, (24.7, 0, 20.0), (24.7, 0, 24.4), .72, .06)
    go = U(mx(np.hypot(np.abs(u) - hw, ay - ht) - .13, np.abs(z - 30.4) - 11.4), mx(np.abs(low - .02) - .09, np.abs(ay - ht + .04) - .1),
           torus(p, (24.7, 0, 20.05), .74, .12), np.sqrt((x - 24.7) ** 2 + y ** 2 + (z - 24.5) ** 2) - .3)
    out("ae_sky_rib", g, {"ae_lime": weather(p, st, .13, 12, .014), "ae_lapis": pin, "ae_gold": go}, 7000, 2.0, 1.2)


def sky_stage():
    g = Grid((-18.6, -18.6, -6.2), (18.6, 18.6, 1.7), .15)
    x, y, z = p = g.p
    q = np.hypot(x, y)
    under = np.interp(z, [-6, -5.2, -3.6, -1.6, -.9, 0], [5.4, 7.6, 12.6, 16.3, 17.4, 17.4])
    d = mx((q - under) * .62, z)
    uu, vv, _ = spoke(x, y, 16)
    d = d + .28 * ((np.abs(vv) > .5) & (np.abs(z + 3.1) < 1.7) & (uu > 6))      # coffers between the brackets
    d = mn(d, mx(mx(np.abs(q - 17.3) - .5, np.abs(z + .5) - .5), -9 + 0 * z))
    ub, vb, _ = spoke(x, y, 64, TAU / 128)
    rail = mn(mx(np.hypot(ub - 17.0, vb) - .2, np.abs(z - .55) - .55), mx(np.abs(q - 17.0) - .3, np.abs(z - 1.18) - .15))
    up, vp, _ = spoke(x, y, 16, TAU / 32)
    rail = mn(rail, mx(mx(np.abs(up - 17.0) - .42, np.abs(vp) - .42), np.abs(z - .75) - .75))
    go = U(mx(np.hypot(q - 17.75, z + .28) - .2, -9 + 0 * z), mx(np.hypot(q - 16.5, z + 1.7) - .2, -9 + 0 * z), mx(np.hypot(q - 7.4, z + 5.35) - .24, -9 + 0 * z),
           mx(star(x, y, 5.0, 16), np.abs(z + 6.0) - .14))
    out("ae_sky_stage", g, {"ae_lime": weather(p, mn(d, rail), .12, 9, .014), "ae_gold": go}, 13000, 2.0, 1.2)


def sky_dome():
    """Open arcade of eight arches under a dark-glass dome, slit toward +X, with the cradle of the Great Glass."""
    g = Grid((-15, -15, -.05), (15, 15, 30.5), .17)
    x, y, z = p = g.p
    q = np.hypot(x, y)
    u, v, _ = spoke(x, y, 8, TAU / 16)
    o = opening(v, z, 3.55, 6.9)
    arc = mx(mx(np.abs(q - 13) - .62, z - 12.6), -mx(o, -u))
    arc = mn(arc, mx(mx(np.abs(o - .28) - .24, np.abs(q - 13) - .8), z - 12))
    cu, cv, _ = spoke(x, y, 8)
    for r0 in (12.1, 13.9):                                                       # paired columns before and behind each pier
        arc = mn(arc, mx(np.hypot(cu - r0, cv) - .5 - .03 * np.cos(np.arctan2(cv, cu - r0) * 9), z - 11.4))
        arc = mn(arc, mx(np.hypot(cu - r0, cv) - .5 - .32 * sstep(10.2, 11.2, z), np.abs(z - 10.8) - .55))
        arc = mn(arc, mx(np.hypot(cu - r0, cv) - .74, z - .8))
    arc = U(arc, mx(ledge(p, (0, 0), 13.4, 11.6, 1.1, .9), 11.8 - q))
    slit = mx(mx(np.abs(y) - 3.3, -x - 1.5), 9.6 - z)
    arch = opening(y, z - 12.6, 3.3, 5.0)
    c0 = 12.7
    dm, ri = dome(p, (0, 0, c0), 13.4, 1.0, 24)
    s = np.sqrt(x * x + y * y + (z - c0) ** 2)
    lat = mx(mx(np.abs(s - 13.4) - .12, -(z - c0)), mn(np.abs(z - c0 - 4.4), np.abs(z - c0 - 8.6)) - .13)
    dm = mx(dm, 13.12 - s)
    dm, ri, lat, arc = (mx(k, -slit) for k in (dm, ri, lat, arc))
    frame = mx(mx(np.abs(np.abs(y) - 3.45) - .24, np.abs(s - 13.45) - .42), mx(-x - 1.6, c0 - 3 - z))
    frame = mn(frame, mx(mx(np.abs(-x - 1.65) - .24, np.abs(s - 13.45) - .42), mx(np.abs(y) - 3.6, c0 - z)))
    go = U(ri, lat, frame, mx(np.abs(q - 14.35) - .13, np.abs(z - 12.55) - .13), mx(mx(np.abs(o - .28) - .1, np.abs(np.abs(q - 13) - .8) - .1), z - 12), finial(p, (0, 0, 25.6), 1.15))
    base = U(mx(q - 6.2, z - .5), mx(q - 5.6, z - 1.0), lathe(p, (0, 0, 1.0), [(0, 4.2), (.5, 4.3), (.7, 3.2), (2.2, 2.6), (2.5, 3.1), (3.0, 3.0)]))
    cr = BIG
    for sy in (-2.55, 2.55):                                                      # cradle wheels
        cr = mn(cr, mx(np.abs(np.hypot(x, z - 7.2) - 3.5) - .3, np.abs(y - sy) - .22))
        cr = mn(cr, mx(mx(np.abs(y - sy) - .3, np.abs(x) - .5 - .25 * (7.2 - z)), np.abs(z - 5.0) - 2.6))
        a = np.arctan2(z - 7.2, x)
        cr = mn(cr, mx(mx(np.abs(np.hypot(x, z - 7.2) - 3.85) - .16, np.abs(y - sy) - .2), np.cos(a * 34) * -.12))
    out("ae_sky_dome", g, {"ae_lime": weather(p, mn(arc, mx(base, z - 1.0)), .12, 9, .014), "ae_glass": dm, "ae_bronze": mn(cr, mx(base, .95 - z)), "ae_gold": go}, 26000, 2.0, 1.4)


def great_glass():
    """The Great Glass: tube along +X, pivot at the origin."""
    g = Grid((-10.5, -2.5, -2.5), (17.4, 2.5, 2.5), .085)
    x, y, z = p = g.p
    q = np.hypot(y, z)
    rad = np.interp(x, [-10.2, -9.6, -9.5, -7.0, -6.9, -4.0, -3.9, 5.9, 6.0, 16.0, 16.1, 17.0], [.55, .55, .8, .8, 1.15, 1.15, 1.5, 1.5, 1.75, 1.75, 2.05, 2.15])
    d = mx((q - rad) * .9, mx(-10.2 - x, x - 17.0))
    d = mx(d, -mx(q - 1.75, 15.2 - x))
    bands = BIG
    for c, r in ((-9.4, .95), (-6.9, 1.25), (-3.9, 1.62), (-1.6, 1.62), (1.6, 1.62), (6.0, 1.88), (9.4, 1.86), (12.8, 1.86), (16.1, 2.2), (16.9, 2.25)):
        bands = mn(bands, mx(q - r, np.abs(x - c) - .17))
    a = np.arctan2(z, y)
    bands = mn(bands, mx(mx(np.abs(q - 1.86) - .1, np.abs(((a + 9 * TAU) % (TAU / 6)) - TAU / 12) * q - .1), np.abs(x - 11) - 5))
    bands = mn(bands, cone(p, (-7.6, 0, 1.75), (4.6, 0, 2.05), .24, .32)); bands = mn(bands, mx(np.hypot(y, z - 1.7) - .13, np.abs(np.abs(x + 1) - 2.6) - .12))
    tr = mx(np.hypot(x, z) - .5, np.abs(y) - 2.45)
    out("ae_great_glass", g, {"ae_bronze": mn(mx(d, .01 + 0 * x - 9), tr), "ae_gold": mx(bands, -mx(q - 1.75, 15.2 - x)), "ae_lens": mx(q - 1.8, np.abs(x - 15.3) - .16)}, 9000, 1.2, .6)


def sky_star():
    """The star the sky-rings turn round: a lit sphere in a gilt cage with long and short rays."""
    g = Grid((-8.2, -8.2, -8.2), (8.2, 8.2, 8.2), .12)
    x, y, z = p = g.p
    go = U(torus(p, (0, 0, 0), 4.7, .26), torus(p, (0, 0, 0), 4.7, .26, 0), torus(p, (0, 0, 0), 4.7, .26, 1))
    for d in ((1, 0, 0), (0, 1, 0), (0, 0, 1)):
        for s in (-1, 1):
            go = mn(go, cone(p, tuple(4.4 * s * c for c in d), tuple(8.0 * s * c for c in d), .55, .05))
    for a in range(4):
        t = TAU * (a + .5) / 4
        for e in (-.62, .62):
            v = (math.cos(t) * math.cos(e), math.sin(t) * math.cos(e), math.sin(e))
            go = mn(go, cone(p, tuple(4.0 * c for c in v), tuple(6.2 * c for c in v), .34, .05))
    out("ae_sky_star", g, {"ae_gold": go, "ae_lens": np.sqrt(x * x + y * y + z * z) - 3.9}, 6000, .8, .5)


def sky_ring():
    """One twenty-fourth of a sky-ring, 31 m in radius; the ring lies in the x-y plane and this piece straddles +X."""
    g = Grid((29.6, -4.3, -1.8), (32.6, 4.3, 1.8), .065)
    x, y, z = p = g.p
    q = np.hypot(x, y); a = np.arctan2(y, x)
    lim = np.abs(a) * 31 - TAU / 48 * 31 - .01
    az = np.abs(z)
    band = mx(mx(np.abs(q - 31) - .5, az - 1.3), lim)
    tick = np.abs(((a * 31 / (TAU * 31 / 24) * 6 + 50) % 1) - .5) * (TAU * 31 / 144)
    go = mn(mx(np.abs(q - 31) - .72, np.abs(az - 1.3) - .32), mx(mx(np.abs(q - 31) - .6, az - 1.3), tick - .16))
    go = mx(go, lim)
    go = mn(go, np.sqrt((q - 31) ** 2 * .7 + y ** 2 + z ** 2) - 1.3)
    out("ae_sky_ring", g, {"ae_bronze": band, "ae_gold": go}, 900, .5, .2)


JOBS = {"shrubs": shrubs, "sky_star": sky_star, "sky_rib": sky_rib, "sky_stage": sky_stage, "sky_dome": sky_dome, "great_glass": great_glass, "sky_ring": sky_ring, "regulator": regulator, "meridian": meridian, "stoa": lambda: stoa("ae_stoa"), "stoa_b": lambda: stoa("ae_stoa_b", True), "tent": tent, "waymark": waymark, "liftshed": liftshed, "heath": heath,
        "spire_a": lambda: spire("ae_spire_a", 15, 74, 3, .35), "spire_b": lambda: spire("ae_spire_b", 19, 58, 11, -.3), "spire_c": lambda: spire("ae_spire_c", 19, 88, 23, .4)}
for _i in range(3):
    JOBS["spire_d"] = lambda: spire("ae_spire_d", 18, 70, 31, .12, True)
    JOBS["thorn_%d" % _i] = lambda i=_i: windtree(i)
for _r in ("cistern", "gallery", "cell", "archive", "north", "reliquary", "south", "charts"):
    JOBS["room_" + _r] = lambda q=_r: rooms(q)

if __name__ == "__main__":
    for j in sys.argv[sys.argv.index("--") + 1].split(","):
        clear()
        try:
            JOBS[j]()
            print("K2 OK", j)
        except Exception:
            import traceback
            traceback.print_exc()
            print("K2 FAIL", j)
