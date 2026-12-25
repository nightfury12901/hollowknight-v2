"""The people of the three regions: sculpted faces, hair, hands and folded garments on one skeleton.

  blender -b --factory-startup --python tools/blender/build_people.py -- [names,comma,separated]

Writes assets/characters/people/<name>.glb and a .blend beside the other sources. Front = Blender +Y.
Clips: Idle, Talk, Walk, Work, Sweep, Read, Sit. Vertex colour: R occlusion, G edge, B hem damp.
Material names carry the kind (skin_ hair_ cloth_ leather_ metal_ glow_ eye_); scripts/character/people_look.gd
binds them to person.gdshader.
"""
import math, os, random, sys
import bmesh, bpy
import numpy as np
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import enemy_kit as EK
import sculpt as sc
from sculpt import Grid, S as SU, U, cone, cut, ell, lathe, noise, sstep, torus

ROOT = os.path.join(HERE, "..", "..")
OUT = os.path.join(ROOT, "assets", "characters", "people")
SRC = os.path.join(ROOT, "assets", "blender_sources", "people")
LEGS = ("hips", "spine", "chest", "thigh.L", "thigh.R", "shin.L", "shin.R")


class Person:
    def __init__(s, name, **c):
        EK.reset()
        s.n, s.c = name, c
        s.h = c.get("h", 1.78)
        s.k = s.h / 1.85
        s.st = c.get("stoop", 0.0)
        s.w = c.get("build", 1.0)
        s.m = EK.Model(name.capitalize(), abs(hash(name)) % 999)
        s.rs = random.Random(sum(map(ord, name)))
        s.obs = []            # (object, bone | None, allowed)
        rig(s.m, s.h, s.st, c.get("shoulders", .2) * (.94 + .06 * s.w))
        s.col = dict(skin="#c08e6c", hair="#3a2a1c", main="#5a4a34", under="#7a6a50", trim="#8a6a3a", cloak="#46503a", legs="#3a3026", boot="#2c2119")
        s.col.update(c.get("col", {}))

    def mat(s, kind, key=None, rough=.85, metal=0.0, emit=None):
        key = key or kind
        return EK.mat("%s_%s" % (kind, key), s.col.get(key, key if key.startswith("#") else "#808080"), rough, metal, emit, 3.0 if emit else 0.0)

    def put(s, ob, bone=None, allowed=None):
        s.obs.append((ob, bone, allowed)); return ob

    # ---------------------------------------------------------------- head
    def head(s):
        c, k = s.c, s.k
        K = .236 * k * c.get("head", 1.0)
        at = np.array([0, s.st + .035 * k, 1.545 * k])
        fem, age, jaw, nose = c.get("fem", 0), c.get("age", 0), c.get("jaw", 1.0), c.get("nose", 1.0)
        g = Grid((-.52, -.66, -.44), (.52, .66, 1.12), .02)
        x, y, z = p = g.p
        m = (np.abs(x), y, z)
        d = SU(ell(p, (0, .07, .63), (.345, .43, .37)), ell(p, (0, -.13, .40), (.26 * (.94 if fem else 1), .28, .37)), .12)
        d = SU(d, ell(p, (0, -.14, .16), (.19 * jaw, .21, .13)), .09)
        d = SU(d, cone(m, (.23 * jaw, .03, .27), (.08 * jaw, -.27, .07), .055, .055), .07)
        d = SU(d, ell(p, (0, -.31, .065), (.07 * jaw, .06, .05)), .06)
        d = SU(d, ell(m, (.19, -.25, .385), (.085, .08, .05)), .07)
        d = cut(d, ell(m, (.125, -.43, .475), (.085, .075, .05)), .05)
        if age: d = cut(d, ell(m, (.2, -.33, .24), (.05, .06, .11)), .06)
        d = SU(d, cone(p, (0, -.385, .53), (0, -.44 - .035 * nose, .355), .022, .03 + .008 * nose), .035)
        d = SU(d, ell(m, (.034, -.44, .335), (.03, .035, .022)), .02)
        d = SU(d, ell(m, (.115, -.37, .545), (.115, .045 if fem else .055, .022 if fem else .03)), .04)
        d = SU(d, ell(p, (0, -.395, .222), (.076, .038 + .006 * fem, .017)), .018)
        d = SU(d, ell(p, (0, -.388, .188), (.064, .04, .021)), .018)
        d = SU(d, ell(m, (.345, .05, .44), (.035, .085, .115)), .03)
        d = SU(d, cone(p, (0, .05, .15), (0, .09, -.44), .165 if fem else .185, .2 if fem else .225), .08)
        d = SU(d, ell(m, (.124, -.335, .5), (.075, .06, .024)), .015)
        eye = ell(m, (.122, -.322, .475), (.062, .062, .05))
        brow = U(cone(m, (.045, -.41, .566), (.13, -.398, .588), .012 if fem else .018, .013 if fem else .019), cone(m, (.13, -.398, .588), (.215, -.335, .562), .013 if fem else .019, .007))
        d = cut(d, ell(m, (.122, -.33, .475), (.05, .06, .028)), .012)
        f = U(d, brow)

        def pick(P):
            b = sc.sample(brow, g.lo, g.res, P) < .016
            lips = (np.abs(P[:, 2] - .206) < .034) & (np.abs(P[:, 0]) < .072) & (P[:, 1] < -.36)
            return np.where(b, 1, np.where(lips, 2, 0))
        s.col.setdefault("lip", mix(s.col["skin"], "#8a3a30", .35)); s.col.setdefault("brow", mix(s.col["hair"], "#100c0a", .3))
        ob = sc.to_object("head", g, f, [s.mat("skin"), s.mat("hair", "brow"), s.mat("skin", "lip")], pick, 6000, .01, .35)
        s.place(ob, K, at); s.put(ob, "head", ("neck", "head", "chest")); s.obs[-1] = (ob, None, ("neck", "head"))
        s.K, s.at = K, at
        for sd in (1, -1):
            bm = bmesh.new(); bmesh.ops.create_uvsphere(bm, u_segments=16, v_segments=14, radius=.0565 * K)
            c0 = Vector((sd * .121 * K, .316 * K, .474 * K)) + Vector(at); me = bpy.data.meshes.new("eye")
            for v in bm.verts: v.co = Vector((v.co.x, v.co.z, -v.co.y))
            for f in bm.faces:
                q = f.calc_center_median().normalized(); a = math.degrees(math.acos(max(-1, min(1, q.dot(Vector((-sd * .05, 1, 0)).normalized())))))
                f.material_index = 2 if a < 14 else 1 if a < 33 else 0; f.smooth = True
            bm.to_mesh(me); bm.free(); n = len(me.vertices); ob = bpy.data.objects.new("eye", me); bpy.context.scene.collection.objects.link(ob); shift(ob, c0)
            for q in ("#ddd6c8", s.col.get("iris", "#5a4a2c"), "#0b0908"): me.materials.append(s.mat("eye", q, .15))
            me.color_attributes.new("Col", "BYTE_COLOR", "POINT").data.foreach_set("color", np.tile([.8, .3, 0, 1], n)); s.put(ob, "head")
        s.hair(); s.hat()

    def place(s, ob, K, at):
        n = len(ob.data.vertices); co = np.empty(n * 3); ob.data.vertices.foreach_get("co", co)
        co = co.reshape(-1, 3) * K; co[:, :2] *= -1
        ob.data.vertices.foreach_set("co", (co + at).ravel())
        nr = np.empty(len(ob.data.loops) * 3); ob.data.corner_normals.foreach_get("vector", nr); nr = nr.reshape(-1, 3); nr[:, :2] *= -1
        ob.data.normals_split_custom_set(nr.tolist()); ob.data.update()

    def hair(s):
        style = s.c.get("hair", "short")
        rs = s.rs
        g = Grid((-.72, -.78, -1.15 if style in ("long", "braid") else -.35), (.72, .95, 1.3), .024)
        x, y, z = p = g.p
        cap = ell(p, (0, .10, .64), (.388, .475, .415))
        face = SU(ell(p, (0, -.42, .3), (.33, .36, .40)), ell(p, (0, -.1, .08), (.6, .36, .25)), .05)
        d = cut(cut(cap, face, .04), ell((np.abs(x), y, z), (.4, -.02, .38), (.12, .11, .17)), .03)
        if style == "bald": d = cut(d, ell(p, (0, .0, .95), (.45, .5, .4)), .04)
        long_ = style in ("long", "braid", "bun")
        for i in range({"bald": 0, "bun": 26, "braid": 34}.get(style, 64)):
            a, e = rs.uniform(-math.pi, math.pi), rs.uniform(.12, 1.45)
            n = np.array([math.cos(a) * math.cos(e), math.sin(a) * math.cos(e), math.sin(e)]); front = -n[1]
            if n[2] < .42 and front > .15: continue
            r0 = np.array([0, .09, .66]) + n * np.array([.36, .44, .385])
            fl = np.array([n[0] * .9 + (.25 if n[0] > -.1 else -.25), .75 - .2 * front, -.35 - .5 * (1 - n[2])]); L = rs.uniform(.2, .34)
            if long_: fl = np.array([n[0] * .5, .9, -.5]); L = rs.uniform(.25, .36)
            elif front > .35 and n[2] < .9: fl = np.array([n[0] * .7 + rs.uniform(.1, .5), -.55, -.55]); L = rs.uniform(.15, .25)
            if n[1] > .45 and n[2] < .45: fl = np.array([n[0] * .3, .35, -1])
            fl = fl - n * (fl @ n) * .8; fl /= np.linalg.norm(fl)
            q1 = r0 + fl * L * .5 + n * L * (.08 if long_ else .18); q2 = q1 + (fl + np.array([rs.uniform(-.2, .2), 0, -.3])) * L * .5
            w = rs.uniform(.05, .08); d = SU(d, SU(cone(p, r0, q1, w, w * .8), cone(p, q1, q2, w * .8, .01), .02), .015)
        if style == "bun": d = SU(d, ell(p, (0, .55, .82), (.2, .19, .19)), .03)
        if style == "long":
            for i in range(17):
                t = (i / 16 - .5) * 2.5; a0 = (math.sin(t) * .36, .1 + math.cos(t) * .36, .5); a1 = (math.sin(t) * .4, .14 + math.cos(t) * .36, -.25 - rs.random() * .4)
                d = SU(d, cone(p, a0, a1, .1, .04), .03)
        if style == "braid":
            for i in range(9): d = SU(d, ell(p, (.05 * (-1) ** i, .52 + .06 * math.sin(i * .5), .5 - i * .17), (.12 - .006 * i, .1, .12)), .02)
        d = d + np.sin(np.arctan2(x, y - .1) * 40 + z * 14 + 5 * noise(x, y, z, .3, 3)) * .007
        if not s.c.get("hood"):
            ob = sc.to_object("hair", g, d, [s.mat("hair", None, .55)], None, 4600, .01, .3); s.place(ob, s.K, s.at); s.put(ob, "head")
        b = s.c.get("beard", 0)
        if b:
            g = Grid((-.42, -.66, -.75), (.42, .2, .5), .022); x, y, z = p = g.p; ax = np.abs(x)
            d = SU(cone((ax, y, z), (.27, -.06, .36), (.12, -.3, .06), .05, .085), ell(p, (0, -.33, .04 - .16 * b), (.15, .1, .12 + .2 * b)), .08)
            d = SU(d, cone((ax, y, z), (.02, -.43, .265), (.13, -.36, .2), .028, .016), .02)
            d = d + np.sin(x * 60 + 6 * noise(x, y, z, .2, 4)) * .008 + (noise(x, y, z, .15, 2) - .5) * .03
            ob = sc.to_object("beard", g, d, [s.mat("hair", None, .6)], None, 2600, .01, .3); s.place(ob, s.K, s.at); s.put(ob, "head")

    def hat(s):
        c = s.c
        if c.get("hood"):
            g = Grid((-.8, -.75, -.75), (.8, 1.0, 1.25), .028); x, y, z = p = g.p
            o = SU(ell(p, (0, .08, .55), (.47, .56, .56)), ell(p, (0, .4, .72), (.2, .34, .22)), .12)
            o = SU(o, ell(p, (0, .1, -.38), (.74, .52, .32)), .2)
            i = SU(ell(p, (0, .02, .52), (.4, .5, .5)), ell(p, (0, -.45, .36), (.31, .5, .46)), .05)
            d = cut(o, i, .03); d = np.maximum(d, -(z + .62)); d = d + np.sin(np.arctan2(x, y) * 9 + z * 9 + 4 * noise(x, y, z, .5, 5)) * .014
            ob = sc.to_object("hood", g, d, [s.mat("cloth", "cloak")], None, 5200, .3, .4); s.place(ob, s.K, s.at); s.put(ob, None, ("head", "neck", "chest"))
        if c.get("cap"):
            g = Grid((-.75, -.85, .4), (.75, .8, 1.4), .026); x, y, z = p = g.p
            d = SU(ell(p, (0, .08, .78), (.43, .52, .36)), ell(p, (.1, .2, 1.0), (.4, .42, .2)), .08) if c["cap"] == "soft" else ell(p, (0, .08, .72), (.42, .51, .4))
            d = np.maximum(d, .66 - z - .1 * (y < -.2)); d = U(d, np.maximum(np.abs(np.hypot(x / .43, (y - .08) / .53) - 1.02) * .4 - .03, np.abs(z - .7) - .05))
            d = d + (noise(x, y, z, .3, 8) - .5) * .03
            ob = sc.to_object("cap", g, d, [s.mat("cloth", "cap")], None, 2600, .01, .3); s.place(ob, s.K, s.at); s.put(ob, "head")

    # ---------------------------------------------------------------- clothes
    def body(s):
        c, k, w = s.c, s.k, s.w
        style = c.get("style", "coat")
        hem = {"tunic": .66, "coat": .46, "robe": .08, "dress": .1}[style]
        belly = c.get("belly", 0)
        g = Grid((-.42 * w - .06, -.4 - .1 * belly, hem * k - .05), (.42 * w + .06, .42 + .2 * belly, 1.66 * k), .0165)
        x, y0, z = g.p
        lean = np.interp(z / k, [.9, 1.5], [0, s.st]); y = y0 - lean
        flare = {"tunic": .235, "coat": .27, "robe": .31, "dress": .34}[style]
        wst = c.get("waist", .15 if c.get("fem") else .165)
        prof = [(hem, flare), (hem + (1.02 - hem) * .45, flare * .82), (.96, wst + .035), (1.06, wst), (1.2, wst + .018), (1.36, .185 if not c.get("fem") else .175), (1.46, .182), (1.515, .13), (1.56, .078), (1.62, .07)]
        prof = [(a * k, b * k * w) for a, b in prof]
        nf = c.get("folds", 11)
        t = np.arctan2(x, y)
        low = sstep(1.04 * k, hem * k, z)
        wob = 2.2 * noise(x, y0, z, .35, 7)
        fold = 1 + low * (.075 * np.sin(t * nf + wob) + .035 * np.sin(t * (nf * 2 + 3) + 2 * wob)) + (1 - low) * .02 * np.sin(t * 5 + z * 34 + 3 * wob) * np.exp(-((z / k - 1.09) / .1) ** 2) + (1 - low) * .009 * np.sin(t * 9 - z * 20 + 2 * wob)
        d = lathe((x, y, z), (0, 0, 0), prof, 1.0, .74, lambda a, zz: fold)
        d = SU(d, cone((np.abs(x), y, z), (.05 * k, -.01, 1.525 * k), (c.get('shoulders', .2) * k * .93, -.005, 1.455 * k), .055, .052 * w), .05)
        if belly: d = SU(d, ell((x, y, z), (0, .06, 1.1 * k), (.19 * w, .14 + .08 * belly, .17)), .08)
        if c.get("fem"): d = SU(d, ell((np.abs(x), y, z), (.07 * k, .1 * k, 1.32 * k), (.07 * k, .055 * k, .07 * k)), .05)
        if style != "tunic" or c.get("split"):          # the coat parts in front below the belt
            if style == "coat": d = cut(d, np.maximum(np.abs(x) - .035 - .1 * low, np.maximum(-y + .02, z - .98 * k)), .02)
        d = d + (noise(x, y0, z, .09, 5) - .5) * .008
        belt = np.maximum(np.abs(lathe((x, y, z), (0, 0, 0), [(q, r * 1.0 + .012) for q, r in prof], 1, .74)) - .012, np.abs(z - 1.04 * k) - .029 * k)
        f = U(d, belt) if c.get("belt", True) else d
        panel = c.get("panel", 0)

        def pick(P):
            X, Y, Z = P[:, 0], P[:, 1], P[:, 2]
            q = np.zeros(len(P), int)
            if panel: q = np.where((np.abs(X) < panel) & (Y > 0), 1, q)
            q = np.where(Z < hem * k + .055, 2, q)
            q = np.where((Z > 1.505 * k), 1, q)
            if c.get("belt", True): q = np.where((Z > 1.01 * k) & (Z < 1.07 * k), 3, q)
            return q
        ob = sc.to_object("garment", g, f, [s.mat("cloth", "main"), s.mat("cloth", "under"), s.mat("cloth", "trim"), s.mat("leather", "boot")], pick, 7600, .25, .35)
        Z = (0, 0, 1); slice_(ob, pick, [((0, 0, q), Z) for q in (hem * k + .055, 1.505 * k, 1.01 * k + .0, 1.07 * k)] + ([((panel, 0, 0), (1, 0, 0)), ((-panel, 0, 0), (1, 0, 0))] if panel else []))
        s.put(ob, None, LEGS)
        # legs and boots
        q = min(1, k * 1.06) ** 1.3
        for sd in (1, -1):
            g = Grid((-.15, -.17, -.02), (.15, .3, .98 * k), .0165); x, y, z = p = g.p
            lg = SU(cone(p, (0, 0, .95 * k), (0, .02, .5 * k), .092 * w * q, .06 * q), cone(p, (0, .02, .5 * k), (0, 0, .1 * k), .058 * q, .044 * q), .04)
            lg = lg + np.sin(z * 34 + 5 * noise(x, y, z, .2, 3)) * .005
            bt = SU(cone(p, (0, 0, .4 * k), (0, .0, .09), .064, .047), ell(p, (0, .08, .038), (.045, .13, .044)), .04)
            bt = np.maximum(bt, -z); cuff = torus(p, (0, 0, .4 * k), .058, .014)
            bt = U(bt, cuff)
            ob = sc.to_object("leg", g, U(lg, bt), [s.mat("cloth", "legs"), s.mat("leather", "boot")], lambda P, bt=bt, g=g: (sc.sample(bt, g.lo, g.res, P) < .01).astype(int), 1900, .2, .3)
            shift(ob, (sd * .1 * k, 0, 0)); n = ".R" if sd > 0 else ".L"
            s.put(ob, None, ("thigh" + n, "shin" + n, "foot" + n))
        s.arms(); s.over()

    def arms(s):
        c, k, m = s.c, s.k, s.m
        wide = c.get("sleeve", .05); gl = c.get("gloves"); bare = c.get("bare", 0)
        for sd in (1, -1):
            n = ".R" if sd > 0 else ".L"
            sh, el, wr = (np.array(m.bones[b + n][0]) for b in ("upper_arm", "forearm", "hand")); tip = np.array(m.bones["hand" + n][1])
            lo = np.minimum(sh, tip) - .14; hi = np.maximum(sh, tip) + .14; hi[1] += .04
            g = Grid(tuple(lo), tuple(hi), .0135); x, y, z = p = g.p
            r1, r2 = .05 * s.w * min(1, k * 1.1), .041 * s.w * min(1, k * 1.1)
            sl = SU(SU(ell(p, sh + (-sd * .012, 0, -.02), (.056 * s.w, .062, .058)), cone(p, sh, el, r1, r2), .03), cone(p, el, wr + (0, 0, .03), r2, wide), .03)
            bend = np.exp(-((z - el[2]) / .05) ** 2) + .6 * np.exp(-((z - wr[2] - .06) / .04) ** 2) + .25
            sl = sl + np.sin(z * 130 + x * 60 * sd + 9 * noise(x, y, z, .12, 4)) * .0032 * bend + (noise(x, y, z, .05, 9) - .5) * .007
            if bare: sl = np.maximum(sl, el[2] - .02 - z)
            else: sl = cut(np.maximum(sl, wr[2] + .025 - z), cone(p, wr + (0, 0, .07), wr - (0, 0, .05), wide - .014, wide - .012), .006)
            arm = cone(p, el, wr, .042, .029)
            dn = (tip - wr) / np.linalg.norm(tip - wr)
            pm = wr + dn * .05
            hand = SU(arm, ell(p, pm + (0, .004, 0), (.021, .042, .052)), .02)
            for i in range(4):
                b = pm + dn * .04 + (0, -.026 + i * .0185, 0); a = b + dn * .038 + (-sd * .006, .004, 0); e = a + dn * .026 + (-sd * .016, .006, 0)
                hand = SU(hand, U(cone(p, b, a, .0105, .0095), cone(p, a, e, .0095, .0075)), .006)
            hand = SU(hand, cone(p, pm + (0, .03, .012), pm + (-sd * .012, .062, -.03), .0125, .009), .01)
            f = U(sl, hand)
            mats = [s.mat("cloth", "main" if not c.get("sleeves") else "under"), s.mat("leather", "gloves") if gl else s.mat("skin"), s.mat("cloth", "trim")]
            cz = wr[2] + .06
            ob = sc.to_object("arm", g, f, mats, pk := (lambda P, sl=sl, g=g: np.where(sc.sample(sl, g.lo, g.res, P) < .006, np.where((P[:, 2] < cz) & (not bare), 2, 0), 1)), 2800, .05, .3)
            if not bare: slice_(ob, pk, [((0, 0, cz), (0, 0, 1))])
            s.put(ob, None, ("upper_arm" + n, "forearm" + n, "hand" + n))

    def over(s):
        c, k, w = s.c, s.k, s.w
        if c.get("cloak"):
            z0 = c["cloak"]; g = Grid((-.52, -.55, z0 * k - .04), (.52, .42, 1.62 * k), .02); x, y0, z = g.p
            y = y0 - np.interp(z / k, [.9, 1.5], [0, s.st]) + .02
            t = np.arctan2(x, y); wob = 2 * noise(x, y0, z, .4, 3); low = sstep(1.45 * k, z0 * k, z)
            prof = [(z0 * k, .36 * w), (1.0 * k, .315 * w), (1.36 * k, .285 * w), (1.44 * k, .262 * w), (1.5 * k, .205 * w), (1.55 * k, .125), (1.62 * k, .095)]
            d = np.abs(lathe((x, y, z), (0, 0, 0), prof, 1, .82, lambda a, zz: 1 + low * (.07 * np.sin(t * 9 + wob) + .03 * np.sin(t * 19 + wob)))) - .021
            open_ = np.radians(max(c.get("open", 0), 92 if z0 > .4 else 60)) * (.45 + .55 * sstep(1.5 * k, 1.1 * k, z))
            d = np.maximum(d, (open_ - np.abs(t)) * np.hypot(x, y)); d = np.maximum(d, z0 * k + .05 * noise(x, y0, 0 * z, .12, 6) - z)
            pk = lambda P: ((P[:, 2] < z0 * k + .085)).astype(int) if c.get("edge") else np.zeros(len(P), int)
            ob = sc.to_object("cloak", g, d, [s.mat("cloth", "cloak"), s.mat("cloth", "trim")], pk, 5600, .3, .4); slice_(ob, pk, [((0, 0, z0 * k + .085), (0, 0, 1))])
            s.put(ob, None, ("hips", "spine", "chest"))
            s.m.ball(.024, (0, .13 + s.st, 1.475 * k), s.mat("metal", "trim", .4, .8), "chest", scale=(1, .5, 1), segs=10, rings=6)
        if c.get("scarf"):
            g = Grid((-.24, -.2, 1.42 * k), (.24, .26, 1.7 * k), .0135); x, y, z = p = g.p; y = y - s.st
            t = np.arctan2(x, y); d = np.hypot(np.hypot(x, y * 1.12) - .098, (z - 1.545 * k + .035 * np.cos(t)) * .7) - .036
            d = d + .009 * np.sin((z + .05 * np.cos(t)) * 130 + 3 * noise(x, y, z, .1, 2))
            s.put(sc.to_object("scarf", g, d, [s.mat("cloth", "scarf")], None, 2000, .01, .3), None, ("chest", "neck"))
        if c.get("apron"):
            g = Grid((-.26, -.02, .42 * k), (.26, .36, 1.42 * k), .0155); x, y, z = g.p
            r = np.interp(z / k, [.42, .95, 1.05, 1.36], [.275, .222, .198, .215]) * w; t = np.arctan2(x, y)
            d = np.abs((np.hypot(x, (y - s.st * .6) / .78) - r * (1 + .03 * np.sin(t * 8 + 2 * noise(x, y, z, .3, 2)))) * .78) - .014
            d = np.maximum(d, np.abs(x) - np.interp(z / k, [.4, 1.02, 1.1, 1.42], [.22, .2, .12, .1])); d = np.maximum(d, np.maximum(.46 * k - z, z - 1.38 * k)); d = np.maximum(d, -y)
            s.put(sc.to_object("apron", g, d, [s.mat("leather", "apron")], None, 2200, .2, .3), None, LEGS)

    # ---------------------------------------------------------------- finish
    def hold(s, side="R"):
        n = "." + side; h = Vector(s.m.bones["hand" + n][0]).lerp(Vector(s.m.bones["hand" + n][1]), .62)
        return h, "hand" + n

    def build(s):
        s.head(); s.body()
        for fn in s.c.get("props", ()): fn(s)
        for part in s.m.parts:
            me = bpy.data.meshes.new("part"); part.bm.to_mesh(me); part.bm.free(); me.materials.append(part.mat)
            at = me.color_attributes.new("Col", "BYTE_COLOR", "POINT"); at.data.foreach_set("color", np.tile([.9, .35, 0, 1], len(me.vertices)))
            ob = bpy.data.objects.new("part", me); bpy.context.scene.collection.objects.link(ob); s.put(ob, part.bone, part.allowed or None)
        arm = s.m._armature()
        for ob, bone, allowed in s.obs: weights(s.m, ob, bone, allowed); boxuv(ob)
        bpy.ops.object.select_all(action="DESELECT")
        for ob, _, _ in s.obs: ob.select_set(True)
        body = s.obs[0][0]; bpy.context.view_layer.objects.active = body; bpy.ops.object.join(); body.name = s.n.capitalize()
        body.data.color_attributes.active_color = body.data.color_attributes["Col"]
        body.parent = arm; md = body.modifiers.new("Armature", "ARMATURE"); md.object = arm
        for a in clips(s.c): EK.clip(arm, *a)
        os.makedirs(OUT, exist_ok=True); os.makedirs(SRC, exist_ok=True)
        bpy.ops.wm.save_as_mainfile(filepath=os.path.join(SRC, s.n + ".blend"), compress=True)
        bpy.ops.object.select_all(action="DESELECT"); arm.select_set(True); body.select_set(True); bpy.context.view_layer.objects.active = arm
        p = os.path.join(OUT, s.n + ".glb")
        bpy.ops.export_scene.gltf(filepath=p, export_format="GLB", use_selection=True, export_animations=True, export_animation_mode="NLA_TRACKS", export_force_sampling=True, export_frame_step=2,
                                  export_skins=True, export_yup=True, export_vertex_color="ACTIVE")
        print("PERSON", s.n, sum(len(q.vertices) - 2 for q in body.data.polygons), os.path.getsize(p) // 1024, "kb")


def mix(a, b, t):
    q = lambda c: [int(c[i:i + 2], 16) for i in (1, 3, 5)]
    return "#%02x%02x%02x" % tuple(int(u + (v - u) * t) for u, v in zip(q(a), q(b)))


def slice_(ob, pick, planes):
    """Cut the mesh along planes so colour borders are straight, then hand out materials again."""
    bm = bmesh.new(); bm.from_mesh(ob.data)
    for co, no in planes: bmesh.ops.bisect_plane(bm, geom=list(bm.verts) + list(bm.edges) + list(bm.faces), plane_co=co, plane_no=no, dist=1e-4)
    bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4]); bm.to_mesh(ob.data); bm.free(); me = ob.data
    if "custom_normal" in me.attributes: me.attributes.remove(me.attributes["custom_normal"])
    c = np.empty(len(me.polygons) * 3); me.polygons.foreach_get("center", c)
    me.polygons.foreach_set("material_index", np.asarray(pick(c.reshape(-1, 3)), np.int32)); me.polygons.foreach_set("use_smooth", np.ones(len(me.polygons), bool)); me.update()
    return ob


