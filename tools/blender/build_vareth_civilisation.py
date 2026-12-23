"""Vareth, the civilisation that grew with its forest (2026-12): colossal trees, timber homes on
trunk decks, the monumental ruins of the Grove, the aqueduct bay and dressed wall faces.

  blender -b --factory-startup --python tools/blender/build_vareth_civilisation.py -- <job>[,<job>...]

Original designs, sculpted as distance fields like build_vareth_overhaul.py (same outputs, vk_*).
Front = +Y in Blender = -Z in Godot at yaw 0.
"""
import math
import os
import random
import sys

import bpy
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_vareth_overhaul as vo
import build_courtyard_overhaul as cb
import sculpt as sc
from sculpt import Grid, box, cone, courses, cyl, ell, fbm, lathe, noise, S, sstep, U, weather

M, save, leaf_cap, spline = cb.M, vo.save, vo.leaf_cap, vo.spline
cb.COL.update({"vk_roof": ("#5f6a34", .9, 0), "vk_timber": ("#6a4a30", .8, 0)})


def seg(d, p, a, b, ra, rb, k=.0):
    """Union a round cone into d, touching only the cells near it."""
    return S(d, cone(p, a, b, ra, rb), k) if k > 0 else np.minimum(d, cone(p, a, b, ra, rb))


class Local:
    """Evaluates cones only inside their bounding boxes: big trees need hundreds of them."""

    def __init__(self, g):
        self.g, self.d = g, np.full(g.X.shape, 9.0, np.float32)

    def cone(self, a, b, ra, rb, k=.2):
        g = self.g
        m = max(ra, rb) + k * 1.5 + g.res * 2 + .5
        lo = np.floor((np.minimum(a, b) - m - g.lo) / g.res).astype(int).clip(0)
        hi = (np.ceil((np.maximum(a, b) + m - g.lo) / g.res).astype(int) + 1).clip(0)
        s = tuple(slice(l, h) for l, h in zip(lo, hi))
        q = (g.X[s], g.Y[s], g.Z[s])
        if q[0].size:
            self.d[s] = S(self.d[s], cone(q, a, b, ra, rb), k)


# ------------------------------------------------------------------------------- colossal trees
def colossus(name, seed, H=36.0, R=4.3, gate=False, leaves=True, tris=26000, quiet=None):
    """An ancient trunk of fused strands on spreading roots, boughs high up under flat leaf tiers."""
    rs = random.Random(seed)
    span = 15.0
    g = Grid((-span, -span, -1.6), (span, span, H + 5), .17)
    x, y, z = p = g.p
    L = Local(g)
    # Fused strands: each winds slowly round the trunk and runs out into a root at the foot.
    n = 11
    for i in range(n):
        a0 = math.tau * (i + rs.uniform(-.2, .2)) / n
        tw = .55 + rs.uniform(-.15, .15)
        reach = R * rs.uniform(1.6, 2.4)
        if quiet is not None and math.cos(a0 - quiet) > .55:      # short roots where people gather
            reach = R * 1.3
        pts = []
        for h in (-1.2, .1, 1.3, 3.2, 6.5, 11, 16, 21, 26, H * .86):
            f = max(0, h) / H
            rr = R * (.72 - .34 * f)
            if h < 3.2:
                rr += (reach - rr) * (1 - (h + 1.2) / 4.4) ** 1.7
            a = a0 + tw * f * 3 + (.18 * math.sin(i * 2.1) if h < 2 else 0)
            w = R * (.46 - .2 * f) * (.5 if h < .1 else (.72 if h < 1.5 else 1))
            pts.append((math.cos(a) * rr, math.sin(a) * rr, h, w))
        ln = spline(pts, 4)
        for q, t in zip(ln, ln[1:]):
            L.cone(np.array(q[:3]), np.array(t[:3]), q[3], t[3], .34)
    d = np.minimum(L.d, np.maximum(np.hypot(x, y) - R * (.82 - .4 * np.clip(z / H, 0, 1)), z - H * .86))
    L.d = d
    puffs = []
    nb = 9
    for b in range(nb):
        a = math.tau * b / nb + rs.uniform(-.2, .2)
        h = H * (.56 + .3 * ((b * 4) % nb) / nb)
        ln = rs.uniform(9.0, 12.5)
        c, s = math.cos(a), math.sin(a)
        r0 = R * .32
        bend = rs.uniform(-.35, .35)
        pt = [(c * r0, s * r0, h, 1.15), (c * ln * .4, s * ln * .4, h + 1.6, .85), (math.cos(a + bend) * ln * .75, math.sin(a + bend) * ln * .75, h + 4.2, .55), (math.cos(a + bend) * ln, math.sin(a + bend) * ln, h + 5.4, .26)]
        line = spline(pt, 4)
        for q, t in zip(line, line[1:]):
            L.cone(np.array(q[:3]), np.array(t[:3]), q[3], t[3], .3)
        for k, rr in ((7, 3.3), (10, 4.2), (12, 3.9)):
            q = line[k]
            puffs.append(((q[0] + rs.uniform(-1, 1), q[1] + rs.uniform(-1, 1), q[2] + 1.6), rr * rs.uniform(.9, 1.15)))
        for sg in (-1, 1):
            q, a2 = line[8], a + sg * rs.uniform(.5, .9)
            e = np.array([q[0] + math.cos(a2) * 4, q[1] + math.sin(a2) * 4, q[2] + 1.6])
            L.cone(np.array(q[:3]), e, .32, .14, .2)
            puffs.append(((e[0], e[1], e[2] + 1.0), 3.3 * rs.uniform(.85, 1.15)))
    puffs.append(((0, 0, H + 3), 5.0))
    d = L.d
    th = np.arctan2(y, x)
    r = np.hypot(x, y)
    bark = np.abs(np.sin(th * 15 + z * .32 + 3.0 * noise(x, y, z * .4, 2.2, seed))) * sstep(R * 2.2, R, r)
    d = d + .17 * (1 - bark) ** 2 * sstep(.6, 2.2, z) + (fbm(x, y, z * .5, 1.5, seed + 3) - .5) * .5
    if gate:        # the old road goes straight through the living wood
        w = 2.75 + .5 * noise(x, y, z, 2.0, seed + 8)
        o = np.where(z > 3.4, np.hypot(x, (z - 3.4) * .8) - w, np.abs(x) - w)
        d = -S(-d, o, .5)
    ob = [sc.to_object("Trunk", g, d, [M("vk_bark")], None, tris, 3.5, 2.4)]
    if leaves:
        ob.append(cb.leaf_cloud("Leaves", puffs, 9, .95, M("vk_leaf"), seed, .3, .55, (1.2, 1.2, .5)))
    save(name, ob)


