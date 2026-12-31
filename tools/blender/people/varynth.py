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
# blade: x across, z flat normal. Broad at the guard, drawn in, swelling again before a long point; one old bite out of the edge.
def half(t):
    w = .0300 * (1 - .20 * ss(0, .34, t) + .15 * ss(.36, .70, t)) * (1 if t < .74 else max(0, 1 - ((t - .74) / .26) ** 1.55)); w *= 1 + .12 * math.exp(-(t / .030) ** 2); th = .0050 * (1 - .50 * t) * (1 if t < .92 else max(.05, 1 - (t - .92) / .08 * .9)); f = 1 - ss(.50, .56, t); return float(w), float(th), float(f)
def bite(t): return .0052 * max(0, 1 - abs(t - .452) / .0085) ** .7 + .0022 * max(0, 1 - abs(t - .585) / .005) + .0016 * max(0, 1 - abs(t - .31) / .005)
CELL = .100; rows = []; Y = np.unique(np.round(np.concatenate([np.arange(0, .66, CELL / 8), np.linspace(.66, L, 26), (.452 + np.array([-.0086, -.005, -.002, 0, .003, .006, .0086])) * L, (.585 + np.array([-.0052, 0, .0052])) * L, (.31 + np.array([-.0052, 0, .0052])) * L]), 5)); T = Y / L
for t in T:
    w, th, f = half(t); y = GUARD + L * t; lip = min(w * .40, .0100); fl = lip * .74; wl = max(w - bite(t), w * .3); top = [(-wl, 0), (-min(w * .90, wl * .97), th * .18), (-lip * 1.35, th), (-lip, th), (-fl, th * (1 - .62 * f)), (0, th * (1 - .66 * f)), (fl, th * (1 - .62 * f)), (lip, th), (lip * 1.35, th), (w * .90, th * .18), (w, 0)]
    rows.append([(x, y, z) for x, z in top] + [(x, y, -z) for x, z in top[::-1][1:-1]])
bl = out_(G_(rows, True), np.array([0, .5, 0])); parts["blade"] = (bl, "edge_steel"); n = len(rows[0]); tt = np.repeat(T, n); yy = tt * L; w_ = np.array([half(t)[0] for t in tt]); EDGE = {"blade": np.maximum(0, w_ - np.abs(bl.P[:, 0])) / .03}
# letters cut upright into the fuller, one under another, at their true shape
k = np.abs(((yy / CELL) % 2) - 1); a, b_ = OUV("rune", .5 + bl.P[:, 0] / CELL * .95, k); off = (tt > .53) | (np.abs(bl.P[:, 0]) > .0104); a = np.where(off, OUV("rune", 0 * a + .34, k)[0], a); ORN["blade"] = np.stack([a, b_], 1)
# ricasso collar
parts["collar"] = (out_(G_([[(math.cos(q) * (.031 - .006 * v) , .100 + .040 * v - .012 * abs(math.cos(q)) * v, math.sin(q) * (.0115 - .004 * v)) for q in np.linspace(0, 2 * math.pi, 28, endpoint=False)] for v in (0, .1, .5, .9, 1.)], True), np.array([0, .12, 0])), "blacksteel")
# guard: a plain heavy cross, bent toward the blade. The left arm was broken off long ago and never mended.
def quillon(s, reach, dy, broken):
    R = []
    for i in range(20):
        t = i / 19; x = .004 + (reach - .004) * t; yc = .094 + dy * t ** 1.8; hh = .0098 * (1 - .34 * t) + (0 if broken else .0052 * math.exp(-((t - .93) / .09) ** 2)); tz = .0082 * (1 - .30 * t) + (0 if broken else .0016 * math.exp(-((t - .93) / .09) ** 2)); 
        if not broken and i == 19: hh *= .55; tz *= .55
        R.append([(s * (x + ((.0065 * math.sin(q * 2 + .7) + .0030 * math.sin(q * 5)) if broken and i > 16 else 0)), yc + hh * math.copysign(abs(math.cos(q)) ** .8, math.cos(q)), tz * math.copysign(abs(math.sin(q)) ** .8, math.sin(q))) for q in np.linspace(0, 2 * math.pi, 18, endpoint=False)])
    g = G_(R, True); g.faces += [list(range(18))[::-1], list(range(19 * 18, 20 * 18))]; return out_(Shell(g.P, g.W, g.faces), np.array([s * reach / 2, .096, 0]))
