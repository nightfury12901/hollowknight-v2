extends RefCounted
## Scanned furniture, instruments, rocks and plants (tools/blender/refit/props.py -> assets/props).
## Sources and licences: CREDITS.md. `--no-props` leaves the older hand-made pieces.
##   put()     one piece standing on the floor
##   wall()    a piece with its back to a wall; yaw as for the interior kit (it faces -Z at yaw 0)
##   scatter() many small ones as MultiMeshes

const DIR := "res://assets/props/"
static var _scenes := {}
static var _meshes := {}
static var _on := -1

static func on() -> bool:
	if _on < 0:
		_on = 0 if OS.get_cmdline_user_args().has("--no-props") or not ResourceLoader.exists(DIR + "globe.glb") else 1
	return _on == 1

## The variants of a prop, each a mesh standing on its own origin.
static func meshes(id: String) -> Array:
	if not _meshes.has(id):
		var out: Array = []
		if on() and ResourceLoader.exists(DIR + id + ".glb"):
			var n := (load(DIR + id + ".glb") as PackedScene).instantiate()
			for m in n.find_children("*", "MeshInstance3D", true, false):
				out.append((m as MeshInstance3D).mesh)
				_tune(id, (m as MeshInstance3D).mesh)
			n.free()
		_meshes[id] = out
	return _meshes[id]

const TINT := {"books": Color(1.15, 0.82, 0.68), "bookshelf": Color(1.05, 0.84, 0.66), "cabinet": Color(1.9, 1.7, 1.5), "scroll": Color(0.86, 0.78, 0.62), "globe": Color(0.95, 0.86, 0.72), "lantern_metal": Color(0.62, 0.5, 0.4),
	"braziers": Color(0.72, 0.66, 0.58), "capital": Color(0.86, 0.80, 0.70), "marble_cliff_b": Color(0.72, 0.68, 0.62), "marble_rock": Color(0.74, 0.70, 0.63), "marble_cliff_a": Color(0.72, 0.66, 0.60)}
const PLANT := ["shrub_a", "shrub_b", "shrub_c", "weed", "nettle", "empodium", "heliophila", "grass_a", "grass_b", "juniper"]

static func _tune(id: String, mesh: Mesh) -> void:
	for i in mesh.get_surface_count():
		var s := mesh.surface_get_material(i) as StandardMaterial3D
		if s == null:
			continue
		if TINT.has(id):
			s.albedo_color = s.albedo_color * TINT[id]
		if id in PLANT:
			s.cull_mode = BaseMaterial3D.CULL_DISABLED
			if s.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				s.alpha_scissor_threshold = 0.4
			s.roughness = maxf(s.roughness, 0.8)
			s.metallic_specular = 0.25
			s.backlight_enabled = true
			s.backlight = Color(0.20, 0.24, 0.10)

static func put(k, parent: Node, id: String, pos: Vector3, yaw := 0.0, o := {}) -> MeshInstance3D:
	var ms := meshes(id)
	if ms.is_empty():
		return null
	var mi := MeshInstance3D.new()
	mi.mesh = ms[int(o.get("v", 0)) % ms.size()]
	var sv: Variant = o.get("s", 1.0)
	var s: Vector3 = sv if sv is Vector3 else Vector3.ONE * float(sv)
	var rot := Basis(Vector3.UP, deg_to_rad(yaw)) * Basis.from_euler((o.get("tilt", Vector3.ZERO) as Vector3) * PI / 180.0)
	mi.basis = rot * Basis.from_scale(s)
	mi.position = pos
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	var box := mi.mesh.get_aabb()
	var big := (box.size * s).length()
	mi.visibility_range_end = float(o.get("vis", 34.0 if big < 0.8 else 70.0 if big < 3.5 else 260.0))
	if big < 0.5 or not o.get("shadow", true):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	if o.get("solid", big > 1.0) and k != null:
		var size := box.size * s * Vector3(0.9, 1.0, 0.9)
		var body: Node3D = k.collider(parent, size, pos + rot * ((box.position + box.size * 0.5) * s))
		body.basis = rot
	return mi

static func wall(k, parent: Node, id: String, pos: Vector3, yaw: float, o := {}) -> MeshInstance3D:
	var ms := meshes(id)
	if ms.is_empty():
		return null
	var sv: Variant = o.get("s", 1.0)
	var deep: float = (ms[0] as Mesh).get_aabb().size.z * (sv.z if sv is Vector3 else float(sv))
	return put(k, parent, id, pos + Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(0, 0, -deep * 0.5), yaw + 180.0, o)

## A case of shelves with books on them, some leaning, some lying, some gone.
static func shelf(k, parent: Node, pos: Vector3, yaw: float, sd := 0) -> void:
	var b := wall(k, parent, "bookshelf", pos, yaw, {"s": Vector3(1.0, 1.12, 0.9)})
	if b == null:
		return
	var rg := RandomNumberGenerator.new()
	rg.seed = sd * 97 + int(pos.x * 13.0 + pos.z * 7.0)
	var rot := Basis(Vector3.UP, deg_to_rad(yaw))
	for h in range(5):
		var y := 0.16 + 0.375 * h * 1.0
		for x in [-0.30, 0.29]:
			var q := rg.randf()
			if q < 0.62:
				put(null, parent, "books", pos + rot * Vector3(x, y, -0.24), yaw + 180.0 + rg.randf_range(-3, 3), {"s": Vector3(rg.randf_range(0.7, 1.02), rg.randf_range(0.92, 1.12), 1.0), "vis": 40.0})
			elif q < 0.82:
				for i in range(3):
					put(null, parent, "scroll", pos + rot * Vector3(x + (i - 1) * 0.02, y + 0.055 * float(i == 1), -0.26 + 0.08 * (i - 1)), yaw + rg.randf_range(-9, 9), {"vis": 26.0})

const FIRE := Color("#ffb45e")
static func light(k, parent: Node, at: Vector3, e := 1.0, reach := 7.0) -> void:
	k.light(parent, at, FIRE, e, reach)

## What lies on a working table: papers, a candle, an instrument. `top` is the middle of the table top.
static func desk(k, parent: Node, top: Vector3, yaw: float, sd := 0, lit := true) -> void:
	var rot := Basis(Vector3.UP, deg_to_rad(yaw))
	put(null, parent, "candleholders", top + rot * Vector3(0.62, 0, 0.12), yaw, {"v": 1})
	put(null, parent, "scroll", top + rot * Vector3(-0.15, 0.035, -0.1), yaw + 24.0)
	put(null, parent, "scroll", top + rot * Vector3(0.05, 0.035, 0.16), yaw - 11.0)
	if sd % 2 == 0:
		put(null, parent, "astrolabe", top + rot * Vector3(-0.55, 0.06, 0.0), yaw + 15.0, {"tilt": Vector3(-72, 0, 0)})
	else:
		put(null, parent, "books", top + rot * Vector3(-0.55, 0, 0.12), yaw + 172.0, {"s": 0.85})
	if lit:
		light(k, parent, top + rot * Vector3(0.62, 0.62, 0.12), 0.9, 5.0)

static func scatter(parent: Node, id: String, xf: Array, vis := 55.0, shadow := false) -> void:
	var ms := meshes(id)
	if ms.is_empty() or xf.is_empty():
		return
	for v in ms.size():
		var mine := []
		for i in range(v, xf.size(), ms.size()):
			mine.append(xf[i])
		if mine.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = ms[v]
		mm.instance_count = mine.size()
		for i in mine.size():
			mm.set_instance_transform(i, mine[i])
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		n.visibility_range_end = vis
		if not shadow:
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(n)
