"""Aera Varyn, the second lead. An original figure on the free MakeHuman base, dressed after the user's painting (docs/briefs/ref_aera.jpg):
silver hair to the waist, a pale gown with worked borders, light steel shoulders, a wide belt with too much on it, a circlet on a chain.
What the story gave her stays: the book on her hip, and a strip of a red cape.
Hair and the two sleeve veils hang on their own bones (x_*), which the game swings (scripts/character/hang.gd)."""
import sys
R = sys.modules.get("roster") or sys.modules["__main__"]
from roster import *
from roster import CAST, dyes, palm_hand, SKN
import roster_foes as F
from roster_foes import foe, strike_clip
from roster_far import foe_add, stone, leap
from mathutils import Matrix, Vector
from mathutils.bvhtree import BVHTree
import hair as HA, surfaces
from hair import region
V = lambda *a: np.array(a, float)
nrm = lambda v: v / max(np.linalg.norm(v), 1e-9)

HCH = {"hl": .075, "hc": 0., "hr": -.075}      # three falls of hair down the back, and a lock before each shoulder
NB = 5


def bone(W, n, a, b, pa):
    W.xbones = getattr(W, "xbones", {}); W.xbones[n] = (tuple(a), tuple(b), pa); return len(W.nm) + list(W.xbones).index(n)


def hair_bones(W):
    """Down the back from the nape to the waist, clear of the gown; and in front of each shoulder."""
    k = W.k; z0, z1 = W.nz + .055 * k, W.waist - .03 * k; W.hz = np.linspace(z0, z1, NB + 1); W.hb = {}
    for c, x in HCH.items():
        P = [V(x * k * (.62 + .38 * i / NB), W.hull(math.pi, min(z, W.shz + .03 * k)) + .050 * k if i else W.hc[1] + .085 * k, z) for i, z in enumerate(W.hz)]
        for i in range(NB): W.hb[c, i] = bone(W, f"x_{c}_{i}", P[i], P[i + 1], f"x_{c}_{i - 1}" if i else "head")
    W.fz = np.linspace(W.nz + .050 * k, W.shz - .30 * k, 4 + 1)
    for c, sg in (("fl", 1), ("fr", -1)):
        P = [V(sg * (.078 + .020 * min(1, i / 2)) * k, W.hc[1] - (.045 + .055 * min(1, i / 2)) * k, z) for i, z in enumerate(W.fz)]
        for i in range(4): W.hb[c, i] = bone(W, f"x_{c}_{i}", P[i], P[i + 1], f"x_{c}_{i - 1}" if i else "head")


def hair_w(W, p, front, N):
    o = np.zeros(N); hd = W.I["head"]
    def along(zz, c, n, amt):
        u = np.interp(-p[2], -zz, np.arange(len(zz))) - .5; s = ss(zz[0] + .035 * W.k, zz[0] - .015 * W.k, p[2]); o[hd] += amt * (1 - s); i = int(np.clip(math.floor(u), 0, n - 2)); f = float(np.clip(u - i, 0, 1)); o[W.hb[c, i]] += amt * s * (1 - f); o[W.hb[c, i + 1]] += amt * s * f
    if front: along(W.fz, front, 4, 1.); return o
    x = float(np.clip(p[0] / (.075 * W.k), -1, 1)); along(W.hz, "hc", NB, 1 - abs(x))
    if abs(x) > 1e-3: along(W.hz, "hl" if x > 0 else "hr", NB, abs(x))
    return o


def long_hair(W, seed=5, n=900, line=None):
    """Drawn back off the brow from a parting left of the middle, over the tops of the ears, and down in long waves."""
    b, k = W.b, W.k; rng = np.random.default_rng(seed); eye = W.ez; c = W.hc; hd = b.head > .5; ys = b.P[hd & (b.P[:, 2] > eye)][:, 1]; yb = ys.max(); N_ = len(W.nm) + len(W.xbones); old = HA.LINE
    fs = [f for f in b.faces if hd[f].all()]; bvh = BVHTree.FromPolygons([tuple(p) for p in b.P], fs); t_ = W.tor; body = BVHTree.FromPolygons([tuple(p) for p in t_.P], t_.faces); HA.LINE = line or old; m = region(b.P, c, eye); HA.LINE = old
    cen = np.array([b.P[f].mean(0) for f in fs]); ar = np.array([np.linalg.norm(np.cross(b.P[f[2]] - b.P[f[0]], b.P[f[-1]] - b.P[f[1]])) for f in fs]); fm = np.array([m[f].min() for f in fs]); nn = np.array([nrm(b.N[f].mean(0)) for f in fs])
    ok = (fm > 0) & ~((np.abs(cen[:, 0]) > .062 * k) & (cen[:, 2] < eye + .012 * k) & (cen[:, 1] < c[1] + .045 * k) & (cen[:, 1] > c[1] - .035 * k)); edge = fm < .012
    pr = ar * ok * (1 + 2.6 * edge + 3.2 * (np.abs(cen[:, 0] - .012 * k) < .016)); pick = rng.choice(len(fs), n, p=pr / pr.sum()); S_ = 74; seeds = cen[rng.choice(len(fs), S_, p=ar * ok / (ar * ok).sum())]; sb = rng.normal(0, 1, (S_, 3)); sph = rng.uniform(0, TAU, S_); sl = rng.uniform(.80, 1.0, S_); lay = rng.random(n); part = .012 * k
    P_, N, U, FA, WW = [], [], [], [], []
    def card(pts, sd, w0, cl, ph, fl, front, taper=.75):
        base = len(P_); L = len(pts) - 1
        for i, (p, (s2, no)) in enumerate(zip(pts, sd)):
            t = i / L; ww = w0 * (.7 + .5 * math.sin(min(1, t * 2.2) * math.pi / 2)) * (1 - taper * max(0, (t - .55) / .45) ** 1.5); s3 = s2 * math.cos(ph) + no * math.sin(ph); w_ = hair_w(W, p, front, N_)
            for e in (-1, 1): P_.append(p + s3 * e * ww); N.append(nrm(no * .75 + s2 * e * .45)); u = (e * (-1 if fl else 1) + 1) / 2; U.append(((cl + .02 + .96 * u) / 4, .01 + .97 * t)); WW.append(w_)
            if i: a = base + i * 2; FA.append([a - 2, a - 1, a + 1, a])
    def near(q):
        co, no, _, ds = bvh.find_nearest(Vector(q)); return V(*co), V(*no)
    zend = W.waist - .02 * k; ds = .050 * k
    order = np.argsort(-cen[pick][:, 1] * .4 + .05 * lay + .2 * cen[pick][:, 2])
    for q_ in order:
        fi = pick[q_]; p = cen[fi] + rng.normal(0, .0022, 3); g = int(np.argmin(((seeds - p) ** 2).sum(1))); sg = 1. if p[0] > part else -1.; lift = (.0030 + .0115 * lay[q_] * min(1, fm[fi] / .02 + .25)) * k; lift *= .35 + .65 * ss(.004, .024, abs(p[0] - part)); q = p.copy(); pts, sd = [], []; free = p[1] > yb - .020 * k and p[2] < eye + .01; no0 = nn[fi]; d = V(sg * .60, .75, -.05); stop = zend + (.20 * (1 - sl[g]) * 2 + rng.uniform(-.03, .10)) * k; gx = np.clip(p[0] * 1.15 + sb[g][0] * .016 * k, -.125 * k, .125 * k); ln = 0
        for i in range(34):
            co, no = near(q)
            if not free:      # over the skull toward the back
                goal = V(np.clip(p[0] * .75, -.066 * k, .066 * k), yb + .012 * k, eye - .012 * k); d_ = goal - q; far = np.linalg.norm(d_); d_ = nrm(d_) + V(sg * .22 * (far > .07 * k), 0, .18 * (far > .10 * k)); d_ -= no * (d_ @ no); h = lift * math.sin(min(1, i / 3. + .12) * math.pi / 2); q2 = co + no * (h + .0012); tg = nrm(d_ + sb[g] * .07)
                if q[1] > yb - .012 * k or far < .034 * k: free = True
                out = no
            else:             # and down
                gz = gx * (.52 + .48 * ss(W.nz + .05 * k, W.shz - .10 * k, q[2])); dn = V((gz - q[0]) * 5.0, 0, -1.); w_ = math.sin(sph[g] + (W.nz - q[2]) / k * 17.) * .38 + .20 * math.sin(sph[g] * 1.7 + (W.nz - q[2]) / k * 29.); q2 = q.copy(); tg = nrm(d * .42 + nrm(dn) * .75 + V(w_ * ss(.02, .2, W.nz + .1 * k - q[2]), 0, 0)); out = nrm(V(q[0] * .8, .10, .02))
                if q2[2] < W.nz + .07 * k:
                    c2, n2, _, _ = body.find_nearest(Vector(q2)); c2, n2 = V(*c2), V(*n2); gap = (q2 - c2) @ n2; need = (.026 + .026 * lay[q_] + .006 * math.sin(sph[g] + q2[2] * 13)) * k; back = min(W.waist + .02, W.shz) ; flat = W.hull(math.pi, min(q2[2], W.shz + .02 * k)) + need * .9; q2[1] = max(q2[1] + max(0, need - gap) * .5 * (n2[1] > 0), flat * (1 - .30 * (abs(q2[0]) / (.14 * k)) ** 2) if q2[2] < W.shz + .02 * k else q2[1]); q2[1] = min(q2[1], q[1] + .034 * k) if i else q2[1]
                else:
                    r = (q2 - co) @ no; q2 = q2 + no * max(0, .006 * k + lift * .8 - r)
            s2 = nrm(np.cross(tg, out)); pts.append(q2); sd.append((s2, out)); d = tg; q = q2 + tg * (ds if free else ds * .55)
            if free and q[2] < stop: break
        if len(pts) > 5: card(pts, sd, rng.uniform(.0120, .0185) * k, rng.integers(0, 3) if lay[q_] < .8 else 3, rng.uniform(-.22, .22), rng.random() < .5, None)
    # one lock before each shoulder, and what has come loose at the temples
    fr = np.where((fm > 0) & (fm < .016) & (cen[:, 1] < c[1] - .030 * k) & (np.abs(cen[:, 0]) > .040 * k))[0]
    for sg, cn, num in ((1, "fl", 54), (-1, "fr", 34)):
        a_ = fr[np.sign(cen[fr][:, 0]) == sg]; a_ = a_[np.argsort(-np.abs(cen[a_][:, 0]))][:10]; tgx, tgy = V(*W.xbones[f"x_{cn}_3"][1])[:2]
        for j in range(num):
            fi = rng.choice(a_); p = cen[fi] + rng.normal(0, .003, 3) * k; q = p.copy(); d = V(sg * .45, .05, -.70); pts, sd = [], []; fine = j % 5 == 0; stop = W.fz[-1] + rng.uniform(-.03, .13) * k; ph0 = rng.uniform(-.4, .4) + sg; ox, oy = rng.normal(0, .010, 2) * k
            for i in range(21):
                co, no = near(q); r = (q - co) @ no; q2 = co + no * float(np.clip(r, (.004 + .004 * (j % 3) / 2) * k, (.010 + .006 * (j % 4) / 3) * k + max(0, W.ez - .045 * k - q[2]) * .9)) if q[2] > W.nz + .02 * k else q.copy()
                if q2[2] < W.shz + .10 * k:
                    c2, n2, _, _ = body.find_nearest(Vector(q2)); c2, n2 = V(*c2), V(*n2); q2 = q2 + n2 * max(0, .020 * k - (q2 - c2) @ n2)
                u = ss(p[2], W.fz[-1], q2[2]); go = nrm(V((sg * .092 * k + ox + .017 * k * math.sin(ph0 + u * 9) - q2[0]) * 5 * ss(.05, .3, u), (W.hc[1] - .100 * k + oy - q2[1]) * 5 * ss(.1, .45, u), -1.)); tg = nrm(d * .55 + go * .6); out = nrm(V(sg * .55, -.8, .1)); pts.append(q2); sd.append((nrm(np.cross(tg, out)), out)); d = tg; q = q2 + tg * .040 * k
                if q[2] < stop: break
            card(pts, sd, (.0045 if fine else rng.uniform(.0075, .0115)) * k, 3 if fine else rng.integers(0, 3), rng.uniform(-.3, .3), rng.random() < .5, cn)
    s = Shell(np.array(P_), np.array(WW), FA); s.uv = np.array(U); s.hn = np.array(N); return s


