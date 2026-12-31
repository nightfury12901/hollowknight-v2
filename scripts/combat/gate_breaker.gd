extends "res://scripts/combat/boss_base.gd"
## The Gate-Breaker: the siege beast that came through the Sanctuary's west wall and never went home.
## An optional fight in the west yard, open once the Sentinel has been laid to rest.
##  Phase 1: ram sweeps, a three-blow chain that can be deflected, the overhead slam, a stamp for
##           anyone hugging its legs, and stones thrown at anyone who runs.
##  Phase 2 (half health): it puts its head down. The charge must be stepped aside (or through); if it
##           meets a wall its stance breaks. It also throws three stones, and grabs.
##  Phase 3 (three tenths): the yard comes down. Up to three charges end to end, each aimed afresh, and every wall
##           it meets drops its stones over the yard. At the end it goes to its knees and waits for the blow.
## Gold star: block or parry. Red star: move.

const ROCK_TIME := 0.95
var charge_dir := Vector3.FORWARD
var charge_hit := false
var rocks: Array = []        # {"n", "from", "to", "t", "dur"}
var hold_t := -1.0
var walls_met := 0
var charges := 0             # charges still to come in this run
var fall_t := 0.0            # the wall is coming down for this long
var fall_next := 0.0
var fall_at := Vector3.ZERO
var ending := false
var doomed := false
var must_charge := false      # each phase opens with what is new in it

static var _met := false

func phase_at() -> Array: return [0.62, 0.30]
func voice() -> String: return "breaker"
func butt() -> float: return 0.52
func flesh() -> Array:
	return [["thigh.L", "shin.L", 0.30], ["thigh.R", "shin.R", 0.30], ["shin.L", "foot.L", 0.26], ["shin.R", "foot.R", 0.26], ["hips", "chest", 0.50], ["chest", "neck", 0.54], ["neck", "head", 0.30],
		["upper_arm.L", "forearm.L", 0.24], ["forearm.L", "hand.L", 0.20], ["upper_arm.R", "forearm.R", 0.24], ["forearm.R", "hand.R", 0.20]]
func hazards() -> Array:
	var out := []
	for r in rocks:
		out.append({"pos": r["to"], "r": 2.1, "left": float(r["dur"]) - float(r["t"])})
	return out

func setup(game, visual: Node3D) -> bool:
	if not super.setup(game, visual):
		return false
	preload("res://scripts/combat/gate_breaker_dress.gd").dress(model)
	g.combat.giant.g = g
	if feel:      # he comes through the gate (_enter)
		_dress_wounds()
		return true
	if not _met:      # the walk round it is for the first meeting only
		_met = true
		var o := _feet()
		var f := face
		var s := f.cross(Vector3.UP)
		g.combat.giant.shot(2.6, func(x: float): return o + f * lerpf(5.6, 7.6, x) + s * lerpf(3.4, 1.2, x) + Vector3.UP * lerpf(0.7, 2.0, x),
			func(x: float): return o + Vector3.UP * lerpf(2.9, 2.5, x), {"fov": 56.0, "in": 0.4, "out": 0.7})
	return true

func model_path() -> String: return "res://assets/characters/enemies/gate_breaker.glb"
func model_scale() -> float: return 1.2
func radius() -> float: return 1.05
func walk_speed() -> float: return 2.8
func run_speed() -> float: return 6.2 if brute else 0.0
func run_from() -> float: return 5.5 if rush_t <= 0.0 else 2.6
func heft() -> float: return 1.5
func weapon_hand() -> String: return "hand.R"
func lock_part() -> Array: return [0.86, 0.94]      # the head of the axe, so that none of it is through him
func feet_bones() -> Array: return ["foot.R", "foot.L"]
func trail_color() -> Color: return Color(1.0, 0.86, 0.66, 0.5)
func loops() -> Array: return ["MxIdle", "MxWalk", "MxRun"]
func gaits() -> Dictionary:
	return {"idle": ["MxIdle", 0.0], "walk": ["MxWalk", 2.2], "run": ["MxRun", 4.0]} if brute else super.gaits()
func flinch_clip(k: String) -> String:
	return super.flinch_clip(k) if not brute else "" if k == "light" else "MxReel" if k == "cut" else "MxGut"
func death_clip() -> String: return "MxDying" if brute else "Death"
var brute := false             # it has the moves of something that never learned to fight
func lend_moves() -> void:
	brute = borrow("gate_breaker.glb", ["MxIdle", "MxWalk", "MxRun", "MxPunch", "MxSwipe", "MxLeap", "MxRoar", "MxGut", "MxReel", "MxKick", "MxFlex", "MxDying", "MxFall", "MxGetUp"])
func view_bias() -> float:
	return 1.4 if state in ["paw", "charge", "leap"] else 0.7 if fall_t > 0.0 else -0.3 if state in ["hold", "stuck"] else 0.0
## Its axe is knocked wide and it goes back on its heels, open.
func pried(dir: Vector3) -> void:
	if not brute:
		super.pried(dir)
		return
	_stop_attack()
	state = "stuck"
	t = 0.0
	stuck_len = 1.5

	toppled = bool(meet.get("foot", false))
	stuck_len = 3.0 if toppled else 1.5
	pry = dir * (3.0 if toppled else 4.5)
	_play("MxFall" if toppled else "MxReel", true, 1.25 if toppled else 0.8, 0.1)
var toppled := false          # his leg heaved from under him: he goes over, and has to get up
var pry := Vector3.ZERO
## Run through, opened, and then the axe-man's own answer: straight down.
func rites() -> Array:
	if not brute:
		return []
	return [{"atk": "exec_b", "shot": "side", "at": 1.5, "clip": "MxGut", "speed": 1.0, "next": 0.55},
		{"atk": "exec", "shot": "over", "at": 1.9, "clip": "MxFall", "speed": 0.42, "next": 0.5},      # his knees go
		{"atk": "exec_big", "shot": "low", "at": 1.6, "next": 1.4}]
func last_rite(p: Vector3, d: Vector3) -> void:
	super.last_rite(p, d)
	fell_from = ap.current_animation_position if ap.current_animation == "MxFall" else -1.0
var fell_from := -1.0
func leave_body() -> void:
	if feel:
		_lie()
		return
	super.leave_body()
	if fell_from >= 0.0:      # from his knees, not from his feet
		_play("MxFall", true, 0.9, 0.1)
		ap.seek(fell_from, true)
func damage_scale() -> float:
	return 1.3 if state == "stuck" else super.damage_scale()
func fling() -> float: return 5.0
func hold_chance() -> float: return 0.18 if phase == 1 else 0.38
func events() -> Dictionary:
	return {        # Blender frame / 24
		"MxPunch": [[0.25, "jab_on"], [0.42, "jab_off"]],
		"MxSwipe": [[1.13, "w1_on"], [1.36, "w1_off"], [1.76, "w2_on"], [2.0, "w2_off"]],
		"MxKick": [[0.47, "boot_on"], [0.62, "boot_off"]],
		"Sweep": [[0.958, "sweep_on"], [1.125, "sweep_off"]],
		"Combo": [[0.792, "c1_on"], [0.958, "c1_off"], [1.583, "c2_on"], [1.75, "c2_off"], [2.667, "c3_on"], [2.792, "c3_off"]],
		"Slam": [[1.25, "slam_on"], [1.375, "slam_off"]],
		"Stomp": [[0.958, "stomp_on"], [1.04, "stomp_off"]],
		"Throw": [[0.55, "rip"], [1.375, "release"]],
		"Grab": [[1.042, "grab_on"], [1.167, "grab_off"]],
	}
## Quick, light and close on one side; slow, enormous and a gift if it misses on the other.
func attacks() -> Array:
	var own := _own_attacks()
	if not brute:
		return own
	if feel:
		own.append({"id": "taunt", "clip": "MxFlex", "min": 6.0, "max": 16.0, "weight": 0.25, "cool": 0.2, "cd": 14.0, "speed": 1.9, "strikes": []})
	for x in own:
		if x["id"] in ["sweep", "slam", "combo"]:
			x["weight"] = float(x["weight"]) * 0.75
	own.append_array([
		{"id": "jab", "clip": "MxPunch", "min": 0.0, "max": 3.8, "weight": 1.5, "cool": 0.2, "cd": 1.6, "speed": 0.72, "step": 3.4, "turn": 4.0,
			"strikes": [{"on": "jab_on", "off": "jab_off", "zone": [-0.3, 3.6, 1.3], "dmg": 11.0}]},
		{"id": "boot", "clip": "MxKick", "foot": true, "min": 0.0, "max": 3.4, "weight": 1.2, "cool": 0.9, "cd": 4.0, "speed": 0.95, "step": 2.2, "turn": 2.6,
			"strikes": [{"on": "boot_on", "off": "boot_off", "zone": [0.0, 3.4, 1.1], "dmg": 15.0, "heavy": true, "far": 9.0}]},
		{"id": "maul", "clip": "MxSwipe", "min": 0.0, "max": 5.2, "weight": 1.5, "cool": 1.4, "cd": 3.0, "speed": 1.15, "step": 2.4, "turn": 2.2,
			"strikes": [{"on": "w1_on", "off": "w1_off", "zone": [-0.6, 4.4, 3.2], "dmg": 17.0}, {"on": "w2_on", "off": "w2_off", "zone": [-0.6, 4.6, 3.2], "dmg": 21.0, "heavy": true, "far": 7.0}]},
		{"id": "leap", "clip": "MxLeap", "min": 5.0, "max": 13.0, "weight": 2.0, "cool": 1.4, "cd": 6.5, "red": true, "strikes": []},
	])
	return own

