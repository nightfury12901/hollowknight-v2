extends RefCounted
## Vareth in the painted look (2026-12 finish pass): forest-stone, bark and leaf palettes shared with
## the Sanctuary's painted shaders, modelled undergrowth, and helpers that place the sculpted forest
## kit (tools/blender/build_vareth_overhaul.py). `--legacy-look` keeps the scanned materials.

const GoldenLook := preload("res://scripts/visual/golden_look.gd")
const Court := preload("res://scripts/world/sanctuary/courtyard_art.gd")
const DIR := "res://assets/environment/vareth/overhaul/"

## The soft sculpted buildings, and the cut stone and timber that now stand in their frames, on their colliders
## (tools/blender/build_vareth_city.py): [piece, scale]. `--old-vareth` brings the first ones back.
const CITY := "res://assets/environment/vareth/city/"
const CUT := {"vk_aqueduct": ["vc_aqueduct", 1.0], "vk_great_arch": ["vc_great_arch", 1.0], "vk_great_arch_broken": ["vc_great_arch_broken", 1.0], "vk_arcade": ["vc_arcade", 1.0],
	"vk_arcade_broken": ["vc_arcade_broken", 1.0], "vk_terrace": ["vc_terrace", 1.0], "vk_terrace_open": ["vc_terrace_open", 1.0], "vk_grand_steps": ["vc_steps", 1.0], "vk_bridge": ["vc_bridge", 1.0],
	"vk_spire": ["vc_spire", 1.0], "vk_temple": ["vc_temple", 1.0], "vk_column": ["vc_column", 1.0], "vk_wall_face": ["vc_wall_face", 1.0], "hc_ruin_arch": ["vc_gate", 1.0],
	"rl_wheelhouse": ["vc_wheelhouse", 1.0], "rl_moot": ["vc_moot", 0.92], "rl_lodge": ["vc_lodge", 1.0], "rl_watch": ["vc_watch", 0.92], "rl_gatetower": ["vc_gatetower", 1.0], "rl_tollpost": ["vc_tollpost", 1.0]}
## Pieces placed by vkit.arch(): the old mesh stays as the collider, unseen.
const CUT_ARCH := {"herbalist_hut": ["vc_house_a", 1.0], "workshop": ["vc_house_b", 0.95], "storehouse": ["vc_store", 1.0], "vr_cottage": ["vc_house_c", 1.12], "palisade_segment": ["vc_wallseg", 1.0],
	"market_stall": ["vc_stall", 1.0], "vr_hearth_gate": ["vc_hgate", 1.0], "vr_junction_tower": ["vc_junction", 1.0]}
const SLOT := {"ae_lime": "vc_stone", "ae_dark": "vc_void", "ae_glass": "vc_window", "ae_lapis": "vc_slate", "ae_cloth": "vc_banner", "ae_gold": "vc_bronze", "ae_wood": "vc_timber",
	"ae_paper": "vc_plaster", "ae_crag": "vc_awning", "ae_leaf": "vc_ivy"}
static var _cut := -1

static func cut() -> bool:
	if _cut < 0:
		_cut = 1 if on() and ResourceLoader.exists(CITY + "vc_temple.glb") and not OS.get_cmdline_user_args().has("--old-vareth") else 0
	return _cut == 1

static func _paint(base: String, warm: String, cool: String, edge: String, deep: String, moss: float, grain: float, more := {}) -> ShaderMaterial:
	var p := {"moss_a": Color("#28401c"), "moss_b": Color("#66783a"), "lichen": 0.35}
	p.merge(more, true)
	return load("res://scripts/world/aetherion/aetherion_art.gd")._paint(base, warm, cool, edge, deep, moss, grain, p)

