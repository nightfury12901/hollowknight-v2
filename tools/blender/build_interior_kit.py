"""Interior kit for both regions (2026-12 completion pass): wall bays, vaults, doorways and floors that
dress any kit.room(), plus furniture and old machinery for the hospice, archives and seal works.

  blender -b --factory-startup --python tools/blender/build_interior_kit.py -- <job>[,<job>...]

Original designs, sculpted as distance fields (sculpt.py). Writes ik_* GLBs to
assets/environments/interior_kit/ and .blend sources to assets/blender_sources/interior_kit/.
Wall pieces: wall plane at y=0, room side +Y (Godot -Z at yaw 0). Materials bound in interior_art.gd.
"""
import math
import os
import random
import sys

import bpy
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import build_courtyard_overhaul as cb
import sculpt as sc
from sculpt import Grid, box, cone, courses, cyl, ell, fbm, lathe, noise, S, sstep, torus, U, weather

cb.OUT = os.path.join(HERE, "..", "..", "assets", "environments", "interior_kit")
cb.SRC = os.path.join(HERE, "..", "..", "assets", "blender_sources", "interior_kit")
cb.COL.update({"ik_stone": ("#cbb891", .85, 0), "ik_dark": ("#83765f", .85, 0), "ik_wood": ("#7a5534", .75, 0), "ik_metal": ("#a87b3e", .4, .8),
               "ik_iron": ("#4a4744", .5, .7), "ik_linen": ("#d9cdb2", .95, 0), "ik_cloth": ("#8a2f2a", .95, 0), "ik_paper": ("#e2d2a4", .9, 0),
               "ik_leather": ("#6d3b26", .7, 0), "ik_glass_a": ("#c07a28", .2, 0), "ik_glass_b": ("#3f8f86", .2, 0), "ik_clay": ("#a8623e", .8, 0),
               "ik_wax": ("#efe0b8", .6, 0), "ik_glow": ("#ffcf80", .5, 0), "ik_herb": ("#5d7a35", .9, 0), "ik_rune": ("#48d0b8", .4, 0)})
M = cb.M
BIG = 9.0


def out(name, g, parts, tris=9000, damp=.5, reach=.6):
    """One object per material; occlusion is read from everything together."""
    whole = None
    for d in parts.values():
        whole = d if whole is None else np.minimum(whole, d)
    vol = {k: max(int((d < 0).sum()), 1) ** .67 for k, d in parts.items()}
    tot = sum(vol.values())
    obs = []
    for k, d in parts.items():
        ob = sc.to_object(k, g, d, [M(k)], None, max(300, int(tris * vol[k] / tot)), damp, reach)
        me = ob.data
        n = len(me.vertices)
        P = np.empty(n * 3)
        me.vertices.foreach_get("co", P)
        _, ao, edge, dm = sc.shade(whole, g.lo, g.res, P.reshape(-1, 3), damp, reach)
        c = np.stack([ao, edge, dm, np.ones(n)], 1).astype(np.float32)
        me.color_attributes["Col"].data.foreach_set("color", c.ravel())
        obs.append(ob)
    cb.save(name, obs)


def R(p, c, a, axis=2):
    """Point set moved to c and turned by a about an axis: local coordinates of a turned part."""
    q = [p[0] - c[0], p[1] - c[1], p[2] - c[2]]
    i, j = [k for k in range(3) if k != axis]
    ca, sa = math.cos(a), math.sin(a)
    u, v = q[i] * ca + q[j] * sa, -q[i] * sa + q[j] * ca
    q[i], q[j] = u, v
    return tuple(q)


def hcyl(p, c, r, h, axis, rd=.015):
    """Cylinder centred at c along axis (0 x, 1 y, 2 z)."""
    i, j = [k for k in range(3) if k != axis]
    a = np.hypot(p[i] - c[i], p[j] - c[j]) - (r - rd)
    b = np.abs(p[axis] - c[axis]) - (h * .5 - rd)
    return np.hypot(np.maximum(a, 0), np.maximum(b, 0)) + np.minimum(np.maximum(a, b), 0) - rd


def plank(p, d, u, w=.2, k=.012):
    """Board joints cut into a wooden face, u across the boards."""
    f = np.abs(((u + 50 * w) % w) - w / 2)
    return d + k * sstep(w / 2 - .018, w / 2 - .002, f) + .008 * noise(p[0] * 3, p[1] * 3, p[2] * 3, .3, 5)


# ----------------------------------------------------------------------------------- rooms
def bay(name, living=False, kind=0):
    """A 4 x 6 m wall bay: moulded blind arch between engaged shafts, plinth, cornice and a relief."""
    H = 6.0
    g = Grid((-2.12, -.22, -.12), (2.12, .72, H + .12), .037)
    x, y, z = p = g.p
    ax = np.abs(x)
    zc = np.clip(z, 0, 9)
    a, sp = 1.34, 3.35
    if living:
        o = np.where(z > sp, np.hypot(x, z - sp) - a, ax - a)
    else:
        r = 2.0 * a
        o = np.where(z > sp, np.hypot(ax + a, z - sp) - r, ax - a)
    o = np.maximum(o, .55 - z)
    lim = lambda d: np.maximum(d, np.maximum(np.maximum(ax - 2, -z), z - H))
    j = courses(x, z, .95, .46, .028, .024, .012, 7)
    face = y - .17 + j * .9
    back = y - .03 + j * .5 * 0 + courses(x + .2, z, .62, .31, .02, .012, .006, 9)
    wall = np.where(o < 0, np.maximum(back, -9), face)
    wall = np.maximum(wall, -.2 - y)
    d = lim(wall)
    for off, w, dep in ((.07, .07, .3), (.24, .06, .25), (-.06, .045, .2)):
        d = np.minimum(d, lim(np.maximum(np.hypot(np.maximum(np.abs(o - off) - w * .5, 0), np.maximum(y - dep + w * .5, 0)) - w * .5, .5 - z)))
    # Relief inside the arch.
    if kind == 1:   # two plain lancets with a quatrefoil over them
        lx = np.abs(ax - .56)
        lan = np.where(z > 2.7, np.hypot(lx + .35, z - 2.7) - .8, lx - .45)
        t = np.maximum(np.abs(lan) - .05, .7 - z)
        q4 = np.minimum(np.hypot(ax - .17, z - 3.78), np.hypot(x, np.abs(z - 3.78) - .17)) - .2
        t = np.minimum(t, np.abs(q4) - .045)
        t = np.minimum(t, np.maximum(np.abs(z - .72) - .06, ax - 1.25))
    elif living:      # a tree whose roots mirror its crown
        t = np.minimum(np.abs(x) - .085 - .05 * np.abs(z - 2.5) ** 2, BIG)
        t = np.maximum(t, np.abs(z - 2.5) - 1.0)
        for s in (1, -1):
            zz = (z - 2.5) * s
            for k, (h0, rr) in enumerate(((.25, .85), (.5, .62), (.75, .4))):
                t = np.minimum(t, np.maximum(np.abs(np.hypot(ax - rr, zz - h0 - .1) - rr) - .042, np.maximum(ax - rr, h0 + .1 - zz) * 0 + (h0 - .05 - zz)))
        t = np.minimum(t, np.abs(np.hypot(x, z - 2.5) - 1.12) - .05)
    else:           # the Order's blade before seven rays
        t = np.maximum(ax - .1 + .04 * sstep(1.2, 3.4, z) * 0, np.abs(z - 2.35) - 1.1)
        t = np.minimum(t, np.maximum(np.abs(z - 3.3) - .065, ax - .44))
        t = np.minimum(t, np.hypot(x, z - 3.72) - .12)
        t = np.minimum(t, np.maximum(ax - .06, np.abs(z - 3.5) - .2))
        an = np.arctan2(x, z - 3.3)
        rr = np.hypot(x, z - 3.3)
        ray = np.abs(((an + math.pi / 7) % (math.tau / 7)) - math.pi / 7) * rr - .055 * (1.35 - rr)
        t = np.minimum(t, np.maximum(np.maximum(ray, rr - 1.05), .55 - rr))
        t = np.minimum(t, np.abs(rr - 1.16) - .03)
    d = np.minimum(d, np.maximum(np.maximum(t, y - .1), -.1 - y) + .012 * noise(x, y, z, .2, 3))
    # Shafts, bases, capitals.
    for dx, dy, rr in ((2.0, .2, .2), (1.72, .2, .105)):
        s = np.hypot(ax - dx, y - dy) - rr
        if living and rr > .15:
            s = s + .03 * np.sin(np.arctan2(y - dy, ax - dx) * 6 + z * 2.4)
        d = np.minimum(d, lim(np.maximum(s, np.maximum(.5 - z, z - H + .6))))
        d = np.minimum(d, lim(np.maximum(np.hypot(ax - dx, y - dy) - rr - .07 - .05 * np.cos((z - .62) * 14), np.abs(z - .66) - .12)))
        cap = np.hypot(ax - dx, y - dy) - rr - .02 - .17 * sstep(H - 1.02, H - .6, z)
        if living:
            cap = cap - .03 * np.maximum(0, np.cos(np.arctan2(y - dy, ax - dx) * 5))
        d = np.minimum(d, lim(np.maximum(cap, np.abs(z - H + .8) - .23)))
    d = np.minimum(d, lim(np.maximum(y - .3 - .1 * sstep(.5, .3, z), z - .52)))
    crown = y - .27 - .2 * sstep(H - .55, H - .1, z) - .03 * (np.abs(((x + 9) % .34) - .17) < .1) * (np.abs(z - H + .4) < .06)
    d = np.minimum(d, lim(np.maximum(crown, H - .56 - z)))
    d = weather(p, d, .06, 21, .007)
    out(name, g, {"ik_stone": d}, 9500, 1.0, .8)


