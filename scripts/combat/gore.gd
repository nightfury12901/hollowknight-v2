extends Node3D
## Blood. Drops that fly from a cut and land where they would: on the floor, on a wall behind it, on Varynth and on Kael.
## Only things that bleed do (material "flesh"); stone breaks, wood splinters, the Warden loses light. The player can turn
## it off (Settings: Blood), and then a cut throws dust.

const UserSettings := preload("res://scripts/ui/user_settings.gd")
const MOST := 40               # marks at once; the oldest goes first
const LASTS := 28.0
var marks: Array = []          # {"n", "m", "t", "grow", "to"}
var stained := 0.0             # on blade and body
var _worn: Array = []          # [mesh, its material]
var _mat: ShaderMaterial
var _find := 0.0
var g

static func on() -> bool: return bool(UserSettings.get_("blood"))

## A cut at `pos`, thrown along `dir`; `k` 1 for a sword's touch, 3 for the blow that ends it.
const RED := Color(0.20, 0.006, 0.006)
const SKY := Color(0.020, 0.055, 0.17)      # what the Warden bleeds: night, going dark on the stone
const SAP := Color(0.25, 0.145, 0.012)      # and the Monarch: old dark sap
var tint := RED
func spill(pos: Vector3, dir: Vector3, k: float, of := RED) -> void:
	var w := get_world_3d()
	if w == null:
		return
	tint = of
	if of == RED:
		stained = minf(1.0, stained + 0.05 * k)
	var sp := w.direct_space_state
	var d := Vector3(dir.x, 0.0, dir.z)
	d = d.normalized() if d.length() > 0.1 else Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized()
	var n := clampi(roundi((1.0 if randf() < 0.55 else 0.0) + 1.8 * (k - 0.6)), 0, 7)
	for i in n:
		var v := (d + d.cross(Vector3.UP) * randf_range(-0.7, 0.7)).normalized() * randf_range(1.0, 3.2) * (0.6 + 0.4 * k) + Vector3.UP * randf_range(0.0, 2.4)
		var p := pos
		for s in 14:
			var nx := p + v * 0.09
			v.y -= 13.0 * 0.09
			var h := sp.intersect_ray(PhysicsRayQueryParameters3D.create(p, nx, 1))
			if not h.is_empty():
				var thinned: bool = absf((h["normal"] as Vector3).y) < 0.6 and g != null and g.get("clear_view") != null and g.clear_view.rids.has(h["rid"])      # a pillar the view may see through would leave its blood hanging in the air
				if not h["collider"] is CharacterBody3D and not thinned:
					mark(h["position"], h["normal"], randf_range(0.22, 0.5) * (0.7 + 0.35 * k), 0.1)
				break
			p = nx

func mark(p: Vector3, n: Vector3, r: float, secs: float, drops := 1.0) -> void:
	if marks.size() >= MOST:
		(marks.pop_front()["n"] as Node).queue_free()
	if absf(n.y) < 0.6:      # up a wall it is a spray, not a pool
		r = minf(r, 0.3)
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * r * 2.6
	mi.mesh = q
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := ShaderMaterial.new()
	m.shader = preload("res://assets/shaders/fx_blood.gdshader")
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("seed", randf() * 60.0)
	m.set_shader_parameter("grow", 0.2)
	m.set_shader_parameter("drops", drops)
	mi.material_override = m
	add_child(mi)
	var up := Vector3.UP if absf(n.y) < 0.9 else Vector3(randf_range(-1, 1), 0.0, randf_range(-1, 1)).normalized()
	mi.global_transform = Transform3D(Basis.looking_at(-n, up), p + n * (0.03 + 0.002 * (marks.size() % 9)))
	marks.append({"n": mi, "m": m, "t": 0.0, "grow": secs})

## A drop or two off something that is still walking about.
func drip(p: Vector3, r: float) -> void:
	var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p, p + Vector3.DOWN * 9.0, 1))
	if not h.is_empty() and not h["collider"] is CharacterBody3D and (h["normal"] as Vector3).y > 0.6:
		mark(h["position"], h["normal"], clampf(r * randf_range(0.5, 1.0), 0.08, 0.26), 0.12, 0.6)

## What runs out of a body that will not get up.
func pool(p: Vector3, r: float, of := RED) -> void:
	tint = of
	var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP, p + Vector3.DOWN * 3.0, 1))
	if not h.is_empty():
		mark(h["position"], h["normal"], r, 5.0, 0.3)

func _process(delta: float) -> void:
	for i in range(marks.size() - 1, -1, -1):
		var k: Dictionary = marks[i]
		k["t"] = float(k["t"]) + delta
		var t: float = k["t"]
		var m: ShaderMaterial = k["m"]
		if t < float(k["grow"]) + 0.1:
			m.set_shader_parameter("grow", lerpf(0.2, 1.0, 1.0 - pow(1.0 - clampf(t / float(k["grow"]), 0.0, 1.0), 2.0)))
		m.set_shader_parameter("wet", 1.0 - smoothstep(6.0, 20.0, t))
		if t > LASTS - 5.0:
			m.set_shader_parameter("fade", 1.0 - smoothstep(LASTS - 5.0, LASTS, t))
		if t > LASTS:
			(k["n"] as Node).queue_free()
			marks.remove_at(i)
	_stain(delta)

func _stain(delta: float) -> void:
	if g == null:
		return
	stained = maxf(0.0, stained - delta * (0.012 if String(g.current_encounter) != "" else 0.03))
	if stained <= 0.01 or not on():
		if not _worn.is_empty():
			for w in _worn:
				if is_instance_valid(w) and (w as MeshInstance3D).material_overlay == _mat:
					(w as MeshInstance3D).material_overlay = null
			_worn.clear()
		return
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = preload("res://assets/shaders/fx_bloodied.gdshader")
	_mat.set_shader_parameter("amount", stained)
	_find -= delta
	if _find <= 0.0:
		_find = 1.0
		for m in g.player.find_children("*", "MeshInstance3D", true, false):
			var mi := m as MeshInstance3D
			if mi.material_overlay == null and mi.is_visible_in_tree() and not mi.name.to_lower().contains("hair") and not mi.name.to_lower().contains("eye") and not mi.name.to_lower().contains("aura"):
				mi.material_overlay = _mat
				_worn.append(mi)
