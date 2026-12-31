"""The Last Sanctuary in cut stone: pointed arches, blade reliefs, the seven-rayed crown, carved watchers.
Each piece stands in the frame (origin, size, opening) of the older piece it replaces, so colliders, routes and
puzzles do not move. Front = +Y.

  blender -b --factory-startup --python tools/blender/build_sanctuary_city.py -- <job>[,<job>...]
Godot binds the ae_* slots to the Sanctuary's own materials (sanctuary_stone.gd).
"""
import math
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import build_vareth_city as vc
from build_vareth_city import beam, two, quoins
from build_aetherion_city import A3, F, Mesh, TAU, grow, ngon, rect

co = vc.co
co.OUT = os.path.join(HERE, "..", "..", "assets", "environment", "sanctuary", "stone")
co.SRC = os.path.join(HERE, "..", "..", "assets", "blender_sources", "sanctuary_stone")
L, V, W, S, C, G, N = "ae_lime", "ae_dark", "ae_glass", "ae_lapis", "ae_cloth", "ae_gold", "ae_wood"
co.COL.setdefault("ae_steel", ("#8a8d90", .4, .8))
Mesh.lift = .3


def pointed(s, uc, a, sill, sp, rise=None, n=None):
    """Two-centred arch: the Order's own line, where Aetherion's is round."""
    n = n or (10 if s.fine else 6)
    r = rise or a * 1.4
    h = n // 2
    q = [(math.cos(i / h * math.pi / 3), math.sin(i / h * math.pi / 3) / math.sin(math.pi / 3)) for i in range(h + 1)]
    lf = [(uc - a * (2 * c - 1), sp + r * z) for c, z in q]
    rt = [(2 * uc - u, z) for u, z in lf[-2::-1]]
    return [(uc - a, sill)] + lf + rt + [(uc + a, sill)]


Mesh.arc = pointed


def half(z, a, sp, rise):
    """Half width of the opening at height z."""
    if z <= sp: return a
    t = (z - sp) / rise * math.sin(math.pi / 3)
    return a * (2 * math.cos(math.asin(t)) - 1) if t < math.sin(math.pi / 3) else 0


def masonry(s, u0, u1, z0, top, T, op=None, h=.55, c=(0, 0)):
    """A wall laid stone by stone up to a ragged line top(u); op = (uc, a, sp, rise)."""
    z, r = z0, 0
    while True:
        rows = []
        w = half(z + h * .4, *op[1:]) if op else 0
        for a, b in (((u0, op[0] - w), (op[0] + w, u1)) if w > .05 else ((u0, u1),)):
            u = a - (.45 if r % 2 else 0)
            while u < b - .02:
                e = u + s.rs.uniform(.75, 1.15)
                if b - e < .35: e = b
                x0, x1 = max(u, a), min(e, b)
                if x1 - x0 > .12 and z + h * .5 < top((x0 + x1) / 2) + s.rs.uniform(-.2, .2): rows.append((x0, x1))
                u = e
        if not rows: break
        for x0, x1 in rows:
            j = s.rs.uniform(-.025, .03)
            s.cube((c[0] + (x0 + x1) / 2, c[1], z + h / 2), ((x1 - x0) / 2 - .008, T + j, h / 2 - .006), L, .05)
        z += h; r += 1
        if r > 60: break


def ring(s, uc, a, sp, rise, T, upto=1.0, w=.5, proud=.08, right=False):
    """Voussoirs through the wall, as far round as the arch still stands."""
    P, O = s.arc(uc, a, sp, sp, rise, 14)[1:-1], s.arc(uc, a + w, sp, sp, rise + w * 1.25, 14)[1:-1]
    if right: P, O = P[::-1], O[::-1]
    n = len(P) - 1
    for i in range(int(n * upto)):
        p = [P[i], P[i + 1], O[i + 1], O[i]]
        k = 0 if i % 2 else .03
        for g in (-1, 1):
            s.quad(L, [A3(u, g * (T + proud + k), z) for u, z in p], A3(0, g, 0), (.4,) * 4, False)
        m = A3(uc, 0, sp)
        for q0, q1, n_ in ((p[0], p[1], -1), (p[3], p[2], 1)):
            f = [A3(q0[0], -T - proud, q0[1]), A3(q1[0], -T - proud, q1[1]), A3(q1[0], T + proud, q1[1]), A3(q0[0], T + proud, q0[1])]
            s.quad(L, f, (sum(f) / 4 - m) * n_, div=False)
        if i == int(n * upto) - 1 and upto < 1:
            f = [A3(p[1][0], -T, p[1][1]), A3(p[1][0], T, p[1][1]), A3(p[2][0], T, p[2][1]), A3(p[2][0], -T, p[2][1])]
            s.quad(L, f, A3(-1 if right else 1, 0, .3), (.4,) * 4)


def crown(s, f, uc, zc, r, d):
    """The seven-rayed crown over a broken ring."""
    n = 24
    for i in range(n):
        if i in (17, 18): continue                               # the ring was never closed
        t0, t1 = TAU * i / n, TAU * (i + .94) / n
        for ra, rb, dd, m in ((r * .62, r * .8, .12, G),):
            q = [f(uc + math.cos(t) * k, zc + math.sin(t) * k, d + dd) for t, k in ((t0, ra), (t1, ra), (t1, rb), (t0, rb))]
            b = [f(uc + math.cos(t) * k, zc + math.sin(t) * k, d) for t, k in ((t0, ra), (t1, ra), (t1, rb), (t0, rb))]
            s.quad(m, q, f.n, div=False)
            for j in range(4): s.quad(m, [b[j], b[(j + 1) % 4], q[(j + 1) % 4], q[j]], (q[j] + q[(j + 1) % 4]) / 2 - sum(q) / 4, div=False)
    for i in range(7):
        t = math.pi * i / 6
        e, g = (math.cos(t), math.sin(t)), (-math.sin(t), math.cos(t))
        l = r * (1.55 if i % 2 else 1.85)
        a = [(r * .86, .09), (l * .8, .12), (l, 0)]
        pt = lambda k, w, dd: f(uc + e[0] * k + g[0] * w * r, zc + e[1] * k + g[1] * w * r, d + dd)
        for x, y in zip(a, a[1:]):
            for w in (-1, 1):
                s.quad(L, [pt(x[0], 0, .2), pt(y[0], 0, .16), pt(y[0], y[1] * w, .02), pt(x[0], x[1] * w, .02)], f.n, (.5, .5, .2, .2), False)


def sword(s, f, uc, z0, h, d, m=L):
    """A blade in relief, point down."""
    w = h * .045
    for g in (-1, 1):
        s.quad(m, [f(uc, z0 + h * .1, d + w), f(uc, z0 + h * .7, d + w), f(uc + g * w, z0 + h * .7, d), f(uc + g * w, z0 + h * .1, d)], f.n + f.u * g * .4, (.5, .5, .2, .2), False)
        s.quad(m, [f(uc, z0, d), f(uc, z0 + h * .1, d + w), f(uc + g * w, z0 + h * .1, d), f(uc + g * w * .5, z0 + h * .05, d)], f.n, (.4,) * 4, False)
    s.block(f, uc - h * .15, uc + h * .15, z0 + h * .7, z0 + h * .74, d, d + w * 1.5, G, .01)
    s.block(f, uc - w * .55, uc + w * .55, z0 + h * .74, z0 + h * .93, d, d + w * 1.1, m, .01)
    s.turn(f(uc, z0 + h * .92, d + w * .6), [(0, .01), (w, w * 1.3), (w * 2, w * 1.3), (w * 3, .01)], 8, G)


