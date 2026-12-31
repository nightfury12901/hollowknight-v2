"""The sky dragon of Aetherion. An original design: pale silver scales over deep blue, a long neck, six true limbs, and horns that
grow into an open, broken ring over the head, as if it had grown up inside an astrolabe. Round its neck hangs what is left of the
collar the observatory once put on it. Skeleton space: +Y forward, z up, metres; .L is negative x."""
import bpy
from sculpt import *
C = V3
NECK = [C(0, 1.75, 3.55), C(0, 2.60, 4.00), C(0, 3.20, 4.72), C(0, 3.50, 5.58), C(0, 3.80, 6.38), C(0, 4.30, 6.98), C(0, 5.00, 7.20)]
TAIL = [C(0, -1.75, 3.10), C(0, -2.95, 2.85), C(0, -4.15, 2.45), C(0, -5.40, 2.00), C(0, -6.70, 1.60), C(0, -8.00, 1.30), C(0, -9.30, 1.15), C(0, -10.60, 1.15), C(0, -11.8, 1.30)]
WRIST = C(4.70, 1.75, 5.55); FIN = {1: (C(7.60, 2.15, 5.95), C(11.0, .70, 6.00)), 2: (C(7.35, .20, 5.80), C(10.0, -2.90, 5.50)), 3: (C(6.45, -1.35, 5.55), C(7.90, -5.10, 4.95)), 4: (C(5.05, -1.90, 5.25), C(5.10, -5.70, 4.45))}


def skeleton():
    B = {"hips": (C(0, -.75, 3.15), TAIL[0], None), "spine": (C(0, -.75, 3.15), C(0, .55, 3.28), "hips"), "chest": (C(0, .55, 3.28), NECK[0], "spine")}
    for i in range(6): B[f"neck{i + 1}"] = (NECK[i], NECK[i + 1], f"neck{i}" if i else "chest")
    B["head"] = (NECK[6], C(0, 7.18, 6.70), "neck6"); B["jaw"] = (C(0, 5.40, 6.863), C(0, 7.00, 6.39), "head")
    for i in range(8): B[f"tail{i + 1}"] = (TAIL[i], TAIL[i + 1], f"tail{i}" if i else "hips")
    for q, sx in ((".L", -1), (".R", 1)):
        m = lambda v: v * C(sx, 1, 1); L = [("thigh", (.78, -1.35, 3.05), (1.18, -.62, 1.86), "hips"), ("shin", (1.18, -.62, 1.86), (1.20, -1.98, 1.02), "thigh"), ("foot", (1.20, -1.98, 1.02), (1.22, -1.55, .16), "shin"), ("toes", (1.22, -1.55, .16), (1.24, -.75, .10), "foot"),
            ("upper_arm", (.80, 1.30, 2.95), (1.14, .62, 1.98), "chest"), ("forearm", (1.14, .62, 1.98), (1.14, 1.12, .78), "upper_arm"), ("hand", (1.14, 1.12, .78), (1.16, 1.40, .14), "forearm"), ("paw", (1.16, 1.40, .14), (1.18, 2.00, .10), "hand"),
            ("wing_arm", (.62, .95, 3.95), (2.35, .15, 5.00), "chest"), ("wing_fore", (2.35, .15, 5.00), tuple(WRIST), "wing_arm")] + [(f"w{i}a", tuple(WRIST), tuple(FIN[i][0]), "wing_fore") for i in FIN] + [(f"w{i}b", tuple(FIN[i][0]), tuple(FIN[i][1]), f"w{i}a") for i in FIN]
        for n, a, b, p in L: B[n + q] = (m(C(*a)), m(C(*b)), p if p in ("hips", "chest") else p + q)
    return B
SKEL = skeleton()


