extends Node3D
## People in a pose, side by side, from the front and the side: --who=kind:clip:at:bow,... --out=file
func _ready() -> void:
	var o := {}
	for a in OS.get_cmdline_user_args():
		if a.contains("="): o[a.get_slice("=", 0).trim_prefix("--")] = a.get_slice("=", 1)
	var w := WorldEnvironment.new()
	w.environment = Environment.new()
	w.environment.background_mode = Environment.BG_COLOR
	w.environment.background_color = Color(0.5, 0.52, 0.55)
	w.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	w.environment.ambient_light_color = Color.WHITE
	add_child(w)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-40, 30, 0)
	add_child(l)
	var ps := String(o["who"]).split(",")
	for i in ps.size():
		var q := ps[i].split(":")
		for v in 2:
			var a = preload("res://scripts/story/actor.gd").new()
			add_child(a)
			a.setup(q[0], "shade" if q.size() > 4 else "")
			a.at(Vector3(i * 2.0, -v * 2.4, 0), PI if v == 0 else PI * 0.5)
			a.hold(q[1], float(q[2]))
			if float(q[3]) > 0.0: a.bow(float(q[3]))
			if a.sk != null and v == 0: print(q[0], " head ", a.bone_id("head"), " clip ", a.ap.current_animation)
	var c := Camera3D.new()
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	c.size = 4.9
	add_child(c)
	c.position = Vector3((ps.size() - 1), -0.2, 8)
	for f in 90: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(o["out"], 0.9)
	get_tree().quit()
