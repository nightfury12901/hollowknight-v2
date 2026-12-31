extends SkeletonModifier3D
## What a blow does to a body, on top of whatever clip it is in: a spring through the trunk, the head after it, the
## weapon arm flung wide, its weight pushed off its feet, all along the line of the cut. The clips are never changed
## and nothing here moves a hitbox. It also keeps its eyes on Kael.

const NAMES := {"hips": ["hips", "pelvis"], "spine": ["spine", "spine_01"], "chest": ["chest", "spine_03"], "neck": ["neck", "neck_01"], "head": ["head"],
	"arm": ["upper_arm.R", "upperarm_r"], "arm2": ["upper_arm.L", "upperarm_l"]}
var aim := Vector3.INF
var look := 0.0                # 0 the clip has the head, 1 it watches him
var heft := 1.0                # how much of it there is to move
var strain := 0.0              # its whole weight on something that will not give
var _strain := 0.0
var _t := 0.0
var _b := {}
var _a := Vector3.ZERO         # the lean the blow left, and its speed (world axis)
var _v := Vector3.ZERO
var _push := Vector3.ZERO
var _pv := Vector3.ZERO
var _arm := 0.0
var _av := 0.0
var _yaw := 0.0
var _pitch := 0.0

func setup(sk: Skeleton3D) -> bool:
	for k in NAMES:
		_b[k] = -1
		for n in NAMES[k]:
			if sk.find_bone(n) >= 0:
				_b[k] = sk.find_bone(n)
				break
	return _b["chest"] >= 0

## `d` the way the cut travels, `k` 1 for a light cut and about 2.4 for a heavy one, `side` which way it swept (-1..1).
func kick(d: Vector3, k: float, side := 0.0) -> void:
	k /= heft
	d = Vector3(d.x, 0.0, d.z).normalized()
	_v += Vector3.UP.cross(d) * 3.6 * k + Vector3.UP * (side if side != 0.0 else randf_range(-0.6, 0.6)) * 4.0 * k
	_pv += d * 2.0 * k
	_av += 5.0 * k

static func _spin(sk: Skeleton3D, i: int, axis: Vector3, an: float) -> void:
	if i < 0 or absf(an) < 0.0005:
		return
	var p := sk.get_bone_global_pose(i)
	p.basis = Basis(axis, an) * p.basis
	sk.set_bone_global_pose(i, p)

func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	if sk == null or _b.is_empty():
		return
	delta = minf(delta, 0.04)
	_v += (-_a * 120.0 - _v * 11.0) * delta
	_a = (_a + _v * delta).limit_length(0.6)
	_pv += (-_push * 120.0 - _pv * 14.0) * delta
	_push = (_push + _pv * delta).limit_length(0.35)
	_av += (-_arm * 90.0 - _av * 9.0) * delta
	_arm = clampf(_arm + _av * delta, -0.5, 0.7)
	var inv := sk.global_basis.orthonormalized().inverse()
	if _push.length() > 0.003 and _b["hips"] >= 0:
		var hp := sk.get_bone_global_pose(_b["hips"])
		hp.origin += sk.global_transform.affine_inverse().basis * _push
		sk.set_bone_global_pose(_b["hips"], hp)
	_t += delta
	_strain = lerpf(_strain, strain, 1.0 - exp(-delta * 7.0))
	if _strain > 0.01:
		var f := get_meta("front", Vector3.BACK) as Vector3
		var ln := (inv * Vector3.UP).normalized().cross(f).normalized()
		_spin(sk, _b["spine"], ln, _strain * (0.09 + 0.012 * sin(_t * 29.0)))
		_spin(sk, _b["chest"], ln, _strain * (0.07 + 0.014 * sin(_t * 23.0 + 1.0)))
	var axis := inv * _a
	var an := axis.length()
	if an > 0.002:
		axis /= an
		_spin(sk, _b["spine"], axis, an * 0.5)
		_spin(sk, _b["chest"], axis, an * 0.5)
		_spin(sk, _b["neck"], axis, -an * 0.3)
		_spin(sk, _b["head"], axis, an * 0.8)
		_spin(sk, _b["arm"], axis, an * 0.5 + _arm * 0.6)
		_spin(sk, _b["arm2"], axis, an * 0.5 + _arm * 0.35)
	if aim != Vector3.INF and _b["head"] >= 0:
		var h := sk.global_transform * sk.get_bone_global_pose(_b["head"]).origin
		var fw := get_meta("front", Vector3.BACK) as Vector3
		var to := inv * (aim - h)
		var flat := Vector2(to.x, to.z).length()
		var y := wrapf(atan2(to.x, to.z) - atan2(fw.x, fw.z), -PI, PI)
		_yaw = lerpf(_yaw, clampf(y, -0.7, 0.7) * look if absf(y) < 1.9 else 0.0, 1.0 - exp(-delta * 6.0))
		_pitch = lerpf(_pitch, clampf(atan2(to.y, flat), -0.5, 0.4) * look, 1.0 - exp(-delta * 6.0))
		var up := (inv * Vector3.UP).normalized()
		_spin(sk, _b["neck"], up, _yaw * 0.4)
		_spin(sk, _b["head"], up, _yaw * 0.4)
		_spin(sk, _b["head"], fw.cross(up).normalized(), _pitch * 0.4)

## The far end of what is held in a hand, in that bone's own rest space: the skinned vertex farthest from it.
static var _tips := {}
static func tip_of(model: Node3D, sk: Skeleton3D, bone: String, key: String) -> Vector3:
	if _tips.has(key):
		return _tips[key]
	var bi := sk.find_bone(bone)
	var best := Vector3.ZERO
	if bi >= 0:
		var inv := sk.get_bone_global_rest(bi).affine_inverse()
		for m in model.find_children("*", "MeshInstance3D", true, false):
			var mi := m as MeshInstance3D
			if mi.skin == null:
				continue
			var slot := -1
			for i in mi.skin.get_bind_count():
				if String(mi.skin.get_bind_name(i)) == bone or mi.skin.get_bind_bone(i) == bi:
					slot = i
			if slot < 0:
				continue
			for s in mi.mesh.get_surface_count():
				var arr := mi.mesh.surface_get_arrays(s)
				if arr[Mesh.ARRAY_BONES] == null:
					continue
				var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				var bs: PackedInt32Array = arr[Mesh.ARRAY_BONES]
				var ws: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
				var per := bs.size() / maxi(1, vs.size())
				var bind := mi.skin.get_bind_pose(slot)
				for v in range(0, vs.size(), 3):
					for q in per:
						if bs[v * per + q] == slot and ws[v * per + q] > 0.9:
							var p := bind * vs[v]
							if p.length_squared() > best.length_squared():
								best = p
							break
	_tips[key] = best
	return best