## A cut-stone piece. shadow = false for far scenery.
static func city(parent: Node, kind: String, pos: Vector3, yaw := 0.0, s := 1.0, vis := 0.0, shadow := true) -> Node3D:
	var path := CITY + kind + ".glb"
	if not _scenes.has(path):
		_scenes[path] = load(path) if ResourceLoader.exists(path) else null
	if _scenes[path] == null:
		push_warning("Vareth city piece missing: " + kind)
		return null
	var inst := (_scenes[path] as PackedScene).instantiate() as Node3D
	for n in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var sm := mi.mesh.surface_get_material(i)
			if sm != null:
				mi.set_surface_override_material(i, mat(SLOT.get(sm.resource_name, sm.resource_name)))
		if vis > 0.0:
			mi.visibility_range_end = vis
			mi.visibility_range_end_margin = vis * 0.1
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		if not shadow:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	inst.position = pos
	inst.rotation_degrees.y = yaw
	inst.scale = Vector3.ONE * s
	inst.set_meta("cut", true)
	parent.add_child(inst)
	return inst

static var _mats := {}
static var _scenes := {}

static func on() -> bool:
	return GoldenLook.on()

# ================================================================== materials
static func _wall(base: String, warm: String, cool: String, moss: float, course := Vector3(0.95, 0.42, 0.42)) -> ShaderMaterial:
	if cut():
		return _paint(base, warm, cool, "#bdb69c", "#22251f", moss * 0.6, 0.6, {"plain": 1.0, "course": course, "bed_mix": 0.4, "grain_mix": 0.34})
	return Court._stone({"base": Color(base), "warm": Color(warm), "cool": Color(cool), "moss": moss, "plain": 1.0, "course": course,
		"moss_a": Color("#2c4a1c"), "moss_b": Color("#66823a"), "edge_col": Color("#d6d0b0"), "deep_col": Color("#2c2f26")})

