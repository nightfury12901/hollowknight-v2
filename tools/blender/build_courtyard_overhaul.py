"""Ruined Courtyard, stylised overhaul benchmark (2026-12): sculpted ivory-and-gold kit.

  blender -b --factory-startup --python tools/blender/build_courtyard_overhaul.py -- <job>[,<job>...]

Every piece is an original design in the Order's language (blade arches, sevenfold rays, crossguard
imposts), sculpted as a distance field (tools/blender/sculpt.py). Writes GLBs to
assets/environments/courtyard_overhaul/ and .blend sources to assets/blender_sources/courtyard_overhaul/.
Front = +Y in Blender = -Z in Godot at yaw 0. Materials hc_* are bound in courtyard_art.gd.
"""
import importlib.util
import math
import os
import random
import sys

import bpy
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import sculpt as sc
from sculpt import Grid, box, cone, cut, cyl, ell, fbm, lathe, noise, S, sstep, torus, U, weather, courses

_sp = importlib.util.spec_from_file_location("mon", os.path.join(HERE, "build_sanctuary_monuments.py"))
mon = importlib.util.module_from_spec(_sp)
_sp.loader.exec_module(mon)
MB, material = mon.MB, mon.material
OUT = os.path.join(HERE, "..", "..", "assets", "environments", "courtyard_overhaul")
SRC = os.path.join(HERE, "..", "..", "assets", "blender_sources", "courtyard_overhaul")

COL = {"hc_ivory": ("#d8c8a6", .8, 0), "hc_dark": ("#9c8c70", .85, 0), "hc_gold": ("#d09a3c", .35, .9), "hc_bronze": ("#8a6a34", .4, .85),
       "hc_steel": ("#aeb4ba", .35, .8), "hc_far": ("#cdbf9f", .9, 0), "hc_roof": ("#4c6076", .8, 0), "hc_glow": ("#ffc873", .5, 0),
       "hc_slate": ("#4a4640", .9, 0), "hc_bark": ("#5c4636", .9, 0), "hc_leaf": ("#b03020", .8, 0), "hc_ivy": ("#4c7a34", .8, 0),
       "hc_rock": ("#a89c86", .9, 0), "hc_crystal": ("#7ec8ff", .2, 0)}


def M(n):
    c, r, m = COL[n]
    return material(n, c, r, m, "#ffb050" if n == "hc_glow" else ("#58b8ff" if n == "hc_crystal" else None), 2.0)


def white(ob):
    """Parts without field shading still need the colour attribute (R=1 open, G/B=0)."""
    me = ob.data
    if not me.color_attributes:
        at = me.color_attributes.new("Col", "BYTE_COLOR", "POINT")
        at.data.foreach_set("color", np.tile(np.array([1, 0.15, 0, 1], np.float32), len(me.vertices)))
        me.color_attributes.active_color = at
    return ob


