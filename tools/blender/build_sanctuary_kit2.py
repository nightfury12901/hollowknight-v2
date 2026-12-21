"""Sanctuary architecture kit, part 2 (visual overhaul phase 3+). Built headless in Blender.

  blender --background --factory-startup --python tools/blender/build_sanctuary_kit2.py -- <out_dir>

Reuses the mesh builder from build_sanctuary_monuments.py. Pieces (metres; +Y forward in Blender
is -Z forward in Godot):
  order_pillar_a       14 m clustered pillar: plinth, engaged shafts, carved insignia band, bell capital
  order_pillar_b       14 m fluted pillar: octagonal base, inscription band, cushion capital
  order_pillar_c       broken clustered pillar (snapped at 7.5 m) + capital_fallen
  arch_span / arch_span_broken   pointed arch springing between pillar capitals 8 m apart
  bell_<symbol>        seven bells with distinct silhouettes and an engraved symbol on the face
  blade_monument_0..6  16 m swords planted point-down in carved bases; each guard/pommel differs,
                       the seventh is broken
  guardian_colossus    (replaces v1) 19 m guardian with layered pauldrons, gorget, tabard insignia,
                       inscription band, chains and the crown of seven blades
  seven_blades_monument  courtyard centrepiece: three tiers, relief band, stele, six blades and an
                       empty seventh socket
  citadel_far          the Fallen Citadel silhouette for the south ridge: nave, twin towers (one
                       broken), crossing tower with the Crown beacon, buttresses, lit windows
  vault_bay            10 x 10 m ribbed groin vault bay (ceiling, seen from below)

For the ASCII pass: silhouettes first, carved breaks at 0.2-0.6 m, dark joint material where a
line should read.
"""
import importlib.util
import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

os.environ["SANCTUARY_KIT_IMPORT"] = "1"
_spec = importlib.util.spec_from_file_location("kit1", os.path.join(os.path.dirname(os.path.abspath(__file__)), "build_sanctuary_monuments.py"))
kit1 = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(kit1)
MB, material, reset, export, sword, figure, robe_fold, pommel_length = (
    kit1.MB, kit1.material, kit1.reset, kit1.export, kit1.sword, kit1.figure, kit1.robe_fold, kit1.pommel_length)


def mats():
    return {
        "stone": material("k2_stone", "#a39b8c", 0.92),
        "pale": material("k2_bone", "#c4baa4", 0.9),
        "slate": material("k2_slate", "#5c6068", 0.92),
        "dark": material("k2_joint", "#3c3833", 0.95),
        "bronze": material("k2_bronze", "#a87a38", 0.45, 0.75),
        "steel": material("k2_steel", "#9aa0a8", 0.4, 0.65),
        "iron": material("k2_iron", "#4a4c52", 0.5, 0.8),
        "window": material("k2_window", "#ffb860", 0.5, 0.0, "#ffa040", 4.0),
        "beacon": material("k2_beacon", "#d8b0ff", 0.3, 0.0, "#c890ff", 6.0),
        "gold": material("k2_gold", "#ffd27a", 0.3, 0.0, "#ffc65a", 2.5),
    }


def blade_relief(mb, centre, normal_deg, mat, scale=1.0):
    """The Order's mark: seven small blades fanned, carved proud of a surface facing normal_deg."""
    for i in range(7):
        a = math.radians(-45 + i * 15)
        p = Vector(centre) + Vector((math.sin(a) * 0.35 * scale, 0, math.cos(a) * 0.35 * scale))
        p = Matrix.Rotation(math.radians(normal_deg), 4, "Z") @ (p - Vector(centre)) + Vector(centre)
        mb.box((0.07 * scale, 0.08, 0.5 * scale), p, mat, rot=(0, math.degrees(a), normal_deg))


# ------------------------------------------------------------------------------------------------
def pillar(out, kind):
    reset()
    m = mats()
    mb = MB()
    h = 14.0
    # Plinth: square, with one chipped corner (weathering) on variants a and c.
    if kind in ("a", "c"):
        mb.box((3.2, 2.2, 0.8), (0, -0.5, 0.4), m["dark"])
        mb.box((2.2, 1.0, 0.8), (-0.5, 1.1, 0.4), m["dark"])
        mb.box((0.8, 0.9, 0.5), (1.15, 1.15, 0.25), m["dark"])      # the corner, broken lower
    else:
        mb.lathe([(1.75, 0), (1.75, 0.8)], (0, 0, 0), m["dark"], 8, rot=(0, 0, 22.5))
    mb.lathe([(1.45, 0), (1.45, 0.25), (1.2, 0.45), (1.12, 0.7)], (0, 0, 0.8), m["stone"], 16)
    base_top = 1.5
    top = h - 1.6 if kind != "c" else 7.5
    if kind in ("a", "c"):
        mb.lathe([(0.78, 0), (0.75, top - base_top)], (0, 0, base_top), m["stone"], 16)
        for i in range(4):
            a = math.radians(45 + i * 90)
            mb.lathe([(0.34, 0), (0.33, top - base_top)], (math.cos(a) * 0.82, math.sin(a) * 0.82, base_top), m["pale"], 10)
    else:
        fl = lambda a, z: 1.0 + 0.09 * math.cos(a * 16)
        mb.lathe([(0.9, 0), (0.84, top - base_top)], (0, 0, base_top), m["stone"], 32, fl)
    # Drum joints (dark rings) every 2.2 m.
    z = base_top + 2.2
    while z < top - 0.4:
        mb.lathe([(1.0 if kind != "b" else 1.0, 0), (1.0, 0.12)], (0, 0, z), m["dark"], 16)
        z += 2.2
    # Carved band at eye level: the seven-blade mark on four faces (a, c) or an inscription panel (b).
    band = base_top + 1.7
    mb.lathe([(1.12, 0), (1.12, 0.9)], (0, 0, band), m["pale"], 16)
    if kind == "b":
        mb.box((1.3, 0.12, 0.55), (0, 1.1, band + 0.45), m["dark"])
    else:
        for d in (0, 90, 180, 270):
            c = Matrix.Rotation(math.radians(d), 4, "Z") @ Vector((0, 1.13, band + 0.2))
            blade_relief(mb, c, d, m["dark"], 0.9)
    # Cracks: thin dark slivers proud of the shaft.
    rnd = random.Random(hash(kind) & 0xffff)
    for k in range(3):
        a = rnd.uniform(0, 2 * math.pi)
        zc = rnd.uniform(base_top + 3, top - 1)
        mb.box((0.08, 0.06, rnd.uniform(0.8, 1.6)), (math.cos(a) * 0.86, math.sin(a) * 0.86, zc), m["dark"], rot=(rnd.uniform(-20, 20), 0, math.degrees(a) + 90))
    if kind == "c":
        # Snapped top: jagged blocks.
        for k in range(7):
            a = 2 * math.pi * k / 7
            hh = rnd.uniform(0.2, 1.1)
            mb.box((0.6, 0.6, hh), (math.cos(a) * 0.55, math.sin(a) * 0.55, top + hh / 2), m["stone"], rot=(rnd.uniform(-12, 12), rnd.uniform(-12, 12), math.degrees(a)))
        export(os.path.join(out, "order_pillar_c.glb"), [mb.build("Pillar")])
        capital(out, "capital_fallen", m)
        return
    # Capital.
    if kind == "a":
        mb.lathe([(0.85, 0), (1.05, 0.5), (1.45, 1.05)], (0, 0, top), m["pale"], 16)
        for i in range(8):
            a = 2 * math.pi * i / 8
            mb.ball(0.28, (math.cos(a) * 1.25, math.sin(a) * 1.25, top + 0.85), m["pale"], segs=8, rings=6)
        mb.box((3.1, 3.1, 0.55), (0, 0, top + 1.32), m["dark"])
    else:
        mb.box((2.2, 2.2, 0.9), (0, 0, top + 0.45), m["pale"])
        mb.prism([(-1.3, 0), (1.3, 0), (1.5, 0.5), (-1.5, 0.5)], 3.0, (0, 0, top + 0.9), m["pale"])
        mb.box((3.2, 3.2, 0.4), (0, 0, top + 1.6), m["dark"])
        blade_relief(mb, (0, 1.12, top + 0.4), 0, m["dark"], 0.8)
    export(os.path.join(out, "order_pillar_%s.glb" % kind), [mb.build("Pillar")])