def shift(ob, v):
    n = len(ob.data.vertices); co = np.empty(n * 3); ob.data.vertices.foreach_get("co", co); ob.data.vertices.foreach_set("co", (co.reshape(-1, 3) + np.array(v)).ravel()); ob.data.update()


def rig(m, h, stoop, sw):
    k = h / 1.85; hz = .95 * k
    B = m.bone
    B("root", (0, 0, 0), (0, .3 * k, 0)); B("hips", (0, 0, hz), (0, 0, hz + .18 * k), "root")
    B("spine", (0, 0, hz + .18 * k), (0, stoop * .5, hz + .38 * k), "hips"); top = hz + .58 * k
    B("chest", (0, stoop * .5, hz + .38 * k), (0, stoop, top), "spine"); B("neck", (0, stoop, top), (0, stoop + .02, top + .1 * k), "chest"); B("head", (0, stoop + .02, top + .1 * k), (0, stoop + .03, top + .38 * k), "neck")
    sh = top - .055 * k
    for sd, n in ((1, ".R"), (-1, ".L")):
        x = sd * sw * k
        B("upper_arm" + n, (x, stoop, sh), (x + sd * .035 * k, stoop, sh - .29 * k), "chest")
        B("forearm" + n, (x + sd * .035 * k, stoop, sh - .29 * k), (x + sd * .05 * k, stoop + .03, sh - .55 * k), "upper_arm" + n)
        B("hand" + n, (x + sd * .05 * k, stoop + .03, sh - .55 * k), (x + sd * .055 * k, stoop + .045, sh - .73 * k), "forearm" + n)
        a = sd * .1 * k
        B("thigh" + n, (a, 0, hz), (a, .02, hz * .53), "hips"); B("shin" + n, (a, .02, hz * .53), (a, 0, .09 * k), "thigh" + n); B("foot" + n, (a, 0, .09 * k), (a, .17 * k, .02), "shin" + n)


