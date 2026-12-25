"""Hero landmarks of the Sanctuary (environment overhaul 2, 2026-12): the Order of Seven Blades.

  blender -b --factory-startup --python tools/blender/build_hero_set.py -- <job>[,<job>...]

Distance-field sculpture, original designs. Writes rl_* GLBs beside the other region landmarks.
Front is +Y (Godot -Z at yaw 0). ik_* materials are bound by scripts/world/interior_art.gd.
"""
import math
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_region_landmarks as rl
from build_interior_kit import BIG, R, cb, clear, hcyl, out
from sculpt import Grid, box, cone, courses, cyl, ell, fbm, lathe, noise, S, sstep, torus, U, weather

cb.COL.update({"ik_bronze": ("#6f5a38", .5, .7), "ik_slate": ("#6d747a", .9, 0), "ik_verdigris": ("#4d7a6a", .6, .5),
               "ik_shingle": ("#4c4436", .9, 0), "ik_crimson": ("#6d1420", .9, 0), "ik_gold": ("#c9a04a", .35, .8), "ik_goldtree": ("#ffc85a", .4, .3), "ik_violet": ("#6a3fb0", .3, 0), "ik_thatch": ("#6a6a3a", .95, 0), "ik_window": ("#ffd58a", .4, 0)})
mx, mn = np.maximum, np.minimum


def sword(x, z, L, w, kind):
    """2D field of a founder's sword, point down at z=0, blade L long. Each founder has a guard."""
    ax = np.abs(x)
    t = np.clip(z / L, 0, 1)
    half = w * np.interp(t, [0, .12, .8, 1], [0, .8, 1, 1.08])
    if kind == 5:
        half = half * (1 + .16 * np.sin(z * 9 / L * 2))
    d = mx(ax - half, mx(-z, z - L))
    g = L
    if kind == 0:
        gd = mx(np.abs(z - g) - w * .35, ax - w * 3.2)
    elif kind == 1:
        gd = mx(np.abs(np.hypot(x, z - g - w * 2.6) - w * 2.8) - w * .3, z - g - w * 1.6)
    elif kind == 2:
        gd = mx(np.abs(np.hypot(x, z - g + w * 2.6) - w * 2.8) - w * .3, g - w * 1.6 - z)
    elif kind == 3:
        gd = np.abs(np.hypot(x, z - g) - w * 2.1) - w * .32
    elif kind == 4:
        gd = np.abs(z - g - .35 * mx(ax - w, 0)) - w * .3 * (1.2 - ax / (w * 4))
        gd = mx(gd, ax - w * 3.6)
    elif kind == 5:
        gd = mn(mx(np.abs(z - g) - w * .28, ax - w * 2.2), np.hypot(ax - w * 2.4, z - g) - w * .55)
    else:
        gd = mx(np.abs(z - g - .22 * ax) - w * .33, ax - w * 2.9)
    grip = mx(ax - w * .33, np.abs(z - g - w * 2.4) - w * 2.3)
    pom = np.hypot(x, z - g - w * 5.1) - w * .75
    return U(d, gd, grip, pom)


def monolith(i):
    """A blade-shaped stele, 9.6 m: stepped foot, chamfered shaft, the founder's sword in a niche."""
    H = 9.6
    g = Grid((-1.35, -1.05, -.1), (1.35, 1.05, H + .15), .042)
    x, y, z = p = g.p
    ax, ay = np.abs(x), np.abs(y)
    w = np.interp(z, [0, 1.0, 6.8, 8.2, 9.4], [.92, .84, .74, .6, .02])
    dp = np.interp(z, [0, 1.0, 8.0, 9.4], [.62, .54, .42, .1])
    body = mx(mx(ax - w, ay - dp), (ax * .62 + ay * .78) - (w * .62 + dp * .78) * .86)
    body = body + courses(x + y, z, 1.6, 1.15, .02, .016, .008, 3 + i)
    ped = U(box(p, (0, 0, .22), (1.28, .98, .3), .05), box(p, (0, 0, .7), (1.12, .82, .22), .05), box(p, (0, 0, 1.02), (1.0, .7, .08), .03))
    collar = mx(mx(ax - w - .09, ay - dp - .09), np.abs(z - 6.95) - .13)
    collar = mn(collar, mx(mx(ax - w - .05, ay - dp - .05), np.abs(z - 6.6) - .05))
    lan = np.where(z > 5.6, np.hypot(ax + .32, z - 5.6) - .86, ax - .54)
    lan = mx(lan, 1.5 - z)
    d = U(mx(body, -z), ped, collar)
    for sg in (1, -1):
        yy = y * sg
        d = mx(d, -mx(lan, dp - .17 - yy))
        rim = mx(np.abs(lan - .03) - .035, np.abs(yy - dp) - .05)
        d = mn(d, rim)
        sw = sword(x, z - 1.75, 3.1 if i != 6 else 2.2, .15, i)
        d = mn(d, mx(sw, np.abs(yy - dp + .17) - .11) * .9)
    rs = np.random.RandomState(i)
    if i == 6:          # the Seventh's stone was struck through
        d = mx(d, (z - 6.2 + .55 * x - .3 * y) * .85 + .5 * (noise(x, y, z, .6, 3) - .5))
        d = mx(d, -(np.abs(x * .8 + z * .5 - 2.2 + .3 * noise(x, y, z, .7, 5)) - .035))
    else:
        c = (rs.choice([-1, 1]) * .7, .3, rs.uniform(4.5, 7.5))
        d = mx(d, -(ell(p, c, (.35, .5, .5)) + .25 * noise(x, y, z, .3, i)))
    out("rl_blade_%d" % i, g, {"ik_stone": weather(p, d, .05, 5 + i, .006)}, 7500, 1.4, .8)


def dais():
    """The oath floor: three shallow rings, 14.4 m across, seven channels and the founders' marks."""
    g = Grid((-7.4, -7.4, -.12), (7.4, 7.4, .72), .06)
    x, y, z = p = g.p
    r = np.hypot(x, y)
    a = np.arctan2(x, y)
    sec = math.tau / 7
    fa = ((a + sec / 2) % sec) - sec / 2
    d = BIG
    for ro, h in ((7.2, .16), (6.35, .31), (5.5, .46)):
        d = mn(d, mx(r - ro, z - h))
    d = mx(d, -z - .05)
    def cutg(f, dep, top):
        return mx(f, top - dep - z)
    joint = BIG
    for ro, n, top in ((7.2, 42, .16), (6.35, 35, .31)):
        s2 = math.tau / n
        f2 = np.abs(((a + s2 / 2) % s2) - s2 / 2) * r
        joint = mn(joint, mx(cutg(f2 - .022, .05, top), mx(r - ro - .1, ro - .86 - r)))
    d = mx(d, -joint)
    for rr, w in ((5.25, .03), (4.75, .03), (3.55, .05), (3.35, .025)):
        d = mx(d, -cutg(np.abs(r - rr) - w, .05, .46))
    d = mx(d, -cutg(mx(np.abs(fa) * r - .13, 3.6 - r), .07, .46))
    # script between the rings: short upright cuts of varying length, in seven phrases
    s3 = math.tau / 98
    k = np.floor(a / s3)
    f3 = np.abs(a - (k + .5) * s3) * r
    ln = .1 + .1 * np.abs(np.sin(k * 2.3))
    d = mx(d, -cutg(mx(mx(f3 - .03, np.abs(r - 5.0 - .05 * np.sin(k * 1.7)) - ln), .22 - np.abs(fa) * r), .045, .46))
    dx, dy = np.sin(fa) * r, np.cos(fa) * r
    f4 = ((a) % sec) - sec / 2
    d = mx(d, -cutg(sword(np.sin(f4) * r, 4.45 - np.cos(f4) * r + 0 * z, .55, .05, 0), .04, .46))
    br = mx(mx(np.abs(fa) * r - .085, mx(3.7 - r, r - 7.0)), np.abs(z - np.where(r < 5.5, .425, np.where(r < 6.35, .275, .125))) - .02)
    br = mn(br, mx(np.abs(r - 3.45) - .05, np.abs(z - .43) - .035))
    out("rl_dais", g, {"ik_stone": weather(p, d, .03, 5, .004), "ik_bronze": br}, 15000, .3, .35)


