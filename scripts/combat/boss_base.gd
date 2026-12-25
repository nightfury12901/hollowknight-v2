extends RefCounted
## The shared boss. A new boss is a small script that extends this one and fills in data:
##   MODEL, CLIP events (seconds of each impact frame), and an ATTACKS table. This file does the rest:
##   walking and turning, choosing an attack that fits the distance, telegraph stars, hit windows opened
##   and closed by the animation's own events, one hit per swing, stance breaks, phases, watchdog, death.
## It sits in the game's single-enemy slot (g.enemy is the hit target, g.boss_ctl this controller), so
## health bar, lock-on, damage rules, saving and leaving the fight all come from the game.
## See docs/combat/ADDING_CONTENT.md. The worked example is gate_breaker.gd.
##
## An attack:
##  {"id", "clip", "min", "max" (metres to Kael), "weight", "phase" (from which), "cool",
##   "strikes": [{"on", "off" (event names), "zone": [forward min, forward max, half width] or "ring": r,
##                "dmg", "heavy", "red" (cannot be blocked or parried)}],
##   "turn": radians/s while winding up, "step": metres it steps in with each strike, "speed": clip speed}

const EnemyMaterials := preload("res://scripts/combat/enemy_materials.gd")
const Events := preload("res://scripts/world/vareth/monarch_anim_events.gd")
const HALF := 1.15
const ModelSwap := preload("res://scripts/combat/model_swap.gd")

var g
var body_root: Node3D
var model: Node3D
var ap: AnimationPlayer
var events_node: Node
var state := "intro"      # intro, chase, attack, recover, stagger, roar, or a state of the boss's own
var t := 0.0
var phase := 1
var cooldown := 1.2
var face := Vector3.BACK
var a: Dictionary = {}    # the attack being thrown
var open := -1            # index of the strike whose window is open
var struck := {}          # strike index -> true once it has met Kael (or his guard)
var fired := {}           # events seen in this clip
var speed_mul := 1.0
var last := ""
var cds := {}
var slow_t := 0.0
var hurt_cd := 0.0
var dead := false
var stagger_len := 2.0
var event_log: Array = []
var hit_scale := 1.0

# --- What a boss provides ------------------------------------------------------------------------
func model_path() -> String: return ""
func model_scale() -> float: return 1.0
func events() -> Dictionary: return {}
func attacks() -> Array: return []
func phase_at() -> Array: return [0.5]          # health fractions where the next phase begins
func radius() -> float: return 1.0
func walk_speed() -> float: return 2.2
func on_phase(_n: int) -> void: pass
func on_event(_ev: String) -> void: pass        # events that are not a strike window
func tick_state(_delta: float) -> bool: return false   # the boss's own states; true when handled
func intro_clip() -> String: return "Roar"

# --- Life ----------------------------------------------------------------------------------------
func setup(game, visual: Node3D) -> bool:
	g = game
	body_root = visual
	hit_scale = clampf(float(g.player_max_health) / 100.0, 1.0, 1.8)
	var id := model_path().get_file().get_basename()
	var path := ModelSwap.path_for(id, model_path())
	if not ResourceLoader.exists(path):
		push_warning("boss model missing: " + model_path())
		return false
	model = (load(path) as PackedScene).instantiate() as Node3D
	model.position.y = -HALF
	model.scale = Vector3.ONE * model_scale()
	body_root.add_child(model)
	EnemyMaterials.apply(model)
	ModelSwap.fit(id, model)
	var found := model.find_children("*", "AnimationPlayer", true, false)
	if found.size() > 0:
		ap = found[0]
		for c in ap.get_animation_list():
			ap.get_animation(c).loop_mode = Animation.LOOP_LINEAR if String(c) in ["Idle", "Walk", "Run", "Charge", "Stagger"] else Animation.LOOP_NONE
	_install_events()
	for c in g.enemy.get_children():
		if c is CollisionShape3D and (c as CollisionShape3D).shape is CapsuleShape3D:
			var s := (c as CollisionShape3D).shape.duplicate() as CapsuleShape3D
			s.radius = radius()
			s.height = maxf(s.height, s.radius * 2.0 + 0.1)
			(c as CollisionShape3D).shape = s
			(c as CollisionShape3D).position.y = s.height * 0.5 - HALF
	face = _to_kael().normalized() if g.player != null else Vector3.BACK
	_play(intro_clip(), true)
	return true