def beads(W, name, pts, r, mat, w, every=1):
    """A chain: small beads close together along a line."""
    k = W.k; out = []
    for p in pts[::every]: out.append(lathe(p, (0, 0, 1), [(-r, r * .30), (-r * .35, r), (r * .35, r), (r, r * .30)], w, 5))
    W.put(name, join(out), mat)
def drop(W, name, p, L, w, metal="sil", gem=None):
    k = W.k; pts = np.linspace(p, p + V(0, 0, -L), max(4, int(L / (.0075 * k)))); beads(W, name + "c", pts, .0027 * k, metal, w); e = pts[-1]; W.put(name + "d", lathe(e, (0, 0, -1), [(-.002 * k, .0015 * k), (.008 * k, .0060 * k), (.013 * k, .0066 * k), (.034 * k, .0006)], w, 6), gem or metal)


def veil(W, q, mat, trim):
    """Thin cloth gathered at the armlet, hanging free behind the arm on five bones."""
    b, k = W.b, W.k; sg = 1 if q == "l" else -1; ax = nrm(b.el[q] - b.sh[q]); L0 = np.linalg.norm(b.el[q] - b.sh[q]); C = b.sh[q] + ax * L0 * .60; bk = nrm(V(sg * .30, .95, 0) - ax * (V(sg * .30, .95, 0) @ ax)); a0 = C + bk * .058 * k; L = .66 * k; nb = 5; J = [a0 + V(sg * .02, .05, -1.) * L * i / nb for i in range(nb + 1)]
    B_ = [bone(W, f"x_v{q}_{i}", J[i], J[i + 1], f"x_v{q}_{i - 1}" if i else "upperarm_" + q) for i in range(nb)]; N_ = len(W.nm) + 23 + 10; nu, nv = 17, 22; G = np.zeros((nv, nu, 3)); WW = np.zeros((nv, nu, N_)); side = nrm(ax * V(1, 1, 0)); side = nrm(V(sg * .75, -.10, 0))
    for i in range(nv):
        v = i / (nv - 1); u_ = v * nb - .5; j = int(np.clip(math.floor(u_), 0, nb - 2)); f = float(np.clip(u_ - j, 0, 1))
        for h in range(nu):
            u = h / (nu - 1) * 2 - 1; wd = (.036 + .100 * ss(0, .9, v)) * k; fo = (math.sin(u * 7.5 + 1.2 * v) * .016 + math.sin(u * 15 + 3) * .005) * k * ss(.0, .35, v); wrap = -abs(u) ** 2 * .040 * (1 - ss(0, .22, v)) * k; G[i, h] = a0 + V(sg * .02, .05, -1.) * L * v + side * u * wd + V(0, 1, 0) * (fo + wrap) + V(0, 0, 1) * (.05 * u * u * v - .02 * u * v) * k
            WW[i, h, B_[j]] = 1 - f; WW[i, h, B_[j + 1]] = f
    p = grid(G, WW); p = p if p.N[:, 1].mean() > 0 else flip(p); o = p.thick(.003 * k, back=True); W.put("veil_" + q, o, mat, 1.0); vv = np.repeat(np.linspace(0, 1, nv), nu); uu = np.abs(np.tile(np.linspace(-1, 1, nu), nv)); t = p.clip(np.maximum(vv - .90, (uu - .86) * .5)); W.put("veilt_" + q, t.push(.0022 * k).thick(.0055 * k, back=True), trim, 1.0)
    for h in range(0, nu, 1): e = G[-1, h]; W.put(f"fr_{q}{h}", lathe(e, (0, 0, -1), [(0, .0028 * k), (.012 * k, .0036 * k), (.030 * k, .0010 * k)], WW[-1, h], 5), trim)
    rng_ = [(-.013, .0), (-.012, .006), (0, .0085), (.012, .006), (.013, .0)]; r = .052 * k; W.put("arml_" + q, lathe(C, ax, [(a * k, r + d * k) for a, d in rng_], W.one("upperarm_" + q), 26), "sil"); stone(W, "armg_" + q, C + nrm(V(sg * .6, -.8, .25) - ax * (V(sg * .6, -.8, .25) @ ax)) * (r + .004 * k), nrm(V(sg * .6, -.8, .25) - ax * (V(sg * .6, -.8, .25) @ ax)), .012 * k, W.one("upperarm_" + q), "sil", "amb")


