extends SkeletonModifier3D
## Life on top of the Monarch's clips. It watches Kael, it breathes, it leans into what it does, and every cut moves the
## whole weight of it: a spring through spine, chest, neck and head. The clips are never changed, and hitboxes read them.

var aim := Vector3.ZERO        # what it watches (world)
var look := 1.0
var lean := 0.0                # radians forward
var effort := 0.0
var _v := Vector3.ZERO         # angular speed and angle of the recoil (world axis)
var _a := Vector3.ZERO
var _yaw := 0.0
var _pitch := 0.0
var _lean := 0.0
var _t := 0.0
var _b := {}
var pace := 0.0                # m/s it is running at; 0 = the clips have its legs
var crouch := 0.0              # gathered to spring
var stepped := false           # a foot came down (the boss reads it and clears it)
var _run := 0.0
var _crouch := 0.0
var _ph := 0.0
var _shown := 0.0
var _push := Vector3.ZERO      # where a blow has shoved its weight (world), springs back
var _pushv := Vector3.ZERO
const STRIDE := 5.2            # metres to two steps

func setup(sk: Skeleton3D) -> void:
	for n in ["hips", "spine", "chest", "neck", "head", "upperarm_l", "forearm_l", "hand_l", "thigh_l", "shin_l", "foot_l", "upperarm_r", "forearm_r", "hand_r", "thigh_r", "shin_r", "foot_r"]:
		_b[n] = sk.find_bone(n)
	_feel_legs(sk)

## Struck along `d`, `k` is 1 for an ordinary cut.
func kick(d: Vector3, k: float) -> void:
	_v += Vector3.UP.cross(d.normalized()) * 4.6 * k + Vector3.UP * randf_range(-3.0, 3.0) * k
	_pushv += d.normalized() * 2.6 * k

## The clips were made standing, kneeling and lunging at different heights. Whatever part of a leg is lowest is brought
## to the floor, and the whole weight of it with that. The soles, toes, shins and knees are read from the body's own surface.
var plant := true
var floor_at := NAN            # the floor in the world; without it, the skeleton's own foot
var sunk := 0.0
var off_floor := 0.0           # how high the lowest of it is, as drawn (for the tests)
var _under := {}               # bone -> the outermost points of the skin it carries, in its own space
var _fresh := true
func _feel_legs(sk: Skeleton3D) -> void:
	var legs := {}
	for i in sk.get_bone_count():
		var up := i
		while up >= 0:
			if up == _b["shin_l"] or up == _b["shin_r"]:
				legs[i] = []
				break
			up = sk.get_bone_parent(up)
	for c in sk.get_children():
		var mi := c as MeshInstance3D
		if mi == null or mi.mesh == null or mi.skin == null:
			continue
		var bind := {}
		var bone := {}
		for k in mi.skin.get_bind_count():
			var bi := mi.skin.get_bind_bone(k)
			if bi < 0:
				bi = sk.find_bone(mi.skin.get_bind_name(k))
			bone[k] = bi
			bind[k] = mi.skin.get_bind_pose(k)
		for q in mi.mesh.get_surface_count():
			var mt := mi.mesh.surface_get_material(q)
			if mt == null or not mt.resource_name.contains("monarch_body"):      # its stone, not the bark and roots that hang from it
				continue
			var arr := mi.mesh.surface_get_arrays(q)
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			if arr[Mesh.ARRAY_BONES] == null or vs.is_empty():
				continue
			var bs: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var ws: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			var per := bs.size() / vs.size()
			for v in range(0, vs.size(), maxi(1, vs.size() / 9000)):
				var best := v * per
				for o in range(1, per):
					if ws[v * per + o] > ws[best]:
						best = v * per + o
				var k2 := bs[best]
				if legs.has(bone.get(k2, -1)):
					legs[bone[k2]].append((bind[k2] as Transform3D) * vs[v])
	var dirs := []
	for x in [-1, 0, 1]:
		for y in [-1, 0, 1]:
			for z in [-1, 0, 1]:
				if x != 0 or y != 0 or z != 0:
					dirs.append(Vector3(x, y, z).normalized())
	for b in legs:
		var pts: Array = legs[b]
		if pts.size() < 8:
			continue
		var out := PackedVector3Array()
		for d in dirs:
			var far := []
			for p in pts:
				far.append((p as Vector3).dot(d))
			var order := range(pts.size())
			order.sort_custom(func(m, n): return far[m] > far[n])
			out.append(pts[order[int(pts.size() * 0.03)]])      # not the very tip: thin roots trail from it and may lie in the earth
		_under[b] = out

