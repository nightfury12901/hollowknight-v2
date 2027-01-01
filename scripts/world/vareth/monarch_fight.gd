extends "res://scripts/world/vareth/monarch_boss.gd"
## The Rootbound Monarch as it is fought now (feel.gd). The older fight is the script this one is built on: `--old-feel`
## brings it back whole. Three acts and no waiting between them:
##   the king     It rises, and it comes. Fists at him, one after another; what is gold can be turned aside, what is red
##                cannot. Broken, it goes to both knees and he climbs it for an antler, or the great branch on its shoulder.
##   the roots    It leaps home and sinks its arms in the floor. Three growths, two blows each, while the roots strike
##                back. It takes to the trunk; he climbs after it and brings it down (climb_move, node_move).
##   the last     Wild and bare-hearted. When it is spent it kneels and drinks from one root, and he cuts it (kill_move).
## Nothing here is hurt that is not touched: fists are led to where he stood, and count when they are on him.

const Feel := preload("res://scripts/combat/feel.gd")
const Body := preload("res://scripts/combat/boss_body.gd")
const Pose := preload("res://scripts/combat/boss_pose.gd")
const Tell := preload("res://scripts/combat/ground_tell.gd")
const Music := preload("res://scripts/combat/boss_music.gd")
const Pieces := preload("res://scripts/world/vareth/monarch_pieces.gd")

## Seconds of wind-up: for the first blow of a string, and for one that follows another.
const TELL := {"sweep": [0.92, 0.64], "backhand": [0.86, 0.60], "bash": [0.80, 0.52], "cross": [0.76, 0.50], "slam": [1.0, 0.78], "grab": [0.96, 0.82], "crownfall": [1.15, 1.0]}
const GAP := {"sweep": 3.1, "backhand": 3.1, "bash": 2.7, "cross": 2.7, "slam": 3.3, "grab": 2.9, "crownfall": 2.0}      # how near it steps for each
const RED := ["slam", "grab", "crownfall"]
const LADDER := Vector3(-436.7, FLOOR, -51.9)      # where the root he climbs comes out of the floor
# The bark of the great trunk is three metres out from NODE: the last growth is on it, over a shelf of roots grown out for it.
const LEDGE := Vector3(0.966, 0.0, 0.259)          # out from the trunk
const GROW := NODE + LEDGE * 3.0
const DECK_AT := NODE + Vector3(4.55, 0.0, 1.45)
const FIST := 0.34

var fb
var pose
var edge := ShaderMaterial.new()
var edge_k := 0.0
var cued := false
var music: Node
var pieces                      # monarch_pieces.gd: what can be torn off it
var ending := false             # it is on its knees for the last time
var bowed := false
var due := ""
var last_str := "light"
var marked := Vector3.ZERO      # where he stood when the blow was let go
var was_seg: Array = []
var blow_gap := {}              # for the tests: how near each blow came before it counted
var tell_n                      # the mark on the floor for the blow that is coming
var takes := 0                  # how often he has been up on it
var ladder: Node3D
var ladder_pts := PackedVector3Array()
var trunk_node = null
var drunk := 0.0
var feed_pts := PackedVector3Array()
var feed_a: MeshInstance3D
var feed_b: MeshInstance3D
var pulse: MeshInstance3D
var pulse_t := 0.0
var log_ := {"torn": 0, "climbs": 0, "beaten": 0, "nodes": 0}

func setup(game, visual: Node3D) -> bool:
	if not super.setup(game, visual) or skel == null:
		return false
	fb = Body.new()
	fb.setup(g, skel, [["hips", "spine", 0.62], ["spine", "neck", 0.72], ["neck", "head", 0.42], ["upper_arm.L", "forearm.L", 0.36], ["forearm.L", "hand.L", 0.34], ["upper_arm.R", "forearm.R", 0.40], ["forearm.R", "hand.R", 0.36],
		["thigh.L", "shin.L", 0.40], ["shin.L", "foot.L", 0.36], ["thigh.R", "shin.R", 0.40], ["shin.R", "foot.R", 0.36]], "monarch")
	fb.foot_drop = ENEMY_HALF
	pose = Pose.new()
	pose.g = g
	pose.body = fb
	pose.mirror = -1.0
	pose.stride = 0.7
	pose.ankle = 0.34
	pose.bend = 1.15
	pose.planted = true
	skel.add_child(pose)
	edge.shader = preload("res://assets/shaders/fx_edge.gdshader")
	edge.set_shader_parameter("r", 0.8)
	edge.set_shader_parameter("gain", 0.42)
	pieces = Pieces.new()
	pieces.setup(model, skel)
	_set_radius(1.25)
	first_attack = "run_down"
	return true

func _ease(a: float, b: float, x: float) -> float: return smoothstep(a, b, x)
func slim() -> bool: return true
func _feet() -> Vector3: return Vector3(_pos().x, _pos().y - ENEMY_HALF, _pos().z)
func _raise_wall() -> void: pass      # it shut him and the lens in; the roots strike at him instead

# --- What the fight asks of it (kael_combat.gd, boss_camera.gd, combat_hud.gd) -------------------------------
func _growth() -> Vector3:
	if state == "rooted" and node != null:
		return (node["bulb"] as Node3D).global_position
	return GROW + Vector3.UP * 1.15

func touch(hilt: Vector3, tip: Vector3) -> Dictionary:
	if phase == 2:
		if state == "rooted" and node != null or state == "clinging":
			var c := _growth()
			var q := Geometry3D.get_closest_point_to_segment(c, hilt, tip)
			return {"d": maxf(0.0, q.distance_to(c) - 0.72), "at": c + (q - c).limit_length(0.72), "bone": "node"}
		return {"d": 99.0, "at": tip, "bone": "chest"}
	return fb.touch(hilt, tip)

func reach_of(k: Vector3) -> float:
	if phase == 2:
		return maxf(0.0, ((k - _growth()) * Vector3(1, 0, 1)).length() - 0.6)
	var best := 99.0
	for f in fb.flesh:
		var r: Array = Body.seg(k + Vector3.DOWN * 0.5, k + Vector3.UP * 0.9, fb.at(f[0]), fb.at(f[1]) + Vector3.UP * 0.01)
		best = minf(best, float(r[2]) - float(f[2]))
	return maxf(0.0, best)

func within(k: Vector3) -> bool: return state == "stagger" and bowed and reach_of(k) < 2.3

func struck_at(n: Dictionary, strength: String, side: float) -> void:
	last_str = strength
	var heavy := strength == "heavy"
	var fx = g.combat.fx
	var away: Vector3 = ((_pos() - g.player.global_position) * Vector3(1, 0, 1)).normalized()
	if String(n["bone"]) == "node":
		fx.burst("wood", n["at"], -away + Vector3.UP * 0.7, 2.0)
		return
	fb.struck(n, strength, side, body_root.global_basis)
	rig.kick(away, 2.1 if heavy else 1.1)
	fx.burst("wood", n["at"], -away + Vector3.UP * 0.5, 2.2 if heavy else 1.2)
	fx.burst("stone", n["at"], -away + Vector3.UP * 0.3, 1.0 if heavy else 0.5)
	if heavy and phase >= 3:
		pieces.chip(n["at"], -away, g)

func hit_material() -> String: return "amber" if phase == 2 else "sap"

func weapon_at(hilt: Vector3, tip: Vector3) -> Vector3:
	if not LIMBS.has(atk):
		return hilt.lerp(tip, 0.55)
	var s := _limb3()
	return Body.crossing(hilt, tip, s[0], s[1])

func knocked(k: float) -> void:
	fb.fling_v += 9.0 * k
	rig.kick((_pos() - g.player.global_position) * Vector3(1, 0, 1), 1.3 * k)

func damage_scale() -> float:
	if phase == 2:
		return 0.0001 if state == "rooted" and node != null or state == "clinging" else 0.0      # counted in blows
	if ending or state in ["intro", "phase_shift", "falling", "descent", "last_root", "doomed"]:
		return 0.0
	if state == "stagger":
		return 2.0 if phase < 3 else 2.2      # as it always was
	if state in ["beaten", "stuck"]:
		return 1.35
	return 1.2 if phase >= 3 else 1.0

func on_hurt(amount := 20.0) -> void:
	if phase == 2:
		_node_blow(2 if last_str == "heavy" or amount > 38.0 else 1)
		return
	if core_open():
		core_hits += 1
		core_hit = 1.0
	if defeated or state != "chase" or hurt_cd > 0.0 or last_str != "heavy":
		return
	hurt_t = 0.5
	hurt_cd = Feel.REEL_AGAIN
	_play("Hurt", 0.07, true, 1.15)

func on_defeated() -> void:
	if ending or defeated or phase < 3 or state == "last_root":
		return
	if phase == 3:
		due = "last"

func prompt_at() -> Vector3:
	if state == "clinging":
		return LADDER + Vector3.UP * 1.7
	if state == "doomed":
		return _feed_at(0.4).lerp(g.camera.global_position, 0.1)
	return fb.at("head").lerp(g.camera.global_position, 0.18)

func _at_ladder() -> bool:
	return state == "clinging" and g.player.global_position.y < FLOOR + 2.5 and ((g.player.global_position - LADDER) * Vector3(1, 0, 1)).length() < 8.0
func asks_key() -> bool:
	return not g.combat.paired.on and (_at_ladder() or state == "doomed" and t > 1.5 and _near_enough())
func _near_enough() -> bool: return ((g.player.global_position - _pos()) * Vector3(1, 0, 1)).length() < 6.0
func use_prompt() -> String: return ""
func use_key() -> bool:
	if not asks_key() or g.combat.stunned():
		return false
	if state == "clinging":
		g.combat.paired.begin(climb_move(), "grabs")
	else:
		g.combat.paired.begin(kill_move(), "kills")
	return true

func head_point() -> Vector3:
	if state in ["climbing", "clinging"]:
		return g.enemy.global_position + Vector3.UP * 0.6
	return fb.at("head")

func view_point() -> Vector3:
	if state in ["climbing", "clinging"]:
		return g.player.global_position + DECK_IN * 8.0 if g.player.global_position.y > NODE.y - 1.5 else LADDER
	return POST if state in ["rooted", "plant"] else g.enemy.global_position

func view_bias() -> float:
	if state in ["rooted", "last_root", "charge", "pounce"]:
		return 0.8
	return -0.5 if state in ["stagger", "doomed", "beaten"] else 0.0

func lens_out(eye: Vector3) -> Vector3:
	for again in 3:
		var moved := false
		for f in fb.flesh:
			var a: Vector3 = fb.at(f[0])
			var q := Geometry3D.get_closest_point_to_segment(eye, a, fb.at(f[1]) + Vector3.UP * 0.01)
			var off := eye - q
			var want: float = float(f[2]) + 0.95
			if off.length() < want:
				var way: Vector3 = (off * Vector3(1, 0.3, 1)).normalized() if off.length() > 0.05 else ((g.player.global_position - q) * Vector3(1, 0, 1)).normalized()
				eye = q + way * want
				moved = true
		if not moved:
			break
	return Vector3(eye.x, maxf(eye.y, FLOOR + 0.35), eye.z)

# --- How it shows -----------------------------------------------------------------------------------------
func _mark(w: float, l := 0.0) -> Node3D: return Tell.make(g, w, l if l > 0.0 else w, Feel.DODGE_COL, l <= 0.0)
func _warn(n: Node3D, on: bool, ramp: float) -> void:
	if on:
		n.warn(Feel.DODGE_COL, ramp)
	else:
		n.visible = false
func _disc(p: Vector3, r: float, secs: float) -> void:
	var n = _mark(r * 2.0)
	n.global_position = p + Vector3.UP * 0.05
	var tw: Tween = n.create_tween()
	tw.tween_method(func(x: float): n.warn(Feel.DODGE_COL, x), 0.0, 1.0, secs)
	tw.tween_callback(n.queue_free)
func _ring(p: Vector3, r: float, _col: Color, _secs := 0.35) -> void:
	for i in 6:
		var d := Vector3(sin(TAU * i / 6.0), 0.12, cos(TAU * i / 6.0))
		g.combat.fx.burst("dust", p + d * minf(r, 5.0) * 0.35, d, 2.0)
func _flare(p: Vector3, _deg: float, k: float, _col: Color) -> void: g.combat.fx.burst("dust", p, Vector3.UP, minf(k, 1.4))
func _flash(p: Vector3, col: Color, e: float, r: float) -> void: g.combat.fx.flash(p, col, e * Feel.FLASH, r)
func _crack(p: Vector3, r: float, _col: Color) -> void: g.combat.fx.crack(p, r, Color(0.42, 0.20, 0.05))
const SAYS := ["phase"]
func _say(key: String, text: String) -> void:      # it speaks; nothing explains it
	if key in SAYS:
		super._say(key, text)

func _voice(what: String, db := 3.0, pitch := 1.0) -> void: g.combat.sfx("monarch_" + what, fb.at("head"), db, pitch)