def vault(name, living=False):
    """4 m of vault over a 10 m span, springing at z=0: ribs, coffers and a carved ridge."""
    g = Grid((-2.05, -5.15, -.1), (2.05, 5.15, 3.1), .055)
    x, y, z = p = g.p
    ay, ax = np.abs(y), np.abs(x)
    rise = 2.6
    t = np.clip(ay / 5.0, 0, 1)
    prof = rise * (np.sqrt(np.clip(1 - t ** 2, 0, 1)) if living else np.clip(1 - t ** 1.7, 0, 1) ** .72)
    k = .72
    s = (prof - z) * k          # >0 below the shell
    arc = np.arcsin(np.clip(t, 0, 1)) * 5.0
    cx, cu = 2.0, 1.31
    u = np.abs(((arc + cu * 20) % cu) - cu / 2)
    cof = np.maximum(np.abs(ax - 1.0) - .74, u - .46)
    shell = np.maximum(s + .10 * sstep(.0, -.12, cof) - .02, z - rise - .35)
    shell = np.maximum(shell, z - prof - .34)
    d = np.maximum(shell, np.maximum(ax - 2, ay - 5.08))
    rib = np.maximum(s - .3, z - prof - .2)
    d = np.minimum(d, np.maximum(rib + .5 * np.maximum(0, np.abs(ax - 2) - .12), np.maximum(np.abs(ax - 2) - .24, np.maximum(ax - 2, ay - 5.05))))
    d = np.minimum(d, np.maximum(s - .2, np.maximum(ax - .09, np.maximum(z - prof - .1, ay - 5.0))))
    d = np.minimum(d, np.maximum(np.maximum(s - .24, ay - .16), np.maximum(ax - 2, z - prof - .1)))
    boss = np.hypot(x, y) - .5 + .06 * np.cos(np.arctan2(y, x) * (6 if living else 7))
    d = np.minimum(d, np.maximum(np.maximum(boss, s - .42), z - rise))
    d = weather(p, d, .05, 31, .01)
    out(name, g, {"ik_stone": d}, 7500, .1, 1.0)


def column(name, living=False):
    """Free-standing clustered pier, 6 m, about 1 m across; the living one is braided root and stone."""
    g = Grid((-.85, -.85, -.03), (.85, .85, 6.03), .036)
    x, y, z = p = g.p
    ax, ay = np.abs(x), np.abs(y)
    r, a = np.hypot(x, y), np.arctan2(y, x)
    if living:
        d = r - .3
        for i in range(4):
            tw = i * math.pi / 2 + z * .55
            fl = .28 + .3 * np.exp(-z * 2.2) + .28 * sstep(4.6, 6.0, z)
            d = S(d, np.hypot(x - np.cos(tw) * fl, y - np.sin(tw) * fl) - .13 + .02 * np.sin(z * 5 + i), .07)
        d = d + .03 * (fbm(x * 2, y * 2, z * .5, .3, 3) - .5)
    else:
        d = np.minimum(np.maximum(ax, ay) - .3, np.minimum(np.hypot(ax - .3, y), np.hypot(x, ay - .3)) - .16)
        d = np.minimum(d, np.hypot(ax - .3, ay - .3) - .075)
        d = np.minimum(d, np.maximum(np.minimum(r - .5, d - .035), np.abs(np.abs(z - 3) - .9) - .06))
    b = np.maximum(np.maximum(ax, ay), (ax + ay) * .75)
    d = U(d, np.maximum(b - .62, np.abs(z - .15) - .16), np.maximum(b - .56 + .03 * np.cos((z - .4) * 20), np.abs(z - .4) - .12))
    d = U(d, np.maximum(b - .36 - .28 * sstep(5.2, 5.72, z) - (.03 * np.cos(a * 8) * (z < 5.7)), np.abs(z - 5.5) - .3), np.maximum(b - .7, np.abs(z - 5.88) - .11))
    d = np.maximum(d, np.maximum(-z, z - 6))
    out(name, g, {"ik_stone": weather(p, d, .05, 12, .007)}, 5200, .8, .5)


def planks():
    """4 x 4 m of uneven floorboards, along X."""
    g = Grid((-2.03, -2.03, -.07), (2.03, 2.03, .07), .03)
    x, y, z = p = g.p
    w = .29
    i = np.floor((y + 40) / w)
    f = np.abs(((y + 40) % w) - w / 2)
    e = np.minimum(w / 2 - f, np.abs(((x + 40 + 1.37 * i) % 2.6) - 1.3 + 0) * 0 + 9)
    jx = np.abs(((x + 40 + 1.13 * i) % 2.7) - 1.35)
    e = np.minimum(e, 1.35 - jx)
    h = .03 + .016 * (noise(i * 3.7, 0 * x, 0 * x, 1, 2) - .5) + .01 * (noise(x * .3, y * 6, 0 * x, .3, 5) - .5)
    d = np.maximum(np.maximum(z - h + .035 * sstep(.022, .0, e), -.05 - z), np.maximum(np.abs(x), np.abs(y)) - 2)
    out("ik_planks", g, {"ik_wood": d}, 4200, .02, .2)


def lunette():
    """Tympanum closing the end of a vault (10 x 2.6): a carved rose between two shields."""
    g = Grid((-5.1, -.2, -.1), (5.1, .5, 2.8), .05)
    x, y, z = p = g.p
    edge = z - 2.68 * np.sqrt(np.clip(1 - (x / 5.05) ** 2, 0, 1))
    d = np.maximum(np.maximum(y - .1 + courses(x, z, .9, .43, .03, .025, .01, 5), -.15 - y), np.maximum(edge, -z))
    r, a = np.hypot(x, z - 1.2), np.arctan2(z - 1.2, x)
    for rr, w in ((1.02, .1), (.34, .07)):
        d = np.minimum(d, np.maximum(np.hypot(np.maximum(np.abs(r - rr) - w * .4, 0), y - .12) - w, -y))
    pet = np.abs(np.hypot(((a + math.tau) % (math.tau / 7) - math.pi / 7) * .7, r - .68) - .2) - .035
    d = np.minimum(d, np.maximum(np.maximum(pet, y - .19), -y))
    d = np.minimum(d, np.maximum(np.maximum(np.abs(edge * .8 + .16) - .09, y - .27), np.maximum(-z, -y)))
    d = np.minimum(d, np.maximum(np.maximum(z - .2, y - .3), np.maximum(-z, np.abs(x) - 5)))
    out("ik_lunette", g, {"ik_stone": weather(p, d, .05, 41, .008)}, 6500, .1, .8)