def capital(out, name, m):
    reset()
    m = mats()
    mb = MB()
    mb.lathe([(0.85, 0), (1.05, 0.5), (1.45, 1.05)], (0, 0, 0), m["pale"], 16)
    mb.box((3.1, 3.1, 0.55), (0, 0, 1.32), m["dark"])
    mb.box((0.9, 0.9, 0.4), (1.2, 1.2, 1.4), m["stone"])
    export(os.path.join(out, name + ".glb"), [mb.build("Capital")])


def arch_span(out, broken=False):
    """Pointed arch springing at z=0 between x=-4 and x=+4 (pillar centres 8 m apart)."""
    reset()
    m = mats()
    mb = MB()
    span, depth = 6.6, 1.3
    r = span
    n = 9
    rnd = random.Random(3)
    for side in (-1, 1):
        if broken and side > 0:
            continue
        cx = -side * span / 2
        count = n if not broken else 6
        for i in range(count):
            th = math.radians(180.0 - (i + 0.5) * 60.0 / n) if side < 0 else math.radians((i + 0.5) * 60.0 / n)
            length = r * math.radians(60.0 / n) + 0.04
            pos = (cx + (r + 0.5) * math.cos(th), 0, (r + 0.5) * math.sin(th) - 0.0)
            mb.box((1.0, depth, length), pos, m["stone"] if i % 2 == 0 else m["dark"], rot=(0, -math.degrees(th), 0))
        # Spandrel wall above the arch on this side.
    if not broken:
        mb.box((0.9, depth + 0.2, 1.3), (0, 0, r * math.sin(math.radians(60)) + 0.7), m["dark"])
        mb.box((8.6, depth, 0.6), (0, 0, r * math.sin(math.radians(60)) + 1.6), m["pale"])   # string course
    else:
        for k in range(3):
            mb.box((0.9, depth, 0.7), (-0.6 + k * 0.7, 0, 3.2 - k * 0.9), m["stone"], rot=(0, rnd.uniform(-30, 30), 0))
    export(os.path.join(out, "arch_span_broken.glb" if broken else "arch_span.glb"), [mb.build("ArchSpan")])


# ------------------------------------------------------------------------------------------------
BELL_PROFILES = {
    "flame": [(0.46, 0.0), (0.5, 0.05), (0.36, 0.25), (0.27, 0.6), (0.26, 0.85), (0.2, 0.97), (0.0, 1.02)],      # tulip
    "crown": [(0.62, 0.0), (0.64, 0.05), (0.56, 0.18), (0.46, 0.45), (0.42, 0.62), (0.3, 0.72), (0.0, 0.76)],    # squat
    "star":  [(0.5, 0.0), (0.52, 0.04), (0.47, 0.12), (0.38, 0.35), (0.33, 0.62), (0.32, 0.8), (0.27, 0.92), (0.12, 0.98), (0.0, 1.0)],
    "root":  [(0.48, 0.0), (0.5, 0.04), (0.4, 0.3), (0.28, 0.75), (0.16, 1.05), (0.0, 1.15)],                   # conical
    "blade": [(0.34, 0.0), (0.36, 0.04), (0.3, 0.2), (0.28, 0.7), (0.27, 1.05), (0.2, 1.18), (0.0, 1.22)],       # tall narrow
    "wave":  [(0.54, 0.0), (0.56, 0.05), (0.38, 0.3), (0.34, 0.45), (0.4, 0.62), (0.3, 0.86), (0.0, 0.92)],     # waisted
    "tower": [(0.46, 0.0), (0.48, 0.05), (0.42, 0.2), (0.4, 0.8), (0.34, 0.95), (0.0, 1.0)],                     # octagonal
}


def symbol_relief(mb, sym, centre, sz, mat):
    """Carve a symbol proud of a surface facing +Y at centre (x, y, z)."""
    c = Vector(centre)
    t = 0.05
    def B(w, h, dx, dz, rot=0):
        mb.box((w * sz, t, h * sz), c + Vector((dx * sz, 0, dz * sz)), mat, rot=(0, rot, 0))
    if sym == "star":
        B(0.6, 0.6, 0, 0, 45); B(0.6, 0.6, 0, 0, 0)
    elif sym == "tower":
        B(0.36, 0.7, 0, -0.08)
        for x in (-0.14, 0.0, 0.14):
            B(0.09, 0.14, x, 0.34)
    elif sym == "blade":
        B(0.1, 0.72, 0, 0.08); B(0.42, 0.08, 0, -0.24); B(0.08, 0.16, 0, -0.36)
    elif sym == "wave":
        for row in range(2):
            for seg in range(3):
                B(0.26, 0.07, -0.26 + seg * 0.26, 0.12 - row * 0.26, 25 if seg % 2 == 0 else -25)
    elif sym == "flame":
        B(0.32, 0.32, 0, -0.14, 45); B(0.12, 0.44, 0, 0.16)
    elif sym == "root":
        B(0.1, 0.46, 0, 0.12)
        for a in (-35, 0, 35):
            B(0.07, 0.34, math.sin(math.radians(a)) * 0.16, -0.22, a)
    elif sym == "crown":
        B(0.62, 0.14, 0, -0.18)
        for x in (-0.24, 0.0, 0.24):
            B(0.1, 0.32, x, 0.05)


