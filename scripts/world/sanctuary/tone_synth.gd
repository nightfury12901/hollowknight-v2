extends RefCounted
## Tiny offline synthesizer for the region's audio cues. The project has no audio assets yet, so
## bells, chimes and rumbles are generated as 16-bit mono AudioStreamWAV once and cached.

const RATE := 22050
static var _cache: Dictionary = {}

static func _make(key: String, seconds: float, sampler: Callable) -> AudioStreamWAV:
	if _cache.has(key):
		return _cache[key]
	var n := int(seconds * RATE)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in range(n):
		var t := float(i) / RATE
		var v := clampf(float(sampler.call(t, seconds)), -1.0, 1.0)
		data.encode_s16(i * 2, int(v * 32000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.stereo = false
	s.data = data
	_cache[key] = s
	return s

## Struck bronze bell: inharmonic partials with a long decay.
static func bell(freq: float) -> AudioStreamWAV:
	return _make("bell%.1f" % freq, 3.2, func(t: float, _d: float) -> float:
		var env := exp(-t * 1.25)
		var strike := exp(-t * 18.0)
		return (sin(TAU * freq * t) * 0.55 + sin(TAU * freq * 2.76 * t) * 0.22 * exp(-t * 2.5) + sin(TAU * freq * 5.4 * t) * 0.12 * strike + sin(TAU * freq * 0.5 * t) * 0.18) * env * 0.8)

static func chime(freq: float) -> AudioStreamWAV:
	return _make("chime%.1f" % freq, 1.2, func(t: float, _d: float) -> float:
		return (sin(TAU * freq * t) * 0.6 + sin(TAU * freq * 1.5 * t) * 0.25) * exp(-t * 3.5) * minf(1.0, t * 200.0))

## Two detuned bells at once: the "wrong" answer.
static func clash() -> AudioStreamWAV:
	return _make("clash", 1.8, func(t: float, _d: float) -> float:
		return (sin(TAU * 311.0 * t) + sin(TAU * 329.0 * t) + sin(TAU * 466.0 * t) * 0.5) * 0.28 * exp(-t * 2.2))

## Low stone grind for doors, lifts and mechanisms.
static func rumble(seconds: float) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var noise := PackedFloat32Array()
	noise.resize(int(seconds * RATE) + 1)
	var lp := 0.0
	for i in range(noise.size()):
		lp = lerpf(lp, rng.randf_range(-1.0, 1.0), 0.02)
		noise[i] = lp
	return _make("rumble%.1f" % seconds, seconds, func(t: float, d: float) -> float:
		var i := mini(int(t * RATE), noise.size() - 1)
		var env := minf(1.0, t * 4.0) * minf(1.0, (d - t) * 2.0)
		return (noise[i] * 6.0 + sin(TAU * 48.0 * t) * 0.25) * env * 0.7)
