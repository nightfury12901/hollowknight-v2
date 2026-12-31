extends "res://tools/combat/combat_suite.gd"
## Plays the whole game the way a person does, from the first step to the last: real key and mouse
## events, the camera turned at a hand's speed, its own way found over the ground that is there. It
## takes real damage, drinks draughts, dies and walks back. It never sets a flag, gives an item or
## moves Kael. If it cannot get somewhere it says "FP HELP", puts him there, and that is a bug to fix.
##   Godot --path . res://tools/world/full_play.tscn -- --chapter=s1 [--no-help]
##   recording: add  --write-movie out.avi --fixed-fps 30
## Each chapter starts from the save the one before it left (slot fp_<chapter>).
const CELL := 0.5
var CHAPTERS := {}
const EXIT_CLIMB := Vector3(-446.0, -24.0, -17.5)
const MPATH := [Vector3(-423.19, -24.0, -46.33), Vector3(-424.38, -24.0, -47.24), Vector3(-428.36, -21.6, -50.28), Vector3(-431.93, -19.2, -53.01), Vector3(-435.11, -16.6, -55.43), Vector3(-436.11, -16.6, -56.19)]

var clock := 0.0
var chapter := "s1"
var helps := 0
var issues := 0
var m
var react := 0.28
var choice := "offer"
var stats := {"tells": 0, "escaped": 0, "hit_by": {}, "dodges": 0, "swings": 0, "dmg_dealt": 0.0, "dmg_taken": 0.0, "deaths": 0, "stagger_windows": 0, "stagger_hits": 0, "hazard_hits": 0, "draughts": 0}
var seen_tell := ""
var tell_seen_at := 0.0
var wp := 0
var phase_t := {}
var blind := false          # quick test runs without a window skip the pauses for looking and reading
var want_pitch := 14.0
var dead_said := false
var _fighting := false
var fight_limit := 50.0 if OS.get_cmdline_user_args().has("--strict") else 300.0
var picked := {}

func _ms() -> int:
	return int(clock * 1000.0)

func say(text: String) -> void:
	print("FP %s %6.1f  %s" % [chapter, clock, text])

func issue(text: String) -> void:
	issues += 1
	if OS.get_cmdline_user_args().has("--strict"):
		print("FP STRICT stop: ", text, " at ", kpos())
		get_tree().quit()
	say("ISSUE " + text + "  at " + str(kpos().snapped(Vector3.ONE * 0.1)))

func _process(_d: float) -> void:
	pass

func _physics_process(d: float) -> void:
	clock += d

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_physics_priority = -100
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--chapter="): chapter = a.substr(10)
		elif a.begins_with("--seed="): seed(int(a.substr(7)))
	blind = DisplayServer.get_name() == "headless"
	var order: Array = CHAPTERS.keys()
	var at := order.find(chapter)
	var from := "fp_" + String(order[at - 1])
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--from="): from = "fp_" + a.substr(7)
	if at > 0:
		GameState.use_save_slot(from)
		GameState.continue_requested = true
	else:
		GameState.use_save_slot("fp_play_" + chapter)
		GameState.reset_progress()
	game = (load(GAME_SCENE) as PackedScene).instantiate()
	add_child(game)
	GameState.use_save_slot("fp_play_" + chapter)
	await _wait(0.8)
	last_hp = game.player_health
	say("BEGIN at %s, level %d, health %.0f, quests %s" % [kpos().snapped(Vector3.ONE * 0.1), game.level, game.player_health, str(GameState.quests.keys())])
	await ui()
	var steps: Array = CHAPTERS[chapter]
	for a in OS.get_cmdline_user_args():      # while building the route only: begin part-way, at a place
		if a.begins_with("--skip="): steps = steps.slice(int(a.substr(7)))
		elif a.begins_with("--at="):
			var v := a.substr(5).split_floats(",")
			game._place_player(Vector3(v[0], v[1] + 1.0, v[2]), 0.0)
			await _wait(0.5)
		elif a.begins_with("--flags="):
			for f in a.substr(8).split(","): GameState.set_flag(f)
	for step in steps:
		await run_step(step)
	release_all()
	await _wait(1.5)
	game.set_checkpoint(kpos(), game.camera_yaw, String(GameState.checkpoint.get("label", "The road")))
	var ok: bool = game.save_now("")
	if ok:
		GameState.save_game("fp_" + chapter)
	say("END at %s level %d saved=%s helps=%d issues=%d deaths=%d damage=%.0f seconds=%.0f" % [kpos().snapped(Vector3.ONE * 0.1), game.level, ok, helps, issues, deaths, took, clock])
	GameState.use_save_slot("main")
	get_tree().quit()

func run_step(s) -> void:
	say("-- " + str(s))
	if s is Vector2:
		await goto(Vector3(s.x, INF, s.y), 1.1)
	elif s is Vector3:
		await goto(s, 1.1)
	elif s is String:
		await use(s)
	elif s is Array:
		match String(s[0]):
			"look": await look_around(float(s[1]) if s.size() > 1 else 1.0)
			"use": await use(s[1], int(s[2]) if s.size() > 2 else 1)
			"talk": await use(s[1], 1, s[2])
			"turn": await turn_to_solve(s[1], s[2], int(s[3]))
			"flag":
				if not GameState.has_flag(s[1]): issue("expected " + s[1])
				else: say("OK " + s[1])
			"wait": await rest(float(s[1]))
			"near": await use_near(s[1], s[2])
			"hunt": await hunt(s[1])
			"try": await look_into(s[1])
			"squad": await squad(s[1])
			"travel": await travel(s[1], s[2])
			"face": await face(s[1])
			"call": await call(s[1])
	await ui()
	await danger()

# ---------------------------------------------------------------- a person's hands and eyes
func look_at_point(target: Vector3, pitch_deg := 14.0) -> void:
	var p := kpos()
	var want := atan2(p.x - target.x, p.z - target.z)
	var d := get_physics_process_delta_time()
	game.camera_yaw = rotate_toward(game.camera_yaw, want, minf(9.0, 2.5 + 7.0 * absf(angle_difference(game.camera_yaw, want))) * d)
	game.camera_pitch = move_toward(game.camera_pitch, deg_to_rad(pitch_deg), 1.0 * d)

func face(target: Vector3) -> void:
	var guard := 0
	while guard < 120:
		guard += 1
		var p := kpos()
		var want := atan2(p.x - target.x, p.z - target.z)
		if absf(angle_difference(game.camera_yaw, want)) < 0.06:
			break
		look_at_point(target)
		await get_tree().physics_frame

func rest(s: float) -> void:
	await _wait(s * (0.15 if blind else 1.0))

