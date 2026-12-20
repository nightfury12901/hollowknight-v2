"""Guardian's Sanctum v2: the visual benchmark (docs/VISUAL_AUDIT_AND_DIRECTION.md).

  blender -b --factory-startup --python tools/blender/build_sanctum_v2.py -- [out_dir] [only,...]

Out: assets/environments/sanctuary_monuments/sv_*.glb  (sources saved as .blend next to them in
assets/blender_sources/sanctum_v2/).

Pieces (Blender: Z up, front of a wall piece faces +Y = into the room):
  sv_bay        10 x 14 m wall bay: moulded plinth, a clustered pier at x = -5 (base, three-shaft
                cluster with annulets, carved foliate capital, vault shaft above), a deep pointed
                recess framed by real voussoirs and a hood moulding, blind tracery inside it (twin
                lancets, mullion, oculus) over a dado arcade and bench, a string course, a
                clerestory band of quatrefoils, and a corbelled cornice.
  sv_bay_door   the same bay whose recess opens into a doorway (3.2 x 4.7 m) with three receding
                orders: the Ancient Way door.
  sv_pier       the clustered pier alone (closes a run of bays).
  sv_vault      10 x 10 m quadripartite ribbed vault: pointed groin webbing, diagonal and wall
                ribs (roll mouldings), a carved boss at the crown. Springs at z = 0.
  sv_dais       the Guardian's throne dais: two moulded octagonal tiers, a frieze of the seven
                blades in relief on the front, two bronze braziers.
  sv_medallion  the floor seal: segmented inlaid stone field, slate border, raised bronze eight-ray
                star with the eighth ray broken, a toothed bronze mechanism ring with seven pawls,
                the central seal with a seven-point star and boss, and chains into the floor.

Every edge is bevelled (Bevel modifier, angle-limited). Each piece gets a colour attribute baked
for the scan_triplanar shader: R = ambient occlusion (Cycles bake), G = edge exposure (convexity,
for edge wear), B = damp (low on the piece).
"""
import importlib.util
import math
import os
import sys

import bmesh
import bpy
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
_spec = importlib.util.spec_from_file_location("kit1", os.path.join(HERE, "build_sanctuary_monuments.py"))
kit1 = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(kit1)
MB, material, reset = kit1.MB, kit1.material, kit1.reset

ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = ARGS[0] if ARGS else os.path.join(HERE, "..", "..", "assets", "environments", "sanctuary_monuments")
ONLY = ARGS[1].split(",") if len(ARGS) > 1 else None
BLEND = os.path.join(HERE, "..", "..", "assets", "blender_sources", "sanctum_v2")
os.makedirs(OUT, exist_ok=True)
os.makedirs(BLEND, exist_ok=True)


def mats():
    return {
        "lime": material("sv_lime", "#c9bda4", 0.9),
        "lime_dark": material("sv_lime_dark", "#8e8370", 0.92),
        "ashlar": material("sv_ashlar", "#b3a68c", 0.9),
        "slate": material("sv_slate", "#3a3e4a", 0.8),
        "bronze": material("sv_bronze", "#8a6a34", 0.38, 1.0),
        "bronze_dark": material("sv_bronze_dark", "#4a3a22", 0.5, 1.0),
        "iron": material("sv_iron", "#2e3036", 0.55, 0.9),
        "ember": material("sv_ember", "#ff9a40", 0.6, 0.0, "#ff8a30", 3.0),
    }


# ------------------------------------------------------------------------------------ helpers --
def pointed(h, spring, k=1.3, n=10):
    """Pointed arch of half-span h springing at z = spring: (left points, apex z, right points)."""
    R = k * h
    cx = -h + R
    t1 = math.acos(-(R - h) / R)
    left = []
    for i in range(n + 1):
        th = math.pi + (t1 - math.pi) * i / n
        left.append((cx + R * math.cos(th), spring + R * math.sin(th)))
    apex = left[-1][1]
    right = [(-x, z) for (x, z) in reversed(left)]
    return left, apex, right


