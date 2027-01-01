extends "res://scripts/combat/boss_scene.gd"
## The Astral Warden, over the Astral Crown. Kael wakes it himself, with a hand on its empty cradle.
## Model: sky_dragon_v3 (tools/blender/refit/warden.py). It fights at a dragon's size: Kael works round its
## forelegs and under its neck, and the tail and wings punish whoever stays at its flank.
##  I   The Sovereign (to 66%): bite, two claws, wing, tail, the rearing slam and a swept breath.
##  II  The Ascendant (to 30%): between bouts it takes the air. Dives down a marked line, or falling stars; then it must land.
##  III Celestial Fury: quicker, its blows run together, the slam throws two rings. The first dive of this phase
##      is one it cannot pull out of: it breaks on the floor, and that is the opening.
## It is meant to be learned: blows come in strings of different lengths, some are held back a beat, hacking at it
## too long or drinking in front of it is answered at once. A clean parry of a heavy blow ends the string.
## Its breath is a river of golden lightning, and what it spits from the air are bolts. Where a bolt fuses the floor it
## can leave a shard of star-glass. [F] takes it up, [F] again throws it: into an open
## mouth it goes off in the throat, which ends a breath, and brings the dragon down out of the air.
## The sky is its own: cloud closes over the Crown as the fight goes on, and from the second phase it calls the
## lightning down (storm.gd). A bolt can be caught on a shard in Kael's hand; a shard so charged brings it down
## whether its mouth is open or not.
## Gold star: block or parry. Red star: move. Rings run along the floor and can be jumped.

const C := Vector3(544, 128.1, -10)
const SIZE := 1.3
const SHIFT := 1.5            # the body is set back so that its forelegs stand on the hit target
const REACH := 26.0           # it lands inside this
const STAR := Color(0.45, 0.78, 1.0)
const GOLD := Color(1.0, 0.72, 0.26)      # its lightning

const Rig := preload("res://scripts/combat/dragon_rig.gd")
var colossal := true       # the camera stands back for it (kael_combat.gd)
var pts: Curve3D              # the way through the air
var at_len := 0.0
var way_len := 1.0
var pace := 20.0
var pitch := 0.0
var bank := 0.0
var next := ""                # what follows the flight
var passes := 0               # dives or volleys still to come before it lands
var air_cd := 16.0
var fell := false             # it has broken on the floor once
var rings: Array = []         # {"c", "r", "v", "max", "dmg", "hit"}
var stars: Array = []         # {"n", "from", "to", "t", "dur"}
var shards: Array = []        # lying on the floor: {"n", "t"}
var held_shard: Node3D        # the one in his hand
var thrown_shard := {}        # {"n", "t", "from"}
var shard_n := 0
var shard_log := {"taken": 0, "mouth": 0, "hide": 0}
var storm                     # storm.gd
var sheet: Array = []         # bolts still to be marked in this call: {"t", "p" or null}
var charged := false
var owed := false             # each of the last two phases calls the lightning at least once
var arc_t := 0.0
var crackle := 0.0
var shock_t := 0.0
var beam := Vector3.FORWARD   # where the breath points; it hunts him, slower than he can run
var gather := 0.0
var line: Array = []          # the marked dive: [from, to]
var dove := false
var volley := 0.0
var chain: Array = []
var flame: Node3D
var flame_on := false
var flame_hit := 0.0
var glow: OmniLight3D
var sk: Skeleton3D
var jaw := -1
var skull := -1
var shapes: Array = []
var hind: CollisionShape3D
var log_air: Array = []
var puff_t := 0.0
var strung := 0               # blows thrown in this string
var greed := 0.0              # how long Kael has been hacking at it without a pause
var since_breath := 0.0         # seconds; it does not go long without it
var forced := ""              # the answer to that
var drinks := -1
var leap := 0.0               # the pounce: ground still to cover
var leap_h := 2.4             # and how high it goes
var rain := 2.0
func _install_rig() -> void: pass      # its own (dragon_rig.gd)
func _install_feel() -> void: pass     # its own (_feel_in), once there is a skeleton to ask
func _tick_body(delta: float) -> void:
	if feel:
		fb.tick(delta)
		_cue(delta)
var turning := 0.0
var skins: Array = []         # its materials: parts of it that come between the lens and Kael thin out
var arena: Node = null        # the Crown itself (locations/arena.gd): it wakes as the fight goes on
var doomed := false           # out of strength; it falls as soon as its feet are on the floor
var ending := false           # down, and waiting for the last blow
var yoke: Node3D              # the ring of the Crown that comes down on its neck at the end
var under := 0.0              # how long Kael has been safe under the breath

func model_path() -> String: return "res://assets/characters/cast/sky_dragon_v3.glb"
func model_scale() -> float: return SIZE
func radius() -> float: return 2.0
func walk_speed() -> float: return 4.6
func hold_chance() -> float: return [0.2, 0.38, 0.45][phase - 1]
## A phase never turns while it is off the ground: its shapes are off, and a roar there would drop it through the floor.
func phase_at() -> Array: return [] if _airborne() or state in ["rise", "land", "hold", "paired", "haul", "climb"] else [0.66, 0.30]
func events() -> Dictionary:
	return {
		"Bite": [[0.76, "bite_on"], [0.95, "bite_off"]],
		"Claw": [[0.68, "l1_on"], [0.86, "l1_off"], [1.21, "l2_on"], [1.39, "l2_off"]],
		"Slam": [[1.18, "slam_on"], [1.3, "slam_off"]],
		"TailSweep": [[0.98, "tail_on"], [1.3, "tail_off"]],
		"WingStrike": [[0.84, "wing_on"], [1.04, "wing_off"]],
		"Gust": [[0.74, "g1_on"], [0.86, "g1_off"], [1.34, "g2_on"], [1.46, "g2_off"]],
		"Breath": [[0.2, "inhale"], [1.12, "fire_on"], [2.85, "fire_off"]],
	}
func attacks() -> Array:
	var m := 3.0 if gait != null else 0.0      # it stands further off him now, head between them, and lunges in
	return [
		{"id": "bite", "clip": "Bite", "min": 1.5, "max": 7.4 + m * 0.7, "weight": 1.2, "cool": 0.7, "step": 1.6, "turn": 1.5,
			"strikes": [{"on": "bite_on", "off": "bite_off", "zone": [1.2, 7.6, 1.5], "dmg": 34.0, "heavy": true}]},
		{"id": "pounce", "clip": "Slam", "min": 7.5 + m * 0.5, "max": 20.0, "weight": 1.8, "cool": 0.8, "cd": 5.0, "turn": 1.1,
			"strikes": [{"on": "slam_on", "off": "slam_off", "zone": [-1.0, 6.6, 3.0], "dmg": 40.0, "heavy": true, "red": true, "laid": true}]},
		{"id": "claw", "clip": "Claw", "min": 0.0, "max": 5.6 + m, "weight": 1.3, "cool": 0.75, "step": 1.2, "turn": 1.4,
			"strikes": [{"on": "l1_on", "off": "l1_off", "zone": [-0.6, 5.4, 3.0], "dmg": 22.0}, {"on": "l2_on", "off": "l2_off", "zone": [-0.6, 5.4, 3.0], "dmg": 26.0, "heavy": true}]},
		{"id": "wing", "clip": "WingStrike", "min": 0.0, "max": 7.5 + m * 0.5, "weight": 0.8, "cool": 0.8, "cd": 6.0, "turn": 0.9,
			"strikes": [{"on": "wing_on", "off": "wing_off", "zone": [-3.0, 6.0, 7.5], "side": 1.0, "dmg": 30.0, "heavy": true}]},
		{"id": "gust", "clip": "Gust", "min": 0.0, "max": 9.0, "weight": 0.8, "cool": 1.3, "cd": 11.0, "turn": 0.8,
			"strikes": [{"on": "g1_on", "off": "g1_off", "ring": 8.5, "dmg": 16.0, "push": 9.0}, {"on": "g2_on", "off": "g2_off", "ring": 10.0, "dmg": 26.0, "heavy": true, "push": 11.0}]},
		{"id": "slam", "clip": "Slam", "min": 0.0, "max": 8.0 + m * 0.4, "weight": 0.9, "cool": 1.1, "cd": 6.0, "step": 1.0, "turn": 1.0,
			"strikes": [{"on": "slam_on", "off": "slam_off", "zone": [0.0, 6.6, 2.7], "dmg": 44.0, "heavy": true, "red": true}]},
		{"id": "breath", "clip": "Breath", "min": 7.0, "max": 30.0, "weight": 4.0, "cool": 1.0, "cd": 8.0, "turn": 1.5, "red": true, "strikes": []},
		{"id": "storm", "clip": "Roar", "min": 0.0, "max": 40.0, "weight": 0.0 if phase == 1 else 1.3, "cool": 0.7, "cd": 15.0 if phase == 2 else 11.0, "turn": 0.5, "red": true, "strikes": []},
		{"id": "tail", "clip": "TailSweep", "min": 0.0, "max": 0.0, "weight": 0.0, "cool": 1.0, "cd": 4.5, "turn": 0.0, "speed": 1.05,
			"strikes": [{"on": "tail_on", "off": "tail_off", "zone": [-13.0, 0.6, 9.5], "dmg": 30.0, "heavy": true}]},
	]

func setup(game, visual: Node3D) -> bool:
	if not super.setup(game, visual):
		return false
	model.position.z += SHIFT
	for c in ["Fly", "Glide", "Hover", "Dive"]:
		if has_clip(c):
			ap.get_animation(c).loop_mode = Animation.LOOP_LINEAR
	for m in model.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).extra_cull_margin = 16.0
	sk = model.find_children("*", "Skeleton3D", true, false)[0]
	for i in sk.get_bone_count():
		var n := sk.get_bone_name(i)
		if n.contains("neck") and n.contains("004"):
			skull = i
		elif n.contains("Bone") and n.contains("002"):
			jaw = i
	rig = Rig.new()
	sk.add_child(rig)
	settling = preload("res://scripts/combat/pose_settle.gd").give(sk, fb)
	rig.setup(sk, ap)
	arena = g.get_tree().get_first_node_in_group("astral_crown")
	if feel:
		_feel_in()
	_wake_arena(0.12)
	for m in model.find_children("*", "MeshInstance3D", true, false):
		for i in (m as MeshInstance3D).mesh.get_surface_count():
			var s0 := (m as MeshInstance3D).get_active_material(i) as StandardMaterial3D
			if s0 == null:
				continue
			s0 = s0.duplicate()
			if s0.resource_name.contains("hide"):
				s0.normal_scale = 1.15
				s0.metallic_specular = 0.42
				s0.emission_energy_multiplier *= 0.7
			(m as MeshInstance3D).set_surface_override_material(i, s0)
			skins.append(s0)
	for c in g.enemy.get_children():
		if c is CollisionShape3D:
			shapes.append(c)
	hind = CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 1.6
	cap.height = 4.0
	hind.shape = cap
	g.enemy.add_child(hind)
	shapes.append(hind)
	storm = preload("res://scripts/combat/storm.gd").new()
	storm.setup(g, self)
	_make_flame()
	glow = OmniLight3D.new()
	glow.light_color = STAR
	glow.light_energy = 1.2
	glow.omni_range = 16.0
	glow.position = Vector3(0.0, 5.0, -2.5)
	body_root.add_child(glow)
	# It comes in from wherever it was keeping its rounds.
	var from := C + Vector3(60, 46, 0)
	for d in g.get_tree().get_nodes_in_group("sky_dragon"):
		if (d as Node3D).visible:
			from = (d as Node3D).global_position
	var k: Vector3 = g.player.global_position
	var to: Vector3 = _landing(k)
	var over := (to - k).normalized()
	_solid(false)
	if feel:
		_come(k, to, over)
		return true
	_fly([from, k - over * 34.0 + Vector3.UP * 20.0, k + Vector3.UP * 11.0, to + over * 10.0 + Vector3.UP * 15.0, to + Vector3.UP * 5.0, to], 27.0, "enter")
	state = "air"
	_say("It has not been called in an age. It comes.")
	return true

# --- Ground and air --------------------------------------------------------------------------------
func _solid(on: bool) -> void:
	for s in shapes:
		(s as CollisionShape3D).set_deferred("disabled", not on)

func aloft() -> bool: return _airborne() or state == "rise"

func head_point() -> Vector3: return rig.head if rig != null else _feet() + Vector3.UP * 8.0

func _wake_arena(p: float) -> void:
	if is_instance_valid(arena):
		arena.wake(p)

func _airborne() -> bool: return state in ["air", "volley", "mark"]

func _in_ring(p: Vector3, r := REACH) -> Vector3:
	var f := Vector3(p.x - C.x, 0.0, p.z - C.z)
	return C + f.limit_length(r)

## A place to come down: across the floor from Kael, never on him.
func _landing(k: Vector3) -> Vector3:
	var f := Vector3(C.x - k.x, 0.0, C.z - k.z)
	f = f.normalized() if f.length() > 4.0 else -_to_kael().normalized() if _to_kael().length() > 1.0 else Vector3.FORWARD
	return _in_ring(k + f * 13.0, 19.0)

func _fly(points: Array, speed: float, then: String) -> void:
	pts = Curve3D.new()
	for i in points.size():
		var p0: Vector3 = points[maxi(i - 1, 0)]
		var p1: Vector3 = points[mini(i + 1, points.size() - 1)]
		pts.add_point(points[i], (p0 - p1) / 6.0, (p1 - p0) / 6.0)
	at_len = 0.0
	way_len = maxf(pts.get_baked_length(), 0.1)
	pace = speed
	next = then
	state = "air"
	t = 0.0

func _set_feet(p: Vector3) -> void:
	g.enemy.global_position = p + Vector3.UP * HALF
	g.enemy.velocity = Vector3.ZERO

func _take_off() -> void:
	_stop_attack()
	chain.clear()
	state = "rise"
	t = 0.0
	_play("TakeOff", true, 1.15 if not feel else 1.45)
	air_cd = 30.0 if phase == 2 else 27.0      # counted from here: the floor is where it is fought
	passes = 2 if phase == 2 else 3
	if phase == 3 and not fell:
		passes = 1
	elif feel:
		passes = 2
	if feel:
		g.combat.sfx("wing_beat", _pos(), 3.0, 0.8)
		g.combat.kick_cape(_to_kael().normalized() * 9.0)
	if not feel and not log_air.has("rise"):
		# The first time it leaves the ground: from behind Kael's shoulder, low, looking up at the whole spread of it.
		var k: Vector3 = g.player.global_position
		var back := -_to_kael().normalized() * -1.0
		var sidew := back.cross(Vector3.UP)
		g.combat.giant.shot(2.6, func(x: float): return k + back * lerpf(5.0, 7.0, x) + sidew * 2.4 + Vector3.UP * lerpf(-0.1, 0.4, x),
			func(_x: float): return head_point().lerp(_pos() + Vector3.UP * 3.0, 0.45), {"hold": false, "fov": 72.0, "in": 0.5, "out": 0.9})
	log_air.append("rise")

func _come_down() -> void:
	var to := _landing(g.player.global_position)
	var p := _feet()
	_fly([p, p.lerp(to, 0.5) + Vector3.UP * 6.0, to + (p - to).normalized() * 6.0 + Vector3.UP * 5.0, to], 21.0, "land")

## Round to one side of Kael, then a line through him, marked on the floor before it comes.
func _line_up() -> void:
	var k: Vector3 = g.player.global_position
	var side := Vector3(_feet().x - k.x, 0.0, _feet().z - k.z)
	side = side.normalized() if side.length() > 2.0 else Vector3.RIGHT
	side = side.rotated(Vector3.UP, randf_range(-0.7, 0.7))
	var a0 := k + side * 32.0 + Vector3.UP * 15.0
	var p := _feet()
	if feel:      # straight to where it is going, by one turn
		var stars_: bool = passes < 2      # late in the fight it comes down on him first
		a0 = _in_ring(k + side * 15.0, 24.0) + Vector3.UP * 5.5 if stars_ else k + side * 25.0 + Vector3.UP * 11.0
		var over_ := (p + a0) * 0.5 + side.cross(Vector3.UP) * (9.0 if randf() < 0.5 else -9.0)
		_fly([p, Vector3(over_.x, C.y + 13.0, over_.z), a0], 30.0, "mark")
		volley = 0.35
		return
	# It wheels round him first, wing down, and comes out of the turn where the line begins.
	var way := [p]
	var hand := 1.0 if randf() < 0.5 else -1.0
	var a1 := atan2(a0.x - k.x, a0.z - k.z)
	for i in range(2):
		var an := a1 - hand * (1.3 - 0.65 * i)
		way.append(Vector3(k.x + sin(an) * 28.0, C.y + 12.0 + i, k.z + cos(an) * 28.0))
	way.append(a0)
	_fly(way, 34.0, "mark")
	volley = 0.5

func _mark() -> void:
	var k: Vector3 = _in_ring(g.player.global_position + Vector3(g.player.velocity.x, 0.0, g.player.velocity.z) * 0.25)
	var d := Vector3(k.x - _feet().x, 0.0, k.z - _feet().z).normalized()
	line = [k - d * 12.0, k + d * 12.0]
	face = d
	dove = false
	state = "mark"
	t = 0.0
	_play("Hover", false, 1.0, 0.3)
	var wait := 0.8 if phase == 2 else 0.6
	if feel:
		lay(k, 6.6, 34.0, true, wait + 1.0, false, atan2(-d.x, -d.z))
		g.combat.sfx("tell_red", g.player.global_position, -2.0, 0.8)
		g.combat.sfx("warden_effort", head_point(), 5.0, 0.9)
		return
	for i in range(7):
		var p := k + d * (-15.0 + 5.0 * i)
		if Vector2(p.x - C.x, p.z - C.z).length() < 30.0:
			g.combat.fx.danger_disc(p, 2.9, wait + 0.9 + 0.09 * i, true)
	g.combat.fx.star(_feet() + Vector3.UP * 4.0, Color(1.0, 0.25, 0.12), 5.0, 0.6)
	g.combat.sfx("tell_red", g.player.global_position, -2.0, 0.8)
	g.combat.sfx(_voice(), g.player.global_position + Vector3.UP * 6.0, -4.0, 0.75)

func _dive() -> void:
	var d: Vector3 = (line[1] - line[0]).normalized()
	var crash := phase == 3 and not fell
	if crash:
		_fly([_feet(), line[0] - d * 14.0 + Vector3.UP * 11.0, line[0] + Vector3.UP * 2.2, _in_ring(line[0].lerp(line[1], 0.62), 23.0)], 40.0, "crash")
	else:
		_fly([_feet(), line[0] - d * 14.0 + Vector3.UP * 11.0, line[0] + Vector3.UP * 0.4, line[1] + Vector3.UP * 0.4, line[1] + d * 16.0 + Vector3.UP * 13.0, line[1] + d * 34.0 + Vector3.UP * 24.0], 38.0, "after")
	log_air.append("dive")
	_play("Dive", true, 1.0, 0.25)

func _volley() -> void:
	state = "volley"
	t = 0.0
	volley = 0.0
	face = _to_kael().normalized()
	_play("HoverBreath", true, 1.0 if not feel else 0.9, 0.3)
	if feel and not log_air.has("stars"):
		_say("Its chain is hanging. Take hold of it.  [F]")
	log_air.append("stars")

func _arrived() -> void:
	match next:
		"enter", "land":
			state = "land"
			t = 0.0
			_set_feet(_in_ring(_feet()))
			_play("Land", true, 1.35, 0.15)
			if feel:
				if next == "enter":
					shard_n = -1
			elif next == "enter":
				var at := _feet()
				for an in [0.9, -1.1]:      # its coming shakes the first ones down
					_star_at(_in_ring(at + face.rotated(Vector3.UP, an) * 12.0, 22.0), 1.6 + absf(an), true)
				shard_n = -1
				var f := face
				var sd := f.cross(Vector3.UP)
				g.combat.giant.shot(3.9, func(x: float): return at + f * lerpf(9.0, 12.5, x) + sd * lerpf(8.0, 4.0, x) + Vector3.UP * lerpf(1.3, 2.4, x),
					func(_x: float): return head_point() + Vector3.DOWN * 1.2, {"fov": 60.0, "in": 0.4, "out": 0.9})
		"mark":
			if (passes < 2 if feel else passes % 2 == 0 and (phase == 2 or fell)):
				_volley()
			else:
				_mark()
		"after":
			passes -= 1
			if phase == 3:      # what it shook loose comes down along the line it flew
				for i in range(6):
					storm.mark(_in_ring((line[0] as Vector3).lerp(line[1], (i + 0.5) / 6.0), 29.0), 0.85 + 0.12 * i)
			if passes > 0:
				_line_up()
			else:
				_come_down()
		"crash":
			fell = true
			passes = 0
			_set_feet(_in_ring(_feet()))
			_solid(true)
			if feel:
				_broke()
				return
			_boom(_feet() - face * -2.0, 5.0)
			_shock(_feet(), 14.0, 18.0)
			g.combat.clash.upheave(_feet(), 11.0, 26, Color("#7d8696"))
			g.cam_shake = maxf(g.cam_shake, 1.4)
			g.combat.hitstop(0.09)
			state = "stagger"
			t = 0.0
			stagger_len = 5.0
			air_cd = 22.0
			_play("Stagger", true, 1.0, 0.12)
			_say("It could not pull out of the dive. Now!")
			log_air.append("crash")

