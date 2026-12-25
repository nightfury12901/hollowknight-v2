"""Clothes cut from the body itself: smooth shells with clean cut lines, real edges, folds, straps and plates.
A Shell is arrays (P, N, W, faces); every step returns a new one, so weights always follow the body."""
import bpy, numpy as np
from human import *


def vnoise(p, seed=0):
    """Smooth value noise, about -1..1, p: n x 3."""
    p = np.asarray(p, float) + seed * 17.31; i = np.floor(p).astype(np.int64); f = p - i; f = f * f * (3 - 2 * f); out = 0
    def h(a):
        n = (a[:, 0] * 374761393 + a[:, 1] * 668265263 + a[:, 2] * 2147483647 + seed * 1274126177) & 0xFFFFFFFF
        n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
        return ((n ^ (n >> 16)) & 0xFFFF) / 32767.5 - 1
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                w = (f[:, 0] if dx else 1 - f[:, 0]) * (f[:, 1] if dy else 1 - f[:, 1]) * (f[:, 2] if dz else 1 - f[:, 2])
                out = out + w * h(i + np.array([dx, dy, dz]))
    return out


def ss(a, b, x):
    t = np.clip((np.asarray(x, float) - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)


class Shell:
    def __init__(s, P, W, faces, B=None, X=None):
        s.P = np.asarray(P, float); s.W = W; s.faces = faces; s.B = s.P.copy() if B is None else B   # B: where it started on the body
        s.X = X if X is not None else np.zeros((len(P), 0))
        s.N = s.normals()

    def normals(s):
        n = np.zeros_like(s.P)
        for k in (3, 4):
            f = np.array([q for q in s.faces if len(q) == k])
            if len(f) == 0: continue
            c = np.cross(s.P[f[:, 1]] - s.P[f[:, 0]], s.P[f[:, 2]] - s.P[f[:, 0]]) if k == 3 else np.cross(s.P[f[:, 2]] - s.P[f[:, 0]], s.P[f[:, 3]] - s.P[f[:, 1]])
            for j in range(k): np.add.at(n, f[:, j], c)
        for q in s.faces:
            if len(q) > 4:
                c = np.cross(s.P[q[1]] - s.P[q[0]], s.P[q[2]] - s.P[q[0]]); n[q] += c
        return n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12)

    def rim_dist(s, sel=None):
        """Straight distance from every vertex to the nearest open edge (sel: which edge points count)."""
        r = s.rim_verts(); r = r if sel is None else r[sel(s.P[r])]
        if len(r) == 0: return np.full(len(s.P), 9.0)
        d = np.empty(len(s.P))
        for i in range(0, len(d), 2000): d[i:i + 2000] = np.sqrt(((s.P[i:i + 2000, None] - s.P[r][None]) ** 2).sum(2)).min(1)
        return d

    def taut(s, ref_n, gap, rounds=9, it=14, mask=None):
        """Stretched over the body like stiff cloth: bridges hollows, touches only the high points."""
        for _ in range(rounds): s = s.smooth(it, .5, mask).keep_out(ref_n, gap)
        return s.smooth(3, .5, mask)

    E = None

    def copy(s): return Shell(s.P.copy(), s.W.copy(), [list(f) for f in s.faces], s.B.copy(), s.X.copy())

    def edges(s):
        e = set()
        for f in s.faces:
            for a, b in zip(f, f[1:] + f[:1]): e.add((min(a, b), max(a, b)))
        return np.array(sorted(e))

    def smooth(s, it, amt=0.5, mask=None):
        s = s.copy(); e = s.edges(); d = np.zeros(len(s.P)); np.add.at(d, e[:, 0], 1); np.add.at(d, e[:, 1], 1)
        rim = s.rim_verts()
        for _ in range(it):
            a = np.zeros_like(s.P); np.add.at(a, e[:, 0], s.P[e[:, 1]]); np.add.at(a, e[:, 1], s.P[e[:, 0]])
            t = (a / np.maximum(d, 1)[:, None] - s.P) * amt
            t[rim] = 0
            if mask is not None: t *= mask[:, None]
            s.P += t
        s.N = s.normals(); return s

    def rim(s):
        c = {}
        for f in s.faces:
            for a, b in zip(f, f[1:] + f[:1]):
                k = (min(a, b), max(a, b)); c.setdefault(k, []).append((a, b))
        return [v[0] for v in c.values() if len(v) == 1]

    def rim_verts(s): return np.array(sorted({i for e in s.rim() for i in e}), int)

    def clip(s, f, eps=1e-4):
        """Keeps f > 0, cutting faces exactly along f = 0."""
        f = np.asarray(f, float).copy(); f[np.abs(f) < eps] = eps
        P, W, B, X = [s.P], [s.W], [s.B], [s.X]; n = len(s.P); cache = {}; faces = []; ia, ib, it = [], [], []
        def cut(a, b):
            nonlocal n
            k = (min(a, b), max(a, b))
            if k not in cache:
                a, b = k; ia.append(a); ib.append(b); it.append(f[a] / (f[a] - f[b])); cache[k] = n; n += 1
            return cache[k]
        for q in s.faces:
            pos = [f[i] > 0 for i in q]
            if all(pos): faces.append(list(q)); continue
            if not any(pos): continue
            r = []
            for j, a in enumerate(q):
                b = q[(j + 1) % len(q)]
                if f[a] > 0: r.append(a)
                if (f[a] > 0) != (f[b] > 0): r.append(cut(a, b))
            if len(r) >= 3: faces.append(r)
        t = np.array(it)[:, None] if it else np.zeros((0, 1)); ia = np.array(ia, int); ib = np.array(ib, int)
        L = lambda A: np.concatenate([A, A[ia] * (1 - t) + A[ib] * t]) if len(ia) else A
        P, W, B, X = L(s.P), L(s.W), L(s.B), L(s.X)
        used = np.array(sorted({i for q in faces for i in q}), int); m = np.full(len(P), -1); m[used] = np.arange(len(used))
        out = Shell(P[used], W[used], [[int(m[i]) for i in q] for q in faces], B[used], X[used])
        return out.merge(0.0004)

    def merge(s, d):
        """Welds the slivers a cut leaves behind."""
        k = np.round(s.P / d).astype(np.int64); _, first, inv = np.unique(k, axis=0, return_index=True, return_inverse=True); inv = inv.reshape(-1)
        faces = []
        for q in s.faces:
            r = []
            for i in q:
                j = int(inv[i])
                if j not in r: r.append(j)
            if len(r) >= 3: faces.append(r)
        return Shell(s.P[first], s.W[first], faces, s.B[first], s.X[first])

    def push(s, d, along=None):
        s = s.copy(); d = np.broadcast_to(np.asarray(d, float), (len(s.P),)); s.P = s.P + (s.N if along is None else along) * d[:, None]; s.N = s.normals(); return s

    def keep_out(s, ref_n, d):
        """Never closer than d to the body it came from."""
        s = s.copy(); g = ((s.P - s.B) * ref_n).sum(1); s.P += ref_n * np.maximum(d - g, 0)[:, None]; s.N = s.normals(); return s

    def thick(s, d, back=False):
        """Gives the open edges a real thickness: a rounded lip turned in by d. back: also a full inner face."""
        E = s.rim_dist(); s = s.copy(); e = s.rim(); n0 = len(s.P); rv = s.rim_verts(); s.E = E
        if len(rv) == 0: return s
        def mk(P, W, F, B, X, E): r = Shell(P, W, F, B, X); r.E = E; return r
        if back:
            P2 = s.P - s.N * d; F2 = [[i + n0 for i in q[::-1]] for q in s.faces]
            faces = s.faces + F2 + [[b, a, a + n0, b + n0] for a, b in e]
            return mk(np.concatenate([s.P, P2]), np.concatenate([s.W, s.W]), faces, np.concatenate([s.B, s.B]), np.concatenate([s.X, s.X]), np.concatenate([E, E]))
        m = {int(v): n0 + k for k, v in enumerate(rv)}; k2 = len(rv)
        A = s.P[rv] - s.N[rv] * d * 0.55; C = s.P[rv] - s.N[rv] * d
        faces = s.faces + [[b, a, m[a], m[b]] for a, b in e] + [[m[b], m[a], m[a] + k2, m[b] + k2] for a, b in e]
        cc = lambda M: np.concatenate([M, M[rv], M[rv]])
        return mk(np.concatenate([s.P, A, C]), cc(s.W), faces, cc(s.B), cc(s.X), np.concatenate([E, np.zeros(2 * len(rv))]))

    def obj(s, name, mat, names, arm=None):
        ob, used = mesh(name, s.P, s.faces, mat=mat); skin(ob, names, s.W[used], arm); return ob