# ------------------------------------------------------------------------------- homes
def home(name, W, D, floors, seed, porch=1.7, lean=False, dormer=False, tris=26000):
    """A Hearthward home on its own deck: timber frame and plaster, leaf-shaped mossy roof, lit panes.
    Origin = deck level under the house centre; braces run back (-Y) to the trunk it hangs on."""
    fh = 2.6
    wall = fh * floors
    rise = D * .62
    g = Grid((-W / 2 - 1.75, -D / 2 - 1.5, -3.2), (W / 2 + 1.75, D / 2 + porch + .5, wall + rise + 1.2), .06)
    x, y, z = p = g.p
    ax = np.abs(x)
    big = np.full_like(x, 9.0)
    jet = .22 * (z > fh + .05) if floors > 1 else 0 * z
    hw, hd = W / 2 + jet, D / 2 + jet
    slope = rise / (D / 2 + .55)
    # The roof: gable along X, swept eaves, ridge dipping in the middle like a leaf.
    sag = .28 * (1 - (x / (W / 2)) ** 2)
    ay = np.abs(y)
    e = np.clip((D / 2 + .75 - ay) / (D / 2 + .75), 0, 1)
    top = wall + .15 + rise * 1.12 * e ** 1.22 - sag * e
    lay = .085 * (1 - ((ay * 2.1) % 1.0)) + .03 * noise(x, y, z, .24, seed)
    rf = np.maximum((z - top - lay) * .68, np.maximum((top - .26 - z) * .68, np.maximum(ay - D / 2 - .72, ax - W / 2 - .62)))
    moss = ell(p, (W * .2, -D * .1, wall + rise * .8), (1.2, 1.1, .8)) + (fbm(x, y, z, .7, seed + 2) - .5) * .7
    rf = np.minimum(rf, np.maximum(moss, (z - top - .24) * .7))
    if lean:
        zz = 2.45 - (ax - W / 2) * .55
        rf = U(rf, np.maximum(np.maximum(np.abs(z - zz) * .87 - .1, np.maximum(ay - D / 2 + .3, W / 2 - ax)), np.maximum(ax - W / 2 - 1.5, -x)))
    # Walls.
    shell = np.maximum(np.maximum(np.maximum(ax - hw, ay - hd), -z), z - top + .12)
    walls = np.maximum(shell, -np.maximum(np.maximum(ax - hw + .22, ay - hd + .22), z - top + .3)) + (fbm(x, y, z, .5, seed) - .5) * .045
    wood = big
    side = np.minimum(hw - ax, hd - ay)
    face = np.maximum(np.maximum(ax - hw - .07, ay - hd - .07), np.minimum(np.abs(side), 9) - .16)   # skin zone at the walls
    face = np.maximum(np.maximum(face, z - top + .05), -.02 - z)
    fx = np.where(hw - ax < hd - ay, y, x)
    postp = np.abs(((fx + 50 * 1.24) % 1.24) - .62) - .085
    wood = np.maximum(face, np.minimum(postp, np.minimum(np.abs((z + .0) % fh - .12) - .12, np.abs((z % fh) - 1.02) - .055)))
    corner = np.maximum(np.maximum(np.abs(ax - hw) - .15, np.abs(ay - hd) - .15), np.maximum(-z, z - top + .1))
    diag = np.maximum(face, np.maximum(np.abs(np.abs(((x + 60) % 2.48) - 1.24) * 1.5 - ((z % fh) - 1.0)) * .55 - .055, 1.02 - (z % fh)))
    wood = U(wood, corner, diag)
    if floors > 1:
        wood = U(wood, np.maximum(np.maximum(ax - hw - .16, ay - hd - .16), np.abs(z - fh - .04) - .16))
    # Openings: a round-headed door, warm windows with mullions.
    door = np.where(z > 1.55, np.hypot(x, z - 1.55) - .56, ax - .56)
    door = np.maximum(door, D / 2 - .7 - y)
    glow, frame = big, big
    cut_all = door
    for f in range(floors):
        zc = f * fh + 1.62
        xs = [-W * .32, W * .32] + ([0.0] if f else [])
        for xc in xs:
            sh = np.maximum(np.abs(x - xc) - .43, np.where(z > zc + .1, np.hypot(x - xc, z - zc - .1) - .43, zc - .52 - z))
            fr = np.maximum(sh, hd - .6 - ay)
            cut_all = np.minimum(cut_all, fr)
            glow = U(glow, np.maximum(sh - .02, np.abs(ay - hd + .12) - .03))
            bars = np.minimum(np.abs(x - xc), np.abs(z - zc)) - .032
            frame = U(frame, np.maximum(np.maximum(sh - .1, -sh + .0), np.abs(ay - hd) - .13), np.maximum(np.maximum(sh, bars), np.abs(ay - hd + .06) - .05))
        sh = np.maximum(np.abs(y) - .43, np.where(z > zc + .1, np.hypot(y, z - zc - .1) - .43, zc - .52 - z))
        cut_all = np.minimum(cut_all, np.maximum(sh, hw - .6 - ax))
        glow = U(glow, np.maximum(sh - .02, np.abs(ax - hw + .12) - .03))
        frame = U(frame, np.maximum(np.maximum(sh - .1, -sh), np.abs(ax - hw) - .13), np.maximum(np.maximum(sh, np.minimum(np.abs(y), np.abs(z - zc)) - .032), np.abs(ax - hw + .06) - .05))
    gz = wall + rise * .36
    gw = np.hypot(y, z - gz) - .34
    glow = U(glow, np.maximum(gw, np.abs(ax - hw + .12) - .03))
    frame = U(frame, np.maximum(np.maximum(gw - .1, -gw), np.abs(ax - hw) - .12))
    cut_all = np.minimum(cut_all, np.maximum(gw, hw - .6 - ax))
    walls, wood = np.maximum(walls, -cut_all), np.maximum(wood, -cut_all)
    dfr = np.maximum(np.maximum(door - .13, -door), np.maximum(np.abs(y - D / 2) - .17, -z))
    leaf = np.maximum(np.maximum(np.maximum(door + .02, -z), np.abs(y - D / 2 + .12) - .05), .06 * (np.abs(((x + 9) % .28) - .14) > .125) - .03 - z * 0)
    wood = U(wood, frame, dfr, leaf)
    # Barge boards and ridge horn.
    barge = np.maximum(np.maximum(np.abs(z - top - .02) * .7 - .16, np.abs(ax - W / 2 - .62) - .06), ay - D / 2 - .78)
    horn = np.minimum(cone((ax, y, z), (W / 2 + .1, 0, wall + rise * 1.12 + .1), (W / 2 + 1.0, 0, wall + rise * 1.12 + .75), .13, .06),
                      np.maximum(np.hypot(y, z - (wall + rise * 1.12 + .2 - sag)) - .13, ax - W / 2 - .2))
    wood = U(wood, barge, horn)
    # Deck: planks on joists, a rail with the living-arch infill, lanterns by the door.
    dw, d0, d1 = W / 2 + 1.25, -D / 2 - .9, D / 2 + porch
    pl = .035 * (1 - sstep(0, .04, np.abs(((x + 30) % .34) - .17) * 0 + np.minimum(((x + 30) % .34), .34 - ((x + 30) % .34))))
    dk = np.maximum(np.maximum(ax - dw, np.maximum(d0 - y, y - d1)), np.abs(z + .09) - .09 + pl)
    rim = np.maximum(np.maximum(np.maximum(ax - dw - .07, np.maximum(d0 - .07 - y, y - d1 - .07)), np.abs(z + .28) - .17),
                     -np.maximum(ax - dw + .18, np.maximum(d0 + .18 - y, y - d1 + .18)))
    joist = np.maximum(np.maximum(np.abs(((y + 40) % 1.3) - .65) - .09, np.abs(z + .28) - .12), np.maximum(ax - dw, np.maximum(d0 - y, y - d1)))
    ex, ey = dw - ax, d1 - y
    edge = np.minimum(np.abs(ex), np.where(ax < dw + .1, np.abs(ey), 9))
    inz = np.maximum(np.maximum(ax - dw - .07, y - d1 - .07), -D / 2 - y)
    u = np.where(np.abs(ex) < np.abs(ey), y, x)
    rail = np.maximum(edge, np.abs(z - 1.02)) - .06
    rail = U(rail, np.maximum(edge, np.abs(z - .3)) - .045)
    m = ((u + 60) % 1.25) - .625
    rail = U(rail, np.hypot(edge, m) - .075 + 9 * ((z > 1.2) | (z < 0)), np.maximum(edge - .035, np.abs(np.hypot(((u + 60.625) % 1.25) - .625, z - .3) - .5) - .035) + 9 * (z < .3))
    rail = np.maximum(np.maximum(rail, inz), -np.maximum(ax - .75, D / 2 - y))
    wood = U(wood, dk, rim, joist, rail)
    for sx in (-1, 1):
        for fx0 in (.95, .45):
            wood = np.minimum(wood, cone(p, (sx * dw * fx0, d1 - .3, -.3), (sx * dw * fx0 * .5, d0 + .1, -3.1), .13, .16))
        lp = cyl(p, (sx * (dw - .05), d1 - .05, .9), .06, 1.35)
        wood = U(wood, lp, box(p, (sx * (dw - .05), d1 - .05, 2.62), (.2, .2, .045), .02), box(p, (sx * (dw - .05), d1 - .05, 2.18), (.17, .17, .035), .02))
        glow = U(glow, ell(p, (sx * (dw - .05), d1 - .05, 2.4), (.125, .125, .17)))
    if dormer:
        q = (x, y - D * .22, z - wall - .25)
        dt = 1.75 - np.abs(x) * 1.25
        rf = U(rf, np.maximum(np.maximum(np.abs(q[2] - dt) * .62 - .1, ax - 1.0), np.maximum(-q[1], q[1] - D * .33)))
        fr = np.maximum(np.maximum(ax - .72, np.abs(q[1] - D * .27) - .07), np.maximum(-q[2] - .3, q[2] - dt))
        ws = np.hypot(x, q[2] - .55) - .33
        walls = np.minimum(walls, np.maximum(fr, -ws))
        glow = U(glow, np.maximum(ws, np.abs(q[1] - D * .27) - .03))
        wood = U(wood, np.maximum(np.abs(ws) - .05, np.abs(q[1] - D * .27) - .12))
    # A stone hearth stack.
    ch = box(p, (-W * .3, -D * .32, (wall + rise + .6) / 2), (.42, .42, (wall + rise + .6) / 2 + .35), .06) + courses(x + y, z, .5, .26, .03, .03, .03, seed)
    ch = np.maximum(ch, -box(p, (-W * .3, -D * .32, wall + rise + 1), (.22, .22, .7)))
    wood = wood + (noise(x * 2.5, y, z, .3, seed) - .5) * .022
    fields = (wood, walls, rf, glow, ch)
    d = U(*fields)

    def pick(P):
        return np.argmin(np.stack([sc.sample(f, g.lo, g.res, P) for f in fields], 1), 1)
    save(name, [sc.to_object("Home", g, d, [M("vk_wood"), M("vk_plaster"), M("vk_roof"), M("hc_glow"), M("vk_stone")], pick, tris, .1, .9)])


