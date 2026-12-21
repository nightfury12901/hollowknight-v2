"""Region pass 5: remaining substantial weaknesses found by the QC sweep.

  blender -b --factory-startup --python tools/blender/build_region_pass5.py -- [only,...]

Vareth:
  vr_aq_tier      a lower arcade tier inside each aqueduct bay: segmental arch springing above
                  head height, an entablature at mid-height and a gallery of three small arches
                  under the great arch's impost (bay frame: piers' inner faces at x = +-4.7)
  vr_castellum    the distribution basin under the junction tower's outlet: a round stone tank
                  with a copper rim, three outflow pipes and a carved Growth stele
  vr_smithy       Hearthward's open forge shed: posts, shingle roof, stone hearth with live coals,
                  hood and chimney, anvil on a stump, bellows, quench trough, tool rack
  vr_sawpit       a sawyers' trestle with a half-sawn log, the pit saw, plank stacks, shavings
Sanctuary:
  sr_hospice_end  gable-end dressing for the hospice (10 m end walls): corner buttresses, plinth,
                  a chimney breast through the gable, two lit lancet windows, string course
  sr_colossus     a fallen founder colossus: helmeted head on its side, a gauntlet still gripping
                  a broken greatsword driven into the slope, shoulder plates, all snowbound
"""
import importlib.util
import math
import os
import random
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
ONLY = ARGS[0].split(",") if ARGS else None
_saved = sys.argv
sys.argv = [a for a in sys.argv if a != "--"][:1]
_spec = importlib.util.spec_from_file_location("p4", os.path.join(HERE, "build_region_pass4.py"))
p4 = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(p4)
sys.argv = _saved

from mathutils import Vector  # noqa: E402

rv2, rs2, rv, v3, v2 = p4.rv2, p4.rs2, p4.rv, p4.v3, p4.v2
MB, reset, finish, stones = v3.MB, v3.reset, p4.finish, p4.stones
root, growth_mark, round_arch, spiral_carving = rv.root, rv.growth_mark, rv.round_arch, rv.spiral_carving
zprism, chain, blade_outline, candle = v3.zprism, v3.chain, v3.blade_outline, v3.candle
snow = rs2.snow


def vine(mb, m, x, y, z, L, rng):
    pts = [Vector((x, y, z))]
    for i in range(1, 6):
        t = i / 5
        pts.append(Vector((x + rng.uniform(-0.15, 0.15), y + rng.uniform(-0.05, 0.12) * t, z - L * t)))
    chain(mb, pts, 0.025, m["bark"], 4)
    for p in pts[1:]:
        mb.ball(0.16, (p.x, p.y, p.z), m["herb"], scale=(1.0, 0.7, 1.3), segs=6, rings=4)


def seg_arch(mb, mat, half, spring, crown, depth, band, n, rng):
    """Segmental arch of voussoirs from (+-half, spring) up to crown, in the XZ plane."""
    s = crown - spring
    R = (half * half + s * s) / (2 * s)
    cz = crown - R
    a0 = math.asin(half / R)
    for i in range(n):
        t0 = -a0 + 2 * a0 * i / n
        t1 = -a0 + 2 * a0 * (i + 1) / n
        tm = (t0 + t1) * 0.5
        L = 2 * (R + band * 0.5) * math.sin((t1 - t0) * 0.5) - 0.04
        x = math.sin(tm) * (R + band * 0.5)
        z = cz + math.cos(tm) * (R + band * 0.5)
        mb.box((L, depth, band + rng.uniform(-0.04, 0.08)), (x, 0, z), mat, rot=(0, math.degrees(tm), 0))
    return cz, R


