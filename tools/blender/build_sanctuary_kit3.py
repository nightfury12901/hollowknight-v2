"""Sanctuary monument kit 3: hero architecture and puzzle artefacts (Phase 4 visual pass).

Run:  blender -b --factory-startup --python build_sanctuary_kit3.py -- <out_dir> [jobs]
Jobs: portal, relief, ring, watcher, stele

Pieces (all face +Y in Blender = -Z in Godot, origin at ground centre):
  grand_portal     A walk-through Order portal: three recessed pointed orders with colonnettes,
                   voussoirs, gold keystones, statue niches, a carved frieze with the seven-blade
                   mark, a gable, and thin turquoise rune channels. Opening 6 m wide, 5 m to springing.
  relief_wall      An 8 x 4.6 m carved mural: six founders in low relief and the vacant seventh place
                   (an empty plinth ringed in gold), under a frieze of blades and a rune band.
  mechanism_ring   The turntable a founder statue stands on: a bronze toothed ring around a carved
                   compass disc with eight rune inlays (surface "k3_rune", lit by the game).
  watcher_stone    A carved stele with a bronze eye socket and rune channels (woods shrine puzzle).
  order_stele      A tall inscribed marker stele with a bronze cap and rune band.

Materials reuse kit 2 names so the game's palette remap applies; "k3_rune" is the emissive inlay.
"""
import importlib.util
import math
import os
import random
import sys

import bpy
from mathutils import Matrix, Vector

os.environ["SANCTUARY_KIT_IMPORT"] = "1"
_spec = importlib.util.spec_from_file_location("kit1", os.path.join(os.path.dirname(os.path.abspath(__file__)), "build_sanctuary_monuments.py"))
kit1 = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(kit1)
MB, material, reset, export, figure, sword = kit1.MB, kit1.material, kit1.reset, kit1.export, kit1.figure, kit1.sword


def mats():
    return {
        "stone": material("k2_stone", "#a39b8c", 0.92),
        "pale": material("k2_bone", "#c4baa4", 0.9),
        "dark": material("k2_joint", "#3c3833", 0.95),
        "slate": material("k2_slate", "#5c6068", 0.92),
        "bronze": material("k2_bronze", "#a87a38", 0.45, 0.75),
        "verd": material("bronze_old", "#9a7038", 0.6, 0.5),
        "steel": material("k2_steel", "#9aa0a8", 0.4, 0.65),
        "gold": material("k2_gold", "#ffd27a", 0.3, 0.0, "#ffc65a", 1.6),
        "rune": material("k3_rune", "#38d0c0", 0.3, 0.0, "#2ad8c8", 2.2),
    }


def blade_mark(mb, centre, mat, scale=1.0, y_face=1.0):
    """The Order's mark (seven fanned blades) proud of a +Y face."""
    for i in range(7):
        a = math.radians(-45 + i * 15)
        p = Vector(centre) + Vector((math.sin(a) * 0.35 * scale, 0.0, math.cos(a) * 0.35 * scale))
        mb.box((0.07 * scale, 0.08, 0.5 * scale), p, mat, rot=(0, math.degrees(a), 0))


def pointed_arc(mb, span, spring, y0, y1, width, mats_cycle, n=11, key_mat=None):
    """Voussoirs of an equilateral pointed arch: span between x=-span/2..span/2, springing at z=spring,
    occupying y0..y1. Each side is an arc of radius=span centred on the opposite springing point."""
    depth = y1 - y0
    yc = (y0 + y1) / 2
    r = span
    for side in (-1, 1):
        cx = -side * span / 2          # centre on the opposite side
        for i in range(n):
            th0 = math.radians(60.0 * i / n)
            th1 = math.radians(60.0 * (i + 1) / n)
            thm = (th0 + th1) / 2
            rm = r + width / 2
            x = cx + side * rm * math.cos(thm)
            z = spring + rm * math.sin(thm)
            length = rm * (th1 - th0) + 0.03
            mat = mats_cycle[i % len(mats_cycle)]
            if key_mat is not None and i == n - 1:
                mat = key_mat
            mb.box((width, depth, length), (x, yc, z), mat, rot=(0, side * math.degrees(thm) * -1, 0))


