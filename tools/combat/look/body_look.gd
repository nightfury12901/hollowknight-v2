extends Node3D
## Bodies side by side on a floor with a height line, no fight: `-- --out=DIR --bodies=a.glb,b.glb --clips=REST,DxIdle --at=0.3 [--side]`
const Lent := preload("res://scripts/combat/lent_moves.gd")
func arg(k: String, d := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + k + "="): return a.get_slice("=", 1)
	return d
func _ready() -> void:
	var w := WorldEnvironment.new(); var e := Environment.new()
	e.background_mode = Environment.BG_COLOR; e.background_color = Color("#8c9097"); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color.WHITE; e.ambient_light_energy = 0.9; e.tonemap_mode = Environment.TONE_MAPPER_AGX
	w.environment = e; add_child(w)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-40, 35, 0); l.light_energy = 1.6; l.shadow_enabled = true; add_child(l)
	var fl := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(40, 0.02, 40); fl.mesh = b; fl.position.y = -0.01; add_child(fl)
	var cam := Camera3D.new(); cam.fov = 24; add_child(cam); cam.make_current()
	var x := 0.0
	for path in arg("bodies").split(","):
		for c in arg("clips", "REST").split(","):
			for yaw in ([0.0, 90.0] if "--side" in OS.get_cmdline_user_args() else [30.0]):
				var m := (load("res://assets/characters/" + path) as PackedScene).instantiate() as Node3D
				add_child(m); m.position.x = x; m.rotation_degrees.y = yaw
				var ap := m.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
				var sk := m.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
				if c == "REST": ap.stop(); sk.reset_bone_poses()
				else:
					if not ap.has_animation(c):
						for f in ["duelist", "folk", "people"]:
							if Lent.lend(m, ap, "res://assets/characters/mixamo/%s.glb" % f, {c: c}).is_empty(): break
					if ap.has_animation(c): ap.play(c, 0.0, 0.0); ap.seek(ap.get_animation(c).length * float(arg("at", "0.3")), true)
					else: print("NO ", c)
				var s := path.get_file() + " " + c + " "
				for n in ["pelvis", "spine_01", "spine_02", "spine_03", "neck_01", "Head", "head", "foot_l", "foot_r", "ball_l"]:
					var i := sk.find_bone(n)
					if i >= 0: s += "%s%s " % [n, (sk.get_bone_global_pose(i).origin * sk.global_basis.get_scale().x).snapped(Vector3.ONE * 0.01)]
				print("BODY ", s); x += 1.5
	var n := x / 1.5
	cam.position = Vector3((x - 1.5) * 0.5, 1.1, maxf(5.5, n * 1.5 / 1.78 / (2.0 * tan(deg_to_rad(12.0))) + 0.6)); cam.look_at(Vector3(cam.position.x, 1.05, 0))
	for i in 12: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(arg("out") + ".jpg", 0.9)
	get_tree().quit()
