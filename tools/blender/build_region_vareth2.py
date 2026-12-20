"""Vareth region pass, part 2: richer replacements for the settlement, dungeon and aqueduct kit.

  blender -b --factory-startup --python tools/blender/build_region_vareth2.py -- [out_dir] [only,...]

Writes to assets/environment/vareth/region/ under the ORIGINAL piece names. vareth_kit.arch()
looks in that folder first, so every place that uses a piece gets the new one, with the same
footprint (measured from the v2 pieces) so routes, NPC paths and colliders hold.

Hearthward: timber on stone plinths, braced frames with plaster infill, jettied upper floors,
shingle or thatch roofs on rafters with carved bargeboards, chimneys, porches, shutters, lit
windows, drying herbs, and roots that the builders worked round rather than cut.
Rootbound halls: pilasters split by living roots, round ribs with roots along them, niches with
a kneeling warden relief, a frieze of the Growth procession, spiral columns with leaf capitals.
"""
import importlib.util
import math
import os
import random
import sys

import bpy
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
_spec = importlib.util.spec_from_file_location("rv1", os.path.join(HERE, "build_region_vareth.py"))
rv = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(rv)
v3, v2, kit1 = rv.v3, rv.v2, rv.kit1
MB, reset, material = v3.MB, v3.reset, v3.material
root, spiral_carving, growth_mark, round_arch, coursed = rv.root, rv.spiral_carving, rv.growth_mark, rv.round_arch, rv.coursed

ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = ARGS[0] if ARGS else os.path.join(HERE, "..", "..", "assets", "environment", "vareth", "region")
ONLY = ARGS[1].split(",") if len(ARGS) > 1 else None
BLEND = os.path.join(HERE, "..", "..", "assets", "blender_sources", "region_vareth")
os.makedirs(OUT, exist_ok=True)
os.makedirs(BLEND, exist_ok=True)
v2.OUT, v2.BLEND = OUT, BLEND


def mats():
    m = rv.mats()
    m.update({
        "thatch": material("thatch", "#8a7448", 0.95),
        "iron": material("v_iron", "#3a3632", 0.6, 0.5),
        "cloth": material("v_cloth", "#8c8576", 0.95),
        "cloth_red": material("v_cloth_red", "#7a2a24", 0.95),
        "herb": material("v_herb", "#5a6a34", 0.9),
    })
    return m


LIGHT = {"palisade_segment", "frieze", "hall_pilaster", "root_curtain", "market_stall"}


def finish(mb, name, objs=()):
    ob = mb.build(name + "_parts")
    v2.BEVEL_W = 0.0 if name in LIGHT else 0.035
    return v2.finish_objs(list(objs) + [ob], name)


# ------------------------------------------------------------------------------- timber kit --
def plinth(mb, m, W, D, h, rng, door_x=None, door_w=1.4):
    """A coursed stone plinth round the footprint (a gap for the door's steps on the front)."""
    for (sx, sy, L, along_x) in ((0, 1, W, True), (0, -1, W, True), (1, 0, D, False), (-1, 0, D, False)):
        n = max(2, int(L / 0.75))
        for c in range(2):
            z = c * h * 0.5
            off = (c % 2) * 0.35
            for i in range(n):
                u0 = -L * 0.5 + (L / n) * i + off * (1 if i else 0)
                u1 = min(L * 0.5, u0 + L / n + (off if i == 0 else 0))
                if u1 - u0 < 0.12:
                    continue
                uc = (u0 + u1) * 0.5
                if along_x and sy > 0 and door_x is not None and abs(uc - door_x) < door_w * 0.5:
                    continue
                size = ((u1 - u0) - 0.04, 0.5 + rng.uniform(-0.03, 0.04), h * 0.5 - 0.03)
                p = (uc, sy * (D * 0.5 - 0.22), z + h * 0.25) if along_x else (sx * (W * 0.5 - 0.22), uc, z + h * 0.25)
                mb.box(size if along_x else (size[1], size[0], size[2]), p, m["civic"])
    mb.box((W - 0.5, D - 0.5, 0.2), (0, 0, h - 0.1), m["timber_dark"])          # the floor