def save(name, objs):
    for o in objs:
        white(o)
    os.makedirs(OUT, exist_ok=True)
    os.makedirs(SRC, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(SRC, name + ".blend"))
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    p = os.path.join(OUT, name + ".glb")
    bpy.ops.export_scene.gltf(filepath=p, export_format="GLB", use_selection=True, export_apply=True, export_yup=True,
                              export_animations=False, export_materials="EXPORT", export_vertex_color="ACTIVE")
    print("HC", name, "tris", sum(len(q.vertices) - 2 for o in objs for q in o.data.polygons), "kb", os.path.getsize(p) // 1024)


# ---------------------------------------------------------------------------- statue
def statue():
    """The Oathkeeper: a hooded knight of the Order, 7 m, both hands on a planted greatsword."""
    g = Grid((-2.1, -1.7, -0.05), (2.1, 1.75, 7.2), 0.036)
    x, y, z = p = g.p
    ax = np.abs(x)
    m = (ax, y, z)
    folds = lambda t, h: 1 + (0.085 * np.sin(t * 11 + np.sin(h * 1.1) * 0.9) + 0.045 * np.sin(t * 23 + h * 0.8)) * sstep(3.7, 0.4, h)
    robe = lathe(p, (0, 0, 0), [(0, 1.18), (0.25, 1.12), (1.2, 0.94), (2.6, 0.78), (3.5, 0.68), (3.9, 0.66)], 1.0, 0.78, folds)
    # Tabard falling between the legs, with a pointed hem.
    tab = box(p, (0, 0.73 - 0.0, 2.1), (0.34, 0.12, 1.6), 0.05)
    tab = tab + np.maximum(0, (0.95 - z) + ax * 1.2) * 0.55 + 0.02 * np.sin(x * 26) * sstep(3.4, 1.0, z)
    # y of the tabard follows the robe outward toward the hem.
    ty = y - (0.30 * sstep(3.6, 0.3, z))
    tab = S(tab, box((x, ty, z), (0, 0.62, 2.1), (0.34, 0.1, 1.62), 0.05) + np.maximum(0, (0.85 - z) + ax * 1.1) * 0.5, 0.06)
    # Greaves showing at the front of the robe.
    leg = S(cone(m, (0.42, 0.55, 0.05), (0.40, 0.45, 1.6), 0.2, 0.27), ell(m, (0.42, 0.72, 1.55), (0.2, 0.15, 0.26)), 0.06)
    foot = ell(m, (0.44, 0.9, 0.1), (0.2, 0.42, 0.19))
    body = S(robe, S(leg, foot, 0.08), 0.05)
    # Breastplate: a keeled chest over a narrow waist.
    chest = S(ell(p, (0, 0.02, 4.75), (0.86, 0.56, 0.78)), ell(p, (0, 0.02, 4.05), (0.64, 0.46, 0.55)), 0.18)
    chest = np.maximum(chest, (y * 0.93 + ax * 0.34) - 0.56)      # two planes meeting in a keel
    lame = ((z + ax * 0.32 - 3.9) % 0.2) / 0.2
    chest = chest - 0.03 * (1 - lame) * sstep(4.52, 4.46, z + ax * 0.32) * (y > 0)
    chest = S(chest, np.maximum(np.abs(chest) - 0.035, np.abs(z - 5.12 + ax * 0.25) - 0.05), 0.02)
    fauld = lathe(p, (0, 0, 0), [(3.1, 0.92), (3.32, 0.86), (3.34, 0.80), (3.55, 0.76), (3.57, 0.71), (3.8, 0.66)], 1.0, 0.8,
                  lambda t, h: 1 + 0.03 * np.cos(t * 12))
    # Layered pauldrons.
    pa = 9.0
    for i, (dx, dz, r) in enumerate(((0.0, 0.0, 0.52), (0.13, -0.24, 0.47), (0.22, -0.48, 0.41))):
        shell = ell(m, (0.92 + dx, 0.0, 5.18 + dz), (r, r * 1.05, r * 0.72))
        pa = np.minimum(pa, np.maximum(shell, (4.98 + dz) - z - (ax - 0.9) * -0.25))
    pa = pa - 0.02 * np.exp(-((y) / 0.05) ** 2)
    # Arms come forward to the pommel.
    arm = S(cone(m, (1.0, 0.0, 4.95), (1.16, 0.42, 3.98), 0.27, 0.23), cone(m, (1.16, 0.42, 3.98), (0.2, 1.08, 4.02), 0.23, 0.15), 0.06)
    slv = cone(m, (1.13, 0.40, 3.9), (0.62, 0.8, 3.86), 0.33, 0.27) + 0.03 * np.sin((x + z) * 20)
    vam = cone(m, (0.72, 0.72, 4.0), (0.34, 0.99, 4.02), 0.235, 0.185)
    elbow = ell(m, (1.2, 0.42, 4.0), (0.25, 0.27, 0.27))
    hand = U(ell(p, (0.09, 1.12, 4.1), (0.24, 0.18, 0.135)), ell(p, (-0.07, 1.14, 3.93), (0.24, 0.18, 0.13)))
    hand = hand + 0.018 * np.cos(x * 52) * (y > 1.15)
    arms = U(S(arm, slv, 0.05), vam, elbow, hand)
    # Head within a deep hood; the face is a calm mask in shadow.
    face = ell(p, (0, 0.10, 5.98), (0.25, 0.3, 0.38))
    face = S(face, cone(p, (0, 0.36, 6.06), (0, 0.44, 5.92), 0.035, 0.055), 0.05)
    face = S(face, ell(m, (0.0, 0.33, 6.13), (0.2, 0.07, 0.035)), 0.04)
    face = cut(face, ell(m, (0.105, 0.43, 6.05), (0.075, 0.08, 0.04)), 0.03)
    face = S(face, ell(p, (0, 0.34, 5.79), (0.1, 0.05, 0.028)), 0.025)
    hood = S(ell(p, (0, -0.04, 6.1), (0.5, 0.56, 0.62)), cone(p, (0, 0.1, 6.35), (0, 0.42, 6.42), 0.34, 0.12), 0.18)
    hood = S(hood, ell(p, (0, -0.42, 5.75), (0.42, 0.4, 0.4)), 0.2)
    opening = S(ell(p, (0, 0.52, 5.98), (0.31, 0.5, 0.47)), cone(p, (0, 0.5, 6.2), (0, 0.62, 6.42), 0.2, 0.05), 0.08)
    hood = cut(hood, opening, 0.05) + 0.012 * np.sin((y * 1.2 + z) * 22) * (y < 0.25)
    head = U(hood, face)
    # Mantle over the shoulders, open at the front.
    mant = lathe(p, (0, -0.03, 0), [(4.75, 1.02), (5.05, 0.93), (5.35, 0.66), (5.6, 0.45), (5.75, 0.38)], 1.0, 0.72,
                 lambda t, h: 1 + 0.045 * np.sin(t * 13 + h * 3) * sstep(5.7, 4.8, h))
    mant = mant + 0.35 * np.maximum(0, (4.95 - z) + 0.35 * np.sin(np.arctan2(y, x) * 3))
    # Cloak: a heavy shell down the back.
    th = np.arctan2(x, -y)
    rr = np.interp(z, [0, 0.3, 2, 4, 5.3, 5.6], [1.58, 1.5, 1.24, 1.02, 0.86, 0.6]).astype(np.float32)
    rr = rr * (1 + (0.075 * np.sin(th * 10 + np.sin(z * 0.9)) + 0.03 * np.sin(th * 21 + 1)) * sstep(5.2, 1.0, z))
    clk = np.abs(np.hypot(x, y / 0.86) - rr) * 0.8 - 0.055
    lim = 1.72 + 0.12 * np.sin(z * 1.7)
    clk = np.maximum(clk, np.maximum((np.abs(th) - lim) * 0.9, np.maximum(z - 5.5, 0.0 - z)))
    hem = fbm(x, y, z, 0.4, 4)
    clk = np.maximum(clk, (0.12 + 0.5 * np.maximum(0, hem - 0.55)) - z)
    armour = U(chest, fauld, pa)
    belt = torus((x, y / 0.8, z), (0, 0, 3.86), 0.68, 0.075)
    buckle = np.maximum(np.hypot(x, z - 3.86) - 0.2, np.abs(y - 0.58) - 0.1)
    clasp = np.maximum(np.hypot(ax - 0.5, z - 5.14) - 0.11, np.abs(y - 0.47) - 0.07)
    gold = U(belt, buckle, clasp)
    d = U(S(body, tab, 0.03), armour, arms, head, S(mant, clk, 0.06), gold)
    d = weather(p, d, 0.07, 21, 0.006)
    trim_f = lambda P: ((np.abs(P[:, 2] - 0.0) < -1))

    def pick(P):
        gx = sc.sample(gold, g.lo, g.res, P)
        r = np.hypot(P[:, 0], P[:, 1] / 0.72)
        band = (np.abs(P[:, 2] - 4.98 + 0.02 * np.sin(np.arctan2(P[:, 1], P[:, 0]) * 3)) < 0.0)
        shp = (np.abs(P[:, 0]) > 1.02) & (sc.sample(pa, g.lo, g.res, P) < 0.03) & (((P[:, 2] - 4.70) % 0.24) < 0.055)
        return np.where((gx < 0.022) | shp | band, 1, 0)
    ob = sc.to_object("Oathkeeper", g, d, [M("hc_ivory"), M("hc_gold")], pick, 46000, 1.6, 1.0)
    # Greatsword, planted point-down before him.
    b = MB()
    yb = 1.14
    prof = [(-0.17, 3.42), (0.17, 3.42), (0.15, 0.55), (0.0, 0.02), (-0.15, 0.55)]
    b.prism(prof, 0.05, (0, yb, 0), M("hc_steel"))
    b.prism([(q * 0.42, 0.25 + zz * 0.9) for q, zz in prof], 0.085, (0, yb, 0), M("hc_steel"))
    for s in (-1, 1):
        b.prism([(0, 3.36), (s * 0.5, 3.44), (s * 0.78, 3.66), (s * 0.7, 3.42), (s * 0.45, 3.28), (0, 3.2)][::s], 0.13, (0, yb, 0), M("hc_gold"))
    b.ball(0.13, (0, yb, 3.34), M("hc_gold"), (1, 0.8, 1))
    b.lathe([(0.055, 3.4), (0.07, 3.8), (0.055, 4.25)], (0, yb, 0), M("hc_bronze"), 10)
    b.ball(0.12, (0, yb, 4.32), M("hc_gold"), (1, 0.7, 1))
    save("hc_statue", [ob, b.build("Greatsword")])


def emblem(ax_, z_, r):
    """The Order's mark as a 2D field: an upright blade in a ring with three rays each side."""
    x, z = np.abs(ax_) / r, z_ / r
    blade = np.maximum(x * 5.2 + np.abs(z + 0.05) * 0.9 - 0.82, -9)
    guard = np.maximum(np.abs(z - 0.38 + x * 0.22) - 0.055, x - 0.42)
    ring = np.abs(np.hypot(x, z) - 0.93) - 0.06
    out = np.minimum(np.minimum(blade * 0.18, guard), ring)
    for a in (28, 52, 78):
        t = math.radians(a)
        u, v = x * math.sin(t) + z * math.cos(t), x * math.cos(t) - z * math.sin(t)
        out = np.minimum(out, np.maximum(np.abs(v) - 0.05 * (1.15 - u) * 1.6, np.maximum(0.5 - u, u - 0.8)))
    return out * r


def plinth():
    """Tiered statue base, 4.4 m square, 2.3 m high, the Order's mark on each face."""
    g = Grid((-2.4, -2.4, -0.4), (2.4, 2.4, 2.45), 0.034)
    x, y, z = p = g.p
    j = courses(x + 0.3, y, 1.15, 1.1, 0.03, 0.03, 0.012, 5)
    d = U(box(p, (0, 0, -0.05), (2.25, 2.25, 0.35), 0.07) + j, box(p, (0, 0, 0.45), (1.92, 1.92, 0.22), 0.06) + j)
    die = box(p, (0, 0, 1.3), (1.42, 1.42, 0.85), 0.06)
    for u, v in ((x, y), (y, x)):
        rec = np.maximum(np.maximum(np.abs(u) - 1.05, np.abs(z - 1.32) - 0.5), 1.34 - np.abs(v))
        die = cut(die, rec, 0.02)
    mould = U(box(p, (0, 0, 0.72), (1.62, 1.62, 0.09), 0.08), box(p, (0, 0, 2.02), (1.56, 1.56, 0.07), 0.06), box(p, (0, 0, 2.2), (1.72, 1.72, 0.13), 0.05))
    em = 9.0
    for u, v in ((x, y), (y, x)):
        em = np.minimum(em, np.maximum(emblem(u, z - 1.32, 0.44), np.maximum(np.abs(v) - 1.41, 1.2 - np.abs(v))))
    d = weather(p, U(d, die, mould), 0.16, 31)
    d = U(d, em)
    pick = lambda P: np.where(sc.sample(em, g.lo, g.res, P) < 0.02, 1, 0)
    save("hc_plinth", [sc.to_object("Plinth", g, d, [M("hc_ivory"), M("hc_gold")], pick, 26000, 0.8)])


# ---------------------------------------------------------------------------- arches
def opening(x, z, a, spring, c):
    """Blade arch: straight jambs to the spring, then two arcs meeting in a point."""
    R = a + c
    ax = np.abs(x)
    arc = np.hypot(ax + c, z - spring) - R
    return np.where(z > spring, arc, ax - a)


def cluster(p, cx, h, w=0.55, sh=0.17):
    """Clustered pier with moulded base and a leafed capital under a crossguard impost."""
    x, y, z = p
    q = (x - cx, y, z)
    core = box(q, (0, 0, h * 0.5), (w * 0.8, w * 0.8, h * 0.5), 0.1)
    for ang in range(8):
        t = ang * math.pi / 4
        r = w * (1.0 if ang % 2 == 0 else 1.06)
        core = np.minimum(core, cyl(q, (math.cos(t) * r, math.sin(t) * r, 0), sh, h, 0.02))
    ang = np.arctan2(q[1], q[0])
    base = U(box(q, (0, 0, 0.2), (w + 0.34, w + 0.34, 0.24), 0.05), lathe(q, (0, 0, 0), [(0.4, w + 0.36), (0.55, w + 0.33), (0.62, w + 0.22), (0.72, w + 0.27), (0.86, w + 0.18)]))
    neck = torus(q, (0, 0, h - 0.85), w + 0.14, 0.055)
    cap = lathe(q, (0, 0, 0), [(h - 0.85, w + 0.1), (h - 0.5, w + 0.17), (h - 0.18, w + 0.42)], wave=lambda t, zz: 1 + 0.06 * np.abs(np.sin(t * 6)) * sstep(h - 0.85, h - 0.3, zz))
    aba = box(q, (0, 0, h - 0.06), (w + 0.45, w + 0.4, 0.13), 0.04)
    return U(core, base, neck, cap, aba), neck


def arcade(name, broken=False, W=6.0, a=2.05, spring=4.1, c=0.9, top=8.1, th=0.46, res=0.045, tris=26000, seed=41):
    """One 6 m bay, pier at the left end (x = -3). Chain them; finish with hc_pier."""
    g = Grid((-W / 2 - 1.15, -1.15, -0.3), (W / 2 + 0.02, 1.15, top + 1.0), res)
    x, y, z = p = g.p
    pr, neck = cluster(p, -W / 2, spring)
    o = opening(x, z, a, spring, c)
    wall = np.maximum(box(p, (0, 0, (top + spring) / 2 - 0.05), (W / 2, th, (top - spring) / 2 + 0.05), 0.02), -o)
    ji = courses(x, z, 1.15, 0.5, 0.028, 0.028, 0.014, seed)
    wall = wall + ji * (np.abs(y) > th - 0.12)
    # Three orders of archivolt, radially jointed.
    ang = np.arctan2(z - spring, np.abs(x) + c)
    rad = 0.02 * (1 - sstep(0, 0.045, np.abs(((ang * (a + c)) % 0.62) - 0.31)))
    arch = np.maximum(np.maximum(o - 0.42, -o), np.abs(y) - 0.60 + rad)
    arch = U(arch, np.maximum(np.maximum(np.abs(o - 0.14) - 0.09, spring - 0.1 - z), np.abs(y) - 0.69), np.hypot(o - 0.47, np.abs(y) - 0.56) - 0.075)
    arch = np.maximum(arch, spring - 0.12 - z)
    arch = np.maximum(arch, np.abs(x) - W / 2)
    # Cornice on corbels, a sunk roundel with the Order's mark over each pier.
    corn = U(box(p, (0, 0, top + 0.12), (W / 2, th + 0.3, 0.14), 0.04), box(p, (0, 0, top - 0.1), (W / 2, th + 0.16, 0.1), 0.05), box(p, (0, 0, top + 0.42), (W / 2, th + 0.1, 0.2), 0.04))
    cu = ((x + 100) % 0.75) - 0.375
    corn = U(corn, box((cu, np.abs(y), z), (0, th + 0.12, top - 0.32), (0.12, 0.15, 0.16), 0.05))
    ex = np.abs(x) - W / 2
    disc = np.hypot(ex, z - (spring + 2.55))
    ros = U(np.hypot(disc - 0.62, np.abs(y) - th) - 0.08, np.maximum(emblem(ex, z - (spring + 2.55), 0.5), np.abs(np.abs(y) - th) - 0.07))
    ros = np.maximum(ros, np.abs(x) - W / 2)
    d = U(pr, wall, arch, corn)
    if broken:
        line = 5.0 + 1.5 * np.sin(x * 0.9 + 2.1) + (fbm(x, y, z, 1.1, 77) - 0.5) * 3.4 - x * 0.35
        rip = z - line
        d, ros = np.maximum(d, rip * 0.7), np.maximum(ros, rip)
    d = weather(p, d, 0.2, seed)
    d = U(d, ros)
    pick = lambda P: np.where((sc.sample(ros, g.lo, g.res, P) < 0.02) | (sc.sample(neck, g.lo, g.res, P) < 0.012), 1, 0)
    save(name, [sc.to_object("Bay", g, d, [M("hc_ivory"), M("hc_gold")], pick, tris, 1.2)])


def pier():
    g = Grid((-1.2, -1.2, -0.3), (1.2, 1.2, 5.6), 0.034)
    p = g.p
    d, neck = cluster(p, 0, 4.1)
    snap = p[2] - (4.6 + 0.8 * (fbm(*p, size=0.5, seed=8) - 0.5))
    stub = box(p, (0, 0, 4.6), (0.5, 0.46, 0.7), 0.04)
    d = np.maximum(U(d, stub), snap)
    d = weather(p, d, 0.16, 43)
    pick = lambda P: np.where(sc.sample(neck, g.lo, g.res, P) < 0.012, 1, 0)
    save("hc_pier", [sc.to_object("Pier", g, d, [M("hc_ivory"), M("hc_gold")], pick, 14000)])


def aqueduct(name="hc_aqueduct", broken=False):
    """Two-tier aqueduct bay, 8 m long, 15 m high, 2.2 m deep; the channel runs along the top."""
    W = 8.0
    g = Grid((-W / 2, -1.75, -0.4), (W / 2, 1.75, 15.2), 0.075)
    x, y, z = p = g.p
    o1, o2 = opening(x, z, 2.9, 4.4, 0.7), opening(x, z - 9.0, 1.35 * 1.0, 2.0, 0.6)
    o2 = opening(((x + 100) % 4.0) - 2.0, z - 9.0, 1.4, 2.1, 0.45)
    t1, t2 = 1.15, 0.9
    low = np.maximum(box(p, (0, 0, 4.3), (W / 2 + 1, t1, 4.5), 0.05), -o1)
    up = np.maximum(box(p, (0, 0, 11.4), (W / 2 + 1, t2, 2.6), 0.05), -o2)
    j = courses(x, z, 1.3, 0.6, 0.04, 0.045, 0.028, 51)
    low, up = low + j, up + j
    ang = np.arctan2(z - 4.4, np.abs(x) + 0.7)
    rad = 0.035 * (1 - sstep(0, 0.07, np.abs(((ang * 3.6) % 0.7) - 0.35)))
    vs = np.maximum(np.maximum(o1 - 0.55, -o1), np.maximum(np.abs(y) - t1 - 0.13 + rad, 4.3 - z))
    v2 = np.maximum(np.maximum(o2 - 0.3, -o2), np.maximum(np.abs(y) - t2 - 0.1, 11.0 - z))
    str1 = U(box(p, (0, 0, 8.85), (W, t1 + 0.28, 0.16), 0.05), box(p, (0, 0, 4.25), (W, t1 + 0.2, 0.14), 0.05))
    str1 = np.maximum(str1, -(o1 + 0.25))
    chan = cut(box(p, (0, 0, 14.4), (W, t2 + 0.3, 0.62), 0.06) + j, box(p, (0, 0, 14.75), (W * 2, t2 - 0.25, 0.65), 0.05))
    foot = np.maximum(box(p, (0, 0, 0.2), (W, t1 + 0.3, 0.55), 0.06) + j, -(o1 + 0.3))
    but = box((np.abs(x), np.abs(y), z), (W / 2, t1 + 0.1, 3.4), (0.55, 0.4, 3.6), 0.08) + np.maximum(0, z - 6.2) * 0.25
    d = U(low, up, vs, v2, str1, chan, foot, but)
    if broken:
        line = 9.0 - x * 1.25 + (fbm(x, y, z, 1.8, 87) - 0.5) * 7
        d = np.maximum(d, (z - line) * 0.55)
    d = weather(p, d, 0.34, 53, 0.02)
    save(name, [sc.to_object("Aqueduct", g, d, [M("hc_ivory")], None, 30000, 2.0, 1.6)])


def ruin_arch():
    """Free-standing gate of the Order, one shoulder fallen: 8 m clear, 12 m high."""
    g = Grid((-6.2, -1.7, -0.4), (6.2, 1.7, 12.4), 0.062)
    x, y, z = p = g.p
    a, spring, c = 3.1, 4.6, 1.6
    o = opening(x, z, a, spring, c)
    m = (np.abs(x), y, z)
    prs, neck = cluster(m, a + 0.75, spring, 0.8, 0.22)
    body = np.maximum(box(p, (0, 0, 7.6), (a + 1.7, 0.75, 3.6), 0.06), -o) + courses(x, z, 1.3, 0.62, 0.035, 0.035, 0.02, 61)
    ang = np.arctan2(z - spring, np.abs(x) + c)
    rad = 0.03 * (1 - sstep(0, 0.06, np.abs(((ang * 4.9) % 0.8) - 0.4)))
    arch = np.maximum(np.maximum(o - 0.6, -o), np.abs(y) - 0.95 + rad)
    arch = np.maximum(U(arch, np.hypot(o - 0.68, np.abs(y) - 0.86) - 0.11, np.maximum(np.abs(o - 0.2) - 0.12, np.abs(y) - 1.08)), spring - 0.12 - z)
    corn = U(box(p, (0, 0, 11.1), (a + 2.0, 1.1, 0.18), 0.05), box(p, (0, 0, 10.8), (a + 1.85, 0.95, 0.14), 0.05))
    em = np.maximum(emblem(x, z - 9.95, 0.72), np.abs(np.abs(y) - 0.78) - 0.09)
    line = 11.9 - np.maximum(0, x - 0.9) * 2.3 + (fbm(x, y, z, 1.3, 97) - 0.5) * 3.2
    rip = (z - np.maximum(line, 3.4 + (fbm(x, y, z, 0.8, 98) - 0.5) * 2)) * 0.6
    d = weather(p, np.maximum(U(prs, body, arch, corn), rip), 0.28, 63, 0.016)
    em = np.maximum(em, rip)
    d = U(d, em)
    pick = lambda P: np.where((sc.sample(em, g.lo, g.res, P) < 0.03) | (sc.sample(neck, g.lo, g.res, P) < 0.015), 1, 0)
    save("hc_ruin_arch", [sc.to_object("RuinArch", g, d, [M("hc_ivory"), M("hc_gold")], pick, 42000, 1.6, 1.4)])


# ---------------------------------------------------------------------------- terrace, basin, props
def terrace():
    g = Grid((-2.0, -0.75, -0.4), (2.0, 0.75, 2.7), 0.04)
    x, y, z = p = g.p
    j = courses(x, z, 1.1, 0.48, 0.03, 0.035, 0.022, 71)
    d = box(p, (0, 0, 0.8), (2.6, 0.36, 1.25), 0.05) + j
    d = U(d, box(p, (0, 0, 2.02), (2.6, 0.52, 0.12), 0.05), box(p, (0, 0, 0.1), (2.6, 0.5, 0.34), 0.07) + j)
    pil = U(box(p, (0, -0.0, 1.0), (0.32, 0.5, 1.1), 0.05), box(p, (0, 0, 2.2), (0.42, 0.55, 0.16), 0.05), lathe(p, (0, 0, 0), [(2.35, 0.16), (2.42, 0.28), (2.52, 0.24), (2.6, 0.05)]))
    d = weather(p, U(d, pil), 0.2, 73)
    save("hc_terrace", [sc.to_object("Terrace", g, d, [M("hc_ivory")], None, 11000, 0.8)])


def stairs():
    """Seven worn steps, 5 m wide, climbing 2.1 m toward -Y, with low cheek walls."""
    g = Grid((-3.3, -2.9, -0.35), (3.3, 0.6, 2.9), 0.045)
    x, y, z = p = g.p
    d = 9.0
    for i in range(7):
        h = 0.3 * (i + 1)
        yy = -0.38 * i
        sag = 0.045 * np.exp(-(x / 1.3) ** 2)
        b = box(p, (0, yy - 1.6, h / 2 - 0.2), (2.5, 1.62, h / 2 + 0.2), 0.045) + sag
        ex = ((x + 0.7 * (i % 3) + 50) % 1.7) - 0.85
        b = b + 0.03 * (1 - sstep(0, 0.05, 0.85 - np.abs(ex)))
        d = np.minimum(d, b)
    ck = box((np.abs(x), y, z), (2.82, -1.35, 0.9), (0.3, 1.5, 1.25), 0.06) + np.maximum(0, z - (0.75 - y * 0.78)) * 0.55
    post = U(box((np.abs(x), y, z), (2.82, 0.05, 0.6), (0.38, 0.38, 0.85), 0.05), lathe((np.abs(x) - 2.82, y - 0.05, z), (0, 0, 0), [(1.4, 0.3), (1.5, 0.38), (1.62, 0.3), (1.8, 0.03)]))
    d = weather(p, U(d, ck, post), 0.2, 75)
    save("hc_stairs", [sc.to_object("Stairs", g, d, [M("hc_ivory")], None, 20000, 0.6)])


def basin():
    """Round pool rim, 5 m radius, 0.85 m high, moulded and petalled."""
    g = Grid((-5.7, -5.7, -0.25), (5.7, 5.7, 1.15), 0.05)
    x, y, z = p = g.p
    r, t = np.hypot(x, y), np.arctan2(y, x)
    q = (r - 5.0, np.zeros_like(r), z)
    pet = 0.06 * np.abs(np.sin(t * 21))
    d = U(box(q, (0, 0, 0.35), (0.3, 1, 0.42), 0.06) - pet * (r > 5) * sstep(0.7, 0.25, z), box(q, (0, 0, 0.82), (0.46, 1, 0.1), 0.07), box(q, (0.05, 0, 0.0), (0.5, 1, 0.2), 0.05))
    d = d + 0.03 * (1 - sstep(0, 0.05, np.abs(((t * 14 / math.pi) % 1) - 0.5) * 1.1)) * (z > 0.68)
    d = np.minimum(d, box(p, (0, 0, -0.1), (5, 5, 0.1), 0.02) + np.maximum(0, r - 5) * 9)
    save("hc_basin", [sc.to_object("Basin", g, weather(p, d, 0.16, 81), [M("hc_ivory")], None, 26000, 0.5)])


def brazier():
    g = Grid((-0.95, -0.95, -0.12), (0.95, 0.95, 1.95), 0.02)
    x, y, z = p = g.p
    flute = lambda t, h: 1 - 0.07 * np.abs(np.sin(t * 6))
    d = U(box(p, (0, 0, 0.02), (0.55, 0.55, 0.14), 0.04), box(p, (0, 0, 0.24), (0.44, 0.44, 0.09), 0.035),
          lathe(p, (0, 0, 0), [(0.3, 0.36), (0.42, 0.25), (0.95, 0.2), (1.08, 0.27)], wave=flute), torus(p, (0, 0, 1.08), 0.25, 0.06))
    bowl = lathe(p, (0, 0, 0), [(1.1, 0.2), (1.2, 0.45), (1.38, 0.68), (1.62, 0.78)], wave=lambda t, h: 1 + 0.05 * np.abs(np.sin(t * 7)) * sstep(1.62, 1.2, h))
    rim = torus(p, (0, 0, 1.62), 0.76, 0.075)
    bowl = cut(U(bowl, rim), ell(p, (0, 0, 1.78), (0.68, 0.68, 0.36)), 0.02)
    coal = ell(p, (0, 0, 1.42), (0.62, 0.62, 0.15)) + (noise(*p, size=0.13, seed=3) - 0.5) * 0.12
    d = U(weather(p, U(d, bowl), 0.07, 83, 0.005), coal)
    pick = lambda P: np.where(sc.sample(coal, g.lo, g.res, P) < 0.015, 2, np.where(sc.sample(rim, g.lo, g.res, P) < 0.012, 1, 0))
    save("hc_brazier", [sc.to_object("Brazier", g, d, [M("hc_ivory"), M("hc_gold"), M("hc_slate")], pick, 9000, 0.5, 0.5)])


def fragments():
    """Fallen pieces: a carved block, a column drum, a capital, an arch stone."""
    g = Grid((-1.0, -0.8, -0.1), (1.0, 0.8, 1.1), 0.026)
    p = g.p
    x, y, z = p
    dv = [("hc_frag_block", U(box(p, (0, 0, 0.45), (0.8, 0.5, 0.45), 0.05), box(p, (0, 0, 0.8), (0.88, 0.58, 0.09), 0.04))),
          ("hc_frag_drum", lathe((z - 0.52, y, x + 0.7), (0, 0, 0), [(0, 0.52), (1.4, 0.5)], wave=lambda t, h: 1 - 0.07 * np.abs(np.sin(t * 7)))),
          ("hc_frag_cap", U(lathe(p, (0, 0, 0), [(0, 0.38), (0.35, 0.44), (0.7, 0.68)], wave=lambda t, h: 1 + 0.08 * np.abs(np.sin(t * 6)) * sstep(0, 0.6, h)), box(p, (0, 0, 0.8), (0.72, 0.68, 0.12), 0.04))),
          ("hc_frag_arch", np.maximum(np.maximum(np.abs(np.hypot(x, z + 1.6) - 2.2) - 0.32, np.abs(y) - 0.42), np.abs(x) - 0.75 + (z * 0.1)))]
    for i, (nm, d) in enumerate(dv):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        rip = -(z + 1.5 * x * (1 if i % 2 else -1) + 0.75 + (fbm(x, y, z, 0.45, 60 + i) - 0.5) * 1.2)
        d = np.maximum(d, rip * 0.6)
        save(nm, [sc.to_object(nm, g, weather(p, d, 0.16, 90 + i), [M("hc_ivory")], None, 3500, 0.4, 0.5)])


def rocks():
    """Boulders: big planar facets with softened arrises, layered like the valley's limestone."""
    for i in range(4):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        rs = np.random.RandomState(200 + i)
        g = Grid((-1.5, -1.5, -0.5), (1.5, 1.5, 1.9), 0.042)
        x, y, z = p = g.p
        d = ell(p, (0, 0, 0.3), (1.25, 1.1, 1.05 + 0.25 * (i % 2)))
        for k in range(15):
            n = rs.randn(3)
            n[2] = abs(n[2]) * 0.8
            n /= np.linalg.norm(n)
            d = -S(-d, -(x * n[0] + y * n[1] + (z - 0.3) * n[2] - rs.uniform(0.62, 1.0)), 0.05)
        lay = 0.035 * sstep(0.38, 0.5, np.abs(((z + x * 0.3 + fbm(x, y, z, 1.0, 5) * 0.5) / 0.85) % 1 - 0.5))
        d = d + lay + (fbm(x, y, z, 0.4, 30 + i) - 0.5) * 0.07
        save("hc_rock_%d" % i, [sc.to_object("Rock", g, d, [M("hc_rock")], None, 3200, 0.5, 0.7)])


def armillary():
    """The beacon's cage: seven bronze rings about a captive light, 4.4 m across."""
    b = MB()
    br, go = M("hc_bronze"), M("hc_gold")
    rnd = random.Random(4)
    for R, rot, r in ((2.2, (90, 0, 0), .1), (2.2, (0, 0, 0), .1), (2.05, (23, 14, 0), .07), (1.86, (66, 0, 40), .06), (1.7, (80, 0, 105), .06), (1.52, (38, 52, 0), .05), (1.32, (-40, 20, 0), .05)):
        b.torus(R, r, (0, 0, 0), go if r > .09 else br, rot, 72, 8)
        if r > .09:
            b.torus(R + .14, .03, (0, 0, 0), br, rot, 72, 6)
    from mathutils import Euler, Vector
    for i in range(28):
        a = math.tau * i / 28
        b.box((.05, .16, .1 if i % 4 else .24), (2.34 * math.cos(a), 0, 2.34 * math.sin(a)), go, (0, -math.degrees(a), 0))
    b.limb((0, 0, -2.9), (0, 0, 2.75), .06, .05, br)
    b.lathe([(.02, 2.7), (.16, 2.95), (.03, 3.6)], (0, 0, 0), go, 8)
    b.lathe([(.55, -3.3), (.4, -3.1), (.2, -2.95), (.34, -2.75), (.16, -2.4)], (0, 0, 0), br, 20)
    for s in range(4):
        a = math.tau * (s + .5) / 4
        b.limb((.42 * math.cos(a), .42 * math.sin(a), -3.1), (1.5 * math.cos(a), 1.5 * math.sin(a), -1.72), .09, .06, br)
    b.lathe([(.02, -.75), (.42, -.05), (.34, .28), (.02, .85)], (0, 0, 0), M("hc_glow"), 7, smooth=False)
    save("hc_armillary", [b.build("Armillary")])


# ---------------------------------------------------------------------------- far cathedral
def cathedral():
    """The Cathedral of the Seven on the south ridge: 90 m wide, 128 m to the crossing spire."""
    b = MB()
    st, rf, gl, dk, go = M("hc_far"), M("hc_roof"), M("hc_glow"), M("hc_slate"), M("hc_gold")

    def pinn(x, y, z, w, h):
        b.box((w, w, h * .35), (x, y, z + h * .17), st)
        b.box((w * 1.25, w * 1.25, w * .2), (x, y, z + h * .36), st)
        b.lathe([(w * .62, 0), (w * .2, h * .4), (.03, h * .68)], (x, y, z + h * .37), st, 8, smooth=False)

    def lancet(x, y, z, w, h, axis="y", s=1, glow=True):
        o = [(-w / 2, 0), (w / 2, 0), (w / 2, h * .68), (w * .3, h * .87), (0, h), (-w * .3, h * .87), (-w / 2, h * .68)]
        big = [(px * 1.35, pz * 1.07 - h * .03) for px, pz in o]
        rot = (0, 0, 0) if axis == "y" else (0, 0, 90)
        off = lambda e: (x, y + s * e, z) if axis == "y" else (x + s * e, y, z)
        b.prism(big, .5, off(0.05), st, rot)
        b.prism(o, .5, off(0.16), gl if glow else dk, rot)
        for q in (-.17, .17):
            pp = off(.45)
            b.box((w * .07, .2, h * .8) if axis == "y" else (.2, w * .07, h * .8), (pp[0] + (q * w if axis == "y" else 0), pp[1] + (0 if axis == "y" else q * w), z + h * .42), st)

    def gable(x, y, z, w, h, d, m, rot=0):
        b.prism([(-w / 2, 0), (w / 2, 0), (0, h)], d, (x, y, z), m, (0, 0, rot))

    # Nave, aisles, transepts.
    b.box((22, 76, 44), (0, -38, 22), st)
    gable(0, -38, 44, 23.5, 17, 76, rf)
    b.box((44, 70, 22), (0, -40, 11), st)
    for s in (-1, 1):
        b.prism([(s * 11, 30), (s * 22.6, 22), (s * 11, 22)][::s], 70, (0, -40, 0), rf)
    b.box((70, 18, 42), (0, -46, 21), st)
    gable(0, -46, 42, 19.5, 15, 70, rf, 90)
    for s in (-1, 1):
        lancet(s * 35, -46, 14, 7, 22, "x", s)
        for q in (-1, 1):
            pinn(s * 34.4, -46 + q * 8.4, 42, 2.6, 15)
        for i in range(6):
            y = -8 - i * 11.0
            if abs(y + 46) > 11:
                lancet(s * 11, y - 5, 28, 3.6, 13, "x", s)
                lancet(s * 22, y - 5, 6, 4.2, 12, "x", s)
            b.box((3.2, 2.4, 30), (s * 25, y, 15), st)
            pinn(s * 25, y, 30, 2.5, 13)
            n = 9
            for k in range(n):      # flying buttress, a rising quarter arc
                t0, t1 = k / n, (k + 1) / n
                f = lambda t: (s * (24.5 - 13.5 * t), y, 25 + 13 * math.sin(t * math.pi / 2))
                b.limb(f(t0), f(t1), 1.0, 1.0, st, 6)
    # North front: two unequal towers, portal, rose.
    for s, H in ((-1, 74), (1, 60)):
        x = s * 18.5
        b.box((15, 15, H), (x, -3, H / 2), st)
        for zc in (17, 36, 54, H):
            if zc <= H:
                b.box((16.6, 16.6, 1.1), (x, -3, zc), st)
        for cx in (-1, 1):
            for cy in (-1, 1):
                b.box((3, 3, H - 4), (x + cx * 7.3, -3 + cy * 7.3, H / 2 - 2), st)
                pinn(x + cx * 7.0, -3 + cy * 7.0, H - 4, 2.7, 17)
        for zc, h in ((20, 13), (39, 13), (57, 14)):
            if zc + h < H:
                for q in (-2.9, 2.9):
                    lancet(x + q, 4.5, zc, 3.3, h, "y", 1)
                    for sx in (-1, 1):
                        lancet(x + sx * 7.5, -3 + q, zc, 3.3, h, "x", sx)
        if s < 0:
            b.lathe([(7.6, 0), (3.2, 22), (.15, 46)], (x, -3, H), rf, 8, smooth=False)
            b.lathe([(8.0, 0), (7.4, 2)], (x, -3, H), st, 8, smooth=False)
            b.lathe([(.3, 45), (1.1, 47), (.1, 53)], (x, -3, H), go, 8)
            for a in range(4):
                t = math.radians(45 + 90 * a)
                lancet(x + 5.4 * math.cos(t) * 0, -3 + 5.8, H + 2, 2.6, 8) if a == 0 else None
        else:       # the broken tower: a ragged crown
            for k in range(9):
                t = math.tau * k / 9
                b.box((5, 5, 5 + (k * 37 % 11)), (x + 5 * math.cos(t), -3 + 5 * math.sin(t), H + 2), st, (4 * math.sin(k), 5 * math.cos(k * 2), 20 * k))
    b.box((24, 6, 50), (0, 1, 25), st)
    gable(0, 1, 50, 24, 20, 6, st)
    gable(0, 4.1, 53, 15, 12.5, .5, dk)
    pinn(0, 1, 69, 2.4, 12)
    b.torus(8.4, .85, (0, 4.2, 36), st, (90, 0, 0), 48, 8)
    b.torus(7.1, .4, (0, 4.4, 36), go, (90, 0, 0), 48, 6)
    b.lathe([(7.4, 0), (7.4, .5)], (0, 3.9, 36), gl, 40, rot=(-90, 0, 0))
    for k in range(14):
        a = math.tau * k / 14
        b.limb((1.6 * math.cos(a), 4.5, 36 + 1.6 * math.sin(a)), (7.4 * math.cos(a), 4.5, 36 + 7.4 * math.sin(a)), .2, .26, st, 6)
        b.torus(1.25, .17, (5.3 * math.cos(a + .224), 4.5, 36 + 5.3 * math.sin(a + .224)), st, (90, 0, 0), 14, 5)
    b.torus(1.7, .32, (0, 4.6, 36), go, (90, 0, 0), 20, 6)
    for x, w, h in ((0, 9, 21), (-18.5, 6, 14), (18.5, 6, 14)):
        for k in range(4):
            f = 1.36 - k * .12
            o = [(-w / 2 * f, 0), (w / 2 * f, 0), (w / 2 * f, h * .6), (w * .3 * f, h * (.62 + .26 * f)), (0, h * (.62 + .38 * f)), (-w * .3 * f, h * (.62 + .26 * f)), (-w / 2 * f, h * .6)]
            b.prism(o, 1.0, (x, 4.9 - k * .28 + (0 if x else .4), 0), st if k < 3 else dk)
        gable(x, 5.0 + (0 if x else .5), h * 1.02, w * 1.5, h * .42, 1.2, st)
    for k in range(9):      # gallery of founders over the door
        lancet(-9 + k * 2.25, 4.0, 23.2, 1.5, 4.2, glow=False)
    # Crossing spire.
    b.box((15, 15, 26), (0, -46, 57), st)
    b.box((16.4, 16.4, 1.2), (0, -46, 70), st)
    for cx in (-1, 1):
        for cy in (-1, 1):
            pinn(cx * 7.2, -46 + cy * 7.2, 69, 2.6, 20)
    for q in (-3, 3):
        lancet(q, -38.5, 56, 3.4, 12)
    b.lathe([(7.4, 0), (2.7, 27), (.15, 58)], (0, -46, 70), rf, 8, smooth=False)
    b.lathe([(.4, 57), (1.3, 59.5), (.12, 66)], (0, -46, 70), go, 8)
    # Outworks stepping down the ridge.
    rnd = random.Random(12)
    for s in (-1, 1):
        for i, (x, y, w, h) in enumerate(((46, 6, 9, 34), (62, -8, 11, 26), (80, 2, 9, 40), (98, -10, 12, 22))):
            b.box((w, w, h), (s * x, y, h / 2), st)
            b.box((w * 1.15, w * 1.15, 1), (s * x, y, h), st)
            if (i + (s > 0)) % 2 == 0:
                b.lathe([(w * .62, 0), (.1, w * 1.9)], (s * x, y, h), rf, 8, smooth=False)
            else:
                for k in range(8):
                    a = math.tau * k / 8
                    b.box((w * .2, w * .2, 2.4), (s * x + w * .5 * math.cos(a), y + w * .5 * math.sin(a), h + 1), st)
            lancet(s * x, y + w / 2, h * .5, 2.2, 8)
            b.box((20, 3, 15), (s * (x - 9), y - 2, 7.5), st)
    ob = b.build("Cathedral")
    # Long vertical tone: soot under the ledges, light on the crowns.
    me = ob.data
    at = me.color_attributes.new("Col", "BYTE_COLOR", "POINT")
    co = np.empty(len(me.vertices) * 3)
    me.vertices.foreach_get("co", co)
    co = co.reshape(-1, 3)
    ao = np.clip(.55 + co[:, 2] / 110, .5, 1)
    at.data.foreach_set("color", np.stack([ao, np.full(len(co), .2), 0 * ao, 1 + 0 * ao], 1).astype(np.float32).ravel())
    me.color_attributes.active_color = at
    save("hc_cathedral", [ob])


# ---------------------------------------------------------------------------- foliage
def leaf_cloud(name, puffs, per, size, mat, seed, droop=0.0, flat=0.55, squash=(1, 1, .72)):
    """Leaf sprigs over soft masses. Normals follow the mass, not the leaf, so the crown lights as
    painted volumes. Colour: R = depth in the crown, G = random hue, B = sway weight."""
    rs = np.random.RandomState(seed)
    V, Fc, N, C = [], [], [], []
    ctr = np.mean([q[0] for q in puffs], 0)
    zlo = min(q[0][2] - q[1] for q in puffs)
    zhi = max(q[0][2] + q[1] for q in puffs)
    for (c, r) in puffs:
        c = np.array(c, float)
        k = int(per * r * r)
        d = rs.randn(k, 3)
        d /= np.linalg.norm(d, axis=1, keepdims=True)
        rad = r * rs.uniform(.72, 1.06, k)
        for i in range(k):
            n = d[i]
            P = c + n * rad[i] * np.array(squash)
            t = np.cross(n, rs.randn(3))
            t /= np.linalg.norm(t) + 1e-6
            t = t + np.array([0, 0, -droop]) + n * rs.uniform(-.1, flat)
            t /= np.linalg.norm(t)
            s = np.cross(t, n)
            s /= np.linalg.norm(s) + 1e-6
            L = size * rs.uniform(.7, 1.35)
            hue = rs.rand()
            out = np.clip((rad[i] / r - .72) / .34, 0, 1)
            top = np.clip((P[2] - zlo) / (zhi - zlo), 0, 1)
            ao = .35 + .3 * out + .35 * top
            nn = n * .75 + (P - ctr) / (np.linalg.norm(P - ctr) + 1e-6) * .35 + np.array([0, 0, .25])
            nn /= np.linalg.norm(nn)
            for sg in (-1, 0, 1):       # a sprig of three pointed leaves
                a = sg * .85
                dd = t * math.cos(a) + s * math.sin(a)
                ss = -t * math.sin(a) + s * math.cos(a)
                l = L * (1 if sg == 0 else .78)
                b0 = len(V)
                V += [P, P + dd * l * .45 + ss * l * .24 + n * l * .05, P + dd * l - n * l * .12, P + dd * l * .45 - ss * l * .24 + n * l * .05]
                Fc.append((b0, b0 + 1, b0 + 2, b0 + 3))
                N += [nn] * 4
                C += [(ao * .8, hue, .3, 1), (ao, hue, .7, 1), (min(1, ao * 1.12), hue, 1, 1), (ao, hue, .7, 1)]
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(v) for v in V], [], Fc)
    me.materials.append(mat)
    me.polygons.foreach_set("use_smooth", np.ones(len(Fc), bool))
    at = me.color_attributes.new("Col", "BYTE_COLOR", "POINT")
    at.data.foreach_set("color", np.array(C, np.float32).ravel())
    me.color_attributes.active_color = at
    me.update()
    me.normals_split_custom_set_from_vertices([tuple(n) for n in N])
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def redtree(i):
    """Oath maple: a leaning, twisting trunk on gripping roots, forking low, under broad red tiers."""
    rs = random.Random(300 + i)
    H = (8.4, 6.6, 10.0)[i]
    k0 = H / 8.4
    segs, puffs = [], []

    def limb(a, d, L, r, r_end, n, bend, up):
        p, d = np.array(a, float), np.array(d, float)
        d /= np.linalg.norm(d)
        pts = [p]
        for k in range(n):
            d = d + np.array([rs.uniform(-bend, bend), rs.uniform(-bend, bend), up])
            d /= np.linalg.norm(d)
            q = p + d * L / n
            segs.append((tuple(p), tuple(q), r + (r_end - r) * k / n, r + (r_end - r) * (k + 1) / n))
            p = q
            pts.append(p)
        return pts, d
    lean = rs.uniform(0, math.tau)
    tr, _ = limb((0, 0, .2), (.32 * math.cos(lean), .32 * math.sin(lean), 1), H * .5, .4 * k0, .24 * k0, 5, .24, .1)
    n = 6 if i != 1 else 5
    for b in range(n):
        t = lean + math.pi + b * 2.4 + rs.uniform(-.3, .3)
        f = b / (n - 1)
        st = tr[2 + min(3, int(f * 3.99))]
        ln = H * (.46 - .17 * f) * rs.uniform(.9, 1.12)
        arm, d = limb(st, (math.cos(t), math.sin(t), .5 + f * .9), ln, .19 * k0, .07 * k0, 4, .3, .1)
        for k in (2, 3, 4):
            rr = (1.0, 1.25, 1.5)[k - 2] * k0 * rs.uniform(.85, 1.12)
            puffs.append(((arm[k][0], arm[k][1], arm[k][2] + .35 * k0), rr))
        for s2 in (-1, 1):
            t2 = t + s2 * rs.uniform(.6, 1.0)
            tw, _ = limb(arm[2], (math.cos(t2), math.sin(t2), .45), ln * .5, .09 * k0, .04 * k0, 3, .3, .06)
            puffs.append(((tw[3][0], tw[3][1], tw[3][2] + .25 * k0), 1.15 * k0 * rs.uniform(.85, 1.15)))
    puffs.append(((tr[5][0], tr[5][1], tr[5][2] + 1.7 * k0), 1.7 * k0))
    lo = np.min([np.minimum(s[0], s[1]) for s in segs], 0) - 1.9
    hi = np.max([np.maximum(s[0], s[1]) for s in segs], 0) + .4
    lo[2] = -.6
    lo[0], lo[1], hi[0], hi[1] = min(lo[0], -2), min(lo[1], -2), max(hi[0], 2), max(hi[1], 2)
    g = Grid(lo, hi, .07)
    p = g.p
    d = np.full_like(p[0], 9.0)
    for a, q, r0, r1 in segs:
        d = S(d, cone(p, a, q, max(r0, .055), max(r1, .045)), .12)
    for k in range(6):
        t = math.tau * k / 6 + rs.uniform(-.3, .3)
        L = rs.uniform(1.1, 1.8)
        mid = (math.cos(t) * L * .5, math.sin(t) * L * .5, .12)
        d = S(d, S(cone(p, (0, 0, .75), mid, .3, .17), cone(p, mid, (math.cos(t + .3) * L, math.sin(t + .3) * L, -.3), .17, .07), .1), .16)
    ang = np.arctan2(p[1], p[0])
    d = d + .022 * np.sin(ang * 13 + p[2] * 2.2 + 2 * noise(*p, size=.9, seed=9)) * sstep(3.5, .5, p[2])
    tr = sc.to_object("Trunk", g, d, [M("hc_bark")], None, 7000, 1.0)
    lf = leaf_cloud("Leaves", puffs, 40, .34, M("hc_leaf"), 40 + i, .3, .55, (1.12, 1.12, .5))
    save("hc_redtree_%d" % i, [tr, lf])


