"""The people and foes of the Frostbound Expanse and the Hollow Depths. Built by cast.py like everyone else.
The Memory Warden follows docs/briefs/ref_a.jpg, panel 7: a crowned helm with one blue slit, dark carved plate, ice for shoulders, a glaive of ice."""
import sys
R = sys.modules.get("roster") or sys.modules["__main__"]
from roster import *
from roster import CAST, dyes, palm_hand, staff, necklace, crop, gown, worker, scholar, SKN, MC, FC, MA, FA, YF, YM, OF, OM
from roster import add as folk_add
import roster_foes as F
import roster_far as RF
from roster_foes import glow, creep, shards, stump, talons, tabard, simple, strike_clip, foe, captain_attacks, wraith_over, A_, B_, C_, H1, H2, H3, OV, TH, PU, SHT, SW
from roster_far import foe_add, stone, leap
import surfaces

COLD = dict(pl=("#4a5866", "metal"), pl2=("#2a333f", "metal"), rim=("#8fa3b4", "metal"), gold=("#8c7a4e", "metal"), mail=("#20272f", "metal"), lt=("#20242a", "leather"), leg=("#1c222a", "wool"), cl=("#24405e", "silk"), cl2=("#16283e", "silk"), pale=("#8ea2b4", "silk"), fur=("#aab4bc", "wool"))
def ice_skin():
    surfaces.SURF["ice"] = dict(a=(.34, .58, .74), b=(.12, .30, .48), r=.12, glow=("all", (.04, .15, .26))); surfaces.SURF["ice2"] = dict(a=(.50, .72, .84), b=(.22, .42, .58), r=.16, glow=("all", (.02, .06, .10)))
    surfaces.SURF["frozen"] = dict(a=(.26, .34, .42), b=(.10, .16, .23), r=.36, grain=20, gd=.0006); glow("ey", (.30, .78, 1.)); glow("rune", (.16, .55, 1.), "veins", (.10, .15, .21), vs=13)
def spikes(W, name, mat, at, dirs, bone, L, r, seg=6):
    """Placed one by one: ice that grew, not ice that was thrown."""
    k = W.k; w = W.one(bone) if isinstance(bone, str) else bone
    for i, (d, l) in enumerate(dirs):
        d = np.asarray(d, float); d /= np.linalg.norm(d); o = np.asarray(at, float) + W.rng.normal(0, .014, 3) * k; q = l * L * k; W.put(f"{name}{i}", lathe(o, d, [(-.05 * k, r * k * .7), (q * .12, r * k), (q * .62, r * k * .74), (q * .86, r * k * .30), (q, .0006)], w, seg), mat)
def shoulder_ice(W, q, size, n, mat="ice", L=.26):
    k = W.k; sg = 1 if q == "l" else -1; C = W.b.sh[q]; w = W.mix({"clavicle_" + q: .55, "upperarm_" + q: .45}); ds = []
    for i in range(n): a = -1.0 + 2.0 * i / max(1, n - 1); ds.append(((sg * (.55 + .25 * math.cos(a)), a * .75, .9 - .3 * abs(a)), 1. - .38 * abs(a) + W.rng.uniform(-.12, .12)))
    spikes(W, "ice_" + q, mat, C + np.array([sg * .05, .01, .085]) * k * size, ds, w, L * size, .030 * size)
def glaive(W, wood, metal, icem, up=1.05, down=.95, L=.62, w=.075):
    k = W.k; c, a, n, f = W.shaft(wood, up * k, down * k, .0175); t = W.tip; h = W.one("hand_r")
    W.put("gl_s", lathe(t - a * .14 * k, a, [(0, .018 * k), (.01 * k, .030 * k), (.05 * k, .024 * k), (.12 * k, .034 * k), (.18 * k, .018 * k)], h, 14), metal); W.put("gl_b", blade(t, a, f, L * k, w * k, .014 * k, h, .34, .0, 18, .10), icem); W.put("gl_c", blade(t + a * .02 * k, a, f, L * .72 * k, w * .26 * k, .019 * k, h, .5, .0, 12, .10), "ey")
    for sg, l in ((1, .20), (-1, .30)): W.put(f"gl_h{sg}", blade(t + a * .05 * k, f * sg * .9 + a * .35, a, l * k, .030 * k, .008 * k, h, .8, 0, 8, .3), icem)
    for i in range(5): W.put(f"gl_i{i}", lathe(t + a * (.02 + .05 * i) * k, f * (1 if i % 2 else -1) * .7 + n * W.rng.normal(0, .5) + a * .5, [(-.01, .010 * k), (.02 * k, .012 * k), (W.rng.uniform(.06, .13) * k, .0005)], h, 5), icem)
    W.put("gl_p", lathe(W.butt, -a, [(-.02 * k, .018 * k), (.01 * k, .026 * k), (.16 * k, .001)], h, 8), metal); return t
def crown(W, mat, n=9, L=.17, gem=None, spread=.35, wob=.0, band=True, hz=.050):
    k = W.k; hd = W.one("head"); hr = W.hr
    if band: W.put("cband", lathe(W.hc + np.array([0, .002, hz]) * k, (0, -.06, 1), [(0, hr[0] + .018 * k), (.001, hr[0] + .036 * k), (.030 * k, hr[0] + .038 * k), (.031 * k, hr[0] + .018 * k)], hd, 36, warp=lambda a, i: 1 + .14 * abs(math.sin(a)) ** 2), mat)
    for i in range(n):
        q = TAU * i / n; l = L * (1.25 if i == 0 else 1.0 if i % 2 == 0 else .62) * (1 + wob * W.rng.uniform(-1, .4)); o = W.hc + np.array([math.sin(q) * (hr[0] + .026 * k) / k, -math.cos(q) * (hr[1] + .030 * k) / k, hz + .015]) * k; d = np.array([math.sin(q) * spread, -math.cos(q) * spread, 1.]); W.put(f"cw{i}", blade(o, d, np.cross(d, [math.sin(q), -math.cos(q), 0]), l * k, .021 * k, .006 * k, hd, .75, .0), mat)
    if gem: stone(W, "gemc", W.hc + np.array([0, -(hr[1] + .044 * k) / k, hz + .016]) * k, (0, -1, .08), .021 * k, hd, mat, gem, tall=1.6)
def carved(W, name="sun", z=.14, s_=.24):
    k = W.k
    def on(o): x_, y_ = OUV(name, .5 + o.P[:, 0] / (s_ * k), (o.P[:, 2] - W.waist - z * k) / (s_ * k)); m = (o.P[:, 1] < 0) & (np.abs(o.P[:, 0]) < s_ * .5 * k) & (o.P[:, 2] > W.waist + z * k) & (o.P[:, 2] < W.waist + (z + s_) * k); return np.stack([x_ * m, y_ * m], 1)
    return on


