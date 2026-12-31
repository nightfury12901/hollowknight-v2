"""Hair as overlapping locks (cards) grown from the scalp along a combing field."""
from garments import *
from mathutils.bvhtree import BVHTree
import math

LINE = [(0, .070), (18, .073), (38, .060), (52, .050), (62, .020), (70, -.022), (80, -.026), (88, .010), (100, .030), (118, .012), (140, -.040), (180, -.058)]   # hairline: degrees from the front, height over the eyes


def region(P, c, eye):
    a = np.degrees(np.abs(np.arctan2(P[:, 0], -(P[:, 1] - c[1])))); h = np.interp(a, [l[0] for l in LINE], [l[1] for l in LINE]); return P[:, 2] - (eye + h)


def short_swept(b, seed=5, n=1250, length=1.0):
    """Dark hair, cut short at the sides, longer on top, swept back off a left parting with a few loose locks."""
    rng = np.random.default_rng(seed); eye = b.J("l-eye")[2]; hd = b.head > .5; top = b.P[hd][:, 2].max(); ys = b.P[hd & (b.P[:, 2] > eye)][:, 1]; c = np.array([0, (ys.min() + ys.max()) / 2, eye + .02])
    fs = [f for f in b.faces if hd[f].all()]; bvh = BVHTree.FromPolygons([tuple(p) for p in b.P], fs); m = region(b.P, c, eye)
    cen = np.array([b.P[f].mean(0) for f in fs]); ar = np.array([np.linalg.norm(np.cross(b.P[f[2]] - b.P[f[0]], b.P[f[-1]] - b.P[f[1]])) / 2 for f in fs]); fm = np.array([m[f].min() for f in fs]); nrm_ = np.array([b.N[f].mean(0) for f in fs])
    nrm_ /= np.linalg.norm(nrm_, axis=1, keepdims=True); ok = (fm > 0) & ~((np.abs(cen[:, 0]) > .066) & (cen[:, 2] < eye + .025) & (cen[:, 1] < c[1] + .045) & (cen[:, 1] > c[1] - .02))
    pr = ar * ok * (1 + 2.0 * (fm < .012)); pick = rng.choice(len(fs), n, p=pr / pr.sum()); V, N, U, F, W = [], [], [], [], []; hw = np.zeros(len(b.names)); hw[b.names.index("head")] = 1
    order = np.argsort(cen[pick][:, 2] - 1.2 * np.maximum(0, cen[pick][:, 1] - c[1]))        # low ones first: the top covers the sides
    for k, fi in enumerate(pick[order]):
        p = cen[fi] + rng.normal(0, .003, 3); nn = nrm_[fi]; up = np.clip((p[2] - (eye + .035)) / .06, 0, 1); az = math.atan2(p[0], -(p[1] - c[1])); front = max(0, math.cos(az)); back = max(0, -math.cos(az))
        part = p[0] > .028; L = (.030 + .078 * up + .012 * back * (1 - up)) * rng.uniform(.75, 1.2) * length
        side = -1 if not part else 1
        d = np.array([side * .55 * up + .25 * math.copysign(1 - up, p[0]) * 0, .95 * (.5 + .5 * up) + .15, .55 * up * front - .75 * (1 - up) - .3 * back]) + rng.normal(0, .16, 3)
        loose = up > .45 and front > .75 and rng.random() < .16
        if loose: d = np.array([side * .5, -.55, .55]) + rng.normal(0, .15, 3); L *= 1.05
        lift = .003 + .024 * up * rng.uniform(.3, 1.15) + .004 * front * up; w0 = rng.uniform(.0055, .0095) * (.8 + .35 * up); seg = 6; d /= np.linalg.norm(d); q = p.copy(); pts, sd = [], []
        for i in range(seg + 1):
            t = i / seg; co_, no_, _, _ = bvh.find_nearest(Vector(q)); no_ = np.array(no_); co_ = np.array(co_); hgt = lift * math.sin(min(1, t * 1.7) * math.pi / 2) * (1 - .55 * t * (0 if loose else 1)) + .0012
            q2 = co_ + no_ * (hgt if not loose or t < .45 else max(hgt, .004 + (q - co_) @ no_)); pts.append(q2); tg = d - no_ * (d @ no_); tg /= max(np.linalg.norm(tg), 1e-6); s_ = np.cross(tg, no_); sd.append((s_, no_))
            d = d + np.array([0, 0, -.16 if not loose else -.42]) + rng.normal(0, .05, 3); d /= np.linalg.norm(d); q = q2 + tg * L / seg
        ph = rng.uniform(-.35, .35); cl = rng.integers(0, 4) if up > .3 else rng.integers(0, 3); fl = rng.random() < .5; base = len(V)
        for i, (p2, (s_, no_)) in enumerate(zip(pts, sd)):
            t = i / seg; ww = w0 * (1 - .45 * t ** 2); s2 = s_ * math.cos(ph) + no_ * math.sin(ph)
            for e in (-1, 1): V.append(p2 + s2 * e * ww * (1 if i else .55)); nv = no_ * .8 + s_ * e * .45; N.append(nv / np.linalg.norm(nv)); u = (e * (-1 if fl else 1) + 1) / 2; U.append(((cl + .02 + .96 * u) / 4, .01 + .97 * t))
            if i: a = base + i * 2; F.append([a - 2, a - 1, a + 1, a])
    s = Shell(np.array(V), np.repeat(hw[None], len(V), 0), F); s.uv = np.array(U); s.hn = np.array(N); return s


