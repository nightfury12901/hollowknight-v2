extends SkeletonModifier3D
## A cloak that hangs. The moves a boss was lent (lent_moves.gd) know nothing of cloaks, so the cloth stayed in whatever
## shape the last of its own moves had left it: flat out behind, as often as not. Here its four bones are a chain with
## weight: they fall, they trail behind a rush, they swing on after a turn, and they keep off the legs and the floor.
## `--old-cloaks` leaves them to the clips.

const HEAVY := 17.0          # how it falls, metres a second a second: wet cloth
const DRAG := 4.2
const FAST := 6.5            # metres a second at most
const LIFT := 0.62           # its slope at the most: about thirty degrees below level

var _b: Array[int] = []
var _p := PackedVector3Array()        # the ends of the bones, in the world
var _o := PackedVector3Array()
var _len := PackedFloat32Array()
var _off := PackedFloat32Array()      # how far behind the hips each hangs at rest
var _hips := -1
var _legs: Array[int] = []
var _up := -1
var _root := Vector3.INF
var _k := 1.0
var _s := 1.0                         # which way his back is, along the skeleton's own z
var _t := 0.0

static func give(sk: Skeleton3D) -> void:
	if sk == null or sk.find_bone("cloak_01") < 0 or "--old-cloaks" in OS.get_cmdline_user_args():
		return
	var n = load("res://scripts/combat/mantle.gd").new()
	n.name = "Mantle"
	sk.add_child(n)

static func _any(sk: Skeleton3D, names: Array) -> int:
	for n in names:
		var i := sk.find_bone(n)
		if i >= 0:
			return i
	return -1

func _ready() -> void:
	var sk := get_skeleton()
	for i in 4:
		var x := sk.find_bone("cloak_%02d" % (i + 1))
		if x < 0:
			active = false
			return
		_b.append(x)
	_up = sk.get_bone_parent(_b[0])
	_hips = _any(sk, ["hips", "pelvis", "Hips"])
	for n in [["thigh.L", "thigh_l"], ["thigh.R", "thigh_r"], ["shin.L", "calf_l"], ["shin.R", "calf_r"], ["foot.L", "foot_l"], ["foot.R", "foot_r"]]:
		_legs.append(_any(sk, n))
	if _hips < 0 or _up < 0:
		active = false
		return
	var hz := sk.get_bone_global_rest(_hips).origin.z
	for i in 4:
		var a := sk.get_bone_global_rest(_b[i]).origin
		var e := _end(sk, i)
		_len.append(a.distance_to(e))
		_off.append(e.z - hz)
	_s = signf(_off[1]) if absf(_off[1]) > 0.001 else 1.0
	for i in 4:
		_off[i] *= _s
	_p.resize(4)
	_o.resize(4)

func _end(sk: Skeleton3D, i: int) -> Vector3:
	if i < 3:
		return sk.get_bone_global_rest(_b[i + 1]).origin
	var a := sk.get_bone_global_rest(_b[2]).origin
	var b := sk.get_bone_global_rest(_b[3]).origin
	return b + (b - a)

func _process_modification() -> void:
	var sk := get_skeleton()
	if _p.size() < 4:
		return
	var dt := minf(get_process_delta_time(), 0.05)
	var t := sk.global_transform
	_k = t.basis.get_scale().y
	var par := sk.get_bone_global_pose(_up)
	var first := par * sk.get_bone_rest(_b[0])
	var root := t * first.origin
	if _root == Vector3.INF or _root.distance_to(root) > 1.6:      # put somewhere else: it hangs there already
		for i in 4:
			_p[i] = root + Vector3.DOWN * _sum(i)
			_o[i] = _p[i]
	_root = root
	_t += dt
	# Behind is where his hips are turned; bent double, it is still where his back is.
	var turn := (sk.get_bone_global_pose(_hips).basis.orthonormalized() * sk.get_bone_global_rest(_hips).basis.orthonormalized().inverse())
	var back := (t.basis.orthonormalized() * turn.z * _s) * Vector3(1, 0, 1)
	back = back.normalized() if back.length() > 0.2 else (t.basis.orthonormalized().z * _s * Vector3(1, 0, 1)).normalized()
	var hips := t * sk.get_bone_global_pose(_hips).origin
	var floor_y := t.origin.y + 0.035 * _k
	var step := dt / 2.0
	for s in 2:
		for i in 4:
			var v := ((_p[i] - _o[i]) * exp(-DRAG * step)).limit_length(FAST * step)
			_o[i] = _p[i]
			_p[i] += v + (Vector3.DOWN * HEAVY + back * (0.7 * sin(_t * 1.9 + i * 0.8))) * step * step
		for r in 4:
			var a := root
			for i in 4:
				# off the hips, then off whichever part of a leg is at its height
				var need := _off[i] * _k * 0.92
				var low := 0.0
				for q in 6:
					if _legs[q] >= 0:
						var l := t * sk.get_bone_global_pose(_legs[q]).origin
						var near := 1.0 - clampf(absf(l.y - _p[i].y) / (0.38 * _k), 0.0, 1.0)
						low = maxf(low, ((l - hips).dot(back) + 0.13 * _k) * near)
				var off := maxf(need, low) - (_p[i] - hips).dot(back)
				if off > 0.0:
					_p[i] += back * off
					_o[i] += back * off      # pushed, not thrown
				_p[i].y = maxf(_p[i].y, floor_y)
				var d := _p[i] - a
				var flat := Vector2(d.x, d.z).length()
				if d.y > -flat * LIFT and _p[i].y > floor_y + 0.05:      # a rush lifts it so far and no further
					d.y = -flat * LIFT
				var len_ := _len[i] * _k
				_p[i] = a + (d / d.length() if d.length() > 0.001 else Vector3.DOWN) * len_
				a = _p[i]
	var inv := t.affine_inverse()
	var a2 := first.origin
	var up_ := par
	for i in 4:
		var rest := up_ * sk.get_bone_rest(_b[i])
		rest.origin = a2 if i > 0 else rest.origin
		var was := (rest.basis.orthonormalized() * (sk.get_bone_global_rest(_b[i]).basis.orthonormalized().inverse() * (_end(sk, i) - sk.get_bone_global_rest(_b[i]).origin))).normalized()
		var e := inv * _p[i]
		var now := (e - rest.origin).normalized()
		if was.dot(now) > -0.999:
			rest.basis = Basis(Quaternion(was, now)) * rest.basis
		sk.set_bone_global_pose(_b[i], rest)
		up_ = rest
		a2 = e

func _sum(i: int) -> float:
	var s := 0.0
	for j in i + 1:
		s += _len[j] * _k
	return s
