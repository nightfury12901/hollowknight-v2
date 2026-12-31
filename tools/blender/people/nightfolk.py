"""The enemies that stopped being people: sculpted onto the skeletons of the old human-built cast, so every attack keeps its timing.
Forward is +Y, z up, _l bones at negative x. k = 1 for a figure whose skull starts 1.72 m up."""
from sculpt import *
FING = ("index", "middle", "ring", "pinky")
def body(s):
    J = {n: s.h(n) for n in s.B}; k = J["head"][2] / 1.72; s.k = k; return J, k, V3
def arms(s): return (("_l", -1), ("_r", 1))


def fingers(s, q, r, mat, claw="claw", L=.06, cr=.6, thumb=True, skip=()):
    for f in FING + (("thumb",) if thumb else ()):
        if f in skip or f"{f}_01{q}" not in s.B: continue
        b = [f"{f}_0{i}{q}" for i in (1, 2, 3)]; p = [s.h(b[0]), s.h(b[1]), s.h(b[2]), s.t(b[2])]; s.tube([s.h("hand" + q) * .5 + p[0] * .5] + p, np.array([1.15, 1., .92, .84, .62]) * r, mat, ["hand" + q, b[0], b[1], b[2], b[2]], r * .5)
        for j in (1, 2): s.ball(p[j], r * 1.12, mat, b[j], r * .5)
        d = p[3] - p[2]; d /= np.linalg.norm(d); e = p[3] - d * r * .6
        if L: s.rod([e, e + d * L * .5 + V3(0, 0, .10 * L), e + d * L - V3(0, 0, .12 * L)], [r * cr * 1.25, r * cr, r * .04], claw, b[2], 7, 6)


def bead(s, c, r, mat, bone, seg=10):
    r = np.broadcast_to(np.asarray(r, float), 3); V, F = [], []; m = 6
    for i in range(m + 1):
        for j in range(seg): a, b = math.pi * i / m, TAU * j / seg; V.append(np.asarray(c) + r * V3(math.sin(a) * math.cos(b), math.sin(a) * math.sin(b), math.cos(a)))
    for i in range(m):
        for j in range(seg): a, b = i * seg + j, i * seg + (j + 1) % seg; F.append([a, a + seg, b + seg, b])
    s.part(V, F, mat, s.ww(bone))


def flesh(s, m, w=1.):
    """What makes a torso read as one: collarbones, chest, the arch under the ribs, the line down the belly, shoulder blades, neck cords."""
    k, C = s.k, V3; c3 = s.h("spine_03"); J = s.h
    for sx, q in ((-1, "_l"), (1, "_r")):
        u = J("upperarm" + q); s.tube([C(sx * .014 * k, c3[1] + .115 * k, c3[2] + .285 * k), C(sx * .09 * k, c3[1] + .125 * k, c3[2] + .300 * k), u * .85 + C(0, .03, .035) * k], np.array([.012, .0115, .015]) * k, m, ["spine_03", {"spine_03": .6, "clavicle" + q: .4}, "clavicle" + q], .014 * k)
        s.ball(C(sx * .072 * w * k, c3[1] + .088 * k, c3[2] + .205 * k), C(.078 * w, .040, .058) * k, m, "spine_03", .025 * k, rotm("Y", sx * 16)); s.ball(C(sx * .085 * k, c3[1] - .085 * k, c3[2] + .185 * k), C(.062, .030, .090) * k, m, {"spine_03": .8, "clavicle" + q: .2}, .025 * k, rotm("Y", -sx * 14))
        s.tube([J("head") + C(sx * .038, .0, .0) * k, C(sx * .016 * k, c3[1] + .105 * k, c3[2] + .290 * k)], [.012 * k, .010 * k], m, ["head", "spine_03"], .014 * k)
        s.tube([C(sx * .012, .150, .115) * k + c3, C(sx * .060, .140, .045) * k + c3, C(sx * .110, .085, -.02) * k + c3], .0065 * k, "void" if False else m, "spine_03", .014 * k, sub=True)
        for i in range(3): s.ball(J("spine_01") + C(sx * .026, .072 + .004 * i, -.015 + .046 * i) * k, C(.024, .015, .020) * k, m, {"spine_01": .6, "spine_02": .4}, .010 * k)


def limb(s, q, r, mat, knots=1.):
    """A lean arm with a real shoulder, muscle bellies and knuckly joints."""
    a, b, c = s.h("upperarm" + q), s.h("lowerarm" + q), s.h("hand" + q); U, F, G, K = "upperarm" + q, "lowerarm" + q, "hand" + q, "clavicle" + q
    s.ball(a, V3(1.55, 1.45, 1.5) * r, mat, {K: .4, U: .6}, r); s.tube([a, a * .55 + b * .45 + V3(0, .25 * r, 0), b], np.array([1.18, 1.12, .78]) * r, mat, [U, U, {U: .5, F: .5}], r * .6, n=6); s.ball(b, r * .92 * knots, mat, {U: .5, F: .5}, r * .5)
    s.tube([b, b * .68 + c * .32, c], np.array([.86, .98, .56]) * r, mat, [{U: .5, F: .5}, F, F], r * .5, n=6); s.ball(c, r * .66 * knots, mat, {F: .5, G: .5}, r * .4)
    m = c * .35 + s.h("middle_01" + q) * .65; s.ball(m, V3(.80, .95, .80) * r, mat, G, r * .5); s.tube([c, m], [r * .6, r * .75], mat, G, r * .4)


def leg(s, q, sx, r, mat, foot=None):
    a, b, c, d = s.h("thigh" + q), s.h("calf" + q), s.h("foot" + q), s.h("ball" + q); U, F, G = "thigh" + q, "calf" + q, "foot" + q
    s.ball(a + V3(-sx * .35 * r, -.2 * r, .1 * r), V3(1.05, 1.15, 1.2) * r, mat, {"pelvis": .5, U: .5}, r); s.tube([a + V3(-sx * .15 * r, 0, 0), a * .6 + b * .4 + V3(sx * .05 * r, .22 * r, 0), b], np.array([1.18, 1.10, .72]) * r, mat, [U, U, {U: .5, F: .5}], r * .6, n=6); s.ball(b + V3(0, .2 * r, 0), r * .9, mat, {U: .5, F: .5}, r * .5)
    s.tube([b, b * .68 + c * .32 + V3(0, -.35 * r, 0), c], np.array([.82, .98, .50]) * r, mat, [{U: .5, F: .5}, F, F], r * .5, n=6)
    if foot: s.tube([c, d + V3(0, 0, .015)], np.array([.62, .50]) * r, mat, [G, G], r * .4); s.claws(d + V3(0, 0, .012), (0, 1, 0), 3, .55 * r, 1.7 * r, .30 * r, foot, "ball" + q, .1)


