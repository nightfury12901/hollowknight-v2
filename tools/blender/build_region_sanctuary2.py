"""Sanctuary region pass, part 2 (docs/REGION_ART_STANDARDS.md).

  blender -b --factory-startup --python tools/blender/build_region_sanctuary2.py -- [out_dir] [only,...]

  sr_arch / sr_arch_span / sr_pillar_a / sr_pillar_c / sr_portal
      Replacements for the kit-2/3 gothic arch (300 tris), arch span (240), Order pillars and the
      great portal, used in 31 places. Same envelopes, so the colliders chosen by kind still fit.
  sr_curtain / sr_curtain_broken   6 m curtain-wall modules (buttress, crenels, snow, breaches)
  sr_drift_a / sr_drift_b          snow drifts that bank against walls and rocks
  sr_pilaster / sr_rib             archive interiors: pilaster with niche shelf, pointed rib
  sr_hospice_dress                 the Eastern Hospice's exterior (buttresses, roof, bell-cote)
  sr_hermitage                     a ruined hermit's chapel for the Whispering Woods
"""
import importlib.util
import math
import os
import random
import sys

import bpy
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
_spec = importlib.util.spec_from_file_location("rs1", os.path.join(HERE, "build_region_sanctuary.py"))
rs = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(rs)
v3, v2 = rs.v3, rs.v2
MB, reset, material = v3.MB, v3.reset, v3.material
snow, ring_course, quoins, slit, blade_panel, jagged = rs.snow, rs.ring_course, rs.quoins, rs.slit, rs.blade_panel, rs.jagged
voussoirs, hood, blade_outline, chain, zprism = v3.voussoirs, v3.hood, v3.blade_outline, v3.chain, v3.zprism

ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = ARGS[0] if ARGS else os.path.join(HERE, "..", "..", "assets", "environments", "sanctuary_monuments")
ONLY = ARGS[1].split(",") if len(ARGS) > 1 else None
BLEND = os.path.join(HERE, "..", "..", "assets", "blender_sources", "region_sanctuary")
os.makedirs(OUT, exist_ok=True)
os.makedirs(BLEND, exist_ok=True)
v2.OUT, v2.BLEND = OUT, BLEND


def outdoor():
    return rs.mats()


def indoor():
    """Arches and spans are used underground too (the Ancient Way): no snow on those."""
    m = v3.mats3()
    m["snow"] = m["lime"]
    return m


def finish(mb, name, objs=(), bevel=0.035):
    ob = mb.build(name + "_parts")
    v2.BEVEL_W = bevel
    return v2.finish_objs(list(objs) + [ob], name)


def clustered_shaft(mb, m, x, y, z0, z1, r, rng, mat=None):
    """A pier of four engaged shafts round a square core."""
    mat = mat or m["lime"]
    mb.box((r * 1.5, r * 1.5, z1 - z0), (x, y, (z0 + z1) * 0.5), m["ashlar"])
    for (dx, dy) in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        mb.lathe([(r * 0.42, 0.0), (r * 0.42, z1 - z0)], (x + dx * r * 0.72, y + dy * r * 0.72, z0), mat, 10)
    z = z0 + 1.2
    while z < z1 - 0.4:
        mb.lathe([(r * 0.95, 0.0), (r * 0.95, 0.12)], (x, y, z), m["lime_dark"], 12)
        z += rng.uniform(2.2, 3.0)


def capital_block(mb, m, x, y, z, w, d):
    mb.lathe([(w * 0.42, 0.0), (w * 0.58, 0.35), (w * 0.62, 0.45)], (x, y, z), m["lime"], 12, scale=(1, d / w, 1))
    mb.box((w * 1.15, d * 1.15, 0.3), (x, y, z + 0.6), m["lime_dark"])


