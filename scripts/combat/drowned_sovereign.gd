extends "res://scripts/combat/boss_scene.gd"
## Queen Maris, the Drowned Sovereign, in the Pearl Court. She is giving a party and it has not finished.
##  I   The Host (to 66%): ankle deep. Long courtly sweeps, and her guests cross the floor in lines; they do not see him,
##      and whoever stands in the figure is danced over. She sends low waves along the floor.
##  II  The Queen (to 32%): the water comes to the waist and slows him. Five daises stand out of it; she takes away the one
##      he is on. Her people close round her, smiling, and a blade that finds her finds them first: it does nothing but make her
##      cry out. One of the four court bells, struck, lets the water down, and they drift off, and she can be hurt.
##  III The Mother: the walls come in. The last bell tolls by itself, and each time it does the night begins again and so does
##      she. It is not rung. It is cut down: two chains, made fast at the floor. After that there is no more evening left.
## She is not finished with the sword. She sits down, and the rest is said (chapter5.gd).

const Lent := preload("res://scripts/combat/lent_moves.gd")
const Cast := preload("res://scripts/world/sanctuary/character_model.gd")
const TIDE := Color(0.50, 0.92, 0.86)
const DX := ["DxIdle", "DxWalk", "DxBack", "DxRun", "DxS1", "DxS2", "DxCut", "DxRise", "DxChain", "DxLong", "DxLeap", "DxStep", "DxCast", "DxCast3", "DxHitB", "DxReel"]
const FX := ["FxStab", "FxSlash", "FxSmash", "FxThrust"]
const ANKLE := 13.9
const WAIST := 14.68
const KNEE := 14.1
const AGAIN := 21.0              # seconds of evening between two strokes of the last bell

var pal                        # palace.gd: her court
var told := {}
var guests: Array = []         # those round her: {"n", "m", "an"}
var lines: Array = []          # {"couples": [{"n", "models"}], "o", "d", "x", "warn", "hit"}
var waves: Array = []          # {"n", "o", "d", "x", "w", "hit"}
var spouts: Array = []         # {"pos", "left"}
var line_t := 3.0
var spout_t := 3.0
var dais_t := 5.0
var toll_t := AGAIN
var parted := 0.0              # seconds her people stay away
var bell_down := false
var again := 0                 # times the evening began again
var cried := 0
var rung := 0
var danced := 0
var washed := 0
var wall_cd := 0.0
var doomed := false
var ending := false
var _fresh := ""

func model_path() -> String: return preload("res://scripts/character/cast_look.gd").newest("res://assets/characters/cast/maris.glb")      # `--cast1`: as she was first
func model_scale() -> float: return 1.10
func radius() -> float: return 0.62
func voice() -> String: return "ilyra"
func heft() -> float: return 1.1
func butt() -> float: return 0.42
func star_size() -> float: return 0.75
func weapon_hand() -> String: return "hand_r"
func trail_color() -> Color: return Color(0.55, 0.95, 0.90, 0.5)
func throws_kael() -> bool: return false
func fling() -> float: return 0.0 if state in ["sit"] else 3.0
func drops() -> bool: return false
func breaks_ground() -> bool: return false
func flesh() -> Array:
	return [["thigh.L", "shin.L", 0.16], ["thigh.R", "shin.R", 0.16], ["shin.L", "foot.L", 0.13], ["shin.R", "foot.R", 0.13], ["hips", "chest", 0.22], ["chest", "neck", 0.22], ["neck", "head", 0.14],
		["upper_arm.L", "forearm.L", 0.10], ["forearm.L", "hand.L", 0.09], ["upper_arm.R", "forearm.R", 0.10], ["forearm.R", "hand.R", 0.09]]

var schooled := false
var speared := false            # the trident used as one: both hands on the shaft
func loops() -> Array: return ["DxIdle", "DxWalk", "DxBack", "DxRun", "DxS1", "DxS2"]
func gaits() -> Dictionary:
	return {"idle": ["DxIdle", 0.0], "walk": ["DxWalk", 1.46], "back": ["DxBack", 1.1], "run": ["DxRun", 3.97], "left": ["DxS2", 1.06], "right": ["DxS1", 1.19]} if schooled else super.gaits()
func walk_speed() -> float: return [2.3, 2.2, 2.9][phase - 1]
func run_speed() -> float: return [4.8, 4.2, 5.4][phase - 1] if schooled else 0.0
func run_from() -> float: return 5.5
func near() -> float: return 3.0
func circles() -> bool: return schooled
func hold_chance() -> float: return [0.26, 0.30, 0.40][phase - 1]
func phase_at() -> Array: return [0.66, 0.32]
func intro_clip() -> String: return "Roar"
func death_clip() -> String: return "Yield"
func flinch_clip(kind: String) -> String:
	if not schooled:
		return super.flinch_clip(kind)
	return "" if kind == "light" else "DxHitB" if kind == "heavy" else "DxReel"

func lend_moves() -> void:
	schooled = borrow("duelist.glb", DX)
	speared = schooled and borrow("folk.glb", FX) and has_clip("FxStab")
	for lib in ap.get_animation_library_list():      # what stands for a roar in a queen: the trident lifted, and the sea with it
		var l: AnimationLibrary = ap.get_animation_library(lib)
		if l.has_animation("Cast") and not has_clip("Roar"):
			l.add_animation("Roar", (l.get_animation("Cast") as Animation).duplicate())
	if not has_clip("Roar"):
		push_warning("sovereign: nothing to stand for a roar")