func _own_attacks() -> Array:
	return [
		{"id": "sweep", "clip": "Sweep", "min": 0.0, "max": 4.4, "weight": 1.0, "cool": 1.1, "step": 1.2,
			"strikes": [{"on": "sweep_on", "off": "sweep_off", "zone": [-0.4, 4.4, 3.4], "dmg": 20.0, "heavy": true}]},
		{"id": "combo", "clip": "Combo", "min": 0.0, "max": 4.6, "weight": 1.2, "cool": 1.6, "step": 1.6, "turn": 2.0,
			"strikes": [{"on": "c1_on", "off": "c1_off", "zone": [-0.3, 4.2, 2.4], "dmg": 13.0}, {"on": "c2_on", "off": "c2_off", "zone": [-0.3, 4.2, 2.4], "dmg": 13.0},
				{"on": "c3_on", "off": "c3_off", "zone": [0.0, 4.6, 1.6], "dmg": 22.0, "heavy": true}]},
		{"id": "slam", "clip": "Slam", "min": 1.5, "max": 5.2, "weight": 0.9, "cool": 1.5, "step": 1.0, "turn": 1.3,
			"strikes": [{"on": "slam_on", "off": "slam_off", "zone": [0.6, 5.0, 1.5], "dmg": 28.0, "heavy": true, "red": true}]},
		{"id": "stomp", "clip": "Stomp", "min": 0.0, "max": 2.6, "weight": 0.9, "cool": 1.0, "cd": 5.0, "turn": 0.4,
			"strikes": [{"on": "stomp_on", "off": "stomp_off", "ring": 3.4, "jump": true, "dmg": 16.0, "heavy": true, "red": true}]},
		{"id": "throw", "clip": "Throw", "min": 6.5, "max": 22.0, "weight": 1.0, "cool": 1.0, "cd": 5.0, "turn": 3.0, "strikes": []},
		{"id": "grab", "clip": "Grab", "min": 1.2, "max": 3.6, "weight": 0.7, "cool": 1.5, "cd": 7.0, "phase": 2, "step": 1.4,
			"strikes": [{"on": "grab_on", "off": "grab_off", "zone": [0.2, 3.7, 1.1], "dmg": 14.0, "red": true}]},
		{"id": "charge", "clip": "Roar", "min": 5.0, "max": 20.0, "weight": 1.8, "cool": 1.2, "cd": 8.0, "phase": 2, "red": true, "strikes": []},
	]

func on_phase(n: int) -> void:
	var o := _feet()
	var f := face
	must_charge = true
	if n == 2:
		speed_mul = 1.14
		_say("The Gate-Breaker lowers its head. It remembers what walls are for.")
	else:
		speed_mul = 1.22
		cds["charge"] = 0.0
		fall_at = o
		fall_t = 1.6
		if feel:
			fall_t = 0.9
		_say("The yard is coming down with it. Keep moving, and let the walls do the work.")
	g.combat.giant.shot(1.7, func(x: float): return o + f * lerpf(6.4, 5.0, x) + f.cross(Vector3.UP) * 2.2 + Vector3.UP * lerpf(0.6, 1.1, x),
		func(_x: float): return o + Vector3.UP * 2.7, {"fov": 60.0, "in": 0.3, "out": 0.55})

func last_stand(message: String) -> bool:
	if ending and message == "FINISHING BLOW":
		return false
	doomed = true
	return true

func _kneel() -> void:
	if feel:
		fb.slack()
		pose.let_go()
	ending = true
	_stop_attack()
	charges = 0
	fall_t = 0.0
	state = "stagger"
	t = 0.0
	stagger_len = 12.0
	_play("Stagger", true, 0.7, 0.25)
	var duel = g.combat.duel
	duel.exec_t = -1.0
	duel.rest_t = 0.0
	duel.worn = duel.most()
	duel.broken_t = 12.0
	g.combat.slow_motion(0.4, 0.45)
	_quake(_feet(), 3.0)
	_say("It cannot get up. End it.  [F]")

func start(at: Dictionary) -> void:
	missed = true
	if feel and String(at["id"]) in ["taunt", "throw"]:
		super.start(at)
		g.combat.sfx("breaker_roar" if at["id"] == "taunt" else "breaker_effort", fb.at("head"), 0.0, 1.1)
		return
	if String(at["id"]) == "leap":
		super.start(at)
		state = "leap"
		leap_step = 0
		_play("MxLeap", true, 0.95)
		return
	if String(at["id"]) == "charge":
		super.start(at)
		_play("Stomp", true, 1.0)
		state = "paw"
		charges = 1 if phase < 3 else 3
		return
	super.start(at)
	if feel:
		return
	if String(at["id"]) == "slam":
		g.combat.fx.danger_disc(_feet() + face * 3.4, 1.7, _event_time("Slam", "slam_on") / speed_mul, true)
	elif String(at["id"]) == "stomp":
		g.combat.fx.danger_disc(_feet(), 3.4, _event_time("Stomp", "stomp_on") / speed_mul, true)

func on_event(ev: String) -> void:
	match ev:
		"slam_on", "c3_on":
			_quake(_feet() + face * 3.4, 2.4)
		"stomp_on":
			_quake(_feet(), 3.4)
		"rip":
			if feel and state == "attack":
				_tear_up()
		"release":
			if state == "attack":
				var n := 3 if phase > 1 else 1
				for i in range(n):
					var lead: Vector3 = g.player.global_position + Vector3(g.player.velocity.x, 0.0, g.player.velocity.z) * 0.45 * float(i)
					if i == 2:
						lead += _to_kael().normalized().cross(Vector3.UP) * 2.4
					_throw(lead, ROCK_TIME + 0.28 * i)

func _quake(p: Vector3, r: float) -> void:
	if feel:
		g.combat.fx.burst("stone", p + Vector3.UP * 0.2, Vector3.UP, 1.6)
		for i in 3:
			var an := TAU * i / 3.0 + randf()
			g.combat.fx.burst("dust", p + Vector3(sin(an), 0.1, cos(an)) * r * 0.35, Vector3(sin(an), 0.5, cos(an)), 1.7)
		g.combat.clash.upheave(p, r * 0.62, 5, Color("#a39a88"), 16.0, 0.5)
		g.combat.sfx("slam", p, 2.0, 0.85)
		g.cam_shake = maxf(g.cam_shake, 0.45)
		return
	g.combat.fx.ring(p, r, Color(1.0, 0.7, 0.45, 0.8), 0.4)
	g.combat.fx.burst("stone", p + Vector3.UP * 0.2, Vector3.UP, 2.0)
	g.combat.fx.burst("dust", p, Vector3.UP, 2.0)
	g.combat.fx.crack(p, 2.4, Color("#ff7a30"))
	g.combat.sfx("slam", p, 1.0, 0.8)
	g.combat.cam_kick += Vector3.DOWN * 0.1

static var _rock_mat: StandardMaterial3D
func _throw(target: Vector3, dur: float) -> void:
	var gy: float = g.hf.height_at(target.x, target.z) if g.hf != null else _feet().y
	var to := Vector3(target.x, gy, target.z)
	var from := _feet() + Vector3.UP * 3.2 + face * 1.2
	if _rock_mat == null:
		_rock_mat = StandardMaterial3D.new()
		_rock_mat.albedo_color = Color("#7a7468")
		_rock_mat.roughness = 0.95
	var n := MeshInstance3D.new()
	n.mesh = _rock_mesh()
	n.material_override = _rock_mat
	g.world_root.add_child(n)
	if is_instance_valid(torn):      # the one he has in his hand
		from = torn.global_position
		torn.queue_free()
		torn = null
	n.global_position = from
	if feel:
		lay(to, 3.6, 3.6, true, dur)
	else:
		g.combat.fx.danger_disc(to, 1.8, dur, false)
	rocks.append({"n": n, "from": from, "to": to, "t": 0.0, "dur": dur})

static var _rock: ArrayMesh
## A broken block of wall: a cube with every corner knocked off true.
static func _rock_mesh() -> ArrayMesh:
	if _rock != null:
		return _rock
	var sp := SphereMesh.new()
	sp.radius = 0.55
	sp.height = 1.0
	sp.radial_segments = 9
	sp.rings = 5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var arr := sp.get_mesh_arrays()
	var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	for i in arr[Mesh.ARRAY_INDEX]:
		var v: Vector3 = vs[i]
		var h := absf(sin(v.x * 37.1 + v.y * 71.7 + v.z * 23.3))
		st.add_vertex(v * (0.78 + 0.36 * h))
	st.generate_normals()
	_rock = st.commit()
	return _rock