def ring_deck():
    """A walkway ringing a colossal trunk: 4.1 m to 7 m out, planks, rail (gaps N/E/S/W), braces."""
    g = Grid((-7.3, -7.3, -3.4), (7.3, 7.3, 1.35), .068)
    x, y, z = p = g.p
    r, th = np.hypot(x, y), np.arctan2(y, x)
    u = th * 6.8
    pl = ((th / math.tau * 96 + 50) % 1.0)
    gap = .03 * (1 - sstep(0, .1, np.minimum(pl, 1 - pl)))
    dk = np.maximum(np.maximum(r - 7.0, 3.7 - r), np.abs(z + .09) - .09 + gap)
    wood = U(dk, np.maximum(np.abs(r - 6.95) - .1, np.abs(z + .28) - .18), np.maximum(np.abs(r - 4.6) - .1, np.abs(z + .28) - .14))
    n = 28
    m = (((th / math.tau * n + 50) % 1.0) - .5) * math.tau / n * 6.85
    e = np.abs(r - 6.85)
    rail = U(np.maximum(e, np.abs(z - 1.02)) - .06, np.maximum(e, np.abs(z - .3)) - .045, np.hypot(e, m) - .075 + 9 * ((z > 1.2) | (z < 0)))
    m2 = (((th / math.tau * n + 50.5) % 1.0) - .5) * math.tau / n * 6.85
    rail = U(rail, np.maximum(e - .035, np.abs(np.hypot(m2, z - .3) - .56) - .035) + 9 * (z < .3))
    q = np.minimum(np.abs(x), np.abs(y))
    rail = np.maximum(rail, .95 - q)
    for k in range(12):
        t = math.tau * (k + .5) / 12
        c, s = math.cos(t), math.sin(t)
        wood = np.minimum(wood, cone(p, (c * 6.6, s * 6.6, -.35), (c * 4.0, s * 4.0, -3.3), .14, .18))
        wood = np.minimum(wood, np.maximum(np.maximum(np.abs(-s * x + c * y) - .1, np.abs(z + .3) - .13), np.maximum(3.8 - (c * x + s * y), r - 6.95)))
    d = U(wood, rail) + (noise(x, y, z, .3, 3) - .5) * .022
    save("vk_ring_deck", [sc.to_object("RingDeck", g, d, [M("vk_wood")], None, 22000, .1, .9)])


