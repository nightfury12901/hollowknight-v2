"""Vareth characters and creatures (rigid-skinned rigs with NLA clips), reusing the Sanctuary
character helpers (MeshBuilder, humanoid_bones, make_armature, clip, export).

blender -b --factory-startup --python build_vareth_characters.py -- [out_dir]
Writes assets/characters/vareth/*.glb:
  humanoids: nera, hollis, aune, sefa, dov, ketter, wren, ama, tobin, root_husk, poacher
  quadrupeds: briar_stag, deer, monarch
Clips: Idle, Talk, Walk, Attack, Hurt, Death (+ Monarch: Sweep, Erupt, Climb, Stagger; Stag: Charge).
"""
import os, sys, math

HERE = os.path.dirname(os.path.abspath(__file__))
_src = open(os.path.join(HERE, "build_sanctuary_characters.py"), encoding="utf-8").read()
_src = _src[: _src.rindex("main()")]          # helpers only, not the Sanctuary build
exec(compile(_src, "build_sanctuary_characters.py", "exec"))


# ----------------------------------------------------------------------------------- humanoids --
def humanoid(name, out, h=1.0, stoop=0.0, cloak="#4a3a2c", under="#6a5a44", skin="#c09a7c", hair="#3a2a1c",
             hood=False, extra=None, enemy=False, glow=None):
    reset_scene()
    arm = make_armature(name, humanoid_bones(h, stoop))
    m_cloak = material(name + "_cloak", hexc(cloak), 0.95)
    m_under = material(name + "_under", hexc(under), 0.9)
    m_skin = material(name + "_skin", hexc(skin), 0.75)
    m_hair = material(name + "_hair", hexc(hair), 0.9)
    m_dark = material(name + "_dark", hexc("#2a2018"), 0.9)
    m_glow = material(name + "_glow", hexc(glow), 0.3, 0.0, hexc(glow), 6.0) if glow else None
    mb = MeshBuilder()
    s = h
    st = stoop
    for side, t, sh in ((1, "thigh.L", "shin.L"), (-1, "thigh.R", "shin.R")):
        mb.cone(0.11 * s, 0.1 * s, 0.46 * s, (side * 0.12 * s, 0.0, 0.72 * s), t, m_under, segs=6)
        mb.cone(0.1 * s, 0.08 * s, 0.44 * s, (side * 0.12 * s, 0.01, 0.27 * s), sh, m_dark, segs=6)
        mb.box((0.14 * s, 0.26 * s, 0.08 * s), (side * 0.12 * s, 0.05, 0.04 * s), sh, m_dark)
    mb.cone(0.24 * s, 0.3 * s, 0.34 * s, (0, st * 0.4, 1.25 * s), "spine", m_under, segs=8)
    mb.box((0.56 * s, 0.32 * s, 0.34 * s), (0, st + 0.01, 1.5 * s), "chest", m_under)
    # Cloak: a long tapered shell from the shoulders, open at the front.
    mb.cone(0.42 * s, 0.26 * s, 1.0 * s, (0, st - 0.04, 1.05 * s), "spine", m_cloak, segs=10)
    mb.box((0.62 * s, 0.36 * s, 0.14 * s), (0, st, 1.64 * s), "chest", m_cloak)
    for side, ua, fa, hd in ((1, "upper_arm.L", "forearm.L", "hand.L"), (-1, "upper_arm.R", "forearm.R", "hand.R")):
        mb.cone(0.08 * s, 0.075 * s, 0.32 * s, (side * 0.29 * s, st, 1.42 * s), ua, m_cloak, segs=6)
        mb.cone(0.07 * s, 0.06 * s, 0.3 * s, (side * 0.31 * s, st + 0.03, 1.12 * s), fa, m_under, segs=6)
        mb.ball(0.055 * s, (side * 0.32 * s, st + 0.05, 0.92 * s), hd, m_skin, segs=6, rings=4)
    mb.ball(0.14 * s, (0, st + 0.06, 1.82 * s), "head", m_skin, scale=(0.9, 1.0, 1.1), segs=8, rings=6)
    if hood:
        mb.cone(0.2 * s, 0.07 * s, 0.38 * s, (0, st + 0.02, 1.9 * s), "head", m_cloak, segs=8)
    else:
        mb.ball(0.15 * s, (0, st + 0.02, 1.88 * s), "head", m_hair, scale=(0.95, 1.0, 0.7), segs=8, rings=5)
    if glow:
        for side in (1, -1):
            mb.ball(0.025 * s, (side * 0.05 * s, st + 0.18 * s, 1.84 * s), "head", m_glow, segs=5, rings=3)
    if extra:
        extra(mb, s, st, locals())
    body = mb.build(name.capitalize(), arm)
    _clips(arm, enemy)
    export(os.path.join(out, name + ".glb"), [arm, body])


