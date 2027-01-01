"""Cuts the recordings the owner downloaded into the game's sounds:  python tools/audio/prepare_sounds.py <folder of unpacked wavs>
  assets/audio/recorded/<name>_<n>.wav   blows, voices, footsteps (mono, 44.1 kHz): combat_audio.gd takes these before its own
  assets/audio/recorded/bed_<name>.ogg   what a place sounds like, one minute, without a seam
From: Sonniss GDC 2026 Game Audio Bundle (free to use inside a game; the files themselves must not be passed on, so the folder is git-ignored)
and the SpritePilot sound effects pack (CC0). A blow keeps the length and loudness of the sound it stands in for, with a little of that
sound under it, so nothing that was timed to it has to change."""
import sys, os, glob, subprocess, wave
import numpy as np
SR = 44100
SRC = sys.argv[1]; ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."); OUT = os.path.join(ROOT, "assets/audio/recorded"); OLD = os.path.join(ROOT, "assets/audio/combat")
os.makedirs(OUT, exist_ok=True)
def read(k, ch=1, ss=None, t=None):
    p = sorted(glob.glob(os.path.join(SRC, "*" + k + "*.wav"))); assert p, k
    a = ["ffmpeg", "-v", "error"] + (["-ss", str(ss)] if ss is not None else []) + (["-t", str(t)] if t else []) + ["-i", p[0], "-ac", str(ch), "-ar", str(SR), "-f", "f32le", "-"]
    x = np.frombuffer(subprocess.run(a, capture_output=True).stdout, np.float32).astype(float)
    return x.reshape(-1, ch) if ch > 1 else x
