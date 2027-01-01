"""Puts a downloaded body on one of the game's own skeletons, so every clip, strike time and hit window stays as it is.
  blender -b --factory-startup --python refit.py -- <name>[,<name>...] [preview dir]
The body is turned limb by limb into our rest pose, our joints move to where its joints are (their axes do not change),
its skin weights are gathered onto our bones, and our weapon stays in the hand. Originals in megascans_inbox are only read.
Writes assets/characters/cast/<name>_v3.glb. Recipes are in recipes.py; credits in CREDITS.md."""
import bpy, sys, os, re, math
import numpy as np
from mathutils import Matrix, Vector
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", ".."))
SRC = os.path.join(os.path.dirname(ROOT), "megascans_inbox", "unpacked")
CAST = os.path.join(ROOT, "assets", "characters", "cast")
say = lambda *a: print("RF", *a, flush=True)
unit = lambda v: np.asarray(v, float) / max(1e-9, np.linalg.norm(v))


def between(a, b):
    a, b = Vector(unit(a)), Vector(unit(b)); return np.array(a.rotation_difference(b).to_matrix())
def frame(a, side):
    a = unit(a); s = np.asarray(side, float); s = unit(s - a * (s @ a)); return np.stack([a, s, np.cross(a, s)], 1)


def take(ob, mw=None):
    """An object's mesh in world space: points, corner uv, faces, materials, weights."""
    me = ob.data; n = len(me.vertices); P = np.empty(n * 3); me.vertices.foreach_get("co", P); P = P.reshape(-1, 3)
    M = np.array(mw if mw is not None else ob.matrix_world); return P @ M[:3, :3].T + M[:3, 3]


def weights(ob):
    names = [g.name for g in ob.vertex_groups]; W = np.zeros((len(ob.data.vertices), len(names)))
    for i, v in enumerate(ob.data.vertices):
        for g in v.groups:
            if g.group < len(names): W[i, g.group] = g.weight
    return names, W


def setco(ob, P):
    ob.matrix_world = Matrix(); ob.data.vertices.foreach_set("co", np.asarray(P, np.float32).ravel()); ob.data.update()


def islands(me):
    """Loose parts, with seam doubles counted as one point."""
    n = len(me.vertices); P = np.empty(n * 3); me.vertices.foreach_get("co", P); key = np.round(P.reshape(-1, 3), 4)
    _, inv = np.unique(key, axis=0, return_inverse=True); inv = inv.ravel(); par = np.arange(inv.max() + 1)
    def find(a):
        while par[a] != a: par[a] = par[par[a]]; a = par[a]
        return a
    for e in me.edges:
        a, b = find(inv[e.vertices[0]]), find(inv[e.vertices[1]])
        if a != b: par[a] = b
    r = np.array([find(i) for i in range(len(par))]); return r[inv]


def keep_faces(ob, vmask):
    import bmesh
    bm = bmesh.new(); bm.from_mesh(ob.data); bm.verts.ensure_lookup_table()
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not vmask[v.index]], context="VERTS"); bm.to_mesh(ob.data); bm.free()


def only(*o):
    bpy.ops.object.select_all(action="DESELECT")
    for x in o: x.hide_set(False); x.hide_viewport = False; x.select_set(True)
    bpy.context.view_layer.objects.active = o[0]


def grade(node, f, size, col):
    """Colour pass on one texture and a sane size, as a fresh image (an edited import would be exported from its old file)."""
    img = node.image; w, h = img.size; k = min(1., size / max(w, h, 1)); src = img.copy(); w, h = max(1, int(w * k)), max(1, int(h * k))
    if k < 1: src.scale(w, h)
    a = np.empty(w * h * 4, np.float32); src.pixels.foreach_get(a); a = a.reshape(-1, 4)
    if f: a[:, :3] = np.clip(f(a[:, :3]), 0, 1)
    new = bpy.data.images.new("t_" + img.name[:40], w, h, alpha=bool((a[:, 3] < .99).any())); new.colorspace_settings.name = "sRGB" if col else "Non-Color"; new.pixels.foreach_set(a.ravel()); new.update(); new.pack()
    return new


