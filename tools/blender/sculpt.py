"""Sculpting by signed distance field, for the stylised overhaul (tools/blender/build_courtyard_overhaul.py).

Forms are described as distance fields (smooth unions, carved joints, chipped arrises, cloth folds),
meshed with surface nets, decimated, and exported with normals taken from the field, so the result
reads as carved stone instead of stacked boxes. Vertex colour: R = occlusion, G = worn edge, B = damp.
Pure numpy, runs inside Blender. Blender axes: +Z up, +Y = Godot -Z (north).
"""
import math

import numpy as np

F = np.float32


class Grid:
    def __init__(self, lo, hi, res):
        self.lo, self.res = np.array(lo, F), float(res)
        ax = [np.arange(lo[i], hi[i] + res, res, dtype=F) for i in range(3)]
        self.X, self.Y, self.Z = np.meshgrid(*ax, indexing="ij")

    @property
    def p(self):
        return self.X, self.Y, self.Z


# ------------------------------------------------------------------ noise
_tables = {}


def _table(seed):
    if seed not in _tables:
        _tables[seed] = np.random.RandomState(seed).rand(32, 32, 32).astype(F)
    return _tables[seed]


def noise(x, y, z, size=1.0, seed=1):
    """Value noise in 0..1 with features about `size` metres across."""
    t = _table(seed)
    x, y, z = np.broadcast_arrays(np.asarray(x, F) / size + 100.0, np.asarray(y, F) / size + 100.0, np.asarray(z, F) / size + 100.0)
    ix, iy, iz = np.floor(x).astype(np.int32), np.floor(y).astype(np.int32), np.floor(z).astype(np.int32)
    fx, fy, fz = x - ix, y - iy, z - iz
    fx, fy, fz = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy), fz * fz * (3 - 2 * fz)
    a = lambda i, j, k: t[(ix + i) & 31, (iy + j) & 31, (iz + k) & 31]
    l = lambda p, q, f: p + (q - p) * f
    return l(l(l(a(0, 0, 0), a(1, 0, 0), fx), l(a(0, 1, 0), a(1, 1, 0), fx), fy),
             l(l(a(0, 0, 1), a(1, 0, 1), fx), l(a(0, 1, 1), a(1, 1, 1), fx), fy), fz)


def fbm(x, y, z, size=1.0, seed=1):
    return noise(x, y, z, size, seed) * 0.6 + noise(x, y, z, size * 0.47, seed + 1) * 0.4


