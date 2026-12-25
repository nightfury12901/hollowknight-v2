"""Aetherion's city in cut stone: crisp, polygon-built masonry (not sculpted fields) after the user's reference sheet.
Arcaded storeys, corbelled cornices, balustrades, pinnacles, belfries and domes, all from one small set of moves.

  blender -b --factory-startup --python tools/blender/build_aetherion_city.py -- <job>[,<job>...]
"""
import math
import os
import random
import sys

import bpy
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import build_aetherion_kit2 as k2
import build_aetherion_kit as ak
import build_courtyard_overhaul as co
from build_aetherion_kit import TAU, box as sbox, cb, clear, cone, ell, fbm, lathe as slathe, mx, mn, out, ringset, S, U, sstep, weather
from sculpt import Grid

L, G, D, B = "ae_lime", "ae_gold", "ae_glass", "ae_lapis"
A3 = lambda *v: np.array(v, float)


class F:
    """A wall plane: u along it, z up, d out of it."""
    def __init__(s, a, b):
        s.a, s.l = A3(*a, 0), math.hypot(b[0] - a[0], b[1] - a[1])
        s.u = (A3(*b, 0) - s.a) / s.l
        s.n = A3(s.u[1], -s.u[0], 0)          # outward for an anticlockwise plan

    def __call__(s, u, z, d=0.0):
        return s.a + s.u * u + s.n * d + A3(0, 0, z)


def rect(hx, hy, c=(0, 0)):
    return [(c[0] - hx, c[1] - hy), (c[0] + hx, c[1] - hy), (c[0] + hx, c[1] + hy), (c[0] - hx, c[1] + hy)]


def ngon(n, r, c=(0, 0), turn=0.5):
    """r is the distance to the flat sides."""
    r = r / math.cos(math.pi / n)
    return [(c[0] + r * math.cos(TAU * (i + turn) / n), c[1] + r * math.sin(TAU * (i + turn) / n)) for i in range(n)]


def grow(P, d):
    o = []
    for i in range(len(P)):
        e, f = F(P[i - 1], P[i]), F(P[i], P[(i + 1) % len(P)])
        k = d / max(1 + float(e.n @ f.n), .2)
        o.append((P[i][0] + (e.n[0] + f.n[0]) * k, P[i][1] + (e.n[1] + f.n[1]) * k))
    return o