# ================================================================================= VARETH ====
def aq_tier():
    reset()
    m = rv2.mats()
    mb = MB()
    rng = random.Random(5)
    D = 2.2
    # spandrel walls over the lower arch, up to the entablature
    cz, R = seg_arch(mb, m["civic"], 4.7, 3.0, 5.4, D, 0.55, 13, rng)
    for sx in (-1, 1):
        pts = [(sx * 4.75, 3.0), (sx * 4.75, 6.0)]
        xs = [sx * (4.7 - i * 0.6) for i in range(9)]
        outline = [(sx * 4.75, 6.0)] + [(x, cz + math.sqrt(max(0.0, (R + 0.55) ** 2 - x * x))) for x in xs] + [(xs[-1], 6.0)]
        if sx < 0:
            outline = list(reversed(outline))
        mb.prism([(x, z) for (x, z) in outline], D - 0.3, (0, D * 0.5 - 0.15, 0), m["civic"])
    # entablature (cornice and frieze course)
    mb.box((9.5, D + 0.25, 0.35), (0, 0, 6.0), m["slate"])
    mb.box((9.5, D, 0.55), (0, 0, 6.45), m["civic"])
    mb.box((9.6, D + 0.35, 0.22), (0, 0, 6.83), m["slate"])
    # gallery: three small round arches on colonnettes between the entablature and the impost
    for i in range(4):
        x = -4.45 + i * (8.9 / 3)
        mb.lathe([(0.28, 0.0), (0.22, 0.2), (0.2, 1.7), (0.3, 1.9)], (x, 0, 6.94), m["civic"], 10)
    for i in range(3):
        cx = -4.45 + (i + 0.5) * (8.9 / 3)
        for sy in (-1, 1):
            arc = MB()
            round_arch(arc, m, 1.2, 8.84, 0.4, 0.3, 0.0, m["civic"], 7, rng)
            ob = arc.build("ga")
            ob.location = (cx, sy * (D * 0.5 - 0.2), 0)
            extra.append(ob)
    mb.box((9.4, 0.3, 0.6), (0, 0, 9.3), m["civic"])
    growth_mark(mb, m, 0, D * 0.5 + 0.02, 6.45, 0.4, m["copper"], face=1)
    growth_mark(mb, m, 0, -D * 0.5 - 0.02, 6.45, 0.4, m["copper"], face=-1)
    root(mb, m, [(3.6, 1.4, 9.6), (3.4, 1.3, 7.4), (3.9, 1.25, 5.4), (4.3, 1.3, 3.4), (4.4, 1.5, 1.0)], 0.22, 0.06, 7)
    for q in range(5):
        vine(mb, m, rng.uniform(-4, 4), D * 0.5 + 0.05, 6.2, rng.uniform(1.5, 3.5), rng)
    return finish(mb, "vr_aq_tier", True, list(extra))


extra = []


def castellum():
    reset()
    m = rv2.mats()
    mb = MB()
    mb.lathe([(2.4, -0.4), (2.4, 0.9), (2.2, 1.0), (1.95, 1.0), (1.95, 0.15)], (0, 0, 0), m["civic"], 24)
    mb.torus(2.2, 0.09, (0, 0, 1.02), m["copper"], segs=32, sides=5)
    mb.lathe([(0.0, 0.0), (1.96, 0.0)], (0, 0, 0.6), m["slate"], 24)
    for i in range(3):
        a = math.radians(-50 + i * 50)
        x, y = math.cos(a) * 2.3, math.sin(a) * 2.3
        mb.limb((x, y, 0.5), (x * 1.5, y * 1.5, 0.15), 0.16, 0.16, m["copper"], 8)
        mb.box((0.6, 0.6, 0.7), (x * 1.08, y * 1.08, 0.4), m["civic"], rot=(0, 0, math.degrees(a)))
    mb.box((0.7, 0.4, 2.6), (-2.2, 0, 1.3), m["civic"])
    growth_mark(mb, m, -2.0, 0.0, 2.1, 0.4, m["copper"], face=1)
    root(mb, m, [(-3.6, -1.6, -0.3), (-2.6, -1.8, 0.6), (-1.6, -2.3, 0.95), (-0.2, -2.4, 0.9)], 0.18, 0.06, 6)
    return finish(mb, "vr_castellum", True)


