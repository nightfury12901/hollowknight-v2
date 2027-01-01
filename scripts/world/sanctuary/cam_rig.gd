extends RefCounted
## The lens behind Kael, made to move like something with weight. sanctuary_game.gd asks it three things a frame:
##   where the pivot is, how long the arm may be, and how the picture shakes.
## It looks to the sides before the view gets there, comes in quickly but never in one frame, waits a moment before it
## goes out again, and lets a pillar pass between it and him. `--old-camera` plays as before.

const ANG := [9.0, 21.0]          # degrees to each side where it looks ahead
const AHEAD := [0.07, 0.15, 0.25, 0.37]      # seconds: where the arm will be then, at the rate it is turning now
const IN_SOON := 0.17             # seconds (about) to come in for something it has seen coming
const IN_NOW := 0.055             # and for something already in the way
const OUT := 0.42
const WAIT := 0.22                # clear for this long before it goes out
const THIN := 1.3                 # what is thinner than this may pass in front of it
const PASS := 0.24                # for this long

var length := 5.0
var vel := 0.0
var _clear := 0.0
var _blocked := 0.0
var _yaw := 0.0
var _turn := 0.0
var _at := Vector3.ZERO
var _off := Vector3.ZERO          # how far the pivot still is from where it is going
var _was := Vector3.ZERO
var _noise := FastNoiseLite.new()
var _t := 0.0
var _dir := Vector3.ZERO           # which way the arm pointed last frame
var _spin := Vector3.ZERO         # how it turns, radians a second about this
var _go := Vector3.ZERO           # how the pivot travels
var _from := Vector3.ZERO
var why := ""                    # tests read what it did last

var old_look := OS.get_cmdline_user_args().has("--old-ahead")
static func off() -> bool: return OS.get_cmdline_user_args().has("--old-camera")

func _init() -> void:
	_noise.frequency = 1.0
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH

## The pivot steps down from his head when his head is against a wall. The step is taken over a few frames.
func pivot(want: Vector3, focus: Vector3, delta: float) -> Vector3:
	var rel := want - focus
	if delta >= 0.5:
		_off = rel
	else:
		_off = _off.lerp(rel, 1.0 - exp(-delta * 13.0))
	return focus + _off

func _damp(to: float, time: float, delta: float) -> void:      # critically damped: no overshoot, no corner
	var w := 2.0 / time
	var x := w * delta
	var e := 1.0 / (1.0 + x + 0.48 * x * x + 0.235 * x * x * x)
	var c := length - to
	var k := (vel + w * c) * delta
	vel = (vel - w * k) * e
	length = to + (c + k) * e

## Something at his shoulder on the side the lens is: rather than dive into his neck, it slides across his back.
## Gives back where the lens should be. `reach` = how far to the side it stands now.
var across := 1.0
func slide(g, space, from: Vector3, desired: Vector3, yaw: float, reach: float, exclude: Array[RID], delta: float) -> Vector3:
	if space == null or delta >= 0.5:
		across = 1.0
		return desired
	var side := Basis(Vector3.UP, yaw).x * reach
	var full := (desired - from).length()
	var best := 1.0
	var got: float = g._cam_sweep(space, from, desired, exclude)
	if got < full * 0.62:
		for k in [0.35, -0.3, -1.0]:
			var l: float = g._cam_sweep(space, from, desired - side * (1.0 - float(k)), exclude)
			if l > got + 0.5:
				got = l
				best = k
			if l > full * 0.85:
				break
	across = lerpf(across, best, 1.0 - exp(-delta * (11.0 if best < across else 1.8)))
	return desired - side * (1.0 - across)

func reset(l: float) -> void:
	length = l
	vel = 0.0
	_clear = 1.0
	_blocked = 0.0

