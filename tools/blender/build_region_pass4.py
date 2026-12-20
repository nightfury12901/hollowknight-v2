"""Region pass 4: the remaining weak locations in both regions.

  blender -b --factory-startup --python tools/blender/build_region_pass4.py -- [only,...]

Vareth (assets/environment/vareth/region/; names that already exist override the old piece):
  canopy_monolith     Hearthward's beacon tower: coursed civic stone, set-offs, slits, a timber
                      gallery ring at 8 m, a crenellated top with the coal-pan seat and a hoist arm
  watch_platform      a timber watchtower: raked posts, cross-bracing, railed deck, shingle roof
  vr_rope_bridge      a 10 m plank-and-rope span (scaled to fit) between galleries
  vr_cottage          an outlying thatched cottage with a fenced kitchen garden and a woodpile
  vr_well             a roofed stone well with a windlass
  vr_aq_falls         a falling sheet of water with foam at its foot (material set in Godot)
  vr_abut_pier        gorge bridge abutment pier, 10 m (scaled to the ground), cutwater, roots
  vr_abut_deck        the broken deck end and arch springer on top of an abutment
  vr_root_crown       great roots arching over the Growth Node from behind
  vr_grove_arc_a/b    a colonnade bay of the Forgotten Grove's ancient boundary (b: fallen)
Sanctuary (assets/environments/sanctuary_monuments/):
  sr_ruin_house_a/b   roofless snowbound stone cottages (a: gable and chimney; b: corner ruin)
  sr_wayshrine        a roadside shrine pillar with a blade relief and a candle niche
  sr_case_crown       1 m bookcase cornice module with the Order's blade medallion
  sr_case_end         bookcase end pilaster with a finial
"""
import importlib.util
import math
import os
import random
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
ONLY = ARGS[0].split(",") if ARGS else None
_saved = sys.argv
sys.argv = [a for a in sys.argv if a != "--"][:1]     # the imported builders read sys.argv
_spec = importlib.util.spec_from_file_location("rv2", os.path.join(HERE, "build_region_vareth2.py"))
rv2 = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(rv2)
_spec = importlib.util.spec_from_file_location("rs2", os.path.join(HERE, "build_region_sanctuary2.py"))
rs2 = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(rs2)
sys.argv = _saved

import bpy  # noqa: E402
from mathutils import Vector  # noqa: E402

rv, v3, v2 = rv2.rv, rv2.v3, rv2.v2
MB, reset = v3.MB, v3.reset
root, spiral_carving, growth_mark, round_arch, coursed = rv.root, rv.spiral_carving, rv.growth_mark, rv.round_arch, rv.coursed
zprism, chain, blade_outline, candle = v3.zprism, v3.chain, v3.blade_outline, v3.candle
snow, jagged = rs2.snow, rs2.jagged

VOUT = os.path.join(HERE, "..", "..", "assets", "environment", "vareth", "region")
SOUT = os.path.join(HERE, "..", "..", "assets", "environments", "sanctuary_monuments")
VBL = os.path.join(HERE, "..", "..", "assets", "blender_sources", "region_vareth")
SBL = os.path.join(HERE, "..", "..", "assets", "blender_sources", "region_sanctuary")


def finish(mb, name, vareth, objs=(), bevel=0.0):
    v2.OUT, v2.BLEND = (VOUT, VBL) if vareth else (SOUT, SBL)
    os.makedirs(v2.OUT, exist_ok=True)
    os.makedirs(v2.BLEND, exist_ok=True)
    v2.BEVEL_W = bevel
    ob = mb.build(name + "_parts")
    return v2.finish_objs(list(objs) + [ob], name)


def stones(mb, m, rng, n, x0, x1, y0, y1, mat, s0=0.3, s1=0.7):
    for q in range(n):
        s = rng.uniform(s0, s1)
        mb.box((s * 1.3, s, s * 0.7), (rng.uniform(x0, x1), rng.uniform(y0, y1), s * 0.25), mat,
               rot=(rng.uniform(-20, 20), rng.uniform(-20, 20), rng.uniform(0, 90)))


