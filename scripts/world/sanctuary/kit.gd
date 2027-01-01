extends RefCounted
## Modular construction kit for the Last Sanctuary.
## Every piece is built from engine primitives with the project's existing stone/roof shaders,
## seated on the real terrain through the HeightField, and given simple box/cylinder collision.
## Shapes are kept chunky on purpose: the ASCII pass erases thin detail, so silhouettes carry the read.

const CourtyardArt := preload("res://scripts/world/sanctuary/courtyard_art.gd")
const GoldenLook := preload("res://scripts/visual/golden_look.gd")
const InteriorArt := preload("res://scripts/world/interior_art.gd")
const STONE_SHADER := "res://assets/shaders/weathered_stone.gdshader"
const ROOF_SHADER := "res://assets/shaders/roof_tiles.gdshader"

var hf  # HeightField
var mats: Dictionary = {}
var light_count := 0
var _stone_shader: Shader
var _roof_shader: Shader

func _init(height_field) -> void:
	hf = height_field
	_stone_shader = load(STONE_SHADER) as Shader
	_roof_shader = load(ROOF_SHADER) as Shader
	mats["granite"] = stone(Color("#66625a"), 0.3, 0.55, 1.1)        # weathered slate-granite (walls)
	mats["granite_pale"] = stone(Color("#b4a282"), 0.22, 0.6, 1.0)  # bone granite (monuments, trims)
	mats["granite_dark"] = stone(Color("#3c3a36"), 0.5, 0.45, 1.2)  # slate
	mats["paving"] = stone(Color("#55534e"), 0.35, 0.0, 2.4)
	mats["rubble"] = stone(Color("#55534f"), 0.55, 0.0, 3.0)
	mats["archive"] = stone(Color("#5e564c"), 0.15, 0.7, 1.4)       # old sandstone, torch-lit
	mats["archive_dark"] = stone(Color("#3e352e"), 0.25, 0.5, 1.6)
	mats["iron"] = flat(Color("#34312e"), 0.55, 0.65)
	mats["bronze"] = flat(Color("#bc8436"), 0.4, 0.8)
	mats["bronze_lit"] = flat(Color("#d8a84a"), 0.35, 0.8, Color("#c8902c"), 0.5)
	mats["wood"] = flat(Color("#5a4232"), 0.9)
	mats["wood_pale"] = flat(Color("#80654a"), 0.85)
	mats["cloth_red"] = flat(Color("#8a2028"), 0.95)
	mats["cloth_violet"] = flat(Color("#4e2e6e"), 0.95)
	mats["cloth_pale"] = flat(Color("#8c8576"), 0.95)
	mats["bone"] = flat(Color("#c8bea8"), 0.7)
	mats["glow_warm"] = flat(Color("#ffb060"), 0.4, 0.0, Color("#ff9a4a"), 1.2)
	mats["glow_cold"] = flat(Color("#9fd8ff"), 0.3, 0.0, Color("#7cc8ff"), 1.6)
	mats["glow_gold"] = flat(Color("#ffd27a"), 0.3, 0.0, Color("#ffc65a"), 2.2)
	mats["glow_red"] = flat(Color("#ff5a4a"), 0.3, 0.0, Color("#ff3a2a"), 2.0)
	mats["corrupt"] = flat(Color("#3a1450"), 0.3, 0.0, Color("#b04cff"), 1.8)
	mats["corrupt_dim"] = flat(Color("#241032"), 0.5, 0.0, Color("#7a2cc0"), 0.6)
	mats["ice"] = flat(Color("#b8d4e8"), 0.15, 0.0, Color("#4a7ca0"), 0.25)
	if not OS.get_cmdline_user_args().has("--no-region-kit"):
		mats["ice"] = _ice_material()
	var run := ShaderMaterial.new()      # it was flat teal once, to be read in the ASCII view
	run.shader = load("res://assets/shaders/channel_water.gdshader")
	mats["water"] = run
	mats["water_dark"] = flat(Color("#0d1c2a"), 0.05, 0.0, Color("#183a58"), 0.35)
	mats["roof"] = roof(Color("#11171c"), Color("#273038"))
	mats["black"] = flat(Color("#050508"), 1.0)
	mats["moss"] = flat(Color("#3a5a32"), 1.0)
	mats["shelf"] = flat(Color("#4a3626"), 0.9)
	# Architectural emissives: rune inlays (turquoise), oath gold, verdigris trim, violet seals.
	mats["rune_teal"] = flat(Color("#38d0c0"), 0.3, 0.0, Color("#2ad8c8"), 1.5)
	mats["rune_teal_dim"] = flat(Color("#1e6e68"), 0.4, 0.0, Color("#1aa69a"), 0.45)
	mats["rune_violet"] = flat(Color("#8a5ad8"), 0.3, 0.0, Color("#9a5aff"), 1.3)
	mats["verdigris"] = flat(Color("#4f9e86"), 0.6, 0.5)
	mats["gold_leaf"] = flat(Color("#e0b050"), 0.35, 0.85, Color("#c8902c"), 0.25)
	mats["snow"] = stone(Color("#dfe6ee"), 0.0)   # ShaderMaterial so the scan re-skin can take it over
	mats["frost"] = stone(Color("#9aa6b4"), 0.0, 0.0, 2.0)            # frost-covered rock
	mats["parchment"] = flat(Color("#b9a98a"), 0.9, 0.0, Color("#3a3020"), 0.2)

# --- Materials --------------------------------------------------------------------------------
func stone(color: Color, moss: float = 0.35, course: float = 0.0, scale: float = 1.6) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _stone_shader
	m.set_shader_parameter("base_color", color)
	m.set_shader_parameter("moss_amount", moss)
	m.set_shader_parameter("course_height", course)
	m.set_shader_parameter("noise_scale", scale)
	return m