def _clips(arm, enemy):
    clip(arm, "Idle", 48, {
        1: {"chest": (0, 0, 0), "head": (0, 0, 0)},
        24: {"chest": (2, 0, 1), "head": (-3, 5, 0)},
        48: {"chest": (0, 0, 0), "head": (0, 0, 0)},
    })
    clip(arm, "Talk", 40, {
        1: {"upper_arm.R": (0, 0, 0), "forearm.R": (0, 0, 0), "head": (0, 0, 0)},
        12: {"upper_arm.R": (-40, 0, -18), "forearm.R": (-60, 0, 0), "head": (-6, -6, 0)},
        26: {"upper_arm.R": (-28, 0, -28), "forearm.R": (-40, 15, 0), "head": (4, 5, 0)},
        40: {"upper_arm.R": (0, 0, 0), "forearm.R": (0, 0, 0), "head": (0, 0, 0)},
    })
    clip(arm, "Walk", 28, {
        1: {"thigh.L": (22, 0, 0), "shin.L": (-8, 0, 0), "thigh.R": (-22, 0, 0), "shin.R": (-26, 0, 0), "upper_arm.L": (-16, 0, 0), "upper_arm.R": (16, 0, 0)},
        14: {"thigh.L": (-22, 0, 0), "shin.L": (-26, 0, 0), "thigh.R": (22, 0, 0), "shin.R": (-8, 0, 0), "upper_arm.L": (16, 0, 0), "upper_arm.R": (-16, 0, 0)},
        28: {"thigh.L": (22, 0, 0), "shin.L": (-8, 0, 0), "thigh.R": (-22, 0, 0), "shin.R": (-26, 0, 0), "upper_arm.L": (-16, 0, 0), "upper_arm.R": (16, 0, 0)},
    })
    clip(arm, "Attack", 26, {
        1: {"upper_arm.R": (0, 0, 0), "forearm.R": (0, 0, 0), "chest": (0, 0, 0)},
        11: {"upper_arm.R": (-150, 0, -15), "forearm.R": (-35, 0, 0), "chest": (-14, 12, 0)},
        16: {"upper_arm.R": (-25, 0, 10), "forearm.R": (0, 0, 0), "chest": (22, -14, 0)},
        26: {"upper_arm.R": (0, 0, 0), "forearm.R": (0, 0, 0), "chest": (0, 0, 0)},
    }, loop=False)
    clip(arm, "Hurt", 14, {
        1: {"chest": (0, 0, 0), "head": (0, 0, 0)},
        4: {"chest": (-18, 0, -8), "head": (-14, 0, 0)},
        14: {"chest": (0, 0, 0), "head": (0, 0, 0)},
    }, loop=False)
    clip(arm, "Death", 36, {
        1: {"root": {"loc": (0, 0, 0)}, "thigh.L": (0, 0, 0), "thigh.R": (0, 0, 0), "shin.L": (0, 0, 0), "shin.R": (0, 0, 0), "chest": (0, 0, 0)},
        16: {"root": {"loc": (0, 0, -0.5)}, "thigh.L": (-80, 0, 0), "thigh.R": (-80, 0, 0), "shin.L": (90, 0, 0), "shin.R": (90, 0, 0), "chest": (25, 0, 0)},
        36: {"root": {"loc": (0, 0, -0.6)}, "thigh.L": (-80, 0, 0), "thigh.R": (-80, 0, 0), "shin.L": (90, 0, 0), "shin.R": (90, 0, 0), "chest": (55, 0, 0)},
    }, loop=False)


def _hook(mb, s, st, L):
    iron = material("hook_iron", hexc("#5a5a60"), 0.5, 0.8)
    mb.box((0.04, 0.04, 0.9 * s), (-0.33 * s, st + 0.06, 0.75 * s), "hand.R", L["m_dark"])
    mb.cone(0.05 * s, 0.0, 0.3 * s, (-0.33 * s, st + 0.2 * s, 1.22 * s), "hand.R", iron, segs=4, rot=(-60, 0, 0))


def _pack(mb, s, st, L):
    mb.box((0.4 * s, 0.24 * s, 0.5 * s), (0, st - 0.24 * s, 1.35 * s), "chest", L["m_dark"])
    mb.cone(0.08 * s, 0.08 * s, 0.5 * s, (0, st - 0.24 * s, 1.68 * s), "chest", L["m_under"], segs=6, rot=(0, 90, 0))