def bone_weights(o, P, joints, ends, fat, smooth=14, apart=False, paint=()):
    """Weights for a body that came without a skeleton: distance to each bone over that part's girth, smoothed along the surface."""
    nm = list(joints); D = np.empty((len(P), len(nm)))
    for i, n in enumerate(nm):
        a, b = np.asarray(joints[n]), np.asarray(ends[n]); L = b - a; s = np.clip(((P - a) @ L) / max(L @ L, 1e-9), 0, 1); D[:, i] = np.linalg.norm(P - a - s[:, None] * L, axis=1) / fat(n)
    if apart:       # hands that touch are still two hands
        for i, n in enumerate(nm):
            if n[-2:] in ("_l", "_r") and any(k in n for k in ("hand", "middle", "lower")): D[(P[:, 0] < 0) == (n[-1] == "r"), i] = 1e3
    W = 1 / np.maximum(D, 1e-3) ** 6; W[W < W.max(1, keepdims=True) * .02] = 0; W /= W.sum(1, keepdims=True)
    for m, bs in paint:       # parts the distances get wrong, named by where they are
        if isinstance(bs, str):       # only these bones, by distance
            c = [i for i, x in enumerate(nm) if re.search(bs, x)]; w = 1 / np.maximum(D[m][:, c], 1e-3) ** 6; W[m] = 0; W[np.ix_(np.nonzero(m)[0], c)] = w / w.sum(1, keepdims=True); continue
        W[m] = 0
        for b_, v_ in bs.items(): W[m, nm.index(b_)] = v_
    _, inv = np.unique(np.round(P, 4), axis=0, return_inverse=True); inv = inv.ravel(); n = inv.max() + 1; E = np.empty(len(o.data.edges) * 2, np.int64); o.data.edges.foreach_get("vertices", E); E = inv[E.reshape(-1, 2)]
    U = np.zeros((n, len(nm))); np.add.at(U, inv, W); c = np.bincount(inv, minlength=n)[:, None]; U /= c; deg = np.maximum(np.bincount(E.ravel(), minlength=n), 1)[:, None]
    for _ in range(smooth): S = np.zeros_like(U); np.add.at(S, E[:, 0], U[E[:, 1]]); np.add.at(S, E[:, 1], U[E[:, 0]]); U = .4 * U + .6 * S / deg
    U = np.where(U.sum(1, keepdims=True) > 1e-6, U, 1); U /= U.sum(1, keepdims=True); return nm, U[inv]


