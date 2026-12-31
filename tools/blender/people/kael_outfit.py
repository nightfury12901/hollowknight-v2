"""Kael's outfit, to his reference sheet: split leather coat, crossed harness, layered blackened steel with bronze inlay,
embroidered tabard, tall plated boots, hooded mantle and the torn cloak with the mark of the Seven.
ORN[name] holds the ornament-sheet uv of every vertex of a decorated part."""
from garments import *
from kael_body import kael
from ornament import uv as OUV
import math

rng = np.random.default_rng(7)


def ring_mesh(centers, ups, sides, prof, W, closed=True):
    """Sweeps a closed profile [(side, up)] along a path."""
    n, m = len(centers), len(prof); P = np.array([[c + s * a + u * b for a, b in prof] for c, u, s in zip(centers, ups, sides)]).reshape(-1, 3)
    F = []
    for i in range(n if closed else n - 1):
        for j in range(m):
            a, b = i * m + j, i * m + (j + 1) % m; c, d = ((i + 1) % n) * m + (j + 1) % m, ((i + 1) % n) * m + j; F.append([a, d, c, b])
    if not closed: F += [list(range(m)), list(range((n - 1) * m, n * m))[::-1]]
    return Shell(P, np.repeat(W, m, 0), F)


def grid(P, W, closed_u=False):
    """P: rows x cols x 3."""
    r, c = P.shape[:2]; F = []
    for i in range(r - 1):
        for j in range(c if closed_u else c - 1): F.append([i * c + j, i * c + (j + 1) % c, (i + 1) * c + (j + 1) % c, (i + 1) * c + j])
    return Shell(P.reshape(-1, 3), W.reshape(-1, W.shape[-1]), F)


def flip(s): return Shell(s.P, s.W, [f[::-1] for f in s.faces], s.B, s.X)


def dome(c, x, y, z, r, h, W, seg=14, rings=4, prof=None):
    """A stud or boss: base in the plane x,y, bulging toward z."""
    P = []; 
    for i in range(rings + 1):
        a = i / rings * math.pi / 2
        for j in range(seg): b = j / seg * 2 * math.pi; P.append(c + (x * math.cos(b) + y * math.sin(b)) * r * math.cos(a) + z * h * math.sin(a))
    P = np.array(P); F = [[i * seg + j, i * seg + (j + 1) % seg, (i + 1) * seg + (j + 1) % seg, (i + 1) * seg + j] for i in range(rings) for j in range(seg)]
    return Shell(P, np.repeat(W[None], len(P), 0), F)


def box(c, x, y, z, sx, sy, sz, W, bev=0.25):
    """Bevelled box."""
    pr = [(-1 + bev, -1), (1 - bev, -1), (1, -1 + bev), (1, 1 - bev), (1 - bev, 1), (-1 + bev, 1), (-1, 1 - bev), (-1, -1 + bev)]
    P = []; k = bev * min(sx, sy)
    for lz, inset in ((-sz, 0), (sz - min(k, sz * .8), 0), (sz, k)):
        for a, b in pr: P.append(c + x * a * (sx - inset) + y * b * (sy - inset) + z * lz)
    F = [[i * 8 + j, i * 8 + (j + 1) % 8, (i + 1) * 8 + (j + 1) % 8, (i + 1) * 8 + j] for i in range(2) for j in range(8)] + [list(range(16, 24)), list(range(7, -1, -1))]
    return Shell(np.array(P), np.repeat(W[None], 24, 0), F)


def buckle(c, n, u, w, h, W, t=0.0035):
    """Rectangular frame with a tongue. n: outward, u: along the strap."""
    u = u - n * (u @ n); u /= np.linalg.norm(u); v = np.cross(n, u); out = []
    for s in (-1, 1): out += [box(c + u * s * w, v, u, n, h, t, t, W), box(c + v * s * h, u, v, n, w, t, t, W)]
    out.append(box(c + n * t, u, v, n, w, t * .7, t * .8, W)); return join(out)


def star7(c, n, up, r, W, t=0.004):
    """The Order's mark: seven blades round a ring."""
    x = np.cross(up, n); x /= np.linalg.norm(x); y = np.cross(n, x); out = []
    for k in range(7):
        a = 2 * math.pi * k / 7; d = y * math.cos(a) + x * math.sin(a); s = np.cross(n, d)
        L = r * (1.0 if k else 1.22); w = r * 0.12
        P = [c + d * r * .3 - s * w * .8, c + d * r * .3 + s * w * .8, c + d * L * .62 + s * w, c + d * L, c + d * L * .62 - s * w, c + d * r * .3 + n * t, c + d * L * .62 + n * t * 1.3]
        out.append(Shell(np.array(P), np.repeat(W[None], 7, 0), [[0, 5, 1], [1, 5, 6, 2], [2, 6, 3], [3, 6, 4], [4, 6, 5, 0]]))
    ang = np.linspace(0, 2 * math.pi, 28, endpoint=False); cs = [c + (x * math.cos(a) + y * math.sin(a)) * r * .42 for a in ang]; sd = [x * math.cos(a) + y * math.sin(a) for a in ang]
    pr = [(r * .07 * math.cos(b), t * .9 * math.sin(b)) for b in np.linspace(0, 2 * math.pi, 6, endpoint=False)]
    out.append(flip(ring_mesh(cs, [n] * 28, sd, pr, np.repeat(W[None], 28, 0)))); return join(out)


def crown(c, n, up, r, W, t=.003):
    """The hollow crown, one tine broken off: what he carries."""
    x = np.cross(up, n); x /= np.linalg.norm(x); y = np.cross(n, x); out = []; Q = lambda a, b: c + x * a * r + y * b * r
    out.append(box(Q(0, -.52), x, y, n, r * .78, r * .13, t, W, .3))
    for a, top, w in ((-.68, .62, .17), (-.34, .40, .15), (0, .92, .19), (.34, .02, .15), (.68, .62, .17)):
        P = [Q(a - w, -.36), Q(a + w, -.36), Q(a * 1.10 + (.04 if top > .1 else w * .8), top), Q(a * 1.10 - (.04 if top > .1 else w), top - (0 if top > .1 else .16)), Q(a, -.1) + n * t * 1.6]
        out.append(Shell(np.array(P), np.repeat(W[None], 5, 0), [[0, 1, 4], [1, 2, 4], [2, 3, 4], [3, 0, 4]]))
    return join(out)


ORN = {}


def gridorn(s, cell, nu, nv, u0=0., u1=1., v0=0., v1=1., swap=False):
    """Ornament over a grid-made plate: u along columns, v down the rows; the back face is left plain."""
    u = np.tile(np.linspace(0, 1, nu), nv); v = np.repeat(np.linspace(1, 0, nv), nu); a, b = (v, u) if swap else (u, v)
    a, b = (a - u0) / (u1 - u0), (b - v0) / (v1 - v0); ins = (a > -.001) & (a < 1.001) & (b > -.001) & (b < 1.001); x, y = OUV(cell, a, b); o = np.stack([x, y], 1); r = np.zeros((len(s.P), 2)); r[:len(o)] = o; return r