# ================================================================================= VARETH ====
def monolith():
    reset()
    m = rv2.mats()
    mb = MB()
    rng = random.Random(41)
    W, D = 3.8, 2.2
    zprism(mb, [(-2.05, -1.2), (2.05, -1.2), (2.05, 1.1), (-2.05, 1.1)], 0.0, 1.4, m["slate"])
    coursed(mb, m, 0, -0.05, 1.4, 7.6, W, D, rng, 0.6)
    zprism(mb, [(-2.0, -1.15), (2.0, -1.15), (2.0, 1.05), (-2.0, 1.05)], 7.6, 7.9, m["slate"])
    coursed(mb, m, 0, -0.05, 7.9, 14.6, W - 0.3, D - 0.3, rng, 0.6)
    for sy in (-1, 1):
        for z in (4.0, 10.5):
            mb.box((0.25, 0.2, 1.2), (0, sy * (D - 0.3) * 0.5 + sy * 0.05 - 0.05, z), m["slate"])
        growth_mark(mb, m, 0, sy * 1.0 - 0.05, 12.6, 0.6, m["copper"], face=sy)
    spiral_carving(mb, m, 1.9, -0.05, 2.0, 7.2, 0.35, m["civic"], 2.5)
    # corbelled top with a crenellated parapet: deck surface at 16.45 for the coal pan
    for i, z in enumerate((14.6, 14.95, 15.3)):
        e = 0.15 * (i + 1)
        zprism(mb, [(-1.75 - e, -1.0 - e), (1.75 + e, -1.0 - e), (1.75 + e, 0.9 + e), (-1.75 - e, 0.9 + e)], z, z + 0.35, m["civic"])
    zprism(mb, [(-2.2, -1.45), (2.2, -1.45), (2.2, 1.35), (-2.2, 1.35)], 15.65, 16.45, m["slate"])
    for x in (-2.0, -1.0, 0.0, 1.0, 2.0):
        for y in (-1.3, 1.2):
            mb.box((0.5, 0.3, 0.6), (x, y, 16.75), m["civic"])
    for y in (-0.4, 0.4):
        for x in (-2.05, 2.05):
            mb.box((0.3, 0.5, 0.6), (x, y, 16.75), m["civic"])
    # hoist arm and pulley for the coal pan
    mb.limb((1.6, 0.6, 16.4), (3.4, 0.6, 17.6), 0.12, 0.1, m["timber_dark"], 6)
    mb.limb((1.6, 0.6, 15.0), (3.3, 0.6, 17.5), 0.08, 0.08, m["timber_dark"], 6)
    mb.torus(0.25, 0.06, (3.4, 0.6, 17.3), m["iron"], rot=(90, 0, 0), segs=12, sides=4)
    chain(mb, [Vector((3.6, 0.6, 17.3)), Vector((3.62, 0.62, 6.0))], 0.02, m["timber"], 4)
    # timber gallery ring at 8 m on brackets (rope bridges land here)
    for sx in (-1, 1):
        mb.box((5.6, 0.12, 0.1), (0, sx * 2.35, 8.6), m["timber"])
        mb.box((0.12, 4.6, 0.1), (sx * 3.1, 0, 8.6), m["timber"])
    for i in range(14):
        mb.box((0.48, 4.6, 0.08), (-3.1 + i * 0.48, 0, 7.95), m["timber"])
    for (x, y) in ((-3.0, -2.25), (3.0, -2.25), (-3.0, 2.25), (3.0, 2.25), (0, -2.25), (0, 2.25)):
        mb.box((0.12, 0.12, 1.0), (x, y, 8.4), m["timber_dark"])
    for sx in (-1, 1):
        for y in (-0.8, 0.8):
            mb.limb((sx * 1.9, y, 6.2), (sx * 3.0, y, 7.9), 0.1, 0.1, m["timber_dark"], 6)
    root(mb, m, [(-3.4, 2.4, -0.4), (-2.3, 1.2, 1.2), (-2.05, 0.6, 3.4), (-2.1, -0.2, 6.0), (-1.95, -0.9, 8.6), (-1.0, -1.25, 11.0)], 0.4, 0.1, 8)
    root(mb, m, [(2.8, -2.2, -0.4), (2.1, -1.25, 1.6), (1.4, -1.25, 4.2), (0.4, -1.22, 6.8)], 0.3, 0.08, 7)
    return finish(mb, "canopy_monolith", True)