def bell(out, sym):
    reset()
    m = mats()
    bronze = material("bell_bronze", "#b0823c", 0.38, 0.85)
    dark = material("bell_band", "#5a3e1a", 0.6, 0.7)
    mb = MB()
    prof = BELL_PROFILES[sym]
    segs = 8 if sym == "tower" else 24
    mb.lathe(prof, (0, 0, 0), bronze, segs, cap=False, rot=(0, 0, 22.5 if sym == "tower" else 0))
    inner = [(r * 0.86, z * 0.94) for (r, z) in prof[1:-1]]
    mb.lathe(list(reversed(inner)), (0, 0, 0.02), dark, segs, cap=False, rot=(0, 0, 22.5 if sym == "tower" else 0))
    # Lip ridge and an inscription band at the shoulder.
    r0 = prof[1][0]
    mb.lathe([(r0 - 0.01, 0), (r0, 0.035)], (0, 0, 0.08), dark, segs)
    zb = prof[-3][1] - 0.06
    rb = prof[-3][0] + 0.01
    mb.lathe([(rb, 0), (rb, 0.05)], (0, 0, zb), dark, segs)
    # Engraved symbol on the face (+Y), raised in dark bronze.
    zf = prof[2][1] + (prof[3][1] - prof[2][1]) * 0.6
    rf = (prof[2][0] + prof[3][0]) * 0.5
    symbol_relief(mb, sym, (0, rf + 0.02, zf), 0.42, dark)
    # Crown loops, headstock (timber yoke) and iron straps.
    top = prof[-1][1]
    for i in range(3):
        mb.torus(0.09, 0.025, (0, 0, top + 0.05), bronze, rot=(90, 0, i * 60), segs=10, sides=5)
    mb.box((1.1, 0.26, 0.24), (0, 0, top + 0.22), material("bell_yoke", "#5a4232", 0.9))
    for x in (-0.3, 0.3):
        mb.box((0.06, 0.3, 0.34), (x, 0, top + 0.1), m["iron"])
    mb.limb((0, 0, top * 0.3), (0, 0, 0.0), 0.04, 0.03, dark, 6)
    mb.ball(0.075, (0, 0, 0.02), dark, segs=8, rings=6)
    export(os.path.join(out, "bell_%s.glb" % sym), [mb.build("Bell")])


# ------------------------------------------------------------------------------------------------
def blade_monument(out, i):
    """A 16 m sword planted point-down in a carved base. Each of the seven differs."""
    reset()
    m = mats()
    base = MB()
    blade = MB()
    hilt = MB()
    rnd = random.Random(40 + i)
    # Base: stepped plinth with corner blocks and a front inscription recess.
    base.box((5.4, 5.4, 0.9), (0, 0, 0.45), m["dark"])
    base.box((4.4, 4.4, 1.3), (0, 0, 1.55), m["stone"])
    base.box((3.4, 3.4, 0.5), (0, 0, 2.45), m["pale"])
    for sx in (-1, 1):
        for sy in (-1, 1):
            base.box((0.8, 0.8, 1.6), (sx * 2.05, sy * 2.05, 1.7), m["pale"])
    base.box((2.8, 0.14, 0.75), (0, 2.22, 1.6), m["dark"])                   # name panel recess
    blade_relief(base, (0, -2.22, 1.6), 180, m["dark"], 1.0)
    for d in (90, 270):
        c = Matrix.Rotation(math.radians(d), 4, "Z") @ Vector((0, 2.22, 1.6))
        blade_relief(base, c, d, m["dark"], 1.0)
    # Rubble chip off one corner.
    base.box((0.9, 0.7, 0.5), (2.6, -2.5, 0.25), m["stone"], rot=(0, 10, 25))
    # Sword: tip buried in the base top.
    w = 1.5
    L = 15.0
    tip_z = 1.2
    broken = i == 6
    steel = m["steel"] if i % 2 == 0 else material("k2_steel_dark", "#7c8088", 0.5, 0.6)
    rot = Matrix.Identity(4)
    bl = L * 0.78
    th = w * 0.2
    sec = [(w / 2, 0), (0, th), (-w / 2, 0), (0, -th)]
    t = bmesh.new()
    rings = []
    stations = [(0.0, 0.0), (0.55, bl * 0.12), (0.92, bl * 0.5), (1.0, bl)]
    if broken:
        stations = [(0.0, 0.0), (0.55, bl * 0.12), (0.8, bl * 0.34)]
    for (s, z) in stations:
        rings.append([t.verts.new((x * s, y * s, z + tip_z)) for (x, y) in sec])
    for k in range(len(rings) - 1):
        for a in range(4):
            b = (a + 1) % 4
            t.faces.new([rings[k][a], rings[k][b], rings[k + 1][b], rings[k + 1][a]])
    t.faces.new(rings[-1])
    blade._merge(t, Matrix.Identity(4), steel)
    if broken:
        # The broken-off half lies across the base; a jagged stub remains.
        for k in range(4):
            blade.box((w * 0.5, th * 1.6, 0.35), (rnd.uniform(-0.3, 0.3), 0, tip_z + bl * 0.34 + 0.15 + k * 0.05), steel, rot=(0, rnd.uniform(-25, 25), 0))
        blade.box((w * 0.9, th * 2, bl * 0.45), (0.4, -1.2, 3.0), steel, rot=(0, 82, 15))
        hilt.box((w * 3.2, th * 3.0, w * 0.4), (-1.6, 1.6, 2.95), m["bronze"], rot=(0, 5, 40))
        export(os.path.join(out, "blade_monument_%d.glb" % i), [base.build("Base"), blade.build("Blade"), hilt.build("Hilt")])
        return
    g = tip_z + bl
    style = i % 6
    if style == 0:      # straight bar
        hilt.box((w * 3.6, th * 3.2, w * 0.4), (0, 0, g + w * 0.2), m["bronze"])
    elif style == 1:    # swept up
        for s in (-1, 1):
            hilt.box((w * 1.9, th * 3, w * 0.36), (s * w * 0.95, 0, g + w * 0.45), m["bronze"], rot=(0, -s * 22, 0))
    elif style == 2:    # swept down
        for s in (-1, 1):
            hilt.box((w * 1.9, th * 3, w * 0.36), (s * w * 0.95, 0, g + w * 0.1), m["bronze"], rot=(0, s * 22, 0))
    elif style == 3:    # ring guard
        hilt.box((w * 3.0, th * 3, w * 0.36), (0, 0, g + w * 0.2), m["bronze"])
        hilt.torus(w * 0.75, w * 0.12, (0, 0, g + w * 0.4), m["bronze"], rot=(90, 0, 0), segs=16, sides=6)
    elif style == 4:    # disc guard
        hilt.lathe([(w * 1.3, 0), (w * 1.3, w * 0.3)], (0, 0, g), m["bronze"], 16)
    else:               # winged
        for s in (-1, 1):
            hilt.prism([(0, 0), (s * w * 2.2, w * 0.9), (s * w * 1.6, w * 0.1)], th * 3, (0, 0, g), m["bronze"])
    grip = L * 0.17
    hilt.limb((0, 0, g + w * 0.4), (0, 0, g + w * 0.4 + grip), w * 0.22, w * 0.2, m["iron"], 8)
    for k in range(4):
        hilt.lathe([(w * 0.25, 0), (w * 0.25, 0.12)], (0, 0, g + w * 0.6 + k * grip / 4.5), m["bronze"], 8)
    pz = g + w * 0.4 + grip + w * 0.3
    pom = i % 4
    if pom == 0:
        hilt.ball(w * 0.45, (0, 0, pz), m["bronze"], segs=10, rings=7)
    elif pom == 1:
        hilt.lathe([(w * 0.55, 0), (w * 0.55, w * 0.25)], (0, 0, pz - w * 0.12), m["bronze"], 12, rot=(90, 0, 0))
    elif pom == 2:
        hilt.torus(w * 0.4, w * 0.12, (0, 0, pz + w * 0.2), m["bronze"], rot=(90, 0, 0), segs=12, sides=6)
    else:
        hilt.lathe([(w * 0.3, 0), (w * 0.5, w * 0.3), (w * 0.0, w * 0.8)], (0, 0, pz - w * 0.2), m["bronze"], 6)
    export(os.path.join(out, "blade_monument_%d.glb" % i), [base.build("Base"), blade.build("Blade"), hilt.build("Hilt")])


