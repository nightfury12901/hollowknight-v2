"""The wardrobe everyone but Kael is dressed from: clothes and armour cut to fit any body human.py can make.
Each method adds finished parts to W.out as name -> (Shell, surface, how much of the mesh to keep, ornament uv or None)."""
from kael_outfit import *
import surfaces

TAU = 2 * math.pi


def lin(h):
    h = h.lstrip("#"); return tuple((lambda c: c / 12.92 if c <= .04045 else ((c + .055) / 1.055) ** 2.4)(int(h[i:i + 2], 16) / 255) for i in (0, 2, 4))


def mul(c, k): return tuple(min(1, x * k) for x in c)


def dye(name, hexcol, kind="wool"):
    """A surface in any colour: wool, linen, silk, leather, metal, skin, wood, stone, bark, bone."""
    c = lin(hexcol); S = surfaces.SURF; g = .3 * c[0] + .59 * c[1] + .11 * c[2]; sat, dk = (.78, .50) if kind in ("wool", "leather", "silk") else (.85, .62) if kind in ("linen", "wood") else (.9, .5) if kind in ("bone", "stone") else (1, 1); c = tuple((g + (x - g) * sat) * dk for x in c)      # old dyes on worn cloth, not paint
    if kind == "wool": S[name] = dict(a=c, b=mul(c, .42), r=.93, weave=1050, wd=.00018)
    elif kind == "linen": S[name] = dict(a=c, b=mul(c, .55), r=.90, weave=1300, wd=.00013)
    elif kind == "silk": S[name] = dict(a=c, b=mul(c, .50), r=.76, weave=1700, wd=.00007)
    elif kind == "leather": S[name] = dict(a=c, b=mul(c, .45), r=.55, wear=mul(tuple(x + .02 for x in c), 2.1), w=.5, grain=470, gd=.0003)
    elif kind == "metal": S[name] = dict(a=c, b=mul(c, .36), r=.38, m=1, wear=mul(tuple(x + .03 for x in c), 1.9), w=.7)
    elif kind == "skin": S[name] = dict(a=c, b=mul(c, .74), r=.56)
    elif kind == "wood": S[name] = dict(a=c, b=mul(c, .45), r=.62, wear=mul(c, 1.8), w=.4, grain=150, gd=.0004)
    elif kind == "stone": S[name] = dict(a=c, b=mul(c, .55), r=.88, grain=36, gd=.0010, wear=mul(c, 1.3), w=.5)
    elif kind == "bone": S[name] = dict(a=c, b=mul(c, .5), r=.60, wear=mul(c, 1.25), w=.4)
    return name


def tube(pts, rad, W, seg=10, flat=1.0, cap=True, up=None):
    """A swept round section through points: rad per point; flat < 1 squashes it."""
    pts = np.asarray(pts, float); n = len(pts); rad = np.broadcast_to(np.asarray(rad, float), (n,)); T_ = np.gradient(pts, axis=0); T_ /= np.maximum(np.linalg.norm(T_, axis=1, keepdims=True), 1e-9)
    u = np.array([0, 0, 1.]) if up is None else np.asarray(up, float); u = u if abs(u @ T_[0]) < .92 else np.array([0, 1., 0]); G = np.zeros((n, seg, 3))
    for i in range(n):
        s = np.cross(T_[i], u); s /= np.linalg.norm(s); u = np.cross(s, T_[i])
        for j in range(seg): a = TAU * j / seg; G[i, j] = pts[i] + (s * math.cos(a) + u * math.sin(a) * flat) * rad[i]
    WW = np.asarray(W, float); WW = np.repeat(WW[None], n, 0) if WW.ndim == 1 else WW; s = grid(G, np.repeat(WW[:, None], seg, 1), True)
    if cap: s.faces += [list(range(seg)), list(range((n - 1) * seg, n * seg))[::-1]]
    vol = (np.cross(s.P[[f[0] for f in s.faces]], s.P[[f[1] for f in s.faces]]) * s.P[[f[2] for f in s.faces]]).sum(); s = s if vol > 0 else flip(s); s.N = s.normals(); return s


def lathe(c, ax, prof, W, seg=18, ref=(1, 0, 0), warp=None):
    """prof: [(along, radius)]; closed at both ends."""
    ax = np.asarray(ax, float); ax = ax / np.linalg.norm(ax); x = np.asarray(ref, float); x = x if abs(x @ ax) < .9 else np.array([0, 1., 0]); x = x - ax * (x @ ax); x /= np.linalg.norm(x); y = np.cross(ax, x); G = np.zeros((len(prof), seg, 3))
    for i, (t, r) in enumerate(prof):
        for j in range(seg): a = TAU * j / seg; q = r * (warp(a, i) if warp else 1); G[i, j] = np.asarray(c) + ax * t + (x * math.cos(a) + y * math.sin(a)) * q
    s = grid(G, np.repeat(np.asarray(W, float)[None], len(prof) * seg, 0).reshape(len(prof), seg, -1), True); s.faces += [list(range(seg)), list(range((len(prof) - 1) * seg, len(prof) * seg))[::-1]]
    vol = (np.cross(s.P[[f[0] for f in s.faces]] - c, s.P[[f[1] for f in s.faces]] - c) * (s.P[[f[2] for f in s.faces]] - c)).sum(); s = s if vol > 0 else flip(s); s.N = s.normals(); return s


def blade(c, ax, side, L, w, t, W, tip=.18, wave=0., nseg=14, curve=0.):
    """A double-edged blade with a central ridge; ax: along, side: across the flat; curve bends it sideways."""
    ax, side = (np.asarray(q, float) / np.linalg.norm(q) for q in (ax, side)); n = np.cross(ax, side); G = []
    for i in range(nseg + 1):
        v = i / nseg; k = min(1, (1 - v) / tip) ** .75 if v > 1 - tip else 1; ww = w * k * (1 + wave * math.sin(v * 22)); o = np.asarray(c) + ax * L * v + side * curve * L * v * v
        G.append([o + side * ww, o + n * t * max(k, .1), o - side * ww, o - n * t * max(k, .1)])
    G = np.array(G); s = grid(G, np.repeat(np.asarray(W, float)[None], 4 * (nseg + 1), 0).reshape(nseg + 1, 4, -1), True); s.faces += [[0, 1, 2, 3], [nseg * 4 + 3, nseg * 4 + 2, nseg * 4 + 1, nseg * 4]]
    vol = (np.cross(s.P[[f[0] for f in s.faces]] - c, s.P[[f[1] for f in s.faces]] - c) * (s.P[[f[2] for f in s.faces]] - c)).sum(); return s if vol > 0 else flip(s)


def spline(P, n=16):
    """A smooth curve through a few points."""
    P = np.asarray(P, float); Q = np.concatenate([[2 * P[0] - P[1]], P, [2 * P[-1] - P[-2]]]); out = []
    for t in np.linspace(0, len(P) - 1 - 1e-6, n): i = int(t); f = t - i; a, b, c, d = Q[i:i + 4]; out.append(.5 * (2 * b + (c - a) * f + (2 * a - 5 * b + 4 * c - d) * f * f + (3 * b - a - 3 * c + d) * f ** 3))
    return np.array(out)


