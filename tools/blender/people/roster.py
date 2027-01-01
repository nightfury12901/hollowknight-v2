"""Who everyone is: body, face, hair, clothes and way of moving. cast.py builds them."""
from wardrobe import *
from mathutils import Vector as V3
CAST = {}
CA, AF, AS = "caucasian", "african", "asian"


# ================================================================================================ how townspeople move
def palm_hand(M, q, fingers, up):
    c, a, n, f = M.grips[q]; s = 1 if np.dot(np.cross(a, f), -np.asarray(n)) > 0 else -1; f_, p = V3(fingers).normalized(), V3(up); p = (p - f_ * f_.dot(p)).normalized(); return M.hold(q, f_.cross(p) * s, f_)


def folk(M, SP):
    """Idle, Talk, Walk, Work, Sweep, Read, Sit, with whatever they carry in the right place all the time."""
    M.load(["Idle_Loop", "Idle_Talking_Loop", "Idle_FoldArms_Loop", "Walk_Loop", "Walk_Formal_Loop", "Sitting_Idle_Loop", "Sword_Idle", "Interact", "Idle_No_Loop"]); k = M.k; hold = SP.get("hold"); idle = SP.get("idle", "Idle_Loop"); pose = SP.get("pose", [])
    LONG = hold in ("staff", "broom", "spear")
    def body(po, t, amt=1.0, still=True):
        if still: M.stand(po, wide=SP.get("wide", .095)); M.turn(po, "neck_01", (1, 0, 0), -4); M.turn(po, "head", (1, 0, 0), -7)
        for n, ax, d in pose: M.turn(po, n, ax, d * amt)
        return po
    def carry(po, t, bob=0., low=0.):
        lx, ly, lz = po["loc"]
        if hold in ("staff", "broom", "spear"): M.fist(po, "r"); M.grasp(po, "r", (-.31 * k + lx, (-.17 + bob) * k + ly, 1.06 * k + low), (.03, -.05 - bob * .5, 1), (.25, -1, .05))
        elif hold == "book": R = palm_hand(M, "l", (-.62, -.78, .05), (-.05, .42, 1)); M.reach(po, ("arm", "l"), M.palm("l", (.085 * k + lx, -.27 * k + ly, 1.06 * k + low), R), (1, .3, -1), R)
        elif hold == "jar": R = palm_hand(M, "l", (-.75, -.66, 0), (0, .25, 1)); M.reach(po, ("arm", "l"), M.palm("l", (.09 * k + lx, -.25 * k + ly, 1.00 * k + low), R), (1, .4, -1), R)
        elif hold: M.fist(po, "r")
        return po
    M.clip("Idle", [(0, idle, 0), (2.5, idle, 75)], lambda p, t: carry(body(p, t), t), step=3)
    M.clip("Talk", [(0, "Idle_Talking_Loop", 0), (2.9, "Idle_Talking_Loop", 87)], lambda p, t: carry(body(p, t, .6), t), step=2)
    wk = SP.get("walk", "Walk_Loop"); M.clip("Walk", [(0, wk, 0), (1.3333, wk, 40)], lambda p, t: carry(body(p, t, 1., False), t, .07 * math.sin(t / 1.3333 * TAU)), step=1)
    def work(p, t):
        if LONG:      # one hand stays on the staff, the other tends to things
            body(p, t, .5); a = math.sin(t / 1.4 * TAU); M.turn(p, "spine_01", (1, 0, 0), 10); M.turn(p, "head", (1, 0, 0), 14); carry(p, t); R = palm_hand(M, "l", (-.35, -.9, -.2), (-.6, 0, -1)); return M.reach(p, ("arm", "l"), M.palm("l", ((.10 + .05 * a) * k, -.42 * k, (1.04 + .05 * math.cos(t / 1.4 * TAU)) * k), R), (1, .4, -1), R)
        u = (t / 1.4) % 1; up = .5 - .5 * math.cos(TAU * min(1, u / .62)) if u < .62 else 0; up = up if u < .40 else max(0, 1 - (u - .40) / .12) if u < .52 else 0; body(p, t, .5)
        M.turn(p, "spine_01", (1, 0, 0), 13 - 7 * up); M.turn(p, "spine_03", (0, 0, 1), -6 * up); M.turn(p, "head", (1, 0, 0), 14); M.fist(p, "r"); M.grasp(p, "r", ((-.10 - .16 * up) * k, (-.50 + .20 * up) * k, (1.00 + .50 * up) * k), (-.12, -1 + .95 * up, .15 + 1.0 * up), (.1, -.3 - .7 * up, -1 + up)); R = palm_hand(M, "l", (-.7, -.7, -.12), (0, .1, -1)); M.reach(p, ("arm", "l"), M.palm("l", (.12 * k, -.47 * k, .98 * k), R), (1, .4, -1), R); return p
    M.clip("Work", [(0, "Idle_Loop", 0), (1.4, "Idle_Loop", 42)], work, loop=True, xf=.05)
    dn = SP.get("broom", 1.02) * k
    def sweep(p, t):
        a = math.sin(t / 2.2 * TAU); body(p, t, .5); M.turn(p, "spine_01", (1, 0, 0), 14); M.turn(p, "spine_02", (0, 0, 1), -9 * a); M.turn(p, "head", (1, 0, 0), 13)
        tip = np.array([(.10 + .34 * a) * k, -.78 * k, .03]); hd = np.array([-.10 * k, -.22 * k, 1.18 * k]); ax = hd - tip; ax /= np.linalg.norm(ax); at = tip + ax * dn; M.fist(p, "r"); M.fist(p, "l"); M.grasp(p, "r", at, ax, (.55, -.8, .2), (-.8, .4, -.7)); M.grasp(p, "l", at - ax * .36 * k, ax, (-.6, -.8, .1), (.8, .3, -.9)); return p
    M.clip("Sweep", [(0, "Idle_Loop", 0), (2.2, "Idle_Loop", 66)], sweep, step=2, loop=True, xf=.05)
    def read(p, t):
        body(p, t, .4); LONG and carry(p, t); M.turn(p, "neck_01", (1, 0, 0), 10); M.turn(p, "head", (1, 0, 0), 14); M.turn(p, "head", (0, 0, 1), 7 * math.sin(t / 4 * TAU)); R = palm_hand(M, "l", (-.70, -.70, .10), (0, .55, 1)); M.reach(p, ("arm", "l"), M.palm("l", (.05 * k, -.32 * k, 1.20 * k), R), (1, .2, -1), R)
        if LONG: return p
        pg = max(0, math.sin(t / 4 * TAU - 1)) ** 6; R = palm_hand(M, "r", (.70, -.65, .1), (0, -.3, -1)); M.reach(p, ("arm", "r"), M.palm("r", ((-.12 + .16 * pg) * k, -.34 * k, (1.21 + .03 * pg) * k), R), (-1, .2, -1), R); return p
    M.clip("Read", [(0, "Idle_Loop", 0), (2.5, "Idle_Loop", 75), (4., "Idle_Loop", 0)], read, step=3, loop=True, xf=.05)
    s0 = M.at("Sitting_Idle_Loop", 0); z = M.fk(s0)["pelvis"].translation.z; dz = .515 * SP["h"] / 1.85 - z; fz = [M.fk(s0)["foot_" + q].translation.copy() for q in "lr"]
    def sit(p, t):
        p["loc"] = p["loc"] + V3((0, 0, dz)); M.turn(p, "head", (0, 0, 1), 9 * math.sin(t / 3.33 * TAU))
        for q, f in zip("lr", fz): M.reach(p, ("leg", q), (f.x, f.y, M.rest["foot_" + q].translation.z), (0, -1, .15))
        if LONG: M.fist(p, "r"); M.grasp(p, "r", (-.34 * k + p["loc"].x, -.42 * k + p["loc"].y, .84 * k), (.02, .05, 1), (.3, -1, .05))
        elif hold in ("book", "jar"): carry(p, t, 0, -.32 * k)
        return p
    M.clip("Sit", [(0, "Sitting_Idle_Loop", 0), (1.65, "Sitting_Idle_Loop", 50), (3.33, "Sitting_Idle_Loop", 0)], sit, step=3, loop=True, xf=.03)


