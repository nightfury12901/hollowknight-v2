"""Outdoor landmarks and skins for both regions (2026-12 completion pass).

  blender -b --factory-startup --python tools/blender/build_region_landmarks.py -- <job>[,<job>...]

Sculpted as distance fields, original designs. Writes rl_* GLBs to assets/environments/region_landmarks/
and .blend sources to assets/blender_sources/region_landmarks/. Front is +Y (Godot -Z at yaw 0).
Materials ik_* are bound by scripts/world/interior_art.gd.
"""
import math
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import build_interior_kit as ik
from build_interior_kit import BIG, R, cb, clear, hcyl, out
from sculpt import Grid, box, cone, courses, cyl, ell, fbm, lathe, noise, S, sstep, torus, U, weather

cb.OUT = os.path.join(HERE, "..", "..", "assets", "environments", "region_landmarks")
cb.SRC = os.path.join(HERE, "..", "..", "assets", "blender_sources", "region_landmarks")
cb.COL.update({"ik_bark": ("#5b4630", .9, 0), "ik_rock": ("#9a8d76", .9, 0)})


def rockify(p, d, amp, s, seed, bed=.55):
    """Bedded, fractured rock: strata ledges plus blocky breaks."""
    x, y, z = p
    a = .62 * x + .78 * y
    b = -.78 * x + .62 * y
    # Broad tilted faces: stepped noise stretched along the joints, two sizes, then a few soft beds.
    n1 = noise(a * .55, b * 1.3, z * .75 + .25 * a, s, seed + 1)
    n2 = noise(a * 1.2, b * .7, z * 1.1 - .2 * b, s * .42, seed + 5)
    st = lambda n, k: (np.floor(n * k) + sstep(.55, 1.0, (n * k) % 1.0)) / k
    d = d - amp * 2.0 * (st(n1, 5) - .5) - amp * .8 * (st(n2, 4) - .5)
    w = (z + .35 * a * .3 + .9 * fbm(x * .4, y * .4, z * .2, s, seed)) / (bed * 2.1)
    seam = sstep(.1, .0, np.abs((w % 1.0) - .5)) * sstep(.42, .6, noise(a * .5, b * .5, z * .2, s, seed + 8))
    return d + amp * .55 * seam + amp * .16 * (noise(x, y, z, s * .14, seed + 2) - .5)


def kneel():
    """The Seventh: a robed founder on one knee, head bowed, both hands resting on nothing."""
    g = Grid((-1.0, -1.05, -.03), (1.0, 1.25, 2.5), .024)
    x, y, z = p = g.p
    ax = np.abs(x)
    d = box(p, (0, .05, .08), (.9, .95, .1), .03)
    robe = S(ell(p, (0, -.3, .62), (.56, .62, .62)), cone(p, (0, -.22, .7), (0, -.02, 1.55), .46, .33), .22)
    fold = .035 * np.sin(np.arctan2(y + .25, x) * 11 + z * 2.2) * sstep(1.5, .5, z)
    robe = robe + fold
    robe = S(robe, cone(p, (.02, -.5, .2), (.0, -.95, .16), .34, .2) + fold, .2)      # train
    kn = S(cone(p, (.24, -.05, .75), (.27, .62, .86), .22, .17), cone(p, (.27, .62, .84), (.27, .6, .22), .16, .13), .08)
    kn = S(kn, ell(p, (.27, .72, .2), (.13, .24, .1)), .05)
    kn2 = S(cone(p, (-.25, -.05, .6), (-.27, .45, .3), .22, .18), cone(p, (-.27, .45, .3), (-.27, -.4, .24), .17, .12), .08)
    b = S(S(robe, kn, .1), kn2, .1)
    sh = S(ell(p, (0, -.02, 1.6), (.44, .27, .24)), b, .12)
    arm = BIG
    for s in (-1, 1):
        arm = np.minimum(arm, S(cone(p, (s * .42, 0, 1.62), (s * .4, .32, 1.26), .15, .115), cone(p, (s * .4, .32, 1.26), (s * .07, .6, 1.3), .115, .075), .06))
        arm = np.minimum(arm, S(ell(p, (s * .41, 0, 1.68), (.2, .2, .15)), ell(p, (s * .43, -.01, 1.58), (.215, .2, .12)), .02))
        arm = np.minimum(arm, ell(p, (s * .06, .63, 1.31), (.075, .09, .075)))
    b = S(sh, arm, .05)
    cape = np.maximum(np.maximum(np.abs(np.hypot(x, y - .1) - .5 - .28 * sstep(1.7, .3, z) - .03 * np.sin(np.arctan2(x, -y) * 9)) - .035, y + .02), np.maximum(z - 1.72, .16 - z))
    b = S(b, cape, .05)
    hd = R(p, (0, .16, 1.98), .5, 0)
    hd = tuple(hd)
    head = S(ell(hd, (0, 0, .02), (.135, .16, .19)), cone(p, (0, .02, 1.68), (0, .12, 1.9), .1, .09), .05)
    hood = np.maximum(ell(hd, (0, -.03, .03), (.21, .23, .27)), -ell(hd, (0, .14, -.02), (.14, .2, .2)))
    face = S(ell(hd, (0, .155, -.03), (.03, .04, .055)), box((np.abs(hd[0]), hd[1], hd[2]), (.05, .13, .045), (.045, .025, .012), .01), .02)
    b = U(S(b, hood, .05), S(head, face, .03))
    crown = np.maximum(np.abs(np.hypot(hd[0], hd[1]) - .2) - .018, np.abs(hd[2] - .13) - .05 - .04 * np.cos(np.arctan2(hd[1], hd[0]) * 7))
    belt = np.maximum(np.abs(np.hypot(x, y + .06) - .37) - .03, np.abs(z - 1.2) - .05)
    out("rl_kneel", g, {"ik_stone": weather(p, U(b, d), .03, 5, .006), "ik_metal": U(crown, belt)}, 11000, .3, .3)


