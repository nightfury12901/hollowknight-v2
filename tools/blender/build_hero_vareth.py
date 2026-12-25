"""Hero landmarks of Vareth (environment overhaul 2, 2026-12): what grew, and what was built to live with it.

  blender -b --factory-startup --python tools/blender/build_hero_vareth.py -- <job>[,<job>...]

Distance-field sculpture, original designs, written beside the other region landmarks (rl_*).
Front is +Y (Godot -Z at yaw 0).
"""
import math
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build_hero_set import lancet, mn, mx
from build_interior_kit import BIG, R, clear, hcyl, out, plank
from sculpt import Grid, box, cone, courses, cyl, ell, fbm, lathe, noise, S, sstep, torus, U, weather


def tube(p, pts, r0, r1, k=.0, lump=.25):
    """A tapering limb through pts."""
    d = BIG
    n = len(pts) - 1
    for i in range(n):
        a, b = r0 + (r1 - r0) * i / n, r0 + (r1 - r0) * (i + 1) / n
        c = cone(p, pts[i], pts[i + 1], a, b)
        d = c if i == 0 else (S(d, c, k) if k else mn(d, c))
    return d


def grain(p, d, k=.05, f=6.0, ax=None):
    """Bark: long broken furrows round the upright axis."""
    x, y, z = p
    a = np.arctan2(x, y)
    return d + k * (np.abs(np.sin(a * f + 1.6 * noise(x, y, z * .4, .9, 3) + z * .25)) - .5) + k * .8 * (noise(x * 2, y * 2, z * .5, .5, 7) - .5)


def shard(p, c, d, L, w):
    """A six-sided crystal from c along d."""
    n = math.sqrt(sum(v * v for v in d))
    a = [v / n for v in d]
    e = np.cross(a, (0, 0, 1) if abs(a[2]) < .9 else (1, 0, 0))
    e = e / np.linalg.norm(e)
    f = np.cross(a, e)
    q = [p[i] - c[i] for i in range(3)]
    t = sum(q[i] * a[i] for i in range(3))
    u = sum(q[i] * float(e[i]) for i in range(3))
    v = sum(q[i] * float(f[i]) for i in range(3))
    h = np.maximum(np.abs(u), np.maximum(np.abs(u * .5 + v * .866), np.abs(u * .5 - v * .866)))
    return np.maximum(np.maximum(h - w, (h - w * .1 + (t - L) * .55) * .85), -t - .2)


def wound():
    """The Heartwood's wound: a burl of strangled roots split open on amber sap, violet growth at its
    lips. 9 m; set against the Monarch's trunk, back at y=0."""
    g = Grid((-5.2, -1.4, -.6), (5.2, 3.6, 10.2), .085)
    x, y, z = p = g.p
    d = ell(p, (0, -.6, 4.6), (2.7, 1.9, 5.0))
    rs = np.random.RandomState(12)
    for i in range(16):
        s = 1 if i % 2 else -1
        x0 = s * rs.uniform(.5, 1.5)
        ex = s * rs.uniform(1.6, 4.8)
        pts = [(x0 * .6, -.6, 9.6), (x0 * 1.5, .5, 7.4), (x0 * 1.9 + .3 * math.sin(i), .95, 4.9), (x0 * 1.6 + ex * .3, 1.2, 2.4), (ex * .8, 1.5 + .4 * rs.rand(), .6), (ex, 2.3 + .8 * rs.rand(), -.4)]
        d = S(d, tube(p, pts, rs.uniform(.24, .4), rs.uniform(.14, .3), .1), .2)
    d = grain((x, y + 2, z), d, .05, 14)
    cl = np.abs(x + .22 * np.sin(z * 1.5)) - .72 * np.sqrt(np.clip(1 - ((z - 4.4) / 2.9) ** 2, 0, 1)) + .03
    cl = mx(cl, np.abs(z - 4.4) - 2.85)
    d = mx(d, -mx(cl, .55 - y))
    d = S(d, mx(mx(np.abs(cl - .17) - .15, ell(p, (0, -.6, 4.6), (2.95, 2.25, 5.0))), .2 - y), .1)
    gl = mx(cl - .04, np.abs(y - .55 - .12 * noise(x, y, z, .5, 3)) - .16)
    for i in range(4):
        gl = mn(gl, tube(p, [(-.25 + i * .17, .95, 2.0), (-.45 + i * .3, 1.45, 1.0), (-.8 + i * .5, 2.3, -.1)], .07, .13, .04))
    cr = BIG + 0 * x
    for i in range(26):
        t = rs.uniform(-1, 1)
        s = 1 if i % 2 else -1
        zz = 4.4 + t * 2.9
        xx = s * (.72 * math.sqrt(max(0, 1 - t * t)) + .28) - .22 * math.sin(zz * 1.5)
        cr = mn(cr, shard(p, (xx, .95 + .25 * rs.rand(), zz), (s * rs.uniform(.2, 1.0), 1.0, rs.uniform(-.2, .8)), rs.uniform(.5, 1.25), rs.uniform(.07, .15)))
    out("rl_wound", g, {"ik_bark": weather(p, d, .03, 5, .008), "ik_glow": gl, "ik_violet": cr}, 22000, 1.4, .9)


def canker():
    """Where the corruption breaks ground: a split black root-knot, cracked slabs, violet shards. 2.6 m wide."""
    g = Grid((-1.9, -1.9, -.3), (1.9, 1.9, 1.9), .035)
    x, y, z = p = g.p
    d = S(ell(p, (0, 0, 0), (.75, .62, .55)), roots(p, 8, .3, 1.75, 17, .55, .22, .16), .15)
    d = grain(p, d, .02, 12)
    d = mx(d, -mx(np.abs(y + .12 * np.sin(x * 6)) - .07, mx(.12 - z, np.abs(x) - .6)))
    rs = np.random.RandomState(8)
    cr = BIG + 0 * x
    for i in range(13):
        a = rs.uniform(0, math.tau)
        rr = rs.uniform(.05, .6)
        cr = mn(cr, shard(p, (math.sin(a) * rr, math.cos(a) * rr * .5, .25), (math.sin(a) * .6, math.cos(a) * .6, 1.1), rs.uniform(.35, 1.35) * (1.15 - rr), rs.uniform(.05, .12)))
    st = BIG + 0 * x
    for i in range(7):
        a = math.tau * i / 7 + .3
        b = R(R(p, (math.sin(a) * 1.15, math.cos(a) * 1.15, .02), rs.uniform(-.4, .4), 1), (0, 0, 0), a, 2)
        st = mn(st, box(b, (0, 0, 0), (rs.uniform(.25, .42), rs.uniform(.2, .32), .09), .03))
    out("rl_canker", g, {"ik_bark": weather(p, d, .015, 4, .005), "ik_stone": st + .02 * noise(x, y, z, .15, 3), "ik_violet": cr}, 9000, .4, .3)


def growth(u, z, s=1.0):
    """The Growth sign: a stem with three pairs of rising limbs in a ring."""
    au = np.abs(u)
    d = mx(au - .05 * s, np.abs(z) - .8 * s)
    for h, r in ((-.35, .55), (0, .42), (.3, .28)):
        d = mn(d, mx(np.abs(np.hypot(au - r * s, z - (h + .1) * s) - r * s) - .042 * s, mx(au - r * s, (h + .05) * s - z)))
    return mn(d, np.abs(np.hypot(u, z) - .92 * s) - .055 * s)


def roots(p, n, r0, r1, seed, top=1.6, rise=.0, w=.42):
    """Flaring surface roots leaving the origin."""
    rs = np.random.RandomState(seed)
    d = None
    for i in range(n):
        a = math.tau * (i + rs.uniform(-.25, .25)) / n
        L = rs.uniform(.75, 1.0) * r1
        pts = []
        for j in range(6):
            t = j / 5
            b = a + rs.uniform(-.16, .16) * t * 2
            rr = r0 + (L - r0) * t
            pts.append((math.sin(b) * rr, math.cos(b) * rr, top * (1 - t) ** 2.4 + rise * math.sin(t * math.pi) - .12 * t))
        c = tube(p, pts, w * rs.uniform(.8, 1.15), .07, .12)
        d = c if d is None else S(d, c, .22)
    return d


def shelf(p, c, a, r):
    """A bracket fungus on a trunk, facing angle a."""
    x, y, z = p
    u = (x - c[0]) * math.sin(a) + (y - c[1]) * math.cos(a)
    return ell((x, y, z), c, (r, r, r * .28)) if u is None else mx(ell((x, y, z), c, (r, r, r * .3)), c[2] - .02 - z - .12 * np.clip(u, 0, 1))


