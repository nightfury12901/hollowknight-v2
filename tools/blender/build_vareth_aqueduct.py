"""Overgrown Aqueduct kit v2 (monumental civic engineering, then the forest).

  blender -b --factory-startup --python tools/blender/build_vareth_aqueduct.py

Writes assets/environment/vareth/aqueduct/{aqueduct_bay, aqueduct_broken, pier_footing}.glb
(+ .blend sources in assets/blender_sources/vareth/aqueduct/). vareth_kit.arch() prefers these
over the v1 pieces of the same name, so the location script is unchanged.

Gameplay dimensions are kept from v1 exactly: bay 12 m along X, piers at x = +-6 (2.4 x 3.6 m),
channel slab top at 16.65 m, channel walls at y = +-(D/2 + 0.18), copper lining at 16.68 m.
Added: stepped plinths, quoined piers with pilaster strips, moulded imposts, an archivolt over the
voussoirs, coursed spandrels with a carved roundel (leaf-and-root disc) on both faces, a dentilled
string course, small columns in the upper arcade, a cornice with dentils and a copper spout.
"""
import math
import os
import random

import bpy
from mathutils import Euler

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "..", "assets", "environment", "vareth", "aqueduct")
BLEND = os.path.join(HERE, "..", "..", "assets", "blender_sources", "vareth", "aqueduct")
os.makedirs(OUT, exist_ok=True)
os.makedirs(BLEND, exist_ok=True)
LIB = {"__name__": "vareth_arch_lib", "__file__": os.path.join(HERE, "build_vareth_arch.py")}
exec(compile(open(LIB["__file__"]).read(), LIB["__file__"], "exec"), LIB)
LIB["OUT"] = OUT
reset, box, cyl, torus, arch_ring = LIB["reset"], LIB["box"], LIB["cyl"], LIB["torus"], LIB["arch_ring"]
W, D = 12.0, 3.2


def finalize(name):
    LIB["finalize"](name)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(BLEND, name + ".blend"))


def plinth(x, rng):
    box((3.5, D + 1.5, 0.55), (x, 0, 0.0), "v_slate", bevel=0.08)
    box((3.05, D + 1.05, 0.4), (x, 0, 0.45), "v_civic", bevel=0.07)
    box((2.75, D + 0.75, 0.18), (x, 0, 0.72), "v_slate", bevel=0.05)


def quoined_pier(x, z0, z1, w, d, rng, course=0.7):
    z = z0
    i = 0
    while z < z1 - 0.01:
        h = min(course, z1 - z)
        long_ = i % 2 == 0
        ww = w + (0.12 if long_ else -0.06) + rng.uniform(-0.03, 0.03)
        dd = d + (-0.06 if long_ else 0.12) + rng.uniform(-0.03, 0.03)
        box((ww, dd, h - 0.035), (x + rng.uniform(-0.02, 0.02), 0, z + h * 0.5), "v_civic", bevel=0.06)
        z += h
        i += 1


def pilasters(x, z0, z1, w, d):
    for sy in (-1, 1):
        box((0.55, 0.18, z1 - z0), (x, sy * (d * 0.5 + 0.06), (z0 + z1) * 0.5), "v_civic", bevel=0.04)
        box((0.75, 0.3, 0.22), (x, sy * (d * 0.5 + 0.1), z1 - 0.05), "v_slate", bevel=0.03)   # pilaster capital
        box((0.75, 0.3, 0.22), (x, sy * (d * 0.5 + 0.1), z0 + 0.1), "v_slate", bevel=0.03)    # pilaster base


def impost(x, z):
    box((2.55, D + 0.55, 0.2), (x, 0, z), "v_slate", bevel=0.04)
    box((2.85, D + 0.85, 0.24), (x, 0, z + 0.22), "v_civic", bevel=0.06)
    box((3.05, D + 1.05, 0.2), (x, 0, z + 0.44), "v_slate", bevel=0.04)
    box((2.9, D + 0.92, 0.06), (x, 0, z + 0.12), "v_copper", bevel=0.0)