# ================================================================================================ things people carry
def book(W, cover, page="page", open_=True):
    c, a, n, f = W.grip["l"]; k = W.k; w = W.one("hand_l"); p = -n; dye("page", "#cfc3a2", "linen"); m = c + p * .022 * k; W.put("book_cover", box(m, a, f, p, .125 * k, .092 * k, .005 * k, w, .1), cover)
    for q in (-1, 1): W.put(f"pages{q}", box(m + a * q * .060 * k + p * .014 * k, a, f, p, .056 * k, .084 * k, .010 * k, w, .22), page)
    W.put("book_spine", tube([m - f * .092 * k - p * .004, m + f * .092 * k - p * .004], .011 * k, w, 8), cover)
def jar(W, mat, lid):
    c, a, n, f = W.grip["l"]; k = W.k; p = -n; W.put("jar", lathe(c + p * .004 * k, p, [(0, .02 * k), (.002, .045 * k), (.05 * k, .066 * k), (.10 * k, .062 * k), (.135 * k, .036 * k), (.150 * k, .042 * k), (.156 * k, .036 * k)], W.one("hand_l"), 18), mat); W.put("jar_lid", lathe(c + p * .150 * k, p, [(0, .040 * k), (.012 * k, .046 * k), (.022 * k, .036 * k), (.03 * k, .008)], W.one("hand_l"), 14), lid)
def hammer(W, head, wood):
    c, a, n, f = W.grip["r"]; k = W.k; w = W.one("hand_r"); W.put("hm", tube([c + a * x * k for x in np.linspace(-.10, .24, 6)], .013 * k, w, 8), wood); h = c + a * .235 * k; W.put("hh", box(h, f, a, n, .058 * k, .024 * k, .022 * k, w, .3), head); W.put("hh2", lathe(h + f * .05 * k, f, [(0, .02 * k), (.004, .030 * k), (.022 * k, .030 * k), (.026 * k, .02 * k)], w, 12), head)
def broom(W, wood, straw, tie):
    k = W.k; dn = 1.02 * k; c, a, n, f = W.shaft(wood, .42 * k, dn - .16 * k, .013, bend=.004); w = W.one("hand_r"); b0 = c - a * (dn - .20 * k); rng = W.rng
    for i in range(16): ang = TAU * i / 16; r = .012 + .010 * (i % 2); o = n * math.cos(ang) * r + f * math.sin(ang) * r * 2.4; W.put(f"straw{i}", tube([b0 + o * .5 * k, b0 - a * .06 * k + o * 1.4 * k, b0 - a * (.19 + rng.uniform(-.012, .012)) * k + o * (2.6 + rng.uniform(-.4, .4)) * k], [.007 * k, .0095 * k, .003 * k], w, 5, cap=False), straw)
    for j in range(2): W.put(f"broom_tie{j}", lathe(b0 - a * (.004 + .05 * j) * k, a, [(0, .020 * k), (.002, .030 * k + .010 * j * k), (.012 * k, .028 * k + .010 * j * k), (.014 * k, .02 * k)], w, 14, ref=f, warp=lambda q, i: .75 + .75 * abs(math.cos(q))), tie)
def staff(W, wood, up=.55, r=.0145, bend=.012): return W.shaft(wood, up * W.k, 1.03 * W.k, r, bend=bend)
def hook(W, steel, tie):           # the pruning hook of a root-warden
    c, a, n, f = W.grip["r"]; k = W.k; w = W.one("hand_r"); t = W.tip; P = [t - a * .06 * k, t + a * .05 * k, t + a * .14 * k + f * .03 * k, t + a * .19 * k + f * .10 * k, t + a * .17 * k + f * .18 * k, t + a * .09 * k + f * .215 * k]; W.put("hook", tube(P, np.array([.015, .017, .020, .019, .013, .002]) * k, w, 8, .28, up=n), steel); W.put("hook_spur", tube([t + a * .06 * k, t + a * .09 * k - f * .06 * k, t + a * .15 * k - f * .085 * k], np.array([.012, .010, .001]) * k, w, 7, .35, up=n), steel)
    for j in range(5): W.put(f"hook_tie{j}", lathe(t - a * (.10 - .018 * j) * k, a, [(0, .016 * k), (.002, .021 * k), (.012 * k, .021 * k), (.014 * k, .016 * k)], w, 10), tie)
def rope(W, mat, side=1):
    k = W.k; a = side * 1.35; o = np.array([math.sin(a), -math.cos(a), 0]); t = np.cross([0, 0, 1.], o); c = o * (W.hull(a, W.pz) + .055 * k) + np.array([0, 0, W.pz - .05 * k]); w = W.mix({"pelvis": .7, "thigh_l" if side > 0 else "thigh_r": .3})
    for j in range(4): q = np.linspace(0, TAU, 22); W.put(f"rope{j}", tube([c + o * (.010 * (j % 2) + .004 * math.sin(3 * x + j)) + (t * math.cos(x) * (.075 + .006 * j) + np.array([0, 0, 1.]) * math.sin(x) * (.105 + .006 * j)) * k + t * (j - 1.5) * .006 for x in q], .0085 * k, w, 6, cap=False), mat)
    W.put("rope_tie", tube([c + np.array([0, 0, .13 * k]) + o * .012, c + np.array([0, 0, .06 * k]) + o * .03], .02 * k, w, 8), mat)
def necklace(W, mat, r=.10, drop=.10, disc=.020, cell=None):
    k = W.k; q = np.linspace(-math.pi, math.pi, 40); K = W.tor.P; pts = []
    for x in q:
        fr = max(0, math.cos(x)); p = np.array([math.sin(x) * r * k, W.nc[1] - math.cos(x) * r * .9 * k, W.nz - .010 * k - drop * k * fr ** 2]); s = ((K - p) ** 2).sum(1); i = np.argmin(s); pts.append(K[i] + W.tor.N[i] * .014 * k if fr > .15 else p)
    pts = np.array(pts); pts[1:-1] = .5 * pts[1:-1] + .25 * (pts[:-2] + pts[2:]); W.put("chain", tube(pts, .0028 * k, W.one("spine_03"), 6, cap=False), mat); p = pts[20]; n = np.array([0, -1., .15]); n /= np.linalg.norm(n); x = np.array([1., 0, 0]); d = dome(p + n * .004 - np.array([0, 0, disc * k * .6]), x, np.cross(n, x), n, disc * k, .007 * k, W.one("spine_03"), 20, 4); W.put("medal", d, mat)
def leaves(W, mat, at, n=5, L=.06, bone="spine_03"):
    for i in range(n): a = W.rng.uniform(-1.2, 1.2); d = np.array([math.sin(a), -.35, math.cos(a)]); d /= np.linalg.norm(d); W.put(f"leaf{len(W.out)}", blade(np.asarray(at), d, np.cross(d, [0, 1., .2]), L * W.k * W.rng.uniform(.7, 1.2), .016 * W.k, .002, W.one(bone), .7, 0, 6, .2), mat)
def cap(W, mat, kind="soft", trim=None):
    k = W.k; c = W.hc; t = W.b.clip(np.where(W.b.head > .5, W.b.P[:, 2] - W.ez - (.045 - .0 * W.b.P[:, 1]) * k + .30 * (W.b.P[:, 1] - c[1]) * 0, -1)); t = t.smooth(40); g = t.push(.033 * k); h = np.clip((g.P[:, 2] - W.ez - .045 * k) / (.09 * k), 0, 1); q = g.P - c
    if kind == "soft": g.P = g.P + np.stack([q[:, 0] * .20 * h, q[:, 1] * .16 * h + .035 * k * h, -.014 * k * h * h + .012 * k * vnoise(q * 22, 4) * h], 1)
    elif kind == "round": g.P = g.P + np.stack([q[:, 0] * .10 * np.sin(h * 3), q[:, 1] * .10 * np.sin(h * 3), -.030 * k * h ** 3], 1)
    g = Shell(g.P, g.W, g.faces, g.B, g.X).smooth(3); W.put("cap", g.thick(.004 * k), mat, .4); r = g.clip(.024 * k - (g.P[:, 2] - W.ez - .045 * k)); W.put("cap_band", r.push(.005 * k).thick(.005 * k), trim or mat, .5)
