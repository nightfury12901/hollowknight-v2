"""Guardian's Sanctum v4: the identity pass (docs/SANCTUM_ARCHITECTURE_CONCEPT.md, section 8).

  blender -b --factory-startup --python tools/blender/build_sanctum_v4.py -- [out_dir] [only,...]

Builds on v3 (build_sanctum_v3.py). New: the seven founder piers (each a carved swordmaster
holding a stone blade, with its own canopy, shaft and capital; the Seventh's defaced and held by
iron straps), the shrine (heptagonal stepped platform with inscribed risers, the Oath Arch with
seven hanging blades, lampstands, kneeling swordmasters), the sevenfold floor medallion and the
blade inlays, carved relief scenes in the niches, every wall bay individually styled, and a
sevenfold ceiling (heptafoil rosettes, rib keystones, a ring of blades round the oculus).
"""
import importlib.util
import math
import os
import random
import sys

import bpy
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
_spec = importlib.util.spec_from_file_location("sv3", os.path.join(HERE, "build_sanctum_v3.py"))
v3 = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(v3)
v2 = v3.v2
_spec1 = importlib.util.spec_from_file_location("kit1b", os.path.join(HERE, "build_sanctuary_monuments.py"))
kit1 = importlib.util.module_from_spec(_spec1)
_spec1.loader.exec_module(kit1)
figure, sword, pommel_length, robe_fold = kit1.figure, kit1.sword, kit1.pommel_length, kit1.robe_fold

MB, reset, mats3 = v3.MB, v3.reset, v3.mats3
arch_curve, arch_poly, circle, prism_obj, cut = v3.arch_curve, v3.arch_poly, v3.circle, v3.prism_obj, v3.cut
zprism, chain, curve_pts, candle, blade_outline = v3.zprism, v3.chain, v3.curve_pts, v3.candle, v3.blade_outline
voussoirs, hood = v3.voussoirs, v3.hood

ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
OUT = ARGS[0] if ARGS else os.path.join(HERE, "..", "..", "assets", "environments", "sanctuary_monuments")
ONLY = ARGS[1].split(",") if len(ARGS) > 1 else None
BLEND = os.path.join(HERE, "..", "..", "assets", "blender_sources", "sanctum_v4")
os.makedirs(OUT, exist_ok=True)
os.makedirs(BLEND, exist_ok=True)
v2.OUT, v2.BLEND = OUT, BLEND
v3.OUT, v3.BLEND = OUT, BLEND


def apply_mods(ob):
    bpy.context.view_layer.objects.active = ob
    for md in list(ob.modifiers):
        bpy.ops.object.modifier_apply(modifier=md.name)


def obj_from(mb, name, loc=(0, 0, 0), rot_z=0.0, scale=(1, 1, 1), decimate=0.0):
    """Rotation is baked into the mesh first, so a relief can be turned and then flattened."""
    ob = mb.build(name)
    if rot_z:
        ob.data.transform(Matrix.Rotation(math.radians(rot_z), 4, "Z"))
    ob.location = loc
    ob.scale = scale
    if decimate > 0.0:
        md = ob.modifiers.new("dec", "DECIMATE")
        md.ratio = decimate
        apply_mods(ob)
    return ob


def statue(objs, m, h, pose, loc, rot_z=0.0, hood_=True, accent=False, scale=(1, 1, 1), decimate=0.0, blade_mat=None):
    """A carved swordmaster (stone, holding a stone blade), as separate objects joined later."""
    body = MB()
    hand, tilt = figure(body, h, m["lime"], m["slate"], pose, hood=hood_, accent=m["bronze_dark"] if accent else None)
    bl, hi = MB(), MB()
    s = h / 9.0
    w = 0.62 * s
    steel = blade_mat or m["lime_dark"]
    if pose == "salute":
        L = 6.2 * s
        tip_z = hand.z + 0.78 * L + 0.42 * w + 0.085 * L
        sword(bl, hi, Vector((0, hand.y + 0.05 * s, tip_z)), L, w, steel, m["lime"], tilt=(180, 0, 0))
    else:
        L = pommel_length(hand.z, w)
        sword(bl, hi, Vector((0, hand.y + 0.05 * s, 0.05)), L, w, steel, m["lime"])
    for mbx, nm in ((body, "statue"), (bl, "blade"), (hi, "hilt")):
        objs.append(obj_from(mbx, nm, loc, rot_z, scale, decimate))


# ------------------------------------------------------------------------- founder piers --
FOUNDERS = [
    {"pose": "planted", "hood": True, "shaft": "fluted", "cap": "pommel", "canopy": "pointed"},     # Arden
    {"pose": "salute", "hood": False, "shaft": "spiral", "cap": "crown", "canopy": "trefoil"},     # Tamsin
    {"pose": "planted", "hood": True, "accent": True, "shaft": "banded", "cap": "volute", "canopy": "gable"},  # Hesk
    {"pose": "kneel", "hood": True, "shaft": "chevron", "cap": "cushion", "canopy": "round"},      # Orrel
    {"pose": "salute", "hood": True, "shaft": "octagon", "cap": "fan", "canopy": "crocket"},       # Corvane
    {"pose": "planted", "hood": False, "shaft": "cluster", "cap": "leaf", "canopy": "ogee"},       # Liss
    {"pose": "broken", "shaft": "repaired", "cap": "broken", "canopy": "defaced"},                 # the Seventh
]
SY = 0.35     # statue centre, out from the wall front
PZ = 0.9      # podium top