# ================================================================================================ the Frostbound Expanse
def frost_sentinel(W):
    """Palace guard. Put at a door nine hundred winters ago; the frost took the order for a kindness and has held them to it."""
    k = W.k; dyes(**COLD); ice_skin(); stump(W, "void"); W.trousers("leg"); W.boots("lt", strap="lt", buck="rim", cuff="lt"); W.sleeves("mail", 1.88, .9); W.torso("mail", .012, .01, .0, folds=.2); W.skirt("ms", "mail", W.pz - .24 * k, flare=.05, folds=9, depth=.008); tabard(W, "cl", W.az + .24 * k, .42, "rim", ("star", .05, .95, .15, .62), .16)
    W.cuirass("pl", "rim", .030, .02, .016, ribs=2, orn=carved(W)); W.faulds("pl", "rim", 5, gap=.048); W.belt("lt", .030, gap=.060, buck="gold"); W.tassets("pl", "rim", W.pz - .30 * k, .44, .80, gap=.062, orn=("plate", 0, 1, 0, 1)); W.pauldron("l", "pl", "rim", 1.65, 5, flare=.14); W.pauldron("r", "pl", "rim", 1.35, 4, flare=.08); W.vambrace("l", "pl", "rim", full=True); W.vambrace("r", "pl", "rim", full=True); W.gloves("lt", 1.72, "pl"); W.greave("l", "pl", "rim"); W.greave("r", "pl", "rim")
    W.helm("pl", "rim", "tower", glow="ey", room=.022); W.scarf("fur", 1.7, .60, 0, drop=1.5); W.cloak("cl2", W.az + .08 * k, .36, .16, tear=.22, trim="rim")
    for i in range(5): q = (i - 2) * .34; d = np.array([math.sin(q) * .5, .0, 1.]); W.put(f"cr{i}", blade(W.hc + np.array([math.sin(q) * .085, .0, .125]) * k, d, (1, 0, 0), (.17 - .035 * abs(i - 2)) * k, .020 * k, .006 * k, W.one("head"), .6), "rim")
    W.shield("pl2", "rim", "gold", .36, .62, "l", "star", .8); shoulder_ice(W, "l", 1.15, 6); glaive(W, "lt", "rim", "ice", .62, .60, .46, .056)
    p = W.b.wr["l"]; spikes(W, "shi", "ice", p + np.array([.10, -.10, -.02]) * k, [((.5, -.2, .9), 1.), ((.9, -.1, .4), .8), ((.6, -.4, -.9), 1.1), ((.2, -.7, .5), .5), ((.9, .1, -.5), .7)], "lowerarm_l", .22, .024)
    for i in range(10): a = W.rng.uniform(-2.7, 2.7); shards(W, f"hem{i}_", "ice2", np.array([math.sin(a), -math.cos(a), 0]) * (W.hull(a, W.pz) + .06 * k) + np.array([0, 0, W.waist - .10 * k]), (0, 0, -1), "pelvis", 1, .15, .010, .1)
foe_add("frost_sentinel", h=2.30, body=dict(muscle=.7, weight=.2), dress=frost_sentinel, shield=True, block=True, bend=2, slow=1.25, glow=2.6, attacks=simple(Attack1=(1.9, [(.78, A_), (1.24, C_)]), Attack2=(1.7, [(.95, TH)]), Special=(1.5, [(.72, ("Shield_OneShot", 4, 12, 18))])))


def memory_shade(W):
    """What is left when a face has been forgotten: the coat, the hands, and a glass that shows whoever is looking."""
    k = W.k; dyes(co=("#5b6f86", "silk"), co2=("#38495e", "silk"), li=("#a9b8c6", "silk"), si=("#94a2ae", "metal")); ice_skin(); surfaces.SURF["glass_"] = dict(a=(.55, .74, .86), b=(.30, .52, .70), r=.06, glow=("all", (.10, .26, .40))); surfaces.SURF["dead"] = dict(a=(.36, .46, .56), b=(.16, .24, .34), r=.42, glow=("all", (.01, .03, .06)))
    stump(W, "void"); W.sleeves("li", 1.70, 1.2, .10); W.torso("li", .010, .03, .10, folds=.8); W.torso("co", .020, .01, .30, name="over", wide=1.1, trim="si"); W.sleeves("co", 1.45, 1.5, .16, trim="si", tag="o"); W.skirt("s1", "co2", .10 * k, flare=.12, folds=13, depth=.02, tear=.72, follow=.5); W.skirt("s2", "co", .30 * k, a0=.45, a1=TAU - .45, gap=.022, flare=.15, folds=11, depth=.024, tear=.75, follow=.45, trim="si"); W.belt("si", .018, gap=.030); W.hood("co2", .028, .012, "void", (.076, .120), .04); W.hands("dead", 1.6); W.scarf("li", 1.1, .7, .5); W.cloak("co2", .20 * k, .30, .16, tear=.8, depth=.02)
    c = W.hc + np.array([0, -W.hr[1] / k - .012, -.012]) * k; hd = W.one("head")
    W.put("mirror", lathe(c, (0, -1, 0), [(-.02 * k, .058 * k), (.002 * k, .066 * k), (.010 * k, .060 * k), (.016 * k, .030 * k), (.018 * k, .0004)], hd, 30, warp=lambda a, i: 1 + .42 * abs(math.sin(a)) ** 2), "glass_"); W.put("mrim", tube([c + np.array([math.cos(q) * .068, -.004, math.sin(q) * .096]) * k for q in np.linspace(0, TAU, 33)], .0055 * k, hd, 7), "si")
    for i in range(6): q = -.9 + .36 * i; W.put(f"mk{i}", tube([c + np.array([-.045 + .02 * i, -.018, .07 - .01 * i]) * k, c + np.array([-.035 + .017 * i, -.020, .0]) * k, c + np.array([-.05 + .021 * i, -.018, -.075]) * k], .0010 * k, hd, 4), "ey") if i in (1, 4) else None
foe_add("memory_shade", h=1.96, body=dict(muscle=-.2, weight=-.6), dress=memory_shade, hold=False, idle="Idle_Loop", walk="Walk_Formal_Loop", run="Jog_Fwd_Loop", glow=2.4, attacks=simple(Attack1=(1.4, [(.50, A_), (.86, B_)]), Attack2=(1.5, [(.80, SHT)]), Special=(1.9, [(.9, ("Spell_Simple_Enter", 2, 10, 15))])))
CAST["memory_shade"]["move"] = lambda M, SP: (M.load(["Walk_Formal_Loop"]), foe(M, SP))[1]


