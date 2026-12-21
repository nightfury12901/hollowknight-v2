"""The combat roster: eight original enemies for Sanctuary and Vareth, rigged and animated.

  blender -b --factory-startup --python tools/blender/build_combat_roster.py -- [names...]

Sanctuary: hollowed_knight, frostbound_archer, oathbreaker_sentinel, pale_wraith
Vareth:    rootbound_stalker, blightmaw, thornbound, blightcaller

Every attack clip puts its first strike at 40% of the clip (the game retimes clips so that frame
lands on the attack's first hit; scripts/combat/foe.gd STRIKE_FRAC). Later strikes of a combo sit at
0.4 * t_k / t_0 of the clip, matching foe.gd's hit times. Materials are named en_* and rebound in
Godot to textured PBR materials (scripts/combat/enemy_materials.gd); emissive en_glow_* keep theirs.
"""
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import enemy_kit as K  # noqa: E402

OUT = os.path.join(os.path.dirname(os.path.dirname(HERE)), "assets", "characters", "enemies")
R, L = 1, -1


def S(side):
    return ".R" if side > 0 else ".L"


def ab(side, deg):
    """Abduction (arm/leg out to its own side) as an rz value for a downward bone."""
    return -side * deg


# ================================================================================================
# Humanoid skeleton + body
# ================================================================================================
def humanoid_rig(m, h=1.85, stoop=0.0, sw=0.2, arm=1.0, leg=1.0, neck=1.0):
    k = h / 1.85
    hip_z = 0.95 * k * leg
    m.bone("root", (0, 0, 0), (0, 0.3 * k, 0))
    m.bone("hips", (0, 0, hip_z), (0, 0, hip_z + 0.18 * k), "root")
    m.bone("spine", (0, 0, hip_z + 0.18 * k), (0, stoop * 0.5, hip_z + 0.38 * k), "hips")
    top = hip_z + 0.58 * k
    m.bone("chest", (0, stoop * 0.5, hip_z + 0.38 * k), (0, stoop, top), "spine")
    m.bone("neck", (0, stoop, top), (0, stoop + 0.03 * k, top + 0.12 * k * neck), "chest")
    m.bone("head", (0, stoop + 0.03 * k, top + 0.12 * k * neck), (0, stoop + 0.04 * k, top + 0.4 * k * neck), "neck")
    sh = top - 0.04 * k
    for sd in (R, L):
        x = sd * sw * k
        m.bone("upper_arm" + S(sd), (x, stoop, sh), (x + sd * 0.04 * k, stoop, sh - 0.31 * k * arm), "chest")
        m.bone("forearm" + S(sd), (x + sd * 0.04 * k, stoop, sh - 0.31 * k * arm), (x + sd * 0.05 * k, stoop + 0.03, sh - 0.58 * k * arm), "upper_arm" + S(sd))
        m.bone("hand" + S(sd), (x + sd * 0.05 * k, stoop + 0.03, sh - 0.58 * k * arm), (x + sd * 0.055 * k, stoop + 0.05, sh - 0.76 * k * arm), "forearm" + S(sd))
        hx = sd * 0.1 * k
        m.bone("thigh" + S(sd), (hx, 0, hip_z), (hx + sd * 0.01, 0.02, hip_z * 0.53), "hips")
        m.bone("shin" + S(sd), (hx + sd * 0.01, 0.02, hip_z * 0.53), (hx + sd * 0.01, 0.0, 0.09 * k), "thigh" + S(sd))
        m.bone("foot" + S(sd), (hx + sd * 0.01, 0.0, 0.09 * k), (hx + sd * 0.01, 0.17 * k, 0.02), "shin" + S(sd))
    return m.bones


def J(m, name, frac=0.0):
    """A point along a bone: 0 = head, 1 = tail."""
    h, t, _p, _d = m.bones[name]
    return tuple(h.lerp(t, frac))


def humanoid_body(m, material, r=1.0, limb=1.0, displace=None, subd=2, hands=True, feet=True, legs=True, head=True, gaunt=1.0):
    """Organic body from the bone layout. r scales the torso, limb scales arm/leg radii."""
    v, e, rad = [], [], []

    def add(p, rr):
        v.append(p)
        rad.append(rr)
        return len(v) - 1

    pel = add(J(m, "hips", 0.0), (0.16 * r, 0.11 * r))
    sp = add(J(m, "spine", 0.0), (0.14 * r * gaunt, 0.10 * r))
    ch = add(J(m, "chest", 0.0), (0.17 * r, 0.11 * r))
    ct = add(J(m, "chest", 0.85), (0.19 * r, 0.11 * r))
    nk = add(J(m, "neck", 0.5), 0.055 * r)
    e += [(pel, sp), (sp, ch), (ch, ct), (ct, nk)]
    if head:
        hd = add(J(m, "head", 0.35), (0.085 * r, 0.1 * r))
        e.append((nk, hd))
    for sd in (R, L):
        shl = add(J(m, "upper_arm" + S(sd), 0.0), 0.065 * limb)
        el = add(J(m, "forearm" + S(sd), 0.0), 0.045 * limb)
        wr = add(J(m, "hand" + S(sd), 0.0), 0.034 * limb)
        e += [(ct, shl), (shl, el), (el, wr)]
        if hands:
            pm = add(J(m, "hand" + S(sd), 0.45), (0.04 * limb, 0.02 * limb))
            e.append((wr, pm))
        if legs:
            hp = add(J(m, "thigh" + S(sd), 0.05), 0.085 * limb)
            kn = add(J(m, "shin" + S(sd), 0.0), 0.058 * limb)
            an = add(J(m, "foot" + S(sd), 0.0), 0.04 * limb)
            e += [(pel, hp), (hp, kn), (kn, an)]
            if feet:
                toe = add(J(m, "foot" + S(sd), 0.9), (0.04 * limb, 0.025 * limb))
                e.append((an, toe))
    m.skin(v, e, rad, material, subd=subd, displace=displace)


def fingers(m, side, material, length=0.09, r=0.011, claws=None, spread=1.0, curl=25.0, count=4):
    """Articulated fingers + thumb hanging from the hand bone (relaxed curl)."""
    h = K.Vector(J(m, "hand" + S(side), 0.45))
    tail = K.Vector(J(m, "hand" + S(side), 1.0))
    down = (tail - h).normalized()
    fwd = K.Vector((0, 1, 0))
    for i in range(count):
        off = (i - (count - 1) / 2) * 0.018 * spread
        base = h + K.Vector((side * 0.012, off * 0.4 + 0.01, 0)) + fwd * (off * 0.6)
        a = math.radians(curl)
        mid = base + down * length * 0.55
        tip = mid + (down * math.cos(a) + fwd * math.sin(a)) * length * 0.5
        pts = [base, mid, tip]
        m.tube(pts, [r, r * 0.85, r * 0.55], material, sides=6, bone="hand" + S(side))
        if claws:
            ctip = tip + (down * math.cos(a * 2) + fwd * math.sin(a * 2)) * claws
            m.tube([tip, (tip + ctip) / 2 + fwd * claws * 0.15, ctip], [r * 0.6, r * 0.4, 0.0005], m._claw, sides=5, bone="hand" + S(side))
    thumb_b = h + K.Vector((-side * 0.0, 0.03, 0.0))
    thumb_t = thumb_b + K.Vector((-side * 0.02, 0.05, -0.05))
    m.tube([thumb_b, thumb_t], [r * 1.05, r * 0.6], material, sides=6, bone="hand" + S(side))


# ================================================================================================
# Humanoid clip generators
# ================================================================================================
def walk_keys(n=32, thigh=22, knee=38, arm=14, bob=0.03, lean=4, arms=True, extra=None):
    q = n // 4
    k = {}
    for i, f in enumerate((1, 1 + q, 1 + 2 * q, 1 + 3 * q, 1 + n)):
        ph = i % 4
        s = 1 if ph in (0, 1) else -1
        pose = {
            "thigh.R": (thigh * (1 if ph == 0 else -1 if ph == 2 else 0), 0, 0),
            "thigh.L": (thigh * (-1 if ph == 0 else 1 if ph == 2 else 0), 0, 0),
            "shin.R": (-knee if ph == 3 else -6, 0, 0),
            "shin.L": (-knee if ph == 1 else -6, 0, 0),
            "foot.R": (-8 if ph == 0 else 10 if ph == 2 else 0, 0, 0),
            "foot.L": (10 if ph == 0 else -8 if ph == 2 else 0, 0, 0),
            "spine": (lean, 3 * (1 if ph == 0 else -1 if ph == 2 else 0), 0),
            "root": {"loc": (0, 0, -bob if ph in (0, 2) else bob)},
        }
        if arms:
            pose["upper_arm.R"] = (-arm * (1 if ph == 0 else -1 if ph == 2 else 0), 0, ab(R, 6))
            pose["upper_arm.L"] = (arm * (1 if ph == 0 else -1 if ph == 2 else 0), 0, ab(L, 6))
            pose["forearm.R"] = (14, 0, 0)
            pose["forearm.L"] = (14, 0, 0)
        if extra:
            for b, val in extra.items():
                pose[b] = val
        k[f] = pose
    return k


def hold(pose, frames):
    return {f: dict(pose) for f in frames}


def mix(*dicts):
    out = {}
    for d in dicts:
        out.update(d)
    return out