# ------------------------------------------------------------------------ kit replacements --
def arch():
    """gothic_arch envelope: x +-4.35, depth 1.9, 12.1 tall; piers 2.95..4.25 (collider)."""
    reset()
    m = indoor()
    mb = MB()
    rng = random.Random(3)
    h, spring, k = 2.95, 5.6, 1.35
    for sx in (-1, 1):
        x = sx * 3.6
        mb.box((1.5, 1.9, 0.5), (x, 0, 0.25), m["lime_dark"])
        clustered_shaft(mb, m, x, 0, 0.5, spring - 0.6, 1.0, rng)
        capital_block(mb, m, x, 0, spring - 0.6, 1.3, 1.6)
        v3.crossguard(mb, sx * (h + 0.05), sx, spring - 0.05, 0, m["lime"], 0.9, 1.7)
    cv, apex = v3.arch_curve(h + 1.25, spring, k * h / (h + 1.25), 22)
    out = [(-4.35, spring)] + cv + [(4.35, spring), (4.35, 10.4), (0.0, 11.4), (-4.35, 10.4)]
    mb.prism(out, 1.3, (0, 0, 0), m["ashlar"])
    voussoirs(mb, h, spring, 0.95, 0, 1.9, m["lime"], m["lime_dark"], n=19, k=k)
    for sy in (-1, 1):
        hood(mb, h, spring, 0.95, sy * 0.97, m["lime"], k=k)
        mb.prism([(-4.5, 10.3), (4.5, 10.3), (0.0, 11.55)], 0.2, (0, sy * 0.75, 0), m["lime_dark"])
        blade_panel(mb, m, sy * 0.65, 9.2, L=1.3, w=0.28) if sy > 0 else None
    mb.prism(blade_outline(1.0, 0.22, 0.55, 0.2), 0.16, (0, 0, 11.4), m["lime"])
    return finish(mb, "sr_arch")


def arch_span():
    """arch_span envelope: x +-4.31, depth 1.5, 7.62 tall (springs at 0 between pillars)."""
    reset()
    m = indoor()
    mb = MB()
    h, spring, k = 3.3, 0.6, 1.25
    cv, apex = v3.arch_curve(h + 0.9, spring, k * h / (h + 0.9), 20)
    out = [(-4.31, spring)] + cv + [(4.31, spring), (4.31, 6.9), (-4.31, 6.9)]
    mb.prism(out, 1.1, (0, 0, 0), m["ashlar"])
    voussoirs(mb, h, spring, 0.85, 0, 1.5, m["lime"], m["lime_dark"], n=15, k=k)
    for sy in (-1, 1):
        hood(mb, h, spring, 0.85, sy * 0.76, m["lime"], k=k)
        mb.box((8.62, 0.3, 0.3), (0, sy * 0.62, 6.9), m["lime_dark"])
        for i in range(9):
            mb.box((0.26, 0.2, 0.32), (-4.0 + i, sy * 0.72, 6.6), m["lime"])
    mb.box((8.62, 1.5, 0.5), (0, 0, 7.37), m["lime"])
    snow(mb, m, (8.5, 1.4, 0.07), (0, 0, 7.62))
    return finish(mb, "sr_arch_span")