func _air(delta: float) -> void:
	at_len += pace * delta
	if next in ["land", "enter"]:      # it brakes on its wings over the last of it
		pace = lerpf(pace, 12.0 if way_len - at_len < 12.0 else pace, 1.0 - exp(-delta * 3.0))
	if next == "mark" and phase > 1 and at_len > way_len * 0.25 and not g.player_dead:
		volley -= delta
		if volley <= 0.0:
			volley = 0.5 if phase == 2 else 0.34
			_star_at(_in_ring(g.player.global_position + Vector3(g.player.velocity.x, 0.0, g.player.velocity.z) * randf_range(0.3, 0.9), 29.0), 1.15)
	var p := pts.sample_baked(minf(at_len, way_len), true)
	var q := pts.sample_baked(minf(at_len + 2.5, way_len), true)
	var was := _feet()
	_set_feet(p)
	var d := q - p if (q - p).length() > 0.3 else p - was
	var flat := Vector3(d.x, 0.0, d.z)
	if flat.length() > 0.05:
		var turn := wrapf(atan2(-flat.x, -flat.z) - atan2(-face.x, -face.z), -PI, PI)
		var yaw := atan2(-face.x, -face.z) + turn * (1.0 - exp(-delta * 6.0))
		face = Vector3(-sin(yaw), 0.0, -cos(yaw))
		bank = lerpf(bank, clampf(turn * 1.3, -0.7, 0.7), 1.0 - exp(-delta * 3.0))
		if next not in ["after", "crash"]:
			pitch = lerpf(pitch, clampf(atan2(d.y, flat.length()) * 0.6, -0.5, 0.5), 1.0 - exp(-delta * 4.0))
			if next in ["land", "enter"] and way_len - at_len < 9.0:
				_play("Hover", false, 1.25, 0.3)
			else:
				_play("Glide" if (d.y < -0.35 or absf(bank) > 0.3) and way_len - at_len > 12.0 else "Fly", false, 1.25, 0.35)
		else:
			pitch = lerpf(pitch, clampf(atan2(d.y, flat.length()) * 0.75 + 0.15, -0.7, 0.6), 1.0 - exp(-delta * 7.0))
			if next == "after" and dove and d.y > 0.5:
				_play("Fly", false, 1.3, 0.3)
	if next in ["after", "crash"] and not dove:
		var k: Vector3 = g.player.global_position
		var low: bool = _feet().y - (k.y - 0.9) < 2.6
		if low and Vector2(k.x - p.x, k.z - p.z).length() < 3.2 and not g.player_dead:
			var res: String = g.boss_blow(46.0 * hit_scale, face, {"heavy": true, "unblockable": true})
			event_log.append(["dive:" + res, "strike", state, t])
			if res != "none":
				dove = true
			if res == "hit":
				g.push_vel += face * 11.0
		if low:
			puff_t += delta
			if puff_t > 0.09:
				puff_t = 0.0
				g.combat.fx.burst("dust", Vector3(p.x, C.y, p.z), -face + Vector3.UP * 0.5, 1.6)
				g.combat.cam_kick += Vector3.DOWN * 0.02
	if at_len >= way_len:
		_arrived()

# --- Blows on the ground ----------------------------------------------------------------------------
func in_zone(s: Dictionary) -> bool:
	if s.has("side"):      # the wing comes round from its right
		if _to_kael().dot(face.cross(Vector3.UP)) < -2.4:
			return false
	return super.in_zone(s)

func _check(i: int) -> void:
	var had := struck.has(i)
	var attack_was := a
	var a_id: String = a.get("id", "")
	super._check(i)
	if g.last_blow == "parried" and state in ["recover", "flinch"]:
		chain.clear()          # its string is broken: Kael's turn
	if not had and struck.has(i) and g.last_blow == "hit" and not bool(((attack_was["strikes"] as Array)[i] as Dictionary).get("heavy", false)):
		g.player_iframes = minf(g.player_iframes, 0.3)      # the second claw does not wait for him
	if not had and struck.has(i) and state == "attack":
		var s: Dictionary = (a["strikes"] as Array)[i]
		if g.last_blow == "hit" and not g.player_dead and seize_cd <= 0.0 and a_id in ["bite", "tail"] and not doomed and _hp() > 0.05:
			_seize("jaws" if a_id == "bite" else "tail")
		elif g.last_blow == "hit" and not g.player_dead:
			_send_flying(a_id, i)
		elif s.has("push") and g.last_blow == "blocked":
			g.push_vel += _to_kael().normalized() * float(s["push"])

## A thing this size does not nudge him. Each limb sends him the way it was travelling: [metres, height, side].
const FLING := {"claw": [6.5, 4.6, 0.8], "bite": [8.0, 5.0, 0.0], "wing": [12.0, 6.2, -1.6], "tail": [12.0, 5.4, 1.4], "slam": [10.0, 6.6, 0.0], "pounce": [10.0, 6.6, 0.0], "gust": [11.0, 6.0, 0.0]}
func _send_flying(id: String, i: int) -> void:
	if not FLING.has(id):
		return
	var f: Array = FLING[id]
	var away := _to_kael()
	away = away.normalized() if away.length() > 0.4 else face
	var side: float = float(f[2]) * (-1.0 if id == "claw" and i == 1 else 1.0)
	var dir := (away + face.cross(Vector3.UP) * side * 0.6).normalized()
	if id in ["wing", "gust", "tail"] and since_breath > 12.0:      # he is out in the open: now it breathes
		chain.clear()
		forced = "breath"
	g.combat.clash.hurl(dir, float(f[0]) * (0.6 if id == "claw" and i == 0 else 1.0), float(f[1]))
	g.combat.fx.burst("dust", g.player.global_position, dir, 1.8)
	g.cam_shake = maxf(g.cam_shake, 0.7)
	g.combat.hitstop(0.08)
	if feel:
		return
	g.combat.fx.slash_flare(g.player.global_position, randf() * 90.0, 2.4, Color(1.0, 0.8, 0.45))
	storm.bolt(g.player.global_position + Vector3.UP * 1.2, g.player.global_position + dir * 2.0 + Vector3.DOWN * 0.8, 0.1, 0.25, false, 2, 0.12)

# --- Held -------------------------------------------------------------------------------------------
## Caught unguarded by the bite or by the tail, he is not only hit: it keeps him. [LMB] again and again to get out.
var seize_cd := 0.0
var hold_by := ""

func _seize(by: String) -> void:
	_stop_attack()
	chain.clear()
	sheet.clear()
	seize_cd = 13.0
	hold_by = by
	state = "hold"
	t = 0.0
	var where := func() -> Vector3:
		if by == "jaws":
			return rig.mouth + Vector3.DOWN * 0.35
		return rig.tail_tip + Vector3.UP * 0.2
	g.combat.clash.seize(self, where)
	_play("Roar" if by == "jaws" else "Idle", true, 1.0, 0.25)
	g.combat.sfx("roar" if not feel else "warden_effort", _pos(), 0.0 if not feel else 4.0, 1.1)
	g.combat.hitstop(0.10)
	if not feel:
		_say("It has him. Fight out of its jaws!  [LMB]" if by == "jaws" else "Its tail closes on him. Break free!  [LMB]")
	var f := face
	var side := f.cross(Vector3.UP) * (1.0 if randf() < 0.5 else -1.0)
	g.combat.giant.shot(3.6, func(x: float):
			var k: Vector3 = g.player.global_position
			var o := (k - _pos()) * Vector3(1, 0, 1)
			o = o.normalized() if o.length() > 0.5 else f
			var e := k + side * lerpf(6.5, 5.2, x) + o * 3.2 + Vector3.UP * -0.6
			return Vector3(e.x, maxf(e.y, C.y + 1.0), e.z),
		func(_x: float): return g.player.global_position + Vector3.UP * 0.2, {"fov": 58.0, "in": 0.35, "out": 0.5})

func _tick_hold(delta: float) -> void:
	_move(Vector3.ZERO, delta)
	arc_t -= delta
	if arc_t <= 0.0:
		arc_t = 0.09
		var k: Vector3 = g.player.global_position
		storm.bolt(k + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)), k + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)), 0.05, 0.12)
	if t > 6.0:      # never longer, whatever happens to the grip
		_to_chase(0.5)

## clash.gd: the struggle is over.
func let_go(won: bool) -> void:
	g.combat.giant.stop()
	var k: Vector3 = g.player.global_position
	var out := (k - _pos()) * Vector3(1, 0, 1)
	out = out.normalized() if out.length() > 0.5 else face
	var ground := _in_ring(k + out * 1.5, 27.0)
	g.player.global_position = Vector3(ground.x, C.y + 1.0, ground.z)
	g.player_iframes = 0.0
	if won:      # a blade in the gum, or in the soft of the tail
		g.player_iframes = 0.8
		g.combat.clash.hurl(out, 3.0, 2.0)
		if feel:
			_bleed_at(k, out, 2.0)
			g.combat.sfx("flesh_tear", k, 4.0, 0.8)
			g.combat.sfx("warden_pain", head_point(), 4.0)
			rig.jolt("nod", 9.0)
		else:
			g.combat.fx.slash_flare(k, 30.0, 3.0, Color(1.0, 0.9, 0.6))
			g.combat.fx.burst("frost", k, out, 2.4)
			g.combat.sfx("parry", k, 3.0, 0.8)
		g._damage_enemy(60.0, "BROKE FREE")
		g.combat.duel.add(70.0)
		_to_chase(1.3)
		_play("Hurt", true, 1.0, 0.1)
	else:
		if hold_by == "tail":      # over its back and down
			_boom(ground, 3.4)
			_quake(ground, 7.0)
		var res: String = g.boss_blow(26.0 * hit_scale, out, {"heavy": true, "unblockable": true})
		event_log.append(["hold:" + res, "strike", state, t])
		if not g.player_dead:
			g.combat.clash.hurl(out, 13.0, 6.5)
		_to_chase(0.9)
	g.player.global_position.y = C.y + (1.4 if hold_by == "tail" and not won else 2.4)

## The ground takes the blow and passes it on: slabs thrown up behind the wave, current along its crest, a long shudder.
var quake_t := 0.0
func _quake(p: Vector3, far := 12.0) -> void:
	quake_t = 1.3
	g.combat.clash.upheave(p, far, 18, Color("#7d8696"), 13.0)
	for i in 5:
		var an := TAU * i / 5.0 + randf_range(-0.3, 0.3)
		var d := Vector3(sin(an), 0.0, cos(an))
		storm.bolt(p + Vector3.UP * 0.15, p + d * far * 0.8 + Vector3.UP * 0.15, 0.16, 0.5, false, 2, 0.08)
	g.combat.sfx("slam", p, 4.0, 0.42)

func start(at: Dictionary) -> void:
	super.start(at)
	strung += 1
	var clip := String(at["clip"])
	var wind := -1.0
	for s in at.get("strikes", []):
		wind = _event_time(clip, String(s["on"]))
		break
	if feel:
		_begin(at)
		return
	match String(at["id"]):
		"pounce":
			var d := _to_kael()
			leap = maxf(0.0, d.length() - 3.4)
			face = d.normalized()
			g.combat.fx.danger_disc(_feet() + d, 3.6, wind / speed_mul + held, true)
			g.combat.sfx(_voice(), _pos(), -6.0, 1.2)
		"slam":
			g.combat.fx.danger_disc(_feet() + face * 3.6, 3.2, wind / speed_mul + held, true)
		"storm":
			_call_storm()
		"gust":
			if not log_air.has("wings"):
				_say("Its wings fill with lightning.")
			log_air.append("wings")
			g.combat.fx.danger_disc(_feet(), 9.0, wind / speed_mul + held, false)
		"tail":
			g.combat.fx.danger_disc(_feet() - face * 5.0, 7.5, wind / speed_mul + held, false)

func on_event(ev: String) -> void:
	match ev:
		"slam_on":
			var p := _feet() + face * 3.4
			_boom(p, 3.4)
			_shock(p, 22.0, 18.0)
			_quake(p)
			if phase == 3:
				g.get_tree().create_timer(0.55, false).timeout.connect(func():
					if not dead and state in ["attack", "chase"]:
						_shock(p, 22.0, 18.0))
		"bite_on":
			g.combat.sfx("swing_heavy", _pos(), 1.0, 0.7)
		"l1_on", "l2_on", "wing_on", "tail_on":
			if ev == "wing_on":
				for q in 5:
					var w0 := _feet() + face.rotated(Vector3.UP, 0.5 - q * 0.42) * 6.5
					storm.bolt(_wing(1.0, 0.9), w0 + Vector3.UP * 0.15, 0.22, 0.26, q == 2, 2, 0.08)
				_flash(0.6)
			g.combat.sfx("swing_heavy", _pos(), 2.0, 0.6)
			g.combat.fx.burst("dust", _feet() + (face * 3.0 if ev != "tail_on" else -face * 6.0), Vector3.UP, 1.8)
		"g1_on", "g2_on":
			_wing_bolts(ev == "g2_on")
			g.combat.sfx("swing_heavy", _pos(), 3.0, 0.45)
			for q in range(5):
				var d := face.rotated(Vector3.UP, (q - 2) * 0.5)
				g.combat.fx.burst("dust", _feet() + d * 4.5, d + Vector3.UP * 0.2, 1.6)
		"inhale":
			_glint(_mouth(), GOLD, 5.0, 12.0)
			for q in 5:
				g.get_tree().create_timer(0.16 * q, false).timeout.connect(func():
					if not dead and state == "attack":
						storm.bolt(_mouth() + Vector3(randf_range(-3, 3), randf_range(-1, 3), randf_range(-3, 3)), _mouth(), 0.07, 0.16))
		"fire_on":
			_fire(true)
		"fire_off":
			_fire(false)

func _boom(p: Vector3, r: float) -> void:
	if feel:
		g.combat.fx.burst("stone", p + Vector3.UP * 0.2, Vector3.UP, 2.2)
		for i in 5:
			var d := Vector3(sin(i * TAU / 5.0), 0.0, cos(i * TAU / 5.0))
			g.combat.fx.burst("dust", p + d * r * 0.5, d + Vector3.UP * 0.4, 2.2)
		g.combat.fx.crack(p, r, Color(0.1, 0.13, 0.2))
		g.combat.clash.upheave(p, r * 1.4, 9, Color("#7d8696"), 15.0, 0.7)
		g.combat.sfx("dragon_land", p, 5.0)
		g.cam_shake = maxf(g.cam_shake, 0.7)
		return
	g.combat.fx.ring(p, r * 1.6, Color(STAR, 0.8), 0.35)
	g.combat.fx.burst("stone", p + Vector3.UP * 0.2, Vector3.UP, 2.0)
	g.combat.fx.burst("dust", p, Vector3.UP, 2.0)
	g.combat.fx.crack(p, r, STAR)
	_glint(p + Vector3.UP, STAR, 4.0, 10.0)
	g.combat.sfx("slam", p, 3.0, 0.65)
	g.cam_shake = maxf(g.cam_shake, 0.7)

func _shock(p: Vector3, far: float, dmg: float) -> void:
	var v := 13.0
	if not feel:
		g.combat.fx.ring(p + Vector3.UP * 0.12, far, Color(STAR, 0.95), far / v)
	rings.append({"c": p, "r": 1.0, "v": v, "max": far, "dmg": dmg, "hit": false})

func _tick_rings(delta: float) -> void:
	for i in range(rings.size() - 1, -1, -1):
		var q: Dictionary = rings[i]
		q["r"] = float(q["r"]) + float(q["v"]) * delta
		var rel: Vector3 = g.player.global_position - (q["c"] as Vector3)
		var d := Vector2(rel.x, rel.z).length()
		if not q["hit"] and absf(d - float(q["r"])) < 0.6 and d > 3.0 and rel.y - 0.9 < 0.5 and rel.y > -1.0:
			var res: String = g.boss_blow(float(q["dmg"]) * hit_scale, Vector3(rel.x, 0.0, rel.z), {"ranged": true, "unblockable": true})
			event_log.append(["ring:" + res, "strike", state, t])
			q["hit"] = true
		if float(q["r"]) > float(q.get("puff", 2.0)):      # the crest breaks the floor as it goes, and carries current
			q["puff"] = float(q["r"]) + (2.3 if not feel else 1.5)
			var rr := float(q["r"])
			var a0 := randf() * TAU
			var arcs := 6 if not feel else 12      # joined up: what comes is a crest that can be seen and jumped
			for j in arcs:
				var an0 := a0 + TAU * j / arcs
				var an1 := an0 + (0.62 if not feel else 0.54)
				var p0: Vector3 = q["c"] + Vector3(sin(an0), 0.0, cos(an0)) * rr
				var p1: Vector3 = q["c"] + Vector3(sin(an1), 0.0, cos(an1)) * rr
				if Vector2(p0.x - C.x, p0.z - C.z).length() < 29.0:
					g.combat.fx.burst("stone" if j % 2 == 0 else "dust", p0, Vector3.UP, 1.6)
					storm.bolt(p0 + Vector3.UP * 0.25, p1 + Vector3.UP * 0.25, 0.08, 0.2, false, 0, 0.1)
		if float(q["r"]) > float(q["max"]):
			rings.remove_at(i)

# --- Falling stars ----------------------------------------------------------------------------------
## A golden bolt out of its mouth, or out of the cloud, onto a place that is marked first. It can be guarded.
func _star_at(to: Vector3, dur: float, sky := false) -> void:
	if feel:
		lay(to, 4.4, 4.4, false, dur)
	else:
		g.combat.fx.danger_disc(to, 2.1, dur, false)
	stars.append({"to": to, "t": 0.0, "dur": dur, "sky": sky, "lead": 0.0})

func _tick_stars(delta: float) -> void:
	for i in range(stars.size() - 1, -1, -1):
		var s: Dictionary = stars[i]
		s["t"] = float(s["t"]) + delta
		var k := clampf(float(s["t"]) / float(s["dur"]), 0.0, 1.0)
		var p: Vector3 = s["to"]
		s["lead"] = float(s["lead"]) - delta
		if k > 0.45 and float(s["lead"]) <= 0.0:      # small feelers on the spot, quicker and quicker
			s["lead"] = lerpf(0.16, 0.05, k)
			storm.bolt(p + Vector3(randf_range(-1.2, 1.2), 0.1, randf_range(-1.2, 1.2)), p + Vector3(randf_range(-0.6, 0.6), randf_range(0.6, 1.8), randf_range(-0.6, 0.6)), 0.03, 0.09, false, 0, 0.12)
		if k >= 1.0:
			var from := p + Vector3(randf_range(-6, 6), 44.0, randf_range(-6, 6)) if s["sky"] else _mouth()
			storm.bolt(from, p, 0.42, 0.34, true, 5, 0.045)
			_flash(0.6)
			if not feel:
				g.combat.fx.ring(p, 2.4, Color(GOLD, 0.9), 0.3)
			g.combat.fx.burst("metal", p + Vector3.UP * 0.2, Vector3.UP, 1.2)
			g.combat.fx.crack(p, 1.8, GOLD)
			g.combat.sfx("slam", p, -3.0, 1.6)
			g.combat.sfx("severance", p, -5.0, 1.8)
			stars.remove_at(i)
			shard_n += 1
			if shard_n % 4 == 1:
				_leave_shard(p)
			var rel: Vector3 = g.player.global_position - p
			if Vector2(rel.x, rel.z).length() < 2.2 and absf(rel.y - 0.9) < 2.2:
				var res: String = g.boss_blow(17.0 * hit_scale, Vector3(rel.x, 0.0, rel.z), {"ranged": true})
				event_log.append(["star:" + res, "strike", state, t])

# --- Lightning --------------------------------------------------------------------------------------
func storm_want() -> float: return 0.0 if dead else [0.42, 0.85, 1.0][phase - 1]

## It lifts its head and the sky answers. Either the bolts walk after Kael, or they fall in spokes round the
## dragon with clear lanes between them; in the last phase the one follows the other.
func _call_storm() -> void:
	sheet.clear()
	g.combat.sfx(_voice(), _pos(), 1.0, 0.6)
	if not log_air.has("storm"):
		_say("The cloud leans down to it. Watch the floor.")
	var spokes: bool = log_air.count("storm") % 2 == 1
	log_air.append("storm")
	var at := 0.55
	if spokes or phase == 3:
		var turn := randf() * TAU
		var arms := 5 if phase == 2 else 6
		for r in range(4):
			for i in arms:
				var an := turn + TAU * i / arms + r * 0.16
				sheet.append({"t": at + r * 0.20, "p": _feet() + Vector3(sin(an), 0.0, cos(an)) * (4.5 + r * 4.6)})
		at += 1.5
	if not spokes or phase == 3:
		for i in (6 if phase == 2 else 7):
			sheet.append({"t": at + i * 0.36, "p": null})

## Where the tips of its wings are, near enough, spread for the beat.
func _wing(side: float, k: float) -> Vector3:
	return _feet() + Vector3.UP * lerpf(4.2, 6.4, k) + face.cross(Vector3.UP) * side * lerpf(1.8, 7.5, k) - face * 1.0

## The beat lets go what the wings have gathered: it runs out over the floor in a fan, and the second beat goes further.
func _wing_bolts(last: bool) -> void:
	var reach_ := 10.0 if last else 8.5
	var n := 11 if last else 8
	for i in n:
		var an := TAU * i / n + randf_range(-0.15, 0.15)
		var out := face.rotated(Vector3.UP, an)
		var end := _feet() + out * reach_ + Vector3.UP * 0.12
		var s := 1.0 if out.dot(face.cross(Vector3.UP)) >= 0.0 else -1.0
		var mid := _feet() + out * reach_ * 0.35 + Vector3.UP * 0.2
		storm.bolt(_wing(s, randf_range(0.5, 1.0)), mid, 0.26, 0.26, false, 1, 0.07)
		storm.bolt(mid, end, 0.24, 0.34, i % 4 == 0, 2, 0.10)
		g.combat.fx.burst("metal", end, out + Vector3.UP * 0.4, 0.9)
	if not feel:
		g.combat.fx.ring(_feet() + Vector3.UP * 0.1, reach_, Color(GOLD, 0.95), 0.32)
	_flash(1.0)
	g.combat.sfx("slam", _pos(), 1.0, 1.35)
	g.combat.sfx("severance", _pos(), 0.0, 1.6)
	g.cam_shake = maxf(g.cam_shake, 0.8)

