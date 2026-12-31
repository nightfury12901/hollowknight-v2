"""Combat foley, voices and drums, made from nothing: python tools/audio/make_combat_sounds.py
Original work of this project (no samples). Writes assets/audio/combat/<name>_<n>.wav, 44.1 kHz mono.
The voices are a stand-in for an actor: glottal pulses through vowel resonances inside an iron helm."""
import os, wave
import numpy as np
from scipy.signal import butter, sosfilt, lfilter
SR = 44100
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "audio", "combat")
R = np.random.default_rng(7)

def T(s): return np.arange(int(s * SR)) / SR
def noise(s): return R.uniform(-1, 1, int(s * SR))
def bp(x, lo, hi, o=2): return sosfilt(butter(o, [lo, min(hi, SR * .47)], "band", fs=SR, output="sos"), x)
def lp(x, f, o=2): return sosfilt(butter(o, f, "low", fs=SR, output="sos"), x)
def hp(x, f, o=2): return sosfilt(butter(o, f, "high", fs=SR, output="sos"), x)
def env(t, a, d): return np.minimum(1, t / max(a, 1e-4)) * np.exp(-np.maximum(0, t - a) / d)
def res(x, f, q):
    w = 2 * np.pi * f / SR; r = np.exp(-w / (2 * q))
    return lfilter([1 - r], [1, -2 * r * np.cos(w), r * r], x)
def pad(x, s):
    n = int(s * SR); return np.pad(x, (0, max(0, n - len(x))))[:n]
def at(buf, x, s, k=1.0):
    i = int(s * SR); n = min(len(x), len(buf) - i)
    if n > 0: buf[i:i + n] += x[:n] * k
    return buf
def room(x, s=.5, k=.16):
    """the court's own stone round it"""
    ir = noise(s) * np.exp(-T(s) / (s * .22)); ir = lp(ir, 3800); ir[:int(.012 * SR)] = 0
    n = len(x) + len(ir); f = np.fft.irfft(np.fft.rfft(x, n) * np.fft.rfft(ir, n), n)
    y = np.pad(x, (0, len(ir))) ; return y + f[:len(y)] * k / max(1e-6, np.abs(f).max()) * np.abs(x).max() * 3
def drive(x, k): return np.tanh(x * k) / np.tanh(k)
def save(name, x, peak=.89, fade=.02):
    x = x - x.mean(); n = int(fade * SR); x[-n:] *= np.linspace(1, 0, n); x = x / max(1e-6, np.abs(x).max()) * peak
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype("<i2").tobytes())

def ring(t, base, parts, d, seed=0):
    """struck iron: modes that do not agree with one another"""
    y = np.zeros_like(t)
    for i in range(parts):
        f = base * (1 + i * 1.47 + .31 * ((i * 7 + seed) % 5)) * R.uniform(.985, 1.015)
        if f < SR * .45: y += np.sin(2 * np.pi * f * t + R.uniform(0, 6)) * np.exp(-t / (d / (1 + i * .5))) / (1 + i * .55)
    return y
def thump(t, f0, f1, d): return np.sin(2 * np.pi * (f1 * t + (f0 - f1) * .03 * (1 - np.exp(-t / .03)))) * np.exp(-t / d)
def click(s, f, d): t = T(s); return bp(noise(s), f, f * 3) * np.exp(-t / d)

def whoosh(s, lo, hi, peak, low=0.):
    t = T(s); e = np.exp(-((t - peak * s) / (.2 * s)) ** 2); x = noise(s); y = np.zeros_like(t)
    for k in range(6):      # the band climbs to the middle of the swing and falls away
        c = lo * (hi / lo) ** (k / 5); y += bp(x, c * .75, c * 1.35) * np.exp(-((e - k / 5) / .28) ** 2) * (1.6 - k * .15)
    return y * e + low * np.sin(2 * np.pi * 62 * t) * e

for i in range(3):
    save(f"swing_light_{i}", whoosh(.26 + .02 * i, 420, 3000 + 400 * i, .42), .5)
    save(f"swing_heavy_{i}", whoosh(.46 + .03 * i, 190, 1700 + 200 * i, .5, .25), .72)
    save(f"axe_swing_{i}", whoosh(.62 + .05 * i, 85, 900 + 150 * i, .55, .6) , .9)
for i in range(4):
    t = T(.7); x = ring(t, 610 + 90 * i, 9, .10, i) * .5 + thump(t, 210, 96, .06) * 1.1 + pad(click(.05, 2200, .006), .7) * 1.2 + lp(noise(.7), 700) * np.exp(-t / .05) * 1.2
    save(f"hit_metal_{i}", room(drive(x, 1.6), .4, .12))