def frame_wall(mb, m, x0, x1, y, z0, z1, rng, face=1, windows=(), door=None, infill=True, lit=0.4):
    """A braced timber-frame wall along X at plane y: sill, head, posts, braces, plaster panels,
    windows (centre x list) with shutters, an optional door (centre x, width)."""
    L = x1 - x0
    mb.box((L + 0.2, 0.26, 0.24), ((x0 + x1) * 0.5, y, z0 + 0.12), m["timber_dark"])
    mb.box((L + 0.3, 0.28, 0.26), ((x0 + x1) * 0.5, y, z1 - 0.13), m["timber_dark"])
    n = max(2, int(L / 1.5))
    xs = [x0 + L * i / n for i in range(n + 1)]
    for x in xs:
        mb.box((0.24, 0.26, z1 - z0), (x, y, (z0 + z1) * 0.5), m["timber_dark"])
    for i in range(n):
        xa, xb = xs[i], xs[i + 1]
        xc = (xa + xb) * 0.5
        win = any(abs(xc - w) < (xb - xa) * 0.5 for w in windows)
        dr = door is not None and abs(xc - door[0]) < (xb - xa) * 0.5
        if infill and not dr:
            mb.box((xb - xa - 0.22, 0.12, z1 - z0 - 0.48), (xc, y - face * 0.05, (z0 + z1) * 0.5), m["civic"])
        if dr:
            w, hgt = door[1], min(2.3, z1 - z0 - 0.3)
            mb.box((xb - xa - 0.22, 0.12, z1 - z0 - 0.48 - hgt), (xc, y - face * 0.05, z0 + hgt + (z1 - z0 - hgt) * 0.5), m["civic"])
            for q in range(4):   # plank door
                mb.box((w / 4 - 0.02, 0.08, hgt - 0.05), (door[0] - w * 0.375 + q * w / 4, y - face * 0.02, z0 + hgt * 0.5), m["timber"])
            mb.box((w, 0.06, 0.08), (door[0], y + face * 0.03, z0 + hgt * 0.75), m["iron"])
            mb.box((w + 0.4, 0.32, 0.22), (door[0], y, z0 + hgt + 0.11), m["timber_dark"])
            continue
        if win:
            zc = z0 + (z1 - z0) * 0.55
            ww, wh = min(0.9, (xb - xa) - 0.5), 0.9
            mb.box((ww, 0.14, wh), (xc, y + face * 0.02, zc), m["lamp"] if rng.random() < lit else m["slate"])
            mb.box((ww + 0.2, 0.2, 0.1), (xc, y + face * 0.05, zc - wh * 0.5 - 0.04), m["timber_dark"])
            mb.box((0.06, 0.16, wh), (xc, y + face * 0.05, zc), m["timber_dark"])
            for sx in (-1, 1):   # shutters, one hanging askew now and then
                ang = rng.choice((0, 0, 18))
                mb.box((ww * 0.5, 0.05, wh), (xc + sx * (ww * 0.5 + ww * 0.25), y + face * 0.1, zc), m["timber"], rot=(0, 0, sx * ang))
        elif infill and (xb - xa) > 1.0 and rng.random() < 0.7:
            mb.limb((xa + 0.1, y + face * 0.03, z0 + 0.2), (xb - 0.1, y + face * 0.03, z1 - 0.2), 0.07, 0.07, m["timber_dark"], 5)


def gable_roof(mb, m, W, D, z0, pitch, rng, kind="shingle", over=0.6):
    """Ridge along X. Courses of shingles (or a thick thatch) on rafters, barge boards and a
    carved ridge finial at each end."""
    run = D * 0.5 + over
    rise = run * math.tan(math.radians(pitch))
    slope = math.hypot(run, rise)
    for sy in (-1, 1):
        if kind == "thatch":
            for r in range(4):
                t = (r + 0.5) / 4
                y = sy * run * (1 - t)
                z = z0 + rise * t
                mb.box((W + 2 * over + 0.1 - r * 0.05, slope / 4 + 0.25, 0.42), (0, y, z), m["thatch"], rot=(sy * -pitch, 0, 0))
        else:
            rows = max(4, int(slope / 0.42))
            for r in range(rows):
                t = (r + 0.5) / rows
                y = sy * run * (1 - t)
                z = z0 + rise * t + 0.08
                xoff = 0.18 if r % 2 else 0.0
                mb.box((W + 2 * over - xoff, slope / rows + 0.14, 0.07), (xoff * 0.5 * (-1 if r % 4 == 1 else 1), y, z), m["shingle"], rot=(sy * -pitch, 0, 0))
        n = max(3, int((W + 2 * over) / 0.9))
        for i in range(n + 1):   # rafter ends under the eaves
            x = -(W * 0.5 + over) + (W + 2 * over) * i / n
            mb.box((0.14, 0.5, 0.16), (x, sy * (run - 0.12), z0 - 0.05), m["timber_dark"], rot=(sy * -pitch, 0, 0))
    mb.box((W + 2 * over + 0.3, 0.24, 0.24), (0, 0, z0 + rise + 0.12), m["timber_dark"])
    for sx in (-1, 1):
        x = sx * (W * 0.5 + over + 0.05)
        for sy in (-1, 1):
            mb.limb((x, 0, z0 + rise + 0.1), (x, sy * run, z0 - 0.05), 0.09, 0.09, m["timber"], 5)
        mb.prism([(-run, z0 - 0.05), (run, z0 - 0.05), (0.0, z0 + rise)], 0.1, (x - sx * 0.12, 0, 0), m["timber"], rot=(0, 0, 90))
        # crossed bargeboard ends carved as leaves
        for sy in (-1, 1):
            mb.ball(0.16, (x, sy * 0.35, z0 + rise + 0.42), m["timber"], scale=(0.5, 0.6, 1.4), segs=6, rings=4)
    return rise


