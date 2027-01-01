"""Every blow, voice, step and place in the game, cut from recordings and from nothing else:
  python tools/audio/prepare_recorded.py <folder with the unpacked recordings> [blows|steps|beds]
Writes assets/audio/recorded. Sources: Sonniss GDC 2026 Game Audio Bundle (free inside a game, not to be passed on: the folder is
git-ignored) and Kenney's Impact Sounds (CC0). Nothing here is made by sums, and nothing made is laid under it.
A sound keeps the loudness of the one it replaced, so the balance of the fights stays where it was."""
import sys, os, glob, subprocess, wave
import numpy as np
from scipy.signal import butter, sosfilt
SR = 44100
SRC = sys.argv[1]; ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."); OUT = os.path.join(ROOT, "assets/audio/recorded"); OLD = os.path.join(ROOT, "assets/audio/combat")
_c = {}
def read(k, a=0.0, n=None, ch=1):
    key = (k, ch)
    if key not in _c:
        p = sorted(glob.glob(os.path.join(SRC, "*" + k + "*"))); assert p, k
        x = np.frombuffer(subprocess.run(["ffmpeg", "-v", "error", "-i", p[0], "-ac", str(ch), "-ar", str(SR), "-f", "f32le", "-"], capture_output=True).stdout, np.float32).astype(float)
        _c[key] = x.reshape(-1, ch) if ch > 1 else x
    x = _c[key]; i = int(a * SR); return x[i:i + int(n * SR)] if n else x[i:]
