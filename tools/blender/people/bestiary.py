"""What each creature is made of. Skeleton space: +Y is forward, z up; .L bones are at negative x."""
from sculpt import *
ALL = {}
E_ = "assets/characters/enemies/"
def add(name, **k): ALL[name] = k
def sides(s, b): return [(q, 1 if s.h(b + q)[0] > 0 else -1) for q in (".L", ".R")]


def beast_leg(s, q, sx, u, front, fat=1., mat="hide", claw="claw"):
    """A leg with shoulder or haunch, hock and paw."""
    if front:
        a, b, c = s.h("upper_arm" + q), s.h("forearm" + q), s.t("forearm" + q); B1, B2, B3 = "upper_arm" + q, "forearm" + q, "hand" + q
        s.ball(a + V3(-sx * .03, -.02, .06) * u, V3(.105 * fat, .17, .23) * u, mat, {"chest": .5, B1: .5}, .09 * u); s.tube([a, a * .45 + b * .55 + V3(0, .02, 0) * u, b + V3(0, -.03, 0) * u], np.array([.115, .088, .060]) * u * fat, mat, [B1, B1, {B1: .5, B2: .5}], .06 * u); s.tube([b + V3(0, -.03, 0) * u, b * .6 + c * .4 + V3(0, .015, 0) * u, c + V3(0, 0, .02) * u], np.array([.062, .055, .040]) * u * fat, mat, [{B1: .5, B2: .5}, B2, B2], .035 * u)
    else:
        a, b, c = s.h("thigh" + q), s.h("shin" + q), s.t("shin" + q); B1, B2, B3 = "thigh" + q, "shin" + q, "foot" + q
        s.ball(a + V3(-sx * .03, .02, -.03) * u, V3(.105 * fat, .19, .23) * u, mat, {"hips": .4, B1: .6}, .09 * u, rotm("X", 18)); s.tube([a, a * .4 + b * .6 + V3(0, -.03, .02) * u, b], np.array([.13, .098, .058]) * u * fat, mat, [B1, B1, {B1: .5, B2: .5}], .06 * u); s.tube([b, b * .5 + c * .5 + V3(0, -.025, 0) * u, c + V3(0, -.01, .02) * u], np.array([.060, .044, .036]) * u * fat, mat, [{B1: .5, B2: .5}, B2, B2], .03 * u)
    g = V3(c[0], c[1], 0.); s.tube([c, g + V3(0, .03 * u, .06 * u)], np.array([.038, .048]) * u * fat, mat, [B2, B3], .03 * u); s.ball(g + V3(0, .085, .042) * u, V3(.066, .10, .044) * u * fat, mat, B3, .03 * u)
    for i in range(4): x = (i - 1.5) * .034 * u * fat; s.ball(g + V3(x, (.165 - .02 * abs(i - 1.5)) * u, .030 * u), V3(.019, .045, .027) * u * fat, mat, B3, .012 * u); s.claws(g + V3(x, (.198 - .02 * abs(i - 1.5)) * u, .034 * u), (x * 2 / u, 1, 0), 1, 0, .070 * u * fat, .0115 * u * fat, claw, B3, .55)
    return a, b, c


def teeth(s, a, b, n, L, r, up, bone, mat="bone", jag=.35):
    for i in range(n):
        t = (i + .5) / n; o = a * (1 - t) + b * t; l = L * (1.7 if i in (n - 2,) else 1) * s.rng.uniform(1 - jag, 1); s.rod([o - V3(0, 0, up * l * .3), o + V3(0, -.10 * l, up * l * .5), o + V3(0, -.35 * l, up * l)], np.array([1, .8, .05]) * r * (1.4 if i == n - 2 else 1), mat, bone, 5)


# ================================================================================================ Vareth
def stalker(s):
    s.light = "#7dff5a"; u = 1.0; C = V3
    s.ball(C(0, .44, .90), C(.19, .33, .235), "hide", "chest", .08); s.ball(C(0, .02, .84), C(.135, .38, .165), "hide", "spine", .10); s.ball(C(0, -.30, .84), C(.125, .30, .145), "hide", {"spine": .5, "hips": .5}, .10); s.ball(C(0, -.64, .80), C(.155, .24, .175), "hide", "hips", .10); s.ball(C(0, .52, 1.05), C(.11, .22, .10), "hide", "chest", .10)
    for q, sx in sides(s, "thigh"): beast_leg(s, q, sx, .95, False); beast_leg(s, q, sx, .95, True)
    s.tube([C(0, .56, 1.0), C(0, .80, 1.09), C(0, 1.02, 1.21)], [.175, .135, .105], "hide", ["chest", "neck", {"neck": .5, "head": .5}], .08, (C(1, 0, 0), .85))
    s.ball(C(0, 1.09, 1.235), C(.098, .135, .095), "hide", "head", .05); s.tube([C(0, 1.14, 1.225), C(0, 1.28, 1.195), C(0, 1.42, 1.168)], [.070, .052, .036], "hide", "head", .035, (C(0, 0, 1), .86)); s.ball(C(0, 1.445, 1.182), C(.024, .018, .017), "claw", "head", .008)
    for sx in (-1, 1): s.ball(C(sx * .052, 1.155, 1.283), C(.032, .055, .020), "hide", "head", .02, rotm("X", -18)); s.ball(C(sx * .066, 1.175, 1.252), .020, "void", "head", .010, sub=True); s.ball(C(sx * .060, 1.170, 1.252), .0165, "eye", "head", .002); s.ball(C(sx * .075, 1.06, 1.19), C(.035, .06, .05), "hide", "head", .03)
    s.tube([C(0, 1.09, 1.145), C(0, 1.24, 1.105), C(0, 1.385, 1.092)], [.050, .034, .023], "hide", "jaw", .012, (C(0, 0, 1), .8)); s.box(C(0, 1.33, 1.133), C(.075, .150, .013), "flesh", "jaw", rotm("X", -9), .008, .008, True)
    for sx in (-1, 1): teeth(s, C(sx * .043, 1.17, 1.158), C(sx * .024, 1.425, 1.142), 9, .034, .0062, -1, "head"); teeth(s, C(sx * .036, 1.18, 1.112), C(sx * .017, 1.375, 1.105), 8, .028, .0055, 1, "jaw")
    s.tube([s.h("tail") + C(0, .06, 0), s.t("tail"), s.t("tail2")], [.062, .046, .012], "hide", ["hips", "tail", "tail2"], .05, n=9)
    # what the roots have done: ribs laid open with sap light inside, a spine of broken wood
    for sx in (-1, 1):
        s.ball(C(sx * .155, .20, .86), C(.055, .17, .10), "glow", "spine", .02, sub=True)
        for i in range(6): y = .06 + .062 * i; s.rod([C(sx * .06, y, 1.0), C(sx * .165, y + .02, .95), C(sx * .188, y + .035, .85), C(sx * .13, y + .03, .75)], [.011, .012, .012, .007], "bone", "spine", 6, 9)
        s.ball(C(sx * .11, .20, .86), C(.035, .14, .075), "glow", "spine", .01)
        e = [C(sx * .055, 1.045, 1.30), C(sx * .085, 1.0, 1.39), C(sx * .125, .93, 1.45), C(sx * .13, .84, 1.53)]; s.rod(e, [.024, .018, .012, .002], "root", "head", 7, 9, rough=.12); s.rod([e[1], e[1] + C(sx * .03, .05, .08), e[1] + C(sx * .035, .06, .13)], [.012, .008, .001], "root", "head", 6, 5); s.rod([e[2], e[2] + C(sx * .06, -.03, .03), e[2] + C(sx * .09, -.03, .08)], [.009, .006, .001], "root", "head", 6, 5)
        s.rod([C(sx * .082, 1.03, 1.27), C(sx * .125, 1.0, 1.325), C(sx * .145, .955, 1.40)], [.046, .034, .002], "hide", "head", 8, 7, 1., 0., .34)
    for i in range(11): t = i / 10; y = .70 - 1.40 * t; b = "chest" if y > .4 else "spine" if y > -.4 else "hips"; z = float(np.interp(y, [-.75, -.3, .1, .55, .75], [.95, .97, .99, 1.13, 1.16])); L = .20 * (1 - .55 * abs(t - .3)); s.rod([C(0, y, z - .04), C(s.rng.normal(0, .02), y - .03, z + L * .5), C(s.rng.normal(0, .04), y - .10, z + L)], [.030, .020, .002], "root", b, 7, 6, rough=.15)
    r = s.rng
    s.roots([C(r.uniform(-.1, .1), r.uniform(-.6, .7), 1.1) for _ in range(20)], [C(r.choice([-1, 1]) * .8, r.normal() * .7, -.5) for _ in range(20)], 13, .055, r.uniform(.008, .020, 20), wob=.28)
    for q, sx in sides(s, "thigh"): s.wind(s.h("upper_arm" + q) + C(0, 0, .1), s.t("forearm" + q), [.115, .085, .062, .048], 1.6, .013, "root", ["chest", "upper_arm" + q, "forearm" + q, "forearm" + q], 24, sx); s.wind(s.h("thigh" + q), s.h("shin" + q), [.13, .10, .07], .9, .013, "root", ["thigh" + q, "shin" + q], 16, sx + 2)
    back = lambda p: C(p[0] * .8, -1, -.25)
    s.fur(lambda P, N: (P[:, 1] > .35) * (P[:, 1] < 1.04) * (P[:, 2] > .80) * 1.4 + (np.abs(P[:, 1] + .1) < .75) * (N[:, 2] > -.4) * (P[:, 2] > .66) * .8 + (P[:, 1] < -.7) * (P[:, 2] > .55) * 2. + (P[:, 2] > .45) * .5 * (P[:, 1] < 1.0), 2600, .125, .019, back, "#33291f", .34); s.fur(lambda P, N: (P[:, 1] > .98) * (P[:, 1] < 1.24) * (P[:, 2] > 1.12) * 1., 420, .045, .010, lambda p: C(p[0] * 2, -1, -.1), "#3a2f25", .20, "face")
add("rootbound_stalker", rig=E_ + "rootbound_stalker.glb", make=stalker, h=1.35, cell=.0075, tris=17000, face=(0, 1.22, 1.17, 1.1), veins=("#7dff5a", 7, -.05, lambda P, N: (P[:, 2] > .55) * (P[:, 1] < 1.0)), glow=3.)


