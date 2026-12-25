extends Node3D
## One foe, every clip: a row of poses per clip (0..100 % of the clip), as the game shades it.
##   godot --path . --resolution 1500x320 res://tools/combat/clip_sheet.tscn -- --model=gate_breaker --out=DIR [--size=4.5]
const EnemyMaterials := preload("res://scripts/combat/enemy_materials.gd")
const FR := [0.0, 0.25, 0.4, 0.55, 0.7, 0.98]

func _ready() -> void:
	var out := "user://clips"
	var id := "gate_breaker"
	var size := 4.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
		elif a.begins_with("--model="): id = a.substr(8)
		elif a.begins_with("--size="): size = float(a.substr(7))
	DirAccess.make_dir_recursive_absolute(out)
	var sv := SubViewport.new()
	sv.size = Vector2i(1500, 330)
	sv.own_world_3d = true
	sv.msaa_3d = Viewport.MSAA_4X
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sv)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.36, 0.38, 0.42)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.55, 0.58, 0.65)
	e.ambient_light_energy = 0.7
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = e
	sv.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, -35, 0)
	sun.light_energy = 1.6
	sun.shadow_enabled = true
	sv.add_child(sun)
	var floor_m := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(120, 60)
	floor_m.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.4, 0.4, 0.42)
	floor_m.material_override = gm
	sv.add_child(floor_m)
	var packed := load("res://assets/characters/enemies/" + id + ".glb") as PackedScene
	var men: Array = []
	for i in FR.size():
		var m := packed.instantiate() as Node3D
		sv.add_child(m)
		m.position = Vector3((float(i) - 2.5) * size * 1.25, 0, 0)
		m.rotation.y = PI - 0.6
		EnemyMaterials.apply(m)
		men.append(m.find_children("*", "AnimationPlayer", true, false)[0])
	var cam := Camera3D.new()
	sv.add_child(cam)
	cam.fov = 14
	cam.position = Vector3(0, size * 1.0, size * 6.6)
	cam.look_at(Vector3(0, size * 0.42, 0))
	cam.make_current()
	for c in (men[0] as AnimationPlayer).get_animation_list():
		for i in FR.size():
			var p := men[i] as AnimationPlayer
			p.play(c)
			p.seek(p.get_animation(c).length * float(FR[i]), true)
			p.pause()
		for i in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		sv.get_texture().get_image().save_png(out.path_join("%s_%s.png" % [id, String(c).to_lower()]))
	print("CLIP_SHEET_DONE")
	get_tree().quit()
