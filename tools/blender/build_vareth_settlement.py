"""Hearthward settlement kit v2: building types and the props of daily life.

  blender -b --factory-startup --python tools/blender/build_vareth_settlement.py [-- name ...]

Writes assets/environment/vareth/settlement/*.glb and the .blend sources to
assets/blender_sources/vareth/settlement/. Reuses the bevelled-block helpers of
build_vareth_arch.py (box, cyl, torus, finalize) so the language matches the existing kit.
Material names (bound in vareth_kit.gd): timber, timber_dark, shingle, thatch, v_civic, v_slate,
v_copper, v_cloth, v_cloth_green, v_cloth_red, v_lamp, v_iron, v_herb.
Origin: ground centre; the front (door, open side) faces Blender +Y (Godot -Z).
"""
import math
import os
import random
import sys

import bpy
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "..", "assets", "environment", "vareth", "settlement")
BLEND = os.path.join(HERE, "..", "..", "assets", "blender_sources", "vareth", "settlement")
os.makedirs(OUT, exist_ok=True)
os.makedirs(BLEND, exist_ok=True)

LIB = {"__name__": "vareth_arch_lib", "__file__": os.path.join(HERE, "build_vareth_arch.py")}
exec(compile(open(LIB["__file__"]).read(), LIB["__file__"], "exec"), LIB)
LIB["OUT"] = OUT
reset, box, cyl, torus = LIB["reset"], LIB["box"], LIB["cyl"], LIB["torus"]


def finalize(name):
    LIB["finalize"](name)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(BLEND, name + ".blend"))


def plank_wall(x0, x1, y, z0, h, rng, thick=0.12, along="x", skip=None):
    """Vertical planks of uneven width between x0 and x1 (or y0..y1 when along='y')."""
    x = x0
    while x < x1 - 0.05:
        w = min(rng.uniform(0.3, 0.48), x1 - x)
        c = x + w * 0.5
        if not (skip and skip[0] < c < skip[1]):
            hh = h + rng.uniform(-0.04, 0.04)
            m = "timber" if rng.random() < 0.65 else "timber_dark"
            if along == "x":
                box((w - 0.025, thick, hh), (c, y, z0 + hh * 0.5), m, rot=(0, rng.uniform(-0.01, 0.01), 0), bevel=0.015)
            else:
                box((thick, w - 0.025, hh), (y, c, z0 + hh * 0.5), m, rot=(rng.uniform(-0.01, 0.01), 0, 0), bevel=0.015)
        x += w


def shingle_roof(w, d, z_eave, pitch, rng, overhang=0.7, rows=9, m="shingle", ridge=True):
    run = w * 0.5 + overhang
    rise = run * math.tan(pitch)
    for sx in (-1, 1):
        for r in range(rows):
            t = (r + 0.5) / rows
            x = sx * run * (1.0 - t)
            z = z_eave + rise * t
            # each course is broken into tiles of uneven length so the eave line is ragged
            y = -(d * 0.5 + 0.8)
            while y < d * 0.5 + 0.8:
                L = min(rng.uniform(0.5, 1.1), d * 0.5 + 0.8 - y)
                box((run / rows * 1.35 / math.cos(pitch), L - 0.02, 0.09), (x, y + L * 0.5, z + rng.uniform(-0.015, 0.015)), m,
                    rot=(rng.uniform(-0.02, 0.02), sx * pitch, 0), bevel=0.015)
                y += L
    if ridge:
        box((0.32, d + 1.7, 0.3), (0, 0, z_eave + rise + 0.12), "timber_dark", bevel=0.04)
    return rise


def gable(w, d, z0, rise, rng):
    for sy in (-1, 1):
        steps = 6
        for r in range(steps):
            t = (r + 0.5) / steps
            box((w * (1.0 - t) + 0.05, 0.1, rise / steps + 0.01), (0, sy * d * 0.5, z0 + rise * t), "timber", bevel=0.01)