def figure(s, c, h, n, blade=True):
    """A hooded watcher with both hands on a grounded sword. n = facing (unit, flat)."""
    n = A3(*n); r = A3(-n[1], n[0], 0); c = A3(*c)
    m = 16
    k0 = len(s.V)
    prof = [(0, .20, .15), (.04, .205, .155), (.3, .165, .125), (.55, .14, .10), (.68, .15, .095), (.77, .175, .095), (.815, .14, .085), (.835, .075, .07), (.86, .078, .08), (.9, .088, .092), (.95, .078, .085), (.985, .045, .055), (1, .008, .01)]
    for z, a, b in prof:
        for i in range(m):
            t = TAU * i / m
            fold = 1 + (.09 * math.cos(t * 8) * max(0, .62 - z) / .62)
            s.V.append(c + r * math.cos(t) * a * h * fold + n * (math.sin(t) * b * h * fold + (.02 * h if z > .83 else 0)) + A3(0, 0, z * h))
            s.C.append(.12 + .25 * (math.cos(t * 8) > .5) * (z < .6))
    for a in range(len(prof) - 1):
        for i in range(m):
            j = (i + 1) % m
            s.Q.append((k0 + a * m + i, k0 + a * m + j, k0 + a * m + m + j, k0 + a * m + m + i)); s.M.append(L); s.Sm.append(True)
    fc = c + n * h * .108 + A3(0, 0, h * .895)                    # the dark of the hood
    s.quad(V, [fc + r * h * .038 - A3(0, 0, h * .045), fc - r * h * .038 - A3(0, 0, h * .045), fc - r * h * .03 + A3(0, 0, h * .035), fc + r * h * .03 + A3(0, 0, h * .035)], n, div=False)
    grip = c + n * h * .19 + A3(0, 0, h * .56)
    for g in (-1, 1):
        sh, el = c + r * g * h * .16 + A3(0, 0, h * .755), c + r * g * h * .2 + n * h * .07 + A3(0, 0, h * .6)
        beam(s, sh, el, h * .042, L); beam(s, el, grip, h * .032, L)
    if blade:
        f = F((0, 0), (1, 0)); f.a, f.u, f.n = grip * A3(1, 1, 0) + A3(0, 0, c[2]) - n * h * .02, -r, n
        for g in (1, -1):
            f.n = n * g
            sword(s, f, 0, .01, h * .62, .005)


def niche(s, f, u0, u1, z0, z1, uc, a, sill, sp, fig=True, rise=None, d=0.0):
    s.pierced(f, u0, u1, z0, z1, uc, a, sill, sp, .55, L, .14, .1, rise=rise, d=d)
    s.block(f, uc - a - .12, uc + a + .12, sill - .22, sill, d, d + .3, L, .05)
    if fig: figure(s, f(uc, sill, d - .2), (sp - sill) * 1.12, f.n)


def merlons(s, f, z, d, h=.75, w=.62, T=.5, n=None):
    n = n or max(2, round(f.l / 1.25))
    for i in range(n):
        u = f.l * (i + .5) / n
        s.cube(tuple(f(u, z + h / 2, d - T / 2)), (w / 2 if abs(f.u[0]) > .5 else T / 2, T / 2 if abs(f.u[0]) > .5 else w / 2, h / 2), L, .06)
        p = f(u, z + h - .02, d - T / 2)
        q = math.sqrt(2)
        s.turn(tuple(p), [(0, .04), (0, w * .58 * q), (.07, w * .58 * q), (.26, .04)], 4, flat=True, turn=.5, g=.35)


def corbels(s, f, z, d=.0, out=.28, step=.6):
    """Corbel table: little pointed arches carrying a string."""
    n = max(2, round(f.l / step))
    for i in range(n):
        u = f.l * (i + .5) / n
        s.block(f, u - .1, u + .1, z - .34, z, d, d + out * .8, L, .04)
        s.block(f, u - .08, u + .08, z - .5, z - .34, d, d + out * .42, L, .03)
    s.block(f, 0, f.l, z, z + .16, d, d + out, L, .05)
    s.quad(L, [f(0, z, d), f(f.l, z, d), f(f.l, z, d + out), f(0, z, d + out)], A3(0, 0, -1))


def gablet(s, f, uc, hw, z, rise, d, T, cope=.2, tip=.6):
    """A steep gable, both faces, coped and crested."""
    for dd, g in ((d, 1), (d - T, -1)):
        s.quad(L, [f(uc - hw, z, dd), f(uc, z, dd), f(uc, z + rise * .5, dd), f(uc - hw * .5, z + rise * .5, dd)], f.n * g)
        s.quad(L, [f(uc, z, dd), f(uc + hw, z, dd), f(uc + hw * .5, z + rise * .5, dd), f(uc, z + rise * .5, dd)], f.n * g)
        s.quad(L, [f(uc - hw * .5, z + rise * .5, dd), f(uc + hw * .5, z + rise * .5, dd), f(uc, z + rise, dd), f(uc, z + rise, dd)], f.n * g, div=False)
    m = d - T / 2
    for g in (-1, 1):
        a, b = f(uc + g * (hw + .1), z - .05, m), f(uc, z + rise + .08, m)
        n = A3(0, 0, 1) * hw + f.u * g * rise; n = n / np.linalg.norm(n)
        for q0, q1, w0, w1 in ((-.02, .16, T / 2 + .14, T / 2 + .1),):
            c = [a + n * q0, b + n * q0, b + n * q1, a + n * q1]
            for sg in (-1, 1):
                s.quad(L, [p + f.n * sg * (w0 if i < 2 else w1) for i, p in enumerate(c)], f.n * sg, (.45,) * 4)
            s.quad(L, [c[3] - f.n * w1, c[3] + f.n * w1, c[2] + f.n * w1, c[2] - f.n * w1], n, (.45,) * 4)
            s.quad(L, [c[0] - f.n * w0, c[0] + f.n * w0, c[1] + f.n * w0, c[1] - f.n * w0], -n)
        for i in range(1, int(math.hypot(hw, rise) / .8)):        # crockets
            p = a + (b - a) * i * .8 / math.hypot(hw, rise) + n * .16
            beam(s, p, p + n * .22 + (b - a) / np.linalg.norm(b - a) * .1, .07, L)
    if tip: s.pinnacle(tuple(f(uc, z + rise - .1, m)), tip)


def shafts(s, f, us, z0, h, d, r=.13):
    for u in us: s.column(tuple(f(u, z0, d)), h, r, 10)