# ================================================================================================
# 1. HOLLOWED KNIGHT
# ================================================================================================
def build_hollowed_knight():
    K.reset()
    m = K.Model("HollowedKnight", 11)
    humanoid_rig(m, 1.95, stoop=0.03, sw=0.21)
    steel = K.mat("en_plate", "#6a6c70", 0.42, 0.9)
    steel_d = K.mat("en_plate_dark", "#3c3d40", 0.5, 0.85)
    mail = K.mat("en_mail", "#3a3a3c", 0.55, 0.8)
    cloth = K.mat("en_cloth_burgundy", "#4e1a1e", 0.95)
    leather = K.mat("en_leather", "#2e221a", 0.85)
    brass = K.mat("en_bronze", "#7a5e34", 0.38, 0.9)
    glow = K.mat("en_glow_ember", "#ff9a4a", 0.4, 0.0, "#ff8a3a", 6.0)
    m._claw = steel
    humanoid_body(m, mail, r=1.05, limb=1.1, subd=1)
    # Cuirass: breast and back shells, a raised medial ridge, plackart over the belly.
    m.shell((0.2, 0.15, 0.27), J(m, "chest", 0.35), steel, "chest", lat=(-70, 80), lon=(-95, 95), thick=0.02, segs=18, rings=10)
    m.shell((0.2, 0.14, 0.26), J(m, "chest", 0.35), steel_d, "chest", lat=(-70, 80), lon=(95, 265), thick=0.02, segs=14, rings=8)
    m.box((0.02, 0.02, 0.36), (0, 0.155, J(m, "chest", 0.4)[2]), steel, "chest", rot=(-8, 0, 0), bevel=0.006)
    m.shell((0.19, 0.14, 0.13), J(m, "spine", 0.4), steel, "spine", lat=(-40, 60), lon=(-80, 80), thick=0.018, segs=14, rings=6)
    # Fauld and tassets (overlapping lames over the hips).
    for i in range(3):
        m.shell((0.21 + i * 0.01, 0.16 + i * 0.01, 0.06), (0, 0.0, J(m, "hips", 0.0)[2] + 0.06 - i * 0.07), steel_d if i % 2 else steel, "hips", lat=(-60, 40), lon=(-110, 110), thick=0.012, segs=16, rings=3)
    for sd in (R, L):
        # Pauldrons: three stacked lames, bevelled rims.
        sh = K.Vector(J(m, "upper_arm" + S(sd), 0.0))
        for i in range(3):
            m.shell((0.12 - i * 0.012, 0.13 - i * 0.012, 0.09), (sh.x + sd * (0.03 + i * 0.012), sh.y, sh.z + 0.03 - i * 0.055), steel if i == 0 else steel_d, "upper_arm" + S(sd),
                    lat=(-20 + i * 5, 85), lon=(0, 360), thick=0.014, segs=16, rings=5)
        # Rerebrace, couter (elbow cop with a fan), vambrace, gauntlet.
        m.tube([J(m, "upper_arm" + S(sd), 0.3), J(m, "upper_arm" + S(sd), 0.9)], [0.07, 0.062], steel_d, sides=12, bone="upper_arm" + S(sd))
        el = K.Vector(J(m, "forearm" + S(sd), 0.0))
        m.ball(0.06, tuple(el + K.Vector((0, -0.02, 0))), steel, "forearm" + S(sd), scale=(1.0, 1.1, 0.9), segs=12, rings=8)
        m.shell((0.07, 0.03, 0.06), tuple(el + K.Vector((sd * 0.05, -0.02, 0))), steel, "forearm" + S(sd), lat=(-70, 70), lon=(60 * sd, 60 * sd + 120), thick=0.006, segs=8, rings=4)
        m.tube([J(m, "forearm" + S(sd), 0.15), J(m, "forearm" + S(sd), 0.85)], [0.058, 0.05], steel, sides=12, bone="forearm" + S(sd))
        m.cyl(0.055, 0.065, 0.06, J(m, "forearm" + S(sd), 0.92), steel_d, "forearm" + S(sd), segs=12)
        hb = K.Vector(J(m, "hand" + S(sd), 0.3))
        m.box((0.075, 0.09, 0.08), tuple(hb), steel, "hand" + S(sd), bevel=0.012)
        fingers(m, sd, steel_d, length=0.085, r=0.013, curl=60)
        # Legs: cuisse, poleyn with a wing, greave, sabaton of lames.
        m.tube([J(m, "thigh" + S(sd), 0.12), J(m, "thigh" + S(sd), 0.9)], [0.1, 0.08], steel, sides=14, bone="thigh" + S(sd))
        kn = K.Vector(J(m, "shin" + S(sd), 0.0))
        m.ball(0.07, tuple(kn + K.Vector((0, 0.03, 0))), steel, "shin" + S(sd), scale=(1.0, 0.9, 1.0), segs=12, rings=8)
        m.shell((0.05, 0.02, 0.07), tuple(kn + K.Vector((sd * 0.06, 0.02, 0))), steel_d, "shin" + S(sd), lat=(-70, 70), lon=(80 * sd, 80 * sd + 100), thick=0.006, segs=8, rings=4)
        m.tube([J(m, "shin" + S(sd), 0.12), J(m, "shin" + S(sd), 0.5), J(m, "shin" + S(sd), 0.92)], [0.07, 0.076, 0.056], steel, sides=14, bone="shin" + S(sd))
        ft = K.Vector(J(m, "foot" + S(sd), 0.0))
        for i in range(4):
            m.shell((0.06, 0.07 - i * 0.006, 0.05), tuple(ft + K.Vector((0, 0.04 + i * 0.04, -0.03 - i * 0.008))), steel if i % 2 == 0 else steel_d, "foot" + S(sd), lat=(0, 90), lon=(-90, 90), thick=0.008, segs=10, rings=3)
        m.box((0.11, 0.28, 0.045), tuple(ft + K.Vector((0, 0.08, -0.065))), leather, "foot" + S(sd), bevel=0.01)
    # Belt with a brass buckle; sword frog.
    m.cyl(0.2, 0.2, 0.05, J(m, "hips", 0.15), leather, "hips", segs=20, scale=(1.0, 0.78, 1.0))
    m.box((0.06, 0.02, 0.05), (0, 0.16, J(m, "hips", 0.15)[2]), brass, "hips", bevel=0.008)
    # Tabard: faded burgundy, the heraldry erased (a darker scraped patch), torn hem.
    m.cloth((0, 0.17, J(m, "chest", 0.5)[2]), 0.3, 0.36, 0.95, cloth, None, bend=0.06, folds=3, fold_amp=0.018, ragged=0.22, flare=0.05, seed=3)
    m.cloth((0, -0.15, J(m, "chest", 0.5)[2]), 0.3, 0.36, 0.95, cloth, None, bend=0.06, folds=3, fold_amp=0.018, ragged=0.28, facing=180, flare=0.05, seed=4)
    m.box((0.14, 0.006, 0.16), (0, 0.205, J(m, "chest", 0.0)[2] - 0.02), K.mat("en_cloth_scraped", "#2e1214", 1.0), "chest", bevel=0.0)
    # Half cloak off the left shoulder.
    m.cloth((-0.17, -0.06, J(m, "chest", 0.95)[2]), 0.32, 0.5, 1.05, cloth, None, bend=0.12, folds=4, fold_amp=0.03, ragged=0.35, facing=200, flare=0.08, seed=5, allowed=("hips", "spine", "chest"))
    # Great helm: rounded skull, flat face plate, sight slit with the ember light behind it,
    # breaths on the right cheek, a brow reinforce.
    hc = K.Vector(J(m, "head", 0.32))
    m.ball(0.13, tuple(hc + K.Vector((0, -0.005, 0.03))), steel, "head", scale=(1.0, 1.08, 1.12), segs=20, rings=14)
    m.shell((0.128, 0.11, 0.16), tuple(hc + K.Vector((0, 0.02, -0.02))), steel, "head", lat=(-80, 30), lon=(-80, 80), thick=0.012, segs=16, rings=8)
    m.box((0.2, 0.025, 0.022), tuple(hc + K.Vector((0, 0.128, 0.035))), steel_d, "head", bevel=0.006)
    m.box((0.17, 0.01, 0.016), tuple(hc + K.Vector((0, 0.118, 0.005))), K.mat("en_void", "#050505", 1.0), "head", bevel=0.0)
    m.box((0.12, 0.004, 0.007), tuple(hc + K.Vector((0, 0.112, 0.005))), glow, "head", bevel=0.0)
    for i in range(4):
        m.box((0.006, 0.01, 0.035), tuple(hc + K.Vector((-0.06 + i * 0.012, 0.125, -0.06))), K.mat("en_void", "#050505", 1.0), "head", bevel=0.0)
    m.cyl(0.07, 0.11, 0.05, tuple(K.Vector(J(m, "neck", 0.3))), steel_d, "neck", segs=16)
    # Longsword in the right hand (fullered blade, crossguard, wrapped grip, wheel pommel).
    hr = K.Vector(J(m, "hand.R", 0.55)) + K.Vector((0.0, 0.02, 0.0))
    m.blade(0.95, 0.03, 0.007, tuple(hr + K.Vector((0, 0.06, 0.08))), steel, "hand.R", rot=(-80, 0, 0), fuller=True, tip=0.14)
    m.box((0.2, 0.025, 0.025), tuple(hr + K.Vector((0, 0.05, 0.0))), steel_d, "hand.R", rot=(0, 0, 0), bevel=0.008)
    m.cyl(0.016, 0.016, 0.16, tuple(hr + K.Vector((0, -0.03, 0.0))), leather, "hand.R", rot=(90, 0, 0), segs=8)
    m.cyl(0.03, 0.03, 0.02, tuple(hr + K.Vector((0, -0.12, 0.0))), steel_d, "hand.R", rot=(90, 0, 0), segs=12, bevel=0.005)
    # Heater shield on the left forearm: chipped burgundy paint over steel, rim, boss, erased device.
    fl = K.Vector(J(m, "forearm.L", 0.5))
    outline = [(-0.27, 0.32), (0.27, 0.32), (0.27, 0.05), (0.2, -0.2), (0.0, -0.42), (-0.2, -0.2), (-0.27, 0.05)]
    m.profile(outline, 0.03, tuple(fl + K.Vector((-0.09, 0.06, 0.02))), K.mat("en_shield_paint", "#4a1c1e", 0.7, 0.2), "forearm.L", rot=(0, 0, -90), bevel=0.008)
    rim = [(x * 1.04, z * 1.04) for x, z in outline]
    m.profile(rim, 0.018, tuple(fl + K.Vector((-0.083, 0.06, 0.02))), steel_d, "forearm.L", rot=(0, 0, -90), bevel=0.004)
    m.ball(0.06, tuple(fl + K.Vector((-0.115, 0.06, 0.06))), steel, "forearm.L", scale=(0.5, 1, 1), segs=12, rings=8)
    clips = knight_clips()
    return m.build(os.path.join(OUT, "hollowed_knight.glb"), clips)


def knight_clips():
    guard = {"upper_arm.R": (25, 0, ab(R, 8)), "forearm.R": (55, 0, 0), "hand.R": (10, 0, 0),
             "upper_arm.L": (40, 0, ab(L, 10)), "forearm.L": (75, 0, 0), "chest": (4, -8, 0), "spine": (3, 0, 0),
             "thigh.R": (-8, 0, 0), "thigh.L": (10, 0, 0), "shin.R": (-10, 0, 0), "shin.L": (-14, 0, 0), "root": {"loc": (0, 0, -0.03)}}
    idle = {1: guard, 24: mix(guard, {"chest": (6, -8, 0), "head": (3, 4, 0)}), 49: guard}
    walk = walk_keys(32, 20, 36, 0, 0.025, 6, arms=False, extra={k: v for k, v in guard.items() if "arm" in k or k == "chest"})
    run = walk_keys(20, 38, 70, 0, 0.05, 14, arms=False, extra={"upper_arm.R": (30, 0, ab(R, 12)), "forearm.R": (60, 0, 0), "upper_arm.L": (30, 0, ab(L, 14)), "forearm.L": (80, 0, 0), "chest": (10, 0, 0)})
    # Attack1: two-hit combo, diagonal cut (f15 = 40%) then backhand (f26 = 70%).
    a1 = {1: guard,
          10: mix(guard, {"upper_arm.R": (150, -20, ab(R, 25)), "forearm.R": (60, 0, 0), "chest": (-6, -30, 0), "spine": (0, -10, 0), "root": {"loc": (0, -0.05, -0.02)}}),
          15: mix(guard, {"upper_arm.R": (45, 30, ab(R, -15)), "forearm.R": (10, 0, 0), "chest": (14, 28, 0), "spine": (6, 10, 0), "thigh.R": (25, 0, 0), "shin.R": (-20, 0, 0), "root": {"loc": (0, 0.15, -0.06)}}),
          20: mix(guard, {"upper_arm.R": (110, 0, ab(R, -30)), "forearm.R": (70, 0, 0), "chest": (6, 35, 0), "root": {"loc": (0, 0.15, -0.05)}}),
          26: mix(guard, {"upper_arm.R": (75, -20, ab(R, 50)), "forearm.R": (5, 0, 0), "chest": (10, -32, 0), "spine": (4, -10, 0), "thigh.R": (20, 0, 0), "shin.R": (-15, 0, 0), "root": {"loc": (0, 0.3, -0.06)}}),
          36: guard}
    # Attack2: thrust (f15).
    a2 = {1: guard,
          10: mix(guard, {"upper_arm.R": (-30, 0, ab(R, 10)), "forearm.R": (110, 0, 0), "chest": (-4, -25, 0), "thigh.L": (25, 0, 0), "root": {"loc": (0, -0.05, -0.04)}}),
          15: mix(guard, {"upper_arm.R": (88, 0, ab(R, -5)), "forearm.R": (2, 0, 0), "hand.R": (-10, 0, 0), "chest": (16, 15, 0), "spine": (8, 0, 0), "thigh.L": (40, 0, 0), "shin.L": (-30, 0, 0), "thigh.R": (-25, 0, 0), "root": {"loc": (0, 0.35, -0.1)}}),
          24: mix(guard, {"upper_arm.R": (80, 0, 0), "forearm.R": (10, 0, 0), "chest": (12, 10, 0), "root": {"loc": (0, 0.3, -0.08)}}),
          36: guard}
    # Special: shield bash (f12 = 40% of 30).
    sp = {1: guard,
          8: mix(guard, {"upper_arm.L": (10, 0, ab(L, 35)), "forearm.L": (90, 0, 0), "chest": (0, 30, 0), "root": {"loc": (0, -0.05, -0.03)}}),
          12: mix(guard, {"upper_arm.L": (80, 0, ab(L, 0)), "forearm.L": (25, 0, 0), "chest": (18, -25, 0), "spine": (8, -8, 0), "thigh.L": (35, 0, 0), "shin.L": (-25, 0, 0), "root": {"loc": (0, 0.35, -0.06)}}),
          20: mix(guard, {"upper_arm.L": (70, 0, 0), "forearm.L": (40, 0, 0), "chest": (10, -10, 0), "root": {"loc": (0, 0.3, -0.04)}}),
          30: guard}
    block = mix(guard, {"upper_arm.L": (75, 0, ab(L, -10)), "forearm.L": (95, 0, 0), "chest": (8, 18, 0), "upper_arm.R": (20, 0, ab(R, 15)), "forearm.R": (70, 0, 0), "thigh.L": (25, 0, 0), "shin.L": (-25, 0, 0), "thigh.R": (-15, 0, 0), "root": {"loc": (0, 0, -0.08)}})
    hurt = {1: guard, 4: mix(guard, {"chest": (-18, 10, 0), "head": (-15, 0, 0), "spine": (-6, 0, 0), "root": {"loc": (0, -0.08, 0)}}), 14: guard}
    stag = mix(guard, {"chest": (24, 0, 0), "spine": (14, 0, 0), "head": (20, 0, 0), "upper_arm.R": (-5, 0, ab(R, 6)), "forearm.R": (15, 0, 0), "upper_arm.L": (5, 0, ab(L, 6)), "forearm.L": (20, 0, 0), "thigh.R": (25, 0, 0), "thigh.L": (-10, 0, 0), "shin.R": (-45, 0, 0), "shin.L": (-20, 0, 0), "root": {"loc": (0, 0, -0.15)}})
    stagger = {1: stag, 20: mix(stag, {"chest": (28, 6, 4), "head": (26, 0, 6)}), 41: stag}
    death = {1: guard,
             10: mix(guard, {"chest": (-20, 0, 0), "head": (-20, 0, 0), "upper_arm.R": (10, 0, ab(R, 30)), "root": {"loc": (0, -0.1, 0)}}),
             22: {"thigh.R": (85, 0, 0), "thigh.L": (85, 0, 0), "shin.R": (-100, 0, 0), "shin.L": (-100, 0, 0), "chest": (20, 0, 0), "head": (25, 0, 0), "upper_arm.R": (-10, 0, ab(R, 15)), "upper_arm.L": (-5, 0, ab(L, 20)), "root": {"loc": (0, 0, -0.5)}},
             40: {"thigh.R": (85, 0, 0), "thigh.L": (85, 0, 0), "shin.R": (-100, 0, 0), "shin.L": (-100, 0, 0), "chest": (70, 0, 0), "spine": (25, 0, 0), "head": (30, 0, 0), "upper_arm.R": (60, 0, ab(R, 30)), "upper_arm.L": (60, 0, ab(L, 30)), "root": {"loc": (0, 0.15, -0.72)}}}
    return [("Idle", 48, idle, True), ("Walk", 32, walk, True), ("Run", 20, run, True), ("Attack1", 36, a1, False), ("Attack2", 36, a2, False),
            ("Special", 30, sp, False), ("Block", 24, {1: block, 25: block}, True), ("Hurt", 14, hurt, False), ("Stagger", 40, stagger, True), ("Death", 40, death, False)]