def weights(m, ob, bone, allowed):
    G = {n: ob.vertex_groups.new(name=n) for n in m.bones}
    n = len(ob.data.vertices)
    if bone: G[bone].add(list(range(n)), 1.0, "REPLACE"); return
    co = np.empty(n * 3); ob.data.vertices.foreach_get("co", co); co = co.reshape(-1, 3)
    names = [b for b in m.bones if (not allowed or b in allowed) and b != "root"]
    D = []
    for b in names:
        h, t = np.array(m.bones[b][0]), np.array(m.bones[b][1]); ab = t - h
        u = np.clip((co - h) @ ab / (ab @ ab), 0, 1); q = np.linalg.norm(co - h - u[:, None] * ab, axis=1)
        if b.endswith(".L"): q = q + np.clip(co[:, 0] + .03, 0, 1) * 4
        if b.endswith(".R"): q = q + np.clip(.03 - co[:, 0], 0, 1) * 4
        D.append(q)
    W = 1 / (np.array(D).T + .035) ** 4; W /= W.sum(1, keepdims=True); W[W < .05] = 0; W /= W.sum(1, keepdims=True)
    for j, b in enumerate(names):
        for i in np.nonzero(W[:, j])[0]: G[b].add([int(i)], float(W[i, j]), "REPLACE")