def unit(x):      # its loudest tenth of a second is 1
    h = max(1, min(len(x), SR // 10)); c = np.cumsum(np.r_[0, x * x]); return x / np.sqrt(max((c[h:] - c[:-h]).max() / h, 1e-12))
def start(x, k=.1):
    e = np.abs(x); i = int(np.argmax(e > e.max() * k)); return x[max(0, i - int(.003 * SR)):]
def fade(x, a=.002, d=.08):
    x = x.copy(); n = max(1, min(int(a * SR), len(x))); m = max(1, min(int(d * SR), len(x))); x[:n] *= np.linspace(0, 1, n); x[-m:] *= np.linspace(1, 0, m) ** 1.5; return x
def P(x, k): return np.interp(np.arange(0, len(x) - 1, k), np.arange(len(x)), x)      # higher and shorter with k > 1
def lp(x, f): return sosfilt(butter(2, f, "low", fs=SR, output="sos"), x)
def hp(x, f): return sosfilt(butter(2, f, "high", fs=SR, output="sos"), x)
def mix(*parts):      # (sound, gain, at)
    n = max(int(a * SR) + len(x) for x, _, a in parts); y = np.zeros(n)
    for x, g, a in parts: i = int(a * SR); y[i:i + len(x)] += unit(x) * g
    return y
def old_level(name):
    r = []
    for p in glob.glob(os.path.join(OLD, name + "_[0-9].wav")):
        with wave.open(p) as w: x = np.frombuffer(w.readframes(w.getnframes()), "<i2") / 32768
        h = min(len(x), SR // 10); c = np.cumsum(np.r_[0, x * x]); r.append(np.sqrt((c[h:] - c[:-h]).max() / h))
    return float(np.mean(r)) if r else None
done = {}
def save(name, takes, level=None, most=3.0, d=.12, a=.002):
    for p in glob.glob(os.path.join(OUT, name + "_[0-9].wav")): os.remove(p)
    lv = level or old_level(name) or .22
    for i, x in enumerate(takes):
        x = unit(fade(x[:int(most * SR)], a, d)) * lv; top = np.abs(x).max()
        if top > .9: x = np.where(np.abs(x) > .6, np.sign(x) * (.6 + .38 * np.tanh((np.abs(x) - .6) / .38)), x)      # only the very tips give way
        with wave.open(os.path.join(OUT, "%s_%d.wav" % (name, i)), "wb") as w:
            w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((np.clip(x, -1, 1) * 32700).astype("<i2").tobytes())
    done[name] = len(takes)

def K(kind, i, k=1.0): return P(read("impact%s_%03d" % (kind, i % 5)), k)
SW = [.08, 3.06, 6.10, 9.12, 12.12, 15.12, 18.12, 21.06, 24.08, 27.06, 30.04, 33.10, 36.04, 39.10, 42.12, 45.04]
def swing_hit(i):      # one swing of a heavy weapon into a body: (the air before it, the blow)
    x = read("SWING_IMPACTS", max(0, SW[i % len(SW)] - .25), 1.1); e = np.convolve(np.abs(x), np.ones(220) / 220, "same"); rise = e[400:] - e[:-400]
    p = int(np.argmax(rise)) + 150; return fade(x[:p], .03, .035), x[max(0, p):]
def air(i, k=1.0, lead=None):      # lead: seconds to its loudest, as long as the arm takes to arrive
    x = P(swing_hit(i)[0], k); e = int(np.argmax(np.convolve(np.abs(x), np.ones(900) / 900, "same"))); return x if lead is None else fade(x[max(0, e - int(lead * SR)):], .03, .03)
def thud(i, k=1.0): return P(swing_hit(i)[1], k)
def punch(i, k=1.0): return P(start(read("4_x_Punch", [.16, 1.14, 2.18, 3.20][i % 4], .6)), k)
def steel(k=1.0):
    x = read("METAL_SWING_HIT"); p = int(np.argmax(np.abs(x))); return P(x[max(0, p - 200):], k)
def edge(i, k=1.0): return P(read("Sword_Slide_Cuts", [.12, 2.24, 4.32, 6.32, 8.46, 10.80][i % 6], .6), k)
def stick(i, k=1.0): return P(start(read("Spear_And_Stick", [.62, 1.30, 1.96, 4.36, 5.02, 5.78, 6.44, 8.56, 9.32, 10.24][i % 10], .42)), k)
def buckler(i, k=1.0): return P(start(read("Metal_Shield_Spin", [.58, 12.80, 24.88, 25.46, 33.62][i % 5], .5)), k)
def rattle(n=1.2, k=1.0, a=1.3): return P(read("Metal_Shield_Spin", a, n * k), k)
def door(i, k=1.0): return P(read("Wooden_Hit__Dark", [2.24, 13.28, 20.84, 37.48][i % 4], 1.1), k)
def knock(k=1.0): return P(read("Wooden_Hit__Dark", 4.24, .8), k)
def boom(i, k=1.0, n=1.6): return P(start(read(["Booms_Vol2_011", "Booms_Vol2_075", "Booms_Vol2_214"][i % 3])), k)[:int(n * SR)]
def breath(i, k=1.0): return P(read("Panting_Male", [0.0, 1.16, 2.48, 3.88, 5.40, 6.80][i % 6], .46), k)
def yell(k=1.0): return P(start(read("Active_Yell")), k)
def gasp(k=1.0): return P(start(read("Gasp_Vocal")), k)
def orc(a=0.0, n=2.5, k=1.0): return P(read("Orc_Male", .05 + a, n * k), k)
def wolf(a=0.0, n=2.0, k=1.0): return P(read("Werewolf_Growl", .17 + a, n * k), k)
def dying(a=0.0, n=3.0, k=1.0): return P(read("Flutter_Death", a, n * k), k)
def beast(a=.2, n=3.0, k=1.0): return P(read("Large_Herbivore", a, n * k), k)
def rex(a=0.0, n=3.0, k=1.0): return P(start(read("T_Rex"))[int(a * SR):int((a + n * k) * SR)], k)
def grit(n, k=1.0): x = read("Cladding_Scratch", .04, 1.3); return P(np.tile(fade(x, .05, .05), 4), k)[:int(n * SR)]
def box(a, n, k=1.0): return P(read("Large_Metal_Box", a, n * k), k)
def links(a=.24, n=1.0, k=1.0): return P(read("Carabiner", a, n * k), k)
def helm(x): return mix((lp(x, 1500), 1.0, 0), (x, .25, 0))

def blows():
    save("hit_flesh", [lp(mix((punch(i), 1, 0), (thud(2 * i), .8, .002), (lp(P(read("Hit_Blood_Spill"), .9 + .08 * i), 5000), .28, .012)), 6500) for i in range(4)])
    save("hit_metal", [mix((steel(1.0), 1, 0), (thud(1), .6, 0)), mix((K("Plate_heavy", 1), .8, 0), (steel(1.12), .7, 0), (thud(4), .6, 0)), mix((steel(.94), 1, 0), (K("Metal_heavy", 2, .9), .4, 0), (punch(1), .5, 0)),
        mix((P(start(read("Metal_Old_File")), .85), .8, 0), (steel(1.05), .7, 0), (thud(6), .6, 0))], most=1.4, d=.5)
    save("hit_metal_heavy", [mix((steel(k), 1, 0), (door(i, 1.3), .7, 0), (thud(i * 3, .8), .8, 0), (K("Plate_heavy", i, .75), .5, .004)) for i, k in enumerate((.80, .74, .87))], most=1.8, d=.7)
    save("hit_stone", [mix((K("Mining", i), 1, 0), (thud(5 + i, .9), .7, 0), (P(read("Concrete_MetalPipe", .03), .8 + .1 * i), .35, .005)) for i in range(4)], most=.9, d=.2)
    save("hit_wood", [mix((stick(i), 1, 0), (K("Wood_heavy", i, .9), .7, 0), (thud(9 + i), .4, 0)) for i in range(4)])
    save("hit_spirit", [mix((P(read("Whoosh_Glass", .9, 1.2), .8 + .1 * i), .6, 0), (thud(2 + i, .8), 1, 0)) for i in range(3)], .16, 1.0, .5)
    save("parry", [mix((steel(k), 1, 0), (edge(i, 1.0), .5, .01), (K("Metal_medium", i), .5, 0), (thud(i), .35, 0)) for i, k in enumerate((1.28, 1.20, 1.36, 1.24))], most=1.5, d=.8)
    save("guard", [mix((buckler(i), 1, 0), (K("Plate_medium", i, .85), .6, 0), (thud(7 + i), .8, 0)) for i in range(4)], most=.7, d=.3)
    save("swing_light", [air(i, k, .11) for i, k in ((0, 1.25), (3, 1.3), (7, 1.2), (11, 1.35))]); save("swing_heavy", [air(i, k, .21) for i, k in ((1, .95), (5, .9), (9, 1.0), (12, .92))]); save("whoosh_heavy", [air(8, .8), air(13, .85)])
    save("axe_swing", [mix((air(i, .66, .33), 1, 0), (P(read("Wind__Rush", .06, .9), 1.1), .35, 0)) for i in (2, 6, 10)], d=.2)
    save("sword_draw", [mix((edge(4, .8), 1, 0), (read("SWING_SCRAPE", 0, .7), .5, .1))], d=.3); save("blade_grind", [mix((grit(1.2, 1.2), 1, 0), (edge(1, .7), .5, .2), (edge(3, .7), .5, .7))], d=.3)
    save("iron_step", [mix((K("Plate_medium", i, .6), .7, .01), (thud(3 * i, .7), 1, 0), (links(.3 + .5 * i, .3), .12, .04)) for i in range(3)], most=.6, d=.25)
    save("giant_step", [mix((door(i, .9), 1, 0), (lp(boom(1, .8, .8), 300), .9, 0), (K("Mining", i, .6), .3, .01)) for i in range(3)], .22, .9, .5)
    save("dragon_step", [mix((door(i, .75), 1, 0), (lp(boom(1, .7, .9), 260), 1, 0), (grit(.4, .7), .15, .05)) for i in range(3)], most=1.0, d=.5)
    save("slam", [mix((boom(i, 1, 1.5), 1, 0), (door(i), .8, 0), (P(read("Woosh_Debris", .3, 1.4), .9), .4, .03), (K("Mining", i, .6), .5, 0)) for i in range(3)], most=1.7, d=.9)
    save("dragon_land", [mix((boom(1, .85, 2.0), 1, 0), (door(1, .7), .9, 0), (grit(.9, .6), .25, .1))], most=2.2, d=1.2); save("wall_fall", [mix((boom(0, 1, 2.4), .8, 0), (P(read("Woosh_Debris", .3, 1.8), .7), .8, 0), *[(K("Mining", i, .6 + .07 * i), .6 - .05 * i, .12 + .19 * i) for i in range(9)])], most=3.0, d=1.2)
    save("gate_bang", [mix((read("Metal_Bangs", a, 1.7), 1, 0), (door(i), .6, .05)) for i, a in enumerate((36.82, 18.48))], most=1.8, d=.8)
    save("body_fall", [mix((knock(.9), 1, 0), (punch(0, .7), .8, 0), (read("ClothMovement24", .1, .9), .18, 0), (K("Plate_light", 2, .8), .25, .12))], most=1.3, d=.5); save("death", [mix((knock(.8), 1, .1), (read("ClothMovement29", .05, 1.1), .3, 0), (thud(3, .7), .7, .12))], .18, 1.3, .5)
    save("plate_break", [mix((steel(.9 + .1 * i), .8, 0), (K("Plate_heavy", i + 2, .8), 1, 0), (rattle(.7, 1.1, 2.0), .35, .1)) for i in range(2)], most=1.3, d=.5); save("plate_fall", [mix((buckler(0, .9), 1, 0), (rattle(1.3, 1.0, a), .6, .15)) for a in (2.6, 17.4)], most=1.6, d=.6)
    save("stone_rip", [mix((grit(1.0, .6), .9, 0), (box(6, 1.0, 2.5), .6, 0), (K("Mining", 1, .6), 1, .8), (door(2, .8), .9, .8))], most=1.7, d=.6); save("stone_shift", [mix((box(a, 1.7, 2.2), 1, 0), (grit(1.5, .5), .35, .05)) for a in (4, 15)], .17, 1.7, .6, .1)
    save("root_creak", [P(read("ice_drift", a, .8), .5) for a in (12, 21, 30)], .15, 1.6, .5, .1); save("root_burst", [mix((door(i), .8, 0), (K("Wood_heavy", i, .7), .9, 0), *[(stick(i * 3 + j, .8 + .12 * j), .55 - .07 * j, .03 + .075 * j) for j in range(6)], (grit(.6, .8), .2, .05)) for i in range(3)], .22, 1.2, .5)
    save("timber_break", [mix((K("Wood_heavy", i, .6), 1, 0), (knock(1.1), .8, 0), *[(stick(i * 2 + j, .9 + .1 * j), .7 - .09 * j, .02 + .06 * j) for j in range(7)]) for i in range(2)], most=1.3, d=.5)
    save("core_hit", [mix((thud(i, .7), 1, 0), (K("Bell_heavy", i, .7), .45, 0), (lp(read("Hit_Blood_Spill"), 3000), .5, .01)) for i in range(3)], .22, 1.2, .6); save("flesh_tear", [mix((read("Gore_Designed", 0, 1.1), 1, 0), (read("Hit_Blood_Spill"), .5, .15))], d=.4)
    save("chain_haul", [mix(*[(K("Metal_light", i + j, .7 + .05 * j), .8, .11 * j) for j in range(6)], (links(.3 + i, 1.0, .7), .5, 0), (rattle(.8, .8, 3.0), .3, 0)) for i in range(2)], most=1.3, d=.4); save("chain_drag", [mix((rattle(1.3, .8, a), .8, 0), (links(.6, 1.2, .7), .4, 0), (grit(1.2, .8), .25, 0)) for a in (14.0, 28.0)], most=1.4, d=.4)
    save("chain_snap", [mix((steel(1.1), 1, 0), (K("Metal_heavy", 0), .8, 0), *[(K("Metal_light", j, .8 + .07 * j), .5 - .05 * j, .12 + .09 * j) for j in range(7)])], most=1.4, d=.5)
    save("staff_ground", [mix((knock(1.2), 1, 0), (K("Mining", 0, .8), .7, 0), (K("Bell_heavy", 1, .9), .2, 0))], most=1.1, d=.5); save("staff_catch", [mix((stick(3), 1, 0), (punch(2, 1.3), .5, 0))]); save("staff_ward", [mix((stick(i + 4, 1.1), .8, 0), (buckler(i + 1, 1.1), .8, 0), (edge(i + 2), .3, .01)) for i in range(3)], most=.8, d=.3)
    save("toll", [read("In_Church_Tower", 1.6, 5.5)], most=5.5, d=3.0, a=.002); save("far_bell", [lp(read("In_Church_Tower", a, 6), 1500) for a in (1.6, 2.85)], .22, 6, 3.0)
    L = read("Magic_Light_Spell"); save("light_loose", [mix((air(4 + i, 1.1), .8, 0), (P(L[:int(.9 * SR)], 1.1 + .1 * i), .5, 0)) for i in range(2)], most=.9, d=.5); save("light_land", [mix((thud(8), 1, 0), (P(L[:SR], .9), .5, 0), (door(1, 1.2), .5, 0))], most=1.1, d=.6)
    save("kindle", [read("Whoosh_Fire_Deep", .25, 1.3)], d=.6, a=.08); save("candle_out", [mix((breath(0, 1.2), .8, 0), (read("Wind__Rush", .1, .5), .4, .05))], d=.3, a=.03)
    save("glide", [P(read("Wind__Rush", .05), .8)], d=.5, a=.08); save("wind_rush", [P(read("Wind__Rush", .05), k) for k in (.7, .85)], .2, 1.5, .6, .1); save("wind", [P(read("Wind__Rush", .05), .75)], .2, 1.5, .6, .1)
    save("wing_beat", [mix((P(read("Flip_Cloth", .05, .6), .5), .7, 0), (air(i * 3, .55), 1, .05)) for i in range(3)], most=.9, d=.3, a=.02); save("bow", [mix((read("WHIP_Snap", .16, .25), .35, 0), (stick(4, 1.4), .5, 0), (air(0, 1.6), .6, .02)) for _ in range(1)], .14, .4, .15)
    E = "evil_presence"; save("void", [mix((P(read(E, a, .9), .9), 1, 0), (air(5, .7), .6, .1)) for a in (4.0, 11.0, 19.0)], .18, 1.0, .5, .1); save("void_tear", [mix((read("Whoosh_Fire_Deep", .2, 1.8), .7, 0), (P(read(E, 8, 1.6), .8), .8, 0), (grit(1.0, .7), .25, .3))], most=2.2, d=.8, a=.05)
    save("void_drain", [P(read(E, 22, 3.0), .9)], most=3.3, d=1.5, a=.3); save("severance", [mix((read("Sword_Slice_Special", .2, 1.7), .8, 0), (boom(2, .9, 1.8), 1, .12), (edge(0, .6), .3, 0))], .24, 1.9, 1.0)
    # the two warnings: steel coming off a shoulder for gold, something heavy drawn back for red
    save("tell", [hp(edge(i, 1.15), 1500)[:int(.38 * SR)] for i in (0, 2, 3)], .07, .4, .2); save("tell_gold", [hp(edge(i, 1.15), 1500)[:int(.38 * SR)] for i in (0, 2, 3)], .07, .4, .2); save("tell_red", [mix((lp(rattle(.5, .6, 4.0), 900), .5, 0), (read("Metal_Scrape_Low", 1.0, .6), 1, 0))], .12, .6, .25, .03)
    save("birdsong", [read("Meadow_Pipits", a, 1.2, 1) for a in (12, 22, 33)], .05, 1.2, .5, .2); save("spirit", [P(read("Whoosh_Glass", .9, 1.2), .8)], .14, 1.0, .5); save("wood", [stick(7)], .2)
    # voices
    save("kael_effort", [yell(.97), yell(.9), breath(1, .95), breath(3, .92)]); save("kael_pain", [gasp(.95), gasp(.86), mix((breath(2, .85), 1, 0), (gasp(.8), .6, .02))])
    save("sentinel_effort", [helm(orc(a, .7, k)) for a, k in ((.1, .68), (.9, .64), (.1, .6))], d=.25, a=.02); save("sentinel_pain", [helm(wolf(a, .6, .7)) for a in (.3, 1.6, 2.9)], d=.25, a=.01); save("sentinel_stagger", [helm(dying(0, 1.6, .62))], d=.6); save("sentinel_roar", [helm(mix((orc(0, 2.1, .7), 1, 0), (wolf(.5, 2.0, .6), .7, 0)))], d=.6, a=.03); save("sentinel_death", [helm(dying(.2, 2.9, .6))], d=1.0)
    save("breaker_effort", [orc(a, .75, k) for a, k in ((.1, .85), (.9, .8), (.2, .76))], d=.25, a=.02); save("breaker_pain", [wolf(a, .6, k) for a, k in ((.3, .85), (1.6, .8), (2.9, .9))], d=.25, a=.01); save("breaker_stagger", [dying(0, 1.7, .74)], d=.6); save("breaker_roar", [orc(0, 2.5, .85)], d=.6); save("breaker_death", [dying(0, 3.1, .7)], most=3.2, d=1.0)
    save("oath_effort", [helm(yell(.74)), helm(yell(.68)), helm(breath(1, .75))]); save("oath_pain", [helm(gasp(.74)), helm(gasp(.68)), helm(mix((gasp(.8), .8, 0), (breath(4, .75), .7, .05)))]); save("oath_breath", [helm(breath(i, .78)) for i in (1, 2, 4, 5)], d=.2, a=.03); save("oath_stagger", [helm(dying(0, 1.4, .8))], d=.5); save("oath_roar", [helm(mix((P(read("Warrior_Opponent", .02, .7), .66), .6, 0), (orc(0, 1.3, .78), .7, 0)))], d=.5); save("oath_death", [helm(dying(.1, 2.8, .78))], d=1.0)
    W = "Adult_Warrior_Breaths"; D = "Detective_Pain"; F = "Warrior_Elf"
    save("ilyra_effort", [read(W, 0, .32), read(W, .44, .26), P(start(read(F))[:int(.42 * SR)], .95)]); save("ilyra_pain", [read(D, 0, .46), read(D, 1.18, .3), P(read(D, 0, .46), .93)]); save("ilyra_breath", [read("Detective_Breathing", .04, .7)], d=.25); save("ilyra_roar", [P(start(read(F)), .93)], d=.4); save("ilyra_stagger", [P(read(D, 0, 1.6), .9)], d=.5)
    G = "Aquatic_Creature"; save("warden_effort", [mix((rex(a, .8, k), 1, 0), (P(read(G, .1 + a, .8), .5), .3, 0)) for a, k in ((0, 1.1), (.8, 1.0), (0, .95))], d=.35, a=.03); save("warden_pain", [mix((P(read("Sea_Beast", a, .7), .8), .8, 0), (rex(.5, .7, 1.1), .6, 0)) for a in (.15, 1.2, 2.4)], d=.3, a=.02); save("warden_stagger", [P(read("Sea_Beast", .1, 1.6), .75)], d=.7); save("warden_roar", [rex(0, 3.0, .9)], d=.8); save("warden_death", [mix((rex(0, 3.0, .75), 1, 0), (P(read("Sea_Beast", .5, 2.6), .7), .5, .4))], most=3.6, d=1.5)
    save("monarch_roar", [beast(.2, 2.6, .8)], d=.8, a=.03); save("monarch_effort", [beast(a, .9, .8) for a in (.4, 1.9, 5.3)], d=.35, a=.04); save("monarch_pain", [beast(a, .7, 1.0) for a in (1.0, 6.2, 8.0)], d=.3, a=.02); save("monarch_stagger", [beast(5.0, 1.8, .75)], d=.7, a=.03); save("monarch_death", [beast(5.0, 3.2, .7)], most=3.4, d=1.5, a=.03); save("roar", [mix((wolf(.4, 1.3, .8), 1, 0), (orc(.2, 1.2, .8), .5, 0))], .2, 1.4, .5, .05)
    # bells and stone that used to be sums as well (tone_synth.gd)
    save("bell_tone", [read("In_Church_Tower", 1.6, 4.0)], .24, 4.0, 2.5); save("clash_tone", [mix((read("In_Church_Tower", 1.6, 2.2), 1, 0), (P(read("In_Church_Tower", 1.6, 2.4), 1.09), .9, .03))], .2, 2.2, 1.2); save("chime_tone", [K("Bell_heavy", 1)], .14, 1.2, .5); save("rumble_tone", [mix((box(30, 1.8, 2.0), 1, 0), (grit(1.6, .45), .25, .1))], .17, 1.8, .6, .15)
    print(len(done), "sounds,", sum(done.values()), "takes")

def steps():
    def f(k, i, p=1.0): return P(start(read("footstep_%s_%03d" % (k, i))), p)
    for name, k, n, p, lv in (("stone", "concrete", 5, .95, .16), ("grass", "grass", 5, 1, .16), ("snow", "snow", 5, 1, .16), ("wood", "wood", 5, 1, .16), ("cloth", "carpet", 5, 1, .11)): save("step_" + name, [f(k, i, p) for i in range(n)], lv, .45, .14)
    save("step_sand", [mix((f("snow", i, 1.15), .7, 0), (f("grass", i, .9), .6, 0)) for i in range(5)], .15, .45, .14); save("step_metal", [mix((f("concrete", i), .8, 0), (K("Plate_light", i, .8), .5, 0)) for i in range(5)], .16, .45, .2)
    save("step_water", [mix((P(read("Liquid_Impact", .02, .6), .9 + .1 * i), .8, 0), (f("grass", i, .8), .3, 0)) for i in range(4)], .12, .6, .25)

def bed(name, parts, sec=60, xf=4.0):      # parts: (recording, from, gain)
    n = int((sec + xf) * SR); mixd = np.zeros((n, 2))
    for k, ss, g in parts:
        x = read(k, ss, sec + xf, 2); x = x - x.mean(0)
        while len(x) < n: m = int(.5 * SR); r = np.linspace(0, 1, m)[:, None]; x = np.concatenate([x[:-m], x[-m:] * np.sqrt(1 - r) + x[:m] * np.sqrt(r), x[m:]])
        x = x[:n]; mixd += x / np.sqrt((x ** 2).mean()) * g
    m = int(xf * SR); r = np.linspace(0, 1, m)[:, None]; body = mixd[m:].copy(); body[-m:] = body[-m:] * np.sqrt(1 - r) + mixd[:m] * np.sqrt(r)
    body *= .045 / np.sqrt((body ** 2).mean()); pk = np.abs(body).max()
    if pk > .7: body = np.tanh(body / .7) * .7
    q = subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "-", "-c:a", "libvorbis", "-q:a", "3", os.path.join(OUT, "bed_" + name + ".ogg")], stdin=subprocess.PIPE); q.communicate(body.astype(np.float32).tobytes()); print("bed", name, "peak %.2f" % pk)
BEDS = {"sanctuary": [("ChimneyWind05", 5, 1.0), ("Meadow_Pipits", 2, .3)], "forest": [("Meadow_Pipits", 2, 1.0), ("Humboldthain", 10, .5)], "falls": [("Heavy_Rain_on_Window", 1, 1.0), ("Soft_Waves_Cliffs", 30, .4), ("Meadow_Pipits", 2, .2)],
    "aetherion": [("Eye_Of_The_Storm", 20, 1.0), ("ChimneyWind05", 1, .4)], "cave": [("ChimneyWind05", 1, .8), ("evanescence", 0, .45)], "hall": [("ChimneyWind05", 2, 1.0), ("Interior_Thunder", 0, .25)]}
if __name__ == "__main__":
    what = sys.argv[2:] or ["blows", "steps", "beds"]
    if "blows" in what: blows()
    if "steps" in what: steps()
    if "beds" in what:
        for k, v in BEDS.items(): bed(k, v)