def make(s):
    from bestiary import teeth, rings
    s.light = "#58e0dc"; sc, pl, bo, go = "scale", "plate", "horn", "relic"; r = s.rng; s.paint.update(scale=dict(a="#8d9298", b="#454f60", r=.46, cut=("scale", .020, 7.5), wear="#b9b8b0"), fine=dict(a="#8d9298", b="#454f60", r=.44, cut=("scale", .0065, 20.), wear="#b9b8b0"), plate=dict(a="#aaa28f", b="#5e5a55", r=.44, cut=("ridge", .006, 7), wear="#d6cfbd"), horn=dict(a="#a59a82", b="#3f3b38", r=.42, cut=("ridge", .010, 9), wear="#e9dfc6"), relic=dict(a="#8d713c", b="#4a4433", r=.42, m=1, cut=("dent", .010, 5), wear="#c5a05c"), claw=dict(a="#2b2f38", b="#14161b", r=.32, cut=("skin", .002, 9), wear="#6a6f78"), gum=dict(a="#3c2530", b="#1f1219", r=.35, cut=("skin", .004, 14)))
    s.paint["eye"] = dict(a="#0c2a2c", b="#0c2a2c", r=.12, cut=None, lit=1, light="#8ff5ea"); s.paint["glow"].update(light="#3fc9c6", a="#0d2a30", b="#0a1c24")
    # the trunk: a keel deep enough to anchor wings, a waist, strong hips
    s.ball(C(0, .95, 3.18), C(.92, 1.30, 1.10), sc, "chest", .30); s.ball(C(0, 1.10, 2.62), C(.50, 1.10, .62), sc, "chest", .30); s.ball(C(0, -.10, 3.18), C(.68, 1.15, .72), sc, "spine", .35); s.ball(C(0, -1.20, 3.12), C(.72, .95, .76), sc, "hips", .32); s.ball(C(0, .75, 3.98), C(.66, 1.05, .42), sc, "chest", .30)
    nk = spline(NECK, 7); s.tube([C(0, 1.10, 3.30)] + list(nk), [.95, .80, .62, .50, .425, .375, .335, .30], sc, ["chest", "chest"] + [{f"neck{i}": .5, f"neck{i + 1}": .5} for i in range(1, 6)] + ["neck6"], .22, (C(1, 0, 0), .84), n=20)
    s.tube([C(0, -1.0, 3.12)] + TAIL, [.70, .55, .44, .35, .275, .215, .160, .115, .075, .025], sc, ["hips", "hips"] + [{f"tail{i}": .5, f"tail{i + 1}": .5} for i in range(1, 8)] + ["tail8"], .20, (C(1, 0, 0), .86), n=30)
    for q, sx in ((".L", -1), (".R", 1)):
        m = lambda x, y, z: C(sx * x, y, z)
        # hind leg: heavy haunch, long shin, a hock carried high
        T, S, F, D = ("thigh" + q, "shin" + q, "foot" + q, "toes" + q); s.ball(m(.72, -1.22, 2.72), C(.46, .92, 1.02), sc, {"hips": .35, T: .65}, .20, rotm("X", 24)); s.tube([m(.80, -1.20, 2.75), m(1.05, -.90, 2.25), m(1.18, -.66, 1.86)], [.60, .48, .30], sc, [T, T, {T: .5, S: .5}], .14); s.ball(m(1.18, -.56, 1.90), C(.20, .20, .24), sc, {T: .5, S: .5}, .08)
        s.tube([m(1.18, -.68, 1.84), m(1.22, -1.20, 1.55), m(1.20, -1.95, 1.05)], [.31, .30, .155], sc, [{T: .5, S: .5}, S, {S: .6, F: .4}], .10); s.rod([m(1.20, -1.72, 1.32), m(1.20, -2.05, 1.12), m(1.20, -2.28, 1.10)], [.10, .08, .005], bo, S, 7, 7); s.tube([m(1.20, -1.97, 1.02), m(1.22, -1.75, .56), m(1.22, -1.56, .20)], [.165, .155, .185], sc, [{S: .5, F: .5}, F, {F: .5, D: .5}], .07)
        # fore leg: a hand that can hold a parapet
        A, G, H, W = ("upper_arm" + q, "forearm" + q, "hand" + q, "paw" + q); s.ball(m(.80, 1.22, 2.72), C(.42, .68, .86), sc, {"chest": .4, A: .6}, .18, rotm("X", -26)); s.tube([m(.92, 1.10, 2.60), m(1.06, .84, 2.25), m(1.14, .63, 1.98)], [.44, .36, .235], sc, [A, A, {A: .5, G: .5}], .10); s.ball(m(1.14, .54, 2.00), C(.14, .15, .17), sc, {A: .5, G: .5}, .06)
        s.tube([m(1.14, .64, 1.96), m(1.16, .84, 1.50), m(1.14, 1.11, .80)], [.245, .25, .145], sc, [{A: .5, G: .5}, G, {G: .6, H: .4}], .08); s.tube([m(1.14, 1.12, .78), m(1.16, 1.30, .36), m(1.16, 1.40, .18)], [.148, .138, .168], sc, [{G: .5, H: .5}, H, {H: .5, W: .5}], .06)
        for c, b, n, L, rr in ((m(1.22, -1.52, .13), D, 4, .78, .124), (m(1.16, 1.42, .12), W, 4, .64, .100)):
            for i in range(n):
                a = (i - 1.5) * .34; d = C(math.sin(a), math.cos(a), 0); s.tube([c + C(0, 0, .02), c + d * L * .45 + C(0, 0, .11), c + d * L * .82 + C(0, 0, .02), c + d * L + C(0, 0, -.01)], [rr * 1.15, rr, rr * .86, rr * .72], sc, b, .035); s.rod([c + d * L * .86 + C(0, 0, .02), c + d * (L + .12) + C(0, 0, .07), c + d * (L + .27) + C(0, 0, .0), c + d * (L + .36) + C(0, 0, -.10)], np.array([.85, .80, .45, .03]) * rr, "claw", b, 8, 9)
            s.rod([c + C(0, -.05, .04), c + C(-sx * .10, -.24, .05), c + C(-sx * .12, -.40, -.08)], [rr * .8, rr * .6, .004], "claw", b, 7, 7)
        # the arm of the wing: as strong as a leg, for it carries everything
        X, Y = "wing_arm" + q, "wing_fore" + q; e, w = SKEL[X][1], SKEL[Y][1]; s.ball(m(.60, .75, 3.80), C(.42, .85, .52), sc, {"chest": .7, X: .3}, .26, rotm("Y", sx * -30)); s.tube([m(.55, .95, 3.90), m(1.35, .58, 4.42), e], [.40, .31, .17], sc, [{"chest": .5, X: .5}, X, {X: .5, Y: .5}], .16); s.tube([e, e * .55 + w * .45 + C(0, .02, .05), w], [.17, .175, .115], sc, [{X: .5, Y: .5}, Y, Y], .08); s.ball(w, C(.17, .17, .15), sc, Y, .06)
        s.rod([w + m(0, .05, .02), w + m(.08, .38, .10), w + m(.02, .66, -.06), w + m(-.05, .74, -.26)], [.10, .085, .05, .004], "claw", Y, 8, 10)
        for i in FIN: a, b = m(*FIN[i][0]), m(*FIN[i][1]); k = 1.25 if i == 1 else 1.; s.tube([w, w * .4 + a * .6, a], np.array([.088, .066, .062]) * k, sc, f"w{i}a" + q, .05); s.tube([a, a * .5 + b * .5 + C(0, 0, .06), b], np.array([.060, .043, .012]) * k, sc, [{f"w{i}a" + q: .5, f"w{i}b" + q: .5}, f"w{i}b" + q, f"w{i}b" + q], .03)
        # plates over shoulder and haunch
        for k in range(4): s.ball(m(.93 + .05 * k, 1.34 - .16 * k, 3.05 - .26 * k), C(.10, .30 - .03 * k, .23), pl, {"chest": .3, A: .7}, .016, rotm("Y", sx * 14) @ rotm("X", -24), p=2.5); s.ball(m(1.00 + .05 * k, -1.18 + .10 * k, 3.06 - .28 * k), C(.10, .34 - .03 * k, .25), pl, T, .016, rotm("Y", sx * 14) @ rotm("X", 20), p=2.5)
    # breast and throat: broad scutes that lap downward
    P = [C(0, -1.05, 2.40), C(0, -.2, 2.32), C(0, .6, 2.10), C(0, 1.45, 2.12), C(0, 2.10, 2.75), C(0, 2.72, 3.42), C(0, 3.32, 4.20), C(0, 3.72, 5.10), C(0, 3.98, 5.92), C(0, 4.38, 6.52), C(0, 4.95, 6.86)]; Wd = [.40, .44, .50, .54, .50, .42, .34, .29, .26, .235, .20]; Bn = ["hips", "spine", "chest", "chest", {"chest": .5, "neck1": .5}, "neck1", "neck2", "neck3", "neck4", "neck5", "neck6"]; n = 34; pp = spline(P, n); ww = np.interp(np.linspace(0, 10, n), np.arange(11), Wd); wb = np.array([s.ww(b) for b in Bn]); T = np.gradient(pp, axis=0)
    for i in range(n): t = T[i] / np.linalg.norm(T[i]); a = math.degrees(math.atan2(t[2], t[1])); u = i / (n - 1) * 10; j = min(int(u), 9); s.ball(pp[i], C(ww[i], .20, .115), pl, wb[j] * (1 - u + j) + wb[j + 1] * (u - j), .012, rotm("X", a + 9), p=2.6)
    # what glows: only gill slits low on the neck, where the storm is kept
    for sx in (-1, 1):
        for k in range(4): c = C(sx * (.435 - .022 * k), 2.78 + .15 * k, 3.98 + .27 * k); R = rotm("X", 28); s.ball(c, C(.15, .035, .16), "void", f"neck{2 if k < 2 else 3}", .02, R, sub=True); s.ball(c - C(sx * .085, 0, 0), C(.07, .028, .13), "glow", f"neck{2 if k < 2 else 3}", .004, R)
    # ---- the head: a long, hard wedge, hooked at the lip, brows like eaves
    h = "head"; s.ball(C(0, 5.18, 7.20), C(.31, .42, .28), 'fine', h, .10); s.tube([C(0, 5.35, 7.16), C(0, 5.85, 7.07), C(0, 6.35, 6.95), C(0, 6.68, 6.85)], [.265, .205, .150, .105], 'fine', h, .08, (C(0, 0, 1), .80)); s.ball(C(0, 6.72, 6.83), C(.105, .13, .085), pl, h, .03); s.rod([C(0, 6.74, 6.86), C(0, 6.87, 6.79), C(0, 6.87, 6.66)], [.060, .040, .004], bo, h, 7, 7)
    s.ball(C(0, 5.95, 7.19), C(.052, .60, .050), pl, h, .06, rotm("X", -11), p=2.2); s.ball(C(0, 5.30, 7.40), C(.19, .30, .085), pl, h, .03, rotm("X", 6), p=2.4)
    s.tube([C(0, 5.28, 6.98), C(0, 5.80, 6.76), C(0, 6.30, 6.66), C(0, 6.58, 6.63)], [.17, .115, .088, .062], 'fine', "jaw", .02, (C(0, 0, 1), .72)); s.ball(C(0, 6.60, 6.60), C(.070, .09, .06), pl, "jaw", .02); s.box(C(0, 6.10, 6.815), C(.30, .62, .030), "gum", "jaw", rotm("X", -9.5), .015, .015, True); s.rod([C(0, 5.55, 6.86), C(0, 5.95, 6.80), C(0, 6.35, 6.74), C(0, 6.48, 6.75)], [.085, .080, .050, .008], "gum", "jaw", 8, 9, .35)
    for sx in (-1, 1):
        s.ball(C(sx * .215, 5.52, 7.255), C(.085, .24, .060), pl, h, .03, rotm("X", -16) @ rotm("Z", sx * 10), p=2.3); s.ball(C(sx * .270, 5.600, 7.150), C(.075, .115, .056), "void", h, .02, sub=True); s.ball(C(sx * .205, 5.598, 7.150), .062, "eye", h, .003); s.ball(C(sx * .2585, 5.604, 7.150), C(.012, .013, .046), "void", h, .002); s.tube([C(sx * .225, 5.480, 7.150), C(sx * .262, 5.59, 7.098), C(sx * .215, 5.715, 7.110)], [.022, .026, .018], 'fine', h, .012); s.tube([C(sx * .235, 5.470, 7.185), C(sx * .272, 5.585, 7.212), C(sx * .220, 5.725, 7.165)], [.028, .032, .018], pl, h, .012)
        s.ball(C(sx * .255, 5.33, 7.02), C(.085, .22, .15), 'fine', h, .06); s.ball(C(sx * .075, 6.62, 6.915), C(.026, .055, .020), "void", h, .012, rotm("Z", sx * 24), sub=True); s.tube([C(sx * .185, 5.65, 6.955), C(sx * .130, 6.15, 6.875), C(sx * .075, 6.62, 6.795)], [.036, .034, .030], pl, h, .015); s.tube([C(sx * .135, 5.60, 6.80), C(sx * .095, 6.10, 6.705), C(sx * .055, 6.50, 6.665)], [.030, .028, .024], pl, "jaw", .015)
        teeth(s, C(sx * .165, 5.78, 6.945), C(sx * .062, 6.66, 6.795), 13, .115, .0185, -1, h, "plate"); teeth(s, C(sx * .118, 5.76, 6.765), C(sx * .048, 6.52, 6.670), 11, .092, .0165, 1, "jaw", "plate")
        # the broken ring: each horn sweeps out, up and back in; the right one lost its end
        ring = [C(sx * .17, 5.10, 7.38), C(sx * .55, 4.90, 7.52), C(sx * .92, 4.62, 7.92), C(sx * 1.05, 4.36, 8.48), C(sx * .90, 4.16, 9.04), C(sx * .52, 4.04, 9.42), C(sx * .12, 4.00, 9.56)]; rad = [.150, .145, .128, .108, .085, .058, .010]
        if sx > 0: ring, rad = ring[:5] + [C(.70, 4.08, 9.26)], rad[:5] + [.070]
        path = s.rod(ring, rad, bo, h, 12, 34 if sx < 0 else 28, 1.25, .03)
        for k, t in enumerate((.20, .36, .52, .67, .82)):
            j = int(t * (len(path) - 1)); d = path[j] - C(0, 4.55, 8.35); d[1] *= .2; d /= np.linalg.norm(d); L = (.30, .46, .36, .50, .28)[k]; s.rod([path[j], path[j] + d * L * .5 + C(0, -.05, 0), path[j] + d * L + C(0, -.14, 0)], [.062, .042, .004], bo, h, 7, 7)
        for t in (.26, .58): j = int(t * (len(path) - 1)); tg = path[j + 1] - path[j - 1]; rings(s, path[j], np.interp(t, np.linspace(0, 1, len(rad)), rad) * 1.16, .024, go, h, tg, 18, 6)
        for k in range(4): a = C(sx * .27, 5.18 - .06 * k, 7.18 - .11 * k); L = (.62, .78, .62, .40)[k]; d = C(sx * .62, -.95, .16 - .20 * k); d /= np.linalg.norm(d); s.rod([a, a + d * L * .5 + C(0, 0, .03), a + d * L], [.055, .036, .004], bo, h, 7, 8)      # swept cheek spines
    # vanes down the back: thin crescents, tall on the neck, gone over the wings, low along the tail
    def vane(c, d, L, w, b): d = d / np.linalg.norm(d); s.rod([c - d * .10, c + d * L * .38 + C(0, .06 * L, 0), c + d * L * .75 + C(0, -.06 * L, 0), c + d * L + C(0, -.34 * L, 0)], np.array([.95, 1., .62, .04]) * w, pl, b, 10, 10, .22, 0., 1.7)
    N = 15; pn = spline(NECK, N); tn = np.gradient(pn, axis=0)
    for i in range(1, N - 1): t = tn[i] / np.linalg.norm(tn[i]); up = C(0, -t[2], t[1]); u = i / (N - 1); R = float(np.interp(u, [0, .2, .5, 1], [.74, .56, .40, .30])); j = min(6, 1 + int(u * 6)); vane(pn[i] + up * R * .92, up + t * -.55, .34 + .34 * math.sin(math.pi * min(1, u * 1.15)), .105, f"neck{j}")
    for i, y in enumerate(np.linspace(1.35, -1.7, 9)): vane(C(0, y, float(np.interp(y, [-1.8, -1., 0, .8, 1.4], [3.62, 3.86, 4.02, 4.36, 4.22]))), C(0, -.7, 1), .22 + .03 * (i % 2), .10, "chest" if y > .5 else "spine" if y > -.75 else "hips")
    M = 19; tp = spline(TAIL, M); tt = np.gradient(tp, axis=0)
    for i in range(1, M - 3): t = tt[i] / np.linalg.norm(tt[i]); up = C(0, t[2], -t[1]); up = up * np.sign(up[2]); u = i / (M - 1); R = float(np.interp(u, np.linspace(0, 1, 9), [.55, .44, .35, .275, .215, .160, .115, .075, .025])); vane(tp[i] + up * R * .9, up + t * .5, .30 * (1 - .55 * u), .085 * (1 - .4 * u), f"tail{min(8, 1 + int(u * 8))}")
    # the end of the tail answers the crest: a small open ring of two blades
    e = TAIL[8]
    for sx in (-1, 1): s.rod([e + C(0, .55, -.02), e + C(sx * .30, .22, .02), e + C(sx * .50, -.25, .05), e + C(sx * .44, -.75, .08), e + C(sx * .16, -1.08, .10)], [.05, .10, .13, .10, .006], bo, "tail8", 10, 18, .35)
    # the collar the observatory gave it: a graduated ring, sprung open, with a snapped link
    c = NECK[1] * .55 + NECK[2] * .45; ax = NECK[2] - NECK[1]; rings(s, c, .72, .060, go, "neck2", ax, 46, 8, .35, TAU - .25, 1.9); rings(s, c + ax * .10, .74, .024, go, "neck2", ax, 46, 6, .35, TAU - .25); d, u, v = frame(ax)
    for i in range(22): a = .5 + (TAU - .9) * i / 21; e = u * math.cos(a) + v * math.sin(a); s.rod([c + e * .74, c + e * (.86 if i % 3 else .96)], [.026, .016], go, "neck2", 5)
    for i in range(4): p = c + C(.0, .42 + .02 * i, -.60 - .17 * i); rings(s, p, .095, .026, go, "neck2", C(1, 0, .2) if i % 2 else C(.2, 1, 0), 16, 6)
    def tint(P, N, Co, idx, mats, mid):
        k = np.isin(idx, [j for j, m in enumerate(mats) if m in ("scale", "fine")]); y, z, x = P[:, 1], P[:, 2], np.abs(P[:, 0]); back = ss(.15, .85, N[:, 2]) * (z > 2.6); far = np.maximum.reduce([ss(-4.5, -10.5, y), ss(1.3, .35, z) * (y > -2.6), ss(2.6, 5.2, x), ss(4.2, 5.4, y) * ss(6.95, 7.25, z)]); f = np.clip(np.maximum(back * .92, far * .95) + .16 * mid, 0, 1) * k; f = f[:, None]; blue = np.array(lin("#182c4c")); g = Co * (1 - f) + blue * (.35 + 1.0 * Co.mean(1, keepdims=True) / .25) * f
        fl = ss(.2, .55, vnoise(P * 1.6, 91) + .3 * vnoise(P * 6, 92))[:, None] * k[:, None] * (1 - f) * .30; g = g * (1 - fl) + np.array(lin("#6f7f97")) * fl
        ho = np.isin(idx, [j for j, m in enumerate(mats) if m == "horn"])[:, None] * ss(8.3, 9.3, z)[:, None] * .75; return g * (1 - ho) + np.array(lin("#27405f")) * ho
    s.tint = tint


