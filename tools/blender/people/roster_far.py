"""The people and foes of Ashen Reach and the Drowned Kingdom. Built by cast.py like everyone else."""
import sys
R = sys.modules.get("roster") or sys.modules["__main__"]
from roster import *
from roster import CAST, dyes, palm_hand, staff, necklace, rope, cap, gown, worker, crop, SKN, MC, FC, MA, FA, YF, YM, OF, OM
from roster import add as folk_add
import roster_foes as F
from roster_foes import glow, creep, shards, stump, talons, tabard, simple, strike_clip, foe, eyes, captain_attacks, wraith_over, A_, B_, C_, H1, H2, H3, OV, TH, PU, SHT, SW
import surfaces


def foe_add(name, **sp): CAST[name] = {**dict(detail=.8, move=foe, head=False, who=name, hold=True, dir="foe"), **sp}
def leap(who):
    def f(M, post):
        captain_attacks(M, post); F.STRIKE[who]["Leap"] = round(1.05 / 2.2, 4); F.STRIKE[who]["Cast"] = .7
    F.STRIKE.setdefault("oathbound_captain", {}); return f


# ================================================================================================ Ashen Reach
ASH = dict(pl=("#2b2a2c", "metal"), rim=("#7a5630", "metal"), mail=("#1e1d1f", "metal"), lt=("#2a1c14", "leather"), leg=("#1d1918", "wool"), red=("#4e1512", "wool"), ash=("#6a625c", "wool"), iron=("#454347", "metal"))


def ash_soldier(W):
    """A soldier of the Reach: black iron, and a cloth over the face so that nobody has to be looked in the eye."""
    k = W.k; dyes(**ASH); stump(W, "void"); W.trousers("leg"); W.boots("lt", strap="lt", buck="rim", cuff="lt"); W.sleeves("mail", 1.88, .9); W.torso("mail", .012, .01, .0, folds=.3); W.skirt("ms", "mail", W.pz - .16 * k, flare=.05, folds=9, depth=.008); tabard(W, "red", W.kz - .16 * k, .40, "rim", ("crest", .1, .9, .1, .7), .06)
    W.cuirass("pl", "rim", .018, .03, .012); W.faulds("pl", "rim", 3, gap=.040); W.belt("lt", .026, gap=.052, buck="rim"); W.pauldron("l", "pl", "rim", 1.20, 3, flare=.05); W.pauldron("r", "pl", "rim", 1.05, 3); W.vambrace("l", "pl", "rim", full=True); W.vambrace("r", "pl", "rim", full=True); W.gloves("lt", 1.74, "pl"); W.greave("l", "pl", "rim"); W.greave("r", "pl", "rim")
    W.hood("ash", .020, .012, "ash", (.070, .100), .02); W.helm("pl", "rim", "sallet", room=.030); W.scarf("ash", 1.35, 1.7, .20, drop=1.0); W.cloak("ash", W.kz - .05 * k, .30, .13, tear=.10)
    W.sword("iron", "rim", "lt", .88 * k, .028 * k, cross=.12 * k, hilt=.17 * k, pommel=.022 * k, tip=.12); W.shield("pl", "rim", "rim", .27, .44, "l", "crest", 1.)
foe_add("ash_soldier", h=1.96, body=dict(muscle=.5, weight=0.), dress=ash_soldier, shield=True, block=True, bend=3, attacks=simple(Attack1=(1.75, [(.6, A_), (1.05, B_)]), Attack2=(1.5, [(.75, TH)]), Special=(1.2, [(.55, ("Shield_OneShot", 2, 9, 14))])))


def ash_bellows(W):
    """He carries the breath of a forge on his back, and points it at the ground."""
    k = W.k; dyes(**ASH, br=("#8a5f34", "metal"), hide=("#4a2f20", "leather"), ap=("#3a281c", "leather")); glow("hot", (1., .36, .06)); glow("vent", (1., .30, .05), "veins", (.03, .025, .025), vs=14)
    stump(W, "void"); W.trousers("leg", 1.2); W.boots("lt", strap="hide", buck="br", cuff="hide", straps=3); W.sleeves("hide", 1.8, 1.2); W.torso("hide", .014, .02, .0, folds=.6); W.skirt("ap1", "ap", W.kz - .20 * k, flare=.07, folds=5, depth=.008, tear=.05); W.apron("ap", W.kz - .10 * k, .95, True, "lt"); W.belt("lt", .034, gap=.034, buck="br"); W.vambrace("l", "pl", "br", full=True); W.vambrace("r", "pl", "br", full=True); W.gloves("hide", 1.60, "hide"); W.pauldron("l", "pl", "br", 1.3, 3); W.pauldron("r", "pl", "br", 1.3, 3); W.hood("hide", .026, .02, "void", (.070, .110), .02); W.scarf("ash", 1.5, 1.1, 0, drop=1.2)
    w = W.one("spine_03"); c0 = np.array([0, W.hull(math.pi, W.shz - .16 * k) + .16 * k, W.shz - .20 * k])
    W.put("tank", lathe(c0 - np.array([0, 0, .34 * k]), (0, .06, 1), [(0, .03 * k), (.01 * k, .13 * k), (.06 * k, .165 * k), (.30 * k, .17 * k), (.56 * k, .165 * k), (.64 * k, .12 * k), (.70 * k, .05 * k), (.78 * k, .045 * k), (.80 * k, .075 * k), (.84 * k, .07 * k), (.845 * k, .01)], w, 22), "br")
    for i in range(4): W.put(f"hoop{i}", lathe(c0 + np.array([0, 0, (-.27 + .15 * i) * k]), (0, .06, 1), [(0, .16 * k), (.004 * k, .182 * k), (.024 * k, .182 * k), (.028 * k, .16 * k)], w, 22), "pl")
    for sg in (-1, 1): W.put(f"bag{sg}", lathe(c0 + np.array([sg * .19, .02, -.26]) * k, (sg * .10, 0, 1), [(0, .02 * k)] + [(.03 * k + .055 * k * i, (.085 if i % 2 else .115) * k) for i in range(9)] + [(.56 * k, .02 * k)], w, 16), "hide")
    p_, n_, w_ = W.near(W.tor, np.array([.02 * k, -.4, W.shz - .22 * k])); W.put("gauge", lathe(p_ + n_ * .05 * k, n_, [(-.02 * k, .02 * k), (0, .062 * k), (.018 * k, .062 * k), (.02 * k, .048 * k), (.012 * k, .046 * k), (.013 * k, .001)], w_, 18), "br"); W.put("gaugeg", lathe(p_ + n_ * .058 * k, n_, [(0, .044 * k), (.003 * k, .001)], w_, 14), "hot")
    c, a, n, f = W.shaft("pl", .62 * k, .30 * k, .022); t = W.tip; wh = W.one("hand_r"); W.put("nozzle", lathe(t - a * .06 * k, a, [(0, .024 * k), (.01 * k, .040 * k), (.10 * k, .036 * k), (.26 * k, .062 * k), (.30 * k, .070 * k), (.30 * k, .056 * k), (.18 * k, .030 * k), (.18 * k, .001)], wh, 16), "br"); W.put("nozg", lathe(t + a * .16 * k, a, [(0, .040 * k), (.004 * k, .001)], wh, 14), "hot")
    sd = W.b.sh["r"]; W.put("hose", tube(spline(np.array([c0 + np.array([-.10, .02, -.30]) * k, c0 + np.array([-.30, -.02, -.42]) * k, np.array([sd[0] - .10 * k, .10 * k, W.waist - .02 * k]), c - a * .28 * k]), 22), .020 * k, np.linspace(0, 1, 22)[:, None] * wh + (1 - np.linspace(0, 1, 22)[:, None]) * w, 8), "lt")
    for i in range(3): W.put(f"slit{i}", blade(W.hc + np.array([(-.028 + .028 * i), -.115, -.012]) * k, (0, 0, 1), (1, 0, 0), .035 * k, .005 * k, .004 * k, W.one("head"), .3), "hot")