def snag():
    """A dead giant, hollow and broken off at 13 m, laddered with shelf fungus."""
    g = Grid((-4.4, -4.4, -.5), (4.4, 4.4, 14.2), .085)
    x, y, z = p = g.p
    q = (x - .5 * np.sin(z * .22), y + .35 * np.sin(z * .3), z)
    r = np.hypot(q[0], q[1])
    a = np.arctan2(q[0], q[1])
    R0 = np.interp(z, [-.5, 0, 1.5, 4, 9, 14], [2.6, 2.3, 1.75, 1.5, 1.3, 1.15]) * (1 + .1 * np.cos(a * 3 + z * .15) + .07 * np.cos(a * 5 + 1))
    d = r - R0
    d = S(d, roots(p, 8, .9, 4.2, 3, 2.4), .5)
    d = mx(d, -(r - R0 + .42 + .1 * noise(x, y, z, .6, 2)) * 1.0 + 0 * z)
    d = grain(q, d, .1, 9)
    d = mx(d, z - 11.2 - 2.4 * np.sin(a * 1.5 + .7) - 1.2 * noise(x, y, z * .3, .5, 5))
    mouth = mx(lancet(q[0] - .15, z + .3, .8 + .1 * noise(x, y, z, .5, 2), 1.7, 2.2), -q[1])
    d = mx(d, -mouth)
    lip = mx(mx(np.abs(mouth - .16) - .16, r - R0 - .22), 1.0 - q[1])
    d = S(d, lip, .12)
    for (h, b, L) in ((8.2, 1.1, 2.6), (9.8, 3.9, 2.2), (6.4, 5.0, 1.8)):
        bx, by = math.sin(b), math.cos(b)
        d = S(d, tube(p, [(bx * 1.1 + .5 * math.sin(h * .22), by * 1.1 - .35 * math.sin(h * .3), h), (bx * (1.1 + L * .5), by * (1.1 + L * .5), h + .5), (bx * (1.1 + L), by * (1.1 + L), h + 1.5)], .42, .14, .1), .25)
    f = BIG + 0 * x
    rs = np.random.RandomState(2)
    for i in range(17):
        h = 1.4 + i * .52
        b = .9 + 2.4 * math.sin(i * 1.1) + rs.uniform(-.3, .3)
        rr = float(np.interp(h, [0, 1.5, 4, 9], [2.3, 1.75, 1.5, 1.3]))
        c = (math.sin(b) * rr + .5 * math.sin(h * .22), math.cos(b) * rr - .35 * math.sin(h * .3), h)
        f = mn(f, shelf(p, c, b, rs.uniform(.28, .62)))
    out("rl_snag", g, {"ik_bark": weather(p, d, .03, 5, .01), "ik_fungus": f}, 15000, 1.2, .9)


def fig():
    """A strangler fig round nothing: the host rotted away and left a woven cage, 11 m."""
    g = Grid((-4.6, -4.6, -.4), (4.6, 4.6, 11.8), .08)
    x, y, z = p = g.p
    rs = np.random.RandomState(6)
    d = None
    for i in range(18):
        a0 = math.tau * i / 18 + rs.uniform(-.1, .1)
        tw = (1 if i % 2 else -1) * rs.uniform(.5, 1.3)
        pts = []
        for j in range(9):
            t = j / 8
            h = -.3 + 11 * t
            rr = 1.45 - .35 * t + 2.0 * (1 - t) ** 7 + .12 * math.sin(t * 9 + i)
            a = a0 + tw * t + .12 * math.sin(t * 7 + i * 2)
            pts.append((math.sin(a) * rr, math.cos(a) * rr, h))
        c = tube(p, pts, rs.uniform(.2, .36), rs.uniform(.13, .22), .08)
        d = c if d is None else S(d, c, .14)
    d = S(d, ell(p, (0, 0, 11), (1.3, 1.3, .9)), .4)
    d = S(d, roots(p, 9, 1.2, 4.4, 8, 1.1, 0, .32), .25)
    gate = mx(lancet(x, z + .2, .85, 1.5, 1.6), -y)
    d = mx(d, -mx(gate, -y))
    d = grain(p, d, .03, 14)
    out("rl_fig", g, {"ik_bark": weather(p, d, .02, 5, .008)}, 15000, 1.0, .7)


def rootweb():
    """Surface roots and hummocks, 10 m across, to break a flat forest floor; low enough to step over."""
    g = Grid((-5.4, -5.4, -.35), (5.4, 5.4, 1.0), .07)
    x, y, z = p = g.p
    d = roots(p, 7, .2, 5.2, 11, .34, .16, .3)
    e = roots((x - 1.6, y + 1.2, z), 6, .1, 3.8, 14, .25, .2, .2)
    d = S(d, e, .1)
    d = grain((y, z * 1.0, x), d, .025, 12)
    out("rl_rootweb", g, {"ik_bark": weather(p, d, .02, 5, .006)}, 6000, .3, .35)


def stump():
    """A giant cut clean by the old foresters: ring-marked face, flaring foot."""
    g = Grid((-2.7, -2.7, -.4), (2.7, 2.7, 1.5), .045)
    x, y, z = p = g.p
    r = np.hypot(x, y)
    a = np.arctan2(x, y)
    d = r - np.interp(z, [-.4, 0, .6, 1.3], [1.7, 1.45, 1.12, 1.05]) * (1 + .07 * np.cos(a * 4 + .6) + .04 * np.cos(a * 7))
    d = grain(p, S(d, roots(p, 8, .9, 2.6, 21, .7, 0, .26), .22), .035, 12)
    cut = z - 1.12 - .06 * x
    face = mx(mx(d + .09, cut + .03 * (np.sin(r * 34 + 1.2 * noise(x, y, z, .5, 2)) > .55)), 1.0 + .06 * x - z)
    d = mx(d, cut - .03 + .05 * noise(x, y, z, .2, 3))
    d = mx(d, -mx(r - .93, 1.0 + .06 * x - z))
    f = BIG + 0 * x
    rs = np.random.RandomState(9)
    for i in range(7):
        b = 1.2 + i * .22
        f = mn(f, shelf(p, (math.sin(b) * 1.16, math.cos(b) * 1.16, .35 + .3 * rs.rand() + .06 * i), b, rs.uniform(.14, .26)))
    out("rl_stump", g, {"ik_bark": weather(p, d, .02, 5, .006), "ik_wood": face, "ik_fungus": f}, 7000, .5, .4)


def fungi():
    """A stand of parasol mushrooms, the tallest at Kael's shoulder."""
    g = Grid((-1.3, -1.3, -.08), (1.3, 1.3, 1.75), .032)
    x, y, z = p = g.p
    st = None
    cp = None
    for (cx, cy, h, r, t) in ((0, 0, 1.35, .62, .1), (.62, .35, .8, .4, .25), (-.55, .4, .95, .42, -.2), (-.35, -.62, .55, .34, .1), (.5, -.55, .4, .27, .2), (.95, -.1, .28, .18, 0), (-.95, -.15, .34, .2, 0), (.1, .85, .3, .2, 0)):
        s = tube(p, [(cx, cy, -.05), (cx + t * .3, cy + .02, h * .5), (cx + t, cy, h)], .09 * (r / .4) ** .7, .05 * (r / .4) ** .7, .02)
        rr = np.hypot(x - cx - t, y - cy)
        c = mx(ell(p, (cx + t, cy, h - .06), (r, r, r * .55)), h - .03 + .12 * (rr / r) ** 2 * -r - z)
        c = mx(c, -(ell(p, (cx + t, cy, h - .1), (r * .93, r * .93, r * .34))))
        st = s if st is None else mn(st, s)
        cp = c if cp is None else mn(cp, c)
    out("rl_fungi", g, {"ik_linen": st, "ik_fungus": cp + .012 * noise(x, y, z, .08, 3)}, 6000, .3, .2)


def burst():
    """Roots through a wall: 6 m wide, spilling masonry; back at y=0."""
    g = Grid((-3.6, -.35, -.2), (3.6, 2.7, 6.4), .06)
    x, y, z = p = g.p
    rs = np.random.RandomState(4)
    d = None
    for i in range(15):
        sx, sz = rs.uniform(-1.0, 1.0), rs.uniform(2.6, 5.2)
        ex = sx * 1.6 + rs.uniform(-1.6, 1.6)
        L = rs.uniform(.9, 2.3)
        pts = [(sx, -.4, sz), (sx * 1.1, .45, sz + .1), (sx * .8 + ex * .3, .85 + .1 * L, sz * .62), (ex * .8, .7 + .3 * L, sz * .26), (ex, .55 + .75 * L, -.05), (ex * 1.15, .7 + .85 * L, -.2)]
        c = tube(p, pts, rs.uniform(.17, .38), .07, .1)
        d = c if d is None else S(d, c, .12)
    for i in range(5):
        a = rs.uniform(-2.2, 2.2)
        c = tube(p, [(a * .4, 0, 4.6), (a * .9, .25, 5.5), (a * 1.4, .1, 6.3)], .26, .1, .1)
        d = S(d, c, .12)
    d = grain((x, y * .5, z), d, .03, 10)
    st = BIG + 0 * x
    for i in range(16):
        a = rs.uniform(0, math.tau)
        c = (math.cos(a) * rs.uniform(1.5, 1.95), rs.uniform(-.1, .12), 4.0 + math.sin(a) * rs.uniform(1.2, 1.6))
        if i > 9:
            c = (rs.uniform(-2.8, 2.8), rs.uniform(.6, 2.2), rs.uniform(.05, .2))
        b = R(R(p, c, rs.uniform(-.5, .5), 1), (0, 0, 0), rs.uniform(-.6, .6), 2)
        st = mn(st, box(b, (0, 0, 0), (rs.uniform(.28, .46), rs.uniform(.16, .26), rs.uniform(.16, .24)), .04))
    out("rl_burst", g, {"ik_bark": weather(p, d, .02, 5, .006), "ik_stone": st + .03 * noise(x, y, z, .2, 5)}, 13000, .8, .6)