def _nera_extra(mb, s, st, L):
    _hook(mb, s, st, L)   # the pruning hook (canon)
    sash = material("nera_sash", hexc("#6a8a4a"), 0.9)
    mb.box((0.58 * s, 0.34 * s, 0.06 * s), (0, st, 1.06 * s), "hips", sash)


def _hollis_extra(mb, s, st, L):
    apron = material("hollis_apron", hexc("#8a6a44"), 0.9)
    mb.box((0.48 * s, 0.05, 0.7 * s), (0, st + 0.2 * s, 1.1 * s), "spine", apron)
    mb.box((0.06, 0.06, 0.34 * s), (-0.33 * s, st + 0.06, 0.82 * s), "hand.R", L["m_dark"])
    mb.box((0.16 * s, 0.1 * s, 0.08 * s), (-0.33 * s, st + 0.06, 0.66 * s), "hand.R", L["m_dark"])


def _aune_extra(mb, s, st, L):
    jar = material("aune_resin", hexc("#d89a40"), 0.4, 0.0, hexc("#c07a20"), 1.0)
    mb.box((0.14 * s, 0.14 * s, 0.18 * s), (0.34 * s, st + 0.08, 0.84 * s), "hand.L", jar)
    mb.box((0.3 * s, 0.1 * s, 0.24 * s), (-0.34 * s, st, 1.0 * s), "hips", L["m_under"])


def _sefa_extra(mb, s, st, L):
    tip = material("sefa_tip", hexc("#8a9aa0"), 0.4, 0.8)
    mb.box((0.05, 0.05, 2.0 * s), (-0.33 * s, st + 0.08, 1.05 * s), "hand.R", L["m_dark"])
    mb.cone(0.05 * s, 0.0, 0.26 * s, (-0.33 * s, st + 0.08, 2.15 * s), "hand.R", tip, segs=4)
    shield = material("sefa_shield", hexc("#4f7a62"), 0.6, 0.5)
    mb.cone(0.26 * s, 0.26 * s, 0.05, (0.38 * s, st + 0.05, 1.2 * s), "forearm.L", shield, segs=10, rot=(0, 90, 0))


def _dov_extra(mb, s, st, L):
    _pack(mb, s, st, L)


def _ketter_extra(mb, s, st, L):
    mb.box((0.05, 0.05, 1.1 * s), (-0.34 * s, st + 0.1, 0.5 * s), "hand.R", L["m_dark"])   # walking stick
    beard = material("ketter_beard", hexc("#d8d2c4"), 0.9)
    mb.cone(0.12 * s, 0.03 * s, 0.24 * s, (0, st + 0.13, 1.7 * s), "head", beard, segs=6, rot=(180, 0, 0))


def _wren_extra(mb, s, st, L):
    mb.box((0.3 * s, 0.08 * s, 0.36 * s), (0.3 * s, st - 0.05, 1.05 * s), "hips", L["m_dark"])
    bandage = material("wren_band", hexc("#e8e0d0"), 0.9)
    mb.cone(0.11 * s, 0.11 * s, 0.14 * s, (-0.12 * s, 0.01, 0.34 * s), "shin.R", bandage, segs=6)


def _ama_extra(mb, s, st, L):
    _pack(mb, s, st, L)
    bandage = material("ama_band", hexc("#e8e0d0"), 0.9)
    mb.cone(0.07 * s, 0.07 * s, 0.12 * s, (0.32 * s, st + 0.04, 1.0 * s), "forearm.L", bandage, segs=6)


def _tobin_extra(mb, s, st, L):
    _hook(mb, s, st, L)
    _pack(mb, s, st, L)


def _husk_extra(mb, s, st, L):
    bark = material("husk_bark", hexc("#3a2c20"), 0.95)
    sap = material("husk_sap", hexc("#e8e0b0"), 0.3, 0.0, hexc("#f0e8a0"), 3.0)
    # Roots wound round the limbs and torso; a root arm club; pale-sap glyph cluster weak point.
    for bone, z in (("spine", 1.2), ("chest", 1.5), ("thigh.L", 0.7), ("thigh.R", 0.7), ("upper_arm.L", 1.4)):
        x = 0.0 if bone in ("spine", "chest") else (0.12 if bone.endswith("L") else -0.12) * s
        if bone == "upper_arm.L":
            x = 0.3 * s
        mb.ring(0.2 * s if bone in ("spine", "chest") else 0.12 * s, 0.035 * s, (x, st, z * s), bone, bark, rot=(0, 0, 0), segs=10)
    mb.cone(0.12 * s, 0.2 * s, 0.7 * s, (-0.33 * s, st + 0.05, 0.75 * s), "hand.R", bark, segs=6, rot=(180, 0, 0))
    for i in range(5):
        mb.ball(0.04 * s, (0.06 * s * (i - 2), st + 0.17 * s, 1.5 * s + 0.04 * (i % 2)), "chest", sap, segs=5, rings=3)
    for side in (1, -1):
        mb.cone(0.03 * s, 0.0, 0.3 * s, (side * 0.1 * s, st, 2.05 * s), "head", bark, segs=4, rot=(0, side * 25, 0))