def shutter_window(x, y, z, side_yaw=0.0, w=0.8, h=0.7):
    # frame, dark opening, two open shutters
    if side_yaw == 0.0:
        box((w + 0.2, 0.16, 0.14), (x, y, z + h * 0.5 + 0.07), "timber_dark", bevel=0.02)
        box((w + 0.25, 0.22, 0.12), (x, y + 0.04, z - h * 0.5 - 0.06), "timber_dark", bevel=0.02)
        box((w, 0.05, h), (x, y + 0.02, z), "v_slate", bevel=0.0)
        for s in (-1, 1):
            box((w * 0.5, 0.05, h), (x + s * (w * 0.75 + 0.05), y + 0.1, z), "timber", rot=(0, 0, s * 0.35), bevel=0.01)
    else:
        box((0.16, w + 0.2, 0.14), (x, y, z + h * 0.5 + 0.07), "timber_dark", bevel=0.02)
        box((0.22, w + 0.25, 0.12), (x + 0.04 * side_yaw, y, z - h * 0.5 - 0.06), "timber_dark", bevel=0.02)
        box((0.05, w, h), (x + 0.02 * side_yaw, y, z), "v_slate", bevel=0.0)


def stone_footing(w, d, h, rng):
    """Footing of individual fieldstones rather than one slab."""
    for sx, sy, L, horiz in [(0, -1, w, True), (0, 1, w, True), (-1, 0, d, False), (1, 0, d, False)]:
        n = max(2, int(L / 0.7))
        for i in range(n):
            t = -L * 0.5 + (i + 0.5) * L / n
            sz = (L / n - 0.04 + rng.uniform(-0.05, 0.05), 0.55 + rng.uniform(-0.08, 0.08), h + rng.uniform(-0.08, 0.08))
            if horiz:
                box(sz, (t, sy * d * 0.5, h * 0.5 - 0.15), "v_civic", rot=(0, 0, rng.uniform(-0.05, 0.05)), bevel=0.08)
            else:
                box((sz[1], sz[0], sz[2]), (sx * w * 0.5, t, h * 0.5 - 0.15), "v_civic", rot=(0, 0, rng.uniform(-0.05, 0.05)), bevel=0.08)
    box((w - 0.3, d - 0.3, 0.15), (0, 0, h - 0.2), "timber_dark", bevel=0.02)   # floor


def chimney(x, y, z0, top):
    z = z0
    i = 0
    while z < top:
        h = 0.42
        box((0.95 + (i % 2) * 0.06, 0.95 - (i % 2) * 0.06, h - 0.03), (x, y, z + h * 0.5), "v_civic", bevel=0.05)
        z += h
        i += 1
    box((1.15, 1.15, 0.14), (x, y, z + 0.07), "v_slate", bevel=0.03)