def pillar(name, H, broken):
    """Order pillar: 3.2 square plinth, a clustered shaft of seven bundled blades' worth of
    roll mouldings, a capital and abacus; the broken one is snapped with drums at its foot."""
    reset()
    m = indoor()
    mb = MB()
    rng = random.Random(len(name) + int(H))
    mb.box((3.2, 3.2, 0.6), (0, 0, 0.3), m["lime_dark"])
    mb.lathe([(1.45, 0.0), (1.45, 0.3), (1.25, 0.5), (1.15, 0.9)], (0, 0, 0.6), m["lime"], 7, rot=(0, 0, 12.86), smooth=False)
    top = H - 1.3 if not broken else H * rng.uniform(0.72, 0.8)
    mb.lathe([(1.0, 0.0), (1.0, top - 1.5)], (0, 0, 1.5), m["ashlar"], 14)
    for q in range(7):   # seven roll mouldings round the core
        a = math.tau * q / 7
        mb.lathe([(0.24, 0.0), (0.24, top - 1.5)], (math.cos(a) * 1.0, math.sin(a) * 1.0, 1.5), m["lime"], 8)
    z = 3.5
    while z < top - 0.5:
        mb.lathe([(1.26, 0.0), (1.26, 0.18)], (0, 0, z), m["lime_dark"], 14)
        z += 3.0
    if broken:
        out = jagged(rng, -1.25, 1.25, 0.0, 1.2, 6)
        mb.prism(out, 2.4, (0, 0, top), m["ashlar"])
        for q in range(3):
            a = rng.uniform(0, math.tau)
            r = rng.uniform(2.4, 3.6)
            mb.lathe([(1.2, 0.0), (1.2, 1.1)], (math.cos(a) * r, math.sin(a) * r, 0.6), m["ashlar"], 14, rot=(90, 0, math.degrees(a) + rng.uniform(-30, 30)))
        snow(mb, m, (2.0, 2.0, 0.07), (0, 0, top + 0.2))
    else:
        mb.lathe([(1.05, 0.0), (1.4, 0.6), (1.55, 0.8)], (0, 0, top), m["lime"], 14)
        for q in range(7):
            a = math.tau * q / 7
            mb.prism(blade_outline(0.7, 0.18, 0.45, 0.16), 0.08, (math.cos(a) * 1.35, math.sin(a) * 1.35, top + 0.1), m["lime_dark"], rot=(0, 0, math.degrees(a) + 90))
        mb.box((3.2, 3.2, 0.5), (0, 0, H - 0.25), m["lime_dark"])
    return finish(mb, name)