# ================================================================================================
# 2. FROSTBOUND ARCHER
# ================================================================================================
def build_frostbound_archer():
    K.reset()
    m = K.Model("FrostboundArcher", 21)
    humanoid_rig(m, 2.12, stoop=0.04, sw=0.17, arm=1.08, leg=1.06, neck=1.1)
    skin = K.mat("en_frost_skin", "#8c98a4", 0.55)
    leather = K.mat("en_leather", "#2e221a", 0.85)
    cloth = K.mat("en_cloth_frozen", "#3a4652", 0.9)
    frost = K.mat("en_frost", "#cfeaf6", 0.25, 0.0)
    wood = K.mat("en_wood_dark", "#2a1e14", 0.7)
    steel = K.mat("en_plate_dark", "#3c3d40", 0.5, 0.85)
    eye = K.mat("en_glow_frost", "#a8e8ff", 0.3, 0.0, "#9ae0ff", 7.0)
    m._claw = steel
    humanoid_body(m, skin, r=0.82, limb=0.82, subd=2, gaunt=0.85, displace=("CLOUDS", 0.25, 0.012))
    for sd in (R, L):
        fingers(m, sd, skin, length=0.1, r=0.009, curl=35)
        # Bracers, leather jerkin bands, frost crust over the outer forearm and shoulder.
        m.tube([J(m, "forearm" + S(sd), 0.3), J(m, "forearm" + S(sd), 0.92)], [0.042, 0.036], leather, sides=10, bone="forearm" + S(sd))
        m.ball(0.06, J(m, "upper_arm" + S(sd), 0.05), frost, "upper_arm" + S(sd), scale=(1.1, 1.0, 0.8), segs=10, rings=6)
        m.tube([J(m, "shin" + S(sd), 0.1), J(m, "shin" + S(sd), 0.85)], [0.05, 0.042], leather, sides=10, bone="shin" + S(sd))
        m.box((0.08, 0.22, 0.05), tuple(K.Vector(J(m, "foot" + S(sd), 0.0)) + K.Vector((0, 0.06, -0.05))), leather, "foot" + S(sd), bevel=0.012)
        for i in range(5):
            a = K.Vector(J(m, "forearm" + S(sd), 0.3 + i * 0.12)) + K.Vector((sd * 0.035, -0.01, 0))
            m.tube([a, a + K.Vector((sd * 0.025, -0.01, -0.03))], [0.012, 0.0005], frost, sides=5, bone="forearm" + S(sd))
    # Quilted jerkin over the torso, belt and quiver.
    m.shell((0.17, 0.12, 0.3), J(m, "chest", 0.1), leather, "chest", lat=(-80, 75), lon=(0, 360), thick=0.015, segs=18, rings=10)
    m.cyl(0.15, 0.15, 0.04, J(m, "hips", 0.1), leather, "hips", segs=16, scale=(1, 0.8, 1))
    qb = K.Vector(J(m, "chest", 0.4)) + K.Vector((0.05, -0.15, 0))
    m.cyl(0.055, 0.06, 0.55, tuple(qb), leather, "chest", rot=(0, -20, 0), segs=10)
    for i in range(5):
        top = qb + K.Vector((-0.08 + i * 0.012 - 0.03, 0.0 + (i % 2) * 0.01, 0.33))
        m.cyl(0.004, 0.004, 0.18, tuple(top), wood, "chest", rot=(0, -20, 0), segs=4)
        m.box((0.004, 0.03, 0.05), tuple(top + K.Vector((-0.03, 0, 0.08))), cloth, "chest", rot=(0, -20, 0), bevel=0.0)
    # Hooded, frozen cloak: hood shell, long cloak panels with icicle fringe.
    hc = K.Vector(J(m, "head", 0.3))
    m.ball(0.085, tuple(hc), skin, "head", scale=(0.9, 1.05, 1.15), segs=16, rings=12)
    m.shell((0.14, 0.15, 0.17), tuple(hc + K.Vector((0, -0.02, 0.02))), cloth, "head", lat=(-60, 90), lon=(50, 310), thick=0.012, segs=18, rings=10)
    m.shell((0.14, 0.15, 0.17), tuple(hc + K.Vector((0, -0.02, 0.02))), frost, "head", lat=(55, 90), lon=(40, 320), thick=0.018, segs=12, rings=3)
    for sd in (R, L):
        m.ball(0.012, tuple(hc + K.Vector((sd * 0.03, 0.075, 0.01))), eye, "head", segs=8, rings=6)
    for face, x in ((180, 0.0), (150, 0.12), (210, -0.12)):
        m.cloth((x, -0.1, J(m, "chest", 0.9)[2]), 0.26, 0.42, 1.35, cloth, None, bend=0.08, folds=3, fold_amp=0.025, ragged=0.3, facing=face, flare=0.12, seed=int(x * 100) + 7)
    for i in range(14):
        a = math.radians(120 + i * 9)
        p = K.Vector((math.sin(a) * 0.28, math.cos(a) * 0.22 - 0.05, 0.38 + m.rng.uniform(-0.06, 0.05)))
        m.tube([p, p + K.Vector((0, 0, -m.rng.uniform(0.05, 0.14)))], [0.014, 0.0005], frost, sides=5, bone="hips")
    # Recurve bow in the left hand, string to the tips; frost along the limbs.
    hl = K.Vector(J(m, "hand.L", 0.5))
    pts, rads = [], []
    for i in range(13):
        t = (i - 6) / 6
        z = t * 0.72
        y = 0.12 * (1 - t * t) - 0.06 * abs(t) ** 3
        pts.append(hl + K.Vector((0.0, y, z)))
        rads.append(0.016 * (1 - 0.5 * abs(t)) + 0.004)
    m.tube(pts, rads, wood, sides=7, bone="hand.L")
    m.tube([pts[0], pts[-1]], [0.002, 0.002], K.mat("en_string", "#c8c0b0", 0.6), sides=4, bone="hand.L")
    for i in (2, 4, 8, 10):
        m.ball(0.02, tuple(pts[i] + K.Vector((0, 0.01, 0))), frost, "hand.L", scale=(1, 1.3, 1.6), segs=6, rings=4)
    return m.build(os.path.join(OUT, "frostbound_archer.glb"), archer_clips())


def archer_clips():
    stand = {"upper_arm.L": (20, 0, ab(L, 10)), "forearm.L": (20, 0, 0), "upper_arm.R": (5, 0, ab(R, 8)), "forearm.R": (12, 0, 0), "spine": (4, 0, 0), "chest": (4, 0, 0), "head": (6, 0, 0)}
    aim = {"upper_arm.L": (90, 0, ab(L, -5)), "forearm.L": (5, 0, 0), "upper_arm.R": (85, 0, ab(R, -30)), "forearm.R": (130, 0, 0), "chest": (0, 35, 0), "spine": (0, 15, 0), "head": (0, -40, 0),
           "thigh.L": (18, 0, 0), "thigh.R": (-12, 0, 0), "shin.L": (-8, 0, 0)}
    draw = mix(aim, {"upper_arm.R": (85, 0, ab(R, -35)), "forearm.R": (150, 0, 0), "chest": (-4, 40, 0)})
    loose = mix(aim, {"upper_arm.R": (80, 0, ab(R, 10)), "forearm.R": (40, 0, 0)})
    idle = {1: stand, 24: mix(stand, {"chest": (6, 3, 0), "head": (4, -6, 0)}), 49: stand}
    walk = walk_keys(32, 22, 40, 14, 0.03, 6)
    run = walk_keys(20, 40, 75, 30, 0.05, 14)
    a1 = {1: stand, 6: aim, 13: draw, 15: loose, 26: aim, 36: stand}
    a2 = {1: stand, 8: aim, 18: draw, 19: mix(draw, {"chest": (-6, 42, 0)}), 20: loose, 32: aim, 48: stand}
    sp = {1: stand, 8: mix(stand, {"upper_arm.R": (-45, 0, ab(R, 10)), "forearm.R": (20, 0, 0), "chest": (-6, -20, 0)}),
          12: mix(stand, {"upper_arm.R": (70, 0, ab(R, -10)), "forearm.R": (5, 0, 0), "chest": (14, 15, 0), "thigh.R": (20, 0, 0)}), 30: stand}
    kick = {1: stand, 6: mix(stand, {"thigh.R": (40, 0, 0), "shin.R": (-90, 0, 0), "chest": (-8, 0, 0)}),
            10: mix(stand, {"thigh.R": (85, 0, 0), "shin.R": (-5, 0, 0), "chest": (-14, 0, 0), "upper_arm.R": (-20, 0, ab(R, 25))}), 24: stand}
    hurt = {1: stand, 4: mix(stand, {"chest": (-20, 10, 0), "head": (-15, 0, 0)}), 14: stand}
    stag = mix(stand, {"chest": (30, 0, 0), "spine": (12, 0, 0), "head": (25, 0, 0), "upper_arm.L": (-5, 0, ab(L, 5)), "thigh.R": (20, 0, 0), "shin.R": (-40, 0, 0), "root": {"loc": (0, 0, -0.12)}})
    death = {1: stand, 14: mix(stand, {"chest": (-30, 0, 0), "head": (-25, 0, 0), "root": {"loc": (0, -0.2, -0.1)}}),
             40: {"thigh.R": (-20, 0, 0), "thigh.L": (-10, 0, 0), "chest": (-60, 0, 0), "spine": (-30, 0, 0), "head": (-20, 0, 0), "upper_arm.R": (-60, 0, ab(R, 40)), "upper_arm.L": (-70, 0, ab(L, 40)), "root": {"loc": (0, -0.4, -0.9)}}}
    return [("Idle", 48, idle, True), ("Walk", 32, walk, True), ("Run", 20, run, True), ("Attack1", 36, a1, False), ("Attack2", 48, a2, False),
            ("Special", 30, sp, False), ("Attack3", 24, kick, False), ("Hurt", 14, hurt, False), ("Stagger", 40, {1: stag, 41: stag}, True), ("Death", 40, death, False)]