def bun(W, c): return c
def hat(W, straw, band):
    k = W.k; c = W.hc + np.array([0, .01, .055]) * k; W.put("hat", lathe(c, (0, .06, 1), [(-.004, .10 * k), (-.022 * k, .225 * k), (-.018 * k, .23 * k), (.004 * k, .112 * k), (.055 * k, .104 * k), (.085 * k, .085 * k), (.095 * k, .02 * k)], W.one("head"), 32, warp=lambda a, i: 1 + (.03 * math.sin(a * 3) if i in (1, 2) else 0)), straw); W.put("hat_band", lathe(c + np.array([0, 0, .006 * k]), (0, .06, 1), [(0, .108 * k), (.001, .1155 * k), (.022 * k, .113 * k), (.023 * k, .105 * k)], W.one("head"), 32), band)
def dyes(**c):
    for n, (h, kd) in c.items(): dye(n, h, kd)


def add(name, **sp):
    CAST[name] = dict(move=folk, **sp)


# ================================================================================================ Vareth: roots, bark dye, resin, moss
def nera(W):
    k = W.k; dyes(shirt=("#8f8563", "linen"), jerkin=("#4a4a28", "leather"), bark=("#5a3d24", "wool"), sc=("#6d7a3c", "wool"), leg=("#3b3225", "wool"), bt=("#3c2616", "leather"), st=("#5e3b20", "leather"), wood=("#6a4a2c", "wood"), iron=("#6c6f70", "metal"), cord=("#a08a58", "linen"), leafy=("#5f7a30", "silk"))
    W.trousers("leg"); W.boots("bt", strap="st", buck="bronze", cuff="st", straps=3); W.sleeves("shirt", 1.72, 1.2, trim="st"); W.torso("jerkin", .013, .0, .05, folds=.6, trim="st"); W.skirt("tails", "jerkin", W.pz - .24 * k, a0=.55, a1=TAU - .55, flare=.075, folds=6, depth=.007, trim="st", orn=("root", .05, .95, -.1, .8)); W.belt("st", .024, buck="bronze"); W.belt("bt", .015, W.waist - .035 * k, .026, slant=-.03 * k, name="belt2")
    W.hands("skin_body", 1.68); W.vambrace("l", "bt", "st", 1.2, 1.86, "root"); W.vambrace("r", "bt", "st", 1.2, 1.86, "root"); W.scarf("sc", 1.10, .9, .17); W.cloak("bark", W.kz - .20 * k, .33, .16, tear=.05, trim="st", orn=("root", .2, .8, .30, .75)); W.hood_down("bark", 1.0); W.satchel("st", "bt", "bt", -1); staff(W, "wood", .62); hook(W, "iron", "cord"); leaves(W, "leafy", W.nc + np.array([-.10, -.13, -.05]) * k, 5)
add("nera", h=1.74, hold="staff", body=dict(sex="female", old=.12, race={CA: .55, AS: .2, AF: .25}, muscle=.25, weight=-.25), seed=11, chance=.25, face={"cheek/*-cheek-bones-incr": .6, "nose/nose-hump-incr": .3, "head/head-oval": 0.25, "eyebrows/eyebrows-angle-down": .2, "chin/chin-prominent-incr": .3}, skin=dict(base="young_caucasian_female", tint=(.80, .66, .55), red=.22), hair=("braid01",), haircol="#2b1b10", eyes="green", brows=6, dress=nera, pose=[("spine_03", (0, 0, 1), 5), ("head", (0, 0, 1), -6)])


def hollis(W):
    k = W.k; dyes(shirt=("#a8956c", "linen"), vest=("#5d4226", "wool"), leg=("#3d3428", "wool"), bt=("#33241a", "leather"), ap=("#6a4526", "leather"), st=("#3a2718", "leather"), iron=("#5f6163", "metal"), wood=("#7a5530", "wood"))
    W.trousers("leg", 1.2); W.boots("bt", W.az + .20 * k, strap="st", straps=1, loose=.4); W.sleeves("shirt", 1.12, 1.5, trim="shirt"); W.torso("shirt", .012, .01, .06); W.torso("vest", .020, -.015, .16, wide=.93, name="vest", trim="st", folds=.6); W.skirt("hem", "vest", W.pz - .13 * k, flare=.04, folds=7, trim="st"); W.belt("st", .030, buck="iron"); W.apron("ap", W.kz + .02 * k, .95, True, "st"); W.hands("skin_body", 1.02); hammer(W, "iron", "wood"); rope(W, "hemp", 1)
    for i, x in enumerate((-.05, -.02, .012)): o = np.array([x * k * 2.2, -W.hull(0, W.waist) - .050 * k, W.waist - .01 * k]); W.put(f"tool{i}", lathe(o, (0, .1, 1), [(-.08 * k, .003), (-.07 * k, .007 * k), (.02 * k, .008 * k), (.022 * k, .013 * k), (.09 * k, .012 * k), (.095 * k, .005)], W.one("pelvis"), 8), "iron" if i % 2 else "wood")
dye("hemp", "#a89160", "linen")
add("hollis", h=1.80, hold="hammer", body=dict(sex="male", old=.55, race={CA: 1}, muscle=.7, weight=.55), seed=5, chance=.3, face={"head/head-square": 0.35, "nose/nose-volume-incr": .5, "chin/chin-width-incr": .5, "head/head-fat-incr": .3}, skin=dict(base="middleage_caucasian_male", tint=(.95, .80, .70), red=.4, beard=.9, scalp=.35, age=.6), hair=(None, "shadow"), beard=dict(length=.055, n=620, taper=.3), haircol="#6b523a", eyes="brown", brows=4, dress=hollis)


def aune(W):
    k = W.k; dyes(shirt=("#b5a67c", "linen"), gown=("#53502f", "wool"), under=("#8a7c56", "linen"), ap=("#a08f64", "linen"), shawl=("#5b4030", "wool"), st=("#4a3018", "leather"), bt=("#33241a", "leather"), clay=("#8a5a38", "stone"))
    W.boots("bt", W.az + .10 * k, straps=0); W.skirt("under", "under", W.az + .03 * k, flare=.15, folds=11, depth=.012); W.sleeves("shirt", 1.55, 1.6, trim="shirt"); W.torso("gown", .014, .005, .05, folds=1.2, trim="st"); W.skirt("gown_skirt", "gown", W.az + .13 * k, flare=.17, folds=9, depth=.018, trim="st"); W.belt("st", .020); W.apron("ap", W.kz - .10 * k, .85, False); W.scarf("shawl", 1.55, .75, .16, drop=1.3, trim="ap"); W.hands("skin_body", 1.50); W.satchel("st", "bt", "bt", -1); jar(W, "clay", "ap")
    for i in range(5): a = -.2 - .16 * i; W.put(f"herb{i}", tube([np.array([math.sin(a), -math.cos(a), 0]) * (W.hull(a, W.waist) + .05 * k) + np.array([0, 0, W.waist - z * k]) for z in (.0, .05, .11)], np.array([.004, .013, .002]) * k, W.one("pelvis"), 6), "moss")
dye("moss", "#5f7038", "linen")
add("aune", h=1.60, hold="jar", body=dict(sex="female", old=1., race={CA: .8, AS: .2}, muscle=-.2, weight=.35), seed=21, chance=.4, face={"nose/nose-volume-incr": .3}, skin=dict(base="old_caucasian_female", tint=(.93, .82, .74), red=.35, age=1.), hair=("ponytail01",), haircol="#857d70", eyes="lightblue", brows=2, dress=aune, pose=[("spine_02", (1, 0, 0), 9), ("neck_01", (1, 0, 0), -5)], walk="Walk_Formal_Loop")


def sefa(W):
    k = W.k; dyes(shirt=("#6d6244", "linen"), coat=("#39452c", "wool"), leg=("#2f2a20", "wool"), bt=("#33241a", "leather"), st=("#5a3a20", "leather"), sc=("#7c3020", "wool"), iron=("#6a6e70", "metal"), wood=("#6a4c2e", "wood"), mail=("#4c4e50", "metal"))
    W.trousers("leg"); W.boots("bt", strap="st", buck="iron", cuff="st"); W.sleeves("shirt", 1.7, 1.1); W.torso("coat", .014, .0, .03, folds=.8, trim="st"); W.skirt("mail", "mail", W.pz - .15 * k, flare=.05, folds=8, depth=.006, tear=.02); W.skirt("skirts", "coat", W.kz + .06 * k, a0=.35, a1=TAU - .35, gap=.024, flare=.10, folds=7, trim="st"); W.cuirass("st", "iron", .014, .06, orn=None); W.belt("bt", .028, gap=.030, buck="iron"); W.hands("skin_body", 1.66); W.gloves("bt", 1.84, "st"); W.pauldron("r", "iron", "st", 1.0, 2, orn="root"); W.vambrace("r", "iron", "st"); W.greave("l", "iron", "st", None); W.greave("r", "iron", "st", None); W.scarf("sc", 1.05, .85, .16); W.shield("wood", "iron", "iron", .27, .36, "l", "root")
    staff(W, "wood", .95, .015, .004); c, a, n, f = W.grip["r"]; t = W.tip; w = W.one("hand_r"); W.put("spear", blade(t, a, f, .27 * k, .030 * k, .007 * k, w, .6), "iron"); W.put("spear_sock", lathe(t - a * .07 * k, a, [(0, .015 * k), (.004, .020 * k), (.08 * k, .016 * k), (.09 * k, .01 * k)], w, 12), "iron"); [W.put(f"wing{q}", blade(t + a * .005, a * .35 + f * q, a, .07 * k, .011 * k, .004 * k, w, .8), "iron") for q in (-1, 1)]