def boxuv(ob):
    me = ob.data
    while me.uv_layers: me.uv_layers.remove(me.uv_layers[0])
    uv = me.uv_layers.new(name="UVMap")
    for p in me.polygons:
        a = max(range(3), key=lambda i: abs(p.normal[i]))
        for li in p.loop_indices:
            v = me.vertices[me.loops[li].vertex_index].co; uv.data[li].uv = ((v.y, v.z) if a == 0 else (v.x, v.z) if a == 1 else (v.x, v.y))


def clips(c):
    A = lambda r=8, l=8: {"upper_arm.R": (4, 0, -r), "upper_arm.L": (4, 0, l), "forearm.R": (14, 0, 0), "forearm.L": (14, 0, 0)}
    rest = {**A(), **c.get("pose", {})}
    P = lambda **k: {**rest, **{a.replace("_R", ".R").replace("_L", ".L"): b for a, b in k.items()}}
    sway = {1: P(), 40: P(chest=(2, 0, 1), head=(-2, 10, 0), hips=(0, 0, 1.5)), 80: P(chest=(0, 0, 0), head=(3, -6, 0)), 120: P()}
    talk = {1: P(), 14: P(upper_arm_R=(34, 0, -14), forearm_R=(62, 0, 0), head=(-4, -6, 0)), 30: P(upper_arm_R=(24, 0, -22), forearm_R=(46, 20, 0), head=(5, 5, 0), chest=(3, 4, 0)),
            48: P(upper_arm_R=(30, 0, -10), forearm_R=(70, 0, 0), upper_arm_L=(18, 0, 12), forearm_L=(40, 0, 0), head=(-3, 0, 0)), 64: P()}
    walk = {}
    for i, f in enumerate((1, 9, 17, 25, 33)):
        a = (1, 0, -1, 0)[i % 4]; u = i % 4
        walk[f] = {"thigh.R": (22 * a, 0, 0), "thigh.L": (-22 * a, 0, 0), "shin.R": (-38 if u == 3 else -6, 0, 0), "shin.L": (-38 if u == 1 else -6, 0, 0), "upper_arm.R": (-15 * a, 0, -7), "upper_arm.L": (15 * a, 0, 7),
                   "forearm.R": (18, 0, 0), "forearm.L": (18, 0, 0), "spine": (3, 4 * a, 0), "root": {"loc": (0, 0, -.02 if a else .015)}}
    work = {1: P(upper_arm_R=(70, 0, -6), forearm_R=(70, 0, 0), upper_arm_L=(36, 0, 4), forearm_L=(60, 0, 0), spine=(14, 0, 0), head=(12, 0, 0)), 12: P(upper_arm_R=(118, 0, -8), forearm_R=(80, 0, 0), upper_arm_L=(36, 0, 4), forearm_L=(60, 0, 0), spine=(4, 6, 0), head=(12, 0, 0)),
            18: P(upper_arm_R=(48, 0, -4), forearm_R=(34, 0, 0), upper_arm_L=(38, 0, 4), forearm_L=(60, 0, 0), spine=(20, -4, 0), head=(14, 0, 0)), 34: P(upper_arm_R=(70, 0, -6), forearm_R=(70, 0, 0), upper_arm_L=(36, 0, 4), forearm_L=(60, 0, 0), spine=(14, 0, 0), head=(12, 0, 0))}
    sw = lambda a: P(upper_arm_R=(42, 0, -4 + a), forearm_R=(44, 0, 0), upper_arm_L=(30, 0, 6 + a), forearm_L=(70, 0, 0), spine=(14, a * 1.5, 0), head=(14, -a, 0), hips=(0, a * .6, 0))
    read = {1: P(upper_arm_R=(38, 0, 4), forearm_R=(78, 0, 0), upper_arm_L=(38, 0, -4), forearm_L=(78, 0, 0), head=(20, -5, 0)), 50: P(upper_arm_R=(38, 0, 4), forearm_R=(82, 0, 0), upper_arm_L=(38, 0, -4), forearm_L=(78, 0, 0), head=(22, 6, 0), chest=(2, 0, 0)),
            100: P(upper_arm_R=(38, 0, 4), forearm_R=(78, 0, 0), upper_arm_L=(38, 0, -4), forearm_L=(78, 0, 0), head=(20, -5, 0))}
    seat = lambda h: P(root={"loc": (0, 0, -.45 * c.get("h", 1.78) / 1.85)}, thigh_R=(82, 0, -5), thigh_L=(82, 0, 5), shin_R=(-84, 0, 0), shin_L=(-84, 0, 0), upper_arm_R=(30, 0, -4), upper_arm_L=(30, 0, 4), forearm_R=(48, 0, 0), forearm_L=(48, 0, 0), spine=(8, 0, 0), head=h)
    return [("Idle", 120, sway, True), ("Talk", 64, talk, True), ("Walk", 33, walk, True), ("Work", 34, work, True), ("Sweep", 60, {1: sw(-10), 30: sw(12), 60: sw(-10)}, True), ("Read", 100, read, True),
            ("Sit", 90, {1: seat((4, -8, 0)), 45: seat((8, 10, 0)), 90: seat((4, -8, 0))}, True)]