foe_add("ash_bellows", h=2.10, body=dict(muscle=.7, weight=.6), dress=ash_bellows, bend=9, glow=2.6, two=-.20, idle="Sword_Idle", attacks=simple(Attack1=(1.5, [(.75, OV)]), Attack2=(1.6, [(.9, TH)]), Special=(2.2, [(1.1, ("Sword_Attack", 6, 13, 17))]), Cast=(1.6, [(.8, SHT)])))


def smile_of(dress):
    def f(W): dress(W)
    return f
SM = dict(idle="Zombie_Idle_Loop", walk="Zombie_Walk_Fwd_Loop", run="Zombie_Walk_Fwd_Loop", head=True, hold=False, bend=2, eyes="grey", brows=8,
    attacks=simple(Attack1=(1.6, [(.7, ("Zombie_Scratch", 4, 14, 22))]), Attack2=(1.4, [(.7, PU)]), Special=(2.0, [(.9, ("Zombie_Scratch", 4, 14, 22))])))
GRIN = {"mouth/mouth-angles-up": 1., "mouth/mouth-scale-horiz-incr": .6, "cheek/l-cheek-bones-incr": .5, "cheek/r-cheek-bones-incr": .5}
foe_add("smiling_a", h=1.80, seed=301, body=dict(sex="male", old=.4, race={CA: 1}, muscle=.2, weight=0), face=GRIN, skin=SKN(MC, (.86, .76, .70), red=.2, beard=.7, age=.4), hair=crop(61), haircol="#3a2c22", dress=worker("#6a5a4a", "#2c2622", ("#4a2a1e", "leather"), None, None), **SM)
foe_add("smiling_b", h=1.68, seed=302, body=dict(sex="female", old=.4, race={CA: 1}, muscle=0, weight=.1), face=GRIN, skin=SKN(FC, (.90, .80, .74), red=.2), hair=("braid01",), haircol="#4a3424", dress=gown("#5a3028", "#8a7a66", "#3e3a38", None, None), **SM)


def bexa(W):
    """Fourteen, a smith's apprentice, burns on her forearms, an apron cut down from a grown man's."""
    k = W.k; dyes(sh=("#8a7a5e", "linen"), leg=("#3a3230", "wool"), ap=("#4a2c1c", "leather"), st=("#6a4426", "leather"), bt=("#2a1d16", "leather"), rg=("#7a2c1c", "wool"), iron=("#4a4a4c", "metal"), wood=("#6a4a2c", "wood"), br=("#a07a40", "metal"))
    W.trousers("leg", 1.15); W.boots("bt", strap="st", cuff="st", straps=2); W.sleeves("sh", 1.15, 1.25); W.torso("sh", .012, .0, .08, folds=1.1); W.apron("ap", W.kz - .12 * k, .92, True, "st"); W.belt("st", .024, gap=.030, buck="br"); W.hands("skin_body", 1.0); W.gloves("ap", 1.72, "st"); W.scarf("rg", 1.0, .8, .14); W.satchel("st", "bt", "bt", -1); F.goggles(W, "br", "iron", "bt", .066); hammer(W, "iron", "wood")
folk_add("bexa", h=1.55, hold="hammer", body=dict(sex="female", old=0., race={AF: .4, CA: .6}, muscle=.3, weight=-.1, child=.35), chance=.2, seed=311, skin=SKN("young_african_female", (1.0, .93, .86), red=.25), hair=("short02",), haircol="#2a1810", eyes="brown", brows=8, dress=bexa)
folk_add("runa", h=1.68, seed=312, body=dict(sex="female", old=.3, race={CA: 1}, muscle=.1, weight=.1), face={"head/head-oval": .3, "eyebrows/eyebrows-trans-down": .3}, skin=SKN(FC, (.93, .80, .70), red=.4, age=.3), hair=("ponytail01",), haircol="#6a3a1c", eyes="green", brows=7, dress=gown("#5c4a3e", "#a89a80", "#7a3224", "#8a7a5c", None))
folk_add("ash_elder", h=1.72, seed=313, body=dict(sex="male", old=.95, race={AF: .8, CA: .2}, muscle=-.3, weight=-.1), skin=SKN("old_african_male", (.94, .92, .90), beard=.6, beard_col=(.4, .39, .37), age=.9), hair=(None, "shadow"), beard=dict(length=.06, n=600), haircol="#8a8680", eyes="brown", brows=9, dress=worker("#7a6a50", "#38302a", ("#3c3a44", "wool"), None, None, ("soft", "#4a2a20", "wool")))


