"""Guardian's Sanctum v3: the Sworn Architecture of the Order (docs/SANCTUM_ARCHITECTURE_CONCEPT.md).

  blender -b --factory-startup --python tools/blender/build_sanctum_v3.py -- [out_dir] [only,...]

Out: assets/environments/sanctuary_monuments/sv3_*.glb (sources: assets/blender_sources/sanctum_v3/).
Blender axes: X along the wall, +Y out of the wall into the room, Z up. Wall pieces have their
front plane at Y = 0 and are 1.3 m deep (they fill the space in front of the old kit walls).

Signature forms: the blade arch (steep lancet, radius 1.6 x half-span, crossguard imposts at the
springing), the sheathed pier (chamfered core with a fuller groove, heptagonal pommel capital),
sevenfold geometry, and one Roman coffered barrel vault over Gothic walls.
"""
import importlib.util
import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Vector, noise

HERE = os.path.dirname(os.path.abspath(__file__))
_spec = importlib.util.spec_from_file_location("sv2", os.path.join(HERE, "build_sanctum_v2.py"))
v2 = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(v2)
MB, material, reset = v2.MB, v2.material, v2.reset
pointed, voussoirs, hood, moulding = v2.pointed, v2.voussoirs, v2.hood, v2.moulding
CYMA, STRING, CORNICE = v2.CYMA, v2.STRING, v2.CORNICE

ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = ARGS[0] if ARGS else os.path.join(HERE, "..", "..", "assets", "environments", "sanctuary_monuments")
ONLY = ARGS[1].split(",") if len(ARGS) > 1 else None
BLEND = os.path.join(HERE, "..", "..", "assets", "blender_sources", "sanctum_v3")
os.makedirs(OUT, exist_ok=True)
os.makedirs(BLEND, exist_ok=True)
v2.OUT, v2.BLEND = OUT, BLEND

D = 1.3          # wall piece depth
K = 1.6          # blade arch: radius / half-span
HW = 13.6        # half-width of the hall between the wall fronts
VF = 5.78        # vault rise above the springing (13.82 m)
VR = (HW * HW + VF * VF) / (2 * VF)
VZC = VF - VR    # vault circle centre relative to the springing
VTH = math.asin(HW / VR)


def mats3():
    m = v2.mats()
    m.update({
        "wax": material("sv_wax", "#d9cdb2", 0.55),
        "flame": material("sv_flame", "#ffb860", 0.5, 0.0, "#ffa448", 6.0),
        "glass": material("sv_glass", "#1c232c", 0.25, 0.0, "#9ab8e2", 1.3),
        "root": material("sv_root", "#4a3c2e", 0.9),
        "floor": material("sv_floor", "#a89e8b", 0.62),
        "grout": material("sv_grout", "#2a2521", 0.95),
    })
    return m


# --------------------------------------------------------------------------- geometry helpers --
def arch_curve(h, spring, k=K, n=12, cx=0.0):
    left, apex, right = pointed(h, spring, k, n)
    return [(cx + x, z) for (x, z) in left + right[1:]], apex


def arch_poly(cx, h, spring, k, bottom, n=12):
    curve, _ = arch_curve(h, spring, k, n, cx)
    return [(cx - h, bottom)] + curve + [(cx + h, bottom)]


def rect(x0, x1, z0, z1):
    return [(x0, z0), (x1, z0), (x1, z1), (x0, z1)]


def circle(cx, cz, r, n=28):
    return [(cx + r * math.cos(math.tau * i / n), cz + r * math.sin(math.tau * i / n)) for i in range(n)]


def prism_obj(poly, y0, y1, mat, name="slab"):
    bm = bmesh.new()
    back = [bm.verts.new((x, y0, z)) for x, z in poly]
    front = [bm.verts.new((x, y1, z)) for x, z in poly]
    bm.faces.new(front)
    bm.faces.new(list(reversed(back)))
    n = len(poly)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new([back[i], back[j], front[j], front[i]])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    if mat is not None:
        me.materials.append(mat)
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def cut(ob, polys, y0, y1):
    """Boolean-subtract prisms of each outline (through y0..y1) from ob."""
    cutters = []
    for i, p in enumerate(polys):
        c = prism_obj(p, y0 - 0.4, y1 + 0.4, None, "cutter")
        md = ob.modifiers.new("b%d" % i, "BOOLEAN")
        md.operation = "DIFFERENCE"
        try:
            md.solver = "EXACT"
        except TypeError:
            pass
        md.object = c
        cutters.append(c)
    bpy.context.view_layer.objects.active = ob
    for md in list(ob.modifiers):
        bpy.ops.object.modifier_apply(modifier=md.name)
    for c in cutters:
        bpy.data.objects.remove(c, do_unlink=True)
    return ob


def zprism(mb, outline_xy, z0, z1, mat):
    """Extrude a plan outline [(x, y)] vertically from z0 to z1."""
    mb.prism([(x, -y) for (x, y) in outline_xy], z1 - z0, (0, 0, (z0 + z1) * 0.5), mat, rot=(90, 0, 0))


def chain(mb, pts, r, mat, segs=6):
    for i in range(len(pts) - 1):
        mb.limb(pts[i], pts[i + 1], r, r, mat, segs=segs)


def curve_pts(curve, y):
    return [Vector((x, y, z)) for (x, z) in curve]


def crossguard(mb, x_inner, side, z, y, mat, length=1.15, depth=0.5):
    """The Order's impost: a crossguard-shaped block at an arch's springing."""
    s = side
    pts = [(x_inner - s * 0.05, z - 0.3), (x_inner + s * (length - 0.2), z - 0.3), (x_inner + s * length, z - 0.15),
           (x_inner + s * (length - 0.2), z), (x_inner - s * 0.05, z)]
    if s < 0:
        pts = list(reversed(pts))
    mb.prism(pts, depth, (0, y, 0), mat)


def candle(mb, m, x, y, z, r, h):
    mb.lathe([(r * 1.7, 0.0), (r * 1.55, 0.012), (0.0, 0.016)], (x, y, z), m["wax"], 8)
    mb.lathe([(r, 0.0), (r, h), (r * 0.78, h + 0.015)], (x, y, z), m["wax"], 8)
    mb.lathe([(r * 0.42, 0.0), (r * 0.5, 0.02), (0.0, 0.075)], (x, y, z + h + 0.012), m["flame"], 6)


def blade_outline(length, width, guard, grip=0.55):
    """A planted sword seen face-on: tip at z = 0, pommel on top."""
    w, g = width * 0.5, guard * 0.5
    zg = length
    pts = [(0.0, 0.0), (w, length * 0.12), (w, zg), (g, zg), (g + 0.12, zg + 0.07), (g, zg + 0.14),
           (0.07, zg + 0.14), (0.07, zg + 0.14 + grip), (0.15, zg + 0.2 + grip), (0.15, zg + 0.38 + grip),
           (0.0, zg + 0.46 + grip)]
    left = [(-x, z) for (x, z) in reversed(pts[1:-1])]
    return pts + left