def gable_end(mb, m, W, D, z0, rise, sx):
    """Plaster gable triangle with a little vent."""
    x = sx * W * 0.5
    mb.prism([(-D * 0.5, z0), (D * 0.5, z0), (0.0, z0 + rise * D * 0.5 / (D * 0.5 + 0.6))], 0.2, (x, 0, 0), m["civic"], rot=(0, 0, 90))
    mb.box((0.18, 0.5, 0.35), (x + sx * 0.08, 0, z0 + rise * 0.45), m["slate"])


def chimney(mb, m, x, y, z0, z1, rng):
    coursed(mb, m, x, y, z0, z1, 0.9, 0.9, rng, 0.38)
    mb.box((1.05, 1.05, 0.16), (x, y, z1 + 0.05), m["slate"])
    mb.box((0.5, 0.5, 0.35), (x, y, z1 + 0.3), m["slate"])


def porch(mb, m, x, w, y0, depth, h, rng):
    for sx in (-1, 1):
        px = x + sx * (w * 0.5)
        mb.box((0.38, 0.38, 0.3), (px, y0 + depth, 0.15), m["civic"])
        mb.box((0.2, 0.2, h - 0.3), (px, y0 + depth, 0.3 + (h - 0.3) * 0.5), m["timber_dark"])
        mb.limb((px, y0 + depth, h - 0.6), (px, y0 + depth - 0.6, h), 0.06, 0.06, m["timber"], 5)
    mb.box((w + 0.5, 0.22, 0.2), (x, y0 + depth, h), m["timber_dark"])
    for r in range(4):
        t = (r + 0.5) / 4
        mb.box((w + 0.9, depth / 4 + 0.15, 0.06), (x, y0 + depth * t + 0.15, h + 0.35 - 0.3 * t), m["shingle"], rot=(-16, 0, 0))
    for q in range(3):   # steps up the plinth
        mb.box((w * 0.7, 0.4, 0.2 * (3 - q)), (x, y0 + 0.2 + q * 0.4, 0.1 * (3 - q)), m["civic"])


def herbs(mb, m, x0, x1, y, z, rng):
    mb.limb((x0, y, z), (x1, y, z), 0.03, 0.03, m["timber"], 4)
    x = x0 + 0.2
    while x < x1 - 0.1:
        mb.ball(0.12, (x, y, z - 0.18), m["herb"], scale=(0.6, 0.6, 1.3), segs=6, rings=4)
        x += rng.uniform(0.28, 0.45)


def house(name, W, D, H, rng, storeys=1, roof="shingle", pitch=48, porch_on=True, chim=True, plinth_h=0.8, roots=True, jetty=True):
    reset()
    m = mats()
    mb = MB()
    plinth(mb, m, W, D, plinth_h, rng, door_x=0.0)
    z = plinth_h
    hs = 2.6
    for s_ in range(storeys):
        j = 0.35 if (s_ > 0 and jetty) else 0.0
        Wj, Dj = W - 0.5 + j * 0.0, D - 0.5 + 2 * j
        if s_ > 0:   # jetty beams
            for i in range(int(W / 0.9) + 1):
                mb.box((0.16, Dj + 0.25, 0.18), (-W * 0.5 + 0.3 + i * 0.9, 0, z - 0.05), m["timber_dark"])
        wins = [-W * 0.3, W * 0.3] if s_ == 0 else [-W * 0.22, W * 0.22]
        frame_wall(mb, m, -Wj * 0.5, Wj * 0.5, Dj * 0.5, z, z + hs, rng, 1, wins, (0.0, 1.2) if s_ == 0 else None)
        frame_wall(mb, m, -Wj * 0.5, Wj * 0.5, -Dj * 0.5, z, z + hs, rng, -1, [0.0])
        # side walls (along Y): built along X then turned
        for sx in (-1, 1):
            side = MB()
            frame_wall(side, m, -Dj * 0.5, Dj * 0.5, 0.0, z, z + hs, rng, 1, [0.0] if s_ else [])
            ob = side.build("side")
            ob.rotation_euler[2] = math.radians(90 * sx)
            ob.location = (sx * Wj * 0.5, 0, 0)
            mb_objs.append(ob)
        z += hs
    rise = gable_roof(mb, m, W - 0.5, D - 0.5 + (0.7 if storeys > 1 and jetty else 0), z, pitch, rng, roof)
    for sx in (-1, 1):
        gable_end(mb, m, W - 0.5, D - 0.5 + (0.7 if storeys > 1 and jetty else 0), z, rise, sx)
    if chim:
        chimney(mb, m, W * 0.5 - 0.7, -D * 0.25, 0.0, z + rise * 0.8 + 0.6, rng)
    if porch_on:
        porch(mb, m, 0.0, 2.4, D * 0.5 - 0.25, 1.4, plinth_h + 2.6, rng)
    if roots:
        root(mb, m, [(-W * 0.5 - 1.6, D * 0.2, -0.3), (-W * 0.5 - 0.3, D * 0.15, 0.4), (-W * 0.5 + 0.1, D * 0.05, 0.9), (-W * 0.5 + 0.2, -D * 0.4, 0.75), (-W * 0.5 - 0.6, -D * 0.6, -0.2)], 0.26, 0.1, 7)
    return m, mb, z, rise


