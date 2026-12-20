"""Sanctuary region kit (worldwide environment pass, docs/REGION_ART_STANDARDS.md).

  blender -b --factory-startup --python tools/blender/build_region_sanctuary.py -- [out_dir] [only,...]

Outdoor Order architecture in the Sanctum v3/v4 language (blade arches with crossguard imposts,
quoined ashlar, sevenfold motifs), weathered, with snow on every ledge. Replaces the primitive
box towers, road gates and piers of the Sanctuary; the Godot scripts keep their colliders.

  sr_tower_*      ruined / crenellated / flat Order towers in the sizes the region uses
  sr_road_gate    the courtyard road gates (8 m clear, 6 m+ high) and its broken twin
  sr_watch_dress  exterior of the Northern Watchtower (buttresses, machicolation, parapet)
  sr_via_pier     the Broken Approach viaduct piers
  sr_way_portal   the Ancient Way gate surround in the gorge
Material names sr_* get the scanned stone with snow tops in Godot (scan_reskin.monument_material).
"""
import importlib.util
import math
import os
import random
import sys

import bpy
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
_spec = importlib.util.spec_from_file_location("sv3r", os.path.join(HERE, "build_sanctum_v3.py"))
v3 = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(v3)
v2 = v3.v2
MB, reset, material = v3.MB, v3.reset, v3.material
zprism, chain, blade_outline, voussoirs, hood = v3.zprism, v3.chain, v3.blade_outline, v3.voussoirs, v3.hood

ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = ARGS[0] if ARGS else os.path.join(HERE, "..", "..", "assets", "environments", "sanctuary_monuments")
ONLY = ARGS[1].split(",") if len(ARGS) > 1 else None
BLEND = os.path.join(HERE, "..", "..", "assets", "blender_sources", "region_sanctuary")
os.makedirs(OUT, exist_ok=True)
os.makedirs(BLEND, exist_ok=True)
v2.OUT, v2.BLEND = OUT, BLEND


def mats():
    m = v3.mats3()
    m.update({
        "lime": material("sr_lime", "#c9bda4", 0.8),
        "lime_dark": material("sr_lime_dark", "#8e8370", 0.85),
        "ashlar": material("sr_ashlar", "#b3a68c", 0.85),
        "slate": material("sr_slate", "#3a3e4a", 0.8),
        "snow": material("sr_snow", "#eef2f6", 0.7),
    })
    return m


def snow(mb, m, size, loc, rng=None):
    """A drift on a ledge: a flat slab with a soft rounded crown."""
    x, y, z = loc
    mb.box((size[0], size[1], 0.07), (x, y, z + 0.035), m["snow"])
    if size[0] > 0.6 and size[1] > 0.6:
        mb.ball(0.5, (x, y, z + 0.02), m["snow"], scale=(size[0] * 0.95, size[1] * 0.95, 0.14), segs=10, rings=4)


def ring_course(mb, m, W, D, z, h=0.28, out=0.16, mat="lime_dark", snow_on=True, skip=None):
    """A string course round a W x D body; skip=(face, x0, x1) leaves a gap (doors)."""
    for (sx, sy, ln, along_x) in ((0, 1, W, True), (0, -1, W, True), (1, 0, D, False), (-1, 0, D, False)):
        L = ln + 2 * out
        c = Vector((sx * (W * 0.5 + out * 0.5), sy * (D * 0.5 + out * 0.5), z + h * 0.5))
        size = (L, out, h) if along_x else (out, L, h)
        mb.box(size, tuple(c), m[mat])
        if snow_on:
            snow(mb, m, (size[0], size[1] + 0.02, 0.07) if along_x else (size[0] + 0.02, size[1], 0.07), (c.x, c.y, z + h))


def quoins(mb, m, W, D, z0, z1, rng, course=0.62):
    z = z0
    i = 0
    while z < z1 - 0.05:
        h = min(course, z1 - z)
        for sx in (-1, 1):
            for sy in (-1, 1):
                lx, ly = (0.95, 0.55) if (i + (sx * sy > 0)) % 2 == 0 else (0.55, 0.95)
                mb.box((lx, ly, h - 0.04), (sx * (W * 0.5 - lx * 0.5 + 0.06), sy * (D * 0.5 - ly * 0.5 + 0.06), z + h * 0.5 + rng.uniform(-0.01, 0.01)), m["lime"])
        z += h
        i += 1