def crystalbound(W):
    """One of the Sanctum's cutters. It went on growing after the singing stopped, and there was nowhere else for it to grow."""
    k = W.k; dyes(**{**COLD, "ap": ("#3a3f48", "leather"), "sh": ("#5a6470", "linen"), "iron": ("#4a525c", "metal")}); ice_skin(); surfaces.SURF["vio"] = dict(a=(.40, .30, .70), b=(.18, .12, .40), r=.12, glow=("all", (.10, .04, .28)))
    stump(W, "void"); W.trousers("leg", 1.5); W.boots("lt", strap="ap", buck="iron", cuff="ap", straps=3, loose=.01); W.sleeves("sh", 1.3, 1.5); W.torso("sh", .016, .01, .10, folds=1.4); W.apron("ap", W.kz - .16 * k, .95, True, "lt"); W.belt("lt", .036, gap=.036, buck="iron"); W.hands("frozen", 1.25); W.hood("ap", .024, .020, "void", (.070, .105), .02); W.wraps("sh")
    for sg in (-1, 1): W.put(f"eye{sg}", lathe(W.hc + np.array([sg * .030, -.088, .0]) * k, (0, -1, 0), [(-.004 * k, .002), (0, .008 * k), (.004 * k, .002)], W.one("head"), 9), "ey")
    bk = W.hull(math.pi, W.shz - .14 * k); at = np.array([.04 * k, bk * .72, W.shz - .06 * k]); spikes(W, "bk", "ice", at, [((.10, .55, 1.0), 1.25), ((.50, .60, .9), 1.0), ((-.45, .75, .8), .85), ((.85, .35, .7), .9), ((.15, 1.0, .35), .8), ((-.8, .55, .45), .6), ((.45, 1.0, .1), .7), ((-.2, .95, -.2), .5)], "spine_03", .50, .058)
    spikes(W, "bv", "vio", at + np.array([-.08, .0, -.10]) * k, [((-.4, .8, .7), .8), ((.1, 1., .7), .7), ((-.7, .6, .2), .6), ((.3, .9, -.1), .5)], "spine_03", .42, .046); shoulder_ice(W, "l", 1.7, 5, "ice", .22)
    # the right arm is a hammer of it from the elbow down
    e, h = W.b.el["r"], W.b.wr["r"]; ax = (h - e) / np.linalg.norm(h - e); wr = W.one("hand_r"); wl = W.one("lowerarm_r")
    W.put("fist", lathe(e + ax * .06 * k, ax, [(0, .050 * k), (.05 * k, .072 * k), (.14 * k, .098 * k), (.24 * k, .125 * k), (.36 * k, .142 * k), (.46 * k, .110 * k), (.52 * k, .045 * k), (.54 * k, .001)], wl * .35 + wr * .65, 7, warp=lambda a, i: 1 + .13 * math.sin(a * 3 + i * 1.7)), "ice"); u = np.cross(ax, [0, 1., 0]); u /= np.linalg.norm(u); v = np.cross(ax, u)
    spikes(W, "fs", "ice", e + ax * .36 * k, [(ax * .9 + u, 1.), (ax * .8 - u, .9), (ax * .9 + v, .8), (ax * .7 - v, 1.05), (u * .9 + v * .4, .6), (-u * .8 + v * .7, .7), (ax, 1.1)], wr, .24, .044); spikes(W, "fv", "vio", e + ax * .24 * k, [(ax * .3 + u - v, .7), (ax * .2 - u - v, .6), (ax * .3 + v, .55)], wr, .24, .036)
    for i in range(4): creep(W, f"vn{i}", "ey", W.b.sh["r"] + np.array([.02 * i, -.06, .03]) * k, (.7 - .3 * i, -.2, -1), 12, .045, .0045, .010, on=W.tor, taper=.3)
foe_add("crystalbound", h=2.34, body=dict(muscle=.9, weight=.6), dress=crystalbound, bend=13, slow=1.35, hold=False, glow=2.4, idle="Zombie_Idle_Loop", attacks=simple(Attack1=(2.2, [(1.0, OV)]), Attack2=(2.1, [(.95, C_)]), Special=(2.6, [(1.3, ("Sword_Attack", 4, 13, 17))])))


def forgotten_knight(W):
    """A knight whose arms have been worn smooth by being remembered: no crest, no name, no face behind the visor, and everything he does is something he saw done."""
    k = W.k; dyes(pl=("#77828d", "metal"), rim=("#525d68", "metal"), mail=("#363e47", "metal"), lt=("#3a3a3c", "leather"), leg=("#2c323a", "wool"), cl=("#7d8a98", "wool"), st=("#a9b6c2", "metal")); ice_skin()
    stump(W, "void"); W.trousers("mail"); W.boots("lt", strap="lt", buck="rim", cuff="lt"); W.sleeves("mail", 1.88, .8); W.torso("mail", .012, .01, .0, folds=.3); W.skirt("ms", "mail", W.pz - .16 * k, flare=.05, folds=9, depth=.008, tear=.25); tabard(W, "cl", W.kz - .10 * k, .40, None, None, .55); W.cuirass("pl", None, .022, .03, .004); W.faulds("pl", None, 3, gap=.040); W.belt("lt", .024, gap=.050, buck="rim"); W.pauldron("l", "pl", None, 1.20, 3, orn=None, flare=.03); W.pauldron("r", "pl", None, 1.00, 2, orn=None); W.vambrace("l", "pl", None, orn=None, full=True); W.vambrace("r", "pl", None, orn=None, full=True); W.gloves("lt", 1.72); W.greave("l", "pl", None, orn=None); W.greave("r", "pl", None, orn=None)
    W.calm = True; W.hood("mail", .012, .004, "void", (.070, .11), .0); hd = W.one("head"); c = W.hc + np.array([0, -W.hr[1] / k * .30, -.006]) * k
    W.put("blank", lathe(c, (0, -1, 0), [(.0, .080 * k), (.03 * k, .080 * k), (.060 * k, .068 * k), (.078 * k, .042 * k), (.086 * k, .0006)], hd, 34, warp=lambda a, i: 1 + .30 * abs(math.sin(a)) ** 2), "pl"); W.cloak("cl", W.kz + .10 * k, .30, .13, tear=.7); W.scarf("cl", 1.2, .75, .3)
    W.put("nick", tube([c + np.array([-.020, -.078, .055]) * k, c + np.array([.004, -.090, .005]) * k, c + np.array([-.008, -.080, -.062]) * k], .0022 * k, hd, 5), "ey"); W.sword("st", "rim", "lt", 1.00 * k, .030 * k, cross=.12 * k, hilt=.20 * k, pommel=.024 * k, tip=.12)
foe_add("forgotten_knight", h=2.04, body=dict(muscle=.4, weight=-.1), dress=forgotten_knight, block=True, bend=2, glow=2.0, attacks=lambda M, post: (F.STRIKE.setdefault("forgotten_knight", {}), captain_attacks(M, post), F.STRIKE["forgotten_knight"].update({"Leap": round(1.05 / 2.2, 4), "Cast": .7}))[0])


def frost_wraith(W):
    """The wind on the lake, in the last thing it blew through."""
    k = W.k; dyes(g=("#8fb2c8", "silk"), g2=("#4d7490", "silk"), g3=("#c6d8e4", "silk")); ice_skin(); surfaces.SURF["dead"] = dict(a=(.48, .62, .72), b=(.22, .36, .50), r=.30, glow=("all", (.02, .07, .12)))
    stump(W, "void"); W.sleeves("g3", 1.98, 1.9, .40); W.torso("g", .010, .03, .16, folds=1.4); W.skirt("s1", "g2", .02 * k, flare=.22, folds=15, depth=.03, tear=.8, follow=.4); W.skirt("s2", "g", .24 * k, gap=.02, flare=.26, folds=12, depth=.032, tear=.85, follow=.35); W.skirt("s3", "g3", .62 * k, a0=.5, a1=TAU - .5, gap=.03, flare=.20, folds=9, depth=.02, tear=.8, follow=.35); W.hands("dead", 1.3); talons(W, "ice", .075); W.calm = True; W.helm("ice2", None, "mask", glow="ey", room=.004); W.cloak("g3", .10 * k, .34, .30, tear=.85, depth=.03)
    hd = W.one("head"); ch = W.one("spine_03")
    for i in range(34):      # hair that froze while the wind was in it: all of it points one way
        q = (i / 34 - .5) * 3.6; o = W.hc + np.array([math.sin(q) * W.hr[0] / k * 1.02, math.cos(q) * W.hr[1] / k * .55 + .02, .040 + .045 * math.cos(q * 1.3)]) * k; L = W.rng.uniform(.26, .52) * k; o = o - np.array([0, 0, .05 * k * (i % 3) * (abs(q) < 1.)]); d = np.array([math.sin(q) * .55 + .25, .85, .20 + W.rng.uniform(-.25, .25)]); d /= np.linalg.norm(d); t = np.linspace(0, 1, 8); P = np.array([o + d * L * u + np.array([.06 * k, .02 * k, .05 * k]) * math.sin(u * 2.6) for u in t]); W.put(f"hr{i}", tube(P, (.0115 * (1 - t) ** .7 + .0007) * k, hd, 5, .5), "ice2" if i % 3 else "ice")
    for q, sg in (("l", 1), ("r", -1)): e, h = W.b.el[q], W.b.wr[q]; ax = (h - e) / np.linalg.norm(h - e); spikes(W, "fa" + q, "ice", e + ax * .06 * k, [((sg * .6, .8, -.1), 1.), ((sg * .4, .9, .4), .7), ((sg * .8, .5, -.5), .8)], "lowerarm_" + q, .20, .016)
    necklace(W, "ice", .10, .19, .030)