func _always(delta: float) -> void:
	# It goes down after him: the hips sink with the hand.
	var low := 0.0
	for n in pose.hold:
		if String(n).begins_with("hand"):
			low = maxf(low, float(pose.hold[n][1]))
	pose.hips = Vector3.DOWN * 0.55 * low if state != "hold" and phase != 2 else Vector3.ZERO
	# The clip lets it down on the tips of its roots; its stone goes to the ground.
	var bow := 0.0
	if ap != null and String(ap.current_animation) == "Death":
		bow = smoothstep(0.35, 0.72, ap.current_animation_position)
		pose.hips = Vector3.DOWN * 0.34 * bow
		pose.rate = 12.0
	pose.rate = 16.0 if low > 0.0 else 6.0
	pose.bend = 0.2 if ending else 1.15
	pose.planted = state in ["chase", "beaten", "stuck", "stagger"] and rig.pace <= 0.0 or atk != "" and phase != 2
	if bow > 0.0:
		pose.planted = false
	fb.tick(delta, state in ["chase", "stagger", "beaten", "stuck"])
	if state != "stagger":
		bowed = false
	elif bowed and ap != null and String(ap.current_animation) == "Death" and ap.current_animation_position > 1.30:
		ap.speed_scale = 0.0
	if music == null and state != "intro" and not defeated:
		music = Music.make(g, "monarch")
	if music != null and is_instance_valid(music):
		if defeated:
			music.leave()
		else:
			music.phase(mini(phase, 3))
			music.duck = 1.0 if state in ["paired", "doomed"] else 0.0
	if phase != 2 and state in ["chase", "beaten", "stuck"] or state.ends_with("_tell") or atk != "" and phase != 2:
		fb.apart(1.45, 4.0, -dir)
	# A root between the lens and him is seen through (root_grow.gdshader).
	for id in Grove._grow_mat:
		var m: ShaderMaterial = Grove._grow_mat[id]
		m.set_shader_parameter("cut", 1.0)
		m.set_shader_parameter("cut_to", g.player.global_position + Vector3.UP * 0.2)
	_cue(delta)

var _lit := false
func _cue(delta: float) -> void:
	var want := 0.0
	if state.ends_with("_tell") and atk != "":
		var left := atk_on_time - t
		want = smoothstep(Feel.CUE, Feel.CUE * 0.55, left)
		if ((g.player.global_position - g.enemy.global_position) * Vector3(1, 0, 1)).length() < 10.0:
			g.get_meta("press").ask("boss", left, atk in RED)
		if want > 0.1 and not cued:
			cued = true
			g.combat.sfx("tell_red" if atk in RED else "tell_gold", fb.at("chest"), -6.0)
		var s := _limb3()
		edge.set_shader_parameter("a", (s[0] as Vector3).lerp(s[1], 0.35))
		edge.set_shader_parameter("b", s[1])
		edge.set_shader_parameter("hot", Feel.DODGE_COL if atk in RED else Feel.PARRY_COL)
	elif state in ["charge", "pounce"] and step == 0:
		want = smoothstep(0.05, 0.3, t)
		edge.set_shader_parameter("a", fb.at("head"))
		edge.set_shader_parameter("b", fb.at("chest"))
		edge.set_shader_parameter("hot", Feel.DODGE_COL)
	edge_k = lerpf(edge_k, want, 1.0 - exp(-delta * (14.0 if want > edge_k else 9.0)))
	edge.set_shader_parameter("amount", edge_k)
	var on := edge_k > 0.02
	if on or _lit:
		edge.next_pass = overlay if _frac > 0.001 else null
		for m in model.find_children("*", "MeshInstance3D", true, false):
			(m as MeshInstance3D).material_overlay = edge if on else overlay if _frac > 0.001 else null
	_lit = on

func _tick_rig() -> void:
	super._tick_rig()
	if state in ["paired", "beaten", "stuck", "doomed", "yield"] or bowed:
		rig.look = 0.0
	if state in ["phase_shift", "climbing", "clinging"] or air:
		rig.plant = false
	if state == "plant":
		rig.plant = not air
		rig.crouch = 1.0 if step == 1 else 0.0
	if phase >= 3 and state == "chase":
		rig.lean = 0.04
var air := false

func free_fx() -> void:
	super.free_fx()
	_unmark()
	pieces.put_down(g)
	if music != null and is_instance_valid(music):
		music.leave()
	for n in [ladder, feed_a, feed_b, pulse]:
		if is_instance_valid(n):
			(n as Node).queue_free()
	for id in Grove._grow_mat:
		(Grove._grow_mat[id] as ShaderMaterial).set_shader_parameter("cut", 0.0)

func _unmark() -> void:
	if tell_n != null and is_instance_valid(tell_n):
		tell_n.queue_free()
	tell_n = null

# --- The clock --------------------------------------------------------------------------------------------
func update(delta: float) -> bool:
	if not is_instance_valid(g.enemy):
		return true
	_always(delta)
	if due != "" and not g.combat.paired.on and g.combat.clash.flight <= 0.0:
		var d := due
		due = ""
		match d:
			"node": g.combat.paired.begin(node_move(), "grabs")
			"last":
				g.enemy_health = maxf(1.0, g.enemy_max_health * AT[2])
				_start_last()
	if state == "paired":
		t += delta
		hurt_t = 0.0
		g.enemy.velocity = Vector3.ZERO
		_update_heart(delta)
		if _frac > 0.001:      # cracks in it, not a lamp under it: the shape of it has to be read
			overlay.set_shader_parameter("amount", _frac * 0.34)
			overlay.set_shader_parameter("hit", core_hit * 0.4)
		if is_instance_valid(core_light):      # it lights the bark round it, no more
			core_light.light_energy = minf(core_light.light_energy, 1.7 + 1.6 * core_hit)
		_tick_rocks(delta)
		_tick_rig()
		if ending:
			_drink(delta)
		return true
	return super.update(delta)

func _enter_pair() -> void:
	_cancel_attack()
	chain.clear()
	free_hazards_only()
	for r in rocks:
		(r["n"] as Node).queue_free()
	rocks.clear()
	state = "paired"
	t = 0.0
	quake_t = 0.0
	g.enemy.velocity = Vector3.ZERO
	pose.let_go()

func _put(p: Vector3) -> void:      # its feet
	g.enemy.global_position = p + Vector3.UP * ENEMY_HALF
	body_root.global_position = p
	body_root.rotation.y = g.enemy.rotation.y

func _cancel_attack() -> void:
	super._cancel_attack()
	_unmark()
	cued = false
	pose.let_go("", 6.0)

# --- It wakes ---------------------------------------------------------------------------------------------
var quick := false
func _awaken(to: Vector3, delta: float) -> void:
	if step == 0:
		step = 1
		quick = _met
		body_root.rotation.y = PI
		g.enemy.rotation.y = PI
		grove.set_stage("rising")
		g.combat.sfx("root_creak", _pos(), 6.0, 0.6)
		g.combat.sfx("stone_shift", _pos(), 6.0, 0.6)
		if not quick:      # from the ground at his heel, past him, up at it
			var k: Vector3 = g.player.global_position + Vector3.DOWN * 0.9
			var o: Vector3 = body_root.global_position
			var back := ((k - o) * Vector3(1, 0, 1)).normalized()
			var side := back.cross(Vector3.UP)
			g.combat.giant.g = g
			var a := k + back * 2.3 - side * 1.3 + Vector3.UP * 0.6
			var b := Vector3(o.x, FLOOR, o.z) + back * 6.4 - side * 2.6 + Vector3.UP * 0.42
			g.combat.giant.shot(5.2, func(x: float): return a.lerp(b, _ease(0.08, 0.5, x)) - back * 0.5 * _ease(0.5, 1.0, x),
				func(x: float): return Vector3(o.x, FLOOR, o.z) + Vector3.UP * lerpf(1.2, 2.75, _ease(0.22, 0.58, x)), {"fov": 54.0, "in": 0.7, "out": 1.1})
	if not quick and t > 0.6 and t < 4.2 and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		g.combat.giant.release()
		t = maxf(t, 2.1)
	if randf() < delta * 13.0 and t < 2.8:
		var p := _pos() + Vector3(randf_range(-1.6, 1.6), randf_range(0.4, 3.2), randf_range(-1.2, 1.2))
		g.combat.fx.burst("stone", p, Vector3.DOWN, 1.4)
		g.combat.fx.burst("dust", p, Vector3.UP, 1.5)
		g.cam_shake = maxf(g.cam_shake, 0.22)
	var up := 0.25 if quick else 1.1
	if step == 1 and t > up:
		step = 2
		ap.speed_scale = 0.7
		g.combat.sfx("stone_shift", _pos(), 7.0, 0.8)
		_voice("effort", 4.0, 0.7)
	if step >= 2:
		body_root.rotation.y = lerp_angle(body_root.rotation.y, atan2(-to.x, -to.z), 1.0 - exp(-delta * 1.8))
		g.enemy.rotation.y = body_root.rotation.y
	if step == 2 and t > up + (0.8 if quick else 1.5):
		step = 3
		_play("Phase", 0.3, true)
	if step == 3 and t > up + (1.4 if quick else 2.2):
		step = 4
		veiled = false
		_met = true
		grove.set_stage("duel")
		_voice("roar", 8.0)
		g.cam_shake = maxf(g.cam_shake, 0.9)
		g.play_rumble()
		var o2 := _feet()
		for i in 10:
			var d := Vector3(sin(TAU * i / 10.0), 0.15, cos(TAU * i / 10.0))
			g.combat.fx.burst("dust", o2 + d * 1.8, d, 2.6)
		g.hud.title("THE ROOTBOUND MONARCH", 3.4)
	if step == 4 and t > up + (2.4 if quick else 3.9):
		step = 0
		state = "chase"
		t = 0.0
		cooldown = 0.35
	dir = -g.enemy.global_basis.z

# --- What it does -----------------------------------------------------------------------------------------
func _weigh(d: float) -> String:
	if first_attack != "":
		var f := first_attack
		first_attack = ""
		return f
	var near := d < 6.0
	var opts: Array = [["one_two", 4.0 if near else 0.0], ["maul", 3.6 if near else 0.0], ["reap", 3.2 if near else 0.0], ["slam", 1.8 if near else 0.0], ["catch", 2.4 if near and seize_cd <= 0.0 else 0.0],
		["pounce", 0.9 if near else 4.5], ["run_down", 0.0 if near else 5.0], ["charge", (0.6 if near else 4.0) * (6.0 if since_big >= 4 else 1.0)], ["boulder", 0.0 if d < 6.5 else 3.0], ["hunt", 0.5 if near else 1.6], ["crownfall", 0.9 if near else 0.0]]
	if phase >= 3:
		opts.append_array([["descent", 0.7 if near else 1.8], ["decree", 2.4 if near else 1.0]])
	var total := 0.0
	var pool: Array = []
	for o in opts:
		var w: float = float(o[1]) * (0.03 if o[0] == last_attack else 0.35 if o[0] in recent else 1.0)
		if w > 0.0:
			pool.append([o[0], w])
			total += w
	var r := randf() * total
	for o in pool:
		r -= float(o[1])
		if r <= 0.0:
			return String(o[0])
	return "one_two"

func _in_reach(an: String, d: float) -> bool:
	if ATTACKS.has(an) or an in ["one_two", "maul", "reap", "catch"]:
		return d < 6.2      # it steps in for them
	if an == "pounce":
		return d > 3.4
	return true

func _approach() -> float: return 3.0

func _tell_secs(id: String, first: bool) -> float: return float(TELL[id][0 if first else 1]) / (1.16 if phase >= 3 else 1.0)

var in_string := false
var bout_no := 0
func _begin_attack(name: String, to: Vector3) -> void:
	if not TELL.has(name) or not can_attack(name):
		cooldown = 0.5
		return
	var fresh := not in_string
	in_string = not chain.is_empty()
	atk = name
	last_attack = name
	recent.append(name)
	if recent.size() > 3:
		recent.pop_front()
	state = name + "_tell"
	t = 0.0
	dir = to.normalized() if to.length() > 0.05 else -g.enemy.global_basis.z
	hit_open = false
	hit_done = false
	was_seg = []
	cued = false
	marked = g.player.global_position
	atk_on_time = _tell_secs(name, fresh)
	bout_no += 1
	atk_speed = 1.0
	ap.speed_scale = 1.0
	_play(String(ATTACKS[name]["clip"]), 0.14, true, 1.0)
	pose.let_go("", 9.0)
	_unmark()
	if name in ["slam", "crownfall"]:
		tell_n = _mark(2.6, 5.6) if name == "slam" else _mark(CROWN_R * 2.0)
	if fresh or name in RED:
		_voice("effort", 2.0, randf_range(0.9, 1.05))

func _tell_progress() -> float: return clampf(t / maxf(0.05, atk_on_time), 0.0, 1.0) if state.ends_with("_tell") else 1.0

func _lunge(_delta: float) -> void:
	var to: Vector3 = (g.player.global_position - _pos()) * Vector3(1, 0, 1)
	var over := to.length() - float(GAP[atk])
	var r := _tell_progress()
	if absf(over) < 0.12 or r > 0.95 or over < 0.0 and r > 0.5:
		return
	g.enemy.velocity = to.normalized() * clampf(over * 7.0, -2.5, 11.0 if phase >= 3 else 9.0)
	g.enemy.move_and_slide()
	_hold_ground()

