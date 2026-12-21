"""The Rootbound Monarch v2 (BOSS_BIBLE: an old civic stone warden that the Growth swallowed and
the Crown's corruption woke). Same armature, bone names and clips as v1 (build_vareth_characters.py)
so monarch_boss.gd and the tests drive it unchanged; only the body is rebuilt:
  - stone mass broken into tilted warden plates (two stone tones) over the core lumps;
  - root strands spiralling over the body from the legs (tapered chains, two bark tones);
  - a recessed sap core with the roots parted round it (the weak point reads from range);
  - a warden helm with a copper visor and crest, root horns sweeping back, and a broken copper
    crown circlet with seven spikes (the Crown element);
  - legs as twisted root bundles with stone knee plates and splayed root toes;
  - seed pods on stalks along the spine, moss on the upward faces, rivets on the copper plates.

  blender -b --factory-startup --python tools/blender/build_vareth_monarch.py -- [out_dir]
Writes monarch.glb (back up the previous file first) and assets/blender_sources/vareth/monarch.blend.
"""
import math
import os
import random
import sys

from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(HERE, "build_vareth_characters.py"), encoding="utf-8").read()
_src = _src[: _src.rindex("run()")]
exec(compile(_src, "build_vareth_characters.py", "exec"))
import bpy  # noqa: E402  (already imported by the helpers)


def seg(mb, a, b, r0, r1, bone, mat, segs=7):
    d = Vector(b) - Vector(a)
    q = Vector((0, 0, 1)).rotation_difference(d.normalized())
    e = q.to_euler()
    mid = (Vector(a) + Vector(b)) * 0.5
    mb.cone(r0, r1, d.length + 0.04, tuple(mid), bone, mat, segs=segs, rot=(math.degrees(e.x), math.degrees(e.y), math.degrees(e.z)))


def strand(mb, pts, r0, r1, bone_of, mat, segs=7):
    n = len(pts)
    for i in range(n - 1):
        t0 = i / (n - 1)
        t1 = (i + 1) / (n - 1)
        seg(mb, pts[i], pts[i + 1], r0 + (r1 - r0) * t0, r0 + (r1 - r0) * t1, bone_of(pts[i]), mat, segs)