# ================================================================================================
# 3. OATHBREAKER SENTINEL (giant, architectural; rigid stone segments, bronze joints)
# ================================================================================================
def build_oathbreaker_sentinel():
    K.reset()
    m = K.Model("OathbreakerSentinel", 31)
    humanoid_rig(m, 4.1, stoop=0.18, sw=0.3, arm=1.05, leg=0.9, neck=0.6)
    stone = K.mat("en_stone", "#8a8578", 0.85)
    stone_d = K.mat("en_stone_dark", "#5e5a52", 0.9)
    bronze = K.mat("en_bronze", "#7a5e34", 0.38, 0.9)
    core = K.mat("en_glow_core", "#ffcf70", 0.3, 0.0, "#ffb84a", 8.0)
    k = 4.1 / 1.85

    def fluted(bone, f0, f1, r0, r1, mat=stone, flutes=16):
        a = K.Vector(J(m, bone, f0))
        b = K.Vector(J(m, bone, f1))
        d = b - a
        mid = (a + b) / 2
        rot = d.to_track_quat("Z", "Y").to_euler()
        # Column drum: alternating radii make the flutes.
        bm = K.bmesh.new()
        n = flutes * 2
        rings = []
        for zi, z in enumerate((-0.5, 0.5)):
            rr = r0 if zi == 0 else r1
            rings.append([bm.verts.new((math.cos(2 * math.pi * i / n) * rr * (1.0 if i % 2 == 0 else 0.92), math.sin(2 * math.pi * i / n) * rr * (1.0 if i % 2 == 0 else 0.92), z * d.length)) for i in range(n)])
        for i in range(n):
            bm.faces.new([rings[0][i], rings[0][(i + 1) % n], rings[1][(i + 1) % n], rings[1][i]])
        bm.faces.new(list(reversed(rings[0])))
        bm.faces.new(rings[1])
        K.bmesh.ops.transform(bm, matrix=K.Matrix.Translation(mid) @ rot.to_matrix().to_4x4(), verts=bm.verts)
        m.add(bm, mat, bone)

    # Legs: plinth feet, pillar shins with drum breaks, thick thighs, bronze knee rings.
    for sd in (R, L):
        ft = K.Vector(J(m, "foot" + S(sd), 0.0))
        m.box((0.42, 0.62, 0.26), tuple(ft + K.Vector((0, 0.12, -0.1))), stone_d, "foot" + S(sd), bevel=0.04)
        m.box((0.36, 0.5, 0.08), tuple(ft + K.Vector((0, 0.12, 0.05))), stone, "foot" + S(sd), bevel=0.02)
        fluted("shin" + S(sd), 0.05, 0.48, 0.2, 0.19)
        fluted("shin" + S(sd), 0.52, 0.95, 0.19, 0.17)
        m.box((0.05, 0.3, 0.04), tuple(K.Vector(J(m, "shin" + S(sd), 0.5)) + K.Vector((sd * 0.18, 0, 0))), core, "shin" + S(sd), bevel=0.0)
        kn = K.Vector(J(m, "shin" + S(sd), 0.0))
        m.tube([kn + K.Vector((-0.26, 0, 0)), kn + K.Vector((0.26, 0, 0))], [0.17, 0.17], bronze, sides=14, bone="shin" + S(sd))
        for i in range(10):
            a = 2 * math.pi * i / 10
            m.box((0.05, 0.08, 0.06), tuple(kn + K.Vector((sd * 0.27, math.cos(a) * 0.18, math.sin(a) * 0.18))), bronze, "shin" + S(sd), rot=(math.degrees(a), 0, 0), bevel=0.01)
        fluted("thigh" + S(sd), 0.1, 0.92, 0.27, 0.22, stone_d)
    # Pelvis: a carved lintel; torso: a broken column core inside a block cuirass with relief
    # bands; the fracture down the chest shows the core light.
    m.box((0.9, 0.55, 0.4), J(m, "hips", 0.4), stone, "hips", bevel=0.05)
    for i in range(5):
        m.box((0.95, 0.04, 0.05), tuple(K.Vector(J(m, "hips", 0.4)) + K.Vector((0, 0.29, -0.15 + i * 0.07))), stone_d, "hips", bevel=0.01)
    fluted("spine", 0.0, 1.0, 0.36, 0.38, stone_d)
    cc = K.Vector(J(m, "chest", 0.45))
    m.box((1.15, 0.78, 0.95), tuple(cc), stone, "chest", bevel=0.07, rot=(6, 0, 0))
    for side in (R, L):
        m.box((0.5, 0.06, 0.8), tuple(cc + K.Vector((side * 0.3, 0.41, 0.0))), stone, "chest", rot=(6, side * -6, side * 3), bevel=0.03)
    for i in range(3):
        m.box((1.22, 0.86, 0.06), tuple(cc + K.Vector((0, 0, -0.3 + i * 0.3))), stone_d, "chest", rot=(6, 0, 0), bevel=0.015)
    m.box((0.07, 0.1, 0.86), tuple(cc + K.Vector((0.02, 0.42, 0))), core, "chest", rot=(6, 0, 4), bevel=0.0)
    m.ball(0.12, tuple(cc + K.Vector((0.0, 0.38, 0.1))), core, "chest", segs=10, rings=8)
    # Back: the exposed core and bronze vents (the weak point from behind).
    m.box((0.5, 0.08, 0.6), tuple(cc + K.Vector((0, -0.42, 0.05))), bronze, "chest", rot=(6, 0, 0), bevel=0.02)
    for i in range(4):
        m.box((0.4, 0.04, 0.04), tuple(cc + K.Vector((0, -0.47, -0.18 + i * 0.13))), core, "chest", rot=(6, 0, 0), bevel=0.0)
    # Shoulders: capital blocks with volutes; arms: column drums, bronze gear joints; fists.
    for sd in (R, L):
        sh = K.Vector(J(m, "upper_arm" + S(sd), 0.0))
        m.box((0.55, 0.55, 0.38), tuple(sh + K.Vector((sd * 0.1, 0, 0.12))), stone, "upper_arm" + S(sd), bevel=0.04)
        m.tube([sh + K.Vector((sd * 0.12, 0.29, 0.22)), sh + K.Vector((sd * 0.32, 0.29, 0.2)), sh + K.Vector((sd * 0.38, 0.29, 0.06)), sh + K.Vector((sd * 0.3, 0.29, 0.0))], [0.07, 0.06, 0.05, 0.03], stone_d, sides=8, bone="upper_arm" + S(sd))
        fluted("upper_arm" + S(sd), 0.15, 0.95, 0.19, 0.17)
        el = K.Vector(J(m, "forearm" + S(sd), 0.0))
        m.tube([el + K.Vector((0, -0.2, 0)), el + K.Vector((0, 0.2, 0))], [0.16, 0.16], bronze, sides=16, bone="forearm" + S(sd))
        for i in range(12):
            a = 2 * math.pi * i / 12
            m.box((0.05, 0.06, 0.07), tuple(el + K.Vector((math.cos(a) * 0.17, 0.0, math.sin(a) * 0.17))), bronze, "forearm" + S(sd), rot=(0, -math.degrees(a), 0), bevel=0.01)
        fluted("forearm" + S(sd), 0.12, 0.95, 0.17, 0.2)
        hd = K.Vector(J(m, "hand" + S(sd), 0.35))
        m.box((0.36, 0.34, 0.32), tuple(hd), stone_d, "hand" + S(sd), bevel=0.05)
        for i in range(4):
            m.box((0.075, 0.1, 0.2), tuple(hd + K.Vector((-0.12 + i * 0.08, 0.13, -0.2))), stone, "hand" + S(sd), rot=(18, 0, 0), bevel=0.02)
        m.box((0.09, 0.12, 0.16), tuple(hd + K.Vector((-sd * 0.17, 0.12, -0.05))), stone, "hand" + S(sd), rot=(0, 0, sd * 25), bevel=0.02)
    # Head: a weathered capital with a slit of light; broken crown of stone teeth.
    hc = K.Vector(J(m, "head", 0.35))
    m.box((0.5, 0.48, 0.42), tuple(hc), stone, "head", bevel=0.05)
    m.box((0.56, 0.54, 0.08), tuple(hc + K.Vector((0, 0, 0.24))), stone_d, "head", bevel=0.02)
    m.box((0.36, 0.06, 0.045), tuple(hc + K.Vector((0, 0.24, 0.03))), core, "head", bevel=0.0)
    for i, (x, hgt) in enumerate(((-0.2, 0.22), (-0.07, 0.12), (0.06, 0.28), (0.19, 0.1))):
        m.box((0.09, 0.09, hgt), tuple(hc + K.Vector((x, 0.12, 0.28 + hgt / 2))), stone_d, "head", rot=(0, (i - 1.5) * 6, 0), bevel=0.015)
    return m.build(os.path.join(OUT, "oathbreaker_sentinel.glb"), golem_clips())


def golem_clips():
    st = {"upper_arm.R": (10, 0, ab(R, 12)), "upper_arm.L": (10, 0, ab(L, 12)), "forearm.R": (20, 0, 0), "forearm.L": (20, 0, 0), "chest": (8, 0, 0), "thigh.R": (-6, 0, 0), "thigh.L": (8, 0, 0), "shin.R": (-10, 0, 0), "shin.L": (-12, 0, 0)}
    idle = {1: st, 30: mix(st, {"chest": (11, 2, 0), "head": (5, -5, 0)}), 61: st}
    walk = walk_keys(48, 16, 26, 10, 0.06, 8, extra={"forearm.R": (20, 0, 0), "forearm.L": (20, 0, 0)})
    a1 = {1: st, 10: mix(st, {"upper_arm.R": (165, 0, ab(R, 5)), "upper_arm.L": (165, 0, ab(L, 5)), "forearm.R": (40, 0, 0), "forearm.L": (40, 0, 0), "chest": (-14, 0, 0), "spine": (-6, 0, 0), "root": {"loc": (0, -0.1, 0.05)}}),
          13: mix(st, {"upper_arm.R": (170, 0, ab(R, 3)), "upper_arm.L": (170, 0, ab(L, 3)), "forearm.R": (35, 0, 0), "forearm.L": (35, 0, 0), "chest": (-16, 0, 0), "root": {"loc": (0, -0.12, 0.06)}}),
          15: mix(st, {"upper_arm.R": (60, 0, ab(R, -8)), "upper_arm.L": (60, 0, ab(L, -8)), "forearm.R": (10, 0, 0), "forearm.L": (10, 0, 0), "chest": (35, 0, 0), "spine": (15, 0, 0), "thigh.R": (30, 0, 0), "shin.R": (-35, 0, 0), "root": {"loc": (0, 0.3, -0.35)}}),
          26: mix(st, {"upper_arm.R": (55, 0, ab(R, -6)), "upper_arm.L": (55, 0, ab(L, -6)), "chest": (32, 0, 0), "spine": (12, 0, 0), "root": {"loc": (0, 0.3, -0.32)}}),
          36: st}
    a2 = {1: st, 10: mix(st, {"upper_arm.R": (60, 0, ab(R, -60)), "forearm.R": (30, 0, 0), "chest": (0, 45, 0), "spine": (0, 15, 0), "root": {"loc": (0, -0.05, -0.05)}}),
          15: mix(st, {"upper_arm.R": (75, 0, ab(R, 70)), "forearm.R": (5, 0, 0), "chest": (6, -50, 0), "spine": (4, -18, 0), "thigh.R": (20, 0, 0), "root": {"loc": (0, 0.1, -0.1)}}),
          24: mix(st, {"upper_arm.R": (60, 0, ab(R, 80)), "chest": (4, -55, 0), "root": {"loc": (0, 0.1, -0.08)}}), 36: st}
    sp = {1: st, 10: mix(st, {"upper_arm.R": (150, 0, ab(R, 20)), "upper_arm.L": (150, 0, ab(L, 20)), "forearm.R": (60, 0, 0), "forearm.L": (60, 0, 0), "chest": (-18, 0, 0), "thigh.R": (-20, 0, 0), "thigh.L": (-20, 0, 0), "shin.R": (-40, 0, 0), "shin.L": (-40, 0, 0), "root": {"loc": (0, 0, 0.25)}}),
          15: mix(st, {"upper_arm.R": (75, 0, ab(R, 10)), "upper_arm.L": (75, 0, ab(L, 10)), "forearm.R": (0, 0, 0), "forearm.L": (0, 0, 0), "chest": (45, 0, 0), "spine": (20, 0, 0), "thigh.R": (45, 0, 0), "thigh.L": (45, 0, 0), "shin.R": (-70, 0, 0), "shin.L": (-70, 0, 0), "root": {"loc": (0, 0.2, -0.6)}}),
          28: mix(st, {"chest": (40, 0, 0), "thigh.R": (40, 0, 0), "thigh.L": (40, 0, 0), "shin.R": (-60, 0, 0), "shin.L": (-60, 0, 0), "root": {"loc": (0, 0.2, -0.5)}}), 36: st}
    roar = {1: st, 12: mix(st, {"chest": (-22, 0, 0), "head": (-25, 0, 0), "upper_arm.R": (30, 0, ab(R, 55)), "upper_arm.L": (30, 0, ab(L, 55)), "forearm.R": (60, 0, 0), "forearm.L": (60, 0, 0)}), 28: mix(st, {"chest": (-18, 0, 0), "head": (-20, 0, 0), "upper_arm.R": (30, 0, ab(R, 55)), "upper_arm.L": (30, 0, ab(L, 55))}), 36: st}
    hurt = {1: st, 5: mix(st, {"chest": (-6, 6, 0), "head": (-8, 0, 0)}), 16: st}
    stag = mix(st, {"chest": (30, 0, 0), "spine": (12, 0, 0), "head": (20, 0, 0), "upper_arm.R": (-10, 0, ab(R, 4)), "upper_arm.L": (-10, 0, ab(L, 4)), "thigh.R": (50, 0, 0), "shin.R": (-95, 0, 0), "thigh.L": (-10, 0, 0), "root": {"loc": (0, 0, -0.5)}})
    death = {1: st, 16: stag, 40: {"thigh.R": (80, 0, 0), "thigh.L": (80, 0, 0), "shin.R": (-95, 0, 0), "shin.L": (-95, 0, 0), "chest": (70, 0, 0), "spine": (25, 0, 0), "head": (20, 0, 0), "upper_arm.R": (60, 0, ab(R, 30)), "upper_arm.L": (60, 0, ab(L, 30)), "root": {"loc": (0, 0.4, -1.5)}}}
    return [("Idle", 60, idle, True), ("Walk", 48, walk, True), ("Attack1", 36, a1, False), ("Attack2", 36, a2, False), ("Special", 36, sp, False),
            ("Roar", 36, roar, False), ("Hurt", 16, hurt, False), ("Stagger", 40, {1: stag, 20: mix(stag, {"chest": (34, 4, 0)}), 41: stag}, True), ("Death", 40, death, False)]


