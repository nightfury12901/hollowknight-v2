"""The hounds of Ashen Reach and the long hunters of the drowned gardens. Imported at the foot of bestiary.py."""
from bestiary import *
from bestiary import ALL, beast_leg, teeth, sides, E_, NF


def _canine(s, u=1.0, C=V3):
    s.ball(C(0, .44, .90), C(.19, .33, .235), "hide", "chest", .08); s.ball(C(0, .02, .84), C(.135, .38, .165), "hide", "spine", .10); s.ball(C(0, -.30, .84), C(.125, .30, .145), "hide", {"spine": .5, "hips": .5}, .10); s.ball(C(0, -.64, .80), C(.155, .24, .175), "hide", "hips", .10); s.ball(C(0, .52, 1.05), C(.11, .22, .10), "hide", "chest", .10)
    for q, sx in sides(s, "thigh"): beast_leg(s, q, sx, .95, False); beast_leg(s, q, sx, .95, True)
    s.tube([C(0, .56, 1.0), C(0, .80, 1.09), C(0, 1.02, 1.21)], [.175, .135, .105], "hide", ["chest", "neck", {"neck": .5, "head": .5}], .08, (C(1, 0, 0), .85))
    s.ball(C(0, 1.09, 1.235), C(.098, .135, .095), "hide", "head", .05); s.tube([C(0, 1.14, 1.225), C(0, 1.28, 1.195), C(0, 1.42, 1.168)], [.070, .052, .036], "hide", "head", .035, (C(0, 0, 1), .86)); s.ball(C(0, 1.445, 1.182), C(.024, .018, .017), "claw", "head", .008)
    for sx in (-1, 1): s.ball(C(sx * .052, 1.155, 1.283), C(.032, .055, .020), "hide", "head", .02, rotm("X", -18)); s.ball(C(sx * .066, 1.175, 1.252), .020, "void", "head", .010, sub=True); s.ball(C(sx * .060, 1.170, 1.252), .0165, "eye", "head", .002); s.ball(C(sx * .075, 1.06, 1.19), C(.035, .06, .05), "hide", "head", .03)
    s.tube([C(0, 1.09, 1.145), C(0, 1.24, 1.105), C(0, 1.385, 1.092)], [.050, .034, .023], "hide", "jaw", .012, (C(0, 0, 1), .8)); s.box(C(0, 1.33, 1.133), C(.075, .150, .013), "flesh", "jaw", rotm("X", -9), .008, .008, True)
    for sx in (-1, 1): teeth(s, C(sx * .043, 1.17, 1.158), C(sx * .024, 1.425, 1.142), 9, .034, .0062, -1, "head"); teeth(s, C(sx * .036, 1.18, 1.112), C(sx * .017, 1.375, 1.105), 8, .028, .0055, 1, "jaw")
    s.tube([s.h("tail") + C(0, .06, 0), s.t("tail"), s.t("tail2")], [.062, .046, .012], "hide", ["hips", "tail", "tail2"], .05, n=9)


def slag(s):
    """A dog the furnaces keep: poured, cracked, cooling from the outside in. No fur; plates of clinker, and a belly that is still liquid."""
    s.light = "#ff7a28"; C = V3; r = s.rng
    s.paint["hide"].update(a="#2b2725", b="#0f0d0d", wear="#5d524b"); s.paint["bone"].update(a="#4a4340", b="#1a1716", wear="#8a7a70"); s.paint["root"].update(a="#3a3432", b="#121011", wear="#6a5f58"); s.paint["flesh"].update(a="#ff6a1c", b="#7a1c08"); s.paint["claw"].update(a="#3a3230", b="#141011")
    _canine(s)
    s.ball(C(0, .56, 1.06), C(.20, .24, .20), "hide", "chest", .09); s.ball(C(0, 1.10, 1.10), C(.095, .17, .075), "hide", "jaw", .05)      # a mastiff's front
    for sx in (-1, 1): s.ball(C(sx * .15, .30, .80), C(.05, .20, .085), "glow", "chest", .02); s.ball(C(sx * .125, -.10, .78), C(.04, .20, .06), "glow", "spine", .02)
    # clinker plates, overlapping backwards
    for i in range(46):
        t = r.uniform(0, 1); y = .86 - 1.55 * t; a = r.normal() * .75; b = "neck" if y > .72 else "chest" if y > .34 else "spine" if y > -.38 else "hips"; zc = float(np.interp(y, [-.75, -.3, .1, .55, .9], [.83, .85, .86, .98, 1.08])); R = float(np.interp(y, [-.75, -.3, .1, .55, .9], [.15, .13, .15, .22, .15]))
        P_, N_ = s.on([C(math.sin(a) * R, y, zc + math.cos(a) * R)], 6); p, n = P_[0], N_[0]; w = r.uniform(.045, .095); d = C(0, -1, 0) * .7 + n * .45; s.rod([p - n * .02 + C(0, w * .6, 0), p + n * .035 + d * w * .5, p + n * .03 + d * w * 1.7], [w * .95, w * .8, .006], "bone" if i % 3 else "root", b, 5, 4, .6, .30)
    for i in range(9): t = i / 8; y = .74 - 1.35 * t; b = "chest" if y > .4 else "spine" if y > -.4 else "hips"; z = float(np.interp(y, [-.75, -.3, .1, .55, .75], [.97, .98, 1.0, 1.17, 1.20])); L = .26 * (1 - .6 * t); s.rod([C(0, y, z - .05), C(r.normal(0, .02), y - .05, z + L * .5), C(r.normal(0, .03), y - .16, z + L)], [.060, .038, .003], "root", b, 5, 5, .7, .25)
    for sx in (-1, 1):
        s.rod([C(sx * .07, 1.05, 1.29), C(sx * .13, .96, 1.36), C(sx * .17, .82, 1.37), C(sx * .19, .70, 1.32)], [.044, .036, .024, .003], "root", "head", 6, 9, rough=.2)      # swept horns, not ears
        s.rod([C(sx * .060, 1.22, 1.13), C(sx * .085, 1.34, 1.10), C(sx * .070, 1.45, 1.16)], [.022, .018, .002], "bone", "jaw", 6, 7)
    for q, sx in sides(s, "thigh"):
        for b0, b1, R in (("upper_arm", "forearm", .10), ("thigh", "shin", .11)):
            o = s.h(b0 + q); e = s.h(b1 + q)
            for j in range(4): t = j / 4; p = o * (1 - t) + e * t; s.rod([p + C(-sx * R * .7, .04, .05), p + C(-sx * R * 1.15, -.02, .0), p + C(-sx * R * 1.05, -.09, -.05)], [.055, .045, .004], "bone", b0 + q, 5, 4, .6, .25)


