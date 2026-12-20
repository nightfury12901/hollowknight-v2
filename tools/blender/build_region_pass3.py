"""Region pass 3: the Overgrown Aqueduct and the Sunken Archive.

  blender -b --factory-startup --python tools/blender/build_region_pass3.py -- [only,...]

Aqueduct (Vareth language; assets/environment/vareth/region/). The walkable channel and its
colliders are untouched: everything here dresses round them.
  vr_aq_cutwater      pointed cutwaters and set-offs on both faces of a pier (bay frame, pier at x=+6)
  vr_aq_dress_a/b/c   per-bay: carved spouts, the Growth keystone, hanging vines, roots (three variants)
  vr_junction_tower   the junction tower's body: battered base, buttresses, outlet arch, carvings,
                      a copper-domed sluice pavilion on its deck (ladder face +X kept clear)
  vr_aq_wreck         the fallen bay on the ground: a broken trough, voussoirs, bent copper, roots
Archive (Order language, interior; assets/environments/sanctuary_monuments/).
  sr_rose / sr_gallery / sr_chandelier / sr_lectern / sr_floor_rose
"""
import importlib.util
import math
import os
import random
import sys

import bpy
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
_spec = importlib.util.spec_from_file_location("rv2", os.path.join(HERE, "build_region_vareth2.py"))
rv2 = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(rv2)
rv, v3, v2 = rv2.rv, rv2.v3, rv2.v2
MB, reset = v3.MB, v3.reset
root, spiral_carving, growth_mark, round_arch, coursed = rv.root, rv.spiral_carving, rv.growth_mark, rv.round_arch, rv.coursed
zprism, chain, blade_outline, candle = v3.zprism, v3.chain, v3.blade_outline, v3.candle

ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
ONLY = ARGS[0].split(",") if ARGS else None
VOUT = os.path.join(HERE, "..", "..", "assets", "environment", "vareth", "region")
SOUT = os.path.join(HERE, "..", "..", "assets", "environments", "sanctuary_monuments")
VBL = os.path.join(HERE, "..", "..", "assets", "blender_sources", "region_vareth")
SBL = os.path.join(HERE, "..", "..", "assets", "blender_sources", "region_sanctuary")


def finish(mb, name, vareth, objs=(), bevel=0.035):
    v2.OUT, v2.BLEND = (VOUT, VBL) if vareth else (SOUT, SBL)
    os.makedirs(v2.OUT, exist_ok=True)
    os.makedirs(v2.BLEND, exist_ok=True)
    v2.BEVEL_W = bevel
    ob = mb.build(name + "_parts")
    return v2.finish_objs(list(objs) + [ob], name)


def vine(mb, m, x, y, z, L, rng):
    """A hanging vine: a drooping strand with leaf clusters."""
    pts = [Vector((x, y, z))]
    for i in range(1, 6):
        t = i / 5
        pts.append(Vector((x + rng.uniform(-0.15, 0.15), y + rng.uniform(-0.05, 0.12) * t, z - L * t)))
    chain(mb, pts, 0.025, m["bark"], 4)
    for p in pts[1:]:
        mb.ball(0.16, (p.x, p.y, p.z), m["herb"], scale=(1.0, 0.7, 1.3), segs=6, rings=4)


# ------------------------------------------------------------------------------ aqueduct --
def aq_cutwater():
    reset()
    m = rv2.mats()
    mb = MB()
    x = 6.0
    for sy in (-1, 1):
        y0 = sy * 2.6
        zprism(mb, [(x - 1.2, y0), (x + 1.2, y0), (x, y0 + sy * 1.7)], -0.6, 7.6, m["civic"])
        zprism(mb, [(x - 1.0, y0), (x + 1.0, y0), (x, y0 + sy * 1.3)], 7.6, 8.3, m["slate"])
        zprism(mb, [(x - 0.7, y0), (x + 0.7, y0), (x, y0 + sy * 0.8)], 8.3, 8.8, m["civic"])
        for z in (2.4, 5.0):
            zprism(mb, [(x - 1.3, y0), (x + 1.3, y0), (x, y0 + sy * 1.85)], z, z + 0.22, m["slate"])
    return finish(mb, "vr_aq_cutwater", True)


