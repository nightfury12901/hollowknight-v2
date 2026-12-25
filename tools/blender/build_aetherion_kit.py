"""Aetherion's architecture, monuments and machines (2026-12). Original designs sculpted as distance
fields (sculpt.py): round-arched ivory limestone, gold string lines, dark glass, bronze gimbals.

  blender -b --factory-startup --python tools/blender/build_aetherion_kit.py -- <job>[,<job>...]

Writes ae_* GLBs to assets/environments/aetherion/ and .blend sources to assets/blender_sources/aetherion/.
Front is +Y (Godot -Z at yaw 0), Z up, metres. Materials ae_* are bound by scripts/world/aetherion/aetherion_art.gd.
"""
import math
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import build_interior_kit as ik
from build_interior_kit import BIG, R, cb, clear, hcyl, out
from build_region_landmarks import rockify
from sculpt import Grid, box, cone, courses, cyl, ell, fbm, lathe, noise, S, sstep, torus, U, weather

cb.OUT = os.path.join(HERE, "..", "..", "assets", "environments", "aetherion")
cb.SRC = os.path.join(HERE, "..", "..", "assets", "blender_sources", "aetherion")
cb.COL.update({"ae_lime": ("#cfc6b2", .85, 0), "ae_dark": ("#5b5f68", .8, 0), "ae_gold": ("#c99a45", .35, .85), "ae_bronze": ("#6f6243", .45, .8),
               "ae_glass": ("#1b2233", .1, .2), "ae_lapis": ("#3b557c", .5, .1), "ae_rock": ("#a59b88", .9, 0), "ae_wood": ("#6b4b31", .8, 0),
               "ae_cloth": ("#28345f", .95, 0), "ae_lens": ("#8fb4ff", .2, 0), "ae_glow": ("#ffcf80", .5, 0), "ae_paper": ("#e0d2ac", .9, 0), "ae_violet": ("#5a35a8", .25, .1)})
mx, mn = np.maximum, np.minimum
TAU = math.tau


def spoke(x, y, n, off=0.0):
    """Fold the plane into n equal wedges: (out along the spoke, across it, radius)."""
    s = TAU / n
    b = ((np.arctan2(y, x) - off + s / 2) % s) - s / 2
    r = np.hypot(x, y)
    return r * np.cos(b), r * np.sin(b), r


def opening(u, z, a, spring):
    """Round-headed opening, negative inside."""
    return np.where(z > spring, np.hypot(u, z - spring) - a, np.abs(u) - a)


def star(u, v, r, n=8, thin=.12):
    """Flat star of n rays, long and short by turns."""
    a = np.arctan2(u, v)
    s = TAU / n
    k = np.floor(a / s + .5)
    b = np.abs(a - k * s)
    q = np.hypot(u, v)
    L = np.where(np.abs(k % 2) < .5, r, r * .62)
    return mx(q * np.sin(b) - thin * r * np.clip(1 - q / L, 0, 1), q - L)


def ringset(p, c, R0, r=.05, tilt=((0, 0), (90, 0), (90, 90), (62, 30), (118, 70))):
    """Armillary of round rings about c."""
    d = BIG
    for i, (t, a) in enumerate(tilt):
        q = R(R(p, c, math.radians(a), 2), (0, 0, 0), math.radians(t), 0)
        d = mn(d, torus(q, (0, 0, 0), R0 * (1 - .055 * i), r))
    return d


# ----------------------------------------------------------------------------- order: columns and walls
def column(name, broken=False):
    g = Grid((-.95, -.95, -.02), (.95, .95, 5.6 if broken else 8.03), .042)
    x, y, z = p = g.p
    a, r = np.arctan2(y, x), np.hypot(x, y)
    m = mx(np.abs(x), np.abs(y))
    fl = .035 * np.abs(np.cos(a * 9)) * ((z > 1.0) & (z < 6.6))
    d = mx(r - np.interp(z, [.9, 3, 6.7], [.55, .54, .46]) + fl, mx(.8 - z, z - 7.0))
    d = U(d, box(p, (0, 0, .2), (.85, .85, .22), .03), lathe(p, (0, 0, .4), [(0, .78), (.12, .8), (.2, .7), (.3, .66), (.42, .72), (.5, .6), (.6, .57)]))
    cap = r - .47 - .3 * sstep(6.75, 7.55, z) + .05 * np.cos(a * 8) * sstep(6.7, 7.4, z)
    d = U(d, mx(cap, np.abs(z - 7.15) - .42), box(p, (0, 0, 7.72), (.86, .86, .14), .03), box(p, (0, 0, 7.93), (.78, .78, .1), .02))
    go = U(torus(p, (0, 0, 6.68), .5, .06), torus(p, (0, 0, 1.02), .58, .045))
    parts = {"ae_lime": d, "ae_gold": go}
    if broken:
        k = z - 4.3 - .75 * x + .4 * y - .9 * (fbm(x, y, z, .7, 4) - .5)
        parts = {"ae_lime": mx(d, k), "ae_gold": mx(go, k)}
    parts["ae_lime"] = weather(p, parts["ae_lime"], .06, 3, .007)
    out(name, g, parts, 5200, .9, .5)


def trim2(name, g, parts, A, sp, H):
    """A bay with its gilt lines sculpted on their own finer grid, so they run clean round the arch."""
    keep = []
    save, cb.save = cb.save, lambda n, obs: keep.extend(obs)
    out(name, g, parts, 7600, 1.0, .8)
    f = Grid((-3.1, .4, .4), (3.1, .8, H), .034)
    x, y, z = f.p
    o = opening(x, z, A, sp)
    q = np.hypot(np.abs(o - .36), y - .53) - .055
    q = mn(mx(q, 1.5 - z), mx(np.hypot(z - 7.68, y - .6) - .075, np.abs(x) - 3))
    q = mn(q, mx(np.hypot(np.abs(np.abs(x) - 3) * 0 + z - 7.0, y - .68) - .05, np.abs(np.abs(x) - 3) - .47))
    out(name, f, {"ae_gold": mx(q, np.abs(x) - 3.0)}, 1100, 1.0, .1)
    back = keep[-1].copy()
    back.data = keep[-1].data.copy()
    back.data.transform(__import__("mathutils").Matrix.Rotation(math.pi, 4, "Z"))
    __import__("bpy").context.scene.collection.objects.link(back)
    cb.save = save
    save(name, keep + [back])


def bay(name, kind):
    """A 6 m wide, 9 m tall wall bay, faced on both sides: open arch, dark-glass window, blind star panel, doorway or plain ruin."""
    H = 9.0
    g = Grid((-3.1, -1.0, -.05), (3.1, 1.0, H + .1), .062)
    x, y, z = p = g.p
    ax, ay = np.abs(x), np.abs(y)
    A, sp = {"arch": (2.02, 4.6), "window": (1.55, 4.9), "blind": (1.7, 4.8), "door": (1.35, 3.3)}[kind]
    o = opening(x, z, A, sp)
    if kind in ("window", "blind"):
        o = mx(o, 1.5 - z)
    lim = lambda d: mx(d, mx(mx(ax - 3, -z), z - H))
    wall = ay - .42 + courses(x, z, 1.25, .56, .035, .028, .012, 5)
    if kind == "blind":
        wall = mx(wall, -mx(o, .2 - ay))
        wall = mn(wall, mx(mx(star(x, z - 4.3, 1.25, 8), np.abs(np.hypot(x, z - 4.3) - 1.38) * -1 - 9), ay - .3))
        wall = mn(wall, mx(np.abs(np.hypot(x, z - 4.3) - 1.38) - .07, ay - .3))
    else:
        wall = mx(wall, -o)
    d = lim(wall)
    trim = mx(np.hypot(mx(np.abs(o - .16) - .13, 0), mx(ay - .52, 0)) - .05, (1.4 if kind in ("window", "blind") else .5) - z)
    vs = TAU / 26
    ang = np.arctan2(x, mx(z - sp, .001))
    trim = trim + np.where(z > sp, .03 * (np.abs(((ang + vs / 2) % vs) - vs / 2) * (A + .16) < .03), 0)
    d = mn(d, lim(trim))
    d = mn(d, lim(mx(mx(ax - .26 - .1 * (z - sp - A), np.abs(z - sp - A - .3) - .42), ay - .66)))        # keystone
    if kind == "window":
        d = mn(d, lim(box(p, (0, 0, 1.42), (1.95, .72, .12), .03)))
    for q in (3.0,):                                                                                  # fluted pilasters
        w = ax - q
        fl = .03 * (np.cos(w * 26) > .2)
        d = mn(d, lim(mx(mx(np.abs(w) - .42, ay - .66 + fl), mx(.7 - z, z - 7.1))))
        d = mn(d, lim(mx(mx(np.abs(w) - .52 - .1 * sstep(7.1, 7.5, z), ay - .74 - .1 * sstep(7.1, 7.5, z)), np.abs(z - 7.35) - .3)))
        d = mn(d, lim(mx(mx(np.abs(w) - .54, ay - .8), z - .72)))
    d = mn(d, lim(mx(ay - .62 - .06 * sstep(.4, .1, z), z - .45)) if kind not in ("arch", "door") else mx(lim(mx(ay - .62, z - .45)), -o - .02))
    ent = ay - .56 - .32 * sstep(8.05, 8.7, z)
    ent = ent + .1 * ((np.abs(((x + 60) % .4) - .2) > .11) & (np.abs(z - 8.2) < .12))
    d = mn(d, lim(mx(ent, 7.6 - z)))
    parts = {"ae_lime": weather(p, d, .07, 9, .009)}
    if kind == "window":
        parts["ae_glass"] = mx(mx(o - .08, ay - .07), 1.45 - z)
    trim2(name, g, parts, A, sp, H)


def tracery():
    """The gilt lattice of a window bay, on its own fine grid so its bars stay straight."""
    A, sp = 1.55, 4.9
    g = Grid((-1.68, -.22, 1.42), (1.68, .22, 6.58), .03)
    x, y, z = p = g.p
    ax, ay = np.abs(x), np.abs(y)
    o = opening(x, z, A, sp)
    rr = np.hypot(x, z - sp)
    bars = mn(ax - .055, mn(np.abs(ax - .78) - .05, np.abs(((z - 1.5) % 1.133) - .02) - .05))
    fan = mn(np.abs(rr - .78) - .055, mx(np.abs(((np.arctan2(x, z - sp) + 9 * TAU) % (TAU / 12)) - TAU / 24) * rr - .045, .78 - rr))
    fan = mn(fan, star(x, z - sp, .72, 8, .1))
    m = np.where(z > sp, fan, bars)
    m = mn(m, np.abs(o + .05) - .05)
    m = mn(m, mx(np.abs(z - sp) - .07, o))
    out("ae_tracery", g, {"ae_gold": mx(mx(m, ay - .13), mx(o, 1.5 - z))}, 5200, .3, .1)


def balus(name, broken=False):
    g = Grid((-2.1, -.32, -.02), (2.1, .32, 1.34), .026)
    x, y, z = p = g.p
    u = ((x + 8 * .4) % .4) - .2
    b = lathe((u, y, z), (0, 0, .16), [(0, .12), (.06, .12), (.1, .07), (.3, .125), (.42, .1), (.6, .055), (.68, .1), (.74, .1)])
    d = U(mx(b, np.abs(x) - 1.75), box(p, (0, 0, .09), (2.0, .22, .1), .02), box(p, (0, 0, .98), (2.0, .23, .1), .035))
    for s in (-1, 1):
        d = U(d, box(p, (s * 1.86, 0, .6), (.2, .24, .6), .02), box(p, (s * 1.86, 0, 1.22), (.24, .28, .07), .025))
    if broken:
        k = z - .35 - 1.1 * np.abs(x + .5) ** .8 + .5 * noise(x, y, z, .35, 4)
        d = mx(d, -mx(-k, -box(p, (0, 0, .09), (2.1, .3, .12), .01)))
    out(name, g, {"ae_lime": weather(p, d, .05, 4, .005)}, 2600, .3, .3)