def refit(name, R, shots=None):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    # ---- ours: skeleton, clips, weapon
    base = R.get("base", name); f = os.path.join(CAST, base + "_v2.glb"); f = f if os.path.exists(f) else os.path.join(CAST, base + ".glb"); bpy.ops.import_scene.gltf(filepath=f)
    arm = [o for o in bpy.data.objects if o.type == "ARMATURE"][0]; arm.data.pose_position = "REST"; bpy.context.view_layer.update(); mine = [o for o in bpy.data.objects if o.type == "MESH"]
    AM = np.array(arm.matrix_world); J = {b.name: AM[:3, :3] @ np.array(b.head_local) + AM[:3, 3] for b in arm.data.bones}; par = {b.name: b.parent.name if b.parent else None for b in arm.data.bones}
    tail = {b.name: AM[:3, :3] @ np.array(b.tail_local) + AM[:3, 3] for b in arm.data.bones}; tall = max(take(o)[:, 2].max() for o in mine if not o.name.startswith("Ico")); arms = []
    for o in list(mine):
        if o.name.startswith("Ico") or not R.get("weapon") or not o.vertex_groups: bpy.data.objects.remove(o); continue
        nm, W = weights(o); isl = islands(o.data); P = take(o); keep = np.zeros(len(P), bool)
        his = [nm.index(h) for h in R["weapon"] if h in nm]
        for k in np.unique(isl) if his else []:
            m = isl == k
            if "wear" in R: keep |= m & R["wear"](P[m], [nm[i] for i in np.argsort(-W[m].sum(0))[:3]]); continue      # clothes of ours that stay on
            if W[m][:, his].sum(1).min() > .97 and np.linalg.norm(P[m].max(0) - P[m].min(0)) > R.get("least", .5): keep |= m
        # small fittings that touch a kept piece belong to it
        if keep.any() and "wear" not in R:
            for k in np.unique(isl):
                m = isl == k
                if not keep[m].any() and his and W[m][:, his].sum(1).min() > .97:
                    c = P[m].mean(0); d = np.linalg.norm(P[keep][::7] - c, axis=1).min(); hb = [h for h in R["weapon"] if h in nm][0]
                    if d < R.get("fit", .05) and np.linalg.norm(c - J[hb]) > R.get("clear", .10): keep |= m
        if not keep.any(): bpy.data.objects.remove(o); continue
        keep_faces(o, keep); setco(o, R.get("loosen", lambda q: q)(P[keep])); o.name = "weapon"; arms.append(o)
    say(name, "weapon parts", [(o.name, len(o.data.polygons)) for o in arms])
    old = set(bpy.data.objects); acts = set(bpy.data.actions)
    # ---- theirs
    bpy.ops.import_scene.gltf(filepath=os.path.join(SRC, R["src"], R.get("file", "scene.gltf")))
    for a in set(bpy.data.actions) - acts: bpy.data.actions.remove(a)
    new = [o for o in bpy.data.objects if o not in old]; sk = [o for o in new if o.type == "ARMATURE"]
    for s in sk: s.data.pose_position = "REST" if R.get("rest_pose") else "POSE"
    bpy.context.view_layer.update(); dg = bpy.context.evaluated_depsgraph_get()
    drop = re.compile(R.get("drop", "^Ico")); obs = [o for o in new if o.type == "MESH" and not o.name.startswith("Ico") and not drop.search(o.name) and not any(m and drop.search(m.name) for m in o.data.materials)]
    if "own" in R:          # its own weapon, already stood on its axis (sculpts.py): laid along the line ours was held on, tip where ours was
        tip, butt, up, head = [np.array(v, float) if np.ndim(v) else v for v in R["own"]]; w = next(o for o in obs if o.name.startswith("weapon")); obs.remove(w); P = take(w); w.parent = None; w.modifiers.clear()
        grip = J["hand_r"] + np.array(R.get("palm", (0, 0, 0)), float); d = unit(tip - butt); grip = butt + d * ((grip - butt) @ d); far = (tip - grip) @ d; k = R["own_k"]; top = P[:, 2].max(); z = P[:, 2] * k
        if head is not None: h = head * k; z = np.where(z > h, far - (top * k - z), np.where(z > 0, z * (far - top * k + h) / h, z * (((grip - butt) @ d) / -P[:, 2].min() / k)))
        else: z = z * far / (top * k)
        Z = frame(d, up); P = grip + np.outer(z, d) + np.outer(P[:, 0] * k, Z[:, 1]) + np.outer(P[:, 1] * k, Z[:, 2]); setco(w, P); w.vertex_groups.clear(); w.vertex_groups.new(name="hand_r").add(list(range(len(P))), 1., "REPLACE"); w.data.materials[0] = w.data.materials[0].copy(); arms.append(w); say(name, "own weapon", P.min(0).round(2), P.max(0).round(2), "grip", grip.round(3))
    if "grip" in R:         # our weapon stays; the fist closes round it: (a point of what its hand held, which way that pointed), in the file's own axes
        Q = np.concatenate([take(o) for o in arms]); gd = np.linalg.svd(Q - Q.mean(0), full_matrices=False)[2][0]; gd = gd if gd @ np.array(R.get("ahead", (0, 1, .3))) > 0 else -gd; q = Q - J["hand_r"]; s_ = (q @ gd); mid = np.abs(s_) < .35
        q = Q[mid]; gc = np.median(q, 0); say(name, "weapon axis", gd.round(3), "through", gc.round(3), "hand", J["hand_r"].round(3)); R["aim"] = dict(R.get("aim", {}), hand_r=(np.array(R["grip"][1], float) * (-1, -1, 1), gd))      # turned about like the body (yaw 180)
    pts = []
    for o in obs:       # world points with the rest pose applied
        e = o.evaluated_get(dg); m = e.to_mesh(); P = np.empty(len(m.vertices) * 3); m.vertices.foreach_get("co", P); M = np.array(e.matrix_world)
        if R.get("raw") and o.vertex_groups: M = np.array(sk[0].matrix_world); m = o.data; P = np.empty(len(m.vertices) * 3); m.vertices.foreach_get("co", P)
        pts.append(P.reshape(-1, 3) @ M[:3, :3].T + M[:3, 3])
    yaw = np.array(Matrix.Rotation(math.radians(R.get("yaw", 180)), 3, "Z")); al = np.concatenate(pts) @ yaw.T; k = R.get("tall", tall) / (al[:, 2].max() - al[:, 2].min()); k = R.get("k", k); off = np.array([(al[:, 0].min() + al[:, 0].max()) / 2 if not sk else 0, 0, al[:, 2].min()])
    X = lambda P: (np.asarray(P) @ yaw.T - off) * k
    pts = [X(p) for p in pts]; H_ = max(p[:, 2].max() for p in pts)
    if "clip" in R:         # drop props that lie beside the body
        for o, p in zip(list(obs), list(pts)):
            isl = islands(o.data); bad = np.zeros(len(p), bool)
            for q in np.unique(isl): m = isl == q; bad[m] = R["clip"](p[m], H_)
            if bad.any():
                if bad.all(): i = obs.index(o); obs.pop(i); pts.pop(i); continue
                keep_faces(o, ~bad); pts[obs.index(o)] = p[~bad]
    if sk:
        s = sk[0]; sm = np.array(s.matrix_world); clean = lambda n: re.sub(r"_0*\d+$", "", n)
        SJ = {b.name: X(sm[:3, :3] @ np.array(s.pose.bones[b.name].head if not R.get("rest_pose") else b.head_local) + sm[:3, 3]) for b in s.data.bones}; sp = {b.name: b.parent.name if b.parent else None for b in s.data.bones}; order = [b.name for b in s.data.bones]; mp = {}
        for b in order:
            for pat, t in R["map"]:
                m = re.fullmatch(pat, clean(b))
                if m: mp[b] = m.expand(t).lower() if R.get("low") else m.expand(t); break
        W = [weights(o) for o in obs]
        if R.get("fitjoints"):
            A, B = [], []
            for (nm, w), p in zip(W, pts):
                for c, n in enumerate(nm):
                    s_ = w[:, c].sum()
                    if n in SJ and s_ > 5: A.append(SJ[n]); B.append((w[:, c:c + 1] * p).sum(0) / s_)
            A, B = np.array(A), np.array(B); a0, b0 = np.median(A, 0), np.median(B, 0); f_ = np.median(np.abs(B - b0)[:, 1]) / max(1e-9, np.median(np.abs(A - a0)[:, 1])); say("  joints x%.1f" % f_); SJ = {n: (v - a0) * f_ + b0 for n, v in SJ.items()}
        loose = [i for i, o in enumerate(obs) if W[i][1].sum() < 1]
        if loose:       # loose parts take the weights of what they lie on; rigid ones take one bone
            from mathutils.kdtree import KDTree
            sk_ = [i for i in range(len(obs)) if i not in loose]; nm = sorted({n for i in sk_ for n in W[i][0]}); A = np.concatenate([pts[i] for i in sk_]); Z = np.zeros((len(A), len(nm))); j = 0
            for i in sk_:
                for c, n in enumerate(W[i][0]): Z[j:j + len(pts[i]), nm.index(n)] = W[i][1][:, c]
                j += len(pts[i])
            kd = KDTree(len(A))
            for q, v in enumerate(A): kd.insert(v, q)
            kd.balance()
            for i in loose:
                w = np.stack([np.mean([Z[q] for _, q, _ in kd.find_n(v, 3)], 0) for v in pts[i]])
                if re.search(R.get("rigid_parts", "^$"), obs[i].name): w[:] = np.eye(len(nm))[w.sum(0).argmax()]
                W[i] = (nm, w); say("   loose part", obs[i].name, nm[w.sum(0).argmax()])
    else:
        SJ = {n: X(np.array(v, float)) for n, v in R["joints"].items()}; sp = {n: par[n] for n in SJ}
        for n in sp:
            while sp[n] and sp[n] not in SJ: sp[n] = par[sp[n]]
        order = [n for n in par if n in SJ]; mp = {n: n for n in SJ}; ends = {}
        for n in order: ch = [c for c in order if sp[c] == n]; ends[n] = SJ[ch[0]] if ch else (X(np.array(R["tips"][n], float)) if n in R.get("tips", {}) else SJ[n] + unit(SJ[n] - SJ[sp[n]]) * .12)
        for o, p in zip(obs, pts): o.parent = None; o.modifiers.clear(); setco(o, p)
        W = [bone_weights(o, p, {n: SJ[n] for n in order}, ends, lambda n: R["fat"](n) * H_, apart=R.get("apart", False), smooth=R.get("smooth", 14), paint=[(m((p / k + off) @ yaw), bs) for m, bs in R.get("paint", [])]) for o, p in zip(obs, pts)]
    if "pin" in R:          # quivers, buckles, scabbards: one bone each
        for i, o in enumerate(obs):
            isl = islands(o.data); nm, w = W[i]
            for q in np.unique(isl):
                m = isl == q; b = R["pin"](pts[i][m], H_)
                if b in nm: w[m] = 0; w[m, nm.index(b)] = 1
    first = {}
    for b in order: first.setdefault(mp.get(b), b)
    first.pop(None, None)
    say(name, "bones matched", len(first), "of", len(par), "missing", [n for n in par if n not in first][:16], "scale %.3f" % k)
    # ---- turn each limb into our rest pose
    rot, at = {}, {}; nxt = R["next"]; free = R.get("free", [])
    for b in order:
        p = sp[b]; r = rot[p] if p else np.eye(3); at[b] = (at[p] + r @ (SJ[b] - SJ[p])) if p else SJ[b].copy(); t = mp.get(b)
        if t and first.get(t) == b and t not in free:
            c = nxt.get(t); side = R.get("side", {}).get(t)
            if c and c in first:
                d = SJ[first[c]] - SJ[b]; want = J[c] - J[t]
                if side and side[0] in first and side[1] in first: r = frame(want, J[side[1]] - J[side[0]]) @ frame(d, SJ[first[side[1]]] - SJ[first[side[0]]]).T
                else: r = between(r @ d, want) @ r
            if t in R.get("aim", {}): say('   wrist turns %.0f' % math.degrees(math.acos(np.clip(unit(r @ np.array(R['aim'][t][0], float)) @ unit(R['aim'][t][1]), -1, 1)))); r = between(r @ np.array(R["aim"][t][0], float), R["aim"][t][1]) @ r
        rot[b] = r
    amt = R.get("turn", 1.)
    if "grip" in R: b = first["hand_r"]; fist = rot[b] @ (X(np.array(R["grip"][0], float)) - SJ[b])      # from the wrist to the middle of the fist
    out = []
    for (nm, w), p in zip(W, pts):
        w = w / np.maximum(w.sum(1, keepdims=True), 1e-6); q = np.zeros_like(p)
        for i, b in enumerate(nm):
            if b in at: q += w[:, i:i + 1] * ((p - SJ[b]) @ rot[b].T + at[b])
            else: q += w[:, i:i + 1] * p
        out.append(q)
    NJ = {t: at[b] for t, b in first.items()}; low = min(q[:, 2].min() for q in out)
    if "feet" in R:         # stand on these, whatever else hangs lower
        zz = []
        for (nm, w), q in zip(W, out):
            c = [i for i, n in enumerate(nm) if re.search(R["feet"], mp.get(n, ""))]
            if c: m = w[:, c].sum(1) > .6; zz += [q[m][:, 2]] if m.any() else []
        low = np.percentile(np.concatenate(zz), 4)
    lift = np.array([0, 0, -low]); root = "pelvis" if "pelvis" in J else "hips"
    lift[:2] = (J[root] - NJ[root])[:2]; out = [q + lift for q in out]; NJ = {t: v + lift for t, v in NJ.items()}
    # ---- our joints go to theirs; axes stay
    legs = lambda D: D[root][2]; ratio = legs(NJ) / legs(J); new_at = {}
    for n in par:
        p = par[n]; new_at[n] = NJ[n] if n in NJ else (new_at[p] + (J[n] - J[p]) if p else J[n] * 1.)
    for n in par:
        if n in NJ or not par[n]: continue
        up = par[n]; dn = n; chain = [n]
        while up and up not in NJ: chain.insert(0, up); up = par[up]
        while dn and dn not in NJ:
            dn = next((c for c in par if par[c] == dn and (c in NJ or any(par[x] == c for x in par))), None)
            if dn and dn not in NJ: chain.append(dn)
        if up and dn and up not in R.get("stiff", []):
            for i, c in enumerate(chain): new_at[c] = NJ[up] + (NJ[dn] - NJ[up]) * (i + 1) / (len(chain) + 1)
    IM = np.linalg.inv(AM); only(arm); bpy.ops.object.mode_set(mode="EDIT")
    for b in arm.data.edit_bones: b.use_connect = False
    for b in arm.data.edit_bones:
        d = IM[:3, :3] @ (new_at[b.name] - J[b.name]); v = b.tail - b.head; b.head = Vector(IM[:3, :3] @ new_at[b.name] + IM[:3, 3]); b.tail = b.head + v
    bpy.ops.object.mode_set(mode="OBJECT")
    for a in bpy.data.actions:
        for l in a.layers:
            for st in l.strips:
                for cb in st.channelbags:
                    for fc in cb.fcurves:
                        if fc.data_path.endswith("location"):
                            for kp in fc.keyframe_points: kp.co[1] *= ratio; kp.handle_left[1] *= ratio; kp.handle_right[1] *= ratio
    say(name, "leg ratio %.2f (%.2f from %.2f)" % (ratio, legs(NJ), legs(J)), "clips", len(bpy.data.actions))
    # ---- one skin
    for o, q, (nm, w) in zip(obs, out, W):
        o.parent = None; o.modifiers.clear(); setco(o, q); T = {}
        for i, b in enumerate(nm):
            t = b
            while t in sp and t not in mp: t = sp[t]
            t = mp.get(t) or R.get("rest", root); T[t] = T.get(t, 0) + w[:, i]
        o.vertex_groups.clear(); tot = np.maximum(sum(T.values()), 1e-6)
        for t, x in T.items():
            if t not in par: continue
            x = x / tot; g = o.vertex_groups.new(name=t)
            for i in np.where(x > .004)[0]: g.add([int(i)], float(x[i]), "REPLACE")
        if o.data.shape_keys: o.shape_key_clear()
    if "hold" in R:         # a prop the body came with goes into our grip: (object, bone, where along it, which way it points, palm offset)
        pat, bn, u, d, po = R["hold"]
        for o in obs:
            if re.search(pat, o.name):
                Q = take(o); c = Q.mean(0); ax = np.linalg.svd(Q - c, full_matrices=False)[2][0]; s_ = (Q - c) @ ax; ax = ax if s_.max() < -s_.min() else -ax; ax = -ax if R.get("flip") else ax; s_ = (Q - c) @ ax
                g = c + ax * (s_.min() + (s_.max() - s_.min()) * u); setco(o, (Q - g) @ between(ax, d).T + new_at[bn] + np.array(po)); o.vertex_groups.clear(); o.vertex_groups.new(name=bn).add(list(range(len(Q))), 1., "REPLACE")
    if "post" in R: obs = R["post"](obs, arm, new_at, J) or obs
    only(*obs)
    if len(obs) > 1: bpy.ops.object.join()
    body = bpy.context.view_layer.objects.active; body.name = "body"; n0 = sum(len(p.vertices) - 2 for p in body.data.polygons)
    if n0 > R.get("tris", 45000): m = body.modifiers.new("d", "DECIMATE"); m.ratio = R.get("tris", 45000) / n0; bpy.ops.object.modifier_apply(modifier="d")
    if "own" in R: seat = new_at["hand_r"] + (new_at["middle_01_r"] - new_at["hand_r"]) * R.get("fist", .75) - grip - (new_at["hand_r"] - J["hand_r"]); [setco(o, take(o) + seat) for o in arms]
    if "grip" in R: v = J["hand_r"] + fist - gc; v = v - gd * (v @ gd); say(name, "weapon moved", v.round(3)); [setco(o, take(o) + v) for o in arms]
    for o in arms: o.parent = None; hand = [h for h in R["weapon"]]; P = take(o); nm, w = weights(o); o.modifiers.clear(); setco(o, P + sum(w[:, nm.index(h):nm.index(h) + 1] * (new_at[h] - J[h]) for h in hand if h in nm))
    for o in [body] + arms:
        o.parent = arm; o.matrix_world = Matrix(); m = o.modifiers.new("a", "ARMATURE"); m.object = arm
        for v in o.data.vertices: pass
    only(body); bpy.ops.object.vertex_group_limit_total(limit=4); bpy.ops.object.vertex_group_normalize_all(lock_active=False)
    # ---- materials: named for this body, textures no larger than needed
    seen = {}
    for i, m in enumerate(list(body.data.materials) + ([o.data.materials[0] for o in arms] if "own" in R or "grip" in R else [])):
        if not m: continue
        nice = re.sub(r"\W+", "_", m.name.lower()); m.name = f"{name}{R.get('out', '_v3')}_{nice}"; 
        for l in (m.node_tree.links if m.node_tree else []):
            n = l.from_node; b = n
            if n.type != "TEX_IMAGE" or not n.image or n.image.name.startswith("t_"): continue
            to = l.to_socket.name; col = n.image.colorspace_settings.name == "sRGB"; key = n.image.name
            if key not in seen: seen[key] = grade(n, R.get("grade") if col and "Emission" not in to else (R.get("glow") if "Emission" in to else None), R.get("tex", 2048) if len(body.data.materials) < 5 else 1024, col)
            n.image = seen[key]
        p = next((n for n in (m.node_tree.nodes if m.node_tree else []) if n.type == "BSDF_PRINCIPLED"), None)
        if p and R.get("mat"): R["mat"](nice, m, p)
    for o in list(bpy.data.objects):
        if o not in [arm, body] + arms: bpy.data.objects.remove(o)
    arm.data.pose_position = "POSE"; arm.animation_data_create()
    dst = os.path.join(CAST, name + R.get("out", "_v3") + ".glb"); bpy.ops.export_scene.gltf(filepath=dst, export_format="GLB", export_animations=True, export_animation_mode="ACTIONS", export_image_format="JPEG", export_jpeg_quality=88, export_yup=True, **R.get("export", {}), export_tangents=False, export_optimize_animation_size=True, export_force_sampling=True)
    say(name, "DONE tris", sum(len(p.vertices) - 2 for p in body.data.polygons), "mats", len(body.data.materials), "%.1f MB" % (os.path.getsize(dst) / 1e6))
    if shots: preview(name, dst, shots)


