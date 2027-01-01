"""What each downloaded body needs. Folder names are the unpacked downloads; see refit.py."""
import numpy as np
F = ["thumb", "index", "middle", "ring", "pinky"]
NEXT = {"pelvis": "spine_01", "spine_01": "spine_02", "spine_02": "spine_03", "spine_03": "neck_01", "neck_01": "head"}; SIDE = {}
for q in "lr":
    NEXT.update({f"clavicle_{q}": f"upperarm_{q}", f"upperarm_{q}": f"lowerarm_{q}", f"lowerarm_{q}": f"hand_{q}", f"hand_{q}": f"middle_01_{q}", f"thigh_{q}": f"calf_{q}", f"calf_{q}": f"foot_{q}", f"foot_{q}": f"ball_{q}"})
    for f in F: NEXT.update({f"{f}_01_{q}": f"{f}_02_{q}", f"{f}_02_{q}": f"{f}_03_{q}"})
    SIDE[f"hand_{q}"] = (f"index_01_{q}", f"pinky_01_{q}")
def lum(a): return (a @ np.array([.3, .59, .11], np.float32))[:, None]
def tone(k=1., sat=1., tint=(1, 1, 1), gam=1.):
    return lambda a: np.power(np.clip((lum(a) + (a - lum(a)) * sat) * k, 0, 1), gam) * np.array(tint, np.float32)
MIX = [(r"mixamorig:Hips", "pelvis"), (r"mixamorig:Spine", "spine_01"), (r"mixamorig:Spine1", "spine_02"), (r"mixamorig:Spine2", "spine_03"), (r"mixamorig:Neck", "neck_01"), (r"mixamorig:Head", "head")]
for Q, q in (("Left", "l"), ("Right", "r")):
    MIX += [(f"mixamorig:{Q}Shoulder", f"clavicle_{q}"), (f"mixamorig:{Q}Arm", f"upperarm_{q}"), (f"mixamorig:{Q}ForeArm", f"lowerarm_{q}"), (f"mixamorig:{Q}Hand", f"hand_{q}"), (f"mixamorig:{Q}UpLeg", f"thigh_{q}"), (f"mixamorig:{Q}Leg", f"calf_{q}"), (f"mixamorig:{Q}Foot", f"foot_{q}"), (f"mixamorig:{Q}ToeBase", f"ball_{q}")]
    MIX += [(f"mixamorig:{Q}Hand{f.title()}([123])", rf"{f}_0\1_{q}") for f in F]
CUL = [("hips", "pelvis"), ("spine", "spine_01"), ("chest", "spine_03"), ("neck", "neck_01"), ("head", "head")]
for Q, q in (("L", "l"), ("R", "r")):
    CUL += [(f"{Q}_shoulder", f"clavicle_{q}"), (f"{Q}_arm", f"upperarm_{q}"), (f"{Q}_elbow", f"lowerarm_{q}"), (f"{Q}_wrist", f"hand_{q}"), (f"{Q}_leg", f"thigh_{q}"), (f"{Q}_knee", f"calf_{q}"), (f"{Q}_ankle", f"foot_{q}"), (f"{Q}_foot", f"ball_{q}")]
    CUL += [(f"{Q}_{s}([123])", rf"{f}_0\1_{q}") for s, f in zip(["thumb", "point", "middle", "ring", "pink"], F)]
ARP = [("root\\.x", "pelvis"), ("spine_01\\.x", "spine_02"), ("neck\\.x", "neck_01"), ("head\\.x", "head")] + [(f"c_tail_0{i}\\.x", f"cloak_0{i + 1}") for i in range(4)]
for q in "lr":
    ARP += [(f"shoulder\\.{q}", f"clavicle_{q}"), (f"arm_stretch\\.{q}", f"upperarm_{q}"), (f"forearm_stretch\\.{q}", f"lowerarm_{q}"), (f"hand\\.{q}", f"hand_{q}"), (f"thigh_stretch\\.{q}", f"thigh_{q}"), (f"leg_stretch\\.{q}", f"calf_{q}"), (f"foot\\.{q}", f"foot_{q}"), (f"toes_01\\.{q}", f"ball_{q}")]
    ARP += [(f"{f}([123])\\.{q}", rf"{f}_0\1_{q}") for f in F]
UE = [("pelvis", "pelvis"), ("spine_01", "spine_01"), ("spine_0[23]", "spine_02"), ("spine_0[45]", "spine_03"), ("neck_01", "neck_01"), ("head", "head")]
for q in "lr":
    UE += [(f"{b}_{q}", f"{b}_{q}") for b in ("clavicle", "upperarm", "lowerarm", "hand", "thigh", "calf", "foot", "ball")] + [(f"{f}_0([123])_{q}", rf"{f}_0\1_{q}") for f in F]
