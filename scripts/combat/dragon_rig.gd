extends SkeletonModifier3D
## Life on top of the Warden's clips: the head finds Kael and the neck carries it there, the tail trails its
## turns, the wings fold away when it fights on its feet, the chest breathes. The clips are never changed.
## astral_warden.gd sets the targets; everything here eases toward them.

var aim := Vector3.ZERO       # what it looks at (world)
var face := Vector3.FORWARD
var look := 0.0               # how much of the look is allowed now (0 to 1)
var turn := 0.0               # radians a second
var fold := 0.0               # 1 = wings against its sides
var effort := 0.0             # deeper breath late in the fight
var head := Vector3.ZERO      # where the head and mouth ended up (world), for camera, breath and stars
var mouth := Vector3.ZERO
var tail_tip := Vector3.ZERO
var quick := 0.0              # the head snaps to its mark (a bite), rather than drifting to it
var shake := 0.0              # something in its jaws
## A blow landed on it: the part that was struck gives, swings past and settles (a damped spring each).
var _jolt := {"yaw": [0.0, 0.0], "nod": [0.0, 0.0], "wing_l": [0.0, 0.0], "wing_r": [0.0, 0.0], "tail": [0.0, 0.0], "roll": [0.0, 0.0]}
func jolt(part: String, k: float) -> void:
	_jolt[part][1] += k
func jolted(part: String) -> float: return _jolt[part][0]
func _settle(delta: float) -> void:
	var dt := minf(delta, 0.033)
	for p in _jolt:
		var s: Array = _jolt[p]
		s[1] += (-130.0 * s[0] - 11.0 * s[1]) * dt
		s[0] = clampf(s[0] + s[1] * dt, -0.9, 0.9)
var lift := 0.0               # the tail curls up over its back, holding

var _neck: Array[int] = []
var _tail: Array[int] = []
var _blades: Array[int] = []
var _wing := {}               # bone -> its folded rotation
var _jaw := -1
var _yaw := 0.0
var _pitch := 0.0
var _look := 0.0
var _fold := 0.0
var _turn := 0.0
var _t := 0.0
var _shake := 0.0
var _lift := 0.0

func setup(sk: Skeleton3D, ap: AnimationPlayer) -> void:
	for i in sk.get_bone_count():
		var n := sk.get_bone_name(i)
		if n.contains("neck"):
			_neck.append(i)
		elif n.contains("tail"):
			_tail.append(i)
		elif n.contains("Shoulder_Blade"):
			_blades.append(i)
		elif n.contains("Bone") and n.contains("002"):
			_jaw = i
	if ap != null and ap.has_animation("Fold"):
		var an := ap.get_animation("Fold")
		for ti in an.get_track_count():
			if an.track_get_type(ti) != Animation.TYPE_ROTATION_3D:
				continue
			var b := sk.find_bone(an.track_get_path(ti).get_concatenated_subnames())
			if b >= 0 and (sk.get_bone_name(b).contains("Wing") or sk.get_bone_name(b).contains("Shoulder_Blade")):
				_wing[b] = an.rotation_track_interpolate(ti, an.length)
	head = sk.global_position + Vector3.UP * 7.0
	mouth = head

