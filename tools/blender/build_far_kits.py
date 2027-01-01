"""Ashen Reach's gothic basalt and the Drowned Kingdom's domed limestone, from the same masonry moves as Aetherion's city
(build_aetherion_city.py) with their own arches, roofs and spires, plus each land's own machinery and furniture.

  blender -b --factory-startup --python tools/blender/build_far_kits.py -- ashen|drowned [job,job]
Writes assets/environments/<region>/<as|dk>_*.glb. Material names stay ae_*; far_art.gd gives them each land's stone.
"""
import inspect
import math
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_aetherion_city as C
from build_aetherion_city import A3, B, D, F, G, L, TAU, cb, grow, ngon, rect

A = sys.argv[sys.argv.index("--") + 1:]
WHO = A[0]
PRE = {"ashen": "as_", "drowned": "dk_", "frost": "fb_", "depths": "hd_"}[WHO]
cb.OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "environments", WHO)
Base = C.Mesh
_mat = cb.M
def _named(n):
    """Materials only these lands have; the game paints them by name."""
    if n.startswith(("ae_char", "ae_pane")):
        return C.bpy.data.materials.get(n) or C.bpy.data.materials.new(n)
    return _mat(n)
cb.M = _named
GLOW, IRON, WOOD, CLOTH = "ae_glow", "ae_dark", "ae_wood", "ae_cloth"


class Far(Base):
    def save(s, name, *a):
        s.leaf = []
        if WHO == "ashen":
            s.lift = .16
        super().save(PRE + name.replace("ae_city_", ""), *a)

    def ivy(s, *a, **k):
        pass

    # ---- shared turned things
    def tube(s, pts, r, m=L, n=8):
        """A round bar through points; r a number or one per point."""
        pts = [A3(*p) for p in pts]
        r = r if isinstance(r, (list, tuple)) else [r] * len(pts)
        k = len(s.V)
        for i, p in enumerate(pts):
            d = pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]
            d /= np.linalg.norm(d) + 1e-9
            x = np.cross(d, A3(0, 0, 1) if abs(d[2]) < .9 else A3(1, 0, 0)); x /= np.linalg.norm(x)
            y = np.cross(d, x)
            s.V += [p + (x * math.cos(TAU * q / n) + y * math.sin(TAU * q / n)) * r[i] for q in range(n)]
            s.C += [.2] * n
        for i in range(len(pts) - 1):
            for q in range(n):
                w = (q + 1) % n
                s.Q.append((k + i * n + q, k + i * n + w, k + i * n + n + w, k + i * n + n + q)); s.M.append(m); s.Sm.append(True)

    def ring(s, c, R, r, m=L, ax="y", n=28, k=8, a0=0.0, a1=TAU):
        P = []
        for i in range(n + 1):
            t = a0 + (a1 - a0) * i / n
            e = {"y": (math.cos(t) * R, 0, math.sin(t) * R), "z": (math.cos(t) * R, math.sin(t) * R, 0), "x": (0, math.cos(t) * R, math.sin(t) * R)}[ax]
            P.append(A3(*c) + A3(*e))
        s.tube(P, r, m, k)


CAP = [None]          # a span keeps its arch under its deck


def span():
    CAP[0] = -1.25
    try:
        C.bridge()
    finally:
        CAP[0] = None


class Ash(Far):
    """Pointed arches, steep iron roofs, black spires."""
    def arc(s, uc, a, sill, sp, rise=None, n=None):
        n = n or (10 if s.fine else 6)
        r = (rise or a * 1.12) * 1.45
        r = r if CAP[0] is None else min(r, CAP[0] - sp)
        o = []
        for i in range(n + 1):
            q = i / n * 2 - 1                                  # -1 left springing .. 0 apex .. 1
            t = (1 - abs(q)) * math.pi / 3
            o.append((uc + math.copysign(1, q) * (2 * a * math.cos(t) - a) if q else uc, sp + r * math.sin(t) / math.sin(math.pi / 3)))
        return [(uc - a, sill)] + o + [(uc + a, sill)]

    def pinnacle(s, c, k=1.0, gold=True):
        q = math.sqrt(2)
        s.turn(c, [(a * k, b * k * q) for a, b in [(0, .46), (.2, .46), (.3, .34), (1.7, .30), (1.76, .48), (1.95, .48), (2.0, .3)]], 4, flat=True, turn=.5, g=.35)
        s.turn(c, [(2.0 * k, .30 * k * q), (5.6 * k, .03 * k)], 4, flat=True, turn=.5, g=.3)
        if s.fine and k > .5:
            for z in (2.8, 3.6, 4.4):
                s.turn((c[0], c[1], c[2] + z * k), [(-.08 * k, .02), (0, .30 * k * (5.9 - z) / 3), (.14 * k, .02)], 4, flat=True, turn=0, g=.6)

    def dome(s, c, r, k=1.0, n=24, ribs=8, m=B, tip=1.0):
        h = r * 3.1 * k
        s.turn(c, [(0, r * 1.12), (.12 * r, r * 1.12), (.3 * r, r * .92), (h * .55, r * .40), (h, r * .03)], 8, m, flat=True, turn=.5, g=.25)
        for i in range(8):
            t = TAU * (i + .5) / 8
            p = [A3(c[0] + math.cos(t) * q, c[1] + math.sin(t) * q, c[2] + z) for z, q in ((.3 * r, r * .98), (h * .55, r * .43), (h, r * .03))]
            s.tube(p, [r * .045, r * .03, r * .01], L, 4)
        s.turn((c[0], c[1], c[2] + h - .1 * tip), [(0, .10 * tip), (.5 * tip, .26 * tip), (.7 * tip, .08 * tip), (2.4 * tip, .01)], 6, G)


