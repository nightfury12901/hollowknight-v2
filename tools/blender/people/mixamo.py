"""Puts Mixamo moves (local files, never in the repo) on one of our skeletons and writes a moves-only GLB
that lent_moves.gd can lend from.
blender -b --python mixamo.py -- <target.glb> <out.glb> <human|giant|sentinel|breaker|duelist|hero|water|folk>
A clip is (file, first frame, last frame, travel): travel "hold" keeps the hips over the spot (falls, hits: the game
moves the body), "even" takes out only the steady drift (attacks), "loop" the same for walks."""
import bpy, sys, os
from mathutils import Matrix, Vector
I = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../../../megascans_inbox/mixamo"))
SS, GS, CR, ON = "packs/Sword and Shield Pack/sword and shield ", "packs/Great Sword Pack/great sword ", "packs/Creature Pack/", "single/"
HUMAN = {
    "MxFly": (ON + "sweep_fall", 26, 66, "hold"), "MxFlyFace": (ON + "flying_back_death", 2, 62, "hold"), "MxDrop": (ON + "stunned_fall", 4, 58, "hold"),
    "MxRise": (ON + "getting_up_1", 100, 174, "hold"), "MxRiseFace": (ON + "getting_up_2", 62, 176, "hold"), "MxTrip": ("packs/Great Sword Pack/two handed sword death (2)", 10, 66, "hold"), "MxKip": (ON + "kip_up", 8, 56, "hold"),
    "MxGut": (ON + "big_stomach_hit", 4, 40, "hold"), "MxReel": (ON + "big_uppercut_hit", 4, 66, "hold"),
    "MxBow": (SS + "impact (2)", 1, 29, "hold"), "MxBack": (SS + "impact (3)", 1, 21, "hold"), "MxLean": (GS + "impact (3)", 1, 34, "hold"),
    "MxDieBack": (SS + "death", 2, 68, "hold"), "MxDieKnees": (SS + "death (2)", 4, 112, "hold"),
    "MxDieFold": ("packs/Great Sword Pack/two handed sword death", 2, 70, "hold"), "MxDieFace": ("packs/Great Sword Pack/two handed sword death (2)", 2, 70, "hold"),
    "MxKick": (SS + "kick", 0, 36, "even"), "MxChop": (SS + "slash", 0, 45, "even"), "MxRising": (SS + "slash (3)", 0, 47, "even"), "MxChain": (SS + "slash (2)", 0, 106, "even"),
    "MxTurnKick": (SS + "slash (4)", 0, 69, "even"), "MxHighSpin": (GS + "high spin attack", 0, 56, "even"), "MxSlide": (GS + "slide attack", 0, 64, "even"),
    "MxGreatChain": (GS + "slash (2)", 0, 106, "even"), "MxGreatCut": (GS + "slash (3)", 0, 55, "even"), "MxGreatKick": (GS + "kick", 0, 45, "even"), "MxButt": (ON + "headbutt", 4, 54, "even"),
    "MxSwipe": (CR + "mutant swiping", 4, 70, "even"), "MxPunch": (CR + "mutant punch", 0, 33, "even"), "MxLeap": (CR + "mutant jump attack", 0, 100, "even"), "MxRoar": (CR + "mutant roaring", 10, 150, "hold")}