add("sefa", h=1.80, hold="spear", body=dict(sex="female", old=.2, race={AF: 1}, muscle=.65, weight=0), seed=31, chance=.3, face={"head/head-square": 0.20, "chin/chin-width-incr": .3, "cheek/*-cheek-bones-incr": .5}, skin=dict(base="middleage_african_female", tint=(.74, .80, .80), red=.0), hair=("afro01", lambda W, c: W.hc + (c - W.hc) * np.array([.90, .92, .88])), haircol="#1a130e", eyes="brown", brows=5, dress=sefa)


def dov(W):
    k = W.k; dyes(shirt=("#a59772", "linen"), coat=("#36505c", "wool"), vest=("#6d5a2c", "silk"), leg=("#4a4030", "wool"), bt=("#3a2718", "leather"), st=("#6a4526", "leather"), cp=("#6e4226", "wool"), roll=("#7a4a38", "wool"))
    W.trousers("leg", 1.1); W.boots("bt", strap="st", buck="bronze", straps=2); W.sleeves("coat", 1.86, 1.25, trim="st"); W.torso("vest", .013, .0, .08, folds=.5); W.torso("coat", .022, .012, .34, name="coat", trim="st"); W.skirt("skirts", "coat", W.kz + .02 * k, a0=.40, a1=TAU - .40, gap=.022, flare=.11, folds=6, trim="st"); W.belt("st", .024, gap=.026, buck="bronze"); W.sash("roll", -1, .30); W.scarf("cp", 1.0, .8, 0); W.hands("skin_body", 1.76); W.pack("st", "bt", "roll"); cap(W, "cp", "soft", "st"); W.satchel("bt", "st", "st", 1)
    for i in range(4): a = .55 + .18 * i; o = np.array([math.sin(a), -math.cos(a), 0]); W.put(f"purse{i}", lathe(o * (W.hull(a, W.waist) + .050 * k) + np.array([0, 0, W.waist - .005]), (0, 0, -1), [(0, .006), (.012 * k, .012 * k), (.04 * k, .022 * k), (.065 * k, .020 * k), (.075 * k, .006)], W.one("pelvis"), 10), "st" if i % 2 else "cp")
add("dov", h=1.72, body=dict(sex="male", old=.35, race={CA: .7, AS: .3}, muscle=-.1, weight=.35), seed=41, face={"head/head-round": 0.30, "mouth/mouth-angles-up": .4, "head/head-fat-incr": .3}, skin=dict(base="middleage_caucasian_male", tint=(.90, .76, .64), red=.3, beard=.55), hair=("cards", dict(length=.75, n=900, fringe=.2, volume=.6, seed=8)), haircol="#4a321e", eyes="brownlight", brows=3, dress=dov)


def ketter(W):
    k = W.k; dyes(shirt=("#7d6f52", "linen"), coat=("#4d3a28", "wool"), leg=("#3a3226", "wool"), bt=("#33241a", "leather"), st=("#5a3a20", "leather"), ck=("#463c30", "wool"), wood=("#5c4026", "wood"), sc=("#6b5b3a", "wool"))
    W.trousers("leg", 1.3); W.wraps("sc"); W.boots("bt", W.az + .10 * k, straps=0); W.sleeves("coat", 1.85, 1.5, trim="st"); W.torso("coat", .018, .01, .05, trim="st", folds=1.4); W.skirt("skirts", "coat", W.kz + .01 * k, a0=.22, a1=TAU - .22, flare=.11, folds=7, tear=.05, trim="st"); W.belt("st", .022, buck="bronze"); W.scarf("sc", 1.15, 1., .20); W.cloak("ck", W.kz - .22 * k, .34, .14, tear=.09); W.hood_down("ck", .95); W.hands("skin_body", 1.76); c, a, n, f = staff(W, "wood", .30, .0165, .03); W.put("knob", lathe(W.tip - a * .02, a, [(-.02 * k, .012), (0, .028 * k), (.025 * k, .034 * k), (.05 * k, .022 * k), (.058 * k, .006)], W.one("hand_r"), 12), "wood")
add("ketter", h=1.66, hold="staff", body=dict(sex="male", old=1., race={CA: 1}, muscle=-.5, weight=-.4), seed=51, face={"nose/nose-scale-vert-incr": .4, "nose/nose-hump-incr": .5, "ears/*-ear-scale-incr": .5, "head/head-triangular": 0.20}, skin=dict(base="old_caucasian_male", tint=(.95, .84, .77), red=.4, beard=.5, age=1., scalp=.3, beard_col=(.4, .38, .34)), hair=("long01",), beard=dict(length=.16, n=900, taper=.8), haircol="#8f897f", eyes="ice", brows=11, dress=ketter, pose=[("spine_02", (1, 0, 0), 14), ("neck_01", (1, 0, 0), -9)], walk="Walk_Formal_Loop")


def wren(W):
    k = W.k; dyes(shirt=("#a39a70", "linen"), jer=("#4c5c30", "leather"), leg=("#4a3c28", "leather"), bt=("#3a2718", "leather"), st=("#6a4526", "leather"), sc=("#b07a30", "wool"), band=("#c9bda0", "linen"))
    W.trousers("leg", .85); W.boots("bt", strap="st", buck="bronze", straps=3); W.sleeves("shirt", 1.15, 1.2, trim="shirt"); W.torso("jer", .012, -.01, .07, folds=.6, trim="st"); W.skirt("tails", "jer", W.pz - .13 * k, flare=.05, folds=6, trim="st", tear=.02); W.belt("st", .024, buck="bronze"); W.scarf("sc", 1.08, 1., .18); W.hands("skin_body", 1.05); W.vambrace("l", "st", "bt", 1.3, 1.88, None, True); W.vambrace("r", "band", "band", 1.45, 1.88, None, True); W.satchel("st", "bt", "bt", -1); rope(W, "hemp", 1)
    t = W.b.clip(np.where(W.b.leg["r"] > .5, .055 * k - np.abs(W.b.P[:, 2] - W.kz - .02), -1)); W.put("splint", t.taut(W.ref(t), .018 * k, 4, 6).thick(.004), "band", .4)
add("wren", h=1.68, body=dict(sex="female", old=0., race={CA: 1}, muscle=.2, weight=-.45), seed=61, face={"nose/nose-point-up": .3, "head/head-triangular": 0.20, "eyes/*-eye-scale-incr": .3}, skin=dict(base="young_caucasian_female", tint=(1., .86, .76), red=.5), hair=("bob02",), haircol="#8a4520", eyes="bluegreen", brows=7, dress=wren, pose=[("pelvis", (0, 1, 0), 2)])


def ama(W):
    k = W.k; dyes(shirt=("#b09a68", "linen"), tun=("#86632a", "wool"), leg=("#46392a", "wool"), bt=("#3a2718", "leather"), st=("#5a3a20", "leather"), ck=("#5c3a22", "wool"), wick=("#8a6a3a", "wood"))
    W.trousers("leg", 1.1); W.wraps("shirt"); W.boots("bt", W.az + .09 * k, straps=0); W.sleeves("shirt", 1.6, 1.4, trim="st"); W.torso("tun", .013, .0, .05, trim="st", folds=1.2); W.skirt("skirt", "tun", W.kz + .08 * k, flare=.10, folds=8, trim="st"); W.belt("st", .022); W.scarf("ck", 1.45, .8, 0, drop=1.2, trim="st"); W.hands("skin_body", 1.54); W.pack("wick", "st", "moss"); leaves(W, "moss", W.nc + np.array([.05, .17, .06]) * k, 6, .09); W.satchel("st", "bt", "bt", 1)