def stair():
    """Timber flight: climbs 5 m over 7 m of run toward +Y, 2 m wide, railed; top at the origin."""
    g = Grid((-1.25, -7.4, -5.4), (1.25, .3, 1.3), .05)
    x, y, z = p = g.p
    n = 20
    s = np.clip(np.floor((y + 7) / 7 * n), 0, n - 1)
    tz = -5 + (s + 1) * 5 / n
    sl = -5 + (y + 7) * 5 / 7
    tread = np.maximum(np.maximum(np.abs(x) - .95, np.abs(z - tz + .05) - .055), np.maximum(-7.1 - y, y))
    st = np.maximum(np.maximum(np.abs(np.abs(x) - .98) - .07, np.abs(z - sl + .1) * .81 - .2), np.maximum(-7.2 - y, y - .05))
    ax = np.abs(np.abs(x) - .98)
    rl = np.maximum(np.maximum(ax - .055, np.abs(z - sl - 1.05) * .81 - .055), np.maximum(-7.1 - y, y))
    m = ((y + 70) % 1.4) - .7
    ps = np.maximum(np.maximum(np.hypot(ax, m) - .065, sl - .1 - z), np.maximum(z - sl - 1.15, np.maximum(-7.1 - y, y)))
    legs = np.maximum(np.maximum(ax - .09, np.abs(np.abs(y + 2.2) - .9) - .09), z - sl)
    d = U(tread, st, rl, ps, legs) + (noise(x, y, z, .3, 5) - .5) * .02
    save("vk_stair", [sc.to_object("Stair", g, d, [M("vk_wood")], None, 7000, .1, .9)])