func look_around(k := 1.0) -> void:
	if blind:
		return
	release_all()
	var y0: float = game.camera_yaw
	for a: float in [0.9 * k, -0.9 * k, 0.0]:
		while absf(angle_difference(game.camera_yaw, y0 + a)) > 0.03:
			await get_tree().physics_frame
			game.camera_yaw = rotate_toward(game.camera_yaw, y0 + a, 1.1 * get_physics_process_delta_time())
			if threat(): return
		await _wait(0.5)

# ---------------------------------------------------------------- books, talk and cut scenes
func ui(picks: Array = []) -> void:
	var guard := 0
	while guard < 4000:
		guard += 1
		if game.cinematic != null and game.cinematic.active and not game.cinematic.live:
			release_all()
			if blind and guard % 30 == 0: await tap(KEY_F)
			await get_tree().physics_frame
		elif game.dialogue_ui.active:
			release_all()
			var d = game.dialogue_ui
			if d._choices_box.get_child_count() > 0:
				await rest(1.3)
				var ids := []
				for c in d.choices: ids.append(String(c.get("id", "")))
				var i := -1
				for w in picks:
					if ids.has(w) and not picked.has(w): i = ids.find(w); break
				if i < 0:
					for j in ids.size():
						if not picked.has(ids[j]) and not ids[j] in ["leave", "bye", "later", "no"]: i = j; break
				if i < 0: i = ids.size() - 1
				picked[ids[i]] = true
				say("   says '%s'" % ids[i])
				await tap(KEY_1 + i)
				await _wait(0.25)
			else:
				var n: int = d._text.get_total_character_count()
				await rest(clampf(n * 0.028, 0.9, 3.4))
				await tap(KEY_F)
				await _wait(0.1)
		elif game.journal_ui.active:
			release_all()
			await rest(3.2)
			await tap(KEY_F)
			await _wait(0.3)
		elif game.map_ui != null and game.map_ui.active:
			await tap(KEY_ESCAPE)
			await _wait(0.2)
		else:
			break
	picked.clear()
	if guard >= 4000: issue("a window or cut scene never closed")

# ---------------------------------------------------------------- finding the way
func it_all(id: String) -> Array:
	var out := []
	for n in get_tree().get_nodes_in_group("interactables"):
		if (n as Interactable).interact_id == id:
			out.append(n)
	return out

func pick_it(id: String) -> Interactable:
	var best: Interactable = null
	var bd := INF
	for n: Interactable in it_all(id):
		var d := n.global_position.distance_to(kpos()) + (0.0 if n.is_usable() and not n.is_blocked() else 900.0)
		if d < bd: bd = d; best = n
	return best

var _space: PhysicsDirectSpaceState3D
var _q: PhysicsShapeQueryParameters3D
var slip := false      # true: ignore the hulls that only stop the camera
func _probe_setup() -> void:
	_space = game.player.get_world_3d().direct_space_state
	var cap := CapsuleShape3D.new()
	cap.radius = 0.4
	cap.height = 1.35
	_q = PhysicsShapeQueryParameters3D.new()
	_q.shape = cap
	_q.collision_mask = 1 if slip else 1 | 2
	var ex: Array[RID] = [game.player.get_rid()]
	if is_instance_valid(game.enemy) and game.enemy is CollisionObject3D: ex.append(game.enemy.get_rid())
	for f in game.combat_dir.foes:
		if is_instance_valid(f.body): ex.append(f.body.get_rid())
	_q.exclude = ex

var steep := false
func floor_at(p: Vector3, up := 1.0, down := 1.4) -> float:
	var r := PhysicsRayQueryParameters3D.create(p + Vector3(0, up, 0), p - Vector3(0, down, 0), _q.collision_mask, _q.exclude)
	var h := _space.intersect_ray(r)
	steep = not h.is_empty() and (h.normal as Vector3).y < 0.7      # he slides on anything steeper
	if steep:                              # the thin end of a slab is not a slope: look either side
		for o in [Vector3(0.16, 0, 0), Vector3(-0.16, 0, 0), Vector3(0, 0, 0.16), Vector3(0, 0, -0.16)]:
			var h2 := _space.intersect_ray(PhysicsRayQueryParameters3D.create(p + o + Vector3(0, up, 0), p + o - Vector3(0, down, 0), _q.collision_mask, _q.exclude))
			if not h2.is_empty() and (h2.normal as Vector3).y > 0.7: steep = false; break
	return NAN if h.is_empty() else float(h.position.y)

func body_fits(p: Vector3) -> bool:
	_q.transform = Transform3D(Basis(), p + Vector3(0, 1.22, 0))
	return _space.intersect_shape(_q, 1).is_empty()

func _k(p: Vector3) -> Vector3i:
	return Vector3i(roundi(p.x / CELL), roundi(p.y / 1.6), roundi(p.z / CELL))

## Ladders and climbs he can use now, as steps between two floors.
func _links() -> Dictionary:
	var ups := {}
	var out := {}
	var all := []
	for n in get_tree().get_nodes_in_group("interactables"):
		var i := n as Interactable
		if i.verb in ["Climb", "Climb down"] and i.title != "" and i.interact_id.contains(":") and i.interact_id.begins_with("Climb") and i.is_usable() and not i.is_blocked():
			all.append(i)
	for a: Interactable in all:
		var mate: Interactable = null
		for b: Interactable in all:
			if b != a and b.verb != a.verb and b.title == a.title and Vector2(a.global_position.x - b.global_position.x, a.global_position.z - b.global_position.z).length() < 5.0: mate = b
		if mate != null: out[a] = mate
	return out

