"""Three more original foes for the combat overhaul, on the same kit as build_combat_roster.py.

  blender -b --factory-startup --python tools/blender/build_combat_overhaul.py -- [names...]

  hollow_acolyte      corrupted  a robed Aetherion keeper with nothing left under the hood
  oathbound_captain   elite      an Order captain in white-gold plate with a two-handed sword
  gate_breaker        boss       the brute chained to the bastion gate until it carried the gate away

Squad foes (foe.gd) strike at 40% of each clip. The boss clips are 24 fps and their strike frames are
listed beside each clip; scripts/combat/gate_breaker.gd names the same moments in seconds.
"""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import enemy_kit as K  # noqa: E402
import build_combat_roster as B  # noqa: E402
from build_combat_roster import J, L, R, S, ab, humanoid_body, humanoid_rig, fingers, mix, walk_keys  # noqa: E402

OUT = B.OUT
V = K.Vector


def at(m, bone, f=0.0, off=(0, 0, 0)):
    return tuple(V(J(m, bone, f)) + V(off))


# ================================================================================================
def build_hollow_acolyte():
    K.reset()
    m = K.Model("HollowAcolyte", 61)
    humanoid_rig(m, 2.15, stoop=0.08, sw=0.17, arm=1.12, leg=1.05, neck=1.15)
    skin = K.mat("en_ash_skin", "#6e6874", 0.6)
    robe = K.mat("en_cloth_ash", "#b9b2a6", 0.95)
    night = K.mat("en_cloth_night", "#1c1826", 0.95)
    gold = K.mat("en_bronze", "#8a6a3a", 0.36, 0.9)
    void = K.mat("en_void", "#040404", 1.0)
    glass = K.mat("en_voidglass", "#2a1c3c", 0.12, 0.3)
    glow = K.mat("en_glow_void", "#b070ff", 0.3, 0.0, "#a35cff", 7.0)
    m._claw = glass
    humanoid_body(m, skin, r=0.8, limb=0.78, subd=2, gaunt=0.8, displace=("CLOUDS", 0.2, 0.012))
    for sd in (R, L):
        fingers(m, sd, skin, length=0.12, r=0.009, curl=30, claws=0.05)
        # Wide sleeves, dark inside; the right arm is glass to the elbow (where it took hold).
        m.tube([J(m, "upper_arm" + S(sd), 0.1), J(m, "upper_arm" + S(sd), 0.95)], [0.085, 0.09], robe, sides=14, bone="upper_arm" + S(sd))
        m.tube([J(m, "forearm" + S(sd), 0.0), J(m, "forearm" + S(sd), 0.62), at(m, "forearm" + S(sd), 0.78, (0, -0.05, 0))], [0.085, 0.13, 0.16], robe, sides=16, bone="forearm" + S(sd), cap=False, scale_xy=(0.8, 1.15))
        m.tube([J(m, "forearm" + S(sd), 0.05), J(m, "forearm" + S(sd), 0.7)], [0.075, 0.12], night, sides=14, bone="forearm" + S(sd), scale_xy=(0.78, 1.1))
    for i in range(7):
        a = V(J(m, "forearm.R", 0.35 + i * 0.09))
        m.tube([a, a + V((0.05 + 0.01 * (i % 3), -0.01, 0.05))], [0.018, 0.001], glass, sides=5, bone="forearm.R")
    z = J(m, "chest", 0.75)[2]
    m.shell((0.185, 0.135, 0.34), at(m, "chest", 0.05), robe, "chest", lat=(-70, 78), thick=0.014, segs=22, rings=10)
    # Mantle over the shoulders, night-dark, with the keepers' gold band.
    m.shell((0.27, 0.19, 0.2), at(m, "chest", 0.62), night, "chest", lat=(-12, 82), thick=0.014, segs=26, rings=8)
    m.cyl(0.262, 0.268, 0.028, at(m, "chest", 0.52), gold, "chest", segs=26, scale=(1, 0.71, 1))
    m.cyl(0.165, 0.17, 0.05, at(m, "hips", 0.55), gold, "hips", segs=20, scale=(1, 0.76, 1))
    for f, w0, w1, n, sd2 in ((0, 0.34, 0.62, 4, 3), (180, 0.36, 0.74, 5, 4), (90, 0.26, 0.5, 3, 5), (-90, 0.26, 0.5, 3, 6)):
        r = 0.13 if f in (0, 180) else 0.15
        off = {0: (0, r, 0), 180: (0, -r, 0), 90: (-r, 0, 0), -90: (r, 0, 0)}[f]
        m.cloth(at(m, "hips", 0.6, off), w0, w1, 1.12, robe if sd2 != 4 else night, None, bend=0.05, folds=n, fold_amp=0.03, ragged=0.3, facing=f, flare=0.1, seed=sd2)
    m.cloth(at(m, "hips", 0.6, (0, 0.15, 0)), 0.13, 0.16, 0.95, night, None, bend=0.02, folds=1, fold_amp=0.01, ragged=0.2, flare=0.07, seed=8)
    m.box((0.06, 0.012, 0.11), at(m, "hips", 0.2, (0, 0.175, -0.05)), gold, "hips", bevel=0.004)
    # Hood with nothing in it: a black hollow, one vertical crack of light, and a broken halo behind.
    hc = V(J(m, "head", 0.3))
    m.shell((0.15, 0.17, 0.2), tuple(hc + V((0, -0.015, 0.02))), robe, "head", lat=(-62, 90), lon=(42, 318), thick=0.016, segs=24, rings=12)
    m.shell((0.125, 0.14, 0.17), tuple(hc + V((0, -0.01, 0.01))), void, "head", lat=(-75, 88), thick=0.008, segs=18, rings=10)
    m.box((0.008, 0.01, 0.14), tuple(hc + V((0.004, 0.133, 0.0))), glow, "head", rot=(4, 0, 6), bevel=0.0)
    m.box((0.006, 0.01, 0.05), tuple(hc + V((-0.02, 0.131, 0.035))), glow, "head", rot=(0, 0, -30), bevel=0.0)
    import math
    for i in range(14):
        if i in (3, 4, 9):
            continue
        a = math.radians(i * 360 / 14)
        c = hc + V((math.sin(a) * 0.27, -0.13, 0.05 + math.cos(a) * 0.27))
        m.box((0.125, 0.014, 0.026), tuple(c), gold, "head", rot=(0, math.degrees(a), 0), bevel=0.004)
    # Glaive: a long haft, a crescent of black glass.
    hr = V(J(m, "hand.R", 0.55))
    m.cyl(0.015, 0.015, 1.95, tuple(hr + V((0, 0.25, 0))), K.mat("en_wood_dark", "#2a1e14", 0.7), "hand.R", rot=(-90, 0, 0), segs=10)
    m.cyl(0.026, 0.02, 0.12, tuple(hr + V((0, 1.2, 0))), gold, "hand.R", rot=(-90, 0, 0), segs=12)
    m.blade(0.78, 0.075, 0.013, tuple(hr + V((0, 1.22, 0))), glass, "hand.R", rot=(-90, 90, 0), fuller=False, tip=0.75, curve=0.3)
    m.blade(0.3, 0.045, 0.011, tuple(hr + V((0, 1.22, 0))), glass, "hand.R", rot=(-60, 90, 180), fuller=False, tip=0.8, curve=0.08)
    m.box((0.006, 0.4, 0.008), tuple(hr + V((0.0, 1.5, 0.02))), glow, "hand.R", rot=(6, 0, 0), bevel=0.0)
    g = {"upper_arm.R": (32, 0, ab(R, 12)), "forearm.R": (52, 0, 0), "upper_arm.L": (34, 0, ab(L, 4)), "forearm.L": (62, 0, 0), "chest": (8, 12, 0), "head": (6, -8, 0), "spine": (4, 0, 0)}
    arms = {k: v for k, v in g.items() if "arm" in k or k == "chest"}
    idle = {1: g, 24: mix(g, {"chest": (11, 14, 0), "head": (2, -4, 3), "root": {"loc": (0, 0, 0.02)}}), 49: g}
    walk = walk_keys(36, 14, 24, 0, 0.012, 6, arms=False, extra=arms)
    run = walk_keys(22, 26, 40, 0, 0.02, 20, arms=False, extra=arms)
    a1 = {1: g, 9: mix(g, {"upper_arm.R": (60, -30, ab(R, 62)), "forearm.R": (45, 0, 0), "chest": (0, -48, 0), "spine": (0, -14, 0), "root": {"loc": (0, -0.05, -0.03)}}),
          14: mix(g, {"upper_arm.R": (78, 20, ab(R, 5)), "forearm.R": (8, 0, 0), "chest": (14, 36, 0), "spine": (6, 12, 0), "thigh.L": (28, 0, 0), "shin.L": (-24, 0, 0), "root": {"loc": (0, 0.15, -0.07)}}),
          18: mix(g, {"upper_arm.R": (85, 20, ab(R, -30)), "forearm.R": (30, 0, 0), "chest": (8, 56, 0), "spine": (0, 14, 0), "root": {"loc": (0, 0.15, -0.05)}}),
          23: mix(g, {"upper_arm.R": (74, -20, ab(R, 40)), "forearm.R": (4, 0, 0), "chest": (12, -34, 0), "spine": (4, -10, 0), "thigh.R": (26, 0, 0), "shin.R": (-22, 0, 0), "root": {"loc": (0, 0.3, -0.07)}}), 34: g}
    a2 = {1: g, 8: mix(g, {"upper_arm.L": (30, 0, ab(L, 40)), "forearm.L": (100, 0, 0), "chest": (-10, 28, 0), "head": (-10, 0, 0)}),
          12: mix(g, {"upper_arm.L": (92, 0, ab(L, -6)), "forearm.L": (6, 0, 0), "chest": (14, -24, 0), "thigh.L": (20, 0, 0)}), 30: g}
    sp = {1: g, 8: mix(g, {"upper_arm.L": (70, 0, ab(L, 60)), "forearm.L": (30, 0, 0), "chest": (-12, 26, 0), "head": (-12, 0, 0)}),
          12: mix(g, {"upper_arm.L": (95, 0, ab(L, 0)), "forearm.L": (0, 0, 0), "chest": (20, -26, 0), "spine": (8, 0, 0), "thigh.L": (34, 0, 0), "shin.L": (-30, 0, 0), "root": {"loc": (0, 0.1, -0.08)}}),
          19: mix(g, {"upper_arm.L": (50, 0, ab(L, 14)), "forearm.L": (110, 0, 0), "chest": (-8, 20, 0)}), 30: g}
    cast = {1: mix(g, {"chest": (34, 0, 0), "spine": (10, 0, 0), "head": (30, 0, 0), "thigh.L": (60, 0, 0), "shin.L": (-80, 0, 0), "thigh.R": (-10, 0, 0), "shin.R": (-70, 0, 0), "root": {"loc": (0, 0, -0.42)}})}
    cast[25] = dict(cast[1])
    cast[13] = mix(cast[1], {"head": (36, 0, 0)})
    hurt = {1: g, 4: mix(g, {"chest": (-22, -14, 0), "head": (-18, 10, 0), "root": {"loc": (0, -0.08, 0)}}), 14: g}
    st = mix(g, {"chest": (36, 0, 0), "spine": (14, 0, 0), "head": (24, 0, 0), "upper_arm.R": (10, 0, ab(R, 10)), "forearm.R": (25, 0, 0), "upper_arm.L": (0, 0, ab(L, 8)), "thigh.R": (28, 0, 0), "shin.R": (-52, 0, 0), "root": {"loc": (0, 0, -0.16)}})
    death = {1: g, 10: mix(g, {"chest": (-28, 0, 0), "head": (-34, 0, 0), "upper_arm.L": (60, 0, ab(L, 50))}),
             40: {"thigh.R": (85, 0, 0), "thigh.L": (85, 0, 0), "shin.R": (-100, 0, 0), "shin.L": (-100, 0, 0), "chest": (74, 0, 0), "spine": (26, 0, 0), "head": (24, 0, 0), "upper_arm.R": (70, 0, ab(R, 25)), "upper_arm.L": (70, 0, ab(L, 25)), "root": {"loc": (0, 0.2, -0.78)}}}
    clips = [("Idle", 48, idle, True), ("Walk", 36, walk, True), ("Run", 22, run, True), ("Attack1", 34, a1, False), ("Attack2", 30, a2, False), ("Special", 30, sp, False),
             ("Cast", 24, cast, True), ("Hurt", 14, hurt, False), ("Stagger", 40, {1: st, 20: mix(st, {"chest": (41, 5, 0)}), 41: st}, True), ("Death", 40, death, False)]
    return m.build(os.path.join(OUT, "hollow_acolyte.glb"), clips)