# ---------------------------------------------------------------------------------------- props
def staff(length=1.5, head=None, key="wood"):
    def f(s):
        h, b = s.hold(); s.col.setdefault("wood", "#4a3420"); w = s.mat("leather", "wood"); z0 = h.z - min(h.z - .02, length * .6)
        s.m.tube([(h.x, h.y + .03, z0), (h.x + .008, h.y + .036, h.z), (h.x, h.y + .03, z0 + length)], [.015, .017, .014], w, 7, b, jitter=.12); top = Vector((h.x, h.y + .03, z0 + length)); mt = s.mat("metal", "trim", .4, .8)
        if head == "hook": s.m.tube([top, top + Vector((0, .02, .1)), top + Vector((0, .12, .16)), top + Vector((0, .2, .09))], [.016, .014, .012, .003], mt, 6, b)
        if head == "spear": s.m.blade(.26, .034, .009, tuple(top), mt, b)
        if head == "broom":
            for i in range(26): a = i * 2.4; r = .02 + .05 * (i % 3) / 2; s.m.tube([(h.x + math.cos(a) * .015, h.y + .03 + math.sin(a) * .015, z0 + .26), (h.x + math.cos(a) * r, h.y + .03 + math.sin(a) * r, z0 + .01)], [.007, .003], s.mat("hair", "straw"), 4, b)
        if head == "lens": s.m.tube([top + Vector((.0, math.cos(i * math.pi / 10) * .1, .1 + math.sin(i * math.pi / 10) * .1)) for i in range(21)], .01, mt, 6, b, cap=False); s.m.ball(.088, tuple(top + Vector((0, 0, .1))), s.mat("eye", "#a8c4d8", .1), b, scale=(.12, 1, 1))
    return f