func events() -> Dictionary:
	if not schooled:
		return {"Attack1": [[0.45, "a_on"], [0.62, "a_off"]], "Attack2": [[0.55, "b_on"], [0.75, "b_off"]], "Leap": [[0.95, "o_on"], [1.10, "o_off"]], "Cast": [[0.9, "wave"]]}
	return {
		"FxStab": [[0.80, "l_on"], [0.98, "l_off"]],
		"FxSlash": [[0.64, "c_on"], [0.82, "c_off"]],
		"FxThrust": [[0.62, "r_on"], [0.80, "r_off"]],
		"FxSmash": [[0.90, "m_on"], [1.06, "m_off"]],
		"DxCut": [[0.52, "c_on"], [0.68, "c_off"]],
		"DxRise": [[0.74, "r_on"], [0.90, "r_off"]],
		"DxChain": [[0.58, "x_on"], [0.75, "x_off"], [1.14, "y_on"], [1.31, "y_off"], [2.36, "z_on"], [2.54, "z_off"]],
		"DxLong": [[0.68, "l_on"], [0.86, "l_off"]],
		"DxStep": [[0.48, "s_on"], [0.65, "s_off"]],
		"DxLeap": [[1.10, "o_on"], [1.26, "o_off"]],
		"DxCast": [[1.70, "wave"]],
		"DxCast3": [[2.30, "spouts"]],
	}

func attacks() -> Array:
	if not schooled:
		return [{"id": "cut", "clip": "Attack1", "min": 0.0, "max": 3.6, "weight": 1.2, "cool": 0.6, "step": 1.6, "turn": 2.8, "strikes": [{"on": "a_on", "off": "a_off", "zone": [-0.3, 3.4, 1.8], "dmg": 17.0}]},
			{"id": "sweep", "clip": "Attack2", "min": 0.0, "max": 4.0, "weight": 1.0, "cool": 0.7, "step": 1.6, "turn": 2.4, "strikes": [{"on": "b_on", "off": "b_off", "zone": [-0.3, 3.6, 2.2], "dmg": 24.0, "heavy": true}]},
			{"id": "plunge", "clip": "Leap", "min": 2.4, "max": 9.0, "weight": 1.0, "cool": 0.8, "cd": 6.0, "turn": 2.0, "strikes": [{"on": "o_on", "off": "o_off", "zone": [-0.4, 3.2, 1.5], "dmg": 30.0, "heavy": true, "red": true}]},
			{"id": "wave", "clip": "Cast", "min": 4.0, "max": 24.0, "weight": 1.2, "cool": 0.5, "cd": 6.0, "turn": 2.0, "strikes": []}]
	var out := [
		{"id": "cut", "clip": "DxCut", "min": 0.0, "max": 3.6, "weight": 1.2, "cool": 0.35, "speed": 1.05, "step": 1.6, "turn": 3.2, "strikes": [{"on": "c_on", "off": "c_off", "zone": [-0.3, 3.4, 1.8], "dmg": 16.0}]},
		{"id": "rise", "clip": "DxRise", "min": 0.0, "max": 3.8, "weight": 1.0, "cool": 0.45, "speed": 1.12, "step": 1.6, "turn": 2.8, "strikes": [{"on": "r_on", "off": "r_off", "zone": [-0.3, 3.5, 1.6], "dmg": 21.0, "heavy": true}]},
		# a figure of three: the third is the one she means
		{"id": "figure", "clip": "DxChain", "min": 0.0, "max": 4.0, "weight": 1.1, "cool": 0.8, "cd": 6.0, "speed": 1.12, "step": 1.8, "turn": 2.8,
			"strikes": [{"on": "x_on", "off": "x_off", "zone": [-0.3, 3.4, 1.9], "dmg": 11.0}, {"on": "y_on", "off": "y_off", "zone": [-0.3, 3.4, 1.9], "dmg": 12.0}, {"on": "z_on", "off": "z_off", "zone": [-0.3, 3.6, 2.0], "dmg": 23.0, "heavy": true}]},
		{"id": "thrust", "clip": "DxLong", "min": 2.4, "max": 6.2, "weight": 1.3, "cool": 0.5, "cd": 3.0, "speed": 1.05, "step": 3.4, "turn": 2.4, "strikes": [{"on": "l_on", "off": "l_off", "zone": [-0.3, 4.2, 1.0], "dmg": 23.0}]},
		{"id": "step", "clip": "DxStep", "min": 0.0, "max": 3.4, "weight": 0.9, "cool": 0.3, "cd": 3.0, "speed": 1.1, "step": 2.0, "turn": 3.4, "strikes": [{"on": "s_on", "off": "s_off", "zone": [-0.3, 3.3, 1.5], "dmg": 15.0}]},
		{"id": "plunge", "clip": "DxLeap", "min": 2.6, "max": 9.5, "weight": 1.2, "cool": 0.8, "cd": 6.0, "turn": 2.0, "speed": 1.05, "strikes": [{"on": "o_on", "off": "o_off", "zone": [-0.5, 3.2, 1.5], "dmg": 31.0, "heavy": true, "red": true}]},
		{"id": "wave", "clip": "DxCast", "min": 4.0, "max": 30.0, "weight": 1.3, "cool": 0.4, "cd": 6.5, "turn": 2.4, "speed": 1.55, "red": true, "strikes": []},
	]
	if speared:
		var as_spear := {"cut": "FxSlash", "rise": "FxThrust", "thrust": "FxStab"}
		for a in out:
			if as_spear.has(a["id"]):
				a["clip"] = as_spear[a["id"]]
		out.append({"id": "butt", "clip": "FxSmash", "min": 0.0, "max": 3.2, "weight": 0.9, "cool": 0.6, "cd": 5.0, "speed": 1.05, "step": 1.6, "turn": 2.6, "strikes": [{"on": "m_on", "off": "m_off", "zone": [-0.3, 3.2, 1.3], "dmg": 24.0, "heavy": true}]})
	if grasp != null and grasp.can() and phase != 2:      # in the second part her hands are full of other people
		out.append({"id": "seize", "clip": "DxWalk", "min": 1.6, "max": 5.6, "weight": 1.4 if phase == 3 else 1.0, "cool": 0.6, "cd": 15.0, "red": true, "strikes": []})
	if phase > 1:
		out.append({"id": "spouts", "clip": "DxCast3", "min": 3.0, "max": 30.0, "weight": 1.0, "cool": 0.4, "cd": 10.0, "turn": 1.6, "speed": 1.7, "strikes": []})
	return out