func _tick_rocks(delta: float) -> void:
	for i in range(rocks.size() - 1, -1, -1):
		var r: Dictionary = rocks[i]
		r["t"] = float(r["t"]) + delta
		var k := clampf(float(r["t"]) / float(r["dur"]), 0.0, 1.0)
		var n: Node3D = r["n"]
		n.global_position = (r["from"] as Vector3).lerp(r["to"], k) + Vector3.UP * sin(k * PI) * 2.6
		n.rotate(Vector3(0.6, 0.3, 0.7).normalized(), delta * 7.0)
		if k >= 1.0:
			var p: Vector3 = r["to"]
			_quake(p, 1.8)
			n.queue_free()
			rocks.remove_at(i)
			var rel: Vector3 = g.player.global_position - p
			if Vector2(rel.x, rel.z).length() < 2.05 and absf(rel.y - 0.9) < 2.0:
				g.boss_blow(17.0 * hit_scale, Vector3(rel.x, 0.0, rel.z), {"heavy": true, "ranged": true})

## Stones off the wall it has just met: most near the wall, one always where he is standing.
func _tick_fall(delta: float) -> void:
	if fall_t <= 0.0:
		return
	fall_t -= delta
	fall_next -= delta
	if fall_next <= 0.0:
		fall_next = 0.34
		var p: Vector3 = g.player.global_position
		if randf() > 0.4:
			var an := randf() * TAU
			p = fall_at.lerp(p, randf_range(0.2, 0.9)) + Vector3(cos(an), 0.0, sin(an)) * randf_range(1.5, 4.5)
		_throw(p, 1.05)
		rocks[-1]["from"] = (rocks[-1]["to"] as Vector3) + Vector3(randf_range(-1.0, 1.0), 9.0, randf_range(-1.0, 1.0))

func update(delta: float) -> void:
	if dead:
		return
	if feel:
		_light_them(delta)
	if is_instance_valid(torn):
		torn.global_position = fb.at("hand.L") + face * 0.35 + Vector3.UP * 0.15
	rush_t = maxf(0.0, rush_t - delta)
	_tick_fall(delta)
	_tick_rocks(delta)
	if ending and state != "paired" and (state != "stagger" or t > 11.0):
		ending = false
	if must_charge and state == "chase" and not doomed and not g.player_dead:
		must_charge = false
		for x in attacks():
			if x["id"] == "charge":
				start(x)
	if doomed and not ending and state in ["chase", "recover", "attack", "stagger", "paw", "charge", "leap", "stuck", "flinch"]:
		_kneel()
	super.update(delta)

var missed := false            # the great blow it has just thrown met nothing
var leap_step := 0
var leap_a := Vector3.ZERO
var leap_b := Vector3.ZERO
var stuck_len := 1.0
const LEAP_UP := 0.68          # seconds of gathering, then in the air
const LEAP_AIR := 0.72

func _leap(delta: float) -> void:
	if leap_step == 0:
		_turn(5.0, delta)
		_move(Vector3.ZERO, delta)
		if t > LEAP_UP:
			leap_step = 1
			t = 0.0
			leap_a = _pos()
			var lead: Vector3 = g.player.global_position + Vector3(g.player.velocity.x, 0.0, g.player.velocity.z) * 0.35
			var v: Vector3 = (lead - leap_a) * Vector3(1, 0, 1)
			face = v.normalized() if v.length() > 0.3 else face
			leap_b = leap_a + face * clampf(v.length() - (1.4 if not feel else 2.3), 1.0, 12.0)
			leap_b.y = (g.hf.height_at(leap_b.x, leap_b.z) if g.hf != null else _feet().y) + HALF
			if feel:
				lay(leap_b + face * 1.2 + Vector3.DOWN * HALF, 6.6, 6.6, true, LEAP_AIR)
			else:
				g.combat.fx.danger_disc(leap_b + face * 1.2 + Vector3.DOWN * HALF, 3.3, LEAP_AIR, true)
			g.combat.fx.burst("dust", _feet(), Vector3.UP, 2.4)
			g.combat.sfx("breaker_roar" if feel else "monarch_roar", _pos(), 2.0 if feel else -4.0, 1.2 if feel else 1.8)
		return
	if leap_step == 1:
		var k := clampf(t / LEAP_AIR, 0.0, 1.0)
		var p := leap_a.lerp(leap_b, k) + Vector3.UP * sin(k * PI) * 2.6
		g.enemy.velocity = (p - _pos()) / maxf(delta, 0.001)
		g.enemy.move_and_slide()
		if k >= 1.0:
			leap_step = 2
			t = 0.0
			_quake(_feet() + face * 1.2, 3.3)
			g.combat.clash.upheave(_feet() + face * 1.2 + Vector3.UP * 0.1, 3.4, 7, Color("#a39a88"), 17.0, 0.5)
			g.cam_shake = maxf(g.cam_shake, 0.7)
			var rel: Vector3 = (g.player.global_position - (_feet() + face * 1.2)) * Vector3(1, 0, 1)
			if rel.length() < 3.4 and g.player.global_position.y - 0.9 - _feet().y < 0.8:
				var res: String = g.boss_blow(24.0 * hit_scale, rel, {"heavy": true, "unblockable": true})
				missed = res != "hit"
				if res == "hit":
					g.combat.clash.hurl(rel if rel.length() > 0.2 else face, 7.0, 5.0)
		return
	_move(Vector3.ZERO, delta)
	if t > (1.5 if missed else 0.8):
		_to_chase(0.4)

func _check(i: int) -> void:
	_check_grab(i)
	if not a.is_empty() and struck.has(i):
		var s: Dictionary = (a["strikes"] as Array)[i]
		missed = missed and g.last_blow not in ["hit", "blocked"]
		if s.has("far") and g.last_blow == "hit" and struck[i] is bool and not g.player_dead:
			struck[i] = 2      # once
			g.combat.clash.hurl(face + face.cross(Vector3.UP) * (0.5 if i % 2 == 0 else -0.5), float(s["far"]), 3.6)

## The great overhand blow that finds only the ground stays in it: it heaves, and heaves, and that is his time.
func _bury() -> void:
	_stop_attack()
	state = "stuck"
	t = 0.0
	stuck_len = 1.35 if phase < 3 else 1.0
	pry = Vector3.ZERO
	ap.speed_scale = 0.0

func tick_state(delta: float) -> bool:
	if feel:
		if state == "intro":
			_enter(delta)
			return true
		if state == "paired":
			return true
		if state == "chase" and fb.press_cd <= 0.0 and g.combat.floored() and not doomed:
			_press()
	if state == "attack" and brute and missed and String(a.get("id", "")) in ["slam", "combo"] and struck.is_empty():
		var c := String(a["clip"])
		var last_off := _event_time(c, "slam_off" if c == "Slam" else "c3_off")
		if ap.current_animation == c and ap.current_animation_position > last_off + 0.05:
			_bury()
	match state:
		"leap":
			_leap(delta)
			return true
		"stuck" when pry != Vector3.ZERO:
			_move(pry * maxf(0.0, 1.0 - t / 0.5), delta)
			if toppled and t > 1.7 and ap.current_animation != "MxGetUp":
				_play("MxGetUp", true, 1.5, 0.2)
				g.combat.fx.burst("dust", _feet(), Vector3.UP, 1.4)
			if t > stuck_len:
				toppled = false
				pry = Vector3.ZERO
				_to_chase(0.4)
			return true
		"stuck":
			_move(Vector3.ZERO, delta)
			ap.speed_scale = 0.0 if t < stuck_len else 1.0
			if fmod(t, 0.45) < delta and t < stuck_len and rig != null:      # it drags at the haft
				rig.kick(-face, 0.9)
				g.combat.fx.burst("dust", _feet() + face * 3.2, Vector3.UP, 0.8)
			if t > stuck_len + 0.5:
				_to_chase(0.3)
			return true
		"paw":       # head down, one foot raking: this is the moment to be somewhere else
			_turn((2.6 if phase < 3 else 5.5) if t < (0.75 if phase < 3 else 0.5) else 0.3, delta)
			_move(Vector3.ZERO, delta)
			if t > (1.05 if charges != 2 and phase < 3 or charges == 3 else 0.62):
				state = "charge"
				t = 0.0
				charge_dir = face
				charge_hit = false
				_play("MxRun" if brute else "Charge", true, 1.9 if brute else 1.15)
				if feel:
					fb.turn("chest", Vector3(-26, 0, 0), 9.0)
					fb.turn("head", Vector3(14, 0, 0), 9.0)
					g.combat.sfx("breaker_roar", fb.at("head"), 2.0, 1.25)
			return true
		"charge":
			face = charge_dir
			var before := _pos()
			_move(charge_dir * minf(13.5, 5.0 + t * 26.0), delta)
			if fmod(t, 0.22) < delta:
				g.combat.fx.burst("dust", _feet(), -charge_dir, 1.0)
				g.combat.cam_kick += Vector3.DOWN * 0.02
			if not charge_hit and in_zone({"zone": [-0.6, 1.9, 1.1]}):
				charge_hit = true
				var res: String = g.boss_blow(26.0 * hit_scale, charge_dir, {"heavy": true, "unblockable": true})
				event_log.append(["charge:" + res, "strike", state, t])
				if res == "hit":
					g.push_vel += charge_dir * 9.0
			var met := false
			for i in range(g.enemy.get_slide_collision_count()):
				var c: KinematicCollision3D = g.enemy.get_slide_collision(i)
				if absf(c.get_normal().y) < 0.5 and c.get_normal().dot(charge_dir) < -0.5 and c.get_collider() != g.player:
					met = true
			var moved := Vector2(_pos().x - before.x, _pos().z - before.z).length()
			if t > 0.25 and (met or moved < 1.5 * delta):
				walls_met += 1
				if feel:
					fb.slack(5.0)
					g.combat.sfx("breaker_pain", fb.at("head"), 4.0, 0.9)
					if yard != null and yard.struck(_feet() + charge_dir * 1.6 + Vector3.UP * 1.4, charge_dir):
						g.combat.sfx("wall_fall", _pos(), 5.0)
				_quake(_feet() + charge_dir * 1.2, 2.6)
				g.cam_shake = maxf(g.cam_shake, 0.7)
				if phase >= 3:
					fall_at = _feet()
					fall_t = 1.5
				charges = 0
				_to_chase(1.5)
				g.combat.duel.add(90.0)
				if state == "chase":
					stagger_len = 1.9
					state = "stagger"
					_play("Stagger", true, 1.0, 0.1)
			elif t > 1.7 or t > 0.5 and _to_kael().dot(charge_dir) < -4.0:
				if feel:
					fb.slack(5.0)
				charges -= 1
				if charges > 0 and not g.player_dead:      # it wheels round and comes again
					state = "paw"
					t = 0.0
					_play("Stomp", true, 1.5)
					if not feel:
						g.combat.fx.star(_feet() + Vector3.UP * 3.4 + face * 0.7, Color(1.0, 0.25, 0.12), 2.2, 0.45, g.enemy)
				else:
					_to_chase(1.3)
			return true
		"hold":      # it has him: shake, then throw
			_move(Vector3.ZERO, delta)
			g.player.velocity = Vector3.ZERO
			var grip := _feet() + face * 1.9 + Vector3.UP * (2.1 + sin(t * 22.0) * 0.06)
			g.player.global_position = g.player.global_position.lerp(grip, 1.0 - exp(-delta * 14.0))
			if t > 0.75 or g.player_dead:
				_drop()
			return true
	return false

