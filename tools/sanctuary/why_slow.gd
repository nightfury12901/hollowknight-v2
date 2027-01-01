extends Node
## Where the time goes at the two slow spots: processor or card, how many things are drawn, and what each kind of thing costs.
const SPOTS := [["start", Vector3(2, 0, -100), 180.0], ["courtyard", Vector3(0, 0, -24), 180.0]]
var game
func _ready() -> void:
	GameState.use_save_slot("capture")
	GameState.reset_progress()
	game = (load("res://scenes/visual_prototype/hollow_crown_pixel_ascii.tscn") as PackedScene).instantiate()
	add_child(game)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	for i in 30: await get_tree().process_frame
	if game.cinematic != null and game.cinematic.active and game.cinematic.has_method("skip"): game.cinematic.skip()
	for s in SPOTS:
		var p: Vector3 = s[1]
		p.y = game.hf.height_at(p.x, p.z) + 1.0
		game._place_player(p, deg_to_rad(s[2]))
		game.camera_yaw = deg_to_rad(s[2])
		for i in 90: await get_tree().process_frame
		await say(s[0], "as it is")
		var pl: Array = game.camera.get_frustum()
		var tri := {}
		var num := {}
		var who := {}
		for g in find_children("*", "GeometryInstance3D", true, false):
			if not g.is_visible_in_tree(): continue
			var m: Mesh = g.mesh if g is MeshInstance3D else (g.multimesh.mesh if g is MultiMeshInstance3D and g.multimesh != null else null)
			if m == null: continue
			var bb: AABB = (g as Node3D).global_transform * g.get_aabb()
			var inside := true
			for q in pl:
				if q.distance_to(bb.get_center()) > bb.size.length() * 0.5: inside = false
			if not inside: continue
			if g.visibility_range_end > 0.0 and bb.get_center().distance_to(game.camera.global_position) > g.visibility_range_end + bb.size.length() * 0.5: continue
			var n: int = 1 if g is MeshInstance3D else (g.multimesh.visible_instance_count if g.multimesh.visible_instance_count >= 0 else g.multimesh.instance_count)
			var t := 0
			for i in m.get_surface_count():
				var il: int = (m as ArrayMesh).surface_get_array_index_len(i) if m is ArrayMesh else 300
				t += (il if il > 0 else (m as ArrayMesh).surface_get_array_len(i)) / 3
			var k: String = (m.resource_path.get_file() if not m.resource_path.contains("::") else m.resource_path.get_slice("::", 0).get_file()) 
			if k == "": k = "%s/%s" % [g.get_parent().name, String(g.name).rstrip("0123456789@_")]
			tri[k] = tri.get(k, 0) + t * n
			num[k] = num.get(k, 0) + m.get_surface_count()
			if not who.has(k): who[k] = []
			who[k].append(g)
		var ks := tri.keys()
		ks.sort_custom(func(x, y): return tri[x] > tri[y])
		for k in ks.slice(0, 22): print("TRI %-50s %6.2f M  pieces %d" % [k, tri[k] / 1e6, num[k]])
		ks.sort_custom(func(x, y): return num[x] > num[y])
		for k in ks.slice(0, 12): print("NUM %-50s %5d  %6.2f M" % [k, num[k], tri[k] / 1e6])
		ks.sort_custom(func(x, y): return tri[x] > tri[y])
		for k in ks.slice(0, 10):
			for g in who[k]: g.visible = false
			await say(s[0], "without " + k.left(30))
			for g in who[k]: g.visible = true
	get_tree().quit()

func say(a: String, b: String) -> void:
	var vp: RID = game.render_viewport.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	for i in 8: await get_tree().process_frame
	var t := Time.get_ticks_usec()
	var c := 0.0
	var g := 0.0
	for i in 40:
		await get_tree().process_frame
		c += RenderingServer.viewport_get_measured_render_time_cpu(vp) / 40.0
		g += RenderingServer.viewport_get_measured_render_time_gpu(vp) / 40.0
	print("WHY %-10s %-36s frame %5.1f ms | card %5.1f | draw work %5.1f | script %4.1f phys %4.1f | draws %5d  tris %5.2f M" % [a, b, (Time.get_ticks_usec() - t) / 40000.0, g, c, Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6])
