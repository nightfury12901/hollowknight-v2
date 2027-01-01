extends "res://scripts/world/aetherion/aetherion_art.gd"
## Aetherion's building helpers, working in another land's stone. Pieces come from that land's own kit first.

const Found := preload("res://scripts/world/far/found.gd")
var pre := "as_"
var dir := "res://assets/environments/ashen/"
const OWN_SOLID := {
	"hovel_a": [[Vector3(8.8, 9, 7.6), Vector3(0, 4.0, 0)]], "hovel_b": [[Vector3(10.4, 6.4, 8.0), Vector3(0, 2.8, 0)]], "hovel_c": [[Vector3(7.6, 9, 8.4), Vector3(0, 4.0, 0)]],
	"shell_a": [[Vector3(8.4, 3.0, 0.8), Vector3(0, 1.4, 3.1)], [Vector3(0.8, 3.0, 7), Vector3(-3.7, 1.4, 0)], [Vector3(0.8, 3.0, 7), Vector3(3.7, 1.4, 0)], [Vector3(2.6, 3.0, 0.8), Vector3(-2.8, 1.4, -3.1)], [Vector3(2.6, 3.0, 0.8), Vector3(2.8, 1.4, -3.1)]],
	"shell_b": [[Vector3(10, 3.0, 0.8), Vector3(0, 1.4, 3.3)], [Vector3(0.8, 3.0, 7.4), Vector3(-4.5, 1.4, 0)], [Vector3(0.8, 3.0, 7.4), Vector3(4.5, 1.4, 0)], [Vector3(3.2, 3.0, 0.8), Vector3(-3.3, 1.4, -3.3)], [Vector3(3.2, 3.0, 0.8), Vector3(3.3, 1.4, -3.3)]],
	"furnace": [[Vector3(10.4, 8, 9.4), Vector3(0, 4, 0)]], "anvil": [[Vector3(6.4, 3.2, 2.8), Vector3(0.4, 1.6, 0)]], "gantry": [[Vector3(2.2, 10, 2.4), Vector3(-5.4, 5, 0)], [Vector3(2.2, 10, 2.4), Vector3(5.4, 5, 0)]],
	"brazier": [[Vector3(1.6, 1.7, 1.6), Vector3(0, .85, 0)]], "lamp": [[Vector3(.8, 3.4, .8), Vector3(0, 1.7, 0)]], "cart": [[Vector3(2.1, 1.7, 4.0), Vector3(0, .85, 0)]],
	"throne": [[Vector3(8.6, .7, 6.6), Vector3(0, .35, 0)], [Vector3(2.8, 6.5, 2.6), Vector3(0, 3.2, 0.3)]], "guardian": [[Vector3(4.4, 5, 3.8), Vector3(0, 2.5, -.3)]], "ringbearer": [[Vector3(4.4, 5, 3.8), Vector3(0, 2.5, -.3)]],
	"rose": [[Vector3(16, 18, 1.4), Vector3(0, 9, 0)]], "bellframe": [[Vector3(1.2, 5, 1.2), Vector3(-1.6, 2.5, 0)], [Vector3(1.2, 5, 1.2), Vector3(1.6, 2.5, 0)]], "boat": [[Vector3(1.5, .7, 4.2), Vector3(0, .3, 0)]],
	"coral_0": [[Vector3(.9, 1.6, .9), Vector3(0, .8, 0)]], "coral_2": [[Vector3(2.0, 1.4, 2.0), Vector3(0, .7, 0)]], "table": [[Vector3(2.0, .8, 1.1), Vector3(0, .4, 0)]], "stall": [[Vector3(3.4, .9, 1.2), Vector3(0, .45, 0)]],
	"portal": [[Vector3(11.4, 34, 6), Vector3(-9.3, 17, 0)], [Vector3(11.4, 34, 6), Vector3(9.3, 17, 0)], [Vector3(8, 16, 6), Vector3(0, 25.5, 0)]], "hooded": [[Vector3(2.6, 5, 2.2), Vector3(0, 2.5, 0)]], "column": [[Vector3(1.7, 11, 1.7), Vector3(0, 5.5, 0)]],
	"wall_a": [[Vector3(16, 26, 2.4), Vector3(0, 3, 0)]], "wall_b": [[Vector3(16, 23, 2.4), Vector3(0, 1.5, 0)]], "wall_c": [[Vector3(24, 32, 2.4), Vector3(0, 6, 0)]], "ruin_arch": [[Vector3(2.6, 12, 2.2), Vector3(-5.6, 5, 0)], [Vector3(5.6, 8, 2.2), Vector3(5.6, 3, 0)]],
	"hall_a": [[Vector3(18, 40, 26), Vector3(0, 6, 0)]], "hall_b": [[Vector3(14, 34, 18), Vector3(0, 3, 0)]], "tower_a": [[Vector3(5.6, 46, 5.6), Vector3(0, 11, 0)]], "tower_b": [[Vector3(9.4, 48, 9.4), Vector3(0, 12, 0)]], "tower_c": [[Vector3(12, 60, 12), Vector3(0, 10, 0)]],
	"tower_d": [[Vector3(7.4, 40, 7.4), Vector3(0, 8, 0)]], "tower_e": [[Vector3(3.8, 30, 3.8), Vector3(0, 8, 0)]], "tower_f": [[Vector3(7, 36, 7), Vector3(0, 6, 0)]], "tower_g": [[Vector3(17, 90, 17), Vector3(0, 10, 0)]], "tower_h": [[Vector3(5.2, 50, 5.2), Vector3(0, 6, 0)]],
	"house_a": [[Vector3(7.2, 14, 8.8), Vector3(0, 5, 0)]], "house_b": [[Vector3(8.4, 18, 8), Vector3(0, 7, 0)]], "house_c": [[Vector3(6.4, 18, 10), Vector3(0, 7, 0)]], "jars": [[Vector3(3.3, 4.4, .7), Vector3(0, 2.2, 0)]], "bookcase": [[Vector3(3.4, 6.8, .9), Vector3(0, 3.4, 0)]],
	"crystal_0": [[Vector3(1.8, 3, 1.8), Vector3(0, 1.5, 0)]], "crystal_1": [[Vector3(2.2, 2, 2.2), Vector3(0, 1, 0)]], "crystal_2": [[Vector3(2.4, 6, 2.4), Vector3(0, 3, 0)]],
	"rotunda": [[Vector3(20.6, 16, 9), Vector3(0, 7, 0)], [Vector3(9, 16, 20.6), Vector3(0, 7, 0)], [Vector3(16.4, 16, 16.4), Vector3(0, 7, 0)]], "keep": [[Vector3(36, 40, 28), Vector3(0, 5, 0)]],
}
## Which of this land's pieces stands where the helpers ask Aetherion's kit for one.
const SAME := ["bay_arch", "bay_window", "bay_blind", "bay_door", "column", "stairs", "stairs_s", "tower", "turret", "gate", "bridge", "aq", "plinth", "facade", "stoa", "house_a", "house_b", "house_c", "house_d", "house_s", "rotunda", "fountain", "lamp"]