MAN = dict(next=NEXT, side=SIDE)
def steel(rough=.42, metal=.85):
    def f(n, m, p):
        for s, v in (("Roughness", rough), ("Metallic", metal)):
            if not p.inputs[s].is_linked: p.inputs[s].default_value = v
    return f
def hue(frm, to, k=1., rest=None):
    """Turns one strong colour (a channel test) into another, keeps the rest."""
    def f(a):
        s = np.clip((a[:, 0:1] - a[:, 2:3]) * 2.2 - .15, 0, 1) if frm == "warm" else np.ones_like(a[:, :1]); b = rest(a) if rest else a
        return b * (1 - s) + a.max(1, keepdims=True) * np.array(to, np.float32) * k * s
    return f
def violet(to, k=1., rest=None):
    """Purple light becomes another; greys are left alone."""
    def f(a):
        s = np.clip((np.maximum(a[:, 2:3], a[:, 0:1]) - a[:, 1:2]) * 4. - .12, 0, 1); b = rest(a) if rest else a
        return b * (1 - s) + a.max(1, keepdims=True) * np.array(to, np.float32) * k * s
    return f
def mirror(d):
    """Joints of the +x side given once: +x in the file is the left hand."""
    o = {}
    for n, v in d.items():
        if n.endswith("_l") or n.endswith(".L"): o[n] = v; o[n[:-1] + ("r" if n[-1] == "l" else "R")] = (-v[0], v[1], v[2])
        else: o[n] = v
    return o
BEAST = {"hips": "spine", "spine": "chest", "chest": "neck", "neck": "head"}
for q in "LR": BEAST.update({f"upper_arm.{q}": f"forearm.{q}", f"forearm.{q}": f"hand.{q}", f"thigh.{q}": f"shin.{q}", f"shin.{q}": f"foot.{q}"})
W3 = r"(?:\.\d+)?"
HOUND = [(r"DEF-spine\.00[45]", "hips"), (r"DEF-spine\.00[67]", "spine"), (r"DEF-spine\.008", "chest"), (r"DEF-spine\.(?:009|010)", "neck"), (r"DEF-spine\.011", "head"), (r"DEF-breast.*", "chest"), (r"DEF-pelvis.*", "hips"), (r"DEF-shoulder.*", "chest")]
PRED = [(r"DEF-spine(?:\.001)?", "hips"), (r"DEF-spine\.00[23]", "spine"), (r"DEF-spine\.004", "neck"), (r"DEF-spine\.005", "neck"), (r"DEF-spine\.006", "head"), (r"DEF-Breast.*", "chest"), (r"DEF-belly.*", "spine"), (r"DEF-shoulder.*", "chest"), (r"DEF-pelvis.*", "hips"), (r"DEF-tail\.00[12]", "tail"), (r"DEF-tail\.00[34]", "tail2"), (r"pivot.*", "head"), (r"DEF-f_pinky\.0\d.*", "head")]
ORC = [("Bip001 Pelvis", "hips"), ("Bip001 Spine1?", "spine"), ("Bip001 Spine2", "chest"), ("Bip001 Neck", "neck"), ("Bip001 Head", "head"), (r"(?i).*(?:axe|weapon|prop|box).*", "hand.R")]
for q in "LR":
    HOUND += [(rf"DEF-front_thigh\.{q}{W3}", f"upper_arm.{q}"), (rf"DEF-front_shin\.{q}{W3}", f"forearm.{q}"), (rf"DEF-front_(?:foot|toe)\.{q}{W3}", f"hand.{q}"), (rf"DEF-thigh\.{q}{W3}", f"thigh.{q}"), (rf"DEF-shin\.{q}{W3}", f"shin.{q}"), (rf"DEF-(?:foot|toe)\.{q}{W3}", f"foot.{q}")]
    PRED += [(rf"DEF-thigh\.{q}{W3}", f"upper_arm.{q}"), (rf"DEF-shin\.{q}{W3}", f"forearm.{q}"), (rf"DEF-(?:foot|r_\w+)(?:\.\d+)?\.{q}{W3}", f"hand.{q}"), (rf"DEF-upper_arm\.{q}{W3}", f"thigh.{q}"), (rf"DEF-forearm\.{q}{W3}", f"shin.{q}"), (rf"DEF-(?:hand|f_\w+)(?:\.\d+)?\.{q}{W3}", f"foot.{q}")]
    ORC += [(f"Bip001 {q} UpperArm", f"upper_arm.{q}"), (f"Bip001 {q} Forearm", f"forearm.{q}"), (f"Bip001 {q} Hand", f"hand.{q}"), (f"Bip001 {q} Thigh", f"thigh.{q}"), (f"Bip001 {q} Calf", f"shin.{q}"), (f"Bip001 {q} Foot", f"foot.{q}")]