def roundel(cx, y, cz, r, face):
    """Carved leaf-and-root disc in the spandrel, on the face at y (face = +-1)."""
    rot = (math.pi * 0.5, 0, 0)
    cyl(r, 0.16, (cx, y + face * 0.05, cz), "v_civic", verts=20, rot=rot)
    torus(r, 0.07, (cx, y + face * 0.12, cz), "v_copper", rot=rot, seg=24)
    for i in range(6):
        a = math.tau * i / 6
        box((0.12, 0.08, r * 0.8), (cx + math.sin(a) * r * 0.42, y + face * 0.16, cz + math.cos(a) * r * 0.42), "v_slate", rot=(0, a, 0), bevel=0.02)
    cyl(r * 0.22, 0.12, (cx, y + face * 0.18, cz), "v_copper", verts=12, rot=rot)


def coursed_fill(x0, x1, z0, z1, rng, depth):
    z = z0
    row = 0
    while z < z1 - 0.05:
        h = min(0.55, z1 - z)
        x = x0 + (0.3 if row % 2 else 0.0)
        if row % 2:
            box((0.3 - 0.03, depth, h - 0.03), (x0 + 0.15, 0, z + h * 0.5), "v_civic", bevel=0.04)
        while x < x1 - 0.05:
            L = min(rng.uniform(0.7, 1.2), x1 - x)
            box((L - 0.035, depth + rng.uniform(-0.03, 0.03), h - 0.035), (x + L * 0.5, 0, z + h * 0.5), "v_civic", bevel=0.05)
            x += L
        z += h
        row += 1


def string_course(z, length, dentils=True):
    box((length, D + 0.9, 0.3), (0, 0, z), "v_slate", bevel=0.05)
    if dentils:
        n = int(length / 0.5)
        for i in range(n):
            x = -length * 0.5 + (i + 0.5) * length / n
            for sy in (-1, 1):
                box((0.24, 0.22, 0.2), (x, sy * (D * 0.5 + 0.5), z - 0.22), "v_civic", bevel=0.02)


def channel(rng, spout=True):
    box((W + 0.02, D + 0.8, 0.5), (0, 0, 16.4), "v_slate", bevel=0.05)
    for sy in (-1, 1):
        x = -W * 0.5
        while x < W * 0.5 - 0.05:
            L = min(rng.uniform(1.0, 1.6), W * 0.5 - x)
            box((L - 0.03, 0.45, 1.1), (x + L * 0.5, sy * (D * 0.5 + 0.18), 17.1), "v_civic", bevel=0.05)
            x += L
        box((W + 0.02, 0.62, 0.14), (0, sy * (D * 0.5 + 0.18), 17.72), "v_slate", bevel=0.03)   # coping
    box((W, D - 0.3, 0.06), (0, 0, 16.68), "v_copper", bevel=0.0)
    n = 12
    for i in range(n):
        x = -W * 0.5 + W * (i + 0.5) / n
        for sy in (-1, 1):
            box((W / n - 0.06, 0.32, 0.26), (x, sy * (D * 0.5 + 0.48), 16.25), "v_slate", bevel=0.03)
            box((0.2, 0.2, 0.18), (x, sy * (D * 0.5 + 0.55), 15.98), "v_civic", bevel=0.02)
    if spout:
        for sy in (-1, 1):
            box((0.55, 0.9, 0.3), (2.2, sy * (D * 0.5 + 0.75), 16.55), "v_civic", bevel=0.05)
            box((0.4, 0.5, 0.12), (2.2, sy * (D * 0.5 + 1.1), 16.42), "v_copper", bevel=0.02)


def aqueduct_bay():
    reset()
    rng = random.Random(311)
    for sx in (-1, 1):
        x = sx * W * 0.5
        plinth(x, rng)
        quoined_pier(x, 0.8, 9.0, 2.4, D + 0.4, rng)
        pilasters(x, 0.85, 8.95, 2.4, D + 0.4)
        impost(x, 9.0)
        quoined_pier(x, 9.65, 14.0, 1.8, D, rng, course=0.6)
    arch_ring(0.0, 9.65, W - 2.4, D, 1.1, "v_civic", rng=rng, blocks=17)
    arch_ring(0.0, 9.65, W - 2.4 + 2.2 + 0.1, D + 0.3, 0.3, "v_slate", rng=None, blocks=21, key=False)   # archivolt
    for sx in (-1, 1):
        coursed_fill(sx * W * 0.5 - (0.9 if sx > 0 else -0.9) - (1.5 if sx > 0 else 0.0), sx * W * 0.5 - (0.9 if sx > 0 else -0.9) + (0.0 if sx > 0 else 1.5), 11.6, 14.0, rng, D - 0.2)
        for face in (-1, 1):
            roundel(sx * 3.7, face * (D * 0.5 - 0.1), 12.9, 0.62, face)
    string_course(14.15, W + 0.05)
    for sx in (-1, 1):
        cx = sx * W * 0.25
        arch_ring(cx, 14.6, W * 0.5 - 2.2, D - 0.3, 0.55, "v_civic", rng=rng, blocks=9, key=False)
    for x in (-W * 0.5 + 1.1, 0.0, W * 0.5 - 1.1):
        for sy in (-1, 1):
            cyl(0.22, 0.9, (x, sy * (D * 0.5 - 0.5), 14.75), "v_civic", verts=12)
            box((0.6, 0.6, 0.16), (x, sy * (D * 0.5 - 0.5), 15.25), "v_slate", bevel=0.03)
    box((1.0, D - 0.2, 1.3), (0.0, 0, 15.2), "v_civic", bevel=0.05)
    channel(rng)
    finalize("aqueduct_bay")