def ivy():
    """Hanging ivy: a curtain (top at z = 0, against a wall facing +Y), a mound and a long tress."""
    for nm, w, h, k, sd in (("hc_ivy_curtain", 2.4, 2.8, 420, 1), ("hc_ivy_tress", .8, 3.6, 210, 2), ("hc_ivy_mound", 2.0, .9, 300, 3)):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        rs = np.random.RandomState(500 + sd)
        V, Fc, N, C = [], [], [], []
        strands = [(rs.uniform(-w / 2, w / 2), rs.uniform(.35, 1) ** 1.0 * h) for _ in range(16)]
        for i in range(k):
            sx, sl = strands[rs.randint(len(strands))]
            t = rs.rand() ** 1.25
            x = sx + math.sin(t * 5 + sx * 7) * .12 + rs.randn() * .13
            z = -t * sl
            out = .1 + .22 * (1 - t) * rs.rand() + .05
            if nm.endswith("mound"):
                a = rs.uniform(0, math.pi)
                rr = rs.uniform(.75, 1.05)
                x, z, out = math.cos(a) * w / 2 * rr, math.sin(a) * h * rr, .12 + .45 * rs.rand() * math.sin(a)
            P = np.array([x, out, z])
            n = np.array([rs.randn() * .35, 1, .35 + rs.randn() * .3])
            n /= np.linalg.norm(n)
            dn = np.array([rs.randn() * .5, .25, -1])
            dn -= n * (dn @ n)
            dn /= np.linalg.norm(dn)
            s = np.cross(dn, n)
            L = rs.uniform(.13, .27)
            hue, ao = rs.rand(), .55 + .45 * out / .4
            b0 = len(V)
            # Five-pointed leaf as a small fan.
            pts = [(0, 0), (.55, -.12), (.42, .32), (0, 1), (-.42, .32), (-.55, -.12)]
            V += [P + s * u * L + dn * v * L + n * (.05 * L if v < .1 else -.04 * L) for u, v in pts]
            Fc += [(b0, b0 + 1, b0 + 2, b0 + 3), (b0, b0 + 3, b0 + 4, b0 + 5)]
            nn = n + np.array([0, .3, .2])
            nn /= np.linalg.norm(nn)
            N += [nn] * 6
            C += [(ao * .75, hue, .2 + .8 * t, 1)] + [(min(1, ao), hue, .2 + .8 * t, 1)] * 5
        me = bpy.data.meshes.new(nm)
        me.from_pydata([tuple(v) for v in V], [], Fc)
        me.materials.append(M("hc_ivy"))
        me.polygons.foreach_set("use_smooth", np.ones(len(Fc), bool))
        at = me.color_attributes.new("Col", "BYTE_COLOR", "POINT")
        at.data.foreach_set("color", np.array(C, np.float32).ravel())
        me.color_attributes.active_color = at
        me.update()
        me.normals_split_custom_set_from_vertices([tuple(n) for n in N])
        ob = bpy.data.objects.new(nm, me)
        bpy.context.scene.collection.objects.link(ob)
        save(nm, [ob])


