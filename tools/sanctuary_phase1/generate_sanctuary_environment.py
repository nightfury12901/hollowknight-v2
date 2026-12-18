"""
THE HOLLOW CROWN - Phase 1B: Last Sanctuary environment (vegetation) generator.

Run (background), from the folder that also holds generate_sanctuary_terrain.py:
    blender -b --python generate_sanctuary_environment.py
    blender -b --python generate_sanctuary_environment.py -- --out /some/dir

Output (default ./output):
    sanctuary_environment.glb     all scattered instances (shared meshes, so GLB stays small)
    assets/<Asset>_NN.glb         each reusable library asset on its own, origin at base centre
    environment_stats.json        instance / triangle counts

Uses the SAME deterministic heightfield as the terrain script (imported), so every instance
sits on the terrain in sanctuary_terrain.glb. Same coordinate rules: Blender Z-up, +Y north.

STATUS: Phase 1 complete (1A terrain, 1B vegetation, 1C props, 1D polish + validation).

COLLISION: instance / asset node names carry a Godot import suffix (see COLLISION below):
    "-convcol"  convex hull  -> Boulder
    "-col"      trimesh      -> RuinedWall, FallenPillar, AncientStone, BrokenBridgeStub
Everything else (grass, shrubs, trees, logs, rubble, paving, cairns...) is collision-free by design.

VALIDATION (printed at the end, also written to environment_stats.json):
    * every instance is re-checked against the terrain heightfield - floating / buried / floating-edge
      warnings are listed, nothing is silently moved.
    * every GLB is parsed after export; the script stops with a clear error if one is empty or corrupt.
"""
import bpy
import math
import os
import sys
import json
import re
import time
import itertools
import numpy as np

try:
    _HERE = os.path.dirname(os.path.abspath(__file__))
except NameError:
    _HERE = os.getcwd()
if _HERE not in sys.path:
    sys.path.insert(0, _HERE)
import generate_sanctuary_terrain as T   # noqa: E402

smoothstep = T.smoothstep
SEED = T.SEED + 7


_UID = itertools.count()      # one counter for every placed instance -> names are globally unique, so Blender
                              # never appends ".001" (which would push the -col suffix off the end of the name)


def C(h):
    return T.hex_lin(h)


def cmix(a, b, t):
    t = float(np.clip(t, 0, 1))
    return a + (b - a) * t


# ----------------------------------------------------------------------------
# MESH BUILDER + PRIMITIVES
# ----------------------------------------------------------------------------
class MB:
    def __init__(self):
        self.v, self.f, self.c = [], [], []

    def vert(self, p, c):
        self.v.append((float(p[0]), float(p[1]), float(p[2])))
        self.c.append(np.asarray(c, float))
        return len(self.v) - 1

    def face(self, *idx):
        self.f.append(tuple(idx))

    def mesh(self, name, mat, smooth=False):
        return T.mesh_from(name, self.v, self.f, colors=self.c, smooth=smooth, material=mat)

    def tris(self):
        return sum(1 if len(f) == 3 else 2 for f in self.f)


def tube(mb, pts, radii, sides, col_fn, rng, jag_end=0.0, cap_start=True):
    """Tapered tube along a polyline. col_fn(t, up_component) -> rgb."""
    pts = np.asarray(pts, float)
    n = len(pts)
    rings = []
    for i in range(n):
        t = pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]
        t = t / (np.linalg.norm(t) + 1e-9)
        up = np.array([1.0, 0, 0]) if abs(t[2]) > 0.95 else np.array([0, 0, 1.0])
        u = np.cross(t, up)
        u /= np.linalg.norm(u)
        v = np.cross(t, u)
        idx = []
        for k in range(sides):
            a = 2 * math.pi * k / sides
            d = math.cos(a) * u + math.sin(a) * v
            r = radii[i] * (1 + (rng.uniform(-jag_end, jag_end) if (i == n - 1 and jag_end) else 0))
            idx.append(mb.vert(pts[i] + d * r, col_fn(i / max(1, n - 1), d[2])))
        rings.append(idx)
    for a, b in zip(rings[:-1], rings[1:]):
        for k in range(sides):
            k2 = (k + 1) % sides
            mb.face(a[k], a[k2], b[k2], b[k])
    ce = mb.vert(pts[-1], col_fn(1.0, 0.0))
    for k in range(sides):
        mb.face(ce, rings[-1][k], rings[-1][(k + 1) % sides])
    if cap_start:
        cs = mb.vert(pts[0], col_fn(0.0, 0.0))
        for k in range(sides):
            mb.face(cs, rings[0][(k + 1) % sides], rings[0][k])


def blob(mb, rng, cx, cy, cz, rx, ry, rz, sides, col_fn, jit=0.15):
    """Rounded low-poly dome (open bottom, bury it). col_fn(height_frac, k) -> rgb."""
    ang = np.linspace(0, 2 * math.pi, sides, endpoint=False) + rng.uniform(-0.15, 0.15, sides)
    rings = []
    for h, rr in ((0.0, 0.92), (0.42, 1.0), (0.80, 0.62)):
        idx = []
        for k in range(sides):
            j = 1 + rng.uniform(-jit, jit)
            p = (cx + math.cos(ang[k]) * rx * rr * j, cy + math.sin(ang[k]) * ry * rr * j,
                 cz + rz * h * (1 + rng.uniform(-0.08, 0.08)))
            idx.append(mb.vert(p, col_fn(h, k)))
        rings.append(idx)
    top = mb.vert((cx, cy, cz + rz * (1 + rng.uniform(-0.05, 0.05))), col_fn(1.0, 0))
    for a, b in zip(rings[:-1], rings[1:]):
        for k in range(sides):
            k2 = (k + 1) % sides
            mb.face(a[k], a[k2], b[k2], b[k])
    for k in range(sides):
        mb.face(top, rings[-1][k], rings[-1][(k + 1) % sides])


def add_roots(mb, rng, n, spread, r0, z0=0.5):
    col = lambda t, nz: cmix(C("#3b2f26"), C("#241c17"), t)
    base = rng.uniform(0, 6.28)
    for i in range(n):
        a = base + i * 2 * math.pi / n + rng.uniform(-0.35, 0.35)
        s = spread * rng.uniform(0.75, 1.2)
        ca, sa = math.cos(a), math.sin(a)
        pts = [(ca * 0.15, sa * 0.15, z0 * r0 * 2), (ca * s * 0.35, sa * s * 0.35, r0 * 0.9),
               (ca * s * 0.7 + rng.uniform(-.2, .2), sa * s * 0.7 + rng.uniform(-.2, .2), r0 * 0.35),
               (ca * s, sa * s, -r0 * 0.5)]
        tube(mb, pts, [r0 * 0.95, r0 * 0.6, r0 * 0.32, r0 * 0.08], 5, col, rng)


# ----------------------------------------------------------------------------
# VEGETATION GENERATORS  (each returns (MB, material_key))
# ----------------------------------------------------------------------------
def gen_pine(rng, v):
    mb = MB()
    H = rng.uniform(9, 16)
    snowy = v in (1, 3)
    lean = (rng.uniform(-0.05, 0.05), rng.uniform(-0.05, 0.05))
    bark = lambda t, nz: cmix(C("#3a2e26"), C("#2a211b"), t)
    tube(mb, [(0, 0, -0.5), (lean[0] * H * .5, lean[1] * H * .5, H * .45), (lean[0] * H, lean[1] * H, H * .92)],
         [0.55 * H / 12, 0.32 * H / 12, 0.05], 6, bark, rng)
    z0 = H * rng.uniform(0.17, 0.24)
    tiers = int(rng.randint(5, 8))
    Rmax = H * rng.uniform(0.17, 0.23)
    dark, mid, tip, snow = C("#1b2b22"), C("#2c4533"), C("#52704f"), C("#cfd8de")
    under = C("#121c16")
    for i in range(tiers):
        f = i / tiers
        zb = z0 + (H - z0) * f ** 0.95
        zt = min(H * 1.02, zb + (H - z0) / tiers * 2.1)
        r = max(0.45, Rmax * (1 - f) ** 0.9 + 0.2)
        cx, cy = lean[0] * zb, lean[1] * zb
        apex = mb.vert((lean[0] * zt, lean[1] * zt, zt), cmix(mid, snow, 0.55) if snowy and i >= tiers - 3 else cmix(mid, tip, 0.6))
        outer, inner = [], []
        sides = 8
        for k in range(sides):
            a = 2 * math.pi * k / sides + rng.uniform(-0.12, 0.12)
            rr = r * (1.0 if k % 2 == 0 else 0.76) * rng.uniform(0.88, 1.12)
            dz = 0.0 if k % 2 == 0 else -0.22
            outer.append(mb.vert((cx + math.cos(a) * rr, cy + math.sin(a) * rr, zb + dz), cmix(dark, mid, 0.35 + 0.4 * rng.rand())))
            inner.append(mb.vert((cx + math.cos(a) * r * 0.3, cy + math.sin(a) * r * 0.3, zb + (zt - zb) * 0.2), under))
        for k in range(sides):
            k2 = (k + 1) % sides
            mb.face(apex, outer[k], outer[k2])
            mb.face(outer[k2], outer[k], inner[k], inner[k2])
    return mb, "veg"