def portal(out):
    reset()
    m = mats()
    mb = MB()
    spring = 5.0
    D = 1.6                                    # half depth of the wall
    orders = [(8.6, 1.05, D), (7.3, 0.45, 1.05), (6.0, -D, 0.45)]   # (span, y0, y1) outermost first (front +Y)
    top = 13.6
    # Piers: solid masonry each side, with a moulded plinth and courses.
    for side in (-1, 1):
        x0, x1 = 4.85, 7.4          # solid pier outside the widest order; the orders step in from here
        cx = side * (x0 + x1) / 2
        mb.box((x1 - x0, 2 * D, top), (cx, 0, top / 2), m["stone"])
        mb.box((x1 - x0 + 0.5, 2 * D + 0.5, 0.9), (cx, 0, 0.45), m["slate"])
        mb.box((x1 - x0 + 0.3, 2 * D + 0.3, 0.35), (cx, 0, 1.05), m["pale"])
        z = 2.4
        while z < top - 1:
            mb.box((x1 - x0 + 0.04, 2 * D + 0.04, 0.08), (cx, 0, z), m["dark"])
            z += 1.6
        # Statue niche on the front face, with a founder in it and a gold halo ring behind the head.
        nx = side * 5.6
        mb.box((1.7, 0.5, 4.4), (nx, D - 0.05, 3.6), m["dark"])
        mb.box((2.1, 0.7, 0.35), (nx, D + 0.05, 1.3), m["pale"])          # niche sill
        mb.prism([(-1.05, 0), (1.05, 0), (0, 0.9)], 0.7, (nx, D + 0.05, 5.95), m["pale"])   # niche hood
        mb.torus(0.55, 0.05, (nx, D + 0.15, 4.9), m["gold"], rot=(90, 0, 0), segs=20, sides=5)
        # Rune channel up the inner arris of each pier (both faces).
        for yf in (D + 0.02, -D - 0.02):
            mb.box((0.07, 0.04, spring - 0.6), (side * 3.25, yf, spring / 2 + 0.2), m["rune"])
    # Recessed orders: colonnettes in the jambs, voussoirs above.
    for k, (span, y0, y1) in enumerate(orders):
        cyc = [m["pale"], m["stone"]] if k != 1 else [m["dark"], m["pale"]]
        pointed_arc(mb, span, spring, y0, y1, 0.55, cyc, 13, m["gold"] if k == 0 else None)
        if k < 2:
            for side in (-1, 1):
                x = side * (span / 2 + 0.05)
                mb.lathe([(0.24, 0), (0.24, spring - 0.5)], (x, (y0 + y1) / 2, 0.9), m["pale"], 12)
                mb.lathe([(0.24, 0), (0.38, 0.35), (0.42, 0.5)], (x, (y0 + y1) / 2, spring - 0.1 + 0.0), m["bronze"], 12)
    # Each order: jamb masonry from its opening edge out to the pier, and spandrel slices above its
    # arc, both only within its own depth layer, so the orders read as recessed steps.
    edge = 4.85
    for k, (span, y0, y1) in enumerate(orders):
        yc = (y0 + y1) / 2
        dy = y1 - y0
        for side in (-1, 1):
            w = edge - span / 2
            if w > 0.01:
                mb.box((w, dy, spring + 0.9), (side * (span / 2 + w / 2), yc, (spring + 0.9) / 2), m["stone"])
        for i in range(24):
            x = -edge + (i + 0.5) * (2 * edge) / 24
            u = abs(x)
            if u <= span / 2:
                h = spring + math.sqrt(max(0.0, span ** 2 - (u + span / 2) ** 2)) + 0.55
            else:
                h = spring + 0.9
            hh = top - h
            if hh > 0.05:
                mb.box(((2 * edge) / 24 + 0.02, dy, hh), (x, yc, h + hh / 2), m["stone"])
    # Frieze: carved band with the seven-blade mark and a rune line, then a cornice and a gable.
    mb.box((15.4, 2 * D + 0.4, 1.6), (0, 0, top + 0.8), m["pale"])
    mb.box((15.0, 0.1, 0.08), (0, D + 0.25, top + 0.25), m["rune"])
    for x in (-5.0, -2.5, 2.5, 5.0):
        blade_mark(mb, (x, D + 0.24, top + 0.85), m["dark"], 0.85)
    mb.ball(0.7, (0, D + 0.2, top + 0.85), m["gold"], scale=(1, 0.3, 1), segs=16, rings=8)
    mb.box((16.0, 2 * D + 0.8, 0.5), (0, 0, top + 1.85), m["slate"])
    mb.prism([(-7.6, 0), (7.6, 0), (0, 3.2)], 2 * D, (0, 0, top + 2.1), m["stone"])
    mb.prism([(-6.2, 0), (6.2, 0), (0, 2.5)], 0.3, (0, D + 0.1, top + 2.3), m["dark"])
    blade_mark(mb, (0, D + 0.3, top + 3.2), m["gold"], 1.3)
    mb.ball(0.45, (0, 0, top + 5.55), m["bronze"], segs=12, rings=8)
    # Acroteria: small bronze finials at the gable ends.
    for side in (-1, 1):
        mb.lathe([(0.35, 0), (0.25, 0.6), (0.05, 1.3)], (side * 7.4, 0, top + 2.1), m["bronze"], 10)
    obs = [mb.build("Portal")]
    # The two niche founders, built and placed as separate objects so each faces out of its niche.
    for side in (-1, 1):
        f = MB()
        figure(f, 3.4, m["pale"], m["dark"], "planted")
        ob = f.build("NicheFounder")
        ob.location = (side * 5.6, D - 0.1, 1.48)
        obs.append(ob)
    export(os.path.join(out, "grand_portal.glb"), obs)