add("ama", h=1.52, body=dict(sex="female", old=0., race={AF: .5, CA: .5}, muscle=0, weight=.15), seed=71, face={"head/head-round": 0.30}, skin=dict(base="young_african_female", tint=(1.05, .98, .92), red=.12), hair=("bob02",), haircol="#1c130d", eyes="brown", brows=8, dress=ama)


def tobin(W):
    k = W.k; dyes(shirt=("#6e6448", "linen"), coat=("#3f3d31", "wool"), leg=("#332e24", "wool"), bt=("#2c2018", "leather"), st=("#4a3420", "leather"), ck=("#343b36", "wool"), wood=("#5c4a34", "wood"), iron=("#5a5a58", "metal"))
    W.trousers("leg", 1.2); W.boots("bt", strap="st", straps=2, loose=.5); W.sleeves("coat", 1.86, 1.4, trim="st"); W.torso("coat", .017, .0, .05, folds=1.3, trim="st"); W.skirt("skirts", "coat", W.kz + .05 * k, a0=.28, a1=TAU - .28, flare=.10, folds=6, tear=.07, trim="st"); W.belt("st", .026, buck="iron"); W.hood("ck", .026, .035, "ck", (.082, .125), .06); W.scarf("ck", 1.5, .6, 0, drop=1.5); W.cloak("ck", W.kz - .12 * k, .34, .12, tear=.10); W.hands("skin_body", 1.76); W.gloves("st", 1.90, None); staff(W, "wood", .70, .015, .008); c, a, n, f = W.grip["r"]; t = W.tip; w = W.one("hand_r"); W.put("boathook", tube([t - a * .05 * k, t + a * .10 * k, t + a * .15 * k + f * .05 * k, t + a * .09 * k + f * .10 * k], np.array([.017, .013, .012, .002]) * k, w, 8), "iron"); W.pack("st", "bt", "ck"); rope(W, "hemp", 1)
add("tobin", h=1.78, hold="staff", body=dict(sex="male", old=.4, race={CA: .8, AF: .2}, muscle=.2, weight=-.5), seed=81, face={"cheek/*-cheek-volume-decr": .7, "head/head-rectangular": 0.25, "mouth/mouth-angles-down": .4}, skin=dict(base="middleage_caucasian_male", tint=(.82, .68, .58), red=.2, beard=1.1, age=.5), hair=("cards", dict(length=.9, n=700, seed=14)), beard=dict(length=.045, n=520), haircol="#3a2a1c", eyes="grey", brows=10, dress=tobin, pose=[("spine_02", (1, 0, 0), 7)])


# ================================================================================================ Sanctuary
def joric(W):
    k = W.k; dyes(shirt=("#7f7152", "linen"), coat=("#43302a", "wool"), vest=("#2f2523", "leather"), leg=("#2e2824", "wool"), bt=("#2a1d15", "leather"), st=("#6a4526", "leather"), ck=("#541a1a", "wool"), iron=("#55575a", "metal"))
    W.trousers("leg"); W.boots("bt", strap="st", buck="bronze", cuff="st", straps=3); W.sleeves("coat", 1.86, 1.2, trim="st"); W.torso("vest", .013, .0, .05, folds=.4); W.torso("coat", .021, .012, .30, name="coat", trim="st"); W.skirt("skirts", "coat", W.kz - .06 * k, a0=.36, a1=TAU - .36, gap=.022, flare=.11, folds=6, trim="st", orn=("corner", -.6, 1., 0, .4)); W.belt("st", .028, gap=.027, buck="bronze"); W.belt("bt", .016, W.waist - .04 * k, .032, slant=.03 * k, name="belt2"); W.pauldron("l", "blacksteel", "bronze", .92, 2); W.scarf("ck", 1.10, .9, .20); W.cloak("ck", W.kz - .24 * k, .33, .15, tear=.05, trim=None, orn=("crest", .22, .78, .38, .82)); W.hands("skin_body", 1.76); W.satchel("st", "bt", "bt", -1); necklace(W, "bronze", .10, .13, .018)
    rng = W.rng
    for i in range(5): a = .75 + .05 * i; o = np.array([math.sin(a), -math.cos(a), 0]); p = o * (W.hull(a, W.waist) + .055 * k) + np.array([0, 0, W.waist - .06 * k]); L = rng.uniform(.05, .09) * k; w = W.mix({"pelvis": .8, "thigh_l": .2}); t = np.cross([0, 0, 1.], o); W.put(f"key{i}", tube([p, p - np.array([0, 0, L])], .003 * k, w, 6), "bronze" if i % 2 else "iron"); W.put(f"keyb{i}", box(p - np.array([0, 0, L * .9]) + t * .006 * k, t, np.array([0, 0, 1.]), o, .007 * k, .006 * k, .002 * k, w, .1), "bronze" if i % 2 else "iron")
    q = np.linspace(0, TAU, 18); a = .85; o = np.array([math.sin(a), -math.cos(a), 0]); t = np.cross([0, 0, 1.], o); c = o * (W.hull(a, W.waist) + .055 * k) + np.array([0, 0, W.waist - .045 * k]); W.put("keyring", tube([c + (t * math.cos(x) + np.array([0, 0, 1.]) * math.sin(x)) * .024 * k for x in q], .003 * k, W.one("pelvis"), 6, cap=False), "iron")
add("joric", h=1.77, body=dict(sex="male", old=.75, race={CA: 1}, muscle=.45, weight=.2), seed=91, chance=.3, face={"head/head-rectangular": 0.30, "chin/chin-bones-incr": .5, "nose/nose-hump-incr": .4, "eyebrows/eyebrows-trans-down": .5}, skin=dict(base="old_caucasian_male", tint=(.88, .74, .65), red=.3, beard=.9, beard_col=(.24, .22, .20), age=.8, scars=True), hair=("cards", dict(length=.62, n=1000, fringe=.1, volume=.55, seed=17)), haircol="#6b655c", eyes="grey", brows=12, dress=joric, idle="Idle_Loop")


# ================================================================================================ Aetherion: limestone, blue wool, brass, lenses
def goggles(W, brass, glass, strap, up=.058):
    k = W.k; z = W.ez + up * k; c = W.hc; g = W.b.clip(np.where(W.b.head > .5, .010 * k - np.abs(W.b.P[:, 2] - z), -1)); W.put("gstrap", g.push(.020 * k).thick(.004 * k), strap, .5); y = c[1] - W.hr[1] * .96
    for q in (-1, 1): p = np.array([q * .034 * k, y, z]); d = np.array([q * .12, -1, .16]); W.put(f"lens{q}", lathe(p, d, [(-.012 * k, .018 * k), (-.010 * k, .027 * k), (.012 * k, .027 * k), (.016 * k, .022 * k)], W.one("head"), 18), brass); W.put(f"glass{q}", lathe(p, d, [(.010 * k, .018 * k), (.0165 * k, .021 * k), (.022 * k, .012 * k), (.024 * k, .002)], W.one("head"), 16), glass)