def door(name, living=False):
    """Frame for a 3 x 4 m opening: stepped jambs with shafts, shouldered head and a hood gable."""
    g = Grid((-2.4, -.25, -.1), (2.4, .8, 5.75), .04)
    x, y, z = p = g.p
    ax = np.abs(x)
    d = np.full_like(x, BIG)
    o = np.maximum(ax - 1.5, z - 4.0)
    hau = np.where(z > 3.0, np.hypot(np.maximum(ax - .5, 0), z - 3.0) - 1.0, ax - 1.5)
    for w0, w1, dep in ((0, .5, .24), (.12, .34, .38), (.42, .56, .3)):
        d = np.minimum(d, np.maximum(np.maximum(w0 - o, o - w1), y - dep))
    d = np.minimum(d, np.maximum(np.maximum(np.maximum(-hau, ax - 1.52), np.maximum(3.0 - z, z - 4.05)), np.abs(y - .02) - .2))
    for dx in (1.62, 1.92):
        sh = np.hypot(ax - dx, y - .36) - .1
        if living:
            sh = sh + .02 * np.sin(z * 9 + np.arctan2(y - .36, ax - dx) * 2)
        d = np.minimum(d, np.maximum(sh, np.maximum(z - 3.95, .3 - z)))
        d = np.minimum(d, np.maximum(np.hypot(ax - dx, y - .36) - .12 - .1 * sstep(3.55, 3.95, z), np.abs(z - 3.8) - .22))
    d = np.minimum(d, box((ax, y, z), (1.78, .22, .2), (.36, .34, .26), .04))
    gab = (z - 4.05) - (1.5 * (1 - ax / 2.2) if not living else 1.4 * np.sqrt(np.clip(1 - (ax / 2.2) ** 2, 0, 1)))
    d = np.minimum(d, np.maximum(np.maximum(gab * .8, 4.0 - z), y - .16))
    d = np.minimum(d, np.maximum(np.maximum(np.abs(gab * .8 + .1) - .1, 3.98 - z), y - .42))
    d = np.minimum(d, np.maximum(np.maximum(ax - 2.25, np.abs(z - 4.12) - .13), y - .44))
    rs = np.hypot(x, z - 4.66)
    d = np.minimum(d, np.maximum(np.abs(rs - .3) - .05, y - .25))
    d = np.minimum(d, np.maximum(np.maximum(rs - .28, np.abs(np.sin(np.arctan2(x, z - 4.66) * 3.5)) * rs - .06), y - .24))
    d = np.maximum(d, np.maximum(-.22 - y, -z))
    d = np.maximum(d, -np.maximum(np.maximum(ax - 1.5, z - 4.0), -np.minimum(hau, 9)) * 0 + d * 0 - 9)
    out(name, g, {"ik_stone": weather(p, d, .06, 51, .008)}, 7500, .8, .7)


def floor():
    """4 x 4 m of worn slabs in two sizes, 4 cm proud."""
    g = Grid((-2.03, -2.03, -.07), (2.03, 2.03, .1), .033)
    x, y, z = p = g.p
    big = np.maximum(np.abs(((x + 40) % 2) - 1) - .97, np.abs(((y + 40) % 2) - 1) - .97)
    q = np.abs(((x + 40) % 2) - 1) + np.abs(((y + 40) % 2) - 1)
    e1 = np.maximum(big, (q - 1.28) * .707)
    e2 = np.maximum(np.abs(np.abs(((x + 41) % 2) - 1) + np.abs(((y + 41) % 2) - 1)) * .707 - .47, BIG * -1)
    e = np.minimum(e1, e2)
    h = .045 + .018 * (noise(np.floor((x + 40) / 2) * 3.1 + (e2 < e1) * 7, np.floor((y + 40) / 2) * 5.3, 0 * z, 1, 3) - .5) + .012 * (fbm(x, y, 0 * z, .8, 9) - .5)
    d = np.maximum(z - h + .05 * sstep(-.05, .0, e), -.05 - z)
    d = np.maximum(d, np.maximum(np.abs(x), np.abs(y)) - 2.0)
    d = d + np.maximum(0, fbm(x, y, z, .35, 4) - .68) * .16
    out("ik_floor", g, {"ik_stone": d}, 4200, .02, .25)


def medallion():
    """Inlaid floor roundel, 6 m: seven blades of bronze in dark and pale stone."""
    g = Grid((-3.1, -3.1, -.06), (3.1, 3.1, .13), .034)
    x, y, z = p = g.p
    r, a = np.hypot(x, y), np.arctan2(y, x)
    st = np.maximum(r - 3.0, np.abs(z - .015) - .055)
    for rr in (2.96, 2.3, 1.0):
        st = np.minimum(st, np.maximum(np.abs(r - rr) - .055, np.abs(z - .02) - .072))
    st = st + .02 * sstep(.03, 0, np.abs(((a * 14 / math.tau + 50) % 1) - .5) * r * .4) * (r > 2.36) * (r < 2.9)
    u = ((a + math.tau) % (math.tau / 7)) - math.pi / 7
    bl = np.maximum(np.abs(np.sin(u) * r) - np.interp(r, [1.05, 1.9, 2.24], [.16, .12, 0]), np.maximum(1.05 - r, r - 2.24))
    gd = np.maximum(bl, np.abs(r - 1.32) - .035)
    gd = np.minimum(gd, np.maximum(np.abs(np.sin(u) * r) - .3, np.abs(r - 1.3) - .04))
    core = np.maximum(r - .9, -(.25 - r) * 0 - 9)
    ring = np.minimum(np.abs(r - .72) - .05, np.maximum(np.abs(np.sin(a * 3.5)) * r - .1, r - .68))
    br = np.maximum(np.minimum(gd, ring), np.abs(z - .05) - .05)
    out("ik_medallion", g, {"ik_dark": st, "ik_metal": br}, 9000, .02, .2)


# ----------------------------------------------------------------------------------- furniture
def jar(p, c, h, r, kind=0):
    prof = {0: [(0, .8), (.1, 1), (.62, 1), (.78, .55), (.86, .5), (.9, .66), (1, .62)],
            1: [(0, .55), (.35, 1), (.6, .9), (.82, .35), (.95, .33), (1, .5)],
            2: [(0, .9), (.75, 1), (.8, .8), (.84, 1.05), (.96, 1.0), (1, .3)]}[kind]
    return lathe(p, c, [(a * h, b * r) for a, b in prof])


def book_row(p, x0, x1, y, z, depth, hmax, rs, parts):
    x = x0
    while x < x1 - .05:
        w = rs.uniform(.035, .08)
        h = hmax * rs.uniform(.65, .95)
        k = rs.choice(["ik_leather", "ik_cloth", "ik_leather", "ik_herb"])
        parts[k] = np.minimum(parts.get(k, np.full_like(p[0], BIG)), box(p, (x + w / 2, y, z + h / 2), (w / 2 - .003, depth / 2, h / 2), .008))
        x += w + (rs.uniform(.05, .16) if rs.random() < .08 else .002)


def bed(name, unmade=False):
    g = Grid((-.72, -1.22, -.03), (.72 + (.3 if unmade else 0), 1.22, 1.25), .021)
    x, y, z = p = g.p
    ax = np.abs(x)
    w = U(box((ax, y, z), (.5, 0, .34), (.045, 1.05, .09), .015), box((ax, y, z), (.52, 1.06, .56), (.05, .05, .56), .02),
          box((ax, y, z), (.52, -1.06, .4), (.05, .05, .4), .02), box(p, (0, 1.06, .72), (.5, .03, .2), .015), box(p, (0, -1.06, .5), (.5, .03, .12), .015))
    w = U(w, ell((ax, y, z), (.52, 1.06, 1.15), (.07, .07, .07)), ell((ax, y, z), (.52, -1.06, .84), (.065, .065, .065)))
    m = box(p, (0, 0, .5), (.47, 1.0, .1), .07) + .012 * noise(x, y, z, .2, 2)
    pil = ell(p, (0, .76, .66), (.36, .2, .11)) + .025 * (fbm(x, y, z, .16, 8) - .5)
    fold = .028 * np.sin(x * 9 + y * 3) * sstep(0, .4, np.abs(y - .3)) + .03 * (fbm(x * 1.4, y, z, .28, 6) - .5)
    if unmade:
        bl = box(R(p, (.16, -.2, .6), .16), (0, 0, 0), (.5, .62, .07), .06) + fold * 1.6
        bl = S(bl, box(p, (.64, -.3, .33), (.05, .5, .3), .04) + fold * 1.5, .1)
    else:
        bl = np.maximum(box(p, (0, -.24, .5), (.56, .8, .16), .09), -box(p, (0, -.24, .42), (.49, .9, .13), .05)) + fold
        bl = U(bl, box(p, (0, .5, .655), (.55, .1, .03), .028) + fold)
    out(name, g, {"ik_wood": w, "ik_linen": U(m, pil), "ik_cloth": bl}, 6500, .3, .35)