func _tick_storm(delta: float) -> void:
	if state == "attack" and String(a.get("id", "")) in ["gust", "wing"]:      # gathering along both wings
		gather -= delta
		if gather <= 0.0:
			gather = 0.045
			for s in [-1.0, 1.0]:
				var k0 := randf_range(0.0, 0.7)
				storm.bolt(_wing(s, k0), _wing(s, k0 + 0.35), 0.11, 0.10, false, 1, 0.14)
	storm.tick(delta)
	for i in range(sheet.size() - 1, -1, -1):
		sheet[i]["t"] = float(sheet[i]["t"]) - delta
		if float(sheet[i]["t"]) > 0.0:
			continue
		var p = sheet[i]["p"]
		sheet.remove_at(i)
		if doomed or g.player_dead:
			continue
		var sheet_all: bool = p == null      # the ones that follow him never miss their turn
		if p == null:
			var v := Vector3(g.player.velocity.x, 0.0, g.player.velocity.z)
			p = g.player.global_position + v * randf_range(0.15, 0.55)
		var q := Vector3(p.x - C.x, 0.0, p.z - C.z)
		if sheet_all or q.length() < 29.0:
			storm.mark(C + q.limit_length(28.0), 0.95 if phase == 2 else 0.85)
	# Loose current over its own body, more of it as it wakes, a great deal while it calls.
	arc_t -= delta
	var calling: bool = state == "attack" and String(a.get("id", "")) == "storm"
	if arc_t <= 0.0 and rig != null and (phase > 1 or calling):
		arc_t = 0.05 if calling else randf_range(0.25, 0.7) if phase == 2 else randf_range(0.10, 0.35)
		var h := head_point()
		var body := _feet() + Vector3.UP * 3.6
		var ends := [h + Vector3.UP * 0.8, body - face * 2.0, body + face.cross(Vector3.UP) * 3.0, body - face.cross(Vector3.UP) * 3.0, body - face * 5.0 + Vector3.DOWN * 1.2]
		var from: Vector3 = ends.pick_random()
		storm.bolt(from, from + Vector3(randf_range(-1, 1), randf_range(-0.6, 1), randf_range(-1, 1)).normalized() * randf_range(1.6, 3.4), 0.055, 0.13)
		if calling and randf() < 0.25:
			storm.bolt(h + Vector3(randf_range(-9, 9), 34.0, randf_range(-9, 9)), h, 0.14, 0.16)

## A bolt has landed. If he holds a shard and stood near enough, the shard drinks it.
func on_lightning(p: Vector3, far: float) -> void:
	if held_shard != null and not charged and far < 4.2:
		charged = true
		shard_log["charged"] = int(shard_log.get("charged", 0)) + 1
		storm.bolt(p + Vector3.UP * 6.0, held_shard.global_position, 0.10, 0.3)
		(held_shard.get_child(3) as OmniLight3D).light_energy = 7.0
		held_shard.scale = Vector3.ONE * 1.35
		_glint(held_shard.global_position, STAR, 5.0, 8.0)
		g.combat.sfx("parry", held_shard.global_position, 2.0, 1.4)
		_say("The shard drinks the lightning. Throw it.  [F]")

# --- Shards -----------------------------------------------------------------------------------------
static var _shard_mesh: ArrayMesh
func _shard_node() -> Node3D:
	if _shard_mesh == null:      # a splinter of crystal: six sides, off true, a long point and a short one
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var ring := []
		for i in 6:
			var an := TAU * i / 6.0
			ring.append(Vector3(cos(an) * (0.17 + 0.05 * (i % 2)), 0.05 * sin(i * 2.1), sin(an) * (0.17 + 0.04 * ((i + 1) % 3))))
		for i in 6:
			for e in [[Vector3(0.05, 0.62, 0.02), ring[(i + 1) % 6], ring[i]], [Vector3(-0.03, -0.34, 0.0), ring[i], ring[(i + 1) % 6]]]:
				for v in e:
					st.add_vertex(v)
		st.generate_normals()
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.55, 0.8, 1.0)
		m.roughness = 0.12
		m.metallic_specular = 0.9
		m.emission_enabled = true
		m.emission = Color(0.25, 0.6, 1.0)
		m.emission_energy_multiplier = 2.2
		st.set_material(m)
		_shard_mesh = st.commit()
	var n := Node3D.new()
	g.world_root.add_child(n)
	for e in [[Vector3.ZERO, 1.0, Vector3.ZERO], [Vector3(0.2, -0.1, 0.08), 0.6, Vector3(0.3, 0.8, -0.7)], [Vector3(-0.17, -0.12, 0.1), 0.5, Vector3(-0.4, 0.2, 0.6)]]:
		var mi := MeshInstance3D.new()
		mi.mesh = _shard_mesh
		mi.position = e[0]
		mi.scale = Vector3.ONE * float(e[1])
		mi.rotation = e[2]
		n.add_child(mi)
	var l := OmniLight3D.new()
	l.light_color = STAR
	l.light_energy = 1.6
	l.omni_range = 5.0
	n.add_child(l)
	return n

func _leave_shard(p: Vector3) -> void:
	if shards.size() >= 3 or dead:
		return
	var n := _shard_node()
	n.global_position = Vector3(p.x, C.y + 0.32, p.z)
	shards.append({"n": n, "t": 0.0})

func _near_shard() -> int:
	for i in shards.size():
		var rel: Vector3 = (shards[i]["n"] as Node3D).global_position - g.player.global_position
		if Vector2(rel.x, rel.z).length() < 2.3 and absf(rel.y) < 2.0:
			return i
	return -1

## What [F] says now; "" when it is not for a shard.
func use_prompt() -> String:
	if doomed or g.player_dead:
		return ""
	if held_shard != null:
		if feel:      # only when there is something to throw it into
			return "[F]  THROW" if (charged or open_mouth()) and _mouth().distance_to(g.player.global_position) < 26.0 else ""
		return "[F]  THROW THE LIGHTNING BACK" if charged else "[F]  THROW IT DOWN ITS THROAT" if open_mouth() else "[F]  Throw the shard"
	return "[F]  Take up the shard" if _near_shard() >= 0 else ""

func open_mouth() -> bool: return flame_on or state == "volley" or state == "attack" and String(a.get("id", "")) == "breath" or state == "roar"

func use_key() -> bool:
	if g.combat.stunned() or doomed:
		return false
	if feel and _at_chain():
		g.combat.paired.begin(haul_move(), "grabs")
		return true
	if held_shard != null:
		if feel:      # he looks where he throws
			g._face_direction(((_mouth() - g.player.global_position) * Vector3(1, 0, 1)).normalized(), 1.0)
		thrown_shard = {"n": held_shard, "t": 0.0, "from": held_shard.global_position, "in": open_mouth() or charged, "hot": charged}
		held_shard = null
		charged = false
		g.combat.play_action("reel")
		g.combat.sfx("swing_heavy", g.player.global_position, 0.0, 1.3)
		return true
	var i := _near_shard()
	if i < 0:
		return false
	held_shard = shards[i]["n"]
	shards.remove_at(i)
	shard_log["taken"] += 1
	g.combat.sfx("parry", g.player.global_position, -6.0, 1.7)
	return true

func _tick_shards(delta: float) -> void:
	for s in shards:
		s["t"] = float(s["t"]) + delta
		(s["n"] as Node3D).rotation.y += delta * 0.7
	if held_shard != null:
		if g.player_dead:
			held_shard.queue_free()
			held_shard = null
			charged = false
		else:
			if charged and randf() < delta * 14.0:
				storm.bolt(held_shard.global_position, held_shard.global_position + Vector3(randf_range(-1, 1), randf_range(-0.4, 1), randf_range(-1, 1)) * 0.7, 0.03, 0.09)
			var b: Basis = g.player.global_transform.basis
			held_shard.global_position = held_shard.global_position.lerp(g.player.global_position + Vector3.UP * 1.05 - b.x * 0.55 - b.z * 0.1, 1.0 - exp(-delta * 18.0))
	if thrown_shard.is_empty():
		return
	var n: Node3D = thrown_shard["n"]
	thrown_shard["t"] = float(thrown_shard["t"]) + delta
	var to := _mouth()
	var from: Vector3 = thrown_shard["from"]
	var k := clampf(float(thrown_shard["t"]) / clampf(from.distance_to(to) / 34.0, 0.18, 0.9), 0.0, 1.0)
	n.global_position = from.lerp(to, k) + Vector3.UP * sin(k * PI) * 1.4
	n.rotation += Vector3(14.0, 3.0, 0.0) * delta
	if k < 1.0:
		return
	n.queue_free()
	var good: bool = bool(thrown_shard["in"]) or open_mouth()
	var hot: bool = bool(thrown_shard.get("hot", false))
	if hot:
		storm.bolt(to + Vector3(3, 40, 2), to, 0.4, 0.4, true, 4)
		_flash(1.0)
	thrown_shard = {}
	var fx = g.combat.fx
	_glint(to, STAR, 7.0 if good else 3.0, 18.0 if good else 7.0)
	fx.burst("frost", to, Vector3.UP, 3.0 if good else 1.4)
	if not feel:
		fx.slash_flare(to, 25.0, 4.0 if good else 1.6, Color(0.7, 0.9, 1.0))
	elif good:
		g.combat.sfx("warden_pain", to, 6.0, 0.9)
	g.combat.sfx("severance", to, 4.0 if good else -2.0, 0.7)
	if not good:
		shard_log["hide"] += 1
		g._damage_enemy(20.0, "STAR SHARD")
		g.combat.duel.add(30.0)
		return
	shard_log["mouth"] += 1
	_fire(false)
	g.cam_shake = maxf(g.cam_shake, 0.9)
	g.combat.hitstop(0.12)
	g.combat.slow_motion(0.35, 0.6)
	if _airborne():      # out of the sky, whatever it was about to do there
		passes = 0
		var p := _feet()
		_fly([p, p.lerp(_in_ring(p, 19.0), 0.6) + Vector3.DOWN * 4.0, _in_ring(p, 19.0)], 30.0, "crash")
		dove = true
		_play("Hurt", true, 0.6)
		if not feel:
			_say("It goes off in its throat. The Warden falls.")
	elif not doomed and state not in ["rise", "land", "hold"]:
		_stop_attack()
		chain.clear()
		state = "stagger"
		t = 0.0
		stagger_len = 5.0 if hot else 3.6
		_play("Stagger", true, 1.0, 0.1)
		if feel:
			_open(stagger_len)
		else:
			g.combat.duel.add(110.0)
	g._damage_enemy(130.0 if hot else 70.0, "STORM SHARD" if hot else "STAR SHARD")

func _free_shards() -> void:
	if storm != null:
		shard_log["bolts"] = storm.struck
		shard_log["bolt_hits"] = storm.hits
	g.set_meta("shards", shard_log)
	for s in shards:
		if is_instance_valid(s["n"]):
			s["n"].queue_free()
	shards.clear()
	if held_shard != null and is_instance_valid(held_shard):
		held_shard.queue_free()
	held_shard = null
	if not thrown_shard.is_empty() and is_instance_valid(thrown_shard["n"]):
		thrown_shard["n"].queue_free()
	thrown_shard = {}

# --- Breath -----------------------------------------------------------------------------------------
static var _puff: Texture2D
static func _puff_tex() -> Texture2D:
	if _puff == null:
		var gr := Gradient.new()
		gr.set_color(0, Color(1, 1, 1, 1))
		gr.add_point(0.35, Color(1, 1, 1, 0.45))
		gr.set_color(gr.get_point_count() - 1, Color(1, 1, 1, 0))
		var tx := GradientTexture2D.new()
		tx.gradient = gr
		tx.fill = GradientTexture2D.FILL_RADIAL
		tx.fill_from = Vector2(0.5, 0.5)
		tx.fill_to = Vector2(1.0, 0.5)
		tx.width = 64
		tx.height = 64
		_puff = tx
	return _puff

func _spray(n: int, life: float, size: float, dir: Vector3, speed: float, spread: float, grow: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.amount = n
	p.lifetime = life
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = _puff_tex()
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	q.material = m
	p.mesh = q
	p.direction = dir
	p.spread = spread
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = speed * 0.85
	p.initial_velocity_max = speed * 1.1
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.3
	p.angle_max = 360.0
	var c := Curve.new()
	c.max_value = maxf(1.0, grow)
	c.add_point(Vector2(0.0, 0.5))
	c.add_point(Vector2(1.0, grow))
	p.scale_amount_curve = c
	var gr := Gradient.new()
	gr.set_color(0, Color(1.0, 0.95, 0.75, 0.8))
	gr.add_point(0.35, Color(1.0, 0.62, 0.16, 0.42))
	gr.set_color(gr.get_point_count() - 1, Color(0.65, 0.18, 0.02, 0.0))
	p.color_ramp = gr
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p

func _make_flame() -> void:
	flame = Node3D.new()
	flame.top_level = true
	g.world_root.add_child(flame)
	var core := _spray(46, 0.5, 0.7, Vector3.FORWARD, 30.0, 4.0, 2.6)      # the lit air the lightning runs through
	core.local_coords = false
	flame.add_child(core)
	var sparks := _spray(90, 0.8, 0.13, Vector3.FORWARD, 24.0, 9.0, 0.4)
	sparks.local_coords = false
	flame.add_child(sparks)
	var l := OmniLight3D.new()
	l.light_color = GOLD
	l.light_energy = 0.0
	l.omni_range = 18.0
	l.position = Vector3(0, 0, -7.0)
	flame.add_child(l)

func _mouth() -> Vector3:
	if rig != null:
		return rig.mouth
	if sk == null or jaw < 0:
		return _feet() + Vector3.UP * 6.0 + face * 6.0
	return sk.global_transform * (sk.get_bone_global_pose(jaw).origin)

func _fire(on: bool) -> void:
	flame_on = on
	flame_hit = 0.0
	if not is_instance_valid(flame):
		return
	for c in flame.get_children():
		if c is CPUParticles3D:
			(c as CPUParticles3D).emitting = on
	if on:
		beam = _to_kael().normalized() if _to_kael().length() > 1.0 else face
		beam = beam.rotated(Vector3.UP, 0.55 * (1.0 if randf() < 0.5 else -1.0))
		g.combat.sfx("severance", _pos(), 3.0, 0.5)
		g.combat.sfx(_voice(), _pos(), 0.0, 0.9)

## The breath goes where the head points, brought down to the floor a dozen metres out.
func _flame_dir() -> Vector3: return beam
## What stands in the way of the breath (warden_unbound.gd).
func _beam_end(_m: Vector3, aim: Vector3) -> Vector3: return aim
func _covered(_m: Vector3) -> bool: return false

func _tick_flame(delta: float) -> void:
	if not is_instance_valid(flame):
		return
	var l: OmniLight3D = flame.get_child(2)
	l.light_energy = lerpf(l.light_energy, 5.0 if flame_on else 0.0, 1.0 - exp(-delta * 9.0))
	if not flame_on:
		return
	if state != "attack":
		_fire(false)
		return
	var tk := _to_kael().normalized()
	var off := wrapf(atan2(tk.x, tk.z) - atan2(beam.x, beam.z), -PI, PI)
	var rate := 0.80 + 0.08 * phase      # quicker than he runs: roll through it, or get in under its chin
	beam = beam.rotated(Vector3.UP, clampf(off, -rate * delta, rate * delta))
	var d := _flame_dir()
	var m := _mouth()
	var aim := _beam_end(m, Vector3(m.x, C.y, m.z) + d * 12.0)
	flame.look_at_from_position(m, aim + Vector3.UP * 0.4, Vector3.UP)
	crackle -= delta
	if crackle <= 0.0:      # the stream: one heavy trunk, thinner ones about it, and what it does to the floor
		crackle = 0.05
		var cr := d.cross(Vector3.UP)
		var hit := aim + d * randf_range(-1.5, 4.5) + cr * randf_range(-1.0, 1.0)
		storm.bolt(m, hit, 0.46, 0.13, false, 4, 0.05)
		for q in 2:
			storm.bolt(m, aim + d * randf_range(-5.0, 5.0) + cr * randf_range(-2.2, 2.2), 0.17, 0.10, false, 1, 0.09)
		storm.bolt(hit + Vector3.UP * 0.15, hit + d.rotated(Vector3.UP, randf_range(-1.4, 1.4)) * randf_range(2.0, 4.0) + Vector3.UP * 0.1, 0.06, 0.16, false, 0, 0.12)
		if randf() < 0.22:
			_flash(0.7)
			g.combat.sfx("slam", hit, -6.0, 1.7)
	flame_hit -= delta
	# Standing under its chin is no shelter: it shuts its mouth and uses its feet.
	under = under + delta if _to_kael().length() < 6.0 else 0.0
	if under > 0.6:
		under = 0.0
		_fire(false)
		_stop_attack()
		forced = ["claw", "wing", "bite"].pick_random()
		_to_chase(0.0)
		return
	var rel: Vector3 = g.player.global_position - m
	var f := Vector3(rel.x, 0.0, rel.z)
	var along := f.dot(d)
	if flame_hit <= 0.0 and along > 1.5 and along < 21.0 and absf(f.dot(d.cross(Vector3.UP))) < 1.3 + along * 0.09 and rel.y < -0.0 and not g.player_dead and not _covered(m):
		flame_hit = 0.36
		var res: String = g.boss_blow(17.0 * hit_scale, d, {"ranged": true, "unblockable": true})
		event_log.append(["breath:" + res, "strike", state, t])
		if res == "hit" and not g.player_dead:
			flame_hit = 0.9
			shock_t = 0.8
			g.combat.clash.hurl(d, 4.5, 3.6)
			g.combat.clash.stats["burned"] = int(g.combat.clash.stats.get("burned", 0)) + 1
			_flash(1.0)
	puff_t += delta
	if puff_t > 0.12:
		puff_t = 0.0
		g.combat.fx.burst("metal", aim + d * randf_range(-3.0, 4.0), Vector3.UP, 0.9)
		g.combat.cam_kick += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.008

# --- Life ------------------------------------------------------------------------------------------
func on_phase(n: int) -> void:
	owed = true
	_fire(false)
	air_cd = 0.0
	if gait != null:
		_roar_shot()
	chain.clear()
	_wake_arena(0.45 if n == 2 else 1.0)
	if n == 2:
		_say("The Warden lifts its head to the sky it was chained from.")
	else:
		speed_mul = 1.18
		_say("The Crown answers it. Every ring that ever measured the sky begins to turn.")
		var hub := C + Vector3(49, 17, 0)
		if gait != null:
			hub = Vector3.INF
		var back := ((_feet() - (hub if hub != Vector3.INF else C)) * Vector3(1, 0, 1)).normalized()      # from the far side of it, wherever it is: it, and what it has woken
		var beside := back.cross(Vector3.UP) * (1.0 if (_feet() - C).dot(back.cross(Vector3.UP)) < 0.0 else -1.0)
		var stood := _feet()
		if hub != Vector3.INF:
			g.combat.giant.shot(3.7, func(x: float): return _in_ring(stood + back * lerpf(14.0, 17.0, x) + beside * lerpf(8.0, 5.0, x), 30.0) * Vector3(1, 0, 1) + Vector3.UP * (C.y + lerpf(2.4, 6.5, x)),
			func(x: float): return head_point().lerp(hub, 0.15 + 0.4 * smoothstep(0.35, 0.85, x)), {"fov": 66.0, "in": 0.7, "out": 0.9})
		glow.light_energy = 3.0
		for m in model.find_children("*", "MeshInstance3D", true, false):
			for i in (m as MeshInstance3D).mesh.get_surface_count():
				var s := (m as MeshInstance3D).get_active_material(i) as StandardMaterial3D
				if s != null and s.emission_enabled:
					s.emission_energy_multiplier *= 2.4

## It cannot be finished by an ordinary cut: spent, it goes down on its chest, and Kael has to walk up and end it.
func last_stand(message: String) -> bool:
	if ending and message == "FINISHING BLOW":
		return false
	doomed = true
	return true

func _kneel() -> void:
	ending = true
	_fire(false)
	_stop_attack()
	chain.clear()
	sheet.clear()
	storm.due.clear()
	state = "stagger"
	t = 0.0
	stagger_len = 9.0
	_play("Stagger", true, 0.8, 0.25)
	var duel = g.combat.duel
	duel.exec_t = -1.0
	duel.rest_t = 0.0
	duel.worn = duel.most()
	duel.broken_t = 9.0
	g.combat.slow_motion(0.4, 0.5)
	g.combat.sfx(_voice(), _pos(), 1.0, 0.55)
	if feel:
		g.combat.sfx("warden_stagger", head_point(), 6.0, 0.85)
		_hush()
		get_tree_timer(0.45, func(): _boom(_feet() + face * 1.5, 3.4))
		return
	_boom(_feet() + face * 2.0, 4.0)
	_say("The Crown lets go of what it was holding. End it.  [F]")
	_drop_yoke()

## One of the great bronze rings breaks from the machine overhead and stands itself over the dragon's neck, driven
## into the floor. It cannot rise again.
func _drop_yoke() -> void:
	yoke = Node3D.new()
	g.world_root.add_child(yoke)
	var brass: Material = arena.a.mat("ae_metal_plain") if is_instance_valid(arena) else null
	for e in [[2.75, 3.35, 0.0], [2.45, 2.62, 0.0], [3.5, 3.62, 0.0]]:
		var tm := TorusMesh.new()
		tm.inner_radius = e[0]
		tm.outer_radius = e[1]
		tm.rings = 64
		tm.ring_segments = 8
		var mi := MeshInstance3D.new()
		mi.mesh = tm
		mi.material_override = brass
		mi.rotation.x = PI * 0.5
		yoke.add_child(mi)
	for i in 24:      # the degrees cut on it
		var bm := BoxMesh.new()
		bm.size = Vector3(0.10, 0.42 if i % 3 == 0 else 0.24, 0.72)
		var mi := MeshInstance3D.new()
		mi.mesh = bm
		mi.material_override = brass
		var an := TAU * i / 24.0
		mi.position = Vector3(sin(an), cos(an), 0.0) * 3.05
		mi.rotation.z = -an
		yoke.add_child(mi)
	var y := yoke
	var me := self
	y.visible = false
	var tw := y.create_tween()
	tw.tween_interval(0.55)
	tw.tween_callback(func():
		var nk: Vector3 = me._feet().lerp(me.head_point(), 0.62)
		y.global_position = Vector3(nk.x, C.y + 26.0, nk.z)
		y.rotation = Vector3(0.12, atan2(-me.face.x, -me.face.z), 0.0)
		y.visible = true)
	tw.tween_property(y, "position:y", C.y + 1.15, 0.62).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		var at := Vector3(y.global_position.x, C.y, y.global_position.z)
		me.g.combat.fx.crack(at, 5.0, STAR)
		me.g.combat.fx.ring(at, 9.0, Color(STAR, 0.8), 0.5)
		for i in 6:
			var d := Vector3(sin(i * TAU / 6.0), 0.0, cos(i * TAU / 6.0))
			me.g.combat.fx.burst("dust", at + d * 2.5, d + Vector3.UP * 0.5, 2.2)
			me.g.combat.fx.burst("stone", at + d * 2.0, d + Vector3.UP, 1.8)
		me.g.combat.clash.upheave(at, 6.0, 14, Color("#7d8696"))
		me.g.combat.sfx("slam", at, 5.0, 0.45)
		me.g.cam_shake = maxf(me.g.cam_shake, 1.2)
		me.g.combat.hitstop(0.08))

