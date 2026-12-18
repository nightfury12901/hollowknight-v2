extends Node

# Captures idle / walking / running / attacking screenshots of Kael through the real ASCII pipeline.
# Works on the original script and on the new one (it only calls _animate_kael / _trigger_kael_action),
# so run it once before and once after:
#   godot --path . res://tools/kael_shots.tscn -- --out=/tmp/shots --tag=after
# (needs a display or xvfb with a GL driver; --headless renders nothing)

const GAME_SCENE := preload("res://scenes/visual_prototype/hollow_crown_pixel_ascii.tscn")
const PLAYER_SPEED := 6.0

var game: Control
var out_dir := ""
var tag := "after"

func _ready() -> void:
	if out_dir.is_empty():
		out_dir = OS.get_user_data_dir().path_join("kael_shots")
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			out_dir = arg.get_slice("=", 1)
		if arg.begins_with("--tag="):
			tag = arg.get_slice("=", 1)
	if not out_dir.is_absolute_path():
		out_dir = ProjectSettings.globalize_path(out_dir)
	DirAccess.make_dir_recursive_absolute(out_dir)
	game = GAME_SCENE.instantiate() as Control
	add_child(game)
	await get_tree().process_frame
	await get_tree().process_frame
	game.set_physics_process(false) # we drive Kael's animation by hand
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

	await _hold("idle", 1.2, 0.0, [1.1])
	await _hold("walking", 1.6, 1.0, [1.5, 1.6])
	await _hold("running", 1.8, 1.45, [1.7, 1.8])
	# Attack: stand still, trigger a slash, grab the swing mid-way (action is 0.38 s long).
	await _hold("idle_before_attack", 0.4, 0.0, [])
	game.attack_cooldown = 0.42
	game._trigger_kael_action("slash", 0.38, 1.0)
	await _hold("attacking", 0.2, 0.0, [0.17])
	await _hold("settle", 0.6, 0.0, [])
	game.attack_cooldown = 0.95
	game._trigger_kael_action("combo", 1.15)
	await _hold("combo", 0.8, 0.0, [0.5, 0.75])
	await _hold("dodge_settle", 0.25, 0.0, [])
	game._trigger_kael_action("dodge", 0.28)
	await _hold("dodging", 0.30, 1.45, [0.10, 0.20])
	print("KAEL_SHOTS_DONE ", out_dir)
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

# Runs the animation for `seconds` at speed ratio `ratio` (1.0 = walk, ~1.45 = sprint) and saves a
# screenshot at every time in `shots` (seconds from the start of this hold).
func _hold(state: String, seconds: float, ratio: float, shots: Array) -> void:
	var t := 0.0
	var next := 0
	var vel := Vector3(0.0, 0.0, -PLAYER_SPEED * ratio) # Kael faces -Z
	while t < seconds:
		var dt := get_process_delta_time()
		game.player.velocity = vel
		game._animate_kael(dt, ratio)
		_reset_pose_keep_anim()
		await get_tree().process_frame
		t += dt
		if next < shots.size() and t >= float(shots[next]):
			await RenderingServer.frame_post_draw
			var img: Image = get_viewport().get_texture().get_image()
			var suffix := "" if shots.size() == 1 else "_%d" % next
			img.save_png(out_dir.path_join("%s_%s%s.png" % [tag, state, suffix]))
			next += 1

func _reset_pose_keep_anim() -> void:
	game.player.global_position = Vector3(0.0, 1.0, 5.0)
