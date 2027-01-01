extends Node3D
## The water of the Drowned Kingdom, as a thing the game knows about: bodies with a level that can be raised, lowered and saved, and the
## way Kael moves in them (sanctuary_game.gd asks `move` before it moves him itself). He swims to get somewhere, never to fight.
##   put(id, rect, level, bed)      a body of water; inside its rect it stands instead of the sea
##   to(id, level, secs, done)      raise or lower it
##   surface(p)                     where the water stands over or under p (world), -INF where there is none
##   pushes                         currents: {"box": AABB (world), "v": Vector3, "on": Callable or null}

const SEA := "sea"
const FLOAT := 0.52          # his middle rides this far under the surface
const BREATH := 48.0
var r
var g
var a
var bodies := {}
var pushes: Array = []
var open_: Array = []            # Rect2, local: where the sea lets him swim
var swim := false
var under := false               # his head is below
var breath := BREATH
var wade := 0.0                  # 0 dry .. 1 to the chest
var stroke := 0.0                # the swimmer's clock, for kael_model.gd
var pitch := 0.0
var pace := 0.0
var _choke := 0.0
var _turned := 0.0
var _cl: CanvasLayer
var _veil: ColorRect
var _bar: Control
var _k := 0.0
var _low: AudioEffectLowPassFilter
var _rings := 0.0

func setup(region, game, art) -> void:
	r = region
	g = game
	a = art
	_cl = CanvasLayer.new()
	_cl.layer = -1
	add_child(_cl)
	_veil = ColorRect.new()
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/underwater.gdshader")
	_veil.material = m
	_veil.visible = false
	_cl.add_child(_veil)
	_bar = Control.new()
	_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.draw.connect(func():
		var sz := _bar.size
		var w := sz.x * 0.10
		var at := Vector2(sz.x * 0.5 - w * 0.5, sz.y * 0.86)
		var q := clampf(breath / BREATH, 0.0, 1.0)
		_bar.draw_rect(Rect2(at, Vector2(w, 3)), Color(0.02, 0.08, 0.10, 0.6))
		_bar.draw_rect(Rect2(at + Vector2(w * (1.0 - q) * 0.5, 0), Vector2(w * q, 3)), Color(0.75, 0.95, 0.92, 0.9) if q > 0.25 else Color(1.0, 0.62, 0.5, 0.95)))
	_cl.add_child(_bar)

func _exit_tree() -> void:
	_deaf(false)

func put(id: String, rect: Rect2, level: float, bed := -20.0, sheets: Array = [], params := {}) -> void:
	var b := {"rect": rect, "y": level, "to": level, "v": 0.0, "bed": bed, "sheets": [], "done": Callable()}
	if id != SEA:      # shut in between walls there is no wind on it, and a fight has to be read over it
		params = {"calm": 0.38}.merged(params, true)
	for q in (sheets if not sheets.is_empty() else [rect]):
		var s: MeshInstance3D = a.sheet(self, r.at(q.get_center().x, level, q.get_center().y), q.size, "tide", params)
		if id == SEA and r.terrain != null:      # it knows how deep it is: shallows, and foam where it meets the land
			var sm := s.material_override as ShaderMaterial
			sm.set_shader_parameter("bed_tex", r.terrain.depth_tex())
			sm.set_shader_parameter("bed_at", Vector4(r.terrain.X0, r.Z0, 1.0 / r.terrain.NX, 1.0 / r.terrain.NZ))
			sm.set_shader_parameter("knows", 1.0)
		b["sheets"].append(s)
	bodies[id] = b

func to(id: String, level: float, secs := 6.0, done := Callable()) -> void:
	var b: Dictionary = bodies[id]
	b["to"] = level
	b["v"] = absf(level - float(b["y"])) / maxf(secs, 0.05)
	b["done"] = done

func level(id: String) -> float: return float(bodies[id]["y"])
func moving(id: String) -> bool: return absf(float(bodies[id]["y"]) - float(bodies[id]["to"])) > 0.01

func surface(p: Vector3) -> float:
	var q := Vector2(p.x, p.z - r.Z0)
	for id in bodies:
		var b: Dictionary = bodies[id]
		if id != SEA and (b["rect"] as Rect2).has_point(q) and p.y > float(b["bed"]) - 2.0:
			return float(b["y"]) if float(b["y"]) > float(b["bed"]) + 0.02 else -INF
	return float(bodies[SEA]["y"]) if bodies.has(SEA) and (bodies[SEA]["rect"] as Rect2).has_point(q) else -INF

## 0 above the surface, 1 when the lens is under it.
func sunk() -> float: return _k

