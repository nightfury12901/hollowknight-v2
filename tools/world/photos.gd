extends "res://tools/far/far_lab.gd"
## Photographs of any region from chosen places. Needs a window.
##   photos.tscn -- --land=<sanctuary|vareth|aetherion|ashen|drowned|frost|depths> --out=<dir> --views="x,y,z>x,y,z,lens;..." [--glide=<seconds>]
## From > at, in world metres for the first three lands and local metres for the others. y written !2 is 2 m above the ground.
const START := {"sanctuary": Vector3(0, 0, -24), "vareth": Vector3(-160, 0, -12), "aetherion": Vector3(360, 84.2, -8)}

func boot() -> void:
	if not START.has(land):
		await super()
		return
	await get_tree().process_frame
	GameState.reset_progress()
	for f in ["boss.sentinel.defeated", "region.sanctuary.complete"] + Array(arg("flags").split(",", false)):
		GameState.set_flag(f)
	var c: Vector3 = START[land]
	GameState.checkpoint = {"pos": [c.x, c.y, c.z], "yaw": PI, "label": "photos"}
	GameState.save_game()
	GameState.continue_requested = true
	game = load("res://scenes/visual_prototype/hollow_crown_pixel_ascii.tscn").instantiate()
	get_tree().root.add_child(game)
	for i in 3000:
		if game.get("player") != null and game.get("combat_dir") != null and (land != "vareth" or game.get("vareth") != null): break
		await get_tree().process_frame
	await _wait(1.5)
	await _frames(40)

func spot(a: String) -> Vector3:
	var v := a.split(",")
	var p := Vector3(float(v[0]), 0, float(v[2]))
	var far := not START.has(land)
	if far: p.z += game.far.Z0
	if v[1].begins_with("!"):
		var h: Object = game.far.terrain if far else (game.vareth.terrain if land == "vareth" else game.hf)
		p.y = h.height_at(p.x, p.z) + float(v[1].substr(1))
	else:
		p.y = float(v[1])
	return p

func _run() -> void:
	land = arg("land", "sanctuary")
	GameState.use_save_slot("photos_" + land)
	await boot()
	game.motion_lock = true
	game.player.visible = false
	var i := 0
	for s in arg("views").split(";", false):
		var ends := s.split(">")
		var from := spot(ends[0])
		var at := spot(ends[1])
		var lens := float(ends[1].split(",")[3]) if ends[1].split(",").size() > 3 else 62.0
		var xf := Transform3D(Basis.IDENTITY, from).looking_at(at)
		for n in 45:
			game.player.global_position = from - Vector3(0, 1.0, 0)
			game.player.velocity = Vector3.ZERO
			if n == 0: game._update_zone(1.0)
			await get_tree().process_frame
		var rid: RID = game.camera.get_camera_rid()
		for n in 8:
			game.player.global_position = from - Vector3(0, 1.0, 0)
			await RenderingServer.frame_pre_draw
			game.hud.visible = false
			for q in game.find_children("*", "CanvasLayer", true, false) + _huds() + [game.get("goal_marker"), game.get("toast_box")]:
				if q != null and is_instance_valid(q): q.visible = false
			RenderingServer.camera_set_perspective(rid, lens, 0.05, 1500.0)
			RenderingServer.camera_set_transform(rid, xf)
			await RenderingServer.frame_post_draw
		if arg("glide") != "":
			await _glide(from, at, lens, float(arg("glide")), i)
		else:
			get_viewport().get_texture().get_image().save_jpg(arg("out") + "/%02d.jpg" % i, 0.92)
		i += 1
	print("PHOTOS ", land, " ", i)

## --glide=<seconds>: for a film, the camera goes slowly in from each place, and a little to one side.
func _glide(from: Vector3, at: Vector3, lens: float, secs: float, i: int) -> void:
	print("VIEW %d frame %d" % [i, Engine.get_frames_drawn()])
	var rid: RID = game.camera.get_camera_rid()
	var size := get_viewport().get_visible_rect().size
	if size.y > size.x:
		lens = clampf(rad_to_deg(2.0 * atan(tan(deg_to_rad(lens * 0.5)) * 1.3)), 40.0, 88.0)
	var go := clampf(from.distance_to(at) * 0.16, 1.2, 9.0)
	var side := (at - from).cross(Vector3.UP).normalized() * go * 0.22 * (1.0 if i % 2 == 0 else -1.0)
	var t := 0.0
	while t < secs:
		t += get_process_delta_time()
		var eye := from + (at - from).normalized() * Vector3(1, 0.5, 1) * go * t / secs + side * (t / secs - 0.5)
		game.player.global_position = from - Vector3(0, 1.0, 0)
		game.player.velocity = Vector3.ZERO
		await RenderingServer.frame_pre_draw
		RenderingServer.camera_set_perspective(rid, lens, 0.05, 1500.0)
		RenderingServer.camera_set_transform(rid, Transform3D(Basis.IDENTITY, eye).looking_at(at))
		await get_tree().process_frame

func _huds() -> Array:
	return game.find_children("*", "Control", true, false).filter(func(n): return n.get_script() != null and n.get_script().resource_path.ends_with("combat_hud.gd"))