GIANT = {k: HUMAN[k] for k in ("MxSwipe", "MxPunch", "MxLeap", "MxRoar", "MxButt", "MxGut", "MxReel", "MxKick")}
GIANT.update({"MxDie": (CR + "mutant dying", 14, 100, "hold"), "MxWalk": (CR + "mutant walking", 0, 43, "loop"), "MxChoke": (ON + "choke_lift", 20, 150, "hold")})
## The Corrupted Sentinel: a great-sword fencer's whole school, for a body twice a man's height.
SENTINEL = {
    "Idle": (GS + "idle", 0, 60, "loop"), "Shift": (GS + "idle (5)", 0, 225, "loop"), "Guard": (GS + "blocking (2)", 0, 29, "loop"), "GuardIn": (GS + "blocking", 0, 15, "even"), "GuardOut": (GS + "blocking (3)", 0, 15, "even"), "GuardHit": (GS + "impact", 0, 26, "hold"),
    "Walk": (GS + "walk", 0, 41, "loop"), "Back": (GS + "walk (2)", 0, 39, "loop"), "Run": (GS + "run (2)", 0, 18, "loop"), "StrafeR": (GS + "strafe (2)", 0, 35, "loop"), "StrafeL": (GS + "strafe", 0, 33, "loop"),
    "TurnL": (GS + "turn", 0, 22, "hold"), "TurnR": (GS + "turn (2)", 0, 24, "hold"),
    "Cut": (GS + "slash", 0, 38, "even"), "Chain": (GS + "slash (2)", 0, 106, "even"), "Heavy": (GS + "slash (3)", 0, 55, "even"), "Step": (GS + "slash (4)", 0, 54, "even"), "Low": (GS + "slash (5)", 0, 43, "even"), "Poke": (GS + "attack", 0, 36, "even"),
    "Spin": (GS + "high spin attack", 0, 56, "even"), "Slide": (GS + "slide attack", 0, 64, "even"), "Leap": (GS + "jump attack", 0, 65, "even"), "Kick": (GS + "kick", 0, 45, "even"), "Kick2": (GS + "kick (2)", 0, 52, "even"),
    "HitA": (GS + "impact (2)", 0, 36, "hold"), "HitB": (GS + "impact (3)", 0, 38, "hold"), "HitLowA": (GS + "impact (4)", 0, 20, "hold"), "HitLowB": (GS + "impact (5)", 0, 29, "hold"), "KneelIn": (GS + "crouching", 0, 20, "even"), "KneelIdle": (GS + "crouching (3)", 0, 55, "loop"), "KneelOut": (GS + "crouching (2)", 0, 21, "even"),
    "Power": (GS + "power up", 0, 93, "hold"), "Cast": (GS + "casting", 0, 144, "hold"), "SpellCast": ("packs/Great Sword Pack/spell cast", 0, 34, "hold"), "Die": ("packs/Great Sword Pack/two handed sword death", 0, 72, "hold"), "DieFace": ("packs/Great Sword Pack/two handed sword death (2)", 0, 75, "hold"),
    "Reel": (ON + "big_uppercut_hit", 4, 66, "hold"), "Gut": (ON + "big_stomach_hit", 4, 40, "hold"), "Choke": (ON + "choke_lift", 20, 150, "hold")}
## The Gate-Breaker: no school at all, only weight.
BREAKER = {
    "MxIdle": (CR + "mutant breathing idle", 0, 121, "loop"), "MxLook": (CR + "mutant idle", 0, 389, "loop"), "MxWalk": (CR + "mutant walking", 0, 43, "loop"), "MxRun": (CR + "mutant run", 0, 26, "loop"), "MxTurnL": (CR + "mutant left turn 45", 0, 40, "hold"), "MxTurnR": (CR + "mutant right turn 45", 0, 57, "hold"), "MxTurnR90": (CR + "mutant right turn 90", 0, 72, "hold"),
    "MxPunch": (CR + "mutant punch", 0, 33, "even"), "MxSwipe": (CR + "mutant swiping", 0, 72, "even"), "MxLeap": (CR + "mutant jump attack", 0, 111, "even"), "MxRoar": (CR + "mutant roaring", 0, 161, "hold"), "MxFlex": (CR + "mutant flexing muscles", 0, 132, "hold"), "MxDying": (CR + "mutant dying", 0, 104, "hold"),
    "MxGut": (ON + "big_stomach_hit", 4, 40, "hold"), "MxReel": (ON + "big_uppercut_hit", 4, 66, "hold"), "MxButt": (ON + "headbutt", 4, 54, "even"), "MxChoke": (ON + "choke_lift", 20, 150, "hold"), "MxKick": (SS + "kick", 0, 36, "even"), "MxFall": (ON + "stunned_fall", 4, 58, "hold"), "MxGetUp": (ON + "getting_up_1", 100, 174, "hold")}