func setup(game, visual: Node3D) -> bool:
	if not super.setup(game, visual) or ap == null:
		return false
	g.combat.giant.g = g
	if g.far != null:
		pal = g.far.find_child("Palace", true, false)
	if pal != null:
		pal.court_reset()
		for d in pal.daises:
			g.enemy.add_collision_exception_with(d["body"])
	_cut_sword()
	if speared:
		preload("res://scripts/combat/shaft.gd").fit(model, ap)
	if music == null:
		music = preload("res://scripts/combat/boss_music.gd").make(g, "ilyra")
		music.phase(1)
	grasp = preload("res://scripts/combat/grasp.gd").new(self, "dance")
	face = Vector3(0, 0, -1) if _to_kael().length() < 0.5 else _to_kael().normalized()
	return true

func mid() -> Vector3: return pal.mid() if pal != null else Vector3(0, 13.6, 1932)
func reach() -> float: return pal.reach() if pal != null else 28.0
func floor_y() -> float: return 13.6
func ground(p: Vector3) -> float: return pal.ground(p) if pal != null else floor_y()
func water_y() -> float: return float(g.far.water.level("court")) if g.far != null and g.far.get("water") != null else 13.9
func _line(who: String, words: String) -> void:
	if g.get("subs") != null:
		g.subs.now(who, words, 3.4)
func _tell(id: String, who: String, words: String) -> void:
	if not told.has(id):
		told[id] = true
		_line(who, words)

# ------------------------------------------------------------------------------------------- what can hurt her
func shielded() -> bool: return phase == 2 and parted <= 0.0 and not guests.is_empty()

func damage_scale() -> float:
	if doomed or state == "sit":
		return 0.0
	if shielded():
		return 0.10
	return super.damage_scale() * (1.35 if phase == 2 else 1.45 if phase == 3 and bell_down else 1.0)

func on_strike(info: Dictionary) -> void:
	if shielded():
		cried += 1
		if hurt_cd <= 0.0:
			hurt_cd = 0.8
			g.combat.sfx(voice() + "_pain", fb.at("head") if fb != null else _pos(), 2.0, 1.15)
			g.push_vel -= _to_kael().normalized() * -2.6
		g.combat.fx.burst("frost", info.get("pos", _pos()), Vector3.UP, 1.2)
		if cried == 1:
			_line("MARIS", "Don't! That's Perrin!")
		elif cried == 5:
			_tell("bells", "VOICE", "Not her. The bells, Kael. Strike one of the bells.")
		return
	super.on_strike(info)

func break_stance(secs: float) -> bool:
	if state == "sit" or shielded():
		return false
	return super.break_stance(secs)

## For a player who has understood it (tools/combat): where to stand, and whether to swing there.
func lure(k: Vector3) -> Vector3:
	if pal == null or doomed:
		return Vector3.INF
	if shielded():
		var best := Vector3.INF
		for b in pal.bells:
			if float(b["t"]) <= 0.0 and (best == Vector3.INF or b["at"].distance_to(k) < best.distance_to(k)):
				best = b["at"]
		return best + (mid() - best).normalized() * 2.2 if best != Vector3.INF else best
	if phase == 3 and not bell_down and pal.closed >= 1.0:
		var best := Vector3.INF
		for e in pal.ropes:
			if not e["cut"] and (best == Vector3.INF or e["at"].distance_to(k) < best.distance_to(k)):
				best = e["at"]
		return best + (mid() - best).normalized() * 1.5 if best != Vector3.INF else best
	return Vector3.INF
func lure_act() -> bool: return true

func report() -> String:
	return "bells rung %d, struck through her people %d, danced over %d, washed %d, the evening began again %d times, last bell down %s" % [rung, cried, danced, washed, again, bell_down]

