extends Node
## How the camera behaves while Kael runs and the player turns the view, in numbers. No window needed.
##   godot --headless --path . --fixed-fps 60 res://tools/sanctuary/cam_feel.tscn -- [--set=near|vareth|aeth|ashen|drowned] [--trace]
## pop = the lens jumps towards or away from Kael by more than 0.25 m in one frame; jerk = the biggest change of its own speed, m/s in a frame

const GAME := "res://scenes/visual_prototype/hollow_crown_pixel_ascii.tscn"
const SETS := {      # x, y (0 = on the ground), z, heading
	"near": [[0, 0, -24, 180], [0, 0, 8, 0], [-40, 0.6, 24, 60], [-40, 0.6, 30, 200], [-74, 0, -34, 90], [0, -22.8, 12, 0], [-34, -20.8, 31, 0], [-34, -20.8, 31, 120]],
	"vareth": [[-175, 0, -14, 90], [-240, 0, 2, 90], [-296, 0, 112, 90], [-312, 0, 4, 90], [-344, 0, 60, 90], [-408, 0, -114, 90], [-436, 0, 164, 90], [-450, -2.8, 30, 90]],
	"aeth": [[150, 0, -4, 270], [215, 0, -4, 270], [366, 0, -8, 270], [396, 92.2, 80, 300], [372, 108.2, 112, 210], [499, 84.4, -28, 20], [476, 72.3, 60, 250]],
	"ashen": [[0, 0, 760, 180], [-24, 0, 896, 0], [0, 0, 890, 90], [131, 0, 975, 180], [-118, 0, 915, 90], [0, 37.5, 1130, 180]],
	"drowned": [[0, 0, 1545, 180], [0, 12.6, 1622, 180], [0, 12.6, 1690, 0], [0, 12.6, 1650, 90], [0, 15.4, 1852, 180], [0, 14.6, 1932, 180]]}
var game
var now_t := 0.0

func _ready() -> void:
	var which := "near"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--set="):
			which = a.get_slice("=", 1)
	GameState.use_save_slot("cam_feel_" + which)
	GameState.reset_progress()
	for f in ["boss.sentinel.defeated", "boss.monarch.defeated", "boss.monarch.choice_made", "boss.warden.defeated", "boss.gatebreaker.defeated", "boss.oathbroken.defeated", "door.sanctum_seal.open", "npc.ilyra.trial_passed"]:
		GameState.set_flag(f)
	await get_tree().process_frame
	game = (load(GAME) as PackedScene).instantiate()
	add_child(game)
	for i in 10:
		await get_tree().process_frame
	if which in ["ashen", "drowned"]:
		game.open_far_at(Vector3(SETS[which][0][0], 0, SETS[which][0][2]))
	var pops := 0
	var secs := 0.0
	var worst := 0.0
	var jerk_all := 0.0
	var turns := 0.0
	var ins := 0
	var through := 0
	for s in SETS[which]:
		var p := Vector3(s[0], s[1], s[2])
		if p.y == 0.0:
			var t = game.far.terrain if which in ["ashen", "drowned"] else game.hf
			p.y = t.height_at(p.x, p.z) + 1.0
		game._place_player(p, deg_to_rad(float(s[3])))
		var yaw0: float = game.camera_yaw
		for i in 30:
			await get_tree().process_frame
		Input.action_press("move_forward") if InputMap.has_action("move_forward") else _key(KEY_W, true)
		var last_r := -1.0
		var last_c := Vector3.ZERO
		var last_v := Vector3.ZERO
		var n := 0
		var here := 0
		var ins0 := ins
		var thr0 := through
		var jerk := 0.0
		for i in 420:
			game.player_health = 100.0
			game.player_iframes = 9.0
			game.camera_yaw = yaw0 + sin(i / 60.0 * 1.1) * 1.9      # the player looks about as he runs
			await get_tree().process_frame
			var c: Vector3 = game.camera.global_position
			var r: float = c.distance_to(game.cam_focus)
			if last_r >= 0.0 and n > 2:
				var d := absf(r - last_r)
				worst = maxf(worst, d)
				if d > 0.25:
					here += 1
					if OS.get_cmdline_user_args().has("--trace"): print("   pop %.2f -> %.2f at %d: %s off %s avoid %s" % [last_r, r, i, game.rig.why if game.rig else "", game.rig._off if game.rig else "", game.cam_avoid])
				var v := (c - last_c) * 60.0
				if n > 3:
					jerk = maxf(jerk, (v - last_v).length())
				last_v = v
			last_r = r
			last_c = c
			n += 1
			var sp = game._get_direct_space_state()
			if sp != null and game._cam_overlaps(sp, c, [game.player.get_rid()] as Array[RID]):
				ins += 1
				if game._cam_inside(sp, c, [game.player.get_rid()] as Array[RID]):
					through += 1
					if OS.get_cmdline_user_args().has("--trace") and through % 6 == 2:
						var ex := [game.player.get_rid()] as Array[RID]
						var f: Vector3 = game._dbg_pivot
						var pr := PhysicsShapeQueryParameters3D.new()
						pr.shape = game._cam_shape
						pr.transform = Transform3D(Basis.IDENTITY, f)
						pr.motion = c - f
						pr.collision_mask = 11
						pr.exclude = ex
						var hits = sp.intersect_shape(pr, 4)
						print("   DBG pivot %s r %.2f cast %s at-pivot %s" % [f, game._cam_shape.radius, sp.cast_motion(pr), hits.map(func(h): return [h["collider"].name, "layer", h["collider"].collision_layer, "kael mask", game.player.collision_mask, h["collider"].shape_owner_get_shape(0, 0).get_class(), h["collider"].shape_owner_get_shape(0, 0).get("size")])])
					if OS.get_cmdline_user_args().has("--trace") and through % 6 == 1:
						var q := PhysicsShapeQueryParameters3D.new()
						q.shape = game._cam_lens
						q.transform = Transform3D(Basis.IDENTITY, c)
						q.collision_mask = 11
						q.exclude = [game.player.get_rid()] as Array[RID]
						var o = sp.intersect_shape(q, 1)
						var b: Node = o[0]["collider"] if o.size() > 0 else null
						print("   enc '%s' seen through %s" % [game.current_encounter, b != null and game.clear_view.rids.has(b.get_rid())]); print("   IN at %d arm %.2f len %.2f %s cam %s kael %s in %s %s shape %s excl %s" % [i, r, game.cam_len, game.rig.why, c, game.player.global_position, b.get_path() if b else "", b.global_position if b else "", o[0]["shape"] if b else -1, game.clear_view != null])
		_key(KEY_W, false)
		if InputMap.has_action("move_forward"):
			Input.action_release("move_forward")
		pops += here
		secs += 7.0
		jerk_all += jerk
		print("CAM %-8s (%d, %d) went %.1f m, pops %d, jerk %.1f, touching %d, inside %d" % [which, s[0], s[2], Vector2(game.player.global_position.x - p.x, game.player.global_position.z - p.z).length(), here, jerk, ins - ins0, through - thr0])
	print("CAM_FEEL %s pops %d in %.0f s, worst jump %.2f m, mean worst jerk %.1f, frames touching geometry %d, lens inside %d" % [which, pops, secs, worst, jerk_all / SETS[which].size(), ins, through])
	get_tree().quit()

func _key(k: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = down
	Input.parse_input_event(e)