func _check_grab(i: int) -> void:
	super._check(i)
	if state == "attack" and String(a.get("id", "")) == "grab" and struck.has(i) and g.last_blow == "hit" and not g.player_dead:
		_stop_attack()
		state = "hold"
		t = 0.0
		g.motion_lock = true
		g.combat.stun_t = maxf(g.combat.stun_t, 1.0)

func _drop() -> void:
	g.motion_lock = false
	if not g.player_dead:
		g.player_iframes = 0.0
		g.boss_blow(12.0 * hit_scale, face, {"heavy": true, "unblockable": true})
		g.push_vel += face * 13.0
		g.vertical_velocity = 3.0
	_play("Sweep", true, 1.6)
	_to_chase(1.6)

func break_stance(secs: float) -> bool:
	if doomed:
		return false
	if state == "hold":
		g.motion_lock = false
	return super.break_stance(secs)

func free_fx() -> void:
	super.free_fx()
	if state == "intro" and feel:
		g.motion_lock = false
		g.combat.finisher._loud()
	if is_instance_valid(torn):
		torn.queue_free()
	if is_instance_valid(key):
		key.queue_free()
		key = null
	g.combat.giant.stop()
	fall_t = 0.0
	if state == "hold":
		g.motion_lock = false
	for r in rocks:
		if is_instance_valid(r["n"]):
			r["n"].queue_free()
	rocks.clear()

# ================================================================================================
# How it feels (feel.gd, boss_base.gd): the way in, the man on the ground, the grab, the end
# ================================================================================================
const GateYard := preload("res://scripts/combat/gate_yard.gd")
var yard: get = _yard
var torn = null                # the piece of the yard in his hand
var rush_t := 0.0
var steps := {}                # what has been done once in this scene
var wounds := {}
func _yard(): return g.gate_yard if g != null else null

func _once(k: String) -> bool:
	if steps.has(k):
		return false
	steps[k] = true
	return true

func _own_cue() -> float:
	if state == "paw" or state == "charge" or state == "leap" and leap_step < 2:
		var sg := _segment("weapon")
		edge.set_shader_parameter("a", (sg[0] as Vector3).lerp(sg[1], 0.55))
		edge.set_shader_parameter("b", sg[1])
		edge.set_shader_parameter("hot", Feel.DODGE_COL)
		if state != "charge" and t > 0.2 and cued != 90 + charges:
			cued = 90 + charges
			g.combat.sfx("tell_red", sg[1], -6.0)
		return 1.0
	return 0.0

## A man on the ground is not left there.
func _press() -> void:
	fb.press_cd = Feel.PRESS_AGAIN
	var d := _to_kael().length()
	var pick := "slam" if d < 4.6 else "throw" if d > 6.5 and randf() < 0.45 else "taunt" if d > 7.0 and randf() < 0.4 else ""
	if pick == "":
		rush_t = 1.6      # he comes at a run, and has something ready when he gets there
		cooldown = minf(cooldown, 0.25)
		g.combat.sfx("breaker_effort", fb.at("head"), 2.0)
		return
	for x in attacks():
		if x["id"] == pick:
			start(x)
			return

func _tear_up() -> void:
	var p: Vector3 = fb.on_floor(g, _feet() + face * 1.5 - face.cross(Vector3.UP) * 0.7)
	g.combat.fx.burst("stone", p, Vector3.UP, 1.6)
	g.combat.fx.burst("dust", p, Vector3.UP, 1.8)
	g.combat.clash.upheave(p, 0.8, 3, Color("#a39a88"), 14.0, 0.5)
	g.combat.sfx("stone_rip", p, 2.0, 0.9)
	torn = MeshInstance3D.new()
	torn.mesh = _rock_mesh()
	torn.material_override = preload("res://scripts/combat/breakable.gd").mat("dark")
	g.world_root.add_child(torn)

# --- Through the gate ------------------------------------------------------------------------------
const IN := {"one": 0.8, "two": 1.75, "run": 2.35, "stop": 3.6, "roar": 3.75, "end": 5.5}
func _enter(_delta: float) -> void:
	var y = yard
	var e: CharacterBody3D = g.enemy
	var c = g.combat
	e.velocity = Vector3.ZERO
	g.motion_lock = true
	if y == null or not brute:
		_begun()
		return
	var gate: Vector3 = y.gate.global_position
	var out := Vector3.RIGHT
	if _once("start"):
		y.restore()
		face = out
		c.finisher._quiet()      # nothing on the glass while he comes
		g.player.rotation.y = PI * 0.5
		g.camera_yaw = PI * 0.5
		c.giant.shot(IN["end"] + 0.7, func(_x: float) -> Vector3:
				var u := smoothstep(IN["run"], IN["stop"] + 0.2, t)
				var v := smoothstep(0.0, IN["run"], t)
				var p: Vector3 = gate + out * (lerpf(7.6, 6.7, v) + 4.6 * u) + Vector3.BACK * (2.3 + 0.7 * u)
				return fb.on_floor(g, p) + Vector3.UP * lerpf(1.0, 1.35, u),
			func(_x: float) -> Vector3:
				var u := smoothstep(IN["run"] + 0.25, IN["stop"], t)
				return (gate + Vector3.UP * 2.2).lerp(_feet() + Vector3.UP * 2.3, u),
			{"fov": 56.0, "in": 0.01, "out": 1.0})
		_play("MxIdle", true)
	var skip: bool = t > 0.5 and (Input.is_key_pressed(KEY_ESCAPE) or Input.is_key_pressed(KEY_F) or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))
	if skip:
		t = IN["end"]
	var door := gate + Vector3.UP * 2.0
	for k in ["one", "two"]:      # twice from the other side
		if t > IN[k] and _once(k) and not skip:
			y.gate.crack(door + Vector3(0, 0.2 if k == "one" else 0.5, 0.5 if k == "one" else -0.4), 1.6 if k == "one" else 2.8, out)
			c.fx.burst("wood", door + out * 0.2, out, 1.6)
			c.sfx("gate_bang", door, 5.0, 1.0 if k == "one" else 0.9)
			c.sfx("breaker_effort", door, 2.0)
			g.cam_shake = maxf(g.cam_shake, 0.35 if k == "one" else 0.5)
	var far := lerpf(-4.4, 5.6, clampf((t - IN["run"]) / (IN["stop"] - IN["run"]), 0.0, 1.0) if t < IN["stop"] else 1.0)
	var at: Vector3 = fb.on_floor(g, gate + out * far)
	e.global_position = Vector3(at.x, at.y + HALF + 0.03, gate.z)
	face = out
	if t > IN["run"] and t < IN["stop"] and _once("run"):
		_play("MxRun", true, 1.9, 0.1)
		fb.turn("chest", Vector3(-22, 0, 0), 9.0)
	if far > -1.0 and _once("through"):
		y.gate.burst(door, out, 1.0, 2.35)
		c.sfx("timber_break", door, 7.0)
		c.sfx("gate_bang", door, 4.0, 0.8)
		c.sfx("wall_fall", door, 1.0)
		c.fx.burst("wood", door, out, 2.4)
		c.fx.burst("wood", door + Vector3.UP, out, 2.4)
		g.cam_shake = maxf(g.cam_shake, 0.9)
	if t > IN["roar"] and _once("roar"):
		fb.slack(5.0)
		_play("MxRoar", true, 1.55, 0.25)
		c.sfx("breaker_roar", fb.at("head"), 6.0)
		g.cam_shake = maxf(g.cam_shake, 0.3)
	if t >= IN["end"]:
		if skip:
			c.giant.release()
		_begun()