def _poacher_extra(mb, s, st, L):
    _hook(mb, s, st, L)
    _pack(mb, s, st, L)
    scarf = material("poacher_scarf", hexc("#5a2a22"), 0.9)
    mb.box((0.32 * s, 0.26 * s, 0.14 * s), (0, st + 0.06, 1.7 * s), "head", scarf)


# ---------------------------------------------------------------------------------- quadrupeds --
def quad_bones(L, H, neck=0.5, head=0.4, tail=0.4):
    """Body along +Y (Blender forward), legs down. L body length, H shoulder height."""
    hb = L * 0.5
    return {
        "root": ((0, 0, 0), (0, 0.3, 0), None),
        "body": ((0, -hb, H), (0, 0.0, H), "root"),
        "chest": ((0, 0.0, H), (0, hb, H * 1.03), "body"),
        "neck": ((0, hb, H * 1.03), (0, hb + neck * 0.6, H + neck * 0.8), "chest"),
        "head": ((0, hb + neck * 0.6, H + neck * 0.8), (0, hb + neck * 0.6 + head, H + neck * 0.75), "neck"),
        "tail": ((0, -hb, H), (0, -hb - tail, H - tail * 0.4), "body"),
        "leg_fl": ((0.25 * H, hb * 0.8, H), (0.25 * H, hb * 0.82, H * 0.5), "chest"),
        "shin_fl": ((0.25 * H, hb * 0.82, H * 0.5), (0.25 * H, hb * 0.8, 0.02), "leg_fl"),
        "leg_fr": ((-0.25 * H, hb * 0.8, H), (-0.25 * H, hb * 0.82, H * 0.5), "chest"),
        "shin_fr": ((-0.25 * H, hb * 0.82, H * 0.5), (-0.25 * H, hb * 0.8, 0.02), "leg_fr"),
        "leg_bl": ((0.25 * H, -hb * 0.8, H), (0.25 * H, -hb * 0.86, H * 0.5), "body"),
        "shin_bl": ((0.25 * H, -hb * 0.86, H * 0.5), (0.25 * H, -hb * 0.8, 0.02), "leg_bl"),
        "leg_br": ((-0.25 * H, -hb * 0.8, H), (-0.25 * H, -hb * 0.86, H * 0.5), "body"),
        "shin_br": ((-0.25 * H, -hb * 0.86, H * 0.5), (-0.25 * H, -hb * 0.8, 0.02), "leg_br"),
    }