def gen_dead_tree(rng, v):
    mb = MB()
    H = rng.uniform(6, 12)
    corrupt = (v == 2)
    wood, bone, tipc, vio = C("#463c33"), C("#8f8878"), C("#a39b8a"), C("#7a45a8")
    lx, ly = rng.uniform(-0.12, 0.12), rng.uniform(-0.12, 0.12)
    n = 6
    zs = np.linspace(-0.4, H, n)
    wob = [(lx * z + rng.uniform(-.25, .25) * (0 < i < n - 1), ly * z + rng.uniform(-.25, .25) * (0 < i < n - 1), z) for i, z in enumerate(zs)]
    br = 0.5 * H / 9
    radii = [br * (1 - 0.88 * (i / (n - 1))) for i in range(n)]
    col = lambda t, nz: cmix(wood, bone, t * 0.6 + 0.2 * (nz > 0.5))
    tube(mb, wob, radii, 6, col, rng, jag_end=0.35)
    for _ in range(int(rng.randint(4, 8))):
        t = rng.uniform(0.3, 0.92)
        i = min(n - 2, int(t * (n - 1)))
        p0 = np.array(wob[i]) + (np.array(wob[i + 1]) - np.array(wob[i])) * (t * (n - 1) - i)
        a, el = rng.uniform(0, 6.28), rng.uniform(0.35, 1.0)
        L = rng.uniform(1.6, 3.6) * (1 - 0.5 * t)
        d = np.array([math.cos(a) * math.cos(el), math.sin(a) * math.cos(el), math.sin(el)])
        pts = [p0, p0 + d * L * 0.45 + [0, 0, 0.15], p0 + d * L + [0, 0, 0.5 * rng.rand()]]
        r0 = max(0.07, radii[i] * 0.45)
        cf = (lambda tt, nz: cmix(cmix(wood, bone, 0.5), vio, max(0, (tt - 0.55) * 2.2))) if corrupt else (lambda tt, nz: cmix(wood, tipc, tt))
        tube(mb, pts, [r0, r0 * 0.5, 0.025], 4, cf, rng)
    add_roots(mb, rng, 4, 1.7 * H / 9, 0.28 * H / 9)
    return mb, "veg"


def gen_shrub(rng, v):
    mb = MB()
    pal = [("#33422f", "#5a6b45"), ("#4a4130", "#7d7352"), ("#26382f", "#46604a")][v % 3]
    lo, hi = C(pal[0]), C(pal[1])
    frost = C("#b9c4c6")
    nb = int(rng.randint(4, 7))
    sc = [1.0, 0.8, 1.3][v % 3]
    for _ in range(nb):
        cx, cy = rng.uniform(-0.8, 0.8) * sc, rng.uniform(-0.8, 0.8) * sc
        r = rng.uniform(0.7, 1.2) * sc
        fc = lambda h, k, lo=lo, hi=hi: cmix(cmix(lo, hi, h), frost, 0.35 * (h > 0.9))
        blob(mb, rng, cx, cy, -0.12, r, r * rng.uniform(.85, 1.15), r * rng.uniform(.7, 1.0), 7, fc)
    if v == 1:   # dry thorn twigs
        for _ in range(7):
            a = rng.uniform(0, 6.28)
            d = np.array([math.cos(a), math.sin(a), rng.uniform(0.6, 1.4)])
            p0 = np.array([rng.uniform(-.3, .3), rng.uniform(-.3, .3), 0.2])
            tube(mb, [p0, p0 + d * 0.7, p0 + d * 1.3 + [0, 0, .2]], [0.04, 0.03, 0.012], 3, lambda t, nz: cmix(C("#5a5043"), C("#a39b8a"), t), rng, cap_start=False)
    return mb, "veg"


def gen_grass(rng, v):
    mb = MB()
    base = C("#46452f")
    tipc = [C("#a39d6e"), C("#7d8450"), C("#b9c4c6")][v % 3]
    nb = int(rng.randint(8, 13))
    for _ in range(nb):
        a, dist = rng.uniform(0, 6.28), rng.uniform(0, 0.28)
        bx, by = math.cos(a) * dist, math.sin(a) * dist
        h = rng.uniform(0.5, 1.0)
        w = rng.uniform(0.07, 0.11)
        ba = rng.uniform(0, 6.28)
        d = np.array([math.cos(ba), math.sin(ba), 0.0])
        s = np.array([-d[1], d[0], 0.0])
        bend = rng.uniform(0.15, 0.45)
        p = np.array([bx, by, -0.02])
        l0, r0 = mb.vert(p - s * w, base), mb.vert(p + s * w, base)
        pm = p + d * bend * h * 0.3 + [0, 0, h * 0.55]
        l1, r1 = mb.vert(pm - s * w * 0.7, cmix(base, tipc, 0.45)), mb.vert(pm + s * w * 0.7, cmix(base, tipc, 0.45))
        pt = p + d * bend * h + [0, 0, h]
        t1 = mb.vert(pt, tipc)
        mb.face(l0, r0, r1, l1)
        mb.face(l1, r1, t1)
    return mb, "grass"


def gen_moss_rock(rng, v):
    mb = MB()
    rockd, rockl, moss, mossl, snow = C("#3a3e45"), C("#6a6e74"), C("#43572f"), C("#6a7f45"), C("#d3dbe2")
    nblob = [1, 2, 2, 1][v % 4]
    for b in range(nblob):
        r = rng.uniform(1.0, 2.2) * (0.75 if b else 1.0)
        rz = r * ([0.95, 0.8, 1.0, 0.5][v % 4])
        off = (rng.uniform(-0.8, 0.8) * bool(b), rng.uniform(-0.8, 0.8) * bool(b))
        seed = rng.uniform(0, 9)
        def fc(h, k, seed=seed):
            patch = 0.5 + 0.5 * math.sin(k * 2.3 + seed)
            m = smoothstep(0.30, 0.65, h * 0.9 + patch * 0.35)
            c = cmix(rockd, rockl, h)
            if v % 4 == 3:
                return cmix(c, snow, smoothstep(0.5, 0.9, h))
            return cmix(c, cmix(moss, mossl, patch), m * 0.9)
        blob(mb, rng, off[0], off[1], -0.3 * rz, r * rng.uniform(1.0, 1.2), r, rz, 8, fc, jit=0.2)
    return mb, "veg"


def gen_roots(rng, v):
    mb = MB()
    r0 = 0.42 + 0.08 * v
    if v == 2:   # standalone broken stump
        col = lambda t, nz: cmix(C("#3b2f26"), C("#6e675c"), t * 0.7)
        tube(mb, [(0, 0, -0.3), (0.05, 0, 0.5), (0.1, 0.05, 1.05)], [r0 * 1.15, r0 * 0.95, r0 * 0.8], 7, col, rng, jag_end=0.3)
    add_roots(mb, rng, 5 + v, 2.4, r0)
    return mb, "veg"


