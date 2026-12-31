"""The human-shaped enemies, the fallen of the Order and Guardian Ilyra: gear, and attacks cut to the timing the game already uses
(scripts/combat/enemy_data.gd). Each clip's first blow lands at STRIKE[name][clip] of its length; write_models() tells the game."""
import sys
R = sys.modules.get("roster") or sys.modules["__main__"]
from roster import *
from roster import CAST, dyes, palm_hand, leaves, staff, necklace, goggles
AR, LG = "arms/measure-", "legs/measure-"
SW = ("Sword_Idle", 0)


# ------------------------------------------------------------------------------------------------ corruption, ice, roots, bone
def glow(name, col, how="all", base=(.02, .015, .02), **k): surfaces.SURF[name] = dict(a=base, b=mul(base, .5), r=.5, glow=(how, col), **k)
def creep(W, name, mat, start, d, n=14, step=.045, r=.012, lift=.012, wob=.5, on=None, taper=.15, seg=6):
    """A root or vein that crawls over the body and moves with it."""
    k = W.k; K = on or W.b; p = np.asarray(start, float); d = np.asarray(d, float) / np.linalg.norm(d); pts, ws = [], []
    for i in range(n):
        j = np.argmin(((K.P - p) ** 2).sum(1)); q = K.P[j] + np.nan_to_num(K.N[j]) * lift * k; q = q if not pts or np.linalg.norm(q - pts[-1]) > .012 * k else pts[-1] + d * step * .6 * k; pts.append(q); ws.append(K.W[j]); d = d + W.rng.normal(0, wob * .35, 3); d -= np.nan_to_num(K.N[j]) * (d @ np.nan_to_num(K.N[j])) * .9; d /= max(np.linalg.norm(d), 1e-6); p = q + d * step * k
    pts = np.array(pts); ws = np.array(ws)
    for _ in range(2): pts[1:-1] = .5 * pts[1:-1] + .25 * (pts[:-2] + pts[2:]); ws[1:-1] = .5 * ws[1:-1] + .25 * (ws[:-2] + ws[2:])
    jump = [i for i in range(1, n) if np.linalg.norm(pts[i] - pts[i - 1]) > 2.0 * step * k]; n = max(4, jump[0]) if jump else n; pts, ws = pts[:n], ws[:n]; W.put(name, tube(pts, r * k * np.linspace(1, taper, n) * (1 + .18 * np.sin(np.arange(n) * 1.9)), ws, seg), mat); return pts[-1]
def shards(W, name, mat, at, up, bone, n=6, L=.14, r=.018, spread=.6, seg=5):
    k = W.k; w = W.one(bone) if isinstance(bone, str) else bone; up = np.asarray(up, float); up /= np.linalg.norm(up)
    for i in range(n): d = up + W.rng.normal(0, spread * .5, 3); d /= np.linalg.norm(d); o = np.asarray(at, float) + W.rng.normal(0, .022, 3) * k; l = L * k * W.rng.uniform(.45, 1.15); W.put(f"{name}{i}", lathe(o, d, [(-.03 * k, r * k * .8), (l * .25, r * k), (l * .8, r * k * .62), (l, .0008)], w, seg), mat)
def antlers(W, mat, size=1., name="ant", n=3, back=.0, lean=.5, r=.016, at=(.045, .0, .075)):
    k = W.k * size
    for sg in (-1, 1):
        P = W.hc + np.array([[sg * at[0], at[1], at[2]], [sg * .09, .02 + back * .3, .15], [sg * (.15 + .06 * lean), .03 + back * .6, .23], [sg * (.17 + .10 * lean), back, .33], [sg * (.14 + .10 * lean), -.03 + back, .43]]) * k
        P[0] = W.hc + np.array([sg * at[0], at[1], at[2]]) * W.k; W.put(f"{name}{sg}", tube(spline(P), np.interp(np.linspace(0, 4, 16), range(5), [1.2, 1.05, .9, .6, .08]) * r * k, W.one("head"), 8), mat)
        for i in range(n): j = 1 + i; o = P[j] * .7 + P[j + 1] * .3; d = np.array([sg * (.05 + .03 * i), -.05 + .05 * (i % 2), .10]) * k; W.put(f"{name}t{sg}{i}", tube([o, o + d * .5 + [0, -.01, 0], o + d], np.array([.75, .5, .06]) * r * k, W.one("head"), 6), mat)
def eyes(W, mat, r=.006, out=.90, dz=.0, dx=.031):
    for sg in (-1, 1): W.put(f"eyeglow{sg}", lathe(np.array([sg * dx * W.k, W.hc[1] - W.hr[1] * out, W.ez + dz * W.k]), (0, -1, 0), [(-.004 * W.k, .002), (0, r * W.k), (.004 * W.k, .002)], W.one("head"), 10, warp=lambda a, i: .5 + .5 * abs(math.cos(a))), mat)
def stump(W, mat, low=None):        # what the armour closes over
    b = W.b; t = b.clip(np.where(b.head + b.neck > .5, W.ez - .082 * W.k - b.P[:, 2], -1.)); W.put("neck_in", t.push(-.012 * W.k * ss(W.nz + .02, W.ez - .05 * W.k, t.P[:, 2])), mat, .10)
def talons(W, mat, L=.05, q_="lr"):
    rig = W.h.armature("tmp_t")
    for q in q_:
        for f in ("index", "middle", "ring", "pinky", "thumb"): b = rig.data.bones[f"{f}_03_{q}"]; a, t = np.array(b.head_local), np.array(b.tail_local); d = (t - a) / np.linalg.norm(t - a); dn = -np.asarray(W.grip[q][2]); W.put(f"talon_{f}{q}", tube([t - d * .010 * W.k, t + d * L * .5 * W.k - dn * .004, t + d * L * W.k + dn * L * .35 * W.k], np.array([.0085, .0065, .0008]) * W.k, W.one(f"{f}_03_{q}"), 6), mat)
    d = rig.data; bpy.data.objects.remove(rig); bpy.data.armatures.remove(d)
import bpy
from mathutils import Matrix, Vector
def statue_head(W, mat): b = W.b; t = b.clip(np.where(b.head + b.neck > .35, b.P[:, 2] - W.nz + .06 * W.k, -1.)); W.put("face", t, mat, .22)
def tabard(W, mat, z1, half=.34, trim=None, orn=None, tear=.05, back=True):
    W.skirt("tab_f", mat, z1, a0=-half, a1=half, gap=.034, flare=.05, folds=5, depth=.006, tear=tear, trim=trim, orn=orn)
    if back: W.skirt("tab_b", mat, z1 + .03 * W.k, a0=math.pi - half, a1=math.pi + half, gap=.030, flare=.06, folds=5, depth=.008, tear=tear, trim=trim)
def bow(W, wood, wrap, string, H=.72, ice=None):
    c, a, n, f = W.grip["l"]; k = W.k; w = W.one("hand_l"); t = np.linspace(-1, 1, 25); curve = lambda x: (.10 * (1 - x * x) - .055 * max(0, abs(x) - .72) / .28 * 1.4 - .10) * k; P = [c + a * x * H * k + f * curve(x) for x in t]; W.put("bow", tube(P, .017 * k * (1 - .62 * np.abs(t) ** 1.5), w, 8, .7, up=n), wood); W.put("bow_grip", tube([c + a * x * k + f * curve(x / H) for x in np.linspace(-.07, .07, 5)], .021 * k, w, 9), wrap)
    top, bot = P[0], P[-1]; mid = (top + bot) / 2; W.xbones = {"x_nock": (tuple(mid), tuple(mid + n * .05), "hand_l")}; nb = len(getattr(W, "bones", {})); N = len(W.nm) + nb + 1; wh = np.zeros(N); wh[W.I["hand_l"]] = 1; wn = np.zeros(N); wn[N - 1] = 1; tt = np.linspace(-1, 1, 9); W.put("string", tube([mid + (bot - top) / 2 * x for x in tt], .0022 * k, np.array([wh * abs(x) + wn * (1 - abs(x)) for x in tt]), 4, cap=False), string); W.bow = (mid, f)
    if ice:
        for i in range(9): x = W.rng.uniform(-.95, .95); W.put(f"bowice{i}", lathe(c + a * x * H * k + f * curve(x), f * W.rng.uniform(.3, 1) + a * W.rng.normal(0, .6) + n * W.rng.normal(0, .5), [(-.01, .008 * k), (.02 * k, .010 * k), (W.rng.uniform(.05, .11) * k, .0005)], w, 5), ice)