class Mesh:
    def __init__(s, seed=1, fine=True, cut=3.4):
        s.V, s.Q, s.C, s.M, s.Sm = [], [], [], [], []
        s.rs, s.fine, s.cut, s.leaf = random.Random(seed), fine, cut, []

    def quad(s, m, p, n=None, g=(.1,) * 4, div=True):
        p = [np.asarray(q, float) for q in p]
        if n is not None:
            c = np.cross(p[2] - p[0], p[3] - p[1])
            if c @ n < 0:
                p, g = p[::-1], tuple(g)[::-1]
        if div:
            la, lb = max(np.linalg.norm(p[1] - p[0]), np.linalg.norm(p[2] - p[3])), max(np.linalg.norm(p[2] - p[1]), np.linalg.norm(p[3] - p[0]))
            a, b = min(6, int(la / s.cut) + 1), min(6, int(lb / s.cut) + 1)
            if a * b > 1:
                at = lambda i, j: (p[0] * (1 - i) + p[1] * i) * (1 - j) + (p[3] * (1 - i) + p[2] * i) * j
                ga = lambda i, j: (g[0] * (1 - i) + g[1] * i) * (1 - j) + (g[3] * (1 - i) + g[2] * i) * j
                for i in range(a):
                    for j in range(b):
                        c = [(i / a, j / b), ((i + 1) / a, j / b), ((i + 1) / a, (j + 1) / b), (i / a, (j + 1) / b)]
                        s.quad(m, [at(*q) for q in c], None, [ga(*q) for q in c], False)
                return
        k = len(s.V)
        s.V += p; s.C += list(g); s.Q.append(tuple(range(k, k + len(p)))); s.M.append(m); s.Sm.append(False)

    # ---- moves
    def block(s, f, u0, u1, z0, z1, d0, d1, m=L, ch=.05):
        """Cut stone on a wall plane, arrises chamfered where they show."""
        if not s.fine:
            ch = 0
        n, u, z = f.n, f.u, getattr(f, "up", A3(0, 0, 1))
        a, b, c, e = u0 + ch, u1 - ch, z0 + ch, z1 - ch
        w = .75 if ch else .15
        s.quad(m, [f(a, c, d1), f(b, c, d1), f(b, e, d1), f(a, e, d1)], n)
        s.quad(m, [f(u0, c, d0), f(u0, c, d1 - ch), f(u0, e, d1 - ch), f(u0, e, d0)], -u)
        s.quad(m, [f(u1, c, d0), f(u1, c, d1 - ch), f(u1, e, d1 - ch), f(u1, e, d0)], u)
        s.quad(m, [f(a, z1, d0), f(b, z1, d0), f(b, z1, d1 - ch), f(a, z1, d1 - ch)], z)
        s.quad(m, [f(a, z0, d0), f(b, z0, d0), f(b, z0, d1 - ch), f(a, z0, d1 - ch)], -z)
        if ch:
            g = (w,) * 4
            s.quad(m, [f(u0, c, d1 - ch), f(a, c, d1), f(a, e, d1), f(u0, e, d1 - ch)], n - u, g)
            s.quad(m, [f(u1, c, d1 - ch), f(b, c, d1), f(b, e, d1), f(u1, e, d1 - ch)], n + u, g)
            s.quad(m, [f(a, z1, d1 - ch), f(b, z1, d1 - ch), f(b, e, d1), f(a, e, d1)], n + z, g)
            s.quad(m, [f(a, z0, d1 - ch), f(b, z0, d1 - ch), f(b, c, d1), f(a, c, d1)], n - z, g)
            s.quad(m, [f(u0, e, d0), f(u0, e, d1 - ch), f(a, z1, d1 - ch), f(a, z1, d0)], z - u, g)
            s.quad(m, [f(u1, e, d0), f(u1, e, d1 - ch), f(b, z1, d1 - ch), f(b, z1, d0)], z + u, g)

    def cube(s, c, h, m=L, ch=.05):
        """Free-standing block: centre c, half sizes h."""
        for f in (F((c[0] - h[0], c[1]), (c[0] + h[0], c[1])), F((c[0] + h[0], c[1]), (c[0] - h[0], c[1]))):
            s.block(f, 0, f.l, c[2] - h[2], c[2] + h[2], 0, h[1], m, ch)

    def arc(s, uc, a, sill, sp, rise=None, n=None):
        n = n or (10 if s.fine else 6)
        r = rise or a * 1.12
        return [(uc - a, sill)] + [(uc - a * math.cos(math.pi * i / n), sp + r * math.sin(math.pi * i / n) ** .94) for i in range(n + 1)] + [(uc + a, sill)]

    def pierced(s, f, u0, u1, z0, z1, uc, a, sill, sp, depth, back=None, band=.2, proud=.1, rise=None, d=0.0, m=L, key=True, n=None):
        """Wall panel with an arched opening: face, reveals, moulded arch, and what stands behind it."""
        P = s.arc(uc, a, sill, sp, rise, n)
        s.quad(m, [f(u0, z0, d), f(uc - a, z0, d), f(uc - a, z1, d), f(u0, z1, d)], f.n)
        s.quad(m, [f(uc + a, z0, d), f(u1, z0, d), f(u1, z1, d), f(uc + a, z1, d)], f.n)
        if sill > z0 + .01:
            s.quad(m, [f(uc - a, z0, d), f(uc + a, z0, d), f(uc + a, sill, d), f(uc - a, sill, d)], f.n)
        mid = f(uc, sp, 0)
        for i in range(1, len(P) - 2):
            (ua, za), (ub, zb) = P[i], P[i + 1]
            s.quad(m, [f(ua, za, d), f(ub, zb, d), f(ub, z1, d), f(ua, z1, d)], f.n, div=False)
        for i in range(len(P) - 1):
            (ua, za), (ub, zb) = P[i], P[i + 1]
            c = f((ua + ub) / 2, (za + zb) / 2, 0)
            s.quad(m, [f(ua, za, d), f(ub, zb, d), f(ub, zb, d - depth), f(ua, za, d - depth)], mid - c)
        if sill > z0 + .01:
            s.quad(m, [f(uc - a, sill, d), f(uc + a, sill, d), f(uc + a, sill, d - depth), f(uc - a, sill, d - depth)], A3(0, 0, 1))
        if back:
            for i in range(1, len(P) - 2):
                s.quad(back, [f(P[i][0], sill, d - depth), f(P[i + 1][0], sill, d - depth), f(*P[i + 1], d - depth), f(*P[i], d - depth)], f.n, div=False)
        if band and s.fine or band > .3:
            O = s.arc(uc, a + band, sill, sp, (rise or a * 1.12) + band, n)
            I = s.arc(uc, a + band * .16, sill, sp, (rise or a * 1.12) + band * .16, n)
            for i in range(len(P) - 1):
                s.quad(m, [f(*I[i], d + proud), f(*I[i + 1], d + proud), f(*O[i + 1], d + proud * .7), f(*O[i], d + proud * .7)], f.n, (.45, .45, .3, .3), div=False)
                c = f((O[i][0] + O[i + 1][0]) / 2, (O[i][1] + O[i + 1][1]) / 2) - mid
                s.quad(m, [f(*O[i], d), f(*O[i + 1], d), f(*O[i + 1], d + proud * .7), f(*O[i], d + proud * .7)], c, div=False)
                s.quad(m, [f(*P[i], d), f(*P[i + 1], d), f(*I[i + 1], d + proud), f(*I[i], d + proud)], f.n, (.2, .2, .6, .6), div=False)
            if key:
                t = sp + (rise or a * 1.12)
                s.block(f, uc - band * .8, uc + band * .8, t - band * .1, t + band * 1.9, d, d + proud * 2, m, .03)

    def mould(s, P, z, prof, m=L, cap=True, g=.45):
        """A profile [(out, up)...] run round a plan."""
        R = [[A3(*q, z + h) for q in grow(P, o)] for (o, h) in prof]
        mo = max(o for o, _ in prof)
        n = len(P)
        for a in range(len(R) - 1):
            ga, gb = (g if prof[a][0] >= mo - .01 else .1), (g if prof[a + 1][0] >= mo - .01 else .1)
            for i in range(n):
                j = (i + 1) % n
                s.quad(m, [R[a][i], R[a][j], R[a + 1][j], R[a + 1][i]], None, (ga, ga, gb, gb))
        if cap:
            c = sum(R[-1]) / n
            for i in range(0, n):
                s.quad(m, [R[-1][i], R[-1][(i + 1) % n], (R[-1][(i + 1) % n] + c) / 2, (R[-1][i] + c) / 2], None)
                s.V += [(R[-1][i] + c) / 2, (R[-1][(i + 1) % n] + c) / 2, c]; s.C += [.1] * 3
                s.Q.append((len(s.V) - 3, len(s.V) - 2, len(s.V) - 1)); s.M.append(m); s.Sm.append(False)

    def cornice(s, P, z, k=1.0, dent=True, cap=True, gold=False):
        """Bed mould, dentils or corbels, and a crown. Its top is z."""
        s.mould(P, z - k, [(0, 0), (.10 * k, .08 * k), (.10 * k, .3 * k), (.22 * k, .4 * k), (.22 * k, .56 * k), (.55 * k, .62 * k), (.55 * k, .82 * k), (.68 * k, .94 * k), (.68 * k, k), (0, k)], cap=cap)
        if gold:
            s.mould(grow(P, .105 * k), z - k + .14 * k, [(0, 0), (.03, .02), (.03, .08), (0, .1)], G, False)
        if dent and s.fine:
            for i in range(len(P)):
                f = F(P[i], P[(i + 1) % len(P)])
                n = max(2, int(f.l / (.62 * k)))
                for j in range(n):
                    u = f.l * (j + .5) / n
                    s.block(f, u - .13 * k, u + .13 * k, z - .68 * k, z - .4 * k, .1 * k, .46 * k, L, 0)

    def turn(s, c, prof, n=12, m=L, soft=False, flat=False, turn=0.0, g=.1):
        """Turned work: [(z, r)...]. soft = one smooth skin (domes)."""
        cs = [(math.cos(TAU * (i + turn) / n), math.sin(TAU * (i + turn) / n)) for i in range(n)]
        ring = lambda z, r: [A3(c[0] + a * r, c[1] + b * r, c[2] + z) for a, b in cs]
        if soft:
            k = len(s.V)
            for z, r in prof:
                s.V += ring(z, r); s.C += [g] * n
            for a in range(len(prof) - 1):
                for i in range(n):
                    j = (i + 1) % n
                    s.Q.append((k + a * n + i, k + a * n + j, k + a * n + n + j, k + a * n + n + i)); s.M.append(m); s.Sm.append(True)
            return
        for (za, ra), (zb, rb) in zip(prof, prof[1:]):
            A, Z = ring(za, ra), ring(zb, rb)
            if flat:
                for i in range(n):
                    s.quad(m, [A[i], A[(i + 1) % n], Z[(i + 1) % n], Z[i]], None, (g,) * 4)
            else:
                k = len(s.V)
                s.V += A + Z; s.C += [g] * (2 * n)
                for i in range(n):
                    j = (i + 1) % n
                    s.Q.append((k + i, k + j, k + n + j, k + n + i)); s.M.append(m); s.Sm.append(True)

    # ---- phrases
    def column(s, c, h, r, n=10):
        s.turn(c, [(0, r * 1.5), (.22 * r, r * 1.5), (.5 * r, r * 1.25), (.62 * r, r), (h - 1.6 * r, r * .86), (h - 1.5 * r, r * 1.05), (h - 1.3 * r, r * .95), (h - .5 * r, r * 1.5), (h, r * 1.55)], n)

    def pinnacle(s, c, k=1.0, gold=True):
        q = math.sqrt(2)
        t = [(0, .5), (.18, .5), (.24, .4), (1.5, .4), (1.56, .56), (1.72, .56), (1.8, .4)]
        s.turn(c, [(a * k, b * k * q) for a, b in t], 4, flat=True, turn=.5, g=.35)
        s.turn(c, [(1.8 * k, .36 * k * q), (4.1 * k, .05 * k)], 4, flat=True, turn=.5, g=.3)
        if s.fine:
            for z, r in ((2.5, .3), (3.1, .2)):
                s.turn((c[0], c[1], c[2]), [((z - .12) * k, .02), (z * k, r * 1.25 * k * q), ((z + .1) * k, .02)], 4, flat=True, turn=.5, g=.5)
        s.turn(c, [(4.0 * k, .02), (4.15 * k, .16 * k), (4.35 * k, .13 * k), (4.4 * k, .05 * k), (4.95 * k, .01)], 6, G if gold else L)

    def balustrade(s, P, z, h=1.05, gap=0.0, sides=None):
        for i in range(len(P)):
            if sides is not None and i not in sides:
                continue
            f = F(P[i], P[(i + 1) % len(P)])
            n = max(1, round(f.l / 2.6))
            for j in range(n + 1):
                u = f.l * j / n
                s.block(f, u - .2, u + .2, z, z + h + .14, -.4, 0, L, .04)
                s.block(F(P[(i + 1) % len(P)], P[i]), f.l - u - .2, f.l - u + .2, z, z + h + .14, 0, .02, L, 0)
            for j in range(n):
                if s.rs.random() < gap:
                    continue
                a, b = f.l * j / n + .2, f.l * (j + 1) / n - .2
                bk = F(P[(i + 1) % len(P)], P[i])
                for z0, z1 in ((0, .16), (h - .18, h)):
                    s.block(f, a, b, z + z0, z + z1, -.34, -.04, L, 0)
                    s.quad(L, [bk(f.l - a, z + z0, .34), bk(f.l - b, z + z0, .34), bk(f.l - b, z + z1, .34), bk(f.l - a, z + z1, .34)], -f.n)
                m = max(2, int((b - a) / (.36 if s.fine else .8)))
                for q in range(m):
                    p = f(a + (b - a) * (q + .5) / m, z + .16, -.19)
                    s.turn(p, [(0, .11), (.12, .07), (.32, .13), (h - .5, .06), (h - .34, .1)], 5 if s.fine else 4)

    def storey(s, P, z, h, bay=3.0, a=.6, sill=1.0, back=D, depth=.5, pil=.32, corn=.7, paired=False, gold=False, plain=(), dent=True, foot=True, skip=()):
        """One ring of arched bays between pilasters, closed by a cornice. Its top is z + h."""
        t = z + h - corn * .95
        for i in range(len(P)):
            if i in skip:
                continue
            f = F(P[i], P[(i + 1) % len(P)])
            n = max(1, round(f.l / bay)) if i not in plain else 0
            if n == 0:
                s.quad(L, [f(0, z), f(f.l, z), f(f.l, t), f(0, t)], f.n)
                continue
            w = f.l / n
            aa = min(a, w * .5 - pil * .75 - .12)
            for j in range(n):
                u0, u1, uc = w * j, w * (j + 1), w * (j + .5)
                sp = t - aa * 1.12 - .45
                if paired and s.fine:
                    b = aa * .46
                    s.pierced(f, u0, uc, z, t, uc - aa * .54, b, z + sill, sp + aa * .3, depth, back, .13, .08, key=False, n=8)
                    s.pierced(f, uc, u1, z, t, uc + aa * .54, b, z + sill, sp + aa * .3, depth, back, .13, .08, key=False, n=8)
                    s.turn(f(uc, z + sill, .02), [(0, .15), (.12, .09), (sp + aa * .3 - z - sill - .2, .085), (sp + aa * .3 - z - sill, .16)], 8)
                else:
                    s.pierced(f, u0, u1, z, t, uc, aa, z + sill, sp, depth, back, .2, .1)
                    if back == D and s.fine:
                        for g in (-.34, .34):                          # leaded lights: two mullions, a ladder of bars
                            s.block(f, uc + aa * g - .035, uc + aa * g + .035, z + sill, sp + aa * .95, -depth, -depth + .1, G, 0)
                        nb = max(2, round((sp - z - sill) / .8))
                        for g in range(1, nb + 1):
                            zz = z + sill + (sp - z - sill) * g / nb
                            s.block(f, uc - aa, uc + aa, zz - .025, zz + .025, -depth, -depth + .07, G, 0)
                if sill > .3 and s.fine:
                    s.block(f, uc - aa - .22, uc + aa + .22, z + sill - .2, z + sill, 0, .2, L, .04)
            if pil:
                for j in range(n + 1):
                    u = w * j
                    lo, hi = u - pil * .5, u + pil * .5
                    if j == 0: lo, hi = -.02, pil
                    if j == n: lo, hi = f.l - pil, f.l + .02
                    s.block(f, lo, hi, z, t, 0, .16, L, .04)
                    s.block(f, lo - .07, hi + .07, z, z + .4, 0, .24, L, .04)
                    s.block(f, lo - .07, hi + .07, t - .3, t, 0, .26, L, .04)
        s.cornice(P, z + h, corn, dent, gold=gold)

    def dome(s, c, r, k=1.0, n=24, ribs=8, m=B, tip=1.0):
        pr = [(r * k * math.sin(t) * (1 + .10 * (t / 1.57) ** 3), r * max(math.cos(t), .0) ** .92) for t in np.linspace(0, 1.52, 9 if s.fine else 6)]
        s.turn(c, pr, n if s.fine else 14, m, soft=True)
        for i in range(ribs):
            t = TAU * (i + .5) / ribs
            e, f = A3(math.cos(t), math.sin(t), 0), A3(-math.sin(t), math.cos(t), 0)
            w = r * .035
            q = [A3(*c) + e * (R * 1.0) + A3(0, 0, z) for z, R in pr]
            o = [A3(*c) + e * (R * 1.03 + .02) + A3(0, 0, z + .02) for z, R in pr]
            for a in range(len(pr) - 1):
                s.quad(L, [o[a] - f * w, o[a] + f * w, o[a + 1] + f * w * .8, o[a + 1] - f * w * .8], e + A3(0, 0, .4), (.4,) * 4, False)
                for g in (-1, 1):
                    s.quad(L, [q[a] + f * w * g, o[a] + f * w * g, o[a + 1] + f * w * g * .8, q[a + 1] + f * w * g * .8], f * g, div=False)
        t = pr[-1][0]
        s.turn((c[0], c[1], c[2] + t - .1 * tip), [(0, .42 * tip), (.25 * tip, .36 * tip), (.3 * tip, .16 * tip), (.7 * tip, .12 * tip), (.85 * tip, .3 * tip), (1.1 * tip, .3 * tip), (1.25 * tip, .09 * tip), (2.6 * tip, .01)], 8, G)

    def lantern(s, c, r, h, k=1.0, n=8, tip=1.0, m=B):
        """Open drum under a dome."""
        P = ngon(n, r, c[:2])
        s.mould(P, c[2], [(.18, 0), (.18, .25), (0, .4)], cap=False)
        s.storey(P, c[2] + .3, h, 99, r * .28, .5, D, r * .22, r * .14, .32 * max(r, 1) ** .5, dent=r > 1.6)
        s.mould(P, c[2] + h + .3, [(-.05, 0), (-.05, .3)], cap=False)
        s.dome((c[0], c[1], c[2] + h + .55), r * 1.04, k, tip=tip, m=m, ribs=n)

    def buttress(s, f, u, z0, z1, w=.6, d=1.0, tip=.9):
        """Stepped buttress, its head carrying a pinnacle."""
        h = z1 - z0
        s.block(f, u - w * .62, u + w * .62, z0, z0 + h * .12, 0, d * 1.25, L, .06)
        s.block(f, u - w * .5, u + w * .5, z0 + h * .12, z0 + h * .55, 0, d, L, .06)
        s.block(f, u - w * .42, u + w * .42, z0 + h * .55, z1, 0, d * .72, L, .06)
        for zz, q in ((z0 + h * .55, d * 1.08), (z1, d * .85)):
            s.block(f, u - w * .6, u + w * .6, zz - .18, zz + .12, 0, q, L, .05)
        if tip:
            s.pinnacle(f(u, z1 + .1, d * .4), tip)

    def grow_here(s, p, r=.8):
        s.leaf.append((p, r))

    def ivy(s, P, z, n, r=.8, drop=1.6):
        """Growth lodged on a ledge, trailing down the wall below."""
        for _ in range(n):
            i = s.rs.randrange(len(P))
            f = F(P[i], P[(i + 1) % len(P)])
            u = s.rs.uniform(.1, .9) * f.l
            k = s.rs.uniform(.7, 1.3)
            for q in range(s.rs.randint(2, 4)):
                s.leaf.append((f(u + s.rs.uniform(-.5, .5) * q, z - q * drop * .4 * k, .15), r * k * (1 - .16 * q)))

    # ---- finish
    def save(s, name, rays=14, reach=5.0):
        clear()
        V = np.array(s.V)
        N = np.zeros_like(V)
        ctr = np.zeros_like(V)
        for q in s.Q:
            p = V[list(q)]
            n = np.cross(p[2] - p[0], p[-1] - p[1]) if len(q) == 4 else np.cross(p[1] - p[0], p[2] - p[0])
            n /= np.linalg.norm(n) + 1e-9
            N[list(q)] += n
            ctr[list(q)] = p.mean(0)
        N /= np.linalg.norm(N, axis=1, keepdims=True) + 1e-9
        bvh = BVHTree.FromPolygons([Vector(v) for v in V], s.Q)
        rg = np.random.RandomState(4)
        d = rg.randn(rays, 3); d /= np.linalg.norm(d, axis=1, keepdims=True)
        P = V * .94 + ctr * .06 + N * .04
        ao = np.ones(len(V))
        for i in range(len(V)):
            o, n, hit = Vector(P[i]), N[i], 0.0
            for e in d:
                w = e + n * 1.02
                w /= np.linalg.norm(w) + 1e-9
                h = bvh.ray_cast(o, Vector(w), reach)
                if h[0] is not None:
                    hit += 1 - .6 * h[3] / reach
            ao[i] = 1 - hit / rays
        z0 = V[:, 2].min()
        damp = np.clip(1 - (V[:, 2] - max(z0, 0)) / 2.2, 0, 1) * .7
        C = np.stack([np.clip(getattr(s, 'lift', .22) + ao * .84, .05, 1), np.clip(np.array(s.C), 0, 1), damp, np.ones(len(V))], 1).astype(np.float32)
        obs = []
        for m in sorted(set(s.M)):
            idx = [i for i, q in enumerate(s.M) if q == m]
            used = sorted({v for i in idx for v in s.Q[i]})
            re = {v: i for i, v in enumerate(used)}
            me = bpy.data.meshes.new(m)
            me.from_pydata([tuple(V[v]) for v in used], [], [tuple(re[v] for v in s.Q[i]) for i in idx])
            me.materials.append(cb.M(m))
            me.polygons.foreach_set("use_smooth", np.array([s.Sm[i] for i in idx], bool))
            at = me.color_attributes.new("Col", "BYTE_COLOR", "POINT")
            at.data.foreach_set("color", C[used].ravel())
            me.color_attributes.active_color = at
            me.update()
            ob = bpy.data.objects.new(m, me)
            bpy.context.scene.collection.objects.link(ob)
            obs.append(ob)
        if s.leaf:
            obs.append(co.leaf_cloud("Leaves", [(tuple(p), r) for p, r in s.leaf], 34 if s.fine else 12, .34 if s.fine else .7, co.M("ae_leaf"), 9, .55, .5, (1, 1, .8)))
        co.save(name, obs)