def gen_log(rng, v):
    mb = MB()
    L = rng.uniform(4.0, 8.0)
    r = rng.uniform(0.32, 0.55)
    bark, dry, moss = C("#3a2e26"), C("#6e675c"), C("#4a5d36")
    seed = rng.uniform(0, 9)
    col = lambda t, nz: cmix(cmix(bark, dry, 0.3 * rng.rand()), moss, 0.85 * smoothstep(0.3, 0.8, nz) * (math.sin(t * 11 + seed) > -0.2))
    n = 6
    xs = np.linspace(-L / 2, L / 2, n)
    pts = [(x, rng.uniform(-0.12, 0.12) * (0 < i < n - 1), r * 0.8 + 0.05 * math.sin(i)) for i, x in enumerate(xs)]
    tube(mb, pts, [r * 1.05, r, r * 0.95, r * 0.95, r * 0.88, r * 0.82], 7, col, rng, jag_end=0.3)
    for _ in range(int(rng.randint(1, 4))):   # stubs
        i = int(rng.randint(1, n - 1))
        p0 = np.array(pts[i])
        d = np.array([rng.uniform(-.3, .3), rng.choice([-1, 1]) * rng.uniform(.5, 1), rng.uniform(.4, 1.0)])
        d /= np.linalg.norm(d)
        tube(mb, [p0, p0 + d * 0.6, p0 + d * 1.1], [r * 0.3, r * 0.2, r * 0.12], 4, lambda t, nz: cmix(bark, dry, t), rng, cap_start=False)
    return mb, "veg"


# ----------------------------------------------------------------------------
# PROP GENERATORS (Phase 1C) - stone, ruins, landmarks. Material key "stone".
# ----------------------------------------------------------------------------
S_DARK, S_MID, S_BONE, S_LIGHT = C("#3f434a"), C("#6e6f70"), C("#9a9486"), C("#b8b2a2")
MOSS_C, SNOW_C, VIOLET_C, WARM_C = C("#4a5d36"), C("#d3dbe2"), C("#6a3f8f"), C("#e8dcc8")
IRON_C, RUST_C, SOOT_C = C("#3f444c"), C("#7a5a3c"), C("#1c1a1a")


def _rot(p, yaw, tx, ty):
    x, y, z = p
    c, s = math.cos(tx), math.sin(tx)
    y, z = y * c - z * s, y * s + z * c
    c, s = math.cos(ty), math.sin(ty)
    x, z = x * c + z * s, -x * s + z * c
    c, s = math.cos(yaw), math.sin(yaw)
    return (x * c - y * s, x * s + y * c, z)


def stone_fn(rng, moss=0.2, snow=0.0, tone=None):
    base = cmix(S_MID, S_BONE, rng.uniform(0.15, 0.85) if tone is None else tone)
    mossy, snowy = rng.rand() < moss, rng.rand() < snow

    def fn(level, k):
        c = cmix(S_DARK, base, 0.55 + 0.2 * level) * (0.94 + 0.12 * rng.rand())
        if level == 2:
            if snowy:
                c = cmix(c, SNOW_C, 0.75)
            elif mossy and k % 3:
                c = cmix(c, MOSS_C, 0.7)
        return c
    return fn


def bbox(mb, rng, c, size, yaw=0.0, tilt=(0.0, 0.0), cham=0.14, jit=0.05, broken=0.0,
         inset=0.14, shoulder=0.86, col=None, bottom=False):
    """Bevelled, chamfered block. c = base-centre. 3 rings x 8 verts: bevel on every edge."""
    sx, sy, sz = size
    hx, hy = sx / 2, sy / 2
    m = min(sx, sy)
    ch = min(cham * m, hx * 0.5, hy * 0.5)
    ins = inset * m

    def rr(a, b, k):
        k = min(k, a * 0.9, b * 0.9)
        return [(a, -b + k), (a, b - k), (a - k, b), (-a + k, b), (-a, b - k), (-a, -b + k), (-a + k, -b), (a - k, -b)]
    levels = [(0.0, rr(hx, hy, ch)), (sz * shoulder, rr(hx, hy, ch)),
              (sz, rr(max(hx - ins, hx * 0.3), max(hy - ins, hy * 0.3), ch + ins * 0.4))]
    rings = []
    for li, (z, pts) in enumerate(levels):
        idx = []
        for (px, py) in pts:
            jx, jy = rng.uniform(-jit, jit, 2) * m
            jz = rng.uniform(-broken, broken) * sz if li == 2 else (rng.uniform(-jit, jit) * sz * 0.3 if li == 1 else 0.0)
            p = _rot((px + jx, py + jy, z + jz), yaw, tilt[0], tilt[1])
            idx.append(mb.vert((p[0] + c[0], p[1] + c[1], p[2] + c[2]), col(li, len(idx)) if col else S_MID))
        rings.append(idx)
    for a, b in zip(rings[:-1], rings[1:]):
        for k in range(8):
            mb.face(a[k], a[(k + 1) % 8], b[(k + 1) % 8], b[k])
    tp = _rot((0, 0, sz), yaw, tilt[0], tilt[1])
    tc = mb.vert((tp[0] + c[0], tp[1] + c[1], tp[2] + c[2]), col(2, 0) if col else S_MID)
    for k in range(8):
        mb.face(tc, rings[2][k], rings[2][(k + 1) % 8])
    if bottom:
        bc = mb.vert(c, S_DARK)
        for k in range(8):
            mb.face(bc, rings[0][(k + 1) % 8], rings[0][k])
    return rings


class RockGen:
    """Wraps terrain script's faceted rock_mass so boulders fit the library interface."""
    def __init__(self, rng, r, h, sides, layers, taper, lean):
        self.a = (rng, r, h, sides, layers, taper, lean)

    def mesh(self, name, mat, smooth=False):
        rng, r, h, sides, layers, taper, lean = self.a
        return T.rock_mass(name, rng, r, h, sides=sides, layers=layers, taper=taper, lean=lean, embed=1.4, material=mat)

    def tris(self):
        _, _, _, sides, layers, _, _ = self.a
        return (2 * layers + 1) * sides * 2 + sides


def gen_boulder(rng, v):
    spec = [(3.2, 3.4, 9, 3, 0.40, (0, 0)), (2.4, 5.5, 8, 5, 0.50, (0.05, 0.03)),
            (4.2, 2.6, 11, 3, 0.35, (0, 0)), (3.0, 4.2, 7, 4, 0.60, (-0.08, 0.04))][v]
    r, h, sides, layers, taper, lean = spec
    return RockGen(rng, r * rng.uniform(0.92, 1.1), h * rng.uniform(0.92, 1.1), sides, layers, taper, lean), "stone"


def gen_fragments(rng, v):
    mb = MB()
    n, sc = [5, 7, 4, 6][v], [1.0, 0.8, 1.3, 0.7][v]
    for i in range(n):
        a, d = rng.uniform(0, 6.28), rng.uniform(0, 1.3) * sc
        sz = (rng.uniform(0.45, 1.1) * sc, rng.uniform(0.35, 0.9) * sc, rng.uniform(0.25, 0.6) * sc)
        bbox(mb, rng, (math.cos(a) * d, math.sin(a) * d, -0.12 * sc), sz, yaw=rng.uniform(0, 6.28),
             tilt=(rng.uniform(-.45, .45), rng.uniform(-.45, .45)), broken=0.18, inset=0.2,
             col=stone_fn(rng, 0.35, 0.15))
    return mb, "stone"


def gen_wall(rng, v):
    mb = MB()
    L, th = [7.0, 5.5, 8.0, 3.2][v], rng.uniform(1.0, 1.3)
    n = max(3, int(L / 1.2))
    w = L / n
    bbox(mb, rng, (0, 0, -0.4), (L + 0.2, th * 1.12, 1.0), cham=0.08, col=stone_fn(rng, 0.5, 0.1))
    secs = []   # (cx, cy, wx, wy, h)
    for i in range(n):
        x = -L / 2 + w * (i + 0.5)
        f = i / max(1, n - 1)
        if v == 0:
            h = 3.6 * (1 - 0.65 * f ** 1.4)
        elif v == 1:
            h = 3.2 * (1 - 0.4 * f)
        elif v == 2:
            h = 4.2 if (i < 2 or i >= n - 2) else rng.uniform(0.6, 1.4)
        else:
            h = [5.2, 4.4, 3.2][i % 3]
        secs.append((x, 0.0, w * 0.96, th, h * rng.uniform(0.75, 1.1)))
    if v == 1:   # L-shaped corner: second leg runs +Y
        for j in range(4):
            secs.append((-L / 2 + th / 2, (j + 1) * w * 0.96, th, w * 0.96, 2.8 * (1 - 0.18 * j) * rng.uniform(0.7, 1.1)))
    for (cx, cy, wx, wy, h) in secs:
        bbox(mb, rng, (cx, cy, 0.5), (wx, wy, h), yaw=rng.uniform(-0.03, 0.03), tilt=(rng.uniform(-.03, .03), rng.uniform(-.03, .03)),
             broken=0.22, inset=0.1, cham=0.1, col=stone_fn(rng, 0.3, 0.2))
    return mb, "stone"