def blightmaw(s):
    s.light = "#ffa030"; C = V3; u = 1.62; hd = "hide"
    s.ball(C(0, .82, 1.62), C(.50, .66, .60), hd, "chest", .18); s.ball(C(0, .10, 1.45), C(.44, .80, .50), hd, "spine", .20); s.ball(C(0, -.55, 1.40), C(.38, .62, .44), hd, {"spine": .5, "hips": .5}, .20); s.ball(C(0, -1.18, 1.38), C(.36, .46, .42), hd, "hips", .18); s.ball(C(0, .70, 2.02), C(.36, .60, .32), hd, "chest", .22)
    for q, sx in sides(s, "thigh"): beast_leg(s, q, sx, 1.62, False, 1.25); beast_leg(s, q, sx, 1.72, True, 1.32)
    s.tube([C(0, .95, 1.86), C(0, 1.25, 1.98), C(0, 1.55, 2.10)], [.44, .37, .28], hd, ["chest", "neck", {"neck": .4, "head": .6}], .16)
    s.ball(C(0, 1.62, 2.14), C(.26, .30, .23), hd, "head", .10); s.tube([C(0, 1.72, 2.10), C(0, 1.98, 2.03), C(0, 2.22, 1.98)], [.205, .165, .115], hd, "head", .08, (C(0, 0, 1), .82)); s.ball(C(0, 2.31, 2.02), C(.078, .05, .052), "claw", "head", .03); s.ball(C(0, 1.70, 2.33), C(.20, .20, .06), "darkbark", "head", .04, rotm("X", -14))
    for sx in (-1, 1): s.ball(C(sx * .135, 1.80, 2.225), C(.085, .13, .045), hd, "head", .04, rotm("X", -20)); s.ball(C(sx * .175, 1.845, 2.165), .042, "void", "head", .02, sub=True); s.ball(C(sx * .158, 1.832, 2.165), .034, "eye", "head", .004); s.ball(C(sx * .19, 1.62, 1.98), C(.10, .17, .15), hd, "head", .07); s.rod([C(sx * .20, 1.50, 2.25), C(sx * .31, 1.42, 2.33), C(sx * .35, 1.33, 2.35)], [.075, .055, .006], hd, "head", 8, 7, .4)
    s.tube([C(0, 1.62, 1.93), C(0, 1.90, 1.80), C(0, 2.17, 1.77)], [.165, .130, .092], hd, "jaw", .03, (C(0, 0, 1), .75)); s.box(C(0, 2.06, 1.895), C(.25, .33, .034), "flesh", "jaw", rotm("X", -10), .02, .02, True)
    for sx in (-1, 1): teeth(s, C(sx * .145, 1.76, 1.965), C(sx * .078, 2.26, 1.925), 10, .085, .0165, -1, "head"); teeth(s, C(sx * .118, 1.78, 1.855), C(sx * .062, 2.16, 1.845), 8, .070, .0145, 1, "jaw"); s.rod([C(sx * .125, 1.98, 1.80), C(sx * .24, 2.08, 1.84), C(sx * .27, 2.17, 2.02), C(sx * .22, 2.20, 2.20)], [.046, .040, .028, .003], "bone", "jaw", 9, 10)
    s.tube([s.h("tail") + C(0, .12, 0), s.t("tail"), s.t("tail2")], [.17, .11, .02], hd, ["hips", "tail", "tail2"], .12, n=9)
    # a back armoured in fallen bark, grown through with blight
    for i in range(9):
        t = i / 8; y = 1.28 - 2.55 * t; b = "chest" if y > .5 else "spine" if y > -.7 else "hips"; z = float(np.interp(y, [-1.4, -1.0, -.4, .2, .8, 1.3], [1.70, 1.80, 1.90, 1.98, 2.27, 2.24])); w = float(np.interp(t, [0, .25, .6, 1], [.30, .42, .36, .20]))
        for sx in (-1, 0, 1): R = rotm("Y", sx * 42) @ rotm("X", 24); s.ball(C(sx * w * .80, y - .02 * abs(sx), z - abs(sx) * w * .42), C(w * (.62 if sx else .55), .25, .060), "darkbark", b, .012, R, p=2.6)
        s.rod([C(0, y - .05, z), C(s.rng.normal(0, .04), y - .15, z + .20 * (1 - .5 * t)), C(s.rng.normal(0, .06), y - .32, z + .38 * (1 - .5 * t))], [.075, .052, .004], "darkbark", b, 8, 7, rough=.14)
    for i in range(26):
        y = s.rng.uniform(-1.3, 1.1); sx = s.rng.choice([-1, 1]); p, n = s.on([C(sx * .5, y, s.rng.uniform(1.35, 1.9))]); r = s.rng.uniform(.035, .10); b = s.info(p)[2][0]; s.ball(p[0] + n[0] * r * .2, r, "skin", b, .05); s.ball(p[0] + n[0] * r * .55, r * .82, "glow", b, .012)
    r = s.rng; s.roots([C(r.uniform(-.3, .3), r.uniform(-1.2, 1.3), 2.1) for _ in range(22)], [C(r.choice([-1, 1]), r.normal() * .5, -.7) for _ in range(22)], 13, .12, r.uniform(.018, .042, 22), wob=.26)
    s.paint["hide"].update(a="#53443a", b="#2a201b")
    s.fur(lambda P, N: (P[:, 1] > .3) * (P[:, 1] < 1.62) * (P[:, 2] > 1.25) * 1.3 + (N[:, 2] < .75) * (P[:, 2] > 1.05) * (P[:, 1] < 1.5) * 1. + (P[:, 1] < -1.4) * 1.5 + (P[:, 2] > .55) * .35 * (P[:, 1] < 1.5), 2000, .24, .038, lambda p: C(p[0] * .5, -1, -.7), "#43352a", .30)
add("blightmaw", rig=E_ + "blightmaw.glb", make=blightmaw, h=2.7, cell=.0165, tris=22000, face=(0, 1.9, 2.02, 2.2), glow=3., grain=1.6, relief=1.5)


def golem_hand(s, q, sx, u, mat, bone, fist=.5, n=4):
    c = s.h("hand" + q); t = s.t("hand" + q); d = (t - c) / np.linalg.norm(t - c); m = c + d * .16 * u; s.ball(m, V3(.085, .13, .14) * u, mat, bone, .04 * u)
    for i in range(n): y = (i - (n - 1) / 2) * .075 * u; a = m + d * .11 * u + V3(0, y, 0); s.tube([a, a + d * .10 * u + V3(sx * .015 * u, 0, 0), a + d * .19 * u + V3(-sx * .045 * fist * u, 0, 0), a + d * .24 * u + V3(-sx * .12 * fist * u, 0, 0)], np.array([.042, .040, .034, .022]) * u, mat, bone, .012 * u)
    a = m + V3(-sx * .02 * u, .11 * u, 0); s.tube([a, a + d * .10 * u + V3(-sx * .05 * u, .05 * u, 0), a + d * .19 * u + V3(-sx * .09 * u, .04 * u, 0)], np.array([.046, .042, .026]) * u, mat, bone, .02 * u); return m


def thornbound(s):
    """An old guardian of the wood, stone at heart, drowned in roots and moss."""
    s.light = "#ffb040"; C = V3; bk = "bark"; s.moss = .72; r = s.rng
    s.ball(C(0, .20, 2.72), C(.74, .50, .56), bk, "chest", .16); s.ball(C(0, .10, 2.94), C(.92, .40, .30), bk, "chest", .18); s.ball(C(0, .06, 2.26), C(.46, .38, .42), bk, "spine", .16); s.ball(C(0, .0, 1.88), C(.46, .36, .30), bk, "hips", .14); s.ball(C(0, -.08, 3.05), C(.62, .40, .28), bk, "chest", .16)
    for q, sx in sides(s, "thigh"):
        a, b, c = s.h("upper_arm" + q), s.h("forearm" + q), s.h("hand" + q); U, F, G = "upper_arm" + q, "forearm" + q, "hand" + q
        s.ball(a + C(sx * .02, -.02, .06), C(.34, .36, .32), bk, {"chest": .35, U: .65}, .12)
        for j in range(3): w = TAU * j / 3 + sx; o = C(math.cos(w), math.sin(w), 0) * .085; s.tube([a + o, a * .5 + b * .5 + o * 1.3 + C(sx * .03, 0, 0), b + o * .9], [.17, .145, .115], bk, [U, U, {U: .5, F: .5}], .045, n=6); s.tube([b + o * .9, b * .5 + c * .5 + o * 1.7, c + o * 1.0], [.125, .155, .11], bk, [{U: .5, F: .5}, F, F], .045, n=6)
        golem_hand(s, q, sx, 1.55, bk, G, .7)
        a, b, c = s.h("thigh" + q), s.h("shin" + q), s.t("shin" + q); U, F, G = "thigh" + q, "shin" + q, "foot" + q; ox = C(sx * .13, 0, 0); s.tube([a + ox * .6, a * .5 + b * .5 + ox * 1.2 + C(0, .04, 0), b + ox * 1.1], [.27, .235, .165], bk, [U, U, {U: .5, F: .5}], .08, n=6); s.tube([b + ox * 1.1, b * .5 + c * .5 + ox * 1.1 + C(0, -.03, 0), c + ox * 1.05], [.17, .19, .16], bk, [{U: .5, F: .5}, F, F], .07, n=6)
        g = C(c[0], c[1], 0) + ox; s.ball(g + C(0, .10, .10), C(.20, .30, .13), bk, G, .07)
        for j in range(6): w = math.radians(-65 + 26 * j) * sx; d = C(math.sin(w), math.cos(w), 0); s.tube([g + C(0, .08, .12), g + d * .26 + C(0, .06, .075), g + d * .46 + C(0, .05, .02)], [.095, .060, .020], bk, G, .035, n=5)
        # slabs of old stone the wood grew round
        s.box(s.h("upper_arm" + q) + C(sx * .10, .02, .26), C(.30, .33, .12), "stone", {"chest": .3, "upper_arm" + q: .7}, rotm("Y", sx * 24) @ rotm("Z", sx * 8), .05, .03, taper=.18); s.box(s.h("forearm" + q) * .45 + s.h("hand" + q) * .55 + C(sx * .15, .02, 0), C(.06, .14, .22), "stone", "forearm" + q, rotm("Y", sx * 6), .03, .02, taper=-.12); s.box(b + ox * 1.1 + C(0, .15, .02), C(.14, .07, .17), "stone", {U: .5, F: .5}, rotm("X", -6), .04, .02, taper=.15)
    s.box(C(.24, .60, 2.86), C(.22, .07, .24), "stone", "chest", rotm("Z", -22) @ rotm("X", 14), .04, .02); s.box(C(-.27, .59, 2.84), C(.20, .07, .27), "stone", "chest", rotm("Z", 24) @ rotm("X", 14), .04, .02); s.box(C(.0, .47, 2.20), C(.20, .06, .13), "stone", "spine", rotm("X", -6), .04, .02)
    s.ball(C(0, .64, 2.60), C(.20, .20, .25), "void", "chest", .05, sub=True); s.ball(C(0, .54, 2.60), C(.150, .12, .195), "glow", "chest", .01)
    for j in range(9): w = TAU * j / 9; s.rod([C(math.cos(w) * .34, .57, 2.60 + math.sin(w) * .36), C(math.cos(w) * .24, .70, 2.60 + math.sin(w) * .29), C(math.cos(w + .3) * .17, .68, 2.60 + math.sin(w + .3) * .21)], [.050, .034, .006], "root", "chest", 7, 7, rough=.12)
    # a broad, low head: a brow of stone over two deep lights, bark cheeks, a beard of roots
    s.tube([C(0, .24, 2.98), C(0, .40, 3.18)], [.33, .29], bk, ["chest", "neck"], .10); s.ball(C(0, .46, 3.40), C(.27, .25, .29), bk, "head", .07); s.ball(C(0, .60, 3.20), C(.20, .15, .17), bk, "head", .06); s.tube([C(0, .665, 3.42), C(0, .735, 3.27)], [.038, .062], bk, "head", .035); s.box(C(0, .625, 3.515), C(.270, .115, .062), "stone", "head", rotm("X", -16), .035, .03, taper=.10); s.box(C(0, .56, 3.63), C(.17, .12, .06), "stone", "head", rotm("X", -34), .03, .03, taper=.2); s.box(C(0, .76, 3.150), C(.125, .10, .013), "void", "head", None, .01, .012, sub=True)
    for sx in (-1, 1):
        s.ball(C(sx * .175, .60, 3.30), C(.075, .085, .15), bk, "head", .04, rotm("Y", sx * 12)); s.ball(C(sx * .108, .720, 3.415), C(.075, .085, .042), "void", "head", .015, rotm("Y", sx * 10), sub=True); s.ball(C(sx * .108, .672, 3.410), C(.050, .034, .026), "eye", "head", .003, rotm("Y", sx * 10))
        A = [C(sx * .13, .40, 3.54), C(sx * .30, .34, 3.72), C(sx * .55, .24, 3.86), C(sx * .74, .26, 4.08), C(sx * .78, .34, 4.36)]; s.rod(A, [.085, .070, .056, .040, .005], "root", "head", 9, 16, rough=.10)
        for j, (i, d, l) in enumerate(((1, C(sx * .02, .16, .26), 1.), (2, C(sx * -.02, .02, .36), 1.), (2, C(sx * .24, -.05, .10), 1.), (3, C(sx * .22, .04, .20), .9), (3, C(-sx * .10, .16, .24), .8))): o = A[i]; s.rod([o, o + d * .55 * l + C(0, 0, -.02), o + d * l * 1.1], [.046, .030, .003], "root", "head", 7, 7, rough=.10)
        for j in range(7): x = sx * (.014 + .032 * j); L = .46 - .045 * j; s.rod([C(x, .74 - .022 * j, 3.12 + .012 * j), C(x * 1.15, .78 - .022 * j, 3.12 - L * .4), C(x * 1.05 + r.normal(0, .02), .74 - .02 * j, 3.12 - L * .75), C(x * .9 + r.normal(0, .03), .72, 3.12 - L)], [.028, .024, .016, .002], "root", "head", 6, 8, rough=.12)
    s.roots([C(r.choice([-1, 1]) * r.uniform(.42, .8), r.choice([-.5, .7]), r.uniform(2.3, 3.2)) for _ in range(34)], [C(r.normal() * .7, 0, -1) for _ in range(34)], 15, .125, r.uniform(.020, .050, 34), wob=.26, seg=7)
    for q, sx in sides(s, "thigh"): s.wind(s.h("upper_arm" + q), s.h("hand" + q) + C(0, 0, .1), [.27, .26, .22, .23, .19], 2.2, .032, "root", ["upper_arm" + q, "forearm" + q, "forearm" + q], 32, sx); s.wind(s.h("thigh" + q) + C(sx * .1, 0, 0), s.t("shin" + q) + C(sx * .13, 0, .05), [.27, .25, .19, .20, .17], 2.0, .032, "root", ["thigh" + q, "shin" + q, "shin" + q], 30, sx); s.shards(s.h("upper_arm" + q) + C(sx * .12, -.08, .34), (sx * .5, -.3, 1), 6, .46, .045, "root", {"chest": .3, "upper_arm" + q: .7}, .32, 6)
    s.fur(lambda P, N: (P[:, 2] > 2.75) * (N[:, 2] > .1) * (P[:, 1] < .5) * (P[:, 2] < 3.35) + (np.abs(P[:, 0]) > .75) * (P[:, 2] > 1.9) * (P[:, 2] < 2.6) * .25, 900, .34, .055, C(0, -.2, -1), "#3c4720", .18, "moss")
