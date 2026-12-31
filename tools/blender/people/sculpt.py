"""Sculpts a body as one smooth solid round an existing skeleton: limbs, muscles, plates and carved cuts melt together, then roots, teeth,
horns and fur are set on it. Weights come from the shapes themselves, so every clip already made for the skeleton still fits."""
import bpy, math, os, numpy as np
from garments import vnoise, ss
TAU = math.tau
HERE = os.path.dirname(os.path.abspath(__file__))
V3 = lambda *a: np.array(a, float)
def lin(h): c = [int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)]; return tuple(x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in c)

# two colours, roughness, metal, how the surface is cut (kind, depth m, scale 1/m), wear colour
PAINT = {
    "bark":   dict(a="#574431", b="#211912", r=.92, cut=("ridge", .022, 13), wear="#7d6850"),
    "root":   dict(a="#6b5640", b="#33271d", r=.84, cut=("ridge", .007, 22), wear="#8c765a"),
    "darkbark": dict(a="#3a2e24", b="#1a1410", r=.88, cut=("ridge", .016, 12), wear="#5c4a38"),
    "hide":   dict(a="#4a3c30", b="#241c17", r=.82, cut=("fur", .004, 40), wear="#5f4e3e"),
    "skin":   dict(a="#6d6058", b="#4a3b38", r=.62, cut=("skin", .004, 26), wear="#8a7a6e"),
    "stone":  dict(a="#67635a", b="#3b3932", r=.92, cut=("stone", .012, 6), wear="#8d887b"),
    "darkstone": dict(a="#56534d", b="#33312e", r=.88, cut=("stone", .012, 5), wear="#77736a"),
    "pale":   dict(a="#b9ad92", b="#80765f", r=.80, cut=("stone", .006, 5), wear="#cfc5ac"),
    "moss":   dict(a="#4c5a28", b="#222b12", r=.97, cut=("moss", .012, 34)),
    "bone":   dict(a="#a5977a", b="#5c4d38", r=.60, cut=("skin", .003, 18), wear="#c2b596"),
    "claw":   dict(a="#2c241e", b="#120e0c", r=.42, cut=("skin", .001, 18), wear="#5c4c3c"),
    "iron":   dict(a="#55534f", b="#2b2624", r=.52, m=1, cut=("dent", .005, 9), wear="#8d8880"),
    "rust":   dict(a="#54443a", b="#2c201b", r=.62, m=.9, cut=("dent", .006, 8), wear="#8a7360"),
    "bronze": dict(a="#7d5f34", b="#33342a", r=.46, m=1, cut=("dent", .004, 8), wear="#b48d50"),
    "gold":   dict(a="#94743a", b="#4a3a20", r=.38, m=1, cut=("dent", .003, 6), wear="#c9a35c"),
    "wood":   dict(a="#4a3625", b="#241a12", r=.82, cut=("ridge", .006, 24), wear="#6d5338"),
    "cloth":  dict(a="#5a1a1c", b="#2a0c10", r=.94, cut=("skin", .004, 14)),
    "rope":   dict(a="#6f5c3c", b="#3c301f", r=.94, cut=("skin", .003, 60)),
    "flesh":  dict(a="#4c1d1c", b="#260d0e", r=.40, cut=("skin", .003, 30)),
    "void":   dict(a="#070606", b="#030303", r=.95, cut=None),
    "glow":   dict(a="#181008", b="#0c0804", r=.45, cut=("skin", .002, 20), lit=1),
    "eye":    dict(a="#201408", b="#201408", r=.25, cut=None, lit=1),
    "glass":  dict(a="#16233c", b="#0a1020", r=.10, cut=("skin", .0005, 9)),
}


