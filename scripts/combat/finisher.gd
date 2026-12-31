extends RefCounted
## How a great enemy ends. When it is beaten and Kael goes to it [F], the last blow is not one blow: a short staged
## killing of two or three, each with its own view, played with his own sword arm on the body where it stands.
## A boss says what is done to it with rites(): [{"atk", "shot", "clip", "speed", "at" (height of the wound, metres),
## "next" (seconds after the blow lands before the following one starts)}]. The last beat is the one that kills.

var c
var g
var beats: Array = []
var i := -1
var hit := false
var since := 0.0
var side := 1.0
var boss = null
var _best := 0.0
var count := 0
var bare := false            # the last blow adds no star, ring or flash of its own

func setup(combat) -> void:
	c = combat
	g = combat.g

func on() -> bool: return i >= 0

func begin(t) -> bool:
	boss = g.boss_ctl
	if boss == null or not boss.has_method("rites") or not boss.last_words():
		return false
	beats = boss.rites()
	if beats.is_empty():
		return false
	c.giant.g = g
	c.lock_target = t
	side = _open_side()
	count += 1
	var total := 0.0
	for k in beats.size():
		var d: Dictionary = c.ATTACKS[beats[k]["atk"]]
		total += float(d["act"][0]) + (float(beats[k].get("next", 0.4)) if k < beats.size() - 1 else 0.05)
	g.combat.duel.begin_execution(total + 1.5)      # held off: _strike ends it on the frame of the last blow
	g.combat.duel.broken_t = total + 6.0
	boss.t = 0.0
	i = -1
	_quiet()
	_next()
	return true

## Nothing on the screen but the two of them until it is over.
var _hid: Array = []
func _quiet() -> void:
	for n in g.get_children():
		if n is CanvasItem and (n as CanvasItem).visible and not n is TextureRect and not n is SubViewportContainer and n != g.get("subs"):      # what is said stays
			(n as CanvasItem).visible = false
			_hid.append(n)
func _loud() -> void:
	for n in _hid:
		if is_instance_valid(n):
			(n as CanvasItem).visible = true
	_hid.clear()

var _wet: ShaderMaterial
func _bleed(k: float) -> void:
	if String(c._legacy.material()) != "flesh" or not c.fx.Gore.on():
		return
	if k <= 0.3 or _wet == null:
		_wet = ShaderMaterial.new()
		_wet.shader = preload("res://assets/shaders/fx_bloodied.gdshader")
		_wet.set_shader_parameter("scale", 9.0)
		_wet.set_shader_parameter("dull", 0.5)
	_wet.set_shader_parameter("amount", k)
	for m in boss.model.find_children("*", "MeshInstance3D", true, false):
		if (m as MeshInstance3D).material_overlay == null or (m as MeshInstance3D).material_overlay.has_meta("wounds"):
			(m as MeshInstance3D).material_overlay = _wet

## One lamp, off the lens's side, so that the end of a fight is never played in the dark.
var _lamp: OmniLight3D
func _light_it() -> void:
	if not is_instance_valid(_lamp):
		_lamp = OmniLight3D.new()
		_lamp.omni_range = 9.0
		_lamp.light_color = Color("#ffd8b0")
		_lamp.light_energy = 0.0
		g.world_root.add_child(_lamp)
		var tw: Tween = _lamp.create_tween()
		tw.tween_property(_lamp, "light_energy", 1.7, 0.4)
		tw.tween_interval(4.6)
		tw.tween_property(_lamp, "light_energy", 0.0, 1.4)
		tw.tween_callback(_lamp.queue_free)
	var f := _frame()
	_lamp.global_position = (f[0] as Vector3).lerp(f[2], 0.4) + (f[1] as Vector3).cross(Vector3.UP) * side * 3.4 + Vector3.UP * 3.0

func _next() -> void:
	i += 1
	_light_it()
	hit = false
	since = 0.0
	var b: Dictionary = beats[i]
	c._start(String(b["atk"]))
	c._pre_done = true
	c.trail.active = false
	c.atk_hits[c.lock_target] = true
	c._exec_side = side
	c.zip_to(g.enemy, float(b.get("gap", boss.radius() + 0.95)))
	g._face_direction(_to(), 1.0)
	var how := String(b.get("shot", "side"))
	c.giant.shot(float(c.ATTACKS[b["atk"]]["act"][0]) + float(b.get("next", 1.3)) + 0.5, _eye.bind(how), _look.bind(how),
		{"fov": {"side": 42.0, "over": 48.0, "low": 50.0}[how], "in": 0.22 if i > 0 else 0.35, "out": 0.5, "hold": false})
	if b.has("before"):
		boss._play(String(b["before"]), true, float(b.get("before_speed", 1.0)), 0.25)

func _to() -> Vector3:
	var d: Vector3 = (g.enemy.global_position - g.player.global_position) * Vector3(1, 0, 1)
	return d.normalized() if d.length() > 0.05 else c._fwd()

func _wound() -> Vector3:
	return boss._feet() + Vector3.UP * float(beats[i].get("at", 1.5)) - _to() * boss.radius() * 0.7