def quiver(W, mat, trim, shaftm, fl):
    k = W.k; sg = -1; bk = W.hull(math.pi, W.shz - .10 * k); w = W.one("spine_03"); a = np.array([sg * .42, .10, 1.]); a /= np.linalg.norm(a); c = np.array([.02 * k, bk + .075 * k, W.shz - .30 * k]); W.put("quiver", lathe(c, a, [(-.02 * k, .02 * k), (-.018 * k, .042 * k), (.0, .046 * k), (.40 * k, .056 * k), (.42 * k, .052 * k), (.40 * k, .046 * k)], w, 14), mat); W.put("quiver_rim", lathe(c + a * .385 * k, a, [(0, .054 * k), (.002, .060 * k), (.03 * k, .060 * k), (.032 * k, .054 * k)], w, 14), trim)
    for i in range(8): o = np.array([math.cos(i * 2.4), math.sin(i * 2.4), 0]) * .026 * k; L = W.rng.uniform(.50, .60) * k; W.put(f"arr{i}", tube([c + o + a * .2 * k, c + o * 1.2 + a * L], .004 * k, w, 5), shaftm); x = np.cross(a, [0, 1., 0]); [W.put(f"fl{i}{j}", blade(c + o * 1.2 + a * (L - .10 * k), a, x * math.cos(j * 2.1) + np.cross(a, x) * math.sin(j * 2.1), .09 * k, .014 * k, .0012, w, .3, 0, 3), fl) for j in range(2)]


# ------------------------------------------------------------------------------------------------ how foes move
NEED = ["Idle_Loop", "Sword_Idle", "Walk_Loop", "Jog_Fwd_Loop", "Sprint_Loop", "Zombie_Idle_Loop", "Zombie_Walk_Fwd_Loop", "Zombie_Scratch", "Sword_Regular_A", "Sword_Regular_B", "Sword_Regular_C", "Sword_Heavy_Combo", "Sword_Attack", "Sword_Dash", "Sword_Block", "Hit_Chest", "Hit_Knockback", "Death01", "Punch_Cross", "Spell_Simple_Idle_Loop", "Spell_Simple_Shoot", "Spell_Simple_Enter", "OverhandThrow", "NinjaJump_Start", "NinjaJump_Idle_Loop", "NinjaJump_Land", "Shield_OneShot", "Idle_Talking_Loop", "Fixing_Kneeling"]
STRIKE = {}
def strike_clip(M, name, first, L, beats, post, stance=SW, lean=8, loose=False):
    """beats: (time of the blow, clip, frame wound up, frame of the blow, frame followed through). Wind-up reaches its end early and hangs."""
    keys = [(0, *stance)]; pt = 0
    for i, (h, c, a, s, f) in enumerate(beats):
        gap = h - pt; wu = pt + gap * (.62 if i == 0 else .55); keys += [(wu, c, a), (h - min(.10, gap * .25), c, a + (s - a) * .12), (h, c, s), (h + .13, c, f)]; pt = h + .13
    rest = L - pt; keys += [(pt + rest * .35, beats[-1][1], beats[-1][4] + 1.5), (L, *stance)]; H = [b[0] for b in beats]
    def over(p, t):
        p["loc"].x *= .4; p["loc"].y = max(-.22, min(.22, p["loc"].y * .5)) * M.k
        nx = min([h for h in H if h >= t - 1e-6] or [None], key=lambda x: x if x is not None else 9)
        if nx is not None: pr = max([h + .13 for h in H if h < t] or [0]); u = (t - pr) / max(.01, nx - pr); w = math.sin(min(1, max(0, u)) ** 1.3 * math.pi) if u < 1 else 0; M.turn(p, "spine_01", (1, 0, 0), -lean * w)
        else: h = H[-1]; w = max(0, 1 - (t - h) / (.55 * (L - h))); M.turn(p, "spine_01", (1, 0, 0), lean * .9 * w)
        return post(p, t, name)
    M.clip(name, keys, over, step=1); STRIKE.setdefault(M.who, {})[name] = round(first / L, 4)


def gaze(M, p, w, down=4):
    f = rot3(M.fk(p)["head"] @ M.rest["head"].inverted()) @ Vector((0, -1, 0)); h = Vector((f.x, f.y, 0)); up = math.degrees(math.atan2(f.z, h.length)) + down
    if h.length > .15: ax = h.normalized().cross(Vector((0, 0, 1))); M.turn(p, "neck_01", ax, -up * w * .5); M.turn(p, "head", ax, -up * w * .5)
    return p
LOOK_ = dict(Idle=.9, Walk=.9, Run=.8, Block=.9, Hurt=.4, Stagger=.2, Death=0)


def foe(M, SP):
    M.who = SP["who"]; M.load(NEED); k = M.k; hold = SP.get("hold"); sh = SP.get("shield"); two = SP.get("two"); bend = SP.get("bend", 0)
    def post(p, t, name="", arms=1.0):
        if bend: M.turn(p, "spine_02", (1, 0, 0), bend); M.turn(p, "neck_01", (1, 0, 0), -bend * .7)
        if hold: M.fist(p, "r")
        if two:                     # the left hand on the same haft
            M.fist(p, "l"); W = M.fk(p); c, a, n, f = M.grips["r"]; T = W["hand_r"] @ M.rest["hand_r"].inverted(); at = T @ Vector(np.asarray(c) + np.asarray(a) * two * k); ax = rot3(T) @ Vector(a); fg = rot3(T) @ Vector(f); M.grasp(p, "l", at, ax, fg if two > -.3 else -fg, None, 1.0)
        if sh and name not in ("Special", "Death", "Stagger"): M.fist(p, "l"); R = palm_hand(M, "l", (-.75, -.45, .35), (-.5, .4, -.2)); lo = p["loc"]; M.reach(p, ("arm", "l"), (.17 * k + lo.x, -.36 * k + lo.y, 1.16 * k + lo.z), (.9, .2, -.8), R, .85)
        gaze(M, p, LOOK_.get(name, .65)); return SP["over"](M, p, t, name) if "over" in SP else p
    idle, walk, run = SP.get("idle", "Sword_Idle"), SP.get("walk", "Walk_Loop"), SP.get("run", "Jog_Fwd_Loop"); ni, nw, nr = (len(M.C[c]) - 1 for c in (idle, walk, run)); sp = SP.get("slow", 1.)
    P = lambda nm: lambda p, t: post(p, t, nm)
    M.clip("Idle", [(0, idle, 0), (2.2, idle, ni)], P("Idle"), loop=True, step=3); M.clip("Walk", [(0, walk, 0), (nw / 30 * sp, walk, nw)], P("Walk"), step=1); M.clip("Run", [(0, run, 0), (nr / 30, run, nr)], P("Run"), step=1)
    M.clip("Hurt", [(0, "Hit_Chest", 0), (.12, "Hit_Chest", 4), (.5, idle, 0)], P("Hurt")); M.clip("Stagger", [(0, "Hit_Knockback", 0), (.42, "Hit_Knockback", 13), (.8, "Zombie_Idle_Loop", 4), (1.35, "Zombie_Idle_Loop", 20), (1.7, idle, 0)], P("Stagger"), step=2); M.clip("Death", [(0, "Death01", 0), (1.75, "Death01", len(M.C["Death01"]) - 1)], P("Death"), step=2)
    if SP.get("block"): M.clip("Block", [(0, "Sword_Block", 6), (.2, "Sword_Block", 14), (1.0, "Sword_Block", 18)], P("Block"), step=2)
    SP["attacks"](M, post)
from motion import rot as rot3


A_, B_, C_ = ("Sword_Regular_A", 2, 8, 12), ("Sword_Regular_B", 2, 8, 12), ("Sword_Regular_C", 11, 20, 25)
H1, H2, H3, OV, TH = ("Sword_Heavy_Combo", 7, 14, 19), ("Sword_Heavy_Combo", 45, 55, 60), ("Sword_Heavy_Combo", 70, 78, 83), ("Sword_Attack", 6, 13, 17), ("Sword_Dash", 4, 10, 14)
PU, SHT = ("Punch_Cross", 1, 6, 8), ("Spell_Simple_Shoot", 0, 5, 9)
def simple(**cl):
    """clip=(total length, [(blow time, move), ...])"""
    def f(M, post):
        for n, (L, beats) in cl.items(): strike_clip(M, n, beats[0][0], L, [(h, *m) for h, m in beats], post)
    return f


def add(name, **sp): CAST[name] = {**dict(detail=.8, move=foe, head=False, who=name, hold=True, dir="foe"), **sp}


