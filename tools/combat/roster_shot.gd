extends Node3D
## The combat roster in Godot as the game loads it (glTF + enemy_materials.gd), one lineup per
## camera angle, each foe playing a clip at a set time. Saves PNGs; prints RS lines (clips, bones,
## triangle counts).
##   godot --path . res://tools/combat/roster_shot.tscn -- --out=DIR [--clip=Idle] [--t=0.4]
const EnemyMaterials := preload("res://scripts/combat/enemy_materials.gd")
const NAMES := ["hollowed_knight", "frostbound_archer", "oathbreaker_sentinel", "pale_wraith", "rootbound_stalker", "blightmaw", "thornbound", "blightcaller"]

func _ready() -> void:
	var out := "user://roster"
	var clip := "Idle"
	var frac := 0.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--clip="):
			clip = a.substr(7)
		elif a.begins_with("--t="):
			frac = float(a.substr(4))
	DirAccess.make_dir_recursive_absolute(out)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.32, 0.34, 0.38)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.55, 0.58, 0.65)
	e.ambient_light_energy = 0.6
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, -35, 0)
	sun.light_energy = 1.6
	sun.shadow_enabled = true
	add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 20)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.42, 0.42, 0.44)
	ground.material_override = gm
	add_child(ground)
	var x := -17.0
	for n in NAMES:
		var packed := load("res://assets/characters/enemies/" + n + ".glb") as PackedScene
		if packed == null:
			print("RS FAIL ", n, " missing")
			continue
		var m := packed.instantiate() as Node3D
		add_child(m)
		m.position = Vector3(x, 0, 0)
		m.rotation.y = PI   # Blender +Y forward -> face the camera at +Z
		EnemyMaterials.apply(m)
		var ap := m.find_children("*", "AnimationPlayer", true, false)
		var tris := 0
		for mi in m.find_children("*", "MeshInstance3D", true, false):
			var mesh := (mi as MeshInstance3D).mesh
			for s in mesh.get_surface_count():
				tris += (mesh.surface_get_arrays(s)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		var sk := m.find_children("*", "Skeleton3D", true, false)
		if ap.size():
			var p := ap[0] as AnimationPlayer
			var c := clip if p.has_animation(clip) else "Idle"
			p.play(c)
			p.seek(p.get_animation(c).length * frac, true)
			p.pause()
		print("RS ", n, " tris=", tris, " bones=", (sk[0] as Skeleton3D).get_bone_count() if sk.size() else 0, " clips=", (ap[0] as AnimationPlayer).get_animation_list() if ap.size() else [])
		x += 4.9 if n in ["oathbreaker_sentinel", "thornbound", "blightmaw"] else 3.8
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 38
	for view in [["front", Vector3(0, 3.2, 26), Vector3(0, 1.6, 0)], ["back", Vector3(0, 3.2, -26), Vector3(0, 1.6, 0)], ["three_q", Vector3(-24, 4.0, 18), Vector3(-2, 1.4, 0)]]:
		cam.position = view[1]
		cam.look_at(view[2])
		cam.make_current()
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out.path_join("roster_%s_%s.png" % [clip.to_lower(), view[0]]))
	print("RS DONE")
	get_tree().quit()