# ================================================================================================
# 4. PALE WRAITH (elongated, floating, layered translucent robes, distorted face)
# ================================================================================================
def build_pale_wraith():
    K.reset()
    m = K.Model("PaleWraith", 41)
    humanoid_rig(m, 2.45, stoop=0.12, sw=0.17, arm=1.35, leg=0.8, neck=1.5)
    skin = K.mat("en_wraith_skin", "#b4b8bc", 0.6)
    robe = K.mat("en_wraith_robe", "#c8d2da", 0.9, 0.0, None, 0.0, alpha=0.55)
    robe_d = K.mat("en_wraith_robe_dark", "#5a646e", 0.95, 0.0, None, 0.0, alpha=0.75)
    eye = K.mat("en_glow_pale", "#dff6ff", 0.3, 0.0, "#d8f4ff", 9.0)
    void = K.mat("en_void", "#050505", 1.0)
    m._claw = K.mat("en_bone", "#c8c0aa", 0.55)
    humanoid_body(m, skin, r=0.72, limb=0.7, subd=2, legs=False, gaunt=0.7, displace=("STUCCI", 0.2, 0.01))
    for sd in (R, L):
        fingers(m, sd, skin, length=0.2, r=0.009, curl=20, claws=0.07, spread=1.4)
    # Head: long skull, sunken sockets, a jaw hanging too low (distorted), fragmented crown shards.
    hc = K.Vector(J(m, "head", 0.35))
    m.ball(0.1, tuple(hc + K.Vector((0, 0.0, 0.02))), skin, "head", scale=(0.85, 1.0, 1.45), segs=18, rings=14)
    m.ball(0.06, tuple(hc + K.Vector((0, 0.05, -0.14))), skin, "head", scale=(0.9, 1.0, 1.6), segs=12, rings=10)
    for sd in (R, L):
        m.ball(0.026, tuple(hc + K.Vector((sd * 0.035, 0.08, 0.04))), void, "head", scale=(1, 0.6, 1.4), segs=10, rings=8)
        m.ball(0.008, tuple(hc + K.Vector((sd * 0.035, 0.092, 0.04))), eye, "head", segs=8, rings=6)
    m.box((0.05, 0.02, 0.09), tuple(hc + K.Vector((0, 0.09, -0.12))), void, "head", bevel=0.01)
    for i in range(6):
        a = math.radians(-60 + i * 24)
        p = hc + K.Vector((math.sin(a) * 0.09, -0.02, 0.15))
        m.tube([p, p + K.Vector((math.sin(a) * 0.05, -0.03, 0.12 + (i % 2) * 0.06))], [0.012, 0.0005], skin, sides=5, bone="head")
    # Robes: three translucent layers, longest at the back; tattered strips trailing below.
    for layer, (w0, w1, ln, a) in enumerate(((0.4, 0.75, 1.55, 0.55), (0.36, 0.62, 1.3, 0.6), (0.3, 0.5, 1.05, 0.7))):
        mat = robe if layer != 1 else robe_d
        for face in (0, 120, 240):
            m.cloth((0, 0, J(m, "chest", 0.85)[2] - layer * 0.05), w0, w1, ln, mat, None, bend=0.16, folds=3, fold_amp=0.04, ragged=0.45, facing=face, flare=0.2, seed=layer * 10 + face, allowed=("hips", "spine", "chest"))
    m.shell((0.17, 0.16, 0.2), tuple(hc + K.Vector((0, -0.04, 0.05))), robe_d, "head", lat=(-40, 90), lon=(60, 300), thick=0.01, segs=16, rings=8)
    for i in range(10):
        a = 2 * math.pi * i / 10
        top = K.Vector((math.sin(a) * 0.3, math.cos(a) * 0.28, 0.25))
        m.tube([top, top + K.Vector((math.sin(a) * 0.08, math.cos(a) * 0.08, -0.35)), top + K.Vector((math.sin(a) * 0.05, math.cos(a) * 0.12, -0.7))], [0.03, 0.02, 0.0005], robe, sides=5, bone="hips")
    return m.build(os.path.join(OUT, "pale_wraith.glb"), wraith_clips())


def wraith_clips():
    st = {"upper_arm.R": (15, 0, ab(R, 18)), "upper_arm.L": (15, 0, ab(L, 18)), "forearm.R": (30, 0, 0), "forearm.L": (30, 0, 0), "chest": (14, 0, 0), "neck": (20, 0, 0), "head": (-10, 0, 8)}
    idle = {1: st, 24: mix(st, {"chest": (16, 4, 3), "head": (-6, 6, -6), "upper_arm.R": (20, 0, ab(R, 22))}), 49: st}
    drift = {1: mix(st, {"chest": (20, 0, 0)}), 17: mix(st, {"chest": (22, 6, 2), "upper_arm.R": (-10, 0, ab(R, 20)), "upper_arm.L": (-10, 0, ab(L, 20))}), 33: mix(st, {"chest": (20, 0, 0)})}
    a1 = {1: st, 10: mix(st, {"upper_arm.R": (140, -30, ab(R, 40)), "forearm.R": (40, 0, 0), "chest": (-4, -30, 0)}),
          15: mix(st, {"upper_arm.R": (40, 30, ab(R, -25)), "forearm.R": (0, 0, 0), "chest": (22, 30, 0), "root": {"loc": (0, 0.3, 0)}}),
          20: mix(st, {"upper_arm.L": (140, 30, ab(L, 40)), "forearm.L": (40, 0, 0), "chest": (6, 30, 0), "upper_arm.R": (20, 0, ab(R, 10)), "root": {"loc": (0, 0.3, 0)}}),
          25: mix(st, {"upper_arm.L": (40, -30, ab(L, -25)), "forearm.L": (0, 0, 0), "chest": (22, -30, 0), "root": {"loc": (0, 0.55, 0)}}), 36: st}
    a2 = {1: st, 9: mix(st, {"upper_arm.R": (150, 0, ab(R, 10)), "forearm.R": (70, 0, 0), "chest": (-10, -20, 0)}), 12: mix(st, {"upper_arm.R": (85, 0, ab(R, 0)), "forearm.R": (0, 0, 0), "chest": (20, 20, 0)}), 30: st}
    sp = {1: st, 10: mix(st, {"upper_arm.R": (30, 0, ab(R, 70)), "upper_arm.L": (30, 0, ab(L, 70)), "forearm.R": (10, 0, 0), "forearm.L": (10, 0, 0), "chest": (-25, 0, 0), "neck": (-20, 0, 0), "head": (-30, 0, 0)}),
          14: mix(st, {"upper_arm.R": (20, 0, ab(R, 95)), "upper_arm.L": (20, 0, ab(L, 95)), "chest": (-30, 0, 0), "neck": (-25, 0, 0), "head": (-35, 0, 0), "root": {"loc": (0, 0, 0.25)}}),
          28: mix(st, {"upper_arm.R": (20, 0, ab(R, 90)), "upper_arm.L": (20, 0, ab(L, 90)), "chest": (-28, 0, 0), "root": {"loc": (0, 0, 0.2)}}), 36: st}
    hurt = {1: st, 4: mix(st, {"chest": (-10, 20, 10), "head": (-30, 20, 0)}), 14: st}
    stag = mix(st, {"chest": (45, 0, 10), "neck": (30, 0, 0), "head": (20, 0, 20), "upper_arm.R": (-10, 0, ab(R, 5)), "upper_arm.L": (-10, 0, ab(L, 5)), "root": {"loc": (0, 0, -0.35)}})
    death = {1: st, 14: mix(st, {"chest": (-30, 0, 0), "head": (-40, 0, 0), "upper_arm.R": (40, 0, ab(R, 80)), "upper_arm.L": (40, 0, ab(L, 80)), "root": {"loc": (0, 0, 0.3)}}),
             40: mix(stag, {"chest": (80, 0, 0), "root": {"loc": (0, 0, -1.2)}})}
    return [("Idle", 48, idle, True), ("Walk", 32, drift, True), ("Attack1", 36, a1, False), ("Attack2", 30, a2, False), ("Special", 36, sp, False),
            ("Hurt", 14, hurt, False), ("Stagger", 40, {1: stag, 20: mix(stag, {"chest": (50, 5, 14)}), 41: stag}, True), ("Death", 40, death, False)]


# ================================================================================================
# Quadruped skeleton (stalker, blightmaw)
# ================================================================================================
def quad_rig(m, length=2.0, height=1.0, fore=1.0, hind=1.0, neck=0.45, head=0.4):
    hy, cy = -length * 0.38, length * 0.3
    hz = height * hind
    cz = height * fore
    m.bone("root", (0, 0, 0), (0, 0.3, 0))
    m.bone("hips", (0, hy, hz), (0, hy + length * 0.3, hz + 0.02), "root")
    m.bone("spine", (0, hy + length * 0.3, hz + 0.02), (0, cy - 0.05, cz + 0.06), "hips")
    m.bone("chest", (0, cy - 0.05, cz + 0.06), (0, cy + 0.12, cz + 0.08), "spine")
    m.bone("neck", (0, cy + 0.12, cz + 0.08), (0, cy + 0.12 + neck * 0.75, cz + 0.08 + neck * 0.45), "chest")
    nk = K.Vector((0, cy + 0.12 + neck * 0.75, cz + 0.08 + neck * 0.45))
    m.bone("head", tuple(nk), tuple(nk + K.Vector((0, head, -head * 0.15))), "neck")
    m.bone("jaw", tuple(nk + K.Vector((0, head * 0.15, -head * 0.2))), tuple(nk + K.Vector((0, head * 0.95, -head * 0.35))), "head")
    m.bone("tail", (0, hy, hz), (0, hy - length * 0.25, hz - 0.05), "hips")
    m.bone("tail2", (0, hy - length * 0.25, hz - 0.05), (0, hy - length * 0.5, hz - 0.15), "tail")
    for sd in (R, L):
        x = sd * length * 0.13
        m.bone("upper_arm" + S(sd), (x, cy, cz - 0.05), (x * 1.05, cy + 0.06, cz * 0.55), "chest")
        m.bone("forearm" + S(sd), (x * 1.05, cy + 0.06, cz * 0.55), (x * 1.05, cy + 0.02, cz * 0.12), "upper_arm" + S(sd))
        m.bone("hand" + S(sd), (x * 1.05, cy + 0.02, cz * 0.12), (x * 1.05, cy + 0.2, 0.02), "forearm" + S(sd))
        m.bone("thigh" + S(sd), (x, hy, hz - 0.05), (x * 1.05, hy + 0.2, hz * 0.55), "hips")
        m.bone("shin" + S(sd), (x * 1.05, hy + 0.2, hz * 0.55), (x * 1.05, hy - 0.08, hz * 0.2), "thigh" + S(sd))
        m.bone("foot" + S(sd), (x * 1.05, hy - 0.08, hz * 0.2), (x * 1.05, hy + 0.1, 0.02), "shin" + S(sd))


def quad_body(m, material, torso=(0.25, 0.3, 0.22), limb=0.07, displace=None, subd=2, tail=True, neck_r=0.1, head_r=(0.09, 0.12)):
    v, e, rad = [], [], []

    def add(p, rr):
        v.append(p)
        rad.append(rr)
        return len(v) - 1
    hp = add(J(m, "hips", 0.3), (torso[0] * 0.85, torso[2] * 0.85))
    md = add(J(m, "spine", 0.5), (torso[0] * 0.8, torso[2] * 0.9))
    ch = add(J(m, "chest", 0.0), (torso[0], torso[2]))
    ct = add(J(m, "chest", 1.0), (torso[0] * 0.85, torso[2] * 0.9))
    nk = add(J(m, "neck", 0.55), neck_r)
    hd = add(J(m, "head", 0.4), head_r)
    e += [(hp, md), (md, ch), (ch, ct), (ct, nk), (nk, hd)]
    if tail:
        t1 = add(J(m, "tail", 0.6), 0.06)
        t2 = add(J(m, "tail2", 1.0), 0.015)
        e += [(hp, t1), (t1, t2)]
    for sd in (R, L):
        sh = add(J(m, "upper_arm" + S(sd), 0.05), limb * 1.4)
        el = add(J(m, "forearm" + S(sd), 0.0), limb)
        wr = add(J(m, "hand" + S(sd), 0.0), limb * 0.7)
        pw = add(J(m, "hand" + S(sd), 0.8), (limb * 0.9, limb * 0.5))
        th = add(J(m, "thigh" + S(sd), 0.05), limb * 1.5)
        kn = add(J(m, "shin" + S(sd), 0.0), limb * 1.0)
        hk = add(J(m, "foot" + S(sd), 0.0), limb * 0.65)
        ft = add(J(m, "foot" + S(sd), 0.85), (limb * 0.85, limb * 0.45))
        e += [(ch, sh), (sh, el), (el, wr), (wr, pw), (hp, th), (th, kn), (kn, hk), (hk, ft)]
    m.skin(v, e, rad, material, subd=subd, displace=displace)


def quad_walk(n=32, sw=18, knee=25, bob=0.03, lift=None):
    q = n // 4
    k = {}
    for i, f in enumerate((1, 1 + q, 1 + 2 * q, 1 + 3 * q, 1 + n)):
        ph = i % 4
        a = 1 if ph == 0 else -1 if ph == 2 else 0
        k[f] = {"upper_arm.R": (sw * a, 0, 0), "upper_arm.L": (-sw * a, 0, 0), "thigh.R": (-sw * a, 0, 0), "thigh.L": (sw * a, 0, 0),
                "forearm.R": (knee if ph == 3 else 0, 0, 0), "forearm.L": (knee if ph == 1 else 0, 0, 0),
                "shin.R": (-knee if ph == 1 else 0, 0, 0), "shin.L": (-knee if ph == 3 else 0, 0, 0),
                "spine": (0, 4 * a, 0), "neck": (2 * a, 0, 0), "tail": (0, 10 * a, 0),
                "root": {"loc": (0, 0, -bob if ph in (0, 2) else bob)}}
    return k