func _install_events() -> void:
	if ap == null:
		return
	events_node = Events.new()
	events_node.name = "AnimEvents"
	model.add_child(events_node)
	events_node.fired.connect(_on_event)
	var path := ap.get_node(ap.root_node).get_path_to(events_node)
	for clip in events():
		if not ap.has_animation(clip):
			push_warning("boss clip missing: " + String(clip))
			continue
		var an := ap.get_animation(clip)
		if an.find_track(path, Animation.TYPE_METHOD) != -1:
			continue
		var ti := an.add_track(Animation.TYPE_METHOD)
		an.track_set_path(ti, path)
		for ev in events()[clip]:
			an.track_insert_key(ti, float(ev[0]), {"method": &"fire", "args": [String(ev[1])]})

func free_fx() -> void:
	pass

func _pos() -> Vector3: return g.enemy.global_position
func _feet() -> Vector3: return g.enemy.global_position + Vector3.DOWN * HALF
func _to_kael() -> Vector3:
	var v: Vector3 = g.player.global_position - g.enemy.global_position
	return Vector3(v.x, 0.0, v.z)
func _hp() -> float: return clampf(float(g.enemy_health) / maxf(1.0, float(g.enemy_max_health)), 0.0, 1.0)
func has_clip(c: String) -> bool: return ap != null and ap.has_animation(c)
func _clip_len(c: String) -> float: return ap.get_animation(c).length if has_clip(c) else 1.0
func _event_time(clip: String, ev: String) -> float:
	for e in events().get(clip, []):
		if String(e[1]) == ev:
			return float(e[0])
	return -1.0
func _play(c: String, restart: bool = false, speed: float = 1.0, blend: float = 0.15) -> void:
	if not has_clip(c) or (not restart and ap.current_animation == c):
		return
	if restart:
		ap.stop(true)
	ap.play(c, blend, speed)
func _say(line: String) -> void: g.show_toast(line, Color("#ffd27a"), 4.0)

# --- Taking blows --------------------------------------------------------------------------------
func staggered() -> bool: return state == "stagger"
func on_strike(info: Dictionary) -> void:
	if state == "chase":
		cooldown -= 0.22      # it does not stand there and take it
	if state in ["chase", "recover"] and String(info.get("str", "")) == "heavy" and hurt_cd <= 0.0:
		hurt_cd = 1.4
		_play("Hurt", true)
func on_afflict(what: String, secs: float) -> void:
	if what == "umbral":
		slow_t = maxf(slow_t, secs * 0.6)
func damage_scale() -> float: return 1.35 if state == "stagger" else 0.35 if state in ["intro", "roar"] else 1.0

func break_stance(secs: float) -> bool:
	if dead or state in ["intro", "roar"]:
		return false
	_stop_attack()
	state = "stagger"
	t = 0.0
	stagger_len = secs
	_play("Stagger", true, 1.0, 0.1)
	return true

## The game is about to free the hit target: the body stays behind and falls.
func leave_body() -> void:
	dead = true
	_stop_attack()
	var at := body_root.global_transform
	body_root.get_parent().remove_child(body_root)
	g.world_root.add_child(body_root)
	body_root.global_transform = at
	_play("Death", true, 1.0, 0.12)
	var tw: Tween = body_root.create_tween()
	tw.tween_interval(7.0)
	tw.tween_property(body_root, "position:y", body_root.position.y - 2.5, 3.0)
	tw.tween_callback(body_root.queue_free)
	g.combat.last_blow(at.origin)