class Wardrobe:
    v2 = False
    def __init__(s, h, levels=1, seed=3):
        s.h = h; b = s.b = Body(h, levels); s.out = {}; s.nm = b.names; s.I = {n: i for i, n in enumerate(b.names)}; s.rng = np.random.default_rng(seed); s.seed = seed; N0 = b.N.copy()
        s.top = b.P[:, 2].max(); s.k = s.top / 1.80; b.X = np.concatenate([N0, np.stack([b.along_arm("l"), b.along_arm("r"), b.arm["l"], b.arm["r"], b.leg["l"], b.leg["r"], b.head + b.neck], 1)], 1)
        s.shz, s.pz, s.kz, s.az, s.nz = b.sh["l"][2], b.J("pelvis")[2], b.kn["l"][2], b.an["l"][2], b.J("neck")[2]; s.waist = s.pz + .075 * s.k; s.ny = b.J("neck")[1]; s.nc = np.array([0, s.ny + .012 * s.k, s.nz + .004])
        s.shx = b.sh["l"][0]; s._hull(); s.tor = None
        hd = b.head > .5; ez = b.J("l-eye")[2]; s.ez = ez; ys = b.P[hd & (b.P[:, 2] > ez)][:, 1]; s.hc = np.array([0, (ys.min() + ys.max()) / 2, ez + .02 * s.k]); s.hr = np.array([np.abs(b.P[hd & (b.P[:, 2] > ez + .02)][:, 0]).max(), (ys.max() - ys.min()) / 2, s.top - ez]); s.grips()

    # -- helpers
    def one(s, n): return np.eye(len(s.nm))[s.I[n]]
    def mix(s, d): return sum(s.one(a) * v for a, v in d.items())
    def put(s, n, sh, mat, keep=1.0, orn=None):
        if len(sh.faces): s.out[n] = (sh, mat, keep, orn)
        return sh
    def ref(s, t): return t.X[:, :3] / np.maximum(np.linalg.norm(t.X[:, :3], axis=1, keepdims=True), 1e-9)

    def _hull(s):
        """How far the body reaches at every angle and height, arms left out."""
        b = s.b; m = (b.arm["l"] + b.arm["r"] < .35) & (b.head < .5); P = b.P[m]; s.HZ = np.linspace(0, s.nz, 60); s.HA = np.linspace(-math.pi, math.pi, 49)[:-1]; T = np.zeros((60, 48)); a = np.arctan2(P[:, 0], -P[:, 1]); r = np.hypot(P[:, 0], P[:, 1])
        for i, z in enumerate(s.HZ):
            q = np.abs(P[:, 2] - z) < .022
            for j, w in enumerate(s.HA): k = q & (np.abs(np.angle(np.exp(1j * (a - w)))) < .13); T[i, j] = r[k].max() if k.any() else 0
        for i in range(60):
            if T[i].max() > 0: T[i] = np.maximum(T[i], (np.roll(T[i], 1) + np.roll(T[i], -1)) / 2 * .98)
        for _ in range(2): T = np.maximum(T, .25 * np.roll(T, 1, 1) + .5 * T + .25 * np.roll(T, -1, 1))
        s.HT = T

    def hull(s, a, z):
        fi = np.clip(z / s.nz * 59, 0, 58.999); i = int(fi); fa = ((a + math.pi) % TAU) / TAU * 48; j = int(fa) % 48; u, v = fi - i, fa - int(fa); T = s.HT; return (T[i, j] * (1 - v) + T[i, (j + 1) % 48] * v) * (1 - u) + (T[i + 1, j] * (1 - v) + T[i + 1, (j + 1) % 48] * v) * u

    def near(s, sh, p): k = np.argmin(((sh.P - p) ** 2).sum(1)); return sh.P[k], sh.N[k], sh.W[k]

    def grips(s):
        """Palm frames: centre, along the held shaft (thumb side), out of the back of the hand."""
        b = s.b; rig = s.h.armature("tmp_rig"); s.grip = {}
        for q in "lr":
            B = rig.data.bones; H = np.array(B["hand_" + q].head_local); mid = np.array(B["middle_01_" + q].head_local); pk, ix = (np.array(B[f + "_01_" + q].head_local) for f in ("pinky", "index")); pal = (ix - pk) / np.linalg.norm(ix - pk); f = (mid - H) / np.linalg.norm(mid - H); n = np.cross(pal, f); th = np.array(B["thumb_02_" + q].head_local) - H; n = n if n @ th > 0 else -n; n /= np.linalg.norm(n)
            s.grip[q] = (H + (mid - H) * .82 + n * .027 * s.k, pal, -n, f)
        d = rig.data; bpy.data.objects.remove(rig); bpy.data.armatures.remove(d)

    # -- cloth ---------------------------------------------------------------------------------------------------
    def trousers(s, mat, loose=1.0, low=None, keep=.24):
        b, k = s.b, s.k; P = b.P; low = s.kz - .135 * k if low is None else low; s.legs = (mat, loose, low, keep)
        t = b.clip(np.where(b.arm["l"] + b.arm["r"] > .5, -1, s.waist + .03 - P[:, 2])); t = t.clip(t.B[:, 2] - low); ref = s.ref(t); q = t.smooth(14, .5).keep_out(ref, .006 * k); zb = q.B[:, 2]
        kd = np.exp(-((zb - s.kz) / .09) ** 2); bd = np.exp(-((zb - low - .06) / .04) ** 2); c = q.P; f1 = vnoise(c * [16, 16, 34] + np.stack([vnoise(c * 9, 3)] * 3, 1) * 1.3, s.seed); f2 = vnoise(c * [30, 30, 60], 2)
        q = q.push((.004 + .010 * bd * loose + .010 * (loose - 1) + (.0045 + .008 * kd + .007 * bd) * f1 * loose + .002 * f2) * k).keep_out(ref, .005 * k); s.put("trousers", q.thick(.004), mat, keep); return s

    def sleeves(s, mat, end=1.9, loose=1.0, flare=0., start=.12, trim=None, keep=.24, only="lr", tag=""):
        b, k = s.b, s.k
        for q in only:
            i = 3 + (q == "r"); t = b.clip(b.arm[q] - start); t = t.clip(end - t.X[:, i]); ref = s.ref(t); g = t.smooth(6).keep_out(ref, .006 * k); a = g.X[:, i]; el = np.exp(-((a - 1.) / .2) ** 2); c = g.P; ax = b.wr[q] - b.sh[q]; ax /= np.linalg.norm(ax)
            f = vnoise(c * 30 + np.stack([vnoise(c * 11, 5)] * 3, 1) * 1.5, 6 + i + s.seed); w = np.sin((c @ ax) * 95 + 3 * vnoise(c * 14, 8 + i)) * .5 + f * .7
            g = g.push((.004 + .008 * loose * ss(.35, 1., a) * (1 - .6 * ss(end - .35, end, a) * (flare == 0)) + (.0022 + .0045 * el * loose) * w) * k).keep_out(ref, .005 * k)
            if flare:     # wide sleeves fall away under the wrist
                g = g.smooth(5); dn = np.array([0, 0, -1.]); fl = flare * ss(.75, end, a) ** 1.4; under = np.clip(.45 - .55 * g.N[:, 2], 0, 1); fo = 1 + .18 * np.sin(b.around(b.el[q], b.wr[q], g.P, np.array([0, -1., 0])) * 5); g.P = g.P + g.N * (fl * (.25 + .5 * under) * fo)[:, None] + dn * (fl * .55 * under)[:, None]; g = Shell(g.P, g.W, g.faces, g.B, g.X)
            s.put(f"sleeve{tag}_{q}", g.thick(.004 * k, back=flare > 0), mat, keep)
            if tag and f"sleeve_{q}" in s.out: o_, m_, k_, r_ = s.out[f"sleeve_{q}"]; s.out[f"sleeve_{q}"] = (o_.clip(o_.X[:, i] - (end - .45)), m_, k_, r_)
            if trim: r = g.clip(.026 * k - np.abs(g.X[:, i] - end) * .26 * k); s.put(f"cuff{tag}_{q}", r.push(.003 * k).thick(.004 * k), trim, .5)
        return s

    def torso(s, mat, gap=.012, neck=.0, vee=0., low=None, wide=1.0, name="torso", keep=.22, folds=1.0, trim=None):
        """A fitted body: collar height `neck`, `vee` opens it at the throat."""
        b, k = s.b, s.k; x, y, z = b.P.T; low = s.waist - .03 * k if low is None else low; lim = (s.shx + .022 * k + .10 * np.clip(z - s.shz, -.2, .1)) * wide
        t = b.clip(np.minimum(lim - np.abs(x), z - low)); col = lambda q: s.nz + neck * k + .42 * q.B[:, 1] - q.B[:, 2] - vee * np.exp(-(q.B[:, 0] / (.030 * k + vee * .30)) ** 2) * (q.B[:, 1] < s.ny) * 1.0
        t = t.clip(np.maximum(col(t), -1)); t.B = t.smooth(16).P; t.P = t.B.copy(); ref = t.normals(); g = t.taut(ref, gap * k, mask=1 - ss(s.nz - .07 * k, s.nz - .02 * k, t.B[:, 2])); c = g.P; wst = np.exp(-((g.B[:, 2] - s.waist - .06 * k) / (.06 * k)) ** 2)
        g = g.push((.003 + folds * (vnoise(c * [14, 14, 26], 21 + s.seed) * .5 + vnoise(c * [26, 26, 44], 22) * .3) * (.002 + .005 * wst)) * k); s.tor = g if s.tor is None or name == "torso" else s.tor; s.put(name, g.thick(.005 * k), mat, keep)
        if trim: r = g.clip(.011 * k - g.rim_dist(lambda p: (np.abs(p[:, 0]) < .125 * k) & (p[:, 2] > s.waist + .05 * k))); s.put(name + "_collar", r.push(.0035 * k).thick(.004 * k), trim, .5)
        return g

    def skirt(s, name, mat, z1, z0=None, a0=-math.pi, a1=math.pi, gap=.014, flare=.10, folds=9, depth=.012, tear=0., follow=.92, trim=None, orn=None, keep=1.0, nu=None, nv=None, both=True, swing=0., thick=.004, split=.45):
        """Cloth hanging from the waist over the hips, all round or as a panel from angle a0 to a1."""
        k = s.k; z0 = s.waist + .008 * k if z0 is None else z0; full = a1 - a0 > TAU - .01; L = z0 - z1; nu = nu or max(9, int((a1 - a0) * 11)); nv = nv or max(10, int(L / k * 26)); G = np.zeros((nv, nu, 3)); WW = np.zeros((nv, nu, len(s.nm))); ph = s.rng.uniform(0, 6)
        A = np.linspace(a0, a1, nu + (1 if full else 0))[:nu]; tr = np.array([vnoise(np.array([[a * 3.1, ph, 0]]), 5)[0] * .6 + abs(vnoise(np.array([[a * 9., ph, 2]]), 6)[0]) * .8 for a in A]); R = np.zeros((nv, nu))
        for j, a in enumerate(A):
            r = 0
            for i in range(nv): z = z0 - L * i / (nv - 1); r = max(r * .999, s.hull(a, max(z, s.pz - .16 * k)) + gap * k); R[i, j] = r
        for _ in range(3): R[1:-1] = .5 * R[1:-1] + .25 * (R[:-2] + R[2:]); R = np.maximum(R, .5 * R + .25 * (np.roll(R, 1, 1) + np.roll(R, -1, 1))) if full else R
        s.lay_ = getattr(s, 'lay_', []); mine = np.zeros((nv, nu)); clear = lambda a_, z_, r_, m_: max([r_] + [np.interp(-z_, -Z_, Q_[:, np.argmin(np.abs(np.angle(np.exp(1j * (A_ - a_)))))]) + m_ for A_, Z_, Q_ in s.lay_ if Z_[-1] - .02 <= z_ <= Z_[0] + .02 and np.abs(np.angle(np.exp(1j * (A_ - a_)))).min() < .12])
        for i in range(nv):
            v = i / (nv - 1); z = z0 - L * v
            for j, a in enumerate(A):
                fo = (math.sin(a * folds + ph + .7 * math.sin(a * 2 + v * 2)) + .45 * math.sin(a * folds * 1.9 + 2 * ph)) * depth * ss(.03, .7, v) * k; r = R[i, j] + flare * k * v ** .85 + fo + .006 * k * v * vnoise(np.array([[a * 2.4, v * 2.5, ph]]), 31)[0]; r = clear(a, z, r, .010 * k * ss(0, .1, v)) if name[:5] not in ('fauld', 'tasse') else r; mine[i, j] = r; aa = a + swing * v; zz = z + tear * k * tr[j] * ss(.55, 1, v); G[i, j] = (math.sin(aa) * r, -math.cos(aa) * r, zz)
                lg = follow * ss(.02, .55, (z0 - z) / max(.001, z0 - s.kz)); sd = ss(-split, split, math.sin(a)); kn = ss(s.kz + .10 * k, s.kz - .16 * k, zz) * .55
                WW[i, j] = s.one("pelvis") * (1 - lg) + lg * (sd * (s.one("thigh_l") * (1 - kn) + s.one("calf_l") * kn) + (1 - sd) * (s.one("thigh_r") * (1 - kn) + s.one("calf_r") * kn))
        s.lay_.append((np.asarray(A), z0 - L * np.linspace(0, 1, nv), mine)); p = grid(G, WW, full); p = p if (p.N * (p.P * [1, 1, 0])).sum() > 0 else flip(p); o = p.thick(thick * k, back=both); on = None
        if orn: on = gridorn(o, *orn[:1], nu, nv, *orn[1:])
        s.put(name, o, mat, keep, on)
        if trim: v = np.repeat(np.linspace(0, 1, nv), nu); w = .022 * k / L; f = v - (1 - w); f = f if full else np.maximum(f, np.maximum(w * .8 - np.tile(np.linspace(0, 1, nu), nv) * (a1 - a0) * .2 / L, w * .8 - (1 - np.tile(np.linspace(0, 1, nu), nv)) * (a1 - a0) * .2 / L)); s.put(name + "_trim", p.clip(f).push(.0025 * k).thick(.004 * k), trim, .8)
        return p

    def belt(s, mat, width=.030, z=None, gap=.020, buck=None, slant=0., name="belt"):
        k = s.k; z = s.waist + .01 * k if z is None else z; cs, sd = [], []
        for a in np.linspace(0, TAU, 64, endpoint=False): r = max(s.hull(a, z), s.hull(a, z + .02), s.hull(a, z - .02)) + gap * k; o = np.array([math.sin(a), -math.cos(a), 0]); cs.append(o * r + np.array([0, 0, z + slant * math.sin(a)])); sd.append(o)
        h = width * k; pr = [(0, -h), (.0045 * k, -h * .9), (.0055 * k, 0), (.0045 * k, h * .9), (0, h), (-.003 * k, 0)]; w = s.mix({"pelvis": .75, "spine_01": .25}); s.put(name, ring_mesh(cs, [np.array([0, 0, 1.])] * 64, sd, pr, np.repeat(w[None], 64, 0)), mat); s.put(name + "_f", flip(ring_mesh(cs, [np.array([0, 0, 1.])] * 64, sd, pr, np.repeat(w[None], 64, 0))), mat) if False else None
        sh = s.out[name][0]; vol = (sh.N * (sh.P - sh.P.mean(0)))[::6].sum(); s.out[name] = (flip(sh) if s.out[name][0].N[2 * 1][1] > 0 else sh, mat, 1.0, None)
        if buck: c = cs[0] + sd[0] * .006 * k; s.put(name + "_buckle", buckle(c, sd[0], np.array([1., 0, 0]), .026 * k, h * 1.25, w, .004 * k), buck)
        s.belt_ring = (cs, sd, w); return s

    def sash(s, mat, side=1, drop=.42):
        cs, sd, w = s.belt_ring; k = s.k; i = 6 if side > 0 else 58; c, o = cs[i], sd[i]; t = np.cross([0, 0, 1.], o); s.put("knot", dome(c + o * .004, t, np.array([0, 0, 1.]), o, .030 * k, .020 * k, w, 12, 4), mat)
        for q, (dx, L) in enumerate(((-.016, drop), (.022, drop * .8))):
            nv, nu = 14, 5; G = np.zeros((nv, nu, 3)); WW = np.zeros((nv, nu, len(s.nm))); th = s.one("thigh_l" if side > 0 else "thigh_r")
            for i_ in range(nv):
                v = i_ / (nv - 1)
                for j in range(nu): u = j / (nu - 1) * 2 - 1; G[i_, j] = c + o * (.010 + .05 * v + .006 * math.sin(u * 3 + v * 5 + q)) * k + t * (dx * (1 + v) + u * (.018 + .012 * v)) * k - np.array([0, 0, L * k * v + .02 * u * v * k]); lg = ss(.05, .7, v) * .85; WW[i_, j] = w * (1 - lg) + th * lg
            p = grid(G, WW); p = p if (p.N @ o).mean() > 0 else flip(p); s.put(f"sash{q}", p.thick(.003 * k, back=True), mat)
        return s

    def apron(s, mat, z1, half=.95, bib=True, tie=None):
        p = s.skirt("apron", mat, z1, a0=-half, a1=half, gap=.030, flare=.085, folds=4, depth=.006)
        if bib and s.tor is not None: t = s.tor; g = t.clip(np.minimum(np.minimum(.105 * s.k - np.abs(t.P[:, 0]), t.P[:, 2] - s.waist + .01), s.shz - .10 * s.k - t.P[:, 2])); g = g.clip(-g.P[:, 1]); s.put("bib", g.push(.009 * s.k).thick(.004 * s.k), mat, .4)
        for q in (-1, 1):
            if bib and s.tor is not None: t = s.tor; f = np.minimum(.010 * s.k - np.abs(t.P[:, 0] - q * .080 * s.k), t.P[:, 2] - (s.shz - .12 * s.k)); s.put(f"apron_strap{q}", t.clip(f).push(.008 * s.k).thick(.004 * s.k), tie or mat, .5)
        return s

    def hands(s, mat, start=1.80, thin=.20):
        for q in "lr":
            i = 3 + (q == "r"); t = s.b.clip(s.b.arm[q] - .5); t = t.clip(t.X[:, i] - start); s.put("hand_" + q, t, mat, thin)
        return s

    def feet_skin(s, mat): pass

    def gloves(s, mat, start=1.84, cuff=None):
        for q in "lr":
            i = 3 + (q == "r"); t = s.b.clip(s.b.arm[q] - .5); t = t.clip(t.X[:, i] - start); g = t.push(.0026 * s.k); s.put("glove_" + q, g.push(.0006 * vnoise(g.P * 120, 40)).thick(.003), mat, .20); hd = s.out.pop("hand_" + q, None); hd and start > 1.5 and s.put("wrist_" + q, hd[0].clip(start + .10 - hd[0].X[:, i]), hd[1], .3)
            if cuff: r = g.clip(start + .12 - g.X[:, i]); s.put("glove_cuff_" + q, r.push((.005 + .012 * ss(start + .12, start, r.X[:, i])) * s.k).thick(.004), cuff, .5)
        return s

    def boots(s, mat, top=None, strap=None, toe=None, buck=None, cuff=None, straps=2, sole="sole", loose=0.):
        """top: height of the shaft (None: to just under the knee; ankle height for shoes)."""
        b, k = s.b, s.k; P = b.P; z = P[:, 2]; top = s.kz - .085 * k if top is None else top; one = s.one
        if getattr(s, 'legs', None) and top < s.legs[2] + .03 * k: s.trousers(s.legs[0], s.legs[1], top - .05 * k, s.legs[3])
        for q, sg in (("l", 1), ("r", -1)):
            fb = P[(b.leg[q] > .5) & (z < s.az + .12 * k)]; low3 = fb[fb[:, 2] < s.az + .01]; tip, hl = low3[np.argmin(low3[:, 1])], low3[np.argmax(low3[:, 1])]; big = low3[low3[:, 1] < hl[1] - .19 * k]; fd = np.array([big[:, 0].mean() - hl[0], big[:, 1].mean() - hl[1], 0]); fd /= np.linalg.norm(fd); fs = np.array([-fd[1], fd[0], 0])
            lu = (low3 - hl) @ fd; LEN = lu.max() + .018 * k; uu = np.linspace(-.014 * k, LEN, 22); sec = []
            for u_ in uu: m_ = np.abs((fb - hl) @ fd - np.clip(u_, .012 * k, lu.max() - .02 * k)) < .014 * k; f_ = fb[m_]; sx = (f_ - hl) @ fs; sec.append((sx.min(), sx.max(), min(f_[:, 2].max(), s.az + .055 * k)))
            sec = np.array(sec); n = 20
            for _ in range(5): sec[1:-1] = (sec[:-2] + 2 * sec[1:-1] + sec[2:]) / 4
            GF = []
            for u_, (lo_, hi_, zt) in zip(uu, sec):
                e_ = min(1, math.sqrt(max(0, 1 - max(0, (u_ - (LEN - .055 * k)) / (.055 * k)) ** 2)) + .02) * min(1, math.sqrt(max(0, 1 - max(0, (.024 * k - u_) / (.040 * k)) ** 2)) + .02); zt2 = .016 * k + (zt - .004 * k) * (.35 + .65 * e_); w_ = ((hi_ - lo_) / 2 + .008 * k) * max(e_, .04); m_ = (lo_ + hi_) / 2; row = []
                for a in np.linspace(0, TAU, n, endpoint=False): ca, sa = math.cos(a), math.sin(a); xs = math.copysign(abs(ca) ** .72, ca) * w_ * (1 - .22 * max(0, sa) ** 2); row.append(hl + fd * u_ + fs * (m_ + xs) + np.array([0, 0, .016 * k + (zt2 - .016 * k) * (.5 + .5 * math.copysign(abs(sa) ** .78, sa)) - hl[2]]))
                GF.append(row)
            GF = np.array(GF); vk = np.repeat(uu, n) / LEN; WF = np.stack([one("ball_" + q) * c_ + one("foot_" + q) * (1 - c_) for c_ in ss(.60, .78, vk)]); foot = grid(GF, WF.reshape(22, n, -1), True); foot.faces += [list(range(n)), list(range(21 * n, 22 * n))[::-1]]; foot = foot if (foot.N * (foot.P - foot.P.mean(0))).sum() > 0 else flip(foot); s.put("boot_foot_" + q, foot, mat, .8)
            if toe: s.put("toecap_" + q, foot.clip(vk - .79).push(.003 * k).thick(.004), toe, .7)
            t = b.clip(np.where(b.leg[q] > .5, np.minimum(top - z, z - s.az + .02 * k), -1.)); ref = s.ref(t); g = t.taut(ref, .011 * k, 4, 7); c = g.P; an = np.exp(-((g.B[:, 2] - s.az - .05 * k) / (.055 * k)) ** 2); f = np.sin(g.B[:, 2] * 120 + 4 * vnoise(c * 12, 51)) * .5 + vnoise(c * 34, 52) * .6; g = g.push((.004 + loose * .010 + f * (.0015 + .004 * an) + .005 * ss(top - .08 * k, top, g.B[:, 2])) * k); s.put("boot_" + q, g.thick(.006 * k), mat, .26); s.bootleg = g
            ft = foot.P; cc = np.array([ft[:, 0].mean(), (ft[:, 1].min() + ft[:, 1].max()) / 2]); A = np.linspace(-math.pi, math.pi, 32, endpoint=False); ln = np.array([((ft[:, :2] - cc) @ np.array([math.cos(a), math.sin(a)])).max() for a in A]); dl = (np.roll(ln, -1) - np.roll(ln, 1)) / (2 * (A[1] - A[0])); O = np.stack([cc[0] + ln * np.cos(A) - dl * np.sin(A), cc[1] + ln * np.sin(A) + dl * np.cos(A)], 1); G = np.array([np.concatenate([cc + (O - cc) * kk, np.full((32, 1), zl * k)], 1) for zl, kk in ((.028, 1.0), (.010, 1.03), (.0, 1.0))]); by = b.J(q + "-foot-1")[1]
            so = grid(G, np.stack([one("ball_" + q) * c_ + one("foot_" + q) * (1 - c_) for c_ in ss(by + .03, by - .03, G.reshape(-1, 3)[:, 1])]).reshape(3, 32, -1), True); so.faces += [list(range(64, 96)), list(range(31, -1, -1))]; so = so if (so.normals()[32:64] * (so.P[32:64] - so.P.mean(0))).sum() > 0 else flip(so); s.put("sole_" + q, so, sole)
            for j in range(straps if strap else 0):
                z_ = s.az + (.075 + .10 * j) * k
                if z_ > top - .03 * k: break
                r = g.clip(.012 * k - np.abs(g.P[:, 2] - z_)); s.put(f"boot_strap_{q}{j}", r.push(.0035 * k).thick(.004 * k), strap, .5)
                if buck: p, nn, w = s.near(r, np.array([b.an[q][0] + sg * .2, b.an[q][1], z_])); s.put(f"boot_buckle_{q}{j}", buckle(p + nn * .006, nn, np.array([0, 1., 0]), .012 * k, .014 * k, w, .0025), buck)
            if cuff: r = g.clip(g.P[:, 2] - top + .055 * k); s.put("boot_cuff_" + q, r.push(.006 * k).thick(.006 * k), cuff, .4)
        return s

    def wraps(s, mat, lo=None, hi=None, n=6):
        """Bandage or cord wound round the shins, over trousers."""
        b, k = s.b, s.k; lo = s.az + .05 * k if lo is None else lo; hi = s.kz - .07 * k if hi is None else hi
        for q in "lr":
            t = b.clip(np.where(b.leg[q] > .5, np.minimum(hi - b.P[:, 2], b.P[:, 2] - lo), -1.)); g = t.taut(s.ref(t), .021 * k, 4, 7); ph = b.around(b.an[q], b.kn[q], g.P, np.array([0, -1., 0])) / TAU; u = (g.P[:, 2] - lo) / (hi - lo) * n + ph; f = np.abs((u % 1) - .5); g = g.push((.0040 * ss(.5, .34, f)) * k); s.put("wrap_" + q, g.thick(.004), mat, .45)
        return s

    def scarf(s, mat, wide=1.0, high=1.0, tail=0, name="scarf", drop=1.0, trim=None):
        """Cloth wound round the neck; wide > 1 spreads it into a shawl over the shoulders."""
        k = s.k; one = s.one; nu, nv = 60, 20; nc = s.nc; pr = np.array([(.070, .040 * high), (.084, .056 * high), (.100, .052 * high), (.111, .034), (.112, .010), (.120, .0), (.134, -.006), (.150 * (1 + .20 * (wide - 1)), -.020), (.164 * (1 + .55 * (wide - 1)), -.044 - .012 * (wide - 1)), (.170 * (1 + .85 * (wide - 1)), -.072 * drop - .05 * (wide - 1)), (.170 * (1 + 1.0 * (wide - 1)), -.092 * drop - .12 * (wide - 1))]); tt = np.linspace(0, 1, len(pr)); ti = np.linspace(0, 1, nv); PR = np.stack([np.interp(ti, tt, pr[:, 0]), np.interp(ti, tt, pr[:, 1])], 1); PR[1:-1] = PR[1:-1] * .5 + (PR[:-2] + PR[2:]) * .25; G = np.zeros((nv, nu, 3)); WW = np.zeros((nv, nu, len(s.nm))); ph = s.rng.uniform(0, 6)
        s.over = s.tor.smooth(3) if s.tor is not None else None; s.over = s.over and Shell(s.over.P, s.over.W, s.over.faces, s.over.B, s.over.X); s.lay = .012 + (.018 if 'cuirass' in s.out else 0) + (.010 if len([1 for n in s.out if n in ('coat', 'over', 'vest', 'jer')]) else 0)
        for i in range(nv):
            v = i / (nv - 1)
            for j in range(nu):
                a = TAU * j / nu; r, u = PR[i] * k; fr = max(0, math.cos(a)); sd = abs(math.sin(a)); w1 = (math.sin(a * 2 + v * 15 + ph + 1.1 * math.sin(a * 3)) * .0055 + math.sin(a * 5 - v * 21 + 2) * .003 + vnoise(np.array([[math.cos(a) * 3.2, math.sin(a) * 3.2, v * 5 + ph]]), 61)[0] * .007) * k; r2 = r * (1 + .16 * sd * v) + w1; p = nc + np.array([math.sin(a) * r2, -math.cos(a) * r2 * .97, u - (.030 * fr * (.4 + v) + .012 * sd * v ** 2) * k + w1 * .5 + .010 * (1 - fr) * k])
                if wide > 1.05: zr = s.nc[2] + .02 - .55 * max(0, abs(p[0]) - .07 * k) ** 1.0 * .55; p[2] += max(0, zr - .02 * k - p[2]) * ss(.12, .80, sd)
                if s.tor is not None and v > .45:
                    K = s.over; e = ((K.P - p) ** 2).sum(1); q_ = np.argmin(e); dd = (p - K.P[q_]) @ K.N[q_]; need = (.010 + s.lay) * k * ss(.45, .6, v); p = p + K.N[q_] * max(0, need - dd) if e[q_] < .003 else p
                G[i, j] = p; cl = ss(.45, 1, v) * sd * .5; q = "l" if math.sin(a) > 0 else "r"; nk = ss(.55, 0, v) * .45; up = ss(1.3, 2., wide) * ss(.8, 1, v) * sd * .4; WW[i, j] = (one("clavicle_" + q) * cl + one("neck_01") * nk * (1 - cl) + one("spine_03") * (1 - nk) * (1 - cl)) * (1 - up) + one("upperarm_" + q) * up
        m = grid(G, WW, True); m = m if (m.N[nu * 7:nu * 12] * (m.P[nu * 7:nu * 12] - nc)).sum() > 0 else flip(m); s.put(name, m.thick(.006 * k, back=True), mat, .72)
        if trim: v = np.repeat(np.linspace(0, 1, nv), nu); s.put(name + "_trim", m.clip(v - .93).push(.003 * k).thick(.004 * k), trim, .8)
        if tail:
            nu, nv = 7, 16; G = np.zeros((nv, nu, 3)); WW = np.zeros((nv, nu, len(s.nm))); K = s.tor.P
            for i in range(nv):
                v = i / (nv - 1); zz = s.nz - (.055 + tail * v) * k
                for j in range(nu): u = j / (nu - 1) * 2 - 1; xx = (.060 + .012 * v + u * (.028 + .010 * v)) * k; sel = (np.abs(K[:, 0] - xx) < .025) & (np.abs(K[:, 2] - zz) < .03) & (K[:, 1] < 0); yy = K[sel][:, 1].min() if sel.any() else -.12 * k; G[i, j] = (xx, yy - (.030 + .012 * (1 - v) ** 2) * k + .005 * math.sin(u * 7 + v * 3), zz - .02 * u * v * k); WW[i, j] = one("spine_03") * (1 - .5 * v) + one("spine_02") * .5 * v
            for _ in range(3): G[1:-1, :, 1] = .5 * G[1:-1, :, 1] + .25 * (G[:-2, :, 1] + G[2:, :, 1])
            p = grid(G, WW); p = p if p.N[:, 1].mean() < 0 else flip(p); s.put(name + "_tail", p.thick(.005 * k, back=True), mat)
        return m

    def cloak(s, mat, z1, half=.30, flare=.15, folds=13, depth=.014, tear=0., trim=None, orn=None, name="cloak", split=0.):
        """Hangs from the shoulders behind the arms."""
        k = s.k; one = s.one; nu, nv = 41, 34; G = np.zeros((nv, nu, 3)); WW = np.zeros((nv, nu, len(s.nm) + 4)); one = lambda n_: np.concatenate([s.one(n_), np.zeros(4)]); cb = lambda i_: np.eye(len(s.nm) + 4)[len(s.nm) + i_]; top = s.nz - .022 * k; ph = s.rng.uniform(0, 6); tr = [vnoise(np.array([[j * .3, ph, 0]]), 71)[0] * .6 + abs(vnoise(np.array([[j * .9, 3, ph]]), 72)[0]) * .7 for j in range(nu)]; bk = max(s.hull(math.pi, z) for z in np.linspace(s.pz - .05, s.shz, 9))
        for i in range(nv):
            v = i / (nv - 1); z = top + (z1 - top) * v
            for j in range(nu):
                u = j / (nu - 1) * 2 - 1; wd = (s.shx + .012 * k) * (1 + (half - .20) / .20 * .25) + flare * k * v ** .75; back = (.120 + .050 * ss(0, .2, v)) * k + (bk - .11 * k) * ss(.05, .3, v) + .04 * v * k - .085 * k * abs(u) ** 2.2 * (1 - .4 * v); fo = (math.sin(u * folds + ph + .8 * math.sin(v * 3)) * depth + math.sin(u * folds * 1.8 + 1.7) * depth * .4) * ss(.04, .5, v) * k
                G[i, j] = (u * wd, s.nc[1] - .012 * k + back + fo, z + (tear * tr[j] * ss(.5, 1, v) + .022 * (1 - u * u) * (1 - v) - .035 * abs(u) ** 2 * (1 - v)) * k); t = np.interp(v, [.02, .14, .375, .625, .875], [0, 1, 2, 3, 4]); pt = G[i, j]; aq = math.atan2(pt[0], -pt[1]); rq = math.hypot(pt[0], pt[1])
                for A_, Z_, Q_ in getattr(s, 'lay_', []):
                    if Z_[-1] - .05 < pt[2] < Z_[0] and np.abs(np.angle(np.exp(1j * (A_ - aq)))).min() < .15: need = np.interp(-pt[2], -Z_, Q_[:, np.argmin(np.abs(np.angle(np.exp(1j * (A_ - aq)))))]) + .022 * k; pt[1] += max(0, need - rq) * 1.1
                lgs = ss(-.5, .5, u); leg = (one("thigh_l") * lgs + one("thigh_r") * (1 - lgs)); stops = [one("spine_03"), cb(0), cb(1), cb(2), cb(3)]; q = min(3, int(t)); WW[i, j] = stops[q] * (1 - t + q) + stops[q + 1] * (t - q)
        mid = lambda v_: np.array([0, G[int(round(v_ * (nv - 1))), nu // 2, 1], top + (z1 - top) * v_]); s.bones = {f'cloak_{i_ + 1:02d}': (tuple(mid(i_ / 4)), tuple(mid((i_ + 1) / 4)), f'cloak_{i_:02d}' if i_ else 'spine_03') for i_ in range(4)}; s.nbones = 4
        p = grid(G, WW); p = p if p.N[:, 1].mean() > 0 else flip(p); o = p.thick(.004 * k, back=True); s.put(name, o, mat, 1.0, gridorn(o, orn[0], nu, nv, *orn[1:]) if orn else None)
        if trim: v = np.repeat(np.linspace(0, 1, nv), nu); u = np.abs(np.tile(np.linspace(-1, 1, nu), nv)); s.put(name + "_trim", p.clip(np.maximum(v - .965, (u - .93) * .5)).push(.003 * k).thick(.004 * k), trim, .8)
        return p

    def hood(s, mat, room=.030, deep=.055, inner="void", open_=(.070, .112), peak=.05):
        """Worn up: a loose cowl round the head with a dark inside."""
        k = s.k; f = lambda G, U, V: G
        def shape(P, u, v):
            c = s.hc; q = P - c; bk = np.clip(q[..., 1] / (.10 * k), 0, 1); hi = np.clip(q[..., 2] / (.10 * k), 0, 1); fr = np.clip(-q[..., 1] / (.10 * k), 0, 1); side = np.abs(q[..., 0]) / (.10 * k)
            P[..., 1] += (-deep * fr ** 2 * (.55 + .45 * hi) + peak * bk * hi) * k; P[..., 2] += (peak * .45 * bk * hi + .012 * fr * hi) * k
            fo = vnoise((P * [14, 14, 9] / k).reshape(-1, 3), 91 + s.seed).reshape(P.shape[:2]) * .008 + np.sin(q[..., 2] / k * 60 + side * 6 + 3 * np.sin(u * 3)) * .0030 * (1 - .6 * hi); d = q / np.maximum(np.linalg.norm(q, axis=-1, keepdims=True), 1e-6); return P + d * (fo * k)[..., None]
        g = s.headshell(room + .010, s.nz + .012 * k, 64, 30, shape, low=1.12); q = g.P - s.hc; e = np.sqrt((q[:, 0] / (open_[0] * k)) ** 2 + ((g.P[:, 2] - s.ez + .012 * k) / (open_[1] * k)) ** 2); g = g.clip(np.where(q[:, 1] < -.01, np.clip(e - 1, -1, 1), 1)); s.put("cowl", g.thick(.005 * k), mat, .8); s.put("cowl_in", flip(g.push(-.004 * k)), inner, .4); s.cowl = g; return s

    def headshell(s, room, zlo, nu=64, nv=34, shape=None, low=.90):
        """A smooth closed shape round the head: the start of every helmet and hood."""
        k = s.k; c = s.hc; ax, by = s.hr[0] + room * k, s.hr[1] + (room + .012) * k; top = s.top + room * k; zz = np.concatenate([np.linspace(zlo, s.ez + .03 * k, int(nv * .55), endpoint=False), s.ez + .03 * k + (top - s.ez - .03 * k) * np.sin(np.linspace(0, math.pi / 2, nv - int(nv * .55)))]); G = np.zeros((nv, nu, 3)); U = np.zeros((nv, nu)); WW = np.zeros((nv, nu, len(s.nm)))
        for i, z in enumerate(zz):
            up = max(0, (z - s.ez - .03 * k) / (top - s.ez - .03 * k)); r = max(.02, math.sqrt(max(0, 1 - up ** 2.2))); dn = ss(s.ez - .02 * k, zlo, z); r *= 1 + (low - 1) * dn; nk = ss(s.ez - .10 * k, zlo - .02, z) * .5
            for j in range(nu): a = TAU * j / nu; G[i, j] = (math.sin(a) * ax * r, c[1] - math.cos(a) * by * r, z); U[i, j] = a; WW[i, j] = s.one("head") * (1 - nk) + s.one("neck_01") * nk
        if shape: G = shape(G, U, zz)
        g = grid(G, WW, True); g.faces += [list(range((nv - 1) * nu, nv * nu))]; g = g if (g.N * (g.P - c)).sum() > 0 else flip(g); return g

    def hood_down(s, mat, size=1.0):
        k = s.k * size; nu, nv = 33, 18; pt = np.array([(.072, .062, .084), (.118, .072, .112), (.162, .046, .134), (.190, -.012, .140), (.192, -.078, .128), (.174, -.135, .100), (.146, -.176, .056), (.122, -.195, .012)]); tt = np.linspace(0, 1, len(pt)); ti = np.linspace(0, 1, nv); PR = np.stack([np.interp(ti, tt, pt[:, q]) for q in range(3)], 1) * k; PR[1:-1] = PR[1:-1] * .5 + (PR[:-2] + PR[2:]) * .25; G = np.zeros((nv, nu, 3)); WW = np.zeros((nv, nu, len(s.nm)))
        for i in range(nv):
            bk, up, wd = PR[i]; v = i / (nv - 1)
            for j in range(nu): u = j / (nu - 1) * 2 - 1; f1 = (math.sin(abs(u) * 9 - v * 8) * .0065 + vnoise(np.array([[u * 3, v * 4, 1.]]), 81)[0] * .008) * k; a_ = abs(u) ** 2.1; G[i, j] = s.nc + np.array([u * wd, bk * (1 - .90 * a_) + f1 * (1 - a_) - .02 * a_ * k, up + (.125 * ss(.15, .75, v) - .03 * (1 - v)) * a_ * k + f1 * .5]); WW[i, j] = s.one("spine_03") * (1 - .30 * (1 - v)) + s.one("neck_01") * .30 * (1 - v)
        g = grid(G, WW); g = g if g.N[nu * nv // 2 + nu // 2, 1] > 0 else flip(g); s.put("hood", g.thick(.006, back=True), mat, .8); return s

    # -- plate --------------------------------------------------------------------------------------------------------
    def plate_part(s, name, g, mat, rim=None, keep=.4, w=.0065, orn=None, back=True, lift=.0024):
        o = g.thick(.0042 * s.k, back=back); s.put(name, o, mat, keep, orn(o) if orn else None)
        if rim: s.put(name + "_rim", g.clip(w * s.k - g.rim_dist()).push(lift * s.k).thick(.003), rim, .6)
        return g

    def cuirass(s, mat, rim=None, gap=.016, low=.02, keel=.006, ribs=0, name="cuirass", orn=None, arm=.150):
        """Breast and back plate over the torso."""
        k = s.k; al = s.tor.smooth(8); y, x, z = al.P[:, 1], al.P[:, 0], al.P[:, 2]; g = al.push((gap + keel * np.exp(-(x / (.016 * k)) ** 2) * (y < 0) + (.004 * np.sin(z * TAU / (.045 * k)) if ribs else 0) + .010 * np.exp(-((z - s.shz + .10 * k) / (.07 * k)) ** 2) * (y < 0)) * k); X, Z = g.P[:, 0], g.P[:, 2]; f = np.minimum(Z - (s.waist + low * k - .03 * k * np.exp(-(X / (.06 * k)) ** 2)), s.nz - .045 * k - Z); f = np.minimum(f, arm * k * s.shx / (.165 * k) + .012 - np.abs(X) - .22 * np.maximum(0, Z - s.shz + .06 * k)); g = g.clip(f); return s.plate_part(name, g, mat, rim, .22, .008, orn, False)

    def faulds(s, mat, rim=None, n=4, z0=None, step=.040, gap=.026, a=math.pi, split=.12, flare=.05):
        """Overlapping hoops from the waist down, open a little at the sides of the legs."""
        k = s.k; z0 = s.waist + .02 * k if z0 is None else z0
        for i in range(n):
            for q, (a0, a1) in enumerate(((-math.pi / 2 + split, math.pi / 2 - split), (math.pi / 2 + split * .4, 3 * math.pi / 2 - split * .4))): s.skirt(f"fauld{i}{q}", mat, z0 - (step * (i + 1) + .016) * k, z0 - step * i * k, a0, a1, gap=gap + .005 * i, flare=.016, folds=1, depth=0, nu=19, nv=5, follow=.55 * i / n, trim=rim)
        return s

    def tassets(s, mat, rim=None, z1=None, half=.42, at=.52, orn=None, name="tasset", gap=.034):
        z1 = s.pz - .20 * s.k if z1 is None else z1
        for q, c in (("l", at), ("r", -at)): s.skirt(f"{name}_{q}", mat, z1, a0=c - half, a1=c + half, gap=gap, flare=.05, folds=1, depth=0, nu=15, nv=14, follow=1.0, trim=rim, orn=orn)
        return s

    def pauldron(s, q, mat, rim=None, size=1.0, lames=3, spike=0., gor=True, orn="plate", flare=0.):
        b, k = s.b, s.k * size; ax = b.el[q] - b.sh[q]; ax /= np.linalg.norm(ax); sg = 1 if q == "l" else -1; o = np.array([sg, 0, .55]); o -= ax * (o @ ax); o /= np.linalg.norm(o); f = np.cross(ax, o) * sg; C = b.sh[q]; kl = lambda u: math.exp(-((u - .5) / .055) ** 2)
        def lame(rx, rz, t0, t1, a0, a1, lift, W, nu, nv):
            G = np.zeros((nv, nu, 3))
            for i in range(nv):
                v = i / (nv - 1); t = t0 + (t1 - t0) * v
                for j in range(nu): u = j / (nu - 1); a = a0 + (a1 - a0) * u; r = lift(v, u); G[i, j] = C + ax * (t + .016 * v * math.sin(math.pi * u)) * k + (o * math.cos(a) * rx + f * math.sin(a) * rz) * r * k
            g = grid(G, np.repeat(W[None], nu * nv, 0).reshape(nv, nu, -1)); return g if (g.N * (g.P - C)).sum() > 0 else flip(g)
        mixw = lambda c: s.mix({"clavicle_" + q: c, "upperarm_" + q: 1 - c}); cap = lambda v, u: (.30 + .84 * math.sin(min(1, v * 1.02) * math.pi / 2) ** .60) * (1 + .055 * kl(u) * v + (.05 + flare) * max(0, v - .82) / .18)
        pl = [(lame(.108, .116, -.125, .052, -1.75, 1.75, cap, mixw(.55), 31, 12), 31, 12)]
        for i in range(lames): pl.append((lame(.104 - .005 * i, .112 - .006 * i, .032 + .040 * i, .090 + .040 * i, -1.5 + .12 * i, 1.5 - .12 * i, lambda v, u: (.97 + (.13 + flare) * v) * (1 + .035 * kl(u)), mixw((.32, .12, 0, 0, 0)[i]), 25, 6), 25, 6))
        for i, (g, nu, nv) in enumerate(pl): g = g.push(.004 * k); s.plate_part(f"pauldron_{q}{i}", g, mat, rim, .7, .0075, (lambda o_, nu=nu, nv=nv: gridorn(o_, orn, nu, nv, .14, .86, .10, .92)) if i == 0 and orn else None)
        if spike:
            for i in range(3): a = (-.5, 0, .5)[i]; d = o * math.cos(a) + f * math.sin(a) - ax * .35; d /= np.linalg.norm(d); p0 = C + (o * math.cos(a) + f * math.sin(a)) * .112 * k - ax * .02 * k; s.put(f"spike_{q}{i}", lathe(p0, d, [(-.02 * k, .020 * k), (.0, .020 * k), (spike * .4 * k, .011 * k), (spike * k, .001)], mixw(.55), 8), rim or mat)
        return s

    def vambrace(s, q, mat, rim=None, lo=1.18, hi=1.92, orn="bracer", full=False, wing=0.):
        b, k = s.b, s.k; i = 3 + (q == "r"); sg = 1 if q == "l" else -1; t = b.clip(b.arm[q] - .5); t = t.clip(t.X[:, i] - lo); t = t.clip(hi - t.X[:, i]); g = t.smooth(12).keep_out(s.ref(t), .017 * k).smooth(8); rd = np.array([sg * .6, -.15, .75]); A = lambda S_: b.around(b.el[q], b.wr[q], S_.P, rd); a = g.X[:, i]; g = g.push((.004 * np.exp(-(A(g) / .11) ** 2) + .008 * ss(lo + .16, lo, a) + .007 * ss(hi - .12, hi, a)) * k)
        if not full: g = g.clip(1.30 - np.abs(A(g)))
        def on(o): x_, y_ = OUV(orn, .5 + A(o) / 2.6, 1 - (o.X[:, i] - lo) / (hi - lo)); return np.stack([x_, y_], 1)
        s.plate_part(f"vambrace_{q}", g, mat, rim, .45, .007, on if orn else None); return s

    def greave(s, q, mat, rim=None, orn="greave", knee=True, spike=0.):
        b, k = s.b, s.k; sg = 1 if q == "l" else -1; t = b.clip(np.where(b.leg[q] > .5, np.minimum(s.kz - .055 * k - b.P[:, 2], b.P[:, 2] - s.az - .055 * k), -1.)); g = t.taut(s.ref(t), .024 * k, 4, 7).smooth(6); rf = np.array([sg * .12, -1., 0]); A = lambda S_: b.around(b.an[q], b.kn[q], S_.P, rf); g = g.clip(1.15 - np.abs(A(g))); g = g.push(.006 * k * np.exp(-(A(g) / .12) ** 2)); zlo, zhi = s.az + .055 * k, s.kz - .055 * k
        def on(o): x_, y_ = OUV(orn, .5 + A(o) / 2.3, (o.P[:, 2] - zlo) / (zhi - zlo)); return np.stack([x_, y_], 1)
        s.plate_part(f"greave_{q}", g, mat, rim, .4, .007, on if orn else None)
        if knee:
            kn = np.array([b.kn[q][0], b.kn[q][1], s.kz])
            for j, (dz, hh, rr, wk, half) in enumerate(((.012, .068, .086, {"thigh_" + q: .42, "calf_" + q: .58}, 1.15), (.078, .042, .088, {"thigh_" + q: .85, "calf_" + q: .15}, 1.0))):
                G = np.zeros((9, 15, 3))
                for r in range(9):
                    for c in range(15): v = r / 8 * 2 - 1; a = (c / 14 * 2 - 1) * half * (1 - .26 * v * v); rd = rr - (.018 if j == 0 else .006) * v * v + .012 * math.exp(-(a / .2) ** 2) * (1 - .6 * v * v); G[r, c] = kn + np.array([math.sin(a) * rd * .92, -math.cos(a) * rd - .004, v * hh + dz]) * k
                g = grid(G, np.repeat(s.mix(wk)[None], 135, 0).reshape(9, 15, -1)); g = g if (g.N * (g.P - kn)).sum() > 0 else flip(g); s.plate_part(f"knee_{q}{j}", g, mat, rim, .8)
            if spike: s.put(f"kneespike_{q}", lathe(kn + np.array([0, -.09, .02]) * k, (0, -1, .35), [(0, .018 * k), (.4 * spike * k, .010 * k), (spike * k, .001)], s.mix({"thigh_" + q: .42, "calf_" + q: .58}), 8), rim or mat)
        return s

    def helm(s, mat, rim=None, kind="sallet", crest=None, void="void", glow=None, room=.017):
        """sallet: long tail and slit; great: flat face with cross and breaths; barbute: open T; crown: antique mask with halo mount."""
        b, k = s.b, s.k; c = s.hc
        if kind == "mask": hw = b.head + b.neck * (b.P[:, 2] > s.nz + .035 * k); t = b.clip(np.where(hw > .5, b.P[:, 2] - (s.nz + .03 * k), -1)); t = t.smooth(30, .5); g = t.push((room + .012) * k).smooth(8)
        else: g = s.headshell(room + .010, s.nz + .030 * k, 88, 52, None, .84 if kind == "great" else .97 if kind == "tower" else .92)
        q = g.P - c; fr = np.clip(-q[:, 1] / (.09 * k), 0, 1); mid = np.exp(-(q[:, 0] / (.012 * k)) ** 2) * (kind != "mask"); g = g.push((.008 * mid * (q[:, 1] < .05)) * k); P2 = g.P.copy()
        if kind == "mask" and getattr(s, "calm", False):      # a carved face: the wearer's own nose is planed off and a thin straight one cut in its place
            zz = (g.P[:, 2] - s.ez) / k; xx = g.P[:, 0] / k; fl = g.smooth(90, .5).P; w = np.exp(-(np.abs(xx) / .034) ** 4) * ss(-.075, -.060, zz) * (1 - ss(.012, .030, zz)) * (g.P[:, 1] < c[1]); P2 = P2 + (fl - P2) * w[:, None]
            P2[:, 1] -= (.006 + .013 * ss(.004, -.040, zz)) * k * np.exp(-(xx / .0075) ** 2) * ss(-.050, -.040, zz) * (1 - ss(-.002, .016, zz)) * w; P2[:, 1] -= .004 * k * np.exp(-(xx / .016) ** 2 - ((zz + .062) / .005) ** 2)
        if kind in ("sallet", "great"): P2[:, 1] -= .014 * k * fr * ss(.10, -.10, q[:, 2] / k) + .020 * k * fr * mid * np.exp(-((g.P[:, 2] - s.ez + .045 * k) / (.06 * k)) ** 2)
        if kind == "hound":        # a long pointed visor under a skull drawn up and back
            e_ = np.exp(-(q[:, 0] / (.050 * k)) ** 2 - ((g.P[:, 2] - s.ez + .048 * k) / (.052 * k)) ** 2) * (q[:, 1] < 0); P2[:, 1] -= .098 * k * e_ ** 1.25; P2[:, 2] -= .016 * k * e_; hi = ss(.02, .15, q[:, 2] / k); P2[:, 2] += .070 * k * hi ** 2; P2[:, 1] += .045 * k * hi ** 2
        if kind == "tower":        # flat-topped, straight-sided, taller than a head needs
            a_ = np.arctan2(q[:, 0], -q[:, 1]); lo_ = ss(-.10, .02, q[:, 2] / k); R_ = np.stack([np.sin(a_) * (s.hr[0] + .026 * k), -np.cos(a_) * (s.hr[1] + .030 * k)], 1); rr = np.linalg.norm(q[:, :2], axis=1); R0 = np.linalg.norm(R_, axis=1); top_ = ss(.09, .125, q[:, 2] / k); f_ = np.where(rr > R0 * .55, R0 / np.maximum(rr, 1e-6), 1.) * lo_ + (1 - lo_); f_ = f_ * (1 - top_) + top_; P2[:, :2] = c[:2] + q[:, :2] * f_[:, None]; P2[:, 1] -= .016 * k * fr * mid; P2[:, 2] += .040 * k * ss(.0, .11, q[:, 2] / k)
        if kind == "sallet": P2[:, 1] += .055 * k * np.clip(q[:, 1] / (.08 * k), 0, 1) * ss(.0, -.12, q[:, 2] / k)
        g = Shell(P2, g.W, g.faces, g.B, g.X).smooth(2); s.put("helm_in", flip(g.push(-.011 * k)) if kind != "mask" else s.headshell(-.020, s.ez - .085 * k, 28, 16), void, .6); X, Y, Z = g.P.T; front = Y < c[1] - .02 * k; ez = s.ez + .004 * k; slit = np.maximum(np.abs(Z - ez + .10 * np.abs(X) * 0) / (.0075 * k), (np.abs(X)) / (.068 * k))
        if kind == "barbute": T_ = np.minimum(slit * .62, np.maximum(np.abs(X) / (.016 * k + np.clip(ez - Z, 0, 1) * .10), (Z - ez) / (.004 * k) + 1)); f = np.where(front, T_ - 1, 1)
        elif kind == "mask": f = np.where(front, np.sqrt(((np.abs(X) - .031 * k) / (.017 * k)) ** 2 + ((Z - ez + .1 * (np.abs(X) - .031 * k)) / (.0055 * k)) ** 2) - 1, 1)
        else: f = np.where(front, slit - 1, 1)
        f = np.clip(f, -1, 1); g = g.clip(f); s.helmet = g; s.plate_part("helm", g, mat, rim, .34 if kind == "mask" else .9, .006, None, False)
        if kind in ("sallet", "great", "tower"):
            for i in range(5):
                for sg in (-1, 1): p, n, w = s.near(g, np.array([sg * (.022 + .011 * (i % 3)) * k, c[1] - .3, ez - (.045 + .016 * i) * k])); s.put(f"breath{i}{sg}", dome(p + n * .0008, np.array([1., 0, 0]), np.cross(n, [1., 0, 0]), n, .0036 * k, .0004, w, 8, 1), void)
        if rim:
            z_ = ez + .020 * k; r = g.clip(.006 * k - np.abs(Z_ := g.P[:, 2] - z_)); s.put("helm_band", r.push(.003 * k).thick(.003), rim, .6); r = g.clip(np.where((g.P[:, 2] > z_), .0065 * k - np.abs(g.P[:, 0]), -1)); s.put("helm_comb", r.push(.006 * k).thick(.004), rim, .6)
        if glow:
            for sg in (-1, 1): p = np.array([sg * .031 * k, c[1] - s.hr[1] - ((room + .020) * k if kind != "mask" else -.008 * k), ez]); s.put(f"eyeglow{sg}", lathe(p, (0, -1, 0), [(-.004 * k, .002), (0, .0085 * k), (.004 * k, .002)], s.one("head"), 10, warp=lambda a, i: .55 + .45 * abs(math.cos(a))), glow)
        return s

    def horns(s, mat, pts, rad, name="horn", bone="head", seg=9):
        for sg in (-1, 1): s.put(f"{name}{sg}", tube(spline(np.array(pts) * [sg, 1, 1] * s.k + s.hc), np.interp(np.linspace(0, 1, 16), np.linspace(0, 1, len(rad)), rad) * s.k, s.one(bone), seg), mat)
        return s

    def halo(s, mat, r=.24, y=.10, z=.06, spikes=0, w=.010, broken=0., bone="head"):
        c = s.hc + np.array([0, y, z]) * s.k; n = 48; a = np.linspace(broken / 2, TAU - broken / 2, n) + math.pi / 2; R = r * s.k; cs = [c + np.array([math.cos(q) * R, 0, math.sin(q) * R]) for q in a]; s.put("halo", tube(cs, w * s.k, s.one(bone), 8, .6, up=(0, 1, 0)), mat)
        for i in range(spikes):
            q = TAU * i / spikes + math.pi / 2; d = np.array([math.cos(q), 0, math.sin(q)])
            if broken and abs(np.angle(np.exp(1j * (q - math.pi / 2)))) < broken / 2: continue
            L = (.09 if i % 2 else .15) * s.k * r / .24; s.put(f"ray{i}", lathe(c + d * R, d, [(-.01, .003), (0, .009 * s.k), (L, .001)], s.one(bone), 5), mat)
        return s

    # -- things carried --------------------------------------------------------------------------------------------------
    def shaft(s, mat, up, down, r=.013, q="r", bend=0., name="shaft"):
        c, a, n, f = s.grip[q]; k = s.k; t = np.linspace(-down, up, 18); s.put(name, tube([c + a * x + n * bend * math.sin((x + down) * 5) for x in t], r * k * np.where(np.abs(t) < .06, 1.15, 1.0), s.one("hand_" + q), 9), mat); s.tip = c + a * up; s.butt = c - a * down; return c, a, n, f

    def sword(s, steel, guard, grip, L=.86, w=.024, q="r", hilt=.16, cross=.10, pommel=.020, curve=0., tip=.14, wave=0., glow=None):
        c, a, n, f = s.grip[q]; W = s.one("hand_" + q); s.put("sgrip", tube([c + a * x for x in np.linspace(-hilt * .55, hilt * .45, 7)], .014, W, 10, .8), grip); g0 = c + a * hilt * .45; s.put("sblade", blade(g0, a, f, L, w, .0055, W, tip, wave, 18, curve), steel); s.put("sfuller", blade(g0 + a * .02, a, f, L * .62, w * .22, .0068, W, .3), glow or guard); s.put("sguard", tube([g0 + f * x + a * (.30 * abs(x) ** 1.5) for x in np.linspace(-cross, cross, 9)], np.interp(np.abs(np.linspace(-1, 1, 9)), [0, 1], [.012, .008]), W, 8), guard); s.put("spommel", lathe(c - a * hilt * .55, -a, [(-.012, .008), (0, pommel), (.02, pommel), (.034, .006)], W, 12), guard); s.tip = g0 + a * L; return s

    def shield(s, mat, rim, boss, rx=.27, rz=.38, q="l", orn="star", pt=.0):
        b, k = s.b, s.k; o = np.array([1. if q == "l" else -1., -.55, .0]); ax = b.wr[q] - b.el[q]; ax /= np.linalg.norm(ax); o -= ax * (o @ ax); o /= np.linalg.norm(o); y = -ax; x = np.cross(y, o); c = (b.el[q] * .45 + b.wr[q] * .55) + o * .085 * k; nr, na = 9, 28; G = np.zeros((nr, na, 3)); W = s.one("lowerarm_" + q); ov = []
        for i in range(nr):
            for j in range(na): v = (i / (nr - 1)) ** .8; a = TAU * j / na; dn = max(0, -math.sin(a)); X_, Y_ = math.cos(a) * rx * v * (1 - .35 * pt * dn), math.sin(a) * rz * v * (1 + .25 * pt * dn ** 4); G[i, j] = c + (x * X_ + y * Y_) * k + o * (.055 * (1 - v * v) * k); ov.append((X_ / rx * .5 + .5, Y_ / rz * .5 + .5))
        g = grid(G, np.repeat(W[None], nr * na, 0).reshape(nr, na, -1), True); g.faces = [fc for fc in g.faces]; g = g if (g.N @ o).mean() > 0 else flip(g); t = g.thick(.010 * k, back=True); u = np.array(ov); a_, b_ = OUV(orn, (u[:, 0] - .14) / .72, (u[:, 1] - .2) / .6); on = np.zeros((len(t.P), 2)); on[:len(u)] = np.stack([a_, b_], 1); s.put("shield", t, mat, 1.0, on); v = np.repeat(np.linspace(0, 1, nr), na); s.put("shield_rim", g.clip(v - .90).push(.005 * k).thick(.014 * k), rim); s.put("shield_boss", dome(c + o * .053 * k, x, y, o, .060 * k, .034 * k, W, 18, 5), boss); s.put("shield_strap", tube([c - o * .002 + x * u_ * .06 * k - o * .07 * k * (1 - u_ * u_) for u_ in np.linspace(-1, 1, 7)], .010 * k, W, 6), boss); return s

    def satchel(s, mat, strap, flap=None, side=-1):
        """A bag at the hip on a strap across the chest."""
        k = s.k; sm = s.tor.smooth(4).push(.012 * k); a0, a1 = np.array([-side * .105 * k, 0, s.shz + .06 * k]), np.array([side * .17 * k, 0, s.waist]); d = a1 - a0; nn = np.array([d[2], 0, -d[0]]); nn /= np.linalg.norm(nn); g = sm.clip(np.minimum(.013 * k - np.abs((sm.P - a0) @ nn), np.hypot(sm.P[:, 0], sm.P[:, 1] - s.ny) - .066 * k)).push(.003 * k); s.put("bag_strap", g.thick(.005 * k), strap, .5); a = side * 1.45; r = s.hull(a, s.pz) + .055 * k; o = np.array([math.sin(a), -math.cos(a), 0]); t = np.cross([0, 0, 1.], o); c = o * (r + .02 * k) + np.array([0, 0, s.pz - .03 * k]); W = s.mix({"pelvis": .8, "thigh_l" if side > 0 else "thigh_r": .2}); z = np.array([0, 0, 1.])
        s.put("bag", box(c, t, z, o, .095 * k, .078 * k, .036 * k, W, .30), mat); s.put("bag_flap", box(c + z * .030 * k + o * .008 * k, t, z, o, .099 * k, .056 * k, .036 * k, W, .25), flap or mat); s.put("bag_stud", dome(c - z * .012 * k + o * .044 * k, t, z, o, .010 * k, .006 * k, W, 10, 3), "bronze"); return s

    def pack(s, mat, strap, roll=None):
        k = s.k; bk = s.hull(math.pi, s.shz - .12 * k); W = s.mix({"spine_03": .6, "spine_02": .4}); x, z, o = np.array([1., 0, 0]), np.array([0, 0, 1.]), np.array([0, 1., 0]); c = np.array([0, bk + .085 * k, s.shz - .17 * k]); s.put("pack", box(c, x, z, o, .145 * k, .175 * k, .070 * k, W, .32), mat); s.put("pack_flap", box(c + z * .12 * k + o * .012 * k, x, z, o, .150 * k, .075 * k, .072 * k, W, .4), strap)
        if roll: s.put("roll", lathe(c + z * .215 * k - x * .20 * k, x, [(0, .02), (.004, .052 * k), (.396 * k, .052 * k), (.40 * k, .02)], W, 16, warp=lambda a, i: 1 + .05 * math.sin(a * 5)), roll); [s.put(f"roll_tie{q}", lathe(c + z * .215 * k + x * (q * .12 - .012) * k, x, [(0, .054 * k), (.002, .058 * k), (.022 * k, .058 * k), (.024 * k, .054 * k)], W, 16), strap) for q in (-1, 1)]
        for q in (-1, 1): t = s.tor.push(.010 * k); g = t.clip(np.minimum(.015 * k - np.abs(t.P[:, 0] - q * .092 * k), t.P[:, 2] - (s.shz - .22 * k))); s.put(f"pack_strap{q}", g.push(.002).thick(.005 * k), strap, .5)
        return s
