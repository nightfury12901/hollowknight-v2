"""Two-region finish pass (2026-12): sculpted forest-civilisation kit for Vareth and the Sanctuary's
Archive Court (fountain, paired colonnade).

  blender -b --factory-startup --python tools/blender/build_vareth_overhaul.py -- <job>[,<job>...]

Original designs in Vareth's language: round living arches, leaf capitals, spiral root carving, rings
of growth. Distance-field sculpting as in build_courtyard_overhaul.py. vk_* go to
assets/environment/vareth/overhaul/, hc_* to assets/environments/courtyard_overhaul/; sources beside
the other .blend files. Front = +Y in Blender = -Z in Godot at yaw 0.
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
from sculpt import Grid, box, cone, cut, cyl, ell, fbm, lathe, noise, S, sstep, torus, U, weather, courses

cb.COL.update({"vk_stone": ("#a8a386", .85, 0), "vk_dark": ("#6c7060", .85, 0), "vk_root": ("#9a8766", .9, 0), "vk_bark": ("#6f5a42", .9, 0),
               "vk_wood": ("#80603f", .8, 0), "vk_plaster": ("#cbb78e", .9, 0), "vk_thatch": ("#8c7844", .9, 0), "vk_leaf": ("#3f7a2c", .8, 0)})
M = cb.M
HC_OUT, HC_SRC = cb.OUT, cb.SRC
VK_OUT = os.path.join(HERE, "..", "..", "assets", "environment", "vareth", "overhaul")
VK_SRC = os.path.join(HERE, "..", "..", "assets", "blender_sources", "vareth_overhaul")


def save(name, objs):
    cb.OUT, cb.SRC = (VK_OUT, VK_SRC) if name.startswith("vk_") else (HC_OUT, HC_SRC)
    cb.save(name, objs)


# ------------------------------------------------------------------------------- roots
def spline(ctrl, n):
    """Catmull-Rom through control points (x, y, z, radius)."""
    c = np.array([ctrl[0]] + list(ctrl) + [ctrl[-1]], float)
    out = []
    for i in range(1, len(c) - 2):
        for k in range(n):
            t = k / n
            a, b, d, e = c[i - 1], c[i], c[i + 1], c[i + 2]
            out.append(.5 * ((2 * b) + (d - a) * t + (2 * a - 5 * b + 4 * d - e) * t * t + (3 * b - a - 3 * d + e) * t ** 3))
    out.append(c[-2])
    return out


def rooty(name, strands, res, tris, seed, mat="vk_root"):
    """Bundles of twisting strands: each control line carries a few cords winding round it."""
    pts = np.array([q for s in strands for q in s[0]])
    r = pts[:, 3].max() * 1.9
    lo, hi = pts[:, :3].min(0) - r, pts[:, :3].max(0) + r
    lo[2] = max(lo[2], -1.2)
    g = Grid(lo, hi, res)
    p = g.p
    d = np.full_like(p[0], 9.0)
    rs = random.Random(seed)
    for ctrl, cords, twist in strands:
        line = spline(ctrl, 6)
        ph = rs.uniform(0, 6)
        for c in range(cords):
            prev = None
            for i, q in enumerate(line):
                t = i / (len(line) - 1)
                tan = np.array(line[min(i + 1, len(line) - 1)][:3]) - np.array(line[max(i - 1, 0)][:3])
                tan /= np.linalg.norm(tan) + 1e-9
                u = np.cross(tan, (0.2, 0.3, 1.0))
                u /= np.linalg.norm(u) + 1e-9
                v = np.cross(tan, u)
                a = ph + math.tau * c / cords + t * twist * math.tau
                off = q[3] * (.55 if cords > 1 else 0)
                w = np.array(q[:3]) + (u * math.cos(a) + v * math.sin(a)) * off
                rad = q[3] * (.62 if cords > 1 else 1.0) * (1 + .12 * math.sin(i * 1.7 + c))
                if prev is not None:
                    d = S(d, cone(p, prev[0], w, prev[1], rad), .1 + rad * .18)
                prev = (w, rad)
    d = d + (noise(*p, size=.5, seed=seed) - .5) * .16 + np.abs(noise(p[0], p[1], p[2] * .4, size=.22, seed=seed + 2) - .5) * .09
    save(name, [sc.to_object("Root", g, d, [M(mat)], None, tris, .8, 1.4)])


def root_arch():
    rooty("vk_root_arch", [([(-6, 0, -.8, .95), (-4.6, .3, 1.8, .85), (-2, .5, 4.4, .74), (1.2, 0, 5.0, .66), (4, -.5, 3.2, .6), (5.8, -.2, -.8, .6)], 3, 1.4),
                           ([(-4.4, .4, 2.0, .4), (-3.4, 1.9, 1.4, .3), (-3.2, 2.8, -.6, .24)], 1, 0),
                           ([(3.2, -.4, 3.8, .36), (3.6, -1.8, 2.0, .28), (4.4, -2.6, -.6, .2)], 1, 0),
                           ([(-1, .4, 4.9, .26), (.6, .9, 5.9, .2), (2.2, .6, 6.2, .1)], 1, 0)], .085, 15000, 3)


def root_crawl():
    rooty("vk_root_crawl", [([(-8, .4, -.7, 1.1), (-5, -.8, .7, 1.0), (-2, .6, .2, .86), (1, -.4, 1.0, .74), (4, .8, .2, .6), (7, -.2, .3, .4), (9, .6, -.6, .22)], 3, 1.8),
                            ([(-4, -.4, .6, .5), (-2.8, -2.4, .4, .38), (-.8, -3.6, -.5, .22)], 2, .8),
                            ([(1, 0, .8, .4), (2.6, 2.2, .5, .3), (5, 3.2, -.5, .16)], 1, 0)], .085, 14000, 7)


def root_drape():
    """Falls down the face (+Y) of a wall 9 m high whose top edge is y = 0."""
    rooty("vk_root_drape", [([(-3.6, -2.4, 9.6, .8), (-2.4, -.2, 9.9, .8), (-1.4, 1.2, 8.0, .7), (-1.9, 1.3, 5.0, .62), (-.8, 1.4, 2.4, .56), (-1.6, 2.6, -.7, .5)], 3, 1.6),
                            ([(-1.4, 1.1, 8.0, .5), (.4, .9, 6.8, .42), (1.4, 1.0, 4.2, .36), (1.2, 1.5, 1.6, .32), (2.4, 2.4, -.6, .26)], 2, 1.2),
                            ([(-1.8, 1.2, 5.6, .34), (-3.2, 1.0, 4.0, .26), (-3.6, 1.2, 1.4, .22), (-4.2, 1.8, -.6, .18)], 1, 0),
                            ([(1.3, 1.0, 4.6, .24), (2.8, .9, 3.4, .18), (3.4, 1.1, .6, .14), (3.8, 1.4, -.5, .1)], 1, 0)], .08, 15000, 11)


# ------------------------------------------------------------------------------- arcade
def leaf_cap(q, h, r):
    """Capital of upright leaves."""
    return lathe(q, (0, 0, 0), [(h - 1.0, r * 1.02), (h - .55, r * 1.2), (h - .15, r * 1.75), (h, r * 1.8)],
                 wave=lambda t, z: 1 + .13 * np.abs(np.sin(t * 4)) * sstep(h - 1.0, h - .3, z))


def arcade2(broken=False):
    """Two-tier warden arcade, 6 m bay: round living arch below with a figure's plinth, twin arches above."""
    W = 6.0
    g = Grid((-W / 2 - 1.2, -1.05, -.4), (W / 2 + .3, 1.05, 11.4), .055)
    x, y, z = p = g.p
    a, sp = 2.05, 3.7
    ax = np.abs(x)
    o1 = np.where(z > sp, np.hypot(ax, z - sp) - a, ax - a)
    ux = ((x + 100.0) % 3.0) - 1.5
    o2 = np.where(z > 8.3, np.hypot(ux, z - 8.3) - 1.0, np.abs(ux) - 1.0)
    o2 = np.maximum(o2, 6.95 - z)
    body = np.maximum(np.maximum(box(p, (0, 0, 4.8), (W, .5, 5.2), .04), -o1), -o2) + courses(x, z, 1.1, .5, .03, .03, .02, 5) * (np.abs(y) > .36)
    ang = np.arctan2(z - sp, ax)
    rad = .03 * (1 - sstep(0, .05, np.abs(((ang * a) % .55) - .27)))
    arch = np.maximum(np.maximum(o1 - .42, -o1), np.maximum(np.abs(y) - .66 + rad, sp - .05 - z))
    rope = np.maximum(np.hypot(o1 - .5, np.abs(y) - .6) - .085 - .025 * np.sin(ang * 34 + 6 * np.sign(y)), sp - .1 - z)
    a2 = np.maximum(np.maximum(o2 - .24, -o2), np.maximum(np.abs(y) - .6, 8.2 - z))
    q = (x + W / 2, y, z)
    pr = U(lathe(q, (0, 0, 0), [(-.4, .95), (.35, .92), (.5, .78), (.62, .84), (.8, .62), (sp - 1, .56)], wave=lambda t, zz: 1 + .05 * np.cos(t * 8 + zz * 1.5)),
           leaf_cap(q, sp, .56), box(q, (0, 0, sp + .1), (.98, .84, .14), .05))
    up = U(lathe((ux + 1.5 - 3.0 * (ux > 0), y, z), (0, 0, 0), [(6.9, .34), (7.2, .24), (8.0, .22), (8.35, .4)]))
    corn = U(box(p, (0, 0, 6.6), (W, .78, .12), .05), box(p, (0, 0, 6.35), (W, .66, .14), .05), box(p, (0, 0, 9.95), (W, .8, .16), .05), box(p, (0, 0, 10.25), (W, .62, .18), .05))
    vine = np.maximum(np.abs(z - 5.98 - .16 * np.sin(x * 3.6)) - .055, np.abs(np.abs(y) - .5) - .09)
    leafs = np.maximum(ell((((x + 50) % .873) - .436, np.abs(y) - .52, z - 5.98), (0, 0, 0), (.16, .1, .13)), -10)
    corn = U(corn, np.maximum(vine, -(o1 + .02)), leafs)
    d = U(body, arch, rope, pr, a2, up, corn)
    d = np.maximum(d, ax - W / 2 - (x < 0) * .95)
    if broken:
        line = 6.75 + 3.4 * sstep(1.5, 2.9, x) + (fbm(x, y, z, .8, 27) - .5) * .7 - 1.6 * sstep(-1.0, -3.4, x)
        d = np.maximum(d, (z - line) * .65)
    d = weather(p, d, .26, 31 + broken, .016)
    save("vk_arcade_broken" if broken else "vk_arcade", [sc.to_object("Arcade", g, d, [M("vk_stone")], None, 21000, 1.8, 1.2)])