def sunburst():
    """Seven blades fan from a carved sun, 11 m across, standing against a wall."""
    g = Grid((-5.8, -.3, -1.7), (5.8, .75, 6.3), .06)
    x, y, z = p = g.p
    r = np.hypot(x, z)
    a = np.arctan2(x, z)
    d = mx(r - 1.5, np.abs(y) - .34)
    d = mn(d, np.hypot(r - 1.5, y - .3) - .13)
    d = mn(d, np.hypot(r - 1.0, y - .34) - .07)
    d = mn(d, ell(p, (0, .3, 0), (.62, .3, .62)))
    ray = mx(np.abs(((a + math.pi / 21) % (math.tau / 21)) - math.pi / 21) * r - .07, mx(r - 1.42, 1.06 - r))
    d = mn(d, mx(ray, np.abs(y - .3) - .1))
    br = BIG
    for i in range(7):
        t = (i - 3) * .5
        u = x * math.cos(t) - z * math.sin(t)
        v = x * math.sin(t) + z * math.cos(t)
        L = 4.5 - .16 * abs(i - 3)
        s = sword(u, 1.5 + L - v, L, .27, i)
        if i == 5:
            s = mx(s, v - 3.6 + .4 * u + .4 * noise(x, y, z, .4, 2))
        prof = .22 - np.abs(u) * .45
        d = mn(d, mx(s, np.abs(y) - prof) * .85)
        br = mn(br, mx(np.abs(u) - .03, mx(np.abs(y - .22) - .03, np.abs(v - 3.0) - .9)))
    band = mx(mx(np.abs(r - 3.1) - .14, np.abs(y) - .13), -.3 - z)
    d = mn(d, band)
    out("rl_sunburst", g, {"ik_stone": weather(p, d, .05, 8, .006), "ik_bronze": br}, 15000, .1, .6)


def crown_gate():
    """The gate of the pass: twin buttressed piers 17 m high under an arch broken at its crown."""
    g = Grid((-14.2, -3.2, -1.2), (14.2, 3.2, 21.2), .125)
    x, y, z = p = g.p
    ax, ay = np.abs(x), np.abs(y)
    q = (ax, y, z)
    qa = (ax, ay, z)
    cj = courses(x + y * .9, z, 1.9, .82, .05, .05, .028, 4)
    base = U(box(q, (7.8, 0, .1), (3.0, 2.75, 1.3), .1), box(q, (7.8, 0, 1.75), (2.75, 2.45, .4), .12), box(q, (7.8, 0, 2.35), (2.55, 2.25, .22), .08))
    tap = np.interp(z, [2, 14], [2.35, 2.05])
    shaft = mx(mx(np.abs(ax - 7.8) - tap, ay - tap * .82), mx(1.5 - z, z - 14.4)) + cj
    rec = np.where(z > 10.4, np.hypot(np.abs(ax - 7.8) + .9, z - 10.4) - 1.95, np.abs(ax - 7.8) - 1.05)
    shaft = mx(shaft, -mx(mx(rec, 3.2 - z), 1.35 - ay))
    rim = mx(mx(np.abs(rec - .08) - .1, 3.1 - z), np.abs(ay - 1.72) - .16)
    sw = sword(ax - 7.8, z - 3.7, 5.2, .3, 4)
    sw = mx(sw, np.abs(ay - 1.35) - .26 + np.abs(ax - 7.8) * .25)
    cols = BIG
    for sx in (-1, 1):
        c = (7.8 + sx * 2.05, 1.75, 0)
        cols = mn(cols, lathe(qa, c, [(2.3, .52), (2.7, .52), (2.8, .4), (3.0, .36), (12.9, .32), (13.0, .42), (13.2, .38), (13.8, .62), (14.3, .66)], wave=lambda t, zz: 1 + .05 * np.cos(t * 10) * ((zz > 3) & (zz < 12.9))))
    cap = U(box(q, (7.8, 0, 14.75), (2.75, 2.35, .35), .08), box(q, (7.8, 0, 15.3), (3.0, 2.6, .24), .06), box(q, (7.8, 0, 15.75), (2.6, 2.2, .3), .05))
    # blade finials, one snapped
    fin = mx(mx(np.abs(ax - 7.8) - np.interp(z, [16, 18.5, 20.8], [.75, .6, .02]), ay - np.interp(z, [16, 20.8], [.6, .1])), 15.8 - z)
    fin = np.where(x > 0, mx(fin, z - 18.1 + .7 * (x - 7.8) + .5 * noise(x, y, z, .8, 2)), fin)
    # outer buttresses stepping down into the mountain
    but = BIG
    for i, (cx, w, h) in enumerate(((11.1, .9, 11.0), (12.6, .8, 7.0), (13.6, .55, 4.0))):
        b = mx(mx(np.abs(ax - cx) - w, ay - 1.5 + .15 * i), z - h - (13.5 - ax) * .55)
        but = mn(but, b + cj * .8)
    # voussoirs: individually cut, the crown fallen out
    zc, ri = 10.2, 5.45
    rr = np.hypot(ax + 1.4, z - zc)
    th = np.arctan2(z - zc, ax + 1.4)
    sec = .155
    kk = np.floor(th / sec)
    ft = np.abs(th - (kk + .5) * sec) * rr
    rs = np.random.RandomState(5).rand(40)
    ko = rs[(kk.astype(int) + (x > 0) * 13) % 40]
    arch = mx(mx(rr - 8.55 - .28 * ko, 6.85 - .1 * ko - rr), mx(ay - 1.45 - .16 * ko, ft - (sec * rr * .5 - .035)))
    arch = mx(arch, mx(-th, 0 * z - 1))
    arch = mx(arch, np.where(x > 0, th - 1.02, th - 1.33))
    mold = mx(np.abs(rr - 8.0) - .16, mx(np.abs(ay - 1.62) - .14, np.where(x > 0, th - .98, th - 1.28)))
    mold = mx(mold, -th)
    fill = mx(mx(mx(8.4 - rr, ax - 6.4), ay - 1.1), mx(10.2 - z, z - 14.4 - (ax - 6) * .9 - .5 * noise(x, y, z, 1.2, 4))) + cj
    d = U(base, shaft, rim, sw, cols, cap, fin, but, arch, mold, fill)
    d = mx(d, -(ell(p, (-9.8, 2.0, 6.0), (1.2, 1.0, 1.8)) + .6 * noise(x, y, z, .7, 9)))
    d = mx(d, -(ell(p, (10.4, 2.2, 13.8), (1.6, 1.1, 1.5)) + .7 * noise(x, y, z, .8, 6)))
    br = BIG
    for sx in (0,):
        br = mx(np.abs(np.hypot(ax - 7.8, z - 11.0) - .62) - .07, np.abs(ay - 1.62) - .07)
    out("rl_crown_gate", g, {"ik_stone": weather(p, d, .13, 5, .014), "ik_bronze": br}, 26000, 2.6, 1.6)


