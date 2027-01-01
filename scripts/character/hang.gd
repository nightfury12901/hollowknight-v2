extends SpringBoneSimulator3D
## Long hair and loose cloth that hang on bones of their own (names that begin with x_, tools/blender/people/aera_lead.py):
## every chain swings, and keeps out of the head, the back and the arms. `--old-hang` leaves them stiff.

const FAR := 30.0
var t := 0.0

static func give(model: Node3D) -> void:
	if "--old-hang" in OS.get_cmdline_user_args():
		return
	var s := model.find_children("*", "Skeleton3D", true, false)
	if s.is_empty():
		return
	var sk := s[0] as Skeleton3D
	var roots: Array[int] = []
	for i in sk.get_bone_count():
		var n := sk.get_bone_name(i)
		if n.begins_with("x_") and n.ends_with("_0"):
			roots.append(i)
	if roots.is_empty():
		return
	var h = load("res://scripts/character/hang.gd").new()
	h.name = "Hang"
	h.hang(sk, roots)

func hang(sk: Skeleton3D, roots: Array[int]) -> void:
	setting_count = roots.size()
	sk.add_child(self)
	var spine: Array[int] = []
	for n in ["pelvis", "spine_01", "spine_02", "spine_03", "neck_01"]:
		if sk.find_bone(n) >= 0: spine.append(sk.find_bone(n))
	var hd := sk.find_bone("head") if sk.find_bone("head") >= 0 else sk.find_bone("head_2")
	var walls := {"x_h": [], "x_f": [], "x_v": []}      # what each sort lies against
	for q in ["l", "r"]:
		for e in [["upperarm_", "lowerarm_", 0.045], ["thigh_", "calf_", 0.11]]:
			var a := sk.find_bone(e[0] + q)
			var z := sk.find_bone(e[1] + q)
			if a < 0 or z < 0: continue
			var ra := sk.get_bone_global_rest(a)
			var pz := sk.get_bone_global_rest(z).origin
			var cap := SpringBoneCollisionCapsule3D.new()
			cap.radius = e[2]
			cap.height = ra.origin.distance_to(pz)
			add_child(cap)
			cap.bone_name = sk.get_bone_name(a)
			cap.position_offset = ra.affine_inverse() * ((ra.origin + pz) * 0.5)
			cap.rotation_offset = Quaternion(Vector3.UP, (ra.basis.orthonormalized().inverse() * (pz - ra.origin)).normalized())
			walls["x_v"].append(cap)
	for c in roots.size():
		var chain: Array[int] = [roots[c]]
		while not sk.get_bone_children(chain[-1]).is_empty():
			chain.append(sk.get_bone_children(chain[-1])[0])
		var n := sk.get_bone_name(roots[c])
		var sort := n.substr(0, 3)
		var cloth := sort == "x_v"
		set_root_bone_name(c, n)
		set_end_bone_name(c, sk.get_bone_name(chain[-1]))
		set_extend_end_bone(c, true)
		set_end_bone_length(c, 0.10)
		set_stiffness(c, 0.25 if cloth else 0.7)
		set_drag(c, 0.45)
		set_gravity(c, 0.9 if cloth else 0.35)
		set_gravity_direction(c, Vector3.DOWN)
		set_radius(c, 0.012)
		set_enable_all_child_collisions(c, false)
		if cloth: continue
		# behind every length of hair a ball in the body, its skin just short of where the hair was drawn
		for i in range(1, chain.size()):
			var j := sk.get_bone_global_rest(chain[i]).origin
			var b := hd if i == 1 and sort == "x_h" else -1
			if b < 0:
				for s in spine:
					if b < 0 or absf(sk.get_bone_global_rest(s).origin.y - j.y) < absf(sk.get_bone_global_rest(b).origin.y - j.y): b = s
			var rest := sk.get_bone_global_rest(b)
			var into := signf(rest.origin.z - j.z)
			var r := 0.11 if sort == "x_h" else 0.07
			var ball := SpringBoneCollisionSphere3D.new()
			ball.radius = r
			add_child(ball)
			ball.bone_name = sk.get_bone_name(b)
			ball.position_offset = rest.affine_inverse() * (j + Vector3(0, 0, into * (r + 0.016)))
			walls[sort].append(ball)
	for c in roots.size():
		var w: Array = walls.get(sk.get_bone_name(roots[c]).substr(0, 3), [])
		set_collision_count(c, w.size())
		for i in w.size():
			set_collision_path(c, i, get_path_to(w[i]))

func _process(delta: float) -> void:
	t -= delta
	if t > 0.0: return
	t = 0.4
	var cam := get_viewport().get_camera_3d()
	active = cam != null and is_visible_in_tree() and cam.global_position.distance_to(global_position) < FAR