func setup(land: String) -> void:
	pre = {"ashen": "as_", "drowned": "dk_", "frost": "fb_", "depths": "hd_"}[land]
	dir = "res://assets/environments/%s/" % land

## A material of this land, by its short name.
func m(id: String) -> Material:
	return mat(pre + id)

func named(id: String) -> String:
	return pre + id.substr(3) if id.begins_with("ae_") else id

func piece(parent: Node, kind0: String, pos: Vector3, yaw := 0.0, o := {}) -> Node3D:
	var own := kind0.trim_prefix(pre)
	if kind0.begins_with("ae_"):
		var q := kind0.substr(3)
		if not (q in SAME and ResourceLoader.exists(dir + pre + q + ".glb")):
			return super.piece(parent, kind0, pos, yaw, o)
		own = q
	if own in ["boat", "bell", "cart"] and Found.has({"boat": "rowboat"}.get(own, own)):      # the better one
		return _found(parent, own, pos, yaw, o)
	if own == "hooded" and o.get("book", false) and Found.more("monk"):      # the scanned one, with a book in its hands
		return _monk(parent, pos, yaw, o)
	if own in ["icefall_0", "icefall_1"] and Found.more("icefall"):
		return _ice(parent, own, pos, yaw, o)
	var path := dir + pre + own + ".glb"
	if not ResourceLoader.exists(path) and ResourceLoader.exists(dir + pre + "ae_city_" + own + ".glb"):      # the two gothic kits keep the old name
		path = dir + pre + "ae_city_" + own + ".glb"
	if not _scenes.has(path):
		_scenes[path] = load(path) if ResourceLoader.exists(path) else null
	if _scenes[path] == null:
		push_warning("far piece missing: " + path)
		return null
	var inst := (_scenes[path] as PackedScene).instantiate() as Node3D
	var sv: Variant = o.get("s", 1.0)
	var s: Vector3 = sv if sv is Vector3 else Vector3.ONE * float(sv)
	var swap: Dictionary = o.get("swap", {})
	for n in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var sm := mi.mesh.surface_get_material(i)
			if sm != null:
				var id := sm.resource_name
				mi.set_surface_override_material(i, mat(swap.get(id, pre + ("cut" if id == "ae_lime" else id.trim_prefix("ae_")))))
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		var vis := float(o.get("vis", 0.0))
		if vis == 0.0:
			var reach := (mi.mesh.get_aabb().size * s).length()
			vis = 110.0 if reach < 4.0 else (220.0 if reach < 9.0 else (360.0 if reach < 16.0 else 0.0))
		if vis > 0.0:
			mi.visibility_range_end = vis
		if not o.get("shadow", true):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	inst.position = pos
	var tilt: Vector3 = o.get("tilt", Vector3.ZERO)
	var rot := Basis(Vector3.UP, deg_to_rad(yaw)) * Basis.from_euler(tilt * PI / 180.0)
	inst.basis = rot * Basis.from_scale(s)
	parent.add_child(inst)
	pieces += 1
	if o.get("solid", true):
		for e in OWN_SOLID.get(own, SOLID.get("ae_" + own, [])):
			var body: StaticBody3D = k.collider(parent, (e[0] as Vector3) * s, pos + rot * ((e[1] as Vector3) * s))
			body.basis = rot
	return inst