# ----------------------------------------------------------------------------------- the bays --
def bay3(name, W, kind, style=None, relief=None):
    """style: {"k": arch ratio, "alt": two-tone voussoirs, "impost": "guard" | "block",
    "hood": bool}. relief(mb, objs, m, h, hr) carves the niche back instead of the blade."""
    st = {"k": K, "alt": True, "impost": "guard", "hood": True}
    st.update(style or {})
    KB = st["k"]
    reset()
    m = mats3()
    mb = MB()
    rng = random.Random(hash(name) & 0xffff)
    hw = W * 0.5
    if W < 6:
        h, sp = 1.25, 2.6
    elif W < 8:
        h, sp = 1.9, 3.1
    else:
        h, sp = 2.6, 3.3
    _, apex = arch_curve(h, sp, KB)
    polys = [arch_poly(0.0, h, sp, KB, -1.0)]
    npairs = max(1, int(round(W / 3.2)))
    tri = []
    for i in range(npairs):
        cx = -hw + (i + 0.5) * W / npairs
        for s in (-1, 1):
            tri.append(cx + s * 0.42)
            polys.append(arch_poly(cx + s * 0.42, 0.34, 8.8, 1.7, 8.2))
    ncl = 1 if W < 11 else 2
    cls = [-hw + (i + 0.5) * W / ncl for i in range(ncl)]
    for cx in cls:
        polys.append(arch_poly(cx, 0.5, 11.55, 1.7, 10.95))
    wall = prism_obj(rect(-hw, hw, 0.0, 13.2), -D, 0.0, m["ashlar"], name + "_wall")
    cut(wall, polys, -D, 0.0)
    objs = [wall]
    # Backs: the niche (or tracery or door) back, the dark behind the triforium, clerestory glass.
    back_mat = m["slate"] if kind == "tracery" else m["ashlar"]
    if kind == "door":
        door = prism_obj(rect(-h - 0.2, h + 0.2, 0.0, apex + 0.25), -D - 0.12, -D, m["ashlar"], name + "_doorback")
        cut(door, [arch_poly(0.0, 1.6, 3.2, 1.4, -1.0)], -D - 0.12, -D)
        objs.append(door)
    else:
        mb.box((2 * h + 0.4, 0.12, apex + 0.25), (0, -D - 0.06, (apex + 0.25) * 0.5), back_mat)
    mb.box((W, 0.1, 1.5), (0, -D - 0.05, 8.85), m["slate"])
    for cx in cls:
        mb.box((1.3, 0.06, 1.7), (cx, -D - 0.04, 11.75), m["glass"])
    # Arcade: two orders of voussoirs, a hood, crossguard imposts.
    voussoirs(mb, h, sp, 0.45 if h > 2 else 0.32, 0.07, 0.24, m["lime"], m["lime_dark"] if st["alt"] else None, n=17 if h > 2 else 11, k=KB)
    t = 0.28 if h > 2 else 0.2
    ki = (KB * h - t) / (h - t)
    voussoirs(mb, h - t, sp, t, -0.55, 0.3, m["lime_dark"], None, n=13 if h > 2 else 9, k=ki)
    if st["hood"]:
        hood(mb, h, sp, 0.45 if h > 2 else 0.32, 0.2, m["lime"], k=KB)
    band = 0.45 if h > 2 else 0.32
    for s in (-1, 1):
        if st["impost"] == "guard":
            crossguard(mb, s * (h + band), s, sp, 0.14, m["lime"], 0.9 if h > 2 else 0.55)
        else:
            mb.box((band + 0.5, 0.5, 0.34), (s * (h + band * 0.5 + 0.1), 0.14, sp - 0.17), m["lime_dark"])
            mb.ball(0.16, (s * (h + band + 0.35), 0.3, sp - 0.17), m["lime"], segs=8, rings=5)
    # Plinth, string courses, cornice and corbels.
    moulding(mb, CYMA, -hw, -h - band, 0.0, 0.0, m["lime_dark"])
    moulding(mb, CYMA, h + band, hw, 0.0, 0.0, m["lime_dark"])
    moulding(mb, STRING, -hw, hw, 0.0, 7.85, m["lime"])
    moulding(mb, STRING, -hw, hw, 0.0, 10.55, m["lime"])
    moulding(mb, CORNICE, -hw, hw, 0.0, 13.2, m["lime"])
    nc = max(2, int(W / 1.25))
    for q in range(nc):
        x = -hw + (q + 0.5) * W / nc
        mb.box((0.34, 0.32, 0.2), (x, 0.16, 13.1), m["lime_dark"])
    # Triforium: colonnettes, rolls round each light, a containing hood over each pair.
    for i in range(npairs):
        cx = -hw + (i + 0.5) * W / npairs
        mb.lathe([(0.075, 0.0), (0.075, 0.62)], (cx, -0.3, 8.2), m["lime"], 8)
        mb.lathe([(0.13, 0.0), (0.16, 0.08), (0.16, 0.12)], (cx, -0.3, 8.82), m["lime"], 8)
        c2, _ = arch_curve(0.98, 8.8, 1.5, 10, cx)
        chain(mb, curve_pts(c2, 0.05), 0.06, m["lime"])
        for s in (-1, 1):
            c1, _ = arch_curve(0.4, 8.8, 1.7 * 0.34 / 0.4, 8, cx + s * 0.42)
            chain(mb, curve_pts(c1, 0.03), 0.045, m["lime"], 5)
    for cx in cls:
        c1, _ = arch_curve(0.58, 11.55, 1.7 * 0.5 / 0.58, 10, cx)
        chain(mb, curve_pts(c1, 0.04), 0.055, m["lime"], 5)
        mb.box((1.3, 0.34, 0.12), (cx, 0.1, 10.9), m["lime"])
    hr = h / 2.6
    if kind in ("niche", "tower"):
        # A deep candle niche: a worn ledge on corbels, the founders' candles, a blade in relief.
        mb.box((2 * h - 0.3, 0.46, 0.12), (0, -D + 0.23, 1.0), m["lime_dark"])
        for s in (-1, 1):
            mb.box((0.22, 0.34, 0.28), (s * (h - 0.6), -D + 0.17, 0.8), m["lime_dark"])
        for q in range(int(7 + 6 * hr)):
            x = rng.uniform(-h + 0.4, h - 0.4)
            candle(mb, m, x, -D + rng.uniform(0.1, 0.38), 1.06, rng.uniform(0.035, 0.065), rng.uniform(0.08, 0.36))
        if relief is not None:
            relief(mb, objs, m, h, hr)
        else:
            L = 3.8 * hr
            mb.prism(blade_outline(L, 0.32 * hr, 1.6 * hr, 0.5 * hr), 0.1, (0, -D + 0.05, 1.32), m["lime"])
            mb.box((0.05, 0.03, L * 0.7), (0, -D + 0.11, 1.32 + L * 0.55), m["slate"])
    elif kind == "tracery":
        # Seven lights of graded height rising to the centre: a fan of planted swords in stone.
        hi = h - t
        plate_poly = arch_poly(0.0, hi, sp, ki, 0.9)
        if relief is not None:
            relief(mb, objs, m, h, hr)
        plate = prism_obj(plate_poly, -1.05, -0.8, m["lime"], name + "_tracery")
        lights = []
        for i in range(7):
            cx = (i - 3) * 0.58
            spi = 4.2 + 1.3 * (1.0 - abs(i - 3) / 3.0)
            lights.append(arch_poly(cx, 0.22, spi * hr if hr < 1 else spi, 2.0, 1.25))
        lights.append(circle(0.0, 6.45 if hr >= 1 else 6.45 * hr, 0.28, 20))
        cut(plate, lights, -1.05, -0.8)
        objs.append(plate)
        mb.box((2 * h - 0.6, 0.5, 0.45), (0, -D + 0.5, 0.225), m["lime_dark"])
        mb.box((2 * h - 0.4, 0.6, 0.08), (0, -D + 0.5, 0.49), m["lime"])
    elif kind == "door":
        for o in range(3):
            ho = 1.6 + o * 0.3
            ko = (1.4 * 1.6 + o * 0.3) / ho
            voussoirs(mb, ho, 3.2, 0.3, -D + 0.15 + o * 0.17, 0.3, m["lime"], m["lime_dark"], n=11, k=ko)
        mb.box((3.6, 0.6, 0.16), (0, -D + 0.3, 0.08), m["lime_dark"])
    ob = mb.build(name + "_parts")
    return v2.finish_objs(objs + [ob], name)