add("thornbound", rig=E_ + "thornbound.glb", make=thornbound, h=4.3, cell=.0195, tris=28000, face=(0, .5, 3.25, 3.2), glow=3., grain=2.2, relief=2.0)


# ================================================================================================ Sanctuary
def plates(s, c, R, n, w, h, d, mat, trim, bone, ang=0.):
    pass
def warden_golem(s):
    """An oath-guardian of the Order: a statue of cut stone held by bronze, lit from inside."""
    s.light = "#ff9a3c"; C = V3; st, dk, br = "stone", "darkstone", "bronze"; s.moss = .42; K = .010; B = lambda c, h_, m, b, rot=None, r=.03, t=0.: s.box(c, h_, m, b, rot, r, K, taper=t)
    # inner body, dark, seen in the joints; over it a broad cut chest, a narrow waist, a skirt of slabs
    s.ball(C(0, .10, 2.62), C(.40, .27, .46), dk, "chest", .1); s.tube([C(0, .02, 1.85), C(0, .08, 2.5)], [.25, .24], dk, ["hips", "spine"], .08); s.ball(C(0, 0, 1.80), C(.34, .24, .24), dk, "hips", .08); blk = lambda c, r_, m, b, rot=None, p=5., k=K: s.ball(c, r_, m, b, k, rot, p=p)
    blk(C(0, .13, 2.90), C(.66, .37, .32), st, "chest", rotm("X", 6), 4.2); s.box(C(0, .56, 2.62), C(.9, .12, .035), "void", "chest", rotm("X", 30), .01, .02, sub=True)
    for sx in (-1, 1): blk(C(sx * .27, .40, 2.93), C(.25, .12, .20), st, "chest", rotm("Z", -sx * 14) @ rotm("X", 10), 4.); s.box(C(sx * .43, .44, 2.52), C(.30, .30, .09), "void", "chest", rotm("Y", -sx * 38), .02, .02, sub=True)
    for j, (z, w) in enumerate(((2.44, .385), (2.27, .345), (2.11, .355))): blk(C(0, .08, z), C(w, .285 - .01 * j, .092), st, "spine" if j < 2 else "hips", None, 4.); s.ball(C(0, .08, z - .088), C(w * .97, .275, .022), br, "spine" if j < 2 else "hips", .004, p=3.4)
    s.ball(C(0, .02, 1.96), C(.40, .315, .055), br, "hips", .005, p=3.4)
    s.ball(C(0, .56, 2.90), C(.165, .20, .165), "void", "chest", .02, sub=True); s.ball(C(0, .40, 2.90), .125, "glow", "chest", .004)
    s.rod([C(math.cos(w) * .185, .535, 2.90 + math.sin(w) * .185) for w in np.linspace(0, TAU, 33)], .030, br, "chest", 8)
    for j in range(12): w = TAU * j / 12; L = .34 if j % 3 == 0 else .275; s.rod([C(math.cos(w) * .20, .515, 2.90 + math.sin(w) * .20), C(math.cos(w) * L, .49, 2.90 + math.sin(w) * L)], [.024, .002], br, "chest", 5)
    for j in range(7):
        w = math.radians(-150 + 50 * j); d = C(math.sin(w), math.cos(w), 0); L = .40 if j == 3 else .30; lg = {"hips": 1} if abs(d[0]) < .3 else {"hips": .55, ("thigh.R" if d[0] > 0 else "thigh.L"): .45}; o = C(0, .02, 1.86) + d * C(.41, .32, 0); R = rotm("Z", -math.degrees(w)) @ rotm("X", 9); s.box(o + d * .03 - C(0, 0, L), C(.165, .038, L), st, lg, R, .02, K, taper=-.05); s.box(o + d * .062 - C(0, 0, L * 1.0), C(.095, .012, L * .72), br, lg, R, .01, .004, taper=-.05)
    for q, sx in sides(s, "thigh"):
        a, b, c = s.h("upper_arm" + q), s.h("forearm" + q), s.h("hand" + q); U, F, G = "upper_arm" + q, "forearm" + q, "hand" + q; S_ = {"chest": .3, U: .7}
        s.ball(a, .22, dk, S_, .05); s.tube([a, b], [.15, .125], dk, [U, U], .03); s.ball(b, .150, br, {U: .5, F: .5}, .01); s.tube([b, c], [.12, .11], dk, [F, F], .03)
        for j in range(3): blk(a + C(sx * (.08 + .05 * j), -.01, .20 - .13 * j), C(.33 - .035 * j, .35 - .02 * j, .125), st, S_, rotm("Y", sx * (16 + 12 * j)), 3.4); s.ball(a + C(sx * (.10 + .05 * j), -.01, .115 - .13 * j), C(.315 - .035 * j, .345 - .02 * j, .022), br, S_, .004, rotm("Y", sx * (16 + 12 * j)), p=3.)
        s.tube([a * .80 + b * .20, a * .5 + b * .5, a * .16 + b * .84], [.165, .195, .165], st, [U, U, U], K, (C(0, 1, 0), 1.1)); s.tube([b * .84 + c * .16, b * .55 + c * .45, b * .10 + c * .90], [.175, .215, .150], st, [F, F, F], K, (C(0, 1, 0), 1.12)); s.ball(b * .86 + c * .14, C(.185, .205, .028), br, F, .004, p=2.6); s.ball(b * .10 + c * .90, C(.165, .185, .032), br, F, .004, p=2.6); s.box(b * .5 + c * .5 + C(sx * .195, .01, .02), C(.026, .075, .20), br, F, None, .01, .004, taper=.3)
        golem_hand(s, q, sx, 1.62, st, G, 1.); a, b, c = s.h("thigh" + q), s.h("shin" + q), s.t("shin" + q); U, F, G = "thigh" + q, "shin" + q, "foot" + q; o = C(sx * .07, 0, 0)
        s.tube([a + o, b + o], [.19, .14], dk, [U, U], .03); s.ball(b + o, .160, br, {U: .5, F: .5}, .01); s.tube([a * .75 + b * .25 + o, a * .18 + b * .82 + o], [.235, .180], st, [U, U], K); s.tube([b * .82 + c * .18 + o, b * .55 + c * .45 + o + C(0, -.02, 0), b * .08 + c * .92 + o], [.180, .215, .165], st, [F, F, F], K); s.ball(b + o + C(0, .13, .02), C(.125, .085, .175), st, {U: .5, F: .5}, K, p=3.); s.rod([b + o + C(0, .19, .10), b + o + C(0, .24, .22), b + o + C(0, .22, .34)], [.05, .035, .003], br, {U: .5, F: .5}, 6)
        s.ball(b * .10 + c * .90 + o, C(.190, .205, .034), br, F, .004, p=2.6); s.box(b * .5 + c * .5 + o + C(0, .20, .0), C(.05, .025, .22), br, F, None, .01, .004, taper=-.3); blk(C(c[0], .12, .10) + o, C(.20, .34, .105), st, G, None, 3.4); blk(C(c[0], .34, .07) + o, C(.175, .17, .075), st, G, None, 3.)
    # a closed helm with a tall fin and one cut of light
    s.tube([C(0, .20, 3.10), C(0, .26, 3.36)], [.18, .15], dk, ["neck", "head"], .04); s.ball(C(0, .20, 3.22), C(.29, .27, .065), br, "neck", .004, p=3.); blk(C(0, .20, 3.30), C(.25, .24, .06), st, "neck", None, 3.); s.ball(C(0, .27, 3.60), C(.205, .245, .29), st, "head", .02, p=2.8); s.tube([C(0, .43, 3.62), C(0, .47, 3.40)], [.125, .070], st, "head", .02, (C(0, 1, 0), 1.1)); s.box(C(0, .56, 3.605), C(.165, .16, .020), "void", "head", None, .008, .006, sub=True); s.box(C(0, .62, 3.48), C(.013, .12, .11), "void", "head", None, .006, .006, sub=True)
    for sx in (-1, 1):
        s.ball(C(sx * .072, .440, 3.605), C(.036, .02, .016), "eye", "head", .002)
        for j in range(3): d = C(sx * (.10 + .05 * j), -.16 - .06 * j, .26 - .07 * j); o = C(sx * .195, .24 - .03 * j, 3.68 - .05 * j); s.rod([o, o + d * .5, o + d], [.042, .040, .003], br, "head", 6, 6, .3)
    s.ball(C(0, .27, 3.685), C(.218, .258, .024), br, "head", .004, p=2.6)
    for j in range(7): w = math.radians(62 - 25 * j); o = C(0, .27 + math.sin(w) * .235, 3.62 + math.cos(w) * .27); d = C(0, math.sin(w - .45), math.cos(w - .45)); s.rod([o - d * .05, o + d * .10, o + d * (.24 - .012 * j)], [.055, .050, .012], br, "head", 6, None, .32)
    r = s.rng; s.shards(s.h("upper_arm.L") + C(-.08, -.10, .30), (-.3, -.3, 1), 4, .30, .06, "darkstone", {"chest": .3, "upper_arm.L": .7}, .3); s.roots([C(r.uniform(-.5, .5), -.3, r.uniform(2.2, 3.0)) for _ in range(9)] + [C(r.uniform(-.3, .3), .4, 1.9) for _ in range(4)], [C(r.normal(), 0, -1) for _ in range(13)], 14, .11, r.uniform(.012, .026, 13), wob=.3)
    s.fur(lambda P, N: (N[:, 2] > .5) * (P[:, 2] > 2.9) * (P[:, 2] < 3.3) + (P[:, 2] > 1.75) * (P[:, 2] < 1.9) * .5, 260, .20, .04, C(0, -.1, -1), "#3c4720", .15, "moss")