def drum(p, c, r, z0, z1, n, aw, sp, glow, depth=.35):
    """Round tower stage with n round-headed windows. Returns (stone, glass)."""
    u, v, q = spoke(p[0] - c[0], p[1] - c[1], n)
    z = p[2]
    a = np.arctan2(p[1] - c[1], p[0] - c[0])
    d = mx(q - r + courses(a * r, z, 1.3, .55, .04, .03, .012, 3), mx(z0 - z, z - z1))
    o = mx(opening(v, z - z0, aw, sp), z0 + .8 - z)
    d = mx(d, -mx(o, r - depth - u))
    d = mn(d, mx(mx(np.abs(o - .1) - .09, np.abs(u - r - .02) - .13), z0 + .7 - z))
    su, sv, _ = spoke(p[0] - c[0], p[1] - c[1], n, TAU / n / 2)
    d = mn(d, mx(np.hypot(su - r, sv) - .2 * min(1, r / 3), mx(z0 - z, z - z1)))
    return d, mx(mx(o - .12, mx(u - r + depth - .1, r - depth - .45 - u)), z0 + .66 - z)      # sits into the wall: no thin ragged pane


def ledge(p, c, r, z, h=.5, out_=.4):
    q = np.hypot(p[0] - c[0], p[1] - c[1])
    k = np.clip((p[2] - z) / h, 0, 1)
    a = np.arctan2(p[1] - c[1], p[0] - c[0])
    dent = .08 * ((np.abs(((a * r + 90) % .45) - .22) > .12) & (np.abs(k - .35) < .15))
    return mx(q - r - out_ * (.25 + .75 * np.round(k * 3) / 3) + dent, np.abs(p[2] - z - h / 2) - h / 2)


def dome(p, c, r, sq, n=16):
    """Ribbed dome springing at c: (lapis shell, gold ribs)."""
    z = (p[2] - c[2]) / sq
    x, y = p[0] - c[0], p[1] - c[1]
    q = np.sqrt(x * x + y * y + z * z)
    u, v, _ = spoke(x, y, n)
    tile = .035 * (np.abs(((np.arcsin(np.clip(z / mx(q, .01), -1, 1)) * r / .5) % 1) - .5) > .42)
    d = mx((q - r + tile) * min(1, sq), -z)
    rib = mx(mx(np.abs(q - r) - .12, np.abs(v) - .1 * min(1, r / 5)), -z)
    return d, rib * min(1, sq)


def finial(p, c, s):
    st = lathe(p, c, [(0, .5 * s), (.2 * s, .55 * s), (.3 * s, .25 * s), (.9 * s, .2 * s), (1.1 * s, .5 * s), (1.6 * s, .45 * s), (1.9 * s, .1 * s), (3.4 * s, .02)])
    return U(st, torus(R(p, (c[0], c[1], c[2] + 2.5 * s), 0, 0), (0, 0, 0), .55 * s, .06 * s, 1), torus(R(p, (c[0], c[1], c[2] + 2.5 * s), .5, 1), (0, 0, 0), .42 * s, .05 * s))


def tower(name, broken=False):
    """An observatory spire 31 m high, 8 m across: three arcaded stages under a lapis lantern."""
    g = Grid((-5.2, -5.2, -1.5), (5.2, 5.2, 21.0 if broken else 32.5), .13)
    x, y, z = p = g.p
    q = np.hypot(x, y)
    d1, g1 = drum(p, (0, 0), 4.0, -1.4, 9.0, 8, .8, 5.6, True)
    d2, g2 = drum(p, (0, 0), 3.4, 9.0, 17.0, 8, .72, 5.2, True)
    d3, g3 = drum(p, (0, 0), 2.7, 17.0, 23.0, 8, .62, 3.6, True)
    st = U(d1, d2, d3, ledge(p, (0, 0), 4.0, 8.6, .7, .6), ledge(p, (0, 0), 3.4, 16.6, .7, .6), ledge(p, (0, 0), 2.7, 22.6, .7, .55), mx(q - 4.5, z - .4), mx(q - 4.3, z - .9))
    u, v, _ = spoke(x, y, 8, TAU / 16)
    but = mx(mx(np.abs(v) - .38, u - np.interp(z, [0, 5, 6, 10], [5.0, 4.8, 4.35, 3.6])), z - 10.5 + (u - 3.4) * 1.3)
    st = mn(st, but)
    dm, ri = dome(p, (0, 0, 23.2), 2.75, 1.15, 8)
    go = U(ri, finial(p, (0, 0, 26.2), 1.0), mx(np.abs(q - 4.45) - .12, np.abs(z - 9.35) - .07), mx(np.abs(q - 3.85) - .12, np.abs(z - 17.35) - .07))
    parts = {"ae_lime": st, "ae_glass": U(g1, g2, g3), "ae_lapis": dm, "ae_gold": go}
    if broken:
        k = z - 14.5 - .9 * x + .35 * y - 3.2 * (fbm(x, y, z, 2.2, 6) - .5)
        inn = 3.3 - q
        st = mx(mx(st, k), -mx(-inn * -1, 9.5 - z) if False else st)
        st = mx(st, -mx(q - 2.7, 9.5 - z))
        parts = {"ae_lime": mx(st, k), "ae_glass": mx(U(g1, g2), k), "ae_gold": mx(go, k)}
    parts["ae_lime"] = weather(p, parts["ae_lime"], .14, 8, .016)
    out(name, g, parts, 15000, 2.0, 1.4)


def turret():
    """An 8.4 m pinnacle for corners and gate piers."""
    g = Grid((-1.5, -1.5, -.05), (1.5, 1.5, 8.6), .055)
    x, y, z = p = g.p
    d, gl = drum(p, (0, 0), 1.0, .5, 4.3, 4, .36, 2.4, True, .2)
    st = U(d, box(p, (0, 0, .3), (1.25, 1.25, .32), .04), ledge(p, (0, 0), 1.0, 4.1, .45, .32))
    dm, ri = dome(p, (0, 0, 4.55), 1.05, 1.35, 8)
    out("ae_turret", g, {"ae_lime": weather(p, st, .06, 3, .007), "ae_glass": gl, "ae_lapis": dm, "ae_gold": U(ri, finial(p, (0, 0, 5.85), .55))}, 5200, .6, .5)


def rotunda():
    """The domed assembly hall that crowns Orison: 20 m across, 24 m high."""
    g = Grid((-11.6, -11.6, -1.5), (11.6, 11.6, 26.5), .17)
    x, y, z = p = g.p
    q = np.hypot(x, y)
    d1, g1 = drum(p, (0, 0), 9.6, -1.4, 9.6, 12, 1.35, 6.0, True, .8)
    d2, g2 = drum(p, (0, 0), 7.6, 9.6, 14.6, 16, .7, 2.9, True, .4)
    st = U(d1, d2, ledge(p, (0, 0), 9.6, 9.0, .9, .9), ledge(p, (0, 0), 7.6, 14.0, .8, .7), mx(q - 10.8, z - .5), mx(q - 10.3, z - 1.0))
    u, v, _ = spoke(x, y, 12, TAU / 24)
    st = U(st, lathe((u, v, z), (10.0, 0, 0), [(.9, .55), (1.3, .5), (7.8, .42), (8.0, .5), (8.6, .75), (9.0, .75)]))
    fin = lathe((u, v, z), (9.9, 0, 9.9), [(0, .45), (.7, .4), (.8, .55), (1.0, .5), (1.6, .3), (2.6, .02)])
    dm, ri = dome(p, (0, 0, 14.7), 7.7, .86, 16)
    cu, cg = drum(p, (0, 0), 1.5, 20.6, 23.0, 6, .4, 1.3, True, .2)
    cd, cr = dome(p, (0, 0, 23.0), 1.6, 1.0, 6)
    go = U(ri, cr, finial(p, (0, 0, 24.4), .6), mx(np.abs(q - 10.4) - .16, np.abs(z - 9.95) - .1))
    out("ae_rotunda", g, {"ae_lime": weather(p, U(st, cu, fin), .16, 5, .018), "ae_glass": U(g1, g2, cg), "ae_lapis": U(dm, cd), "ae_gold": go}, 26000, 2.0, 2.0)


# ----------------------------------------------------------------------------- bridges and stairs
def bridge(name, broken=False):
    """A 16 m span along X, 6.4 m wide; the deck top is z = 0, parapets rise to 1.15."""
    L = 8.0
    g = Grid((-8.15, -3.6, -9.6), (8.15, 3.6, 1.75), .1)
    x, y, z = p = g.p
    ax, ay = np.abs(x), np.abs(y)
    o = np.hypot(ax, (z + 9.4) * .84) - 6.9
    cj = courses(x, z, 1.4, .62, .05, .04, .018, 4)
    body = mx(mx(ay - 2.95 + cj, z + .02), -9.5 - z)
    body = mx(body, -o)
    body = mx(body, ax - L)
    rr = o
    vs = TAU / 44
    th = np.arctan2(x, (z + 9.4) * .84)
    ringd = mx(mx(np.abs(rr - .42) - .42, ay - 3.12), z + .3) + .06 * (np.abs(((th + vs / 2) % vs) - vs / 2) * 7.3 < .06)
    ringd = mx(ringd, ax - L)
    d = mn(body, ringd)
    d = mn(d, mx(mx(np.abs(z + .28) - .28, ay - 3.35 + .1 * (np.abs(((x + 80) % .8) - .4) > .24) * (z < -.3)), ax - L))
    d = mn(d, mx(mx(ax - .5 - .06 * (z + 2), np.abs(z + 1.6) - 1.5), ay - 3.3))
    roundel = np.hypot(np.abs(ax) - 5.6, z + 2.4)
    d = mx(d, -mx(roundel - .75, 2.75 - ay))
    # parapet with piercings and posts
    par = mx(mx(np.abs(ay - 3.02) - .17, np.abs(z - .5) - .5), ax - L)
    u = ((x + 80) % 1.0) - .5
    par = mx(par, -mx(opening(u, z, .27, .55), .18 - z))
    d = U(d, par, mx(mx(np.abs(ay - 3.02) - .25, np.abs(z - 1.05) - .09), ax - L))
    for c in (7.65, 0, 4):
        d = mn(d, box((ax, ay, z), (c, 3.02, .7), (.32, .32, .72), .03))
    go = U(mx(np.abs(roundel - .8) - .06, np.abs(ay - 3.0) - .06), ell((ax, ay, z), (7.65, 3.02, 1.55), (.2, .2, .2)), ell((x, ay, z), (0, 3.02, 1.55), (.2, .2, .2)))
    go = mn(go, mx(star(np.abs(ax) - 5.6, z + 2.4, .62, 8, .14), np.abs(ay - 2.85) - .08))
    parts = {"ae_lime": d, "ae_gold": go}
    if broken:
        k = x - 2.4 + .5 * z * .35 + 1.0 * np.abs(y * .3) - 3.4 * (fbm(x, y, z, 1.6, 12) - .5) - .5 * np.floor(noise(x, y, z, 1.2, 3) * 4) / 4
        parts = {"ae_lime": mx(d, k), "ae_gold": mx(go, k)}
    parts["ae_lime"] = weather(p, parts["ae_lime"], .13, 7, .012)
    out(name, g, parts, 12000, 1.0, 1.0)


def pier():
    """Bridge and terrace pier, 12 m tall, tileable in height, 5.6 x 7 m."""
    g = Grid((-3.0, -3.7, -.05), (3.0, 3.7, 12.05), .1)
    x, y, z = p = g.p
    ax, ay = np.abs(x), np.abs(y)
    d = mx(mx(ax - 2.35, ay - 3.0), np.abs(z - 6) - 6) + courses(x + y * 1.03, z, 1.5, .7, .05, .04, .02, 8)
    d = mn(d, mx(np.hypot(ax - 2.1, ay - 2.75) - .55, np.abs(z - 6) - 6))
    nx = mx(opening(y, z - 2, 1.3, 5.6), 2 - z)
    ny = mx(opening(x, z - 2, .95, 6.0), 2 - z)
    d = mx(d, -mx(nx, 1.75 - ax))
    d = mx(d, -mx(ny, 2.35 - ay))
    for h, t in ((.35, .4), (11.5, .5)):
        d = mn(d, mx(mx(ax - 2.75, ay - 3.45), np.abs(z - h) - t * .6))
    out("ae_pier", g, {"ae_lime": weather(p, d, .12, 4, .014)}, 5200, .5, 1.0)