# ------------------------------------------------------------------------------------------------ the sails
def membrane(sx, nu=13, nv=22):
    """Skin between the finger bones, the arm and the flank, hollowed like a sail. Yields points, faces, uv and bone weights."""
    q = ".L" if sx < 0 else ".R"; V, F, U, W = [], [], [], []
    def ray(i, t):      # a point and its weights along finger i, or along the flank (5)
        if i == 5:
            A = [(C(.55, .55, 4.02), {"chest": .8, "wing_arm" + q: .2}), (C(.72, -.55, 3.55), {"spine": 1.}), (C(.70, -1.75, 3.42), {"hips": 1.}), (C(.42, -2.75, 3.12), {"tail1": 1.})]; u = t * 3; j = min(int(u), 2); f = u - j; w = {}
            for (p, b), k in ((A[j], 1 - f), (A[j + 1], f)):
                for n, x in b.items(): w[n] = w.get(n, 0) + x * k
            return A[j][0] * (1 - f) + A[j + 1][0] * f, w
        a, b = FIN[i]; L1, L2 = np.linalg.norm(a - WRIST), np.linalg.norm(b - a); d = t * (L1 + L2); k = ss(L1 - .35, L1 + .35, d)
        return (WRIST + (a - WRIST) * d / L1 if d < L1 else a + (b - a) * (d - L1) / L2), {f"w{i}a" + q: 1 - k, f"w{i}b" + q: k}
    def patch(r0, r1, sag, bay, uoff):
        base = len(V)
        for j in range(nv):
            t = j / (nv - 1)
            for i in range(nu):
                u = i / (nu - 1); e = 4 * u * (1 - u); tt = t * (1 - bay * e * t ** 3); (p, a), (o, b) = r0(tt), r1(tt); x = p * (1 - u) + o * u; x = x + C(0, 0, -sag * e * math.sin(math.pi * min(1, t * .9 + .05))); w = {}
                for m, k in ((a, 1 - u), (b, u)):
                    for n, v in m.items(): w[n] = w.get(n, 0) + v * k
                V.append(x * C(sx, 1, 1)); W.append(w); U.append((min(.999, (x[0]) / 11.2), (x[1] + 6.2) / 9.0))
        for j in range(nv - 1):
            for i in range(nu - 1): k = base + j * nu + i; f = [k, k + 1, k + nu + 1, k + nu]; F.append(f if sx > 0 else f[::-1])
    for i in (1, 2, 3): patch(lambda t, i=i: ray(i, t), lambda t, i=i: ray(i + 1, t), .30, (.20, .22, .24)[i - 1], 0)
    e = C(2.35, .15, 5.0)
    def armline(t): return ray(4, t)
    def flank(t):       # from the elbow down to the flank and hip
        k = ss(0, .30, t); p, w = ray(5, t); return p, w
    def mid(t): (p, a), (o, b) = ray(4, t), ray(5, t); m = e * (1 - ss(0, .9, t)) + (p * .5 + o * .5) * ss(0, .9, t); k = 1 - ss(0, .9, t); w = {n: v * .5 * (1 - k) for n, v in a.items()}; [w.__setitem__(n, w.get(n, 0) + v * .5 * (1 - k)) for n, v in b.items()]; w["wing_arm" + q] = w.get("wing_arm" + q, 0) + k * .5; w["wing_fore" + q] = w.get("wing_fore" + q, 0) + k * .5; return m, w
    patch(armline, mid, .24, .14, 0); patch(mid, flank, .24, .14, 0)
    # the leading edge: a narrow web before the arm
    def lead(t): p = [C(.45, 1.45, 4.05), C(2.10, 1.45, 4.95), WRIST][min(2, int(t * 2))]; n = [C(.45, 1.45, 4.05), C(2.10, 1.45, 4.95), WRIST][min(2, int(t * 2) + 1)]; f = t * 2 - int(t * 2); w = {"chest": max(0, 1 - 2 * t), "wing_arm" + q: 1 - abs(1 - 2 * t) if t < .5 else (1 - t) * 1., "wing_fore" + q: max(0, 2 * t - 1)}; return p * (1 - f) + n * f, w
    def armb(t): a, m, b = C(.60, .95, 3.95), e, WRIST; return (a * (1 - 2 * t) + m * 2 * t, {"chest": max(0, .5 - t), "wing_arm" + q: .5 + t}) if t < .5 else (m * (2 - 2 * t) + b * (2 * t - 1), {"wing_arm" + q: 1 - t, "wing_fore" + q: t})
    patch(lead, armb, .05, 0., 0); return np.array(V), F, np.array(U), W