# ------------------------------------------------------------------------------------------------
def colossus2(out):
    """Guardian colossus v2: the v1 hooded oath-bound figure plus armour and inscriptions."""
    reset()
    stone = material("stone_colossus", "#9ea39a", 0.9)
    dark = material("stone_shadow", "#24262a", 0.95)
    plate = material("stone_plate", "#b4b6ae", 0.85)
    iron = material("iron_chain", "#4a4c52", 0.5, 0.8)
    steel = material("blade_iron", "#9aa0a8", 0.4, 0.65)
    bronze = material("bronze_old", "#a8782e", 0.45, 0.75)
    gold = material("oath_gold", "#ffd27a", 0.3, 0.0, "#ffc65a", 3.0)
    H = 19.0
    s = H / 9.0
    body = MB()
    hand, _t = figure(body, H, stone, dark, "planted", hood=True, chains=iron, accent=gold)
    top = 4.8 * s
    chest_top = top + 2.35 * s
    # Layered pauldrons: three overlapping lames per shoulder, wider than the hood.
    for side in (-1, 1):
        for k in range(3):
            body.lathe([(0.95 * s - k * 0.1 * s, 0), (0.85 * s - k * 0.1 * s, 0.22 * s), (0.3 * s, 0.55 * s)],
                       (side * (1.05 + k * 0.12) * s, 0, chest_top - (0.2 + k * 0.32) * s), plate, 12,
                       rot=(0, side * (25 + k * 8), 0), scale=(1.0, 0.9, 1.0))
        body.lathe([(0.12 * s, 0), (0.12 * s, 0.07 * s)], (side * 1.5 * s, 0, chest_top - 0.1 * s), gold, 10)
    # Gorget (high collar) framing the hood.
    body.lathe([(0.85 * s, 0), (0.78 * s, 0.35 * s), (0.66 * s, 0.6 * s)], (0, 0.02 * s, chest_top - 0.2 * s), plate, 16)
    # Tabard: a long panel down the front of the robe with the Order's mark.
    body.box((1.3 * s, 0.12 * s, 4.2 * s), (0, 1.05 * s, top - 1.4 * s), plate, rot=(-8, 0, 0))
    for k in range(7):
        a = math.radians(-45 + k * 15)
        body.box((0.08 * s, 0.1 * s, 0.9 * s), (math.sin(a) * 0.45 * s, 1.16 * s + 0.15 * s, top - 0.9 * s + math.cos(a) * 0.45 * s), gold, rot=(-8, math.degrees(a), 0))
    # Inscription band around the robe: raised dark glyph blocks on a pale band.
    body.lathe([(1.5 * s, 0), (1.47 * s, 0.35 * s)], (0, 0, 1.1 * s), plate, 24)
    rnd = random.Random(19)
    for k in range(40):
        a = 2 * math.pi * k / 40
        if rnd.random() < 0.2:
            continue
        body.box((0.12 * s, 0.06 * s, rnd.choice([0.18, 0.24, 0.12]) * s), (math.cos(a) * 1.52 * s, math.sin(a) * 1.52 * s, 1.27 * s), dark, rot=(0, 0, math.degrees(a) + 90))
    hilt = MB()
    blade = MB()
    sword(blade, hilt, Vector((0, hand.y + 0.1, 0.05)), pommel_length(hand.z, 1.25), 1.25, steel, bronze)
    crown = MB()
    hz = (4.8 + 2.35 + 0.55) * s
    for i in range(7):
        a = math.radians(-60 + i * 20.0)
        base = Vector((math.sin(a) * 2.2, -1.2 * s, hz + math.cos(a) * 2.2 - 0.6))
        sword(crown, crown, base, 3.2, 0.26, steel, bronze, tilt=(0, math.degrees(a), 0))
    crown.torus(2.25, 0.12, (0, -1.2 * s, hz - 0.6), gold, rot=(90, 0, 0), segs=28, sides=6)
    export(os.path.join(out, "guardian_colossus.glb"), [body.build("Colossus"), hilt.build("Hilt"), blade.build("Blade"), crown.build("Crown")])


# ------------------------------------------------------------------------------------------------
def seven_blades_monument(out):
    reset()
    m = mats()
    mb = MB()
    blades = MB()
    # Three tiers: a wide worn ring with one broken arc, a step, the carved drum.
    rnd = random.Random(77)
    for k in range(24):
        a0 = 2 * math.pi * k / 24
        if 15 <= k <= 16:
            continue    # the broken arc (rubble placed in the game)
        a = a0 + math.pi / 24
        mb.box((2.0, 2.0, 0.6), (math.cos(a) * 6.6, math.sin(a) * 6.6, 0.3), m["stone"] if k % 2 else m["slate"], rot=(0, 0, math.degrees(a)))
    mb.lathe([(5.6, 0), (5.6, 0.6)], (0, 0, 0), m["dark"], 24)
    mb.lathe([(5.2, 0), (5.2, 0.6)], (0, 0, 0.6), m["stone"], 24)
    mb.lathe([(4.2, 0), (4.1, 1.4)], (0, 0, 1.2), m["pale"], 8, rot=(0, 0, 22.5))
    mb.lathe([(4.4, 0), (4.4, 0.3)], (0, 0, 2.6), m["dark"], 8, rot=(0, 0, 22.5))
    # Relief band: the seven blades on the eight faces; the eighth (north) face is an empty socket.
    for i in range(8):
        a = math.radians(i * 45.0 + 90.0)
        p = Vector((math.cos(a) * 4.05, math.sin(a) * 4.05, 1.55))
        if i == 4:
            mb.box((1.6, 0.3, 0.9), p, m["dark"], rot=(0, 0, math.degrees(a) + 90))
            continue
        blade_relief(mb, p, math.degrees(a) - 90, m["dark"], 1.3)
    # Central stele with the Order's mark, crowned by a broken ring.
    mb.box((2.4, 1.4, 6.5), (0, 0, 2.9 + 3.25), m["pale"])
    mb.box((2.8, 1.8, 0.5), (0, 0, 2.9 + 0.25), m["dark"])
    mb.box((2.8, 1.8, 0.45), (0, 0, 2.9 + 6.5), m["dark"])
    blade_relief(mb, (0, 0.71, 2.9 + 4.2), 0, m["dark"], 1.8)
    blade_relief(mb, (0, -0.71, 2.9 + 4.2), 180, m["dark"], 1.8)
    for k in range(10):
        a = math.radians(-100 + k * 22)
        mb.box((0.6, 0.5, 0.5), (math.cos(a) * 1.7, 0, 2.9 + 7.9 + math.sin(a) * 1.7), m["bronze"], rot=(0, -math.degrees(a), 0))
    # Six blades planted around the stele, leaning out; the seventh place (north) stands empty.
    for i in range(7):
        a = math.radians(i * (360 / 7) + 90)
        if i == 3:
            continue
        base = Vector((math.cos(a) * 3.0, math.sin(a) * 3.0, 2.85))
        lean = 12
        sword(blades, blades, base, 5.6, 0.5, m["steel"], m["bronze"], tilt=(-lean * math.sin(a) * 0 , 0, 0))
    export(os.path.join(out, "seven_blades_monument.glb"), [mb.build("Monument"), blades.build("Blades")])