# ================================================================================================ Sanctuary
def hollowed_knight(W):
    k = W.k; dyes(tab=("#5a1518", "wool"), mail=("#3a3a3c", "metal"), pl=("#4b4a4c", "metal"), rust=("#5e3a22", "metal"), lt=("#2c2018", "leather"), leg=("#1f1b1a", "wool"), root=("#231a18", "wood")); glow("amber", (1., .42, .10)); glow("ember", (.9, .30, .06), "veins", (.03, .02, .02), vs=14)
    stump(W, "void"); W.trousers("leg"); W.boots("lt", strap="lt", buck="rust", cuff="lt"); W.sleeves("mail", 1.86, 1.0); W.torso("mail", .012, .01, .0, folds=.3); W.skirt("mailskirt", "mail", W.pz - .20 * k, flare=.05, folds=9, depth=.008, tear=.03); tabard(W, "tab", W.kz - .06 * k, .42, tear=.12, orn=("crest", .1, .9, .05, .75)); W.cuirass("pl", "rust", .016, .03, orn=None); W.belt("lt", .026, gap=.042, buck="rust"); W.belt("lt", .016, W.waist - .05 * k, .040, slant=.04 * k, name="belt2"); W.tassets("pl", "rust", W.pz - .15 * k, .34, .75, gap=.040)
    W.pauldron("l", "pl", "rust", 1.12, 3); W.pauldron("r", "pl", "rust", .98, 1, orn=None); W.vambrace("r", "pl", "rust", orn=None, full=True); W.vambrace("l", "pl", "rust", orn=None, full=True); W.greave("l", "pl", "rust"); W.greave("r", "pl", "rust", None, False); W.hands("lt", 1.8); W.gloves("lt", 1.74, "lt"); W.helm("pl", "rust", "hound" if W.v2 else "sallet", glow="amber"); W.scarf("tab", 1.02, .7, 0)
    W.sword("pl", "rust", "lt", .92 * k, .027 * k, cross=.12 * k, hilt=.17 * k, pommel=.022 * k, tip=.10); W.shield("lt", "rust", "rust", .25, .37, "l", "crest", 1.)
    for i in range(6): creep(W, f"rt{i}", "root", W.b.sh["r"] + np.array([.02, -.03 + .02 * i, .05]) * k, (.7 - .2 * i, -.6 if i % 2 else .6, -.4), 13, r=.013, lift=.034, on=None)
    if W.v2:          # the helm was split by an axe once; what lives in him now came out of the cut
        for i in range(6): a = (i - 2.5) * .30; o = W.hc + np.array([-.035 + .012 * i, .02 - .01 * i, .125 + .02 * math.cos(a)]) * k; L = (.10 + .13 * ((i * 7) % 5) / 4) * k; P = [o, o + np.array([-.02 + .02 * a, .03, .5 * L / k]) * k, o + np.array([-.05 + .07 * a, .06, L / k]) * k, o + np.array([-.10 + .13 * a, .05, 1.35 * L / k]) * k]; W.put(f"split{i}", tube(spline(np.array(P)), np.linspace(.013, .001, 16) * k, W.one("head"), 7), "root")
        cut_ = [W.hc + np.array([-.045, -.085, .125]) * k, W.hc + np.array([-.028, -.03, .185]) * k, W.hc + np.array([-.012, .045, .195]) * k]; W.put("cut", tube(spline(np.array(cut_)), np.array([.002] + [.0075] * 14 + [.002]) * k, W.one("head"), 6), "ember")
    shards(W, "sp", "root", W.b.sh["r"] + np.array([.0, .03, .10]) * k, (-.6, .35, 1), "clavicle_r", 7, .17, .016)
add("hollowed_knight", h=1.98, body=dict(muscle=.45, weight=-.1), dress=hollowed_knight, shield=True, block=True, bend=5, attacks=simple(Attack1=(1.75, [(.6, A_), (1.05, B_)]), Attack2=(1.5, [(.75, TH)]), Special=(1.2, [(.55, ("Shield_OneShot", 2, 9, 14))])), who="hollowed_knight")


def archer_attacks(M, post):
    k = M.k
    def draw(name, tell, L, hold):
        def ov(p, t): p["draw"] = (t, tell, hold); return post(p, t, name)
        M.clip(name, [(0, "Idle_Loop", 0), (L, "Idle_Loop", L * 30 / 1.4)], ov); STRIKE.setdefault(M.who, {})[name] = round(tell / L, 4)
    draw("Attack1", .85, 1.4, .40); draw("Attack2", 1.5, 2.0, .60)
    strike_clip(M, "Special", .7, 1.2, [(.7, *OV)], post); strike_clip(M, "Attack3", .45, .9, [(.45, *PU)], post)
def archer_over(M, p, t, name):
    k = M.k; dr = p.pop("draw", None); S1 = lambda a, b, x: min(1, max(0, (x - a) / (b - a))) ** 2 * (3 - 2 * min(1, max(0, (x - a) / (b - a)))); up = pull = 0.; rel = False
    if dr: t, tell, hd = dr; up = S1(0, tell * .42, t) * (1 - S1(tell + .22, tell + .5, t)); pull = S1(tell * .42, tell - .08 if hd < .5 else tell * .72, t); rel = t >= tell; pull = 0 if rel else pull
    M.fist(p, "l"); lo = p["loc"]
    if up: M.stand(p, up, .15); M.turn(p, "pelvis", (0, 0, 1), -52 * up); [M.reach(p, ("leg", q), (y * k, x * k, M.rest["foot_" + q].translation.z), (-.3, -1, 0), Matrix.Rotation(math.radians(-35 if q == "l" else -75), 3, "Z") @ rot3(M.rest["foot_" + q]), up) for q, x, y in (("l", -.20, .02), ("r", .24, -.05))]; M.turn(p, "head", (0, 0, 1), 46 * up); M.turn(p, "spine_03", (0, 0, 1), -12 * up)
    F = M.fk(p); sh = F["upperarm_l"].translation; aim = Vector((sh.x * .4 + .02, sh.y - .62 * k, sh.z + .02 * k)); rest_ = Vector((.30 * k + lo.x, -.18 * k + lo.y, .92 * k)); at = rest_.lerp(aim, up); ax = Vector((.25, -.55, 1)).lerp(Vector((.16, 0, 1)), up); fg = Vector((.15, -1, -.35)).lerp(Vector((0, -1, 0)), up)
    if name not in ("Death", "Stagger"): M.grasp(p, "l", at, ax, fg, (.7, .3, -1), .95)
    F = M.fk(p); mid, f = M.W.bow; T = F["hand_l"] @ M.rest["hand_l"].inverted(); m0 = T @ Vector(mid); bk = -(rot3(T) @ Vector(f)); nock = m0 + bk * .50 * k * pull; xb = F["x_nock"]; p["L_x_nock"] = xb.inverted() @ nock
    if up > .01 and not rel or (dr and rel and t < tell + .12):
        hp = nock + bk * .02 if not rel else m0 + bk * (.62 * k) + Vector((-.06, .02, .05)); R = palm_hand(M, "r", -bk, Vector((1, 0, 0)))
        off = R @ rot3(M.rest["hand_r"]).transposed() @ (Vector(np.asarray(M.grips["r"][0]) + np.asarray(M.grips["r"][3]) * .05 * k) - M.rest["hand_r"].translation); M.reach(p, ("arm", "r"), hp - off, (-.9, .6, .1), R, up); not rel and M.fist(p, "r", .75)
    return p
def frost_head(W):
    """No hood: an iron half-mask over nose and jaw, and the ice that grew up from the brow like a cold antler."""
    k = W.k; g = W.headshell(.012, W.ez - .085 * k, 72, 40); q = g.P - W.hc; a = np.abs(np.arctan2(q[:, 0], -q[:, 1])); f = np.minimum(1.25 - a, (W.ez - .016 * k - .020 * k * (a > .3) * 0 - g.P[:, 2]) / (.02 * k)); m = g.clip(np.clip(f, -1, 1)); P = m.P.copy(); P[:, 1] -= .020 * k * np.exp(-(P[:, 0] / (.016 * k)) ** 2) * ss(W.ez - .085 * k, W.ez - .03 * k, P[:, 2]); W.put("fmask", Shell(P, m.W, m.faces, m.B, m.X).smooth(2).thick(.004 * k), "iron", .9)
    for i in range(3): [W.put(f"mb{i}{sg}", dome(*(lambda p, n: (p + n * .004, np.array([1., 0, 0]), np.cross(n, [1., 0, 0]), n))(*W.near(m, W.hc + np.array([sg * (.028 + .013 * i), -.2, -.055 + .012 * i]) * k)[:2]), .0045 * k, .003 * k, W.one("head"), 8, 2), "lt") for sg in (-1, 1)]
    for sg in (-1, 1):
        for j, (x, y, z, L, lean) in enumerate(((.048, -.045, .085, .34, .55), (.066, -.01, .080, .25, .95), (.028, -.070, .090, .20, .15), (.075, .03, .070, .17, 1.35), (.055, .03, .100, .22, .45))):
            L *= 1 if sg > 0 else (.62, 1, .8, 1.2, .5)[j]; o = W.hc + np.array([sg * x, y, z - .022]) * k; d = np.array([sg * lean, .35, 1.]); d /= np.linalg.norm(d); W.put(f"brow{j}{sg}", lathe(o, d, [(-.02 * k, .010 * k), (.0, .015 * k), (L * .30 * k, .0135 * k), (L * .72 * k, .0085 * k), (L * k, .0006)], W.one("head"), 5), "ice")
            if j < 2: e = o + d * L * .42 * k; W.put(f"tine{j}{sg}", lathe(e, d + np.array([sg * .8, -.2, .1]), [(-.01 * k, .006 * k), (.03 * k, .008 * k), (L * .42 * k, .0005)], W.one("head"), 5), "ice")
    a = np.linspace(-1.7, 1.7, 25); W.put("band", tube([W.hc + np.array([math.sin(q) * (W.hr[0] + .004 * k), -math.cos(q) * (W.hr[1] + .006 * k), .050 * k]) for q in a], .0075 * k, W.one("head"), 7), "iron")