def pier3():
    reset()
    m = mats3()
    mb = MB()
    pier_body(mb, m, 0.0, 1.0)
    ob = mb.build("pier")
    return v2.finish_objs([ob], "sv3_pier")


def pier_body(mb, m, px, s=1.0, top=13.82):
    """The sheathed pier: chamfered core with a fuller groove, engaged shafts, crossguard bands,
    a heptagonal pommel capital."""
    def sc(pts):
        return [(px + x * s, y * s) for (x, y) in pts]
    mb.box((2.0 * s, 1.35 * s, 0.5), (px, 0.675 * s, 0.25), m["lime_dark"])
    mb.box((1.86 * s, 1.25 * s, 0.12), (px, 0.625 * s, 0.56), m["lime"])
    core = [(-0.65, 0.0), (-0.65, 0.88), (-0.53, 1.0), (-0.14, 1.0), (-0.14, 0.88), (0.14, 0.88), (0.14, 1.0),
            (0.53, 1.0), (0.65, 0.88), (0.65, 0.0)]
    cap_z = top - 0.82
    zprism(mb, sc(core), 0.62, cap_z, m["lime"])
    for sx in (-1, 1):
        mb.lathe([(0.3 * s, 0.0), (0.3 * s, 0.1), (0.22 * s, 0.18)], (px + sx * 0.85 * s, 0.32 * s, 0.62), m["lime"], 10)
        mb.lathe([(0.2 * s, 0.0), (0.2 * s, cap_z - 0.62)], (px + sx * 0.85 * s, 0.32 * s, 0.62), m["ashlar"], 10)
    guard = [(-1.25, 0.0), (-1.25, 0.5), (-1.0, 1.14), (1.0, 1.14), (1.25, 0.5), (1.25, 0.0)]
    for zb in (3.0, 7.85, 10.55):
        zprism(mb, sc(guard), zb, zb + 0.3, m["lime_dark"])
    mb.lathe([(0.62 * s, 0.0), (0.8 * s, 0.18), (1.0 * s, 0.42), (1.02 * s, 0.5)], (px, 0.55 * s, cap_z), m["lime"], 7, rot=(0, 0, 12.86), smooth=False)
    mb.box((2.0 * s, 1.35 * s, 0.32), (px, 0.675 * s, top - 0.16), m["lime_dark"])


# ------------------------------------------------------------------------- north and south --
def lunette_poly(n=40):
    pts = [(-HW, 13.82)]
    for i in range(n + 1):
        u = -VTH + 2 * VTH * i / n
        pts.append((VR * math.sin(u), 13.82 + VZC + VR * math.cos(u)))
    pts.append((HW, 13.82))
    # drop duplicate endpoints
    out = []
    for p in pts:
        if not out or (abs(out[-1][0] - p[0]) > 1e-3 or abs(out[-1][1] - p[1]) > 1e-3):
            out.append(p)
    return out


def lunette(mb, m, objs, name, rose_r, glass, broken_ray=True):
    lun = prism_obj(lunette_poly(), -D, 0.0, m["ashlar"], name + "_lunette")
    cut(lun, [circle(0.0, 16.4, rose_r, 32)], -D, 0.0)
    objs.append(lun)
    # Wall rib following the vault, the rose ring, hub and seven blade spokes.
    arc = [Vector((VR * math.sin(u), 0.18, 13.82 + VZC + VR * math.cos(u))) for u in
           [-VTH + 2 * VTH * i / 36 for i in range(37)]]
    chain(mb, arc, 0.2, m["lime"], 8)
    mb.torus(rose_r, 0.2 * rose_r / 2.5, (0, 0.05, 16.4), m["lime"], rot=(90, 0, 0), segs=40, sides=8)
    hub = 0.6 * rose_r / 2.5
    mb.lathe([(hub, 0.0), (hub, 0.2), (hub * 0.6, 0.3), (0.0, 0.32)], (0, -0.1, 16.4), m["lime"], 7, rot=(-90, 0, 0), smooth=False)
    s = rose_r / 2.5
    for i in range(7):
        a = 360.0 * i / 7
        tip = 2.42 if not (broken_ray and i == 0) else 1.55
        out = [(-0.07, 0.62), (-0.07, 0.9), (-0.32, 0.9), (-0.36, 0.98), (-0.32, 1.06), (-0.12, 1.06), (-0.12, tip - 0.32),
               (0.0, tip), (0.12, tip - 0.32), (0.12, 1.06), (0.32, 1.06), (0.36, 0.98), (0.32, 0.9), (0.07, 0.9), (0.07, 0.62)]
        if broken_ray and i == 0:
            out[6] = (-0.12, tip - 0.1)
            out[7] = (0.02, tip)
            out[8] = (0.12, tip - 0.18)
        mb.prism([(x * s, z * s) for (x, z) in out], 0.16, (0, -0.02, 16.4), m["lime"], rot=(0, a, 0))
    back = m["glass"] if glass else m["slate"]
    mb.lathe([(rose_r + 0.1, 0.0), (rose_r + 0.1, 0.06), (0.0, 0.06)], (0, -D - 0.08, 16.4), back, 32, rot=(-90, 0, 0))