foe_add("frost_wraith", h=2.10, body=dict(sex="female", muscle=-.3, weight=-1., old=.3), dress=frost_wraith, hold=False, idle="Spell_Simple_Idle_Loop", walk="Spell_Simple_Idle_Loop", run="Spell_Simple_Idle_Loop", over=wraith_over, bend=8, glow=2.4, attacks=simple(Attack1=(1.3, [(.48, A_), (.80, B_)]), Attack2=(1.4, [(.80, SHT)]), Special=(2.2, [(1.1, ("Spell_Simple_Enter", 2, 10, 15))])))


def memory_warden(W, broken=False):
    """It was made to keep one night exactly as it was. It has the shape of a king's champion because that is who stood there."""
    k = W.k; dyes(pl=("#2c3642", "metal"), pl2=("#1a212b", "metal"), rim=("#7f93a6", "metal"), sil=("#9fb2c2", "metal"), mail=("#141a21", "metal"), lt=("#171b21", "leather"), leg=("#141920", "wool"), cl=("#1a2c44", "silk"), cl2=("#0f1b2c", "silk"), fur=("#76828e", "wool")); ice_skin()
    stump(W, "void"); W.trousers("leg"); W.boots("lt", strap="lt", buck="rim", cuff="lt", straps=3); W.sleeves("mail", 1.88, .8); W.torso("rune" if broken else "mail", .012, .01, .0, folds=.2); W.skirt("ms", "mail", W.az + .40 * k, flare=.07, folds=11, depth=.012, tear=.3); W.skirt("s2", "cl2", W.az + .12 * k, a0=.7, a1=TAU - .7, gap=.030, flare=.16, folds=11, depth=.020, tear=.55); tabard(W, "cl", W.az + .16 * k, .30, "rim", ("star", .05, .95, .15, .62), .30, back=False)
    W.gloves("lt", 1.72, "pl"); W.greave("l", "pl", "rim", spike=.10); W.greave("r", "pl", "rim", spike=.10); W.belt("lt", .034, gap=.060, buck="sil"); W.cloak("cl2", .03 * k, .40, .34, tear=.62, trim=None); W.cloak("cl", .22 * k, .36, .26, tear=.70, name="cloak2")
    if broken:      # half of it has been let go of; what is under it was never a body
        W.cuirass("pl2", "rim", .022, .10, .012); W.faulds("pl", "rim", 2, gap=.044); W.pauldron("l", "pl", "rim", 1.30, 3, flare=.10); W.vambrace("r", "pl", "rim", full=True); W.vambrace("l", "rune", None, orn=None); W.hood("cl2", .016, .006, "void", (.066, .105), .03); W.calm = True; W.helm("ice2", None, "mask", glow="ey", room=.004); crown(W, "sil", 7, .15, None, .4, .5)
        for i in range(9): creep(W, f"ru{i}", "ey", np.array([.09 * math.sin(i * .9), -.4 if i % 2 else .3, W.shz / k - .04 - .02 * i]) * k, (math.sin(i * 2.1), 0, -1), 13, .045, .0055, .016, on=W.tor, taper=.3)
        spikes(W, "br", "ice", W.b.sh["r"] + np.array([-.03, .0, .06]) * k, [((-.7, .2, .9), 1.), ((-.9, -.2, .4), .8), ((-.4, .6, .9), .9), ((-.9, .4, -.1), .6)], W.mix({"clavicle_r": .5, "upperarm_r": .5}), .24, .032)
    else:
        W.cuirass("pl", "rim", .036, .02, .022, ribs=3, orn=carved(W)); W.faulds("pl", "rim", 6, gap=.052); W.tassets("pl", "rim", W.pz - .34 * k, .46, .80, gap=.068, orn=("plate", 0, 1, 0, 1)); W.vambrace("l", "pl", "rim", full=True, wing=.10); W.vambrace("r", "pl", "rim", full=True, wing=.10); W.scarf("fur", 1.5, .62, 0, drop=.7); W.helm("pl", "sil", "great", glow=None, room=.024)
        W.pauldron("l", "pl", "rim", 2.05, 5, flare=.24); W.pauldron("r", "pl", "rim", 1.80, 5, flare=.18)
        ez = W.ez + .004 * k; W.put("slit", tube([np.array([x * k, W.hc[1] - W.hr[1] - (.030 - 3.4 * x * x) * k, ez]) for x in np.linspace(-.058, .058, 13)], .0052 * k, W.one("head"), 6, .7), "ey"); crown(W, "sil", 11, .20, "ey", .34)
        shoulder_ice(W, "l", 1.75, 9, "ice", .27); shoulder_ice(W, "r", 1.5, 7, "ice", .25); ch = W.one("spine_03"); p_, n_, _ = W.near(W.tor, np.array([0, -.5, W.waist + .30 * k])); stone(W, "heart", p_ + n_ * .052 * k, n_, .040 * k, ch, "sil", "ey", 1.5)
        for q in "lr": sg = 1 if q == "l" else -1; fr = np.array([sg * .45, -.86, .25]); fr /= np.linalg.norm(fr); stone(W, "gem" + q, W.b.sh[q] + fr * .112 * k * 2.05, fr, .030 * k, W.mix({"clavicle_" + q: .55, "upperarm_" + q: .45}), "sil", "ey")
    for i in range(14): a = W.rng.uniform(-2.8, 2.8); shards(W, f"hem{i}_", "ice2", np.array([math.sin(a), -math.cos(a), 0]) * (W.hull(a, W.pz) + .07 * k) + np.array([0, 0, W.waist - .10 * k]), (0, 0, -1), "pelvis", 1, .16, .010, .1)
    t = glaive(W, "pl2", "sil", "ice", 1.05, .90, .74, .085)
WARD = dict(h=3.05, body=dict(muscle=.8, weight=.1), two=-.36, block=True, bend=3, glow=2.8)
foe_add("memory_warden", dress=memory_warden, attacks=leap("memory_warden"), **WARD); foe_add("memory_warden_bare", dress=lambda W: memory_warden(W, True), attacks=leap("memory_warden_bare"), **{**WARD, "bend": 6})