# --- The whole of it (feel.gd): weight, planted feet, a head that goes where it is sent, a tail on the floor --------
var full := false
var floor_y := 0.0            # the floor under it (world)
var ground := false           # it stands on it
var dip := Vector3.ZERO       # the body carried this far off its clip (world metres), feet staying where they are
var tip := Vector2.ZERO       # and leaned: forward, to its right
var soft := 6.0               # how quickly it gives
var head_to := Vector3.ZERO   # where the skull is wanted
var head_w := 0.0
var snout := Vector3.ZERO     # which way the muzzle points
var snout_w := 0.0
var head_soft := 7.0
var gape := 0.0               # jaw, radians beyond the clip
var reach := {}               # "paw_l"/"paw_r" -> [where (world), how much]: a claw that finds him
var plant := {}               # limb -> [where (world), how much]: a foot, or the wrist of a wing, that has the ground (dragon_gait.gd)
var _hold := {"wing_l": 0.0, "wing_r": 0.0}
var quiet := false            # it breathes no more
var limp := 0.0               # the wings hang
var at := {}                  # name -> where that part of it is drawn (world)
var skull_b := Basis.IDENTITY
var back := []                # along the neck: which way its back is (world)
var _dip := Vector3.ZERO
var _tip := Vector2.ZERO
var _head := Vector3.ZERO
var _head_w := 0.0
var _snout := Vector3.ZERO
var _snout_w := 0.0
var _gape := 0.0
var _limp := 0.0
var _b := {}
var _legs := []
var _dorsal := []
var _fingers := []            # wing bones that carry the membrane: [bone, its tip, last place of the tip, angle, speed]
const NAMES := {"hips": "Spine_02", "mid": "Spine.002", "chest": "Spine.004", "neck0": "neck_08", "neck1": "neck.001", "neck2": "neck.002", "neck3": "neck.003", "skull": "neck.004", "jaw": "Bone.002", "teeth": "Teeth_Bottom", "upper_teeth": "Teeth_Top", "eye_l": "eye.L_026", "eye_r": "eye.R_037",
	"arm_l": "upper_arm.L_040", "elbow_l": "forearm.L_042", "paw_l": "palm.L_059", "arm_r": "upper_arm.R_061", "elbow_r": "forearm.R_063", "paw_r": "palm.R_080",
	"thigh_l": "thigh.L_0112", "knee_l": "shin.L_0114", "hock_l": "foot.L_0116", "toe_l": "toe.L_0118", "thigh_r": "thigh.R_0132", "knee_r": "shin.R_0134", "hock_r": "foot.R_0136", "toe_r": "toe.R_0138",
	"wing_lg": "Wing_Fold_3.L", "wing_lgt": "Wing_Fold_3.02.L", "wing_lh": "Wing_Fold_4.L", "wing_lht": "Wing_Fold_4.02.L", "wing_rg": "Wing_Fold_3.R", "wing_rgt": "Wing_Fold_3.02.R", "wing_rh": "Wing_Fold_4.R", "wing_rht": "Wing_Fold_4.02.R", "wing_lf": "Wing_Fold_1.L", "wing_lw": "Wing_Fold_3.L", "wing_rf": "Wing_Fold_1.R", "wing_rw": "Wing_Fold_3.R", "wing_l0": "Wing_Base.L", "wing_l1": "Wing_Fold_2.L", "wing_l2": "Wing_Fold_2.03.L", "wing_l3": "Wing_Fold_4.03.L", "wing_r0": "Wing_Base.R", "wing_r1": "Wing_Fold_2.R", "wing_r2": "Wing_Fold_2.03.R", "wing_r3": "Wing_Fold_4.03.R",
	"tail0": "tail.001", "tail1": "tail.004", "tail2": "tail.007", "tail3": "tail.010", "tail4": "tail.013", "tail5": "tail.016"}