def screen():
    reset()
    m = mats3()
    mb = MB()
    objs = []
    front = prism_obj(rect(-HW, HW, 0.0, 13.2), -0.42, 0.0, m["ashlar"], "screen_front")
    cuts = [arch_poly(0.0, 3.4, 7.4, K, 2.6)]
    niches = [-11.6, -8.4, 8.4, 11.6]
    for x in niches:
        cuts.append(arch_poly(x, 1.25, 5.8, K, 0.9))
    for i in range(7):
        cuts.append(arch_poly((i - 3) * 0.92, 0.34, 1.7, K, 0.45))
    cut(front, cuts, -0.42, 0.0)
    back = prism_obj(rect(-HW, HW, 0.0, 13.2), -D, -0.42, m["ashlar"], "screen_back")
    lancets = [(0.0, 0.95, 8.6), (-2.2, 0.8, 7.4), (2.2, 0.8, 7.4)]
    cut(back, [arch_poly(x, hh, sp, 1.8, 3.0) for (x, hh, sp) in lancets] + [circle(0.0, 11.3, 0.55, 24)], -D, -0.42)
    objs += [front, back]
    mb.box((6.8, 0.06, 9.6), (0, -D - 0.05, 7.6), m["glass"])
    # The window group: voussoirs and hood, crossguards, rolls and shafts round each lancet.
    voussoirs(mb, 3.4, 7.4, 0.55, 0.07, 0.26, m["lime"], m["lime_dark"], n=21, k=K)
    hood(mb, 3.4, 7.4, 0.55, 0.22, m["lime"], k=K)
    for s in (-1, 1):
        crossguard(mb, s * 3.95, s, 7.4, 0.14, m["lime"], 0.95)
    for (x, hh, sp) in lancets:
        c1, _ = arch_curve(hh + 0.06, sp, 1.8 * hh / (hh + 0.06), 12, x)
        chain(mb, curve_pts(c1, -0.36), 0.075, m["lime"], 6)
        for s in (-1, 1):
            mb.lathe([(0.085, 0.0), (0.085, sp - 3.0)], (x + s * (hh + 0.06), -0.36, 3.0), m["lime"], 8)
    mb.torus(0.6, 0.07, (0, -0.36, 11.3), m["lime"], rot=(90, 0, 0), segs=24, sides=6)
    mb.box((6.9, 0.55, 0.22), (0, -0.2, 2.55), m["lime_dark"])
    # Blind wing niches with candle ledges; a base arcade of seven small arches.
    rng = random.Random(3)
    # voussoirs() builds about x = 0: each niche's dressing is its own object, moved into place.
    mb2 = MB()
    for x in niches:
        voussoirs(mb2, 1.25, 5.8, 0.3, 0.05, 0.2, m["lime"], m["lime_dark"], n=11, k=K)
        tmp = mb2.build("n")
        tmp.location.x = x
        objs.append(tmp)
        mb2 = MB()
        mb.box((2.2, 0.36, 0.1), (x, -0.24, 1.2), m["lime_dark"])
        for q in range(5):
            candle(mb, m, x + rng.uniform(-0.85, 0.85), -0.3 + rng.uniform(0.0, 0.18), 1.25, rng.uniform(0.035, 0.06), rng.uniform(0.08, 0.3))
    for i in range(7):
        c1, _ = arch_curve(0.4, 1.7, K * 0.34 / 0.4, 8, (i - 3) * 0.92)
        chain(mb, curve_pts(c1, 0.03), 0.05, m["lime"], 5)
    # Stepped buttress-piers flanking the window.
    for sx in (-1, 1):
        x = sx * 5.6
        zprism(mb, [(x - 0.8, 0.0), (x - 0.8, 1.5), (x + 0.8, 1.5), (x + 0.8, 0.0)], 0.0, 9.0, m["lime"])
        mb.prism([(x - 0.8, 9.0), (x + 0.8, 9.0), (x + 0.8, 9.6), (x - 0.8, 9.6)], 0.4, (0, 1.3, 0), m["lime_dark"], rot=(0, 0, 0))
        zprism(mb, [(x - 0.65, 0.0), (x - 0.65, 1.0), (x + 0.65, 1.0), (x + 0.65, 0.0)], 9.0, 13.2, m["lime"])
        for zb in (3.0, 7.85):
            zprism(mb, [(x - 1.0, 0.0), (x - 1.0, 1.2), (x - 0.8, 1.7), (x + 0.8, 1.7), (x + 1.0, 1.2), (x + 1.0, 0.0)], zb, zb + 0.3, m["lime_dark"])
        mb.box((1.9, 1.7, 0.5), (x, 0.85, 0.25), m["lime_dark"])
    moulding(mb, STRING, -HW, -4.0, 0.0, 7.85, m["lime"])
    moulding(mb, STRING, 4.0, HW, 0.0, 7.85, m["lime"])
    moulding(mb, CORNICE, -HW, HW, 0.0, 13.2, m["lime"])
    for q in range(22):
        mb.box((0.34, 0.32, 0.2), (-HW + (q + 0.5) * 2 * HW / 22, 0.16, 13.1), m["lime_dark"])
    lunette(mb, m, objs, "screen", 2.5, True)
    ob = mb.build("screen_parts")
    return v2.finish_objs(objs + [ob], "sv3_screen")


def south_lunette():
    reset()
    m = mats3()
    mb = MB()
    objs = []
    lunette(mb, m, objs, "south", 1.7, False, False)
    ob = mb.build("lun_parts")
    return v2.finish_objs(objs + [ob], "sv3_lunette")