func hazards() -> Array:
	var out := []
	var k: Vector3 = g.player.global_position
	for q in spouts:
		out.append({"pos": q["pos"], "r": 1.9, "left": q["left"]})
	for w in waves:
		var rel: Vector3 = (k - (w["o"] as Vector3)) * Vector3(1, 0, 1)
		var f := rel.dot(w["d"])
		if not w["hit"] and f > float(w["x"]) - 0.6 and f < float(w["x"]) + 7.0:
			var side: Vector3 = (w["d"] as Vector3).cross(Vector3.UP)
			out.append({"pos": k - side * (1.0 if rel.dot(side) >= 0.0 else -1.0) * 0.4, "r": float(w["w"]) if absf(rel.dot(side)) < float(w["w"]) + 0.6 else 0.0, "left": 0.3})
	for l in lines:
		for c in l["couples"]:
			var at: Vector3 = (c["n"] as Node3D).global_position
			var rel: Vector3 = (k - at) * Vector3(1, 0, 1)
			var f := rel.dot(l["d"])
			if f > -0.6 and f < 4.5 and absf(rel.dot((l["d"] as Vector3).cross(Vector3.UP))) < 1.7:
				out.append({"pos": at + (l["d"] as Vector3) * f, "r": 1.7, "left": 0.4})
	if grasp != null:
		out.append_array(grasp.hazard())
	return out

# ------------------------------------------------------------------------------------------- her guests
func _guest(kind: String, clip := "Walk", speed := 0.7) -> Array:
	var n := Node3D.new()
	g.world_root.add_child(n)
	var m := Cast.spawn(n, kind, Vector3.ZERO, 1.0)
	if m != null:
		Cast.play(m, clip, false, 0.1, speed)
	return [n, m]

## Couples in a line, across the floor and out through the other wall.
func _send_line() -> void:
	var k: Vector3 = g.player.global_position
	var an := randf() * TAU
	var d := Vector3(sin(an), 0, cos(an))
	var side := d.cross(Vector3.UP)
	var rel := (k - mid()) * Vector3(1, 0, 1)
	var off := side * clampf(rel.dot(side) + randf_range(-1.0, 1.0), -reach() * 0.75, reach() * 0.75)
	var half := sqrt(maxf(1.0, reach() * reach() - off.length_squared()))
	var o := mid() + off - d * (half + 1.0)
	var couples := []
	for i in 4:
		var h := Node3D.new()
		g.world_root.add_child(h)
		var models := []
		for s in [-1.0, 1.0]:
			var e := _guest(["sea_guest", "sea_dancer", "sea_guest_b"][(i + int(s > 0)) % 3])
			(e[0] as Node3D).reparent(h, false)
			(e[0] as Node3D).position = Vector3(s * 0.46, 0, 0)
			(e[0] as Node3D).rotation.y = PI * 0.5 * s
			models.append(e[1])
		h.global_position = o - d * i * 5.6
		h.visible = false
		couples.append({"n": h, "hit": false})
	lay(mid() + off, 2.4, half * 2.0, true, 1.5, false, atan2(d.x, d.z))
	g.combat.sfx("tell_red", o + Vector3.UP, -6.0, 1.3)
	lines.append({"couples": couples, "o": o, "d": d, "x": 0.0, "warn": 1.1, "far": half * 2.0 + 2.0})
	_tell("host", "MARIS", "Do take your places. They're waiting for you.")

func _tick_lines(delta: float) -> void:
	var k: Vector3 = g.player.global_position
	for i in range(lines.size() - 1, -1, -1):
		var l: Dictionary = lines[i]
		l["warn"] = float(l["warn"]) - delta
		if float(l["warn"]) > 0.0:
			continue
		l["x"] = float(l["x"]) + delta * (7.2 if phase == 1 else 6.4)
		var left := false
		for j in 4:
			var c: Dictionary = l["couples"][j]
			var n: Node3D = c["n"]
			var x := float(l["x"]) - j * 5.6
			var p: Vector3 = (l["o"] as Vector3) + (l["d"] as Vector3) * x
			n.visible = x > 0.0 and x < float(l["far"])
			left = left or x < float(l["far"])
			n.global_position = Vector3(p.x, ground(p), p.z)
			n.rotation.y += delta * 4.2
			if not n.visible:
				continue
			if fmod(x, 1.5) < delta * 7.0:
				g.combat.fx.ring(Vector3(p.x, water_y() + 0.03, p.z), 1.4, Color(0.8, 0.95, 0.9, 0.4), 0.7)
			var rel: Vector3 = (k - p) * Vector3(1, 0, 1)
			if not c["hit"] and rel.length() < 1.25 and absf(k.y - 0.9 - ground(p)) < 1.4 and not g.player_dead:
				c["hit"] = true
				var res: String = g.boss_blow(12.0 * hit_scale, l["d"], {"ranged": true, "unblockable": true})
				event_log.append(["dance:" + res, "strike", state, t])
				if res == "hit":
					danced += 1
					g.push_vel += (l["d"] as Vector3) * 7.0
		if not left:
			_drop_line(i)

func _drop_line(i: int) -> void:
	for c in lines[i]["couples"]:
		if is_instance_valid(c["n"]):
			(c["n"] as Node).queue_free()
	lines.remove_at(i)

func _gather() -> void:
	for i in 7:
		var e := _guest(["sea_guest", "sea_dancer", "sea_guest_b"][i % 3], "Walk", 0.55)
		guests.append({"n": e[0], "m": e[1], "an": TAU * i / 7.0, "r": 9.0})

func _tick_guests(delta: float) -> void:
	if guests.is_empty():
		return
	var c := _feet()
	for q in guests:
		var n: Node3D = q["n"]
		q["r"] = move_toward(float(q["r"]), 13.0 if parted > 0.0 else 1.65, delta * (2.4 if parted > 0.0 else 5.5))
		q["an"] = float(q["an"]) + delta * (0.25 if parted > 0.0 else 0.85)
		var p := c + Vector3(sin(q["an"]), 0, cos(q["an"])) * float(q["r"])
		var o := (p - mid()) * Vector3(1, 0, 1)
		p = mid() + o.limit_length(reach() - 1.2)
		n.global_position = Vector3(p.x, ground(p), p.z)
		n.rotation.y = float(q["an"]) + (PI * 0.5 if parted <= 0.0 else PI)