def sorn(W, bare=False):
    """Hadric Sorn: sixty, tired, iron that was made for somebody who meant to be seen from far away."""
    k = W.k; dyes(pl=("#232225", "metal"), rim=("#7a5630", "metal"), gold=("#a07a3c", "metal"), mail=("#1a191b", "metal"), lt=("#241812", "leather"), leg=("#1b1716", "wool"), red=("#4a1210", "wool"), fur=("#3a3230", "wool"), sh=("#5c5048", "linen"), iron=("#3a393d", "metal"), bone_=("#6a625c", "wool")); glow("hot", (1., .34, .05)); glow("seam", (1., .28, .04), "veins", (.035, .032, .034), vs=9)
    W.trousers("leg"); W.boots("lt", strap="lt", buck="rim", cuff="lt", straps=3); W.sleeves("sh" if bare else "mail", 1.55 if bare else 1.88, 1.1 if bare else .8); W.torso("sh" if bare else "mail", .012, .01, .10 if bare else .0, folds=.8 if bare else .2)
    if bare:
        W.skirt("ms", "sh", W.pz - .16 * k, flare=.06, folds=8, depth=.012, tear=.25); W.belt("lt", .034, gap=.030, buck="gold"); W.hands("skin_body", 1.4); W.wraps("bone_"); W.sash("red", 1, .5); W.greave("l", "pl", "rim"); W.greave("r", "pl", "rim"); W.tassets("pl", "rim", W.pz - .16 * k, .30, .9, gap=.040)
    else:
        W.skirt("ms", "mail", W.pz - .24 * k, flare=.06, folds=9, depth=.008); tabard(W, "red", W.az + .30 * k, .46, "gold", ("crest", .05, .95, .15, .62), .10)
        def on(o): x_, y_ = OUV("crest", .5 + o.P[:, 0] / (.28 * k), (o.P[:, 2] - W.waist - .12 * k) / (.30 * k)); m = (o.P[:, 1] < 0) & (np.abs(o.P[:, 0]) < .14 * k) & (o.P[:, 2] > W.waist + .12 * k) & (o.P[:, 2] < W.waist + .42 * k); return np.stack([x_ * m, y_ * m], 1)
        W.cuirass("pl", "gold", .032, .02, .018, orn=on); W.faulds("pl", "rim", 5, gap=.050); W.belt("lt", .034, gap=.064, buck="gold"); W.tassets("pl", "rim", W.pz - .28 * k, .42, .80, gap=.062); W.pauldron("l", "pl", "gold", 1.62, 5, flare=.13); W.pauldron("r", "pl", "gold", 1.50, 5, flare=.10); W.vambrace("l", "pl", "gold", full=True); W.vambrace("r", "pl", "gold", full=True); W.gloves("lt", 1.70, "pl"); W.greave("l", "pl", "gold"); W.greave("r", "pl", "gold")
        g = W.tor.push(.040 * k).clip(.022 * k - np.abs(W.tor.P[:, 2] - W.nz + .060 * k)); W.put("gorget", g.thick(.007 * k), "gold", .5); W.scarf("fur", 1.9, .75, 0, drop=1.5); W.cloak("red", W.az + .06 * k, .36, .20, tear=.16, trim="gold", orn=("crest", .16, .84, .40, .82))
        for i in range(3): creep(W, f"sm{i}", "hot", np.array([(-.10 + .10 * i), -.24, W.shz / k - .14]) * k, (.5 - .5 * i, 0, -1), 9, r=.0042, lift=.040, on=W.tor, step=.035, taper=.3)
    # the crown of the Reach is a plain iron band with five short points: it was made in a hurry, by a smith
    W.put("band", lathe(W.hc + np.array([0, .004, .058]) * k, (0, -.10, 1), [(0, W.hr[0] + .004 * k), (.001, W.hr[0] + .012 * k), (.024 * k, W.hr[0] + .014 * k), (.025 * k, W.hr[0] + .004 * k)], W.one("head"), 36, warp=lambda a, i: 1 + .10 * abs(math.sin(a)) ** 2), "iron")
    for i in range(7): q = (i - 3) * .42; d = np.array([math.sin(q), -math.cos(q), 0]); W.put(f"pt{i}", blade(W.hc + d * np.array([W.hr[0] + .008 * k, W.hr[0] * 1.10 + .008 * k, 0]) + np.array([0, .004, .078]) * k + np.array([0, 0, -d[1] * .010 * k]), (d[0] * .12, d[1] * .12, 1), np.cross(d, [0, 0, 1.]), (.075 if i == 3 else .050) * k, .011 * k, .004 * k, W.one("head"), .8), "iron")
    W.sword("iron", "rim", "lt", 1.38 * k, .052 * k, cross=.20 * k, hilt=.32 * k, pommel=.036 * k, tip=.13, glow="hot")
SORN = dict(h=2.26, head=True, body=dict(sex="male", old=.85, race={CA: .8, AF: .2}, muscle=.85, weight=.25), seed=321, chance=.3, face={"head/head-rectangular": .5, "chin/chin-bones-incr": .7, "nose/nose-hump-incr": .5, "eyebrows/eyebrows-trans-down": .6, "forehead/forehead-scale-vert-incr": .3}, skin=dict(base="old_caucasian_male", tint=(.80, .64, .55), red=.45, beard=1., beard_col=(.30, .29, .28), age=1., scars=True), hair=("cards", dict(length=.75, n=1100, fringe=.2, volume=.6, seed=23)), beard=dict(length=.075, n=900, taper=.9), haircol="#77726c", eyes="grey", brows=12, two=-.15, block=True, bend=3, slow=1.15, glow=2.4)
foe_add("sorn", dress=sorn, attacks=leap("sorn"), **SORN); foe_add("sorn_bare", dress=lambda W: sorn(W, True), attacks=leap("sorn_bare"), **{**SORN, "bend": 7})


# ================================================================================================ the Drowned Kingdom
SEA = dict(pl=("#4f6a66", "metal"), gold=("#a08a4c", "metal"), mail=("#2c4446", "metal"), lt=("#2a2a26", "leather"), leg=("#1c2a2e", "wool"), cl=("#24505a", "silk"), cl2=("#16323e", "silk"), weed=("#2c4a34", "silk"), pale=("#9aa9a0", "bone"), rope_=("#6a6450", "linen"))
def wet_skin(): surfaces.SURF["drown"] = dict(a=(.26, .33, .32), b=(.12, .18, .19), r=.32, grain=20, gd=.0006); glow("lum", (.35, 1., .85)); glow("lumv", (.25, .9, .8), "veins", (.10, .16, .17), vs=15)
def barnacles(W, at, bone, n=8, s=1.):
    k = W.k
    for i in range(n):
        o = at + W.rng.normal(0, .035, 3) * k * s; p, n_, w_ = W.near(W.b, o); r = W.rng.uniform(.006, .014) * k * s; W.put(f"bn{W.rng.integers(1 << 30)}", lathe(o, n_ + W.rng.normal(0, .3, 3), [(0, r * 1.5), (r * .8, r * 1.2), (r * 1.6, r * .7), (r * 1.5, r * .35), (r * .7, .0005)], W.one(bone), 7), "pale")
def trident(W, wood, metal, up=1.15, down=.85, size=1., lum=None):
    k = W.k; c, a, n, f = W.shaft(wood, up * k, down * k, .0165); t = W.tip; w = W.one("hand_r"); L = .34 * k * size
    W.put("tr_s", lathe(t - a * .10 * k, a, [(0, .018 * k), (.006 * k, .030 * k), (.05 * k, .022 * k), (.10 * k, .034 * k), (.13 * k, .016 * k)], w, 14), metal); W.put("tr_m", blade(t, a, f, L * 1.15, .022 * k * size, .009 * k, w, .55), metal)
    for sg in (-1, 1): W.put(f"tr_a{sg}", tube([t + a * .01 * k, t + f * sg * .09 * k * size + a * .02 * k, t + f * sg * .125 * k * size + a * .10 * k, t + f * sg * .115 * k * size + a * L * .95], np.array([.016, .015, .012, .001]) * k, w, 8, .6, up=n), metal); W.put(f"tr_b{sg}", blade(t + f * sg * .118 * k * size + a * L * .60, a * .9 + f * sg * .1, f, L * .42, .017 * k * size, .006 * k, w, .8), metal)
    if lum: W.put("tr_g", lathe(t + a * .02 * k, n, [(-.022 * k, .002), (-.014 * k, .020 * k), (0, .026 * k), (.014 * k, .020 * k), (.022 * k, .002)], w, 12), lum)
    for sg in (-1, 1): W.put(f"tr_t{sg}", tube(spline(np.array([t - a * .06 * k, t - a * .14 * k + f * sg * .05 * k, t - a * .30 * k + f * sg * .04 * k + n * .03 * k]), 8), np.linspace(.008, .002, 8) * k, w, 5, .3), "cl")