def gen_pillar(rng, v):
    mb = MB()
    r = rng.uniform(0.55, 0.75)
    fn_seed = rng.uniform(0, 9)
    col = lambda t, nz: cmix(cmix(S_MID, S_BONE, 0.5 + 0.2 * math.sin(t * 9 + fn_seed)), MOSS_C, 0.4 * (nz > 0.55))

    def drum(x0, x1, yoff=0.0, yaw=0.0, cap=False, jag=0.0):
        xs = [x0, x0 + 0.12, x0 + 0.38, x0 + 0.65, (x0 + x1) / 2, x1] if cap else list(np.linspace(x0, x1, 5))
        rad = [r * 1.15, r * 1.42, r * 1.42, r * 1.02, r, r * 0.97] if cap else [r * 1.0, r, r, r, r * 0.97]
        pts = []
        for x in xs:
            p = _rot((x - x0, 0, 0), yaw, 0, 0)
            pts.append((x0 + p[0], yoff + p[1], r * 0.92 + rng.uniform(-0.03, 0.03)))
        tube(mb, pts, rad, 10, col, rng, jag_end=jag)
    if v == 0:
        drum(-3.2, 3.0, cap=True, jag=0.3)
    elif v == 1:
        drum(-3.5, 0.5, cap=True)
        drum(1.4, 4.2, yoff=0.5, yaw=0.2, jag=0.3)
    else:
        drum(-2.5, 0.0, cap=True)
        drum(0.9, 2.6, yoff=-0.7, yaw=-0.4)
        drum(3.1, 4.5, yoff=0.2, yaw=0.15, jag=0.3)
        bbox(mb, rng, (-4.6, 1.2, -0.2), (1.8, 1.8, 0.7), yaw=0.2, col=stone_fn(rng, 0.5, 0.1))
    return mb, "stone"


def gen_standing(rng, v):
    mb = MB()
    fn = stone_fn(rng, 0.25, 0.15, tone=0.55)
    band = lambda lv, k: cmix(S_LIGHT, S_BONE, 0.35)
    if v == 2:   # trilithon
        for sgn in (-1, 1):
            bbox(mb, rng, (sgn * 1.6, 0, -0.7), (1.2, 0.8, 4.1), tilt=(0, -sgn * 0.1), inset=0.25, col=fn)
        bbox(mb, rng, (0, 0, 3.3), (3.6, 0.9, 0.7), broken=0.1, col=fn)
        return mb, "stone"
    w, d, h = 1.7, 0.95, rng.uniform(4.0, 5.0)
    tilt = (rng.uniform(-.05, .05), 0.13) if v == 1 else (0.0, 0.0)
    bbox(mb, rng, (0, 0, -0.8), (w, d, h + 0.8), tilt=tilt, cham=0.12, inset=0.28, broken=0.05, col=fn)
    for z in (1.2, 2.5):
        bbox(mb, rng, _rot((0, 0, z), 0, tilt[0], tilt[1]), (w * 1.05, d * 1.07, 0.22), tilt=tilt, cham=0.1, jit=0.01, col=band)
    if v == 3:   # corruption seam: violet slash with thin warm-white edge
        bbox(mb, rng, (w / 2 + 0.03, 0, 0.8), (0.07, 0.17, h * 0.7), jit=0.01, broken=0.1, col=lambda lv, k: VIOLET_C)
        bbox(mb, rng, (w / 2 + 0.035, 0.14, 0.8), (0.07, 0.04, h * 0.7), jit=0.005, col=lambda lv, k: WARM_C)
    return mb, "stone"


def _slab(mb, rng, cx, cy, w, d, tone_fn):
    top = rng.uniform(-0.05, 0.08)
    if rng.rand() < 0.2:     # cracked in two, one half sunk/tilted
        t = rng.uniform(0.35, 0.65)
        w1, w2 = w * t - 0.05, w * (1 - t) - 0.05
        bbox(mb, rng, (cx - w / 2 + w1 / 2, cy, -0.22), (w1, d, 0.28 + top), cham=0.07, inset=0.05, col=tone_fn)
        bbox(mb, rng, (cx + w / 2 - w2 / 2, cy, -0.30), (w2, d, 0.28 + top), tilt=(rng.uniform(-.1, .1), rng.uniform(-.1, .1)),
             cham=0.07, inset=0.05, col=tone_fn)
    else:
        bbox(mb, rng, (cx, cy, -0.22), (w, d, 0.28 + top), yaw=rng.uniform(-0.04, 0.04),
             tilt=(rng.uniform(-.04, .04), rng.uniform(-.04, .04)), cham=0.07, inset=0.05, col=tone_fn)


def gen_paving(rng, v):
    mb = MB()
    tone = stone_fn(rng, 0.35, 0.2, tone=0.65)
    cells = []
    if v == 0:      # 3x3 square patch, 6x6 m
        cells = [(-2 + 2 * i, -2 + 2 * j, 1.9, 1.9) for i in range(3) for j in range(3)]
    elif v == 1:    # road strip along X, ~9 x 4.5 m
        cells = [(-3.6 + 1.8 * i, -1.5 + 1.5 * j, 1.7, 1.4) for i in range(5) for j in range(3)]
    else:           # ring fragment: radial slabs
        for k in range(9):
            a = k * 0.55 - 1.2
            for rr in (1.6, 3.4):
                cells.append((math.cos(a) * rr, math.sin(a) * rr, 1.5, 1.7))
    for (cx, cy, w, d) in cells:
        if rng.rand() < 0.12:
            continue
        _slab(mb, rng, cx + rng.uniform(-.05, .05), cy + rng.uniform(-.05, .05), w * 0.93, d * 0.93, tone)
    return mb, "stone"


def gen_cairn(rng, v):
    mb = MB()
    n = [5, 7][v]
    z = -0.1
    for i in range(n):
        w = 1.2 * (1 - i / (n + 1)) + 0.25
        h = rng.uniform(0.22, 0.34)
        bbox(mb, rng, (rng.uniform(-.06, .06), rng.uniform(-.06, .06), z), (w, w * rng.uniform(.7, 1.0), h), yaw=rng.uniform(0, 6.28),
             cham=0.2, inset=0.15, col=stone_fn(rng, 0.1, 0.35, tone=0.3 + 0.4 * (i % 2)))
        z += h * 0.92
    return mb, "stone"


def gen_grave(rng, v):
    mb = MB()
    bbox(mb, rng, (0, 0, -0.3), (1.6, 1.0, 1.0), cham=0.1, col=stone_fn(rng, 0.4, 0.25, tone=0.5))
    iron = lambda lv, k: cmix(IRON_C, RUST_C, 0.55 * (lv == 0))
    tilt = (0.0, 0.0) if v == 0 else (0.0, 0.26)
    bbox(mb, rng, (0, 0, 0.65), (0.15, 0.5, 2.3), tilt=tilt, cham=0.2, jit=0.015, broken=0.12, inset=0.35, col=iron)
    cg = _rot((0, 0, 1.45), 0, *tilt)
    bbox(mb, rng, (cg[0], cg[1], 0.65 + cg[2]), (0.16, 1.0, 0.16), tilt=tilt, cham=0.2, jit=0.01, col=iron)
    return mb, "stone"