def aq_dress(name, variant):
    reset()
    m = rv2.mats()
    mb = MB()
    rng = random.Random(100 + variant)
    for sy in (-1, 1):
        y = sy * 2.95
        # Spout: a carved leaf mask on the cornice with a copper lip.
        mb.ball(0.38, (0, y + sy * 0.15, 16.0), m["civic"], scale=(1.0, 0.6, 1.0), segs=10, rings=6)
        for ang in (-40, 0, 40):
            a = math.radians(ang)
            mb.ball(0.2, (math.sin(a) * 0.4, y + sy * 0.25, 16.3 + math.cos(a) * 0.2), m["civic"], scale=(0.5, 0.4, 1.3), segs=6, rings=4)
        mb.lathe([(0.14, 0.0), (0.18, 0.9)], (0, y + sy * 0.3, 15.9), m["copper"], 8, rot=(sy * -80, 0, 0))
        growth_mark(mb, m, 0, sy * 3.0, 14.6, 0.75, m["copper"], face=sy)
        # Vines hanging off the cornice.
        for q in range(4 + variant):
            vine(mb, m, rng.uniform(-5.0, 5.0), y + sy * 0.1, 16.2, rng.uniform(2.0, 6.0), rng)
    if variant == 0:
        root(mb, m, [(6.8, 4.5, -0.8), (6.6, 2.6, 2.0), (6.4, 2.1, 6.0), (5.4, 2.2, 10.0), (3.6, 2.3, 14.5), (1.6, 1.0, 17.3), (-0.6, -0.3, 17.2), (-2.4, -2.3, 15.0), (-3.0, -3.6, 11.0)], 0.5, 0.12, 9)
    elif variant == 1:
        root(mb, m, [(-4.0, -1.0, 18.6), (-3.4, 0.6, 17.4), (-2.6, 2.1, 15.0), (-2.2, 2.2, 11.0), (-3.6, 2.3, 7.0), (-5.0, 2.6, 3.0), (-5.6, 4.0, -0.6)], 0.34, 0.2, 8)
    return finish(mb, name, True, bevel=0.0)


def junction_tower():
    """Body for a 6 x 6 tower whose deck is at 17 (scaled in Godot to the real height)."""
    reset()
    m = rv2.mats()
    mb = MB()
    rng = random.Random(7)
    H = 17.0
    # Battered base (kept within 3.3 on +X for the ladder).
    zprism(mb, [(-3.7, -3.7), (3.3, -3.7), (3.3, 3.7), (-3.7, 3.7)], -0.8, 1.6, m["slate"])
    coursed(mb, m, 0, 0, 1.6, H - 0.6, 6.0, 6.0, rng, 0.62)
    for z in (5.6, 11.2):
        zprism(mb, [(-3.25, -3.25), (3.1, -3.25), (3.1, 3.25), (-3.25, 3.25)], z, z + 0.3, m["slate"])
    # Buttresses on the three faces away from the ladder.
    for (x, y) in ((-3.0, -1.8), (-3.0, 1.8)):
        mb.prism([(0.0, 0.0), (1.2, 0.0), (1.2, 6.0), (0.7, 9.5), (0.0, 12.0)], 1.0, (x, y, 0), m["civic"], rot=(0, 0, 180))
    for sy in (-1, 1):
        mb.prism([(0.0, 0.0), (1.1, 0.0), (1.1, 5.0), (0.6, 8.0), (0.0, 10.5)], 1.0, (0, sy * 3.0, 0), m["civic"], rot=(0, 0, 90 * sy))
        spiral_carving(mb, m, -1.6, sy * 3.02, 6.2, 10.8, 0.4, m["civic"], 2.5, face=sy)
        growth_mark(mb, m, 1.5, sy * 3.05, 8.6, 0.9, m["copper"], face=sy)
    # The outlet on -X: a round arch over a stone channel lip (the fall is placed in Godot).
    for sy in (-1, 1):
        mb.box((0.5, 0.5, 2.6), (-3.1, sy * 1.0, 13.5), m["civic"])
    round_arch(mb, m, 0.75, 14.8, 0.6, 0.35, 0.0, m["civic"], 9, rng)
    mb.box((0.9, 1.6, 0.25), (-3.45, 0, 12.3), m["slate"])
    mb.box((0.15, 1.4, 2.4), (-3.0, 0, 13.6), m["slate"])
    # The sluice pavilion on the deck: four posts at the corners, a copper dome.
    for (x, y) in ((-3.0, -3.0), (-3.0, 3.0), (3.0, -3.0), (3.0, 3.0)):
        mb.lathe([(0.3, 0.0), (0.22, 0.3), (0.2, 3.4), (0.32, 3.7)], (x, y, H + 0.6), m["civic"], 10)
    for sy in (-1, 1):
        mb.box((6.6, 0.45, 0.4), (0, sy * 3.0, H + 4.5), m["civic"])
        mb.box((0.45, 6.6, 0.4), (sy * 3.0, 0, H + 4.5), m["civic"])
    mb.lathe([(3.5, 0.0), (3.2, 0.8), (2.4, 1.9), (1.2, 2.7), (0.3, 3.0), (0.0, 3.05)], (0, 0, H + 4.7), m["copper"], 16)
    growth_mark(mb, m, 0, 0, H + 8.3, 0.7, m["copper"], face=1)
    root(mb, m, [(-5.0, 4.5, -0.6), (-3.6, 3.4, 2.0), (-3.3, 3.2, 6.0), (-3.4, 2.4, 10.0), (-3.3, 1.2, 13.0)], 0.42, 0.1, 8)
    return finish(mb, "vr_junction_tower", True)