add("oathbreaker_sentinel", rig=E_ + "oathbreaker_sentinel.glb", make=warden_golem, h=4.0, cell=.0165, tris=26000, face=(0, .3, 3.4, 3.0), glow=3., grain=2., relief=1.0, smooth=0, soften=0, veins=("#ff8a30", 3.2, -.25, lambda P, N: (P[:, 2] > 1.4) * 1.))
ALL["oathbreaker_sentinel"]["blend"] = .012


def gate_breaker(s):
    """The brute that broke the gate, wearing pieces of it."""
    s.light = "#ff6a28"; C = V3; sk = "skin"; s.paint["skin"].update(a="#7a675c", b="#523e3a", wear="#8f7b6d")
    s.ball(C(0, .16, 2.18), C(.52, .37, .40), sk, "chest", .14); s.ball(C(0, .22, 1.78), C(.47, .42, .36), sk, "spine", .16); s.ball(C(0, .06, 1.46), C(.42, .33, .25), sk, "hips", .12); s.ball(C(0, .02, 2.42), C(.50, .28, .20), sk, "chest", .16)
    for sx in (-1, 1): s.ball(C(sx * .21, .43, 2.24), C(.23, .13, .17), sk, "chest", .06); s.ball(C(sx * .24, -.12, 2.28), C(.24, .14, .28), sk, "chest", .08)
    for q, sx in sides(s, "thigh"):
        a, b, c = s.h("upper_arm" + q), s.h("forearm" + q), s.h("hand" + q); U, F, G = "upper_arm" + q, "forearm" + q, "hand" + q
        s.ball(a + C(sx * .02, 0, .0), C(.22, .23, .25), sk, {"chest": .35, U: .65}, .10); s.tube([a, a * .5 + b * .5 + C(0, .03, 0), b], [.165, .175, .12], sk, [U, U, {U: .5, F: .5}], .06, n=6); s.ball(a * .45 + b * .55 + C(0, -.07, 0), C(.11, .11, .2), sk, U, .06); s.tube([b, b * .62 + c * .38, c], [.125, .155, .092], sk, [{U: .5, F: .5}, F, F], .05, n=6)
        a2, b2, c2 = s.h("thigh" + q), s.h("shin" + q), s.t("shin" + q); o = C(sx * .07, 0, 0); U2, F2, G2 = "thigh" + q, "shin" + q, "foot" + q; s.tube([a2 + o, a2 * .5 + b2 * .5 + o * 1.3 + C(0, .03, 0), b2 + o * 1.2], [.235, .215, .145], "hide", [U2, U2, {U2: .5, F2: .5}], .06, n=6); s.tube([b2 + o * 1.2, b2 * .6 + c2 * .4 + o * 1.2 + C(0, -.035, 0), c2 + o * 1.2], [.142, .145, .100], "hide", [{U2: .5, F2: .5}, F2, F2], .05, n=6); g = C(c2[0], c2[1], 0) + o * 1.2; s.tube([g + C(0, -.05, .09), g + C(0, .16, .085), g + C(0, .33, .065)], [.105, .112, .080], "hide", G2, .04); s.ball(g + C(0, .15, .03), C(.125, .28, .045), "claw", G2, .01, p=3)
        for j in range(5): z = .22 + .085 * j; s.wind(C(g[0], c2[1] - .01, z), C(g[0], c2[1] - .01, z + .02), .128 + .012 * j, 1.05, .015, "rope", F2, 16)
        for j in range(4): p = b * (1 - .2 - .2 * j) + c * (.2 + .2 * j); s.wind(p, p + (c - b) * .03, .155 - .013 * j, 1.05, .020, "iron" if j % 2 else "rope", F, 16, j)
    # hands: the right one shut on the haft
    c = s.h("hand.R"); ax0, ax1 = C(.695, -.10, .885), C(.695, 2.55, .845); s.ball(C(.70, .34, .94), C(.075, .10, .13), sk, "hand.R", .05); s.tube([c, C(.70, .34, 1.0)], [.088, .075], sk, ["forearm.R", "hand.R"], .05)
    for i in range(4): y = .25 + .062 * i; s.tube([C(.755, y, .97), C(.785, y, .89), C(.735, y, .815), C(.665, y, .82), C(.640, y, .88)], [.036, .036, .034, .031, .024], sk, "hand.R", .008)
    s.tube([C(.65, .24, .98), C(.625, .25, .92), C(.65, .33, .86)], [.040, .036, .028], sk, "hand.R", .012)
    c = s.h("hand.L"); golem_hand(s, ".L", -1, 1.12, sk, "hand.L", .55)
    # the maul: a gate beam bound in iron with the bars still through it
    s.tube([ax0, C(.695, 1.0, .87)], [.044, .044], "wood", "hand.R", .005); s.tube([ax0 + C(0, -.03, 0), ax0 + C(0, .04, 0)], [.064, .064], "iron", "hand.R", .005); s.box(C(.695, 1.62, .855), C(.155, .78, .165), "wood", "hand.R", None, .03, .008)
    for y in (.92, 1.30, 1.74, 2.18): s.box(C(.695, y, .855), C(.180, .055, .190), "iron", "hand.R", None, .012, .006)
    s.box(C(.695, 2.41, .855), C(.195, .065, .205), "rust", "hand.R", None, .02, .006)
    for y in (1.10, 1.52, 1.96):
        for z in (-1, 1): s.rod([C(.695, y, .855 + z * .13), C(.695, y, .855 + z * .30), C(.695, y + .02, .855 + z * .42)], [.030, .028, .003], "iron", "hand.R", 6); s.rod([C(.695 + z * .12, y + .10, .855), C(.695 + z * .26, y + .10, .855), C(.695 + z * .34, y + .12, .855)], [.028, .024, .003], "iron", "hand.R", 6)
    # armour hammered out of the gate
    s.ball(C(0, .19, 2.22), C(.57, .43, .36), "rust", "chest", .01, rotm("X", 6), p=2.4); s.box(C(0, .30, 1.86), C(1, 1, .10), "void", "chest", None, .01, .02, sub=True) if False else None
    for j, (z, w, d) in enumerate(((1.90, .50, .44), (1.74, .505, .455))): s.wind(C(0, .19, z), C(0, .19, z + .001), .0, 1, .001, "iron", "spine", 6) if False else s.ball(C(0, .20, z), C(w, d, .075), "iron" if j % 2 else "rust", "spine", .008, p=3)
    s.wind(C(0, .08, 1.56), C(0, .08, 1.60), .47, 1.05, .035, "rope", "hips", 26); s.wind(C(0, .08, 1.52), C(0, .08, 1.55), .475, 1.05, .035, "rope", "hips", 26, 2)
    for q, sx in sides(s, "thigh"):
        a = s.h("upper_arm" + q); S_ = {"chest": .35, "upper_arm" + q: .65}
        for j in range(3): s.ball(a + C(sx * (.03 + .035 * j), 0, .16 - .12 * j), C(.29 - .01 * j, .31 - .015 * j, .15), "rust" if j % 2 == 0 else "iron", S_, .008, rotm("Y", sx * (22 + 14 * j)), p=2.6)
    a = s.h("upper_arm.L"); [s.rod([a + C(-.10 + .02 * j, -.26 + .13 * j, .18), a + C(-.13, -.27 + .13 * j, .50), a + C(-.16, -.28 + .13 * j, .62 + .05 * (j % 2))], [.026, .026, .004], "iron", {"chest": .5, "upper_arm.L": .5}, 6) for j in range(5)]; s.box(a + C(-.12, 0, .38), C(.022, .31, .022), "iron", {"chest": .5, "upper_arm.L": .5}, rotm("Y", -6), .006); s.shards(s.h("upper_arm.R") + C(.08, 0, .24), (.4, -.2, 1), 4, .34, .036, "iron", {"chest": .4, "upper_arm.R": .6}, .3)
    # head: a bucket helm with bars, a thick jaw under it
    s.tube([C(0, .18, 2.44), C(0, .34, 2.62)], [.20, .165], sk, ["chest", "neck"], .08); s.ball(C(0, .37, 2.76), C(.150, .175, .185), sk, "head", .05); s.ball(C(0, .44, 2.63), C(.135, .13, .085), sk, "head", .04); s.box(C(0, .56, 2.628), C(.075, .05, .008), "flesh", "head", None, .004, .006, sub=True)
    for sx in (-1, 1): s.rod([C(sx * .060, .545, 2.60), C(sx * .072, .585, 2.65), C(sx * .070, .575, 2.71)], [.016, .013, .001], "bone", "head", 6, 6)
    s.ball(C(0, .36, 2.84), C(.185, .215, .165), "rust", "head", .008, p=2.5); s.box(C(0, .53, 2.775), C(.140, .13, .052), "void", "head", None, .02, .008, sub=True); [s.rod([C(math.sin(w) * .196, .37 - math.cos(w) * .226 * (-1), z) for w in np.linspace(0, TAU, 25)], .021, "iron", "head", 7) for z in (2.715, 2.845)]
    for i in range(5): x = (i - 2) * .058; s.rod([C(x, .598 - x * x * 2.2, 2.845), C(x, .604 - x * x * 2.2, 2.70)], .0125, "iron", "head", 6)
    for sx in (-1, 1): s.ball(C(sx * .062, .500, 2.782), C(.020, .014, .013), "eye", "head", .002); s.rod([C(sx * .17, .36, 2.90), C(sx * .30, .36, 2.98), C(sx * .34, .42, 3.12)], [.048, .036, .003], "bone", "head", 8, 9)
    # cloth and hide at the belt; broken gate timbers roped to the back
    for sg, w, m in ((1, .20, "cloth"), (-1, .26, "hide")):
        n, k = 9, 8; V, F, W = [], [], []
        for i in range(k):
            for j in range(n): x = (j / (n - 1) * 2 - 1) * w * (1 + .10 * i / k); z = 1.58 - i / (k - 1) * (.78 + .08 * math.sin(j * 2.3)); V.append(C(x, .08 + sg * (.445 + .03 * math.sin(j * 1.9) * i / k + .02 * i / k - .5 * x * x), z)); W.append(s.ww({"hips": 1, "thigh.L": .45 * i / k * (x < 0), "thigh.R": .45 * i / k * (x > 0)}))
        for i in range(k - 1):
            for j in range(n - 1): a = i * n + j; F.append([a, a + n, a + n + 1, a + 1][::sg])
        m_ = len(V); V += [v - C(0, sg * .012, 0) for v in V]; W += W; F += [[x + m_ for x in f][::-1] for f in F]; s.part(V, F, m, np.array(W))
    for j in range(3): x = (j - 1) * .17; s.rod([C(x - .06, -.36, 1.62 + .1 * j), C(x, -.36, 2.4), C(x + .07, -.33, 2.98 + .09 * (j % 2))], [.070, .072, .050], "wood", "chest", 8, 6, rough=.08)
    s.wind(C(0, -.02, 2.02), C(0, .02, 2.44), .56, 1.4, .028, "rope", "chest", 40); r = s.rng; s.roots([C(r.uniform(.2, .5), r.choice([-.3, .4]), 2.5) for _ in range(7)], [C(-.5, 0, -1) for _ in range(7)], 11, .08, r.uniform(.010, .020, 7), "darkbark", wob=.3)
    s.fur(lambda P, N: (P[:, 2] > 2.36) * (P[:, 2] < 2.62) * (N[:, 2] > 0) * (P[:, 1] < .42) * (np.abs(P[:, 0]) < .55) + (P[:, 2] > 1.36) * (P[:, 2] < 1.62) * .5, 700, .20, .034, C(0, -.35, -1), "#3c3026", .42)