# ------------------------------------------------------------------ the town
def house(name, w, d, floors, fh, roof, shop=False, seed=3):
    s = Mesh(seed)
    H = floors * fh
    P = rect(w - .3, d - .3)
    s.mould(P, -1.9, [(.3, 0), (.3, 2.2), (.12, 2.4)], cap=False)
    front = 2                                                       # the +y side faces the street
    for i in range(floors):
        z = i * fh + (.3 if i == 0 else 0)
        h = fh - (.3 if i == 0 else 0)
        last = i == floors - 1
        if i == 0:
            s.storey(P, z, h, 2.7, .55, 1.1, D, .5, .34, .55, plain=(front,), gold=False)
            f = F(P[2], P[3])
            t = z + h - .55 * .95
            if shop:                                                 # an arcade to trade from
                n = 3
                for j in range(n):
                    u = f.l / n
                    s.pierced(f, u * j, u * j + u, z, t, u * (j + .5), u * .36, z, t - u * .36 * 1.12 - .35, .9, "ae_dark" if j else "ae_wood", .22, .12)
            else:
                u = f.l
                a0, a1 = u * .5 - 1.6, u * .5 + 1.6
                s.pierced(f, a0, a1, z, t, u * .5, .95, z, z + 1.75, .7, "ae_wood", .28, .16)
                for q0, q1 in ((0, a0), (a1, u)):
                    s.pierced(f, q0, q1, z, t, (q0 + q1) / 2, .5, z + 1.1, z + 2.0, .5, D, .2, .1)
            for j in (0, 1):
                s.block(f, -.02 if j == 0 else f.l - .45, .45 if j == 0 else f.l + .02, z, t, 0, .18)
        else:
            s.storey(P, z, h, 2.7 if i % 2 else 2.2, .72, .95, D, .5, .3, .75 if last else .5, paired=i % 2 == 1, gold=last)
    if floors > 1:                                                   # balcony on corbels over the door
        f = F(P[2], P[3])
        u = f.l * .5
        s.block(f, u - 2.0, u + 2.0, fh - .05, fh + .2, 0, 1.35, L, .06)
        for q in (-1.6, 0, 1.6):
            s.block(f, u + q - .16, u + q + .16, fh - .75, fh - .05, 0, .8, L, .05)
        s.balustrade([f(u - 1.95, 0, 1.3)[:2], f(u + 1.95, 0, 1.3)[:2]], fh + .2, .95, 0, (0,))
    T = grow(P, .2)
    if roof == "flat":
        s.balustrade(T, H, 1.0, .12)
        for q in T:
            s.pinnacle((q[0] * .97, q[1] * .97, H), .62)
        c = (-w * .45, -d * .35, H)
        s.lantern(c, 1.35, 1.9, 1.0, tip=.55)
    elif roof == "hip":
        s.balustrade(T, H, .8, .1)
        R = rect(w - .9, d - .9)
        k = min(w, d) - .9
        s.mould(R, H, [(0, 0), (0, .4)], cap=False)
        s.mould(R, H + .4, [(.12, 0), (-k * .5, k * .72), (-k * .97, k * 1.25)], B)
        for q in T:
            s.pinnacle((q[0] * .97, q[1] * .97, H), .6)
        for q in (-1, 1):
            s.turn((q * max(w - k - .9, .3), 0, H + .4 + k * 1.25), [(0, .2), (.3, .2), (.4, .07), (1.4, .01)], 6, G)
    else:
        for q in T:
            s.pinnacle((q[0] * .97, q[1] * .97, H), .8)
        s.balustrade(T, H, .9, .05)
        s.lantern((0, 0, H), min(w, d) * .66, 2.4, 1.05, tip=.8)
    s.ivy(P, H - .2, 4, .55); s.ivy(P, fh, 3, .5)
    s.save("ae_city_" + name)


def tower(name="tower", hw=3.7, stages=(7.5, 6.5, 6.0), belfry=5.2, lan=2.3, fine=True, skirt=1.5, seed=5, but=True):
    """Square stair-tower: stepped buttresses at the corners, an open belfry, a domed lantern."""
    s = Mesh(seed, fine, 3.4 if fine else 9)
    P = rect(hw, hw)
    s.mould(P, -skirt, [(.55, 0), (.55, skirt + .5), (.2, skirt + .9)], cap=False)
    if skirt > 5:
        for i in range(4):
            f = F(grow(P, .55)[i], grow(P, .55)[(i + 1) % 4])
            for u in (.2, .5, .8):
                s.block(f, f.l * u - .5, f.l * u + .5, -skirt, -1.0, 0, .9, L, .06)
    z = .5
    for i, h in enumerate(stages):
        s.storey(P, z, h, hw if i else 99, .55 + .1 * i, 1.6 if i else 2.2, D, .6, .42, .7, paired=i == 1, gold=i == len(stages) - 1)
        z += h
    if but:
        for i in range(4):
            f = F(P[i], P[(i + 1) % 4])
            for u in (.35, f.l - .35):
                s.buttress(f, u, 0, z - .8, .7, .75, 0)
    b = grow(P, .25)
    s.storey(b, z, belfry, hw * .98, hw * .34, 1.0, "ae_dark", 1.3, .4, .9, gold=True)
    z += belfry
    s.balustrade(grow(b, .35), z, 1.0, .06)
    for q in grow(b, .3):
        s.pinnacle((q[0], q[1], z), 1.05)
    s.lantern((0, 0, z), lan, 3.0, 1.15, tip=1.0)
    s.ivy(P, stages[0], 3, .8); s.ivy(b, z - belfry, 3, .7)
    s.save("ae_city_" + name)
    print("CITY", name, "top", z)