class Sea(Far):
    """Round and horseshoe arches, onion domes in green copper, pearls."""
    def arc(s, uc, a, sill, sp, rise=None, n=None):
        n = n or (12 if s.fine else 6)
        r = (rise or a * 1.12)
        o = []
        for i in range(n + 1):
            t = math.pi * i / n
            ogee = .16 * r * max(0, 1 - abs(math.cos(t)) * 4)
            z = sp + r * math.sin(t) ** .94 + ogee
            o.append((uc - a * math.cos(t), z if CAP[0] is None else min(z, CAP[0])))
        return [(uc - a, sill)] + o + [(uc + a, sill)]

    def dome(s, c, r, k=1.0, n=24, ribs=8, m=B, tip=1.0):
        pr = [(0, .92), (.12, 1.04), (.34, 1.13), (.58, 1.10), (.84, .92), (1.06, .66), (1.24, .40), (1.42, .20), (1.62, .08), (1.80, .03)]
        pr = [(z * r * k, q * r) for z, q in pr]
        s.turn(c, pr, n if s.fine else 12, m, soft=True)
        for i in range(ribs):
            t = TAU * (i + .5) / ribs
            s.tube([A3(c[0] + math.cos(t) * q * 1.01, c[1] + math.sin(t) * q * 1.01, c[2] + z) for z, q in pr], [max(r * .028 * (1 - .06 * i2), .01) for i2 in range(len(pr))], G, 4)
        s.turn((c[0], c[1], c[2] + pr[-1][0] - .1 * tip), [(0, .10 * tip), (.2 * tip, .28 * tip), (.45 * tip, .28 * tip), (.6 * tip, .08 * tip), (.8 * tip, .16 * tip), (1.0 * tip, .05 * tip), (2.0 * tip, .01)], 10, G)

    def pinnacle(s, c, k=1.0, gold=True):
        s.turn(c, [(0, .5 * k), (.2 * k, .5 * k), (.3 * k, .34 * k), (1.3 * k, .30 * k), (1.4 * k, .5 * k), (1.55 * k, .5 * k)], 8, g=.35)
        s.turn((c[0], c[1], c[2] + 1.55 * k), [(0, .3 * k), (.2 * k, .46 * k), (.5 * k, .40 * k), (.75 * k, .18 * k), (1.2 * k, .03 * k)], 10, B, soft=True)


M = Sea if WHO == "drowned" else Ash
C.Mesh = M


def redo(fn, *swaps):
    """One of the city's own builders with some words changed."""
    src = inspect.getsource(fn)
    for a, b in swaps:
        assert a in src, a
        src = src.replace(a, b)
    exec(src, C.__dict__)
    C.__dict__[fn.__name__]()


def lod():
    pass