def stairs(name, run, rise, W=6.6):
    """Monumental flight climbing toward +Y from the origin (foot at z = 0), worn treads, kerb walls."""
    n = int(round(rise / .25))
    g = Grid((-W - .9, -.4, -2.2), (W + .9, run + .3, rise + 1.3), .09)
    x, y, z = p = g.p
    ax = np.abs(x)
    t, h = run / n, rise / n
    wear = .05 * np.exp(-(x / 2.6) ** 2) + .05 * noise(x, y, z, 1.1, 5)
    k = np.clip(np.floor(y / t), 0, n - 1)
    top = (k + 1) * h - wear * sstep(.5, .0, (y / t) - k)
    d = mx((z - top) * .8, mx(ax - W, mx(-y, y - run - .2)))
    d = mx(d, -(z - (y * rise / run) + 1.7))
    jo = np.abs(((x + (k % 2) * .8 + 40) % 1.7) - .85)
    d = d + .03 * (jo > .825)
    kerb = mx(mx(np.abs(ax - W - .35) - .42, z - (np.clip(y, 0, run) * rise / run) - .85), mx(-y - .3, y - run - .25))
    kerb = mx(kerb, -(z - (y * rise / run) + 2.0)) + courses(y, z, 1.4, 9, .04, .03, .01, 4)
    cap = mx(mx(np.abs(ax - W - .35) - .52, np.abs(z - (np.clip(y, 0, run) * rise / run) - .92) - .11), mx(-y - .35, y - run - .28))
    out(name, g, {"ae_lime": weather(p, U(d, kerb, cap), .07, 6, .01)}, 9000, .3, .5)


# ----------------------------------------------------------------------------- figures
def astronomer(name, kind=0):
    """A robed, hooded astronomer 12 m high. 0 holds an armillary sphere, 1 a sighting rod, 2 lost everything above the elbows."""
    g = Grid((-3.1, -2.6, -.05), (3.1, 3.4, 15.2 if kind == 1 else (8.4 if kind == 2 else 12.4)), .075)
    x, y, z = p = g.p
    a = np.arctan2(y, x)
    prof = [(0, 2.05), (.5, 1.95), (2.5, 1.62), (5.0, 1.32), (6.6, 1.2), (8.0, 1.36), (8.8, 1.28), (9.5, .8), (10.0, .55)]
    fold = lambda t, zz: 1 + .055 * np.sin(t * 13 + np.sin(zz * .7) * 1.4) * sstep(8.4, 3.0, zz) + .03 * np.sin(t * 7 + zz * .35)
    robe = lathe(p, (0, 0, 0), prof, 1.12, .84, fold)
    # cloak: a heavier shell hanging from the shoulders, open in front
    cp = lathe(p, (0, -.12, 0), [(.25, 2.4), (2, 2.15), (5, 1.75), (7.4, 1.62), (8.7, 1.5), (9.5, .95), (10.1, .62)], 1.14, .92, lambda t, zz: 1 + .05 * np.sin(t * 9 + zz * .5 + np.sin(zz)) * sstep(9, 4, zz))
    gap = np.abs(np.arctan2(x, y + .3)) - np.interp(z, [0, 5, 8.6, 9.3], [.95, .8, .55, .1])
    cp = mx(cp, -mx(gap * 1.6, -y - .1))
    b = S(robe, cp, .12)
    hood = S(ell(p, (0, -.1, 10.55), (.93, 1.02, 1.25)), cone(p, (0, -.45, 10.9), (0, -.75, 11.35), .6, .3), .25)
    hood = S(hood, ell(p, (0, -.1, 9.55), (1.25, .95, .6)), .3)
    hood = mx(hood, -ell(p, (0, .95, 10.4), (.62, .78, .92)))
    head = S(ell(p, (0, .18, 10.4), (.55, .6, .78)), ell(p, (0, .42, 9.95), (.32, .32, .34)), .16)
    nose = cone(p, (0, .74, 10.52), (0, .9, 10.22), .07, .12)
    head = S(head, nose, .08)
    for s in (-1, 1):
        head = mx(head, -ell(p, (s * .24, .86, 10.52), (.17, .16, .1)))
    head = mx(head, -ell(p, (0, .83, 9.98), (.2, .1, .035)))
    b = U(S(b, hood, .1), head)
    arms, gold = BIG, BIG
    if kind == 0:
        for s in (-1, 1):
            e = (s * 1.6, .55, 6.7)
            sl = S(cone(p, (s * 1.25, 0, 8.5), e, .56, .5), cone(p, e, (s * .62, 1.75, 6.75), .5, .62), .2)
            sl = S(sl, cone(p, (s * .8, 1.45, 6.4), (s * .95, 1.35, 5.1), .42, .2), .3) + .03 * np.sin((x * 3 + y * 4 + z * 2) * 1.6)
            sl = mx(sl, -ell(p, (s * .5, 2.05, 6.8), (.42, .4, .42)))
            arms = mn(arms, sl)
            arms = mn(arms, S(cone(p, (s * .7, 1.7, 6.8), (s * .34, 2.15, 6.85), .22, .2), ell(p, (s * .26, 2.3, 6.9), (.34, .4, .13)), .1))
        c = (0, 2.25, 8.3)
        gold = U(ringset(p, c, 1.2, .07), ell(p, c, (.32, .32, .32)), cone(p, (0, 2.25, 6.95), (0, 2.25, 9.6), .06, .05), lathe(p, (0, 2.25, 6.95), [(0, .5), (.1, .45), (.2, .15)]))
        gold = mn(gold, mx(star(x, z - 7.4 + 1.3, .55, 8), np.abs(y - np.interp(z, [5, 7], [1.2, 1.05])) - .12))
    elif kind == 1:
        e = (1.75, .7, 7.6)
        sl = S(cone(p, (1.25, 0, 8.5), e, .56, .48), cone(p, e, (1.75, 1.45, 8.9), .46, .5), .2)
        sl = S(sl, cone(p, (1.75, 1.0, 7.6), (1.75, .9, 6.0), .4, .2), .3)
        hand = S(cone(p, (1.75, 1.45, 8.9), (1.72, 1.62, 9.4), .2, .2), ell(p, (1.7, 1.66, 9.6), (.26, .3, .32)), .1)
        e2 = (-1.6, .5, 6.8)
        s2 = S(cone(p, (-1.25, 0, 8.5), e2, .56, .5), cone(p, e2, (-.35, 1.3, 7.3), .48, .46), .2)
        arms = U(sl, hand, s2, box(R(p, (-.3, 1.55, 7.45), .3, 1), (0, 0, 0), (.62, .16, .8), .04))
        gold = U(cone(p, (1.7, 1.72, .3), (1.7, 1.72, 14.0), .1, .08), torus(p, (1.7, 1.72, 13.6), .9, .09, 1), torus(p, (1.7, 1.72, 13.6), .55, .06, 0), ell(p, (1.7, 1.72, 13.6), (.24, .24, .24)), cone(p, (1.7, 1.72, 14.0), (1.7, 1.72, 15.0), .1, .02))
    d = S(b, arms, .1)
    d = U(d, box(p, (0, 0, .15), (2.5, 2.3, .2), .05))
    if kind == 2:
        d = mx(d, z - 6.7 - .5 * x + .3 * y - 1.6 * (fbm(x, y, z, 1.0, 5) - .5))
        parts = {"ae_lime": weather(p, d, .13, 6, .012)}
    else:
        parts = {"ae_lime": weather(p, d, .08, 6, .01), "ae_gold": gold}
    out(name, g, parts, 15000, 1.4, 1.0)


def fallen_head():
    g = Grid((-1.7, -1.7, -.5), (1.7, 1.7, 2.6), .06)
    p0 = g.p
    q = R(R(p0, (0, 0, .75), .9, 1), (0, 0, 0), .5, 0)
    q = (q[0], q[1], q[2] + 10.4)
    x, y, z = q
    hood = S(ell(q, (0, -.1, 10.55), (.93, 1.02, 1.25)), cone(q, (0, -.45, 10.9), (0, -.75, 11.35), .6, .3), .25)
    hood = mx(hood, -ell(q, (0, .95, 10.4), (.62, .78, .92)))
    head = S(S(ell(q, (0, .18, 10.4), (.55, .6, .78)), ell(q, (0, .42, 9.95), (.32, .32, .34)), .16), cone(q, (0, .74, 10.52), (0, .9, 10.22), .07, .12), .08)
    for s in (-1, 1):
        head = mx(head, -ell(q, (s * .24, .86, 10.52), (.17, .16, .1)))
    d = mx(U(hood, head), 9.5 - z + .5 * noise(x, y, z, .5, 2))
    out("ae_fallen_head", g, {"ae_lime": weather(p0, d, .13, 6, .012)}, 5000, .6, .6)


def bearer():
    """A kneeling giant, 8 m, holding a ring overhead: the Sanctum's load-bearers."""
    g = Grid((-3.2, -2.6, -.05), (3.2, 2.9, 10.6), .08)
    x, y, z = p = g.p
    d = box(p, (0, 0, .3), (2.7, 2.3, .32), .06)
    torso = S(ell(p, (0, -.2, 3.2), (1.15, .85, 1.2)), ell(p, (0, 0, 5.0), (1.55, .95, 1.25)), .5)
    legs = S(cone(p, (.7, -.2, 2.6), (1.15, 1.7, 2.9), .75, .55), cone(p, (1.15, 1.7, 2.8), (1.15, 1.45, .8), .5, .36), .2)
    legs = S(legs, ell(p, (1.15, 1.75, .75), (.45, .8, .3)), .2)
    leg2 = S(cone(p, (-.7, -.2, 2.5), (-1.1, 1.0, .95), .75, .55), cone(p, (-1.1, 1.0, .9), (-1.1, -1.7, .85), .48, .34), .2)
    cloth = lathe(p, (0, -.2, .5), [(0, 2.0), (1, 1.6), (2.2, 1.25), (2.7, 1.05)], 1.0, .8, lambda t, zz: 1 + .07 * np.sin(t * 11 + zz))
    b = S(S(S(torso, legs, .25), leg2, .25), cloth, .15)
    head = S(ell(p, (0, .55, 6.75), (.52, .58, .68)), cone(p, (0, .1, 5.9), (0, .4, 6.5), .5, .42), .2)
    head = S(head, cone(p, (0, 1.05, 6.8), (0, 1.15, 6.55), .07, .11), .08)
    b = S(b, head, .12)
    for s in (-1, 1):
        ar = S(cone(p, (s * 1.45, 0, 5.7), (s * 2.35, .2, 7.0), .55, .42), cone(p, (s * 2.35, .2, 7.0), (s * 1.75, .15, 8.7), .42, .3), .15)
        b = S(b, S(ar, ell(p, (s * 1.7, .15, 8.95), (.4, .45, .22)), .1), .2)
    go = U(mx(np.abs(np.hypot(x, y - .15) - 2.1) - .3, np.abs(z - 9.35) - .22), torus(p, (0, .15, 9.35), 2.45, .09), torus(p, (0, .15, 9.62), 2.1, .07))
    rib = np.abs(np.arctan2(x, y - .15) * 24 / TAU % 1 - .5)
    go = go - .04 * (rib < .12)
    out("ae_bearer", g, {"ae_lime": weather(p, U(d, b), .08, 6, .012), "ae_gold": go}, 13000, 1.0, 1.0)


def plinth():
    """Statue plinth, 5.6 m square, 5 m tall, with sunk panels."""
    g = Grid((-3.3, -3.3, -1.5), (3.3, 3.3, 5.1), .075)
    x, y, z = p = g.p
    ax, ay = np.abs(x), np.abs(y)
    m, k = mx(ax, ay), mn(ax, ay)
    d = U(box(p, (0, 0, -.45), (3.1, 3.1, 1.0), .06), box(p, (0, 0, .75), (2.85, 2.85, .25), .05), mx(m - 2.55, np.abs(z - 2.6) - 1.8) + courses(x + y, z, 1.7, .72, .035, .025, .012, 3))
    d = mx(d, -mx(mx(k - 1.55, np.abs(z - 2.55) - 1.25), 2.42 - m))
    d = mn(d, mx(mx(np.abs(mx(k - 1.55, np.abs(z - 2.55) - 1.25)) - .09, m - 2.63), 0 * z - 1))
    d = U(d, box(p, (0, 0, 4.45), (2.75, 2.75, .14), .04), box(p, (0, 0, 4.75), (3.0, 3.0, .22), .05))
    st = mx(star(np.where(ax > ay, y, x), z - 2.55, .95, 8), np.abs(m - 2.46) - .06)
    go = U(st, mx(m - 2.8, np.abs(z - 4.62) - .035) if False else mx(np.abs(m - 2.76) - .05, np.abs(z - 4.6) - .045))
    out("ae_plinth", g, {"ae_lime": weather(p, d, .1, 5, .01), "ae_gold": go}, 6000, 1.0, .7)