parts["quillon_r"] = (quillon(1, .124, .030, False), "blacksteel"); parts["quillon_l"] = (quillon(-1, .058, .008, True), "blacksteel")
for z in (-1, 1):
    Z = np.array([0, 0, float(z)]); R = []
    for i in range(16):      # langets: tongues of steel that run up over the shoulder of the blade
        t = i / 15; wx = .0150 * (1 - .15 * t) * (1 if t < .62 else max(.03, 1 - ((t - .62) / .38) ** 1.4)); y = .080 + .098 * t; R.append([(x * wx, y, z * (.0068 + (.0032 - .0012 * t) * (1 - abs(x) ** 3))) for x in np.linspace(-1, 1, 9)])
    lg = out_(G_(R), np.array([0, .12, 0])); parts[f"langet{z}"] = (lg.thick(.0022), "blacksteel")
    c = np.array([0, .094, z * .0102]); parts[f"bossm{z}"] = (star7(c, Z, np.array([0, 1., 0]), .0125, W1, .0020), "bronze")
# grip: leather over cord, waisted, with a bronze ring at each end
R = []
for i in range(70):
    t = i / 69; y = .072 - .180 * t; r = .0138 + .0022 * math.sin(math.pi * t) - .0012 * t
    R.append([(math.cos(q) * (r * 1.12 + .0011 * math.sin(q * 1 + t * 78)), y, math.sin(q) * (r * .92 + .0011 * math.sin(q * 1 + t * 78))) for q in np.linspace(0, 2 * math.pi, 20, endpoint=False)])
parts["grip"] = (out_(G_(R, True), np.array([0, -.018, 0])), "leather_black")
for i, (y, r) in enumerate(((.074, .0185), (-.020, .0172), (-.106, .0165))):
    A = np.linspace(0, 2 * math.pi, 28, endpoint=False); parts[f"ring{i}"] = (flip(ring_mesh([np.array([math.cos(q) * r, y, math.sin(q) * r * .86]) for q in A], [np.array([0, 1., 0])] * 28, [np.array([math.cos(q), 0, math.sin(q)]) for q in A], [(.0032 * math.cos(b), .0044 * math.sin(b)) for b in np.linspace(0, 2 * math.pi, 8, endpoint=False)], np.ones((28, 1)))), "bronze")
# pommel: eight-sided, waisted, ending in a point; a dark stone in each face
prof = [(-.108, .0120), (-.114, .0190), (-.124, .0255), (-.137, .0265), (-.147, .0205), (-.154, .0105), (-.160, .0060), (-.168, .0012)]
R = [[(math.cos(q) * r, y, math.sin(q) * r * .82) for q in np.linspace(0, 2 * math.pi, 8, endpoint=False) + math.pi / 8] for y, r in prof]
P = out_(G_(R, True), np.array([0, -.135, 0])); parts["pommel"] = (P, "wornsteel")
for z in (-1, 1): parts[f"stone{z}"] = (dome(np.array([0, -.131, z * .0195]), np.array([1., 0, 0]), np.array([0, 1., 0]) * z, np.array([0, 0, float(z)]), .0088, .0045, W1, 16, 4), "voidstone")
surfaces.SURF["edge_steel"] = dict(a=(.150, .150, .156), b=(.062, .061, .066), r=.36, m=1, wear=(.62, .62, .63), w=.55, cutdark=1, glow=("orn", (.42, .12, .95))); surfaces.SURF["voidstone"] = dict(a=(.030, .010, .055), b=(.012, .004, .022), r=.12, glow=("all", (.10, .02, .22)))

