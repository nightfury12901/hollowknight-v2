extends Node3D
## A place that remembers. It holds what was here ("then") and may hold what is here ("now"). Echo (powers.gd, Q + Z) calls the past
## back. Any region can use it: docs/MEMORY_MECHANIC.md.
##   mode "keep"   called once, it stays, and is saved (flag "echo.<id>")
##   mode "hold"   it stays for `secs` and goes thin before it goes; he is never dropped without warning
##   mode "look"   it stays for as long as he goes on looking at it
##   mode "away"   nothing to call: it changes the moment he has seen it and looks somewhere else

const HOLD := 14.0
static var _shape: ShaderMaterial
var g
var id := ""
var mode := "keep"
var secs := HOLD
var reach := 9.0
var then: Node3D
var now: Node3D
var on_change := Callable()       # (there: bool)
var there := false
var need := Callable()
var _t := 0.0
var _k := 0.0
var _seen := false
var _out := 0.0
var _over: ShaderMaterial
var _lines: Array[GeometryInstance3D] = []
var _mats := {}
var _solid: Array[CollisionShape3D] = []
var _motes: GPUParticles3D

## o: mode, secs, reach, on_change, need (Callable -> bool), now (Node3D)
static func put(parent: Node3D, r, id_: String, pos: Vector3, o := {}) -> Node3D:
	var n = load("res://scripts/world/far/memory.gd").new()
	n.name = "Memory_" + id_
	n.position = pos
	parent.add_child(n)
	n.g = r.game
	n.id = id_
	n.then = Node3D.new()
	n.then.name = "Then"
	n.add_child(n.then)
	n.then.position = -pos      # what stands in it is placed in the parent's own measure
	for key in ["mode", "secs", "reach", "on_change", "need", "now"]:
		if o.has(key):
			n.set(key, o[key])
	return n

## Call when everything has been put under `then`.
func ready_() -> void:
	if _shape == null:
		_shape = ShaderMaterial.new()
		_shape.shader = load("res://assets/shaders/recall_shape.gdshader")
	_over = ShaderMaterial.new()
	_over.shader = load("res://assets/shaders/recalled.gdshader")
	_over.set_shader_parameter("k", 0.0)
	for n in then.find_children("*", "GeometryInstance3D", true, false):
		if not n is GPUParticles3D:
			_lines.append(n)
			_mats[n] = [(n as GeometryInstance3D).material_override, (n as GeometryInstance3D).cast_shadow]
	for n in then.find_children("*", "CollisionShape3D", true, false):
		_solid.append(n)
	_motes = GPUParticles3D.new()
	_motes.amount = 26
	_motes.lifetime = 3.4
	_motes.preprocess = 3.0
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(1.6, 0.4, 1.6)
	pm.direction = Vector3.UP
	pm.spread = 20.0
	pm.initial_velocity_min = 0.3
	pm.initial_velocity_max = 0.9
	pm.gravity = Vector3.ZERO
	pm.scale_min = 0.4
	pm.scale_max = 1.3
	_motes.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.05, 0.05)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_texture = preload("res://scripts/combat/ashen_tyrant.gd")._puff()
	m.albedo_color = Color(0.35, 0.75, 1.0, 0.9)
	q.material = m
	_motes.draw_pass_1 = q
	_motes.visibility_range_end = 55.0
	add_child(_motes)
	set_meta("reach", reach)
	set_meta("recall", recall)
	if mode != "away":
		add_to_group("echo_things")
	_be(mode == "keep" and GameState.has_flag("echo." + id), false)

func can() -> bool: return not there and (not need.is_valid() or bool(need.call()))

func recall() -> bool:
	if not can():
		return false
	_t = secs
	_seen = false
	_out = 0.0
	if mode == "keep" or mode == "away":
		GameState.set_flag("echo." + id)
		Quests.evaluate()
	_be(true)
	return true

## Puts it back to how it is now.
func lose() -> void:
	if there:
		_be(false)

func _be(on: bool, told := true) -> void:
	there = on
	for n in _lines:
		n.material_override = _mats[n][0] if on else _shape
		n.material_overlay = _over if on else null
		n.cast_shadow = _mats[n][1] if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.visible = on or mode != "away"
	for s in _solid:
		s.set_deferred("disabled", not on)
	if now != null:
		now.visible = not on
		for s in now.find_children("*", "CollisionShape3D", true, false):
			(s as CollisionShape3D).set_deferred("disabled", on)
	_motes.emitting = not on and mode != "away"
	_k = 1.6 if on and told else 0.0
	_over.set_shader_parameter("k", _k)
	if on and not told or on and mode in ["keep", "away"]:
		if not told:
			_clear_over()
	if on_change.is_valid():
		on_change.call(on)
	set_process(true)

func _clear_over() -> void:
	for n in _lines:
		if is_instance_valid(n):
			n.material_overlay = null

func looked_at(margin := 0.0) -> bool:
	var c: Camera3D = get_viewport().get_camera_3d()
	if c == null:
		return true
	for q in [Vector3.ZERO, Vector3(0, 1.8, 0)]:
		var p: Vector3 = global_position + q
		var l := c.global_transform.affine_inverse() * p
		if l.z < 0.0 and absf(rad_to_deg(atan2(l.x, -l.z))) < c.fov * 0.5 * maxf(1.0, float(get_viewport().get_visible_rect().size.aspect())) * 0.85 + margin:
			return true
	return false

func _process(delta: float) -> void:
	if g == null or not is_instance_valid(g.player):
		return
	var d: float = g.player.global_position.distance_to(global_position)
	if mode == "away" and not there:
		if d < reach and not g.motion_lock and (not need.is_valid() or bool(need.call())):
			if looked_at():
				_seen = true
				_out = 0.0
			elif _seen:
				_out += delta
				if _out > 0.45:
					recall()
		return
	if not there:
		return
	var rest := 0.0
	if mode == "hold":
		_t -= delta
		rest = 0.16
		if _t < 3.6:
			rest = 0.4 + 0.7 * absf(sin(_t * (5.0 + (3.6 - _t) * 2.2)))
		if _t <= 0.0:
			if _under_him():
				_t = 0.35      # never out from under his feet without a moment to jump
				if _k < 1.4:
					_k = 1.9
				_grace += 0.35
			if _t <= 0.0 or _grace > 1.4:
				_grace = 0.0
				_be(false)
				return
	elif mode == "look":
		rest = 0.16
		if looked_at(6.0) or _under_him():
			_out = 0.0
		else:
			_out += delta
			if _out > 1.1:
				_be(false)
				return
	_k = move_toward(_k, rest, delta * 1.5)
	_over.set_shader_parameter("k", _k)
	if mode in ["keep", "away"] and _k <= 0.0:
		_clear_over()
		set_process(false)

var _grace := 0.0
func _under_him() -> bool:
	for i in g.player.get_slide_collision_count():
		var c: Object = g.player.get_slide_collision(i).get_collider()
		if c is Node and then.is_ancestor_of(c):
			return true
	return false