def watch_tower():
    reset()
    m = rv2.mats()
    mb = MB()
    rng = random.Random(17)
    for (x, y) in ((-1.5, -1.5), (1.5, -1.5), (-1.5, 1.5), (1.5, 1.5)):
        mb.box((0.6, 0.6, 0.5), (x * 1.08, y * 1.08, 0.25), m["slate"])
        mb.limb((x * 1.08, y * 1.08, 0.4), (x * 0.85, y * 0.85, 6.6), 0.16, 0.13, m["timber_dark"], 8)
    for z0, z1 in ((0.8, 3.6), (3.6, 6.3)):
        for side in range(4):
            a, b = [((-1.5, -1.5), (1.5, -1.5)), ((1.5, -1.5), (1.5, 1.5)), ((1.5, 1.5), (-1.5, 1.5)), ((-1.5, 1.5), (-1.5, -1.5))][side]
            f0 = 1.08 - (z0 / 6.6) * 0.23
            f1 = 1.08 - (z1 / 6.6) * 0.23
            mb.limb((a[0] * f0, a[1] * f0, z0), (b[0] * f1, b[1] * f1, z1), 0.06, 0.06, m["timber"], 6)
            mb.limb((a[0] * f1, a[1] * f1, z1), (b[0] * f1, b[1] * f1, z1), 0.07, 0.07, m["timber"], 6)
    for i in range(8):
        mb.box((0.42, 3.6, 0.1), (-1.5 + i * 0.43, 0, 6.6), m["timber"])
    for sx in (-1, 1):
        mb.box((3.6, 0.1, 0.1), (0, sx * 1.75, 7.55), m["timber"])
        mb.box((0.1, 3.6, 0.1), (sx * 1.75, 0, 7.55), m["timber"])
        for i in range(7):
            mb.box((0.06, 0.06, 0.9), (-1.5 + i * 0.5, sx * 1.75, 7.1), m["timber_dark"])
    for (x, y) in ((-1.4, -1.4), (1.4, -1.4), (-1.4, 1.4), (1.4, 1.4)):
        mb.box((0.14, 0.14, 1.5), (x, y, 7.4), m["timber_dark"])
    zprism(mb, [(-1.85, -1.85), (1.85, -1.85), (1.85, 1.85), (-1.85, 1.85)], 8.1, 8.2, m["shingle"])
    mb.lathe([(2.55, 0.0), (0.0, 1.1)], (0, 0, 8.15), m["shingle"], 4, rot=(0, 0, 45))
    for i in range(14):
        mb.box((0.5, 0.06, 0.06), (1.62, 0.0, 0.6 + i * 0.45), m["timber"])
    for y in (-0.3, 0.3):
        mb.box((0.08, 0.08, 6.4), (1.62, y, 3.6), m["timber_dark"])
    mb.ball(0.18, (1.2, -1.2, 7.3), m["lamp"], segs=8, rings=5)
    return finish(mb, "watch_platform", True)


def rope_bridge():
    reset()
    m = rv2.mats()
    mb = MB()
    n = 22
    sag = 0.9
    for i in range(n):
        t = (i + 0.5) / n
        x = t * 10.0
        z = -sag * 4 * t * (1 - t)
        mb.box((0.34, 1.2, 0.06), (x, 0, z), m["timber"], rot=(0, math.degrees(math.atan(-sag * 4 * (1 - 2 * t) / 10.0)), 0))
    for sy in (-1, 1):
        pts = [Vector((t * 10.0, sy * 0.62, 0.95 - sag * 4 * t * (1 - t) * 0.8)) for t in [i / 10 for i in range(11)]]
        chain(mb, pts, 0.03, m["cloth"], 4)
        pts2 = [Vector((t * 10.0, sy * 0.62, -sag * 4 * t * (1 - t) + 0.02)) for t in [i / 10 for i in range(11)]]
        chain(mb, pts2, 0.025, m["cloth"], 4)
        for i in range(1, 10):
            t = i / 10
            mb.limb((t * 10.0, sy * 0.62, -sag * 4 * t * (1 - t)), (t * 10.0, sy * 0.62, 0.95 - sag * 4 * t * (1 - t) * 0.8), 0.012, 0.012, m["cloth"], 4)
        for x in (0.0, 10.0):
            mb.box((0.14, 0.14, 1.3), (x, sy * 0.62, 0.45), m["timber_dark"])
    return finish(mb, "vr_rope_bridge", True)