def sunna(W):
    """Keeper of four hundred jars. Every shawl she has, on at once."""
    k = W.k; dyes(g=("#5a3f38", "wool"), u=("#9a8d78", "linen"), s1=("#8a5a34", "wool"), s2=("#3f5a68", "wool"), ap=("#8f866f", "linen"), bt=("#33241a", "leather"), st=("#5a3a20", "leather"), key=("#8f7a4a", "metal")); W.boots("bt", W.az + .10 * k, straps=0); W.sleeves("u", 1.75, 1.5, trim="u"); W.torso("g", .018, .0, .06, folds=1.2, trim="st"); W.skirt("under", "u", W.az + .01 * k, flare=.13, folds=10); W.skirt("gs", "g", W.az + .05 * k, flare=.17, folds=10, depth=.018, trim="s1"); W.apron("ap", W.kz - .20 * k, .85, False, "st"); W.belt("st", .022, gap=.024); W.hands("skin_body", 1.7); W.scarf("s1", 2.1, .8, .5, drop=2.0, name="sh1"); W.scarf("s2", 1.5, .7, .0, drop=1.2, name="sh2"); W.wraps("s2")
    for i in range(5): a = -.5 + .12 * i; W.put(f"ky{i}", tube([np.array([math.sin(a) * (W.hull(a, W.waist) + .035 * k), -math.cos(a) * (W.hull(a, W.waist) + .035 * k), W.waist - .02 * k]), np.array([math.sin(a) * (W.hull(a, W.waist) + .045 * k), -math.cos(a) * (W.hull(a, W.waist) + .045 * k), W.waist - (.10 + .02 * (i % 2)) * k])], .0045 * k, W.one("pelvis"), 5), "key")
folk_add("sunna", h=1.56, seed=401, body=dict(sex="female", old=1., race={CA: .8, AS: .2}, muscle=-.3, weight=.45), face={"nose/nose-scale-vert-incr": .3, "cheek/l-cheek-bones-incr": .5, "cheek/r-cheek-bones-incr": .5, "head/head-round": .5}, skin=SKN("old_caucasian_female", (.96, .82, .74), red=.55, age=1.), hair=("braid01",), haircol="#b8b4ac", eyes="blue", brows=7, dress=sunna, pose=[("spine_02", (1, 0, 0), 9), ("neck_01", (1, 0, 0), -6)])


def aera(W):
    """Kael's sister. The same road, twelve times. She has mended this coat more often than she can remember, which she finds funny."""
    k = W.k; dyes(co=("#3c4146", "wool"), co2=("#2a2e33", "wool"), sh=("#8b8474", "linen"), leg=("#2b2a2c", "wool"), lt=("#3a291d", "leather"), st=("#5e3d24", "leather"), red=("#5c1a18", "wool"), iron=("#777a7e", "metal"), bk=("#4a2a1c", "leather"), pg=("#c8bda0", "linen"))
    W.trousers("leg", 1.0); W.boots("lt", strap="st", straps=3, cuff="st"); W.wraps("sh"); W.sleeves("sh", 1.88, 1.1); W.torso("sh", .010, .02, .10, folds=.8); W.torso("co", .019, .0, .30, name="over", wide=1.06, trim="co2"); W.sleeves("co", 1.62, 1.35, .05, trim="co2", tag="o"); W.skirt("tails", "co", W.kz - .12 * k, a0=.45, a1=TAU - .45, gap=.018, flare=.12, folds=9, depth=.016, tear=.22, trim="co2"); W.belt("lt", .026, gap=.030, buck="iron"); W.hands("skin_body", 1.86); W.hood_down("co2", 1.15); W.cloak("co2", W.az + .18 * k, .34, .17, tear=.42); W.scarf("red", 1.0, .6, .0)      # the red is a strip of a cape
    a = np.array([.0, -.02, 1.]); c = np.array([W.hull(1.35, W.waist) + .055 * k, -.02 * k, W.waist - .10 * k]); W.put("book", box(c, np.array([0, 1., 0]), a, np.array([1., 0, 0]), .062 * k, .085 * k, .019 * k, W.one("pelvis"), .2), "bk"); W.put("pages", box(c + np.array([0, -.004, 0]) * k, np.array([0, 1., 0]), a, np.array([1., 0, 0]), .064 * k, .078 * k, .013 * k, W.one("pelvis"), .1), "pg")
AERA = dict(h=1.72, seed=402, body=dict(sex="female", old=.42, race={CA: 1}, muscle=.25, weight=-.35), face={"head/head-oval": .35, "eyes/*-eye-scale-incr": .15, "chin/chin-triangle": .25, "eyebrows/eyebrows-trans-down": .2}, skin=SKN(FC, (.92, .80, .73), red=.35, age=.35), hair=("ponytail01",), haircol="#1c1613", eyes="grey", brows=8, chance=.2)
folk_add("aera", dress=aera, **AERA)


# ================================================================================================ the Hollow Depths
LOW = dict(pl=("#2c2723", "metal"), rim=("#8a6a3a", "metal"), gold=("#b08a48", "metal"), mail=("#1a1816", "metal"), lt=("#1c1613", "leather"), leg=("#171514", "wool"), cl=("#2e2620", "wool"), iv=("#a39a84", "linen"), bone=("#8d8674", "bone"))
def the_even(W):
    """Forty went down. They are all in step now, and the lamps on their caps have never needed oil."""
    k = W.k; dyes(**LOW, sh=("#4a4238", "linen"), wood=("#4a3524", "wood"), iron=("#3a3a3c", "metal"), rope=("#6a5c46", "wool")); glow("lamp", (1., .66, .26)); surfaces.SURF["grey"] = dict(a=(.15, .14, .13), b=(.07, .066, .062), r=.62)
    stump(W, "void"); W.trousers("leg", 1.2); W.boots("lt", strap="lt", straps=2); W.sleeves("sh", 1.4, 1.3); W.torso("sh", .013, .0, .05, folds=1.2); W.torso("lt", .020, .0, .20, name="jer", wide=.95, folds=.4); W.belt("lt", .030, gap=.028, buck="iron"); W.hands("grey", 1.35); W.wraps("sh"); W.hood("cl", .014, .004, "void", (.060, .095), .0); W.scarf("cl", 1.4, 1.2, 0); hd = W.one("head")
    W.put("cap", lathe(W.hc + np.array([0, .006, .030]) * k, (0, -.10, 1), [(0, W.hr[0] + .010 * k), (.002 * k, W.hr[0] + .034 * k), (.010 * k, W.hr[0] + .034 * k), (.016 * k, W.hr[0] + .018 * k), (.055 * k, W.hr[0] + .006 * k), (.085 * k, W.hr[0] * .6), (.094 * k, .001)], hd, 28, warp=lambda a, i: 1 + .14 * abs(math.sin(a)) ** 2), "iron"); W.put("lamp", lathe(W.hc + np.array([0, -W.hr[1] / k - .030, .062]) * k, (0, -1, .1), [(-.02 * k, .018 * k), (.0, .026 * k), (.012 * k, .026 * k), (.014 * k, .020 * k), (.016 * k, .001)], hd, 14), "lamp")
    for sg in (-1, 1): W.put(f"rp{sg}", tube(spline(np.array([W.near(W.tor, np.array([sg * .13 * k, -.3 if i < 3 else .3, W.shz - z * k]))[0] * 1.06 + np.array([0, 0, .0]) for i, z in enumerate((.36, .20, .02, -.02 + .04, .22))]), 14), .010 * k, W.one("spine_03"), 6), "rope")
    c, a, n, f = W.shaft("wood", .52 * k, .34 * k, .016); t = W.tip; w = W.one("hand_r")
    for sg, L in ((1, .30), (-1, .22)): W.put(f"pk{sg}", tube(spline(np.array([t, t + f * sg * L * .5 * k + a * .02 * k, t + f * sg * L * k - a * .05 * k]), 9), np.linspace(.019, .002 if sg > 0 else .012, 9) * k, w, 7, .7), "iron")
