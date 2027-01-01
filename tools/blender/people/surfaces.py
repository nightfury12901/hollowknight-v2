"""Procedural leather, cloth and metal, written once and baked into the character's own texture set."""
import bpy, os
SHEET = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../../assets/blender_sources/people/ornament.png")

# name: base, second colour, roughness, metal, grain scale, grain depth, wear colour, wear, cloth weave
SURF = {
    "leather":       dict(a=(.034, .024, .020), b=(.015, .011, .010), r=.56, wear=(.115, .070, .044), w=.5, grain=420, gd=.00035),
    "leather_dark":  dict(a=(.022, .019, .019), b=(.010, .009, .010), r=.50, wear=(.10, .070, .052), w=.45, grain=520, gd=.00028),
    "leather_brown": dict(a=(.070, .034, .018), b=(.030, .014, .008), r=.52, wear=(.18, .10, .055), w=.5, grain=460, gd=.0003),
    "leather_tan":   dict(a=(.075, .040, .021), b=(.034, .018, .010), r=.55, wear=(.19, .115, .064), w=.45, grain=480, gd=.0003),
    "wool":          dict(a=(.034, .034, .040), b=(.018, .018, .022), r=.93, weave=1100, wd=.00016),
    "linen":         dict(a=(.090, .077, .063), b=(.046, .038, .031), r=.92, weave=1250, wd=.00014),
    "crimson":       dict(a=(.105, .007, .010), b=(.036, .003, .006), r=.90, weave=1000, wd=.00018),
    "crimson_dark":  dict(a=(.058, .006, .009), b=(.022, .003, .006), r=.92, weave=1000, wd=.00016),
    "leather_black": dict(a=(.020, .017, .017), b=(.008, .007, .008), r=.46, wear=(.12, .085, .062), w=.6, grain=560, gd=.00028),
    "steel":         dict(a=(.31, .31, .33), b=(.12, .115, .12), r=.40, m=1, wear=(.78, .78, .80), w=.8),
    "blacksteel":    dict(a=(.105, .104, .110), b=(.036, .035, .038), r=.40, m=1, wear=(.40, .37, .34), w=.75),
    "skinhand":      dict(a=(.42, .235, .165), b=(.33, .16, .11), r=.55),
    "wornsteel":     dict(a=(.175, .172, .170), b=(.070, .067, .066), r=.44, m=1, wear=(.58, .56, .53), w=.85),
    "bronze":        dict(a=(.47, .29, .115), b=(.15, .088, .040), r=.38, m=1, wear=(.86, .62, .30), w=.6),
    "sole":          dict(a=(.020, .016, .013), b=(.010, .009, .008), r=.85, grain=200, gd=.0006, wear=(.05, .04, .03), w=.2)}


class G:
    def __init__(s, m): s.t = m.node_tree; s.n = s.t.nodes; s.l = s.t.links
    def add(s, kind, **kw):
        n = s.n.new("ShaderNode" + kind)
        for k, v in kw.items():
            if k.startswith("i_"): n.inputs[k[2:].replace("_", " ")].default_value = v
            else: setattr(n, k, v)
        return n
    def link(s, o, i): s.l.new(o, i)
    def math(s, op, a, b=0.0, clamp=False):
        n = s.add("Math", operation=op, use_clamp=clamp)
        for i, v in enumerate((a, b)):
            if hasattr(v, "links"): s.link(v, n.inputs[i])
            else: n.inputs[i].default_value = v
        return n.outputs[0]
    def ramp(s, v, lo, hi):
        n = s.add("MapRange", clamp=True); s.link(v, n.inputs[0]); n.inputs[1].default_value = lo; n.inputs[2].default_value = hi; return n.outputs[0]
    def mix(s, f, a, b, mode="MIX"):
        n = s.add("MixRGB", blend_type=mode)
        for i, v in enumerate((f, a, b)):
            if hasattr(v, "links"): s.link(v, n.inputs[i])
            else: n.inputs[i].default_value = v if i == 0 else (*v[:3], 1)
        return n.outputs[0]
    def noise(s, co, scale, detail=4, rough=.55, vec=None):
        if vec:
            mp = s.add("Mapping"); mp.inputs["Scale"].default_value = vec; s.link(co, mp.inputs[0]); co = mp.outputs[0]
        n = s.add("TexNoise"); n.inputs["Scale"].default_value = scale; n.inputs["Detail"].default_value = detail; n.inputs["Roughness"].default_value = rough; s.link(co, n.inputs["Vector"]); return n.outputs[0]