def scabbard():
    p = {}; ys = np.linspace(GUARD + .006, TIP + .022, 46); ws = np.maximum.accumulate(np.array([half(min(1, max(0, (y - GUARD) / L)))[0] for y in ys])[::-1])[::-1] + .0052; hs = np.array([half(min(1, max(0, (y - GUARD) / L)))[1] for y in ys]) + .0066
    ws = np.maximum(ws, .0125); ws = np.where(ys > TIP - .05, ws * np.clip((ys[-1] - ys) / .060, .16, 1) ** .42, ws); ring = lambda y, w, h: [(math.cos(q) * w, y, math.copysign(abs(math.sin(q)) ** .85, math.sin(q)) * h) for q in np.linspace(0, 2 * math.pi, 26, endpoint=False)]
    def tube(y0, y1, up, rim=0., n=12):
        Y = np.linspace(y0, y1, n); s = out_(G_([ring(y, np.interp(y, ys, ws) + up + rim * (max(0, 1 - (y - y0) / .004) + max(0, 1 - (y1 - y) / .004)), np.interp(y, ys, hs) + up + rim * (max(0, 1 - (y - y0) / .004) + max(0, 1 - (y1 - y) / .004))) for y in Y], True), np.array([0, (y0 + y1) / 2, 0])); return s
    b = tube(ys[0], ys[-1], 0, 0, 46); b.faces += [list(range(45 * 26, 46 * 26))]; p["body"] = (b, "leather_black"); p["locket"] = (tube(ys[0] - .004, ys[0] + .062, .0022, .0014, 16).thick(.002), "blacksteel"); c = tube(TIP - .100, ys[-1] + .001, .0022, .0, 20); p["chape"] = (c, "blacksteel"); p["chape_rim"] = (tube(TIP - .104, TIP - .094, .0036, 0, 4).thick(.0015), "bronze"); p["locket_rim"] = (tube(ys[0] + .058, ys[0] + .067, .0036, 0, 4).thick(.0015), "bronze")
    for j, y in enumerate((ys[0] + .105, ys[0] + .245)):
        p[f"band{j}"] = (tube(y, y + .020, .0026, .0006, 6).thick(.002), "leather_brown"); A = np.linspace(0, 2 * math.pi, 22, endpoint=False); cc = np.array([-(np.interp(y, ys, ws) + .013), y + .010, 0]); p[f"ring{j}"] = (flip(ring_mesh([cc + np.array([math.cos(q) * .010, math.sin(q) * .010, 0]) for q in A], [np.array([0, 0, 1.])] * 22, [np.array([math.cos(q), math.sin(q), 0]) for q in A], [(.0020 * math.cos(b_), .0020 * math.sin(b_)) for b_ in np.linspace(0, 2 * math.pi, 8, endpoint=False)], np.ones((22, 1)))), "blacksteel")
        ln = (.075, .175)[j]; x0 = cc[0] - .008; up = np.array([-.75, -.66, 0]); sd = np.array([-.66, .75, 0]); R = [[np.array([x0, cc[1], 0]) + up * ln * t + sd * w_ + np.array([0, 0, -.010 * t]) for w_ in (-.010, -.0088, 0, .0088, .010)] for t in np.linspace(0, 1, 8)]; p[f"hanger{j}"] = (out_(G_(R), np.array([0, 0, -1.])).thick(.003), "leather_brown")      # up to the belt
    for z in (-1, 1): p[f"mark{z}"] = (star7(np.array([0, ys[0] + .030, z * (np.interp(ys[0] + .03, ys, hs) + .0036)]), np.array([0, 0, float(z)]), np.array([0, -1., 0]), .013, W1, .0016), "bronze")
    return p
WHAT = [("varynth", "Varynth", parts)] if "scabbard" not in sys.argv else [("scabbard", "Scabbard", scabbard())]
TAG, NAME_, parts = WHAT[0]
mats = {k: surfaces.make(k) for k in surfaces.SURF}; obs = []; FLAT = ("blade", "pommel")
for nme, (s, m) in parts.items():
    ob, used = mesh(nme, s.P, s.faces, mat=mats[m], smooth=nme not in ("pommel",)); O = ORN.get(nme); O = np.zeros((len(s.P), 2)) if O is None else O
    for q, k in enumerate(("ou", "ov")): at = ob.data.attributes.new(k, "FLOAT", "POINT"); at.data.foreach_set("value", O[used][:, q].astype(np.float32))
    at = ob.data.attributes.new("edge", "FLOAT", "POINT"); at.data.foreach_set("value", (EDGE[nme][used] if nme in EDGE else np.full(len(used), 9.)).astype(np.float32)); obs.append(ob)
bpy.ops.object.select_all(action="DESELECT")
for o in obs: o.select_set(True)
bpy.context.view_layer.objects.active = obs[0]; bpy.ops.object.join(); ob = bpy.context.object; ob.name = NAME_
bpy.ops.object.shade_auto_smooth(angle=math.radians(28)) if hasattr(bpy.ops.object, "shade_auto_smooth") else None
for md in list(ob.modifiers): bpy.ops.object.modifier_apply(modifier=md.name)
bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.mesh.quads_convert_to_tris(); bpy.ops.uv.smart_project(angle_limit=math.radians(50), island_margin=.003); bpy.ops.object.mode_set(mode="OBJECT")
sc = bpy.context.scene; sc.render.engine = "CYCLES"; sc.cycles.samples = 16; pr = bpy.context.preferences.addons["cycles"].preferences; pr.compute_device_type = "CUDA"; pr.get_devices()
for dv in pr.devices: dv.use = dv.type == "CUDA"
sc.cycles.device = "GPU"
from bake import bake, final
im = bake([ob], TAG, TEX, OUT, emit="ou" if TAG == "varynth" else None); m = final(TAG, im); ob.data.materials.clear(); ob.data.materials.append(m); ob.data.polygons.foreach_set("material_index", [0] * len(ob.data.polygons))
print("VARYNTH tris", len(ob.data.polygons), "length", ob.dimensions); bpy.ops.file.pack_all(); bpy.ops.wm.save_as_mainfile(filepath=OUT + f"/{TAG}.blend"); ob.select_set(True); bpy.ops.export_scene.gltf(filepath=OUT + f"/{TAG}.glb", use_selection=True, export_format="GLB", export_yup=True, export_tangents=True); print("VARYNTH DONE")