var bad := {}      # places that turned out not to work, by cell
## A path of floor points from Kael to `goal` (y INF: any height). Entries may be [link] to climb.
func find_path(goal: Vector3, near: float) -> Array:
	_probe_setup()
	var me := kpos()
	var fy := floor_at(me, 0.4, 3.0)
	var start := Vector3(roundi(me.x / CELL) * CELL, fy if not is_nan(fy) else me.y - 0.9, roundi(me.z / CELL) * CELL)
	var links := _links()
	var g := {}
	var pos := {}
	var from := {}
	var via := {}
	var heap := [[0.0, _k(start)]]
	g[_k(start)] = 0.0
	pos[_k(start)] = start
	var closed := {}
	var best_k := _k(start)
	var best_d := INF
	var n := 0
	var fit := {}
	while not heap.is_empty() and n < 90000:
		var top: Array = heap[0]
		var last: Array = heap.pop_back()
		if not heap.is_empty():
			heap[0] = last
			var i := 0
			var sz := heap.size()
			while true:
				var c := i * 2 + 1
				if c >= sz: break
				if c + 1 < sz and heap[c + 1][0] < heap[c][0]: c += 1
				if heap[c][0] >= last[0]: break
				heap[i] = heap[c]
				i = c
			heap[i] = last
		var k: Vector3i = top[1]
		if closed.has(k): continue
		closed[k] = true
		n += 1
		var p: Vector3 = pos[k]
		var dxz := Vector2(p.x - goal.x, p.z - goal.z).length()
		var dy := 0.0 if is_inf(goal.y) else absf(p.y - goal.y)
		var far := dxz + maxf(0.0, dy - 1.6) * 2.5
		if far < best_d:
			best_d = far
			best_k = k
		if dxz <= near and dy < 2.3: break
		var nexts := []
		for dir: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]:
			var q := p + Vector3(dir.x * CELL, 0, dir.y * CELL)
			var y := floor_at(q)
			if is_nan(y) or y - p.y > 0.85 or steep and y > p.y - 0.3: continue
			q.y = y
			var kk := _k(q)
			if closed.has(kk): continue
			if not fit.has(kk): fit[kk] = body_fits(q)
			if not fit[kk]: continue
			var cost := CELL * (1.414 if dir.x != 0 and dir.y != 0 else 1.0)
			var rise := y - p.y
			if rise > 0.42: cost += 2.5
			elif rise < -0.6: cost += 2.0
			if bad.has(kk): cost += float(bad[kk])
			nexts.append([kk, q, cost, null])
		for a: Interactable in links:
			var ap := a.global_position
			if absf(ap.y - p.y) < 2.4 and Vector2(ap.x - p.x, ap.z - p.z).length() < 2.25:
				var to := (links[a] as Interactable).global_position
				var ly := floor_at(to, 1.4, 3.0)
				if not is_nan(ly): to.y = ly
				nexts.append([_k(to), to, 9.0, a])
		var edge := 0.35 if nexts.size() < 8 else 0.0      # keep off walls and brinks
		for e: Array in nexts:
			var ng: float = float(g[k]) + float(e[2]) + edge
			if not g.has(e[0]) or ng < float(g[e[0]]) - 0.001:
				g[e[0]] = ng
				pos[e[0]] = e[1]
				from[e[0]] = k
				if e[3] != null: via[e[0]] = e[3]
				else: via.erase(e[0])
				var q2: Vector3 = e[1]
				var h := Vector2(q2.x - goal.x, q2.z - goal.z).length() + (0.0 if is_inf(goal.y) else absf(q2.y - goal.y) * 0.6)
				var node := [ng + h * 1.15, e[0]]
				heap.append(node)
				var j := heap.size() - 1
				while j > 0 and heap[(j - 1) / 2][0] > node[0]:
					heap[j] = heap[(j - 1) / 2]
					j = (j - 1) / 2
				heap[j] = node
	var out := []
	var c2 := best_k
	while true:
		if via.has(c2): out.push_front([via[c2], pos[c2]])
		else: out.push_front(pos[c2])
		if not from.has(c2): break
		c2 = from[c2]
	path_left = best_d
	return out
var path_left := 0.0

func clear_line(a: Vector3, b: Vector3) -> bool:
	var d := b - a
	var n := int(Vector2(d.x, d.z).length() / 0.3)
	var y := a.y
	for i in range(1, n + 1):
		var p := a + d * (float(i) / n)
		p.y = y
		var f := floor_at(p)
		if is_nan(f) or absf(f - y) > 0.42: return false
		p.y = f
		if not body_fits(p): return false
		y = f
	return absf(y - b.y) < 1.0