func tick(delta: float) -> void:
	if i < 0:
		return
	if g.player_dead or g.enemy_dead or g.boss_ctl != boss or not is_instance_valid(g.enemy):
		_end()
		return
	since += delta
	c.trail.active = false                # the blade is watched, not its streak
	boss.t = 0.0                          # it is not getting up
	c.duel.broken_t = maxf(c.duel.broken_t, 2.0)
	c.duel.exec_t = maxf(c.duel.exec_t, 1.0)
	g.player_iframes = maxf(g.player_iframes, 0.6)
	var b: Dictionary = beats[i]
	var act: float = float(c.ATTACKS[b["atk"]]["act"][0]) + 0.03
	if not hit and since > act:
		hit = true
		_strike(b)
		if i < 0:
			return
	if hit and i < beats.size() - 1 and since > act + float(b.get("next", 0.4)):
		_next()

func _strike(b: Dictionary) -> void:
	var p := _wound()
	var d := _to()
	var k := 1.4 + 0.8 * i
	var mat := String(c._legacy.material())
	c.fx.burst(mat, p, -d + Vector3.UP * (0.5 + 0.5 * i), k)
	c.fx.burst(mat, p, d.cross(Vector3.UP) * side + Vector3.UP * 0.8, k)
	_bleed([0.2, 0.34, 0.46][mini(i, 2)])
	c.sfx("hit_" + mat if mat in ["flesh", "metal", "stone", "wood", "spirit"] else "hit_metal", p, 2.0, 0.8 - 0.06 * i)
	c.cam_kick += d * 0.05 + Vector3.DOWN * 0.04
	g.cam_shake = maxf(g.cam_shake, 0.25 + 0.15 * i)
	if boss.rig != null and boss.rig.has_method("kick"):
		boss.rig.kick(d, 2.0 + 0.6 * i, side)
	if i < beats.size() - 1:
		c.hitstop(0.09)
		if b.has("clip"):
			boss._play(String(b["clip"]), true, float(b.get("speed", 1.0)), 0.08)
		return
	c.slow_motion(0.28, 0.7)
	for q in 4:      # it goes on coming
		g.get_tree().create_timer(0.09 * (q + 1), false).timeout.connect(func():
			if is_instance_valid(c.fx):
				c.fx.burst(mat, p + Vector3.UP * 0.05 * q, d.cross(Vector3.UP) * side * 0.5 + Vector3.UP * (1.2 - 0.2 * q), 1.8 - 0.3 * q))
	g.get_tree().create_timer(1.5, false).timeout.connect(_loud)
	boss.last_rite(p, d)
	c.duel.exec_t = -1.0
	_end()
	bare = true
	g.quiet_level = true
	c.duel._finishing_blow()
	bare = false
	g.quiet_level = false

func _end() -> void:
	if not hit:
		_loud()
	i = -1

# --- The views: from the open side, close on the blade; over his shoulder at its face; and low, for the last ------
func _frame() -> Array:
	var k: Vector3 = g.player.global_position + Vector3.DOWN * 0.9
	return [k, _to(), boss._feet() if boss != null and is_instance_valid(g.enemy) else k + _to() * 2.0]

func _spot(how: String, s: float) -> Vector3:
	var f := _frame()
	var d: Vector3 = f[1]
	var r: Vector3 = d.cross(Vector3.UP) * s
	var mid: Vector3 = (f[0] as Vector3).lerp(f[2], 0.55)
	match how:
		"over": return f[0] - d * 1.5 + r * 1.35 + Vector3.UP * 1.95
		"low": return mid + r * 4.4 - d * 0.9 + Vector3.UP * 0.8
	return mid + r * 4.3 - d * 0.6 + Vector3.UP * 1.35

func _eye(x: float, how: String) -> Vector3:
	return _spot(how, side) + (_look(x, how) - _spot(how, side)) * 0.09 * x       # it creeps in

func _look(_x: float, how: String) -> Vector3:
	var f := _frame()
	var mid: Vector3 = (f[0] as Vector3).lerp(f[2], 0.48)
	var top: float = maxf(1.6, c.giant.top_of(g.enemy).y - (f[2] as Vector3).y) if is_instance_valid(g.enemy) and not c.giant.prof.is_empty() else 2.0
	return (f[2] as Vector3) + Vector3.UP * top * 0.72 if how == "over" else mid + Vector3.UP * (top * 0.52)

func _open_side() -> float:
	var sp: PhysicsDirectSpaceState3D = g._get_direct_space_state()
	var best := 1.0
	var most := -1.0
	for s in [1.0, -1.0]:
		var room := 1.0 + (0.25 if s > 0.0 else 0.0)      # its weapon arm is on the other side
		for how in ["side", "low", "over"]:
			var from: Vector3 = g.player.global_position + Vector3.UP * 0.5
			var to := _spot(how, s)
			var h := sp.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1 | 2 | 8, [g.player.get_rid(), g.enemy.get_rid()])) if sp != null else {}
			if not h.is_empty():
				room = minf(room, (0.25 if s > 0.0 else 0.0) + from.distance_to(h["position"]) / from.distance_to(to))
		if room > most:
			most = room
			best = s
	return best