func roof(base: Color, highlight: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _roof_shader
	m.set_shader_parameter("base_color", base)
	m.set_shader_parameter("highlight_color", highlight)
	return m

func flat(color: Color, roughness: float = 0.9, metallic: float = 0.0, emission: Color = Color.BLACK, energy: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	if emission != Color.BLACK:
		m.emission_enabled = true
		m.emission = emission
		m.emission_energy_multiplier = energy
	return m

func m(name: String) -> Material:
	return mats.get(name, mats["granite"])

# --- Terrain ----------------------------------------------------------------------------------
func gy(x: float, z: float) -> float:
	return hf.height_at(x, z) if hf != null else 0.0

func seat(p: Vector3, offset: float = 0.0) -> Vector3:
	return Vector3(p.x, gy(p.x, p.z) + offset, p.z)

# --- Primitives -------------------------------------------------------------------------------
## Box. `rot` in degrees. Collision is an aligned BoxShape3D on a StaticBody3D.
func box(parent: Node, size: Vector3, pos: Vector3, mat: Material, collide: bool = true, rot: Vector3 = Vector3.ZERO, name: String = "") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	if _roughable(mat, size):
		mi.mesh = rough_mesh(size, Transform3D(Basis.from_euler(rot * (PI / 180.0)), pos))
	else:
		var bm := BoxMesh.new()
		bm.size = size
		mi.mesh = bm
	mi.material_override = mat
	if not name.is_empty():
		mi.name = name
	if collide:
		var body := StaticBody3D.new()
		body.position = pos
		body.rotation_degrees = rot
		parent.add_child(body)
		body.add_child(mi)
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		cs.shape = shape
		body.add_child(cs)
	else:
		mi.position = pos
		mi.rotation_degrees = rot
		parent.add_child(mi)
		# Large walk-through decoration (murals, panels, canopies) still stops the camera.
		var dims := [size.x, size.y, size.z]
		dims.sort()
		if dims[1] >= 1.2 and dims[2] >= 1.5:
			camera_blocker(mi, size)
	return mi

# --- Weathered stone -----------------------------------------------------------------------
## Big stone blocks (walls, piers, cliffs, masonry) are not perfect boxes: their faces bulge and
## sink, their edges are worn round and chipped. The visual mesh is a subdivided box displaced by
## a world-space noise field (so neighbouring blocks and the faces of one block meet without
## cracks); flat walkable tops keep their height; collision stays the exact box.
const ROUGH_MATS := ["granite", "granite_pale", "granite_dark", "archive", "archive_dark", "rubble", "frost"]
var _rough_set := {}
var _noise: FastNoiseLite
var rough_off := false
## Called as room_hook.call(parent, center, size, gaps) after room() (region pass interiors).
var room_hook := Callable()
## Interior kit: the region's theme, and options for the next room() only ({"off": true} to skip).
var art_theme := "sanctuary"
var room_opts := {}
## Called as bookcase_hook.call(parent, x0, x1, z, floor_y, height, depth) after bookcase().
var bookcase_hook := Callable()

func _roughable(mat: Material, size: Vector3) -> bool:
	if rough_off or mat == null:
		return false
	if _rough_set.is_empty():
		for n in ROUGH_MATS:
			if mats.has(n):
				_rough_set[mats[n]] = true
		if OS.get_cmdline_user_args().has("--no-rough"):
			rough_off = true
			return false
	if not _rough_set.has(mat):
		return false
	var d := [size.x, size.y, size.z]
	d.sort()
	return size.y >= 1.2 and d[1] >= 1.5 and d[2] >= 2.5

func rough_mesh(size: Vector3, xf: Transform3D) -> ArrayMesh:
	if _noise == null:
		_noise = FastNoiseLite.new()
		_noise.seed = 1337
		_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
		_noise.fractal_octaves = 3
		_noise.frequency = 1.0
	var h := size * 0.5
	var d := [size.x, size.y, size.z]
	d.sort()
	var big: bool = d[0] >= 3.0
	var amp: float = clampf(0.16 + 0.06 * d[0], 0.2, 0.55) if not big else clampf(0.25 + 0.05 * d[0], 0.4, 0.9)
	var freq: float = 0.32 if not big else 0.16
	var chamfer: float = minf(0.35 + 0.05 * d[0], minf(d[0] * 0.3, 0.9))
	if InteriorArt.on():   # painted look: built walls stay true, with softly worn edges
		amp *= 0.22
		chamfer *= 0.45
	var cell := clampf(d[2] / 16.0, 0.5, 1.6)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Six faces: normal axis, sign.
	for ax in range(3):
		for sgn in [-1.0, 1.0]:
			var u_ax := (ax + 1) % 3
			var v_ax := (ax + 2) % 3
			var nu := clampi(int(ceil(size[u_ax] / cell)), 2, 16)
			var nv := clampi(int(ceil(size[v_ax] / cell)), 2, 16)
			var grid: Array = []
			for j in range(nv + 1):
				var row: Array = []
				for i in range(nu + 1):
					var q := Vector3.ZERO
					q[ax] = sgn * h[ax]
					q[u_ax] = lerpf(-h[u_ax], h[u_ax], float(i) / nu)
					q[v_ax] = lerpf(-h[v_ax], h[v_ax], float(j) / nv)
					row.append(_rough_point(q, h, xf, amp, freq, chamfer))
				grid.append(row)
			for j in range(nv):
				for i in range(nu):
					var a: Vector3 = grid[j][i]
					var b: Vector3 = grid[j][i + 1]
					var c: Vector3 = grid[j + 1][i + 1]
					var e: Vector3 = grid[j + 1][i]
					# Wind so the face points along +sgn on its axis.
					if (b - a).cross(c - a).dot(Vector3(1 if ax == 0 else 0, 1 if ax == 1 else 0, 1 if ax == 2 else 0) * sgn) > 0.0:
						for vtx in [a, b, c, a, c, e]:
							st.add_vertex(vtx)
					else:
						for vtx in [a, c, b, a, e, c]:
							st.add_vertex(vtx)
	st.generate_normals()
	return st.commit()

## One surface point of the weathered block, in the block's local space.
func _rough_point(q: Vector3, h: Vector3, xf: Transform3D, amp: float, freq: float, chamfer: float) -> Vector3:
	var w := xf * q
	# Edge wear: near two faces at once the stone is worn back toward the inside.
	var near := 0.0
	var inward := Vector3.ZERO
	for k in range(3):
		var e := clampf(1.0 - (h[k] - absf(q[k])) / maxf(chamfer, 0.01), 0.0, 1.0)
		near += e
		inward[k] = -signf(q[k]) * e
	var wear := clampf(near - 1.0, 0.0, 1.0)
	var p := q + inward * chamfer * 0.55 * wear * wear
	# Bulges and hollows along the outward direction, plus small chips.
	var n1 := _noise.get_noise_3d(w.x * freq, w.y * freq, w.z * freq)
	var n2 := _noise.get_noise_3d(w.x * freq * 3.1 + 40.0, w.y * freq * 3.1, w.z * freq * 3.1)
	var out := Vector3.ZERO
	for k in range(3):
		if absf(q[k]) >= h[k] - 0.001:
			out[k] = signf(q[k])
	if out.length() > 0.0:
		out = out.normalized()
	var disp := (n1 * 0.75 + n2 * 0.35) * amp
	# A flat walkable top keeps its height (only the sides move).
	if q.y >= h.y - 0.001:
		out.y = 0.0
		disp *= 0.6
	return p + out * disp

## A collider on the camera-only layer (2): the player walks through it, the camera does not.
func camera_blocker(host: Node3D, size: Vector3, offset: Vector3 = Vector3.ZERO, solid := false) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 3 if solid else 2
	body.collision_mask = 0
	body.position = offset
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	host.add_child(body)

func cyl(parent: Node, r_top: float, r_bottom: float, h: float, pos: Vector3, mat: Material, collide: bool = true, sides: int = 10, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bottom
	cm.height = h
	cm.radial_segments = sides
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = mat
	if collide:
		var body := StaticBody3D.new()
		body.position = pos
		body.rotation_degrees = rot
		parent.add_child(body)
		body.add_child(mi)
		var cs := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = maxf(r_top, r_bottom)
		shape.height = h
		cs.shape = shape
		body.add_child(cs)
	else:
		mi.position = pos
		mi.rotation_degrees = rot
		parent.add_child(mi)
	return mi

func sphere(parent: Node, r: float, pos: Vector3, mat: Material, squash: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 12
	sm.rings = 6
	mi.mesh = sm
	mi.material_override = mat
	mi.position = pos
	mi.scale = squash
	parent.add_child(mi)
	return mi

func prism(parent: Node, size: Vector3, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = size
	mi.mesh = pm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	parent.add_child(mi)
	return mi

## Invisible collision-only box (ramps under stairs, blockers, rails).
func collider(parent: Node, size: Vector3, pos: Vector3, rot: Vector3 = Vector3.ZERO) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	body.rotation_degrees = rot
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	parent.add_child(body)
	return body

func light(parent: Node, pos: Vector3, color: Color, energy: float, range_m: float, shadow: bool = false) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = range_m
	l.omni_attenuation = 1.2
	l.position = pos
	l.shadow_enabled = shadow
	parent.add_child(l)
	light_count += 1
	return l

# --- Architecture -----------------------------------------------------------------------------
## Wall from a to b (ground points; y is resolved from terrain). The base is sunk below the lowest
## ground under the span so walls never float on slopes. `top_ragged` breaks the crest into steps.
func wall(parent: Node, a: Vector3, b: Vector3, height: float, thick: float, mat: Material, top_ragged: float = 0.0, seed_value: int = 0, crenels: bool = false) -> void:
	var flat_a := Vector3(a.x, 0.0, a.z)
	var flat_b := Vector3(b.x, 0.0, b.z)
	var length := flat_a.distance_to(flat_b)
	if length < 0.05:
		return
	var dir := (flat_b - flat_a) / length
	var yaw := rad_to_deg(atan2(-dir.z, dir.x))
	var segs := maxi(1, int(ceil(length / 3.0)))
	var seg_len := length / float(segs)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + int(a.x * 13.0 + a.z * 7.0)
	for i in range(segs):
		var mid := flat_a + dir * (seg_len * (float(i) + 0.5))
		var ground_lo := minf(gy(mid.x - dir.x * seg_len * 0.5, mid.z - dir.z * seg_len * 0.5), gy(mid.x + dir.x * seg_len * 0.5, mid.z + dir.z * seg_len * 0.5))
		ground_lo = minf(ground_lo, gy(mid.x, mid.z))
		var h := height
		if top_ragged > 0.0:
			h = maxf(0.6, height - rng.randf() * top_ragged)
		var bottom := ground_lo - 0.8
		var top := gy(mid.x, mid.z) + h
		var hh := top - bottom
		box(parent, Vector3(seg_len + 0.02, hh, thick), Vector3(mid.x, bottom + hh * 0.5, mid.z), mat, true, Vector3(0.0, yaw, 0.0))
		if crenels and h >= height - 0.01:
			for c in range(2):
				var cp := mid + dir * (seg_len * (-0.25 + 0.5 * float(c)))
				box(parent, Vector3(seg_len * 0.28, 0.7, thick + 0.1), Vector3(cp.x, top + 0.35, cp.z), mat, false, Vector3(0.0, yaw, 0.0))

## Wall at an explicit floor height (interiors, underground). Bottom = floor_y.
func wall_at(parent: Node, a: Vector3, b: Vector3, floor_y: float, height: float, thick: float, mat: Material) -> void:
	var flat_a := Vector3(a.x, 0.0, a.z)
	var flat_b := Vector3(b.x, 0.0, b.z)
	var length := flat_a.distance_to(flat_b)
	if length < 0.05:
		return
	var dir := (flat_b - flat_a) / length
	var yaw := rad_to_deg(atan2(-dir.z, dir.x))
	var mid := (flat_a + flat_b) * 0.5
	box(parent, Vector3(length + thick, height, thick), Vector3(mid.x, floor_y + height * 0.5, mid.z), mat, true, Vector3(0.0, yaw, 0.0))

## Rectangular room shell (floor, four walls, optional ceiling) with door gaps.
## gaps: Array of Dictionaries {"side": "n"/"s"/"e"/"w", "center": float offset along the side, "width": float, "height": float}
func room(parent: Node, center: Vector3, size: Vector3, mat_wall: Material, mat_floor: Material, gaps: Array = [], ceiling: bool = true, thick: float = 1.0, mat_ceiling: Material = null) -> void:
	var fy := center.y
	box(parent, Vector3(size.x + thick * 2.0, 0.6, size.z + thick * 2.0), Vector3(center.x, fy - 0.3, center.z), mat_floor)
	if ceiling:
		box(parent, Vector3(size.x + thick * 2.0, 0.8, size.z + thick * 2.0), Vector3(center.x, fy + size.y + 0.4, center.z), mat_ceiling if mat_ceiling != null else mat_wall)
	var hx := size.x * 0.5
	var hz := size.z * 0.5
	var sides := {
		"n": [Vector3(center.x - hx - thick, 0, center.z - hz - thick * 0.5), Vector3(center.x + hx + thick, 0, center.z - hz - thick * 0.5)],
		"s": [Vector3(center.x - hx - thick, 0, center.z + hz + thick * 0.5), Vector3(center.x + hx + thick, 0, center.z + hz + thick * 0.5)],
		"w": [Vector3(center.x - hx - thick * 0.5, 0, center.z - hz), Vector3(center.x - hx - thick * 0.5, 0, center.z + hz)],
		"e": [Vector3(center.x + hx + thick * 0.5, 0, center.z - hz), Vector3(center.x + hx + thick * 0.5, 0, center.z + hz)],
	}
	for side in sides:
		var a: Vector3 = sides[side][0]
		var b: Vector3 = sides[side][1]
		var cuts: Array = []
		for g in gaps:
			if String(g["side"]) == side:
				cuts.append(g)
		_wall_with_gaps(parent, a, b, fy, size.y, thick, mat_wall, cuts, side in ["n", "s"])
	var opts := room_opts
	room_opts = {}
	if InteriorArt.on() and not bool(opts.get("off", false)):
		InteriorArt.dress(self, parent, center, size, gaps, ceiling, art_theme, opts)
	elif room_hook.is_valid():
		room_hook.call(parent, center, size, gaps)

func _wall_with_gaps(parent: Node, a: Vector3, b: Vector3, fy: float, h: float, thick: float, mat: Material, cuts: Array, along_x: bool) -> void:
	# Splits the run at each gap; puts a lintel over each opening.
	var start := a.x if along_x else a.z
	var end := b.x if along_x else b.z
	var mid_axis := (start + end) * 0.5
	var segments: Array = []
	var cursor := start
	cuts.sort_custom(func(p, q): return float(p["center"]) < float(q["center"]))
	for g in cuts:
		var gc := mid_axis + float(g["center"])
		var gw := float(g["width"]) * 0.5
		segments.append([cursor, gc - gw])
		var gh := float(g.get("height", 3.0))
		if gh < h:
			var lp := Vector3(gc, fy + gh + (h - gh) * 0.5, a.z) if along_x else Vector3(a.x, fy + gh + (h - gh) * 0.5, gc)
			var ls := Vector3(gw * 2.0, h - gh, thick) if along_x else Vector3(thick, h - gh, gw * 2.0)
			box(parent, ls, lp, mat)
		cursor = gc + gw
	segments.append([cursor, end])
	for s in segments:
		var s0: float = s[0]
		var s1: float = s[1]
		if s1 - s0 < 0.05:
			continue
		var c := (s0 + s1) * 0.5
		var p := Vector3(c, fy + h * 0.5, a.z) if along_x else Vector3(a.x, fy + h * 0.5, c)
		var sz := Vector3(s1 - s0, h, thick) if along_x else Vector3(thick, h, s1 - s0)
		box(parent, sz, p, mat)

## Arched gateway: two piers and a stepped lintel. Collision on piers only (the opening stays clear).
func arch(parent: Node, base: Vector3, yaw_deg: float, width: float, height: float, depth: float, mat: Material, pier: float = 1.0) -> Node3D:
	var n := Node3D.new()
	n.position = base
	n.rotation_degrees.y = yaw_deg
	parent.add_child(n)
	for side in [-1.0, 1.0]:
		box(n, Vector3(pier, height + 0.8, depth), Vector3(side * (width * 0.5 + pier * 0.5), (height + 0.8) * 0.5 - 0.8, 0.0), mat)
	box(n, Vector3(width + pier * 2.0, 1.0, depth), Vector3(0.0, height + 0.5, 0.0), mat)
	box(n, Vector3(width * 0.62, 0.5, depth * 0.9), Vector3(0.0, height - 0.25, 0.0), mat, false)
	prism(n, Vector3(width + pier * 2.2, 0.9, depth * 1.02), Vector3(0.0, height + 1.45, 0.0), mat)
	return n

## Stairs from `a` (bottom) to `b` (top). Visual steps + a smooth invisible ramp for the controller.
func stairs(parent: Node, a: Vector3, b: Vector3, width: float, mat: Material, side_walls: float = 0.0) -> void:
	var flat := Vector3(b.x - a.x, 0.0, b.z - a.z)
	var run := flat.length()
	var rise := b.y - a.y
	if run < 0.1:
		return
	var dir := flat / run
	var yaw := rad_to_deg(atan2(-dir.z, dir.x))
	var steps := maxi(2, int(ceil(absf(rise) / 0.28)))
	var tread := run / float(steps)
	for i in range(steps):
		var t0 := float(i) / float(steps)
		var top := a.y + rise * (float(i) + 1.0) / float(steps)
		var p := Vector3(a.x, 0.0, a.z) + dir * (tread * (float(i) + 0.5))
		var bottom := minf(a.y, b.y) - 0.4
		var hh := top - bottom
		box(parent, Vector3(tread + 0.02, hh, width), Vector3(p.x, bottom + hh * 0.5, p.z), mat, false, Vector3(0.0, yaw, 0.0))
	# Ramp collider: a thin slab tilted along the run, its top surface through the step noses.
	var length := sqrt(run * run + rise * rise)
	var slope := rad_to_deg(atan2(rise, run))
	var mid := (a + b) * 0.5
	var ramp := collider(parent, Vector3(length + 0.3, 0.2, width), Vector3(mid.x, mid.y - 0.1, mid.z))
	ramp.rotation = Vector3.ZERO
	ramp.basis = Basis(Vector3.UP, deg_to_rad(yaw)) * Basis(Vector3.BACK, deg_to_rad(slope))
	# The steps are drawn solid to the ground, so they are solid: a man must not slide in under the slab and be held there.
	var across := Vector3(-dir.z, 0.0, dir.x) * (width * 0.5 - 0.02)
	var foot := minf(a.y, b.y) - 0.4
	var pts := PackedVector3Array()
	for e: Vector3 in [a, b]:
		for s: float in [-1.0, 1.0]:
			pts.append(e + across * s - Vector3(0.0, 0.12, 0.0) - mid)
			pts.append(Vector3(e.x, foot, e.z) + across * s - mid)
	var fill := collider(parent, Vector3.ONE, mid)
	var wedge := ConvexPolygonShape3D.new()
	wedge.points = pts
	(fill.get_child(0) as CollisionShape3D).shape = wedge
	if side_walls > 0.0:
		var right := Vector3(-dir.z, 0.0, dir.x)
		for s in [-1.0, 1.0]:
			var off: Vector3 = right * (width * 0.5 + 0.25) * s
			var wb := Node3D.new()
			parent.add_child(wb)
			var wl := box(wb, Vector3(length + 0.4, side_walls, 0.5), mid + off + Vector3(0.0, side_walls * 0.5 - 0.3, 0.0), mat)
			wl.get_parent().basis = Basis(Vector3.UP, deg_to_rad(yaw)) * Basis(Vector3.BACK, deg_to_rad(slope))

func pillar(parent: Node, base: Vector3, height: float, radius: float, mat: Material, broken: bool = false, cap: bool = true) -> void:
	var h := height
	if broken:
		h = height * 0.55
	if _scan_pillar(parent, base, h + 0.95, radius, broken, height):
		return
	box(parent, Vector3(radius * 2.6, 0.5, radius * 2.6), base + Vector3(0.0, 0.25, 0.0), mat)
	cyl(parent, radius * 0.92, radius, h, base + Vector3(0.0, 0.5 + h * 0.5, 0.0), mat, true, 8)
	if cap and not broken:
		box(parent, Vector3(radius * 2.7, 0.45, radius * 2.7), base + Vector3(0.0, 0.5 + h + 0.22, 0.0), mat, false)
	elif broken:
		# jagged break: a tilted chunk on top and the fallen drum beside the base
		box(parent, Vector3(radius * 1.6, 0.5, radius * 1.4), base + Vector3(0.1, 0.5 + h + 0.15, 0.0), mat, false, Vector3(14.0, 20.0, -9.0))
		cyl(parent, radius * 0.92, radius * 0.92, height * 0.35, base + Vector3(radius * 2.6, radius * 0.9, 0.6), mat, true, 8, Vector3(0.0, 30.0, 90.0))

## Hollow square tower with floors. Returns a dict of floor heights. Door gap on the given side.
func tower(parent: Node, center: Vector3, half: float, height: float, mat: Material, door_side: String = "s", floors: Array = [], broken_top: bool = true) -> void:
	var gaps := [{"side": door_side, "center": 0.0, "width": 1.8, "height": 2.8}]
	room(parent, center, Vector3(half * 2.0, height, half * 2.0), mat, m("paving"), gaps, false, 1.0)
	for f in floors:
		var fh: float = f
		box(parent, Vector3(half * 2.0, 0.35, half * 2.0 - 2.4), Vector3(center.x, center.y + fh - 0.175, center.z + 1.2), m("wood"))
	if broken_top:
		var rng := RandomNumberGenerator.new()
		rng.seed = int(center.x * 31.0 + center.z)
		for i in range(6):
			var a := float(i) / 6.0 * TAU
			var p := center + Vector3(cos(a) * half, height + 0.4 + rng.randf() * 1.2, sin(a) * half)
			box(parent, Vector3(1.4, 0.8 + rng.randf(), 1.2), p, mat, false, Vector3(0.0, rad_to_deg(a), rng.randf_range(-10, 10)))

func roof_ridge(parent: Node, center: Vector3, width_x: float, depth_z: float, rise: float, mat: Material, yaw_deg: float = 0.0) -> void:
	var holder := Node3D.new()
	holder.position = center
	holder.rotation_degrees.y = yaw_deg
	parent.add_child(holder)
	var r := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(depth_z, rise, width_x)
	r.mesh = pm
	r.material_override = mat
	r.position = Vector3(0.0, rise * 0.5, 0.0)
	r.rotation.y = PI * 0.5
	holder.add_child(r)

## Simple knight statue: plinth, robed body, head, and a sword in one of four poses.
## pose: "raised", "lowered", "east", "west", "crossed", "kneel". Returns the figure root.
func statue(parent: Node, base: Vector3, yaw_deg: float, pose: String, mat: Material, scale_f: float = 1.0, broken_head: bool = false, plinth: bool = true) -> Node3D:
	var root := Node3D.new()
	root.position = base
	root.rotation_degrees.y = yaw_deg
	root.scale = Vector3.ONE * scale_f
	parent.add_child(root)
	var py := 0.0
	if plinth:
		box(root, Vector3(1.6, 0.8, 1.6), Vector3(0.0, 0.4, 0.0), mat)
		py = 0.8
	var kneel := pose == "kneel"
	var body_h := 1.2 if kneel else 1.9
	var scanned := _scan_statue(root, py, 1.55 if kneel else 2.3)
	if scanned:
		pass   # scanned figure carries the body; the sword (puzzle clue) is kept below
	else:
		cyl(root, 0.32, 0.62, body_h, Vector3(0.0, py + body_h * 0.5, 0.0), mat, true, 8)
		box(root, Vector3(1.05, 0.38, 0.5), Vector3(0.0, py + body_h - 0.1, 0.0), mat, false)
	if scanned:
		pass
	elif not broken_head:
		sphere(root, 0.24, Vector3(0.0, py + body_h + 0.28, 0.0), mat, Vector3(1.0, 1.15, 1.0))
		prism(root, Vector3(0.5, 0.32, 0.56), Vector3(0.0, py + body_h + 0.58, 0.0), mat)
	else:
		box(root, Vector3(0.3, 0.16, 0.3), Vector3(0.05, py + body_h + 0.1, 0.0), mat, false, Vector3(20, 0, 12))
	var blade := m("iron")
	var hand := Vector3(0.0, py + body_h * 0.62, -0.42)
	var sword_rot := Vector3.ZERO
	var sword_off := Vector3.ZERO
	match pose:
		"raised":
			hand = Vector3(0.0, py + body_h + 0.2, -0.3)
			sword_rot = Vector3(0.0, 0.0, 0.0)
			sword_off = Vector3(0.0, 0.95, 0.0)
		"lowered":
			sword_rot = Vector3(0.0, 0.0, 0.0)
			sword_off = Vector3(0.0, -0.75, 0.0)
		"east":
			sword_rot = Vector3(0.0, 0.0, -90.0)
			sword_off = Vector3(0.95, 0.0, 0.0)
		"west":
			sword_rot = Vector3(0.0, 0.0, 90.0)
			sword_off = Vector3(-0.95, 0.0, 0.0)
		"crossed":
			sword_rot = Vector3(0.0, 0.0, 45.0)
			sword_off = Vector3(-0.5, 0.5, 0.0)
		"kneel":
			hand = Vector3(0.0, py + 0.9, -0.55)
			sword_off = Vector3(0.0, -0.45, 0.0)
	var sword := Node3D.new()
	sword.position = hand
	root.add_child(sword)
	box(sword, Vector3(0.62, 0.12, 0.14), Vector3.ZERO, blade, false, sword_rot)
	var blade_node := box(sword, Vector3(0.14, 1.7, 0.05), sword_off, blade, false, sword_rot)
	blade_node.name = "Blade"
	# arms to the hilt (primitive figure only)
	for side in ([] if scanned else [-1.0, 1.0]):
		var shoulder := Vector3(side * 0.45, py + body_h - 0.2, 0.0)
		_limb(root, shoulder, hand + Vector3(side * 0.08, 0.0, 0.0), 0.11, mat)
	return root

## The scanned statue (Fab "Roman Statue", assets/megascans/sanctuary/roman_statue.glb) replaces
## the primitive pawn-figure. Collision stays a simple cylinder so navigation is unchanged.
## Scanned church-ruin columns replace the cylinder pillar (same footprint and collision).
const SCAN_COLUMNS := ["res://assets/megascans/sanctuary/church_column_01.glb", "res://assets/megascans/sanctuary/church_column_02.glb"]
static var _scan_column_scenes: Array = []
var _column_i := 0

func _column_scene(i: int) -> PackedScene:
	if _scan_column_scenes.is_empty():
		for p in SCAN_COLUMNS:
			if ResourceLoader.exists(p):
				_scan_column_scenes.append(load(p))
	return null if _scan_column_scenes.is_empty() else _scan_column_scenes[i % _scan_column_scenes.size()]

## Column of `total_h` metres standing on `base`, as wide as the kit pillar's plinth.
func _scan_pillar(parent: Node, base: Vector3, total_h: float, radius: float, broken: bool, full_h: float) -> bool:
	var scene := _column_scene(_column_i)
	if scene == null:
		return false
	_column_i += 1
	var inst := scene.instantiate() as Node3D
	for c in inst.find_children("*", "CollisionObject3D", true, false):
		c.queue_free()   # kit collider below keeps the original footprint
	var sy := total_h / 2.0
	var sxz := maxf(radius * 2.6 / 0.72, sy / 1.9)
	inst.scale = Vector3(sxz, sy, sxz)
	inst.position = base
	inst.rotation_degrees.y = float((_column_i * 37) % 4) * 90.0
	parent.add_child(inst)
	collider(parent, Vector3(radius * 2.6, total_h, radius * 2.6), base + Vector3(0.0, total_h * 0.5, 0.0))
	if broken:
		# the fallen upper drum lies beside the stump
		var drum := scene.instantiate() as Node3D
		for c in drum.find_children("*", "CollisionObject3D", true, false):
			c.queue_free()
		var dl := full_h * 0.35
		drum.scale = Vector3(sxz * 0.8, dl / 2.0, sxz * 0.8)
		drum.position = base + Vector3(radius * 2.6, radius * 0.9, 0.6) + Vector3(-dl * 0.5 * 0.866, 0.0, dl * 0.5 * 0.5)
		drum.rotation_degrees = Vector3(0.0, 30.0, -90.0)
		parent.add_child(drum)
		collider(parent, Vector3(dl, radius * 1.8, radius * 1.8), base + Vector3(radius * 2.6, radius * 0.9, 0.6), Vector3(0.0, 30.0, 0.0))
	return true

const SCAN_STATUE := "res://assets/megascans/sanctuary/roman_statue.glb"
static var _scan_statue_scene: PackedScene

func _scan_statue(root: Node3D, base_y: float, height: float) -> bool:
	if not ResourceLoader.exists(SCAN_STATUE):
		return false
	if _scan_statue_scene == null:
		_scan_statue_scene = load(SCAN_STATUE)
	var inst := _scan_statue_scene.instantiate() as Node3D
	var top := 0.0
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		top = maxf(top, (mi as MeshInstance3D).get_aabb().end.y)
	inst.scale = Vector3.ONE * (height / maxf(top, 0.1))
	inst.position = Vector3(0.0, base_y, 0.0)
	inst.rotation_degrees.y = 180.0   # glTF faces +Z; kit statues face -Z (sword side)
	root.add_child(inst)
	var body := StaticBody3D.new()
	body.position = Vector3(0.0, base_y + height * 0.5, 0.0)
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = 0.5
	sh.height = height
	cs.shape = sh
	body.add_child(cs)
	root.add_child(body)
	return true

func _limb(parent: Node, from: Vector3, to: Vector3, r: float, mat: Material) -> void:
	var length := from.distance_to(to)
	if length < 0.01:
		return
	var mi := cyl(parent, r, r, length, (from + to) * 0.5, mat, false, 6)
	var up := (to - from).normalized()
	var ref := Vector3.FORWARD if absf(up.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT
	var x := up.cross(ref).normalized()
	var z := x.cross(up).normalized()
	mi.basis = Basis(x, up, z)

func banner(parent: Node, top: Vector3, yaw_deg: float, height: float, width: float, cloth: Material, torn: bool = true) -> void:
	if CourtyardArt.on() and cloth == m("cloth_red"):
		CourtyardArt.banner(parent, top, yaw_deg, width, height, top.x + top.z)
		return
	var holder := Node3D.new()
	holder.position = top
	holder.rotation_degrees.y = yaw_deg
	parent.add_child(holder)
	box(holder, Vector3(width + 0.3, 0.1, 0.1), Vector3.ZERO, m("iron"), false)
	var h := height * (0.7 if torn else 1.0)
	box(holder, Vector3(width, h, 0.04), Vector3(0.0, -h * 0.5 - 0.05, 0.0), cloth, false)
	if torn:
		box(holder, Vector3(width * 0.4, height * 0.3, 0.04), Vector3(-width * 0.25, -h - height * 0.15, 0.0), cloth, false, Vector3(0, 0, 8))
	# seven-blade emblem: a pale diamond
	box(holder, Vector3(width * 0.3, width * 0.3, 0.05), Vector3(0.0, -h * 0.35, 0.02), m("cloth_pale"), false, Vector3(0, 0, 45))

func sword_in_ground(parent: Node, base: Vector3, yaw_deg: float, tilt: float = 10.0) -> void:
	var holder := Node3D.new()
	holder.position = base
	holder.rotation_degrees = Vector3(tilt, yaw_deg, tilt * 0.5)
	parent.add_child(holder)
	box(holder, Vector3(0.09, 1.1, 0.03), Vector3(0.0, 0.4, 0.0), m("iron"), false)
	box(holder, Vector3(0.42, 0.07, 0.09), Vector3(0.0, 0.95, 0.0), m("iron"), false)
	box(holder, Vector3(0.06, 0.28, 0.06), Vector3(0.0, 1.12, 0.0), m("wood"), false)

func brazier(parent: Node, base: Vector3, lit: bool = true, cold: bool = false, energy: float = 1.1) -> OmniLight3D:
	var art = load("res://scripts/world/sanctuary/courtyard_art.gd")
	if art.on() and not cold:
		art.piece(parent, "hc_brazier", base, 0.0, 0.8)
		collider(parent, Vector3(0.7, 1.2, 0.7), base + Vector3(0.0, 0.6, 0.0))
		if not lit:
			return null
		art.flame(parent, base + Vector3(0.0, 1.28, 0.0), 0.8)
		return light(parent, base + Vector3(0.0, 1.9, 0.0), Color("#ffad55"), energy, 7.0)
	cyl(parent, 0.45, 0.25, 0.5, base + Vector3(0.0, 0.95, 0.0), m("iron"), false, 8)
	cyl(parent, 0.08, 0.12, 0.8, base + Vector3(0.0, 0.4, 0.0), m("iron"), true, 6)
	if lit:
		var flame := sphere(parent, 0.3, base + Vector3(0.0, 1.3, 0.0), m("glow_cold") if cold else m("glow_warm"), Vector3(1.0, 1.4, 1.0))
		flame.name = "Flame"
		return light(parent, base + Vector3(0.0, 1.8, 0.0), Color("#8fc8ff") if cold else Color("#ffad55"), energy, 7.0)
	return null

## Removed at the user's request (2026-12-20): the blocky lantern posts are no longer built. The
## call sites stay so the roads keep their layout; this places nothing.
func lantern_post(_parent: Node, _base: Vector3, _energy: float = 0.9) -> OmniLight3D:
	return null

func _lantern_post_old(parent: Node, base: Vector3, energy: float = 0.9) -> OmniLight3D:
	box(parent, Vector3(0.5, 0.25, 0.5), base + Vector3(0.0, 0.12, 0.0), m("granite"))
	cyl(parent, 0.1, 0.12, 1.3, base + Vector3(0.0, 0.9, 0.0), m("granite"), true, 6)
	box(parent, Vector3(0.34, 0.34, 0.34), base + Vector3(0.0, 1.72, 0.0), m("glow_warm"), false)
	prism(parent, Vector3(0.6, 0.3, 0.6), base + Vector3(0.0, 2.05, 0.0), m("granite"))
	return light(parent, base + Vector3(0.0, 1.8, 0.0), Color("#ffae50"), energy, 6.0)

## A double-sided archive bookcase running along x from x0 to x1 at z: an open timber frame
## (uprights every ~1.4 m, shelf boards, a centre back board) filled with books of varied height,
## thickness and binding, with gaps, leaning volumes, laid-flat piles and scroll bundles. The books
## are one MultiMesh (per-instance colour). One box collider covers the case.
func bookcase(parent: Node, x0: float, x1: float, z: float, floor_y: float, height: float = 4.2, depth: float = 1.0, seed_value: int = 7) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var len_x := x1 - x0
	var cx := (x0 + x1) * 0.5
	collider(parent, Vector3(len_x, height, depth), Vector3(cx, floor_y + height * 0.5, z))
	var wood := m("shelf")
	var dark := m("wood")
	# Frame: back board, plinth, crown, uprights, shelf boards.
	box(parent, Vector3(len_x, height - 0.1, 0.06), Vector3(cx, floor_y + height * 0.5, z), dark, false)
	box(parent, Vector3(len_x + 0.1, 0.22, depth + 0.06), Vector3(cx, floor_y + 0.11, z), wood, false)
	box(parent, Vector3(len_x + 0.2, 0.16, depth + 0.16), Vector3(cx, floor_y + height - 0.08, z), wood, false)
	var bays := maxi(1, int(round(len_x / 1.4)))
	var bay_w := len_x / float(bays)
	for i in range(bays + 1):
		box(parent, Vector3(0.08, height, depth), Vector3(x0 + i * bay_w, floor_y + height * 0.5, z), wood, false)
	var shelves := 5
	var shelf_h := (height - 0.4) / float(shelves)
	for j in range(1, shelves):
		box(parent, Vector3(len_x, 0.05, depth), Vector3(cx, floor_y + 0.22 + j * shelf_h, z), wood, false)
	# Books.
	var xforms: Array = []
	var cols: Array = []
	var bindings := [Color("#5a1e18"), Color("#2c3a28"), Color("#3a2a1c"), Color("#6b4a2a"), Color("#20283a"), Color("#4a3a2a"), Color("#7a5a32"), Color("#2a2420"), Color("#5c4632"), Color("#8a6a40")]
	for side in [-1.0, 1.0]:
		var face_z: float = z + side * (depth * 0.25)
		for j in range(shelves):
			var sy := floor_y + 0.25 + j * shelf_h
			for b in range(bays):
				var bx0 := x0 + b * bay_w + 0.06
				var bx1 := x0 + (b + 1) * bay_w - 0.06
				var x := bx0
				var mode := rng.randi_range(0, 9)
				while x < bx1 - 0.05:
					if rng.randf() < 0.05:
						x += rng.randf_range(0.12, 0.35)   # a gap
						continue
					var t := rng.randf_range(0.035, 0.09)
					var h := minf(rng.randf_range(0.6, 0.95) * shelf_h, shelf_h - 0.08)
					var d := rng.randf_range(0.28, 0.42)
					if x + t > bx1:
						break
					var col: Color = bindings[rng.randi() % bindings.size()]
					col = col.lightened(rng.randf_range(-0.12, 0.12))
					if mode == 0 and rng.randf() < 0.5:
						# A pile laid flat.
						var pile := rng.randi_range(3, 6)
						var py := sy
						var w := rng.randf_range(0.2, 0.32)
						for p in range(pile):
							var ph := rng.randf_range(0.03, 0.06)
							var bxf := Transform3D(Basis.from_euler(Vector3(0, rng.randf_range(-0.2, 0.2), 0)).scaled(Vector3(w, ph, d)), Vector3(x + w * 0.5, py + ph * 0.5, face_z))
							xforms.append(bxf)
							cols.append(bindings[rng.randi() % bindings.size()])
							py += ph
						x += w + 0.04
						continue
					var lean := 0.0
					if rng.randf() < 0.06:
						lean = rng.randf_range(0.15, 0.32) * (1.0 if rng.randf() < 0.5 else -1.0)
					var bt := Transform3D(Basis.from_euler(Vector3(0, 0, lean)).scaled(Vector3(t, h, d)), Vector3(x + t * 0.5 + absf(lean) * h * 0.5, sy + h * 0.5 * cos(lean), face_z))
					xforms.append(bt)
					cols.append(col)
					x += t + 0.004 + absf(lean) * h
				# Scroll bundles in some bays' top shelves.
				if j == shelves - 1 and rng.randf() < 0.35:
					for q in range(rng.randi_range(3, 6)):
						var sc := Transform3D(Basis.from_euler(Vector3(0, 0, PI * 0.5)).scaled(Vector3(0.06, 0.4, 0.06)), Vector3(rng.randf_range(bx0 + 0.2, bx1 - 0.2), sy + 0.04 + q * 0.06, face_z))
						xforms.append(sc)
						cols.append(Color("#c8b48a"))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var bm := BoxMesh.new()
	mm.mesh = bm
	mm.instance_count = xforms.size()
	for i in range(xforms.size()):
		mm.set_instance_transform(i, xforms[i])
		mm.set_instance_color(i, cols[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	var bmat := StandardMaterial3D.new()
	bmat.vertex_color_use_as_albedo = true
	bmat.roughness = 0.82
	mmi.material_override = bmat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mmi)
	if bookcase_hook.is_valid():
		bookcase_hook.call(parent, x0, x1, z, floor_y, height, depth)

func rubble(parent: Node, center: Vector3, radius: float, count: int, mat: Material, seed_value: int = 1, collide: bool = false, on_ground: bool = true) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for i in range(count):
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf()) * radius
		var p := center + Vector3(cos(a) * d, 0.0, sin(a) * d)
		if on_ground:
			p.y = gy(p.x, p.z)
		var s := Vector3(rng.randf_range(0.3, 1.1), rng.randf_range(0.2, 0.6), rng.randf_range(0.3, 0.9))
		var yaw := rng.randf() * 360.0
		var tilt := Vector3(rng.randf_range(-15, 15), yaw, rng.randf_range(-15, 15))
		var pick := rng.randi()
		if on_ground:
			# Seat on the lowest ground under the footprint so nothing hangs over a slope.
			var r := maxf(s.x, s.z) * 0.5
			p.y = minf(minf(gy(p.x + r, p.z), gy(p.x - r, p.z)), minf(gy(p.x, p.z + r), gy(p.x, p.z - r)))
		if _scan_rock(parent, pick, p, s, yaw):
			if collide and s.x > 0.8:
				collider(parent, s * 0.8, p + Vector3(0.0, s.y * 0.4, 0.0))
			continue
		box(parent, s, p + Vector3(0.0, s.y * 0.35, 0.0), mat, collide and s.x > 0.8, tilt)

## Scanned rocks for rubble (local Megascans; the box rubble stays as the fallback without them).
const RUBBLE_ROCKS := ["res://assets/megascans/sanctuary/small_granite_rock.glb", "res://assets/megascans/sanctuary/lichen_rock.glb", "res://assets/megascans/sanctuary/nordic_forest_cluster_rock_small.glb"]
static var _rocks: Array = []      # [PackedScene, AABB] per available rock
static var _rocks_ready := false

func _scan_rock(parent: Node, pick: int, pos: Vector3, size: Vector3, yaw: float) -> bool:
	if not _rocks_ready:
		_rocks_ready = true
		for path in RUBBLE_ROCKS:
			if not ResourceLoader.exists(path):
				continue
			var ps := load(path) as PackedScene
			if ps == null:
				continue
			var tmp := ps.instantiate() as Node3D
			var box_a := AABB()
			var first := true
			for mi in tmp.find_children("*", "MeshInstance3D", true, false):
				var m3 := mi as MeshInstance3D
				var ab := m3.transform * m3.get_aabb()
				box_a = ab if first else box_a.merge(ab)
				first = false
			tmp.free()
			if not first and box_a.size.length() > 0.01:
				_rocks.append([ps, box_a])
	if _rocks.is_empty() or rough_off:
		return false
	var e: Array = _rocks[pick % _rocks.size()]
	var ab: AABB = e[1]
	var inst := (e[0] as PackedScene).instantiate() as Node3D
	var k := maxf(size.x, size.z) / maxf(maxf(ab.size.x, ab.size.z), 0.01)
	var ky := clampf(size.y * 1.6 / maxf(ab.size.y * k, 0.01), 0.6, 1.4)
	inst.scale = Vector3(k, k * ky, k)
	inst.rotation_degrees.y = yaw
	# Sink a quarter of its height so it sits in the snow rather than on it.
	inst.position = pos - Vector3(0.0, ab.position.y * k * ky + ab.size.y * k * ky * 0.25, 0.0)
	parent.add_child(inst)
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if maxf(size.x, size.z) < 0.6 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return true

## A low crumbling heap that blocks passage (collision) and reads as collapse.
func rockfall(parent: Node, center: Vector3, width: float, height: float, depth: float, yaw_deg: float, mat: Material, seed_value: int = 3) -> void:
	var holder := Node3D.new()
	holder.position = center
	holder.rotation_degrees.y = yaw_deg
	parent.add_child(holder)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	collider(holder, Vector3(width, height, depth), Vector3(0.0, height * 0.5, 0.0))
	for i in range(int(width * depth * 0.5) + 6):
		var p := Vector3(rng.randf_range(-width * 0.5, width * 0.5), 0.0, rng.randf_range(-depth * 0.5, depth * 0.5))
		var edge := 1.0 - absf(p.z) / (depth * 0.5)
		var s := Vector3(rng.randf_range(0.7, 1.8), rng.randf_range(0.6, 1.4), rng.randf_range(0.7, 1.6))
		p.y = rng.randf_range(0.0, height * edge)
		var rot := Vector3(rng.randf_range(-25, 25), rng.randf() * 360.0, rng.randf_range(-25, 25))
		# Scanned rocks, bigger and settled lower so the heap reads as one mass, not hovering cubes.
		if _scan_rock(holder, rng.randi(), Vector3(p.x, p.y * 0.6, p.z), s * 1.35, rot.y):
			continue
		box(holder, s, p, mat, false, rot)

## Text sign readable through the ASCII pass: big Label3D with an outline, billboard off.
## Carved inscription: a recessed dark stone panel with pale incised letters on its face.
## The text belongs to the architecture (no floating labels). `yaw_deg` turns the readable face
## (+Z of the panel) toward the reader. Returns the Label3D.
func inscription(parent: Node, pos: Vector3, yaw_deg: float, text: String, panel: Vector2, size_px: int = 48, color: Color = Color("#f0dcae"), panel_mat: Material = null, depth: float = 0.18) -> Label3D:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation_degrees.y = yaw_deg
	parent.add_child(holder)
	box(holder, Vector3(panel.x, panel.y, depth), Vector3.ZERO, panel_mat if panel_mat != null else m("archive_dark"), false)
	box(holder, Vector3(panel.x + 0.24, 0.12, depth + 0.08), Vector3(0.0, panel.y * 0.5 + 0.06, 0.0), m("granite_pale"), false)
	box(holder, Vector3(panel.x + 0.24, 0.12, depth + 0.08), Vector3(0.0, -panel.y * 0.5 - 0.06, 0.0), m("granite_pale"), false)
	var l := Label3D.new()
	l.text = text
	l.font_size = size_px
	l.pixel_size = 0.006
	l.modulate = color
	l.outline_size = 0
	l.position = Vector3(0.0, 0.0, depth * 0.5 + 0.012)
	l.shaded = false
	l.double_sided = false
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.line_spacing = 6.0
	holder.add_child(l)
	return l

func sign_text(parent: Node, pos: Vector3, yaw_deg: float, text: String, size_px: int = 64, color: Color = Color("#d8cdb4")) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size_px
	l.pixel_size = 0.006
	l.modulate = color
	l.outline_size = 10
	l.outline_modulate = Color(0.0, 0.0, 0.0, 0.85)
	l.position = pos
	l.rotation_degrees.y = yaw_deg
	l.shaded = false
	l.double_sided = true
	parent.add_child(l)
	return l

## A soft drift of snow: a flattened sphere sunk into the ground.
func snow_drift(parent: Node, pos: Vector3, size: Vector3, yaw: float = 0.0) -> MeshInstance3D:
	var d := sphere(parent, 1.0, pos, m("snow"), size)
	d.rotation_degrees.y = yaw
	d.visible = not InteriorArt.on() and (not GoldenLook.on() or pos.z < GoldenLook.SNOW_EDGE)   # snow lies only in the pass
	return d

## A ground-mist sheet: a large faint unshaded quad hovering just above the ground.
## Ground mist: three thin drifting layers (assets/shaders/ground_mist.gdshader) instead of one
## flat tinted plane, so the mist is patchy, moves with the wind and has no hard edges.
const MIST_SHADER := preload("res://assets/shaders/ground_mist.gdshader")
func mist_sheet(parent: Node, pos: Vector3, size: Vector2, alpha: float = 0.08, color: Color = Color("#b8c8dc")) -> MeshInstance3D:
	var first: MeshInstance3D = null
	for layer in range(3):
		var mi := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = size * (1.0 + 0.12 * layer)
		mi.mesh = pm
		var mat := ShaderMaterial.new()
		mat.shader = MIST_SHADER
		mat.set_shader_parameter("tint", Color(color.r, color.g, color.b, 1.0))
		mat.set_shader_parameter("density", alpha * (1.0 - 0.25 * layer))
		mat.set_shader_parameter("scale", 0.05 - 0.01 * layer)
		mat.set_shader_parameter("layer_seed", float(layer) + pos.x * 0.01)
		mat.set_shader_parameter("wind", Vector2(0.6, 0.25).rotated(0.4 * layer))
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = pos + Vector3(0.0, 0.45 * layer, 0.0)
		parent.add_child(mi)
		if first == null:
			first = mi
	return first

## Region pass 5: river and dam ice. Cloudy blue-white with darker clear patches, a crack network
## in the normal, glossy but not mirror-like; world-space triplanar so ribbons never stretch.
func _ice_material() -> StandardMaterial3D:
	var mt := StandardMaterial3D.new()
	var nz := FastNoiseLite.new()
	nz.frequency = 0.035
	nz.fractal_octaves = 4
	var alb := NoiseTexture2D.new()
	alb.noise = nz
	alb.seamless = true
	alb.width = 512
	alb.height = 512
	var grad := Gradient.new()
	grad.set_color(0, Color("#5f7f96"))
	grad.set_color(1, Color("#dfeaf2"))
	alb.color_ramp = grad
	mt.albedo_texture = alb
	var cn := FastNoiseLite.new()
	cn.noise_type = FastNoiseLite.TYPE_CELLULAR
	cn.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	cn.frequency = 0.06
	var nrm := NoiseTexture2D.new()
	nrm.noise = cn
	nrm.seamless = true
	nrm.as_normal_map = true
	nrm.bump_strength = 6.0
	nrm.width = 512
	nrm.height = 512
	mt.normal_enabled = true
	mt.normal_texture = nrm
	mt.normal_scale = 0.6
	mt.roughness = 0.22
	mt.metallic_specular = 0.7
	mt.uv1_triplanar = true
	mt.uv1_world_triplanar = true
	mt.uv1_scale = Vector3(0.08, 0.08, 0.08)
	mt.emission_enabled = true
	mt.emission = Color("#1c3448")
	mt.emission_energy_multiplier = 0.15
	return mt