# ------------------------------------------------------------------------------- monumental ruins
def pointed(ax, z, a, sp, lift=1.25):
    """Distance to a slightly pointed arch opening: half width a, springing sp."""
    c = a * (lift - 1)
    R = a + c
    return np.where(z > sp, np.hypot(ax + c, z - sp) - R, ax - a)


def great_arch(broken=False):
    """Grove facade bay, 9 m wide, 18 m tall: clustered shafts, deep pointed arch in three orders,
    a gallery of small arches above, a niche for a guardian at every pier."""
    W, a, sp = 9.0, 2.9, 8.2
    g = Grid((-W / 2 - 2.1, -1.9, -1.0), (W / 2 + .35, 1.9, 19.2), .083)
    x, y, z = p = g.p
    ax = np.abs(x)
    o = pointed(ax, z, a, sp)
    body = np.maximum(box(p, (0, 0, 8.2), (W, .95, 9.2), .05), -o) + courses(x, z, 1.5, .62, .045, .045, .03, 41) * (np.abs(y) > .7)
    # upper gallery
    ux = ((x + 90.0) % 1.8) - .9
    go = pointed(np.abs(ux), z, .56, 14.9)
    go = np.maximum(go, 13.6 - z)
    body = np.maximum(body, -np.maximum(go, ax - 4.2))
    d = body
    for k, (w, dep) in enumerate(((.42, 1.12), (.95, 1.34), (1.45, 1.5))):
        ring = np.maximum(np.maximum(o - w, -(o - w + .42)), np.maximum(np.abs(y) - dep, -1.0 - z))
        d = U(d, ring + .03 * (1 - sstep(0, .06, np.abs((np.arctan2(z - sp, ax) * 4 % .6) - .3))) * (z > sp))
        d = U(d, np.maximum(np.hypot(o - w + .2, np.abs(y) - dep) - .13, -1.0 - z))
    qx = x + W / 2
    for cx, cy, r in ((0, 1.15, .52), (.62, .98, .34), (-.62, .98, .34)):
        q = (qx - cx, np.abs(y) - cy, z)
        d = U(d, lathe(q, (0, 0, 0), [(-1, r * 1.7), (.7, r * 1.65), (.95, r * 1.25), (1.2, r * 1.45), (1.45, r), (12.0, r * .92)], wave=lambda t, zz: 1 + .06 * np.cos(t * 6)),
              leaf_cap((q[0], q[1], q[2] - 4.1), sp, r))
    niche = np.where(z > 5.6, np.hypot(qx, z - 5.6) - .62, np.abs(qx) - .62)
    for zz, w, t in ((12.75, 1.42, .24), (13.15, 1.22, .2), (17.0, 1.5, .3), (17.45, 1.2, .22)):
        d = U(d, box(p, (0, 0, zz), (W, w, t), .08))
    dent = (((x + 60) % .9) - .45, np.abs(y), z)
    d = U(d, box(dent, (0, 1.25, 16.45), (.22, .24, .26), .04), box(dent, (0, 1.1, 12.35), (.2, .22, .22), .04))
    vine = np.hypot(o - .7, np.abs(y) - 1.36) - .07 - .05 * np.sin(np.arctan2(z - sp, ax) * 22)
    d = U(d, np.maximum(vine, .5 - z))
    # weathering: the top is always ragged; the broken bay has lost its crown
    line = 17.6 + (fbm(x, y, z, 2.2, 51) - .5) * 2.4
    if broken:
        line = 9.4 + 7.8 * sstep(-.5, -4.3, x) + (fbm(x, y, z, 1.8, 57) - .5) * 3.4 - 1.5 * sstep(2, 4, x)
    d = np.maximum(d, (z - line) * .6)
    d = np.maximum(d, ax - W / 2 - (x < 0) * 1.7)
    d = weather(p, d, .4, 43 + broken, .025)
    save("vk_great_arch_broken" if broken else "vk_great_arch", [sc.to_object("GreatArch", g, d, [M("vk_stone")], None, 30000, 3.0, 1.8)])