def slit(mb, m, face, W, D, u, z, h=1.25):
    """Arrow slit: dark splay in a lime frame on face (+x/-x/+y/-y) at offset u along the face."""
    nx, ny = {"+x": (1, 0), "-x": (-1, 0), "+y": (0, 1), "-y": (0, -1)}[face]
    off = (W if nx else D) * 0.5
    px, py = (nx * (off + 0.01), u) if nx else (u, ny * (off + 0.01))
    size_f = (0.07, 0.62, h + 0.5) if nx else (0.62, 0.07, h + 0.5)
    size_s = (0.09, 0.16, h) if nx else (0.16, 0.09, h)
    mb.box(size_f, (px, py, z), m["lime"])
    mb.box(size_s, (px + nx * 0.02, py + ny * 0.02, z), m["slate"])
    mb.box((size_f[0] + 0.04, size_f[1] + 0.06, 0.12) if nx else (size_f[0] + 0.06, size_f[1] + 0.04, 0.12), (px + nx * 0.03, py + ny * 0.03, z + (h + 0.5) * 0.5), m["lime_dark"])


def blade_panel(mb, m, y, z, L=2.6, w=0.5, depth=0.12, broken=False):
    """The Order's mark on a face: a slate panel with a lime blade standing point-down."""
    mb.box((w * 3.0, 0.08, L + 0.7), (0, y + 0.04, z), m["slate"])
    out = blade_outline(L, w, w * 2.4, L * 0.16)
    if broken:
        out = [(x, zz) for (x, zz) in out if zz > L * 0.35] + [(w * 0.2, L * 0.35), (-w * 0.25, L * 0.3)]
    top = max(zz for (_, zz) in out)
    mb.prism(out, depth, (0, y + 0.08 + depth * 0.5, z - top * 0.5), m["lime"])
    hood_y = y + 0.1
    mb.box((w * 3.4, 0.22, 0.2), (0, hood_y, z + (L + 0.7) * 0.5 + 0.1), m["lime_dark"])
    snow(mb, m, (w * 3.4, 0.22, 0.07), (0, hood_y, z + (L + 0.7) * 0.5 + 0.2))


def jagged(rng, x0, x1, zlo, zhi, n):
    pts = [(x0, 0.0)]
    for i in range(n + 1):
        x = x0 + (x1 - x0) * i / n
        pts.append((x, rng.uniform(zlo, zhi)))
    pts.append((x1, 0.0))
    return pts