def drowned_guard(W):
    """A guard of the Pearl Court who was told to hold the stair. Nobody told him about the water."""
    k = W.k; dyes(**SEA); wet_skin(); stump(W, "void"); W.trousers("leg"); W.boots("lt", strap="lt", buck="gold", cuff="weed"); W.sleeves("mail", 1.88, .9); W.torso("mail", .012, .01, .0, folds=.4); W.skirt("ms", "mail", W.pz - .20 * k, flare=.05, folds=9, depth=.010, tear=.10); tabard(W, "cl", W.kz - .20 * k, .44, "gold", ("star", .08, .92, .1, .6), .22)
    W.cuirass("pl", "gold", .022, .03, .010); W.faulds("pl", "gold", 4, gap=.042); W.belt("lt", .026, gap=.052, buck="gold"); W.pauldron("l", "pl", "gold", 1.30, 4, flare=.10); W.pauldron("r", "pl", "gold", 1.15, 3, flare=.06); W.vambrace("l", "pl", "gold", full=True); W.vambrace("r", "pl", "gold", full=True); W.hands("drown", 1.7); W.greave("l", "pl", "gold"); W.greave("r", "pl", "gold"); W.helm("pl", "gold", "sallet", glow="lum", room=.022); W.scarf("weed", 1.2, .8, .3); W.cloak("cl2", W.kz - .20 * k, .30, .13, tear=.45)
    for i in range(5): q = (i - 2) * .22; d = np.array([math.sin(q) * .5, .30 + .10 * abs(i - 2), 1.]); W.put(f"fin{i}", blade(W.hc + np.array([math.sin(q) * .06, .03, .10]) * k, d, (0, 1, 0), (.20 - .035 * abs(i - 2)) * k, .024 * k, .003 * k, W.one("head"), .7, .1), "gold")
    barnacles(W, W.b.sh["l"] + np.array([.03, -.03, .09]) * k, "clavicle_l", 10); barnacles(W, W.b.sh["r"] + np.array([-.02, .03, .09]) * k, "clavicle_r", 7); trident(W, "lt", "gold", .95, .80, .9)
    for i in range(5): creep(W, f"wd{i}", "weed", W.b.sh["l"] + np.array([.0, .02 - .02 * i, .08]) * k, (.3, -.3 + .2 * i, -1), 10, .045, .008, .036, on=W.tor)
foe_add("drowned_guard", h=2.02, body=dict(muscle=.4, weight=-.1), dress=drowned_guard, two=-.36, block=True, bend=5, glow=2.4, attacks=simple(Attack1=(1.7, [(.62, A_), (1.05, B_)]), Attack2=(1.6, [(.80, TH)]), Special=(1.4, [(.7, C_)])))


def sea_dancer(W):
    """A guest at the ball. Her card is still full."""
    k = W.k; dyes(g1=("#3c7a82", "silk"), g2=("#a9b8a8", "silk"), g3=("#6a4a78", "silk"), gold=("#b09a5a", "metal"), pearl=("#d8d4c4", "bone")); wet_skin(); glow("ey", (.55, 1., .95)); surfaces.SURF["mask"] = dict(a=(.62, .60, .52), b=(.34, .36, .33), r=.30, wear=(.8, .78, .7), w=.3)
    stump(W, "void"); W.hood("g3", .016, .006, "void", (.062, .10), .02); W.sleeves("g2", 1.30, 1.5, .20, trim="gold"); W.torso("g1", .011, .06, .05, folds=.5, trim="gold"); W.skirt("s1", "g2", .10 * k, flare=.30, folds=15, depth=.030, tear=.30, follow=.55); W.skirt("s2", "g1", .30 * k, a0=.35, a1=TAU - .35, flare=.30, folds=12, depth=.030, tear=.22, follow=.5, trim="gold", orn=("corner", -.6, 1., 0, .35)); W.skirt("s3", "g3", .66 * k, a0=.8, a1=TAU - .8, flare=.22, folds=10, depth=.024, tear=.30, follow=.5); W.belt("gold", .020, gap=.022); W.sash("g3", 1, .7); W.hands("drown", 1.35); talons(W, "mask", .045); W.calm = True; W.helm("mask", None, "mask", glow="ey", room=.004); necklace(W, "gold", .10, .10, .020)
    for i in range(16): q = TAU * i / 16; W.put(f"pl{i}", lathe(W.hc + np.array([math.cos(q) * (W.hr[0] + .022 * k), math.sin(q) * (W.hr[1] + .022 * k), .050 * k]), (0, 0, 1), [(-.008 * k, .001), (-.004 * k, .007 * k), (.004 * k, .007 * k), (.008 * k, .001)], W.one("head"), 7), "pearl")
    for i in range(5): q = (i - 2) * .30; d = np.array([math.sin(q), .35, math.cos(q)]); W.put(f"cr{i}", blade(W.hc + d * np.array([.085, .06, .095]) * k, d, np.cross(d, [0, 1., 0]), (.13 - .02 * abs(i - 2)) * k, .012 * k, .004 * k, W.one("head"), .8), "gold")
def dance_over(M, p, t, name):
    if name in ("Idle", "Walk", "Run"):
        k = M.k; s_ = math.sin(t * 2.6)
        for q, sg in (("l", 1), ("r", -1)): R_ = palm_hand(M, q, (sg * .4, -.8, .1), (0, 0, 1)); M.reach(p, ("arm", q), (sg * (.34 + .03 * s_ * sg) * k + p["loc"].x, (-.34) * k + p["loc"].y, (1.32 + .05 * s_ * sg) * k), (sg * .9, .4, -.3), R_, .85)
    return p
foe_add("sea_dancer", h=1.88, body=dict(sex="female", muscle=-.1, weight=-.6, old=.3), dress=sea_dancer, hold=False, idle="Idle_Loop", walk="Walk_Formal_Loop", run="Jog_Fwd_Loop", over=dance_over, glow=2.2, attacks=simple(Attack1=(1.5, [(.50, A_), (.86, B_)]), Attack2=(1.3, [(.7, SHT)]), Special=(1.9, [(.9, C_)])))
CAST["sea_dancer"]["move"] = lambda M, SP: (M.load(["Walk_Formal_Loop"]), foe(M, SP))[1]