func _ring_bell(i: int) -> void:
	rung += 1
	pal.toll_bell(i)
	g.play_rumble()
	if phase != 2:
		return
	parted = 14.0
	g.far.water.to("court", ANKLE - 0.1, 1.6)
	_stop_attack()
	_unmark()
	state = "stagger"
	t = 0.0
	stagger_len = 2.8
	_play("DxReel" if schooled else "Stagger", true, 0.8, 0.12)
	g.combat.sfx(voice() + "_stagger", fb.at("head"), 4.0)
	g.combat.duel.add(40.0)
	_tell("drift", "MARIS", "Come back. Come back, it's early!")

# ------------------------------------------------------------------------------------------- the water
static var _crest: ArrayMesh
static func _crest_mesh() -> ArrayMesh:
	if _crest == null:      # a curling crest, one metre long, one high, scaled to what is wanted
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var prof := [Vector2(-0.75, 0.0), Vector2(-0.40, 0.32), Vector2(-0.12, 0.72), Vector2(0.14, 0.98), Vector2(0.40, 0.92), Vector2(0.50, 0.74)]
		for i in 20:
			for j in 5:
				var q := []
				for e in [[0, 0], [1, 0], [1, 1], [0, 1]]:
					var u: float = (i + e[0]) / 20.0
					var pr: Vector2 = prof[j + e[1]]
					var hgt := 0.45 + 0.55 * sin(u * PI)
					q.append([Vector3(u - 0.5, pr.y * hgt, -pr.x - 0.35 * sin(u * PI)), Vector2(u, (j + e[1]) / 5.0)])
				for n in [0, 1, 2, 0, 2, 3]:
					st.set_uv(q[n][1])
					st.add_vertex(q[n][0])
		st.generate_normals()
		_crest = st.commit()
	return _crest

func _wave(d: Vector3, wide: float) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = _crest_mesh()
	var m := ShaderMaterial.new()
	m.shader = preload("res://assets/shaders/water_wave.gdshader")
	m.set_shader_parameter("seed", randf() * 9.0)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.world_root.add_child(mi)
	mi.scale = Vector3(wide * 2.0, 0.2, 1.4)
	mi.rotation.y = atan2(-d.x, -d.z)
	waves.append({"n": mi, "m": m, "o": _feet() + d * 1.4, "d": d, "x": 0.0, "w": wide, "hit": false})

func _tick_water(delta: float) -> void:
	var k: Vector3 = g.player.global_position
	for i in range(waves.size() - 1, -1, -1):
		var w: Dictionary = waves[i]
		var was: float = w["x"]
		w["x"] = was + (12.5 if phase < 3 else 14.5) * delta
		var p: Vector3 = (w["o"] as Vector3) + (w["d"] as Vector3) * float(w["x"])
		var out := (p - mid()).length() > reach() - 0.8
		var n: MeshInstance3D = w["n"]
		n.global_position = Vector3(p.x, water_y() - 0.12, p.z)
		n.scale.y = minf(1.25, 0.2 + float(w["x"]) * 0.35)
		w["m"].set_shader_parameter("k", clampf(1.0 - (float(w["x"]) - 24.0) / 3.0, 0.0, 1.0))
		if int(was / 1.6) != int(float(w["x"]) / 1.6):
			g.combat.fx.burst("frost", n.global_position + Vector3.UP * 0.8, (w["d"] as Vector3) * 0.5 + Vector3.UP, 1.1)
		var rel: Vector3 = (k - (w["o"] as Vector3)) * Vector3(1, 0, 1)
		var f := rel.dot(w["d"])
		if not w["hit"] and f > was - 0.5 and f < float(w["x"]) + 0.4 and absf(rel.dot((w["d"] as Vector3).cross(Vector3.UP))) < float(w["w"]) and k.y - 0.9 < water_y() + 0.75 and not g.player_dead:
			w["hit"] = true
			var res: String = g.boss_blow(20.0 * hit_scale, w["d"], {"ranged": true, "unblockable": true, "heavy": true})
			event_log.append(["wave:" + res, "strike", state, t])
			if res == "hit":
				washed += 1
				g.push_vel += (w["d"] as Vector3) * 6.0
		if out or float(w["x"]) > 27.0:
			g.combat.fx.burst("frost", n.global_position + Vector3.UP * 0.4, Vector3.UP, 2.0)
			n.queue_free()
			waves.remove_at(i)
	for i in range(spouts.size() - 1, -1, -1):
		var v: Dictionary = spouts[i]
		v["left"] = float(v["left"]) - delta
		if float(v["left"]) > 0.0:
			continue
		spouts.remove_at(i)
		var p: Vector3 = v["pos"]
		_jet(p)
		var rel: Vector3 = (k - p) * Vector3(1, 0, 1)
		if rel.length() < 1.9 and not g.player_dead:
			event_log.append(["spout:" + String(g.boss_blow(20.0 * hit_scale, rel if rel.length() > 0.1 else face, {"ranged": true, "unblockable": true, "heavy": true})), "strike", state, t])

func _spout_at(p: Vector3, secs: float) -> void:
	var o := (p - mid()) * Vector3(1, 0, 1)
	p = mid() + o.limit_length(reach() - 1.8)
	p.y = maxf(ground(p), water_y())
	lay(p, 3.8, 3.8, true, secs)
	spouts.append({"pos": p, "left": secs})

