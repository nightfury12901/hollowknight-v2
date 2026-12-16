extends Node

const GAME_SCENE := preload("res://scenes/visual_prototype/hollow_crown_pixel_ascii.tscn")

var game: Control
var out_dir: String = ""

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out_dir = arg.get_slice("=", 1)
	if out_dir == "":
		out_dir = "res://tools/shots_out"
	DirAccess.make_dir_recursive_absolute(out_dir)

	game = GAME_SCENE.instantiate() as Control
	add_child(game)

	await get_tree().process_frame
	await get_tree().process_frame

	# Freeze AI, movement, and mouse look so camera, Kael, and Sentinel stay locked at baseline.
	game.set_physics_process(false)
	game.set_process_input(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	game.enemy_stun = 99999.0
	game.enemy_max_health = 99999.0
	game.enemy_health = 99999.0
	game.player_max_health = 99999.0
	game.player_health = 99999.0
	if is_instance_valid(game.crosshair_node):
		game.crosshair_node.visible = false
	if is_instance_valid(game.message_label):
		game.message_label.visible = false

	_reset_pose()
	await get_tree().process_frame
	await get_tree().process_frame

	var fwd := Vector3(0.0, 0.0, -1.0)
	var p_feet: Vector3 = game._feet(game.player)
	var e_feet: Vector3 = game._feet(game.enemy)
	var void_tgt: Vector3 = e_feet + Vector3(1.9, 0.0, 0.0)

	var jobs: Array = [
		{"name": "hitflash", "times": [0.03, 0.08, 0.16, 0.28], "spawn": func(): return game._fx_spawn("hitflash", e_feet, e_feet, {"size": 1.1})},
		{"name": "slash", "times": [0.04, 0.10, 0.22, 0.36], "spawn": func(): return game._fx_spawn("slash", p_feet + fwd * 0.5, p_feet + fwd * 3.5, {"dest": p_feet + fwd * 0.5, "flipy": false})},
		{"name": "combo", "times": [0.35, 0.72, 0.90, 1.25], "spawn": func(): return game._fx_spawn("combo", p_feet + fwd * 2.3, p_feet + fwd * 2.3, {"dir": fwd})},
		{"name": "whirl", "times": [0.15, 0.45, 0.75, 1.05], "spawn": func(): return game._fx_spawn("whirl", p_feet, p_feet, {"tick": 0})},
		{"name": "blink", "times": [0.06, 0.35, 0.60, 0.80], "spawn": func(): return game._fx_spawn("blink", p_feet + fwd * 0.6, p_feet + fwd * 6.6, {"dest": p_feet + fwd * 6.6})},
		{"name": "wave", "times": [0.35, 0.75, 1.00, 1.22], "spawn": func(): return game._fx_spawn("wave", p_feet, p_feet + fwd * 14.0, {})},
		{"name": "boomerang", "times": [0.18, 0.45, 0.78, 1.05], "spawn": func(): return game._fx_spawn("boomerang", p_feet, p_feet + fwd * 9.0, {})},
		{"name": "storm", "times": [0.50, 1.40, 1.66, 2.25], "spawn": func(): return game._fx_spawn("storm", e_feet, e_feet, {})},
		{"name": "arcane", "times": [0.25, 0.55, 0.74, 1.05], "spawn": func(): return game._fx_spawn("arcane", p_feet, e_feet, {})},
		{"name": "gravity", "times": [0.45, 1.05, 1.24, 1.75], "spawn": func(): return game._fx_spawn("gravity", e_feet, e_feet, {})},
		{"name": "void", "times": [0.75, 1.65, 1.96, 2.25], "spawn": func(): return game._fx_spawn("void", p_feet, void_tgt, {})},
		{"name": "levelup", "times": [0.20, 0.65, 1.40, 2.30], "spawn": func(): return game._fx_spawn("levelup", p_feet, p_feet, {"follow": "player"})},
		{"name": "soul", "times": [0.35, 1.00, 1.80, 2.60], "spawn": func(): return game._fx_spawn("soul", p_feet, p_feet, {})},
		{"name": "slam", "times": [0.04, 0.12, 0.25, 0.45], "spawn": func(): return game._fx_spawn("slam", e_feet + Vector3(0.0, 0.0, 1.2), e_feet + Vector3(0.0, 0.0, 1.2), {})},
	]

	for j in jobs:
		await _capture_fx(j)
		await _clear_fx()

	await _capture_telegraph()
	print("FX_SHOTS_DONE")
	get_tree().quit()

func _reset_pose() -> void:
	game.player.global_position = Vector3(0.0, 1.0, 5.0)
	game.player.rotation = Vector3.ZERO
	game.camera_yaw = 0.0
	game.camera_pitch = 0.16
	game.camera_distance = 3.6
	game.cam_shake = 0.0
	game.enemy.global_position = Vector3(0.0, 1.0, -5.0)
	game.enemy.look_at(Vector3(0.0, 1.0, 5.0), Vector3.UP)
	game._update_camera(1.0)
	game.floaters.clear()

func _clear_fx() -> void:
	for inst in game.fx_instances:
		game._fx_free(inst)
	game.fx_instances.clear()
	if is_instance_valid(game.fx3d):
		game.fx3d.tick(20.0)
	game._set_telegraph(false)
	_reset_pose()
	await get_tree().process_frame
	await get_tree().process_frame

func _capture_fx(job: Dictionary) -> void:
	var ename: String = job["name"]
	var times: Array = job["times"]
	var spawner: Callable = job["spawn"]
	var inst: Dictionary = spawner.call()
	var idx := 0
	var max_wait := 0
	while idx < times.size() and max_wait < 300:
		_reset_pose()
		if ename != "hitflash":
			for k in range(game.fx_instances.size() - 1, -1, -1):
				var other: Dictionary = game.fx_instances[k]
				if str(other["kind"]) == "hitflash":
					game._fx_free(other)
					game.fx_instances.remove_at(k)
		await get_tree().process_frame
		max_wait += 1
		if not game.fx_instances.has(inst):
			break
		if float(inst["t"]) >= float(times[idx]):
			await RenderingServer.frame_post_draw
			var img: Image = get_viewport().get_texture().get_image()
			var path := out_dir.path_join("%s_%d.png" % [ename, idx])
			img.save_png(path)
			idx += 1

func _capture_telegraph() -> void:
	_reset_pose()
	game._ensure_telegraph()
	var ramps := [0.15, 0.50, 0.80, 0.96]
	var dir := Vector3(0.0, 0.0, 1.0)
	for i in ramps.size():
		_reset_pose()
		game._set_telegraph(true, dir, float(ramps[i]))
		await get_tree().process_frame
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img: Image = get_viewport().get_texture().get_image()
		var path := out_dir.path_join("telegraph_%d.png" % i)
		img.save_png(path)
	game._set_telegraph(false)