def round_base():
    """The Pilgrims' Round: a 17 m platform cut with four rings, radial tracks and bronze rails."""
    g = Grid((-8.7, -8.7, -.5), (8.7, 8.7, .95), .075)
    x, y, z = p = g.p
    r = np.hypot(x, y)
    a = np.arctan2(x, y)
    d = BIG
    for ro, h in ((8.4, .12), (7.2, .28), (5.9, .44), (3.0, .62), (1.9, .82)):
        d = mn(d, mx(r - ro, z - h))
    d = mx(d, -.45 - z)
    top = np.where(r < 1.9, .82, np.where(r < 3.0, .62, np.where(r < 5.9, .44, np.where(r < 7.2, .28, .12))))
    c = lambda f, dep=.07: mx(f, top - dep - z)
    for ro, n in ((8.4, 40), (7.2, 32), (5.9, 24)):
        s = math.tau / n
        f = np.abs(((a + s * .5 * (n == 32) + s / 2) % s) - s / 2) * r
        d = mx(d, -mx(c(f - .028), mx(r - ro - .1, ro - 1.25 - r)))
    s8 = math.tau / 7
    f8 = ((a + s8 / 2) % s8) - s8 / 2
    tr = mx(np.abs(f8) * r - .34, mx(3.05 - r, r - 7.1))
    d = mx(d, -c(tr, .1))
    for rr in (3.3, 4.1, 5.2, 6.5):
        d = mx(d, -c(np.abs(r - rr) - .045))
    s9 = math.tau / 84
    f9 = np.abs(((a + s9 / 2) % s9) - s9 / 2) * r
    k9 = np.floor(a / s9 + .5)
    tick = mx(f9 - .03, np.abs(r - 4.65) - (.16 + .2 * (np.abs(k9 % 6) < .5)))
    d = mx(d, -mx(c(tick, .05), .42 - np.abs(f8) * r))
    glyph = sword(np.sin(((a % s8) - s8 / 2)) * r, 6.95 - np.cos((a % s8) - s8 / 2) * r, .7, .06, 3)
    d = mx(d, -c(glyph, .05))
    br = BIG
    for sg in (-1, 1):
        br = mn(br, mx(mx(np.abs(np.abs(f8) * r - .23) - .045, mx(3.05 - r, r - 7.0)), np.abs(z - top + .03) - .05))
    br = mn(br, mx(np.abs(r - 4.1) - .05, np.abs(z - .43) - .04))
    br = mn(br, mx(np.abs(r - 2.45) - .16, np.abs(z - .62) - .06) - .03 * (np.cos(a * 40) > 0))
    out("rl_round_base", g, {"ik_stone": weather(p, d, .04, 5, .006), "ik_bronze": br}, 17000, .4, .4)


def pylon():
    """A buttress pier of the Round, 7.4 m, whose bronze arm carries the outer ring's bearing."""
    g = Grid((-1.2, -1.5, -.6), (1.2, 4.3, 8.0), .055)
    x, y, z = p = g.p
    ax = np.abs(x)
    b = U(box(p, (0, 0, 0), (1.1, 1.3, .55), .06), box(p, (0, 0, .75), (.95, 1.1, .22), .05))
    lean = y - .1 * z * 0 - .5 * sstep(3.2, 6.6, z)
    dep = np.interp(z, [.8, 6.4], [.95, .62])
    sh = mx(mx(ax - np.interp(z, [.8, 6.4], [.72, .56]), np.abs(lean) - dep), mx(.7 - z, z - 6.4)) + courses(x + y, z, 1.1, .62, .025, .018, .01, 6)
    sh = mx(sh, -mx(mx(ax - .34, dep - .16 - lean), mx(1.4 - z, z - 5.4)))
    sh = mn(sh, mx(sword(x, z - 1.7, 2.5, .11, 3), np.abs(lean - dep + .12) - .1))
    cp = U(box((x, lean, z), (0, 0, 6.55), (.78, .85, .18), .04), box((x, lean, z), (0, 0, 6.9), (.9, .98, .14), .03), box((x, lean, z), (0, 0, 7.25), (.6, .7, .25), .06))
    q = (x, y - 1.2, z - 6.0)
    arm = mx(mx(ax - .13, np.abs(z - 5.75 + .32 * np.sin(np.clip((y - .6) / 2.8, 0, 1) * math.pi) * -1) - .16), mx(.4 - y, y - 3.6))
    brk = cone(p, (0, .9, 4.2), (0, 2.5, 5.75), .09, .09)
    yoke = mx(np.abs(np.hypot(y - 3.7, z - 5.75) - .36) - .1, ax - .24)
    bolts = BIG
    for zz in (4.2, 5.75):
        bolts = mn(bolts, hcyl(p, (0, .95, zz), .3, .14, 1))
    wt = lathe(p, (0, 2.0, 3.6), [(0, .1), (.12, .3), (.95, .34), (1.1, .12), (1.2, .05), (2.05, .05)])
    out("rl_pylon", g, {"ik_stone": weather(p, U(b, sh, cp), .05, 5, .006), "ik_bronze": U(arm, brk, yoke, bolts, wt)}, 9000, 1.0, .7)


def housing():
    """A half-sunk gear train in its stone case: the Round's drive."""
    g = Grid((-1.75, -1.1, -.4), (1.75, 1.1, 2.7), .042)
    x, y, z = p = g.p
    ax, ay = np.abs(x), np.abs(y)
    case = mx(mx(np.where(z > .9, np.hypot(x, z - .9) - 1.62, ax - 1.62), ay - .86), -.35 - z)
    slot = mx(np.hypot(x, z - .9) - 1.3, ay - .4)
    case = mx(case, -slot)
    case = mx(case, -mx(np.hypot(x, z - .9) - .95, .72 - ay)) + courses(x, z, .9, .5, .02, .012, .008, 3) * (z < 1)
    rim = mx(np.abs(np.hypot(x, z - .9) - 1.04) - .06, np.abs(ay - .86) - .06)
    ft = box(p, (0, 0, -.1), (1.72, 1.02, .28), .05)
    a = np.arctan2(x, z - .9)
    rr = np.hypot(x, z - .9)
    gear = mx(rr - 1.42 - .1 * np.clip(np.cos(a * 22) * 3, -1, 1), np.abs(y) - .16)
    gear = mx(gear, -mx(mx(rr - 1.05, .42 - rr), .12 - np.abs(np.sin(a * 2.5)) * rr))
    axle = U(hcyl(p, (0, 0, .9), .2, 2.0, 1), hcyl(p, (0, 0, .9), .36, 1.66, 1), mx(np.abs(rr - .62) - .05, np.abs(ay - .76) - .06))
    out("rl_housing", g, {"ik_stone": weather(p, U(case, rim, ft), .05, 7, .006), "ik_bronze": U(gear, axle)}, 8000, .7, .6)


def seal_housing():
    """The cradle round a Living Seal: a stone collar in six blocks, bronze clamps and pins."""
    g = Grid((-1.95, -1.95, -.06), (1.95, 1.95, 1.75), .04)
    x, y, z = p = g.p
    r = np.hypot(x, y)
    a = np.arctan2(x, y)
    s = math.tau / 6
    f = ((a + s / 2) % s) - s / 2
    u, v = np.sin(f) * r, np.cos(f) * r
    foot = mx(mx(r - 1.88, 1.2 - r), z - .16)
    foot = mn(foot, mx(mx(r - 1.72, 1.2 - r), z - .3))
    post = mx(mx(np.abs(u) - np.interp(z, [.2, 1.2], [.33, .24]), np.abs(v - 1.48) - np.interp(z, [.2, 1.2], [.26, .18])), z - 1.3)
    post = mn(post, box((u, v, z), (0, 1.46, 1.36), (.33, .27, .09), .02))
    post = mx(post, -mx(np.abs(u) - .13, mx(1.62 - v, np.abs(z - .78) - .33)))
    d = U(foot, post) + .01 * noise(x, y, z, .2, 3)
    d = mx(d, -mx(np.abs(np.abs(r - 1.55) - .1) - .02, .27 - z) * 1.0 - 0)
    clamp = box((u, v, z), (0, 1.25, 1.5), (.09, .3, .06), .015)
    clamp = U(clamp, box((u, v, z), (0, 1.0, 1.42), (.07, .06, .12), .01), cyl((u, v, z), (0, 1.5, 1.44), .1, .2))
    pin = hcyl((u, v, z), (0, 1.72, .78), .09, .14, 1)
    ring = torus(p, (0, 0, .34), 1.3, .05)
    out("rl_seal_housing", g, {"ik_stone": weather(p, d, .03, 5, .004), "ik_metal": U(clamp, pin, ring)}, 9000, .5, .4)


