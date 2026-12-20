"""Vareth region kit (worldwide environment pass, docs/REGION_ART_STANDARDS.md).

  blender -b --factory-startup --python tools/blender/build_region_vareth.py -- [out_dir] [only,...]

Vareth's own language, not the Sanctuary's: the old civic stone of a forest people (round arches,
spiral-and-leaf carving, the Growth's three-leaf mark), always bound, split or lifted by living
roots; Hearthward's timber built by people who adapted to the forest rather than cleared it.

  vr_hearth_gate      Hearthward's east gatehouse (timber on stone footings, roofed, a root grown through)
  vr_warden_arch      a ruined warden arch for the Heartwood Basin, roots pouring over it
  vr_warden_colonnade a colonnade fragment with a fallen drum, bound by roots
  vr_warden_statue    the ancient warden, kneeling with a branch crown, half taken by the roots
  vr_growth_cradle    carved stone ribs and roots cradling the Monarch's growth node
Material names are Vareth's (bound in vareth_kit.gd): v_civic, v_slate, v_copper, timber,
timber_dark, shingle, v_bark, v_lamp.
"""
import importlib.util
import math
import os
import random
import sys

import bpy
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
_spec = importlib.util.spec_from_file_location("sv3v", os.path.join(HERE, "build_sanctum_v3.py"))
v3 = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(v3)
v2 = v3.v2
_spec1 = importlib.util.spec_from_file_location("kit1v", os.path.join(HERE, "build_sanctuary_monuments.py"))
kit1 = importlib.util.module_from_spec(_spec1)
_spec1.loader.exec_module(kit1)
MB, reset, material, chain, catmull = v3.MB, v3.reset, v3.material, v3.chain, v3.catmull

ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = ARGS[0] if ARGS else os.path.join(HERE, "..", "..", "assets", "environment", "vareth", "region")
ONLY = ARGS[1].split(",") if len(ARGS) > 1 else None
BLEND = os.path.join(HERE, "..", "..", "assets", "blender_sources", "region_vareth")
os.makedirs(OUT, exist_ok=True)
os.makedirs(BLEND, exist_ok=True)
v2.OUT, v2.BLEND = OUT, BLEND


def mats():
    return {
        "civic": material("v_civic", "#8f8a74", 0.85),
        "slate": material("v_slate", "#3a3832", 0.8),
        "copper": material("v_copper", "#5a6c56", 0.6, 0.5),
        "timber": material("timber", "#6a5038", 0.9),
        "timber_dark": material("timber_dark", "#3e2e22", 0.9),
        "shingle": material("shingle", "#4a4032", 0.9),
        "bark": material("v_bark", "#4a3c2e", 0.95),
        "lamp": material("v_lamp", "#ffc070", 0.4, 0.0, "#ffa040", 2.2),
    }


def root(mb, m, pts, r0, r1, segs=7, per=5):
    """A tapering root along a smoothed path (r0 at the start, r1 at the end)."""
    path = catmull([Vector(p) for p in pts], per)
    n = len(path)
    for i in range(n - 1):
        t0, t1 = i / (n - 1), (i + 1) / (n - 1)
        mb.limb(path[i], path[i + 1], r0 + (r1 - r0) * t0, r0 + (r1 - r0) * t1, m["bark"], segs)


def spiral_carving(mb, m, x, y, z0, z1, r, mat, turns=2.5, face=1):
    """The forest people's spiral-and-leaf band, carved proud of a face (y = face plane)."""
    pts = []
    n = 40
    for i in range(n + 1):
        t = i / n
        a = t * math.tau * turns
        pts.append(Vector((x + math.cos(a) * r, y + face * (0.04 + 0.02 * math.sin(a)), z0 + t * (z1 - z0))))
    chain(mb, pts, 0.045, mat, 5)
    for i in range(0, n, 5):   # leaves along the spiral
        p = pts[i]
        mb.ball(0.11, (p.x, p.y + face * 0.03, p.z), mat, scale=(0.6, 0.35, 1.3), segs=6, rings=4)