def turret():
    s = Mesh(4)
    P = rect(.92, .92)
    s.mould(P, 0, [(.33, 0), (.33, .45), (.2, .5), (.2, .8), (0, .95)], cap=False)
    s.storey(P, .9, 3.5, 99, .42, .7, D, .35, .22, .42, gold=True)
    for q in grow(P, .12):
        s.pinnacle((q[0], q[1], 4.4), .34)
    s.lantern((0, 0, 4.4), .74, 1.1, 1.15, tip=.5)
    s.save("ae_city_turret")


def rotunda():
    s = Mesh(6)
    P, Q = ngon(12, 9.0), ngon(16, 7.2)
    for i in range(3):
        s.mould(ngon(12, 10.7 - .4 * i), -1.5, [(0, 0), (0, 1.75 + .25 * i)])
    s.storey(P, .75, 8.7, 99, 1.25, 0.0, "ae_dark", .8, .5, 1.1, gold=True)
    for q in grow(P, .55):
        s.column((q[0], q[1], .75), 7.5, .42, 12)
    s.balustrade(grow(P, .7), 9.45, 1.0, .05)
    for q in grow(P, .7):
        s.pinnacle((q[0], q[1], 9.45), .85)
    s.storey(Q, 9.4, 5.0, 99, .7, 1.0, D, .6, .4, .8, gold=True)
    s.dome((0, 0, 14.4), 7.35, .84, 40, 16)
    s.lantern((0, 0, 20.3), 1.4, 2.0, 1.1, tip=.8)
    s.ivy(P, 9.2, 6, .9)
    s.save("ae_city_rotunda")


def bay(kind):
    """The 6 x 9 m wall bay, faced both sides; openings as in the first kit so nothing that fits it moves."""
    s = Mesh(8)
    H, T = 9.0, .42
    A, sp = {"arch": (2.02, 4.6), "window": (1.55, 4.9), "blind": (1.7, 4.8), "door": (1.35, 3.3)}[kind]
    sill = 1.5 if kind in ("window", "blind") else 0
    for f in (F((-3, -T), (3, -T)), F((3, T), (-3, T))):
        if kind == "blind":
            s.pierced(f, 0, 6, 0, H, 3, A, sill, sp, .3, L, .3, .16, rise=A)
            for r in (1.38,):
                for i in range(20):
                    t, q = TAU * i / 20, TAU * (i + 1) / 20
                    s.quad(L, [f(3 + math.cos(t) * r, 4.3 + math.sin(t) * r, -.16), f(3 + math.cos(q) * r, 4.3 + math.sin(q) * r, -.16), f(3 + math.cos(q) * (r - .16), 4.3 + math.sin(q) * (r - .16), -.16), f(3 + math.cos(t) * (r - .16), 4.3 + math.sin(t) * (r - .16), -.16)], f.n, (.5,) * 4, False)
            for i in range(8):                                        # eight-rayed star, cut in planes
                t = TAU * i / 8
                R = 1.2 if i % 2 == 0 else .75
                tip, c = f(3 + math.cos(t) * R, 4.3 + math.sin(t) * R, -.28), f(3, 4.3, -.05)
                for g in (-1, 1):
                    k = f(3 + math.cos(t + g * TAU / 16) * .3, 4.3 + math.sin(t + g * TAU / 16) * .3, -.28)
                    s.quad(G, [c, k, (k + tip) / 2, tip], f.n, div=False)
        else:
            s.pierced(f, 0, 6, 0, H, 3, A, sill, sp, T, None, .3, .16, rise=A)
        if kind == "window":
            s.block(f, 3 - A - .4, 3 + A + .4, 1.24, 1.5, 0, .32, L, .05)
            for u in (3 - A - .2, 3 + A + .2):
                s.block(f, u - .14, u + .14, .85, 1.24, 0, .22, L, .04)
        for u0, u1 in ((0, .42), (5.58, 6)):
            s.block(f, u0, u1, .7, 7.1, 0, .24, L, .04)
            s.block(f, u0 + .1, u1 - .1, 1.1, 6.7, .24, .3, L, .03)
            s.block(f, max(u0 - .1, 0), min(u1 + .1, 6), 0, .72, 0, .38, L, .05)
            s.block(f, max(u0 - .1, 0), min(u1 + .1, 6), 7.05, 7.3, 0, .32, L, .04)
            s.block(f, max(u0 - .16, 0), min(u1 + .16, 6), 7.3, 7.62, 0, .42, L, .05)
        if kind not in ("arch", "door"):
            s.block(f, .42, 5.58, 0, .42, 0, .2, L, .06)
        s.block(f, 0, 6, 7.62, 7.95, 0, .16, L, .03)
        s.block(f, 0, 6, 8.0, 8.06, .1, .2, G, 0)
        for i in range(12):
            s.block(f, .25 + .5 * i - .13, .25 + .5 * i + .13, 8.08, 8.38, 0, .34, L, .02)
        s.block(f, 0, 6, 8.38, 8.72, 0, .44, L, .05)
        s.block(f, 0, 6, 8.72, 9.0, 0, .47, L, .06)
    if kind == "window":
        for i in range(12):
            P = s.arc(0, A, sill, sp, A, 12)
            a, b = P[i + 1], P[i + 2]
            for n in (-1, 1):
                s.quad(D, [A3(a[0], .05 * n, sill), A3(b[0], .05 * n, sill), A3(b[0], .05 * n, b[1]), A3(a[0], .05 * n, a[1])], A3(0, n, 0), div=False)
    s.save("ae_city_bay_" + kind, 18, 3.0)


# ------------------------------------------------------------------ the great works
def gate():
    """The Ascendant Gate as a citadel front: the same 12 m passage, with tiers of arcades and towers piled above it."""
    s = Mesh(11, True, 4.2)
    T = 2.6
    P = rect(15.2, 3.4)
    for f in (F((-15.2, -T), (15.2, -T)), F((15.2, T), (-15.2, T))):
        s.pierced(f, 6.7, 23.7, -1.5, 19.6, 15.2, 6.0, -1.5, 9.4, T, None, .7, .5, rise=6.4, n=18)
        for i, (a, pr) in enumerate(((7.0, .3), (7.9, .55))):          # outer orders
            O, I = s.arc(15.2, a + .5, -1.5, 9.4, a + .9, 18), s.arc(15.2, a, -1.5, 9.4, a + .4, 18)
            for q in range(len(O) - 1):
                s.quad(L, [f(*I[q], pr), f(*I[q + 1], pr), f(*O[q + 1], pr), f(*O[q], pr)], f.n, (.4,) * 4, False)
                c = f((O[q][0] + O[q + 1][0]) / 2, (O[q][1] + O[q + 1][1]) / 2) - f(15.2, 9.4)
                s.quad(L, [f(*O[q], 0), f(*O[q + 1], 0), f(*O[q + 1], pr), f(*O[q], pr)], c, div=False)
                s.quad(L, [f(*I[q], 0), f(*I[q + 1], 0), f(*I[q + 1], pr), f(*I[q], pr)], -c, div=False)
        for u in (8.0, 22.4):
            s.column(f(u, -.2, .9), 9.4, .42, 12)
        for q in range(3):                                            # star shields between the towers
            s.block(f, 11.0 + q * 3.4, 12.6 + q * 3.4, 16.9, 18.4, 0, .25, L, .06)
            s.block(f, 11.45 + q * 3.4, 12.15 + q * 3.4, 17.3, 18.0, .25, .34, G, .05)
    towers = [rect(4.0, 3.5, (c, 0)) for c in (-11.3, 11.3)]
    for W in towers:
        s.mould(W, -1.6, [(.35, 0), (.35, 2.4), (.05, 2.8)], cap=False)
        s.storey(W, 1.0, 9.2, 4.0, 1.0, 2.4, "ae_dark", 1.2, .5, .8)
        s.storey(W, 10.2, 9.4, 2.7, .75, 1.4, D, .6, .4, 1.0, paired=True, gold=True)
        for i in range(4):
            f = F(W[i], W[(i + 1) % 4])
            for u in (.4, f.l - .4):
                s.buttress(f, u, -.5, 19, .9, .55 if i % 2 == 0 else .4, 0)
        s.storey(grow(W, -.3), 19.6, 7.2, 3.4, .95, 1.2, D, .7, .4, .9, gold=True)
        s.balustrade(grow(W, .15), 26.8, 1.1, .08)
        for q in grow(W, .05):
            s.pinnacle((q[0], q[1], 26.8), 1.35)
        U_ = rect(2.5, 2.4, (sum(q[0] for q in W) / 4, 0))
        s.storey(U_, 26.8, 8.0, 2.5, .72, 1.4, D, .6, .36, .8, paired=True)
        s.storey(grow(U_, .15), 34.8, 5.4, 99, 1.1, .9, "ae_dark", 1.0, .4, .8, gold=True)
        for q in grow(U_, .3):
            s.pinnacle((q[0], q[1], 40.2), .95)
        s.balustrade(grow(U_, .45), 40.2, .9)
        s.lantern((U_[0][0] + 2.5, 0, 40.2), 1.8, 2.8, 1.2, tip=1.0)
    M = rect(7.4, 2.9)
    s.cornice(rect(7.4, T + .3), 20.0, 1.2, gold=True)
    s.storey(M, 20.0, 6.6, 2.5, .85, 1.0, "ae_dark", 1.4, .42, .9)
    s.balustrade(grow(M, .3), 26.6, 1.0, .05)
    s.storey(rect(5.6, 2.3), 26.6, 6.0, 2.24, .7, 1.0, D, .6, .36, .8, paired=True, gold=True)
    for q in rect(5.7, 2.4):
        s.pinnacle((q[0], q[1], 32.6), 1.2)
    s.balustrade(rect(5.8, 2.5), 32.6, .9)
    s.storey(ngon(8, 2.6), 32.6, 4.6, 99, .62, 1.0, D, .5, .34, .7)
    s.dome((0, 0, 37.2), 2.75, 1.1, 28, 8, tip=1.3)
    for W in towers:
        s.ivy(W, 10, 4, 1.0); s.ivy(W, 19.4, 5, 1.1)
    s.ivy(M, 19.8, 4, 1.0)
    s.save("ae_city_gate")


