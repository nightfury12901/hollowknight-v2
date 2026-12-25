"""Varynth, Kael's sword: hollow-ground blade with a rune-cut fuller, a guard of folded wings, leather grip, faceted pommel.
blender -b --factory-startup --python varynth.py -- <texture size> <out dir>.  Hand at the origin, blade along +Y in Blender (-Z in Godot)."""
import sys, os, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy; bpy.ops.wm.read_factory_settings(use_empty=True)
from kael_outfit import grid, flip, dome, box, ring_mesh, star7, join
from garments import *; from ornament import uv as OUV; import surfaces
from human import mesh
TEX, OUT = int(sys.argv[-2]), os.path.abspath(sys.argv[-1]); os.makedirs(OUT, exist_ok=True)
W1 = np.ones(1); parts = {}; ORN = {}
def G_(P, closed=False): P = np.array(P); return grid(P, np.ones(P.shape[:2] + (1,)), closed)
def out_(s, c): return s if (s.N * (s.P - c)).sum() > 0 else flip(s)
GUARD, TIP = .112, .985; L = TIP - GUARD      # metres from the hand
# blade: x across, z flat normal. Section: edge, bevel shoulder, fuller lip, fuller floor, mirrored
def half(t):
    w = .0265 * (1 - .30 * t) * (1 if t < .86 else max(0, 1 - ((t - .86) / .14)) ** .62); w *= 1 + .10 * math.exp(-(t / .035) ** 2); th = .0042 * (1 - .45 * t) * (1 if t < .9 else max(.05, 1 - (t - .9) / .1 * .9)); f = 1 - ss(.60, .70, t); return w, th, float(f)
rows = []; T = np.concatenate([np.linspace(0, .86, 60), np.linspace(.87, 1, 24)])
for t in T:
    w, th, f = half(t); y = GUARD + L * t; lip = w * .36; fl = w * .25; top = [(-w, 0), (-w * .93, th * .16), (-lip * 1.35, th), (-lip, th), (-fl, th * (1 - .62 * f)), (0, th * (1 - .66 * f)), (fl, th * (1 - .62 * f)), (lip, th), (lip * 1.35, th), (w * .93, th * .16), (w, 0)]
    rows.append([(x, y, z) for x, z in top] + [(x, y, -z) for x, z in top[::-1][1:-1]])
bl = out_(G_(rows, True), np.array([0, .5, 0])); parts["blade"] = (bl, "edge_steel")
n = len(rows[0]); u = bl.P[:, 0]; inn = np.tile(np.isin(np.arange(n), [4, 5, 6, 14, 15, 16]), len(rows)); tt = np.repeat(T, n); w_ = np.array([half(t)[0] for t in tt]); a, b_ = OUV("rune", .5 + .16 * np.clip(bl.P[:, 0] / np.maximum(w_ * .25, 1e-4), -1, 1), (tt * 1.62 + .02) % 1.0); 
k = np.abs(((tt * 2.0 + .04) % 2) - 1); a, b_ = OUV("rune", .5 + .17 * bl.P[:, 0] / np.maximum(w_ * .25, 1e-4) * .9, k); a = np.where(tt < .62, a, OUV("rune", 0 * a + .34, k)[0]); ORN["blade"] = np.stack([a, b_], 1)
# ricasso collar
parts["collar"] = (out_(G_([[(math.cos(q) * (.031 - .006 * v) , .100 + .040 * v - .012 * abs(math.cos(q)) * v, math.sin(q) * (.0115 - .004 * v)) for q in np.linspace(0, 2 * math.pi, 28, endpoint=False)] for v in (0, .1, .5, .9, 1.)], True), np.array([0, .12, 0])), "blacksteel")
# guard: two folded wings, each of three layered feathers sweeping toward the blade, off a central boss
def feather(s, x0, x1, y0, dy, h0, h1, th, lift):
    R = []
    for i in range(18):
        t = i / 17; x = x0 + (x1 - x0) * t; yc = y0 + dy * t ** 1.7; hh = (h0 + (h1 - h0) * t) * (1 - t ** 5) + .0006; tz = (th * (1 - .55 * t) + .0006); R.append([(s * x, yc + hh * math.cos(q) * (1.25 if math.cos(q) > 0 else .8), lift + tz * math.copysign(abs(math.sin(q)) ** 1.25, math.sin(q))) for q in np.linspace(0, 2 * math.pi, 16, endpoint=False)])
    g = G_(R, True); g.faces += [list(range(16))[::-1], list(range(17 * 16, 18 * 16))]; c = np.array([s * (x0 + x1) / 2, y0 + dy * .3, lift]); return out_(Shell(g.P, g.W, g.faces), c)
for s in (-1, 1):
    parts[f"wing{s}a"] = (feather(s, .006, .118, .094, .046, .0125, .0050, .0088, 0), "blacksteel")
    for z in (-1, 1):
        parts[f"wing{s}{z}b"] = (feather(s, .008, .088, .087, .024, .0085, .0040, .0050, z * .0062), "steel"); parts[f"wing{s}{z}c"] = (feather(s, .008, .060, .080, .008, .0062, .0035, .0042, z * .0082), "bronze")