# ------------------------------------------------------------------ walls
def curtain(name, fig=False, seed=1):
    s = Mesh(seed); T = .68
    fr = two(3.0, T)
    for q, f in enumerate(fr):
        s.block(f, 0, 6, -.4, .55, 0, .3, L, .1); s.block(f, 0, 6, .55, .85, 0, .16, L, .08)
        for j in (0, 1):
            u = 1.5 + 3 * j
            if fig and j == 0 and q == 1: niche(s, f, u - 1.5, u + 1.5, .8, 4.1, u, .55, 1.5, 3.0, rise=.75)
            elif q == 1:
                s.pierced(f, u - 1.5, u + 1.5, .8, 4.1, u, .92, 1.15, 2.55, .22, L, .15, .09, rise=1.25)
                s.block(f, u - .2, u - .07, 1.5, 3.0, -.22, -.12, L, .03); s.block(f, u + .07, u + .2, 1.5, 3.0, -.22, -.12, L, .03)
                s.quad(V, [f(u - .07, 1.5, -.2), f(u + .07, 1.5, -.2), f(u + .07, 3.0, -.2), f(u - .07, 3.0, -.2)], f.n)
            else: s.pierced(f, u - 1.5, u + 1.5, .8, 4.1, u, 1.02, .85, 2.4, .25, L, .15, .09, rise=1.3)
        s.quad(L, [f(0, 4.1), f(6, 4.1), f(6, 4.7), f(0, 4.7)], f.n)
        corbels(s, f, 4.55, 0, .26)
        s.block(f, 0, 6, 4.7, 4.98, -.3, .22, L, .05)
        if q == 1:
            s.buttress(f, 3.0, -.4, 4.0, .8, .75, 0)
            for u in (.0, 6.0): s.block(f, max(u - .28, 0), min(u + .28, 6), .5, 4.05, 0, .28, L, .06)
            merlons(s, f, 4.96, .2, .78, .74, .46)
        else:
            for u in (0.0, 3.0, 6.0): s.block(f, max(u - .2, 0), min(u + .2, 6), .5, 4.05, 0, .16, L, .05)
    s.quad(L, [A3(-3, -T, 4.75), A3(3, -T, 4.75), A3(3, T, 4.75), A3(-3, T, 4.75)], A3(0, 0, 1))
    for g in (-1, 1): s.quad(L, [A3(3 * g, -T, -.4), A3(3 * g, T, -.4), A3(3 * g, T, 4.7), A3(3 * g, -T, 4.7)], A3(g, 0, 0))
    s.ivy([(-3, -T), (3, -T), (3, T), (-3, T)], 4.6, 1 + seed % 2, .55, 1.3)
    s.save(name)


def curtain_broken(name, seed=5):
    s = Mesh(seed); T = .7
    top = lambda u: 4.9 - 3.1 * math.exp(-((u - .5) / 1.25) ** 2)
    for f in two(3.0, T): s.block(f, 0, 6, -.4, .5, 0, .3, L, .1)
    masonry(s, -3, 3, .3, top, T, h=.52)
    for i in range(9):                                             # what came down
        x, y, k = s.rs.uniform(-1.6, 2.4), s.rs.choice((-1, 1)) * s.rs.uniform(1.0, 2.4), s.rs.uniform(.22, .45)
        s.cube((x, y, k * .45), (k * 1.2, k * .9, k * .7), L, .07)
    s.ivy([(-3, -T), (3, -T), (3, T), (-3, T)], 3.2, 2, .6, 1.2)
    s.save(name)


def tower(name, hw, H, mode, seed=1):
    s = Mesh(seed); P = rect(hw, hw)
    s.mould(P, -.6, [(.55, 0), (.5, .9), (.3, 1.6), (.3, 1.75), (.08, 1.9), (0, 1.95)], cap=False)
    lv = [1.3] + ([H * .5] if H < 11 else [H * .38, H * .68])
    ruin = mode == "b"
    zt = H - (0 if mode == "f" else .9)
    lv.append(H * .62 if ruin and H > 11 else (H * .72 if ruin else zt - .55))
    for a, b in zip(lv, lv[1:]):
        for i in range(4):
            f = F(P[i], P[(i + 1) % 4])
            if a == lv[0]:
                m = f.l / 2
                s.pierced(f, 0, f.l, a, b, m, .95, a + .35, b - 1.9, .25, L, .2, .1, rise=1.35)
                sword(s, f, m, a + .55, b - a - 1.2, -.25)
            else:
                for g in (0, 1):
                    m = f.l * (.31 + .38 * g)
                    s.pierced(f, f.l * .5 * g, f.l * .5 * (g + 1), a, b, m, .3, a + .7, b - 1.25, .4, V, .13, .08, rise=.55)
            s.block(f, -.12, f.l + .12, b - .2, b, 0, .16, L, .05)
            s.block(f, -.08, f.l + .08, b, b + .08, 0, .08, L, .02)
    top = lv[-1]
    for i in range(4):                                             # angle buttresses
        f = F(P[i], P[(i + 1) % 4])
        for u in (.42, f.l - .42):
            s.block(f, u - .42, u + .42, 1.2, lv[1], 0, .42, L, .07)
            s.block(f, u - .36, u + .36, lv[1], top - .4, 0, .26, L, .06)
            s.block(f, u - .46, u + .46, lv[1] - .1, lv[1] + .15, 0, .48, L, .05)
    if ruin:
        k = s.rs.randrange(4)
        for i in range(4):
            f = F(P[i], P[(i + 1) % 4])
            hh = [H - top, (H - top) * .7, .5, (H - top) * .55][(i + k) % 4]
            vc.crumble(s, f, 0, f.l, top, hh, .6)
        s.quad(V, [A3(*p, top - .5) for p in P], A3(0, 0, 1))
    else:
        for i in range(4):
            f = F(P[i], P[(i + 1) % 4])
            s.quad(L, [f(0, top), f(f.l, top), f(f.l, zt), f(0, zt)], f.n)
            corbels(s, f, zt - .3, 0, .42)
        Q = grow(P, .4)
        s.mould(Q, zt - .15, [(0, 0), (0, .3)], cap=True)
        if mode == "c":
            for i in range(4): merlons(s, F(Q[i], Q[(i + 1) % 4]), zt + .1, 0, .95, .8, .5, 4)
    s.ivy(P, lv[1], 3, .7, 1.7)
    s.save(name)


# ------------------------------------------------------------------ gates
def gate_wall(s, hw, T, H, a, sp, rise, orders=2, step=.32, base=True):
    """A gate wall seen from both sides, its arch cut back in orders with shafts in the angles."""
    for f in two(hw, T):
        m = hw
        s.pierced(f, 0, 2 * hw, 0, H, m, a, 0, sp, T, None, .22, .1, rise=rise)
        for o in range(1, orders + 1):
            A, d = a + step * o * .8 + .22, step * o * .7
            Wd = A + .5
            s.pierced(f, m - Wd, m + Wd, 0, sp + rise + .5 + .55 * o, m, A, 0, sp, step * .7, None, .18, .08, rise=rise + step * o, d=d, key=o == orders)
            for g in (-1, 1):
                s.quad(L, [f(m + g * Wd, 0, d), f(m + g * Wd, 0, d - step * .7), f(m + g * Wd, sp + rise + .5 + .55 * o, d - step * .7), f(m + g * Wd, sp + rise + .5 + .55 * o, d)], f.u * g)
                s.column(tuple(f(m + g * (A - step * .32), .0, d - step * .3)), sp, .12, 10)
            zz = sp + rise + .5 + .55 * o
            s.block(f, m - Wd - .1, m + Wd + .1, zz, zz + .16, 0, d + .12, L, .05)
        if base:
            for u0, u1 in ((0, m - a - orders * step - .3), (m + a + orders * step + .3, 2 * hw)):
                if u1 > u0: s.block(f, u0, u1, 0, .7, 0, .22, L, .08)
    for g in (-1, 1):
        s.quad(L, [A3(hw * g, -T, 0), A3(hw * g, T, 0), A3(hw * g, T, H), A3(hw * g, -T, H)], A3(g, 0, 0))
        for i in range(2):
            y = (-1, 1)[i] * T * .5
    s.quad(L, [A3(-hw, -T, H), A3(hw, -T, H), A3(hw, T, H), A3(-hw, T, H)], A3(0, 0, 1))


