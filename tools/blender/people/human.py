"""Builds anatomically modelled humans from the MakeHuman base mesh (CC0: base mesh, shape targets, rig, weights).
Pure data reading: the MPFB add-on itself is not needed. Metres, Z up, facing -Y (so +Z in glTF)."""
import bpy, json, gzip, os, re
import numpy as np
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
MH = os.environ.get("MAKEHUMAN_DIR", os.path.normpath(os.path.join(HERE, "../../../../megascans_inbox/makehuman")))
D = MH + "/mpfb2-latest/mpfb/data"
SYS = MH + "/makehuman_system_assets_cc0"


def conv(a):
    a = np.asarray(a, float)
    return np.stack([a[..., 0], -a[..., 2], a[..., 1]], -1) * 0.1


def read_obj(path):
    v, vt, faces, fuv, grp, g = [], [], [], [], [], ""
    for l in open(path, encoding="utf-8", errors="ignore"):
        p = l.split()
        if not p: continue
        if p[0] == "v": v.append([float(x) for x in p[1:4]])
        elif p[0] == "vt": vt.append([float(x) for x in p[1:3]])
        elif p[0] == "g": g = p[1] if len(p) > 1 else ""
        elif p[0] == "f":
            q = [x.split("/") for x in p[1:]]
            faces.append([int(x[0]) - 1 for x in q]); grp.append(g)
            fuv.append([int(x[1]) - 1 if len(x) > 1 and x[1] else 0 for x in q])
    return np.array(v), np.array(vt), faces, fuv, grp


class Human:
    def __init__(self, macros, details=None):
        """macros: {target path under targets/ (no extension): weight}; details likewise, 'l-'/'r-' pairs by '*-'."""
        self.raw, self.vt, self.faces, self.fuv, self.grp = read_obj(D + "/3dobjs/base.obj")
        for name, w in list(macros.items()) + list((details or {}).items()):
            for n in ([name.replace("*-", "l-"), name.replace("*-", "r-")] if "*-" in name else [name]):
                self.target(n, w)
        self.groups = {}
        for k, rng in json.load(open(D + "/mesh_metadata/basemesh_vertex_groups.json")).items():
            ids = []
            for a, b in rng: ids += range(a, b + 1)
            self.groups[k] = np.array(ids)
        self.ground = self.raw[self.groups["joint-ground"]].mean(0)[1]
        self.weights = {k: np.array(v) for k, v in json.load(open(D + "/rigs/standard/weights.game_engine.json"))["weights"].items() if v}
        self.rig = json.load(open(D + "/rigs/standard/rig.game_engine.json"))

    def target(self, name, w):
        for l in gzip.open(f"{D}/targets/{name}.target.gz", "rt"):
            if l[0] == "#" or not l.strip(): continue
            i, x, y, z = l.split()
            self.raw[int(i)] += np.array([float(x), float(y), float(z)]) * w

    def co(self):
        r = self.raw.copy(); r[:, 1] -= self.ground
        return conv(r)

    def joint(self, name):
        return Vector(self.co()[self.groups[name]].mean(0))

    def weight_table(self):
        """verts x bones, normalised."""
        names = sorted(self.weights)
        W = np.zeros((len(self.raw), len(names)))
        for j, n in enumerate(names):
            a = self.weights[n]; W[a[:, 0].astype(int), j] = a[:, 1]
        s = W.sum(1, keepdims=True); s[s == 0] = 1
        return names, W / s

    def fit(self, mhclo):
        """Vertices of a MakeHuman clothing/hair/eye item fitted on this body, with the body verts they follow."""
        base = os.path.dirname(mhclo); sc = {}; rows = []; on = False; obj = None
        for l in open(mhclo, encoding="utf-8", errors="ignore"):
            p = l.split()
            if not p or l[0] == "#": continue
            if p[0] == "obj_file": obj = " ".join(p[1:])
            elif p[0] in ("x_scale", "y_scale", "z_scale"): sc[p[0][0]] = (int(p[1]), int(p[2]), float(p[3]))
            elif p[0] == "verts": on = True
            elif on and re.match(r"^-?\d+$", p[0]) and len(p) in (1, 6, 9): rows.append([float(x) for x in p])
            elif on and rows: on = False
        k = np.ones(3)
        for i, a in enumerate("xyz"):
            if a in sc: k[i] = abs(self.raw[sc[a][0]][i] - self.raw[sc[a][1]][i]) / sc[a][2]
        out, tie = [], []
        for r in rows:
            if len(r) == 1: out.append(self.raw[int(r[0])]); tie.append(int(r[0])); continue
            q = self.raw[int(r[0])] * r[3] + self.raw[int(r[1])] * r[4] + self.raw[int(r[2])] * r[5]
            out.append(q + (np.array(r[6:9]) * k if len(r) == 9 else 0)); tie.append(int(r[int(np.argmax(r[3:6]))]))
        out = np.array(out); out[:, 1] -= self.ground
        _, vt, faces, fuv, _ = read_obj(os.path.join(base, obj))
        return conv(out), vt, faces, fuv, tie

    def armature(self, name="Armature"):
        co = self.co(); arm = bpy.data.armatures.new(name); ob = bpy.data.objects.new(name, arm)
        bpy.context.collection.objects.link(ob); bpy.context.view_layer.objects.active = ob
        bpy.ops.object.mode_set(mode="EDIT")
        def at(d):
            s = d.get("strategy")
            if s == "CUBE": return Vector(co[self.groups[d["cube_name"]]].mean(0))
            if s == "VERTEX": return Vector(co[d["vertex_index"]])
            if s == "MEAN": return Vector(co[d["vertex_indices"]].mean(0))
            return Vector(d["default_position"])
        for n, b in self.rig.items():
            e = arm.edit_bones.new(n); e.head = at(b["head"]); e.tail = at(b["tail"]); e.roll = b["roll"]
            if (e.tail - e.head).length < 0.005: e.tail = e.head + Vector((0, 0, 0.05))
        for n, b in self.rig.items():
            if b["parent"]: arm.edit_bones[n].parent = arm.edit_bones[b["parent"]]
        bpy.ops.object.mode_set(mode="OBJECT")
        return ob


def mesh(name, co, faces, vt=None, fuv=None, mat=None, smooth=True):
    """Object from arrays; unused vertices dropped. Returns (object, old index per new vertex)."""
    used = sorted({i for f in faces for i in f}); m = {o: n for n, o in enumerate(used)}
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(co[i]) for i in used], [], [[m[i] for i in f] for f in faces])
    if vt is not None:
        uv = me.uv_layers.new(name="UVMap").data; k = 0
        for f in fuv:
            for t in f: uv[k].uv = vt[t]; k += 1
    me.update()
    if smooth: me.polygons.foreach_set("use_smooth", [True] * len(me.polygons))
    ob = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(ob)
    if mat: me.materials.append(mat)
    return ob, used


def skin(ob, names, W, arm=None):
    """W: per vertex of ob, columns = names. Keeps the four strongest, as games do."""
    W = W.copy(); lo = np.sort(W, 1)[:, -4][:, None]; W[W < lo] = 0; W /= np.maximum(W.sum(1, keepdims=True), 1e-9)
    for j, n in enumerate(names):
        ids = np.nonzero(W[:, j] > 0.003)[0]
        if len(ids) == 0: continue
        g = ob.vertex_groups.new(name=n)
        for i in ids: g.add([int(i)], float(W[i, j]), "REPLACE")
    if arm:
        ob.parent = arm; m = ob.modifiers.new("Armature", "ARMATURE"); m.object = arm