def crag(name, size, seed, rough=.075):
    sx, sy, sz = size
    m = .5
    g = Grid((-sx - m, -sy - m, -1.1), (sx + m, sy + m, sz + .4), max(size) / 62)
    x, y, z = p = g.p
    d = BIG
    rs = np.random.RandomState(seed)
    for i in range(7):
        c = (rs.uniform(-.55, .55) * sx, rs.uniform(-.45, .45) * sy)
        h = sz * rs.uniform(.45, 1.0) * (1 - .45 * abs(c[0]) / sx)
        q = R(p, (c[0], c[1], 0), rs.uniform(0, 3))
        hw = (sx * rs.uniform(.28, .46), sy * rs.uniform(.35, .55))
        t = 1 + .35 * np.clip(1 - z / h, 0, 1)
        d = np.minimum(d, np.maximum(np.maximum(np.abs(q[0]) - hw[0] * t, np.abs(q[1]) - hw[1] * t) * .85, np.maximum(z - h + .15 * q[0], -1 - z)))
    d = S(d, box(p, (0, 0, -.6), (sx * .8, sy * .8, .5), .3), .5)
    out(name, g, {"ik_rock": rockify(p, d, sz * rough, sz * .32, seed, sz * .13)}, 6000, .6, sz * .2)


def natural_arch():
    g = Grid((-9.6, -3.4, -1.2), (9.6, 3.4, 10.6), .17)
    x, y, z = p = g.p
    r = np.hypot(x * .92, z * 1.02)
    d = np.maximum(np.hypot(np.maximum(np.abs(r - 7.1) - 1.2, 0), np.maximum(np.abs(y + .5 * np.sin(x * .3)) - 1.2 - .5 * sstep(4, 0, z), 0)) - .7, -1.1 - z)
    d = S(d, ell(p, (-7.4, 0, 0), (2.0, 2.4, 3.0)), .8)
    d = S(d, ell(p, (7.4, .2, 0), (2.0, 2.6, 2.4)), .8)
    d = np.maximum(d, -1.1 - z)
    rt = BIG
    for i, (h, ph) in enumerate(((8.2, 0), (8.35, 1.9), (7.9, 3.6))):
        t = np.arctan2(z, x)
        rt = np.minimum(rt, np.hypot(r - h - .16 * np.sin(t * 7 + ph), y - 1.0 * np.sin(t * 2.3 + ph)) - .19)
    rt = np.maximum(rt, .2 - z)
    out("rl_natural_arch", g, {"ik_rock": rockify(p, d, .55, 1.8, 14, .9), "ik_bark": rt + .05 * noise(x, y, z, .3, 2)}, 9500, 1.0, 1.2)