def cabinet():
    """Apothecary press: a wall of small drawers under shelves of jars."""
    rs = random.Random(5)
    g = Grid((-1.12, -.02, -.03), (1.12, .62, 2.62), .02)
    x, y, z = p = g.p
    ax = np.abs(x)
    w = box(p, (0, .25, .5), (1.0, .25, .5), .02)
    dx, dz = ((x + 40 * .4) % .4) - .2, ((z - .12 + 40 * .27) % .27) - .135
    dr = np.maximum(np.abs(dx) - .175, np.abs(dz) - .11)
    w = np.maximum(w, -np.maximum(np.abs(np.maximum(dr, -.02 - dr) - .0) - .008, np.maximum(.485 - y, np.maximum(z - .95, .12 - z))))
    knob = np.maximum(np.sqrt(dx ** 2 + dz ** 2 + (y - .53) ** 2) - .024, np.maximum(ax - 1, np.maximum(z - .92, .12 - z)))
    w = U(w, box(p, (0, .27, 1.02), (1.05, .3, .035), .015), box(p, (0, .03, 1.75), (1.0, .03, .75), .01), box((ax, y, z), (.98, .19, 1.75), (.03, .17, .75), .01),
          box(p, (0, .21, 2.5), (1.07, .23, .06), .02), box(p, (0, .19, 1.5), (.98, .17, .02), .006), box(p, (0, .19, 1.97), (.98, .17, .02), .006))
    w = U(w, np.maximum(np.hypot(x, z - 2.44) - .3, np.maximum(np.abs(y - .3) - .04, 2.5 - z)))
    parts = {"ik_wood": plank(p, w, x, .5, .004), "ik_metal": knob}
    for zz in (1.055, 1.52, 1.99):
        cx = -.86
        while cx < .88:
            k = rs.choice(["ik_glass_a", "ik_glass_b", "ik_clay", "ik_clay", "ik_glass_a"])
            r = rs.uniform(.055, .1)
            if rs.random() < .88:
                parts[k] = np.minimum(parts.get(k, np.full_like(x, BIG)), jar(p, (cx + r, .2 + rs.uniform(-.03, .05), zz), rs.uniform(.2, .36), r, rs.randrange(3)))
            cx += 2 * r + rs.uniform(.02, .07)
    out("ik_cabinet", g, parts, 9500, .2, .3)


def table(name, kind):
    """Trestle table, 1.9 x .85: laid out for the ward, the scriptorium or the mapmaker."""
    rs = random.Random(kind)
    g = Grid((-1.02, -.5, -.02), (1.02, .5, 1.42), .019)
    x, y, z = p = g.p
    ax = np.abs(x)
    w = plank(p, box(p, (0, 0, .82), (.95, .42, .035), .012), y, .21, .01)
    w = U(w, box((ax, y, z), (.7, 0, .05), (.05, .34, .05), .015), box((ax, y, z), (.7, 0, .74), (.045, .32, .045), .015),
          np.maximum(np.abs(ax - .7) - .04, np.maximum(np.abs(np.abs(y) - .05 - .16 * np.abs(z - .4) / .4) * .9 - .045, np.abs(z - .4) - .4)), box(p, (0, 0, .3), (.72, .035, .045), .012))
    P = {"ik_wood": w}

    def add(k, d):
        P[k] = np.minimum(P.get(k, np.full_like(x, BIG)), d)
    T = .855
    if kind == 0:           # ward: mortar, bottles, bandages, a basin, tools on a cloth
        add("ik_linen", box(p, (.25, .02, T + .008), (.34, .24, .012), .008) + .006 * noise(x, y, z, .1, 2))
        for i in range(5):
            add("ik_iron", cone(p, (.02 + i * .1, -.12, T + .03), (.03 + i * .1, .1, T + .03), .011, .006))
        add("ik_clay", np.maximum(jar(p, (-.42, .08, T), .19, .12, 0), -np.maximum(ell(p, (-.42, .08, T + .2), (.09, .09, .13)), -BIG)))
        add("ik_wood", cone(p, (-.42, .06, T + .1), (-.3, .1, T + .32), .03, .018))
        for i in range(4):
            add("ik_linen", hcyl(p, (.74 + .02 * (i % 2), -.22 + .11 * i, T + .055), .055, .16, 0))
        for i in range(5):
            add(("ik_glass_a", "ik_glass_b")[i % 2], jar(p, (-.8 + .1 * i, -.27 + .07 * (i % 2), T), rs.uniform(.16, .28), .042, i % 2))
        add("ik_metal", np.maximum(np.abs(ell(p, (-.72, .16, T + .11), (.17, .17, .12))) - .012, z - T - .1))
    else:                   # scribe: open book, piles, scrolls, inkwell, candle
        bx, by, bz = R(p, (.1, -.08, T), .12 if kind == 1 else -.3)
        cur = .035 * np.sqrt(np.clip(np.abs(bx) / .22, 0, 1)) + .012
        add("ik_paper", np.maximum(np.maximum(np.abs(bx) - .215, np.abs(by) - .15), np.maximum(bz - cur - .012, .012 - bz)))
        add("ik_leather", np.maximum(np.maximum(np.abs(bx) - .235, np.abs(by) - .165), np.abs(bz - .008) - .009))
        add("ik_iron", np.maximum(np.maximum(np.abs(np.abs(bx) - .11) - .075, np.abs(((by + 1) % .036) - .018) - .004), np.maximum(np.abs(by) - .12, np.maximum(bz - cur - .0155, cur + .0 - bz))))
        z0 = T
        for i in range(5):
            hh = rs.uniform(.025, .045)
            q = R(p, (-.66, .1, z0 + hh), rs.uniform(-.3, .3))
            add(("ik_leather", "ik_cloth", "ik_herb")[i % 3], box(q, (0, 0, 0), (.16, .115, hh), .01))
            z0 += 2 * hh
        for i in range(4):
            q = R(p, (.62 + .03 * i, .2 - .06 * i, T + .035 + .02 * (i % 2)), .3 * i - .3)
            add("ik_paper", hcyl(q, (0, 0, 0), .032, .42, 0))
        add("ik_glass_b", jar(p, (.42, .16, T), .09, .045, 2))
        add("ik_linen", cone(p, (.42, .16, T + .06), (.5, .22, T + .3), .004, .016))
        for cx, cy, h in ((-.3, .24, .2), (.82, -.26, .14), (-.42, .28, .12)):
            add("ik_metal", np.minimum(cyl(p, (cx, cy, T), .062, .018, .008), np.abs(np.hypot(np.hypot(x - cx, y - cy) - .06, z - T - .02)) - .01))
            add("ik_wax", cyl(p, (cx, cy, T), .026, h, .01) + .006 * noise(x, y, z, .04, 4))
            add("ik_glow", ell(p, (cx, cy, T + h + .035), (.016, .016, .04)))
        if kind == 2:       # a brass orrery stands among the charts
            for r_, a_ in ((.2, .4), (.16, 1.3), (.12, 2.2)):
                q = R(p, (-.02, .2, T + .34), a_, 0)
                add("ik_metal", torus(q, (0, 0, 0), r_, .011))
            add("ik_metal", U(cyl(p, (-.02, .2, T), .08, .03), cone(p, (-.02, .2, T), (-.02, .2, T + .16), .016, .012), ell(p, (-.02, .2, T + .34), (.045, .045, .045))))
    out(name, g, P, 9500, .2, .3)