def terrace(rail_on=True):
    """Terrace bay, 8 m: a low arcade under a 4.5 m deck with a balustrade; 4.6 m deep, front at +Y."""
    W, H = 8.0, 4.5
    g = Grid((-W / 2 - .3, -2.5, -1.0), (W / 2 + .3, 2.75, H + 1.6), .06)
    x, y, z = p = g.p
    ux = ((x + 80.0) % 2.667) - 1.333
    o = np.where(z > 2.1, np.hypot(ux, z - 2.1) - .95, np.abs(ux) - .95)
    core = box(p, (0, -.1, H / 2 - .5), (W, 2.3, H / 2 + .5), .04) + courses(x, z, 1.1, .5, .035, .035, .025, 61) * (y > 2.0)
    d = np.maximum(core, -np.maximum(o, .9 - y))
    d = U(d, np.maximum(np.maximum(o - .24, -o), np.maximum(np.abs(y - 2.1) - .26, 2.0 - z)))
    cx = (((x + 81.333) % 2.667) - 1.333, y - 2.2, z)
    d = U(d, lathe(cx, (0, 0, 0), [(-1, .5), (.35, .48), (.5, .32), (.62, .36), (.75, .25), (1.6, .23)]), leaf_cap(cx, 2.12, .22))
    pav = .03 * (1 - sstep(0, .05, np.minimum(np.abs(((x + 40) % 1.33) - .665), np.abs(((y + 40) % 1.1) - .55))))
    d = U(d, box(p, (0, 0, H - .1), (W, 2.55, .12), .05) + pav * (z > H), box(p, (0, 0, H - .42), (W, 2.42, .14), .05))
    rail = U(box(p, (0, 2.3, H + .98), (W, .19, .09), .04), box(p, (0, 2.3, H + .1), (W, .19, .1), .04))
    bx = ((x + 40) % .5) - .25
    rail = U(rail, lathe((bx, y - 2.3, z - H), (0, 0, 0), [(.1, .13), (.28, .08), (.45, .15), (.65, .07), (.9, .12)]))
    px = (((x + 84.0) % 8.0) - 4.0, y - 2.3, z - H)
    rail = U(rail, box(px, (0, 0, .55), (.3, .28, .62), .05), ell(px, (0, 0, 1.32), (.26, .26, .26)))
    gone = ell(p, (1.6, 2.3, H + .8), (1.3, .8, 1.0)) + (fbm(x, y, z, .6, 63) - .5) * 1.0
    if rail_on:
        d = U(d, np.maximum(rail, -gone))
    d = np.maximum(d, np.abs(x) - W / 2)
    d = weather(p, d, .24, 65, .016)
    save("vk_terrace" if rail_on else "vk_terrace_open", [sc.to_object("Terrace", g, d, [M("vk_stone")], None, 26000, 1.8, 1.2)])


def grand_steps():
    """Broad flight, 5.6 m wide: up 4.5 m over 7.5 m toward -Y (top edge y = 0); worn treads."""
    g = Grid((-3.9, -.3, -1.0), (3.9, 8.6, 6.2), .06)
    x, y, z = p = g.p
    ax = np.abs(x)
    n = 18
    wear = .07 * sstep(1.6, .2, ax)
    s = np.floor(np.clip((7.5 - y) / 7.5 * n, 0, n - 1))
    top = np.where(y > 7.5, -.05, (s + 1) * 4.5 / n) - wear
    st = np.maximum(np.maximum(z - top, ax - 2.9), np.maximum(-1 - z, y - 7.9))
    sl = np.clip((7.5 - y) / 7.5 * 4.5, 0, 4.5)
    ck = np.maximum(np.maximum(np.abs(ax - 3.2) - .38, (z - sl - .62) * .86), np.maximum(-1 - z, y - 8.0)) + courses(y, z, .9, .45, .03, .03, .02, 71)
    cap = np.maximum(np.maximum(np.abs(ax - 3.2) - .5, np.abs(z - sl - .7) * .86 - .11), y - 8.0)
    post = U(box((ax, y, z), (3.2, 8.0, .6), (.5, .5, 1.5), .06), box((ax, y, z), (3.2, 8.0, 2.15), (.6, .6, .12), .05), ell((ax, y, z), (3.2, 8.0, 2.75), (.45, .45, .5)))
    lost = ell(p, (3.2, 4.2, 3.0), (1.0, 1.4, .9)) + (fbm(x, y, z, .6, 73) - .5)
    d = U(st, np.maximum(U(ck, cap), -lost), post)
    d = weather(p, d, .22, 75, .018)
    save("vk_grand_steps", [sc.to_object("Steps", g, d, [M("vk_stone")], None, 18000, 1.2, 1.0)])