for i in range(3):
    t = T(1.2); x = ring(t, 300 + 40 * i, 11, .22, i) * .55 + thump(t, 170, 58, .13) * 1.6 + pad(click(.08, 1400, .012), 1.2) * 1.3 + lp(noise(1.2), 480) * np.exp(-t / .10) * 1.8
    save(f"hit_metal_heavy_{i}", room(drive(x, 2.0), .6, .16), .95)
    t = T(.6); x = lp(noise(.6), 1500) * np.exp(-t / .06) * 1.6 + thump(t, 150, 70, .07)
    for k in range(9): at(x, click(.03, R.uniform(900, 3000), .005), R.uniform(.02, .32), R.uniform(.1, .5))
    save(f"hit_stone_{i}", room(drive(x, 1.5), .4, .12))
    t = T(.5); x = res(noise(.5) * np.exp(-t / .01), 210 + 30 * i, 9) * 9 + res(noise(.5) * np.exp(-t / .02), 520 + 60 * i, 7) * 4 + thump(t, 160, 88, .07)
    for k in range(6): at(x, click(.02, R.uniform(1200, 2600), .003), R.uniform(.0, .14), .5)
    save(f"hit_wood_{i}", drive(x, 1.4))
    t = T(.42); x = thump(t, 180, 74, .06) * 1.3 + lp(noise(.42), 900) * np.exp(-t / .035) * 1.6 + bp(noise(.42), 700, 2400) * np.exp(-((t - .05) / .03) ** 2) * .5
    save(f"hit_flesh_{i}", drive(x, 1.6))
    t = T(1.3); x = ring(t, 1180 + 120 * i, 8, .34, i) * .62 + ring(t, 540, 5, .16, i) * .4 + pad(click(.04, 3200, .004), 1.3) * 1.5 + thump(t, 240, 120, .05) * .9
    x += bp(noise(1.3), 3000, 9000) * np.exp(-((t - .05) / .05) ** 2) * .3
    save(f"parry_{i}", room(drive(x, 1.5), .7, .2), .95)
    t = T(.5); x = thump(t, 150, 72, .08) + ring(t, 420 + 50 * i, 7, .06, i) * .5 + lp(noise(.5), 800) * np.exp(-t / .05) * 1.2
    save(f"guard_{i}", drive(x, 1.5), .8)
    t = T(.62); x = thump(t, 96, 41, .11) * 1.7 + lp(noise(.62), 340) * np.exp(-t / .08) * 2 + pad(ring(T(.3), 760 + 130 * i, 7, .035, i), .62) * .22
    at(x, ring(T(.2), 1240 + 90 * i, 5, .02, i), .06, .13)
    save(f"iron_step_{i}", drive(x, 1.4), .85)
    t = T(1.8); x = thump(t, 90, 34, .28) * 2 + lp(noise(1.8), 420) * np.exp(-t / .22) * 2.6
    for k in range(26): at(x, click(.05, R.uniform(500, 2600), .008), R.exponential(.28), R.uniform(.1, .55))
    save(f"slam_{i}", room(drive(x, 1.8), .8, .2), .97)
for i in range(2):      # a plate torn off its straps, and what it does on the stones afterwards
    x = np.zeros(int(1.0 * SR)); at(x, bp(noise(.16), 500, 4200) * np.linspace(.2, 1, int(.16 * SR)) ** 2, 0, 1.0); at(x, ring(T(.8), 480 + 70 * i, 10, .14, i), .15, .7); at(x, thump(T(.4), 190, 80, .07), .15, 1.0); at(x, click(.06, 1800, .01), .15, 1.6)
    save(f"plate_break_{i}", room(drive(x, 1.8), .5, .15), .92)
    x = np.zeros(int(1.5 * SR)); s = 0.; gap = .26; k = 1.
    while s < 1.3: at(x, ring(T(.3), R.uniform(520, 700), 8, .05, i), s, k); at(x, thump(T(.15), 200, 110, .03), s, k); s += gap; gap *= .72; k *= .74; gap = max(gap, .035); 
    save(f"plate_fall_{i}", room(x, .5, .15), .7)
x = np.zeros(int(1.6 * SR)); t = T(1.6)      # a haft dragged out of the stone
x += bp(noise(1.6), 260, 1900) * (.4 + .6 * np.abs(np.sin(t * 31 + np.sin(t * 9) * 3))) * np.exp(-((t - .5) / .32) ** 2) * 1.8
at(x, ring(T(.9), 360, 10, .2), .82, .8); at(x, thump(T(.6), 130, 46, .14), .82, 1.8); at(x, lp(noise(.6), 900) * np.exp(-T(.6) / .09), .82, 2)
save("stone_rip_0", room(drive(x, 1.5), .7, .18), .95)
x = np.zeros(int(1.4 * SR))
for k in range(4): at(x, ring(T(.5), R.uniform(700, 1100), 8, .06, k), .02 + .09 * k, .9); at(x, click(.05, 2400, .006), .02 + .09 * k, 1.4)
for k in range(30): at(x, ring(T(.12), R.uniform(900, 2200), 4, .015, k), .3 + R.exponential(.3), R.uniform(.1, .35))
save("chain_snap_0", room(x, .6, .2), .85)
x = np.zeros(int(2.4 * SR)); at(x, thump(T(1.4), 78, 30, .34), .0, 2.2); at(x, lp(noise(1.6), 300) * np.exp(-T(1.6) / .26), 0, 2.6)
at(x, ring(T(1.), 260, 12, .16), .01, .7); at(x, thump(T(.8), 88, 38, .2), .21, 1.3); at(x, ring(T(.7), 420, 10, .09), .22, .5)
for k in range(24): at(x, click(.05, R.uniform(400, 2200), .008), .1 + R.exponential(.4), R.uniform(.1, .4))
save("body_fall_0", room(drive(x, 1.8), 1.0, .22), .98)
t = T(2.2); x = np.zeros_like(t)      # the corruption coming out by the roots
for k, f in enumerate([55, 82.6, 110.7, 165.9, 233]): x += np.sin(2 * np.pi * f * t + 3 * np.sin(t * (5 + k))) / (1 + k * .5)
x = x * np.exp(-((t - 1.0) / .6) ** 2) * .5 + bp(noise(2.2), 180, 2600) * (.3 + .7 * np.abs(np.sin(t * 24 + 2 * np.sin(t * 5)))) * np.exp(-((t - 1.1) / .45) ** 2) * 1.6
save("void_tear_0", room(drive(x, 1.8), 1.0, .25), .9)
t = T(3.4); x = sum(np.sin(2 * np.pi * (f * t - f * .055 * t * t)) / (1 + k) for k, f in enumerate([220, 331, 442, 663])) * np.exp(-t / 1.1) * np.minimum(1, t * 3) + bp(noise(3.4), 900, 4200) * np.exp(-t / .8) * .3
save("void_drain_0", x, .5)
t = T(.42); save("tell_gold_0", (np.sin(2 * np.pi * 1760 * t) + .6 * np.sin(2 * np.pi * 2640 * t)) * env(t, .02, .09), .34)
t = T(.6); save("tell_red_0", drive((np.sin(2 * np.pi * 196 * t) + np.sin(2 * np.pi * 208 * t) + .5 * np.sin(2 * np.pi * 98 * t)) * env(t, .06, .16), 1.6), .5)