func _attack_update(delta: float) -> void:
	var e: CharacterBody3D = g.enemy
	e.velocity = Vector3.ZERO
	var clip := String(ATTACKS[atk]["clip"])
	var ev := _event_time(clip, String(ATTACKS[atk]["on"]))
	if state.ends_with("_tell"):
		var r := _tell_progress()
		if r < (0.62 if atk == "crownfall" else 0.84):
			var to: Vector3 = (g.player.global_position - e.global_position) * Vector3(1, 0, 1)
			if to.length() > 0.3:
				var ang := dir.signed_angle_to(to.normalized(), Vector3.UP)
				dir = dir.rotated(Vector3.UP, clampf(ang, -5.5 * delta, 5.5 * delta)).normalized()
			marked = g.player.global_position
		_lunge(delta)
		_face(dir)
		var dt := maxf(delta, g.get_process_delta_time())
		ap.speed_scale = clampf((ev * Body.cock(r) - ap.current_animation_position) / dt, 0.0, 9.0)
		if tell_n != null:
			tell_n.global_position = _feet() + dir * (3.5 if atk == "slam" else 0.0) + Vector3.UP * 0.05
			tell_n.rotation.y = atan2(-dir.x, -dir.z)
			tell_n.warn(Feel.DODGE_COL, r)
		_lead_hand(smoothstep(0.86, 0.99, r))
		if r >= 1.0:
			_impact()
		return
	_face(dir)
	var stay := maxf(0.20, (_event_time(clip, String(ATTACKS[atk]["off"])) - ev) / 1.15)
	if hit_open:
		_check_hit()
		if t > stay:
			hit_open = false
	_lead_hand(1.0 - smoothstep(stay * 0.8, stay * 0.8 + 0.3, t))
	if atk == "":
		return
	ap.speed_scale = 1.15 if t < stay else 0.45 if t < stay + Feel.CARRY else 1.25      # the weight of it has to be carried
	if atk == "crownfall" and t > 0.45 and chain.is_empty() and phase != 4:
		_stick(1.25)
		return
	if t > (stay + 0.16 if not chain.is_empty() else minf(1.35, (_clip_len(clip) - ev) * 0.9)):
		cooldown = 0.0 if not chain.is_empty() else (0.55 if phase < 3 else 0.35)
		_cancel_attack()
		if chain.is_empty():
			in_string = false
			_play("Idle", 0.35)
		state = "chase"
		t = 0.0

## The fist goes to where he stood when it was let go; a wide one comes round at his height and his distance.
func _lead_hand(w: float) -> void:
	if not LIMBS.has(atk) and atk != "crownfall":
		return
	var both: Array = ["r", "l"] if atk == "crownfall" else [LIMBS[atk][0]]
	for s in both:
		var n := "hand." + String(s).to_upper()
		var raw: Vector3 = skel.global_transform * skel.get_bone_global_pose(fb.bi(n)).origin
		var o := _pos()
		var goal := raw
		var k := w
		if atk in ["sweep", "backhand"]:
			var flat := (raw - o) * Vector3(1, 0, 1)
			var to := (marked - o) * Vector3(1, 0, 1)
			if flat.length() > 0.3 and to.length() > 0.3:
				goal = o + flat.normalized() * clampf(to.length() - 0.55, 1.7, 3.4)
				goal.y = marked.y + 0.25
				k *= 1.0 - smoothstep(1.2, 1.9, flat.angle_to(to))
		elif atk in ["slam", "crownfall"]:
			var at := marked if atk == "slam" else o + dir * 2.0 + dir.cross(Vector3.UP) * (0.8 if s == "l" else -0.8)
			var rel := ((at - o) * Vector3(1, 0, 1)).limit_length(3.4)
			goal = Vector3(o.x, FLOOR + 0.75, o.z) + rel
		else:
			var rel2 := (marked - o) * Vector3(1, 0, 1)
			goal = o + rel2.normalized() * clampf(rel2.length() - 0.65, 1.6, 3.3)
			goal.y = marked.y + 0.3
		pose.grip(n, goal, k, 60.0)

func _limb3() -> Array:
	var side := String(LIMBS[atk][0]) if LIMBS.has(atk) else "r"
	var x: Transform3D = skel.global_transform * fb.bone(fb.bi("hand." + side.to_upper()))
	return [fb.at("forearm." + side.to_upper()), x.origin + x.basis.y.normalized() * 0.75]

func _impact() -> void:
	state = atk
	t = 0.0
	hit_open = LIMBS.has(atk) and atk != "slam"
	hit_done = false
	_unmark()
	var c = g.combat
	var at: Vector3 = _limb3()[1]
	var foot := Vector3(at.x, FLOOR, at.z)
	c.sfx("swing_heavy", at, 4.0, 0.62 if atk in ["sweep", "backhand", "crownfall", "slam"] else 0.78)
	match atk:
		"slam":
			foot = Vector3(marked.x, FLOOR, marked.z) if (marked - _pos()).length() < 4.2 else foot
			_pound(foot, 1.0)
			_ground_blow(foot, 1.75, 24.0)
			for i in 3:
				_add_hazard(foot + dir * (2.6 + 2.3 * i), "erupt", 0.30 + 0.14 * i)
		"crownfall":
			_pound(_feet() + dir * 1.8, 1.5)
			_ground_blow(_feet(), CROWN_R, 26.0)
			if phase >= 3:
				grove.tide(_feet(), 9.0, 2, 13.0)
		"sweep", "backhand":
			for i in 4:
				c.fx.burst("dust", _feet() + dir.rotated(Vector3.UP, (i - 1.5) * 0.45) * 3.4, dir.cross(Vector3.UP) * (1.0 if atk == "sweep" else -1.0), 1.7)
	if hit_open:
		_check_hit()

## A fist into the floor: it breaks there, and it is felt.
func _pound(p: Vector3, k: float) -> void:
	var c = g.combat
	c.clash.upheave(p + Vector3.UP * 0.1, 3.2 * k, int(9 * k), Color("#46463c"), 15.0)
	_crack(p, 2.6 * k, Color.WHITE)
	for i in 5:
		var d := Vector3(sin(TAU * i / 5.0), 0.7, cos(TAU * i / 5.0))
		c.fx.burst("dust", p + d * 0.6, d, 2.2 * k)
		c.fx.burst("stone", p + d * 0.4, d + Vector3.UP * 0.5, 1.5 * k)
	c.sfx("slam", p, 4.0, 0.6 / sqrt(k))
	c.weigh("heavy", Vector3.DOWN)
	g.cam_shake = maxf(g.cam_shake, 0.55 * k)

func _ground_blow(p: Vector3, r: float, dmg: float) -> void:
	var k: Vector3 = g.player.global_position
	var off := (k - p) * Vector3(1, 0, 1)
	blow_gap[atk] = snappedf(off.length(), 0.01)
	if off.length() > r or k.y > FLOOR + 2.7:
		return
	hit_done = true
	if g.boss_blow(dmg * hit_scale, off if off.length() > 0.3 else dir, {"heavy": true, "unblockable": true}) == "hit" and not g.player_dead:
		g.combat.clash.hurl(off if off.length() > 0.3 else dir, 8.0, 5.6)
		g.combat.weigh("last", dir)

func _check_hit() -> void:
	if hit_done or atk == "":
		return
	var sg := _limb3()
	var k: Vector3 = g.player.global_position
	var gap := 9.0
	for q in 4:
		var w := (q + 1) / 4.0
		var s0: Vector3 = (was_seg[0] as Vector3).lerp(sg[0], w) if was_seg.size() == 2 else sg[0]
		var s1: Vector3 = (was_seg[1] as Vector3).lerp(sg[1], w) if was_seg.size() == 2 else sg[1]
		gap = minf(gap, float(Body.seg(s0, s1, k + Vector3.DOWN * 0.7, k + Vector3.UP * 0.7)[2]) - Feel.KAEL_THICK - FIST)
	was_seg = sg
	blow_gap[atk] = snappedf(maxf(0.0, minf(gap, float(blow_gap.get(atk, 9.0)) if t > 0.03 else 9.0)), 0.01)
	if gap > Feel.TOUCH and not (t > 0.14 and gap < 0.6):
		return
	var dmg: Array = ATTACKS[atk]["dmg"]
	var more := not chain.is_empty()
	var was := atk
	var res: String = g.boss_blow(float(dmg[1 if phase >= 3 else 0]) * hit_scale * (0.8 if more else 1.0), dir, {"heavy": atk not in ["bash", "cross"], "unblockable": atk == "grab", "more": more})
	_log_event(was + "_" + res, "hitbox")
	if res == "none":
		return
	hit_done = true
	if res == "parried":
		if (not more or Feel.parry_breaks()) and state != "stagger":      # the parry itself may have brought it to its knees
			_beaten()
	elif res == "hit" and not g.player_dead:
		g.combat.fx.burst("dust", k, dir, 1.4)
		if was == "grab" and seize_cd <= 0.0:
			_seize()
		else:
			_send_flying(was)

const THROW := {"cross": [2.6, 1.6, -0.6], "bash": [2.6, 1.6, 0.6], "sweep": [8.0, 4.4, -1.3], "backhand": [8.0, 4.4, 1.3], "grab": [5.0, 3.6, 0.0]}
func _send_flying(id: String) -> void:
	if not THROW.has(id):
		return
	var f: Array = THROW[id]
	var last := chain.is_empty() and id in ["cross", "bash"]
	var to := (dir + dir.cross(Vector3.UP) * float(f[2]) * 0.5).normalized()
	g.combat.weigh("heavy" if last or id not in ["cross", "bash"] else "light", to)
	g.combat.sfx("hit_wood", g.player.global_position, 4.0, 0.7)
	if id in ["cross", "bash"] and not last:
		g.push_vel += to * 4.0
	else:
		g.combat.clash.hurl(to, float(f[0]) * (2.0 if last else 1.0), float(f[1]) * (1.7 if last else 1.0))

## The last blow of it is turned: the arm is thrown wide, and there it is, open.
func _beaten() -> void:
	log_["beaten"] += 1
	_cancel_attack()
	in_string = false
	chain.clear()
	state = "beaten"
	t = 0.0
	hurt_cd = maxf(1.0, Feel.parry_open())
	_play("Hurt", 0.06, true, 0.62 if not Feel.parry_breaks() else 0.45)
	fb.fling_v += 12.0
	fb.turn("chest", Vector3(16, 14, 0), 16.0)
	fb.turn("head", Vector3(14, 0, 8), 16.0)
	rig.kick((_pos() - g.player.global_position) * Vector3(1, 0, 1), 2.4)
	_voice("pain", 3.0, 1.05)

## Its arms are in the floor and it has to pull them out.
func _stick(secs: float) -> void:
	_cancel_attack()
	in_string = false
	state = "stuck"
	t = 0.0
	open_len = secs

func _open(secs: float) -> void:
	super._open(secs)
	in_string = false
	chain.clear()
	_voice("pain", 3.0, 0.9)

func break_stance(secs: float) -> bool:
	if defeated or phase in [2, 4] or state in ["hold", "charge", "pounce", "boulder", "intro", "falling", "phase_shift", "descent", "paired"]:
		return false
	_cancel_attack()
	in_string = false
	chain.clear()
	state = "stagger"
	t = 0.0
	open_len = secs
	bowed = true
	pose.let_go("", 9.0)
	_play("Death", 0.18, true, 1.35)
	_voice("stagger", 5.0)
	_knees(0.55)
	return true

func _knees(after: float) -> void:
	var me := self
	g.get_tree().create_timer(after, false).timeout.connect(func():
		if not is_instance_valid(me.g.enemy) or not is_instance_valid(me.body_root):
			return
		var p: Vector3 = me._feet() + me.dir * 0.8
		for s in [-1.1, 1.1]:
			var q: Vector3 = p + me.dir.cross(Vector3.UP) * s
			me.g.combat.fx.burst("dust", q, Vector3.UP, 2.4)
			me.g.combat.fx.burst("stone", q, Vector3.UP, 1.4)
		me._crack(p, 2.4, Color.WHITE)
		me.g.combat.sfx("slam", p, 4.0, 0.55)
		me.g.cam_shake = maxf(me.g.cam_shake, 0.6))

func _ground(delta: float) -> void:
	if state in ["beaten", "stuck"]:
		var e: CharacterBody3D = g.enemy
		body_root.global_position = _feet()
		body_root.rotation.y = e.rotation.y
		e.velocity = Vector3.ZERO
		if state == "beaten":
			if t < 0.22:
				e.velocity = -dir * 3.2 * (1.0 - t / 0.22)
				e.move_and_slide()
			if t > Feel.parry_open():
				fb.slack(7.0)
				_back_up(0.2)
		else:
			ap.speed_scale = 0.0 if t < open_len - 0.35 else 1.6
			if t < open_len and randf() < delta * 7.0:
				g.combat.fx.burst("dust", _limb3()[1], Vector3.UP, 1.0)
			if t > open_len:
				_back_up(0.35)
		return
	if state == "phase_shift":
		g.enemy.velocity = Vector3.ZERO
		body_root.global_position = _feet()
		body_root.rotation.y = g.enemy.rotation.y
		var to: Vector3 = (g.player.global_position - _pos()) * Vector3(1, 0, 1)
		_face_slow(to, delta * 3.0)
		if t > 1.7:
			_back_up(0.2)
			first_attack = "run_down"
		return
	super._ground(delta)