def growth_mark(mb, m, x, y, z, s, mat, face=1):
    """The Growth's mark: three leaves rising from one stem in a ring."""
    mb.torus(0.55 * s, 0.05 * s, (x, y, z), mat, rot=(90, 0, 0), segs=24, sides=5)
    mb.limb((x, y, z - 0.45 * s), (x, y, z + 0.05 * s), 0.05 * s, 0.04 * s, mat, 5)
    for ang in (-50, 0, 50):
        a = math.radians(ang)
        mb.ball(0.18 * s, (x + math.sin(a) * 0.22 * s, y + face * 0.02, z + 0.1 * s + math.cos(a) * 0.22 * s), mat, scale=(0.55, 0.4, 1.4), segs=7, rings=4)


def round_arch(mb, m, half, spring, depth, band, y=0.0, mat=None, blocks=13, rng=None, broken_after=None):
    """Voussoirs of a round arch (the forest people's arch is round, not pointed)."""
    for i in range(blocks):
        if broken_after is not None and i >= broken_after:
            break
        a0 = math.pi * i / blocks
        a1 = math.pi * (i + 1) / blocks
        r_in, r_out = half, half + band + (0.12 if i == blocks // 2 else 0.0)
        pts = [(math.cos(a0) * r_in, spring + math.sin(a0) * r_in), (math.cos(a0) * r_out, spring + math.sin(a0) * r_out),
               (math.cos(a1) * r_out, spring + math.sin(a1) * r_out), (math.cos(a1) * r_in, spring + math.sin(a1) * r_in)]
        # shrink each block slightly for the joint
        cx = sum(p[0] for p in pts) / 4
        cz = sum(p[1] for p in pts) / 4
        pts = [(cx + (p[0] - cx) * 0.96, cz + (p[1] - cz) * 0.96) for p in pts]
        mb.prism(pts, depth + (rng.uniform(-0.04, 0.04) if rng else 0.0), (0, y, 0), mat or m["civic"])


def coursed(mb, m, x, y, z0, z1, w, d, rng, course=0.55, mat=None):
    z = z0
    i = 0
    while z < z1 - 0.02:
        h = min(course, z1 - z)
        mb.box((w + (0.08 if i % 2 else -0.04) + rng.uniform(-0.03, 0.03), d + rng.uniform(-0.03, 0.03), h - 0.04), (x + rng.uniform(-0.02, 0.02), y, z + h * 0.5), mat or m["civic"])
        z += h
        i += 1


# ------------------------------------------------------------------------------ Hearthward --
def hearth_gate():
    """Span along X (posts at x = +-3.2), passage along Y. Placed at yaw 90 in Godot."""
    reset()
    m = mats()
    mb = MB()
    rng = random.Random(5)
    for sx in (-1, 1):
        x = sx * 3.2
        coursed(mb, m, x, 0, -0.5, 1.0, 1.25, 1.25, rng, 0.5)
        mb.box((1.45, 1.45, 0.16), (x, 0, 1.06), m["slate"])
        mb.box((0.52, 0.52, 6.4), (x, 0, 1.14 + 3.2), m["timber_dark"])
        for sy in (-1, 1):   # braces
            mb.limb((x, sy * 0.25, 2.2), (x, sy * 1.5, 1.15), 0.09, 0.09, m["timber"], 6)
            mb.box((0.3, 0.3, 0.28), (x, sy * 1.5, 1.14), m["timber_dark"])
        for dx in (-1, 1):   # knee braces into the tie beam
            mb.limb((x, 0, 4.6), (x - sx * 1.1 if dx > 0 else x - sx * 1.1, 0, 5.9), 0.1, 0.1, m["timber"], 6)
        # a lantern on an iron bracket
        mb.limb((x, -0.3, 4.9), (x, -0.95, 4.9), 0.03, 0.03, m["slate"], 5)
        mb.box((0.26, 0.26, 0.38), (x, -0.95, 4.62), m["lamp"])
        mb.box((0.34, 0.34, 0.06), (x, -0.95, 4.84), m["slate"])
    # Tie beam, the carved sign board (the name is cut in Godot at 6.2), a gabled shingle roof.
    mb.box((7.6, 0.5, 0.5), (0, 0, 6.0), m["timber_dark"])
    mb.box((4.4, 0.12, 0.9), (0, -0.32, 6.2), m["timber"])
    for sx in (-1, 1):
        mb.ball(0.16, (sx * 2.35, -0.38, 6.2), m["timber_dark"], scale=(1, 0.5, 1), segs=8, rings=5)
    for sx in (-1, 1):
        mb.box((0.3, 0.3, 1.6), (sx * 3.2, 0, 7.0), m["timber_dark"])
    mb.box((7.0, 0.36, 0.36), (0, 0, 7.75), m["timber"])
    roof_y = 1.6
    for sy in (-1, 1):
        for row in range(5):
            z = 7.95 + row * 0.26
            y = sy * (roof_y - row * 0.3)
            mb.box((7.8 - row * 0.02, 0.42, 0.06), (0, y, z), m["shingle"], rot=(sy * -40, 0, 0))
    mb.box((7.9, 0.22, 0.22), (0, 0, 9.3), m["timber_dark"])
    for sx in (-1, 1):   # gable ends: carved bargeboards ending in leaf curls
        mb.prism([(-0.08, 0.0), (0.08, 0.0), (0.08 + roof_y, -1.4), (roof_y - 0.08, -1.4)], 0.1, (sx * 3.85, 0, 9.3), m["timber"], rot=(0, 0, 90))
    # A young tree has grown up through the north post's footing and into the roof.
    root(mb, m, [(3.9, 0.9, -0.2), (3.7, 0.6, 0.8), (3.55, 0.42, 2.4), (3.45, 0.36, 4.4), (3.1, 0.6, 6.6), (2.5, 0.9, 8.6), (1.8, 1.2, 9.9)], 0.24, 0.06, 7)
    root(mb, m, [(3.55, 0.42, 2.4), (4.4, 0.2, 1.2), (5.0, 0.6, -0.2)], 0.12, 0.06, 6)
    root(mb, m, [(3.1, 0.6, 6.6), (3.9, 0.3, 7.8), (4.4, 0.6, 8.6)], 0.08, 0.03, 5)
    ob = mb.build("gate_parts")
    return v2.finish_objs([ob], "vr_hearth_gate")


# ------------------------------------------------------------------------- basin ruins --
def warden_arch():
    """Two piers and the half of a round arch still standing; roots pour over its back.
    Front +Y faces the basin centre."""
    reset()
    m = mats()
    mb = MB()
    rng = random.Random(11)
    half, spring = 2.6, 5.2
    for sx in (-1, 1):
        x = sx * (half + 0.7)
        mb.box((2.0, 2.0, 0.8), (x, 0, 0.1), m["slate"])
        coursed(mb, m, x, 0, 0.5, spring, 1.4, 1.4, rng, 0.6)
        mb.box((1.7, 1.7, 0.35), (x, 0, spring + 0.1), m["slate"])
        spiral_carving(mb, m, x, 0.72, 1.0, spring - 0.6, 0.38, m["civic"])
    round_arch(mb, m, half, spring + 0.28, 1.3, 1.0, 0, m["civic"], 13, rng, broken_after=9)
    growth_mark(mb, m, -3.3, 0.74, spring - 1.3, 1.0, m["copper"])
    # Fallen voussoirs at the foot, half buried.
    for q in range(5):
        x = rng.uniform(-1.0, 3.4)
        y = rng.uniform(0.8, 3.2)
        mb.box((1.0, 1.25, 0.7), (x, y, 0.2), m["civic"], rot=(rng.uniform(-18, 18), rng.uniform(-30, 30), rng.uniform(0, 90)))
    # Roots: from the cliff behind, over the broken crown, down the right pier, into the ground.
    root(mb, m, [(0.5, -4.0, 9.5), (0.8, -1.6, 8.6), (1.4, -0.2, 7.9), (2.6, 0.2, 7.0), (3.3, 0.8, 4.8), (3.6, 1.6, 1.8), (3.4, 2.6, -0.3)], 0.55, 0.2, 9)
    root(mb, m, [(-1.0, -4.0, 9.0), (-1.6, -1.2, 8.3), (-2.9, -0.4, 7.4), (-3.6, 0.5, 5.2), (-4.0, 0.2, 2.6), (-4.6, 1.0, -0.2)], 0.42, 0.16, 8)
    root(mb, m, [(1.4, -0.2, 7.9), (0.6, 0.6, 6.2), (0.3, 0.9, 4.6)], 0.16, 0.05, 6)
    root(mb, m, [(3.3, 0.8, 4.8), (2.4, 1.6, 3.0), (1.6, 2.6, -0.2)], 0.2, 0.08, 6)
    ob = mb.build("warch_parts")
    return v2.finish_objs([ob], "vr_warden_arch")


def warden_colonnade():
    """Three columns of the warden's colonnade; one has fallen, its drums rolled apart."""
    reset()
    m = mats()
    mb = MB()
    rng = random.Random(12)
    H = 6.6
    xs = (-3.2, 0.0, 3.2)
    mb.box((9.4, 2.2, 0.5), (0, 0, 0.0), m["slate"])
    for i, x in enumerate(xs):
        if i == 2:
            # Fallen: a stub, then the drums lying toward the basin, the capital beyond.
            mb.lathe([(0.62, 0.0), (0.56, 1.6)], (x, 0, 0.25), m["civic"], 14)
            for q in range(3):
                mb.lathe([(0.55, 0.0), (0.55, 1.3)], (x + 0.4 + q * 0.2, 1.6 + q * 1.45, 0.55), m["civic"], 14, rot=(90, 0, rng.uniform(-14, 14)))
            mb.box((1.6, 1.6, 0.7), (x + 1.4, 6.6, 0.35), m["civic"], rot=(0, 18, 30))
            continue
        mb.lathe([(0.82, 0.0), (0.82, 0.3), (0.66, 0.5), (0.6, H - 0.7), (0.72, H - 0.4), (0.95, H - 0.05), (0.95, H)], (x, 0, 0.25), m["civic"], 16)
        spiral_carving(mb, m, x, 0.0, 1.2, H - 1.0, 0.62, m["civic"], turns=3.0, face=0)
        mb.box((2.1, 2.1, 0.4), (x, 0, H + 0.45), m["slate"])
    # The architrave across the two standing columns, carved with the Growth's mark.
    mb.box((5.6, 1.6, 0.9), (-1.6, 0, H + 1.1), m["civic"])
    growth_mark(mb, m, -1.6, 0.82, H + 1.1, 0.6, m["copper"])
    mb.box((1.4, 1.5, 0.8), (1.7, 0.1, H + 1.0), m["civic"], rot=(0, -22, 0))   # its broken end
    # Roots binding the standing pair.
    root(mb, m, [(-4.8, -2.6, 9.4), (-3.9, -1.0, 7.9), (-3.4, -0.6, 5.6), (-3.0, 0.7, 3.2), (-2.4, 1.6, 0.6), (-1.6, 2.6, -0.2)], 0.42, 0.14, 8)
    root(mb, m, [(-3.4, -0.6, 5.6), (-2.6, -0.8, 4.4), (-0.5, -0.7, 3.6), (0.6, -0.5, 2.0), (1.4, -1.2, -0.2)], 0.22, 0.1, 6)
    ob = mb.build("col_parts")
    return v2.finish_objs([ob], "vr_warden_colonnade")


def warden_statue():
    """The ancient warden: kneeling, a branch crown, both hands on a staff; roots climb the robe
    and one arm of the crown has grown into a living branch."""
    reset()
    m = mats()
    mb = MB()
    objs = []
    body = MB()
    hand, tilt = kit1.figure(body, 6.2, m["civic"], m["slate"], "kneel", hood=True)
    ob = body.build("warden")
    objs.append(ob)
    s = 6.2 / 9.0
    head = Vector((0, 0.2 * s, 7.9 * s))
    # Plinth: a low drum carved with the spiral band.
    mb.lathe([(2.4, 0.0), (2.4, 0.5), (2.2, 0.62), (2.2, 0.7)], (0, 0, -0.7), m["slate"], 18)
    # The staff, planted before the knees.
    mb.limb((0, hand.y + 0.05, -0.1), (0, hand.y + 0.05, hand.z + 2.4), 0.09, 0.07, m["civic"], 7)
    growth_mark(mb, m, 0, hand.y + 0.05, hand.z + 2.75, 0.55, m["copper"])
    # Branch crown: stone tines, one grown into living wood.
    for k_, ang in enumerate((-60, -32, -10, 10, 32, 60)):
        a = math.radians(ang)
        tip = head + Vector((math.sin(a) * 1.0, -0.1, 0.9 + math.cos(a) * 0.3))
        mid = head + Vector((math.sin(a) * 0.45, 0.0, 0.5))
        mat = m["bark"] if k_ == 4 else m["civic"]
        mb.limb(head + Vector((math.sin(a) * 0.25, 0, 0.25)), mid, 0.08, 0.06, mat, 6)
        mb.limb(mid, tip, 0.06, 0.025, mat, 6)
        if k_ == 4:
            root(mb, m, [tuple(tip), tuple(tip + Vector((0.6, -0.2, 0.7))), tuple(tip + Vector((1.4, 0.1, 1.2)))], 0.05, 0.02, 5)
    # Roots climbing from the ground over the robe and the plinth.
    root(mb, m, [(2.8, -1.2, -0.3), (2.0, -0.8, 0.2), (1.4, -0.4, 1.4), (1.1, 0.4, 2.6), (0.6, 0.9, 3.4)], 0.3, 0.06, 7)
    root(mb, m, [(-2.9, -0.6, -0.3), (-1.9, -0.2, 0.1), (-1.3, 0.6, 0.9), (-1.0, 1.0, 1.8)], 0.26, 0.06, 7)
    root(mb, m, [(0.4, -2.8, -0.3), (0.2, -1.6, 0.4), (-0.2, -0.9, 1.6), (-0.4, -0.6, 3.2), (-0.2, -0.4, 4.4)], 0.22, 0.05, 6)
    ob2 = mb.build("warden_parts")
    return v2.finish_objs(objs + [ob2], "vr_warden_statue")


def growth_cradle():
    """Around the node deck (centre at the origin, deck radius 2.2): seven? no - the forest people
    count in threes: nine carved ribs in three groups rise from a ring footing and lean inward,
    roots running up between them. The sector toward +X+Y (the root spans' landing) stays open."""
    reset()
    m = mats()
    mb = MB()
    rng = random.Random(21)
    R = 3.3
    open_dir = math.atan2(0.75, 0.66)     # local direction of the spans' landing
    for g in range(3):
        for j in range(3):
            a = math.radians(-120 + g * 100 + j * 24) + open_dir + math.pi
            d = Vector((math.cos(a), math.sin(a), 0))
            base = d * R + Vector((0, 0, -0.6))
            pts = [base, d * (R + 0.15) + Vector((0, 0, 1.6)), d * (R - 0.2) + Vector((0, 0, 3.4)), d * (R - 1.0) + Vector((0, 0, 4.8)), d * (R - 1.7) + Vector((0, 0, 5.4))]
            path = catmull(pts, 5)
            for i in range(len(path) - 1):
                t = i / (len(path) - 1)
                mb.limb(path[i], path[i + 1], 0.32 - 0.2 * t, 0.3 - 0.2 * t, m["civic"], 7)
            # carved bands on each rib
            for t in (0.25, 0.5):
                p = path[int(t * (len(path) - 1))]
                mb.torus(0.3 - 0.2 * t, 0.05, tuple(p), m["copper"], rot=(0, 90, math.degrees(a)), segs=12, sides=4)
            if j == 1:
                growth_mark(mb, m, *(d * (R + 0.34) + Vector((0, 0, 1.4))), 0.5, m["copper"])
        # a root rising between the groups
        a = math.radians(-120 + g * 100 + 72) + open_dir + math.pi
        d = Vector((math.cos(a), math.sin(a), 0))
        root(mb, m, [tuple(d * (R + 1.8) + Vector((0, 0, -0.8))), tuple(d * (R + 0.5) + Vector((0, 0, 1.0))), tuple(d * (R - 0.3) + Vector((0, 0, 3.2))), tuple(d * (R - 1.4) + Vector((0, 0, 5.0)))], 0.34, 0.08, 7)
    # Ring footing in segments, broken where the spans land.
    for q in range(14):
        a = math.tau * q / 14 + open_dir + math.pi / 14
        if abs(math.atan2(math.sin(a - open_dir), math.cos(a - open_dir))) < 0.55:
            continue
        d = Vector((math.cos(a), math.sin(a), 0))
        mb.box((1.3, 0.7, 0.8), tuple(d * R + Vector((0, 0, -0.5))), m["slate"], rot=(0, 0, math.degrees(a) + 90))
    ob = mb.build("cradle_parts")
    return v2.finish_objs([ob], "vr_growth_cradle")


JOBS = {
    "vr_hearth_gate": hearth_gate,
    "vr_warden_arch": warden_arch,
    "vr_warden_colonnade": warden_colonnade,
    "vr_warden_statue": warden_statue,
    "vr_growth_cradle": growth_cradle,
}

if __name__ == "__main__":
    for k_, f in JOBS.items():
        if ONLY is None or k_ in ONLY:
            f()
    print("REGION_VARETH_DONE")