def portal():
    """The Portal of Orders: five receding orders, each carved differently, a gable of seven
    planted blades, flanking buttresses with iron sconces."""
    reset()
    m = mats3()
    mb = MB()
    objs = []
    hw = 5.0
    sp = 5.4
    R4 = K * 1.7
    hs = [2.9 - i * 0.3 for i in range(5)]
    ys = [-i * 0.26 for i in range(5)]
    for i in range(5):
        y1 = ys[i]
        y0 = y1 - 0.26 if i < 4 else -D
        hi = hs[i]
        ki = (R4 + hi - 1.7) / hi
        slab = prism_obj(rect(-hw, hw, 0.0, 13.2), y0, y1, m["ashlar"], "portal_%d" % i)
        cut(slab, [arch_poly(0.0, hi, sp, ki, -1.0)], y0, y1)
        objs.append(slab)

    def kk(h):
        return (R4 + h - 1.7) / h

    # o0: crossguard voussoirs.
    voussoirs(mb, hs[0], sp, 0.38, 0.08, 0.2, m["lime"], m["lime_dark"], n=21, k=kk(hs[0]))
    # o1: a roll on shafts.
    c1, _ = arch_curve(hs[1] + 0.1, sp, kk(hs[1] + 0.1), 18)
    chain(mb, curve_pts(c1, ys[1] + 0.06), 0.12, m["lime"], 8)
    for s in (-1, 1):
        mb.lathe([(0.12, 0.0), (0.12, sp)], (s * (hs[1] + 0.1), ys[1] + 0.06, 0.0), m["lime"], 8)
    # o2: blade points (chevrons) pointing into the opening.
    c2, _ = arch_curve(hs[2] + 0.14, sp, kk(hs[2] + 0.14), 24)
    pts = [(-(hs[2] + 0.14), z) for z in [0.2 + 0.36 * q for q in range(15)]] + c2 + \
          [((hs[2] + 0.14), z) for z in [sp - 0.36 * q for q in range(1, 15)]]
    for i in range(1, len(pts) - 1):
        (x0, z0), (x1, z1) = pts[i - 1], pts[i + 1]
        tx, tz = x1 - x0, z1 - z0
        ln = math.hypot(tx, tz) or 1.0
        tx, tz = tx / ln, tz / ln
        nx, nz = -tz, tx
        px, pz = pts[i]
        if nx * (0.0 - px) + nz * (sp + 1.0 - pz) < 0:
            nx, nz = -nx, -nz
        tri = [(px - tx * 0.11, pz - tz * 0.11), (px + tx * 0.11, pz + tz * 0.11), (px + nx * 0.2, pz + nz * 0.2)]
        mb.prism(tri, 0.14, (0, ys[2] + 0.07, 0), m["lime"])
    # o3: beads.
    c3, _ = arch_curve(hs[3] + 0.1, sp, kk(hs[3] + 0.1), 30)
    beads = [(-(hs[3] + 0.1), z) for z in [0.3 + 0.24 * q for q in range(22)]] + c3 + \
            [((hs[3] + 0.1), z) for z in [sp - 0.24 * q for q in range(1, 22)]]
    for (x, z) in beads:
        mb.ball(0.07, (x, ys[3] + 0.05, z), m["lime"], segs=6, rings=4)
    # o4: plain chamfered voussoirs.
    voussoirs(mb, hs[4], sp, 0.24, ys[4] + 0.08, 0.18, m["lime_dark"], None, n=13, k=kk(hs[4]))
    # A continuous crossguard impost across all orders.
    for i in range(5):
        for s in (-1, 1):
            mb.box((0.44, 0.3, 0.26), (s * (hs[i] + 0.2), ys[i] + 0.1, sp + 0.13), m["lime_dark"])
    for s in (-1, 1):
        crossguard(mb, s * (hs[0] + 0.38), s, sp + 0.26, 0.12, m["lime"], 0.5)
    # Gable with seven planted blades.
    mb.prism([(-3.6, 9.8), (3.6, 9.8), (0.0, 13.0)], 0.3, (0, 0.15, 0), m["lime"])
    mb.prism([(-2.9, 10.05), (2.9, 10.05), (0.0, 12.45)], 0.1, (0, 0.34, 0), m["slate"])
    for i in range(7):
        hb = 0.5 + 1.5 * (1.0 - abs(i - 3) / 3.0)
        out = blade_outline(hb * 0.72, 0.16, 0.56, hb * 0.12)
        mb.prism(out, 0.08, ((i - 3) * 0.68, 0.42, 10.1 - 0.0), m["lime"])
    # Buttresses with sconces.
    for s in (-1, 1):
        x = s * 4.25
        zprism(mb, [(x - 0.65, 0.0), (x - 0.65, 1.1), (x + 0.65, 1.1), (x + 0.65, 0.0)], 0.0, 9.0, m["lime"])
        zprism(mb, [(x - 0.5, 0.0), (x - 0.5, 0.7), (x + 0.5, 0.7), (x + 0.5, 0.0)], 9.0, 13.2, m["lime"])
        for zb in (3.0, 7.85):
            zprism(mb, [(x - 0.8, 0.0), (x - 0.8, 1.1), (x - 0.6, 1.35), (x + 0.6, 1.35), (x + 0.8, 1.1), (x + 0.8, 0.0)], zb, zb + 0.3, m["lime_dark"])
        mb.box((1.5, 1.3, 0.5), (x, 0.65, 0.25), m["lime_dark"])
        mb.limb((x, 1.1, 3.7), (x, 1.6, 4.0), 0.05, 0.04, m["iron"], 6)
        mb.lathe([(0.1, 0.0), (0.28, 0.12), (0.3, 0.2)], (x, 1.65, 3.95), m["bronze"], 12)
        mb.lathe([(0.26, 0.0), (0.0, 0.05)], (x, 1.65, 4.13), m["ember"], 10)
    moulding(mb, CORNICE, -hw, hw, 0.0, 13.2, m["lime"])
    ob = mb.build("portal_parts")
    return v2.finish_objs(objs + [ob], "sv3_portal")


# --------------------------------------------------------------------------------- the vault --
def vault3(name, variant, lobes=0, keystone=False, blade_ring=False):
    """One 10 m bay of the coffered barrel vault. Springing at z = 0; spans x = +-13.6; the
    transverse rib sits at y = +5 (one bay end)."""
    reset()
    m = mats3()
    mb = MB()
    rng = random.Random(len(name))
    L = 2 * VTH * VR
    nu, nv = 13, 4
    du, dv = L / nu, 10.0 / nv

    def P(s, y, d):
        u = s / VR - VTH
        rr = VR + d
        return Vector((rr * math.sin(u), y, VZC + rr * math.cos(u)))

    def removed(s0, s1, y0, y1):
        cx = VR * math.sin((s0 + s1) * 0.5 / VR - VTH)
        cy = (y0 + y1) * 0.5
        if variant == "oculus":
            return math.hypot(cx, cy - 3.0) < 3.9
        if variant == "broken":
            return ((cx - 10.5) / 3.2) ** 2 + ((cy - 0.5) / 2.4) ** 2 < 1.0
        return False

    bm = bmesh.new()
    rings = [(0.0, 0.0), (0.14, 0.0), (0.14, 0.12), (0.3, 0.12), (0.3, 0.3)]
    centres = []
    for i in range(nu):
        for j in range(nv):
            s0, s1 = i * du, (i + 1) * du
            y0, y1 = -5.0 + j * dv, -5.0 + (j + 1) * dv
            if removed(s0, s1, y0, y1):
                continue
            sc, yc = (s0 + s1) * 0.5, (y0 + y1) * 0.5
            A = P(sc, yc, -3.0)
            vr = []
            for (ins, dd) in rings:
                vr.append([bm.verts.new(P(s0 + ins, y0 + ins, dd)), bm.verts.new(P(s1 - ins, y0 + ins, dd)),
                           bm.verts.new(P(s1 - ins, y1 - ins, dd)), bm.verts.new(P(s0 + ins, y1 - ins, dd))])
            fl = []
            for k in range(len(vr) - 1):
                a, b = vr[k], vr[k + 1]
                for e in range(4):
                    f = bm.faces.new([a[e], a[(e + 1) % 4], b[(e + 1) % 4], b[e]])
                    f.material_index = 0 if k < 2 else 1
                    fl.append(f)
            f = bm.faces.new(vr[-1])
            f.material_index = 1
            fl.append(f)
            for f in fl:
                f.normal_update()
                if f.normal.dot(A - f.calc_center_median()) < 0:
                    f.normal_flip()
            centres.append((sc, yc))
    me = bpy.data.meshes.new("coffers")
    bm.to_mesh(me)
    bm.free()
    me.materials.append(m["lime"])
    me.materials.append(m["ashlar"])
    cof = bpy.data.objects.new("coffers", me)
    bpy.context.scene.collection.objects.link(cof)
    for (sc, yc) in centres:
        u = sc / VR - VTH
        fold = (lambda a, z, n=lobes: 1.0 + 0.24 * math.cos(n * a)) if lobes else None
        mb.lathe([(0.0, 0.0), (0.34, -0.01), (0.4, -0.07), (0.3, -0.15), (0.12, -0.2), (0.0, -0.22)], tuple(P(sc, yc, 0.3)),
                 m["lime"], 21 if lobes else 14, fold, rot=(0, math.degrees(u), 0))
    # Transverse rib: voussoir blocks with a soffit roll.
    nb = 24
    for b in range(nb):
        s = (b + 0.5) * L / nb
        u = s / VR - VTH
        mb.box((L / nb * 0.965, 1.3, 0.9), tuple(P(s, 5.0, -0.45)), m["lime"] if b % 2 else m["lime_dark"], rot=(0, math.degrees(u), 0))
    chain(mb, [P(L * q / 30, 5.0, -0.93) for q in range(31)], 0.2, m["lime"], 8)
    if keystone:
        # The crown keystone of each rib carries a hanging heptagonal boss and a blade on each face.
        c = P(L * 0.5, 5.0, -0.6)
        mb.box((1.5, 1.7, 1.1), tuple(c), m["lime_dark"])
        mb.lathe([(0.55, 0.0), (0.6, -0.25), (0.42, -0.6), (0.2, -0.85), (0.0, -0.95)], tuple(c - Vector((0, 0, 0.55))), m["lime"], 7, smooth=False)
        for sy in (-1, 1):
            mb.prism([(x * 0.5, z * 0.5) for (x, z) in blade_outline(1.2, 0.3, 1.0, 0.4)], 0.06, (0, 5.0 + sy * 0.86, c.z - 0.5), m["lime"])
    if blade_ring and variant == "oculus":
        for q in range(7):
            a = math.tau * q / 7 + math.pi / 2
            out = blade_outline(1.25, 0.24, 0.7, 0.3)
            pts = [(math.cos(a) * (4.95 - z) - math.sin(a) * x, 3.0 + math.sin(a) * (4.95 - z) + math.cos(a) * x) for (x, z) in out]
            zprism(mb, pts, VF - 0.42, VF - 0.32, m["lime"])
    if variant == "oculus":
        mb.lathe([(3.0, 0.9), (3.0, -0.35), (4.95, -0.12), (4.95, 0.1), (3.0, 0.9)], (0, 3.0, VF), m["lime"], 48, cap=False)
        mb.torus(3.0, 0.1, (0, 3.0, VF - 0.38), m["bronze"], segs=48, sides=6)
        for q in range(0 if blade_ring else 14):
            a = math.tau * q / 14
            mb.box((1.8, 0.16, 0.16), (math.cos(a) * 3.95, 3.0 + math.sin(a) * 3.95, VF - 0.32), m["lime_dark"], rot=(0, 0, math.degrees(a)))
    if variant == "broken":
        for q in range(9):
            a = rng.uniform(0, math.tau)
            cx = 10.5 + math.cos(a) * 3.0
            cy = 0.5 + math.sin(a) * 2.2
            s = (math.asin(max(-0.99, min(0.99, cx / VR))) + VTH) * VR
            p = P(s, cy, -0.2) - Vector((0, 0, rng.uniform(0.0, 0.7)))
            sz = (rng.uniform(0.5, 1.0), rng.uniform(0.4, 0.8), rng.uniform(0.3, 0.5))
            mb.box(sz, tuple(p), m["lime"], rot=(rng.uniform(-30, 30), rng.uniform(-30, 30), rng.uniform(0, 90)))
    ob = mb.build(name + "_parts")
    return v2.finish_objs([cof, ob], name)