def gen_plinth(rng, v):
    mb = MB()
    bbox(mb, rng, (0, 0, -0.3), (1.6, 1.0, 1.0), cham=0.1, col=stone_fn(rng, 0.3, 0.3, tone=0.5))
    bbox(mb, rng, (0, 0, 0.69), (0.2, 0.62, 0.05), jit=0.0, cham=0.1, inset=0.0, col=lambda lv, k: S_DARK * 0.5)  # slot where a blade stood
    return mb, "stone"


def gen_waystone(rng, v):
    mb = MB()
    prof = [(-0.3, .62), (0, .62), (0.15, .5), (1.4, .46), (1.5, .56), (1.65, .46), (2.9, .42), (3.0, .52), (3.35, .30)]
    pts = [(0, 0, z) for z, _ in prof]
    rad = [r for _, r in prof]
    pale = C("#9aa0a8")
    col = lambda t, nz: cmix(cmix(pale, S_LIGHT, 0.3), VIOLET_C, (0.85 if v == 1 and t > 0.88 else 0.0))
    tube(mb, pts, rad, 8, col, rng, jag_end=0.12 if v == 1 else 0.0)
    if v == 1:
        bbox(mb, rng, (0.5, 0.3, 0.0), (0.6, 0.5, 0.35), tilt=(0.3, 0.2), col=lambda lv, k: cmix(pale, VIOLET_C, 0.35))
    return mb, "stone"


def gen_bridge(rng, v):
    mb = MB()
    st = stone_fn(rng, 0.3, 0.25, tone=0.6)
    bbox(mb, rng, (-1.2, 0, -1.2), (3.4, 4.6, 1.5), cham=0.06, col=st)                       # abutment
    bbox(mb, rng, (0.6, 0, -0.15), (6.0, 3.6, 0.6), tilt=(0, 0.04), broken=0.3, inset=0.05, cham=0.05, col=st)  # deck, broken end
    for s in (-1, 1):
        bbox(mb, rng, (0.4, s * 1.55, 0.4), (3.2 if s > 0 else 1.6, 0.45, 0.85), broken=0.3, cham=0.1, col=st)  # parapets
    bbox(mb, rng, (5.2, -2.6, -1.4), (1.2, 0.5, 0.5), yaw=0.6, tilt=(0.2, 0.1), col=st)           # fallen coping
    return mb, "stone"


def gen_camp(rng, v):
    mb = MB()
    for k in range(9):
        a = k * 2 * math.pi / 9
        bbox(mb, rng, (math.cos(a) * 1.1, math.sin(a) * 1.1, -0.1), (0.5, 0.4, 0.32), yaw=a, cham=0.2, col=stone_fn(rng, 0.1, 0.1))
    c = [mb.vert((0, 0, 0.03), SOOT_C)] + [mb.vert((math.cos(a) * 0.9, math.sin(a) * 0.9, 0.02), SOOT_C)
                                          for a in np.linspace(0, 2 * math.pi, 8, endpoint=False)]
    for k in range(8):
        mb.face(c[0], c[1 + k], c[1 + (k + 1) % 8])
    for a in (0.8, 3.6):
        p = np.array([math.cos(a) * 2.3, math.sin(a) * 2.3, 0.25])
        d = np.array([-math.sin(a), math.cos(a), 0.0])
        tube(mb, [p - d * 0.9, p, p + d * 0.9], [0.22, 0.24, 0.2], 6, lambda t, nz: cmix(C("#3a2e26"), C("#6e675c"), t * 0.5), rng)
    return mb, "stone"


# ----------------------------------------------------------------------------
# COLLISION NAMING (Godot import hints). Suffix goes at the very END of the node name.
# ----------------------------------------------------------------------------
COLLISION = {
    "Boulder": "-convcol",
    "RuinedWall": "-col",
    "FallenPillar": "-col",
    "AncientStone": "-col",
    "BrokenBridgeStub": "-col",
}


def col_suffix(key):
    return COLLISION.get(key, "")


# ----------------------------------------------------------------------------
# REGISTRIES  (Phase 1C extends these two lists with prop assets / scatter rules)
# ----------------------------------------------------------------------------
# key, generator, variants, collection, material key
LIBRARY_DEFS = [
    ("Pine", gen_pine, 4, "Env_Pines"),
    ("DeadTree", gen_dead_tree, 3, "Env_DeadTrees"),
    ("Shrub", gen_shrub, 3, "Env_Shrubs"),
    ("GrassCluster", gen_grass, 3, "Env_Grass"),
    ("MossRock", gen_moss_rock, 4, "Env_MossRocks"),
    ("RootCluster", gen_roots, 3, "Env_Roots"),
    ("FallenLog", gen_log, 3, "Env_Logs"),
]


def _pond_ok(f, x, y, margin):
    px, py, pr, _ = f["pond"]
    return math.hypot(x - px, y - py) > pr + margin


def _corruption(f, x, y):
    return max(1 - smoothstep(18, 55, float(T.sample(f["dsk"], x, y))), 1 - smoothstep(14, 42, float(T.sample(f["dp"], x, y))))


def _clump(f, x, y, sx=0.05, lo=0.38, hi=0.62, off=0):
    return float(smoothstep(lo, hi, f["nz"].fbm(x * sx + 11 + off, y * sx + 3, 3)))


def dens_pine(f, x, y):
    west = float(T.sample(f["west"], x, y))
    ed = float(T.sample(f["edge_d"], x, y))
    d = 0.10 + 0.85 * west + 0.25 * float(smoothstep(0.62, 0.82, ed)) * (1 - float(smoothstep(0.95, 1.05, ed)))
    return d * (0.25 + 0.9 * _clump(f, x, y))


def dens_dead(f, x, y):
    west = float(T.sample(f["west"], x, y))
    dc = math.hypot(x, y)
    rim = float(smoothstep(52, 62, dc)) * (1 - float(smoothstep(85, 110, dc)))
    return 0.04 + 0.40 * _corruption(f, x, y) + 0.12 * rim + 0.10 * west


def dens_shrub(f, x, y):
    return (0.05 + 0.10 * float(T.sample(f["west"], x, y))) * (0.3 + 1.0 * _clump(f, x, y, 0.07, 0.35, 0.6, 40)) \
        * (1 + 1.2 * (1 - float(smoothstep(4, 14, float(T.sample(f["river_d"], x, y))))))


def dens_grass(f, x, y):
    s = float(T.sample(f["slope"], x, y))
    return (0.10 + 0.5 * _clump(f, x, y, 0.06, 0.4, 0.62, 77)) * (1 - float(smoothstep(0.35, 0.5, s)))


def dens_mossrock(f, x, y):
    return (0.05 + 0.5 * (1 - float(smoothstep(3, 16, float(T.sample(f["river_d"], x, y)))))
            + 0.25 * float(T.sample(f["west"], x, y))) * (0.4 + _clump(f, x, y, 0.06, 0.3, 0.6, 20))


def dens_log(f, x, y):
    return 0.20 + 0.70 * float(T.sample(f["west"], x, y)) * (0.5 + _clump(f, x, y, 0.05, 0.4, 0.6, 5))


def sample_west_biased(rng):
    """Candidate positions for logs / stumps: 70% in the west forest band, 30% anywhere."""
    if rng.rand() < 0.7:
        return rng.uniform(-124, -52), rng.uniform(-118, 122)
    return rng.uniform(-124, 124), rng.uniform(-118, 122)


def pick_dead_variant(f, x, y, rng):
    if _corruption(f, x, y) > 0.35 and rng.rand() < 0.7:
        return 2
    return int(rng.randint(0, 2))