def sail_image(OUT, n=2048):
    """Deep blue skin, thinner and paler between the bones, fine branching vessels, and the sky's own points of light, very few."""
    y, x = np.mgrid[0:n, 0:n].astype(np.float32) / n; P = np.stack([x * 11.2, y * 9.0 - 6.2, 0 * x], -1).reshape(-1, 3); blue = np.array([.020, .046, .100]); teal = np.array([.050, .135, .175]); ivory = np.array([.30, .32, .33])
    d = np.full(len(P), 9.); al = np.zeros(len(P))
    for i, (a, b) in FIN.items():
        for p, o in ((WRIST, a), (a, b)): p, o = p * C(1, 1, 0), o * C(1, 1, 0); L = o - p; t = np.clip(((P - p) @ L) / (L @ L), 0, 1); d = np.minimum(d, np.linalg.norm(P - p - t[:, None] * L, axis=1))
    w = P - WRIST * C(1, 1, 0); ang = np.arctan2(w[:, 1], w[:, 0]); rad = np.linalg.norm(w, axis=1); n1 = vnoise(P * 1.1, 3); n2 = vnoise(P * 4., 4); v1 = np.abs(vnoise(np.stack([ang * 9 + .35 * n1, rad * .55 + .2 * n2, 0 * ang], 1), 5)); v2 = np.abs(vnoise(np.stack([ang * 22 + .6 * n1, rad * 1.6 + .3 * n2, 0 * ang], 1), 6)); ves = np.maximum(ss(.10, .0, v1), .55 * ss(.10, .0, v2)); thin = ss(.05, 1.1, d); c = blue + (teal - blue) * (thin * (.55 + .35 * n1))[:, None]; c = c * (1 - .62 * ves)[:, None]; k = ss(.30, .03, d)[:, None]; c = c * (1 - k * .6) + ivory * k * .25 + 0; c *= (1 + .18 * n2 + .10 * vnoise(P * 17, 7))[:, None]; bruise = ss(.25, .6, vnoise(P * .7, 8))[:, None] * .35; c = c * (1 - bruise) + np.array([.055, .040, .110]) * bruise
    em = np.zeros((len(P), 3)); rg = np.random.default_rng(12); st = np.stack([rg.uniform(4.2, 10.4, 90), rg.uniform(-5, 1.8, 90)], 1); sz = rg.uniform(.012, .034, 90) * np.where(rg.random(90) > .85, 1.7, 1.); Q = P[:, :2].astype(np.float32)
    for (a, b), z in zip(st, sz):
        i0, i1 = int((a - .2) / 11.2 * n), int((a + .2) / 11.2 * n); j0, j1 = int((b + 6.0) / 9 * n), int((b + 6.4) / 9 * n); i0, j0 = max(i0, 0), max(j0, 0); g = np.add.outer(np.arange(j0, min(j1, n)) * n, np.arange(i0, min(i1, n))).reshape(-1); r2 = ((Q[g] - [a, b]) ** 2).sum(1); em[g] += np.exp(-r2 / z ** 2)[:, None] * np.array([.35, .95, 1.])
    def img(nm, a, cs):
        i = bpy.data.images.new(nm, n, n, alpha=False); i.colorspace_settings.name = cs; a = np.clip(a, 0, 1); a = np.where(a < .0031, a * 12.92, 1.055 * np.maximum(a, 1e-6) ** (1 / 2.4) - .055); i.pixels.foreach_set(np.concatenate([a, np.ones((len(a), 1))], 1).astype(np.float32).reshape(-1)); i.filepath_raw = f"{OUT}/{nm}.png"; i.file_format = "PNG"; i.save(); return i
    return img("sky_dragon_sail_color", c, "sRGB"), img("sky_dragon_sail_emit", em, "sRGB")