def eelhound(s):
    """A thing of the gardens that learned to walk when the tide went out: a long finned back, a lamp, and a mouth that is most of the head."""
    s.light = "#7fffe0"; C = V3; r = s.rng
    s.paint["hide"].update(a="#24484e", b="#0b1c26", wear="#6f9a94"); s.paint["bone"].update(a="#d6dcc4", b="#6f8078"); s.paint["root"].update(a="#3f7f7c", b="#143038", wear="#a0d0c0"); s.paint["flesh"].update(a="#6a3a5a", b="#2a1428"); s.paint["claw"].update(a="#c8d0b8", b="#5a6a62")
    _canine(s)
    s.ball(C(0, 1.16, 1.22), C(.120, .17, .105), "hide", "head", .06); s.ball(C(0, 1.14, 1.105), C(.105, .19, .055), "hide", "jaw", .05)
    for sx in (-1, 1):
        teeth(s, C(sx * .085, 1.12, 1.165), C(sx * .035, 1.42, 1.150), 8, .085, .0075, -1, "head"); teeth(s, C(sx * .075, 1.12, 1.115), C(sx * .030, 1.39, 1.105), 7, .075, .0070, 1, "jaw")
        for i in range(5): y = .92 - .05 * i; s.rod([C(sx * .10, y, 1.18), C(sx * .24, y - .10, 1.24 - .03 * i), C(sx * .34, y - .24, 1.20 - .05 * i)], [.012, .008, .001], "bone", "neck", 5, 7)      # a frill of gill spines
        s.rod([C(sx * .09, .94, 1.20), C(sx * .22, .84, 1.23), C(sx * .31, .70, 1.17)], [.090, .080, .010], "root", "neck", 6, 5, .10)
        for i in range(9): y = .62 - .15 * i; P_, N_ = s.on([C(sx * .16, y, .90)], 6); b = "chest" if y > .35 else "spine" if y > -.38 else "hips"; NF.bead(s, P_[0] + N_[0] * .004, .016 - .0008 * i, "glow", b)
    # the sail along the back: spines, and the skin between them
    top = lambda y: float(np.interp(y, [-.75, -.3, .1, .55, .85], [.95, .97, .99, 1.13, 1.17])); ys = np.linspace(.80, -.95, 17); hs = .36 * np.sin(np.linspace(.35, 2.9, 17)) + .05
    for i, (y, h) in enumerate(zip(ys, hs)):
        b = "neck" if y > .7 else "chest" if y > .4 else "spine" if y > -.4 else "hips"; z = top(y); s.rod([C(0, y, z - .04), C(0, y - .05, z + h * .5), C(0, y - .15, z + h)], [.013, .009, .001], "bone", b, 5, 6)
        if i < 16: y2, h2 = ys[i + 1], hs[i + 1]; s.rod([C(0, (y + y2) / 2, top(y) - .03), C(0, (y + y2) / 2 - .05, top(y) + (h + h2) * .24), C(0, (y + y2) / 2 - .11, top(y) + (h + h2) * .40)], [.066, .062, .030], "root", b, 6, 5, .09)
    s.rod([C(0, 1.10, 1.30), C(0, 1.16, 1.50), C(0, 1.36, 1.60), C(0, 1.56, 1.54)], [.016, .011, .008, .007], "hide", "head", 6, 12); NF.bead(s, C(0, 1.57, 1.51), .036, "glow", "head")      # the lamp
    for i in range(7): t = i / 6; p = s.t("tail") * (1 - t) + s.t("tail2") * t; s.rod([p, p + C(0, -.06, .16 * (1 - t) + .05), p + C(0, -.16, .22 * (1 - t) + .06)], [.05, .035, .002], "root", "tail2" if t > .4 else "tail", 6, 4, .10)
    for q, sx in sides(s, "thigh"):
        g = s.t("forearm" + q); s.rod([s.h("forearm" + q), s.h("forearm" + q) + C(-sx * .05, -.16, .02), g + C(-sx * .05, -.20, .05)], [.050, .046, .004], "root", "forearm" + q, 6, 5, .12)


def long_back(P, W, names): P = np.asarray(P, float).copy(); y = P[:, 1]; P[:, 1] = np.where(y < .4, .4 + (y - .4) * 1.10, y); return P
_base = {k: v for k, v in ALL["rootbound_stalker"].items() if k not in ("veins", "make")}
ALL["slag_hound"] = {**_base, "make": slag, "h": 1.45, "veins": ("#ff6a1c", 5.5, -.12, lambda P, N: (P[:, 2] > .30) * (P[:, 1] < 1.25) * 1.), "glow": 3.4, "tris": 18000}
ALL["abyssal_stalker"] = {**_base, "make": eelhound, "h": 1.5, "warp": long_back, "glow": 3., "tris": 18000}