# ------------------------------------------------------------------------------------------------
def _lancet(w, h, spring=None, n=6):
    """Pointed-arch outline [(x, z)], base at z = 0, width w, apex at h."""
    r = w * 0.5
    spring = h - w * 0.85 if spring is None else spring
    pts = [(-r, 0.0), (r, 0.0), (r, spring)]
    for k in range(1, n + 1):
        t = k / n
        pts.append((r * (1 - t) ** 0.8, spring + (h - spring) * math.sin(t * math.pi / 2)))
    pts = pts[:-1] + [(0.0, h)]
    for k in range(n - 1, 0, -1):
        t = k / n
        pts.append((-r * (1 - t) ** 0.8, spring + (h - spring) * math.sin(t * math.pi / 2)))
    pts.append((-r, spring))
    return pts


def citadel_far(out):
    """The Fallen Citadel on the south ridge, front (+Y) facing the approach. v2 (feedback: "the
    castle at the back is literally block"): every mass is articulated the way a Gothic citadel
    reads from far away: battlements with missing merlons, stepped buttresses, flying buttresses
    with pinnacles, lancet windows (lit and dark), a traceried rose, a deep portal of receding
    arches, round towers with machicolations and ribbed cones, a lantern and spire with lucarnes,
    broken roof ribs and rubble slopes where it fell."""
    reset()
    m = mats()
    mb = MB()
    lit = MB()
    rnd = random.Random(5)

    def merlons(x0, x1, y, z, along="x", step=2.2, size=(1.3, 1.1, 1.6)):
        n = int(abs(x1 - x0) / step)
        for k in range(n + 1):
            if rnd.random() < 0.16:
                continue   # fallen merlon
            c = x0 + (x1 - x0) * k / max(n, 1)
            h = size[2] * rnd.uniform(0.75, 1.0)
            if along == "x":
                mb.box((size[0], size[1], h), (c, y, z + h / 2), m["stone"])
            else:
                mb.box((size[1], size[0], h), (y, c, z + h / 2), m["stone"])

    def pinnacle(x, y, z, h=7.0, r=0.9):
        mb.box((r * 2, r * 2, h * 0.45), (x, y, z + h * 0.225), m["stone"])
        mb.lathe([(r * 1.25, 0), (0.08, h * 0.55)], (x, y, z + h * 0.45), m["slate"], 4, rot=(0, 0, 45))
        mb.ball(0.35, (x, y, z + h + 0.1), m["stone"], segs=6, rings=4)

    def buttress(x, y, z0, h, dx, dy, w=2.2):
        # Stepped: three set-backs, each with a sloped cap.
        for k in range(3):
            hk = h * (1.0 - k * 0.28)
            d = 4.2 - k * 1.2
            mb.box((w if dx == 0 else d, d if dx == 0 else w, hk), (x + dx * d * 0.5, y + dy * d * 0.5, z0 + hk / 2), m["stone"])
        pinnacle(x + dx * 1.2, y + dy * 1.2, z0 + h, 6.0, 0.7)

    def lancet_wall(x, y, z, w, h, normal="y", lit_it=False, depth=0.8):
        outline = _lancet(w, h)
        rot = (0, 0, 0) if normal == "y" else (0, 0, 90)
        (lit if lit_it else mb).prism(outline, depth, (x, y, z), m["window"] if lit_it else m["dark"], rot=rot)
        # Hood moulding round the head.
        mb.prism([(px * 1.18, pz * 1.04) for (px, pz) in outline if pz > h - w * 0.9], depth * 0.5, (x, y, z), m["stone"], rot=rot)

    # -- Curtain wall: battered base, string course, wall-walk battlements, a breach.
    for k in range(-7, 8):
        if k in (3, 4):
            # The breach: broken stumps and a rubble slope.
            for q in range(9):
                mb.box((rnd.uniform(2, 5), rnd.uniform(2, 5), rnd.uniform(1.5, 4)), (k * 10.0 + rnd.uniform(-5, 5), 30.0 + rnd.uniform(-4, 6), rnd.uniform(0.5, 4.5)), m["stone"], rot=(rnd.uniform(-25, 25), rnd.uniform(-25, 25), rnd.uniform(0, 90)))
            mb.box((10.0, 4.0, rnd.uniform(4, 7)), (k * 10.0, 30.0, 2.5), m["slate"], rot=(0, rnd.uniform(-6, 6), 0))
            continue
        hgt = rnd.uniform(14, 17)
        mb.box((10.0, 4.0, hgt), (k * 10.0, 30.0, hgt / 2), m["slate"])
        mb.box((10.0, 5.6, 3.0), (k * 10.0, 30.4, 1.5), m["slate"], rot=(8, 0, 0))   # battered foot
        mb.box((10.2, 4.5, 0.6), (k * 10.0, 30.1, hgt * 0.6), m["dark"])              # string course
        mb.box((10.0, 0.9, 0.9), (k * 10.0, 32.2, hgt - 0.3), m["stone"])            # corbelled parapet
        merlons(k * 10.0 - 4.4, k * 10.0 + 4.4, 32.3, hgt)
        if k % 2 == 0:
            mb.box((0.5, 0.6, 2.0), (k * 10.0 + 2.0, 32.1, hgt * 0.45), m["dark"])     # arrow loop
    # -- Round bastion towers: tapered, machicolations, conical slate roofs with a band.
    for x in (-72, -36, 36, 72):
        mb.lathe([(6.6, 0), (6.0, 4.0), (5.6, 26.0)], (x, 30.0, 0), m["slate"], 16)
        mb.lathe([(5.62, 0), (5.62, 0.5)], (x, 30.0, 12.0), m["dark"], 16)
        mb.lathe([(6.8, 0), (6.8, 2.2)], (x, 30.0, 26.0), m["stone"], 16)
        for q in range(14):
            a = 2 * math.pi * q / 14
            mb.box((0.7, 0.9, 1.3), (x + math.cos(a) * 6.3, 30.0 + math.sin(a) * 6.3, 25.4), m["stone"], rot=(0, 0, math.degrees(a)))
            if q % 2 == 0 and rnd.random() > 0.15:
                mb.box((1.2, 0.8, 1.4), (x + math.cos(a) * 6.5, 30.0 + math.sin(a) * 6.5, 28.9), m["stone"], rot=(0, 0, math.degrees(a)))
        if x in (-72, 36):
            mb.lathe([(6.2, 0), (0.25, 14.0)], (x, 30.0, 28.2), m["slate"], 16)
            mb.lathe([(6.25, 0), (6.25, 0.4)], (x, 30.0, 28.2), m["dark"], 16)
            mb.limb((x, 30.0, 42.0), (x, 30.0, 45.0), 0.12, 0.05, m["iron"])
        for q in range(3):
            lancet_wall(x, 30.0 + 6.0, 6.0 + q * 6.5, 0.9, 2.4, "y", lit_it=(x == -36 and q == 1), depth=1.0)
    # -- Nave: aisled body, clerestory with lancets, flying buttresses, broken roof.
    mb.box((26.0, 70.0, 30.0), (0, -10.0, 15.0), m["stone"])
    mb.box((38.0, 70.0, 14.0), (0, -10.0, 7.0), m["stone"])                         # aisles
    for side in (-1, 1):
        mb.box((3.0, 70.6, 1.0), (side * 18.5, -10.0, 14.0), m["dark"], rot=(0, side * -22, 0))   # aisle roof edge
        mb.box((7.0, 70.0, 0.8), (side * 16.0, -10.0, 15.2), m["slate"], rot=(0, side * -22, 0))
        mb.box((0.8, 70.4, 0.8), (side * 13.2, -10.0, 30.2), m["dark"])                          # cornice
    for k in range(7):
        y = 20.0 - k * 10.0
        for side in (-1, 1):
            # Aisle buttress, a flyer over the aisle to the clerestory, and its pinnacle.
            buttress(side * 19.0, y, 0.0, 16.0, side, 0, 2.4)
            mb.limb((side * 22.0, y, 15.5), (side * 13.4, y, 25.0), 0.75, 0.55, m["stone"], segs=6)
            mb.limb((side * 22.0, y, 13.5), (side * 13.4, y, 22.0), 0.5, 0.4, m["stone"], segs=6)
            # Clerestory lancet (every third lit), aisle lancet below.
            lit_it = (k + (side > 0)) % 3 == 0
            lancet_wall(side * 13.05, y - 5.0, 18.5, 2.6, 9.0, "x", lit_it)
            lancet_wall(side * 19.05, y - 5.0, 3.0, 1.8, 6.5, "x", False)
    # Roof: pitched slate over the east two-thirds; the west third has fallen, leaving bare ribs.
    mb.prism([(-13.8, 0), (13.8, 0), (0, 14)], 46.0, (0, -22.0, 30.0), m["slate"], rot=(0, 0, 90))
    mb.prism([(-13.8, 0), (-2, 0), (-8, 6)], 6.0, (0, 4.0, 30.0), m["slate"], rot=(0, 0, 90))
    for q in range(6):
        y = 6.0 + q * 4.0
        mb.limb((-13.0, y, 30.2), (0, y, 30.2 + 13.0 * (1 - q * 0.12)), 0.3, 0.25, m["dark"], segs=5)
        if q % 2 == 0:
            mb.limb((13.0, y, 30.2), (4.0, y, 30.2 + 7.0), 0.3, 0.25, m["dark"], segs=5)
    mb.limb((0, -0.5, 44.0), (0, 18.0, 41.0), 0.35, 0.3, m["dark"], segs=5)                 # sagging ridge beam
    # -- West front: twin towers (one broken), corner buttresses, lancets, rose, deep portal.
    for side in (-1, 1):
        broken = side > 0
        th = 42.0 if broken else 58.0
        mb.box((15.0, 15.0, th), (side * 15.0, 30.0, th / 2), m["stone"])
        for cx in (-1, 1):
            buttress(side * 15.0 + cx * 7.6, 37.6, 0.0, th * 0.62, 0, 1, 2.2)
        for z in range(10, int(th) - 4, 12):
            mb.box((15.6, 15.6, 0.8), (side * 15.0, 30.0, z), m["dark"])
            lancet_wall(side * 15.0, 37.7, z + 1.2, 2.2, 8.0, "y", lit_it=(z == 22 and not broken), depth=0.9)
        if broken:
            # Jagged top: stumps of the belfry and fallen blocks on the ledge.
            for q in range(8):
                mb.box((rnd.uniform(2.5, 5.5), rnd.uniform(2.5, 5.5), rnd.uniform(2, 9)), (side * 15.0 + rnd.uniform(-5.5, 5.5), 30.0 + rnd.uniform(-5.5, 5.5), th + rnd.uniform(0, 3)), m["stone"], rot=(rnd.uniform(-12, 12), rnd.uniform(-12, 12), 0))
        else:
            # Belfry stage, corner pinnacles, octagonal spire with lucarnes.
            mb.box((12.0, 12.0, 9.0), (side * 15.0, 30.0, th + 4.5), m["stone"])
            for (bx, by) in ((-1, -1), (-1, 1), (1, -1), (1, 1)):
                pinnacle(side * 15.0 + bx * 6.6, 30.0 + by * 6.6, th, 9.0, 0.9)
            lancet_wall(side * 15.0, 36.05, th + 1.0, 2.4, 6.5, "y", False)
            mb.lathe([(7.2, 0), (0.25, 26.0)], (side * 15.0, 30.0, th + 9.0), m["slate"], 8, rot=(0, 0, 22.5))
            for q in range(4):
                a = math.radians(q * 90 + 45)
                mb.prism([(-1.2, 0), (1.2, 0), (0, 3.2)], 2.0, (side * 15.0 + math.cos(a) * 4.6, 30.0 + math.sin(a) * 4.6, th + 13.0), m["slate"], rot=(0, 0, math.degrees(a) + 90))
            mb.limb((side * 15.0, 30.0, th + 34.5), (side * 15.0, 30.0, th + 38.0), 0.15, 0.06, m["iron"])
    # Gable between the towers, with a rose window (tracery spokes) and a row of arcading.
    mb.prism([(-7.5, 0), (7.5, 0), (0, 10)], 2.0, (0, 37.0, 30.0), m["stone"])
    mb.lathe([(5.8, 0), (5.8, 0.9)], (0, 37.6, 22.0), m["stone"], 24, rot=(90, 0, 0))
    lit.lathe([(4.6, 0), (4.6, 0.4)], (0, 37.9, 22.0), m["window"], 24, rot=(90, 0, 0))
    for q in range(12):
        a = 2 * math.pi * q / 12
        mb.limb((0, 38.25, 22.0), (math.cos(a) * 4.6, 38.25, 22.0 + math.sin(a) * 4.6), 0.18, 0.14, m["stone"], segs=4)
    mb.lathe([(1.0, 0), (1.0, 0.6)], (0, 38.3, 22.0), m["stone"], 12, rot=(90, 0, 0))
    for q in range(5):
        lancet_wall(-4.8 + q * 2.4, 37.7, 14.0, 1.2, 3.6, "y", False, depth=0.7)
    # Deep portal: five receding pointed arches, a gable over it and dark doors.
    for q in range(5):
        w = 9.0 - q * 1.2
        mb.prism(_lancet(w + 1.2, 13.0 - q * 0.9), 0.9, (0, 38.6 - q * 0.6, 0.0), m["stone"] if q % 2 == 0 else m["pale"])
    mb.prism(_lancet(4.0, 8.2), 1.0, (0, 35.2, 0.0), m["dark"])
    mb.prism([(-6.0, 0), (6.0, 0), (0, 3.2)], 1.2, (0, 39.0, 12.6), m["stone"])
    # -- Crossing tower: buttressed, lancets, octagonal lantern, spire, the Crown beacon.
    mb.box((20.0, 20.0, 50.0), (0, -18.0, 25.0), m["stone"])
    for (bx, by) in ((-1, -1), (-1, 1), (1, -1), (1, 1)):
        mb.box((3.0, 3.0, 48.0), (bx * 10.0, -18.0 + by * 10.0, 24.0), m["stone"])
        pinnacle(bx * 10.0, -18.0 + by * 10.0, 48.0, 8.0, 1.1)
    for q in range(4):
        a = math.radians(q * 90)
        nx, ny = math.cos(a), math.sin(a)
        for z in (32.0, 41.0):
            lancet_wall(nx * 10.05, -18.0 + ny * 10.05, z, 2.0, 7.0, "x" if abs(nx) > 0.5 else "y", lit_it=(q == 1 and z == 41.0), depth=0.6)
    mb.box((21.0, 21.0, 1.4), (0, -18.0, 50.0), m["dark"])
    merlons(-9.5, 9.5, -18.0 + 10.2, 50.7)
    merlons(-9.5, 9.5, -18.0 - 10.2, 50.7)
    mb.lathe([(7.5, 0), (7.5, 8.0)], (0, -18.0, 50.8), m["stone"], 8, rot=(0, 0, 22.5))     # lantern
    for q in range(8):
        a = math.radians(q * 45)
        lit.box((0.3, 1.4, 5.0), (math.cos(a) * 7.45, -18.0 + math.sin(a) * 7.45, 54.8), m["window"], rot=(0, 0, q * 45))
    mb.lathe([(8.2, 0), (8.2, 0.8)], (0, -18.0, 58.8), m["dark"], 8, rot=(0, 0, 22.5))
    mb.lathe([(7.6, 0), (0.3, 30.0)], (0, -18.0, 59.6), m["slate"], 8, rot=(0, 0, 22.5))
    for q in range(4):
        a = math.radians(45 + q * 90)
        mb.prism([(-1.0, 0), (1.0, 0), (0, 2.8)], 1.6, (math.cos(a) * 5.4, -18.0 + math.sin(a) * 5.4, 66.0), m["slate"], rot=(0, 0, math.degrees(a) + 90))
    lit.torus(4.0, 0.45, (0, -18.0, 84.0), m["beacon"], rot=(90, 0, 0), segs=24, sides=6)
    lit.ball(1.4, (0, -18.0, 91.5), m["beacon"], segs=10, rings=8)
    # -- Apse at the far (east) end: polygonal with buttresses.
    mb.lathe([(13.0, 0), (13.0, 26.0)], (0, -45.0, 0), m["stone"], 10, rot=(0, 0, 18))
    mb.lathe([(13.4, 0), (0.4, 11.0)], (0, -45.0, 26.0), m["slate"], 10, rot=(0, 0, 18))
    for q in range(5):
        a = math.radians(-90 + (q - 2) * 36)
        buttress(math.cos(a) * 13.0, -45.0 + math.sin(a) * 13.0, 0.0, 20.0, 0, -1, 2.0)
    # Rubble slopes at the foot: faceted boulders, not boxes.
    for q in range(26):
        x = rnd.uniform(-70, 70)
        r0 = rnd.uniform(1.0, 2.6)
        mb.ball(r0, (x, rnd.uniform(33, 40), r0 * 0.3), m["stone"], scale=(rnd.uniform(0.9, 1.5), rnd.uniform(0.8, 1.3), rnd.uniform(0.5, 0.8)), segs=6, rings=4)
    _citadel_v3(mb, lit, m, rnd, pinnacle, merlons, lancet_wall)
    crag = _citadel_crag()
    export(os.path.join(out, "citadel_far.glb"), [mb.build("Citadel"), lit.build("CitadelLights"), crag])


