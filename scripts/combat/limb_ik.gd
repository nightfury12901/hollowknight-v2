extends RefCounted
## Two bones reach for a point, in the skeleton's own space. The end bone keeps the way it was turned.

static func _turn(sk: Skeleton3D, i: int, q: Quaternion) -> void:
	var par := sk.get_bone_parent(i)
	var pb := sk.get_bone_global_pose(par).basis.orthonormalized().get_rotation_quaternion() if par >= 0 else Quaternion.IDENTITY
	sk.set_bone_pose_rotation(i, (pb.inverse() * q * pb * sk.get_bone_pose_rotation(i)).normalized())

## `clip` > 0: the limb is swung whole to the goal and bent the way its own joint bends (`own_way`), and `hint` only draws
## the joint round by what is left. With 0 the joint is forced to the hint by the shortest turn: where the hint lay along
## the limb, as in kneeling, it changed sides from one picture to the next and spun the shin on its ankle.
static func reach(sk: Skeleton3D, ia: int, ib: int, ic: int, goal: Vector3, hint: Vector3, clip := 0.0) -> void:
	if ia < 0 or ib < 0 or ic < 0:
		return
	if clip > 0.0:
		own_way(sk, ia, ib, ic, goal, hint, 1.0 - clip)
		return
	var end := sk.get_bone_global_pose(ic).basis.orthonormalized().get_rotation_quaternion()
	var pa := sk.get_bone_global_pose(ia).origin
	var pb := sk.get_bone_global_pose(ib).origin
	var pc := sk.get_bone_global_pose(ic).origin
	var l1 := pa.distance_to(pb)
	var l2 := pb.distance_to(pc)
	var d := clampf(pa.distance_to(goal), absf(l1 - l2) + 0.01, l1 + l2 - 0.002)
	var dir := (goal - pa).normalized()
	var pole := hint - dir * hint.dot(dir)
	pole = pole.normalized() if pole.length() > 0.005 else Vector3.BACK
	var x := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var mid := pa + dir * x + pole * sqrt(maxf(l1 * l1 - x * x, 0.0))
	_turn(sk, ia, Quaternion((pb - pa).normalized(), (mid - pa).normalized()))
	pb = sk.get_bone_global_pose(ib).origin
	pc = sk.get_bone_global_pose(ic).origin
	_turn(sk, ib, Quaternion((pc - pb).normalized(), (pa + dir * d - pb).normalized()))
	var par := sk.get_bone_global_pose(ib).basis.orthonormalized().get_rotation_quaternion()
	sk.set_bone_pose_rotation(ic, (par.inverse() * end).normalized())

static func own_way(sk: Skeleton3D, ia: int, ib: int, ic: int, goal: Vector3, hint: Vector3, pull: float) -> void:
	var end := sk.get_bone_global_pose(ic).basis.orthonormalized().get_rotation_quaternion()
	var ta := sk.get_bone_global_pose(ia)
	var pa := ta.origin
	var pb := sk.get_bone_global_pose(ib).origin
	var pc := sk.get_bone_global_pose(ic).origin
	var l1 := pa.distance_to(pb)
	var l2 := pb.distance_to(pc)
	if pa.distance_to(goal) < 0.01 or pa.distance_to(pc) < 0.01:
		return
	var d := clampf(pa.distance_to(goal), absf(l1 - l2) + 0.01, l1 + l2 - 0.002)
	var dir := (goal - pa).normalized()
	var was := (pc - pa).normalized()
	# The way the joint points: where the clip has it when it is bent, and by the bone itself when it is straight.
	var off := (pb - pa) - was * (pb - pa).dot(was)
	var front := ta.basis.orthonormalized() * (sk.get_bone_global_rest(ia).basis.orthonormalized().inverse() * hint.normalized())
	front -= was * front.dot(was)
	var bent := smoothstep(0.04, 0.16, off.length() / maxf(l1, 0.001))
	var side := front.normalized() * (1.0 - bent) + off.normalized() * bent if front.length() > 0.05 else off.normalized()
	if side.length() < 0.05:
		side = off if off.length() > 0.0001 else was.cross(Vector3.RIGHT)
	side = (side - was * side.dot(was)).normalized()
	var swing := Quaternion(was, dir) if was.dot(dir) > -0.999 else Quaternion(side, PI)
	_turn(sk, ia, swing)
	side = (swing * side).normalized()
	if pull > 0.0:
		var to := hint - dir * hint.dot(dir)
		if to.length() > 0.05:
			var an := side.signed_angle_to(to.normalized(), dir)
			an *= pull * smoothstep(0.05, 0.4, to.length()) * (1.0 - smoothstep(1.7, 2.8, absf(an)))
			var roll := Quaternion(dir, an)
			_turn(sk, ia, roll)
			side = roll * side
	var x := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var mid := pa + dir * x + side * sqrt(maxf(l1 * l1 - x * x, 0.0))
	pb = sk.get_bone_global_pose(ib).origin
	_turn(sk, ia, Quaternion((pb - pa).normalized(), (mid - pa).normalized()))
	pb = sk.get_bone_global_pose(ib).origin
	pc = sk.get_bone_global_pose(ic).origin
	_turn(sk, ib, Quaternion((pc - pb).normalized(), (pa + dir * d - pb).normalized()))
	var par := sk.get_bone_global_pose(ib).basis.orthonormalized().get_rotation_quaternion()
	sk.set_bone_pose_rotation(ic, (par.inverse() * end).normalized())
