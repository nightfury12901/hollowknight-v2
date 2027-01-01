"""The last two lands, after the user's sheets (docs/briefs/ref_a.jpg, ref_b.jpg): the Frostbound Expanse's narrow ribbed towers and the
Hollow Depths' buried city, out of the same masonry moves as the others (build_aetherion_city.py, build_far_kits.py).

  blender -b --factory-startup --python tools/blender/build_gothic_kits.py -- frost|depths [job,job]
Writes assets/environments/<land>/<fb|hd>_*.glb. Material names stay ae_*; far_art.gd gives them each land's stone.
"""
import math
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_far_kits as K
from build_far_kits import A3, B, C, D, F, G, GLOW, IRON, L, TAU, WHO, WOOD, CLOTH, grow, ngon, rect, redo, cb

DEEP = WHO == "depths"
LIT = "ae_pane_lit"
ICE = "ae_pane_ice"
Q2 = math.sqrt(2)
os.makedirs(cb.OUT, exist_ok=True)


class Goth(K.Ash):
    def __init__(s, seed=1, fine=True, cut=11):
        super().__init__(seed, fine, cut)

    def save(s, name, rays=12, reach=6.0):
        s.lift = .10
        s.leaf = []
        C.Mesh.save(s, K.PRE + name, rays, reach) if False else K.Base.save(s, K.PRE + name, rays, reach)

    def tube(s, pts, r, m=L, n=8):
        """As the others', but a hoop keeps one side up all the way round."""
        pts = [A3(*p) for p in pts]
        r = r if isinstance(r, (list, tuple)) else [r] * len(pts)
        span = np.ptp(np.array(pts), 0)
        ref = A3(0, 1, 0) if len(pts) > 12 and span[1] < 1e-3 else None
        k = len(s.V)
        for i, p in enumerate(pts):
            d = pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]
            if ref is not None and np.linalg.norm(pts[0] - pts[-1]) < 1e-6:
                d = pts[(i + 1) if i < len(pts) - 1 else 1] - pts[(i - 1) if i else -2]
            d /= np.linalg.norm(d) + 1e-9
            x = np.cross(d, ref if ref is not None else A3(0, 0, 1) if abs(d[2]) < .9 else A3(1, 0, 0)); x /= np.linalg.norm(x) + 1e-9
            y = np.cross(d, x)
            s.V += [p + (x * math.cos(TAU * q / n) + y * math.sin(TAU * q / n)) * r[i] for q in range(n)]
            s.C += [.25] * n
        for i in range(len(pts) - 1):
            for q in range(n):
                w = (q + 1) % n
                s.Q.append((k + i * n + q, k + i * n + w, k + i * n + n + w, k + i * n + n + q)); s.M.append(m); s.Sm.append(True)

    def gable(s, f, z, w, h, thick=.9, tip=1.2):
        """A steep pointed gable on a wall plane: raking coping, crockets, a pinnacle at its head."""
        c = f.l / 2
        at = lambda u, d: f(u, z + h * (1 - abs(u - c) / w), d)
        for a, b in ((c - w, c), (c, c + w)):
            s.quad(L, [f(a, z, 0), f(b, z, 0), at(b, 0), at(a, 0)], f.n)
            s.quad(L, [f(a, z, -thick), f(b, z, -thick), at(b, -thick), at(a, -thick)], -f.n)
            up = A3(0, 0, .55)
            s.quad(L, [at(a, .25) + up, at(b, .25) + up, at(b, -thick - .1) + up, at(a, -thick - .1) + up], A3(0, 0, 1), (.6,) * 4)
            s.quad(L, [at(a, .25), at(b, .25), at(b, .25) + up, at(a, .25) + up], f.n, (.6,) * 4)
            s.quad(L, [at(a, 0), at(b, 0), at(b, .25), at(a, .25)], -A3(0, 0, 1))
            for q in np.linspace(.08, .92, max(4, int(h / 1.3))):
                p = at(a + (b - a) * q, -thick * .4) + up
                s.tube([p, p + A3(0, 0, .3), p + A3(0, 0, .75) + f.u * (.12 if b == c else -.12)], [.15, .13, .02], L, 5)
        for u in (c - w, c + w):
            s.pinnacle(f(u, z, -thick * .4), tip * .9)
        s.pinnacle(at(c, -thick * .4) + A3(0, 0, .3), tip)
        for u in np.linspace(c - w * .7, c + w * .7, 7):      # blind lancets following the rake
            t = z + h * (1 - abs(u - c) / w)
            if t - z > 2.4:
                s.block(f, u - w * .055, u + w * .055, z + .5, z + .5 + (t - z) * .62, 0, .16, L, .03)

    def window(s, f, u0, u1, z0, z1, uc, a, sill, sp, dark=.8):
        """A tall narrow light, its reveal stepped back twice."""
        m = LIT if s.rs.random() > dark else D
        s.pierced(f, u0, u1, z0, z1, uc, a, sill, sp, .55, m, .16, .10, rise=a * 1.25, key=False, n=6)
        if a > .55:
            s.block(f, uc - .06, uc + .06, sill, sp + a * .9, -.55, -.30, L, 0)
            for q in range(1, max(2, int((sp - sill) / 1.6))):
                z = sill + (sp - sill) * q / max(2, int((sp - sill) / 1.6))
                s.block(f, uc - a, uc + a, z - .05, z + .05, -.55, -.38, L, 0)

    def ribbed(s, P, z, h, bay=2.6, a=.42, dark=.8, skip=(), shaft=.34, deep=.42, head=.55):
        """One tall stage: shafts running the whole height, lancets between them, a string course to close it."""
        for i in range(len(P)):
            f = F(P[i], P[(i + 1) % len(P)])
            if i in skip:
                continue
            n = max(1, round(f.l / bay))
            w = f.l / n
            aa = min(a, w * .5 - shaft - .08)
            for j in range(n):
                u0, u1, uc = w * j, w * (j + 1), w * (j + .5)
                if s.rs.random() < .12 and n > 1:
                    s.quad(L, [f(u0, z), f(u1, z), f(u1, z + h), f(u0, z + h)], f.n)
                    s.block(f, uc - .2, uc + .2, z, z + h * .8, 0, .2, L, .04)
                else:
                    s.window(f, u0, u1, z, z + h, uc, aa, z + h * .16, z + h * .80 - aa, dark)
                for q in (-1, 1):                                   # the thin shafts beside it
                    s.block(f, uc + q * (aa + .24) - .06, uc + q * (aa + .24) + .06, z + h * .06, z + h * .9, 0, .15, L, 0)
            for j in range(n + 1):
                u = w * j
                k = shaft * (1.5 if j in (0, n) else 1.0)
                lo, hi = max(u - k * .5, -.02 if j else -.02), min(u + k * .5, f.l + .02)
                if j == 0: hi = k
                if j == n: lo = f.l - k
                s.block(f, lo, hi, z, z + h * .55, 0, deep, L, .05)
                s.block(f, lo + .04, hi - .04, z + h * .55, z + h - head * .4, 0, deep * .72, L, .05)
        s.mould(P, z + h - head, [(0, 0), (.16, .14), (.16, .30), (.42, .40), (.42, .52), (.10, head)], cap=False)

    def merlons(s, P, z, h=1.5, w=.8, gap=.7, out=.55, tips=True):
        """Corbels, a parapet, and tall narrow battlements."""
        O = grow(P, out)
        s.mould(P, z - .9, [(0, 0), (.12, .1), (out * .8, .62), (out, .7), (out, 1.3), (out - .4, 1.3)], cap=False)
        for i in range(len(O)):
            f = F(O[i], O[(i + 1) % len(O)])
            for j in range(max(2, int(f.l / 1.1))):
                u = f.l * (j + .5) / max(2, int(f.l / 1.1))
                s.block(F(P[i], P[(i + 1) % len(P)]), max(0, u - out - .14), max(.2, u - out + .14), z - 1.0, z - .3, 0, out * .72, L, 0)
            n = max(1, round((f.l + gap) / (w + gap)))
            t = f.l / n
            for j in range(n):
                u = t * (j + .5)
                k = h * (1.0 + .25 * (j in (0, n - 1)))
                if s.rs.random() < .06: k *= .45
                s.block(f, u - w * .5, u + w * .5, z + .35, z + .35 + k, -.45, 0, L, .05)
                if tips:
                    p = f(u, z + .35 + k, -.22)
                    s.turn(p, [(0, w * .36 * Q2), (w * .75, .02)], 4, flat=True, turn=.5, g=.5)
        c = np.mean([A3(*q, z + .1) for q in P], 0)
        for i in range(len(P)):
            s.quad(L, [A3(*P[i], z + .1), A3(*P[(i + 1) % len(P)], z + .1), c, c], A3(0, 0, 1), div=False)

    def spire(s, c, r, h, n=8, m=B, crock=True):
        """Steep and ribbed, crockets climbing its edges."""
        s.turn(c, [(0, r * 1.10), (.25, r * 1.10), (.4, r * .98), (h * .5, r * .50), (h, r * .04)], n, m, flat=True, turn=.5, g=.3)
        for i in range(n):
            t = TAU * (i + .5) / n
            e = A3(math.cos(t), math.sin(t), 0)
            q = lambda k: A3(*c) + e * (r * (1.0 - .96 * k)) + A3(0, 0, .4 + (h - .4) * k)
            s.tube([q(0), q(.5), q(1)], [r * .07, r * .05, .02], L, 4)
            if crock and r > .8:
                for k in np.linspace(.08, .86, max(4, int(h / 1.5))):
                    p = q(k)
                    s.tube([p, p + e * r * .16 * (1.15 - k) + A3(0, 0, .12), p + e * r * .20 * (1.15 - k) + A3(0, 0, .42)], [.10, .09, .02], L, 4)
        s.turn((c[0], c[1], c[2] + h - .3), [(0, .05), (.2, .18), (.5, .15), (.6, .05), (1.8, .01)], 6, G)

    def shoulder(s, P, z, d):
        """Weathered set-back from one plan to a smaller one."""
        s.mould(P, z - .02, [(0, 0), (.1, .06), (.1, .22), (-d, d * 1.5)], cap=False)

    def jag(s, P, z, h, thick=.9, n=5):
        """What is left standing of a stage."""
        for i in range(len(P)):
            f = F(P[i], P[(i + 1) % len(P)])
            lean = s.rs.random()
            for j in range(n):
                k = h * (.12 + .88 * (abs(j / (n - 1) - lean) ** 1.3)) * s.rs.uniform(.7, 1.0)
                if j in (0, n - 1): k = max(k, h * s.rs.uniform(.4, 1.0))
                s.block(f, f.l * j / n, f.l * (j + 1) / n, z, z + k, -thick, 0, L, .10)
                s.block(f, f.l * (j + .15) / n, f.l * (j + .55) / n, z + k, z + k + h * .12 * s.rs.random(), -thick * .8, -.1, L, .08)
            s.block(f, 0, .55, z, z + h * s.rs.uniform(.4, .95), 0, .35, L, .06)

    def stand(s, P, deep, out=1.1):
        """The battered foot, buttressed, that goes down into whatever it stands on."""
        if deep <= 0: return
        s.mould(P, -deep, [(out, 0), (out * .55, deep * .75), (.35, deep - .4), (.12, deep)], cap=False)
        for i in range(len(P)):
            f = F(P[i], P[(i + 1) % len(P)])
            n = max(1, round(f.l / 5))
            for j in range(n + 1):
                u = .5 + (f.l - 1.0) * j / n
                s.block(f, u - .45, u + .45, -deep, -deep * .25, 0, out * 1.05, L, .06)
                s.block(f, u - .38, u + .38, -deep * .25, .6, 0, .65, L, .06)


