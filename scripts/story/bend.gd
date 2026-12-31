extends SkeletonModifier3D
## The head and neck go down on top of the clip (actor.gd bow()), and turn (look: radians to the left).

var of

func _init() -> void: name = "Bend"

func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null or of == null:
		return
	var k := smoothstep(0.0, 1.0, absf(float(of._bow))) * signf(float(of._bow))
	for e in [["spine_03", 0.16], ["neck_01", 0.34], ["head", 0.40]]:
		var i: int = of.bone_id(e[0])
		if i < 0:
			continue
		var g := sk.get_bone_global_pose(i)
		# Forward is -Z of the actor: found in the skeleton's own space.
		var right: Vector3 = (sk.global_basis.inverse() * of.global_basis.x).normalized()
		var up: Vector3 = (sk.global_basis.inverse() * Vector3.UP).normalized()
		var q := Quaternion(right, -float(e[1]) * k) * Quaternion(up, float(of.look) * 0.33)
		g.basis = Basis(q) * g.basis
		sk.set_bone_global_pose(i, g)