def spire():
    """A drowned tower of the old city, for the misty skyline: 46 m, open lantern, broken crown."""
    g = Grid((-6.5, -6.5, -3), (6.5, 6.5, 46), .2)
    x, y, z = p = g.p
    r, th = np.hypot(x, y), np.arctan2(y, x)
    m8 = ((th / math.tau * 8 + 50) % 1.0 - .5) * math.tau / 8
    d = lathe(p, (0, 0, 0), [(-3, 5.4), (6, 5.0), (6.4, 5.5), (7, 4.4), (17, 4.0), (17.4, 4.9), (18.2, 3.7), (28, 3.4), (28.4, 4.3), (29.2, 3.1), (37, 2.8), (37.4, 3.6), (38, 2.4), (45, .5)])
    for z0, z1, rr in ((8, 16, 4.2), (19, 27, 3.5), (30, 36.4, 2.9)):
        h = z1 - 1.6
        w = rr * .24
        o = np.where(z > h, np.hypot(m8 * rr, z - h) - w, np.abs(m8 * rr) - w)
        d = np.maximum(d, -np.maximum(np.maximum(o, z0 - z), rr - 1.0 - r))
        rib = np.maximum(np.hypot(((th / math.tau * 8 + 50.5) % 1.0 - .5) * math.tau / 8 * rr, r - rr - .25) - .42, np.maximum(z0 - 1.5 - z, z - z1 - .8))
        d = np.minimum(d, rib)
    bite = ell(p, (3.6, 2.0, 40), (4.2, 5.0, 8.5)) + (fbm(x, y, z, 2.6, 81) - .5) * 4
    d = np.maximum(d, -bite)
    d = weather(p, d, .7, 83, .05)
    save("vk_spire", [sc.to_object("Spire", g, d, [M("vk_stone")], None, 14000, 5.0, 2.5)])


def aqueduct():
    """Regulator aqueduct bay, 12 m along X, deck 16.6 m over the origin, piers down to -5: battered
    piers with cutwaters, a tall arch braced by a low one, an attic arcade, the channel on top."""
    W = 12.0
    g = Grid((-W / 2 - .35, -3.3, -5.4), (W / 2 + .35, 3.3, 18.0), .085)
    x, y, z = p = g.p
    ax, ay = np.abs(x), np.abs(y)
    bat = .045 * np.clip(9 - z, 0, 14)
    half = 1.75 + bat * .7
    o = np.where(z > 8.2, np.hypot(ax, z - 8.2) - 4.45, ax - 4.45 + bat * .8)       # the tall arch
    body = np.maximum(np.maximum(ay - half, z - 14.1), -o)
    jn = courses(np.where(ay > half - .3, x, y), z, 1.35, .58, .045, .045, .035, 91)
    body = body + jn * ((ay > half - .3) | (o < .3))
    vous = .04 * (1 - sstep(0, .07, np.abs(((np.arctan2(z - 8.2, ax) * 4.45) % .72) - .36)))
    d = U(body, np.maximum(np.maximum(np.maximum(o - .75, -o), 7.9 - z), ay - half - .22 + vous))
    lo = np.hypot(ax, z + 1.2) - 5.6                                                       # the low brace
    br = np.maximum(np.maximum(np.maximum(lo - .85, -lo), ay - 1.15), 1.2 - z)
    d = U(d, br + .03 * (np.abs(((np.arctan2(z + 1.2, ax) * 5.6) % .7) - .35) < .04), np.maximum(np.maximum(box(p, (0, 0, 5.35), (W, 1.3, .16), .04), -lo), -99))
    q = 6 - ax                                                                              # cutwaters and pilasters
    cw = np.maximum((q * .8 + (ay - half - .15)) - 1.15 - bat * .6, z - 3.6)
    cwc = np.maximum(np.maximum((q * .8 + (ay - half - .15)) * .7 + (z - 3.6) * .55 - .8, 3.55 - z), z - 5.4)
    pil = box((q, ay, z), (0, half, 9.5), (.72, .32, 4.8), .06)
    d = U(d, cw, cwc, pil, box((q, ay, z), (0, half, 6.4), (1.6, .3, .2), .06))
    ux = ((x + 60.0) % 1.5) - .75                                                          # attic arcade
    ao = np.where(z > 15.0, np.hypot(ux, z - 15.0) - .5, np.abs(ux) - .5)
    att = np.maximum(np.maximum(np.maximum(ay - 1.95, 14.0 - z), z - 16.2), -np.maximum(np.maximum(ao, 14.45 - z), 1.45 - ay))
    d = U(d, att, box(p, (0, 0, 14.12), (W, 2.3, .2), .06), box(p, (0, 0, 16.15), (W, 2.35, .16), .06), box(p, (0, 0, 16.42), (W, 2.15, .18), .05))
    wl = np.maximum(np.abs(ay - 1.75) - .28, np.abs(z - 17.0) - .6) + courses(x, z, 1.2, .55, .03, .03, .03, 93)
    d = U(d, wl, np.maximum(np.abs(ay - 1.75) - .38, np.abs(z - 17.55) - .1))
    key = S(box((x, ay, z), (0, half + .2, 12.75), (.5, .32, .75), .1), ell((x, ay, z), (0, half + .5, 12.7), (.34, .25, .42)), .1)  # keystone face
    d = U(d, key)
    d = np.maximum(d, ax - W / 2)
    d = weather(p, d, .34, 95, .022)
    save("vk_aqueduct", [sc.to_object("Aqueduct", g, d, [M("vk_stone")], None, 26000, 6.0, 1.8)])