def relief(out):
    reset()
    m = mats()
    mb = MB()
    W, H, T = 8.0, 4.6, 0.7
    mb.box((W, T, H), (0, 0, H / 2), m["dark"])                       # recessed field
    mb.box((W + 0.6, T + 0.2, 0.4), (0, 0, 0.2), m["pale"])           # base moulding
    mb.box((W + 0.6, T + 0.3, 0.5), (0, 0, H + 0.25), m["pale"])      # top moulding
    for side in (-1, 1):
        mb.box((0.35, T + 0.2, H), (side * (W / 2 + 0.12), 0, H / 2), m["pale"])
    # Frieze strip: blades, and a rune band.
    mb.box((W - 0.2, 0.12, 0.06), (0, T / 2 + 0.05, H - 0.15), m["rune"])
    for i in range(7):
        x = -W / 2 + 0.6 + i * (W - 1.2) / 6
        mb.box((0.08, 0.1, 0.55), (x, T / 2 + 0.04, H - 0.55), m["bronze"])
        mb.box((0.3, 0.1, 0.06), (x, T / 2 + 0.04, H - 0.78), m["bronze"])
    # Ground line and inscription recess.
    mb.box((W - 0.4, 0.15, 0.1), (0, T / 2 + 0.05, 0.62), m["stone"])
    mb.box((W * 0.6, 0.06, 0.28), (0, T / 2 + 0.02, 0.36), m["slate"])
    obs = []
    # Six founders in low relief: real figures flattened to 22 % depth, set into the field.
    poses = ["planted", "raised", "planted", "lowered", "raised", "planted"]
    slots = [-W / 2 + 0.75 + i * (W - 1.5) / 6 for i in range(7)]
    for i in range(6):
        f = MB()
        figure(f, 3.1, m["stone"], m["dark"], poses[i] if poses[i] in ("planted", "raised", "kneel") else "planted")
        ob = f.build("ReliefFigure")
        ob.location = (slots[i], T / 2 - 0.05, 0.62)
        ob.scale = (0.8, 0.22, 0.95)
        obs.append(ob)
    # The vacant seventh place: an empty plinth and a gold ring where a figure should stand.
    x7 = slots[6]
    mb.box((0.9, 0.3, 0.35), (x7, T / 2 + 0.1, 0.8), m["pale"])
    mb.torus(0.55, 0.05, (x7, T / 2 + 0.12, 2.3), m["gold"], rot=(90, 0, 0), segs=24, sides=5)
    obs.insert(0, mb.build("Relief"))
    export(os.path.join(out, "relief_wall.glb"), obs)