def _citadel_v3(mb, lit, m, rnd, pinnacle, merlons, lancet_wall):
    """v3 (feedback: "the castle behind the mountains is basic geometry"): a richer skyline at
    every depth. Corbelled bartizans with needle roofs along the curtain, two tall rear keeps with
    stepped roofs and turrets, crockets up every spire, a chapter-house cone, and banners."""
    def needle(x, y, z, r, h, mat):
        mb.lathe([(r, 0), (0.06, h)], (x, y, z), mat, 8, rot=(0, 0, 22.5))
        mb.limb((x, y, z + h), (x, y, z + h + h * 0.18), 0.08, 0.03, m["iron"], segs=4)

    def crockets(x, y, z0, r0, h, n=10, sides=8):
        for k in range(n):
            t = (k + 0.5) / n
            rr = r0 * (1 - t) + 0.15
            for q in range(sides):
                if (k + q) % 2:
                    continue
                a = math.radians(q * 360.0 / sides + 22.5)
                mb.ball(0.32 + 0.25 * (1 - t), (x + math.cos(a) * rr, y + math.sin(a) * rr, z0 + h * t), m["stone"], segs=5, rings=3)

    # Bartizans on the curtain wall: corbelled turrets hung from the parapet, needle roofs.
    for k in (-6, -4, -1, 1, 5, 6):
        x = k * 10.0 + 5.0
        hgt = 16.0
        mb.lathe([(0.6, 0), (2.2, 2.0), (2.2, 7.5)], (x, 32.4, hgt - 3.0), m["stone"], 10)
        needle(x, 32.4, hgt + 4.5, 2.6, 7.5 + rnd.uniform(-1.0, 2.0), m["slate"])
        lancet_wall(x, 34.65, hgt + 0.6, 0.6, 1.8, "y", lit_it=(k == -4), depth=0.4)
    # Rear keeps: tall stepped blocks with hipped roofs and stair turrets, behind the nave.
    for side in (-1, 1):
        kx, ky = side * 46.0, -24.0
        mb.box((18.0, 16.0, 38.0), (kx, ky, 19.0), m["stone"])
        mb.box((14.0, 12.0, 10.0), (kx, ky, 43.0), m["stone"])
        for z in (12.0, 24.0, 36.0):
            mb.box((18.6, 16.6, 0.7), (kx, ky, z), m["dark"])
            for q in (-1, 0, 1):
                lancet_wall(kx + q * 5.0, ky + 8.05, z - 8.0, 1.6, 5.0, "y", lit_it=(q == 0 and z == 24.0 and side < 0), depth=0.6)
        merlons(kx - 8.0, kx + 8.0, ky + 8.2, 38.0)
        merlons(kx - 8.0, kx + 8.0, ky - 8.2, 38.0)
        mb.prism([(-7.4, 0), (7.4, 0), (0, 11.0)], 12.6, (kx, ky + 6.3, 48.0), m["slate"])
        tx = kx + side * 9.5
        mb.lathe([(3.0, 0), (2.8, 54.0)], (tx, ky + 7.0, 0.0), m["stone"], 12)
        needle(tx, ky + 7.0, 54.0, 3.6, 14.0, m["slate"])
        crockets(tx, ky + 7.0, 54.0, 3.4, 12.0, 6, 6)
        for z in (20.0, 32.0, 44.0):
            lancet_wall(tx, ky + 9.85, z, 0.9, 2.6, "y", False, depth=0.5)
    # Crockets up the crossing spire and the intact west spire; a chapter house with its cone.
    crockets(0.0, -18.0, 59.6, 7.4, 28.0, 12, 8)
    crockets(-15.0, 30.0, 67.0, 7.0, 24.0, 10, 8)
    mb.lathe([(9.0, 0), (9.0, 18.0)], (30.0, -46.0, 0.0), m["stone"], 12)
    mb.lathe([(9.6, 0), (0.3, 16.0)], (30.0, -46.0, 18.0), m["slate"], 12)
    for q in range(6):
        a = math.radians(q * 60)
        lancet_wall(30.0 + math.cos(a) * 9.05, -46.0 + math.sin(a) * 9.05, 6.0, 1.6, 6.0, "x" if abs(math.cos(a)) > 0.7 else "y", False, depth=0.5)
    # Torn banners from the west towers (the Order's violet, faded).
    for side in (-1, 1):
        x = side * 15.0 + side * 8.4
        mb.box((0.25, 2.4, 9.0), (x, 37.2, 30.0), m["dark"], rot=(0, side * 4, 0))