def strip(s, P, W, mat, bone, th=.004, tear=.0, u=(1, 0, 0), curl=.0, n=5):
    """A torn band of cloth or smoke along P, W wide, with thickness. bone: one per point, or one."""
    P = spline(P, max(6, 2 * len(P))); m = len(P); w = np.interp(np.linspace(0, 1, m), np.linspace(0, 1, len(W)), W); T = np.gradient(P, axis=0); T /= np.linalg.norm(T, axis=1, keepdims=True); u = np.asarray(u, float); B = np.array([s.ww(b) for b in bone]) if isinstance(bone, list) else np.repeat(s.ww(bone)[None], 2, 0); B = np.array([np.interp(np.linspace(0, 1, m), np.linspace(0, 1, len(B)), B[:, j]) for j in range(B.shape[1])]).T
    cut_ = s.rng.uniform(-1, 1, n) * tear; V, X = [], []
    for sg in (1, -1):
        for i in range(m):
            x = u - T[i] * (u @ T[i]); x /= max(np.linalg.norm(x), 1e-6); nn = np.cross(x, T[i])
            for j in range(n): a = (j / (n - 1) * 2 - 1); V.append(P[i] + x * a * w[i] + nn * (sg * th * (1 - .7 * a * a) + curl * w[i] * a * a + .10 * w[i] * math.sin(i * .9 + a * 3)) + T[i] * cut_[j] * (i / (m - 1)) ** 3); X.append(B[i])
    N = m * n; F = []
    for i in range(m - 1):
        for j in range(n - 1): a = i * n + j; F += [[a, a + 1, a + n + 1, a + n], [N + a, N + a + n, N + a + n + 1, N + a + 1]]
    E = [i * n for i in range(m)] + [(m - 1) * n + j for j in range(1, n)] + [i * n + n - 1 for i in range(m - 2, -1, -1)] + [j for j in range(n - 2, 0, -1)]
    for i in range(len(E)): a, b = E[i], E[(i + 1) % len(E)]; F.append([a, a + N, b + N, b])
    s.part(V, F, mat, np.array(X))


def ribs(s, z0, z1, n, rx, ry, cy, mat, r=.010, gap=.5, bone="spine_03", front=.55):
    for i in range(n):
        t = i / max(1, n - 1); z = z0 + (z1 - z0) * t; w = 1 - .30 * abs(t - .45) - .18 * (1 - t)
        for sx in (-1, 1): s.rod([V3(sx * math.sin(a) * rx * w, cy + -math.cos(a) * ry * w, z - .045 * s.k * (a / math.pi) * 1.6) for a in np.linspace(.12, math.pi * front + .9, 9)], np.linspace(1.15, gap, 9) * r, mat, bone, 6)


def skull(s, c, u, mat, socket="void", jaw=True, eye="eye", er=.012, wide=1.):
    """A starved head: cranium, cheekbones, brow, sockets with a light far back, an open jaw."""
    C = V3; s.ball(c + C(0, -.012, .062) * u, C(.074 * wide, .096, .084) * u, mat, "head", .03 * u); s.tube([c + C(0, .035, .030) * u, c + C(0, .062, -.030) * u], [.052 * u, .034 * u], mat, "head", .03 * u); s.ball(c + C(0, .074, .055) * u, C(.060 * wide, .022, .016) * u, mat, "head", .018 * u)
    for sx in (-1, 1): s.ball(c + C(sx * .050 * wide, .052, .004) * u, C(.020, .034, .014) * u, mat, "head", .016 * u); s.ball(c + C(sx * .031 * wide, .088, .030) * u, C(.021, .034, .017) * u, socket, "head", .010 * u, sub=True); bead(s, c + C(sx * .031 * wide, .072, .030) * u, er * u, eye, "head")
    s.ball(c + C(0, .100, -.004) * u, C(.010, .022, .017) * u, socket, "head", .006 * u, sub=True)
    if jaw: s.ball(c + C(0, .082, -.052) * u, C(.026, .050, .022) * u, socket, "head", .010 * u, sub=True); s.tube([c + C(-.045, .018, -.040) * u, c + C(-.026, .066, -.092) * u, c + C(0, .080, -.100) * u, c + C(.026, .066, -.092) * u, c + C(.045, .018, -.040) * u], np.array([.017, .015, .017, .015, .017]) * u, mat, "head", .012 * u)