def heart():
    """The undercroft's heart: a root as thick as a tower comes down through the vault into a cracked
    stone well, and holds a lit wound."""
    g = Grid((-4.0, -4.0, -.2), (4.0, 4.0, 8.2), .07)
    x, y, z = p = g.p
    r = np.hypot(x, y)
    a = np.arctan2(x, y)
    R0 = np.interp(z, [0, 1.2, 3.4, 5.6, 7.2, 8.2], [1.75, 1.15, .85, 1.05, 1.9, 3.1])
    d = r - R0 * (1 + .16 * np.cos(a * 5 + z * .9) + .1 * np.cos(a * 3 - z * .5))
    rs = np.random.RandomState(3)
    for i in range(9):
        b = math.tau * i / 9
        pts = [(math.sin(b + t * .8) * (3.6 - 2.7 * min(1, (8.1 - h) / 3)), math.cos(b + t * .8) * (3.6 - 2.7 * min(1, (8.1 - h) / 3)), h) for t, h in ((0, 8.1), (.3, 7.0), (.7, 5.4), (1.2, 3.2), (1.7, 1.2))]
        d = S(d, tube(p, pts, .4, .18, .1), .16)
    d = S(d, roots(p, 8, .8, 2.9, 5, 1.5, .25, .32), .25)
    d = grain(p, d, .05, 11)
    wound = mx(lancet(x + .1 * np.sin(z * 3), z - 1.9, .3, 1.5, 2.4), mx(1.9 - z, -y))
    d = mx(d, -mx(wound, .5 - y))
    d = S(d, mx(mx(np.abs(wound - .1) - .1, r - R0 * 1.2), .5 - y), .08)
    gl = mx(mx(wound - .02, np.abs(y - .55) - .12), r - R0)
    s = math.tau / 12
    f = np.abs(((a + s / 2) % s) - s / 2) * r
    k = np.floor((a + math.pi) / s).astype(int) % 12
    h = np.array([.75, .8, .3, .78, .7, .8, .55, .8, .74, .2, .8, .72])[k]
    w = mx(mx(np.abs(r - 3.35) - .3, z - h), f - (s * r * .5 - .03))
    w = mn(w, mx(mx(np.abs(r - 3.35) - .4, z - h - .12), mx(h - .05 - z, f - (s * r * .5 - .02))))
    w = mn(w, mx(r - 3.8, z - .12))
    out("rl_heart", g, {"ik_bark": weather(p, d, .03, 5, .008), "ik_stone": weather(p, w, .03, 6, .006), "ik_glow": gl}, 19000, 1.0, .8)


def marker():
    """A leaning way-stone cut with the Growth sign."""
    g = Grid((-.85, -.6, -.35), (.85, .6, 2.9), .034)
    x, y, z = p = g.p
    ax = np.abs(x)
    d = mx(mx(ax - np.interp(z, [-.3, 1.9, 2.4, 2.8], [.58, .5, .42, .1]), np.abs(y) - np.interp(z, [-.3, 2.8], [.34, .2])), z - 2.75)
    d = mx(d, -mx(growth(x, z - 1.75, .4), .2 - np.abs(y)))
    d = mx(d, -mx(np.abs(ax - .1 - .18 * (np.sin(z * 14) > 0)) - .02, mx(.24 - np.abs(y), np.abs(z - .8) - .4)))
    d = mn(d, box(p, (0, 0, -.1), (.75, .5, .22), .05))
    out("rl_marker", g, {"ik_stone": weather(p, d, .04, 5, .006)}, 3800, .9, .3)


def moongate():
    """The grove's round gate: a broken ring of carved stone gripped by roots, 9 m high."""
    g = Grid((-5.4, -2.0, -.5), (5.4, 2.0, 9.6), .075)
    x, y, z = p = g.p
    ay = np.abs(y)
    r = np.hypot(x, z - 4.6)
    a = np.arctan2(x, z - 4.6)
    s = math.tau / 26
    f = np.abs(((a + s / 2) % s) - s / 2) * r
    ring = mx(mx(np.abs(r - 3.95) - .62, ay - .62), f * -1 + 0)
    ring = mx(mx(np.abs(r - 3.95) - .62, ay - .62), f - (s * r * .5 - .03))
    ring = mn(ring, mx(np.abs(r - 3.4) - .1, ay - .74))
    ring = mn(ring, mx(np.abs(r - 4.5) - .12, ay - .74))
    s7 = math.tau / 13
    k = ((a + s7 / 2) % s7) - s7 / 2
    ring = mx(ring, -mx(np.abs(growth(np.sin(k) * r, r - 3.95, .3)) - .0, .54 - ay))
    ring = mx(ring, -mx(np.abs(a - .75) - .3 - .08 * noise(x, y, z, .5, 4), 1.0 - z))
    d = mn(ring, box(p, (0, 0, -.05), (3.6, 1.25, .5), .06))
    d = mn(d, mx(mx(np.abs(np.abs(x) - 3.4) - .75, ay - .95), z - 2.3 + .4 * (np.abs(x) - 3.4)) + courses(x + y, z, .9, .5, .02, .02, .01, 3))
    t = None
    rs = np.random.RandomState(5)
    for i in range(8):
        a0 = -1.9 - i * .12
        pts = []
        for j in range(8):
            u = j / 7
            b = a0 + u * (2.1 + .25 * (i % 4))
            rr = 4.35 + .55 * math.sin(u * 8 + i * 1.7)
            pts.append((math.sin(b) * rr, .85 * math.sin(u * 6 + i), 4.6 + math.cos(b) * rr))
        pts = [(pts[0][0] - .6 - .25 * i, .5 - .2 * i, -.4)] + pts
        c = tube(p, pts, rs.uniform(.2, .34), .08, .08)
        t = c if t is None else S(t, c, .1)
    t = grain((x, y, z), t, .025, 9)
    out("rl_moongate", g, {"ik_stone": weather(p, d, .05, 5, .008), "ik_bark": t}, 17000, .9, .6)


def rootface():
    """The Rootbound Gate's stone face: two carved pylons, a stepped door-case and the Growth sign over
    it. Leaves the crank ports (x +-5, z 5) and the counterweight shafts clear."""
    g = Grid((-13.6, -1.2, -1.2), (13.6, 2.6, 17.4), .105)
    x, y, z = p = g.p
    ax = np.abs(x)
    cj = courses(x + y, z, 1.7, .8, .045, .045, .025, 7)
    py = mx(mx(np.abs(ax - 10.6) - np.interp(z, [-1, 14], [2.5, 1.95]), y - np.interp(z, [-1, 14], [2.1, 1.55])), z - 14.2) + cj
    rec = lancet(np.abs(ax - 10.6), z - 3.0, 1.15, 7.0, 1.5)
    py = mx(py, -mx(mx(rec, 3.0 - z), 1.25 - y))
    py = mn(py, mx(mx(np.abs(rec - .1) - .1, 2.9 - z), mx(y - 2.0, 1.0 - y)))
    gr = mx(growth(ax - 10.6, z - 8.2, 1.0), mx(y - 1.62, .8 - y))
    stem = mx(mx(np.abs(ax - 10.6 + .16 * np.sin(z * 2.2)) - .16, np.abs(z - 5.2) - 2.2), mx(y - 1.55, .8 - y))
    cap = U(box((ax, y, z), (10.6, .4, 14.4), (2.5, 1.75, .28), .08), box((ax, y, z), (10.6, .4, 14.95), (2.75, 2.0, .24), .06), box((ax, y, z), (10.6, .4, 15.7), (1.5, 1.2, .55), .1))
    ft = U(box((ax, y, z), (10.6, .3, -.1), (3.0, 2.2, .9), .1), box((ax, y, z), (10.6, .3, 1.1), (2.75, 2.0, .28), .08))
    door = mx(np.where(z > 6.8, np.hypot(ax, z - 6.8) - 3.15, ax - 3.15), -2 - z)
    cs = BIG
    for o, dp in ((.22, .35), (.62, .75), (1.02, 1.15)):
        cs = mn(cs, mx(mx(np.abs(door - o) - .2, y - 1.3 + .0 + (1.15 - dp) * -.0 - (dp - 1.15)), z - 11.5))
    port = np.hypot(ax - 5.0, z - 5.0)
    wall = mx(mx(ax - 8.6, y - .35), mx(z - 13.0, -mx(door, -9))) + cj
    wall = mx(wall, -(port - 1.95))
    wall = mx(wall, -mx(mx(np.abs(ax - 7.4) - .95, 1.2 - z), z - 12.2))
    prim = mx(np.abs(port - 2.1) - .17, y - .75)
    lint = U(box(p, (0, .2, 13.2), (8.6, .95, .3), .07), box(p, (0, .2, 13.75), (8.9, 1.2, .22), .06))
    par = mx(mx(ax - 8.2, np.abs(y - .1) - .6), z - 15.1 - .7 * np.cos(x * .38)) + cj * .6
    par = mx(par, 13.5 - z)
    em = mx(growth(x, z - 11.9, 1.05), mx(y - 1.05, -1 - y))
    disc = mx(np.hypot(x, z - 11.9) - 1.25, y - .72)
    d = U(py, gr, stem, cap, ft, cs, wall, prim, lint, par, em, disc)
    d = mx(d, -.9 - y)
    d = mx(d, -(ell(p, (11.8, 1.5, 13.6), (1.6, 1.4, 2.0)) + .7 * noise(x, y, z, .8, 6)))
    d = mx(d, -(ell(p, (-4.8, .4, 15.2), (2.2, 1.4, 1.2)) + .6 * noise(x, y, z, .8, 9)))
    br = BIG
    for zz in (3.5, 6.6):
        br = mn(br, mx(np.abs(np.abs(ax - 10.6) - np.interp(zz, [-1, 14], [2.4, 1.9]) - .1) - .1, mx(np.abs(z - zz) - .14, y - 2.15)))
    br = mn(br, mx(np.abs(port - 2.34) - .06, y - .5 + 0 * z))
    br = mx(br, .2 - y)
    out("rl_rootface", g, {"ik_stone": weather(p, d, .11, 5, .014), "ik_metal": br}, 27000, 2.4, 1.4)