C.Mesh = K.M = Goth


def tower(name, hw, stages, top="crown", seed=1, deep=12, dark=.8, n=4, bay=2.4, hd=None):
    """stages: [(height, set-back above it)...]."""
    s = Goth(seed)
    P = rect(hw, hd or hw) if n == 4 else ngon(n, hw)
    s.stand(P, deep)
    z = 0
    for i, (h, back) in enumerate(stages):
        last = i == len(stages) - 1
        s.ribbed(P, z, h, bay, .30 + .05 * hw ** .5, dark)
        if n == 4:
            for j in range(4):
                f = F(P[j], P[(j + 1) % 4])
                for u in (.28, f.l - .28):
                    s.buttress(f, u, z, z + h * .86, .62, .78, min(1.1, .5 + hw * .09))
        z += h
        if not last or top in ("spire", "keep"):
            if back:
                for q in grow(P, -.2):
                    s.pinnacle((q[0], q[1], z), min(1.3, .45 + hw * .13))
                s.shoulder(P, z, back)
                P = grow(P, -back)
    r = min(hw, hd or hw)
    x = abs(P[0][0]) if n == 4 else hw
    if top == "crown":
        s.merlons(P, z)
        for q in grow(P, .25):
            s.turn((q[0], q[1], z - 1.6), [(0, .2), (.8, .62), (3.4, .62), (3.5, .8), (3.8, .8), (3.8, .5)], 6, flat=True, g=.4)
            s.spire((q[0], q[1], z + 2.2), .62, 3.6, 6, crock=False)
    elif top == "spire":
        s.merlons(P, z, 1.1, .6, .6, .4)
        s.spire((0, 0, z), x * .92, x * 5.2 + 3)
    elif top == "jag":
        s.jag(P, z, hw * 1.9 + 2)
    elif top == "keep":                                       # a second, slighter tower out of the first
        s.merlons(P, z, 1.3)
        I = grow(P, -min(1.5, x * .35))
        s.ribbed(I, z, 7.5, 1.8, .36, dark)
        for q in I:
            s.pinnacle((q[0], q[1], z + 7.3), 1.0)
        s.spire((0, 0, z + 7.5), abs(I[0][0]) * .95, abs(I[0][0]) * 6 + 2)
    s.save(name)


def wall(name, l, h, seed, top="crown", dark=.85, deep=10, thick=2.2):
    s = Goth(seed)
    P = rect(l / 2, thick / 2)
    s.stand(P, deep, .8)
    s.ribbed(P, 0, h, 3.2, .62, dark, skip=(1, 3))
    for f in (F(P[0], P[1]), F(P[2], P[3])):
        n = max(1, round(l / 8))
        for j in range(n + 1):
            s.buttress(f, .5 + (l - 1) * j / n, 0, h * .84, .9, 1.25, 1.1)
    for i in (1, 3):
        f = F(P[i], P[(i + 1) % 4])
        s.quad(L, [f(0, -deep), f(f.l, -deep), f(f.l, h), f(0, h)], f.n)
    s.merlons(P, h) if top == "crown" else s.jag(P, h - .3, 5.5, .8, 9)
    s.save(name)


def hall(name, hx, hy, h, seed, dark=.8, deep=14):
    """The body of a palace: a tall aisled block, steep iron roof between gables, fliers down its sides."""
    s = Goth(seed)
    P = rect(hx, hy)
    s.stand(P, deep)
    s.ribbed(P, 0, h * .42, 3.4, .62, dark)
    s.merlons(P, h * .42, 1.0, .6, .6, .4)
    I = rect(hx - 2.2, hy - 1.0)
    s.ribbed(I, h * .42, h * .58, 2.9, .66, dark)
    for sg in (0, 2):                                         # flying buttresses
        f, g = F(P[1 + sg], P[(2 + sg) % 4]), F(I[1 + sg], I[(2 + sg) % 4])
        n = max(2, round(f.l / 5.6))
        for j in range(n + 1):
            u = .6 + (f.l - 1.2) * j / n
            s.buttress(f, u, 0, h * .62, 1.0, 1.4, 1.6)
            v = min(max(u - 1.0, .4), g.l - .4)
            s.tube([f(u, h * .60, .4), (f(u, h * .74, .2) + g(v, h * .74)) / 2, g(v, h * .84)], [.42, .36, .34], L, 4)
    k = hx - 2.2
    z = h
    s.mould(I, z - .1, [(0, 0), (.4, .2), (.4, .5)], cap=False)
    for sg in (-1, 1):
        s.quad(B, [A3(sg * (k + .5), -hy + .9, z + .3), A3(sg * (k + .5), hy - .9, z + .3), A3(0, hy - .9, z + k * 1.9), A3(0, -hy + .9, z + k * 1.9)], A3(sg, 0, .5))
        f = F((-k * sg, -(hy - 1) * sg), (k * sg, -(hy - 1) * sg))
        s.gable(f, z + .2, k + .5, k * 1.95 + .6)
        s.ring(f(f.l / 2, z + k * .62, .12), k * .30, .18, L, "y", 24, 5)
        s.turn(f(f.l / 2, z + k * .62, .14), [(-.01, .01)], 4)
        c = f(f.l / 2, z + k * .62, .13)
        for a in range(16):
            p, q = TAU * a / 16, TAU * (a + 1) / 16
            s.quad(LIT if DEEP else ICE, [c, c, c + (f.u * math.cos(p) + A3(0, 0, math.sin(p))) * k * .29, c + (f.u * math.cos(q) + A3(0, 0, math.sin(q))) * k * .29], f.n, div=False)
        for a in range(8):
            p = TAU * a / 8
            s.tube([c, c + (f.u * math.cos(p) + A3(0, 0, math.sin(p))) * k * .3], .07, L, 4)
    for y in np.linspace(-hy + 1.5, hy - 1.5, max(3, int(hy / 1.6))):
        s.turn((0, y, z + k * 1.9 - .1), [(0, .16), (.3, .1), (1.0, .01)], 4, G, flat=True)
    s.save(name)