def moulding(mb, profile, x0, x1, y, z, m):
    """Sweep a profile [(out, up)] along X from x0 to x1; `out` is toward +Y from y."""
    pts = [(p[0], p[1]) for p in profile]
    mb.prism(pts, x1 - x0, ((x0 + x1) * 0.5, y, z), m, rot=(0, 0, 90))


CYMA = [(0.0, 0.0), (0.36, 0.0), (0.36, 0.62), (0.3, 0.7), (0.27, 0.8), (0.18, 0.86), (0.12, 0.95), (0.0, 0.95)]
STRING = [(0.0, 0.0), (0.12, 0.0), (0.26, 0.08), (0.26, 0.2), (0.16, 0.3), (0.0, 0.3)]
CORNICE = [(0.0, 0.0), (0.18, 0.0), (0.22, 0.12), (0.5, 0.28), (0.62, 0.42), (0.62, 0.62), (0.0, 0.62)]


def voussoirs(mb, h, spring, band, y, depth, m, m_alt=None, n=15, k=1.3, gap=0.03):
    """A ring of wedge blocks around a pointed opening (half-span h), plus jamb blocks below."""
    left, apex, right = pointed(h, spring, k, 40)
    curve = left + right[1:]
    # Outer curve: offset along the local normal.
    def offset(i):
        x, z = curve[i]
        if i == 0:
            nx, nz = -1.0, 0.0
        elif i == len(curve) - 1:
            nx, nz = 1.0, 0.0
        else:
            dx = curve[i + 1][0] - curve[i - 1][0]
            dz = curve[i + 1][1] - curve[i - 1][1]
            ln = math.hypot(dx, dz)
            nx, nz = -dz / ln, dx / ln
            if (x < 0 and nx > 0) or (x > 0 and nx < 0):
                nx, nz = -nx, -nz
            if nz < 0:
                nx, nz = -nx, -nz
        return (x + nx * band, z + nz * band)
    per = (len(curve) - 1) / n
    for b in range(n):
        i0 = int(round(b * per))
        i1 = int(round((b + 1) * per))
        inner = curve[i0:i1 + 1]
        outer = [offset(i) for i in range(i0, i1 + 1)]
        # shrink slightly for the joint
        poly = inner + list(reversed(outer))
        cx = sum(p[0] for p in poly) / len(poly)
        cz = sum(p[1] for p in poly) / len(poly)
        poly = [(cx + (p[0] - cx) * (1 - gap), cz + (p[1] - cz) * (1 - gap)) for p in poly]
        mb.prism(poly, depth, (0, y, 0), m_alt if (m_alt and b % 2) else m)
    # Jambs: coursed blocks from the floor to the springing.
    course = 0.62
    zc = 0.0
    j = 0
    while zc < spring - 0.05:
        hgt = min(course, spring - zc)
        for sx in (-1, 1):
            w = band * (1.0 if j % 2 else 0.78)
            mb.box((w, depth, hgt - gap), (sx * (h + w * 0.5), y, zc + hgt * 0.5), m_alt if (m_alt and j % 2) else m)
        zc += hgt
        j += 1
    return apex


def hood(mb, h, spring, band, y, m, k=1.3):
    """Hood moulding: a thin projecting roll following the arch outside the voussoirs."""
    left, apex, right = pointed(h + band + 0.08, spring, k * (h / (h + band + 0.08)), 10)
    curve = left + right[1:]
    for i in range(len(curve) - 1):
        a = Vector((curve[i][0], y, curve[i][1]))
        b = Vector((curve[i + 1][0], y, curve[i + 1][1]))
        mb.limb(a, b, 0.09, 0.09, m, segs=6)
    # label stops
    for sx in (-1, 1):
        x, z = curve[0] if sx < 0 else curve[-1]
        mb.ball(0.16, (x, y, z - 0.12), m, segs=8, rings=6)