def gatetower():
    """Hearthward's gate tower: battered stone foot, jettied timber guard-room, shingled cap; 11 m."""
    g = Grid((-3.5, -3.5, -.9), (3.5, 3.5, 11.9), .075)
    x, y, z = p = g.p
    ax, ay = np.abs(x), np.abs(y)
    m = mx(ax, ay)
    st = mx(m - np.interp(z, [-.9, 0, 3.6], [2.3, 2.1, 1.75]), mx(-.9 - z, z - 3.6)) + courses(np.where(ax > ay, y, x), z, .95, .46, .035, .035, .022, 4)
    st = mn(st, box(p, (0, 0, 3.65), (1.95, 1.95, .13), .04))
    sl = mx(np.abs(np.where(ax > ay, y, x)) - .13, np.abs(z - 2.0) - .55)
    st = mx(st, -mx(sl, 1.2 - m))
    post = mx(mx(np.abs(ax - 1.5) - .17, np.abs(ay - 1.5) - .17), mx(3.6 - z, z - 6.3))
    for sg in (1, -1):
        post = mn(post, mx(mx(np.abs((z - 5.0) - sg * np.where(ax > ay, y, x) * .75) - .1, np.abs(m - 1.5) - .09), np.abs(z - 5) - 1.25))
    flr = mn(box(p, (0, 0, 6.35), (2.45, 2.45, .13), .02), box((ax, y, z), (1.5, 0, 6.1), (.14, 2.6, .14), .02))
    flr = mn(flr, mx(np.abs((m - 1.6) - (z - 5.2) * .75) - .09, mx(np.abs(z - 5.7) - .5, np.abs(np.minimum(ax, ay) - 1.2) - .1)))
    wal = mx(mx(np.abs(m - 2.25) - .06, z - 7.5), 6.4 - z)
    u = np.where(ax > ay, y, x)
    wal = plank(p, wal, u, .3, .014)
    wal = mx(wal, z - 7.4 + .05 * np.sin(u * 20))
    up = mx(mx(np.abs(ax - 2.2) - .12, np.abs(ay - 2.2) - .12), mx(6.4 - z, z - 9.0))
    up = mn(up, box((ax, y, z), (2.2, 0, 8.95), (.13, 2.5, .13), .02))
    up = mn(up, box((x, ay, z), (0, 2.2, 8.95), (2.5, .13, .13), .02))
    rf = flare(p, 8.85, 3.3, 2.75, .45)
    fin = cone(p, (0, 0, 11.3), (0, 0, 11.88), .1, .03)
    em = mx(growth(x, z - 5.0, .8), np.abs(y - 1.72) - .07)
    bd = mx(np.hypot(x, z - 5.0) - .95, np.abs(y - 1.64) - .05)
    lamp = U(box((ax, y, z), (1.95, 2.75, 5.35), (.13, .13, .19), .02))
    iron = mn(box((ax, y, z), (1.95, 2.4, 5.75), (.03, .4, .03), .005), box((ax, y, z), (1.95, 2.75, 5.58), (.17, .17, .04), .01))
    out("rl_gatetower", g, {"ik_stone": weather(p, st, .06, 5, .01), "ik_wood": U(post, flr, wal, up, fin, bd), "ik_shingle": rf, "ik_metal": em, "ik_glow": lamp, "ik_iron": iron}, 20000, 1.4, .7)


def tollhouse():
    """The toll arch: stone piers, a heavy timber gate-frame with a keeper's loft, 7.4 m high."""
    g = Grid((-4.2, -1.9, -1.6), (4.2, 1.9, 8.0), .068)
    x, y, z = p = g.p
    ax, ay = np.abs(x), np.abs(y)
    st = mx(mx(np.abs(ax - 3.05) - np.interp(z, [-1.6, 0, 3], [.95, .8, .62]), ay - np.interp(z, [-1.6, 0, 3], [1.35, 1.15, .85])), z - 3.0) + courses(x + y, z, .8, .42, .03, .03, .02, 5)
    st = mn(st, box((ax, y, z), (3.05, 0, 3.08), (.78, 1.0, .12), .03))
    st = mx(st, -mx(growth(ax - 3.05, z - 1.9, .42), .82 - ay))
    w = mx(mx(np.abs(ax - 3.05) - .17, np.abs(ay - .6) - .17), mx(3.1 - z, z - 5.6))
    w = mn(w, box((x, ay, z), (0, .6, 4.55), (3.7, .15, .2), .03))
    w = mn(w, mx(mx(np.abs(np.hypot(ax - 3.05, z - 3.0) - 1.45) - .11, np.abs(ay - .6) - .1), mx(ax - 3.05, 3.1 - z)))
    w = mn(w, box(p, (0, 0, 4.82), (3.5, 1.1, .07), .01))
    lf = mx(mx(mx(np.abs(ax - 3.2) - .06, ay - 1.05), 0 * z - 1), np.abs(z - 5.35) - .55)
    lf = mn(lf, mx(mx(np.abs(ay - 1.05) - .06, ax - 3.2), np.abs(z - 5.35) - .55))
    lf = plank(p, lf, x + y, .28, .014)
    win = mx(np.abs(((x + 40.8) % 1.6) - .8) - .32, np.abs(z - 5.45) - .24)
    lf = mx(lf, -mx(win, .8 - ay))
    rf = mx(ay * .82 + z * .57 - (7.55 * .57), ax - 3.85)
    rf = mx(rf, -(ay * .82 + z * .57 - 7.55 * .57 + .24))
    rf = mx(rf, 5.75 - z) + .045 * (((ay * .57 - z * .82 + 40) % .32) / .32)
    gb = mx(mx(np.abs(ax - 3.2) - .06, ay * .82 + z * .57 - 7.4 * .57), 5.8 - z)
    sign = box(p, (0, .82, 4.05), (1.2, .05, .28), .02)
    iron = box((ax, y, z), (.95, .82, 4.38), (.02, .02, .12), .004)
    lamp = box((ax, ay, z), (2.35, .82, 3.65), (.13, .13, .19), .02)
    iron = mn(iron, box((ax, ay, z), (2.35, .82, 4.1), (.02, .02, .3), .004))
    out("rl_tollhouse", g, {"ik_stone": weather(p, st, .05, 5, .008), "ik_wood": U(w, lf, gb, sign), "ik_thatch": rf, "ik_iron": iron, "ik_glow": lamp}, 15000, 1.2, .6)


def wheel():
    """The aqueduct's great wheel, 9.6 m across, in timber and copper; spins about y."""
    g = Grid((-5.0, -1.1, -5.0), (5.0, 1.1, 5.0), .075)
    x, y, z = p = g.p
    ay = np.abs(y)
    r = np.hypot(x, z)
    a = np.arctan2(x, z)
    rim = mx(np.abs(r - 4.2) - .24, np.abs(ay - .78) - .09)
    rim = mn(rim, mx(np.abs(r - 3.95) - .04, ay - .78))
    n = 24
    s = math.tau / n
    f = ((a + s / 2) % s) - s / 2
    u, v = np.sin(f) * r, np.cos(f) * r
    pad = mx(mx(np.abs(u - (v - 4.3) * .5) - .05, np.abs(v - 4.35) - .42), ay - .78)
    s8 = math.tau / 8
    f8 = ((a + s8 / 2) % s8) - s8 / 2
    sp = mx(mx(np.abs(np.sin(f8) * r) - .13, r - 4.1), np.abs(ay - .62) - .1)
    hub = mx(r - .62, ay - .85)
    cop = mn(mx(np.abs(r - .68) - .09, np.abs(ay - .7) - .1), mx(np.abs(r - 4.47) - .05, np.abs(ay - .78) - .12))
    cop = mn(cop, hcyl(p, (0, 0, 0), .24, 2.1, 1))
    cop = mn(cop, mx(np.abs(r - 2.3) - .07, np.abs(ay - .74) - .05))
    out("rl_wheel", g, {"ik_wood": U(rim, pad, sp, hub) + .012 * noise(x, y, z, .15, 4), "ik_metal": cop}, 13000, 0, .5)