def _quad_clips(arm, extra_clips=None):
    clip(arm, "Idle", 60, {
        1: {"neck": (0, 0, 0), "head": (0, 0, 0), "body": (0, 0, 0)},
        30: {"neck": (-6, 0, 5), "head": (5, 0, -8), "body": (1.5, 0, 0)},
        60: {"neck": (0, 0, 0), "head": (0, 0, 0), "body": (0, 0, 0)},
    })
    clip(arm, "Walk", 30, {
        1: {"leg_fl": (25, 0, 0), "leg_br": (25, 0, 0), "leg_fr": (-25, 0, 0), "leg_bl": (-25, 0, 0), "shin_fl": (-15, 0, 0), "shin_fr": (-30, 0, 0)},
        15: {"leg_fl": (-25, 0, 0), "leg_br": (-25, 0, 0), "leg_fr": (25, 0, 0), "leg_bl": (25, 0, 0), "shin_fl": (-30, 0, 0), "shin_fr": (-15, 0, 0)},
        30: {"leg_fl": (25, 0, 0), "leg_br": (25, 0, 0), "leg_fr": (-25, 0, 0), "leg_bl": (-25, 0, 0), "shin_fl": (-15, 0, 0), "shin_fr": (-30, 0, 0)},
    })
    clip(arm, "Attack", 30, {
        1: {"neck": (0, 0, 0), "head": (0, 0, 0), "chest": (0, 0, 0), "leg_fl": (0, 0, 0), "leg_fr": (0, 0, 0)},
        12: {"neck": (30, 0, 0), "head": (20, 0, 0), "chest": (-12, 0, 0), "leg_fl": (-35, 0, 0), "leg_fr": (-35, 0, 0)},
        17: {"neck": (-25, 0, 0), "head": (-30, 0, 0), "chest": (10, 0, 0), "leg_fl": (20, 0, 0), "leg_fr": (20, 0, 0)},
        30: {"neck": (0, 0, 0), "head": (0, 0, 0), "chest": (0, 0, 0), "leg_fl": (0, 0, 0), "leg_fr": (0, 0, 0)},
    }, loop=False)
    clip(arm, "Hurt", 14, {
        1: {"body": (0, 0, 0), "neck": (0, 0, 0)},
        4: {"body": (0, 0, 8), "neck": (-15, 0, -10)},
        14: {"body": (0, 0, 0), "neck": (0, 0, 0)},
    }, loop=False)
    clip(arm, "Death", 40, {
        1: {"root": {"loc": (0, 0, 0)}, "body": (0, 0, 0), "leg_fl": (0, 0, 0), "leg_fr": (0, 0, 0), "leg_bl": (0, 0, 0), "leg_br": (0, 0, 0), "neck": (0, 0, 0)},
        20: {"root": {"loc": (0, 0, -0.3)}, "body": (0, 40, 0), "leg_fl": (0, 0, -60), "leg_fr": (0, 0, -30), "leg_bl": (0, 0, -60), "leg_br": (0, 0, -30), "neck": (30, 0, 20)},
        40: {"root": {"loc": (0, 0, -0.45)}, "body": (0, 80, 0), "leg_fl": (0, 0, -70), "leg_fr": (0, 0, -40), "leg_bl": (0, 0, -70), "leg_br": (0, 0, -40), "neck": (40, 0, 30)},
    }, loop=False)
    for name, (length, keys, loop) in (extra_clips or {}).items():
        clip(arm, name, length, keys, loop=loop)