def portal():
    """grand_portal envelope: 16 wide, depth ~4.2, 19.6 tall. Towers at x +-(3.0..7.4) and a
    lintel from 10.5 (colliders). Five receding orders of blade arches, a tympanum carved with
    the Seven, gabled crown with seven blade finials, buttressed tower fronts with niches."""
    reset()
    m = outdoor()
    mb = MB()
    rng = random.Random(15)
    D = 3.2
    for sx in (-1, 1):
        x0 = sx * 5.2
        mb.box((4.8, D + 0.8, 0.8), (x0, 0, 0.3), m["lime_dark"])
        mb.box((4.4, D, 15.2), (x0, 0, 0.7 + 7.6), m["ashlar"])
        for z in (5.4, 10.8):
            mb.box((4.7, D + 0.3, 0.3), (x0, 0, z), m["lime_dark"])
        # Outer buttress with a statue niche on each face.
        for sy in (-1, 1):
            mb.prism([(0.0, 0.0), (1.1, 0.0), (1.1, 6.0), (0.7, 8.0), (0.7, 12.0), (0.0, 14.0)], 1.2, (x0 + sx * 1.6, sy * (D * 0.5 + 0.55), 0.0), m["lime"], rot=(0, 0, 90 * sy))
            mb.prism(v3.arch_poly(0, 0.55, 3.6, 1.3, 1.4, 10), 0.12, (x0 - sx * 0.6, sy * (D * 0.5 + 0.06), 0), m["slate"])
            mb.box((1.3, 0.4, 0.3), (x0 - sx * 0.6, sy * (D * 0.5 + 0.2), 1.35), m["lime_dark"])
        # Tower top: corbels, a crenellated parapet, a broken pinnacle on one side.
        for i in range(6):
            mb.box((0.32, D + 0.6, 0.4), (x0 - 2.0 + i * 0.8, 0, 15.7), m["lime_dark"])
        mb.box((4.9, D + 0.7, 0.5), (x0, 0, 16.2), m["ashlar"])
        for i in range(4):
            mb.box((0.75, D + 0.7, 0.8), (x0 - 1.8 + i * 1.2, 0, 16.85), m["ashlar"])
            snow(mb, m, (0.75, D + 0.7, 0.07), (x0 - 1.8 + i * 1.2, 0, 17.25))
        if sx > 0:
            mb.lathe([(0.9, 0.0), (0.2, 2.6)], (x0, 0, 16.5), m["lime"], 8, smooth=False)
        else:
            mb.lathe([(0.9, 0.0), (0.55, 1.0)], (x0, 0, 16.5), m["lime"], 8, smooth=False)
    # Orders: five receding pointed arches between the towers.
    for o in range(5):
        hh = 3.0 + 0.32 * (4 - o)
        y = -D * 0.5 + 0.3 + o * 0.62
        cv, apex = v3.arch_curve(hh, 7.0, 1.35, 18)
        chain(mb, [Vector((x, y, z)) for (x, z) in cv], 0.2, m["lime"] if o % 2 == 0 else m["lime_dark"], 6)
        for sx in (-1, 1):
            mb.lathe([(0.2, 0.0), (0.2, 7.0)], (sx * hh, y, 0.0), m["lime"] if o % 2 == 0 else m["lime_dark"], 8)
    # Tympanum and the attic over the opening.
    cv, apex = v3.arch_curve(3.0, 7.0, 1.35, 18)
    tym = [(-3.0, 10.5)] + [(x, z) for (x, z) in cv if z >= 10.5 - 0.01] + [(3.0, 10.5)]
    out = [(-3.0, 7.0)] + cv + [(3.0, 7.0), (3.0, 14.3), (-3.0, 14.3)]
    mb.prism(out, D, (0, 0, 0), m["ashlar"])
    for i in range(7):   # the Seven in relief over the door
        x = (i - 3) * 0.78
        mb.prism(blade_outline(1.6 - abs(i - 3) * 0.12, 0.2, 0.55, 0.25), 0.1, (x, -D * 0.5 - 0.06, 11.2), m["lime"])
    mb.box((6.4, 0.35, 0.35), (0, -D * 0.5 - 0.1, 13.0), m["lime_dark"])
    mb.prism([(-3.4, 14.3), (3.4, 14.3), (0.0, 19.4)], D * 0.8, (0, 0, 0), m["ashlar"])
    for sy in (-1, 1):
        mb.prism([(-3.6, 14.2), (3.6, 14.2), (0.0, 19.6)], 0.25, (0, sy * D * 0.42, 0), m["lime_dark"])
    mb.prism(blade_outline(2.2, 0.36, 1.0, 0.4), 0.2, (0, 0, 17.4), m["lime"])
    snow(mb, m, (6.6, D + 0.2, 0.07), (0, 0, 14.35))
    return finish(mb, "sr_portal")


# ------------------------------------------------------------------------ walls and snow --
def curtain(name, broken):
    """A 6 m curtain module (X along the wall, Y across, thickness 1.2, 5 m high), base at 0.
    Battered footing, coursed face, a buttress at mid-length on the outer face (-Y), a wall-walk
    parapet with crenels, snow on every top; the broken one has a breach and fallen blocks."""
    reset()
    m = outdoor()
    mb = MB()
    rng = random.Random(41 if broken else 43)
    L, T, H = 6.0, 1.2, 5.0
    mb.box((L, T + 0.5, 0.8), (0, 0, 0.0), m["lime_dark"])
    if broken:
        out = [(-3.0, 0.4)] + [(-3.0 + 6.0 * i / 10, z) for i, z in enumerate([H, H - 0.3, H - 1.4, 2.6, 1.7, 1.4, 2.1, 3.6, H - 0.9, H - 0.2, H])] + [(3.0, 0.4)]
        mb.prism(out, T, (0, 0, 0), m["ashlar"])
        for q in range(9):
            s = rng.uniform(0.35, 0.8)
            mb.box((s * 1.4, s, s * 0.7), (rng.uniform(-1.6, 1.4), rng.choice((-1, 1)) * rng.uniform(1.0, 2.6), s * 0.3), m["ashlar"], rot=(rng.uniform(-20, 20), rng.uniform(-20, 20), rng.uniform(0, 90)))
        snow(mb, m, (1.6, T + 0.1, 0.07), (-0.3, 0, 1.45))
    else:
        mb.box((L, T, H - 0.4), (0, 0, 0.4 + (H - 0.4) * 0.5), m["ashlar"])
        mb.box((L + 0.02, T + 0.36, 0.28), (0, 0, H - 0.6), m["lime_dark"])
        for i in range(4):
            x = -2.25 + i * 1.5
            mb.box((0.9, 0.42, 0.9), (x, -T * 0.5 + 0.21, H + 0.25), m["ashlar"])
            snow(mb, m, (0.9, 0.42, 0.07), (x, -T * 0.5 + 0.21, H + 0.7))
        snow(mb, m, (L, T - 0.4, 0.07), (0, 0.2, H - 0.2))
        mb.prism([(0.0, 0.0), (1.2, 0.0), (1.2, 2.2), (0.55, 3.6), (0.0, 4.4)], 1.3, (0, -T * 0.5, 0), m["lime"], rot=(0, 0, -90))
        snow(mb, m, (1.3, 0.6, 0.07), (0, -T * 0.5 - 0.3, 3.65))
        slit(mb, m, "-y", L, T, 1.8, 2.6)
    return finish(mb, name)