def spline(P, n):
    P = np.asarray(P, float); Q = np.concatenate([[2 * P[0] - P[1]], P, [2 * P[-1] - P[-2]]]); out = []
    for t in np.linspace(0, len(P) - 1 - 1e-6, n): i = int(t); f = t - i; a, b, c, d = Q[i:i + 4]; out.append(.5 * (2 * b + (c - a) * f + (2 * a - 5 * b + 4 * c - d) * f * f + (3 * b - a - 3 * c + d) * f ** 3))
    return np.array(out)
def rotm(ax, deg): from mathutils import Matrix; return np.array(Matrix.Rotation(math.radians(deg), 3, ax))
def frame(d):
    d = np.asarray(d, float); d = d / np.linalg.norm(d); a = V3(1, 0, 0) if abs(d[0]) < .8 else V3(0, 0, 1); u = np.cross(d, a); u /= np.linalg.norm(u); return d, u, np.cross(d, u)


class Sculpt:
    def __init__(s, bones, seed=1):
        s.B = bones; s.nm = [b for b in bones if b != "root"]; s.I = {n: i for i, n in enumerate(s.nm)}; s.ops = []; s.parts = []; s.rng = np.random.default_rng(seed); s.paint = {k: dict(v) for k, v in PAINT.items()}; s.moss = 0.; s.light = "#ffb050"; s.cards = []; s.seed = seed; s.bevel = 0; s.tint = None
    def h(s, b): return s.B[b][0].copy()
    def t(s, b): return s.B[b][1].copy()
    def one(s, b): w = np.zeros(len(s.nm)); w[s.I[b]] = 1; return w
    def ww(s, b): return s.one(b) if isinstance(b, str) else sum(s.one(k) * v for k, v in b.items()) / sum(b.values()) if isinstance(b, dict) else np.asarray(b)
    # ---------------------------------------------------------------- shapes
    def add(s, f, lo, hi, mat, bone, k=.03, sub=False): w = bone if callable(bone) else (lambda P, w=s.ww(bone): np.repeat(w[None], len(P), 0)); s.ops.append((f, np.asarray(lo, float), np.asarray(hi, float), mat, w, k, sub)); return s
    def ball(s, c, r, mat, bone, k=.04, rot=None, sub=False, p=2.):
        c = np.asarray(c, float); r = np.broadcast_to(np.asarray(r, float), 3).copy(); R = np.eye(3) if rot is None else rot; m = r.max()
        def f(P): q = np.abs((P - c) @ R) / r; n = (q ** p).sum(1) ** (1 / p); g = np.sqrt(((q / r) ** 2).sum(1)) / np.maximum(np.sqrt((q ** 2).sum(1)), 1e-6); return (n - 1) / np.maximum(g, 1 / m)
        return s.add(f, c - m, c + m, mat, bone, k, sub)
    def tube(s, pts, rad, mat, bone, k=.03, flat=None, sub=False, n=None):
        """flat: (axis, factor) squashes the section along an axis. bone: one, or one per point."""
        pts = np.asarray(pts, float); rad = np.broadcast_to(np.asarray(rad, float), len(pts)).copy(); W = np.array([s.ww(b) for b in bone]) if isinstance(bone, (list, tuple)) else np.repeat(s.ww(bone)[None], len(pts), 0)
        if n: u0 = np.linspace(0, 1, len(pts)); u1 = np.linspace(0, 1, n); pts = spline(pts, n); rad = np.interp(u1, u0, rad); W = np.array([np.interp(u1, u0, W[:, j]) for j in range(W.shape[1])]).T
        ax = None if flat is None else (np.asarray(flat[0], float) / np.linalg.norm(flat[0]), flat[1])
        def near(P):
            bd = np.full(len(P), 1e9, np.float32); bi = np.zeros(len(P), int); bt = np.zeros(len(P), np.float32)
            for i in range(len(pts) - 1):
                a, d = pts[i], pts[i + 1] - pts[i]; q = P - a; t = np.clip(q @ d / max(d @ d, 1e-9), 0, 1); v = q - t[:, None] * d
                if ax is not None: c = v @ ax[0]; l = np.sqrt(np.maximum((v ** 2).sum(1) - c * c, 0) + (c / ax[1]) ** 2)
                else: l = np.sqrt((v ** 2).sum(1))
                e = l - (rad[i] + (rad[i + 1] - rad[i]) * t); m = e < bd; bd[m] = e[m]; bi[m] = i; bt[m] = t[m]
            return bd, bi, bt
        r = rad.max(); return s.add(lambda P: near(P)[0] * (1 if ax is None or ax[1] >= 1 else .75), pts.min(0) - r, pts.max(0) + r, mat, lambda P: (lambda _, i, t: W[i] * (1 - t)[:, None] + W[i + 1] * t[:, None])(*near(P)), k, sub)
    def box(s, c, half, mat, bone, rot=None, r=.02, k=.008, sub=False, taper=0.):
        c = np.asarray(c, float); half = np.asarray(half, float); R = np.eye(3) if rot is None else rot; m = np.linalg.norm(half)
        def f(P): q = (P - c) @ R; g = 1 - taper * np.clip(q[:, 2] / half[2], -1, 1); q = np.abs(q) - (np.stack([half[0] * g, half[1] * g, np.full(len(q), half[2])], 1) - r); return np.sqrt((np.maximum(q, 0) ** 2).sum(1)) + np.minimum(q.max(1), 0) - r
        return s.add(f, c - m, c + m, mat, bone, k, sub)
    def d(s, P, upto=None):
        P = np.asarray(P, np.float32); out = np.full(len(P), 9., np.float32)
        for f, lo, hi, m, w, k, sub in s.ops[:upto]:
            mg = max(4 * k, .06) + s.mg; i = np.where(((P > lo - mg) & (P < hi + mg)).all(1))[0]
            if not len(i): continue
            e = f(P[i]).astype(np.float32); a = out[i]; k = max(k, 1e-4)
            if sub: h = np.clip(.5 - .5 * (a + e) / k, 0, 1); out[i] = a * (1 - h) - e * h + k * h * (1 - h)
            else: h = np.clip(.5 + .5 * (a - e) / k, 0, 1); out[i] = a * (1 - h) + e * h - k * h * (1 - h)
        return out
    mg = 0.
    def info(s, P):
        """Which material and bones each surface point belongs to."""
        D = np.full((len(P), len(s.ops)), 9., np.float32); W = np.zeros((len(P), len(s.nm)))
        for j, (f, lo, hi, m, w, k, sub) in enumerate(s.ops):
            i = np.where(((P > lo - .1) & (P < hi + .1)).all(1))[0]
            if len(i): e = f(P[i]); D[i, j] = np.abs(e) if sub else e
        n = D.min(1, keepdims=True); L = [x[3] for x in s.ops]; soft = np.array([0. if x[6] else 1. for x in s.ops]); E = np.exp(-np.maximum(D - n, 0) / s.blend) * soft + 1e-9 * soft
        for j, o in enumerate(s.ops):
            i = np.where(E[:, j] > 1e-3)[0]
            if len(i) and not o[6]: W[i] += o[4](P[i]) * E[i, j][:, None]
        near = D.argmin(1); return near, L, W / np.maximum(W.sum(1, keepdims=True), 1e-9)
    blend = .035
    def on(s, P, it=4):
        """Drops points onto the surface; returns them with their normals."""
        P = np.asarray(P, float).copy(); e = .006
        for _ in range(it):
            Q = np.concatenate([P] + [P + d for d in np.eye(3) * e] ); D = s.d(Q).reshape(4, -1); N = np.stack([D[i + 1] - D[0] for i in range(3)], 1); N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9); P -= N * np.clip(D[0], -.2, .2)[:, None]
        return P, N
    # ---------------------------------------------------------------- the solid
    def solid(s, h):
        lo = np.min([o[1] for o in s.ops if not o[6]], 0) - 3 * h; hi = np.max([o[2] for o in s.ops if not o[6]], 0) + 3 * h; B = 8; n = (np.ceil((hi - lo) / h / B).astype(int) + 1); g = np.stack(np.meshgrid(*[np.arange(x) for x in n], indexing="ij"), -1).reshape(-1, 3); c = lo + (g + .5) * B * h - h / 2; s.mg = B * h; dc = s.d(c); s.mg = 0.
        F = np.repeat(np.repeat(np.repeat(np.where(dc < 0, -1., 1.).astype(np.float32).reshape(n), B, 0), B, 1), B, 2); keep = np.where(np.abs(dc) < B * h * 1.35 + .02)[0]; o = np.stack(np.meshgrid(*[np.arange(B)] * 3, indexing="ij"), -1).reshape(-1, 3)
        for i in range(0, len(keep), 2000): I = (g[keep[i:i + 2000]][:, None] * B + o[None]).reshape(-1, 3); F[I[:, 0], I[:, 1], I[:, 2]] = s.d(lo + I * h)
        S = F < 0; m = np.zeros([x - 1 for x in F.shape], np.int8)
        for a in (0, 1):
            for b in (0, 1):
                for c in (0, 1): m += S[a:F.shape[0] - 1 + a, b:F.shape[1] - 1 + b, c:F.shape[2] - 1 + c]
        cell = np.stack(np.where((m > 0) & (m < 8)), 1); ix = np.full(m.shape, -1, np.int32); ix[cell[:, 0], cell[:, 1], cell[:, 2]] = np.arange(len(cell)); acc = np.zeros((len(cell), 3)); cnt = np.zeros(len(cell)); C = [(a, b, c) for a in (0, 1) for b in (0, 1) for c in (0, 1)]; val = {c: F[cell[:, 0] + c[0], cell[:, 1] + c[1], cell[:, 2] + c[2]] for c in C}
        for a in C:
            for x in range(3):
                if a[x]: continue
                b = tuple(1 if i == x else a[i] for i in range(3)); u, v = val[a], val[b]; k = (u < 0) != (v < 0); t = np.where(k, u / np.where(k, u - v, 1), 0); p = np.array(a, float)[None].repeat(len(cell), 0); p[:, x] += t; acc += p * k[:, None]; cnt += k
        V = lo + (cell + acc / cnt[:, None]) * h; Q = []
        for x in range(3):
            y, z = (x + 1) % 3, (x + 2) % 3; sl = [slice(None)] * 3; sh = [slice(None)] * 3; sl[x] = slice(0, -1); sh[x] = slice(1, None); e = np.stack(np.where(S[tuple(sl)] != S[tuple(sh)]), 1); e = e[(e[:, y] > 0) & (e[:, z] > 0) & (e < np.array(m.shape)).all(1)]; flip = S[e[:, 0], e[:, 1], e[:, 2]]
            def at(dy, dz): c = e.copy(); c[:, y] -= dy; c[:, z] -= dz; return ix[c[:, 0], c[:, 1], c[:, 2]]
            q = np.stack([at(1, 1), at(0, 1), at(0, 0), at(1, 0)], 1); q[~flip] = q[~flip][:, ::-1]; Q.append(q)
        Q = np.concatenate(Q); Q = Q[(Q >= 0).all(1)]; return V, Q
    # ---------------------------------------------------------------- things set on it
    def part(s, V, F, mat, W): V = np.asarray(V, float); W = np.asarray(W); s.parts.append((V, F, mat, np.repeat(W[None], len(V), 0) if W.ndim == 1 else W))
    def rod(s, pts, rad, mat, bone=None, seg=7, n=None, sq=1., rough=.0, fl=1.):
        """A root, horn, claw or spike. bone None: it follows the body beneath it."""
        pts = np.asarray(pts, float); rad = np.broadcast_to(np.asarray(rad, float), len(pts)).copy()
        if n: rad = np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(pts)), rad); pts = spline(pts, n)
        m = len(pts); V = []; T = np.gradient(pts, axis=0); T /= np.maximum(np.linalg.norm(T, axis=1, keepdims=True), 1e-9); u = frame(T[0])[1]
        for i in range(m):
            u = u - T[i] * (u @ T[i]); u /= np.linalg.norm(u); v = np.cross(T[i], u); a = np.arange(seg) * TAU / seg; r = rad[i] * (1 + rough * s.rng.uniform(-1, 1, seg)); V.append(pts[i] + np.cos(a)[:, None] * r[:, None] * u * fl + np.sin(a)[:, None] * r[:, None] * v * sq)
        V = np.concatenate(V + [pts[:1], pts[-1:]]); F = [[i * seg + j, i * seg + (j + 1) % seg, (i + 1) * seg + (j + 1) % seg, (i + 1) * seg + j] for i in range(m - 1) for j in range(seg)] + [[m * seg, (j + 1) % seg, j] for j in range(seg)] + [[m * seg + 1, (m - 1) * seg + j, (m - 1) * seg + (j + 1) % seg] for j in range(seg)]
        if bone is None: w = s.info(pts)[2]; W = np.concatenate([np.repeat(w, seg, 0), w[:1], w[-1:]])
        elif isinstance(bone, (list, tuple)): k = np.array([s.ww(b) for b in bone]); w = np.array([np.interp(np.linspace(0, 1, m), np.linspace(0, 1, len(k)), k[:, j]) for j in range(k.shape[1])]).T; W = np.concatenate([np.repeat(w, seg, 0), w[:1], w[-1:]])
        else: W = s.ww(bone)
        s.part(V, F, mat, W); return pts
    def roots(s, P0, D0, n, step, r, mat="root", lift=.35, wob=.35, taper=.18, seg=6, box=None):
        """Roots that crawl over the finished body, all at once."""
        P, N = s.on(P0); D = np.asarray(D0, float); D = D / np.linalg.norm(D, axis=1, keepdims=True); r = np.broadcast_to(r, len(P)).copy(); path = [P + N * r[:, None] * lift]
        for i in range(n - 1):
            D = D + s.rng.normal(0, wob, D.shape); D -= N * (D * N).sum(1, keepdims=True); D /= np.maximum(np.linalg.norm(D, axis=1, keepdims=True), 1e-9); P, N = s.on(P + D * step, 2); path.append(P + N * r[:, None] * (lift + .5 * math.sin(i * 1.3)))
        path = np.array(path)
        for j in range(path.shape[1]):
            q = path[:, j]; gap = np.linalg.norm(np.diff(q, axis=0), axis=1); bad = np.where(gap > step * 2.2)[0]; q = q[:bad[0] + 1] if len(bad) else q
            if len(q) > 3: m = len(q); s.rod(q, r[j] * np.linspace(1, taper, m) * (1 + .2 * np.sin(np.arange(m) * 1.7 + j)), mat, None, seg, None, rough=.10)
    def wind(s, a, b, R, turns, r, mat, bone, n=22, ph=0., seg=6): a, b = np.asarray(a, float), np.asarray(b, float); d, u, v = frame(b - a); t = np.linspace(0, 1, n); R = np.interp(t, np.linspace(0, 1, len(R)), R) if np.ndim(R) else np.full(n, R); s.rod([a + (b - a) * x + (u * math.cos(ph + TAU * turns * x) + v * math.sin(ph + TAU * turns * x)) * q for x, q in zip(t, R)], r * (1 + .15 * np.sin(np.arange(n))), mat, bone, seg, rough=.08)
    def claws(s, c, fwd, n, spread, L, r, mat, bone, down=.5, side=None):
        f = np.asarray(fwd, float); f /= np.linalg.norm(f); x = np.cross(f, [0, 0, 1.]) if side is None else np.asarray(side, float); x /= np.linalg.norm(x)
        for i in range(n): u = (i - (n - 1) / 2) / max(1, (n - 1) / 2); o = np.asarray(c, float) + x * u * spread; d = f + x * u * .25; s.rod([o - d * L * .2, o + d * L * .4 + [0, 0, L * .10], o + d * L * .8 - [0, 0, L * down * .35], o + d * L - [0, 0, L * down]], np.array([1, .9, .5, .05]) * r, mat, bone, 6, 7)
    def shards(s, c, up, n, L, r, mat, bone, spread=.5, seg=5):
        for i in range(n): d = np.asarray(up, float) / np.linalg.norm(up) + s.rng.normal(0, spread, 3); d /= np.linalg.norm(d); l = L * s.rng.uniform(.45, 1.15); o = np.asarray(c, float) + s.rng.normal(0, r * 1.2, 3); s.rod([o - d * l * .15, o + d * l * .35, o + d * l * .8, o + d * l], np.array([.8, 1, .62, .03]) * r * s.rng.uniform(.6, 1.2), mat, bone, seg)
    def fur(s, where, n, L, w, comb, col, lift=.35, name="fur"):
        """where(P, N) -> how likely; comb: direction or f(P)."""
        s.cards.append((where, n, L, w, comb, col, lift, name))