def ring(out):
    reset()
    m = mats()
    mb = MB()
    # Bronze toothed ring (outer radius 2.55) around a carved compass disc (radius 2.05).
    mb.lathe([(2.05, 0), (2.5, 0), (2.5, 0.16), (2.05, 0.16)], (0, 0, 0), m["bronze"], 48, smooth=False)
    for i in range(48):
        a = 2 * math.pi * i / 48
        mb.box((0.16, 0.12, 0.14), (math.cos(a) * 2.56, math.sin(a) * 2.56, 0.07), m["bronze"], rot=(0, 0, math.degrees(a)))
    mb.lathe([(2.05, 0), (2.05, 0.1)], (0, 0, 0), m["slate"], 32)
    for i in range(8):
        a = 2 * math.pi * i / 8 + math.pi / 2
        L = 0.9 if i % 2 == 0 else 0.6
        mb.box((L, 0.1, 0.04), (math.cos(a) * 1.55, math.sin(a) * 1.55, 0.12), m["rune"], rot=(0, 0, math.degrees(a)))
        mb.ball(0.08, (math.cos(a) * 2.25, math.sin(a) * 2.25, 0.18), m["pale"], segs=8, rings=4)
    mb.torus(1.98, 0.04, (0, 0, 0.12), m["dark"], segs=40, sides=4)
    export(os.path.join(out, "mechanism_ring.glb"), [mb.build("Ring")])


def watcher(out):
    reset()
    m = mats()
    mb = MB()
    mb.box((1.4, 1.1, 0.4), (0, 0, 0.2), m["slate"])
    mb.box((1.1, 0.8, 2.3), (0, 0, 1.55), m["pale"])
    mb.prism([(-0.55, 0), (0.55, 0), (0.0, 0.6)], 0.8, (0, 0, 2.7), m["pale"])
    for z in (0.75, 2.55):
        mb.box((1.18, 0.88, 0.1), (0, 0, z), m["dark"])
    # Eye socket on the front (+Y): a bronze ring the game's eye sits in.
    mb.torus(0.32, 0.06, (0, 0.41, 1.8), m["bronze"], rot=(90, 0, 0), segs=20, sides=5)
    for side in (-1, 1):
        mb.box((0.05, 0.04, 1.2), (side * 0.38, 0.41, 1.4), m["rune"])
    mb.box((0.5, 0.04, 0.05), (0, 0.41, 1.15), m["rune"])
    export(os.path.join(out, "watcher_stone.glb"), [mb.build("Watcher")])


def stele(out):
    reset()
    m = mats()
    mb = MB()
    mb.box((1.6, 1.2, 0.5), (0, 0, 0.25), m["slate"])
    mb.box((1.2, 0.7, 4.2), (0, 0, 2.6), m["stone"])
    mb.prism([(-0.65, 0), (0.65, 0), (0.0, 0.9)], 0.76, (0, 0, 4.7), m["bronze"])
    mb.box((1.0, 0.06, 2.4), (0, 0.36, 2.6), m["dark"])
    for i in range(7):
        mb.box((0.8, 0.07, 0.06), (0, 0.38, 1.6 + i * 0.32), m["pale"])
    mb.box((1.22, 0.74, 0.1), (0, 0, 4.0), m["rune"])
    blade_mark(mb, (0, 0.38, 4.3), m["gold"], 0.5)
    export(os.path.join(out, "order_stele.glb"), [mb.build("Stele")])


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    out = argv[0] if argv else os.path.join(os.getcwd(), "assets", "environments", "sanctuary_monuments")
    os.makedirs(out, exist_ok=True)
    only = argv[1].split(",") if len(argv) > 1 else None
    jobs = {"portal": lambda: portal(out), "relief": lambda: relief(out), "ring": lambda: ring(out),
            "watcher": lambda: watcher(out), "stele": lambda: stele(out)}
    for k, f in jobs.items():
        if only is None or k in only:
            f()
    print("SANCTUARY_KIT3_DONE", out)


main()