# ----------------------------------------------------------------------------- the great pieces
def gate():
    """The Ascendant Gate: a 15 m arch between piers, an armillary for a keystone, 30 m wide and 27 m high."""
    g = Grid((-16.2, -4.2, -1.6), (16.2, 4.2, 28.2), .155)
    x, y, z = p = g.p
    ax, ay = np.abs(x), np.abs(y)
    q = (ax, ay, z)
    A, sp = 6.0, 9.4
    o = opening(x, z, A, sp)
    cj = courses(x + y, z, 2.1, .9, .06, .05, .025, 6)
    wall = mx(mx(ay - 2.0 + cj, ax - 14.5), mx(-1.5 - z, z - 19.6))
    wall = mx(wall, -o)
    # receding orders of the arch
    for off, dep, w in ((.35, 2.35, .35), (1.05, 2.75, .32), (1.7, 3.05, .26)):
        wall = mn(wall, mx(np.hypot(mx(np.abs(o - off) - w, 0), mx(ay - dep + .1, 0)) - .1, mx(0 * z - 1, .9 - z)))
    sh = BIG
    for c, r in ((6.45, .32), (7.2, .36), (7.95, .4)):
        sh = mn(sh, lathe(q, (c, 2.75 + (c - 6.45) * .25, 0), [(.8, r * 1.6), (1.3, r * 1.4), (1.5, r), (8.5, r * .92), (8.6, r * 1.2), (9.2, r * 1.7), (9.5, r * 1.7)]))
    # pier towers
    pr = mx(mx(np.abs(ax - 11.4) - 2.55, ay - 3.0), z - 21.5) + cj
    nic = mx(opening(ax - 11.4, z - 4.5, 1.35, 6.0), 4.5 - z)
    pr = mx(pr, -mx(nic, 2.35 - ay))
    pr = mn(pr, mx(mx(np.abs(nic - .16) - .15, ay - 3.2), 4.3 - z))
    for c in (9.0, 13.8):
        pr = mn(pr, lathe(q, (c, 3.0, 0), [(.8, .75), (1.4, .62), (17.6, .5), (17.8, .7), (18.6, .95), (19.0, .95)], wave=lambda t, zz: 1 - .05 * np.abs(np.cos(t * 8)) * ((zz > 1.5) & (zz < 17.5))))
    base = mx(mx(np.abs(ax - 11.2) - 4.6, ay - 3.7), z - .9)
    att = mx(mx(ax - 14.9, ay - 2.6), np.abs(z - 20.4) - .9)
    att = mx(att, -mx(mx(np.abs(((x + 100) % 2.4) - 1.2) - .8, np.abs(z - 20.4) - .5), 2.45 - ay))
    cor = mx(mx(ax - 14.7 - .7 * sstep(18.9, 19.6, z), ay - 2.7 - .8 * sstep(18.9, 19.6, z)), np.abs(z - 19.25) - .4)
    cor = U(cor, mx(mx(ax - 15.2, ay - 3.1), np.abs(z - 21.5) - .22))
    top = BIG
    for c in (9.0, 13.8):
        top = mn(top, lathe(q, (c, 1.4, 21.6), [(0, .8), (1.6, .7), (1.8, .95), (2.1, .9), (3.0, .5), (5.2, .05)]))
    key = mx(mx(ax - .9 - .12 * (z - 15), ay - 3.35), np.abs(z - 16.6) - 1.5)
    # broken corner of the attic
    st = U(wall, sh, pr, base, att, cor, top, key)
    br = -(x - 12.2) * .8 - (z - 19.6) * .55 + 2.6 * (fbm(x, y, z, 2.0, 3) - .5)
    st = mx(st, mx(-br - .2, -99) * 1.0)
    c = (0, 0, 20.6)
    go = U(ringset((x, ay * 0 + y, z), (0, 0, 24.6), 2.9, .14), ell(p, (0, 0, 24.6), (.8, .8, .8)), cone(p, (0, 0, 21.4), (0, 0, 28), .14, .08))
    go = U(go, mx(np.abs(np.hypot(x, z - 16.7) - 1.15) - .12, np.abs(ay - 3.4) - .1), mx(star(x, z - 16.7, 1.05, 8), np.abs(ay - 3.4) - .08))
    go = mn(go, mx(mx(np.abs(o - .72) - .06, np.abs(ay - 2.72) - .1), 1 - z))
    go = mn(go, mx(mx(np.abs(z - 18.75) - .09, ay - 2.85), ax - 14.85))
    go = mx(go, mx(-br - .2, -99))
    out("ae_gate", g, {"ae_lime": weather(p, st, .16, 5, .018), "ae_gold": go}, 30000, 2.4, 2.0)


def facade():
    """The Astral Sanctum's front: a 34 m wide temple face cut from the mountain, 27 m high, door 7 m by 11."""
    g = Grid((-17.8, -3.0, -1.2), (17.8, 5.6, 28.6), .165)
    x, y, z = p = g.p
    ax = np.abs(x)
    q = (ax, y, z)
    cj = courses(x, z, 2.2, .95, .06, .05, .025, 6)
    d = mx(mx(ax - 17, y - .4 + cj), z - 24)
    o = opening(x, z, 3.5, 7.4)
    d = mx(d, -mx(o, -9 - y))
    for off, dep in ((.4, 1.3), (1.15, 1.9), (1.8, 2.4)):
        d = mn(d, mx(np.hypot(mx(np.abs(o - off) - .3, 0), mx(y - dep, 0)) - .12, mx(-1 - z, -2 - y)))
    for c in (6.8, 10.2, 13.6, 16.4):
        d = mn(d, lathe(q, (c, 3.0, 0), [(0, 1.15), (.9, 1.1), (1.2, .85), (1.5, .78), (14.6, .68), (14.8, .95), (16.0, 1.3), (16.4, 1.3)], wave=lambda t, zz: 1 - .06 * np.abs(np.cos(t * 8)) * ((zz > 1.6) & (zz < 14.5))))
    d = mn(d, mx(mx(ax - 17.4, y - 4.4), np.abs(z - .1) - .5))
    for c in (8.5, 11.9, 15.0):
        n = mx(opening(ax - c, z - 2.6, .95, 6.6), 2.6 - z)
        d = mx(d, -mx(n, -.7 - y))
    d = mn(d, mx(mx(ax - 17.4 - .5 * sstep(17.4, 18.4, z), y - 4.1 - .7 * sstep(17.4, 18.4, z)), np.abs(z - 17.5) - 1.1))
    ped = z - 25.6 + ax * .42
    d = mn(d, mx(mx(ped, y - 4.0), 18.5 - z))
    d = mx(d, -mx(mx(ped + 1.0, 3.2 - y), 19.2 - z))
    d = mn(d, mx(mx(np.abs(ped + .1) - .35, y - 4.8), 18.4 - z))
    # orbits and the seven thresholds in the pediment
    rr = np.hypot(x, z - 20.7)
    go = mx(U(np.abs(rr - 1.6) - .1, np.abs(rr - 2.4) - .07, star(x, z - 20.7, 1.35, 14, .1)), np.abs(y - 3.3) - .16)
    for i in range(7):
        a = math.radians(-60 + 20 * i)
        go = mn(go, ell(p, (math.sin(a) * 6.6 * 1.25, 3.3, 19.6 + math.cos(a) * 1.9 - .6), (.34, .2, .34)))
    go = U(go, mx(mx(np.abs(z - 16.6) - .1, y - 4.25), ax - 17.45), mx(mx(np.abs(o - .78) - .07, np.abs(y - 1.75) - .12), .4 - z))
    out("ae_facade", g, {"ae_lime": weather(p, d, .16, 5, .018), "ae_gold": go}, 30000, 2.4, 2.0)


def sky_arch(name, a0, a1, seed=3):
    """One of the three broken arches above Orison: a coffered rib of 34 m radius, 60 m tall, sheared at one end."""
    g = Grid((-37.0, -2.8, -4.0), (37.0, 2.8, 39.0), .3)
    x, y, z = p = g.p
    ay = np.abs(y)
    r, t = np.hypot(x, z), np.degrees(np.arctan2(z, x))
    s = np.radians(t) * 34
    bl = ((s + 200) % 3.4) - 1.7
    d = mx(np.abs(r - 34) - 1.55, ay - 1.6) + .12 * (np.abs(bl) > 1.6)
    d = mx(d, -mx(mx(np.abs(r - 34) - .8, np.abs(bl) - 1.1), 1.3 - ay))
    d = mn(d, mx(np.abs(np.abs(r - 34) - 1.65) - .3, ay - 2.0))
    n = 5 * (fbm(x, y, z, 3, seed) - .5)
    end = mx(a0 - t + n * 1.2, t - a1 + n * 1.2)
    d = mx(d, end * .55)
    go = mx(mx(np.abs(np.abs(r - 34) - 1.15) - .1, ay - 1.75), end * .55 + .4)
    out(name, g, {"ae_lime": weather(p, d, .3, seed, .03), "ae_gold": go}, 11000, 4, 3)


def rib():
    """One tine of the arena's broken crown: a 24 m horn of stone and bronze bending inward (+Y)."""
    g = Grid((-2.6, -4.6, -1.2), (2.6, 11.6, 25.0), .13)
    x, y, z = p = g.p
    t = np.clip(z / 24, 0, 1)
    cy = -1.6 * np.sin(t * math.pi * .7) + 11.0 * t ** 2.6
    w, dp = np.interp(t, [0, .5, 1], [1.7, 1.15, .12]), np.interp(t, [0, .5, 1], [2.2, 1.4, .15])
    d = mx(mx(np.abs(x) - w, np.abs(y - cy) - dp), mx(-1.1 - z, z - 24)) * .8 + courses(x + y, z, 1.7, 1.0, .05, .04, .02, 5)
    d = mx(d, -mx(mx(np.abs(x) - w * .45, cy + dp - .35 - y if False else (cy + dp * .72) - y), mx(2.5 - z, z - 17)))
    d = U(d, mx(mx(np.abs(x) - 2.3, np.abs(y) - 2.9), z - .8), mx(mx(np.abs(x) - 2.0, np.abs(y) - 2.6), z - 1.5))
    go = mx(mx(np.abs(np.abs(x) - w - .02) - .1, np.abs(y - cy - dp * .5) - .16), mx(1.5 - z, z - 22.5)) * .8
    for h in (6.0, 11.5, 16.5):
        go = mn(go, mx(mx(np.abs(x) - np.interp(h / 24, [0, .5, 1], [1.7, 1.15, .12]) - .22, np.abs(y - cy) - np.interp(h / 24, [0, .5, 1], [2.2, 1.4, .15]) - .22), np.abs(z - h) - .28) * .8)
    len_ = mx(mx(np.abs(x) - w * .3, np.abs(y - cy - dp * .72) - .1), mx(3 - z, z - 16.4)) * .8
    out("ae_rib", g, {"ae_dark": weather(p, d, .14, 5, .016), "ae_gold": go, "ae_lens": len_}, 9000, 1.5, 1.6)


# ----------------------------------------------------------------------------- Orison's houses
def windows(face, u, z, cols, rows, a, sp, dep=.3):
    """Carve arched windows into a wall face (distance `face`, negative inside). Returns (cutter, glass, trim)."""
    c, gl, tr = BIG, BIG, BIG
    for cz in rows:
        for cu in cols:
            o = mx(opening(u - cu, z - cz, a, sp), cz - z)
            c, gl = mn(c, mx(o, -dep - face)), mn(gl, mx(o + .02, np.abs(face + dep) - .06))
            tr = mn(tr, mx(np.abs(o - .1) - .1, np.abs(face) - .12))
            tr = mn(tr, mx(mx(np.abs(u - cu) - a - .3, np.abs(z - cz + .08) - .1), np.abs(face) - .26))
    return c, gl, tr