# ================================================================================================
def plate(m, steel, dark, trim, leather, scale=1.0, shoulder=3):
    """Full harness over humanoid_body: cuirass, fauld, arms, legs."""
    s = scale
    m.shell((0.205 * s, 0.155 * s, 0.29 * s), at(m, "chest", 0.3), steel, "chest", lat=(-65, 78), lon=(-95, 95), thick=0.022, segs=22, rings=12)
    m.shell((0.205 * s, 0.148 * s, 0.28 * s), at(m, "chest", 0.3), dark, "chest", lat=(-65, 78), lon=(95, 265), thick=0.022, segs=16, rings=10)
    m.shell((0.19 * s, 0.15 * s, 0.14 * s), at(m, "spine", 0.4), dark, "spine", lat=(-45, 60), lon=(-100, 100), thick=0.018, segs=16, rings=6)
    for i in range(4):
        m.shell(((0.215 + i * 0.014) * s, (0.165 + i * 0.012) * s, 0.065 * s), at(m, "hips", 0.0, (0, 0, (0.08 - i * 0.065) * s)), steel if i % 2 == 0 else dark, "hips", lat=(-60, 40), lon=(-150, 150), thick=0.013, segs=22, rings=3)
    m.cyl(0.21 * s, 0.21 * s, 0.045 * s, at(m, "hips", 0.55), leather, "hips", segs=22, scale=(1, 0.78, 1))
    m.box((0.075 * s, 0.022, 0.06 * s), at(m, "hips", 0.55, (0, 0.165 * s, 0)), trim, "hips", bevel=0.008)
    for sd in (R, L):
        sh = V(J(m, "upper_arm" + S(sd), 0.0))
        for i in range(shoulder):
            m.shell(((0.15 - i * 0.014) * s, (0.155 - i * 0.012) * s, 0.105 * s), tuple(sh + V((sd * (0.035 + i * 0.014) * s, 0, (0.035 - i * 0.062) * s))), steel if i % 2 == 0 else dark, "upper_arm" + S(sd), lat=(-18, 85), thick=0.016, segs=18, rings=6)
        m.cyl(0.158 * s, 0.158 * s, 0.014, tuple(sh + V((sd * 0.035 * s, 0, 0.004))), trim, "upper_arm" + S(sd), segs=22)
        m.tube([J(m, "upper_arm" + S(sd), 0.35), J(m, "upper_arm" + S(sd), 0.92)], [0.075 * s, 0.066 * s], dark, sides=14, bone="upper_arm" + S(sd))
        el = V(J(m, "forearm" + S(sd), 0.0))
        m.ball(0.066 * s, tuple(el), steel, "forearm" + S(sd), scale=(1, 1.1, 0.95), segs=14, rings=8)
        m.tube([J(m, "forearm" + S(sd), 0.14), J(m, "forearm" + S(sd), 0.6), J(m, "forearm" + S(sd), 0.92)], [0.062 * s, 0.06 * s, 0.072 * s], steel, sides=14, bone="forearm" + S(sd))
        m.box((0.085 * s, 0.1 * s, 0.09 * s), at(m, "hand" + S(sd), 0.3), dark, "hand" + S(sd), bevel=0.014)
        fingers(m, sd, dark, length=0.09 * s, r=0.0145 * s, curl=62)
        m.tube([J(m, "thigh" + S(sd), 0.1), J(m, "thigh" + S(sd), 0.92)], [0.112 * s, 0.086 * s], steel, sides=16, bone="thigh" + S(sd))
        kn = V(J(m, "shin" + S(sd), 0.0))
        m.ball(0.076 * s, tuple(kn + V((0, 0.03 * s, 0))), trim, "shin" + S(sd), scale=(1, 0.9, 1.1), segs=14, rings=8)
        m.tube([J(m, "shin" + S(sd), 0.1), J(m, "shin" + S(sd), 0.42), J(m, "shin" + S(sd), 0.94)], [0.074 * s, 0.084 * s, 0.06 * s], steel, sides=16, bone="shin" + S(sd))
        for i in range(4):
            m.shell((0.066 * s, (0.08 - i * 0.007) * s, 0.055 * s), at(m, "foot" + S(sd), 0.0, (0, (0.04 + i * 0.045) * s, (-0.03 - i * 0.008) * s)), steel if i % 2 == 0 else dark, "foot" + S(sd), lat=(0, 90), lon=(-90, 90), thick=0.008, segs=10, rings=3)
        m.box((0.12 * s, 0.31 * s, 0.045 * s), at(m, "foot" + S(sd), 0.0, (0, 0.09 * s, -0.068 * s)), leather, "foot" + S(sd), bevel=0.01)