def join(shells):
    P, W, B, X, F, n = [], [], [], [], [], 0
    for s in shells:
        P.append(s.P); W.append(s.W); B.append(s.B); X.append(s.X); F += [[i + n for i in f] for f in s.faces]; n += len(s.P)
    return Shell(np.concatenate(P), np.concatenate(W), F, np.concatenate(B), np.concatenate(X))


class Body(Shell):
    """The body, one subdivision finer, with the coordinates clothes are cut by."""
    def __init__(s, h, levels=1):
        co = h.co(); names, W = h.weight_table(); ids = [i for i, g in enumerate(h.grp) if g == "body"]
        ob, used = mesh("tmp_body", co, [h.faces[i] for i in ids], h.vt, [h.fuv[i] for i in ids])
        skin(ob, names, W[used]); m = ob.modifiers.new("s", "SUBSURF"); m.levels = levels; m.subdivision_type = "CATMULL_CLARK"
        ev = ob.evaluated_get(bpy.context.evaluated_depsgraph_get()); me = ev.to_mesh()
        P = np.empty(len(me.vertices) * 3); me.vertices.foreach_get("co", P); P = P.reshape(-1, 3)
        WW = np.zeros((len(P), len(names))); gi = {g.index: names.index(g.name) for g in ob.vertex_groups}
        for v in me.vertices:
            for g in v.groups: WW[v.index, gi[g.group]] = g.weight
        WW /= np.maximum(WW.sum(1, keepdims=True), 1e-9)
        F = [list(p.vertices) for p in me.polygons]
        s.uv = np.array([tuple(d.uv) for d in me.uv_layers[0].data]); s.names = names; s.h = h
        ev.to_mesh_clear(); bpy.data.objects.remove(ob); Shell.__init__(s, P, WW, F); s.levels = levels
        w = lambda *n: s.W[:, [names.index(x) for x in n]].sum(1)
        arm = lambda q: sum(w(x) for x in names if x.endswith("_" + q) and not x.startswith(("clavicle", "thigh", "calf", "foot", "ball")))
        leg = lambda q: w("thigh_" + q, "calf_" + q, "foot_" + q, "ball_" + q)
        s.arm = {q: arm(q) for q in "lr"}; s.leg = {q: leg(q) for q in "lr"}; s.head = w("head"); s.neck = w("neck_01")
        J = lambda n: np.array(h.joint("joint-" + n)); s.J = J
        s.sh = {q: J(q + "-shoulder") for q in "lr"}; s.el = {q: J(q + "-elbow") for q in "lr"}; s.wr = {q: J(q + "-hand") for q in "lr"}
        s.kn = {q: J(q + "-knee") for q in "lr"}; s.an = {q: J(q + "-ankle") for q in "lr"}; s.hipj = {q: J(q + "-upper-leg") for q in "lr"}

    def along_arm(s, q, P=None):
        """0 at the shoulder joint, 1 at the elbow, 2 at the wrist."""
        P = s.P if P is None else P; a, b, c = s.sh[q], s.el[q], s.wr[q]
        t1 = ((P - a) @ (b - a)) / ((b - a) @ (b - a)); t2 = 1 + ((P - b) @ (c - b)) / ((c - b) @ (c - b))
        n = (b - a) / np.linalg.norm(b - a) + (c - b) / np.linalg.norm(c - b); return np.where((P - b) @ n < 0, t1, t2)

    def around(s, a, b, P, ref):
        """Angle round the axis a->b, 0 toward ref."""
        z = (b - a) / np.linalg.norm(b - a); x = ref - z * (ref @ z); x /= np.linalg.norm(x); y = np.cross(z, x); r = P - a
        return np.arctan2(r @ y, r @ x)