def capeorn(u, v):
    """The mark of the Seven high on the cloak, below the hood, and a worked border at both edges."""
    a, b = OUV("crest", (np.asarray(u) - .20) / .60, (np.asarray(v) - .40) / .46); return np.stack([a, b], 1)


def build():
    ORN.clear()
    h = kael(); b = Body(h); N0 = b.N.copy(); P = b.P; x, y, z = P.T; nm = b.names; I = {n: i for i, n in enumerate(nm)}
    out = {}      # name -> (Shell, material)
    one = lambda n: np.eye(len(nm))[I[n]]
    mix = lambda d: sum(one(k) * v for k, v in d.items())
    b.X = np.concatenate([N0, np.stack([b.along_arm("l"), b.along_arm("r"), b.arm["l"], b.arm["r"], b.leg["l"], b.leg["r"], b.head + b.neck], 1)], 1)
    # carried along through every cut: body normal 0:3, arm t 3:5, arm weight 5:7, leg weight 7:9, head 9
    shz = b.sh["l"][2]; pz = b.J("pelvis")[2]; kz = b.kn["l"][2]; az = b.an["l"][2]; nz = b.J("neck")[2]
    print("LEVELS shoulder %.3f pelvis %.3f knee %.3f ankle %.3f neck %.3f" % (shz, pz, kz, az, nz))
    nrm = lambda s: s.X[:, :3] / np.maximum(np.linalg.norm(s.X[:, :3], axis=1, keepdims=True), 1e-9)
    X, Y, Z = lambda s: s.P[:, 0], lambda s: s.P[:, 1], lambda s: s.P[:, 2]
    bx, by, bz = lambda s: s.B[:, 0], lambda s: s.B[:, 1], lambda s: s.B[:, 2]
    collar = lambda s, up: up + 0.42 * (by(s) - 0.0) - bz(s)      # neck openings dip in front
    waist = pz + 0.075

    # -- trousers: wool, gathered at the knee and the boot --------------------------------------------------
    t = b.clip(np.where(b.arm["l"] + b.arm["r"] > .5, -1, waist + 0.012 - z))
    t = t.clip(bz(t) - (kz - .135)); ref = nrm(t)
    s = t.smooth(14, .5); s = s.keep_out(ref, 0.007)
    zb = bz(s); kd = np.exp(-((zb - kz) / 0.09) ** 2); bd = np.exp(-((zb - (kz - .055)) / .035) ** 2); cr = np.exp(-((zb - (pz - .1)) / .08) ** 2)
    q = s.P.copy(); f1 = vnoise(q * [16, 16, 34] + np.stack([vnoise(q * 9, 3)] * 3, 1) * 1.3, 1); f2 = vnoise(q * [30, 30, 60], 2)
    s = s.push(0.004 + 0.010 * bd + (0.0045 + .008 * kd * (by(s) > 0) + .007 * bd + .004 * cr) * f1 + .002 * f2); s = s.keep_out(ref, 0.005)
    out["trousers"] = (s, "wool")

    # -- undershirt: sleeves show -----------------------------------------------------------------------------
    arms = {}
    for q, sg in (("l", 1), ("r", -1)):
        i = 3 + (q == "r"); t = b.clip(b.arm[q] - 0.12); t = t.clip(1.9 - t.X[:, i]); ref = nrm(t); s = t.smooth(5).keep_out(ref, .006); a = s.X[:, i]
        el = np.exp(-((a - 1.0) / .2) ** 2); c = s.P.copy(); f = vnoise(c * 30 + np.stack([vnoise(c * 11, 5)] * 3, 1) * 1.5, 6 + i); axis = b.wr[q] - b.sh[q]; axis /= np.linalg.norm(axis)
        w = np.sin((c @ axis) * 95 + 3 * vnoise(c * 14, 8 + i)) * .5 + f * .7
        s = s.push(.005 + .007 * ss(.35, 1.0, a) * (1 - ss(1.15, 1.35, a)) + (.0025 + .0045 * el) * w).keep_out(ref, .005); arms[q] = s; out["sleeve_" + q] = (s, "linen")

    # -- the coat: fitted leather body with a standing collar ------------------------------------------------
    lim = lambda zz: 0.212 + 0.10 * np.clip(zz - shz, -.2, .1)
    t = b.clip(np.minimum(lim(z) - np.abs(x), z - (waist - .02))); t = t.clip(np.maximum(collar(t, nz + .005), -1)); t.B = t.smooth(16).P; t.P = t.B.copy(); ref = t.normals()
    s = t.taut(ref, .016, mask=1 - ss(nz - .07, nz - .02, bz(t)))
    c = s.P.copy(); fold = vnoise(c * [14, 14, 26], 21) * .5 + vnoise(c * [26, 26, 44], 22) * .3; wst = np.exp(-((bz(s) - (waist + .06)) / .06) ** 2)
    s = s.push(.004 + fold * (.002 + .004 * wst)); coat = s
    out["coat"] = (s.thick(.006), "leather")
    front = lambda s: -s.P[:, 1]
    # overlapping front edge: a second layer closing left of the middle, with a stitched border
    lap = lambda s: 0.045 + 0.10 * ss(1.18, 1.48, Z(s)) - X(s)
    fr = coat.clip(np.where(front(coat) > -.02, lap(coat), -1)); fr = fr.clip(front(fr) + .015)
    out["coat_lap"] = (fr.push(.0065).thick(.006), "leather")
    edge = lambda s, f, w: s.clip(f).clip(w - lap(s.clip(f))) 
    tr = fr.clip(.016 - lap(fr)); out["coat_trim"] = (tr.clip(nz - .06 - Z(tr)).push(.0098).thick(.004), "leather_tan")
    # borders at the armholes, collar and hem
    for nme, f in (("arm_l", .013 - coat.rim_dist(lambda p: (p[:, 0] > .12) & (p[:, 2] > waist + .1)) - 9 * (X(coat) < .165)), ("arm_r", .013 - coat.rim_dist(lambda p: (p[:, 0] < -.12) & (p[:, 2] > waist + .1)) - 9 * (X(coat) > -.165)), ("collar", .012 - coat.rim_dist(lambda p: (np.abs(p[:, 0]) < .1) & (p[:, 2] > waist + .3)))):
        r = coat.clip(f); out["trim_" + nme] = (r.push(.0045).thick(.005), "leather_tan")

    # layered cuirass over the coat: a breast piece cut to a point, two waist bands under it, all edged
    nzf = lambda s: s.X[:, 1]; al = coat.smooth(5)
    for nme, lo_, hi_, up_, dip in (("low", waist + .055, waist + .135, .0125, .030), ("mid", waist + .105, waist + .190, .0165, .034), ("breast", waist + .158, nz - .075, .0205, .050)):
        zl = lo_ - dip * np.exp(-(X(al) / .055) ** 2) + dip * .3; up_ = up_ * (1 - .45 * ss(.0, .05, Y(al))); g = al.push(up_ if nme != "breast" else up_ + .003 * np.exp(-(X(al) / .018) ** 2)); f_ = np.minimum(Z(al) - zl, hi_ - Z(al))
        if nme == "breast": f_ = np.minimum(f_, .150 - np.abs(X(al)) - .22 * np.maximum(0, Z(al) - (shz - .06)))
        g = g.clip(f_); out["cuirass_" + nme] = (g.thick(.005), "leather_dark" if nme != "breast" else "leather_black"); e = g.clip(.0075 - g.rim_dist()); out["cuirass_rim_" + nme] = (e.push(.0025).thick(.003), "leather_tan" if nme != "breast" else "wornsteel")
    # -- skirts: four panels hanging from the belt, split for the legs --------------------------------------
    bz0, bz1 = waist + .004, pz - .385
    tors = coat; ph = np.arctan2(tors.P[:, 0], -tors.P[:, 1])     # 0 = front, + = his left
    def radius(a, zz):
        sel = np.abs(tors.P[:, 2] - (waist + .012)) < .02; d = np.abs(np.angle(np.exp(1j * (ph[sel] - a)))); k = np.argsort(d)[:6]; return np.linalg.norm(tors.P[sel][k][:, :2], axis=1).mean()
    trs = out["trousers"][0]
    for nme, a0, a1, drop in (("front_l", .16, 1.30, 0), ("front_r", -1.30, -.10, .0), ("back_l", 1.22, 3.10, .10), ("back_r", -3.10, -1.22, .10)):
        nu, nv = 22, 20; G = np.zeros((nv, nu, 3)); WW = np.zeros((nv, nu, len(nm))); mid = (a0 + a1) / 2
        for j in range(nu):
            a_ = a0 + (a1 - a0) * j / (nu - 1); r0 = radius(a_, waist)
            for i in range(nv):
                v = i / (nv - 1); zz = bz0 + (bz1 - drop - bz0) * v; cor = ((a_ - mid) / (a1 - a0) * 2) ** 4; zz += .03 * cor * v
                ju = j / (nu - 1); a = a_ + (.42 * v ** 1.3 * ((1 - ju) if nme == 'front_l' else -ju) if 'front' in nme else 0)
                flare = r0 + .012 + .070 * v ** .8 + .012 * v * math.sin(a * 9 + 1.3) + .010 * v * vnoise(np.array([[a * 3, v * 2, mid]]), 31)[0]
                G[i, j] = (math.sin(a) * flare * (1 - .05 * v), -math.cos(a) * flare * (1 + .10 * v), zz)
                lg = ss(.02, .52, v) * .96 if 'front' in nme else ss(.05, .8, v) * .86; sd = ss(-.25, .25, a if abs(a) < 1.57 else math.copysign(math.pi - abs(a), a)); WW[i, j] = one("pelvis") * (1 - lg) + (one("thigh_l") * sd + one("thigh_r") * (1 - sd)) * lg
        p = flip(grid(G, WW)); p.N = p.normals()
        if (p.N * (p.P * [1, 1, 0])).sum() < 0: p = flip(p)
        # clear of the thighs
        sk = p.thick(.005, back=True); out["skirt_" + nme] = (sk, "leather")
        uu_ = np.tile(np.linspace(0, 1, nu), nv); vv_ = np.repeat(np.linspace(1, 0, nv), nu); left = nme in ("front_r", "back_l"); w_ = uu_ if left else 1 - uu_
        if nme == "back_r" : w_ = uu_
        if nme == "back_l" : w_ = 1 - uu_
        k_ = .62; X_, Y_ = OUV("corner", (w_ - (1 - k_)) / k_, vv_ / .46); o_ = np.stack([X_, Y_], 1); r_ = np.zeros((len(sk.P), 2)); r_[:len(o_)] = o_; ORN["skirt_" + nme] = r_
        u = np.tile(np.linspace(0, 1, nu), nv); v = np.repeat(np.linspace(0, 1, nv), nu); bd = np.minimum(np.minimum(u, 1 - u) * (a1 - a0) * .2, (1 - v) * (.36 + drop))
        out["skirt_trim_" + nme] = (p.clip(.008 - bd).push(.0022).thick(.004), "leather_tan")

    # -- belts and harness ---------------------------------------------------------------------------------------
    sm2 = coat.push(.007); smh = coat.smooth(4); smh = smh.push(np.where(Y(smh) > .02, .013, .0235))
    belt = sm2.clip(.033 - np.abs(Z(sm2) - (waist + .034))).smooth(6); out["belt"] = (belt.push(.004).thick(.006), "leather_dark")
    # a lower, looser belt slung to the left hip
    n2 = np.array([.27, 0, 1.]); n2 /= np.linalg.norm(n2)
    ang = np.linspace(0, 2 * math.pi, 72, endpoint=False); rr = []
    cs, sd, ups = [], [], []
    for a in ang:
        r = radius(math.atan2(math.sin(a), math.cos(a)), waist) + .017 + .010 * abs(math.sin(a)); pz_ = waist - .028 - .042 * math.sin(a) - .012 * math.cos(a)
        cs.append(np.array([math.sin(a) * r, -math.cos(a) * r, pz_])); sd.append(np.array([math.sin(a), -math.cos(a), 0])); ups.append(np.array([0, 0, 1.]))
    prof = [(0, -.019), (.004, -.017), (.005, 0), (.004, .017), (0, .019), (-.002, 0)]
    out["belt_low"] = (ring_mesh(cs, ups, sd, prof, np.repeat(one("pelvis")[None], 72, 0)), "leather_brown")
    cs2 = [c * [-1, 1, 1] - np.array([0, 0, .010]) + sdv * [-1, 1, 1] * .006 for c, sdv in zip(cs, sd)]; out["belt_low2"] = (flip(ring_mesh(cs2, ups, [q * [-1, 1, 1] for q in sd], [(a, b * .8) for a, b in prof], np.repeat(one("pelvis")[None], 72, 0))), "leather_dark")
    # harness: from the right shoulder to the left hip, and one behind
    a0, a1 = np.array([-.115, 0, shz + .06]), np.array([.17, 0, waist + .03]); d = a1 - a0; nn = np.array([d[2], 0, -d[0]]); nn /= np.linalg.norm(nn)
    dist = (smh.P - a0) @ nn; st = smh.clip(np.minimum(np.minimum(.019 - np.abs(dist), Z(smh) - waist - .03), nz - .085 - Z(smh))).push(.0015).smooth(4); out["harness"] = (st.push(.005).thick(.006), "leather_brown")
    b0, b1 = np.array([.115, 0, shz + .06]), np.array([-.17, 0, waist + .03]); d2 = b1 - b0; n2_ = np.array([d2[2], 0, -d2[0]]); n2_ /= np.linalg.norm(n2_); dst2 = (smh.P - b0) @ n2_
    st2_ = smh.clip(np.minimum(np.minimum(.017 - np.abs(dst2), Z(smh) - waist - .03), nz - .085 - Z(smh))).push(.0062).smooth(4); out["harness2"] = (st2_.push(.005).thick(.006), "leather_dark")
    def on(s, p):   # nearest surface point, its normal and weights
        k = np.argmin(((s.P - p) ** 2).sum(1)); return s.P[k], s.N[k], s.W[k]
    p, n, w = on(st, np.array([.035, -.3, waist + .19])); out["harness_buckle"] = (buckle(p + n * .010, n, d, .021, .027, w), "blacksteel")
    p, n, w = on(belt, np.array([.0, -.4, waist + .032])); x3 = np.array([1., 0, 0]); u3 = np.array([0, 0, 1.])
    plate = dome(p + n * .003, x3, u3, n, .038, .008, w, 28, 5); out["belt_plate"] = (plate, "blacksteel"); out["belt_mark"] = (crown(p + n * .0116, n, u3, .021, w), "bronze")
    p, n, w = on(sm2, np.array([.075, -.3, waist - .02])); lb = cs[8]; out["low_buckle"] = (buckle(lb + sd[8] * .007, sd[8], cs[9] - cs[7], .02, .024, one("pelvis")), "bronze")
    # studs down both straps, and the ring where they cross
    for S_, col_, A_, D_ in ((st, "bronze", a0, d), (st2_, "bronze", b0, d2)):
        for k in range(7):
            q_ = A_ + D_ * (.20 + .115 * k); p, n, w = on(S_, np.array([q_[0], -.3, q_[2]])); tx = np.cross(n, [0, 0, 1.]); tx /= np.linalg.norm(tx); out[f"hstud{len(out)}"] = (dome(p + n * .0052, tx, np.cross(n, tx), n, .0048, .0032, w, 8, 2), col_)
    p, n, w = on(st2_, np.array([.012, -.3, (shz + waist) / 2 + .05])); tx = np.cross(n, [0, 0, 1.]); tx /= np.linalg.norm(tx); ty = np.cross(n, tx); an_ = np.linspace(0, 2 * math.pi, 24, endpoint=False)
    out["harness_ring"] = (ring_mesh([p + n * .009 + (tx * math.cos(a) + ty * math.sin(a)) * .021 for a in an_], [n] * 24, [tx * math.cos(a) + ty * math.sin(a) for a in an_], [(.0042 * math.cos(b), .0042 * math.sin(b)) for b in np.linspace(0, 2 * math.pi, 8, endpoint=False)], np.repeat(w[None], 24, 0)), "blacksteel")
    # tabard: a long embroidered strip from the belt to the shins, splitting its weight between the legs
    nu, nv = 13, 34; G = np.zeros((nv, nu, 3)); WW = np.zeros((nv, nu, len(nm))); r0 = radius(0, waist)
    for i in range(nv):
        v = i / (nv - 1); hw_ = .060 - .012 * v
        for j in range(nu):
            u = j / (nu - 1) * 2 - 1; tip_ = .055 * (1 - abs(u)) * ss(.72, 1, v); zz = waist + .006 - (waist - kz + .065) * v - tip_ + .02 * (vnoise(np.array([[u * 5, 0, 9.]]), 77)[0]) * ss(.9, 1, v)
            fw_ = r0 + .030 + .070 * v ** .8 + .006 * math.sin(u * 5 + v * 4) * v + .008 * (1 - u * u) + .010 * vnoise(np.array([[u * 1.5, v * 4, 3.]]), 78)[0] * v
            G[i, j] = (u * hw_ + .012 * v, -fw_, zz); lg = ss(.04, .6, v) * .90; sd_ = ss(-.6, .6, u); WW[i, j] = one("pelvis") * (1 - lg) + (one("thigh_l") * sd_ + one("thigh_r") * (1 - sd_)) * lg
    tb = grid(G, WW); tb = tb if tb.N[:, 1].mean() < 0 else flip(tb); s = tb.thick(.004, back=True); out["tabard"] = (s, "crimson_dark"); ORN["tabard"] = gridorn(s, "strip", nu, nv); vv_ = np.repeat(np.linspace(0, 1, nv), nu); ORN["tabard"][:nu * nv, 1] = OUV("strip", 0 * vv_, 1 - np.abs(((vv_ * 1.7 + .10) % 2) - 1))[1]
    # pouches on the right hip, scabbard throat on the left
    for k, sz in ((55, (.036, .044, .018)), (48, (.028, .036, .015))):
        o = sd[k]; tng = np.cross(u3, o); c0 = cs[k] + o * (.006 + sz[2]) - u3 * .035; w = mix({"pelvis": .75, "thigh_r": .25})
        out[f"pouch{k}"] = (box(c0, tng, u3, o, *sz, w, .35), "leather_brown"); out[f"flap{k}"] = (box(c0 + u3 * sz[1] * .45 + o * .004, tng, u3, o, sz[0] * 1.08, sz[1] * .6, sz[2] * 1.05, w, .3), "leather_dark")
        out[f"stud{k}"] = (dome(c0 + u3 * sz[1] * -.02 + o * (sz[2] * 1.05 + .004), tng, u3, o, .006, .004, w, 10, 3), "bronze")

    # -- shoulders ------------------------------------------------------------------------------------------------
    def lame(q, c, rx, rz, t0, t1, a0, a1, lift, W, nu=26, nv=9, lip=.004):
        """One curved plate round the shoulder: t down the arm, a round it."""
        ax = b.el[q] - b.sh[q]; ax /= np.linalg.norm(ax); sg = 1 if q == "l" else -1; o = np.array([sg, 0, .55]); o -= ax * (o @ ax); o /= np.linalg.norm(o); f = np.cross(ax, o) * sg
        G = np.zeros((nv, nu, 3))
        for i in range(nv):
            v = i / (nv - 1); t = t0 + (t1 - t0) * v
            for j in range(nu):
                u = j / (nu - 1); a = a0 + (a1 - a0) * u; pt = math.sin(math.pi * u) ** .5
                r = lift(v, u); G[i, j] = c + ax * (t - .012 * (1 - pt) * (1 if v > .5 else -1) * 0 + .016 * v * math.sin(math.pi * u)) + (o * math.cos(a) * rx + f * math.sin(a) * rz) * r
        WW = np.repeat(W[None], nu * nv, 0).reshape(nv, nu, -1); s = grid(G, WW)
        if (s.N * (s.P - c)).sum() < 0: s = flip(s)
        return s
    L = b.sh["l"]; R = b.sh["r"]
    wl = [mix({"clavicle_l": .55, "upperarm_l": .45}), mix({"clavicle_l": .3, "upperarm_l": .7}), mix({"upperarm_l": .92, "clavicle_l": .08}), one("upperarm_l")]
    keel = lambda u: math.exp(-((u - .5) / .055) ** 2)
    cap = lambda v, u: (.30 + .84 * math.sin(min(1, v * 1.02) * math.pi / 2) ** .60) * (1 + .055 * keel(u) * v + .05 * max(0, v - .82) / .18)
    for q, C_, k_ in (("l", L, 1.12), ("r", R, .90)):
        wl = [mix({"clavicle_" + q: a, "upperarm_" + q: 1 - a}) for a in (.55, .32, .12, 0, 0)]; w0_ = mix({"clavicle_" + q: .72, "upperarm_" + q: .28})
        gor = lame(q, C_ + np.array([0, 0, .012]), .088 * k_, .100 * k_, -.150, -.045, -1.35, 1.35, lambda v, u: .42 + .72 * math.sin(v * math.pi / 2) ** .7 + .10 * v ** 4, w0_, 26, 9)
        plates = [gor, lame(q, C_, .103 * k_, .112 * k_, -.120, .050, -1.75, 1.75, cap, wl[0], 41, 16)]
        for k in range(4 if q == "l" else 1): plates.append(lame(q, C_, (.101 - .006 * k) * k_, (.109 - .007 * k) * k_, .030 + .040 * k, .088 + .040 * k, -1.5 + .12 * k, 1.5 - .12 * k, lambda v, u: (.97 + .13 * v) * (1 + .035 * keel(u)), wl[k + 1], 33, 9))
        for k, s in enumerate(plates):
            nu, nv = (26, 9) if k == 0 else (41, 16) if k == 1 else (33, 9); hang = np.repeat(np.linspace(0, 1, nv), nu) * (1 - np.abs(np.tile(np.linspace(-1, 1, nu), nv))) ** 1.4
            ax = b.el[q] - b.sh[q]; ax /= np.linalg.norm(ax); s = s.push((.020 if k else .0) * hang, np.repeat(ax[None], len(s.P), 0)); pl = s
            s = s.push(.004 + (.006 if k == 0 else 0)); o = s.thick(.0045, back=True); out[f"pauldron_{q}{k}"] = (o, "blacksteel" if q == "l" else "leather_black")
            if k == 1 and q == "l": ORN[f"pauldron_{q}1"] = gridorn(o, "plate", nu, nv, .14, .86, .10, .92)
            v = np.repeat(np.linspace(0, 1, nv), nu); r = s.clip(v - (.93 if k == 1 else .84)); out[f"pauldron_rim_{q}{k}"] = (r.push(.0026).thick(.004), "bronze" if k == 1 and q == "l" else "wornsteel" if q == "l" else "leather_tan")
            if k > 1:
                for u in (.10, .90):
                    i = int(u * (nu - 1)) + 4 * nu; n = s.N[i]; tt = np.cross(n, [0, 0, 1.]); tt /= np.linalg.norm(tt); out[f"rivet_{q}{k}{int(u*9)}"] = (dome(s.P[i] + n * .0002, tt, np.cross(n, tt), n, .0055, .0045, s.W[i], 10, 3), "bronze")

    # -- arms: bracers, steel on the left, gloves ------------------------------------------------------------------
    for q, sg in (("l", 1), ("r", -1)):
        i = 3 + (q == "r"); hand = b.clip(b.arm[q] - .5); hand = hand.clip(hand.X[:, i] - 1.86); ref = nrm(hand)
        g = hand.push(.0022); tpos = g.X[:, i]; c = g.P; g = g.push(.0006 * vnoise(c * 120, 40)); tip_ = 2.60 - .0 * g.P[:, 0]; fing = sum(g.W[:, I[f"{f}_{n_}_{q}"]] for f in ("index", "middle", "ring", "pinky") for n_ in ("02", "03")) + g.W[:, I[f"thumb_03_{q}"]]; out["glove_" + q] = (g.clip(.5 - fing).thick(.0018), "leather_dark"); out["fingers_" + q] = (g.push(-.0016).clip(fing - .38), "skinhand")
        fa = b.clip(b.arm[q] - .5); fa = fa.clip(fa.X[:, i] - 1.16); fa = fa.clip(2.02 - fa.X[:, i]); ref = nrm(fa); s = fa.smooth(10).keep_out(ref, .013); a = s.X[:, i]
        s = s.push(.0028 * np.sin(a * 62 + 5 * vnoise(s.P * 22, 44)) * (q == "r")); s = s.push(.004 * ss(1.35, 1.16, a) + .003 * ss(1.94, 2.02, a)); out["bracer_" + q] = (s.thick(.007), "leather_brown")
        for k, c0 in enumerate((1.21, 1.97)): r = s.clip(.035 - np.abs(s.X[:, i] - c0)); out[f"bracer_trim_{q}{k}"] = (r.push(.004).thick(.005), "leather_tan")
        for k, c0 in enumerate((1.36, 1.60, 1.82)):
            r = s.clip(.024 - np.abs(s.X[:, i] - c0)); out[f"bracer_strap_{q}{k}"] = (r.push(.0035).thick(.005), "leather_dark")
            under = -(b.el[q] - b.sh[q]); p, n, w = on(r, r.P.mean(0) + np.array([0, .06, -.05])); out[f"bracer_buckle_{q}{k}"] = (buckle(p + n * .0065, n, np.cross(n, b.wr[q] - b.el[q]), .010, .011, w, .0022), "blacksteel")
        ref_d = np.array([sg * .6, -.15, .75]); s2 = s.push(.008).smooth(8); AR = lambda S_: b.around(b.el[q], b.wr[q], S_.P, ref_d)
        # one long keeled plate, a pointed elbow wing over it and a flared cuff under it
        for k, (lo_, hi_, half, up_, cell) in enumerate(((1.26, 1.90, 1.22, 0., "bracer"), (1.05, 1.34, 1.30, .007, None), (1.84, 2.06, 1.30, .004, None))):
            src = s2
            if q == "r" and k != 2: continue      # the sword arm goes light: leather, a steel cuff and the red cloth of the Seven
            g = src.push(up_).clip(half - np.abs(AR(src))); a = g.X[:, i]; th = np.abs(AR(g)) / half; pt_ = (.085 * (1 - th) if k == 1 else 0)
            lo2 = lo_ if k != 1 else 1.17; g = g.clip(np.minimum(a - lo2 - 0 * th, hi_ + (.10 * np.maximum(0, 1 - th) ** 1.5 if k == 1 else .07 * np.maximum(0, 1 - th) if k == 0 else 0) - a)); rid = np.exp(-(AR(g) / .11) ** 2); a = g.X[:, i]
            g = g.push(.0050 * rid + (.010 * ss(1.95, 2.06, a) if k == 2 else 0) + (.016 * ss(1.34, 1.17, a) if k == 1 else 0)); o = g.thick(.004); out[f"vambrace_{q}{k}"] = (o, "blacksteel")
            if cell: x_, y_ = OUV(cell, .5 + AR(o) / 2.44, 1 - (o.X[:, i] - 1.22) / .80); ORN[f"vambrace_{q}{k}"] = np.stack([x_, y_], 1)
            e = g.clip((.0055 if k != 1 else .010) - g.rim_dist()); out[f"vambrace_rim_{q}{k}"] = (e.push(.0022).thick(.003), "bronze" if k == 0 else "wornsteel")
        if q == "r":
            t_ = s2.X[:, i]; an_ = AR(s2); tw = (t_ - 1.24) * 9 + an_ / (2 * math.pi) * 1.0; band = .5 - np.abs((tw % 1.0) - .5) * 2 - .10; wr_ = s2.push(.0030 + .0035 * vnoise(s2.P * [30, 30, 30], 46)).clip(np.minimum(band * .03 + .012, np.minimum(t_ - 1.26, 1.80 - t_) * .3))
            out["armwrap"] = (wr_.thick(.0035), "crimson_dark")
        # elbow cop: a faceted cup that rides on the forearm
        ec = b.el[q]; ax = b.wr[q] - b.sh[q]; ax /= np.linalg.norm(ax); o_ = np.array([sg * .55, .80, .25]); o_ -= ax * (o_ @ ax); o_ /= np.linalg.norm(o_); f_ = np.cross(ax, o_); G = np.zeros((11, 15, 3))
        for r_ in range(11):
            for c_ in range(15):
                v = r_ / 10 * 2 - 1; a = (c_ / 14 * 2 - 1) * 1.45 * (1 - .30 * v * v); rd = (.062 - .013 * v * v) * (1 + .16 * math.exp(-(a / .20) ** 2) * (1 - v * v)); G[r_, c_] = ec + (o_ * math.cos(a) + f_ * math.sin(a)) * rd + ax * v * .062
        cp = grid(G, np.repeat(mix({"upperarm_" + q: .5, "lowerarm_" + q: .5})[None], 165, 0).reshape(11, 15, -1)); cp = cp if (cp.N * (cp.P - ec)).sum() > 0 else flip(cp); out["cop_" + q] = (cp.thick(.004, back=True), "blacksteel"); e = cp.clip(.007 - cp.rim_dist()); out["cop_rim_" + q] = (e.push(.0024).thick(.003), "wornsteel")
        # gauntlet: back-of-hand plate, wrist lames and knuckles, over fingerless leather
        gl = out["glove_" + q][0]; T_ = gl.X[:, i]; fz = gl.X[:, :3] @ (ref_d / np.linalg.norm(ref_d)); hs_ = gl.push(.0035).smooth(4)
        for k, (lo_, hi_, up_) in enumerate(((2.06, 2.20, .0034), (2.16, 2.30, .0020), (2.26, 2.46, .0006))):
            g = hs_.push(up_); g = g.clip(np.minimum(g.X[:, i] - lo_, hi_ - g.X[:, i])); g = g.clip(g.X[:, :3] @ (ref_d / np.linalg.norm(ref_d)) - .35 * np.linalg.norm(g.X[:, :3], axis=1)); 
            if len(g.faces) > 6: out[f"gaunt_{q}{k}"] = (g.thick(.0028), "blacksteel"); e = g.clip(.0035 - g.rim_dist()); out[f"gaunt_rim_{q}{k}"] = (e.push(.0012).thick(.0018), "wornsteel")
        for f in ("index", "middle", "ring", "pinky"):
            H_, K_ = I[f"{f}_01_{q}"], one(f"{f}_01_{q}"); m_ = gl.W[:, H_] > .55
            if m_.sum() < 8: continue
            c_ = gl.P[m_ & (fz > .3)].mean(0) if (m_ & (fz > .3)).any() else gl.P[m_].mean(0); n = ref_d / np.linalg.norm(ref_d); fx = (b.wr[q] - b.el[q]); fx -= n * (fx @ n); fx /= np.linalg.norm(fx); out[f"knuckle_{q}{f}"] = (box(c_ + n * .0045, fx, np.cross(n, fx), n, .013, .0085, .0032, K_, .5), "blacksteel")

    # -- boots ----------------------------------------------------------------------------------------------------------
    for q, sg in (("l", 1), ("r", -1)):
        fb = b.P[(b.leg[q] > .5) & (z < az + .12)]; low3 = fb[fb[:, 2] < az + .01]
        tip, hl = low3[np.argmin(low3[:, 1])], low3[np.argmax(low3[:, 1])]; big = low3[low3[:, 1] < hl[1] - .19]; fd = np.array([big[:, 0].mean() - hl[0], big[:, 1].mean() - hl[1], 0]); fd /= np.linalg.norm(fd); fs = np.array([-fd[1], fd[0], 0])
        lu = (low3 - hl) @ fd; LEN = lu.max() + .020; uu = np.linspace(-.016, LEN, 26); sec = []
        for u_ in uu:
            m_ = np.abs((fb - hl) @ fd - np.clip(u_, .012, lu.max() - .02)) < .012; f_ = fb[m_]; sx = (f_ - hl) @ fs; sec.append((sx.min(), sx.max(), min(f_[:, 2].max(), az + .055)))
        sec = np.array(sec)
        for _ in range(5): sec[1:-1] = (sec[:-2] + 2 * sec[1:-1] + sec[2:]) / 4
        GF = []; TH = np.linspace(0, 2 * math.pi, 28, endpoint=False)
        for u_, (lo_, hi_, zt) in zip(uu, sec):
            e_ = min(1, math.sqrt(max(0, 1 - max(0, (u_ - (LEN - .055)) / .055) ** 2)) + .02) * min(1, math.sqrt(max(0, 1 - max(0, (.024 - u_) / .040) ** 2)) + .02)
            zt2 = .018 + (zt + .012 - .018) * (.35 + .65 * e_); w_ = ((hi_ - lo_) / 2 + .009) * max(e_, .04); m_ = (lo_ + hi_) / 2; row = []
            for a in TH:
                ca, sa = math.cos(a), math.sin(a); xs = math.copysign(abs(ca) ** .72, ca) * w_; zz_ = .018 + (zt2 - .018) * (.5 + .5 * math.copysign(abs(sa) ** .78, sa)); xs *= 1 - .22 * max(0, sa) ** 2
                row.append(hl + fd * u_ + fs * (m_ + xs) + np.array([0, 0, zz_ - hl[2]]))
            GF.append(row)
        GF = np.array(GF); vk = np.repeat(uu, 28) / LEN; WF = np.stack([one("ball_" + q) * k_ + one("foot_" + q) * (1 - k_) for k_ in ss(.60, .78, vk)]); foot = grid(GF, WF.reshape(26, 28, -1), True); foot.faces += [list(range(28)), list(range(25 * 28, 26 * 28))[::-1]]
        foot = foot if (foot.N * (foot.P - foot.P.mean(0))).sum() > 0 else flip(foot); out["boot_foot_" + q] = (foot, "leather_dark")
        cap_ = foot.clip(vk - .80).push(.0025).clip(1.0 - 0 * vk[:1].repeat(1)) if False else foot.clip(vk - .79); top_ = foot.N[:, 2] + .35
        for k, (v0, v1, up_) in enumerate(((.80, 1.01, .0042), (.66, .83, .0062), (.50, .69, .0082))):      # three lames over the toes, the last under the greave
            pl_ = foot.clip(np.minimum(np.minimum(vk - v0, v1 - vk), (foot.P[:, 2] - .034) * 6)).push(up_)
            if len(pl_.faces) > 6: out[f"toecap_{q}{k}"] = (pl_.thick(.0035), "blacksteel"); e = pl_.clip(.0045 - pl_.rim_dist()); out[f"toecap_rim_{q}{k}"] = (e.push(.0018).thick(.0022), "wornsteel")
        t = b.clip(np.where(b.leg[q] > .5, np.minimum(kz - .085 - z, z - az - .005), -1.)); ref = nrm(t); low = ss(az + .03, az - .02, bz(t))
        s = t.taut(ref, .013, 5, 8); s = s.push(.006 * ss(kz - .17, kz - .09, bz(s)))
        zz = Z(s); c = s.P.copy(); ankle = np.exp(-((bz(s) - (az + .05)) / .055) ** 2); f = np.sin(bz(s) * 130 + 4 * vnoise(c * 12, 51)) * .5 + vnoise(c * 34, 52) * .6
        s = s.push(f * (.0015 + .004 * ankle) * (bz(s) > az - .04)); boot = s; out["boot_" + q] = (s.thick(.007), "leather_dark")
        # sole: the outline of the foot, with a heel
        ft = foot.P; cy = ft.mean(0); A = np.linspace(-math.pi, math.pi, 48, endpoint=False); ln = []
        cc = np.array([ft[:, 0].mean(), (ft[:, 1].min() + ft[:, 1].max()) / 2]); 
        for a in A: dv = np.array([math.cos(a), math.sin(a)]); ln.append(((ft[:, :2] - cc) @ dv).max() )
        # support function -> outline
        ln = np.array(ln); dl = (np.roll(ln, -1) - np.roll(ln, 1)) / (2 * (A[1] - A[0])); O = np.stack([cc[0] + ln * np.cos(A) - dl * np.sin(A), cc[1] + ln * np.sin(A) + dl * np.cos(A)], 1); O = cc + (O - cc) * 1.03
        heel = ss(cy[1] + .02, cy[1] + .035, O[:, 1]); rows = []
        for zl, k in ((.030, 1.0), (.027, 1.03), (.010, 1.03), (.0, 1.0)): rows.append(np.concatenate([cc + (O - cc) * k, np.full((48, 1), zl)], 1))
        fw = lambda P_: np.stack([one("ball_" + q) * k + one("foot_" + q) * (1 - k) for k in ss(b.J(q + "-foot-1")[1] + .03, b.J(q + "-foot-1")[1] - .03, P_[:, 1])])
        G = np.array(rows); W4 = fw(G.reshape(-1, 3)).reshape(4, 48, -1); so = grid(G, W4, True); so.faces += [list(range(144, 192)), list(range(47, -1, -1))]
        so = so if (so.normals()[48:96] * (so.P[48:96] - so.P.mean(0))).sum() > 0 else flip(so); out["sole_" + q] = (so, "sole")
        for k, z0 in enumerate((az + .075, az + .17, az + .275)):
            st2 = boot.push(.003).clip(.0135 - np.abs(Z(boot) + 0 - z0)); pass
            out[f"boot_strap_{q}{k}"] = (st2.push(.0035).thick(.005), "leather_brown"); p, n, w = on(st2, np.array([b.an[q][0] + sg * .2, b.an[q][1], z0 + (.03 if k == 0 else 0)])); out[f"boot_buckle_{q}{k}"] = (buckle(p + n * .006, n, np.array([0, 1., 0]), .012, .015, w, .0025), "blacksteel")
        cf = boot.clip(.028 - np.abs(Z(boot) - (kz - .115))); out["boot_cuff_" + q] = (cf.push(.006).thick(.006), "leather_brown")
        # greave and knee
        g = boot.push(.0165).smooth(8); an = b.around(b.an[q], b.kn[q], g.P, np.array([sg * .12, -1., 0])); g = g.clip(np.minimum(1.05 - np.abs(an), np.minimum(Z(g) - (az + .085 + .03 * np.abs(an)), kz - .098 - Z(g)))); an = b.around(b.an[q], b.kn[q], g.P, np.array([sg * .12, -1., 0]))
        g = g.push(.006 * np.exp(-(an / .12) ** 2)); o = g.thick(.004); out["greave_" + q] = (o, "blacksteel"); x_, y_ = OUV("greave", .5 + b.around(b.an[q], b.kn[q], o.P, np.array([sg * .12, -1., 0])) / 2.1, (Z(o) - (az + .085)) / (kz - .183 - az)); ORN["greave_" + q] = np.stack([x_, y_], 1); e = g.clip(np.maximum(np.abs(an) - .93, Z(g) - (kz - .124))); out["greave_rim_" + q] = (e.push(.0025).thick(.003), "wornsteel")
        kn = np.array([b.kn[q][0], b.kn[q][1], kz])
        for k, (dz, hh, rr_, wk, half) in enumerate(((.012, .066, .086, {"thigh_" + q: .42, "calf_" + q: .58}, 1.15), (.078, .040, .088, {"thigh_" + q: .85, "calf_" + q: .15}, 1.0), (-.060, .044, .081, {"calf_" + q: 1.}, 1.05))):
            G = np.zeros((11, 21, 3))
            for r in range(11):
                for c_ in range(21):
                    v = r / 10 * 2 - 1; a = (c_ / 20 * 2 - 1) * half * (1 - .26 * v * v); rd = rr_ - (.018 if k == 0 else .006) * v * v + (.013 if k == 0 else .006) * math.exp(-(a / .20) ** 2) * (1 - .6 * v * v); G[r, c_] = kn + np.array([math.sin(a) * rd * .92, -math.cos(a) * rd - .004, v * hh + dz + (.006 if k == 1 else -.016 if k == 2 else 0) * (1 - (a / half) ** 2)])
            wk = mix(wk); kp = grid(G, np.repeat(wk[None], 231, 0).reshape(11, 21, -1)); kp = kp if (kp.N * (kp.P - kn)).sum() > 0 else flip(kp); out[f"knee_{q}{k}"] = (kp.thick(.0045, back=True), "blacksteel"); e = kp.clip(.0065 - kp.rim_dist()); out[f"knee_rim_{q}{k}"] = (e.push(.0022).thick(.003), "wornsteel")

    # -- mantle: heavy crimson cloth wound round the neck and shoulders ----------------------------------------------------
    nc = np.array([0, b.J("neck")[1] + .012, nz + .004]); nu, nv = 84, 30; G = np.zeros((nv, nu, 3)); WW = np.zeros((nv, nu, len(nm))); 
    prof = [(.074, .046), (.088, .064), (.104, .060), (.115, .040), (.114, .016), (.118, .004), (.134, .004), (.152, -.010), (.166, -.034), (.170, -.062), (.166, -.080)]
    pr = np.array(prof); tt = np.linspace(0, 1, len(pr)); ti = np.linspace(0, 1, nv); PR = np.stack([np.interp(ti, tt, pr[:, 0]), np.interp(ti, tt, pr[:, 1])], 1)
    for _ in range(2): PR[1:-1] = PR[1:-1] * .5 + (PR[:-2] + PR[2:]) * .25
    for i in range(nv):
        for j in range(nu):
            a = 2 * math.pi * j / nu; r, u = PR[i]; v = i / (nv - 1); fr_ = max(0, math.cos(a)); sd_ = abs(math.sin(a))
            w1 = math.sin(a * 2 + v * 15 + 1.1 * math.sin(a * 3)) * .0055 + math.sin(a * 5 - v * 21 + 2) * .0032 + vnoise(np.array([[math.cos(a) * 3.2, math.sin(a) * 3.2, v * 5]]), 61)[0] * .007
            r2 = r * (1 + .16 * sd_ * v) + w1; G[i, j] = nc + np.array([math.sin(a) * r2, -math.cos(a) * r2 * .97, u - .030 * fr_ * (.4 + v) - .012 * sd_ * v ** 2 + w1 * .5 + .010 * (1 - fr_)])
            cl = ss(.45, 1, v) * sd_ * .5; q = "l" if math.sin(a) > 0 else "r"; nk = ss(.55, 0, v) * .45; WW[i, j] = one("clavicle_" + q) * cl + one("neck_01") * nk * (1 - cl) + one("spine_03") * (1 - nk) * (1 - cl)
    m = grid(G, WW, True); m = m if (m.N[nu * 10:nu * 20] * (m.P[nu * 10:nu * 20] - nc)).sum() > 0 else flip(m); out["mantle"] = (m.thick(.007, back=True), "crimson")
    cl = m.P[(nv - 9) * nu + 3]; n = m.N[(nv - 9) * nu + 3]; out["clasp"] = (dome(cl + n * .002, np.array([1., 0, 0]), np.cross(n, [1., 0, 0]), n, .030, .008, one("spine_03"), 24, 4), "blacksteel"); out["clasp_mark"] = (star7(cl + n * .010, n, np.array([0, 0, 1.]), .022, one("spine_03"), .003), "bronze")

    # hood: thrown back, hanging in a deep fold between the shoulders
    nu, nv = 45, 26
    for nme, sc_, path in (("hood", 1.0, [(.072, .062, .084), (.118, .072, .112), (.162, .046, .134), (.190, -.012, .140), (.192, -.078, .128), (.174, -.135, .100), (.146, -.176, .056), (.122, -.195, .012)]), ("hood_in", 1.0, [(.066, .060, .074), (.100, .068, .094), (.132, .042, .108), (.146, .008, .108), (.138, -.028, .096), (.120, -.046, .08)])):
        pt = np.array(path); tt = np.linspace(0, 1, len(pt)); ti = np.linspace(0, 1, nv); PR = np.stack([np.interp(ti, tt, pt[:, k]) for k in range(3)], 1)
        for _ in range(3): PR[1:-1] = PR[1:-1] * .5 + (PR[:-2] + PR[2:]) * .25
        G = np.zeros((nv, nu, 3)); WW = np.zeros((nv, nu, len(nm)))
        for i in range(nv):
            bk, up_, wd = PR[i]; v = i / (nv - 1)
            for j in range(nu):
                u = j / (nu - 1) * 2 - 1; f1 = math.sin(abs(u) * 9 - v * 8) * .0065 + math.sin(u * 17 + v * 5) * .0028 + vnoise(np.array([[u * 3, v * 4, 1.]]), 81)[0] * .008; k_ = abs(u) ** 2.1
                G[i, j] = nc + np.array([u * wd * (1 + .10 * math.sin(v * 3)), bk * (1 - .90 * k_) + f1 * (1 - k_) - .02 * k_, up_ + (.125 * ss(.15, .75, v) - .03 * (1 - v)) * k_ + f1 * .5]); WW[i, j] = one("spine_03") * (1 - .30 * (1 - v)) + one("neck_01") * .30 * (1 - v)
        s = grid(G, WW); s = s if s.N[nu * nv // 2 + nu // 2, 1] > 0 else flip(s); out[nme] = (s.thick(.006, back=True), "crimson")
    # one end of the cloth hangs down the left of the chest
    nu, nv = 9, 22; G = np.zeros((nv, nu, 3)); WW = np.zeros((nv, nu, len(nm))); K = coat.P
    for i in range(nv):
        v = i / (nv - 1); zz = nz - .055 - .235 * v
        for j in range(nu):
            u = j / (nu - 1) * 2 - 1; xx = .070 + .012 * v + u * (.030 + .010 * v) ; sel = (np.abs(K[:, 0] - xx) < .025) & (np.abs(K[:, 2] - zz) < .025) & (K[:, 1] < 0); yy = K[sel][:, 1].min() if sel.any() else -.12
            G[i, j] = (xx, min(yy, -.095) - .042 - .012 * (1 - v) ** 2 + .005 * math.sin(u * 7 + v * 3), zz - .03 * u * ss(.8, 1, v) + .012 * vnoise(np.array([[u * 4, 0, 2.]]), 83)[0] * ss(.85, 1, v)); WW[i, j] = one("spine_03") * (1 - .5 * v) + one("spine_02") * .5 * v
    for _ in range(4): G[1:-1, :, 1] = .5 * G[1:-1, :, 1] + .25 * (G[:-2, :, 1] + G[2:, :, 1])
    s = grid(G, WW); s = s if s.N[:, 1].mean() < 0 else flip(s); o = s.thick(.005, back=True); out["scarf_tail"] = (o, "crimson_dark"); ORN["scarf_tail"] = gridorn(o, "strip", nu, nv, 0, 1, -.02, .62)
    # -- cape: hangs from the shoulders, split and torn at the hem (bones cape_{l,c,r}_{1..5} carry it) -------------------------
    nu, nv = 65, 44; G = np.zeros((nv, nu, 3)); C = np.zeros((nv, nu, 15)); top, bot = nz - .030, kz - .235; tear = np.array([vnoise(np.array([[j * .21, 0, 0]]), 71)[0] * .5 + vnoise(np.array([[j * .55, 3, 0]]), 72)[0] * .5 + (.45 if j % 5 in (0, 1) else 0) * abs(vnoise(np.array([[j * .4, 7, 0]]), 73)[0]) * 2 for j in range(nu)])
    for i in range(nv):
        v = i / (nv - 1)
        for j in range(nu):
            u = j / (nu - 1) * 2 - 1; wd = .205 + .15 * v ** .7; zz = top + (bot - top) * v + (.135 * tear[j] + .07 * abs(u) ** 3) * ss(.42, 1, v) + .022 * (1 - abs(u) ** 2) * (1 - v)
            back = .134 + .066 * ss(0, .22, v) + .045 * v - .070 * abs(u) ** 2.2 * (1 - .4 * v); fold = (math.sin(u * 13 + .8 * math.sin(v * 3)) * .013 + math.sin(u * 23 + 1.7) * .005) * ss(.04, .5, v)
            G[i, j] = (u * wd * (1 - .06 * math.sin(v * 3)), nc[1] - .012 + back + fold, zz)
            sg_ = np.clip(v * 5 - .5, 0, 4); k = int(min(3, math.floor(sg_))); fr2 = sg_ - k; cc = [max(0, 1 - abs(u - c0) / .8) for c0 in (.8, 0, -.8)]; tot = sum(cc) or 1
            for c_ in range(3): C[i, j, c_ * 5 + k] += cc[c_] / tot * (1 - fr2); C[i, j, c_ * 5 + k + 1] += cc[c_] / tot * fr2
    t_ = out["trousers"][0]; z_ = t_.P[:, 2]; out["trousers"] = (t_.push(-.015 * ss(.56, .66, z_) * ss(1.02, .94, z_)), out["trousers"][1])      # drawn in under the skirts, so a bent leg stays beneath them
    return h, b, out, (G, C)
