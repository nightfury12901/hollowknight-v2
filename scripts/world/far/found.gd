extends RefCounted
## Things found and brought here: the free scans and models in assets/environments/found (who made them: CREDITS.md there).
## They keep their own materials. One is a prop; many of one are a scatter, drawn at once.

const DIR := "res://assets/environments/found/fd_"
const SCANS := "res://assets/megascans/far/fd_"      # Megascans: they stay on this computer and in the finished game, never in the repository
static func path(id: String) -> String: return SCANS + id + ".glb" if ResourceLoader.exists(SCANS + id + ".glb") else DIR + id + ".glb"
## The second lot of rocks, ice and statues (1 January); --old-rocks leaves them out.
static func more(id: String) -> bool: return has(id) and not OS.get_cmdline_user_args().has("--old-rocks")
static var _sc := {}
static var _parts := {}

static func has(id: String) -> bool: return ResourceLoader.exists(path(id)) and not OS.get_cmdline_user_args().has("--old-far-look")

static func scene(id: String) -> PackedScene:
	if not _sc.has(id):
		_sc[id] = load(path(id)) if has(id) else null
	return _sc[id]

## Options: s (scale), tilt (degrees), box (a solid of this size, standing on pos), lift (its middle), vis, shadow, tint
static func prop(parent: Node, id: String, pos: Vector3, yaw := 0.0, o := {}) -> Node3D:
	var ps := scene(id)
	if ps == null:
		return null
	var n := ps.instantiate() as Node3D
	var sv: Variant = o.get("s", 1.0)
	var s: Vector3 = sv if sv is Vector3 else Vector3.ONE * float(sv)
	var tilt: Vector3 = o.get("tilt", Vector3.ZERO)
	var rot := Basis(Vector3.UP, deg_to_rad(yaw)) * Basis.from_euler(tilt * PI / 180.0)
	n.basis = rot * Basis(Vector3.UP, deg_to_rad(float(o.get("turn", 0.0)))) * Basis.from_scale(s)
	n.position = pos
	for q in n.find_children("*", "MeshInstance3D", true, false):
		var mi := q as MeshInstance3D
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		mi.set_meta("no_grain", true)
		mi.visibility_range_end = float(o.get("vis", clampf((mi.mesh.get_aabb().size * s).length() * 34.0, 45.0, 700.0)))
		if not o.get("shadow", true):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if o.has("tint"):
			for i in mi.mesh.get_surface_count():
				mi.set_surface_override_material(i, tinted(mi.get_active_material(i), o["tint"]))
	parent.add_child(n)
	if o.has("box"):
		var b: Vector3 = o["box"]
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = b
		cs.shape = sh
		body.add_child(cs)
		parent.add_child(body)
		body.position = pos + rot * Vector3(0, float(o.get("lift", b.y * 0.5)), 0)
		body.basis = rot
	return n

static var _tints := {}
static func tinted(m: Material, c: Color) -> Material:
	if not m is BaseMaterial3D:
		return m
	var key := str(m.get_instance_id()) + c.to_html()
	if not _tints.has(key):
		var d := m.duplicate() as BaseMaterial3D
		d.albedo_color = d.albedo_color * c
		_tints[key] = d
	return _tints[key]

## The meshes in a file, by name: {"mesh", "at" (its own place in the file)}
static func parts(id: String) -> Dictionary:
	if _parts.has(id):
		return _parts[id]
	var out := {}
	var ps := scene(id)
	if ps != null:
		var n := ps.instantiate() as Node3D
		for q in n.find_children("*", "MeshInstance3D", true, false):
			var t := Transform3D.IDENTITY
			var up: Node = q
			while up != n and up is Node3D:
				t = (up as Node3D).transform * t
				up = up.get_parent()
			out[str(q.name)] = {"mesh": (q as MeshInstance3D).mesh, "at": t}
		n.free()
	_parts[id] = out
	return out

## Many of one part. `at` is a list of Transform3D in the parent's space.
static func scatter(parent: Node, id: String, part: String, at: Array, vis := 90.0, shadow := true, tint := Color.WHITE) -> MultiMeshInstance3D:
	var p := parts(id)
	if at.is_empty() or p.is_empty():
		return null
	var e: Dictionary = p[part] if p.has(part) else p.values()[0]
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = e["mesh"]
	mm.instance_count = at.size()
	for i in at.size():
		mm.set_instance_transform(i, (at[i] as Transform3D) * (e["at"] as Transform3D))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	mi.set_meta("no_grain", true)
	mi.visibility_range_end = vis
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if tint != Color.WHITE and mm.mesh.get_surface_count() == 1:
		mi.material_override = tinted(mm.mesh.surface_get_material(0), tint)
	parent.add_child(mi)
	return mi

## A transform standing at p, turned and scaled, leaning by up to `lean` radians.
static func put(p: Vector3, yaw: float, s: float, lean := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, lean) * Basis.from_scale(Vector3.ONE * s), p)