def wheelhouse():
    """The wheel's stone cradle and headworks: two buttressed cheeks, a chute and the control gate."""
    g = Grid((-6.4, -2.6, -1.6), (6.4, 2.6, 12.6), .095)
    x, y, z = p = g.p
    ax, ay = np.abs(x), np.abs(y)
    cj = courses(x + y, z, 1.4, .64, .04, .04, .025, 6)
    ch = mx(mx(ax - np.interp(z, [-1.6, 1.0, 8.6], [4.7, 4.1, 2.4]), np.abs(ay - 1.85) - .5), z - 8.6) + cj
    ch = mx(ch, -mx(np.where(z > 1.6, np.hypot(np.abs(ax - 2.45), z - 1.6) - .62, np.abs(ax - 2.45) - .62), .3 - z))
    b = mx(mx(mx(np.abs(ax - 1.15) - .55, np.abs(ay - 2.2) - .35), z - 6.6), 0 * z - 9)
    ring = mx(np.abs(np.hypot(x, z - 4.6) - 1.0) - .22, np.abs(ay - 2.2) - .32)
    cap = box((x, ay, z), (0, 1.85, 8.75), (2.5, .68, .18), .05)
    tw = mx(mx(mx(np.abs(ax - 1.75) - .42, np.abs(ay - 1.85) - .42), 8.8 - z), z - 11.2)
    lin = box(p, (0, 0, 11.35), (2.6, 2.45, .22), .06)
    lin = mn(lin, mx(mx(ax - 2.3, ay - 2.1), mx(11.5 - z, z - 12.3 + ay * .5)))
    d = U(ch, b, ring, cap, tw, lin)
    d = mx(d, -mx(growth(x, z - 7.4, .7), 2.22 - ay))
    d = mx(d, -(ell(p, (-3.6, 2.2, 6.2), (1.0, 1.0, 1.3)) + .5 * noise(x, y, z, .7, 4)))
    cop = mx(mx(ax - 1.3, np.abs(y - .15) - .12), np.abs(z - 9.7) - .85)
    cop = mn(cop, mx(np.abs(np.hypot(x, z - 10.0) - .75) - .07, np.abs(y - .3) - .09))
    cop = mn(cop, box((ax, y, z), (1.32, .15, 9.9), (.1, .22, 1.4), .02))
    cop = mn(cop, cyl(p, (0, .15, 11.9), .12, 1.0))
    cop = mn(cop, mx(torus(p, (0, .15, 12.35), .55, .07), -BIG))
    cop = mn(cop, box(p, (0, .15, 12.35), (.55, .05, .05), .01))
    chute = U(box(p, (0, -1.0, 8.95), (1.3, 1.6, .07), .02), box((ax, y, z), (1.3, -1.0, 9.15), (.08, 1.6, .25), .02))
    out("rl_wheelhouse", g, {"ik_stone": weather(p, d, .09, 5, .012), "ik_metal": cop, "ik_wood": chute}, 21000, 1.8, 1.0)


def moot():
    """The moot hall: stone undercroft, jettied frame, a crossing gable, balcony and outside stair."""
    g = Grid((-6.2, -5.0, -.8), (6.2, 5.6, 11.6), .09)
    x, y, z = p = g.p
    ax, ay = np.abs(x), np.abs(y)
    fr = {"st": None}
    st = mx(mx(ax - 4.2, ay - 3.0), z - 2.9) + courses(x + y, z, .9, .45, .035, .035, .022, 4)
    st = mx(st, -mx(mx(np.where(z > 1.7, np.hypot(ax - 1.2 * 0, z - 1.7) - .85, ax - .85), 2.4 - y), -1 - z))
    st = mx(st, -mx(mx(np.abs(ax - 2.7) - .45, np.abs(z - 1.6) - .5), 2.6 - y))
    st = mn(st, mx(mx(mx(np.abs(ax - 4.2) - .4, np.abs(ay - 3.0) - .4), z - 2.4 + .0), -BIG))
    st = mn(st, box(p, (-3.0, -3.3, 5.2), (.62, .5, 6.0), .06) + .3 * courses(x, z, .6, .3, .02, .02, .01, 3))
    st = mn(st, box(p, (-3.0, -3.3, 11.0), (.78, .66, .16), .04))
    # plaster boxes and their frames: the long range and the crossing gable
    pl = mx(mx(ax - 4.6, ay - 3.4), mx(3.0 - z, z - 5.9))
    g1 = mx(mx(ax - 4.5, ay * .82 + z * .57 - (9.6 * .57)), 5.8 - z)
    gx = x - 1.3
    pl2 = mx(mx(np.abs(gx) - 1.9, np.abs(y - 1.0) - 3.2), mx(3.0 - z, z - 6.4))
    g2 = mx(mx(np.abs(y - 1.0) - 3.1, np.abs(gx) * .87 + z * .5 - (9.5 * .5)), 6.2 - z)
    pl = U(pl, g1, pl2, g2)
    win = mx(np.abs(np.abs(x + 2.9) - .5) - .36, np.abs(z - 4.6) - .55)
    win = mn(win, mx(np.abs(np.abs(gx) - .5) - .34, np.abs(z - 4.95) - .6))
    win = mn(win, mx(np.abs(np.abs(y + .9) - 1.1) - .38, np.abs(z - 4.6) - .55) + 9 * (ax < 4.3))
    outer = mx(-pl - .22, -BIG)
    pl = mx(pl, -mx(win, outer * 0 + pl + 0 - 9 * 0)) if False else pl
    u = np.where(ax > 4.35, y, x)
    skin = np.abs(pl) - .09
    grid = mn(np.abs(((u + 40.6) % 1.2) - .6) - .1, mn(np.abs(z - 3.1) - .13, mn(np.abs(z - 5.75) - .12, np.abs(z - 4.0) - .08)))
    dia = np.abs(((u + 40.6) % 2.4) - 1.2) - (z - 3.1) * .7
    grid = mn(grid, mx(np.abs(dia) - .08, np.abs(z - 3.55) - .5))
    wood = mx(skin, grid)
    gable = mx(skin, mn(np.abs(gx) - .09, np.abs(np.abs(gx) - (z - 6.3) * .55) - .08))
    wood = mn(wood, mx(gable, mx(6.2 - z, 3.9 - y)))
    wood = mn(wood, mx(mx(np.abs(win) - .07, np.abs(pl) - .13), -BIG))
    glass = mx(win, np.abs(pl) - .05)
    for sx in (-4.2, -1.4, 1.4, 4.2):
        wood = mn(wood, mx(mx(np.abs(x - sx) - .12, np.abs(np.abs((ay - 3.0) - (z - 2.3) * .6)) - .1), np.abs(z - 2.65) - .35))
    # balcony along the west half of the front, and a covered stair down from it
    bal = box(p, (-2.7, 4.05, 3.05), (2.1, .75, .08), .02)
    bal = mn(bal, mx(mx(np.abs(np.abs(x + 2.7) - 1.95) - .09, np.abs(y - 4.65) - .09), mx(-.4 - z, z - 5.6)))
    bal = mn(bal, box(p, (-2.7, 4.7, 4.05), (2.05, .05, .06), .01))
    bal = mn(bal, mx(mx(np.abs(((x + 40.1) % .3) - .15) - .035, np.abs(y - 4.7) - .03), mx(np.abs(x + 2.7) - 2.0, np.abs(z - 3.55) - .5)))
    s = np.clip((x + 5.9 + 0) / 0.001, 0, 1)
    ts = np.clip((4.6 - y) / 5.4, 0, 1) * 3.0
    stp = np.floor(ts / .25 + .5) * .25
    sta = mx(mx(np.abs(x + 5.35) - .5, np.abs(z - stp + .06) - .07), mx(-y - .8, y - 4.6))
    sta = mn(sta, mx(mx(np.abs(np.abs(x + 5.35) - .52) - .05, np.abs(z - ts + .12) - .16), mx(-y - .9, y - 4.7)))
    sta = mn(sta, mx(mx(np.abs(x + 5.87) - .04, np.abs(z - ts - .95) - .05), mx(-y - .9, y - 4.7)))
    sta = mn(sta, box(p, (-5.2, -1.4, 3.02), (.7, .75, .08), .02))
    wood = U(wood, bal, sta)
    def shin(d, t):
        return d + .055 * ((t % .34) / .34) + .03 * noise(x, y, z, .3, 3)
    r1 = mx(mx(ay * .82 + z * .57 - (9.95 * .57), -(ay * .82 + z * .57 - 9.95 * .57 + .24)), mx(ax - 5.1, 5.3 - z))
    r2 = mx(mx(np.abs(gx) * .87 + z * .5 - (9.95 * .5), -(np.abs(gx) * .87 + z * .5 - 9.95 * .5 + .24)), mx(np.abs(y - 1.05) - 3.7, 5.9 - z))
    r2 = mx(r2, -mx(ay * .82 + z * .57 - (9.7 * .57), y - 2.4) * 1.0 - 0) if False else r2
    r3 = mx(mx(np.abs(z - 5.75 + (y - 3.4) * .42) - .09, np.abs(x + 2.7) - 2.25), mx(3.35 - y, y - 5.1))
    rf = U(shin(r1, ay * .57 - z * .82 + 40), shin(r2, np.abs(gx) * .5 - z * .87 + 40), shin(r3, y))
    fd = mx(mx(ax - .84, np.abs(y - 2.75) - .06), z - 2.5)
    fd = plank(p, fd, x, .28, .014)
    out("rl_moot", g, {"ik_stone": weather(p, st, .05, 5, .008), "ik_linen": pl + .02 * noise(x, y, z, .4, 3), "ik_wood": U(wood, fd), "ik_thatch": rf, "ik_window": glass - .03}, 30000, 1.2, .8)


def updeck():
    """An upper walkway ring on short iron-shod corbels: the air under it stays clear for the path."""
    g = Grid((-7.3, -7.3, -1.35), (7.3, 7.3, 1.35), .085)
    x, y, z = p = g.p
    r = np.hypot(x, y)
    a = np.arctan2(x, y)
    n = 72
    s = math.tau / n
    f = np.abs(((a + s / 2) % s) - s / 2) * r
    d = mx(mx(r - 6.9, 4.1 - r), np.abs(z + .06) - .06)
    d = mx(d, -mx(.02 - f + 0, -.09 - z) * 1.0) if False else d + .012 * (f < .03)
    d = mn(d, mx(np.abs(r - 6.7) - .1, np.abs(z + .2) - .12))
    d = mn(d, mx(np.abs(r - 4.6) - .1, np.abs(z + .2) - .12))
    s16 = math.tau / 16
    f16 = np.abs(((a + s16 / 2) % s16) - s16 / 2) * r
    d = mn(d, mx(mx(f16 - .1, np.abs(z + .26) - .12), mx(r - 6.95, 3.4 - r)))
    d = mn(d, mx(mx(f16 - .09, np.abs((r - 4.2) - (z + 1.2) * 1.7) - .13), mx(-1.25 - z, z + .2)))
    d = mn(d, mx(mx(f16 - .07, np.abs(r - 6.8) - .07), np.abs(z - .55) - .6))
    d = mn(d, np.hypot(r - 6.8, z - 1.08) - .055)
    d = mn(d, np.hypot(r - 6.8, z - .6) - .04)
    out("rl_updeck", g, {"ik_wood": d + .01 * noise(x, y, z, .2, 3)}, 12000, 0, .4)