VOW = {"a": (680, 1080, 2450), "o": (460, 820, 2300), "u": (330, 700, 2200), "e": (500, 1500, 2400)}
def voice(s, pitch, frm, to, rough, breath, shape, helm=.55, size=.82):
    t = T(s); u = t / s; f = np.interp(u, np.linspace(0, 1, len(pitch)), pitch) * (1 + .03 * lp(noise(s), 14) / .02 * .05)
    f = f * (1 + rough * .06 * np.sign(np.sin(2 * np.pi * np.cumsum(f) / SR / 2)))      # every other pulse late: the growl in it
    ph = np.cumsum(f) / SR; saw = 2 * (ph % 1) - 1; src = np.where(ph % 1 < .5, saw, saw * .3) ; src = lp(src, 2600) + hp(noise(s), 500) * breath
    a, b = np.zeros_like(t), np.zeros_like(t)
    for k, g in enumerate((1.0, .7, .3)): a += res(src, VOW[frm][k] * size, 7 + 2 * k) * g * 14; b += res(src, VOW[to][k] * size, 7 + 2 * k) * g * 14
    y = a * (1 - u) + b * u; y = drive(y / np.abs(y).max() * 1.5, 1.5 + rough)
    y *= np.interp(u, *shape)
    if helm: 
        d = int(.0043 * SR); h = lfilter([1], np.r_[1, np.zeros(d - 1), -.58], y); y = y * (1 - helm) + lp(h, 2100) * helm * .7
    return y
HIT = ([0, .04, .3, 1], [0, 1, .7, 0]); SW = ([0, .35, .7, 1], [0, .55, 1, 0]); LONG = ([0, .1, .6, 1], [0, 1, .8, 0])
for i in range(3):
    save(f"sentinel_effort_{i}", room(voice(.62 + .06 * i, [74 + 6 * i, 92 + 5 * i, 70], "u", "oao"[i], 1.6, .25, SW), .5, .14), .85)
    save(f"sentinel_pain_{i}", room(voice(.42 + .05 * i, [118 + 8 * i, 96, 72], "aoe"[i], "u", 1.9, .35, HIT), .5, .14), .85)
save("sentinel_stagger_0", room(voice(1.5, [126, 104, 82, 60], "a", "u", 2.3, .4, LONG), .8, .2), .92)
save("sentinel_roar_0", room(voice(1.9, [70, 112, 120, 84], "o", "a", 2.6, .5, ([0, .22, .65, 1], [0, 1, .95, 0])), 1.0, .24), .97)
save("sentinel_death_0", room(voice(2.6, [104, 88, 66, 46], "a", "u", 1.9, .7, ([0, .06, .4, .75, 1], [0, 1, .6, .35, 0])), 1.2, .26), .9)
for i in range(3): save(f"kael_effort_{i}", voice(.26 + .04 * i, [142 + 9 * i, 168, 128], "e", "a", .7, .5, HIT, 0, 1.0), .5)
for i in range(2): save(f"kael_pain_{i}", voice(.4 + .06 * i, [188, 158, 118], "a", "o", .9, .55, HIT, 0, 1.0), .6)

