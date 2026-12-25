"""Bakes tile-ready rock sheets from our scanned Megascans cliffs: each cliff is photographed straight on
(orthographic) as colour, normal and depth; make_rock_tiles.py then makes them seamless.

  blender -b --factory-startup --python tools/aetherion/bake_rock_scans.py -- <out_dir> <px> [id:yaw:x0:y0:size ...]
With no region given it renders every side small, for choosing."""
import math, os, sys
import bpy
from mathutils import Vector
args = sys.argv[sys.argv.index("--") + 1:]
out, px, jobs = args[0], int(args[1]), args[2:]
ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
IDS = ["massive_nordic_coastal_cliff", "granite_cliff", "large_coastal_cliff", "coastal_cliff_pillar"]

def scene_for(cid):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=os.path.join(ROOT, "assets", "megascans", "sanctuary", cid + ".glb"))
    s = bpy.context.scene
    s.render.engine = "CYCLES"; s.cycles.samples = 4; s.cycles.use_denoising = False
    s.view_settings.view_transform = "Raw"; s.render.image_settings.file_format = "PNG"; s.render.image_settings.color_depth = "16"
    s.render.film_transparent = True
    obs = sorted([o for o in s.objects if o.type == "MESH"], key=lambda o: -len(o.data.polygons))
    for o in obs[1:]: bpy.data.objects.remove(o)      # lower detail copies lie in the same place
    obs = obs[:1]
    lo = Vector((1e9,) * 3); hi = Vector((-1e9,) * 3)
    for o in obs:
        for c in o.bound_box:
            w = o.matrix_world @ Vector(c); lo = Vector(map(min, lo, w)); hi = Vector(map(max, hi, w))
    return s, obs, lo, hi

def shade(obs, mode, near, far, basis):
    for o in obs:
        for sl in o.material_slots:
            m = sl.material; nt = m.node_tree
            bs = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
            ou = next(n for n in nt.nodes if n.type == "OUTPUT_MATERIAL")
            for n in [n for n in nt.nodes if n.name.startswith("bake_")]: nt.nodes.remove(n)
            em = nt.nodes.new("ShaderNodeEmission"); em.name = "bake_em"
            if mode == "alb":
                src = bs.inputs["Base Color"].links[0].from_socket
                g = nt.nodes.new("ShaderNodeGamma"); g.name = "bake_g"; g.inputs[1].default_value = 1 / 2.2
                nt.links.new(src, g.inputs[0]); nt.links.new(g.outputs[0], em.inputs[0])
            elif mode == "nrm":
                src = bs.inputs["Normal"].links[0].from_socket if bs.inputs["Normal"].links else nt.nodes.new("ShaderNodeNewGeometry").outputs["Normal"]
                comb = nt.nodes.new("ShaderNodeCombineXYZ"); comb.name = "bake_c"
                for i, ax in enumerate(basis):
                    d = nt.nodes.new("ShaderNodeVectorMath"); d.name = "bake_d%d" % i; d.operation = "DOT_PRODUCT"; d.inputs[1].default_value = ax
                    nt.links.new(src, d.inputs[0])
                    a = nt.nodes.new("ShaderNodeMath"); a.name = "bake_a%d" % i; a.operation = "MULTIPLY_ADD"; a.inputs[1].default_value = .5; a.inputs[2].default_value = .5
                    nt.links.new(d.outputs["Value"], a.inputs[0]); nt.links.new(a.outputs[0], comb.inputs[i])
                nt.links.new(comb.outputs[0], em.inputs[0])
            else:
                geo = nt.nodes.new("ShaderNodeNewGeometry"); geo.name = "bake_geo"
                d = nt.nodes.new("ShaderNodeVectorMath"); d.name = "bake_d"; d.operation = "DOT_PRODUCT"; d.inputs[1].default_value = basis[2]
                nt.links.new(geo.outputs["Position"], d.inputs[0])
                r = nt.nodes.new("ShaderNodeMapRange"); r.name = "bake_r"; r.inputs[1].default_value = near; r.inputs[2].default_value = far
                nt.links.new(d.outputs["Value"], r.inputs[0]); nt.links.new(r.outputs[0], em.inputs[0])
            nt.links.new(em.outputs[0], ou.inputs[0])

def shoot(s, obs, yaw, cx, cz, size, w, h, name, modes, lo, hi):
    a = math.radians(yaw); f = Vector((math.sin(a), math.cos(a), 0))        # looks along f
    right = Vector((f.y, -f.x, 0)); back = -f
    c = (lo + hi) / 2; pos = right * cx + Vector((0, 0, cz)) + f * (c.dot(f) - 60) + right * c.dot(right)
    cam = bpy.data.cameras.new("c"); co = bpy.data.objects.new("c", cam); s.collection.objects.link(co); s.camera = co
    cam.type = "ORTHO"; cam.ortho_scale = size; cam.clip_end = 200
    co.location = pos; co.rotation_euler = f.to_track_quat("-Z", "Y").to_euler()
    s.render.resolution_x = w; s.render.resolution_y = h
    ds = [Vector(k).dot(back) for k in ((lo.x, lo.y, 0), (hi.x, lo.y, 0), (lo.x, hi.y, 0), (hi.x, hi.y, 0))]
    for m in modes:
        shade(obs, m, min(ds), max(ds), (right, Vector((0, 0, 1)), back))
        s.render.filepath = os.path.join(out, name + "_" + m + ".png"); bpy.ops.render.render(write_still=True)

if jobs:
    for j in jobs:
        cid, yaw, x, z, size, name = j.split(":")
        s, obs, lo, hi = scene_for(cid)
        shoot(s, obs, float(yaw), float(x), float(z), float(size), px, px, name, ["alb", "nrm", "dep"], lo, hi)
else:
    for cid in IDS:
        s, obs, lo, hi = scene_for(cid); z = (hi.z - lo.z) / 2; sz = max((hi - lo)) * 1.02
        for yaw in (0, 90, 180, 270): shoot(s, obs, yaw, 0, z, sz, px, px // 2 + px // 8, "%s_%d" % (cid, yaw), ["alb"], lo, hi)