def orders(s, f, uc, a, sill, sp, d0, n=5, step=.55, m=L):
    """A doorway cut back in orders, shaft and arch for each."""
    for i in range(n):
        r = a + step * i
        d = d0 + .38 * i
        P = s.arc(uc, r, sill, sp, r * 1.02, 18)
        s.tube([f(q[0], q[1], d) for q in P], .17, m, 6)
        O = s.arc(uc, r + step * .5, sill, sp, (r + step * .5) * 1.02, 18)
        for q in range(len(P) - 1):
            s.quad(m, [f(*P[q], d - .08), f(*P[q + 1], d - .08), f(*O[q + 1], d - .02), f(*O[q], d - .02)], f.n, (.3,) * 4, False)
            c = f((O[q][0] + O[q + 1][0]) / 2, (O[q][1] + O[q + 1][1]) / 2) - f(uc, sp)
            s.quad(m, [f(*O[q], d - .02), f(*O[q + 1], d - .02), f(*O[q + 1], d + .30), f(*O[q], d + .30)], -c, div=False)


def portal():
    """The front of the citadel: a door 7 m wide and 17 m high in five orders under a great gable, piers and lancets rising either side of it."""
    s = Goth(301, cut=8)
    W, H = 15.0, 34.0
    T = 3.0
    for sg in (1, -1):
        f = F((-W * sg, -T * sg), (W * sg, -T * sg))
        s.pierced(f, 0, 30, -8, 25, 15, 3.6, -8, 9.4, T - .01, None, 0, 0, rise=7.0, n=18, key=False)
        orders(s, f, 15, 3.7, -.0, 9.4, .10)
        for q in (-1, 1):                                     # great piers
            for i, (u, w, d, h, tip) in enumerate(((7.4, 1.5, 2.8, 30, 2.4), (10.6, 1.1, 1.9, 36, 2.0), (13.9, 1.5, 2.4, 25, 2.0))):
                uu = 15 + q * u
                s.block(f, uu - w, uu + w, -8, 4, 0, d + .5, L, .1)
                s.block(f, uu - w * .8, uu + w * .8, 4, h * .62, 0, d, L, .1)
                s.block(f, uu - w * .62, uu + w * .62, h * .62, h, 0, d * .7, L, .1)
                for z, k in ((4, d + .7), (h * .62, d + .2), (h, d * .85)):
                    s.block(f, uu - w * .95, uu + w * .95, z - .3, z + .25, 0, k, L, .08)
                for z0, z1, dd in ((5.5, h * .56, d), (h * .66, h * .92, d * .7)):      # panel shafts down each face
                    for e in (-.45, 0, .45):
                        s.block(f, uu + e * w - .1, uu + e * w + .1, z0, z1, dd, dd + .16, L, 0)
                s.pinnacle(f(uu, h + .2, d * .35), tip)
            for u in (9.0, 12.3):
                s.window(f, 15 + q * u - .7, 15 + q * u + .7, 25, 25.01, 15 + q * u, .1, 25, 25)
        # the gable over the arch, and the stone over the gable where the crystal sits
        for i in range(9):
            t = i / 8 * 2 - 1
            z = 18.6 + 10.5 * (1 - abs(t))
            s.block(f, 15 + t * 6.2 - .8, 15 + t * 6.2 + .8, z - 1.0, z + .2, 0, 2.1, L, .08)
            if i != 4: s.pinnacle(f(15 + t * 6.2, z + .2, 1.6), .62)
        s.pinnacle(f(15, 29.2, 1.6), 1.9)
        for q in (-1, 1):
            for i in range(3):
                s.block(f, 15 + q * (1.1 + i * 1.3) - .16, 15 + q * (1.1 + i * 1.3) + .16, 18, 26.4 - i * 2.4, 0, .5, L, .04)
        s.quad(L, [f(0, 25), f(30, 25), f(30, H), f(0, H)], f.n)
        for u in np.linspace(5.6, 24.4, 9):
            if abs(u - 15) > 2:
                s.block(f, u - .55, u + .55, 25.5, 32.5, 0, .02, D, 0)
                s.tube([f(q[0], q[1], .12) for q in s.arc(u, .62, 25.5, 31.2, .9, 6)], .13, L, 5)
        s.block(f, 0, 30, H - .6, H, 0, .9, L, .1)
    for sg in (-1, 1):
        g = F((W * sg, -T * sg), (W * sg, T * sg))
        s.quad(L, [g(0, -8), g(2 * T, -8), g(2 * T, H), g(0, H)], g.n)
    P = rect(W, T)
    s.merlons(P, H, 1.8, 1.0, .9, .9)
    I = rect(6.0, 2.4)
    s.ribbed(I, H, 11, 2.4, .6, .8)
    for q in I:
        s.pinnacle((q[0], q[1], H + 10.8), 1.8)
    s.ribbed(rect(3.6, 1.9), H + 11, 9, 2.4, .5, .8)
    s.spire((0, 0, H + 20), 2.6, 15)
    s.save("portal")


def doors():
    """One leaf of it: 3.5 x 16.4, hinge at the origin, tracery laid over a sheet that glows."""
    s = Goth(302)
    w, sp, r = 3.5, 9.4, 7.0
    f, b = F((0, -.25), (w, -.25)), F((w, .25), (0, .25))
    N = 10
    top = lambda u: sp + r * math.sin(math.acos(min(1, max(0, (3.6 + (3.6 - max(u, .02) if False else 0) + 0) and ((w - u) + 3.6) / 7.2))) ) / math.sin(math.pi / 3) if False else sp + r * 1.45 / 1.45 * math.sin(math.acos(min(1.0, ((w - u) + 3.6) / 7.2))) / math.sin(math.pi / 3)
    for ff, sg in ((f, 1), (b, -1)):
        for i in range(N):
            u0, u1 = w * i / N, w * (i + 1) / N
            x = (lambda u: u if sg > 0 else w - u)
            s.quad(IRON, [ff(x(u0), 0), ff(x(u1), 0), ff(x(u1), top(u1)), ff(x(u0), top(u0))], ff.n)
        for u in (.16, w * .5, w - .16):
            s.block(ff, (u if sg > 0 else w - u) - .13, (u if sg > 0 else w - u) + .13, .1, top(u) - .1, 0, .16, IRON, .03)
        for z in (.3, 3.2, 6.2, 9.2):
            s.block(ff, .05, w - .05, z, z + .28, 0, .20, G, .03)
        for z in (1.8, 4.8, 7.8):                              # a wheel of tracery in each panel, lit from inside
            for u in (w * .27, w * .75):
                c = ff(u if sg > 0 else w - u, z, .06)
                s.ring(c, .58, .07, G, "y", 18, 4)
                s.ring(c, .30, .05, G, "y", 12, 4)
                for a in range(6):
                    t = TAU * a / 6
                    s.tube([c + A3(math.cos(t) * .3, 0, math.sin(t) * .3), c + A3(math.cos(t) * .6, 0, math.sin(t) * .6)], .04, G, 4)
                    s.quad(ICE if not DEEP else LIT, [c - ff.n * .03, c - ff.n * .03, c - ff.n * .03 + A3(math.cos(t) * .3, 0, math.sin(t) * .3), c - ff.n * .03 + A3(math.cos(t + 1.05) * .3, 0, math.sin(t + 1.05) * .3)], ff.n, div=False)
        s.quad(ICE if not DEEP else LIT, [ff((w - .12) if sg > 0 else .12, .4, .02), ff((w - .02) if sg > 0 else .02, .4, .02), ff((w - .02) if sg > 0 else .02, 15.8, .02), ff((w - .12) if sg > 0 else .12, 15.8, .02)], ff.n)
    s.save("door")