def tousled(b, seed=5, n=1500, length=1.0, line=None, part=.022, curl=1.0, volume=1.0, fringe=1.0, nape=1.0, sides=0.):
    """Medium length, never combed: thrown back off an off-centre parting, falling over the brow, ears and collar."""
    rng = np.random.default_rng(seed); eye = b.J("l-eye")[2]; hd = b.head > .5; ys = b.P[hd & (b.P[:, 2] > eye)][:, 1]; c = np.array([0, (ys.min() + ys.max()) / 2, eye + .02])
    fs = [f for f in b.faces if hd[f].all()]; bvh = BVHTree.FromPolygons([tuple(p) for p in b.P], fs); m = region(b.P, c, eye)
    cen = np.array([b.P[f].mean(0) for f in fs]); ar = np.array([np.linalg.norm(np.cross(b.P[f[2]] - b.P[f[0]], b.P[f[-1]] - b.P[f[1]])) / 2 for f in fs]); fm = np.array([m[f].min() for f in fs]); nrm_ = np.array([b.N[f].mean(0) for f in fs]); nrm_ /= np.linalg.norm(nrm_, axis=1, keepdims=True)
    ok = (fm > 0) & ~((np.abs(cen[:, 0]) > .066) & (cen[:, 2] < eye + .025) & (cen[:, 1] < c[1] + .045) & (cen[:, 1] > c[1] - .02))
    hi = np.clip((cen[:, 2] - (eye + .02)) / .07, 0, 1); pr = ar * ok * (1 + 1.4 * (fm < .014) + .8 * hi); pick = rng.choice(len(fs), n, p=pr / pr.sum())
    V, N, U, F = [], [], [], []; hw = np.zeros(len(b.names)); hw[b.names.index("head")] = 1; lay = rng.random(n); order = np.argsort(cen[pick][:, 2] + .05 * lay)
    # locks: neighbouring cards share a bend, so hair falls in strands and not as fur
    seeds = cen[rng.choice(len(fs), 95, p=ar * ok / (ar * ok).sum())]; sb = rng.normal(0, 1, (95, 3)); flick = rng.uniform(-1, 1, 95); sl = rng.uniform(.55, 1.30, 95); sphase = rng.uniform(0, 6.28, 95)
    for r_, k in enumerate(order):
        fi = pick[k]; p = cen[fi] + rng.normal(0, .003, 3); nn = nrm_[fi]; up = float(np.clip((p[2] - (eye + .02)) / .075, 0, 1)); az = math.atan2(p[0], -(p[1] - c[1])); front = max(0, math.cos(az)); back = max(0, -math.cos(az)); q0 = int(np.argmin(((seeds - p) ** 2).sum(1)))
        s_ = 1 if p[0] > part else -1; top_layer = lay[k] > .45
        L = (.046 + .046 * up + .040 * back * (1 - up) * nape + sides * (1 - up)) * (.62 + .5 * lay[k]) * sl[q0] * rng.uniform(.82, 1.1) * length
        side = s_ * (.75 * up + .15); d = np.array([side, .75 * up * (1 - .2 * front) + .45 * (1 - up) + .30, .75 * up * front + .15 * up - .55 * (1 - up)])
        fall = front > .62 and up > .25 and fmz(fm[fi]) and rng.random() < .40 * fringe
        if fall: d = np.array([s_ * rng.uniform(.55, 1.25), -.60, .62]); L *= 1.12
        d = d + sb[q0] * .42 + rng.normal(0, .10, 3); d /= np.linalg.norm(d); g_ = -.30 - .10 * (1 - up) - (.30 if fall else 0)
        lift = (.004 + (.027 * up + .008) * (.30 + .70 * lay[k]) * rng.uniform(.5, 1.3) * (.7 + .5 * sl[q0])) * volume; w0 = rng.uniform(.0060, .0105) * (.85 + .3 * up); seg = 8; q = p.copy(); pts, sd = [], []
        for i in range(seg + 1):
            t = i / seg; co_, no_, _, _ = bvh.find_nearest(Vector(q)); no_ = np.array(no_); co_ = np.array(co_); out_ = (q - co_) @ no_
            hgt = max(lift * math.sin(min(1, t * 1.9) * math.pi / 2), out_ if t > .5 else 0) + .0010; q2 = co_ + no_ * hgt if out_ < .035 else q; pts.append(q2)
            lat = np.cross(d, no_); lat /= max(np.linalg.norm(lat), 1e-6); wv = .42 * curl * math.sin(sphase[q0] + t * 7.0) * (.4 + t); tg = d - no_ * min(0, d @ no_) - no_ * max(0, d @ no_) * (.55 if t > .45 else .2); tg = tg + lat * wv; tg /= max(np.linalg.norm(tg), 1e-6)
            s2_ = np.cross(tg, no_); s2_ /= max(np.linalg.norm(s2_), 1e-6); sd.append((s2_, no_)); d = d + np.array([0, 0, g_ * (1 if t < .62 else -.9 * max(0, flick[q0]))]) + no_ * (.30 * max(0, flick[q0]) if t > .6 else 0) + rng.normal(0, .035, 3); d /= np.linalg.norm(d); q = q2 + tg * L / seg
        ph = rng.uniform(-.55, .55); cl = rng.integers(0, 4); fl = rng.random() < .5; base = len(V)
        for i, (p2, (s2_, no_)) in enumerate(zip(pts, sd)):
            t = i / seg; ww = w0 * (1 - .55 * t ** 1.8); tw = ph + .5 * t * (1 if fl else -1); s3 = s2_ * math.cos(tw) + no_ * math.sin(tw); o_ = p2 - c; o_ /= np.linalg.norm(o_)
            for e in (-1, 1): V.append(p2 + s3 * e * ww * (1 if i else .55)); nv = no_ * .35 + o_ * .65 + s2_ * e * .40; N.append(nv / np.linalg.norm(nv)); u = (e * (-1 if fl else 1) + 1) / 2; U.append(((cl + .02 + .96 * u) / 4, .01 + .97 * t))
            if i: a = base + i * 2; F.append([a - 2, a - 1, a + 1, a])
    s = Shell(np.array(V), np.repeat(hw[None], len(V), 0), F); s.uv = np.array(U); s.hn = np.array(N); return s