## The duellists of the Archive (the Oath-Broken, and Ilyra's footwork and spells): sword-and-shield school.
DUELIST = {
    "DxIdle": (SS + "idle", 0, -1, "loop"), "DxGuard": (SS + "block idle", 0, -1, "loop"), "DxGuardIn": (SS + "block", 0, -1, "hold"),
    "DxWalk": (SS + "walk", 0, -1, "loop"), "DxBack": (SS + "walk (2)", 0, -1, "loop"), "DxRun": (SS + "run", 0, -1, "loop"),
    "DxS1": (SS + "strafe", 0, -1, "loop"), "DxS2": (SS + "strafe (2)", 0, -1, "loop"), "DxS3": (SS + "strafe (3)", 0, -1, "loop"), "DxS4": (SS + "strafe (4)", 0, -1, "loop"),
    "DxCut": (SS + "slash", 0, -1, "even"), "DxRise": (SS + "slash (3)", 0, -1, "even"), "DxChain": (SS + "slash (2)", 0, -1, "even"), "DxTurnKick": (SS + "slash (4)", 0, -1, "even"),
    "DxStep": (SS + "attack (2)", 0, -1, "even"), "DxLong": (SS + "attack (3)", 0, -1, "even"), "DxJab": (SS + "attack (4)", 0, -1, "even"), "DxLeap": (SS + "attack", 0, -1, "even"), "DxKick": (SS + "kick", 0, 36, "even"),
    "DxHitA": (SS + "impact", 0, -1, "hold"), "DxHitB": (SS + "impact (2)", 0, -1, "hold"), "DxHitC": (SS + "impact (3)", 0, -1, "hold"),
    "DxCast": (SS + "casting", 0, -1, "hold"), "DxCast2": (SS + "casting (2)", 0, -1, "hold"), "DxCast3": (GS + "casting", 0, -1, "hold"), "DxThrow": ("packs/Great Sword Pack/spell cast", 0, -1, "hold"), "DxPower": (SS + "power up", 0, -1, "hold"),
    "DxGut": (ON + "big_stomach_hit", 4, 40, "hold"), "DxReel": (ON + "big_uppercut_hit", 4, 66, "hold"), "DxWard": (GS + "blocking (2)", 0, 29, "loop"), "DxWardHit": (GS + "impact", 0, 26, "hold"), "DxDie": (SS + "death (2)", 0, -1, "hold"), "DxDieBack": (SS + "death", 0, -1, "hold")}
## Kael against the dragon: up its neck by hand, its jaws held open, and the blade driven down with both hands.
HERO = {
    "KxClimb": (ON + "climbing_up_wall", 0, -1, "climb"), "KxRope": (ON + "climbing_a_rope", 0, -1, "climb"), "KxCling": (ON + "hanging_idle", 0, -1, "climb"),
    "KxMount": (ON + "braced_hang_to_crouch", 0, -1, "hold"), "KxLeapOff": (ON + "jump_from_wall", 0, -1, "hold"),
    "KxBraceIn": (ON + "overhead_squat_start", 0, -1, "hold"), "KxBrace": (ON + "overhead_squat", 0, -1, "loop"),
    "KxStab": (ON + "stab_reverse_grip", 0, -1, "even"), "KxPlunge": (ON + "two_hand_overhead", 0, -1, "even")}
## Kael in the water, and with somebody in his arms.
WATER = {
    "KxSwim": (ON + "swimming", 0, -1, "loop"), "KxTread": (ON + "treading_water", 0, -1, "loop"),
    "KxCarry": (ON + "carrying", 0, -1, "loop"), "KxCarryWalk": (ON + "carrying_walk", 0, -1, "loop")}
## Kael's feet and what a blow does to him: sidesteps, turning on the spot, giving ground, being struck.
STEPS = {
    "KxSideA": (SS + "strafe", 0, -1, "loop"), "KxSideB": (SS + "strafe (2)", 0, -1, "loop"), "KxSideC": (SS + "strafe (3)", 0, -1, "loop"), "KxSideD": (SS + "strafe (4)", 0, -1, "loop"),
    "KxBackWalk": (SS + "walk (2)", 0, -1, "loop"), "KxTurnL": (GS + "turn", 0, 22, "hold"), "KxTurnR": (GS + "turn (2)", 0, 24, "hold"), "KxAbout": (SS + "180 turn", 0, -1, "hold"), "KxAbout2": (GS + "180 turn", 0, -1, "hold"),
    "KxHitA": (SS + "impact", 0, -1, "hold"), "KxHitB": (SS + "impact (2)", 0, -1, "hold"), "KxHitC": (SS + "impact (3)", 0, -1, "hold"), "KxHitD": (GS + "impact (4)", 0, 20, "hold"), "KxHitE": (GS + "impact (5)", 0, 29, "hold"), "KxHitF": (GS + "impact (3)", 0, 38, "hold"),
    "KxWardHit": (GS + "impact", 0, 26, "hold"), "KxGut": (ON + "big_stomach_hit", 4, 40, "hold"), "KxDie": (SS + "death (2)", 0, -1, "hold"), "KxDieBack": (SS + "death", 0, -1, "hold"), "KxSheath": (SS[:-len("sword and shield ")] + "sheath sword 1", 0, -1, "hold"), "KxDraw": ("packs/Great Sword Pack/draw a great sword 1", 0, -1, "hold")}