# --- Attacks -------------------------------------------------------------------------------------
func _on_event(ev: String) -> void:
	if fired.has(ev) and state == "attack":
		return
	fired[ev] = true
	event_log.append([ev, "clip", state, snappedf(t, 0.001)])
	if state == "attack":
		var sl: Array = a.get("strikes", [])
		for i in range(sl.size()):
			if String(sl[i]["on"]) == ev:
				open = i
				on_event(ev)
				return
			if String(sl[i].get("off", "")) == ev and open == i:
				_check(i)
				open = -1
				return
	on_event(ev)

func start(at: Dictionary) -> void:
	a = at
	last = String(at["id"])
	cds[last] = float(at.get("cd", 0.0))
	state = "attack"
	t = 0.0
	open = -1
	struck = {}
	fired = {}
	_play(String(at["clip"]), true, float(at.get("speed", 1.0)) * speed_mul, 0.12)
	var red := false
	for s in at.get("strikes", []):
		red = red or bool(s.get("red", false))
	red = red or bool(at.get("red", false))
	g.combat.fx.star(_feet() + Vector3.UP * 3.0 * model_scale() + face * 0.7, Color(1.0, 0.25, 0.12) if red else Color(1.0, 0.82, 0.35), 2.2 if red else 1.5, 0.45, g.enemy)
	g.combat.sfx("parry" if not red else "slam", _pos(), -12.0, 1.5 if not red else 1.9)

func _stop_attack() -> void:
	a = {}
	open = -1

func _choose() -> Dictionary:
	var d := _to_kael().length()
	var fit: Array = []
	var sum := 0.0
	for x in attacks():
		if d < float(x["min"]) or d > float(x["max"]) or phase < int(x.get("phase", 1)) or float(cds.get(x["id"], 0.0)) > 0.0:
			continue
		var w := float(x.get("weight", 1.0)) * (0.3 if String(x["id"]) == last else 1.0)
		fit.append([x, w])
		sum += w
	var r := randf() * sum
	for f in fit:
		r -= f[1]
		if r <= 0.0:
			return f[0]
	return {}

## True when Kael stands inside a strike's zone, with nothing solid between.
func in_zone(s: Dictionary) -> bool:
	var rel := _to_kael()
	if absf(g.player.global_position.y - 0.9 - _feet().y) > 2.4:
		return false
	var ok := false
	if s.has("ring"):
		ok = rel.length() <= float(s["ring"]) + 0.35
		if s.has("jump") and g.player.global_position.y - 0.9 - _feet().y > 0.55:
			return false      # it runs along the ground
	else:
		var z: Array = s["zone"]
		var f := rel.dot(face)
		var r := absf(rel.dot(face.cross(Vector3.UP)))
		ok = f >= float(z[0]) - 0.3 and f <= float(z[1]) + 0.35 and r <= float(z[2]) + 0.35
	return ok and g.combat._los(_pos() + Vector3.UP * 0.4, g.player.global_position + Vector3.UP * 0.3, [g.player.get_rid(), g.enemy.get_rid()]).is_empty()

func _check(i: int) -> void:
	if struck.has(i) or g.player_dead:
		return
	var id := String(a["id"])
	var s: Dictionary = (a["strikes"] as Array)[i]
	if not in_zone(s):
		return
	var dir := _to_kael().normalized()
	var res: String = g.boss_blow(float(s["dmg"]) * hit_scale, dir, {"heavy": bool(s.get("heavy", false)), "unblockable": bool(s.get("red", false)), "more": i < (a["strikes"] as Array).size() - 1 and not bool(s.get("heavy", false))})
	event_log.append([id + ":" + res, "strike", state, snappedf(t, 0.001)])
	if res != "none":
		struck[i] = true
	if res == "hit" and bool(s.get("heavy", false)):
		g.push_vel += dir * 6.0
	if res == "parried" and bool(s.get("heavy", false)) and state == "attack":
		# Its own weight, turned aside: a stumble worth stepping into.
		_stop_attack()
		state = "recover"
		t = -0.9
		_play("Hurt", true, 0.6)