func _begun() -> void:
	g.motion_lock = false
	g.combat.finisher._loud()
	fb.slack()
	_to_chase(0.4)
	if music == null:
		music = preload("res://scripts/combat/boss_music.gd").make(g, "breaker")
		music.phase(1)

# --- Two bodies, one move ----------------------------------------------------------------------------
func _enter_pair() -> void:
	_stop_attack()
	state = "paired"
	t = 0.0
	steps.clear()
	_drop_torn()
	if music != null:
		music.duck = 1.0
## A light that reaches only the two of them (boss_mood.gd LAYER), from beside the lens: they are seen, the yard stays dark.
var key: SpotLight3D
var key_e := 0.0
func _light_them(delta: float) -> void:
	const Mood := preload("res://scripts/visual/boss_mood.gd")
	if Mood.off():
		return
	if key == null:
		key = SpotLight3D.new()
		key.spot_range = 22.0
		key.spot_angle = 34.0
		key.spot_attenuation = 0.35
		key.light_cull_mask = Mood.LAYER
		key.light_color = Color("#ffe2c4")
		key.light_specular = 1.2
		key.light_volumetric_fog_energy = 0.0
		g.world_root.add_child(key)
	key_e = move_toward(key_e, 2.6 if state == "paired" else 1.5, delta * 2.0)
	key.light_energy = key_e
	var cam: Transform3D = g.camera.global_transform
	var mid: Vector3 = (_pos() + g.player.global_position) * 0.5
	key.global_position = cam.origin + cam.basis.x * 1.8 + Vector3.UP * 1.6
	if key.global_position.distance_to(mid) > 0.5:
		key.look_at(mid, Vector3.UP)

## The spears of the iron on his back stand higher than his head. They are cut into a piece of their own, so that they can
## come off him.
var spears: MeshInstance3D
func _cut_spears() -> void:
	for m in _skins():
		if not String(m.name).begins_with("gear") or not m.mesh is ArrayMesh:
			continue
		var top: float = skel.get_bone_global_rest(skel.find_bone("neck")).origin.y + 0.02
		var back: float = skel.get_bone_global_rest(skel.find_bone("chest")).origin.z + 0.20
		var low := ArrayMesh.new()
		var high := ArrayMesh.new()
		var mats := [[], []]
		for q in m.mesh.get_surface_count():
			var ar: Array = m.mesh.surface_get_arrays(q)
			var v: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
			var ix: PackedInt32Array = ar[Mesh.ARRAY_INDEX]
			var keep := PackedInt32Array()
			var off_ := PackedInt32Array()
			for i in range(0, ix.size(), 3):
				var mid := (v[ix[i]] + v[ix[i + 1]] + v[ix[i + 2]]) / 3.0
				var to := off_ if mid.y > top and mid.z > back else keep
				to.append(ix[i])
				to.append(ix[i + 1])
				to.append(ix[i + 2])
				if mid.y > top and mid.z > back:
					off_ = to
				else:
					keep = to
			for w in 2:
				var part: PackedInt32Array = keep if w == 0 else off_
				if part.is_empty():
					continue
				var a2 := ar.duplicate()
				a2[Mesh.ARRAY_INDEX] = part
				(low if w == 0 else high).add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a2)
				mats[w].append(m.get_active_material(q))
		if high.get_surface_count() == 0:
			return
		spears = m.duplicate()
		m.get_parent().add_child(spears)
		spears.name = "spears"
		m.mesh = low
		spears.mesh = high
		for w in 2:
			for q in mats[w].size():
				(m if w == 0 else spears).set_surface_override_material(q, mats[w][q])
		_skin_list = []
		return

func _drop_torn() -> void:
	if is_instance_valid(torn):
		torn.queue_free()
	torn = null

func _put(p: Vector3) -> void:
	p = fb.on_floor(g, p)
	g.enemy.global_position = p + Vector3.UP * (HALF + 0.03)

static func _ease(a_: float, b_: float, x: float) -> float: return smoothstep(a_, b_, x)

## Down on his knee. Kael gets him by the scruff and the iron on his back, hauls him up off it, and runs him head first
## into the nearest wall, which comes down on him. With no wall near enough, the ground does.
func grab_move() -> Dictionary:
	_enter_pair()
	var c = g.combat
	var from: Vector3 = g.player.global_position + Vector3.DOWN * 0.9
	var o := _feet()
	var f0 := face
	var w: Dictionary = yard.near(o, 10.5) if yard != null else {}
	var way: Vector3 = w["dir"] if not w.is_empty() else f0
	var stop: Vector3 = (w["at"] as Vector3) - way * 1.75 if not w.is_empty() else o + f0 * 1.2
	var far := Vector2(stop.x - o.x, stop.z - o.z).length()
	var go: Vector3 = ((stop - o) * Vector3(1, 0, 1)).normalized() if far > 0.4 else way
	var rel := (from - o) * Vector3(1, 0, 1)
	var s: float = c.paired.open_side(o + go * far * 0.6 + Vector3.UP * 1.8, go.cross(Vector3.UP), 4.8, signf(rel.dot(go.cross(Vector3.UP))) if absf(rel.dot(go.cross(Vector3.UP))) > 0.3 else 1.0)
	var run := clampf(rel.length() / 7.0, 0.22, 0.6)
	var haul := run + 0.62
	var hit := haul + maxf(0.4, far / 6.4)
	var where := func(x: float) -> Vector3:
		var k := clampf((x - haul + 0.12) / (hit - haul + 0.12), 0.0, 1.0)
		return o.lerp(stop, pow(k, 1.35))
	var facing := func(x: float) -> Vector3:
		var v := f0.slerp(go, _ease(run + 0.1, haul + 0.1, x)) if f0.dot(go) > -0.98 else go
		return v.slerp(way, _ease(hit - 0.35, hit - 0.05, x)).normalized() if v.dot(way) > -0.98 else way
	var spot := func(x: float) -> Vector3:      # at his shoulder, half a step behind his head
		var f: Vector3 = facing.call(x)
		var r := f.cross(Vector3.UP) * s
		return (where.call(x) as Vector3) + r * lerpf(1.0, 0.98, _ease(run, haul, x)) + f * lerpf(0.30, 0.38, _ease(run, haul, x))
	return {"secs": hit + 1.75, "in": 0.35, "out": 0.8,
		"feet": func(x: float) -> Transform3D:
			_haul_body(x, run, haul, hit, where, facing, way, s, not w.is_empty())
			var f: Vector3 = facing.call(x)
			if x < run:
				var k := _ease(0.0, run, x)
				var to: Vector3 = spot.call(run)
				var mid := (from + to) * 0.5 + ((from + to) * 0.5 - o).normalized() * 0.5
				return Body.stand(fb.on_floor(g, Body.round_(from, mid, to, k)), to - from if k < 0.55 else f, f)
			var p: Vector3 = spot.call(minf(x, hit))
			var back := _ease(hit + 0.45, hit + 1.2, x)
			return Body.stand(fb.on_floor(g, p - way * 1.7 * back + way.cross(Vector3.UP) * s * 0.75 * back), f, f),
		"body": func(x: float) -> Array:
			if x < run:
				return ["pair_run", "guard", "Sprint_Loop", fposmod(x, 0.66), 1.0]
			if x < haul:
				return ["ladder", "guard", "Push_Loop", 0.2 + 0.4 * _ease(run, haul, x), 1.0]
			if x < hit - 0.08:
				return ["pair_run2", "guard", "Sprint_Loop", fposmod(x * 1.1, 0.66), 1.0]
			if x < hit + 0.42:
				return ["ladder", "guard", "Push_Loop", 0.55 + 0.35 * _ease(hit - 0.08, hit + 0.05, x), 1.0]
			return ["pair_off", "guard", "Sword_Idle", x - hit, 1.0],
		"limbs": func(x: float) -> Dictionary:
			var k := _ease(run - 0.06, run + 0.12, x) * (1.0 - _ease(hit + 0.3, hit + 0.48, x))
			if k <= 0.0:
				return {}
			var n: Vector3 = fb.at("neck")
			var ch: Vector3 = fb.at("chest")
			var tb: Dictionary = fb.torso()
			var near_: Vector3 = (facing.call(x) as Vector3).cross(Vector3.UP) * s
			var a_ := n + (tb["back"] as Vector3) * 0.24 + near_ * 0.16
			var b_ := ch + (tb["back"] as Vector3) * 0.42 + near_ * 0.30
			return {"hand_r": a_ if s < 0.0 else b_, "hand_l": b_ if s < 0.0 else a_, "w": k},
		"tilt": func(x: float) -> Quaternion:
			return Quaternion(Vector3.RIGHT, 0.20 * _ease(run, run + 0.3, x) * (1.0 - _ease(haul - 0.15, haul, x)) - 0.30 * _ease(haul - 0.1, haul + 0.15, x) * (1.0 - _ease(hit + 0.35, hit + 0.8, x))),
		"beats": [
			[run + 0.02, func():
				c.sfx("guard", fb.at("neck"), 0.0, 0.8)
				c.sfx("kael_effort", g.player.global_position, 1.0, 0.85)],
			[run + 0.3, func(): c.sfx("breaker_effort", fb.at("head"), 2.0, 0.95)],
			[haul, func(): c.sfx("kael_effort", g.player.global_position, 3.0, 0.75)],
			[hit, func(): _into_masonry(w, way)],
			[hit + 0.62, func(): c.sfx("breaker_stagger", fb.at("head"), 0.0, 0.9)]],
		"eye": func(x: float) -> Vector3:
			var u := _ease(run, hit, x)
			var p: Vector3 = (where.call(maxf(0.0, x - 0.1)) as Vector3)
			return fb.on_floor(g, p + go.cross(Vector3.UP) * s * lerpf(4.7, 4.3, u) + go * lerpf(-1.4, -0.9, u)) + Vector3.UP * lerpf(1.35, 1.6, u),
		"look": func(x: float) -> Vector3: return (where.call(x) as Vector3) + (facing.call(x) as Vector3) * lerpf(0.3, 0.9, _ease(run, haul, x)) + Vector3.UP * lerpf(1.55, 1.35, _ease(run, hit, x)),
		"fov": func(x: float) -> float: return 52.0 - 6.0 * _ease(haul, hit, x) + 2.0 * _ease(hit + 0.2, hit + 1.2, x),
		"done": func():
			if music != null:
				music.duck = 0.0
			pose.hips = Vector3.ZERO
			pose.lean = Vector3.ZERO
			pose.let_go()
			fb.slack(4.0)
			if g.enemy_dead or state != "paired":
				return
			c.duel.broken_t = 0.0
			state = "stuck"      # on one knee in what is left of it
			t = 0.0
			stuck_len = 1.1
			pry = -way * 0.01
			toppled = false}