def aqgate():
    """A lifting gate over the aqueduct channel (3 m wide): stone posts, a screw and hand-wheel."""
    g = Grid((-2.7, -.8, -.4), (2.7, .8, 5.6), .05)
    x, y, z = p = g.p
    ax, ay = np.abs(x), np.abs(y)
    st = mx(mx(np.abs(ax - 2.0) - .36, ay - .42), z - 3.6) + courses(x + y, z, .8, .48, .02, .02, .014, 3)
    st = mn(st, box((ax, y, z), (2.0, 0, .15), (.5, .56, .5), .05))
    st = mn(st, box(p, (0, 0, 3.75), (2.55, .52, .2), .05))
    st = mn(st, mx(mx(ax - 1.9 + (z - 3.9) * .9, ay - .4), mx(3.9 - z, z - 4.7)))
    st = mx(st, -mx(growth(x, z - 4.25, .3), .34 - ay))
    st = mx(st, -mx(mx(np.abs(ax - 1.66) - .1, ay - .13), z - 3.5))
    cop = mx(mx(ax - 1.68, ay - .07), np.abs(z - 2.95) - .5)
    cop = mn(cop, mx(mx(ax - 1.68, ay - .1), np.abs(np.abs(z - 2.95) - .42) - .06))
    cop = mn(cop, mx(np.abs(np.hypot(x, z - 2.95) - .32) - .04, ay - .11))
    cop = mn(cop, cyl(p, (0, 0, 4.4), .07, 2.2))
    cop = mn(cop, torus(p, (0, 0, 5.35), .5, .055))
    cop = mn(cop, U(box(p, (0, 0, 5.35), (.5, .04, .04), .01), box(p, (0, 0, 5.35), (.04, .5, .04), .01)))
    out("rl_aqgate", g, {"ik_stone": weather(p, st, .04, 5, .006), "ik_metal": cop}, 8000, .6, .4)


def flare(p, z0, R, H, lift=.3, sq=1.0):
    """A square roof with a concave sweep and lifted corners, eave at z0."""
    x, y, z = p
    ax, ay = np.abs(x), np.abs(y) * sq
    m = mx(ax, ay)
    zz = z - lift * (mn(ax, ay) / R) ** 2 * (m / R)
    t = (zz - z0) / H
    r = np.interp(t, [-.02, 0, .12, .3, .6, 1.0], [R, R, R * .74, R * .48, R * .22, .03])
    d = mx(m - r, z0 - zz) * .72
    under = mx(m - r + .3, 0 * z - 9)
    d = mx(d, -mx(mx(under, z0 + .1 * 0 - zz + 0), zz - z0 - .02))
    rib = np.abs(((np.where(ax > ay, y, x) + 40.25) % .5) - .25)
    d = d - .03 * (rib < .07) + .035 * (((zz + 40) % .3) / .3)
    return mn(d, mx(np.abs(mx(m - R + .06, -BIG)) - .07, np.abs(zz - z0) - .09))


def watch():
    """Vareth's watch: a battered stone shaft with buttressed corners, a jettied timber gallery, a
    lantern room and two sweeping roofs. 19 m."""
    g = Grid((-4.3, -4.3, -1.6), (4.3, 4.3, 20.6), .098)
    x, y, z = p = g.p
    ax, ay = np.abs(x), np.abs(y)
    m = mx(ax, ay)
    u = np.where(ax > ay, y, x)
    R0 = np.interp(z, [-1.6, 0, 11.5], [3.1, 2.75, 1.85])
    st = mx(m - R0, z - 11.6) + courses(u, z, 1.15, .55, .035, .035, .022, 4)
    bt = mx(mx(np.abs(ax - R0 + .1) - .42, np.abs(ay - R0 + .1) - .42), z - 10.4)
    st = mn(st, bt + courses(u, z, .8, .55, .03, .03, .02, 6))
    for h, o in ((3.4, .2), (11.0, .35)):
        st = mn(st, mx(m - R0 - o, np.abs(z - h) - .16))
    slot = lancet(u, z - 6.6, .3, 1.2, 1.7)
    st = mx(st, -mx(mx(slot, 6.6 - z), R0 - .5 - m))
    st = mn(st, mx(mx(np.abs(slot - .1) - .09, 6.5 - z), m - R0 - .1))
    dr = lancet(x, z, .8, 1.7, 1.7)
    st = mx(st, -mx(mx(dr, -1.2 - z), 2.0 - y))
    st = mn(st, mx(mx(np.abs(dr - .16) - .15, -.2 - z), mx(y - 3.0, 1.5 - y)))
    door = plank(p, mx(mx(dr - .02, np.abs(y - 2.2) - .07), -1 - z), x, .27, .014)
    wd = box(p, (0, 0, 11.75), (3.1, 3.1, .13), .02)
    wd = mn(wd, mx(mx(np.abs((m - 2.0) - (z - 10.6) * .95) - .1, np.abs(z - 11.1) - .55), np.abs(np.abs(u) - 1.35) - .11))
    rail = mx(mx(np.abs(m - 2.95) - .05, np.abs(z - 12.75) - .06), -BIG)
    rail = mn(rail, mx(mx(np.abs(m - 2.95) - .04, np.abs(((u + 40.2) % .4) - .2) - .045), np.abs(z - 12.3) - .5))
    rail = mn(rail, mx(mx(np.abs(ax - 2.92) - .12, np.abs(ay - 2.92) - .12), mx(11.7 - z, z - 14.4)))
    room = mx(mx(m - 1.75, z - 14.6), 11.8 - z)
    win = mx(np.abs(np.abs(u) - .72) - .42, np.abs(z - 13.3) - .62)
    fr = mx(mx(np.abs(m - 1.75) - .1, mn(np.abs(np.abs(u) - .06) - .1, mn(np.abs(np.abs(u) - 1.45) - .14, mn(np.abs(z - 12.5) - .1, np.abs(z - 14.2) - .12)))), mx(11.8 - z, z - 14.5))
    gl = mx(room + .05, win)
    room = mx(room, -mx(win, 1.6 - m))
    up = mx(mx(np.abs(ax - 1.15) - .13, np.abs(ay - 1.15) - .13), mx(15.4 - z, z - 17.4))
    up = mn(up, mx(mx(m - 1.2, z - 16.0), 15.3 - z))
    r1 = flare(p, 14.35, 3.55, 2.6, .5)
    r1 = mx(r1, z - 16.0)
    r2 = flare(p, 17.2, 2.15, 2.7, .4)
    gl = mn(gl, box(p, (0, 0, 16.7), (.4, .4, .45), .1))
    ir = cone(p, (0, 0, 19.6), (0, 0, 20.4), .09, .03)
    out("rl_watch", g, {"ik_stone": weather(p, st, .06, 5, .01), "ik_wood": U(wd, rail, room, fr, up, door), "ik_shingle": mn(r1, r2), "ik_window": gl, "ik_iron": ir}, 30000, 2.2, 1.0)


def lodge():
    """A long low hall: sweeping hipped roof, a stone arcade porch lit from within, timber above. 13 x 7 m."""
    g = Grid((-7.8, -4.9, -1.2), (7.8, 4.9, 8.4), .088)
    x, y, z = p = g.p
    ax, ay = np.abs(x), np.abs(y)
    st = mx(mx(ax - 6.2, y - 3.1), mx(-3.1 - y, z - 3.3)) + courses(x + y, z, .95, .46, .035, .035, .022, 4)
    b = ((x + 40 * 2.4 + 1.2) % 2.4) - 1.2
    ar = mx(mx(lancet(b, z, .82, 1.55, 1.35), ax - 6.0), 1.4 - y)
    st = mx(st, -mx(ar, -.8 - z))
    st = mx(st, -mx(mx(mx(ax - 5.7, np.abs(y - 1.9) - .75), z - 3.0), -.05 - z))
    st = mn(st, mx(mx(np.abs(lancet(b, z, .82, 1.55, 1.35) - .12) - .1, ax - 6.1), mx(mx(y - 3.22, 2.7 - y), .1 - z)))
    st = mn(st, mx(mx(np.abs(((x + 40 * 2.4) % 2.4) - 1.2) - .2 - .12 * np.clip(1.2 - z, 0, 1), z - 3.1), mx(y - 3.5, 2.6 - y)))
    st = mn(st, box(p, (0, .3, -.5), (6.7, 4.2, .52), .08))
    st = mn(st, box(p, (0, 0, 3.4), (6.4, 3.3, .13), .04))
    gl = mx(mx(np.abs(b) - .5, np.abs(z - 1.5) - .75), mx(np.abs(y - 1.12) - .06, ax - 5.6))
    wl = mx(mx(ax - 6.0, ay - 2.9), mx(3.4 - z, z - 5.2))
    u = np.where(ax > 5.9, y, x)
    wl = plank(p, wl, u, .3, .013)
    c = np.abs(((u + 40.0) % 1.2) - .6)
    wn = mx(mx(c - .3, np.abs(z - 4.35) - .42), -mx(ax - 5.7, ay - 2.6))
    gl = mn(gl, mx(wn, mx(ax - 5.96, ay - 2.86)))
    wl = mx(wl, -mx(wn, -mx(ax - 5.86, ay - 2.76)))
    wl = mn(wl, mx(mx(np.abs(((u + 40.6) % 1.2) - .6) - .09, mx(np.abs(mx(ax - 6.0, ay - 2.9)) - .09, -BIG)), np.abs(z - 4.3) - .95))
    wl = mn(wl, mx(np.abs(mx(ax - 6.0, ay - 2.9)) - .11, mn(np.abs(z - 3.55) - .1, np.abs(z - 5.1) - .12)))
    # hipped sweep: a ridge along x
    q = (np.clip(ax - 3.9, 0, 9), y, z)
    rf = flare(q, 4.95, 4.2, 3.2, .5)
    rf = mx(rf, -mx(ax - 5.6, ay - 2.5) * 0 - 9)
    rd = mx(mx(np.abs(y) - .14, ax - 4.1), np.abs(z - 8.0) - .16)
    for s in (-1, 1):
        rd = mn(rd, cone(p, (s * 4.0, 0, 8.05), (s * 4.7, 0, 8.35), .14, .05))
    rk = mx(mx(np.abs(((ax + .3) % .9) - .45) - .07, np.abs(ay - 3.4) - .5), np.abs(z - 4.85) - .08)
    out("rl_lodge", g, {"ik_stone": weather(p, st, .05, 5, .008), "ik_wood": U(wl, rd, rk), "ik_shingle": rf, "ik_window": gl}, 28000, 1.4, .9)