def pier(mb, px, m, cap_m, h_cap=10.6, top=13.9):
    """Clustered pier centred at x = px, half engaged in the wall (front at y = 0)."""
    # Base: octagonal plinth, a torus and scotia.
    mb.lathe([(0.98, 0.0), (0.98, 0.55), (0.9, 0.62), (0.9, 0.7)], (px, 0.12, 0), m, 8, rot=(0, 0, 22.5))
    mb.lathe([(0.78, 0.0), (0.84, 0.08), (0.84, 0.18), (0.7, 0.26), (0.62, 0.32), (0.66, 0.4)], (px, 0.12, 0.7), m, 10)
    for (dx, dy, r) in ((0.0, 0.16, 0.42), (-0.55, 0.1, 0.18), (0.55, 0.1, 0.18), (0.0, 0.62, 0.17), (-0.36, 0.48, 0.12), (0.36, 0.48, 0.12)):
        z0, z1 = 1.1, h_cap
        mb.lathe([(r, 0.0), (r, z1 - z0)], (px + dx, dy, z0), m, 8)
        if r > 0.15:
            for za in (4.6, 8.0):   # annulets
                mb.torus(r + 0.03, 0.045, (px + dx, dy, za), m, segs=8, sides=4)
    # Capital: a bell with crockets, an octagonal abacus.
    mb.lathe([(0.5, 0.0), (0.56, 0.12), (0.72, 0.55), (0.88, 0.82), (0.9, 0.9)], (px, 0.3, h_cap), cap_m, 10)
    for q in range(9):
        a = math.pi * (q / 8.0)
        cx = px + math.cos(a) * 0.78
        cy = 0.3 + math.sin(a) * 0.66
        mb.ball(0.15, (cx, cy, h_cap + 0.62), cap_m, scale=(1.0, 1.0, 1.6), segs=6, rings=4)
        mb.ball(0.09, (cx + math.cos(a) * 0.1, cy + math.sin(a) * 0.1, h_cap + 0.88), cap_m, segs=5, rings=3)
    mb.lathe([(1.08, 0.0), (1.08, 0.16), (1.0, 0.24)], (px, 0.32, h_cap + 0.9), m, 8, rot=(0, 0, 22.5))
    # Vault shaft from the capital to the springing, with its own small capital.
    mb.lathe([(0.16, 0.0), (0.16, top - h_cap - 1.5)], (px, 0.5, h_cap + 1.14), m, 10)
    mb.lathe([(0.18, 0.0), (0.3, 0.3), (0.32, 0.38)], (px, 0.5, top - 0.4), cap_m, 10)


