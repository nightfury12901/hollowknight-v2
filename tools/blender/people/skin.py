"""Head with painted skin, shared by every person in the game: stubble or beard, scalp shadow, blood under the skin, age, scars.
make_head(human, base body, fine body, look, keys) -> object, baked-uv kept, vertex map."""
from garments import *
from hair import region
import hair as _hair, surfaces, os, math

CC = MH + "/skins02_cc0/skins/"; SK = SYS + "/skins/"
SKIN_KAEL = dict(base=SK + "young_caucasian_male/young_lightskinned_male_diffuse.png", over=SK + "middleage_caucasian_male/middleage_lightskinned_male_diffuse.png", spec=CC + "mindfront_aksel_skin/Aksel_Skin_SPEC.png", nrm=CC + "mindfront_aksel_skin/Aksel_Skin_NRM.png", tint=(.82, .69, .58), red=.12, blotch=.12, socket=.55, beard=1.0, beard_base=.88, even=.85, mixk=.6, age=.5, beard_drop=.002, mouth_drop=.036, beard_col=(.026, .019, .017), hair_col=(.014, .010, .009), scars=True, line=None)


def make_head(h, b0, b1, L, keys=None, name="Head", neck_low=.02):
    b = b1; nk = b0.head + b0.neck; fid = [i for i, f in enumerate(b0.faces) if (nk[f].min() > .3 or (neck_low > .1 and np.abs(b0.P[f][:, 0]).max() < .125)) and b0.P[f][:, 2].min() > b0.J("neck")[2] - neck_low]; st = np.cumsum([0] + [len(f) for f in b0.faces]); fuv = [list(range(st[i], st[i] + 4)) for i in fid]
    UV = b0.uv[[x for f in fuv for x in f]]; lo, hi = UV.min(0), UV.max(0); span = (hi - lo).max() * 1.02
    head, hu = mesh(name, b0.P, [b0.faces[i] for i in fid], b0.uv, fuv); src = head.data.uv_layers[0]; src.name = "src"; dst = head.data.uv_layers.new(name="UVMap"); d = np.empty(len(src.data) * 2); head.data.uv_layers["src"].data.foreach_get("uv", d); d = (d.reshape(-1, 2) - lo) / span + .008; head.data.uv_layers["UVMap"].data.foreach_set("uv", d.reshape(-1))
    skin(head, b.names, b0.W[hu])
    if keys:
        head.shape_key_add(name="Basis")
        for k, P2 in keys.items(): sk = head.shape_key_add(name=k); sk.data.foreach_set("co", P2[hu].reshape(-1)); sk.value = 0
    eye = b.J("l-eye"); hdm = b.head > .5; ys = b.P[hdm & (b.P[:, 2] > eye[2])][:, 1]; cen = np.array([0, (ys.min() + ys.max()) / 2, eye[2] + .02]); P = b0.P[hu]; old = _hair.LINE
    if L.get("line"): _hair.LINE = L["line"]
    hair_m = ss(-.007, .010, region(P, cen, eye[2])); _hair.LINE = old; hair_m *= 1 - ((np.abs(P[:, 0]) > .069) & (P[:, 2] < eye[2] + .022) & (P[:, 1] > cen[1] - .012) & (P[:, 1] < cen[1] + .04))
    # beard: jaw, chin, lip and the sideburns that join it to the hair; clear of the lips and the high cheek
    az = np.degrees(np.abs(np.arctan2(P[:, 0], -(P[:, 1] - cen[1])))); mz = b.J("mouth")[2] - L.get("mouth_drop", 0); X, Z = np.abs(P[:, 0]), P[:, 2]
    line = np.interp(az, [0, 22, 38, 55, 75, 88], [mz + .021, mz + .017, mz - .004, mz + .006, mz + .036, eye[2] - .004]); line = line - L.get("beard_drop", 0) * np.interp(az, [0, 14, 30, 60, 88], [0, .3, 1, 1, .2]); lip = np.exp(-(((Z - mz) / .0085) ** 2 + (X / .026) ** 2) ** 1.6); low = ss(mz - .085, mz - .060, Z); philt = 1 - .45 * np.exp(-(X / .004) ** 2) * (Z > mz)
    beard = ss(line + .006, line - .010, Z) * ss(97, 88, az) * (1 - lip) * low * philt * (.72 + .28 * np.maximum(np.exp(-(X / .020) ** 2), ss(35, 60, az)))
    if L.get("beard_drop"): beard = beard * np.where(X < .030, ss(mz + .024, mz + .015, Z), 1)      # clear of the nose and the cheek beside it
    for n, v in (("hair", hair_m), ("beard", beard), ("red", np.exp(-((X - .042) / .022) ** 2 - ((Z - (eye[2] - .032)) / .022) ** 2) * (P[:, 1] < cen[1])), ("socket", np.exp(-((X - abs(eye[0])) / .020) ** 2 - ((Z - eye[2] + .003) / .014) ** 2) * (P[:, 1] < cen[1])), ("lip", lip * (P[:, 1] < cen[1]))): at = head.data.attributes.new(n, "FLOAT", "POINT"); at.data.foreach_set("value", np.clip(v, 0, 1).astype(np.float32))
    m = bpy.data.materials.new(name + "_skin"); m.use_nodes = True; g = surfaces.G(m); bs = g.n["Principled BSDF"]; uvn = g.add("UVMap", uv_map="src").outputs[0]
    def im(p, cs="sRGB"):
        n = g.add("TexImage"); n.image = bpy.data.images.load(p, check_existing=False); n.image.colorspace_settings.name = cs; g.link(uvn, n.inputs[0]); return n
    at = lambda n: g.add("Attribute", attribute_name=n).outputs["Fac"]; co = g.add("TexCoord").outputs["Object"]
    col = im(L["base"]).outputs[0]
    if L.get("over"): col = g.mix(L.get("mixk", .5), col, im(L["over"]).outputs[0])
    col = g.mix(1, col, L["tint"], "MULTIPLY"); col = g.mix(g.math("MULTIPLY", at("red"), L["red"]), col, g.mix(1, col, (1.15, .55, .45), "MULTIPLY")); 
    if L.get("cool"):      # the painted base has a cold in the nose: its reddest places are brought back to the rest
        sp = g.add("SeparateColor"); g.link(col, sp.inputs[0]); G_ = sp.outputs[1]; cc = g.add("CombineColor"); [g.link(g.math("MULTIPLY", G_, k_), cc.inputs[q]) for q, k_ in enumerate((2.02, 1.10, .74))]; col = g.mix(g.math("MULTIPLY", g.math("SUBTRACT", 1.0, at("lip")), L["cool"]), col, cc.outputs[0])
    blot = g.noise(co, 60, 4, .6); col = g.mix(L.get("blotch", .12), col, g.mix(1, col, g.mix(blot, (.55, .42, .40), (1.25, 1.2, 1.15)), "MULTIPLY")); col = g.mix(g.math("MULTIPLY", at("socket"), L.get("socket", .34)), col, g.mix(1, col, (.60, .42, .42), "MULTIPLY")); col = g.mix(g.math("MULTIPLY", at("lip"), L.get("lipk", .25)), col, g.mix(1, col, L.get("lipcol", (.95, .60, .55)), "MULTIPLY"))
    if L.get("freckles"): fk = g.math("MULTIPLY", g.ramp(g.noise(co, 420, 1, .4), .66, .72), g.math("MULTIPLY", g.math("MAXIMUM", at("red"), g.math("MULTIPLY", at("socket"), .3)), L["freckles"])); col = g.mix(fk, col, g.mix(1, col, (.60, .42, .34), "MULTIPLY"))
    fol = g.ramp(g.noise(co, 1900, 1, .4), .50, .60); fol2 = g.ramp(g.noise(co, 900, 2, .5, (1, 1, .35)), .47, .60); patch = g.ramp(g.noise(co, 85, 3, .5), .25, .55); ev = L.get("even", .35); bk = g.math("MULTIPLY", at("beard"), g.math("ADD", ev, g.math("MULTIPLY", patch, 1 - ev)))
    col = g.mix(g.math("MULTIPLY", g.math("MULTIPLY", bk, L["beard"]), g.math("ADD", L.get("beard_base", .46), g.math("MULTIPLY", g.math("MAXIMUM", fol, fol2), .94 - L.get("beard_base", .46)))), col, L["beard_col"]); strand = g.ramp(g.noise(co, 420, 2, .5, (1, .16, .5)), .32, .62); col = g.mix(g.math("MULTIPLY", at("hair"), g.math("MULTIPLY", L.get("scalp", 1.0), g.math("ADD", .80, g.math("MULTIPLY", strand, .2)))), col, L["hair_col"])
    scar = None
    if L.get("scars"):      # through the left brow and cheek, and two small ones on the right cheek and the lip
        sx = g.add("SeparateXYZ"); g.link(co, sx.inputs[0]); wob = g.math("MULTIPLY", g.math("SUBTRACT", g.noise(co, 90), .5), .0035)
        for x0, z0, z1, sl, w_, k_ in ((eye[0] + .013, eye[2] - .050, eye[2] + .034, -.22, .0019, 1.), (-.047, mz + .010, mz + .036, .75, .0014, .9), (-.017, mz - .016, mz + .012, -.25, .0011, .8)):
            lx = g.math("ADD", g.math("SUBTRACT", sx.outputs[0], g.math("ADD", x0, g.math("MULTIPLY", g.math("SUBTRACT", sx.outputs[2], (z0 + z1) / 2), sl))), wob); ln = g.math("SUBTRACT", 1.0, g.ramp(g.math("ABSOLUTE", lx), w_ * .25, w_)); rg = g.math("MULTIPLY", g.ramp(sx.outputs[2], z0, z0 + .007), g.math("SUBTRACT", 1.0, g.ramp(sx.outputs[2], z1 - .007, z1)))
            s1 = g.math("MULTIPLY", g.math("MULTIPLY", g.math("MULTIPLY", ln, rg), g.math("LESS_THAN", sx.outputs[1], cen[1])), k_); 
            if x0 > 0: s1 = g.math("MULTIPLY", s1, g.ramp(g.math("ABSOLUTE", g.math("SUBTRACT", sx.outputs[2], eye[2])), .012, .016))
            scar = s1 if scar is None else g.math("MAXIMUM", scar, s1)
        col = g.mix(g.math("MULTIPLY", scar, .62), col, (.60, .34, .28))
    if L.get("corrupt"): # dead veins creeping up from the neck and round the eyes
        v = g.add("TexVoronoi", feature="DISTANCE_TO_EDGE"); v.inputs["Scale"].default_value = 34; dn = g.add("Mapping"); nn = g.noise(co, 22, 3, .6); ad = g.add("VectorMath", operation="ADD"); cx = g.add("CombineXYZ"); [g.link(g.math("MULTIPLY", nn, .03), cx.inputs[q]) for q in range(3)]; g.link(co, ad.inputs[0]); g.link(cx.outputs[0], ad.inputs[1]); g.link(ad.outputs[0], v.inputs["Vector"]); vein = g.math("SUBTRACT", 1.0, g.ramp(v.outputs[0], .01, .09)); msk = g.ramp(g.noise(co, 11, 3, .6), .42, .62); col = g.mix(g.math("MULTIPLY", g.math("MULTIPLY", vein, msk), L["corrupt"]), col, L.get("vein", (.045, .012, .075))); col = g.mix(g.math("MULTIPLY", at("socket"), min(1, L["corrupt"])), col, (.030, .012, .040))
    g.link(col, bs.inputs["Base Color"]); ro = None
    if L.get("spec"): ro = g.math("SUBTRACT", .64, g.math("MULTIPLY", im(L["spec"], "Non-Color").outputs[0], .30))
    else: ro = g.math("ADD", .52, g.math("MULTIPLY", g.noise(co, 300, 3, .6), .16))
    ro = g.math("ADD", ro, g.math("MULTIPLY", at("hair"), .28)); ro = g.math("ADD", ro, g.math("MULTIPLY", at("beard"), .10 * min(1, L["beard"]))); g.link(ro, bs.inputs["Roughness"])
    bp = g.add("Bump"); bp.inputs["Distance"].default_value = 1; hh = g.math("ADD", g.math("MULTIPLY", g.noise(co, 900, 2, .6), .00020), g.math("MULTIPLY", g.math("MULTIPLY", bk, fol2), .00045 * min(1, L["beard"])))
    if scar is not None: hh = g.math("ADD", hh, g.math("MULTIPLY", scar, -.0008))
    if L.get("age"): hh = g.math("ADD", hh, g.math("MULTIPLY", g.ramp(g.noise(co, 55, 5, .7, (.5, .5, 2.6)), .3, .7), .0011 * L["age"]))
    g.link(hh, bp.inputs["Height"])
    if L.get("nrm"): nm_ = g.add("NormalMap", uv_map="src"); nm_.inputs[0].default_value = .30; g.link(im(L["nrm"], "Non-Color").outputs[0], nm_.inputs[1]); g.link(nm_.outputs[0], bp.inputs["Normal"])
    g.link(bp.outputs[0], bs.inputs["Normal"]); head.data.materials.append(m); m["metal"] = 0.0
    head.data.uv_layers.active = head.data.uv_layers["UVMap"]; head.data.uv_layers["UVMap"].active_render = True
    return head, hu, cen