func _move(v: Vector3, delta: float) -> void:
	var e: CharacterBody3D = g.enemy
	e.velocity = Vector3(v.x, (e.velocity.y - 24.0 * delta) if not e.is_on_floor() else -1.0, v.z)
	e.move_and_slide()

func _turn(rate: float, delta: float) -> void:
	var want := _to_kael()
	if want.length() < 0.1:
		return
	var cur := atan2(-face.x, -face.z)
	var to := atan2(-want.x, -want.z)
	cur += clampf(wrapf(to - cur, -PI, PI), -rate * delta, rate * delta)
	face = Vector3(-sin(cur), 0.0, -cos(cur))

func update(delta: float) -> void:
	if dead:
		return
	slow_t = maxf(0.0, slow_t - delta)
	hurt_cd = maxf(0.0, hurt_cd - delta)
	if slow_t > 0.0:
		delta *= 0.72
	if ap != null:
		ap.speed_scale = 0.72 if slow_t > 0.0 else 1.0
	t += delta
	for k in cds:
		cds[k] = float(cds[k]) - delta
	var th := phase_at()
	if phase <= th.size() and _hp() <= float(th[phase - 1]) and state not in ["stagger", "intro"]:
		phase += 1
		_stop_attack()
		state = "roar"
		t = 0.0
		_play("Roar", true)
		g.combat.fx.ring(_feet(), 6.0, Color(1.0, 0.45, 0.2, 0.8), 0.6)
		g.cam_shake = maxf(g.cam_shake, 0.8)
		on_phase(phase)
	if not tick_state(delta):
		_tick(delta)
	body_root.rotation = Vector3(0.0, atan2(-face.x, -face.z), 0.0)

func _tick(delta: float) -> void:
	match state:
		"intro", "roar":
			_turn(2.0, delta)
			_move(Vector3.ZERO, delta)
			if t > _clip_len("Roar") - 0.15:
				_to_chase(0.5)
		"chase":
			_turn(3.2, delta)
			cooldown -= delta
			var d := _to_kael().length()
			var near := radius() + 1.5
			if d > near:
				_play("Walk")
				_move(face * walk_speed() * (1.25 if phase > 1 else 1.0), delta)
			else:
				_play("Idle")
				_move(Vector3.ZERO, delta)
			if cooldown <= 0.0 and not g.player_dead and face.dot(_to_kael().normalized()) > 0.8:
				var x := _choose()
				if not x.is_empty():
					start(x)
		"attack":
			var sl: Array = a.get("strikes", [])
			if open < 0:
				if struck.size() < maxi(1, sl.size()) and t * speed_mul < _clip_len(String(a["clip"])) * 0.7:
					_turn(float(a.get("turn", 1.6)), delta)
				_move(face * float(a.get("step", 0.0)) * (1.0 if t < _clip_len(String(a["clip"])) * 0.65 and _to_kael().length() > radius() + 1.2 else 0.0), delta)
			else:
				_check(open)
				if state == "attack":
					_move(Vector3.ZERO, delta)
			if state == "attack" and t > _clip_len(String(a["clip"])) / (speed_mul * float(a.get("speed", 1.0))) + 0.05:
				# Watchdog: an event that never came is logged, never waited for.
				for s in sl:
					if not fired.has(String(s["on"])):
						event_log.append([String(s["on"]), "MISSED", state, t])
				var c := float(a.get("cool", 1.2))
				_stop_attack()
				_to_chase(c * (0.7 if phase > 1 else 1.0))
		"recover":
			_move(Vector3.ZERO, delta)
			if t > 0.25:
				_to_chase(0.6)
		"stagger":
			_move(Vector3.ZERO, delta)
			if t > stagger_len and g.combat.duel.exec_t < 0.0:
				_to_chase(0.5)
		_:
			_to_chase(0.5)

func _to_chase(cool: float) -> void:
	state = "chase"
	t = 0.0
	cooldown = cool