foe_add("the_even", h=1.82, body=dict(muscle=.5, weight=0.), dress=the_even, bend=7, glow=2.4, attacks=simple(Attack1=(1.8, [(.85, OV)]), Attack2=(1.9, [(.80, A_), (1.25, B_)]), Special=(2.0, [(1.0, TH)])))


def the_undone(W):
    """Never named. The snow kept the shape and there was nobody to put in it."""
    k = W.k; dyes(rd=("#33201f", "wool"), sh=("#6d6a66", "linen"), lt=("#2a2523", "leather")); surfaces.SURF["ash"] = dict(a=(.30, .29, .29), b=(.13, .125, .13), r=.82, glow=("all", (.004, .004, .005))); glow("crk", (.75, .52, .30), "veins", (.20, .19, .19), vs=9)
    W.trousers("lt", .95); W.sleeves("sh", 1.25, 1.1, .10); W.torso("sh", .009, .02, .12, folds=.8); W.belt("lt", .018, gap=.018); W.skirt("rag", "sh", W.kz + .06 * k, flare=.05, folds=9, tear=.8); W.hands("crk", 1.0); W.boots("ash", straps=0); W.cloak("rd", W.kz - .05 * k, .30, .12, tear=.85); b = W.b; t = b.clip(np.where(b.head + b.neck > .35, b.P[:, 2] - W.nz + .10 * k, -1.)); W.put("face", t.smooth(26, .5), "ash", .4); W.hood_down("rd", .9)
foe_add("the_undone", h=1.86, body=dict(muscle=.4, weight=-.2), dress=the_undone, hold=False, bend=8, idle="Zombie_Idle_Loop", walk="Zombie_Walk_Fwd_Loop", run="Zombie_Walk_Fwd_Loop", glow=1.6, attacks=simple(Attack1=(1.5, [(.6, A_), (1.0, B_)]), Attack2=(1.6, [(.9, OV)]), Special=(1.7, [(.8, TH)])))


def hollow_king(W):
    """All the kingdoms, worn like a coat somebody else has left."""
    k = W.k; dyes(**{**LOW, "rb": ("#241d1a", "silk"), "rb2": ("#3a2a1e", "silk")}); glow("lt_", (1., .70, .32)); glow("vn", (1., .52, .18), "veins", (.045, .038, .034), vs=12); dye("vi", "#4c5f3a", "metal")
    stump(W, "void"); W.trousers("leg"); W.boots("lt", strap="lt", buck="gold", cuff="lt", straps=3); W.sleeves("mail", 1.88, .8); W.torso("mail", .012, .01, .0, folds=.2); W.skirt("s1", "rb", W.az + .02 * k, flare=.16, folds=13, depth=.02, tear=.30); W.skirt("s2", "rb2", W.az + .16 * k, a0=.55, a1=TAU - .55, gap=.030, flare=.20, folds=11, depth=.022, tear=.35, trim="gold"); tabard(W, "rb2", W.az + .16 * k, .32, "gold", ("sun", .05, .95, .15, .62), .12, back=False); W.belt("lt", .034, gap=.060, buck="gold")
    W.cuirass("pl", "gold", .036, .02, .022, ribs=3, orn=carved(W)); W.faulds("pl", "gold", 6, gap=.052); W.tassets("pl", "gold", W.pz - .34 * k, .46, .80, gap=.068, orn=("plate", 0, 1, 0, 1)); W.pauldron("l", "pl", "gold", 1.95, 5, flare=.24); W.pauldron("r", "pl", "gold", 1.95, 5, flare=.24); W.vambrace("l", "pl", "gold", full=True, wing=.08); W.vambrace("r", "pl", "gold", full=True, wing=.08); W.gloves("lt", 1.72, "pl"); W.greave("l", "pl", "gold", spike=.10); W.greave("r", "pl", "gold", spike=.10); W.cloak("rb", .02 * k, .42, .40, tear=.30, trim="gold", orn=("sun", .12, .88, .30, .80)); W.helm("pl", "gold", "great", glow="lt_", room=.022); crown(W, "gold", 13, .24, "lt_", .42)
    # a piece of each: root, star-ring, furnace crack, coral, ice
    shoulder_ice(W, "l", 1.7, 6, "bone", .20)
    for i in range(5): RF.branch(W, f"rt{i}", W.b.sh["r"] + np.array([-.06 - .02 * i, .02, .11]) * k, (-.5 - .1 * i, .15 * (i - 2), 1.), (.30 - .03 * i) * k, .020 * k, W.mix({"clavicle_r": .55, "upperarm_r": .45}), "gold", (-1, .2, .3), 2, .6)
    W.halo("gold", .34, .16, .10, 12, .010, .0)
    for i in range(6): creep(W, f"vv{i}", "lt_", np.array([.08 * math.sin(i), -.4, W.shz / k - .05 - .03 * i]) * k, (math.sin(i * 2.), 0, -1), 10, .045, .005, .046, on=W.tor, taper=.3)
    W.sword("pl", "gold", "lt", 1.55 * k, .050 * k, cross=.22 * k, hilt=.34 * k, pommel=.036 * k, tip=.13, glow="lt_")
foe_add("hollow_king", h=2.75, body=dict(muscle=.6, weight=-.05), dress=hollow_king, two=-.20, block=True, glow=2.8, attacks=leap("hollow_king"))