def aq_wreck():
    """Lies on the ground beside the fallen bay (local origin on the ground, +Y away from the
    aqueduct axis)."""
    reset()
    m = rv2.mats()
    mb = MB()
    rng = random.Random(9)
    trough = MB()
    zprism(trough, [(-2.4, -1.4), (2.4, -1.4), (2.4, 1.4), (-2.4, 1.4)], 0.0, 0.5, m["civic"])
    for sx in (-1, 1):
        zprism(trough, [(-2.4, sx * 1.4 - 0.2), (2.4, sx * 1.4 - 0.2), (2.4, sx * 1.4 + 0.2), (-2.4, sx * 1.4 + 0.2)], 0.5, 1.4, m["civic"])
    trough.box((4.6, 2.4, 0.05), (0, 0, 0.53), m["slate"])   # was copper: read as a flat teal slab
    ob = trough.build("trough")
    ob.location = (0.6, 3.6, 0.6)
    ob.rotation_euler = (math.radians(14), math.radians(-8), math.radians(25))
    for q in range(7):
        s = rng.uniform(0.6, 1.1)
        mb.prism([(-0.5 * s, 0), (0.5 * s, 0), (0.62 * s, 1.1 * s), (-0.62 * s, 1.1 * s)], 1.2 * s, (rng.uniform(-4, 5), rng.uniform(1.0, 7.0), -0.2), m["civic"], rot=(rng.uniform(-30, 30), rng.uniform(-40, 40), rng.uniform(0, 180)))
    mb.box((2.6, 0.05, 1.6), (-2.6, 5.4, 0.4), m["copper"], rot=(70, 10, 30))
    root(mb, m, [(-5.0, 8.0, -0.4), (-2.5, 5.5, 0.6), (0.0, 4.0, 1.6), (2.0, 3.6, 1.4), (4.6, 2.4, -0.3)], 0.32, 0.12, 7)
    for q in range(6):
        mb.ball(0.5, (rng.uniform(-4, 4), rng.uniform(2, 7), 0.1), m["herb"], scale=(1.4, 1.2, 0.6), segs=8, rings=5)
    return finish(mb, "vr_aq_wreck", True, [ob])


# --------------------------------------------------------------------------- archive --
def rose():
    """Rose window, r 2.2, front +Y: seven blade spokes, cusped inner ring, glowing glass."""
    reset()
    m = v3.mats3()
    mb = MB()
    mb.lathe([(0.0, 0.0), (2.2, 0.0)], (0, 0.05, 0), m["glass"], 36, rot=(-90, 0, 0))
    mb.torus(2.25, 0.16, (0, 0.15, 0), m["lime"], rot=(90, 0, 0), segs=40, sides=6)
    mb.torus(2.55, 0.1, (0, 0.12, 0), m["lime_dark"], rot=(90, 0, 0), segs=40, sides=5)
    mb.torus(0.7, 0.1, (0, 0.15, 0), m["lime"], rot=(90, 0, 0), segs=24, sides=5)
    for i in range(7):
        a = math.tau * i / 7 + math.pi / 2
        out = blade_outline(1.5, 0.14, 0.4, 0.2)
        mb.prism([(x, z) for (x, z) in out], 0.12, (math.cos(a) * 0.72, 0.15, math.sin(a) * 0.72), m["lime"], rot=(0, -math.degrees(a) - 90, 0))
        for k_ in range(3):
            t = math.tau * (i + 0.5) / 7 + math.pi / 2
            mb.torus(0.28, 0.05, (math.cos(t) * 1.55, 0.14, math.sin(t) * 1.55), m["lime"], rot=(90, 0, 0), segs=12, sides=4) if k_ == 0 else None
    mb.ball(0.3, (0, 0.2, 0), m["bronze"], scale=(1, 0.5, 1), segs=10, rings=6)
    return finish(mb, "sr_rose", False, bevel=0.0)