def viaduct(name, l=26, a=9.6, sp=-15, deep=60, seed=14, broken=False):
    """One bay of the great bridges: a round-headed arch in moulded orders, its piers running down out of sight."""
    s = Goth(seed, cut=8)
    old = K.CAP[0]
    round_ = lambda uc, r_, sill, z, rise=None, n=None: [(uc - r_, sill)] + [(uc - r_ * math.cos(math.pi * i / 22), z + (rise or r_) * math.sin(math.pi * i / 22)) for i in range(23)] + [(uc + r_, sill)]
    s.arc = round_
    h = l / 2
    T = 3.2
    for f in (F((-h, -T), (h, -T)), F((h, T), (-h, T))):
        s.pierced(f, 0, l, -deep, -.2, h, a, -deep, sp, T, None, 0, 0, rise=a * 1.05, key=False, n=22)
        for i in range(3):
            r = a + .10 + .62 * i
            P, O = round_(h, r, sp, sp, r * 1.05), round_(h, r + .56, sp, sp, (r + .56) * 1.05)
            d = .22 + .24 * i
            for q in range(1, 23):
                g = .10 if q % 2 else .26                       # voussoirs, one proud, one not
                s.quad(L, [f(*P[q], d + g * .4), f(*P[q + 1], d + g * .4), f(*O[q + 1], d + g * .4), f(*O[q], d + g * .4)], f.n, (.4,) * 4, False)
                c = f((O[q][0] + O[q + 1][0]) / 2, (O[q][1] + O[q + 1][1]) / 2) - f(h, sp)
                s.quad(L, [f(*O[q], 0), f(*O[q + 1], 0), f(*O[q + 1], d + g * .4), f(*O[q], d + g * .4)], c, div=False)
                s.quad(L, [f(*P[q], 0), f(*P[q + 1], 0), f(*P[q + 1], d + g * .4), f(*P[q], d + g * .4)], -c, div=False)
        w = h - a
        for u0, u1 in ((0, w - .3), (l - w + .3, l)):
            s.block(f, u0, u1, -deep, sp - 14, 0, 1.9, L, .12)
            s.block(f, u0, u1, sp - 14, sp - .4, 0, 1.3, L, .12)
            s.block(f, u0, min(u1 + .4, l), sp - .7, sp + .1, 0, 1.6, L, .1)
            s.block(f, u0, u1, sp + .1, -2.8, 0, .9, L, .1)
            c = 0 if u0 == 0 else l
            for z0, z1 in ((sp - 12.6, sp - 2), (sp + 1.0, -4.0)):
                for e in (.9, 1.9):
                    s.block(f, abs(c - e) - .22, abs(c - e) + .22, z0, z1, .9 if z0 > sp else 1.3, 1.15 if z0 > sp else 1.55, L, .04)
        s.block(f, 0, l, -1.0, 0, -.2, 1.15, L, .1)
        for i in range(int(l)):
            s.block(f, i + .28, i + .76, -1.9, -1.0, 0, .92, L, .05)
        s.block(f, 0, l, -3.0, -2.5, 0, .4, L, .08)
        n = int(l / 1.7)
        for i in range(n):                                    # the parapet: solid, battlemented
            if broken and s.rs.random() < .4: continue
            u = l * (i + .5) / n
            s.block(f, u - l / n / 2, u + l / n / 2, 0, .95, .55, 1.05, L, .05)
            s.block(f, u - .5, u + .5, .95, 1.55 if s.rs.random() > .1 else 1.2, .60, 1.0, L, .06)
        for u in (1.2, l - 1.2):
            q = f(u, 0, .8)
            s.cube((q[0], q[1], 1.2), (.62, .62, 1.2), L, .08)
            s.pinnacle((q[0], q[1], 2.4), 1.05)
    s.quad(L, [A3(-h, -T, 0), A3(h, -T, 0), A3(h, T, 0), A3(-h, T, 0)], A3(0, 0, 1))
    s.save(name, 10, 9)


def gatewall(s=None):
    """The front of the buried city: a terrace wall 76 m long and 30 high out of the water, one great pointed arch in it and two lesser ones
    either side, piers between them, a balustrade along its head."""
    s = Goth(415, cut=8)
    L2, H, T = 38.0, 30.0, 5.0
    for sg in (1, -1):
        f = F((-L2 * sg, -T * sg), (L2 * sg, -T * sg))
        for uc, a, sp, rise, u0, u1 in ((L2, 5.4, 14.0, 9.4, 27, 49), (17.5, 3.7, 9.5, 5.6, 9, 27), (58.5, 3.7, 9.5, 5.6, 49, 67)):
            s.pierced(f, u0, u1, -14, H, uc, a, -14, sp, T, None, 0, 0, rise=rise, n=18, key=False)
            orders(s, f, uc, a + .1, -14, sp, 0, 5 if a > 5 else 3, .62)
        for u0, u1 in ((0, 9), (67, 76)):
            s.quad(L, [f(u0, -14), f(u1, -14), f(u1, H), f(u0, H)], f.n)
        for u, w, d in ((29.2, 1.5, 3.4), (46.8, 1.5, 3.4), (26.2, .8, 2.2), (49.8, .8, 2.2), (9.6, 1.2, 2.6), (66.4, 1.2, 2.6), (1.6, 1.5, 3.0), (74.4, 1.5, 3.0)):
            s.block(f, u - w, u + w, -14, 5, 0, d, L, .12)
            s.block(f, u - w * .82, u + w * .82, 5, 18, 0, d * .8, L, .1)
            s.block(f, u - w * .66, u + w * .66, 18, H + 1.2, 0, d * .6, L, .1)
            for z, k in ((5, d + .15), (18, d * .8 + .15), (H + 1.2, d * .6 + .25)):
                s.block(f, u - w, u + w, z - .3, z + .3, 0, k, L, .08)
            for e in (-.42, .42):
                s.block(f, u + e * w - .14, u + e * w + .14, 6.2, 16.6, d * .8, d * .8 + .2, L, 0)
            s.pinnacle(f(u, H + 1.5, d * .3), 1.7 if w > 1.3 else 1.1)
            if w > 1.4: s.block(f, u - 1.4, u + 1.4, 7.2, 8.0, 0, d + 1.4, L, .1); figure(s, f(u, 8.0, d + .5), 8.4, 10)
        for a0, a1 in ((3.4, 8.2), (11.0, 25.2), (31.2, 44.8), (50.8, 65.0), (67.8, 72.6)):      # blind arcading under the parapet
            n = max(2, round((a1 - a0) / 1.55))
            for i in range(n):
                u = a0 + (a1 - a0) * (i + .5) / n
                w = (a1 - a0) / n * .5
                s.block(f, u - w * .62, u + w * .62, 24.9, 27.0, 0, .02, D, 0)
                s.tube([f(q[0], q[1], .16) for q in s.arc(u, w * .72, 24.7, 26.9, w * 1.1, 6)], .13, L, 5)
        s.block(f, 0, 76, 24.0, 24.5, 0, .7, L, .1)
        s.block(f, 0, 76, H - 1.0, H, -.2, 1.5, L, .1)
        for i in range(100):
            s.block(f, i * .76 + .1, i * .76 + .48, H - 1.7, H - 1.0, 0, 1.1, L, 0)
        for i in range(88):                                      # balustrade
            u = 76 * (i + .5) / 88
            s.turn(f(u, H, .85), [(0, .17), (.18, .20), (.5, .11), (.95, .16)], 6)
        s.block(f, 0, 76, H + .95, H + 1.3, .5, 1.2, L, .06)
    for sg in (-1, 1):
        g = F((L2 * sg, -T * sg), (L2 * sg, T * sg))
        s.quad(L, [g(0, -14), g(2 * T, -14), g(2 * T, H), g(0, H)], g.n)
    s.quad(L, [A3(-L2, -T, H), A3(L2, -T, H), A3(L2, T, H), A3(-L2, T, H)], A3(0, 0, 1))
    s.save("gatewall", 10, 5.0)


def ruin_arch():
    """One arch left standing, and half of the next (sheet panel 9)."""
    s = Goth(303, cut=7)
    for f in (F((-9, -1.1), (9, -1.1)), F((9, 1.1), (-9, 1.1))):
        sg = f.u[0]
        x = lambda u: u if sg > 0 else 18 - u
        s.pierced(f, 2.2 if sg > 0 else 4.4, 13.6 if sg > 0 else 15.8, -2, 11.4, x(7.9), 3.6, -2, 5.4, 1.1, None, .5, .25, rise=4.4, n=12)
        orders(s, f, x(7.9), 3.8, 0, 5.4, .12, 2, .5)
        for i, h in enumerate((10.6, 8.7, 6.0, 4.2)):
            a, b = sorted((x(13.6 + i * .95), x(14.55 + i * .95)))
            s.block(f, a, b, -2, h, -1.1, 0, L, .12)
        for i, h in enumerate((12.6, 11.9, 13.0, 12.1, 11.8, 12.7, 11.7)):
            a, b = sorted((x(2.2 + i * 1.63), x(3.83 + i * 1.63)))
            s.block(f, a, b, 11.4, h, -1.1, .15, L, .12)
        for u in (3.0, 12.8):
            s.buttress(f, x(u), -2, 10.4, 1.2, 1.3, 1.2 if u < 5 else 0)
    s.save("ruin_arch")


def column():
    s = Goth(304)
    s.turn((0, 0, 0), [(0, 1.05), (.5, 1.05), (.7, .85), (1.0, .8)], 8, flat=True, g=.4)
    for i in range(8):
        t = TAU * i / 8
        s.turn((math.cos(t) * .52, math.sin(t) * .52, .9), [(0, .24), (.2, .17), (9.2, .16), (9.4, .26), (9.6, .26)], 6)
    s.turn((0, 0, .9), [(0, .55), (9.6, .52)], 8)
    s.turn((0, 0, 10.4), [(0, .75), (.5, 1.0), (.9, 1.15), (1.2, 1.15)], 8, flat=True, g=.5)
    s.save("column")


def brazier():
    """The fires by the citadel's steps: a stepped stone block with a bowl of coals in it."""
    s = Goth(305)
    for i, (hw, z, h) in enumerate(((1.5, 0, .5), (1.25, .5, .3), (1.0, .8, 1.0), (1.35, 1.8, .35), (1.5, 2.15, .4))):
        s.mould(rect(hw, hw), z, [(0, 0), (0, h - .06), (-.06, h)], L)
    for i in range(4):
        f = F(rect(1.0, 1.0)[i], rect(1.0, 1.0)[(i + 1) % 4])
        for u in (.35, 1.0, 1.65):
            s.block(f, u - .16, u + .16, .9, 1.7, 0, .1, L, .03)
    s.turn((0, 0, 2.5), [(0, 1.25), (.25, 1.32), (.28, 1.1), (.05, 1.0)], 12, IRON)
    s.turn((0, 0, 2.55), [(0, 1.0), (.12, .7), (.2, .02)], 9, GLOW)
    s.save("brazier")