## Kit pieces with painted vertex data (vk_* names) and the shared hc_* ones, in forest colours.
static func mat(id: String) -> Material:
	if _mats.has(id):
		return _mats[id]
	var green := {"moss_a": Color("#2c4a1c"), "moss_b": Color("#6f8a3c"), "edge_col": Color("#ddd6b8"), "deep_col": Color("#2a2e26")}
	var m: Material
	if cut() and id in ["vk_stone", "hc_ivory"]:
		m = _paint("#7a766a", "#8f8468", "#565f5d", "#c4bca4", "#23261f", 0.55, 0.7, {"bed_mix": 0.4, "grain_mix": 0.34})
		_mats[id] = Court.skinned(id, m)
		return m
	match id:
		"vc_stone": m = _paint("#7a766a", "#8f8468", "#565f5d", "#c6bea6", "#23261f", 0.42, 0.7, {"course": Vector3(1.05, 0.5, 0.5), "bed_mix": 0.38, "grain_mix": 0.34})
		"vc_timber": m = _paint("#59422e", "#6e5236", "#3f362d", "#a07e56", "#1c140e", 0.1, 0.8, {"bed_mix": 0.0, "lichen": 0.1})
		"vc_root": m = _paint("#77624a", "#8d7354", "#544a3b", "#bba481", "#2b2118", 0.4, 0.9, {"bed_mix": 0.3, "lichen": 0.2, "grain_mix": 0.5})
		"vc_plaster": m = _paint("#978b72", "#a89772", "#726f63", "#c9bc9a", "#3d3527", 0.12, 0.6, {"bed_mix": 0.3, "lichen": 0.2})
		"vc_slate": m = _paint("#4b5150", "#5c5a4d", "#39423f", "#868a7c", "#141715", 0.4, 0.7, {"bed_mix": 0.3})
		"vc_banner": m = _paint("#27396e", "#31457c", "#1c2950", "#6c7fb4", "#0d142c", -0.6, 0.4, {"bed_mix": 0.0, "lichen": 0.0})
		"vc_awning": m = _paint("#9a5a30", "#ad6c3a", "#774a2e", "#c9945c", "#3a180c", -0.6, 0.35, {"bed_mix": 0.0, "lichen": 0.0})
		"vc_bronze": m = Court._metal("#7d683e", 0.55, 0.8)
		"vc_window": m = load("res://scripts/world/aetherion/aetherion_art.gd")._glow("#e8923c", 1.0, 0.5)
		"vc_void": m = Court._metal("#0b0d0c", 0.95, 0.0)
		"vc_ivy": m = Court._leaf("#10240f", "#2f5a24", "#7d9c42", "#4c7420", 0.03)
		"vk_stone", "hc_ivory": m = Court._stone(green.merged({"base": Color("#87836a"), "warm": Color("#a3946a"), "cool": Color("#5a665a"), "moss": 0.74, "grain": 0.7}))
		"vk_dark", "hc_dark": m = Court._stone(green.merged({"base": Color("#6c7060"), "warm": Color("#7d7657"), "cool": Color("#525c54"), "moss": 0.6}))
		"vk_root": m = Court._stone(green.merged({"base": Color("#554430"), "warm": Color("#6d5538"), "cool": Color("#3d3a2e"), "edge_col": Color("#b79c72"), "deep_col": Color("#2a2018"), "moss": 0.62, "grain": 0.9}, true))
		"vk_root_pale": m = Court._stone(green.merged({"base": Color("#9c8a6c"), "warm": Color("#b8a27a"), "cool": Color("#6e6a58"), "edge_col": Color("#d8c8a0"), "deep_col": Color("#352c20"), "moss": 0.3, "grain": 0.8}, true))
		"vk_roof": m = Court._stone({"base": Color("#5b5a34"), "warm": Color("#76683a"), "cool": Color("#3f4c2c"), "edge_col": Color("#a8a05c"), "deep_col": Color("#23200f"), "moss": 0.8, "grain": 0.9, "moss_a": Color("#2f5420"), "moss_b": Color("#79963e")})
		"vk_bark": m = Court._stone(green.merged({"base": Color("#6f5a42"), "warm": Color("#866a48"), "cool": Color("#4d4a3c"), "edge_col": Color("#ab906a"), "deep_col": Color("#2a211a"), "moss": 0.6, "grain": 0.8}, true))
		"vk_wood": m = Court._stone({"base": Color("#80603f"), "warm": Color("#9a7449"), "cool": Color("#5d4a38"), "edge_col": Color("#c39c68"), "deep_col": Color("#33241a"), "moss": 0.08, "grain": 0.3})
		"vk_plaster": m = Court._stone({"base": Color("#cbb78e"), "warm": Color("#d9c08e"), "cool": Color("#a3977c"), "edge_col": Color("#e6d6ae"), "deep_col": Color("#6a563c"), "moss": 0.12, "grain": 0.25})
		"vk_thatch": m = Court._stone({"base": Color("#8c7844"), "warm": Color("#a58c4c"), "cool": Color("#5f6238"), "edge_col": Color("#c2a964"), "deep_col": Color("#3a3018"), "moss": 0.55, "grain": 0.9, "moss_a": Color("#3a5a22"), "moss_b": Color("#7c9440")})
		"vk_leaf": m = Court._leaf("#1b3a1a", "#3f7a2c", "#a4bd4c", "#7a9c26", 0.07)
		"vk_leaf_gold": m = Court._leaf("#4a4a16", "#a08c28", "#f0cf5a", "#c0982a", 0.07)
		"hc_ivy": m = Court._leaf("#16321a", "#3c7432", "#8fb54a", "#5a8a24", 0.03)
		"vk_grass": m = Court._leaf("#1e3c18", "#447a2a", "#a6bd4e", "#64902a", 0.12, 0.85)
		"vk_fern": m = Court._leaf("#1a4020", "#3a7a34", "#96bc52", "#62982c", 0.06, 0.45)
		"petal_violet": m = Court._leaf("#3f6a30", "#a873c4", "#e3b8ea", "#8a50a8", 0.09, 0.4)
		"petal_pale": m = Court._leaf("#3f6a30", "#e8e6cc", "#fffbe8", "#c0c48a", 0.09, 0.5)
		"petal_ember": m = Court._leaf("#3f6a30", "#e08a34", "#ffc95e", "#c06a18", 0.09, 0.5)
		"vk_corrupt":
			m = Court._stone({"base": Color("#2b2430"), "warm": Color("#3a2c34"), "cool": Color("#1c1a22"), "edge_col": Color("#6a5570"), "deep_col": Color("#0c0a10"), "moss": -0.4, "grain": 0.8})
		"hc_rock": m = Court._stone(green.merged({"base": Color("#8c8a76"), "warm": Color("#a39a78"), "cool": Color("#626c62"), "moss": 0.78, "grain": 0.8, "grain_tile": 2.4}))
		_: m = Court.mat(id)
	_mats[id] = Court.skinned(id, m)
	return m