STUMPS_N = 16           # standalone RootCluster_02 stumps (scattered via SCATTER_SPECS, label "Stump")
# dict keys: key, count, dens, radius, scale, maxh, maxslope, clear(path, river, court, pad), orient, sink, variant(optional)
SCATTER_SPECS = [
    dict(key="Pine", count=380, dens=dens_pine, radius=1.7, scale=(0.8, 1.3), maxh=30, maxslope=0.75,
         clear=dict(path=6.5, river=6.0, court=54.0), sink=0.15, tries=200),
    dict(key="DeadTree", count=70, dens=dens_dead, radius=1.4, scale=(0.8, 1.25), maxh=42, maxslope=0.8,
         clear=dict(path=6.5, river=5.0, court=54.0), sink=0.2, variant=pick_dead_variant, tries=200),
    dict(key="Shrub", count=150, dens=dens_shrub, radius=1.1, scale=(0.8, 1.3), maxh=30, maxslope=0.7,
         clear=dict(path=4.8, river=3.5, court=46.0), sink=0.05, tries=400),
    dict(key="GrassCluster", count=280, dens=dens_grass, radius=0.5, scale=(0.8, 1.5), maxh=26, maxslope=0.5,
         clear=dict(path=4.0, river=3.0, court=40.0), sink=0.0),
    dict(key="MossRock", count=100, dens=dens_mossrock, radius=1.3, scale=(0.7, 1.5), maxh=40, maxslope=0.85,
         clear=dict(path=4.8, river=3.0, court=46.0), sink=0.1, tries=200),
    # logs + stumps: placed BEFORE pines/shrubs/grass (prio 0.5) so vegetation fills in around them,
    # sampled mostly in the west forest, tolerant of steeper ground, and backed by a density-free
    # second half of the attempts (relax=True) so the target count is actually reached.
    dict(key="FallenLog", count=30, dens=dens_log, radius=1.7, scale=(0.9, 1.3), maxh=32, maxslope=0.65,
         clear=dict(path=6.0, river=4.5, court=54.0), sink=0.0, orient="slope", prio=0.5,
         sampler=sample_west_biased, relax=True, tries=400),
    dict(key="RootCluster", label="Stump", name="Stump", count=STUMPS_N, dens=lambda f_, x, y: 0.25 + 0.75 * float(T.sample(f_["west"], x, y)),
         radius=1.4, scale=(0.9, 1.3), maxh=32, maxslope=0.75, clear=dict(path=6.0, river=4.5, court=54.0),
         sink=0.1, variant=lambda f_, x, y, r: 2, prio=0.5, sampler=sample_west_biased, relax=True, tries=400),
]
ROOT_ON_PINES = 42      # RootCluster flares placed at the base of this many pines

# ----------------------------------------------------------------------------
# PROP LIBRARY + SCATTER RULES (Phase 1C)
# ----------------------------------------------------------------------------
PROP_LIBRARY = [
    ("Boulder", gen_boulder, 4, "Env_Boulders"),
    ("StoneFragments", gen_fragments, 4, "Env_StoneFragments"),
    ("RuinedWall", gen_wall, 4, "Env_RuinedWalls"),
    ("FallenPillar", gen_pillar, 3, "Env_FallenPillars"),
    ("AncientStone", gen_standing, 4, "Env_AncientStones"),
    ("CrackedPaving", gen_paving, 3, "Env_Paving"),
    ("Cairn", gen_cairn, 2, "Env_Landmarks"),
    ("BladeGrave", gen_grave, 2, "Env_Landmarks"),
    ("EmptyPlinth", gen_plinth, 1, "Env_Landmarks"),
    ("Waystone", gen_waystone, 2, "Env_Landmarks"),
    ("BrokenBridgeStub", gen_bridge, 1, "Env_Landmarks"),
    ("CampRing", gen_camp, 1, "Env_Landmarks"),
]
LIBRARY_DEFS += PROP_LIBRARY


def _ring(f, x, y, a=56, b=64, c=92, d=115):
    dc = math.hypot(x, y)
    return float(smoothstep(a, b, dc)) * (1 - float(smoothstep(c, d, dc)))


def dens_boulder(f, x, y):
    ed = float(T.sample(f["edge_d"], x, y))
    rd = float(T.sample(f["river_d"], x, y))
    return 0.05 + 0.5 * float(smoothstep(0.62, 0.85, ed)) * (1 - float(smoothstep(0.98, 1.04, ed))) \
        + 0.25 * (1 - float(smoothstep(8, 24, rd))) + 0.15 * float(T.sample(f["west"], x, y))


def dens_rubble(f, x, y):
    dc = math.hypot(x, y)
    pd = float(T.sample(f["path_d"], x, y))
    return 0.04 + 0.45 * float(smoothstep(36, 44, dc)) * (1 - float(smoothstep(80, 110, dc))) + 0.3 * (1 - float(smoothstep(4, 14, pd)))


def dens_ruin(f, x, y):
    return 0.03 + 0.55 * _ring(f, x, y)


def dens_stone_any(f, x, y):
    return 0.08 + 0.5 * _clump(f, x, y, 0.04, 0.4, 0.65, 130)


PROP_SPECS = [
    dict(key="Boulder", count=44, dens=dens_boulder, radius=3.5, scale=(0.8, 1.5), maxh=45, maxslope=0.9,
         clear=dict(path=8.0, river=7.0, court=56.0), sink=0.3, prio=0),
    dict(key="RuinedWall", count=20, dens=dens_ruin, radius=4.2, scale=(0.9, 1.2), maxh=30, maxslope=0.5,
         clear=dict(path=7.0, river=8.0, court=56.0), sink=0.35, orient="tangent", prio=0),
    dict(key="FallenPillar", count=14, dens=dens_ruin, radius=3.4, scale=(0.9, 1.15), maxh=30, maxslope=0.5,
         clear=dict(path=6.5, river=8.0, court=54.0), sink=0.15, orient="slope", prio=0),
    dict(key="AncientStone", count=8, dens=dens_stone_any, radius=1.8, scale=(0.9, 1.2), maxh=34, maxslope=0.6,
         clear=dict(path=8.0, river=8.0, court=58.0), sink=0.2, prio=0,
         variant=lambda f, x, y, rng: int(rng.randint(0, 3)) if _corruption(f, x, y) < 0.3 else 3),
    dict(key="StoneFragments", count=110, dens=dens_rubble, radius=1.2, scale=(0.8, 1.4), maxh=45, maxslope=0.8,
         clear=dict(path=3.8, river=3.5, court=38.0), sink=0.05, prio=0),
]
SCATTER_SPECS += PROP_SPECS


def ground_rot(f, x, y, yaw, L, W):
    """Euler (roll, pitch, yaw) that lays a flat prop of length L / width W on the terrain."""
    c, s = math.cos(yaw), math.sin(yaw)
    z1, z2 = T.height_at(f, x - c * L / 2, y - s * L / 2), T.height_at(f, x + c * L / 2, y + s * L / 2)
    z3, z4 = T.height_at(f, x + s * W / 2, y - c * W / 2), T.height_at(f, x - s * W / 2, y + c * W / 2)
    return (math.atan2(z4 - z3, W) * 0.0 + math.atan2(z4 - z3, W), -math.atan2(z2 - z1, L), yaw), (z1 + z2 + z3 + z4) / 4


def path_pt(f, name, s):
    xs, ys, zs = f["paths"][name]
    i = int(np.clip(s, 1, len(xs) - 2))
    tx, ty = xs[i + 1] - xs[i - 1], ys[i + 1] - ys[i - 1]
    n = math.hypot(tx, ty)
    return float(xs[i]), float(ys[i]), tx / n, ty / n, len(xs)