def rings():
    """The great ring that hangs in the light (sheet VII), 26 m across: two hoops, rungs between them, four points. And the armillary's three."""
    s = Goth(306)
    R = 13.0
    s.ring((0, 0, 0), R, .36, G, "y", 96, 6)
    s.ring((0, 0, 0), R - 1.5, .20, G, "y", 96, 6)
    s.ring((0, 0, 0), R - .75, .09, G, "y", 96, 4)
    for i in range(72):
        t = TAU * i / 72
        e = A3(math.cos(t), 0, math.sin(t))
        s.tube([e * (R - 1.5), e * (R - (.2 if i % 6 == 0 else .75))], .11 if i % 6 == 0 else .05, G, 4)
    for i in range(24):
        t = TAU * (i + .5) / 24
        e, g = A3(math.cos(t), 0, math.sin(t)), A3(-math.sin(t), 0, math.cos(t))
        s.tube([e * (R + .2) - g * .5, e * (R + .75), e * (R + .2) + g * .5], .08, G, 4)
    for i in range(4):
        t = TAU * i / 4
        e, g = A3(math.cos(t), 0, math.sin(t)), A3(-math.sin(t), 0, math.cos(t))
        s.tube([e * (R - 2.4), e * (R + .5), e * (R + 2.0), e * (R + 5.2)], [.10, .55, .34, .02], G, 6)
        for q in (-1, 1):
            s.tube([e * (R + .3) + g * q * 1.5, e * (R + 1.1) + g * q * .7, e * (R + 1.6)], [.10, .16, .08], G, 5)
    s.save("ring")
    s = Goth(307)
    s.ring((0, 0, 0), 5.0, .30, G, "y", 72, 6)
    s.ring((0, 0, 0), 4.55, .10, G, "y", 72, 4)
    for i in range(36):
        t = TAU * i / 36
        e = A3(math.cos(t), 0, math.sin(t))
        s.tube([e * 4.55, e * 5.0], .06, G, 4)
        if i % 9 == 0:
            s.turn(tuple(e * 5.0), [(-.5, .05), (0, .5), (.5, .05)], 6, G)
    s.save("hoop")


def crystals():
    rs = np.random.RandomState(9)
    for v in range(4):
        s = Goth(310 + v)
        n = (9, 14, 5, 22)[v]
        for i in range(n):
            t, k = rs.rand() * TAU, rs.rand() ** .6
            lean = (.18 + .75 * k) * (1.0 if i else .05)
            h = (4.6, 3.4, 7.5, 1.7)[v] * (1.15 - .62 * k) * rs.uniform(.65, 1.05) * (1.25 if i == 0 else 1)
            r = h * rs.uniform(.085, .13)
            d = A3(math.cos(t) * lean, math.sin(t) * lean, 1.0); d /= np.linalg.norm(d)
            x = np.cross(d, A3(.3, .9, .1)); x /= np.linalg.norm(x); y = np.cross(d, x)
            base = A3(math.cos(t), math.sin(t), 0) * k * (1.1, 1.3, .9, 1.5)[v] - d * .5
            a0 = rs.rand() * TAU
            rr = [r * rs.uniform(.72, 1.15) for _ in range(6)]
            ring = lambda z, q: [base + d * z + (x * math.cos(a0 + TAU * j / 6) + y * math.sin(a0 + TAU * j / 6)) * rr[j] * q for j in range(6)]
            tip = base + d * h + x * r * rs.uniform(-.5, .5)
            A, Z = ring(0, .8), ring(h * .74, 1.0)
            Z = [z + d * rs.uniform(-.06, .05) * h for z in Z]
            for j in range(6):
                q = (j + 1) % 6
                s.quad(ICE, [A[j], A[q], Z[q], Z[j]], (A[j] + A[q]) / 2 - base, (.1, .1, .8, .8), div=False)
                s.quad(ICE, [Z[j], Z[q], tip, tip], (Z[j] + Z[q]) / 2 - base - d * h * .74 + d * .2, (.8, .8, 1, 1), div=False)
        s.save("crystal_%d" % v, 6, 3)


def icefall():
    """Falling water that stopped: columns of ice off a lip, some down to the ground, some not. Top centre at the origin; 0: 10 x 20 m, 1: 6 x 9."""
    for v in range(2):
        rs = np.random.RandomState(40 + v)
        s = Goth(320 + v)
        W, H, n = (10, 20, 96) if v == 0 else (6, 9, 52)
        nx = 26
        G_ = []
        for i in range(9):                                     # the sheet behind them
            t = i / 8
            G_.append([A3((-W / 2 + W * j / nx) * (1 + .1 * t), .5 - (.5 + 1.3 * t ** .5) * (1 - abs(j / nx * 2 - 1) ** 5) - .15 * math.sin(j * 2.1 + i), -H * t) for j in range(nx + 1)])
        k = len(s.V)
        for r in G_:
            s.V += r; s.C += [.2] * len(r)
        for i in range(8):
            for j in range(nx):
                a = k + i * (nx + 1) + j
                s.Q.append((a, a + nx + 1, a + nx + 2, a + 1)); s.M.append("ae_pane_fall"); s.Sm.append(True)
        for i in range(n):
            u = rs.uniform(-1, 1)
            whole = rs.rand() < .42
            l = H * (rs.uniform(.92, 1.0) if whole else rs.uniform(.12, .8) ** 1.2)
            r0 = rs.uniform(.16, .42) * (1.25 if whole else 1)
            x, y = u * W / 2, .1 - (.55 + rs.rand() * .55) * (1 - abs(u) ** 4)
            P, R = [], []
            m = max(6, int(l / 1.1))
            for q in range(m + 1):
                t = q / m
                z = l * t
                P.append(A3(x * (1 + .1 * z / H) + .10 * math.sin(z * 1.7 + i), y - 1.45 * (z / H) ** .5 - .06 * math.sin(z * 2.6 + i * 2), .1 - z))
                R.append(r0 * (.55 + .5 * min(1, t * 4)) * (1 + .20 * math.sin(z * 2.9 + i * 1.3) + .1 * math.sin(z * 6.1 + i)) * ((1 + .7 * t * t) if whole else max(.03, 1 - t ** 1.7)))
            s.tube(P, R, "ae_pane_fall", 7)
        s.save("icefall_%d" % v, 6, 4)


def statue():
    """The hooded ones: head bowed, both hands on a grounded sword."""
    K.guardian.__globals__["redo"] = redo
    redo(C.colossus, ("go = U(ringset(p, c, .72, .055), ell(p, c, (.2, .2, .2)), cone(p, (.12, 1.72, 3.7), (.12, 1.72, 5.6), .05, .04))",
                      "go = U(sbox(p, (0, 1.95, 2.2), (.26, .055, 2.2), .02), sbox(p, (0, 1.95, 4.55), (.95, .12, .11), .04), cone(p, (0, 1.95, 4.5), (0, 1.95, 5.5), .10, .09), ell(p, (0, 1.95, 5.62), (.2, .2, .2)))"),
         ('out("ae_colossus"', 'out("%shooded"' % K.PRE))


def throne():
    if DEEP:                                                  # a plain stone chair nobody has sat in
        s = Goth(330)
        s.cube((0, 0, .36), (.62, .60, .36), L, .05)
        s.cube((0, -.52, 1.25), (.62, .13, 1.25), L, .05)
        for x in (-.56, .56):
            s.cube((x, .02, .92), (.11, .52, .22), L, .04)
        s.mould(rect(1.6, 1.6), -.3, [(0, 0), (0, .24), (-.06, .3)], L)
        s.save("seat")
        return
    s = Goth(331)
    for i in range(4):
        s.mould(rect(4.6 - .75 * i, 3.6 - .55 * i, (0, .3)), .34 * i, [(0, 0), (0, .29), (-.05, .34)], L)
    s.cube((0, .1, 1.95), (1.0, .9, .6), L, .06)
    for x, h, k in ((0, 9.5, 1.4), (-1.0, 7.4, 1.0), (1.0, 7.4, 1.0), (-1.9, 5.4, .8), (1.9, 5.4, .8)):
        s.cube((x, -.95 - abs(x) * .1, 1.3 + h / 2), (.42, .24, h / 2), L, .07)
        s.pinnacle((x, -.95 - abs(x) * .1, 1.3 + h), k)
    for x in (-1.15, 1.15):
        s.cube((x, .2, 2.7), (.22, .95, .5), L, .06)
        s.turn((x, 1.05, 3.2), [(0, .2), (.3, .3), (.9, .02)], 6, ICE, flat=True)
    s.save("throne")


