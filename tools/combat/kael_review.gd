extends "res://tools/combat/combat_suite.gd"
## Kael seen in the running game, driven by the same key and mouse events as a player:
##   godot --path . --fixed-fps 60 --resolution 480x480 res://tools/combat/kael_review.tscn -- --only=<section> --out=<dir>
## stills | move | light | heavy | defence | roll | hurt | world | stow (contact sheets); cape | back | slip | cost (numbers)

var out := "user://kael_review"
var cam: Camera3D
var ang := 0.6            # camera round Kael: 0 = in front of him
var dist := 4.2
var high := 0.35
var aim := 0.0
var follow_face := true
var cells: Array[Image] = []
var on_hand := false

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	cam = Camera3D.new()
	cam.fov = 32.0
	super._ready()

func _process(_d: float) -> void:
	if game == null or not is_instance_valid(game.player) or not cam.is_inside_tree():
		return
	var k: Vector3 = kpos()
	var yaw: float = (game.player.global_rotation.y if follow_face else 0.0) + ang + PI
	var t: Vector3 = game.sword_grip.global_position if on_hand else k + Vector3.UP * (0.02 + aim)
	cam.global_position = t + Vector3(sin(yaw), 0.0, cos(yaw)) * dist + Vector3.UP * high
	cam.look_at(t)
	if not close.is_empty():
		var sk: Skeleton3D = close[0]
		var hp: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone(close[1])).origin + Vector3.DOWN * 0.06
		cam.global_position = hp + Vector3(sin(yaw + float(close[2])), 0.25, cos(yaw + float(close[2]))) * 0.75
		cam.look_at(hp)
	cam.make_current()

## Film time: the scene is run with --fixed-fps 60, so a frame is a sixtieth however long it took.
func _ms() -> int:
	return int(Engine.get_process_frames() * 1000.0 / 60.0)

func begin(face := 0.0) -> void:
	await fresh()
	place(Vector2(1, 1), face)
	if not cam.is_inside_tree():
		game.camera.get_viewport().add_child(cam)
	await _wait(0.5)

func snap() -> Image:
	await RenderingServer.frame_post_draw
	return game.render_viewport.get_texture().get_image()

func film(n: int, every: int) -> void:
	for i in n:
		cells.append(await snap())
		await _frames(every)

func sheet(name: String, cols: int) -> void:
	var w := cells[0].get_width()
	var h := cells[0].get_height()
	var s := Image.create(w * cols, h * int(ceil(cells.size() / float(cols))), false, Image.FORMAT_RGB8)
	for i in cells.size():
		cells[i].convert(Image.FORMAT_RGB8)
		s.blit_rect(cells[i], Rect2i(0, 0, w, h), Vector2i(i % cols * w, i / cols * h))
	s.save_jpg(out + "/" + name + ".jpg", 0.9)
	cells.clear()
	print("SHEET ", name)

func t_stills() -> void:
	await begin()
	await _wait(1.0)
	for v in [["front", 0.0, 4.6, 0.2, 0.0], ["back", PI, 4.6, 0.2, 0.0], ["side", 1.57, 4.6, 0.2, 0.0], ["threeq", 0.7, 4.6, 0.35, 0.0], ["face", 0.35, 1.05, 0.02, 0.76], ["armour", -0.6, 1.9, 0.15, 0.42], ["sword", -1.2, 1.1, 0.15, 0.0], ["boots", 0.6, 2.1, 0.3, -0.62]]:
		ang = v[1]
		dist = v[2]
		high = v[3]
		aim = v[4]
		on_hand = v[0] == "sword"
		await _frames(6)
		(await snap()).save_png(out + "/" + String(v[0]) + ".png")
		print("SHEET ", v[0])

## The four stages of the fragment, body and face.
func t_rot() -> void:
	await begin()
	for c in [0.0, 27.0, 55.0, 95.0]:
		GameState.corruption = c
		game.kael_model.rot = c / 100.0
		await _wait(0.4)
		for v in [[0.9, 1.7, 0.1, 0.25], [0.45, 0.85, 0.02, 0.74]]:
			ang = v[0]
			dist = v[1]
			high = v[2]
			aim = v[3]
			await _frames(5)
			cells.append(await snap())
	GameState.corruption = 0.0
	sheet("rot", 4)