def arch(name="sn_arch"):
    s = Mesh(3); hw, T, H = 4.45, .8, 10.0
    gate_wall(s, hw, T, H, 2.85, 4.9, 3.7, 1)
    for f in two(hw, T):
        for u in (.42, 2 * hw - .42):
            s.buttress(f, u, 0, 8.6, .7, .42, 0)
            sword(s, f, u, 4.9, 2.6, .34)
        corbels(s, f, H - .3, 0, .22)
    P = rect(hw, T)
    s.mould(P, H - .15, [(.2, 0), (.24, .1), (.24, .25), (0, .35)])
    f = two(hw, T)
    gablet(s, f[0], hw, 2.7, H + .15, 2.1, 0, 2 * T, tip=.5)
    for q in f: crown(s, q, hw, H + .55, .5, 0)
    for g in (-1, 1): s.pinnacle((g * 3.95, 0, H + .1), .62)
    s.ivy(P, H, 3, .8, 2)
    s.save(name)


def road_gate(name="sn_road_gate"):
    s = Mesh(4); hw, T, H = 5.7, .8, 9.6
    gate_wall(s, hw, T, H, 3.75, 3.7, 3.6, 0)
    for f in two(hw, T):
        m = hw
        for g in (-1, 1):
            niche(s, f, m + g * 4.75 - .9, m + g * 4.75 + .9, .7, 6.2, m + g * 4.75, .5, 1.5, 3.7, rise=.75, d=.32)
            for e in (-.9, .9): s.quad(L, [f(m + g * 4.75 + e, .7, .32), f(m + g * 4.75 + e, .7, 0), f(m + g * 4.75 + e, 6.2, 0), f(m + g * 4.75 + e, 6.2, .32)], f.u * e)
            gablet(s, f, m + g * 4.75, .95, 6.2, 1.5, .34, .4, tip=.3)
        s.block(f, m - 4.0, m + 4.0, 7.95, 8.12, 0, .16, L, .05); s.block(f, m - 4.0, m + 4.0, 9.12, 9.3, 0, .16, L, .05)
        for g in (-1, 1): s.block(f, m + g * 3.9 - .1, m + g * 3.9 + .1, 8.12, 9.12, 0, .14, L, .04)
    P = rect(hw, T)
    s.mould(P, H - .25, [(.0, 0), (.14, .1), (.14, .22), (.34, .32), (.34, .52), (0, .62)])
    for f in two(hw, T): crown(s, f, hw, H + .5, .75, -.35)
    s.cube((0, 0, H + .7), (1.5, .42, .5), L, .1)
    for g in (-1, 1):
        s.pinnacle((g * 4.75, 0, H + .3), .8)
        for x in (2.2, 3.2): s.cube((g * x, 0, H + .55), (.32, .45, .3), L, .07)
    s.ivy(P, H, 4, .8, 2)
    s.save(name)


def portal(name="sn_portal"):
    s = Mesh(6); hw, T, H = 7.3, 1.45, 13.2
    gate_wall(s, hw, T, H, 3.0, 5.6, 4.5, 2, .42)
    for f in two(hw, T):
        m = hw
        for g in (-1, 1):                                          # two tiers of watchers beside the door
            u = m + g * 5.9
            for z0, z1 in ((.7, 5.4), (6.0, 10.4)):
                niche(s, f, u - 1.0, u + 1.0, z0, z1, u, .62, z0 + .75, z1 - 1.25, rise=.9, d=.3)
                for e in (-1.0, 1.0): s.quad(L, [f(u + e, z0, .3), f(u + e, z0, 0), f(u + e, z1, 0), f(u + e, z1, .3)], f.u * e)
                s.block(f, u - 1.1, u + 1.1, z1, z1 + .2, 0, .5, L, .06)
            gablet(s, f, u, 1.05, 10.6, 1.7, .3, .4, tip=.35)
            for e in (-1.12, 1.12): s.buttress(f, u + e, 0, 11.6, .42, .62, .42)
        s.block(f, m - 4.6, m + 4.6, 10.72, 10.9, 0, .34, L, .05)   # name panel frame
        s.block(f, m - 4.6, m + 4.6, 12.1, 12.3, 0, .34, L, .05)
        corbels(s, f, H - .35, 0, .4, .62)
    P = rect(hw, T)
    s.mould(P, H - .2, [(.4, 0), (.46, .12), (.46, .34), (0, .46)])
    f2 = two(hw, T)
    for f in f2:                                                    # seven blades stand in the gallery
        for i in range(7): 
            u = hw + (i - 3) * .98
            s.pierced(f, u - .49, u + .49, H + .26, H + 2.3, u, .33, H + .4, H + 1.5, .3, L, .08, .06, rise=.5, d=-.25)
            if i != 3: sword(s, f, u, H + .45, 1.45, -.52)
        s.block(f, hw - 3.5, hw + 3.5, H + 2.3, H + 2.5, -.6, -.08, L, .05)
    for g in (-1, 1): s.quad(L, [A3(3.43 * g, -T + .25, H + .2), A3(3.43 * g, T - .25, H + .2), A3(3.43 * g, T - .25, H + 2.4), A3(3.43 * g, -T + .25, H + 2.4)], A3(g, 0, 0))
    gablet(s, f2[0], hw, 3.5, H + 2.5, 3.0, -.3, 2 * T - .6, tip=.75)
    for f in f2: crown(s, f, hw, H + 3.1, .72, -.3)
    for g in (-1, 1):                                               # stair turrets
        c = (g * 5.9, 0)
        s.storey(ngon(8, 1.15, c), H + .25, 3.0, 9, .24, .7, V, .3, .2, .5, dent=False)
        s.turn((*c, H + 3.25), [(0, 1.3), (.15, 1.3), (.3, 1.12), (3.4, .1)], 8, flat=True, turn=.5, g=.3)
        s.turn((*c, H + 6.5), [(0, .1), (.15, .2), (.35, .2), (.5, .05), (1.0, .01)], 8, G)
    s.ivy(P, H, 4, .9, 2.4); s.ivy(P, 6.0, 3, .7, 1.6)
    s.save(name)


def ruin_arch(name="sn_ruin_arch"):
    s = Mesh(8); hw, T = 4.85, .95
    gate_wall(s, hw, T, 8.6, 2.85, 4.4, 3.2, 1)
    for f in two(hw, T):
        for u in (1.0, 2 * hw - 1.0):
            niche(s, f, u - .8, u + .8, .7, 4.6, u, .48, 1.4, 3.1, rise=.7, d=.22)
            for e in (-.8, .8): s.quad(L, [f(u + e, .7, .22), f(u + e, .7, 0), f(u + e, 4.6, 0), f(u + e, 4.6, .22)], f.u * e)
            s.block(f, u - .9, u + .9, 4.6, 4.8, 0, .36, L, .05)
        s.block(f, 0, 2 * hw, 8.42, 8.62, 0, .18, L, .05)
    masonry(s, -hw, hw, 8.6, lambda u: 11.3 - .55 * (u + hw) ** .72 * 1.0 if u < 1.5 else 8.6 + (u - 1.5) * .3, T - .08, h=.54)
    s.pinnacle((-4.2, 0, 10.9), .5) if False else None
    s.ivy(rect(hw, T), 8.6, 5, .9, 2.2)
    s.save(name)


