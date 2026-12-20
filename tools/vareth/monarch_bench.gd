extends Node
## Rootbound Monarch frame-time bench and visual capture, in the real game, windowed, vsync off.
##   godot --path . res://tools/vareth/monarch_bench.tscn -- --perf [--monarch-v1]
##   godot --path . res://tools/vareth/monarch_bench.tscn -- --shots=DIR [--monarch-v1]
## --perf prints MBENCH lines: average/p95/max frame ms, FPS, GPU and CPU render time of the 3D
## viewport, draw calls and primitives, for: the boss idle (close, gameplay and full-arena
## distance), attacks, the phase 1->2 transition, heavy root effects in phase 2, the phase 3 rise,
## and two isolation runs (boss model hidden; phase 2 without the extra waves).
## --shots saves PNGs of the same situations plus attack impact frames.

const GAME_SCENE := "res://scenes/visual_prototype/hollow_crown_pixel_ascii.tscn"
const ARENA := Vector3(-440.0, -24.0, -40.0)

var game: Node
var m
var shots_dir := ""
var vp_rid: RID
var cam_from := Vector3.INF      # free camera override (boss-local when cam_local), applied after the game's camera
var cam_to := Vector3.ZERO
var cam_local := true

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 1000
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			shots_dir = a.substr(8)
	if shots_dir != "":
		DirAccess.make_dir_recursive_absolute(shots_dir)
	GameState.use_save_slot("capture")
	GameState.reset_progress()
	GameState.set_flag("boss.sentinel.defeated")
	game = (load(GAME_SCENE) as PackedScene).instantiate()
	add_child(game)
	await _wait(1.5)
	vp_rid = game.render_viewport.get_viewport_rid() if is_instance_valid(game.get("render_viewport")) else get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp_rid, true)
	game._place_player(Vector3(-440.0, -23.0, -30.0), PI)
	await _wait(0.3)
	game.start_encounter("monarch")
	await _wait(3.2)
	m = game.monarch
	print("MBENCH model ", m.kind if m != null else "none")
	var sp: PhysicsDirectSpaceState3D = game.player.get_world_3d().direct_space_state
	for y in [-22.0, -18.0, -16.0, -14.0, -12.0, -10.0, -8.0]:
		for x in [-440.0, -438.5]:
			var hit := sp.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, y, -44.0), Vector3(x, y, -75.0), 0xFFFFFFFF, [game.player.get_rid(), game.enemy.get_rid()]))
			print("MBENCH trunk surface x %.1f y %.1f -> z %s" % [x, y, str((hit["position"] as Vector3).z) if not hit.is_empty() else "none"])
	if OS.get_cmdline_user_args().has("--perf"):
		await perf()
	if shots_dir != "":
		await shots()
	get_tree().quit()

func _process(_d: float) -> void:
	if is_instance_valid(game) and game.get("player") != null:
		game.player_iframes = 999.0
		game.player_health = game.player_max_health
	if cam_from != Vector3.INF and m != null and is_instance_valid(game.camera):
		var xf: Transform3D = m.body_root.global_transform if cam_local else Transform3D.IDENTITY
		var a: Vector3 = xf * cam_from
		var b: Vector3 = xf * cam_to
		game.camera.global_transform = Transform3D(Basis.looking_at(b - a, Vector3.UP), a)

## A free-camera shot: from/to in the Monarch's own frame (x right, y up, -z its front).
func free_shot(name: String, from: Vector3, to: Vector3, settle: float = 0.6, local := true) -> void:
	cam_local = local
	cam_from = from
	cam_to = to
	await _wait(settle)
	await shot(name)
	cam_from = Vector3.INF

func _wait(s: float) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < int(s * 1000.0):
		await get_tree().process_frame

## Stands Kael `dist` metres from the Monarch's body on the line toward `from_dir`, and frames
## the camera behind Kael looking at the boss.
func view(dist: float, cam_dist: float, pitch_deg: float, from_dir: Vector3 = Vector3(0, 0, 1), target: Vector3 = Vector3.INF) -> void:
	var b: Vector3 = m.body_root.global_position if target == Vector3.INF else target
	var p := Vector3(b.x, 0.0, b.z) + from_dir.normalized() * dist
	p.y = -23.0
	game._place_player(p, 0.0)
	aim(b, cam_dist, pitch_deg)

func aim(b: Vector3, cam_dist: float, pitch_deg: float) -> void:
	var p: Vector3 = game.player.global_position
	game.camera_yaw = atan2(p.x - b.x, p.z - b.z)
	game.camera_pitch = deg_to_rad(pitch_deg)
	game.camera_distance = cam_dist