def aqueduct():
    """One 14 m bay of two-tier arcade, channel floor at 0, piers to -30."""
    s = Mesh(12, True, 4.2)
    for f in (F((-7, -2.0), (7, -2.0)), F((7, 2.0), (-7, 2.0))):
        s.pierced(f, 0, 14, -13.4, -.1, 7, 5.2, -13.4, -7.6, 2.0, None, .55, .3, rise=5.3, n=16)
        s.pierced(f, 0, 14, -30, -13.4, 7, 4.8, -30, -20.4, 2.0, None, .5, .3, rise=5.0, n=14)
        for u0, u1, o in ((0, .75, 0), (13.25, 14, 0)):
            s.block(f, u0, u1, -30, -13.9, 0, .75, L, .07)
            s.block(f, u0, u1, -13.0, -1.0, 0, .55, L, .07)
            for z in (-20.4, -7.6):
                s.block(f, u0 - (.12 if u0 else 0), u1 + (.12 if u1 < 14 else 0), z - .2, z + .2, 0, .85, L, .05)
            for q in (.3, 1.0):
                pass
            s.block(f, u0, u1, -.6, 1.9, 0, .5, L, .07)
        s.block(f, 0, 14, -13.8, -13.2, 0, .5, L, .08)
        s.block(f, 0, 14, -.9, -.45, 0, .45, L, .08)
        for i in range(20):
            s.block(f, .7 * i + .2, .7 * i + .5, -1.25, -.9, 0, .4, L, .03)
        s.block(f, 0, 14, -.45, 1.15, -.62, .12, L, .06)
        s.block(f, 0, 14, 1.15, 1.42, -.72, .24, L, .07)
        s.block(f, .9, 13.1, .1, .85, .12, .18, L, .04)
        b = F(f(14, 0, -.62)[:2], f(0, 0, -.62)[:2])
        s.quad(L, [b(0, -.1), b(14, -.1), b(14, 1.15), b(0, 1.15)], b.n)
    s.quad(L, [A3(-7, -2, 0), A3(7, -2, 0), A3(7, 2, 0), A3(-7, 2, 0)], A3(0, 0, 1))
    P = rect(6.9, 2.0)
    for sgn in (0, 2):
        f = F(P[sgn], P[(sgn + 1) % 4])
        for q in range(3):
            u = s.rs.uniform(1, 12)
            for k in range(4):
                s.leaf.append((f(u + s.rs.uniform(-.5, .5), 1.0 - .8 * k, .35), .8 - .12 * k))
    s.save("ae_city_aq")


def bridge():
    """The 16 m walking span: deck at 0, parapets to 1.15, arch springing at -9.5."""
    s = Mesh(13, True, 4.2)
    for f in (F((-8, -2.95), (8, -2.95)), F((8, 2.95), (-8, 2.95))):
        s.pierced(f, 0, 16, -9.6, -.02, 8, 6.9, -9.6, -9.4, 2.95, None, .7, .22, rise=8.2, n=20)
        s.block(f, 0, 16, -.55, 0, -.2, .4, L, .07)
        for i in range(20):
            s.block(f, .8 * i + .22, .8 * i + .58, -.95, -.55, 0, .34, L, .03)
        for u0, u1 in ((0, .6), (15.4, 16)):
            s.block(f, u0, u1, -9.6, -.95, 0, .35, L, .06)
        P = [f(0, 0, .25)[:2], f(16, 0, .25)[:2]]
        s.balustrade(P, 0, 1.05, 0, (0,))
        for u in (.35, 8, 15.65):
            q = f(u, 0, .05)
            s.cube((q[0], q[1], .75), (.34, .34, .75), L, .06)
            s.turn((q[0], q[1], 1.5), [(0, .3), (.08, .3), (.16, .12), (.3, .24), (.5, .2), (.62, .02)], 8, G)
        for k in range(3):
            u = s.rs.uniform(1, 15)
            for e in range(3):
                s.leaf.append((f(u, -.3 - .8 * e, .4), .7 - .12 * e))
    s.quad(L, [A3(-8, -3.1, 0), A3(8, -3.1, 0), A3(8, 3.1, 0), A3(-8, 3.1, 0)], A3(0, 0, 1))
    s.save("ae_city_bridge")


def viaduct():
    """A 26 m bay of the great viaducts: one tall arch on a buttressed pier that runs 60 m down into the cloud."""
    s = Mesh(14, True, 7)
    for f in (F((-13, -3.4), (13, -3.4)), F((13, 3.4), (-13, 3.4))):
        s.pierced(f, 0, 26, -60, -.2, 13, 9.4, -60, -14, 3.4, None, .9, .4, rise=10.4, n=20)
        for u0, u1 in ((0, 1.9), (24.1, 26)):
            s.block(f, u0, u1, -60, -26, 0, 1.6, L, .12)
            s.block(f, u0, u1, -26, -3.2, 0, 1.0, L, .12)
            s.block(f, max(u0 - .3, 0), min(u1 + .3, 26), -14.4, -13.6, 0, 1.4, L, .1)
            s.block(f, max(u0 - .3, 0), min(u1 + .3, 26), -26.4, -25.6, 0, 1.9, L, .1)
        s.block(f, 0, 26, -.9, 0, -.2, 1.0, L, .1)
        for i in range(26):
            s.block(f, i + .3, i + .8, -1.7, -.9, 0, .8, L, .05)
        s.block(f, 0, 26, -3.4, -2.9, 0, .35, L, .08)
        s.balustrade([f(0, 0, .8)[:2], f(26, 0, .8)[:2]], 0, 1.3, .1, (0,))
        for u in (.6, 25.4):
            q = f(u, 0, .4)
            s.pinnacle((q[0], q[1], 0), 1.3)
        for k in range(5):
            u = s.rs.uniform(1, 25)
            for e in range(4):
                s.leaf.append((f(u, -.3 - 1.1 * e, .9), 1.3 - .2 * e))
    s.quad(L, [A3(-13, -3.4, 0), A3(13, -3.4, 0), A3(13, 3.4, 0), A3(-13, 3.4, 0)], A3(0, 0, 1))
    s.save("ae_city_viaduct", 12, 9)


def pavilion():
    """Gate-tower astride a viaduct: arch below, open belfry and dome above."""
    s = Mesh(15, True, 5)
    P = rect(4.6, 4.6)
    s.mould(P, -40, [(1.0, 0), (.7, 38), (.3, 39.2), (.3, 40)], cap=False)
    s.storey(P, 0, 13, 99, 2.4, 0, None, 1.3, .7, 1.1, gold=True)
    for i in range(4):
        f = F(P[i], P[(i + 1) % 4])
        for u in (.5, f.l - .5):
            s.buttress(f, u, 0, 12, 1.0, .9, 0)
    s.balustrade(grow(P, .5), 13, 1.1)
    for q in grow(P, .4):
        s.pinnacle((q[0], q[1], 13), 1.5)
    s.storey(rect(3.0, 3.0), 13, 7.5, 99, 1.4, 1.0, "ae_dark", 1.0, .5, .9, gold=True)
    for q in rect(3.1, 3.1):
        s.pinnacle((q[0], q[1], 20.5), 1.0)
    s.lantern((0, 0, 20.5), 2.2, 2.8, 1.15, tip=1.1)
    s.ivy(P, 12.6, 6, 1.0)
    s.save("ae_city_pavilion", 12, 7)


# ------------------------------------------------------------------ the citadel seen across the clouds
def keep():
    """Great domed hall between four towers, on a battered base that runs 34 m down."""
    s = Mesh(21, False, 9)
    base = rect(17, 13)
    s.mould(base, -15, [(1.6, 0), (1.0, 14), (.4, 15.2)], cap=False)
    for i in range(4):
        f = F(grow(base, 1.2)[i], grow(base, 1.2)[(i + 1) % 4])
        n = int(f.l / 6)
        for j in range(n + 1):
            u = 1 + (f.l - 2) * j / n
            s.block(f, u - .9, u + .9, -15, -1, -1, 1.2, L)
    s.storey(base, 0, 11, 4.2, 1.1, 2.4, D, .8, .7, 1.1)
    s.storey(rect(16.4, 12.4), 11, 9, 3.4, .9, 1.6, D, .7, .6, 1.1)
    s.balustrade(rect(16.8, 12.8), 20, 1.2)
    for i in range(4):
        f = F(base[i], base[(i + 1) % 4])
        n = int(f.l / 6)
        for j in range(n + 1):
            s.buttress(f, 1 + (f.l - 2) * j / n, 0, 19.5, 1.1, 1.5, 1.7)
    s.storey(rect(12, 9), 20, 7.5, 3.4, .9, 1.5, D, .7, .6, 1.0)
    for q in rect(12, 9):
        s.pinnacle((q[0], q[1], 27.5), 2.0)
    s.storey(ngon(12, 7.8), 27.5, 8, 99, 1.1, 1.6, D, .8, .6, 1.0)
    for q in ngon(12, 8.3):
        s.pinnacle((q[0], q[1], 35.5), 1.2)
    s.dome((0, 0, 35.5), 7.9, 1.0, 24, 12, tip=1)
    s.lantern((0, 0, 43.6), 1.7, 3, 1.1, tip=1.5)
    for q, h in zip(rect(15.4, 11.4), (17, 23, 14, 20)):
        T = rect(2.7, 2.7, q)
        s.storey(T, 20, h - 6, 2.7, .6, 2.0, D, .6, .5, .9)
        s.storey(grow(T, .3), 14 + h, 6, 99, 1.2, 1, "ae_dark", 1, .5, .9)
        for w in grow(T, .4):
            s.pinnacle((w[0], w[1], 20 + h), 1.2)
        s.lantern((q[0], q[1], 20 + h), 1.9, 2.8, 1.25, tip=1.2)
    s.ivy(base, 10.6, 9, 1.8); s.ivy(base, 0, 9, 2.4)
    s.save("ae_city_keep", 12, 9)