def _citadel_crag():
    """The mountain the citadel stands on, down to the valley: noisy rock under the whole
    footprint so no part of it ever reads as floating above the ridge."""
    import random as _r
    rnd = _r.Random(77)
    bm = bmesh.new()
    nx, ny = 84, 60
    x0, x1, y0, y1 = -190.0, 190.0, -140.0, 110.0
    grid = []
    def top_z(x, y):
        # Flat-topped under the castle (rounded rectangle), falling away in rough cliffs.
        dx = max(0.0, abs(x) - 82.0)
        dyf = max(0.0, y - 40.0)
        dyb = max(0.0, -60.0 - y)
        d = math.sqrt(dx * dx + dyf * dyf + dyb * dyb)
        n = (math.sin(x * 0.11 + 1.3) * math.cos(y * 0.13) + 0.5 * math.sin(x * 0.29 + y * 0.21)) * 2.2
        if d <= 0.0:
            return -0.6 + n * 0.15
        return -0.6 - d * (1.9 + 0.6 * math.sin(x * 0.07 + y * 0.05)) + n * (1.0 + d * 0.06)
    for j in range(ny + 1):
        row = []
        for i in range(nx + 1):
            x = x0 + (x1 - x0) * i / nx
            y = y0 + (y1 - y0) * j / ny
            row.append(bm.verts.new((x + rnd.uniform(-1.2, 1.2), y + rnd.uniform(-1.2, 1.2), max(-170.0, top_z(x, y)))))
        grid.append(row)
    for j in range(ny):
        for i in range(nx):
            bm.faces.new([grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i]])
    me = bpy.data.meshes.new("CitadelCrag")
    bm.to_mesh(me)
    bm.free()
    me.materials.append(material("k2_crag", "#6e6a64", 0.95))
    ob = bpy.data.objects.new("CitadelCrag", me)
    bpy.context.collection.objects.link(ob)
    return ob


