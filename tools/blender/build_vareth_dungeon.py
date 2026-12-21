"""Rootbound Sanctum kit v2: the Three Living Seals and the architecture that lines the halls.

  blender -b --factory-startup --python tools/blender/build_vareth_dungeon.py

Writes assets/environment/vareth/dungeon/*.glb (+ .blend in assets/blender_sources/vareth/dungeon/).
seal_plinth / seal_disc keep the v1 origins and sizes (plinth on the floor, the disc's pivot at its
centre, pointer toward Blender +Y), so sanctum.gd's puzzle code drives them unchanged; vareth_kit
.arch() prefers these files over the v1 ones.
Hall dressing: hall_pilaster (8 m, scaled per room), frieze (6 m carved band), rib_arch (10 m span
ceiling rib), brazier (bronze bowl on a tripod), root_curtain (roots pouring from a ceiling crack),
wall_niche (statue niche with a warden figure).
Materials: v_slate, v_civic, v_copper, v_bronze, v_scar, v_bark, v_lamp, v_sap.
"""
import math
import os
import random

import bpy

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "..", "assets", "environment", "vareth", "dungeon")
BLEND = os.path.join(HERE, "..", "..", "assets", "blender_sources", "vareth", "dungeon")
os.makedirs(OUT, exist_ok=True)
os.makedirs(BLEND, exist_ok=True)
LIB = {"__name__": "vareth_arch_lib", "__file__": os.path.join(HERE, "build_vareth_arch.py")}
exec(compile(open(LIB["__file__"]).read(), LIB["__file__"], "exec"), LIB)
LIB["OUT"] = OUT
reset, box, cyl, torus, arch_ring = LIB["reset"], LIB["box"], LIB["cyl"], LIB["torus"], LIB["arch_ring"]


def finalize(name):
    LIB["finalize"](name)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(BLEND, name + ".blend"))


def seal_plinth():
    """Octagonal stepped base, a drum of six carved panels with copper inlay, six roots sunk into
    copper collars (the seal is alive: its roots run into the floor), a bronze rim with six ticks
    for the six positions. Disc seat at 1.5 m (the disc sits at +1.62)."""
    reset()
    rng = random.Random(401)
    cyl(1.85, 0.3, (0, 0, 0.15), "v_slate", verts=8)
    cyl(1.6, 0.25, (0, 0, 0.42), "v_civic", verts=8)
    cyl(1.25, 0.9, (0, 0, 0.98), "v_civic", verts=24, r2=1.15)
    for i in range(6):
        a = math.tau * (i + 0.5) / 6
        x, y = math.cos(a) * 1.18, math.sin(a) * 1.18
        box((0.75, 0.12, 0.62), (x, y, 0.98), "v_slate", rot=(0, 0, a + math.pi * 0.5), bevel=0.03)
        box((0.08, 0.06, 0.5), (math.cos(a) * 1.25, math.sin(a) * 1.25, 0.98), "v_copper", rot=(0, 0, a + math.pi * 0.5), bevel=0.0)
        box((0.4, 0.06, 0.06), (math.cos(a) * 1.25, math.sin(a) * 1.25, 1.12), "v_copper", rot=(0, 0, a + math.pi * 0.5), bevel=0.0)
    cyl(1.32, 0.12, (0, 0, 1.48), "v_bronze", verts=32)
    for i in range(6):
        a = math.tau * i / 6 + math.pi * 0.5
        box((0.08, 0.28, 0.06), (math.cos(a) * 1.22, math.sin(a) * 1.22, 1.56), "v_scar", rot=(0, 0, a + math.pi * 0.5), bevel=0.0)
    for i in range(6):
        a = math.tau * i / 6
        cx, cy = math.cos(a) * 1.5, math.sin(a) * 1.5
        torus(0.2, 0.05, (cx, cy, 0.6), "v_copper", seg=12)
        # root: from the collar down and out into the floor, tapering
        for k in range(4):
            t = k / 4
            r = 0.17 * (1 - t * 0.7)
            cyl(r, 0.55, (cx + math.cos(a) * t * 0.9, cy + math.sin(a) * t * 0.9, 0.5 - t * 0.55), "v_bark", verts=8, rot=(math.sin(a) * 0.9, -math.cos(a) * 0.9, 0), r2=r * 0.8)
    finalize("seal_plinth")