def aqueduct_broken():
    """A bay whose upper arcade and channel fell: one pier snapped, half the arch hanging in the
    air, its voussoirs fallen into a rubble fan, the channel's copper lining torn and dangling."""
    reset()
    rng = random.Random(312)
    plinth(-W * 0.5, rng)
    quoined_pier(-W * 0.5, 0.8, 9.0, 2.4, D + 0.4, rng)
    pilasters(-W * 0.5, 0.85, 8.95, 2.4, D + 0.4)
    impost(-W * 0.5, 9.0)
    plinth(W * 0.5, rng)
    quoined_pier(W * 0.5, 0.8, 5.8, 2.4, D + 0.4, rng)
    for i in range(5):   # jagged break
        box((rng.uniform(0.5, 1.1), D + 0.3, rng.uniform(0.3, 0.9)), (W * 0.5 + rng.uniform(-0.8, 0.8), rng.uniform(-1.2, 1.2), 6.0 + rng.uniform(0.0, 0.6)), "v_civic", rot=(rng.uniform(-0.2, 0.2), rng.uniform(-0.2, 0.2), rng.uniform(-0.3, 0.3)), bevel=0.06)
    r_mid = (W - 2.4) * 0.5 + 0.55
    for i in range(7):
        a = math.pi - math.pi * (i + 0.5) / 17.0
        b = box((1.1, D, 2.0 * r_mid * math.sin(math.pi / 34.0) - 0.03), (math.cos(a) * r_mid, 0, 9.65 + math.sin(a) * r_mid), "v_civic", bevel=0.05)
        b.rotation_euler = Euler((0, -(a - math.pi * 0.5), 0))
    for i in range(22):
        s = rng.uniform(0.45, 1.2)
        box((s * 1.3, s, s * 0.7), (rng.uniform(-2.5, 7.5), rng.uniform(-4.0, 4.0), s * 0.3), "v_civic", rot=(rng.random(), rng.random(), rng.random()), bevel=0.06)
    for i in range(4):   # fallen voussoirs keep their wedge shape
        box((1.1, D * 0.8, 0.9), (rng.uniform(1.0, 5.0), rng.uniform(-2.0, 2.0), 0.4), "v_civic", rot=(0, rng.uniform(0.3, 1.2), rng.uniform(0, 3)), bevel=0.05)
    box((2.2, D - 0.4, 0.05), (-W * 0.5 + 1.8, 0, 9.0), "v_copper", rot=(0, 0.9, 0), bevel=0.0)   # torn lining hanging
    finalize("aqueduct_broken")


def pier_footing():
    """Stepped footing for a pier standing on low ground (scaled in Y by the location): 3.6 x 2.6 m."""
    reset()
    rng = random.Random(313)
    box((4.4, 3.4, 0.5), (0, 0, 0.25), "v_slate", bevel=0.08)
    z = 0.5
    i = 0
    while z < 4.0:
        h = 0.7
        box((3.6 + (0.1 if i % 2 else -0.05), 2.6 + (-0.05 if i % 2 else 0.1), h - 0.035), (0, 0, z + h * 0.5), "v_civic", bevel=0.06)
        z += h
        i += 1
    box((3.9, 2.9, 0.25), (0, 0, z + 0.12), "v_slate", bevel=0.04)
    finalize("pier_footing")


if __name__ == "__main__":
    aqueduct_bay()
    aqueduct_broken()
    pier_footing()
    print("VARETH_AQUEDUCT_DONE")