def tower(name, W, D, H, top, seed=1, relief=True, slits=True, buttress=True, door=None):
    """An Order tower, base centre at the origin, front +Y. top: broken | crenel | flat."""
    reset()
    m = mats()
    mb = MB()
    rng = random.Random(seed)
    objs = []
    # Footing: two battered steps sunk into the ground.
    mb.box((W + 0.5, D + 0.5, 0.9), (0, 0, -0.15), m["lime_dark"])
    mb.prism([(-(W + 0.5) * 0.5, 0.3), ((W + 0.5) * 0.5, 0.3), (W * 0.5 + 0.04, 0.62), (-W * 0.5 - 0.04, 0.62)], D + 0.5, (0, 0, 0), m["lime_dark"])
    for sx in (-1, 1):  # the sloped water table on the short sides
        mb.box((0.25, D + 0.08, 0.3), (sx * (W * 0.5 + 0.1), 0, 0.46), m["lime_dark"], rot=(0, sx * 38, 0))
    core_top = H if top != "broken" else H * rng.uniform(0.6, 0.68)
    mb.box((W, D, core_top - 0.6), (0, 0, 0.6 + (core_top - 0.6) * 0.5), m["ashlar"])
    quoins(mb, m, W, D, 0.62, core_top, rng)
    courses = [z for z in (H * 0.34, H * 0.67) if z < core_top - 0.6]
    for z in courses:
        ring_course(mb, m, W, D, z)
    if buttress and W >= 4.5:
        for sx in (-1, 1):
            for sy in (-1, 1):
                hb = min(core_top - 0.4, H * 0.42)
                mb.box((0.7, 0.7, hb), (sx * (W * 0.5 + 0.12), sy * (D * 0.5 + 0.12), hb * 0.5), m["lime"])
                mb.box((0.78, 0.78, 0.3), (sx * (W * 0.5 + 0.12), sy * (D * 0.5 + 0.12), hb + 0.0), m["lime_dark"], rot=(0, 0, 0))
                snow(mb, m, (0.78, 0.78, 0.07), (sx * (W * 0.5 + 0.12), sy * (D * 0.5 + 0.12), hb + 0.15))
    if slits:
        for z in [c + 1.6 for c in courses if c + 2.4 < core_top]:
            for face in ("+x", "-x", "-y"):
                if door and face == door[0] and z < door[1] + 1.2:
                    continue
                slit(mb, m, face, W, D, rng.uniform(-0.3, 0.3), z)
    if relief:
        blade_panel(mb, m, D * 0.5, min(core_top - 2.4, H * 0.5), L=min(2.6, H * 0.18), broken=(top == "broken"))
    if top == "crenel":
        # Corbel table, a projecting parapet, merlons with snow.
        for (ln, along_x, sgn) in ((W, True, 1), (W, True, -1), (D, False, 1), (D, False, -1)):
            n = max(3, int(ln / 0.9))
            for i in range(n):
                u = -ln * 0.5 + ln * (i + 0.5) / n
                p = (u, sgn * (D * 0.5 + 0.18), H - 0.55) if along_x else (sgn * (W * 0.5 + 0.18), u, H - 0.55)
                mb.box((0.34, 0.36, 0.5) if along_x else (0.36, 0.34, 0.5), p, m["lime_dark"])
        PW = 0.5
        for (sx, sy) in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            if sy:
                mb.box((W + 0.72, PW, 1.1), (0, sy * (D * 0.5 + 0.36 - PW * 0.5), H + 0.25), m["ashlar"])
            else:
                mb.box((PW, D + 0.72, 1.1), (sx * (W * 0.5 + 0.36 - PW * 0.5), 0, H + 0.25), m["ashlar"])
        mb.box((W + 0.8, D + 0.8, 0.22), (0, 0, H - 0.19), m["lime"])
        for (ln, along_x, sgn) in ((W + 0.72, True, 1), (W + 0.72, True, -1), (D + 0.72, False, 1), (D + 0.72, False, -1)):
            n = max(2, int(ln / 1.4))
            for i in range(n):
                if rng.random() < 0.18:
                    continue   # a few merlons have fallen
                u = -ln * 0.5 + ln * (i + 0.5) / n
                off = (D if along_x else W) * 0.5 + 0.36 - PW * 0.5
                p = (u, sgn * off, H + 1.2) if along_x else (sgn * off, u, H + 1.2)
                sz = (0.7, PW, 0.8) if along_x else (PW, 0.7, 0.8)
                mb.box(sz, p, m["ashlar"])
                snow(mb, m, (sz[0], sz[1], 0.07), (p[0], p[1], H + 1.6))
    elif top == "flat":
        mb.box((W + 0.5, D + 0.5, 0.35), (0, 0, H - 0.17), m["lime_dark"])
        snow(mb, m, (W + 0.45, D + 0.45, 0.07), (0, 0, H))
    else:
        # Broken crown: the four walls stand to ragged heights round a hollow, snow lies inside.
        t = 0.85
        span = H - core_top
        for (sx, sy) in ((0, 1), (0, -1), (1, 0), (-1, 0)):
            ln = W if sy else D
            outline = jagged(rng, -ln * 0.5, ln * 0.5, span * 0.15, span * rng.uniform(0.8, 1.05), 7)
            if sy:
                mb.prism(outline, t, (0, sy * (D * 0.5 - t * 0.5), core_top), m["ashlar"])
            else:
                mb.prism(outline, t, (sx * (W * 0.5 - t * 0.5), 0, core_top), m["ashlar"], rot=(0, 0, 90))
        snow(mb, m, (W - 2 * t, D - 2 * t, 0.07), (0, 0, core_top))
        # Fallen blocks at the foot.
        for q in range(7):
            a = rng.uniform(0, math.tau)
            r = max(W, D) * 0.5 + rng.uniform(0.9, 2.4)
            s = rng.uniform(0.45, 0.95)
            mb.box((s * 1.3, s, s * 0.8), (math.cos(a) * r, math.sin(a) * r, s * 0.3), m["ashlar"], rot=(rng.uniform(-20, 20), rng.uniform(-25, 25), rng.uniform(0, 90)))
    ob = mb.build(name + "_parts")
    return v2.finish_objs(objs + [ob], name)