def dial_frame():
    """The regulator's case: a great stone surround with counterweight shafts either side."""
    g = Grid((-4.9, -.35, -.05), (4.9, 1.15, 7.4), .058)
    x, y, z = p = g.p
    ax = np.abs(x)
    r = np.hypot(x, z - 4.15)
    ring = mx(mx(r - 3.05, 2.25 - r), y - .62) + .045 * (np.abs(((np.arctan2(x, z - 4.15) + 9) % (math.tau / 18)) - math.tau / 36) * r > math.tau / 36 * r - .035)
    lip = U(np.hypot(r - 3.05, y - .62) - .13, np.hypot(r - 2.3, y - .62) - .1)
    pier = mx(mx(np.abs(ax - 4.0) - .72, y - .55), z - 6.4) + courses(x, z, .8, .52, .025, .018, .01, 5)
    pier = mx(pier, -mx(mx(np.abs(ax - 4.0) - .36, .12 - y), mx(1.0 - z, z - 5.8)))
    cap = U(box((ax, y, z), (4.0, .15, 6.55), (.88, .62, .14), .03), box((ax, y, z), (4.0, .15, 6.85), (.98, .72, .12), .03), box((ax, y, z), (4.0, .15, .3), (.9, .72, .36), .05))
    sill = mx(mx(ax - 3.4, y - .85), mx(z - 1.05, 0 * z - .1 - y)) + courses(x, z, 1.1, .5, .025, .015, .01, 9)
    sill = mx(sill, -mx(np.abs(((x + 50.3) % .6) - .3) - .05, mx(.74 - y, np.abs(z - .55) - .28)))
    ch = mx(np.hypot(np.abs(ax - 4.0), y - .35) - .035, mx(3.2 - z, z - 6.4))
    we = lathe((ax, y, z), (4.0, .35, 1.9), [(0, .08), (.1, .27), (1.0, .3), (1.15, .12), (1.35, .06)])
    st = U(ring, lip, pier, cap, sill)
    out("rl_dial_frame", g, {"ik_stone": weather(p, mx(st, -.3 - y), .05, 5, .006), "ik_metal": U(ch, we)}, 14000, .7, .6)


def crown():
    """The Order's crown, hung over the oath floor: seven blades on a ring, the seventh gone."""
    g = Grid((-3.0, -3.0, -1.5), (3.0, 3.0, 3.1), .05)
    x, y, z = p = g.p
    r = np.hypot(x, y)
    a = np.arctan2(x, y)
    s = math.tau / 7
    k = np.round(a / s).astype(int) % 7
    f = ((a + s / 2) % s) - s / 2
    band = mx(np.abs(r - 2.4) - .07, np.abs(z) - .24)
    band = U(band, torus(p, (0, 0, .24), 2.4, .09), torus(p, (0, 0, -.24), 2.4, .09))
    u = np.sin(f) * r
    v = np.cos(f) * r - 2.4
    w = np.interp(z, [-1.3, -.2, 1.6, 2.5], [.02, .26, .2, .01])
    b = mx(np.abs(u) - w, np.abs(v) - .1 * (1 - np.abs(u) / (w + .02)) - .015)
    b = np.where(k == 3, mx(b, z - .55 + u), b)
    st = np.hypot(np.hypot(u, v - .02), z) - .17
    ch = mx(np.hypot(u, v + (z - .3) * .62) - .03, mx(.2 - z, z - 3.05))
    ch = np.where((k == 0) | (k == 2) | (k == 5), ch, BIG)
    out("rl_crown", g, {"ik_bronze": U(band, b, st, ch)}, 9000, 0, .5)


def ring_channel():
    """A shallow water ring cut in paving, r 7.7-9.3, bridged by a slab on each axis."""
    g = Grid((-9.6, -9.6, -.2), (9.6, 9.6, .32), .08)
    x, y, z = p = g.p
    r = np.hypot(x, y)
    a = np.arctan2(x, y)
    n = 36
    s = math.tau / n
    k = np.floor(a / s).astype(int) % n
    f = np.abs(((a + 9 * s) % s) - s / 2) * r
    h = np.random.RandomState(3).rand(n)[k]
    kerb = mx(np.abs(np.abs(r - 8.5) - .68) - .22, z - .15 - .05 * h)
    kerb = mx(kerb, f - (s * r * .5 - .025))
    bed = mx(np.abs(r - 8.5) - .7, z + .08)
    q = np.minimum(np.abs(x), np.abs(y))
    br = mx(mx(q - 1.25, np.abs(r - 8.5) - 1.05), z - .2) - .0
    br = mx(br, -mx(np.abs(np.abs(q) - .42) - .015, .15 - z))
    d = U(kerb, bed, br)
    gone = (h > .9)
    d = np.where(gone, mx(d, z - .02), d)
    out("rl_ring_channel", g, {"ik_stone": weather(p, d, .05, 5, .008)}, 9000, .3, .4)


def lancet(u, z, half, spring, rise=1.6):
    """2D pointed opening: half width, springing height."""
    r = half * rise
    return np.where(z > spring, np.hypot(np.abs(u) + r - half, z - spring) - r, np.abs(u) - half)


