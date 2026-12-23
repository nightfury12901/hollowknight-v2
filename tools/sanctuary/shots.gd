extends Node
## Captures gameplay frames of the real game scene.
## Needs a window (not --headless):
##   Godot_console.exe --path . res://tools/sanctuary/shots.tscn -- --out=C:/tmp/shots --shot=name:x,y,z:yaw:pitch[:dist] ...
## Optional: --setup=flag1,flag2 sets world-state flags before capture (e.g. sentinel_defeated).
## Optional: --clean hides the HUD, titles and prompts (scenery pictures).
## Optional: --enemy-front stands the current enemy 3.2 m in front of Kael before each capture.

const GAME_SCENE := "res://scenes/visual_prototype/hollow_crown_pixel_ascii.tscn"

var game: Control
var out_dir := ""
var shots: Array = []
var setup_flags: PackedStringArray = []
var save_raw := false
var _shot_i := 0
var settle_time := 1.4

func _ready() -> void:
	out_dir = OS.get_user_data_dir().path_join("sanctuary_shots")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out_dir = arg.get_slice("=", 1)
		elif arg.begins_with("--shot="):
			shots.append(_parse_shot(arg.substr(7)))
		elif arg.begins_with("--setup="):
			setup_flags = arg.substr(8).split(",", false)
		elif arg == "--raw":
			save_raw = true
		elif arg.begins_with("--settle="):
			settle_time = float(arg.get_slice("=", 1))
	DirAccess.make_dir_recursive_absolute(out_dir)
	# Start a fresh, throwaway save so captures are deterministic and never touch the player's save.
	GameState.use_save_slot("capture")
	GameState.reset_progress()
	for flag in setup_flags:
		GameState.apply_debug_setup(flag)
	game = (load(GAME_SCENE) as PackedScene).instantiate() as Control
	add_child(game)
	await get_tree().process_frame
	await get_tree().process_frame
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if shots.is_empty():
		shots.append(_parse_shot("default"))
	for shot in shots:
		await _capture(shot)
	print("SANCTUARY_SHOTS_DONE ", out_dir)
	get_tree().quit()

func _parse_shot(text: String) -> Dictionary:
	var parts := text.split(":")
	var shot := {"name": parts[0]}
	if parts.size() >= 4:
		var p := parts[1].split(",")
		shot["pos"] = Vector3(float(p[0]), float(p[1]) if p[1] != "g" else 0.0, float(p[2]))
		shot["seat"] = p[1] == "g"  # "g" = stand on the terrain
		shot["yaw"] = deg_to_rad(float(parts[2]))
		shot["pitch"] = deg_to_rad(float(parts[3]))
		if parts.size() >= 5:
			shot["dist"] = float(parts[4])
	return shot

