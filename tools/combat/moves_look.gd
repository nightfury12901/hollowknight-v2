extends Node3D
## Contact sheets of the motion-captured moves on the real models (needs a window).
## Godot --path . res://tools/combat/moves_look.tscn -- --types=hollowed_knight,thornbound --clips=Fly,Rise --out=C:/dir
const Swap := preload("res://scripts/combat/model_swap.gd")
const Moves := preload("res://scripts/combat/foe_moves.gd")
const Data := preload("res://scripts/combat/enemy_data.gd")
const COLS := 9

func _ready() -> void:
	var opt := {"types": "hollowed_knight", "clips": "", "out": "user://"}
	for a in OS.get_cmdline_user_args():
		for k in opt:
			if a.begins_with("--%s=" % k):
				opt[k] = a.trim_prefix("--%s=" % k)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.58, 0.62)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.9
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 35, 0)
	sun.light_energy = 1.4
	add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	add_child(cam)
	cam.current = true
	for type in String(opt["types"]).split(","):
		var h := float(Data.TYPES[type]["height"])
		var cell := h * 1.35
		var names: Array = Array(String(opt["clips"]).split(",")) if opt["clips"] != "" else []
		var rows: Array = []
		var root := Node3D.new()
		add_child(root)
		var made: Array = []
		var r := 0
		while names.is_empty() or r < names.size():
			for c in COLS:
				var m := (load(Swap.path_for(type, "res://assets/characters/enemies/%s.glb" % type)) as PackedScene).instantiate() as Node3D
				var stand := Node3D.new()
				root.add_child(stand)
				stand.add_child(m)
				Swap.fit(type, m)
				var ap: AnimationPlayer = m.find_children("*", "AnimationPlayer", true, false)[0]
				if not Moves.give(type, m, ap):
					print("LOOK no moves for ", type)
					get_tree().quit(1)
					return
				if names.is_empty():
					names = Array(ap.get_animation_library("mx").get_animation_list())
				var clip := String(names[r])
				var id := ("mx/" + clip) if ap.has_animation("mx/" + clip) else clip
				stand.position = Vector3(c * cell, -r * cell, 0)
				stand.rotation_degrees.y = 60.0
				if ap.has_animation(id):
					ap.play("Idle")
					ap.advance(0.0)
					ap.play(id)
					ap.seek(ap.get_animation(id).length * float(c) / (COLS - 1), true)
					ap.pause()
				var floor_line := MeshInstance3D.new()
				var bm := BoxMesh.new()
				bm.size = Vector3(cell, 0.02, 0.02)
				floor_line.mesh = bm
				floor_line.position = stand.position + Vector3(0, -0.01, h)
				root.add_child(floor_line)
			r += 1
		var rowsn := names.size()
		var size := Vector2i(1500, int(1500.0 * rowsn / COLS))
		get_window().size = Vector2i(1500, mini(1000, size.y))
		var vp := SubViewport.new()
		vp.size = size
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(vp)
		cam.reparent(vp)
		vp.world_3d = get_world_3d()
		cam.size = cell * rowsn
		cam.position = Vector3((COLS - 1) * 0.5 * cell, h * 0.55 - (rowsn - 1) * 0.5 * cell, 40)
		cam.far = 100.0
		cam.current = true
		for i in 4:
			await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_jpg("%s/look_%s.jpg" % [opt["out"], type], 0.85)
		print("LOOK ", type, " rows: ", names)
		cam.reparent(self)
		vp.queue_free()
		root.queue_free()
		await get_tree().process_frame
	get_tree().quit()
