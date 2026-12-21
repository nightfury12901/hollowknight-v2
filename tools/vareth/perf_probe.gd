extends Node
## Frame-time probe at the slow Vareth spots: toggles one rendering feature at a time.
##   Godot --path . res://tools/vareth/perf_probe.tscn
const GAME_SCENE := "res://scenes/visual_prototype/hollow_crown_pixel_ascii.tscn"
var game: Control

func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	GameState.use_save_slot("capture")
	GameState.reset_progress()
	game = (load(GAME_SCENE) as PackedScene).instantiate() as Control
	add_child(game)
	for i in range(10):
		await get_tree().process_frame
	for spot in [["gorge", Vector3(-175, 0, -14), 90.0], ["grove", Vector3(-408, 0, -114), 90.0]]:
		var p: Vector3 = spot[1]
		p.y = game.hf.height_at(p.x, p.z) + 1.0
		game._place_player(p, deg_to_rad(float(spot[2])))
		await _measure(spot[0] + " base", 1.5)
		var env: Environment = game.world_env
		env.volumetric_fog_enabled = false
		await _measure(spot[0] + " -volfog")
		env.ssao_enabled = false
		env.ssil_enabled = false
		await _measure(spot[0] + " -ssao/ssil")
		var sun: DirectionalLight3D = game.moonlight
		sun.shadow_enabled = false
		await _measure(spot[0] + " -sun shadow")
		sun.shadow_enabled = true
		var tree_names := ["broadleaf", "elder_beech", "dead_blackened"]
		var trees: Array = []
		var others: Array = []
		for n in game.vareth.find_children("*", "MultiMeshInstance3D", true, false):
			var is_tree := false
			for tn in tree_names:
				if String(n.name).begins_with(tn):
					is_tree = true
			(trees if is_tree else others).append(n)
		for mi in trees:
			(mi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		await _measure(spot[0] + " trees cast no shadow")
		for mi in trees:
			(mi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		var leaves: Array = []
		for mi in trees:
			var mm: MultiMesh = (mi as MultiMeshInstance3D).multimesh
			for si in mm.mesh.get_surface_count():
				var mat := mm.mesh.surface_get_material(si)
				if (mi as GeometryInstance3D).material_override != null:
					mat = (mi as GeometryInstance3D).material_override
				if mat is ShaderMaterial and String((mat as ShaderMaterial).shader.resource_path).contains("leaf"):
					leaves.append(mi)
					break
		print("PROBE tree mmi ", trees.size(), " leaf mmi ", leaves.size())
		for mi in leaves:
			(mi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		await _measure(spot[0] + " leaves cast no shadow")
		for mi in leaves:
			(mi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		RenderingServer.directional_shadow_atlas_set_size(2048, true)
		await _measure(spot[0] + " dir shadow atlas 2048")
		RenderingServer.directional_shadow_atlas_set_size(1024, true)
		await _measure(spot[0] + " dir shadow atlas 1024")
		RenderingServer.directional_shadow_atlas_set_size(4096, true)
		for mi in others:
			(mi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		await _measure(spot[0] + " cover cast no shadow")
		for mi in others:
			(mi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		var tm: GeometryInstance3D = game.vareth.terrain.mesh_instance
		var tsc := tm.cast_shadow
		tm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		await _measure(spot[0] + " terrain cast no shadow (tris " + str(tm.mesh.get_faces().size() / 3) + ")")
		tm.cast_shadow = tsc
		var statics := 0
		var off: Array = []
		for n in game.vareth.find_children("*", "MeshInstance3D", true, false):
			var gi := n as GeometryInstance3D
			if gi != tm and gi.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
				statics += 1
				gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				off.append(gi)
		await _measure(spot[0] + " meshes cast no shadow (" + str(statics) + ")")
		for gi in off:
			(gi as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		print("PROBE shadow mode ", game.moonlight.directional_shadow_mode, " dist ", game.moonlight.directional_shadow_max_distance, " size ", ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/size"), " softq ", ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/soft_shadow_filter_quality"))
		var lights: Array = game.vareth.find_children("*", "OmniLight3D", true, false)
		for l in lights:
			(l as Node3D).visible = false
		await _measure(spot[0] + " -omni x" + str(lights.size()))
		for l in lights:
			(l as Node3D).visible = true
		env.volumetric_fog_enabled = true
		env.ssao_enabled = true
		env.ssil_enabled = true
	print("PROBE sun shadow max ", game.moonlight.directional_shadow_max_distance, " mode ", game.moonlight.directional_shadow_mode)
	get_tree().quit()

func _measure(label: String, settle: float = 0.6) -> void:
	var t0 := Time.get_ticks_usec()
	while Time.get_ticks_usec() - t0 < int(settle * 1000000.0):
		await get_tree().process_frame
	var frames := 0
	t0 = Time.get_ticks_usec()
	while Time.get_ticks_usec() - t0 < 2000000:
		await get_tree().process_frame
		frames += 1
	print("PROBE %-28s %.2f ms" % [label, 2000.0 / float(frames)])