# ------------------------------------------------------------------------------- road gate --
def road_gate(name="sr_road_gate", broken=False):
    """Clear 8 m wide; the blade arch springs at 3.0 and crowns ~7.4; an attic carries the road's
    name (the sign is cut in Godot at 9.0). Piers 1.6 wide at x = +-4.8, depth 1.6."""
    reset()
    m = mats()
    mb = MB()
    rng = random.Random(9 if not broken else 19)
    h, spring, k = 4.0, 3.0, 1.1
    Dg = 1.6
    for sx in (-1, 1):
        x = sx * 4.8
        mb.box((2.1, Dg + 0.6, 0.7), (x, 0, 0.1), m["lime_dark"])
        mb.box((1.6, Dg, spring + 0.1), (x, 0, 0.45 + (spring - 0.45) * 0.5), m["ashlar"])
        for z in (1.4, 2.4):
            mb.box((1.7, Dg + 0.1, 0.12), (x, 0, z), m["lime_dark"])
        # Engaged blade column on the outer face of each pier.
        for sy in (-1, 1):
            mb.lathe([(0.24, 0.0), (0.24, spring - 0.5)], (x, sy * (Dg * 0.5 + 0.1), 0.45), m["lime"], 10)
            mb.lathe([(0.24, 0.0), (0.36, 0.25), (0.4, 0.35)], (x, sy * (Dg * 0.5 + 0.1), spring - 0.05), m["lime"], 10)
        v3.crossguard(mb, sx * (h + 0.05), sx, spring, 0, m["lime"], 1.0, Dg + 0.2)
    top = 9.8 if not broken else 8.6
    # Spandrel wall and attic.
    cv, apex = v3.arch_curve(h + 0.85, spring, k * h / (h + 0.85), 24)
    out = [(-5.6, spring)] + cv + [(5.6, spring), (5.6, top), (-5.6, top)]
    if broken:
        out = [(-5.6, spring)] + cv + [(5.6, spring), (5.6, 8.1), (3.8, 8.9), (2.2, 8.0), (0.6, 8.6), (-1.4, 7.9), (-3.0, 9.1), (-5.6, 8.4)]
    mb.prism(out, Dg - 0.2, (0, 0, 0), m["ashlar"])
    voussoirs(mb, h, spring, 0.85, 0, Dg, m["lime"], m["lime_dark"], n=17, k=k)
    for sy in (-1, 1):
        hood(mb, h, spring, 0.85, sy * (Dg * 0.5 + 0.05), m["lime"], k=k)
    if not broken:
        for sy in (-1, 1):
            mb.box((11.4, 0.3, 0.3), (0, sy * 0.78, top - 1.85), m["lime_dark"])     # the attic band
            mb.box((5.4, 0.06, 0.95), (0, sy * 0.71, top - 1.15), m["slate"])          # the name panel
            mb.box((11.6, 0.4, 0.34), (0, sy * 0.62, top - 0.1), m["lime_dark"])
        snow(mb, m, (11.7, Dg + 0.1, 0.07), (0, 0, top + 0.07))
        # Seven blade finials on the cornice, the middle one tallest.
        for i in range(7):
            x = (i - 3) * 1.55
            L = 1.25 - abs(i - 3) * 0.12
            if i == 5:
                L = 0.55   # snapped
            mb.prism(blade_outline(L, 0.16, 0.42, 0.18), 0.12, (x, 0, top + 0.07), m["lime"])
    else:
        for q in range(9):
            a = rng.uniform(0, math.tau)
            r = rng.uniform(3.0, 6.5)
            s = rng.uniform(0.4, 0.9)
            mb.box((s * 1.4, s, s * 0.7), (math.cos(a) * r * 1.2, 1.6 + abs(math.sin(a)) * r * 0.4, s * 0.25), m["ashlar"], rot=(rng.uniform(-15, 15), rng.uniform(-15, 15), rng.uniform(0, 90)))
    for sx in (-1, 1):
        snow(mb, m, (2.1, Dg + 0.5, 0.07), (sx * 4.8, 0, 0.45))
    ob = mb.build(name + "_parts")
    return v2.finish_objs([ob], name)


