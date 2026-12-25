"""Moves clips from the Quaternius Universal Animation Library (CC0) onto a character built by human.py.
blender -b kael_v3.blend --python retarget.py -- <out.blend>"""
import bpy, sys, os, glob
from mathutils import Matrix, Vector, Quaternion
Q = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../../../megascans_inbox/quaternius"))
CLIPS = {1: """Idle_Loop Sword_Idle Walk_Loop Walk_Formal_Loop Jog_Fwd_Loop Sprint_Loop Crouch_Idle_Loop Crouch_Fwd_Loop Roll Jump_Start Jump_Loop Jump_Land Hit_Chest Hit_Head Death01 Interact PickUp_Table Fixing_Kneeling Push_Loop Sword_Attack
    Spell_Simple_Enter Spell_Simple_Idle_Loop Spell_Simple_Shoot Spell_Simple_Exit Punch_Cross Idle_Talking_Loop""".split(),
    2: """Sword_Regular_A Sword_Regular_A_Rec Sword_Regular_B Sword_Regular_B_Rec Sword_Regular_C Sword_Regular_Combo Sword_Heavy_Combo Sword_Dash Sword_Block Hit_Knockback LayToIdle Chest_Open ClimbUp_1m Consume Idle_FoldArms_Loop Idle_Shield_Loop
    Idle_Shield_Break Shield_Dash Shield_OneShot Slide_Start Slide_Loop Slide_Exit NinjaJump_Start NinjaJump_Land Idle_No_Loop OverhandThrow TreeChopping_Loop Melee_Hook""".split()}
arm = next(o for o in bpy.data.objects if o.type == "ARMATURE"); sc = bpy.context.scene; sc.render.fps = 30
N = lambda b: b if b != "head" else "Head"
CH = {"pelvis": "spine_01", "spine_01": "spine_02", "spine_02": "spine_03", "spine_03": "neck_01", "neck_01": "head"}
for q in "lr":
    CH.update({f"clavicle_{q}": f"upperarm_{q}", f"upperarm_{q}": f"lowerarm_{q}", f"lowerarm_{q}": f"hand_{q}", f"hand_{q}": f"middle_01_{q}", f"thigh_{q}": f"calf_{q}", f"calf_{q}": f"foot_{q}", f"foot_{q}": f"ball_{q}"})
    for f in ("index", "middle", "ring", "pinky", "thumb"): CH.update({f"{f}_01_{q}": f"{f}_02_{q}", f"{f}_02_{q}": f"{f}_03_{q}"})
bones = [b for b in arm.data.bones if not b.name.startswith(("cape", "grip", "Root"))]      # parents first
def rot(m): return m.to_quaternion().to_matrix()
made = []
for lib in (1, 2):
    p = glob.glob(f"{Q}/ual{lib}/*/Unreal-Godot/UAL{lib}_Standard.glb")[0]; before = set(bpy.data.objects); acts0 = set(bpy.data.actions); bpy.ops.import_scene.gltf(filepath=p); new = [o for o in bpy.data.objects if o not in before]; src = next(o for o in new if o.type == "ARMATURE")
    SW = src.matrix_world; TW = arm.matrix_world; sr = {b.name: SW @ b.matrix_local for b in src.data.bones}; tr = {b.name: TW @ b.matrix_local for b in arm.data.bones}
    sh = lambda n: sr[N(n)].translation; th = lambda n: tr[n].translation; A = {}
    for b in bones:
        n = b.name; pa = A.get(b.parent.name if b.parent else None, Matrix.Identity(3))
        if n in CH:
            ds, dt = (sh(CH[n]) - sh(n)).normalized(), (th(CH[n]) - th(n)).normalized()
            if n.startswith("hand"):      # the palm must face the same way, not only the fingers
                q = n[-1]; fr = lambda h, d: (lambda s: Matrix((d, s, d.cross(s))).transposed())((lambda s: (s - d * s.dot(d)).normalized())(h("index_01_" + q) - h("pinky_01_" + q))); A[n] = fr(sh, ds) @ fr(th, dt).transposed()
            elif n.startswith("foot"): fl = lambda v: Vector((v.x, v.y, 0)).normalized(); A[n] = fl(dt).rotation_difference(fl(ds)).to_matrix()
            elif n in ("pelvis", "spine_01", "spine_02", "spine_03", "neck_01"): A[n] = Matrix.Identity(3)      # his own posture stays
            else: A[n] = ((pa @ dt).rotation_difference(ds)).to_matrix() @ pa
        else: A[n] = Matrix.Identity(3) if n in ("head",) else pa
    hs, ht = sh("pelvis").z - sh("foot_l").z, th("pelvis").z - th("foot_l").z; k = ht / hs; off = {b.name: rot(sr[N(b.name)]).transposed() @ A[b.name] @ rot(tr[b.name]) for b in bones}
    print("LIB", lib, "leg scale %.3f" % k, "src height", max(v.translation.z for v in sr.values()))
    if src.animation_data is None: src.animation_data_create()
    for t in list(src.animation_data.nla_tracks): src.animation_data.nla_tracks.remove(t)
    for name in CLIPS[lib]:
        act = next((a for a in bpy.data.actions if a not in acts0 and a.name.split(".")[0] in (name, name + "_Armature")), None)
        if act is None: print("MISSING", name); continue
        src.animation_data.action = act
        if hasattr(act, "slots") and act.slots: src.animation_data.action_slot = act.slots[0]
        f0, f1 = act.frame_range; n = max(2, round(f1 - f0) + 1); out = bpy.data.actions.new("K_" + name); arm.animation_data_create(); arm.animation_data.action = out; prev = {}
        for i in range(n):
            sc.frame_set(int(f0 + i), subframe=0); W = {}
            for b in bones:
                nme = b.name; R = rot(SW @ src.pose.bones[N(nme)].matrix) @ off[nme]; pb = arm.pose.bones[nme]
                if b.parent and b.parent.name in W: PR = W[b.parent.name]; rest = rot(TW @ b.parent.matrix_local).transposed() @ rot(tr[nme])
                else: PR = rot(TW @ b.parent.matrix_local) if b.parent else Matrix.Identity(3); rest = PR.transposed() @ rot(tr[nme])
                ql = (rest.transposed() @ PR.transposed() @ R).to_quaternion(); W[nme] = R
                if nme in prev and prev[nme].dot(ql) < 0: ql.negate()
                prev[nme] = ql; pb.rotation_mode = "QUATERNION"; pb.rotation_quaternion = ql; pb.keyframe_insert("rotation_quaternion", frame=i)
                if nme == "pelvis": d = ((SW @ src.pose.bones["pelvis"].matrix).translation - sh("pelvis")) * k; pb.location = rot(tr["pelvis"]).transposed() @ d; pb.keyframe_insert("location", frame=i)
        out.use_fake_user = True; made.append((out.name, n))
    for o in new: bpy.data.objects.remove(o)
    for a in [a for a in bpy.data.actions if a not in acts0 and not a.name.startswith("K_")]: bpy.data.actions.remove(a)
arm.animation_data.action = None
for pb in arm.pose.bones: pb.matrix_basis = Matrix.Identity(4)
print("CLIPS", len(made), made); bpy.ops.wm.save_as_mainfile(filepath=sys.argv[-1])
