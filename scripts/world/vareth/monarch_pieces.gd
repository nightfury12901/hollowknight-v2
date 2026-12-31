extends RefCounted
## What can come off the Monarch: both antlers, the great branch on its shoulder, the bark over its heart, the wraps on its
## arm. Sorted beforehand by tools/combat/bake_monarch_pieces.gd; here they are taken off its skin, and become things.

const BAKED := "res://assets/characters/cast/monarch_pieces.res"
static var _res: Resource
static var _drip: SphereMesh

var skel: Skeleton3D
var skin: MeshInstance3D
var arrays: Array = []
var tris := {}
var info := {}
var on := {}                 # piece -> still on it
var mat: Material
var loose: Array = []
var chip_cd := 0.0

func setup(model: Node3D, sk: Skeleton3D) -> void:
	skel = sk
	if not ResourceLoader.exists(BAKED):
		return
	if _res == null:
		_res = load(BAKED)
	for m in model.find_children("*", "MeshInstance3D", true, false):
		if (m as MeshInstance3D).mesh.get_surface_count() == 1 and String((m as Node).name).begins_with("body"):
			skin = m
	if skin == null:
		return
	tris = _res.get_meta("tris")
	info = _res.get_meta("info")
	arrays = skin.mesh.surface_get_arrays(0)
	var n := 0
	for p in tris:
		n += (tris[p] as PackedInt32Array).size()
	if n != (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).size():      # another skin than the one that was sorted
		push_warning("monarch_pieces.res is out of date: run tools/combat/bake_monarch_pieces.gd")
		skin = null
		info = {}
		return
	mat = skin.get_active_material(0)
	for p in info:
		on[p] = true

func _lift(p: String) -> void:      # off the skin
	on.erase(p)
	var ix := PackedInt32Array(tris[""])
	for q in on:
		ix.append_array(tris[q])
	arrays[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	m.surface_set_material(0, mat)
	m.custom_aabb = skin.mesh.get_aabb()
	skin.mesh = m

func _name(kind: String, s: float) -> String:
	if kind == "antler":
		return "antler_p" if s > 0.0 else "antler_n"
	return "branch_a" if on.has("branch_a") or not on.has("branch_b") else "branch_b"

func has(kind: String, s: float) -> bool: return on.has(_name(kind, s))

func spec(kind: String, s: float) -> Dictionary:
	var p := _name(kind, s)
	if info.has(p):
		return info[p]
	return {"bone": "head", "grip": Vector3(0.65 * s, 4.45, -0.1), "root": Vector3(0.2 * s, 4.18, -0.25), "tip": Vector3(0.9 * s, 4.8, -0.3)}

func _frame(fb, bone: String) -> Transform3D:
	var i: int = skel.find_bone(bone)
	return skel.global_transform * fb.bone(i) * skel.get_bone_global_rest(i).affine_inverse()

## A point of it, given in the shape it stands in, where it is now.
func at(fb, bone: String, p: Vector3) -> Vector3: return _frame(fb, bone) * p

## Off its body the light goes out of a piece: or it lies on the floor like a lamp.
var _cold_m: Material
func _cold() -> Material:
	if _cold_m == null:
		_cold_m = mat.duplicate()
		if _cold_m is BaseMaterial3D:
			(_cold_m as BaseMaterial3D).emission_enabled = false
	return _cold_m

## A thing of its own: held by the middle, the broken end along -Z.
func _thing(p: String, g, fb) -> Node3D:
	var d: Dictionary = info[p]
	var x := _frame(fb, d["bone"])
	var way: Vector3 = ((x * (d["root"] as Vector3)) - (x * (d["grip"] as Vector3))).normalized()
	var n := Node3D.new()
	g.world_root.add_child(n)
	var up := Vector3.UP if absf(way.y) < 0.95 else Vector3.RIGHT
	n.global_transform = Transform3D(Basis.looking_at(way, up), x * (d["grip"] as Vector3))
	var m := MeshInstance3D.new()
	m.mesh = d["mesh"]
	m.material_override = _cold()
	n.add_child(m)
	m.global_transform = x
	n.set_meta("p", p)
	return n

## Off, and into his hands.
func take(kind: String, s: float, g, fb) -> Node3D:
	var p := _name(kind, s)
	if not on.has(p):
		return null
	var n := _thing(p, g, fb)
	_lift(p)
	loose.append(n)
	n.set_meta("from", n.global_transform)
	n.set_meta("k", 0.0)
	_sword(g, false)
	return n

func _sword(g, yes: bool) -> void:
	var s = g.get("sword_grip")
	if is_instance_valid(s):
		(s as Node3D).visible = yes

func carry(n: Node3D, g, _u: float) -> void:
	var s = g.get("sword_grip")
	if not is_instance_valid(s):
		return
	var to: Transform3D = (s as Node3D).global_transform.orthonormalized()
	var k := minf(1.0, float(n.get_meta("k")) + g.get_physics_process_delta_time() * 5.0)
	n.set_meta("k", k)
	n.global_transform = (n.get_meta("from") as Transform3D).interpolate_with(to, k) if k < 1.0 else to

func put_down(g) -> void: _sword(g, true)

## Driven in: it stays there for the rest of the fight.
func leave_in(n: Node3D, fb, bone: String, q: Vector3, way: Vector3) -> void:
	_sword(fb.g, true)
	loose.erase(n)
	var a := _hang(bone)
	var gt := Transform3D(Basis.looking_at(way, Vector3.UP if absf(way.y) < 0.95 else Vector3.RIGHT), q - way * 0.34)
	n.reparent(a)
	n.global_transform = gt
	_bleed(a, a.to_local(q), 0.7)

func _hang(bone: String) -> BoneAttachment3D:
	var a := BoneAttachment3D.new()
	skel.add_child(a)
	a.bone_name = bone
	a.global_transform = skel.global_transform * skel.get_bone_global_pose(skel.find_bone(bone))
	return a

## The stump: raw, lit from inside, and running.
func wound(bone: String, root: Vector3, _g) -> void:
	var a := _hang(bone)
	a.global_transform = skel.global_transform * skel.get_bone_global_pose(skel.find_bone(bone))
	var p := skel.get_bone_global_rest(skel.find_bone(bone)).affine_inverse() * root
	var m := MeshInstance3D.new()
	var b := SphereMesh.new()
	b.radius = 0.085
	b.height = 0.12
	b.radial_segments = 10
	b.rings = 5
	m.mesh = b
	var s := StandardMaterial3D.new()
	s.albedo_color = Color(0.16, 0.05, 0.01)
	s.roughness = 0.2
	s.emission_enabled = true
	s.emission = Color(0.9, 0.36, 0.06)
	s.emission_energy_multiplier = 0.55
	m.material_override = s
	a.add_child(m)
	m.position = p
	_bleed(a, p, 1.0)

func _bleed(a: Node3D, p: Vector3, k: float) -> void:
	if not preload("res://scripts/combat/gore.gd").on():
		return
	if _drip == null:
		_drip = SphereMesh.new()
		_drip.radius = 0.016
		_drip.height = 0.05
		_drip.radial_segments = 5
		_drip.rings = 3
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.30, 0.12, 0.015)
		m.roughness = 0.12
		_drip.material = m
	var q := CPUParticles3D.new()
	q.mesh = _drip
	q.amount = int(26 * k)
	q.lifetime = 0.9
	q.local_coords = false
	q.direction = Vector3.DOWN
	q.spread = 30.0
	q.initial_velocity_min = 0.1
	q.initial_velocity_max = 0.7
	q.gravity = Vector3(0, -9.5, 0)
	q.scale_amount_min = 0.6
	q.scale_amount_max = 1.5
	a.add_child(q)
	q.position = p
	q.emitting = true
	var tw := q.create_tween()
	tw.tween_interval(7.0)
	tw.tween_callback(func(): q.emitting = false)