# --------------------------------------------------------------------------- watchtower --
def watch_dress():
    """Wraps the Northern Watchtower (walls' outer faces at +-4.2, door on +X, top at 13)."""
    reset()
    m = mats()
    mb = MB()
    rng = random.Random(33)
    F = 4.2
    H = 13.0
    # Battered footing (gap at the door on +X).
    for (sx, sy) in ((0, 1), (0, -1), (-1, 0)):
        if sy:
            mb.box((2 * F + 0.5, 0.3, 0.7), (0, sy * (F + 0.12), 0.2), m["lime_dark"])
        else:
            mb.box((0.3, 2 * F + 0.5, 0.7), (sx * (F + 0.12), 0, 0.2), m["lime_dark"])
    for sy in (-1, 1):
        mb.box((0.3, F - 1.2, 0.7), (F + 0.12, sy * (F * 0.5 + 0.6), 0.2), m["lime_dark"])
    # Corner buttresses, stepped in two stages, snow on each set-off.
    for sx in (-1, 1):
        for sy in (-1, 1):
            cx, cy = sx * (F + 0.1), sy * (F + 0.1)
            mb.box((1.1, 1.1, 6.0), (cx, cy, 3.0), m["lime"])
            mb.box((0.8, 0.8, 4.6), (cx - sx * 0.05, cy - sy * 0.05, 8.3), m["lime"])
            for zz, s in ((6.0, 1.16), (10.6, 0.86)):
                mb.box((s, s, 0.22), (cx, cy, zz + 0.05), m["lime_dark"])
                snow(mb, m, (s, s, 0.07), (cx, cy, zz + 0.16))
    # String courses wrapping the faces (outer face at F).
    for z in (4.4, 8.9):
        ring_course(mb, m, 2 * F, 2 * F, z, h=0.26, out=0.14)
    # Arrow slits on three faces, a blade panel over the door.
    for z in (6.2, 10.6):
        for face in ("-x", "+y", "-y"):
            slit(mb, m, face, 2 * F, 2 * F, rng.uniform(-0.6, 0.6), z)
        slit(mb, m, "+x", 2 * F, 2 * F, 1.6, z)
    # Door surround on +X: jambs, a blade arch head and the Order's mark.
    for sy in (-1, 1):
        mb.box((0.3, 0.45, 2.9), (F + 0.12, sy * 1.15, 1.45), m["lime"])
    mb.prism(v3.arch_poly(0, 1.38, 2.8, 1.1, 2.8, 10), 0.3, (F + 0.12, 0, 0), m["lime"], rot=(0, 0, 90))
    # Machicolation: corbels under a projecting parapet band, the merlons above the platform rim.
    for (ln, along_x, sgn) in ((2 * F, True, 1), (2 * F, True, -1), (2 * F, False, 1), (2 * F, False, -1)):
        n = 9
        for i in range(n):
            u = -ln * 0.5 + ln * (i + 0.5) / n
            p = (u, sgn * (F + 0.2), H - 0.9) if along_x else (sgn * (F + 0.2), u, H - 0.9)
            mb.box((0.32, 0.4, 0.7) if along_x else (0.4, 0.32, 0.7), p, m["lime_dark"])
    for (sx, sy) in ((0, 1), (0, -1), (1, 0), (-1, 0)):
        if sy:
            mb.box((2 * F + 0.9, 0.45, 0.6), (0, sy * (F + 0.25), H - 0.3), m["ashlar"])
        else:
            mb.box((0.45, 2 * F + 0.9, 0.6), (sx * (F + 0.25), 0, H - 0.3), m["ashlar"])
    for (ln, along_x, sgn) in ((2 * F + 0.9, True, 1), (2 * F + 0.9, True, -1), (2 * F + 0.9, False, 1), (2 * F + 0.9, False, -1)):
        n = 6
        for i in range(n):
            u = -ln * 0.5 + ln * (i + 0.5) / n
            p = (u, sgn * (F + 0.3), H + 1.05) if along_x else (sgn * (F + 0.3), u, H + 1.05)
            sz = (0.75, 0.42, 0.9) if along_x else (0.42, 0.75, 0.9)
            mb.box(sz, p, m["ashlar"])
            snow(mb, m, (sz[0], sz[1], 0.07), (p[0], p[1], H + 1.5))
    # The roof: a broken conical spire on four posts over the platform's east half.
    for (x, y) in ((0.3, -2.2), (0.3, 2.2), (3.2, -2.2), (3.2, 2.2)):
        mb.lathe([(0.16, 0.0), (0.16, 2.6)], (x, y, H + 0.6), m["lime"], 8)
    mb.lathe([(2.6, 0.0), (1.3, 1.6), (0.5, 2.5)], (1.75, 0, H + 3.2), m["slate"], 8, smooth=False)
    snow(mb, m, (2.0, 2.0, 0.07), (1.75, 0, H + 3.25))
    ob = mb.build("watch_parts")
    return v2.finish_objs([ob], "sr_watch_dress")