## Water that froze as it fell: a scan of it, rock and all, drawn out to the size of the piece they stand for.
var _ice_box := {}
func _ice(parent: Node, own: String, pos: Vector3, yaw: float, o: Dictionary) -> Node3D:
	if not _ice_box.has(own):
		var n := (load(dir + pre + own + ".glb") as PackedScene).instantiate()
		var b := AABB()
		for q in n.find_children("*", "MeshInstance3D", true, false):
			b = (q as MeshInstance3D).mesh.get_aabb() if b.size == Vector3.ZERO else b.merge((q as MeshInstance3D).mesh.get_aabb())
		n.free()
		_ice_box[own] = b
	var box: AABB = _ice_box[own]
	var s: Vector3 = o["s"] if o.get("s") is Vector3 else Vector3.ONE * float(o.get("s", 1.0))
	pieces += 1
	var own_size := Vector3(11.26, 12.0, 4.63)
	var h := box.size.y * s.y * 1.06
	var wide := maxf(box.size.x * s.x * 1.25, h * 0.62)
	var at := pos + Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(box.get_center().x * s.x, box.position.y * s.y - h * 0.03, box.get_center().z * s.z)
	var land = parent.get("r")
	if land != null and land.get("terrain") != null:      # it comes down to something
		var under: float = land.terrain.height_at(at.x, at.z) - 0.6
		if under < at.y and at.y - under < 16.0:
			h += at.y - under
			at.y = under
			wide = maxf(wide, h * 0.62)
	return Found.prop(parent, "icefall", at, yaw, {"s": Vector3(wide / own_size.x, h / own_size.y, wide / own_size.x), "vis": o.get("vis", 500.0), "tint": Color(0.66, 0.86, 1.12)})

