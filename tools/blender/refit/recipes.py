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
ARMS = dict(weapon={"hand_r": 1, "hand_l": 1})
def girth(n):
    """Rough half-thickness of each part, as a share of height."""
    n = n.lower()
    for k, v in (("hips", .09), ("pelvis", .09), ("spine", .085), ("chest", .10), ("neck", .05), ("head", .055), ("clav", .045), ("upper", .042), ("lower", .034), ("fore", .034), ("hand", .03), ("middle", .02), ("thigh", .055), ("calf", .042), ("shin", .042), ("foot", .035), ("ball", .03)):
        if k in n: return v
    return .05
def loose_props(p, H):      # the bow, arrow, sword and scabbard laid out beside the body, and the sword on its hip
    c, u = p.mean(0), 16.85 / H; return abs(c[0]) * u > 5.0 or (p[:, 0].min() * u < -2.3 and p[:, 2].max() * u < 9.2 and p[:, 2].min() * u > 3.5 and c[0] < 0)
RECIPES = {
    # rank and file: plate gone dull and brown
    "hollowed_knight": dict(MAN, **ARMS, src="medieval_knight__sculpture__game_ready", map=MIX, tris=30000, drop=r"^Object_(85|89|93)(\.\d+)?$", grade=tone(1.0, .5, (1.0, .88, .74), 1.15)),
    # heraldic red becomes the deep blue of the old Watch
    "oathbound_captain": dict(MAN, **ARMS, src="the_forgotten_knight", map=ARP, tris=60000, drop=r"sword_mat|roses_mat|eye_plug", grade=hue("warm", (.10, .19, .46), .9)),
    "oathbroken": dict(MAN, **ARMS, src="cursed_knight_-_ue5_character_game_ready", map=UE, tris=60000, drop=r"Heavy_Sword|Scabbared|Dagger|Sword", rigid_parts=r"Shield|Body_Armor", grade=tone(1.15, 1.)),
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
# blightmaw: the Four Legged Predator file has mismatched skin units and tears; ours is kept
    "gate_breaker": dict(next=BEAST, src="low-poly_orc", map=ORC, hold=("Object_25", "hand.R", .36, (.05, .93, .36), (.02, .06, -.16)), tall=3.35, tris=30000, grade=tone(.72, .55, (.92, .95, .90))),
}