def bay(name, door=False):
    reset()
    m = mats()
    mb = MB()
    W, H = 10.0, 14.0
    h, spring = 3.3, 7.2
    left, apex, right = pointed(h, spring, 1.3, 14)
    # Wall front slab with the pointed opening cut through it (outline is one simple polygon).
    outline = [(-W / 2, 0.0), (-h, 0.0)] + left + right[1:] + [(h, 0.0), (W / 2, 0.0), (W / 2, H), (-W / 2, H)]
    mb.prism(outline, 0.7, (0, -0.35, 0), m["ashlar"])
    # Recess back (set back 0.7), split round a doorway in the door variant.
    if door:
        dw, dh = 1.6, 4.7
        mb.box((h - dw + 0.2, 0.4, apex), ((-h - dw) * 0.5, -0.9, apex * 0.5), m["ashlar"])
        mb.box((h - dw + 0.2, 0.4, apex), ((h + dw) * 0.5, -0.9, apex * 0.5), m["ashlar"])
        mb.box((2 * dw, 0.4, apex - dh), (0, -0.9, dh + (apex - dh) * 0.5), m["ashlar"])
        # Three receding orders round the door, each a ring of voussoirs on its jambs.
        for o in range(3):
            voussoirs(mb, dw + 0.05 + o * 0.32, 3.4, 0.3, -0.62 + o * 0.16, 0.3, m["lime"], m["lime_dark"], n=11, k=1.25)
        mb.box((2 * dw + 0.3, 0.3, 0.2), (0, -0.5, 0.1), m["lime_dark"])   # threshold
    else:
        mb.box((2 * h + 0.2, 0.4, apex), (0, -0.9, apex * 0.5), m["ashlar"])
        # Dado arcade: a bench and three small round-headed blind arches.
        mb.box((2 * h, 0.55, 0.5), (0, -0.42, 0.25), m["lime_dark"])
        moulding(mb, [(0.0, 0.0), (0.1, 0.0), (0.1, 0.08), (0.0, 0.12)], -h, h, -0.15, 0.5, m["lime"])
        for q in range(3):
            cx = -h + (q + 0.5) * (2 * h / 3)
            for sx in (-1, 1):
                mb.lathe([(0.08, 0.0), (0.08, 1.6)], (cx + sx * 0.82, -0.62, 0.5), m["lime"], 8)
            for a in range(5):
                t0 = math.pi * a / 5
                t1 = math.pi * (a + 1) / 5
                p0 = Vector((cx + math.cos(t0) * 0.82, -0.62, 2.1 + math.sin(t0) * 0.82))
                p1 = Vector((cx + math.cos(t1) * 0.82, -0.62, 2.1 + math.sin(t1) * 0.82))
                mb.limb(p0, p1, 0.08, 0.08, m["lime"], segs=5)
        # Blind tracery: twin lancets with a mullion and an oculus, set into the recess back.
        for sx in (-1, 1):
            ll, la, lr = pointed(1.05, 6.0, 1.3, 10)
            mb.prism([(sx * 1.25 + x, z) for (x, z) in (ll + lr[1:] + [(1.05, 3.2), (-1.05, 3.2)])], 0.12, (0, -0.68, 0), m["slate"])
            for (x, z) in (ll + lr[1:])[::2]:
                pass
        mb.lathe([(0.11, 0.0), (0.11, 3.6)], (0, -0.6, 3.2), m["lime"], 8)
        for sx in (-1.0, 0.0, 1.0):
            mb.lathe([(0.09, 0.0), (0.09, 3.2)], (sx * 2.38, -0.6, 3.2), m["lime"], 8)
        mb.torus(0.62, 0.09, (0, -0.6, 8.9), m["lime"], rot=(90, 0, 0), segs=20, sides=6)
        mb.lathe([(0.55, 0.0), (0.55, 0.1)], (0, -0.68, 8.9), m["slate"], 16, rot=(90, 0, 0))
        for q in range(4):     # quatrefoil lobes inside the oculus
            a = math.pi * 0.5 * q + math.pi * 0.25
            mb.torus(0.2, 0.04, (math.cos(a) * 0.26, -0.6, 8.9 + math.sin(a) * 0.26), m["lime"], rot=(90, 0, 0), segs=12, sides=4)
    # The opening's frame: voussoirs and jambs, then the hood moulding.
    voussoirs(mb, h, spring, 0.52, 0.06, 0.26, m["lime"], m["lime_dark"], n=17)
    hood(mb, h, spring, 0.52, 0.2, m["lime"])
    # Plinth, string course, clerestory band and corbelled cornice.
    moulding(mb, CYMA, -W / 2, -h - 0.52, 0.0, 0.0, m["lime_dark"])
    moulding(mb, CYMA, h + 0.52, W / 2, 0.0, 0.0, m["lime_dark"])
    moulding(mb, STRING, -W / 2, W / 2, 0.0, 11.9, m["lime"])
    for q in range(4):
        x = -3.6 + q * 2.4
        mb.lathe([(0.42, 0.0), (0.42, 0.12)], (x, 0.02, 12.75), m["slate"], 16, rot=(90, 0, 0))
        for a in range(4):
            an = math.pi * 0.5 * a
            mb.torus(0.2, 0.05, (x + math.cos(an) * 0.2, 0.08, 12.75 + math.sin(an) * 0.2), m["lime"], rot=(90, 0, 0), segs=8, sides=4)
    moulding(mb, CORNICE, -W / 2, W / 2, 0.0, 13.38, m["lime"])
    for q in range(8):
        x = -4.375 + q * 1.25
        mb.box((0.34, 0.32, 0.2), (x, 0.16, 13.28), m["lime_dark"])
        mb.box((0.28, 0.2, 0.18), (x, 0.1, 13.1), m["lime_dark"])
    pier(mb, -W / 2, m["lime"], m["lime"])
    return finish(mb, name)