# ------------------------------------------------------------------ cloister and court
def pier_at(s, x, h, r=.72, cap=True):
    P = rect(r, r, (x, 0))
    s.mould(P, -.05, [(.24, 0), (.24, .35), (.14, .5), (.14, .62), (0, .72)], cap=False)
    for i in range(4):
        f = F(P[i], P[(i + 1) % 4])
        s.block(f, .12, f.l - .12, .6, h - .5, -.2, 0, L, .06)
        s.turn(tuple(f(0, .55, -.02)), [(0, .2), (.1, .16), (.16, .13), (h - 1.2, .125), (h - 1.12, .17), (h - 1.05, .14), (h - .85, .2)], 10)
        s.quad(L, [f(.3, .9, .005), f(f.l - .3, .9, .005), f(f.l - .3, h - 1.0, .005), f(.3, h - 1.0, .005)], f.n)
        sword(s, f, f.l / 2, 1.2, h - 2.5, .0)
    if cap: s.mould(P, h - .5, [(0, 0), (.06, .1), (.06, .18), (.24, .36), (.24, .5), (0, .52)])


def pier(name="sn_pier"):
    s = Mesh(9); pier_at(s, 0, 4.8)
    s.save(name)


def arcade(name="sn_arcade", broken=False):
    s = Mesh(10 + broken); T = .55
    pier_at(s, -3, 4.5, cap=True)
    if not broken:
        for f in two(3.0, T):
            s.pierced(f, 0, 6, 4.45, 8.1, 3, 2.35, 4.45, 4.5, T, None, .26, .14, rise=2.9)
            for g in (.75, 5.25): s.turn(tuple(f(g, 6.9, .0)), [(-.02, .01), (0, .3), (.1, .3)], 10) if False else None
            for g in (-1, 1): crown(s, f, 3 + g * 2.25, 7.05, .3, 0)
        s.mould(rect(3.0, T), 8.05, [(0, 0), (.1, .08), (.1, .2), (.32, .34), (.32, .5), (0, .6)])
        s.balustrade(rect(2.98, .45), 8.6, .1) if False else None
    else:
        masonry(s, -3.5, 3, 4.5, lambda u: 8.6 - max(0, u + 1.6) * 1.9 if u < 1.0 else 5.2 - (3 - u) * .2, T, (0, 2.35, 4.5, 2.9), .52)
        ring(s, 0, 2.35, 4.5, 2.9, T, .45)
        for i in range(8):
            k = s.rs.uniform(.2, .42); s.cube((s.rs.uniform(-.8, 2.4), s.rs.uniform(-1.4, 1.4), k * .5), (k * 1.2, k * .9, k * .65), L, .06)
    s.ivy(rect(3.0, T), 8.2 if not broken else 7.6, 2 + broken, .8, 1.8)
    s.save(name)


def terrace(name="sn_terrace"):
    s = Mesh(12); T = .4
    b, f = two(2.0, T)
    f, b = (f, b) if f.n[1] > 0 else (b, f)
    for q in (0, 1): s.pierced(f, 2 * q, 2 * q + 2, .3, 1.95, 1 + 2 * q, .66, .5, 1.0, .18, L, .1, .07, rise=.62)
    sword(s, f, 1, .55, 1.0, -.18); crown(s, f, 3, .82, .28, -.18)
    s.block(f, 0, 4, -.38, .38, 0, .16, L, .06)
    s.block(f, 0, 4, 1.9, 2.14, -.1, .17, L, .05)
    for u in (0, 2, 4): s.block(f, max(u - .17, 0), min(u + .17, 4), .3, 1.92, 0, .12, L, .04)
    s.cube((0, 0, 2.36), (2.0, .3, .24), L, .05)
    s.quad(L, [b(0, 0), b(4, 0), b(4, 2.14), b(0, 2.14)], b.n)
    s.save(name)


def aqueduct(name="sn_aqueduct", broken=False):
    s = Mesh(14 + broken); T = 1.35
    a, sp, rise = 2.85, 4.9, 3.6
    if not broken:
        for f in two(4.0, T):
            s.pierced(f, 0, 8, -.35, 9.6, 4, a, -.35, sp, T, None, .34, .16, rise=rise)
            for u in (0.0, 8.0):
                s.block(f, max(u - .55, 0), min(u + .55, 8), -.35, 8.9, 0, .22, L, .07); s.block(f, max(u - .75, 0), min(u + .75, 8), -.35, .9, 0, .34, L, .08)
            for u in (1.35, 6.65): crown(s, f, u, 7.9, .5, 0)
            s.block(f, 0, 8, 9.3, 9.62, 0, .3, L, .06)
            for i in range(3):
                u = 8 / 3 * (i + .5)
                s.pierced(f, 8 / 3 * i, 8 / 3 * (i + 1), 9.6, 13.3, u, .88, 9.65, 11.4, T, None, .2, .1, rise=1.25)
                for e in (-1.15, 1.15): s.column(tuple(f(u + e, 9.62, .06)), 2.0, .1, 8)
            corbels(s, f, 13.4, 0, .28, .7)
            s.block(f, 0, 8, 13.56, 15.0, -.35, .1, L, .06)
        s.quad(S, [A3(-4, -1, 14.2), A3(4, -1, 14.2), A3(4, 1, 14.2), A3(-4, 1, 14.2)], A3(0, 0, 1))
        for z in (9.62,): s.quad(L, [A3(-4, -T, z), A3(4, -T, z), A3(4, T, z), A3(-4, T, z)], A3(0, 0, 1))
        s.ivy(rect(4, T), 13.4, 3, 1.0, 2.6); s.ivy(rect(4, T), 9.6, 2, .8, 2)
    else:
        op = (0, a, sp, rise)
        masonry(s, -4, 4, -.35, lambda u: 13.9 - max(0, u + 2.6) * 1.75 if u < 1.6 else 6.2 + (u - 1.6) * .5, T - .05, op, .62)
        ring(s, 0, a, sp, rise, T, .62, .55)
        for f in two(4.0, T):
            for u in (0.0, 8.0): s.block(f, max(u - .55, 0), min(u + .55, 8), -.35, 5.6, 0, .22, L, .07)
        for i in range(10):
            k = s.rs.uniform(.3, .6); s.cube((s.rs.uniform(1.8, 3.6), s.rs.choice((-1, 1)) * s.rs.uniform(1.6, 2.6), k * .4 - .3), (k * 1.2, k * .9, k * .7), L, .08)
        s.ivy(rect(4, T), 9.0, 5, 1.0, 2.6)
    s.save(name)