def gallery():
    """6 m of timber ringing gallery: plank floor 1.4 deep (+Y into the room), stone corbels,
    turned balusters and a rail along the front edge."""
    reset()
    m = v3.mats3()
    timber = v3.material("sr_timber", "#5a4232", 0.85)
    mb = MB()
    for i in range(7):
        mb.box((0.84, 1.4, 0.08), (-2.58 + i * 0.86, 0.7, 0.0), timber)
    mb.box((6.0, 0.2, 0.25), (0, 1.32, -0.15), timber)
    for i in range(4):
        x = -2.25 + i * 1.5
        mb.prism([(0.0, 0.0), (1.2, 0.0), (0.0, -1.0)], 0.4, (x, 0, -0.05), m["lime"], rot=(0, 0, 90))
    for i in range(16):
        x = -2.85 + i * 0.38
        mb.lathe([(0.05, 0.0), (0.08, 0.2), (0.05, 0.5), (0.08, 0.75), (0.05, 0.9)], (x, 1.3, 0.04), timber, 8)
    mb.box((6.0, 0.14, 0.12), (0, 1.3, 1.0), timber)
    return finish(mb, "sr_gallery", False, bevel=0.0)


def chandelier():
    reset()
    m = v3.mats3()
    mb = MB()
    mb.torus(1.0, 0.05, (0, 0, 0), m["iron"], segs=28, sides=5)
    mb.torus(0.55, 0.04, (0, 0, 0.35), m["iron"], segs=20, sides=4)
    for i in range(7):
        a = math.tau * i / 7
        x, y = math.cos(a), math.sin(a)
        mb.lathe([(0.0, 0.0), (0.09, 0.02), (0.1, 0.08)], (x, y, 0.03), m["iron"], 8)
        candle(mb, m, x, y, 0.08, 0.04, 0.22)
        mb.limb((x, y, 0.0), (0, 0, 1.6), 0.012, 0.012, m["iron"], 4)
    chain(mb, [Vector((0, 0, 1.6)), Vector((0, 0, 4.0))], 0.03, m["iron"], 5)
    return finish(mb, "sr_chandelier", False, bevel=0.0)


def lectern():
    reset()
    m = v3.mats3()
    timber = v3.material("sr_timber", "#5a4232", 0.85)
    vellum = v3.material("sv_wax", "#d9cdb2", 0.55)
    mb = MB()
    mb.lathe([(0.35, 0.0), (0.12, 0.15), (0.09, 1.0), (0.14, 1.05)], (0, 0, 0), timber, 8)
    mb.box((0.7, 0.5, 0.05), (0, 0, 1.12), timber, rot=(-25, 0, 0))
    mb.box((0.62, 0.42, 0.04), (0, 0.0, 1.16), vellum, rot=(-25, 0, 0))
    mb.box((0.02, 0.4, 0.05), (0, 0, 1.18), timber, rot=(-25, 0, 0))
    chain(mb, [Vector((0.3, -0.1, 1.15)), Vector((0.35, -0.05, 0.7)), Vector((0.12, 0.0, 0.4))], 0.015, m["iron"], 4)
    return finish(mb, "sr_lectern", False, bevel=0.0)


def floor_rose():
    """A 4 m inlaid floor rose: bronze ring, a seven-pointed slate star, lime border stones."""
    reset()
    m = v3.mats3()
    mb = MB()
    mb.torus(2.0, 0.05, (0, 0, 0.01), m["bronze"], segs=48, sides=4)
    mb.torus(1.7, 0.03, (0, 0, 0.01), m["bronze"], segs=40, sides=4)
    star = []
    for q in range(14):
        a = math.tau * q / 14 + math.pi / 2
        r = 1.65 if q % 2 == 0 else 0.7
        star.append((math.cos(a) * r, math.sin(a) * r))
    zprism(mb, star, -0.01, 0.02, m["slate"])
    mb.lathe([(0.0, 0.0), (0.4, 0.0), (0.4, 0.03)], (0, 0, 0.0), m["bronze"], 14)
    for q in range(28):
        a = math.tau * q / 28
        mb.box((0.36, 0.2, 0.03), (math.cos(a) * 1.85, math.sin(a) * 1.85, 0.0), m["lime"] if q % 2 else m["lime_dark"], rot=(0, 0, math.degrees(a) + 90))
    return finish(mb, "sr_floor_rose", False, bevel=0.0)


JOBS = {
    "vr_aq_cutwater": aq_cutwater,
    "vr_aq_dress_a": lambda: aq_dress("vr_aq_dress_a", 0),
    "vr_aq_dress_b": lambda: aq_dress("vr_aq_dress_b", 1),
    "vr_aq_dress_c": lambda: aq_dress("vr_aq_dress_c", 2),
    "vr_junction_tower": junction_tower,
    "vr_aq_wreck": aq_wreck,
    "sr_rose": rose,
    "sr_gallery": gallery,
    "sr_chandelier": chandelier,
    "sr_lectern": lectern,
    "sr_floor_rose": floor_rose,
}

if __name__ == "__main__":
    for k_, f in JOBS.items():
        if ONLY is None or k_ in ONLY:
            f()
    print("REGION_PASS3_DONE")