func fling() -> float: return 0.0
func throws_kael() -> bool: return false
func damage_scale() -> float:
	if _airborne() or state == "rise":
		return 0.0 if _hp() < 0.08 else 0.5
	if phase == 2 and log_air.count("stars") == 0 and _hp() < 0.34 or phase == 1 and _hp() < 0.6:
		return 0.15      # one long opening does not skip a chapter of the fight
	return 1.4 if state == "stagger" else 0.5 if state in ["land", "roar"] else 1.0

## The picture it needs: the whole of it when it sweeps or flies, in close when it bites.
func view_bias() -> float:
	var id := String(a.get("id", "")) if state == "attack" else ""
	return 3.0 if aloft() else 2.2 if id in ["wing", "gust", "tail", "breath", "storm"] else -1.2 if state == "stagger" else -0.6 if id in ["bite", "claw"] else 0.0

var hurts := {"head": 0, "wing": 0, "flank": 0, "stopped": 0}
## Where the blade went in decides what gives: the head is knocked round, a wing flies open, the flank buckles.
func _where(p: Vector3) -> String:
	var rel := p - _feet()
	if p.distance_to(rig.head) < 2.6 or p.distance_to(rig.mouth) < 2.2:
		return "head"
	return "wing" if absf(rel.dot(face.cross(Vector3.UP))) > 1.5 and rel.dot(face) < 1.5 else "flank"

func _stopped() -> void:      # its own blow is knocked out of it
	if feel:
		rig.jolt("nod", 11.0)
		g.combat.sfx("warden_pain", head_point(), 5.0)
	hurt_cd = 6.0
	hurts["stopped"] += 1
	chain.clear()
	_stop_attack()
	state = "recover"
	t = -0.75
	_play("Hurt", true, 0.95, 0.08)
	g._add_floater(head_point() + Vector3.UP * 0.6, "INTERRUPTED", Color("#ffd27a"), 18)
	if not feel:
		g.combat.sfx(_voice(), head_point(), -4.0, 1.15)

func on_strike(info: Dictionary) -> void:
	var weight := String(info.get("str", "")) == "heavy"
	if state == "paired":
		return
	var at_: Vector3 = g.combat._tip()
	var part := _where(at_)
	if feel and info.has("attack"):
		part = "head" if fb.last in ["head", "neck"] else "wing" if fb.last.begins_with("wing") else "flank"
	var sd := signf((at_ - _feet()).dot(face.cross(Vector3.UP)))
	hurts[part] += 1
	if not aloft():
		var k := 1.0 if weight else 0.42
		match part:
			"head":
				rig.jolt("yaw", (sd if sd != 0.0 else 1.0) * 6.5 * k)
				rig.jolt("nod", 4.0 * k)
			"wing":
				rig.jolt("wing_r" if sd > 0.0 else "wing_l", 7.0 * k)
				rig.jolt("tail", -sd * 7.0 * k)
			_:
				rig.jolt("nod", -3.0 * k)
				rig.jolt("tail", sd * 5.0 * k)
		bank += -sd * 0.09 * k
		if weight:      # even this gives ground to a heavy blow
			g.enemy.global_position += (info.get("dir", -face) as Vector3) * Vector3(1, 0, 1) * 0.18
	# A heavy blow to the head while it is still drawing itself up stops the attack. Red ones cannot be stopped.
	if weight and part == "head" and hurt_cd <= 0.0 and state == "attack" and String(a.get("id", "")) != "breath" and can_interrupt():
		_stopped()
		return
	# Its blood is light: every cut lets a little out, a heavy one a good deal.
	var hard := String(info.get("str", "")) == "heavy"
	if not feel:
		g.combat.fx.burst("frost", g.combat._tip(), -_to_kael().normalized() * -1.0 + Vector3.UP * 0.6, 1.7 if hard else 0.8)
	greed += 1.0
	if greed >= 5.0 and state in ["chase", "recover"]:
		greed = 0.0
		forced = ["gust", "wing", "slam"].pick_random()
	if state == "chase":
		cooldown -= 0.2
	if state in ["chase", "recover"] and String(info.get("str", "")) == "heavy" and hurt_cd <= 0.0:
		hurt_cd = 4.0
		_play("Hurt", true)
	if feel:
		for l in fb.worn:
			if float(fb.worn[l]) >= 6.5 and leg_cd <= 0.0 and state in ["chase", "recover", "attack"] and not bool(a.get("red", false)) and buckled == "":
				_buckle(l)
				return

func break_stance(secs: float) -> bool:
	if _airborne() or state in ["rise", "land", "hold", "paired"] or doomed:
		return false
	_fire(false)
	if feel:
		_hush()
		buckled = ""
	return super.break_stance(secs + 1.2)

func leave_body() -> void:
	_fire(false)
	_free_shards()
	storm.free_fx()
	dead = true
	_stop_attack()
	_wake_arena(0.0)
	_clear_view(false)
	var where := body_root.global_transform
	if feel:
		_lie_still(where)
		return
	if g.enemy_health <= 1.0 or ending:
		var o := where.origin
		var from := atan2(g.player.global_position.x - o.x, g.player.global_position.z - o.z)
		var me := rig
		g.quiet_level = true
		var g_ = g
		g.get_tree().create_timer(3.0).timeout.connect(func(): g_.quiet_level = false)
		g.combat.giant.shot(6.4, func(x: float):
				var an := from + 0.5 + x * 1.1
				return o + Vector3(sin(an) * lerpf(15.0, 21.0, x), lerpf(1.6, 6.5, x), cos(an) * lerpf(15.0, 21.0, x)),
			func(x: float): return (me.head if is_instance_valid(me) else o).lerp(o + Vector3.UP * 1.5, 0.35 + 0.3 * x), {"fov": 58.0, "in": 0.45, "out": 1.1})
	body_root.get_parent().remove_child(body_root)
	g.world_root.add_child(body_root)
	body_root.global_transform = where
	body_root.rotation.x = 0.0
	body_root.rotation.z = 0.0
	_play("Death", true, 1.0, 0.15)
	g.combat.last_blow(where.origin)
	g.combat.sfx(_voice(), where.origin, 2.0, 0.6)
	# It does not rot. When it has lain still a while it goes back to being sky.
	var br := body_root
	var fx = g.combat.fx
	var ms := model.find_children("*", "MeshInstance3D", true, false)
	var ring := yoke
	if is_instance_valid(ring):
		ms.append_array(ring.get_children())
	var tw := br.create_tween()
	tw.tween_interval(2.2)
	tw.tween_callback(func(): fx.ring(br.global_position + Vector3.DOWN * HALF, 9.0, Color(STAR, 0.6), 0.7))
	tw.tween_interval(5.4)
	for i in range(10):
		tw.tween_callback(func(): fx.burst("frost", br.global_position + Vector3(randf_range(-4, 4), randf_range(0, 2), randf_range(-5, 6)), Vector3.UP, 1.8))
		tw.tween_interval(0.25)
	tw.parallel().tween_method(func(x: float):
		for m in ms:
			(m as GeometryInstance3D).transparency = x, 0.0, 1.0, 3.0)
	tw.tween_callback(func():
		if is_instance_valid(ring):
			ring.queue_free()
		br.queue_free())

## Whatever of it hangs between the lens and Kael is thinned to a screen of dots, so he is never lost behind a wing.
func _clear_view(on := true) -> void:
	var far: float = g.camera.global_position.distance_to(g.player.global_position)
	on = on and not g.combat.giant.playing() and far > 4.0 and not g.combat.paired.on
	for s in skins:
		(s as StandardMaterial3D).distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER if on else BaseMaterial3D.DISTANCE_FADE_DISABLED
		(s as StandardMaterial3D).distance_fade_min_distance = maxf(0.1, far - (8.0 if gait == null else 6.6))
		(s as StandardMaterial3D).distance_fade_max_distance = maxf(0.2, far - (3.6 if gait == null else 2.4))

func _live(delta: float) -> void:
	var k: Vector3 = g.player.global_position
	rig.aim = k + Vector3.UP * 0.4
	rig.face = face
	rig.turn = turning
	rig.effort = 1.0 if phase == 3 or state == "stagger" else 0.35 * (phase - 1)
	var id := String(a.get("id", "")) if state == "attack" else ""
	rig.look = {"climb": 1.0, "chase": 1.0, "recover": 0.9, "land": 0.6, "roar": 0.35, "volley": 0.5, "mark": 0.9, "air": 0.55, "rise": 0.6}.get(state, 0.0) if id == "" else (0.0 if id == "breath" else 0.35)
	if state == "air" and next in ["after", "crash"]:
		rig.look = 0.25
	rig.quick = 1.0 if id == "bite" else 0.0
	rig.shake = 1.0 if state == "hold" and hold_by == "jaws" else 0.0
	rig.lift = 1.0 if state == "hold" and hold_by == "tail" else 0.45 * smoothstep(0.2, 0.5, t) * (1.0 - smoothstep(1.2, 1.7, t)) if state == "climb" else 0.0      # drawn up clear of him as it turns away
	if id == "bite":
		rig.look = 1.0
	elif id == "breath":      # the head follows its own fire
		rig.look = 0.85 if flame_on else 0.5
		if flame_on:
			rig.aim = _feet() + beam * 14.0
	rig.fold = 0.0 if aloft() or id in ["wing", "gust"] or state in ["roar", "land"] else 0.35 if id in ["slam", "pounce"] else 0.55 if state == "stagger" else 0.82
	_clear_view()
	if feel:
		_stand(delta, id)

func free_fx() -> void:
	super.free_fx()
	if feel:
		_leave_feel()
	_wake_arena(0.0)
	g.combat.giant.stop()
	if is_instance_valid(flame):
		flame.queue_free()
	stars.clear()
	rings.clear()
	_free_shards()
	if storm != null:
		storm.free_fx()
	if is_instance_valid(yoke) and not dead:
		yoke.queue_free()

func update(delta: float) -> void:
	if dead:
		return
	air_cd -= delta
	if feel and entering:
		_tick_enter(delta)
	if not _airborne() and state in ["chase", "attack", "recover", "stagger"]:      # however it was pushed, it keeps to the Crown
		var fe := _feet()
		var held_ := _in_ring(fe, 26.5)
		if Vector2(held_.x - fe.x, held_.z - fe.z).length() > 0.05:
			var back_ := Vector3(held_.x - fe.x, 0.0, held_.z - fe.z)
			g.enemy.global_position += back_ if gait == null else back_.limit_length(16.0 * delta)
		# With the edge at Kael's back it gives ground: he keeps room to turn in, and the lens room to stand.
		var kr := Vector2(g.player.global_position.x - C.x, g.player.global_position.z - C.z).length()
		var er := Vector2(fe.x - C.x, fe.z - C.z).length()
		if feel and state in ["chase", "recover"] and kr > 20.0 and er > kr - 6.5 and _to_kael().length() < 9.0:
			g.enemy.global_position -= Vector3(fe.x - C.x, 0.0, fe.z - C.z).normalized() * minf(er - kr + 6.5, 5.5 * delta)
	since_breath += delta
	if flame_on:
		since_breath = 0.0
	if phase == 2 and log_air.count("stars") == 0 and _hp() < 0.5:
		air_cd = minf(air_cd, 0.5)      # the stars are this chapter: it goes up for them in time
	seize_cd -= delta
	if quake_t > 0.0:
		quake_t -= delta
		g.cam_shake = maxf(g.cam_shake, 0.42 * quake_t)
	if shock_t > 0.0:      # the breath is still in him
		shock_t -= delta
		if randf() < delta * 26.0:
			var kp: Vector3 = g.player.global_position
			storm.bolt(kp + Vector3(randf_range(-0.5, 0.5), 0.9, randf_range(-0.5, 0.5)), kp + Vector3(randf_range(-0.9, 0.9), -0.8, randf_range(-0.9, 0.9)), 0.05, 0.1, false, 1, 0.14)
	_tick_rings(delta)
	_tick_stars(delta)
	_tick_shards(delta)
	_tick_storm(delta)
	_tick_flame(delta)
	if not (_airborne()):
		pitch = lerpf(pitch, 0.0, 1.0 - exp(-delta * 7.0))
		bank = lerpf(bank, 0.0, 1.0 - exp(-delta * 7.0))
	greed = maxf(0.0, greed - delta * 0.8)
	var had: int = GameState.item_count("consumable.ember_draught")
	if had < drinks and state == "chase":
		cooldown = 0.0            # it saw that
		forced = "pounce" if _to_kael().length() > 7.5 else "bite"
	drinks = had
	if phase == 3 and fell and state in ["chase", "attack"] and not g.player_dead:
		rain -= delta
		if rain <= 0.0:
			rain = 1.7
			_star_at(_in_ring(g.player.global_position + Vector3(g.player.velocity.x, 0.0, g.player.velocity.z) * 0.6, 29.0), 1.15, true)
	if owed and state == "chase" and air_cd > 4.0 and not doomed and not log_air.is_empty():
		owed = false
		forced = "storm"
		cooldown = minf(cooldown, 0.4)
	if doomed and not ending and not (feel and g.combat.paired.on) and state in ["chase", "recover", "attack", "stagger"]:
		_kneel()
	var was := atan2(-face.x, -face.z)
	super.update(delta)
	turning = lerpf(turning, wrapf(atan2(-face.x, -face.z) - was, -PI, PI) / maxf(delta, 0.001), 1.0 - exp(-delta * 5.0))
	_live(delta)
	if not aloft():
		bank = lerpf(bank, clampf(-turning * 0.05, -0.07, 0.07), 1.0 - exp(-delta * 4.0))      # its weight goes over into the turn
	model.position.y = -HALF
	if state == "attack" and String(a["id"]) == "pounce":
		var u := (t * speed_mul - 0.5) / 0.68
		if u > 0.0 and u < 1.0:
			model.position.y += sin(u * PI) * leap_h
			_move(face * leap * speed_mul / 0.68, delta * tempo)
	if state in ["chase", "attack", "recover", "stagger", "roar"] and absf(_feet().y - C.y) > 0.25:
		g.enemy.global_position.y = lerpf(_feet().y, C.y, 1.0 - exp(-delta * 14.0)) + HALF      # it never stands on him
	body_root.rotation.x = pitch
	body_root.rotation.z = bank
	if hind != null:
		hind.position = -face * 3.4 + Vector3.UP * (2.0 - HALF)
	for i in [glow]:
		(i as OmniLight3D).light_energy = lerpf(glow.light_energy, 1.2 if phase < 3 else 3.0, delta)

func _turn(rate: float, delta: float) -> void:
	super._turn(rate * (0.5 if state in ["chase", "roar"] else 1.0), delta)

func _to_chase(cool: float) -> void:
	if not chain.is_empty() and not g.player_dead:
		var id: String = chain.pop_front()
		var d := _to_kael().length()
		if _to_kael().dot(face) < -0.5:
			id = "tail"
		elif d > (7.5 if gait == null else 9.5):
			id = "pounce"
		elif id == "tail" and _to_kael().dot(face) > 2.0:
			id = "claw"
		for x in attacks():
			if x["id"] == id:
				start(x)
				return
	# The longer the string, the longer it must gather itself: that is when to hit it.
	super._to_chase((maxf(cool * 0.75, 0.95) if strung > 2 else cool * 0.75) if gait == null else maxf(cool * 0.75, randf_range(0.95, 1.45)))      # between strings it goes round him
	strung = 0

func tick_state(delta: float) -> bool:
	match state:
		"paired":
			g.enemy.velocity = Vector3.ZERO
			return true
		"air":
			_air(delta)
			return true
		"hold":
			_tick_hold(delta)
			return true
		"mark":
			_set_feet(_feet() + Vector3.UP * delta * 1.0)
			if t > (0.8 if phase == 2 else 0.6):
				_dive()
			return true
		"volley":
			face = face.slerp(_to_kael().normalized(), 1.0 - exp(-delta * 2.0)).normalized() if _to_kael().length() > 1.0 else face
			if t > 0.9 and t < 2.7:
				volley -= delta
				if volley <= 0.0:
					volley = 0.17 if not feel else 0.27
					var lead: Vector3 = g.player.global_position + Vector3(g.player.velocity.x, 0.0, g.player.velocity.z) * randf_range(0.0, 0.9)
					var to := _in_ring(lead + Vector3(randf_range(-2.6, 2.6), 0.0, randf_range(-2.6, 2.6)), 29.0)
					_star_at(to, 1.0)
			if t > _clip_len("HoverBreath"):
				passes -= 1
				if passes > 0:
					_line_up()
				else:
					_come_down()
			return true
		"rise":
			_move(Vector3.ZERO, delta) if t < 0.7 else _set_feet(_feet() + (Vector3.UP * 13.0 + face * 9.0) * delta * smoothstep(0.7, 1.25, t))
			if t >= 0.62 and puff_t >= 0.0:
				puff_t = -1.0
				_solid(false)
				_boom(_feet(), 3.0)
			if t > (1.35 if not feel else 1.05):
				puff_t = 0.0
				_line_up()
			return true
		"land":
			_set_feet(Vector3(_feet().x, lerpf(_feet().y, C.y, 1.0 - exp(-delta * 12.0)), _feet().z))
			if t >= 0.5 and puff_t >= 0.0:
				puff_t = -1.0
				_boom(_feet(), 3.6)
				if next == "land":
					_shock(_feet(), 13.0, 15.0)
			if t > _clip_len("Land") / 1.35 - 0.1:
				puff_t = 0.0
				_solid(true)
				if feel and next == "enter":
					_enter_roar()
				elif next == "enter":
					if g.combat.lock_target == null and g.combat._legacy != null:
						g.combat.lock_target = g.combat._legacy
					state = "roar"
					t = 0.0
					_play("Roar", true)
					g.combat.sfx(_voice(), _pos(), 4.0, 0.7)
					g.cam_shake = maxf(g.cam_shake, 0.9)
				else:
					super._to_chase(2.3)      # it came down hard and has to fold its wings: an opening
					_play("Hurt", true, 0.7, 0.2)
			return true
		"stagger":
			_move(Vector3.ZERO, delta)
			if t > stagger_len and g.combat.duel.exec_t < 0.0:
				if feel and ending:
					ending = false
					doomed = false
					g.enemy_health = g.enemy_max_health * 0.1
					g.combat.duel.broken_t = 0.0
					g.combat.sfx("warden_roar", head_point(), 3.0)
				if ending:      # nobody came: it finds its feet again
					ending = false
					doomed = false
					g.enemy_health = g.enemy_max_health * 0.1
					_say("It gets its feet under it again.")
				_to_chase(0.7)
			return true
		"climb":
			_climb(delta)
			return true
		"chase":
			if gait != null:
				_prowl(delta)
			else:
				_hunt(delta)
			return true
	return false

## What follows the blow just begun. Never the same length twice running, so counting does not help; watching does.
func _string() -> void:
	chain.clear()
	if randf() > [0.5, 0.7, 0.88][phase - 1] or last in ["breath", "gust"]:
		return
	chain = ([["claw"], ["bite"], ["wing"], ["claw", "bite"]] if phase == 1
		else [["claw", "wing"], ["bite", "claw"], ["wing", "slam"], ["bite"], ["claw", "bite", "tail"]] if phase == 2
		else [["claw", "bite", "slam"], ["wing", "claw", "wing"], ["bite", "bite", "claw"], ["claw", "slam"], ["wing", "pounce"]]).pick_random().duplicate()

## On foot: it turns slower than Kael runs, and pays for that with its tail.
func _hunt(delta: float) -> void:
	cooldown -= delta
	var rel := _to_kael()
	var d := rel.length()
	var ahead := face.dot(rel.normalized())
	_turn(3.0, delta)
	if g.player_dead:
		_play("Idle")
		_move(Vector3.ZERO, delta)
		return
	if _strike_now(delta, d, ahead):
		return
	if d > 4.4:
		_play("Walk", false, 1.0)
		var to := _in_ring(_feet() + face * 3.0, REACH)
		_move((to - _feet()).limit_length(1.0) * walk_speed() * (1.0 if ahead > 0.3 else 0.35), delta)
	else:
		_play("Walk" if ahead < 0.8 else "Idle", false, 0.8)
		_move(Vector3.ZERO, delta)