# Drums under the fight: three stretches of the same eight bars, each with more in it. They loop without a seam.
BPM = 96; BEAT = 60 / BPM; BARS = 8; LEN = BARS * 4 * BEAT
def taiko(f, d, k=1.): t = T(1.2); return (thump(t, f * 2.1, f, d) * 1.4 + lp(noise(1.2), 520) * np.exp(-t / .03) * .7) * k
def rim(): t = T(.2); return res(noise(.2) * np.exp(-t / .004), 780, 9) * 9 * np.exp(-t / .03)
def loop(layers):
    n = int(LEN * SR); x = np.zeros(n + SR * 2)
    t = np.arange(n + SR * 2) / SR
    w = lambda f: round(f * LEN) / LEN      # whole turns in the loop
    dr = sum(np.sin(2 * np.pi * w(f) * t + i) / (1 + i) for i, f in enumerate([36.7, 55, 73.4, 110])) * (.6 + .4 * np.sin(2 * np.pi * w(.125) * t))
    x[:n] += dr[:n] * .16
    if layers >= 2:
        st = sum(np.sign(np.sin(2 * np.pi * w(f) * t)) for f in [73.4, 73.9, 110.1]); st = lp(st, 420) * np.where((t / BEAT % 1) < .42, 1, .12) * .08; x[:n] += st[:n]
    if layers >= 3:
        for bar in range(BARS):
            f = [146.8, 146.8, 138.6, 130.8][bar // 2]; s = T(2 * BEAT); v = sum(np.sin(2 * np.pi * f * m * s + .1 * np.sin(2 * np.pi * 5 * s)) / m for m in (1, 2, 3, 4)) * np.minimum(1, s * 5) * np.minimum(1, (2 * BEAT - s) * 4); at(x, v, bar * 4 * BEAT, .11)
    for bar in range(BARS):
        o = bar * 4
        for b in {1: [0, 2.5], 2: [0, .75, 2, 2.75], 3: [0, .5, 1, 2, 2.5, 3, 3.5]}[layers]: at(x, taiko(52, .24), (o + b) * BEAT, .75 if b == 0 else .5)
        if layers >= 2:
            for b in (1, 3): at(x, taiko(86, .1), (o + b) * BEAT, .42)
        if layers >= 3 or bar % 4 == 3:
            for b in np.arange(2, 4, .25 if layers == 3 else .5): at(x, rim(), (o + b) * BEAT, .22 + .1 * (b % 1 == 0))
    x[:SR * 2] += x[n:]      # the tail of the last bar rings into the first
    return x[:n]
for k in (1, 2, 3):
    y = loop(k); y = drive(y / np.abs(y).max() * 1.2, 1.3)
    save(f"sentinel_drums_{k}", y, .62 + .08 * k, .002)

# The Gate-Breaker: no helm, a barrel of a chest, more breath than word. And the things he breaks.
for i in range(3):
    save(f"breaker_effort_{i}", room(voice(.7 + .07 * i, [58 + 5 * i, 82 + 6 * i, 54], "o", "aou"[i], 2.6, .6, SW, .08, .66), .5, .12), .9)
    save(f"breaker_pain_{i}", room(voice(.5 + .06 * i, [104 + 9 * i, 80, 56], "aao"[i], "o", 2.9, .7, HIT, .08, .68), .5, .12), .9)
save("breaker_stagger_0", room(voice(1.7, [98, 84, 60, 44], "o", "u", 3.0, .8, LONG, .08, .64), .8, .18), .94)
save("breaker_roar_0", room(voice(2.3, [52, 96, 108, 92, 60], "u", "a", 3.4, .8, ([0, .18, .5, .75, 1], [0, 1, .92, .8, 0]), .05, .62), 1.2, .24), .98)
save("breaker_death_0", room(voice(3.1, [92, 70, 78, 52, 36], "a", "u", 2.8, 1.0, ([0, .05, .35, .5, .75, 1], [0, 1, .45, .6, .3, 0]), .05, .62), 1.2, .24), .94)
for i in range(2):      # timber going: the crack, then the splinters
    t = T(1.1); x = thump(t, 140, 52, .12) * 1.6 + res(noise(1.1) * np.exp(-t / .012), 170 + 30 * i, 8) * 9 + lp(noise(1.1), 700) * np.exp(-t / .09) * 1.6
    for k in range(20): at(x, res(noise(.05) * np.exp(-T(.05) / .003), R.uniform(500, 1900), 8), R.exponential(.16), R.uniform(2, 7))
    save(f"timber_break_{i}", room(drive(x, 1.9), .6, .16), .95)
    t = T(1.3); x = thump(t, 104, 40, .2) * 2 + ring(t, 210 + 24 * i, 9, .16, i) * .5 + res(noise(1.3) * np.exp(-t / .02), 120, 7) * 7
    for k in range(5): at(x, ring(T(.2), R.uniform(700, 1500), 5, .02, k), .05 + .07 * k, .25)
    save(f"gate_bang_{i}", room(drive(x, 1.8), .9, .2), .96)
x = np.zeros(int(2.8 * SR)); at(x, thump(T(1.4), 84, 30, .32), 0, 2); at(x, lp(noise(2.4), 520) * np.exp(-T(2.4) / .5), 0, 2.2)      # a wall coming down on somebody
for k in range(46):
    s = R.exponential(.5); at(x, thump(T(.25), R.uniform(120, 260), 70, .04), s, R.uniform(.2, .9)); at(x, click(.05, R.uniform(500, 2400), .009), s, R.uniform(.2, .8))
save("wall_fall_0", room(drive(x, 1.8), 1.0, .2), .97)
save("flesh_tear_0", drive(bp(noise(.8), 300, 2600) * np.exp(-((T(.8) - .3) / .16) ** 2) * (.4 + .6 * np.abs(np.sin(T(.8) * 90))) + lp(noise(.8), 500) * np.exp(-T(.8) / .07) * 1.2, 1.8), .85)

# His drums: slower than the Sentinel's, three to the bar, a wall being knocked at.
BPM = 126; BEAT = 60 / BPM; BARS = 8; LEN = BARS * 6 * BEAT
def siege(layers):
    n = int(LEN * SR); x = np.zeros(n + SR * 2); t = np.arange(n + SR * 2) / SR
    w = lambda f: round(f * LEN) / LEN
    dr = sum(np.sin(2 * np.pi * w(f) * t + i) / (1 + i) for i, f in enumerate([41.2, 61.7, 82.4])) * (.55 + .45 * np.sin(2 * np.pi * w(.09) * t)); x[:n] += dr[:n] * .15
    if layers >= 2: st = sum(np.sign(np.sin(2 * np.pi * w(f) * t)) for f in [82.4, 82.9, 97.9]); st = lp(st, 360) * np.where((t / BEAT % 3) < .7, 1, .1) * .09; x[:n] += st[:n]
    for bar in range(BARS):
        o = bar * 6
        for b in {1: [0, 3], 2: [0, 1.5, 3, 4.5], 3: [0, 1, 2, 3, 4, 5]}[layers]: at(x, taiko(44, .3), (o + b) * BEAT, .85 if b % 3 == 0 else .45)
        if layers >= 2: at(x, ring(T(.8), 250, 8, .1), (o + 3) * BEAT, .22); at(x, taiko(78, .1), (o + 5) * BEAT, .4)
        if layers >= 3 or bar % 4 == 3:
            for b in np.arange(4, 6, .5): at(x, rim(), (o + b) * BEAT, .3)
        if layers >= 3:
            f = [82.4, 82.4, 98, 87.3][bar // 2]; s = T(3 * BEAT); v = sum(np.sin(2 * np.pi * f * m * s + .12 * np.sin(2 * np.pi * 5 * s)) / m for m in (1, 2, 3, 4, 5)) * np.minimum(1, s * 4) * np.minimum(1, (3 * BEAT - s) * 4); at(x, v, o * BEAT, .15)
    x[:SR * 2] += x[n:]
    return x[:n]
for k in (1, 2, 3):
    y = siege(k); save(f"breaker_drums_{k}", drive(y / np.abs(y).max() * 1.2, 1.3), .62 + .08 * k, .002)

# The Oath-Broken: a dry voice behind a visor, spent, more breath than strength. His sword, his candles.
for i in range(3):
    save(f"oath_effort_{i}", room(voice(.44 + .05 * i, [92 + 6 * i, 118 + 7 * i, 84], "u", "aoe"[i], 1.3, .75, SW, .62, .9), .6, .16), .82)
    save(f"oath_pain_{i}", room(voice(.4 + .05 * i, [148 + 9 * i, 122, 88], "aeo"[i], "u", 1.5, .8, HIT, .6, .9), .6, .16), .84)
save("oath_stagger_0", room(voice(1.5, [142, 118, 92, 70], "a", "u", 1.9, .9, LONG, .6, .9), .9, .2), .9)
save("oath_roar_0", room(voice(1.6, [88, 136, 150, 104], "o", "a", 2.2, .7, ([0, .2, .6, 1], [0, 1, .95, 0]), .55, .88), 1.2, .26), .95)
save("oath_death_0", room(voice(2.8, [120, 98, 80, 58], "a", "u", 1.4, 1.3, ([0, .08, .35, .7, 1], [0, 1, .5, .3, 0]), .6, .9), 1.4, .28), .86)
t = T(1.5); save("oath_breath_0", room(bp(noise(1.5), 420, 1500) * (np.exp(-((t - .35) / .2) ** 2) + .8 * np.exp(-((t - 1.0) / .26) ** 2)) * (1 + .4 * np.sin(2 * np.pi * 31 * t)), .5, .15), .4)
t = T(1.6); x = bp(noise(1.6), 1800, 7500) * np.exp(-((t - .22) / .16) ** 2) * .8; at(x, ring(T(1.3), 1420, 9, .5, 2), .28, .8); at(x, thump(T(.4), 170, 80, .06), .02, .8)
save("sword_draw_0", room(drive(x, 1.3), .9, .22), .8)
t = T(2.6); g_ = .45 + .55 * np.abs(np.sin(t * 13 + 2 * np.sin(t * 3.1)))      # two edges bearing on each other
x = (bp(noise(2.6), 2400, 8000) * .6 + sum(np.sin(2 * np.pi * f * t + 1.8 * np.sin(t * (17 + k * 5))) for k, f in enumerate([1310, 1987, 2744])) * .10) * g_ * np.minimum(1, t * 12) * np.minimum(1, (2.6 - t) * 2)
save("blade_grind_0", room(x, .5, .15), .42)
t = T(.9); save("candle_out_0", room(bp(noise(.9), 500, 3200) * np.exp(-((t - .08) / .07) ** 2) + .25 * bp(noise(.9), 3000, 8000) * np.exp(-t / .22), .9, .3), .5)

# His drums: quick and thin, a heartbeat under a rattle, with a low bowed line that climbs as the candles go.
BPM = 138; BEAT = 60 / BPM; BARS = 8; LEN = BARS * 4 * BEAT
def duel_(layers):
    n = int(LEN * SR); x = np.zeros(n + SR * 2); t = np.arange(n + SR * 2) / SR
    w = lambda f: round(f * LEN) / LEN
    dr = sum(np.sin(2 * np.pi * w(f) * t + i) / (1 + i) for i, f in enumerate([49, 73.5, 98, 116.5])) * (.55 + .45 * np.sin(2 * np.pi * w(.14) * t)); x[:n] += dr[:n] * .13
    for bar in range(BARS):
        o = bar * 4
        for b in {1: [0, .5, 2.5], 2: [0, .5, 1.5, 2.5, 3], 3: [0, .5, 1, 1.5, 2.5, 3, 3.5]}[layers]: at(x, taiko(60 if b % 1 == 0 else 72, .14), (o + b) * BEAT, .7 if b == 0 else .42)
        for b in np.arange(0, 4, .5 if layers == 1 else .25): at(x, rim(), (o + b) * BEAT, .10 + .10 * (b % 1 == .5) + .04 * layers)
        if layers >= 2:
            f = [146.8, 155.6, 174.6, 155.6][bar % 4] * (1 if bar < 4 else 1.122); s = T(4 * BEAT); trem = .5 + .5 * np.abs(np.sin(np.pi * s / BEAT * 4))
            v = sum(np.sin(2 * np.pi * f * m * s + .1 * np.sin(2 * np.pi * 5.5 * s)) / m for m in (1, 2, 3, 4, 5)) * trem * np.minimum(1, s * 5) * np.minimum(1, (4 * BEAT - s) * 6); at(x, lp(v, 1400), o * BEAT, .10)
        if layers >= 3: at(x, ring(T(1.0), 930 if bar % 2 else 830, 6, .2, bar), (o + 2) * BEAT, .10); at(x, taiko(44, .3), (o + 2) * BEAT, .6)
    x[:SR * 2] += x[n:]
    return x[:n]
for k in (1, 2, 3):
    y = duel_(k); save(f"oath_drums_{k}", drive(y / np.abs(y).max() * 1.2, 1.3), .60 + .08 * k, .002)
# Guardian Ilyra: a low, clear voice that never shouts. A long staff of ash wood shod with bronze, and light.
for i in range(3):
    save(f"ilyra_effort_{i}", room(voice(.34 + .05 * i, [205 + 12 * i, 262 + 10 * i, 188], "a", "aeo"[i], .5, .5, SW, .10, 1.17), .9, .24), .74)
    save(f"ilyra_pain_{i}", room(voice(.36 + .06 * i, [298 + 16 * i, 252, 196], "aea"[i], "u", .7, .6, HIT, .10, 1.17), .9, .24), .78)
save("ilyra_stagger_0", room(voice(1.3, [272, 236, 198, 168], "a", "u", .8, .8, LONG, .10, 1.17), 1.1, .28), .8)
save("ilyra_roar_0", room(voice(1.5, [176, 236, 264, 220], "o", "a", .5, .45, ([0, .25, .65, 1], [0, 1, .9, 0]), .10, 1.17), 1.6, .4), .8)
t = T(1.7); save("ilyra_breath_0", room(bp(noise(1.7), 750, 2600) * (np.exp(-((t - .4) / .22) ** 2) + .75 * np.exp(-((t - 1.15) / .30) ** 2)), .7, .2), .34)
for i in range(3):      # a blade on the shaft: wood first, then the bronze answering
    t = T(.8); x = sum(np.sin(2 * np.pi * f * t) * np.exp(-t / d) for f, d in [(318 + 20 * i, .05), (742 + 31 * i, .035), (1290, .02)]) * .8 + pad(click(.05, 1500, .008), .8) * 1.5 + ring(t, 1180 + 90 * i, 6, .22, i) * .28
    save(f"staff_ward_{i}", room(drive(x, 1.5), .8, .22), .86)
t = T(1.4); x = thump(t, 150, 58, .10) * 1.2 + pad(click(.06, 900, .012), 1.4) + ring(t, 520, 8, .45, 3) * .34 + sum(np.sin(2 * np.pi * f * t) * np.exp(-t / .06) for f in (286, 655)) * .5
save("staff_ground_0", room(drive(x, 1.5), 1.3, .32), .92)
t = T(.6); x = pad(click(.09, 500, .025), .6) * 1.6 + np.sin(2 * np.pi * 240 * t) * np.exp(-t / .05) + bp(noise(.6), 300, 1400) * np.exp(-t / .07) * 1.3
save("staff_catch_0", room(drive(x, 1.6), .6, .18), .88)
t = T(6.0); x = sum(a * np.sin(2 * np.pi * f * t + i) * np.exp(-t / d) for i, (f, a, d) in enumerate([(98, 1., 3.2), (196.8, .6, 2.6), (235, .45, 2.1), (294.5, .35, 1.7), (393, .3, 1.3), (529, .2, .8), (702, .13, .5)])) * (1 + .1 * np.sin(2 * np.pi * 2.3 * t)); at(x, thump(T(.4), 130, 70, .07), 0, .9)
save("toll_0", room(x, 1.8, .3), .9, .3)
def glass(s, fs, d): t = T(s); return sum(np.sin(2 * np.pi * f * t + 2 * i) * np.exp(-t / (d / (1 + .4 * i))) for i, f in enumerate(fs))
t = T(.7); save("kindle_0", room(glass(.7, [880, 1322, 2217, 2960], .22) * np.minimum(1, t / .02) * .7 + bp(noise(.7), 2500, 7000) * np.exp(-((t - .05) / .05) ** 2) * .3, .9, .3), .5)
for i in range(2): t = T(.55); save(f"light_loose_{i}", room(whoosh(.55, 700, 5200, .28) + glass(.55, [1174 + 60 * i, 1760, 2637], .12) * .35 * np.minimum(1, t / .01), .6, .2), .66)
t = T(1.0); save("light_land_0", room(drive(thump(t, 190, 66, .09) * 1.1 + pad(click(.05, 1800, .008), 1.0) + glass(1.0, [740, 1108, 1661, 2489], .30) * .3, 1.4), .9, .24), .8)
t = T(.75); save("glide_0", room(whoosh(.75, 320, 3600, .35) + glass(.75, [659, 988, 1318], .3) * .18 * np.exp(-((t - .25) / .2) ** 2), .9, .3), .62)

# Her drums: slow three-time, a hand on a frame drum, a choir of two notes; the bell joins at the last.
BPM = 104; BEAT = 60 / BPM; BARS = 8; LEN = BARS * 6 * BEAT / 2
def vigil(layers):
    n = int(LEN * SR); x = np.zeros(n + SR * 3); t = np.arange(n + SR * 3) / SR; h = BEAT / 2
    w = lambda f: round(f * LEN) / LEN
    x[:n] += (sum(np.sin(2 * np.pi * w(f) * t + i) / (1 + i) for i, f in enumerate([73.4, 110, 146.8, 220])) * (.6 + .4 * np.sin(2 * np.pi * w(.1) * t)))[:n] * .12
    for bar in range(BARS):
        o = bar * 6 * h
        for b in {1: [0, 3], 2: [0, 2, 3, 5], 3: [0, 1, 2, 3, 4, 5]}[layers]: at(x, taiko(66 if b in (0, 3) else 92, .12), o + b * h, .8 if b == 0 else .42)
        for b in range(6): at(x, rim(), o + b * h, .07 + .05 * layers * (b % 3 == 2))
        ch = [(293.7, 440), (293.7, 466.2), (261.6, 392), (277.2, 440)][bar // 2 % 4]; s = T(6 * h)
        for f in ch:
            v = sum(np.sin(2 * np.pi * f * m * s + .25 * np.sin(2 * np.pi * 4.6 * s + f)) / m ** 1.6 for m in (1, 2, 3, 4, 5, 6)); v = bp(v, 250, 1500) * np.minimum(1, s * 2.5) * np.minimum(1, (6 * h - s) * 3)
            at(x, v, o, .05 + .035 * layers)
        if layers >= 2 and bar % 2 == 0: at(x, taiko(44, .3), o, .75)
        if layers >= 3 and bar % 2 == 0: at(x, sum(np.sin(2 * np.pi * f * T(2.6)) * np.exp(-T(2.6) / .9) for f in (146.8, 294.6, 352)), o, .16)
    x[:SR * 3] += x[n:]
    return x[:n]
for k in (1, 2, 3):
    y = vigil(k); save(f"ilyra_drums_{k}", drive(y / np.abs(y).max() * 1.15, 1.2), .58 + .08 * k, .002)
# The Astral Warden: a chest the size of a room. Two voices an octave apart that never quite agree, and stone in the throat.
def beast(s, f, grit, air, e, bend=0.):
    t = T(s); k = np.linspace(0, 1, len(f)); f0 = np.interp(t / s, k, f); a_ = np.interp(t / s, e[0], e[1]); y = np.zeros_like(t)
    for m, g_, wob in ((1., 1., 5.3), (.502, .9, 3.1), (1.493, .35, 7.7)):
        ph = 2 * np.pi * np.cumsum(f0 * m * (1 + .025 * np.sin(2 * np.pi * wob * t + m) + .02 * lp(noise(s), 30) * 8)) / SR
        saw = sum(np.sin(ph * h) / h ** .9 for h in range(1, 15)); y += g_ * saw * (1 - grit * .5 * (1 + np.sin(ph * .25)) * .7)
    y = bp(y, 45, 340) * 1.4 + bp(y, 340, 900) * .9 + bp(y, 1100, 2600) * .35
    n_ = noise(s); y += air * (bp(n_, 180, 900) * 1.6 + bp(n_, 900, 3200) * .7) * (.5 + .5 * np.abs(np.sin(2 * np.pi * (19 + 9 * t / s) * t)))
    return drive(y / np.abs(y).max() * a_ * 2.2, 1.5)
UPDN = ([0, .12, .55, .8, 1], [0, 1, .9, .5, 0]); CUT = ([0, .05, .35, 1], [0, 1, .6, 0])
for i in range(3):
    save(f"warden_effort_{i}", room(beast(.75 + .1 * i, [62 + 6 * i, 96 + 8 * i, 58], .7, .55, UPDN), 1.2, .22), .86)
    save(f"warden_pain_{i}", room(beast(.8 + .1 * i, [168 + 22 * i, 134, 82], .5, .6, CUT), 1.3, .24), .88)
save("warden_stagger_0", room(beast(2.1, [150, 122, 84, 56], .7, .7, CUT), 1.6, .26), .92)
save("warden_roar_0", room(beast(2.9, [54, 112, 138, 126, 92, 52], .55, .8, ([0, .1, .3, .7, 1], [0, .8, 1, .85, 0])), 2.2, .34), .98)
save("warden_death_0", room(beast(3.8, [128, 104, 112, 70, 48, 34], .8, 1., ([0, .04, .3, .45, .7, 1], [0, 1, .5, .7, .3, 0])), 2.2, .34), .95)
for i in range(3):      # a sail the size of a house filling
    t = T(.95); e = np.exp(-((t - .30) / .14) ** 2); x = lp(noise(.95), 260) * e * 4.2 + bp(noise(.95), 260, 1100) * np.exp(-((t - .36) / .10) ** 2) * 1.1 + thump(t, 74, 38, .16) * .9
    save(f"wing_beat_{i}", room(drive(x, 1.3), .8, .18), .86)
for i in range(3):
    t = T(.7); x = thump(t, 96 - 6 * i, 40, .13) * 1.3 + lp(noise(.7), 420) * np.exp(-t / .07) * 1.6 + pad(click(.12, 900, .03), .7) * .5
    save(f"dragon_step_{i}", room(drive(x, 1.5), .7, .2), .84)
t = T(2.2); x = thump(t, 88, 27, .5) * 1.6 + lp(noise(2.2), 340) * np.exp(-t / .26) * 2.2 + bp(noise(2.2), 500, 3200) * np.exp(-t / .12) * .8
for q in range(16): at(x, pad(click(.08, 700 + 180 * (q % 5), .02), .1), .12 + .09 * q + .02 * (q % 3), .5 * np.exp(-q / 7))
save("dragon_land_0", room(drive(x, 1.7), 1.6, .3), .98)
def links_(s, n, lo, hi):
    x = np.zeros(int(s * SR))
    for q in range(n): at(x, ring(T(.34), lo + (hi - lo) * R.random(), 6, .07, q) * .5 + pad(click(.03, 1900, .005), .34) * .7, R.random() * (s - .36), .35 + .65 * R.random())
    return x
for i in range(2):
    save(f"chain_drag_{i}", room(links_(1.0, 22, 420, 900) + .25 * bp(noise(1.0), 700, 2600), .6, .16), .6)
    x = links_(1.1, 14, 300, 640); at(x, ring(T(.8), 260, 9, .28, i) * 1.4 + thump(T(.8), 140, 70, .06), .05, 1.); save(f"chain_haul_{i}", room(drive(x, 1.5), .9, .2), .9)

# Its drums: wide and slow, five against four, a low choir under a storm; the last layer never lets go.
BPM = 126; BEAT = 60 / BPM; BARS = 8; LEN = BARS * 4 * BEAT
def sky_(layers):
    n = int(LEN * SR); x = np.zeros(n + SR * 3); t = np.arange(n + SR * 3) / SR
    w = lambda f: round(f * LEN) / LEN
    x[:n] += (sum(np.sin(2 * np.pi * w(f) * t + i) / (1 + i * .8) for i, f in enumerate([41.2, 61.7, 82.4, 123.5])) * (.6 + .4 * np.sin(2 * np.pi * w(.125) * t)))[:n] * .15
    for bar in range(BARS):
        o = bar * 4
        for b in {1: [0, 1.5, 3], 2: [0, .75, 1.5, 2.5, 3], 3: [0, .5, .75, 1.5, 2, 2.5, 3, 3.5]}[layers]: at(x, taiko(48 if b == 0 else 62, .2), (o + b) * BEAT, 1. if b == 0 else .55)
        for b in np.arange(0, 4, .5 if layers == 1 else .25): at(x, rim(), (o + b) * BEAT, .05 + .03 * layers + .06 * (b % 1 == .5))
        ch = [(164.8, 246.9, 329.6), (164.8, 261.6, 329.6), (146.8, 220, 293.7), (155.6, 233.1, 311.1)][bar // 2 % 4]; s = T(4 * BEAT)
        for f in ch[:1 + layers]:
            v = sum(np.sin(2 * np.pi * f * m * s * (1 + .0025 * d_) + .3 * np.sin(2 * np.pi * 4.4 * s + f + d_)) / m ** 1.5 for m in (1, 2, 3, 4, 5, 6) for d_ in (-1, 0, 1))
            at(x, bp(v, 180, 1300) * np.minimum(1, s * 2) * np.minimum(1, (4 * BEAT - s) * 3), o * BEAT, .022 + .016 * layers)
        if layers >= 2: at(x, taiko(36, .45), o * BEAT, .8)
        if layers >= 3 and bar % 2 == 1:
            s = T(2 * BEAT); at(x, bp(sum(np.sin(2 * np.pi * f * m * s) / m for f in (82.4, 123.5) for m in range(1, 9)), 120, 1500) * np.minimum(1, s * 9) * np.minimum(1, (2 * BEAT - s) * 6), (o + 2) * BEAT, .07)
    x[:SR * 3] += x[n:]
    return x[:n]
for k in (1, 2, 3):
    y = sky_(k); save(f"warden_drums_{k}", drive(y / np.abs(y).max() * 1.2, 1.3), .60 + .08 * k, .002)

# --- The Rootbound Monarch: the same kind of throat, but old and hollow, a cave with wood grinding in it ---------------------
def hollow(s, f, e, k=1.):
    x = beast(s, f, .85, .45, e); t = T(s); n = len(t)
    gr = np.zeros(n)
    for q in range(int(s * 26)):      # wood giving, fibre by fibre
        at(gr, pad(click(.05, 420 + 900 * R.random(), .008), .06), R.random() * max(.05, s - .1), .2 + .5 * R.random())
    y = lp(x, 620) * 1.5 + x * .25 + gr[:n] * np.interp(t / s, e[0], e[1]) * .9 * k
    return drive(y, 1.3)
for i in range(3):
    save(f"monarch_effort_{i}", room(hollow(.9 + .1 * i, [46 + 5 * i, 72 + 6 * i, 43], UPDN), 1.5, .28), .88)
    save(f"monarch_pain_{i}", room(hollow(.95 + .1 * i, [112 + 14 * i, 88, 54], CUT, 1.6), 1.5, .28), .9)
save("monarch_stagger_0", room(hollow(2.3, [98, 78, 56, 38], CUT, 1.8), 1.8, .3), .94)
save("monarch_roar_0", room(hollow(3.1, [38, 82, 104, 96, 66, 36], ([0, .1, .3, .7, 1], [0, .8, 1, .85, 0]), 1.2), 2.4, .36), .98)
save("monarch_death_0", room(hollow(4.4, [90, 74, 80, 48, 34, 27], ([0, .04, .3, .45, .7, 1], [0, 1, .5, .7, .3, 0]), 2.), 2.4, .36), .95)

# Its drums: roots. A limping five in the bar on hide and hollow log, a drone that never moves, low men's voices over it.
BPM = 118; BEAT = 60 / BPM; BARS = 8; LEN = BARS * 5 * BEAT
def log_(f, q):
    t = T(.35); return (np.sin(2 * np.pi * f * t) + .5 * np.sin(2 * np.pi * f * 2.76 * t)) * np.exp(-t / .07) + pad(click(.02, 1300 + 200 * q, .004), .35) * .4
def grove_(layers):
    n = int(LEN * SR); x = np.zeros(n + SR * 3); t = np.arange(n + SR * 3) / SR
    w = lambda f: round(f * LEN) / LEN
    x[:n] += (sum(np.sin(2 * np.pi * w(f) * t + i) / (1 + i * .7) for i, f in enumerate([36.7, 55., 73.4, 110.])) * (.65 + .35 * np.sin(2 * np.pi * w(.1) * t)))[:n] * .17
    for bar in range(BARS):
        o = bar * 5
        for b in {1: [0, 3], 2: [0, 1.5, 3, 4], 3: [0, .75, 1.5, 2.5, 3, 3.5, 4, 4.5]}[layers]: at(x, taiko(44 if b in (0, 3) else 58, .22), (o + b) * BEAT, 1. if b in (0, 3) else .5)
        for j, b in enumerate([1, 2, 2.5, 4, 4.5] if layers == 1 else np.arange(0, 5, .5)): at(x, log_([196, 147, 220, 165][(bar + j) % 4], j % 3), (o + b) * BEAT, .10 + .05 * layers)
        s = T(5 * BEAT); f0 = [73.4, 73.4, 87.3, 65.4][bar // 2 % 4]
        for f in (f0, f0 * 1.5, f0 * 2)[:layers]:
            v = sum(np.sin(2 * np.pi * f * m * s * (1 + .003 * d_) + .4 * np.sin(2 * np.pi * 3.6 * s + f + d_)) / m ** 1.2 for m in range(1, 8) for d_ in (-1, 0, 1))
            at(x, bp(v, 110, 900) * np.minimum(1, s * 1.6) * np.minimum(1, (5 * BEAT - s) * 2.5), o * BEAT, .035 + .02 * layers)
        if layers >= 3: at(x, taiko(34, .5), o * BEAT, .85)
    x[:SR * 3] += x[n:]
    return x[:n]
for k in (1, 2, 3):
    y = grove_(k); save(f"monarch_drums_{k}", drive(y / np.abs(y).max() * 1.2, 1.3), .60 + .08 * k, .002)
print(len(os.listdir(OUT)), "files")
