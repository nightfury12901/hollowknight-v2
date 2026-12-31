extends Node3D
## Kael's head, close, in three lights:  face_lab.tscn -- --out=<dir>
const KM := preload("res://scripts/character/kael_model.gd")

func _ready() -> void:
	var out := "user://"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.trim_prefix("--out=")
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	var e := we.environment
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.20, 0.23, 0.28)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.55, 0.62, 0.75)
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.ssao_enabled = true
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("#ffdcb4")
	sun.light_energy = 1.7
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 8.0
	add_child(sun)
	var body := (load("res://assets/characters/kael_v5/kael_v5.glb") as PackedScene).instantiate()
	add_child(body)
	KM.dress(body)
	KM.close_up(body, true)
	get_viewport().msaa_3d = Viewport.MSAA_4X
	var ap: AnimationPlayer = body.find_children("*", "AnimationPlayer", true, false)[0]
	ap.play("Idle_Loop" if ap.has_animation("Idle_Loop") else "Idle")
	var cam := Camera3D.new()
	add_child(cam)
	var sk: Skeleton3D = body.find_children("*", "Skeleton3D", true, false)[0]
	var i := 0
	for q in [[0, 0.0, 0.7, 30, {}], [35, 0.0, 0.62, 40, {}], [90, 0.02, 0.75, -40, {}], [-35, 0.02, 0.62, 30, {"grief": 0.8}], [15, 0.0, 0.36, 40, {}], [-20, 0.1, 0.9, 150, {"stern": 0.9}]]:
		for m in body.find_children("*", "MeshInstance3D", true, false):
			for k in ["grief", "stern", "blink", "talk"]:
				var b := (m as MeshInstance3D).find_blend_shape_by_name(k)
				if b >= 0: m.set_blend_shape_value(b, float(q[4].get(k, 0.0)))
		sun.rotation_degrees = Vector3(-22, float(q[3]), 0)
		await get_tree().create_timer(0.25).timeout
		var h := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("head")).origin + Vector3(0, 0.055, 0.05)
		cam.fov = 26
		cam.position = h + Vector3(0, float(q[1]), float(q[2]) * 1.15).rotated(Vector3.UP, deg_to_rad(float(q[0])))
		cam.look_at(h)
		for n in 12: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/f%d.png" % [out, i])
		i += 1
	get_tree().quit()