def grave():
    g = Grid((-.7, -.45, -.3), (.7, .45, 1.55), .024)
    x, y, z = p = g.p
    d = np.maximum(np.maximum(opening(x, z, .42, .85, .25), np.abs(y) - .13), -.25 - z)
    d = U(cut(d, np.maximum(opening(x, z, .32, .82, .2), .09 - y), .015), box(p, (0, 0, 0), (.56, .27, .16), .04))
    em = np.maximum(emblem(x, z - .8, .23), np.abs(y - .1) - .035)
    d = U(weather(p, d, .12, 99, .008), em)
    save("hc_grave", [sc.to_object("Grave", g, d, [M("hc_ivory")], None, 3200, .4, .4)])


def shrub():
    for i, (n, r) in enumerate(((4, .55), (6, .5))):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        rs = random.Random(70 + i)
        pf = [((rs.uniform(-.6, .6), rs.uniform(-.5, .5), rs.uniform(.25, .6)), r * rs.uniform(.8, 1.2)) for _ in range(n)]
        save("hc_shrub_%d" % i, [leaf_cloud("Shrub", pf, 170, .19, M("hc_ivy" if i == 0 else "hc_leaf"), 80 + i, -.2)])


JOBS = {"statue": statue, "plinth": plinth, "arcade": lambda: arcade("hc_arcade"), "arcade_b": lambda: arcade("hc_arcade_broken", True, seed=47),
        "pier": pier, "aqueduct": aqueduct, "aqueduct_b": lambda: aqueduct("hc_aqueduct_broken", True), "ruin_arch": ruin_arch, "terrace": terrace,
        "stairs": stairs, "basin": basin, "brazier": brazier, "frag": fragments, "rocks": rocks, "armillary": armillary, "cathedral": cathedral,
        "tree0": lambda: redtree(0), "tree1": lambda: redtree(1), "tree2": lambda: redtree(2), "ivy": ivy, "grave": grave, "shrub": shrub}

if __name__ == "__main__":
    for job in sys.argv[sys.argv.index("--") + 1].split(","):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        JOBS[job]()