def swept(b, seed=5, n=2100, length=1.0, volume=1.0, loose=.10, line=None):
    """Thick hair to the top of the collar: thrown back off the brow, close at the temples, with a few locks that fall forward."""
    rng = np.random.default_rng(seed); eye = b.J("l-eye")[2]; hd = b.head > .5; ys = b.P[hd & (b.P[:, 2] > eye)][:, 1]; c = np.array([0, (ys.min() + ys.max()) / 2, eye + .02])
    fs = [f for f in b.faces if hd[f].all()]; bvh = BVHTree.FromPolygons([tuple(p) for p in b.P], fs); m = region(b.P, c, eye)
    cen = np.array([b.P[f].mean(0) for f in fs]); ar = np.array([np.linalg.norm(np.cross(b.P[f[2]] - b.P[f[0]], b.P[f[-1]] - b.P[f[1]])) / 2 for f in fs]); fm = np.array([m[f].min() for f in fs]); nrm_ = np.array([b.N[f].mean(0) for f in fs]); nrm_ /= np.linalg.norm(nrm_, axis=1, keepdims=True)
    ok = (fm > 0) & ~((np.abs(cen[:, 0]) > .064) & (cen[:, 2] < eye + .028) & (cen[:, 1] < c[1] + .045) & (cen[:, 1] > c[1] - .035))
    hi = np.clip((cen[:, 2] - (eye + .02)) / .07, 0, 1); pr = ar * ok * (1 + 1.6 * (fm < .014) + 1.0 * hi); pick = rng.choice(len(fs), n, p=pr / pr.sum())
    V, N, U, F = [], [], [], []; hw = np.zeros(len(b.names)); hw[b.names.index("head")] = 1; lay = rng.random(n); order = np.argsort(cen[pick][:, 1] * -1 + .03 * lay)      # the back first: the front lies over it
    S_ = 80; seeds = cen[rng.choice(len(fs), S_, p=ar * ok / (ar * ok).sum())]; sb = rng.normal(0, 1, (S_, 3)); sl = rng.uniform(.75, 1.2, S_); sph = rng.uniform(0, 6.28, S_); front_ = (seeds[:, 1] < c[1] - .055) & (seeds[:, 2] > eye + .05); fall_ = front_ & (rng.random(S_) < loose * 4)
    for k in order:
        fi = pick[k]; p = cen[fi] + rng.normal(0, .0028, 3); up = float(np.clip((p[2] - (eye + .02)) / .075, 0, 1)); az = math.atan2(p[0], -(p[1] - c[1])); front = max(0, math.cos(az)); back = max(0, -math.cos(az)); side = 1 - max(front, back); q0 = int(np.argmin(((seeds - p) ** 2).sum(1)))
        fall = bool(fall_[q0]) and fm[fi] < .022 and lay[k] > .35; low = 1 - up
        L = (.036 + .056 * up + .026 * back * low) * (.70 + .40 * lay[k]) * sl[q0] * rng.uniform(.85 - .35 * back * low, 1.1 + .12 * back * low) * length
        d = np.array([.30 * math.copysign(1, p[0] - .018) * up * front + .10 * math.copysign(1, p[0]) * side, .35 + .75 * up, .70 * up * front - .85 * low - .35 * back]) + sb[q0] * .13 + rng.normal(0, .06, 3)
        if fall: d = np.array([.75 * math.copysign(1, p[0] - .018), -.75, .50]) + sb[q0] * .10; L *= 1.02
        d /= np.linalg.norm(d); lift = (.0035 + (.020 * up + .012 * up * front + .003) * (.35 + .65 * lay[k]) * rng.uniform(.7, 1.15)) * volume; w0 = rng.uniform(.0062, .0100) * (.85 + .3 * up); seg = 8; q = p.copy(); pts, sd = [], []
        for i in range(seg + 1):
            t = i / seg; co_, no_, _, _ = bvh.find_nearest(Vector(q)); no_ = np.array(no_); co_ = np.array(co_); out_ = (q - co_) @ no_
            hgt = lift * math.sin(min(1, t * 2.2) * math.pi / 2) * (1 - (.50 if not fall else 0) * max(0, t - .45) / .55) + .0010
            if fall and t > .4: hgt = max(hgt, out_)
            q2 = co_ + no_ * hgt; pts.append(q2); lat = np.cross(d, no_); lat /= max(np.linalg.norm(lat), 1e-6)
            tg = d - no_ * (d @ no_) * (1 if not (fall and t > .5) else .3) + lat * .20 * math.sin(sph[q0] + t * 5.0) * (.3 + t); tg /= max(np.linalg.norm(tg), 1e-6); s2_ = np.cross(tg, no_); s2_ /= max(np.linalg.norm(s2_), 1e-6); sd.append((s2_, no_))
            d = d + np.array([0, .05, -.20 if not fall else -.40]) + rng.normal(0, .025, 3); d /= np.linalg.norm(d); q = q2 + tg * L / seg
        ph = rng.uniform(-.38, .38); cl = rng.integers(0, 3) if up > .3 else rng.integers(0, 2); fl = rng.random() < .5; base = len(V)
        for i, (p2, (s2_, no_)) in enumerate(zip(pts, sd)):
            t = i / seg; ww = w0 * (1 - .60 * t ** 1.8); s3 = s2_ * math.cos(ph) + no_ * math.sin(ph); o_ = p2 - c; o_ /= np.linalg.norm(o_)
            for e in (-1, 1): V.append(p2 + s3 * e * ww * (1 if i else .6)); nv = no_ * .45 + o_ * .55 + s2_ * e * .40; N.append(nv / np.linalg.norm(nv)); u = (e * (-1 if fl else 1) + 1) / 2; U.append(((cl + .02 + .96 * u) / 4, .01 + .97 * t))
            if i: a = base + i * 2; F.append([a - 2, a - 1, a + 1, a])
    s = Shell(np.array(V), np.repeat(hw[None], len(V), 0), F); s.uv = np.array(U); s.hn = np.array(N); return s