def aera_painting(W, armed=False):
    """Kael's sister. The same road, twelve times."""
    k = W.k; one = W.one; hd = one("head")
    dyes(iv=("#fff6e6", "linen"), iv2=("#efe2ca", "silk"), un=("#d9ccb6", "linen"), bod=("#c9bfae", "silk"), sil=("#a7aaa9", "metal"), sild=("#6d7072", "metal"), lt=("#6b4527", "leather"), ltd=("#432a18", "leather"), leg=("#4a4540", "wool"), red=("#7a1e1a", "wool"), bk=("#54301f", "leather"), pg=("#d8cdb0", "linen"), tr=("#cdb58a", "silk"), hrw=("#d8d5cf", "silk"))
    surfaces.SURF["grn"] = dict(a=(.05, .22, .14), b=(.02, .10, .07), r=.10); surfaces.SURF["amb"] = dict(a=(.50, .26, .05), b=(.26, .11, .02), r=.10)
    hair_bones(W)
    W.trousers("leg", .9); W.boots("ltd", strap="lt", straps=3, buck="sil", cuff="lt")
    W.sleeves("iv", 1.90, .55, start=.10); W.torso("iv", .013, .0, .085, folds=.7, trim="tr")
    # the gown: an under-skirt, two worked fronts that part when she walks, and a tail behind
    W.skirt("under", "un", W.az + .035 * k, gap=.006, flare=.085, folds=17, depth=.020, tear=.03, follow=.74, nu=76)
    W.skirt("over", "iv", W.az + .060 * k, a0=.50, a1=TAU - .50, gap=.016, flare=.125, folds=15, depth=.034, tear=.05, follow=.66, nu=88, trim="tr")
    for sg, n in ((1, "pnl"), (-1, "pnr")): a0, a1 = sorted((sg * .10, sg * .66)); W.skirt(n, "iv2", W.az + .12 * k, a0=a0, a1=a1, gap=.028, flare=.112, folds=5, depth=.010, tear=.015, follow=.78, nu=15, nv=46, orn=("strip", 0., 1., 0., 1.), trim="tr")
    # bodice: laced leather-lined silk from the ribs to the waist, with a silver bar down the front
    g = W.tor.clip(np.minimum(W.tor.P[:, 2] - W.waist + .02 * k, W.waist + (.168 + .030 * np.cos(np.clip(W.tor.P[:, 0] / (.10 * k), -1, 1) * math.pi)) * k - W.tor.P[:, 2])); W.put("bodice", g.push(.006 * k).thick(.005 * k), "bod", .5); r = g.clip(.010 * k - g.rim_dist()); W.put("bodice_t", r.push(.009 * k).thick(.004 * k), "tr", .6)
    fr = lambda x, z: (lambda K: K[np.argmin((K[:, 0] - x) ** 2 + (K[:, 2] - z) ** 2 + (K[:, 1] > 0) * 9)])(W.tor.P)
    stone(W, "g0", fr(0, W.waist + .185 * k) + V(0, -.016, 0) * k, (0, -1, .12), .021 * k, one("spine_03"), "sil", "grn", 1.55)
    for sg in (-1, 1): stone(W, f"g1{sg}", fr(sg * .070 * k, W.waist + .165 * k) + V(sg * .003, -.013, 0) * k, (sg * .35, -1, .1), .011 * k, one("spine_03"), "sil", "grn", 1.2)
    for i, (x, z, L) in enumerate(((-.070, .150, .05), (.070, .150, .05), (0, .150, .075), (-.036, .150, .035), (.036, .150, .035))): drop(W, f"bd{i}", fr(x * k, W.waist + z * k) + V(0, -.017, 0) * k, L * k, one("spine_02"))
    for sg in (-1, 1): a, b_ = fr(sg * .068 * k, W.waist + .16 * k), fr(0, W.waist + .165 * k); t = np.linspace(0, 1, 13)[:, None]; pts = a * (1 - t) + b_ * t + V(0, -.018 * k, 0) - V(0, 0, .030 * k) * np.sin(t * math.pi); beads(W, f"sw{sg}", pts, .0026 * k, "sil", one("spine_03"))
    # necklace and collar chain
    q = np.linspace(-1.9, 1.9, 60); K = W.tor.P; pts = np.array([V(math.sin(a) * .073 * k, W.nc[1] - math.cos(a) * .066 * k, W.nz - (.004 + .040 * max(0, math.cos(a)) ** 1.5) * k) for a in q]); bd = W.b.P[(W.b.head < .6) & (W.b.arm["l"] + W.b.arm["r"] < .3)]; bn = W.b.N[(W.b.head < .6) & (W.b.arm["l"] + W.b.arm["r"] < .3)]
    def snug(p, d): i = np.argmin(((bd - p) ** 2).sum(1)); return p + bn[i] * max(0, d * k - (p - bd[i]) @ bn[i])
    beads(W, "neck", np.array([snug(p, .005) for p in pts]), .0032 * k, "sil", W.mix({"spine_03": .55, "neck_01": .45}))
    for i, a in enumerate((-.75, -.38, 0, .38, .75)): p = snug(V(math.sin(a) * .073 * k, W.nc[1] - math.cos(a) * .066 * k, W.nz - (.006 + .040 * math.cos(a) ** 1.5) * k), .006); drop(W, f"nk{i}", p, (.030 - .016 * abs(a)) * k, one("spine_03"), gem="grn" if i == 2 else None)
    # shoulders: two light plates each, engraved
    for q_ in "lr": W.pauldron(q_, "sild", "sil", size=.80, lames=2, flare=.10); veil(W, q_, "iv2", "tr")
    # the belt, and what is on it
    W.belt("lt", .036, gap=.024); cs, sd, w = W.belt_ring; W.belt("ltd", .008, z=W.waist + .042 * k, gap=.028, name="b2"); W.belt("ltd", .008, z=W.waist - .024 * k, gap=.028, name="b3"); W.belt_ring = (cs, sd, w)
    stone(W, "gb", cs[0] + sd[0] * .012 * k, sd[0], .022 * k, w, "sil", "amb", 1.35)
    for i in (5, 59): c = cs[i] + sd[i] * .010 * k; t = np.cross([0, 0, 1.], sd[i]); ring = [c + (t * math.cos(a) + V(0, 0, 1) * math.sin(a)) * .021 * k for a in np.linspace(0, TAU, 21)]; W.put(f"rg{i}", tube(ring, .0040 * k, w, 6, cap=False), "sil")
    stone(W, "gs", cs[9] + sd[9] * .010 * k, sd[9], .014 * k, w, "sil", "grn", 1.2)
    for i, (a, b_, dp) in enumerate(((3, 11, .075), (2, 13, .130), (61, 54, .085))):
        A, B = cs[a] + sd[a] * .014 * k, cs[b_] + sd[b_] * .014 * k; pts = []
        for t in np.linspace(0, 1, 34): p = A * (1 - t) + B * t - V(0, 0, dp * k * 4 * t * (1 - t)); an = math.atan2(p[0], -p[1]); rr = max(math.hypot(p[0], p[1]), W.hull(an, p[2]) + .066 * k); pts.append(V(math.sin(an) * rr, -math.cos(an) * rr, p[2]))
        beads(W, f"bc{i}", np.array(pts), .0030 * k, "sil", w)
    for i, (a, L) in enumerate(((1, .10), (6, .16), (62, .12))): drop(W, f"bp{i}", cs[a] + sd[a] * .020 * k - V(0, 0, .025 * k), L * k, w, gem="grn" if i == 1 else None)
    z = V(0, 0, 1.)
    for i, (a, s_) in enumerate(((12, 1.), (52, .92))):      # pouches
        o = sd[a]; t = np.cross(z, o); c = cs[a] + o * .038 * k - z * .078 * k; ww = W.mix({"pelvis": .85, "thigh_l" if o[0] > 0 else "thigh_r": .15}); W.put(f"po{i}", box(c, t, z, o, .046 * k * s_, .054 * k * s_, .024 * k, ww, .30), "lt"); W.put(f"pf{i}", box(c + z * .026 * k + o * .004 * k, t, z, o, .048 * k * s_, .032 * k * s_, .025 * k, ww, .28), "ltd"); W.put(f"ps{i}", dome(c + o * .030 * k, t, z, o, .008 * k, .006 * k, ww, 10, 3), "sil")
    a = 43; o = sd[a]; t = np.cross(z, o); c = cs[a] + o * .036 * k - z * .105 * k; ww = W.mix({"pelvis": .8, "thigh_r": .2}); W.put("book", box(c, t, z, o, .056 * k, .078 * k, .019 * k, ww, .15), "bk"); W.put("pages", box(c - z * .003 * k, t, z, o, .0575 * k, .072 * k, .014 * k, ww, .1), "pg"); [W.put(f"bs{i}", box(c + t * x * k, t, z, o, .005 * k, .080 * k, .021 * k, ww, .2), "lt") for i, x in enumerate((-.030, .030))]
    W.sash("red", -1, .40)      # a strip of a cape, at the hip
    # wrists
    for q_, sg in (("l", 1), ("r", -1)):
        ax = nrm(W.b.wr[q_] - W.b.el[q_]); C = W.b.wr[q_]; w_ = one("lowerarm_" + q_)
        for i, (d, r, m_) in enumerate(((-.022, .0315, "sil"), (-.034, .0325, "sil"), (-.050, .034, "ltd"))): W.put(f"br{q_}{i}", lathe(C + ax * d * k, ax, [(-.0045 * k, r * k), (-.003 * k, (r + .004) * k), (.003 * k, (r + .004) * k), (.0045 * k, r * k)], w_, 20), m_)
        stone(W, "brg" + q_, C - ax * .034 * k + nrm(V(sg * .7, -.6, .4) - ax * (V(sg * .7, -.6, .4) @ ax)) * .036 * k, nrm(V(sg * .7, -.6, .4) - ax * (V(sg * .7, -.6, .4) @ ax)), .009 * k, w_, "sil", "grn", 1.1)
    W.hands("skin_body", 1.86)
    circlet(W)
    if armed: surfaces.SURF["iron_"] = surfaces.SURF["wornsteel"]; W.sword("iron_", "iron_", "ltd", .84 * k, .024 * k, cross=.10 * k, hilt=.16 * k, pommel=.019 * k, tip=.12)