def drift(name, seed, L, W, H):
    """A snow drift: an elongated soft mound with a wind-carved lee edge."""
    reset()
    m = outdoor()
    mb = MB()
    rng = random.Random(seed)
    n = 6
    for i in range(n):
        t = i / (n - 1)
        x = -L * 0.5 + L * t
        h = H * (0.45 + 0.55 * math.sin(math.pi * (0.15 + 0.7 * t)))
        mb.ball(1.0, (x, rng.uniform(-0.15, 0.15) * W, -h * 0.35), m["snow"], scale=(L / n * 1.1, W * 0.5 * rng.uniform(0.85, 1.1), h), segs=14, rings=7)
    return finish(mb, name, bevel=0.0)


# --------------------------------------------------------------------------- interiors --
def pilaster():
    """Archive pilaster, 1 m wide, 0.6 deep (+Y into the room), 8 m tall: a book-niche shelf
    in its base, a fluted shaft, a carved capital with the Order's blade."""
    reset()
    m = v3.mats3()
    mb = MB()
    mb.box((1.2, 0.75, 0.6), (0, 0.32, 0.3), m["lime_dark"])
    mb.box((1.0, 0.6, 7.2), (0, 0.3, 4.2), m["ashlar"])
    for q in range(4):
        mb.lathe([(0.07, 0.0), (0.07, 5.0)], (-0.33 + q * 0.22, 0.6, 1.9), m["lime"], 6)
    mb.box((0.8, 0.08, 1.0), (0, 0.58, 1.2), m["slate"])
    for q in range(5):
        mb.box((0.12, 0.3, 0.7 + (q % 2) * 0.1), (-0.3 + q * 0.15, 0.48, 1.08), m["wax"] if q % 2 else m["root"])
    mb.lathe([(0.5, 0.0), (0.62, 0.35), (0.66, 0.45)], (0, 0.3, 7.0), m["lime"], 12, scale=(1, 0.65, 1))
    mb.prism(blade_outline(0.7, 0.14, 0.4, 0.14), 0.05, (0, 0.62, 6.0), m["lime"])
    mb.box((1.3, 0.8, 0.35), (0, 0.38, 7.65), m["lime_dark"])
    return finish(mb, "sr_pilaster", bevel=0.0)


def rib():
    """Pointed rib, half-span 1 (scaled per room), springing at 0, 0.4 deep."""
    reset()
    m = v3.mats3()
    mb = MB()
    cv, apex = v3.arch_curve(1.0, 0.0, 1.3, 24)
    chain(mb, [Vector((x, 0, z)) for (x, z) in cv], 0.07, m["lime"], 6)
    for (x, z) in cv[::4]:
        mb.box((0.1, 0.22, 0.1), (x, 0, z), m["lime_dark"])
    mb.ball(0.12, (0, 0, apex - 0.04), m["lime"], scale=(1, 1, 0.7), segs=8, rings=5)
    return finish(mb, "sr_rib", bevel=0.0)