RIGI = [("spine", "pelvis"), (r"spine\.001", "spine_01"), (r"spine\.002", "spine_02"), (r"spine\.003", "spine_03"), (r"spine\.00[45]", "neck_01"), (r"spine\.006", "head")]
for Q, q in (("L", "l"), ("R", "r")): RIGI += [(f"shoulder\\.{Q}", f"clavicle_{q}"), (f"upper_arm\\.{Q}", f"upperarm_{q}"), (f"forearm\\.{Q}", f"lowerarm_{q}"), (f"hand\\.{Q}", f"hand_{q}"), (f"thigh\\.{Q}", f"thigh_{q}"), (f"shin\\.{Q}", f"calf_{q}"), (f"foot\\.{Q}", f"foot_{q}"), (f"toe\\.{Q}", f"ball_{q}")]
ARMS = dict(weapon={"hand_r": 1, "hand_l": 1})
def girth(n):
    """Rough half-thickness of each part, as a share of height."""
    n = n.lower()
    for k, v in (("hips", .09), ("pelvis", .09), ("spine", .085), ("chest", .10), ("neck", .05), ("head", .055), ("clav", .045), ("upper", .042), ("lower", .034), ("fore", .034), ("hand", .03), ("middle", .02), ("thigh", .055), ("calf", .042), ("shin", .042), ("foot", .035), ("ball", .03)):
        if k in n: return v
    return .05
def loose_props(p, H):      # the bow, arrow, sword and scabbard laid out beside the body, and the sword on its hip
    c, u = p.mean(0), 16.85 / H; return abs(c[0]) * u > 5.0 or (p[:, 0].min() * u < -2.3 and p[:, 2].max() * u < 9.2 and p[:, 2].min() * u > 3.5 and c[0] < 0)
def flip(d):
    """Joints of a figure that sculpts.py has turned about: left is right."""
    return {(n[:-1] + ("r" if n[-1] == "l" else "l") if n[-2:] in ("_l", "_r") else n): (-v[0], v[1], v[2]) for n, v in d.items()}
LEVEL = dict(SIDE, pelvis=("thigh_r", "thigh_l"), spine_03=("upperarm_r", "upperarm_l"))      # a leaning stance stood up straight
def robed(n): return .055 if "cloak" in n else girth(n)
def seg(p, a, b):
    a, b = np.array(a), np.array(b); d = b - a; t = np.clip(((p - a) @ d) / (d @ d), 0, 1); return np.linalg.norm(p - a - t[:, None] * d, axis=1)
def parts_below(legs_l, legs_r, r, front, z0):
    """Below the hips: 1 left leg, 2 right leg, 3 the cloth in front, 4 whatever else hangs; 0 above. (file axes)"""
    def f(p):
        l, q = [np.min([seg(p, a, b) for a, b in g], axis=0) for g in (legs_l, legs_r)]; c = np.where(np.minimum(l, q) < r, np.where(l < q, 1, 2), 4); c[front(p)] = 3; c[p[:, 2] > z0] = 0; return c
    return f
NEM = parts_below([((.11, -.13, .14), (.18, -.27, -.30)), ((.18, -.27, -.30), (.28, -.23, -.84)), ((.28, -.23, -.88), (.30, -.43, -.93))], [((-.08, -.08, .14), (-.15, 0, -.29)), ((-.15, 0, -.29), (-.17, .03, -.84)), ((-.17, .03, -.88), (-.31, -.06, -.93))], .125,
    lambda p: (p[:, 0] > -.14) & (p[:, 0] < .085) & (p[:, 1] < -.165) & (p[:, 2] < .10), -.02)
def also(f, more):
    """The same, with other places named after: (which points, number)."""
    def g(p):
        c = f(p)
        for m, k in more: c[m(p)] = k
        return c
    return g