func whole(sk: Skeleton3D) -> void:
	full = true
	for k in NAMES:
		for i in sk.get_bone_count():
			if sk.get_bone_name(i).begins_with("DEF-" + NAMES[k]):
				_b[k] = i
				break
		at[k] = sk.global_position
	at["wing_l"] = at["wing_lw"]
	at["wing_r"] = at["wing_rw"]
	for s in ["l", "r"]:
		_legs.append(["arm_" + s, "elbow_" + s, "paw_" + s, Vector3.ZERO])
		_legs.append(["thigh_" + s, "knee_" + s, "hock_" + s, Vector3.ZERO])
	_dorsal.resize(5)
	back.resize(5)
	var last := Vector3.ZERO
	for i in range(4, -1, -1):      # its back, at rest: the side of the head its eyes are on, and on down the neck from there
		var a: Vector3 = sk.get_bone_global_rest(_neck[i]).origin
		var b: Vector3 = sk.get_bone_global_rest(_neck[i + 1]).origin if i < 4 else sk.get_bone_global_rest(_b["upper_teeth"]).origin
		var d := (b - a).normalized().cross(Vector3.RIGHT).normalized()
		if i == 4:
			last = (sk.get_bone_global_rest(_b["eye_l"]).origin + sk.get_bone_global_rest(_b["eye_r"]).origin) * 0.5 - a
		if d.dot(last) < 0.0:
			d = -d
		last = d
		_dorsal[i] = sk.get_bone_global_rest(_neck[i]).basis.inverse() * d
		back[i] = Vector3.UP
	for i in sk.get_bone_count():
		var n := sk.get_bone_name(i)
		if n.contains("Wing_Fold") and not n.contains("Fold_1") and sk.get_bone_children(i).size() > 0 and not n.contains("Fold_2.L") and not n.contains("Fold_2.R"):
			_fingers.append([i, sk.get_bone_children(i)[0], Vector3.INF, 0.0, 0.0, "wing_l" if n.contains(".L") else "wing_r", n.contains("Fold_2.0")])

func bone_of(k: String) -> int: return int(_b.get(k, -1))
## A place on its neck: 0 where it leaves the shoulders, 4 the skull. [where, along it to the head, its back, its right]
func on_neck(u: float) -> Array:
	var p := [at["neck0"], at["neck1"], at["neck2"], at["neck3"], at["skull"], at["upper_teeth"]]
	u = clampf(u, 0.0, 4.4)
	var i := mini(int(u), 4)
	var f := u - i
	var a: Vector3 = p[i]
	var b: Vector3 = p[i + 1]
	var d := (b - a).normalized()
	var n: Vector3 = (back[i] as Vector3).lerp(back[mini(i + 1, 4)], f)
	n = (n - d * n.dot(d)).normalized()
	return [a.lerp(b, f), d, n, d.cross(n)]

var _flat := {}                # how a foot lies when it is flat on the ground (skeleton space), from the Idle clip
func stand_like(sk: Skeleton3D, ap: AnimationPlayer) -> void:
	var was := ap.current_animation
	sk.reset_bone_poses()
	ap.play("Idle", 0.0)
	ap.seek(0.4, true)
	for n in ["paw_l", "paw_r", "hock_l", "hock_r"]:
		var row := {}
		for b in (sk.get_bone_children(sk.get_bone_parent(_b[n])) if n.begins_with("paw") else PackedInt32Array([_b[n]])):      # each toe of the forefoot is its own bone
			row[b] = sk.get_bone_global_pose(b).basis.get_rotation_quaternion()
		_flat[n] = row
	if was != "":
		ap.play(was, 0.0)

func _lay(sk: Skeleton3D, n: String, k: float, up: float) -> void:
	if not _flat.has(n):
		return
	var droop := Quaternion((sk.global_transform.basis.inverse() * face.cross(Vector3.UP)).normalized(), -0.7 * clampf(up, 0.0, 1.0))
	for b in _flat[n]:
		var x := sk.get_bone_global_pose(b)
		var sc := x.basis.get_scale()
		x.basis = Basis(x.basis.get_rotation_quaternion().slerp(droop * (_flat[n][b] as Quaternion), k)).scaled_local(sc)
		sk.set_bone_global_pose(b, x)

func _ik(sk: Skeleton3D, ia: int, ib: int, ic: int, goal: Vector3) -> void:
	var pa := sk.get_bone_global_pose(ia).origin
	var pb := sk.get_bone_global_pose(ib).origin
	var c0 := sk.get_bone_global_pose(ic)
	var l1 := pa.distance_to(pb)
	var l2 := pb.distance_to(c0.origin)
	var to := goal - pa
	var d := clampf(to.length(), absf(l1 - l2) + 0.02, (l1 + l2) * 0.995)
	var n := to.normalized()
	var bend := (pb - pa) - n * (pb - pa).dot(n)
	if bend.length() < 0.03:
		return
	var ca := (l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d)
	var el := pa + n * l1 * ca + bend.normalized() * l1 * sqrt(maxf(0.0, 1.0 - ca * ca))
	_spin(sk, ia, Basis(Quaternion((pb - pa).normalized(), (el - pa).normalized())))
	pb = sk.get_bone_global_pose(ib).origin
	_spin(sk, ib, Basis(Quaternion((sk.get_bone_global_pose(ic).origin - pb).normalized(), (pa + n * d - pb).normalized())))
	var c1 := sk.get_bone_global_pose(ic)
	c1.basis = c0.basis
	sk.set_bone_global_pose(ic, c1)