## Whether it has chosen a blow this tick (and begun it).
func _strike_now(_delta: float, d: float, ahead: float) -> bool:
	if cooldown <= 0.0 and phase > 1 and air_cd <= 0.0:
		_take_off()
		return true
	if forced == "" and since_breath > 24.0 and cooldown <= 0.2:      # he will not give it room: it makes some
		forced = "breath" if d > 6.5 else "gust"
		since_breath -= 9.0 if d <= 6.5 else 0.0
	if forced != "" and ahead > 0.2:
		for x in attacks():
			if x["id"] == forced:
				forced = ""
				start(x)
				_string()
				return true
	if cooldown <= 0.35 and ahead < 0.05 and d < 11.0 and float(cds.get("tail", 0.0)) <= 0.0:
		for x in attacks():
			if x["id"] == "tail":
				start(x)
				return true
	if cooldown <= 0.0 and ahead > 0.72:
		var x := _choose()
		if not x.is_empty():
			start(x)
			_string()
			return true
	return false

# ================================================================================================
# Low on six limbs (dragon_gait.gd): it is never still. It circles him, comes on, gives ground, and takes to the rim.
# `--old-warden` brings back the way it stood before.
# ================================================================================================
const Gait := preload("res://scripts/combat/dragon_gait.gd")
var crawl := false
var gait = null
var vel := Vector3.ZERO        # how it is travelling
var low := 0.0                 # 0 upright (the clips), 1 belly to the floor
var round_ := 1.0              # which way round him
var round_t := 1.5
var jab_t := 2.0               # it snaps at the air before him
var life := 0.0
var climb_cd := 7.0
var climb_a := 0.0             # where on the rim it is (radians)
var climb_way := 1.0
var climb_y := 0.0
var alive_log := {"idle": 0.0, "idle_max": 0.0, "near": {}, "climbs": 0, "was_near": false}
const RIM := 24.8              # the rim it runs along, from the middle
const HOLD := 7.2              # from its feet to him: its head is between them, a sword's reach away

func _set_down(n: String, p: Vector3, k: float) -> void:
	var near := clampf(1.5 - (p - g.player.global_position).length() / 16.0, 0.15, 1.0)
	g.combat.sfx("dragon_step", p, -7.0 + 5.0 * k * near, randf_range(0.92, 1.12) * (1.18 if n.begins_with("wing") else 1.0))
	g.combat.fx.burst("dust", p + Vector3.DOWN * 0.3, Vector3.UP, 0.55 * k)
	if n.begins_with("wing") or n.begins_with("paw"):
		g.cam_shake = maxf(g.cam_shake, 0.13 * k * near)
	if k > 0.8 and state == "climb":
		g.combat.fx.burst("stone", p, Vector3.UP, 0.7)

## The skin of the model ends in a blunt fold at the wrist. What it stands on there is horn: three hooked talons and a spur.
var talons: Array = []
func _make_talons() -> void:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.42
	mat.metallic_specular = 0.6
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q in [[-0.42, 1.25, 0.17, 0.10], [0.0, 1.5, 0.20, 0.0], [0.42, 1.25, 0.17, -0.10], [PI, 0.75, 0.15, 0.0]]:      # turned, how long, how thick, off the middle
		var turn_ := Basis(Vector3.UP, float(q[0]))
		var rows := 9
		var ring := 8
		var pts_ := []
		for i in rows + 1:
			var u := float(i) / rows
			var bend := u * 1.75
			var len_: float = q[1]
			var c := Vector3(float(q[3]), 0.32 + sin(bend) * 0.30 * len_ - u * u * 0.62 * len_, -(1.0 - cos(bend)) * 0.42 * len_ - u * 0.42 * len_)
			var rad: float = float(q[2]) * pow(1.0 - u, 0.75) * (1.0 + 0.12 * sin(u * 26.0) * (1.0 - u))
			var row := []
			for j in ring:
				var an := TAU * j / ring
				row.append(turn_ * (c + Vector3(cos(an) * rad, sin(an) * rad * 1.25, sin(an) * rad * 0.35)))
			pts_.append(row)
		for i in rows:
			for j in ring:
				var j2 := (j + 1) % ring
				for v in [[i, j], [i + 1, j], [i + 1, j2], [i, j], [i + 1, j2], [i, j2]]:
					st.set_smooth_group(0)
					st.set_color(Color("#c9b99a").lerp(Color("#2a2430"), pow(float(v[0]) / rows, 0.8)))
					st.add_vertex(pts_[v[0]][v[1]])
	st.generate_normals()
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mesh := st.commit()
	skins.append(mat)
	for sd in ["l", "r"]:
		var n := MeshInstance3D.new()
		n.mesh = mesh
		n.material_override = mat
		n.scale = Vector3.ONE * 1.25
		n.top_level = true
		body_root.add_child(n)
		talons.append([n, sd])

func _tick_talons() -> void:
	for q in talons:
		var n: MeshInstance3D = q[0]
		if not is_instance_valid(n):
			continue
		var w: Vector3 = rig.at["wing_" + q[1]]
		var arm: Vector3 = (w - (rig.at["wing_" + q[1] + "2"] as Vector3)).normalized()      # down the arm and out of the end of it
		var ahead: Vector3 = face + arm * Vector3(1, 0, 1) * 0.6
		ahead = (ahead - arm * ahead.dot(arm)).normalized()
		var held_: float = clampf(1.0 - absf(w.y - gait.ground(w) - 0.35), 0.0, 1.0) if low > 0.3 else 0.0
		var up_ := (-arm).slerp(Vector3.UP, held_ * 0.8).normalized()
		var fw_ := (ahead - up_ * ahead.dot(up_)).normalized()
		n.global_transform = Transform3D(Basis(up_.cross(-fw_).normalized(), up_, -fw_).scaled(Vector3.ONE * 1.25), w + arm * 0.05 - up_ * 0.30)
		n.visible = body_root.is_visible_in_tree()

## Seen low from behind his shoulder: it comes down to him, opens its mouth, and the lens is pushed in on the two of them.
func _roar_shot() -> void:
	var k: Vector3 = g.player.global_position
	var d := _to_kael()
	if d.length() > 16.0 or aloft():
		return
	var back := d.normalized()
	var side: float = 1.0 if (g.camera.global_position - k).dot(back.cross(Vector3.UP)) >= 0.0 else -1.0
	g.combat.giant.shot(2.9, func(x: float):
		var kp: Vector3 = g.player.global_position
		return fb.clear(kp + back * lerpf(4.6, 3.1, smoothstep(0.1, 0.55, x)) + back.cross(Vector3.UP) * side * 1.25 + Vector3.UP * 0.35),
		func(_x: float): return g.player.global_position.lerp(rig.at["skull"], 0.62) + Vector3.UP * 0.35, {"fov": 62.0, "in": 0.35, "out": 0.5})

## Along the rim the outer wing takes hold of one of the Crown's horns, when there is one to take.
func _grip(n: String, home: Vector3) -> Vector3:
	if state != "climb":
		return Vector3.INF
	var o := _feet()
	var out_ := ((o - C) * Vector3(1, 0, 1)).normalized()
	if (home - o).dot(out_) < 1.0:
		return Vector3.INF
	var sp: PhysicsDirectSpaceState3D = g._get_direct_space_state()
	if sp == null:
		return Vector3.INF
	var eye: Vector3 = o + Vector3.UP * 6.0
	for turn_ in [0.0, 0.25, -0.25, 0.5, -0.5]:
		var q := PhysicsRayQueryParameters3D.create(eye, eye + out_.rotated(Vector3.UP, turn_) * 11.0 + Vector3.DOWN * 0.8)
		q.exclude = [g.player.get_rid(), g.enemy.get_rid()]
		var hit := sp.intersect_ray(q)
		if not hit.is_empty() and (hit["position"] as Vector3).y > C.y + 3.5:
			return (hit["position"] as Vector3) + (hit["normal"] as Vector3) * 0.3
	return Vector3.INF

var screen := {"l": 0.0, "r": 0.0}
func _screens(sd: String) -> bool:
	var eye: Vector3 = g.camera.global_position
	var k: Vector3 = g.player.global_position
	var w := "wing_" + sd
	var hem: Vector3 = (rig.at[w + "ht"] as Vector3)
	for q in [[w + "1", w + "w"], [w + "w", w + "ht"], [w + "ht", w + "3"], [w + "w", w + "gt"]]:
		if float(DragonBody.seg(eye, k.lerp(eye, 0.12), rig.at[q[0]], rig.at[q[1]])[2]) < 1.5:
			return true
	for y in [0.25, 0.5, 0.75]:      # and the skin between the arm and the hem of it
		var a0: Vector3 = (rig.at[w + "1"] as Vector3).lerp(rig.at[w + "w"], y)
		if float(DragonBody.seg(eye, k.lerp(eye, 0.12), a0, hem)[2]) < 1.2:
			return true
	return false

func _gathered() -> bool: return gait != null and open < 0 and _coming() >= 0 and lead() > 0.42

## For the blows that are not in this file: which limbs stand through them; returns how low it is.
func _stance(_id: String, _want: Dictionary, _legs: Dictionary, _arms: Dictionary) -> float: return 0.0

## Which limbs stand on their own account now, and how low it is.
func _low(delta: float, id: String) -> void:
	life += delta
	if not entering:
		climb_cd -= delta
	if state != "chase" and state != "climb" and not entering:
		vel = vel.lerp(Vector3.ZERO, 1.0 - exp(-delta * 6.0))
	var want := {}
	var legs := {"paw_l": 1.0, "paw_r": 1.0, "hock_l": 1.0, "hock_r": 1.0}
	var arms := {"wing_l": 1.0, "wing_r": 1.0}
	var to := 0.0
	match state:
		"chase", "recover", "flinch", "climb":
			want.merge(legs)
			want.merge(arms)
			to = 1.0
			if state == "climb" and t > 0.5:      # the wing on his side is carried, so that he sees what is running there
				var out3 := ((_feet() - C) * Vector3(1, 0, 1)).dot(face.cross(Vector3.UP))
				want.erase("wing_l" if out3 > 0.0 else "wing_r")
			if buckled != "":
				want.erase(("paw_" if buckled.begins_with("arm") else "hock_") + buckled.right(1))
		"stagger":
			want.merge(legs)
		"roar":
			want.merge(legs)
			want.merge(arms)
			to = 0.9
		"attack":
			match id:
				"bite":
					want.merge(legs)
					want.merge(arms)
					to = 0.85
				"claw":
					want = {"hock_l": 1.0, "hock_r": 1.0, "wing_l": 1.0, "wing_r": 1.0}
					to = 0.6
				"breath":
					want.merge(legs)
					want.merge(arms)
					to = 0.7
				"wing":
					want.merge(legs)
					want["wing_l"] = 1.0
					to = 0.6
				"storm", "gust":
					want.merge(legs)
					to = 0.3
				"slam", "pounce":
					if _gathered():      # down on its haunches before it goes up
						want.merge(legs)
						want.merge(arms)
						to = 1.25
				_:
					to = _stance(id, want, legs, arms)
		"arrive":
			to = _stance("arrive", want, legs, arms)
	for sd in ["l", "r"]:      # a wing never stands between the lens and him: it is drawn up over its back instead
		screen[sd] = maxf(0.0, float(screen[sd]) - delta)
		if _screens(sd):
			screen[sd] = 0.8
		if float(screen[sd]) > 0.0:
			want.erase("wing_" + sd)
	low = lerpf(low, to, 1.0 - exp(-delta * (4.5 if to > low else 7.0)))
	if (state == "paired" or entering and state not in ["roar", "arrive"] or aloft() or state in ["land", "hold"]):
		low = 0.0
	var v: Vector3 = g.enemy.velocity if state == "attack" else vel
	rig.plant = gait.step(delta, _feet(), face, Vector3(v.x, 0.0, v.z), want, 1.0)
	_watch(delta, id)

## The body between those limbs: slung low, breathing, giving over whichever of them has the weight, the head out before it.
func _crouch(delta: float, id: String) -> void:
	if low < 0.02:
		return
	var rt := face.cross(Vector3.UP)
	var br := sin(life * lerpf(1.7, 2.7, rig.effort)) * 0.09
	rig.dip = (Vector3.DOWN * (1.35 + br - gait.bob) + face * (0.35 + gait.lean.y + 0.16 * sin(life * 0.83)) + rt * (gait.lean.x + 0.30 * sin(life * 0.61))) * low
	rig.tip = Vector2(0.10 + 0.025 * sin(life * 0.97), clampf(gait.lean.x * 0.10 + 0.035 * sin(life * 0.61 + 0.6), -0.14, 0.14)) * low
	if state == "climb":      # one side of it up on the gallery
		var o2 := ((_feet() - C) * Vector3(1, 0, 1)).normalized().dot(rt)
		rig.dip += Vector3.UP * 0.55 * low
		rig.tip.y -= 0.20 * o2 * low * smoothstep(19.0, 24.0, Vector2(_feet().x - C.x, _feet().z - C.z).length())
	rig.soft = 9.0
	if id not in ["", "claw", "wing", "crush", "hook"]:
		return
	if state in ["stagger", "roar"] or buckled != "":
		return
	jab_t -= delta
	if jab_t < -0.45:
		jab_t = randf_range(1.4, 3.0)
	var jab := sin(clampf(-jab_t / 0.45, 0.0, 1.0) * PI) if state == "chase" else 0.0
	var rel := _to_kael()
	var d := rel.length()
	var off := clampf(face.signed_angle_to(rel.normalized(), Vector3.UP), -0.95, 0.95) if d > 0.5 else 0.0
	var way := face.rotated(Vector3.UP, off)
	var out_ := clampf(d - 3.35, 2.9, 5.7) + 0.35 * sin(life * 0.9) + jab * 0.8
	var tuck := 1.0 - smoothstep(4.6, 6.4, d)      # he has come in under its neck: the head comes round beside him
	var up_ := lerpf(3.1, 2.75, smoothstep(5.0, 7.6, d)) + 0.28 * sin(life * 1.13 + 1.0) - jab * 0.3 + (1.1 if state == "climb" else 0.0)
	rig.head_to = _feet() + way * out_ + way.cross(Vector3.UP) * (0.55 * sin(life * 0.67 + 0.8) + tuck * 2.9 * round_) + way * tuck * 1.3 + Vector3.UP * up_
	rig.head_w = low * (0.9 if id == "" else 0.55)
	var mouth_to: Vector3 = (g.player.global_position + Vector3.UP * 0.5 - rig.head_to).normalized()
	rig.snout = (mouth_to + Vector3.DOWN * 0.12 + way.cross(Vector3.UP) * 0.13 * sin(life * 1.31)).normalized()
	rig.snout_w = rig.head_w * 0.9
	rig.head_soft = lerpf(5.0, 13.0, jab)
	rig.gape = 0.06 + 0.05 * sin(life * 1.7) + jab * 0.42
	if jab > 0.9 and _once("jab%d" % int(life)):
		g.combat.sfx("warden_effort", rig.mouth, -7.0, randf_range(0.95, 1.1))

func _go(want: Vector3, delta: float) -> void:
	vel = vel.lerp(want, 1.0 - exp(-delta * 4.2))
	var sp := vel.length()
	# It hauls itself along: the pull comes with each limb that takes hold.
	var pull := 0.86 + 0.28 * absf(sin(life * 5.2)) if sp > 1.0 else 1.0
	_move(vel * pull, delta)
	_play("Walk" if sp > 1.2 else "Idle", false, 1.0, 0.35)

## Between blows, on the floor: round him, in on him, off him. Never on the spot.
func _prowl(delta: float) -> void:
	cooldown -= delta
	var rel := _to_kael()
	var d := rel.length()
	var to := rel.normalized()
	var ahead := face.dot(to)
	_turn(3.6, delta)
	if g.player_dead:
		_go(Vector3.ZERO, delta)
		return
	if climb_cd <= 0.0 and forced == "" and cooldown > -0.4 and _may_climb(d):
		_to_rim()
		return
	if _strike_now(delta, d, ahead):
		return
	round_t -= delta
	var side := to.cross(Vector3.UP)
	if round_t <= 0.0:
		round_t = randf_range(1.3, 2.6)
		round_ = -round_ if randf() < 0.55 else round_
	var fe := _feet()
	var here := Vector2(fe.x - C.x, fe.z - C.z)
	if here.length() > 21.0:      # near the rim it goes round the way that brings it back over the floor
		var in_ := Vector3(-here.x, 0.0, -here.y).normalized()
		if absf(in_.dot(side)) > 0.35:
			round_ = signf(in_.dot(side))
	var far := clampf((d - HOLD) * 1.5, -4.2, walk_speed() * (1.75 if d > 10.0 else 1.2))
	var about: float = [3.6, 4.4, 5.2][phase - 1] * (1.0 - smoothstep(9.0, 16.0, d))
	var want: Vector3 = to * far + side * round_ * about
	if ahead < 0.3:
		want *= 0.5
	var next_ := _in_ring(fe + want * 0.4, REACH) - fe
	_go(next_ / 0.4, delta)

func _may_climb(d: float) -> bool:
	var k: Vector3 = g.player.global_position
	return d > 5.0 and Vector2(k.x - C.x, k.z - C.z).length() < 23.0 and not doomed

func _to_rim() -> void:
	var fe := _feet()
	state = "climb"
	t = 0.0
	climb_cd = randf_range(13.0, 18.0)
	climb_a = atan2(fe.x - C.x, fe.z - C.z)
	climb_y = 0.0
	var k: Vector3 = g.player.global_position
	var ka := atan2(k.x - C.x, k.z - C.z)
	climb_way = signf(wrapf(ka - climb_a, -PI, PI))
	if climb_way == 0.0:
		climb_way = 1.0
	alive_log["climbs"] += 1
	g.combat.sfx("warden_effort", head_point(), 0.0, 0.85)

## Up on the rim and round it at a run, clawing from horn to horn, its eyes on him; then off it and at him.
func _climb(delta: float) -> void:
	var fe := _feet()
	var flat := (fe - C) * Vector3(1, 0, 1)
	var r := flat.length()
	climb_a = atan2(flat.x, flat.z)
	var out_ := flat.normalized() if r > 3.0 else -_to_kael().normalized()
	climb_a = atan2(out_.x, out_.z)
	var along := Vector3(cos(climb_a), 0.0, -sin(climb_a)) * climb_way
	var gain := clampf((RIM - r) * 1.6, -3.0, 9.0)
	var want: Vector3 = along * [11.0, 12.5, 14.0][phase - 1] * smoothstep(0.5, 1.0, t) * (1.0 if r > 22.0 else 0.8) + out_ * gain * smoothstep(0.4, 0.8, t)
	if t < 0.75:      # first off him, backward, its face to him: it does not turn where he stands
		want -= _to_kael().normalized() * 11.0 * (1.0 - smoothstep(0.55, 0.75, t)) * clampf((14.0 - _to_kael().length()) / 5.0, 0.0, 1.0)
	vel = vel.lerp(want, 1.0 - exp(-delta * 5.0))
	var to := fe + vel * (0.86 + 0.28 * absf(sin(life * 6.0))) * delta
	var lift_ := maxf(gait.ground(to), gait.ground(to + out_ * 1.6)) if Vector2(to.x - C.x, to.z - C.z).length() > 25.0 else C.y
	climb_y = lerpf(climb_y, lift_ - C.y, 1.0 - exp(-delta * 6.0))
	_set_feet(Vector3(to.x, C.y + climb_y, to.z))
	g.enemy.velocity = Vector3.ZERO
	var look_ := (vel.normalized() * 0.75 + _to_kael().normalized() * 0.65).normalized()
	var want_a := face.signed_angle_to(look_, Vector3.UP)      # it swings its whole length round: that takes it most of a second
	face = face.rotated(Vector3.UP, clampf(want_a, -3.6 * delta, 3.6 * delta) * smoothstep(0.35, 0.7, t)).normalized()
	_play("Walk", false, 1.7, 0.25)
	var d := _to_kael().length()
	if t > 2.6 and r > 21.0 and d < 20.0 and d > 8.5 or t > 3.4:
		state = "chase"
		t = 0.0
		cooldown = 0.0
		face = face.slerp(_to_kael().normalized(), 0.6).normalized()
		forced = "pounce" if d < 19.0 or randf() < 0.4 and d < 21.0 else "breath"

## For the tests: how long it ever goes without a blow, a step or a change of ground; how often its jaws are at his arm's length.
func _watch(delta: float, _id: String) -> void:
	var busy: bool = state in ["attack", "climb", "roar"] or aloft() or gait.airborne() > 0 or vel.length() > 0.8
	if state in ["recover", "stagger", "flinch", "hold", "paired", "land"] or entering or g.player_dead:
		alive_log["idle"] = 0.0
	else:
		alive_log["idle"] = 0.0 if busy else float(alive_log["idle"]) + delta
	alive_log["idle_max"] = maxf(float(alive_log["idle_max"]), float(alive_log["idle"]))
	var near: bool = state not in ["paired", "hold"] and ((rig.at["teeth"] as Vector3) - g.player.global_position).length() < 2.6
	if near and not alive_log["was_near"]:
		alive_log["near"][phase] = int(alive_log["near"].get(phase, 0)) + 1
	alive_log["was_near"] = near

# ================================================================================================
# How it feels (feel.gd, boss_base.gd, dragon_rig.gd): what it comes in with, what gives, the chain, the ride, the end
# ================================================================================================
const DragonBody := preload("res://scripts/combat/dragon_body.gd")
const DragonChain := preload("res://scripts/combat/dragon_chain.gd")
var links                      # the broken chain on its hind leg (dragon_chain.gd)
var entering := false
var enter_t := 0.0
var roared := false
var came := Vector3.ZERO       # where it lands, the first time
var from_k := Vector3.ZERO     # where Kael stood
var ahead_ := Vector3.FORWARD  # and the way he looked
var shade: MeshInstance3D      # its shadow going over the floor
var buckled := ""              # the leg that has given
var leg_cd := 0.0
var beat_t := 0.0
var step_t := 0.0
var reach_w := 0.0
var reach_k := ""
var view_p := Vector3.ZERO
var home_bias := 0.0