func _monk(parent: Node, pos: Vector3, yaw: float, o: Dictionary) -> Node3D:
	var q := {"tint": Color(0.62, 0.78, 1.05) if pre == "fb_" else Color(0.62, 0.60, 0.62), "vis": 160.0}
	for id in ["s", "tilt", "vis", "shadow"]:
		if o.has(id):
			q[id] = o[id]
	pieces += 1
	if o.get("solid", true):
		q["box"] = Vector3(2.4, 5.0, 2.4) * (o["s"] if o.get("s") is Vector3 else Vector3.ONE * float(o.get("s", 1.0)))
	return Found.prop(parent, "monk", pos, yaw, q)

func _found(parent: Node, own: String, pos: Vector3, yaw: float, o: Dictionary) -> Node3D:
	var e: Array = {"boat": ["rowboat", 1.0, 0.0, Color(0.95, 0.92, 0.86)], "bell": ["bell", 1.0, 0.0, Color(0.72, 0.70, 0.58)], "cart": ["cart", 1.15, -90.0, Color(0.8, 0.74, 0.7)]}[own]
	var q := {"s": (o["s"] if o.get("s") is Vector3 else Vector3.ONE * float(o.get("s", 1.0))) * float(e[1]), "tilt": o.get("tilt", Vector3.ZERO), "tint": e[3]}
	q["turn"] = e[2]
	if own == "bell":      # hung by its crown
		pos -= Vector3(0, 1.8 * (q["s"] as Vector3).y, 0)
	for id in ["vis", "shadow"]:
		if o.has(id):
			q[id] = o[id]
	pieces += 1
	if o.get("solid", true):
		var s: Vector3 = q["s"]
		var rot := Basis(Vector3.UP, deg_to_rad(yaw)) * Basis.from_euler((o.get("tilt", Vector3.ZERO) as Vector3) * PI / 180.0)
		for b in OWN_SOLID.get(own, []):
			var body: StaticBody3D = k.collider(parent, (b[0] as Vector3) * s, pos + rot * ((b[1] as Vector3) * s))
			body.basis = rot
	return Found.prop(parent, e[0], pos, yaw, q)

## Bays built against a plain wall that looks along -z (or +z): from x0 to x1 in front of the face at z.
func face(parent: Node, x0: float, x1: float, y: float, z: float, kinds: Array, h: float, north := true) -> void:
	bays(parent, Vector3(minf(x0, x1), y, z), Vector3(maxf(x0, x1), y, z), kinds, h, not north)

## A great door leaf, hinged at the holder's own origin and running to x = `to`: planks, a cast frame, studs and a ring, both sides.
func leaf(parent: Node3D, to: float, h: float, frame := "ae_bronze", board := "ae_dark") -> void:
	var w := absf(to)
	var s := signf(to)
	slab(parent, Vector3(to * 0.5, h, 0), Vector3(w - 0.05, h, 0.34), board)
	var n := maxi(3, int(w / 0.62))
	for f in [-1.0, 1.0]:
		for i in n:
			slab(parent, Vector3(s * (0.1 + (i + 0.5) * (w - 0.2) / n), h - 0.2, f * 0.20), Vector3((w - 0.2) / n - 0.05, h - 0.4, 0.09 + 0.03 * (i % 2)), board, 0.0, false)
		for q in [0.45, h * 0.36, h * 0.68, h - 0.05]:
			slab(parent, Vector3(to * 0.5, q, f * 0.27), Vector3(w - 0.1, 0.34, 0.10), frame, 0.0, false)
			for i in n:
				var b: MeshInstance3D = k.sphere(parent, 0.075, Vector3(s * (0.1 + (i + 0.5) * (w - 0.2) / n), q - 0.17, f * 0.33), m("bronze"))
				b.scale.z = 0.6
		for x in [0.18, w - 0.18]:
			slab(parent, Vector3(s * x, h - 0.04, f * 0.265), Vector3(0.26, h - 0.08, 0.08), frame, 0.0, false)
		var t := TorusMesh.new()
		t.inner_radius = 0.24
		t.outer_radius = 0.32
		var mi := MeshInstance3D.new()
		mi.mesh = t
		mi.material_override = m("bronze")
		mi.position = Vector3(s * (w - 0.62), minf(1.45, h * 0.4), f * 0.38)
		mi.rotation_degrees.x = 90.0
		parent.add_child(mi)