def face(name):
    """The Weeping Keeper: a hooded face 9 m tall worn into a cliff; water runs from under its eyes."""
    g = Grid((-5.6, -1.6, -.9), (5.6, 3.6, 10.6), .115)
    x, y, z = p = g.p
    ax = np.abs(x)
    bk = box(p, (0, -.9, 4.6), (4.6, 1.2, 5.2), .5)
    bk = rockify(p, bk, .6, 2.0, 5, .95)
    h = ell(p, (0, .1, 5.0), (2.45, 1.9, 3.5))
    jaw = ell(p, (0, .5, 2.6), (1.5, 1.45, 1.35))
    f = S(h, jaw, .7)
    f = S(f, cone(p, (0, 2.0, 6.0), (0, 2.65, 4.55), .24, .42), .25)                      # nose
    f = S(f, ell((ax, y, z), (.32, 2.3, 4.5), (.26, .28, .22)), .12)
    br = cone((ax, y, z), (.35, 2.02, 6.15), (1.75, 1.35, 5.95), .22, .2)
    f = S(f, br, .22)
    soc = ell((ax, y, z), (.98, 2.0, 5.45), (.62, .5, .36))
    f = np.maximum(f, -soc)
    lid = np.maximum(ell((ax, y, z), (.98, 1.45, 5.4), (.6, .42, .4)), -np.maximum(np.abs(z - 5.28 + .12 * (ax - .98) ** 2) - .035, 1.6 - y))
    f = U(f, lid)
    f = S(f, ell((ax, y, z), (1.35, 1.2, 4.35), (.6, .55, .55)), .35)                    # cheeks
    lip = U(S(ell((ax, y, z), (.32, 1.86, 3.5), (.5, .28, .14)), ell(p, (0, 1.92, 3.44), (.3, .28, .12)), .06), ell(p, (0, 1.86, 3.16), (.58, .3, .16)))
    f = S(f, lip, .07)
    f = np.maximum(f, -np.maximum(np.abs(z - 3.33) - .035, np.maximum(ax - .72, 1.5 - y)))
    f = S(f, ell(p, (0, 1.75, 2.35), (.55, .4, .42)), .3)
    tr = np.maximum(np.hypot(ax - 1.0 - .16 * (5.2 - z) * .4, y - 1.75 - .12 * np.sin(z * 2)) - .13, np.maximum(z - 5.15, 2.2 - z))
    f = np.maximum(f, -tr)
    ho = np.maximum(np.abs(ell(p, (0, -.1, 5.2), (3.3, 2.5, 4.5))) - .33, y - 1.6)
    ho = ho + .1 * np.sin(np.arctan2(x, z - 4.8) * 16) * sstep(1.8, .2, y)
    ho = np.maximum(ho, .2 - z)
    crown = np.maximum(np.abs(ell(p, (0, .1, 5.6), (2.7, 2.15, 3.3))) - .12, np.abs(z - 7.35 - .35 * np.abs(np.sin(np.arctan2(x, y + .5) * 5))) - .26)
    d = S(U(S(f, ho, .2), crown), bk, .25)
    d = d + .1 * (fbm(x, y, z, 1.1, 9) - .5) + .07 * np.maximum(0, fbm(x, y, z, .45, 4) - .6) * 4
    rts = BIG
    for i, (x0, x1, sw) in enumerate(((-3.6, -2.4, .5), (3.2, 2.5, .6), (-2.2, -4.0, .4), (2.4, 4.4, .5))):
        t = np.clip((9.6 - z) / 9.6, 0, 1)
        rts = np.minimum(rts, np.hypot(x - (x0 + (x1 - x0) * t + sw * np.sin(t * 7 + i)), y - (1.15 + 1.1 * np.sin(t * 2.6 + i * .4) * .8)) - .2 + .07 * t)
    rts = np.maximum(rts, z - 9.7)
    out(name, g, {"ik_rock": d, "ik_bark": rts}, 14000, 1.2, 1.0)