VOI = also(parts_below([((.05, -.10, -.02), (.08, -.20, -.36)), ((.08, -.20, -.36), (.18, -.10, -.80)), ((.18, -.06, -.86), (.20, -.33, -.89))], [((-.16, -.03, -.02), (-.20, 0, -.37)), ((-.20, 0, -.37), (-.17, .08, -.80)), ((-.15, .10, -.87), (-.34, 0, -.89))], .115,
    lambda p: (p[:, 0] > -.152) & (p[:, 0] < -.048) & (p[:, 1] < -.115) & (p[:, 2] < .02), -.09), [(lambda p: (p[:, 0] > .15) & (p[:, 1] < -.14) & (p[:, 2] > -.20) & (p[:, 2] < 0), 0), (lambda p: (p[:, 0] * .45 + p[:, 1] * .89 > np.where(p[:, 2] > .02, .085, .12)) & (p[:, 2] > -.125), 5)])
VOI2 = also(VOI, [(lambda p: VOI(p) == 5, 0), (lambda p: (p[:, 1] > np.where(p[:, 2] > 0, .15, .168)) & (p[:, 2] > -.13), 5)])      # once slabs.py has squared the disc to his back
def arm_a(p): x = np.abs(p[:, 0]); return (x > np.interp(p[:, 2], [-.2, 0, .18, .24, .34], [.24, .235, .225, .19, .185])) & (p[:, 2] > -.22) & (p[:, 2] < .34) & (p[:, 1] < .005) & (x < .37)
AL = [((.10, -.17, .05), (.155, -.19, -.40)), ((.155, -.19, -.40), (.19, -.08, -.83)), ((.19, -.08, -.90), (.20, -.30, -.92))]
AUR = also(parts_below(AL, [tuple((-x, y, z) for x, y, z in q) for q in AL], .135, lambda p: (np.abs(p[:, 0]) < .09) & (p[:, 1] < -.25) & (p[:, 2] < .14), -.04), [(lambda p: (p[:, 1] > -.075) & (p[:, 2] < -.02) & (p[:, 2] > -.62), 4), (lambda p: (np.abs(p[:, 0]) > .235) & (p[:, 2] > -.22), 0), (lambda p: (p[:, 1] > .005) & (p[:, 2] > .20) | (np.abs(p[:, 0]) > .37) & (p[:, 2] > .25), 5), (lambda p: arm_a(p) & (p[:, 0] > 0), 6), (lambda p: arm_a(p) & (p[:, 0] < 0), 7)])
def by_part(f): return [((lambda p, k=k: f(p) == k), w) for k, w in ((5, {"spine_03": 1.}), (6, "(upperarm|lowerarm|hand|middle_01)_l"), (7, "(upperarm|lowerarm|hand|middle_01)_r"), (1, "(thigh|calf|foot|ball)_l"), (2, "(thigh|calf|foot|ball)_r"), (4, "cloak"))]
def rags(p, top):
    """The cape, the torn skirt and the belt of the old Undone."""
    return "cloak_04" in top or (p[:, 2].min() < .35 and p[:, 2].max() > 1.2) or (top[0] == "pelvis" and np.ptp(p[:, 2]) < .1)
def loosen(p):
    """Room for a broader back and thicker thighs under it."""
    return np.stack([p[:, 0] * 1.12, p[:, 1] * 1.10 - .10 * np.clip((.03 - p[:, 1]) / .08, 0, 1) * np.clip((p[:, 2] - .2) / .5, 0, 1), p[:, 2]], 1)