add("gate_breaker", rig=E_ + "gate_breaker.glb", make=gate_breaker, h=3.1, cell=.0135, tris=30000, face=(0, .35, 2.7, 1.9), glow=2.6, grain=1.4, veins=("#ff5a20", 5, -.30, lambda P, N: (P[:, 0] > .1) * (P[:, 2] > 1.2) * (P[:, 1] < .7) * (P[:, 1] > -.2)))


# ================================================================================================ deer
def cervid(s, u, briar):
    C = V3; hd = "hide"; k = u; B = lambda y, z, x=0.: C(x, y, z) * k
    s.ball(B(.52, 1.06), C(.155, .27, .215) * k, hd, "chest", .09 * k); s.ball(B(.16, 1.03), C(.165, .36, .195) * k, hd, {"body": .6, "chest": .4}, .10 * k); s.ball(B(-.22, 1.04), C(.160, .34, .185) * k, hd, "body", .10 * k); s.ball(B(-.10, 1.12), C(.10, .62, .125) * k, hd, "body", .12 * k); s.ball(B(-.54, 1.07), C(.138, .22, .185) * k, hd, "body", .09 * k); s.ball(B(.50, 1.22), C(.075, .22, .07) * k, hd, "chest", .08 * k)
    nh, hh, ht = s.h("neck"), s.h("head"), s.t("head"); s.tube([nh + C(0, -.10, -.04) * k, nh * .5 + hh * .5 + C(0, .015, -.04) * k, hh + C(0, .02, -.01) * k], np.array([.185, .125, .088]) * k, hd, ["chest", "neck", {"neck": .5, "head": .5}], .08 * k, (C(1, 0, 0), .78), n=8); d = (ht - hh); d /= np.linalg.norm(d); L = .335 * k; e = lambda t, z, x=0.: hh + d * t * L + C(x, 0, z) * k
    s.ball(e(.14, .012), C(.070, .105, .078) * k, hd, "head", .04 * k); s.tube([e(.30, .0), e(.68, -.018), e(1.0, -.030)], np.array([.064, .050, .044]) * k, hd, "head", .035 * k, (C(1, 0, 0), .86)); s.ball(e(1.06, -.022), C(.027, .018, .020) * k, "claw", "head", .010 * k); s.tube([e(.20, -.058), e(.62, -.056), e(.93, -.060)], np.array([.042, .026, .021]) * k, hd, "head", .02 * k)
    for sx in (-1, 1): s.ball(e(.34, .032, sx * .056), C(.020, .034, .016) * k, hd, "head", .015 * k); s.ball(e(.36, .014, sx * .062), .0165 * k, "eye" if briar else "claw", "head", .003 * k); f = e(.02, .06, sx * .055); s.rod([f, f + C(sx * .075, -.03, .035) * k, f + C(sx * .135, -.045, .035) * k, f + C(sx * .175, -.05, .015) * k], np.array([.022, .046, .040, .003]) * k, hd, "head", 8, 9, 1., 0., .30)
    for q in ("fl", "fr", "bl", "br"):
        a, b, c = s.h("leg_" + q), s.h("shin_" + q), s.t("shin_" + q); sx = 1 if a[0] > 0 else -1; f = q[0] == "f"; U, F = "leg_" + q, "shin_" + q; BB = "chest" if f else "body"; ix = lambda x: C(sx * x, 0, 0) * k; x0 = -(abs(a[0]) / k - .125); cz = lambda y, z, x=0.: C(a[0] + sx * (x0 + x) * k, a[1] + y * k, z * k)
        if f: s.ball(cz(0, .98), C(.062, .125, .20) * k, hd, {BB: .6, U: .4}, .07 * k); s.tube([cz(-.02, .90), cz(-.035, .70), cz(.01, .485)], np.array([.078, .055, .036]) * k, hd, [U, U, {U: .5, F: .5}], .04 * k, n=6); s.tube([cz(.01, .485), cz(0, .27), cz(-.005, .13), cz(.018, .06)], np.array([.037, .0235, .027, .030]) * k, hd, [{U: .5, F: .5}, F, F, F], .015 * k, n=8)
        else: s.ball(cz(.03, .95), C(.066, .150, .20) * k, hd, {BB: .45, U: .55}, .12 * k, rotm("X", 12)); s.tube([cz(.07, .86), cz(.06, .70), cz(-.055, .53)], np.array([.100, .068, .037]) * k, hd, [U, U, {U: .5, F: .5}], .05 * k, n=6); s.tube([cz(-.055, .53), cz(-.035, .30), cz(-.012, .13), cz(.012, .06)], np.array([.038, .0255, .028, .031]) * k, hd, [{U: .5, F: .5}, F, F, F], .015 * k, n=8)
        for z in (-1, 1): s.tube([cz(.025, .055, z * .013), cz(.055, .012, z * .016)], np.array([.018, .021]) * k, "claw", F, .003 * k)
    t0, t1 = s.h("tail"), s.t("tail"); s.tube([t0 + C(0, .10, -.02) * k, t0 * .4 + t1 * .6 + C(0, .08, -.02) * k], np.array([.045, .022]) * k, hd, ["body", "tail"], .04 * k); mt = "root" if briar else "bone"; g = 1.35 if briar else 1.
    for sx in (-1, 1):
        o = e(.02, .085, sx * .035); A = [o, o + C(sx * .07, -.09, .13) * k * g, o + C(sx * .20, -.14, .29) * k * g, o + C(sx * .27, -.06, .46) * k * g, o + C(sx * .22, .05, .60) * k * g]; s.rod(A, np.array([.024, .020, .017, .012, .002]) * k * g, mt, "head", 8, 16, rough=.08)
        for i, dd, l in ((0.5, C(sx * .03, .17, .06), 1.), (1.4, C(sx * .05, .15, .13), 1.), (2.2, C(sx * .07, .13, .14), 1.), (2.9, C(sx * .10, -.02, .15), .9), (3.3, C(-sx * .05, .08, .13), .8)): j = int(i); p = A[j] * (1 - (i - j)) + A[j + 1] * (i - j); dd = dd * k * g * l; s.rod([p, p + dd * .5 - C(0, 0, .02) * k, p + dd], np.array([.014, .010, .0012]) * k * g, mt, "head", 6, 6)
    return e, cz