def sstep(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


# ------------------------------------------------------------------ primitives
def box(p, c, h, r=0.03):
    """Rounded box, centre c, half extents h."""
    q = [np.abs(p[i] - c[i]) - (h[i] - r) for i in range(3)]
    out = np.sqrt(sum(np.maximum(a, 0) ** 2 for a in q))
    return out + np.minimum(np.maximum(np.maximum(q[0], q[1]), q[2]), 0) - r


def ell(p, c, r):
    k0 = np.sqrt(sum(((p[i] - c[i]) / r[i]) ** 2 for i in range(3)))
    k1 = np.sqrt(sum(((p[i] - c[i]) / (r[i] * r[i])) ** 2 for i in range(3))) + 1e-6
    return k0 * (k0 - 1.0) / k1


def cone(p, a, b, ra, rb):
    """Round cone (capsule with two radii) from a to b."""
    a, b = np.array(a, F), np.array(b, F)
    d = b - a
    t = np.clip(sum((p[i] - a[i]) * d[i] for i in range(3)) / float(d @ d), 0, 1)
    return np.sqrt(sum((p[i] - a[i] - d[i] * t) ** 2 for i in range(3))) - (ra + (rb - ra) * t)


def cyl(p, c, r, h, rd=0.02):
    """Vertical cylinder, base centre c, height h."""
    a = np.hypot(p[0] - c[0], p[1] - c[1]) - (r - rd)
    b = np.abs(p[2] - c[2] - h * 0.5) - (h * 0.5 - rd)
    return np.hypot(np.maximum(a, 0), np.maximum(b, 0)) + np.minimum(np.maximum(a, b), 0) - rd


def torus(p, c, R, r, axis=2):
    i, j = [k for k in range(3) if k != axis]
    return np.hypot(np.hypot(p[i] - c[i], p[j] - c[j]) - R, p[axis] - c[axis]) - r


def lathe(p, c, profile, sx=1.0, sy=1.0, wave=None):
    """Solid of revolution from [(z, radius)] bottom to top; wave(theta, z) scales the radius."""
    x, y, z = (p[0] - c[0]) / sx, (p[1] - c[1]) / sy, p[2] - c[2]
    zs, rs = np.array([q[0] for q in profile], F), np.array([q[1] for q in profile], F)
    r = np.interp(z, zs, rs).astype(F)
    if wave is not None:
        r = r * wave(np.arctan2(y, x), z)
    d = (np.hypot(x, y) - r) * min(sx, sy) * 0.8
    return np.maximum(d, np.maximum(zs[0] - z, z - zs[-1]))


def U(*ds):
    out = ds[0]
    for d in ds[1:]:
        out = np.minimum(out, d)
    return out


def S(a, b, k=0.1):
    """Smooth union."""
    h = np.clip(0.5 + 0.5 * (b - a) / k, 0, 1)
    return b + (a - b) * h - k * h * (1 - h)


def cut(a, b, k=0.0):
    """a minus b."""
    return np.maximum(a, -b) if k <= 0 else -S(-a, b, k)


def I(a, b):
    return np.maximum(a, b)


def courses(u, z, length, height, joint=0.03, depth=0.03, jitter=0.02, seed=3):
    """Masonry: positive where the joints cut in, with every block standing slightly proud or shy."""
    row = np.floor(z / height)
    rs = np.random.RandomState(seed).rand(64, 64).astype(F)
    ri = row.astype(np.int32) & 63
    off = (row % 2) * 0.5 * length + rs[ri, 7] * 0.3 * length
    col = np.floor((u + off) / length)
    fu, fz = (u + off) - col * length, z - row * height
    e = np.minimum(np.minimum(fu, length - fu), np.minimum(fz, height - fz))
    blk = rs[ri, col.astype(np.int32) & 63]
    return depth * (1 - sstep(0.0, joint * 1.6, e)) + (blk - 0.5) * 2 * jitter


def weather(p, d, chip=0.14, seed=11, rough=0.012):
    """Chipped arrises and an uneven dressed face."""
    n = fbm(*p, size=0.55, seed=seed)
    d = d + np.maximum(0, n - 0.6) * chip * 1.6
    return d + (noise(*p, size=0.16, seed=seed + 5) - 0.5) * rough * 2


# ------------------------------------------------------------------ meshing
def surface_nets(f, lo, res):
    f = f.copy()
    for ax in range(3):         # close the field at the border
        for e in (0, -1):
            s = [slice(None)] * 3
            s[ax] = e
            f[tuple(s)] = np.maximum(f[tuple(s)], res * 0.5)
    ins = f < 0
    n = f.shape
    cs = (n[0] - 1, n[1] - 1, n[2] - 1)
    acc = np.zeros((cs[0] * cs[1] * cs[2], 3))
    cnt = np.zeros(acc.shape[0])
    quads = []
    cid = lambda i, j, k: (i * cs[1] + j) * cs[2] + k
    for ax in range(3):
        a = [slice(None)] * 3
        b = [slice(None)] * 3
        a[ax], b[ax] = slice(0, -1), slice(1, None)
        a, b = tuple(a), tuple(b)
        idx = np.argwhere(ins[a] != ins[b])
        f0, f1 = f[a][tuple(idx.T)], f[b][tuple(idx.T)]
        pos = idx.astype(np.float64)
        pos[:, ax] += f0 / (f0 - f1)
        u, v = (ax + 1) % 3, (ax + 2) % 3
        ring = []
        for du, dv in ((-1, -1), (0, -1), (0, 0), (-1, 0)):
            c = idx.copy()
            c[:, u] += du
            c[:, v] += dv
            c = cid(c[:, 0], c[:, 1], c[:, 2])
            ring.append(c)
            for q in range(3):
                acc[:, q] += np.bincount(c, pos[:, q], acc.shape[0])
            cnt += np.bincount(c, minlength=acc.shape[0])
        q4 = np.stack(ring, 1)
        flip = ~ins[a][tuple(idx.T)]
        q4[flip] = q4[flip][:, ::-1]
        quads.append(q4)
    used = np.flatnonzero(cnt)
    remap = np.full(acc.shape[0], -1, np.int64)
    remap[used] = np.arange(len(used))
    verts = acc[used] / cnt[used, None] * res + np.array(lo)
    return verts.astype(F), remap[np.concatenate(quads)]


def sample(f, lo, res, P):
    q = (P - np.array(lo)) / res
    m = np.array(f.shape) - 1.001
    q = np.clip(q, 0, m)
    i = q.astype(np.int32)
    t = q - i
    out = 0.0
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                w = np.abs(1 - dx - t[:, 0]) * np.abs(1 - dy - t[:, 1]) * np.abs(1 - dz - t[:, 2])
                out = out + w * f[i[:, 0] + dx, i[:, 1] + dy, i[:, 2] + dz]
    return out


def shade(f, lo, res, P, damp_h=1.2, reach=1.0):
    """Normals, occlusion, edge wear and damp at points P, all read from the field."""
    e = res
    N = np.stack([sample(f, lo, res, P + np.eye(3)[a] * e) - sample(f, lo, res, P - np.eye(3)[a] * e) for a in range(3)], 1)
    N /= np.linalg.norm(N, axis=1, keepdims=True) + 1e-9
    occ = 0.0
    for k, d in enumerate((0.08, 0.2, 0.45, 0.9)):
        d *= reach
        occ = occ + np.clip(d - sample(f, lo, res, P + N * d), 0, d) / d * (0.34, 0.28, 0.22, 0.16)[k]
    ao = np.clip(1.0 - occ * 1.05, 0.12, 1.0)
    h = 2.5 * res
    lap = sum(sample(f, lo, res, P + np.eye(3)[a] * h) + sample(f, lo, res, P - np.eye(3)[a] * h) for a in range(3)) / 6.0 - sample(f, lo, res, P)
    edge = np.clip(lap / h * 2.6, 0, 1)
    zmin = P[:, 2].min()
    damp = np.clip(1 - (P[:, 2] - zmin) / damp_h, 0, 1)
    return N, ao, edge, damp


def to_object(name, grid, f, mats, pick=None, tris=20000, damp_h=1.2, reach=1.0, keep_scale=True):
    """Mesh a field into a Blender object. pick(P, N) -> material index per face centre."""
    import bpy
    V, Q = surface_nets(f, grid.lo, grid.res)
    me = bpy.data.meshes.new(name)
    me.from_pydata(V.tolist(), [], Q.tolist())
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)
    full = len(Q) * 2
    if full > tris:
        md = ob.modifiers.new("d", "DECIMATE")
        md.ratio = tris / full
        bpy.ops.object.modifier_apply(modifier="d")
    me = ob.data
    n = len(me.vertices)
    P = np.empty(n * 3, np.float64)
    me.vertices.foreach_get("co", P)
    P = P.reshape(-1, 3)
    N, ao, edge, damp = shade(f, grid.lo, grid.res, P, damp_h, reach)
    at = me.color_attributes.new("Col", "BYTE_COLOR", "POINT")
    at.data.foreach_set("color", np.stack([ao, edge, damp, np.ones(n)], 1).astype(F).ravel())
    me.color_attributes.active_color = at
    for m in mats:
        me.materials.append(m)
    me.polygons.foreach_set("use_smooth", np.ones(len(me.polygons), bool))
    if pick is not None and len(mats) > 1:
        c = np.empty(len(me.polygons) * 3)
        me.polygons.foreach_get("center", c)
        me.polygons.foreach_set("material_index", np.asarray(pick(c.reshape(-1, 3)), np.int32))
    me.update()
    me.normals_split_custom_set_from_vertices(N.tolist())
    ob.select_set(False)
    return ob