def hollow_diver(W):
    """The kingdom's salvage divers went on working. There is only water in the suit."""
    k = W.k; dyes(suit=("#5a5340", "leather"), suit2=("#3c3a30", "leather"), br=("#8f7440", "metal"), iron=("#3c4648", "metal"), hemp=("#6f6046", "wool"), pale=("#9aa9a0", "bone")); wet_skin()
    stump(W, "void"); W.trousers("suit", 1.7); W.boots("iron", strap="br", buck="br", cuff="suit2", straps=3, loose=.012); W.sleeves("suit", 1.85, 1.7); W.torso("suit", .024, .02, .0, folds=1.8); W.belt("suit2", .044, gap=.044, buck="br"); W.gloves("suit2", 1.70, "br"); rope(W, "hemp", 1)
    w = W.one("head"); c = W.hc + np.array([0, .005, .015]) * k; Rr = W.hr[0] + .080 * k; chest = W.one("spine_03")
    W.put("bowl", lathe(c - np.array([0, 0, Rr * .86]), (0, 0, 1), [(0, Rr * .62), (.004, Rr * .74), (Rr * .30, Rr * .97), (Rr * .85, Rr * 1.03), (Rr * 1.35, Rr * .86), (Rr * 1.70, Rr * .48), (Rr * 1.80, .001)], w, 30), "br"); W.put("collar", lathe(np.array([0, W.hc[1] * .6, W.nz - .085 * k]), (0, 0, 1), [(-.03 * k, .235 * k), (0, .245 * k), (.03 * k, .20 * k), (.075 * k, .155 * k), (.10 * k, .150 * k), (.10 * k, .12 * k)], chest, 30, warp=lambda a, i: 1 + .16 * abs(math.cos(a)) ** 2 * (i < 3)), "br")
    for i in range(10): a = TAU * i / 10; W.put(f"bolt{i}", lathe(np.array([math.cos(a) * .215 * k, W.hc[1] * .6 + math.sin(a) * .20 * k, W.nz - .068 * k]), (0, 0, 1), [(0, .012 * k), (.014 * k, .012 * k), (.020 * k, .001)], chest, 6), "iron")
    for d, r in (((0, -1, .0), .066), ((.95, -.30, 0), .046), ((-.95, -.30, 0), .046), ((0, -.62, .80), .036)):
        d = np.array(d, float); d /= np.linalg.norm(d); o = c + d * Rr * .93; W.put(f"port{r}{d[0]:.1f}", lathe(o, d, [(-.01 * k, r * k), (.022 * k, r * k * 1.08), (.034 * k, r * k * 1.02), (.034 * k, r * k * .80), (.012 * k, r * k * .78)], w, 20), "br"); W.put(f"glass{r}{d[0]:.1f}", lathe(o + d * .010 * k, d, [(0, r * k * .82), (.010 * k, r * k * .5), (.013 * k, .001)], w, 14), "lum")
        [W.put(f"bar{r}{d[0]:.1f}{j}", tube([o + d * .036 * k + x * r * k * .95, o + d * .044 * k, o + d * .036 * k - x * r * k * .95], .0045 * k, w, 6), "br") for j, x in enumerate([np.array([0, 0, 1.]), np.cross(d, [0, 0, 1.])])]
    W.put("hose", tube(spline(np.array([c + np.array([.04, .16, .06]) * k, c + np.array([.10, .30, -.02]) * k, np.array([.12 * k, .24 * k, W.shz - .20 * k]), np.array([.05 * k, .26 * k, W.waist - .1 * k]), np.array([.0, .34 * k, W.kz])]), 24), .017 * k, np.linspace(1, 0, 24)[:, None] * w + np.linspace(0, 1, 24)[:, None] * W.one("pelvis"), 8), "suit2")
    p_, n_, w_ = W.near(W.tor, np.array([0, -.4, W.shz - .22 * k])); W.put("weight", box(p_ + n_ * .04 * k, np.array([1., 0, 0]), np.array([0, 0, 1.]), n_, .085 * k, .065 * k, .022 * k, w_, .2), "iron"); barnacles(W, W.b.sh["l"] + np.array([.02, 0, .06]) * k, "clavicle_l", 12, 1.3)
    c, a, n, f = W.shaft("iron", .62 * k, .18 * k, .022); t = W.tip; w = W.one("hand_r"); W.put("anc", tube([t - a * .12 * k + f * .34 * k + a * -.10 * k, t - a * .02 * k + f * .20 * k, t + a * .04 * k, t - a * .02 * k - f * .20 * k, t - a * .22 * k - f * .34 * k], np.array([.004, .026, .034, .026, .004]) * k, w, 8, .6, up=n), "iron")
    for sg in (-1, 1): W.put(f"fl{sg}", blade(t - a * .10 * k + f * sg * .28 * k, f * sg * .5 - a, f, .20 * k, .055 * k, .010 * k, w, .7), "iron")
foe_add("hollow_diver", h=2.22, body=dict(muscle=.5, weight=.7), dress=hollow_diver, bend=9, slow=1.35, glow=2.4, two=-.14, idle="Zombie_Idle_Loop", attacks=simple(Attack1=(2.2, [(.95, OV)]), Attack2=(2.0, [(.9, C_)]), Special=(2.4, [(1.2, OV)])))


def royal_guardian(W):
    """The Queen's own: twice a man's weight of green bronze, and a wave cut in every plate."""
    k = W.k; dyes(**{**SEA, "pl": ("#3c5c5c", "metal"), "cl": ("#4a2c5c", "silk")}); wet_skin(); stump(W, "void"); W.trousers("mail"); W.boots("lt", strap="lt"); W.sleeves("mail", 1.9, .8); W.torso("mail", .012, .02, .0, folds=.2); W.skirt("ms", "mail", W.kz + .02 * k, flare=.07, folds=9, depth=.010); tabard(W, "cl", W.az + .20 * k, .46, "gold", ("star", .05, .95, .15, .62), .12)
    W.cuirass("pl", "gold", .034, .02, .016); W.faulds("pl", "gold", 5, gap=.052); W.belt("gold", .032, gap=.066, buck="gold"); W.tassets("pl", "gold", W.pz - .28 * k, .42, .80, gap=.064); W.pauldron("l", "pl", "gold", 1.75, 5, flare=.16); W.pauldron("r", "pl", "gold", 1.75, 5, flare=.16); W.vambrace("l", "pl", "gold", full=True); W.vambrace("r", "pl", "gold", full=True); W.gloves("lt", 1.72, "gold"); W.greave("l", "pl", "gold"); W.greave("r", "pl", "gold"); W.helm("pl", "gold", "great", glow="lum", room=.026); W.cloak("cl", W.az + .12 * k, .36, .20, tear=.30, trim="gold")
    for sg in (-1, 1):
        for i in range(4): d = np.array([sg * (.55 + .16 * i), .35 + .10 * i, 1. - .30 * i]); d /= np.linalg.norm(d); W.put(f"fan{sg}{i}", blade(W.hc + np.array([sg * .092, .03, .045 - .020 * i]) * k, d, (0, 1, 0), (.26 - .035 * i) * k, .026 * k, .005 * k, W.one("head"), .7, .08), "gold")
    barnacles(W, W.b.sh["r"] + np.array([-.05, 0, .14]) * k, "clavicle_r", 14, 1.5)
    c, a, n, f = W.shaft("lt", 1.05 * k, .85 * k, .021); t = W.tip; w = W.one("hand_r"); W.put("ax", tube([t + a * .20 * k + f * .06 * k, t + a * .12 * k + f * .24 * k, t - a * .02 * k + f * .31 * k, t - a * .16 * k + f * .24 * k, t - a * .24 * k + f * .06 * k], np.array([.012, .070, .085, .070, .012]) * k, w, 8, .14, up=n), "pl"); W.put("axb", blade(t, a, f, .34 * k, .030 * k, .010 * k, w, .7), "gold"); W.put("axc", blade(t - a * .02 * k, -f, a, .20 * k, .034 * k, .010 * k, w, .8), "gold"); W.put("axs", lathe(t - a * .20 * k, a, [(0, .024 * k), (.01 * k, .034 * k), (.36 * k, .034 * k), (.38 * k, .020 * k)], w, 14), "gold")