# ================================================================================================ the Shade
def shade(s):
    """What is left where a person was cut out of the light. Its front is a starved body, its back is still tearing loose."""
    J, k, C = body(s); s.light = "#b46cff"; r = s.rng; sh = "hide"; s.paint["hide"].update(a="#100e14", b="#050407", r=.50, cut=("ridge", .007, 30), wear="#2a2433"); s.paint["claw"].update(a="#0d0b11", b="#050407", r=.22, wear="#4a3f58"); s.paint["bone"].update(a="#3b3540", b="#17141b", r=.5, wear="#6f657a"); s.paint["cloth"].update(a="#141119", b="#070609", r=.85, wear="#2c2634")
    c3, hp, hd = J["spine_03"], J["pelvis"], J["head"]
    s.ball(c3 + C(0, .02, .16) * k, C(.165, .125, .19) * k, sh, "spine_03", .07 * k); s.tube([hp + C(0, .01, .02) * k, J["spine_02"] + C(0, .035, 0) * k, c3 + C(0, .03, .08) * k], np.array([.085, .066, .095]) * k, sh, ["pelvis", "spine_02", "spine_03"], .05 * k, (C(0, 1, 0), .8)); s.ball(hp + C(0, 0, -.02) * k, C(.125, .095, .085) * k, sh, "pelvis", .05 * k)
    s.ball(c3 + C(0, .150, .08) * k, C(.085, .10, .13) * k, "void", "spine_03", .03 * k, sub=True); s.ball(c3 + C(0, .055, .10) * k, C(.034, .03, .055) * k, "glow", "spine_03", .004); ribs(s, c3[2] - .03 * k, c3[2] + .22 * k, 6, .150 * k, .120 * k, c3[1] + .03 * k, "bone", .0085 * k, .35)
    flesh(s, sh)
    for q, sx in arms(s): limb(s, q, .050 * k, sh, 1.06); fingers(s, q, .0115 * k, sh, "claw", .085 * k, .8); leg(s, q, sx, .060 * k, sh, "claw")
    # the head: a long blade of a skull that streams away behind, split by one mouth, with four eyes in a slant
    c = hd + C(0, .035, .05) * k; s.tube([J["neck_01"] + C(0, -.03, -.05) * k, c + C(0, -.03, 0) * k], [.052 * k, .042 * k], sh, ["spine_03", "head"], .04 * k)
    s.ball(c + C(0, .02, .045) * k, C(.062, .112, .070) * k, sh, "head", .03 * k); s.tube([c + C(0, .07, .025) * k, c + C(0, .118, -.012) * k, c + C(0, .138, -.036) * k], np.array([.054, .042, .026]) * k, sh, "head", .025 * k, (C(1, 0, 0), .85)); s.tube([c + C(0, .04, .085) * k, c + C(0, -.13, .150) * k, c + C(0, -.32, .185) * k], np.array([.052, .042, .008]) * k, sh, "head", .03 * k)
    s.ball(c + C(0, .110, -.058) * k, C(.040, .075, .020) * k, "void", "head", .006 * k, rotm("X", -12), sub=True); s.tube([c + C(0, .010, -.055) * k, c + C(0, .070, -.108) * k, c + C(0, .118, -.118) * k], np.array([.036, .028, .017]) * k, sh, "head", .010 * k)
    for sx in (-1, 1):
        for (x, y, z, e) in ((.040, .078, .052, .0100), (.049, .038, .072, .0070)): s.ball(c + C(sx * (x + .014), y + .008, z) * k, C(.020, .026, .010) * k, "void", "head", .006 * k, rotm("X", -20), sub=True); bead(s, c + C(sx * (x + .004), y + .004, z) * k, C(e, e * 1.7, e * .6) * k, "eye", "head")
        for i in range(6):
            a_ = math.radians(8 + 15 * i); x, y = math.sin(a_) * .034, .070 + math.cos(a_) * .062; s.rod([c + C(sx * x, y, -.040) * k, c + C(sx * x * .95, y + .004, -.066 - .006 * (i % 2)) * k], [.0036 * k, .0004], "bone", "head", 5); s.rod([c + C(sx * x * .8, y - .012, -.098) * k, c + C(sx * x * .8, y - .004, -.076) * k], [.0034 * k, .0004], "bone", "head", 5)
        for i in range(4): a = c + C(sx * (.045 - .006 * i), -.02 - .05 * i, .10 + .018 * i) * k; s.rod([a, a + C(sx * .05, -.13, .06 + .02 * i) * k, a + C(sx * .06, -.29 - .05 * i, .08 + .03 * i) * k], [.016 * k, .011 * k, .0006], sh, "head", 7, 10, .5)
    # smoke that has set hard: ribbons and barbs blown back from spine, shoulders, elbows, heels
    for i in range(44):
        t = (i / 43) ** .8; y0 = r.normal(0, .10); z = hp[2] + (1.52 * k - hp[2]) * t; b = "pelvis" if t < .25 else "spine_02" if t < .5 else "spine_03"; o = C(y0 * k, -.07 * k, z); L = r.uniform(.30, .62) * k; cl = "cloak_01" if t > .5 else "cloak_02"; cl = cl if cl in s.B else b
        strip(s, [o, o + C(y0 * .6, -L * .5, r.uniform(-.10, .06)), o + C(y0 * 1.2 + r.normal(0, .04), -L, r.uniform(-.30, .10) * k)], np.array([.034, .030, .002]) * k, "cloth", [b, b, {b: .5, cl: .5}], .0025, .05 * k, (r.uniform(-.4, .4), 0, 1), .2)
    for q, sx in arms(s):
        for a, b, bn, n, L in ((J["upperarm" + q], J["lowerarm" + q], "upperarm" + q, 6, .24), (J["lowerarm" + q], J["hand" + q], "lowerarm" + q, 6, .20), (J["thigh" + q], J["calf" + q], "thigh" + q, 5, .22), (J["calf" + q], J["foot" + q], "calf" + q, 6, .24)):
            for i in range(n): t = (i + .5) / n; o = a * (1 - t) + b * t; d = C(sx * .25, -1, r.uniform(-.7, .3)); d /= np.linalg.norm(d); strip(s, [o, o + d * L * k * .5, o + d * L * k + C(0, 0, r.uniform(-.1, .1))], np.array([.032, .022, .002]) * k, "cloth", bn, .002, .03 * k, (0, 0, 1), .2, 4)
    # a ragged ruff climbs the neck and closes over the shoulders like a cowl that is not cloth
    for lay in range(3):
        for i in range(15): a = math.radians(-154 + 22 * i + 9 * lay); d = C(math.sin(a), -math.cos(a), 0); o = C(d[0] * (.075 + .02 * lay), d[1] * .065 - .005, 1.59 - .03 * lay) * k; L = r.uniform(.16, .30) * k; bk = max(0, -d[1]); strip(s, [o - d * .03 * k, o + d * L * .45 + C(0, 0, .055 * k), o + d * L * (.9 + .4 * bk) + C(0, -.05 * k, (.03 + .10 * bk) * k)], np.array([.026, .030, .002]) * k, "cloth", {"spine_03": .8, ("clavicle_r" if d[0] > 0 else "clavicle_l"): .2}, .0025, .02 * k, np.cross(d, (0, 0, 1)), .15, 4)
    # hips hung with what is left of a coat
    for i in range(13): a = TAU * i / 13; d = C(math.sin(a), math.cos(a) * .75, 0); o = hp + d * .10 * k + C(0, 0, .03) * k; q = "_r" if d[0] > 0 else "_l"; L = r.uniform(.34, .60) * k; strip(s, [o, o + d * .05 * k - C(0, .03, L * .5), o + d * .09 * k - C(0, .10 * k, L)], np.array([.045, .042, .006]) * k, "cloth", ["pelvis", {"pelvis": .4, "thigh" + q: .6}, "thigh" + q], .0025, .12 * k, np.cross(d, (0, 0, 1)), .1)
    # the weapon has grown to the hand: one splinter of the same dark, edge caught with violet
    a, t = s.grip; d = t - a; L = np.linalg.norm(d); d /= L; h = J["hand_r"] * .3 + J["middle_01_r"] * .7; nrm = np.cross(d, (0, 0, 1.)); nrm /= np.linalg.norm(nrm); up = np.cross(nrm, d); hh = a if np.linalg.norm(a - h) < np.linalg.norm(t - h) else t; e = 1 if hh is a else -1; d = d * e
    P = [h - d * .20 * k, h, h + d * .30 * k + up * .01, h + d * .62 * k + up * .035 * k, h + d * (L - .02) + up * .10 * k]; s.rod(P, np.array([.010, .017, .042, .034, .001]) * k, "claw", "hand_r", 8, 18, .26, .05); s.rod([p + up * w * k for p, w in zip(P[2:], (-.030, -.026, 0))], np.array([.0035, .004, .0005]) * k, "glow", "hand_r", 5, 9)
    for i in range(4): o = h + d * (.10 + .13 * i) * k; s.rod([o, o + up * .06 * k + d * .02 * k, o + up * (.11 - .01 * i) * k - d * .03 * k], [.011 * k, .008 * k, .0005], "claw", "hand_r", 6, 6, .4)