# ------------------------------------------------------------------ Ashen Reach
def hovel(name, w, d, floors, seed, chim=1, ruin=0.0):
    """Miners' houses: thick battered walls, buttressed corners, a steep roof and a heavy chimney."""
    s = M(seed)
    P = rect(w, d)
    fh = 3.4
    s.mould(P, -2.4, [(.7, 0), (.45, 2.4), (.12, 3.0), (.12, 3.2), (0, 3.3)], cap=False)
    for i in range(floors):
        z = .5 + i * fh
        f = F(P[2], P[3])
        s.storey(P, z, fh, 3.4, .42, 1.3, D, .45, .3, .4, plain=(2,) if i == 0 else (), dent=False)
        if i == 0:
            t = z + fh - .4 * .95
            u = f.l * .5
            s.pierced(f, u - 1.5, u + 1.5, z - .5, t, u, .85, z - .5, z + 1.2, .55, WOOD, .28, .18)
            for q0, q1 in ((0, u - 1.5), (u + 1.5, f.l)):
                s.pierced(f, q0, q1, z - .5, t, (q0 + q1) / 2, .36, z + 1.0, z + 1.6, .4, D, .18, .1)
    H = .5 + floors * fh
    for i in range(4):
        f = F(P[i], P[(i + 1) % 4])
        for u in (.35, f.l - .35):
            s.buttress(f, u, -1.0, H - .5, .8, .75, 0)
    k = min(w, d) + .55
    R = rect(w + .55, d + .55)
    s.mould(R, H - .05, [(0, 0), (.08, .06), (.08, .2), (-k * .5, k * .80), (-k * .985, k * 1.75)], B, True)
    for q in (-1, 1):
        s.turn((q * max(w - d, .0) if w > d else 0, q * max(d - w, 0) if d > w else 0, H + k * 1.72), [(0, .2), (.4, .1), (.6, .16), (1.7, .01)], 6, G)
    for c in range(chim):
        x = (-1) ** c * w * .62
        s.mould(rect(.55, .5, (x, -d * .5)), H - .4, [(0, 0), (0, k * 1.5), (.14, k * 1.55), (.14, k * 1.55 + .3), (0, k * 1.55 + .36), (-.05, k * 1.55 + .9)], L)
    if floors > 1:                                            # a gallery on iron brackets
        f = F(P[2], P[3])
        s.block(f, .6, f.l - .6, .5 + fh - .1, .5 + fh + .1, 0, 1.1, WOOD, .03)
        for u in np.linspace(.8, f.l - .8, 4):
            s.block(f, u - .07, u + .07, .5 + fh + .1, .5 + fh + 1.0, .95, 1.09, IRON, 0)
            s.block(f, u - .07, u + .07, fh - .3, fh + .4, 0, .9, IRON, 0)
        s.block(f, .6, f.l - .6, .5 + fh + .95, .5 + fh + 1.05, .93, 1.1, IRON, 0)
    s.save(name)


def shell(name, w, d, seed):
    """A house after the fire: four broken walls, charred beams."""
    s = M(seed)
    P = rect(w, d)
    s.mould(P, -2.4, [(.6, 0), (.4, 2.4), (.12, 3.0)], cap=False)
    for i in range(4):
        f = F(P[i], P[(i + 1) % 4])
        b = F(P[(i + 1) % 4], P[i])
        n = 6
        hs = [s.rs.uniform(1.0, 4.6) for _ in range(n)]
        for j in range(n):
            u0, u1 = f.l * j / n, f.l * (j + 1) / n
            if i == 2 and j in (2, 3):
                continue
            s.block(f, u0, u1, 0, hs[j], -.55, 0, L, .06)
    for j in range(5):
        x = -w + 2 * w * (j + .5) / 5
        a, b = s.rs.uniform(1.5, 4.4), s.rs.uniform(.1, 3.4)
        s.tube([(x, -d + .4, a), (x + s.rs.uniform(-1, 1), d - .4, b)], .15, "ae_char", 5)
    s.save(name, 10)


def spire():
    C.tower("spire", 4.4, (12, 10, 9), 7.5, 2.8, False, 24, 41)


def furnace():
    """A hillside blast furnace, 13 m: battered stack, arched mouth, iron bands."""
    s = M(51)
    P = rect(4.6, 4.0)
    s.mould(P, -.5, [(.7, 0), (.5, .9), (0, 1.4)], cap=False)
    for i in range(4):
        f = F(P[i], P[(i + 1) % 4])
        if i == 2:
            s.pierced(f, 0, f.l, .8, 7.4, f.l / 2, 1.7, .8, 2.6, 1.6, GLOW, .5, .35, rise=1.7)
        else:
            s.pierced(f, 0, f.l, .8, 7.4, f.l / 2, .7, 2.0, 3.6, .6, IRON, .3, .15)
        for u in (.5, f.l - .5):
            s.buttress(f, u, 0, 7.0, 1.0, 1.0, 0)
    s.cornice(P, 7.4, 1.0)
    s.mould(rect(4.0, 3.5), 7.4, [(0, 0), (-.9, 3.4), (-.9, 5.4), (-.6, 5.7), (-.6, 6.2), (-1.3, 6.3)], L)
    for z, o in ((8.4, -.2), (10.2, -.7), (12.0, -.85)):
        s.mould(grow(rect(4.0, 3.5), o), z, [(0, 0), (.1, .02), (.1, .34), (0, .36)], IRON, False)
    s.turn((0, 0, 13.6), [(0, 2.1), (.1, 2.0)], 8, GLOW)
    s.save("furnace")


def anvil():
    s = M(52)
    s.mould(rect(1.7, 1.2), 0, [(.5, 0), (.5, .5), (.25, .6), (0, 1.0), (-.25, 1.5), (0, 2.0)], IRON)
    s.mould(rect(2.7, 1.25), 2.0, [(0, 0), (.1, .1), (.1, 1.0), (0, 1.1)], IRON)
    s.turn((2.6, 0, 2.55), [(0, .01)], 4)
    s.tube([(2.6, 0, 2.6), (3.6, 0, 2.75), (4.6, 0, 2.95), (5.3, 0, 3.12)], [.55, .42, .22, .03], IRON, 10)
    s.block(F((-3.4, -1.0), (-2.6, -1.0)), 0, .8, 2.6, 3.1, -2.0, 0, IRON, .06)
    s.save("anvil")