def wall_face():
    """Dressed masonry skin, 4 x 3 m, for the front of plain walls: relief blocks and a string course."""
    g = Grid((-2.02, -.1, -.02), (2.02, .34, 3.02), .03)
    x, y, z = p = g.p
    r = np.random.RandomState(5).rand(8, 8).astype(np.float32)
    row = np.clip(np.floor(z / .5), 0, 5).astype(int)
    off = (row % 2) * .5
    col = np.floor((x + 2 + off) / 1.0)
    fu, fz = (x + 2 + off) - col, z - row * .5
    e = np.minimum(np.minimum(fu, 1 - fu), np.minimum(fz, .5 - fz))
    blk = r[row, col.astype(int) % 4]
    f = .12 + .07 * blk - .11 * (1 - sstep(0, .06, e)) + (fbm(x, y, z, .5, 6) - .5) * .09
    chip = np.maximum(0, fbm(x, y, z, .4, 9) - .62) * .5
    d = np.maximum((y - f + chip) * .7, -.08 - y)
    save("vk_wall_face", [sc.to_object("Face", g, d, [M("vk_stone")], None, 2600, .1, .5)])


def column():
    """Warden column, 7.4 m: fluted shaft on a drum, a band of carved leaves, leaf capital, broken top."""
    g = Grid((-1.35, -1.35, -.5), (1.35, 1.35, 8.0), .042)
    x, y, z = p = g.p
    r = np.hypot(x, y)
    sh = lathe(p, (0, 0, 0), [(.9, .74), (1.2, .68), (6.0, .58)], wave=lambda t, zz: 1 - .075 * np.abs(np.cos(t * 7)) ** .6)
    d = U(sh, box(p, (0, 0, .05), (1.15, 1.15, .5), .06), lathe(p, (0, 0, 0), [(.5, 1.05), (.68, 1.06), (.76, .86), (.9, .92), (1.02, .76)]),
          lathe(p, (0, 0, 0), [(2.7, .7), (2.8, .8), (3.5, .78), (3.6, .68)], wave=lambda t, zz: 1 + .06 * np.abs(np.sin(t * 5 + (zz - 3.1) * 3))),
          lathe(p, (0, 0, 0), [(5.8, .62), (5.95, .74), (6.1, .62), (6.5, .82), (7.0, 1.12), (7.1, 1.05)], wave=lambda t, zz: 1 + .16 * np.abs(np.sin(t * 4)) * sstep(6.0, 6.6, zz)),
          box(p, (0, 0, 7.2), (1.05, 1.05, .16), .05))
    d = np.maximum(d, (z - (7.0 + .8 * x + (fbm(x, y, z, .7, 15) - .5) * 1.4)) * .7)
    d = weather(p, d, .2, 23, .014)
    save("vk_column", [sc.to_object("Column", g, d, [M("vk_stone")], None, 10000, 1.8)])


JOBS = {"colossus": lambda: colossus("vk_colossus", 5, quiet=math.radians(49)), "colossus_b": lambda: colossus("vk_colossus_b", 12, 31.0, 3.5), "tree_gate": lambda: colossus("vk_tree_gate", 21, 32.0, 5.2, True),
        "home_a": lambda: home("vk_home_long", 6.6, 4.6, 1, 1, dormer=True), "home_b": lambda: home("vk_home_tall", 4.4, 4.2, 2, 2, 1.5), "home_c": lambda: home("vk_home_small", 3.7, 3.4, 1, 3, 1.3, lean=True, tris=20000),
        "ring_deck": ring_deck, "stair": stair, "great_arch": great_arch, "great_arch_b": lambda: great_arch(True), "terrace": terrace, "terrace_o": lambda: terrace(False),
        "steps": grand_steps, "spire": spire, "aqueduct": aqueduct, "wall_face": wall_face, "column": column}

if __name__ == "__main__":
    for job in sys.argv[sys.argv.index("--") + 1].split(","):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        JOBS[job]()