func _capture(shot: Dictionary) -> void:
	if shot.has("pos") and is_instance_valid(game.player):
		var pos: Vector3 = shot["pos"]
		if shot.get("seat", false) and game.get("hf") != null:
			pos.y = game.hf.height_at(pos.x, pos.z) + 1.0
		game.player.global_position = pos
		if game.has_method("_place_player"):
			game._place_player(pos, shot["yaw"])
		game.player.velocity = Vector3.ZERO
		game.camera_yaw = shot["yaw"]
		game.camera_pitch = shot["pitch"]
		if shot.has("dist"):
			game.camera_distance = shot["dist"]
		game.player.rotation.y = shot["yaw"]
		game._update_camera(1.0)
	var start_ms := Time.get_ticks_msec()
	while Time.get_ticks_msec() - start_ms < int(settle_time * 1000.0):
		await get_tree().process_frame
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--boss-poses=") and game.get("sentinel_boss") != null:
			var poses := arg.substr(13).split(",")
			game.sentinel_boss.debug_pose = poses[mini(_shot_i, poses.size() - 1)]
	_shot_i += 1
	if OS.get_cmdline_user_args().has("--enemy-front") and is_instance_valid(game.enemy) and is_instance_valid(game.player):
		# Pose check: stand the current enemy 3.2 m in front of Kael, facing him, for one frame.
		var fwd: Vector3 = game.player.global_position - game.camera.global_position
		fwd.y = 0.0
		var ep: Vector3 = game.player.global_position + fwd.normalized() * 3.2
		game.enemy.global_position = ep
		game.enemy.look_at(Vector3(game.player.global_position.x, ep.y, game.player.global_position.z), Vector3.UP)
		await get_tree().process_frame
		await get_tree().process_frame
	if String(shot["name"]).begins_with("front"):   # Kael turned to the lens for a portrait
		game.set_physics_process(false)
		game.player.rotation.y = shot["yaw"] + PI - 0.5
		await get_tree().process_frame
		await get_tree().process_frame
	var clean := OS.get_cmdline_user_args().has("--clean") and is_instance_valid(game.render_viewport)
	var image: Image = (game.render_viewport if clean else get_viewport()).get_texture().get_image()
	game.set_physics_process(true)
	var path := out_dir.path_join(String(shot["name"]) + ".png")
	image.save_png(path)
	if save_raw and is_instance_valid(game.render_viewport):
		game.render_viewport.get_texture().get_image().save_png(out_dir.path_join(String(shot["name"]) + "_raw.png"))
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--near="):
			var q := arg.substr(7).split(",")
			_near(Vector2(float(q[0]), float(q[1])))
		if arg.begins_with("--pick="):
			var f := arg.substr(7).split(",")
			_pick(Vector2(float(f[0]), float(f[1])))
	print("SHOT ", path, " player=", game.player.global_position if is_instance_valid(game.player) else Vector3.ZERO, " cam=", game.camera.global_position if is_instance_valid(game.camera) else Vector3.ZERO, " enemy=", game.enemy.global_position if is_instance_valid(game.enemy) else "none", " probe=", game.debug_camera_probe() if game.has_method("debug_camera_probe") else "")

## --near=fx,fy: what stands within 1.6 m of the ground point under that screen fraction.
func _near(frac: Vector2) -> void:
	var cam: Camera3D = game.camera
	var v := frac * Vector2(game.render_viewport.size)
	var from := cam.project_ray_origin(v)
	var dir := cam.project_ray_normal(v)
	var at := from + dir * ((from.y - 0.4) / maxf(-dir.y, 0.01))
	print("PICK ground ", at)
	for n in game.get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		var gi := n as GeometryInstance3D
		if not gi.is_visible_in_tree():
			continue
		if gi is MultiMeshInstance3D:
			var mm := (gi as MultiMeshInstance3D).multimesh
			for i in mm.instance_count:
				if (gi.global_transform * mm.get_instance_transform(i)).origin.distance_to(at) < 1.6 and mm.mesh.get_aabb().size.x > 0.3:
					print("PICK near MM ", gi.get_path(), " ", mm.mesh.get_aabb().size)
					break
		elif gi.get_aabb().size.length() < 6.0 and (gi.global_transform * gi.get_aabb()).get_center().distance_to(at) < 1.6:
			print("PICK near ", gi.get_path(), " ", gi.get_aabb().size, " ", gi.get_parent().get_script())

## --pick=fx,fy (0..1 screen fractions): lists meshes whose bounds the view ray crosses, nearest first.
func _pick(frac: Vector2) -> void:
	var cam: Camera3D = game.camera
	var vp_size := Vector2(game.render_viewport.size)
	var from := cam.project_ray_origin(frac * vp_size)
	var dir := cam.project_ray_normal(frac * vp_size)
	var hits := []
	for n in game.get_tree().root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if not mi.is_visible_in_tree() or mi.mesh == null:
			continue
		var aabb := mi.global_transform * mi.get_aabb()
		var hit = aabb.intersects_ray(from, dir)
		if hit != null:
			hits.append([from.distance_to(hit), mi])
	hits.sort_custom(func(a, b): return a[0] < b[0])
	for i in mini(hits.size(), 8):
		var mi: MeshInstance3D = hits[i][1]
		var mat = mi.material_override if mi.material_override else (mi.mesh.surface_get_material(0) if mi.mesh.get_surface_count() > 0 else null)
		var col = (mat as BaseMaterial3D).albedo_color if mat is BaseMaterial3D else (mat.get_class() if mat else "none")
		print("PICK ", frac, " d=", snappedf(hits[i][0], 0.1), " ", mi.get_path(), " size=", mi.get_aabb().size, " mat=", mat.resource_name if mat else "", " ", col)