def pack(s):
    k = s.k; s.col.setdefault("pack", "#5a4630"); c = s.mat("leather", "pack")
    s.m.box((.32, .19, .4), (0, -.25 + s.st, 1.24 * k), c, "chest", bevel=.05, smooth=True); s.m.cyl(.075, .075, .42, (0, -.24 + s.st, 1.5 * k), s.mat("cloth", "under"), "chest", rot=(0, 90, 0), segs=12, bevel=.02)
    for x in (-.1, .1): s.m.tube([(x, -.17 + s.st, 1.42 * k), (x * 1.25, -.02 + s.st, 1.525 * k), (x * 1.3, .145 + s.st, 1.4 * k), (x * 1.5, .1 + s.st, 1.15 * k), (x * 1.4, -.17 + s.st, 1.08 * k)], .014, s.mat("leather", "boot"), 6, "chest", scale_xy=(1.6, .5))


def satchel(s):
    k = s.k; c = s.mat("leather", "boot"); s.m.box((.09, .2, .17), (-.235 * s.w, .02, .9 * k), c, "hips", bevel=.025, smooth=True); s.m.box((.1, .21, .08), (-.24 * s.w, .02, .955 * k), c, "hips", bevel=.02, smooth=True)
    s.m.tube([(-.22 * s.w, .05, 1.0 * k), (-.08, .165 + s.st, 1.25 * k), (.12, .1 + s.st, 1.49 * k), (.06, -.12 + s.st, 1.45 * k), (-.2 * s.w, -.09, 1.02 * k)], .011, c, 5, "chest", scale_xy=(1.8, .5))