# ===================================================================================== buildings ==
def house_two_storey():
    """Two-storey dwelling: stone ground floor, jettied timber upper floor, stone chimney,
    shuttered windows, porch with bench and lamp. 6 x 5 m; front +Y."""
    reset()
    rng = random.Random(201)
    w, d = 6.0, 5.0
    stone_footing(w, d, 0.6, rng)
    # ground floor: coursed rubble walls
    for sy in (-1, 1):
        z = 0.5
        row = 0
        while z < 2.9:
            x = -w * 0.5 + (0.3 if row % 2 else 0.0)
            while x < w * 0.5 - 0.05:
                L = min(rng.uniform(0.55, 0.95), w * 0.5 - x)
                c = x + L * 0.5
                if not (sy > 0 and abs(c) < 0.75 and z < 2.4):
                    box((L - 0.04, 0.42, 0.38), (c, sy * (d * 0.5 - 0.1), z + 0.19), "v_civic", bevel=0.06)
                x += L
            z += 0.4
            row += 1
    for sx in (-1, 1):
        z = 0.5
        row = 0
        while z < 2.9:
            y = -d * 0.5 + (0.3 if row % 2 else 0.0)
            while y < d * 0.5 - 0.05:
                L = min(rng.uniform(0.55, 0.95), d * 0.5 - y)
                box((0.42, L - 0.04, 0.38), (sx * (w * 0.5 - 0.1), y + L * 0.5, z + 0.19), "v_civic", bevel=0.06)
                y += L
            z += 0.4
            row += 1
    # door
    box((1.7, 0.4, 0.3), (0, d * 0.5, 2.45), "timber_dark", bevel=0.04)
    plank_wall(-0.6, 0.6, d * 0.5 - 0.02, 0.45, 1.95, rng, thick=0.1)
    box((0.12, 0.06, 0.12), (0.4, d * 0.5 + 0.06, 1.4), "v_iron", bevel=0.0)
    # jettied upper floor (overhangs 0.45 m on the front and back)
    jw, jd = w + 0.3, d + 0.9
    for i in range(7):
        box((0.22, jd + 0.2, 0.24), (-jw * 0.5 + 0.15 + i * (jw - 0.3) / 6, 0, 3.0), "timber_dark", bevel=0.03)
    for sy in (-1, 1):
        plank_wall(-jw * 0.5, jw * 0.5, sy * jd * 0.5, 3.12, 2.3, rng)
        box((jw + 0.25, 0.26, 0.24), (0, sy * jd * 0.5, 5.45), "timber_dark", bevel=0.03)
        for x in (-jw * 0.5, -jw * 0.17, jw * 0.17, jw * 0.5):
            box((0.24, 0.26, 2.4), (x, sy * (jd * 0.5 + 0.02), 4.3), "timber_dark", bevel=0.03)
        # diagonal braces
        for s in (-1, 1):
            box((0.16, 0.18, 1.8), (s * jw * 0.34, sy * (jd * 0.5 + 0.03), 4.3), "timber_dark", rot=(0, s * 0.6, 0), bevel=0.02)
    for sx in (-1, 1):
        plank_wall(-jd * 0.5, jd * 0.5, sx * jw * 0.5, 3.12, 2.3, rng, along="y")
    shutter_window(-1.6, jd * 0.5 + 0.08, 4.3)
    shutter_window(1.6, jd * 0.5 + 0.08, 4.3)
    shutter_window(-1.6, d * 0.5 + 0.12, 1.6, w=0.6, h=0.55)
    shutter_window(jw * 0.5 + 0.08, 0.0, 4.3, side_yaw=1.0)
    # jetty brackets
    for x in (-2.4, 2.4):
        box((0.16, 0.6, 0.16), (x, d * 0.5 + 0.2, 2.75), "timber_dark", rot=(0.7, 0, 0), bevel=0.02)
    rise = shingle_roof(jw, jd, 5.55, 0.82, rng)
    gable(jw, jd, 5.55, rise, rng)
    chimney(-w * 0.5 + 0.6, -d * 0.5 + 0.7, 0.4, 5.55 + rise + 0.8)
    # porch bench and lamp
    box((1.6, 0.4, 0.08), (1.9, d * 0.5 + 0.55, 0.85), "timber", bevel=0.01)
    for x in (1.3, 2.5):
        box((0.1, 0.35, 0.45), (x, d * 0.5 + 0.55, 0.6), "timber_dark", bevel=0.01)
    box((0.08, 0.6, 0.08), (0.95, d * 0.5 + 0.35, 2.2), "v_iron", bevel=0.0)
    box((0.22, 0.22, 0.3), (0.95, d * 0.5 + 0.62, 2.0), "v_lamp", bevel=0.02)
    finalize("house_two_storey")


