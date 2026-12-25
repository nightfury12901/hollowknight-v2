"""Movement for any body from human.py: clips of the Quaternius Universal Animation Library (CC0) carried over bone by bone,
cut and retimed into the clips the game asks for, with the hands put where a staff, a broom, a book or a bow needs them."""
import bpy, os, glob, math
import numpy as np
from mathutils import Matrix, Vector, Quaternion
Q = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../../../megascans_inbox/quaternius"))
I3 = Matrix.Identity(3)


def rot(m): return m.to_quaternion().to_matrix()


def frame(a, b):
    """Right-handed frame with first axis a and second as near b as it can be."""
    a = Vector(a).normalized(); b = Vector(b); b = (b - a * a.dot(b)).normalized(); return Matrix((a, b, a.cross(b))).transposed()


class Motion:
    def __init__(s, arm, grips, k=1.0):
        s.arm = arm; s.k = k; s.grips = grips; s.C = {}; s.bones = [b for b in arm.data.bones if not b.name.startswith(("cape", "grip", "Root"))]; s.names = [b.name for b in s.bones]; s.par = {b.name: (b.parent.name if b.parent and b.parent.name in s.names else None) for b in s.bones}
        s.rest = {b.name: b.matrix_local.copy() for b in arm.data.bones}; s.rel = {n: (s.rest[s.par[n]].inverted() @ s.rest[n] if s.par[n] else s.rest[n]) for n in s.names}; s.made = []

    # -- library -> this body
    def load(s, want):
        ch = {"pelvis": "spine_01", "spine_01": "spine_02", "spine_02": "spine_03", "spine_03": "neck_01", "neck_01": "head"}; N = lambda b: b if b != "head" else "Head"; arm = s.arm; sc = bpy.context.scene; sc.render.fps = 30
        for q in "lr":
            ch.update({f"clavicle_{q}": f"upperarm_{q}", f"upperarm_{q}": f"lowerarm_{q}", f"lowerarm_{q}": f"hand_{q}", f"hand_{q}": f"middle_01_{q}", f"thigh_{q}": f"calf_{q}", f"calf_{q}": f"foot_{q}", f"foot_{q}": f"ball_{q}"})
            for f in ("index", "middle", "ring", "pinky", "thumb"): ch.update({f"{f}_01_{q}": f"{f}_02_{q}", f"{f}_02_{q}": f"{f}_03_{q}"})
        for lib in (1, 2):
            p = glob.glob(f"{Q}/ual{lib}/*/Unreal-Godot/UAL{lib}_Standard.glb")[0]; before = set(bpy.data.objects); acts0 = set(bpy.data.actions); bpy.ops.import_scene.gltf(filepath=p); new = [o for o in bpy.data.objects if o not in before]; src = next(o for o in new if o.type == "ARMATURE"); got = [n for n in want if n not in s.C]
            SW = src.matrix_world; sr = {b.name: SW @ b.matrix_local for b in src.data.bones}; tr = s.rest; sh = lambda n: sr[N(n)].translation; th = lambda n: tr[n].translation; A = {}
            for b in s.bones:
                if b.name.startswith(("cloak", "x_")): continue
                n = b.name; pa = A.get(s.par[n], I3)
                if n in ch:
                    ds, dt = (sh(ch[n]) - sh(n)).normalized(), (th(ch[n]) - th(n)).normalized()
                    if n.startswith("hand"): q = n[-1]; fr = lambda h, d: frame(d, h("index_01_" + q) - h("pinky_01_" + q)); A[n] = fr(sh, ds) @ fr(th, dt).transposed()
                    elif n.startswith("foot"): fl = lambda v: Vector((v.x, v.y, 0)).normalized(); A[n] = fl(dt).rotation_difference(fl(ds)).to_matrix()
                    elif n in ("pelvis", "spine_01", "spine_02", "spine_03", "neck_01"): A[n] = I3
                    else: A[n] = ((pa @ dt).rotation_difference(ds)).to_matrix() @ pa
                else: A[n] = I3 if n == "head" else pa
            kk = (th("pelvis").z - th("foot_l").z) / (sh("pelvis").z - sh("foot_l").z); off = {n: rot(sr[N(n)]).transposed() @ A[n] @ rot(tr[n]) for n in s.names if n in A}
            if src.animation_data is None: src.animation_data_create()
            for t in list(src.animation_data.nla_tracks): src.animation_data.nla_tracks.remove(t)
            for name in got:
                act = next((a for a in bpy.data.actions if a not in acts0 and a.name.split(".")[0] in (name, name + "_Armature")), None)
                if act is None: continue
                src.animation_data.action = act
                if hasattr(act, "slots") and act.slots: src.animation_data.action_slot = act.slots[0]
                f0, f1 = act.frame_range; n = max(2, round(f1 - f0) + 1); frames = []; prev = {}
                for i in range(n):
                    sc.frame_set(int(f0 + i)); W = {}; po = {}
                    for nm in s.names:
                        if nm not in off: po[nm] = Quaternion(); continue
                        R = rot(SW @ src.pose.bones[N(nm)].matrix) @ off[nm]; pr = W.get(s.par[nm], I3); ql = (rot(s.rel[nm]).transposed() @ pr.transposed() @ R).to_quaternion(); W[nm] = R
                        if nm in prev and prev[nm].dot(ql) < 0: ql.negate()
                        prev[nm] = ql; po[nm] = ql
                    po["loc"] = ((SW @ src.pose.bones["pelvis"].matrix).translation - sh("pelvis")) * kk; frames.append(po)
                s.C[name] = frames
            for o in new: bpy.data.objects.remove(o)
            for a in [a for a in bpy.data.actions if a not in acts0]: bpy.data.actions.remove(a)
        miss = [n for n in want if n not in s.C]; print("MOTION", len(s.C), "missing", miss)

    # -- poses: {bone: local quaternion, "loc": pelvis offset in body space}
    def at(s, clip, f):
        F = s.C[clip]; f = min(max(f, 0), len(F) - 1); i = min(int(f), len(F) - 2); return s.blend(F[i], F[i + 1], f - i)

    def blend(s, a, b, w, only=None):
        if w <= 0: return dict(a)
        o = {n: (a[n].slerp(b[n], w) if a[n].dot(b[n]) >= 0 else a[n].slerp(-b[n], w)) if only is None or n in only else a[n].copy() for n in s.names}; o["loc"] = a["loc"].lerp(b["loc"], w) if only is None else a["loc"].copy(); return o

    def fk(s, po):
        M = {}
        for n in s.names:
            m = s.rel[n] @ po[n].to_matrix().to_4x4()
            if s.par[n]: M[n] = M[s.par[n]] @ m
            else: M[n] = Matrix.Translation(po["loc"]) @ m
        return M

    def setworld(s, po, n, R):
        M = s.fk(po); pr = rot(M[s.par[n]]) if s.par[n] else I3; po[n] = (rot(s.rel[n]).transposed() @ pr.transposed() @ R).to_quaternion()

    def turn(s, po, n, axis, deg):
        """Turns a bone about a body axis (x left, -y forward, z up), carrying what hangs from it."""
        M = s.fk(po); s.setworld(po, n, Matrix.Rotation(math.radians(deg), 3, Vector(axis)) @ rot(M[n])); return po

    def reach(s, po, limb, goal, pole, hand=None, w=1.0):
        """Two-bone reach. limb: ('arm','r') or ('leg','l'); hand: world rotation for the end bone."""
        kind, q = limb; a, b, c = (f"upperarm_{q}", f"lowerarm_{q}", f"hand_{q}") if kind == "arm" else (f"thigh_{q}", f"calf_{q}", f"foot_{q}"); src = {x: po[x].copy() for x in (a, b, c)}; M = s.fk(po); A, B, C = (M[x].translation for x in (a, b, c)); l1, l2 = (B - A).length, (C - B).length; g = Vector(goal); d = g - A; L = min(max(d.length, .05), (l1 + l2) * .998); d.normalize(); x = (l1 * l1 - l2 * l2 + L * L) / (2 * L); hgt = math.sqrt(max(0, l1 * l1 - x * x)); pl = Vector(pole); pl = (pl - d * d.dot(pl)).normalized(); E = A + d * x + pl * hgt; T = A + d * L; endR = rot(M[c])
        s.setworld(po, a, (B - A).rotation_difference(E - A).to_matrix() @ rot(M[a])); M = s.fk(po); s.setworld(po, b, (M[c].translation - M[b].translation).rotation_difference(T - E).to_matrix() @ rot(M[b])); s.setworld(po, c, hand if hand is not None else endR)
        if w < 1:
            for x_ in (a, b, c): po[x_] = src[x_].slerp(po[x_], w)
        return po

    def hold(s, q, shaft, fingers):
        """World rotation of hand q so that what it grips points along `shaft` (thumb side) and the knuckles along `fingers`."""
        c, ax, n, f = s.grips[q]; return frame(shaft, fingers) @ frame(ax, f).transposed() @ rot(s.rest["hand_" + q])

    def palm(s, q, grip_at, R):
        """Where the wrist must be for the palm to sit at a point."""
        c = Vector(s.grips[q][0]) - s.rest["hand_" + q].translation; return Vector(grip_at) - (R @ rot(s.rest["hand_" + q]).transposed()) @ c

    def grasp(s, po, q, at, shaft, fingers, pole=None, w=1.0):
        R = s.hold(q, shaft, fingers); sg = 1 if q == "l" else -1; return s.reach(po, ("arm", q), s.palm(q, at, R), pole or (sg * .6, .5, -1), R, w)

    def stand(s, po, w=1.0, wide=.10, turn=8):
        """Feet under the hips, the weight at rest: how people stand who expect no fight."""
        lo = po["loc"]; po["loc"] = Vector((lo.x * (1 - w), lo.y * (1 - w), lo.z * (1 - w) - .008 * s.k * w))
        for q, sg in (("l", 1), ("r", -1)):
            f = s.rest["foot_" + q].translation; g = Vector((sg * wide * s.k, f.y + (.035 if sg > 0 else -.02) * s.k, f.z)); y0 = math.degrees(math.atan2((s.rest["ball_" + q].translation - f).x, -(s.rest["ball_" + q].translation - f).y)); R = Matrix.Rotation(math.radians(sg * turn - y0), 3, "Z") @ rot(s.rest["foot_" + q]); s.reach(po, ("leg", q), g, (sg * .12, -1, 0), R, w)
        return po

    def fist(s, po, q, w=1.0):
        F = s.C["Sword_Idle"][0]
        for n in s.names:
            if n.endswith("_" + q) and n.split("_")[0] in ("thumb", "index", "middle", "ring", "pinky"):
                r = F[n[:-1] + "r"]; r = r if q == "r" else Quaternion((r.w, r.x, -r.y, -r.z)); po[n] = po[n].slerp(r if po[n].dot(r) >= 0 else -r, w)
        return po

    def mirror(s, po):
        o = {}
        for n in s.names: m = n[:-1] + ("l" if n[-1] == "r" else "r") if n[-2:] in ("_l", "_r") else n; r = po[m]; o[n] = Quaternion((r.w, r.x, -r.y, -r.z))
        o["loc"] = Vector((-po["loc"].x, po["loc"].y, po["loc"].z)); return o

    # -- clips
    def clip(s, name, keys, over=None, loop=False, step=1, xf=.10):
        """keys: [(seconds, clip, frame), ...]. Between two keys of one clip the frames run on; between two clips they cross-fade.
        over(pose, seconds) -> pose edits every frame afterwards."""
        T = keys[-1][0]; n = max(2, round(T * 30) + 1); P = []
        for i in range(n):
            t = i / 30; j = max(0, min(len(keys) - 2, sum(1 for q in keys if q[0] <= t + 1e-6) - 1)); a, b = keys[j], keys[j + 1]; u = (t - a[0]) / max(1e-6, b[0] - a[0]); u = min(1, max(0, u))
            if a[1] == b[1]: po = s.at(a[1], a[2] + (b[2] - a[2]) * u)
            else: v = u * u * (3 - 2 * u); po = s.blend(s.at(a[1], a[2]), s.at(b[1], b[2]), v)
            P.append(over(po, t) if over else po)
        if loop:
            m = max(2, int(xf * n))
            for i in range(m): w = (i + 1) / m; P[n - m + i] = s.blend(P[n - m + i], P[0], w * w * (3 - 2 * w))
        s.write(name, P, step, loop or name in ("Idle", "Walk", "Run", "Talk", "Sit", "Read", "Sweep", "Work"))

    def drape(s, P, loop):
        """Hangs the cloak from the shoulders, clear of the back and the legs, down to the floor and along it."""
        ch = [n for n in s.names if n.startswith("cloak")]
        if not ch: return
        k = s.k; H = np.zeros((len(P), len(ch), 3)); pel0 = s.rest["pelvis"].translation; bk = max(.13 * k, (s.rest["cloak_02"].translation.y - pel0.y) * .95)
        for i, po in enumerate(P):
            M = s.fk(po); p = M[ch[0]].translation.copy(); pts = []; up = rot(M["spine_03"]) @ Vector((0, 0, 1)) if False else None; Y = (M["thigh_l"].translation - M["thigh_r"].translation); Y.z = 0; Y.normalize(); back = Vector((-Y.y, Y.x, 0)); back = back if back.length > .5 else Vector((0, 1, 0)); o = M["pelvis"].translation
            for a, b, r in [("spine_03", "spine_01", bk), ("spine_01", "pelvis", bk)] + [(x + q, y + q, .11 * k) for q in "lr" for x, y in (("thigh_", "calf_"), ("calf_", "foot_"))]:
                A, B = M[a].translation, M[b].translation; pts += [((A + (B - A) * t), r) for t in np.linspace(0, 1, 6)]
            d0 = (p - o).dot(back)
            for j, n in enumerate(ch):
                L = (s.rest[ch[j + 1]].translation - s.rest[n].translation).length if j + 1 < len(ch) else (Vector(s.arm.data.bones[n].tail_local) - s.rest[n].translation).length; z = p.z - L; need = max([(q - o).dot(back) + r for q, r in pts if abs(q.z - z) < .16 * k] + [d0 - .10 * k]); cur = (p - o).dot(back); x = min(max(need - cur, -.35 * L), .92 * L); dz = -math.sqrt(max(0, L * L - x * x))
                if p.z + dz < .03: dz = min(0, .03 - p.z); x = math.sqrt(max(0, L * L - dz * dz))
                d = back * x + Vector((0, 0, dz)); H[i, j] = d / max(L, 1e-6); p = p + d
        w = np.array([1, 3, 5, 6, 5, 3, 1.]); w /= w.sum(); Hp = np.concatenate([H[-4:-1], H, H[1:4]]) if loop else np.concatenate([H[:1]] * 3 + [H] + [H[-1:]] * 3); H = sum(Hp[i_:i_ + len(P)] * w[i_] for i_ in range(7))
        for i, po in enumerate(P):
            for j, n in enumerate(ch):
                r0 = ((Vector(s.arm.data.bones[n].tail_local) - s.rest[n].translation)).normalized(); M = s.fk(po); Y = (M["thigh_l"].translation - M["thigh_r"].translation); yaw = Matrix.Rotation(math.atan2(Y.y, Y.x), 3, "Z") if Vector((Y.x, Y.y)).length > .02 else I3; d = Vector(H[i, j]).normalized(); s.setworld(po, n, (yaw @ r0).rotation_difference(d).to_matrix() @ yaw @ rot(s.rest[n]))

    def write(s, name, P, step=1, loop=False):
        s.drape(P, loop)
        arm = s.arm; act = bpy.data.actions.new(name); arm.animation_data_create(); arm.animation_data.action = act; prev = {}; idx = list(range(0, len(P), step)); idx += [len(P) - 1] if idx[-1] != len(P) - 1 else []; inv = rot(s.rest["pelvis"]).transposed(); still = {n for n in s.names if all(abs(P[i][n].dot(P[0][n])) > .99999 for i in idx)}
        for i in idx:
            for n in s.names:
                if n in still and i not in (0, idx[-1]): continue
                pb = arm.pose.bones[n]; q = P[i][n].copy()
                if n in prev and prev[n].dot(q) < 0: q.negate()
                prev[n] = q; pb.rotation_mode = "QUATERNION"; pb.rotation_quaternion = q; pb.keyframe_insert("rotation_quaternion", frame=i)
            for ky, v in P[i].items():
                if ky[:2] == "L_": pb = arm.pose.bones[ky[2:]]; pb.location = v; pb.keyframe_insert("location", frame=i)
                elif ky[:2] == "S_": pb = arm.pose.bones[ky[2:]]; pb.scale = (v, v, v); pb.keyframe_insert("scale", frame=i)
            pb = arm.pose.bones["pelvis"]; pb.location = inv @ P[i]["loc"]; pb.keyframe_insert("location", frame=i)
        act.use_fake_user = True; s.made.append(name)

    def done(s):
        s.arm.animation_data.action = None
        for pb in s.arm.pose.bones: pb.matrix_basis = Matrix.Identity(4)