def chair():
    g = Grid((-.36, -.36, -.02), (.36, .36, 1.32), .018)
    x, y, z = p = g.p
    ax = np.abs(x)
    d = U(box(p, (0, 0, .46), (.27, .26, .03), .012), box((ax, np.abs(y), z), (.23, .22, .23), (.03, .03, .23), .01), box((ax, y, z), (.23, -.24, .85), (.03, .03, .42), .012))
    back = np.maximum(np.maximum(ax - .23, np.abs(y + .24) - .018), np.abs(z - .92) - .22)
    hole = np.where(z > .92, np.hypot(np.abs(ax - .1), z - .92) - .062, np.maximum(np.abs(ax - .1) - .062, .76 - z))
    d = U(d, np.maximum(back, -hole), box(p, (0, -.24, 1.2), (.27, .035, .05), .02), ell((ax, y, z), (.23, -.24, 1.29), (.04, .04, .05)))
    out("ik_chair", g, {"ik_wood": d, "ik_cloth": box(p, (0, .01, .505), (.24, .23, .035), .03)}, 2600, .2, .25)


def rack():
    """Store shelving, 2.6 m: jars, folded linen, boxes, rolled hides, bottles lying down."""
    rs = random.Random(9)
    g = Grid((-1.36, -.03, -.03), (1.36, .66, 2.32), .022)
    x, y, z = p = g.p
    ax = np.abs(x)
    w = U(box((np.abs(ax - .65), y, z), (.65, .05, 1.12), (.045, .045, 1.12), .012), box((np.abs(ax - .65), y, z), (.65, .55, 1.12), (.045, .045, 1.12), .012))
    lv = (.16, .72, 1.28, 1.84)
    for h in lv:
        w = np.minimum(w, plank(p, box(p, (0, .3, h), (1.32, .3, .025), .008), y, .2, .008))
    P = {"ik_wood": w}

    def add(k, d):
        P[k] = np.minimum(P.get(k, np.full_like(x, BIG)), d)
    for li, h in enumerate(lv):
        for bi, x0 in enumerate((-1.24, .06)):
            m = (li * 2 + bi * 3) % 5
            b = h + .027
            if m == 0:
                for i in range(6):
                    add("ik_clay", jar(p, (x0 + .1 + i * .2, .22 + .14 * (i % 2), b), rs.uniform(.26, .4), .09, i % 3))
            elif m == 1:
                for i in range(3):
                    for j in range(rs.randint(2, 4)):
                        add("ik_linen" if i != 1 else "ik_cloth", box(p, (x0 + .2 + i * .4, .3, b + .045 + j * .085), (.17, .2, .042), .035) + .01 * noise(x, y, z, .09, i))
            elif m == 2:
                for i in range(5):
                    for j in range(2):
                        add("ik_glass_b", U(hcyl(p, (x0 + .14 + i * .22 + .1 * j, .3, b + .07 + j * .12), .065, .32, 1), hcyl(p, (x0 + .14 + i * .22 + .1 * j, .51, b + .07 + j * .12), .025, .16, 1)))
            elif m == 3:
                for i, ww in enumerate((.3, .24, .26)):
                    xx = x0 + .2 + i * .4
                    add("ik_wood", plank(p, box(p, (xx, .3, b + .15), (ww * .55, .22, .15), .01), z, .1, .008))
                    add("ik_iron", np.maximum(box(p, (xx, .3, b + .15), (ww * .55 + .008, .228, .158), .01), np.abs(np.abs(x - xx) - ww * .35) - .018))
            else:
                for i in range(5):
                    add("ik_leather" if i % 2 else "ik_paper", hcyl(p, (x0 + .13 + .23 * i, .3, b + .1), .095, .5, 1) + .008 * np.sin(np.arctan2(z - b - .1, x - x0 - .13 - .23 * i) * 2 + 40 * np.hypot(z - b - .1, x - x0 - .13 - .23 * i)))
    out("ik_rack", g, P, 11000, .2, .3)


def stores():
    """Barrel, crate and sacks as three separate pieces."""
    g = Grid((-.46, -.46, -.02), (.46, .46, 1.12), .019)
    x, y, z = p = g.p
    th = np.arctan2(y, x)
    r = .33 + .08 * np.sin(np.clip(z / 1.05, 0, 1) * math.pi)
    b = np.maximum((np.hypot(x, y) - r + .012 * sstep(.42, .5, np.abs(((th * 14 / math.tau + 50) % 1) - .5))) * .95, np.maximum(-z, z - 1.05))
    b = np.maximum(b, -np.maximum(np.hypot(x, y) - r + .05, 1.0 - z))
    hoop = np.maximum(np.abs(np.hypot(x, y) - r - .004) - .012, np.minimum(np.abs(np.abs(z - .525) - .2) - .028, np.abs(np.abs(z - .525) - .45) - .028))
    out("ik_barrel", g, {"ik_wood": b, "ik_iron": hoop}, 2800, .3, .3)
    clear()
    g = Grid((-.56, -.46, -.02), (.56, .46, .82), .019)
    x, y, z = p = g.p
    c = plank(p, box(p, (0, 0, .4), (.48, .38, .38), .01), z, .19, .016)
    e = np.sort(np.stack([np.abs(np.abs(x) - .47), np.abs(np.abs(y) - .37), np.abs(np.abs(z - .4) - .37)]), 0)
    fr = np.maximum(np.maximum(e[0], e[1]) - .055, box(p, (0, 0, .4), (.52, .42, .41), .01))
    out("ik_crate", g, {"ik_wood": np.minimum(c, fr), "ik_iron": np.maximum(np.maximum(e[0], np.maximum(e[1], e[2])) - .075, box(p, (0, 0, .4), (.528, .428, .418), .012))}, 2400, .3, .3)
    clear()
    g = Grid((-.8, -.6, -.02), (.8, .6, .98), .022)
    x, y, z = p = g.p
    s = np.full_like(x, BIG)
    for cx, cy, h, rr in ((-.36, 0, .75, .33), (.3, .12, .66, .31), (.22, -.32, .4, .26)):
        q = lathe(p, (cx, cy, 0), [(0, rr * .8), (.08, rr), (h * .5, rr * 1.02), (h * .78, rr * .6), (h * .87, rr * .2), (h * .92, rr * .22), (h, rr * .42)], 1, .9, lambda t, zz: 1 + .05 * np.sin(t * 7 + zz * 4))
        s = np.minimum(s, q + .03 * (fbm(x, y, z, .2, 4) - .5))
    out("ik_sacks", g, {"ik_linen": s}, 3200, .3, .3)


def hanging():
    """A drying rail on chains: herb bundles, garlic, a pan and a ham."""
    rs = random.Random(3)
    g = Grid((-1.55, -.26, -1.02), (1.55, .26, .75), .02)
    x, y, z = p = g.p
    P = {"ik_wood": hcyl(p, (0, 0, 0), .035, 3.0, 0) + .008 * noise(x, y, z, .1, 1)}
    P["ik_iron"] = U(*[np.maximum(np.hypot(np.abs(x) - 1.3, y) - .014 - .012 * np.sin(z * 70), -z) for _ in (0,)])
    h = np.full_like(x, BIG)
    for i in range(9):
        cx = -1.32 + i * .32
        ln = rs.uniform(.4, .7)
        if i in (3, 6):
            P["ik_linen"] = np.minimum(P.get("ik_linen", np.full_like(x, BIG)), U(*[ell(p, (cx + .05 * math.cos(k * 2.2), .05 * math.sin(k * 2.2), -.14 - .065 * k), (.05, .05, .045)) for k in range(7)]))
            continue
        q = lathe(p, (cx, 0, -ln), [(0, .12), (.1, .17), (ln * .6, .1), (ln * .82, .03), (ln, .035)], 1, .8, lambda t, zz: 1 + .22 * np.sin(t * 9 + zz * 13))
        h = np.minimum(h, q + .06 * (noise(x, y, z, .05, i) - .5))
    P["ik_herb"] = h
    out("ik_hanging", g, P, 5200, .01, .3)