def ward(name, hx, hy, tiers, seed, turrets):
    """A stepped quarter of the citadel: halls on halls, turrets at its corners."""
    s = Mesh(seed, False, 9)
    P = rect(hx, hy)
    s.mould(P, -30, [(1.8, 0), (.8, 29), (.3, 30)], cap=False)
    for i in range(4):
        f = F(grow(P, 1.0)[i], grow(P, 1.0)[(i + 1) % 4])
        n = max(2, int(f.l / 5.5))
        for j in range(n + 1):
            u = .9 + (f.l - 1.8) * j / n
            s.block(f, u - .8, u + .8, -30, -1, -1, 1.0, L)
    z, c = 0.0, [0.0, 0.0]
    for i, h in enumerate(tiers):
        Q = rect(hx * (1 - .24 * i), hy * (1 - .2 * i), c)
        s.storey(Q, z, h, 3.8 - .4 * i, .95, 1.8, D, .7, .55, 1.0)
        for k in range(4):
            f = F(Q[k], Q[(k + 1) % 4])
            n = max(1, int(f.l / 7.5))
            for j in range(n + 1):
                s.buttress(f, .7 + (f.l - 1.4) * j / n, z, z + h - .5, .9, 1.0, 1.35)
        z += h
        s.balustrade(grow(Q, .3), z, 1.1)
        c = [c[0] + s.rs.uniform(-.1, .1) * hx, c[1] + s.rs.uniform(-.1, .1) * hy]
    s.lantern((c[0], c[1], z), min(hx, hy) * .42, 4.2, 1.1, tip=1.6)
    for (tx, ty, r, h) in turrets:
        T = rect(r, r, (tx * hx, ty * hy))
        s.mould(T, -12, [(.8, 0), (.3, 11), (.1, 12)], cap=False)
        a = h * .4
        s.storey(T, 0, a, 99, .6, 2.4, D, .5, .45, .8)
        s.storey(T, a, h - a - 5.5, r, .5, 2.0, D, .5, .45, .8)
        s.storey(grow(T, .3), h - 5.5, 5.5, 99, r * .42, .9, "ae_dark", .9, .45, .9)
        for w in grow(T, .4):
            s.pinnacle((w[0], w[1], h), 1.15)
        s.lantern((tx * hx, ty * hy, h), r * .72, 2.6, 1.3, tip=1.2)
    s.ivy(P, tiers[0], 8, 1.7); s.ivy(P, 0, 8, 2.2)
    s.save("ae_city_" + name, 12, 8)


class Polar:
    """Frame bent round an arch in the XZ plane: u runs in radians, z in metres of radius."""
    def __init__(s, t, y, side):
        s.y, s.n = y, A3(0, side, 0)
        s.u, s.up = A3(-math.sin(t), 0, math.cos(t)), A3(math.cos(t), 0, math.sin(t))

    def __call__(s, u, z, d=0.0):
        return A3(math.cos(u) * z, s.y + s.n[1] * d, math.sin(u) * z)


def sky_arch(name, a0, a1, seed):
    """One of the broken arches above Orison: voussoirs of 34 m radius with sunk coffers, sheared at one end."""
    s = Mesh(seed, True, 9)
    st = 4.0
    n = int((a1 - a0) / st)
    for i in range(n):
        a, b = math.radians(a0 + i * st), math.radians(a0 + (i + 1) * st)
        t = (a + b) / 2
        e = min(i, n - 1 - i)
        r0, r1 = 32.2 + (s.rs.uniform(.3, 1.4) if e == 0 else 0), 35.6 - (s.rs.uniform(.4, 1.8) if e < 2 and s.rs.random() < .7 else 0)
        for side in (-1, 1):
            f = Polar(t, 0, side)
            q = .05 / 34
            s.quad(L, [f(a, r0, 1.35), f(b, r0, 1.35), f(b, r1, 1.35), f(a, r1, 1.35)], f.n)
            for u0, u1, z0, z1, d in ((a + q, a + .012, r0 + .5, r1 - .5, 1.7), (b - .012, b - q, r0 + .5, r1 - .5, 1.7), (a, b, r0, r0 + .55, 1.95), (a, b, r1 - .55, r1, 1.95)):
                k = Mesh.block
                w = s.fine; s.fine = False
                k(s, f, u0, u1, z0, z1, 1.3, d)
                s.fine = w
            s.quad(L, [f(a, r1 - .62, 1.96), f(b, r1 - .62, 1.96), f(b, r1 - .5, 2.02), f(a, r1 - .5, 2.02)], f.n, (.6,) * 4)
            s.quad(G, [f(a + .02, r1 - .85, 1.4), f(b - .02, r1 - .85, 1.4), f(b - .02, r1 - .75, 1.4), f(a + .02, r1 - .75, 1.4)], f.n)
        g = Polar(t, 0, 1)
        for r, sg in ((r0, -1), (r1, 1)):
            s.quad(L, [g(a, r, -1.95), g(b, r, -1.95), g(b, r, 1.95), g(a, r, 1.95)], g.up * sg)
        for u, sg in ((a, -1), (b, 1)):
            if e == 0 or e == 1:
                s.quad(L, [g(u, r0, -1.9), g(u, r1, -1.9), g(u, r1, 1.9), g(u, r0, 1.9)], g.u * sg)
        if i % 5 == 2 and s.rs.random() < .8 and math.sin(t) > .3:
            for q in range(4):
                s.leaf.append((g(t, r1 - .3 - q * .9, 1.9 * s.rs.choice((-1, 1))), 1.3))
    s.save("ae_city_" + name, 12, 6)


def stairs(name, run, rise, W=6.6):
    """Monumental flight toward +Y: long nosed treads in uneven lengths, panelled kerb walls under a coping."""
    s = Mesh(17, True, 6)
    n = int(round(rise / .25))
    t, h = run / n, rise / n
    f = F((W, 0), (-W, 0))                                    # faces -Y down the flight once turned
    f = F((-W, 0), (W, 0))
    for i in range(n):
        u = 0.0
        while u < 2 * W - .01:
            l = min(s.rs.uniform(1.5, 3.2), 2 * W - u)
            if 2 * W - u - l < .8:
                l = 2 * W - u
            sag = s.rs.uniform(0, .025)
            y0 = i * t + s.rs.uniform(-.015, .015)
            z1 = (i + 1) * h - sag
            s.block(f, u + .008, u + l - .008, z1 - .11, z1, -(y0 + t + .12), -y0 + .05, L, .025)      # tread with nosing
            s.block(f, u, u + l, i * h - .12, z1 - .11, -(y0 + .4), -y0, L, 0)
            u += l
    for sg in (-1, 1):
        x0, x1 = sorted((sg * (W - .02), sg * (W + .74)))
        for o, i_, lo, hi, c in ((0, 0, -2.2, .85, 0), (.1, .1, .83, 1.06, .04)):
            a, b = x0 - o, x1 + i_
            y0, y1 = -.32 - o, run + .27
            sl = rise / run
            q = lambda x, y, z: A3(x, y, max(min(y, run), 0) * sl + z)
            for ya, yb in ((y0, 0), (0, run), (run, y1)):
                s.quad(L, [q(a, ya, hi), q(b, ya, hi), q(b, yb, hi), q(a, yb, hi)], A3(0, 0, 1), (.3,) * 4)
                for x, nx in ((a, -1), (b, 1)):
                    s.quad(L, [q(x, ya, lo), q(x, yb, lo), q(x, yb, hi), q(x, ya, hi)], A3(nx, 0, 0), (.05, .05, .35, .35))
            for y, ny in ((y0, -1), (y1, 1)):
                s.quad(L, [q(a, y, lo), q(b, y, lo), q(b, y, hi), q(a, y, hi)], A3(0, ny, 0))
    s.save("ae_city_" + name, 12, 1.2)


def column():
    s = Mesh(18)
    s.cube((0, 0, .2), (.85, .85, .22), L, .04)
    n = 24
    s.turn((0, 0, .4), [(0, .78), (.12, .8), (.2, .7), (.3, .64), (.42, .72), (.5, .62), (.6, .56)], 24)
    prof = [(1.0, .56), (2.6, .555), (4.6, .52), (6.6, .465)]
    for (z0, r0), (z1, r1) in zip(prof, prof[1:]):
        for i in range(n):
            a, b, m = TAU * i / n, TAU * (i + 1) / n, TAU * (i + .5) / n
            P = lambda t, r, z: A3(math.cos(t) * r, math.sin(t) * r, z)
            s.quad(L, [P(a, r0, z0), P(m, r0 * .9, z0), P(m, r1 * .9, z1), P(a, r1, z1)], P(m, 1, 0), (.5, 0, 0, .5), False)
            s.quad(L, [P(m, r0 * .9, z0), P(b, r0, z0), P(b, r1, z1), P(m, r1 * .9, z1)], P(m, 1, 0), (0, .5, .5, 0), False)
    s.turn((0, 0, 0), [(6.6, .5), (6.72, .54), (6.8, .47), (7.1, .5), (7.5, .74), (7.56, .74)], 16)
    for i in range(8):
        t = TAU * (i + .5) / 8
        f = F((math.cos(t) * .5 + math.sin(t) * .16, math.sin(t) * .5 - math.cos(t) * .16), (math.cos(t) * .5 - math.sin(t) * .16, math.sin(t) * .5 + math.cos(t) * .16))
        s.block(f, 0, .32, 6.85, 7.35, -.05, .12, L, .04)
        s.block(f, .03, .29, 7.25, 7.5, 0, .3, L, .04)
    s.cube((0, 0, 7.68), (.86, .86, .13), L, .04); s.cube((0, 0, 7.91), (.78, .78, .11), L, .03)
    s.turn((0, 0, 0), [(.98, .57), (.98, .61), (1.06, .61), (1.06, .57)], 24, G)
    s.save("ae_city_column", 18, 1.2)


def pier():
    s = Mesh(19, True, 5)
    P = rect(2.35, 3.0)
    for i in range(4):
        f = F(P[i], P[(i + 1) % 4])
        s.pierced(f, 0, f.l, 0, 12, f.l / 2, f.l * .22, 2, 7.6, .55, L, .25, .12)
        for u0, u1 in ((-.02, .8), (f.l - .8, f.l + .02)):
            for q in range(10):
                w = .0 if q % 2 else .22
                a, b = (u0, u1 + w) if u0 < 0 else (u0 - w, u1)
                s.block(f, a, b, q * 1.2, q * 1.2 + 1.18, 0, .3, L, .07)
        s.block(f, -.2, f.l + .2, 0, .5, 0, .42, L, .07)
        s.block(f, -.2, f.l + .2, 11.4, 12, 0, .42, L, .07)
    s.save("ae_city_pier", 12, 3)