def circlet(W):
    k = W.k; hd = W.one("head")
    # circlet: a chain over the hair, a worked piece on the brow
    hr = W.hr; bv = BVHTree.FromPolygons([tuple(p) for p in W.b.P], [f for f in W.b.faces if (W.b.head[f] > .5).all()])
    def onhead(a, h, d): o = V(math.sin(a), -math.cos(a), 0); p = V(0, W.hc[1], W.ez + h * k); hit = bv.ray_cast(Vector(p + o * .3), Vector(-o)); return V(*hit[0]) + o * d * k
    cz = lambda a: .058 + .020 * (1 - math.cos(a)) * .5
    beads(W, "circ", np.array([onhead(a, cz(a), .006 + .011 * ss(.6, 1.2, abs(a))) for a in np.linspace(-math.pi, math.pi, 96)]), .0029 * k, "sil", hd)
    p0 = onhead(0, .058, .004); stone(W, "cg", p0, (0, -1, .10), .0066 * k, hd, "sil", "grn", 1.6); drop(W, "cgd", p0 + V(0, -.002, -.010) * k, .001 * k, hd)
    for sg in (-1, 1):
        for i, (a, s_) in enumerate(((.20, 1.), (.36, .8))): p = onhead(sg * a, cz(a) + .001, .005); W.put(f"cl{sg}{i}", blade(p - V(sg * .012 * s_, 0, -.004) * k, (sg * 1., .15 + a * .5, -.12), (0, 0, 1.), .030 * k * s_, .0065 * k * s_, .0022 * k, hd, .6), "sil")
        e = V(sg * .0765 * k, W.hc[1] - .004 * k, W.ez - .035 * k); e2 = W.b.P[(W.b.head > .5) & (np.abs(W.b.P[:, 2] - (W.ez - .034 * k)) < .008 * k) & (np.sign(W.b.P[:, 0]) == sg)]; e = e2[np.argmax(np.abs(e2[:, 0]))] + V(sg * .002, 0, 0); drop(W, f"er{sg}", e, .034 * k, hd, gem="grn"); drop(W, f"es{sg}", e + V(0, .004 * k, 0), .020 * k, hd)
        for i in range(2): A, B = onhead(sg * 1.05, .066, .016), onhead(sg * 2.5, .02 + .02 * i, .026); tt = np.linspace(0, 1, 30); beads(W, f"hc{sg}{i}", np.array([(lambda p: onhead(math.atan2(p[0], -(p[1] - W.hc[1])), (p[2] - W.ez) / k, .020))(A * (1 - t) + B * t - V(0, 0, (.018 + .016 * i) * k * 4 * t * (1 - t))) for t in tt]), .0023 * k, "sil", hd)