def orin(W):
    k = W.k; dyes(shirt=("#c4b68e", "linen"), coat=("#26375c", "wool"), leg=("#463e34", "wool"), bt=("#33241a", "leather"), st=("#7a5028", "leather"), sc=("#a85a30", "wool"), brass=("#b08a40", "metal"), glass=("#7fb4c8", "silk"), gl=("#1c1a20", "leather"))
    surfaces.SURF["glass"].update(r=.10); W.trousers("leg"); W.boots("bt", strap="st", buck="brass", straps=2); W.sleeves("coat", 1.55, 1.2, trim="st"); W.torso("shirt", .011, .01, .05, folds=.8); W.torso("coat", .020, .0, .30, name="coat", trim="st"); W.skirt("skirts", "coat", W.kz + .04 * k, a0=.34, a1=TAU - .34, gap=.020, flare=.11, folds=6, trim="st"); W.belt("st", .030, gap=.026, buck="brass"); W.scarf("sc", 1.0, 1.05, .20); W.hands("skin_body", 1.50); W.gloves("gl", 1.72, "st"); W.satchel("st", "bt", "bt", -1)
    sm = W.tor.smooth(4).push(.018 * k)
    for q in (-1, 1): a0, a1 = np.array([q * .085 * k, 0, W.shz + .05 * k]), np.array([-q * .07 * k, 0, W.waist]); d = a1 - a0; nn = np.array([d[2], 0, -d[0]]); nn /= np.linalg.norm(nn); g = sm.clip(np.minimum(.013 * k - np.abs((sm.P - a0) @ nn), W.nz - .05 * k - sm.P[:, 2])); W.put(f"har{q}", g.push(.004 * k * (1 if q > 0 else 2)).thick(.005 * k), "st", .5)
    x = np.array([1., 0, 0])
    for i, (px, pz, r) in enumerate(((.055, .10, .026), (-.060, .13, .022), (.0, .19, .030), (.07, .23, .018), (-.075, .05, .018))):
        p, n, w = W.near(sm, np.array([px * k, -.4, W.waist + pz * k])); W.put(f"hl{i}", lathe(p + n * .004 * k, n, [(-.004, r * .8 * k), (0, r * k), (.018 * k, r * k), (.022 * k, r * .8 * k)], w, 18), "brass"); W.put(f"hg{i}", dome(p + n * .020 * k, np.cross(n, [0, 0, 1.]), np.array([0, 0, 1.]) - n * n[2], n, r * .82 * k, .008 * k, w, 14, 3), "glass")
    goggles(W, "brass", "glass", "st")
add("orin", h=1.75, body=dict(sex="male", old=.15, race={AS: .4, CA: .4, AF: .2}, muscle=-.35, weight=-.45), seed=101, face={"nose/nose-scale-vert-incr": .3, "head/head-oval": 0.30, "eyes/*-eye-scale-incr": .3, "ears/*-ear-wing-incr": .3}, skin=dict(base="young_caucasian_male", tint=(.80, .66, .54), red=.2, beard=.45), hair=("cards", dict(length=1.15, n=1500, seed=23, curl=1.8, volume=1.25)), haircol="#221812", eyes="brownlight", brows=9, dress=orin, pose=[("spine_02", (1, 0, 0), 5)])


def halden(W):
    k = W.k; dyes(robe=("#c9bd9c", "silk"), over=("#22325a", "wool"), trim=("#a8823c", "silk"), brass=("#b08a40", "metal"), glass=("#8fc4d8", "silk"), wood=("#4a3624", "wood"), bt=("#3a2c22", "leather")); surfaces.SURF["glass"].update(r=.1)
    W.boots("bt", W.az + .08 * k, straps=0); W.sleeves("robe", 1.92, 1.0, .05); W.torso("robe", .012, .02, .0, folds=.6, trim="trim"); W.skirt("robe_s", "robe", W.az + .01 * k, flare=.15, folds=11, depth=.016, trim="trim"); W.torso("over", .022, .005, .34, name="over", trim="trim", wide=1.12); W.sleeves("over", 1.35, 1.6, .13, trim="trim", tag="o"); W.skirt("over_s", "over", W.az + .10 * k, a0=.42, a1=TAU - .42, gap=.026, flare=.18, folds=9, depth=.018, trim="trim", orn=("star", -.9, 1.1, -.05, .6)); W.belt("trim", .026, gap=.030, buck="brass"); W.sash("trim", 1, .46); W.scarf("over", 1.35, .6, 0, trim="trim"); W.hands("skin_body", 1.80); necklace(W, "brass", .115, .17, .032)
    c, a, n, f = staff(W, "wood", .62, .0155, .0); t = W.tip; w = W.one("hand_r"); q = np.linspace(0, TAU, 30); m = t + a * .115 * k
    W.put("sr", tube([m + (a * math.cos(x) + f * math.sin(x)) * .105 * k for x in q], .008 * k, w, 8, cap=False), "brass"); W.put("sr2", tube([m + (a * math.cos(x) + n * math.sin(x)) * .080 * k for x in q], .005 * k, w, 6, cap=False), "brass"); W.put("sl", lathe(m, n, [(-.018 * k, .003), (-.010 * k, .034 * k), (0, .046 * k), (.010 * k, .034 * k), (.018 * k, .003)], w, 20), "glass"); W.put("ss", lathe(t - a * .05 * k, a, [(0, .016 * k), (.005, .024 * k), (.03 * k, .018 * k), (.06 * k, .026 * k), (.066 * k, .01)], w, 14), "brass")
add("halden", h=1.82, hold="staff", body=dict(sex="male", old=1., race={CA: 1}, muscle=-.4, weight=-.2), seed=111, face={"nose/nose-scale-vert-incr": .5, "head/head-oval": 0.35, "forehead/forehead-scale-vert-incr": .5}, skin=dict(base="old_caucasian_male", tint=(.98, .88, .81), red=.3, beard=.4, beard_col=(.5, .48, .44), age=1., scalp=.10), hair=(None, "shadow"), beard=dict(length=.21, n=1100, taper=.9), haircol="#a19c92", eyes="deepblue", brows=11, dress=halden, walk="Walk_Formal_Loop", pose=[("spine_02", (1, 0, 0), 5)])


def ione(W):
    k = W.k; dyes(robe=("#cbbd98", "silk"), over=("#2c4270", "silk"), trim=("#b08a44", "silk"), brass=("#b08a40", "metal"), bt=("#3a2c22", "leather"), cover=("#5a2620", "leather"))
    W.boots("bt", W.az + .06 * k, straps=0); W.sleeves("robe", 1.90, .7, .02); W.torso("robe", .011, .03, .0, folds=.5); W.skirt("robe_s", "robe", W.az + .01 * k, flare=.17, folds=12, depth=.016, trim="trim"); W.torso("over", .019, .0, .26, name="over", trim="trim", wide=1.1); W.sleeves("over", 1.72, 1.2, .16, trim="trim", tag="o"); W.skirt("over_s", "over", W.az + .06 * k, a0=.30, a1=TAU - .30, gap=.022, flare=.19, folds=10, depth=.018, trim="trim", orn=("star", -.4, 1.4, -.05, .7)); W.belt("trim", .036, W.waist + .03 * k, gap=.026, buck="brass"); W.sash("trim", -1, .5); W.hands("skin_body", 1.80); necklace(W, "brass", .10, .12, .024); book(W, "cover")
add("ione", h=1.71, hold="book", body=dict(sex="female", old=.35, race={AF: 1}, muscle=-.1, weight=-.15), seed=121, face={"head/head-oval": 0.30, "chin/chin-triangle": .3, "forehead/forehead-scale-vert-incr": .3}, skin=dict(base="young_african_female", tint=(.66, .68, .66), red=.0), hair=("ponytail01",), haircol="#15100c", eyes="brown", brows=6, dress=ione, neck_low=.10)


def perrin(W):
    k = W.k; dyes(shirt=("#d0c4a2", "linen"), gown=("#5f7f78", "wool"), ap=("#8c7850", "linen"), trim=("#a88a50", "linen"), bt=("#3a2c22", "leather"), st=("#6a4526", "leather"), clay=("#9a6a44", "stone"), straw=("#c4a860", "linen"), sh=("#c9bb94", "wool"))
    W.boots("bt", W.az + .09 * k, straps=0); W.sleeves("shirt", 1.45, 1.8, trim="trim"); W.torso("gown", .013, .0, .06, folds=1.1, trim="trim"); W.skirt("under", "shirt", W.az + .02 * k, flare=.14, folds=11); W.skirt("gown_s", "gown", W.az + .11 * k, flare=.17, folds=9, depth=.018, trim="trim"); W.belt("st", .020); W.apron("ap", W.kz - .12 * k, .95, True, "st"); W.scarf("sh", 1.30, .7, .0); W.hands("skin_body", 1.40); jar(W, "clay", "moss"); hat(W, "straw", "gown"); leaves(W, "moss", W.hc + np.array([.10, -.04, .08]) * k, 4, .05, "head")
add("perrin", h=1.64, hold="jar", body=dict(sex="female", old=.85, race={CA: .7, AS: .3}, muscle=-.1, weight=.3), seed=131, face={"head/head-round": 0.25, "mouth/mouth-angles-up": .4}, skin=dict(base="old_asian_female", tint=(1., .90, .82), red=.35, age=.9), hair=("bob01",), haircol="#7d766b", eyes="green", brows=2, dress=perrin, pose=[("spine_02", (1, 0, 0), 6)])