def tollpost():
    """One of the toll towers: slim stone, a pierced lantern head, a swept cap. 7.6 m."""
    g = Grid((-1.75, -1.75, -2.6), (1.75, 1.75, 8.2), .058)
    x, y, z = p = g.p
    ax, ay = np.abs(x), np.abs(y)
    m = mx(ax, ay)
    u = np.where(ax > ay, y, x)
    R0 = np.interp(z, [-2.6, 0, 4.7], [1.2, .98, .78])
    d = mx(m - R0, z - 4.8) + courses(u, z, .8, .42, .03, .03, .02, 4)
    d = mx(d, -mx(mx(lancet(u, z - 1.0, .42, 2.4, 1.6), 1.0 - z), R0 - .12 - m))
    d = mx(d, -mx(growth(u, z - 4.05, .26) , R0 - .06 - m))
    for h, o in ((.45, .2), (4.75, .22), (4.98, .34)):
        d = mn(d, mx(m - .9 - o * .7, np.abs(z - h) - .12))
    d = mn(d, mx(mx(np.abs(ax - .66) - .16, np.abs(ay - .66) - .16), mx(5.0 - z, z - 6.1)))
    d = mn(d, mx(mx(m - .86, z - 6.35), 5.75 - z))
    gl = box(p, (0, 0, 5.4), (.26, .26, .34), .06)
    ir = mx(mx(np.abs(ax - .28) - .035, np.abs(ay - .28) - .035), np.abs(z - 5.4) - .42)
    ir = mn(ir, cone(p, (0, 0, 7.6), (0, 0, 8.05), .06, .02))
    out("rl_tollpost", g, {"ik_stone": weather(p, d, .04, 5, .007), "ik_shingle": flare(p, 6.25, 1.5, 1.55, .3), "ik_glow": gl, "ik_iron": ir}, 9500, 1.5, .6)


def hanging():
    """A long war-hanging, forked at the foot, with the gold Growth sign. 1.5 x 5 m, top at z=0."""
    g = Grid((-1.05, -.3, -5.4), (1.05, .35, .3), .03)
    x, y, z = p = g.p
    ax = np.abs(x)
    sway = .07 * np.sin(z * 1.3) * np.clip(-z / 4, 0, 1) + .035 * np.sin(x * 7 + z * .8) * np.clip(-z / 2, 0, 1)
    sh = mx(mx(ax - .72 - .02 * np.sin(z * 9), z + .08), -5.15 + .75 * (1 - ax / .72) - z)
    c = mx(sh, np.abs(y - sway) - .026)
    rim = mx(mx(-sh - .075, sh), np.abs(y - sway) - .036)
    em = mx(growth(x, z + 1.75, .56), np.abs(y - sway) - .042)
    em = mn(em, mx(mx(np.abs(x) - .025, np.abs(z + 3.1) - .55), np.abs(y - sway) - .04))
    wd = hcyl(p, (0, 0, 0), .055, 1.9, 0)
    out("rl_hanging", g, {"ik_crimson": c, "ik_gold": U(rim, em, ell(p, (.98, 0, 0), (.08, .08, .08)), ell(p, (-.98, 0, 0), (.08, .08, .08))), "ik_wood": wd}, 6500, 0, .3)


def temple():
    """The Grove's temple front: one tall arch over a flight of steps, broken lancet wings, root-gripped. 27 m."""
    g = Grid((-14.0, -2.6, -.8), (14.0, 5.0, 14.4), .104)
    x, y, z = p = g.p
    ax = np.abs(x)
    ya = np.abs(y)
    cj = courses(x + y, z, 1.25, .6, .04, .04, .025, 7)
    base = 1.6
    s = mx(mx(ax - 3.9, z - (base - .267 * np.floor(np.clip((y - .9) / .62, 0, 6)) - .0)), mx(y - 4.65, -1.5 - y))
    pl = mx(mx(ax - 13.2, ya - 1.5), z - np.interp(ax, [0, 5.4, 5.5, 14], [base, base, 1.0, 1.0])) + cj * .5
    o = np.where(z > 7.4, np.hypot(ax, z - 7.4) - 3.0, ax - 3.0)
    arch = mx(mx(np.abs(o - .75) - .75, ya - 1.05), 1.4 - z) + cj * (z < 7.4)
    va = np.arctan2(x, z - 7.4)
    arch = arch + .03 * ((np.abs(((va * 9.5) % 1) - .5) < .05) & (z > 7.4))
    arch = mn(arch, mx(mx(np.abs(o - .12) - .16, ya - 1.25), 1.4 - z))
    arch = mn(arch, mx(mx(np.abs(o - 1.42) - .16, ya - 1.25), 7.2 - z))
    pr = mx(mx(np.abs(ax - 4.75) - .55, ya - 1.45), z - 9.2 + .5 * noise(x, y, z, .8, 4)) + cj
    pr = mn(pr, mx(mx(np.abs(ax - 4.75) - .72, ya - 1.6), np.abs(z - 7.4) - .2))
    crest = cone(p, (0, 0, 11.4), (0, 0, 13.6), .55, .1)
    crest = mn(crest, mx(mx(np.hypot(x, z - 12.0) - .85, ya - .5), -BIG))
    crest = mn(crest, mx(growth(x, z - 12.0, .78), ya - .62))
    w = np.array([0.0])
    top = np.interp(ax + .6 * np.sign(x), [5, 6.5, 8.2, 9.6, 11, 12.2, 13.4], [8.2, 7.4, 5.4, 7.8, 8.8, 5.2, 2.2]) + 1.1 * noise(x, y, z * .4, .9, 9)
    c = np.abs(((ax - 5.4) % 2.55) - 1.275)
    wl = mx(mx(mx(np.abs(ax - 9.2) - 3.95, ya - .62), z - top), -BIG) + cj
    lc = mx(lancet(c, z - 1.0, .72, 4.2, 1.7), 1.0 - z)
    wl = mx(wl, -lc)
    wl = mn(wl, mx(mx(mx(np.abs(lc - .13) - .11, ya - .8), z - top), np.abs(ax - 9.2) - 4.0))
    wl = mn(wl, mx(mx(np.abs(((ax - 5.4 + 1.275) % 2.55) - 1.275) - .26, ya - 1.05), mx(z - top - .3, np.abs(ax - 9.3) - 4.0)))
    ends = mx(mx(np.abs(ax - 12.8) - .62, ya - 1.2), z - np.where(x > 0, 9.6, 6.6) + 1.2 * np.abs(ax - 12.8) + .7 * noise(x, y, z, .7, 8)) + cj
    d = U(s, pl, arch, pr, crest, wl, ends)
    d = mx(d, -(ell(p, (-3.6, 0, 10.6), (1.1, 1.8, .9)) + .5 * noise(x, y, z, .6, 2)))
    rs = np.random.RandomState(15)
    t = None
    for i in range(12):
        sg = 1 if i % 3 else -1
        x0 = sg * rs.uniform(4.2, 11.5)
        h = float(np.interp(abs(x0), [4, 5.5, 8.2, 11], [9.2, 8, 5.6, 8.2]))
        e = x0 + sg * rs.uniform(.2, 2.0)
        yf = 1 if i % 4 else -1
        c0 = tube(p, [(x0 - sg * 1.0, -.6 * yf, h + .2), (x0, .5 * yf, h + .25), (x0 + .25 * math.sin(i), 1.3 * yf, h * .65), (e, 1.5 * yf, h * .28), (e + .3 * sg, 2.2 * yf, .2), (e + sg * .9, 3.0 * yf, -.5)], rs.uniform(.17, .34), .1, .08)
        t = c0 if t is None else S(t, c0, .12)
    t = grain((x, y + 3, z), t, .025, 12)
    out("rl_temple", g, {"ik_stone": weather(p, d, .08, 5, .012), "ik_bark": t}, 36000, 1.8, 1.1)