def frostbound_archer(W):
    k = W.k; dyes(cl=("#5b6872", "wool"), ck=("#3c4a56", "wool"), lt=("#33302f", "leather"), leg=("#2c3238", "wool"), fur=("#8d9496", "wool"), wood=("#2c2622", "wood"), iron=("#54606a", "metal"), fl=("#8fa0aa", "silk"), str=("#cfd8dc", "silk")); surfaces.SURF["ice"] = dict(a=(.42, .62, .74), b=(.20, .36, .50), r=.14, glow=("all", (.05, .13, .20))); glow("ey", (.35, .85, 1.))
    surfaces.SURF["dead"] = dict(a=(.20, .25, .30), b=(.10, .14, .19), r=.42); W.trousers("leg", .9); W.wraps("cl", W.kz - .30 * k); W.boots("lt", strap="lt", straps=3); W.sleeves("cl", 1.9, .8); W.torso("cl", .011, .01, .05, folds=.8); W.torso("lt", .018, .0, .20, name="jer", wide=.92, trim="fur", folds=.4); W.skirt("tails", "ck", W.kz + .02 * k, a0=.45, a1=TAU - .45, gap=.018, flare=.09, folds=8, tear=.14); W.belt("lt", .024, gap=.024, buck="iron"); W.cloak("ck", W.kz - .16 * k, .30, .12, tear=.18); frost_head(W) if W.v2 else W.hood("ck", .020, .035, "void", (.066, .108), .05); W.scarf("fur", 1.75 if W.v2 else 1.35, 1.05 if W.v2 else .75, 0, drop=1.1); W.hands("dead", 1.84); W.vambrace("l", "lt", "iron", 1.2, 1.88, None, True); W.vambrace("r", "iron", None, 1.3, 1.85, None); W.pauldron("l", "iron", "lt", .86, 2, orn=None); quiver(W, "lt", "iron", "wood", "fl"); bow(W, "wood", "lt", "str", .74, "ice"); None
    for sg, bn in ((1, "clavicle_l"), (-1, "clavicle_r")): shards(W, f"ic{sg}", "ice", W.b.sh["l" if sg > 0 else "r"] + np.array([-.02 * sg, .03, .075]) * k, (sg * .5, .5, 1), bn, 7, .15, .017)
    for i in range(9): a = W.rng.uniform(-2.6, 2.6); shards(W, f"hem{i}_", "ice", np.array([math.sin(a), -math.cos(a), 0]) * (W.hull(a, W.pz) + .05 * k) + np.array([0, 0, W.waist - .06 * k]), (0, 0, -1), "pelvis", 1, .12, .009, .1)
add("frostbound_archer", h=2.08, body=dict(sex="female", muscle=0, weight=-.75, old=.3, race={CA: 1}), shape={AR + "lowerarm-length-incr": .5, LG + "lowerleg-height-incr": .5}, head=True, skin=dict(base="old_caucasian_female", tint=(.42, .56, .70), red=0, corrupt=.75, vein=(.02, .06, .12), scalp=0.), hair=(None,), eyes="ice", eyek=1., brows=0, dress=frostbound_archer, idle="Idle_Loop", over=archer_over, attacks=archer_attacks, who="frostbound_archer", neck_low=.05)


def wraith_over(M, p, t, name):
    if name == "Death": return p
    k = M.k                         # it does not step: the legs trail
    for q, d in (("l", .05), ("r", .14)): M.reach(p, ("leg", q), (.05 * k * (1 if q == "l" else -1), (d + .10) * k + .02 * math.sin(t * 3), .16 * k), (0, -1, 0), Matrix.Rotation(math.radians(42), 3, "X") @ rot3(M.rest["foot_" + q]), .9)
    if name in ("Idle", "Walk", "Run"):
        for q, sg in (("l", 1), ("r", -1)): s_ = math.sin(t * 2.9 + sg); R = palm_hand(M, q, (sg * .15, -.75, -.65), (0, -.5, 1)); M.reach(p, ("arm", q), (sg * (.30 + .02 * s_) * k, (-.36 - .02 * s_) * k, (.98 + .03 * s_) * k), (sg * .8, .7, .1), R, .9)
    return p
def pale_wraith(W):
    k = W.k; dyes(sh=("#b9bcc0", "silk"), sh2=("#7e8790", "silk"), tie=("#5b5148", "leather"), gold=("#8a6d3a", "metal")); surfaces.SURF["mask"] = dict(a=(.40, .37, .32), b=(.20, .18, .15), r=.42, wear=(.7, .68, .62), w=.4); surfaces.SURF["dead"] = dict(a=(.42, .44, .47), b=(.20, .22, .26), r=.48); glow("ey", (.65, .92, 1.)); glow("vein", (.25, .55, .75), "veins", (.40, .43, .47), vs=16)
    stump(W, "void"); W.sleeves("sh", 1.55, 1.3, .16, tag=""); W.torso("sh", .010, .03, .10, folds=1.6); W.skirt("s1", "sh2", .12 * k, flare=.13, folds=13, depth=.02, tear=.55, follow=.55); W.skirt("s2", "sh", .40 * k, flare=.17, folds=11, depth=.024, tear=.6, follow=.45); W.skirt("s3", "sh2", .74 * k, a0=.6, a1=TAU - .6, flare=.13, folds=9, depth=.02, tear=.5, follow=.4); W.belt("tie", .016, gap=.022); W.sash("sh2", 1, .7); W.cloak("sh", .28 * k, .30, .13, tear=.6, depth=.022); W.hood("sh", .026, .02, "void", (.072, .125), .10); W.hands("vein", 1.40); talons(W, "mask", .085); W.helm("mask", None, "mask", glow="ey", room=.004); W.halo("gold", .235, .085, .05, 11, .007, 1.5); W.scarf("sh2", 1.4, .8, 0, drop=1.5); necklace(W, "gold", .105, .20, .026)
    for i in range(5): creep(W, f"cr{i}", "tie", W.hc + np.array([.05 * (i - 2), .06, .06]) * k, (0, .6, -1), 8, .04, .005, .035)
add("pale_wraith", h=2.12, body=dict(sex="female", muscle=-.2, weight=-1., old=.5, race={CA: 1}), shape={AR + "lowerarm-length-incr": 1., AR + "upperarm-length-incr": .7, "hands/l-hand-fingers-length-incr": 1., "hands/r-hand-fingers-length-incr": 1.}, dress=pale_wraith, hold=False, idle="Zombie_Idle_Loop", walk="Zombie_Walk_Fwd_Loop", run="Zombie_Walk_Fwd_Loop", over=wraith_over, bend=10, glow=2.2, attacks=simple(Attack1=(1.3, [(.42, A_), (.72, B_)]), Attack2=(1.2, [(.7, SHT)]), Special=(2.6, [(1.0, ("Zombie_Scratch", 4, 14, 22))])), who="pale_wraith")


def oathbroken(W):
    k = W.k; dyes(pl=("#2f2d34", "metal"), ed=("#6a5a44", "metal"), tab=("#26121c", "wool"), lt=("#1e1819", "leather"), mail=("#26262b", "metal"), bn=("#7d776c", "bone")); glow("vio", (.55, .12, 1.)); glow("crk", (.50, .12, .95), "veins", (.035, .03, .045), vs=11)
    stump(W, "void"); W.trousers("mail"); W.boots("lt", strap="lt", cuff="lt"); W.sleeves("mail", 1.9, .8); W.torso("mail", .012, .02, .0, folds=.2); W.skirt("ms", "mail", W.pz - .22 * k, flare=.06, folds=9, depth=.008); tabard(W, "tab", W.kz - .20 * k, .50, "ed", ("crest", .06, .94, .08, .80), .22); W.cuirass("crk", "ed", .024, .02, .012); W.faulds("pl", "ed", 4, gap=.040); W.belt("lt", .030, gap=.052, buck="ed"); W.tassets("pl", "ed", W.pz - .24 * k, .40, .72, gap=.052, orn=("plate", 0, 1, 0, 1)); W.pauldron("l", "pl", "ed", 1.42, 4, .15, flare=.08); W.pauldron("r", "crk", "ed", 1.20, 3, .22, flare=.05); W.vambrace("l", "pl", "ed", full=True); W.vambrace("r", "crk", "ed", orn=None, full=True); W.gloves("lt", 1.7, "pl"); W.greave("l", "pl", "ed", spike=.08); W.greave("r", "pl", "ed", spike=.08); W.helm("pl", "ed", "barbute", glow="vio", room=.022); W.horns("bn", [(.05, .0, .055), (.13, .03, .10), (.20, .03, .17), (.21, -.02, .28), (.15, -.08, .37)], [.030, .028, .022, .013, .001]) if not W.v2 else (W.put("hornL", tube(spline(np.array([(.06, .02, .05), (.16, .06, .04), (.24, .05, -.02), (.25, -.03, -.09), (.19, -.12, -.10), (.13, -.17, -.05)]) * k + W.hc), np.interp(np.linspace(0, 1, 16), np.linspace(0, 1, 6), [.036, .036, .032, .025, .014, .001]) * k, W.one("head"), 10), "bn"), W.put("hornR", tube(spline(np.array([(-.06, .02, .05), (-.15, .06, .045), (-.205, .055, .01)]) * k + W.hc), np.array([.036] * 15 + [.026]) * k, W.one("head"), 9), "bn"), shards(W, "hs", "vio", W.hc + np.array([-.215, .053, .0]) * k, (-1, 0, -.5), "head", 5, .07, .011, .5)); W.scarf("tab", 1.0, .6, 0); W.cloak("tab", W.az + .20 * k, .34, .17, tear=.40, trim=None, orn=("crest", .2, .8, .40, .82)); W.sword("crk", "ed", "lt", 1.35 * k, .046 * k, cross=.17 * k, hilt=.28 * k, pommel=.03 * k, tip=.12, wave=.10, glow="vio")
    shards(W, "cx", "crk", W.b.sh["r"] + np.array([.03, .05, .09]) * k, (-.5, .5, 1), "clavicle_r", 9, .26, .026); shards(W, "ch", "vio", np.array([0, -W.hull(0, W.shz - .14 * k) - .02 * k, W.shz - .14 * k]), (0, -1, .1), "spine_03", 5, .05, .016, .9)
    for i in range(7): creep(W, f"rt{i}", "crk", np.array([.03 * (i - 3), -.3, W.shz - .14 * k]), (math.cos(i * .9), 0, math.sin(i * .9)), 11, .05, .010, .036, on=W.tor)