def watchtower():
    """The Northern Watchtower's skin: battered base, outside stair, stair turret and broken belfry."""
    g = Grid((-7.0, -6.9, -1.6), (6.3, 6.9, 25.0), .105)
    x, y, z = p = g.p
    ax, ay = np.abs(x), np.abs(y)
    m = mx(ax, ay)
    cj = courses(np.where(ax > ay, y, x), z, 1.25, .56, .035, .03, .02, 8)
    bat = np.interp(z, [-1.6, 0, 2.2, 13], [.95, .8, .5, .36])
    wall = mx(mx(m - 4.2 - bat, 4.14 - m), mx(-1.6 - z, z - 13.1)) + cj
    # corner buttresses, stepping in
    bo = np.interp(z, [-1.6, 0, 5.0, 5.35, 9.6, 9.95, 12.6, 13.2], [1.5, 1.4, 1.15, .85, .75, .55, .5, .3])
    cor = mx(mx(mx(np.abs(ax - 4.2) - .95, np.abs(ay - 4.2) - .95), m - 4.2 - bo), mx(4.14 - m, z - 13.2)) + cj * .7
    d = mn(wall, cor)
    # string courses and a corbelled parapet
    for zz, o, h in ((3.6, .62, .13), (8.0, .56, .11), (12.4, .72, .16)):
        d = mn(d, mx(mx(m - 4.2 - o - .1 * (zz - z) / h * 0, 4.14 - m), np.abs(z - zz) - h))
    along = np.where(ax > ay, y, x)
    cb1 = np.abs(((along + 40.4) % .8) - .4) - .17
    d = mn(d, mx(mx(cb1, mx(m - 4.2 - np.interp(z, [11.9, 12.9], [.35, .95]), 4.14 - m)), np.abs(z - 12.55) - .55))
    par = mx(mx(m - 5.2, 4.55 - m), np.abs(z - 13.5) - .62) + cj * .5
    mer = np.abs(((along + 40.0) % 2.0) - 1.0) - .58
    par = mn(par, mx(mx(mx(m - 5.2, 4.6 - m), mer), np.abs(z - 14.4) - .6))
    par = mx(par, z - 13.0 - np.interp(x * .7 - y * .7, [-3, 1.5, 4.5], [2.2, 1.6, .15]) - .5 * noise(x, y, z, .9, 4))
    d = mn(d, par)
    # observation windows: narrow lancets with hoods, paired high up, single below
    for u0, z0, hh, hw in ((0, 4.6, 1.9, .34), (-1.15, 8.9, 1.9, .3), (1.15, 8.9, 1.9, .3)):
        w = mx(lancet(along - u0, z - z0, hw, hh), -(z - z0))
        east = (x > ay) & (u0 == 0)
        w = np.where(east, BIG, w)
        d = mx(d, -mx(w, 4.18 - m))
        hood = mx(mx(np.abs(w - .16) - .08, z0 + hh * .55 - z), mx(m - 4.2 - .72, 4.14 - m))
        sill = mx(mx(np.abs(along - u0) - hw - .28, np.abs(z - z0 + .1) - .09), mx(m - 4.2 - .72, 4.14 - m))
        d = mn(d, np.where(east, BIG, mn(hood, sill)))
    # east door with a stepped pointed frame, the Order's seven blades fanned over it
    door = mx(lancet(y, z, 1.02, 2.1, 1.5), -.4 - z)
    d = mx(d, -mx(door, -x))
    for o, dep in ((.18, 1.15), (.45, 1.0)):
        d = mn(d, mx(mx(np.abs(door - o) - .11, x - 4.2 - dep), mx(4.1 - x, -.3 - z)))
    for sy in (0,):
        d = mn(d, box((x, ay, z), (4.95, 1.62, .3), (.5, .34, .6), .05))
    ez = 5.0
    rr = np.hypot(y, z - ez)
    disc = mx(rr - .5, mx(x - 5.0, 4.1 - x))
    fan = mx(mx(rr - 2.45, mx(x - 4.72, 4.1 - x)), ez - .12 - z)
    fan = mx(fan, 0 * z + 4.1 - x)
    d = mn(d, mn(disc, fan + .02))
    for i in range(7):
        t = (i - 3) * .46
        u = y * math.cos(t) - (z - ez) * math.sin(t)
        v = y * math.sin(t) + (z - ez) * math.cos(t)
        d = mn(d, mx(sword(u, 2.2 - v, 1.6, .1, i), mx(x - 4.92, 4.1 - x)))
    # stair turret on the north-west corner, its cap split
    tx, ty = x + 4.75, y - 4.75
    tr = np.hypot(tx, ty)
    ta = np.arctan2(tx, ty)
    oc = np.cos(((ta + math.pi / 8) % (math.pi / 4)) - math.pi / 8) * tr
    tur = mx(oc - np.interp(z, [-1.6, 1, 18.2], [1.75, 1.5, 1.4]), mx(-1.6 - z, z - 18.4)) + courses(ta * 1.5, z, .9, .56, .03, .022, .014, 3)
    for zz in (3.6, 8.0, 12.4, 15.2, 18.3):
        tur = mn(tur, mx(oc - 1.66, np.abs(z - zz) - .13))
    sl = mx(np.abs(((ta + math.pi / 4) % (math.pi / 2)) - math.pi / 4) * tr - .13, np.abs(((z + .4) % 3.2) - 1.6) - .55)
    tur = mx(tur, -mx(sl, 1.2 - oc))
    roof = mx(oc - np.interp(z, [18.3, 24.6], [1.9, .02]), mx(18.35 - z, z - 24.6)) + .05 * (np.abs(((z * 1.0) % .5) - .25) - .12)
    roof = mx(roof, -mx(ell(p, (-5.6, 5.6, 21.0), (1.3, 1.3, 1.7)), -BIG) - .3 * noise(x, y, z, .6, 3))
    d = U(d, tur, roof)
    # belfry: four piers over the platform, arches standing on the north and west, broken elsewhere
    pier = mx(mx(np.abs(ax - 4.25) - .55, np.abs(ay - 4.25) - .55), mx(13.0 - z, z - 18.6)) + cj * .6
    top = np.where((x > 0) & (y < 0), 14.6, np.where((x > 0) | (y < 0), 17.2, 18.6))
    pier = mx(pier, z - top + .5 * noise(x, y, z, .7, 6))
    ar = mx(mx(mx(np.abs(m - 4.25) - .42, -lancet(along, z - 13, 3.45, 1.3, 1.12)), mx(14.5 - z, z - 18.7)), np.abs(along) - 4.6)
    north, west = (y > ax), (-x > ay)
    lim = np.where(north, along - 3.4 - .6 * noise(x, y, z, .7, 2), np.where(west, -along - 2.6, 9))
    ar = np.where(north | west, mx(ar, lim), BIG) + cj * .5
    cr = mx(mx(mx(np.abs(m - 4.25) - .6, np.abs(z - 18.75) - .16), np.where(north, along - 2.6, np.where(west, -along - 1.8, 9))), 0 * z - 1)
    d = U(d, pier, ar, np.where(north | west, cr, BIG))
    # outside stair on the south wall
    top_s = np.clip((4.6 - x) / 7.4, 0, 1) * 5.2
    step = np.floor(top_s / .26 + .5) * .26
    st = mx(mx(np.abs(y + 5.55) - .95, z - step), mx(-x - 4.7, x - 5.0))
    st = mx(st, -mx(mx(lancet(x + 2.6, z, 1.15, 1.5, 1.4), -y - 9), -z - .2)) + .4 * cj * (z < step - .15)
    lp = mx(mx(np.abs(y + 6.4) - .13, z - step - .75), mx(-x - 4.8, x - 4.6))
    lp = mx(lp, -mx(np.abs(((x + 40) % .74) - .37) - .16, np.abs(z - top_s - .32) - .24))
    lp = mn(lp, mx(mx(np.abs(y + 6.4) - .2, np.abs(z - top_s - .85) - .1), mx(-x - 4.9, x - 4.7)))
    pd = mx(lancet(x + 3.7 + .2, z - 5.2, .62, 1.5, 1.5), 5.1 - z)
    d = U(d, st, lp)
    d = mn(d, mx(mx(np.abs(pd - .12) - .1, np.abs(y + 4.6) - .5), 5.1 - z))
    wood = mx(pd, np.abs(y + 4.72) - .07)
    d = mx(d, -(ell(p, (5.0, -4.8, 11.6), (1.3, 1.5, 2.2)) + .7 * noise(x, y, z, .7, 5)))
    iron = BIG
    for zz in (5.75, 6.7):
        iron = mn(iron, mx(mx(np.abs(x + 3.9) - .6, np.abs(z - zz) - .05), np.abs(y + 4.83) - .06))
    for sy in (-1, 1):   # banner brackets by the door
        iron = mn(iron, box(p, (5.5, 2.75 * sy, 7.35), (.75, .05, .05), .01))
    out("rl_watchtower", g, {"ik_stone": weather(p, d, .1, 5, .012), "ik_wood": wood, "ik_iron": iron}, 30000, 2.2, 1.3)


def balustrade():
    """4 m of the Oathkeeper's balustrade: blades for balusters, a carved post at each end."""
    g = Grid((-2.3, -.32, -.05), (2.3, .32, 1.75), .034)
    x, y, z = p = g.p
    ax = np.abs(x)
    d = U(box(p, (0, 0, .07), (2.0, .2, .09), .02), box(p, (0, 0, .86), (2.0, .19, .075), .03), box(p, (0, 0, .75), (2.0, .12, .05), .01))
    u = ((x + 40.2) % .4) - .2
    au = np.abs(u)
    b = np.interp(z, [.12, .3, .6, .72], [.03, .11, .08, .06])
    d = mn(d, mx(mx(au - b, np.abs(y) - .1 * (1 - .7 * au / .12)), mx(ax - 1.75, np.abs(z - .43) - .33)))
    q = (ax - 2.0, y, z)
    d = U(d, box(q, (0, 0, .5), (.24, .26, .56), .03), box(q, (0, 0, 1.1), (.29, .31, .07), .02))
    d = mx(d, -mx(mx(np.abs(ax - 2.0) - .13, .22 - np.abs(y)), np.abs(z - .55) - .33))
    d = mn(d, mx(sword(ax - 2.0, z - .26, .4, .035, 0), np.abs(np.abs(y) - .22) - .025))
    d = mn(d, mx(np.abs(ax - 2.0) - np.interp(z, [1.15, 1.3, 1.7], [.1, .17, .01]), np.abs(y) - np.interp(z, [1.15, 1.3, 1.7], [.1, .17, .01])) + 0 * z)
    d = mx(d, z - 1.72)
    out("rl_balustrade", g, {"ik_stone": weather(p, d, .025, 5, .004)}, 5200, .3, .25)