def hammer(s):
    h, b = s.hold(); s.col.setdefault("wood", "#5a4028"); s.m.tube([h + Vector((0, -.1, 0)), h + Vector((0, .24, .0))], .014, s.mat("leather", "wood"), 7, b); s.m.box((.055, .06, .13), tuple(h + Vector((0, .25, 0))), s.mat("metal", "#5c5e62", .45, .9), b, bevel=.01)


def book(s):
    h, b = s.hold("L"); c = h + Vector((.05, .07, -.02)); s.m.box((.2, .025, .26), tuple(c), s.mat("leather", "trim"), b, rot=(8, 0, 0), bevel=.005); s.m.box((.185, .03, .245), tuple(c + Vector((0, .004, 0))), s.mat("cloth", "#d8cba8"), b, rot=(8, 0, 0), bevel=.003)


def jar(s):
    k = s.k
    for i, x in enumerate((-.13, .0, .14)): s.m.cyl(.026, .02, .075, (x * s.w, .145 + .02 * (i == 1), .97 * k), s.mat("glow", "#d8902c", .3, 0, "#c87820") if i == 1 else s.mat("eye", "#7a5a30", .3), "hips", segs=10, bevel=.006)


def shield(s):
    n = s.m.bones["forearm.L"]; c = Vector(n[0]).lerp(Vector(n[1]), .55) + Vector((-.085, .02, 0)); s.col.setdefault("shield", "#3f6250")
    s.m.shell((.05, .27, .27), tuple(c + Vector((.03, 0, 0))), EK.mat("leather_shield", s.col["shield"], .7), "forearm.L", lat=(-88, 88), lon=(180, 360), thick=.014, segs=18, rings=12); s.m.ball(.055, tuple(c + Vector((-.02, 0, 0))), s.mat("metal", "trim", .4, .8), "forearm.L", scale=(.6, 1, 1))
    s.m.tube([c + Vector((.03, math.cos(a * math.pi / 14) * .272, math.sin(a * math.pi / 14) * .272)) for a in range(29)], .011, s.mat("metal", "trim", .4, .8), 6, "forearm.L", cap=False)


def pauldron(s):
    for sd, n in ((1, ".R"), (-1, ".L")):
        q = Vector(s.m.bones["upper_arm" + n][0])
        for i in range(2): s.m.shell((.1 - .01 * i, .105, .085), (q.x + sd * .01, q.y, q.z + .005 - .045 * i), s.mat("leather", "apron") if "apron" in s.col else s.mat("leather", "boot"), "upper_arm" + n, lat=(-5, 88), lon=(0, 360), thick=.01, segs=14, rings=5)


def harness(s):
    """Orin's brass lens harness: crossed straps, an articulated arm of three lenses by the right eye."""
    k, st = s.k, s.st; b = s.mat("metal", "brass", .32, .9); lt = s.mat("leather", "boot"); gl = s.mat("eye", "#9fc4d6", .05)
    for x in (-1, 1): s.m.tube([(x * .16 * s.w, .1, 1.06 * k), (x * .03, .172 + st, 1.27 * k), (-x * .12, .1 + st, 1.49 * k), (-x * .1, -.12 + st, 1.44 * k), (0, -.155 + st, 1.27 * k), (x * .15 * s.w, -.09, 1.06 * k)], .013, lt, 6, "chest", scale_xy=(1.8, .5))
    ring = lambda c, r, bone, w=.007: (s.m.tube([Vector(c) + Vector((math.cos(a * math.pi / 9) * r, 0, math.sin(a * math.pi / 9) * r)) for a in range(19)], w, b, 6, bone, cap=False), s.m.ball(r * .95, c, gl, bone, scale=(1, .14, 1), segs=14, rings=8))
    s.m.cyl(.04, .04, .02, (0, .178 + st, 1.27 * k), b, "chest", rot=(90, 0, 0), segs=16, bevel=.005)
    for i, (x, z, r) in enumerate(((.1, 1.16, .034), (-.1, 1.17, .028), (.115, 1.36, .024))): ring((x, .19 + st - .02 * (i == 2), z * k), r, "chest")
    ey = s.at + np.array([.0, 0, 0]); K = s.K; e = Vector((ey[0] + .122 * K, ey[1] + .47 * K, ey[2] + .476 * K)); t = Vector((ey[0] + .39 * K, ey[1] - .02 * K, ey[2] + .62 * K))
    ring(tuple(e), .034, "head", .006); ring(tuple(e + Vector((.045, .035, .035))), .025, "head", .005); s.m.tube([t, t + Vector((.03, .06, .02)), e + Vector((.034, 0, .008))], .006, b, 5, "head"); s.m.cyl(.022, .022, .02, tuple(t), b, "head", rot=(0, 90, 0), segs=12)
    s.m.tube([(s.at[0] + math.sin(a) * .4 * K, s.at[1] - .08 * K + math.cos(a) * .5 * K, s.at[2] + .7 * K) for a in np.linspace(0, 2 * math.pi, 25)], .009, lt, 5, "head", cap=False, scale_xy=(.6, 1.6))


def rope(s):
    for i in range(4): s.m.tube([(math.sin(a) * (.17 + .008 * i) * .9 + .02, .02 + math.cos(a) * .165 + s.st, 1.27 * s.k + math.sin(a) * .2 + i * .012) for a in np.linspace(0, 2 * math.pi, 25)], .012, s.mat("hair", "#a08a5c"), 5, "chest", cap=False)


def chain(s):
    s.m.tube([(math.sin(a) * .13, .06 + math.cos(a) * .13 + s.st, 1.43 * s.k - max(0, math.cos(a)) * .13) for a in np.linspace(0, 2 * math.pi, 29)], .008, s.mat("metal", "brass", .3, .9), 5, "chest", cap=False); s.m.cyl(.036, .036, .012, (0, .195 + s.st, 1.29 * s.k), s.mat("metal", "brass", .3, .9), "chest", rot=(90, 0, 0), segs=16, bevel=.004)


def keys(s):
    for i in range(3): s.m.box((.012, .008, .08), (.17 * s.w + .014 * i, .11, .95 * s.k - .012 * i), s.mat("metal", "brass", .35, .9), "hips", rot=(0, 10 * (i - 1), 0), bevel=.002)