def smithy():
    reset()
    m = rv2.mats()
    mb = MB()
    rng = random.Random(8)
    coal = v3.material("v_lamp", "#ffc070", 0.4)
    W, D = 6.0, 4.4
    for (x, y) in ((-W / 2, -D / 2), (W / 2, -D / 2), (-W / 2, D / 2), (W / 2, D / 2), (0, D / 2)):
        mb.box((0.6, 0.6, 0.4), (x, y, 0.2), m["slate"])
        mb.box((0.24, 0.24, 3.2), (x, y, 2.0), m["timber_dark"])
    for sy in (-1, 1):
        mb.box((W + 0.4, 0.22, 0.26), (0, sy * D / 2, 3.55), m["timber_dark"])
        for x in (-W / 2, W / 2):
            mb.limb((x, sy * D / 2, 2.6), (x * 0.7, sy * D / 2, 3.45), 0.08, 0.08, m["timber"], 5)
    for i in range(9):
        x = -W / 2 + i * W / 8
        mb.limb((x, -D / 2 - 0.4, 3.45), (x, 0.0, 4.9), 0.07, 0.07, m["timber"], 5)
        mb.limb((x, D / 2 + 0.4, 3.45), (x, 0.0, 4.9), 0.07, 0.07, m["timber"], 5)
    for sy in (-1, 1):
        a = math.degrees(math.atan2(1.45, D / 2 + 0.4))
        mb.box((W + 0.8, math.hypot(1.45, D / 2 + 0.4) + 0.1, 0.1), (0, sy * (D / 2 + 0.4) * 0.5, 4.2), m["shingle"], rot=(-sy * a, 0, 0))
    # forge: stone hearth against the back (+Y) with coals, hood and chimney through the roof
    zprism(mb, [(-1.4, 0.8), (1.4, 0.8), (1.4, 2.1), (-1.4, 2.1)], 0.0, 0.95, m["civic"])
    mb.box((2.2, 1.0, 0.12), (0, 1.45, 0.96), m["slate"])
    for q in range(14):
        mb.ball(0.12, (rng.uniform(-0.8, 0.8), rng.uniform(1.1, 1.8), 1.04), coal, scale=(1, 1, 0.5), segs=6, rings=4)
    mb.lathe([(1.4, 0.0), (0.5, 1.2)], (0, 1.45, 2.0), m["civic"], 4, rot=(0, 0, 45))
    mb.box((0.8, 0.8, 3.6), (0, 1.45, 4.6), m["civic"])
    mb.box((1.0, 1.0, 0.2), (0, 1.45, 6.4), m["slate"])
    # bellows, anvil on a stump, quench trough, tool rack
    mb.box((0.9, 0.5, 0.25), (1.9, 1.3, 1.0), m["timber"], rot=(0, -12, 0))
    mb.box((0.9, 0.5, 0.25), (1.9, 1.3, 1.25), m["cloth"], rot=(0, 10, 0))
    mb.lathe([(0.38, 0.0), (0.34, 0.75)], (0.2, -0.4, 0.0), m["bark"], 10)
    mb.box((0.75, 0.3, 0.3), (0.2, -0.4, 0.9), m["iron"])
    mb.lathe([(0.0, 0.0), (0.15, 0.0), (0.0, 0.42)], (0.77, -0.4, 0.95), m["iron"], 6, rot=(0, 90, 0))
    zprism(mb, [(-2.6, -1.5), (-1.4, -1.5), (-1.4, -0.9), (-2.6, -0.9)], 0.0, 0.7, m["timber_dark"])
    mb.box((1.1, 0.5, 0.05), (-2.0, -1.2, 0.66), m["slate"])
    mb.box((2.2, 0.1, 0.1), (-1.6, 2.0, 2.2), m["timber_dark"])
    for i in range(5):
        mb.limb((-2.5 + i * 0.4, 1.95, 2.2), (-2.5 + i * 0.4, 1.95, 1.4), 0.025, 0.02, m["iron"], 4)
    mb.box((0.5, 0.06, 0.4), (-2.5 + 2 * 0.4, 1.95, 1.3), m["iron"])
    for q in range(4):
        mb.box((rng.uniform(0.4, 0.9), 0.1, 0.08), (rng.uniform(1.4, 2.6), rng.uniform(-1.8, -1.0), 0.05 + q * 0.09), m["iron"], rot=(0, 0, rng.uniform(0, 90)))
    return finish(mb, "vr_smithy", True)