def hammer():
    """The great drop hammer: head hangs from the origin, 6 m of haft above."""
    s = M(53)
    s.cube((0, 0, 1.1), (1.5, 1.1, 1.1), IRON, .14)
    for z in (.5, 1.7):
        s.cube((0, 0, z), (1.58, 1.18, .14), G, .04)
    s.cube((0, 0, 4.4), (.34, .34, 2.4), IRON, .06)
    s.ring((0, 0, 7.1), .45, .13, IRON)
    s.save("hammer")


def crucible():
    """The hanging crucible: 5 m bowl on trunnions; the origin is the axle."""
    s = M(54)
    s.turn((0, 0, 0), [(-3.4, .9), (-3.2, 1.6), (-2.2, 2.3), (-.4, 2.65), (1.2, 2.75), (1.4, 2.95), (1.75, 2.95), (1.75, 2.5), (1.2, 2.4)], 20, IRON)
    s.turn((0, 0, 1.15), [(0, 2.45), (.02, .0)], 20, GLOW)
    for z in (-2.0, -.2):
        s.turn((0, 0, z), [(-.18, 2.3 + (.32 if z > -1 else .05)), (-.15, 2.5 + (.3 if z > -1 else .02)), (.15, 2.5 + (.3 if z > -1 else .06)), (.18, 2.3 + (.35 if z > -1 else .1))], 20, G)
    for q in (-1, 1):
        s.tube([(q * 2.6, 0, 0), (q * 3.6, 0, 0)], .38, IRON, 10)
        s.tube([(q * 3.3, 0, 0), (q * 3.3, 0, 3.4), (q * 1.2, 0, 5.0), (0, 0, 5.4)], .22, IRON, 6)
    s.ring((0, 0, 5.8), .5, .14, IRON)
    s.save("crucible")


def gear():
    s = M(55)
    n = 18
    s.ring((0, 0, 0), 2.2, .28, IRON, "y", 36, 6)
    for i in range(n):
        t = TAU * i / n
        s.tube([(math.cos(t) * 2.3, 0, math.sin(t) * 2.3), (math.cos(t) * 2.85, 0, math.sin(t) * 2.85)], [.26, .18], IRON, 4)
    for i in range(6):
        t = TAU * i / 6
        s.tube([(0, 0, 0), (math.cos(t) * 2.2, 0, math.sin(t) * 2.2)], .15, G, 5)
    s.tube([(0, -.6, 0), (0, .6, 0)], .5, G, 12)
    s.save("gear")


def gantry():
    """A 12 m wide iron and basalt gantry, 11 m high, for the chains and crucible."""
    s = M(56)
    for x in (-5.4, 5.4):
        P = rect(.75, .95, (x, 0))
        s.mould(P, 0, [(.45, 0), (.45, .8), (.15, 1.1), (0, 1.3), (0, 9.4), (.3, 9.8), (.3, 10.3)], L)
        s.tube([(x, 0, 6.6), (x * .5, 0, 9.9)], .2, IRON, 6)
    s.cube((0, 0, 10.7), (6.9, .55, .4), IRON, .08)
    s.cube((0, 0, 11.3), (6.6, .8, .16), G, .04)
    for x in (-6, -3, 0, 3, 6):
        s.pinnacle((x, 0, 11.4), .55)
    s.save("gantry")


def pot():
    """Floor brazier, 2 m, and a standing lantern."""
    s = M(57)
    s.turn((0, 0, 0), [(0, .8), (.2, .8), (.3, .4), (1.0, .26), (1.2, .4), (1.5, .95), (1.75, 1.05), (1.9, 1.0), (1.75, .85)], 10, IRON)
    s.turn((0, 0, 1.62), [(0, .86), (.3, .5), (.42, .05)], 9, GLOW)
    for i in range(5):
        t = TAU * i / 5
        s.tube([(math.cos(t) * .95, math.sin(t) * .95, 1.5), (math.cos(t) * 1.25, math.sin(t) * 1.25, 2.1), (math.cos(t) * 1.1, math.sin(t) * 1.1, 2.5)], [.09, .07, .01], IRON, 5)
    s.save("brazier")
    s = M(58)
    s.mould(rect(.3, .3), 0, [(.2, 0), (.2, .3), (0, .5), (0, 2.6), (.16, 2.8)], L)
    s.cube((0, 0, 3.15), (.26, .26, .3), GLOW, .02)
    for q in rect(.3, .3):
        s.cube((q[0], q[1], 3.15), (.05, .05, .36), IRON, 0)
    s.dome((0, 0, 3.5), .42, .7, tip=.35)
    s.save("lamp")