## His side of it.
func _haul_body(x: float, run: float, haul: float, hit: float, where: Callable, facing: Callable, way: Vector3, s: float, _walled: bool) -> void:
	face = facing.call(x)
	_put(where.call(x))
	if x > run and _once("lift"):
		fb.turn("head", Vector3(30, 0, 0), 9.0)
		fb.turn("chest", Vector3(10, 0, 0), 5.0)
	if x > haul - 0.14 and _once("run"):
		_play("MxRun", true, 1.55, 0.2)
		fb.turn("chest", Vector3(-6, 0, 0), 9.0)
		fb.turn("head", Vector3(8, 0, 0), 9.0)
		pose.blade = (-face * 0.86 + face.cross(Vector3.UP) * 0.35 + Vector3.DOWN * 0.38).normalized()      # it drags behind him
		pose.blade_w = 1.0
		pose.grip("hand.L", Vector3.ZERO, 0.0)
	if x > haul and x < hit:      # an arm out for something to stop himself with
		pose.grip("hand.L", _feet() + face * 1.5 - face.cross(Vector3.UP) * 0.6 + Vector3.UP * (1.5 + 0.2 * sin(x * 21.0)), 0.75, 6.0)
	if x >= hit and _once("down"):
		_play("Stagger", true, 0.8, 0.16)
		pose.blade_w = 0.0
		pose.hips = Vector3(0, -0.12, 0.05)
		fb.turn("chest", Vector3(-6, 12 * s, 0), 24.0)
		fb.turn("head", Vector3(-12, 20 * s, 0), 30.0)
		pose.grip("hand.L", fb.on_floor(g, _feet() + way * 1.15 - way.cross(Vector3.UP) * 0.55) + Vector3.UP * 0.2, 1.0, 7.0)

func _into_masonry(w: Dictionary, way: Vector3) -> void:
	var c = g.combat
	var h: Vector3 = fb.at("head") + way * 0.35
	c.weigh("finisher", way)
	if not w.is_empty() and is_instance_valid(w["n"]):
		w["n"].burst(h, way, 0.8)
		c.sfx("wall_fall", h, 7.0)
	else:
		c.clash.upheave(h, 2.0, 7, Color("#a39a88"), 13.0, 0.5)
	c.fx.burst("stone", h, -way + Vector3.UP * 0.6, 2.4)
	c.fx.burst("dust", h, -way + Vector3.UP * 0.3, 2.2)
	c.fx.burst("flesh", h, -way + Vector3.UP * 0.5, 0.9)
	c.sfx("slam", h, 5.0, 0.9)
	c.sfx("hit_stone", h, 5.0, 0.7)
	c.sfx("breaker_pain", fb.at("head"), 5.0, 0.85)
	c.finisher.bare = true
	c.duel._finishing_blow()
	c.finisher.bare = false