def cass(W):
    k = W.k; dyes(shirt=("#b8a67c", "linen"), jer=("#9a5a2c", "leather"), leg=("#34405a", "wool"), bt=("#33241a", "leather"), st=("#4a3018", "leather"), gl=("#3a2a1e", "leather"), iron=("#6c6f70", "metal"), brass=("#b08a40", "metal"))
    W.trousers("leg", 1.3); W.boots("bt", strap="st", buck="brass", cuff="st", straps=3); W.sleeves("shirt", 1.02, 1.0, trim="shirt"); W.torso("shirt", .010, .0, .06); W.torso("jer", .018, -.01, .12, name="jer", trim="st", wide=.94, folds=.5); W.skirt("tails", "jer", W.pz - .12 * k, gap=.018, flare=.04, folds=5, trim="st"); W.belt("st", .036, gap=.026, buck="iron"); W.hands("skin_body", .95); W.gloves("gl", 1.70, "st"); W.vambrace("l", "jer", "st", 1.3, 1.72, None, True); rope(W, "hemp", -1); W.satchel("st", "bt", "bt", 1)
    sm = W.tor.smooth(3).push(.016 * k)
    for q in (-1, 1): g = sm.clip(np.minimum(.014 * k - np.abs(sm.P[:, 0] - q * .070 * k), np.hypot(sm.P[:, 0], sm.P[:, 1] - W.ny) - .066 * k)); W.put(f"rig{q}", g.thick(.006 * k), "st", .5)
    g = sm.clip(.014 * k - np.abs(sm.P[:, 2] - W.shz + .11 * k)); W.put("righ", g.push(.003).thick(.006 * k), "st", .5); m_ = np.where(np.abs(sm.P[:, 0]) < .012, sm.P[:, 1] + 9 * np.abs(sm.P[:, 2] - W.shz + .11 * k), 9); i_ = np.argmin(m_); p, n, w = sm.P[i_] * [0, 1, 1], np.array([0, -1., 0]), sm.W[i_]; q = np.linspace(0, TAU, 22); t = np.array([1., 0, 0]); u = np.cross(n, t); W.put("ring", tube([p + n * .016 * k + (t * math.cos(x) + u * math.sin(x)) * .030 * k for x in q], .0055 * k, w, 8, cap=False), "iron")
    for i in range(2): a = 1.1 + .25 * i; o = np.array([math.sin(a), -math.cos(a), 0]); t = np.cross([0, 0, 1.], o); c = o * (W.hull(a, W.waist) + .055 * k) + np.array([0, 0, W.waist - .06 * k]); W.put(f"karab{i}", tube([c + (t * math.cos(x) * .022 + np.array([0, 0, 1.]) * math.sin(x) * .042) * k for x in q], .0055 * k, W.one("pelvis"), 7, cap=False), "iron")
add("cass", h=1.80, body=dict(sex="female", old=.3, race={CA: .4, AF: .3, AS: .3}, muscle=.75, weight=.1), seed=141, face={"head/head-square": 0.25, "nose/nose-width2-incr": .3, "chin/chin-width-incr": .3}, skin=dict(base="middleage_caucasian_female", tint=(.72, .56, .45), red=.3), hair=("short02",), haircol="#33200f", eyes="brownlight", brows=4, dress=cass, idle="Idle_FoldArms_Loop")


# ================================================================================================ the people nobody names: patterns cut from one book, no two alike
def worker(top, legs, vest=None, apron=None, tool=None, cap_=None, loose=1.1):
    def f(W):
        k = W.k; dyes(shirt=(top, "linen"), leg=(legs, "wool"), bt=("#33241a", "leather"), st=("#5a3a20", "leather"), iron=("#5f6163", "metal"), wood=("#6a4a2c", "wood"), **({"vest": vest} if vest else {}), **({"ap": apron} if apron else {}), **({"hat": cap_[1:]} if cap_ else {}))
        W.trousers("leg", loose); W.boots("bt", W.az + (.20 if W.seed % 2 else .10) * k, strap="st", straps=1, loose=.4); (W.seed % 2 == 0) and W.wraps("hemp"); W.sleeves("shirt", 1.12 if W.seed % 3 else 1.7, 1.4, trim="shirt"); W.torso("shirt", .012, .01, .07)
        if vest: W.torso("vest", .020, -.015, .10 + .02 * (W.seed % 4), wide=.93, name="vest", trim="st", folds=.6); W.skirt("hem", "vest", W.pz - (.10 + .02 * (W.seed % 5)) * k, flare=.05, folds=6, trim="st")
        else: W.skirt("hem", "shirt", W.pz - .14 * k, flare=.05, folds=8)
        W.belt("st", .024, buck="iron"); W.hands("skin_body", 1.02 if W.seed % 3 else 1.64)
        if apron: W.apron("ap", W.kz + .02 * k, .8, W.seed % 2 == 1, "st")
        if cap_: hat(W, "straw", "st") if cap_[0] == "straw" else cap(W, "hat", cap_[0], "st")
        if tool == "hammer": hammer(W, "iron", "wood")
        elif tool == "broom": broom(W, "wood", "straw", "hemp")
        elif tool == "staff": staff(W, "wood", .45, .015, .015)
        elif tool == "rope": rope(W, "hemp", 1)
        elif tool == "pack": W.pack("wood", "st", "hemp")
    return f
dye("straw", "#a88f50", "linen")
def gown(main, under, shawl=None, apron=None, prop=None, hood=False, cap_=None):
    def f(W):
        k = W.k; dyes(shirt=(under, "linen"), gown=(main, "wool"), bt=("#33241a", "leather"), st=("#5a3a20", "leather"), clay=("#8a5a38", "stone"), wood=("#6a4a2c", "wood"), **({"shawl": (shawl, "wool")} if shawl else {}), **({"ap": (apron, "linen")} if apron else {}), **({"hat": cap_[1:]} if cap_ else {}))
        W.boots("bt", W.az + .10 * k, straps=0); W.sleeves("shirt", 1.3 + .1 * (W.seed % 4), 1.5, trim="shirt"); W.torso("gown", .013, .0, .06 + .02 * (W.seed % 3), folds=1.1, trim="st"); W.skirt("under", "shirt", W.az + .02 * k, flare=.12, folds=10); W.skirt("gown_s", "gown", W.az + (.08 + .03 * (W.seed % 3)) * k, flare=.15, folds=8 + W.seed % 3, depth=.017, trim="st"); W.belt("st", .020); W.hands("skin_body", 1.25 + .1 * (W.seed % 4))
        if apron: W.apron("ap", W.kz - .06 * k, .85, W.seed % 2 == 0, "st")
        if hood: W.cloak("shawl", W.kz, .32, .14, tear=.03); W.hood_down("shawl", .95)
        if shawl: W.scarf("shawl", 1.1 + .1 * (W.seed % 4), .8, .14 * (W.seed % 2), drop=1.2)
        if cap_: hat(W, "straw", "st") if cap_[0] == "straw" else cap(W, "hat", cap_[0], "st")
        if prop == "jar": jar(W, "clay", "hemp")
        elif prop == "broom": broom(W, "wood", "straw", "hemp")
        elif prop == "satchel": W.satchel("st", "bt", "bt", -1)
        elif prop == "pack": W.pack("wood", "st", "shawl" if shawl else "hemp")
    return f
def scholar(robe, over, trim, hold=None, prop=None, cap_=None):
    def f(W):
        k = W.k; dyes(robe=(robe, "silk"), over=(over, "wool"), trim=(trim, "silk"), bt=("#3a2c22", "leather"), brass=("#b08a40", "metal"), cover=("#5a2620", "leather"), wood=("#4a3624", "wood"), **({"hat": cap_[1:]} if cap_ else {}))
        W.boots("bt", W.az + .08 * k, straps=0); W.sleeves("robe", 1.90, .9, .03); W.torso("robe", .012, .02, .0, folds=.6); W.skirt("robe_s", "robe", W.az + .015 * k, flare=.14, folds=11, depth=.014, trim="trim"); W.torso("over", .021, .0, .30, name="over", trim="trim", wide=1.1); W.sleeves("over", 1.3 + .1 * (W.seed % 4), 1.3, .12, trim="trim", tag="o"); W.skirt("over_s", "over", W.az + (.08 + .06 * (W.seed % 4)) * k, a0=.36, a1=TAU - .36, gap=.024, flare=.17, folds=9, depth=.016, trim="trim"); W.belt("trim", .028, gap=.029, buck="brass"); W.sash("trim", 1 if W.seed % 2 else -1, .4); W.hands("skin_body", 1.80); W.seed % 2 and necklace(W, "brass", .105, .13, .022)
        if W.seed % 3 == 0: W.scarf("over", 1.3, .6, 0, trim="trim")
        if cap_: cap(W, "hat", cap_[0], "trim")
        if prop == "book": book(W, "cover")
        elif prop == "broom": broom(W, "wood", "straw", "brass")
        elif prop == "satchel": W.satchel("bt", "bt", "cover", -1)
    return f