def pillar():
    """Free-standing carved pillar: a root spiral climbs a round shaft; the top has weathered away."""
    g = Grid((-1.3, -1.3, -.4), (1.3, 1.3, 8.0), .042)
    x, y, z = p = g.p
    th = np.arctan2(y, x)
    r = np.hypot(x, y)
    sh = lathe(p, (0, 0, 0), [(-.4, 1.15), (.4, 1.12), (.55, .9), (.75, 1.0), (.95, .74), (6.3, .62), (6.6, .8)])
    sp = np.abs(((th / math.tau + z / 2.1) % .5) - .25) * 2.1
    band = np.maximum(np.abs(sp - .52) * .7 - .14, np.maximum(1.05 - z, z - 6.3))
    rel = np.maximum(r - (.86 - .018 * z), band)
    cap = lathe(p, (0, 0, 0), [(6.2, .66), (6.7, .82), (7.1, 1.12), (7.3, 1.15)], wave=lambda t, zz: 1 + .12 * np.abs(np.sin(t * 5)) * sstep(6.3, 6.9, zz))
    face = S(ell(p, (0, .72, 4.0), (.34, .22, .5)), ell(p, (0, .86, 3.95), (.09, .13, .16)), .06)
    d = U(S(sh, rel, .05), cap, face)
    d = np.maximum(d, (z - (7.1 + .9 * x + (fbm(x, y, z, .7, 15) - .5) * 1.6)) * .7)
    d = weather(p, d, .2, 21, .014)
    save("vk_pillar", [sc.to_object("Pillar", g, d, [M("vk_stone")], None, 11000, 1.8)])