## A wing used as an arm: its wrist set down out to the side, the elbow high over its back, the skin of it drawn up
## behind. The clip's own pose is blended out by `k`.
func _arm(sk: Skeleton3D, n: String, goal: Vector3, k: float) -> void:
	var sd := n.right(1)
	var ia: int = _b["wing_" + sd + "f"]
	var ib: int = _b["wing_" + sd + "1"]
	var ic: int = _b["wing_" + sd + "w"]
	var pa := sk.get_bone_global_pose(ia).origin
	var pb := sk.get_bone_global_pose(ib).origin
	var pc := sk.get_bone_global_pose(ic).origin
	goal = pc.lerp(goal, k)
	var inv := sk.global_transform.basis.inverse()
	var up := (inv * Vector3.UP).normalized()
	var out := (inv * face.cross(Vector3.UP)).normalized() * (1.0 if sd == "r" else -1.0)
	var l1 := pa.distance_to(pb)
	var l2 := pb.distance_to(pc)
	var to := goal - pa
	var d := clampf(to.length(), absf(l1 - l2) + 0.02, (l1 + l2) * 0.995)
	var dir := to.normalized()
	var pole := up * 1.0 + out * 0.35 - (inv * face).normalized() * 0.55
	var was := (pb - pa) - dir * (pb - pa).dot(dir)
	var bend := (pole - dir * pole.dot(dir)).normalized()
	if was.length() > 0.05:
		bend = was.normalized().slerp(bend, k) if was.normalized().dot(bend) > -0.9 else bend
	var ca := (l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d)
	var el := pa + dir * l1 * ca + bend * l1 * sqrt(maxf(0.0, 1.0 - ca * ca))
	_spin(sk, ia, Basis(Quaternion((pb - pa).normalized(), (el - pa).normalized())))
	pb = sk.get_bone_global_pose(ib).origin
	_spin(sk, ib, Basis(Quaternion((sk.get_bone_global_pose(ic).origin - pb).normalized(), (pa + dir * d - pb).normalized())))
	# The fingers lie back toward its tail, not across its flank.
	var ax := (sk.get_bone_global_pose(ic).origin - pb).normalized()
	var fin := sk.get_bone_global_pose(_b["wing_" + sd + "3"]).origin - sk.get_bone_global_pose(ic).origin
	fin -= ax * fin.dot(ax)
	var rear := -(inv * face).normalized() + out * 0.25
	rear -= ax * rear.dot(ax)
	if fin.length() > 0.1 and rear.length() > 0.1:
		_spin(sk, ib, Basis(ax, fin.signed_angle_to(rear, ax) * k))
	for q in [["g", "wing_" + sd + "gt", 0.42], ["h", "wing_" + sd + "ht", 0.62]]:      # and they hang, they are not held up
		var bi: int = _b["wing_" + sd + String(q[0])]
		var o := sk.get_bone_global_pose(bi).origin
		var fd := (sk.get_bone_global_pose(_b[q[1]]).origin - o).normalized()
		var fall := (-(inv * face).normalized() - up * 0.55).normalized()
		var axis := fd.cross(fall)
		if axis.length() > 0.05:
			_spin(sk, bi, Basis(axis.normalized(), minf(float(q[2]), fd.angle_to(fall) * 0.6) * k))