def shelf():
    """Memory racks: 3.2 m wide, 4.4 m high, forty jars."""
    s = Goth(332)
    for x in (-1.55, 1.55):
        s.cube((x, 0, 2.2), (.09, .32, 2.2), WOOD, .02)
    for i in range(6):
        z = .15 + i * .82
        s.cube((0, 0, z), (1.55, .32, .05), WOOD, .02)
        if i < 5:
            for j in range(8):
                if s.rs.random() < .14: continue
                x = -1.32 + j * .377 + s.rs.uniform(-.03, .03)
                h = s.rs.uniform(.34, .52)
                m = ICE if s.rs.random() > .35 else D
                s.turn((x, s.rs.uniform(-.06, .08), z + .05), [(0, .11), (.03, .13), (h * .7, .13), (h * .85, .08), (h, .085)], 10, m, soft=True)
                s.turn((x, 0, z + .05 + h), [(0, .09), (.07, .08), (.075, .01)], 8, WOOD)
    s.save("jars")


def bookcase():
    s = Goth(333)
    for x in (-1.6, 1.6):
        s.cube((x, 0, 3.4), (.14, .42, 3.4), L, .04)
        s.pinnacle((x, 0, 6.8), .5)
    s.cube((0, -.38, 3.4), (1.6, .04, 3.4), WOOD, 0)
    for i in range(8):
        z = .2 + i * .86
        s.cube((0, 0, z), (1.6, .38, .05), WOOD, .02)
        x = -1.42
        while i < 7 and x < 1.4:
            w = s.rs.uniform(.05, .12)
            if s.rs.random() < .06:
                x += w * 3; continue
            h = s.rs.uniform(.42, .68)
            s.cube((x + w / 2, .06, z + .05 + h / 2), (w / 2 - .004, .24, h / 2), [CLOTH, WOOD, IRON, "ae_cloth"][s.rs.randrange(4)], .008)
            x += w
    s.save("books")


def boxed_house(name, w, d, floors, seed):
    """The Forgotten City's houses: narrow stone fronts, tall shutters, steep slate, a corner turret."""
    s = Goth(seed)
    P = rect(w, d)
    fh = 3.8
    s.stand(P, 3.0, .5)
    z = 0
    for i in range(floors):
        f = F(P[2], P[3])
        if i == 0:
            u = f.l * .5
            s.pierced(f, 0, f.l, 0, fh, u, .85, 0, 2.0, .6, WOOD, .25, .14, rise=1.1, n=8)
            for q in (u - 2.4, u + 2.4):
                if .8 < q < f.l - .8:
                    s.block(f, q - .5, q + .5, 1.2, 2.8, 0, .02, LIT if s.rs.random() > .8 else D, 0)
                    s.tube([f(e[0], e[1], .08) for e in s.arc(q, .55, 1.1, 2.3, .8, 6)], .10, L, 5)
            s.ribbed(P, 0, fh, 2.8, .42, .9, skip=(2,), shaft=.24, deep=.2)
            s.mould(P, fh - .4, [(0, 0), (.2, .12), (.2, .3), (0, .4)], cap=False)
        else:
            s.ribbed(P, z, fh, 2.3, .40, .82, shaft=.22, deep=.2)
        z += fh
    k = w + .45
    s.mould(P, z - .1, [(0, 0), (.45, .15), (.45, .4)], cap=False)
    for sg in (-1, 1):
        s.quad(B, [A3(sg * (w + .45), -d - .1, z + .2), A3(sg * (w + .45), d + .1, z + .2), A3(0, d + .1, z + k * 1.7), A3(0, -d - .1, z + k * 1.7)], A3(sg, 0, .5))
        f = F((-w * sg, -d * sg), (w * sg, -d * sg))
        s.gable(f, z + .1, w + .5, k * 1.75, .5, .7)
    s.cube((w * .55, -d * .4, z + k * 1.0), (.5, .42, k * 1.05), L, .05)
    if floors > 2:
        q = (w, d)
        s.turn((q[0], q[1], 3.2), [(0, .1), (1.4, 1.1), (z - 1.6, 1.1), (z - 1.4, 1.3), (z - 1.0, 1.3)], 8, flat=True, g=.3)
        s.spire((q[0], q[1], z + 2.2), 1.15, 6.0, 8, crock=False)
    s.save(name)


def lamp():
    s = Goth(335)
    s.mould(rect(.32, .32), 0, [(.18, 0), (.18, .3), (0, .5), (-.08, .8), (-.08, 3.0), (.12, 3.2), (.12, 3.4)], L)
    s.cube((0, 0, 3.8), (.24, .24, .36), GLOW, .02)
    for q in rect(.28, .28):
        s.cube((q[0], q[1], 3.8), (.045, .045, .42), IRON, 0)
    s.spire((0, 0, 4.2), .40, 1.3, 4, IRON, False)
    s.save("lamp")


def pieces():
    """Fallen stone: a capital, a drum, a broken pinnacle, a block, to lie about."""
    s = Goth(336)
    for i in range(9):
        x, y = s.rs.uniform(-2, 2), s.rs.uniform(-2, 2)
        k = s.rs.uniform(.25, .75)
        s.mould(rect(k, k * .7, (x, y)), -.2, [(0, 0), (.02, k * .7), (-.06, k + .1)], L)
    s.save("rubble")


def stairs():
    C.stairs("stairs", 6.6, 3.0) if False else C.JOBS["stairs"]()


def figure(s, p, h, n=8):
    """One of the hooded, small, for a niche: robe, sleeves meeting, a hood bent forward."""
    s.turn(p, [(0, .20 * h), (.03 * h, .24 * h), (.10 * h, .19 * h), (.45 * h, .15 * h), (.66 * h, .19 * h), (.76 * h, .17 * h), (.82 * h, .09 * h), (.88 * h, .10 * h), (.95 * h, .09 * h), (1.0 * h, .02 * h)], n, soft=True)


def niche(s, f, u, z, h, w=1.0):
    """A statue under a canopy, on a corbel, standing off the wall."""
    s.block(f, u - w, u + w, z, z + h, 0, .04, "ae_dark", 0)
    for q in (-1, 1): s.block(f, u + q * w - .16, u + q * w + .16, z - .1, z + h, 0, .5, L, .05)
    s.tube([f(e[0], e[1], .35) for e in s.arc(u, w, z + h * .8, z + h * .9, w * 1.5, 8)], .17, L, 5)
    s.block(f, u - w * .8, u + w * .8, z - .7, z - .1, 0, .95, L, .1)
    figure(s, f(u, z - .1, .5), h * .84)
    s.turn(f(u, z + h * .95 + w * 1.2, .35), [(0, .34), (.3, .28), (1.8, .03)], 6, flat=True)


def balcony(s, f, u, z, w=2.6, d=1.7):
    """On four corbels, with a balustrade."""
    s.block(f, u - w, u + w, z - .35, z, 0, d, L, .08); s.block(f, u - w - .12, u + w + .12, z - .12, z + .06, 0, d + .14, L, .04)
    for q in np.linspace(-.85, .85, 4):
        for i in range(3): s.block(f, u + q * w - .2, u + q * w + .2, z - .8 - .45 * i, z - .35 - .45 * i, 0, d * (.9 - .28 * i), L, .05)
    for q in np.linspace(-1, 1, 11): s.turn(f(u + q * (w - .12), z, d - .15), [(0, .10), (.2, .14), (.5, .07), (.85, .10)], 5)
    s.block(f, u - w, u + w, z + .85, z + 1.08, d - .32, d + .02, L, .04)


def worn(s, k, amp=.05, size=.9):
    """Weather: everything added since vertex k is nudged out of true, more at the corners than in the middle."""
    rs = np.random.RandomState(9); T = rs.rand(64, 3) * TAU; W = rs.randn(64, 3) / size
    V = np.array(s.V[k:]); o = np.zeros_like(V)
    for i in range(12): o += np.sin(V @ W[i][:, None] + T[i][0]) * rs.randn(3) * .4
    V += o * amp; s.V[k:] = list(V)