func _jet(p: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.05
	cm.bottom_radius = 0.50
	cm.height = 1.0
	cm.radial_segments = 72
	cm.rings = 28
	cm.cap_top = false
	cm.cap_bottom = false
	mi.mesh = cm
	var m := ShaderMaterial.new()
	m.shader = preload("res://assets/shaders/water_wave.gdshader")
	m.set_shader_parameter("jet", 1.0)
	m.set_shader_parameter("seed", randf() * 9.0)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.world_root.add_child(mi)
	mi.global_position = p
	mi.scale = Vector3(1.2, 0.1, 1.2)
	var core := MeshInstance3D.new()      # and a tighter one inside it
	core.mesh = cm
	core.material_override = m
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	core.scale = Vector3(0.55, 1.15, 0.55)
	core.rotation.y = 1.7
	mi.add_child(core)
	var tw: Tween = mi.create_tween()
	tw.tween_method(func(x: float):
		mi.scale = Vector3(lerpf(1.5, 1.0, x), lerpf(0.4, 5.2, ease(x, 0.4)), lerpf(1.5, 1.0, x))
		mi.global_position.y = p.y + mi.scale.y * 0.5, 0.0, 1.0, 0.22)
	tw.tween_method(func(x: float):
		mi.scale = Vector3(1.0 + 0.5 * x, 5.2 * (1.0 - x * x), 1.0 + 0.5 * x)
		mi.global_position.y = p.y + mi.scale.y * 0.5
		m.set_shader_parameter("k", 1.0 - x * 0.6), 0.0, 1.0, 0.75)
	tw.tween_callback(mi.queue_free)
	for i in 3:
		g.combat.fx.burst("frost", p + Vector3.UP * (0.5 + i * 1.3), Vector3.UP, 2.4)
	g.combat.fx.ring(p + Vector3.UP * 0.05, 3.2, Color(0.8, 0.96, 0.92, 0.8), 0.6)
	g.combat.sfx("slam", p, 1.0, 1.25)
	g.combat.sfx("spirit", p, 1.0, 0.7)
	g.cam_shake = maxf(g.cam_shake, 0.22)

## The wall is the sea, and it is not a wall to lean on.
func _keep_in(delta: float) -> void:
	wall_cd = maxf(0.0, wall_cd - delta)
	if pal == null or g.player_dead:
		return
	var o: Vector3 = (g.player.global_position - mid()) * Vector3(1, 0, 1)
	var over := o.length() - (reach() - 0.9)
	if over <= 0.0:
		return
	var inn := -o.normalized()
	g.push_vel += inn * minf(60.0 * delta, 3.0)
	if over > 0.8:
		g.player.global_position += inn * (over - 0.8)
	if wall_cd <= 0.0 and phase == 3:
		wall_cd = 1.6
		g.push_vel += inn * 7.0
		g.hazard_damage(7.0, "THE SEA LEANS IN")

func _move(v: Vector3, delta: float) -> void:
	var o: Vector3 = (_feet() - mid()) * Vector3(1, 0, 1)
	var edge_ := reach() - 1.6
	if o.length() > edge_:
		var over := clampf(o.length() - edge_, 0.0, 3.0)
		var inn := -o.normalized()
		v = v.slide(inn) if v.dot(inn) < 0.0 else v
		v += inn * (1.5 + 3.0 * over)
	super._move(v, delta)
	var e: CharacterBody3D = g.enemy
	var gy := ground(_feet())
	if e.global_position.y < gy + HALF:      # up on to a dais as if it were a stair
		e.global_position.y = move_toward(e.global_position.y, gy + HALF, delta * 6.0) if e.global_position.y > gy + HALF - 1.6 else gy + HALF
		e.velocity.y = 0.0

# ------------------------------------------------------------------------------------------- the shape of it
func on_phase(n: int) -> void:
	for i in range(lines.size() - 1, -1, -1):
		_drop_line(i)
	spouts.clear()
	if n == 2:
		speed_mul = 1.06
		_gather()
		dais_t = 6.0
		spout_t = 4.0
		if pal != null:
			pal.raise(true)
			g.far.water.to("court", WAIST, 3.0)
	else:
		speed_mul = 1.12
		parted = 99.0
		for q in guests:      # she cannot hold all of them any longer
			var nd: Node3D = q["n"]
			g.combat.fx.burst("frost", nd.global_position + Vector3.UP, Vector3.UP, 1.4)
			nd.queue_free()
		guests.clear()
		toll_t = 9.0      # the first comes soon, so that he sees what it does
		line_t = 6.0
		if pal != null:
			pal.close_in()
			g.far.water.to("court", KNEE, 4.0)
			var m: Vector3 = pal.r.at(0, 13.6, pal.C.z + pal.SHIFT)
			g.player_iframes = maxf(g.player_iframes, 3.2)
			g.combat.sfx("giant_step", m, 5.0, 0.45)
			g.combat.sfx("monarch_roar", m, 2.0, 0.5)
			var kp: Vector3 = g.player.global_position - Vector3.UP * 0.9
			var ln: Vector3 = (g.enemy.global_position - kp) * Vector3(1, 0, 1)
			ln = ln.normalized() if ln.length() > 0.4 else -face
			var sd := ln.cross(Vector3.UP)
			# over his shoulder, on her, with the sea coming up behind them both
			g.combat.giant.shot(2.9, func(x: float) -> Vector3:
				var e: Vector3 = kp - ln * lerpf(3.4, 4.4, x) + sd * 1.5
				e = m + ((e - m) * Vector3(1, 0, 1)).limit_length(reach() - 1.0)
				e.y = kp.y + lerpf(1.7, 1.25, x)
				return e, func(x: float) -> Vector3:
				var q: Vector3 = g.enemy.global_position if is_instance_valid(g.enemy) else kp + ln * 4.0
				q = kp.lerp(q, 0.6)
				q.y = kp.y + lerpf(1.2, 2.7, smoothstep(0.0, 1.0, x))
				return q, {"fov": 70.0, "in": 0.3, "out": 0.5})
	if music != null:
		music.phase(n)
	if g.get("story") != null:
		g.story.turn(self, n)

func on_event(ev: String) -> void:
	match ev:
		"wave":
			g.combat.sfx("slam", _pos(), 2.0, 0.8)
			g.combat.sfx("spirit", _pos(), 3.0, 0.5)
			_wave(face, 1.9)
			if phase > 1:
				_wave(face.rotated(Vector3.UP, 0.62), 1.3)
				_wave(face.rotated(Vector3.UP, -0.62), 1.3)
		"spouts":
			var k: Vector3 = g.player.global_position
			var v: Vector3 = (g.player.velocity * Vector3(1, 0, 1)).limit_length(5.0)
			_spout_at(k, 0.95)
			_spout_at(k + v * 0.9, 1.3)
			_spout_at(k + face.cross(Vector3.UP) * (3.4 if randf() < 0.5 else -3.4), 1.55)
			_spout_at(k - face * 3.6, 1.8)
		"o_on":
			var p := _feet() + face * 2.4
			g.combat.fx.ring(Vector3(p.x, water_y() + 0.04, p.z), 4.0, Color(0.8, 0.96, 0.92, 0.8), 0.6)
			g.combat.fx.burst("frost", p + Vector3.UP * 0.4, Vector3.UP, 2.6)
			g.combat.sfx("slam", p, 2.0, 0.9)
			g.cam_shake = maxf(g.cam_shake, 0.35)

func start(at: Dictionary) -> void:
	super.start(at)
	if String(at["id"]) == "seize":
		grasp.begin()
	if String(at["id"]) == "wave":
		floor_mark = Tell.make(g, 3.8, 15.0, Feel.DODGE_COL, false)
		mark_total = 1.1

## With her people round her she is in no hurry: that is when he should be looking at the bells.
func _to_chase(cool: float) -> void:
	super._to_chase(cool + (0.8 if shielded() else 0.0))

func can_interrupt() -> bool: return not shielded() and super.can_interrupt()

## Did he swing at that? Once for each cut.
func _swung_at(p: Vector3, r_: float) -> bool:
	var c = g.combat
	if c.atk == "" or Vector2(g.player.global_position.x - p.x, g.player.global_position.z - p.z).length() > r_:
		return false
	return float(c.atk_t) > 0.12

func update(delta: float) -> void:
	if dead:
		return
	_tick_lines(delta)
	_tick_water(delta)
	_tick_guests(delta)
	if not doomed:
		_keep_in(delta)
	if state == "attack" and String(a.get("id", "")) == "wave" and floor_mark != null:
		floor_mark.global_position = Vector3(_feet().x, maxf(water_y(), ground(_feet())) + 0.04, _feet().z) + face * 8.6
		floor_mark.rotation.y = atan2(-face.x, -face.z)
		floor_mark.warn(Feel.DODGE_COL, clampf(t / mark_total, 0.0, 1.0))
	if pal != null and not doomed:
		if phase == 2:
			for i in pal.bells.size():
				if float(pal.bells[i]["t"]) <= 0.0 and _swung_at(pal.bells[i]["at"], 3.6):
					_ring_bell(i)
		elif phase == 3 and not bell_down and pal.closed > 0.6:
			for i in 2:
				if not pal.ropes[i]["cut"] and _swung_at(pal.ropes[i]["at"], 3.0):
					if pal.cut_rope(i):
						bell_down = true
						_bell_falls()
					else:
						_tell("one", "MARIS", "Leave that. Please. That one's only for the end.")
	var busy := state in ["chase", "attack", "recover", "flinch"]
	if parted > 0.0 and phase == 2:
		parted -= delta
		if parted <= 0.0:
			if g.far != null: g.far.water.to("court", WAIST, 3.5)
			g.combat.sfx("spirit", _pos(), 2.0, 0.6)
	if busy and phase != 2:
		line_t -= delta
		if line_t <= 0.0:
			line_t = randf_range(7.5, 10.0) if phase == 1 else randf_range(9.0, 12.0)
			_send_line()
	if busy and phase == 2:
		dais_t -= delta
		if dais_t <= 0.0 and pal != null:
			dais_t = 1.0
			var i: int = pal.dais_at(g.player.global_position)
			if i >= 0:      # he is dry: she takes it away
				dais_t = 8.0
				var at: Vector3 = pal.daises[i]["at"]
				lay(Vector3(at.x, 13.6 + 0.97, at.z), 6.0, 6.0, true, 1.4)
				g.combat.sfx("stone_shift", at, 2.0, 0.8)
				_tell("dais", "MARIS", "Not up there, dear. Nobody can see you up there.")
				g.get_tree().create_timer(1.4, false).timeout.connect(func(): if g.boss_ctl == self and phase == 2: pal.sink(i))
	if busy and phase >= 2:
		spout_t -= delta
		if spout_t <= 0.0:
			spout_t = randf_range(5.0, 7.0)
			_spout_at(g.player.global_position + (g.player.velocity * Vector3(1, 0, 1)).limit_length(5.0) * 0.5, 1.15)
	if phase == 3 and not bell_down and busy and pal != null and pal.closed >= 1.0:
		toll_t -= delta
		if toll_t <= 0.0:
			toll_t = AGAIN
			_begin_again()
	super.update(delta)

## The last bell. The evening goes back to where it was standing, and so does she.
func _begin_again() -> void:
	again += 1
	g.far.toll(pal.last_bell.global_position, 0.30)
	g.combat.fx.ring(mid() + Vector3.UP * 0.6, 17.0, Color(1.0, 0.86, 0.6, 0.9), 1.4)
	g.combat.fx.flash(fb.at("chest"), Color("#ffe0a8"), 6.0, 9.0)
	g.enemy_health = maxf(float(g.enemy_health), float(g.enemy_max_health) * 0.32)
	g.cam_shake = maxf(g.cam_shake, 0.4)
	if again == 1:
		_line("VOICE", "It has put her back. Kael: the chains. Bring the bell down.")
	elif again == 3:
		_line("MARIS", "Is it eleven? It's always eleven. Isn't it lovely?")

func _bell_falls() -> void:
	_stop_attack()
	_unmark()
	state = "stagger"
	t = 0.0
	stagger_len = 4.2
	_play("DxReel" if schooled else "Stagger", true, 0.6, 0.12)
	g.combat.sfx(voice() + "_death", fb.at("head"), 4.0, 1.1)
	g.combat.slow_motion(0.5, 0.35)
	for i in range(lines.size() - 1, -1, -1):
		_drop_line(i)
	line_t = 999.0
	var b: Vector3 = pal.last_bell.global_position * Vector3(1, 0, 1) + Vector3(0, 13.6, 0)
	var k: Vector3 = g.player.global_position
	var d := ((k - b) * Vector3(1, 0, 1)).normalized()
	g.combat.giant.shot(1.9, func(x: float): return b + d * lerpf(9.5, 8.6, x) + d.cross(Vector3.UP) * 3.0 + Vector3.UP * 2.2, func(x: float): return b + Vector3.UP * lerpf(5.0, 1.0, minf(1.0, x * 2.0)), {"fov": 56.0, "in": 0.15, "out": 0.45})
	g.player_iframes = maxf(g.player_iframes, 2.2)
	_line("MARIS", "Oh. ...What time is it?")

func tick_state(delta: float) -> bool:
	if grasp != null and grasp.tick(delta):
		return true
	if state == "sit":
		_move(Vector3.ZERO, delta)
		if t > 2.0 and not ending:
			ending = true
			_over()
		return true
	return false

func last_stand(_message: String) -> bool:
	if phase == 3 and not bell_down and not doomed:      # there is still an evening to go back to
		g.enemy_health = 1.0
		if toll_t > 1.4:
			toll_t = 1.4
		return true
	if not doomed and not_yet():
		return true
	if not doomed:
		doomed = true
		_stop_attack()
		_unmark()
		for i in range(lines.size() - 1, -1, -1):
			_drop_line(i)
		for w in waves:
			(w["n"] as Node).queue_free()
		waves.clear()
		spouts.clear()
		g.combat.duel.broken_t = 0.0
		g.combat.lock_target = null
		g.combat.slow_motion(0.7, 0.3)
		g.combat.sfx(voice() + "_death", fb.at("head"), 2.0)
		if music != null:      # half way through a bar
			music.leave()
			music = null
		g.player_iframes = 6.0
		state = "sit"
		t = 0.0
		_play("Yield" if has_clip("Yield") else "Death", true, 1.0, 0.25)
		var o := _feet()
		var f := face
		g.combat.giant.shot(3.2, func(x: float): return o + f * lerpf(3.8, 3.0, x) + f.cross(Vector3.UP) * lerpf(1.8, 1.3, x) + Vector3.UP * lerpf(1.7, 1.1, x), func(x: float): return o + Vector3.UP * lerpf(1.5, 0.9, x), {"fov": 46.0, "in": 0.25, "out": 0.4})
	return true

func finishable() -> bool: return false

# --- hands on ---------------------------------------------------------------------------------------------
var grasp
func holding() -> bool: return state == "has_him"
func let_go(won: bool) -> void: grasp.let_go(won)
func grab_move() -> Dictionary: return grasp.critical()

func _over() -> void:
	var at := _feet()
	var f := face
	g._show_message("THE MUSIC STOPS.")
	g.grant_xp(int(g.encounters[g.current_encounter].get("xp", 0)), "Queen Maris")
	g._end_encounter(true)
	if pal != null and is_instance_valid(pal):
		pal.party_over(at, f)
	g._sync_stats_to_state()
	g.save_now("")

func free_fx() -> void:
	super.free_fx()
	for i in range(lines.size() - 1, -1, -1):
		_drop_line(i)
	for w in waves:
		if is_instance_valid(w["n"]):
			(w["n"] as Node).queue_free()
	waves.clear()
	for q in guests:
		if is_instance_valid(q["n"]):
			(q["n"] as Node).queue_free()
	guests.clear()
	for m in [loose]:
		if is_instance_valid(m):
			m.queue_free()
	spouts.clear()
	if not doomed and pal != null and is_instance_valid(pal):
		pal.court_reset()