def workshop():
    """Timber-wright's open workshop: lean-to roof on six posts against a plank back wall,
    workbench, sawhorse with a log, tool rack, plank stack, shavings. 7 x 4.5 m, open to +Y."""
    reset()
    rng = random.Random(202)
    w, d = 7.0, 4.5
    box((w + 0.4, d + 0.4, 0.25), (0, 0, 0.0), "v_civic", bevel=0.06)
    for i in range(14):
        box((w / 14 - 0.03, d, 0.08), (-w * 0.5 + (i + 0.5) * w / 14, 0, 0.16), "timber_dark" if i % 3 else "timber", bevel=0.01)
    for x in (-w * 0.5, 0, w * 0.5):
        cyl(0.16, 3.9, (x, -d * 0.5, 1.95), "timber_dark", verts=8)
        cyl(0.15, 3.0, (x, d * 0.5, 1.5), "timber_dark", verts=8)
    plank_wall(-w * 0.5, w * 0.5, -d * 0.5 - 0.1, 0.1, 3.5, rng)
    plank_wall(-d * 0.5, d * 0.2, -w * 0.5 - 0.1, 0.1, 3.0, rng, along="y")
    for sy, z in ((-1, 3.9), (1, 3.0)):
        box((w + 0.4, 0.24, 0.24), (0, sy * d * 0.5, z), "timber_dark", bevel=0.03)
    pitch = math.atan2(0.9, d)
    for r in range(8):
        y = -d * 0.5 - 0.4 + (r + 0.5) * (d + 1.2) / 8
        z = 3.95 - (y + d * 0.5) * math.tan(pitch) + 0.15
        box((w + 1.0, (d + 1.2) / 8 * 1.25, 0.09), (0, y, z), "shingle", rot=(-pitch, 0, 0), bevel=0.015)
    # workbench + vice + tools
    box((2.6, 0.9, 0.12), (-1.4, -1.2, 0.95), "timber", bevel=0.02)
    for x in (-2.55, -0.25):
        for y in (-1.55, -0.85):
            box((0.12, 0.12, 0.85), (x, y, 0.5), "timber_dark", bevel=0.01)
    box((0.3, 0.25, 0.25), (-0.4, -0.8, 1.12), "v_iron", bevel=0.02)
    box((0.7, 0.05, 0.12), (-1.8, -1.1, 1.05), "v_iron", rot=(0, 0, 0.3), bevel=0.0)
    cyl(0.03, 0.6, (-1.2, -1.3, 1.05), "timber_dark", verts=6, rot=(0, math.pi * 0.5, 0.4))
    # tool rack on the back wall
    box((2.2, 0.08, 0.12), (1.6, -d * 0.5 + 0.05, 2.1), "timber_dark", bevel=0.01)
    for i, L in enumerate((0.9, 1.1, 0.7, 1.0, 0.8)):
        cyl(0.025, L, (0.8 + i * 0.4, -d * 0.5 + 0.12, 2.1 - L * 0.5), "timber", verts=5)
        box((0.18, 0.04, 0.12), (0.8 + i * 0.4, -d * 0.5 + 0.12, 2.1 - L), "v_iron", bevel=0.0)
    # sawhorse with a log
    for x in (1.2, 2.6):
        for s in (-1, 1):
            box((0.08, 0.08, 1.0), (x, 0.6 + s * 0.2, 0.55), "timber_dark", rot=(s * 0.35, 0, 0), bevel=0.01)
    cyl(0.32, 2.4, (1.9, 0.6, 1.15), "timber", verts=10, rot=(0, math.pi * 0.5, 0))
    # plank stack
    for i in range(6):
        box((3.0, 0.32, 0.06), (-1.5, 1.3 + (i % 2) * 0.05, 0.25 + i * 0.07), "timber" if i % 2 else "timber_dark", rot=(0, 0, rng.uniform(-0.04, 0.04)), bevel=0.01)
    finalize("workshop")