def sawpit():
    reset()
    m = rv2.mats()
    mb = MB()
    rng = random.Random(12)
    for x in (-1.6, 1.6):
        for y in (-0.6, 0.6):
            mb.limb((x, y * 1.6, 0.0), (x, 0.0, 1.4), 0.09, 0.09, m["timber_dark"], 5)
        mb.box((0.25, 0.4, 0.2), (x, 0, 1.45), m["timber_dark"])
    mb.limb((-3.2, 0, 1.75), (3.2, 0, 1.75), 0.32, 0.3, m["bark"], 10)
    mb.box((2.6, 0.05, 0.62), (1.2, 0, 1.7), m["timber"])
    mb.box((0.06, 0.06, 1.9), (0.3, 0, 1.6), m["iron"])
    mb.box((0.5, 0.1, 0.1), (0.3, 0, 2.6), m["timber"])
    for k_ in range(6):
        mb.box((3.2, 0.32, 0.06), (0.0, -2.4, 0.06 + k_ * 0.07), m["timber"], rot=(0, 0, rng.uniform(-3, 3)))
    for k_ in range(3):
        mb.box((3.2, 0.32, 0.06), (0.2, -2.8 + k_ * 0.35, 0.03), m["timber"])
    for q in range(16):
        mb.ball(0.08, (rng.uniform(-1.2, 1.5), rng.uniform(-0.6, 0.6), 0.0), m["timber"], scale=(1.5, 1, 0.4), segs=5, rings=3)
    mb.limb((-3.0, 1.6, 0.25), (2.4, 1.9, 0.25), 0.25, 0.22, m["bark"], 8)
    return finish(mb, "vr_sawpit", True)


# ============================================================================== SANCTUARY ====
def hospice_end():
    """For a 10 m end wall; origin at the wall's foot centre, +Y out of the wall."""
    reset()
    m = rs2.outdoor()
    mb = MB()
    rng = random.Random(4)
    glow = v3.material("sv_wax", "#ffc888", 0.5)
    mb.box((10.4, 0.6, 0.6), (0, 0.25, 0.3), m["lime_dark"])
    mb.box((10.2, 0.25, 0.18), (0, 0.18, 3.0), m["lime"])
    for sx in (-1, 1):
        mb.prism([(0.0, 0.0), (1.0, 0.0), (1.0, 2.2), (0.55, 3.8), (0.0, 4.6)], 0.9, (sx * 4.75, 0.0, 0.0), m["ashlar"], rot=(0, 0, 90))
        snow(mb, m, (0.9, 0.5, 0.07), (sx * 4.75, 0.85, 2.25))
    mb.box((1.5, 0.55, 8.6), (0, 0.27, 4.3), m["ashlar"])
    mb.box((1.7, 0.75, 0.3), (0, 0.27, 8.6), m["slate"])
    snow(mb, m, (1.6, 0.7, 0.07), (0, 0.27, 8.78))
    for sx in (-1, 1):
        x = sx * 2.6
        mb.prism(v3.arch_poly(x, 0.45, 2.6, 1.3, 1.4, 8), 0.18, (0, 0.06, 0), glow)
        cv, apex = v3.arch_curve(0.55, 2.6, 1.3, 10, cx=x)
        chain(mb, [Vector((xx, 0.15, z)) for (xx, z) in cv], 0.08, m["lime"], 5)
        mb.box((1.3, 0.35, 0.12), (x, 0.2, 1.36), m["lime"])
        for i in range(3):
            mb.box((0.95 + rng.uniform(-0.05, 0.05), 0.08, 0.06), (x, 0.11, 1.7 + i * 0.5), m["slate"])
    return finish(mb, "sr_hospice_end", False, bevel=0.02)