func fxz(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

## Walks to a place. Returns false when he had to be helped.
func goto(goal: Vector3, near := 1.1) -> bool:
	bad = {}
	for attempt in range(9):
		await ui()
		await danger()
		while game.motion_lock: await get_tree().physics_frame
		var way := find_path(goal, near)
		if path_left > near + 0.3 and (is_inf(goal.y) or path_left > near + 2.0) and attempt >= 2 and way.size() < 6:
			break
		var res: String = await follow(way)
		if fxz(kpos(), goal) <= near + 0.9 and (is_inf(goal.y) or absf(kpos().y - 0.9 - goal.y) < 2.6):
			release_all()
			return true
		if res == "end" and attempt >= 3: break
		if res == "end" or way.size() < 3:      # a door may still be moving: give it a moment
			release_all()
			await _wait(0.9)
	release_all()
	helps += 1
	var hit := ""
	for i in game.player.get_slide_collision_count():
		var k = game.player.get_slide_collision(i)
		if k.get_normal().y < 0.6: hit = str((k.get_collider() as Node).get_path()).right(80)
	issue("HELP cannot reach %s, stopped %.1f m short %s" % [goal, fxz(kpos(), goal), hit])
	if OS.get_cmdline_user_args().has("--no-help"): return false
	var y := goal.y
	if is_inf(y): y = game.hf.height_at(goal.x, goal.z)
	game._place_player(Vector3(goal.x, y + 1.1, goal.z), game.camera_yaw)
	await _wait(0.5)
	return false

func follow(way: Array) -> String:
	var i := 0
	var best := INF
	var still := 0.0
	var tries := 0
	var t := 0
	var aim := 0
	while i < way.size():
		if way[i] is Array:                      # a ladder
			release_all()
			var a: Interactable = way[i][0]
			await press(a)
			await ride()
			return "replan"
		await get_tree().physics_frame
		if game.ui_open() or threat() or game.player_dead: 
			release_all()
			return "replan"
		if game.motion_lock: continue
		t += 1
		var p := kpos()
		var feet := p - Vector3(0, 0.9, 0)
		# nearest point ahead on the way
		var j := i
		while j < mini(way.size(), i + 14) and not (way[j] is Array):
			if fxz(feet, way[j]) < 0.55 and absf(feet.y - (way[j] as Vector3).y) < 1.6: i = j + 1; aim = i; best = INF; still = 0.0
			j += 1
		if i >= way.size(): break
		if way[i] is Array: continue
		if t % 8 == 1 or aim < i:                # cut corners where the ground is open
			aim = i
			for s in [16, 11, 7, 4, 2]:
				var z := mini(i + s, way.size() - 1)
				var ok := true
				for w in range(i, z + 1):
					if way[w] is Array: ok = false; break
				if ok and clear_line(feet, way[z]): aim = z; break
		var to: Vector3 = way[aim]
		var d := fxz(feet, to)
		if aim > i and d < 0.6: i = aim; continue
		var want := atan2(p.x - to.x, p.z - to.z)
		var off := absf(angle_difference(game.camera_yaw, want))
		look_at_point(to, want_pitch)
		if off > 1.3 and d < 2.5: move_dir(to - p)
		else:
			move_dir(to - p, not game.combat_locked and way.size() - i > 9 and off < 0.5)
		var rise: float = (way[i] as Vector3).y - feet.y
		if rise > 0.45 and fxz(feet, way[i]) < 1.0 and game.player.is_on_floor(): await tap(KEY_SPACE)
		var dd := fxz(feet, way[i])
		if dd < best - 0.08: best = dd; still = 0.0
		else: still += get_physics_process_delta_time()
		if still > 0.8:
			still = 0.0
			best = INF
			tries += 1
			await tap(KEY_SPACE)
			if tries >= 3:
				for ox in range(-1, 2):
					for oz in range(-1, 2):
						for oy in range(-1, 2):
							for at: Vector3 in [way[i], feet + (to - feet).limit_length(0.6)]:
								var c := _k(at) + Vector3i(ox, oy, oz)
								bad[c] = float(bad.get(c, 0.0)) + 14.0
				say("   caught at %s, looks for another way" % p.snapped(Vector3.ONE * 0.1))
				await wriggle()
				return "replan"
	release_all()
	return "end"

## Wedged between things: feels for the most open side and steps out that way.
func wriggle() -> void:
	var open := Vector3.FORWARD
	var far := -1.0
	for k in 16:
		var d := Vector3(cos(TAU * k / 16.0), 0, sin(TAU * k / 16.0))
		var near := 9.0
		for h in [-0.75, -0.4, 0.2]:
			var o := kpos() + Vector3(0, h, 0)
			var r := _space.intersect_ray(PhysicsRayQueryParameters3D.create(o, o + d * 2.0, _q.collision_mask, _q.exclude))
			if not r.is_empty(): near = minf(near, o.distance_to(r.position))
		near += randf() * 0.4
		if near > far: far = near; open = d
	var t := clock
	while clock - t < 0.7:
		move_dir(open)
		await get_tree().physics_frame
	release_all()

func ride(limit := 20.0) -> void:
	var t := clock
	await _wait(0.25)
	while (game.motion_lock or game.fade_rect.color.a > 0.3) and clock - t < limit:
		await get_tree().physics_frame
	await _wait(0.25)

## Up to a thing, facing it, F.
func press(n: Interactable) -> bool:
	for tries in range(5):
		var t := clock
		while game.focused_interactable != n and clock - t < 2.2:
			await get_tree().physics_frame
			if threat() and not _fighting: await danger()
			look_at_point(n.global_position, 16.0)
			var d := fxz(kpos(), n.global_position)
			if d > 0.75: move_dir(n.global_position - kpos())
			else: release_all()
		release_all()
		if game.focused_interactable == n:
			await _wait(0.12)
			await tap(KEY_F)
			await _wait(0.1)
			return true
		if is_instance_valid(n): await goto(n.global_position, minf(1.0, n.radius * 0.6))
	return false

func use(id: String, times := 1, picks: Array = []) -> void:
	var n := pick_it(id)
	if n == null: issue("there is no " + id); return
	if n.is_blocked(): say("   %s is shut: %s" % [id, n.prompt_text()])
	if fxz(kpos(), n.global_position) > n.radius * 0.7 or absf(kpos().y - 0.5 - n.global_position.y) > 2.4:
		await goto(Vector3(n.global_position.x, n.global_position.y, n.global_position.z), clampf(n.radius * 0.62, 0.7, 1.5))
	for i in times:
		var said := [0]
		var cb := func(_x): said[0] += 1
		n.used.connect(cb)
		for tries in 4:
			if not n.is_usable(): break
			await press(n)
			if said[0] > 0: break
			await _wait(0.3)
			await danger()
		if is_instance_valid(n): n.used.disconnect(cb)
		if said[0] == 0:
			if n.is_blocked(): issue("%s would not open: %s" % [id, n.prompt_text()])
			else: issue("F did nothing on %s (sees %s)" % [id, game.focused_interactable.interact_id if game.focused_interactable != null else "nothing"])
			helps += 1
			return
		await ride()
		await ui(picks)
		await rest(0.35)

func use_near(prefix: String, at: Vector3) -> void:
	var best: Interactable = null
	for n in get_tree().get_nodes_in_group("interactables"):
		var i := n as Interactable
		if i.interact_id.begins_with(prefix) and (best == null or i.global_position.distance_to(at) < best.global_position.distance_to(at)): best = i
	if best == null: issue("nothing like " + prefix); return
	await goto(best.global_position, 1.0)
	await press(best)
	await ride()
	await ui()

## Turns a statue, ring or dial until its flag has the value a player would have worked out.
func turn_to_solve(id: String, flag: String, want: int) -> void:
	var guard := 0
	while guard < 9:
		var now_ := int(GameState.get_flag(flag, -99))
		if now_ == want: return
		await use(id)
		guard += 1
	issue("%s never came to %d (%s)" % [id, want, str(GameState.get_flag(flag))])

# ---------------------------------------------------------------- fighting
func threat() -> bool:
	if game.player_dead: return true
	if game.current_encounter != "" and is_instance_valid(game.enemy) and not game.enemy_dead and fxz(kpos(), game.enemy.global_position) < 30.0: return true
	return game.combat_dir.fighting(17.0)

func hunt(enc: String) -> void:
	var def: Dictionary = game.encounters[enc]
	var guard := 0
	while not GameState.has_flag(String(def["flag"])) and guard < 8:
		guard += 1
		var c: Vector3 = def["center"]
		c.y = float(game._enc_ground(def))
		await goto(c, 3.0)
		await _wait(1.0)
		await ui()
		await danger()
	if not GameState.has_flag(String(def["flag"])): issue(enc + " still stands")

func squad(id: String) -> void:
	var c: Vector3 = game.combat_dir.SQUADS[id]["center"]
	for i in 5:
		if GameState.has_flag("squad." + id + ".cleared"): return
		await goto(Vector3(c.x, c.y if game.combat_dir.SQUADS[id].has("own_y") else INF, c.z), 3.0)
		await _wait(1.0)
		await danger()
	issue(id + " still stands")

## Presses F on something he expects to be shut, to hear why.
func look_into(id: String) -> void:
	var n := pick_it(id)
	await goto(n.global_position, 1.2)
	await press(n)
	await _wait(0.4)
	await ui()

## Rests by a waystone, opens the map, picks the other stone and goes.
func travel(from: String, to: String) -> void:
	await use("waystone:" + from)
	await tap(KEY_M)
	await rest(1.5)
	var mu = game.map_ui
	for page in 4:
		for i in 24:
			if mu._hover >= 0 and mu._hover < mu._hits.size() and String(mu._hits[mu._hover][1]["label"]) == to: break
			await tap(KEY_D)
			await _wait(0.12)
		if mu._hover >= 0 and mu._hover < mu._hits.size() and String(mu._hits[mu._hover][1]["label"]) == to: break
		await tap(KEY_E)
		await _wait(0.4)
	await rest(1.2)
	await tap(KEY_F)
	await _wait(2.5)
	if mu.active:
		issue("could not travel to %s: %s" % [to, mu._msg])
		await tap(KEY_ESCAPE)

func danger() -> void:
	if _fighting or not threat(): return
	_fighting = true
	var t := clock
	var said := {}
	var began := deaths
	release_all()
	last_hp = game.player_health
	say("FIGHT %s  health %.0f" % [game.current_encounter if game.current_encounter != "" else "squad", game.player_health])
	var last_id := ""
	var q_until := 0.0
	var told := clock
	var lim := 240.0 if game.current_encounter == "monarch" else fight_limit
	while clock - t < lim:
		await get_tree().physics_frame
		if clock - told > 15.0:
			told = clock
			var what := []
			for f in game.combat_dir.foes:
				if is_instance_valid(f.body): what.append("%s/%s hp%.0f d%.1f y%+.1f" % [f.type_id, f.state, f.hp, fxz(kpos(), f.body.global_position), f.body.global_position.y - kpos().y])
			if game.current_encounter != "": what.append("%s hp%.0f d%.1f" % [game.current_encounter, game.enemy_health, fxz(kpos(), game.enemy.global_position) if is_instance_valid(game.enemy) else -1.0])
			say("   %s Kael %.0f at %s %s" % [game.combat.atk, game.player_health, kpos().snapped(Vector3.ONE * 0.1), what])
			var col := []
			for i in game.player.get_slide_collision_count(): col.append("%s n%s" % [game.player.get_slide_collision(i).get_collider().name, game.player.get_slide_collision(i).get_normal().snapped(Vector3.ONE * 0.1)])
			say("   vel %s floor %s lock %s yaw %.1f touching %s" % [game.player.velocity.snapped(Vector3.ONE * 0.1), game.player.is_on_floor(), game.motion_lock, game.player.rotation.y, col])
			if not _rw_open: say("   round a wall: way %d at %d, left %.1f, now %s to %s, keys %s" % [_rw_way.size(), _rw_i, path_left, str(_rw_way[_rw_i]) if _rw_i < _rw_way.size() else "-", str(_rw_way.back()) if _rw_way.size() > 0 else "-", held])
		if game.ui_open():
			release_all()
			key(KEY_Q, false)
			await ui(["offer"])
			continue
		if game.player_dead:
			if not dead_said:
				dead_said = true
				deaths += 1
				took += last_hp
				say("KAEL DIES fighting %s (%s)" % [game.current_encounter if game.current_encounter != "" else "a squad", game.enemy_health if game.current_encounter != "" else ""])
			release_all()
			key(KEY_Q, false)
			last_hp = 0.0
			continue
		if dead_said:
			dead_said = false
			wp = 0
			last_hp = game.player_health
			await _wait(1.0)
			break
		if game.player_health < last_hp - 0.01: took += last_hp - game.player_health
		last_hp = game.player_health
		if not threat():
			break
		if game.player_health < game.player_max_health * 0.42 and GameState.has_item("consumable.ember_draught") and incoming().is_empty():
			say("   drinks a draught at %.0f" % game.player_health)
			await tap(KEY_H)
			await _wait(0.5)
			continue
		if game.combat.clash.on:      # held, or blade to blade: press again and again
			release_all()
			swing_cd = maxf(0.0, swing_cd - get_physics_process_delta_time())
			await _press_on()
			continue
		if game.motion_lock and game.current_encounter != "monarch": continue
		# whole squads and bosses each have their own tells
		if game.combat_dir.fighting(17.0) and (game.current_encounter == "" or fxz(kpos(), nearest_foe()) < 5.0):
			var alive: Array = game.combat_dir.foes.filter(func(x): return x.alive() and not x.state in ["dormant", "hidden"])
			alive.sort_custom(func(a, b): return flat_dist(a) < flat_dist(b))
			if alive.is_empty(): continue
			if game.combat.lock_target == null and not said.has("lock"): said["lock"] = true; await click(MOUSE_BUTTON_MIDDLE)
			if await round_walls(alive[0].body.global_position): continue
			await fight_frame(alive[0], alive, "parry", get_physics_process_delta_time())
			continue
		if game.current_encounter == "monarch":
			if game.monarch != m: m = game.monarch; wp = 0
			swing_cd = maxf(0.0, swing_cd - get_physics_process_delta_time())
			if m == null: continue
			if _mq > 0.0 and now() > _mq: key(KEY_Q, false); _mq = 0.0
			if m.get("takes") != null and (game.combat.paired.on or m.state in ["paired", "yield"]): release_all(); continue
			if m.get("takes") != null and m.asks_key(): release_all(); await _wait(0.3); say("takes hold [F] (%s)" % m.state); await tap(KEY_F); await _wait(0.4); continue
			if game.combat.can_execute() != null: await tap(KEY_F); await _wait(0.4); continue
			if await _over_tide(): continue
			if m.phase == 2 and m.state == "rooted": await _nodes()
			elif m.phase == 4: await _final()
			elif m.phase == 2 and m.state in ["clinging", "climbing"]: await _phase2()
			else: await _ground()
			continue
		if q_until > 0.0 and clock > q_until: key(KEY_Q, false); q_until = 0.0
		if game.current_encounter == "" or not is_instance_valid(game.enemy): continue
		var e: Vector3 = game.enemy.global_position
		look_at_point(e)
		var th := incoming()
		var d := fxz(kpos(), e)
		if not th.is_empty() and String(th["id"]) != last_id and float(th["lead"]) < (0.13 if not th["red"] else 0.17):
			last_id = String(th["id"])
			if randf() < 0.1: continue           # nobody answers every blow
			if th["red"]:
				release_all()
				key(KEY_D if randf() < 0.5 else KEY_A, true)
				await tap(KEY_C)
				await _frames(4)
				release_all()
			else:
				key(KEY_Q, true)
				q_until = clock + 0.32
			continue
		if th.is_empty(): last_id = ""
		if q_until > 0.0: continue
		if game.combat.can_execute() != null or (game.sentinel_boss != null and game.sentinel_boss.finisher_ok):
			release_all()
			if d > 2.4: move_dir(e - kpos()); continue
			await tap(KEY_F)
			await _wait(0.4)
			continue
		if float(game.combat.severance) >= 100.0 and d < 4.0 and not said.has("v"): said["v"] = true; await tap(KEY_V)
		var hold := not th.is_empty() and float(th["lead"]) < 0.55
		if await round_walls(e): continue
		if d > 2.7: move_dir(e - kpos(), d > 8.0)
		else:
			release_all()
			if not hold and (game.combat.atk == "" or game.combat.buffered == ""):
				if randf() < 0.16 and game.combat.atk == "": await rmb()
				else: await click()
				await _frames(4)
	release_all()
	key(KEY_Q, false)
	if clock - t >= lim: issue("a fight that would not end: " + str(game.current_encounter))
	say("FIGHT OVER in %.0f s, health %.0f, deaths %d" % [clock - t, game.player_health, deaths - began])
	_fighting = false
	await rest(0.6)

var _rw_t := -9.0
var _rw_way: Array = []
var _rw_i := 0
var _rw_open := true
var _rw_p := Vector3.INF
var _rw_still := 0.0
var _rw_hops := 0
## A wall or a drop between him and the foe: go round it instead of pushing against it.
func round_walls(e: Vector3) -> bool:
	var feet := kpos() - Vector3(0, 0.9, 0)
	if clock - _rw_t > 0.7:
		_rw_t = clock
		_probe_setup()
		var to := e
		to.y = feet.y
		_rw_open = fxz(feet, e) < 2.6 and _space.intersect_ray(PhysicsRayQueryParameters3D.create(kpos() + Vector3(0, 0.4, 0), Vector3(e.x, kpos().y + 0.4, e.z), 1, _q.exclude)).is_empty() or fxz(feet, e) >= 2.6 and clear_line(feet, feet + (to - feet) * maxf(0.0, 1.0 - 1.3 / maxf(fxz(feet, e), 1.4)))
		if not _rw_open:
			_rw_way = find_path(Vector3(e.x, e.y - 1.0, e.z), 2.0)
			_rw_i = 0
	if _rw_open or _rw_way.size() < 2: return false
	while _rw_i < _rw_way.size() - 1 and not (_rw_way[_rw_i] is Array) and fxz(feet, _rw_way[_rw_i]) < 0.7: _rw_i += 1
	if _rw_way[_rw_i] is Array:
		release_all()
		await press(_rw_way[_rw_i][0])
		await ride()
		_rw_t = -9.0
		return true
	var aim: Vector3 = _rw_way[mini(_rw_i + 1, _rw_way.size() - 1)] if not (_rw_way[mini(_rw_i + 1, _rw_way.size() - 1)] is Array) else _rw_way[_rw_i]
	look_at_point(aim)
	move_dir(aim - kpos(), true)
	if fxz(kpos(), _rw_p) > 0.5:
		_rw_p = kpos()
		_rw_still = clock
		_rw_hops = 0
	if (_rw_way[_rw_i] as Vector3).y - feet.y > 0.45: await tap(KEY_SPACE)
	elif clock - _rw_still > 0.5:              # caught on something low: hop, then try beside it
		_rw_still = clock
		_rw_hops += 1
		await tap(KEY_SPACE)
		if _rw_hops > 2:
			for ox in range(-1, 2):
				for oz in range(-1, 2):
					for oy in range(-1, 2): bad[_k(_rw_way[_rw_i]) + Vector3i(ox, oy, oz)] = 14.0
			_rw_t = -9.0
	return true

func nearest_foe() -> Vector3:
	var best := Vector3.INF
	for f in game.combat_dir.foes:
		if f.alive() and fxz(kpos(), f.body.global_position) < fxz(kpos(), best): best = f.body.global_position
	return best

## The blow on its way, as he sees it: seconds left and whether it glints red.
func incoming() -> Dictionary:
	if game.current_encounter == "": return {}
	if game.boss_ctl != null: return boss_threat()
	var s = game.sentinel_boss
	if s != null:
		if s.state == s.RUSH and s.step == 1: return {"id": "srush%d" % int(clock - s.t), "red": true, "lead": maxf(0.0, (fxz(kpos(), game.enemy.global_position) - 2.6) / 13.0)}
		if s.state == s.SPIN and s.step == 1: return {"id": "sspin%d" % int((clock - s.t) * 2.0 + s.t * 2.4), "red": false, "lead": 0.42 - fposmod(s.t, 0.42)}
		if s.state == s.WINDUP: return {"id": "s%s%d" % [s.attack, int((clock - s.t) * 5.0)], "red": s.attack in ["stomp", "leap", "grab", "lash", "reel"], "lead": s._wind(s.attack) - s.t + (0.46 if s.attack == "leap" else 0.0)}
		return {}
	var v = game.vfoe
	if v != null:
		if v.state == "tell": return {"id": "v%d" % int(clock - v.t), "red": true, "lead": (1.0 if v.kind == "briar_stag" else 0.9) - v.t}
		if v.state == "charge": return {"id": "vc", "red": true, "lead": maxf(0.0, (fxz(kpos(), game.enemy.global_position) - 2.4) / 14.0)}
		if v.state in ["stuck", "burst", "idle", "skid", "hidden", "up"]: return {}
	if game.enemy_state == game.ENEMY_WINDUP: return {"id": "e%d" % int((clock - game.enemy_state_t) * 3.0), "red": false, "lead": game.ENEMY_WINDUP_TIME - game.enemy_state_t}
	return {}

func goto_point(p: Vector3, sprint: bool = false) -> void:
	look_at_point(p, 18.0)
	move_dir(p - game.player.global_position, sprint)

# ---------------------------------------------------------------- the Rootbound Monarch (from monarch_playtest.gd)
func _threatened() -> bool:
	if m == null:
		return false
	if String(m.state).ends_with("_tell"):
		return true
	for h in m.hazards:
		if is_instance_valid(h.get("tele")) and _flat(game.player.global_position - (h["pos"] as Vector3)) < 2.6:
			return true
	return false

func _flat(v: Vector3) -> float:
	return Vector2(v.x, v.z).length()

func _ground() -> void:
	var e: Vector3 = game.enemy.global_position
	var p: Vector3 = game.player.global_position
	var to_boss := Vector3(e.x - p.x, 0.0, e.z - p.z)
	var d := to_boss.length()
	look_at_point(e)
	var st: String = m.state
	# In the fight as it is now (monarch_fight.gd): gold is turned aside, red is stepped out of.
	if m.get("takes") != null:
		if game.combat.can_execute() != null:
			if d > 4.4:
				move_dir(to_boss, true)
				return
			release_all()
			say("finishing blow [F]")
			await _wait(0.3)
			await tap(KEY_F)
			await _wait(0.2)
			return
		if st.ends_with("_tell") and m.atk != "" and st != "crownfall_tell":
			var left: float = m.atk_on_time - m.t
			var id := "%s%d" % [st, m.bout_no]
			if left < 0.15 and seen_tell != id:
				seen_tell = id
				stats["tells"] += 1
				if randf() < 0.1:
					return
				if m.atk in m.RED:
					release_all()
					key(KEY_D if randf() < 0.5 else KEY_A, true)
					await tap(KEY_C)
					stats["dodges"] += 1
					await get_tree().physics_frame
					release_all()
				else:
					key(KEY_Q, true)
					_mq = now() + 0.3
				return
			if d > 4.4:
				move_dir(to_boss)
			elif left > 0.5:
				release_all()
				await _swing()
			else:
				release_all()
			return
		if not st.ends_with("_tell"):
			seen_tell = ""
	# 1. A telegraph is up: after the reaction delay, get out of the box it marks.
	if st.ends_with("_tell") and m.atk != "" and not (m.ATTACKS[m.atk]["box"] as Array).is_empty():
		if seen_tell != st:
			seen_tell = st
			tell_seen_at = now()
			stats["tells"] += 1
		if now() - tell_seen_at < react:
			return
		# The red area on the floor: is Kael in it (with a little margin)? Then find the nearest
		# way out by probing directions, as a player reads the shape and steps clear.
		var margin := 0.8
		if m.danger_at(p, margin):
			var esc := Vector3.ZERO
			var best := 99.0
			for i in range(16):
				var dv := Vector3(cos(TAU * i / 16.0), 0.0, sin(TAU * i / 16.0))
				for step in range(1, 16):
					if not m.danger_at(p + dv * (step * 0.5), margin):
						if step * 0.5 < best:
							best = step * 0.5
							esc = dv
						break
			move_dir(esc, true)
			var tell: float = float(m.ATTACKS[m.atk]["tell"]) / (1.35 if m.phase == 3 else 1.0)
			var left: float = tell - float(m.t)
			if left < 0.32 and game.dodge_cooldown <= 0.0:
				await tap(KEY_C)
				stats["dodges"] += 1
		else:
			release_all()
		return
	if seen_tell != "" and not st.ends_with("_tell"):
		var hit_by_it: bool = m.hit_done
		if not hit_by_it:
			stats["escaped"] += 1
		say("%s: %s" % [seen_tell.trim_suffix("_tell"), "hit Kael" if hit_by_it else "avoided"])
		seen_tell = ""
	if st == "crownfall_tell" and d < 5.4 or st == "descent" and m.step == 2 and _flat(p - m.drop_at) < 5.4:
		var from: Vector3 = e if st != "descent" else m.drop_at
		var out := (p - from) * Vector3(1, 0, 1)
		if out.length() < 0.2:
			out = Vector3(1, 0, 0)
		var a0 := atan2(out.x, out.z)
		for h in m.hazards:      # out between the lines, not along one
			var hr := ((h["pos"] as Vector3) - from) * Vector3(1, 0, 1)
			if st != "descent" and absf(angle_difference(a0, atan2(hr.x, hr.z))) < 0.4:
				a0 += 0.45
				break
		move_dir(Vector3(sin(a0), 0, cos(a0)), true)
		return
	# The pounce: he sees it gather itself, runs out from under it and rolls as it comes down.
	if st == "pounce" and m.step <= 1 and (m.step == 1 or m.t > react):
		var pn: Vector3 = (to_boss / maxf(d, 0.1)).cross(Vector3.UP)
		move_dir(pn - to_boss / maxf(d, 0.1) * 0.35, true)
		if m.step == 1 and m.t > m.POUNCE.y * 0.62 and game.dodge_cooldown <= 0.0:
			await tap(KEY_C)
			stats["dodges"] += 1
		return
	# Roots running after him: across their line, not away along it.
	for h in m.hunts:
		var hv: Vector3 = (p - (h["p"] as Vector3)) * Vector3(1, 0, 1)
		var hd: Vector3 = h["d"]
		if hv.length() < 4.5 and hv.dot(hd) > -0.8:
			var hs: Vector3 = hd.cross(Vector3.UP)
			move_dir(hs * (1.0 if hv.dot(hs) >= 0.0 else -1.0), true)
			if hv.length() < 2.2 and game.dodge_cooldown <= 0.0:
				await tap(KEY_C)
				stats["dodges"] += 1
			return
	# 2. Hazard squares under Kael (eruptions, closing roots): step clear of them.
	var push := Vector3.ZERO
	for h in m.hazards:
		if h.get("fx") != null or not is_instance_valid(h.get("tele")):
			continue
		var hp: Vector3 = h["pos"]
		var away := Vector3(p.x - hp.x, 0.0, p.z - hp.z)
		if away.length() < 2.4:
			push += away.normalized() * (2.4 - away.length() + 0.3) if away.length() > 0.05 else Vector3(1, 0, 0)
	if push.length() > 0.05:
		move_dir(push, true)
		return
	if st == "charge" or st == "boulder" and m.step == 2 or not m.rocks.is_empty():
		var side: Vector3 = m.dir.cross(Vector3.UP)
		var off := (p - e).dot(side)
		if absf(off) < 3.4 and (st != "charge" or m.t > react + 0.25 or m.step == 1):
			move_dir(side * (1.0 if off >= 0.0 else -1.0), true)
			if (st == "charge" and m.step == 1 and d < 6.0 or st != "charge") and game.dodge_cooldown <= 0.0:
				await tap(KEY_C)
				stats["dodges"] += 1
			return
	if m.get("takes") == null and game.combat.duel.executable() and d < 3.4:
		say("finishing blow [F]")
		await tap(KEY_F)
		return
	# 3. Stagger: the core is exposed. Close in and strike.
	if st == "stagger":
		if not bool(get_meta("in_stagger", false)):
			set_meta("in_stagger", true)
			stats["stagger_windows"] += 1
			say("stagger window opens")
		if d > 2.2:
			move_dir(to_boss, true)
		else:
			release_all()
			await _swing()
		return
	set_meta("in_stagger", false)
	# 4. Otherwise press it while it recovers or walks, keep out of reach while it is roaring.
	if st in ["phase_shift", "intro", "falling"]:
		if d < 6.0:
			move_dir(-to_boss)
		else:
			release_all()
		return
	if d > 2.3:
		move_dir(to_boss)
	else:
		release_all()
		await _swing()

var jump_cd := 0.0

func _press_on() -> void:
	if swing_cd > 0.0:
		return
	swing_cd = 0.13
	await click()

## A tide of roots is almost at his feet: jump it.
func _over_tide() -> bool:
	jump_cd = maxf(0.0, jump_cd - get_physics_process_delta_time())
	if m.grove == null or jump_cd > 0.0:
		return false
	var p: Vector3 = game.player.global_position
	for w in m.grove.tides:
		var d := _flat(p - (w["c"] as Vector3)) - float(w["r"])
		if not w["hit"] and d > 0.0 and d < 2.3 + react * 2.0 and p.y < -22.6:
			jump_cd = 0.8
			stats["jumps"] = int(stats.get("jumps", 0)) + 1
			await tap(KEY_SPACE)
			return true
	return false

func _dodge_marks() -> bool:
	var p: Vector3 = game.player.global_position
	var push := Vector3.ZERO
	for h in m.hazards:
		if h.get("fx") != null or not is_instance_valid(h.get("tele")):
			continue
		var hp: Vector3 = h["pos"]
		var away := Vector3(p.x - hp.x, 0.0, p.z - hp.z)
		if away.length() < 2.4 and absf(hp.y - (p.y - 0.9)) < 1.6 and float(h["max"]) - float(h["t"]) > react:
			push += away.normalized() * (2.7 - away.length()) if away.length() > 0.05 else Vector3(1, 0, 0)
	if push.length() < 0.05:
		return false
	move_dir(push, true)
	return true

func _nodes() -> void:
	if m.node == null:
		return
	var p: Vector3 = game.player.global_position
	var at: Vector3 = m.node["at"]
	var to := at - p
	var goal := at
	if int(m.node["i"]) == 0 and not m.node["plain"]:      # round the hedge
		var inn := (Vector3(-440.0, -24.0, -40.0) - at) * Vector3(1, 0, 1)
		inn = inn.normalized()
		var rel := (p - at) * Vector3(1, 0, 1)
		var side := inn.cross(Vector3.UP)
		if rel.dot(inn) > -0.5 and absf(rel.dot(side)) < 4.4 and rel.length() > 1.9:
			goal = at + side * (5.2 if rel.dot(side) > 0.0 else -5.2) + inn * minf(rel.dot(inn), 2.0)
		elif rel.dot(inn) > -1.5 and rel.length() > 2.0:
			goal = at - inn * 2.6 + side * (3.6 if rel.dot(side) > 0.0 else -3.6)
	look_at_point(at)
	if _dodge_marks():
		return
	if _flat(to) > 1.9:
		move_dir(goal - p, _flat(to) > 5.0)
		if int(m.node["i"]) == 2 and not m.node["plain"] and _flat(to) < 3.4 and p.y < at.y + 0.6 and jump_cd <= 0.0:
			jump_cd = 0.9
			await tap(KEY_SPACE)
	else:
		release_all()
		if not m.node["shut"]:
			await _swing()

func _final() -> void:
	var p: Vector3 = game.player.global_position
	var e: Vector3 = game.enemy.global_position
	var to := Vector3(e.x - p.x, 0.0, e.z - p.z)
	look_at_point(e)
	match m.state:
		"last_root":
			if _dodge_marks():
				return
			if to.length() < 7.0:
				move_dir(-to)
			elif to.length() > 10.0:
				move_dir(to)
			else:
				release_all()
		"doomed":
			if m.get("takes") != null:
				if to.length() > 4.6:
					move_dir(to)
				else:
					release_all()
			elif m.tries < 0 and to.length() < 4.4:
				release_all()
				await _wait(0.4)
				say("cuts the root [F]")
				await tap(KEY_F)
			elif to.length() > 3.4:
				move_dir(to)
			else:
				release_all()
		"sever", "yield", "done":
			release_all()
		_:
			await _ground()

var _mq := 0.0      # till when he holds his guard against the Monarch
func _swing() -> void:
	if swing_cd > 0.0:
		return
	swing_cd = 0.45
	stats["swings"] += 1
	if m != null and m.get("takes") != null and int(stats["swings"]) % 5 == 0:
		for down in [true, false]:
			var ev := InputEventMouseButton.new()
			ev.button_index = MOUSE_BUTTON_RIGHT
			ev.pressed = down
			Input.parse_input_event(ev)
			await get_tree().process_frame
		return
	await click()

func _phase2() -> void:
	var p: Vector3 = game.player.global_position
	# Pods and floor waves: step clear of a telegraph under Kael.
	for h in m.hazards:
		if h.get("fx") != null or not is_instance_valid(h.get("tele")):
			continue
		var hp: Vector3 = h["pos"]
		if absf(hp.y - (p.y - 0.9)) < 1.5 and _flat(p - hp) < 2.2:
			var away := Vector3(p.x - hp.x, 0.0, p.z - hp.z)
			if away.length() < 0.05:
				away = Vector3(1, 0, 0)
			# On the root path, step along it rather than off it.
			if wp >= 2:
				var along: Vector3 = (MPATH[mini(wp, MPATH.size() - 1)] - MPATH[wp - 1]).normalized()
				away = along if away.dot(along) >= 0.0 else -along
			move_dir(away, true)
			return
	if m.get("takes") != null:
		if m.state != "clinging":
			release_all()
			return
		var goal: Vector3 = m.LADDER + Vector3(0.4, 0, 2.4) if p.y < -20.0 else m.GROW
		look_at_point(goal, 6.0)
		if "--trace" in OS.get_cmdline_user_args() and Engine.get_physics_frames() % 40 == 0:
			say("TRACE at %s goal %s dist %.2f atk %s act %s lock %s growth %s touch %s due %s stun %.1f" % [p, goal, _flat(goal - p), game.combat.atk, game.combat.act_name, game.combat.lock_target != null, m._growth(), m.reach_of(p), m.due, game.combat.stun_t])
		if _flat(goal - p) > (0.8 if p.y < -20.0 else 2.9):
			move_dir(goal - p, p.y < -20.0)
		else:
			release_all()
			await _swing()
		return
	# Climb the root network to the node, then strike it.
	var node_t: Vector3 = game.enemy.global_position
	if wp < MPATH.size():
		var target: Vector3 = MPATH[wp]
		if _flat(p - target) < 1.0:
			wp += 1
			say("root path waypoint %d reached (y %.1f)" % [wp, p.y])
			return
		goto_point(target, wp == 0)
		return
	if _flat(p - node_t) > 2.0:
		look_at_point(node_t, 4.0)
		move_dir(node_t - p)
		return
	release_all()
	look_at_point(node_t, 4.0)
	await _swing()