func _before(sk: Skeleton3D, delta: float) -> void:
	var inv := sk.global_transform.affine_inverse()
	for l in _legs:
		l[3] = sk.global_transform * sk.get_bone_global_pose(_b[l[2]]).origin
	_dip = _dip.lerp(dip, 1.0 - exp(-delta * soft))
	_tip = _tip.lerp(tip, 1.0 - exp(-delta * soft))
	if _dip.length() > 0.01 or _tip.length() > 0.004:
		var h: int = _b["hips"]
		var x := sk.get_bone_global_pose(h)
		var f := (inv.basis * face).normalized()
		var r := (inv.basis * face.cross(Vector3.UP)).normalized()
		x.origin += inv.basis * _dip
		x.basis = Basis(r, -_tip.x) * Basis(f, _tip.y) * x.basis
		sk.set_bone_global_pose(h, x)

func _after(sk: Skeleton3D, delta: float) -> void:
	var w := sk.global_transform
	var inv := w.affine_inverse()
	if ground or not reach.is_empty():
		for l in _legs:
			var goal: Vector3 = l[3]
			if ground:
				goal.y = maxf(goal.y, floor_y + 0.42)
				if plant.has(l[2]):
					goal = goal.lerp(plant[l[2]][0], smoothstep(0.0, 1.0, float(plant[l[2]][1])))
			if reach.has(l[2]):
				goal = goal.lerp(reach[l[2]][0], float(reach[l[2]][1]))
			_ik(sk, _b[l[0]], _b[l[1]], _b[l[2]], inv * goal)
			if ground and plant.has(l[2]) and not reach.has(l[2]):
				_lay(sk, l[2], smoothstep(0.0, 1.0, float(plant[l[2]][1])), goal.y - floor_y - (0.5 if String(l[2]).begins_with("paw") else 9.0))
	for n in _hold:
		_hold[n] = smoothstep(0.0, 1.0, float(plant[n][1])) if ground and plant.has(n) else 0.0
		if float(_hold[n]) > 0.01:
			_arm(sk, n, inv * (plant[n][0] as Vector3), float(_hold[n]))
	_wings(sk, delta)
	# The head goes where it is sent, and the neck is what takes it there.
	var skull: int = _neck[4]
	var here := w * sk.get_bone_global_pose(skull).origin
	_head_w = lerpf(_head_w, head_w, 1.0 - exp(-delta * head_soft))
	if _head_w < 0.02 or _head == Vector3.ZERO:
		_head = head_to if head_w > 0.0 else here
	_head = _head.lerp(head_to if head_w > 0.0 else here, 1.0 - exp(-delta * head_soft * 1.6))
	if _head_w > 0.02:
		var goal := inv * here.lerp(_head, _head_w)
		var chain := [sk.get_bone_parent(_neck[0]), _neck[0], _neck[1], _neck[2], _neck[3]]
		for pass_ in 5:
			for j in range(4, -1, -1):
				var p := sk.get_bone_global_pose(chain[j]).origin
				var a := (sk.get_bone_global_pose(skull).origin - p).normalized()
				var b := (goal - p).normalized()
				var ang := a.angle_to(b)
				if ang > 0.001:
					_spin(sk, chain[j], Basis(a.cross(b).normalized(), minf(ang, 0.34) * (0.45 if j == 0 else 0.8)))
	_snout_w = lerpf(_snout_w, snout_w, 1.0 - exp(-delta * head_soft))
	if snout.length() > 0.1:
		_snout = snout if _snout_w < 0.02 or _snout == Vector3.ZERO else _snout.slerp(snout.normalized(), 1.0 - exp(-delta * head_soft)) if _snout.normalized().dot(snout.normalized()) > -0.95 else snout
	if _snout_w > 0.02 and _snout.length() > 0.1:
		var a2 := (sk.get_bone_global_pose(_b["upper_teeth"]).origin - sk.get_bone_global_pose(skull).origin).normalized()
		var a3 := (inv.basis * _snout).normalized()
		_spin(sk, skull, Basis(Quaternion.IDENTITY.slerp(Quaternion(a2, a3), _snout_w)))
		var n0 := sk.get_bone_global_pose(skull).basis * (_dorsal[4] as Vector3)      # and it is held level, its crown to the sky
		n0 = (n0 - a3 * n0.dot(a3)).normalized()
		var n1 := (inv.basis * Vector3.UP).normalized()
		n1 = n1 - a3 * n1.dot(a3)
		if n1.length() > 0.25 and n0.length() > 0.5:
			_spin(sk, skull, Basis(a3, n0.signed_angle_to(n1.normalized(), a3) * _snout_w * 0.9))
	_gape = lerpf(_gape, gape, 1.0 - exp(-delta * 10.0))
	if absf(_gape) > 0.01:
		_spin(sk, _b["jaw"], Basis((inv.basis * face.cross(Vector3.UP)).normalized(), -_gape))
	if ground:      # what of the tail would go through the floor lies along it
		for i in _tail.size() - 1:
			var p := w * sk.get_bone_global_pose(_tail[i]).origin
			var q := w * sk.get_bone_global_pose(_tail[i + 1]).origin
			var least := floor_y + lerpf(0.75, 0.30, float(i) / _tail.size())
			if q.y < least and p.distance_to(q) > 0.05:
				var len_ := p.distance_to(q)
				var up_ := clampf(least - p.y, -len_ * 0.9, len_ * 0.9)
				var fl := Vector3(q.x - p.x, 0.0, q.z - p.z)
				fl = fl.normalized() if fl.length() > 0.02 else -face
				var d := fl * sqrt(len_ * len_ - up_ * up_) + Vector3.UP * up_
				_spin(sk, _tail[i], Basis(Quaternion((inv.basis * (q - p)).normalized(), (inv.basis * d).normalized())))
	for k in _b:
		at[k] = w * sk.get_bone_global_pose(_b[k]).origin
	at["wing_l"] = at["wing_lw"]
	at["wing_r"] = at["wing_rw"]
	for i in _neck.size():
		back[i] = (w.basis * (sk.get_bone_global_pose(_neck[i]).basis * (_dorsal[i] as Vector3))).normalized()
	skull_b = (w.basis * sk.get_bone_global_pose(skull).basis).orthonormalized()