def cart():
    s = M(59)
    for x in (-1.0, 1.0):
        for y in (-1.1, 1.1):
            s.ring((x, y, .7), .62, .07, WOOD, "x", 18, 5)
            for i in range(6):
                t = TAU * i / 6
                s.tube([(x, y, .7), (x, y + math.cos(t) * .6, .7 + math.sin(t) * .6)], .035, WOOD, 4)
    s.cube((0, 0, .95), (.85, 1.9, .07), WOOD, .02)
    for x in (-.85, .85):
        for z in (1.15, 1.42):
            s.cube((x, 0, z), (.04, 1.9, .10), WOOD, .01)
    for y in (-1.6, 0, 1.6):
        for x in (-.88, .88):
            s.cube((x, y, 1.25), (.05, .06, .38), WOOD, .01)
    for x in (-.45, .45):
        s.tube([(x, 1.8, .9), (x, 4.0, .5)], .055, WOOD, 5)
    s.save("cart")


def beam():
    """A charred roof beam, 6 m along x."""
    s = M(60)
    s.tube([(-3, 0, 0), (-1, .05, .04), (1, -.04, 0), (3, 0, .03)], [.2, .24, .22, .16], "ae_char", 6)
    s.tube([(-1.2, 0, 0), (-1.0, .5, 1.1)], .1, "ae_char", 5)
    s.save("beam")


def throne_a():
    s = M(61)
    for i in range(4):
        s.mould(rect(4.4 - .7 * i, 3.4 - .5 * i), .35 * i, [(0, 0), (0, .3), (-.05, .35)], L)
    s.cube((0, .1, 2.0), (1.1, .9, .6), L, .06)
    s.cube((0, -1.0, 4.2), (1.3, .25, 2.8), L, .08)
    for x in (-1.2, 1.2):
        s.cube((x, .15, 2.6), (.24, 1.0, .55), L, .06)
        s.pinnacle((x, -1.0, 7.0), .8)
        s.tube([(x * 1.1, -1.1, 4.0), (x * 2.4, -1.3, 7.4), (x * 2.0, -1.2, 10.0)], [.3, .24, .03], IRON, 6)
    s.pinnacle((0, -1.0, 7.0), 1.3)
    s.cube((0, .25, 2.64), (.85, .72, .05), CLOTH, .02)
    s.save("throne")


def guardian():
    """The hooded watcher of Aetherion's colossus, here with both hands on a grounded sword."""
    redo(C.colossus, ("go = U(ringset(p, c, .72, .055), ell(p, c, (.2, .2, .2)), cone(p, (.12, 1.72, 3.7), (.12, 1.72, 5.6), .05, .04))",
                      "go = U(sbox(p, (0, 1.95, 2.2), (.26, .055, 2.2), .02), sbox(p, (0, 1.95, 4.55), (.95, .12, .11), .04), cone(p, (0, 1.95, 4.5), (0, 1.95, 5.5), .10, .09), ell(p, (0, 1.95, 5.62), (.2, .2, .2)))"),
         ('out("ae_colossus"', 'out("as_guardian"'))


# ------------------------------------------------------------------ the Drowned Kingdom
def ringbearer():
    """The palace's robed statues, a ring as wide as their shoulders between their hands."""
    redo(C.colossus, ("go = U(ringset(p, c, .72, .055), ell(p, c, (.2, .2, .2)), cone(p, (.12, 1.72, 3.7), (.12, 1.72, 5.6), .05, .04))",
                      "go = np.hypot(np.hypot(x, z - 5.3) - 1.05, y - 1.85) - .10"), ('out("ae_colossus"', 'out("dk_ringbearer"'))