## Scanned scatter that clashed with the painted look, exchanged for kit pieces: [] drops it.
static func swap(path: String, xf: Transform3D) -> Array:
	if path.contains("lady_fern"):
		return []   # near-black scan; undergrowth() grows ferns
	if path.contains("mossy_rock_formation") or path.contains("lichen_rock"):
		var i := absi(int(xf.origin.x * 7.0 + xf.origin.z * 3.0)) % 4
		var f := 0.75 if path.contains("mossy") else 0.32
		return [Court.DIR + "hc_rock_%d.glb" % i, Transform3D(xf.basis * f, xf.origin + Vector3(0, 0.1, 0))]
	if path.ends_with("trees/root_arch.glb") and has("vk_root_arch"):
		return [DIR + "vk_root_arch.glb", Transform3D(xf.basis * 0.72, xf.origin)]
	return [path, xf]

static func materials(v) -> void:
	for id in ["hc_rock", "hc_ivory", "hc_ivy", "vk_root", "vk_stone", "vk_leaf", "vk_bark"]:
		v.mats[id] = mat(id)
	var civic := _wall("#8f8b70", "#a5976c", "#626d5e", 0.62)
	var slate := _wall("#686b5c", "#7a7458", "#4f5850", 0.5, Vector3(1.1, 0.46, 0.35))
	var wet := _wall("#737260", "#867c5c", "#4d574f", 0.48, Vector3(1.05, 0.45, 0.4))
	var pave := _wall("#8d8a72", "#a0946e", "#66705f", 0.5, Vector3.ZERO)
	var table := {"granite": _wall("#8a8872", "#9c9270", "#636d60", 0.5), "granite_pale": civic, "granite_dark": slate, "paving": pave,
		"rubble": _wall("#7a7862", "#8c8260", "#5a6252", 0.7, Vector3.ZERO), "archive": _wall("#a08c68", "#b49c6c", "#78705a", 0.18),
		"archive_dark": _wall("#6a5c46", "#7c6a4a", "#504a3e", 0.1)}
	for key in table:
		v.kit.mats[key] = table[key]
	v.mats["civic"] = civic
	v.mats["v_civic"] = civic
	v.mats["slate"] = slate
	v.mats["v_slate"] = slate
	v.mats["wet_stone"] = wet
	var bark := func(id: String, a: String, b: String, moss: String, amt: float) -> void:
		var sm := v.mats[id] as ShaderMaterial
		if sm != null:
			sm.set_shader_parameter("bark_a", Color(a))
			sm.set_shader_parameter("bark_b", Color(b))
			sm.set_shader_parameter("moss", Color(moss))
			sm.set_shader_parameter("moss_amount", amt)
	bark.call("v_bark", "#80694c", "#56442f", "#4d6a28", 0.42)
	bark.call("v_bark_uv", "#7d674b", "#4c3b2a", "#4d6a28", 0.42)
	bark.call("timber", "#97754c", "#5d442c", "#5a6c30", 0.06)
	bark.call("timber_dark", "#6d5238", "#402d1f", "#4a5a28", 0.06)
	bark.call("shingle", "#7f6a48", "#4a3c2a", "#56702c", 0.5)
	bark.call("thatch", "#b09654", "#6a5630", "#64803a", 0.36)
	# Living wood wears real bark: the sculpted trunks and roots take the forest's bark shader.
	var living := func(id: String, a: String, b: String, amt: float) -> void:
		var sm := v.mats["v_bark"] as ShaderMaterial
		if sm == null:
			return
		var d := sm.duplicate() as ShaderMaterial
		d.set_shader_parameter("bark_a", Color(a))
		d.set_shader_parameter("bark_b", Color(b))
		d.set_shader_parameter("moss_amount", amt)
		_mats[id] = d
		v.mats[id] = d
	var plank := (v.mats["timber"] as ShaderMaterial).duplicate() as ShaderMaterial
	plank.set_shader_parameter("bark_a", Color("#86663f"))
	plank.set_shader_parameter("bark_b", Color("#4a3522"))
	plank.set_shader_parameter("moss_amount", 0.12)
	_mats["vk_wood"] = plank
	living.call("vk_bark", "#7a6247", "#3f3022", 0.5)
	living.call("vk_root", "#7d684c", "#463626", 0.45)
	living.call("vk_root_pale", "#b7a37f", "#6d5c45", 0.26)
	var leaf := func(id: String, a: String, b: String, back: String) -> void:
		var sm := v.mats[id] as ShaderMaterial
		if sm != null:
			sm.set_shader_parameter("tint", Color(a))
			sm.set_shader_parameter("tint_b", Color(b))
			sm.set_shader_parameter("backlight", Color(back))
	leaf.call("v_leaf", "#a4c97c", "#dcd67c", "#6a8a2c")
	leaf.call("v_branchlet", "#93c468", "#d4d876", "#6f9a2c")
	leaf.call("v_branchlet_gold", "#e6d272", "#ffd070", "#a8842c")