## Townsfolk and the sea's guests, and the trident (a staff or a bayonet in the source: both hands on a long shaft).
ZP = "packs/Scary Zombie Pack/"
FOLK = {
    "FxRumba": (ON + "rumba", 0, -1, "loop"), "FxSalsa": (ON + "salsa_side", 0, -1, "loop"), "FxTerror": (ON + "terrified", 0, 300, "loop"), "FxCry": (ON + "crying", 0, -1, "loop"),
    "FxKneel": (ON + "kneeling_idle", 0, -1, "loop"),
    "FxStab": (ON + "bayonet_stab", 0, 54, "even"), "FxSlash": (ON + "slash_advance", 0, 50, "even"), "FxSmash": (ON + "staff_smash", 0, 60, "even"), "FxThrust": (ON + "upward_thrust", 0, 50, "even"),
    "FxGrope": (ZP + "zombie idle", 0, -1, "loop"), "FxShamble": (ZP + "zombie walk", 0, -1, "loop"), "FxClaw": (ZP + "zombie attack", 0, -1, "even"), "FxBite": (ZP + "zombie neck bite", 0, -1, "even"), "FxHang": (ZP + "zombie biting", 0, -1, "hold")}
tgt, out, kind = sys.argv[sys.argv.index("--") + 1:][:3]; human = kind in ("human", "duelist", "hero", "water", "folk", "steps"); M = {}
if human:
    M = {"pelvis": "Hips", "spine_01": "Spine", "spine_02": "Spine1", "spine_03": "Spine2", "neck_01": "Neck", "head": "Head"}
    CH = {"pelvis": "spine_01", "spine_01": "spine_02", "spine_02": "spine_03", "spine_03": "neck_01", "neck_01": "head"}
    for q, Q in (("l", "Left"), ("r", "Right")):
        M.update({f"clavicle_{q}": Q + "Shoulder", f"upperarm_{q}": Q + "Arm", f"lowerarm_{q}": Q + "ForeArm", f"hand_{q}": Q + "Hand", f"thigh_{q}": Q + "UpLeg", f"calf_{q}": Q + "Leg", f"foot_{q}": Q + "Foot", f"ball_{q}": Q + "ToeBase"})
        CH.update({f"clavicle_{q}": f"upperarm_{q}", f"upperarm_{q}": f"lowerarm_{q}", f"lowerarm_{q}": f"hand_{q}", f"hand_{q}": f"middle_01_{q}", f"thigh_{q}": f"calf_{q}", f"calf_{q}": f"foot_{q}", f"foot_{q}": f"ball_{q}"})
        for f in ("index", "middle", "ring", "pinky"): M.update({f"{f}_0{i}_{q}": f"{Q}Hand{f.capitalize()}{i}" for i in (1, 2, 3)})     # read for the palm only: grips stay as the model has them
    HIP, FOOT, TOE, TRUNK = "pelvis", "foot_l", "ball_l", ("pelvis", "spine_01", "spine_02", "spine_03", "neck_01", "head")
else:
    M = {"hips": "Hips", "spine": "Spine", "chest": "Spine2", "neck": "Neck", "head": "Head"}; CH = {}
    for q, Q in (("L", "Left"), ("R", "Right")):
        M.update({"upper_arm." + q: Q + "Arm", "forearm." + q: Q + "ForeArm", "hand." + q: Q + "Hand", "thigh." + q: Q + "UpLeg", "shin." + q: Q + "Leg", "foot." + q: Q + "Foot"})
        CH.update({"upper_arm." + q: "forearm." + q, "forearm." + q: "hand." + q, "thigh." + q: "shin." + q, "shin." + q: "foot." + q})
    HIP, FOOT, TOE, TRUNK = "hips", "foot.L", None, ("hips", "spine", "chest", "neck", "head", "foot.L", "foot.R")
bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; sc.render.fps = 30
bpy.ops.import_scene.gltf(filepath=tgt, bone_heuristic="BLENDER"); arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
for o in [o for o in bpy.data.objects if o.type == "MESH"]: bpy.data.objects.remove(o)
arm.animation_data_clear()
for a in list(bpy.data.actions): bpy.data.actions.remove(a)
for pb in arm.pose.bones: pb.matrix_basis = Matrix.Identity(4); pb.rotation_mode = "QUATERNION"
TW = arm.matrix_world.copy(); tr = {b.name: TW @ b.matrix_local for b in arm.data.bones}; rot = lambda m: m.to_quaternion().to_matrix(); th = lambda n: tr[n].translation
REF = None; order = [b for b in arm.data.bones if b.name in M and not b.name.startswith(("index", "middle", "ring", "pinky"))]; made = []
flat = lambda v: Vector((v.x, v.y, 0)).normalized()
CLIPS = {"human": HUMAN, "giant": GIANT, "sentinel": SENTINEL, "breaker": BREAKER, "duelist": DUELIST, "hero": HERO, "water": WATER, "steps": STEPS, "folk": FOLK}[kind]
for name, (f, f0, f1, travel) in sorted(CLIPS.items(), key=lambda c: not c[1][0].startswith(ON)):
    before = set(bpy.data.objects); acts0 = set(bpy.data.actions); bpy.ops.import_scene.fbx(filepath=f"{I}/{f}.fbx"); sc.render.fps = 30
    new = [o for o in bpy.data.objects if o not in before]; src = next(o for o in new if o.type == "ARMATURE"); act = max((a for a in bpy.data.actions if a not in acts0), key=lambda a: a.frame_range[1] - a.frame_range[0])
    f1 = int(act.frame_range[1] - act.frame_range[0]) if f1 < 0 else f1
    base = int(act.frame_range[0]); SP = {b.name.split(":")[-1]: b for b in src.pose.bones}; SW = src.matrix_world.copy()
    if REF is None: REF = {b.name.split(":")[-1]: SW @ b.matrix_local for b in src.data.bones}      # the first file's T-pose serves for all: the packs carry none
    SR = {n: SW.inverted() @ m for n, m in REF.items()}; lt = flat((SW @ SR["LeftUpLeg"]).translation - (SW @ SR["RightUpLeg"]).translation); tl = [n for n in tr if n in ("thigh_l", "thigh.L")][0]; tr_ = "thigh_r" if human else "thigh.R"
    Y = lt.rotation_difference(flat(th(tl) - th(tr_))).to_matrix().to_4x4(); SW = Y @ SW; sr = {n: SW @ m for n, m in SR.items()}; sh = lambda n: sr[M[n]].translation; A = {}
    for b in order:
        n = b.name; pa = A.get(b.parent.name if b.parent else None, Matrix.Identity(3))
        if n in TRUNK: A[n] = Matrix.Identity(3); continue
        if n not in CH: A[n] = pa; continue
        ds, dt = (sh(CH[n]) - sh(n)).normalized(), (th(CH[n]) - th(n)).normalized()
        if n.startswith("hand") and human:
            q = n[-1]; fr = lambda h, d: (lambda s: Matrix((d, s, d.cross(s))).transposed())((lambda s: (s - d * s.dot(d)).normalized())(h("index_01_" + q) - h("pinky_01_" + q))); A[n] = fr(sh, ds) @ fr(th, dt).transposed()
        elif n.startswith("foot"): A[n] = flat(dt).rotation_difference(flat(ds)).to_matrix()
        else: A[n] = ((pa @ dt).rotation_difference(ds)).to_matrix() @ pa
    if REF is not None and not made:      # which way a sword held in the source's fist lies, for our own hand at rest (Blender axes)
        g_ = lambda q, v: tuple(round(c, 3) for c in (A["hand_" + q.lower() if human else "hand." + q].transposed() @ v)); fwd = Y.to_3x3() @ Vector((-0.1, -0.88, 0.40)).normalized()      # measured: from the lower fist to the upper one, over the whole great-sword pack
        print("GRIP", "blade", g_("R", fwd), "edge", g_("R", (sh("hand_r" if human else "hand.R") - sh("lowerarm_r" if human else "forearm.R")).normalized()), "left foot side", tuple(round(c, 2) for c in flat(th(tl) - th(tr_))))
    k = (th(HIP).z - th(FOOT).z) / (sh(HIP).z - sh(FOOT).z); off = {b.name: rot(sr[M[b.name]]).transposed() @ A[b.name] @ rot(tr[b.name]) for b in order}
    oa = bpy.data.actions.new(name); arm.animation_data_create(); arm.animation_data.action = oa; prev = {}; n = f1 - f0 + 1; hips = []
    for i in range(n):
        sc.frame_set(base + f0 + i); hips.append(((SW @ SP["Hips"].matrix).translation - sh(HIP)) * k)
    a, z = hips[0].copy(), hips[-1].copy()
    if name == "MxDie":      # a hunched giant's hips stand lower than its legs are long: bring it all the way to the ground
        s = (0.13 * th(HIP).z - th(HIP).z) / z.z
        for h in hips: h.z *= s
    if name == "MxLeap":      # the game throws the body itself; the clip only adds the gather and the stretch
        for h in hips: h.z = h.z * (0.5 if kind == "breaker" else 0.3) if h.z > 0 else h.z * (0.62 if kind == "breaker" else 1.0)
    if kind == "steps": print("WENT", name, round(n / 30, 2), "s", round(z.x - a.x, 2), round(z.y - a.y, 2), "m; speed", round(((z.x - a.x) ** 2 + (z.y - a.y) ** 2) ** 0.5 / (n / 30), 2))
    for i in range(n):
        sc.frame_set(base + f0 + i); W = {}
        d = hips[i].copy()
        if travel == "hold": d.x = d.y = 0.0
        else:
            t = i / (n - 1); d.x -= a.x + (z.x - a.x) * t; d.y -= a.y + (z.y - a.y) * t
            if travel == "climb": d.z -= (z.z - a.z) * t      # the game carries him up; the clip only reaches and pulls
        for b in order:
            nm = b.name; R = rot(SW @ SP[M[nm]].matrix) @ off[nm]; pb = arm.pose.bones[nm]; P = b.parent; chain = Matrix.Identity(3)
            while P and P.name not in W: P = P.parent
            PR = W[P.name] if P else Matrix.Identity(3); PT = rot(tr[P.name]) if P else Matrix.Identity(3); rest = PT.transposed() @ rot(tr[nm])
            ql = (rest.transposed() @ PR.transposed() @ R).to_quaternion(); W[nm] = R
            if nm in prev and prev[nm].dot(ql) < 0: ql.negate()
            prev[nm] = ql; pb.rotation_quaternion = ql; pb.keyframe_insert("rotation_quaternion", frame=i)
            if nm == HIP: pb.location = (rot(tr[HIP]).transposed() @ d) / TW.to_scale().x; pb.keyframe_insert("location", frame=i)
    if kind in ("water", "folk", "steps"):      # when the hands move fastest: the game reads the blow off it
        pts = []
        for i in range(n):
            sc.frame_set(i); pts.append([(TW @ arm.pose.bones[b].matrix).translation for b in ("hand_r", "hand_l")])
        sp = sorted(((max((pts[i][j] - pts[i-1][j]).length for j in (0, 1)) * 30, round(i / 30, 2)) for i in range(1, n)), reverse=True)[:5]
        print("PEAK", name, round(n / 30, 2), "s", [(t, round(v, 1)) for v, t in sp], "hips", round(min(h.z for h in hips), 2), round(max(h.z for h in hips), 2))
    oa.use_fake_user = True; made.append((name, n, round(k, 2), "armT %.2f" % abs((sh("upperarm_l" if human else "upper_arm.L") - sh("lowerarm_l" if human else "forearm.L")).normalized().z)))
    for o in new: bpy.data.objects.remove(o)
    for x in [x for x in bpy.data.actions if x not in acts0 and x is not oa]: bpy.data.actions.remove(x)
arm.animation_data.action = None
for pb in arm.pose.bones: pb.matrix_basis = Matrix.Identity(4)
me = bpy.data.meshes.new("carrier"); me.from_pydata([(0, 0, 0), (.001, 0, 0), (0, .001, 0)], [], [(0, 1, 2)]); ob = bpy.data.objects.new("carrier", me); sc.collection.objects.link(ob); ob.parent = arm
for b in arm.data.bones: ob.vertex_groups.new(name=b.name).add([0], 0.01, "ADD")
ob.vertex_groups[HIP].add([0, 1, 2], 1.0, "REPLACE"); ob.modifiers.new("a", "ARMATURE").object = arm
print("MADE", made); os.makedirs(os.path.dirname(out), exist_ok=True)
bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", export_animation_mode="ACTIONS", export_force_sampling=True, export_optimize_animation_size=True, export_def_bones=False, export_rest_position_armature=True)
print("WROTE", out, os.path.getsize(out))