from roster_foes import eyes, talons
def hollow_king_robed(W):
    """What is under the coat: black cloth, an old crown, and nothing in the hood that was ever a face. (docs/briefs/ref_king_final.jpg, ref_king_robes.jpg)"""
    k = W.k; dyes(**{**LOW, "rb": ("#0b0a0c", "wool"), "rb2": ("#121012", "wool"), "rb3": ("#070609", "silk"), "tr": ("#5e4424", "metal"), "ir": ("#2b2624", "metal"), "sil": ("#6f665c", "metal")}); glow("ey", (1., .42, .10)); glow("vn", (1., .56, .20), "veins", (.030, .026, .026), vs=11); glow("hl", (1., .66, .26))
    stump(W, "void"); W.trousers("leg"); W.boots("lt", W.az + .20 * k, strap="lt", buck="tr", straps=3); W.sleeves("rb3", 1.88, .75); W.torso("rb3", .012, .01, .0, folds=.4)
    W.skirt("s1", "rb3", -.02 * k, flare=.30, folds=17, depth=.03, tear=.70, follow=.45); W.skirt("s2", "rb2", W.az + .02 * k, a0=.30, a1=TAU - .30, gap=.022, flare=.24, folds=13, depth=.028, tear=.45, trim="tr"); W.skirt("pn", "rb", W.az + .10 * k, a0=-.26, a1=.26, gap=.052, flare=.08, folds=1, depth=.004, tear=.35, trim="tr", orn=("star", .05, .95, .25, .72))
    W.torso("rb2", .020, .02, .22, name="over", wide=1.05, trim="tr"); W.belt("lt", .034, gap=.050, buck="gold"); W.belt("lt", .018, gap=.046, buck="tr", z=W.waist + .055 * k) if False else None; W.skirt("s3", "rb", W.kz + .06 * k, a0=.50, a1=1.75, gap=.045, flare=.16, folds=4, depth=.018, tear=.40, trim="tr"); W.skirt("s4", "rb", W.kz + .06 * k, a0=-1.75, a1=-.50, gap=.045, flare=.16, folds=4, depth=.018, tear=.40, trim="tr")
    W.sleeves("rb", 1.70, 1.75, .55, trim="tr", tag="o"); W.vambrace("l", "ir", "tr", full=True); W.vambrace("r", "ir", "tr", full=True); W.hands("sil", 1.95); talons(W, "sil", .10)
    W.cloak("rb", -.02 * k, .40, .40, tear=.75, trim="tr", depth=.034); W.pauldron("l", "ir", "tr", 1.55, 4, flare=.16); W.pauldron("r", "ir", "tr", 1.55, 4, flare=.16); W.scarf("rb2", 1.75, .8, 0, drop=1.5, trim="tr"); W.hood("rb", .040, .055, "void", (.082, .136), .08); eyes(W, "ey", .0125, .94, .0, .036)
    hr_, rn_ = np.array(W.hr), W.rng; W.hr = hr_ + np.array([.034, .034] + [0.] * (len(hr_) - 2)) * k; crown(W, "ir", 11, .30, None, .14, wob=.22, hz=.066); W.hr = hr_; W.halo("gold", .46, .20, .14, 15, .013, 1.35); a = np.linspace(.9, TAU - .55, 40) + math.pi / 2; c = W.hc + np.array([0, .205, .14]) * k; W.put("halo_in", tube([c + np.array([math.cos(q), 0, math.sin(q)]) * .39 * k for q in a], .0055 * k, W.one("head"), 6, cap=False), "hl")
    necklace(W, "gold", .125, .27, .040)
    for i in range(8): creep(W, f"vv{i}", "hl", np.array([.10 * math.sin(i * 1.3), -.4, W.shz / k - .06 - .035 * i]) * k, (math.sin(i * 2.), 0, -1), 12, .045, .0045, .050, on=W.tor, taper=.3)
    W.sword("ir", "gold", "lt", 1.60 * k, .052 * k, cross=.24 * k, hilt=.36 * k, pommel=.036 * k, tip=.13, glow="hl")
foe_add("hollow_king_robed", h=3.00, body=dict(muscle=.4, weight=-.25), dress=hollow_king_robed, two=-.20, block=True, bend=6, glow=2.8, attacks=leap("hollow_king_robed"))


def hollow_king_robed_v4(W):
    """The same, nearer the two pictures (ref_king_final.jpg, ref_king_robes.jpg): a deep cowl with only eyes in it, black cloth wound over the shoulders, an old crown grown into the hood, fingers of long metal."""
    k = W.k; dyes(**{**LOW, "rb": ("#14191b", "wool"), "rb2": ("#1a2022", "wool"), "rb3": ("#0d1011", "linen"), "hm": ("#3a342c", "linen"), "tr": ("#54442f", "leather"), "ir": ("#1d1917", "metal"), "sil": ("#8c8880", "metal")}); glow("ey", (1., .30, .04)); glow("hl", (1., .60, .22)); J_, V_, N_ = "cloth_floral_jacquard.jpg", "cloth_velour_velvet.jpg", "cloth_rough_linen.jpg"
    for n_, sc_, sh_ in (("rb2", (J_, .62, .38, .0016), .22), ("rb", (V_, .50, .55, .0012), .10), ("rb3", (N_, .30, .55, .0010), 0.), ("hm", (N_, .30, .50, .0012), 0.)): surfaces.SURF[n_].update(scan=sc_, sheen=sh_)
    surfaces.SURF["pit"] = dict(a=(.0006, .0005, .0005), b=(.0004, .0004, .0004), r=1.)
    stump(W, "pit"); W.trousers("leg"); W.boots("lt", W.az + .20 * k, strap="lt", buck="tr", straps=3); W.sleeves("rb3", 1.88, .75); W.torso("rb3", .012, .01, .0, folds=.5)
    W.skirt("s1", "hm", -.03 * k, flare=.34, folds=19, depth=.032, tear=.85, follow=.45); W.skirt("s2", "rb3", W.az - .02 * k, a0=.28, a1=TAU - .28, gap=.020, flare=.28, folds=17, depth=.030, tear=.70); W.skirt("s3", "rb2", W.az + .16 * k, a0=.42, a1=TAU - .42, gap=.040, flare=.22, folds=13, depth=.028, tear=.55, trim="tr"); W.skirt("pn", "rb", W.az + .02 * k, a0=-.30, a1=.30, gap=.058, flare=.08, folds=3, depth=.008, tear=.55, trim="tr", orn=("star", .05, .95, .45, .90))
    W.torso("rb2", .020, .02, .22, name="over", wide=1.05, folds=.9, trim="tr"); W.belt("lt", .030, gap=.050, buck="gold")
    W.sleeves("rb", 1.66, 2.30, .75, trim="tr", tag="o"); W.vambrace("l", "ir", "tr", full=True); W.vambrace("r", "ir", "tr", full=True); W.hands("sil", 1.95); talons(W, "sil", .17)
    W.cloak("rb", -.03 * k, .44, .46, folds=17, tear=.9, trim="tr", depth=.042); W.scarf("rb2", 1.72, .55, 0, name="mantle", drop=2.9, trim="tr"); W.scarf("rb", 1.34, 1.9, 0, name="wrap", drop=1.5)
    W.hood("rb", .052, .088, "pit", (.088, .126), .07); hd = W.one("head"); hc, hr = W.hc, W.hr; fy = hc[1] - hr[1]
    W.put("pit", lathe(np.array([0, fy + .030 * k, W.ez - .012 * k]), (0, -1, 0), [(0, .112 * k), (.018 * k, .102 * k), (.034 * k, .070 * k), (.040 * k, .001)], hd, 28, warp=lambda a, i: 1 + .42 * abs(math.sin(a)) ** 2), "pit")
    for sg in (-1, 1):
        o = np.array([sg * .036, 0, .006]) * k + np.array([0, fy - .012 * k, W.ez]); W.put(f"eyeglow{sg}", tube(spline(np.array([o + np.array([-sg * .020, .002, -.008]) * k, o + np.array([0, -.004, .000]) * k, o + np.array([sg * .024, .008, .012]) * k]), 9), np.array([.0006, .0030, .0052, .0064, .0066, .0058, .0044, .0026, .0004]) * k, hd, 8, .62), "ey")
    r = W.rng; zb = W.ez + .135 * k; C = W.cowl.P; cy = hc[1] + .012 * k; C = C[np.abs(C[:, 2] - zb) < .030 * k]; ca = np.arctan2(C[:, 0], -(C[:, 1] - cy)); cr = np.hypot(C[:, 0], C[:, 1] - cy)      # the crown sits on the cloth wherever the cloth is
    Q_ = np.linspace(-math.pi, math.pi, 49)[:-1]; R_ = np.array([cr[np.argsort(np.abs(np.angle(np.exp(1j * (ca - q)))))[:10]].max() for q in Q_]); R_ = np.array([.25 * R_[i - 1] + .5 * R_[i] + .25 * R_[(i + 1) % 48] for i in range(48)]) + .006 * k
    def at(q, z_, m=1.): rr = np.interp(q, Q_, R_, period=TAU) * m; return np.array([math.sin(q) * rr, cy - math.cos(q) * rr, z_])
    for j, (dz, rr) in enumerate(((.0, .020), (.022, .015), (-.018, .012))): W.put(f"band{j}", tube([at(q, zb + (dz + .006 * math.sin(q * 5 + j * 2) + .004 * r.normal()) * k, 1 + .012 * math.sin(q * 7 + j)) for q in np.linspace(0, TAU, 49)], np.array([rr * (1 + .22 * r.normal()) for _ in range(48)] + [rr]) * k, hd, 8), "ir")
    n = 13
    for i in range(n):
        q = TAU * i / n + .05 * r.normal(); big = i in (0, 2, 4, 9, 11); L = (.36 if i == 0 else .27 if big else r.uniform(.10, .17)) * k; lean = r.uniform(.02, .10); b_ = at(q, zb - .03 * k); P = [b_]
        for t in (.18, .42, .68, 1.): P.append(at(q, zb + L * t, 1 + lean * t) + np.array([r.normal(), r.normal(), 0]) * .006 * k * (1 if t < 1 else .5))
        c = spline(np.array(P), 15); tt = np.linspace(0, 1, 15); W.put(f"cw{i}", tube(c, np.maximum(.0008, (.021 if big else .016) * (1 - tt) ** .8 * (1 + .16 * r.normal(size=15))) * k, hd, 7, .8), "ir")
        if big: W.put(f"cx{i}", tube(spline(np.array([c[5], c[6] + np.array([.018 * r.choice([-1, 1]), 0, .020]) * k, c[8] + np.array([.022 * r.choice([-1, 1]), 0, .020]) * k]), 7), np.linspace(.008, .0006, 7) * k, hd, 5), "ir")
        W.put(f"cr{i}", tube(spline(np.array([at(q, zb), at(q + .05, zb - .035 * k, 1.01), at(q + .12 * r.normal(), zb - r.uniform(.05, .09) * k, 1.0)]), 8), np.linspace(.010, .001, 8) * k, hd, 5), "ir")      # grown down into the cloth
    W.halo("gold", .50, .22, .14, 15, .013, 1.35); necklace(W, "gold", .125, .27, .040)
    W.sword("ir", "gold", "lt", 1.60 * k, .052 * k, cross=.24 * k, hilt=.36 * k, pommel=.036 * k, tip=.13, glow="hl")