def build_monarch_v2(out):
    reset_scene()
    rng = random.Random(907)
    L, H = 4.6, 2.2
    hb = L * 0.5
    arm = make_armature("Monarch", quad_bones(L, H, neck=1.0, head=0.9, tail=1.4))
    bark = material("mon_bark", hexc("#2a2018"), 0.95)
    bark2 = material("mon_bark_old", hexc("#3a2e22"), 0.95)
    stone = material("mon_stone", hexc("#4a524c"), 0.85)
    stone2 = material("mon_stone_pale", hexc("#6e6a5a"), 0.85)
    copper = material("mon_copper", hexc("#5a6c56"), 0.45, 0.65)
    moss = material("mon_moss", hexc("#34502a"), 0.95)
    pod = material("mon_pod", hexc("#b8a070"), 0.8, 0.0, hexc("#e8d090"), 0.5)
    sap = material("mon_sap", hexc("#f0e8c0"), 0.3, 0.0, hexc("#ffe8a0"), 8.0)
    eye = material("mon_eye", hexc("#c8f080"), 0.3, 0.0, hexc("#c8f080"), 6.0)
    black = material("mon_blight", hexc("#0e0a0c"), 0.6)
    mb = MeshBuilder()

    def body_bone(p):
        return "chest" if p[1] > 0.0 else "body"

    # Core mass (darker; mostly hidden under plates and roots).
    mb.ball(1.25, (0, -hb * 0.4, H * 0.95), "body", stone, scale=(1.3, 1.6, 0.8), segs=12, rings=8)
    mb.ball(1.3, (0, hb * 0.4, H * 1.0), "chest", stone, scale=(1.35, 1.4, 0.85), segs=12, rings=8)
    # Warden plates: tilted slabs round the back and flanks.
    for i in range(16):
        a = math.pi * (0.1 + 0.8 * (i % 8) / 7.0)
        y = -1.6 + (i // 8) * 1.9 + rng.uniform(-0.3, 0.3)
        x = math.cos(a) * 1.55
        z = H * 0.95 + math.sin(a) * 1.0
        tilt = math.degrees(math.pi * 0.5 - a)
        mb.box((0.85 + rng.uniform(-0.15, 0.2), 1.0 + rng.uniform(-0.2, 0.3), 0.22), (x, y, z), body_bone((x, y, z)), stone2 if i % 3 else stone, rot=(rng.uniform(-8, 8), tilt, rng.uniform(-10, 10)))
    # Copper warden plates with rivets on the flanks.
    for i, (x, y, z, b) in enumerate(((1.55, 0.7, 1.25, "chest"), (-1.6, 0.4, 1.2, "chest"), (1.5, -1.1, 1.15, "body"), (-1.45, -1.0, 1.25, "body"))):
        s = 1 if x > 0 else -1
        mb.box((0.12, 1.0, 0.75), (x, y, z * H * 0.72), b, copper, rot=(0, s * 12, 0))
        for k in range(4):
            mb.ball(0.04, (x + s * 0.08, y - 0.4 + (k % 2) * 0.8, z * H * 0.72 - 0.28 + (k // 2) * 0.56), b, copper, segs=4, rings=3)
    # Moss on the upward faces.
    for i in range(7):
        x = rng.uniform(-0.9, 0.9)
        y = rng.uniform(-1.8, 1.6)
        mb.ball(0.38, (x, y, H * 1.45 + rng.uniform(-0.05, 0.1)), body_bone((x, y, 0)), moss, scale=(1.5, 1.2, 0.3), segs=6, rings=4)
    # Root strands spiralling up from the leg roots over the back.
    for k in range(10):
        side = 1 if k % 2 else -1
        y0 = -hb * 0.8 + (k // 2) * (L * 0.8 / 4.0)
        pts = []
        for j in range(7):
            t = j / 6
            ang = math.pi * (0.05 + 0.9 * t)
            r = 1.65 + 0.12 * math.sin(j * 1.7 + k)
            pts.append((side * math.cos(ang) * r, y0 + (t - 0.5) * 1.2 * side, H * 0.55 + math.sin(ang) * r * 0.75))
        strand(mb, pts, 0.2, 0.07, body_bone, bark if k % 3 else bark2, segs=7)
    # Blight: a few black roots creeping from the core (the Crown's corruption), restrained.
    for k in range(3):
        a = rng.uniform(-0.6, 0.6)
        pts = [(0.3 * math.sin(a), hb * 0.4 + 1.0, H * 0.9), (0.9 * math.sin(a + 0.5), hb * 0.2, H * 1.25), (1.2 * math.sin(a + 1.0), -0.3, H * 1.4)]
        strand(mb, pts, 0.09, 0.03, body_bone, black, segs=5)
    # Sap core: recessed, roots parted round it.
    cz = H * 0.85
    cy = hb * 0.4 + 1.12
    mb.ring(0.42, 0.1, (0, cy, cz), "chest", bark2, rot=(90, 0, 0), segs=14)
    for i in range(7):
        a = math.tau * i / 7.0
        mb.ball(0.1, (math.cos(a) * 0.22, cy + 0.06, cz + math.sin(a) * 0.22), "chest", sap, segs=6, rings=4)
        seg(mb, (math.cos(a) * 0.45, cy, cz + math.sin(a) * 0.45), (math.cos(a) * 1.0, cy - 0.35, cz + math.sin(a) * 0.95), 0.12, 0.05, "chest", bark, segs=6)
    mb.ball(0.2, (0, cy + 0.08, cz), "chest", sap, segs=8, rings=5)
    # Neck and warden helm.
    strand(mb, [(0, hb + 0.2, H + 0.2), (0, hb + 0.7, H + 0.6), (0, hb + 1.2, H + 0.95)], 0.6, 0.42, lambda p: "neck", bark)
    mb.box((0.95, 1.05, 0.72), (0, hb + 1.65, H + 1.05), "head", stone)
    mb.box((1.05, 0.25, 0.32), (0, hb + 2.15, H + 1.12), "head", copper)          # visor
    mb.box((0.7, 0.35, 0.2), (0, hb + 2.05, H + 0.72), "head", stone2, rot=(20, 0, 0))   # jaw plate
    for i in range(5):
        mb.box((0.06, 0.5 - abs(i - 2) * 0.08, 0.32), (-0.3 + i * 0.15, hb + 1.55, H + 1.55), "head", copper, rot=(-15, 0, 0))   # crest
    for side in (1, -1):
        mb.ball(0.085, (side * 0.26, hb + 2.2, H + 1.12), "head", eye, segs=6, rings=4)
        strand(mb, [(side * 0.45, hb + 1.7, H + 1.3), (side * 0.85, hb + 1.3, H + 1.75), (side * 1.05, hb + 0.6, H + 1.9), (side * 0.95, hb + 0.1, H + 1.7)], 0.13, 0.03, lambda p: "head", bark2, segs=6)
    # Broken crown circlet with seven spikes, tilted on the helm.
    cc = (0, hb + 1.6, H + 1.48)
    for i in range(14):
        if i in (3, 4):
            continue   # the break
        a0 = math.tau * i / 14
        a1 = math.tau * (i + 1) / 14
        seg(mb, (cc[0] + math.cos(a0) * 0.55, cc[1] + math.sin(a0) * 0.55, cc[2]), (cc[0] + math.cos(a1) * 0.55, cc[1] + math.sin(a1) * 0.55, cc[2]), 0.05, 0.05, "head", copper, segs=5)
    for i in range(7):
        a = math.tau * i / 7 + 0.4
        if i == 1:
            continue
        p = (cc[0] + math.cos(a) * 0.55, cc[1] + math.sin(a) * 0.55, cc[2])
        seg(mb, p, (p[0] * 1.15, p[1] + (p[1] - cc[1]) * 0.15, p[2] + 0.42), 0.06, 0.0, "head", copper, segs=4)
    # Legs: root bundles, stone knee plates, splayed root toes.
    for leg, shin, x, y in (("leg_fl", "shin_fl", 0.25, hb * 0.8), ("leg_fr", "shin_fr", -0.25, hb * 0.8), ("leg_bl", "shin_bl", 0.25, -hb * 0.83), ("leg_br", "shin_br", -0.25, -hb * 0.83)):
        lx = x * H * 2.5
        for k in range(3):
            a = math.tau * k / 3
            o = (math.cos(a) * 0.16, math.sin(a) * 0.16)
            seg(mb, (lx + o[0], y + o[1], H * 1.0), (lx + o[1] * 0.8, y - o[0] * 0.8, H * 0.5), 0.2, 0.17, leg, bark if k else bark2, segs=7)
            seg(mb, (lx + o[1] * 0.8, y - o[0] * 0.8, H * 0.5), (lx + o[0] * 1.3, y + o[1] * 1.3, 0.05), 0.18, 0.14, shin, bark if k else bark2, segs=7)
        mb.box((0.55, 0.3, 0.5), (lx, y + (0.25 if y > 0 else -0.25), H * 0.52), shin, stone2, rot=(10 if y > 0 else -10, 0, 0))
        for k in range(5):
            a = math.tau * k / 5 + 0.3
            seg(mb, (lx, y, 0.2), (lx + math.cos(a) * 0.8, y + math.sin(a) * 0.8, -0.05), 0.13, 0.02, shin, bark, segs=5)
    # Tail: a dragging root.
    strand(mb, [(0, -hb, H - 0.2), (0, -hb - 0.6, H - 0.7), (0.2, -hb - 1.2, H - 1.4), (-0.1, -hb - 1.7, 0.2)], 0.4, 0.06, lambda p: "tail", bark, segs=7)
    # Seed pods on stalks along the spine.
    for i in range(9):
        a = math.pi * (i / 8.0)
        x = math.cos(a) * 0.85
        y = -1.3 + i * 0.32 + math.sin(i * 1.3) * 0.2
        z = H * 1.5 + math.sin(a) * 0.45
        b = body_bone((x, y, z))
        seg(mb, (x * 0.7, y, z - 0.3), (x, y, z + 0.05), 0.07, 0.04, b, bark2, segs=5)
        mb.ball(0.22, (x, y, z + 0.25), b, pod, scale=(1.0, 1.0, 1.4), segs=8, rings=5)
    body = mb.build("Monarch", arm)
    extra = {
        "Sweep": (36, {
            1: {"neck": (0, 0, 0), "chest": (0, 0, 0), "leg_fr": (0, 0, 0), "head": (0, 0, 0)},
            14: {"neck": (0, 0, 45), "chest": (0, 0, 25), "leg_fr": (-50, 0, -40), "head": (0, 0, 20)},
            20: {"neck": (0, 0, -45), "chest": (0, 0, -30), "leg_fr": (20, 0, 50), "head": (0, 0, -25)},
            36: {"neck": (0, 0, 0), "chest": (0, 0, 0), "leg_fr": (0, 0, 0), "head": (0, 0, 0)},
        }, False),
        "Erupt": (44, {
            1: {"body": (0, 0, 0), "chest": (0, 0, 0), "neck": (0, 0, 0), "root": {"loc": (0, 0, 0)}},
            18: {"body": (-8, 0, 0), "chest": (-14, 0, 0), "neck": (-30, 0, 0), "root": {"loc": (0, 0, 0.6)}},
            24: {"body": (6, 0, 0), "chest": (10, 0, 0), "neck": (25, 0, 0), "root": {"loc": (0, 0, -0.2)}},
            44: {"body": (0, 0, 0), "chest": (0, 0, 0), "neck": (0, 0, 0), "root": {"loc": (0, 0, 0)}},
        }, False),
        "Climb": (40, {
            1: {"body": (-55, 0, 0), "leg_fl": (-60, 0, 0), "leg_fr": (-20, 0, 0), "leg_bl": (30, 0, 0), "leg_br": (60, 0, 0), "neck": (40, 0, 0)},
            20: {"body": (-55, 0, 0), "leg_fl": (-20, 0, 0), "leg_fr": (-60, 0, 0), "leg_bl": (60, 0, 0), "leg_br": (30, 0, 0), "neck": (40, 0, 10)},
            40: {"body": (-55, 0, 0), "leg_fl": (-60, 0, 0), "leg_fr": (-20, 0, 0), "leg_bl": (30, 0, 0), "leg_br": (60, 0, 0), "neck": (40, 0, 0)},
        }, True),
        "Stagger": (50, {
            1: {"root": {"loc": (0, 0, 0)}, "body": (0, 0, 0), "neck": (0, 0, 0), "leg_fl": (0, 0, 0), "leg_fr": (0, 0, 0)},
            15: {"root": {"loc": (0, 0, -0.5)}, "body": (0, 10, 0), "neck": (40, 0, 0), "leg_fl": (-40, 0, -20), "leg_fr": (-40, 0, 20)},
            40: {"root": {"loc": (0, 0, -0.55)}, "body": (0, 12, 0), "neck": (45, 0, 5), "leg_fl": (-40, 0, -20), "leg_fr": (-40, 0, 20)},
            50: {"root": {"loc": (0, 0, -0.5)}, "body": (0, 10, 0), "neck": (40, 0, 0), "leg_fl": (-40, 0, -20), "leg_fr": (-40, 0, 20)},
        }, True),
    }
    _quad_clips(arm, extra)
    blend_dir = os.path.join(HERE, "..", "..", "assets", "blender_sources", "vareth")
    os.makedirs(blend_dir, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(blend_dir, "monarch.blend"))
    export(os.path.join(out, "monarch.glb"), [arm, body])
    tris = sum(len(p.vertices) - 2 for p in body.data.polygons)
    print("VARETH_MONARCH tris", tris)


argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
build_monarch_v2(argv[0] if argv else os.path.join(HERE, "..", "..", "assets", "characters", "vareth"))