def ledge(name="ledge"):
    """What the last country is first seen from: a broken podium of old landings, steps up its near side and down its right, posts gone from
    its corners. Origin: ground at the middle. Godot +z (away from the player) is -y here; the top landing is 1.35 above the ground."""
    s = Goth(491, cut=8); rs = s.rs; k0 = len(s.V)

    def course(x0, x1, y0, y1, z0, z1, lx=1.5, ly=1.1, keep=1.0, j=.04):      # a layer of laid stone, block by block
        y = y0
        row = 0
        while y < y1 - .2:
            dy = min(ly * rs.uniform(.85, 1.2), y1 - y); dy = y1 - y if y1 - y - dy < .4 else dy
            x = x0 - (rs.uniform(0, .5) * lx if row % 2 else 0)
            while x < x1 - .15:
                dx = lx * rs.uniform(.75, 1.35); a, b = max(x, x0), min(x + dx, x1); b = x1 if x1 - b < .35 else b
                edge = a < x0 + .1 or b > x1 - .1 or y < y0 + .1 or y + dy > y1 - .1
                if b - a > .15 and not (edge and rs.random() > keep):
                    t = z1 + rs.uniform(-j, j * .4); c = rs.uniform(.03, .08)
                    ox, oy = ((rs.uniform(-.14, .10), rs.uniform(-.12, .08)) if edge else (0, 0))
                    s.cube(((a + b) / 2 + ox, y + dy / 2 + oy, (z0 + t) / 2), ((b - a) / 2 - .012, dy / 2 - .012, (t - z0) / 2), L, c)
                x = b if b == x1 else x + dx
            y += dy; row += 1

    course(-9.5, 9.2, -5.6, 3.2, -1.2, .38, 1.9, 1.4, .72)            # lowest, ragged
    course(-7.4, 6.4, -5.0, 2.0, .36, .78, 1.6, 1.2, .86)
    course(-4.6, 3.6, -4.4, .9, .76, 1.35, 1.7, 1.25, 1.0, .02)       # where he stands
    course(3.7, 7.6, -5.4, -1.2, .76, 1.75, 1.5, 1.3, .9)              # the higher bench on the left
    course(4.3, 7.2, -5.2, -2.6, 1.74, 2.15, 1.4, 1.2, .9)
    for i in range(6):                                                    # the near steps, up from the path
        course(-3.4, 2.9, .85 + i * .52, 1.42 + i * .52, -.6, 1.13 - i * .21, 1.7, .6, .93, .015)
    for i in range(6):                                                    # and down off the right side
        course(-5.2 - i * .56, -4.6 - i * .56, -4.0, -.4, -.7, 1.13 - i * .21, .62, 1.3, .9, .02)
    for x, y, z, w, h in ((-3.9, .4, 1.3, .52, 1.15), (3.2, .6, 1.3, .56, .7), (-8.4, -1.6, .3, .55, 1.5), (-6.9, .9, .3, .5, .8)):      # posts
        s.cube((x, y, z + .14), (w * 1.3, w * 1.3, .16), L, .05); s.cube((x, y, z + h / 2), (w, w, h / 2), L, .07)
        for i in range(4):
            g = F(rect(w, w, (x, y))[i], rect(w, w, (x, y))[(i + 1) % 4]); s.block(g, w * .45, w * 1.55, z + .42, z + h - .12, 0, .04, "ae_dark", 0); s.block(g, w * .62, w * 1.38, z + .5, z + h - .2, .02, .10, L, .04)
        s.mould(rect(w, w, (x, y)), z + h - .06, [(0, 0), (.12, .1), (.12, .26), (-.1, .34)], cap=True)
    s.cube((5.8, -3.9, 2.6), (.62, .62, .5), L, .08); s.turn((5.8, -3.9, 3.1), [(0, .95), (.12, .95), (.2, .62), (.9, .52), (1.0, .66), (1.15, .60), (2.1, .06)], 4, flat=True, turn=.5)
    for i in range(34):                                                    # what fell off
        a, q = rs.uniform(0, TAU), rs.uniform(.85, 1.25); x, y, r = 9.6 * math.cos(a) * q, -1 + 5.4 * math.sin(a) * q, rs.uniform(.14, .5) ** 1.1
        s.cube((x, y, r * .3), (r * rs.uniform(.7, 1.5), r * rs.uniform(.6, 1.1), r * .6), L, r * .22)
    worn(s, k0, .035, .7)
    s.save(name, 12, 2.5)


def stairs_grand(name="stairs_g"):
    """A great flight, 12 m wide, rising 6 over 12, between stepped cheeks with lamps' plinths. Bottom front edge at the origin, rising toward -y."""
    s = Goth(492, cut=8); k0 = len(s.V); n = 30
    for i in range(n):
        z, y = 6.0 * (i + 1) / n, -12.0 * i / n
        x = -6.0
        while x < 6.0 - .1:
            w = min(s.rs.uniform(1.4, 2.6), 6.0 - x); s.cube((x + w / 2, y - .31, z - .35), (w / 2 - .01, .31, .35), L, .025); x += w
    for q in (-1, 1):
        for i in range(4):
            y0, z = -3.0 * i, 1.5 * (i + 1) + .5
            s.cube((q * 6.7, y0 - 1.5, z / 2 - 1.0), (.7, 1.55, z / 2 + 1.0), L, .08); s.cube((q * 6.7, y0 - 1.5, z + .12), (.86, 1.65, .14), L, .06)
        for y0, z in ((-.7, 2.1), (-11.2, 6.6)):
            s.cube((q * 6.7, y0, z + .8), (.62, .62, .9), L, .07); s.mould(rect(.62, .62, (q * 6.7, y0)), z + 1.5, [(0, 0), (.2, .14), (.2, .36), (0, .44)], cap=True)
    worn(s, k0, .02, .8); s.save(name, 10, 3.0)


def blocks(s, P, z, h=1.7, w=1.7, gap=1.1, out=.7, ruin=0.0):
    """The Depths' own battlement: heavy square teeth on a bold cornice, some of them gone."""
    s.mould(P, z - 2.2, [(0, 0), (.25, .2), (.25, .7), (out * .7, 1.3), (out, 1.4), (out, 2.3), (out - .3, 2.3)], cap=False)
    O = grow(P, out)
    for i in range(len(O)):
        f, g = F(O[i], O[(i + 1) % len(O)]), F(P[i], P[(i + 1) % len(P)])
        for j in range(max(2, int(g.l / 1.5))):
            u = g.l * (j + .5) / max(2, int(g.l / 1.5))
            s.block(g, u - .24, u + .24, z - 1.9, z - .8, 0, out * .75, L, .04)
        n = max(2, round((f.l + gap) / (w + gap)))
        for j in range(n):
            u = f.l * (j + .5) / n
            k = h * (1.3 if j in (0, n - 1) else 1.0) * (s.rs.uniform(.1, .5) if s.rs.random() < ruin else 1)
            ww = f.l / n * w / (w + gap)
            s.block(f, u - ww * .5, u + ww * .5, z, z + k, -.9, 0, L, .08)
            if k > h * .9: s.block(f, u - ww * .5 - .12, u + ww * .5 + .12, z + k - .02, z + k + .28, -1.0, .14, L, .06)
    c = np.mean([A3(*q, z) for q in P], 0)
    for i in range(len(P)):
        s.quad(L, [A3(*P[i], z), A3(*P[(i + 1) % len(P)], z), c, c], A3(0, 0, 1), div=False)


def keep(name, hw, hd, stages, seed, deep=30, dark=.86, turrets=True, ruin=.12, top="blocks"):
    """The buried city's towers: square, thick, few big openings, a bold cornice between each stage, a flat broken head.
    stages: (height, set-back, kind); kind: blind, arcade, lights."""
    s = Goth(seed, cut=8)
    P = rect(hw, hd)
    s.stand(P, deep, 1.6)
    z = 0
    for i, (h, back, kind) in enumerate(stages):
        last = i == len(stages) - 1
        for j in range(4):
            f = F(P[j], P[(j + 1) % 4])
            n = max(1, round((f.l - 3) / {"arcade": 6.2, "lights": 4.6, "blind": 5.4}[kind]))
            c = min(2.4, f.l * .16)                             # the corner piers
            w = (f.l - 2 * c) / n
            for e in (0, f.l - c):
                s.quad(L, [f(e, z), f(e + c, z), f(e + c, z + h), f(e, z + h)], f.n)
                s.block(f, e if e else -.02, e + c, z, z + h - 1.6, 0, .9, L, .12)
                for q in (.3, .7): s.block(f, e + c * q - .16, e + c * q + .16, z + 1.6, z + h - 3.0, .9, 1.12, L, .04)
            for q in range(n):
                u0, u1, uc = c + w * q, c + w * (q + 1), c + w * (q + .5)
                if kind == "arcade" and s.rs.random() > .1:
                    a = min(2.3, w * .36); sp = z + h * .60; sill = z + h * .10
                    s.pierced(f, u0, u1, z, z + h, uc, a, sill, sp, 1.6, LIT if s.rs.random() > dark else D, 0, 0, rise=a * 1.25, n=10, key=False)
                    orders(s, f, uc, a + .06, sill, sp, 0, 2, .5)
                elif kind == "lights":
                    a = min(.85, w * .16); sp = z + h * .66
                    lit = LIT if s.rs.random() > dark else D
                    for g, x0, x1 in ((-1, u0, uc), (1, uc, u1)):
                        s.pierced(f, x0, x1, z, z + h, uc + g * w * .21, a, z + h * .18, sp, 1.0, lit, .22, .16, rise=a * 1.5, key=False, n=8)
                else:
                    s.quad(L, [f(u0, z), f(u1, z), f(u1, z + h), f(u0, z + h)], f.n)
                    if w > 3.4 and s.rs.random() > .35: niche(s, f, uc, z + h * .34, min(6.5, h * .36), min(1.3, w * .24))
                    elif s.rs.random() > .4: s.block(f, uc - .3, uc + .3, z + h * .4, z + h * .7, 0, .03, D, 0)
                    for e in range(max(2, int(w / 1.1))):      # blind arcading under the cornice
                        v = u0 + w * (e + .5) / max(2, int(w / 1.1)); s.block(f, v - .28, v + .28, z + h - 4.4, z + h - 2.4, 0, .03, "ae_dark", 0); s.tube([f(x_[0], x_[1], .1) for x_ in s.arc(v, .36, z + h - 4.5, z + h - 2.8, .6, 5)], .09, L, 4)
                if kind == "lights" and q == n // 2 and n > 1: balcony(s, f, uc if n % 2 else u0, z + h * .16, min(3.0, w * .7))
                if q: s.block(f, u0 - .45, u0 + .45, z, z + h - 1.4, 0, .7, L, .1)
        z += h
        if last: break
        for j in range(4): g = F(P[j], P[(j + 1) % 4]); s.block(g, 0, g.l, z - 1.75, z - 1.5, 0, .14, G, 0)      # a line of gold under each cornice
        s.mould(P, z - 1.4, [(0, 0), (.25, .15), (.25, .6), (.8, .9), (.8, 1.5), (0, 1.6)], cap=False)
        if back:
            c = np.mean([A3(*q, z) for q in P], 0)
            for q in range(4): s.quad(L, [A3(*P[q], z), A3(*P[(q + 1) % 4], z), c, c], A3(0, 0, 1), div=False)
            for q in grow(P, -.8):                              # what stands on the corner of each set-back
                s.cube((q[0], q[1], z + 1.3), (.8, .8, 1.3), L, .1); s.turn((q[0], q[1], z + 2.6), [(0, 1.15), (.3, 1.15), (.35, .85), (2.6, .05)], 4, flat=True, turn=.5)
            P = grow(P, -back)
    if top == "blocks":
        blocks(s, P, z, ruin=ruin)
    else:
        s.jag(P, z, 7.0, 1.4, 6)
    if turrets:
        for i, q in enumerate(grow(P, .2)):
            if s.rs.random() < ruin * 1.5: continue
            k = 5.2 + 1.6 * s.rs.random()
            s.cube((q[0], q[1], z - 1.5 + k / 2), (1.35, 1.35, k / 2 + 1.5), L, .14)
            for e in range(4):
                g = F(rect(1.35, 1.35, (q[0], q[1]))[e], rect(1.35, 1.35, (q[0], q[1]))[(e + 1) % 4]); s.block(g, 1.0, 1.7, z + 1.2, z + k - 2.2, 0, .03, D, 0)
            s.mould(rect(1.35, 1.35, (q[0], q[1])), z + k - 1.5, [(0, 0), (.35, .3), (.35, .9)], cap=True)
            s.turn((q[0], q[1], z + k - .6), [(0, 1.5), (.2, 1.3), (3.4, .06)], 4, flat=True, turn=.5)
    s.save(name, 8, 6.0)