def cottage():
    def extra(mb, m, rng, W, D, z, rise):
        # fenced kitchen garden in front, a woodpile against the gable
        gx0, gx1, gy0, gy1 = -W * 0.5 - 0.5, W * 0.5 + 0.5, D * 0.5 + 1.8, D * 0.5 + 6.0
        for (a, b) in (((gx0, gy0), (gx0, gy1)), ((gx0, gy1), (gx1, gy1)), ((gx1, gy1), (gx1, gy0))):
            L = math.hypot(b[0] - a[0], b[1] - a[1])
            for i in range(int(L / 1.2) + 1):
                t = i * 1.2 / L
                mb.box((0.08, 0.08, 0.9), (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, 0.45), m["timber_dark"])
            for zz in (0.35, 0.75):
                mb.limb((a[0], a[1], zz), (b[0], b[1], zz), 0.035, 0.035, m["timber"], 4)
        for row in range(4):
            y = gy0 + 0.8 + row * 0.95
            mb.box((W - 0.4, 0.55, 0.18), (0, y, 0.09), m["bark"])
            for q in range(int(W / 0.6)):
                mb.ball(0.2, (-W * 0.5 + 0.5 + q * 0.6 + rng.uniform(-0.1, 0.1), y, 0.25), m["herb"], scale=(1, 1, 0.8), segs=6, rings=4)
        for q in range(5):
            mb.limb((-W * 0.5 - 0.9, -D * 0.4 + q * 0.32, 0.18), (-W * 0.5 - 0.9, -D * 0.4 + q * 0.32, 0.18 + 0.01), 0.0, 0.0, m["timber"], 4)
        for row in range(4):
            for q in range(6):
                mb.limb((-W * 0.5 - 1.5, -D * 0.35 + q * 0.3, 0.15 + row * 0.26), (-W * 0.5 - 0.6, -D * 0.35 + q * 0.3, 0.15 + row * 0.26), 0.12, 0.12, m["bark"], 6)
        mb.box((1.3, D * 0.75, 0.08), (-W * 0.5 - 1.05, -D * 0.0, 1.35), m["shingle"], rot=(0, -18, 0))
    return rv2.build_house("vr_cottage", 6.0, 5.0, 0, 77, roof="thatch", pitch=52, storeys=1, extra=extra)


def well():
    reset()
    m = rv2.mats()
    mb = MB()
    mb.lathe([(1.05, 0.0), (1.05, 0.85), (0.95, 0.95), (0.75, 0.95), (0.75, 0.1)], (0, 0, 0), m["civic"], 16)
    mb.lathe([(0.0, 0.0), (0.76, 0.0)], (0, 0, 0.45), m["slate"], 16)
    for sx in (-1, 1):
        mb.box((0.18, 0.18, 2.4), (sx * 1.0, 0, 1.2), m["timber_dark"])
    mb.limb((-1.15, 0, 1.6), (1.15, 0, 1.6), 0.09, 0.09, m["timber"], 8)
    mb.limb((1.15, 0, 1.6), (1.15, 0.45, 1.6), 0.03, 0.03, m["iron"], 4)
    mb.limb((1.15, 0.45, 1.6), (1.15, 0.45, 1.2), 0.03, 0.03, m["iron"], 4)
    chain(mb, [Vector((0, 0, 1.55)), Vector((0, 0, 1.0))], 0.015, m["cloth"], 4)
    mb.lathe([(0.15, 0.0), (0.18, 0.3)], (0, 0, 0.75), m["timber"], 8)
    for sy in (-1, 1):
        mb.box((2.6, 1.2, 0.08), (0, sy * 0.52, 2.55), m["shingle"], rot=(sy * 32, 0, 0))
    mb.box((2.7, 0.12, 0.14), (0, 0, 2.86), m["timber_dark"])
    return finish(mb, "vr_well", True)