def stag(s):
    s.light = "#ffb040"; u = 1.33; e, _ = cervid(s, u, True); C = V3; r = s.rng; s.paint["hide"].update(a="#4c3a2a", b="#261c14")
    s.roots([C(r.uniform(-.15, .15), r.uniform(-.8, .85), 1.7) for _ in range(30)], [C(r.choice([-1, 1]), r.normal() * .8, -.6) for _ in range(30)], 14, .075, r.uniform(.009, .024, 30), wob=.30)
    P, N = s.on([C(r.uniform(-.25, .25), r.uniform(-.85, 1.0), 1.75) for _ in range(46)])
    for p, n in zip(P, N): d = n + C(0, -.7, .3); d /= np.linalg.norm(d); L = r.uniform(.10, .26); s.rod([p - n * .02, p + d * L * .5 + n * .02, p + d * L], [.017, .012, .001], "root", s.info(p[None])[2][0], 6, 5)
    for q in ("fl", "fr", "bl", "br"): a, c = s.h("leg_" + q), s.t("shin_" + q); x = C(-np.sign(a[0]) * (abs(a[0]) - .166), 0, 0); s.wind(C(a[0], a[1], 1.05) + x, C(c[0], c[1], .16) + x, [.14, .09, .06, .045, .05], 2.6, .0125, "root", ["leg_" + q, "shin_" + q, "shin_" + q], 34, a[0] * 9)
    s.ball(C(0, .98, 1.30), C(.085, .07, .11), "glow", "chest", .02); s.shards(C(0, .92, 1.42), (0, .7, .6), 7, .20, .018, "root", "chest", .5)
    s.fur(lambda P, N: (P[:, 1] > .55) * (P[:, 2] > 1.2) * (P[:, 1] < 1.28) * 1.6 + (P[:, 2] > .95) * (P[:, 1] < 1.25) * .8, 1300, .13, .020, lambda p: C(p[0] * .4, -1, -.65), "#4a3828", .24)
    s.fur(lambda P, N: (N[:, 2] > .35) * (P[:, 2] > 1.4) * (P[:, 1] < 1.0) * 1., 320, .15, .028, lambda p: C(p[0] * 3, -.4, -.8), "#3f4b20", .20, "moss")
add("briar_stag", rig="assets/characters/vareth/briar_stag.glb", make=stag, h=2.7, cell=.010, tris=15000, blotch=.2, face=(0, 1.45, 1.85, 1.9), glow=3., veins=("#ffb040", 6, -.25, lambda P, N: (P[:, 2] > .9) * (P[:, 1] > .1) * (P[:, 1] < 1.2)))
def deer(s):
    cervid(s, 1.0, False); C = V3; s.paint["hide"].update(a="#6b4c33", b="#563b27", wear="#7a5a3e"); s.tint = lambda P, N, c, i, m, z: c * (1 + (1.1 * ss(.25, -.6, N[:, 2]) * ss(.55, .75, P[:, 2]) * (P[:, 2] < 1.15) + 1.6 * ss(-.70, -.80, P[:, 1]) * (np.abs(P[:, 0]) < .10) - .35 * ss(.5, 1, N[:, 2]) + .7 * ss(1.40, 1.46, P[:, 1]) * ss(1.46, 1.40, P[:, 2]) - .4 * ss(.55, .2, P[:, 2])))[:, None] * np.isin(i, [j for j, x in enumerate(m) if x == "hide"])[:, None] + c * (~np.isin(i, [j for j, x in enumerate(m) if x == "hide"]))[:, None]
    s.fur(lambda P, N: (P[:, 2] > .72) * (P[:, 1] < 1.0) * 1. + (P[:, 1] < -.68) * 2, 1100, .062, .014, lambda p: C(p[0] * .4, -1, -.6), "#76532f", .16)
add("deer", rig="assets/characters/vareth/deer.glb", make=deer, h=2.0, cell=.0085, tris=11000, blotch=.14, face=(0, 1.2, 1.5, 1.5))


# ================================================================================================ bosses
def rings(s, c, R, r, mat, bone, ax=(0, 1, 0), n=40, seg=8, a0=0., a1=TAU, sq=1.):
    d, u, v = frame(ax); s.rod([np.asarray(c, float) + u * math.cos(a) * R + v * math.sin(a) * R for a in np.linspace(a0, a1, n)], r, mat, bone, seg, None, sq)
def sheet(s, f, nu, nv, mat, wt, th=.006):
    """A hanging cloth: f(u, v) -> point, wt(u, v) -> bones."""
    V = [np.asarray(f(j / (nu - 1) * 2 - 1, i / (nv - 1)), float) for i in range(nv) for j in range(nu)]; W = [s.ww(wt(j / (nu - 1) * 2 - 1, i / (nv - 1))) for i in range(nv) for j in range(nu)]; F = [[i * nu + j, i * nu + j + 1, (i + 1) * nu + j + 1, (i + 1) * nu + j] for i in range(nv - 1) for j in range(nu - 1)]; n = len(V); V = np.array(V); N = np.zeros_like(V)
    for q in F:
        x = np.cross(V[q[1]] - V[q[0]], V[q[3]] - V[q[0]])
        for i in q: N[i] += x
    N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9); s.part(np.concatenate([V, V - N * th]), F + [[x + n for x in q][::-1] for q in F], mat, np.array(W + W))