def tied(b, seed=5, n=2000, length=1.0, volume=1.0, loose=16, tail=130, cut=.030):
    """Long on top, drawn back off the brow and tied behind the crown; the sides fall short to the collar. A few strands have slipped the cord."""
    rng = np.random.default_rng(seed); eye = b.J("l-eye")[2]; hd = b.head > .5; ys = b.P[hd & (b.P[:, 2] > eye)][:, 1]; c = np.array([0, (ys.min() + ys.max()) / 2, eye + .02])
    fs = [f for f in b.faces if hd[f].all()]; bvh = BVHTree.FromPolygons([tuple(p) for p in b.P], fs); m = region(b.P, c, eye)
    cen = np.array([b.P[f].mean(0) for f in fs]); ar = np.array([np.linalg.norm(np.cross(b.P[f[2]] - b.P[f[0]], b.P[f[-1]] - b.P[f[1]])) / 2 for f in fs]); fm = np.array([m[f].min() for f in fs]); nrm_ = np.array([b.N[f].mean(0) for f in fs]); nrm_ /= np.linalg.norm(nrm_, axis=1, keepdims=True)
    ok = (fm > 0) & ~((np.abs(cen[:, 0]) > .064) & (cen[:, 2] < eye + .028) & (cen[:, 1] < c[1] + .045) & (cen[:, 1] > c[1] - .035))
    K = np.array([.004, ys.max() + .006, eye + .062]); part = eye + cut + .020 * np.clip((cen[:, 1] - c[1]) / .08, -1, 1); up_ = cen[:, 2] > part
    pr = ar * ok * (1 + 2.2 * (fm < .012) + .5 * up_ + 2.0 * (np.abs(cen[:, 2] - part) < .014)); pick = rng.choice(len(fs), n, p=pr / pr.sum()); hw = np.zeros(len(b.names)); hw[b.names.index("head")] = 1; lay = rng.random(n)
    V, N, U, F, X = [], [], [], [], []; S_ = 70; seeds = cen[rng.choice(len(fs), S_, p=ar * ok / (ar * ok).sum())]; sb = rng.normal(0, 1, (S_, 3)); sl = rng.uniform(.75, 1.2, S_); lk = rng.uniform(0, 1, S_)
    def card(pts, sd, w0, taper, cl, ph, fl, col):
        base = len(V); seg = len(pts) - 1
        for i, (p2, (s2_, no_)) in enumerate(zip(pts, sd)):
            t = i / seg; ww = w0 * (1 - taper * t ** 1.8); s3 = s2_ * math.cos(ph) + no_ * math.sin(ph); o_ = p2 - c; o_ /= np.linalg.norm(o_)
            for e in (-1, 1): V.append(p2 + s3 * e * ww * (1 if i else .6)); nv = no_ * .5 + o_ * .5 + s2_ * e * .45; N.append(nv / np.linalg.norm(nv)); u = (e * (-1 if fl else 1) + 1) / 2; U.append(((cl + .02 + .96 * u) / 4, .01 + .97 * t)); X.append(col)
            if i: a = base + i * 2; F.append([a - 2, a - 1, a + 1, a])
    def side_of(d, no): s2 = np.cross(d, no); return s2 / max(np.linalg.norm(s2), 1e-6)
    order = np.argsort(np.where(up_[pick], 1, 0) + .4 * lay)
    for k in order:
        fi = pick[k]; p = cen[fi] + rng.normal(0, .0025, 3); q0 = int(np.argmin(((seeds - p) ** 2).sum(1))); q = p.copy(); pts, sd = [], []; seg = 9; streak = float(p[0] > .012 and p[0] < .058 and p[1] < c[1] - .02 and up_[fi]) * (lk[q0] > .30)
        if up_[fi]:      # to the cord
            D = np.linalg.norm(K - p); L = D * 1.10; lift = (.0040 + .0125 * lay[k] * (.6 + .4 * sl[q0])) * volume * min(1, D / .07); w0 = rng.uniform(.0065, .0105)
            for i in range(seg + 1):
                t = i / seg; co_, no_, _, _ = bvh.find_nearest(Vector(q)); no_, co_ = np.array(no_), np.array(co_); d = K - q; dn = np.linalg.norm(d); d = d / max(dn, 1e-6); d = d + sb[q0] * .10 * (1 - t); d -= no_ * (d @ no_) * (1 - ss(.75, 1, t)); d /= max(np.linalg.norm(d), 1e-6)
                q2 = co_ + no_ * (lift * math.sin(min(1, t * 2.6 + .10) * math.pi / 2) * (1 - .55 * ss(.6, 1, t)) + .001); q2 = q2 * (1 - ss(.86, 1, t)) + (K + sb[q0] * .003) * ss(.86, 1, t); pts.append(q2); sd.append((side_of(d, no_), no_)); q = q2 + d * L / seg
            card(pts, sd, w0, .45, rng.integers(0, 2), rng.uniform(-.25, .25), rng.random() < .5, streak)
        else:            # short sides and nape
            low = float(np.clip((part[fi] - p[2]) / .08, 0, 1)); L = (.036 + .022 * low * (p[1] > c[1]) - .012 * low * rng.random()) * (.55 + .6 * lay[k]) * length; d = np.array([.10 * math.copysign(1, p[0]) - 1.2 * p[0] * (p[1] > c[1]), .62, -.62 - .5 * low]) + sb[q0] * .12; d /= np.linalg.norm(d); lift = .0022 + .0055 * lay[k]; w0 = rng.uniform(.0062, .0092)
            for i in range(seg + 1):
                t = i / seg; co_, no_, _, _ = bvh.find_nearest(Vector(q)); no_, co_ = np.array(no_), np.array(co_); tg = d - no_ * (d @ no_); tg /= max(np.linalg.norm(tg), 1e-6); pts.append(co_ + no_ * (lift * math.sin(min(1, t * 2.2) * math.pi / 2) + .001)); sd.append((side_of(tg, no_), no_)); q = pts[-1] + tg * L / seg; d = d + np.array([0, 0, -.06]); d /= np.linalg.norm(d)
            card(pts, sd, w0, .6, rng.integers(0, 3), rng.uniform(-.3, .3), rng.random() < .5, 0.)
    # the tail: out of the cord, then down
    for k in range(tail):
        a = rng.uniform(0, 2 * math.pi); r = .009 * math.sqrt(rng.random()); q = K + np.array([math.cos(a) * r, 0, math.sin(a) * r]); d = np.array([math.cos(a) * .35 + rng.normal(0, .10), 1., .30 + math.sin(a) * .35]); L = rng.uniform(.085, .150) * length; pts, sd = [], []; seg = 8
        for i in range(seg + 1): t = i / seg; dn = d / np.linalg.norm(d); no = q - (K + np.array([0, .030, -.05 * t])); no /= max(np.linalg.norm(no), 1e-6); pts.append(q.copy()); sd.append((side_of(dn, no), no)); q = q + dn * L / seg; d = dn + np.array([0, -.10 if t < .5 else -.05, -.40]) + rng.normal(0, .05, 3)
        card(pts, sd, rng.uniform(.0060, .0095), .6, rng.integers(0, 4), rng.uniform(-.6, .6), rng.random() < .5, 0.)
    # what slipped loose: over the left temple and brow, one or two on the right
    fr = np.where((fm > 0) & (fm < .012) & (cen[:, 1] < c[1] - .055) & (np.abs(cen[:, 0]) > .018) & (np.abs(cen[:, 0]) < .056))[0]; anc = [fr[np.argmin(np.abs(cen[fr][:, 0] - x))] for x in (.036, .048, -.050)]
    for k in range(loose):
        j = (0, 0, 0, 1, 1, 2)[k % 6]; p = cen[anc[j]] + rng.normal(0, .0035, 3); no0 = nrm_[anc[j]]; s_ = math.copysign(1, p[0]); d = no0 * .55 + np.array([s_ * .10, -.10, .25]); q = p.copy(); pts, sd = [], []; seg = 12; L = rng.uniform(.095, .135) * length * (1.0 if j < 2 else .8); tw = rng.normal(0, .10)
        for i in range(seg + 1):
            t = i / seg; dn = d / np.linalg.norm(d); co_, no_, _, _ = bvh.find_nearest(Vector(q)); no_, co_ = np.array(no_), np.array(co_); o_ = (q - co_) @ no_; q = co_ + no_ * float(np.clip(o_, .003 if i else 0, .012 + .010 * t)); pts.append(q.copy()); sd.append((side_of(dn, no_), no_)); q = q + dn * L / seg; d = dn + np.array([s_ * (.05 + tw) * (1 - 1.4 * t), .03, -.55])
        card(pts, sd, rng.uniform(.0030, .0052), .65, 3 if k % 2 else 2, rng.uniform(-.3, .3), rng.random() < .5, float(j < 2))
    s = Shell(np.array(V), np.repeat(hw[None], len(V), 0), F); s.uv = np.array(U); s.hn = np.array(N); s.streak = np.array(X); s.knot = K; return s


def fmz(x): return x < .034