# ------------------------------------------------------------------------------- bridge
def bridge():
    """Mossy arched footbridge: 16 m along X, 3.6 m clear, crown 2.6 m up, balustrades both sides."""
    g = Grid((-8.4, -2.45, -2.6), (8.4, 2.45, 4.3), .062)
    x, y, z = p = g.p
    top = 2.6 * np.maximum(np.cos(np.clip(x / 8.0, -1, 1) * math.pi / 2), 0) ** 1.25
    deck = np.maximum(np.maximum(np.abs(y) - 2.2, (z - top) * .92), np.maximum(-2.6 - z, np.abs(x) - 8.2))
    ar = np.hypot(x, z + 1.7) - 3.35
    ar2 = np.maximum(ar, -(z + 3))
    j = courses(x, z, .95, .42, .03, .03, .02, 8) * (np.abs(y) > 2.0)
    d = cut(deck, ar2) + j
    ang = np.arctan2(z + 1.7, x)
    rad = .035 * (1 - sstep(0, .05, np.abs(((ang * 3.6) % .52) - .26)))
    d = U(d, np.maximum(np.maximum(ar - .5, -ar), np.abs(y) - 2.32 + rad))
    pave = .035 * (1 - sstep(0, .05, np.minimum(np.abs((x % .8) - .4) - .0, 9))) * (np.abs(y) < 1.7)
    d = d + pave
    zz = z - top
    rail = U(box((x, np.abs(y) - 2.0, zz), (0, 0, 1.12), (8.1, .2, .11), .05), box((x, np.abs(y) - 2.0, zz), (0, 0, .1), (8.1, .19, .12), .04))
    bx = ((x + 40) % .62) - .31
    bal = lathe((bx, np.abs(y) - 2.0, zz), (0, 0, 0), [(.15, .12), (.3, .09), (.5, .165), (.72, .08), (.95, .1), (1.08, .13)])
    px = ((x + 41.0) % 4.0) - 2.0
    post = U(box((px, np.abs(y) - 2.0, zz), (0, 0, .65), (.27, .27, .82), .05), ell((px, np.abs(y) - 2.0, zz), (0, 0, 1.62), (.23, .23, .25)))
    rail = np.maximum(U(rail, bal, post), np.abs(x) - 8.1)
    gone = ell(p, (2.3, 2.0, 3.2), (1.5, .8, 1.0)) + (fbm(x, y, z, .6, 9) - .5) * .8
    d = U(d, np.maximum(rail, -gone) * .9)
    d = weather(p, d, .22, 14, .014)
    save("vk_bridge", [sc.to_object("Bridge", g, d, [M("vk_stone")], None, 34000, 2.6, 1.2)])