func _voice() -> String: return "warden_roar" if feel else "roar"
func voice() -> String: return "warden"
func heft() -> float: return 3.0
func _key_wants() -> float: return 1.5 if state == "paired" else 0.45
func _flash(k: float) -> void: g.boss_mood.flash = maxf(g.boss_mood.flash, minf(k, 0.22) if feel else k)
func _glint(p: Vector3, col: Color, e: float, r: float) -> void: g.combat.fx.flash(p, col, e * (Feel.FLASH if feel else 1.0), r)
func get_tree_timer(secs: float, what: Callable) -> void:
	g.get_tree().create_timer(secs, false).timeout.connect(func(): if not dead and is_instance_valid(g.enemy): what.call())
func _bleed_at(p: Vector3, d: Vector3, k: float) -> void:
	g.combat.fx.burst("ichor", p, d + Vector3.UP * 0.4, k)
	g.combat.fx.burst("plate", p, d + Vector3.UP * 0.5, k * 0.6)

func _feel_in() -> void:
	rig.whole(sk)
	rig.floor_y = C.y
	crawl = not OS.get_cmdline_user_args().has("--old-warden")
	if crawl:
		gait = Gait.new()
		gait.setup(g, rig)
		gait.foot = _set_down
		gait.side_hold = _grip
		rig.stand_like(sk, ap)
		_make_talons()
	skel = sk
	fb = DragonBody.new()
	fb.setup(g, sk, [], voice())
	fb.rig = rig
	fb.foot_drop = HALF
	edge = ShaderMaterial.new()
	edge.shader = preload("res://assets/shaders/fx_edge.gdshader")
	edge.set_shader_parameter("r", 1.2)
	edge.set_shader_parameter("gain", 0.42)      # there is a great deal of it
	strikers = {"Bite": [{"part": "head", "near": 3.4, "far": 6.8}], "Claw": [{"part": "paw_r", "near": 2.4, "far": 5.2}, {"part": "paw_l", "near": 2.4, "far": 5.2}],
		"Slam": [{"part": "paws", "near": 2.0, "far": 5.0}], "TailSweep": [{"part": "tail", "near": 2.0, "far": 9.0}], "WingStrike": [{"part": "wing_r", "near": 2.0, "far": 7.0}], "Gust": [{"part": "wing_r", "near": 0.0, "far": 8.0}, {"part": "wing_l", "near": 0.0, "far": 8.0}]}
	links = DragonChain.new()
	links.name = "BrokenChain"
	g.world_root.add_child(links)
	var src := (load("res://assets/environments/aetherion/ae_link.glb") as PackedScene).instantiate() if ResourceLoader.exists("res://assets/environments/aetherion/ae_link.glb") else null
	var art = arena.a if is_instance_valid(arena) else null
	var link: Mesh = null
	if src != null:
		link = (src.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
		src.free()
	else:
		var tm := TorusMesh.new()
		tm.inner_radius = 0.28
		tm.outer_radius = 0.42
		link = tm
	links.make(_feet(), art.mat("ae_bronze") if art != null else null, link, C.y)

var old_links := []
func _find_links() -> void:
	var link: Mesh = links.multimesh.mesh
	if is_instance_valid(arena):      # the old broken lengths on the floor: never before the lens
		for n in arena.find_children("*", "MultiMeshInstance3D", true, false):
			if n.multimesh != null and n.multimesh.mesh != null and n.multimesh.mesh == link and n != links:
				var bx: AABB = n.global_transform * n.multimesh.get_aabb()
				if Vector2(bx.get_center().x - C.x, bx.get_center().z - C.z).length() < 50.0:
					old_links.append([n, bx])
func _leave_feel() -> void:
	entering = false
	for q in old_links:
		if is_instance_valid(q[0]):
			q[0].transparency = 0.0
	if is_instance_valid(links) and not dead:
		links.queue_free()
	if is_instance_valid(shade):
		shade.queue_free()
	if is_instance_valid(key):
		key.queue_free()
		key = null
	if is_instance_valid(card):
		card.queue_free()
	g.motion_lock = false
	g.combat.finisher._loud()

## Everything that is on its way stops: two bodies have the floor.
var marks := []                # what lies on the floor of it
func lay(p: Vector3, w: float, l: float, red: bool, secs: float, round_ := true, yaw := 0.0) -> Node3D:
	var n := super.lay(p, w, l, red, secs, round_, yaw)
	marks = marks.filter(func(q): return is_instance_valid(q))
	marks.append(n)
	return n

func _hush() -> void:
	for n in marks:
		if is_instance_valid(n):
			n.queue_free()
	marks.clear()
	_fire(false)
	chain.clear()
	sheet.clear()
	storm.due.clear()
	rings.clear()
	stars.clear()
	_unmark()

func _segment(part: String) -> Array:
	match part:
		"head": return [rig.at["skull"], rig.at["teeth"]]
		"paw_l", "paw_r": return [rig.at["elbow" + part.right(2)], rig.at[part]]
		"paws": return [rig.at["paw_l"], rig.at["paw_r"]]
		"tail": return [rig.at["tail1"], rig.at["tail5"]]
		"wing_l", "wing_r": return [rig.at[part + "1"], rig.at[part + "3"]]
	return [rig.at["neck1"], rig.at["skull"]]

func _own_cue() -> float:      # the breath, and what it calls down: the throat fills
	var id := String(a.get("id", "")) if state == "attack" else ""
	if id == "breath" and not flame_on and t < 1.3 or id == "storm" and t < 0.8 or state == "volley" and t < 1.0:
		edge.set_shader_parameter("a", rig.at["neck1"])
		edge.set_shader_parameter("b", rig.at["teeth"])
		edge.set_shader_parameter("hot", Feel.DODGE_COL if id != "" else Feel.PARRY_COL)
		return smoothstep(0.0, 0.5, t)
	return 0.0

func _rate(p: float) -> float:
	if String(a.get("id", "")) == "pounce":      # gathered on its haunches, then over in one go
		return 1.5 if p < 0.3 else 0.42 if p < 0.5 else 1.0 if p < 1.2 else 1.5
	return super._rate(p)

func _reaches(i: int, last_chance: bool) -> bool:
	var part := String(strikers[a["clip"]][i]["part"]) if strikers.has(a["clip"]) else "head"
	if part == "paws":      # the floor is what strikes him
		blow_gap[String(a["id"]) + str(i)] = 0.0
		return true
	var thick: float = {"head": 0.95, "paw_l": 0.75, "paw_r": 0.75, "tail": 0.65, "wing_l": 1.6, "wing_r": 1.6}.get(part, 0.6)
	var pts_ := [_segment(part)]
	if part.begins_with("wing"):
		pts_ = [[rig.at[part + "0"], rig.at[part + "1"]], _segment(part), [rig.at[part + "3"], (rig.at[part + "3"] as Vector3) * Vector3(1, 0, 1) + Vector3.UP * (C.y + 0.6)]]      # and the hem that sweeps the floor
	if part == "tail":
		pts_ = [[rig.at["tail1"], rig.at["tail2"]], [rig.at["tail2"], rig.at["tail3"]], [rig.at["tail3"], rig.at["tail4"]], [rig.at["tail4"], rig.at["tail5"]]]
	var k: Vector3 = g.player.global_position
	var gap := 9.0
	for q in pts_.size():
		var s0: Vector3 = pts_[q][0]
		var s1: Vector3 = pts_[q][1]
		for w in 4:      # everywhere it has been since the last tick
			var u := (w + 1) / 4.0
			var o0: Vector3 = (was_seg[q][0] as Vector3).lerp(s0, u) if was_seg.size() == pts_.size() else s0
			var o1: Vector3 = (was_seg[q][1] as Vector3).lerp(s1, u) if was_seg.size() == pts_.size() else s1
			gap = minf(gap, float(DragonBody.seg(o0, o1, k + Vector3.DOWN * 0.7, k + Vector3.UP * 0.7)[2]) - thick - Feel.KAEL_THICK)
	was_seg = pts_
	var id := String(a["id"]) + str(i)
	blow_gap[id] = minf(float(blow_gap.get(id, 9.0)), maxf(gap, 0.0))
	return gap < (1.3 if part.begins_with("wing") else 0.8 if part == "tail" else 0.35) or last_chance and gap < (1.5 if part.begins_with("wing") else 1.2 if part == "tail" else 0.95)

func struck_at(n: Dictionary, strength: String, side: float) -> void:
	fb.struck(n, strength, side, body_root.global_basis)
	var k := 1.0 if strength == "heavy" else 0.45
	var p: String = fb.last
	match p:
		"head", "neck":
			rig.jolt("yaw", side * 5.0 * k)
			rig.jolt("nod", 5.0 * k)
		"tail": rig.jolt("tail", side * 9.0 * k)
		"wing_l", "wing_r": rig.jolt(p, 7.0 * k)
	_bleed_at(n["at"], ((n["at"] as Vector3) - g.enemy.global_position).normalized(), 1.7 * k)
	flick = p
	flick_t = 0.30 if strength == "heavy" else 0.2
	shaken = maxf(shaken, 0.12)
var flick := ""                # the leg that has just been cut, drawn up off the floor
var flick_t := 0.0

func weapon_at(hilt: Vector3, tip_: Vector3) -> Vector3:
	var part := String(strikers[a["clip"]][maxi(open, 0)]["part"]) if state == "attack" and strikers.has(a.get("clip", "")) else "head"
	var s := _segment(part)
	return DragonBody.crossing(hilt, tip_, s[0], s[1])

func knocked(_k: float) -> void:
	rig.jolt("yaw", (1.0 if randf() < 0.5 else -1.0) * 4.0)

## A blow of its own, turned: the claw jumps, the head goes with it.
func _beaten_off() -> void:
	super._beaten_off()
	flinch_v = -face * 1.2
	flinch_len = Feel.parry_open() + 0.45
	rig.jolt("nod", 12.0)
	rig.jolt("yaw", 6.0 * (1.0 if randf() < 0.5 else -1.0))
	chain.clear()

func prompt_at() -> Vector3:
	if _at_chain():
		return links.end_() + Vector3.UP * 0.5
	return (rig.at["eye_l"] as Vector3).lerp(rig.at["eye_r"], 0.5).lerp(g.player.global_position + Vector3.UP * 0.8, 0.4)

## Whether Kael stands where he can take hold of it (kael_combat.gd can_execute)
func within(k: Vector3) -> bool:
	return ((k - (rig.at["teeth"] as Vector3).lerp(rig.at["skull"], 0.5)) * Vector3(1, 0, 1)).length() < 4.4 or float(fb.nearest(k)[0]) < 1.6
func reach_of(k: Vector3) -> float: return float(fb.nearest(k)[0])
func lens_out(eye: Vector3) -> Vector3: return fb.clear(eye)
func asks_key() -> bool: return _at_chain()
func _at_chain() -> bool:
	return feel and state == "volley" and is_instance_valid(links) and not g.combat.paired.on and ((links.end_() - g.player.global_position) * Vector3(1, 0, 1)).length() < 3.0 and links.end_().y < C.y + 2.2

func _open(secs: float) -> void:
	state = "stagger"
	t = 0.0
	stagger_len = secs
	var duel = g.combat.duel
	duel.rest_t = 0.0
	duel.worn = duel.most()
	duel.broken_t = secs

## Every blow says itself with the body; red ones on the floor too.
func _begin(at_: Dictionary) -> void:
	var id := String(at_["id"])
	match id:
		"pounce":
			var d := _to_kael()
			leap = maxf(0.0, d.length() - 3.4)
			face = d.normalized()
			lay(_feet() + d, 7.0, 7.0, true, lead())
		"storm":
			_call_storm()
		"gust":
			log_air.append("wings")
	if id in ["wing", "gust", "tail"]:
		g.combat.sfx("wing_beat" if id != "tail" else "chain_drag", _pos(), -2.0, 1.1)

# --- Its weight, every tick ---------------------------------------------------------------------------
func _stand(delta: float, id: String) -> void:
	_light_them(delta)
	if old_links.is_empty() and is_instance_valid(arena) and _once("links"):
		_find_links()
	var lens_: Vector3 = g.camera.global_position
	for q in old_links:
		if is_instance_valid(q[0]):
			var bx: AABB = q[1]
			q[0].transparency = 1.0 - smoothstep(3.5, 7.0, lens_.distance_to(lens_.clamp(bx.position, bx.end)))
	leg_cd -= delta
	flick_t -= delta
	rig.ground = state in ["arrive", "climb", "chase", "attack", "recover", "flinch", "stagger", "roar", "land", "hold", "lock"] and not (id == "pounce" and not _gathered()) and not (state == "land" and t < 0.45) or state == "paired" and held_down
	if is_instance_valid(links):
		links.from = rig.at["hock_r"]
		links.lens = g.camera.global_position
		links.lead = Vector3.INF
		if state == "volley":
			var k: Vector3 = g.player.global_position
			var d := ((k - _feet()) * Vector3(1, 0, 1))
			links.lead = Vector3(_feet().x, C.y + 0.1, _feet().z) + d.normalized() * minf(d.length(), 9.5)
		links.step(delta)
		if links.rattle > 7.0 and beat_t <= 0.0 and state != "paired":
			beat_t = randf_range(0.7, 1.3)
			g.combat.sfx("chain_drag", links.end_(), -9.0, randf_range(0.9, 1.1))
	beat_t -= delta
	step_t -= delta
	if step_t <= 0.0:
		if aloft():
			step_t = 0.78
			g.combat.sfx("wing_beat", _pos(), -1.0, randf_range(0.92, 1.05))
		elif gait == null and state == "chase" and ap.current_animation == "Walk":
			step_t = 0.40
			g.combat.sfx("dragon_step", _feet(), -3.0, randf_range(0.9, 1.1))
			g.cam_shake = maxf(g.cam_shake, 0.10 * clampf(1.4 - _to_kael().length() / 14.0, 0.2, 1.0))
	if gait != null:
		_low(delta, id)
		_tick_talons()
	if entering and state == "roar" and gait != null:
		_crouch(delta, id)
	if state == "paired" or entering:
		return
	if id == "wing" and open < 0 and _coming() >= 0:      # it brings that side of it round to him
		face = face.slerp(_to_kael().normalized().rotated(Vector3.UP, 1.05), 1.0 - exp(-delta * 8.0)).normalized()
	# What the claws and the jaws are after is him, not the place in front of them.
	var i := open if open >= 0 else _coming()
	var part := String(strikers[a["clip"]][i]["part"]) if state == "attack" and i >= 0 and strikers.has(a.get("clip", "")) else ""
	var k2: Vector3 = g.player.global_position
	var want := 0.0
	if part in ["head", "paw_l", "paw_r"] and _to_kael().dot(face) > 0.5 and _to_kael().length() < 8.5:
		want = 1.0 if open >= 0 else 1.0 - smoothstep(0.03, 0.24, lead())
	if part != "":
		reach_k = part
	reach_w = move_toward(reach_w, want, delta * (9.0 if want > reach_w else 5.0))
	rig.reach.clear()
	rig.head_w = 0.0
	rig.snout_w = 0.0
	rig.head_soft = 9.0
	rig.dip = Vector3.ZERO
	rig.tip = Vector2.ZERO
	rig.soft = 6.0
	rig.gape = 0.0
	rig.limp = 0.0
	if gait != null:
		_crouch(delta, id)
	if reach_w > 0.01:
		if reach_k == "head":
			var way := (((k2 - _feet()) * Vector3(1, 0, 1)).normalized() * 0.85 + Vector3.DOWN * 0.52).normalized()
			rig.head_to = k2 + Vector3.UP * 0.25 - way * 2.35
			rig.snout = way
			rig.head_w = reach_w
			rig.snout_w = reach_w
			rig.head_soft = 26.0
		elif reach_k.begins_with("paw"):
			rig.reach[reach_k] = [k2 + Vector3.UP * 0.2, reach_w]
	if flick_t > 0.0 and (flick.begins_with("arm") or flick.begins_with("leg")) and state in ["chase", "recover", "attack", "stagger"] and not reach_k.ends_with(flick.right(2)):
		var paw := ("paw_" if flick.begins_with("arm") else "hock_") + flick.right(1)
		var up := sin(clampf(flick_t / 0.3, 0.0, 1.0) * PI)
		rig.reach[paw] = [(rig.at[paw] as Vector3) + Vector3.UP * 0.5 * up - face * 0.3 * up, 1.0]
	match state:
		"stagger":
			var low := 1.35 if ending else 0.75
			rig.dip = Vector3.DOWN * (low + 0.1 * sin(t * 2.6)) - face * 0.2
			rig.head_to = _feet() + face * 5.7 + face.cross(Vector3.UP) * (1.0 + 0.25 * sin(t * 1.3)) + Vector3.UP * (1.45 + 0.14 * sin(t * 2.6) - (0.2 if ending else 0.0))
			rig.head_w = smoothstep(0.0, 0.4, t)
			rig.snout = face + Vector3.DOWN * 0.06
			rig.snout_w = rig.head_w
			rig.gape = 0.05 + 0.06 * sin(t * 2.6)
			rig.limp = 1.0 if ending else 0.5
			rig.look = 0.0
		"recover":
			if buckled != "":
				if t > -0.1:
					buckled = ""
				else:
					var r := face.cross(Vector3.UP) * (1.0 if buckled.ends_with("r") else -1.0)
					var front := buckled.begins_with("arm")
					rig.dip = Vector3.DOWN * 1.15 + r * 0.5
					rig.tip = Vector2(0.20 if front else -0.16, 0.26 if buckled.ends_with("r") else -0.26)
					rig.soft = 11.0
					rig.reach[("paw_" if front else "hock_") + buckled.right(1)] = [_feet() + r * (2.5 if front else 2.2) + face * (0.4 if front else -4.6) + Vector3.UP * 0.5, 1.0]
					rig.head_to = _feet() + face * 5.4 + r * 1.6 + Vector3.UP * 2.3
					rig.head_w = 0.85
					rig.snout = face + r * 0.4 + Vector3.DOWN * 0.1
					rig.snout_w = 0.7
					rig.gape = 0.35
		"roar" when gait != null:      # down to where he stands, and into his face
			var k3: Vector3 = g.player.global_position
			var rel3 := _to_kael()
			var in_ := smoothstep(0.15, 0.75, t) * (1.0 - smoothstep(2.6, 3.1, t))
			var bl := smoothstep(0.75, 0.95, t) * (1.0 - smoothstep(2.3, 2.7, t))
			rig.head_to = _feet() + rel3.normalized() * clampf(rel3.length() - 4.3, 2.6, 5.9) + Vector3.UP * (3.1 - 0.35 * bl + 0.12 * sin(life * 31.0) * bl)
			rig.head_w = in_ * 0.95
			rig.snout = (k3 + Vector3.UP * (0.4 + 2.2 * bl) - (rig.at["skull"] as Vector3)).normalized()      # the upper jaw lifts: he looks down its throat
			rig.snout_w = in_
			rig.gape = 0.12 * in_ + 0.62 * bl
			rig.head_soft = 10.0
			if bl > 0.5:
				var way_ := rel3.normalized()
				g.combat.kick_cape(way_ * 13.0)
				g.cam_shake = maxf(g.cam_shake, 0.42)
				if rel3.length() < 13.0 and _once("blown%d" % phase):      # the breath of it drives him back over the stone
					g.push_vel += way_ * 9.0
				if puff_t <= 0.0:
					puff_t = 0.09
					g.combat.fx.burst("dust", (rig.mouth as Vector3) * Vector3(1, 0, 1) + Vector3.UP * (C.y + randf_range(0.3, 1.6)) + way_.cross(Vector3.UP) * randf_range(-1.6, 1.6), way_, 1.2)
				puff_t -= delta
		"roar":
			rig.gape = 0.3
			rig.snout = _to_kael().normalized() + Vector3.DOWN * 0.1
			rig.snout_w = 0.5

## The leg it stands on goes from under it: down on that side, its head within reach.
func _buckle(leg: String) -> void:
	buckled = leg
	leg_cd = 11.0
	fb.worn[leg] = 0.0
	hurts["buckled"] = int(hurts.get("buckled", 0)) + 1
	_stop_attack()
	chain.clear()
	state = "recover"
	t = -1.9
	hurt_cd = 2.2
	_play("Hurt", true, 0.55, 0.1)
	var c = g.combat
	c.sfx("warden_stagger", head_point(), 4.0, 1.12)
	c.weigh("heavy")
	c.duel.add(46.0)
	get_tree_timer(0.28, func():
		var p: Vector3 = rig.at[("paw_" if leg.begins_with("arm") else "hock_") + leg.right(1)]
		c.fx.burst("dust", Vector3(p.x, C.y, p.z), Vector3.UP, 2.2)
		c.fx.burst("stone", Vector3(p.x, C.y, p.z), Vector3.UP, 1.2)
		c.sfx("dragon_step", p, 5.0, 0.7)
		g.cam_shake = maxf(g.cam_shake, 0.45))

# --- The way in ----------------------------------------------------------------------------------------
## Seen from his shoulder, start to end: its shadow comes over the floor, then it does; it wheels, and comes down before him.
func _come(k: Vector3, to: Vector3, over: Vector3) -> void:
	entering = true
	enter_t = 0.0
	roared = false
	came = to
	from_k = k + Vector3.DOWN * 0.9
	ahead_ = over
	state = "air"
	g.player.rotation.y = atan2(-over.x, -over.z)
	g.camera_yaw = g.player.rotation.y
	g.combat.finisher._quiet()
	g.motion_lock = true
	var r := over.cross(Vector3.UP)
	_fly([k - over * 50.0 + Vector3.UP * 24.0, k - over * 26.0 + Vector3.UP * 15.0, k + over * 6.0 + Vector3.UP * 10.5, to + over * 13.0 + r * 5.0 + Vector3.UP * 15.0, to + over * 6.0 + Vector3.UP * 9.0, to], 31.0, "enter")
	shade = MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.size = Vector2(34, 19)
	shade.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.004, 0.006, 0.016, 0.95)
	m.albedo_texture = _puff_tex()
	m.disable_fog = true
	shade.material_override = m
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.world_root.add_child(shade)
	g.combat.giant.shot(40.0, func(_x: float) -> Vector3:
			var u := smoothstep(0.0, 1.2, enter_t) if state == "air" else 1.0
			var v := smoothstep(0.35, 1.3, t) if state in ["land", "roar"] else 0.0
			return from_k - over * (lerpf(2.7, 2.3, u) + 1.2 * v) + r * (0.95 + 0.35 * v) + Vector3.UP * (1.35 - 0.45 * v),
		func(_x: float) -> Vector3:
			var body_ := _feet() + Vector3.UP * 3.2
			var sky_ := from_k + over * 13.0 + Vector3.UP * 7.0
			var w := smoothstep(0.0, 12.0, (body_ - from_k).dot(over))
			var on_ := body_.lerp(head_point(), 0.45)
			if state != "air":
				on_ = (_feet() + Vector3.UP * 4.0).lerp(head_point(), 0.4)
			var floor_ := from_k + over * 6.0 + Vector3.UP * 0.6      # its shadow first, over the stones
			return floor_.lerp(sky_, smoothstep(-27.0, -9.0, (body_ - from_k).dot(over))).lerp(on_, w),
		{"fov": 62.0, "in": 0.01, "out": 1.0, "hold": false})

