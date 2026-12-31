extends RefCounted
## Two bones reach for a point, in the skeleton's own space. The end bone keeps the way it was turned.

static func _turn(sk: Skeleton3D, i: int, q: Quaternion) -> void:
	var par := sk.get_bone_parent(i)
	var pb := sk.get_bone_global_pose(par).basis.orthonormalized().get_rotation_quaternion() if par >= 0 else Quaternion.IDENTITY
	sk.set_bone_pose_rotation(i, (pb.inverse() * q * pb * sk.get_bone_pose_rotation(i)).normalized())

static func reach(sk: Skeleton3D, ia: int, ib: int, ic: int, goal: Vector3, hint: Vector3) -> void:
	if ia < 0 or ib < 0 or ic < 0:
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