# ================================================================================================
# 5. ROOTBOUND STALKER
# ================================================================================================
def build_rootbound_stalker():
    K.reset()
    m = K.Model("RootboundStalker", 51)
    quad_rig(m, length=2.0, height=0.85, fore=1.12, hind=0.9, neck=0.42, head=0.36)
    bark = K.mat("en_bark", "#4a3a2a", 0.92)
    moss = K.mat("en_moss", "#3c5a24", 0.95)
    claw = K.mat("en_claw", "#2a2420", 0.45)
    eye = K.mat("en_glow_green", "#9cff7a", 0.3, 0.0, "#7aff5a", 8.0)
    vein = K.mat("en_glow_vein", "#3cff8a", 0.4, 0.0, "#2ee07a", 2.5)
    m._claw = claw
    quad_body(m, bark, torso=(0.2, 0.0, 0.17), limb=0.055, displace=("VORONOI", 0.08, 0.055), tail=True, neck_r=0.075, head_r=(0.075, 0.1))
    # Skull: long wedge of bark plates, low brow, jaw of splintered teeth; two eye pits.
    hh = K.Vector(J(m, "head", 0.0))
    ht = K.Vector(J(m, "head", 1.0))
    m.tube([hh + K.Vector((0, -0.02, 0.04)), (hh + ht) / 2 + K.Vector((0, 0, 0.05)), ht + K.Vector((0, 0.03, 0.0))], [0.1, 0.075, 0.025], bark, sides=10, bone="head", scale_xy=(1.0, 0.75))
    jh = K.Vector(J(m, "jaw", 0.0))
    jt = K.Vector(J(m, "jaw", 1.0))
    m.tube([jh, (jh + jt) / 2, jt], [0.06, 0.045, 0.015], bark, sides=8, bone="jaw", scale_xy=(1.0, 0.6))
    for i in range(7):
        t = 0.25 + i * 0.1
        for sd in (R, L):
            p = jh.lerp(jt, t) + K.Vector((sd * 0.035, 0, 0.02))
            m.tube([p, p + K.Vector((0, 0.01, 0.045 - i * 0.003))], [0.008, 0.0005], K.mat("en_bone", "#c8c0aa", 0.55), sides=4, bone="jaw")
    for sd in (R, L):
        m.ball(0.017, tuple(hh.lerp(ht, 0.45) + K.Vector((sd * 0.055, 0, 0.055))), eye, "head", scale=(1.0, 1.4, 0.7), segs=8, rings=6)
        # Long forelimbs end in three hooked claws; hind feet in two.
        pw = K.Vector(J(m, "hand" + S(sd), 0.85))
        for c in range(3):
            base = pw + K.Vector(((c - 1) * 0.03, 0.02, 0.0))
            m.tube([base, base + K.Vector(((c - 1) * 0.01, 0.07, 0.02)), base + K.Vector(((c - 1) * 0.015, 0.13, -0.04))], [0.014, 0.01, 0.0005], claw, sides=6, bone="hand" + S(sd))
        fp = K.Vector(J(m, "foot" + S(sd), 0.85))
        for c in range(2):
            base = fp + K.Vector(((c - 0.5) * 0.04, 0.02, 0.0))
            m.tube([base, base + K.Vector((0, 0.06, 0.01)), base + K.Vector((0, 0.1, -0.03))], [0.012, 0.008, 0.0005], claw, sides=6, bone="foot" + S(sd))
        # Bark spurs on the elbows.
        el = K.Vector(J(m, "forearm" + S(sd), 0.05))
        m.tube([el, el + K.Vector((sd * 0.03, -0.12, 0.06))], [0.025, 0.0005], bark, sides=6, bone="forearm" + S(sd))
    # Root tendrils trailing from the spine; moss in the hollows; faint emerald veins.
    for i in range(6):
        t = 0.1 + i * 0.15
        p = K.Vector(J(m, "spine", t)) + K.Vector((0, 0, 0.15))
        sd = 1 if i % 2 else -1
        m.tube([p, p + K.Vector((sd * 0.08, -0.12, 0.08)), p + K.Vector((sd * 0.12, -0.3, 0.05)), p + K.Vector((sd * 0.1, -0.42, -0.05))], [0.03, 0.022, 0.012, 0.0005], bark, sides=6, bone="spine" if t < 0.9 else "chest")
    for i in range(5):
        p = K.Vector(J(m, "spine", 0.15 + i * 0.18)) + K.Vector((m.rng.uniform(-0.08, 0.08), 0, 0.14))
        m.ball(0.06, tuple(p), moss, "spine", scale=(1.2, 1.4, 0.45), segs=8, rings=5)
    for sd in (R, L):
        a = K.Vector(J(m, "spine", 0.2)) + K.Vector((sd * 0.15, 0, 0.0))
        m.tube([a, a + K.Vector((sd * 0.02, 0.3, 0.05)), a + K.Vector((sd * 0.0, 0.6, 0.12))], [0.006, 0.006, 0.004], vein, sides=4, bone="spine")
    return m.build(os.path.join(OUT, "rootbound_stalker.glb"), stalker_clips())


def stalker_clips():
    st = {"neck": (-8, 0, 0), "head": (6, 0, 0), "upper_arm.R": (-6, 0, 0), "upper_arm.L": (-6, 0, 0), "forearm.R": (12, 0, 0), "forearm.L": (12, 0, 0), "thigh.R": (-10, 0, 0), "thigh.L": (-10, 0, 0), "shin.R": (-15, 0, 0), "shin.L": (-15, 0, 0), "root": {"loc": (0, 0, -0.06)}}
    idle = {1: st, 20: mix(st, {"neck": (-4, 8, 0), "head": (2, 6, 0), "tail": (0, 12, 0)}), 41: st}
    walk = quad_walk(28, 20, 28, 0.025)
    run = quad_walk(14, 42, 50, 0.07)
    # Claw combo: right (f15, 40%), left (f24, 63%), both (f34, 90%) of 38.
    a1 = {1: st,
          10: mix(st, {"upper_arm.R": (60, 0, ab(R, 20)), "forearm.R": (40, 0, 0), "spine": (8, 0, 0), "neck": (5, 0, 0), "jaw": (-25, 0, 0)}),
          15: mix(st, {"upper_arm.R": (-20, 0, ab(R, -15)), "forearm.R": (0, 0, 0), "spine": (-6, 10, 0), "root": {"loc": (0, 0.2, -0.08)}}),
          20: mix(st, {"upper_arm.L": (60, 0, ab(L, 20)), "forearm.L": (40, 0, 0), "spine": (8, -5, 0), "root": {"loc": (0, 0.2, -0.06)}}),
          24: mix(st, {"upper_arm.L": (-20, 0, ab(L, -15)), "forearm.L": (0, 0, 0), "spine": (-6, -10, 0), "root": {"loc": (0, 0.35, -0.08)}}),
          30: mix(st, {"upper_arm.R": (70, 0, ab(R, 10)), "upper_arm.L": (70, 0, ab(L, 10)), "forearm.R": (50, 0, 0), "forearm.L": (50, 0, 0), "spine": (14, 0, 0), "thigh.R": (-30, 0, 0), "thigh.L": (-30, 0, 0), "root": {"loc": (0, 0.3, 0.05)}}),
          34: mix(st, {"upper_arm.R": (-30, 0, ab(R, -10)), "upper_arm.L": (-30, 0, ab(L, -10)), "forearm.R": (0, 0, 0), "forearm.L": (0, 0, 0), "spine": (-10, 0, 0), "jaw": (-30, 0, 0), "root": {"loc": (0, 0.55, -0.1)}}),
          38: st}
    # Leap: crouch (launch at 29% = f11), airborne, strike at 40% (f15) of 38, sprawl.
    crouch = mix(st, {"thigh.R": (-35, 0, 0), "thigh.L": (-35, 0, 0), "shin.R": (-50, 0, 0), "shin.L": (-50, 0, 0), "upper_arm.R": (15, 0, 0), "upper_arm.L": (15, 0, 0), "forearm.R": (40, 0, 0), "forearm.L": (40, 0, 0), "spine": (6, 0, 0), "root": {"loc": (0, -0.05, -0.25)}})
    air = mix(st, {"upper_arm.R": (75, 0, ab(R, 15)), "upper_arm.L": (75, 0, ab(L, 15)), "forearm.R": (10, 0, 0), "forearm.L": (10, 0, 0), "thigh.R": (30, 0, 0), "thigh.L": (30, 0, 0), "shin.R": (-10, 0, 0), "shin.L": (-10, 0, 0), "spine": (-14, 0, 0), "jaw": (-35, 0, 0)})
    leap = {1: st, 9: crouch, 11: crouch, 13: air, 15: mix(air, {"upper_arm.R": (-25, 0, 0), "upper_arm.L": (-25, 0, 0), "spine": (12, 0, 0), "jaw": (-40, 0, 0)}),
            22: mix(st, {"spine": (14, 0, 0), "neck": (-15, 0, 0), "upper_arm.R": (-30, 0, ab(R, 20)), "upper_arm.L": (-30, 0, ab(L, 20)), "root": {"loc": (0, 0.1, -0.15)}}), 38: st}
    hidden = mix(st, {"thigh.R": (-60, 0, 0), "thigh.L": (-60, 0, 0), "shin.R": (-70, 0, 0), "shin.L": (-70, 0, 0), "upper_arm.R": (40, 0, ab(R, 25)), "upper_arm.L": (40, 0, ab(L, 25)), "forearm.R": (80, 0, 0), "forearm.L": (80, 0, 0), "neck": (-25, 0, 0), "root": {"loc": (0, 0, -0.45)}})
    hurt = {1: st, 4: mix(st, {"spine": (-12, 15, 0), "neck": (20, 20, 0)}), 12: st}
    stag = mix(st, {"thigh.R": (-40, 0, 0), "shin.R": (-60, 0, 0), "upper_arm.L": (30, 0, ab(L, 30)), "forearm.L": (60, 0, 0), "spine": (10, 0, 12), "neck": (-30, 0, 0), "root": {"loc": (0, 0, -0.3)}})
    death = {1: st, 10: mix(st, {"spine": (-25, 0, 0), "neck": (30, 0, 0), "root": {"loc": (0, -0.1, 0.05)}}),
             30: mix(hidden, {"spine": (0, 0, 40), "neck": (-10, 30, 0), "root": {"loc": (0, 0, -0.55)}})}
    roar = {1: st, 10: mix(st, {"neck": (25, 0, 0), "head": (20, 0, 0), "jaw": (-45, 0, 0), "spine": (-10, 0, 0)}), 24: st}
    return [("Idle", 40, idle, True), ("Walk", 28, walk, True), ("Run", 14, run, True), ("Attack1", 38, a1, False), ("Leap", 38, leap, False),
            ("Hidden", 24, {1: hidden, 25: hidden}, True), ("Roar", 24, roar, False), ("Hurt", 12, hurt, False), ("Stagger", 30, {1: stag, 15: mix(stag, {"spine": (12, 0, 16)}), 31: stag}, True), ("Death", 30, death, False)]


# ================================================================================================
# 6. BLIGHTMAW
# ================================================================================================
def build_blightmaw():
    K.reset()
    m = K.Model("Blightmaw", 61)
    quad_rig(m, length=3.2, height=1.55, fore=1.18, hind=0.95, neck=0.55, head=0.75)
    hide = K.mat("en_hide", "#2e2620", 0.85)
    bark = K.mat("en_bark_dark", "#3a2c20", 0.95)
    amber = K.mat("en_glow_amber", "#ffb040", 0.25, 0.0, "#ff9a2a", 5.0)
    bone = K.mat("en_bone", "#c8c0aa", 0.55)
    m._claw = bone
    quad_body(m, hide, torso=(0.62, 0.0, 0.58), limb=0.16, displace=("CLOUDS", 0.35, 0.04), tail=True, neck_r=0.34, head_r=(0.28, 0.24))
    # Massive shoulder hump and hindquarters.
    m.ball(0.55, tuple(K.Vector(J(m, "chest", 0.3)) + K.Vector((0, 0, 0.3))), hide, "chest", scale=(1.25, 1.0, 0.85), segs=18, rings=12)
    m.ball(0.48, tuple(K.Vector(J(m, "hips", 0.4)) + K.Vector((0, 0, 0.12))), hide, "hips", scale=(1.15, 1.0, 0.85), segs=16, rings=10)
    # Bark plates over the back: overlapping shells.
    for i in range(7):
        t = i / 6
        b = "hips" if t < 0.3 else ("spine" if t < 0.75 else "chest")
        p = K.Vector(J(m, "hips", 0.2)).lerp(K.Vector(J(m, "chest", 0.8)), t) + K.Vector((0, 0, 0.55 + 0.2 * math.sin(t * math.pi)))
        m.shell((0.48, 0.32, 0.22), tuple(p), bark, b, lat=(10, 90), lon=(0, 360), thick=0.04, rot=(-12, 0, 0), segs=14, rings=5)
    # Head: heavy skull, brow ridge plates, a deep lower jaw with irregular teeth.
    hh = K.Vector(J(m, "head", 0.0))
    ht = K.Vector(J(m, "head", 1.0))
    m.tube([hh + K.Vector((0, -0.05, 0.08)), hh.lerp(ht, 0.5) + K.Vector((0, 0, 0.1)), ht + K.Vector((0, 0.02, 0.02))], [0.3, 0.26, 0.15], hide, sides=12, bone="head", scale_xy=(1.0, 0.8))
    m.shell((0.3, 0.35, 0.16), tuple(hh.lerp(ht, 0.35) + K.Vector((0, 0, 0.22))), bark, "head", lat=(0, 90), lon=(-90, 90), thick=0.03, segs=12, rings=4)
    jh = K.Vector(J(m, "jaw", 0.0))
    jt = K.Vector(J(m, "jaw", 1.0))
    m.tube([jh, jh.lerp(jt, 0.5), jt], [0.22, 0.2, 0.12], hide, sides=10, bone="jaw", scale_xy=(1.0, 0.6))
    for i in range(9):
        t = 0.2 + i * 0.085
        for sd in (R, L):
            ln = m.rng.uniform(0.05, 0.13)
            p = jh.lerp(jt, t) + K.Vector((sd * (0.14 - i * 0.008), 0, 0.08))
            m.tube([p, p + K.Vector((sd * m.rng.uniform(-0.01, 0.02), m.rng.uniform(-0.01, 0.02), ln))], [0.022, 0.0005], bone, sides=5, bone="jaw")
            q = hh.lerp(ht, 0.25 + i * 0.08) + K.Vector((sd * (0.17 - i * 0.008), 0.0, -0.14))
            m.tube([q, q + K.Vector((0, 0.01, -m.rng.uniform(0.04, 0.1)))], [0.02, 0.0005], bone, sides=5, bone="head")
    for sd in (R, L):
        m.ball(0.035, tuple(hh.lerp(ht, 0.42) + K.Vector((sd * 0.2, 0, 0.15))), amber, "head", segs=8, rings=6)
    # Amber corruption growths bursting along the flanks and back.
    for i in range(14):
        t = m.rng.uniform(0.05, 0.95)
        sd = R if i % 2 else L
        b = "hips" if t < 0.3 else ("spine" if t < 0.7 else "chest")
        p = K.Vector(J(m, "hips", 0.1)).lerp(K.Vector(J(m, "chest", 0.9)), t) + K.Vector((sd * m.rng.uniform(0.35, 0.55), 0, m.rng.uniform(0.0, 0.4)))
        r = m.rng.uniform(0.05, 0.12)
        m.ball(r, tuple(p), amber, b, scale=(1.0, 1.0, 1.2), segs=10, rings=8)
        m.ball(r * 1.35, tuple(p + K.Vector((0, 0, -r * 0.4))), bark, b, scale=(1.0, 1.0, 0.6), segs=8, rings=5)
    # Feet: splayed toes with blunt claws.
    for sd in (R, L):
        for bn in ("hand", "foot"):
            pw = K.Vector(J(m, bn + S(sd), 0.85))
            for c in range(4):
                base = pw + K.Vector(((c - 1.5) * 0.06, 0.04, 0.0))
                m.tube([base, base + K.Vector(((c - 1.5) * 0.02, 0.1, -0.02)), base + K.Vector(((c - 1.5) * 0.025, 0.16, -0.06))], [0.035, 0.025, 0.0005], bone, sides=6, bone=bn + S(sd))
    return m.build(os.path.join(OUT, "blightmaw.glb"), maw_clips())


