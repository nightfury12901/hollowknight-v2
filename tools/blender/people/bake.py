"""Bakes the procedural surfaces of one or more objects into one texture set, and builds the finished material."""
import bpy, surfaces


def gpu(samples=12):
    sc = bpy.context.scene; sc.render.engine = "CYCLES"; pr = bpy.context.preferences.addons["cycles"].preferences; sc.cycles.samples = samples; sc.cycles.use_denoising = False
    try:
        pr.compute_device_type = "CUDA"; pr.get_devices()
        for dv in pr.devices: dv.use = dv.type == "CUDA"
        sc.cycles.device = "GPU"
    except Exception as e: print("no gpu", e)


def bake(obs, tag, size, out, emit=None, margin=10):
    """emit: bake the ornament (or a material's own Emission) as light."""
    res = {}; bpy.ops.object.select_all(action="DESELECT"); ms = {s.material for o in obs for s in o.material_slots if s.material}
    for o in obs: o.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]
    for what in ("color", "orm", "normal") + (("emit",) if emit else ()):
        img = bpy.data.images.new(f"{tag}_{what}", size, size, alpha=False); img.colorspace_settings.name = "sRGB" if what in ("color", "emit") else "Non-Color"; nodes, undo = [], []
        for mt in ms: n = mt.node_tree.nodes.new("ShaderNodeTexImage"); n.image = img; mt.node_tree.nodes.active = n; nodes.append((mt, n))
        if what != "normal": undo = [surfaces.tap(mt, what) for mt in ms]
        bpy.ops.object.bake(type="NORMAL" if what == "normal" else "EMIT", margin=margin, use_clear=True)
        for u in undo: u()
        for mt, n in nodes: mt.node_tree.nodes.remove(n)
        img.filepath_raw = f"{out}/{tag}_{what}.png"; img.file_format = "PNG"; img.save(); res[what] = img
    return res


def final(name, im, strength=1.0):
    m = bpy.data.materials.new(name); m.use_nodes = True; g = surfaces.G(m); bs = g.n["Principled BSDF"]; t = {}
    for w in im: n = g.add("TexImage"); n.image = im[w]; t[w] = n
    g.link(t["color"].outputs[0], bs.inputs["Base Color"]); s = g.add("SeparateColor"); g.link(t["orm"].outputs[0], s.inputs[0]); g.link(s.outputs[1], bs.inputs["Roughness"]); g.link(s.outputs[2], bs.inputs["Metallic"]); n = g.add("NormalMap"); g.link(t["normal"].outputs[0], n.inputs[1]); g.link(n.outputs[0], bs.inputs["Normal"])
    if "emit" in t: g.link(t["emit"].outputs[0], bs.inputs["Emission Color"]); bs.inputs["Emission Strength"].default_value = strength
    return m