def pier_piece():
    reset()
    m = mats()
    mb = MB()
    pier(mb, 0.0, m["lime"], m["lime"])
    moulding(mb, CYMA, -1.0, 1.0, 0.0, 0.0, m["lime_dark"])
    return finish(mb, "sv_pier")


def arch_z(u, h=5.0, k=1.15, flat=0.86):
    """Pointed profile across a 10 m span, flattened: height at u in [-h, h]."""
    R = k * h
    cx = -h + R
    uu = -abs(u)
    return math.sqrt(max(R * R - (uu - cx) ** 2, 0.0)) * flat


def vault():
    reset()
    m = mats()
    mb = MB()
    # Webbing: a groin surface z = min(zx, zy), built as a grid (faces point down into the room).
    n = 14
    bm = bmesh.new()
    vs = []
    for j in range(n + 1):
        row = []
        for i in range(n + 1):
            x = -5 + 10 * i / n
            y = -5 + 10 * j / n
            z = min(arch_z(x), arch_z(y))
            row.append(bm.verts.new((x, y, z)))
        vs.append(row)
    for j in range(n):
        for i in range(n):
            bm.faces.new([vs[j][i], vs[j][i + 1], vs[j + 1][i + 1], vs[j + 1][i]])
    me = bpy.data.meshes.new("web")
    bm.to_mesh(me)
    bm.free()
    web = bpy.data.objects.new("web", me)
    bpy.context.scene.collection.objects.link(web)
    web.data.materials.append(m["ashlar"])
    sol = web.modifiers.new("s", "SOLIDIFY")
    sol.thickness = 0.3
    sol.offset = 1.0
    # Ribs: diagonals, transverse/wall ribs on the four edges; roll mouldings with a fillet.
    def rib(fn, r=0.22):
        pts = [fn(-5 + 10 * t / 14) for t in range(15)]
        for i in range(14):
            mb.limb(pts[i], pts[i + 1], r, r, m["lime"], segs=7)
            mb.limb(pts[i] - Vector((0, 0, 0.16)), pts[i + 1] - Vector((0, 0, 0.16)), r * 0.55, r * 0.55, m["lime_dark"], segs=5)
    rib(lambda s: Vector((s, s, arch_z(s) - 0.05)))
    rib(lambda s: Vector((s, -s, arch_z(s) - 0.05)))
    for e in (-4.85, 4.85):
        rib(lambda s, e=e: Vector((s, e, arch_z(s) - 0.05)), 0.2)
        rib(lambda s, e=e: Vector((e, s, arch_z(s) - 0.05)), 0.2)
    # Boss at the crown: a carved rosette.
    top = arch_z(0.0) - 0.25
    mb.lathe([(0.0, 0.0), (0.5, 0.05), (0.62, 0.3), (0.45, 0.5), (0.0, 0.55)], (0, 0, top - 0.5), m["lime"], 16)
    for q in range(8):
        a = math.tau * q / 8
        mb.ball(0.2, (math.cos(a) * 0.52, math.sin(a) * 0.52, top - 0.42), m["lime"], scale=(1.4, 0.8, 0.6), segs=8, rings=6)
    mb.ball(0.18, (0, 0, top - 0.55), m["bronze"], segs=10, rings=8)
    ribs = mb.build("ribs")
    return finish_objs([web, ribs], "sv_vault")