def hooded():
    """A hooded mourner, hands folded, on a block. 3.4 m."""
    g = Grid((-.95, -.85, -.3), (.95, .85, 3.6), .032)
    x, y, z = p = g.p
    a = np.arctan2(x, y)
    r = np.hypot(x, y * 1.12)
    rob = r - np.interp(z, [.9, 1.0, 1.7, 2.35, 2.72, 2.9], [.6, .56, .42, .45, .3, .12]) + .025 * np.cos(a * 11 + z * 1.2) * np.clip((2.4 - z) / 1.2, 0, 1)
    rob = mx(mx(rob, .85 - z), z - 2.9)
    hd = S(ell(p, (0, .04, 3.02), (.27, .31, .36)), rob, .1)
    hd = mx(hd, -ell(p, (0, .34, 2.95), (.17, .22, .25)))
    hd = S(hd, ell(p, (0, .16, 2.93), (.13, .14, .19)), .02)
    for s in (-1, 1):
        hd = S(hd, tube(p, [(s * .42, .02, 2.42), (s * .46, .24, 1.98), (s * .06, .46, 2.02)], .14, .1, .04), .06)
    hd = S(hd, ell(p, (0, .5, 2.05), (.1, .08, .15)), .04)
    pl = U(box(p, (0, 0, .4), (.72, .72, .42), .04), box(p, (0, 0, .82), (.8, .8, .07), .03), box(p, (0, 0, -.02), (.86, .8, .16), .04))
    out("rl_hooded", g, {"ik_stone": weather(p, mn(hd, pl), .03, 6, .005)}, 7500, .9, .4)


def gateroots():
    """The Rootbound Gate's crown: roots thick as horses meet over the pediment and pour down both
    shoulders into the banks. 44 m; stands before rl_rootface."""
    g = Grid((-23.0, -2.0, -1.5), (23.0, 5.6, 22.5), .15)
    x, y, z = p = g.p
    rs = np.random.RandomState(19)
    t = None
    def add(pts, a, b, k=.2):
        nonlocal t
        c = tube(p, pts, a, b, .18)
        t = c if t is None else S(t, c, k)
    for i in range(16):
        s = 1 if i % 2 else -1
        j = i // 2
        e = 13.2 + j * 1.2 + rs.uniform(-.4, .4)
        yy = 1.0 + rs.uniform(0, 1.3)
        add([(-s * rs.uniform(.4, 2.6), .2, 19.6 - .3 * j + rs.rand()), (s * 3.2, .7 + .2 * math.sin(i), 18.6 - .25 * j), (s * (7.6 + .1 * j), 1.4 + .3 * math.sin(i * 2), 16.4 - .1 * j),
             (s * (12.6 + .25 * j), 2.0 + yy * .3, 13.4 - .3 * j), (s * (e + .3), 2.0 + yy, 8.2 - .35 * j), (s * (e + 1.0), 2.6 + yy, 3.6 - .2 * j), (s * (e + 2.2), 3.0 + yy, .4), (s * (e + 3.3), 3.2 + yy, -1.3)], rs.uniform(.5, .95), rs.uniform(.22, .4))
    for i in range(10):      # finer ones hold the pylons
        s = 1 if i % 2 else -1
        a = 8.4 + (i // 2) * .95
        add([(s * a, 1.2, 16.0), (s * (a + .4 * math.sin(i)), 2.35, 13.2), (s * (a + .5 * math.sin(i * 2.2)), 2.2, 9), (s * (a + .5 * math.sin(i * 1.3 + 1)), 2.6, 4.5), (s * (a + .6 * math.sin(i)), 3.2, .3), (s * (a + .4), 4.1, -1.0)], rs.uniform(.2, .36), .12, .12)
    t = grain((x, y + 4, z), t, .05, 14)
    p2 = (x, y, z - 17.2)
    r = np.hypot(x, z - 17.2)
    em = mx(np.abs(r - 1.95) - .17, np.abs(y - 1.75) - .2)
    em = mn(em, mx(growth(x, z - 17.2, 1.75), np.abs(y - 1.75) - .16))
    back = mx(r - 2.0, np.abs(y - 1.45) - .16)
    out("rl_gateroots", g, {"ik_bark": weather(p, t, .05, 5, .01), "ik_metal": em, "ik_dark": back}, 34000, 1.8, 1.6)


def goldshrine():
    """The Woodland Shrine's canopy: a gabled lancet between two lesser ones, and in it the Growth
    sign wrought as a gold tree. 10 m wide, 9 m high; open behind."""
    g = Grid((-6.0, -1.8, -.6), (6.0, 1.8, 10.4), .068)
    x, y, z = p = g.p
    ax, ya = np.abs(x), np.abs(y)
    cj = courses(x + y, z, .9, .46, .03, .03, .02, 5)
    o = lancet(x, z, 1.75, 4.3, 1.35)
    gb = mx(ax * .8 + z * .6 - 9.35 * .6, ya - .55)
    gb = mx(mx(gb, -o), 3.6 - z)
    gb = mn(gb, mx(np.abs(ax * .8 + z * .6 - 9.5 * .6) - .16, mx(ya - .8, 5.0 - z)))
    rb = BIG + 0 * x
    for k_, dp in ((.13, 1.05), (.42, .85), (.7, .68)):
        rb = mn(rb, mx(np.abs(o - k_) - .13, ya - dp))
    col = mx(mx(np.abs(ax - 2.35) - .42, ya - .85), z - 5.6) + cj
    col = mn(col, mx(mx(np.abs(ax - 2.35) - .55, ya - 1.0), mn(np.abs(z - 4.3) - .14, z - .75)))
    col = mn(col, cone((ax, y, z), (2.75, 0, 5.4), (2.75, 0, 7.6), .4, .06))
    o2 = lancet(ax - 3.95, z, .88, 2.7, 1.3)
    w = mx(mx(mx(np.abs(ax - 4.0) - 1.3, ya - .5), z - 5.3 + .65 * np.abs(ax - 3.9)), -o2) + cj
    w = mn(w, mx(mx(np.abs(o2 - .13) - .12, ya - .7), ax - 5.4))
    w = mn(w, mx(mx(np.abs(ax - 5.2) - .33, ya - .72), z - 4.5) + cj)
    w = mn(w, cone((ax, y, z), (5.2, 0, 4.4), (5.2, 0, 5.9), .3, .05))
    d = U(mx(gb, -.0 - z), mx(rb, -.4 - z), col, w, cone(p, (0, 0, 9.3), (0, 0, 10.3), .2, .04))
    d = mx(d, -(ell(p, (4.9, 0, 5.4), (.9, 1.4, .7)) + .4 * noise(x, y, z, .5, 3)))
    gd = None
    for i in range(7):
        s = (i - 3) / 3.0
        pts = [(0, 0, .5), (.1 * s, 0, 1.6), (.25 * s, .05, 2.5), (1.05 * s, 0, 3.5 + .5 * (1 - abs(s))), (1.3 * s, 0, 4.4 + 1.2 * (1 - abs(s)))]
        c = tube(p, pts, .17, .04, .06)
        gd = c if gd is None else S(gd, c, .06)
        for q in range(3):
            b = pts[3]
            gd = mn(gd, tube(p, [b, (b[0] + .3 * math.cos(q * 2 + i), .05, b[2] + .35 + .1 * q)], .045, .02))
    for i in range(6):
        s = (i - 2.5) / 2.5
        gd = S(gd, tube(p, [(0, 0, .9), (.5 * s, .05, .45), (1.35 * s, .1, .12)], .1, .035, .04), .05)
    rs = np.random.RandomState(4)
    lf = BIG + 0 * x
    for i in range(46):
        a = rs.uniform(0, math.pi)
        rr = rs.uniform(.55, 1.45)
        lf = mn(lf, ell(p, (math.cos(a) * rr * .95, rs.uniform(-.12, .12), 3.9 + math.sin(a) * rr * 1.35), (.1, .05, .13)))
    t = None
    for i in range(8):
        s = 1 if i % 2 else -1
        j = i // 2
        c = tube(p, [(-s * .4, .3, 9.4 - .1 * j), (s * 1.6, .75, 7.7 - .2 * j), (s * (2.9 + .2 * j), .85, 5.8 - .3 * j), (s * (4.2 + .3 * j), .9, 4.9 - .5 * j), (s * (5.2 + .1 * j), 1.0, 2.2), (s * (5.5 + .1 * j), 1.3, -.4)], .2, .09, .06)
        t = c if t is None else S(t, c, .08)
    t = grain((x, y + 2, z), t, .02, 12)
    out("rl_goldshrine", g, {"ik_stone": weather(p, d, .04, 5, .008), "ik_bark": t}, 22000, 1.2, .8)
    clear()
    out("rl_goldtree", g, {"ik_goldtree": mn(gd, lf)}, 7000, 0, .5)


JOBS = {"watch": watch, "lodge": lodge, "tpost": tollpost, "hang": hanging, "temple": temple, "hooded": hooded, "groots": gateroots, "gshrine": goldshrine, "wound": wound, "canker": canker, "stump": stump, "snag": snag, "fig": fig, "web": rootweb, "fungi": fungi, "burst": burst, "heart": heart, "marker": marker, "moon": moongate,
        "face": rootface, "gtower": gatetower, "toll": tollhouse, "wheel": wheel, "whouse": wheelhouse, "moot": moot, "updeck": updeck, "aqgate": aqgate}

if __name__ == "__main__":
    for j in sys.argv[sys.argv.index("--") + 1].split(","):
        clear()
        JOBS[j]()