# ------------------------------------------------------------------------------- temple
def temple():
    """The Rootbound tower: four stepped tiers of arched niches under a crown of stone leaves, 24 m."""
    g = Grid((-7.4, -7.4, -.6), (7.4, 7.4, 25.2), .13)
    x, y, z = p = g.p
    ax, ay = np.abs(x), np.abs(y)
    d = np.full_like(x, 9.0)
    recess = np.full_like(x, 9.0)
    tiers = [(6.3, 0, 7.0, 3), (4.9, 7.0, 12.6, 3), (3.7, 12.6, 17.2, 1), (2.5, 17.2, 20.8, 1)]
    for i, (h, z0, z1, n) in enumerate(tiers):
        rot = np.maximum(ax, ay)
        body = np.maximum(np.maximum(rot, (ax + ay) * .78) - h * .97, np.maximum(z0 - .6 - z, z - z1))
        body = body + courses(np.where(ax > ay, y, x), z, 1.3, .6, .05, .05, .035, 20 + i)
        for zz, o, t in ((z1 - .1, .55, .26), (z1 - .5, .3, .18), (z0 + .55, .22, .3)):
            body = U(body, np.maximum(np.maximum(rot, (ax + ay) * .78) - h - o, np.abs(z - zz) - t))
        u = np.where(ax > ay, y, x)
        w = 2.3 if n == 3 else 1.6
        cu = ((u + w * 50.5) % w) - w / 2 if n == 3 else u
        nh = (z1 - z0) * .46
        op = np.where(z > z0 + nh, np.hypot(cu, z - z0 - nh) - w * .33, np.abs(cu) - w * .33)
        op = np.maximum(op, np.maximum(z0 + 1.1 - z, np.abs(u) - h * .72))
        nic = np.maximum(op, h - .75 - rot)
        recess = U(recess, nic)
        body = U(body, np.maximum(np.maximum(op - .22, -op), rot - h - .16))
        d = U(d, body)
        cx, cy = ax - h * .62, ay - h * .62
        d = U(d, lathe((cx, cy, z), (0, 0, 0), [(z0, .62), (z1 - 1, .5), (z1 - .2, .72), (z1 + .5, .5), (z1 + 1.5, .06)]))
    d = np.maximum(d, -recess)
    # Doorway in the front, seven metres of moulded round arch.
    o = np.where(z > 3.6, np.hypot(x, z - 3.6) - 1.7, ax - 1.7)
    door = np.maximum(o, 3.6 - y)
    por = np.maximum(np.maximum(o - 1.0, np.abs(y - 6.5) - .75), -.6 - z)
    por = U(por, np.maximum(np.maximum(np.abs(o - .5) - .16, np.abs(y - 6.6) - .8), -.6 - z))
    # Hollow at the foot: the Sanctum's first hall stands inside it.
    hall = np.maximum(np.maximum(ax - 4.95, np.abs(y + .6) - 5.6), np.abs(z - 2.8) - 3.7)
    d = np.maximum(np.maximum(U(d, por), -door), -hall)
    # Crown: a bud of seven leaves.
    q = (x, y, z)
    th = np.arctan2(y, x)
    lf = lathe(q, (0, 0, 0), [(20.6, 1.5), (21.6, 2.1), (22.8, 1.75), (24.0, .9), (25.0, .08)], wave=lambda t, zz: .82 + .24 * np.abs(np.cos(t * 3.5)))
    d = U(d, lf)
    bite = ell(p, (5.2, -3.8, 14.8), (3.4, 3.2, 3.4)) + (fbm(x, y, z, 1.6, 71) - .5) * 3
    d = np.maximum(d, -bite)
    d = weather(p, d, .5, 73, .03)
    save("vk_temple", [sc.to_object("Temple", g, d, [M("vk_stone")], None, 52000, 4.0, 2.2)])