## Banners in this land's colours.
func flag(parent: Node, top: Vector3, yaw: float, w: float, h: float) -> Node3D:
	return banner(parent, top, yaw, w, h, {"as_": ["#6a1512", "#240808", "#b98a4c"], "dk_": ["#3f5f86", "#161a3a", "#c4a05a"], "fb_": ["#1c3f78", "#0a1630", "#cfdcea"], "hd_": ["#3a2f22", "#0f0c0a", "#b08a4a"]}[pre])

func crag(parent: Node, p: Vector3, yaw: float, s: Vector3, id := "massive_nordic_coastal_cliff") -> void:
	var n0 := parent.get_child_count()
	super.crag(parent, p, yaw, s, id)
	if parent.get_child_count() > n0:
		(parent.get_child(n0) as MeshInstance3D).material_override = m("crag")

## Flat of lava or water, `size` across, its top at pos.y.
func sheet(parent: Node, pos: Vector3, size: Vector2, shader: String, params := {}) -> MeshInstance3D:
	var pm := PlaneMesh.new()
	pm.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.material_override = _surf(shader, params)
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	mi.set_meta("no_grain", true)
	parent.add_child(mi)
	return mi

## Lava coming down a face, top centre to bottom, `w` wide; it bows out as it falls.
func lavafall(parent: Node, top: Vector3, y: float, dir_: Vector3, w: float) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var side := dir_.cross(Vector3.UP).normalized()
	var n := 14
	var rows := []
	for i in n + 1:
		var t := i / float(n)
		var c := top + dir_ * (0.4 + 2.2 * sqrt(t)) + Vector3.DOWN * (top.y - y) * t
		var row := []
		for j in 5:
			var u := j / 4.0 * 2.0 - 1.0
			row.append(c + side * u * w * 0.5 * (1.0 + 0.25 * sin(t * 9.0 + u)) - dir_ * absf(u) * 0.7)
		rows.append(row)
	for i in n:
		for j in 4:
			for v in [rows[i][j], rows[i][j + 1], rows[i + 1][j + 1], rows[i][j], rows[i + 1][j + 1], rows[i + 1][j]]:
				st.add_vertex(v)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _surf("lava", {"upright": 1.0, "size": 0.5, "gain": 1.15})
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	parent.add_child(mi)
	return mi

## Fire standing on something. Bright planes from the fight kit's flame; light only when asked for.
func fire(parent: Node, pos: Vector3, size := 1.0, lit := 0.0) -> Node3D:
	var f := preload("res://scripts/world/far/flame.gd").new()
	parent.add_child(f)
	f.position = pos
	f.setup(size)
	if lit > 0.0:
		light(f, Vector3(0, size * 0.9, 0), Color("#ff8a3c"), lit, 6.0 + size * 3.0, 70.0)
	return f

# ================================================================== things that move, break and open
## Shows or takes away a node and everything solid under it.
static func gone(n: Node, away: bool) -> void:
	if n == null:
		return
	if n is Node3D:
		(n as Node3D).visible = not away
	for c in n.find_children("*", "CollisionShape3D", true, false):
		(c as CollisionShape3D).set_deferred("disabled", away)

func holder(parent: Node, id := "", pos := Vector3.ZERO, yaw := 0.0) -> Node3D:
	var n := Node3D.new()
	if id != "":
		n.name = id
	n.position = pos
	n.rotation_degrees.y = yaw
	parent.add_child(n)
	return n