# ------------------------------------------------------------------------------- the gorge --
def way_portal():
    """The Ancient Way's door in the gorge's north wall: a deep blade portal, five orders, the
    founders' blades as jamb shafts, a lintel with the Way's inscription panel. Opening 3 x 4."""
    reset()
    m = mats()
    mb = MB()
    h, spring, k = 1.5, 3.1, 1.25
    for o in range(4):
        hh = h + 0.32 * o + 0.05
        y = 0.2 + o * 0.32
        sp = spring - 0.02 * o
        for sx in (-1, 1):
            mb.box((0.34, 0.34, sp), (sx * (hh + 0.17), y, sp * 0.5), m["lime"] if o % 2 == 0 else m["lime_dark"])
        cv, apex = v3.arch_curve(hh + 0.17, sp, k * h / hh, 14)
        chain(mb, [Vector((x, y, z)) for (x, z) in cv], 0.17, m["lime"] if o % 2 == 0 else m["lime_dark"], 6)
    # The surround wall it is cut into.
    W2 = 7.6
    out = [(-W2 * 0.5, 0.0), (-h - 1.6, 0.0)] + [(x, z) for (x, z) in v3.arch_curve(h + 1.42, spring, k * h / (h + 1.42), 18)[0]] + [(h + 1.6, 0.0), (W2 * 0.5, 0.0), (W2 * 0.5, 7.0), (-W2 * 0.5, 7.0)]
    mb.prism(out, 0.6, (0, -0.1, 0), m["ashlar"])
    mb.box((W2 + 0.4, 1.8, 0.4), (0, 0.6, 7.1), m["lime_dark"])
    mb.box((3.6, 0.08, 0.8), (0, 0.15, 6.0), m["slate"])
    snow(mb, m, (W2 + 0.4, 1.8, 0.07), (0, 0.6, 7.3))
    for sx in (-1, 1):
        mb.prism(blade_outline(3.2, 0.36, 0.9, 0.5), 0.12, (sx * 3.0, 0.3, 0.9), m["lime"])
    ob = mb.build("way_parts")
    return v2.finish_objs([ob], "sr_way_portal")