foe_add("royal_guardian", h=2.75, body=dict(muscle=1., weight=.4), dress=royal_guardian, two=-.38, block=True, bend=4, slow=1.35, glow=2.4, attacks=leap("royal_guardian"))


def maris(W):
    """Queen Maris: the dress she wore on Lantern Night, the armour she was given afterwards, and the crown on top of both."""
    k = W.k; dyes(pl=("#a28c50", "metal"), pl2=("#4c6e68", "metal"), gn=("#1e5058", "silk"), gn2=("#12303c", "silk"), vio=("#3e2a58", "silk"), pale_=("#a6bcb4", "silk"), trim=("#b89c54", "silk"), lt=("#24343a", "leather"), pearl=("#dcd8c8", "bone"), weed=("#2c4a34", "silk"), pale=("#9aa9a0", "bone")); surfaces.SURF["cl"] = surfaces.SURF.get("gn"); wet_skin(); glow("ey", (.55, 1., .92)); dye("cl", "#1e5058", "silk")
    stump(W, "void"); W.hood("gn2", .016, .008, "void", (.062, .10), .02); W.calm = True; W.helm("pl", None, "mask", glow="ey", room=.004)
    W.boots("pl2", strap=None, straps=0); W.sleeves("pale_", 1.60, 1.7, .10, trim="trim"); W.torso("gn", .012, .04, .0, folds=.4); W.skirt("s1", "pale_", .06 * k, flare=.26, folds=15, depth=.026, tear=.25, follow=.6); W.skirt("s2", "gn", .10 * k, a0=.40, a1=TAU - .40, gap=.026, flare=.30, folds=13, depth=.028, tear=.20, follow=.55, trim="trim", orn=("corner", -.6, 1., 0, .30)); W.skirt("s3", "vio", .46 * k, a0=.75, a1=TAU - .75, gap=.036, flare=.24, folds=11, depth=.026, tear=.35, follow=.5, trim="trim"); W.skirt("pn", "gn2", .22 * k, a0=-.26, a1=.26, gap=.044, flare=.12, folds=1, depth=.003, trim="trim", orn=("star", .05, .95, .30, .80), follow=.8)
    def on(o): x_, y_ = OUV("sun", .5 + o.P[:, 0] / (.24 * k), (o.P[:, 2] - W.waist - .14 * k) / (.24 * k)); m = (o.P[:, 1] < 0) & (np.abs(o.P[:, 0]) < .12 * k) & (o.P[:, 2] > W.waist + .14 * k) & (o.P[:, 2] < W.waist + .38 * k); return np.stack([x_ * m, y_ * m], 1)
    W.cuirass("pl", "pl2", .022, .02, .012, orn=on); W.faulds("pl", "pl2", 3, gap=.036); W.belt("pl", .024, gap=.050); W.pauldron("l", "pl", "pl2", 1.35, 5, flare=.16); W.pauldron("r", "pl", "pl2", 1.10, 3, flare=.08); W.vambrace("l", "pl", "pl2", full=True); W.vambrace("r", "pl", "pl2", full=True); W.hands("drown", 1.7); W.scarf("gn2", 1.1, .6, 0, trim="trim"); W.cloak("gn", .04 * k, .36, .30, tear=.22, trim="trim", orn=("star", .12, .88, .30, .80)); W.halo("pl", .27, .12, .07, 0, .010, .6)
    for i in range(13):   # a crown like a wave breaking
        q = (i - 6) * .235; L = (.24 - .10 * abs(i - 6) / 6 + .035 * (i % 2 == 0)) * k; d = np.array([math.sin(q) * .75, -.25 + .55 * abs(math.sin(q)), 1.0]); d /= np.linalg.norm(d); o = W.hc + np.array([math.sin(q) * (W.hr[0] + .012 * k) / k, -math.cos(q) * (W.hr[1] + .014 * k) / k, .062]) * k; W.put(f"cw{i}", blade(o, d, np.cross(d, [math.sin(q), -math.cos(q), 0]), L, .015 * k, .005 * k, W.one("head"), .75, .06), "pl")
        W.put(f"cp{i}", lathe(o + d * L * .30 + np.array([math.sin(q), -math.cos(q), 0]) * .006 * k, (0, 0, 1), [(-.007 * k, .001), (0, .0075 * k), (.007 * k, .001)], W.one("head"), 7), "pearl")
    W.put("cband", lathe(W.hc + np.array([0, .002, .048]) * k, (0, -.08, 1), [(0, W.hr[0] + .012 * k), (.001, W.hr[0] + .024 * k), (.026 * k, W.hr[0] + .024 * k), (.027 * k, W.hr[0] + .012 * k)], W.one("head"), 36, warp=lambda a, i: 1 + .16 * abs(math.sin(a)) ** 2), "pl"); necklace(W, "pl", .11, .16, .030); barnacles(W, W.b.sh["l"] + np.array([.04, 0, .12]) * k, "clavicle_l", 9)
    trident(W, "pl2", "pl", 1.20, .95, 1.25, "lum")
def maris_move(M, SP): foe(M, SP); M.load(["Walk_Formal_Loop", "Fixing_Kneeling"]); F_ = len(M.C["Fixing_Kneeling"]); M.clip("Yield", [(0, "Sword_Idle", 0), (1.0, "Fixing_Kneeling", F_ * .45), (2.4, "Fixing_Kneeling", F_ * .5)], lambda p, t: p, step=2)
foe_add("maris", h=2.30, body=dict(sex="female", old=.45, race={CA: .5, AS: .5}, muscle=.3, weight=-.3), dress=maris, two=-.36, block=True, glow=2.4, attacks=leap("maris")); CAST["maris"]["move"] = maris_move
folk_add("linnet", h=1.12, seed=341, body=dict(sex="female", old=0., race={AF: 1}, child=1.), chance=.12, skin=SKN("young_african_female", (.86, .84, .80), red=.1), hair=("ponytail01",), haircol="#15100c", eyes="brown", brows=6, dress=gown("#c9b98c", "#e0d8c0", "#3f6f86"), detail=.75)
folk_add("sea_guest", h=1.80, seed=342, body=dict(sex="male", old=.4, race={AS: .5, CA: .5}, muscle=.1, weight=.1), skin=SKN("middleage_asian_male", (.90, .82, .74), red=.2, beard=.4), hair=("short01",), haircol="#1a1410", eyes="brown", brows=8, dress=R.scholar("#9fb0a4", "#1f4a56", "#a8904c"))
folk_add("sea_guest_b", h=1.68, seed=343, body=dict(sex="female", old=.5, race={CA: 1}, muscle=-.1, weight=.2), skin=SKN(FC, (.92, .82, .74), red=.25, age=.3), hair=("bob02",), haircol="#5a4630", eyes="blue", brows=7, dress=gown("#3a6a74", "#c0c4ac", "#5a3a66", None, None))