def build_stag(out, name="briar_stag", deer=False):
    reset_scene()
    L, H = (1.6, 1.25) if not deer else (1.2, 0.95)
    arm = make_armature(name, quad_bones(L, H, neck=0.7, head=0.42, tail=0.25))
    hide = material(name + "_hide", hexc("#4a3a2a" if not deer else "#8a6a48"), 0.9)
    belly = material(name + "_belly", hexc("#2a2018" if not deer else "#c8b090"), 0.9)
    antler = material(name + "_antler", hexc("#d8ccaa" if not deer else "#b8a080"), 0.8)
    thorn = material(name + "_thorn", hexc("#2a1e14"), 0.95)
    eye = material(name + "_eye", hexc("#e8e0b0" if not deer else "#201810"), 0.3, 0.0, hexc("#f0e8a0") if not deer else None, 3.0 if not deer else 0.0)
    mb = MeshBuilder()
    hb = L * 0.5
    mb.cone(0.3 * H, 0.34 * H, L * 0.6, (0, -hb * 0.45, H * 1.0), "body", hide, segs=10, rot=(90, 0, 0))
    mb.cone(0.34 * H, 0.3 * H, L * 0.6, (0, hb * 0.45, H * 1.02), "chest", hide, segs=10, rot=(90, 0, 0))
    mb.box((0.4 * H, L * 0.8, 0.12 * H), (0, 0, H * 0.74), "body", belly)
    mb.cone(0.16 * H, 0.11 * H, 0.75, (0, hb + 0.2, H + 0.3), "neck", hide, segs=8, rot=(-40, 0, 0))
    mb.cone(0.12 * H, 0.06 * H, 0.42, (0, hb + 0.62, H + 0.55), "head", hide, segs=8, rot=(-100, 0, 0))
    for side in (1, -1):
        mb.ball(0.03, (side * 0.08 * H, hb + 0.55, H + 0.62), "head", eye, segs=5, rings=3)
    for leg, shin, x, y in (("leg_fl", "shin_fl", 0.25, hb * 0.8), ("leg_fr", "shin_fr", -0.25, hb * 0.8), ("leg_bl", "shin_bl", 0.25, -hb * 0.83), ("leg_br", "shin_br", -0.25, -hb * 0.83)):
        mb.cone(0.08 * H, 0.06 * H, H * 0.5, (x * H, y, H * 0.75), leg, hide, segs=6)
        mb.cone(0.05 * H, 0.04 * H, H * 0.5, (x * H, y, H * 0.26), shin, belly, segs=6)
    mb.cone(0.05, 0.0, 0.3, (0, -hb - 0.15, H - 0.1), "tail", hide, segs=5, rot=(120, 0, 0))
    # Antlers: branched, catch on trunks (the tell). The Briar Stag's are wound with thorny briar.
    for side in (1, -1):
        base = (side * 0.08 * H, hb + 0.5, H + 0.75)
        mb.cone(0.04, 0.02, 0.7 if not deer else 0.4, (base[0] + side * 0.15, base[1] - 0.05, base[2] + 0.3), "head", antler, segs=5, rot=(-10, side * 30, 0))
        for i in range(3 if not deer else 2):
            z = base[2] + 0.2 + i * 0.18
            mb.cone(0.025, 0.0, 0.3, (base[0] + side * (0.2 + i * 0.06), base[1] + 0.05, z + 0.12), "head", antler, segs=4, rot=(-35, side * 55, 0))
        if not deer:
            mb.ring(0.1, 0.02, (base[0] + side * 0.18, base[1] - 0.05, base[2] + 0.35), "head", thorn, rot=(0, side * 30, 0), segs=8)
    if not deer:
        for i in range(6):
            mb.cone(0.05, 0.0, 0.3, (0.0, -hb * 0.6 + i * 0.32, H * 1.32), "body" if i < 3 else "chest", thorn, segs=4, rot=(-20, 0, 0))
    body = mb.build(name.capitalize(), arm)
    extra = {} if deer else {
        "Charge": (20, {
            1: {"neck": (35, 0, 0), "head": (25, 0, 0), "leg_fl": (30, 0, 0), "leg_br": (30, 0, 0), "leg_fr": (-30, 0, 0), "leg_bl": (-30, 0, 0)},
            10: {"neck": (35, 0, 0), "head": (25, 0, 0), "leg_fl": (-30, 0, 0), "leg_br": (-30, 0, 0), "leg_fr": (30, 0, 0), "leg_bl": (30, 0, 0)},
            20: {"neck": (35, 0, 0), "head": (25, 0, 0), "leg_fl": (30, 0, 0), "leg_br": (30, 0, 0), "leg_fr": (-30, 0, 0), "leg_bl": (-30, 0, 0)},
        }, True),
        "Stuck": (40, {
            1: {"neck": (35, 0, 0), "head": (25, 0, 0), "body": (0, 0, 0)},
            10: {"neck": (40, 0, 12), "head": (30, 0, -10), "body": (0, 0, 6)},
            20: {"neck": (40, 0, -12), "head": (30, 0, 10), "body": (0, 0, -6)},
            30: {"neck": (40, 0, 12), "head": (30, 0, -10), "body": (0, 0, 6)},
            40: {"neck": (35, 0, 0), "head": (25, 0, 0), "body": (0, 0, 0)},
        }, True),
    }
    _quad_clips(arm, extra)
    export(os.path.join(out, name + ".glb"), [arm, body])