# --------------------------------------------------------------------------------- the floor --
def floor3():
    """Worn limestone paving. Blender (x, y) = Godot (x, -z) about the seal; walls at x = +-13.6,
    y = -17.6 (south) .. 19.6 (north)."""
    reset()
    m = mats3()
    rng = random.Random(77)
    order = ["floor", "lime_dark", "slate", "lime", "grout"]
    bm = bmesh.new()
    Y0, Y1 = -17.6, 19.6

    def slab(poly, mi, h=None):
        if h is None:
            h = 0.028 + rng.uniform(-0.006, 0.006)
            if rng.random() < 0.03:
                h = 0.012
        tilt = (rng.uniform(-0.01, 0.01), rng.uniform(-0.01, 0.01)) if rng.random() < 0.1 else (0.0, 0.0)
        cx = sum(p[0] for p in poly) / len(poly)
        cy = sum(p[1] for p in poly) / len(poly)
        ins = 0.022
        bot = [bm.verts.new((x, y, 0.004)) for (x, y) in poly]
        out = [bm.verts.new((x, y, h - 0.018)) for (x, y) in poly]
        inn = []
        for (x, y) in poly:
            dx, dy = cx - x, cy - y
            ln = math.hypot(dx, dy) or 1.0
            ix, iy = x + dx / ln * ins, y + dy / ln * ins
            inn.append(bm.verts.new((ix, iy, h + (ix - cx) * tilt[0] + (iy - cy) * tilt[1])))
        n = len(poly)
        fs = [bm.faces.new(inn)]
        for i in range(n):
            j = (i + 1) % n
            fs.append(bm.faces.new([out[i], out[j], inn[j], inn[i]]))
            fs.append(bm.faces.new([bot[i], bot[j], out[j], out[i]]))
        for f in fs:
            f.material_index = mi

    def quad(x0, x1, y0, y1):
        g = 0.012
        return [(x0 + g, y0 + g), (x1 - g, y0 + g), (x1 - g, y1 - g), (x0 + g, y1 - g)]

    def rquad(x0, x1, y0, y1, mi):
        r = rng.random()
        if r < 0.04:
            a = rng.uniform(0.25, 0.75)
            b = rng.uniform(0.25, 0.75)
            xa, xb = x0 + (x1 - x0) * a, x0 + (x1 - x0) * b
            g = 0.012
            slab([(x0 + g, y0 + g), (xa, y0 + g), (xb, y1 - g), (x0 + g, y1 - g)], mi)
            slab([(xa + 0.02, y0 + g), (x1 - g, y0 + g), (x1 - g, y1 - g), (xb + 0.02, y1 - g)], mi)
        elif r < 0.055:
            return
        else:
            slab(quad(x0, x1, y0, y1), mi)

    # Grout bed.
    gb = [bm.verts.new(v) for v in ((-HW, Y0, 0.004), (HW, Y0, 0.004), (HW, Y1, 0.004), (-HW, Y1, 0.004))]
    bm.faces.new(gb).material_index = 4
    # Slate border.
    B = 0.55
    x = -HW
    while x < HW - 0.01:
        x1 = min(HW, x + 1.1)
        slab(quad(x, x1, Y0, Y0 + B), 2)
        slab(quad(x, x1, Y1 - B, Y1), 2)
        x = x1
    y = Y0 + B
    while y < Y1 - B - 0.01:
        y1 = min(Y1 - B, y + 1.1)
        slab(quad(-HW, -HW + B, y, y1), 2)
        slab(quad(HW - B, HW, y, y1), 2)
        y = y1

    # Rings round the seal (heptagonal courses), and a slate kerb.
    def ring(r0, r1, n, mi, rot=0.0):
        for i in range(n):
            a0 = math.tau * i / n + rot
            a1 = math.tau * (i + 1) / n + rot
            g = 0.012 / ((r0 + r1) * 0.5)
            pts = []
            for t in (0.0, 0.5, 1.0):
                a = a0 + g + (a1 - a0 - 2 * g) * t
                pts.append((math.cos(a) * (r0 + 0.012), math.sin(a) * (r0 + 0.012)))
            for t in (1.0, 0.5, 0.0):
                a = a0 + g + (a1 - a0 - 2 * g) * t
                pts.append((math.cos(a) * (r1 - 0.012), math.sin(a) * (r1 - 0.012)))
            slab(pts, mi)
    ring(7.42, 8.75, 21, 1)
    ring(8.75, 10.05, 28, 0, math.pi / 28)
    ring(10.05, 10.35, 56, 2)

    def blocked(x0, x1, y0, y1):
        cs = [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]
        if any(math.hypot(cx, cy) < 10.36 for cx, cy in cs):
            return "ring"
        if all(math.hypot(cx, cy - 15.2) < 6.8 for cx, cy in cs):
            return "hidden"
        if x1 < -8.7 and y1 < -13.4:
            return "hidden"
        if x0 > -6.5 and x1 < -3.5 and y1 < -12.6:
            return "hidden"
        if x0 < 1.78 and x1 > -1.78 and y0 < -9.6:
            return "runner"
        return None

    def place(x0, x1, y0, y1, depth=0):
        b = blocked(x0, x1, y0, y1)
        if b is None:
            mi = 1 if rng.random() < 0.14 else 0
            rquad(x0, x1, y0, y1, mi)
        elif b in ("ring", "runner") and depth < 2 and (x1 - x0) > 0.3:
            xm, ym = (x0 + x1) * 0.5, (y0 + y1) * 0.5
            for (a, bb, c, d) in ((x0, xm, y0, ym), (xm, x1, y0, ym), (x0, xm, ym, y1), (xm, x1, ym, y1)):
                place(a, bb, c, d, depth + 1)

    # Field: courses 0.9 m deep, staggered slabs.
    y = Y0 + B
    row = 0
    while y < Y1 - B - 0.01:
        y1 = min(Y1 - B, y + 0.9)
        x = -HW + B - (0.0 if row % 2 == 0 else rng.uniform(0.3, 0.7))
        while x < HW - B - 0.01:
            x1 = min(HW - B, x + rng.uniform(0.9, 1.7))
            place(max(x, -HW + B), x1, y, y1)
            x = x1
        y = y1
        row += 1
    # Processional runner: polished long slabs between slate kerbs.
    y = Y0 + B
    while y < -9.6:
        y1 = min(-9.6, y + 1.15)
        slab(quad(-1.6, 0.0, y, y1), 1)
        slab(quad(0.0, 1.6, y, y1), 1)
        y = y1
    for s in (-1, 1):
        slab(quad(min(s * 1.6, s * 1.78), max(s * 1.6, s * 1.78), Y0 + B, -9.6), 2)
    me = bpy.data.meshes.new("floor")
    bm.to_mesh(me)
    bm.free()
    for k in order:
        me.materials.append(m[k])
    ob = bpy.data.objects.new("floor", me)
    bpy.context.scene.collection.objects.link(ob)
    return finish_floor(ob, "sv3_floor")