RAGS = dict(wear=rags, loosen=loosen, weapon={b: 1 for b in ["Root", "pelvis", "spine_01", "spine_02", "spine_03", "neck_01", "head"] + [f"{a}_{q}" for a in ("clavicle", "upperarm", "lowerarm", "hand", "thigh", "calf", "foot", "ball") for q in "lr"] + [f"cloak_0{i}" for i in (1, 2, 3, 4)]})
RECIPES = {
    # rank and file: plate gone dull and brown
    "hollowed_knight": dict(MAN, **ARMS, src="medieval_knight__sculpture__game_ready", map=MIX, tris=30000, drop=r"^Object_(85|89|93)(\.\d+)?$", grade=tone(1.0, .5, (1.0, .88, .74), 1.15)),
    # heraldic red becomes the deep blue of the old Watch
    "oathbound_captain": dict(MAN, **ARMS, src="the_forgotten_knight", map=ARP, tris=60000, drop=r"sword_mat|roses_mat|eye_plug", grade=hue("warm", (.10, .19, .46), .9)),
    "oathbroken_3": dict(MAN, **ARMS, base="oathbroken", src="cursed_knight_-_ue5_character_game_ready", map=UE, tris=60000, drop=r"Heavy_Sword|Scabbared|Dagger|Sword", rigid_parts=r"Shield|Body_Armor", grade=tone(1.15, 1.)),
    "hollow_acolyte": dict(MAN, **ARMS, src="cultist_tpose", map=CUL, tris=20000, grade=tone(1.6, 1., (1.0, .95, .86))),
    "poacher": dict(MAN, **ARMS, least=.35, src="game_ready_pirate_hunter__viking__medieval_man", map=MIX, tris=30000, grade=tone(.75, .7, (1.0, .97, .88))),
    "frostbound_archer": dict(MAN, weapon={"hand_l": 1, "x_nock": 1, "hand_r": 1}, src="warrior_-_game_ready__free__fixed_a_bug", fat=girth, tris=45000, clip=loose_props, drop="pngegg", grade=tone(1.35, .75, (.86, .97, 1.12)),
        pin=lambda p, H: "spine_03" if p[:, 2].min() > H * .73 and p[:, 0].min() > H * .055 else None,
        joints=mirror({"pelvis": (0, .2, 8.6), "spine_01": (0, .15, 9.5), "spine_02": (0, .15, 10.7), "spine_03": (0, .2, 11.9), "neck_01": (0, .15, 13.6), "head": (0, -.05, 14.3), "clavicle_l": (.45, .2, 13.2), "upperarm_l": (1.7, .3, 13.0), "lowerarm_l": (3.1, -.35, 11.35), "hand_l": (4.05, -1.35, 10.1), "middle_01_l": (4.45, -1.75, 9.5), "thigh_l": (.85, .2, 7.8), "calf_l": (1.05, 0, 4.25), "foot_l": (1.05, .2, .95), "ball_l": (1.1, -.9, .25)}),
        tips=mirror({"head": (0, -.05, 15.9), "middle_01_l": (4.75, -2.0, 8.95), "ball_l": (1.1, -1.6, .2)})),
    "thornbound": dict(next=BEAST, src="wendigowolf_-_the_hunger_of_the_eternal_winter", fat=lambda n: .075 if "hand" in n else girth(n), tris=45000, tall=4.1, grade=tone(.85, 1.05, (1.0, .96, .84)), free=["hips", "spine", "chest", "neck", "thigh.L", "shin.L", "thigh.R", "shin.R"],
        joints=mirror({"hips": (0, 10, 50), "spine": (0, 9, 58), "chest": (0, 2, 67), "neck": (0, -10, 73), "head": (0, -18, 74), "upper_arm.L": (12.2, .7, 68), "forearm.L": (21.5, -3, 53), "hand.L": (23.5, -14, 41.5), "thigh.L": (8.5, 9, 46), "shin.L": (11, -.5, 28), "foot.L": (13, 15, 17)}),
        tips=mirror({"head": (0, -30, 66), "hand.L": (25, -20, 28), "foot.L": (15, 0, 2)})),
    "rootbound_stalker": dict(next=BEAST, src="infernal_magma_hound_-_free_lava_creature_asset", map=HOUND, tall=1.42, free=["chest", "neck"], grade=hue("warm", (.42, .60, .24), .7, tone(1.5, .8, (.92, 1.0, .80))), glow=hue("all", (.40, .72, .20), .5)),
    # the two sculptures of the fourth set (sculpts.py cuts their weapons free first)
    "ilyra": dict(MAN, weapon={"hand_r": 1}, least=99, out="_v4", src="ilyra_ready", file="scene.glb", tall=2.50, tris=88000, fat=robed, turn=1.,
        side=LEVEL, feet="foot|ball", aim={"hand_r": ((.171, .239, -.955), (-.386, .829, .405))}, own=((-.215, 2.275, 2.332), (1.205, -.775, .839), (0, 0, 1), .28), own_k=1.9,
        joints=flip({"pelvis": (-.02, -.09, .08), "spine_01": (-.01, -.10, .15), "spine_02": (0, -.11, .25), "spine_03": (0, -.11, .36), "neck_01": (-.04, -.08, .46), "head": (-.045, -.07, .53),
            "upperarm_r": (-.13, -.09, .42), "lowerarm_r": (-.28, -.11, .265), "hand_r": (-.12, -.19, .185), "middle_01_r": (-.05, -.215, .20), "upperarm_l": (.08, .04, .41), "lowerarm_l": (.09, .05, .21), "hand_l": (.18, .035, .02), "middle_01_l": (.185, .03, -.05),
            "thigh_r": (-.10, -.15, .05), "calf_r": (.02, -.215, -.31), "foot_r": (.17, -.21, -.72), "ball_r": (.20, -.31, -.79), "thigh_l": (.06, -.03, .01), "calf_l": (-.115, -.01, -.345), "foot_l": (-.225, .06, -.73), "ball_l": (-.205, -.03, -.81),
            "cloak_01": (.01, .10, .42), "cloak_02": (.02, .15, .10), "cloak_03": (.06, .16, -.22), "cloak_04": (.10, .12, -.55)}),
        tips=flip({"head": (-.05, -.08, .68), "middle_01_r": (-.02, -.22, .20), "middle_01_l": (.19, .03, -.09), "ball_r": (.21, -.36, -.80), "ball_l": (-.20, -.09, -.83), "cloak_04": (.14, .11, -.82)}), free=["cloak_01", "cloak_02", "cloak_03", "cloak_04"]),
    "oathbroken": dict(MAN, weapon={"hand_r": 1}, least=99, out="_v4", src="oathbroken_ready", file="scene.glb", tall=2.62, tris=88000, fat=robed,
        side=LEVEL, feet="foot|ball", apart=True, aim={"hand_r": ((0, 0, 1), (-.379, .810, .450))}, own=((-.04, 2.01, 2.34), (.76, .30, 1.39), (1, 0, .3), None), own_k=1.5,
        joints=mirror({"pelvis": (0, -.08, .10), "spine_01": (0, -.08, .25), "spine_02": (0, -.08, .40), "spine_03": (0, -.08, .52), "neck_01": (0, -.06, .66), "head": (0, -.08, .72), "upperarm_l": (.20, -.02, .60), "lowerarm_l": (.23, -.12, .38), "hand_l": (.07, -.38, .37), "middle_01_l": (.02, -.41, .33),
            "thigh_l": (.10, -.08, .05), "calf_l": (.19, -.08, -.33), "foot_l": (.27, .02, -.80), "ball_l": (.29, -.08, -.92), "cloak_01": (0, .07, .58), "cloak_02": (0, .14, .20), "cloak_03": (0, .20, -.20), "cloak_04": (0, .27, -.58)}),
        tips=mirror({"head": (0, -.09, .90), "middle_01_l": (0, -.42, .30), "ball_l": (.30, -.15, -.93), "cloak_04": (0, .40, -.92)}), free=["cloak_01", "cloak_02", "cloak_03", "cloak_04"]),
    # the queen of the Drowned Kingdom, the owner's choice (aelthira.py readies her); the trident is our own
    "maris": dict(next=dict(NEXT, cloak_01="cloak_02", cloak_02="cloak_03", cloak_03="cloak_04"), aim={"cloak_04": ((0, -.93, -.36), (0, -.69, -.72))}, weapon={"hand_r": 1}, out="_v4", src="aelthira_ready", file="scene.glb", tall=2.32, tris=140000, fat=robed, feet="foot|ball", side=LEVEL, grip=((-.499, -.432, .337), (-.0709, .0281, .997)),
        joints={"pelvis": (-.10, -.18, .15), "spine_01": (-.10, -.17, .28), "spine_02": (-.11, -.17, .40), "spine_03": (-.13, -.17, .52), "neck_01": (-.11, -.15, .68), "head": (-.10, -.20, .76),
            "upperarm_r": (-.29, -.13, .60), "lowerarm_r": (-.335, -.14, .36), "hand_r": (-.455, -.35, .335), "middle_01_r": (-.495, -.42, .34), "upperarm_l": (.05, -.19, .60), "lowerarm_l": (.115, -.215, .33), "hand_l": (.105, -.25, .06), "middle_01_l": (.095, -.28, -.02),
            "thigh_l": (-.05, -.20, .08), "calf_l": (-.10, -.39, -.27), "foot_l": (-.045, -.29, -.85), "ball_l": (-.045, -.37, -.92), "thigh_r": (-.16, -.20, .08), "calf_r": (-.15, -.33, -.30), "foot_r": (-.145, -.27, -.85), "ball_r": (-.15, -.35, -.92),
            "cloak_01": (-.12, -.02, .55), "cloak_02": (-.12, .0, .20), "cloak_03": (-.12, .05, -.28), "cloak_04": (-.12, .16, -.82)},
        tips={"head": (-.10, -.20, .94), "middle_01_r": (-.50, -.45, .34), "middle_01_l": (.09, -.30, -.10), "ball_r": (-.15, -.42, -.94), "ball_l": (-.045, -.44, -.94), "cloak_04": (-.12, .44, -.93)}),
    # the owner's choice for the Ashen Tyrant (nemesis.py cuts the greatsword free); what glowed red glows like his forge
    "sorn": dict(next=dict(NEXT, cloak_01="cloak_02", cloak_02="cloak_03", cloak_03="cloak_04"), weapon={"hand_r": 1}, least=99, out="_nemesis", src="nemesis_ready", file="scene.glb", tall=2.56, tris=60000, smooth=5, fat=lambda n: .13 if "cloak" in n else girth(n), feet="foot|ball", side=LEVEL, tex=2048,
        aim={"hand_r": ((0, 0, 1), (-.377, .808, .452)), "cloak_04": ((0, .5, -.85), (0, -.35, -.93))}, own=((-.078, 1.882, 2.219), (.733, .145, 1.25), (1, 0, .3), None), own_k=1.34, grade=hue("warm", (1.0, .44, .13), 1.1, tone(2.1, .9, (1.0, .97, .93))),
        paint=[(lambda p: (p[:, 0] > .13) & (p[:, 2] > .43) & (p[:, 1] < .10) | (p[:, 0] > .25) & (p[:, 2] > .37) & (p[:, 1] < -.10) | (p[:, 0] > .37) & (p[:, 2] > .27) & (p[:, 1] < -.13), {"spine_03": .45, "clavicle_l": .40, "upperarm_l": .15}),
            (lambda p: (p[:, 0] > -.14) & (p[:, 0] < .08) & (p[:, 1] < -.165) & (p[:, 2] < .10), {"pelvis": .64, "thigh_l": .18, "thigh_r": .18})] + by_part(NEM),
        joints={"pelvis": (.02, -.12, .20), "spine_01": (.02, -.12, .28), "spine_02": (.015, -.12, .36), "spine_03": (.015, -.11, .44), "neck_01": (.05, -.08, .57), "head": (.06, -.11, .64),
            "clavicle_l": (.05, -.08, .53), "upperarm_l": (.21, -.07, .53), "lowerarm_l": (.33, -.24, .29), "hand_l": (.31, -.33, .06), "middle_01_l": (.28, -.37, -.03), "clavicle_r": (-.01, -.06, .53), "upperarm_r": (-.13, -.02, .53), "lowerarm_r": (-.26, .03, .39), "hand_r": (-.365, -.07, .50), "middle_01_r": (-.392, -.10, .57),
            "thigh_l": (.11, -.13, .14), "calf_l": (.18, -.27, -.30), "foot_l": (.28, -.23, -.84), "ball_l": (.29, -.35, -.91), "thigh_r": (-.08, -.08, .14), "calf_r": (-.15, .0, -.29), "foot_r": (-.17, .03, -.84), "ball_r": (-.26, -.03, -.91),
            "cloak_01": (.05, .06, .55), "cloak_02": (.03, .19, .15), "cloak_03": (.01, .31, -.30), "cloak_04": (0, .41, -.68)},
        tips={"head": (.06, -.12, .82), "middle_01_l": (.27, -.38, -.09), "middle_01_r": (-.392, -.12, .61), "ball_l": (.30, -.43, -.93), "ball_r": (-.31, -.06, -.93), "cloak_04": (0, .50, -.93)}),
    # the King as he first comes in (slabs.py void): its violet turned to old gold
    "hollow_king": dict(next=dict(NEXT, cloak_01="cloak_02", cloak_02="cloak_03", cloak_03="cloak_04"), weapon={"hand_r": 1}, least=99, out="_v4", src="void_ready", file="scene.glb", tall=3.2, tris=90000, smooth=5, fat=lambda n: .13 if "cloak" in n else girth(n), feet="foot|ball", side=LEVEL, tex=2048,
        aim={"hand_r": ((0, 0, 1), (-.379, .809, .449))}, own=((-.175, 2.536, 2.784), (.932, .173, 1.474), (1, 0, .3), None), own_k=1.95, grade=violet((1.0, .66, .24), 1.05, tone(1.25, .8, (1.0, .96, .88))), glow=violet((1.0, .60, .20), 1.),
        paint=[(lambda p: VOI2(p) == 3, {"pelvis": .64, "thigh_l": .18, "thigh_r": .18}), (lambda p: (p[:, 0] > .10) & (p[:, 2] > .37), {"spine_03": .45, "clavicle_l": .40, "upperarm_l": .15})] + by_part(VOI2),
        joints={"pelvis": (-.05, -.06, .04), "spine_01": (-.04, -.07, .12), "spine_02": (-.03, -.07, .21), "spine_03": (-.01, -.07, .30), "neck_01": (-.02, -.05, .43), "head": (-.02, -.07, .49),
            "clavicle_l": (.04, -.06, .38), "upperarm_l": (.17, -.10, .36), "lowerarm_l": (.21, -.13, .15), "hand_l": (.225, -.20, -.06), "middle_01_l": (.21, -.23, -.12), "clavicle_r": (-.08, -.04, .38), "upperarm_r": (-.19, .04, .36), "lowerarm_r": (-.24, .12, .19), "hand_r": (-.45, -.01, .155), "middle_01_r": (-.50, -.035, .16),
            "thigh_l": (.05, -.10, -.02), "calf_l": (.08, -.22, -.36), "foot_l": (.18, -.10, -.80), "ball_l": (.195, -.22, -.88), "thigh_r": (-.16, -.03, -.02), "calf_r": (-.20, 0, -.37), "foot_r": (-.17, .08, -.80), "ball_r": (-.24, .04, -.88),
            "cloak_01": (-.02, .05, .20), "cloak_02": (0, .08, -.05), "cloak_03": (.02, .12, -.35), "cloak_04": (.05, .20, -.62)},
        tips={"head": (-.03, -.11, .66), "middle_01_l": (.205, -.23, -.17), "middle_01_r": (-.53, -.05, .16), "ball_l": (.20, -.33, -.90), "ball_r": (-.34, 0, -.90), "cloak_04": (.08, .28, -.88)}),
    # what keeps the palace in Frostbound (slabs.py aurevorn): its gold and red gone to ice; the spear is ours
    "memory_warden": dict(next=dict(NEXT, cloak_01="cloak_02", cloak_02="cloak_03", cloak_03="cloak_04"), weapon={"hand_r": 1}, out="_v4", src="aurevorn_ready", file="scene.glb", tall=3.24, tris=90000, smooth=5, fat=lambda n: .13 if "cloak" in n else girth(n), feet="foot|ball", side=LEVEL, tex=2048, grip=((-.275, -.21, -.10), (0, -1, 0)),
        grade=hue("warm", (.60, .84, 1.0), 1.0, tone(1.45, .45, (.93, .97, 1.05))), paint=[(lambda p: AUR(p) == 3, {"pelvis": .64, "thigh_l": .18, "thigh_r": .18})] + by_part(AUR) + [(lambda p: (AUR(p) == 0) & (p[:, 2] < .34) & ((p[:, 1] < -.075) | (p[:, 2] > .16)), "pelvis|spine")],
        joints=mirror({"pelvis": (0, -.17, .06), "spine_01": (0, -.17, .15), "spine_02": (0, -.17, .27), "spine_03": (0, -.17, .38), "neck_01": (0, -.17, .59), "head": (0, -.19, .66), "clavicle_l": (.05, -.15, .53), "upperarm_l": (.19, -.12, .50), "lowerarm_l": (.255, -.12, .25), "hand_l": (.295, -.18, -.02), "middle_01_l": (.28, -.20, -.10),
            "thigh_l": (.10, -.17, .05), "calf_l": (.155, -.19, -.40), "foot_l": (.19, -.08, -.83), "ball_l": (.20, -.22, -.92), "cloak_01": (0, -.05, .40), "cloak_02": (0, -.05, .05), "cloak_03": (0, -.01, -.30), "cloak_04": (0, .03, -.55)}),
        tips=mirror({"head": (0, -.20, .80), "middle_01_l": (.26, -.22, -.20), "ball_l": (.21, -.30, -.94), "cloak_04": (0, .06, -.72)})),
    # what walks in the Depths, in two bodies
    "the_undone": dict(MAN, **RAGS, src="ghoul", out="_v4", map=CUL, tall=1.98, tris=20000, tex=1024, grade=tone(.95, .45, (1.0, .97, .90))),
    "the_undone_b": dict(MAN, **RAGS, base="the_undone", src="zombie", out="_v4", map=CUL, tall=1.86, tris=20000, tex=1024, grade=tone(.95, .5, (1.0, .97, .92))),
# crystalbound: the Ice Elemental file is a hunched beast whose limbs run into one another on a walking skeleton; ours is kept
# blightmaw: the Four Legged Predator file has mismatched skin units and tears; ours is kept
    "gate_breaker": dict(next=BEAST, src="low-poly_orc", map=ORC, hold=("Object_25", "hand.R", .36, (.05, .93, .36), (.02, .06, -.16)), tall=3.35, tris=30000, grade=tone(.72, .55, (.92, .95, .90))),
}