def aera(W, armed=False):
    """Kael's sister, in the white and gold gown (the owner's painting gave the collar, the armlets, the long pointed sleeves,
    the chains and the panels; here they are worn over a whole dress, closed at the throat and down to the ankle)."""
    import ornament, ornament_aera
    k = W.k; one = W.one; z = V(0, 0, 1.); surfaces.SHEET = surfaces.SHEET.replace("ornament.png", "ornament_aera.png"); ornament.CELLS.update(ornament_aera.CELLS)
    silk = lambda a, b, r=.52: dict(a=a, b=b, r=r, weave=1700, wd=.00007, crisp=1)
    surfaces.SURF.update(iv=silk((.74, .71, .66), (.60, .57, .52)), iv2=silk((.80, .77, .72), (.66, .63, .58), .46), un=silk((.70, .67, .62), (.56, .53, .48), .56), sil=dict(a=(.74, .47, .17), b=(.40, .22, .07), r=.30, m=1, wear=(.98, .76, .38), w=.7), tr=dict(a=(.60, .37, .12), b=(.34, .19, .06), r=.36, m=1, wear=(.95, .70, .34), w=.5))
    dyes(cin=("#b9935a", "silk"), lt=("#8a6a48", "leather"), ltd=("#d8cdb8", "leather"), leg=("#b9b0a0", "wool"), red=("#7a1e1a", "wool"), bk=("#54301f", "leather"), pg=("#d8cdb0", "linen"))
    surfaces.SURF["grn"] = dict(a=(.008, .23, .25), b=(.002, .09, .12), r=.10)
    hair_bones(W); W.trousers("leg", .9); W.boots("ltd", strap="tr", straps=3, buck="sil", cuff="tr")
    W.sleeves("iv", 1.90, .10, start=.08, trim="tr"); W.torso("iv", .0150, .030, .0, folds=.18)
    def plan(o, zlo, zhi, half): return np.stack(OUVc("aspray", .5 + np.arctan2(o.P[:, 0], np.abs(o.P[:, 1] - W.ny) + .06 * k) * .13 * k / half * .5, (o.P[:, 2] - zlo) / (zhi - zlo)), 1)
    from ornament import uv as OUVc
    o_, m_, k_, _ = W.out["torso"]; W.out["torso"] = (o_, m_, .6, plan(o_, W.waist + .02 * k, W.shz + .10 * k, .155 * k))
    pip = W.tor.clip(np.minimum(.0055 * k - W.tor.rim_dist(lambda q: (np.abs(q[:, 0]) > .12 * k) & (q[:, 2] > W.waist + .10 * k)), 1)); W.put("piping", pip.push(.0032 * k).thick(.003 * k), "tr", .8)
    # skirts: a full one to the ankle, a cut-away one over it with a worked hem, then the two long panels
    W.skirt("under", "un", W.az + .035 * k, gap=.002, flare=.022, folds=17, depth=.005, tear=0., follow=.80, nu=76, split=.16)
    nu, nv, reps = 97, 30, 6; zb = W.az + .055 * k; p = W.skirt("over", "iv", zb, a0=.36, a1=TAU - .36, gap=.012, flare=.062, folds=13, depth=.014, tear=0., follow=.86, nu=nu, nv=nv, trim="tr", split=.16); o = p.thick(.004 * k, back=True)
    j_ = np.tile(np.arange(nu), nv); u_ = 1 - np.abs((j_ / (nu - 1) * reps * 2) % 2 - 1); v_ = 1 - np.repeat(np.linspace(0, 1, nv), nu); r = np.zeros((len(o.P), 2)); r[:nu * nv] = np.stack(OUVc("ahem", u_, v_ / .24), 1); W.out["over"] = (o, "iv", 1.0, r)
    for n, mid, half, bot, gap in (("pnf", 0., .42, .10, .025), ("pnb", math.pi, .40, .085, .015)):
        nu, nv = 19, 44; p = W.skirt(n, "iv2", W.az + bot * k, a0=mid - half, a1=mid + half, gap=gap, flare=.060, folds=4, depth=.007, tear=0., follow=.84, nu=nu, nv=nv, split=.16); U = np.abs(np.tile(np.linspace(-1, 1, nu), nv)); Q = np.repeat(np.linspace(0, 1, nv), nu)
        p.P[:, 2] -= ((1 - U) * .070 - .012) * k * ss(.72, 1., Q); p = Shell(p.P, p.W, p.faces, p.B, p.X); o = p.thick(.004 * k, back=True); W.out[n] = (o, "iv2", 1.0, gridorn(o, "apanel", nu, nv, .04, .96, .035, 1.)); w = .026 * k; L = W.waist - W.az
        t = p.clip(np.maximum((Q - (1 - w / L)) * L, (U - .93) * .12 * k)); W.put(n + "_t", t.push(.0025 * k).thick(.004 * k), "tr", .8)
    # girdle: gold-edged silk from the ribs to a point below the waist
    T = W.tor; an = np.arctan2(T.P[:, 0], -(T.P[:, 1] - W.ny)); lo = W.waist + .085 * k; hi = W.waist + (.150 + .030 * np.cos(np.clip(an * 1.4, -math.pi, math.pi))) * k; g = T.clip(np.minimum(T.P[:, 2] - lo, hi - T.P[:, 2])); g = g.push(.006 * k); W.put("bodice", g.thick(.005 * k), "iv2", .6); r = g.clip(.0085 * k - g.rim_dist()); W.put("bodice_t", r.push(.003 * k).thick(.004 * k), "tr", .7)
    for x in (-.085, -.045, .045, .085): c_ = g.clip(.0026 * k - np.abs(g.P[:, 0] - x * k * (1 + .35 * (g.P[:, 2] - W.waist) / (.12 * k)))); c_ = c_.clip(np.where(c_.N[:, 1] < 0, 1., -1.)); W.put(f"bone{x}", c_.push(.003 * k).thick(.003 * k), "tr", 1.0)
    fr = lambda x, h: (lambda K: K[np.argmin((K[:, 0] - x) ** 2 + (K[:, 2] - h) ** 2 + (K[:, 1] > 0) * 9)])(T.P)
    def tear(name, c, n, up, r, w, tall=.75, rim=1.30, gem="grn"):
        """A drop-shaped stone in a gold cup; its point lies along up."""
        n = nrm(V(*n)); up = V(*up); up = nrm(up - n * (up @ n)); rf = np.cross(up, n); wp = lambda a, i: 1 + tall * max(0, math.sin(a)) ** 4
        s1 = lathe(c, n, [(-.3 * r, r * rim), (.12 * r, r * (rim + .06)), (.38 * r, r * (rim - .10)), (.32 * r, r * .95), (0, r * .92)], w, 24, rf, wp); W.put(name, s1, "sil"); W.put(name + "g", lathe(c, n, [(-.05 * r, r * .95), (.26 * r, r * .88), (.50 * r, r * .55), (.58 * r, .0004)], w, 20, rf, wp), gem)
    # collar: a tall gold band round the throat, opening in seven petals over the shoulders and breast, a stone in each
    bd_ = (W.b.head < .75) & (W.b.arm["l"] + W.b.arm["r"] < .6); fs = [f for f in W.b.faces if bd_[f].all()]; bv = BVHTree.FromPolygons([tuple(q) for q in W.b.P], fs); tv = BVHTree.FromPolygons([tuple(q) for q in T.P], T.faces); wn = W.mix({"spine_03": .45, "neck_01": .55}); ws = one("spine_03")
    na, nh = 48, 9; G = np.zeros((nh, na, 3)); WW = np.zeros((nh, na, len(W.nm))); z0, z1 = W.nz - .018 * k, W.nz + .052 * k
    for i in range(nh):
        v = i / (nh - 1)
        for a_ in range(na):
            a = a_ / na * TAU; d = V(math.sin(a), -math.cos(a), 0); h = z0 + (z1 - z0) * v + (.020 * v - .012 * (1 - v)) * k * -math.cos(a); c0 = V(0, W.ny + .010 * k + .012 * k * v * -1, h); rr = .055 * k
            for tree in (bv, tv):
                hit = tree.ray_cast(Vector(c0 + d * .13 * k), Vector(-d)); rr = max(rr, np.linalg.norm(V(*hit[0]) - c0) if hit[0] and (V(*hit[0]) - c0) @ d > 0 else 0)
            rr = min(rr, .105 * k); fl = .0035 * abs(math.sin(a * 7 / 2)) ** 3; G[i, a_] = c0 + d * (rr + (.010 + .012 * v ** 3 + .010 * (1 - v) ** 2 - fl) * k); WW[i, a_] = wn
    for _ in range(2): G = .5 * G + .25 * (np.roll(G, 1, 1) + np.roll(G, -1, 1))
    c_ = grid(G, WW, True); q0 = c_.P - V(0, W.ny, 0); c_ = c_ if (c_.N * q0 * V(1, 1, 0)).sum() > 0 else flip(c_); W.put("collar", c_.thick(.004 * k, back=True), "sil"); W.put("collar_lip", tube(np.concatenate([G[-1], G[-1][:1]]), .0030 * k, wn, 6, cap=False), "sil")
    for n_, (a, L, hw) in enumerate(((0, .092, .031), (.72, .078, .028), (-.72, .078, .028), (1.38, .066, .027), (-1.38, .066, .027), (2.15, .058, .030), (-2.15, .058, .030), (2.85, .055, .026), (-2.85, .055, .026))):
        ia = int(round((a % TAU) / TAU * na)) % na; b0 = G[1, ia]; dr = V(math.sin(a), -math.cos(a), 0); tn = V(math.cos(a), math.sin(a), 0); nu, nv = 13, 14; Gp = np.zeros((nv, nu, 3)); cl = [b0.copy()]; cur = b0.copy(); di = nrm(dr * .8 + V(0, 0, -.6))
        for i in range(1, nv): q = cur + di * L * k / (nv - 1); h = tv.find_nearest(Vector(q)); hp, hn = V(*h[0]), V(*h[1]); hn = hn if hn @ (dr + z * .5) > 0 else -hn; q = q if (q - hp) @ hn > .0075 * k and i < 3 else hp + hn * .0075 * k; di = nrm(q - cur); di = nrm(di * .7 + nrm(dr * .35 - z) * .3); cl.append(q); cur = q
        for i in range(nv):
            v = i / (nv - 1); wd = hw * k * (.62 + .38 * ss(0, .6, v)) * math.sqrt(max(.0, 1 - max(0, (v - .62) / .38) ** 2)) + .0006 * k
            for h_ in range(nu):
                u = h_ / (nu - 1) * 2 - 1; q = cl[i] + tn * u * wd; h = tv.find_nearest(Vector(q)); hp, hn = V(*h[0]), V(*h[1]); hn = hn if hn @ (dr + z * .5) > 0 else -hn; lift = (.0085 + .0050 * (1 - u * u) + (.002 if n_ % 2 == 0 else 0)) * k; Gp[i, h_] = q + hn * max(0, lift - (q - hp) @ hn) if i > 1 else q
        e_ = grid(Gp, np.repeat(ws[None], nu * nv, 0).reshape(nv, nu, -1)); e_ = e_ if (e_.N @ (dr + z)).mean() > 0 else flip(e_); W.put(f"petal{n_}", e_.thick(.004 * k, back=True), "sil"); rimp = np.concatenate([Gp[2:, 0], Gp[::-1][:-2, -1]]); W.put(f"petalr{n_}", tube(rimp, .0021 * k, ws, 6, cap=False), "tr")
        ic = int(nv * .66); mid = Gp[ic, nu // 2]; nn = nrm(np.cross(Gp[ic, -1] - Gp[ic, 0], Gp[ic + 1, nu // 2] - Gp[ic - 1, nu // 2])); nn = nn if nn @ (dr + z * .5) > 0 else -nn; tear(f"pg{n_}", mid + nn * .002 * k, nn, Gp[1, nu // 2] - mid, (.0098 if n_ == 0 else .0078) * k, ws)
        if n_ == 0: tip = Gp[-1, nu // 2]
    # the brooch at the breastbone, hung from the middle petal; chains from it to the girdle; the great clasp over the front panel
    b0 = fr(0, W.waist + .180 * k) + V(0, -.012, 0) * k; tear("bro", b0, (0, -1, .12), z, .0150 * k, one("spine_03")); t = np.linspace(0, 1, 26)[:, None]; hang_ = tip * (1 - t) + (b0 + V(0, 0, .026 * k)) * t; hang_ = np.array([V(q[0], min(q[1], fr(q[0], q[2])[1] - .006 * k), q[2]) for q in hang_]); beads(W, "brc", hang_, .0026 * k, "sil", one("spine_03"))
    for i, a in enumerate((-1.25, -.68, .68, 1.25)): d = V(math.sin(a), 0, -math.cos(a)); q = b0 + d * .032 * k; q[1] = fr(q[0], q[2])[1] - .010 * k; tear(f"brt{i}", q, (d[0] * .3, -1, .1), -d, .0062 * k, one("spine_03"))
    def ring_r(a, h): return W.hull(a, h) + .024 * k
    for sg in (-1, 1):
        for i, (dp, zz) in enumerate(((.050, .100), (.090, .088))):
            pts = []
            for t in np.linspace(0, 1, 46): a = sg * (.10 + 1.45 * t); h = W.waist + (.150 * (1 - t) + zz * .55 * t) * k - dp * k * 4 * t * (1 - t) * .55; pts.append(V(math.sin(a), -math.cos(a), 0) * (ring_r(a, h) - .002 * k) + z * h)
            beads(W, f"wc{sg}{i}", np.array(pts), .0028 * k, "sil", W.mix({"spine_01": .6, "spine_02": .4}))
    cz = lambda p, up, dn: np.minimum(p[:, 2] - (W.waist + dn * k), W.waist + (up + .016 * np.exp(-(p[:, 0] / (.05 * k)) ** 2) * (p[:, 1] < W.ny)) * k - p[:, 2]); ci = T.clip(cz(T.P, .112, .010)); ci = ci.smooth(4) if hasattr(ci, "smooth") else ci; W.put("cinch", ci.push(.0145 * k).thick(.006 * k), "cin", .9); re_ = ci.clip(.0065 * k - ci.rim_dist()); W.put("cinch_t", re_.push(.0175 * k).thick(.005 * k), "sil", .9)
    for x in (-.105, -.062, .062, .105): c_ = ci.clip(.0030 * k - np.abs(ci.P[:, 0] - x * k)); W.put(f"cinchb{x}", c_.push(.0172 * k).thick(.003 * k), "tr", 1.0)
    W.belt("sil", .011, gap=.019); cs, sd, w = W.belt_ring
    q = cs[0] + sd[0] * .012 * k - z * .026 * k; tear("clasp", q, (0, -1, .05), z, .0215 * k, w, .8)
    for i, a in enumerate((-1.95, -1.15, 1.15, 1.95)): d = V(math.sin(a), 0, math.cos(a)); tear(f"cla{i}", q + d * .044 * k + V(0, .004 * k, 0), (d[0] * .25, -1, .05), d, .0095 * k, w)
    for i, a in enumerate((-.75, -.35, 0., .35, .75)): d = V(math.sin(a), 0, math.cos(a)); q2 = q + d * .075 * k; q2[1] = -W.hull(math.atan2(q2[0], -q2[1]), q2[2]) - .026 * k; tear(f"clr{i}", q2, (d[0] * .3, -1, .05), d, .0060 * k, w)
    for i, dx in enumerate((-.022, 0, .022)): drop(W, f"cd{i}", q + V(dx, -.004, -.034 - .006 * (i == 1)) * k, (.040 + .030 * (i == 1)) * k, w, gem="grn")
    for i, (a, b_, dp) in enumerate(((4, 16, .070), (4, 16, .115), (60, 48, .070), (60, 48, .115))):      # doubled chains over each hip
        A, B = cs[a] + sd[a] * .010 * k, cs[b_] + sd[b_] * .010 * k; aa, ab = (math.atan2(q_[0], -q_[1]) for q_ in (A, B)); pts = []
        for t in np.linspace(0, 1, 60): a_ = aa + (ab - aa) * t; h = A[2] * (1 - t) + B[2] * t - dp * k * 4 * t * (1 - t); rr = W.hull(a_, h) + (.034 + .08 * max(0, W.waist - h)) * k; pts.append(V(math.sin(a_) * rr, -math.cos(a_) * rr, h))
        beads(W, f"bc{i}", np.array(pts), .0030 * k, "sil", w)
    for q_ in "lr": bell(W, q_, "iv2", "tr", tear)
    a = 43; o = sd[a]; t = np.cross(z, o); c = cs[a] + o * .030 * k - z * .105 * k; ww = W.mix({"pelvis": .8, "thigh_r": .2}); W.put("book", box(c, t, z, o, .056 * k, .078 * k, .019 * k, ww, .15), "bk"); W.put("pages", box(c - z * .003 * k, t, z, o, .0575 * k, .072 * k, .014 * k, ww, .1), "pg"); [W.put(f"bs{i}", box(c + t * x * k, t, z, o, .005 * k, .080 * k, .021 * k, ww, .2), "lt") for i, x in enumerate((-.030, .030))]
    W.belt_ring = ([c_ + s_ * .016 * k for c_, s_ in zip(cs, sd)], sd, w); W.sash("red", -1, .40); W.belt_ring = (cs, sd, w)      # a strip of a cape, at the hip
    for q_, sg in (("l", 1), ("r", -1)):      # bracers over the tight sleeve
        ax = nrm(W.b.wr[q_] - W.b.el[q_]); C = W.b.wr[q_]; w_ = one("lowerarm_" + q_); fr_ = nrm(V(sg * .7, -.6, .4) - ax * (V(sg * .7, -.6, .4) @ ax))
        W.put("brc" + q_, lathe(C - ax * .045 * k, ax, [(-.027 * k, .0385 * k), (-.026 * k, .0425 * k), (-.020 * k, .0405 * k), (.012 * k, .0365 * k), (.018 * k, .0385 * k), (.019 * k, .0350 * k)], w_, 28), "sil")
        for i, d in enumerate((-.082, -.018)): W.put(f"br{q_}{i}", lathe(C + ax * d * k, ax, [(-.003 * k, (.039 - .005 * i) * k), (0, (.0435 - .006 * i) * k), (.003 * k, (.039 - .005 * i) * k)], w_, 24), "tr")
        tear("brg" + q_, C - ax * .050 * k + fr_ * .0405 * k, fr_, -ax, .0090 * k, w_)
    W.hands("skin_body", 1.86); circlet(W)
    if armed: surfaces.SURF["iron_"] = surfaces.SURF["wornsteel"]; W.sword("iron_", "iron_", "lt", .84 * k, .024 * k, cross=.10 * k, hilt=.16 * k, pommel=.019 * k, tip=.12)


def bell(W, q, mat, trim, tear):
    """The over-sleeve: silk caught in a gold armlet, falling behind the arm to a long point, on five bones of its own."""
    b, k = W.b, W.k; sg = 1 if q == "l" else -1; ax = nrm(b.el[q] - b.sh[q]); C = b.sh[q] + ax * np.linalg.norm(b.el[q] - b.sh[q]) * .58; per = lambda v: nrm(V(*v) - ax * (V(*v) @ ax)); bk = per((sg * .30, .95, 0)); r0 = .054 * k; a0 = C + bk * r0; L = .70 * k; nb = 5; fall = V(sg * .03, .02, -1.); J = [a0 + fall * L * i / nb for i in range(nb + 1)]
    B_ = [bone(W, f"x_v{q}_{i}", J[i], J[i + 1], f"x_v{q}_{i - 1}" if i else "upperarm_" + q) for i in range(nb)]; N_ = len(W.nm) + 23 + 10; nu, nv = 25, 26; G = np.zeros((nv, nu, 3)); WW = np.zeros((nv, nu, N_)); side = nrm(V(sg * .80, -.38, 0)); cr = nrm(np.cross(ax, bk))
    cr = cr if cr @ side > 0 else -cr
    for i in range(nv):
        v = i / (nv - 1)
        for h in range(nu):
            u = h / (nu - 1) * 2 - 1; Lu = L * (1 - .50 * abs(u) ** 1.1); s = v * Lu; g = s / L; th = u * 1.9; top = C + (bk * math.cos(th) + cr * math.sin(th)) * r0      # round the arm at the armlet, opening flat as it falls
            wd = (.044 + .082 * ss(0, .55, g)) * k; fo = (math.sin(u * 6.5 + 1.2 * v) * .014 + math.sin(u * 13 + 3) * .004) * k * ss(.05, .4, g); low = a0 + fall * s + side * u * wd + V(0, 1, 0) * fo; e = ss(0, .30, g); G[i, h] = (top + V(0, 0, -s)) * (1 - e) + low * e
            j_ = g * nb - .5; j = int(np.clip(math.floor(j_), 0, nb - 2)); f = float(np.clip(j_ - j, 0, 1)); hold = 1 - ss(0, .10, g); WW[i, h, B_[j]] = (1 - f) * (1 - hold); WW[i, h, B_[j + 1]] = f * (1 - hold); WW[i, h, W.nm.index("upperarm_" + q) if hasattr(W.nm, "index") else W.I["upperarm_" + q]] = hold
    p = grid(G, WW); p = p if p.N[:, 1].mean() > 0 else flip(p); o = p.thick(.003 * k, back=True); Y = np.zeros((len(o.P), 2)); n = nu * nv; uu = np.tile(np.linspace(-1, 1, nu), nv); vv = np.repeat(np.linspace(0, 1, nv), nu); from ornament import uv as OUVc; dp = (a0[2] - p.P[:, 2]) / L; X_ = (p.P - a0) @ side; m = np.stack(OUVc("aknot", .5 + X_ / (.225 * k), 1 - (dp - .14) / .62), 1); Y[:n] = m; Y[n:2 * n] = m; W.put("veil_" + q, o, mat, 1.0, Y)
    t = p.clip(np.maximum(vv - (1 - .024 / .6), (np.abs(uu) - .935) * .6)); W.put("veilt_" + q, t.push(.0020 * k).thick(.0050 * k, back=True), trim, 1.0); w = W.one("upperarm_" + q)
    W.put("arml_" + q, lathe(C, ax, [(-.0225 * k, r0 - .003 * k), (-.0225 * k, r0 + .005 * k), (-.018 * k, r0 + .0085 * k), (-.013 * k, r0 + .0045 * k), (.013 * k, r0 + .0045 * k), (.018 * k, r0 + .0085 * k), (.0225 * k, r0 + .005 * k), (.0225 * k, r0 - .003 * k)], w, 32), "sil")
    for i, d in enumerate(((sg * .75, -.75, .2), (sg * .95, .35, .2), (sg * -.35, -.95, 0))): d = per(d); tear(f"armg_{q}{i}", C + d * (r0 + .003 * k), d, -ax, .0105 * k, w, .45)


# ================================================================================================ how she moves
LIB = ["Idle_Loop", "Idle_Talking_Loop", "Idle_FoldArms_Loop", "Idle_No_Loop", "Walk_Loop", "Walk_Formal_Loop", "Jog_Fwd_Loop", "Fixing_Kneeling", "Interact", "Hit_Chest", "Hit_Knockback", "Sword_Idle", "Yes", "Crouch_Idle_Loop", "Sprint_Loop"]
sm = lambda a, b, t: float(ss(a, b, t))


def lead(M, SP):
    """Her own clips, on top of what everyone has. All hers begin with A."""
    folk(M, SP); M.load(LIB); k = M.k; T = lambda p, n, ax, d: M.turn(p, n, ax, d); X, Y, Z = (1, 0, 0), (0, 1, 0), (0, 0, 1)
    br = lambda t, s=1.: math.sin(t * TAU / 3.4) * s
    def at(p, x, y, z): lo = p["loc"]; return (x * k + lo.x, y * k + lo.y, z * k + lo.z)
    def arm(p, q, pos, fing, up, w=1., pole=None): R = palm_hand(M, q, fing, up); sg = 1 if q == "l" else -1; return M.reach(p, ("arm", q), M.palm(q, at(p, *pos), R), pole or (sg * .8, .5, -1), R, w)
    def base(p, t, hip=1., still=True):
        if still: M.stand(p, wide=.075, turn=6)
        p["loc"].x += .016 * k * hip; T(p, "pelvis", Y, 2.2 * hip); T(p, "spine_02", Y, -2.6 * hip); T(p, "neck_01", X, -5); T(p, "head", X, -5); T(p, "spine_02", X, br(t, .9)); return p
    I = [(0, "Idle_Loop", 0), (3.4, "Idle_Loop", 75), (6.8, "Idle_Loop", 0)]
    def idle(p, t):
        base(p, t, .7 + .5 * math.sin(t / 6.8 * TAU)); u = t / 6.8 * TAU; T(p, "head", Z, 7 * math.sin(u) ** 3); w = .85
        arm(p, "r", (-.105, -.185, .985), (.75, -.55, -.25), (0, .4, 1), w); arm(p, "l", (.060, -.205, 1.005), (-.85, -.40, -.15), (0, .3, 1), w); return p      # one hand over the other, at the belt
    M.clip("AIdle", I, idle, loop=True, step=3, xf=.05)
    def walk(p, t): T(p, "neck_01", X, -4); T(p, "head", X, -4); T(p, "clavicle_l", Y, 2); return p
    nw = len(M.C["Walk_Formal_Loop"]) - 1; M.clip("AWalk", [(0, "Walk_Formal_Loop", 0), (nw / 30, "Walk_Formal_Loop", nw)], walk); nr = len(M.C["Jog_Fwd_Loop"]) - 1; M.clip("ARun", [(0, "Jog_Fwd_Loop", 0), (nr / 30, "Jog_Fwd_Loop", nr)], lambda p, t: T(p, "spine_01", X, 5))
    for n, sg in (("ATurnL", 1), ("ATurnR", -1)):      # head, then shoulders, then the feet; the game turns the body
        def tn(p, t, sg=sg):
            base(p, t, .5); e = sm(0, .28, t) * (1 - sm(.55, 1.0, t)); f = sm(.12, .5, t) * (1 - sm(.7, 1.1, t)); T(p, "head", Z, sg * 26 * e); T(p, "neck_01", Z, sg * 10 * e); T(p, "spine_02", Z, sg * 12 * f)
            for q, a, b in (("l" if sg > 0 else "r", .20, .62), ("r" if sg > 0 else "l", .50, 1.0)):
                h = math.sin(np.clip((t - a) / (b - a), 0, 1) * math.pi)
                if h > 0: fo = M.fk(p)["foot_" + q].translation; M.reach(p, ("leg", q), (fo.x, fo.y, fo.z + .055 * k * h), (.1, -1, 0))
            return p
        M.clip(n, [(0, "Idle_Loop", 0), (1.2, "Idle_Loop", 36)], tn, step=2)
    def speak(p, t):      # small hands; the left does most of it, the right stays near the book
        base(p, t, .6); u = t / 6. * TAU; g = .5 + .5 * math.sin(u - .8); h = max(0, math.sin(u * 2 + .5)); T(p, "head", Z, 6 * math.sin(u * 2)); T(p, "head", Y, 4 * math.sin(u + 1)); T(p, "spine_03", Z, 4 * math.sin(u))
        arm(p, "l", (.17 + .05 * g, -.26 - .06 * h, 1.05 + .10 * h), (-.10 + .3 * g, -1, .15), (-.35, .15, 1), .95); arm(p, "r", (-.150, -.15 - .04 * g, 1.00 + .02 * h), (.55, -.70, -.2), (.2, .4, 1), .9); return p
    M.clip("ASpeak", [(0, "Idle_Loop", 0), (3., "Idle_Loop", 70), (6., "Idle_Loop", 0)], speak, loop=True, step=2, xf=.05)
    def reach(p, t):      # a hand out to his face, stopped just short of it
        base(p, t, .5); e = sm(.25, 1.5, t); hold = e * (1 + .0); tr = math.sin(t * 21) * .0035 * e; T(p, "spine_01", X, 5 * e); T(p, "spine_03", Z, 7 * e); T(p, "head", Y, -5 * e); arm(p, "r", (-.12 + .05 * e + tr, -.16 - .37 * e, .95 + .53 * e + tr), (.10, -1., .22 * e - .3 * (1 - e)), (.75 * e, .1, 1 - .5 * e), sm(0, .5, t)); arm(p, "l", (.075, -.19, 1.02 + .06 * e), (-.8, -.45, .3), (0, .5, 1), .8 * sm(0, .6, t)); return p
    M.clip("AReach", [(0, "Idle_Loop", 0), (3.2, "Idle_Loop", 75)], reach, step=2)
    def weep(p, t):       # she turns it into her hands
        base(p, t, .2); e = sm(.1, 1.1, t); sob = max(0, math.sin(t * 7.4)) * max(0, math.sin(t * 1.55)) * e; T(p, "spine_01", X, 7 * e + 1.5 * sob); T(p, "spine_02", X, 8 * e + 2.5 * sob); T(p, "spine_03", X, 7 * e); T(p, "neck_01", X, 12 * e); T(p, "head", X, 16 * e - 3 * sob)
        for q, sg in (("l", 1), ("r", -1)): T(p, "clavicle_" + q, Y, -sg * (5 * e + 4 * sob)); H = M.fk(p)["head"].translation; lo = p["loc"]; f = rot3(M.fk(p)["head"] @ M.rest["head"].inverted()); c = H + f @ Vector((sg * .040 * k, -.128 * k, .050 * k)); R = palm_hand(M, q, f @ Vector((-sg * .30, .10, 1)), f @ Vector((-sg * .15, 1, 0))); M.reach(p, ("arm", q), M.palm(q, c, R), (sg * .5, -.5, -1), R, e)
        return p
    M.clip("AWeep", [(0, "Idle_Loop", 0), (4., "Idle_Loop", 75), (8., "Idle_Loop", 0)], weep, step=2); 
    def down(p, t, e):    # both knees
        lo = p["loc"]; z0 = M.rest["pelvis"].translation.z; p["loc"] = Vector((0, .02 * k * e, (-.40 * k) * e))
        for q, sg in (("l", 1), ("r", -1)):
            f = M.rest["foot_" + q].translation; g = Vector((sg * .10 * k, f.y + .43 * k * e, f.z + .035 * k * e)); R = Matrix.Rotation(math.radians(62 * e), 3, "X") @ rot3(M.rest["foot_" + q]); M.reach(p, ("leg", q), g, (sg * .10, -1, -.2), R)
        return p
    def kneel(p, t, e=None):
        e = sm(0, 1.15, t) if e is None else e; down(p, t, e); T(p, "spine_01", X, 10 * math.sin(e * math.pi) + 6 * e); T(p, "spine_02", X, br(t, 1.2)); T(p, "neck_01", X, 4 * e); T(p, "head", X, 9 * e); [arm(p, q, (sg * .115, -.25 - .06 * (1 - e), .93), (-sg * .25, -1, -.12), (0, 0, 1) if False else (0, .1, 1), .95 * e) for q, sg in (("l", 1), ("r", -1))]; return p
    M.clip("AKneel", [(0, "Idle_Loop", 0), (1.2, "Idle_Loop", 30), (4.6, "Idle_Loop", 75)], kneel, step=2)
    def kweep(p, t):
        e = 1.; sob = max(0, math.sin(t * 7.2)) * (.55 + .45 * math.sin(t * 1.57)); down(p, t, 1.); T(p, "spine_01", X, 14 + 2 * sob); T(p, "spine_02", X, 13 + 3 * sob); T(p, "spine_03", X, 8); T(p, "neck_01", X, 12); T(p, "head", X, 13 - 4 * sob)
        for q, sg in (("l", 1), ("r", -1)): T(p, "clavicle_" + q, Y, -sg * (6 + 4 * sob))
        arm(p, "l", (.045, -.33, .88 + .01 * sob), (-.9, -.35, .1), (0, .7, .7)); arm(p, "r", (-.035, -.36, .90 + .01 * sob), (.9, -.30, .1), (0, .7, .7)); return p      # holding what is left against her
    M.clip("AKneelWeep", [(0, "Idle_Loop", 0), (4., "Idle_Loop", 75), (8., "Idle_Loop", 0)], kweep, step=2, loop=True, xf=.04)
    def mourn(p, t):      # on her knees over somebody who is lying down: a hand to a face
        down(p, t, 1.); T(p, "spine_01", X, 24); T(p, "spine_02", X, 14 + br(t, 1.5)); T(p, "neck_01", X, 8); T(p, "head", X, 10); u = math.sin(t / 5. * TAU); arm(p, "r", (-.05 + .025 * u, -.52, .62), (.1, -1, -.35), (0, -.3, 1) if False else (.2, .35, 1), .98); arm(p, "l", (.12, -.42, .64), (-.35, -.95, -.3), (0, .35, 1), .98); return p
    M.clip("AMourn", [(0, "Idle_Loop", 0), (2.5, "Idle_Loop", 60), (5., "Idle_Loop", 0)], mourn, step=2, loop=True, xf=.05)
    def touch(p, t):      # a hand laid on the hilt he holds: there, away as if burnt, there again
        base(p, t, .3); e = sm(.2, 1.1, t) - .55 * sm(1.35, 1.55, t) * (1 - sm(1.9, 2.8, t)); T(p, "spine_01", X, 7 * e); T(p, "head", X, 9 * sm(.2, 1, t)); T(p, "spine_03", Z, 8 * e); arm(p, "r", (-.09, -.18 - .30 * e, 1.0 + .06 * e), (.35, -1, -.1), (0, .1, 1) if False else (.2, .2, 1), sm(0, .5, t)); arm(p, "l", (.055, -.18, 1.13), (-.80, -.2, .55), (0, 1, .2), .9 * sm(.2, 1.2, t)); return p
    M.clip("ATouchSword", [(0, "Idle_Loop", 0), (4., "Idle_Loop", 75)], touch, step=2)
    def carry_(p, t):      # a sword laid across both palms, held out to be taken
        base(p, t, .1); e = sm(0, .9, t); T(p, "head", X, 10 * e); arm(p, "r", (-.21, -.33 - .05 * e, 1.05 + br(t, .004)), (.25, -1, .05), (.15, .1, 1), e); arm(p, "l", (.21, -.33 - .05 * e, 1.05 + br(t, .004)), (-.25, -1, .05), (-.15, .1, 1), e); return p
    M.clip("AHoldSword", [(0, "Idle_Loop", 0), (2., "Idle_Loop", 40), (5., "Idle_Loop", 75)], carry_, step=2)
    def write(p, t):
        base(p, t, .8); T(p, "neck_01", X, 11); T(p, "head", X, 14); arm(p, "l", (.055, -.30, 1.14), (-.80, -.60, .05), (0, .35, 1)); u = (t % 2.) / 2.; x = -.055 + .085 * u * (1 - sm(.88, 1, u)); arm(p, "r", (x, -.315, 1.185 + .003 * math.sin(t * 24)), (.60, -.65, -.40), (.25, .75, .55) if False else (.1, -.3, -1), 1.); M.fist(p, "r", .55); return p
    M.clip("AWrite", [(0, "Idle_Loop", 0), (2., "Idle_Loop", 50), (4., "Idle_Loop", 0)], write, step=2, loop=True, xf=.05)
    def laugh(p, t):      # it gets out before she can stop it; the back of a hand to her mouth
        base(p, t, .4); e = sm(.1, .4, t) * (1 - sm(2., 2.9, t)); h = math.sin(t * 24) * e * (1 - sm(1.0, 2., t)); T(p, "spine_02", X, -5 * e + 1.8 * h); T(p, "head", X, -8 * sm(.1, .4, t) * (1 - sm(.7, 1.3, t)) + 9 * sm(.7, 1.3, t) * (1 - sm(2.2, 3., t)) + h); T(p, "head", Y, 5 * e); w = sm(.6, 1.1, t) * (1 - sm(2.1, 2.9, t)); H = M.fk(p)["head"].translation; R = palm_hand(M, "r", (.85, -.15, .4), (0, -1, .1)); M.reach(p, ("arm", "r"), M.palm("r", H + Vector((-.01, -.150, -.008)) * k, R), (-.7, -.2, -1), R, w); return p
    M.clip("ALaugh", [(0, "Idle_Loop", 0), (3.2, "Idle_Loop", 75)], laugh, step=2)
    def flinch(p, t):
        base(p, t, .1); e = sm(0, .16, t) * (1 - .55 * sm(.8, 2., t)); p["loc"].y += .05 * k * e; T(p, "spine_01", X, -7 * e); T(p, "spine_03", Z, -9 * e); T(p, "head", X, 7 * e); T(p, "head", Z, 12 * e); arm(p, "r", (-.045, -.17, 1.22), (.75, -.1, .65), (0, 1, .1), e); arm(p, "l", (.13, -.22, 1.06), (-.4, -.75, .4), (-.3, .6, .6), .9 * e); return p
    M.clip("AFlinch", [(0, "Idle_Loop", 0), (2.2, "Idle_Loop", 60)], flinch, step=2)
    def hug(p, t):        # up on her toes: he is taller than he was
        base(p, t, 0); e = sm(.1, .9, t); T(p, "spine_01", X, 8 * e); T(p, "head", Z, 16 * e); T(p, "head", Y, 9 * e); arm(p, "l", (.10, -.36, 1.40), (-.75, -.60, .1), (-.2, 1, 0), e, (1, 0, -.3)); arm(p, "r", (-.09, -.37, 1.22), (.75, -.60, .15), (.2, 1, 0), e, (-1, 0, -.5)); return p
    M.clip("AEmbrace", [(0, "Idle_Loop", 0), (4., "Idle_Loop", 75)], hug, step=2)


from motion import rot as rot3
def lead_armed(M, SP): foe(M, SP)

E_ = "expression/units/caucasian/"; two = lambda n, w: {E_ + n % s: w for s in ("left", "right")}
SHAPES = {
    "smile": {E_ + "mouth-corner-puller": .85, E_ + "mouth-elevation": .20, **two("eye-%s-slit", .30)},
    "grief": {**two("eyebrows-%s-inner-up", 1.), E_ + "mouth-depression": .45, **two("eye-%s-slit", .15), E_ + "mouth-compression": .20},
    "cry": {**two("eyebrows-%s-inner-up", .9), **two("eyebrows-%s-down", .25), **two("eye-%s-slit", .80), E_ + "mouth-depression-retraction": .55, E_ + "mouth-parling": .45, E_ + "nose-compression": .45, E_ + "neck-platysma": .35},
    "stern": {**two("eyebrows-%s-down", .75), E_ + "mouth-compression": .45, **two("eye-%s-slit", .25)},
    "wide": {**two("eyebrows-%s-up", .60), **two("eye-%s-opened-up", .75), E_ + "mouth-open": .16}}
FACE_ = {"head/head-oval": .55, "head/head-fat-decr": .05, "head/head-scale-horiz-decr": .10, "eyes/*-eye-scale-incr": .42, "eyes/*-eye-corner2-up": .22, "eyes/*-eye-bag-decr": .5, "chin/chin-triangle": .30, "chin/chin-width-decr": .22, "chin/chin-prominent-incr": .10, "chin/chin-jaw-drop-decr": .25, "cheek/*-cheek-bones-incr": .62, "cheek/*-cheek-volume-incr": .12, "nose/nose-scale-horiz-decr": .35, "nose/nose-width2-decr": .30, "nose/nose-width3-decr": .35, "nose/nose-point-width-decr": .35, "nose/nose-scale-vert-decr": .30, "nose/nose-scale-depth-decr": .15, "nose/nose-flaring-decr": .25, "mouth/mouth-lowerlip-volume-incr": .60, "mouth/mouth-upperlip-volume-incr": .60, "mouth/mouth-scale-horiz-incr": .05, "eyebrows/eyebrows-angle-up": .12, "ears/*-ear-scale-decr": .25, "ears/*-ear-wing-decr": .5, "neck/neck-scale-horiz-decr": .25, "neck/neck-scale-vert-incr": .20}
FRAME_ = {"torso/measure-waist-circ-decr": .40, "arms/*-upperarm-shoulder-muscle-incr": .30, "arms/*-upperarm-muscle-incr": .45, "arms/*-lowerarm-muscle-incr": .45, "torso/torso-vshape-incr": .22, "torso/torso-muscle-dorsi-incr": .25}      # an athlete under the silk; below the neck only
LINE_ = [(0, .068), (14, .069), (30, .064), (46, .054), (58, .036), (68, .004), (78, -.014), (88, .010), (100, .028), (118, .010), (140, -.040), (180, -.058)]
LEAD = dict(h=1.74, seed=402, chance=0., body=dict(sex="female", old=.16, race={"caucasian": 1}, muscle=.10, weight=-.30, ideal=.75), face={**FACE_, **FRAME_}, shapes=SHAPES, facetex=2048, bust=True, detail=1.0,
    skin=SKN("young_caucasian_female", (.93, .82, .76), over=None, red=.0, cool=.35, mouth_drop=.036, blotch=.10, age=.12, socket=.16, lipk=1.0, lipcol=(.95, .50, .48), scalp=1.0, hair_col=(.47, .455, .43), line=LINE_, freckles=.35), hair=("fn", lambda W: long_hair(W, line=LINE_)), haircol="#d9d6d0", browcol="#5e5751", eyes="grey", eyek=.80, brows=8, lashes=2)
CAST["aera_v2"] = dict(move=lead, dress=aera, **LEAD)
foe_add("aera_armed_v2", dress=lambda W: aera(W, True), attacks=leap("aera_armed_v2"), **{**LEAD, "head": True, "bend": 4, "move": lead_armed})