def whisper():
    """A whispering stone: a leaning menhir hollowed into a singing mouth, ringed with script."""
    g = Grid((-1.05, -.85, -.5), (1.05, .95, 4.5), .04)
    x, y, z = p = g.p
    ax = np.abs(x)
    w = .7 - .2 * sstep(1.8, 4.3, z) + .05 * np.sin(z * 1.7)
    d = np.maximum(np.hypot(np.maximum(ax - w + .16, 0), np.maximum(np.abs(y) - .2, 0)) - .16, np.maximum(z - 4.1 + .4 * x, -.45 - z))
    d = d + .1 * (fbm(x, y, z, .7, 3) - .5)
    # Three flutes bored straight through: the wind sounds a different note in each.
    marks = BIG
    for cx, zz, rr in ((.02, 3.3, .13), (-.06, 2.62, .19), (.05, 1.72, .27)):
        q = np.hypot(x - cx, z - zz)
        d = np.maximum(d, rr - q)
        d = np.minimum(d, np.hypot(np.maximum(np.abs(q - rr - .05) - .03, 0), np.maximum(np.abs(y) - .36, 0)) - .025)
        marks = np.minimum(marks, np.abs(q - rr - .16) - .014)
    marks = np.minimum(marks, np.maximum(np.abs(x + .1 * np.sin(z * 7)) - .016, np.maximum(.35 - z, z - 1.22)))
    for zz in (.5, .75, 1.0):
        marks = np.minimum(marks, np.maximum(np.abs(z - zz - .35 * ax) - .014, ax - .3))
    d2 = np.maximum(d, -np.maximum(np.maximum(marks - .006, .28 - np.abs(y)), -BIG))
    out("rl_whisper", g, {"ik_rock": d2, "ik_rune": np.maximum(np.maximum(marks, d + .02), .2 - np.abs(y))}, 6500, .8, .5)


def tower_bay():
    """4 x 8 m of outer rampart: buttresses, arrow loop, string courses, corbelled parapet."""
    H = 8.0
    g = Grid((-2.05, -.25, -.4), (2.05, 1.05, H + 1.3), .05)
    x, y, z = p = g.p
    ax = np.abs(x)
    j = courses(x, z, 1.0, .5, .05, .03, .02, 17)
    d = np.maximum(np.maximum(y - .14 - .28 * sstep(1.6, .0, z) + j, -.2 - y), np.maximum(ax - 2, np.maximum(-.35 - z, z - H)))
    st = .72 - .2 * sstep(2.7, 3.0, z) - .22 * sstep(5.2, 5.5, z)
    d = np.minimum(d, np.maximum(np.maximum(y - st + j, 1.52 - ax), np.maximum(np.maximum(ax - 2, -.35 - z), z - 6.7 + (y) * 1.1)))
    lo = np.minimum(np.maximum(ax - .075, np.abs(z - 3.9) - .85), np.maximum(np.hypot(x, z - 3.05) - .2, -9))
    d = np.maximum(d, -np.maximum(lo, .02 - y))
    fr = np.where(z > 4.6, np.hypot(ax + .5, z - 4.6) - 1.05, ax - .55)
    d = np.minimum(d, np.maximum(np.maximum(np.abs(fr) - .09, 2.6 - z), np.maximum(y - .28, z - 5.6)))
    d = np.minimum(d, np.maximum(box(p, (0, .12, 2.55), (.75, .2, .1), .03), -9))
    for zz in (1.75, 6.9):
        d = np.minimum(d, np.maximum(np.hypot(np.maximum(y - .2, 0), z - zz) - .13, np.maximum(ax - 2, -y)))
    c = np.abs(((x + 40) % .8) - .4)
    d = np.minimum(d, np.maximum(np.maximum(c - .16, np.abs(z - 7.45) - .35), np.maximum(y - .2 - .55 * sstep(7.1, 7.75, z), ax - 2)))
    d = np.minimum(d, np.maximum(np.maximum(np.abs(z - 7.95) - .2, y - .8 + j), np.maximum(ax - 2, -.2 - y)))
    mer = np.maximum(np.abs(np.abs(x) - 1.1) - .55, np.abs(z - 8.6) - .55)
    d = np.minimum(d, np.maximum(mer, np.abs(y - .52) - .26 + j))
    d = np.minimum(d, np.maximum(np.maximum(np.abs(np.abs(x) - 1.1) - .62, np.abs(z - 9.16) - .07), np.abs(y - .52) - .33))
    out("rl_tower_bay", g, {"ik_stone": weather(p, np.maximum(d, ax - 2), .1, 6, .012)}, 9000, 1.2, .9)