def preview(name, f, out, clips=("Fly", "Land", "Bite", "TailSweep", "Breath", "Roar", "Idle", "Walk", "Attack1", "Attack2", "Special", "Stagger", "Death")):
    """A strip of the finished file: each clip near its strike, from the front quarter."""
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=f); s = bpy.context.scene; arm = [o for o in bpy.data.objects if o.type == "ARMATURE"][0]
    for o in bpy.data.objects:
        if o.name.startswith("Ico"): o.hide_render = True
    s.render.engine = "BLENDER_EEVEE"; s.render.resolution_x = 300; s.render.resolution_y = 340; s.render.image_settings.file_format = "JPEG"; s.eevee.taa_render_samples = 8
    w = bpy.data.worlds.new("w"); s.world = w; w.use_nodes = True; bg = w.node_tree.nodes.get("Background") or w.node_tree.nodes.new("ShaderNodeBackground"); bg.inputs[0].default_value = (.45, .5, .6, 1); bg.inputs[1].default_value = .9
    L = bpy.data.objects.new("l", bpy.data.lights.new("l", "SUN")); s.collection.objects.link(L); L.data.energy = 4; L.rotation_euler = (.9, .1, .6)
    ms = [o for o in bpy.data.objects if o.type == "MESH" and not o.name.startswith("Ico")]; H = max((o.matrix_world @ Vector(c)).z for o in ms for c in o.bound_box)
    cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); s.collection.objects.link(cam); s.camera = cam; cam.data.lens = 50; c = Vector((0, 0, H * .48)); d = Vector((.55, FACE_Y, .22)).normalized(); cam.location = c + d * H * 2.5; cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler(); i = 0
    acts = {a.name.split("_Armature")[0]: a for a in bpy.data.actions}
    for t in arm.animation_data.nla_tracks if arm.animation_data else []: t.mute = True
    for n in [x for x in clips if x in acts][:7] + [x for x in acts if x not in clips][:3]:
        a = acts[n]; arm.animation_data.action = a
        try: arm.animation_data.action_slot = a.slots[0]
        except Exception: pass
        fr = {"Idle": .1, "Death": 1., "Walk": .25}.get(n, .45); s.frame_set(int(a.frame_range[0] + (a.frame_range[1] - a.frame_range[0]) * fr)); s.render.filepath = f"{out}/{name}_{i}.jpg"; bpy.ops.render.render(write_still=True); i += 1
FACE_Y = 1.

if __name__ == "__main__":
    a = sys.argv[sys.argv.index("--") + 1:]; from recipes import RECIPES
    import traceback
    for n in a[0].split(","):
        try: refit(n, RECIPES[n], a[1] if len(a) > 1 else None)
        except Exception: traceback.print_exc(); say(n, "FAILED")