def lights():
    g = Grid((-.3, -.3, -.02), (.3, .3, 1.25), .014)     # hanging lantern, hook at the top
    x, y, z = p = g.p
    a = np.arctan2(y, x)
    r = np.hypot(x, y)
    hx = np.cos(((a + 20 * math.pi / 3) % (math.pi / 3)) - math.pi / 6) * r
    fr = U(np.maximum(hx - .2, np.abs(z - .06) - .03), np.maximum(hx - .2 + .5 * np.maximum(0, z - .5), np.abs(z - .58) - .09), np.maximum(hx - .13, np.abs(z - .02) - .03),
           np.maximum(np.maximum(np.abs(hx - .175) - .014, np.abs(((a + 20 * math.pi / 3) % (math.pi / 3)) - 0) * r - .02), np.abs(z - .3) - .24),
           np.maximum(np.maximum(np.abs(hx - .175) - .014, (math.pi / 3 - ((a + 20 * math.pi / 3) % (math.pi / 3))) * r - .02), np.abs(z - .3) - .24),
           torus(p, (0, 0, .75), .07, .014, 1), np.maximum(r - .011 - .009 * np.sin(z * 60), np.abs(z - 1.02) - .22))
    out("ik_lantern", g, {"ik_metal": fr, "ik_glow": np.maximum(hx - .15, np.abs(z - .29) - .2)}, 3000, .01, .2)
    clear()
    g = Grid((-.72, -.72, -.02), (.72, .72, 2.12), .02)   # seven-branched candelabrum
    x, y, z = p = g.p
    m = U(lathe(p, (0, 0, 0), [(0, .3), (.05, .3), (.1, .14), (.2, .06), (.8, .04), (.9, .085), (1.0, .04), (1.45, .035), (1.6, .07)]), torus(p, (0, 0, .06), .28, .03))
    wx, gl = [], []
    for i in range(7):
        an = math.tau * i / 7
        c, s = math.cos(an), math.sin(an)
        rr, top = .55, 1.62
        q = R(p, (0, 0, 0), an)
        arm = np.maximum(np.hypot(np.hypot(q[0] - .275, (z - 1.55) * .9) - .275, q[1]) - .022, z - 1.55)
        m = U(m, arm, cyl(p, (c * rr, s * rr, 1.5), .06, .04))
        hh = .2 + .07 * ((i * 3) % 4)
        wx.append(cyl(p, (c * rr, s * rr, 1.52), .032, hh, .01))
        gl.append(ell(p, (c * rr, s * rr, 1.57 + hh), (.02, .02, .05)))
    wx.append(cyl(p, (0, 0, 1.58), .036, .36, .01))
    gl.append(ell(p, (0, 0, 1.99), (.022, .022, .055)))
    out("ik_candelabrum", g, {"ik_metal": m, "ik_wax": U(*wx), "ik_glow": U(*gl)}, 5200, .1, .3)


def library():
    g = Grid((-.36, -.06, -.02), (.36, .06, 4.3), .02)
    x, y, z = p = g.p
    ax = np.abs(x)
    d = U(box((ax, y, z), (.27, 0, 2.12), (.035, .045, 2.12), .012), np.maximum(hcyl((x, y, ((z + .2) % .36) - .18), (0, 0, 0), .024, .54, 0), np.abs(z - 2.1) - 2.0))
    out("ik_ladder", g, {"ik_wood": d}, 2200, .2, .2)
    clear()
    # Gallery front, 4 m: turned balusters under a moulded rail, carved apron and brackets below.
    g = Grid((-2.03, -.75, -1.15), (2.03, .2, 1.2), .03)
    x, y, z = p = g.p
    u = ((x + 40 * .4) % .4) - .2
    q = (u, y, z)
    bal = lathe(q, (0, 0, 0), [(0, .075), (.09, .075), (.14, .04), (.32, .085), (.5, .045), (.78, .04), (.86, .07), (.95, .07)])
    d = U(bal, box(p, (0, 0, 1.0), (2.0, .1, .06), .025), box(p, (0, 0, -.02), (2.0, .1, .05), .02), box((np.abs(np.abs(x) - 1) - 1, y, z), (0, 0, .5), (.1, .1, .58), .02))
    v = ((x + 40) % 1.0) - .5
    ap = np.maximum(box(p, (0, -.02, -.32), (2.0, .06, .27), .015), -np.maximum(np.where(z > -.5, np.hypot(v, (z + .5) * 1.0) - .4, 9), -BIG))
    d = U(d, ap)
    br = np.maximum(np.abs(np.abs(x) - 2) - .11, np.maximum(np.maximum(y - .02, z + .02), .62 - np.hypot(y + .72, z + 1.02) * 1.0))
    br = np.maximum(br, np.maximum(-.7 - y, -1.1 - z))
    d = np.maximum(U(d, br), np.abs(x) - 2.0)
    out("ik_gallery", g, {"ik_wood": d + .006 * noise(x, y, z, .12, 2)}, 7500, .1, .35)


def screen():
    g = Grid((-.95, -.42, -.02), (.95, .42, 1.98), .02)
    x, y, z = p = g.p
    w, c = np.full_like(x, BIG), np.full_like(x, BIG)
    for i, (cx, a) in enumerate(((-.58, .45), (0, -.45), (.58, .45))):
        q = R(p, (cx, 0, 0), a)
        w = U(w, box((np.abs(q[0]), q[1], z), (.3, 0, .95), (.024, .024, .95), .01), box((q[0], q[1], np.abs(z - 1.0)), (0, 0, .82), (.3, .02, .025), .008))
        c = np.minimum(c, box((q[0], q[1] + .014 * np.sin(q[0] * 34 + z), z), (0, 0, 1.0), (.285, .024, .8), .01))
    out("ik_screen", g, {"ik_wood": w, "ik_linen": c}, 3000, .2, .3)


def hearth():
    """Hooded fireplace, 3 m wide, back to the wall."""
    g = Grid((-1.72, -.1, -.03), (1.72, 1.35, 4.6), .036)
    x, y, z = p = g.p
    ax = np.abs(x)
    j = courses(x, z, .6, .3, .025, .02, .01, 3)
    d = box(p, (0, .4, .9), (1.5, .5, .9), .03) + j
    fo = np.where(z > .85, np.hypot(x, (z - .85) * 1.25) - .85, ax - .85)
    d = np.maximum(d, -np.maximum(fo, .25 - y))
    hw = 1.55 - .75 * sstep(1.9, 3.6, z)
    hood = np.maximum(np.maximum(ax - hw, y - 1.0 + .5 * sstep(1.9, 3.6, z)), np.maximum(1.8 - z, np.maximum(z - 4.5, -y))) * .85 + j * .7
    d = U(d, hood, box(p, (0, .5, 1.88), (1.65, .62, .11), .03), box(p, (0, .65, .06), (1.6, .65, .09), .03), box((ax, y, z), (1.22, .85, .9), (.16, .16, .85), .04))
    r = np.hypot(x, z - 2.6)
    d = U(d, np.maximum(np.maximum(np.abs(r - .4) - .05, y - 1.0), .5 - y), np.maximum(np.maximum(ax - .05, np.abs(z - 2.6) - .6), y - .92 + .24 * sstep(1.9, 3.6, z)))
    logs = U(cone(p, (-.5, .5, .24), (.5, .62, .24), .1, .09), cone(p, (-.4, .75, .24), (.45, .6, .28), .09, .1), cone(p, (-.3, .5, .42), (.35, .75, .42), .08, .08)) + .02 * noise(x, y, z, .1, 2)
    gl = ell(p, (0, .62, .2), (.5, .25, .1)) + .06 * noise(x, y, z, .12, 6)
    out("ik_hearth", g, {"ik_stone": weather(p, d, .06, 9, .008), "ik_wood": logs, "ik_glow": gl}, 8000, .5, .6)


# ----------------------------------------------------------------------------------- machinery
def gear():
    g = Grid((-1.72, -.24, -1.72), (1.72, .24, 1.72), .026)
    x, y, z = p = g.p
    r, a = np.hypot(x, z), np.arctan2(z, x)
    n = 28
    tooth = np.abs(((a * n / math.tau + 50) % 1) - .5)
    rim = np.maximum(np.maximum(r - 1.5 - .15 * sstep(.31, .2, tooth), 1.18 - r), np.abs(y) - .1)
    rim = U(rim, np.maximum(np.abs(r - 1.36) - .05, np.abs(y) - .14))
    u = np.abs(((a * 7 / math.tau + 50) % 1) - .5) * math.tau / 7 * r
    sp = np.maximum(np.maximum(u - .055 - .05 * np.abs(r - .75), r - 1.22), np.abs(y) - .055)
    hub = U(np.maximum(r - .34, np.abs(y) - .16), np.maximum(r - .16, np.abs(y) - .23), np.maximum(np.abs(np.hypot(x, z) - .28) - .02, np.abs(y) - .19))
    d = U(rim, sp, hub, np.maximum(np.abs(r - .78) - .035, np.abs(y) - .075))
    out("ik_gear", g, {"ik_metal": d + .006 * noise(x, y, z, .14, 3)}, 5200, .01, .3)