def colossus():
    """Fallen founder colossus. Origin on the ground; spread over about 14 x 8 m."""
    reset()
    m = rs2.outdoor()
    mb = MB()
    rng = random.Random(33)
    stone = m["lime"]
    dark = m["lime_dark"]
    # the helmeted head lying on its right side, face toward -Y, sunk a third into the snow
    head = MB()
    head.lathe([(0.0, -0.2), (1.9, 0.0), (2.0, 1.2), (1.8, 2.2), (1.2, 2.9), (0.0, 3.2)], (0, 0, 0), stone, 18)
    head.box((2.6, 0.5, 2.2), (0, -1.75, 1.2), dark)
    for sx in (-1, 1):
        head.box((0.9, 0.3, 0.16), (sx * 0.62, -2.02, 1.65), m["slate"])
    head.box((0.28, 0.4, 1.6), (0, -2.05, 1.1), stone)
    head.lathe([(0.25, 0.0), (0.15, 1.4), (0.0, 1.8)], (0, 0, 3.0), stone, 8)
    for i in range(6):
        head.box((0.18, 0.5, 2.2), (-1.0 + i * 0.4, -1.95, -0.1), stone, rot=(rng.uniform(-6, 6), 0, 0))
    hob = head.build("head")
    hob.rotation_euler = (math.radians(-8), math.radians(-78), math.radians(20))
    hob.location = (-3.5, 0.5, 1.4)
    # the gauntlet gripping the hilt of a greatsword snapped a third of the way down, blade driven
    # into the slope at a lean
    sword = MB()
    out = blade_outline(7.0, 0.55, 1.0, 0.5)
    sword.prism(out, 0.28, (0, 0, 0), m["slate"])
    sword.box((3.4, 0.5, 0.5), (0, 0, 7.2), dark)
    sword.lathe([(0.22, 0.0), (0.22, 2.0)], (0, 0, 7.4), stone, 8)
    sword.ball(0.45, (0, 0, 9.6), dark, segs=10, rings=6)
    sword.box((1.4, 1.3, 1.6), (0, 0, 8.3), stone)
    for i in range(4):
        sword.box((0.3, 1.32, 0.3), (-0.55 + i * 0.36, 0.0, 9.1), stone)
    sob = sword.build("sword")
    sob.rotation_euler = (math.radians(14), math.radians(-24), math.radians(40))
    sob.location = (3.6, 0.4, -3.6)
    # shoulder plates and a forearm block lying behind
    for (x, y, rz, s) in ((0.6, 2.6, 30, 1.0), (-1.2, 3.4, -20, 0.8)):
        mb.lathe([(1.6 * s, 0.0), (1.4 * s, 0.6 * s), (0.0, 1.0 * s)], (x, y, -0.1), stone, 12, rot=(70, 0, rz))
    mb.box((3.4, 1.5, 1.4), (1.6, 4.4, 0.4), dark, rot=(6, 4, 25))
    stones(mb, m, rng, 12, -6, 6, -3, 5, dark, 0.4, 0.9)
    for q in range(6):
        mb.ball(0.8, (rng.uniform(-6, 6), rng.uniform(-3, 5), -0.2), m["snow"], scale=(2.6, 1.8, 0.7), segs=10, rings=5)
    snow(mb, m, (2.2, 1.4, 0.07), (-3.4, 0.4, 3.0))
    return finish(mb, "sr_colossus", False, [hob, sob], bevel=0.03)


JOBS = {
    "vr_aq_tier": aq_tier,
    "vr_castellum": castellum,
    "vr_smithy": smithy,
    "vr_sawpit": sawpit,
    "sr_hospice_end": hospice_end,
    "sr_colossus": colossus,
}

if __name__ == "__main__":
    for k_, f in JOBS.items():
        if ONLY is None or k_ in ONLY:
            extra.clear()
            f()
    print("REGION_PASS5_DONE")