def dais():
    reset()
    m = mats()
    mb = MB()
    for (r, z0, hgt) in ((7.0, 0.0, 0.16), (6.0, 0.16, 0.16)):
        mb.lathe([(r, 0.0), (r, hgt - 0.05), (r - 0.05, hgt), (r - 0.12, hgt)], (0, 0, z0), m["lime_dark"], 8, rot=(0, 0, 22.5))
        mb.lathe([(r - 0.12, 0.0), (r - 0.12, 0.02)], (0, 0, z0 + hgt), m["lime"], 8, rot=(0, 0, 22.5))
    # Front frieze (+Y faces the room): seven blades in relief on a panel.
    mb.box((7.6, 0.25, 0.6), (0, 5.4, 0.62), m["lime"])
    moulding(mb, [(0.0, 0.0), (0.12, 0.0), (0.12, 0.08), (0.0, 0.1)], -3.9, 3.9, 5.52, 0.92, m["lime_dark"])
    for q in range(7):
        x = -3.0 + q * 1.0
        mb.prism([(-0.05, 0.36), (0.05, 0.36), (0.035, 0.82), (0.0, 0.9), (-0.035, 0.82)], 0.05, (x, 5.56, 0), m["bronze"])
        mb.box((0.26, 0.05, 0.04), (x, 5.56, 0.38), m["bronze"])
    # Braziers on tripods.
    for sx in (-1, 1):
        c = Vector((sx * 4.6, 3.6, 0.32))
        for q in range(3):
            a = math.tau * q / 3 + 0.5
            mb.limb(c + Vector((math.cos(a) * 0.55, math.sin(a) * 0.55, 0.0)), c + Vector((math.cos(a) * 0.2, math.sin(a) * 0.2, 1.05)), 0.05, 0.035, m["bronze_dark"], segs=6)
        mb.lathe([(0.15, 0.0), (0.5, 0.18), (0.62, 0.38), (0.58, 0.42)], c + Vector((0, 0, 1.0)), m["bronze"], 16)
        mb.lathe([(0.5, 0.0), (0.0, 0.08)], c + Vector((0, 0, 1.34)), m["ember"], 12)
    return finish(mb, "sv_dais")


def medallion():
    reset()
    m = mats()
    mb = MB()
    # Slate border band and bronze rim.
    mb.lathe([(7.4, 0.0), (7.4, 0.02), (6.95, 0.02), (6.95, 0.0)], (0, 0, 0), m["slate"], 64, smooth=False)
    mb.torus(6.92, 0.05, (0, 0, 0.03), m["bronze"], segs=72, sides=5)
    # Segmented stone field (28 sectors in two tones, with joints).
    ns = 28
    for q in range(ns):
        a0 = math.tau * (q + 0.04) / ns
        a1 = math.tau * (q + 0.96) / ns
        poly = []
        for t in range(7):
            a = a0 + (a1 - a0) * t / 6
            poly.append((math.cos(a) * 6.85, math.sin(a) * 6.85))
        for t in range(7):
            a = a1 + (a0 - a1) * t / 6
            poly.append((math.cos(a) * 3.5, math.sin(a) * 3.5))
        bm = bmesh.new()
        bot = [bm.verts.new((x, y, 0.0)) for (x, y) in poly]
        top = [bm.verts.new((x, y, 0.035)) for (x, y) in poly]
        bm.faces.new(top)
        for i in range(len(poly)):
            j = (i + 1) % len(poly)
            bm.faces.new([bot[i], bot[j], top[j], top[i]])
        mb._merge(bm, __import__("mathutils").Matrix.Identity(4), m["lime"] if q % 2 else m["lime_dark"])
    # Eight bronze rays, the eighth (north) broken short with its pieces scattered.
    for q in range(8):
        a = math.tau * q / 8 + math.pi * 0.5
        d = Vector((math.cos(a), math.sin(a), 0))
        if q == 0:
            for (r0, r1, off) in ((3.6, 4.6, 0.0), (4.9, 5.3, 0.12), (5.6, 5.8, -0.18)):
                mb.limb(d * r0 + Vector((off, 0, 0.06)), d * r1 + Vector((off, 0, 0.06)), 0.1, 0.08, m["bronze_dark"], segs=4)
            continue
        mb.prism([(-0.16, 0.0), (0.16, 0.0), (0.0, 3.2)], 0.07, (d.x * 3.5, d.y * 3.5, 0.035), m["bronze"], rot=(90, 0, math.degrees(a) + 90))
    # Mechanism ring: toothed bronze with seven pawls.
    mb.torus(3.15, 0.12, (0, 0, 0.08), m["bronze"], segs=56, sides=6)
    for q in range(42):
        a = math.tau * q / 42
        mb.box((0.12, 0.2, 0.1), (math.cos(a) * 3.35, math.sin(a) * 3.35, 0.06), m["bronze_dark"], rot=(0, 0, math.degrees(a)))
    for q in range(7):
        a = math.tau * q / 7 - math.pi * 0.5
        mb.prism([(-0.18, 0.0), (0.18, 0.0), (0.06, 0.7), (-0.06, 0.7)], 0.12, (math.cos(a) * 2.6, math.sin(a) * 2.6, 0.06), m["iron"], rot=(90, 0, math.degrees(a) + 90))
        mb.ball(0.1, (math.cos(a) * 2.55, math.sin(a) * 2.55, 0.14), m["bronze"], segs=8, rings=5)
    # Central seal: a slate disc, a raised seven-point star, the boss.
    mb.lathe([(2.4, 0.0), (2.4, 0.06), (2.3, 0.08), (0.0, 0.08)], (0, 0, 0), m["slate"], 48)
    star = []
    for q in range(14):
        a = math.tau * q / 14 + math.pi * 0.5
        r = 2.1 if q % 2 == 0 else 0.95
        star.append((math.cos(a) * r, math.sin(a) * r))
    bm = bmesh.new()
    bot = [bm.verts.new((x, y, 0.08)) for (x, y) in star]
    top = [bm.verts.new((x, y, 0.13)) for (x, y) in star]
    bm.faces.new(top)
    for i in range(len(star)):
        j = (i + 1) % len(star)
        bm.faces.new([bot[i], bot[j], top[j], top[i]])
    mb._merge(bm, __import__("mathutils").Matrix.Identity(4), m["bronze"])
    mb.lathe([(0.55, 0.0), (0.5, 0.06), (0.3, 0.12), (0.0, 0.14)], (0, 0, 0.13), m["bronze"], 24)
    # Chains running from the ring into slots in the floor.
    for q in range(4):
        a = math.tau * q / 4 + math.pi * 0.25
        for li in range(6):
            r = 3.55 + li * 0.2
            mb.torus(0.09, 0.025, (math.cos(a) * r, math.sin(a) * r, 0.05), m["iron"], rot=(90 * (li % 2), 0, math.degrees(a)), segs=10, sides=4)
        mb.box((0.5, 0.16, 0.02), (math.cos(a) * 4.85, math.sin(a) * 4.85, 0.04), m["slate"], rot=(0, 0, math.degrees(a)))
    return finish(mb, "sv_medallion")