func _tick_enter(delta: float) -> void:
	enter_t += delta
	g.motion_lock = true
	g.player.velocity = Vector3.ZERO
	g.player_iframes = maxf(g.player_iframes, 0.3)
	var c = g.combat
	var skip: bool = enter_t > 0.7 and (Input.is_key_pressed(KEY_ESCAPE) or Input.is_key_pressed(KEY_F) or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))
	if is_instance_valid(shade):
		var p := _feet()
		shade.global_position = Vector3(p.x, C.y + 0.16, p.z) + ahead_ * 21.0 * (1.0 - smoothstep(-20.0, 8.0, (p - from_k).dot(ahead_)))      # low sun: it runs before it
		shade.rotation.y = atan2(-face.x, -face.z)
		var near_ := clampf(1.25 - (p.y - C.y) / 40.0, 0.0, 1.0)
		shade.transparency = 1.0 - near_ * (1.0 if state == "air" else 0.0)
		shade.visible = Vector2(shade.global_position.x - C.x, shade.global_position.z - C.z).length() < 31.0 and state == "air"
	var along := (_feet() - from_k).dot(ahead_)
	if along > -14.0 and _once("near"):
		c.sfx("wing_beat", from_k + Vector3.UP * 8.0, 5.0, 0.72)
		c.kick_cape(ahead_ * 14.0)
	if along > -2.0 and _once("over"):
		c.kick_cape(ahead_ * 20.0 + Vector3.DOWN * 6.0)
		c.sfx("warden_effort", from_k + Vector3.UP * 9.0, 5.0, 0.8)
		g.cam_shake = maxf(g.cam_shake, 0.4)
		for q in 5:
			c.fx.burst("dust", from_k + ahead_ * (1.0 + q * 1.6) + ahead_.cross(Vector3.UP) * randf_range(-2, 2), ahead_ + Vector3.UP * 0.2, 1.5)
	if state == "land" and t > 0.45 and _once("down"):
		c.kick_cape(-ahead_ * 22.0 + Vector3.UP * 4.0)
		c.weigh("stagger")
		c.sfx("dragon_land", _feet(), 7.0, 0.85)
		g.cam_shake = maxf(g.cam_shake, 1.0)
	if state == "roar":
		rig.snout = ((from_k + Vector3.UP * 1.4) - rig.at["skull"]).normalized()
		rig.snout_w = smoothstep(0.3, 0.9, t)
		rig.head_to = _feet() + face * 6.2 + Vector3.UP * (5.2 if gait == null else lerpf(4.4, 3.1, smoothstep(0.3, 1.0, t)))
		if gait != null:      # it does not sit for its name: it comes on while it is said
			vel = vel.lerp(face * (2.4 if t > 0.25 and t < 2.5 and _to_kael().length() > 9.5 else 0.0), 1.0 - exp(-delta * 4.0))
			g.enemy.global_position += vel * delta
		rig.head_w = smoothstep(0.4, 1.1, t) * 0.8
		rig.gape = 0.45 * smoothstep(0.7, 1.0, t) * (1.0 - smoothstep(2.3, 2.7, t))
		if t > 0.75 and t < 2.4:
			c.kick_cape(-ahead_ * 13.0)
			g.cam_shake = maxf(g.cam_shake, 0.42)
			if puff_t <= 0.0:
				puff_t = 0.09
				c.fx.burst("dust", from_k + ahead_ * randf_range(1.0, 5.0) + ahead_.cross(Vector3.UP) * randf_range(-3, 3), -ahead_ + Vector3.UP * 0.1, 1.3)
			puff_t -= delta
		if t > 0.7 and _once("name"):
			c.sfx("warden_roar", head_point(), 7.0)
			_card("THE ASTRAL WARDEN")
	if skip and state != "roar" or skip and t > 0.3:
		_solid(true)
		_set_feet(came)
		face = -ahead_
		pitch = 0.0
		bank = 0.0
		super._to_chase(0.6)
	if state == "roar" and t > 2.75:
		super._to_chase(0.5)
	if state not in ["air", "land", "roar", "arrive"]:
		_begun()

func _enter_roar() -> void:
	if g.combat.lock_target == null and g.combat._legacy != null:
		g.combat.lock_target = g.combat._legacy
	state = "roar"
	t = 0.0
	face = -ahead_
	_play("Roar", true, 1.1, 0.25)

func _begun() -> void:
	entering = false
	puff_t = 0.0
	g.motion_lock = false
	g.combat.finisher._loud()
	g.combat.giant.release()
	if is_instance_valid(shade):
		shade.queue_free()
	if is_instance_valid(card):
		var cd := card
		cd.create_tween().tween_property(cd, "modulate:a", 0.0, 0.5)
		get_tree_timer(0.7, func(): if is_instance_valid(cd): cd.queue_free())
	rig.head_w = 0.0
	rig.snout_w = 0.0
	if music == null:
		music = preload("res://scripts/combat/boss_music.gd").make(g, "warden")
		music.phase(1)

## It has come down hard on the floor and cannot get up at once.
func _broke() -> void:
	var c = g.combat
	pitch = 0.0
	_boom(_feet() + face * 2.0, 5.0)
	c.clash.upheave(_feet(), 11.0, 22, Color("#7d8696"))
	for i in 7:
		c.fx.burst("dust", _feet() + face * (4.0 - i * 1.5) + face.cross(Vector3.UP) * randf_range(-3, 3), face + Vector3.UP * 0.6, 2.8)
	g.cam_shake = maxf(g.cam_shake, 1.0)
	c.weigh("finisher")
	c.kick_cape((g.player.global_position - _pos()).normalized() * 16.0)
	c.sfx("warden_stagger", head_point(), 6.0)
	air_cd = 24.0
	_play("Stagger", true, 1.0, 0.12)
	_open(5.0)
	log_air.append("crash")

# --- Two bodies, one move ----------------------------------------------------------------------------
var held_down := true          # its feet are on the floor in this scene
func _enter_pair() -> void:
	_stop_attack()
	_hush()
	state = "paired"
	t = 0.0
	buckled = ""
	steps.clear()
	held_down = true
	rig.reach.clear()
	rig.look = 0.0
	view_p = g.player.global_position
	if music != null:
		music.duck = 1.0

func _floor(p: Vector3) -> Vector3: return Vector3(p.x, C.y, p.z)
func _leave_pair(next_: String, cool: float) -> void:
	if music != null:
		music.duck = 0.0
	rig.head_soft = 7.0
	rig.soft = 6.0
	if g.enemy_dead or state != "paired":
		return
	g.combat.duel.broken_t = 0.0
	state = next_
	t = -cool

## Kael has the end of the chain. He sets his feet; it climbs against him; the chain wins.
func haul_move() -> Dictionary:
	_enter_pair()
	held_down = false
	log_air.append("hauled")
	passes = 0
	fell = fell or phase == 3
	var c = g.combat
	var d0 := _feet()
	var e0 := _floor(links.end_())
	var from: Vector3 = _floor(g.player.global_position)
	var to_d := ((d0 - e0) * Vector3(1, 0, 1))
	var way := to_d.normalized() if to_d.length() > 1.0 else ahead_
	var land := _floor(e0 + way * 11.0)
	if Vector2(land.x - C.x, land.z - C.z).length() > 25.0:
		land = _in_ring(land, 25.0)
	var rt := way.cross(Vector3.UP)
	var far := from.distance_to(e0)
	var T := {"take": clampf(far / 7.0, 0.12, 0.45)}
	T["set"] = T["take"] + 0.3
	T["heave"] = T["set"] + 0.75
	T["down"] = T["heave"] + 0.72
	T["end"] = T["down"] + 0.55
	var hold := func(x: float) -> Vector3:
		return e0 - way * (0.5 + 1.0 * _ease(T["set"], T["heave"], x) + 1.3 * _ease(T["heave"], T["heave"] + 0.35, x))
	var fist := func(x: float) -> Vector3:
		return (hold.call(x) as Vector3) + way * lerpf(0.62, 0.30, _ease(T["heave"], T["heave"] + 0.3, x)) + Vector3.UP * lerpf(1.25, 0.92, _ease(T["heave"], T["heave"] + 0.3, x)) + rt * 0.08
	return {"secs": T["end"], "in": 0.35, "out": 0.7, "hud": false, "T": T,
		"feet": func(x: float) -> Transform3D:
			_hauled(x, T, d0, land, way)
			links.held = fist.call(x) if x > T["take"] else Vector3.INF
			if x < T["take"]:
				return DragonBody.stand(from.lerp(hold.call(0.0), _ease(0.0, T["take"], x)), way, way)
			return DragonBody.stand(hold.call(x), way, way),
		"body": func(x: float) -> Array:
			if x < T["take"]:
				return ["pair_run", "guard", "Sprint_Loop", fposmod(x, 0.66), 1.0]
			return ["ladder", "guard", "Push_Loop", 0.2 + 0.25 * sin(x * 3.0), 1.0],
		"limbs": func(x: float) -> Dictionary:
			var f: Vector3 = fist.call(x)
			var up: Vector3 = ((links.p[links.N - 3] as Vector3) - f).normalized()
			return {"w": _ease(T["take"] - 0.08, T["take"] + 0.1, x) * (1.0 - _ease(T["down"], T["down"] + 0.3, x)), "hand_r": f, "hand_l": f + up * 0.34,
				"foot_l": (hold.call(x) as Vector3) + way * 0.45 - rt * 0.2 + Vector3.UP * 0.10, "foot_r": (hold.call(x) as Vector3) - way * 0.35 + rt * 0.22 + Vector3.UP * 0.12},
		"tilt": func(x: float) -> Quaternion:
			return Quaternion(Vector3.RIGHT, 0.30 * _ease(T["take"], T["set"], x) + 0.26 * _ease(T["heave"] - 0.1, T["heave"] + 0.25, x) - 0.56 * _ease(T["down"] - 0.1, T["end"], x)),
		"beats": [
			[T["take"], func(): c.sfx("chain_haul", g.player.global_position, 2.0)],
			[T["set"], func():
				c.sfx("warden_pain", head_point(), 5.0)
				c.sfx("kael_effort", g.player.global_position, 1.0, 0.85)
				g.cam_shake = maxf(g.cam_shake, 0.3)],
			[T["heave"], func():
				c.sfx("kael_effort", g.player.global_position, 4.0, 0.75)
				c.sfx("chain_haul", g.player.global_position, 5.0, 0.8)
				c.fx.burst("dust", hold.call(T["heave"]), way, 1.6)],
			[T["down"], func():
				links.held = Vector3.INF
				_solid(true)
				held_down = true
				_boom(land + face * 1.5, 5.0)
				for i in 8:
					c.fx.burst("dust", land + face * (4.0 - i) + face.cross(Vector3.UP) * randf_range(-4, 4), -way * 0.4 + Vector3.UP * 0.7, 2.8)
				c.weigh("finisher")
				g.cam_shake = maxf(g.cam_shake, 1.0)
				c.kick_cape(-way * 17.0)
				c.sfx("warden_stagger", head_point(), 6.0)
				_play("Stagger", true, 1.0, 0.1)
				g._damage_enemy(80.0, "HAULED DOWN")]],
		"eye": func(x: float) -> Vector3:
			var h: Vector3 = hold.call(x)
			return h - way * lerpf(4.1, 4.7, _ease(T["set"], T["down"], x)) + rt * 1.9 + Vector3.UP * lerpf(1.25, 1.55, _ease(T["heave"], T["down"], x)),
		"look": func(x: float) -> Vector3:
			var h: Vector3 = hold.call(x)
			return (h + way * 5.0 + Vector3.UP * 2.0).lerp(_feet() + Vector3.UP * 3.0, lerpf(0.34, 0.6, _ease(T["heave"], T["down"], x))),
		"fov": func(_x: float) -> float: return 63.0,
		"done": func():
			links.held = Vector3.INF
			_leave_pair("stagger", 0.0)
			if not g.enemy_dead and not doomed:
				_open(5.0)
				air_cd = 24.0
				log_air.append("crash")
				if phase == 3:
					fell = true}

func _hauled(x: float, T: Dictionary, d0: Vector3, land: Vector3, way: Vector3) -> void:
	var u := _ease(T["set"], T["heave"], x)
	var v := clampf((x - T["heave"]) / (T["down"] - T["heave"]), 0.0, 1.0)
	var p := d0 + way * 1.6 * u + Vector3.UP * (1.0 * sin(u * PI * 2.5) * (1.0 - v) + 0.8 * u)
	var q := pow(v, 1.9)
	_set_feet(Vector3(lerpf(p.x, land.x, smoothstep(0.0, 1.0, v)), lerpf(p.y, land.y, q), lerpf(p.z, land.z, smoothstep(0.0, 1.0, v))))
	face = face.slerp(-way, 1.0 - exp(-0.07)).normalized() if face.dot(way) < 0.98 else -way
	if x < T["heave"] and ap.current_animation != "Fly":
		_play("Fly", true, 1.7, 0.2)
	if x > T["heave"] and _once("fall"):
		_play("Hurt", true, 0.7, 0.15)
	pitch = lerpf(pitch, (0.35 * u - 0.75 * sin(v * PI * 0.9)) * (1.0 if x < T["down"] else 0.0), 0.12)
	bank = lerpf(bank, 0.5 * sin(v * PI) if v > 0.0 else 0.16 * sin(x * 11.0), 0.12)
	rig.fold = 0.0
	rig.limp = 0.0
	if x > T["down"]:
		pitch = lerpf(pitch, 0.0, 0.3)
		bank = lerpf(bank, 0.0, 0.3)
		rig.dip = Vector3.DOWN * 0.8
		rig.head_to = _feet() + face * 5.8 + Vector3.UP * 1.45
		rig.head_w = 1.0
		rig.snout = face
		rig.snout_w = 1.0
		rig.fold = 0.4

## Its head is on the floor. Kael gets a hand on the brow and holds it there, and puts the sword in its eye. It takes him
## up with it, and throws him.
func grab_move() -> Dictionary:
	_enter_pair()
	var c = g.combat
	var from: Vector3 = _floor(g.player.global_position)
	var fw := face
	var rt := face.cross(Vector3.UP)
	var skull0: Vector3 = rig.at["skull"]
	var s: float = signf((from - skull0).dot(rt)) if absf((from - skull0).dot(rt)) > 0.4 else c.paired.open_side(skull0, rt, 5.5, 1.0)
	var eye_k := "eye_r" if s > 0.0 else "eye_l"
	var rest := _feet() + fw * 5.7 + rt * s * 0.4 + Vector3.UP * 1.36      # where the skull is held
	var eye_at := func() -> Vector3: return (rig.at[eye_k] as Vector3) + rt * s * 0.12
	var mark := func(_x: float) -> Vector3: return _floor(rest + fw * 1.30 + rt * s * 1.55)
	var r := clampf(from.distance_to(mark.call(0.0)) / 7.5, 0.25, 0.8)
	var T := {"hold": r + 0.12, "drag": r + 0.62, "back": r + 0.95, "in": r + 1.22, "twist": r + 1.72, "up": r + 2.02, "off": r + 2.42, "land": r + 3.0}
	T["end"] = T["land"] + 0.55
	var into := func() -> Vector3: return (-rt * s * 0.86 - Vector3.UP * 0.34 - fw * 0.22).normalized()
	var hilt := func(x: float) -> Vector3:
		var out := lerpf(0.75, 1.55, _ease(T["drag"], T["back"] + 0.1, x)) if x < T["in"] - 0.09 else lerpf(1.55, 0.52, clampf((x - T["in"] + 0.09) / 0.09, 0.0, 1.0))
		out -= 0.14 * _ease(T["twist"] - 0.05, T["twist"], x)
		return (eye_at.call() as Vector3) - (into.call() as Vector3) * out
	var clung := func(_x: float) -> Vector3: return (hilt.call(T["up"]) as Vector3) + rt * s * 0.35 + Vector3.DOWN * 1.25
	var let_ := [Vector3.ZERO]
	var goal := _floor(_in_ring(_floor(rest + fw * 2.6 + rt * s * 6.2), 28.0))
	return {"secs": T["end"], "in": 0.4, "out": 0.8,
		"feet": func(x: float) -> Transform3D:
			_pinned(x, T, rest, fw, rt, s)
			var m: Vector3 = mark.call(x)
			if x < r:
				var k := _ease(0.0, r, x) * 0.5 + 0.5 * x / r
				var mid := (from + m) * 0.5 + rt * s * 0.9
				return DragonBody.stand(DragonBody.round_(from, mid, m, k), DragonBody.round_(from, mid, m, k + 0.06) - from if k < 0.6 else -rt * s, -rt * s)
			if x < T["up"]:
				return DragonBody.stand(m + rt * s * 0.25 * _ease(T["drag"], T["back"], x) - rt * s * 0.3 * _ease(T["in"] - 0.1, T["in"], x), -rt * s, -rt * s)
			if x < T["off"]:
				let_[0] = m.lerp(clung.call(x), _ease(T["up"], T["up"] + 0.14, x))
				return DragonBody.stand(let_[0], -rt * s, -rt * s)
			var v := clampf((x - T["off"]) / (T["land"] - T["off"]), 0.0, 1.0)
			return DragonBody.stand((let_[0] as Vector3).lerp(goal, v) + Vector3.UP * sin(v * PI) * 1.0 * (1.0 if v < 1.0 else 0.0) + (rt * s * 0.7) * _ease(T["land"], T["end"], x), -rt * s, -rt * s),
		"body": func(x: float) -> Array:
			if x < r:
				return ["pair_run", "guard", "Sprint_Loop", fposmod(x * 1.05, 0.66), 1.0]
			if x < T["back"]:
				return ["ladder", "guard", "Push_Loop", 0.3 + 0.2 * sin(x * 5.0), 1.0]
			if x < T["in"] - 0.09:
				return ["pair_lift", "guard", "Sword_Attack", lerpf(4.0, 8.6, _ease(T["back"], T["in"] - 0.1, x)) / 30.0, 1.0]
			if x < T["off"]:
				return ["pair_lift", "guard", "Sword_Attack", lerpf(8.6, 11.4, clampf((x - T["in"] + 0.09) / 0.1, 0.0, 1.0)) / 30.0, 1.0]
			if x < T["land"]:
				return ["pair_air", "air", "Jump_Loop", fposmod(x, 0.8), 1.0]
			return ["pair_land", "step", "Jump_Land", (5.0 + (x - T["land"]) * 30.0) / 30.0, 1.0],
		"limbs": func(x: float) -> Dictionary:
			if x > T["off"] or x < r - 0.1:
				return {}
			var w := _ease(r - 0.1, r + 0.08, x) * (1.0 - _ease(T["off"] - 0.08, T["off"], x))
			var brow: Vector3 = (eye_at.call() as Vector3) + Vector3.UP * 0.20 - fw * 0.42 + rt * s * 0.22
			var out := {"w": w, "hand_l": brow}
			if x > T["drag"]:
				out["hand_r"] = hilt.call(x)
				out["blade"] = into.call()
			if x > T["twist"] - 0.12:
				out["both"] = true
				out.erase("hand_l")
			return out,
		"tilt": func(x: float) -> Quaternion:
			return Quaternion(Vector3.RIGHT, -0.16 * _ease(r, T["hold"], x) - 0.20 * _ease(T["in"] - 0.08, T["in"], x) + 0.36 * _ease(T["up"], T["off"], x) + 0.25 * _ease(T["off"], T["off"] + 0.2, x) - 0.25 * _ease(T["land"] - 0.2, T["land"], x)),
		"beats": [
			[r, func():
				c.sfx("guard", rig.at["skull"], 0.0, 0.7)
				c.sfx("kael_effort", g.player.global_position, 1.0, 0.85)],
			[T["hold"] + 0.1, func(): c.sfx("warden_effort", head_point(), 3.0, 1.1)],
			[T["drag"], func(): c.fx.burst("dust", _floor(rig.at["teeth"]), Vector3.UP, 1.8)],
			[T["in"] - 0.16, func():
				c.sfx("kael_effort", g.player.global_position, 4.0, 0.8)
				c.sfx("swing_heavy", g.player.global_position, 2.0)],
			[T["in"], func():
				var p: Vector3 = eye_at.call()
				_bleed_at(p, rt * s, 3.2)
				_bleed_at(p, rt * s + Vector3.UP, 2.4)
				c.sfx("flesh_tear", p, 6.0, 0.7)
				c.sfx("warden_pain", head_point(), 7.0, 0.85)
				rig.jolt("yaw", 9.0 * s)
				c.finisher.bare = true
				c.duel._finishing_blow()
				c.finisher.bare = false],
			[T["twist"], func():
				_bleed_at(eye_at.call(), rt * s, 2.6)
				c.sfx("flesh_tear", rig.at["skull"], 5.0, 0.9)
				g.cam_shake = maxf(g.cam_shake, 0.3)],
			[T["up"], func():
				c.sfx("warden_roar", head_point(), 7.0, 1.1)
				c.sfx("wing_beat", _pos(), 4.0)
				_play("Roar", true, 1.5, 0.2)],
			[T["off"], func():
				_bleed_at(eye_at.call(), rt * s, 2.0)
				c.sfx("sword_draw", g.player.global_position, 2.0)
				c.sfx("kael_pain", g.player.global_position, -2.0)],
			[T["land"], func():
				c.fx.burst("dust", goal, rt * s, 1.8)
				c.sfx("iron_step", goal, 2.0, 0.8)
				g.cam_shake = maxf(g.cam_shake, 0.25)]],
		"eye": func(x: float) -> Vector3:
			var u := _ease(T["up"] - 0.1, T["land"], x)
			var m: Vector3 = mark.call(0.0)
			return m + fw * lerpf(3.7, 5.2, u) + rt * s * lerpf(1.9, 6.0, u) + Vector3.UP * lerpf(1.55, 1.9, u),
		"look": func(x: float) -> Vector3:
			var u := _ease(T["up"] - 0.1, T["off"], x) * (1.0 - _ease(T["off"] + 0.2, T["land"] + 0.2, x))
			var k: Vector3 = g.player.global_position
			return (k + Vector3.UP * 0.35 - rt * s * 0.75).lerp((rig.at["skull"] as Vector3).lerp(k, 0.4), u * 0.8),
		"fov": func(x: float) -> float: return 50.0 + 12.0 * _ease(T["up"] - 0.1, T["off"], x),
		"done": func(): _leave_pair("recover", 0.5)}