def oath_fountain():
    """A ring basin round the Oathkeeper: carved coping, seven blade spouts, bronze lips."""
    g = Grid((-5.1, -5.1, -.1), (5.1, 5.1, 1.75), .06)
    x, y, z = p = g.p
    r = np.hypot(x, y)
    a = np.arctan2(x, y)
    s = math.tau / 7
    f = ((a + s / 2) % s) - s / 2
    u, v = np.sin(f) * r, np.cos(f) * r
    d = mx(mx(r - 4.45, 4.05 - r), z - .62)
    d = mn(d, np.hypot(mx(np.abs(r - 4.25) - .28, 0), z - .64) - .09)
    d = mn(d, mx(mx(r - 4.85, 4.05 - r), z - .16))
    d = mn(d, mx(mx(r - 4.1, 3.05 - r), z - .1))
    d = mn(d, mx(mx(r - 3.3, 3.0 - r), z - .75))
    s2 = math.tau / 28
    f2 = np.abs(((a + s2 / 2) % s2) - s2 / 2) * r
    d = mx(d, -mx(mx(np.abs(f2 - .22) - .02, 4.4 - r), mx(.22 - z, z - .5)))
    st = mx(mx(np.abs(u) - np.interp(z, [0, 1.1, 1.7], [.34, .24, .02]), np.abs(v - 3.2) - .17), -z)
    d = mn(d, st)
    d = mn(d, mx(mx(np.abs(u) - .5, np.abs(v - 4.3) - .42), z - .78))
    br = U(hcyl((u, v, z), (0, 3.5, 1.02), .07, .5, 1), mx(np.hypot(u, z - 1.02) - .17, np.abs(v - 3.4) - .03))
    br = mn(br, mx(np.abs(r - 4.25) - .035, np.abs(z - .73) - .02))
    out("rl_oath_fountain", g, {"ik_stone": weather(p, d, .035, 5, .005), "ik_bronze": br}, 13000, .6, .35)


def terrace_set():
    """Stone bench on winged feet; the offering table with its bronze bowl."""
    g = Grid((-1.2, -.4, -.03), (1.2, .5, 1.15), .026)
    x, y, z = p = g.p
    ax = np.abs(x)
    d = U(box(p, (0, 0, .46), (1.1, .3, .055), .03), box((ax, y, z), (.78, 0, .21), (.11, .26, .21), .03), mx(mx(ax - 1.05, np.abs(y + .27 + (z - .5) * .12) - .055), mx(.4 - z, z - .92 - .14 * np.cos(np.clip(x, -1.05, 1.05) * 1.5))))
    d = mx(d, -mx(lancet(((x + 40.2) % .4) - .2, z - .56, .13, .16), mx(ax - .85, .505 - z)))
    out("rl_bench", g, {"ik_stone": weather(p, d, .02, 5, .003)}, 3200, .3, .25)
    clear()
    g = Grid((-1.3, -.75, -.03), (1.3, .75, 1.75), .034)
    x, y, z = p = g.p
    ax = np.abs(x)
    d = U(box(p, (0, 0, .07), (1.05, .55, .09), .02), box(p, (0, 0, .95), (1.15, .62, .08), .03), box(p, (0, 0, .5), (.8, .38, .42), .03))
    d = mx(d, -mx(mx(np.abs(((x + 40) % .5) - .25) - .17, .33 - np.abs(y)), np.abs(z - .5) - .28))
    for k in range(4):
        d = mn(d, mx(sword(x + .75 - k * .5, z - .26, .36, .035, k), np.abs(np.abs(y) - .34) - .03))
    bowl = mx(np.abs(ell(p, (0, 0, 1.5), (.42, .42, .3))) - .025, z - 1.45)
    bowl = U(bowl, cyl(p, (0, 0, 1.09), .13, .24), torus(p, (0, 0, 1.45), .41, .03))
    cn = BIG
    for i, (cx, cy, ch) in enumerate(((-.85, .2, .3), (-.7, -.15, .2), (-.95, -.1, .14), (.8, .15, .24), (.95, -.12, .34), (.68, -.25, .12))):
        cn = mn(cn, cyl(p, (cx, cy, 1.0 + ch / 2), .045, ch))
    out("rl_offering", g, {"ik_stone": weather(p, d, .02, 5, .003), "ik_bronze": bowl, "ik_wax": cn}, 6500, .3, .25)


def panel():
    """A free-standing slab of the seven: each founder's sword in its own arch, the last cut away."""
    g = Grid((-3.0, -.5, -.2), (3.0, .5, 4.6), .05)
    x, y, z = p = g.p
    ax = np.abs(x)
    d = U(box(p, (0, 0, .15), (2.85, .42, .3), .05), box(p, (0, 0, 2.1), (2.65, .24, 1.75), .04), box(p, (0, 0, 3.95), (2.8, .36, .13), .04))
    u = ((x + 3.5 * .72 + 7.2) % .72) - .36
    k = np.clip(np.floor((x + 3.5 * .72) / .72), 0, 6)
    a = mx(mx(lancet(u, z - .75, .28, 2.0, 1.7), .75 - z), ax - 2.5)
    d = mx(d, -mx(a, .13 - np.abs(y)))
    for i in range(7):
        s = sword(x - (i - 3) * .72, z - .95, 1.45, .07, i)
        if i == 6:
            s = mx(s, z - 1.7 + .3 * (x - 2.1))
        d = mn(d, mx(s, np.abs(np.abs(y) - .16) - .06))
    d = mx(d, (z - 4.3) + np.clip(x - .6, 0, 9) * .55 + .6 * noise(x, y, z, .5, 5) - .35)
    out("rl_panel", g, {"ik_stone": weather(p, d, .05, 5, .006)}, 8000, .6, .4)


def reading_table():
    """The archive's round table: a stone foot carved as roots, a great wooden top, open books."""
    g = Grid((-1.75, -1.75, -.03), (1.75, 1.75, 1.6), .036)
    x, y, z = p = g.p
    r = np.hypot(x, y)
    a = np.arctan2(x, y)
    foot = r - np.interp(z, [0, .12, .4, .8], [.95, .75, .42, .7]) - .1 * np.cos(a * 7) * np.interp(z, [0, .4, .8], [1, .3, .6])
    foot = mx(foot, mx(-z, z - .8))
    foot = mn(foot, mx(r - 1.15, z - .1))
    top = mx(r - 1.6, np.abs(z - .88) - .07) + .008 * (np.abs(((x + 40) % .32) - .16) > .152)
    top = mn(top, np.hypot(r - 1.6, z - .88) - .085)
    met = mx(np.abs(r - 1.25) - .03, np.abs(z - .95) - .015)
    parts = {"ik_stone": foot, "ik_wood": top, "ik_metal": met, "ik_paper": BIG + 0 * x, "ik_leather": BIG + 0 * x, "ik_wax": BIG + 0 * x}
    for ang, rad, tw, w in ((.4, .95, .3, .3), (2.3, 1.0, -.4, .34), (4.2, .9, .8, .28)):
        cx, cy = math.sin(ang) * rad, math.cos(ang) * rad
        t = ang + tw
        u, v = (x - cx) * math.cos(t) - (y - cy) * math.sin(t), (x - cx) * math.sin(t) + (y - cy) * math.cos(t)
        cv = .05 * np.abs(np.sin(np.clip(np.abs(u) / w, 0, 1) * math.pi))
        parts["ik_leather"] = mn(parts["ik_leather"], box((u, v, z), (0, 0, .965), (w + .02, .24, .014), .005))
        parts["ik_paper"] = mn(parts["ik_paper"], mx(mx(np.abs(u) - w, np.abs(v) - .22), np.abs(z - 1.0 - cv * .5) - .02 - cv * .5))
    for i, (ang, rad) in enumerate(((1.4, 1.1), (3.3, 1.15), (5.4, 1.05))):
        c = (math.sin(ang) * rad, math.cos(ang) * rad, 0)
        for j in range(3):
            q = (x - c[0], y - c[1], z)
            parts["ik_leather" if j != 1 else "ik_paper"] = mn(parts["ik_leather" if j != 1 else "ik_paper"], box(R(q, (0, 0, 0), .5 * j + i), (0, 0, .99 + j * .085), (.17 - .01 * j, .12, .036), .008))
        parts["ik_wax"] = mn(parts["ik_wax"], cyl(p, (c[0] * .55, c[1] * .55, 1.05), .04, .2 + .06 * i))
    out("ik_reading_table", g, parts, 11000, .2, .25)