## The skin of a wing is not a board: each finger is late behind the arm, and the wind runs along it.
func _wings(sk: Skeleton3D, delta: float) -> void:
	_limp = lerpf(_limp, limp, 1.0 - exp(-delta * 2.2))
	var w := sk.global_transform
	var dt := clampf(delta, 0.004, 0.033)
	for i in _fingers.size():
		var f: Array = _fingers[i]
		var x := sk.get_bone_global_pose(f[0])
		var tp := sk.get_bone_global_pose(f[1]).origin
		var d := (tp - x.origin).normalized()
		var axis := d.cross((w.basis.inverse() * Vector3.UP).normalized())
		if axis.length() < 0.15:
			axis = d.cross((w.basis.inverse() * face).normalized())
		axis = axis.normalized()
		var n := axis.cross(d)      # the way this finger swings
		var now := w * tp
		var v := 0.0
		if f[2] != Vector3.INF and (f[2] as Vector3).distance_to(now) < 6.0:
			v = ((now - (f[2] as Vector3)) / dt - Vector3.ZERO).dot((w.basis * n).normalized())
		f[2] = now
		var want := clampf(-v * 0.022, -0.34, 0.34)
		f[4] = float(f[4]) + ((want - float(f[3])) * 70.0 - float(f[4]) * 9.0) * dt
		f[3] = clampf(float(f[3]) + float(f[4]) * dt, -0.5, 0.5)
		var wave := sin(_t * 2.1 + i * 1.7) * 0.045 + sin(_t * 5.3 + i * 2.9) * 0.018
		var give := (1.0 - float(_hold[f[5]])) if f[6] else 1.0      # the arm it leans on does not flutter
		_spin(sk, f[0], Basis(axis, (float(f[3]) + wave - _limp * 0.22) * give))