def duel(L_, hit):
    def f(M, post): strike_clip(M, "Attack", hit, L_, [(hit, *OV)], post); return None
    return f
add("oathbroken", h=2.45, body=dict(muscle=1., weight=.3), dress=oathbroken, bend=7, slow=1.2, attacks=duel(1.5, .75), two=-.13, who="oathbroken", glow=3.)


def ilyra_move(M, SP):
    M.who = "ilyra"; M.load(NEED); k = M.k
    def body(p, t, w=1., g=True): 
        M.stand(p, w, .12); M.turn(p, "neck_01", (1, 0, 0), -5); M.turn(p, "head", (1, 0, 0), 2)
        if g: M.fist(p, "r"); M.grasp(p, "r", (-.36 * k + p["loc"].x, -.20 * k + p["loc"].y, 1.16 * k), (.02, -.03, 1), (.25, -1, .05))
        return p
    M.clip("Idle", [(0, "Idle_Loop", 0), (3.0, "Idle_Loop", 75)], body, step=3); M.clip("Talk", [(0, "Idle_Talking_Loop", 0), (3.4, "Idle_Talking_Loop", 87)], body, step=2)
    M.clip("Walk", [(0, "Walk_Formal_Loop" if "Walk_Formal_Loop" in M.C else "Walk_Loop", 0), (1.5, "Walk_Loop", 40)], lambda p, t: body(p, t, 0), step=1)
    def two(p, t, n): M.fist(p, "r"); gaze(M, p, .65); return p
    strike_clip(M, "Attack", .75, 1.6, [(.75, *OV)], two); M.clip("Hurt", [(0, "Hit_Chest", 0), (.12, "Hit_Chest", 4), (.6, "Sword_Idle", 0)], lambda p, t: two(p, t, ""))
    kn = 60; F = len(M.C["Fixing_Kneeling"]); M.clip("Yield", [(0, "Sword_Idle", 0), (.9, "Fixing_Kneeling", F * .45), (2.2, "Fixing_Kneeling", F * .5)], lambda p, t: (M.fist(p, "r"), M.grasp(p, "r", (-.34 * k + p["loc"].x, -.34 * k + p["loc"].y, .86 * k), (.02, 0, 1), (.3, -1, 0), None, min(1, t / .9)), p)[2], step=2)
def ilyra(W):
    k = W.k; dyes(cloth=("#8f7f5c", "wool"), under=("#c0b189", "linen"), trim=("#8a6a30", "silk"), br=("#8f6a34", "metal"), wood=("#4a3a28", "wood")); surfaces.SURF["oath"] = dict(a=(.24, .205, .155), b=(.12, .10, .075), r=.82, grain=24, gd=.0008, wear=(.50, .45, .36), w=.5); surfaces.SURF["oathf"] = dict(a=(.27, .235, .18), b=(.16, .135, .10), r=.78, wear=(.52, .47, .38), w=.4); glow("au", (1., .62, .18)); surfaces.SURF["oathg"] = dict(a=(.24, .205, .155), b=(.12, .10, .075), r=.8, grain=24, gd=.0008, glow=("orn", (1., .58, .16)))
    statue_head(W, "oathf"); W.hood("cloth", .012, .012, "oathf", (.066, .100), .03); W.boots("oath", strap=None, straps=0); W.sleeves("under", 1.3, 1.1, .08); W.torso("oath", .014, .03, .0, folds=0); W.skirt("u", "under", W.az + .02 * k, flare=.11, folds=13, depth=.016); W.skirt("o", "cloth", W.az + .12 * k, a0=.42, a1=TAU - .42, gap=.026, flare=.15, folds=9, depth=.018, trim="trim", orn=("corner", -.6, 1., 0, .35)); W.skirt("panel", "oathg", W.kz - .20 * k, a0=-.30, a1=.30, gap=.040, flare=.07, folds=1, depth=0, trim="br", orn=("rune", .04, .96, .02, .98), follow=.8)
    def on(o): x_, y_ = OUV("sun", .5 + o.P[:, 0] / (.30 * k), (o.P[:, 2] - W.waist - .12 * k) / (.30 * k)); m = (o.P[:, 1] < 0) & (np.abs(o.P[:, 0]) < .15 * k) & (o.P[:, 2] > W.waist + .12 * k) & (o.P[:, 2] < W.waist + .42 * k); return np.stack([x_ * m, y_ * m], 1)
    W.cuirass("oathg", "br", .026, .02, .010, orn=on); W.faulds("oath", "br", 3, gap=.036); W.belt("br", .024, gap=.048); W.pauldron("l", "oathg", "br", 1.35, 3, orn="crest", flare=.10); W.pauldron("r", "oathg", "br", 1.35, 3, orn="crest", flare=.10); W.vambrace("l", "oathg", "br", orn="rune", full=True); W.vambrace("r", "oathg", "br", orn="rune", full=True); W.hands("oathf", 1.8); W.scarf("cloth", 1.05, .75, 0, trim="trim"); W.cloak("cloth", W.az + .10 * k, .34, .20, tear=.06, trim="trim", orn=("crest", .16, .84, .42, .84)); W.halo("br", .30, .11, .06, 16, .011); W.halo_ = 1; eyes(W, "au", .0072, .955, .0)
    a = np.linspace(0, TAU, 40); c = W.hc + np.array([0, .115, .06]) * k; W.put("halo_in", tube([c + np.array([math.cos(q), 0, math.sin(q)]) * .255 * k for q in a], .0045 * k, W.one("head"), 6, cap=False), "au")
    for i in range(7): q = (i - 3) * .30; d = np.array([math.sin(q), .25, math.cos(q)]); W.put(f"crn{i}", blade(W.hc + d * np.array([.095, .10, .105]) * k, d, np.cross(d, [0, 1., 0]), (.12 if i == 3 else .085) * k, .013 * k, .006 * k, W.one("head"), .9, 0, 5), "br")
    staff(W, "wood", 1.35, .0165, .0); c, a_, n, f = W.grip["r"]; t = W.tip; w = W.one("hand_r"); W.put("spear", blade(t, a_, f, .36 * k, .042 * k, .010 * k, w, .75), "br"); W.put("spearg", blade(t + a_ * .03 * k, a_, f, .22 * k, .009 * k, .0125 * k, w, .5), "au"); W.put("sock", lathe(t - a_ * .10 * k, a_, [(0, .018 * k), (.006, .028 * k), (.05 * k, .020 * k), (.10 * k, .026 * k), (.12 * k, .010 * k)], w, 14), "br"); [W.put(f"ray{q}", blade(t + a_ * .01, a_ * .5 + f * q, a_, .13 * k, .014 * k, .006 * k, w, .8), "br") for q in (-1, 1)]
CAST["ilyra"] = dict(who="ilyra", dir="foe", move=ilyra_move, head=False, h=2.42, body=dict(sex="female", old=.4, race={CA: .6, AF: .4}, muscle=.35, weight=-.1), dress=ilyra, glow=2.2, tall=3.0, hold=True)


# ================================================================================================ Vareth
def caller_over(M, p, t, name):
    k = M.k
    if name in ("Idle", "Walk", "Run", "Attack1"): M.grasp(p, "r", (-.33 * k + p["loc"].x, -.26 * k + p["loc"].y, 1.12 * k), (.02, -.05, 1), (.25, -1, .05), None, .95)
    return p