# -------------------------------------------------------------------------------- the Sovereign again, after the user's picture
def branch(W, name, o, d, L, r, w, mat, out=(0, 0, 1), tines=2, bend=.35, seg=7):
    """Something between an antler and a coral: one stem that curls towards `out` and lets go of a few points on the way."""
    d = np.asarray(d, float) / np.linalg.norm(d); out = np.asarray(out, float); out = out - d * (out @ d); out /= max(np.linalg.norm(out), 1e-6); t = np.linspace(0, 1, 14); P = np.array([o + d * L * x + out * L * bend * (x * x - .35 * math.sin(x * 5.2) * .3) for x in t])
    W.put(name, tube(P, r * (1.05 - t) ** .75 + .0006, w, seg, .72, up=out), mat)
    for i in range(tines):
        j = 4 + int(i * 6 / max(1, tines)); g = P[j + 1] - P[j - 1]; g /= np.linalg.norm(g); s_ = np.cross(g, out) * (1 if i % 2 else -1); q = g * .75 + s_ * .55 - out * .25; q /= np.linalg.norm(q); l = L * (.40 - .07 * i); u = np.linspace(0, 1, 8)
        W.put(f"{name}t{i}", tube(np.array([P[j] + q * l * x + g * l * .35 * x * x for x in u]), r * (.70 - .08 * i) * (1.02 - u) ** .8 + .0005, w, 5, .8, up=out), mat)
def stone(W, name, c, n, r, w, ring, gem="lum", tall=1.35):
    """A sea-green stone in a raised setting."""
    n = np.asarray(n, float) / np.linalg.norm(n); up = np.array([0, 0, 1.]); up = up - n * (up @ n); up /= np.linalg.norm(up); wp = lambda a, i: 1 + (tall - 1) * abs(math.sin(a)) ** 2; ref = np.cross(up, n)
    W.put(name, lathe(c, n, [(-.3 * r, r * 1.28), (.10 * r, r * 1.34), (.34 * r, r * 1.16), (.30 * r, r * .92), (.0, r * .90)], w, 22, ref, wp), ring); W.put(name + "g", lathe(c, n, [(-.05 * r, r * .92), (.24 * r, r * .86), (.46 * r, r * .55), (.54 * r, .0005)], w, 18, ref, wp), gem)