def canopy(mb, m, kind, c0, rng):
    y = SY + 0.15
    mb.box((2.3, 1.0, 0.18), (0, y, c0 + 0.09), m["lime_dark"])
    base = c0 + 0.18
    if kind in ("pointed", "crocket"):
        out = arch_poly(0.0, 1.1, base + 0.1, 1.6, base)
        mb.prism(out, 0.85, (0, y, 0), m["lime"])
        cv, _ = arch_curve(1.1, base + 0.1, 1.6, 12)
        chain(mb, curve_pts(cv, y + 0.45), 0.07, m["lime_dark"], 6)
        if kind == "crocket":
            for (x, z) in cv[1:-1:2]:
                mb.ball(0.11, (x * 1.06, y + 0.3, z + 0.08), m["lime"], segs=6, rings=4)
            mb.ball(0.16, (0, y + 0.2, cv[len(cv) // 2][1] + 0.18), m["lime"], segs=8, rings=5)
        return cv[len(cv) // 2][1]
    if kind == "trefoil":
        for (x, z, r) in ((-0.55, base + 0.42, 0.42), (0.55, base + 0.42, 0.42), (0.0, base + 0.85, 0.48)):
            mb.prism(circle(x, z, r, 18), 0.85, (0, y, 0), m["lime"])
        mb.box((2.0, 0.85, 0.4), (0, y, base + 0.2), m["lime"])
        return base + 1.33
    if kind == "gable":
        mb.prism([(-1.2, base), (1.2, base), (0.0, base + 1.3)], 0.85, (0, y, 0), m["lime"])
        mb.prism([(-0.9, base + 0.12), (0.9, base + 0.12), (0.0, base + 1.0)], 0.1, (0, y + 0.45, 0), m["slate"])
        return base + 1.3
    if kind == "round":
        pts = [(math.cos(math.pi * i / 16) * 1.1, base + math.sin(math.pi * i / 16) * 1.0) for i in range(17)]
        mb.prism(pts, 0.85, (0, y, 0), m["lime"])
        for i in range(0, 17, 2):
            x, z = pts[i]
            mb.box((0.14, 0.2, 0.2), (x * 1.02, y + 0.42, z), m["lime_dark"])
        return base + 1.0
    if kind == "ogee":
        half = []
        for i in range(13):
            t = i / 12
            half.append((-1.2 * (1 - t), base + 1.3 * (3 * t * t - 2 * t * t * t) + (0.25 * t ** 6)))
        pts = half + [(-x, z) for (x, z) in reversed(half[:-1])]
        mb.prism(pts, 0.85, (0, y, 0), m["lime"])
        return base + 1.55
    # defaced: the Seventh's canopy was hacked away; a jagged stump remains.
    pts = [(-1.2, base), (0.3, base), (0.1, base + 0.35), (-0.2, base + 0.2), (-0.45, base + 0.75), (-0.8, base + 0.55), (-1.05, base + 0.9), (-1.2, base + 0.6)]
    mb.prism(pts, 0.85, (0, y, 0), m["lime"])
    for q in range(4):
        mb.box((0.25, 0.2, 0.18), (rng.uniform(-0.8, 0.8), y + rng.uniform(0.3, 0.9), 1.02), m["lime"], rot=(rng.uniform(0, 40), 0, rng.uniform(0, 90)))
    return base + 0.9


def shaft(mb, m, kind, z0, z1, rng):
    core = [(-1.0, -0.3), (-1.0, 0.45), (-0.88, 0.58), (0.88, 0.58), (1.0, 0.45), (1.0, -0.3)]
    if kind == "octagon":
        zprism(mb, [(-1.0, -0.3), (-1.0, 0.1), (1.0, 0.1), (1.0, -0.3)], z0, z1, m["ashlar"])
        mb.lathe([(0.68, 0.0), (0.68, z1 - z0)], (0, 0.3, z0), m["lime"], 8, rot=(0, 0, 22.5), smooth=False)
        return
    if kind == "spiral":
        zprism(mb, [(-1.0, -0.3), (-1.0, 0.1), (1.0, 0.1), (1.0, -0.3)], z0, z1, m["ashlar"])
        mb.lathe([(0.55, 0.0), (0.55, z1 - z0)], (0, 0.35, z0), m["lime"], 14)
        pts = []
        n = 90
        for i in range(n + 1):
            t = i / n
            a = t * math.tau * 5.0
            pts.append(Vector((math.cos(a) * 0.58, 0.35 + math.sin(a) * 0.58, z0 + t * (z1 - z0))))
        chain(mb, pts, 0.07, m["lime_dark"], 5)
        return
    if kind == "cluster":
        zprism(mb, [(-1.0, -0.3), (-1.0, 0.15), (1.0, 0.15), (1.0, -0.3)], z0, z1, m["ashlar"])
        for x, r in ((-0.56, 0.24), (0.0, 0.3), (0.56, 0.24)):
            mb.lathe([(r, 0.0), (r, z1 - z0)], (x, 0.4, z0), m["lime"], 10)
        return
    zprism(mb, core, z0, z1, m["ashlar"] if kind != "repaired" else m["lime"])
    if kind == "fluted":
        for q in range(7):
            mb.lathe([(0.075, 0.0), (0.075, z1 - z0 - 0.3)], (-0.66 + q * 0.22, 0.6, z0 + 0.15), m["lime"], 6)
    elif kind == "banded":
        z = z0 + 0.5
        while z < z1 - 0.3:
            mb.box((2.18, 1.04, 0.16), (0, 0.15, z), m["lime_dark"])
            z += 1.0
    elif kind == "chevron":
        pts = []
        z = z0 + 0.2
        i = 0
        while z < z1 - 0.2:
            pts.append(Vector(((-0.65 if i % 2 else 0.65), 0.62, z)))
            z += 0.45
            i += 1
        chain(mb, pts, 0.06, m["lime_dark"], 5)
    elif kind == "repaired":
        # Ancient repairs: iron straps, a re-set band of darker blocks, a long crack.
        for z in (z0 + 0.8, z0 + 2.6, z0 + 4.4):
            mb.box((2.12, 1.0, 0.12), (0, 0.15, z), m["iron"])
            for sx in (-1, 1):
                mb.box((0.12, 0.08, 0.3), (sx * 0.7, 0.66, z), m["iron"])
        for q in range(5):
            mb.box((rng.uniform(0.35, 0.5), 0.9, rng.uniform(0.32, 0.45)), (-0.8 + q * 0.4, 0.14 + rng.uniform(-0.02, 0.03), z0 + 3.5 + rng.uniform(-0.05, 0.05)), m["lime_dark"])
        mb.box((0.04, 0.05, 2.4), (0.2, 0.6, z0 + 1.6), m["slate"], rot=(0, 18, 0))


def capital(mb, m, kind, objs):
    z = 13.0
    y = 0.15
    if kind == "pommel":
        mb.lathe([(0.7, 0.0), (0.9, 0.2), (1.1, 0.42), (1.12, 0.5)], (0, y, z), m["lime"], 7, rot=(0, 0, 12.86), smooth=False)
    elif kind == "crown":
        mb.lathe([(0.75, 0.0), (0.95, 0.3), (1.05, 0.5)], (0, y, z), m["lime"], 16)
        for q in range(9):
            a = math.pi * q / 8
            mb.prism([(-0.09, 0.0), (0.09, 0.0), (0.0, 0.42)], 0.1, (math.cos(a) * 1.0, y + math.sin(a) * 0.62, z + 0.3), m["lime_dark"], rot=(0, 0, math.degrees(a) - 90))
    elif kind == "volute":
        mb.box((1.8, 1.0, 0.5), (0, y, z + 0.25), m["lime"])
        for sx in (-1, 1):
            mb.torus(0.26, 0.09, (sx * 0.95, y + 0.3, z + 0.2), m["lime"], rot=(0, 90, 0), segs=12, sides=6)
            mb.torus(0.12, 0.06, (sx * 0.99, y + 0.3, z + 0.2), m["lime_dark"], rot=(0, 90, 0), segs=10, sides=5)
    elif kind == "cushion":
        mb.box((2.0, 1.1, 0.5), (0, y, z + 0.25), m["lime"])
        for sx in (-1, 1):
            mb.ball(0.32, (sx * 0.72, y + 0.42, z + 0.12), m["lime"], scale=(1.0, 0.8, 0.8), segs=10, rings=6)
    elif kind == "fan":
        mb.box((1.9, 0.9, 0.2), (0, y, z + 0.1), m["lime_dark"])
        for q in range(7):
            ang = -54 + q * 18
            mb.prism([(x * 0.55, zz * 0.55) for (x, zz) in blade_outline(0.8, 0.22, 0.6, 0.25)], 0.08, (0, y + 0.55, z + 0.15), m["lime"], rot=(0, ang, 0))
    elif kind == "leaf":
        mb.lathe([(0.62, 0.0), (0.8, 0.25), (1.02, 0.5)], (0, y, z), m["lime"], 16)
        for q in range(9):
            a = math.pi * q / 8
            mb.ball(0.16, (math.cos(a) * 0.86, y + math.sin(a) * 0.6, z + 0.28), m["lime"], scale=(1, 1, 1.5), segs=7, rings=5)
    else:  # broken: a capital with its corner sheared off, the stump clamped
        cap = prism_obj([(-1.0, z), (1.0, z), (1.15, z + 0.5), (-1.15, z + 0.5)], y - 0.6, y + 0.6, m["lime"], "brokencap")
        cut(cap, [[(0.35, z + 0.55), (1.3, z + 0.55), (1.3, z - 0.1), (0.75, z - 0.1)]], y - 0.6, y + 0.6)
        objs.append(cap)
        mb.box((0.1, 1.25, 0.5), (0.3, y, z + 0.25), m["iron"])
    mb.box((2.3, 1.4, 0.32), (0, 0.4, 13.66), m["lime_dark"])


def founder_pier(i):
    f = FOUNDERS[i]
    reset()
    m = mats3()
    mb = MB()
    objs = []
    rng = random.Random(40 + i)
    # Podium with the name panel (the name is cut in Godot), and the niche jambs.
    mb.box((2.8, 1.5, PZ), (0, 0.4, PZ * 0.5), m["lime_dark"])
    mb.box((2.95, 1.62, 0.14), (0, 0.4, PZ + 0.02), m["lime"])
    mb.box((2.95, 1.62, 0.16), (0, 0.4, 0.08), m["lime"])
    mb.box((1.9, 0.04, 0.4), (0, 1.16, PZ * 0.5), m["slate"])
    c0 = 6.0 if f["pose"] != "salute" else 7.0
    if f["pose"] == "kneel":
        c0 = 4.9
    for sx in (-1, 1):
        zprism(mb, [(sx * 1.05 - 0.22, -0.3), (sx * 1.05 - 0.22, 0.42), (sx * 1.05 + 0.22, 0.42), (sx * 1.05 + 0.22, -0.3)], PZ + 0.14, c0, m["lime"])
    mb.box((1.9, 0.2, c0 - PZ), (0, -0.2, (c0 + PZ) * 0.5), m["slate"])
    # The swordmaster.
    if f["pose"] == "broken":
        # The Seventh: defaced. Robe below the waist, a hacked stump above, the blade snapped
        # and its upper half lying at the feet; iron bands from an ancient repair.
        st = MB()
        s = 4.0 / 9.0
        st.lathe([(1.55 * s, 0), (1.62 * s, 0.35 * s), (1.35 * s, 1.6 * s), (1.05 * s, 3.4 * s), (0.86 * s, 4.8 * s)], (0, 0, 0), m["lime"], 20, robe_fold(0.075, 9, 0.0, 4.6 * s))
        st.lathe([(0.88 * s, 0), (0.95 * s, 0.6 * s), (0.7 * s, 0.9 * s), (0.4 * s, 1.0 * s)], (0, 0, 4.8 * s), m["lime"], 9)
        for zz in (1.0, 2.6):
            st.torus(1.25 * s + 0.02 * zz, 0.05, (0, 0, zz * s), m["iron"], segs=20, sides=5)
        objs.append(obj_from(st, "seventh", (0, SY, PZ + 0.14)))
        bl, hi = MB(), MB()
        sword(bl, hi, Vector((0, 0.75, PZ + 0.14)), 1.1, 0.28, m["lime_dark"], m["lime"])
        objs += [obj_from(bl, "stub"), obj_from(hi, "stubhilt")]
        mb.box((0.26, 0.07, 1.3), (0.55, 0.95, PZ + 0.2), m["lime_dark"], rot=(0, 80, 25))
    else:
        h = 4.4 if f["pose"] == "kneel" else 4.0
        statue(objs, m, h, f["pose"], (0, SY, PZ + 0.14), hood_=f.get("hood", True), accent=f.get("accent", False))
    top = canopy(mb, m, f["canopy"], c0, rng)
    shaft(mb, m, f["shaft"], max(top, c0 + 0.6), 13.0, rng)
    # Bands carried through at the string-course levels so the founder ties into the wall.
    for zb in (7.85, 10.55):
        if zb > top + 0.1:
            mb.box((2.3, 1.1, 0.3), (0, 0.15, zb + 0.15), m["lime_dark"])
    capital(mb, m, f["cap"], objs)
    ob = mb.build("founder_parts")
    return v2.finish_objs(objs + [ob], "sv4_founder_%d" % i)


# ------------------------------------------------------------------------------- the shrine --
def shrine():
    """At the colossus: +Y faces the hall. A three-tier heptagonal platform with inscribed risers,
    the Oath Arch behind with seven hanging stone blades, lampstands and kneeling swordmasters."""
    reset()
    m = mats3()
    mb = MB()
    objs = []
    rng = random.Random(70)
    rot = (0, 0, 12.86)
    tiers = [(6.7, 0.0, 0.25, "lime_dark"), (6.0, 0.25, 0.25, "lime"), (5.3, 0.5, 0.25, "lime_dark")]
    for (r, z0, hh, mk) in tiers:
        mb.lathe([(r, 0.0), (r, hh - 0.04), (r - 0.05, hh)], (0, 0, z0), m[mk], 7, rot=rot, smooth=False)
    for ti, (r, z0, hh, mk) in enumerate(tiers):
        ap = r * math.cos(math.pi / 7)
        side = 2 * r * math.sin(math.pi / 7)
        for kf in (-2, -1, 0, 1, 2):
            if ti == 1 and kf == 0:
                continue   # the oath is cut here (Label3D in Godot)
            a = math.radians(90 + kf * 360 / 7)
            n = Vector((math.cos(a), math.sin(a), 0))
            t = Vector((-math.sin(a), math.cos(a), 0))
            x = -side * 0.44
            while x < side * 0.44:
                w = rng.uniform(0.04, 0.09)
                c = n * (ap + 0.004) + t * x + Vector((0, 0, z0 + hh * 0.5 + rng.uniform(-0.015, 0.015)))
                mb.box((w, 0.02, rng.uniform(0.07, 0.12)), tuple(c), m["slate"], rot=(0, 0, math.degrees(a) - 90))
                x += w + rng.uniform(0.03, 0.14)
    # Offerings: candles crowd the front of the top tier.
    for q in range(30):
        a = math.radians(rng.uniform(40, 140))
        r = rng.uniform(4.4, 5.05)
        candle(mb, m, math.cos(a) * r, math.sin(a) * r, 0.75, rng.uniform(0.04, 0.07), rng.uniform(0.08, 0.42))
    # The Oath Arch.
    ya = -2.6
    for sx in (-1, 1):
        x = sx * 7.6
        mb.box((2.4, 1.9, 0.8), (x, ya, 0.4), m["lime_dark"])
        zprism(mb, [(x - 0.8, ya - 0.7), (x - 0.8, ya + 0.7), (x + 0.8, ya + 0.7), (x + 0.8, ya - 0.7)], 0.8, 8.0, m["ashlar"])
        for zb in (2.6, 5.2):
            mb.box((1.9, 1.6, 0.28), (x, ya, zb), m["lime_dark"])
        for q in range(3):     # blind blade niches carved into the arch piers
            mb.prism(blade_outline(1.2, 0.16, 0.5, 0.25), 0.05, (x, ya + 0.72, 1.2 + q * 2.4 if q < 2 else 6.2), m["slate"])
        v3.crossguard(mb, sx * (6.8 + 0.9), sx, 8.0, ya, m["lime"], 1.1, 1.5)
    voussoirs(mb, 6.8, 8.0, 0.9, ya, 1.3, m["lime"], m["lime_dark"], n=31, k=1.1)
    hood(mb, 6.8, 8.0, 0.9, ya + 0.72, m["lime"], k=1.1)
    cv, apex = arch_curve(6.8, 8.0, 1.1, 60)
    for j, fidx in enumerate((0.5, 0.41, 0.59, 0.32, 0.68, 0.23, 0.77)):
        px, pz = cv[int(round(fidx * (len(cv) - 1)))]
        L = 3.1 - 0.42 * ((j + 1) // 2)
        out = blade_outline(L * 0.72, 0.34, 1.0, L * 0.14)
        top = max(z for (_, z) in out)
        z_base = pz - 0.45 - top
        mb.prism(out, 0.14, (px, ya, z_base), m["lime"])
        mb.limb((px, ya, z_base + top), (px, ya, pz + 0.05), 0.035, 0.035, m["iron"], 6)
    # Lampstands (heptagonal, three bowls of candles, a fire at the top).
    for sx in (-1, 1):
        x, y = sx * 5.6, 3.0
        mb.lathe([(0.6, 0.0), (0.6, 0.25), (0.42, 0.36), (0.3, 0.55), (0.28, 3.7), (0.42, 3.86), (0.72, 4.05), (0.76, 4.2), (0.6, 4.25)], (x, y, 0.25), m["lime"], 7, rot=rot, smooth=False)
        for zb in (1.6, 2.8):
            mb.lathe([(0.3, 0.0), (0.58, 0.12), (0.6, 0.18)], (x, y, 0.25 + zb), m["lime_dark"], 14)
            for q in range(5):
                a = math.tau * q / 5 + zb
                candle(mb, m, x + math.cos(a) * 0.46, y + math.sin(a) * 0.46, 0.25 + zb + 0.15, 0.04, rng.uniform(0.1, 0.25))
        mb.lathe([(0.62, 0.0), (0.0, 0.07)], (x, y, 4.47), m["ember"], 12)
    # Two swordmasters kneel at the foot of the colossus, facing it.
    for sx in (-1, 1):
        statue(objs, m, 4.2, "kneel", (sx * 3.5, 4.1, 0.5), rot_z=180.0, hood_=True, decimate=0.6)
    ob = mb.build("shrine_parts")
    return v2.finish_objs(objs + [ob], "sv4_shrine")


# --------------------------------------------------------------------------- the medallion --
def medallion():
    """Sevenfold: inscription band, seven stone sectors with the founders' sigils (one cracked and
    cramped with iron), a sunken channel, a raised ring crossed by seven bronze rays (the
    seventh broken), the heptagonal seal with its star and seven sockets."""
    reset()
    m = mats3()
    mb = MB()
    rng = random.Random(7)

    def sector(r0, r1, a0, a1, z0, z1, mat, n=6):
        pts = [(math.cos(a0 + (a1 - a0) * t / n) * r1, math.sin(a0 + (a1 - a0) * t / n) * r1) for t in range(n + 1)]
        pts += [(math.cos(a1 + (a0 - a1) * t / n) * r0, math.sin(a1 + (a0 - a1) * t / n) * r0) for t in range(n + 1)]
        zprism(mb, pts, z0, z1, mat)

    # Outer inscription band.
    sector(7.0, 7.42, 0, math.tau * 0.999, 0.0, 0.035, m["slate"], 72)
    a = 0.0
    while a < math.tau - 0.02:
        w = rng.uniform(0.04, 0.09)
        c = Vector((math.cos(a) * 7.21, math.sin(a) * 7.21, 0.04))
        mb.box((0.03 + rng.random() * 0.04, w * 2.2, 0.012), tuple(c), m["lime"], rot=(0, 0, math.degrees(a)))
        a += (w + rng.uniform(0.02, 0.1)) / 7.2
    mb.torus(7.0, 0.04, (0, 0, 0.04), m["bronze"], segs=84, sides=5)
    # Seven sectors.
    dmg = 4
    for i in range(7):
        a0 = math.tau * i / 7 + math.pi / 2 - math.pi / 7 + 0.01
        a1 = a0 + math.tau / 7 - 0.02
        if i == dmg:
            # Cracked into three, one shard lost, the rest pinned with iron butterfly cramps.
            am = (a0 + a1) * 0.5
            sector(5.28, 6.95, a0, am - 0.01, 0.0, 0.05, m["lime"], 4)
            sector(5.28, 6.0, am + 0.01, a1, 0.0, 0.032, m["lime"], 3)
            for q in range(5):
                cr = rng.uniform(6.1, 6.9)
                ca = rng.uniform(am + 0.03, a1 - 0.03)
                mb.box((rng.uniform(0.15, 0.35), rng.uniform(0.12, 0.3), 0.06), (math.cos(ca) * cr, math.sin(ca) * cr, 0.02), m["lime"], rot=(rng.uniform(-12, 12), rng.uniform(-12, 12), rng.uniform(0, 90)))
            for (cr, ca) in ((5.7, am), (6.4, am), (6.05, am + 0.18)):
                c = Vector((math.cos(ca) * cr, math.sin(ca) * cr, 0.056))
                zprism(mb, [(c.x - 0.16, c.y - 0.08), (c.x - 0.05, c.y - 0.03), (c.x + 0.05, c.y - 0.03), (c.x + 0.16, c.y - 0.08),
                            (c.x + 0.16, c.y + 0.08), (c.x + 0.05, c.y + 0.03), (c.x - 0.05, c.y + 0.03), (c.x - 0.16, c.y + 0.08)], 0.045, 0.06, m["iron"])
        else:
            sector(5.28, 6.95, a0, a1, 0.0, 0.05, m["lime"] if i % 2 else m["lime_dark"], 6)
        # The founder's sigil, inlaid in bronze.
        ac = (a0 + a1) * 0.5
        c = Vector((math.cos(ac) * 6.15, math.sin(ac) * 6.15, 0.0))
        if i == dmg:
            c = Vector((math.cos(a0 + 0.12) * 6.15, math.sin(a0 + 0.12) * 6.15, 0.0))
        sigil(mb, m, i, c, ac)
    # Sunken channel with a bronze lip.
    sector(5.0, 5.28, 0, math.tau * 0.999, -0.06, -0.02, m["slate"], 72)
    mb.torus(5.28, 0.035, (0, 0, 0.035), m["bronze"], segs=72, sides=5)
    # Raised ring, fourteen stones.
    for q in range(14):
        a0 = math.tau * q / 14 + 0.008
        sector(3.05, 4.98, a0, a0 + math.tau / 14 - 0.016, 0.0, 0.075, m["lime_dark"] if q % 2 else m["lime"], 4)
    # Seven bronze rays, the seventh broken.
    for i in range(7):
        a = math.tau * i / 7 + math.pi / 2
        d = Vector((math.cos(a), math.sin(a), 0))
        p = Vector((-d.y, d.x, 0))
        segs_ = [(3.1, 6.9)] if i != 6 else [(3.1, 4.3), (4.6, 4.9)]
        for (r0, r1) in segs_:
            w0, w1 = 0.16 * (1 - (r0 - 3.1) / 4.0), 0.16 * (1 - (r1 - 3.1) / 4.0) + 0.01
            pts = [tuple(d * r0 + p * w0), tuple(d * r1 + p * w1 * 0.2), tuple(d * r1 - p * w1 * 0.2), tuple(d * r0 - p * w0)]
            zprism(mb, [(q[0], q[1]) for q in pts], 0.03, 0.09, m["bronze"])
    # The seal.
    mb.lathe([(3.0, 0.0), (3.0, 0.06), (2.92, 0.09), (0.0, 0.09)], (0, 0, 0), m["lime"], 7, rot=(0, 0, 12.86), smooth=False)
    star = []
    for q in range(14):
        a = math.tau * q / 14 + math.pi / 2
        r = 2.35 if q % 2 == 0 else 1.0
        star.append((math.cos(a) * r, math.sin(a) * r))
    zprism(mb, star, 0.09, 0.13, m["lime_dark"])
    mb.lathe([(0.55, 0.0), (0.5, 0.05), (0.3, 0.1), (0.0, 0.12)], (0, 0, 0.13), m["bronze"], 21)
    for q in range(7):
        a = math.tau * q / 7 + math.pi / 2 + math.pi / 7
        mb.lathe([(0.16, 0.0), (0.16, 0.02)], (math.cos(a) * 2.35, math.sin(a) * 2.35, 0.085), m["slate"], 7)
    ob = mb.build("medallion")
    return v2.finish_objs([ob], "sv4_medallion")


def sigil(mb, m, i, c, a):
    """Seven distinct founder marks (abstract, no new lore): ring, wedge, cross, crescent,
    lozenge, three bars, broken blade."""
    ca, sa = math.cos(a), math.sin(a)

    def R(pts):
        return [(c.x + x * ca - y * sa, c.y + x * sa + y * ca) for (x, y) in pts]
    z0, z1 = 0.05, 0.065
    if i == 0:
        mb.torus(0.32, 0.06, (c.x, c.y, 0.055), m["bronze_dark"], segs=18, sides=4)
    elif i == 1:
        zprism(mb, R([(-0.3, -0.3), (0.35, 0.0), (-0.3, 0.3)]), z0, z1, m["bronze_dark"])
    elif i == 2:
        for d in (45, -45):
            r = math.radians(d)
            zprism(mb, R([(math.cos(r) * x - math.sin(r) * y, math.sin(r) * x + math.cos(r) * y) for (x, y) in ((-0.38, -0.06), (0.38, -0.06), (0.38, 0.06), (-0.38, 0.06))]), z0, z1, m["bronze_dark"])
    elif i == 3:
        pts = [(math.cos(t) * 0.36, math.sin(t) * 0.36) for t in [math.pi * 0.25 + q * math.pi * 1.5 / 10 for q in range(11)]]
        pts += [(math.cos(t) * 0.22 + 0.08, math.sin(t) * 0.22) for t in [math.pi * 1.75 - q * math.pi * 1.5 / 10 for q in range(11)]]
        zprism(mb, R(pts), z0, z1, m["bronze_dark"])
    elif i == 4:
        zprism(mb, R([(0.0, -0.36), (0.25, 0.0), (0.0, 0.36), (-0.25, 0.0)]), z0, z1, m["bronze_dark"])
    elif i == 5:
        for y in (-0.18, 0.0, 0.18):
            zprism(mb, R([(-0.32, y - 0.05), (0.32, y - 0.05), (0.32, y + 0.05), (-0.32, y + 0.05)]), z0, z1, m["bronze_dark"])
    else:
        out = blade_outline(0.5, 0.12, 0.36, 0.14)
        zprism(mb, R([(z - 0.35, x) for (x, z) in out if z < 0.45 or True]), z0, z1, m["bronze_dark"])


def inlays():
    """Each founder's blade inlaid in the floor: pommel at the medallion, blade running under the
    plinth, tip toward the founder's pier. Angles are the plinths' (Godot) angles, mirrored."""
    reset()
    m = mats3()
    mb = MB()
    for i, gdeg in enumerate((-50.0, -5.0, 40.0, 220.0, 175.0, 130.0, 75.0)):
        a = math.radians(-gdeg)
        d = Vector((math.cos(a), math.sin(a), 0))
        p = Vector((-d.y, d.x, 0))
        out = blade_outline(4.4, 0.36, 1.1, 0.45)
        tipr = 12.95
        pts = [tuple(d * (tipr - z) + p * x) for (x, z) in out]
        if i == 6:
            # The Seventh's blade lies broken: the point is lost, a gap where it snapped.
            keep = [(x, z) for (x, z) in out if z > 2.2]
            pts = [tuple(d * (tipr - z) + p * x) for (x, z) in [(0.18, 2.2)] + keep + [(-0.18, 2.2)]]
            mb.box((1.2, 0.3, 0.012), tuple(d * (tipr - 1.0) + Vector((0, 0, 0.04))), m["slate"], rot=(0, 0, math.degrees(a) + 8))
        zprism(mb, [(q[0], q[1]) for q in pts], 0.03, 0.044, m["slate"])
        g = tipr - 4.4
        zprism(mb, [tuple(d * (g + dz) + p * dx)[:2] for (dx, dz) in ((-0.6, -0.07), (0.6, -0.07), (0.6, 0.07), (-0.6, 0.07))], 0.03, 0.05, m["bronze"])
    ob = mb.build("inlays")
    return v2.finish_objs([ob], "sv4_inlays")


# ------------------------------------------------------------------------- relief scenes --
def relief_fn(scene):
    def carve(mb, objs, m, h, hr):
        y = -1.3 + 0.1
        mb.box((2 * h - 0.4, 0.12, 0.12), (0, y, 1.62), m["lime_dark"])   # ground line
        sc = (1.0, 0.32, 1.0)
        z = 1.68
        if scene == "oath":
            for q in range(7):
                statue(objs, m, 2.2, "salute", ((q - 3) * 0.6, y, z), scale=sc, decimate=0.35, hood_=q % 2 == 0)
        elif scene == "vigil":
            mb.lathe([(0.08, 0.0), (0.38, 0.22), (0.42, 0.3)], (0, y, z), m["lime_dark"], 10, scale=(1, 0.4, 1))
            mb.prism([(-0.22, 0.3), (0.0, 1.2), (0.22, 0.3), (0.08, 0.7), (0.0, 0.45), (-0.08, 0.7)], 0.08, (0, y + 0.04, z), m["lime"])
            for q, x in enumerate((-2.0, -1.35, -0.7, 0.7, 1.35, 2.0)):
                statue(objs, m, 2.4, "kneel", (x, y, z), rot_z=(-90 if x < 0 else 90), scale=sc, decimate=0.35)
        elif scene == "sealing":
            mb.torus(0.75, 0.07, (0, y + 0.05, z + 0.8), m["lime"], rot=(90, 0, 0), segs=24, sides=5)
            mb.prism([(math.cos(math.tau * k / 14 + math.pi / 2) * (0.6 if k % 2 == 0 else 0.25),
                       z + 0.8 + math.sin(math.tau * k / 14 + math.pi / 2) * (0.6 if k % 2 == 0 else 0.25)) for k in range(14)], 0.06, (0, y + 0.05, 0), m["lime_dark"])
            for q, x in enumerate((-2.05, -1.5, -0.95, 0.95, 1.5, 2.05)):
                statue(objs, m, 2.3, "planted", (x, y, z), rot_z=(-25 if x < 0 else 25), scale=sc, decimate=0.35)
        else:  # the Seventh: six stand together; one walks away, the broken blade left behind
            for q, x in enumerate((-2.0, -1.45, -0.9, -0.35, 0.2, 0.75)):
                statue(objs, m, 2.3, "planted", (x, y, z), scale=sc, decimate=0.35, hood_=q % 2 == 1)
            statue(objs, m, 2.3, "planted", (1.85, y, z), rot_z=180.0, scale=sc, decimate=0.35)
            mb.prism([(x * 0.5, zz * 0.5) for (x, zz) in blade_outline(1.6, 0.22, 0.8, 0.35)], 0.06, (1.3, y + 0.06, z + 0.05), m["lime"], rot=(0, 75, 0))
    return carve


BAYS = {
    # name: (width, kind, style, relief)
    "sv4_bay_e1": (8.6, "niche", {"k": 1.6}, "oath"),
    "sv4_bay_e2": (10.0, "tracery", {"k": 1.45, "alt": False, "impost": "block"}, None),
    "sv4_bay_e3": (10.0, "niche", {"k": 1.75, "hood": False}, "sealing"),
    "sv4_bay_e4": (8.6, "tracery", {"k": 1.6}, None),
    "sv4_bay_w1": (8.6, "tracery", {"k": 1.75, "impost": "block"}, None),
    "sv4_bay_w2": (10.0, "niche", {"k": 1.45, "alt": False}, "vigil"),
    "sv4_bay_s1": (12.4, "niche", {"k": 1.35, "impost": "block"}, "seventh"),
}


def bay(name):
    W, kind, style, rel = BAYS[name]
    return v3.bay3(name, W, kind, style, relief_fn(rel) if rel else None)


JOBS = {("sv4_founder_%d" % i): (lambda i=i: founder_pier(i)) for i in range(7)}
JOBS.update({
    "sv4_shrine": shrine,
    "sv4_medallion": medallion,
    "sv4_inlays": inlays,
    "sv4_plinth": lambda: v3.plinth3("sv4_plinth", True),
    "sv4_vault_n": lambda: v3.vault3("sv4_vault_n", "plain", 7, True),
    "sv4_vault_oculus": lambda: v3.vault3("sv4_vault_oculus", "oculus", 7, True, True),
    "sv4_vault_broken": lambda: v3.vault3("sv4_vault_broken", "broken", 7, True),
    "sv4_vault_s": lambda: v3.vault3("sv4_vault_s", "plain", 0, True),
})
JOBS.update({k: (lambda k=k: bay(k)) for k in BAYS})

if __name__ == "__main__":
    for k, f in JOBS.items():
        if ONLY is None or k in ONLY:
            f()
    print("SANCTUM_V4_DONE")