def build_oathbound_captain():
    K.reset()
    m = K.Model("OathboundCaptain", 71)
    humanoid_rig(m, 2.3, stoop=0.02, sw=0.22)
    steel = K.mat("en_plate_pale", "#cfc8b8", 0.34, 0.8)
    dark = K.mat("en_plate", "#6a6c70", 0.42, 0.9)
    gold = K.mat("en_gold", "#b8893a", 0.28, 0.95)
    mail = K.mat("en_mail", "#3a3a3c", 0.55, 0.8)
    leather = K.mat("en_leather", "#2e221a", 0.85)
    blue = K.mat("en_cloth_order", "#24345a", 0.95)
    void = K.mat("en_void", "#040404", 1.0)
    glow = K.mat("en_glow_oath", "#ffe0a0", 0.4, 0.0, "#ffd070", 6.0)
    humanoid_body(m, mail, r=1.25, limb=1.3, subd=1)
    plate(m, steel, dark, gold, leather, 1.24, 4)
    # A gold sun raised on the breast, half its rays snapped off.
    import math
    c = V(at(m, "chest", 0.42, (0, 0.205, 0.0)))
    m.cyl(0.06, 0.06, 0.02, tuple(c), gold, "chest", rot=(90, 0, 0), segs=20, bevel=0.005)
    for i in range(12):
        if i in (2, 3, 7, 8):
            continue
        a = math.radians(i * 30)
        m.box((0.014, 0.012, 0.075 if i % 2 else 0.05), tuple(c + V((math.sin(a) * 0.1, -0.006, math.cos(a) * 0.1))), gold, "chest", rot=(0, math.degrees(a), 0), bevel=0.003)
    # Surcoat skirts and a long torn cape in Order blue.
    m.cloth(at(m, "hips", 0.4, (0, 0.21, 0)), 0.32, 0.42, 0.98, blue, None, bend=0.05, folds=3, fold_amp=0.022, ragged=0.24, flare=0.06, seed=3)
    m.cloth(at(m, "hips", 0.4, (0, -0.19, 0)), 0.36, 0.52, 0.98, blue, None, bend=0.05, folds=3, fold_amp=0.022, ragged=0.3, facing=180, flare=0.08, seed=4)
    m.cloth(at(m, "chest", 0.95, (0, -0.15, 0)), 0.52, 0.95, 1.85, blue, None, bend=0.1, folds=5, fold_amp=0.045, ragged=0.35, facing=180, flare=0.24, seed=9, allowed=("chest", "spine", "hips"))
    m.shell((0.24, 0.18, 0.12), at(m, "chest", 0.98), dark, "chest", lat=(-10, 60), thick=0.016, segs=22, rings=5)
    # Winged helm: closed visor, a tall crest comb, two swept wings, light behind the sights.
    hc = V(J(m, "head", 0.3))
    m.ball(0.145, tuple(hc + V((0, -0.005, 0.03))), steel, "head", scale=(1, 1.1, 1.16), segs=22, rings=14)
    m.shell((0.142, 0.15, 0.18), tuple(hc + V((0, 0.018, -0.02))), steel, "head", lat=(-78, 28), lon=(-75, 75), thick=0.014, segs=18, rings=9)
    m.tube([tuple(hc + V((0, 0.17, -0.12))), tuple(hc + V((0, 0.185, 0.03))), tuple(hc + V((0, 0.12, 0.17)))], [0.01, 0.018, 0.012], gold, sides=6, bone="head")
    for sd in (R, L):
        m.box((0.07, 0.014, 0.014), tuple(hc + V((sd * 0.052, 0.158, 0.02))), void, "head", rot=(0, sd * 10, -sd * 18), bevel=0.0)
        m.box((0.05, 0.006, 0.006), tuple(hc + V((sd * 0.052, 0.166, 0.02))), glow, "head", rot=(0, sd * 10, -sd * 18), bevel=0.0)
        for i in range(4):
            b = hc + V((sd * 0.14, -0.01 - i * 0.03, 0.05 - i * 0.012))
            m.blade(0.3 - i * 0.05, 0.03, 0.006, tuple(b), gold if i == 0 else steel, "head", rot=(16 + i * 16, sd * 16, 0), fuller=False, tip=0.6)
    outline = [(-0.17, 0.0), (0.14, 0.03), (0.1, 0.16), (0.0, 0.2), (-0.13, 0.15), (-0.2, 0.06)]
    m.profile(outline, 0.018, tuple(hc + V((0, -0.01, 0.16))), gold, "head", rot=(0, 0, 90), bevel=0.004)
    # Two-handed sword.
    hr = V(J(m, "hand.R", 0.55)) + V((0, 0.02, 0))
    m.blade(1.5, 0.046, 0.011, tuple(hr + V((0, 0.14, 0.05))), steel, "hand.R", rot=(-84, 0, 0), fuller=True, tip=0.12)
    m.box((0.34, 0.035, 0.035), tuple(hr + V((0, 0.12, 0.02))), gold, "hand.R", bevel=0.01)
    m.cyl(0.019, 0.019, 0.36, tuple(hr + V((0, -0.08, 0))), leather, "hand.R", rot=(90, 0, 0), segs=10)
    m.ball(0.036, tuple(hr + V((0, -0.27, 0))), gold, "hand.R", segs=12, rings=8)
    g = {"upper_arm.R": (28, 0, ab(R, 6)), "forearm.R": (62, 0, 0), "hand.R": (12, 0, 0), "upper_arm.L": (44, 0, ab(L, -14)), "forearm.L": (58, 0, 0), "chest": (4, 10, 0), "spine": (2, 0, 0),
         "thigh.R": (-10, 0, 0), "thigh.L": (14, 0, 0), "shin.R": (-10, 0, 0), "shin.L": (-16, 0, 0), "root": {"loc": (0, 0, -0.03)}}
    arms = {k: v for k, v in g.items() if "arm" in k or k in ("chest", "hand.R")}
    up = {"upper_arm.R": (150, 0, ab(R, 6)), "forearm.R": (75, 0, 0), "upper_arm.L": (140, 0, ab(L, -8)), "forearm.L": (80, 0, 0), "chest": (-14, -10, 0), "spine": (-4, 0, 0)}
    idle = {1: g, 24: mix(g, {"chest": (6, 11, 0), "head": (2, -6, 0)}), 49: g}
    walk = walk_keys(34, 20, 34, 0, 0.022, 4, arms=False, extra=arms)
    run = walk_keys(20, 36, 64, 0, 0.045, 13, arms=False, extra=arms)
    # Attack1 58 f: strikes at 40% (f23), 39 (68%), 59... timed 0.62 / 1.05 / 1.6 s of the first
    n = 60
    a1 = {1: g, 15: mix(g, {"upper_arm.R": (95, -20, ab(R, 52)), "forearm.R": (62, 0, 0), "upper_arm.L": (90, 0, ab(L, -44)), "forearm.L": (50, 0, 0), "chest": (-2, -44, 0), "spine": (0, -12, 0), "root": {"loc": (0, -0.05, -0.04)}}),
          24: mix(g, {"upper_arm.R": (62, 20, ab(R, -12)), "forearm.R": (8, 0, 0), "upper_arm.L": (58, 0, ab(L, 0)), "forearm.L": (20, 0, 0), "chest": (14, 36, 0), "spine": (6, 12, 0), "thigh.R": (30, 0, 0), "shin.R": (-26, 0, 0), "root": {"loc": (0, 0.2, -0.08)}}),
          32: mix(g, {"upper_arm.R": (92, 0, ab(R, -38)), "forearm.R": (50, 0, 0), "upper_arm.L": (70, 0, ab(L, 30)), "forearm.L": (60, 0, 0), "chest": (4, 50, 0), "spine": (0, 12, 0), "root": {"loc": (0, 0.2, -0.05)}}),
          41: mix(g, {"upper_arm.R": (70, -20, ab(R, 34)), "forearm.R": (6, 0, 0), "upper_arm.L": (70, 0, ab(L, -34)), "forearm.L": (12, 0, 0), "chest": (12, -34, 0), "spine": (4, -10, 0), "thigh.L": (32, 0, 0), "shin.L": (-26, 0, 0), "root": {"loc": (0, 0.4, -0.08)}}),
          52: mix(g, up, {"root": {"loc": (0, 0.4, 0.02)}}),
          62: mix(g, {"upper_arm.R": (42, 0, ab(R, -4)), "forearm.R": (6, 0, 0), "upper_arm.L": (42, 0, ab(L, -4)), "forearm.L": (8, 0, 0), "chest": (34, 0, 0), "spine": (12, 0, 0), "thigh.R": (42, 0, 0), "shin.R": (-44, 0, 0), "root": {"loc": (0, 0.6, -0.18)}}), 60 + 16: g}
    a2 = {1: g, 12: mix(g, {"upper_arm.R": (-36, 0, ab(R, 14)), "forearm.R": (112, 0, 0), "upper_arm.L": (30, 0, ab(L, -30)), "forearm.L": (70, 0, 0), "chest": (-6, -34, 0), "thigh.L": (26, 0, 0), "root": {"loc": (0, -0.1, -0.08)}}),
          18: mix(g, {"upper_arm.R": (88, 0, ab(R, -5)), "forearm.R": (2, 0, 0), "hand.R": (-8, 0, 0), "upper_arm.L": (70, 0, ab(L, 10)), "chest": (20, 22, 0), "spine": (10, 0, 0), "thigh.L": (48, 0, 0), "shin.L": (-34, 0, 0), "thigh.R": (-30, 0, 0), "root": {"loc": (0, 0.4, -0.16)}}),
          30: mix(g, {"upper_arm.R": (82, 0, 0), "forearm.R": (8, 0, 0), "chest": (16, 16, 0), "thigh.L": (44, 0, 0), "shin.L": (-34, 0, 0), "root": {"loc": (0, 0.36, -0.14)}}), 44: g}
    leap = {1: g, 10: mix(g, {"thigh.R": (60, 0, 0), "thigh.L": (60, 0, 0), "shin.R": (-90, 0, 0), "shin.L": (-90, 0, 0), "chest": (24, 0, 0), "root": {"loc": (0, 0, -0.34)}}),
            15: mix(g, up, {"thigh.R": (50, 0, 0), "thigh.L": (20, 0, 0), "shin.R": (-80, 0, 0), "shin.L": (-60, 0, 0), "root": {"loc": (0, 0, 0.1)}}),
            20: mix(g, {"upper_arm.R": (36, 0, ab(R, -4)), "forearm.R": (4, 0, 0), "upper_arm.L": (36, 0, ab(L, -4)), "forearm.L": (6, 0, 0), "chest": (42, 0, 0), "spine": (16, 0, 0), "thigh.R": (72, 0, 0), "shin.R": (-86, 0, 0), "thigh.L": (-10, 0, 0), "shin.L": (-60, 0, 0), "root": {"loc": (0, 0.1, -0.42)}}),
            34: mix(g, {"chest": (36, 0, 0), "thigh.R": (66, 0, 0), "shin.R": (-80, 0, 0), "shin.L": (-56, 0, 0), "upper_arm.R": (30, 0, 0), "upper_arm.L": (30, 0, 0), "root": {"loc": (0, 0.1, -0.38)}}), 50: g}
    sp = {1: mix(g, {"chest": (6, 28, 0)}), 6: mix(g, {"upper_arm.R": (90, 0, ab(R, -40)), "forearm.R": (60, 0, 0), "chest": (0, 48, 0)}),
          10: mix(g, {"upper_arm.R": (72, -20, ab(R, 40)), "forearm.R": (4, 0, 0), "upper_arm.L": (50, 0, ab(L, 20)), "chest": (12, -40, 0), "thigh.R": (32, 0, 0), "shin.R": (-26, 0, 0), "root": {"loc": (0, 0.25, -0.07)}}), 25: g}
    blk = mix(g, {"upper_arm.R": (70, 0, ab(R, -18)), "forearm.R": (92, 0, 0), "hand.R": (30, 0, 0), "upper_arm.L": (72, 0, ab(L, -10)), "forearm.L": (78, 0, 0), "chest": (6, 6, 0), "thigh.L": (22, 0, 0), "shin.L": (-24, 0, 0), "root": {"loc": (0, 0, -0.07)}})
    cast = {1: mix(g, {"upper_arm.R": (165, 0, ab(R, 8)), "forearm.R": (10, 0, 0), "upper_arm.L": (20, 0, ab(L, 30)), "chest": (-12, 0, 0), "head": (-16, 0, 0)})}
    cast[13] = mix(cast[1], {"chest": (-15, 5, 0)})
    cast[25] = dict(cast[1])
    hurt = {1: g, 4: mix(g, {"chest": (-16, 12, 0), "head": (-14, 0, 0), "root": {"loc": (0, -0.07, 0)}}), 14: g}
    st = mix(g, {"chest": (26, 0, 0), "spine": (14, 0, 0), "head": (22, 0, 0), "upper_arm.R": (30, 0, ab(R, 6)), "forearm.R": (20, 0, 0), "upper_arm.L": (30, 0, ab(L, 0)), "forearm.L": (30, 0, 0), "thigh.R": (80, 0, 0), "shin.R": (-85, 0, 0), "thigh.L": (0, 0, 0), "shin.L": (-90, 0, 0), "root": {"loc": (0, 0, -0.52)}})
    death = {1: g, 14: dict(st), 24: mix(st, {"head": (-10, 0, 0), "chest": (10, 0, 0)}),
             44: {"thigh.R": (85, 0, 0), "thigh.L": (85, 0, 0), "shin.R": (-100, 0, 0), "shin.L": (-100, 0, 0), "chest": (66, 0, 0), "spine": (26, 0, 0), "head": (30, 0, 0), "upper_arm.R": (60, 0, ab(R, 30)), "upper_arm.L": (60, 0, ab(L, 30)), "root": {"loc": (0, 0.15, -0.84)}}}
    clips = [("Idle", 48, idle, True), ("Walk", 34, walk, True), ("Run", 20, run, True), ("Attack1", n, {(f if f < 76 else 60 + 16): p for f, p in a1.items()}, False), ("Attack2", 44, a2, False), ("Leap", 50, leap, False),
             ("Special", 25, sp, False), ("Block", 24, {1: blk, 25: blk}, True), ("Cast", 24, cast, True), ("Hurt", 14, hurt, False),
             ("Stagger", 40, {1: st, 20: mix(st, {"chest": (30, 4, 0), "head": (28, 0, 0)}), 41: st}, True), ("Death", 44, death, False)]
    return m.build(os.path.join(OUT, "oathbound_captain.glb"), clips)