foe_add("hollow_king_robed_v4", h=3.00, body=dict(muscle=.4, weight=-.25), dress=hollow_king_robed_v4, two=-.20, block=True, bend=6, glow=3.4, attacks=leap("hollow_king_robed_v4"))


def osric(W):
    """An ordinary man of fifty in old grey clothes."""
    k = W.k; dyes(co=("#6b6963", "wool"), co2=("#4c4b48", "wool"), sh=("#9a9384", "linen"), leg=("#3b3936", "wool"), bt=("#2e2620", "leather"), st=("#4a3a2a", "leather")); W.trousers("leg", 1.1); W.boots("bt", W.az + .16 * k, strap="st", straps=1, loose=.4); W.sleeves("sh", 1.86, 1.2, trim="sh"); W.torso("sh", .011, .01, .08, folds=.9); W.torso("co", .020, .0, .24, name="over", wide=1.05, trim="co2"); W.sleeves("co", 1.75, 1.4, .04, trim="co2", tag="o"); W.skirt("tails", "co", W.kz - .06 * k, a0=.30, a1=TAU - .30, gap=.018, flare=.10, folds=8, depth=.014, tear=.12, trim="co2"); W.belt("st", .022, gap=.026, buck="st"); W.hands("skin_body", 1.84); W.scarf("co2", 1.1, .6, 0)
OSRIC = dict(h=1.84, seed=411, body=dict(sex="male", old=.68, race={CA: .8, AF: .2}, muscle=.0, weight=.0), face={"head/head-oval": .4, "nose/nose-hump-incr": .3, "forehead/forehead-scale-vert-incr": .2}, skin=SKN(OM, (.93, .82, .74), red=.25, beard=.12, beard_col=(.46, .43, .40), age=.75), hair=crop(77, length=.62), haircol="#544c43", eyes="grey", brows=9, chance=.25)
folk_add("osric", dress=osric, **OSRIC)
def osric_armed(W): osric(W); W.sword("iron_", "iron_", "bt", .86 * W.k, .026 * W.k, cross=.10 * W.k, hilt=.17 * W.k, pommel=.020 * W.k, tip=.12)
foe_add("hollow_man", dress=lambda W: (surfaces.SURF.__setitem__("iron_", surfaces.SURF["wornsteel"]), osric_armed(W)), attacks=leap("hollow_man"), **{**OSRIC, "head": True, "bend": 6})


def first_kael(W):
    """The first one she got right, eleven Kaels later. The same coat, mended until it is mostly mending, and the cape gone the colour of brick."""
    k = W.k; dyes(co=("#3b3632", "wool"), co2=("#2a2624", "wool"), sh=("#8a8272", "linen"), leg=("#2c2a29", "wool"), lt=("#33241a", "leather"), st=("#5a3d26", "leather"), red=("#6a2c26", "wool"), iron=("#777a7e", "metal")); surfaces.SURF["iron_"] = surfaces.SURF["wornsteel"]
    W.trousers("leg", 1.05); W.boots("lt", W.az + .18 * k, strap="st", straps=3, cuff="st"); W.wraps("sh"); W.sleeves("sh", 1.80, 1.15); W.torso("sh", .010, .02, .12, folds=.8); W.torso("co", .020, .0, .26, name="over", wide=1.05, trim="co2"); W.skirt("tails", "co", W.kz + .02 * k, a0=.34, a1=TAU - .34, gap=.02, flare=.10, folds=8, depth=.014, tear=.35, trim="co2"); W.belt("st", .026, gap=.030, buck="iron"); W.hands("skin_body", 1.84); W.scarf("red", 1.15, .7, 0); W.cloak("red", W.kz - .10 * k, .32, .16, tear=.55)
FIRSTK = dict(h=1.83, seed=77, body=dict(sex="male", old=.55, race={CA: 1.}, muscle=.45, weight=-.1), face={"head/head-oval": .35, "nose/nose-hump-incr": .2}, skin=SKN(MC, (.92, .80, .72), red=.2, beard=.9, beard_col=(.20, .17, .16), age=.45), hair=crop(31, length=1.35), haircol="#3a312d", eyes="grey", brows=9)
folk_add("first_kael", dress=first_kael, **FIRSTK)
foe_add("first_kael_armed", dress=lambda W: (first_kael(W), W.sword("iron_", "iron_", "lt", .92 * W.k, .027 * W.k, cross=.11 * W.k, hilt=.18 * W.k, pommel=.020 * W.k, tip=.12)), attacks=leap("first_kael_armed"), **{**FIRSTK, "head": True, "bend": 5})

def aera_armed(W): aera(W); surfaces.SURF["iron_"] = surfaces.SURF["wornsteel"]; W.sword("iron_", "iron_", "lt", .84 * W.k, .024 * W.k, cross=.10 * W.k, hilt=.16 * W.k, pommel=.019 * W.k, tip=.12)
foe_add("aera_armed", dress=aera_armed, attacks=leap("aera_armed"), **{**AERA, "head": True, "bend": 5})

import aera_lead      # the second lead: aera_v2, aera_armed_v2
