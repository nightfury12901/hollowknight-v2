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

STATUS: Phase 1B contains vegetation. Props (boulders, walls, pillars, paving, landmarks)
are added in Phase 1C by extending LIBRARY_DEFS / SCATTER_SPECS below.
"""
import bpy
import math
import os
import sys
import json
import time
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
    return 0.08 + 0.55 * float(T.sample(f["west"], x, y)) * (0.4 + _clump(f, x, y, 0.05, 0.4, 0.6, 5))


def pick_dead_variant(f, x, y, rng):
    if _corruption(f, x, y) > 0.35 and rng.rand() < 0.7:
        return 2
    return int(rng.randint(0, 2))


# dict keys: key, count, dens, radius, scale, maxh, maxslope, clear(path, river, court, pad), orient, sink, variant(optional)
SCATTER_SPECS = [
    dict(key="Pine", count=380, dens=dens_pine, radius=1.7, scale=(0.8, 1.3), maxh=30, maxslope=0.75,
         clear=dict(path=6.5, river=6.0, court=54.0), sink=0.15),
    dict(key="DeadTree", count=70, dens=dens_dead, radius=1.4, scale=(0.8, 1.25), maxh=42, maxslope=0.8,
         clear=dict(path=6.5, river=5.0, court=54.0), sink=0.2, variant=pick_dead_variant),
    dict(key="Shrub", count=150, dens=dens_shrub, radius=1.1, scale=(0.8, 1.3), maxh=30, maxslope=0.7,
         clear=dict(path=4.8, river=3.5, court=46.0), sink=0.05),
    dict(key="GrassCluster", count=280, dens=dens_grass, radius=0.5, scale=(0.8, 1.5), maxh=26, maxslope=0.5,
         clear=dict(path=4.0, river=3.0, court=40.0), sink=0.0),
    dict(key="MossRock", count=100, dens=dens_mossrock, radius=1.3, scale=(0.7, 1.5), maxh=40, maxslope=0.85,
         clear=dict(path=4.8, river=3.0, court=46.0), sink=0.1),
    dict(key="FallenLog", count=30, dens=dens_log, radius=1.7, scale=(0.9, 1.3), maxh=28, maxslope=0.5,
         clear=dict(path=6.0, river=5.0, court=54.0), sink=0.0, orient="slope"),
]
ROOT_ON_PINES = 42      # RootCluster flares placed at the base of this many pines
STUMPS = 16             # standalone RootCluster_02 stumps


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
                o = T.new_obj(name, me, tmp)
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


def scatter(f, rng, lib, colls, occ, spec, record):
    made, tries = 0, 0
    while made < spec["count"] and tries < spec["count"] * 80:
        tries += 1
        x, y = rng.uniform(-124, 124), rng.uniform(-118, 122)
        if rng.rand() > spec["dens"](f, x, y):
            continue
        sc = rng.uniform(*spec["scale"])
        r = spec["radius"] * sc
        if not place_ok(f, x, y, spec) or not occ.free(x, y, r):
            continue
        v = spec["variant"](f, x, y, rng) if "variant" in spec else int(rng.randint(0, sum(1 for k in lib if k[0] == spec["key"])))
        me, cname = lib[(spec["key"], v)]
        z = T.height_at(f, x, y) - spec.get("sink", 0.0)
        yaw = rng.uniform(0, 2 * math.pi)
        rot = (0, 0, yaw)
        if spec.get("orient") == "slope":
            hl = spec["radius"]
            z1 = T.height_at(f, x - math.cos(yaw) * hl, y - math.sin(yaw) * hl)
            z2 = T.height_at(f, x + math.cos(yaw) * hl, y + math.sin(yaw) * hl)
            rot = (0, -math.atan2(z2 - z1, 2 * hl), yaw)
            z = (z1 + z2) / 2 - 0.05
        stretch = rng.uniform(0.9, 1.1)
        o = T.new_obj("%s_%02d_%04d" % (spec["key"], v, made), me, colls[cname], loc=(x, y, z), rot=rot,
                      scale=(sc, sc, sc * stretch))
        record.append(o)
        occ.add(x, y, r)
        made += 1
    print("[env] %-13s %4d / %d" % (spec["key"], made, spec["count"]))
    return made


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
    for spec in SCATTER_SPECS:
        counts[spec["key"]] = scatter(f, rng, lib, colls, occ, spec, record)

    # roots at pine bases + standalone stumps (not blocking occupancy)
    pines = [o for o in record if o.name.startswith("Pine_")]  # flares sit on tree bases
    rng.shuffle(pines)
    me_root = lambda v: lib[("RootCluster", v)]
    n_roots = 0
    for o in pines[:ROOT_ON_PINES]:
        me, cname = me_root(int(rng.randint(0, 2)))
        record.append(T.new_obj("RootFlare_%04d" % n_roots, me, colls[cname], loc=(o.location[0], o.location[1], o.location[2] - 0.05),
                                rot=(0, 0, rng.uniform(0, 6.28)), scale=(1.0, 1.0, 1.0)))
        n_roots += 1
    stump_spec = dict(key="RootCluster", count=STUMPS, dens=lambda f_, x, y: 0.3 + 0.7 * float(T.sample(f_["west"], x, y)),
                      radius=1.6, scale=(0.9, 1.3), maxh=28, maxslope=0.6, clear=dict(path=6.0, river=5.0, court=54.0),
                      sink=0.1, variant=lambda f_, x, y, r: 2)
    counts["Stump"] = scatter(f, rng, lib, colls, occ, stump_spec, record)
    counts["RootFlare"] = n_roots

    # ==== PROPS (Phase 1C) are appended here ====

    T.export_glb(os.path.join(out, "sanctuary_environment.glb"), record)
    stats = {"instances": counts, "total_instances": len(record), "asset_triangles": tri}
    with open(os.path.join(out, "environment_stats.json"), "w") as fh:
        json.dump(stats, fh, indent=1)
    print("[env] done: %d instances, %.1fs -> %s" % (len(record), time.time() - t0, out))


if __name__ == "__main__":
    main()