func _back_up(cool: float) -> void:
	state = "chase"
	t = 0.0
	ap.speed_scale = 1.0
	cooldown = cool
	_play("Idle", 0.3)

# --- What it holds him with ---------------------------------------------------------------------------------
func _seize() -> void:
	super._seize()
	in_string = false

func let_go(won: bool) -> void:
	super.let_go(won)
	if not won:
		_pound(Vector3(g.player.global_position.x, FLOOR, g.player.global_position.z), 1.2)

func _quake(p: Vector3, far := 11.0) -> void:
	quake_t = 0.7
	_pound(p, clampf(far / 8.0, 0.9, 1.7))

# --- The second act: home, and into the floor -----------------------------------------------------------------
var _from := Vector3.ZERO
func _start_phase_shift() -> void:
	if g.combat.paired.on:
		return
	_cancel_attack()
	free_hazards_only()
	chain.clear()
	in_string = false
	phase = 2
	t = 0.0
	step = 0
	state = "plant"
	air = false
	_play("Phase", 0.2, true, 1.35)
	_voice("roar", 7.0, 0.92)
	_say("phase", "\"This ground is mine. All of it.\"")
	pieces.shed_some(2, fb, dir)
	var k: Vector3 = g.player.global_position
	var away := ((k - POST) * Vector3(1, 0, 1)).normalized()
	# Never through him: he may be standing just where the lens would go, and he is dragged home past Kael.
	var his := (_pos() - k) * Vector3(1, 0, 1)
	var room := -1.0
	var far := 3.0
	var plain := away
	for deg in [0.0, 50.0, -50.0, 75.0, -75.0, 100.0, -100.0, 130.0, -130.0]:
		var w := plain.rotated(Vector3.UP, deg_to_rad(deg))
		var at := Vector2(w.x, w.z) * (3.4 if deg == 0.0 else 5.4)
		var d := Geometry2D.get_closest_point_to_segment(at, Vector2(his.x, his.z), Vector2(POST.x - k.x, POST.z - k.z)).distance_to(at)
		if d > room + 0.05 and room < 5.0:
			room = d
			away = w
			far = 3.0 if deg == 0.0 else 5.0
	var side := away.cross(Vector3.UP)
	g.combat.lock_target = null
	g.combat.giant.g = g
	g.combat.giant.shot(3.9, func(x: float): return g.player.global_position + away * lerpf(far, far + 0.6, x) - side * 1.25 + Vector3.UP * lerpf(0.5, 0.75, x),
		func(_x: float): return (g.player.global_position + Vector3.UP * 0.9).lerp(fb.at("chest"), 0.62), {"fov": 54.0, "in": 0.5, "out": 0.8})

func _tree(delta: float) -> void:
	var e: CharacterBody3D = g.enemy
	e.velocity = Vector3.ZERO
	match state:
		"plant": _plant(delta)
		"rooted": _rooted(delta)
		"climbing": _climbing(delta)
		"clinging": _clinging(delta)

func _plant(delta: float) -> void:
	var home := (POST - _feet()) * Vector3(1, 0, 1)
	match step:
		0:
			if t > 1.1:
				step = 1
				t = 0.0
				_play("RootSlam", 0.15, true, 1.0)
		1:      # it gathers itself
			if home.length() > 0.5:
				_face_slow(home, delta * 5.0)
			if t > 0.36:
				step = 2
				t = 0.0
				air = true
				_from = _feet()
				_voice("effort", 4.0, 0.8)
				g.combat.sfx("swing_heavy", _pos(), 5.0, 0.55)
				for i in 4:
					g.combat.fx.burst("dust", _from, Vector3(randf_range(-1, 1), 0.4, randf_range(-1, 1)), 2.6)
		2:
			var u := minf(1.0, t / 0.62)
			var p := _from.lerp(POST, u)
			p.y = FLOOR + 3.4 * sin(u * PI)
			g.enemy.global_position = p + Vector3.UP * ENEMY_HALF
			if u >= 1.0:
				step = 3
				t = 0.0
				air = false
				_pound(POST, 1.4)
				_play("Crownfall", 0.12, true, 1.9)
		3:
			g.enemy.rotation.y = lerp_angle(g.enemy.rotation.y, PI, 1.0 - exp(-delta * 7.0))
			if t > 0.64:
				step = 4
				t = 0.0
				ap.speed_scale = 0.0
				_pound(POST + Vector3(0, 0, 1.8), 1.7)
				_voice("roar", 6.0, 0.8)
				grove.set_stage("awake")
				grove.open_nodes(0.0, true)
				grove.seat(POST)
		4:
			if t > 0.55:
				state = "rooted"
				t = 0.0
				cmd_t = 0.5
				_set_radius(0.55)
				node = grove.nearest(g.player.global_position, null)
	dir = -g.enemy.global_basis.z
	body_root.global_position = _feet()
	body_root.rotation.y = g.enemy.rotation.y

func _node_blow(k: int) -> void:
	if state == "clinging":
		due = "node"
		return
	if state != "rooted" or node == null:
		return
	grove.node_hurt(node)
	node["cuts"] = int(node.get("cuts", 0)) + k
	rig.kick(Vector3.BACK, 1.6)
	if int(node["cuts"]) < 2:
		_whip(0.42)
		return
	grove.burst_node(node)
	log_["nodes"] += 1
	node = null
	_play("Hurt", 0.1, true, 1.0)
	_voice("pain", 5.0, 0.85)
	var gone: int = 3 - grove.alive_nodes().size()
	g.enemy_health = g.enemy_max_health * lerpf(AT[0], 0.5, gone / 3.0)
	cmd_t = 0.7

## A root out of the floor where he stands.
func _whip(after: float) -> void:
	var k: Vector3 = g.player.global_position
	_add_hazard(Vector3(k.x, FLOOR, k.z), "erupt", after + 0.25)

func _rooted(delta: float) -> void:
	var e: CharacterBody3D = g.enemy
	var k: Vector3 = g.player.global_position
	body_root.global_position = POST
	node = grove.nearest(k, node)
	if node == null:
		if t > 0.0:
			_start_climb()
		return
	e.global_position = (node["at"] as Vector3) + Vector3.UP * ENEMY_HALF
	var to := (k - POST) * Vector3(1, 0, 1)
	if to.length() > 0.5:
		body_root.rotation.y = lerp_angle(body_root.rotation.y, clampf(wrapf(atan2(-to.x, -to.z) - PI, -PI, PI), -0.5, 0.5) + PI, 1.0 - exp(-delta * 1.5))
	cmd_t -= delta
	if cmd_t <= 0.0:
		step += 1
		match step % 3:
			0:
				cmd_t = 2.6
				_play("AttackR", 0.12, true, 1.5)
				_voice("effort", 3.0)
				volley = 2
				volley_t = 0.5
			1:
				cmd_t = 2.3
				_play("Attack", 0.12, true, 1.3)
				var v: Vector3 = (g.player.velocity * Vector3(1, 0, 1)).limit_length(5.0) * 0.4
				for i in 3:
					_add_hazard(Vector3(k.x, FLOOR, k.z) + v * float(i) + Vector3(randf_range(-0.4, 0.4), 0, randf_range(-0.4, 0.4)), "erupt", 0.72 + 0.26 * i)
			2:
				cmd_t = 2.6
				_play("Crownfall", 0.12, true, 1.7)
				tide_t = 0.7
	if volley > 0:
		volley_t -= delta
		if volley_t <= 0.0:
			volley -= 1
			volley_t = 0.6
			_throw(_stone(1.4), k, 19.0)
	if not ap.is_playing() or String(ap.current_animation) == "Crownfall" and ap.speed_scale == 0.0 and t > 1.0:
		_play("Idle", 0.4)
		ap.speed_scale = 1.0

# --- Up the trunk ---------------------------------------------------------------------------------------------
func _start_climb() -> void:
	state = "climbing"
	t = 0.0
	step = 0
	node = null
	air = true
	free_hazards_only()
	_play("Phase", 0.12, true, 2.0)
	_voice("roar", 6.0, 1.1)
	_set_radius(0.5)
	grove.unseat()
	_grow_ladder()
	var k: Vector3 = g.player.global_position
	var away := ((k - LADDER) * Vector3(1, 0, 1)).normalized()
	var side := away.cross(Vector3.UP)
	g.combat.lock_target = null
	g.combat.giant.shot(2.7, func(x: float): return g.player.global_position + away * lerpf(2.8, 3.2, x) - side * 1.1 + Vector3.UP * lerpf(0.3, 0.1, x),
		func(_x: float): return (g.player.global_position + Vector3.UP * 0.9).lerp(fb.at("chest"), 0.6), {"fov": 58.0, "in": 0.45, "out": 0.8})

func _climbing(delta: float) -> void:
	var cling := TRUNK + (MODELS[kind]["cling"] as Vector3)
	if step == 0:
		if t > 0.7:
			step = 1
			_from = body_root.global_position
			_play("Climb", 0.2, true, 1.5)
			_pound(POST, 1.2)
	else:
		var u := clampf((t - 0.7) / 1.35, 0.0, 1.0)
		var up := 1.0 - pow(1.0 - u, 1.8)
		body_root.global_position = Vector3(lerpf(_from.x, cling.x, up), lerpf(_from.y, cling.y, up), lerpf(_from.z, cling.z, smoothstep(0.0, 0.5, u)))
		body_root.rotation = Vector3((MODELS[kind]["cling_rot"] as Vector3).x * u, lerp_angle(body_root.rotation.y, float((MODELS[kind]["cling_rot"] as Vector3).y), 1.0 - exp(-delta * 7.0)), 0.0)
		if randf() < delta * 16.0:
			g.combat.fx.burst("wood", body_root.global_position + Vector3(randf_range(-1.4, 1.4), randf_range(0, 4), -0.6), Vector3.BACK, 1.8)
		if u >= 1.0:
			state = "clinging"
			t = 0.0
			step = 0
			pod_t = 2.2
			_play("Cling", 0.4)
			g.enemy.global_position = GROW + Vector3.UP * ENEMY_HALF