# --- The end -------------------------------------------------------------------------------------------
## He is on one knee and will not stay there. Kael hooks the leg out from under him, goes up his back by the iron he wears,
## and drives the sword down behind the collar. He gets half up with Kael on him, and gets hold of his leg; Kael puts his
## weight on it. He goes over like a wall, with Kael riding him down. One view, start to end.
func kill_move() -> Dictionary:
	_enter_pair()
	var c = g.combat
	ending = true
	_turn_from = face
	face = _open_way()
	_turn_to = face
	var e_basis := Basis.looking_at(face, Vector3.UP)
	var o := _feet()
	var fw := face
	var rt := face.cross(Vector3.UP)
	var from: Vector3 = g.player.global_position + Vector3.DOWN * 0.9
	var rl: Vector3 = e_basis.inverse() * (from - o)
	var s: float = c.paired.open_side(o + Vector3.UP * 1.7, rt, 4.9, 1.0 if rl.x >= 0.0 else -1.0)
	var L := func(v: Vector3) -> Vector3: return o + rt * v.x + Vector3.UP * v.y - fw * v.z      # his own yard: x his right, z behind
	var cut_at := Vector3(s * 1.32, 0.0, -0.15)      # beside the bent leg, a sword's length off
	var foot_at := Vector3(s * 0.42, 0.0, 1.45)
	var side_l := signf(rl.x) if absf(rl.x) > 0.2 else s
	var bend: Vector3 = Vector3(s * 1.9, 0, -0.5) if side_l == s else Vector3(-s * 0.2, 0, -2.6)
	var r := clampf((from.distance_to(L.call(bend)) + bend.distance_to(cut_at)) / 7.5, 0.3, 0.75)
	var T := {"cut": r + 0.34, "go": r + 0.78, "up": r + 1.12, "top": r + 1.72, "in": r + 2.35, "rise": r + 2.62, "seize": r + 2.95, "push": r + 3.75, "limp": r + 4.05, "down": r + 4.95, "off": r + 5.35}
	T["end"] = T["down"] + Feel.HOLD_SHOT + 0.5
	var wound := func() -> Vector3:
		var b: Dictionary = fb.torso()
		return b["neck"] - (b["up"] as Vector3) * 0.10 + (b["back"] as Vector3) * 0.20
	var into := func() -> Vector3:      # down behind the collar bone, toward the heart
		var b: Dictionary = fb.torso()
		return (Vector3.DOWN * 0.72 - (b["up"] as Vector3) * 0.62 - (b["back"] as Vector3) * 0.16).normalized()
	var perch := func() -> Vector3:      # feet on the belt
		var b: Dictionary = fb.torso()
		return (b["hips"] as Vector3) + (b["back"] as Vector3) * lerpf(0.46, 0.24, _ease(T["limp"], T["down"], t)) + (b["up"] as Vector3) * 0.68
	var hilt_at := func(x: float) -> Vector3:
		var b: Dictionary = fb.torso()
		var out := lerpf(0.55, 1.34, _ease(T["top"] - 0.1, T["in"] - 0.14, x)) if x < T["in"] - 0.09 else lerpf(1.34, 0.62, clampf((x - T["in"] + 0.09) / 0.09, 0.0, 1.0))
		out -= 0.30 * _ease(T["push"] - 0.07, T["push"] + 0.02, x)
		out += 0.9 * _ease(T["down"] + 0.12, T["off"], x)
		var sway := (b["right"] as Vector3) * 0.07 * sin(x * 8.0) * _ease(T["rise"], T["rise"] + 0.2, x) * (1.0 - _ease(T["push"] - 0.1, T["push"], x))
		return (wound.call() as Vector3) - (into.call() as Vector3) * out + sway
	var land: Vector3 = Vector3(s * 1.75, 0.0, 0.1)
	return {"secs": T["end"], "in": 0.5, "out": 1.6,
		"feet": func(x: float) -> Transform3D:
			_kill_body(x, T, L, s, fw, rt)
			var cut_p: Vector3 = fb.on_floor(g, L.call(cut_at))
			var step_p: Vector3 = fb.on_floor(g, L.call(foot_at))
			if x < r:
				var k := smoothstep(0.0, 1.0, x / r) * 0.5 + 0.5 * x / r
				var p := Body.round_(from, L.call(bend), cut_p, k)
				var q := Body.round_(from, L.call(bend), cut_p, k + 0.05)
				return Body.stand(fb.on_floor(g, p), q - p if k < 0.8 else -rt * s, fw)
			if x < T["go"] - 0.12:
				return Body.stand(cut_p, -rt * s + fw * 0.2, fw)
			if x < T["up"]:
				var k: float = _ease(T["go"] - 0.12, T["up"], x)
				return Body.stand(fb.on_floor(g, Body.round_(cut_p, L.call(Vector3(s * 1.35, 0, 0.9)), step_p, k)), (step_p - cut_p).lerp(fw, _ease(0.35, 0.8, k)), fw)
			var pr: Vector3 = perch.call()
			if x < T["top"]:
				var k2: float = (x - T["up"]) / (T["top"] - T["up"])
				var two := (floorf(k2 * 2.0) + smoothstep(0.1, 0.9, k2 * 2.0 - floorf(k2 * 2.0))) * 0.5
				return Body.stand(step_p.lerp(pr, two), fw, fw)
			if x < T["down"] + 0.12:
				return Body.stand(pr, fw, fw)
			var k3: float = _ease(T["down"] + 0.12, T["off"], x)
			var l2: Vector3 = fb.on_floor(g, L.call(land + Vector3(0, 0, -1.1)))
			return Body.stand(pr.lerp(l2, k3) + Vector3.UP * sin(k3 * PI) * 0.10, fw.lerp(-rt * s, _ease(T["off"], T["off"] + 0.4, x)), fw),
		"body": func(x: float) -> Array:
			if x < r:
				return ["pair_run", "guard", "Sprint_Loop", fposmod(x * 1.05, 0.66), 1.0]
			if x < T["go"] - 0.12:      # a low cut with everything behind it
				return ["pair_hook", "attack", "Sword_Attack", lerpf(4.0, 20.0, _ease(r, T["cut"] + 0.12, x)) / 30.0, 1.0]
			if x < T["up"]:
				return ["pair_run2", "guard", "Sprint_Loop", fposmod(x * 1.05, 0.66), 1.0]
			if x < T["top"] - 0.1:
				return ["ladder", "guard", "Idle_Loop", 0.0, 1.0]
			if x < T["in"] - 0.09:
				return ["pair_lift", "guard", "Sword_Attack", lerpf(4.0, 8.6, _ease(T["top"] - 0.1, T["in"] - 0.15, x)) / 30.0, 1.0]
			if x < T["down"] + 0.12:
				return ["pair_lift", "guard", "Sword_Attack", lerpf(8.6, 11.4, clampf((x - T["in"] + 0.09) / 0.1, 0.0, 1.0)) / 30.0, 1.0]
			if x < T["off"] + 0.35:
				return ["pair_land", "step", "Jump_Land", (5.0 + (x - T["down"] - 0.12) * 28.0) / 30.0, 1.0]
			return ["pair_rest", "gesture", "Sword_Idle", fposmod(x, 1.6), 0.6],
		"limbs": func(x: float) -> Dictionary:
			if x < T["up"] - 0.12 or x > T["off"]:
				return {}
			var b: Dictionary = fb.torso()
			var up: Vector3 = b["up"]
			var bk: Vector3 = b["back"]
			var ri: Vector3 = b["right"]
			var pr: Vector3 = perch.call()
			var out := {"w": _ease(T["up"] - 0.12, T["up"] + 0.06, x) * (1.0 - _ease(T["off"] - 0.12, T["off"], x))}
			var k: float = clampf((x - T["up"]) / (T["top"] - T["up"]), 0.0, 1.0) * 2.0
			if x < T["top"] - 0.1:      # by the iron on his back: one hand and the other foot, then the other two
				out["hand_l"] = (b["hips"] as Vector3) + up * lerpf(0.55, 1.05, smoothstep(0.0, 0.8, k)) + bk * 0.52 - ri * 0.2
				out["hand_r"] = (b["hips"] as Vector3) + up * lerpf(0.45, 1.1, smoothstep(1.0, 1.8, k)) + bk * 0.52 + ri * 0.2
				out["foot_r"] = fb.on_floor(g, L.call(foot_at)).lerp(pr + ri * 0.2, smoothstep(0.0, 0.9, k)) + bk * 0.2 * sin(clampf(k, 0.0, 1.0) * PI)
				out["foot_l"] = fb.on_floor(g, L.call(foot_at)).lerp(pr - ri * 0.2, smoothstep(0.9, 1.9, k)) + bk * 0.2 * sin(clampf(k - 0.9, 0.0, 1.0) * PI)
				return out
			if x < T["down"] + 0.12:
				out["foot_l"] = pr - ri * 0.24 + up * 0.06
				out["foot_r"] = pr + ri * 0.24 - up * 0.10
			out["hand_r"] = hilt_at.call(x)
			out["blade"] = ((wound.call() as Vector3) - (hilt_at.call(x) as Vector3)).normalized() if x < T["off"] - 0.1 else (Vector3.DOWN * 0.7 + fw * 0.6).normalized()
			if x > T["in"] - 0.4 and x < T["down"] + 0.2:
				out["both"] = true
			return out,
		"tilt": func(x: float) -> Quaternion:
			var low := 0.38 * _ease(r, T["cut"] - 0.1, x) * (1.0 - _ease(T["cut"] + 0.1, T["go"], x))      # down to the knee he is cutting
			var on := _ease(T["up"], T["top"], x) * (1.0 - _ease(T["down"] + 0.05, T["off"], x))
			var up: Vector3 = fb.torso()["up"]
			var ang := atan2(up.dot(fw), up.y)
			return Quaternion(Vector3.RIGHT, -low - clampf(ang * 0.8, 0.12, 1.0) * on - 0.16 * _ease(T["push"] - 0.1, T["push"], x) * (1.0 - _ease(T["limp"], T["down"], x)) + 0.18 * _ease(T["rise"], T["seize"], x) * (1.0 - _ease(T["seize"], T["push"] - 0.1, x))),
		"beats": [
			[r, func(): c.sfx("kael_effort", g.player.global_position, 0.0)],
			[T["cut"] - 0.12, func(): c.sfx("swing_heavy", g.player.global_position, 1.0)],
			[T["cut"], func(): _hamstring(s, rt)],
			[T["up"], func():
				c.sfx("guard", g.player.global_position, -2.0, 0.8)
				c.sfx("breaker_effort", fb.at("head"), 2.0)
				fb.turn("chest", Vector3(-14, 14 * s, 0), 8.0)],
			[T["up"] + 0.34, func(): fb.turn("chest", Vector3(-10, -14 * s, 4 * s), 8.0)],
			[T["in"] - 0.18, func():
				c.sfx("kael_effort", g.player.global_position, 3.0, 0.88)
				c.sfx("swing_heavy", g.player.global_position, 2.0)],
			[T["in"], func(): _drive(wound.call(), into.call(), 1.0)],
			[T["seize"], func():
				c.sfx("breaker_roar", fb.at("head"), 4.0, 1.1)
				c.sfx("kael_pain", g.player.global_position, 0.0)],
			[T["push"], func(): _drive(wound.call(), into.call(), 1.6)],
			[T["limp"], func(): c.sfx("breaker_death", fb.at("head"), 5.0)],
			[T["down"], func(): _topples(fw)],
			[T["down"] + 0.16, func():
				c.sfx("flesh_tear", g.player.global_position, 2.0)
				c.fx.burst("flesh", wound.call(), Vector3.UP + rt * s * 0.6, 1.0)],
			[T["off"], func(): c.sfx("iron_step", g.player.global_position, -4.0, 1.4)]],
		"eye": func(x: float) -> Vector3:
			var v := Body.path([[0.0, Vector3(4.6, 1.5, -2.2)], [T["cut"], Vector3(4.3, 1.25, -2.4)], [T["up"], Vector3(4.4, 1.5, -1.5)], [T["top"], Vector3(4.2, 2.0, 0.1)], [T["in"], Vector3(3.9, 2.35, 1.0)], [T["push"], Vector3(3.7, 2.4, 0.7)],
				[T["down"], Vector3(4.7, 1.25, -1.6)], [T["end"], Vector3(4.9, 1.3, -1.7)]], x)
			return fb.on_floor(g, L.call(Vector3(v.x * s, 0, v.z))) + Vector3.UP * v.y,
		"look": func(x: float) -> Vector3:
			var v := Body.path([[0.0, Vector3(0.2, 1.3, 0)], [T["cut"], Vector3(0.3, 1.1, 0.1)], [T["top"], Vector3(0, 1.75, 0.4)], [T["in"], Vector3(0, 2.15, 0.1)], [T["push"], Vector3(0, 2.15, 0.0)],
				[T["down"], Vector3(0.2, 0.7, -0.9)], [T["end"], Vector3(0.4, 0.75, -0.9)]], x)
			return L.call(Vector3(v.x * s, v.y, v.z)),
		"fov": func(x: float) -> float: return 50.0 - 12.0 * _ease(T["up"], T["in"], x) + 11.0 * _ease(T["limp"], T["down"], x),
		"home": func() -> Vector2: return Vector2(atan2((rt * s).x, (rt * s).z), g.CAMERA_PITCH),
		"done": func():
			if g.enemy_dead or not is_instance_valid(g.enemy):
				return
			g._damage_enemy(g.enemy_health + 100.0, "FINISHING BLOW")}