# ------------------------------------------------------------------------------------------------
def vault_bay(out):
    """Ribbed groin vault 10 x 10 m, springing at z=0, crown at 5 m; faces down."""
    reset()
    m = mats()
    mb = MB()
    t = bmesh.new()
    N = 16
    half = 5.0
    R = 5.0
    def zf(x, y):
        hx = R * math.sqrt(max(0.0, 1 - (x / half) ** 2))
        hy = R * math.sqrt(max(0.0, 1 - (y / half) ** 2))
        return max(hx, hy)
    grid = []
    for j in range(N + 1):
        row = []
        for i in range(N + 1):
            x = -half + 2 * half * i / N
            y = -half + 2 * half * j / N
            row.append(t.verts.new((x, y, zf(x, y))))
        grid.append(row)
    for j in range(N):
        for i in range(N):
            t.faces.new([grid[j][i], grid[j + 1][i], grid[j + 1][i + 1], grid[j][i + 1]])   # wound to face down
    mb._merge(t, Matrix.Identity(4), m["slate"])
    # Ribs along the groins (diagonals) and the four boundary arches.
    K = 14
    for d in (1, -1):
        for k in range(K):
            u0 = -1 + 2 * k / K
            u1 = -1 + 2 * (k + 1) / K
            p0 = Vector((u0 * half, d * u0 * half, zf(u0 * half, d * u0 * half) - 0.15))
            p1 = Vector((u1 * half, d * u1 * half, zf(u1 * half, d * u1 * half) - 0.15))
            mb.limb(p0, p1, 0.22, 0.22, m["pale"], 6)
    for (ax, sgn) in (("x", 1), ("x", -1), ("y", 1), ("y", -1)):
        for k in range(K):
            u0 = -1 + 2 * k / K
            u1 = -1 + 2 * (k + 1) / K
            if ax == "x":
                p0 = Vector((sgn * half, u0 * half, zf(0, u0 * half) - 0.15))
                p1 = Vector((sgn * half, u1 * half, zf(0, u1 * half) - 0.15))
            else:
                p0 = Vector((u0 * half, sgn * half, zf(u0 * half, 0) - 0.15))
                p1 = Vector((u1 * half, sgn * half, zf(u1 * half, 0) - 0.15))
            mb.limb(p0, p1, 0.26, 0.26, m["stone"], 6)
    mb.ball(0.55, (0, 0, R - 0.3), m["bronze"], segs=10, rings=6)     # boss
    export(os.path.join(out, "vault_bay.glb"), [mb.build("Vault")])


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    out = argv[0] if argv else os.path.join(os.getcwd(), "assets", "environments", "sanctuary_monuments")
    os.makedirs(out, exist_ok=True)
    only = argv[1].split(",") if len(argv) > 1 else None
    jobs = {
        "pillars": lambda: [pillar(out, k) for k in ("a", "b", "c")],
        "arches": lambda: [arch_span(out, False), arch_span(out, True)],
        "bells": lambda: [bell(out, s) for s in BELL_PROFILES],
        "blades": lambda: [blade_monument(out, i) for i in range(7)],
        "colossus": lambda: colossus2(out),
        "monument": lambda: seven_blades_monument(out),
        "citadel": lambda: citadel_far(out),
        "vault": lambda: vault_bay(out),
    }
    for k, f in jobs.items():
        if only is None or k in only:
            f()
    print("SANCTUARY_KIT2_DONE", out)


main()