# ================================================================== kit pieces
static func has(kind: String) -> bool:
	return on() and ResourceLoader.exists(DIR + kind + ".glb")

static func piece(parent: Node, kind: String, pos: Vector3, yaw: float = 0.0, s: float = 1.0, vis: float = 0.0) -> Node3D:
	if cut() and CUT.has(kind):
		return city(parent, CUT[kind][0], pos, yaw, s * float(CUT[kind][1]), vis)
	var path := DIR + kind + ".glb" if ResourceLoader.exists(DIR + kind + ".glb") else Court.DIR + kind + ".glb"
	if not on() or not ResourceLoader.exists(path):
		return null
	if not _scenes.has(path):
		_scenes[path] = load(path)
	var inst := (_scenes[path] as PackedScene).instantiate() as Node3D
	for n in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var leafy := false
		for i in mi.mesh.get_surface_count():
			var sm := mi.mesh.surface_get_material(i)
			var id := String(sm.resource_name) if sm != null else ""
			if id.begins_with("hc_") or id.begins_with("vk_"):
				mi.set_surface_override_material(i, mat(id))
				leafy = leafy or id.contains("leaf") or id.contains("ivy")
		if vis > 0.0:
			mi.visibility_range_end = vis
			mi.visibility_range_end_margin = vis * 0.1
		if leafy:
			mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	inst.position = pos
	inst.rotation_degrees.y = yaw
	inst.scale = Vector3.ONE * s
	parent.add_child(inst)
	return inst