# ================================================================================================ the Pale Wraith
def wraith(s):
    """She came apart in the water and never finished. A porcelain face, a cage of ribs, and veils that have forgotten the ground."""
    J, k, C = body(s); s.light = "#9fe4ff"; r = s.rng; sk = "skin"; s.paint["skin"].update(a="#9fa8ad", b="#5a666f", r=.46, cut=("skin", .003, 22), wear="#c9ced0"); s.paint["pale"].update(a="#d6d2c8", b="#9c9890", r=.28, cut=("stone", .0014, 16), wear="#efece2"); s.paint["cloth"].update(a="#aeb9c1", b="#56656f", r=.72, cut=("ridge", .0016, 60), wear="#dbe2e6"); s.paint["claw"].update(a="#3b4650", b="#1c242b"); s.paint["bone"].update(a="#c3bfb2", b="#77756c"); s.paint["hide"].update(a="#262f38", b="#10151a", r=.7, cut=("fur", .003, 50))
    c3, hp, hd = J["spine_03"], J["pelvis"], J["head"]
    s.ball(c3 + C(0, .015, .17) * k, C(.140, .095, .16) * k, sk, "spine_03", .06 * k); s.tube([hp, J["spine_01"] + C(0, .02, .02), J["spine_02"] + C(0, .02, .01) * k, c3 + C(0, .02, .08) * k], np.array([.072, .046, .044, .072]) * k, sk, ["pelvis", "spine_01", "spine_02", "spine_03"], .04 * k); s.ball(hp + C(0, 0, -.03) * k, C(.105, .075, .075) * k, sk, "pelvis", .05 * k)
    flesh(s, sk, .8); ribs(s, c3[2] + .0 * k, c3[2] + .20 * k, 7, .137 * k, .098 * k, c3[1] + .018 * k, sk, .0075 * k, .5); s.ball(c3 + C(0, .110, .10) * k, C(.045, .05, .09) * k, "void", "spine_03", .02 * k, sub=True); s.ball(c3 + C(0, .055, .10) * k, C(.020, .02, .045) * k, "glow", "spine_03", .003)
    for q, sx in arms(s): limb(s, q, .037 * k, sk, 1.15); fingers(s, q, .0085 * k, sk, "claw", .055 * k, .75); s.tube([C(0, .02, 1.53) * k, J["clavicle" + q] * .3 + J["upperarm" + q] * .7 + C(0, .03, .02) * k], [.013 * k, .015 * k], sk, ["spine_03", "clavicle" + q], .015 * k)
    # face: a white mask, whole on one side; the other has fallen in and something looks out
    c = hd + C(0, .045, .018) * k; s.tube([J["neck_01"] + C(0, -.01, -.06) * k, c + C(0, -.04, -.02) * k], [.036 * k, .030 * k], sk, ["spine_03", "head"], .03 * k); s.ball(c + C(0, -.015, .045) * k, C(.070, .088, .088) * k, "hide", "head", .01 * k)
    s.ball(c + C(0, .030, .020) * k, C(.066, .068, .104) * k, "pale", "head", .004); s.tube([c + C(0, .090, .050) * k, c + C(0, .108, .012) * k], [.009 * k, .014 * k], "pale", "head", .018 * k); s.ball(c + C(0, .078, -.052) * k, C(.022, .020, .020) * k, "pale", "head", .02 * k)
    for sx in (-1, 1): s.ball(c + C(sx * .029, .104, .034) * k, C(.020, .032, .0085) * k, "void", "head", .008 * k, rotm("Y", sx * 14), sub=True); bead(s, c + C(sx * .029, .082, .034) * k, C(.011, .006, .0055) * k, "eye", "head")
    s.ball(c + C(0, .104, -.028) * k, C(.020, .020, .0045) * k, "void", "head", .004 * k, sub=True); s.ball(c + C(.052, .066, -.028) * k, C(.030, .036, .040) * k, "void", "head", .006 * k, sub=True)
    for j in range(7): a = j * 1.05; o = c + C(.040, .086, .0) * k; e = o + C(math.cos(a) * .045, 0, math.sin(a) * .055) * k; p, n = s.on([o * (1 - t) + e * t for t in (.35, .6, .85, 1.)]); s.rod(p + n * .0004, np.array([.0022, .0018, .0013, .0004]) * k, "void", "head", 5)
    # hair that floats up and back as if she were still under water
    for i in range(58):
        a = r.uniform(-2.35, 2.35) + math.pi; d = C(math.sin(a), math.cos(a), 0); o = c + C(d[0] * .062, d[1] * .080 - .015, r.uniform(.03, .125)) * k; L = r.uniform(.30, .72) * k; up = r.uniform(.25, 1.1); P = [o, o + (d * .10 + C(0, -.04, .10 * up)) * k, o + d * L * .35 + C(r.normal(0, .05), -L * .30, L * .42 * up), o + d * L * .45 + C(r.normal(0, .10), -L * .75, L * (.55 * up + r.uniform(-.15, .15)))]
        strip(s, P, np.array([.012, .014, .010, .0008]) * k, "hide", "head", .0016, .03, np.cross(d, (0, 0, 1)) + r.normal(0, .3, 3), .3, 4)
    # a cracked circlet pushed down over the brow
    for j in range(9): a = math.radians(-78 + 19.5 * j); d = C(math.sin(a), math.cos(a), 0); o = c + C(d[0] * .072, d[1] * .090 + .0, .092) * k; s.rod([o - C(0, 0, .012) * k, o + d * .010 * k + C(0, 0, .035) * k, o + d * .022 * k + C(0, 0, (.10 if j % 2 == 0 else .055) - .006 * abs(j - 4)) * k], [.0052 * k, .0045 * k, .0004], "bone", "head", 5)
    s.rod([c + C(math.sin(a) * .073, math.cos(a) * .091, .086) * k for a in np.linspace(-1.75, 1.75, 21)], .0055 * k, "bone", "head", 6)
    # veils in three depths; they hang from nothing below the knee
    for lay, (n, z0, L0, L1, rad, w) in enumerate(((13, .03, .70, 1.02, .085, .050), (12, .07, .50, .85, .110, .062), (9, .20, .35, .62, .100, .050))):
        for i in range(n):
            a = TAU * (i + .5 * lay) / n; d = C(math.sin(a), math.cos(a), 0); q = "_r" if d[0] > 0 else "_l"; o = hp + d * C(rad, rad * .8, 0) * k + C(0, 0, z0) * k; L = r.uniform(L0, L1) * k; sw = .16 + .05 * lay
            P = [o, o + d * .05 * k - C(0, 0, L * .28), o + d * sw * .8 * k - C(r.normal(0, .02), .05 * k, L * .62), o + d * (sw + r.uniform(-.04, .06)) * k - C(r.normal(0, .05), r.uniform(.08, .30) * k, L)]
            strip(s, P, np.array([w * .8, w, w * 1.05, .006]) * k, "cloth", [{"pelvis": 1}, {"pelvis": .7, "thigh" + q: .3}, {"pelvis": .4, "thigh" + q: .5, "calf" + q: .1}, {"pelvis": .3, "thigh" + q: .4, "calf" + q: .3}], .0022, .16 * k, np.cross(d, (0, 0, 1)), .12, 6)
    for q, sx in arms(s):      # sleeves worn to long tails, and a shroud across the shoulders
        for (a, b, bn, n, L) in ((J["upperarm" + q], J["lowerarm" + q], "upperarm" + q, 4, .40), (J["lowerarm" + q], J["hand" + q], "lowerarm" + q, 5, .55)):
            for i in range(n): t = i / n; o = a * (1 - t) + b * t; l = L * r.uniform(.6, 1.1) * k; strip(s, [o + C(0, 0, .03 * k), o + C(sx * .03, -.05, -.25 * l), o + C(sx * .05, -.14 * k, -.65 * l), o + C(sx * .06 + r.normal(0, .04), -.26 * k, -l)], np.array([.050, .050, .036, .003]) * k, "cloth", bn, .002, .10 * k, b - a, .1, 5)
    for i in range(13): a = math.radians(-168 + 28 * i); d = C(math.sin(a), -math.cos(a), 0); o = C(d[0] * .058, d[1] * .055 - .005, 1.60) * k; strip(s, [o - d * .012 * k - C(0, 0, .02 * k), o + d * .008 * k + C(0, 0, .035 * k), o + d * .045 * k + C(0, 0, .02 * k), o + d * .10 * k - C(0, 0, .06 * k)], np.array([.020, .024, .034, .020]) * k, "cloth", "spine_03", .0022, .03 * k, np.cross(d, (0, 0, 1)), .12, 5)
    for i in range(9): a = math.radians(-120 + 30 * i); d = C(math.sin(a), -math.cos(a), 0); o = C(d[0] * .12, d[1] * .085 + .0, 1.545) * k; L = r.uniform(.25, .42) * k; cl = "cloak_01" if "cloak_01" in s.B else "spine_03"; strip(s, [o + C(0, 0, .03) * k - d * .05 * k, o + d * .05 * k, o + d * .10 * k - C(0, .02, L * .5), o + d * .13 * k - C(0, .07 * k, L)], np.array([.045, .060, .058, .005]) * k, "cloth", ["spine_03", "spine_03", {"spine_03": .6, cl: .4}, cl], .0025, .09 * k, np.cross(d, (0, 0, 1)), .12, 6)