def pillar(name, seed, h=17, w=1.7):
    """One post of something, still standing by itself."""
    s = Goth(seed, cut=8)
    s.mould(rect(w, w), -8, [(.9, 0), (.9, 7), (.5, 8), (.5, 9), (0, 9.6), (0, 8 + h - 2.4), (.35, 8 + h - 2.0), (.35, 8 + h - 1.2), (.75, 8 + h - .8), (.75, 8 + h)])
    for i in range(4):
        P = rect(w, w); f = F(P[i], P[(i + 1) % 4])
        s.block(f, f.l * .5 - w * .42, f.l * .5 + w * .42, 3.4, h - 4.4, 0, .05, "ae_dark", 0)
        for u in (.28, f.l - .28): s.block(f, u - .26, u + .26, 1.8, h - 2.6, 0, .28, L, .05)
        s.tube([f(e[0], e[1], .16) for e in s.arc(f.l * .5, w * .46, 3.2, h - 4.6, w * .9, 8)], .13, L, 5)
    s.turn((0, 0, h), [(0, w * 1.1), (.5, w * 1.1), (.55, w * .8), (4.4, .08)], 4, flat=True, turn=.5)
    s.save(name, 8, 4.0)


def slit(name="slit"):
    """A cliff of masonry with one very tall lit door in it."""
    s = Goth(471, cut=8)
    W, H, T = 13.0, 27.0, 4.0
    for sg in (1, -1):
        f = F((-W * sg, -T * sg), (W * sg, -T * sg))
        s.pierced(f, 0, 26, -14, H, 13, 1.9, -14, 10.5, T, None, 0, 0, rise=3.4, n=14, key=False)
        orders(s, f, 13, 2.0, -14, 10.5, 0, 4, .55)
        for u, w, d in ((7.6, 1.1, 2.2), (18.4, 1.1, 2.2), (1.4, 1.4, 2.8), (24.6, 1.4, 2.8)):
            s.block(f, u - w, u + w, -14, 9, 0, d, L, .12); s.block(f, u - w * .8, u + w * .8, 9, H - 2, 0, d * .7, L, .1); s.block(f, u - w, u + w, 8.7, 9.4, 0, d + .1, L, .08)
        for u in (4.5, 21.5):
            s.block(f, u - .5, u + .5, 11, 18, 0, .03, D, 0); s.tube([f(e[0], e[1], .14) for e in s.arc(u, .75, 10.8, 17.4, 1.3, 8)], .16, L, 5)
    blocks(s, rect(W, T), H, ruin=.25)
    for sg in (-1, 1):
        g = F((W * sg, -T * sg), (W * sg, T * sg)); s.quad(L, [g(0, -14), g(2 * T, -14), g(2 * T, H), g(0, H)], g.n)
    s.save(name, 8, 5.0)


J = {"portal": portal, "door": doors, "viaduct": lambda: viaduct("viaduct"), "viaduct_b": lambda: viaduct("viaduct_b", seed=15, broken=True), "ruin_arch": ruin_arch, "column": column, "brazier": brazier,
     "ring": rings, "statue": statue, "throne": throne, "lamp": lamp, "rubble": pieces, "stairs": lambda: C.JOBS["stairs"](), "bridge": K.span,
     "wall_a": lambda: wall("wall_a", 16, 15, 341), "wall_b": lambda: wall("wall_b", 16, 12, 342, "jag"), "wall_c": lambda: wall("wall_c", 24, 22, 343),
     "hall_a": lambda: hall("hall_a", 9, 13, 24, 344), "hall_b": lambda: hall("hall_b", 7, 9, 18, 345),
     "tower_a": lambda: tower("tower_a", 2.6, [(12, .3), (12, .4), (10, .4)], "spire", 351),
     "tower_b": lambda: tower("tower_b", 4.4, [(13, .3), (13, .4), (9, 0)], "crown", 352, bay=2.2),
     "tower_c": lambda: tower("tower_c", 5.6, [(17, .7), (15, .9), (13, .9)], "keep", 353, 26),
     "tower_d": lambda: tower("tower_d", 3.4, [(14, .4), (11, 0)], "jag", 354),
     "tower_e": lambda: tower("tower_e", 1.7, [(9, .2), (9, .25)], "spire", 355, 8, bay=1.7),
     "tower_f": lambda: tower("tower_f", 3.6, [(12, 0), (8, 0)], "crown", 356, n=8, bay=2.6),
     "tower_g": lambda: tower("tower_g", 8.0, [(24, 1.0), (22, 1.4), (18, 1.4)], "keep", 357, 40, bay=2.7),
     "tower_h": lambda: tower("tower_h", 2.4, [(16, .3), (14, 0)], "jag", 358, 20, bay=1.9)}
if DEEP:
    J.update({"keep_a": lambda: keep("keep_a", 11, 9, [(20, 0, "blind"), (17, 1.4, "arcade"), (12, 0, "lights")], 481), "keep_b": lambda: keep("keep_b", 7.5, 7.5, [(18, 0, "lights"), (16, 1.0, "blind"), (12, 0, "arcade")], 482),
              "keep_c": lambda: keep("keep_c", 17, 9, [(16, 0, "arcade"), (14, 1.6, "lights"), (11, 0, "arcade")], 483), "keep_d": lambda: keep("keep_d", 5.2, 5.2, [(20, .5, "blind"), (14, 0, "lights")], 484),
              "keep_e": lambda: keep("keep_e", 6, 5, [(14, 0, "blind"), (8, 0, "lights")], 485, turrets=False, ruin=.6, top="jag"), "keep_f": lambda: keep("keep_f", 13, 10, [(22, 1.2, "arcade"), (20, 1.4, "lights"), (18, 1.6, "arcade"), (12, 0, "lights")], 486),
              "ledge": ledge, "stairs_g": stairs_grand, "pillar": lambda: pillar("pillar", 487), "slit": slit, "stump": lambda: keep("stump", 5, 5, [(9, 0, "blind")], 488, turrets=False, ruin=.5),
              "bookcase": bookcase, "gatewall": gatewall, "house_a": lambda: boxed_house("house_a", 3.6, 4.4, 2, 461), "house_b": lambda: boxed_house("house_b", 4.2, 4.0, 3, 462), "house_c": lambda: boxed_house("house_c", 3.2, 5.0, 3, 463)})
else:
    J.update({"crystal": crystals, "icefall": icefall, "shelf": shelf, "house_a": lambda: boxed_house("house_a", 3.6, 4.4, 2, 361), "house_b": lambda: boxed_house("house_b", 4.2, 4.0, 3, 362), "house_c": lambda: boxed_house("house_c", 3.2, 5.0, 3, 363)})
for j in (K.A[1].split(",") if len(K.A) > 1 else J):
    try:
        J[j]()
        print("GOTH OK", j)
    except Exception:
        import traceback
        traceback.print_exc()
        print("GOTH FAIL", j)