def build_monarch(out):
    """The Rootbound Monarch (BOSS_BIBLE): a low quadruped root-and-stone mass with a crown of seed
    pods; an old civic warden fused with the forest. Copper warden plates show through the bark;
    the sap core in its chest is the weak point (pale-sap glyph cluster)."""
    reset_scene()
    L, H = 4.6, 2.2
    arm = make_armature("Monarch", quad_bones(L, H, neck=1.0, head=0.9, tail=1.4))
    bark = material("mon_bark", hexc("#2e241a"), 0.95)
    stone = material("mon_stone", hexc("#4f5a52"), 0.85)
    copper = material("mon_copper", hexc("#4f8a72"), 0.5, 0.6)
    moss = material("mon_moss", hexc("#3a5a2a"), 0.95)
    pod = material("mon_pod", hexc("#b8a070"), 0.8, 0.0, hexc("#e8d090"), 0.6)
    sap = material("mon_sap", hexc("#f0e8c0"), 0.3, 0.0, hexc("#ffe8a0"), 8.0)
    eye = material("mon_eye", hexc("#c8f080"), 0.3, 0.0, hexc("#c8f080"), 6.0)
    mb = MeshBuilder()
    hb = L * 0.5
    # Mass: two great root-wrapped stone lumps, low and wide.
    mb.ball(1.3, (0, -hb * 0.4, H * 0.95), "body", stone, scale=(1.3, 1.6, 0.8), segs=10, rings=7)
    mb.ball(1.35, (0, hb * 0.4, H * 1.0), "chest", stone, scale=(1.35, 1.4, 0.85), segs=10, rings=7)
    for i in range(7):
        y = -hb * 0.8 + i * (L * 0.8 / 6.0)
        bone = "body" if y < 0 else "chest"
        mb.ring(1.2 + 0.2 * math.sin(i), 0.14, (0, y, H * 0.98), bone, bark, rot=(90, 0, 0), segs=14)
    for i, (x, y, z, b) in enumerate(((0.9, 0.6, 1.5, "chest"), (-1.0, 0.2, 1.4, "chest"), (0.8, -1.2, 1.3, "body"), (-0.7, -0.9, 1.5, "body"))):
        mb.box((0.9, 0.7, 0.08), (x, y, z * H * 0.62 + 0.3), b, copper, rot=(10 * i, -20 + i * 15, 0))
        mb.ball(0.4, (x * 0.6, y + 0.3, H * 1.4), b, moss, scale=(1.4, 1.0, 0.4), segs=6, rings=4)
    # The sap core: a bright glyph cluster on the chest, under parted roots.
    for i in range(7):
        a = math.tau * i / 7.0
        mb.ball(0.11, (math.cos(a) * 0.22, hb * 0.4 + 1.18, H * 0.85 + math.sin(a) * 0.22), "chest", sap, segs=6, rings=4)
    mb.ball(0.2, (0, hb * 0.4 + 1.2, H * 0.85), "chest", sap, segs=8, rings=5)
    # Head: a warden's copper helm swallowed by bark; eyes of green light.
    mb.cone(0.55, 0.35, 1.0, (0, hb + 0.9, H + 0.7), "neck", bark, segs=8, rot=(-50, 0, 0))
    mb.box((0.9, 1.0, 0.7), (0, hb + 1.65, H + 1.05), "head", stone)
    mb.box((0.95, 0.55, 0.3), (0, hb + 1.75, H + 1.42), "head", copper)
    for side in (1, -1):
        mb.ball(0.08, (side * 0.25, hb + 2.12, H + 1.1), "head", eye, segs=6, rings=4)
    # Legs: buttress-root columns.
    for leg, shin, x, y in (("leg_fl", "shin_fl", 0.25, hb * 0.8), ("leg_fr", "shin_fr", -0.25, hb * 0.8), ("leg_bl", "shin_bl", 0.25, -hb * 0.83), ("leg_br", "shin_br", -0.25, -hb * 0.83)):
        mb.cone(0.36, 0.3, H * 0.6, (x * H * 2.4, y, H * 0.72), leg, bark, segs=8)
        mb.cone(0.42, 0.28, H * 0.55, (x * H * 2.6, y, H * 0.27), shin, bark, segs=8)
        for k in range(3):
            mb.cone(0.12, 0.0, 0.7, (x * H * 2.6 + math.cos(k * 2.1) * 0.35, y + math.sin(k * 2.1) * 0.35, 0.15), shin, bark, segs=5, rot=(math.cos(k * 2.1) * 60, math.sin(k * 2.1) * 60, 0))
    mb.cone(0.4, 0.05, 1.6, (0, -hb - 0.6, H - 0.3), "tail", bark, segs=7, rot=(110, 0, 0))
    # The crown of seed pods along the back.
    for i in range(9):
        a = math.pi * (i / 8.0)
        x = math.cos(a) * 0.95
        y = -0.3 + math.sin(i * 1.3) * 0.6
        z = H * 1.55 + math.sin(a) * 0.55
        b = "chest" if i % 2 else "body"
        mb.cone(0.07, 0.05, 0.6, (x * 0.9, y, z - 0.2), b, bark, segs=5)
        mb.ball(0.24, (x, y, z + 0.15), b, pod, scale=(1.0, 1.0, 1.4), segs=7, rings=5)
    body = mb.build("Monarch", arm)
    extra = {
        "Sweep": (36, {
            1: {"neck": (0, 0, 0), "chest": (0, 0, 0), "leg_fr": (0, 0, 0), "head": (0, 0, 0)},
            14: {"neck": (0, 0, 45), "chest": (0, 0, 25), "leg_fr": (-50, 0, -40), "head": (0, 0, 20)},
            20: {"neck": (0, 0, -45), "chest": (0, 0, -30), "leg_fr": (20, 0, 50), "head": (0, 0, -25)},
            36: {"neck": (0, 0, 0), "chest": (0, 0, 0), "leg_fr": (0, 0, 0), "head": (0, 0, 0)},
        }, False),
        "Erupt": (44, {
            1: {"body": (0, 0, 0), "chest": (0, 0, 0), "neck": (0, 0, 0), "root": {"loc": (0, 0, 0)}},
            18: {"body": (-8, 0, 0), "chest": (-14, 0, 0), "neck": (-30, 0, 0), "root": {"loc": (0, 0, 0.6)}},
            24: {"body": (6, 0, 0), "chest": (10, 0, 0), "neck": (25, 0, 0), "root": {"loc": (0, 0, -0.2)}},
            44: {"body": (0, 0, 0), "chest": (0, 0, 0), "neck": (0, 0, 0), "root": {"loc": (0, 0, 0)}},
        }, False),
        "Climb": (40, {
            1: {"body": (-55, 0, 0), "leg_fl": (-60, 0, 0), "leg_fr": (-20, 0, 0), "leg_bl": (30, 0, 0), "leg_br": (60, 0, 0), "neck": (40, 0, 0)},
            20: {"body": (-55, 0, 0), "leg_fl": (-20, 0, 0), "leg_fr": (-60, 0, 0), "leg_bl": (60, 0, 0), "leg_br": (30, 0, 0), "neck": (40, 0, 10)},
            40: {"body": (-55, 0, 0), "leg_fl": (-60, 0, 0), "leg_fr": (-20, 0, 0), "leg_bl": (30, 0, 0), "leg_br": (60, 0, 0), "neck": (40, 0, 0)},
        }, True),
        "Stagger": (50, {
            1: {"root": {"loc": (0, 0, 0)}, "body": (0, 0, 0), "neck": (0, 0, 0), "leg_fl": (0, 0, 0), "leg_fr": (0, 0, 0)},
            15: {"root": {"loc": (0, 0, -0.5)}, "body": (0, 10, 0), "neck": (40, 0, 0), "leg_fl": (-40, 0, -20), "leg_fr": (-40, 0, 20)},
            40: {"root": {"loc": (0, 0, -0.55)}, "body": (0, 12, 0), "neck": (45, 0, 5), "leg_fl": (-40, 0, -20), "leg_fr": (-40, 0, 20)},
            50: {"root": {"loc": (0, 0, -0.5)}, "body": (0, 10, 0), "neck": (40, 0, 0), "leg_fl": (-40, 0, -20), "leg_fr": (-40, 0, 20)},
        }, True),
    }
    _quad_clips(arm, extra)
    export(os.path.join(out, "monarch.glb"), [arm, body])