def folkset(name, seeds, **kw):
    """name, name_b, name_c ...: the same trade, different people."""
    for i, sp in enumerate(seeds): d = {**kw, **sp}; add(name + ("" if i == 0 else "_" + "bcdefg"[i - 1]), seed=200 + sum(map(ord, name)) + 37 * i, detail=.75, **d)


MC, FC, MA, FA, YF, YM, OF, OM = "middleage_caucasian_male", "middleage_caucasian_female", "middleage_african_male", "middleage_african_female", "young_caucasian_female", "young_caucasian_male", "old_caucasian_female", "old_caucasian_male"
SKN = lambda b, t, **k: dict(base=b, tint=t, **k)
crop = lambda seed, **k: ("cards", {**dict(length=.6, n=700, seed=seed), **k})
folkset("vh_wood", [
    dict(h=1.82, hold="hammer", body=dict(sex="male", old=.35, race={CA: 1}, muscle=.7, weight=.2), skin=SKN(MC, (.86, .70, .58), red=.35, beard=1.), hair=crop(31), beard=dict(length=.05, n=520), haircol="#4a2c16", dress=worker("#94835c", "#352e24", ("#5e3826", "leather"), ("#4a3020", "leather"), "hammer")),
    dict(h=1.74, hold="hammer", body=dict(sex="male", old=.7, race={CA: 1}, muscle=.3, weight=.6), skin=SKN(OM, (.90, .76, .66), red=.4, beard=.8, age=.8), hair=(None, "shadow"), haircol="#6b655c", dress=worker("#7f8468", "#3a3428", ("#3d4a30", "wool"), None, "hammer", ("soft", "#5a4a30", "wool"))),
    dict(h=1.79, hold="staff", body=dict(sex="female", old=.3, race={AF: .6, CA: .4}, muscle=.5, weight=.1), skin=SKN(FA, (.92, .92, .90)), hair=("short03",), haircol="#1c130d", dress=worker("#a08a5c", "#2f2f2a", ("#5a4a22", "leather"), None, "staff"))], eyes="brown")
folkset("vh_weaver", [
    dict(h=1.66, body=dict(sex="female", old=.25, race={CA: 1}, muscle=-.1, weight=.15), skin=SKN(FC, (.92, .78, .68), red=.35), hair=("braid01",), haircol="#6a4424", dress=gown("#46606c", "#b0a078", None, "#a08e64")),
    dict(h=1.59, body=dict(sex="female", old=.85, race={CA: .8, AS: .2}, muscle=-.3, weight=.4), skin=SKN(OF, (.92, .82, .74), red=.35, age=.9), hair=("ponytail01",), haircol="#736c60", dress=gown("#6a4a3a", "#a89870", "#4c5a34", None, "satchel")),
    dict(h=1.70, hold="jar", body=dict(sex="female", old=.05, race={AS: .7, CA: .3}, muscle=-.1, weight=-.2), skin=SKN("young_asian_female", (.90, .80, .70), red=.2), hair=("ponytail01",), haircol="#1a120e", dress=gown("#7a6a2c", "#b5a67c", "#7a3a28", None, "jar"))], eyes="brownlight")
folkset("vh_sweep", [
    dict(h=1.70, hold="broom", body=dict(sex="male", old=.7, race={AF: .7, CA: .3}, muscle=-.2, weight=-.3), skin=SKN(MA, (.92, .92, .90), beard=.6, age=.7), hair=(None, "shadow"), haircol="#3c3834", dress=worker("#8a7a50", "#453a2a", ("#5a5034", "wool"), None, "broom", ("soft", "#46543a", "wool"))),
    dict(h=1.62, hold="broom", body=dict(sex="female", old=.6, race={CA: 1}, muscle=0, weight=.4), skin=SKN(FC, (.92, .78, .68), red=.4, age=.5), hair=("bob02",), haircol="#5a3a20", dress=gown("#5e5836", "#a89868", None, "#8c7a50", "broom", False, ("straw", "#5a4a30", "wool")))], eyes="brown")
folkset("vh_child", [
    dict(h=1.22, body=dict(sex="male", old=0., race={CA: 1}, child=1.), chance=.12, skin=SKN(YM, (1., .84, .72), red=.45), hair=("short04",), haircol="#5a3618", dress=worker("#a08c5c", "#4a3c2a", ("#6e4426", "wool"))),
    dict(h=1.14, body=dict(sex="female", old=0., race={AF: .5, CA: .5}, child=1.), chance=.12, skin=SKN("young_african_female", (1.05, .98, .92), red=.2), hair=("ponytail01",), haircol="#1c130d", dress=gown("#7a5a24", "#a89868", "#566a34"))], eyes="brown", brows=7)
folkset("ae_scholar", [
    dict(h=1.76, hold="book", body=dict(sex="male", old=.2, race={CA: 1}, muscle=-.3, weight=-.1), skin=SKN(YM, (.95, .82, .72), red=.25, beard=.3), hair=("long01",), haircol="#6a5230", dress=scholar("#c8bc9a", "#5a6684", "#a07c3a", prop="book")),
    dict(h=1.68, hold="book", body=dict(sex="female", old=.55, race={AS: 1}, muscle=-.3, weight=-.1), skin=SKN("middleage_asian_female", (.92, .84, .74), red=.15), hair=("ponytail01",), haircol="#241c18", dress=scholar("#bfae86", "#6a2f2c", "#a07c3a", prop="book")),
    dict(h=1.80, body=dict(sex="male", old=.8, race={AF: 1}, muscle=-.2, weight=.3), skin=SKN("old_african_male", (.92, .92, .90), beard=.8, beard_col=(.16, .15, .14), age=.7), hair=(None, "shadow"), beard=dict(length=.05, n=560), haircol="#5a564f", dress=scholar("#cfc4a4", "#2f4a54", "#a07c3a", prop="satchel"))], eyes="brown")
folkset("ae_keeper", [
    dict(h=1.72, hold="broom", body=dict(sex="female", old=.2, race={AF: .5, CA: .5}, muscle=0, weight=0), skin=SKN("young_african_female", (.96, .92, .88), red=.1), hair=("braid01",), haircol="#1e1410", dress=scholar("#b7a980", "#2a3a62", "#a07c3a", prop="broom", cap_=("round", "#2a3a62", "wool"))),
    dict(h=1.77, hold="broom", body=dict(sex="male", old=.65, race={CA: .6, AS: .4}, muscle=0, weight=.4), skin=SKN(MC, (.88, .74, .62), red=.35, beard=.9, age=.6), hair=crop(47), haircol="#4a443c", dress=scholar("#bdb08a", "#3c4c48", "#8a6c34", prop="broom"))], eyes="brown")
folkset("ae_crew", [
    dict(h=1.80, hold="hammer", body=dict(sex="male", old=.3, race={CA: .8, AS: .2}, muscle=.7, weight=.1), skin=SKN(MC, (.84, .68, .56), red=.35, beard=1.15), hair=("short01",), haircol="#33200f", dress=worker("#b0a078", "#2e3448", ("#3a4a66", "leather"), ("#6a4526", "leather"), "hammer")),
    dict(h=1.71, body=dict(sex="female", old=.25, race={AS: .6, CA: .4}, muscle=.4, weight=0), skin=SKN("middleage_asian_female", (.84, .74, .62), red=.2), hair=("short02",), haircol="#1c1410", dress=worker("#b5a67c", "#3c3a34", ("#7a4a24", "leather"), None, "rope", ("soft", "#33456a", "wool"))),
    dict(h=1.86, body=dict(sex="male", old=.4, race={AF: 1}, muscle=.9, weight=.3), skin=SKN(MA, (.92, .92, .90), beard=.7), hair=(None, "shadow"), haircol="#16100c", dress=worker("#a89868", "#2c3040", ("#5a3a22", "leather"), None, "pack"))], eyes="brown")


import roster_foes
import roster_far
import roster_cold