def maris_v2(W):
    """Queen Maris as the sea has kept her: the dress is still the one from Lantern Night, but the armour has gone on growing."""
    k = W.k; dyes(pl=("#54492f", "metal"), pl2=("#a88f4e", "metal"), gn=("#17474e", "silk"), gn2=("#0f2a34", "silk"), vio=("#33244a", "silk"), pale_=("#8fa8a2", "silk"), trim=("#a88c4c", "silk"), lt=("#24343a", "leather"), pearl=("#dcd8c8", "bone"), weed=("#2c4a34", "silk"), pale=("#9aa9a0", "bone"), wh=("#c3cdc8", "silk")); surfaces.SURF["cl"] = surfaces.SURF.get("gn"); wet_skin(); glow("lum", (.03, .52, .36)); glow("ey", (.55, 1., .92)); dye("cl", "#1e5058", "silk"); rng = np.random.default_rng(11)
    stump(W, "void"); W.hood("gn2", .016, .008, "void", (.062, .10), .02); W.calm = True; W.helm("pl2", None, "mask", glow="ey", room=.004)
    W.boots("pl", strap=None, straps=0); W.sleeves("pale_", 1.60, 1.7, .10, trim="trim"); W.torso("gn", .012, .04, .0, folds=.4); W.skirt("s1", "pale_", .06 * k, flare=.30, folds=15, depth=.028, tear=.35, follow=.6); W.skirt("s2", "gn", .10 * k, a0=.40, a1=TAU - .40, gap=.026, flare=.34, folds=13, depth=.030, tear=.32, follow=.55, trim="trim", orn=("corner", -.6, 1., 0, .30)); W.skirt("s3", "vio", .46 * k, a0=.75, a1=TAU - .75, gap=.036, flare=.26, folds=11, depth=.026, tear=.40, follow=.5, trim="trim"); W.skirt("pn", "gn2", .22 * k, a0=-.26, a1=.26, gap=.044, flare=.12, folds=1, depth=.003, trim="trim", orn=("star", .05, .95, .30, .80), follow=.8)
    def on(o): x_, y_ = OUV("sun", .5 + o.P[:, 0] / (.24 * k), (o.P[:, 2] - W.waist - .14 * k) / (.24 * k)); m = (o.P[:, 1] < 0) & (np.abs(o.P[:, 0]) < .12 * k) & (o.P[:, 2] > W.waist + .14 * k) & (o.P[:, 2] < W.waist + .38 * k); return np.stack([x_ * m, y_ * m], 1)
    W.cuirass("pl", "pl2", .022, .02, .014, ribs=3, orn=on); W.faulds("pl", "pl2", 4, gap=.036); W.belt("pl2", .026, gap=.050); W.tassets("pl", "pl2", W.pz - .24 * k, .40, .72, gap=.060); W.vambrace("l", "pl", "pl2", full=True); W.vambrace("r", "pl", "pl2", full=True); W.hands("drown", 1.7); W.scarf("gn2", 1.1, .6, 0, trim="trim"); W.cloak("gn", .04 * k, .38, .32, tear=.34, trim="trim", orn=("star", .12, .88, .30, .80))
    for q, size, n in (("l", 1.62, 8), ("r", 1.36, 6)):      # shoulders that broke like a wave and stayed
        W.pauldron(q, "pl", "pl2", size, 5, flare=.20); sg = 1 if q == "l" else -1; C = W.b.sh[q]; w = W.mix({"clavicle_" + q: .55, "upperarm_" + q: .45}); R_ = .112 * k * size * 1.10
        for i in range(n):
            a = -1.15 + 2.3 * i / (n - 1); b_ = np.array([sg * .62, math.sin(a) * .95, .55 + .55 * math.cos(a)]); b_ /= np.linalg.norm(b_); L = (.20 + .13 * math.cos(a * 1.1) + .03 * (i % 2)) * k * size / 1.5; branch(W, f"sp{q}{i}", C + b_ * R_ * .90, b_ + np.array([sg * .45, .10, .25]), L, (.030 if i % 2 else .025) * k, w, "pl2" if i % 2 else "pl", (sg * -.35, .25, 1.), i % 2, .60)
        fr = np.array([sg * .42, -.86, .30]); p_, n_, _ = W.near(W.parts[f"pauldron_{q}0"][0] if hasattr(W, "parts") and f"pauldron_{q}0" in W.parts else W.b, C + fr / np.linalg.norm(fr) * R_); c_ = C + fr / np.linalg.norm(fr) * R_ * 1.0; stone(W, f"gem{q}", c_, fr, (.036 if q == "l" else .031) * k, w, "pl2")
    for q, sg in (("l", 1), ("r", -1)):      # fins along the forearm
        e, h_ = W.b.el[q], W.b.wr[q]; ax = (h_ - e) / np.linalg.norm(h_ - e); o_ = np.array([sg * .8, .75, .35]); o_ -= ax * (o_ @ ax); o_ /= np.linalg.norm(o_)
        for i in range(4): c_ = e + (h_ - e) * (.18 + .20 * i); branch(W, f"fn{q}{i}", c_ + o_ * .040 * k, o_ * .8 - ax * .75, (.17 - .024 * i) * k, .012 * k, W.one("lowerarm_" + q), "pl2" if i % 2 else "pl", -ax, 0, .4)
    hd = W.one("head"); hr = W.hr
    W.put("cband", lathe(W.hc + np.array([0, .002, .046]) * k, (0, -.08, 1), [(0, hr[0] + .012 * k), (.001, hr[0] + .025 * k), (.016 * k, hr[0] + .030 * k), (.032 * k, hr[0] + .024 * k), (.033 * k, hr[0] + .012 * k)], hd, 36, warp=lambda a, i: 1 + .16 * abs(math.sin(a)) ** 2), "pl2")
    for i in range(11):   # the crown: what a crown is after twenty years on the sea bed
        q = (i - 5) * .385; back = abs(i - 5) / 5; d = np.array([math.sin(q) * (.80 + .35 * back), -.16 * math.cos(q) + .10, 1.15 - .55 * back]); L = (.26 + .16 * math.sin(min(1., back * 1.7) * math.pi * .62) - .13 * max(0, back - .7) / .3 + rng.uniform(-.02, .02)) * k; o = W.hc + np.array([math.sin(q) * (hr[0] + .014 * k) / k, -math.cos(q) * (hr[1] + .018 * k) / k, .064]) * k
        branch(W, f"cw{i}", o, d, L, (.0245 - .006 * back) * k, hd, "pl2" if i % 2 == 0 else "pl", (math.sin(q), .15, .5) if i != 5 else (0, .4, .2), 2 if i % 2 else 1, .62)
    stone(W, "gemc", W.hc + np.array([0, -(hr[1] + .034 * k) / k, .070]) * k, (0, -1, .1), .024 * k, hd, "pl2", tall=1.6)
    stone(W, "gemb", np.array([0, -.0, W.waist + .005 * k]) + W.near(W.tor, np.array([0, -.5, W.waist]))[0] * [1, 1, 0] + np.array([0, -.052 * k, 0]), (0, -1, 0), .034 * k, W.one("pelvis"), "pl2", tall=1.5)
    ch = W.one("spine_03")
    for i in range(26):   # her hair, come loose from under the hood
        sg = 1 if i % 2 else -1; j = i // 2; x0 = .062 + .003 * (j % 4); a_ = W.hc + np.array([sg * x0, -.040 - .004 * (j % 3), -.004 - .003 * j]) * k; z1 = W.shz - (.12 + .24 * rng.random()) * k; m_ = np.array([sg * (.070 + .05 * rng.random()) * k, W.hc[1] - .105 * k, W.nz - .02 * k]); e_ = np.array([sg * (.035 + .11 * rng.random()) * k, 0, z1]); p_, n_, _w = W.near(W.tor, np.array([e_[0], -.5, z1])); e_ = p_ + np.array([0, -.052, 0]) * k; P = spline(np.array([a_, a_ * .45 + m_ * .55 + np.array([sg * .012, -.012, 0]) * k, m_, m_ * .45 + e_ * .55 + np.array([0, -.022, 0]) * k, e_]), 18); t = np.linspace(0, 1, 18); wt = np.clip((t - .25) / .35, 0, 1)[:, None]
        W.put(f"hr{i}", tube(P, (.0072 * np.sin(np.pi * np.clip(t * .9 + .12, 0, 1)) + .0008) * k, hd * (1 - wt) + ch * wt, 5, .45, up=(0, -1, 0)), "wh")
    necklace(W, "pl2", .11, .16, .030); barnacles(W, W.b.sh["l"] + np.array([.04, 0, .12]) * k, "clavicle_l", 9); barnacles(W, W.b.sh["r"] + np.array([-.03, 0, .12]) * k, "clavicle_r", 7)
    # the trident: a royal thing first and a weapon second, and heavy
    c, a, n, f = W.shaft("pl", 1.20 * k, .95 * k, .0185); t = W.tip; w = W.one("hand_r")
    W.put("tr_s", lathe(t - a * .20 * k, a, [(0, .018 * k), (.01 * k, .032 * k), (.04 * k, .026 * k), (.10 * k, .024 * k), (.13 * k, .040 * k), (.18 * k, .046 * k), (.24 * k, .034 * k), (.27 * k, .018 * k)], w, 16), "pl2"); W.put("tr_m", blade(t + a * .04 * k, a, f, .46 * k, .027 * k, .012 * k, w, .60), "pl2")
    for sg in (-1, 1):
        g = f * sg; X = lambda x, y: t + g * x * k + a * y * k
        W.put(f"tr_a{sg}", tube(spline(np.array([X(.0, -.03), X(.075, -.015), X(.135, .06), X(.128, .17), X(.105, .27), X(.122, .41)]), 24), np.interp(np.linspace(0, 1, 24), [0, .3, .7, 1], [.022, .023, .015, .001]) * k, w, 9, .62, up=n), "pl2")
        for j, (x, y, l) in enumerate(((.128, .12, .10), (.118, .235, .085))): W.put(f"tr_c{sg}{j}", blade(X(x, y), g * .8 + a * -.55, a, l * k, .014 * k, .006 * k, w, .9, 0., 8, .35), "pl")
        W.put(f"tr_d{sg}", blade(X(.018, .16), g * .55 + a * -.75, a, .085 * k, .012 * k, .005 * k, w, .9, 0., 8), "pl"); W.put(f"tr_w{sg}", tube(spline(np.array([X(.02, -.16), X(.075, -.12), X(.085, -.05), X(.05, .0)]), 12), np.interp(np.linspace(0, 1, 12), [0, .5, 1], [.004, .013, .006]) * k, w, 7, .6, up=n), "pl")
        stone(W, f"tr_g{sg}", t + a * .035 * k + n * sg * .034 * k, n * sg, .030 * k, w, "pl2", tall=1.4)
        W.put(f"tr_t{sg}", tube(spline(np.array([t - a * .20 * k, t - a * .28 * k + g * .05 * k, t - a * .46 * k + g * .04 * k + n * .03 * k]), 10), np.linspace(.010, .002, 10) * k, w, 5, .3), "cl")
foe_add("maris_v2", h=2.30, body=dict(sex="female", old=.45, race={CA: .5, AS: .5}, muscle=.3, weight=-.3), dress=maris_v2, two=-.36, block=True, glow=2.6, attacks=leap("maris_v2")); CAST["maris_v2"]["move"] = maris_move