def place_props_custom(f, rng, lib, colls, occ, record, counts):
    def put(key, v, x, y, yaw, sc=1.0, align=None, sink=0.1, occ_r=None, clear=None):
        if (key, v) not in lib:
            return False
        if clear and not T.is_clear(f, x, y, **clear):
            return False
        if occ_r is not None and not occ.free(x, y, occ_r):
            return False
        me, cname = lib[(key, v)]
        if align:
            rot, zc = ground_rot(f, x, y, yaw, *align)
            z = zc - sink
        else:
            rot, z = (0, 0, yaw), T.height_at(f, x, y) - sink
        z = settle(f, key, x, y, z, sc)
        if z is None:
            return False
        record.append(T.new_obj("%s_%02d_%04d%s" % (key, v, next(_UID), col_suffix(key)), me, colls[cname], loc=(x, y, z), rot=rot, scale=(sc, sc, sc)))
        counts[key] = counts.get(key, 0) + 1
        if occ_r is not None:
            occ.add(x, y, occ_r)
        return True

    # 1. cracked Order-road paving laid ON the paths (flat, low: never blocks movement)
    for name in ("north", "west", "south", "east"):
        _, _, _, _, n = path_pt(f, name, 2)
        s = 4.0
        while s < n - 8:
            x, y, tx, ty, _ = path_pt(f, name, s)
            yaw = math.atan2(ty, tx)
            if rng.rand() < 0.75:
                v = 0 if s < 10 else 1
                nx_, ny_ = -ty, tx
                off = rng.uniform(-0.5, 0.5)
                put("CrackedPaving", v, x + nx_ * off, y + ny_ * off, yaw + rng.uniform(-0.06, 0.06),
                    align=(9.0, 4.5) if v else (6.0, 6.0), sink=0.12)
            s += rng.uniform(16, 24)
    # 2. standing-stone avenue flanking the north and south approaches (silhouette landmarks)
    for name in ("north", "south"):
        _, _, _, _, n = path_pt(f, name, 2)
        s, side = 14.0, 1
        while s < n - 10:
            x, y, tx, ty, _ = path_pt(f, name, s)
            off = side * rng.uniform(6.6, 8.0)
            px, py = x - ty * off, y + tx * off
            v = 3 if (name == "south" and rng.rand() < 0.6) else int(rng.randint(0, 3))
            put("AncientStone", v, px, py, math.atan2(ty, tx) + rng.uniform(-.3, .3), sink=0.2, occ_r=1.8,
                clear=dict(path=5.5, river=6, court=50))
            side = -side
            s += rng.uniform(20, 28)
    # 3. cairn trail markers (west + north), alternating sides
    for name in ("west", "north"):
        _, _, _, _, n = path_pt(f, name, 2)
        s, side = 24.0, 1
        while s < n - 8:
            x, y, tx, ty, _ = path_pt(f, name, s)
            off = side * 4.6
            put("Cairn", int(rng.randint(0, 2)), x - ty * off, y + tx * off, rng.uniform(0, 6.28), sink=0.1, occ_r=0.9,
                clear=dict(path=3.9, river=4, court=44))
            side = -side
            s += rng.uniform(30, 38)
    # 4. Crown waystones: one per approach (cracked, violet-capped on the south/dungeon route)
    for name, frac, v in (("north", 0.45, 0), ("west", 0.5, 0), ("south", 0.55, 1), ("east", 0.8, 0)):
        _, _, _, _, n = path_pt(f, name, 2)
        x, y, tx, ty, _ = path_pt(f, name, n * frac)
        for off in (5.8, -5.8, 7.2, -7.2):
            if put("Waystone", v, x - ty * off, y + tx * off, rng.uniform(0, 6.28), sink=0.25, occ_r=1.0,
                   clear=dict(path=4.8, river=6, court=44)):
                break
    # 5. Order memorial arc: six blade-graves and one EMPTY plinth (the vacant seventh place)
    placed = 0
    for i, ang in enumerate(np.linspace(112, 164, 7)):
        for rr in (66, 70, 74, 62):
            a = math.radians(ang)
            x, y = math.cos(a) * rr, math.sin(a) * rr
            yaw = math.atan2(-y, -x)
            ok = put("EmptyPlinth", 0, x, y, yaw, sink=0.2, occ_r=1.4, clear=dict(path=6, river=8, court=56)) if i == 3 else \
                put("BladeGrave", int(rng.randint(0, 2)), x, y, yaw, sink=0.2, occ_r=1.4, clear=dict(path=6, river=8, court=56))
            if ok:
                placed += 1
                break
    counts["MemorialArc"] = placed
    # 6. broken bridge stub reaching toward the east ravine (aqueduct is Phase 2)
    ex, ey, tx, ty, n = path_pt(f, "east", f["paths"]["east"][0].size - 3)
    put("BrokenBridgeStub", 0, ex, ey, math.atan2(ty, tx), sink=0.15)
    # 7. two abandoned camps beside the routes
    for name, frac, off in (("north", 0.28, -10.0), ("west", 0.62, 10.0)):
        _, _, _, _, n = path_pt(f, name, 2)
        x, y, tx, ty, _ = path_pt(f, name, n * frac)
        for o in (off, -off, off * 1.3):
            if put("CampRing", 0, x - ty * o, y + tx * o, rng.uniform(0, 6.28), sink=0.05, occ_r=3.0,
                   clear=dict(path=7.0, river=8, court=50)):
                break


# ----------------------------------------------------------------------------
# BUILD + SCATTER
# ----------------------------------------------------------------------------
def build_library(rng, mats, out_assets, export=True):
    lib, tri = {}, {}
    tmp = T.get_coll("_LibraryTemp")
    for key, gen, nvar, coll in LIBRARY_DEFS:
        for v in range(nvar):
            mb, mk = gen(rng, v)
            name = "%s_%02d" % (key, v)
            me = mb.mesh(name + "Mesh", mats[mk], smooth=False)
            lib[(key, v)] = (me, coll)
            tri[name] = mb.tris()
            if export:
                o = T.new_obj(name + col_suffix(key), me, tmp)
                T.export_glb(os.path.join(out_assets, name + ".glb"), [o])
                bpy.data.objects.remove(o)
    return lib, tri


class Occupancy:
    def __init__(self, cap=4000):
        self.a = np.zeros((cap, 3))
        self.n = 0

    def free(self, x, y, r):
        if self.n == 0:
            return True
        d = np.hypot(self.a[:self.n, 0] - x, self.a[:self.n, 1] - y)
        return bool(np.all(d > (self.a[:self.n, 2] + r) * 0.9))

    def add(self, x, y, r):
        self.a[self.n] = (x, y, r)
        self.n += 1


def place_ok(f, x, y, spec):
    c = spec["clear"]
    if not T.is_clear(f, x, y, path=c["path"], river=c["river"], court=c["court"], pad=c.get("pad", 12.0)):
        return False
    if not _pond_ok(f, x, y, 2.0):
        return False
    return (T.height_at(f, x, y) < spec["maxh"]) and (float(T.sample(f["slope"], x, y)) < spec["maxslope"])


# depth of geometry below each asset's origin (m, at scale 1) and a footprint radius for the edge check
BURY = {"Boulder": 1.4, "RuinedWall": 0.4, "FallenPillar": 0.1, "AncientStone": 0.8, "StoneFragments": 0.2,
        "BrokenBridgeStub": 1.2, "Pine": 0.5, "DeadTree": 0.4, "RootCluster": 0.5, "RootFlare": 0.5, "Stump": 0.3,
        "MossRock": 0.5, "CrackedPaving": 0.3, "Shrub": 0.12, "GrassCluster": 0.02, "FallenLog": 0.0}
FOOT = {"Boulder": 2.2, "RuinedWall": 2.5, "FallenPillar": 2.0, "AncientStone": 1.0, "BrokenBridgeStub": 2.5,
        "CrackedPaving": 3.0, "MossRock": 1.2, "StoneFragments": 0.8}
FLOAT_TOL = 0.50      # origin more than this above the terrain under it = floating
BURY_TOL = 1.00       # origin more than this below the terrain under it = swallowed
EDGE_TOL = 0.60       # extra gap allowed under the downhill edge of the footprint, beyond the asset's own embed


# bulky props are sunk until the downhill edge of their footprint touches the ground, or rejected if that would
# take more than this many extra metres (a pillar half-buried by 0.6 m is already too much, a rock is not)
FIX_KEYS = {"Boulder": 1.6, "RuinedWall": 1.6, "AncientStone": 1.6, "MossRock": 1.6, "FallenPillar": 0.6}
MAX_EXTRA_SINK = max(FIX_KEYS.values())


def settle(f, key, x, y, z, sc):
    """New origin height so the downhill edge touches the ground, or None if that needs too much extra burial."""
    if key not in FIX_KEYS:
        return z
    extra = footprint_gap(f, key, x, y, z, sc) - (BURY.get(key, 0.3) * sc + EDGE_TOL)
    if extra <= 0:
        return z
    return None if extra > FIX_KEYS[key] else z - extra


def footprint_gap(f, key, x, y, z, sc):
    """Height of the origin above the LOWEST terrain point under the prop's footprint ring."""
    fr = FOOT[key] * sc
    ring = [T.height_at(f, x + math.cos(a) * fr, y + math.sin(a) * fr) for a in np.linspace(0, 2 * math.pi, 8, endpoint=False)]
    return z - min(ring)