# ================================================================================================ the Root Husk
def husk(s):
    """Someone the roots grew through and kept using. One arm is still a man's. The other is all wood."""
    J, k, C = body(s); s.light = "#ffa640"; r = s.rng; sk = "skin"; s.paint["skin"].update(a="#6f5d49", b="#39291e", r=.66, cut=("ridge", .006, 24), wear="#94805f"); s.paint["bark"].update(cut=("ridge", .013, 17), a="#4c3a2a", b="#1d150f"); s.paint["cloth"].update(a="#4b4430", b="#231f16"); s.moss = .35
    c3, hp, hd = J["spine_03"], J["pelvis"], J["head"]
    s.ball(c3 + C(-.03, .02, .15) * k, C(.165, .125, .185) * k, sk, "spine_03", .07 * k); s.ball(c3 + C(.11, -.05, .26) * k, C(.165, .150, .135) * k, "bark", "spine_03", .06 * k); s.tube([hp, J["spine_02"] + C(.015, .035, 0) * k, c3 + C(0, .03, .08) * k], np.array([.098, .078, .11]) * k, sk, ["pelvis", "spine_02", "spine_03"], .05 * k); s.ball(hp + C(0, -.01, -.03) * k, C(.122, .098, .095) * k, sk, "pelvis", .05 * k)
    s.ball(c3 + C(-.085, .125, .09) * k, C(.070, .08, .115) * k, "void", "spine_03", .02 * k, sub=True); s.ball(c3 + C(-.075, .045, .09) * k, C(.036, .03, .065) * k, "glow", "spine_03", .004)
    for i in range(5): z = c3[2] + (.0 + .045 * i) * k; s.rod([C(-.155 * k, c3[1] + .04 * k, z + .02 * k), C(-.115 * k, c3[1] + .135 * k, z), C(-.045 * k, c3[1] + .155 * k, z - .015 * k), C((.0 if i % 2 else -.03) * k, c3[1] + .140 * k, z - .02 * k)], np.array([.010, .0095, .008, .003]) * k, "bone", "spine_03", 6, 8)
    flesh(s, sk)
    limb(s, "_l", .046 * k, sk, 1.15); fingers(s, "_l", .0115 * k, sk, "claw", .035 * k)
    # the wooden arm: a bundle of trunks as thick as his thigh
    a, b, c = J["upperarm_r"], J["lowerarm_r"], J["hand_r"]; m = J["middle_01_r"]
    s.ball(a + C(.0, -.02, .03) * k, C(.135, .135, .125) * k, "bark", {"clavicle_r": .5, "upperarm_r": .5}, .05 * k)
    for j in range(4): w = TAU * j / 4 + .4; o = C(math.cos(w) * .7, math.sin(w), math.sin(w + 1) * .7) * .045 * k; s.tube([a + o * .8, a * .5 + b * .5 + o * 1.5, b + o], np.array([.078, .070, .056]) * k, "bark", ["upperarm_r", "upperarm_r", {"upperarm_r": .5, "lowerarm_r": .5}], .018 * k, n=6); s.tube([b + o, b * .5 + c * .5 + o * 1.9, c + o * 1.4, m + o * 1.2], np.array([.056, .070, .062, .044]) * k, "bark", [{"upperarm_r": .5, "lowerarm_r": .5}, "lowerarm_r", {"lowerarm_r": .4, "hand_r": .6}, "hand_r"], .018 * k, n=7)
    g0, g1 = s.grip; far = g1 if np.linalg.norm(g1 - c) > np.linalg.norm(g0 - c) else g0; d = far - m; L = np.linalg.norm(d); d /= L; u = frame(d)[1]; v = np.cross(d, u); s.rod([c, m, m + d * L * .45 + u * .03, m + d * L * .95], np.array([.060, .068, .045, .002]) * k, "bark", "hand_r", 9, 16, .8, .10)
    for j in range(5): w = TAU * j / 5; o = (u * math.cos(w) + v * math.sin(w)) * .05 * k; e = r.uniform(.35, .72); s.rod([m + o * .6 - d * .04, m + o * 1.4 + d * L * e * .4, m + o * (1.3 + .5 * (j % 2)) + d * L * e * .8, m + o * .7 + d * L * e], np.array([.026, .021, .014, .001]) * k, "root", "hand_r", 7, 12, rough=.1)
    for j in range(9): t = .15 + .09 * j; w = j * 2.4; o = u * math.cos(w) + v * math.sin(w); p = m + d * L * t; s.rod([p, p + o * .05 * k + d * .03, p + o * .085 * k + d * .07], [.011 * k, .007 * k, .0005], "root", "hand_r", 5)
    for q, sx in arms(s): leg(s, q, sx, (.060 if sx < 0 else .074) * k, sk if sx < 0 else "bark", "root")
    # head: sunk to one side, the crown burst open where a sapling came out
    c = hd + C(-.018, .045, .015) * k; s.tube([J["neck_01"] + C(0, -.02, -.07) * k, c], [.070 * k, .050 * k], sk, ["spine_03", "head"], .04 * k); skull(s, c, 1.12 * k, sk, er=.0095); s.ball(c + C(.055, .0, .085) * k, C(.055, .075, .060) * k, "bark", "head", .02 * k)
    for sx in (-1, 1):
        for i in range(5): s.rod([c + C(sx * (.006 + .008 * i), .096 - .006 * i, -.022) * 1.12 * k, c + C(sx * (.006 + .008 * i), .098 - .006 * i, -.043) * 1.12 * k], [.0042 * k, .0015 * k], "bone", "head", 5)
    for j in range(7): w = r.uniform(-1, 1); o = c + C(.05 + .025 * w, -.02 + .03 * r.normal(), .12) * k; L = r.uniform(.14, .36) * k; P = [o, o + C(.05 * w, -.02, .35 * L / k) * k, o + C(.10 * w + .03, r.normal(0, .06), .75 * L / k) * k, o + C(.16 * w + .02, r.normal(0, .09), L / k) * k]; s.rod(P, np.array([.022, .015, .009, .001]) * k, "root", "head", 7, 10, rough=.1); s.rod([P[2], P[2] + C(.05, .02, .05) * k, P[2] + C(.07, .01, .11) * k], [.007 * k, .005 * k, .0004], "root", "head", 5)
    P0 = [C(r.normal(.03, .10) * k, r.choice([-.12, .14]) * k, r.uniform(1.0, 1.55) * k) for _ in range(30)]; s.roots(P0, [C(r.normal(), 0, r.choice([-1, .4])) for _ in P0], 13, .045 * k, r.uniform(.006, .014, 30) * k, wob=.30)
    s.wind(J["thigh_l"], J["foot_l"] + C(0, 0, .05), np.array([.105, .085, .062, .060, .045]) * k, 2.2, .009 * k, "root", ["thigh_l", "calf_l", "calf_l"], 30); s.wind(J["upperarm_l"], J["hand_l"], np.array([.062, .055, .048, .042]) * k, 1.8, .007 * k, "root", ["upperarm_l", "lowerarm_l", "lowerarm_l"], 26)
    for i in range(16): a = TAU * i / 16; d = C(math.sin(a), math.cos(a) * .85, 0); q = "_r" if d[0] > 0 else "_l"; o = hp + d * .150 * k + C(0, 0, .04) * k; L = r.uniform(.22, .46) * k; strip(s, [o, o + d * .03 * k - C(0, 0, L * .5), o + d * .05 * k - C(0, .02, L)], np.array([.045, .045, .008]) * k, "cloth", ["pelvis", {"pelvis": .4, "thigh" + q: .6}, "thigh" + q], .004, .10 * k, np.cross(d, (0, 0, 1)), .1)
    s.wind(hp + C(0, 0, .03) * k, hp + C(0, 0, .06) * k, .155 * k, 2.1, .012 * k, "rope", "pelvis", 30)