# ================================================================== undergrowth
static func _blade(st: SurfaceTool, pts: Array, half: Array, side: Vector3, n: Vector3, hue: float) -> void:
	for i in range(pts.size() - 1):
		var k0 := float(i) / (pts.size() - 1)
		var k1 := float(i + 1) / (pts.size() - 1)
		var q := [pts[i] - side * half[i], pts[i] + side * half[i], pts[i + 1] + side * half[i + 1], pts[i + 1] - side * half[i + 1]]
		var c0 := Color(lerpf(0.35, 1.0, k0), hue, k0)
		var c1 := Color(lerpf(0.35, 1.0, k1), hue, k1)
		var c := [c0, c0, c1, c1]
		for j in [0, 1, 2, 0, 2, 3]:
			st.set_normal(n)
			st.set_color(c[j])
			st.add_vertex(q[j])

static func _grass_mesh(rng: RandomNumberGenerator, blades: int, h: float, spread: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(blades):
		var a := rng.randf() * TAU
		var d := Vector3(cos(a), 0.0, sin(a))
		var b := d * rng.randf() * spread
		var hh := h * rng.randf_range(0.6, 1.15)
		var lean := d * rng.randf_range(0.1, 0.5) * h
		_blade(st, [b, b + lean * 0.35 + Vector3.UP * hh * 0.6, b + lean + Vector3.UP * hh], [0.02, 0.016, 0.0], Vector3(-d.z, 0.0, d.x), (d + Vector3.UP * 0.7).normalized(), rng.randf())
	return st.commit()

## A fern: arching fronds, each a spine with paired leaflets narrowing to the tip.
static func _fern_mesh(rng: RandomNumberGenerator, fronds: int, length: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for f in range(fronds):
		var a := TAU * (f + rng.randf_range(-0.3, 0.3)) / fronds
		var d := Vector3(cos(a), 0.0, sin(a))
		var side := Vector3(-d.z, 0.0, d.x)
		var ln := length * rng.randf_range(0.75, 1.15)
		var hue := rng.randf()
		var prev := Vector3.ZERO
		var segs := 7
		for i in range(1, segs + 1):
			var t := float(i) / segs
			var p := d * ln * t * 0.85 + Vector3.UP * ln * (0.95 * t - 0.85 * t * t)
			var w := ln * 0.24 * sin(PI * clampf(t * 0.93 + 0.07, 0.0, 1.0))
			for s: float in [-1.0, 1.0]:
				var tip := p + side * s * w + d * w * 0.45 - Vector3.UP * w * 0.25
				var c0 := Color(0.4 + 0.4 * t, hue, t * 0.6)
				var c1 := Color(1.0, hue, t)
				var n := (Vector3.UP + side * s * 0.35 + d * 0.3).normalized()
				for q in [[prev, c0], [p, c0], [tip, c1]]:
					st.set_normal(n)
					st.set_color(q[1])
					st.add_vertex(q[0])
			prev = p
	return st.commit()

## Foxglove-like spires: a stem with bells down one side over a rosette.
static func _spire_mesh(rng: RandomNumberGenerator, n_stems: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in range(n_stems):
		var a := rng.randf() * TAU
		var b := Vector3(cos(a), 0.0, sin(a)) * rng.randf() * 0.25
		var h := rng.randf_range(0.6, 1.05)
		var hue := rng.randf()
		for v in [b - Vector3(0.012, 0, 0), b + Vector3(0.012, 0, 0), b + Vector3(0.03, h, 0.0)]:
			st.set_normal(Vector3.UP)
			st.set_color(Color(0.2, 0.0, v.y))
			st.add_vertex(v)
		for i in range(9):
			var t := 0.35 + 0.65 * float(i) / 9.0
			var ba := a + i * 2.1
			var o := Vector3(cos(ba), -0.45, sin(ba))
			var p := b + Vector3(0.03 * t, h * t, 0.0)
			var sz := 0.085 * (1.25 - t)
			var u := Vector3(-sin(ba), 0.0, cos(ba))
			for q in [[p, 0.7], [p + o * sz * 1.5 + u * sz * 0.6, 1.0], [p + o * sz * 1.5 - u * sz * 0.6, 1.0]]:
				st.set_normal((o + Vector3.UP).normalized())
				st.set_color(Color(q[1], hue, t))
				st.add_vertex(q[0])
	return st.commit()

static func undergrowth(v, region: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9021
	var t = v.terrain
	var holder := Node3D.new()
	holder.name = "VarethUndergrowth"
	region.add_child(holder)
	var nz := FastNoiseLite.new()
	nz.seed = 77
	nz.frequency = 0.045
	var sets := [
		{"m": "vk_grass", "mesh": [_grass_mesh(rng, 13, 0.42, 0.3), _grass_mesh(rng, 11, 0.3, 0.34)], "smin": 0.8, "smax": 1.5, "vis": 48.0},
		{"m": "vk_fern", "mesh": [_fern_mesh(rng, 8, 0.75), _fern_mesh(rng, 7, 1.05)], "smin": 0.7, "smax": 1.4, "vis": 62.0},
		{"m": "petal_violet", "mesh": [_spire_mesh(rng, 5)], "smin": 0.8, "smax": 1.3, "vis": 45.0},
		{"m": "petal_pale", "mesh": [_spire_mesh(rng, 4)], "smin": 0.4, "smax": 0.7, "vis": 40.0},
		{"m": "petal_ember", "mesh": [_spire_mesh(rng, 4)], "smin": 0.35, "smax": 0.65, "vis": 40.0},
	]
	var buckets := {}
	var cell := 14.0
	var step := 1.05
	var x: float = t.X0 + 8.0
	var total := 0
	while x < t.X1 - 2.0:
		var z: float = t.Z0 + 8.0
		while z < t.Z1 - 8.0:
			var px := x + rng.randf_range(-0.6, 0.6)
			var pz := z + rng.randf_range(-0.6, 0.6)
			z += step
			var d := nz.get_noise_2d(px, pz)
			if d < -0.22 or rng.randf() > 0.55 + d:
				continue
			if not t.contains(px, pz):
				continue
			var y: float = t.height_at(px, pz)
			if y < -9.0 or absf(t.height_at(px + 1.0, pz) - y) + absf(t.height_at(px, pz + 1.0) - y) > 1.1:
				continue
			if v._on_road(px, pz, 2.2 + rng.randf() * 1.2) or v._in_water(px, pz):
				continue
			# Settled ground stays trodden: only sparse tufts where features are cleared.
			if not v.is_clear(px, pz, 0.0) and rng.randf() < (0.15 if Vector2(px + 415.0, pz + 120.0).length() < 26.0 or px < -330.0 and pz > 48.0 else 0.55):
				continue
			var corrupt: float = v.corruption_at(px, pz)
			if rng.randf() < corrupt * 1.3:
				continue
			var pick := 0
			var r := rng.randf()
			if r < 0.36:
				pick = 1
			elif r < 0.42 and d > 0.12:
				pick = 2
			elif r < 0.46 and d > 0.0:
				pick = 3
			elif r < 0.48 and d > 0.05:
				pick = 4
			var info: Dictionary = sets[pick]
			var key := [pick, rng.randi() % (info["mesh"] as Array).size(), floori(px / cell), floori(pz / cell)]
			if not buckets.has(key):
				buckets[key] = []
			var s := rng.randf_range(info["smin"], info["smax"])
			buckets[key].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.85, 1.2), s)), Vector3(px, y - 0.03, pz)))
			total += 1
		x += step
	for key in buckets:
		var info: Dictionary = sets[key[0]]
		var xf: Array = buckets[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = info["mesh"][key[1]]
		mm.instance_count = xf.size()
		for i in range(xf.size()):
			mm.set_instance_transform(i, xf[i])
		mm.visible_instance_count = int(xf.size() * GoldenLook.density())
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = mat(info["m"])
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		mi.visibility_range_end = info["vis"]
		mi.visibility_range_end_margin = 6.0
		mi.add_to_group("density_scaled")
		holder.add_child(mi)
	print("VARETH_UNDERGROWTH ", total, " batches=", buckets.size())