def maw_clips():
    st = {"neck": (-6, 0, 0), "head": (4, 0, 0), "root": {"loc": (0, 0, -0.04)}}
    idle = {1: st, 30: mix(st, {"spine": (2, 0, 0), "neck": (-2, 6, 0), "jaw": (-6, 0, 0), "tail": (0, 10, 0)}), 61: st}
    walk = quad_walk(40, 18, 22, 0.05)
    run = quad_walk(20, 32, 40, 0.1)
    a1 = {1: st, 10: mix(st, {"neck": (20, 0, 0), "head": (15, 0, 0), "jaw": (-40, 0, 0), "spine": (-4, 0, 0), "root": {"loc": (0, -0.1, 0)}}),
          15: mix(st, {"neck": (-20, 0, 0), "head": (-10, 0, 0), "jaw": (0, 0, 0), "spine": (6, 0, 0), "upper_arm.R": (15, 0, 0), "upper_arm.L": (15, 0, 0), "root": {"loc": (0, 0.4, -0.08)}}),
          24: mix(st, {"neck": (-14, 10, 0), "jaw": (-8, 0, 0), "root": {"loc": (0, 0.35, -0.05)}}), 36: st}
    a2 = {1: st, 10: mix(st, {"spine": (-8, 25, 0), "neck": (-5, 20, 0), "thigh.R": (-25, 0, 0), "thigh.L": (-25, 0, 0), "root": {"loc": (0, -0.15, -0.1)}}),
          15: mix(st, {"spine": (6, -30, 0), "neck": (-15, -20, 0), "upper_arm.R": (25, 0, 0), "upper_arm.L": (25, 0, 0), "thigh.R": (20, 0, 0), "thigh.L": (20, 0, 0), "root": {"loc": (0, 0.6, -0.05)}}),
          26: mix(st, {"spine": (4, -15, 0), "root": {"loc": (0, 0.5, -0.04)}}), 36: st}
    charge = quad_walk(12, 40, 50, 0.12)
    for f in charge:
        charge[f]["neck"] = (-25, 0, 0)
        charge[f]["head"] = (-10, 0, 0)
    rear = mix(st, {"spine": (40, 0, 0), "chest": (10, 0, 0), "thigh.R": (-30, 0, 0), "thigh.L": (-30, 0, 0), "upper_arm.R": (40, 0, 0), "upper_arm.L": (40, 0, 0), "forearm.R": (70, 0, 0), "forearm.L": (70, 0, 0), "neck": (20, 0, 0), "jaw": (-40, 0, 0), "root": {"loc": (0, -0.2, 0.15)}})
    sp = {1: st, 10: rear, 13: mix(rear, {"spine": (45, 0, 0)}), 15: mix(st, {"spine": (-6, 0, 0), "upper_arm.R": (-10, 0, 0), "upper_arm.L": (-10, 0, 0), "neck": (-20, 0, 0), "root": {"loc": (0, 0.2, -0.2)}}), 30: st}
    roar = {1: st, 12: mix(st, {"neck": (35, 0, 0), "head": (25, 0, 0), "jaw": (-50, 0, 0), "spine": (-6, 0, 0)}), 30: mix(st, {"neck": (30, 0, 0), "jaw": (-45, 0, 0)}), 36: st}
    hurt = {1: st, 5: mix(st, {"spine": (-6, 12, 0), "neck": (14, 15, 0)}), 16: st}
    stag = mix(st, {"thigh.R": (-30, 0, 0), "shin.R": (-50, 0, 0), "upper_arm.L": (30, 0, 0), "forearm.L": (80, 0, 0), "upper_arm.R": (20, 0, 0), "forearm.R": (60, 0, 0), "spine": (6, 0, 10), "neck": (-35, 0, 0), "jaw": (-20, 0, 0), "root": {"loc": (0, 0, -0.45)}})
    death = {1: st, 14: stag, 40: mix(stag, {"spine": (0, 0, 50), "neck": (-20, 30, 0), "root": {"loc": (0, 0, -0.9)}})}
    return [("Idle", 60, idle, True), ("Walk", 40, walk, True), ("Run", 20, run, True), ("Attack1", 36, a1, False), ("Attack2", 36, a2, False), ("Charge", 12, charge, True),
            ("Special", 30, sp, False), ("Roar", 36, roar, False), ("Hurt", 16, hurt, False), ("Stagger", 40, {1: stag, 20: mix(stag, {"neck": (-30, 6, 0)}), 41: stag}, True), ("Death", 40, death, False)]


# ================================================================================================
# 7. THORNBOUND
# ================================================================================================
def build_thornbound():
    K.reset()
    m = K.Model("Thornbound", 71)
    humanoid_rig(m, 3.85, stoop=0.22, sw=0.48, arm=1.12, leg=0.9, neck=0.8)
    bark = K.mat("en_bark", "#4a3a2a", 0.92)
    bark_d = K.mat("en_bark_dark", "#3a2c20", 0.95)
    moss = K.mat("en_moss", "#3c5a24", 0.95)
    stone = K.mat("en_stone", "#8a8578", 0.85)
    heart = K.mat("en_glow_amber", "#ffb040", 0.25, 0.0, "#ff9a2a", 6.0)
    m._claw = bark_d
    humanoid_body(m, bark, r=2.1, limb=2.4, subd=2, displace=("VORONOI", 0.18, 0.07))
    # Root muscles: twisted cords wrapping the limbs and torso.
    for bn in ("upper_arm", "forearm", "thigh", "shin"):
        for sd in (R, L):
            a = K.Vector(J(m, bn + S(sd), 0.0))
            b = K.Vector(J(m, bn + S(sd), 1.0))
            for c in range(3):
                pts = []
                for i in range(6):
                    t = i / 5
                    ang = c * 2.1 + t * 2.5
                    pts.append(a.lerp(b, t) + K.Vector((math.cos(ang) * 0.13, math.sin(ang) * 0.13, 0)))
                m.tube(pts, [0.045, 0.05, 0.05, 0.045, 0.04, 0.03], bark_d, sides=6, bone=bn + S(sd), jitter=0.15)
    # Layered bark armour on chest and shoulders; an ancient carved stone and a ruin slab embedded;
    # the amber heart glows through the split chest.
    cc = K.Vector(J(m, "chest", 0.45))
    for i in range(4):
        m.shell((0.5 - i * 0.04, 0.32, 0.25), tuple(cc + K.Vector((0, 0.06, 0.3 - i * 0.18))), bark_d, "chest", lat=(-40, 70), lon=(-110, 110), thick=0.05, segs=14, rings=5)
    m.box((0.28, 0.12, 0.36), tuple(cc + K.Vector((0.18, 0.38, -0.05))), stone, "chest", rot=(10, 20, -12), bevel=0.03)
    m.box((0.2, 0.03, 0.14), tuple(cc + K.Vector((0.18, 0.44, -0.02))), K.mat("en_stone_dark", "#5e5a52", 0.9), "chest", rot=(10, 20, -12), bevel=0.01)
    m.ball(0.12, tuple(cc + K.Vector((-0.12, 0.33, -0.1))), heart, "chest", segs=12, rings=8)
    m.ball(0.2, tuple(cc + K.Vector((-0.12, 0.28, -0.1))), bark_d, "chest", scale=(1.0, 0.6, 1.3), segs=12, rings=8)
    for sd in (R, L):
        sh = K.Vector(J(m, "upper_arm" + S(sd), 0.0))
        m.shell((0.32, 0.3, 0.22), tuple(sh + K.Vector((sd * 0.08, 0, 0.1))), bark_d, "upper_arm" + S(sd), lat=(-10, 90), lon=(0, 360), thick=0.05, segs=14, rings=5)
        m.box((0.22, 0.2, 0.18), tuple(sh + K.Vector((sd * 0.12, -0.05, 0.3))), stone, "upper_arm" + S(sd), rot=(15, 30, 10), bevel=0.03)
        for i in range(6):
            m.ball(0.09, tuple(sh + K.Vector((sd * m.rng.uniform(0.0, 0.25), m.rng.uniform(-0.15, 0.15), 0.25))), moss, "upper_arm" + S(sd), scale=(1.3, 1.3, 0.5), segs=8, rings=5)
        # Thorns along the outer forearm and upper arm.
        for bn in ("forearm", "upper_arm"):
            for i in range(9):
                t = 0.1 + i * 0.09
                p = K.Vector(J(m, bn + S(sd), t))
                ang = m.rng.uniform(-0.8, 0.8)
                d = K.Vector((sd * math.cos(ang), math.sin(ang), 0.2))
                base = p + d * 0.16
                m.tube([base, base + d * m.rng.uniform(0.08, 0.16)], [0.025, 0.0005], bark_d, sides=5, bone=bn + S(sd))
        # Root fingers: long, knuckled, hooked.
        hb = K.Vector(J(m, "hand" + S(sd), 0.2))
        for c in range(4):
            a = math.radians(-30 + c * 20)
            base = hb + K.Vector((math.sin(a) * 0.08 * sd, math.cos(a) * 0.08, -0.05))
            m.tube([base, base + K.Vector((math.sin(a) * 0.06 * sd, 0.08, -0.2)), base + K.Vector((math.sin(a) * 0.08 * sd, 0.15, -0.38)), base + K.Vector((math.sin(a) * 0.08 * sd, 0.22, -0.44))], [0.05, 0.04, 0.025, 0.0005], bark_d, sides=6, bone="hand" + S(sd), jitter=0.1)
        # Feet: root splays gripping the ground.
        ft = K.Vector(J(m, "foot" + S(sd), 0.0))
        for c in range(5):
            a = math.radians(-60 + c * 30)
            m.tube([ft, ft + K.Vector((math.sin(a) * 0.2, math.cos(a) * 0.25, -0.05)), ft + K.Vector((math.sin(a) * 0.38, math.cos(a) * 0.45, -0.18))], [0.09, 0.06, 0.0005], bark_d, sides=6, bone="foot" + S(sd), jitter=0.1)
    # Head: a heavy knot of bark with two deep eye-hollows; branch crown above.
    hc = K.Vector(J(m, "head", 0.3))
    m.ball(0.22, tuple(hc), bark, "head", scale=(1.0, 1.1, 1.25), segs=16, rings=12)
    for sd in (R, L):
        m.ball(0.05, tuple(hc + K.Vector((sd * 0.08, 0.19, 0.03))), K.mat("en_void", "#050505", 1.0), "head", scale=(1, 0.5, 1.2), segs=8, rings=6)
        m.ball(0.022, tuple(hc + K.Vector((sd * 0.08, 0.205, 0.03))), heart, "head", segs=8, rings=6)
    for c in range(7):
        a = math.radians(-75 + c * 25)
        base = hc + K.Vector((math.sin(a) * 0.14, -0.04, 0.2))
        mid = base + K.Vector((math.sin(a) * 0.25, -0.05, 0.35))
        tip = mid + K.Vector((math.sin(a) * 0.3, -0.12, 0.35 + (c % 2) * 0.2))
        m.tube([base, mid, tip], [0.05, 0.03, 0.0005], bark_d, sides=6, bone="head", jitter=0.1)
        side_tip = mid + K.Vector((math.sin(a + 0.6) * 0.18, 0.08, 0.2))
        m.tube([mid, side_tip], [0.022, 0.0005], bark_d, sides=5, bone="head")
    return m.build(os.path.join(OUT, "thornbound.glb"), thorn_clips())