def cut(kind, P, N, sc, seed):
    """How deep the surface is worked at each point, 0..1, and where its crevices are."""
    if kind == "ridge": q = P * [sc, sc, sc * .22]; q = q + .35 * np.stack([vnoise(P * sc * .4, seed + 5), vnoise(P * sc * .4, seed + 6), 0 * P[:, 0]], 1); a = 1 - np.abs(vnoise(q, seed)); b = 1 - np.abs(vnoise(q * 2.3, seed + 1)); h = .62 * a ** 1.5 + .28 * b + .1 * vnoise(P * sc * 5, seed + 2)
    elif kind == "stone": q = P + .05 * np.stack([vnoise(P * sc, seed + i) for i in (7, 8, 9)], 1); a = np.abs(vnoise(q * sc * .8, seed)); c = np.abs(vnoise(q * sc * .9, seed + 3)); h = .75 * ss(0, .055, a) * ss(0, .035, c) + .16 * vnoise(P * sc * 4, seed + 1) + .09 * vnoise(P * sc * 13, seed + 2)
    elif kind == "scale":      # lapped scales: cells with raised, crisp rims
        q = P * [sc, sc * .72, sc]; q = q + .25 * np.stack([vnoise(P * sc * .3, seed + i) for i in (7, 8, 9)], 1); b0 = np.floor(q); f1 = np.full(len(P), 9.); f2 = f1.copy()
        for o in np.stack(np.meshgrid(*[(-1, 0, 1)] * 3, indexing="ij"), -1).reshape(-1, 3): c = b0 + o; n = np.sin(c @ np.array([[127.1, 269.5, 113.5], [311.7, 183.3, 271.9], [74.7, 246.1, 124.6]]) + seed) * 43758.5453; e = np.sqrt(((c + .5 + .32 * ((n - np.floor(n)) * 2 - 1) - q) ** 2).sum(1)); f2 = np.minimum(np.maximum(e, f1), f2); f1 = np.minimum(e, f1)
        h = .25 + .75 * ss(0, .16, f2 - f1) - .22 * f1 + .05 * vnoise(P * sc * 4, seed)
    elif kind == "moss": h = .5 + .35 * vnoise(P * sc, seed) + .25 * vnoise(P * sc * 2.6, seed + 1)
    elif kind == "dent": h = .7 + .25 * vnoise(P * sc, seed) + .12 * vnoise(P * sc * 4, seed + 1)
    elif kind == "fur": h = .5 + .3 * vnoise(P * [sc, sc * .3, sc * .5], seed) + .2 * vnoise(P * sc * 2, seed + 1)
    else: h = .6 + .25 * vnoise(P * sc, seed) + .2 * (1 - np.abs(vnoise(P * sc * 2.1, seed + 1)))
    return h