def plinth():
    s = Mesh(20)
    P = rect(2.5, 2.5)
    s.mould(P, -1.5, [(.62, 0), (.62, 1.95), (.54, 2.05), (.38, 2.1), (.38, 2.3), (.3, 2.42), (.12, 2.55), (0, 2.6)], cap=False)
    for i in range(4):
        f = F(P[i], P[(i + 1) % 4])
        s.block(f, 0, 5, 1.1, 4.2, -.3, 0, L, 0)
        for a in ((0, .75, 1.1, 4.2), (4.25, 5, 1.1, 4.2), (.75, 4.25, 1.1, 1.5), (.75, 4.25, 3.8, 4.2)):
            s.block(f, *a, 0, .16, L, .05)
        for k in range(8):
            t = TAU * k / 8
            R = .95 if k % 2 == 0 else .6
            for g in (-1, 1):
                c, tip, m = f(2.5, 2.65, .16), f(2.5 + math.cos(t) * R, 2.65 + math.sin(t) * R, .02), f(2.5 + math.cos(t + g * TAU / 16) * .26, 2.65 + math.sin(t + g * TAU / 16) * .26, .02)
                s.quad(G, [c, m, (m + tip) / 2, tip], f.n, div=False)
    s.cornice(P, 5.0, .85, True)
    s.save("ae_city_plinth", 18, 2)


def fountain():
    s = Mesh(24)
    for r, z0, z1, w in ((3.55, -.3, .3, 0),):
        s.mould(ngon(8, 3.62), -.3, [(.1, 0), (.1, .42), (0, .5), (0, .98), (.12, 1.04), (.12, 1.22), (-.62, 1.22), (-.62, 1.1), (-.55, 1.05), (-.55, .4), (-3.0, .36)], g=.5, cap=True)
    for q in ngon(8, 3.62):
        t = math.atan2(q[1], q[0])
        f = F((q[0] + math.sin(t) * .28, q[1] - math.cos(t) * .28), (q[0] - math.sin(t) * .28, q[1] + math.cos(t) * .28))
        s.block(f, 0, .56, -.3, 1.05, -.4, .16, L, .05)
        s.block(f, -.06, .62, .85, 1.0, -.4, .24, L, .04)
    s.turn((0, 0, 0), [(0, 1.0), (.3, 1.0), (.34, .85), (.6, .8), (.75, .5), (.9, .38), (1.5, .32), (1.62, .5), (1.72, .5), (1.8, .36), (1.95, .6), (2.2, 1.7), (2.32, 1.82), (2.4, 1.8), (2.4, 1.66), (2.2, .5), (2.3, .3), (2.9, .22), (3.0, .34), (3.1, .24), (3.2, .45), (3.42, 1.0), (3.5, 1.02), (3.5, .92), (3.34, .3), (3.6, .16), (3.7, .2)], 24)
    clear()
    s.mould(ngon(8, .42), 0, [(0, 0), (.1, .3), (0, .6)], G, False) if False else None
    for ax in range(3):                                       # a small armillary at the head
        for i in range(24):
            for r0, r1 in ((.36, .46),):
                a, b = TAU * i / 24, TAU * (i + 1) / 24
                def P(t, r, o):
                    v = [math.cos(t) * r, math.sin(t) * r, o]
                    v = v[ax:] + v[:ax]
                    return A3(v[0], v[1], v[2] + 4.1)
                for o in (-.03, .03):
                    s.quad(G, [P(a, r0, o), P(b, r0, o), P(b, r1, o), P(a, r1, o)], P(0, 0, o * 99) - P(0, 0, 0), div=False)
                s.quad(G, [P(a, r1, -.03), P(b, r1, -.03), P(b, r1, .03), P(a, r1, .03)], P(a, 1, 0) - P(0, 0, 0), div=False)
                s.quad(G, [P(a, r0, -.03), P(b, r0, -.03), P(b, r0, .03), P(a, r0, .03)], P(0, 0, 0) - P(a, 1, 0), div=False)
    s.save("ae_city_fountain", 16, 2)


def facade():
    """The Astral Sanctum's front: eight giant columns, a coffered porch and a pediment of orbits."""
    s = Mesh(26, True, 4)
    f = F((17, .4), (-17, .4))
    s.pierced(f, 11.8, 22.2, -1.2, 24, 17, 3.5, -1.2, 7.4, 3.2, None, .6, .5, rise=3.7, n=18)
    for i, (a, pr) in enumerate(((4.3, .9), (5.0, 1.3))):
        O, I = s.arc(17, a + .55, -1.2, 7.4, a + .8, 18), s.arc(17, a, -1.2, 7.4, a + .25, 18)
        for q in range(len(O) - 1):
            s.quad(L, [f(*I[q], pr), f(*I[q + 1], pr), f(*O[q + 1], pr), f(*O[q], pr)], f.n, (.4,) * 4, False)
            c = f((O[q][0] + O[q + 1][0]) / 2, (O[q][1] + O[q + 1][1]) / 2) - f(17, 7.4)
            s.quad(L, [f(*O[q], 0), f(*O[q + 1], 0), f(*O[q + 1], pr), f(*O[q], pr)], c, div=False)
            s.quad(L, [f(*I[q], 0), f(*I[q + 1], 0), f(*I[q + 1], pr), f(*I[q], pr)], -c, div=False)
    for u0 in (0, 3.93, 7.87, 22.2, 26.13, 30.07):
        s.pierced(f, u0, u0 + 3.93, -1.2, 12, u0 + 1.96, 1.0, 1.6, 7.0, 1.2, "ae_dark", .25, .16)
        s.pierced(f, u0, u0 + 3.93, 12, 24, u0 + 1.96, .8, 13, 14.6, .6, D, .2, .12)
    s.block(f, 0, 34, -.4, .6, 0, 4.0, L, .1)
    s.block(f, -.4, 34.4, -1.2, .1, 0, 4.5, L, .1)
    for c in (6.8, 10.2, 13.6, 16.4):
        for g in (-1, 1):
            q = f(17 + g * c, .6, 2.6)
            s.cube((q[0], q[1], .85), (1.12, 1.12, .28), L, .06)
            s.turn((q[0], q[1], 1.1), [(0, 1.05), (.2, 1.05), (.35, .85), (.5, .92), (.65, .8), (7, .78), (12.9, .66), (13.0, .76), (13.15, .66), (13.5, .72), (14.2, 1.1), (14.3, 1.1)], 20)
            s.cube((q[0], q[1], 15.55), (1.2, 1.2, .2), L, .05)
    P = [f(34.3, 0, 3.7)[:2], f(-.3, 0, 3.7)[:2]]
    e = F(P[1], P[0]) if F(P[1], P[0]).n[1] > 0 else F(P[0], P[1])
    s.block(e, 0, e.l, 15.75, 17.2, -4.2, 0, L, .08)
    s.block(e, 0, e.l, 16.5, 16.66, 0, .06, G, 0)
    for i in range(44):
        s.block(e, .2 + i * .785, .55 + i * .785, 17.2, 17.7, -.2, .45, L, .04)
    s.block(e, -.6, e.l + .6, 17.7, 18.6, -4.2, .8, L, .1)
    m = e.l / 2
    for g in (-1, 1):                                          # pediment
        a, b, c = e(m, 18.6, -.3), e(m + g * (m + .2), 18.6, -.3), e(m, 25.4, -.3)
        s.quad(L, [a, (a + b) / 2, (b + c) / 2, c], e.n, div=False)
        s.quad(L, [(a + b) / 2, b, b, (b + c) / 2], e.n, div=False)
        for d0, d1, o0, o1 in ((-4, .9, 0, .55), (-4, 1.15, .55, .95)):
            p0, p1 = (m + g * (m + .6), 18.6), (m, 25.9)
            q = [e(p0[0], p0[1] + o0, d1), e(p1[0], p1[1] + o0, d1), e(p1[0], p1[1] + o1, d1), e(p0[0], p0[1] + o1, d1)]
            r = [e(p0[0], p0[1] + o0, d0), e(p1[0], p1[1] + o0, d0), e(p1[0], p1[1] + o1, d0), e(p0[0], p0[1] + o1, d0)]
            s.quad(L, q, e.n, (.4,) * 4)
            s.quad(L, [q[3], q[2], r[2], r[3]], A3(0, 0, 1)); s.quad(L, [q[0], q[1], r[1], r[0]], A3(0, 0, -1)); s.quad(L, [q[0], q[3], r[3], r[0]], e.u * g)
    for R, w in ((1.7, .14), (2.5, .1)):
        for i in range(40):
            a, b = TAU * i / 40, TAU * (i + 1) / 40
            s.quad(G, [e(m + math.cos(t) * r, 21.4 + math.sin(t) * r, -.1) for t, r in ((a, R - w), (b, R - w), (b, R + w), (a, R + w))], e.n, div=False)
    for i in range(14):
        a = TAU * i / 14
        R = 1.45 if i % 2 == 0 else .8
        s.quad(G, [e(m, 21.4, .1), e(m + math.cos(a - .2) * .4, 21.4 + math.sin(a - .2) * .4, -.1), e(m + math.cos(a) * R, 21.4 + math.sin(a) * R, -.1), e(m + math.cos(a + .2) * .4, 21.4 + math.sin(a + .2) * .4, -.1)], e.n, div=False)
    for u in (0, m, e.l):
        s.pinnacle(e(u, 19.4 if u != m else 26.8, -.6), 1.5)
    for _ in range(7):
        u = s.rs.uniform(1, 33)
        for q in range(4):
            s.leaf.append((e(u, 18.3 - q * .7, .6), 1.0 - .15 * q))
    s.save("ae_city_facade", 14, 5)