def thorn_clips():
    base = golem_clips()
    st = {"upper_arm.R": (14, 0, ab(R, 14)), "upper_arm.L": (14, 0, ab(L, 14)), "forearm.R": (25, 0, 0), "forearm.L": (25, 0, 0), "chest": (12, 0, 0), "neck": (-6, 0, 0)}
    erupt = {1: st, 8: mix(st, {"upper_arm.R": (150, 0, ab(R, 15)), "upper_arm.L": (150, 0, ab(L, 15)), "forearm.R": (50, 0, 0), "forearm.L": (50, 0, 0), "chest": (-18, 0, 0)}),
             12: mix(st, {"upper_arm.R": (60, 0, ab(R, 5)), "upper_arm.L": (60, 0, ab(L, 5)), "forearm.R": (20, 0, 0), "forearm.L": (20, 0, 0), "chest": (45, 0, 0), "spine": (20, 0, 0), "thigh.R": (35, 0, 0), "thigh.L": (35, 0, 0), "shin.R": (-50, 0, 0), "shin.L": (-50, 0, 0), "root": {"loc": (0, 0.2, -0.5)}}),
             24: mix(st, {"chest": (40, 0, 0), "spine": (16, 0, 0), "upper_arm.R": (55, 0, 0), "upper_arm.L": (55, 0, 0), "root": {"loc": (0, 0.2, -0.45)}}), 30: st}
    ring = {1: st, 8: mix(st, {"upper_arm.R": (20, 0, ab(R, 80)), "upper_arm.L": (20, 0, ab(L, 80)), "chest": (-14, 0, 0), "thigh.R": (60, 0, 0), "shin.R": (-70, 0, 0)}),
            12: mix(st, {"upper_arm.R": (10, 0, ab(R, 95)), "upper_arm.L": (10, 0, ab(L, 95)), "chest": (18, 0, 0), "thigh.R": (5, 0, 0), "root": {"loc": (0, 0, -0.2)}}), 30: st}
    out = []
    for name, ln, keys, loop in base:
        if name == "Special":
            out.append(("Special", 30, erupt, False))
        elif name == "Attack2":
            out.append(("Attack2", 30, ring, False))
            out.append(("Attack1", 36, [c for c in base if c[0] == "Attack2"][0][2], False))
        elif name == "Attack1":
            continue
        else:
            out.append((name, ln, keys, loop))
    return out


# ================================================================================================
# 8. BLIGHTCALLER
# ================================================================================================
def build_blightcaller():
    K.reset()
    m = K.Model("Blightcaller", 81)
    humanoid_rig(m, 2.3, stoop=0.07, sw=0.17, arm=1.12, leg=1.05, neck=1.15)
    skin = K.mat("en_wraith_skin", "#8c8a80", 0.65)
    robe = K.mat("en_cloth_robe", "#2e3020", 0.95)
    robe_l = K.mat("en_cloth_robe_light", "#4a4a34", 0.95)
    wood = K.mat("en_wood_dark", "#2a1e14", 0.7)
    mask = K.mat("en_mask_wood", "#6a5038", 0.6)
    moss = K.mat("en_moss", "#3c5a24", 0.95)
    orb = K.mat("en_glow_green", "#9cff7a", 0.3, 0.0, "#7aff5a", 8.0)
    amber = K.mat("en_glow_amber", "#ffb040", 0.25, 0.0, "#ff9a2a", 5.0)
    bone = K.mat("en_bone", "#c8c0aa", 0.55)
    m._claw = bone
    humanoid_body(m, skin, r=0.78, limb=0.75, subd=2, gaunt=0.8)
    for sd in (R, L):
        fingers(m, sd, skin, length=0.13, r=0.009, curl=30, spread=1.2)
    # Robes: long layered skirts and a mantle with a ragged hood.
    for face in (0, 120, 240):
        m.cloth((0, 0, J(m, "chest", 0.7)[2]), 0.34, 0.72, 1.8, robe, None, bend=0.14, folds=4, fold_amp=0.03, ragged=0.18, facing=face, flare=0.18, seed=face + 2)
    for face in (60, 180, 300):
        m.cloth((0, 0, J(m, "chest", 0.95)[2]), 0.36, 0.5, 0.75, robe_l, None, bend=0.16, folds=3, fold_amp=0.03, ragged=0.4, facing=face, flare=0.1, seed=face + 9, allowed=("spine", "chest"))
    hc = K.Vector(J(m, "head", 0.3))
    m.ball(0.09, tuple(hc), skin, "head", scale=(0.9, 1.0, 1.15), segs=14, rings=10)
    m.shell((0.15, 0.16, 0.19), tuple(hc + K.Vector((0, -0.03, 0.03))), robe, "head", lat=(-60, 90), lon=(55, 305), thick=0.012, segs=18, rings=10)
    # Carved root mask: long oval face, cut eye holes, root horns branching from the brow.
    outline = [(math.sin(a) * 0.085, math.cos(a) * 0.15) for a in [i * 2 * math.pi / 16 for i in range(16)]]
    m.profile(outline, 0.025, tuple(hc + K.Vector((0, 0.1, -0.02))), mask, "head", bevel=0.006)
    for sd in (R, L):
        m.ball(0.022, tuple(hc + K.Vector((sd * 0.035, 0.115, 0.02))), K.mat("en_void", "#050505", 1.0), "head", scale=(1, 0.6, 1.5), segs=8, rings=6)
        m.ball(0.007, tuple(hc + K.Vector((sd * 0.035, 0.12, 0.02))), orb, "head", segs=6, rings=4)
        p = hc + K.Vector((sd * 0.05, 0.08, 0.1))
        m.tube([p, p + K.Vector((sd * 0.06, -0.02, 0.12)), p + K.Vector((sd * 0.14, -0.06, 0.2)), p + K.Vector((sd * 0.16, -0.08, 0.3))], [0.014, 0.011, 0.007, 0.0005], wood, sides=5, bone="head", jitter=0.1)
        q = p + K.Vector((sd * 0.06, -0.02, 0.12))
        m.tube([q, q + K.Vector((sd * 0.02, 0.04, 0.1))], [0.007, 0.0005], wood, sides=4, bone="head")
    for i in range(5):
        m.box((0.003, 0.004, 0.05 + 0.02 * (i % 2)), tuple(hc + K.Vector((-0.04 + i * 0.02, 0.12, -0.1))), K.mat("en_void", "#050505", 1.0), "head", bevel=0.0)
    # Moss on the shoulders, a sash with hanging bone charms, amber growths at the collar.
    for sd in (R, L):
        for i in range(4):
            m.ball(0.05, tuple(K.Vector(J(m, "upper_arm" + S(sd), 0.0)) + K.Vector((sd * m.rng.uniform(-0.04, 0.05), m.rng.uniform(-0.06, 0.06), 0.06))), moss, "upper_arm" + S(sd), scale=(1.2, 1.2, 0.45), segs=8, rings=5)
    m.cyl(0.14, 0.14, 0.06, J(m, "hips", 0.2), robe_l, "hips", segs=16, scale=(1, 0.85, 1))
    for i in range(4):
        p = K.Vector(J(m, "hips", 0.1)) + K.Vector((-0.1 + i * 0.07, 0.13, -0.05))
        m.tube([p, p + K.Vector((0, 0.01, -0.15))], [0.003, 0.003], K.mat("en_string", "#c8c0b0", 0.6), sides=4, bone="hips")
        m.ball(0.018, tuple(p + K.Vector((0, 0.01, -0.17))), bone, "hips", scale=(1, 0.8, 1.3), segs=6, rings=5)
    for i in range(3):
        m.ball(0.03, tuple(K.Vector(J(m, "chest", 0.95)) + K.Vector((-0.08 + i * 0.08, 0.1, -0.02))), amber, "chest", segs=8, rings=6)
    # Twisted branch staff in the right hand, a cage of roots around the emerald orb at its head.
    hr = K.Vector(J(m, "hand.R", 0.5))
    pts = []
    for i in range(14):
        t = i / 13
        pts.append(hr + K.Vector((math.sin(t * 9) * 0.02, 0.05 + math.cos(t * 7) * 0.015, -0.9 + t * 2.1)))
    m.tube(pts, [0.03 - 0.012 * (i / 13) for i in range(14)], wood, sides=7, bone="hand.R")
    top = pts[-1] + K.Vector((0, 0, 0.12))
    m.ball(0.075, tuple(top), orb, "hand.R", segs=12, rings=8)
    for c in range(5):
        a = 2 * math.pi * c / 5
        m.tube([pts[-1], top + K.Vector((math.cos(a) * 0.11, math.sin(a) * 0.11, 0.0)), top + K.Vector((math.cos(a) * 0.04, math.sin(a) * 0.04, 0.14))], [0.012, 0.009, 0.0005], wood, sides=5, bone="hand.R")
    m.ball(0.035, tuple(pts[9] + K.Vector((0.02, 0, 0))), amber, "hand.R", segs=8, rings=6)
    return m.build(os.path.join(OUT, "blightcaller.glb"), caller_clips())


def caller_clips():
    st = {"upper_arm.R": (25, 0, ab(R, 10)), "forearm.R": (45, 0, 0), "upper_arm.L": (10, 0, ab(L, 12)), "forearm.L": (30, 0, 0), "chest": (6, 0, 0), "head": (6, 0, 0)}
    idle = {1: st, 24: mix(st, {"chest": (8, 4, 0), "head": (4, -8, 0), "upper_arm.L": (14, 0, ab(L, 16))}), 49: st}
    walk = walk_keys(32, 18, 34, 0, 0.025, 5, arms=False, extra={"upper_arm.R": (25, 0, ab(R, 10)), "forearm.R": (45, 0, 0), "upper_arm.L": (10, 0, ab(L, 12)), "forearm.L": (30, 0, 0)})
    a1 = {1: st, 8: mix(st, {"upper_arm.R": (10, 0, ab(R, 20)), "forearm.R": (80, 0, 0), "chest": (-8, -20, 0), "upper_arm.L": (60, 0, ab(L, 10))}),
          12: mix(st, {"upper_arm.R": (75, 0, ab(R, 0)), "forearm.R": (15, 0, 0), "chest": (14, 15, 0), "upper_arm.L": (80, 0, ab(L, -5)), "forearm.L": (5, 0, 0), "thigh.R": (18, 0, 0)}), 30: st}
    sp = {1: st, 8: mix(st, {"upper_arm.R": (130, 0, ab(R, 10)), "forearm.R": (60, 0, 0), "chest": (-14, 0, 0)}),
          12: mix(st, {"upper_arm.R": (40, 0, ab(R, -5)), "forearm.R": (10, 0, 0), "chest": (30, 0, 0), "spine": (10, 0, 0), "thigh.R": (25, 0, 0), "shin.R": (-25, 0, 0), "root": {"loc": (0, 0.1, -0.15)}}), 30: st}
    cast = {1: mix(st, {"upper_arm.R": (150, 0, ab(R, 15)), "forearm.R": (20, 0, 0), "upper_arm.L": (110, 0, ab(L, 30)), "forearm.L": (20, 0, 0), "chest": (-14, 0, 0), "head": (-20, 0, 0)}),
            13: mix(st, {"upper_arm.R": (155, 0, ab(R, 10)), "forearm.R": (15, 0, 0), "upper_arm.L": (115, 0, ab(L, 35)), "chest": (-16, 6, 0), "head": (-24, 6, 0)}),
            25: mix(st, {"upper_arm.R": (150, 0, ab(R, 15)), "forearm.R": (20, 0, 0), "upper_arm.L": (110, 0, ab(L, 30)), "forearm.L": (20, 0, 0), "chest": (-14, 0, 0), "head": (-20, 0, 0)})}
    hurt = {1: st, 4: mix(st, {"chest": (-20, 15, 0), "head": (-20, 0, 0)}), 14: st}
    stag = mix(st, {"chest": (35, 0, 0), "spine": (12, 0, 0), "head": (25, 0, 0), "upper_arm.R": (-5, 0, ab(R, 10)), "forearm.R": (20, 0, 0), "thigh.L": (25, 0, 0), "shin.L": (-50, 0, 0), "root": {"loc": (0, 0, -0.15)}})
    death = {1: st, 12: mix(st, {"chest": (-25, 0, 0), "head": (-30, 0, 0), "root": {"loc": (0, -0.1, 0)}}),
             40: {"thigh.R": (85, 0, 0), "thigh.L": (85, 0, 0), "shin.R": (-100, 0, 0), "shin.L": (-100, 0, 0), "chest": (75, 0, 0), "spine": (25, 0, 0), "head": (20, 0, 0), "upper_arm.R": (70, 0, ab(R, 25)), "upper_arm.L": (70, 0, ab(L, 25)), "root": {"loc": (0, 0.2, -0.75)}}}
    return [("Idle", 48, idle, True), ("Walk", 32, walk, True), ("Attack1", 30, a1, False), ("Special", 30, sp, False), ("Cast", 24, cast, True),
            ("Hurt", 14, hurt, False), ("Stagger", 40, {1: stag, 20: mix(stag, {"chest": (40, 5, 0)}), 41: stag}, True), ("Death", 40, death, False)]


BUILDERS = {
    "hollowed_knight": build_hollowed_knight,
    "frostbound_archer": build_frostbound_archer,
    "oathbreaker_sentinel": build_oathbreaker_sentinel,
    "pale_wraith": build_pale_wraith,
    "rootbound_stalker": build_rootbound_stalker,
    "blightmaw": build_blightmaw,
    "thornbound": build_thornbound,
    "blightcaller": build_blightcaller,
}

if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    os.makedirs(OUT, exist_ok=True)
    for name in (argv or list(BUILDERS)):
        BUILDERS[name]()
    print("COMBAT_ROSTER_DONE")