# ================================================================================================ the Blightcaller
def caller(s):
    """The blight's own priest. Bark has shut over the face; the head opens above it into shelves of fungus that light when it calls."""
    J, k, C = body(s); s.light = "#a6ff4a"; r = s.rng; s.paint["bark"].update(a="#4a3b2b", b="#1b1510", cut=("ridge", .010, 20)); s.paint["skin"].update(a="#5a5138", b="#2a2418", r=.7, cut=("ridge", .005, 28), wear="#857a55"); s.paint["pale"].update(a="#8a5f36", b="#34200f", r=.66, cut=("ridge", .004, 26), wear="#d9c08c"); s.paint["cloth"].update(a="#39402a", b="#171a10", r=.95, wear="#5b6240"); s.moss = .3
    c3, hp, hd = J["spine_03"], J["pelvis"], J["head"]
    def shelf(o, d, w, dep, bone, tilt=.12):      # a bracket fungus: rings on top, lit gills beneath
        d = np.asarray(d, float); d /= np.linalg.norm(d); x = np.cross(d, (0, 0, 1.)); x /= max(np.linalg.norm(x), 1e-6); n, m = 15, 5; V, F = [], []
        for lay in (0, 1):
            for i in range(m):
                t = i / (m - 1)
                for j in range(n): a = math.pi * j / (n - 1); e = 1 + .16 * math.sin(j * 1.15 + w * 90) + .07 * math.sin(j * 2.9 + w * 40); z = (.32 * (1 - t ** 2) - tilt * t + .05 * math.sin(j * 1.3)) if lay == 0 else (-.30 * (1 - t) - tilt * t - .05); V.append(o + x * math.cos(a) * w * (.25 + .75 * t) * e + d * math.sin(a) * dep * (.12 + .88 * t) * e + C(0, 0, z * w))
        N = n * m
        for i in range(m - 1):
            for j in range(n - 1): a = i * n + j; F += [[a, a + 1, a + n + 1, a + n], [N + a, N + a + n, N + a + n + 1, N + a + 1]]
        e = [(m - 1) * n + j for j in range(n)]; F += [[e[j], e[j + 1], e[j + 1] + N, e[j] + N] for j in range(n - 1)]; s.part(V, F, "pale", s.ww(bone))
        for j in range(1, 8): a = math.pi * j / 8; e_ = o + x * math.cos(a) * w * .86 + d * math.sin(a) * dep * .86 - C(0, 0, (.10 + tilt) * w); s.rod([o - C(0, 0, .30 * w), (o + e_) / 2 - C(0, 0, .06 * w), e_], [.0022 * k, .0026 * k, .0008], "glow", bone, 4)
    s.ball(c3 + C(0, .0, .16) * k, C(.140, .105, .18) * k, "skin", "spine_03", .06 * k); s.tube([hp, J["spine_02"], c3 + C(0, .0, .08) * k], np.array([.085, .068, .085]) * k, "skin", ["pelvis", "spine_02", "spine_03"], .05 * k); s.ball(hp + C(0, 0, -.02) * k, C(.112, .092, .09) * k, "skin", "pelvis", .05 * k)
    s.ball(c3 + C(0, -.09, .24) * k, C(.170, .115, .115) * k, "bark", "spine_03", .06 * k)
    for i in range(7): z = c3[2] + (.21 - .055 * i) * k; [s.ball(C(sx * .060 * k, c3[1] + (.100 - .004 * i) * k, z), C(.074, .024, .034) * k, "bark", "spine_03" if i < 4 else "spine_02", .004 * k, rotm("Y", sx * 22) @ rotm("X", 12), p=2.6) for sx in (-1, 1)]
    for q, sx in arms(s): limb(s, q, .040 * k, "skin", 1.2); fingers(s, q, .0105 * k, "skin", "root", .09 * k, .75, skip=("pinky",)); leg(s, q, sx, .052 * k, "skin", "root")
    # the head
    c = hd + C(0, .030, .03) * k; s.tube([J["neck_01"] + C(0, -.03, -.08) * k, c + C(0, -.02, 0) * k], [.052 * k, .042 * k], "skin", ["spine_03", "head"], .04 * k); s.ball(c + C(0, .005, .045) * k, C(.068, .085, .105) * k, "bark", "head", .02 * k)
    s.ball(c + C(0, .062, .020) * k, C(.058, .034, .115) * k, "bark", "head", .006 * k, p=2.6)
    s.box(c + C(.0, .096, .025) * k, C(.0052, .03, .098) * k, "void", "head", rotm("Y", 5), .002, .005 * k, sub=True); s.rod([c + C(.008, .075, .115) * k, c + C(.001, .083, .03) * k, c + C(-.006, .078, -.065) * k], np.array([.004, .006, .003]) * k, "glow", "head", 6, 8)
    for sx in (-1, 1): s.ball(c + C(sx * .029, .098, .046) * k, C(.017, .022, .007) * k, "void", "head", .004 * k, rotm("Y", -sx * 22), sub=True); bead(s, c + C(sx * .029, .086, .046) * k, C(.0095, .006, .0050) * k, "eye", "head"); s.ball(c + C(sx * .046, .078, -.012) * k, C(.018, .016, .062) * k, "bark", "head", .006 * k, rotm("Y", sx * 14))
    for (o, d, w, dp, ti) in (((-.02, -.01, .120), (-.75, .55, 0), .115, .190, -.15), ((.03, -.02, .150), (.9, .1, 0), .125, .165, -.05), ((.0, -.05, .110), (-.2, -1, 0), .150, .175, .1), ((.0, .0, .175), (.35, 1, 0), .105, .125, -.2), ((-.02, -.02, .215), (-1, -.3, 0), .080, .130, -.3), ((.02, -.02, .235), (.6, -.7, 0), .075, .120, -.3), ((-.045, .01, .070), (-1, -.1, 0), .055, .075, .1), ((.05, .0, .055), (1, -.2, 0), .045, .070, .1)): shelf(c + C(*o) * k, d, w * k, dp * k, "head", ti)
    for i in range(9): a = i * 2.4; o = c + C(.035 * math.cos(a), .03 * math.sin(a) - .02, .20) * k; L = r.uniform(.10, .30) * k; e = o + C(.05 * math.cos(a), .04 * math.sin(a) - .02, 1) * L; s.rod([o, o * .5 + e * .5 + C(r.normal(0, .012), r.normal(0, .012), 0) * k, e], np.array([.011, .008, .006]) * k, "root", "head", 7, 9, rough=.12); bead(s, e, C(.017, .017, .012) * k * r.uniform(.7, 1.2), "pale", "head"); bead(s, e - C(0, 0, .009) * k, C(.011, .011, .006) * k, "glow", "head")
    s.tube([c + C(0, -.01, .09) * k, c + C(.01, -.015, .27) * k], [.050 * k, .024 * k], "bark", "head", .02 * k)
    for j in range(12): a = math.radians(-130 + 23.6 * j); d = C(math.sin(a), math.cos(a), 0); o = c + C(d[0] * .125, d[1] * .135 - .015, .128) * k; L = r.uniform(.10, .30) * k; s.rod([o, o + d * .006 * k - C(0, 0, L * .5), o + d * .002 - C(0, 0, L)], [.0032 * k, .0028 * k, .0005], "root", "head", 5); bead(s, o - C(0, 0, L), .0055 * k, "glow", "head", 6)
    # shelves up the back and shoulders, a hanging beard of root, plated skirts of bark
    for i in range(7): z = (1.08 + .075 * i) * k; sg = -1 if i % 2 else 1; shelf(C(sg * .05 * k, -.08 * k - .055 * k * math.sin(i / 6 * 3), z), (sg * .55, -1, 0), (.085 + .012 * i) * k, (.12 + .010 * i) * k, "spine_03" if z > 1.27 * k else "spine_01")
    for q, sx in arms(s): [shelf(J["upperarm" + q] + C(sx * (.0 + .03 * i), -.02 + .02 * i, .055 - .055 * i) * k, (sx, .25 - .3 * i, 0), (.115 - .02 * i) * k, (.115 - .015 * i) * k, {"clavicle" + q: .5, "upperarm" + q: .5}) for i in range(3)]
    for i in range(13): x = (i - 6) * .010; L = (.34 - .035 * abs(i - 6)) * k; o = c + C(x, .078 - .0009 * (i - 6) ** 2, -.075) * k; s.rod([o, o + C(0, .035 * k, -L * .3), o + C(r.normal(0, .012), .040 * k, -L * .65), o + C(r.normal(0, .02), .02 * k, -L)], np.array([.0075, .0065, .0045, .0005]) * k, "root", ["head", {"head": .5, "spine_03": .5}, "spine_03"], 6, 9)
    for lay, (n, L, rad, w) in enumerate(((12, .80, .115, .062), (11, .52, .135, .060))):
        for i in range(n): a = TAU * (i + .5 * lay) / n; d = C(math.sin(a), math.cos(a) * .85, 0); q = "_r" if d[0] > 0 else "_l"; o = hp + d * (rad + .014) * k + C(0, 0, .05 + .02 * lay) * k; l = L * r.uniform(.8, 1.1) * k; strip(s, [o, o + d * .05 * k - C(0, 0, l * .35), o + d * .10 * k - C(0, 0, l * .7), o + d * .13 * k - C(0, .03, l)], np.array([w * .85, w, w * .95, .012]) * k, "cloth" if lay == 0 else "bark", ["pelvis", {"pelvis": .7, "thigh" + q: .3}, {"pelvis": .35, "thigh" + q: .45, "calf" + q: .2}, {"pelvis": .25, "thigh" + q: .35, "calf" + q: .4}], .0035 + .004 * lay, .12 * k, np.cross(d, (0, 0, 1)), .16, 6)
    s.wind(hp + C(0, 0, .055) * k, hp + C(0, 0, .10) * k, .145 * k, 3.1, .011 * k, "root", "pelvis", 44)
    P0 = [C(r.normal(0, .11) * k, r.choice([-.12, .12]) * k, r.uniform(1.15, 1.55) * k) for _ in range(20)]; s.roots(P0, [C(r.normal(), 0, -1) for _ in P0], 12, .042 * k, r.uniform(.005, .010, 20) * k, wob=.3)
    # the staff: a dead limb that holds a seed
    a, b = s.grip; lo, hi = (a, b) if a[2] < b[2] else (b, a); d = hi - lo; L = np.linalg.norm(d); d /= L; u = frame(d)[1]; v = np.cross(d, u); s.rod([lo, lo + d * L * .3 + u * .012, lo + d * L * .6 - v * .012, hi - d * .22 * k], np.array([.010, .0155, .0165, .021]) * k, "bark", "hand_r", 8, 24, rough=.10); t = hi - d * .22 * k; s.ball(t + d * .11 * k, C(.030, .030, .044) * k, "glow", "hand_r", .002)
    for i in range(6): a = TAU * i / 6; o = u * math.cos(a) + v * math.sin(a); s.rod([t - d * .03 * k, t + (o * .055 + d * .04) * k, t + (o * .068 + d * .13) * k, t + (o * (.04 if i % 2 else .09) + d * (.25 + .06 * (i % 2))) * k], np.array([.014, .012, .009, .0006]) * k, "root", "hand_r", 7, 10, rough=.1)
    shelf(t - d * .05 * k, u, .055 * k, .06 * k, "hand_r"); shelf(t - d * .13 * k, -u + v * .4, .045 * k, .05 * k, "hand_r")