func lowest(sk: Skeleton3D) -> float:
	var low := 99.0
	for b in _under:
		var x := sk.get_bone_global_pose(b)
		for p in _under[b]:
			low = minf(low, (x * p).y)
	return low

func _ground(sk: Skeleton3D, delta: float) -> void:
	if _b["hips"] < 0 or _under.is_empty():
		return
	var fl := 0.0
	if not is_nan(floor_at):
		fl = (floor_at - sk.global_position.y) / maxf(0.01, sk.global_basis.get_scale().y)
	var want := clampf(fl - lowest(sk), -1.6, 0.7) if plant else 0.0
	sunk = want if _fresh else lerpf(sunk, want, 1.0 - exp(-delta * 16.0))
	_fresh = false
	var hp := sk.get_bone_global_pose(_b["hips"])
	hp.origin.y += sunk
	sk.set_bone_global_pose(_b["hips"], hp)
	off_floor = lowest(sk) - fl

static func _spin(sk: Skeleton3D, i: int, axis: Vector3, an: float) -> void:
	if i < 0 or absf(an) < 0.0004:
		return
	var p := sk.get_bone_global_pose(i)
	p.basis = Basis(axis, an) * p.basis
	sk.set_bone_global_pose(i, p)

func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	if sk == null or _b.is_empty():
		return
	delta = minf(delta, 0.05)
	_t += delta
	_v += (-_a * 95.0 - _v * 9.0) * delta
	_a = (_a + _v * delta).limit_length(0.62)
	var inv := sk.global_basis.orthonormalized().inverse()
	var up := (inv * Vector3.UP).normalized()
	var right := Vector3.RIGHT
	_pushv += (-_push * 110.0 - _pushv * 13.0) * delta
	_push = (_push + _pushv * delta).limit_length(0.4)
	_legs(sk, delta)
	_ground(sk, delta)
	if _push.length() > 0.002 and _b["hips"] >= 0:      # its weight goes back off its feet, and comes again
		var hp := sk.get_bone_global_pose(_b["hips"])
		hp.origin += (sk.global_transform.affine_inverse().basis * _push)
		sk.set_bone_global_pose(_b["hips"], hp)
	_lean = lerpf(_lean, lean, 1.0 - exp(-delta * 6.0))
	var breath := sin(_t * (1.7 + 1.6 * effort)) * (0.018 + 0.03 * effort)
	_spin(sk, _b["spine"], right, -_lean * 0.6 + breath * 0.5)
	_spin(sk, _b["chest"], right, -_lean * 0.4 + breath)
	_spin(sk, _b["chest"], up, sin(_t * 0.8) * 0.03)
	var axis := inv * _a
	var an := axis.length()
	if an > 0.001:
		axis /= an
		_spin(sk, _b["spine"], axis, an * 0.55)
		_spin(sk, _b["chest"], axis, an * 0.5)
		_spin(sk, _b["neck"], axis, -an * 0.35)
		_spin(sk, _b["head"], axis, an * 0.9)
	if _b["head"] >= 0:
		var h := sk.global_transform * sk.get_bone_global_pose(_b["head"]).origin
		var to := inv * (aim - h)
		var flat := Vector2(to.x, to.z).length()
		var y := clampf(atan2(-to.x, -to.z), -1.15, 1.15) if to.z < 0.0 or flat < 0.5 else signf(-to.x) * 1.15
		_yaw = lerpf(_yaw, y * look, 1.0 - exp(-delta * 5.0))
		_pitch = lerpf(_pitch, clampf(atan2(to.y, flat), -0.6, 0.35) * look, 1.0 - exp(-delta * 5.0))
		_spin(sk, _b["neck"], up, _yaw * 0.4)
		_spin(sk, _b["head"], up, _yaw * 0.6)
		_spin(sk, _b["head"], Basis(up, _yaw) * right, _pitch * 0.75)

## Set bone `i` to its rest pose turned `an` about the body's own right-hand axis (then `more`), `w` of the way.
func _put(sk: Skeleton3D, i: int, an: float, w: float, more := Basis.IDENTITY) -> void:
	var p := sk.get_bone_global_pose(i)
	var goal := (more * Basis(Vector3.RIGHT, an) * sk.get_bone_global_rest(i).basis).orthonormalized()
	p.basis = Basis(p.basis.get_rotation_quaternion().slerp(goal.get_rotation_quaternion(), w)).scaled_local(p.basis.get_scale())
	sk.set_bone_global_pose(i, p)