def falls():
    """Falling sheet: leaves a lip at the origin heading +Y, curves over and drops 16 m."""
    reset()
    m = rv2.mats()
    water = v3.material("v_falls", "#9ec8c4", 0.1)
    foam = v3.material("v_foam", "#e8f0ee", 0.6)
    mb = MB()
    n = 18
    for i in range(n):
        t0, t1 = i / n, (i + 1) / n
        def p(t):
            y = 1.6 * (1 - (1 - t) ** 3)
            return (y, -16.0 * t * t)
        y0, z0 = p(t0)
        y1, z1 = p(t1)
        L = math.hypot(y1 - y0, z1 - z0)
        ang = math.degrees(math.atan2(z1 - z0, y1 - y0))
        w = 2.2 + 0.5 * t1
        mb.box((w, L + 0.05, 0.06), (0, (y0 + y1) * 0.5, (z0 + z1) * 0.5), water, rot=(ang, 0, 0))
    rng = random.Random(3)
    for q in range(9):
        mb.ball(rng.uniform(0.4, 0.8), (rng.uniform(-1.4, 1.4), 1.6 + rng.uniform(-0.6, 0.8), -16.0 + rng.uniform(-0.1, 0.3)), foam, scale=(1.3, 1.1, 0.5), segs=8, rings=5)
    return finish(mb, "vr_aq_falls", True)


def abut_pier():
    reset()
    m = rv2.mats()
    mb = MB()
    rng = random.Random(23)
    coursed(mb, m, 0, 0, -0.5, 10.0, 4.0, 4.0, rng, 0.62)
    for sx in (-1, 1):
        zprism(mb, [(sx * 2.0, -1.6), (sx * 2.0, 1.6), (sx * 3.2, 0.0)], -0.5, 6.5, m["civic"])
        zprism(mb, [(sx * 2.0, -1.3), (sx * 2.0, 1.3), (sx * 2.8, 0.0)], 6.5, 7.2, m["slate"])
    for z in (3.0, 6.8):
        zprism(mb, [(-2.15, -2.15), (2.15, -2.15), (2.15, 2.15), (-2.15, 2.15)], z, z + 0.25, m["slate"])
    root(mb, m, [(-3.6, -3.0, -0.5), (-2.4, -2.2, 2.0), (-2.1, -1.5, 5.0), (-2.1, -0.6, 8.0), (-1.6, 0.2, 10.2)], 0.4, 0.12, 8)
    return finish(mb, "vr_abut_pier", True)


def abut_deck():
    """On the pier top (z=0 at the deck underside); the deck runs +Y and breaks off ragged."""
    reset()
    m = rv2.mats()
    mb = MB()
    rng = random.Random(29)
    mb.box((4.6, 9.0, 1.2), (0, 4.0, 0.6), m["civic"])
    for i in range(8):
        mb.box((0.5, rng.uniform(0.5, 1.4), rng.uniform(0.3, 1.0)), (-2.0 + i * 0.57, 8.6 + rng.uniform(0, 0.5), 0.6), m["civic"], rot=(rng.uniform(-15, 15), 0, 0))
    for sx in (-1, 1):
        mb.box((0.45, 7.2, 0.7), (sx * 2.1, 3.4, 1.55), m["civic"])
        for i in range(6):
            mb.box((0.5, 0.5, 0.35), (sx * 2.1, 0.2 + i * 1.3, 2.05), m["civic"])
    # the arch springer below the deck, reaching toward the gap
    pts = [(x, -z) for (x, z) in v3.arch_curve(4.5, 0.0, 1.0, 10)[0]]
    for i in range(5):
        t = i / 5
        y = 4.0 + t * 4.5
        drop = 1.2 + 6.0 * (1 - math.sin(t * math.pi * 0.5))
        mb.box((3.6, 0.92, 0.9), (0, y, -drop * 0.4 - 0.2), m["civic"], rot=(-30 + t * 25, 0, 0))
    root(mb, m, [(1.6, -0.5, 1.4), (1.2, 3.0, 1.3), (0.4, 6.0, 1.3), (-0.4, 8.6, 0.8), (-0.8, 9.6, -2.0), (-0.6, 9.8, -5.0)], 0.28, 0.08, 8)
    for q in range(10):
        mb.ball(0.3, (rng.uniform(-2.2, 2.2), rng.uniform(0, 8), 1.25), m["herb"], scale=(1.4, 1.2, 0.4), segs=6, rings=4)
    return finish(mb, "vr_abut_deck", True)