func _process(delta: float) -> void:
	for id in bodies:
		var b: Dictionary = bodies[id]
		if float(b["y"]) != float(b["to"]):
			b["y"] = move_toward(float(b["y"]), float(b["to"]), float(b["v"]) * delta)
			for s in b["sheets"]:
				(s as Node3D).position.y = float(b["y"])
			if float(b["y"]) == float(b["to"]):
				var d: Callable = b["done"]
				b["done"] = Callable()
				if d.is_valid():
					d.call()
	var c: Camera3D = g.camera
	if c == null:
		return
	var s := surface(c.global_position)
	var dip := s - c.global_position.y
	_k = move_toward(_k, 1.0 if dip > 0.02 else 0.0, delta * 7.0)
	_veil.visible = _k > 0.01
	if _veil.visible:
		var m := _veil.material as ShaderMaterial
		m.set_shader_parameter("amount", _k)
		m.set_shader_parameter("depth", maxf(dip, 0.0))
	_deaf(_k > 0.5)
	_bar.visible = breath < BREATH - 0.5 and not (g.cinematic != null and g.cinematic.active)
	if _bar.visible:
		_bar.queue_redraw()

## The world goes dull when his ears are under.
var _deaf_on := false
func _deaf(on: bool) -> void:
	if on == _deaf_on:
		return
	_deaf_on = on
	if on:
		_low = AudioEffectLowPassFilter.new()
		_low.cutoff_hz = 620.0
		AudioServer.add_bus_effect(0, _low)
	else:
		for i in range(AudioServer.get_bus_effect_count(0) - 1, -1, -1):
			if AudioServer.get_bus_effect(0, i) == _low:
				AudioServer.remove_bus_effect(0, i)

# ------------------------------------------------------------------ Kael in it
func leave() -> void:
	if swim:
		g.combat_locked = false
	swim = false
	under = false
	pitch = 0.0
	breath = BREATH

func _splash(k: float) -> void:
	var p: Vector3 = g.player.global_position
	p.y = surface(p)
	g.combat.fx.burst("frost", p, Vector3.UP, k)
	g.combat.fx.ring(p + Vector3.UP * 0.03, 1.6 + k, Color(0.7, 0.9, 0.9, 0.7), 0.9)
	g.combat.sfx("spirit", p, -8.0 + k * 3.0, 0.5)

## True when he swam this frame and nothing else should move him.
func move(delta: float) -> bool:
	var pl: CharacterBody3D = g.player
	var p := pl.global_position
	var s := surface(p)
	var deep := s - (p.y - 0.9)
	if s == -INF:      # it has been let out from under him
		if swim:
			leave()
		wade = 0.0
		breath = minf(BREATH, breath + delta * 30.0)
		return false
	if not swim:
		wade = clampf(deep / 1.3, 0.0, 1.0)
		breath = minf(BREATH, breath + delta * 30.0)
		if wade > 0.1 and Vector2(pl.velocity.x, pl.velocity.z).length() > 1.0:
			_rings -= delta
			if _rings <= 0.0:
				_rings = 0.34
				g.combat.fx.ring(Vector3(p.x, s + 0.03, p.z), 0.7 + wade, Color(0.75, 0.9, 0.9, 0.35), 0.8)
		if deep < 1.5:
			return false
		swim = true
		g.combat_locked = true
		wade = 1.0
		_splash(clampf(-g.vertical_velocity * 0.15, 0.3, 2.0))
		pl.velocity.y = maxf(g.vertical_velocity, -9.0)
	var iv := Vector2(float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A)), float(Input.is_key_pressed(KEY_W)) - float(Input.is_key_pressed(KEY_S)))
	iv = iv.limit_length(1.0)
	# Where he means to go is where the player turned the view, not where the lens had to stand to see him past a wall.
	var b := Basis.from_euler(Vector3(asin(clampf(-g.camera.global_transform.basis.z.y, -1.0, 1.0)), g.camera_yaw, 0.0))
	var fwd := -b.z
	var near := s - p.y < FLOAT + 0.25
	var down := Input.is_key_pressed(KEY_C) or Input.is_key_pressed(KEY_CTRL)
	var up := Input.is_key_pressed(KEY_SPACE)
	if near and not down:      # on the top he stays on the top, wherever he looks
		fwd = Vector3(fwd.x, 0, fwd.z).normalized()
	else:
		fwd = Vector3(fwd.x, fwd.y + 0.22, fwd.z).normalized()      # the lens hangs above him: level should be level
	var right := Vector3(b.x.x, 0, b.x.z).normalized()
	var want := (fwd * iv.y + right * iv.x) * (5.4 if Input.is_key_pressed(KEY_SHIFT) else 3.9)
	if up:
		want.y = 3.2
	elif down:
		want.y = -3.2
	elif iv == Vector2.ZERO and not near:
		want.y = 0.25
	pl.velocity = pl.velocity.lerp(want, 1.0 - exp(-delta * (3.6 if want.length() > 0.3 else 2.2)))
	if near and not down and pl.velocity.y > -1.5:
		pl.velocity.y = clampf((s - FLOAT + 0.04 * sin(stroke * 1.3) - p.y) * 5.0, -2.0, 3.0)
	var own := pl.velocity
	pl.velocity += _push(p) + _back(p, delta)
	pl.floor_snap_length = 0.0
	pl.move_and_slide()
	var hit := pl.is_on_wall()
	pl.velocity = own
	if pl.global_position.y > s - FLOAT + 0.12:
		pl.global_position.y = lerpf(pl.global_position.y, s - FLOAT + 0.12, 1.0 - exp(-delta * 10.0))
	var flat := Vector3(own.x, 0, own.z)
	pace = lerpf(pace, own.length(), 1.0 - exp(-delta * 6.0))
	stroke += delta * lerpf(1.5, 4.2, clampf(pace / 4.5, 0.0, 1.0))
	var tilt := 0.0 if pace < 0.4 else atan2(own.y, maxf(flat.length(), 0.3))
	if pl.is_on_floor():      # along the bed, not into it
		tilt = maxf(tilt, 0.0)
	pitch = lerpf(pitch, clampf(tilt, -0.95, 1.05), 1.0 - exp(-delta * 5.0))
	if flat.length() > 0.5:
		g._face_direction(flat.normalized(), delta)
	g.vertical_velocity = 0.0
	g.airborne_t = 0.0
	g.jump_buffer_t = 0.0
	g.player.global_position.y = maxf(g.player.global_position.y, -30.0)
	g._animate_kael(delta, pace / 5.0)
	# air
	var was := under
	under = pl.global_position.y + 0.55 < s
	if under != was:
		_splash(0.4)
	if under:
		breath -= delta
		if breath <= 0.0:
			_choke -= delta
			if _choke <= 0.0:
				_choke = 1.1
				g.hazard_damage(9.0, "YOU NEED AIR")
	else:
		breath = minf(BREATH, breath + delta * 30.0)
	# out: on his feet, or over an edge
	deep = s - (pl.global_position.y - 0.9)
	if pl.is_on_floor() and deep < 1.34 and not down:
		leave()
		return true
	if near and iv != Vector2.ZERO and (hit or up):
		_climb(pl.global_position, (fwd * iv.y + right * iv.x), s)
	return true