def seal_disc():
    """Bronze toothed crown ring round a slate disc carved with a leaf-and-root star; a raised
    pale pointer toward +Y; copper hub. Pivot at the centre."""
    reset()
    cyl(1.0, 0.2, (0, 0, 0), "v_slate", verts=36)
    torus(1.02, 0.07, (0, 0, 0.08), "v_bronze", seg=40)
    for i in range(24):
        a = math.tau * i / 24
        box((0.12, 0.16, 0.18), (math.cos(a) * 1.1, math.sin(a) * 1.1, 0.0), "v_bronze", rot=(0, 0, a + math.pi * 0.5), bevel=0.02)
    for i in range(7):
        a = math.tau * i / 7 + math.pi * 0.5
        box((0.1, 0.55, 0.05), (math.cos(a) * 0.5, math.sin(a) * 0.5, 0.12), "v_copper", rot=(0, 0, a - math.pi * 0.5), bevel=0.01)
        cyl(0.07, 0.05, (math.cos(a) * 0.82, math.sin(a) * 0.82, 0.12), "v_copper", verts=8)
    torus(0.62, 0.03, (0, 0, 0.11), "v_copper", seg=28)
    cyl(0.2, 0.18, (0, 0, 0.15), "v_bronze", verts=12, r2=0.14)
    box((0.24, 0.85, 0.12), (0, 0.6, 0.17), "v_scar", bevel=0.03)
    cyl(0.12, 0.12, (0, 1.08, 0.17), "v_scar", verts=3)
    finalize("seal_disc")


def hall_pilaster():
    """Engaged pilaster with base, fluted shaft and leaf capital, 8 m; back face at y = 0, the
    pilaster stands proud toward +Y; origin at floor."""
    reset()
    box((1.3, 0.75, 0.55), (0, 0.37, 0.27), "v_slate", bevel=0.05)
    box((1.1, 0.62, 0.25), (0, 0.31, 0.65), "v_civic", bevel=0.04)
    box((0.9, 0.45, 6.3), (0, 0.22, 3.9), "v_civic", bevel=0.03)
    for i in range(4):
        box((0.08, 0.06, 6.0), (-0.3 + i * 0.2, 0.47, 3.9), "v_slate", bevel=0.0)
    box((1.05, 0.58, 0.3), (0, 0.29, 7.2), "v_civic", bevel=0.04)
    for i in range(3):
        box((0.32, 0.12, 0.45), (-0.33 + i * 0.33, 0.6, 7.25), "v_copper", rot=(0.3, 0, 0), bevel=0.02)
    box((1.35, 0.8, 0.28), (0, 0.4, 7.6), "v_slate", bevel=0.04)
    finalize("hall_pilaster")


def frieze():
    """Carved band 6 m: a procession of figures bearing water and seedlings between root scrolls."""
    reset()
    rng = random.Random(402)
    box((6.0, 0.3, 1.1), (0, 0.15, 0), "v_civic", bevel=0.04)
    box((6.1, 0.42, 0.14), (0, 0.21, 0.58), "v_slate", bevel=0.03)
    box((6.1, 0.42, 0.14), (0, 0.21, -0.58), "v_slate", bevel=0.03)
    for i in range(7):
        x = -2.6 + i * 0.87
        box((0.26, 0.12, 0.55), (x, 0.34, -0.1), "v_civic", bevel=0.04)
        cyl(0.11, 0.12, (x, 0.34, 0.27), "v_civic", verts=10, rot=(math.pi * 0.5, 0, 0))
        if i % 2:
            cyl(0.13, 0.1, (x + 0.2, 0.36, 0.15), "v_copper", verts=10, rot=(math.pi * 0.5, 0, 0))
        else:
            box((0.05, 0.08, 0.4), (x + 0.2, 0.36, 0.2), "v_copper", rot=(0, 0.3, 0), bevel=0.0)
    for x in (-2.95, 2.95):
        torus(0.28, 0.05, (x, 0.32, 0.0), "v_copper", rot=(math.pi * 0.5, 0, 0), seg=16)
    finalize("frieze")