def sluice(name="rl_sluice", up=0.0):
    """A water gate, 3 m clear: stone frame, bronze paddle, rack and hand wheel on a timber walk."""
    g = Grid((-2.35, -.95, -.35), (2.35, .95, 4.6 + up), .036 if up == 0 else .042)
    x, y, z = p = g.p
    ax = np.abs(x)
    st = U(box((ax, y, z), (1.85, 0, 1.55 + up / 2), (.35, .5, 1.85 + up / 2), .05), box((ax, y, z), (1.85, 0, 3.45 + up), (.43, .58, .12), .04), box((ax, y, z), (1.85, 0, .0), (.45, .62, .25), .05))
    st = np.maximum(st, -np.maximum(np.maximum(np.abs(y) - .11, ax - 1.65), np.maximum(1.45 - ax, .0 - z)))
    st = st + courses(y + x, z, .7, .42, .03, .02, .01, 8)
    z = z - up
    p = (x, y, z)
    m = box(p, (0, 0, 1.05), (1.55, .06, .95), .02)
    m = U(m, box((ax, y, z), (.75, 0, 1.05), (.06, .11, .95), .015), box(p, (0, 0, .2), (1.55, .11, .07), .015), box(p, (0, 0, 1.9), (1.55, .11, .07), .015))
    r = np.hypot(x, z - 1.05)
    m = U(m, np.maximum(np.abs(r - .5) - .05, np.abs(y) - .11), np.maximum(np.minimum(np.abs(x), np.abs(z - 1.05)) - .04, np.maximum(r - .5, np.abs(y) - .1)))
    rk = box(p, (0, 0, 3.0), (.07, .05, 1.35), .01) + .02 * np.sign(np.sin(z * 42)) * (np.abs(x) > .05)
    q = R(p, (0, .42, 3.95), 0, 2)
    wr = np.hypot(q[0], q[2])
    wa = np.arctan2(q[2], q[0])
    wh = U(np.maximum(np.abs(wr - .5) - .045, np.abs(q[1]) - .045), np.maximum(np.abs(np.sin(wa * 3)) * wr - .035, np.maximum(wr - .5, np.abs(q[1]) - .03)), np.maximum(wr - .1, np.abs(q[1] + .1) - .22))
    w = U(box(p, (0, 0, 3.72), (2.2, .14, .14), .02), box(p, (0, -.45, 3.62), (2.2, .32, .05), .01), box((ax, y, z), (1.85, 0, 4.0), (.1, .1, .45), .02), box(p, (0, 0, 4.4), (2.1, .1, .1), .02))
    out(name, g, {"ik_stone": weather(g.p, st, .05, 5, .006), "ik_metal": U(m, rk, wh), "ik_wood": w + .01 * noise(x, y, z, .15, 3)}, 9000, .5, .5)