func _climb(p: Vector3, dir: Vector3, s: float) -> void:
	dir = Vector3(dir.x, 0, dir.z).normalized()
	var sp := g.player.get_world_3d().direct_space_state as PhysicsDirectSpaceState3D
	for reach in [0.75, 1.05]:
		var from: Vector3 = Vector3(p.x, s + 2.1, p.z) + dir * float(reach)
		var h := sp.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 2.6, 1, [g.player.get_rid()]))
		if h.is_empty() or (h["normal"] as Vector3).y < 0.72:
			continue
		var y := (h["position"] as Vector3).y
		if y < s - 0.7 or y > s + 1.95:
			continue
		var top: Vector3 = h["position"]
		if not sp.intersect_ray(PhysicsRayQueryParameters3D.create(top + Vector3.UP * 0.1, top + Vector3.UP * 1.85, 1, [g.player.get_rid()])).is_empty():
			continue
		_splash(0.5)
		leave()
		g.play_motion([Vector3(p.x, y + 0.98, p.z), top + dir * 0.15 + Vector3.UP * 0.98], 0.8, Callable(), [], dir)
		return

func _push(p: Vector3) -> Vector3:
	var v := Vector3.ZERO
	for e in pushes:
		if (e["box"] as AABB).has_point(p) and (not e.has("on") or (e["on"] as Callable).call()):
			v += e["v"]
	return v

## Out past the places there is only sea, and it turns him round.
func _back(p: Vector3, delta: float) -> Vector3:
	var q := Vector2(p.x, p.z - r.Z0)
	_turned = maxf(0.0, _turned - delta)
	for id in bodies:
		if id != SEA and (bodies[id]["rect"] as Rect2).has_point(q):
			return Vector3.ZERO
	var best := INF
	var to_ := Vector2.ZERO
	for e in open_:
		var c := q.clamp((e as Rect2).position, (e as Rect2).end)
		if c.distance_to(q) < best:
			best = c.distance_to(q)
			to_ = c - q
	if best < 0.01 or best == INF:
		return Vector3.ZERO
	if _turned <= 0.0:
		_turned = 9.0
		g.show_toast("The current turns you round. There is nothing out there but the sea.")
	var d := to_.normalized() * minf(1.5 + best * 1.6, 9.0)
	return Vector3(d.x, 0, d.y)