mb_objs = []


def build_house(name, W, D, H, seed, **kw):
    global mb_objs
    mb_objs = []
    rng = random.Random(seed)
    extra = kw.pop("extra", None)
    m, mb, z, rise = house(name, W, D, H, rng, **kw)
    if extra:
        extra(mb, m, rng, W, D, z, rise)
    return finish(mb, name, mb_objs)


def herbalist_extra(mb, m, rng, W, D, z, rise):
    herbs(mb, m, -W * 0.45, -1.0, D * 0.5 + 0.35, z - 0.2, rng)
    herbs(mb, m, 1.0, W * 0.45, D * 0.5 + 0.35, z - 0.2, rng)
    for q in range(5):   # pots of herbs on the plinth
        x = -W * 0.45 + q * 0.5
        mb.lathe([(0.16, 0.0), (0.2, 0.25), (0.16, 0.3)], (x, D * 0.5 + 0.6, 0.0), m["civic"], 10)
        mb.ball(0.2, (x, D * 0.5 + 0.6, 0.38), m["herb"], segs=7, rings=4)


def longhouse_extra(mb, m, rng, W, D, z, rise):
    # carved door posts with the Growth mark, a bench along the front
    for sx in (-1, 1):
        spiral_carving(mb, m, sx * 1.0, D * 0.5 + 1.55, 0.8, 3.0, 0.14, m["timber"], 2.0, 1)
    growth_mark(mb, m, 0, D * 0.5 + 0.12, z + rise * 0.35, 0.8, m["copper"])
    mb.box((3.0, 0.45, 0.12), (-W * 0.3, D * 0.5 + 0.6, 0.45), m["timber"])


def workshop():
    """Hollis's workshop: a stone-backed timber shed with an open front under a long lean-to,
    a workbench, a sawpit trestle, timber stacked in the rafters and a hoist arm."""
    global mb_objs
    mb_objs = []
    reset()
    m = mats()
    mb = MB()
    rng = random.Random(31)
    W, D = 7.6, 5.4
    plinth(mb, m, W, D, 0.4, rng)
    coursed(mb, m, 0, -D * 0.5 + 0.35, 0.4, 2.6, W, 0.6, rng, 0.5)        # stone back wall
    for sx in (-1, 1):
        side = MB()
        frame_wall(side, m, -D * 0.5 + 0.6, D * 0.5 - 0.3, 0.0, 0.4, 3.2, rng, 1, [])
        ob = side.build("side")
        ob.rotation_euler[2] = math.radians(90 * sx)
        ob.location = (sx * (W * 0.5 - 0.2), 0, 0)
        mb_objs.append(ob)
    for x in (-W * 0.5 + 0.2, -1.3, 1.3, W * 0.5 - 0.2):   # open front posts on stones
        mb.box((0.4, 0.4, 0.3), (x, D * 0.5 - 0.2, 0.15), m["civic"])
        mb.box((0.26, 0.26, 3.0), (x, D * 0.5 - 0.2, 1.8), m["timber_dark"])
        for sx in (-1, 1):
            if abs(x + sx * 0.7) < W * 0.5:
                mb.limb((x, D * 0.5 - 0.2, 2.6), (x + sx * 0.7, D * 0.5 - 0.2, 3.25), 0.07, 0.07, m["timber"], 5)
    mb.box((W + 0.3, 0.3, 0.28), (0, D * 0.5 - 0.2, 3.3), m["timber_dark"])
    # Lean-to roof falling to the front.
    for r in range(8):
        t = (r + 0.5) / 8
        mb.box((W + 0.9, (D + 1.2) / 8 + 0.12, 0.07), (0, -D * 0.5 + (D + 1.2) * t, 4.15 - 0.95 * t), m["shingle"], rot=(-11, 0, 0))
    for i in range(9):
        x = -W * 0.5 + W * i / 8
        mb.box((0.14, D + 1.1, 0.16), (x, 0.55, 3.55), m["timber_dark"], rot=(-11, 0, 0))
    # Timber stacked across the tie beams, a bench with tools, a trestle with a log.
    for q in range(6):
        mb.box((W - 1.0, 0.2, 0.18), (0, -1.0 + q * 0.24, 3.45), m["timber"])
    mb.box((3.2, 0.9, 0.12), (-1.6, 0.6, 1.0), m["timber"])
    for (x, y) in ((-3.0, 0.25), (-0.2, 0.25), (-3.0, 0.95), (-0.2, 0.95)):
        mb.box((0.12, 0.12, 0.95), (x, y, 0.5), m["timber_dark"])
    mb.box((0.5, 0.06, 0.12), (-2.2, 0.7, 1.1), m["iron"])
    mb.limb((-1.4, 0.5, 1.08), (-0.9, 0.8, 1.08), 0.03, 0.03, m["iron"], 4)
    for sx in (-1, 1):
        mb.limb((2.2 + sx * 0.6, 0.3, 0.4), (2.2, 0.3, 1.1), 0.06, 0.06, m["timber_dark"], 5)
        mb.limb((2.2 + sx * 0.6, 1.4, 0.4), (2.2, 1.4, 1.1), 0.06, 0.06, m["timber_dark"], 5)
    mb.lathe([(0.32, 0.0), (0.32, 2.4)], (2.2, -0.4, 1.4), m["bark"], 10, rot=(-90, 0, 0))
    mb.limb((W * 0.5 - 0.2, D * 0.5 - 0.2, 3.3), (W * 0.5 + 1.4, D * 0.5 + 0.4, 3.6), 0.1, 0.08, m["timber_dark"], 5)
    mb.limb((W * 0.5 + 1.3, D * 0.5 + 0.4, 3.55), (W * 0.5 + 1.3, D * 0.5 + 0.4, 2.0), 0.02, 0.02, m["iron"], 4)
    return finish(mb, "workshop", mb_objs)