def root_crown():
    """Origin under the node; the roots rise from a ring behind it (-Y half) and arch over."""
    reset()
    m = rv2.mats()
    mb = MB()
    rng = random.Random(11)
    for i in range(5):
        a = math.radians(200 + i * 35)
        bx, by = math.cos(a) * 9.0, math.sin(a) * 7.0
        pts = [(bx * 1.25, by * 1.25, -1.5), (bx, by, 1.0), (bx * 0.85, by * 0.85, 6.0), (bx * 0.55, by * 0.6, 11.0), (bx * 0.15, by * 0.2 + 0.5, 14.0), (-bx * 0.15, -by * 0.1 + 1.5, 13.0)]
        root(mb, m, pts, 0.95, 0.2, 10, 6)
        for j in range(3):
            t = rng.uniform(0.45, 0.9)
            x = bx * (1 - t) * 0.7
            y = by * (1 - t) * 0.7 + 0.5
            z = 6 + t * 8
            chain(mb, [Vector((x, y, z)), Vector((x + rng.uniform(-0.3, 0.3), y + rng.uniform(-0.3, 0.3), z - rng.uniform(3, 6)))], 0.06, m["bark"], 5)
    for q in range(5):
        a = math.radians(rng.uniform(200, 340))
        mb.ball(0.35, (math.cos(a) * 5.0, math.sin(a) * 4.0, rng.uniform(7, 12)), m["lamp"], segs=8, rings=5)
    return finish(mb, "vr_root_crown", True)


def grove_arc(name, broken):
    reset()
    m = rv2.mats()
    mb = MB()
    rng = random.Random(51 if broken else 50)
    for sx in (-1, 1):
        x = sx * 2.4
        mb.box((1.3, 1.3, 0.5), (x, 0, 0.25), m["civic"])
        h = 5.2 if not (broken and sx > 0) else 2.1
        mb.lathe([(0.45, 0.0), (0.4, 0.3), (0.38, h - 0.5), (0.5, h - 0.25), (0.6, h)], (x, 0, 0.5), m["civic"], 14)
        spiral_carving(mb, m, x, 0, 1.0, min(h, 4.5), 0.42, m["civic"], 1.5)
    if not broken:
        round_arch(mb, m, 1.95, 5.7, 0.8, 0.45, 0.0, m["civic"], 11, rng)
        mb.box((6.4, 1.0, 0.5), (0, 0, 8.1), m["slate"])
        growth_mark(mb, m, 0, -0.42, 7.2, 0.5, m["copper"], face=-1)
    else:
        round_arch(mb, m, 1.95, 5.7, 0.8, 0.45, 0.0, m["civic"], 11, rng, broken_after=4)
        stones(mb, m, rng, 7, -1.0, 4.0, -2.0, 2.5, m["civic"], 0.4, 0.8)
        mb.lathe([(0.4, 0.0), (0.4, 2.4)], (3.6, 1.6, 0.4), m["civic"], 12, rot=(90, 0, 60))
    root(mb, m, [(-4.5, 1.5, -0.3), (-3.0, 0.6, 1.5), (-2.7, 0.4, 4.0), (-1.6, 0.4, 6.4), (0.6, 0.3, 7.6)], 0.32, 0.1, 8)
    for q in range(8):
        mb.ball(0.4, (rng.uniform(-3, 3), rng.uniform(-1.5, 1.5), 0.1), m["herb"], scale=(1.5, 1.2, 0.5), segs=6, rings=4)
    return finish(mb, name, True)


# ============================================================================== SANCTUARY ====
def wall_seg(mb, m, x0, x1, y, z0, z1, T, mat, rot=0):
    """Wall from x0..x1 (along X), thickness T at y, z0..z1, optionally turned about Z."""
    ob = MB()
    ob.box((x1 - x0, T, z1 - z0), ((x0 + x1) * 0.5, y, (z0 + z1) * 0.5), mat)
    return ob