def extra(s, OUT, LOOK):
    import surfaces
    ci, ei = sail_image(OUT, 1024 if LOOK else 2048); m = bpy.data.materials.new("sky_dragon_sail"); m.use_nodes = True; g = surfaces.G(m); bs = g.n["Principled BSDF"]; t = g.add("TexImage"); t.image = ci; e = g.add("TexImage"); e.image = ei; g.link(t.outputs[0], bs.inputs["Base Color"]); g.link(e.outputs[0], bs.inputs["Emission Color"]); bs.inputs["Emission Strength"].default_value = 1.6; bs.inputs["Roughness"].default_value = .55; out = []
    for sx in (-1, 1):
        V, F, U, W = membrane(sx); me = bpy.data.meshes.new("sail"); me.from_pydata(V.tolist(), [], F); me.polygons.foreach_set("use_smooth", [True] * len(F)); uv = me.uv_layers.new(name="UVMap"); li = np.empty(len(me.loops), np.int32); me.loops.foreach_get("vertex_index", li); uv.data.foreach_set("uv", U[li].astype(np.float32).reshape(-1)); o = bpy.data.objects.new("sail" + (".L" if sx < 0 else ".R"), me); bpy.context.collection.objects.link(o); me.materials.append(m); X = np.zeros((len(V), len(s.nm)))
        for i, w in enumerate(W):
            for n, v in w.items(): X[i, s.I[n]] = v
        out.append((o, X))
    return out

def heavier_head(P, W, names):
    """Broader and a quarter longer in the skull than it was drawn, with the ring over the brow drawn in."""
    P = np.asarray(P, float); w = np.clip(W[:, names.index("head")] + W[:, names.index("jaw")], 0, 1); o = NECK[6]; t = np.clip((P[:, 1] - 4.65) / .6, 0, 1); t = t * t * (3 - 2 * t)
    up = np.clip((P[:, 2] - 7.35) / .4, 0, 1); q = P.copy(); q[:, 0] += np.sign(P[:, 0]) * np.minimum(np.abs(P[:, 0]), .30) * .52 * np.maximum(t, 1 - up); k = .80 + .45 * t; q = o + (q - o) * k[:, None]
    return P + (q - P) * w[:, None]