def rib_arch():
    """A ceiling rib spanning 10 m (springing at 0, crown at 3.6 m), voussoirs with a slate soffit;
    along X, origin at mid-span at springing height."""
    reset()
    rng = random.Random(403)
    arch_ring(0.0, 0.0, 9.0, 0.7, 0.6, "v_civic", rng=rng, blocks=13)
    arch_ring(0.0, 0.0, 9.0 + 1.2 + 0.05, 0.9, 0.16, "v_slate", rng=None, blocks=17, key=False)
    for sx in (-1, 1):
        box((0.9, 0.9, 0.35), (sx * 4.9, 0, -0.15), "v_slate", bevel=0.04)
        for i in range(3):
            box((0.22, 0.15, 0.4), (sx * 4.9 - sx * 0.25 + (i - 1) * 0.28 * 0, 0.48, -0.45 - i * 0.0), "v_copper", rot=(0.4, 0, 0), bevel=0.01) if i == 1 else None
    finalize("rib_arch")


def brazier():
    reset()
    for i in range(3):
        a = math.tau * i / 3
        cyl(0.05, 1.2, (math.cos(a) * 0.32, math.sin(a) * 0.32, 0.55), "v_bronze", verts=6, rot=(-math.sin(a) * 0.35, math.cos(a) * 0.35, 0))
    cyl(0.45, 0.3, (0, 0, 1.15), "v_bronze", verts=16, r2=0.3)
    torus(0.45, 0.04, (0, 0, 1.3), "v_bronze", seg=20)
    cyl(0.38, 0.06, (0, 0, 1.28), "v_lamp", verts=12)
    finalize("brazier")


def root_curtain():
    """Roots pouring down through a crack in the vault, 6 m drop, 3 m wide; origin at the ceiling."""
    reset()
    rng = random.Random(404)
    for k in range(18):
        x = rng.uniform(-1.5, 1.5)
        y = rng.uniform(-0.4, 0.4)
        L = rng.uniform(2.0, 6.0)
        segs = 5
        px, py = x, y
        for s in range(segs):
            r = 0.16 * (1 - s / segs) + 0.02
            h = L / segs
            nx, ny = px + rng.uniform(-0.15, 0.15), py + rng.uniform(-0.1, 0.1)
            cyl(r, h + 0.05, ((px + nx) * 0.5, (py + ny) * 0.5, -h * (s + 0.5)), "v_bark", verts=6, r2=r * 0.85)
            px, py = nx, ny
    for i in range(6):
        box((rng.uniform(0.6, 1.2), rng.uniform(0.4, 0.8), 0.3), (rng.uniform(-1.6, 1.6), rng.uniform(-0.6, 0.6), 0.1), "v_civic", rot=(rng.uniform(-0.3, 0.3), rng.uniform(-0.3, 0.3), rng.random()), bevel=0.05)
    finalize("root_curtain")


def wall_niche():
    """Arched niche with a hooded warden figure holding a seedling; 2.4 x 4 m; faces +Y."""
    reset()
    rng = random.Random(405)
    for sx in (-1, 1):
        box((0.5, 0.6, 3.0), (sx * 1.0, 0.3, 1.5), "v_civic", bevel=0.05)
    arch_ring(0.0, 3.0, 1.5, 0.6, 0.45, "v_civic", rng=rng, blocks=7)
    box((1.5, 0.15, 3.6), (0, 0.05, 1.8), "v_slate", bevel=0.0)
    box((2.6, 0.75, 0.35), (0, 0.38, 0.17), "v_slate", bevel=0.04)
    # figure: robe (tapered), hood, arms and the seedling
    cyl(0.42, 1.9, (0, 0.38, 1.3), "v_civic", verts=12, r2=0.26)
    cyl(0.25, 0.42, (0, 0.38, 2.42), "v_civic", verts=10, r2=0.18)
    cyl(0.2, 0.3, (0, 0.46, 2.4), "v_slate", verts=10, r2=0.16)
    for sx in (-1, 1):
        cyl(0.09, 0.7, (sx * 0.22, 0.55, 1.7), "v_civic", verts=8, rot=(1.1, 0, -sx * 0.3))
    cyl(0.05, 0.35, (0, 0.78, 1.95), "v_copper", verts=6)
    for i in range(4):
        a = math.tau * i / 4
        box((0.18, 0.04, 0.08), (math.cos(a) * 0.1, 0.78 + math.sin(a) * 0.1, 2.15), "v_copper", rot=(0, 0, a), bevel=0.0)
    finalize("wall_niche")


if __name__ == "__main__":
    for fn in (seal_plinth, seal_disc, hall_pilaster, frieze, rib_arch, brazier, root_curtain, wall_niche):
        fn()
    print("VARETH_DUNGEON_DONE")
