extends RefCounted
## Combat foley, synthesised once and cached (the project ships no audio files yet).
## Every material answers the blade differently: metal rings, stone cracks, bark thuds and
## splinters, flesh is a short wet thump, spirits hiss. Swings are filtered noise sweeps.
## Played through a small pool of AudioStreamPlayer3D owned by the caller.

const RATE := 22050
static var _cache: Dictionary = {}

static func _noise(n: int, seed_v: int) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var a := PackedFloat32Array()
	a.resize(n)
	for i in range(n):
		a[i] = rng.randf_range(-1.0, 1.0)
	return a

static func _wav(key: String, seconds: float, sampler: Callable) -> AudioStreamWAV:
	if _cache.has(key):
		return _cache[key]
	var n := int(seconds * RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in range(n):
		var v := clampf(float(sampler.call(i, float(i) / RATE)), -1.0, 1.0)
		data.encode_s16(i * 2, int(v * 30000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.data = data
	_cache[key] = s
	return s

## One-pole low-pass over a noise buffer, cutoff swept from c0 to c1 (0..1 per-sample coefficient).
static func _filtered(n: int, seed_v: int, c0: float, c1: float) -> PackedFloat32Array:
	var src := _noise(n, seed_v)
	var lp := 0.0
	var lp2 := 0.0
	for i in range(n):
		var c := lerpf(c0, c1, float(i) / float(n))
		lp = lerpf(lp, src[i], c)
		lp2 = lerpf(lp2, lp, c)
		src[i] = lp2
	return src

static func get_sound(name: String) -> AudioStreamWAV:
	match name:
		"swing_light":
			var nz := _filtered(int(0.22 * RATE), 11, 0.05, 0.35)
			return _wav(name, 0.22, func(i: int, t: float) -> float:
				return nz[i] * 5.0 * sin(PI * clampf(t / 0.22, 0.0, 1.0)) ** 2)
		"swing_heavy":
			var nz := _filtered(int(0.42 * RATE), 12, 0.02, 0.22)
			return _wav(name, 0.42, func(i: int, t: float) -> float:
				return (nz[i] * 7.0 + sin(TAU * 70.0 * t) * 0.15) * sin(PI * clampf(t / 0.42, 0.0, 1.0)) ** 1.5)
		"hit_metal":
			var nz := _noise(int(0.6 * RATE), 21)
			return _wav(name, 0.6, func(i: int, t: float) -> float:
				var ring := sin(TAU * 1380.0 * t) * 0.32 + sin(TAU * 2210.0 * t) * 0.22 + sin(TAU * 3470.0 * t) * 0.12 * exp(-t * 14.0)
				return ring * exp(-t * 6.5) + nz[i] * 0.55 * exp(-t * 60.0) + sin(TAU * 110.0 * t) * 0.35 * exp(-t * 22.0))
		"hit_stone":
			var nz := _filtered(int(0.45 * RATE), 22, 0.35, 0.08)
			return _wav(name, 0.45, func(i: int, t: float) -> float:
				return nz[i] * 3.2 * exp(-t * 11.0) + sin(TAU * 62.0 * t) * 0.6 * exp(-t * 16.0) + sin(TAU * 420.0 * t) * 0.12 * exp(-t * 40.0))
		"hit_wood":
			var nz := _filtered(int(0.4 * RATE), 23, 0.25, 0.06)
			return _wav(name, 0.4, func(i: int, t: float) -> float:
				return sin(TAU * 140.0 * t + sin(TAU * 31.0 * t) * 2.0) * 0.6 * exp(-t * 18.0) + nz[i] * 2.4 * exp(-t * 9.0))
		"hit_flesh":
			var nz := _filtered(int(0.3 * RATE), 24, 0.18, 0.05)
			return _wav(name, 0.3, func(i: int, t: float) -> float:
				return sin(TAU * 85.0 * t) * 0.7 * exp(-t * 20.0) + nz[i] * 3.0 * exp(-t * 14.0))
		"hit_spirit":
			var nz := _filtered(int(0.55 * RATE), 25, 0.5, 0.1)
			return _wav(name, 0.55, func(i: int, t: float) -> float:
				return (nz[i] * 1.6 + sin(TAU * (900.0 - 600.0 * t) * t) * 0.22) * exp(-t * 5.0))
		"parry":
			var nz := _noise(int(0.9 * RATE), 31)
			return _wav(name, 0.9, func(i: int, t: float) -> float:
				var ring := sin(TAU * 1760.0 * t) * 0.35 + sin(TAU * 2637.0 * t) * 0.25 + sin(TAU * 990.0 * t) * 0.25
				return ring * exp(-t * 4.0) + nz[i] * 0.7 * exp(-t * 80.0))
		"guard":
			var nz := _filtered(int(0.3 * RATE), 32, 0.3, 0.05)
			return _wav(name, 0.3, func(i: int, t: float) -> float:
				return sin(TAU * 620.0 * t) * 0.3 * exp(-t * 18.0) + nz[i] * 2.0 * exp(-t * 16.0) + sin(TAU * 90.0 * t) * 0.4 * exp(-t * 20.0))
		"tell":
			return _wav(name, 0.35, func(_i: int, t: float) -> float:
				return (sin(TAU * 2900.0 * t) * 0.25 + sin(TAU * 4350.0 * t) * 0.12) * exp(-t * 11.0))
		"tell_red":
			return _wav(name, 0.5, func(_i: int, t: float) -> float:
				return (sin(TAU * 330.0 * t) + sin(TAU * 349.0 * t) * 0.8) * 0.3 * exp(-t * 5.0) * minf(1.0, t * 80.0))
		"void":
			var nz := _filtered(int(0.8 * RATE), 41, 0.02, 0.3)
			return _wav(name, 0.8, func(i: int, t: float) -> float:
				return (nz[i] * 5.0 + sin(TAU * (55.0 + 90.0 * t) * t) * 0.4) * sin(PI * clampf(t / 0.8, 0.0, 1.0)))
		"severance":
			var nz := _filtered(int(1.6 * RATE), 42, 0.01, 0.12)
			return _wav(name, 1.6, func(i: int, t: float) -> float:
				return (nz[i] * 6.0 + sin(TAU * 41.0 * t) * 0.45 + sin(TAU * 82.5 * t) * 0.2) * minf(1.0, t * 6.0) * exp(-t * 1.1))
		"slam":
			var nz := _filtered(int(0.9 * RATE), 43, 0.3, 0.02)
			return _wav(name, 0.9, func(i: int, t: float) -> float:
				return sin(TAU * 46.0 * t) * 0.8 * exp(-t * 5.0) + nz[i] * 4.0 * exp(-t * 6.0))
		"roar":
			var nz := _filtered(int(1.2 * RATE), 44, 0.05, 0.02)
			return _wav(name, 1.2, func(i: int, t: float) -> float:
				return (nz[i] * 5.0 + sin(TAU * (95.0 + 20.0 * sin(t * 30.0)) * t) * 0.3) * sin(PI * clampf(t / 1.2, 0.0, 1.0)))
		"bow":
			return _wav(name, 0.3, func(_i: int, t: float) -> float:
				return sin(TAU * (240.0 - 120.0 * t) * t) * 0.5 * exp(-t * 14.0))
		"death":
			var nz := _filtered(int(1.0 * RATE), 45, 0.1, 0.01)
			return _wav(name, 1.0, func(i: int, t: float) -> float:
				return nz[i] * 4.0 * exp(-t * 3.0) + sin(TAU * 58.0 * t) * 0.4 * exp(-t * 4.0))
	return _wav("silence", 0.05, func(_i: int, _t: float) -> float:
		return 0.0)

static func hit_sound_for(material: String) -> String:
	match material:
		"metal":
			return "hit_metal"
		"stone":
			return "hit_stone"
		"wood":
			return "hit_wood"
		"spirit":
			return "hit_spirit"
	return "hit_flesh"