def blightcaller(W):
    k = W.k; dyes(rb=("#4a4a28", "wool"), rb2=("#33301e", "wool"), sh=("#6b6a45", "linen"), lt=("#33251a", "leather"), br=("#5b4630", "wood"), br2=("#3a2b1e", "wood"), ms=("#5f7a30", "wool"), bn=("#8f8468", "bone")); glow("sap", (.35, 1., .22)); surfaces.SURF["dead"] = dict(a=(.13, .12, .075), b=(.06, .055, .035), r=.6, grain=60, gd=.0006); surfaces.SURF["maskw"] = dict(a=(.20, .13, .07), b=(.08, .05, .03), r=.55, wear=(.34, .24, .14), w=.5, grain=120, gd=.0004)
    stump(W, "void"); W.boots("br2", W.az + .10 * k, straps=0); W.sleeves("rb", 1.62, 1.3, .16, trim="ms"); W.torso("rb", .013, .02, .06, folds=1.5); W.skirt("u", "rb2", W.az - .02 * k, flare=.13, folds=13, depth=.018, tear=.22, follow=.8); W.skirt("o", "rb", W.az + .22 * k, a0=.35, a1=TAU - .35, flare=.14, folds=10, depth=.02, tear=.30, follow=.7); W.belt("lt", .020, gap=.030); W.apron("lt", W.kz - .1 * k, .30, False); W.cloak("rb2", W.kz - .28 * k, .33, .16, tear=.35); W.hood("rb2", .030, .03, "void", (.075, .125), .08); W.scarf("ms", 1.75, .9, 0, drop=1.7); W.hands("dead", 1.55); talons(W, "br2", .045); W.helm("maskw", None, "mask", glow="sap", room=.006); antlers(W, "br", 1.25, back=.05, r=.017); c, a, n, f = staff(W, "br", .82, .019, .035); t = W.tip; w = W.one("hand_r")
    for i in range(5): q = TAU * i / 5; o = n * math.cos(q) + f * math.sin(q); W.put(f"cg{i}", tube([t - a * .06 * k, t + (o * .055 + a * .04) * k, t + (o * .085 + a * .13) * k, t + (o * .05 + a * .22) * k, t + (o * .015 + a * .26) * k], np.array([.016, .014, .011, .008, .002]) * k, w, 6), "br")
    W.put("core", lathe(t + a * .02 * k, a, [(0, .01), (.03 * k, .036 * k), (.08 * k, .046 * k), (.13 * k, .032 * k), (.155 * k, .003)], w, 12), "sap")
    for i in range(8): creep(W, f"rt{i}", "br" if i % 2 else "br2", np.array([.05 * (i - 3.5), .12, W.shz + .03]) * [1, 1, 1], (.4 * (i - 3.5), -.4 if i % 2 else .5, -.7), 12, .05, .012, .046, on=W.tor)
    leaves(W, "ms", W.b.sh["l"] + np.array([0, 0, .11]) * k, 6, .11, "clavicle_l"); leaves(W, "ms", W.b.sh["r"] + np.array([0, 0, .11]) * k, 6, .11, "clavicle_r")
    for i in range(4): o = np.array([.03 * (i - 1.5) * k, -W.hull(0, W.waist) - .05 * k, W.waist - .05 * k]); W.put(f"cnd{i}", lathe(o, (0, 0, -1), [(0, .006), (.02 * k, .014 * k), (.06 * k, .016 * k), (.085 * k, .004)], W.one("pelvis"), 8), "bn")
add("blightcaller", h=2.12, body=dict(sex="male", muscle=-.5, weight=-.9, old=.8), shape={AR + "lowerarm-length-incr": .7}, dress=blightcaller, idle="Idle_Loop", bend=12, over=caller_over, attacks=simple(Attack1=(1.4, [(.8, ("OverhandThrow", 6, 16, 22))]), Special=(1.6, [(1.0, OV)]), Cast=(2.2, [(1.6, ("Spell_Simple_Idle_Loop", 0, 10, 20))])), who="blightcaller", glow=2.6)


def root_husk(W):
    k = W.k; dyes(rg=("#5b5236", "linen"), rg2=("#3f3826", "wool"), br=("#54402b", "wood"), br2=("#33261b", "wood"), ms=("#5a7430", "wool"), lt=("#33251a", "leather")); glow("sap", (1., .55, .14)); surfaces.SURF["skn"] = dict(a=(.12, .095, .06), b=(.055, .042, .028), r=.72, grain=46, gd=.0011)
    W.trousers("rg2", 1.2); W.feet(k) if False else None; W.boots("br2", W.az + .16 * k, straps=0); W.sleeves("rg", 1.0, 1.3, only="l"); W.torso("rg", .012, .0, .14, folds=1.6); W.skirt("sk", "rg", W.kz + .10 * k, flare=.08, folds=9, depth=.016, tear=.35); W.belt("lt", .018); b = W.b; W.put("arm_r", b.clip(b.arm["r"] - .16), "skn", .22); W.put("hand_l", b.clip(np.where(b.arm["l"] > .5, b.X[:, 3] - .9, -1)), "skn", .22); W.put("face", b.clip(np.where(b.head + b.neck > .3, 1., np.where(np.abs(b.P[:, 0]) < .13 * k, b.P[:, 2] - W.nz + .16 * k, -1.))), "skn", .22); eyes(W, "sap", .0080, .965)
    for i in range(16): st = b.sh["r"] + W.rng.normal(0, .05, 3) * k; creep(W, f"ra{i}", "br" if i % 3 else "br2", st, (-.5 + .3 * W.rng.normal(), W.rng.normal() * .6, -.8 if i % 2 else .5), 15, .048, .017, .012)
    for i in range(12): creep(W, f"rb{i}", "br2" if i % 3 else "br", np.array([W.rng.uniform(-.12, .12), W.rng.choice([-.2, .2]), W.waist + W.rng.uniform(0, .3)]) * [k, k, 1], (W.rng.normal(), 0, W.rng.choice([-1, 1])), 14, .05, .012, .018, on=W.tor)
    for i in range(6): creep(W, f"rl{i}", "br", np.array([W.rng.choice([-.1, .1]) * k, -.1, W.az + .05]), (W.rng.normal() * .4, W.rng.normal() * .4, 1), 12, .05, .013, .022)
    for i in range(9): q = TAU * i / 9; d = np.array([math.sin(q) * .5, .15 + math.cos(q) * .4, 1.]); o = W.hc + np.array([math.sin(q) * .055, .01 + math.cos(q) * .06, .055]) * k; L = W.rng.uniform(.10, .24) * k; W.put(f"cr{i}", tube([o, o + d * L * .5, o + d * L + W.rng.normal(0, .02, 3)], np.array([.015, .010, .001]) * k, W.one("head"), 6), "br")
    c, a, n, f = W.grip["r"]; w = W.one("hand_r"); W.put("club", tube([c - a * .10 * k, c + a * .18 * k, c + a * .42 * k + f * .02 * k, c + a * .70 * k + f * .08 * k, c + a * .92 * k + f * .20 * k], np.array([.022, .030, .046, .034, .002]) * k, w, 9, .55, up=f), "br"); [W.put(f"th{i}", lathe(c + a * (.32 + .08 * i) * k + f * (.02 + .012 * i) * k, f * (1 if i % 2 else -1) + a * .5, [(-.02 * k, .012 * k), (.02 * k, .012 * k), (.10 * k, .001)], w, 6), "br2") for i in range(6)]
    leaves(W, "ms", b.sh["l"] + np.array([0, .02, .06]) * k, 7, .08, "clavicle_l"); shards(W, "co", "sap", np.array([.05 * k, -W.hull(.2, W.shz - .12 * k) - .012 * k, W.shz - .13 * k]), (.2, -1, 0), "spine_03", 5, .035, .014, .9)
add("root_husk", h=2.02, body=dict(sex="male", muscle=.2, weight=-.5, old=.4), shape={AR + "lowerarm-length-incr": .8, AR + "upperarm-length-incr": .4}, dress=root_husk, idle="Zombie_Idle_Loop", walk="Zombie_Walk_Fwd_Loop", run="Zombie_Walk_Fwd_Loop", bend=8, attacks=duel(1.5, .75), who="root_husk", glow=2.8)