# ------------------------------------------------------------------------------- settlement
def treehouse():
    """Round hut on a braced platform that rings a trunk side: wattle walls, thatch hat, lit windows."""
    g = Grid((-3.9, -3.9, -2.4), (3.9, 3.9, 6.4), .06)
    x, y, z = p = g.p
    r = np.hypot(x, y)
    th = np.arctan2(y, x)
    n = 16
    seg = ((th / math.tau * n + 50) % 1.0) - .5
    gap = .03 * (1 - sstep(0, .05, .5 * 0 + np.abs(((y + 40) % .42) - .21) * 1.0))
    plat = np.maximum(r - 3.5, np.abs(z + .1) - .12) + gap * (np.abs(z + .1) < .2)
    rim = np.hypot(np.maximum(np.abs(r - 3.5) - .02, 0), z + .12) - .15
    rail = U(np.hypot(r - 3.4, z - 1.0) - .065, np.hypot(r - 3.4, z - .55) - .045)
    pa = seg * math.tau / n * 3.4
    rail = U(rail, np.maximum(np.hypot(r - 3.4, pa) - .075, np.abs(z - .5) - .62))
    doorgap = np.maximum(np.abs(x) - .85, 2 - y)
    rail = np.maximum(rail, -doorgap)
    walls = np.maximum(np.abs(r - 2.05) - .12, np.abs(z - 1.25) - 1.3) + (fbm(x, y, z, .5, 6) - .5) * .05
    ps = ((th / math.tau * 8 + 50.5) % 1.0) - .5
    post = np.maximum(np.hypot(r - 2.17, ps * math.tau / 8 * 2.1) - .12, np.abs(z - 1.25) - 1.35)
    band = U(np.hypot(r - 2.2, z - 2.45) - .1, np.hypot(r - 2.2, z - .1) - .1)
    door = np.maximum(np.where(z > 1.55, np.hypot(x, z - 1.55) - .55, np.abs(x) - .55), .5 - y)
    ws = ((th / math.tau * 4 + 50.5 + .125 * 0) % 1.0) - .5
    win = np.maximum(np.hypot(ws * math.tau / 4 * 2.05, z - 1.45) - .36, 1.4 - r)
    win = np.maximum(win, y - 1.3)
    walls = np.maximum(walls, -np.minimum(door, win))
    glow = np.maximum(np.abs(r - 1.93) - .04, np.minimum(np.maximum(np.hypot(ws * math.tau / 4 * 2.05, z - 1.45) - .4, y - 1.3), 9))
    frame = U(np.maximum(np.abs(np.hypot(ws * math.tau / 4 * 2.05, z - 1.45) - .38) - .06, np.maximum(np.abs(r - 2.12) - .12, y - 1.3)),
              np.maximum(np.maximum(np.abs(np.where(z > 1.55, np.hypot(x, z - 1.55) - .6, np.abs(x) - .6)) - .07, np.abs(y - 2.05) - .2), .02 - z))
    zr = (5.7 - z) / 3.5
    lay = .1 * (1 - ((z * 1.9) % 1.0))
    rr = 2.95 * np.clip(zr, 0, 1.03) ** 1.35 + lay
    roof = np.maximum((r - rr) * .62, np.maximum(2.2 - z, z - 5.75))
    roof = np.maximum(roof, -np.maximum(r - rr + .3, z - 5.0))
    roof = roof + .035 * np.sin(th * 46 + 9 * noise(x, y, z, .8, 4)) + (fbm(x, y, z, .5, 8) - .5) * .14
    fin = cone(p, (0, 0, 5.5), (.12, 0, 6.2), .16, .07)
    br = np.full_like(x, 9.0)
    for k in range(6):
        t = math.tau * (k + .5) / 6
        br = np.minimum(br, cone(p, (math.cos(t) * 3.0, math.sin(t) * 3.0, -.2), (math.cos(t) * .9, math.sin(t) * .9, -2.3), .12, .14))
    wood = U(plat, rim, rail, post, band, frame, fin, br)
    wood = wood + (noise(x, y, z, .3, 3) - .5) * .02
    d = U(wood, walls, roof, glow)
    def pick(P):
        s = np.stack([sc.sample(f, g.lo, g.res, P) for f in (wood, walls, roof, glow)], 1)
        return np.argmin(s, 1)
    save("vk_treehouse", [sc.to_object("TreeHouse", g, d, [M("vk_wood"), M("vk_plaster"), M("vk_thatch"), M("hc_glow")], pick, 30000, .1, .9)])