def sentinel(s):
    """The oath-bound colossus: a gatekeeper's harness of iron and gate-stone, filled with violet light, one shoulder made of the shield it lost."""
    s.light = "#a855ff"; C = V3; ir, st, br = "iron", "darkstone", "bronze"; K = .005; r = s.rng; blk = lambda c, h_, m, b, rot=None, p=4., k=K: s.ball(c, h_, m, b, k, rot, p=p); s.paint["cloth"].update(a="#3a2433", b="#170d16"); s.paint["iron"].update(a="#3f4148", b="#1b1b20", wear="#a09a90", cut=("dent", .003, 26)); s.paint["darkstone"].update(a="#6b675f", b="#2f2d2b", cut=("stone", .008, 9)); s.paint["bronze"].update(cut=("dent", .002, 30))
    s.tube([C(0, 0, .86), C(0, .01, 1.10), C(0, 0, 1.34)], [.135, .145, .17], "void", ["hips", "spine", "chest"], .05)
    # chest: stone breastplate split by the light, iron over the ribs
    blk(C(0, .02, 1.385), C(.265, .170, .145), st, "chest", rotm("X", 8), 3.4)
    for sx in (-1, 1): blk(C(sx * .115, .125, 1.41), C(.112, .070, .092), ir, "chest", rotm("Z", -sx * 16) @ rotm("X", 14), 3.4); s.box(C(sx * .23, .15, 1.235), C(.13, .14, .035), "void", "chest", rotm("Y", -sx * 36), .01, .01, sub=True)
    s.box(C(.012, .20, 1.385), C(.010, .10, .16), "void", "chest", rotm("Y", 9), .003, .012, sub=True); s.box(C(.012, .118, 1.385), C(.014, .02, .125), "glow", "chest", rotm("Y", 9), .003, .002)
    for j, (z, w) in enumerate(((1.225, .188), (1.150, .176), (1.075, .180), (1.0, .192))): blk(C(0, .008, z), C(w, .138, .046), ir if j % 2 == 0 else st, "spine" if j < 3 else {"spine": .4, "hips": .6}, rotm("X", 4), 3.4); s.ball(C(0, .008, z - .040), C(w * .99, .138, .008), br, "spine", .002, p=3.)
    blk(C(0, 0, .925), C(.195, .145, .050), ir, "hips"); s.ball(C(0, .0, .965), C(.200, .150, .016), br, "hips", .003, p=3.); blk(C(0, .155, .94), C(.050, .022, .050), br, "hips", rotm("Y", 45), 4.)
    rings(s, C(0, .182, .94), .030, .006, br, "hips", (0, 1, 0), 24, 6)
    # skirts of slabs: thigh plates of iron, torn cloth between
    for q, sx in sides(s, "thigh"):
        T_, S_, F_ = "thigh" + q, "shin" + q, "foot" + q; a, b, c = s.h(T_), s.h(S_), s.t(S_); o = C(sx * .022, 0, 0)
        for j in range(3): z = .87 - .085 * j; s.box(C(sx * (.150 + .008 * j), .055, z), C(.082 - .004 * j, .100, .054), ir if j != 1 else st, {"hips": .45, T_: .55}, rotm("Y", -sx * (12 + 3 * j)) @ rotm("Z", sx * 8), .014, K, taper=-.06)
        s.tube([a + o, b + o], [.085, .062], "void", [T_, T_], .01); s.tube([a * .7 + b * .3 + o, a * .2 + b * .8 + o], [.108, .084], ir, [T_, T_], K, (C(0, 1, 0), 1.12)); s.tube([b * .82 + c * .18 + o, b * .5 + c * .5 + o + C(0, -.012, 0), c + o], [.082, .100, .072], ir, [S_, S_, S_], K, (C(0, 1, 0), 1.12)); blk(b + o + C(0, .070, .012), C(.062, .044, .078), st, {T_: .5, S_: .5}, rotm("X", -6), 3.); s.rod([b + o + C(0, .10, .05), b + o + C(0, .135, .115), b + o + C(0, .13, .165)], [.022, .016, .001], br, {T_: .5, S_: .5}, 6)
        for z in (.355, .120): s.ball(C(b[0], -.004, z) + o, C(.092 if z > .2 else .083, .102 if z > .2 else .092, .013), br, S_, .002, p=2.6)
        s.box(C(b[0], .100, .24) + o, C(.020, .012, .095), br, S_, rotm("X", 3), .004, .002, taper=-.35)
        s.tube([C(c[0], -.075, .060) + o, C(c[0], .04, .078) + o, C(c[0], .16, .050) + o, C(c[0] + sx * .012, .275, .026) + o], [.070, .080, .064, .022], ir, F_, .012, (C(0, 0, 1), .80)); s.box(C(c[0], .06, -.03) + o, C(.2, .4, .034), "void", F_, None, .003, .003, sub=True)
        for j in range(4): y = .02 + .062 * j; s.ball(C(c[0], y, .046 - .004 * j) + o, C(.086 - .011 * j, .013, .064 - .011 * j), br if j == 3 else ir, F_, .003, rotm("X", -22), p=2.4)
        U, F, G = "upper_arm" + q, "forearm" + q, "hand" + q; a, b, c, d = s.h(U), s.h(F), s.h(G), s.t(G); ax = (b - a) / np.linalg.norm(b - a); bx = (d - b) / np.linalg.norm(d - b); s.tube([a, b], [.068, .058], "void", [U, F], .01); s.tube([a * .55 + b * .45, a * .12 + b * .88], [.086, .076], ir, [U, U], K); blk(b, C(.070, .078, .070), st, {U: .5, F: .5}, rotm("Y", sx * 45), 3.); s.tube([b, c], [.056, .050], "void", [F, F], .01); s.tube([b + bx * .055, b + bx * .12, b + bx * .205], [.078, .096, .070], ir, [F, F, F], K, (C(0, 1, 0), 1.10)); s.rod([b + C(sx * .02, -.05, .04), b + C(sx * .06, -.13, .06), b + C(sx * .08, -.19, .055)], [.028, .020, .001], br, {U: .5, F: .5}, 6)
        for t in (.062, .200): m = b + bx * t; rings(s, m, .082 if t < .1 else .074, .010, br, F, bx, 24, 6)
        # gauntlet, shut
        m = c + bx * .075; R = rotm("Y", sx * 35); blk(m + C(sx * .014, 0, .010), C(.046, .064, .060), ir, G, R, 3.); n_ = np.cross(bx, [0, 1., 0]) * -sx
        for i in range(4): y = (i - 1.5) * .030; s.tube([m + C(0, y, 0) + bx * .045 + n_ * .026, m + C(0, y, 0) + bx * .088 + n_ * .008, m + C(0, y, 0) + bx * .080 - n_ * .040, m + C(0, y, 0) + bx * .035 - n_ * .050], [.018, .018, .0165, .013], ir, G, .003)
        s.tube([m + C(0, .050, 0) - n_ * .01, m + C(0, .072, 0) + bx * .03 - n_ * .045, m + C(0, .040, 0) + bx * .062 - n_ * .062], [.020, .018, .014], ir, G, .004)
    # left: three great lames. right: the tower shield it carried, broken, bolted on as a shoulder
    aL = s.h("upper_arm.L"); wL = {"shoulder.L": .5, "upper_arm.L": .5}; aR = s.h("upper_arm.R"); wR = {"shoulder.R": .5, "upper_arm.R": .5}
    for j in range(4): R = rotm("Y", -(18 + 15 * j)); blk(aL + C(-.030 - .028 * j, 0, .072 - .056 * j), C(.128 - .009 * j, .150 - .008 * j, .046), ir, wL, R, 2.8); s.ball(aL + C(-.036 - .028 * j, 0, .040 - .056 * j), C(.124 - .009 * j, .149 - .008 * j, .009), br, wL, .002, R, p=2.8)
    for j in range(3): o = aL + C(-.05, (j - 1) * .075, .10); s.rod([o, o + C(-.03, (j - 1) * .01, .06), o + C(-.05, (j - 1) * .03, .13)], [.026, .018, .001], br, wL, 6)
    Rs = rotm("Y", 30) @ rotm("X", -4); s.box(aR + C(.075, .0, .060), C(.040, .200, .205), st, wR, Rs, .02, K, taper=.12); s.box(aR + C(.060, .0, .062), C(.040, .212, .217), ir, wR, Rs, .012, K, taper=.12); s.box(aR + C(.02, -.17, .27), C(.12, .075, .085), "void", wR, rotm("Y", 20) @ rotm("X", 35), .01, .008, sub=True); s.ball(aR + C(.125, .0, .055), C(.030, .060, .060), br, wR, .004, Rs)
    rings(s, aR + C(.118, 0, .060), .150, .011, br, wR, Rs @ C(1, 0, 0), 32, 6)
    for j in range(7): w = TAU * j / 7 + .3; p = Rs @ C(.045, math.cos(w) * .075, math.sin(w) * .075); q2 = Rs @ C(.043, math.cos(w) * .175, math.sin(w) * .175); s.rod([aR + C(.072, 0, .058) + p, aR + C(.072, 0, .058) + q2], [.0135, .002], br, wR, 5)
    blk(aR + C(-.02, 0, .035), C(.115, .125, .065), ir, wR, rotm("Y", 22), 3.)
    # gorget and the closed helm: a gate for a face
    s.tube([C(0, -.01, 1.46), C(0, .0, 1.62)], [.085, .070], "void", ["chest", "neck"], .02); blk(C(0, .0, 1.530), C(.150, .125, .040), ir, "chest", rotm("X", 8), 2.8); blk(C(0, .004, 1.578), C(.115, .108, .032), ir, "neck", rotm("X", 8), 2.8); s.ball(C(0, .004, 1.606), C(.112, .106, .008), br, "neck", .002, p=2.8)
    s.ball(C(0, .008, 1.742), C(.090, .110, .132), ir, "head", .01, p=2.35); s.tube([C(0, .070, 1.735), C(0, .108, 1.628)], [.070, .030], ir, "head", .016); s.box(C(0, .16, 1.700), C(.050, .075, .072), "void", "head", None, .012, .006, sub=True); s.box(C(0, .16, 1.748), C(.076, .075, .015), "void", "head", None, .006, .006, sub=True); s.ball(C(0, .070, 1.748), C(.064, .030, .007), "eye", "head", .001)
    for i in range(5): x = (i - 2) * .0205; s.rod([C(x, .118 - abs(x) * .35, 1.768 if i % 2 == 0 else 1.735), C(x, .134 - abs(x) * .45, 1.700), C(x * .75, .124 - abs(x) * .3, 1.628)], [.0068, .0072, .0050], br if i % 2 == 0 else ir, "head", 6, 9)
    s.rod([C(0, .122, 1.778), C(0, .100, 1.850), C(0, .015, 1.884), C(0, -.085, 1.848), C(0, -.115, 1.74)], [.009, .012, .013, .012, .008], br, "head", 7, 22)
    for sx in (-1, 1):
        s.rod([C(0, .124, 1.782), C(sx * .050, .108, 1.786), C(sx * .088, .045, 1.782), C(sx * .094, -.03, 1.772), C(sx * .060, -.10, 1.76), C(0, -.115, 1.755)], [.011, .0105, .010, .010, .009, .009], br, "head", 7, 26)
        for j in range(4): a = math.radians(13 + 25 * j); L_ = .20 - .030 * j; d = C(sx * math.sin(a), -.22, math.cos(a)); o = C(sx * math.sin(a) * .082, -.03, 1.745 + math.cos(a) * .118); s.rod([o, o + d * L_ * .35, o + d * L_ * .8, o + d * L_], [.016, .0185, .012, .001], br if j % 2 == 0 else ir, "head", 6, 10, .38)
    # cloth that was a gatekeeper's: front panel, sides, and what is left of a cloak
    tr = r.uniform(0, .16, 64)
    sheet(s, lambda u, v: C(u * (.088 + .02 * v), .150 + .035 * v + .010 * math.sin(u * 5) * v, .915 - v * (.52 - tr[int((u + 1) * 12)] * v)), 17, 12, "cloth", lambda u, v: {"hips": 1, "thigh.L": .5 * v * (u < 0), "thigh.R": .5 * v * (u > 0)}, .005)
    sheet(s, lambda u, v: C(u * (.125 + .05 * v), -.150 - .055 * v + .012 * math.sin(u * 7) * v, .915 - v * (.62 - tr[20 + int((u + 1) * 12)] * v)), 21, 13, "cloth", lambda u, v: {"hips": 1, "thigh.L": .45 * v * (u < 0), "thigh.R": .45 * v * (u > 0)}, .005)
    sheet(s, lambda u, v: C(u * (.215 + .05 * v) - .02, -.165 - .05 * math.sin(v * 2.4) - .012 * math.sin(u * 8 + 1) * (.3 + v), 1.505 - v * (.86 - .30 * (u > .25) - tr[30 + int((u + 1) * 14)] * 1.6 * v)), 25, 18, "cloth", lambda u, v: {"chest": max(0, 1 - v * 2.2), "spine": max(0, 1 - abs(v - .45) * 2.2), "hips": max(0, v * 1.8 - .7)}, .005)
    # chains still hanging from the gate, and the light that got in
    for (p0, p1, b0) in ((C(-.20, .165, 1.33), C(.17, .175, 1.18), "chest"), (C(-.19, .10, .955), C(.20, .06, .955), "hips"), (C(.10, -.175, 1.42), C(-.17, -.165, 1.10), "spine")):
        n = 13
        for i in range(n): t = i / (n - 1); p = p0 * (1 - t) + p1 * t - C(0, 0, math.sin(t * math.pi) * .055); t2 = t + .02; d = (p1 - p0) / np.linalg.norm(p1 - p0) - C(0, 0, math.cos(t * math.pi) * .4); d /= np.linalg.norm(d); _, u, v = frame(d); u = u if i % 2 else v; s.rod([p + d * math.cos(w) * .021 + u * math.sin(w) * .0135 for w in np.linspace(0, TAU, 11)], .0052, ir, b0, 5)
    s.shards(C(.13, -.10, 1.52), (.35, -.6, 1), 9, .20, .020, "glow", "chest", .38); s.shards(aL + C(-.02, -.08, .08), (-.3, -.6, .8), 5, .12, .013, "glow", wL, .4); s.shards(C(-.06, -.15, 1.33), (-.1, -1, .4), 6, .13, .015, "glow", "chest", .4)
    P, N = s.on([C(r.uniform(-.2, .2), r.choice([-.15, .16]), r.uniform(1.0, 1.5)) for _ in range(16)]); s.roots(P, r.normal(0, 1, (16, 3)), 10, .034, r.uniform(.004, .009, 16), "claw", wob=.4)
add("sentinel", rig="assets/megascans/characters/death_samurai_rigged.glb", make=sentinel, h=1.95, cell=.0078, tris=42000, face=(0, .05, 1.70, 1.0), glow=3.2, smooth=0, soften=0, blend=.008, veins=("#a855ff", 9, -.22, lambda P, N: (P[:, 2] > .8) * (P[:, 2] < 1.6)))