def pillar(name, broken=False, seed=20):
    s = Mesh(seed); H = 6.6 if broken else 14.05
    P = rect(1.25, 1.25)
    s.mould(P, 0, [(.33, 0), (.33, .5), (.2, .65), (.2, .95), (.05, 1.1), (0, 1.4)])
    for i in range(4):
        f = F(P[i], P[(i + 1) % 4])
        s.pierced(f, .15, f.l - .15, .95, 1.38, f.l / 2, .01, 1.0, 1.0, .05, None, 0) if False else None
    pr = lambda r, h0, h1: [(h0, r * 1.5), (h0 + .15, r * 1.5), (h0 + .3, r * 1.15), (h0 + .42, r), (h1, r * .94)]
    e = H if broken else 11.6
    s.turn((0, 0, 0), pr(.78, 1.35, e), 16)
    for i in range(8):
        t = TAU * (i + .5) / 8
        s.turn((math.cos(t) * .84, math.sin(t) * .84, 0), pr(.2, 1.35, e - (s.rs.uniform(.2, 1.8) if broken else 0)), 10)
    for z in ([4.6] if broken else [4.9, 8.4]):
        s.turn((0, 0, z), [(-.18, 1.0), (-.12, 1.12), (.12, 1.12), (.18, 1.0)], 16); s.turn((0, 0, z), [(-.05, 1.13), (0, 1.16), (.05, 1.13)], 16, G)
    if broken:
        for i in range(9):
            k = s.rs.uniform(.2, .4); t = TAU * i / 9; s.cube((math.cos(t) * .4, math.sin(t) * .4, H - .1), (k, k, s.rs.uniform(.15, .5)), L, .08)
        for i, (y, r) in enumerate(((2.6, .95), (3.6, .9))):
            f0 = A3(-.3 + i * .5, y, .75); ax = A3(.25, 1, 0) / math.hypot(.25, 1); up = A3(0, 0, 1); x = np.cross(ax, up)
            n = 16; ringp = lambda q: [f0 + ax * q + (x * math.cos(TAU * j / n) + up * math.sin(TAU * j / n)) * r * (.93 + .07 * math.cos(TAU * j / n * 8)) for j in range(n)]
            A, B = ringp(-.42), ringp(.42)
            for j in range(n): s.quad(L, [A[j], A[(j + 1) % n], B[(j + 1) % n], B[j]], (A[j] + B[j]) / 2 - f0, (.3,) * 4, False)
            for Rr, sg in ((A, -1), (B, 1)):
                for j in range(0, n - 2, 2): s.quad(L, [Rr[0], Rr[j + 1], Rr[j + 2], Rr[min(j + 3, n - 1)]], ax * sg, div=False)
    else:
        s.turn((0, 0, 11.6), [(0, 1.05), (.12, 1.15), (.24, 1.05), (.5, 1.1), (1.1, 1.45), (1.35, 1.75)], 8, flat=True, turn=.5, g=.3)
        for i in range(8):                                          # blade leaves under the abacus
            t = TAU * i / 8; d = A3(math.cos(t), math.sin(t), 0)
            beam(s, d * 1.08 + A3(0, 0, 11.75), d * 1.5 + A3(0, 0, 12.75), .13, L)
        s.mould(P, 12.95, [(.0, 0), (.3, .1), (.3, .4), (.35, .5), (.35, 1.0), (0, 1.1)])
        for i in range(4):
            f = F(grow(P, .35)[i], grow(P, .35)[(i + 1) % 4]); crown(s, f, f.l / 2, 13.5, .22, 0)
    s.save(name)


def span(name="sn_span", broken=False):
    s = Mesh(24 + broken); T = .72; op = (0, 3.05, .35, 4.5)
    if broken:
        masonry(s, -4.3, 4.3, 0, lambda u: 6.0 - max(0, u + 3.4) * 1.15 if u < 1.0 else -1, T, op, .5)
        ring(s, *op, T, .5)
    else:
        for f in two(4.3, T):
            s.pierced(f, 0, 8.6, 0, 6.3, 4.3, op[1], 0, op[2], T, None, .3, .14, rise=op[3])
            for u in (1.05, 7.55): crown(s, f, u, 4.6, .5, 0)
            corbels(s, f, 6.2, 0, .2, .62)
        s.mould(rect(4.3, T), 6.3, [(.2, 0), (.24, .1), (.24, .3), (0, .4)])
        for f in two(4.3, T): vc.crumble(s, f, 0, 8.6, 6.65, 1.0, .35)
        s.ivy(rect(4.3, T), 6.4, 3, .7, 1.6)
    s.save(name)


def colonnade(name="sn_colonnade"):
    s = Mesh(26); T = .5
    s.cube((-2.5, 0, .02), (.62, .66, .34), L, .08)
    for y in (-.32, .32): s.column((-2.5, y, .34), 3.5, .2, 14)
    s.cube((-2.5, 0, 4.0), (.62, .64, .2), L, .07)
    for f in two(2.5, T):
        s.pierced(f, 0, 5, 4.15, 6.5, 2.5, 1.95, 4.15, 4.2, T, None, .2, .1, rise=1.9)
        for u in (.42, 4.58): crown(s, f, u, 5.75, .24, 0)
    s.mould(rect(2.5, T), 6.45, [(0, 0), (.08, .07), (.08, .16), (.16, .28), (.16, .46), (0, .56)])
    s.ivy(rect(2.5, T), 6.6, 2, .7, 1.5)
    s.save(name)


# ------------------------------------------------------------------ signs of life
def candles(name="sn_candles"):
    s = Mesh(30)
    for i in range(11):
        t, r = s.rs.uniform(0, TAU), s.rs.uniform(.05, .55)
        h = s.rs.uniform(.08, .34); w = s.rs.uniform(.03, .055); p = (math.cos(t) * r, math.sin(t) * r, 0)
        s.turn(p, [(0, w * 2.1), (.015, w * 1.8), (.03, w * 1.1), (h - .02, w), (h, w * 1.1), (h + .003, w * .5)], 9, "ae_paper")
        s.turn((p[0], p[1], h), [(0, .004), (.03, .013), (.055, .009), (.1, .001)], 6, W)
    s.save(name)


def fallen_arms(name="sn_arms"):
    s = Mesh(31)
    beam(s, (-.9, 0, 0), (-.9, 0, 1.25), .06, N); beam(s, (.9, 0, 0), (.9, 0, 1.25), .06, N)
    beam(s, (-1.05, 0, 1.15), (1.05, 0, 1.15), .05, N); beam(s, (-1.05, .1, .35), (1.05, .1, .35), .04, N)
    for g in (-.9, .9): beam(s, (g, -.35, .04), (g, .35, .04), .05, N)
    for i, x in enumerate((-.65, -.3, .12, .6)):
        a, b = A3(x, .32, .02), A3(x + s.rs.uniform(-.1, .1), .02, 1.55 + s.rs.uniform(0, .5))
        beam(s, a, b, .022, N)
        if i != 2:
            d = (b - a) / np.linalg.norm(b - a)
            for g in (0, 1): beam(s, b, b + d * (.3 if g else .12), .035 - .022 * g, "ae_steel")
    for x, y, t in ((-.3, .9, .5), (.55, .75, 2.4), (1.2, .45, 1.2)):  # blades left where they fell
        d = A3(math.cos(t), math.sin(t), 0); p = A3(x, y, .03); q = A3(-d[1], d[0], 0)
        l = .85 if x < 1 else .4
        s.quad("ae_steel", [p + q * .035, p + d * l + q * .02, p + d * l - q * .02, p - q * .035], A3(0, 0, 1))
        beam(s, p - q * .14, p + q * .14, .018, G); beam(s, p, p - d * .22, .017, N)
    for x, y in ((-1.0, .6),):                                     # a split shield
        s.turn((x, y, .02), [(0, .42), (.03, .42), (.09, .2), (.14, .1), (.16, .01)], 16, N); s.turn((x, y, .1), [(0, .13), (.07, .1), (.1, .01)], 12, "ae_steel")
    s.save(name)