def ruin_house(name, variant):
    reset()
    m = rs2.outdoor()
    mb = MB()
    rng = random.Random(70 + variant)
    W, D, T = 6.0, 8.0, 0.7
    mb.box((W + 0.8, D + 0.8, 0.35), (0, 0, 0.0), m["lime_dark"])
    if variant == 0:
        # gable end (+Y) with a chimney stack
        out = [(-W * 0.5, 0.15), (-W * 0.5, 3.2), (0.0, 6.0), (W * 0.5, 3.2), (W * 0.5, 0.15)]
        mb.prism(out, T, (0, D * 0.5, 0), m["ashlar"])
        mb.box((1.2, 0.9, 7.6), (1.2, D * 0.5 + 0.1, 3.8), m["ashlar"])
        mb.box((1.4, 1.1, 0.25), (1.2, D * 0.5 + 0.1, 7.6), m["slate"])
        snow(mb, m, (1.2, 0.9, 0.07), (1.2, D * 0.5 + 0.1, 7.72))
        # front gable fallen: low ragged wall with the door gap
        for (a, b) in ((-W * 0.5, -0.8), (0.8, W * 0.5)):
            mb.prism([(a, 0.15)] + jagged(rng, a, b, 0.9, 2.4, 4)[1:-1] + [(b, 0.15)], T, (0, -D * 0.5, 0), m["ashlar"])
        mb.box((2.0, T + 0.1, 0.3), (0, -D * 0.5, 0.2), m["lime"])
        # side walls with window gaps, standing to the eaves on one side
        for sx in (-1, 1):
            top = 3.2 if sx < 0 else 2.2
            for (a, b) in ((-D * 0.5, -1.2), (0.0, D * 0.5)):
                o = [(a, 0.15)] + jagged(rng, a, b, top - 0.8, top, 4)[1:-1] + [(b, 0.15)]
                mb.prism(o, T, (sx * W * 0.5, 0, 0), m["ashlar"], rot=(0, 0, 90))
            mb.box((T, 1.2, 1.0), (sx * W * 0.5, -0.6, 0.65), m["ashlar"])
            mb.box((T + 0.1, 1.3, 0.15), (sx * W * 0.5, -0.6, 1.2), m["lime"])
            snow(mb, m, (T, D - 1.6, 0.07), (sx * W * 0.5, 0.2, top - 0.6))
        # the last rafters and a ridge beam leaning in
        for i in range(4):
            y = D * 0.5 - 0.8 - i * 1.6
            mb.limb((-W * 0.5, y, 3.1), (0.2, y + 0.2, 5.4 - i * 0.9), 0.1, 0.09, m["timber_dark"] if "timber_dark" in m else m["slate"], 6)
        mb.limb((0, D * 0.5 - 0.4, 5.6), (0.6, -1.5, 0.3), 0.16, 0.14, m["slate"], 6)
    else:
        # corner ruin: two walls meeting at -X,-Y, a fallen roof slab with snow, rubble
        mb.prism([(-W * 0.5, 0.15)] + jagged(rng, -W * 0.5, W * 0.5, 1.4, 4.2, 6)[1:-1] + [(W * 0.5, 0.15)], T, (0, -D * 0.5, 0), m["ashlar"])
        mb.prism([(-D * 0.5, 0.15)] + jagged(rng, -D * 0.5, D * 0.5, 0.8, 4.6, 7)[1:-1] + [(D * 0.5, 0.15)], T, (-W * 0.5, 0, 0), m["ashlar"], rot=(0, 0, 90))
        mb.box((T, 1.0, 1.1), (-W * 0.5, 1.4, 1.5), m["slate"])
        mb.box((4.4, 3.6, 0.22), (0.8, 1.2, 1.0), m["slate"], rot=(14, -18, 10))
        snow(mb, m, (4.0, 3.2, 0.07), (0.8, 1.2, 1.3))
        mb.prism([(-1.0, 0.15), (-1.0, 1.6), (0.4, 2.0), (1.0, 0.15)], T, (W * 0.5 - 0.6, D * 0.5, 0), m["ashlar"])
    stones(mb, m, rng, 10, -W * 0.6, W * 0.6, -D * 0.6, D * 0.6, m["ashlar"], 0.3, 0.7)
    snow(mb, m, (W - 1.2, D - 1.6, 0.07), (0, 0, 0.2))
    for q in range(3):
        mb.ball(0.5, (rng.uniform(-W, W) * 0.6, rng.uniform(-D, D) * 0.6, 0.0), m["snow"], scale=(2.4, 1.6, 0.6), segs=10, rings=5)
    return finish(mb, name, False, bevel=0.03)