def hospice_dress():
    """Hospice (room 15 x 10, walls 0.8 thick, 4.6 high; door on Godot +Z = Blender -Y).
    Outer faces at x +-8.3, y +-5.8. Buttresses, a steep slate roof, a bell-cote, a porch."""
    reset()
    m = outdoor()
    mb = MB()
    rng = random.Random(55)
    FX, FY, H = 8.3, 5.8, 4.6
    for x in (-FX, -3.0, 3.0, FX):
        for sy in (-1, 1):
            if abs(x) < 4 and sy < 0:
                continue   # the porch side
            mb.prism([(0.0, 0.0), (1.0, 0.0), (1.0, 2.0), (0.5, 3.4), (0.0, 4.2)], 0.8, (x, sy * FY, 0), m["lime"], rot=(0, 0, 90 * sy))
            snow(mb, m, (0.8, 0.5, 0.07), (x, sy * (FY + 0.25), 3.4))
    ring_course(mb, m, 2 * FX, 2 * FY, H - 0.3, h=0.3, out=0.2)
    # Roof: ridge along X, slate courses, snow lying on the upper courses.
    run, pitch = FY + 0.5, 42
    rise = run * math.tan(math.radians(pitch))
    slope = math.hypot(run, rise)
    for sy in (-1, 1):
        rows = 9
        for r in range(rows):
            t = (r + 0.5) / rows
            mb.box((2 * FX + 1.0, slope / rows + 0.1, 0.1), (0, sy * run * (1 - t), H + rise * t + 0.1), m["slate"], rot=(sy * -pitch, 0, 0))
            if r > 2:
                mb.box((2 * FX + 0.9, slope / rows, 0.06), (0, sy * run * (1 - t), H + rise * t + 0.19), m["snow"], rot=(sy * -pitch, 0, 0))
    for sx in (-1, 1):
        mb.prism([(-FY - 0.1, H), (FY + 0.1, H), (0.0, H + rise * FY / run)], 0.6, (sx * (FX - 0.3), 0, 0), m["ashlar"], rot=(0, 0, 90))
    mb.box((2 * FX + 1.2, 0.3, 0.3), (0, 0, H + rise + 0.1), m["lime_dark"])
    # Bell-cote on the east gable.
    bx = FX - 0.3
    for sy in (-1, 1):
        mb.box((0.6, 0.4, 2.2), (bx, sy * 0.7, H + rise + 1.0), m["ashlar"])
    mb.prism(v3.arch_poly(0, 0.9, H + rise + 2.1, 1.2, H + rise + 2.1, 8), 0.6, (bx, 0, 0), m["lime"], rot=(0, 0, 90))
    mb.lathe([(0.32, 0.0), (0.36, 0.3), (0.22, 0.55), (0.0, 0.6)], (bx, 0, H + rise + 1.2), m["bronze"], 12)
    mb.prism([(-0.9, H + rise + 2.9), (0.9, H + rise + 2.9), (0.0, H + rise + 3.8)], 0.7, (bx, 0, 0), m["slate"], rot=(0, 0, 90))
    # Porch over the south door (Blender -Y).
    for sx in (-1, 1):
        mb.box((0.45, 0.45, 3.4), (sx * 1.6, -FY - 1.6, 1.7), m["lime"])
    mb.prism(v3.arch_poly(0, 1.4, 3.3, 1.2, 3.3, 10), 0.5, (0, -FY - 1.6, 0), m["lime"])
    mb.prism([(-2.2, 4.1), (2.2, 4.1), (0.0, 5.6)], 2.0, (0, -FY - 0.9, 0), m["slate"])
    snow(mb, m, (3.6, 1.8, 0.07), (0, -FY - 0.9, 4.15))
    blade_panel(mb, m, -FY - 1.86, 4.4, L=0.7, w=0.2)
    return finish(mb, "sr_hospice_dress")