def loud(x):      # the loudest tenth of a second
    h = min(len(x), SR // 10); c = np.cumsum(np.r_[0, x * x]); return np.sqrt(max((c[h:] - c[:-h]).max() / h, 1e-12))
def start(x):      # drop what comes before the sound itself
    e = np.abs(x); i = int(np.argmax(e > e.max() * .08)); return x[max(0, i - int(.004 * SR)):]
def fade(x, a=.002, d=.08):
    x = x.copy(); n = min(int(a * SR), len(x)); m = min(int(d * SR), len(x)); x[:n] *= np.linspace(0, 1, n); x[-m:] *= np.linspace(1, 0, m) ** 1.5; return x
def save(name, i, x):
    x = np.tanh(x * 1.02) * .98 if np.abs(x).max() > .95 else x
    with wave.open(os.path.join(OUT, "%s_%d.wav" % (name, i)), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((np.clip(x, -1, 1) * 32700).astype("<i2").tobytes())
def pitch(x, k): return np.interp(np.arange(0, len(x) - 1, k), np.arange(len(x)), x)
def old(name):
    r = []
    for p in sorted(glob.glob(os.path.join(OLD, name + "_[0-9].wav"))):
        with wave.open(p) as w: r.append(np.frombuffer(w.readframes(w.getnframes()), "<i2").astype(float) / 32768 * 1.0); assert w.getframerate() == SR and w.getnchannels() == 1, p
    return r
def blow(name, takes, under=.35, longer=1.0, most=3.0):
    o = old(name); assert o, name
    for i, x in enumerate(takes):
        b = o[i % len(o)]; n = min(int(max(len(b) * longer, .25 * SR)), int(most * SR)); x = fade(start(x)[:n], d=min(.3, n / SR * .5)); want = loud(b)
        y = np.zeros(max(len(x), len(b))); y[:len(x)] += x / loud(x) * want * .92; y[:len(b)] += b * under
        save(name, i, y / loud(y) * want)
    print("blow", name, len(takes), [round(len(b) / SR, 2) for b in o])
def cut(k, ats, t=1.2, ps=None): x = read(k); return [pitch(x[int(max(0, a - .06) * SR):int((a + t) * SR)], (ps or [1])[i % len(ps or [1])]) for i, a in enumerate(ats)]

def blows():
    blow("hit_wood", cut("Spear_And_Stick_Impact", [.65, 1.95, 3.45], .6), .4)
    blow("hit_flesh", cut("sp_punch.wav"[:-4], [.06], .4) + cut("Gore_Designed", [.1], .8, [1.0]) + cut("Gore_Designed", [.1], .8, [1.18]), .5)
    m = cut("METAL_SWING_HIT", [.1], 1.6); hit = read("METAL_SWING_HIT"); i = int(np.argmax(np.abs(hit))); hit = hit[max(0, i - 200):]
    blow("hit_metal", [hit, pitch(hit, 1.12), read("Metal_Old_File"), pitch(read("Metal_Old_File"), .9)], .4)
    blow("hit_metal_heavy", [pitch(hit, .86), pitch(hit, .78), pitch(hit, .93)], .5)
    blow("hit_stone", [read("sp_rock-smash"), pitch(read("sp_rock-smash"), 1.14), pitch(read("sp_rock-smash"), .9)], .5)
    bo = [read("Booms_Vol2_" + k) for k in ("011", "075", "214")]; blow("slam", bo, .7, 1.4, 1.8)
    blow("wall_fall", [read("sp_wall-collapse") + 0], .5, 1.2)
    blow("gate_bang", cut("Metal_Bangs", [3.75, 11.1], 1.6), .4, 1.2)
    blow("body_fall", [read("sp_body-fall")], .5)
    blow("sword_draw", [read("sp_sword-draw")], .5)
    blow("warden_roar", [pitch(read("T_Rex"), .92)], .45, 1.2)
    blow("monarch_roar", [read("Large_Herbivore_Roar")], .5, 1.2)
    blow("breaker_roar", [read("Orc_Male_Attack")], .4, 1.3)
    blow("dragon_land", [pitch(bo[1], .9)], .7, 1.3)
    for n, x in {"ice_break": [read("Skill_Freeze"), read("ice_block_of_ice_crushed"), read("surface_cracking")], "book_page": cut("Slow_Page_Turns", [.6, 2.1, 4.15], .55), "sea_cry": [read("Sea_Beast")], "far_boom": [bo[0]],
            "far_ice": cut("ice_block_snapping", [.55], 4) + [read("surface_cracking")], "far_metal": [read("Metal_Scrape_Low"), read("Metal_Hit_Thud")], "far_bell": cut("In_Church_Tower", [1.6, 2.85], 6), "far_thunder": cut("Interior_Thunder", [3.4], 12), "wind_rush": [read("Wind_Rush")]}.items():
        for i, y in enumerate(x): y = fade(start(y)[:int(12 * SR)], d=.5); save(n, i, y / loud(y) * .22)

def steps():
    A = {"stone": [.01, .55, 1.13, 1.7, 2.27], "grass": [.01, .58, 1.15, 1.66, 2.18], "snow": [1.01, 1.7, 2.41], "sand": [.34, .9, 1.54], "wood": [.24, .99, 1.68, 2.42], "metal": [1.12, 1.63, 2.11]}
    for k, a in A.items():
        x = read("sp_steps-" + k)
        for i, t in enumerate(a):
            y = fade(x[int(max(0, t - .03) * SR):int((t + .42) * SR)], .004, .14); save("step_" + k, i, y / loud(y) * .16)
    y = read("sp_splash"); y = fade(start(y)[:int(.7 * SR)], .004, .3); save("step_water", 0, y / loud(y) * .13); save("step_water", 1, pitch(y / loud(y) * .13, 1.12))

def kenney():      # Kenney's Impact Sounds (CC0), unpacked/kenney_steps: carpet, and more takes of snow and boards
    d = os.path.join(ROOT, "..", "megascans_inbox", "unpacked", "kenney_steps")
    for k, name, first, n in (("carpet", "cloth", 0, 5), ("snow", "snow", 3, 3), ("wood", "wood", 4, 2)):
        for i in range(n):
            x = np.frombuffer(subprocess.run(["ffmpeg", "-v", "error", "-i", os.path.join(d, "footstep_%s_%03d.ogg" % (k, i)), "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"], capture_output=True).stdout, np.float32).astype(float)
            y = fade(start(x)[:int(.45 * SR)], .004, .14); save("step_" + name, first + i, y / loud(y) * (.11 if k == "carpet" else .16))

def bed(name, parts, sec=60, xf=4.0):      # parts: (recording, from, gain)
    n = int((sec + xf) * SR); mix = np.zeros((n, 2))
    for k, ss, g in parts:
        x = read(k, 2, ss, sec + xf); x -= x.mean(0)
        while len(x) < n:      # a short loop goes round, its ends laid over one another
            m = int(.5 * SR); r = np.linspace(0, 1, m)[:, None]; x = np.concatenate([x[:-m], x[-m:] * np.sqrt(1 - r) + x[:m] * np.sqrt(r), x[m:]])
        x = x[:n]; mix += x / np.sqrt((x ** 2).mean()) * g
    m = int(xf * SR); r = np.linspace(0, 1, m)[:, None]; body = mix[m:].copy(); body[-m:] = body[-m:] * np.sqrt(1 - r) + mix[:m] * np.sqrt(r)      # the end runs into the start
    body *= .045 / np.sqrt((body ** 2).mean()); pk = np.abs(body).max()
    if pk > .7: body = np.tanh(body / .7) * .7
    p = subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "-", "-c:a", "libvorbis", "-q:a", "3", os.path.join(OUT, "bed_" + name + ".ogg")], stdin=subprocess.PIPE); p.communicate(body.astype("<f4").tobytes())
    print("bed", name, "peak %.2f" % pk)
BEDS = {
    "sanctuary": [("ChimneyWind05", 5, 1.0), ("sp_night", 0, .35)], "forest": [("Meadow_Pipits", 10, 1.0), ("sp_forest", 0, .4)], "falls": [("sp_river", 0, 1.0), ("Meadow_Pipits", 10, .3)],
    "aetherion": [("Eye_Of_The_Storm", 20, .7), ("sp_wind", 0, .5)], "ashen": [("Heavy_Machinery_Tonal", 0, .8), ("Crackling_Crunchy", 0, .35)], "drowned": [("Soft_Waves_Cliffs", 30, 1.0), ("Tennessee_Lake", 34, .5)],
    "frost": [("Strong_Gusts", 20, 1.0), ("ice_drift", 10, .18)], "cave": [("sp_cave", 0, .8), ("evanescence", 0, .45)], "hall": [("sp_dungeon", 0, .8), ("ChimneyWind05", 40, .35)], "fire": [("Witch_s_Cauldron", 20, 1.0)]}
if __name__ == "__main__":
    what = sys.argv[2:] or ["blows", "steps", "beds"]
    if "blows" in what: blows()
    if "steps" in what: steps(); kenney()
    if "kenney" in what: kenney()
    if "beds" in what:
        for k, v in BEDS.items(): bed(k, v)