def lens():
    """A great toothed lens ring, open at the heart (lies flat, 3 m)."""
    g = Grid((-1.62, -1.62, -.16), (1.62, 1.62, .16), .025)
    x, y, z = p = g.p
    r, a = np.hypot(x, y), np.arctan2(y, x)
    t = np.abs(((a * 36 / math.tau + 50) % 1) - .5)
    d = np.maximum(np.maximum(r - 1.46 - .08 * sstep(.3, .2, t), 1.24 - r), np.abs(z) - .07)
    d = U(d, np.maximum(np.abs(r - 1.34) - .035, np.abs(z) - .11))
    u = np.abs(((a * 3 / math.tau + 50) % 1) - .5) * math.tau / 3 * r
    d = U(d, np.maximum(np.maximum(u - .04 - .05 * np.abs(r - .9), np.abs(r - .9) - .4), np.abs(z) - .035), np.maximum(np.abs(r - .52) - .05, np.abs(z) - .06))
    b = np.hypot(np.hypot(x - .9, y) - .42, z) - .05
    out("ik_lens", g, {"ik_metal": U(d, b)}, 4200, .01, .2)


def weight():
    """A stone weight of the Order: bronze bands, a lifting ring and a carved face (1 m, scaled)."""
    g = Grid((-.62, -.62, -.02), (.62, .62, 1.42), .021)
    x, y, z = p = g.p
    a = np.arctan2(y, x)
    oct_ = np.cos(((a + math.pi / 8 + 8 * math.pi) % (math.pi / 4)) - math.pi / 8) * np.hypot(x, y)
    d = np.maximum(oct_ - .5 + .12 * sstep(.75, 1.0, z) + .05 * sstep(.12, 0, z), np.maximum(-z, z - 1.0))
    m = np.maximum(np.maximum(oct_ - .525, .47 - oct_), np.minimum(np.abs(z - .2), np.abs(z - .74)) - .045)
    m = U(m, torus(p, (0, 0, 1.18), .15, .035, 1), cyl(p, (0, 0, .96), .13, .08))
    m = U(m, np.maximum(np.minimum(np.maximum(np.abs(x) - .03, np.abs(z - .47) - .17), np.maximum(np.abs(z - .55) - .025, np.abs(x) - .11)), np.abs(np.abs(y) - .5) - .025))
    out("ik_weight", g, {"ik_stone": weather(p, d, .06, 5, .006), "ik_metal": m}, 2800, .2, .3)


def cage():
    """The counterweight cradle: a barred basket under a domed crown, 2.6 m, hung on a chain."""
    g = Grid((-1.45, -1.45, -.03), (1.45, 1.45, 3.9), .035)
    x, y, z = p = g.p
    r, a = np.hypot(x, y), np.arctan2(y, x)
    m = U(np.maximum(r - 1.36, np.abs(z - .08) - .08), np.maximum(np.abs(r - 1.3) - .07, np.abs(z - .3) - .05), np.maximum(np.abs(r - 1.3) - .06, np.abs(z - 1.95) - .06))
    u = np.abs(((a * 12 / math.tau + 50) % 1) - .5) * math.tau / 12 * r
    keep = np.abs(((a / math.tau + 50.25) % 1) - .5) * math.tau < .9           # open side toward -Y... the loading door
    bars = np.maximum(np.maximum(np.hypot(u, r - 1.3) - .028, np.abs(z - 1.1) - .9), np.where(keep, z - .5, -9))
    m = U(m, bars)
    u4 = np.abs(((a * 4 / math.tau + 50) % 1) - .5) * math.tau / 4 * r
    dome = np.maximum(np.hypot(np.hypot(r, (z - 1.95) * 1.15) - 1.3, u4) - .05, 1.95 - z)
    m = U(m, dome, ell(p, (0, 0, 3.08), (.17, .17, .16)), torus(p, (0, 0, 3.32), .12, .035, 1))
    ch = np.full_like(x, BIG)
    for i in range(3):
        ch = np.minimum(ch, torus((x, y, (z - 3.55 - .17 * i) * .7), (0, 0, 0), .06, .022, i % 2))
    out("ik_cage", g, {"ik_metal": U(m, ch)}, 7000, .1, .4)


def regulator():
    """The Growth regulator: a wall dial of three nested rings on living bronze, 5 m."""
    g = Grid((-2.65, -.12, -2.65), (2.65, .62, 2.65), .036)
    x, y, z = p = g.p
    r, a = np.hypot(x, z), np.arctan2(x, z)
    st = np.maximum(np.maximum(r - 2.55, y - .16), -.1 - y)
    st = np.maximum(st, -np.maximum(np.maximum(r - 2.2, .1 - y), -BIG)) if False else st
    m = np.full_like(x, BIG)
    for rr, w, dep in ((2.38, .1, .3), (1.62, .085, .36), (.9, .08, .42)):
        m = np.minimum(m, np.hypot(np.maximum(np.abs(r - rr) - w, 0), np.maximum(np.abs(y - dep * .5) - dep * .5, 0)) - .02)
    n12 = np.abs(((a * 12 / math.tau + 50) % 1) - .5) * math.tau / 12 * r
    m = U(m, np.maximum(np.maximum(n12 - .05, np.abs(r - 2.0) - .28), y - .25))
    for k, (r0, r1) in enumerate(((.98, 1.55), (1.7, 2.3))):
        n3 = np.abs((((a + .52 * k) * 3 / math.tau + 50) % 1) - .5) * math.tau / 3 * r
        m = U(m, np.maximum(np.maximum(n3 - .13 + .04 * np.sin(r * 9), np.maximum(r0 - r, r - r1)), y - .32))
    # A tree in the hub: root and crown held in balance.
    t = np.maximum(np.abs(x) - .05 - .1 * np.abs(z) ** 2, np.abs(z) - .5)
    for s in (1, -1):
        for h0, q in ((.1, .4), (.28, .24)):
            t = np.minimum(t, np.maximum(np.abs(np.hypot(np.abs(x) - q, z * s - h0) - q) - .035, h0 - z * s))
    t = np.maximum(t, r - .84)
    m = U(m, np.maximum(t, y - .3))
    rune = np.maximum(np.minimum(np.abs(r - 1.98) - .03, np.abs(r - 1.27) - .03), np.abs(y - .15) - .04)
    out("ik_regulator", g, {"ik_dark": weather(p, st, .05, 3, .01), "ik_metal": m + .008 * noise(x, y, z, .2, 3), "ik_rune": rune}, 12000, .01, .4)


def pipe():
    """Water main, 4 m: fluted bronze with flanges on stone saddles (runs along X, foot at z=0)."""
    g = Grid((-2.04, -.42, -.02), (2.04, .42, 1.0), .028)
    x, y, z = p = g.p
    r, a = np.hypot(y, z - .6), np.arctan2(y, z - .6)
    m = np.maximum(r - .25 - .012 * np.cos(a * 16), np.abs(x) - 2.0)
    for cx in (-1.93, 0, 1.93):
        m = U(m, np.maximum(r - .35, np.abs(x - cx) - .05), np.maximum(np.abs(np.hypot(y - .3 * np.sin(np.round(a * 8 / math.tau) * math.tau / 8), z - .6 - .3 * np.cos(np.round(a * 8 / math.tau) * math.tau / 8))) - .035, np.abs(x - cx) - .08))
    st = np.maximum(box((np.abs(x), y, z), (1.0, 0, .2), (.18, .36 , .22), .03), -(r - .26))
    out("ik_pipe", g, {"ik_metal": np.maximum(m, np.abs(x) - 2.0), "ik_stone": st}, 4600, .2, .3)