# ------------------------------------------------------------------------------- Sanctuary: Archive Court
def fountain():
    """Tiered fountain in a round moulded basin; a sevenfold crown on top. 9 m across, 6 m high."""
    g = Grid((-4.9, -4.9, -.3), (4.9, 4.9, 6.5), .058)
    x, y, z = p = g.p
    th = np.arctan2(y, x)
    r = np.hypot(x, y)
    step = U(np.maximum(r - 4.75, np.abs(z) - .18), np.maximum(r - 4.3, np.abs(z - .1) - .3))
    bowl = lathe(p, (0, 0, 0), [(-.3, 3.95), (.35, 3.95), (.45, 3.75), (.95, 3.8), (1.05, 4.1), (1.3, 4.12), (1.36, 4.0)])
    bowl = np.maximum(bowl, -np.maximum(r - 3.45, .35 - z))
    flute = np.maximum(np.abs(r - 3.82) - .07, np.maximum(np.abs(z - .7) - .2, np.abs(((th / math.tau * 28) % 1) - .5) - .3))
    bowl = np.maximum(bowl, -flute * .8)
    lob = lambda k, a: (lambda t, zz: 1 + a * np.abs(np.cos(t * k)))
    stem = lathe(p, (0, 0, 0), [(.2, 1.15), (.7, 1.1), (.85, .8), (1.3, .5), (1.8, .62), (2.2, .42)], wave=lob(4, .08))
    b1 = np.maximum(lathe(p, (0, 0, 0), [(2.1, .45), (2.35, 1.2), (2.7, 1.95), (2.86, 2.08), (2.94, 2.02)], wave=lob(7, .05)), -lathe(p, (0, 0, 0), [(2.58, .3), (2.8, 1.75), (3.2, 1.9)]))
    s2 = lathe(p, (0, 0, 0), [(2.5, .5), (3.0, .3), (3.4, .4), (3.75, .26)], wave=lob(4, .08))
    b2 = np.maximum(lathe(p, (0, 0, 0), [(3.7, .28), (3.95, .75), (4.2, 1.12), (4.34, 1.2), (4.4, 1.15)], wave=lob(7, .05)), -lathe(p, (0, 0, 0), [(4.12, .2), (4.3, 1.0), (4.6, 1.05)]))
    s3 = lathe(p, (0, 0, 0), [(4.0, .3), (4.5, .16), (4.9, .26), (5.15, .14)])
    crown = np.maximum(lathe(p, (0, 0, 0), [(5.1, .14), (5.35, .4), (6.1, .5), (6.35, .1)], wave=lambda t, zz: .45 + .6 * np.abs(np.cos(t * 3.5)) ** .5), -10)
    d = weather(p, U(step, bowl, stem, b1, s2, b2, s3), .13, 91, .01)
    d = U(d, crown)
    pick = lambda P: (sc.sample(crown, g.lo, g.res, P) < .02).astype(int)
    save("hc_fountain", [sc.to_object("Fountain", g, d, [M("hc_ivory"), M("hc_gold")], pick, 30000, 1.0)])