def rose():
    """The cathedral's west window: 11 m across, set in a 16 x 18 m wall."""
    s = M(71)
    for sg in (1, -1):
        f = F((-8 * sg, -.7 * sg), (8 * sg, -.7 * sg))
        n = 48
        R, cz = 5.3, 10.5
        for i in range(n):
            t0, t1 = TAU * i / n, TAU * (i + 1) / n
            p = lambda t, r: (8 + math.cos(t) * r, cz + math.sin(t) * r)
            def edge(t):
                c_, s_ = math.cos(t), math.sin(t)
                k = min(8 / max(abs(c_), 1e-6), ((18 - cz) if s_ > 0 else cz) / max(abs(s_), 1e-6))
                return (8 + c_ * k, cz + s_ * k)
            s.quad(L, [f(*p(t0, R)), f(*p(t1, R)), f(*edge(t1)), f(*edge(t0))], f.n, div=False)
            s.quad(L, [f(*p(t0, R)), f(*p(t1, R)), f(*p(t1, R), -.7), f(*p(t0, R), -.7)], f(8, cz) - f(*p((t0 + t1) / 2, R)), div=False)
        for r, w in ((R, .3), (R * .62, .16), (R * .26, .16)):
            s.ring(f(8, cz, .05), r, w, L, "y", 48, 6)
        for i in range(16):
            t = TAU * i / 16
            s.tube([f(8 + math.cos(t) * R * .26, cz + math.sin(t) * R * .26, 0), f(8 + math.cos(t) * R, cz + math.sin(t) * R, 0)], .09, L, 5)
            t += TAU / 32
            s.ring(f(8 + math.cos(t) * R * .81, cz + math.sin(t) * R * .81, 0), .72, .07, L, "y", 14, 5)
            s.ring(f(8 + math.cos(t) * R * .44, cz + math.sin(t) * R * .44, 0), .36, .05, L, "y", 12, 4)
        s.block(f, 0, 16, 0, .8, 0, .35, L, .06)
        s.block(f, 0, 16, 17.2, 18, 0, .5, L, .08)
        for u in (.7, 15.3):
            s.block(f, u - .7, u + .7, 0, 17.4, 0, .7, L, .08)
    mats = [D, "ae_violet", "ae_lens", G]
    n = 32
    for q, (r0, r1) in enumerate(((0.05, 1.35), (1.4, 3.25), (3.3, 5.3))):
        for i in range(n):
            t0, t1 = TAU * i / n, TAU * (i + 1) / n
            m = "ae_pane_%d" % ((i // 2 + q * 2) % 3)
            for sg in (1, -1):
                s.quad(m, [A3(math.cos(t0) * r0, .03 * sg, 10.5 + math.sin(t0) * r0), A3(math.cos(t1) * r0, .03 * sg, 10.5 + math.sin(t1) * r0), A3(math.cos(t1) * r1, .03 * sg, 10.5 + math.sin(t1) * r1), A3(math.cos(t0) * r1, .03 * sg, 10.5 + math.sin(t0) * r1)], A3(0, sg, 0), div=False)
    s.save("rose", 10)


def wheel():
    """The Tidebreaker: 14 m water wheel, axle at the origin along y."""
    s = M(72)
    for y in (-1.5, 1.5):
        s.ring((0, y, 0), 6.8, .24, WOOD, "y", 48, 5)
        s.ring((0, y, 0), 5.4, .16, WOOD, "y", 40, 5)
        for i in range(12):
            t = TAU * i / 12
            s.tube([(math.cos(t) * .8, y, math.sin(t) * .8), (math.cos(t) * 6.8, y, math.sin(t) * 6.8)], .15, WOOD, 5)
        s.ring((0, y, 0), 1.1, .24, G, "y", 20, 6)
    for i in range(24):
        t = TAU * i / 24
        a, b = A3(math.cos(t), 0, math.sin(t)), A3(math.cos(t + .10), 0, math.sin(t + .10))
        for sg in (1, -1):
            s.quad(WOOD, [a * 5.4 + A3(0, -1.5, 0), a * 5.4 + A3(0, 1.5, 0), b * 7.1 + A3(0, 1.5, 0), b * 7.1 + A3(0, -1.5, 0)], np.cross(a, A3(0, 1, 0)) * sg, div=False)
    s.tube([(0, -2.6, 0), (0, 2.6, 0)], .62, G, 14)
    s.save("wheel")


def bell():
    """Court bell, 1.7 m; hangs from the origin. Two: whole, and the headstock that holds it."""
    s = M(73)
    s.turn((0, 0, 0), [(-1.72, .92), (-1.62, .98), (-1.5, .92), (-1.2, .74), (-.7, .58), (-.35, .52), (-.18, .40), (-.12, .1)], 24, G)
    s.turn((0, 0, 0), [(-1.7, .90), (-1.2, .68), (-.4, .46), (-.3, .05)], 24, IRON)
    for z, r in ((-1.45, .93), (-.45, .57)):
        s.ring((0, 0, z), r, .035, G, "z", 24, 5)
    s.tube([(0, 0, -.3), (0, 0, -1.7)], [.04, .05], IRON, 6)
    s.turn((0, 0, -1.8), [(0, .05), (.06, .14), (.2, .14), (.26, .05)], 8, IRON)
    s.ring((0, 0, .02), .16, .055, IRON)
    s.save("bell")
    s = M(74)
    for x in (-1.6, 1.6):
        s.mould(rect(.42, .42, (x, 0)), 0, [(.25, 0), (.25, .4), (0, .7), (0, 4.6), (.2, 4.9), (.2, 5.2)], L)
        s.pinnacle((x, 0, 5.2), .6)
    s.cube((0, 0, 5.0), (1.5, .2, .22), WOOD, .04)
    s.ring((0, 0, 5.2), 1.55, .14, G, "y", 20, 5, 0, math.pi)
    s.save("bellframe")


def boat():
    s = M(75)
    n, k = 12, 7
    P = [[None] * k for _ in range(n + 1)]
    for i in range(n + 1):
        u = i / n * 2 - 1
        w = .78 * (1 - abs(u) ** 2.6) ** .8 + .02
        for j in range(k):
            t = -1 + 2 * j / (k - 1)
            P[i][j] = A3(math.sin(t * 1.35) / math.sin(1.35) * w, u * 2.3, .62 - .60 * math.cos(t * 1.35) ** .8 * (1 - abs(u) ** 3) + .22 * u * u)
    for i in range(n):
        for j in range(k - 1):
            q = [P[i][j], P[i][j + 1], P[i + 1][j + 1], P[i + 1][j]]
            c = sum(q) / 4
            o = c - A3(0, c[1], .7)
            s.quad(WOOD, q, o, div=False)
            s.quad(WOOD, [v + A3(0, 0, .05) for v in q], -o, div=False)
    for j in (0, k - 1):
        s.tube([P[i][j] for i in range(n + 1)], .045, WOOD, 5)
    for y in (-1.1, .1, 1.2):
        s.cube((0, y, .5), (.62 if abs(y) < 1 else .5, .14, .03), WOOD, .01)
    for q in (-1, 1):
        s.tube([(q * .7, .3, .68), (q * 1.7, -.9, .45)], .03, WOOD, 5)
    s.save("boat")


def coral():
    rs = np.random.RandomState(5)
    for v in range(3):                                         # branching, fan and brain
        s = M(80 + v)
        if v == 0:
            def go(p, d, r, n):
                q = p + d * (.5 + rs.rand() * .4) * (r / .16) ** .4
                s.tube([p, (p + q) / 2 + rs.randn(3) * .04, q], [r, r * .9, r * .8], CLOTH, 6)
                if n == 0:
                    s.turn(tuple(q), [(-.02, r * .8), (r * .6, r * .9), (r * 1.3, .01)], 6, GLOW)
                    return
                for _ in range(2 if n < 4 else 3):
                    e = d + rs.randn(3) * .55
                    e[2] = abs(e[2]) + .2
                    go(q, e / np.linalg.norm(e), r * .72, n - 1)
            for i in range(3):
                go(A3(rs.randn() * .2, rs.randn() * .2, -.1), A3(rs.randn() * .3, rs.randn() * .3, 1), .16, 4)
        elif v == 1:
            for f in range(3):
                a = f * 1.1
                for i in range(11):
                    t = math.pi * (i + .5) / 11
                    R = 1.4 + .5 * rs.rand()
                    e = A3(math.cos(t) * math.cos(a), math.cos(t) * math.sin(a), math.sin(t))
                    s.tube([A3(0, 0, 0), e * R * .5 + A3(0, 0, .15), e * R + A3(0, 0, .2)], [.09, .05, .02], CLOTH, 5)
                for R in (.5, .8, 1.1):
                    s.tube([A3(math.cos(t) * math.cos(a) * R, math.cos(t) * math.sin(a) * R, math.sin(t) * R + .15) for t in np.linspace(.2, 2.94, 12)], .025, CLOTH, 4)
        else:
            for i in range(9):
                c = A3(rs.randn() * .7, rs.randn() * .7, 0)
                h = .7 + rs.rand() * 1.6
                r = .16 + rs.rand() * .2
                s.turn(tuple(c), [(-.1, r * .7), (h * .5, r), (h * .92, r * 1.25), (h, r * 1.2), (h * .96, r * .8), (h * .6, r * .5)], 9, CLOTH)
                s.turn(tuple(c + A3(0, 0, h * .62)), [(0, r * .5), (.05, .01)], 8, GLOW)
        s.save("coral_%d" % v, 8, 2)


def gazebo():
    s = M(84)
    P = ngon(8, 3.4)
    for i in range(3):
        s.mould(ngon(8, 4.6 - .4 * i), -1.4 + .3 * i, [(0, 0), (0, .9 + .0 * i), (-.05, .95)], L)
    for q in P:
        s.column((q[0], q[1], .1), 4.6, .24, 12)
    f0 = ngon(8, 3.6)
    s.cornice(f0, 5.6, .8, gold=True)
    s.dome((0, 0, 5.6), 3.5, .95, 32, 8, tip=1.1)
    s.save("gazebo")


def furniture():
    """Table laid for a meal, two chairs; a market stall; a cradle."""
    s = M(85)
    s.cube((0, 0, .76), (1.0, .55, .035), WOOD, .01)
    for q in rect(.88, .45):
        s.cube((q[0], q[1], .37), (.045, .045, .37), WOOD, 0)
    for x in (-.55, .0, .55):
        s.turn((x, .26, .80), [(0, .10), (.015, .15), (.02, .14)], 12, G)
        s.turn((x + .2, .22, .80), [(0, .03), (.02, .03), (.05, .012), (.09, .035), (.14, .04)], 8, G)
    s.turn((.1, -.15, .80), [(0, .10), (.05, .18), (.12, .2), (.11, .17)], 12, L)
    for x, y, t in ((-.5, .95, 1), (.5, -.95, -1)):
        s.cube((x, y, .45), (.22, .22, .025), WOOD, .01)
        s.cube((x, y + .21 * t, .80), (.22, .02, .34), WOOD, .01)
        for q in rect(.19, .19, (x, y)):
            s.cube((q[0], q[1], .22), (.025, .025, .22), WOOD, 0)
    s.save("table")
    s = M(86)
    s.cube((0, 0, .85), (1.7, .6, .05), WOOD, .02)
    for q in rect(1.6, .9):
        s.cube((q[0], q[1], 1.2), (.06, .06, 1.2), WOOD, 0)
    s.quad(CLOTH, [A3(-1.8, -1.1, 2.7), A3(1.8, -1.1, 2.7), A3(1.8, 1.2, 2.15), A3(-1.8, 1.2, 2.15)], A3(0, 0, 1))
    s.quad(CLOTH, [A3(-1.8, -1.1, 2.69), A3(1.8, -1.1, 2.69), A3(1.8, 1.2, 2.14), A3(-1.8, 1.2, 2.14)], A3(0, 0, -1))
    for i in range(6):
        s.turn((-1.3 + .52 * i, .1, .9), [(0, .16), (.10, .2), (.2, .15), (.24, .03)], 9, [G, L, WOOD][i % 3])
    s.save("stall")


def throne_d():
    s = M(87)
    for i in range(5):
        s.turn((0, 0, .3 * i), [(0, 5.0 - .6 * i), (.25, 5.0 - .6 * i), (.3, 4.92 - .6 * i)], 32)
        s.turn((0, 0, .3 * i + .3), [(0, 4.92 - .6 * i), (.001, 0)], 32)
    s.cube((0, .1, 2.0), (1.0, .85, .5), L, .08)
    for i in range(9):                                        # a shell of ribs behind it
        t = math.pi * (i + .5) / 9
        e = A3(math.cos(t), -.12, math.sin(t))
        s.tube([A3(0, -.8, 2.0), e * 2.0 + A3(0, -.8, 2.0), e * 3.9 + A3(0, -1.2, 2.0)], [.16, .26, .10], G if i % 2 else L, 7)
    for t in np.linspace(.2, 2.94, 12)[:-1]:
        q = [A3(math.cos(a) * R, -.85 - (.25 if R > 1 else 0), 2 + math.sin(a) * R) for R, a in ((.4, t), (3.3, t), (3.3, t + .25), (.4, t + .25))]
        s.quad(B, q, A3(0, 1, 0), div=False); s.quad(B, q, A3(0, -1, 0), div=False)
    for x in (-1.1, 1.1):
        s.cube((x, .2, 2.5), (.2, .9, .42), L, .06)
        s.turn((x, 1.0, 2.9), [(0, .1), (.1, .24), (.3, .24), (.42, .05)], 10, G, soft=True)
    s.save("throne")


CITY = {"house_a": lambda: C.JOBS["house_a"](), "bays": lambda: C.JOBS["bays"](), "tower": C.tower, "turret": C.turret, "gate": C.gate, "bridge": span, "aq": C.aqueduct, "keep": C.keep,
        "ward_a": lambda: C.JOBS["ward_a"](), "ward_c": lambda: C.JOBS["ward_c"](), "column": C.column, "plinth": C.plinth, "stairs": lambda: C.JOBS["stairs"](), "facade": C.facade, "stoa": C.stoa, "spire": spire}
ASHEN = {"hovel_a": lambda: hovel("hovel_a", 4.0, 3.4, 2, 31), "hovel_b": lambda: hovel("hovel_b", 4.8, 3.6, 1, 32), "hovel_c": lambda: hovel("hovel_c", 3.4, 3.8, 2, 33, 2),
         "shell_a": lambda: shell("shell_a", 4.0, 3.4, 34), "shell_b": lambda: shell("shell_b", 4.8, 3.6, 35),
         "furnace": furnace, "anvil": anvil, "hammer": hammer, "crucible": crucible, "gear": gear, "gantry": gantry, "pot": pot, "cart": cart, "beam": beam, "throne": throne_a, "guardian": guardian}
DROWNED = {"house_b": lambda: C.JOBS["house_b"](), "house_c": lambda: C.JOBS["house_c"](), "house_d": lambda: C.JOBS["house_d"](), "house_s": lambda: C.JOBS["house_s"](), "rotunda": C.rotunda, "fountain": C.fountain,
           "ringbearer": ringbearer, "rose": rose, "wheel": wheel, "bell": bell, "boat": boat, "coral": coral, "gazebo": gazebo, "furniture": furniture, "throne": throne_d, "cart": cart}
JOBS = dict(CITY, **(ASHEN if WHO == "ashen" else DROWNED))
for j in ([] if WHO in ("frost", "depths") else A[1].split(",") if len(A) > 1 else JOBS):      # those two: build_gothic_kits.py
    try:
        JOBS[j]()
        print("FAR OK", j)
    except Exception:
        import traceback
        traceback.print_exc()
        print("FAR FAIL", j)
