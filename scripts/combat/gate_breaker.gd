extends "res://scripts/combat/boss_base.gd"
## The Gate-Breaker: the siege beast that came through the Sanctuary's west wall and never went home.
## An optional fight in the west yard, open once the Sentinel has been laid to rest.
##  Phase 1: ram sweeps, a three-blow chain that can be deflected, the overhead slam, a stamp for
##           anyone hugging its legs, and stones thrown at anyone who runs.
##  Phase 2 (half health): it puts its head down. The charge must be stepped aside (or through); if it
##           meets a wall its stance breaks. It also throws three stones, and grabs.
## Gold star: block or parry. Red star: move.

const ROCK_TIME := 0.95
var charge_dir := Vector3.FORWARD
var charge_hit := false
var rocks: Array = []        # {"n", "from", "to", "t", "dur"}
var hold_t := -1.0
var walls_met := 0

func model_path() -> String: return "res://assets/characters/enemies/gate_breaker.glb"
func model_scale() -> float: return 1.2
func radius() -> float: return 1.05
func walk_speed() -> float: return 2.5
func events() -> Dictionary:
	return {        # Blender frame / 24
		"Sweep": [[0.958, "sweep_on"], [1.125, "sweep_off"]],
		"Combo": [[0.792, "c1_on"], [0.958, "c1_off"], [1.583, "c2_on"], [1.75, "c2_off"], [2.667, "c3_on"], [2.792, "c3_off"]],
		"Slam": [[1.25, "slam_on"], [1.375, "slam_off"]],
		"Stomp": [[0.958, "stomp_on"], [1.04, "stomp_off"]],
		"Throw": [[1.375, "release"]],
		"Grab": [[1.042, "grab_on"], [1.167, "grab_off"]],
	}
func attacks() -> Array:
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

func on_phase(_n: int) -> void:
	speed_mul = 1.14
	_say("The Gate-Breaker lowers its head. It remembers what walls are for.")

func start(at: Dictionary) -> void:
	if String(at["id"]) == "charge":
		super.start(at)
		_play("Stomp", true, 1.0)
		state = "paw"
		return
	super.start(at)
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
		"release":
			if state == "attack":
				var n := 3 if phase > 1 else 1
				for i in range(n):
					var lead: Vector3 = g.player.global_position + Vector3(g.player.velocity.x, 0.0, g.player.velocity.z) * 0.45 * float(i)
					if i == 2:
						lead += _to_kael().normalized().cross(Vector3.UP) * 2.4
					_throw(lead, ROCK_TIME + 0.28 * i)

func _quake(p: Vector3, r: float) -> void:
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
	n.global_position = from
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

func update(delta: float) -> void:
	_tick_rocks(delta)
	super.update(delta)

func tick_state(delta: float) -> bool:
	match state:
		"paw":       # head down, one foot raking: this is the moment to be somewhere else
			_turn(2.6 if t < 0.75 else 0.3, delta)
			_move(Vector3.ZERO, delta)
			if t > 1.05:
				state = "charge"
				t = 0.0
				charge_dir = face
				charge_hit = false
				_play("Charge", true, 1.15)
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
				_quake(_feet() + charge_dir * 1.2, 2.6)
				g.cam_shake = maxf(g.cam_shake, 0.7)
				_to_chase(1.5)
				g.combat.duel.add(90.0)
				if state == "chase":
					stagger_len = 1.9
					state = "stagger"
					_play("Stagger", true, 1.0, 0.1)
			elif t > 1.7 or t > 0.5 and _to_kael().dot(charge_dir) < -4.0:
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

func _check(i: int) -> void:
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
	if state == "hold":
		g.motion_lock = false
	return super.break_stance(secs)

func free_fx() -> void:
	if state == "hold":
		g.motion_lock = false
	for r in rocks:
		if is_instance_valid(r["n"]):
			r["n"].queue_free()
	rocks.clear()