func measure(label: String, seconds: float, driver: Callable) -> void:
	var t_w := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t_w < 800:
		await get_tree().process_frame
		driver.call()
	var times: Array = []
	var gpu := 0.0
	var cpu_r := 0.0
	var draws := 0
	var prims := 0
	var t0 := Time.get_ticks_usec()
	var last := t0
	while Time.get_ticks_usec() - t0 < int(seconds * 1000000.0):
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		times.append(float(now - last) / 1000.0)
		last = now
		driver.call()
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp_rid)
		cpu_r += RenderingServer.viewport_get_measured_render_time_cpu(vp_rid)
		draws = maxi(draws, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
		prims = maxi(prims, int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
	var n := times.size()
	var sum := 0.0
	for x in times:
		sum += float(x)
	times.sort()
	var avg := sum / float(n)
	print("MBENCH %-24s avg %6.2f ms  %5.0f fps  p95 %6.2f  max %6.2f  gpu %5.2f  cpu-render %5.2f  draws<=%d  prims<=%d  frames %d" % [
		label, avg, 1000.0 / avg, float(times[int(n * 0.95)]), float(times[n - 1]), gpu / n, cpu_r / n, draws, prims, n])

func perf() -> void:
	var hold := func() -> void:
		m.cooldown = 99.0
	m.cooldown = 99.0
	view(5.0, 3.6, 6.0)
	await measure("idle_close", 4.0, func(): hold.call(); aim(m.body_root.global_position, 3.6, 6.0))
	view(8.0, 7.5, 12.0)
	await measure("idle_gameplay", 4.0, func(): hold.call(); aim(m.body_root.global_position, 7.5, 12.0))
	m.model.visible = false
	await measure("isolate_model_hidden", 4.0, func(): hold.call(); aim(m.body_root.global_position, 7.5, 12.0))
	m.model.visible = true
	view(18.0, 12.0, 24.0, Vector3(0.3, 0, 1))
	await measure("arena_full", 4.0, func(): hold.call(); aim(m.body_root.global_position, 12.0, 24.0))
	view(5.5, 7.5, 12.0)
	await measure("attacks", 8.0, func():
		if m.state == "chase":
			m.cooldown = 0.0
		aim(m.body_root.global_position, 7.5, 12.0))
	m._cancel_attack()
	m.state = "chase"
	game.enemy_health = game.enemy_max_health * 0.59
	view(9.0, 9.0, 16.0)
	await measure("phase_transition_1to2", 4.5, func(): aim(m.body_root.global_position, 9.0, 16.0))
	var t_c := Time.get_ticks_msec()
	while m.state != "clinging" and Time.get_ticks_msec() - t_c < 6000:
		await get_tree().process_frame
	var deck: Vector3 = m.NODE + Vector3(1.6, 1.2, 4.0)
	game._place_player(deck, 0.0)
	await measure("phase2_clinging", 4.0, func(): aim(m.body_root.global_position, 10.0, 18.0))
	var wave := [0.0]
	await measure("roots_heavy", 6.0, func():
		wave[0] -= get_process_delta_time()
		if wave[0] <= 0.0:
			wave[0] = 0.7
			m._erupt_wave()
		aim(m.body_root.global_position, 10.0, 18.0))
	print("MBENCH roots_heavy hazards at end: ", m.hazards.size())
	m.free_hazards_only()
	game.enemy_health = game.enemy_max_health * 0.24
	await _wait(0.2)
	view(9.0, 9.0, 14.0)
	await measure("phase3_fall_and_rise", 4.5, func(): aim(m.body_root.global_position, 9.0, 14.0))

func shot(name: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.save_png(shots_dir.path_join(name + ".png"))
	print("MBENCH shot ", name)

## Waits until the boss reaches `state_name` (and optionally `extra` seconds into it), aiming.
func until_state(state_name: String, extra: float, cam_dist: float, pitch: float, limit: float = 8.0) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < int(limit * 1000.0):
		await get_tree().process_frame
		aim(m.body_root.global_position, cam_dist, pitch)
		if m.state == state_name and m.t >= extra:
			return

func shots() -> void:
	m.cooldown = 99.0
	view(4.6, 3.4, 4.0)
	await measure("settle", 1.0, func(): m.cooldown = 99.0; aim(m.body_root.global_position + Vector3(0, 2.0, 0), 3.4, 4.0))
	await shot("01_close_front")
	view(4.6, 3.4, 4.0, Vector3(1, 0, 0.6))
	await measure("settle", 1.0, func(): m.cooldown = 99.0; aim(m.body_root.global_position + Vector3(0, 2.0, 0), 3.4, 4.0))
	await shot("02_close_quarter")
	view(8.0, 7.5, 12.0)
	await measure("settle", 1.5, func(): m.cooldown = 99.0; aim(m.body_root.global_position, 7.5, 12.0))
	await shot("03_gameplay")
	view(18.0, 12.0, 24.0, Vector3(0.3, 0, 1))
	await measure("settle", 1.0, func(): m.cooldown = 99.0; aim(m.body_root.global_position, 12.0, 24.0))
	await shot("04_arena")
	# Close-ups of the armour, in the boss's frame (scale 1.25 applied): Kael 4 m in front.
	view(4.0, 3.4, 4.0)
	var closeups := [["c1_pauldron", Vector3(2.6, 5.4, -2.2), Vector3(1.4, 4.4, 0.0)],
		["c2_crown_head", Vector3(0.5, 5.4, -2.6), Vector3(0.0, 4.9, -0.2)],
		["c3_growth_core", Vector3(0.3, 3.7, -3.1), Vector3(0.0, 3.7, -0.8)],
		["c4_shield_arm", Vector3(3.8, 2.9, -1.6), Vector3(1.9, 2.5, -0.1)],
		["c5_root_talons", Vector3(-3.2, 1.8, -2.6), Vector3(-1.6, 1.5, -0.4)],
		["c6_back_arch", Vector3(0.8, 4.8, 3.8), Vector3(0.0, 3.8, 0.7)]]
	for c in closeups:
		m.cooldown = 99.0
		await free_shot(c[0], c[1], c[2])
	for a in [["sweep", "05_sweep_tell", "06_sweep_impact"], ["slam", "07_slam_tell", "08_slam_impact"], ["grab", "09_grab_tell", "10_grab_impact"], ["bash", "11_bash_tell", "12_bash_impact"]]:
		if not m.can_attack(a[0]):
			continue
		m._cancel_attack()
		m.state = "chase"
		view(6.0, 8.0, 12.0, Vector3(0.7, 0, 1))
		await _wait(0.5)
		var to: Vector3 = (game.player.global_position - m.body_root.global_position) * Vector3(1, 0, 1)
		m._begin_attack(a[0], to)
		await until_state(a[0] + "_tell", float(m.ATTACKS[a[0]]["tell"]) * 0.7, 8.0, 12.0)
		await shot(a[1])
		await until_state(a[0], 0.05, 8.0, 12.0)
		await shot(a[2])
		await until_state("chase", 0.0, 8.0, 12.0, 4.0)
	await until_state("chase", 0.0, 8.0, 12.0, 4.0)
	m._cancel_attack()
	m.state = "chase"
	m.cooldown = 99.0
	game.enemy_health = game.enemy_max_health * 0.59
	var toward_mid: Vector3 = (ARENA - m.body_root.global_position) * Vector3(1, 0, 1)
	view(8.0, 7.0, 6.0, toward_mid if toward_mid.length() > 1.0 else Vector3(0, 0, 1))
	await until_state("phase_shift", 0.85, 7.0, 6.0)
	await shot("13_phase_roar")
	await until_state("clinging", 1.0, 7.0, 6.0)
	game._place_player(Vector3(-437.0, -23.0, -44.0), 0.0)
	m.pod_t = 99.0
	await free_shot("14_clinging_from_floor", Vector3(-433.0, -18.0, -42.0), m.body_root.global_position + Vector3(0, 2.8, 0), 1.0, false)
	await free_shot("14b_clinging_from_deck", m.NODE + Vector3(4.5, 2.2, 3.5), m.NODE + Vector3(-0.8, 1.8, 0.0), 0.6, false)
	game.enemy_health = game.enemy_max_health * 0.24
	view(9.0, 9.0, 12.0)
	await until_state("phase_shift", 1.2, 9.0, 12.0)
	await shot("15_phase3_rise")
	m.state = "stagger"
	m.t = 0.0
	m._play("Stagger", 0.3)
	view(4.5, 4.5, 6.0)
	await measure("settle", 1.2, func(): m.t = 0.0; aim(m.body_root.global_position + Vector3(0, 1.0, 0), 4.5, 6.0))
	print("MBENCH stagger anim ", m.ap.current_animation)
	cam_local = true
	cam_from = Vector3(5.5, 2.0, -2.5)
	cam_to = Vector3(0.0, 1.6, -0.3)
	await measure("settle", 0.6, func(): m.t = 0.0)
	await shot("16_stagger_side")
	cam_from = Vector3(0.6, 2.2, -3.6)
	cam_to = Vector3(0.0, 2.2, -0.5)
	await measure("settle", 0.6, func(): m.t = 0.0)
	await shot("17_stagger_core_front")
	# The outcomes: the severed body falls (grounded Death pose), the offered one kneels.
	m.on_defeated()
	m.free_hazards_only()
	m.resolve_pose(false)
	cam_from = Vector3(6.5, 0.35, 1.5)
	cam_to = Vector3(0.0, 0.5, 0.0)
	await measure("settle", 3.4, func(): pass)
	await shot("18_severed_floor_level")
	cam_from = Vector3(5.0, 4.5, 4.0)
	cam_to = Vector3(0.0, 0.6, 0.0)
	await measure("settle", 0.4, func(): pass)
	await shot("19_severed_above")
	m.resolve_pose(true)
	cam_from = Vector3(5.5, 0.35, 3.0)
	cam_to = Vector3(0.0, 1.2, 0.0)
	await measure("settle", 2.0, func(): pass)
	await shot("20_offered_floor_level")
	cam_from = Vector3.INF