# ================================================================================================ the Hollow Acolyte
def acolyte(s):
    """A singer of the observatory. The face was given up for a star-dial, and the thing it prayed to looks back through the middle."""
    J, k, C = body(s); s.light = "#c69bff"; r = s.rng; s.paint["pale"].update(a="#cfc8b8", b="#857f74", r=.34, cut=("stone", .0016, 12), wear="#eee8da"); s.paint["cloth"].update(a="#1f2c4a", b="#0d1424", r=.86, cut=("ridge", .0016, 70), wear="#42557f"); s.paint["hide"].update(a="#b8ac93", b="#6d6350", r=.9, cut=("ridge", .0016, 70), wear="#d9cfb8"); s.paint["skin"].update(a="#6d6d7c", b="#363645", r=.5, cut=("stone", .002, 14), wear="#a0a0b0"); s.paint["gold"].update(a="#8d7040", b="#3f3420", r=.40)
    c3, hp, hd = J["spine_03"], J["pelvis"], J["head"]
    s.ball(c3 + C(0, .01, .16) * k, C(.150, .108, .175) * k, "cloth", "spine_03", .06 * k); s.tube([hp, J["spine_02"] + C(0, .015, 0) * k, c3 + C(0, .01, .06) * k], np.array([.098, .082, .10]) * k, "cloth", ["pelvis", "spine_02", "spine_03"], .05 * k); s.ball(hp + C(0, 0, -.03) * k, C(.108, .092, .09) * k, "cloth", "pelvis", .05 * k)
    s.ball(c3 + C(0, .115, .13) * k, C(.050, .05, .062) * k, "void", "spine_03", .008 * k, sub=True); s.shards(c3 + C(0, .070, .13) * k, (0, 1, .1), 7, .075 * k, .011 * k, "glow", "spine_03", .8); s.rod([c3 + C(math.cos(a) * .062, .108, .13 + math.sin(a) * .074) * k for a in np.linspace(0, TAU, 25)], .0062 * k, "gold", "spine_03", 7)
    for q, sx in arms(s): limb(s, q, .044 * k, "skin", 1.05); fingers(s, q, .0105 * k, "skin", "gold", .032 * k, .9); leg(s, q, sx, .040 * k, "cloth"); d_ = J["ball" + q]; s.tube([J["foot" + q], d_ + C(0, .05, .02) * k], [.042 * k, .034 * k], "hide", ["foot" + q, "ball" + q], .02 * k)
    # sleeves: wide bells, cream over blue
    for q, sx in arms(s):
        a, b, c = J["upperarm" + q], J["lowerarm" + q], J["hand" + q]; s.tube([a, a * .5 + b * .5, b], np.array([.058, .055, .062]) * k, "hide", [{"clavicle" + q: .4, "upperarm" + q: .6}, "upperarm" + q, "upperarm" + q], .02 * k)
        ax = c - b; L = np.linalg.norm(ax); ax /= L; u = frame(ax)[1]; v = np.cross(ax, u)
        for i in range(11): w = TAU * i / 11; d = u * math.cos(w) + v * math.sin(w); drop = max(0, -d[2]); o = b + d * .050 * k - ax * .03 * k; strip(s, [o, b + ax * L * .5 + d * .072 * k, b + ax * L * .92 + d * .098 * k - C(0, 0, .09 * drop * k), b + ax * L * (1.02 + .10 * drop) + d * .112 * k - C(0, 0, .26 * drop * k)], np.array([.022, .030, .042, .040]) * k, "cloth", [{"upperarm" + q: .5, "lowerarm" + q: .5}, "lowerarm" + q, "lowerarm" + q, "lowerarm" + q], .003, .015 * k, np.cross(d, ax), .05, 4); 
        s.wind(b * .72 + c * .28, b * .70 + c * .30, .078 * k, 1.04, .005 * k, "gold", "lowerarm" + q, 18)
    # head: a smooth pale dial in place of a face, rays round it, a hole through it and one light behind
    c = hd + C(0, .045, .045) * k; s.tube([J["neck_01"] + C(0, -.01, -.08) * k, c + C(0, -.05, -.03) * k], [.044 * k, .040 * k], "skin", ["spine_03", "head"], .03 * k); s.ball(c + C(0, -.035, .015) * k, C(.074, .078, .096) * k, "cloth", "head", .01 * k)
    s.ball(c + C(0, .035, .010) * k, C(.112, .022, .128) * k, "pale", "head", .003, p=2.3); s.ball(c + C(0, .052, .018) * k, C(.036, .06, .036) * k, "void", "head", .006 * k, sub=True); bead(s, c + C(0, .026, .018) * k, C(.015, .008, .015) * k, "eye", "head", 14); s.rod([c + C(math.cos(a) * .026, .030, .018 + math.sin(a) * .026) * k for a in np.linspace(0, TAU, 21)], .0022 * k, "glow", "head", 5)
    for R, z in ((.046, .0), (.082, .0)): s.rod([c + C(math.cos(a) * R, .058 - .10 * (R - .04), .016 + math.sin(a) * R * 1.10) * k for a in np.linspace(0, TAU, 33)], .0034 * k, "gold", "head", 6)
    for j in range(16): a = TAU * j / 16; d = C(math.cos(a), 0, math.sin(a) * 1.1); s.rod([c + C(0, .056, .016) * k + d * .050 * k, c + C(0, .053, .016) * k + d * .078 * k], [.0022 * k, .0012 * k], "gold", "head", 4)
    for j in range(13): a = math.radians(-30 + 20 * j); d = C(math.cos(a), 0, math.sin(a) * 1.12); L = (.20 if j == 6 else .13 if j % 2 == 0 else .075) * k; o = c + C(0, .030, .010) * k + d * .112 * k; brk = j == 10; s.rod([o - d * .02 * k, o + d * L * .4, o + d * L * (.55 if brk else 1)], np.array([.0085, .0075, .0045 if brk else .0005]) * k, "gold", "head", 6, None, .4)
    s.rod([c + C(.02, .058, -.05) * k, c + C(.045, .053, -.082) * k, c + C(.052, .046, -.115) * k], [.0025 * k, .002 * k, .0004], "void", "head", 5); s.shards(c + C(.085, .035, -.055) * k, (.8, .2, -.6), 5, .075 * k, .010 * k, "glow", "head", .5)
    for i in range(9): a = math.radians(-100 + 25 * i) + math.pi; d = C(math.sin(a), math.cos(a), 0); o = c + C(d[0] * .070, d[1] * .075 - .035, .085) * k; strip(s, [o + C(0, 0, .02) * k - d * .03 * k, o + d * .014 * k - C(0, 0, .06) * k, o + d * .022 * k - C(0, 0, .17) * k, o + d * .055 * k - C(0, .02, .27) * k], np.array([.020, .032, .036, .040]) * k, "hide", ["head", "head", {"head": .5, "spine_03": .5}, "spine_03"], .0028, .02 * k, np.cross(d, (0, 0, 1)), .08, 5)
    # mantle: a stiff collar of overlapping cream petals, each with a drop of gold
    for lay in (0, 1):
        for i in range(12): a = TAU * (i + .5 * lay) / 12; d = C(math.sin(a) * 1.25, math.cos(a), 0); q = "_r" if d[0] > 0 else "_l"; side = abs(math.sin(a)); W0 = {"spine_03": 1 - .4 * side, "clavicle" + q: .4 * side + .001}; o = C(d[0] * .07, d[1] * .062 - .005, 1.585 + .012 * lay) * k; e = o + d * (.150 - .045 * lay) * k - C(0, 0, (.115 - .03 * lay) * k); strip(s, [o, o * .5 + e * .5 + C(0, 0, .018) * k, e], np.array([.024, .052, .010]) * k, "hide" if lay == 0 else "cloth", W0, .0045, .0, np.cross(d, (0, 0, 1)), .10, 6); bead(s, e, .0075 * k, "gold", W0, 6)
    # robes: long blue panels, cream over them, a stole with gold ends
    for lay, (n, L, rad, w, m) in enumerate(((13, .93, .115, .064, "cloth"), (8, .74, .135, .066, "hide"))):
        for i in range(n):
            a = TAU * i / n if lay == 0 else math.radians(65 + 230 / 7 * i); d = C(math.sin(a), math.cos(a) * .85, 0); q = "_r" if d[0] > 0 else "_l"; o = hp + d * rad * k + C(0, 0, .06 + .01 * lay) * k; l = L * r.uniform(.94, 1.03) * k
            strip(s, [o, o + d * .035 * k - C(0, 0, l * .33), o + d * .085 * k - C(0, 0, l * .68), o + d * .135 * k - C(0, .02 * k, l)], np.array([w * .75, w * .9, w * 1.1, w * 1.05]) * k, m, ["pelvis", {"pelvis": .7, "thigh" + q: .3}, {"pelvis": .35, "thigh" + q: .45, "calf" + q: .2}, {"pelvis": .25, "thigh" + q: .3, "calf" + q: .45}], .0032, .035 * k, np.cross(d, (0, 0, 1)), .14, 6)
    for sx in (-1, 1): P = [C(sx * .060 * k, .085 * k, 1.56 * k), c3 + C(sx * .062, .125, .13) * k, hp + C(sx * .050, .128, .06) * k, hp + C(sx * .062, .165, -.30) * k, hp + C(sx * .070, .20, -.56) * k]; q = "_r" if sx > 0 else "_l"; strip(s, P, np.array([.022, .026, .027, .032, .036]) * k, "hide", ["spine_03", "spine_03", "pelvis", {"pelvis": .5, "thigh" + q: .5}, {"pelvis": .35, "thigh" + q: .5, "calf" + q: .15}], .0035, .0, (1, 0, 0), .03, 5); s.shards(P[-1], (0, 0, -1), 3, .05 * k, .006 * k, "gold", {"pelvis": .35, "thigh" + q: .5, "calf" + q: .15}, .15)
    s.ball(hp + C(0, .0, .065) * k, C(.147, .118, .026) * k, "gold", "pelvis", .004, p=2.6)
    # the staff: a broken armillary. Its long point is what it fights with
    a, b = s.grip; h = J["hand_r"] * .3 + J["middle_01_r"] * .7; tip, end = (a, b) if np.linalg.norm(a - h) > np.linalg.norm(b - h) else (b, a); d = tip - end; L = np.linalg.norm(d); d /= L; u = frame(d)[1]; v = np.cross(d, u); s.rod([end, tip - d * .22 * k], .0125 * k, "wood", "hand_r", 9, 10); s.rod([end - d * .02 * k, end + d * .05 * k], [.007 * k, .019 * k], "gold", "hand_r", 9)
    t = tip - d * .24 * k; s.rod([t - d * .05 * k, t, t + d * .10 * k, tip + d * .06 * k], np.array([.016, .021, .024, .0008]) * k, "gold", "hand_r", 7, 12, .45); [s.rod([t + d * .02 * k + (x_ * math.cos(a) + y_ * math.sin(a)) * R * k for a in np.linspace(.35, TAU * f, 25)], .0050 * k, "gold", "hand_r", 6) for x_, y_, R, f in ((u, d, .092, .92), (v, d, .076, .80), (u, v, .060, .98))]; bead(s, t + d * .02 * k + u * .040 * k, .013 * k, "glow", "hand_r")