def wayshrine():
    reset()
    m = rs2.outdoor()
    mb = MB()
    zprism(mb, [(-0.7, -0.7), (0.7, -0.7), (0.7, 0.7), (-0.7, 0.7)], 0.0, 0.4, m["lime_dark"])
    mb.lathe([(0.42, 0.0), (0.36, 0.3), (0.32, 1.9), (0.42, 2.1)], (0, 0, 0.4), m["ashlar"], 8, rot=(0, 0, 22.5))
    mb.box((0.9, 0.7, 0.9), (0, 0, 2.9), m["ashlar"])
    mb.box((0.5, 0.2, 0.6), (0, 0.3, 2.9), m["slate"])
    mb.prism(blade_outline(0.5, 0.06, 0.16, 0.08), 0.04, (0, 0.37, 2.68), m["lime"])
    candle(mb, m, 0.15, 0.25, 2.62, 0.04, 0.15)
    mb.prism([(-0.62, 0.0), (0.62, 0.0), (0.0, 0.55)], 0.95, (0, -0.475, 3.35), m["slate"])
    snow(mb, m, (0.5, 0.9, 0.07), (-0.25, 0, 3.6))
    snow(mb, m, (1.3, 1.3, 0.07), (0, 0, 0.42))
    return finish(mb, "sr_wayshrine", False, bevel=0.02)


def case_crown():
    reset()
    m = v3.mats3()
    timber = v3.material("sr_timber", "#5a4232", 0.85)
    mb = MB()
    mb.box((1.0, 1.1, 0.12), (0, 0, 0.06), timber)
    mb.box((1.0, 1.2, 0.08), (0, 0, 0.16), timber)
    mb.box((1.0, 1.0, 0.22), (0, 0, 0.31), timber)
    mb.box((1.0, 1.3, 0.08), (0, 0, 0.46), timber)
    for sy in (-1, 1):
        for i in range(4):
            mb.box((0.08, 0.06, 0.12), (-0.375 + i * 0.25, sy * 0.53, 0.06), timber)
        mb.prism(blade_outline(0.18, 0.02, 0.06, 0.03), 0.03, (0, sy * 0.51, 0.22), m["bronze"], rot=(0, 90, 0))
    return finish(mb, "sr_case_crown", False)


def case_end():
    reset()
    m = v3.mats3()
    timber = v3.material("sr_timber", "#5a4232", 0.85)
    mb = MB()
    mb.box((0.3, 1.2, 0.3), (0, 0, 0.15), timber)
    mb.box((0.18, 1.12, 3.9), (0, 0, 2.25), timber)
    for z in (1.0, 2.2, 3.4):
        mb.box((0.22, 1.16, 0.08), (0, 0, z), timber)
    for sy in (-1, 1):
        mb.box((0.1, 0.06, 3.0), (0, sy * 0.57, 2.1), timber)
    mb.lathe([(0.14, 0.0), (0.18, 0.12), (0.06, 0.4), (0.0, 0.55)], (0, 0, 4.2), m["bronze"], 8)
    return finish(mb, "sr_case_end", False)


JOBS = {
    "canopy_monolith": monolith,
    "watch_platform": watch_tower,
    "vr_rope_bridge": rope_bridge,
    "vr_cottage": cottage,
    "vr_well": well,
    "vr_aq_falls": falls,
    "vr_abut_pier": abut_pier,
    "vr_abut_deck": abut_deck,
    "vr_root_crown": root_crown,
    "vr_grove_arc_a": lambda: grove_arc("vr_grove_arc_a", False),
    "vr_grove_arc_b": lambda: grove_arc("vr_grove_arc_b", True),
    "sr_ruin_house_a": lambda: ruin_house("sr_ruin_house_a", 0),
    "sr_ruin_house_b": lambda: ruin_house("sr_ruin_house_b", 1),
    "sr_wayshrine": wayshrine,
    "sr_case_crown": case_crown,
    "sr_case_end": case_end,
}

if __name__ == "__main__":
    for k_, f in JOBS.items():
        if ONLY is None or k_ in ONLY:
            f()
    print("REGION_PASS4_DONE")