B = "brass"
CAST = {
    # ---- Vareth
    "nera": dict(h=1.74, fem=1, style="tunic", hair="braid", cloak=.5, open=70, edge=1, scarf=1, props=(staff(1.55, "hook"), satchel), col=dict(skin="#a87452", hair="#2a1c12", main="#4d5b34", under="#9a8a62", trim="#7a6034", cloak="#5c4128", scarf="#7c8a4a", legs="#3c3324", iris="#5a7a3a")),
    "hollis": dict(h=1.8, build=1.2, belly=.5, jaw=1.12, nose=1.3, age=1, style="tunic", hair="bald", beard=.45, apron=1, bare=1, props=(hammer,), col=dict(skin="#c89470", hair="#7a6450", main="#7a5a38", under="#b09a70", apron="#5c4028", trim="#5a4228", legs="#3a3228")),
    "aune": dict(h=1.6, stoop=.07, fem=1, age=1, nose=1.2, style="dress", hair="bun", hood=1, apron=1, props=(jar, satchel), col=dict(skin="#c8a084", hair="#cfc8ba", main="#5e5a40", under="#b8a880", cloak="#4c4a34", apron="#a89468", trim="#8a6a3a")),
    "sefa": dict(h=1.8, fem=1, jaw=1.05, style="tunic", hair="bun", props=(staff(2.05, "spear"), shield, pauldron), scarf=1, col=dict(skin="#7c5238", hair="#17110d", main="#3c4a36", under="#7a6c4c", scarf="#8a3a28", trim="#8d9498", apron="#4a3624", legs="#332c22")),
    "dov": dict(h=1.72, stoop=.03, style="coat", hair="short", cap="soft", props=(pack,), col=dict(skin="#c29270", hair="#5a4028", main="#3f5866", under="#a89a78", cap="#7a4a2c", trim="#7a6a48")),
    "ketter": dict(h=1.66, stoop=.12, age=1, nose=1.5, style="coat", hair="long", beard=1.0, cloak=.6, props=(staff(1.15),), col=dict(skin="#c49a7e", hair="#d8d2c4", main="#5a4632", under="#8a7a5c", cloak="#54483a", trim="#8a7048")),
    "wren": dict(h=1.68, fem=1, style="tunic", hair="short", scarf=1, bare=1, props=(satchel, rope), col=dict(skin="#d0a080", hair="#a05a28", main="#5a6a3c", under="#b0a078", scarf="#c08a3c", legs="#4a3c28", trim="#6a5230", iris="#3a7a6a")),
    "ama": dict(h=1.5, fem=1, head=1.05, style="tunic", hair="long", cloak=.8, props=(pack,), col=dict(skin="#8c5e40", hair="#1e1610", main="#8a6a2c", under="#c0aa78", cloak="#6e4a26", trim="#5a4424", legs="#4a4030")),
    "tobin": dict(h=1.78, stoop=.06, age=1, style="coat", hood=1, beard=.4, props=(staff(1.6, "hook"), pack), col=dict(skin="#ac8062", hair="#4a3826", main="#4a4636", under="#7a6e54", cloak="#3c4238", trim="#6a5a3c")),
    "vh_wood": dict(h=1.82, build=1.1, jaw=1.1, style="tunic", hair="short", beard=.35, bare=1, props=(hammer,), col=dict(skin="#b88460", hair="#6a4020", main="#6a4230", under="#a8946a", trim="#4a3a24")),
    "vh_weaver": dict(h=1.66, fem=1, style="dress", hair="braid", apron=1, props=(), col=dict(skin="#d2a486", hair="#8a6236", main="#5a6e78", under="#c4b48c", apron="#b8a478", trim="#8a4a34")),
    "vh_sweep": dict(h=1.7, style="tunic", age=1, hair="short", cap="soft", props=(staff(1.45, "broom"),), col=dict(skin="#8a5c40", hair="#5c5650", main="#6e6440", under="#94845c", cap="#4c5a3a", straw="#b09448", trim="#5c4c2c")),
    "vh_child": dict(h=1.22, head=1.32, style="tunic", hair="short", scarf=1, props=(), col=dict(skin="#cc9a78", hair="#6a4424", main="#8a5a34", under="#b0a070", scarf="#5a7a48", trim="#5a4628")),
    # ---- Sanctuary
    "joric": dict(h=1.77, build=1.08, stoop=.05, age=1, jaw=1.1, nose=1.2, style="coat", hair="short", beard=.3, cloak=.72, open=80, props=(satchel, keys), col=dict(skin="#b88866", hair="#8a8076", main="#4e3a30", under="#8a7a5e", cloak="#5e1f1e", trim="#9a7a42", brass="#a88444")),
    # ---- Aetherion
    "orin": dict(h=1.75, nose=1.2, waist=.15, style="coat", hair="short", scarf=1, gloves=1, props=(harness, satchel), col=dict(skin="#b07a56", hair="#241a16", main="#2f3d5e", under="#d2c4a0", trim="#a8823c", scarf="#b0683a", gloves="#1c1a20", brass="#b8903e", legs="#4a4238", iris="#6a4a2a")),
    "halden": dict(h=1.82, age=1, nose=1.3, style="robe", hair="bald", beard=.8, cloak=.3, open=52, edge=1, panel=.075, sleeve=.095, props=(staff(1.7, "lens"), chain), col=dict(skin="#c8a088", hair="#dcd8d0", main="#d0c6ae", under="#28385c", cloak="#2a3a62", trim="#b08c44", brass="#b8903e")),
    "ione": dict(h=1.7, fem=1, style="robe", hair="bun", panel=.07, sleeve=.08, props=(book, chain), col=dict(skin="#6e4630", hair="#14100e", main="#33476e", under="#d8caa6", trim="#b89048", brass="#b8903e")),
    "perrin": dict(h=1.64, stoop=.05, age=1, fem=1, style="dress", hair="bun", apron=1, cap="round", props=(jar,), col=dict(skin="#cfa68a", hair="#b8b0a4", main="#7a8c84", under="#d8ccb0", cap="#c8b88c", apron="#8c7a54", trim="#a88a50")),
    "cass": dict(h=1.8, fem=1, jaw=1.08, build=1.04, style="tunic", hair="short", bare=1, gloves=1, props=(rope, satchel), col=dict(skin="#94643f", hair="#3a2416", main="#a4683a", under="#cbb98e", trim="#6a5434", gloves="#3a2a1e", legs="#3c4456")),
    "ae_scholar": dict(h=1.76, style="robe", hair="long", panel=.08, sleeve=.085, props=(book,), col=dict(skin="#d0a88c", hair="#a88a5c", main="#8a94a8", under="#e0d6bc", trim="#a8863e")),
    "ae_keeper": dict(h=1.72, fem=1, style="coat", hair="braid", cap="round", props=(staff(1.45, "broom"),), col=dict(skin="#8a5a3e", hair="#2a1a14", main="#c2b590", under="#34466c", cap="#2f4068", trim="#a8863e", straw="#b8a060")),
    "ae_crew": dict(h=1.8, build=1.1, beard=.3, style="tunic", hair="short", bare=1, props=(hammer,), col=dict(skin="#bc8a68", hair="#4a3020", main="#4e5c72", under="#c6b68e", trim="#8a6a38")),
}

want = sys.argv[sys.argv.index("--") + 1].split(",") if "--" in sys.argv else list(CAST)
for n in want: Person(n, **CAST[n]).build()