def stores(name="sn_stores"):
    s = Mesh(32)
    def crate(x, y, z, k, t):
        R_ = lambda u, v, w: A3(x + u * math.cos(t) - v * math.sin(t), y + u * math.sin(t) + v * math.cos(t), z + w)
        Q = [(-k, -k), (k, -k), (k, k), (-k, k)]
        for i in range(4):
            a, b = R_(*Q[i], 0), R_(*Q[(i + 1) % 4], 0)
            f = F(a[:2], b[:2]); 
            for j in range(4): s.block(f, .01, f.l - .01, z + j * k * .45 + .01, z + (j + 1) * k * .45 - .01, -.03, 0, N, .012)
            s.block(f, 0, .1, z, z + k * 1.8, 0, .03, N, .01); s.block(f, f.l - .1, f.l, z, z + k * 1.8, 0, .03, N, .01)
        for j in range(4):
            v0, v1 = -k + j * k * .5 + .01, -k + (j + 1) * k * .5 - .01
            s.quad(N, [R_(-k, v0, k * 1.8), R_(k, v0, k * 1.8), R_(k, v1, k * 1.8), R_(-k, v1, k * 1.8)], A3(0, 0, 1), (.4,) * 4)
    crate(0, 0, 0, .42, .2); crate(.05, .05, .76, .3, .7); crate(-1.0, .1, 0, .34, -.3)
    for x, y, r in ((.95, .1, .34), (1.45, .55, .3)):
        s.turn((x, y, 0), [(0, r * .82), (.1, r * .88), (.42, r), (.74, r * .88), (.84, r * .82)], 14, N)
        for z in (.12, .3, .56, .72): s.turn((x, y, z), [(-.025, r * .93 + .02), (.025, r * .93 + .02)], 14, "ae_steel") if z in (.12, .72) else s.turn((x, y, z), [(-.025, r + .012), (.025, r + .012)], 14, "ae_steel")
        s.turn((x, y, .8), [(0, r * .78), (.001, .01)], 14, N)
    for x, y in ((-.35, .75), (.3, .85), (-.05, 1.15)):
        s.turn((x, y, 0), [(0, .2), (.08, .27), (.25, .27), (.4, .16), (.44, .07), (.52, .11)], 10, "ae_paper", soft=True)
    s.save(name)


def watchtower(name="sn_watchtower"):
    """The northern watch: a drum-square keep with a stair turret, an outside stair, and one door that still opens."""
    s = Mesh(40); hw, H = 4.75, 12.9
    P = rect(hw, hw)                                               # sides: 0 = -y (stair), 1 = +x (door), 2 = +y, 3 = -x
    s.mould(P[:1] + P[1:], -1.6, [(.5, 0), (.45, 1.9)], cap=False) if False else None
    lv = [0, 4.3, 8.6, 11.9]
    for i in range(4):
        f = F(P[i], P[(i + 1) % 4]); m = f.l / 2
        if i == 1:
            s.pierced(f, 0, f.l, -1.6, 4.3, m, 1.2, -1.6, 2.1, 1.6, None, .3, .16, rise=1.6)
            for o in (1, 2):
                A = 1.2 + .34 * o
                s.pierced(f, m - A - .35, m + A + .35, -1.6, 4.0 + .28 * o, m, A, -1.6, 2.1, .24, None, .14, .08, rise=1.6 + .3 * o, d=.22 * o, key=o == 2)
                for g in (-1, 1): s.quad(L, [f(m + g * (A + .35), -1.6, .22 * o), f(m + g * (A + .35), -1.6, .22 * o - .24), f(m + g * (A + .35), 4.0 + .28 * o, .22 * o - .24), f(m + g * (A + .35), 4.0 + .28 * o, .22 * o)], f.u * g); s.column(tuple(f(m + g * (A - .14), -.1, .22 * o - .08)), 2.2, .1, 8)
        else:
            for g in (0, 1):
                u = f.l * (.25 + .5 * g)
                if (i, g) == (0, 0): s.pierced(f, 0, m, -1.6, 4.3, u, .9, .6, 2.4, .25, L, .16, .1, rise=1.2)
                else: s.pierced(f, f.l * .5 * g, f.l * .5 * (g + 1), -1.6, 4.3, u, 1.1, .3, 2.0, .3, L, .18, .1, rise=1.5); sword(s, f, u, .5, 2.3, -.3)
        for a, b in ((4.3, 8.6), (8.6, 11.9)):
            hi = a > 5
            if hi:
                for g in range(3):
                    u = f.l * (g + .5) / 3
                    s.pierced(f, f.l * g / 3, f.l * (g + 1) / 3, a, b, u, .42, a + .7, b - 1.4, .6, V, .15, .09, rise=.7)
            elif i in (1, 2):
                niche(s, f, 0, f.l * .32, a, b, f.l * .18, .55, a + .8, b - 1.5, rise=.8)
                niche(s, f, f.l * .68, f.l, a, b, f.l * .82, .55, a + .8, b - 1.5, rise=.8)
                s.quad(L, [f(f.l * .32, a), f(f.l * .68, a), f(f.l * .68, b), f(f.l * .32, b)], f.n)
                crown(s, f, m, a + 1.75, .95, 0)
            else:
                for g in range(2): s.pierced(f, m * g, m * (g + 1), a, b, m * (g + .5), .4, a + 1.1, b - 1.3, .6, V, .15, .09, rise=.7)
            s.block(f, -.1, f.l + .1, a - .12, a + .12, 0, .2, L, .05)
        for u in (.5, f.l - .5):                                   # clasping buttresses
            for z0, z1, d in ((-1.6, .9, .85), (.9, 7.4, .6), (7.4, 11.2, .36)): s.block(f, u - .55, u + .55, z0, z1, 0, d, L, .08)
            for z, d in ((.9, .9), (7.4, .66)): s.block(f, u - .62, u + .62, z - .1, z + .14, 0, d, L, .05)
        corbels(s, f, 11.75, 0, .5, .66)
        Q = grow(P, .48); q = F(Q[i], Q[(i + 1) % 4])
        s.quad(L, [q(0, 11.9), q(q.l, 11.9), q(q.l, 13.05), q(0, 13.05)], q.n)
        bk = F(Q[(i + 1) % 4], Q[i])
        s.quad(L, [bk(0, 12.9, -.55), bk(q.l, 12.9, -.55), bk(q.l, 13.05, -.55), bk(0, 13.05, -.55)], bk.n)
        s.quad(L, [q(0, 13.05), q(q.l, 13.05), q(q.l, 13.05, -.6), q(0, 13.05, -.6)], A3(0, 0, 1))
        merlons(s, q, 13.0, 0, 1.05, .95, .55, 5)
    I = rect(3.22, 3.22)                                            # the room within
    for i in range(4):
        f = F(I[(i + 1) % 4], I[i])
        if i == 1: s.pierced(f, 0, f.l, -1.6, 12.6, f.l / 2, 1.2, -1.6, 2.1, 0, None, .2, .08, rise=1.6)
        else: s.quad(L, [f(0, -1.6), f(f.l, -1.6), f(f.l, 12.6), f(0, 12.6)], f.n)
        for z in (4.3, 8.6): s.block(f, 0, f.l, z, z + .22, 0, .16, L, .04)
    c = (-4.75, 4.75)                                               # stair turret
    O = ngon(8, 1.75, c)
    s.mould(O, -1.6, [(.4, 0), (.35, 1.6), (.12, 2.0), (0, 2.05)], cap=False)
    for a, b in ((.4, 4.4), (4.4, 8.7), (8.7, 13.0), (13.0, 17.4)): s.storey(O, a, b - a, 9, .2 if b < 17 else .42, 1.6 if b < 17 else .8, V, .35, .2, .42, dent=b > 17)
    s.turn((*c, 17.4), [(0, 2.1), (.12, 2.1), (.35, 1.8), (3.0, 1.0), (6.0, .12)], 8, S, flat=True, turn=.5, g=.25)
    s.turn((*c, 23.3), [(0, .12), (.15, .24), (.36, .24), (.5, .07), (1.2, .01)], 8, G)
    n = 20                                                           # outside stair on the -y side, 7.4 long, 5.2 high
    for i in range(n):
        x1 = 4.6 - 7.4 * i / n; x0 = 4.6 - 7.4 * (i + 1) / n; z = 5.2 * (i + 1) / n
        s.cube(((x0 + x1) / 2, -5.6, (z - 1.6) / 2), ((x1 - x0) / 2 + .01, .95, (z + 1.6) / 2), L, .03)
        if i % 2 == 0: s.cube((x0 + .0, -6.45, z / 2 - .2), (.375, .17, z / 2 + 1.0), L, .05)
    s.cube((-3.75, -5.6, 1.8), (1.02, .97, 3.4), L, .06)
    s.cube((-4.65, -5.6, 5.65), (.14, .97, .5), L, .05); s.cube((-3.75, -6.45, 5.65), (1.0, .14, .5), L, .05)
    s.ivy(P, 8.6, 3, .8, 2)
    s.save(name)