func _pinned(x: float, T: Dictionary, rest: Vector3, fw: Vector3, rt: Vector3, s: float) -> void:
	face = fw
	rig.fold = 0.4
	rig.head_w = 1.0
	rig.snout_w = 1.0
	rig.head_soft = 10.0
	var up_ := _ease(T["up"], T["off"], x) * (1.0 - _ease(T["land"], T["end"], x) * 0.5)
	# It heaves against the hand on its brow, and is put down again.
	var fight := (_ease(T["hold"], T["hold"] + 0.18, x) - _ease(T["drag"] - 0.16, T["drag"], x)) * 0.62
	rig.head_to = rest + Vector3.UP * (fight + 5.6 * up_ - 0.25 * _ease(T["drag"] - 0.1, T["drag"], x)) - fw * 2.2 * up_ - rt * s * (0.5 * _ease(T["in"], T["in"] + 0.12, x))
	rig.snout = (fw + rt * s * (0.10 * sin(x * 9.0)) - rt * s * 0.35 * _ease(T["in"], T["in"] + 0.15, x) + Vector3.DOWN * 0.10 + Vector3.UP * 0.5 * up_).normalized()
	rig.gape = 0.04 + 0.36 * _ease(T["in"], T["in"] + 0.1, x)
	rig.dip = Vector3.DOWN * 0.8 * (1.0 - up_)
	rig.fold = 0.5 * (1.0 - up_)

## The end. It is down on its chest. Kael goes up by the horns onto its neck; it gets up once more with him on it and
## tries to be rid of him; he climbs back to the crown of its head, and drives the sword in, and leans on it. Its legs go,
## and he rides it down to the floor. One view.
func kill_move() -> Dictionary:
	_enter_pair()
	ending = true
	var c = g.combat
	var from: Vector3 = _floor(g.player.global_position)
	var fw := face
	var rt := face.cross(Vector3.UP)
	var o := _feet()
	var low := o + fw * 5.6 + Vector3.UP * 1.3
	var s: float = signf((from - low).dot(rt)) if absf((from - low).dot(rt)) > 0.6 else c.paired.open_side(o + fw * 4.0 + Vector3.UP * 2.0, rt, 9.0, 1.0)
	var foot := _floor(low - fw * 0.5 + rt * s * 1.9)
	var r := clampf(from.distance_to(foot) / 7.5, 0.3, 0.9)
	var T := {"hop": r + 0.18, "on": r + 0.72, "rise": r + 0.95, "high": r + 1.75, "slip": r + 2.05, "back": r + 3.05, "top": r + 3.55, "lift": r + 3.85, "in": r + 4.15, "push": r + 4.75, "go": r + 5.05, "down": r + 5.85, "out": r + 6.65, "step": r + 7.0, "off": r + 7.45}
	T["end"] = T["off"] + Feel.HOLD_SHOT
	# Up its neck, over its horns, off its side with one hand on a horn, and back onto the crown of its head.
	var where := func(x: float) -> float:
		return 3.2 + 0.55 * _ease(T["on"] + 0.1, T["high"], x) + 0.42 * _ease(T["back"] - 0.25, T["top"], x)
	var off_ := func(x: float) -> float: return _ease(T["slip"] - 0.16, T["slip"] + 0.14, x) * (1.0 - _ease(T["back"] - 0.32, T["back"] + 0.1, x))
	var horn := func() -> Vector3:
		var n: Array = rig.on_neck(3.86)
		return (n[0] as Vector3) + (n[2] as Vector3) * 0.92 + (n[3] as Vector3) * s * 0.42
	var seat := func(x: float) -> Vector3:
		var n: Array = rig.on_neck(where.call(x))
		var v := clampf((n[1] as Vector3).y, 0.0, 1.0)
		var sit: Vector3 = (n[0] as Vector3) + (n[2] as Vector3) * (0.70 + 0.2 * v) - Vector3.UP * (0.7 * v + 0.30 * _ease(T["in"] - 0.1, T["in"], x) + 0.22 * _ease(T["push"] - 0.1, T["push"], x) - 0.5 * _ease(T["out"], T["step"], x))
		var hang: Vector3 = (horn.call() as Vector3) + rt * s * 0.42 - Vector3.UP * (1.95 + 0.10 * sin(x * 9.0)) - fw * 0.25 * sin((x - T["slip"]) * 4.6)
		return sit.lerp(hang, off_.call(x)) + Vector3.UP * 0.35 * sin(PI * _ease(T["back"] - 0.32, T["back"] + 0.1, x))
	var wound := func() -> Vector3:
		var n: Array = rig.on_neck(4.40)
		return (n[0] as Vector3) + (n[2] as Vector3) * 0.62
	var into := func() -> Vector3:
		var n: Array = rig.on_neck(4.40)
		return (-(n[2] as Vector3) + (n[1] as Vector3) * 0.22).normalized()
	var hilt := func(x: float) -> Vector3:
		var out := lerpf(0.9, 1.62, _ease(T["top"], T["lift"], x)) if x < T["in"] - 0.09 else lerpf(1.62, 0.72, clampf((x - T["in"] + 0.09) / 0.09, 0.0, 1.0))
		out -= 0.40 * _ease(T["push"] - 0.08, T["push"], x)
		out += 1.2 * _ease(T["out"], T["step"], x)
		return (wound.call() as Vector3) - (into.call() as Vector3) * out
	var last_ := _floor(low + fw * 0.3 + rt * s * 3.1)
	return {"secs": T["end"], "in": 0.5, "out": 1.6, "T": T, "s": s,
		"feet": func(x: float) -> Transform3D:
			_ridden(x, T, o, low, fw, rt, s)
			if x < r:
				var mid := (from + foot) * 0.5 + rt * s * 1.1
				var k := smoothstep(0.0, 1.0, x / r) * 0.5 + 0.5 * x / r
				return DragonBody.stand(DragonBody.round_(from, mid, foot, k), DragonBody.round_(from, mid, foot, k + 0.05) - DragonBody.round_(from, mid, foot, k) if k < 0.85 else -rt * s, fw)
			if x < T["hop"]:
				return DragonBody.stand(foot, -rt * s, fw)
			var st: Vector3 = seat.call(x)
			if x < T["on"]:
				var k2 := clampf((x - T["hop"]) / (T["on"] - T["hop"]), 0.0, 1.0)
				return DragonBody.stand(foot.lerp(st, smoothstep(0.0, 1.0, k2)) + Vector3.UP * sin(k2 * PI) * 0.7, (-rt * s).lerp(fw, k2), fw)
			if x < T["step"]:
				return DragonBody.stand(st, fw, fw)
			var k3 := clampf((x - T["step"]) / (T["off"] - T["step"]), 0.0, 1.0)
			return DragonBody.stand(st.lerp(last_, smoothstep(0.0, 1.0, k3)) + Vector3.UP * sin(k3 * PI) * 0.35, fw.lerp(-rt * s, _ease(0.4, 1.0, k3)), fw),
		"body": func(x: float) -> Array:
			if x < r:
				return ["pair_run", "guard", "Sprint_Loop", fposmod(x * 1.05, 0.66), 1.0]
			if x < T["on"]:
				return ["pair_jump", "air", "Jump_Start", minf((6.0 + (x - r) * 30.0) / 30.0, 1.2), 1.0]
			if x < T["top"]:
				return ["ladder", "guard", "Idle_Loop", 0.0, 1.0]
			if x < T["in"] - 0.09:
				return ["pair_lift", "guard", "Sword_Attack", lerpf(4.0, 8.6, _ease(T["top"], T["in"] - 0.15, x)) / 30.0, 1.0]
			if x < T["step"]:
				return ["pair_lift", "guard", "Sword_Attack", lerpf(8.6, 11.4, clampf((x - T["in"] + 0.09) / 0.1, 0.0, 1.0)) / 30.0, 1.0]
			if x < T["off"] + 0.4:
				return ["pair_land", "step", "Jump_Land", (4.0 + maxf(0.0, x - T["off"] + 0.1) * 28.0) / 30.0, 1.0]
			return ["pair_rest", "gesture", "Sword_Idle", fposmod(x, 1.6), 0.6],
		"limbs": func(x: float) -> Dictionary:
			if x < T["on"] - 0.18 or x > T["step"] + 0.1:
				return {}
			var u: float = where.call(x)
			var n: Array = rig.on_neck(u)
			var v := clampf((n[1] as Vector3).y, 0.0, 1.0)
			var f: Array = rig.on_neck(u - 0.6 * v)
			var o_: float = off_.call(x)
			var out := {"w": _ease(T["on"] - 0.18, T["on"], x) * (1.0 - _ease(T["step"], T["step"] + 0.1, x))}
			if o_ < 0.5:
				out["foot_r"] = (f[0] as Vector3) + (f[3] as Vector3) * 0.36 + (f[2] as Vector3) * 0.78 - (f[1] as Vector3) * 0.18
				out["foot_l"] = (f[0] as Vector3) - (f[3] as Vector3) * 0.36 + (f[2] as Vector3) * 0.78 + (f[1] as Vector3) * 0.12
			var climb := sin(x * 7.0) * 0.16
			var h1: Array = rig.on_neck(u + 0.5 + climb)
			var h2: Array = rig.on_neck(u + 0.5 - climb)
			if o_ > 0.12:
				out["hand_l"] = horn.call()
				out["hand_r"] = (horn.call() as Vector3) + fw * 0.16 + Vector3.DOWN * lerpf(0.75, 0.02, _ease(T["slip"] + 0.45, T["slip"] + 0.65, x))      # one hand, then two
				return out
			if x < T["top"]:
				out["hand_l"] = (h1[0] as Vector3) - (h1[3] as Vector3) * 0.24 + (h1[2] as Vector3) * 0.80
				out["hand_r"] = (h2[0] as Vector3) + (h2[3] as Vector3) * 0.24 + (h2[2] as Vector3) * 0.80
			else:
				out["hand_r"] = hilt.call(x)
				out["blade"] = into.call()
				if x < T["out"] + 0.2:
					out["both"] = true
			return out,
		"tilt": func(x: float) -> Quaternion:
			var on_ := _ease(T["on"] - 0.1, T["on"], x) * (1.0 - _ease(T["step"], T["off"], x))
			return Quaternion(Vector3.RIGHT, (-0.42 * (1.0 - _ease(T["back"], T["top"], x)) + 0.12 * _ease(T["top"], T["lift"], x) - 0.42 * _ease(T["in"] - 0.1, T["in"], x) - 0.16 * _ease(T["push"] - 0.1, T["push"], x) + 0.46 * _ease(T["out"], T["step"], x)) * on_ * (1.0 - float(off_.call(x)))),
		"beats": [
			[T["hop"], func():
				c.sfx("kael_effort", g.player.global_position, 1.0)
				c.fx.burst("dust", foot, Vector3.UP, 1.2)],
			[T["on"], func(): c.sfx("guard", g.player.global_position, 0.0, 0.8)],
			[T["rise"], func():
				c.sfx("warden_roar", head_point(), 7.0, 0.92)
				c.sfx("wing_beat", _pos(), 5.0, 0.8)
				_play("Idle", true, 1.0, 0.5)
				c.fx.burst("dust", _floor(o + fw * 2.0), Vector3.UP, 2.6)
				g.cam_shake = maxf(g.cam_shake, 0.5)],
			[T["slip"], func():
				c.sfx("kael_pain", g.player.global_position, 0.0, 1.05)
				c.sfx("warden_effort", head_point(), 5.0, 1.1)
				g.cam_shake = maxf(g.cam_shake, 0.35)],
			[T["back"] - 0.35, func(): c.sfx("kael_effort", g.player.global_position, 2.0, 0.9)],
			[T["in"] - 0.2, func():
				c.sfx("kael_effort", g.player.global_position, 5.0, 0.75)
				c.sfx("swing_heavy", g.player.global_position, 3.0)],
			[T["in"], func(): _skull(wound.call(), into.call(), 1.0)],
			[T["push"], func(): _skull(wound.call(), into.call(), 1.7)],
			[T["go"], func():
				c.sfx("warden_death", head_point(), 7.0)
				_play("Stagger", true, 1.0, 0.45)
				g.enemy.velocity = Vector3.ZERO],
			[T["go"] + 0.35, func(): c.sfx("dragon_step", _feet(), 6.0, 0.6)],
			[T["down"], func():
				var p := _floor(rig.at["teeth"])
				_boom(p, 4.2)
				for i in 9:
					c.fx.burst("dust", _floor(o + fw * (7.0 - i * 1.1) + rt * randf_range(-2.5, 2.5)), rt * randf_range(-1, 1) + Vector3.UP * 0.5, 3.0)
				c.weigh("finisher")
				g.cam_shake = maxf(g.cam_shake, 1.0)
				ap.speed_scale = 0.0],
			[T["down"] + 0.12, func(): _bleed_at(wound.call(), Vector3.UP, 2.0)],
			[T["out"] + 0.1, func():
				c.sfx("sword_draw", g.player.global_position, 2.0, 0.8)
				_bleed_at(wound.call(), Vector3.UP + rt * s * 0.4, 1.6)],
			[T["off"], func(): c.sfx("iron_step", g.player.global_position, -2.0, 0.9)]],
		"eye": func(x: float) -> Vector3:
			var k: Vector3 = g.player.global_position
			view_p = view_p.lerp(k, 1.0 - exp(-get_physics_step() * 7.0))
			var ride := _ease(r, T["high"], x) * (1.0 - _ease(T["go"], T["down"], x))
			var end_ := _ease(T["go"] + 0.2, T["off"], x)
			var close := _ease(T["back"], T["lift"], x) * (1.0 - _ease(T["go"], T["down"], x))
			var p := view_p + rt * s * (lerpf(4.6, 4.3, ride) - 0.9 * close + 2.6 * end_) + fw * (lerpf(1.0, 2.5, ride) + 0.5 * close + 2.4 * end_) + Vector3.UP * (lerpf(0.7, 0.2, ride) + 0.5 * close)
			p.y = maxf(p.y, C.y + lerpf(1.3, 1.7, end_))
			return p,
		"look": func(x: float) -> Vector3:
			var end_ := _ease(T["go"] + 0.2, T["off"], x)
			return (view_p + fw * 0.55 + Vector3.UP * 0.25).lerp(_floor(o + fw * 4.0) + Vector3.UP * 1.9, end_ * 0.72),
		"fov": func(x: float) -> float: return 54.0 - 8.0 * _ease(T["top"], T["in"], x) + 6.0 * _ease(T["go"], T["down"], x),
		"done": func():
			if g.enemy_dead or not is_instance_valid(g.enemy):
				return
			g._damage_enemy(g.enemy_health + 100.0, "FINISHING BLOW")}

func get_physics_step() -> float: return 1.0 / maxf(30.0, Engine.get_frames_per_second())

func _ridden(x: float, T: Dictionary, o: Vector3, low: Vector3, fw: Vector3, rt: Vector3, s: float) -> void:
	face = fw
	var up_ := _ease(T["rise"], T["high"], x) * (1.0 - pow(clampf((x - T["go"]) / (T["down"] - T["go"]), 0.0, 1.0), 1.8))
	var wild := _ease(T["high"] - 0.1, T["high"] + 0.2, x) * (1.0 - _ease(T["back"], T["top"], x))
	var hurt := _ease(T["in"], T["in"] + 0.1, x) * (1.0 - _ease(T["in"] + 0.1, T["push"], x)) + _ease(T["push"], T["push"] + 0.1, x) * (1.0 - _ease(T["push"] + 0.1, T["go"] + 0.2, x))
	var high := o + fw * 4.5 + Vector3.UP * 8.3
	rig.head_w = 1.0
	rig.snout_w = 1.0
	rig.head_soft = 9.0
	rig.head_to = low.lerp(high, up_) + rt * (2.1 * sin((x - T["high"]) * 5.2) * wild) + Vector3.UP * (0.6 * sin((x - T["high"]) * 8.0) * wild + 0.7 * hurt) - fw * 0.6 * hurt + fw * 1.3 * sin(PI * clampf((x - T["go"]) / (T["down"] - T["go"]), 0.0, 1.0))
	rig.snout = (fw + rt * 0.55 * cos((x - T["high"]) * 5.2) * wild + Vector3.UP * (0.02 + 0.22 * hurt)).normalized()
	rig.gape = 0.22 * wild + 0.45 * hurt + 0.04
	rig.soft = 5.0 if x < T["go"] else 9.0
	var fall := pow(clampf((x - T["go"]) / (T["down"] - T["go"]), 0.0, 1.0), 1.6)
	rig.dip = Vector3.DOWN * lerpf(lerpf(1.35, 0.0, _ease(T["rise"], T["high"], x)), 1.75, fall)
	rig.tip = Vector2(0.0, -0.16 * s * fall)
	rig.fold = lerpf(lerpf(0.5, 0.0, _ease(T["rise"], T["high"], x)), 0.3, fall)
	rig.limp = 1.0 if x > T["go"] else 0.0

## In through the crown of its head. What it was made of comes out.
func _skull(p: Vector3, d: Vector3, k: float) -> void:
	var c = g.combat
	c.weigh("finisher", d)
	_bleed_at(p, -d, 2.6 * k)
	_bleed_at(p, -d + Vector3.UP * 0.6, 2.0 * k)
	c.sfx("flesh_tear", p, 6.0, 0.7)
	c.sfx("hit_metal_heavy", p, 2.0, 0.6)
	c.sfx("warden_pain", head_point(), 6.0, 0.8 / maxf(1.0, k * 0.7))
	for i in int(5 * k):      # the lightning it was holding goes to ground through its own bones
		var e := _floor(p + Vector3(randf_range(-6, 6), 0, randf_range(-6, 6)))
		storm.bolt(p, e + Vector3.UP * 0.1, 0.16, 0.3, false, 2, 0.10)
	_flash(0.2)

## Nothing holds it up now. It lies as it fell; the chain goes slack; after a while it goes back to being sky.
func _lie_still(where: Transform3D) -> void:
	body_root.get_parent().remove_child(body_root)
	g.world_root.add_child(body_root)
	body_root.global_transform = where
	body_root.rotation.x = 0.0
	body_root.rotation.z = 0.0
	rig.quiet = true
	rig.ground = true
	ap.speed_scale = 0.0
	g.combat.finisher._loud()
	if music != null and is_instance_valid(music):
		music.leave()
		music = null
	var br := body_root
	var fx = g.combat.fx
	var ms := model.find_children("*", "MeshInstance3D", true, false)
	for m in ms:
		if m.material_overlay == edge:
			m.material_overlay = null
	var ln = links
	if is_instance_valid(ln):
		ln.held = Vector3.INF
		ln.lead = Vector3.INF
		ms.append(ln)
	var glow_ := glow
	var o := _floor(where.origin)
	var fw := face
	var tw := br.create_tween()
	tw.tween_method(func(_x: float):
		if is_instance_valid(ln):
			ln.step(1.0 / 60.0), 0.0, 1.0, 1.5)
	tw.parallel().tween_property(glow_, "light_energy", 0.0, 3.0)
	for s0 in skins:      # the light goes out of the hide: a pale thing in full sun would burn white
		tw.parallel().tween_property(s0, "albedo_color", s0.albedo_color * Color(0.42, 0.46, 0.54, 1.0), 2.4)
		tw.parallel().tween_property(s0, "emission_energy_multiplier", s0.emission_energy_multiplier * 0.15, 2.4)
	var told: bool = g.get("story") != null and not GameState.has_flag("cine.warden_end.seen")
	if told:
		g.story.chapters[2].dragon_end(rig, fw)
	tw.tween_interval(26.0 if told else 2.6)
	for i in range(14):
		tw.tween_callback(func(): fx.burst("ichor_light", o + fw * randf_range(-6, 6) + fw.cross(Vector3.UP) * randf_range(-3, 3) + Vector3.UP * randf_range(0.5, 2.5), Vector3.UP, 1.8))
		tw.tween_interval(0.22)
	tw.parallel().tween_method(func(x: float):
		for m in ms:
			if is_instance_valid(m):
				(m as GeometryInstance3D).transparency = x, 0.0, 1.0, 3.2)
	tw.tween_callback(func():
		if is_instance_valid(ln):
			ln.queue_free()
		br.queue_free())