## Putting Varynth away and drawing it, then how it hangs.
func t_sheath() -> void:
	ang = 0.35
	dist = 3.2
	await begin()
	await _wait(0.6)
	game.kael_model.ease_t = 99.0
	await film(12, 5)
	game.kael_model.ready_w = 0.3
	game.kael_model.ease_t = 0.0
	await film(8, 5)
	game.kael_model.ease_t = 99.0
	await _wait(1.3)
	for a in [0.0, 0.9, 1.57, PI]:
		ang = a
		game.kael_model.ease_t = 99.0
		await _frames(4)
		cells.append(await snap())
	key(KEY_W, true)
	ang = 1.3
	await _wait(0.5)
	await film(4, 8)
	key(KEY_W, false)
	sheet("sheath", 7)

func t_move() -> void:
	ang = -1.25
	for m in [[KEY_W], [KEY_W, KEY_SHIFT]]:
		await begin()
		for k in m:
			key(k, true)
		await _wait(0.6)
		await film(8, 5)
		release_all()
		for k in m:
			key(k, false)
		if m.size() == 1:
			await film(8, 3)      # the stop
	# round a foe he is locked on: side, side, back
	ang = -0.5
	for k in [KEY_A, KEY_D, KEY_S]:
		await begin()
		await dummy("hollowed_knight", 5.0)
		await click(MOUSE_BUTTON_MIDDLE)
		key(k, true)
		await _wait(0.6)
		await film(8, 5)
		key(k, false)
	await begin()
	key(KEY_SPACE, true)
	await film(8, 6)
	key(KEY_SPACE, false)
	sheet("move", 8)

func t_light() -> void:
	ang = -0.7
	await begin()
	await dummy("hollowed_knight", 2.4)
	for i in 4:
		mouse(MOUSE_BUTTON_LEFT, true)
		await film(2, 3)
		mouse(MOUSE_BUTTON_LEFT, false)
		await film(6, 3)
	await film(8, 5)
	sheet("light", 8)

func t_heavy() -> void:
	ang = -0.7
	for i in 2:
		await begin()
		await dummy("hollowed_knight", 2.4)
		for j in (2 if i == 0 else 1):
			mouse(MOUSE_BUTTON_RIGHT, true)
			await film(1, 3) if i == 0 else await film(6, 9)
			mouse(MOUSE_BUTTON_RIGHT, false)
			await film(11 if i == 0 else 10, 3)
	sheet("heavy", 8)

func t_defence() -> void:
	ang = -0.6
	await begin()
	await dummy("hollowed_knight", 4.0)
	key(KEY_Q, true)
	await film(4, 5)
	key(KEY_W, true)
	await film(4, 6)
	key(KEY_W, false)
	key(KEY_Q, false)
	for k in [KEY_W, KEY_S, KEY_A, KEY_D]:
		await begin()
		key(k, true)
		await _frames(2)
		key(KEY_C, true)
		await film(8, 4)
		key(KEY_C, false)
		key(k, false)
	sheet("defence", 8)

func t_hurt() -> void:
	ang = -0.8
	await begin()
	game.combat._react(Vector3(0, 0, 1), false)
	await film(8, 3)
	await begin()
	game.combat.down_cd = 9.0
	game.combat._react(Vector3(0, 0, 1), true)
	await film(8, 5)
	await begin()
	game.combat.down_cd = 0.0
	game.combat._react(Vector3(0, 0, 1), true)
	await film(16, 5)
	await begin()
	game._begin_death()
	await film(8, 9)
	await begin()      # two dodges in a row
	key(KEY_W, true)
	for i in 2:
		await tap(KEY_C)
		await film(4 if i == 0 else 12, 3)
	key(KEY_W, false)
	sheet("hurt", 8)