def finish_floor(ob, name):
    """The floor is already bevelled per slab: skip the generic bevel, keep the weathering."""
    weather3(ob)
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(BLEND, name + ".blend"))
    path = os.path.join(OUT, name + ".glb")
    kw = dict(filepath=path, export_format="GLB", use_selection=True, export_apply=True, export_yup=True,
              export_animations=False, export_materials="EXPORT")
    try:
        bpy.ops.export_scene.gltf(export_vertex_color="ACTIVE", **kw)
    except TypeError:
        bpy.ops.export_scene.gltf(export_colors=True, **kw)
    tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
    print("SANCTUM_V3", name, "tris", tris, os.path.getsize(path))
    return ob


# ------------------------------------------------------------------------- the trial plinth --
def plinth3(name="sv3_plinth", altar=False):
    """Heptagonal plinth: one face looks back toward the seal (-Y here), where the founder's name
    is cut. Wax candles crowd the ledge and the upper step; the sword is planted in the socket."""
    reset()
    m = mats3()
    mb = MB()
    rng = random.Random(9)
    rot = (0, 0, 38.57)
    mb.lathe([(1.98, 0.0), (1.98, 0.3), (1.9, 0.36), (1.9, 0.42), (1.7, 0.5)], (0, 0, 0), m["lime_dark"], 7, rot=rot, smooth=False)
    mb.lathe([(1.62, 0.0), (1.62, 1.12)], (0, 0, 0.5), m["ashlar"], 7, rot=rot, smooth=False)
    mb.lathe([(1.6, 0.0), (1.78, 0.1), (1.86, 0.2), (1.86, 0.28), (1.4, 0.3)], (0, 0, 1.62), m["lime"], 7, rot=rot, smooth=False)
    mb.lathe([(1.28, 0.0), (1.28, 0.25), (1.2, 0.3)], (0, 0, 1.92), m["lime_dark"], 7, rot=rot, smooth=False)
    mb.lathe([(0.78, 0.0), (0.78, 0.2), (0.6, 0.26)], (0, 0, 2.22), m["lime"], 7, rot=rot, smooth=False)
    ap = 1.62 * math.cos(math.pi / 7)
    for k in range(7):
        a = math.radians(38.57 + (k + 0.5) * 360.0 / 7)
        n = Vector((math.cos(a), math.sin(a), 0))
        tng = Vector((-math.sin(a), math.cos(a), 0))
        c = n * (ap + 0.025)
        yaw = math.degrees(a) - 90
        for z in (0.66, 1.48):
            mb.box((1.2, 0.05, 0.06), tuple(c + Vector((0, 0, z))), m["lime"], rot=(0, 0, yaw))
        for s in (-1, 1):
            mb.box((0.06, 0.05, 0.88), tuple(c + tng * (0.6 * s) + Vector((0, 0, 1.07))), m["lime"], rot=(0, 0, yaw))
    front = math.radians(270.0)

    def free(a):
        d = (a - front + math.pi) % math.tau - math.pi
        return abs(d) > math.radians(34)
    placed = 0
    while placed < 14:
        a = rng.uniform(0, math.tau)
        if not free(a):
            continue
        r = rng.uniform(1.5, 1.72)
        candle(mb, m, math.cos(a) * r, math.sin(a) * r, 1.905, rng.uniform(0.035, 0.065), rng.uniform(0.07, 0.34))
        placed += 1
    placed = 0
    while placed < 8:
        a = rng.uniform(0, math.tau)
        if not free(a):
            continue
        r = rng.uniform(0.9, 1.12)
        candle(mb, m, math.cos(a) * r, math.sin(a) * r, 2.215, rng.uniform(0.035, 0.06), rng.uniform(0.1, 0.4))
        placed += 1
    if altar:
        # v4: the socket carries an offering bowl instead of a planted sword.
        mb.lathe([(0.2, 0.0), (0.5, 0.12), (0.62, 0.3), (0.58, 0.34)], (0, 0, 2.48), m["bronze"], 14)
        mb.lathe([(0.52, 0.0), (0.0, 0.06)], (0, 0, 2.74), m["ember"], 12)
    ob = mb.build("plinth")
    return v2.finish_objs([ob], name)


# ------------------------------------------------------------------------------- the roots --
def catmull(pts, per=6):
    P = [Vector(p) for p in pts]
    P = [P[0]] + P + [P[-1]]
    out = []
    for i in range(1, len(P) - 2):
        p0, p1, p2, p3 = P[i - 1], P[i], P[i + 1], P[i + 2]
        for k in range(per):
            t = k / per
            t2, t3 = t * t, t * t * t
            out.append(0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2 + (-p0 + 3 * p1 - 3 * p2 + p3) * t3))
    out.append(P[-2])
    return out