def hunter_hat(W):
    """A trapper's broad hat, sweat-dark and bent out of true, with a jay's feathers and the last thing it caught in the band."""
    k = W.k; c = W.hc + np.array([0, .008, .070]) * k; ax = np.array([.05, .16, 1.]); w = W.one("head"); bend = lambda a, i: (1 + .10 * math.sin(2 * a + .7) + .05 * math.sin(5 * a)) if i in (1, 2, 3) else 1 + .03 * math.sin(3 * a)
    rx = W.hr[0]; W.put("hat", lathe(c, ax, [(.0, rx + .010 * k), (-.022 * k, .205 * k), (-.014 * k, .210 * k), (-.002 * k, .160 * k), (.012 * k, rx + .024 * k), (.050 * k, rx + .020 * k), (.090 * k, rx + .006 * k), (.106 * k, rx - .020 * k), (.092 * k, .012 * k)], w, 40, warp=bend), "st")
    W.put("hatband", lathe(c + np.array([0, .003, .018]) * k, ax, [(0, rx + .020 * k), (.002 * k, rx + .031 * k), (.020 * k, rx + .029 * k), (.022 * k, rx + .018 * k)], w, 36), "bt")
    for i in range(3): W.put(f"plume{i}", blade(c + np.array([.088, .02 + .012 * i, .03]) * k, (.45, .9 - .1 * i, .75 + .22 * i), (0, .5, -.6), (.19 - .03 * i) * k, .014 * k, .0012, w, .5, .12, 10, .15), "ck" if i % 2 else "fur")
    for i in range(5): a = -.55 + .27 * i; o = c + np.array([math.sin(a) * (rx + .030 * k), -math.cos(a) * (rx + .030 * k), .030 * k]); W.put(f"fang{i}", lathe(o, (math.sin(a) * .4, -math.cos(a) * .4, -1), [(0, .0045 * k), (.010 * k, .0060 * k), (.036 * k, .0006)], w, 6), "bn")
def poacher(W):
    k = W.k; dyes(cl=("#6a5c3c", "linen"), jer=("#3e2c1c", "leather"), leg=("#33301f", "wool"), bt=("#2a1e15", "leather"), st=("#5a3a20", "leather"), ck=("#3a3f26", "wool"), sc=("#6a2a1c", "wool"), fur=("#6b5a42", "wool"), iron=("#5a5c5e", "metal"), wood=("#4a3420", "wood"), bn=("#a89a7a", "bone"))
    W.trousers("leg"); W.boots("bt", strap="st", cuff="fur", straps=3); W.sleeves("cl", 1.5, 1.1); W.torso("cl", .011, .01, .05); W.torso("jer", .019, .0, .14, name="jer", trim="st", folds=.6); W.skirt("tl", "jer", W.pz - .18 * k, gap=.018, flare=.06, folds=6, tear=.06, trim="st"); W.belt("st", .026, gap=.028, buck="iron"); W.hands("skin_body", 1.4); W.vambrace("l", "st", "bt", 1.2, 1.86, None, True); W.vambrace("r", "st", "bt", 1.2, 1.86, None, True); W.gloves("bt", 1.86, None); W.cloak("ck", W.kz - .05 * k, .33, .13, tear=.16); hunter_hat(W) if W.v2 else W.hood("ck", .022, .030, "void", (.068, .105), .04); W.scarf("sc", 1.0, 1.0 if W.v2 else .9, .15); W.scarf("fur", 1.6, .7, 0, name="furm", drop=1.4); rope(W, "hemp", 1); W.satchel("st", "bt", "fur", -1)
    c, a, n, f = W.shaft("wood", .30 * k, .14 * k, .015); w = W.one("hand_r"); t = W.tip; W.put("bill", tube([t - a * .04 * k, t + a * .10 * k, t + a * .22 * k + f * .02 * k, t + a * .28 * k + f * .10 * k, t + a * .22 * k + f * .19 * k, t + a * .14 * k + f * .20 * k], np.array([.020, .026, .030, .026, .014, .001]) * k, w, 8, .16, up=n), "iron"); [W.put(f"tie{j}", lathe(t - a * (.05 - .02 * j) * k, a, [(0, .015 * k), (.002, .021 * k), (.014 * k, .021 * k), (.016 * k, .015 * k)], w, 10), "hemp") for j in range(4)]; q_ = np.linspace(-.5, .5, 7)
    for i, x in enumerate(q_): p, n_, w_ = W.near(W.tor, np.array([x * .24 * k, -.4, W.shz - (.02 + .05 * (1 - 4 * x * x)) * k])); W.put(f"tooth{i}", lathe(p + n_ * .034 * k, (x * .4, -.1, -1), [(0, .006 * k), (.012 * k, .008 * k), (.05 * k, .0008)], w_, 6), "bn")
add("poacher", h=1.86, head=True, body=dict(sex="male", muscle=.4, weight=-.2, old=.35), seed=151, skin=dict(base="middleage_caucasian_male", tint=(.74, .60, .50), red=.25, beard=1.1, scars=True), hair=(None, "shadow"), haircol="#2a1c12", eyes="grey", brows=4, dress=poacher, bend=6, attacks=duel(1.5, .75), who="poacher")
_pm = CAST["poacher"]["move"]
def poacher_move(M, SP): _pm(M, SP); M.load(["Idle_Talking_Loop"]); M.clip("Talk", [(0, "Idle_Talking_Loop", 0), (2.9, "Idle_Talking_Loop", 87)], lambda p, t: M.fist(M.stand(p), "r"), step=2)
CAST["poacher"]["move"] = poacher_move
_hm = CAST["root_husk"]["move"]
def husk_move(M, SP): _hm(M, SP); M.clip("Talk", [(0, "Zombie_Idle_Loop", 0), (2., "Zombie_Idle_Loop", 40)], lambda p, t: M.fist(p, "r"), step=2)
CAST["root_husk"]["move"] = husk_move


# the scavenger shade: what is left of a looter, wearing what it took. Nothing in the hood, no two plates from one suit
def shade(W):
    k = W.k; dyes(rg=("#25212a", "wool"), rg2=("#38302f", "wool"), lt=("#3a2a1f", "leather"), pl=("#4c4d52", "metal"), rs=("#5f4433", "metal"), br=("#7a5c34", "metal"), hemp=("#6f6046", "wool"), red=("#4a191b", "wool")); glow("vio", (.62, .28, 1.)); glow("crk", (.45, .18, .85), "veins", (.055, .05, .075), vs=18); surfaces.SURF["dead"] = dict(a=(.055, .05, .075), b=(.03, .025, .045), r=.4)
    stump(W, "void"); W.trousers("rg"); W.boots("lt", strap="hemp", cuff="rg2", straps=3); W.sleeves("rg", 1.7, 1.2); W.torso("rg", .013, .02, .06, folds=1.); W.torso("lt", .021, .0, .14, name="jer", trim="hemp", folds=.6); W.skirt("u", "rg", W.kz - .10 * k, flare=.08, folds=10, depth=.014, tear=.34); W.skirt("o", "rg2", W.kz + .06 * k, a0=.5, a1=TAU - .5, gap=.036, flare=.09, folds=8, depth=.012, tear=.30); W.belt("lt", .028, gap=.036, buck="br"); W.sash("red", 1, .5)
    W.pauldron("l", "pl", "br", 1.25, 3, flare=.08); W.vambrace("r", "rs", "br", full=True); W.vambrace("l", "lt", "hemp", 1.2, 1.86, None, True); W.greave("r", "rs", "br"); W.hands("crk", 1.4); talons(W, "dead", .045); W.scarf("rg2", 1.7, .85, 0, drop=1.5); W.hood("rg", .032, .045, "void", (.076, .120), .08); eyes(W, "vio", .0085, .92, .0, .030); W.cloak("rg", W.kz - .12 * k, .32, .14, tear=.34); rope(W, "hemp", -1); W.satchel("lt", "hemp", "br", 1)
    W.sword("rs", "br", "lt", .86 * k, .030 * k, cross=.09 * k, hilt=.17 * k, pommel=.020 * k, tip=.10, glow="vio"); shards(W, "cx", "crk", W.b.sh["r"] + np.array([0, .04, .06]) * k, (-.4, .6, 1), "clavicle_r", 6, .15, .015)
    for i in range(3): x = (-.10 + .055 * i) * k; p_, n_, w_ = W.near(W.tor, np.array([x, -.4, W.waist + .01 * k])); W.put(f"loot{i}", lathe(p_ + n_ * .05 * k, (0, .3, -1), [(0, .006 * k), (.01 * k, .020 * k), (.05 * k, .024 * k), (.09 * k, .016 * k), (.10 * k, .004 * k)], w_, 9), "br" if i != 1 else "pl")
add("shade", h=1.88, body=dict(sex="male", muscle=-.1, weight=-.7, old=.3), dress=shade, bend=13, attacks=duel(1.5, .75), who="shade", glow=2.8)