# ================================================================================================
def build_gate_breaker():
    import math
    K.reset()
    m = K.Model("GateBreaker", 81)
    humanoid_rig(m, 3.35, stoop=0.3, sw=0.33, arm=1.22, leg=0.82, neck=0.7)
    k = 3.35 / 1.85
    skin = K.mat("en_brute_skin", "#6d6258", 0.75)
    iron = K.mat("en_plate_rust", "#6a5646", 0.62, 0.7)
    dark = K.mat("en_plate_dark", "#3c3d40", 0.5, 0.85)
    wood = K.mat("en_wood_dark", "#2a1e14", 0.7)
    rope = K.mat("en_rope", "#8a7450", 0.95)
    hide = K.mat("en_hide", "#4a3c30", 0.85)
    cloth = K.mat("en_cloth_burgundy", "#4e1a1e", 0.95)
    bone = K.mat("en_bone", "#d2c8b0", 0.55)
    void = K.mat("en_void", "#040404", 1.0)
    glow = K.mat("en_glow_ember", "#ff9a4a", 0.4, 0.0, "#ff8a3a", 6.0)
    m._claw = bone
    humanoid_body(m, skin, r=2.35, limb=2.75, subd=2, displace=("CLOUDS", 0.45, 0.05))
    # Belly and trapezius mass, so it reads as weight and not as a tall man.
    m.ball(0.5, at(m, "spine", 0.4, (0, 0.12, 0)), skin, "spine", scale=(1.02, 0.92, 0.95), segs=26, rings=18)
    m.ball(0.44, at(m, "chest", 0.75, (0, -0.05, 0.02)), skin, "chest", scale=(1.35, 0.85, 0.75), segs=26, rings=16)
    # Belly plate: three iron straps riveted over a hide apron.
    for i in range(3):
        m.shell((0.56 - i * 0.02, 0.54, 0.1), at(m, "spine", 0.4, (0, 0.13, 0.22 - i * 0.2)), iron if i % 2 == 0 else dark, "spine", lat=(-55, 55), lon=(-72, 72), thick=0.035, segs=22, rings=4)
        for j in range(7):
            a = math.radians(-60 + j * 20)
            m.ball(0.024, at(m, "spine", 0.4, (math.sin(a) * (0.565 - i * 0.02), 0.13 + math.cos(a) * 0.545, 0.22 - i * 0.2)), dark, "spine", segs=8, rings=5)
    m.shell((0.66, 0.44, 0.42), at(m, "chest", 0.55, (0, 0.02, 0)), iron, "chest", lat=(-30, 58), lon=(-70, 70), thick=0.04, segs=24, rings=8)
    m.box((0.09, 0.05, 0.46), at(m, "chest", 0.55, (0, 0.45, 0.05)), dark, "chest", rot=(-14, 0, 0), bevel=0.014)
    # Ember-lit cracks at the breastbone: where the Order's binding was hammered in.
    for x, r0 in ((-0.07, 14), (0.05, -20), (0.0, 4)):
        m.box((0.016, 0.02, 0.2), at(m, "chest", 0.35, (x, 0.485, -0.02)), glow, "chest", rot=(-14, r0, 0), bevel=0.0)
    m.cyl(0.52, 0.55, 0.14, at(m, "hips", 0.2, (0, 0.03, 0)), hide, "hips", segs=26, scale=(1, 0.86, 1))
    m.cyl(0.545, 0.545, 0.035, at(m, "hips", 0.35, (0, 0.03, 0)), rope, "hips", segs=26, scale=(1, 0.86, 1))
    m.cyl(0.555, 0.555, 0.035, at(m, "hips", 0.12, (0, 0.03, 0)), rope, "hips", segs=26, scale=(1, 0.86, 1))
    for f, w0, w1, ln, c, sd2 in ((0, 0.5, 0.62, 0.95, cloth, 3), (180, 0.62, 0.8, 0.9, hide, 4), (90, 0.45, 0.55, 0.62, hide, 5), (-90, 0.45, 0.55, 0.62, hide, 6)):
        off = {0: (0, 0.47, 0), 180: (0, -0.42, 0), 90: (-0.5, 0.03, 0), -90: (0.5, 0.03, 0)}[f]
        m.cloth(at(m, "hips", 0.1, off), w0, w1, ln, c, None, bend=0.08, folds=3, fold_amp=0.04, ragged=0.4, facing=f, flare=0.08, seed=sd2, thick=0.018)
    for sd in (R, L):
        fingers(m, sd, skin, length=0.3, r=0.05, curl=50, spread=3.6)
        # Forearms wrapped in the chain that held it; manacles still on.
        for i in range(7):
            f = 0.2 + i * 0.1
            m.cyl(0.155 - i * 0.004, 0.155 - i * 0.004, 0.035, at(m, "forearm" + S(sd), f), dark if i % 2 else iron, "forearm" + S(sd), rot=(8 * (-1) ** i, 10 * (-1) ** i, 0), segs=16)
        m.cyl(0.175, 0.185, 0.13, at(m, "forearm" + S(sd), 0.93), iron, "forearm" + S(sd), segs=18, bevel=0.014)
        p = V(at(m, "forearm" + S(sd), 0.93, (sd * 0.17, -0.02, 0)))
        for i in range(5):
            m.cyl(0.04, 0.04, 0.022, tuple(p + V((sd * 0.012 * i, -0.01 * i, -0.075 * i))), dark, "forearm" + S(sd), rot=(0, 90 if i % 2 else 0, 90 if i % 2 else 0), segs=10, scale=(1, 1.5, 1))
        m.tube([at(m, "shin" + S(sd), 0.15), at(m, "shin" + S(sd), 0.55), at(m, "shin" + S(sd), 0.95)], [0.2, 0.22, 0.175], hide, sides=16, bone="shin" + S(sd))
        for i in range(4):
            m.cyl(0.226 - abs(i - 1.5) * 0.012, 0.226 - abs(i - 1.5) * 0.012, 0.03, at(m, "shin" + S(sd), 0.25 + i * 0.2), rope, "shin" + S(sd), rot=(6 * (-1) ** i, 0, 0), segs=16)
        m.box((0.34, 0.6, 0.17), at(m, "foot" + S(sd), 0.0, (0, 0.13, -0.075)), hide, "foot" + S(sd), bevel=0.05, smooth=True)
        m.shell((0.18, 0.26, 0.17), at(m, "foot" + S(sd), 0.0, (0, 0.2, -0.08)), iron, "foot" + S(sd), lat=(5, 88), lon=(-100, 100), thick=0.024, segs=14, rings=5)
        kn = V(J(m, "shin" + S(sd), 0.0))
        m.shell((0.2, 0.17, 0.19), tuple(kn + V((0, 0.08, 0.02))), iron, "shin" + S(sd), lat=(-60, 75), lon=(-85, 85), thick=0.028, segs=16, rings=7)
    # Left shoulder: a torn corner of the portcullis, worn like a pauldron.
    sh = V(J(m, "upper_arm.L", 0.0)) + V((-0.14, 0.0, 0.16))
    for i in range(5):
        m.box((0.065, 0.075, 0.98 - abs(i - 2) * 0.13), tuple(sh + V((-0.1, -0.32 + i * 0.16, 0.02 + (i % 2) * 0.05))), dark, "upper_arm.L", rot=(0, -26, 0), bevel=0.014)
        tip = sh + V((-0.1, -0.32 + i * 0.16, 0.02 + (i % 2) * 0.05)) + V((0.215, 0, 0.44)) * (1.0 - abs(i - 2) * 0.12)
        m.cyl(0.05, 0.002, 0.16, tuple(tip), dark, "upper_arm.L", rot=(0, 26, 0), segs=4)
    for zz in (-0.24, 0.06, 0.32):
        m.box((0.05, 0.92, 0.075), tuple(sh + V((-0.13 + zz * 0.45, 0, zz))), iron, "upper_arm.L", rot=(0, -26, 0), bevel=0.012)
    m.shell((0.34, 0.36, 0.3), tuple(V(J(m, "upper_arm.L", 0.0)) + V((-0.06, 0, 0.02))), iron, "upper_arm.L", lat=(-15, 85), thick=0.035, segs=20, rings=7)
    m.shell((0.3, 0.32, 0.26), tuple(V(J(m, "upper_arm.R", 0.0)) + V((0.06, 0, 0.0))), hide, "upper_arm.R", lat=(-20, 85), thick=0.035, segs=18, rings=6)
    # Ropes across the chest, and the two gate posts it still drags on its back.
    m.tube([at(m, "chest", 0.98, (-0.36, 0.12, 0.05)), at(m, "chest", 0.5, (-0.02, 0.5, 0.0)), at(m, "spine", 0.2, (0.42, 0.34, 0.0))], [0.035, 0.035, 0.035], rope, sides=8, bone="chest")
    for x, r0 in ((-0.2, 9), (0.17, -6)):
        m.cyl(0.085, 0.1, 1.55, at(m, "chest", 0.45, (x, -0.52, 0.12)), wood, "chest", rot=(-8, r0, 0), segs=9)
        m.cyl(0.108, 0.108, 0.07, at(m, "chest", 0.45, (x + r0 * 0.008, -0.55, 0.55)), iron, "chest", rot=(-8, r0, 0), segs=12)
    # Head: small, sunk between the shoulders, behind a grille cut from the gate.
    hc = V(J(m, "head", 0.25)) + V((0, 0.12, 0.0))
    m.ball(0.2, tuple(hc), skin, "head", scale=(0.95, 1.05, 1.1), segs=20, rings=14)
    m.shell((0.235, 0.255, 0.25), tuple(hc + V((0, -0.01, 0.03))), iron, "head", lat=(5, 90), thick=0.026, segs=22, rings=7)
    m.shell((0.225, 0.24, 0.23), tuple(hc), void, "head", lat=(-45, 20), lon=(-60, 60), thick=0.006, segs=14, rings=6)
    for i in range(5):
        a = math.radians(-46 + i * 23)
        m.box((0.032, 0.034, 0.34), tuple(hc + V((math.sin(a) * 0.245, math.cos(a) * 0.262, -0.07))), dark, "head", rot=(0, 0, -math.degrees(a)), bevel=0.008)
    for zz in (0.06, -0.2):
        m.shell((0.255, 0.275, 0.05), tuple(hc + V((0, 0, zz))), iron, "head", lat=(-40, 40), lon=(-66, 66), thick=0.03, segs=16, rings=3)
    for sd in (R, L):
        m.ball(0.024, tuple(hc + V((sd * 0.075, 0.215, 0.015))), glow, "head", segs=8, rings=6)
    # The cleaver: the gate's own hinge plate, ground to an edge on one side.
    hr = V(J(m, "hand.R", 0.55)) + V((0, 0.03, 0))
    m.cyl(0.045, 0.045, 0.85, tuple(hr + V((0, 0.05, 0))), wood, "hand.R", rot=(-90, 0, 0), segs=10)
    m.cyl(0.055, 0.055, 0.32, tuple(hr + V((0, -0.05, 0))), rope, "hand.R", rot=(-90, 0, 0), segs=12)
    slab = [(-0.12, 0.42), (0.16, 0.42), (0.34, 0.62), (0.36, 1.2), (0.3, 1.95), (0.12, 2.12), (0.0, 1.98), (-0.13, 2.06), (-0.15, 1.3), (-0.1, 1.24), (-0.15, 1.12)]
    m.profile([(x, z) for x, z in slab], 0.055, tuple(hr), iron, "hand.R", rot=(-90, 90, 0), bevel=0.016)
    edge = [(0.2, 0.6), (0.4, 0.68), (0.43, 1.2), (0.36, 1.9), (0.26, 1.9)]
    m.profile(edge, 0.02, tuple(hr), K.mat("en_plate", "#6a6c70", 0.42, 0.9), "hand.R", rot=(-90, 90, 0), bevel=0.006)
    for z in (0.62, 1.0, 1.4, 1.8):
        for sx in (-0.035, 0.035):
            m.ball(0.03, tuple(hr + V((sx, z, 0.0))), dark, "hand.R", scale=(0.6, 1, 1), segs=8, rings=5)

    # ---------------------------------------------------------------- clips (24 fps)
    g = {"upper_arm.R": (14, 0, ab(R, 20)), "forearm.R": (42, 0, 0), "hand.R": (-14, 0, 0), "upper_arm.L": (18, 0, ab(L, 24)), "forearm.L": (38, 0, 0), "chest": (6, 6, 0), "spine": (4, 0, 0), "head": (-10, -4, 0),
         "thigh.R": (-6, 0, ab(R, 10)), "thigh.L": (16, 0, ab(L, 10)), "shin.R": (-14, 0, 0), "shin.L": (-22, 0, 0), "root": {"loc": (0, 0, -0.06)}}
    arms = {q: v for q, v in g.items() if "arm" in q or q in ("chest", "head", "hand.R")}
    up = {"upper_arm.R": (160, 0, ab(R, 20)), "forearm.R": (70, 0, 0), "hand.R": (0, 0, 0), "upper_arm.L": (95, 0, ab(L, 40)), "forearm.L": (40, 0, 0), "chest": (-18, -16, 0), "spine": (-10, -6, 0), "head": (6, 6, 0)}
    dn = {"upper_arm.R": (44, 0, ab(R, -6)), "forearm.R": (4, 0, 0), "hand.R": (6, 0, 0), "upper_arm.L": (-20, 0, ab(L, 44)), "forearm.L": (30, 0, 0), "chest": (36, 14, 0), "spine": (22, 6, 0), "head": (-20, 0, 0),
          "thigh.L": (52, 0, ab(L, 12)), "shin.L": (-56, 0, 0), "thigh.R": (-16, 0, ab(R, 12)), "shin.R": (-26, 0, 0), "root": {"loc": (0, 0.35, -0.34)}}
    rt = {"upper_arm.R": (62, -20, ab(R, 74)), "forearm.R": (40, 0, 0), "hand.R": (0, 0, 0), "upper_arm.L": (60, 0, ab(L, -10)), "forearm.L": (50, 0, 0), "chest": (4, -52, 0), "spine": (4, -20, 0), "head": (-6, 40, 0), "thigh.R": (-18, 0, ab(R, 12)), "shin.R": (-30, 0, 0), "root": {"loc": (0, -0.1, -0.14)}}
    lf = {"upper_arm.R": (74, 20, ab(R, -34)), "forearm.R": (14, 0, 0), "hand.R": (0, 0, 0), "upper_arm.L": (0, 0, ab(L, 60)), "forearm.L": (30, 0, 0), "chest": (20, 50, 0), "spine": (12, 20, 0), "head": (-14, -36, 0), "thigh.R": (34, 0, ab(R, 10)), "shin.R": (-34, 0, 0), "thigh.L": (-14, 0, ab(L, 12)), "root": {"loc": (0, 0.35, -0.18)}}
    G = lambda *d: mix(g, *d)
    idle = {1: g, 28: G({"chest": (10, 7, 0), "spine": (7, 0, 0), "upper_arm.L": (22, 0, ab(L, 27)), "head": (-12, 6, 0), "root": {"loc": (0, 0, -0.09)}}), 57: g}
    walk = walk_keys(40, 24, 34, 0, 0.05, 7, arms=False, extra=arms)
    charge = walk_keys(20, 42, 64, 0, 0.09, 30, arms=False, extra={"upper_arm.L": (88, 0, ab(L, -16)), "forearm.L": (92, 0, 0), "upper_arm.R": (-34, 0, ab(R, 30)), "forearm.R": (24, 0, 0), "chest": (22, 26, 0), "head": (-34, -20, 0)})
    sweep = {1: g, 14: G(rt), 21: G(rt, {"chest": (2, -60, 0)}), 27: G(lf), 34: G(lf, {"chest": (14, 58, 0), "root": {"loc": (0, 0.35, -0.12)}}), 54: g}              # strike 23-27
    combo = {1: g, 12: G(rt), 17: G(rt), 23: G(lf), 30: G(lf, {"upper_arm.R": (98, 20, ab(R, -52)), "chest": (6, 62, 0)}), 36: G(lf, {"upper_arm.R": (98, 20, ab(R, -52)), "chest": (6, 64, 0)}),
             42: G(rt, {"forearm.R": (6, 0, 0), "chest": (14, -46, 0), "root": {"loc": (0, 0.7, -0.16)}}), 56: G(up, {"root": {"loc": (0, 0.7, 0.05)}}), 62: G(up, {"root": {"loc": (0, 0.7, 0.08)}}),
             67: G(dn, {"root": {"loc": (0, 1.0, -0.36)}}), 80: G(dn, {"root": {"loc": (0, 1.0, -0.34)}}), 96: g}                                                             # 19-23, 38-42, 64-67
    slam = {1: g, 18: G(up), 28: G(up, {"chest": (-24, -20, 0), "root": {"loc": (0, -0.05, 0.1)}}), 33: G(dn), 50: G(dn, {"chest": (32, 12, 0)}), 66: g}                       # 30-33
    stomp = {1: g, 14: G({"thigh.R": (88, 0, ab(R, 14)), "shin.R": (-80, 0, 0), "chest": (-10, 0, 0), "spine": (-8, 0, 0), "upper_arm.L": (50, 0, ab(L, 60)), "root": {"loc": (0, -0.05, 0.06)}}),
             19: G({"thigh.R": (88, 0, ab(R, 14)), "shin.R": (-80, 0, 0), "chest": (-12, 0, 0), "spine": (-8, 0, 0), "upper_arm.L": (54, 0, ab(L, 64)), "root": {"loc": (0, -0.05, 0.1)}}),
             23: G({"thigh.R": (34, 0, ab(R, 14)), "shin.R": (-40, 0, 0), "thigh.L": (-6, 0, ab(L, 10)), "chest": (22, 0, 0), "spine": (12, 0, 0), "root": {"loc": (0, 0.1, -0.26)}}), 44: g}                     # 23
    throw = {1: g, 14: G({"chest": (52, 10, 0), "spine": (30, 0, 0), "head": (-30, 0, 0), "upper_arm.L": (52, 0, ab(L, 10)), "forearm.L": (6, 0, 0), "thigh.R": (50, 0, ab(R, 10)), "shin.R": (-66, 0, 0), "thigh.L": (56, 0, ab(L, 14)), "shin.L": (-70, 0, 0), "root": {"loc": (0, 0, -0.42)}}),
             28: G({"upper_arm.L": (168, 0, ab(L, 18)), "forearm.L": (46, 0, 0), "chest": (-20, 26, 0), "spine": (-10, 8, 0), "root": {"loc": (0, -0.1, 0.04)}}),
             35: G({"upper_arm.L": (80, 0, ab(L, -6)), "forearm.L": (4, 0, 0), "chest": (28, -30, 0), "spine": (14, -10, 0), "thigh.L": (40, 0, ab(L, 8)), "shin.L": (-36, 0, 0), "root": {"loc": (0, 0.3, -0.16)}}), 56: g}                # 33
    grab = {1: g, 16: G({"upper_arm.L": (40, 0, ab(L, 74)), "forearm.L": (20, 0, 0), "chest": (0, 44, 0), "spine": (0, 14, 0), "head": (-8, -34, 0), "root": {"loc": (0, -0.12, -0.12)}}),
            22: G({"upper_arm.L": (44, 0, ab(L, 78)), "forearm.L": (16, 0, 0), "chest": (0, 48, 0), "spine": (0, 16, 0), "head": (-8, -36, 0), "root": {"loc": (0, -0.14, -0.14)}}),
            28: G({"upper_arm.L": (72, 0, ab(L, -16)), "forearm.L": (10, 0, 0), "chest": (30, -34, 0), "spine": (16, -12, 0), "thigh.L": (46, 0, ab(L, 8)), "shin.L": (-44, 0, 0), "root": {"loc": (0, 0.45, -0.24)}}),
            36: G({"upper_arm.L": (80, 0, ab(L, -30)), "forearm.L": (80, 0, 0), "chest": (10, -20, 0), "root": {"loc": (0, 0.3, -0.12)}}), 56: g}                                                               # 25-28
    roar = {1: g, 12: G({"chest": (30, 0, 0), "spine": (18, 0, 0), "root": {"loc": (0, 0, -0.2)}}), 20: G({"chest": (-28, 0, 0), "spine": (-14, 0, 0), "head": (-26, 0, 0), "upper_arm.R": (60, 0, ab(R, 84)), "upper_arm.L": (60, 0, ab(L, 84)), "forearm.R": (24, 0, 0), "forearm.L": (24, 0, 0)}),
            38: G({"chest": (-30, 4, 0), "spine": (-14, 0, 0), "head": (-28, 8, 0), "upper_arm.R": (64, 0, ab(R, 88)), "upper_arm.L": (64, 0, ab(L, 88)), "forearm.R": (20, 0, 0), "forearm.L": (20, 0, 0)}), 54: g}
    hurt = {1: g, 4: G({"chest": (-14, 16, 0), "head": (-22, 14, 0), "root": {"loc": (0, -0.1, -0.06)}}), 16: g}
    st = G({"chest": (36, 4, 0), "spine": (24, 0, 0), "head": (20, 0, 0), "upper_arm.R": (40, 0, ab(R, 10)), "forearm.R": (6, 0, 0), "upper_arm.L": (46, 0, ab(L, 8)), "forearm.L": (10, 0, 0), "thigh.R": (92, 0, ab(R, 12)), "shin.R": (-88, 0, 0), "thigh.L": (-4, 0, ab(L, 10)), "shin.L": (-92, 0, 0), "root": {"loc": (0, 0, -0.62)}})
    death = {1: g, 14: G({"chest": (-22, 10, 0), "head": (-30, 0, 0), "upper_arm.R": (40, 0, ab(R, 70)), "upper_arm.L": (40, 0, ab(L, 70)), "root": {"loc": (0, -0.15, 0)}}), 34: dict(st), 44: dict(st),
             66: {"thigh.R": (86, 0, ab(R, 14)), "thigh.L": (86, 0, ab(L, 14)), "shin.R": (-104, 0, 0), "shin.L": (-104, 0, 0), "chest": (54, 0, 0), "spine": (34, 0, 0), "head": (20, 0, 20), "upper_arm.R": (80, 0, ab(R, 40)), "upper_arm.L": (90, 0, ab(L, 50)), "root": {"loc": (0, 0.2, -1.02)}}}
    clips = [("Idle", 56, idle, True), ("Walk", 40, walk, True), ("Charge", 20, charge, True), ("Sweep", 54, sweep, False), ("Combo", 96, combo, False), ("Slam", 66, slam, False), ("Stomp", 44, stomp, False),
             ("Throw", 56, throw, False), ("Grab", 56, grab, False), ("Roar", 54, roar, False), ("Hurt", 16, hurt, False), ("Stagger", 40, {1: st, 20: mix(st, {"chest": (41, 7, 0), "head": (24, 0, 4)}), 41: st}, True), ("Death", 66, death, False)]
    return m.build(os.path.join(OUT, "gate_breaker.glb"), clips)


BUILDERS = {"hollow_acolyte": build_hollow_acolyte, "oathbound_captain": build_oathbound_captain, "gate_breaker": build_gate_breaker}

if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    os.makedirs(OUT, exist_ok=True)
    for name in (argv or list(BUILDERS)):
        BUILDERS[name]()
    print("COMBAT_OVERHAUL_DONE")