## Let fall where it is.
func _drop(p: String, g, fb, dir: Vector3, k: float) -> void:
	var n := _thing(p, g, fb)
	_lift(p)
	var x := n.global_transform
	var body := RigidBody3D.new()
	body.mass = 8.0
	body.collision_layer = 0
	body.collision_mask = 1
	body.angular_damp = 0.7
	g.world_root.add_child(body)
	body.global_transform = x
	var m := n.get_child(0) as Node3D
	var mt := m.global_transform
	n.remove_child(m)
	body.add_child(m)
	m.global_transform = mt
	n.queue_free()
	var box: AABB = (m as MeshInstance3D).mesh.get_aabb()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = (box.size * mt.basis.get_scale() * 0.6).max(Vector3.ONE * 0.12)
	cs.shape = bs
	body.add_child(cs)
	cs.global_transform = Transform3D(mt.basis.orthonormalized(), mt * box.get_center())
	body.linear_velocity = dir.normalized() * randf_range(1.4, 2.6) * k + Vector3.UP * randf_range(1.0, 2.4) * k
	body.angular_velocity = Vector3(randf_range(-5, 5), randf_range(-3, 3), randf_range(-5, 5)) * k
	loose.append(body)
	var tw := body.create_tween()
	tw.tween_interval(16.0)
	tw.tween_property(m, "scale", m.scale * 0.01, 0.8)
	tw.tween_callback(body.queue_free)
	g.combat.fx.burst("wood", x.origin, dir + Vector3.UP * 0.5, 1.5 * k)

## A heavy blow late in the fight takes the bark nearest to it.
func chip(p: Vector3, dir: Vector3, g) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now < chip_cd or skin == null:
		return
	var fb = g.monarch.fb
	var best := ""
	var far := 1.1
	for q in on:
		if String(q).begins_with("arc") or String(q).begins_with("cuff"):
			var d := at(fb, info[q]["bone"], info[q]["grip"]).distance_to(p)
			if d < far:
				far = d
				best = q
	if best != "":
		chip_cd = now + 2.5
		_drop(best, g, fb, dir, 1.0)

func shed_some(n: int, fb, dir: Vector3) -> void:
	for q in on.keys():
		if n <= 0:
			return
		if String(q).begins_with("arc") and randf() < 0.6:
			_drop(q, fb.g, fb, (dir + Vector3(randf_range(-0.8, 0.8), 0.2, randf_range(-0.8, 0.8))).normalized(), 1.0)
			n -= 1

## The shell opens by itself, a strip at a time, from the heart outward.
func come_apart(fb, dir: Vector3, g) -> void:
	if skin == null:
		return
	var left: Array = []
	for q in on:
		if String(q).begins_with("arc") or String(q).begins_with("cuff"):
			left.append(q)
	left.sort()
	var me := self
	var tw := skin.create_tween()
	tw.tween_interval(0.8)
	for q in left:
		tw.tween_callback(func():
			if me.on.has(q) and is_instance_valid(me.skin):
				me._drop(q, g, fb, (dir + dir.cross(Vector3.UP) * signf((me.info[q]["tip"] as Vector3).x)).normalized(), 0.45)
				g.combat.sfx("root_creak", fb.at("chest"), -5.0, randf_range(1.1, 1.5)))
		tw.tween_interval(0.42)

func clear() -> void:
	for n in loose:
		if is_instance_valid(n):
			n.queue_free()
	loose.clear()