def root_gate():
    """Two living trunks grown round the Rootbound Gate, crowned by an interlaced canopy of roots."""
    g = Grid((-15.0, -4.4, -1.0), (15.0, 4.6, 19.0), .225)
    x, y, z = p = g.p
    ax = np.abs(x)
    d = np.full_like(x, BIG)
    rs = np.random.RandomState(4)
    for s in (-1, 1):
        a = x * s
        for i in range(6):
            ph = i * 1.05 + (s > 0) * .5
            tw = z * .24 + ph
            rr = 1.05 + 1.9 * np.exp(-np.clip(z, 0, 99) * .55) + .5 * sstep(9, 16, z)
            cx = 11.3 - 1.9 * sstep(5, 17, z)
            d = S(d, (np.hypot(a - cx - np.cos(tw) * rr, y - np.sin(tw) * rr * .85) - (.85 - .02 * z)) * .8, .45)
        for i in range(5):                      # boughs over the arch
            t = np.clip((11.0 - a) / 15.0, 0, 1)
            h = 11.8 + i * 1.15 + (3.1 - .35 * i) * np.sin(t * 2.5) + .5 * np.sin(a * .7 + i * 2)
            yy = (i - 2) * .75 + .8 * np.sin(a * .45 + i * 1.7)
            b = (np.hypot(z - h, y - yy) - (.68 - .035 * (11 - a) - .03 * i)) * .8
            d = S(d, np.maximum(b, np.maximum(a - 11.6, -4.5 + .6 * i - a)), .3)
        for i in range(5):                      # feelers down the face of the wall
            x0 = 9.6 - i * 1.15
            t = np.clip((13.0 - z) / 13.0, 0, 1)
            ln = 13 - (3.5 + rs.uniform(0, 6.0))
            fe = (np.hypot(a - x0 - .5 * np.sin(z * .9 + i * 2), y - 3.4 + .7 * np.sin(z * .5 + i)) - .24 * (1.05 - t * .75)) * .8
            d = S(d, np.maximum(fe, np.maximum(z - 13.5, 13 - ln - z)), .12)
    d = np.maximum(d, -.9 - z)
    d = d + .1 * np.sin(np.arctan2(y, ax - 11) * 9 + z * 1.2) * sstep(9, 10.5, ax) + .16 * (fbm(x, y, z, .8, 7) - .5)
    out("rl_root_gate", g, {"ik_bark": d}, 16000, 1.0, 1.6)


def hollow_log():
    """A fallen giant, hollow end to end, 15 m long, 5 m across: moss on its back, shelves of fungus."""
    g = Grid((-8.0, -3.4, -.9), (8.0, 3.4, 5.6), .125)
    x, y, z = p = g.p
    a = np.arctan2(y, z - 2.1)
    r = np.hypot(y, z - 2.1)
    ro = 2.65 + .25 * np.cos(a * 5 + x * .15) + .12 * np.cos(a * 11) + .35 * sstep(4.5, 7.8, x) - .1 * x * .1
    d = np.maximum(r - ro, 2.0 + .16 * np.cos(a * 4 + x * .5) - r)
    en = np.abs(x) - 7.0 + .6 * np.sin(a * 6) * .8 + .5 * noise(a * 2, r, 0 * x, .5, 3)
    d = np.maximum(d, en)
    hole = np.hypot((x + 1.5) * .7, y - 2.6) - 1.0 + .2 * np.sin(a * 9)
    d = np.maximum(d, -np.maximum(hole, 2.4 - z))
    d = U(d, S(cone(p, (3.0, -1.5, 4.0), (4.6, -2.6, 5.2), .5, .3), cone(p, (-4.4, 1.2, 4.0), (-5.6, 1.9, 5.0), .4, .22), .1))
    d = np.maximum(d, -.8 - z) + .09 * np.sin(a * 26 + fbm(x, y, z, 1.0, 2) * 8) * sstep(2.3, 2.6, r)
    fu = BIG
    for i, (fx, fa, s) in enumerate(((-5, 1.1, .5), (-4.1, 1.35, .7), (-3.3, .95, .45), (1.4, -1.2, .7), (2.3, -.95, .5), (4.6, 1.25, .65), (5.5, 1.0, .5))):
        c = (fx, math.sin(fa) * 2.75, 2.1 + math.cos(fa) * 2.75)
        fu = np.minimum(fu, np.maximum(ell(p, c, (s, s, s * .28)), c[2] - .04 - z))
    out("rl_hollow_log", g, {"ik_bark": d, "ik_fungus": fu}, 9500, 1.2, 1.0)


cb.COL["ik_fungus"] = ("#c98a4a", .8, 0)
JOBS = {"kneel": kneel, "crag": lambda: crag("rl_crag", (3.2, 2.2, 5.4), 3), "crag_b": lambda: crag("rl_crag_b", (4.6, 2.4, 2.8), 8), "crag_c": lambda: crag("rl_crag_c", (2.2, 2.0, 7.5), 21, .045),
        "arch": natural_arch, "face": lambda: face("rl_face"), "whisper": whisper, "tower_bay": tower_bay, "sluice": sluice, "sluice_up": lambda: sluice("rl_sluice_up", 2.3), "root_gate": root_gate, "log": hollow_log}

if __name__ == "__main__":
    for j in sys.argv[sys.argv.index("--") + 1].split(","):
        clear()
        JOBS[j]()