## Its run, worked out rather than played: the legs are timed by the ground it covers, the arms go against them, the
## trunk rolls over the foot that is down, and the hips ride at whatever height keeps that foot on the floor.
func _legs(sk: Skeleton3D, delta: float) -> void:
	_shown = lerpf(_shown, pace, 1.0 - exp(-delta * 10.0))
	_run = move_toward(_run, 1.0 if pace > 0.0 else 0.0, delta * 6.0)
	_crouch = lerpf(_crouch, crouch, 1.0 - exp(-delta * 13.0))
	if _run <= 0.001 and _crouch < 0.01 or _b["thigh_l"] < 0:
		return
	var was := _ph
	_ph = fposmod(_ph + delta * maxf(_shown, 4.0) / STRIDE, 1.0)
	if _run > 0.6 and (int(was * 2.0 + 0.8) != int(_ph * 2.0 + 0.8)):
		stepped = true
	var hard := clampf((_shown - 6.0) / 9.0, 0.0, 1.0)      # 0 a lope, 1 flat out
	var w := smoothstep(0.0, 1.0, _run)
	var cw := smoothstep(0.0, 1.0, _crouch) * (1.0 - w)
	var s := sin(_ph * TAU)
	var c := cos(_ph * TAU)
	var bend := lerpf(0.34, 0.5, hard) * w + 0.62 * cw
	# trunk
	var hips := sk.get_bone_global_pose(_b["hips"])
	hips.basis = Basis(Vector3.UP, 0.16 * c * w) * Basis(Vector3.BACK, 0.09 * s * w) * Basis(Vector3.RIGHT, -bend * 0.35) * hips.basis
	sk.set_bone_global_pose(_b["hips"], hips)
	_spin(sk, _b["spine"], Vector3.RIGHT, -bend * 0.35)
	_spin(sk, _b["chest"], Vector3.RIGHT, -bend * 0.3)
	_spin(sk, _b["chest"], Vector3.UP, -0.34 * c * w)
	_spin(sk, _b["neck"], Vector3.RIGHT, bend * 0.45)
	_spin(sk, _b["head"], Vector3.RIGHT, bend * 0.4)
	var low := 99.0
	for q in 2:
		var side := "_l" if q == 0 else "_r"
		var p := _ph + 0.5 * q
		var cs := cos(p * TAU)
		var sn := sin(p * TAU)
		var ww := maxf(w, cw)
		var reach := lerpf(0.66, 0.9, hard)
		var th := (reach * cs + 0.24) * w + (0.95 if q == 0 else 0.55) * cw
		var kn := (0.3 + 1.35 * pow(maxf(0.0, -sin((p + 0.06) * TAU)), 1.2)) * w + (1.5 if q == 0 else 1.45) * cw
		_put(sk, _b["thigh" + side], th, ww)
		_put(sk, _b["shin" + side], th - kn, ww)
		_put(sk, _b["foot" + side], (th - kn) * 0.55 * w, ww)
		var foot := sk.get_bone_global_pose(_b["foot" + side])
		low = minf(low, minf(foot.origin.y, (foot * Vector3(0.0, 0.45, 0.0)).y + 0.08))
		# arms: great slow weights, thrown against the legs
		var aw := w * 0.9 + cw * 0.8
		var a := (-0.95 * cs + 0.1) * w + (-0.75 if q == 0 else 0.7) * cw
		var out := Basis(Vector3.BACK, (0.32 if q == 0 else -0.32))
		_put(sk, _b["upperarm" + side], a, aw, out)
		_put(sk, _b["forearm" + side], a + 0.75 + 0.35 * maxf(0.0, -cs), aw, out)
		_put(sk, _b["hand" + side], a + 0.95, aw, out)
	hips = sk.get_bone_global_pose(_b["hips"])
	var air := 0.14 * hard * w * pow(absf(sn_abs(_ph)), 2.0)
	hips.origin.y += (0.16 - low + air) * maxf(w, cw)
	sk.set_bone_global_pose(_b["hips"], hips)

static func sn_abs(p: float) -> float:
	return cos((p + 0.02) * TAU)
