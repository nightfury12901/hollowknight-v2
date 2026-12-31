extends Node3D
## Every found prop in a row, one still each. godot res://tools/far/found_sheet.tscn -- --out=<dir>
const F := preload("res://scripts/world/far/found.gd")
func _ready() -> void:
	var out := "user://"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
	var env := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color("#59626b"); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color("#aab4c0"); e.ambient_light_energy = 0.7; env.environment = e; add_child(env)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-40, 40, 0); sun.light_energy = 1.6; add_child(sun)
	var cam := Camera3D.new(); cam.fov = 40; add_child(cam)
	for id in ["corals", "tools"]:      # these are sets: lay them out
		var h := Node3D.new(); add_child(h)
		var ps: Dictionary = F.parts(id); var i := 0
		for k in ps:
			var b: AABB = (ps[k]["at"] as Transform3D) * (ps[k]["mesh"] as Mesh).get_aabb()
			print("FD part %d %s %s min %s" % [i, k, b.size.snappedf(0.01), b.position.snappedf(0.01)])
			var sc := 1.0 / maxf(b.size.x, maxf(b.size.y, b.size.z))
			F.scatter(h, id, k, [Transform3D(Basis.from_scale(Vector3.ONE * sc), Vector3((i % 6) * 1.2, -(i / 6) * 1.25, 0))], 900.0); i += 1
		cam.far = 100.0; cam.near = 0.05
		cam.look_at_from_position(Vector3(3.0, -0.6, -9.5), Vector3(3.0, -1.4, 0))
		for w in 5: await get_tree().process_frame
		get_viewport().get_texture().get_image().save_jpg(out + "/set_" + id + ".jpg", 0.92)
		h.queue_free()
	if OS.get_cmdline_user_args().has("--sets"): get_tree().quit(); return
	for f in DirAccess.get_files_at("res://assets/environments/found"):
		if not f.ends_with(".glb"): continue
		var id := f.trim_prefix("fd_").trim_suffix(".glb")
		var n := (load("res://assets/environments/found/" + f) as PackedScene).instantiate() as Node3D
		add_child(n)
		var bb := AABB(); var first := true; var tri := 0
		for q in n.find_children("*", "MeshInstance3D", true, false):
			var mi := q as MeshInstance3D
			var b := mi.global_transform * mi.get_aabb()
			bb = b if first else bb.merge(b); first = false
			for i in mi.mesh.get_surface_count(): tri += (mi.mesh as ArrayMesh).surface_get_array_index_len(i) / 3
		var ap := n.find_children("*", "AnimationPlayer", true, false)
		print("FD %s size %s min %s tri %d parts %d %s" % [id, bb.size.snappedf(0.01), bb.position.snappedf(0.01), tri, n.find_children("*", "MeshInstance3D", true, false).size(), str((ap[0] as AnimationPlayer).get_animation_list()) if not ap.is_empty() else ""])
		var r := bb.size.length() * 0.5
		cam.near = maxf(0.02, r * 0.02); cam.far = r * 20.0
		cam.look_at_from_position(bb.get_center() + Vector3(0.75, 0.42, -1.0).normalized() * r * 2.9, bb.get_center())
		for w in 4: await get_tree().process_frame
		get_viewport().get_texture().get_image().save_jpg(out + "/" + id + ".jpg", 0.9)
		n.queue_free()
		await get_tree().process_frame
	get_tree().quit()