def run():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    out = argv[0] if argv else os.path.join(HERE, "..", "..", "assets", "characters", "vareth")
    os.makedirs(out, exist_ok=True)
    humanoid("nera", out, 1.02, 0.0, cloak="#5a4a30", under="#4a5a3a", skin="#b88a6a", hair="#2a1e14", hood=True, extra=_nera_extra)
    humanoid("hollis", out, 1.06, 0.02, cloak="#5a4632", under="#7a6040", skin="#c8a080", hair="#6a5040", extra=_hollis_extra)
    humanoid("aune", out, 0.94, 0.06, cloak="#4a4a3a", under="#8a7a5a", skin="#c8a68a", hair="#d0c8b8", hood=True, extra=_aune_extra)
    humanoid("sefa", out, 1.04, 0.0, cloak="#3a4a3a", under="#5a5040", skin="#9a7058", hair="#1a1410", extra=_sefa_extra)
    humanoid("dov", out, 0.98, 0.04, cloak="#4a5a62", under="#6a6050", skin="#c09a7c", hair="#4a3a2a", extra=_dov_extra)
    humanoid("ketter", out, 0.95, 0.12, cloak="#4a3a2a", under="#5a5040", skin="#c8a68a", hair="#d8d2c4", extra=_ketter_extra)
    humanoid("wren", out, 0.96, 0.0, cloak="#4a5a3a", under="#5a4a32", skin="#c8a080", hair="#8a5a30", extra=_wren_extra)
    humanoid("ama", out, 0.92, 0.0, cloak="#6a5a30", under="#5a4a3a", skin="#b08060", hair="#2a1e14", hood=True, extra=_ama_extra)
    humanoid("tobin", out, 1.0, 0.08, cloak="#3a3a30", under="#4a4032", skin="#b08a6a", hair="#3a2a1a", hood=True, extra=_tobin_extra)
    humanoid("root_husk", out, 1.08, 0.14, cloak="#2a2218", under="#3a2c20", skin="#4a3a2a", hair="#2a1e14", hood=False, extra=_husk_extra, enemy=True, glow="#e8f0a0")
    humanoid("poacher", out, 1.0, 0.1, cloak="#3a3426", under="#4a3c2a", skin="#a07a5a", hair="#1a1410", hood=True, extra=_poacher_extra, enemy=True)
    build_stag(out, "briar_stag")
    build_stag(out, "deer", deer=True)
    build_monarch(out)
    print("VARETH_CHARACTERS_DONE", out)


run()