def scroll_case():
    """A tall narrow press, 4.7 m: pigeonholes of scrolls, chests below, a carved cresting."""
    g = Grid((-.95, -.05, -.03), (.95, .85, 4.75), .034)
    x, y, z = p = g.p
    ax = np.abs(x)
    d = mx(mx(ax - .85, np.abs(y - .33) - .33), mx(-z, z - 4.0))
    cell = mx(mx(np.abs(((x + 40.0) % .4) - .2) - .17, ax - .8), mx(np.abs(((z - 1.2) % .4) - .2) - .17, mx(1.2 - z, z - 3.62)))
    d = mx(d, -mx(cell, .12 - y))
    d = mx(d, -mx(mx(np.abs(ax - .41) - .36, np.abs(z - .6) - .42), .6 - y))
    d = U(d, box(p, (0, .36, 1.1), (.9, .42, .05), .015), box(p, (0, .36, .06), (.92, .4, .08), .02), box(p, (0, .36, 3.85), (.92, .42, .09), .02))
    cr = mx(mx(ax - .8, np.abs(y - .4) - .08), mx(3.9 - z, z - 4.05 - .55 * np.exp(-(x / .45) ** 2) - .2 * np.exp(-((ax - .7) / .12) ** 2)))
    d = mn(d, cr)
    rs = np.random.RandomState(4)
    sc = BIG + 0 * x
    tx = BIG + 0 * x
    for i in range(4):
        for j in range(6):
            if rs.rand() < .22:
                continue
            cx, cz = -.6 + i * .4, 1.4 + j * .4
            for q in range(rs.randint(2, 5)):
                o = (cx + rs.uniform(-.1, .1), .42 + rs.uniform(0, .18), cz - .12 + .075 * (q % 3))
                sc = mn(sc, hcyl(p, o, .048, .42, 1, .01))
                tx = mn(tx, hcyl(p, (o[0], o[1] + .1, o[2]), .053, .04, 1, .005))
    mt = BIG
    for sx in (-.41, .41):
        mt = mn(mt, np.hypot(np.hypot(x - sx, z - .6) - .07, y - .63) - .016)
    out("ik_scroll_case", g, {"ik_wood": d, "ik_paper": sc, "ik_cloth": tx, "ik_metal": mt}, 12000, .2, .25)


def case_fallen():
    """A bookcase that came down: broken carcase on its face, books spilled out before it."""
    g = Grid((-1.9, -1.7, -.03), (1.9, 1.6, 1.35), .036)
    x, y, z = p = g.p
    q = R((x, y - .4, z), (0, 0, .5), .34, 1)
    u, v, w = q
    d = box((u, v, w), (0, 0, .5), (1.35, .85, .2), .02)
    d = mx(d, -mx(mx(np.abs(((u + 40) % .62) - .31) - .27, np.abs(v) - .78), w - .62))
    d = mx(d, (u - 1.0) + .5 * v + .3 * noise(x, y, z, .3, 3))
    d = mn(d, box(R((x, y, z), (1.3, .5, .12), .5, 2), (1.3, .5, .1), (.5, .12, .03), .01))
    parts = {"ik_wood": d, "ik_leather": BIG + 0 * x, "ik_paper": BIG + 0 * x, "ik_cloth": BIG + 0 * x}
    rs = np.random.RandomState(9)
    for i in range(26):
        c = (rs.uniform(-1.6, 1.6), rs.uniform(-1.5, -.2), .05 + .07 * (i % 3) * (rs.rand() < .5))
        t = rs.uniform(0, 3.1)
        b = R(p, c, t, 2)
        hw, hd = rs.uniform(.12, .17), rs.uniform(.09, .13)
        key = "ik_leather" if i % 3 else "ik_cloth"
        parts[key] = mn(parts[key], box(b, c, (hw, hd, .035), .006))
        parts["ik_paper"] = mn(parts["ik_paper"], box((b[0] - .012, b[1] - .012, b[2]), c, (hw, hd, .024), .004))
    out("ik_case_fallen", g, parts, 9000, .2, .25)


def balcony_ring():
    """A circular balcony that fills a 10 m square shaft: ribs below, bronze rail, energy inlay."""
    g = Grid((-5.05, -5.05, -1.75), (5.05, 5.05, 1.2), .07)
    x, y, z = p = g.p
    r = np.hypot(x, y)
    m = mx(np.abs(x), np.abs(y))
    a = np.arctan2(x, y)
    d = mx(mx(3.3 - r, m - 5.0), np.abs(z) - .16)
    d = mn(d, mx(mx(np.abs(r - 3.36) - .2, m - 5), np.abs(z + .12) - .3))
    d = mn(d, mx(np.abs(r - 3.2) - .1, np.abs(z + .12) - .07))
    s = math.tau / 16
    f = np.abs(((a + s / 2) % s) - s / 2) * r
    rib = mx(mx(f - .13, 3.3 - r), mx(m - 5.0, mx(z, -.25 - 1.35 * np.clip((r - 3.3) / 1.7, 0, 1) ** 1.6 - z)))
    d = mn(d, rib)
    s2 = math.tau / 32
    f2 = np.abs(((a + s2 / 2) % s2) - s2 / 2) * r
    d = mx(d, -mx(mx(np.hypot(f2, z + .14) - .11, r - 3.24), 0 * z - 1))
    s8 = math.tau / 8
    f8 = np.abs(((a) % s8) - s8 / 2) * r
    d = mn(d, mx(mx(f8 - .13, np.abs(r - 3.45) - .13), np.abs(z - .55) - .58))
    f16 = np.abs(((a) % (s8 / 4)) - s8 / 8) * r
    rail = U(np.hypot(r - 3.45, z - 1.0) - .055, np.hypot(r - 3.45, z - .35) - .035)
    rail = mn(rail, mx(mx(f16 - .03, np.abs(r - 3.45) - .03), np.abs(z - .55) - .45))
    en = mx(np.abs(r - 3.95) - .07, np.abs(z - .15) - .035)
    gone = lambda q: mx(q, -mx(np.abs(a - 2.1) * r - .75, .22 - z))
    out("rl_balcony_ring", g, {"ik_stone": weather(p, d, .04, 5, .006), "ik_metal": gone(rail), "ik_rune": mx(en, m - 4.9)}, 16000, 0, .5)