## A bridge of whole 16 m spans from a to b (deck level), with its parapets.
func causeway(parent: Node, a: Vector3, b: Vector3, wide := 6.4) -> Node3D:
	var h := holder(parent)
	var l := a.distance_to(b)
	var n := maxi(1, int(round(l / 16.0)))
	var yaw := rad_to_deg(atan2(-(b.z - a.z), b.x - a.x))
	for i in n:
		piece(h, "bridge", a.lerp(b, (i + 0.5) / n), yaw, {"s": Vector3(l / n / 16.0, 1.0, wide / 6.4), "solid": false, "vis": 700.0, "tilt": Vector3(0, 0, rad_to_deg(asin((b.y - a.y) / l)))})
	ramp(h, a, b, wide - 0.6, 0.8)
	var side := Vector3(b.z - a.z, 0, -(b.x - a.x)).normalized() * (wide * 0.5 - 0.25)
	for s in [-1.0, 1.0]:
		ramp(h, a + side * s + Vector3(0, 2.0, 0), b + side * s + Vector3(0, 2.0, 0), 0.4, 2.4)
	return h

## A channel cut in stone from a to b, with something in it. Returns the stream (hidden until it runs).
func channel(parent: Node, a: Vector3, b: Vector3, w := 1.2, shader := "lava") -> MeshInstance3D:
	var l := a.distance_to(b)
	var yaw := rad_to_deg(atan2(-(b.x - a.x), -(b.z - a.z)))
	var c := (a + b) * 0.5
	var side := Vector3(b.z - a.z, 0, -(b.x - a.x)).normalized()
	for s in [-1.0, 1.0]:
		slab(parent, c + side * s * (w * 0.5 + 0.14) + Vector3(0, 0.22, 0), Vector3(0.28, 0.5, l), "ae_ashlar_dark", yaw, false)
	slab(parent, c + Vector3(0, 0.03, 0), Vector3(w, 0.3, l), "ae_dark", yaw, false)
	var pm := PlaneMesh.new()
	pm.size = Vector2(w, l)
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.material_override = _surf(shader, {"size": 0.7, "gain": 1.5} if shader == "lava" else {})
	mi.position = c + Vector3(0, 0.12, 0)
	mi.rotation_degrees.y = yaw
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.visible = false
	return mi

## Rough rock underfoot: a flat-topped stack, `top` at the walking level.
func stack(parent: Node, top: Vector3, rad: float, deep: float, sd := 1) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rg := RandomNumberGenerator.new()
	rg.seed = sd * 77 + int(top.x * 3.0)
	var n := 22
	var wob := []
	for i in n:
		wob.append(rg.randf_range(0.90, 1.08))
	var rows := [[0.0, 0.0], [1.0, 0.0], [1.03, -0.5], [0.94, -1.6], [0.98, -deep * 0.35], [0.80, -deep * 0.6], [0.88, -deep]]
	var at := func(r_: int, i: int) -> Vector3:
		var an := TAU * i / n
		var k_: float = float(rows[r_][0]) * rad * (float(wob[i % n]) if r_ < 4 else float(wob[(i * 5 + r_) % n]))
		return Vector3(cos(an) * k_, float(rows[r_][1]), sin(an) * k_)
	for r_ in rows.size() - 1:
		for i in n:
			for q in [[r_, i], [r_, i + 1], [r_ + 1, i + 1], [r_, i], [r_ + 1, i + 1], [r_ + 1, i]]:
				st.set_smooth_group(0 if r_ < 1 else -1)
				st.add_vertex(at.call(q[0], q[1]))
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m("crag")
	mi.position = top
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	mi.set_meta("no_grain", true)
	parent.add_child(mi)
	var cy := CylinderShape3D.new()
	cy.radius = rad * 0.96
	cy.height = 1.6
	var cs := CollisionShape3D.new()
	cs.shape = cy
	cs.position.y = -0.8
	var body := StaticBody3D.new()
	body.add_child(cs)
	mi.add_child(body)
	return mi