# ------------------------------------------------------------------------- finish and bake -----
def finish(mb, name):
    ob = mb.build(name)
    return finish_objs([ob], name)


BEVEL_W = 0.035   # set to 0 for small instanced pieces (the bevel roughly triples triangles)


def finish_objs(objs, name):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
        bpy.context.view_layer.objects.active = o
    bpy.ops.object.join()
    ob = bpy.context.active_object
    ob.name = name
    for md in list(ob.modifiers):
        bpy.ops.object.modifier_apply(modifier=md.name)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.remove_doubles(threshold=0.0005)
    bpy.ops.object.mode_set(mode="OBJECT")
    if BEVEL_W > 0.0:
        bev = ob.modifiers.new("bevel", "BEVEL")
        bev.width = BEVEL_W
        bev.segments = 1
        bev.limit_method = "ANGLE"
        bev.angle_limit = math.radians(50)
        bev.harden_normals = False
        bpy.ops.object.modifier_apply(modifier="bevel")
    bpy.ops.object.shade_auto_smooth(angle=math.radians(40)) if hasattr(bpy.ops.object, "shade_auto_smooth") else None
    weather(ob)
    tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(BLEND, name + ".blend"))
    path = os.path.join(OUT, name + ".glb")
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    kw = dict(filepath=path, export_format="GLB", use_selection=True, export_apply=True, export_yup=True,
              export_animations=False, export_materials="EXPORT")
    try:
        bpy.ops.export_scene.gltf(export_vertex_color="ACTIVE", **kw)
    except TypeError:
        bpy.ops.export_scene.gltf(export_colors=True, **kw)
    print("SANCTUM_V2", name, "tris", tris, os.path.getsize(path))
    return ob