def shaft_well():
    """The basin at the shaft's foot: a walkable ringed step, a glowing pool eye, four channels."""
    g = Grid((-4.9, -4.9, -.1), (4.9, 4.9, .5), .055)
    x, y, z = p = g.p
    r = np.hypot(x, y)
    a = np.arctan2(x, y)
    d = mx(r - 2.5, z - .12)
    d = mn(d, mx(r - 2.05, z - .24))
    d = mx(d, -mx(r - 1.4, .12 - z))
    d = mn(d, mx(np.abs(r - 1.5) - .12, z - .3))
    q = np.minimum(np.abs(x), np.abs(y))
    ch = mx(mx(np.abs(q - .3) - .1, z - .09), mx(2.4 - r, mx(np.abs(x), np.abs(y)) - 4.8))
    d = mn(d, ch)
    s = math.tau / 24
    f = np.abs(((a + s / 2) % s) - s / 2) * r
    d = mx(d, -mx(mx(f - .02, 1.65 - r), .2 - z))
    for k in range(8):
        t = k * math.pi / 4 + math.pi / 8
        c = (math.sin(t) * 1.83, math.cos(t) * 1.83)
        d = mx(d, -mx(np.abs(np.hypot(x - c[0], y - c[1]) - .1) - .02, .21 - z))
    en = mx(mx(q - .1, z - .04), mx(2.4 - r, mx(np.abs(x), np.abs(y)) - 4.8))
    en = mn(en, mx(np.abs(r - 1.05) - .04, np.abs(z - .13) - .02))
    out("rl_shaft_well", g, {"ik_stone": weather(p, d, .03, 5, .004), "ik_rune": en}, 11000, .3, .3)


def alcove():
    """A timber sleeping alcove, 2.7 m wide: posts, a carved arch, a shelf and drawn-back linen."""
    g = Grid((-1.5, -1.35, -.03), (1.5, 1.35, 3.15), .036)
    x, y, z = p = g.p
    ax = np.abs(x)
    posts = mx(mx(np.abs(ax - 1.3) - .08, np.abs(np.abs(y) - 1.15) - .08), mx(-z, z - 2.75))
    arch = mx(mx(-lancet(x, z, 1.2, 1.75, 1.05), mx(ax - 1.35, np.abs(y - 1.15) - .06)), mx(1.6 - z, z - 2.75))
    head = mx(mx(ax - 1.36, np.abs(y + 1.15) - .04), mx(z - 2.75, .5 - z)) + .012 * (np.abs(((x + 40) % .34) - .17) > .16)
    beam = mx(mx(np.abs(ax - 1.3) - .07, np.abs(y) - 1.2), np.abs(z - 2.68) - .09)
    roof = mx(mx(ax - 1.45, np.abs(y) - 1.3), np.abs(z - 2.82) - .05) + .01 * (np.abs(((x + 40) % .3) - .15) > .14)
    cor = mx(mx(ax - 1.48, np.abs(y - 1.24) - .08), np.abs(z - 2.88) - .11)
    shelf = mx(mx(ax - 1.25, np.abs(y + .98) - .14), np.abs(z - 1.75) - .025)
    side = mx(mx(np.abs(ax - 1.3) - .03, np.abs(y) - 1.1), np.abs(z - .55) - .45)
    fold = .03 * np.sin(y * 22) + .02 * np.sin(y * 9 + z)
    w = np.interp(z, [.15, 1.1, 1.3, 2.6], [.34, .16, .16, .55])
    cur = mx(mx(np.abs(ax - 1.18 + fold) - .02, np.abs(y - 1.05 + w) - w), np.abs(z - 1.38) - 1.24)
    tie = mx(mx(np.abs(ax - 1.18) - .06, np.abs(y - .89) - .17), np.abs(z - 1.2) - .03)
    j = U(cyl(p, (-.8, -.98, 1.87), .08, .22), cyl(p, (-.55, -.98, 1.84), .06, .15), ell(p, (.7, -.98, 1.88), (.1, .1, .12)))
    bk = BIG
    for i in range(4):
        bk = mn(bk, box(p, (-.1 + i * .08, -.98, 1.87), (.032, .1, .1 + .012 * (i % 3)), .005))
    out("ik_alcove", g, {"ik_wood": U(posts, arch, head, beam, roof, cor, shelf, side), "ik_linen": cur, "ik_cloth": tie, "ik_clay": j, "ik_leather": bk}, 10000, .1, .3)


def long_table():
    """The hospice's common table with its benches, laid for a meal nobody finished."""
    g = Grid((-1.75, -1.1, -.03), (1.75, 1.1, 1.25), .032)
    x, y, z = p = g.p
    ax, ay = np.abs(x), np.abs(y)
    w = box(p, (0, 0, .8), (1.65, .45, .04), .015) + .007 * (np.abs(((y + 40) % .22) - .11) > .103)
    w = U(w, box((ax, y, z), (1.25, 0, .4), (.06, .3, .38), .02), box((ax, y, z), (1.25, 0, .04), (.08, .42, .05), .015), box(p, (0, 0, .3), (1.3, .04, .06), .01))
    w = U(w, box((x, ay, z), (0, .85, .45), (1.45, .16, .03), .012), box((ax, ay, z), (1.1, .85, .22), (.04, .13, .22), .012))
    cl = BIG
    met = BIG
    for cx, cy in ((-1.1, .22), (-.3, -.24), (.55, .22), (1.2, -.2)):
        cl = mn(cl, mx(np.abs(ell(p, (cx, cy, .97), (.14, .14, .11))) - .014, z - .95))
        cl = mn(cl, mx(np.hypot(x - cx - .24, y - cy) - .05, np.abs(z - .9) - .07))
    met = mn(met, mx(np.abs(ell(p, (0, 0, 1.05), (.25, .25, .2))) - .02, z - 1.05))
    bread = U(ell(p, (-.72, .02, .88), (.17, .11, .08)), ell(p, (.85, -.02, .88), (.13, .11, .075)))
    lin = mx(mx(np.abs(x) - 1.62, np.abs(y) - .16), np.abs(z - .845) - .012)
    out("ik_long_table", g, {"ik_wood": w, "ik_clay": cl, "ik_iron": met, "ik_leather": bread, "ik_linen": lin}, 9000, .2, .25)


def cellar_arch():
    """An undercroft arch, 10 m span on squat piers, 3.9 m high; the cellar's bones."""
    g = Grid((-5.1, -.6, -.05), (5.1, .6, 4.15), .06)
    x, y, z = p = g.p
    ax, ay = np.abs(x), np.abs(y)
    d = BIG
    for c in (1.75, 4.95):
        d = U(d, mx(mx(np.abs(ax - c) - .3, ay - .32), z - 1.75), mx(mx(np.abs(ax - c) - .42, ay - .44), z - .3), mx(mx(np.abs(ax - c) - .42, ay - .42), np.abs(z - 1.8) - .13))
    e1 = np.hypot(ax, (z - 1.9) * 1.0) - 1.42
    e2 = np.hypot(ax - 3.35, z - 1.9) - 1.28
    sp = mx(mx(-np.minimum(e1, e2), ay - .3), mx(1.9 - z, z - 4.1))
    j = courses(x, z, .55, .3, .02, .012, .012, 2)
    d = mn(d, sp + j)
    ri = mx(mx(np.abs(np.minimum(e1, e2) - .13) - .12, ay - .4), 1.9 - z)
    d = mn(d, ri)
    out("ik_cellar_arch", g, {"ik_stone": weather(p, d, .04, 5, .006)}, 9000, .8, .4)


JOBS = {"b%d" % i: (lambda i=i: monolith(i)) for i in range(7)}
JOBS.update({"dais": dais, "sun": sunburst, "gate": crown_gate, "round": round_base, "pylon": pylon, "housing": housing, "seal": seal_housing, "dial": dial_frame, "crown": crown, "ring": ring_channel, "tower": watchtower, "bal": balustrade, "fount": oath_fountain, "tset": terrace_set, "panel": panel, "rtable": reading_table, "scase": scroll_case, "cfall": case_fallen, "balc": balcony_ring, "well": shaft_well, "alcove": alcove, "ltable": long_table, "carch": cellar_arch})

if __name__ == "__main__":
    for j in sys.argv[sys.argv.index("--") + 1].split(","):
        clear()
        JOBS[j]()