def crown_gate(name="sn_crown_gate"):
    """The Gate of Arrival: two towered piers and what is left of the arch between them. Placed at 1.22."""
    s = Mesh(41); T = 2.3
    for g in (-1, 1):
        x = 7.87 * g
        P = rect(2.6, T, (x, 0))
        s.mould(P, -1.2, [(.35, 0), (.35, 1.9), (.2, 2.2), (.2, 2.6), (0, 2.8)], cap=False)
        top = 15.4 if g < 0 else 13.6
        for i in range(4):
            f = F(P[i], P[(i + 1) % 4]); m = f.l / 2
            fig = i in (0, 2)
            if fig:
                niche(s, f, 0, f.l, 1.4, 8.6, m, 1.25, 2.6, 5.9, rise=1.8)
                gablet(s, f, m, 1.9, 7.5, 1.9, .12, .1, tip=0)
            else: s.pierced(f, 0, f.l, 1.4, 8.6, m, 1.2, 2.0, 5.6, .35, L, .2, .12, rise=1.9); sword(s, f, m, 2.4, 4.4, -.35)
            for j in range(3):
                w = f.l / 3
                s.pierced(f, w * j, w * j + w, 8.6, top - 1.0, w * (j + .5), w * .3, 9.3, top - 2.6, .4, V if j == 1 else L, .12, .08, rise=.9)
            s.quad(L, [f(0, top - 1), f(f.l, top - 1), f(f.l, top), f(0, top)], f.n)
            s.block(f, -.15, f.l + .15, 8.45, 8.75, 0, .3, L, .07)
            for u in (.4, f.l - .4):
                s.block(f, u - .4, u + .4, 1.2, 8.4, 0, .3, L, .07); s.block(f, u - .32, u + .32, 8.7, top - 1.1, 0, .2, L, .06)
            corbels(s, f, top - .4, 0, .35, .7)
        s.mould(P, top - .25, [(.35, 0), (.42, .12), (.42, .32), (0, .45)])
        if g < 0:
            for u in rect(2.3, T - .3, (x, 0)): s.pinnacle((*u, top + .1), .85)
            s.turn((x, 0, top), [(0, 2.0), (.3, 2.0), (.5, 1.75), (4.4, .15)], 8, S, flat=True, turn=.5, g=.25); s.turn((x, 0, top + 4.3), [(0, .15), (.2, .3), (.5, .3), (.7, .08), (1.4, .01)], 8, G)
        else:
            Q = rect(2.4, T - .15, (x, 0))
            for i in range(4): vc.crumble(s, F(Q[i], Q[(i + 1) % 4]), 0, F(Q[i], Q[(i + 1) % 4]).l, top + .15, (2.2, .8, 1.4, 2.8)[i], .6)
        P2 = rect(1.72, 1.4, (11.97 * g, 0))                      # shoulder walls into the cliff
        s.mould(P2, -1.2, [(.3, 0), (.3, 1.9), (0, 2.2)], cap=False)
        for i in range(4):
            f = F(P2[i], P2[(i + 1) % 4])
            s.pierced(f, 0, f.l, 1.0, 7.4, f.l / 2, f.l * .28, 1.9, 4.6, .3, L, .15, .1, rise=1.3)
            corbels(s, f, 7.2, 0, .22, .6); merlons(s, f, 7.35, .2, .85, .8, .5)
        s.quad(L, [A3(*p, 7.4) for p in P2], A3(0, 0, 1))
    op = (0, 5.16, 8.8, 8.6)
    masonry(s, -5.6, 5.6, 9.0, lambda u: 18.2 - max(0, u + 5.0) * .55 if u < -1.35 else (13.0 + (u - 3.6) * 1.6 if u > 3.6 else -1), 1.35, op, .7)
    ring(s, *op, 1.35, .5, .75, .16); ring(s, *op, 1.35, .29, .75, .16, right=True)
    s.save(name)


JOBS = {"watchtower": watchtower, "crown_gate": crown_gate, "curtain": lambda: (curtain("sn_curtain", False, 1), curtain("sn_curtain_b", True, 2), curtain_broken("sn_curtain_broken")),
        "towers": lambda: (tower("sn_tower_5x8b", 2.4, 8.0, "b", 3), tower("sn_tower_5x8c", 2.4, 8.4, "c", 4), tower("sn_tower_5x10f", 2.42, 10.0, "f", 5)),
        "towers2": lambda: (tower("sn_tower_4x14c", 1.85, 14.4, "c", 6), tower("sn_tower_6x12b", 2.9, 12.4, "b", 7)),
        "arch": lambda: (arch(), road_gate()), "portal": portal, "court": lambda: (ruin_arch(), pier()), "terrace": terrace, "colonnade": colonnade,
        "arcade": lambda: (arcade(), arcade("sn_arcade_broken", True), colonnade()), "aqueduct": lambda: (aqueduct(), aqueduct("sn_aqueduct_broken", True)),
        "pillar": lambda: (pillar("sn_pillar_a"), pillar("sn_pillar_c", True, 21), span(), span("sn_span_broken", True)),
        "life": lambda: (candles(), fallen_arms(), stores())}
if __name__ == "__main__":
    for j in sys.argv[sys.argv.index("--") + 1].split(","): JOBS[j]()