def weather(ob):
    """R = baked AO, G = edge exposure (convexity), B = damp (near the bottom)."""
    me = ob.data
    attr = me.color_attributes.new("Col", "BYTE_COLOR", "POINT")
    me.color_attributes.active_color = attr
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.samples = 24
    sc.render.bake.target = "VERTEX_COLORS"
    sc.world = sc.world or bpy.data.worlds.new("w")
    ao = None
    try:
        bpy.ops.object.bake(type="AO")
        ao = [max(0.0, min(1.0, attr.data[i].color[0])) for i in range(len(me.vertices))]
    except Exception as e:      # no bake (headless GPU issues): flat AO
        print("SANCTUM_V2 bake skipped", e)
    zmin = min(v.co.z for v in me.vertices)
    nbr = [[] for _ in me.vertices]
    for e in me.edges:
        a, b = e.vertices
        nbr[a].append(b)
        nbr[b].append(a)
    for i, v in enumerate(me.vertices):
        conv = 0.0
        if nbr[i]:
            for j in nbr[i]:
                d = me.vertices[j].co - v.co
                ln = d.length
                if ln > 1e-5:
                    conv += d.dot(v.normal) / ln
            conv /= len(nbr[i])
        wear = max(0.0, min(1.0, -conv * 3.0))
        damp = max(0.0, min(1.0, 1.0 - (v.co.z - zmin) / 1.4))
        a = ao[i] if ao else 1.0
        attr.data[i].color = (0.35 + 0.65 * a, wear, damp, 1.0)


def blade_plinth():
    """Trial pillar plinth: moulded base, a dado with an inset name panel on each face, a
    corniced cap and a socket block the founder's sword is planted in."""
    reset()
    m = mats()
    mb = MB()
    def square(r, z0, z1, mat):
        mb.box((2 * r, 2 * r, z1 - z0), (0, 0, (z0 + z1) * 0.5), mat)
    square(1.8, 0.0, 0.32, m["lime_dark"])
    square(1.68, 0.32, 0.42, m["lime"])
    mb.lathe([(1.66 * 1.414, 0.0), (1.56 * 1.414, 0.1)], (0, 0, 0.42), m["lime"], 4, rot=(0, 0, 45), smooth=False)
    square(1.5, 0.5, 1.72, m["ashlar"])
    for q in range(4):
        a = q * 90.0
        ca, sa = math.cos(math.radians(a)), math.sin(math.radians(a))
        # inset panel frame (raised border) and the recessed field
        mb.box((2.3, 0.08, 0.95), (ca * 1.52 + 0, sa * 1.52, 1.11), m["lime"], rot=(0, 0, a + 90))
        mb.box((2.05, 0.06, 0.72), (ca * 1.55, sa * 1.55, 1.11), m["slate"], rot=(0, 0, a + 90))
    mb.lathe([(1.56 * 1.414, 0.0), (1.72 * 1.414, 0.14), (1.72 * 1.414, 0.26), (1.62 * 1.414, 0.3)], (0, 0, 1.72), m["lime"], 4, rot=(0, 0, 45), smooth=False)
    square(1.1, 2.02, 2.32, m["lime_dark"])
    square(0.82, 2.32, 2.46, m["lime"])
    for q in range(4):       # corner volutes
        a = math.radians(45 + q * 90)
        mb.ball(0.18, (math.cos(a) * 2.2, math.sin(a) * 2.2, 1.9), m["lime"], scale=(1.0, 1.0, 0.8), segs=8, rings=5)
    return finish(mb, "sv_blade_plinth")


JOBS = {
    "sv_blade_plinth": blade_plinth,
    "sv_bay": lambda: bay("sv_bay"),
    "sv_bay_door": lambda: bay("sv_bay_door", True),
    "sv_pier": pier_piece,
    "sv_vault": vault,
    "sv_dais": dais,
    "sv_medallion": medallion,
}
if __name__ == "__main__":
    for k, f in JOBS.items():
        if ONLY is None or k in ONLY:
            f()
    print("SANCTUM_V2_DONE")