def colonnade():
    """Archive Court bay, 5 m: a pair of slender columns under one block, a round moulded arch, a parapet."""
    W = 5.0
    g = Grid((-W / 2 - .95, -.95, -.35), (W / 2 + .02, .95, 7.4), .044)
    x, y, z = p = g.p
    a, sp = 1.72, 3.75
    ax = np.abs(x)
    o = np.where(z > sp + .35, np.hypot(ax, z - sp - .35) - a, ax - a)
    body = np.maximum(box(p, (0, 0, 5.35), (W, .42, 1.35), .03), -o) + courses(x, z, 1.0, .45, .025, .022, .01, 33) * (np.abs(y) > .3)
    ang = np.arctan2(z - sp - .35, ax)
    rad = .02 * (1 - sstep(0, .04, np.abs(((ang * a) % .5) - .25)))
    mol = np.maximum(U(np.maximum(np.maximum(o - .3, -o), np.abs(y) - .5 + rad), np.hypot(o - .36, np.abs(y) - .46) - .06), sp + .3 - z)
    qx = x + W / 2
    cols = np.full_like(x, 9.0)
    for sx in (-.36, .36):
        c = (np.abs(qx) - .36, y, z)
    c = (np.abs(qx) - .36, y, z)
    cols = lathe(c, (0, 0, 0), [(.3, .36), (.42, .36), (.5, .27), (.58, .31), (.68, .245), (sp - .7, .205), (sp - .62, .25), (sp - .52, .21), (sp - .1, .36), (sp - .02, .38)],
                 wave=lambda t, zz: 1 + .07 * np.abs(np.sin(t * 4)) * sstep(sp - .55, sp - .2, zz))
    ped = U(box((qx, y, z), (0, 0, .05), (.86, .56, .4), .05), box((qx, y, z), (0, 0, sp + .12), (.86, .5, .15), .04))
    imp = np.maximum(box((qx, y, z), (0, 0, sp + .8), (.72, .42, .65), .03), -o)
    corn = U(box(p, (0, 0, 6.72), (W, .66, .1), .04), box(p, (0, 0, 6.52), (W, .54, .11), .04), box(p, (0, 0, 6.98), (W, .46, .18), .04))
    dn = (((x + 50) % .42) - .21, np.abs(y), z)
    corn = U(corn, box(dn, (0, .52, 6.36), (.11, .1, .08), .02))
    ros = np.maximum(cb.emblem(qx, z - 5.55, .42), np.abs(np.abs(y) - .43) - .06)
    d = weather(p, U(body, mol, cols, ped, imp, corn), .13, 35, .009)
    lim = ax - W / 2 - (x < 0) * .92
    d, ros = np.maximum(d, lim), np.maximum(ros, lim)
    d = U(d, ros)
    pick = lambda P: (sc.sample(ros, g.lo, g.res, P) < .015).astype(int)
    save("hc_colonnade", [sc.to_object("Colonnade", g, d, [M("hc_ivory"), M("hc_gold")], pick, 17000, 1.0)])


JOBS = {"root_arch": root_arch, "root_crawl": root_crawl, "root_drape": root_drape, "arcade": arcade2, "arcade_b": lambda: arcade2(True),
        "pillar": pillar, "bridge": bridge, "temple": temple, "treehouse": treehouse, "fountain": fountain, "colonnade": colonnade}

if __name__ == "__main__":
    for job in sys.argv[sys.argv.index("--") + 1].split(","):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        JOBS[job]()