def storehouse():
    """The seed store: a granary raised on staddle stones (rats), steps up to the door,
    a stone ground course and a steep shingle roof."""
    global mb_objs
    mb_objs = []
    reset()
    m = mats()
    mb = MB()
    rng = random.Random(41)
    W, D = 5.2, 5.0
    for x in (-W * 0.5 + 0.4, 0.0, W * 0.5 - 0.4):
        for y in (-D * 0.5 + 0.4, 0.0, D * 0.5 - 0.4):
            mb.lathe([(0.3, 0.0), (0.18, 0.55), (0.15, 0.6)], (x, y, 0.0), m["civic"], 10)
            mb.lathe([(0.0, 0.0), (0.42, 0.02), (0.44, 0.12), (0.0, 0.18)], (x, y, 0.6), m["civic"], 12)
    mb.box((W + 0.2, D + 0.2, 0.25), (0, 0, 0.92), m["timber_dark"])
    z = 1.05
    frame_wall(mb, m, -W * 0.5, W * 0.5, D * 0.5, z, z + 2.6, rng, 1, [], (0.0, 1.1))
    frame_wall(mb, m, -W * 0.5, W * 0.5, -D * 0.5, z, z + 2.6, rng, -1, [])
    for sx in (-1, 1):
        side = MB()
        frame_wall(side, m, -D * 0.5, D * 0.5, 0.0, z, z + 2.6, rng, 1, [])
        ob = side.build("side")
        ob.rotation_euler[2] = math.radians(90 * sx)
        ob.location = (sx * W * 0.5, 0, 0)
        mb_objs.append(ob)
    rise = gable_roof(mb, m, W, D, z + 2.6, 52, rng)
    for sx in (-1, 1):
        gable_end(mb, m, W, D, z + 2.6, rise, sx)
    for q in range(5):
        mb.box((1.2, 0.36, 0.16), (0, D * 0.5 + 0.35 + q * 0.38, 0.95 - q * 0.2), m["timber"])
    for sx in (-1, 1):
        mb.limb((sx * 0.65, D * 0.5 + 0.2, 1.0), (sx * 0.65, D * 0.5 + 2.0, 0.0), 0.06, 0.06, m["timber_dark"], 5)
    for q in range(4):   # sacks waiting by the steps
        mb.ball(0.32, (1.4 + (q % 2) * 0.55, D * 0.5 + 1.1 + (q // 2) * 0.5, 0.25), m["cloth"], scale=(1, 0.8, 0.9), segs=8, rings=5)
    return finish(mb, "storehouse", mb_objs)


def palisade():
    """A 6 m run of sharpened stakes lashed to two rails, braced, uneven; thickness within 0.45 m
    so the box collider from its bounds stays as it was."""
    reset()
    m = mats()
    mb = MB()
    rng = random.Random(51)
    x = -2.9
    while x < 2.95:
        r = rng.uniform(0.11, 0.15)
        h = rng.uniform(3.6, 4.4)
        tilt = rng.uniform(-3, 3)
        mb.lathe([(r, 0.0), (r * 0.95, h - 0.5), (0.02, h)], (x, rng.uniform(-0.04, 0.04), -0.3), m["timber"] if rng.random() < 0.7 else m["timber_dark"], 7, rot=(0, tilt, 0))
        x += r * 2 + 0.02
    for z in (1.0, 2.8):
        mb.box((6.1, 0.12, 0.14), (0, 0.15, z), m["timber_dark"])
        for q in range(6):
            mb.torus(0.12, 0.03, (-2.5 + q, 0.12, z), m["bark"], rot=(90, 0, 0), segs=8, sides=4)
    root(mb, m, [(rng.uniform(-2, 2), -0.2, -0.3), (0.3, -0.18, 0.8), (1.2, -0.2, 1.4), (2.0, -0.15, 1.1)], 0.09, 0.03, 5)
    return finish(mb, "palisade_segment")


def market_stall():
    reset()
    m = mats()
    mb = MB()
    rng = random.Random(61)
    for (x, y, h) in ((-1.35, -0.95, 2.5), (1.35, -0.95, 2.5), (-1.35, 0.95, 2.0), (1.35, 0.95, 2.0)):
        mb.box((0.14, 0.14, h), (x, y, h * 0.5), m["timber_dark"])
    mb.box((2.8, 1.0, 0.1), (0, 0.4, 0.9), m["timber"])
    mb.box((2.8, 0.1, 0.8), (0, 0.9, 0.45), m["timber"])
    for i in range(7):   # striped awning, sagging
        mb.box((0.42, 2.3, 0.04), (-1.26 + i * 0.42, 0.0, 2.25 - 0.02 * (i % 2)), m["cloth_red"] if i % 2 else m["cloth"], rot=(-12, 0, 0))
    for q in range(5):
        mb.box((0.38, 0.32, 0.22), (-1.0 + q * 0.5, 0.3, 1.06), m["timber"])
        mb.ball(0.1, (-1.0 + q * 0.5, 0.3, 1.2), m["herb"] if q % 2 else m["cloth"], segs=6, rings=4)
    herbs(mb, m, -1.2, 1.2, -0.85, 2.15, rng)
    return finish(mb, "market_stall")


# ------------------------------------------------------------------------- Rootbound halls --
def hall_pilaster():
    """1.36 wide, 0.8 deep (into the room, +Y), 7.74 tall; a root has split it."""
    reset()
    m = mats()
    mb = MB()
    rng = random.Random(71)
    mb.box((1.4, 0.9, 0.5), (0, 0.42, 0.25), m["slate"])
    mb.box((1.2, 0.75, 0.2), (0, 0.4, 0.6), m["civic"])
    coursed(mb, m, -0.32, 0.38, 0.7, 6.9, 0.5, 0.7, rng, 0.62)
    coursed(mb, m, 0.32, 0.38, 0.7, 6.9, 0.5, 0.7, rng, 0.62)
    spiral_carving(mb, m, -0.32, 0.74, 1.2, 6.4, 0.16, m["civic"], 3.0)
    mb.lathe([(0.55, 0.0), (0.7, 0.4), (0.72, 0.5)], (0, 0.4, 6.9), m["civic"], 12, scale=(1, 0.65, 1))
    for q in range(5):
        a = math.pi * q / 4
        mb.ball(0.13, (math.cos(a) * 0.55, 0.4 + math.sin(a) * 0.32 + 0.12, 7.05), m["civic"], scale=(0.6, 0.4, 1.4), segs=6, rings=4)
    mb.box((1.45, 0.95, 0.3), (0, 0.45, 7.55), m["slate"])
    root(mb, m, [(0.05, 0.3, 7.9), (0.02, 0.42, 6.0), (0.08, 0.5, 4.0), (-0.05, 0.55, 2.0), (0.3, 0.9, 0.4), (0.7, 1.3, -0.1)], 0.13, 0.2, 6)
    return finish(mb, "hall_pilaster")


def rib_arch():
    """Transverse rib, half-span 5.65 (centred), springing at z 0, round, with roots along it."""
    reset()
    m = mats()
    mb = MB()
    rng = random.Random(72)
    round_arch(mb, m, 5.0, 0.0, 0.9, 0.62, 0.08, m["civic"], 17, rng)
    pts = [(math.cos(math.pi * i / 16) * 5.75, 0.6, math.sin(math.pi * i / 16) * 5.75 - 0.05) for i in range(17)]
    v3.chain(mb, [Vector(p) for p in pts], 0.06, m["copper"], 5)
    growth_mark(mb, m, 0, 0.56, 5.3, 0.45, m["copper"])
    root(mb, m, [(-5.4, 0.1, -0.6), (-5.0, -0.1, 2.2), (-3.6, -0.2, 4.2), (-1.4, -0.25, 5.4), (0.8, -0.2, 5.6), (2.0, -0.4, 4.6), (2.3, -0.4, 3.4)], 0.18, 0.05, 6)
    return finish(mb, "rib_arch")


def wall_niche():
    """2.6 wide, 4.2 tall; a round-headed niche with a warden kneeling in relief, roots behind."""
    reset()
    m = mats()
    mb = MB()
    rng = random.Random(73)
    for sx in (-1, 1):
        coursed(mb, m, sx * 1.05, 0.35, 0.0, 2.8, 0.5, 0.7, rng, 0.56)
    round_arch(mb, m, 0.8, 2.8, 0.7, 0.32, 0.35, m["civic"], 9, rng)
    mb.box((1.6, 0.12, 2.8), (0, 0.02, 1.4), m["slate"])
    mb.box((2.6, 0.9, 0.3), (0, 0.45, 0.15), m["civic"])
    body = MB()
    kit1.figure(body, 2.4, m["civic"], m["slate"], "kneel", hood=True)
    ob = body.build("warden_relief")
    ob.location = (0, 0.25, 0.3)
    ob.scale = (1.0, 0.45, 1.0)
    rv_objs = [ob]
    growth_mark(mb, m, 0, 0.12, 3.1, 0.5, m["copper"])
    root(mb, m, [(0.9, 0.05, 4.3), (0.6, 0.12, 3.3), (0.75, 0.15, 2.0), (0.5, 0.3, 0.6), (0.9, 0.8, 0.0)], 0.09, 0.12, 5)
    return finish(mb, "wall_niche", rv_objs)


def frieze():
    """6.56 long, 1.3 tall, 0.42 deep: the Growth procession, leaves and spirals between bands."""
    reset()
    m = mats()
    mb = MB()
    mb.box((6.56, 0.3, 1.3), (0, 0.15, 0), m["civic"])
    for z in (-0.55, 0.55):
        mb.box((6.56, 0.42, 0.16), (0, 0.21, z), m["slate"])
    for i in range(9):
        x = -2.9 + i * 0.725
        if i % 3 == 1:
            growth_mark(mb, m, x, 0.33, 0.0, 0.62, m["copper"])
        else:
            mb.torus(0.2, 0.05, (x, 0.32, 0.0), m["civic"], rot=(90, 0, 0), segs=14, sides=4)
            mb.ball(0.1, (x, 0.34, 0.0), m["civic"], scale=(1, 0.5, 1), segs=6, rings=4)
    return finish(mb, "frieze")


def column_capital():
    """1.8 square plinth, 6.16 tall: spiral-fluted round column with a leaf capital, roots."""
    reset()
    m = mats()
    mb = MB()
    mb.box((1.8, 1.8, 0.5), (0, 0, 0.25), m["slate"])
    mb.lathe([(0.72, 0.0), (0.72, 0.15), (0.6, 0.3), (0.52, 4.9), (0.62, 5.1)], (0, 0, 0.5), m["civic"], 16)
    spiral_carving(mb, m, 0, 0, 1.0, 5.1, 0.55, m["civic"], 2.5, 0)
    mb.lathe([(0.6, 0.0), (0.85, 0.4), (0.9, 0.5)], (0, 0, 5.6), m["civic"], 16)
    for q in range(8):
        a = math.tau * q / 8
        mb.ball(0.18, (math.cos(a) * 0.75, math.sin(a) * 0.75, 5.75), m["civic"], scale=(0.6, 0.6, 1.5), segs=6, rings=4)
    mb.box((1.8, 1.8, 0.16), (0, 0, 6.08), m["slate"])
    root(mb, m, [(1.3, 0.6, -0.1), (0.7, 0.5, 0.9), (0.5, 0.2, 2.2), (0.55, -0.3, 3.6)], 0.16, 0.05, 6)
    return finish(mb, "column_capital")


def root_curtain():
    reset()
    m = mats()
    mb = MB()
    rng = random.Random(75)
    for q in range(11):
        x, y = rng.uniform(-1.6, 1.7), rng.uniform(-0.8, 0.7)
        L = rng.uniform(2.5, 6.0)
        pts = [(x, y, 0.3), (x + rng.uniform(-0.3, 0.3), y + rng.uniform(-0.3, 0.3), -L * 0.4), (x + rng.uniform(-0.4, 0.4), y + rng.uniform(-0.3, 0.3), -L * 0.75), (x + rng.uniform(-0.4, 0.4), y, -L)]
        root(mb, m, pts, rng.uniform(0.07, 0.16), 0.02, 5, 4)
    mb.box((3.5, 1.6, 0.3), (0.05, -0.05, 0.2), m["civic"], rot=(0, 4, 0))
    return finish(mb, "root_curtain")


def pier_footing():
    """4.4 x 3.4 x 4.24: battered courses, cutwaters up- and downstream, roots and moss."""
    reset()
    m = mats()
    mb = MB()
    rng = random.Random(81)
    z = 0.0
    w, d = 4.2, 3.0
    while z < 4.0:
        h = 0.5
        coursed(mb, m, 0, 0, z, z + h, w, d, rng, 0.5)
        z += h
        w -= 0.06
        d -= 0.05
    for sy in (-1, 1):
        mb.lathe([(1.0, 0.0), (0.75, 3.6), (0.0, 4.1)], (0, sy * 1.5, 0.0), m["civic"], 4, rot=(0, 0, 45), scale=(0.8, 1.4, 1), smooth=False)
    mb.box((4.4, 3.4, 0.24), (0, 0, 4.12), m["slate"])
    root(mb, m, [(2.6, 1.2, -0.2), (2.05, 0.8, 1.2), (2.0, 0.2, 2.6), (1.9, -0.6, 3.9), (1.2, -1.3, 4.2)], 0.24, 0.08, 6)
    return finish(mb, "pier_footing")


def vr_wall():
    """Vareth retaining wall module: 6 m along X, 2 m thick (Y), 10 m high. Battered courses, a
    blind round arcade, a buttress carved with the spiral, a cornice, roots spilling over the top
    and down the face. The outer face is +Y."""
    reset()
    m = mats()
    mb = MB()
    rng = random.Random(91)
    L, T, H = 6.0, 2.0, 10.0
    z = 0.0
    while z < H - 0.6:
        h = rng.uniform(0.55, 0.75)
        inset = min(0.35, z * 0.03)
        x = -L * 0.5
        while x < L * 0.5 - 0.1:
            w = min(rng.uniform(0.9, 1.6), L * 0.5 - x)
            mb.box((w - 0.04, T - inset, h - 0.04), (x + w * 0.5, -inset * 0.5, z + h * 0.5), m["civic"] if rng.random() < 0.85 else m["slate"])
            x += w
        z += h
    for sx in (-1, 1):   # blind arcade: two round arches on short pilasters
        cx = sx * 1.5
        mb.box((0.3, 0.25, 3.0), (cx - 0.95, T * 0.5 - 0.1, 2.5), m["civic"])
        mb.box((0.3, 0.25, 3.0), (cx + 0.95, T * 0.5 - 0.1, 2.5), m["civic"])
        round_arch(mb, m, 0.95, 4.0, 0.3, 0.3, T * 0.5 - 0.1, m["civic"], 9, rng)
        mb.box((1.6, 0.1, 3.0), (cx, T * 0.5 - 0.25, 2.5), m["slate"])
    mb.prism([(0.0, 0.0), (1.1, 0.0), (1.1, 4.0), (0.6, 6.5), (0.0, 8.5)], 1.2, (L * 0.5 - 0.1, T * 0.5, 0), m["civic"], rot=(0, 0, 90))
    spiral_carving(mb, m, L * 0.5 - 0.1, T * 0.5 + 1.15, 0.8, 3.6, 0.3, m["civic"], 2.0)
    mb.box((L + 0.1, T + 0.5, 0.45), (0, 0.1, H - 0.4), m["slate"])
    for i in range(7):
        mb.box((0.3, 0.3, 0.3), (-2.7 + i * 0.9, T * 0.5 + 0.25, H - 0.75), m["civic"])
    root(mb, m, [(-2.0, -1.2, H + 0.4), (-1.8, 0.6, H + 0.1), (-1.6, 1.25, H - 1.0), (-1.4, 1.3, H - 4.0), (-1.9, 1.35, H - 7.0), (-2.4, 1.8, -0.2)], 0.3, 0.12, 7)
    root(mb, m, [(1.2, -1.0, H + 0.2), (1.0, 1.2, H - 0.6), (0.6, 1.25, H - 2.6), (0.9, 1.2, H - 4.4)], 0.18, 0.05, 6)
    return finish(mb, "vr_wall")


JOBS = {
    "vr_wall": vr_wall,
    "herbalist_hut": lambda: build_house("herbalist_hut", 7.2, 6.8, 6.6, 11, roof="thatch", pitch=50, extra=herbalist_extra),
    "house_long": lambda: build_house("house_long", 10.2, 7.0, 9.0, 13, roof="shingle", pitch=52, extra=longhouse_extra),
    "workshop": workshop,
    "storehouse": storehouse,
    "palisade_segment": palisade,
    "market_stall": market_stall,
    "hall_pilaster": hall_pilaster,
    "rib_arch": rib_arch,
    "wall_niche": wall_niche,
    "frieze": frieze,
    "column_capital": column_capital,
    "root_curtain": root_curtain,
    "pier_footing": pier_footing,
}

if __name__ == "__main__":
    for k_, f in JOBS.items():
        if ONLY is None or k_ in ONLY:
            f()
    print("REGION_VARETH2_DONE")