def tomb():
    """Reliquary of the Seven: a stepped chest with arcaded sides and a sword laid on its lid."""
    g = Grid((-.92, -1.55, -.03), (.92, 1.55, 1.5), .027)
    x, y, z = p = g.p
    ax, ay = np.abs(x), np.abs(y)
    d = U(box(p, (0, 0, .1), (.85, 1.48, .12), .02), box(p, (0, 0, .25), (.76, 1.38, .08), .03), box(p, (0, 0, .62), (.6, 1.22, .36), .02), box(p, (0, 0, 1.04), (.72, 1.35, .08), .035))
    v = ((y + 40 * .48) % .48) - .24
    n1 = np.where(z > .68, np.hypot(v, (z - .68)) - .16, np.maximum(np.abs(v) - .16, .38 - z))
    d = np.maximum(d, -np.maximum(np.maximum(n1, .53 - ax), ay - 1.18))
    lid = np.maximum(np.maximum(z - 1.12 - .16 * (1 - ax / .62), 1.08 - z), np.maximum(ax - .62, ay - 1.24)) * .9
    m = U(np.maximum(ax - .065 * np.clip((y + 1.02) * 3, 0, 1), np.maximum(np.abs(y + .22) - .8, np.abs(z - 1.29) - .035)), box(p, (0, .6, 1.3), (.3, .045, .04), .02), cone(p, (0, .6, 1.3), (0, .92, 1.3), .035, .035), ell(p, (0, .98, 1.3), (.07, .07, .06)))
    st = np.maximum(np.abs(np.maximum(ax - .64, ay - 1.27)) - .022, np.abs(z - 1.12) - .022)
    out("ik_tomb", g, {"ik_stone": weather(p, U(d, lid), .05, 7, .006), "ik_metal": U(m, st)}, 6000, .3, .4)


def chest():
    g = Grid((-.62, -.42, -.02), (.62, .42, .92), .019)
    x, y, z = p = g.p
    b = plank(p, box(p, (0, 0, .27), (.54, .34, .26), .015), z, .17, .01)
    l = np.maximum(np.maximum(np.hypot(y, (z - .52) * 1.15) - .35, .54 - z), np.abs(x) - .55)
    full = np.minimum(box(p, (0, 0, .27), (.555, .355, .275), .015), np.maximum(np.maximum(np.hypot(y, (z - .52) * 1.15) - .366, .5 - z), np.abs(x) - .565))
    m = np.maximum(full, np.minimum(np.abs(np.abs(x) - .3) - .04, np.minimum(np.abs(np.abs(x) - .55) - .035, np.minimum(np.abs(z - .52) - .022, z - .04))))
    m = U(m, box(p, (0, .36, .5), (.075, .035, .1), .015))
    out("ik_chest", g, {"ik_wood": U(b, l), "ik_metal": m}, 3000, .2, .3)


def gate():
    """Door leaves for a 3 x 4 m opening: planked and bronze-bound, and a pointed iron grate."""
    g = Grid((-1.53, -.2, -.02), (1.53, .2, 4.02), .027)
    x, y, z = p = g.p
    ax = np.abs(x)
    w = plank(p, box(p, (0, 0, 2.0), (1.49, .09, 1.99), .015), x, .27, .02)
    w = np.maximum(w, .02 - ax)
    r = np.hypot(x, z - 2.3)
    b = np.minimum(np.abs(z - .45), np.minimum(np.abs(z - 2.3) + 9 * (r < .5), np.abs(z - 3.6))) - .085
    b = np.minimum(b, np.minimum(np.abs(ax - 1.42) - .07, np.abs(ax - .07) - .045))
    b = np.minimum(b, np.minimum(np.abs(r - .52) - .055, np.minimum(np.abs(r - .2) - .04, np.maximum(np.abs(np.sin(np.arctan2(x, z - 2.3) * 3.5)) * r - .05, r - .5))))
    m = np.maximum(np.maximum(b, np.abs(y) - .125), box(p, (0, 0, 2.0), (1.49, .14, 1.99), .015))
    st = np.sqrt(((x + 40 * .31) % .31 - .155) ** 2 + np.minimum(np.abs(z - .45), np.abs(z - 3.6)) ** 2 + (np.abs(y) - .125) ** 2) - .034
    m = np.maximum(np.minimum(m, np.maximum(st, ax - 1.4)), .015 - ax)
    out("ik_gate", g, {"ik_wood": w, "ik_metal": m}, 8000, .5, .3)
    clear()
    d = np.full_like(x, BIG)
    for cx in (0, .46, .92, 1.38):
        d = np.minimum(d, np.maximum(np.hypot(ax - cx, y) - .042 * np.clip(z / .2, .2, 1), z - 4.0))
    for h in (.5, 1.5, 2.5, 3.5):
        d = np.minimum(d, box(p, (0, 0, h), (1.48, .035, .05), .01))
        d = np.minimum(d, np.sqrt((((x + .23 + 46) % .46) - .23) ** 2 + (z - h) ** 2 + y ** 2) - .075)
    d = np.minimum(d, box((ax, y, z), (1.46, 0, 2.05), (.05, .06, 1.95), .01))
    out("ik_grate", g, {"ik_iron": d}, 5200, .3, .3)


def lectern():
    g = Grid((-.5, -.45, -.02), (.5, .45, 1.5), .018)
    x, y, z = p = g.p
    sl = z - 1.14 + (y - .05) * -.42       # desk leans toward the reader (+Y low)
    d = U(box(p, (0, 0, .05), (.32, .28, .06), .02), lathe(p, (0, 0, 0), [(.08, .2), (.2, .11), (.5, .085), (.6, .13), (.7, .085), (.98, .1), (1.08, .2)], 1, 1, lambda t, h: 1 + .06 * np.cos(t * 8)))
    sl = z - 1.16 + (y) * .42 * 1
    d = U(d, np.maximum(np.abs(sl) * .92 - .03, np.maximum(np.abs(x) - .4, np.abs(y) - .3)), np.maximum(np.maximum(np.abs(sl - .06) * .92 - .06, np.abs(y - .3) - .025), np.abs(x) - .4))
    cur = .03 * np.sqrt(np.clip(np.abs(x) / .28, 0, 1))
    pg = np.maximum(np.maximum(np.abs(x) - .29, np.abs(y - .02) - .2), np.maximum(sl - .055 - cur, .03 - sl))
    ln = np.maximum(np.maximum(np.abs(np.abs(x) - .145) - .1, np.abs(((y + 1) % .045) - .0225) - .005), np.maximum(np.abs(y - .02) - .16, np.maximum(sl - .0595 - cur, .05 + cur - sl)))
    lt = np.maximum(np.maximum(np.abs(x) - .31, np.abs(y - .02) - .22), np.abs(sl - .036) - .012)
    out("ik_lectern", g, {"ik_wood": d, "ik_paper": pg, "ik_iron": ln, "ik_leather": lt}, 5000, .2, .3)


def clear():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    if hasattr(cb.mon, "_mats"):
        cb.mon._mats.clear()


JOBS = {"bay": lambda: bay("ik_bay"), "bay_v": lambda: bay("ik_bay_v", True), "bay_b": lambda: bay("ik_bay_b", False, 1), "bay_vb": lambda: bay("ik_bay_vb", True, 1), "column": lambda: column("ik_column"), "column_v": lambda: column("ik_column_v", True), "planks": planks, "vault": lambda: vault("ik_vault"), "vault_v": lambda: vault("ik_vault_v", True),
        "lunette": lunette, "door": lambda: door("ik_door"), "door_v": lambda: door("ik_door_v", True), "floor": floor, "medallion": medallion,
        "bed": lambda: bed("ik_bed"), "bed_b": lambda: bed("ik_bed_b", True), "cabinet": cabinet, "table_med": lambda: table("ik_table_med", 0),
        "desk": lambda: table("ik_desk", 1), "desk_b": lambda: table("ik_desk_b", 2), "chair": chair, "rack": rack, "stores": stores, "hanging": hanging,
        "lights": lights, "library": library, "screen": screen, "hearth": hearth, "gear": gear, "lens": lens, "weight": weight, "cage": cage, "regulator": regulator,
        "pipe": pipe, "gate": gate, "lectern": lectern, "tomb": tomb, "chest": chest}

if __name__ == "__main__":
    for j in sys.argv[sys.argv.index("--") + 1].split(","):
        clear()
        JOBS[j]()