## The cape in numbers: at rest it hangs, and it never climbs over the shoulders.
func t_cape() -> void:
	await begin()
	var m = game.kael_model
	print("LEN ", m.cape_len, " anchors ", m.pts[0][0] - kpos(), m.pts[1][0] - kpos(), m.pts[2][0] - kpos())
	for stage in ["rest", "run", "stop"]:
		key(KEY_W, stage == "run")
		var top := -9.0
		for i in 90:
			await get_tree().physics_frame
			for c in 3:
				for k in range(2, 6):
					top = maxf(top, m.pts[c][k].y - m.pts[c][0].y)
			if i % 30 == 29:
				var s := ""
				for k in 6:
					var d: Vector3 = game.kael_body.global_basis.inverse() * (m.pts[1][k] - m.pts[1][0])
					s += "(%.2f %.2f %.2f) " % [d.x, d.y, d.z]
				print("CAPE ", stage, " ", s)
		print("SHEET ", stage, " highest point over the shoulder %.2f" % top)

## How far a planted foot slides over the ground, at the walking, running and sprinting speeds.
func t_slip() -> void:
	await begin()
	var m = game.kael_model
	for sp in [1.4, 3.0, 6.0, 8.7]:
		var low := 9.0
		var log: Array = []
		var prev := [Vector3.ZERO, Vector3.ZERO]
		game.set_physics_process(false)
		for i in 150:
			game.player.velocity = Vector3(0, 0, -sp)
			game.player.global_rotation.y = 0.0
			m.pose(1.0 / 60.0)
			for s in 2:
				var b: Vector3 = m.sk.global_transform * m.sk.get_bone_global_pose(m.bone["ball_l" if s == 0 else "ball_r"]).origin
				if i > 60:
					low = minf(low, b.y)
					log.append([b.y, (b.z - prev[s].z) * 60.0])
				prev[s] = b
		game.set_physics_process(true)
		var v := 0.0
		var n := 0
		for e in log:
			if e[0] < low + 0.03 and e[1] > 0.0:
				v += e[1]
				n += 1
		print("SLIP body %.1f m/s, planted foot carried back at %.2f m/s, on the ground %.0f%%" % [sp, v / maxf(n, 1), 100.0 * n / log.size()])

func t_roll() -> void:
	ang = -1.0
	await begin()
	key(KEY_W, true)
	for i in 2:
		await tap(KEY_C)
		await film(4 if i == 0 else 12, 3)
	key(KEY_W, false)
	await begin()      # a step back and a step aside, eyes on the foe
	await dummy("hollowed_knight", 5.0)
	await click(MOUSE_BUTTON_MIDDLE)
	for k in [KEY_S, KEY_A]:
		key(k, true)
		await _frames(2)
		await tap(KEY_C)
		await film(8, 3)
		key(k, false)
		await _wait(0.8)
	sheet("roll", 8)

## Everyday things: a ladder, a ledge, a chest, picking up, kneeling, drinking, the blade put away.
func t_world() -> void:
	ang = 2.2
	dist = 5.0
	await begin()
	var p := kpos()
	game.play_motion([p + Vector3(0, 4.0, -0.1), p + Vector3(0, 4.0, -1.0)], 3.0, Callable(), [], Vector3.FORWARD)
	await film(8, 12)
	await _wait(1.6)
	await begin()
	p = kpos()
	game.play_motion([p + Vector3(0, 1.2, -0.3), p + Vector3(0, 1.0, -1.2)], 0.9, Callable(), [], Vector3.FORWARD)
	await film(8, 7)
	ang = 0.7
	for n in ["Interact", "Chest_Open", "PickUp_Table", "Fixing_Kneeling", "Consume"]:
		await begin()
		game.kael_model.play_gesture(n)
		var s: int = int(float(game.kael_model.clips[n][3]) * 60.0 / 8.0) if n != "Fixing_Kneeling" else 12
		await film(8, s)
	await begin()
	game.combat_locked = true
	await film(4, 6)
	ang = 2.6
	await film(4, 6)
	game.combat_locked = false
	sheet("world", 8)

func t_stow() -> void:
	await begin()
	game.player.rotation.y += PI
	await _wait(0.6)
	dist = 3.4
	aim = 0.2
	for i in 8:
		ang = 2.2 + i * 0.25
		for j in 25:
			game.kael_model.travel(Vector3.ZERO, Vector3.UP * 4.0, 0.5, 4.0, false)
			await _frames(1)
		cells.append(await snap())
	for i in 8:
		ang = 2.4 + i * 0.2
		await _frames(12)
		cells.append(await snap())
	sheet("stow", 4)