## The way up after it: one thick root, torn half off the trunk as it went, up to the ledge where the last growth is.
func _grow_ladder() -> void:
	ladder = Node3D.new()
	g.world_root.add_child(ladder)
	var top := Vector3(NODE.x + 3.4, NODE.y + 0.05, NODE.z + 3.45)
	ladder_pts = PackedVector3Array()
	for i in 25:
		var u := i / 24.0
		ladder_pts.append(Vector3(lerpf(LADDER.x, top.x, u) + 0.16 * sin(u * 9.0), lerpf(FLOOR - 0.5, top.y, u), lerpf(LADDER.z, top.z, smoothstep(0.0, 0.85, u)) + 0.12 * sin(u * 7.0)))
	var m := MeshInstance3D.new()
	m.mesh = Grove.tube(ladder_pts, 0.62, 0.40, 0, 811, 12)
	m.material_override = Grove.root_mat()
	ladder.add_child(m)
	for i in 9:      # stubs and knuckles: what his hands and feet find
		var u := 0.13 + 0.10 * i
		var p := _ladder_at(u)
		var s := 1.0 if i % 2 == 0 else -1.0
		var pts := PackedVector3Array()
		for j in 6:
			var v := j / 5.0
			pts.append(p + Vector3(s * (0.15 + 0.62 * v), 0.10 * sin(v * PI) + 0.16 * v, 0.30 * sin(v * 2.2)))
		var b := MeshInstance3D.new()
		b.mesh = Grove.tube(pts, 0.19, 0.07, 0, 830 + i, 7)
		b.material_override = Grove.root_mat()
		ladder.add_child(b)
	# The shelf: roots grown flat into one another, wide enough to swing on.
	var shelf := Node3D.new()
	ladder.add_child(shelf)
	shelf.position = NODE + Vector3.UP * 0.02
	for i in 7:
		var off := (i - 3) * 0.52
		var side := LEDGE.cross(Vector3.UP)
		var sp := PackedVector3Array()
		var len_ := 6.7 - 0.16 * off * off - 0.35 * (i % 2)
		for j in 11:
			var v := j / 10.0
			sp.append((LEDGE * lerpf(2.0, len_, v) - side * (off + 0.5 + 0.12 * sin(v * 7.0 + i * 2.0))) + Vector3.UP * (-0.36 - 0.10 * absf(sin(v * 5.0 + i)) - 0.5 * v * v * v))
		var q := MeshInstance3D.new()
		q.mesh = Grove.tube(sp, 0.42, 0.26, 0, 860 + i, 9)
		q.material_override = Grove.root_mat()
		shelf.add_child(q)
	var stand := StaticBody3D.new()
	var bs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(4.6, 0.5, 3.9)
	bs.shape = bx
	stand.add_child(bs)
	shelf.add_child(stand)
	stand.position = LEDGE * 4.5 - LEDGE.cross(Vector3.UP) * 0.5 + Vector3.DOWN * 0.25
	stand.rotation.y = -atan2(LEDGE.z, LEDGE.x)
	ladder.position.y = -7.6
	ladder.create_tween().tween_property(ladder, "position:y", 0.0, 1.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var l := OmniLight3D.new()
	l.light_color = SAP_LIGHT
	l.light_energy = 1.7
	l.omni_range = 6.0
	ladder.add_child(l)
	l.position = LADDER + Vector3(0.0, 2.2, 1.6)
	g.combat.sfx("root_burst", LADDER, 5.0, 0.7)
	grove.open_nodes(0.0, true, [GROW])
	trunk_node = grove.nodes[-1]

const SAP_LIGHT := Color("#ffc070")
func _ladder_at(u: float) -> Vector3:
	var x := clampf(u, 0.0, 1.0) * (ladder_pts.size() - 1)
	var i := mini(int(x), ladder_pts.size() - 2)
	return ladder_pts[i].lerp(ladder_pts[i + 1], x - i)
## The point of it at a height over the floor.
func _ladder_y(h: float) -> Vector3: return _ladder_at((h + 0.5) / (NODE.y + 0.05 - FLOOR + 0.5))

func _clinging(delta: float) -> void:
	var cling := TRUNK + (MODELS[kind]["cling"] as Vector3)
	var sway := Vector3(sin(t * 0.9) * 0.10, sin(t * 0.7) * 0.10, maxf(0.0, sin(t * 0.6)) * 0.08)
	body_root.global_position = cling + sway
	g.enemy.global_position = GROW + Vector3.UP * ENEMY_HALF
	pod_t -= delta
	var k: Vector3 = g.player.global_position
	if k.y > NODE.y - 1.2:      # he does not step off the ledge by mistake
		var off := (k - DECK_AT) * Vector3(1, 0, 1)
		if off.length() > 1.6:
			var to := DECK_AT + off.limit_length(1.6)
			g.player.global_position = Vector3(to.x, k.y, to.z)
	if pod_t <= 0.0:
		pod_t = 3.0
		if k.y < FLOOR + 1.6:
			_add_hazard(Vector3(k.x, FLOOR, k.z), "fall", 1.1)
		elif k.y > NODE.y - 1.0:
			_add_hazard(Vector3(k.x, NODE.y + 0.05, k.z), "pod", 1.2)

## Both hands, both feet, and a tree that does not want him on it.
func climb_move() -> Dictionary:
	log_["climbs"] += 1
	free_hazards_only()
	var c = g.combat
	c.lock_target = null
	var from: Vector3 = Vector3(g.player.global_position.x, FLOOR, g.player.global_position.z)
	var out := Vector3.BACK      # away from the trunk
	var foot := LADDER + out * 1.05
	var r := clampf(from.distance_to(foot) / 7.0, 0.25, 1.1)
	var T := {"hop": r + 0.12, "on": r + 0.45, "a": r + 1.05, "b": r + 1.6, "slip": r + 1.95, "back": r + 2.85, "c": r + 3.35, "rim": r + 3.95, "over": r + 4.7}
	var H := func(x: float) -> float:      # how high his hands are
		return 2.75 + 0.95 * _ease(T["on"] + 0.15, T["a"], x) + 0.95 * _ease(T["a"] + 0.08, T["b"], x) - 0.55 * _ease(T["slip"], T["slip"] + 0.22, x) + 0.75 * _ease(T["back"] - 0.15, T["back"] + 0.12, x) + 1.15 * _ease(T["back"] + 0.2, T["c"], x) + 1.45 * _ease(T["c"] + 0.05, T["rim"], x)
	var slip := func(x: float) -> float: return _ease(T["slip"], T["slip"] + 0.2, x) * (1.0 - _ease(T["back"] - 0.3, T["back"], x))
	var hang := func(x: float) -> Vector3:
		var h: float = H.call(x)
		var p := _ladder_y(maxf(0.2, h - 0.9)) + out * lerpf(0.86, 1.0, slip.call(x))
		p.y = FLOOR + h - 1.95 - 0.12 * float(slip.call(x))
		return p + Vector3.RIGHT * float(slip.call(x)) * 0.45 * sin((x - T["slip"]) * 5.2)
	var land := NODE + Vector3(3.95, 0.05, 2.1)
	return {"secs": float(T["over"]) + 0.1, "in": 0.4, "out": 0.8,
		"feet": func(x: float) -> Transform3D:
			if x < r:
				return Body.stand(from.lerp(foot, _ease(0.0, 1.0, x / r) * 0.4 + 0.6 * x / r), foot - from, -out)
			if x < T["hop"]:
				return Body.stand(foot, -out, -out)
			if x < T["on"]:
				var k: float = (x - T["hop"]) / (T["on"] - T["hop"])
				return Body.stand(foot.lerp(hang.call(T["on"]), 1.0 - pow(1.0 - k, 1.7)), -out, -out)
			if x < T["rim"]:
				return Body.stand(hang.call(x), -out, -out)
			var u := _ease(T["rim"], T["over"], x)
			var p: Vector3 = (hang.call(T["rim"]) as Vector3).lerp(land, u)
			p.y = lerpf((hang.call(T["rim"]) as Vector3).y, land.y, 1.0 - pow(1.0 - clampf(u * 1.25, 0.0, 1.0), 2.0))
			return Body.stand(p, (-out).lerp((GROW - land) * Vector3(1, 0, 1), _ease(0.6, 1.0, u)), -out),
		"body": func(x: float) -> Array:
			if x < r:
				return ["pair_run", "guard", "Sprint_Loop", fposmod(x * 1.05, 0.66), 1.0]
			if x < T["on"]:
				return ["pair_jump", "air", "Jump_Start", minf((6.0 + (x - r) * 34.0) / 30.0, 1.2), 1.0]
			if x < T["rim"] + 0.25:
				return ["ladder", "guard", "Idle_Loop", 0.0, 1.0]
			return ["pair_land", "step", "Jump_Land", (4.0 + (x - T["rim"] - 0.25) * 30.0) / 30.0, 1.0],
		"limbs": func(x: float) -> Dictionary:
			var w := _ease(T["on"] - 0.16, T["on"], x) * (1.0 - _ease(T["rim"] + 0.35, T["rim"] + 0.6, x))
			if w <= 0.0:
				return {}
			var h: float = H.call(x)
			var s: float = slip.call(x)
			# hand over hand: the one that is not holding goes up
			var n := x * 3.4
			var l := _ladder_y(h + 0.10 + 0.20 * sin(n)) + Vector3(-0.30, 0.0, 0.34)
			var rr := _ladder_y(h + 0.10 - 0.20 * sin(n)) + Vector3(0.30, 0.0, 0.34)
			rr = rr.lerp(_ladder_y(h - 1.2) + Vector3(0.95, 0.0, 1.0), s)
			var fl := _ladder_y(h - 1.52 - 0.18 * sin(n)) + Vector3(-0.28, 0.0, 0.52)
			var fr := _ladder_y(h - 1.52 + 0.18 * sin(n)) + Vector3(0.28, 0.0, 0.52)
			var o := {"w": w, "hand_l": l, "hand_r": rr}
			if s < 0.4 and x < T["rim"]:
				o["foot_l"] = fl
				o["foot_r"] = fr
			return o,
		"tilt": func(x: float) -> Quaternion: return Quaternion(Vector3.RIGHT, -0.14 * _ease(T["on"], T["a"], x) * (1.0 - _ease(T["rim"], T["over"], x)) + 0.22 * float(slip.call(x))),
		"beats": [
			[T["hop"], func():
				c.sfx("kael_effort", g.player.global_position, 1.0)
				c.fx.burst("dust", foot, Vector3.UP, 1.3)],
			[T["on"], func(): _grip_fx(0.9)],
			[T["a"], func(): _grip_fx(1.05)],
			[T["b"], func(): _grip_fx(0.95)],
			[T["slip"] - 0.12, func():      # it feels him there, and wrenches at the whole of it
				_voice("roar", 5.0, 1.15)
				_play("Phase", 0.12, true, 1.5)
				g.cam_shake = maxf(g.cam_shake, 0.75)
				c.sfx("root_creak", g.player.global_position, 6.0, 0.7)
				for i in 6:
					c.fx.burst("wood", _ladder_y(randf_range(3.0, 7.0)), Vector3(randf_range(-1, 1), 0.2, 1.0), 2.0)
					c.fx.burst("dust", _ladder_y(randf_range(3.0, 7.0)), Vector3.BACK, 1.6)],
			[T["slip"] + 0.05, func(): c.sfx("kael_pain", g.player.global_position, 1.0, 1.05)],
			[T["back"] - 0.1, func():
				_grip_fx(0.85)
				_play("Cling", 0.4)],
			[T["c"], func(): _grip_fx(1.0)],
			[T["rim"], func(): c.sfx("kael_effort", g.player.global_position, 3.0, 0.85)],
			[T["over"] - 0.25, func(): c.sfx("iron_step", g.player.global_position, 0.0, 0.9)]],
		"eye": func(x: float) -> Vector3:
			var k: Vector3 = g.player.global_position
			var u := _ease(T["c"], T["over"], x)
			return k + Vector3(lerpf(3.1, 3.6, u), lerpf(-0.5, 0.9, u), lerpf(3.6, 5.2, u)) + Vector3(-0.7, -0.7, 0.8) * float(slip.call(x)),
		"look": func(x: float) -> Vector3:
			var k: Vector3 = g.player.global_position
			return (k + Vector3(-0.45, lerpf(0.5, 1.0, _ease(r, T["a"], x)), 0.0)).lerp(GROW + Vector3(-0.3, 1.5, 0.0), 0.45 * _ease(T["c"], T["over"], x)),
		"fov": 54.0,
		"done": func():
			t = 0.0
			pod_t = 2.4
			g._place_player(land + Vector3.UP * 0.95, atan2(-(GROW - land).x, -(GROW - land).z))}

func _grip_fx(pitch: float) -> void:
	var p: Vector3 = g.player.global_position + Vector3.UP * 0.9 + Vector3.FORWARD * 0.4
	g.combat.sfx("hit_wood", p, -3.0, pitch)
	g.combat.sfx("kael_effort", p, 0.0, pitch)
	g.combat.fx.burst("wood", p, Vector3.BACK + Vector3.DOWN * 0.4, 1.0)

## Up off the ledge and down into the growth with all of his weight; it lets go of the tree, and he goes after it.
func node_move() -> Dictionary:
	free_hazards_only()
	state = "paired"
	t = 0.0
	var c = g.combat
	c.lock_target = null
	var from: Vector3 = g.player.global_position + Vector3.DOWN * 0.9
	var way := LEDGE      # from the growth to him: along the ledge
	var run := GROW + way * 2.6 + Vector3.UP * 0.05
	var at := GROW + way * 0.98 + Vector3.UP * 0.05
	var T := {"set": 0.55, "leap": 0.85, "in": 1.42, "push": 2.0, "go": 2.35, "jump": 2.62, "land": 3.55, "end": 5.6}
	var hang := body_root.global_position
	var fall := CENTER + Vector3(-1.2, 0.0, -2.6)
	var down := CENTER + Vector3(3.0, 0.0, 1.0)
	var bulb := GROW + Vector3.UP * 1.05
	return {"secs": T["end"], "in": 0.4, "out": 0.9,
		"feet": func(x: float) -> Transform3D:
			_off_the_tree(x, T, hang, fall)
			if x < T["set"]:
				return Body.stand(from.lerp(run, _ease(0.0, T["set"], x)), (run - from) if from.distance_to(run) > 0.6 and x < 0.3 else -way, -way)
			if x < T["leap"]:
				return Body.stand(run, -way, -way)
			if x < T["go"]:
				var k := clampf((x - T["leap"]) / (T["in"] - T["leap"]), 0.0, 1.0)
				return Body.stand(run.lerp(at + Vector3.UP * 0.35 * (1.0 - _ease(T["in"], T["push"], x)), k) + Vector3.UP * 1.35 * sin(k * PI) * (1.0 - 0.25 * k), -way, -way)
			if x < T["jump"]:
				return Body.stand(at, (-way).slerp(Vector3.BACK, _ease(T["go"], T["jump"], x)), -way)
			var u := clampf((x - T["jump"]) / (T["land"] - T["jump"]), 0.0, 1.0)
			var p := at.lerp(down, u)
			p.y = lerpf(at.y, FLOOR, u * u) + 0.9 * sin(u * PI) * (1.0 - u)
			return Body.stand(p, (down - at).lerp(fall - down, _ease(T["land"], T["land"] + 0.5, x)), Vector3.BACK),
		"body": func(x: float) -> Array:
			if x < T["set"]:
				return ["pair_rest", "gesture", "Sword_Idle", x, 1.0]
			if x < T["in"] - 0.12:
				return ["pair_lift", "guard", "Sword_Attack", lerpf(3.0, 8.0, _ease(T["set"], T["in"] - 0.2, x)) / 30.0, 1.0]
			if x < T["go"]:
				return ["pair_lift", "guard", "Sword_Attack", lerpf(8.0, 11.4, clampf((x - T["in"] + 0.12) / 0.13, 0.0, 1.0)) / 30.0, 1.0]
			if x < T["land"] - 0.05:
				return ["pair_air", "air", "Jump_Loop", fposmod(x, 0.6), 1.0]
			if x < T["land"] + 0.75:
				return ["pair_land", "step", "Jump_Land", (4.0 + (x - T["land"] + 0.05) * 24.0) / 30.0, 1.0]
			return ["pair_rest", "gesture", "Sword_Idle", fposmod(x, 1.6), 0.6],
		"limbs": func(x: float) -> Dictionary:
			var w := _ease(T["in"] - 0.16, T["in"] - 0.03, x) * (1.0 - _ease(T["go"], T["go"] + 0.15, x))
			if w <= 0.0:
				return {}
			var into := (Vector3.DOWN * 0.62 - way * 0.78).normalized()
			return {"w": w, "both": true, "hand_r": bulb - into * lerpf(0.98, 0.55, _ease(T["in"] - 0.05, T["push"], x)), "blade": into},
		"tilt": func(x: float) -> Quaternion: return Quaternion(Vector3.RIGHT, 0.22 * _ease(T["set"], T["leap"], x) * (1.0 - _ease(T["in"] - 0.2, T["in"], x)) - 0.34 * _ease(T["in"] - 0.15, T["in"], x) * (1.0 - _ease(T["go"], T["jump"], x))),
		"beats": [
			[T["leap"], func(): c.sfx("kael_effort", g.player.global_position, 4.0, 0.8)],
			[T["in"] - 0.12, func(): c.sfx("swing_heavy", g.player.global_position, 3.0)],
			[T["in"], func():
				grove.node_hurt(trunk_node)
				c.weigh("heavy", -way)
				c.sfx("hit_flesh", bulb, 5.0, 0.7)
				c.fx.burst("sap", bulb, way + Vector3.UP, 2.4)
				_play("Hurt", 0.08, true, 0.7)
				_voice("pain", 6.0, 0.8)],
			[T["push"], func():
				grove.node_hurt(trunk_node)
				c.weigh("heavy", -way)
				c.sfx("core_hit", bulb, 5.0, 0.6)
				c.fx.burst("sap", bulb, way * 0.6 + Vector3.UP, 3.0)
				c.sfx("kael_effort", g.player.global_position, 4.0, 0.7)],
			[T["go"], func():
				grove.burst_node(trunk_node)
				c.weigh("finisher")
				_voice("stagger", 7.0, 1.0)
				for i in 5:
					c.fx.burst("wood", fb.at("hand.L").lerp(fb.at("hand.R"), i / 4.0), Vector3(0, 0.4, 1), 2.4)],
			[T["go"] + 1.0, func():
				pieces.shed_some(3, fb, Vector3.BACK)
				_pound(fall, 1.9)
				c.weigh("finisher")
				g.cam_shake = maxf(g.cam_shake, 1.0)
				g.play_rumble()
				grove.set_stage("broken")],
			[T["land"], func():
				c.sfx("iron_step", g.player.global_position, 3.0, 0.8)
				c.fx.burst("dust", down, Vector3.UP, 2.0)
				g.cam_shake = maxf(g.cam_shake, 0.35)],
			[T["end"] - 0.95, func():
				_play("Phase", 0.35, true, 1.25)
				_voice("roar", 8.0, 1.05)
				g.cam_shake = maxf(g.cam_shake, 0.7)]],
		"eye": func(x: float) -> Vector3:
			var a := GROW + Vector3(2.6, 1.0, 6.4) - Vector3(0.5, 0.2, 0.7) * _ease(T["leap"], T["push"], x)
			return a.lerp(down + Vector3(3.6, 1.15, 5.6), _ease(T["go"] + 0.35, T["land"] + 0.35, x)),
		"look": func(x: float) -> Vector3:
			var a: Vector3 = (GROW + LEDGE * 0.7 + Vector3.UP * 1.45).lerp(hang + Vector3.UP * 2.6, 0.13)
			var both: Vector3 = (g.player.global_position + Vector3.UP * 0.3).lerp(body_root.global_position + Vector3.UP * 2.2, 0.34)
			a = a.lerp(both, _ease(T["go"] + 0.15, T["go"] + 0.6, x))
			return a.lerp(fall.lerp(down, 0.42) + Vector3.UP * lerpf(1.3, 1.9, _ease(T["land"] + 0.8, T["end"], x)), _ease(T["land"] - 0.2, T["land"] + 0.4, x)),
		"fov": 62.0,
		"done": func(): _third()}

func _off_the_tree(x: float, T: Dictionary, hang: Vector3, fall: Vector3) -> void:
	var u := clampf((x - float(T["go"])) / 1.0, 0.0, 1.0)
	if u <= 0.0:
		body_root.global_position = hang + Vector3(0.05 * sin(x * 31.0), 0.0, 0.0) * _ease(T["in"], T["push"], x)
		return
	if step != 91:
		step = 91
		_play("Death", 0.25, true, 1.0)
	air = u < 1.0
	var p := hang.lerp(fall, smoothstep(0.0, 0.9, u))
	p.y = lerpf(hang.y, FLOOR, u * u)
	if u < 1.0:
		ap.speed_scale = 0.9
	elif x < float(T["end"]) - 0.95:
		ap.speed_scale = clampf((1.32 - ap.current_animation_position) * 6.0, 0.0, 1.6)
	else:
		ap.speed_scale = 1.0
	var face := (Vector3(CENTER.x + 3.0, 0, CENTER.z + 1.0) - fall) * Vector3(1, 0, 1)
	g.enemy.rotation = Vector3(0.0, lerp_angle(float((MODELS[kind]["cling_rot"] as Vector3).y), atan2(-face.x, -face.z), smoothstep(0.0, 0.8, u)), 0.0)
	g.enemy.global_position = p + Vector3.UP * ENEMY_HALF
	body_root.global_position = p
	body_root.rotation = Vector3(-0.35 * sin(u * PI), g.enemy.rotation.y, 0.0)

func _third() -> void:
	phase = 3
	air = false
	state = "phase_shift"
	t = 0.7
	g.enemy_health = g.enemy_max_health * AT[1]
	open_len = 1.5
	first_attack = "run_down"
	recent.clear()
	_set_radius(1.25)
	body_root.rotation = Vector3(0, g.enemy.rotation.y, 0)
	dir = -g.enemy.global_basis.z
	if is_instance_valid(ladder):
		var l := ladder
		var tw := l.create_tween()
		tw.tween_property(l, "position:y", -8.5, 2.5)
		tw.tween_callback(l.queue_free)

# --- He is on it ----------------------------------------------------------------------------------------------
func grab_move() -> Dictionary:
	takes += 1
	log_["torn"] += 1
	return _tear([["antler", 0], ["branch", 0], ["antler", 1], ["branch", 1]][(takes - 1) % 4])

## Up over its knee, both hands on what grows out of it, feet against its skull, and back with all he has. Then the
## point of the thing goes into its own neck.
func _tear(what: Array) -> Dictionary:
	_enter_pair()
	bowed = false
	ap.speed_scale = 0.0
	var c = g.combat
	var from: Vector3 = Vector3(g.player.global_position.x, FLOOR, g.player.global_position.z)
	var o := _feet()
	var f: Vector3 = -g.enemy.global_basis.z
	dir = f
	var rt := f.cross(Vector3.UP)
	var near: float = signf((from - o).dot(rt)) if absf((from - o).dot(rt)) > 0.2 else 1.0
	var s: float = near if String(what[0]) == "antler" else -1.0
	if String(what[0]) == "antler" and not pieces.has(what[0], s):
		s = -s
	var P: Dictionary = pieces.spec(what[0], s)      # {"bone", "grip", "root", "mesh"}, in the shape it stands in
	var bone := String(P["bone"])
	var grip := func() -> Vector3: return pieces.at(fb, bone, P["grip"])
	var stem := func() -> Vector3: return pieces.at(fb, bone, P["root"])
	var G0: Vector3 = grip.call()
	var away: Vector3 = ((G0 - fb.at("chest")) * Vector3(1, 0, 1)).normalized()
	away = (f * 0.9 + rt * s * 0.75).normalized() if away.length() < 0.2 or away.dot(f) < 0.2 else (away + f * 0.5 + rt * s * 0.3).normalized()
	var knee := o + f * 1.15 + rt * s * 1.0
	var foot := knee + away * 0.75
	foot.y = FLOOR
	var r := clampf(from.distance_to(foot) / 7.5, 0.2, 0.8)
	var T := {"hop": r + 0.08, "step": r + 0.34, "on": r + 0.62, "p1": r + 1.05, "p2": r + 1.62, "off": r + 2.2, "land": r + 2.68, "wind": r + 3.05, "in": r + 3.32, "back": r + 3.95, "end": r + 4.6}
	var fall := foot + away * 0.95
	fall.y = FLOOR
	var stab := func() -> Vector3:      # up under the ribs, as high as he can drive it
		var q: Vector3 = fb.at("chest").lerp(fb.at("spine"), 0.35) + away * 0.45
		return Vector3(q.x, minf(q.y, FLOOR + 2.05), q.z)
	var pull := func(x: float) -> float: return 0.5 * _ease(T["p1"] - 0.12, T["p1"] + 0.1, x) * (1.0 - _ease(T["p1"] + 0.12, T["p1"] + 0.36, x)) + 0.85 * _ease(T["p2"] - 0.16, T["p2"] + 0.1, x)
	var hang := func(x: float) -> Vector3: return (grip.call() as Vector3) + away * (0.42 + 0.20 * float(pull.call(x))) - Vector3.UP * (1.78 + 0.10 * float(pull.call(x)))
	var held := {"n": null, "off": Transform3D.IDENTITY}
	var q0: Vector3 = stab.call()
	var strike := Vector3(q0.x, FLOOR, q0.z) + away * 0.95
	return {"secs": T["end"], "in": 0.35, "out": 0.8,
		"feet": func(x: float) -> Transform3D:
			_torn_at(x, T, s, held)
			if x < r:
				return Body.stand(from.lerp(foot, smoothstep(0.0, 1.0, x / r) * 0.5 + 0.5 * x / r), foot - from if from.distance_to(foot) > 0.6 and x < r * 0.75 else -away, -away)
			if x < T["hop"]:
				return Body.stand(foot, -away, -away)
			var kn: Vector3 = knee + Vector3.UP * 0.95
			if x < T["step"]:
				var k: float = (x - T["hop"]) / (T["step"] - T["hop"])
				return Body.stand(foot.lerp(kn, k) + Vector3.UP * 0.35 * sin(k * PI), -away, -away)
			if x < T["on"]:
				var k2: float = (x - T["step"]) / (T["on"] - T["step"])
				return Body.stand(kn.lerp(hang.call(x), smoothstep(0.0, 1.0, k2)) + Vector3.UP * 0.3 * sin(k2 * PI), -away, -away)
			if x < T["off"]:
				return Body.stand(hang.call(x), -away, -away)
			if x < T["land"]:
				var k3: float = (x - T["off"]) / (T["land"] - T["off"])
				var a: Vector3 = hang.call(T["off"])
				var p := a.lerp(fall, k3)
				p.y = lerpf(a.y, FLOOR, k3 * k3)
				return Body.stand(p, -away, -away)
			var k4 := _ease(T["wind"] - 0.05, T["in"], x) * (1.0 - _ease(T["back"], T["end"] - 0.15, x))
			return Body.stand(fall.lerp(strike, k4), -away, -away),
		"body": func(x: float) -> Array:
			if x < r:
				return ["pair_run", "guard", "Sprint_Loop", fposmod(x * 1.05, 0.66), 1.0]
			if x < T["on"] - 0.08:
				return ["pair_jump", "air", "Jump_Start", minf((6.0 + (x - r) * 32.0) / 30.0, 1.2), 1.0]
			if x < T["off"]:
				return ["ladder", "guard", "Push_Loop", 0.2 + 0.25 * float(pull.call(x)), 1.0]
			if x < T["wind"] - 0.1:
				return ["pair_land", "step", "Jump_Land", (4.0 + (x - T["off"]) * 22.0) / 30.0, 1.0]
			if x < T["in"] - 0.1:
				return ["pair_lift", "guard", "Sword_Attack", lerpf(4.0, 8.4, _ease(T["wind"] - 0.1, T["in"] - 0.12, x)) / 30.0, 1.0]
			if x < T["back"] + 0.1:
				return ["pair_lift", "guard", "Sword_Attack", lerpf(8.4, 11.6, clampf((x - T["in"] + 0.1) / 0.11, 0.0, 1.0)) / 30.0, 1.0]
			return ["pair_rest", "gesture", "Sword_Idle", fposmod(x, 1.6), 0.6],
		"limbs": func(x: float) -> Dictionary:
			if x < T["off"] + 0.02:
				var w := _ease(T["on"] - 0.16, T["on"], x)
				if w <= 0.0:
					return {}
				var gr: Vector3 = grip.call()
				var st: Vector3 = stem.call()
				var along := (st - gr).normalized()
				var brace := (st + (fb.at(bone) as Vector3)) * 0.5
				var side := (-away).cross(Vector3.UP)
				var low: Vector3 = (hang.call(x) as Vector3)
				return {"w": w, "hand_l": gr - along * 0.12, "hand_r": gr + along * 0.22, "foot_l": low - away * 0.42 - side * 0.16 + Vector3.UP * 0.30, "foot_r": low - away * 0.52 + side * 0.16 + Vector3.UP * 0.62}
			if x > T["in"] - 0.16 and x < T["back"]:
				var w2 := _ease(T["in"] - 0.16, T["in"] - 0.02, x) * (1.0 - _ease(T["back"] - 0.2, T["back"], x))
				var q: Vector3 = stab.call()
				var a := (strike + Vector3.UP * 1.25 - q).normalized()
				return {"w": w2, "hand_l": q + a * lerpf(0.75, 0.5, _ease(T["in"], T["in"] + 0.3, x)), "hand_r": q + a * lerpf(0.98, 0.72, _ease(T["in"], T["in"] + 0.3, x))}
			return {},
		"tilt": func(x: float) -> Quaternion:
			return Quaternion(Vector3.RIGHT, 0.42 * float(pull.call(x)) * (1.0 - _ease(T["off"] + 0.15, T["land"], x)) - 0.12 * _ease(T["on"], T["on"] + 0.2, x) * (1.0 - _ease(T["p1"] - 0.1, T["p1"], x)) - 0.18 * _ease(T["in"] - 0.12, T["in"], x) * (1.0 - _ease(T["back"], T["end"], x))),
		"beats": [
			[T["hop"], func(): c.sfx("kael_effort", g.player.global_position, 1.0)],
			[T["step"], func():
				c.sfx("hit_stone", knee, 0.0, 0.8)
				c.fx.burst("dust", knee + Vector3.UP * 0.9, Vector3.UP, 1.1)],
			[T["on"], func():
				_grip_fx(0.9)
				pieces._sword(g, false)],
			[T["p1"], func(): _wrench(stem.call(), away, 1.0)],
			[T["p2"], func(): _wrench(stem.call(), away, 1.7)],
			[T["off"], func():
				held["n"] = pieces.take(what[0], s, g, fb)
				var q: Vector3 = stem.call()
				c.weigh("finisher", away)
				c.sfx("root_burst", q, 6.0, 1.2)
				c.sfx("hit_flesh", q, 5.0, 0.7)
				c.fx.burst("wood", q, away + Vector3.UP * 0.6, 3.0)
				for i in 3:
					c.fx.burst("sap", q, away + Vector3(randf_range(-0.6, 0.6), 0.8, randf_range(-0.6, 0.6)), 2.8)
				pieces.wound(bone, P["root"], g)
				_voice("roar", 8.0, 1.25)
				rig.kick(-away, 1.6)
				fb.turn("head", Vector3(24, -20 * s, 16 * s), 14.0)],
			[T["land"], func():
				c.sfx("iron_step", g.player.global_position, 1.0, 0.8)
				c.fx.burst("dust", fall, Vector3.UP, 1.4)
				fb.turn("head", Vector3(-4, 0, 0), 5.0)],
			[T["in"] - 0.14, func():
				c.sfx("kael_effort", g.player.global_position, 5.0, 0.75)
				c.sfx("swing_heavy", g.player.global_position, 3.0)],
			[T["in"], func():
				var q: Vector3 = stab.call()
				if is_instance_valid(held["n"]):
					pieces.leave_in(held["n"], fb, "chest", q, (q - (g.player.global_position + Vector3.UP * 0.5)).normalized())
				held["n"] = null
				c.sfx("hit_flesh", q, 6.0, 0.6)
				c.fx.burst("sap", q, away + Vector3.UP * 0.5, 3.0)
				c.fx.burst("sap", q, away - Vector3.UP * 0.2, 2.2)
				c.fx.burst("wood", q, away, 1.8)
				_voice("pain", 7.0, 0.75)
				rig.kick(-away, 3.0)
				c.finisher.bare = true
				c.duel._finishing_blow()
				c.finisher.bare = false],
			[T["back"], func(): _voice("effort", 4.0, 0.7)]],
		"eye": func(x: float) -> Vector3:
			var u := _ease(T["off"], T["land"], x)
			var m := o + f * 1.2
			return m + rt * s * lerpf(3.9, 3.9, u) + f * lerpf(4.5, 3.4, u) + Vector3.UP * lerpf(1.25, 1.55, _ease(r, T["on"], x) * (1.0 - u)),
		"look": func(x: float) -> Vector3:
			var u := _ease(r, T["on"], x) * (1.0 - _ease(T["off"], T["land"], x))
			return o + f * 1.15 + rt * s * 0.45 + Vector3.UP * lerpf(1.75, 3.05, u),
		"fov": func(x: float) -> float: return 52.0 - 5.0 * _ease(T["on"], T["off"], x) + 5.0 * _ease(T["off"], T["land"], x),
		"done": func():
			fb.slack(4.0)
			pieces.put_down(g)
			if is_instance_valid(held["n"]):
				(held["n"] as Node).queue_free()
			if g.enemy_dead or state != "paired":
				return
			c.duel.broken_t = 0.0
			state = "chase"
			t = 0.0
			ap.speed_scale = 1.0
			cooldown = 1.1
			hurt_t = 0.7
			_play("Hurt", 0.45, true, 0.8)}

func _wrench(p: Vector3, away: Vector3, k: float) -> void:
	var c = g.combat
	c.weigh("heavy", away)
	c.sfx("root_creak", p, 5.0, 1.2 / k)
	c.sfx("hit_wood", p, 4.0, 0.7)
	c.sfx("kael_effort", g.player.global_position, 3.0 + k, 0.8)
	c.fx.burst("wood", p, away + Vector3.UP * 0.3, 1.6 * k)
	c.fx.burst("sap", p, away + Vector3.UP * 0.6, 1.4 * k)
	_voice("pain", 4.0, 1.0)
	rig.kick(away, 0.45 * k)
	fb.turn("head", Vector3(-9 * k, 0, 0), 12.0)

## What he has in his hands goes with them.
func _torn_at(x: float, T: Dictionary, _s: float, held: Dictionary) -> void:
	g.enemy.velocity = Vector3.ZERO
	if held["n"] != null and is_instance_valid(held["n"]) and x < float(T["in"]):
		pieces.carry(held["n"], g, _ease(T["wind"] - 0.2, T["in"] - 0.05, x))
	if x > float(T["in"]) + 0.35 and x < float(T["in"]) + 0.45:
		fb.turn("chest", Vector3(9, 0, 0), 4.0)

# --- The last of it ---------------------------------------------------------------------------------------------
## [when, what]: it has nothing left but its fists and what it can tear out of the floor.
const PLAN := [[0.55, "slam"], [1.95, "throw"], [2.7, "throw"], [3.5, "slam"], [4.9, "wrath"], [6.1, "slam2"], [7.5, "end"]]
func _start_last() -> void:
	if g.combat.paired.on:
		return
	_cancel_attack()
	free_hazards_only()
	chain.clear()
	in_string = false
	phase = 4
	state = "last_root"
	t = 0.0
	step = 0
	tries = 0
	pound_t = -1.0
	_play("Phase", 0.2, true, 1.7)
	_voice("roar", 8.0, 0.85)
	grove.set_stage("last_root")
	pieces.shed_some(2, fb, dir)

var pound_t := -1.0
func _last(delta: float) -> void:
	var e: CharacterBody3D = g.enemy
	var k: Vector3 = g.player.global_position
	e.velocity = Vector3.ZERO
	body_root.global_position = _feet()
	body_root.rotation.y = e.rotation.y
	var to := (k - e.global_position) * Vector3(1, 0, 1)
	if state == "doomed":
		_drink(delta)
		return
	if state != "last_root":
		return
	if pound_t < 0.2:
		_face_slow(to, delta * 2.5)
	if pound_t > 0.0:
		pound_t -= delta
		if pound_t <= 0.0:
			_pound(_feet() + dir * 1.9, 1.5)
			grove.tide(_feet(), 8.5, 3)
	while step < PLAN.size() and t > float(PLAN[step][0]):
		match String(PLAN[step][1]):
			"slam", "slam2":
				_play("Crownfall", 0.14, true, 1.75)
				ap.speed_scale = 1.0
				pound_t = 1.208 / 1.75
				_voice("effort", 4.0, 0.85)
			"throw":
				_play("AttackR" if step % 2 == 0 else "Attack", 0.12, true, 1.7)
				_throw(_stone(1.7), k, 19.0)
			"wrath":
				_play("Phase", 0.15, true, 1.6)
				_wrath(Vector3(k.x, FLOOR, k.z), 4)
			"end":
				_kneel()
				return
		step += 1

## Its knees hit the floor. One black root is in its heart, and it is drinking.
func _kneel() -> void:
	ending = true
	state = "doomed"
	t = 0.0
	tries = -1
	drunk = 0.0
	free_hazards_only()
	g.enemy_health = g.enemy_max_health * 0.10
	pose.let_go()
	dir = -g.enemy.global_basis.z
	_play("Death", 0.25, true, 1.1)
	_voice("stagger", 6.0, 0.8)
	g.combat.slow_motion(0.35, 0.5)
	_knees(0.72)
	_grow_feed()

func _feed_at(u: float) -> Vector3:
	if feed_pts.is_empty():
		return fb.at("chest")
	var x := clampf(u, 0.0, 1.0) * (feed_pts.size() - 1)
	var i := mini(int(x), feed_pts.size() - 2)
	return feed_pts[i].lerp(feed_pts[i + 1], x - i)

const CUT := 0.52
func _lay_feed() -> void:
	var o := _feet()
	var h := heart_point() + dir * 0.05
	var a := o + dir * 3.0 + Vector3.DOWN * 0.3
	var mid := o + dir * 2.45 + Vector3.UP * 1.75
	feed_pts = PackedVector3Array()
	for i in 25:
		var u := i / 24.0
		feed_pts.append(a.lerp(mid, u).lerp(mid.lerp(h, u), u) + dir.cross(Vector3.UP) * 0.09 * sin(u * 8.0) * sin(u * PI))

func _grow_feed() -> void:
	var me := self
	g.get_tree().create_timer(1.35, false).timeout.connect(func():
		if not is_instance_valid(me.body_root) or not me.ending:
			return
		me._lay_feed()
		var pts: PackedVector3Array = me.feed_pts
		var cut := int(CUT * 24)
		for q in 2:
			var part := pts.slice(0, cut + 1) if q == 0 else pts.slice(cut)
			var m := MeshInstance3D.new()
			m.mesh = Grove.tube(part, 0.25 if q == 0 else 0.19, 0.19 if q == 0 else 0.15, 5 if q == 0 else 2, 900 + q, 11)
			m.material_override = Grove.root_mat(true)
			me.g.world_root.add_child(m)
			if q == 0: me.feed_a = m
			else: me.feed_b = m
			m.scale = Vector3(1, 0.02, 1)
			m.position.y = FLOOR * 0.98
			var tw := m.create_tween().set_parallel(true)
			tw.tween_property(m, "scale", Vector3.ONE, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.tween_property(m, "position:y", 0.0, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		me.pulse = MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = 0.205
		ball.height = 0.62
		me.pulse.mesh = ball
		me.pulse.material_override = Grove.glow_mat(Color("#c4550f"), 0.9)
		me.g.world_root.add_child(me.pulse)
		var l := OmniLight3D.new()
		l.light_color = Color("#ffa040")
		l.light_energy = 1.6
		l.omni_range = 4.0
		me.pulse.add_child(l)
		me.pulse_t = 0.0
		me.g.combat.fx.burst("stone", me._feed_at(0.05), Vector3.UP, 2.0)
		me.g.combat.fx.burst("dust", me._feed_at(0.05), Vector3.UP, 2.0)
		me.g.combat.sfx("root_burst", me._feed_at(0.1), 4.0, 0.8))

func _drink(delta: float) -> void:
	if state == "doomed" and String(ap.current_animation) == "Death" and ap.current_animation_position > 1.24:
		ap.speed_scale = 0.0
	if not is_instance_valid(pulse):
		return
	pulse_t += delta / 0.95
	if pulse_t >= 1.0:
		pulse_t = 0.0
		core_hit = 0.8
		g.combat.sfx("core_hit", fb.at("chest"), -3.0, 0.5)
		if drunk < 0.07 and state == "doomed":      # it is mending, and he can see it
			drunk += 0.008
			g.enemy_health = g.enemy_max_health * (0.10 + drunk)
	pulse.global_position = _feed_at(lerpf(0.06, 0.97, pulse_t))
	pulse.scale = Vector3.ONE * (0.75 + 0.35 * sin(pulse_t * PI))

func kill_move() -> Dictionary:
	_enter_pair()
	var c = g.combat
	c.lock_target = null
	if feed_pts.is_empty():
		_lay_feed()
	var from: Vector3 = Vector3(g.player.global_position.x, FLOOR, g.player.global_position.z)
	var o := _feet()
	var f := dir
	var rt := f.cross(Vector3.UP)
	var s: float = signf((from - o).dot(rt)) if absf((from - o).dot(rt)) > 0.3 else c.paired.open_side(o + f * 2.0 + Vector3.UP * 1.5, rt, 5.0, 1.0)
	var hold := _feed_at(0.40)
	var cut := _feed_at(CUT + 0.03)
	var spot := Vector3(hold.x, FLOOR, hold.z) + rt * s * 0.92 - f * 0.05
	var look_at := (-f * 0.80 - rt * s * 0.60).normalized()
	var kn := "shin.L" if s > 0.0 else "shin.R"
	var r := clampf(from.distance_to(spot) / 6.0, 0.3, 1.2)
	var T := {"take": r + 0.35, "foot": r + 0.8, "h1": r + 1.45, "h2": r + 2.35, "arm": r + 2.75, "h3": r + 3.75, "part": r + 3.95, "slump": r + 4.7, "end": r + 7.4}
	var back := spot + (spot - o).normalized() * 0.9
	back.y = FLOOR
	var hacks := [T["h1"], T["h2"], T["h3"]]
	var swing := func(x: float) -> Array:      # [raised 0..1, which]
		for i in 3:
			var h: float = hacks[i]
			var lift := 0.62 if i < 2 else 0.85
			if x < h + 0.28:
				if x < h - lift:
					return [0.0 if i == 0 else 0.18, i]
				return [_ease(h - lift, h - 0.22, x) if x < h - 0.10 else 1.0 - clampf((x - h + 0.10) / 0.10, 0.0, 1.0), i]
		return [0.0, 2]
	return {"secs": T["end"], "in": 0.55, "out": 1.4,
		"feet": func(x: float) -> Transform3D:
			_dying(x, T)
			if x < r:
				var u := smoothstep(0.0, 1.0, x / r)
				return Body.stand(from.lerp(spot, u), spot - from if from.distance_to(spot) > 0.7 and u < 0.7 else look_at, look_at)
			var b := _ease(T["part"] + 0.35, T["part"] + 1.3, x)
			return Body.stand(spot.lerp(back, b), look_at, look_at),
		"body": func(x: float) -> Array:
			if x < r:
				return ["pair_walk", "guard", "Walk_Loop" if from.distance_to(spot) < 2.0 else "Sprint_Loop", fposmod(x * 0.95, 0.66), 1.0]
			if x < T["part"] + 0.2:
				var w: Array = swing.call(x)
				return ["pair_lift", "guard", "Sword_Attack", lerpf(11.0, 5.0, float(w[0])) / 30.0, 1.0]
			return ["pair_rest", "gesture", "Sword_Idle", fposmod(x, 1.6), 0.6],
		"limbs": func(x: float) -> Dictionary:
			var w := _ease(r + 0.05, T["take"], x) * (1.0 - _ease(T["part"] + 0.02, T["part"] + 0.3, x))
			if w <= 0.0:
				return {}
			var q: Array = swing.call(x)
			var up := float(q[0])
			var k: Vector3 = g.player.global_position
			var right := look_at.cross(Vector3.UP)
			var low := cut + (k + Vector3.UP * 0.25 - cut).normalized() * 0.62 + Vector3.UP * 0.22
			var high := k + Vector3.UP * 1.18 + right * 0.42 - look_at * 0.12
			var hand := low.lerp(high, up)
			var blade: Vector3 = (cut - low).normalized().slerp((Vector3.UP * 0.85 - look_at * 0.6 + right * 0.15).normalized(), up)
			var out := {"w": w, "hand_l": hold + Vector3.UP * 0.05, "hand_r": hand, "blade": blade}
			var pl := _ease(T["foot"] - 0.25, T["foot"], x) * (1.0 - _ease(T["part"], T["part"] + 0.2, x))
			if pl > 0.0:
				var ft: Vector3 = (fb.at(kn) as Vector3) + (k - (fb.at(kn) as Vector3)).normalized() * 0.42 + Vector3.UP * 0.15
				var gnd := spot + right * (0.18 if s < 0.0 else -0.18) + Vector3.UP * 0.12
				out["foot_r" if s < 0.0 else "foot_l"] = gnd.lerp(ft, pl) + Vector3.UP * 0.2 * sin(pl * PI)
			return out,
		"tilt": func(x: float) -> Quaternion:
			var q: Array = swing.call(x)
			var w := _ease(T["take"], T["foot"], x) * (1.0 - _ease(T["part"] + 0.1, T["part"] + 0.5, x))
			return Quaternion(Vector3.RIGHT, w * lerpf(-0.10, 0.20, float(q[0])) + 0.22 * _ease(T["h3"], T["part"], x) * (1.0 - _ease(T["part"] + 0.1, T["part"] + 0.5, x))),
		"beats": [
			[T["take"], func(): _grip_fx(0.8)],
			[T["foot"], func():
				c.sfx("hit_stone", fb.at(kn), 1.0, 0.8)
				c.fx.burst("dust", fb.at(kn), Vector3.UP, 1.0)
				_voice("effort", 3.0, 0.7)],
			[T["h1"] - 0.1, func(): c.sfx("swing_heavy", cut, 2.0)],
			[T["h1"], func(): _hack(cut, 1.0)],
			[T["h2"] - 0.1, func(): c.sfx("swing_heavy", cut, 2.0, 0.95)],
			[T["h2"], func(): _hack(cut, 1.4)],
			[T["arm"] + 0.2, func():
				c.sfx("hit_wood", g.player.global_position, 1.0, 0.7)
				c.sfx("kael_pain", g.player.global_position, 0.0, 0.95)
				_voice("effort", 3.0, 0.6)],
			[T["h3"] - 0.12, func():
				c.sfx("kael_effort", g.player.global_position, 6.0, 0.7)
				c.sfx("swing_heavy", cut, 4.0, 0.85)],
			[T["h3"], func():
				_hack(cut, 2.2)
				c.weigh("finisher")
				c.slow_motion(0.5, 0.3)
				_part()],
			[T["slump"], func():
				c.sfx("slam", o, 3.0, 0.5)
				for i in 6:
					c.fx.burst("dust", o + f * 1.4 + rt * (i - 2.5) * 0.5, Vector3.UP, 2.0)
				g.cam_shake = maxf(g.cam_shake, 0.4)]],
		"eye": func(x: float) -> Vector3:
			var u := _ease(T["part"] + 0.3, T["end"] - 0.6, x)
			var mid := o + f * 1.6
			return mid + rt * s * lerpf(3.6, 5.2, u) + f * lerpf(1.9, 4.6, u) + Vector3.UP * lerpf(1.25, 1.75, u) - (rt * s * 0.5 + f * 0.3) * _ease(T["foot"], T["h3"], x) * (1.0 - u),
		"look": func(x: float) -> Vector3:
			var u := _ease(T["part"] + 0.3, T["end"] - 0.6, x)
			return o + f * lerpf(1.25, 1.0, u) + rt * s * 0.35 + Vector3.UP * lerpf(1.75, 1.7, u),
		"fov": func(x: float) -> float: return 50.0 - 6.0 * _ease(T["foot"], T["h3"], x) + 6.0 * _ease(T["part"], T["slump"], x),
		"done": func(): _over()}

func _hack(p: Vector3, k: float) -> void:
	var c = g.combat
	c.weigh("heavy", Vector3.DOWN)
	c.sfx("hit_wood", p, 5.0, 0.8)
	c.sfx("hit_flesh", p, 3.0, 0.7)
	c.sfx("kael_effort", g.player.global_position, 2.0, 0.9)
	c.fx.burst("wood", p, Vector3.UP + dir * 0.4, 1.4 * k)
	c.fx.burst("sap", p, Vector3.UP + dir * 0.6, 1.5 * k)
	core_hit = 1.0
	rig.kick(-dir, 1.3 * k)
	_voice("pain", 4.0 + k, 0.95 - 0.08 * k)
	fb.turn("head", Vector3(14 * k, 0, 0), 14.0)
	if is_instance_valid(feed_b):
		feed_b.create_tween().tween_method(func(u: float): feed_b.position = Vector3(sin(u * 40.0), 0, cos(u * 33.0)) * 0.05 * (1.0 - u), 0.0, 1.0, 0.4)

## The root parts. What the forest had lent it goes back.
func _part() -> void:
	g.enemy_health = 1.0
	if is_instance_valid(pulse):
		pulse.queue_free()
	for q in [feed_a, feed_b]:
		if not is_instance_valid(q):
			continue
		var m: MeshInstance3D = q
		var tw := m.create_tween()
		if m == feed_a:      # it thrashes, and goes back where it came from
			tw.tween_method(func(u: float): m.position = Vector3(sin(u * 38.0) * 0.14 * (1.0 - u), -2.6 * u * u, cos(u * 31.0) * 0.14 * (1.0 - u)), 0.0, 1.0, 1.1)
		else:
			tw.tween_method(func(u: float): m.position = Vector3(0.0, -0.16 * u, 0.0) + Vector3(sin(u * 30.0), 0, 0) * 0.05 * (1.0 - u), 0.0, 1.0, 0.7)
			tw.tween_property(m, "scale", Vector3(1, 0.985, 1), 0.3)
		tw.tween_callback(m.queue_free)
	g.combat.sfx("root_burst", heart_point(), 6.0, 0.6)
	_voice("death", 8.0)
	core_hit = 1.0
	grove.create_tween().tween_property(core_light, "light_energy", 0.2, 2.2)

## No thorns over its head: what it looks like when it kneels is the point of the scene.
func _grow_crown() -> void: pass

func _dying(x: float, T: Dictionary) -> void:
	g.enemy.velocity = Vector3.ZERO
	var kh: Vector3 = g.player.global_position
	var a := _ease(T["arm"], T["arm"] + 0.3, x) * (1.0 - _ease(T["h3"], T["h3"] + 0.2, x))
	if a > 0.0:      # one hand comes up and finds his shoulder; there is no strength in it
		var side := "hand.L" if (kh - _pos()).dot(dir.cross(Vector3.UP)) < 0.0 else "hand.R"
		pose.grip(side, kh + Vector3.UP * 0.52 - dir * 0.42, a, 8.0)
	elif x > float(T["h3"]):
		pose.let_go("", 2.5)
	if x < float(T["part"]):
		ap.speed_scale = 0.0
	else:      # it goes down over its own hands, and stays
		fb.turn("head", Vector3(-16, 0, 0), 2.2)
		ap.speed_scale = clampf((1.52 - ap.current_animation_position) * 2.2, 0.0, 0.5)

func _over() -> void:
	defeated = true
	state = "yield"
	t = 1.9
	g.quiet_level = true
	var g_ = g
	g.get_tree().create_timer(4.0).timeout.connect(func():
		if is_instance_valid(g_):
			g_.quiet_level = false)
	pieces.come_apart(fb, dir, g)

## Offered, it stays as it is and the light comes back into it, low; severed, what is left of it goes over.
func resolve_pose(offered: bool) -> void:
	grove.after(offered)
	pose.let_go()
	fb.slack(1.0)
	if offered:
		ap.speed_scale = 0.0
		grove.create_tween().tween_property(core_light, "light_energy", 1.4, 4.0)
	else:
		if String(ap.current_animation) != "Death":
			_play("Death", 0.3, true)
			ap.seek(1.5, true)
		ap.play("Death", 0.0, 0.8)
		ap.speed_scale = 1.0
		var me := self
		g.get_tree().create_timer(1.7).timeout.connect(func():
			if is_instance_valid(me.g) and is_instance_valid(me.body_root):
				var o: Vector3 = me.body_root.global_position
				me.g.combat.sfx("slam", o, 4.0, 0.5)
				for i in 7:
					me.g.combat.fx.burst("dust", o + me.dir * (0.6 + 0.4 * i), Vector3(randf_range(-1, 1), 0.5, randf_range(-1, 1)), 2.6)
				me.g.cam_shake = maxf(me.g.cam_shake, 0.4))
	# The clearing, with both of them small in it, and the name of what is done.
	var o := body_root.global_position
	var f := dir
	var side := f.cross(Vector3.UP)
	var g_ = g
	g.combat.giant.g = g
	g.combat.giant.shot(7.0, func(x: float): return o + f * lerpf(8.6, 9.6, x) + side * lerpf(4.4, 3.2, x) + Vector3.UP * lerpf(1.7, 2.7, x),
		func(_x: float): return o + f * 1.0 + Vector3.UP * 2.3, {"fov": 52.0, "in": 1.1, "out": 1.6, "hold": false})
	g.get_tree().create_timer(1.6).timeout.connect(func():
		if is_instance_valid(g_):
			g_.hud.title("THE MONARCH YIELDS" if offered else "THE MONARCH IS UNBOUND", 3.6))