ONE = {"body": (V3(0, 0, 0), V3(0, 1, 0))}
def w_paint(s): s.light = "#8fc4ff"; s.paint["pale"].update(cut=("stone", .02, 1.6)); s.paint["gold"].update(cut=("dent", .006, 3)); s.paint["glass"].update(cut=None)
def warden_body(s):
    """The Astral Warden: an observatory that learned to walk. A keel of pale stone ribbed in gold, a ring for a head, a lens for an eye."""
    w_paint(s); C = V3; pa, go, gl, B = "pale", "gold", "glass", "body"; r = s.rng; Y = np.array([-2.7, -2.3, -1.5, -.4, .8, 1.7, 2.3, 2.7]); W = np.array([.12, .55, .95, 1.10, 1.18, 1.02, .72, .42]); w = lambda y: float(np.interp(y, Y, W))
    s.tube([C(0, y, .05 + .06 * y * .3) for y in Y], W * .93, gl, B, .05, (C(0, 0, 1), .86))
    for j in range(8):                 # plates laid like a tortoise's, each lapping the next
        y = 2.05 - .60 * j; k_ = w(y); s.ball(C(0, y, .16), C(k_ * 1.06, .42, k_ * .98), pa, B, .02, rotm("X", 13), p=2.5)
    s.box(C(0, 0, -1.02), C(3, 4, .62), "void", B, None, .05, .05, sub=True); s.tube([C(0, y, -.26) for y in Y[1:-1]], W[1:-1] * .66, gl, B, .02, (C(0, 0, 1), .62))
    for j in range(8): y = 1.76 - .60 * j; k_ = w(y); rings(s, C(0, y, .12), k_ * 1.10, .062, go, B, (0, 1, .22), 34, 7, -.30, math.pi + .30)
    for sx in (-1, 1):
        s.rod([C(sx * w(y) * 1.03, y, -.32 + .03 * y) for y in np.linspace(-2.4, 2.4, 18)], .085, go, B, 8, None, 1.4)
        for y in (-1.55, 1.45):        # hip drums with a dial on each face
            yy = -y; s.tube([C(sx * .85, yy, -.12), C(sx * 1.52, yy, -.15)], [.66, .60], pa, B, .06); s.tube([C(sx * 1.46, yy, -.15), C(sx * 1.64, yy, -.15)], [.52, .50], gl, B, .01)
            rings(s, C(sx * 1.55, yy, -.15), .60, .075, go, B, (1, 0, 0), 32, 8); rings(s, C(sx * 1.67, yy, -.15), .30, .040, go, B, (1, 0, 0), 24, 6)
            for i in range(12): a = TAU * i / 12; s.rod([C(sx * 1.66, yy + math.cos(a) * .36, -.15 + math.sin(a) * .36), C(sx * 1.66, yy + math.cos(a) * (.50 if i % 3 else .56), -.15 + math.sin(a) * (.50 if i % 3 else .56))], [.026, .012], go, B, 5)
    for i in range(9): y = 1.75 - i * .44; h_ = (.62 - .085 * abs(i - 3)); z = w(y) * .98 + .12; s.rod([C(0, y, z - .12), C(0, y - .05, z + h_ * .4), C(0, y - .16, z + h_)], [.13, .075, .006], pa if i % 2 else go, B, 8, None)
    # the orbital arm: two great arcs over the back, with small worlds on them
    for R, tilt, off in ((1.95, .55, .15), (1.62, -.45, -.35)):
        ax = (math.sin(tilt), .25, math.cos(tilt)); d, u, v = frame(ax); c = C(0, off - .3, .55); rings(s, c, R, .042, go, B, ax, 72, 7)
        for a, q in ((.7, .17), (2.4, .11), (4.3, .22)): p = c + u * math.cos(a) * R + v * math.sin(a) * R; s.ball(p, q, gl if q > .15 else go, B, .005); rings(s, p, q * 1.35, .018, go, B, (0, .3, 1), 20, 5)
    # a neck of stacked drums rising to the ring
    path = spline([C(0, 2.35, .25), C(0, 2.95, .55), C(0, 3.40, 1.05), C(0, 3.72, 1.62)], 9)
    for i in range(8): p, q = path[i], path[i + 1]; r_ = .46 - .030 * i; s.tube([p * .92 + q * .08, p * .25 + q * .75], [r_, r_ * .92], pa, B, .01); s.tube([p * .2 + q * .8, p * .05 + q * .95], [r_ * 1.10, r_ * 1.10], go, B, .008)
    c = C(0, 4.0, 3.1); rings(s, c, 1.45, .155, pa, B, (0, 1, 0), 56, 10, 0, TAU, 1.3); rings(s, c + C(0, .10, 0), 1.45, .075, go, B, (0, 1, 0), 56, 8); rings(s, c, 1.62, .040, go, B, (0, 1, 0), 56, 6); rings(s, c, 1.27, .034, go, B, (0, 1, 0), 48, 6); rings(s, c, 1.12, .055, go, B, (math.sin(.55), math.cos(.55), 0), 48, 7); rings(s, c, .86, .040, pa, B, (math.sin(-.8), math.cos(-.8), .3), 40, 7)
    for i in range(24): a = TAU * i / 24; d = C(math.sin(a), 0, math.cos(a)); L = .80 if i % 6 == 0 else .42 if i % 2 == 0 else .16; s.rod([c + d * 1.60, c + d * (1.60 + L * .5), c + d * (1.60 + L)], [.075 if i % 2 == 0 else .035, .05 if i % 2 == 0 else .026, .004], go if i % 2 == 0 else pa, B, 6)
    for i in range(3): a = TAU * i / 3 + .5; d = C(math.sin(a), 0, math.cos(a)); s.rod([c + d * .36, c + d * 1.32], [.026, .034], go, B, 6)
    rings(s, c, .40, .055, go, B, (0, 1, 0), 36, 8); s.ball(c, C(.33, .17, .33), "glow", B, .004); s.ball(c + C(0, .15, 0), C(.13, .05, .13), "eye", B, .004)
    for i in range(5): s.rod([C(0, -2.5, .1 - .02 * i), C((i - 2) * .16, -3.05, .22), C((i - 2) * .32, -3.55, .10), C((i - 2) * .40, -3.95, -.18)], [.07, .05, .035, .004], go, B, 6, 9)
def w_limb(ln, r0, r1, foot):
    def f(s):
        w_paint(s); C = V3; pa, go, gl, B = "pale", "gold", "glass", "body"; R = lambda t: r0 + (r1 - r0) * t
        s.tube([C(0, 0, 0), C(0, 0, -ln)], [r0 * .72, r1 * .8], gl, B, .01); s.tube([C(0, 0, -.16 * ln), C(0, -.05, -.42 * ln), C(0, 0, -.86 * ln)], [r0 * 1.02, r0 * 1.16, r1 * 1.05], pa, B, .02)
        for i in range(10): a = TAU * i / 10; d = C(math.cos(a), math.sin(a), 0); s.tube([d * R(.2) * 1.34 + C(0, 0, -.20 * ln), d * R(.42) * 1.50 + C(0, -.05, -.42 * ln), d * R(.84) * 1.40 + C(0, 0, -.82 * ln)], [.050, .062, .040], "void", B, .02, sub=True)
        for t in (.14, .50, .86): rings(s, C(0, -.05 * math.sin(t * math.pi), -t * ln), R(t) * 1.16, .055, go, B, (0, 0, 1), 28, 7)
        s.tube([C(-r0 * 1.15, 0, 0), C(r0 * 1.15, 0, 0)], [r0 * .98, r0 * .98], pa, B, .01); s.tube([C(-r0 * 1.32, 0, 0), C(r0 * 1.32, 0, 0)], [r0 * .62, r0 * .62], go, B, .01)
        for sx in (-1, 1): rings(s, C(sx * r0 * 1.16, 0, 0), r0 * .92, .045, go, B, (1, 0, 0), 26, 7); s.ball(C(sx * r0 * 1.40, 0, 0), r0 * .30, "glow", B, .003)
        s.rod([C(0, r0 * .9, -.10 * ln), C(0, r0 * 1.5, -.26 * ln), C(0, r0 * 1.35, -.50 * ln)], [.11, .07, .006], go, B, 7, 9)
        if foot:
            s.ball(C(0, 0, -ln - .02), C(.40, .40, .20), pa, B, .05); s.ball(C(0, 0, -ln - .20), C(.72, .72, .075), pa, B, .03, p=3.); rings(s, C(0, 0, -ln - .16), .70, .045, go, B, (0, 0, 1), 36, 7)
            for i in range(6): a = TAU * (i + .5) / 6; d = C(math.cos(a), math.sin(a), 0); s.tube([d * .36 + C(0, 0, -ln - .02), d * .72 + C(0, 0, -ln - .13), d * .98 + C(0, 0, -ln - .235)], [.15, .12, .045], pa, B, .03); s.rod([d * .46 + C(0, 0, -ln + .13), d * .80 + C(0, 0, -ln - .01), d * 1.02 + C(0, 0, -ln - .20)], [.040, .034, .008], go, B, 6, 7)
    return f
STARS = ("#7fb8ff", 1.9, -.30, lambda P, N: 1. * (N[:, 2] < .9))
add("warden_body", bones=ONE, make=warden_body, h=8., cell=.042, tris=26000, face=(0, 4., 3.1, 3.), glow=2.6, grain=7., smooth=0, blend=.02, veins=STARS)
add("warden_thigh", bones=ONE, make=w_limb(2.3, .42, .26, False), h=3., cell=.019, tris=6000, face=(0, 0, -.4, 1.4), glow=2.6, grain=6., smooth=0, blend=.02)
add("warden_shin", bones=ONE, make=w_limb(2.5, .28, .16, True), h=3., cell=.020, tris=7000, face=(0, 0, -2.4, 1.6), glow=2.6, grain=6., smooth=0, blend=.02)


# ================================================================================================ small things
def moth_body(s):
    s.light = "#c8f080"; C = V3; B = "body"; s.paint["hide"].update(a="#6b6040", b="#33301d"); s.tube([C(0, .12, .0), C(0, .02, .006), C(0, -.10, -.004), C(0, -.20, -.03)], [.030, .038, .034, .010], "hide", B, .02); s.ball(C(0, .145, .004), C(.026, .024, .024), "hide", B, .01)
    for sx in (-1, 1): s.ball(C(sx * .020, .158, .008), .0105, "eye", B, .001); s.rod([C(sx * .010, .160, .02), C(sx * .040, .22, .06), C(sx * .085, .25, .07)], [.003, .0025, .0008], "root", B, 5, 8); [s.rod([C(sx * (.012 + .012 * j), .17 + .022 * j, .024 + .012 * j), C(sx * (.030 + .016 * j), .155 + .022 * j, .036 + .012 * j)], [.0016, .0006], "root", B, 4) for j in range(4)]; [s.rod([C(sx * .02, .08 - .05 * j, -.02), C(sx * .07, .09 - .06 * j, -.045), C(sx * .085, .10 - .08 * j, -.10)], [.005, .004, .001], "claw", B, 5, 6) for j in range(3)]
    for j in range(5): s.ball(C(0, -.05 - .032 * j, -.028 - .004 * j), C(.020 - .002 * j, .012, .014), "glow", B, .003)
    s.fur(lambda P, N: (P[:, 1] < .13) * (P[:, 1] > -.05) * (N[:, 2] > -.4), 90, .040, .010, C(0, -1, .1), "#8c8058", .5)
def moth_wing(s):
    C = V3; s.light = "#c8f080"; s.paint["hide"].update(a="#7a6a40", b="#3d3520", cut=None); s.tube([C(0, 0, 0), C(.05, .02, 0)], [.006, .004], "hide", "body", .004)
    def f(u, v):
        x = (u + 1) / 2; return C(x * .30, .085 * (1 - x * .1) + .05 * math.sin(x * 3) - v * (.13 + .15 * math.sin(min(1, x * 1.25) * math.pi * .72)) * (1 + .05 * math.sin(x * 21)), .012 * math.sin(x * 5) + .010 * math.sin(v * 9 + x * 4))
    sheet(s, f, 22, 14, "hide", lambda u, v: "body", .002)
    def tint(P, N, c, i, m, z): d = np.hypot(P[:, 0] - .19, (P[:, 1] + .015) * 1.1); e = ss(.052, .046, d) * ss(.024, .030, d); k = ss(.022, .018, d); b = ss(.24, .30, P[:, 0]) * .6; q = .75 + .35 * np.sin(np.arctan2(P[:, 1] - .05, P[:, 0]) * 40); return c * (q * (1 - b) * (1 - .85 * e))[:, None] + k[:, None] * np.array(lin("#9fb860"))
    s.tint = tint
    for j in range(6): a = math.radians(24 - 17 * j); s.rod([C(0, 0, .004), C(math.cos(a) * .14, math.sin(a) * .14, .010), C(math.cos(a) * .26, math.sin(a) * .24 * (1 if a < 0 else .5), .006)], [.0035, .0024, .0006], "root", "body", 4, 7)
add("moth_body", bones=ONE, make=moth_body, h=.3, cell=.0045, tris=1400, face=(0, .1, 0, .2), glow=3., grain=.3, relief=.15, smooth=1, blend=.01)
add("moth_wing", bones=ONE, make=moth_wing, h=.3, cell=.0025, tris=200, face=(.15, 0, 0, .25), glow=2., grain=.3, relief=0., smooth=0, blend=.01)