for z in (-1, 1):
    Z = np.array([0, 0, float(z)]); c = np.array([0, .092, z * .0088]); parts[f"boss{z}"] = (dome(c, np.array([1., 0, 0]), np.array([0, 1., 0]) * z, Z, .0205, .0068, W1, 28, 5), "blacksteel"); parts[f"bossm{z}"] = (star7(c + Z * .0064, Z, np.array([0, 1., 0]), .0150, W1, .0022), "bronze")
# grip: leather over cord, waisted, with a bronze ring at each end
R = []
for i in range(70):
    t = i / 69; y = .072 - .180 * t; r = .0138 + .0022 * math.sin(math.pi * t) - .0012 * t
    R.append([(math.cos(q) * (r * 1.12 + .0011 * math.sin(q * 1 + t * 78)), y, math.sin(q) * (r * .92 + .0011 * math.sin(q * 1 + t * 78))) for q in np.linspace(0, 2 * math.pi, 20, endpoint=False)])
parts["grip"] = (out_(G_(R, True), np.array([0, -.018, 0])), "leather_brown")
for i, (y, r) in enumerate(((.074, .0185), (-.020, .0172), (-.106, .0165))):
    A = np.linspace(0, 2 * math.pi, 28, endpoint=False); parts[f"ring{i}"] = (flip(ring_mesh([np.array([math.cos(q) * r, y, math.sin(q) * r * .86]) for q in A], [np.array([0, 1., 0])] * 28, [np.array([math.cos(q), 0, math.sin(q)]) for q in A], [(.0032 * math.cos(b), .0044 * math.sin(b)) for b in np.linspace(0, 2 * math.pi, 8, endpoint=False)], np.ones((28, 1)))), "bronze")
# pommel: eight-sided, waisted, ending in a point; a dark stone in each face
prof = [(-.108, .0120), (-.114, .0190), (-.124, .0255), (-.137, .0265), (-.147, .0205), (-.154, .0105), (-.160, .0060), (-.168, .0012)]
R = [[(math.cos(q) * r, y, math.sin(q) * r * .82) for q in np.linspace(0, 2 * math.pi, 8, endpoint=False) + math.pi / 8] for y, r in prof]
P = out_(G_(R, True), np.array([0, -.135, 0])); parts["pommel"] = (P, "steel")
for z in (-1, 1): parts[f"stone{z}"] = (dome(np.array([0, -.131, z * .0195]), np.array([1., 0, 0]), np.array([0, 1., 0]) * z, np.array([0, 0, float(z)]), .0088, .0045, W1, 16, 4), "voidstone")
surfaces.SURF["edge_steel"] = dict(a=(.40, .41, .44), b=(.24, .245, .27), r=.27, m=1, wear=(.82, .83, .86), w=.9, glow=("orn", (.42, .12, .95))); surfaces.SURF["voidstone"] = dict(a=(.030, .010, .055), b=(.012, .004, .022), r=.12, glow=("all", (.10, .02, .22)))
mats = {k: surfaces.make(k) for k in surfaces.SURF}; obs = []; FLAT = ("blade", "pommel")
for nme, (s, m) in parts.items():
    ob, used = mesh(nme, s.P, s.faces, mat=mats[m], smooth=nme not in ("pommel",)); O = ORN.get(nme); O = np.zeros((len(s.P), 2)) if O is None else O
    for q, k in enumerate(("ou", "ov")): at = ob.data.attributes.new(k, "FLOAT", "POINT"); at.data.foreach_set("value", O[used][:, q].astype(np.float32))
    at = ob.data.attributes.new("edge", "FLOAT", "POINT"); at.data.foreach_set("value", np.full(len(used), 9., np.float32)); obs.append(ob)
bpy.ops.object.select_all(action="DESELECT")
for o in obs: o.select_set(True)
bpy.context.view_layer.objects.active = obs[0]; bpy.ops.object.join(); ob = bpy.context.object; ob.name = "Varynth"
bpy.ops.object.shade_auto_smooth(angle=math.radians(28)) if hasattr(bpy.ops.object, "shade_auto_smooth") else None
for md in list(ob.modifiers): bpy.ops.object.modifier_apply(modifier=md.name)
bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.mesh.quads_convert_to_tris(); bpy.ops.uv.smart_project(angle_limit=math.radians(50), island_margin=.003); bpy.ops.object.mode_set(mode="OBJECT")
sc = bpy.context.scene; sc.render.engine = "CYCLES"; sc.cycles.samples = 16; pr = bpy.context.preferences.addons["cycles"].preferences; pr.compute_device_type = "CUDA"; pr.get_devices()
for dv in pr.devices: dv.use = dv.type == "CUDA"
sc.cycles.device = "GPU"
from bake import bake, final
im = bake([ob], "varynth", TEX, OUT, emit="ou"); m = final("varynth", im); ob.data.materials.clear(); ob.data.materials.append(m); ob.data.polygons.foreach_set("material_index", [0] * len(ob.data.polygons))
print("VARYNTH tris", len(ob.data.polygons), "length", ob.dimensions); bpy.ops.file.pack_all(); bpy.ops.wm.save_as_mainfile(filepath=OUT + "/varynth.blend"); ob.select_set(True); bpy.ops.export_scene.gltf(filepath=OUT + "/varynth.glb", use_selection=True, export_format="GLB", export_yup=True, export_tangents=True); print("VARYNTH DONE")