def make(name):
    """Material whose colour, roughness, metal and bump are named nodes the baker can tap."""
    d = SURF[name]; m = bpy.data.materials.new("k_" + name); m.use_nodes = True; g = G(m); bs = g.n["Principled BSDF"]
    co = g.add("TexCoord").outputs["Object"]; geo = g.add("NewGeometry"); pt = geo.outputs["Pointiness"]
    big = g.noise(co, 7, 5); mid = g.noise(co, 38, 5, .6); fine = g.noise(co, 170, 3, .6); metal = bool(d.get("m"))
    ed = g.add("Attribute", attribute_name="edge").outputs["Fac"]                      # metres / 0.03 from the cut edge
    sep = g.add("SeparateXYZ"); g.link(co, sep.inputs[0]); z = sep.outputs[2]
    col = g.mix(g.ramp(g.math("ADD", g.math("MULTIPLY", big, .6), g.math("MULTIPLY", mid, .4)), .38, .62), d["b"], d["a"]); rough = g.math("ADD", d["r"] - .10, g.math("MULTIPLY", mid, .20)); hgt = []
    if "grain" in d:
        v = g.add("TexVoronoi", feature="DISTANCE_TO_EDGE"); v.inputs["Scale"].default_value = d["grain"]; g.link(co, v.inputs["Vector"]); c = g.ramp(v.outputs[0], 0, .22); hgt.append((c, d["gd"]))
        cr = g.math("ABSOLUTE", g.math("SUBTRACT", g.noise(co, 24, 6, .62, (1, 1, 1.7)), .5)); cr = g.ramp(cr, 0, .022); hgt.append((cr, .0006)); col = g.mix(g.math("MULTIPLY", g.math("SUBTRACT", 1.0, cr), .45), col, (*[x * .35 for x in d["a"]],))
        rough = g.math("ADD", rough, g.math("MULTIPLY", g.math("SUBTRACT", 1.0, c), .14))
        if name != "sole":   # saddle stitching a few millimetres in from the edge
            a = g.math("ABSOLUTE", g.math("SUBTRACT", ed, .20)); line = g.math("SUBTRACT", 1.0, g.ramp(a, .018, .040)); s3 = g.math("ADD", g.math("ADD", sep.outputs[0], g.math("MULTIPLY", sep.outputs[1], .8)), g.math("MULTIPLY", z, 1.25))
            dash = g.ramp(g.math("SINE", g.math("MULTIPLY", s3, 760)), -.35, .0); st = g.math("MULTIPLY", line, dash); groove = g.math("SUBTRACT", 1.0, g.ramp(a, .03, .09))
            col = g.mix(g.math("MULTIPLY", groove, .55), col, (.008, .006, .005)); col = g.mix(st, col, (.30, .22, .14)); hgt += [(st, .0010), (g.math("SUBTRACT", 1.0, groove), .0007)]
    if "weave" in d:
        for ax, vec in ((0, "X"), (1, "Z")):
            w = g.add("TexWave", bands_direction=vec); w.inputs["Scale"].default_value = d["weave"] / 6.28 * .5; w.inputs["Distortion"].default_value = .8; w.inputs["Detail"].default_value = 1; g.link(co, w.inputs[0]); hgt.append((w.outputs[1], d["wd"]))
        hgt.append((g.noise(co, 30, 6, .65), .0035)); col = g.mix(.35, col, g.mix(fine, [x * .45 for x in d["a"]], [min(1, x * 1.5) for x in d["a"]]))
        fray = g.math("SUBTRACT", 1.0, g.ramp(ed, 0, .25)); col = g.mix(g.math("MULTIPLY", fray, .5), col, [x * .5 for x in d["b"]])
    if "scan" in d:      # a photographed weave laid over it: (file, metres it repeats in, how dark its dark parts go, depth)
        fn, rep, dk, dep = d["scan"]; mp = g.add("Mapping"); mp.inputs["Scale"].default_value = (1 / rep,) * 3; g.link(co, mp.inputs[0]); im = g.add("TexImage", projection="BOX", projection_blend=.25); im.image = bpy.data.images.load(os.path.normpath(os.path.join(os.path.dirname(SHEET), fn)), check_existing=True); im.image.colorspace_settings.name = "Non-Color"; g.link(mp.outputs[0], im.inputs[0])
        sc = im.outputs[0]; col = g.mix(1.0, col, g.mix(sc, (dk,) * 3, (1.35,) * 3), "MULTIPLY"); hgt.append((sc, dep)); rough = g.math("SUBTRACT", rough, g.math("MULTIPLY", sc, d.get("sheen", .0)))
    if metal:
        dent = g.noise(co, 26, 3, .5); hgt.append((dent, .0022)); hgt.append((g.noise(co, 95, 4, .7), .00035))
        s1 = g.ramp(g.noise(co, 60, 2, .5, (1, 14, .7)), .71, .73); s2 = g.ramp(g.noise(co, 50, 2, .5, (13, 1, 1.4)), .71, .73); scr = g.math("MAXIMUM", s1, s2); hgt.append((g.math("SUBTRACT", 1.0, scr), .0003))
        pat = g.ramp(g.math("ADD", g.math("MULTIPLY", big, .55), g.math("MULTIPLY", mid, .45)), .50, .60); col = g.mix(g.math("MULTIPLY", pat, .65), col, d["b"]); rough = g.math("ADD", rough, g.math("MULTIPLY", pat, .24)); col = g.mix(g.math("MULTIPLY", scr, .20), col, d["wear"])
    if "wear" in d:      # rubbed bright on edges and high spots
        e1 = g.math("SUBTRACT", 1.0, g.ramp(ed, .0, .10)); e2 = g.ramp(pt, .515, .56); we = g.math("MULTIPLY", g.math("MAXIMUM", e1, e2), g.ramp(mid, .40, .60)); we = g.math("MULTIPLY", we, d["w"]); col = g.mix(we, col, d["wear"]); rough = g.math("SUBTRACT", rough, g.math("MULTIPLY", we, .08 if not metal else .12))
    # ornament: bronze let into steel and leather, thread on cloth; worn through in places
    iu, iv = (g.add("Attribute", attribute_name=x).outputs["Fac"] for x in ("ou", "ov")); cxy = g.add("CombineXYZ"); g.link(iu, cxy.inputs[0]); g.link(iv, cxy.inputs[1]); ti = g.add("TexImage"); ti.image = bpy.data.images.load(os.path.normpath(SHEET), check_existing=True); ti.image.colorspace_settings.name = "Non-Color"; g.link(cxy.outputs[0], ti.inputs[0])
    raw = g.math("MULTIPLY", ti.outputs[0], g.math("GREATER_THAN", iu, .002)); om = raw if d.get("cutdark") or d.get("crisp") else g.math("MULTIPLY", raw, g.ramp(g.math("ADD", g.math("MULTIPLY", mid, .5), g.math("MULTIPLY", fine, .5)), .36, .50)); cloth = "weave" in d
    col = g.mix(g.math("MULTIPLY", om, .92), col, g.mix(fine, (.010, .009, .010), (.030, .027, .026)) if d.get("cutdark") else g.mix(fine, (.20, .115, .045), (.62, .40, .17)) if not cloth else g.mix(fine, (.18, .10, .034), (.56, .36, .14))); rough = g.math("SUBTRACT", rough, g.math("MULTIPLY", om, .10 if metal else .28 if cloth else .16)); hgt.append((raw, -.0014 if d.get("cutdark") else .0011 if not cloth else .0007))
    cav = g.math("SUBTRACT", 1.0, g.ramp(pt, .43, .492)); col = g.mix(g.math("MULTIPLY", cav, .75), col, (.008, .007, .006))
    ao = g.add("AmbientOcclusion", samples=8); ao.inputs["Distance"].default_value = .06; dirt = g.math("SUBTRACT", 1.0, g.ramp(ao.outputs["AO"], .15, .80)); col = g.mix(g.math("MULTIPLY", dirt, .72), col, (.012, .010, .008)); rough = g.math("ADD", rough, g.math("MULTIPLY", dirt, .2))
    # road dust from the ground up
    dust = g.math("MULTIPLY", g.math("SUBTRACT", 1.0, g.ramp(z, .02, .55)), g.ramp(g.math("ADD", g.math("MULTIPLY", mid, .5), g.math("MULTIPLY", big, .5)), .36, .66)); col = g.mix(g.math("MULTIPLY", dust, .28), col, (.115, .090, .066)); rough = g.math("ADD", rough, g.math("MULTIPLY", dust, .2))
    tot = None
    for v, k in hgt:
        x = g.math("MULTIPLY", v, k); tot = x if tot is None else g.math("ADD", tot, x)
    if tot is not None:
        bp = g.add("Bump"); bp.inputs["Distance"].default_value = 1.0; bp.inputs["Strength"].default_value = 1.0; g.link(tot, bp.inputs["Height"]); g.link(bp.outputs[0], bs.inputs["Normal"])
    g.link(col, bs.inputs["Base Color"]); rr = g.add("Clamp"); g.link(rough, rr.inputs[0]); rr.inputs[1].default_value = .12; g.link(rr.outputs[0], bs.inputs["Roughness"]); bs.inputs["Metallic"].default_value = 1.0 if metal else 0.0
    if not metal: g.link(g.math("MULTIPLY", om, .55 if cloth else .9), bs.inputs["Metallic"])
    m["metal"] = 1.0 if metal else 0.0
    if "glow" in d:      # colour of light from its ornament ("orn"), or from the whole surface ("all"), or from cracks ("veins")
        how, gc = d["glow"]; f = {"orn": lambda: raw, "all": lambda: g.math("ADD", .55, g.math("MULTIPLY", mid, .6)), "veins": lambda: g.math("SUBTRACT", 1.0, g.ramp(g.math("ABSOLUTE", g.math("SUBTRACT", g.noise(co, d.get("vs", 9), 5, .6), .5)), .0012, d.get("vw", .009)))}[how]()
        g.link(g.mix(f, (0, 0, 0), gc), bs.inputs["Emission Color"]); m["lit"] = 1
    return m