def house(name, w, d_, floors, fh, roof, ground="door", ruin=0.0, seed=3, balcony=True):
    """A town house w x d_ metres (half extents), storeys of fh: ivory stone, string courses, arched dark windows."""
    H = floors * fh
    top = H + {"hip": 3.6, "flat": 1.6, "dome": w * 1.1 + 2.4}[roof]
    g = Grid((-w - 1.6, -d_ - 1.2, -2.0), (w + 1.6, d_ + 2.0, top + .3), .105)
    x, y, z = p = g.p
    fx, fy = np.abs(x) - w, np.abs(y) - d_
    cj = courses(x + y * 1.01, z, 1.3, .55, .035, .028, .013, seed)
    st = mx(mx(fx, fy), mx(-1.9 - z, z - H)) + cj
    n = max(2, int(w // 1.7))
    cols = [(-w + 1.0) + (2 * w - 2.0) * i / (n - 1) for i in range(n)]
    m = max(2, int(d_ // 1.7))
    side = [(-d_ + 1.1) + (2 * d_ - 2.2) * i / (m - 1) for i in range(m)]
    rows = [fh * f + 1.2 for f in range(1, floors)]
    gl = BIG
    tr = BIG
    for face, u, cs, rw in ((fy, np.where(y > 0, x, x), cols, rows), (fx, y, side, [1.4] + rows)):
        c, g1, t1 = windows(face, u, z, cs, rw, .48, 1.35)
        st = mx(st, -c)
        gl, tr = mn(gl, g1), mn(tr, t1)
    wd = BIG
    if ground == "shop":
        o = opening(x, z, 2.1, 1.7)
        st = mx(st, -mx(mx(o, -.9 - fy), -y))
        tr = mn(tr, mx(mx(np.abs(o - .16) - .16, np.abs(fy) - .16), mx(-y, -z)))
        wd = mx(mx(mx(o + .03, np.abs(fy + .8) - .08), -y), -z) + .03 * (np.abs(((x + 20) % .34) - .17) > .15)
    else:
        for dx in ((0,) if n % 2 else (-w * .35,)):
            o = mx(opening(x - dx, z, .85, 2.0), -z)
            st = mx(st, -mx(mx(o, -.55 - fy), -y))
            tr = mn(tr, mx(mx(np.abs(o - .16) - .16, np.abs(fy) - .2), -y))
            wd = mn(wd, mx(mx(o + .03, np.abs(fy + .45) - .08), -y) + .025 * (np.abs(((x + 20) % .3) - .15) > .13))
        for cx in cols:
            if min(abs(cx - (0 if n % 2 else -w * .35)), 9) > 1.6:
                c, g1, t1 = windows(fy, x, z, [cx], [1.4], .48, 1.2)
                st = mx(st, -c)
                gl, tr = mn(gl, g1), mn(tr, t1)
    band = BIG
    go = BIG
    for f in range(1, floors + 1):
        last = f == floors
        k = sstep(fh * f - .55, fh * f - .1, z) * (.5 if last else .24)
        band = mn(band, mx(mx(fx, fy) - .1 - k + (.07 * (np.abs(((x + y + 60) % .5) - .25) > .15) * (np.abs(z - fh * f + .42) < .1) if last else 0), np.abs(z - fh * f + .28) - .3))
        go = mn(go, mx(mx(fx, fy) - .14, np.abs(z - fh * f + .64) - .04))
    corner = mx(np.maximum(np.abs(fx + .16), np.abs(fy + .16)) - .34, mx(-1.9 - z, z - H)) + .05 * (np.abs((z % .8) - .4) > .36)
    st = U(st, tr, band, corner, mx(mx(fx, fy) - .22, z - .35))
    if balcony and floors > 1:
        b0 = fh + .02
        slab = mx(mx(np.abs(x) - 1.9, np.abs(y - d_ - .55) - .75), np.abs(z - b0 - .05) - .13)
        br = mx(mx(np.abs(np.abs(x) - 1.4) - .16, y - d_ - .9 + (b0 - z) * .9), mx(d_ - y, np.abs(z - b0 + .5) - .5))
        bal = mx(mx(np.abs(y - d_ - 1.12) - .13, np.abs(z - b0 - .5) - .5), np.abs(x) - 1.85)
        bal = mx(bal, -mx(opening(((x + 40.35) % .74) - .37, z - b0, .2, .55), b0 + .18 - z))
        bal = mn(bal, mx(mx(np.abs(np.abs(x) - 1.8) - .13, mx(d_ - y, y - d_ - 1.2)), np.abs(z - b0 - .5) - .5))
        rail = mx(mx(np.abs(x) - 2.0, np.abs(y - d_ - 1.12) - .2), np.abs(z - b0 - 1.02) - .09)
        st = U(st, slab, br, bal, rail)
        o = mx(opening(x, z - b0, .75, 1.7), b0 + .1 - z)
        st = mx(st, -mx(mx(o, -.35 - fy), -y))
        gl = mn(gl, mx(mx(o + .02, np.abs(fy + .3) - .06), -y))
    la = BIG
    if roof == "flat":
        par = mx(np.abs(mx(fx, fy) + .2) - .18, np.abs(z - H - .5) - .5)
        par = mx(par, -mx(opening((((x + y) + 60) % 1.2) - .6, z - H - .15, .3, .35), H + .15 - z))
        st = U(st, par, mx(np.abs(mx(fx, fy) + .2) - .26, np.abs(z - H - 1.02) - .08), mx(mx(np.abs(fx + .2), np.abs(fy + .2)) - .3, np.abs(z - H - .7) - .75))
    elif roof == "hip":
        rl = mx(z - H - 3.3 * np.clip(1 - mx((np.abs(x) - w + d_ * .55) / (d_ * .55 + .5) if w > d_ else np.abs(x) / (w + .5), np.abs(y) / (d_ + .5)), 0, 1), H - .02 - z) * .72
        rl = mx(rl, mx(fx, fy) - .42) + .05 * (np.abs(((z - H) / .32 % 1) - .5) > .4)
        la = rl
        go = mn(go, mx(mx(np.abs(y) - .09, np.abs(z - H - 3.32) - .09), np.abs(x) - mx(w - d_ * .6, .3)))
    else:
        rr = w * .72
        dr, dg = drum(p, (0, 0), rr, H - .1, H + 2.2, 8, .42, 1.0, True, .25)
        st, gl = U(st, dr, ledge(p, (0, 0), rr, H + 1.95, .4, .3)), mn(gl, dg)
        la, ri = dome(p, (0, 0, H + 2.3), rr + .05, .95, 12)
        go = U(go, ri, finial(p, (0, 0, H + 2.2 + rr * .95), .5))
    parts = {"ae_lime": st, "ae_glass": gl, "ae_wood": wd, "ae_gold": go}
    if roof != "flat":
        parts["ae_lapis"] = la
    if ruin:
        k = z - H * ruin - .55 * x - .3 * y - H * .5 * (fbm(x, y, z, 2.4, seed) - .5)
        core = mx(mx(fx + .75, fy + .75), .2 - z)
        parts = {m: mx(mx(d, k), -core if m == "ae_lime" else -99) for m, d in parts.items() if m != "ae_lapis"}
    parts["ae_lime"] = weather(p, parts["ae_lime"], .1, seed + 4, .012)
    out(name, g, {m: d for m, d in parts.items() if np.any(d < 0)}, 15000, 1.6, 1.1)


# ----------------------------------------------------------------------------- the suspended works
def island(name, r, depth, seed):
    """A sheared piece of the escarpment, turned upside down by its own weight: flat paved top at z = 0."""
    g = Grid((-r - 2.5, -r - 2.5, -depth - 1.5), (r + 2.5, r + 2.5, .6), .3)
    x, y, z = p = g.p
    a, q = np.arctan2(y, x), np.hypot(x, y)
    lob = r * (.88 + .16 * np.cos(a * 3 + seed) + .1 * np.cos(a * 5 + seed * 2.1))
    t = np.clip(-z / depth, 0, 1)
    rad = lob * (1 - t ** 1.25) ** .8 * (1 + .12 * np.sin(z * .8 + a * 2)) + .3
    d = mx((q - rad) * .62, mx(z + 1.0, -depth - z))
    d = rockify(p, d, .9, 5.5, seed, 1.1)
    # remains of the paved court it carried away with it
    kerb = mx(mx(q - r * .9, z), -1.35 - z) + courses(a * r, z, 1.9, .7, .05, .05, .03, seed)
    foot = mx(mx(np.abs(q - r * .72) - .5, z + .6), -4.4 - z) + courses(a * r, z, 1.9, .8, .05, .05, .03, seed + 1)
    out(name, g, {"ae_rock": d, "ae_lime": weather(p, U(kerb, foot), .2, seed, .02)}, 12000, .1, 2.5)


def anchor():
    """Tether anchor: a bronze shackle and capstan sunk in a stone block, 5 m."""
    g = Grid((-2.6, -2.6, -2.0), (2.6, 2.6, 4.6), .07)
    x, y, z = p = g.p
    m = mx(np.abs(x), np.abs(y))
    st = mx(m - np.interp(z, [-2, 0, 1.6], [2.4, 2.2, 1.75]), z - 1.6) + courses(x + y, z, 1.5, .8, .05, .035, .02, 4)
    st = U(st, box(p, (0, 0, 1.6), (1.95, 1.95, .18), .04))
    br = U(lathe(p, (0, 0, 1.7), [(0, 1.3), (.25, 1.3), (.35, .8), (.9, .7), (1.0, .95), (1.2, .95)]), torus(p, (0, 0, 3.3), .95, .24, 1))
    u, v, q = spoke(x, y, 8)
    br = mn(br, box((u, v, z), (1.05, 0, 2.05), (.16, .12, .2), .03))
    out("ae_anchor", g, {"ae_lime": weather(p, st, .1, 4, .012), "ae_bronze": br, "ae_gold": torus(p, (0, 0, 2.75), .98, .07)}, 5200, .8, .6)


def link():
    """One chain link, 1.6 m along Z."""
    g = Grid((-.55, -.2, -.95), (.55, .2, .95), .04)
    x, y, z = p = g.p
    s = np.hypot(mx(np.abs(z) - .42, 0), x)
    d = np.hypot(s - .36, y) - .14
    out("ae_link", g, {"ae_bronze": d}, 420, .1, .3)


def winch():
    """A hand winch: spoked bronze wheel on a stone and bronze frame, 2.4 m. The wheel is ae_winch_wheel."""
    g = Grid((-1.3, -1.0, -.02), (1.3, 1.0, 1.75), .035)
    x, y, z = p = g.p
    st = U(box(p, (0, 0, .16), (1.15, .85, .17), .03), box((np.abs(x), y, z), (.88, 0, .75), (.17, .42, .6), .03))
    br = U(hcyl(p, (0, 0, 1.15), .34, 1.5, 0), hcyl(p, (0, 0, 1.15), .12, 2.3, 0), box((np.abs(x), y, z), (.88, 0, 1.42), (.22, .5, .09), .02))
    br = br + .02 * (np.abs(((x + 10) % .14) - .07) < .02)
    out("ae_winch", g, {"ae_dark": weather(p, st, .05, 3, .006), "ae_bronze": br}, 2600, .3, .3)
    clear()
    g = Grid((-.2, -1.15, -1.15), (.2, 1.15, 1.15), .032)
    x, y, z = p = g.p
    u, v, q = spoke(y, z, 6)
    d = U(torus(p, (0, 0, 0), .92, .07, 0), mx(np.hypot(x, v) - .05, u - .92), hcyl(p, (0, 0, 0), .2, .34, 0), mx(np.hypot(x, v) - .055, np.abs(u - 1.02) - .1))
    out("ae_winch_wheel", g, {"ae_bronze": d, "ae_gold": hcyl(p, (0, 0, 0), .13, .4, 0)}, 2000, .1, .3)


def cage():
    """Lift cage: 4.4 m square bronze-framed platform with four posts and a gimbal crown."""
    g = Grid((-2.4, -2.4, -.35), (2.4, 2.4, 5.9), .05)
    x, y, z = p = g.p
    ax, ay = np.abs(x), np.abs(y)
    m = mx(ax, ay)
    br = U(mx(np.abs(m - 2.1) - .12, np.abs(z + .1) - .2), mx(np.hypot(ax - 2.05, ay - 2.05) - .11, np.abs(z - 2.1) - 2.1))
    q = np.hypot(x, y)
    br = U(br, mx(np.abs(m - 2.05) - .08, np.abs(z - 4.2) - .1), cone((ax, ay, z), (2.0, 2.0, 4.2), (.25, .25, 5.3), .08, .08), torus(p, (0, 0, 5.4), .34, .1, 1))
    br = mn(br, mx(mx(np.abs(ay - 2.05) - .05, np.abs(z - 1.0) - .05), ax - 2.0) if False else mx(mx(np.abs(ax - 2.05) - .05, np.abs(z - 1.05) - .06), ay - 2.0))
    fl = mx(m - 2.05, np.abs(z + .1) - .1) + .02 * (np.abs(q - 1.3) < .05) + .02 * (np.abs(q - .7) < .04)
    go = U(mx(np.abs(q - 1.0) - .07, np.abs(z - .005) - .02), mx(star(x, y, .95, 8), np.abs(z - .005) - .02), ringset(p, (0, 0, 4.9), .5, .035))
    out("ae_cage", g, {"ae_bronze": U(br, fl), "ae_gold": go}, 4200, .1, .4)


def sheave():
    g = Grid((-.4, -1.8, -1.8), (.4, 1.8, 1.8), .05)
    x, y, z = p = g.p
    u, v, q = spoke(y, z, 8)
    d = mx(np.abs(q - 1.5) - .2 + .12 * (np.abs(x) < .1) * (q > 1.55), np.abs(x) - .2)
    d = U(d, mx(np.abs(v) - .1, mx(np.abs(x) - .1, u - 1.5)), hcyl(p, (0, 0, 0), .34, .7, 0))
    out("ae_sheave", g, {"ae_bronze": d, "ae_gold": mx(np.abs(q - 1.22) - .05, np.abs(x) - .24)}, 2600, .1, .4)


def headframe():
    """The lift head over the Silverspine shaft: four raking stone legs, a bronze crown wheel, one leg cracked."""
    g = Grid((-6.2, -6.2, -1.2), (6.2, 6.2, 15.6), .11)
    x, y, z = p = g.p
    ax, ay = np.abs(x), np.abs(y)
    c = np.interp(z, [0, 12], [4.6, 2.3])
    leg = mx(mx(np.abs(ax - c) - .75, np.abs(ay - c) - .75), mx(-1.1 - z, z - 12)) * .95 + courses(x + y, z, 1.4, .8, .05, .035, .02, 6)
    st = U(leg, mx(mx(mx(ax, ay) - 3.5, 1.7 - mx(ax, ay)), np.abs(z - 12.3) - .6), mx(np.abs(mx(ax, ay) - 4.9) - .9, z - .25))
    st = mn(st, mx(mx(np.abs(mx(ax, ay) - np.interp(z, [0, 12], [4.6, 2.3])) - .35, np.abs(z - 6.6) - .4), mx(ax, ay) - 4.6))
    st = mx(st, -(ell(p, (4.0, 4.0, 5.2), (1.5, 1.5, 1.0)) + .5 * noise(x, y, z, .6, 3)))
    q = np.hypot(y, z - 14.0)
    u, v, _ = spoke(y, z - 14.0, 8)
    br = U(mx(np.abs(q - 1.35) - .16, np.abs(np.abs(x) - .5) - .16), mx(mx(np.abs(v) - .09, u - 1.35), np.abs(np.abs(x) - .5) - .1), hcyl(p, (0, 0, 14.0), .28, 4.6, 0), box((ax, y, z), (2.2, 0, 13.4), (.3, .6, .9), .05))
    out("ae_headframe", g, {"ae_dark": weather(p, st, .14, 4, .014), "ae_bronze": br, "ae_gold": mx(np.abs(q - 1.6) - .06, np.abs(np.abs(x) - .5) - .2)}, 11000, 1.4, 1.2)


# ----------------------------------------------------------------------------- water
def aqueduct(name, broken=False):
    """One 14 m bay of the Crown Aqueduct: two tiers of arches; the channel floor is z = 0, piers run to -30."""
    g = Grid((-7.15, -2.9, -30.0), (7.15, 2.9, 2.0), .16)
    x, y, z = p = g.p
    ax, ay = np.abs(x), np.abs(y)
    th = np.interp(z, [-30, 0], [2.5, 1.85])
    cj = courses(x + y, z, 1.8, .85, .06, .05, .025, 5)
    d = mx(ay - th + cj, mx(z + .02, ax - 7))
    o1 = np.where(z > -7.6, np.hypot(ax, z + 7.6) - 5.3, ax - 5.3)                     # upper arch
    o1 = mx(o1, -13.0 - z)
    o2 = np.where(z > -20.4, np.hypot(ax, z + 20.4) - 4.9, ax - 4.9)
    d = mx(mx(d, -o1), -o2)
    d = U(d, mx(mx(np.abs(o1 - .35) - .35, ay - th - .15), mx(ax - 7, -13.0 - z)), mx(mx(np.abs(o2 - .35) - .35, ay - th - .15), ax - 7))
    for h in (-.7, -13.6):
        d = mn(d, mx(mx(np.abs(z - h) - .3, ay - th - .45), ax - 7))
    ch = mx(mx(np.abs(ay - 1.7) - .32, np.abs(z - .55) - .75), ax - 7)
    d = U(d, ch, mx(mx(np.abs(ay - 1.7) - .42, np.abs(z - 1.3) - .12), ax - 7))
    for h in (-7.6,):
        d = mn(d, lathe((ax - 7, ay, z), (0, 2.0, -13), [(0, .8), (.6, .7), (.8, .5), (10.5, .45), (10.8, .7), (11.8, .8)]))
    d = mx(d, ax - 7)
    go = mx(np.abs(np.hypot(ax - 7, z + 4.6) - .7) - .1, np.abs(ay - th) - .16)
    parts = {"ae_lime": d, "ae_gold": mx(go, ax - 7)}
    if broken:
        k = x - 1.0 + .3 * (z + 8) - 6 * (fbm(x, y, z, 3.0, 5) - .5)
        parts = {m: mx(v, k) for m, v in parts.items()}
    parts["ae_lime"] = weather(p, parts["ae_lime"], .2, 6, .02)
    out(name, g, parts, 11000, 1.0, 1.6)


def sluice():
    """A sluice frame 4 m wide with a rack and hand wheel above; its gate leaf is ae_sluice_leaf."""
    g = Grid((-2.5, -.9, -1.6), (2.5, .9, 4.6), .05)
    x, y, z = p = g.p
    ax = np.abs(x)
    st = U(box((ax, y, z), (1.95, 0, .6), (.4, .7, 2.1), .04), box(p, (0, 0, 2.9), (2.4, .75, .28), .04), box((ax, y, z), (1.95, 0, -1.3), (.55, .85, .25), .04))
    st = mx(st, -mx(mx(ax - 1.75, np.abs(y) - .16), z - 2.4))
    br = U(box((ax, y, z), (.7, 0, 3.7), (.12, .3, .6), .02), hcyl(p, (0, 0, 3.8), .16, 1.7, 0), box(p, (0, 0, 3.5), (.1, .1, 1.0), .02))
    br = br + .03 * ((np.abs(((z + 9) % .2) - .1) < .04) & (ax < .12))
    out("ae_sluice", g, {"ae_lime": weather(p, st, .07, 4, .008), "ae_bronze": br}, 4200, .8, .4)
    clear()
    g = Grid((-1.8, -.2, -.05), (1.8, .2, 2.65), .035)
    x, y, z = p = g.p
    d = mx(mx(np.abs(x) - 1.7, np.abs(y) - .1), np.abs(z - 1.3) - 1.28)
    d = U(d, mx(mx(np.abs((np.abs(x) % 1.1) - .1) - .08, np.abs(y) - .15), np.abs(z - 1.3) - 1.25), mx(mx(np.abs(((z + .02) % .82) - .1) - .08, np.abs(y) - .15), np.abs(x) - 1.68))
    r = np.hypot(x, z - 1.35)
    out("ae_sluice_leaf", g, {"ae_bronze": mx(d, -(r - .5)), "ae_gold": U(mx(np.abs(r - .52) - .07, np.abs(y) - .17), mx(star(x, z - 1.35, .48, 8, .16), np.abs(y) - .14))}, 2600, .4, .3)


def fountain():
    """Orison's dry fountain: a 7 m basin round a stem of three shells."""
    g = Grid((-3.8, -3.8, -.3), (3.8, 3.8, 4.6), .06)
    x, y, z = p = g.p
    u, v, q = spoke(x, y, 8)
    oc = mx(u, q * .94)
    st = U(mx(np.abs(oc - 3.3) - .28, np.abs(z - .3) - .55), mx(np.abs(oc - 3.3) - .4, np.abs(z - .85) - .1), mx(oc - 3.3, z - .05))
    st = U(st, lathe(p, (0, 0, 0), [(0, .9), (.5, .8), (.7, .4), (1.6, .34), (2.0, 1.75), (2.12, 1.8), (2.16, .3), (3.0, .24), (3.3, 1.0), (3.4, 1.02), (3.44, .2), (3.9, .16)], wave=lambda t, zz: 1 + .05 * np.cos(t * 12) * (zz > 1.6)))
    out("ae_fountain", g, {"ae_lime": weather(p, st, .07, 3, .008), "ae_gold": U(ringset(p, (0, 0, 4.1), .4, .04), ell(p, (0, 0, 4.1), (.14, .14, .14)))}, 7000, .5, .5)


# ----------------------------------------------------------------------------- instruments
def rings():
    """The three great rings (bands with cut degree marks), 6 m, 5.2 m and 4.4 m radius, lying flat."""
    for i, (r0, w) in enumerate(((6.0, .42), (5.2, .36), (4.4, .3))):
        clear()
        e = r0 + .6
        g = Grid((-e, -e, -.55), (e, e, .55), .062)
        x, y, z = p = g.p
        q, a = np.hypot(x, y), np.arctan2(y, x)
        d = mx(np.abs(q - r0) - .16, np.abs(z) - w)
        d = mx(d, -mx(np.abs(z) - w * .62, r0 + .1 - q))
        n = 72
        s = TAU / n
        k = np.floor(a / s + .5)
        t = np.abs(a - k * s) * r0
        lg = np.abs(k % 6) < .5
        go = mx(mx(t - np.where(lg, .055, .025), np.abs(z) - np.where(lg, w * .55, w * .3)), np.abs(q - r0 - .1) - .07)
        go = U(go, mx(np.abs(np.abs(z) - w) - .05, np.abs(q - r0) - .2))
        for j in range(3):
            b = TAU * j / 3 + i
            go = mn(go, ell(p, (math.cos(b) * r0, math.sin(b) * r0, 0), (.42, .42, .42)))
        out("ae_ring_%d" % i, g, {"ae_bronze": d, "ae_gold": go}, 9000, .1, .5)


def core():
    """What the rings turn round: a dark-glass sphere caged in gold, on a tall fluted spindle (origin at the sphere)."""
    g = Grid((-2.0, -2.0, -9.0), (2.0, 2.0, 3.4), .06)
    x, y, z = p = g.p
    q = np.sqrt(x * x + y * y + z * z)
    a = np.arctan2(y, x)
    st = lathe(p, (0, 0, -9), [(0, 1.9), (.4, 1.9), (.5, 1.5), (1.2, 1.35), (1.4, .8), (6.2, .5), (6.4, .8), (6.9, .85), (7.1, .5)], wave=lambda t, zz: 1 - .05 * np.abs(np.cos(t * 7)) * ((zz > 1.5) & (zz < 6.1)))
    go = U(torus(p, (0, 0, 0), 1.62, .09), torus(p, (0, 0, 0), 1.62, .07, 0), torus(p, (0, 0, 0), 1.62, .07, 1), lathe(p, (0, 0, -1.95), [(0, .35), (.2, .7), (.5, .3), (.6, .3)]), lathe(p, (0, 0, 1.5), [(0, .4), (.3, .2), (.6, .3), (1.7, .03)]), torus(p, (0, 0, -7.65), 1.2, .08), torus(p, (0, 0, -2.4), .72, .08))
    out("ae_core", g, {"ae_dark": weather(p, st, .04, 3, .005), "ae_gold": go, "ae_lens": q - 1.35}, 9000, .6, .5)


def lamp():
    """A star lamp: bronze armillary bowl on a panelled pedestal, 2.9 m."""
    g = Grid((-.95, -.95, -.05), (.95, .95, 3.05), .028)
    x, y, z = p = g.p
    m, k = mx(np.abs(x), np.abs(y)), mn(np.abs(x), np.abs(y))
    st = U(box(p, (0, 0, .14), (.62, .62, .16), .02), box(p, (0, 0, .75), (.45, .45, .52), .02), box(p, (0, 0, 1.3), (.58, .58, .1), .025))
    st = mx(st, -mx(mx(k - .28, np.abs(z - .75) - .36), .41 - m))
    go = U(lathe(p, (0, 0, 1.38), [(0, .3), (.08, .32), (.16, .1), (.3, .1), (.42, .5), (.56, .62), (.6, .62), (.62, .5)]), ringset(p, (0, 0, 2.2), .72, .042), mx(star(np.where(np.abs(x) > np.abs(y), y, x), z - .75, .26, 8), np.abs(m - .42) - .03))
    out("ae_lamp", g, {"ae_lime": weather(p, st, .04, 3, .005), "ae_gold": go, "ae_glow": ell(p, (0, 0, 2.2), (.2, .2, .26))}, 7200, .3, .3)


def instruments():
    """Telescope, meridian quadrant, star table, celestial globe, and the observatory's sighting dial."""
    def scope():
        g = Grid((-1.5, -2.9, -.03), (1.5, 2.9, 4.4), .05)
        p = g.p
        q = R(p, (0, 0, 2.7), .5, 0)
        tb = mx(np.hypot(q[0], q[2]) - np.interp(q[1], [-2.6, -1.0, -.95, 2.4], [.2, .2, .28, .36]), np.abs(q[1]) - 2.5)
        go = BIG
        for c in (-2.4, -1.0, .6, 2.35):
            go = mn(go, mx(np.abs(np.hypot(q[0], q[2]) - np.interp(c, [-2.6, 2.4], [.24, .37])) - .06, np.abs(q[1] - c) - .09))
        st = U(lathe(p, (0, 0, 0), [(0, .95), (.15, .95), (.22, .6), (.4, .28), (1.7, .2), (1.9, .34), (2.0, .34)]), box((np.abs(p[0]), p[1], p[2]), (.5, 0, 2.4), (.07, .22, .6), .02))
        out("ae_scope", g, {"ae_bronze": U(tb, st), "ae_gold": go, "ae_lens": mx(np.hypot(q[0], q[2]) - .3, np.abs(q[1] - 2.52) - .03)}, 4600, .1, .4)

    def quadrant():
        g = Grid((-2.2, -.6, -.03), (2.2, .6, 4.6), .045)
        x, y, z = p = g.p
        r = np.hypot(x + 1.6, z - .9)
        th = np.degrees(np.arctan2(z - .9, x + 1.6))
        w = mx(0 - th, th - 90) * .05
        d = U(mx(mx(np.abs(r - 3.3) - .16, np.abs(y) - .1), w), mx(mx(np.abs(x + 1.6) - .1, np.abs(z - 2.5) - 1.75), np.abs(y) - .09), mx(mx(np.abs(z - .9) - .1, np.abs(x) - 1.75), np.abs(y) - .09))
        go = mx(mx(np.abs(((th + 180) % 7.5) - 3.75) * .055 - .02, np.abs(r - 3.12) - .14), np.abs(y) - .14)
        go = mn(mx(go, w), cone(p, (-1.6, .16, .9), (.55, .16, 3.4), .05, .04))
        out("ae_quadrant", g, {"ae_bronze": d, "ae_gold": go, "ae_lime": weather(p, U(box(p, (0, 0, .3), (1.9, .5, .3), .03), box(p, (0, 0, .7), (1.5, .3, .18), .03)), .05, 3, .006)}, 4200, .3, .4)

    def table():
        g = Grid((-1.75, -1.75, -.03), (1.75, 1.75, 1.3), .04)
        x, y, z = p = g.p
        q = np.hypot(x, y)
        u, v, _ = spoke(x, y, 4, TAU / 8)
        st = U(mx(q - 1.6, np.abs(z - .95) - .1), mx(q - 1.45, np.abs(z - .8) - .08), lathe(p, (0, 0, 0), [(0, .8), (.15, .8), (.25, .45), (.6, .35), (.8, .7)]), cone((u, v, z), (1.1, 0, .05), (.9, 0, .8), .1, .08))
        go = U(mx(np.abs(q - 1.5) - .04, np.abs(z - 1.05) - .03), mx(np.abs(q - 1.0) - .02, np.abs(z - 1.05) - .02), mx(star(x, y, .6, 8, .1), np.abs(z - 1.05) - .02))
        out("ae_star_table", g, {"ae_dark": st, "ae_gold": go}, 3400, .2, .3)

    def globe():
        g = Grid((-1.2, -1.2, -.03), (1.2, 1.2, 2.7), .04)
        p = g.p
        q = R(p, (0, 0, 1.6), .4, 1)
        out("ae_globe", g, {"ae_lapis": np.sqrt(q[0] ** 2 + q[1] ** 2 + q[2] ** 2) - .8, "ae_gold": U(torus(q, (0, 0, 0), .81, .05), torus(q, (0, 0, 0), .81, .05, 0), torus(p, (0, 0, 1.6), 1.02, .07), torus(q, (0, 0, 0), .97, .06, 1)),
                              "ae_wood": U(lathe(p, (0, 0, 0), [(0, .6), (.1, .6), (.2, .2), (.55, .14), (.7, .3)]), *[cone(p, (math.cos(a) * .98, math.sin(a) * .98, 1.55), (math.cos(a) * .45, math.sin(a) * .45, .1), .05, .06) for a in (0, 1.57, 3.14, 4.71)])}, 3400, .1, .3)

    def dial():
        g = Grid((-1.3, -1.3, -.03), (1.3, 1.3, 1.6), .036)
        x, y, z = p = g.p
        q, a = np.hypot(x, y), np.arctan2(y, x)
        st = U(lathe(p, (0, 0, 0), [(0, 1.1), (.2, 1.1), (.3, .75), (.5, .55), (1.0, .5), (1.2, .85), (1.3, .95)]), mx(q - 1.12, np.abs(z - 1.36) - .08))
        s = TAU / 24
        k = np.floor(a / s + .5)
        go = mx(mx(np.abs(a - k * s) * q - .02, np.abs(q - .98) - np.where(np.abs(k % 6) < .5, .1, .05)), np.abs(z - 1.44) - .03)
        out("ae_dial", g, {"ae_dark": weather(p, st, .04, 3, .004), "ae_gold": U(go, torus(p, (0, 0, 1.44), 1.1, .035))}, 3400, .3, .3)
        clear()
        g = Grid((-.75, -1.3, -.05), (.75, 1.3, 1.9), .036)     # the sighting arm: points along +Y
        x, y, z = p = g.p
        arc = mx(mx(np.abs(np.hypot(y, z) - 1.05) - .06, np.abs(x) - .1), .02 - z)
        tb = mx(np.hypot(x, z - 1.18) - .15, np.abs(y) - 1.15)
        go = U(mx(np.abs(np.hypot(x, z - 1.18) - .17) - .05, np.abs(np.abs(y) - 1.0) - .06), torus(p, (0, 1.2, 1.18), .24, .045, 1), hcyl(p, (0, 0, .1), .22, .24, 2))
        out("ae_dial_arm", g, {"ae_bronze": U(arc, tb, cone(p, (0, 0, .1), (0, 0, 1.1), .08, .07)), "ae_gold": go, "ae_lens": ell(p, (0, 1.2, 1.18), (.19, .05, .19))}, 2600, .1, .3)
    for f in (scope, quadrant, table, globe, dial):
        clear()
        f()


def door():
    """One leaf of the Sanctum's doors, 3.5 x 11 m (hinge at x = 0), half of a great ring lock on its face."""
    g = Grid((-.1, -.6, -.05), (3.65, .75, 11.1), .06)
    x, y, z = p = g.p
    H = 7.4 + np.sqrt(np.clip(3.5 ** 2 - (3.5 - x) ** 2, 0, None))
    d = mx(mx(np.abs(x - 1.75) - 1.72, np.abs(y) - .25), mx(-z, (z - H + .06) * .7))
    pan = mx(mx(np.abs(x - 1.75) - 1.3, np.abs(((z + .4) % 2.9) - 1.45) - 1.15), z - H + .5)
    d = mx(d, -mx(pan, .17 - np.abs(y)))
    r = np.hypot(x - 3.5, z - 5.2)
    d = mn(d, mx(mx(r - 2.6, np.abs(y) - .34), x - 3.48))
    go = U(mx(np.abs(r - 2.5) - .1, np.abs(y) - .42), mx(np.abs(r - 1.5) - .08, np.abs(y) - .42), mx(star(x - 3.5, z - 5.2, 2.2, 14, .09), np.abs(y) - .39), mx(np.abs(x - 1.75) - 1.6, mx(np.abs(((z + .4) % 2.9)) - .06, np.abs(y) - .3)))
    go = mx(mx(go, x - 3.48), (z - H + .1) * .7)
    go = U(go, mx(mx(np.abs(x - .12) - .1, np.abs(y) - .3), (z - H + .3)))
    out("ae_door", g, {"ae_bronze": d, "ae_gold": mx(go, -z)}, 6000, .8, .5)


# ----------------------------------------------------------------------------- town things
def town():
    def bench():
        g = Grid((-1.1, -.35, -.02), (1.1, .35, .62), .025)
        x, y, z = p = g.p
        out("ae_bench", g, {"ae_lime": weather(p, U(box(p, (0, 0, .5), (1.05, .3, .07), .03), box((np.abs(x), y, z), (.75, 0, .22), (.12 + .05 * np.abs(z - .25), .24, .24), .03)), .05, 3, .005)}, 900, .2, .2)

    def urn():
        g = Grid((-.6, -.6, -.02), (.6, .6, 1.5), .03)
        p = g.p
        out("ae_urn", g, {"ae_lime": weather(p, lathe(p, (0, 0, 0), [(0, .34), (.12, .34), (.2, .14), (.34, .14), (.7, .46), (1.0, .5), (1.15, .38), (1.25, .52), (1.35, .52)], wave=lambda t, z: 1 + .03 * np.cos(t * 12) * ((z > .4) & (z < 1.0))), .05, 3, .005), "ae_gold": torus(p, (0, 0, 1.02), .5, .025)}, 1400, .2, .2)

    def stall():
        g = Grid((-2.3, -1.6, -.02), (2.3, 1.9, 3.3), .05)
        x, y, z = p = g.p
        ax = np.abs(x)
        wd = U(mx(np.maximum(np.abs(ax - 1.95), np.abs(y - 1.3)) - .08, z - 2.3), mx(np.maximum(np.abs(ax - 1.95), np.abs(y + 1.3)) - .08, z - 2.95), box(p, (0, .9, .95), (1.9, .45, .06), .015), box(p, (0, 1.25, .5), (1.85, .05, .45), .01) + .015 * (np.abs(((x + 10) % .3) - .15) > .13),
               box(p, (0, 1.3, 2.3), (2.05, .07, .07), .01), box(p, (0, -1.3, 2.95), (2.05, .07, .07), .01), box((x, y, z), (.9, .9, 1.2), (.35, .3, .2), .02))
        h = 2.95 - (y + 1.3) * .25 - .12 * np.sin(np.clip((ax % 1.95) / 1.95, 0, 1) * math.pi) - .1 * noise(x, y, z, .6, 3)
        cl = mx(mx(np.abs(z - h - .07) - .045, ax - 2.15), np.abs(y - .1) - 1.65)
        cl = mx(cl, -(np.hypot(x - 1.1, y - 1.0) - .35 + .2 * noise(x, y, z, .3, 2)))
        out("ae_stall", g, {"ae_wood": wd, "ae_cloth": cl}, 3600, .2, .4)

    def crane():
        """A gimbal reused as a hoist."""
        g = Grid((-.9, -.9, -.02), (.9, 4.4, 6.4), .055)
        x, y, z = p = g.p
        br = U(mx(np.hypot(x, y) - np.interp(z, [0, 6], [.24, .16]), z - 5.6), cone(p, (0, 0, 5.4), (0, 4.0, 5.9), .13, .09), cone(p, (0, 0, 3.6), (0, 2.4, 5.6), .08, .08), lathe(p, (0, 0, 0), [(0, .75), (.2, .75), (.3, .4), (.5, .3)]), cone(p, (0, 3.95, 5.8), (0, 3.95, 3.4), .03, .03))
        out("ae_crane", g, {"ae_bronze": U(br, torus(p, (0, 3.95, 3.2), .2, .06, 0)), "ae_gold": U(torus(p, (0, 0, 5.75), .55, .06, 1), torus(p, (0, 0, 5.75), .5, .05, 0))}, 2600, .3, .4)

    def frags():
        for nm, f in (("ae_frag_a", lambda p: mx(mx(np.abs(p[0]) - 1.5, np.abs(p[1]) - .5 - .3 * sstep(.2, .8, p[2])), np.abs(p[2] - .5) - .5)),
                      ("ae_frag_b", lambda p: mx(np.hypot(p[1], p[2] - .5) - .55 + .04 * np.abs(np.cos(np.arctan2(p[1], p[2] - .5) * 9)), np.abs(p[0]) - 1.0)),
                      ("ae_frag_c", lambda p: mx(mx(np.abs(np.hypot(p[0], p[2] + 1.6) - 2.6) - .42, np.abs(p[1]) - .55), .1 - p[2]))):
            clear()
            g = Grid((-2.3, -1.1, -.35), (2.3, 1.1, 1.7), .05)
            x, y, z = p = g.p
            d = f(R(p, (0, 0, 0), .12, 1))
            k = np.abs(x) - 1.35 + .9 * (fbm(x, y, z, .7, 5) - .5) + .4 * z
            out(nm, g, {"ae_lime": weather(p, mx(d, k), .2, 6, .014)}, 1500, .4, .4)
    for f in (bench, urn, stall, crane, frags):
        clear()
        f()


def cliff(name, size, seed, bed):
    """A face of bedded limestone to stand against steep ground."""
    sx, sy, sz = size
    g = Grid((-sx - 1.5, -sy - 1.5, -.5), (sx + 1.5, sy + 1.5, sz + 1.5), max(sx, sz * .5) / 42)
    x, y, z = p = g.p
    lean = y + z * .1
    d = mx(mx(np.abs(x) - sx * (1 - .25 * (z / sz) ** 2), np.abs(lean) - sy * (1 - .3 * z / sz)), z - sz * (.8 + .3 * noise(x, y * 0, z * 0, sx * .6, seed)))
    # upright joints split the face into buttresses
    j = np.abs(((x + 1.1 * noise(x, y, z, 4, seed)) / (sx * .52) + 50) % 1 - .5)
    d = d + .9 * sstep(.42, .5, j) * sstep(-sy, sy, y)
    d = rockify(p, d * .8, sx * .075, sx * .5, seed, bed)
    out(name, g, {"ae_rock": d}, 7000, 1.5, 2.0)


def great_dome():
    """The Observatory's outer dome (origin at its springing): 20.6 m radius, ribbed, an oculus at the crown."""
    g = Grid((-22, -22, -.6), (22, 22, 21.5), .3)
    x, y, z = p = g.p
    dm, ri = dome(p, (0, 0, 0), 20.4, .9, 20)
    zz = z / .9
    q = np.sqrt(x * x + y * y + zz * zz)
    hole = np.hypot(x, y) - 3.6
    dm = mx(mx(dm, -(q - 19.7) * .9), -hole)
    ri = mx(ri, -(hole - .1))
    rim = mx(mx(np.abs(hole - .4) - .55, np.abs(z - 18.2) - .7), -9 + 0 * z)
    base = mx(mx(np.abs(np.hypot(x, y) - 20.6) - .8, np.abs(z - .1) - .6), -9 + 0 * z)
    out("ae_great_dome", g, {"ae_lapis": dm, "ae_gold": U(ri, rim), "ae_lime": base}, 16000, 1, 2)


def span():
    """One section of the Suspended Bridge, 10.6 m along X, 4.6 m wide, deck top z = 0: bronze trusses, stone slabs."""
    g = Grid((-5.45, -2.6, -2.3), (5.45, 2.6, 1.35), .06)
    x, y, z = p = g.p
    ax, ay = np.abs(x), np.abs(y)
    d = mx(mx(ax - 5.3, ay - 2.1), np.abs(z + .13) - .13) + .035 * (np.abs(((x + 53) % 1.32) - .66) > .63) + .035 * (np.abs(y - .4 * np.sin(np.floor((x + 53) / 1.32) * 2.1)) < .03)
    u = ((x + 53) % 2.65) - 1.325
    br = mx(mx(np.abs(ay - 2.2) - .13, np.abs(z + .3) - .2), ax - 5.32)
    br = mn(br, mx(mx(np.abs(ay - 1.8) - .1, np.abs(z + 1.75 + .35 * np.cos(x / 5.3 * 1.5)) - .1), ax - 5.2))
    br = mn(br, mx(mx(np.abs(np.abs(u) * 1.1 - (z + 1.95)) * .7 - .08, np.abs(ay - 1.8) - .08), mx(ax - 5.2, np.abs(z + 1.1) - .9)))
    br = mn(br, mx(mx(np.hypot(((x + 53 + 1.325) % 2.65) - 1.325, z + .5) - .1, ay - 2.2), ax - 5.3))
    for h in (.55, 1.1):
        br = mn(br, mx(np.hypot(ay - 2.2, z - h) - .05, ax - 5.3))
    br = mn(br, mx(mx(np.hypot(u, ay - 2.2) - .055, np.abs(z - .5) - .6), ax - 5.3))
    go = mx(np.sqrt(u ** 2 + (ay - 2.2) ** 2 + (z - 1.18) ** 2) - .12, ax - 5.3)
    for s in (-5.15, 5.15):
        br = mn(br, torus((x - s, ay - 2.2, z), (0, 0, .15), .26, .09, 1))
    out("ae_span", g, {"ae_lime": weather(p, d, .05, 4, .007), "ae_bronze": br, "ae_gold": go}, 7000, .3, .4)


def lever():
    """Hand lever: a bronze quadrant on a stone block, and its arm (pivot at the origin)."""
    g = Grid((-.45, -.5, -.02), (.45, .5, 1.45), .024)
    x, y, z = p = g.p
    st = U(box(p, (0, 0, .12), (.4, .45, .13), .02), box(p, (0, 0, .5), (.26, .32, .4), .03))
    r = np.hypot(y, z - .95)
    br = mx(mx(np.abs(r - .38) - .05, np.abs(np.abs(x) - .12) - .035), .9 - z)
    out("ae_lever", g, {"ae_lime": weather(p, st, .04, 3, .004), "ae_bronze": U(br, hcyl(p, (0, 0, .95), .09, .4, 0), box((np.abs(x), y, z), (.12, 0, .92), (.035, .4, .05), .01))}, 1500, .2, .2)
    clear()
    g = Grid((-.14, -.14, -.12), (.14, .14, 1.0), .018)
    p = g.p
    out("ae_lever_arm", g, {"ae_bronze": U(cone(p, (0, 0, 0), (0, 0, .85), .045, .035), hcyl(p, (0, 0, 0), .08, .14, 0)), "ae_gold": ell(p, (0, 0, .88), (.085, .085, .1))}, 600, .1, .2)


def weights():
    """Ballast: a ringed bronze block, 1 m."""
    g = Grid((-.6, -.6, -.02), (.6, .6, 1.5), .032)
    x, y, z = p = g.p
    m = mx(np.abs(x), np.abs(y))
    d = mx(m - .5 + .06 * sstep(.8, 1.0, z), np.abs(z - .5) - .5) + .03 * (np.abs(z - .5) < .04)
    go = mx(star(np.where(np.abs(x) > np.abs(y), y, x), z - .5, .32, 8), np.abs(m - .5) - .04)
    out("ae_weight", g, {"ae_bronze": U(d, torus(p, (0, 0, 1.15), .22, .055, 1)), "ae_gold": go}, 1500, .2, .2)


def corrupt():
    """Corruption in Aetherion: glassy violet crystal forced up through a cracked ledge of stone."""
    rng = np.random.default_rng(5)
    for nm, n, sc in (("ae_shard_a", 9, 1.0), ("ae_shard_b", 16, 1.7)):
        clear()
        e = 1.5 * sc
        g = Grid((-e, -e, -.25), (e, e, 2.6 * sc), .035 * sc)
        x, y, z = p = g.p
        v = BIG
        for i in range(n):
            a, r = rng.uniform(0, TAU), rng.uniform(0, .75) * sc
            t, L, w = rng.uniform(.1, .5), rng.uniform(.6, 2.3) * sc * (1 - .4 * r / sc), rng.uniform(.09, .2) * sc
            dr = np.array([math.cos(a) * math.sin(t), math.sin(a) * math.sin(t), math.cos(t)])
            q = (x - math.cos(a) * r, y - math.sin(a) * r, z + .15)
            h = q[0] * dr[0] + q[1] * dr[1] + q[2] * dr[2]
            c = tuple(q[k] - h * dr[k] for k in range(3))
            ang = np.arctan2(c[1], c[0] + c[2] * .3)
            hexr = np.sqrt(c[0] ** 2 + c[1] ** 2 + c[2] ** 2) * np.cos(((ang + 9.42) % (TAU / 6)) - TAU / 12)
            v = mn(v, mx(hexr - w * np.clip((L - h) / (L * .3), 0, 1), -h))
        st = ell(p, (0, 0, -.1), (1.15 * sc, 1.05 * sc, .42 * sc)) + .35 * (fbm(x, y, z, .5, 4) - .5)
        out(nm, g, {"ae_rock": st, "ae_violet": v}, 2600 if n < 10 else 4200, .2, .4)


JOBS = {
    "dome": great_dome, "span": span, "lever": lever, "weights": weights, "corrupt": corrupt,
    "tracery": tracery, "column": lambda: column("ae_column"), "column_b": lambda: column("ae_column_b", True),
    "bay_arch": lambda: bay("ae_bay_arch", "arch"), "bay_window": lambda: bay("ae_bay_window", "window"), "bay_blind": lambda: bay("ae_bay_blind", "blind"), "bay_door": lambda: bay("ae_bay_door", "door"),
    "balus": lambda: balus("ae_balus"), "balus_b": lambda: balus("ae_balus_b", True), "tower": lambda: tower("ae_tower"), "tower_b": lambda: tower("ae_tower_b", True), "turret": turret, "rotunda": rotunda,
    "bridge": lambda: bridge("ae_bridge"), "bridge_b": lambda: bridge("ae_bridge_b", True), "pier": pier, "stairs": lambda: stairs("ae_stairs", 9.0, 3.5), "stairs_s": lambda: stairs("ae_stairs_s", 6.5, 4.25, 4.4),
    "statue": lambda: astronomer("ae_statue"), "statue_r": lambda: astronomer("ae_statue_r", 1), "statue_b": lambda: astronomer("ae_statue_b", 2), "head": fallen_head, "bearer": bearer, "plinth": plinth,
    "gate": gate, "facade": facade, "sky_a": lambda: sky_arch("ae_sky_a", -4, 118, 3), "sky_b": lambda: sky_arch("ae_sky_b", 52, 184, 8), "sky_c": lambda: sky_arch("ae_sky_c", -4, 74, 5), "rib": rib,
    "house_a": lambda: house("ae_house_a", 4.6, 3.8, 3, 3.9, "hip"), "house_b": lambda: house("ae_house_b", 5.2, 4.2, 2, 4.2, "flat", "shop", seed=5), "house_c": lambda: house("ae_house_c", 3.8, 3.8, 3, 3.9, "dome", seed=7),
    "house_d": lambda: house("ae_house_d", 6.0, 3.6, 2, 4.0, "hip", seed=9), "house_r": lambda: house("ae_house_r", 4.8, 4.0, 3, 3.9, "flat", ruin=.52, seed=11), "house_s": lambda: house("ae_house_s", 3.4, 3.2, 2, 3.7, "flat", seed=13, balcony=False),
    "island_a": lambda: island("ae_island_a", 13, 22, 3), "island_b": lambda: island("ae_island_b", 11, 26, 8), "island_c": lambda: island("ae_island_c", 7, 13, 14), "anchor": anchor, "link": link, "winch": winch, "cage": cage, "sheave": sheave, "headframe": headframe,
    "aq": lambda: aqueduct("ae_aq"), "aq_b": lambda: aqueduct("ae_aq_b", True), "sluice": sluice, "fountain": fountain, "rings": rings, "core": core, "lamp": lamp, "instruments": instruments, "door": door, "town": town,
    "cliff_a": lambda: cliff("ae_cliff_a", (8, 4.0, 15), 3, 1.0), "cliff_b": lambda: cliff("ae_cliff_b", (11, 5, 10), 12, .8), "cliff_c": lambda: cliff("ae_cliff_c", (5, 4.5, 21), 22, 1.2),
}

if __name__ == "__main__":
    for j in sys.argv[sys.argv.index("--") + 1].split(","):
        clear()
        try:
            JOBS[j]()
        except Exception as e:
            import traceback
            traceback.print_exc()
            print("AE FAIL", j, e)