def herbalist_hut():
    """Healer's round hut: wattle wall on a stone ring, conical thatch, herb bundles under the
    eaves, a drying rack and a herb bed by the door. r 2.8 m; door +Y."""
    reset()
    rng = random.Random(203)
    R = 2.8
    n = 22
    for i in range(n):
        a = math.tau * i / n
        box((0.75, 0.55, 0.5), (math.cos(a) * R, math.sin(a) * R, 0.15), "v_civic", rot=(0, 0, a + math.pi * 0.5), bevel=0.08)
    for i in range(36):
        a = math.tau * (i + 0.5) / 36
        if abs(math.atan2(math.sin(a - math.pi * 0.5), math.cos(a - math.pi * 0.5))) < 0.28:
            continue
        cyl(0.06, 2.3, (math.cos(a) * (R - 0.05), math.sin(a) * (R - 0.05), 1.5), "timber_dark", verts=5)
        box((0.5, 0.08, 2.1), (math.cos(a) * (R - 0.08), math.sin(a) * (R - 0.08), 1.45), "timber", rot=(0, 0, a + math.pi * 0.5), bevel=0.01)
    # door frame
    for s in (-1, 1):
        cyl(0.11, 2.4, (s * 0.65, R, 1.2), "timber_dark", verts=7)
    box((1.6, 0.22, 0.22), (0, R, 2.45), "timber_dark", bevel=0.03)
    box((1.1, 0.06, 1.9), (0, R - 0.1, 1.05), "v_cloth_green", bevel=0.0)
    # conical thatch in stepped rings
    for k in range(9):
        t = k / 9
        rr = (R + 0.9) * (1.0 - t) + 0.15
        cyl(rr, 0.5, (0, 0, 2.55 + t * 3.4), "thatch", verts=18, r2=rr - 0.42)
    cyl(0.12, 0.8, (0, 0, 6.2), "timber_dark", verts=6)
    # herb bundles under the eaves
    for i in range(10):
        a = math.tau * i / 10 + 0.15
        rr = R + 0.55
        cyl(0.11, 0.42, (math.cos(a) * rr, math.sin(a) * rr, 2.25), "v_herb", verts=6, r2=0.03)
    # drying rack
    for x in (1.6, 3.4):
        cyl(0.05, 1.8, (x, R + 1.4, 0.9), "timber_dark", verts=5)
    cyl(0.035, 2.0, (2.5, R + 1.4, 1.75), "timber", verts=5, rot=(0, math.pi * 0.5, 0))
    for i in range(6):
        cyl(0.09, 0.5, (1.75 + i * 0.3, R + 1.4, 1.45), "v_herb", verts=6, r2=0.02)
    # herb bed
    box((1.6, 0.9, 0.25), (-2.3, R + 1.0, 0.1), "timber_dark", bevel=0.02)
    for i in range(8):
        cyl(0.16, 0.35, (-2.9 + (i % 4) * 0.4, R + 0.8 + (i // 4) * 0.4, 0.4), "v_herb", verts=6, r2=0.05)
    finalize("herbalist_hut")


def storehouse():
    """Grain store raised on staddle stones (keeps the damp and the rats out), plank walls, steps.
    4.5 x 4 m; door +Y."""
    reset()
    rng = random.Random(204)
    w, d = 4.5, 4.0
    for sx in (-1, 0, 1):
        for sy in (-1, 1):
            cyl(0.22, 0.8, (sx * (w * 0.5 - 0.2), sy * (d * 0.5 - 0.2), 0.4), "v_civic", verts=8, r2=0.12)
            cyl(0.42, 0.14, (sx * (w * 0.5 - 0.2), sy * (d * 0.5 - 0.2), 0.86), "v_civic", verts=10)
    box((w + 0.2, d + 0.2, 0.2), (0, 0, 1.03), "timber_dark", bevel=0.03)
    for sy in (-1, 1):
        plank_wall(-w * 0.5, w * 0.5, sy * d * 0.5, 1.13, 2.4, rng, skip=(-0.5, 0.5) if sy > 0 else None)
    for sx in (-1, 1):
        plank_wall(-d * 0.5, d * 0.5, sx * w * 0.5, 1.13, 2.4, rng, along="y")
        for sy in (-1, 1):
            box((0.22, 0.22, 2.5), (sx * w * 0.5, sy * d * 0.5, 2.35), "timber_dark", bevel=0.03)
    box((1.2, 0.08, 2.0), (0, d * 0.5 + 0.3, 2.1), "timber_dark", rot=(0, 0, 0.0), bevel=0.01)
    for i in range(3):
        box((1.2, 0.35, 0.12), (0, d * 0.5 + 0.5 + (2 - i) * 0.35, 0.25 + i * 0.3), "timber", bevel=0.02)
    rise = shingle_roof(w, d, 3.6, 0.7, rng, overhang=0.6, rows=7)
    gable(w, d, 3.6, rise, rng)
    finalize("storehouse")


def communal_fire():
    """The communal hearth: a ring of hearth stones, burnt logs and embers, an iron tripod and pot,
    split-log benches round it. Ring r 0.9 m, benches at r 2.6 m (two gaps for paths)."""
    reset()
    rng = random.Random(205)
    for i in range(12):
        a = math.tau * i / 12
        box((0.45, 0.38, 0.32), (math.cos(a) * 0.95, math.sin(a) * 0.95, 0.12), "v_civic", rot=(0, rng.uniform(-0.15, 0.15), a), bevel=0.1)
    cyl(0.85, 0.06, (0, 0, 0.02), "v_slate", verts=14)
    for i in range(5):
        a = math.tau * i / 5 + 0.3
        cyl(0.09, 1.0, (math.cos(a) * 0.25, math.sin(a) * 0.25, 0.25), "timber_dark", verts=6, rot=(0.9, 0, a))
    cyl(0.4, 0.08, (0, 0, 0.1), "v_lamp", verts=10)
    for i in range(3):
        a = math.tau * i / 3
        cyl(0.025, 1.9, (math.cos(a) * 0.45, math.sin(a) * 0.45, 0.85), "v_iron", verts=5, rot=(-math.sin(a) * 0.25, math.cos(a) * 0.25, 0))
    cyl(0.25, 0.32, (0, 0, 0.75), "v_iron", verts=10, r2=0.3)
    for k in range(6):
        a = math.tau * (k + 0.5) / 6
        if k in (1, 4):
            continue
        cx, cy = math.cos(a) * 2.6, math.sin(a) * 2.6
        cyl(0.22, 1.7, (cx, cy, 0.38), "timber", verts=8, rot=(math.pi * 0.5, 0, a + math.pi * 0.5))
        for s in (-1, 1):
            box((0.4, 0.2, 0.3), (cx + math.cos(a + math.pi * 0.5) * s * 0.65, cy + math.sin(a + math.pi * 0.5) * s * 0.65, 0.14), "timber_dark", rot=(0, 0, a), bevel=0.02)
    finalize("communal_fire")


def shrine():
    """Wayside shrine of the root-wardens: a roofed niche on a stone plinth, a carved stele with a
    leaf-and-root disc in copper, offering bowls and a candle shelf. 1.8 x 1.4 m; front +Y."""
    reset()
    rng = random.Random(206)
    box((1.8, 1.4, 0.5), (0, 0, 0.25), "v_civic", bevel=0.08)
    box((1.5, 1.1, 0.2), (0, 0, 0.6), "v_civic", bevel=0.06)
    box((1.0, 0.45, 1.9), (0, -0.2, 1.65), "v_slate", bevel=0.06)
    torus(0.32, 0.05, (0, 0.04, 2.0), "v_copper", rot=(math.pi * 0.5, 0, 0))
    for i in range(5):
        a = math.tau * i / 5
        box((0.04, 0.03, 0.3), (math.sin(a) * 0.16, 0.06, 2.0 + math.cos(a) * 0.16), "v_copper", rot=(0, a, 0), bevel=0.0)
    for x in (-0.75, 0.75):
        cyl(0.08, 2.4, (x, 0.45, 1.6), "timber_dark", verts=7)
        cyl(0.08, 2.4, (x, -0.55, 1.6), "timber_dark", verts=7)
    for s in (-1, 1):
        for r in range(4):
            box((1.0 / 4 * 1.3, 1.6, 0.06), (s * (0.95 - (r + 0.5) * 0.24), -0.05, 2.85 + (r + 0.5) * 0.12), "shingle", rot=(0, s * 0.45, 0), bevel=0.01)
    box((0.12, 1.7, 0.12), (0, -0.05, 3.35), "timber_dark", bevel=0.02)
    for i, x in enumerate((-0.45, 0.0, 0.45)):
        cyl(0.13, 0.08, (x, 0.45, 0.74), "v_civic" if i != 1 else "v_copper", verts=10, r2=0.09)
    box((1.0, 0.18, 0.05), (0, 0.15, 1.05), "timber", bevel=0.0)
    for x in (-0.3, -0.1, 0.25):
        cyl(0.03, 0.12 + rng.uniform(0, 0.08), (x, 0.15, 1.15), "v_lamp", verts=6)
    finalize("shrine")


# ========================================================================================= props ==
def barrel():
    reset()
    n = 14
    for i in range(n):
        a = math.tau * i / n
        box((0.17, 0.05, 0.9), (math.cos(a) * 0.32, math.sin(a) * 0.32, 0.45), "timber" if i % 4 else "timber_dark", rot=(0, 0, a + math.pi * 0.5), bevel=0.01)
    for z in (0.12, 0.45, 0.78):
        cyl(0.345 if z == 0.45 else 0.335, 0.05, (0, 0, z), "v_iron", verts=16)
    cyl(0.31, 0.04, (0, 0, 0.86), "timber_dark", verts=14)
    finalize("barrel")


def crate(name="crate", s=0.7, seed=207):
    reset()
    rng = random.Random(seed)
    for f in range(3):
        box((s, s, 0.04), (0, 0, s * 0.5 + (f - 1) * (s * 0.5 - 0.02)), "timber", bevel=0.005) if f != 1 else None
    for sy in (-1, 1):
        for i in range(4):
            box((s, 0.04, s / 4 - 0.02), (0, sy * (s * 0.5 - 0.02), (i + 0.5) * s / 4), "timber" if rng.random() < 0.7 else "timber_dark", bevel=0.005)
        for i in range(4):
            box((0.04, s, s / 4 - 0.02), (sy * (s * 0.5 - 0.02), 0, (i + 0.5) * s / 4), "timber", bevel=0.005)
    for sx in (-1, 1):
        for sy in (-1, 1):
            box((0.07, 0.07, s), (sx * (s * 0.5 - 0.01), sy * (s * 0.5 - 0.01), s * 0.5), "timber_dark", bevel=0.01)
    finalize(name)


def crate_stack():
    reset()
    rng = random.Random(208)
    for (x, y, z, sz, yaw) in [(0, 0, 0, 0.75, 0.05), (0.8, 0.05, 0, 0.7, -0.1), (0.35, 0.0, 0.75, 0.65, 0.3), (-0.1, 0.8, 0, 0.6, 0.2)]:
        box((sz, sz, sz), (x, y, z + sz * 0.5), "timber" if rng.random() < 0.6 else "timber_dark", rot=(0, 0, yaw), bevel=0.03)
        for s in (-1, 1):
            box((sz + 0.02, 0.06, 0.06), (x, y + s * 0.0, z + sz * 0.5 + s * sz * 0.35), "timber_dark", rot=(0, 0, yaw), bevel=0.0)
    box((0.9, 0.6, 0.35), (-0.2, -0.75, 0.17), "v_cloth", rot=(0, 0, 0.2), bevel=0.12)
    finalize("crate_stack")


def firewood_stack():
    """Split firewood stacked between two posts under a small plank roof. 2.4 m long."""
    reset()
    rng = random.Random(209)
    for row in range(6):
        for i in range(7):
            x = -1.05 + i * 0.33 + (0.16 if row % 2 else 0.0)
            if x > 1.1:
                continue
            cyl(0.13 + rng.uniform(-0.02, 0.03), 0.7, (x, rng.uniform(-0.04, 0.04), 0.14 + row * 0.25), "timber" if rng.random() < 0.6 else "timber_dark", verts=6, rot=(math.pi * 0.5, 0, 0))
    for x in (-1.3, 1.3):
        cyl(0.07, 1.9, (x, 0, 0.95), "timber_dark", verts=6)
    box((2.9, 1.0, 0.06), (0, 0, 1.95), "shingle", rot=(0.2, 0, 0), bevel=0.01)
    finalize("firewood_stack")


def basket_set():
    reset()
    for (x, y, r, h, m) in [(0, 0, 0.28, 0.4, "v_herb"), (0.55, 0.15, 0.22, 0.32, "v_cloth"), (0.2, 0.55, 0.3, 0.25, "timber")]:
        cyl(r, h, (x, y, h * 0.5), "thatch", verts=12, r2=r * 1.15)
        cyl(r * 0.95, 0.06, (x, y, h - 0.02), m, verts=12)
        torus(r * 1.15, 0.025, (x, y, h), "timber_dark", seg=16)
    finalize("basket_set")


def drying_rack():
    """A-frame rack with hides and herb bundles. 2.4 m."""
    reset()
    for x in (-1.1, 1.1):
        for s in (-1, 1):
            cyl(0.05, 2.0, (x, s * 0.35, 0.95), "timber_dark", verts=5, rot=(s * 0.35, 0, 0))
    cyl(0.04, 2.5, (0, 0, 1.82), "timber", verts=5, rot=(0, math.pi * 0.5, 0))
    cyl(0.035, 2.4, (0, 0.3, 1.1), "timber", verts=5, rot=(0, math.pi * 0.5, 0))
    box((0.9, 0.04, 1.0), (-0.45, 0.05, 1.3), "v_cloth", rot=(0.05, 0, 0.0), bevel=0.0)
    box((0.7, 0.04, 0.85), (0.55, 0.05, 1.38), "v_cloth_red", rot=(0.05, 0, 0.0), bevel=0.0)
    for i in range(6):
        cyl(0.08, 0.45, (-0.9 + i * 0.36, 0.3, 0.85), "v_herb", verts=6, r2=0.02)
    finalize("drying_rack")


def bench_table():
    """Trestle table with two benches, a jug and bowls. 2 m."""
    reset()
    box((2.0, 0.85, 0.08), (0, 0, 0.78), "timber", bevel=0.02)
    for x in (-0.75, 0.75):
        for s in (-1, 1):
            box((0.08, 0.08, 0.85), (x, s * 0.2, 0.38), "timber_dark", rot=(s * 0.35, 0, 0), bevel=0.01)
    for sy in (-1, 1):
        box((1.9, 0.32, 0.07), (0, sy * 0.75, 0.46), "timber", bevel=0.01)
        for x in (-0.75, 0.75):
            box((0.08, 0.28, 0.43), (x, sy * 0.75, 0.21), "timber_dark", bevel=0.01)
    cyl(0.09, 0.25, (0.5, 0.1, 0.95), "v_civic", verts=10, r2=0.06)
    for x in (-0.5, -0.1, 0.2):
        cyl(0.1, 0.05, (x, -0.15, 0.84), "timber_dark", verts=10, r2=0.07)
    finalize("bench_table")


def water_trough():
    reset()
    box((1.8, 0.7, 0.12), (0, 0, 0.1), "timber_dark", bevel=0.02)
    for sy in (-1, 1):
        box((1.8, 0.1, 0.55), (0, sy * 0.3, 0.42), "timber", bevel=0.01)
    for sx in (-1, 1):
        box((0.1, 0.7, 0.55), (sx * 0.85, 0, 0.42), "timber", bevel=0.01)
    box((1.6, 0.5, 0.04), (0, 0, 0.55), "v_slate", bevel=0.0)
    cyl(0.25, 0.6, (1.3, 0.5, 0.3), "timber", verts=10, r2=0.22)
    torus(0.24, 0.02, (1.3, 0.5, 0.45), "v_iron", seg=12)
    finalize("water_trough")


def sack_pile():
    reset()
    rng = random.Random(210)
    for i in range(6):
        x = (i % 3) * 0.55 - 0.55
        y = (i // 3) * 0.45
        ob = cyl(0.26, 0.6, (x + rng.uniform(-0.05, 0.05), y, 0.25 + (0.0 if i < 3 else 0.12)), "v_cloth", verts=8, rot=(math.pi * 0.5 + rng.uniform(-0.2, 0.2), 0, rng.uniform(-0.4, 0.4)))
        ob.scale = (1.0, 0.75, 1.0)
    finalize("sack_pile")


def hand_cart():
    reset()
    box((1.8, 1.0, 0.08), (0, 0, 0.75), "timber", bevel=0.02)
    for sy in (-1, 1):
        box((1.8, 0.06, 0.35), (0, sy * 0.5, 0.95), "timber_dark", bevel=0.01)
        torus(0.42, 0.05, (0.1, sy * 0.6, 0.45), "timber_dark", rot=(math.pi * 0.5, 0, 0), seg=16)
        for k in range(6):
            a = math.pi * k / 6
            box((0.8, 0.04, 0.04), (0.1, sy * 0.6, 0.45), "timber", rot=(0, a, 0), bevel=0.0)
        box((1.6, 0.06, 0.06), (-1.6, sy * 0.35, 0.65), "timber_dark", rot=(0, -0.12, 0), bevel=0.0)
    cyl(0.04, 1.4, (0.1, 0, 0.45), "v_iron", verts=6, rot=(math.pi * 0.5, 0, 0))
    for i in range(3):
        cyl(0.18, 0.9, (-0.3 + i * 0.4, 0, 0.95), "timber", verts=8, rot=(math.pi * 0.5, 0, 0))
    finalize("hand_cart")


def weapon_rack():
    reset()
    box((1.6, 0.25, 0.08), (0, 0, 0.3), "timber_dark", bevel=0.01)
    box((1.6, 0.08, 0.1), (0, -0.05, 1.3), "timber_dark", bevel=0.01)
    for x in (-0.75, 0.75):
        box((0.1, 0.25, 1.5), (x, 0, 0.75), "timber_dark", bevel=0.01)
    for i in range(4):
        x = -0.5 + i * 0.33
        cyl(0.025, 1.8, (x, 0.02, 0.95), "timber", verts=5, rot=(0.1, 0, 0))
        cyl(0.05, 0.25, (x, 0.05, 1.9), "v_iron", verts=4, r2=0.0)
    box((0.5, 0.06, 0.6), (0.55, 0.15, 0.75), "timber", rot=(0.2, 0, 0), bevel=0.02)
    torus(0.2, 0.03, (0.55, 0.19, 0.75), "v_iron", rot=(math.pi * 0.5 - 0.2, 0, 0), seg=12)
    finalize("weapon_rack")


PIECES = [house_two_storey, workshop, herbalist_hut, storehouse, communal_fire, shrine, barrel, crate, crate_stack, firewood_stack,
          basket_set, drying_rack, bench_table, water_trough, sack_pile, hand_cart, weapon_rack]

if __name__ == "__main__":
    only = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    for fn in PIECES:
        if not only or fn.__name__ in only:
            fn()
    print("VARETH_SETTLEMENT_DONE")