## Which way he is to fall: as he kneels, if there is room; else round toward the man, or the middle of the yard.
var _turn_from := Vector3.FORWARD
var _turn_to := Vector3.FORWARD
func _open_way() -> Vector3:
	var o := _feet() + Vector3.UP * 1.1
	var best := face
	var most := -1.0
	var mine: Array[RID] = [g.player.get_rid(), g.enemy.get_rid()]
	for w in [face, _to_kael().normalized(), face.rotated(Vector3.UP, 0.8), face.rotated(Vector3.UP, -0.8), (Vector3(-48, o.y, -2) - o).normalized(), face.rotated(Vector3.UP, 1.7), face.rotated(Vector3.UP, -1.7)]:
		var d: Vector3 = (w * Vector3(1, 0, 1)).normalized()
		var room := 9.0
		for a_ in [-0.42, 0.0, 0.42]:
			var h: Dictionary = g._get_direct_space_state().intersect_ray(PhysicsRayQueryParameters3D.create(o, o + d.rotated(Vector3.UP, a_) * 5.0, 1 | 2 | 8, mine))
			room = minf(room, 5.0 if h.is_empty() else o.distance_to(h["position"]))
		if room >= 4.4:
			return d
		if room > most + 0.4:
			most = room
			best = d
	return best

func _kill_body(x: float, T: Dictionary, L: Callable, s: float, fw: Vector3, rt: Vector3) -> void:
	pose.planted = false
	face = _turn_from.slerp(_turn_to, _ease(0.0, T["cut"] - 0.1, x)).normalized() if _turn_from.dot(_turn_to) > -0.98 else _turn_to
	if _once("knee"):
		_play("Stagger", false, 0.7, 0.2)
		fb.turn("head", Vector3(16, 0, 0), 4.0)      # he watches him come
	# The leg that held him is swept back; both knees are down, one hand on the ground.
	var gone: float = _ease(T["cut"], T["cut"] + 0.3, x)
	var rise: float = _ease(T["rise"], T["seize"], x) * (1.0 - _ease(T["push"] + 0.05, T["limp"] + 0.1, x))
	var fall := pow(clampf((x - T["limp"]) / (T["down"] - T["limp"]), 0.0, 1.0), 2.0)
	pose.rate = 14.0
	pose.hips = Vector3(0.05 * sin(x * 7.0) * rise, -0.30 * gone + 0.34 * rise - 0.62 * fall, -0.10 * gone - 0.95 * fall)
	pose.lean = Vector3(14.0 * gone * (1.0 - fall) + 5.0 * rise - 62.0 * fall, 5.0 * s * sin(x * 5.0) * rise, 0.0)
	var h := lerpf(0.20, 0.16, fall)
	if gone > 0.0:
		pose.grip("foot.L", fb.on_floor(g, L.call(Vector3(-0.42, 0, lerpf(0.55, 0.85, gone) + 0.35 * fall))) + Vector3.UP * h, 1.0, 5.0)
		pose.grip("foot.R", fb.on_floor(g, L.call(Vector3(0.42, 0, lerpf(0.55, 0.85, gone) + 0.35 * fall))) + Vector3.UP * h, 1.0, 5.0)
		pose.grip("hand.R", fb.on_floor(g, L.call(Vector3(0.75, 0, -1.05 - 0.8 * fall))) + Vector3.UP * (0.25 + 0.5 * rise), 1.0, 5.0)
		pose.blade = (fw * 0.85 + rt * (-0.55 if s > 0.0 else 0.6) + Vector3.UP * (0.10 * rise - 0.04)).normalized()
		pose.blade_w = gone
	var seize: float = _ease(T["rise"] + 0.05, T["seize"], x) * (1.0 - _ease(T["push"] - 0.02, T["push"] + 0.12, x))
	if seize > 0.0:      # the man's leg, over his own shoulder
		pose.grip("hand.L", g.player.global_position + Vector3.DOWN * 0.30 - rt * 0.16, seize, 9.0)
	elif gone > 0.0:
		pose.grip("hand.L", fb.on_floor(g, L.call(Vector3(-0.7, 0, -0.95 - 0.7 * fall))) + Vector3.UP * 0.18, 1.0, 5.0)
	if x > T["rise"] and x < T["push"]:
		fb.turn("chest", Vector3(16 + 5 * sin(x * 9.0), 16 * sin(x * 6.3), 7 * sin(x * 7.7)), 12.0)
		fb.turn("head", Vector3(22, 20 * sin(x * 7.1), 0), 12.0)
	if x > T["limp"] and _once("limp"):
		fb.turn("chest", Vector3(-10, 0, 0), 4.0)
		fb.turn("head", Vector3(-8, 24 * s, 0), 4.0)
		fb.turn("spine", Vector3(-6, 0, 0), 4.0)

func _hamstring(s: float, rt: Vector3) -> void:
	var c = g.combat
	var p: Vector3 = fb.at("shin.R" if s > 0.0 else "shin.L")
	c.weigh("heavy", -rt * s)
	c.fx.burst("flesh", p, rt * s + Vector3.UP * 0.3, 1.4)
	c.sfx("hit_flesh", p, 4.0, 0.8)
	c.sfx("breaker_pain", fb.at("head"), 5.0)
	fb.turn("chest", Vector3(-16, -10 * s, 0), 16.0)
	fb.turn("head", Vector3(24, 0, 0), 16.0)
	if is_instance_valid(spears) and spears.visible:      # what was standing on his back goes with the jolt of it
		fb.shed(spears, "chest", -face * 0.6 - rt * s)
		c.sfx("hit_metal_heavy", fb.at("chest"), 2.0, 0.8)
		c.fx.burst("metal", fb.at("chest") - face * 0.5, Vector3.UP, 0.8)
	g.get_tree().create_timer(0.24, false).timeout.connect(func():
		c.sfx("body_fall", _pos(), 0.0, 1.3)
		c.fx.burst("dust", _feet() + face * 0.4, Vector3.UP, 1.8)
		g.cam_shake = maxf(g.cam_shake, 0.35))

func _drive(p: Vector3, d: Vector3, k: float) -> void:
	var c = g.combat
	c.weigh("heavy" if k < 1.5 else "finisher", d)
	fb.turn("chest", Vector3(18, 0, 0), 26.0)
	fb.turn("head", Vector3(34, 0, 0), 26.0)
	for i in 3:
		g.get_tree().create_timer(0.07 * i, false).timeout.connect(func(): c.fx.burst("flesh", _collar(), -d + Vector3.UP * 0.3, k * (1.0 - 0.25 * i)))
	c.sfx("hit_flesh", p, 5.0, 0.7)
	c.sfx("flesh_tear", p, 1.0, 0.9)
	c.sfx("breaker_stagger", fb.at("head"), 6.0, 1.0 if k < 1.5 else 0.8)
	_wet(0.18 if k < 1.5 else 0.34)

func _collar() -> Vector3:
	var b: Dictionary = fb.torso()
	return b["neck"] - (b["up"] as Vector3) * 0.10 + (b["back"] as Vector3) * 0.22

func _topples(fw: Vector3) -> void:
	var c = g.combat
	var p := _feet() + fw * 1.4
	c.weigh("finisher")
	c.hitstop(0.05)
	c.clash.upheave(p, 2.4, 6, Color("#a39a88"), 14.0, 0.5)
	for i in 5:
		var an := TAU * i / 5.0
		c.fx.burst("dust", p + Vector3(sin(an), 0.1, cos(an)) * 1.1, Vector3(sin(an), 0.5, cos(an)), 2.0)
	c.sfx("body_fall", p, 7.0)
	c.sfx("slam", p, 2.0, 0.8)
	if c.fx.gore != null and c.fx.Gore.on():
		c.fx.gore.pool(p + fw * 0.4, 1.7)
	if music != null:
		music.leave()
		music = null

## Blood on him, where there is a setting for it.
var _wet_m: ShaderMaterial
func _dress_wounds() -> void:
	_cut_spears()
	_wet_m = ShaderMaterial.new()
	_wet_m.shader = preload("res://assets/shaders/fx_bloodied.gdshader")
	_wet_m.set_shader_parameter("scale", 9.0)
	_wet_m.set_shader_parameter("dull", 0.5)
func _wet(k: float) -> void:
	if not g.combat.fx.Gore.on():
		return
	_wet_m.set_shader_parameter("amount", k)
	for m in _skins():
		m.material_overlay = _wet_m

## He stays where he fell, as he fell, and the ground takes him later.
func _lie() -> void:
	dead = true
	_unmark()
	_drop_torn()
	var at := body_root.global_transform
	body_root.get_parent().remove_child(body_root)
	g.world_root.add_child(body_root)
	body_root.global_transform = at
	_drop_trail()
	if rig is HitRig:
		rig.look = 0.0
		rig.aim = Vector3.INF
	if ap != null:
		ap.speed_scale = 0.0
	if music != null:
		music.leave()
		music = null
	var y0: float = body_root.position.y
	var held_ := {}
	for n in pose.hold:
		held_[n] = pose.hold[n][0]
	var p = pose
	var root := body_root
	var tw: Tween = root.create_tween()
	tw.tween_interval(9.0)
	tw.tween_method(func(y: float):
		root.position.y = y0 - y
		for n in held_:
			p.hold[n][0] = (held_[n] as Vector3) + Vector3.DOWN * y, 0.0, 2.2, 3.0)
	tw.tween_callback(root.queue_free)