static func _spin(sk: Skeleton3D, i: int, q: Basis) -> void:
	var p := sk.get_bone_global_pose(i)
	p.basis = q * p.basis
	sk.set_bone_global_pose(i, p)

func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	if sk == null or _neck.is_empty():
		return
	if not quiet:
		_t += delta
	var inv := sk.global_basis.inverse()
	var up := (inv * Vector3.UP).normalized()
	var right := (inv * face.cross(Vector3.UP)).normalized()
	_look = lerpf(_look, look, 1.0 - exp(-delta * lerpf(3.5, 13.0, quick)))
	_shake = lerpf(_shake, shake, 1.0 - exp(-delta * 7.0))
	_lift = lerpf(_lift, lift, 1.0 - exp(-delta * 5.0))
	_fold = lerpf(_fold, fold, 1.0 - exp(-delta * 4.5))
	_turn = lerpf(_turn, turn, 1.0 - exp(-delta * 3.0))
	_settle(delta)
	if full:
		_before(sk, delta)
	for b in _wing:      # a wing that is cut flies half open, and is drawn in again
		var s := sk.global_transform * sk.get_bone_global_pose(b).origin - sk.global_position
		var hurt := absf(jolted("wing_r" if s.dot(face.cross(Vector3.UP)) > 0.0 else "wing_l"))
		var f := clampf(_fold - hurt * 0.9, 0.0, 1.0)
		if f > 0.01:
			sk.set_bone_pose_rotation(b, sk.get_bone_pose_rotation(b).slerp(_wing[b], f))
	# The look: found from where the clip left the head, shared along the neck, most of it near the skull.
	var skull: int = _neck[_neck.size() - 1]
	var at := sk.global_transform * sk.get_bone_global_pose(skull).origin
	var d := aim - at
	var flat := Vector3(d.x, 0.0, d.z)
	var wy := 0.0
	var wp := 0.0
	if flat.length() > 0.5:
		wy = clampf(wrapf(atan2(-flat.x, -flat.z) - atan2(-face.x, -face.z), -PI, PI), -1.25, 1.25)
		wp = clampf(atan2(d.y, flat.length() + 2.0) * 0.55, -0.6, 0.45)
	_yaw = lerpf(_yaw, wy, 1.0 - exp(-delta * lerpf(4.0, 13.0, quick)))
	_pitch = lerpf(_pitch, wp, 1.0 - exp(-delta * lerpf(3.0, 13.0, quick)))
	var breath := sin(_t * lerpf(1.5, 2.6, effort)) * lerpf(0.016, 0.034, effort)
	var share := [0.10, 0.14, 0.20, 0.26, 0.30]
	for i in _neck.size():
		var s: float = share[mini(i, 4)]
		_spin(sk, _neck[i], Basis(up, jolted("yaw") * s * 1.5 + _yaw * _look * s + sin(_t * 0.7 - i * 0.6) * 0.012 + _shake * sin(_t * 12.0 - i * 0.35) * 0.13) * Basis(right, jolted("nod") * s * 1.5 + _pitch * _look * s + breath * (1.0 if i < 2 else -0.6)))
	for b in _blades:
		_spin(sk, b, Basis(right, breath * 0.8))
	for i in _tail.size():
		var w := float(i) / _tail.size()
		_spin(sk, _tail[i], Basis(up, jolted("tail") * 0.12 * w - _turn * 0.035 * (0.4 + w) + sin(_t * 1.15 - i * 0.42) * lerpf(0.008, 0.03, w)) * Basis(right, _lift * -0.20))
	if full:
		_after(sk, delta)
	if not _tail.is_empty():
		tail_tip = sk.global_transform * sk.get_bone_global_pose(_tail[_tail.size() - 1]).origin
	head = sk.global_transform * sk.get_bone_global_pose(skull).origin
	mouth = sk.global_transform * sk.get_bone_global_pose(_jaw).origin if _jaw >= 0 else head