# ================================================================================================ Aetherion
def scythe_over(M, p, t, name): return p
def hollow_acolyte(W):
    k = W.k; dyes(rb=("#b8ad92", "silk"), rb2=("#8c8168", "silk"), nv=("#1b2038", "wool"), tr=("#8a6a30", "silk"), gold=("#8f6d34", "metal"), wood=("#2b2420", "wood"), st=("#3a3a44", "metal")); glow("vio", (.62, .28, 1.)); glow("crk", (.45, .18, .85), "veins", (.055, .05, .075), vs=18); surfaces.SURF["dead"] = dict(a=(.055, .05, .075), b=(.03, .025, .045), r=.4)
    stump(W, "void"); W.boots("nv", W.az + .08 * k, straps=0); W.sleeves("nv", 1.88, .7); W.torso("rb", .013, .02, .05, folds=1.); W.sleeves("rb", 1.62, 1.2, .20, trim="tr", tag="o"); W.skirt("u", "nv", W.az, flare=.11, folds=12, depth=.016, tear=.12); W.skirt("o", "rb", W.az + .06 * k, a0=.32, a1=TAU - .32, flare=.15, folds=11, depth=.02, tear=.20, trim=None, orn=("star", -.6, 1.6, .0, .42)); W.skirt("pn", "nv", W.kz - .24 * k, a0=-.24, a1=.24, gap=.036, flare=.06, folds=1, depth=.002, trim="tr", orn=("star", .05, .95, .30, .72)); W.belt("tr", .030, gap=.034, buck="gold"); W.sash("tr", 1, .6); W.scarf("nv", 1.85, .8, 0, drop=1.7, trim="tr"); W.hood("rb", .034, .045, "void", (.078, .130), .07); eyes(W, "vio", .0085, .92, .0, .030); W.hands("crk", 1.5); talons(W, "dead", .055); W.halo("gold", .27, .10, .07, 12, .009, 1.1); necklace(W, "gold", .115, .22, .034)
    W.cloak("rb2", W.az + .16 * k, .33, .16, tear=.25); W.shaft("wood", 1.02 * k, .92 * k, .0155); c, a, n, f = W.grip["r"]; t = W.tip; w = W.one("hand_r"); P = [t + f * .05 * k, t - f * .06 * k + a * .05 * k, t - f * .22 * k + a * .09 * k, t - f * .40 * k + a * .06 * k, t - f * .55 * k - a * .04 * k, t - f * .64 * k - a * .17 * k]; W.put("scy", tube(P, np.array([.020, .038, .046, .038, .022, .001]) * k, w, 8, .16, up=n), "st"); W.put("scg", tube([p_ - a * .012 * k for p_ in P[1:]], np.array([.006, .008, .008, .006, .001]) * k, w, 6), "vio"); W.put("sch", lathe(t - a * .07 * k, a, [(0, .018 * k), (.006, .030 * k), (.05 * k, .022 * k), (.10 * k, .032 * k), (.13 * k, .008 * k)], w, 14), "gold")
    shards(W, "cx", "crk", W.hc + np.array([-.04, .09, .10]) * k, (-.4, .5, 1), "head", 6, .13, .015); shards(W, "cy", "crk", W.b.sh["l"] + np.array([0, .03, .09]) * k, (.5, .5, 1), "clavicle_l", 6, .18, .018)
add("hollow_acolyte", h=2.16, body=dict(sex="male", muscle=-.3, weight=-.8, old=.4), dress=hollow_acolyte, two=-.34, bend=8, attacks=simple(Attack1=(1.7, [(.6, A_), (1.0, B_)]), Attack2=(1.4, [(.8, A_)]), Special=(1.6, [(.95, ("Spell_Simple_Shoot", 0, 5, 9))]), Cast=(1.2, [(.5, OV)])), who="hollow_acolyte", glow=2.6)


def captain_attacks(M, post):
    simple(Attack1=(2.4, [(.62, A_), (1.05, B_), (1.6, OV)]), Attack2=(1.8, [(.85, TH)]), Special=(1.0, [(.34, B_)]))(M, post)
    n = len(M.C["NinjaJump_Start"]); m = len(M.C["NinjaJump_Land"])
    M.clip("Leap", [(0, *SW), (.42, "Sword_Attack", 2), (.70, "Sword_Attack", 5), (.95, "Sword_Attack", 7), (1.05, "Sword_Attack", 13), (1.2, "Sword_Attack", 17), (1.6, "Sword_Attack", 18), (2.2, *SW)], lambda p, t: (M.turn(p, "spine_01", (1, 0, 0), -14 * math.exp(-((t - .8) / .18) ** 2)), post(p, t, "Leap"))[1]); STRIKE["oathbound_captain"]["Leap"] = round(1.05 / 2.2, 4)
    M.clip("Cast", [(0, *SW), (.8, "Sword_Attack", 5), (1.4, "Sword_Attack", 6), (2.0, *SW)], lambda p, t: post(p, t, "Cast"), step=2); STRIKE["oathbound_captain"]["Cast"] = .7
def oathbound_captain(W):
    k = W.k; dyes(pl=("#747370", "metal"), go=("#8f6d30", "metal"), bl=("#1c2c5a", "wool"), mail=("#4c4e54", "metal"), lt=("#2c2018", "leather"), leg=("#22252f", "wool"), iv=("#c2b690", "silk")); glow("lt_", (1., .74, .34))
    stump(W, "void"); W.trousers("mail"); W.boots("lt", strap="lt"); W.sleeves("mail", 1.9, .7); W.torso("mail", .012, .02, .0, folds=.2); W.skirt("ms", "mail", W.pz - .20 * k, flare=.05, folds=9, depth=.008); tabard(W, "bl", W.az + .20 * k, .46, "go", ("star", .05, .95, .15, .62), .03)
    def on(o): x_, y_ = OUV("sun", .5 + o.P[:, 0] / (.26 * k), (o.P[:, 2] - W.waist - .16 * k) / (.26 * k)); m = (o.P[:, 1] < 0) & (np.abs(o.P[:, 0]) < .13 * k) & (o.P[:, 2] > W.waist + .16 * k) & (o.P[:, 2] < W.waist + .42 * k); return np.stack([x_ * m, y_ * m], 1)
    W.cuirass("pl", "go", .026, .02, .014, orn=on); W.faulds("pl", "go", 4, gap=.044); W.belt("lt", .026, gap=.056, buck="go"); W.tassets("pl", "go", W.pz - .24 * k, .38, .78, gap=.056, orn=("plate", 0, 1, 0, 1)); W.pauldron("l", "pl", "go", 1.40, 4, flare=.10); W.pauldron("r", "pl", "go", 1.25, 4, flare=.06); W.vambrace("l", "pl", "go", full=True); W.vambrace("r", "pl", "go", full=True); W.gloves("lt", 1.72, "pl"); W.greave("l", "pl", "go"); W.greave("r", "pl", "go"); W.helm("pl", "go", "tower" if W.v2 else "great", glow="lt_", room=.020); W.scarf("bl", 1.0, .55, 0); W.cloak("bl", W.az + .10 * k, .34, .18, tear=.07, trim="go", orn=("star", .12, .88, .38, .82))
    for sg in (-1, 1):
        for i in range(0 if W.v2 else 4): d = np.array([sg * (.30 + .10 * i), .55 + .20 * i, 1. - .16 * i]); d /= np.linalg.norm(d); W.put(f"wing{sg}{i}", blade(W.hc + np.array([sg * .092, .01 + .012 * i, .035 - .012 * i]) * k, d, np.cross(d, [sg, 0, 0]), (.25 - .035 * i) * k, .018 * k, .005 * k, W.one("head"), .6, 0, 8, .10), "go")
    W.sword("pl", "go", "lt", 1.25 * k, .036 * k, cross=.16 * k, hilt=.27 * k, pommel=.030 * k, tip=.12, glow="lt_");
    if W.v2:          # the star of the watch stands behind the helm; a cross of gold closes the face
        W.halo("go", .235, .125, .055, 14, .0085); z0 = W.ez + .004 * k; y0 = W.hc[1] - W.hr[1] - .052 * k
        W.put("face_v", blade((0, y0 + .006 * k, z0 + .115 * k), (0, .02, -1), (1, 0, 0), .245 * k, .013 * k, .007 * k, W.one("head"), .35), "go")
        for sg in (-1, 1): W.put(f"face_h{sg}", blade((0, y0 + .006 * k, z0 + .022 * k), (sg, .55, .10), (0, 0, 1), .105 * k, .010 * k, .005 * k, W.one("head"), .5), "go")
        for i in range(8): a = TAU * i / 8 + .2; d = np.array([math.sin(a), -math.cos(a), 0]); W.put(f"cren{i}", blade(W.hc + d * np.array([W.hr[0] + .018 * k, W.hr[1] + .020 * k, 0]) + np.array([0, 0, .135 * k]), (0, 0, 1), np.cross(d, [0, 0, 1]), .062 * k, .020 * k, .005 * k, W.one("head"), .7), "go")
    g = W.tor.push(.034 * k).clip(.016 * k - np.abs(W.tor.P[:, 2] - W.nz + .055 * k)); W.put("gorget", g.thick(.006 * k), "go", .5)
add("oathbound_captain", h=2.30, body=dict(muscle=.8, weight=.1), dress=oathbound_captain, two=-.13, block=True, attacks=captain_attacks, who="oathbound_captain", glow=2.0)


def write_strikes(who, out):
    import json
    if who in STRIKE: json.dump(STRIKE[who], open(f"{out}/{who}.strike.json", "w"))

for _n in ("hollowed_knight", "frostbound_archer", "oathbound_captain", "oathbroken", "poacher"):
    def _w(f):
        def g(W): W.v2 = True; return f(W)
        return g
    CAST[_n + "_v2"] = {**CAST[_n], "dress": _w(CAST[_n]["dress"])}
CAST["frostbound_archer_v2"].update(hair=("cards", dict(length=1.5, sides=.2)), haircol="#7e898f")