def stoa():
    """Four bays of open colonnade, 12 m long, on the first kit's footprint; open toward +Y."""
    s = Mesh(27)
    s.cube((0, .1, .1), (6.55, 2.4, .2), L, .06)
    f = F((6.4, 2.0), (-6.4, 2.0))
    b = F((-6.4, -2.38), (6.4, -2.38))
    w = F((6.4, -1.7), (-6.4, -1.7))
    for j in range(4):
        u = 3.2 * j
        s.pierced(f, u, u + 3.2, 3.5, 5.35, u + 1.6, 1.25, 3.5, 3.55, .6, None, .18, .1, rise=1.2)
        s.pierced(F((-6.4, 1.4), (6.4, 1.4)), u, u + 3.2, 3.5, 5.35, u + 1.6, 1.25, 3.5, 3.55, .05, None, .18, .08, rise=1.2)
        s.pierced(b, u, u + 3.2, .2, 5.35, u + 1.6, .8, 1.2, 3.2, .3, L, .18, .1)
        s.pierced(w, u, u + 3.2, .2, 5.35, u + 1.6, .95, .9, 3.0, .25, D, .18, .1)
    for j in range(5):
        s.column((-6.05 + 3.025 * j, 1.7, .3), 3.25, .27, 14)
    for x in (-6.4, 6.4):
        for g in (-1, 1):
            e = F((x, g * 2.38), (x, g * 1.7)) if g * 1 < 0 else F((x, 1.7), (x, 1.4))
        e = F((-6.4, -1.7), (-6.4, -2.38)) if x < 0 else F((6.4, -2.38), (6.4, -1.7))
        s.quad(L, [e(0, .2), e(.68, .2), e(.68, 5.35), e(0, 5.35)], e.n)
        e = F((-6.4, 2.0), (-6.4, -2.38)) if x < 0 else F((6.4, -2.38), (6.4, 2.0))
        s.quad(L, [e(0, 4.7), e(4.38, 4.7), e(4.38, 5.35), e(0, 5.35)], e.n)
    s.quad(L, [A3(-6.4, -1.7, 5.3), A3(6.4, -1.7, 5.3), A3(6.4, 1.5, 5.3), A3(-6.4, 1.5, 5.3)], A3(0, 0, -1))
    P = rect(6.4, 2.2, (0, -.19))
    s.cornice(P, 5.95, .65, True, gold=True)
    s.mould(rect(6.3, 2.1, (0, -.19)), 5.95, [(.1, 0), (-1.5, .75), (-2.0, .85)], B)
    for q in grow(P, .1):
        s.pinnacle((q[0], q[1], 5.95), .5)
    s.cube((0, -1.35, .45), (5.6, .3, .1), L, .03)
    for x in (-5, -1.7, 1.7, 5):
        s.cube((x, -1.35, .27), (.2, .26, .1), L, .02)
    s.ivy(P, 5.8, 5, .6)
    s.save("ae_city_stoa", 16, 3)


def colossus():
    """The Watcher: a hooded astronomer bowed over the armillary it carries, 8.5 m in its own scale (set at 2.1x and more)."""
    g = Grid((-2.35, -1.9, -.05), (2.35, 2.75, 8.75), .043)
    x, y, z = p = g.p
    ax = np.abs(x)
    q = (ax, y, z)
    ridge = lambda a: 1 - np.abs(np.sin(a)) * 2                       # broad swags, knife-edged valleys
    # under-robe, falling in long pleats
    robe = slathe(p, (0, .12, 0), [(0, 1.42), (.18, 1.36), (1.6, 1.12), (3.6, .95), (5.2, .9), (6.1, .8)], 1.0, .82,
                  lambda t, h: 1 - .10 * ridge(t * 6.5 + .35 * np.sin(h * .9)) * sstep(5.6, 1.0, h) - .02 * np.sin(t * 27 + h * 1.4) * sstep(5, 2, h))
    # cloak: heavy shell, open down the front, hem trailing
    th = np.arctan2(x, -(y - .05))
    rr = np.interp(z, [0, .25, 1.5, 3.5, 5.2, 6.2, 6.75], [1.98, 1.88, 1.6, 1.38, 1.3, 1.08, .62]).astype(np.float32)
    rr = rr * (1 + (.12 * ridge(th * 4.5 + .5 * np.sin(z * .55 + 1)) + .045 * ridge(th * 9.5 + z * .5)) * sstep(6.3, 2.2, z))
    q2 = np.hypot(x, (y - .05) / .86)
    lim = 2.32 - .25 * sstep(5.5, 0, z) + .06 * np.sin(z * 2.1)
    cloak = mx(mx(np.abs(q2 - rr) * .8 - .085, (np.abs(th) - lim) * 1.2), mx(z - 6.7, -z))
    # shoulders and arms under the cloth
    sh = S(ell(q, (.62, .02, 6.0), (.72, .62, .6)), ell(p, (0, 0, 5.6), (.95, .7, .9)), .25)
    arm = S(cone(q, (1.05, .1, 5.85), (1.2, .5, 4.6), .46, .46), cone(q, (1.2, .5, 4.6), (.72, 1.35, 4.45), .46, .27), .14)
    arm = arm + .03 * np.sin((z * 1.4 + y * 2.2) * 5.5) * sstep(5.9, 5.2, z)
    slv = cone((ax, (y - .78) * .55, z), (1.0, 0, 4.3), (1.14, -.16, 2.5), .42, .30)
    slv = slv + .06 * ridge(ax * 8 + z * .7)
    hand = S(ell(q, (.66, 1.55, 4.42), (.20, .30, .17)), ell(q, (.68, 1.82, 4.62), (.11, .11, .28)), .07) + .012 * np.cos(z * 42)
    # mantle over the shoulders
    mant = slathe(p, (0, 0, 0), [(5.35, 1.34), (5.7, 1.2), (6.15, .98), (6.5, .7), (6.8, .5)], 1.0, .8, lambda t, h: 1 + .035 * ridge(t * 7 + h) * sstep(6.7, 5.5, h))
    mant = mant + .4 * mx(0, 5.62 - z + .2 * np.sin(np.arctan2(y, x) * 4))
    # head, bowed, in a deep hood
    tz, ty = z - 7.1, y - .3
    a = .30
    hy, hz = ty * math.cos(a) - tz * math.sin(a), ty * math.sin(a) + tz * math.cos(a)
    h = (x, hy, hz)
    ha = (ax, hy, hz)
    hood = S(ell(h, (0, -.05, .1), (.80, .86, .92)), cone(h, (0, .1, .5), (0, .72, .52), .50, .30), .25)
    hood = S(hood, cone(p, (0, .12, 6.0), (0, .22, 6.7), .92, .70), .2)
    hood = S(hood, ell(h, (0, -.5, -.35), (.5, .5, .55)), .25)
    hole = S(ell(h, (0, .86, -.10), (.42, .68, .58)), cone(h, (0, .7, .2), (0, 1.0, .34), .20, .12), .1)
    hood = mx(hood, -hole) + .022 * ridge((hy * 1.3 + hz) * 4.2) * (hy < .3)
    lip = mx(np.abs(hole) - .06, hood - .05)
    face = S(ell(h, (0, .06, -.03), (.29, .32, .42)), cone(h, (0, .36, .07), (0, .42, -.1), .03, .05), .05)
    face = S(face, ell(ha, (.0, .33, .13), (.23, .07, .035)), .04)
    face = mx(face, -ell(ha, (.12, .40, .03), (.075, .08, .04)))
    face = S(face, ell(h, (0, .39, -.25), (.1, .05, .025)), .025)
    body = S(S(robe, sh, .2), arm, .1)
    body = U(S(body, slv, .06), cloak, mant, S(hood, lip, .04), face, hand)
    # girdle and stole
    stole = mx(np.abs(ax - .3 - .05 * np.sin(z * 2)) - .15, mx(np.abs(robe) - .06, mx(.9 - z, z - 5.4)))
    body = U(body, mx(stole, -y))
    foot = sbox(p, (0, .15, .06), (1.75, 1.6, .12), .04)
    c = (.12, 1.72, 4.72)
    go = U(ringset(p, c, .72, .055), ell(p, c, (.2, .2, .2)), cone(p, (.12, 1.72, 3.7), (.12, 1.72, 5.6), .05, .04))
    clear()
    out("ae_colossus", g, {"ae_lime": weather(p, U(body, foot), .05, 6, .010), "ae_gold": go}, 34000, 1.0, .9)


T4 = ((-1, -1, 2.8, 34), (1, -1, 3.2, 44), (1, 1, 2.6, 30), (-1, 1, 2.9, 38))
JOBS = {
    "house_a": lambda: house("house_a", 4.8, 4.0, 3, 3.7, "hip", False, 3), "house_b": lambda: house("house_b", 5.4, 4.4, 2, 3.9, "flat", True, 4),
    "house_c": lambda: house("house_c", 4.0, 4.0, 3, 3.7, "dome", False, 5), "house_d": lambda: house("house_d", 6.2, 3.8, 2, 3.9, "hip", True, 6),
    "house_s": lambda: house("house_s", 3.6, 3.4, 2, 3.3, "flat", False, 7),
    "tower": tower, "turret": turret, "rotunda": rotunda, "gate": gate, "aq": aqueduct, "bridge": bridge, "viaduct": viaduct, "pavilion": pavilion,
    "bays": lambda: [bay(k) for k in ("arch", "window", "blind", "door")],
    "keep": keep, "spire_l": lambda: tower("spire_l", 5.2, (14, 13, 12), 8.5, 3.3, False, 30, 31), "spire_s": lambda: tower("spire_s", 3.4, (12, 11), 7, 2.2, False, 24, 32),
    "ward_a": lambda: ward("ward_a", 13, 9, (11, 9, 7.5), 22, T4), "ward_b": lambda: ward("ward_b", 9, 9, (9, 8), 23, (T4[1], T4[3])),
    "ward_c": lambda: ward("ward_c", 20, 6.5, (12, 7), 24, ((-1, 0, 3, 30), (1, 0, 3, 36), (0, 1, 2.6, 27))),
    "colossus": colossus, "column": column, "pier": pier, "plinth": plinth, "fountain": fountain, "facade": facade, "stoa": stoa,
    "stairs": lambda: [stairs("stairs", 9.0, 3.5), stairs("stairs_s", 6.5, 4.25, 4.4)],
    "sky": lambda: [sky_arch("sky_a", -4, 118, 3), sky_arch("sky_b", 52, 184, 8), sky_arch("sky_c", -4, 74, 5)],
}
if __name__ == "__main__":
    for j in sys.argv[sys.argv.index("--") + 1].split(","):
        try:
            JOBS[j]()
            print("CITY OK", j)
        except Exception as e:
            import traceback
            traceback.print_exc()
            print("CITY FAIL", j, e)