def tap(m, what):
    """Rewires a material to emit one channel; returns an undo."""
    g = G(m); bs = next(n for n in g.n if n.type == "BSDF_PRINCIPLED"); out = next(n for n in g.n if n.type == "OUTPUT_MATERIAL" and n.is_active_output); em = g.add("Emission")
    if what == "color": 
        s = bs.inputs["Base Color"]
        if s.links: g.link(s.links[0].from_socket, em.inputs[0])
        else: em.inputs[0].default_value = s.default_value
    elif what == "emit":        # the ornament where a surface glows, or a surface's own light
        s = bs.inputs["Emission Color"]
        if s.links: g.link(s.links[0].from_socket, em.inputs[0])
        else: em.inputs[0].default_value = s.default_value if m.get("lit") else (0, 0, 0, 1)
    elif what == "orm":
        c = g.add("CombineColor"); ao = g.add("AmbientOcclusion", samples=16); ao.inputs["Distance"].default_value = .10; g.link(ao.outputs["AO"], c.inputs[0]); s = bs.inputs["Roughness"]
        if s.links: g.link(s.links[0].from_socket, c.inputs[1])
        else: c.inputs[1].default_value = s.default_value
        c.inputs[2].default_value = bs.inputs["Metallic"].default_value
        if bs.inputs["Metallic"].links: g.link(bs.inputs["Metallic"].links[0].from_socket, c.inputs[2])
        g.link(c.outputs[0], em.inputs[0])
    g.link(em.outputs[0], out.inputs[0])
    def undo(): g.link(bs.outputs[0], out.inputs[0]); g.n.remove(em)
    return undo