## How long the arm is this frame. `g` has _cam_sweep and _cam_overlaps.
func arm(g, space, from: Vector3, desired: Vector3, yaw: float, exclude: Array[RID], delta: float) -> float:
	var line := desired - from
	var full := line.length()
	var allowed: float = g._cam_sweep(space, from, desired, exclude)
	if delta >= 0.5 or space == null:
		_yaw = yaw
		_at = from
		_from = from
		_dir = line.normalized()
		_spin = Vector3.ZERO
		_go = Vector3.ZERO
		reset(allowed)
		return allowed
	var before := length
	var floor_ := allowed      # as far as nothing at all is in the way
	if allowed < 1.0 and full > 1.5:      # his shoulder brushes a wall: that is no reason to look out of his collar
		var x := Basis(Vector3.UP, yaw).x
		for n in [x * -0.4, x * 0.4, Vector3.UP * 0.35]:
			if g._cam_sweep(space, from, from + n, exclude) < (0.3 if old_look else n.length() - 0.001):      # it has to get there: a sweep that begins inside a shelf does not see the shelf
				continue
			allowed = maxf(allowed, g._cam_sweep(space, from + n, desired, exclude))
			if allowed > full * 0.8:
				break
		allowed = minf(allowed, full)
	var rate := wrapf(yaw - _yaw, -PI, PI) / maxf(delta, 0.0001)
	_yaw = yaw
	# walking across the picture brings things in from the side as well
	var side := Basis(Vector3.UP, yaw).x
	rate -= clampf((from - _at).dot(side) / maxf(delta, 0.0001), -9.0, 9.0) / maxf(full, 2.0)
	_at = from
	_turn = lerpf(_turn, rate, 1.0 - exp(-delta * 9.0))
	var soon := allowed
	why = ""
	for i in ANG.size():
		for s in [-1.0, 1.0]:
			var w := 0.12 + 0.85 * clampf(_turn * s / 1.3, 0.0, 1.0) * (1.0 if i == 0 else 0.7)
			if w < 0.2 and i == 1:
				continue
			var l: float = g._cam_sweep(space, from, from + Basis(Vector3.UP, deg_to_rad(float(ANG[i])) * s) * line, exclude)
			soon = minf(soon, lerpf(full, l, w))
	soon = maxf(soon, minf(allowed, 1.1))
	# What will be across the arm in a moment, and how fast it must shorten to have gone in by then.
	var need := 0.0
	if not old_look and full > 0.4:
		var dn := line / full
		var ax := _dir.cross(dn)
		var an := ax.length()
		_spin = _spin.lerp(ax / an * asin(minf(an, 1.0)) / maxf(delta, 0.0001) if an > 0.00002 else Vector3.ZERO, 1.0 - exp(-delta * 26.0))
		_go = _go.lerp(((from - _from) / maxf(delta, 0.0001)).limit_length(12.0), 1.0 - exp(-delta * 20.0))
		_dir = dn
		_from = from
		var rate_ := _spin.length()
		if rate_ > 0.12 or _go.length() > 0.8:
			for t in AHEAD:
				var l2: Vector3 = line.rotated(_spin / rate_, minf(rate_ * t, 1.2)) if rate_ > 0.12 else line
				var f2: Vector3 = from + _go * t
				if g._cam_overlaps(space, f2, exclude):
					break
				var got: float = g._cam_sweep(space, f2, f2 + l2, exclude)
				if got < length - 0.03:
					need = maxf(need, (length - maxf(got - 0.06, 0.3)) / t)
	if need > 0.0 and allowed >= length - 0.01:
		_clear = 0.0
		_blocked = 0.0
		vel = lerpf(vel, -minf(need, 13.0), 1.0 - exp(-delta * 34.0))
		length = minf(maxf(length + vel * delta, 0.3), allowed)
		why = "ahead %.1f" % need
		return clampf(length, 0.0, full)
	if length > full + 0.02 and allowed >= full:
		_damp(full, IN_SOON, delta)
	elif allowed < length - 0.01:
		_clear = 0.0
		_blocked += delta
		why = "blocked len %.2f allowed %.2f " % [length, allowed]
		var thin := _thin(space, from, from + line / maxf(full, 0.001) * length, exclude)
		if thin and _blocked < PASS and g.current_encounter == "":
			_damp(maxf(soon, length - 0.4), 0.3, delta)
		else:
			_damp(allowed, IN_NOW * 2.0 if thin else IN_NOW, delta)
		# wherever it is on the way, it is never inside anything
		var n := 0
		while length > floor_ and n < 48 and _in(g, space, from + line / maxf(full, 0.001) * length, exclude):
			length -= 0.1
			vel = minf(vel, 0.0)
			n += 1
		why += "thin %s pushed %d -> %.2f" % [thin, n, length]
		length = maxf(length, floor_ if old_look else minf(before, floor_))
	else:
		_blocked = 0.0
		if soon < length - 0.02:
			_clear = 0.0
			_damp(soon, IN_SOON, delta)
		elif soon > length + 0.02:
			_clear += delta
			if _clear > WAIT:
				_damp(soon, OUT, delta)
			else:
				_damp(length, 0.1, delta)
		else:
			_damp(soon, OUT, delta)
		length = minf(length, allowed)
		if floor_ < allowed:
			var n := 0
			while length > floor_ and n < 24 and _in(g, space, from + line / maxf(full, 0.001) * length, exclude):
				length -= 0.12
				n += 1
			why = "shoulder %d" % n
			length = maxf(length, floor_ if old_look else minf(before, floor_))
	return clampf(length, 0.0, full)

func _in(g, space, p: Vector3, exclude: Array[RID]) -> bool:
	return g._cam_overlaps(space, p, exclude) if old_look else g._cam_inside(space, p, exclude)

## Is the thing between him and the lens something one sees past in a moment (a pillar, a post), or the ground?
func _thin(space: PhysicsDirectSpaceState3D, a: Vector3, b: Vector3, exclude: Array[RID]) -> bool:
	var q := PhysicsRayQueryParameters3D.create(a, b, 1 | 2 | 8, exclude)
	var h := space.intersect_ray(q)
	if h.is_empty():
		return true
	q = PhysicsRayQueryParameters3D.create(b, a, 1 | 2 | 8, exclude)
	var k := space.intersect_ray(q)
	return not k.is_empty() and (h["position"] as Vector3).distance_to(k["position"]) < THIN

## A shake that is one movement and not a new place every frame. Metres across the lens, and a little roll.
func shake(amount: float, delta: float) -> Vector3:
	_t += delta * 21.0
	return Vector3(_noise.get_noise_2d(_t, 0.0), _noise.get_noise_2d(_t, 40.0), 0.35 * _noise.get_noise_2d(_t, 80.0)) * amount * 1.5