def hermitage():
    """A ruined hermit's chapel: three walls standing to uneven heights, a lancet window with its
    tracery half gone, an altar block with a sword-shaped hollow, a fallen bell, snow inside."""
    reset()
    m = outdoor()
    mb = MB()
    rng = random.Random(61)
    W, D, T = 6.0, 8.0, 0.8
    mb.box((W + 1.0, D + 1.0, 0.4), (0, 0, 0.0), m["lime_dark"])
    # back wall with a lancet window
    out = [(-W * 0.5, 0.2)] + [(x, z) for (x, z) in zip([-3, -2, -1, 0, 1, 2, 3], [5.6, 6.4, 7.2, 7.6, 6.9, 5.1, 4.2])] + [(W * 0.5, 0.2)]
    back = MB()
    back.prism(out, T, (0, D * 0.5, 0), m["ashlar"])
    mb.prism(v3.arch_poly(0, 0.7, 4.2, 1.4, 2.0, 10), 0.3, (0, D * 0.5 - 0.5, 0), m["slate"])
    cv, apex = v3.arch_curve(0.85, 4.2, 1.3, 12)
    chain(mb, [Vector((x, D * 0.5 - 0.42, z)) for (x, z) in cv], 0.1, m["lime"], 6)
    mb.limb((0, D * 0.5 - 0.42, 2.0), (0, D * 0.5 - 0.42, 4.3), 0.07, 0.07, m["lime"], 6)
    for sx in (-1, 1):
        out = [(-D * 0.5, 0.2)] + jagged(rng, -D * 0.5, D * 0.5, 1.0, 4.2 if sx > 0 else 2.6, 7)[1:-1] + [(D * 0.5, 0.2)]
        mb.prism(out, T, (sx * W * 0.5, 0, 0), m["ashlar"], rot=(0, 0, 90))
        snow(mb, m, (T, D - 1.0, 0.07), (sx * W * 0.5, 0, 1.0))
    mb.box((1.8, 1.0, 1.0), (0, D * 0.5 - 1.4, 0.7), m["lime"])
    mb.prism(blade_outline(1.2, 0.2, 0.5, 0.2), 0.05, (0, D * 0.5 - 1.92, 0.4), m["slate"])
    mb.lathe([(0.55, 0.0), (0.6, 0.5), (0.4, 0.9), (0.0, 1.0)], (1.6, -1.0, 0.1), m["bronze"], 12, rot=(70, 0, 30))
    snow(mb, m, (W - 1.6, D - 2.0, 0.07), (0, -0.4, 0.2))
    for q in range(8):
        s = rng.uniform(0.4, 0.8)
        mb.box((s * 1.3, s, s * 0.7), (rng.uniform(-4.0, 4.0), rng.uniform(-6.0, -3.0), s * 0.3), m["ashlar"], rot=(rng.uniform(-20, 20), rng.uniform(-20, 20), rng.uniform(0, 90)))
    ob = back.build("back")
    return finish(mb, "sr_hermitage", [ob])


JOBS = {
    "sr_arch": arch,
    "sr_arch_span": arch_span,
    "sr_pillar_a": lambda: pillar("sr_pillar_a", 13.99, False),
    "sr_pillar_c": lambda: pillar("sr_pillar_c", 8.64, True),
    "sr_portal": portal,
    "sr_curtain": lambda: curtain("sr_curtain", False),
    "sr_curtain_broken": lambda: curtain("sr_curtain_broken", True),
    "sr_drift_a": lambda: drift("sr_drift_a", 1, 6.0, 2.4, 0.9),
    "sr_drift_b": lambda: drift("sr_drift_b", 2, 4.0, 3.0, 1.3),
    "sr_pilaster": pilaster,
    "sr_rib": rib,
    "sr_hospice_dress": hospice_dress,
    "sr_hermitage": hermitage,
}

if __name__ == "__main__":
    for k_, f in JOBS.items():
        if ONLY is None or k_ in ONLY:
            f()
    print("REGION_SANCTUARY2_DONE")