def scatter(f, rng, lib, colls, occ, spec, record):
    made, tries = 0, 0
    label = spec.get("label", spec["key"])
    objname = spec.get("name", spec["key"])
    max_tries = spec["count"] * spec.get("tries", 80)
    suffix = col_suffix(spec["key"])
    while made < spec["count"] and tries < max_tries:
        tries += 1
        if "sampler" in spec:
            x, y = spec["sampler"](rng)
        else:
            x, y = rng.uniform(-124, 124), rng.uniform(-118, 122)
        relaxed = spec.get("relax", False) and tries > max_tries // 2     # 2nd half: ignore density
        if not relaxed and rng.rand() > spec["dens"](f, x, y):
            continue
        sc = rng.uniform(*spec["scale"])
        r = spec["radius"] * sc
        if not place_ok(f, x, y, spec) or not occ.free(x, y, r):
            continue
        v = spec["variant"](f, x, y, rng) if "variant" in spec else int(rng.randint(0, sum(1 for k in lib if k[0] == spec["key"])))
        me, cname = lib[(spec["key"], v)]
        z = T.height_at(f, x, y) - spec.get("sink", 0.0)
        yaw = rng.uniform(0, 2 * math.pi)
        if spec.get("orient") == "tangent":
            yaw = math.atan2(y, x) + math.pi / 2 + rng.normal(0, 0.3) + (math.pi if rng.rand() < 0.5 else 0.0)
        rot = (0, 0, yaw)
        if spec.get("orient") == "slope":
            hl = spec["radius"]
            z1 = T.height_at(f, x - math.cos(yaw) * hl, y - math.sin(yaw) * hl)
            z2 = T.height_at(f, x + math.cos(yaw) * hl, y + math.sin(yaw) * hl)
            rot = (0, -math.atan2(z2 - z1, 2 * hl), yaw)
            z = max((z1 + z2) / 2, T.height_at(f, x, y) - 0.2) - 0.05     # don't bury the middle on a crest
        z = settle(f, spec["key"], x, y, z, sc)
        if z is None:
            continue                              # too steep for this prop: try another spot
        # collidable props stay uniformly scaled (Godot warns about non-uniform scale on physics bodies)
        stretch = 1.0 if suffix else rng.uniform(0.9, 1.1)
        o = T.new_obj("%s_%02d_%04d%s" % (objname, v, next(_UID), suffix), me, colls[cname], loc=(x, y, z), rot=rot,
                      scale=(sc, sc, sc * stretch))
        record.append(o)
        occ.add(x, y, r)
        made += 1
    flag = "" if made >= spec["count"] else "   <-- short of target"
    print("[env] %-13s %4d / %d%s" % (label, made, spec["count"], flag))
    return made


# ----------------------------------------------------------------------------
# PLACEMENT VALIDATION (Phase 1D): every instance vs. the terrain heightfield
# ----------------------------------------------------------------------------
def validate_placement(f, record, max_list=12):
    """Re-check every instance against the terrain. Prints warnings, returns a summary dict (never moves anything)."""
    issues = []
    seen = set()
    for o in record:
        if o.name in seen or re.search(r"\.\d{3}$", o.name):
            issues.append(("NAME CLASH", o.name, 0.0))      # Blender would rename it and the -col suffix would be lost
        seen.add(o.name)
    for o in record:
        key = o.name.split("-")[0].split("_")[0]
        x, y, z = o.location
        sc = abs(o.scale[0])          # base scale (stretch only ever touches Z, on non-collidable props)
        ground = T.height_at(f, x, y)
        delta = z - ground
        if delta > FLOAT_TOL:
            issues.append(("FLOATING", o.name, delta))
            continue
        if delta < -(BURY_TOL + FIX_KEYS.get(key, 0.0)):
            issues.append(("TOO LOW", o.name, delta))
            continue
        fr = FOOT.get(key)
        if fr:
            ring = [T.height_at(f, x + math.cos(a) * fr * sc, y + math.sin(a) * fr * sc)
                    for a in np.linspace(0, 2 * math.pi, 8, endpoint=False)]
            gap = z - min(ring)
            if gap > BURY.get(key, 0.3) * sc + EDGE_TOL + 0.01:
                issues.append(("FLOATING EDGE", o.name, gap))
    by_kind = {}
    for kind, _, _ in issues:
        by_kind[kind] = by_kind.get(kind, 0) + 1
    print("[check] placement check: %d instances, %d warnings %s" % (len(record), len(issues), by_kind if by_kind else ""))
    for kind, name, d in sorted(issues, key=lambda t: -abs(t[2]))[:max_list]:
        print("[check] WARNING %-13s %-34s %+.2f m" % (kind, name, d))
    if len(issues) > max_list:
        print("[check] ... and %d more (all listed in environment_stats.json)" % (len(issues) - max_list))
    return dict(total=len(issues), by_kind=by_kind, items=[dict(kind=k, name=n, metres=round(float(d), 2)) for k, n, d in issues])


def main():
    t0 = time.time()
    out = T.get_out_dir()
    assets = os.path.join(out, "assets")
    os.makedirs(assets, exist_ok=True)
    rng = np.random.RandomState(SEED)
    f = T.build_heightfield()
    T.reset_scene()
    mats = {"veg": T.make_mat("MAT_Env_Vegetation", vertex_colors=True, rough=1.0),
            "grass": T.make_mat("MAT_Env_Grass", vertex_colors=True, rough=1.0, double_sided=True),
            "stone": T.make_mat("MAT_Env_Stone", vertex_colors=True, rough=0.95)}
    lib, tri = build_library(rng, mats, assets)
    colls = {c: T.get_coll(c) for (_, _, _, c) in LIBRARY_DEFS}
    occ, record, counts = Occupancy(), [], {}
    place_props_custom(f, rng, lib, colls, occ, record, counts)      # fixed landmarks reserve space first
    for spec in sorted(SCATTER_SPECS, key=lambda sp: sp.get("prio", 1)):   # bulky props before vegetation
        lab = spec.get("label", spec["key"])
        counts[lab] = counts.get(lab, 0) + scatter(f, rng, lib, colls, occ, spec, record)

    # roots at pine bases + standalone stumps (not blocking occupancy)
    pines = [o for o in record if o.name.startswith("Pine_")]  # flares sit on tree bases
    rng.shuffle(pines)
    me_root = lambda v: lib[("RootCluster", v)]
    n_roots = 0
    for o in pines[:ROOT_ON_PINES]:
        me, cname = me_root(int(rng.randint(0, 2)))
        record.append(T.new_obj("RootFlare_%04d" % next(_UID), me, colls[cname], loc=(o.location[0], o.location[1], o.location[2] - 0.05),
                                rot=(0, 0, rng.uniform(0, 6.28)), scale=(1.0, 1.0, 1.0)))
        n_roots += 1
    counts["RootFlare"] = n_roots

    check = validate_placement(f, record)
    n_col = sum(1 for o in record if o.name.endswith(("-col", "-convcol")))
    info = T.export_glb(os.path.join(out, "sanctuary_environment.glb"), record)
    short = {k: v for k, v in counts.items() if k in ("FallenLog", "Stump") and v < {"FallenLog": 30, "Stump": STUMPS_N}[k]}
    if short:
        print("[env] WARNING logs/stumps below target:", short)
    scene_tris = sum(tri.get(o.data.name[:-4], 0) for o in record)      # mesh data is "<Asset>_NNMesh"
    print("[env] scene triangles (all instances, un-instanced count): %d" % scene_tris)
    stats = {"instances": counts, "total_instances": len(record), "collision_instances": n_col,
             "collision_map": COLLISION, "scene_triangles": scene_tris, "asset_triangles": tri, "placement_check": check,
             "glb": {"nodes": info["nodes"], "meshes": info["meshes"], "collision_nodes": info["col_nodes"],
                     "size_kb": round(info["size"] / 1024, 1)}}
    with open(os.path.join(out, "environment_stats.json"), "w") as fh:
        json.dump(stats, fh, indent=1)
    print("[env] done: %d instances, %.1fs -> %s" % (len(record), time.time() - t0, out))


if __name__ == "__main__":
    main()