## What one pose of the body costs the processor.
func t_cost() -> void:
	await begin()
	var m = game.kael_model
	for v in [0.0, 6.0]:
		game.set_physics_process(false)
		var t := Time.get_ticks_usec()
		for i in 600:
			game.player.velocity = Vector3(0, 0, -v)
			m.pose(1.0 / 60.0)
		print("SLIP cost at %.0f m/s: %.3f ms a tick" % [v, (Time.get_ticks_usec() - t) / 600000.0])
		game.set_physics_process(true)

func t_back() -> void:
	await begin()
	await dummy("hollowed_knight", 5.0)
	await click(MOUSE_BUTTON_MIDDLE)
	await _wait(1.0)
	var m = game.kael_model
	key(KEY_S, true)
	var top := -9.0
	for i in 72:
		await get_tree().physics_frame
		for c in 3:
			for k in range(2, 6):
				top = maxf(top, m.pts[c][k].y - m.pts[c][0].y)
		if i % 8 == 0:
			var s := ""
			var o: Vector3 = m.sk.global_position
			for k in 6:
				var d: Vector3 = m.sk.global_basis.inverse() * (m.pts[1][k] - o)
				s += "(%.2f %.2f %.2f) " % [d.x, d.y, d.z]
			var v: Vector3 = m.sk.global_basis.inverse() * game.player.velocity
			print("CAPE v(%.1f %.1f) key %s back %s " % [v.x, v.z, m.key, m.backing], s)
	key(KEY_S, false)
	print("SHEET back: highest point over the shoulder %.2f" % top)

## His feet when he circles and gives ground, what blows from four sides do, the guard struck, and the two deaths.
func t_steps() -> void:
	dist = 4.0
	await begin()
	var f = await dummy("hollowed_knight", 5.0, 9000.0)
	game.combat.lock_target = f
	ang = 0.5
	for k in [KEY_A, KEY_D]:
		key(k, true)
		await _wait(0.5)
		await film(6, 5)
		key(k, false)
		await _wait(0.3)
	mouse(MOUSE_BUTTON_RIGHT, false)
	game.combat.lock_target = null
	sheet("circling", 6)
	for d in [[Vector3.FORWARD, "front"], [Vector3.BACK, "back"], [Vector3.LEFT, "left"], [Vector3.RIGHT, "right"]]:
		await begin()
		for heavy in [false, true]:
			game.player_health = 100.0
			game.player_iframes = 0.0
			game.combat.down_cd = 9.0
			game.combat._react(-(game.player.global_basis * (d[0] as Vector3)), heavy)
			await film(6, 4)
			await _wait(0.5)
	sheet("struck", 6)
	await t_ends()

## The guard struck twice, and the two deaths.
func t_ends() -> void:
	await begin()
	key(KEY_Q, true)
	await _wait(0.4)
	for heavy in [false, true]:
		game.kael_model.guard_hit(0.6, heavy)
		await film(6, 3)
		await _wait(0.4)
	key(KEY_Q, false)
	sheet("guard", 6)
	for n in ["KxDie", "KxDieBack"]:
		await begin()
		game.kael_model.dies = n
		game.kael_model.act(n, false, 1.6 if n == "KxDie" else 1.35, 0.0, "react")
		await film(8, 17)
		game.kael_model.act("")
	sheet("dying", 8)

## Both hands close to: at rest, running, on guard, in the ready stance, talking.
func t_hands() -> void:
	await begin()
	high = 0.25
	var sk: Skeleton3D = game.kael_model.sk
	for state in ["ease", "ready", "guard", "run", "talk"]:
		if state == "ready":
			game.kael_model.ready_w = 1.0
			game.kael_model.ease_t = 0.0
		game.combat.guard = state == "guard"
		if state == "run":
			key(KEY_W, true)
		if state == "talk":
			game.kael_model.act("Idle_Talking_Loop", true, 1.0, 0.3)
		await _wait(0.6)
		for h in ["hand_l", "hand_r"]:
			for a in [0.4, 1.7, -1.2]:
				close = [sk, h, a]
				await _frames(2)
				cells.append(await snap())
		close = []
		key(KEY_W, false)
	game.combat.guard = false
	game.kael_model.act("")
	sheet("hands", 6)
var close: Array = []
