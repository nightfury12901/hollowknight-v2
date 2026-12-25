extends Node
## Finds visible surfaces with no material, a broken shader, or only a flat untextured colour.
##   material_audit.tscn -- [--vareth] [--min=0.8] [--top=60]
func _ready() -> void:
	GameState.use_save_slot("capture")
	GameState.reset_progress()
	var game: Control = load("res://scenes/visual_prototype/hollow_crown_pixel_ascii.tscn").instantiate()
	add_child(game)
	for i in 8: await get_tree().process_frame
	var vareth := OS.get_cmdline_user_args().has("--vareth")
	if vareth:
		GameState.set_flag("door.vareth_far.open")
		game._place_player(Vector3(-226.0, game.hf.height_at(-226.0, -20.0) + 1.0, -20.0), 0.0)
		for i in 30: await get_tree().physics_frame
	var least := 0.8
	var top := 60
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--min="): least = float(a.trim_prefix("--min="))
		if a.begins_with("--top="): top = int(a.trim_prefix("--top="))
	var groups := {}
	var total := 0
	for n in game.find_children("*", "GeometryInstance3D", true, false):
		var gi := n as GeometryInstance3D
		if not gi.is_visible_in_tree() or gi is Label3D or gi is CPUParticles3D or gi is GPUParticles3D: continue
		var mesh: Mesh = null
		if gi is MeshInstance3D: mesh = (gi as MeshInstance3D).mesh
		elif gi is MultiMeshInstance3D and (gi as MultiMeshInstance3D).multimesh != null: mesh = (gi as MultiMeshInstance3D).multimesh.mesh
		if mesh == null: continue
		var box := gi.global_transform * gi.get_aabb()
		if vareth != (box.get_center().x < -140.0): continue
		var s := box.size
		var dims := [s.x, s.y, s.z]
		dims.sort()
		if dims[2] < least or dims[1] < least * 0.5: continue
		for i in mesh.get_surface_count():
			total += 1
			var m: Material = gi.material_override
			if m == null and gi is MeshInstance3D: m = (gi as MeshInstance3D).get_active_material(i)
			if m == null: m = mesh.surface_get_material(i)
			var why := ""
			if m == null: why = "NONE"
			elif m is ShaderMaterial and (m as ShaderMaterial).shader == null: why = "SHADERLESS"
			elif m is BaseMaterial3D:
				var b := m as BaseMaterial3D
				if b.albedo_texture == null and b.normal_texture == null and b.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED and not b.vertex_color_use_as_albedo:
					why = ("GLOW " if b.emission_enabled else "FLAT ") + b.albedo_color.to_html(false)
			if why.is_empty(): continue
			var path := str(gi.get_path()).split("/World/")[-1]
			var bits := path.split("/")
			var where := "/".join(bits.slice(0, 2)) if bits.size() > 1 else path
			var key := where + " " + why
			if not groups.has(key): groups[key] = {"n": 0, "area": 0.0, "big": 0.0, "eg": "", "at": Vector3.ZERO, "size": Vector3.ZERO}
			var g: Dictionary = groups[key]
			var area: float = dims[2] * dims[1]
			g.n += 1
			g.area += area
			if area > g.big:
				g.big = area
				g.eg = path.right(60)
				g.at = box.get_center().snapped(Vector3.ONE * 0.1)
				g.size = s.snapped(Vector3.ONE * 0.1)
	var keys := groups.keys()
	keys.sort_custom(func(a, b): return groups[a].area > groups[b].area)
	for k in keys.slice(0, top):
		var g: Dictionary = groups[k]
		print("MAT %s | n=%d area=%.0f | biggest at %s size %s | %s" % [k, g.n, g.area, g.at, g.size, g.eg])
	print("MAT SUMMARY surfaces=", total, " groups=", keys.size())
	get_tree().quit()