def roots3():
    """Roots of the world above, through the broken vault bay and down the east wall.
    Local frame: x along the wall, y out from the wall face, z up from the hall floor."""
    reset()
    m = mats3()
    mb = MB()
    rng = random.Random(21)

    def root(pts, r0, r1, segs=8, per=6):
        P = catmull(pts, per)
        n = len(P)
        for i in range(n - 1):
            ta, tb = i / (n - 1), (i + 1) / (n - 1)
            mb.limb(P[i], P[i + 1], r0 + (r1 - r0) * ta, r0 + (r1 - r0) * tb, m["root"], segs)
        return P

    def zint(y):
        X = HW - y
        X = max(-HW, min(HW, X))
        return 13.82 + VZC + math.sqrt(VR * VR - X * X)

    mains = []
    for i, x0 in enumerate((-1.7, -0.6, 0.5, 1.6)):
        j = lambda a: rng.uniform(-a, a)
        y0 = 3.0 + j(0.8)
        pts = [(x0 + j(0.3), y0, 20.6), (x0 + j(0.4), y0 - 0.7, 17.6), (x0 + j(0.4), 1.7, 15.0), (x0 + j(0.3), 1.05, 14.05),
               (x0 + j(0.3), 0.82, 12.3), (x0 + j(0.4), 0.78, 9.8), (x0 + j(0.4), 0.84, 7.3), (x0 + j(0.4), 0.9, 4.6),
               (x0 + j(0.5), 1.05, 2.3), (x0 * 1.5 + j(0.5), 1.9, 0.6), (x0 * 1.9 + j(0.6), 2.9, -0.15)]
        mains.append(root(pts, 0.46 - i * 0.04, 0.17, 8, 4))
    # Branches across the wall face.
    for q in range(7):
        P = rng.choice(mains)
        k = rng.randint(len(P) // 4, len(P) - 8)
        a = P[k]
        side = rng.choice((-1, 1))
        pts = [tuple(a), (a.x + side * rng.uniform(0.8, 1.6), 0.72, a.z - rng.uniform(0.5, 1.5)),
               (a.x + side * rng.uniform(1.8, 3.2), 0.7, a.z - rng.uniform(2.0, 4.0)),
               (a.x + side * rng.uniform(2.4, 3.8), 0.75, max(0.2, a.z - rng.uniform(4.0, 7.0)))]
        root(pts, 0.13, 0.04, 5, 3)
    # Clutch roots over the cornice.
    for q in range(3):
        z = 13.95 + q * 0.06
        root([(-3.6, 0.85, z - 0.3), (-1.5, 0.95 + q * 0.1, z), (1.4, 0.95, z + 0.05), (3.5, 0.8, z - 0.4)], 0.11, 0.05, 5, 3)
    # Aerial roots hanging from the breach.
    for q in range(16):
        x = rng.uniform(-2.2, 2.2)
        y = rng.uniform(1.4, 5.6)
        top = zint(y) + 0.3
        end = rng.choice([rng.uniform(2.5, 11.0), -0.05])
        sway = Vector((rng.uniform(-0.4, 0.4), rng.uniform(-0.3, 0.3), 0))
        pts = [(x, y, top), (x + sway.x * 0.3, y + sway.y * 0.3, top - (top - end) * 0.35),
               (x + sway.x, y + sway.y, top - (top - end) * 0.7), (x + sway.x * 0.8, y + sway.y * 1.2, end)]
        root(pts, rng.uniform(0.06, 0.1), 0.015 if end > 0 else 0.05, 4, 3)
    # The mound: earth and fallen masonry from the vault.
    mb.ball(2.1, (0.0, 1.9, -0.2), m["grout"], scale=(1.5, 0.9, 0.22), segs=16, rings=8)
    for q in range(16):
        sz = (rng.uniform(0.35, 0.85), rng.uniform(0.3, 0.6), rng.uniform(0.25, 0.5))
        p = (rng.uniform(-2.6, 2.6), rng.uniform(0.9, 3.4), sz[2] * 0.35)
        mb.box(sz, p, m["lime"] if q % 3 else m["ashlar"], rot=(rng.uniform(-25, 25), rng.uniform(-25, 25), rng.uniform(0, 180)))
    mb.box((1.1, 0.95, 0.32), (1.2, 2.6, 0.32), m["lime"], rot=(18, -12, 30))
    ob = mb.build("roots")
    return v2.finish_objs([ob], "sv3_roots")


# ------------------------------------------------------------------------------- weathering --
def weather3(ob):
    me = ob.data
    attr = me.color_attributes.new("Col", "BYTE_COLOR", "POINT")
    me.color_attributes.active_color = attr
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.samples = 24
    sc.render.bake.target = "VERTEX_COLORS"
    sc.world = sc.world or bpy.data.worlds.new("w")
    ao = None
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    try:
        bpy.ops.object.bake(type="AO")
        ao = [max(0.0, min(1.0, attr.data[i].color[0])) for i in range(len(me.vertices))]
    except Exception as e:
        print("SANCTUM_V3 bake skipped", e)
    is_floor = ob.name.startswith("sv3_floor") or ob.name == "floor"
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
        if is_floor:
            damp = max(0.0, min(1.0, noise.noise(v.co * 0.18) * 1.4 + 0.25))
        else:
            damp = max(0.0, min(1.0, 1.0 - (v.co.z - zmin) / 1.4))
        a = ao[i] if ao else 1.0
        attr.data[i].color = (0.35 + 0.65 * a, wear, damp, 1.0)


v2.weather = weather3

JOBS = {
    "sv3_pier": pier3,
    "sv3_bay_niche_86": lambda: bay3("sv3_bay_niche_86", 8.6, "niche"),
    "sv3_bay_niche_100": lambda: bay3("sv3_bay_niche_100", 10.0, "niche"),
    "sv3_bay_niche_124": lambda: bay3("sv3_bay_niche_124", 12.4, "niche"),
    "sv3_bay_tracery_86": lambda: bay3("sv3_bay_tracery_86", 8.6, "tracery"),
    "sv3_bay_tracery_100": lambda: bay3("sv3_bay_tracery_100", 10.0, "tracery"),
    "sv3_bay_door_100": lambda: bay3("sv3_bay_door_100", 10.0, "door"),
    "sv3_bay_tower_42": lambda: bay3("sv3_bay_tower_42", 4.2, "tower"),
    "sv3_bay_tower_44": lambda: bay3("sv3_bay_tower_44", 4.4, "tower"),
    "sv3_bay_tower_49": lambda: bay3("sv3_bay_tower_49", 4.9, "tower"),
    "sv3_screen": screen,
    "sv3_lunette": south_lunette,
    "sv3_portal": portal,
    "sv3_vault": lambda: vault3("sv3_vault", "plain"),
    "sv3_vault_oculus": lambda: vault3("sv3_vault_oculus", "oculus"),
    "sv3_vault_broken": lambda: vault3("sv3_vault_broken", "broken"),
    "sv3_floor": floor3,
    "sv3_plinth": plinth3,
    "sv3_roots": roots3,
}
if __name__ == "__main__":
    for k, f in JOBS.items():
        if ONLY is None or k in ONLY:
            f()
    print("SANCTUM_V3_DONE")