# ------------------------------------------------------------------------ woodland shrine --
def watcher():
    """A watcher stone (the Woodland Shrine puzzle): same footprint as the kit-3 stone (1.1 x 0.8,
    eye socket at z 1.8 on the +Y face, where the game's eye sits). A tapered, weathered menhir
    with a carved brow and lids round the eye, iron bands from an old repair, glyph strokes, and
    a split capstone with snow."""
    reset()
    m = mats()
    mb = MB()
    rng = random.Random(77)
    mb.box((1.5, 1.2, 0.5), (0, 0, 0.05), m["lime_dark"], rot=(0, 0, 3))
    out = [(-0.56, 0.3), (0.56, 0.3), (0.5, 1.4), (0.47, 2.45), (0.3, 2.75), (0.05, 2.9), (-0.2, 2.82), (-0.46, 2.5), (-0.52, 1.4)]
    mb.prism(out, 0.8, (0, 0, 0), m["ashlar"])
    # The eye: a socket ring, an upper lid and lower lid carved in relief, a brow ridge.
    mb.torus(0.33, 0.06, (0, 0.41, 1.8), m["bronze"], rot=(90, 0, 0), segs=24, sides=5)
    for sgn in (1, -1):
        pts = [Vector((math.cos(t) * 0.52, 0.43, 1.8 + sgn * math.sin(t) * 0.3)) for t in [math.pi * i / 10 for i in range(11)]]
        chain(mb, pts, 0.045, m["lime"], 5)
    mb.box((0.95, 0.16, 0.14), (0, 0.42, 2.22), m["lime"], rot=(0, 4, 0))
    # A tear-line of glyphs below the eye.
    z = 1.36
    while z > 0.55:
        mb.box((rng.uniform(0.05, 0.12), 0.03, rng.uniform(0.05, 0.1)), (rng.uniform(-0.08, 0.08), 0.41, z), m["slate"])
        z -= rng.uniform(0.09, 0.16)
    for side in (-1, 1):
        for q in range(5):
            mb.box((0.03, 0.03, rng.uniform(0.08, 0.2)), (side * 0.36, 0.41, 0.8 + q * 0.24), m["slate"])
    # Iron bands (the stone cracked once and was strapped).
    for zb in (0.75, 2.3):
        mb.box((1.14, 0.84, 0.09), (0, 0, zb), m["iron"])
    mb.box((0.03, 0.03, 0.9), (0.22, 0.41, 2.55), m["slate"], rot=(0, 20, 0))
    snow(mb, m, (0.55, 0.6, 0.07), (-0.12, 0, 2.78))
    ob = mb.build("watcher_parts")
    return v2.finish_objs([ob], "sr_watcher")


JOBS = {
    "sr_watcher": watcher,
    "sr_tower_5x8b": lambda: tower("sr_tower_5x8b", 5.0, 5.0, 8.4, "broken", 3),
    "sr_tower_5x8c": lambda: tower("sr_tower_5x8c", 5.0, 5.0, 7.6, "crenel", 4),
    "sr_tower_5x10f": lambda: tower("sr_tower_5x10f", 5.0, 5.0, 10.0, "flat", 5, door=None),
    "sr_tower_4x14c": lambda: tower("sr_tower_4x14c", 4.0, 4.0, 14.0, "crenel", 6),
    "sr_tower_6x12b": lambda: tower("sr_tower_6x12b", 6.0, 6.0, 13.0, "broken", 7),
    "sr_via_pier": lambda: tower("sr_via_pier", 3.0, 3.4, 14.4, "flat", 8, relief=True, slits=False, buttress=False),
    "sr_road_gate": lambda: road_gate("sr_road_gate"),
    "sr_road_gate_broken": lambda: road_gate("sr_road_gate_broken", True),
    "sr_watch_dress": watch_dress,
    "sr_way_portal": way_portal,
}

if __name__ == "__main__":
    for k_, f in JOBS.items():
        if ONLY is None or k_ in ONLY:
            f()
    print("REGION_SANCTUARY_DONE")
