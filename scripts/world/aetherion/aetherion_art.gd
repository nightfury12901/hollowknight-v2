extends RefCounted
## Aetherion's materials, sculpted pieces (tools/blender/build_aetherion_kit.py) and building helpers.
## Yaw follows the camera: a piece at yaw 0 faces north (-Z), 90 west, 180 south, 270 east.

const Props := preload("res://scripts/world/props.gd")
const Court := preload("res://scripts/world/sanctuary/courtyard_art.gd")
const Interior := preload("res://scripts/world/interior_art.gd")
const DIR := "res://assets/environments/aetherion/"
const SURF := "res://assets/megascans/surfaces/"
const NAVY := ["#23356e", "#0d1430", "#e2ac52"]
const CRIMSON := ["#7c1f26", "#330a12", "#dda24c"]

## Box colliders per piece [size, centre] in the piece's own space (metres, unscaled).
const SOLID := {
	"ae_column": [[Vector3(1.2, 8.0, 1.2), Vector3(0, 4, 0)]],
	"ae_column_b": [[Vector3(1.3, 4.2, 1.3), Vector3(0, 2.1, 0)]],
	"ae_bay_arch": [[Vector3(1.05, 9, 1.4), Vector3(-2.52, 4.5, 0)], [Vector3(1.05, 9, 1.4), Vector3(2.52, 4.5, 0)], [Vector3(6, 2.4, 1.4), Vector3(0, 7.8, 0)]],
	"ae_bay_door": [[Vector3(1.7, 9, 1.4), Vector3(-2.2, 4.5, 0)], [Vector3(1.7, 9, 1.4), Vector3(2.2, 4.5, 0)], [Vector3(6, 4.4, 1.4), Vector3(0, 6.8, 0)]],
	"ae_bay_window": [[Vector3(6, 9, 1.3), Vector3(0, 4.5, 0)]],
	"ae_bay_blind": [[Vector3(6, 9, 1.3), Vector3(0, 4.5, 0)]],
	"ae_tower": [[Vector3(8.4, 30, 8.4), Vector3(0, 14, 0)]],
	"ae_tower_b": [[Vector3(8.4, 14, 8.4), Vector3(0, 6, 0)]],
	"ae_turret": [[Vector3(2.4, 7, 2.4), Vector3(0, 3.5, 0)]],
	"ae_rotunda": [[Vector3(20.6, 16, 9), Vector3(0, 7, 0)], [Vector3(9, 16, 20.6), Vector3(0, 7, 0)], [Vector3(16.4, 16, 16.4), Vector3(0, 7, 0)]],
	"ae_house_a": [[Vector3(9.4, 13, 7.8), Vector3(0, 5, 0)]], "ae_house_b": [[Vector3(10.6, 10.4, 8.6), Vector3(0, 3.2, 0)]],
	"ae_house_c": [[Vector3(7.8, 13, 7.8), Vector3(0, 5, 0)]], "ae_house_d": [[Vector3(12.2, 10, 7.4), Vector3(0, 3.5, 0)]],
	"ae_house_r": [[Vector3(9.8, 9, 8.2), Vector3(0, 3, 0)]], "ae_house_s": [[Vector3(7.0, 9, 6.6), Vector3(0, 3, 0)]],
	"ae_statue": [[Vector3(4.4, 11, 3.8), Vector3(0, 5.5, 0)]], "ae_statue_r": [[Vector3(4.4, 11, 3.8), Vector3(0, 5.5, 0)]],
	"ae_statue_b": [[Vector3(4.4, 7, 3.8), Vector3(0, 3.5, 0)]], "ae_fallen_head": [[Vector3(2.4, 2, 2.4), Vector3(0, .9, 0)]],
	"ae_colossus": [[Vector3(3.6, 8.6, 3.2), Vector3(0, 4.3, 0)]],
	"ae_bearer": [[Vector3(4.6, 7, 3.8), Vector3(0, 3.5, 0)]], "ae_plinth": [[Vector3(6.2, 6.5, 6.2), Vector3(0, 1.7, 0)]],
	"ae_gate": [[Vector3(9.4, 28, 7), Vector3(-10.9, 12, 0)], [Vector3(9.4, 28, 7), Vector3(10.9, 12, 0)], [Vector3(13, 7, 5), Vector3(0, 18.6, 0)]],
	"ae_facade": [[Vector3(13.6, 28, 4.6), Vector3(-10.4, 12, 0)], [Vector3(13.6, 28, 4.6), Vector3(10.4, 12, 0)], [Vector3(8, 16, 4), Vector3(0, 19, 0)]],
	"ae_rib": [[Vector3(4.2, 18, 5.6), Vector3(0, 8, 0)]], "ae_anchor": [[Vector3(4.2, 5, 4.2), Vector3(0, .8, 0)]],
	"ae_headframe": [[Vector3(2.4, 13, 2.4), Vector3(4.2, 6, 4.2)], [Vector3(2.4, 13, 2.4), Vector3(-4.2, 6, 4.2)], [Vector3(2.4, 13, 2.4), Vector3(4.2, 6, -4.2)], [Vector3(2.4, 13, 2.4), Vector3(-4.2, 6, -4.2)]],
	"ae_fountain": [[Vector3(6.6, 1.0, 6.6), Vector3(0, .4, 0)], [Vector3(1.6, 4, 1.6), Vector3(0, 2, 0)]],
	"ae_lamp": [[Vector3(1.2, 2.8, 1.2), Vector3(0, 1.4, 0)]], "ae_scope": [[Vector3(1.6, 2.6, 1.6), Vector3(0, 1.3, 0)]],
	"ae_quadrant": [[Vector3(3.8, 4.2, 1.0), Vector3(0, 2.1, 0)]], "ae_star_table": [[Vector3(2.9, 1.1, 2.9), Vector3(0, .55, 0)]],
	"ae_globe": [[Vector3(1.9, 2.6, 1.9), Vector3(0, 1.3, 0)]], "ae_dial": [[Vector3(1.9, 1.5, 1.9), Vector3(0, .75, 0)]],
	"ae_stall": [[Vector3(4.0, 1.1, 1.2), Vector3(0, .55, -.9)]], "ae_crane": [[Vector3(1.0, 5, 1.0), Vector3(0, 2.5, 0)]], "ae_urn": [[Vector3(.9, 1.4, .9), Vector3(0, .7, 0)]],
	"ae_bench": [[Vector3(2.1, .55, .6), Vector3(0, .28, 0)]], "ae_winch": [[Vector3(2.4, 1.7, 1.8), Vector3(0, .85, 0)]], "ae_weight": [[Vector3(1, 1.1, 1), Vector3(0, .55, 0)]],
	"ae_sluice": [[Vector3(1.0, 4.4, 1.6), Vector3(-2.0, .6, 0)], [Vector3(1.0, 4.4, 1.6), Vector3(2.0, .6, 0)]],
	"ae_frag_a": [[Vector3(2.4, .9, .9), Vector3(0, .4, 0)]], "ae_frag_b": [[Vector3(1.9, 1.0, 1.0), Vector3(0, .5, 0)]], "ae_frag_c": [[Vector3(2.6, 1.0, 1.0), Vector3(0, .5, 0)]],
	"ae_shard_a": [[Vector3(1.5, 1.6, 1.5), Vector3(0, .8, 0)]], "ae_shard_b": [[Vector3(2.8, 2.6, 2.8), Vector3(0, 1.3, 0)]],
	"ae_cliff_a": [[Vector3(13, 12, 6.5), Vector3(0, 5.5, 0)]], "ae_cliff_b": [[Vector3(18, 8, 8), Vector3(0, 3.5, 0)]], "ae_cliff_c": [[Vector3(8, 16, 7), Vector3(0, 8, 0)]],
	"ae_pier": [[Vector3(5.0, 12, 6.4), Vector3(0, 6, 0)]], "ae_core": [[Vector3(2.8, 7.4, 2.8), Vector3(0, -5.4, 0)]],
}

static var _mats := {}
static var _scenes := {}

var k                      # the shared Kit (boxes, colliders, lights)
var r                      # the region (interactables, records, zones)
var pieces := 0

## Another land's name for one of these materials (far_art.gd).
func named(id: String) -> String:
	return id

func _init(region, kit) -> void:
	r = region
	k = kit

# ================================================================== materials
static func _paint(base: String, warm: String, cool: String, edge: String, deep: String, moss: float, grain: float, more := {}) -> ShaderMaterial:
	var p := {"base": Color(base), "warm": Color(warm), "cool": Color(cool), "edge_col": Color(edge), "deep_col": Color(deep), "moss": moss, "grain": grain,
		"moss_a": Color("#4b5426"), "moss_b": Color("#8b8a44"), "grain_mix": 0.42}
	p.merge(more, true)
	var m := Court._stone(p)
	m.shader = load("res://assets/shaders/aeth_stone.gdshader")
	return _worn(m, "bed_alb", "bed_nrm")

## Binds the rock scan that gives cut stone its beds and pits (tools/aetherion/make_rock_tiles.py).
static func _worn(m: ShaderMaterial, alb := "worn_alb", nrm := "worn_nrm", id := "aeth_rock_b") -> ShaderMaterial:
	if scan(id, "BaseColor") != null:
		m.set_shader_parameter(alb, scan(id, "BaseColor"))
		m.set_shader_parameter(nrm, scan(id, "Normal"))
	return m

static func _glow(c: String, e: float, rough := 0.3) -> StandardMaterial3D:
	var m := Court._metal(c, rough, 0.0)
	m.emission_enabled = true
	m.emission = Color(c)
	m.emission_energy_multiplier = e
	return m

static func _surf(shader: String, params := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	if shader == "tide" and OS.get_cmdline_user_args().has("--old-water"):
		shader = "tide_old"
	if shader == "tide":
		params = params.merged({"waves": load("res://assets/textures/water/waves.png")})
	m.shader = load("res://assets/shaders/" + shader + ".gdshader")
	for id in params:
		m.set_shader_parameter(id, params[id])
	return m

static func scan(id: String, map: String) -> Texture2D:
	var p := SURF + id + "/" + id + "_" + map + ".jpg"
	return load(p) as Texture2D if ResourceLoader.exists(p) else null

static func mat(id: String) -> Material:
	if _mats.has(id):
		return _mats[id]
	if id.substr(0, 3) in ["as_", "dk_", "fb_", "hd_"]:      # the far regions' own (scripts/world/far/far_mats.gd)
		_mats[id] = load("res://scripts/world/far/far_mats.gd").make(id)
		return _mats[id]
	var m: Material
	match id:
		"ae_lime": m = _paint("#807a6e", "#948568", "#59616d", "#cbc0a7", "#17181d", 0.24, 0.9)
		"ae_cut": m = _paint("#847f74", "#94866b", "#5e6673", "#cfc5ae", "#2e323c", 0.12, 0.7, {"course": Vector3(1.25, 0.56, 0.6), "bed_mix": 0.36, "grain_mix": 0.32})
		"ae_lime_in": m = _paint("#8a8272", "#a08d6a", "#646a75", "#d4c8ac", "#1a1b21", -0.5, 0.5, {"lichen": 0.0, "bed_mix": 0.45})     # sheltered stone
		"ae_dark": m = _paint("#5a5f69", "#6b675f", "#444c59", "#a7a89f", "#1a1d23", -0.2, 0.7)
		"ae_rock": return mat("ae_crag")
		"ae_wood": m = _paint("#6f5138", "#8b6640", "#50443b", "#b99467", "#271b13", 0.0, 0.8, {"bed_mix": 0.0, "lichen": 0.0})
		"ae_cloth": m = _paint("#2c3d74", "#3a4a86", "#1f2c58", "#7f8dbd", "#0f1530", -0.6, 0.4, {"bed_mix": 0.0, "lichen": 0.0})
		"ae_paper": m = _paint("#e0cfa0", "#ecd9a4", "#bda97e", "#fbf0cc", "#7d6440", -0.6, 0.2, {"bed_mix": 0.0, "lichen": 0.0})
		"ae_lapis": m = _paint("#37598c", "#44709c", "#2b4270", "#9fb9d2", "#111a33", -0.35, 0.4, {"grain_mix": 0.6, "bed_mix": 0.2, "lichen": 0.2})
		"ae_vault": m = _paint("#26396a", "#324a80", "#1b2850", "#8fa3c8", "#0c1226", -0.6, 0.3, {"plain": 1.0, "grain_mix": 0.5, "bed_mix": 0.35, "lichen": 0.0})   # painted heaven, flaking
		"ae_gold": m = Court._metal("#d3a24c", 0.38, 0.72)
		"ae_far_gold", "ae_far_glass":      # the Observatory's crown: must read through a quarter-kilometre of haze
			var gold := id == "ae_far_gold"
			var f := Court._metal("#b48a4a" if gold else "#12244d", 0.42 if gold else 0.14, 0.6 if gold else 0.3)
			f.emission_enabled = true
			f.emission = Color("#8f6a34") if gold else Color("#1a3a80")
			f.emission_energy_multiplier = 0.12 if gold else 0.25
			m = f
		"ae_bronze": m = _paint("#6d6348", "#7e6a40", "#4d6f66", "#c0a263", "#1d1b16", -0.6, 0.35, {"grain_mix": 0.7, "bed_mix": 0.3, "lichen": 0.0})   # oxidised: verdigris in the drift colour
		"ae_glass":
			var g := Court._metal("#141c2e", 0.08, 0.35)
			g.emission_enabled = true
			g.emission = Color("#26406e")
			g.emission_energy_multiplier = 0.22
			m = g
		"ae_glass_lit": m = _glow("#ffc877", 1.1)
		"ae_lens": m = _glow("#a9cbff", 0.7, 0.12)
		"ae_live": m = _glow("#bcd8ff", 2.2, 0.12)
		"ae_glow": m = _glow("#ffc878", 2.4)
		"ae_violet":
			var v := Court._metal("#39217c", 0.18, 0.15)
			v.emission_enabled = true
			v.emission = Color("#6a34e8")
			v.emission_energy_multiplier = 0.42
			m = v
		"ae_pave", "ae_floor", "ae_floor_dark":
			var s := _surf("aeth_paving", {"grain_nrm": scan("old_stone_wall", "Normal"), "grain_alb": scan("old_stone_wall", "BaseColor")})
			_worn(s)
			if id != "ae_pave":
				s.set_shader_parameter("open_air", 0.0)
				s.set_shader_parameter("growth", 0.0)
				s.set_shader_parameter("gloss", 0.75)
				s.set_shader_parameter("slab", Vector2(2.4, 2.4))
			if id == "ae_floor_dark":
				for e in [["base", "#3b414d"], ["warm", "#4b4842"], ["cool", "#2f3947"], ["deep_col", "#101217"]]:
					s.set_shader_parameter(e[0], Color(e[1]))
			m = s
		"ae_ashlar": m = _paint("#746e63", "#8a7a5c", "#535a65", "#b9ad94", "#16171c", 0.0, 0.6, {"plain": 1.0, "course": Vector3(1.35, 0.62, 0.7)})
		"ae_ashlar_dark": m = _paint("#474c57", "#56524b", "#373e4b", "#8a8b85", "#0e1015", -0.3, 0.6, {"plain": 1.0, "course": Vector3(1.35, 0.62, 0.7)})
		"ae_metal_plain": m = _paint("#6d6348", "#7e6a40", "#4d6f66", "#c0a263", "#1d1b16", -0.6, 0.35, {"plain": 1.0, "grain_mix": 0.7, "bed_mix": 0.3, "lichen": 0.0})
		"ae_leaf": m = Court._leaf("#1c2618", "#4c5a30", "#a5a25e", "#8b8c48", 0.05)           # silver-green thorn, sun-bleached
		"ae_leaf_gold": m = Court._leaf("#4d3516", "#a87a2c", "#e3bd66", "#b9812a", 0.05)
		"ae_leaf_red": m = Court._leaf("#2a0808", "#8f1f16", "#d8552f", "#8a1a10", 0.05)          # the city's crimson maples
		"ae_shrub": m = Court._leaf("#0d150b", "#2c3f1c", "#75803a", "#3d5520", 0.04)
		"ae_heath": m = Court._leaf("#2c3324", "#5d5f7c", "#a9a6d2", "#6d6a90", 0.02)
		"ae_juniper": m = Court._leaf("#1d2b22", "#3f573f", "#8fa077", "#556b42", 0.02)
		"ae_ivy": m = Court._leaf("#0e170c", "#263d1e", "#6a7a3c", "#3a5420", 0.03)
		"ae_turf": m = Court._leaf("#1c2610", "#455324", "#8d8c48", "#6d7a30", 0.06, 0.85)
		"ae_turf_dry": m = Court._leaf("#2a2a14", "#665f32", "#b3a268", "#93853f", 0.13, 0.85)
		"ae_petal_blue": m = Court._leaf("#47602f", "#6f94d6", "#b9d2f6", "#5878b8", 0.08, 0.6)
		"ae_petal_white": m = Court._leaf("#47602f", "#e8e6da", "#fffdf2", "#b9b79a", 0.08, 0.6)
		"ae_bark": m = _paint("#6c5e50", "#85705a", "#4e4c4c", "#b3a28c", "#241d18", 0.1, 0.8, {"bed_mix": 0.0, "lichen": 0.35, "grain_tile": 0.9})
		"ae_sod":
			var so := ground() as ShaderMaterial
			so.set_shader_parameter("prop", 2.0)
			m = so
		"ae_crag":                    # loose rock and far pinnacles, coloured by the same shader as the mountains
			var cr := ground() as ShaderMaterial
			cr.set_shader_parameter("prop", 1.0)
			m = cr
		_: m = Court.mat(id)
	_mats[id] = Court.skinned(id, m)
	return m

static func ground() -> ShaderMaterial:
	return _surf("aeth_ground", {"rock_a": scan("aeth_rock_a", "BaseColor"), "rock_an": scan("aeth_rock_a", "Normal"),
		"rock_b": scan("aeth_rock_b", "BaseColor"), "rock_bn": scan("aeth_rock_b", "Normal"),
		"turf_alb": scan("mossy_forest_floor", "BaseColor"), "turf_nrm": scan("mossy_forest_floor", "Normal"),
		"flag_alb": scan("flagstone_wall", "BaseColor"), "flag_nrm": scan("flagstone_wall", "Normal")})

# ================================================================== pieces
## o: s (float or Vector3), vis (m), solid (bool), shadow (bool), swap {material: material}, tilt (Vector3 degrees)
## The first kit's soft-edged buildings, and the cut-stone ones that now stand in their place on the same
## footprints and colliders (tools/blender/build_aetherion_city.py). `--old-city` brings the first ones back.
const CITY := {"ae_house_a": "ae_city_house_a", "ae_house_b": "ae_city_house_b", "ae_house_c": "ae_city_house_c", "ae_house_d": "ae_city_house_d", "ae_house_s": "ae_city_house_s",
	"ae_tower": "ae_city_tower", "ae_turret": "ae_city_turret", "ae_rotunda": "ae_city_rotunda", "ae_gate": "ae_city_gate", "ae_aq": "ae_city_aq", "ae_bridge": "ae_city_bridge",
	"ae_bay_arch": "ae_city_bay_arch", "ae_bay_window": "ae_city_bay_window", "ae_bay_blind": "ae_city_bay_blind", "ae_bay_door": "ae_city_bay_door", "ae_statue": "ae_colossus",
	"ae_stairs": "ae_city_stairs", "ae_stairs_s": "ae_city_stairs_s", "ae_column": "ae_city_column", "ae_pier": "ae_city_pier", "ae_plinth": "ae_city_plinth", "ae_fountain": "ae_city_fountain",
	"ae_facade": "ae_city_facade", "ae_stoa": "ae_city_stoa", "ae_sky_a": "ae_city_sky_a", "ae_sky_b": "ae_city_sky_b", "ae_sky_c": "ae_city_sky_c"}
static var old_city := OS.get_cmdline_user_args().has("--old-city")

func piece(parent: Node, kind0: String, pos: Vector3, yaw := 0.0, o := {}) -> Node3D:
	var kind: String = kind0 if old_city else CITY.get(kind0, kind0)
	if not _scenes.has(kind):
		_scenes[kind] = load(DIR + kind + ".glb") if ResourceLoader.exists(DIR + kind + ".glb") else null
	if _scenes[kind] == null:
		push_warning("aetherion piece missing: " + kind)
		return null
	var inst := (_scenes[kind] as PackedScene).instantiate() as Node3D
	var sv: Variant = o.get("s", 1.0)
	var s: Vector3 = sv if sv is Vector3 else Vector3.ONE * float(sv)
	if kind == "ae_colossus" and kind0 == "ae_statue":
		s *= 1.36
	var swap: Dictionary = o.get("swap", {})
	if kind.begins_with("ae_city_"):      # coursed masonry, growth on the ledges
		swap = swap.duplicate()
		swap.merge({"ae_lime": "ae_cut", "ae_leaf": "ae_shrub"})
	for n in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var sm := mi.mesh.surface_get_material(i)
			if sm != null:
				var id := sm.resource_name
				mi.set_surface_override_material(i, mat(named(swap.get(id, id))))
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		var vis := float(o.get("vis", 0.0))
		if vis == 0.0:          # small things need not be drawn across the whole escarpment
			var reach := (mi.mesh.get_aabb().size * s).length()
			vis = 130.0 if reach < 3.0 else (230.0 if reach < 7.0 else (340.0 if reach < 11.0 and kind0 != "ae_bay_arch" else 0.0))
		if vis > 0.0:
			mi.visibility_range_end = vis
		if not o.get("shadow", true):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	inst.position = pos
	var tilt: Vector3 = o.get("tilt", Vector3.ZERO)
	inst.basis = Basis(Vector3.UP, deg_to_rad(yaw)) * Basis.from_euler(tilt * PI / 180.0) * Basis.from_scale(s)
	parent.add_child(inst)
	pieces += 1
	if kind0 == "ae_bay_window":
		var tr := piece(inst, "ae_tracery", Vector3.ZERO, 0.0, {"vis": 140.0, "solid": false, "shadow": false})
		if tr != null:
			tr.scale = Vector3.ONE
	kind = kind0
	s = sv if sv is Vector3 else Vector3.ONE * float(sv)
	if o.get("solid", true) and SOLID.has(kind):
		var rot := Basis(Vector3.UP, deg_to_rad(yaw)) * Basis.from_euler(tilt * PI / 180.0)
		for e in SOLID[kind]:
			var body: StaticBody3D = k.collider(parent, (e[0] as Vector3) * s, pos + rot * ((e[1] as Vector3) * s))
			body.basis = rot
	return inst

## Replaces one of a piece's materials on its instance (a lens that wakes, a window that lights).
static func paint(node: Node, from: String, to: String) -> void:
	if node == null:
		return
	for n in node.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var sm := mi.mesh.surface_get_material(i)
			if sm != null and sm.resource_name == from:
				mi.set_surface_override_material(i, mat(to))

func court(parent: Node, kind: String, pos: Vector3, yaw := 0.0, s := 1.0, vis := 110.0) -> Node3D:
	var n := Court.piece(parent, kind, pos, yaw, s)
	if n != null:
		for c in n.find_children("*", "MeshInstance3D", true, false):
			(c as MeshInstance3D).visibility_range_end = vis
			(c as MeshInstance3D).gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	return n

## An autumn-gold tree rooted in a planting bed.
## Old thorns, all bowed by the same west wind. One in three has turned gold.
func tree(parent: Node, pos: Vector3, s := 1.0, i := 0) -> void:
	piece(parent, "ae_thorn_%d" % (i % 3), pos, fposmod(pos.x * 7.3 + pos.z * 3.1, 56.0) - 28.0, {"s": s * [1.25, 1.35, 1.1][i % 3], "solid": false, "vis": 280.0,
		"swap": {"ae_leaf": ["ae_leaf_red", "ae_leaf_gold", "ae_shrub", "ae_leaf_red"][int(absf(pos.x + pos.z)) % 4]}})
	k.collider(parent, Vector3(0.9, 4.0, 0.9) * s, pos + Vector3(0, 2.0 * s, 0))

## Living ground on a built floor: a bed of turf with grass, flowers and low heath standing in it.
func sod(parent: Node, c: Vector3, rad: float, n: int, clear := []) -> void:
	disc(parent, c + Vector3(0, 0.03, 0), rad, 0.2, mat("ae_sod"), 0.0, 28).get_parent()
	var rg := RandomNumberGenerator.new()
	rg.seed = int(c.x * 31.0 + c.z)
	if _tufts.is_empty():
		_tufts = [[Vareth._grass_mesh(rg, 15, 0.20, 0.30), "ae_turf"], [Vareth._grass_mesh(rg, 12, 0.36, 0.20), "ae_turf_dry"]]
	for t in _tufts:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = t[0]
		var xf := []
		for i in range(n / 2):
			var p := Vector2.from_angle(rg.randf() * TAU) * sqrt(rg.randf()) * (rad - 0.15)
			if clear.any(func(q): return Vector2(q.x, q.y).distance_to(p) < q.z):
				continue
			xf.append(Transform3D(Basis(Vector3.UP, rg.randf() * TAU).scaled(Vector3.ONE * rg.randf_range(0.7, 1.25)), Vector3(p.x, 0.02, p.y)))
		mm.instance_count = xf.size()
		for i in range(xf.size()):
			mm.set_instance_transform(i, xf[i])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.position = c
		mi.material_override = mat(t[1])
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		mi.visibility_range_end = 60.0
		mi.add_to_group("density_scaled")
		mm.visible_instance_count = int(xf.size() * Court.GoldenLook.density())
		parent.add_child(mi)

const Vareth := preload("res://scripts/world/vareth/vareth_art.gd")
var _tufts := []

func heath(parent: Node, p: Vector3, s := 1.0, i := 0) -> void:
	piece(parent, "ae_heath_%d" % (i % 3), p, i * 71.0, {"s": s, "solid": false, "shadow": false, "vis": 80.0, "swap": {"ae_leaf": "ae_juniper"}})

## Four bays of colonnade to shelter in, open toward -Z at yaw 0.
func stoa(parent: Node, p: Vector3, yaw: float, ruined := false) -> void:
	piece(parent, "ae_stoa_b" if ruined else "ae_stoa", p, yaw, {"solid": false, "vis": 420.0, "swap": {"ae_lapis": "ae_lapis"}})
	var b := Basis(Vector3.UP, deg_to_rad(yaw))
	var put := func(size: Vector3, at: Vector3) -> void: k.collider(parent, size, p + b * at, Vector3(0, yaw, 0))
	put.call(Vector3(13.1, 0.3, 4.8), Vector3(0, 0.15, 0.1))
	put.call(Vector3(12.8 if not ruined else 8.6, 5.4 if not ruined else 3.0, 0.8), Vector3(0 if not ruined else -2.1, 2.7 if not ruined else 1.5, 2.0))
	for i in range(5):
		if not ruined or i < 4:
			put.call(Vector3(0.7, 5.0 if not ruined or i < 3 else 1.6, 0.7), Vector3(-6.0 + 3.0 * i, 2.5 if not ruined or i < 3 else 0.8, -1.7))
	if not ruined:
		put.call(Vector3(13.0, 0.6, 4.9), Vector3(0, 5.6, 0.15))

func waymark(parent: Node, p: Vector3, yaw := 0.0) -> void:
	piece(parent, "ae_waymark", p, yaw, {"solid": false, "vis": 220.0})
	k.collider(parent, Vector3(1.1, 4.0, 1.1), p + Vector3(0, 2.0, 0), Vector3(0, yaw, 0))

## A whole scanned cliff, coloured as Aetherion's own rock.
func crag(parent: Node, p: Vector3, yaw: float, s: Vector3, id := "massive_nordic_coastal_cliff") -> void:
	var path := "res://assets/megascans/sanctuary/" + id + ".glb"
	if not ResourceLoader.exists(path):
		return
	var root := (load(path) as PackedScene).instantiate()
	var best: Mesh = null
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var m := (n as MeshInstance3D).mesh
		if best == null or (m as ArrayMesh).surface_get_array_index_len(0) > (best as ArrayMesh).surface_get_array_index_len(0):
			best = m
	root.free()
	var mi := MeshInstance3D.new()
	mi.mesh = best
	mi.material_override = mat("ae_crag")
	mi.position = p
	mi.rotation_degrees.y = yaw
	mi.scale = s
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	parent.add_child(mi)

func ivy(parent: Node, pos: Vector3, yaw: float, s := 1.0, kind := "hc_ivy_curtain") -> void:
	var b := Basis(Vector3.UP, deg_to_rad(yaw))
	for e in [[kind, 0.0, 0.0, 1.0], ["hc_ivy_tress", -1.15, 0.12, 1.1], ["hc_ivy_tress", 0.9, 0.05, 0.8]]:      # a ragged fall, not a square of leaves
		var n := court(parent, e[0], pos + b * Vector3(e[1] * s, e[2], 0), yaw, s * float(e[3]), 90.0)
		if n != null:
			for c in n.find_children("*", "MeshInstance3D", true, false):
				(c as MeshInstance3D).material_override = mat("ae_ivy")

func banner(parent: Node, top: Vector3, yaw: float, w: float, h: float, cols := NAVY) -> Node3D:
	var b := Court.banner(parent, top, yaw, w, h, fposmod(top.x * 0.37 + top.z, 7.0))
	for c in b.get_children():
		var mi := c as MeshInstance3D
		if mi != null:
			mi.visibility_range_end = 150.0
			if mi.material_override is ShaderMaterial:
				var m := mi.material_override as ShaderMaterial
				m.set_shader_parameter("cloth", Color(cols[0]))
				m.set_shader_parameter("cloth_dark", Color(cols[1]))
				m.set_shader_parameter("gold", Color(cols[2]))
	return b

func light(parent: Node, pos: Vector3, col: Color, e: float, reach: float, far := 70.0) -> OmniLight3D:
	var l: OmniLight3D = k.light(parent, pos, col, e, reach)
	l.distance_fade_enabled = true
	l.distance_fade_begin = far * 0.7
	l.distance_fade_length = far * 0.3
	return l

func lamp(parent: Node, pos: Vector3, lit := true, e := 1.4, reach := 10.0) -> void:
	piece(parent, "ae_lamp", pos, 0.0, {"vis": 130.0, "swap": {} if lit else {"ae_glow": "ae_dark"}})
	if lit:
		light(parent, pos + Vector3(0, 2.6, 0), Color("#ffc78a"), e, reach)

# ================================================================== floors, steps, walls
## Paved slab with its top at pos.y; coursed stone sides. Visible stonework comes from aeth_paving.
func slab(parent: Node, pos: Vector3, size: Vector3, m := "ae_pave", yaw := 0.0, collide := true) -> MeshInstance3D:
	var bm := BoxMesh.new()
	bm.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = bm
	mi.material_override = mat(named(m))
	mi.position = pos - Vector3(0, size.y * 0.5, 0)
	mi.rotation_degrees.y = yaw
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	mi.set_meta("no_grain", true)
	if size.x > 0.8 and size.z > 0.8 and size.y < 0.6:      # what a foot sounds like on it (scripts/audio/ear.gd)
		if m in ["ae_rug", "ae_cloth"]: mi.add_to_group("foot_cloth")
		elif m in ["ae_wood", "ae_board"]: mi.add_to_group("foot_wood")
	parent.add_child(mi)
	if collide:
		k.collider(parent, size, mi.position, Vector3(0, yaw, 0))
	return mi

## Round slab; hole > 0 leaves a well in the middle (collision built from wedges).
func disc(parent: Node, pos: Vector3, rad: float, h: float, m: Material, hole := 0.0, segs := 48) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var q := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3, n2: Vector3) -> void:
		for e in [[a, n], [b, n2], [c, n2], [a, n], [c, n2], [d, n]]:
			st.set_normal(e[1])
			st.set_uv(Vector2((e[0] as Vector3).x, (e[0] as Vector3).z) / (rad * 2.0) + Vector2(0.5, 0.5))
			st.add_vertex(e[0])
	for i in range(segs):
		var a0 := TAU * i / segs
		var a1 := TAU * (i + 1) / segs
		var d0 := Vector3(cos(a0), 0, sin(a0))
		var d1 := Vector3(cos(a1), 0, sin(a1))
		var dn := Vector3(0, -h, 0)
		q.call(d0 * hole, d0 * rad, d1 * rad, d1 * hole, Vector3.UP, Vector3.UP)
		q.call(d0 * rad, d0 * rad + dn, d1 * rad + dn, d1 * rad, d0, d0)
		q.call(d0 * hole + dn, d1 * hole + dn, d1 * rad + dn, d0 * rad + dn, Vector3.DOWN, Vector3.DOWN)
		if hole > 0.0:
			q.call(d1 * hole, d1 * hole + dn, d0 * hole + dn, d0 * hole, -d0, -d0)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	mi.position = pos
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	mi.set_meta("no_grain", true)
	parent.add_child(mi)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = mi.mesh.create_trimesh_shape()
	(cs.shape as ConcavePolygonShape3D).backface_collision = true
	body.position = pos
	body.add_child(cs)
	parent.add_child(body)
	return mi

## Walkable slope between two points (no visual).
func ramp(parent: Node, a: Vector3, b: Vector3, width: float, thick := 0.5) -> void:
	var d := b - a
	var z := -d.normalized()
	var x := Vector3.UP.cross(z).normalized()
	var body: StaticBody3D = k.collider(parent, Vector3(width, thick, d.length() + 0.25), (a + b) * 0.5)
	body.basis = Basis(x, z.cross(x), z)
	body.position -= body.basis.y * thick * 0.5

## Monumental steps from a (foot) up to b (head).
func flight(parent: Node, a: Vector3, b: Vector3, width: float, small := false) -> void:
	var run := Vector2(b.x - a.x, b.z - a.z).length()
	var rise := b.y - a.y
	var u := [6.5, 4.25, 8.8] if small or rise / run > 0.5 else [9.0, 3.5, 13.2]
	var n := maxi(1, int(round(run / (float(u[0]) * clampf(width / float(u[2]), 0.6, 1.3)))))
	var yaw := rad_to_deg(atan2(-(b.x - a.x), -(b.z - a.z)))
	for i in range(n):
		piece(parent, "ae_stairs_s" if float(u[0]) < 7.0 else "ae_stairs", a.lerp(b, float(i) / n), yaw, {"s": Vector3(width / float(u[2]), rise / n / float(u[1]), run / n / float(u[0]))})
	ramp(parent, a, b, width)
	var side := Vector3(b.z - a.z, 0, -(b.x - a.x)).normalized() * (width * 0.5 + 0.2)
	for s in [-1.0, 1.0]:     # kerbs keep Kael on the steps
		ramp(parent, a + side * s + Vector3(0, 0.8, 0), b + side * s + Vector3(0, 0.8, 0), 0.6, 1.4)

## Balustrade between two points at floor level. `broken` = share of ruined lengths (0..1).
func rail(parent: Node, a: Vector3, b: Vector3, broken := 0.15) -> void:
	var l := a.distance_to(b)
	var n := maxi(1, int(round(l / 4.0)))
	var yaw := rad_to_deg(atan2(-(b.z - a.z), b.x - a.x))
	var pitch := rad_to_deg(asin((b.y - a.y) / maxf(l, 0.01)))
	for i in range(n):
		var c := a.lerp(b, (i + 0.5) / n)
		var ruined := fposmod(sin(c.x * 12.9 + c.z * 78.2) * 43758.5, 1.0) < broken
		piece(parent, "ae_balus_b" if ruined else "ae_balus", c, yaw, {"s": Vector3(l / n / 4.0, 1, 1), "vis": 150.0, "tilt": Vector3(0, 0, pitch)})
	var body: StaticBody3D = k.collider(parent, Vector3(l, 2.2, 0.5), (a + b) * 0.5 + Vector3(0, 0.7, 0))   # taller than it looks: a jump does not clear it
	body.rotation_degrees = Vector3(0, yaw, pitch)

## Wall of bays from a to b, 6 m each, scaled to fit. kinds repeat along the wall; "" leaves a gap.
func bays(parent: Node, a: Vector3, b: Vector3, kinds: Array, h := 9.0, yaw_flip := false, swap := {}) -> void:
	var l := Vector2(b.x - a.x, b.z - a.z).length()
	var n := kinds.size()
	var yaw := rad_to_deg(atan2(-(b.z - a.z), b.x - a.x)) + (180.0 if yaw_flip else 0.0)
	for i in range(n):
		if String(kinds[i]) != "":
			piece(parent, "ae_bay_" + String(kinds[i]), a.lerp(b, (i + 0.5) / n), yaw, {"s": Vector3(l / n / 6.0, h / 9.0, 1.0), "swap": swap})

## Ring of n bays about c, facing outward; radius follows from n unless given.
func ring(parent: Node, c: Vector3, n: int, kinds: Callable, h := 9.0, rad := 0.0, swap := {}, a0 := 0.0) -> float:
	var fit := 3.0 / tan(PI / n)
	var rr := rad if rad > 0.0 else fit
	for i in range(n):
		var kind: String = kinds.call(i)
		if kind == "":
			continue
		var yaw := a0 + 360.0 * i / n
		var d := Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(0, 0, -1)
		piece(parent, "ae_bay_" + kind, c + d * rr, yaw, {"s": Vector3(rr / fit * 1.015, h / 9.0, 1.0), "swap": swap})
	return rr

## Plain ashlar wall block (hidden backs, footings, lintels).
func block(parent: Node, pos: Vector3, size: Vector3, m := "ae_ashlar", yaw := 0.0, collide := true) -> MeshInstance3D:
	return slab(parent, pos + Vector3(0, size.y, 0), size, m, yaw, collide)

# ================================================================== chains, water
var _links := []

func chain(parent: Node3D, a: Vector3, b: Vector3, sag := 1.0, s := 1.0) -> MultiMeshInstance3D:
	var l := a.distance_to(b) * (1.0 + 2.5 * pow(sag / maxf(a.distance_to(b), 1.0), 2.0))
	var n := maxi(2, int(l / (1.25 * s)))
	var at := func(t: float) -> Vector3: return a.lerp(b, t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var src := (load(DIR + "ae_link.glb") as PackedScene).instantiate()
	mm.mesh = (src.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	src.free()
	mm.instance_count = n
	for i in range(n):
		var p: Vector3 = at.call((i + 0.5) / n)
		var d: Vector3 = ((at.call((i + 1.0) / n) as Vector3) - (at.call(float(i) / n) as Vector3)).normalized()
		var x := d.cross(Vector3.FORWARD if absf(d.y) > 0.9 else Vector3.UP).normalized()
		mm.set_instance_transform(i, Transform3D(Basis(x, d, x.cross(d)) * Basis(Vector3.UP, PI * 0.5 * (i % 2)) * Basis.from_scale(Vector3.ONE * s), p))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat(named("ae_bronze"))
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	parent.add_child(mi)
	return mi

func water(parent: Node, pos: Vector3, size: Vector2, flow := Vector2(0, 0), speed := 0.3, round_ := false) -> MeshInstance3D:
	var w: MeshInstance3D = Court.pool(parent, pos, size.x * 0.5, "#8fd6d8", "#1c6f8c", 1.1)
	if not round_:
		var pm := PlaneMesh.new()
		pm.size = size
		w.mesh = pm
	var m := w.material_override as ShaderMaterial
	m.set_shader_parameter("sky", Color("#a9c4dc"))
	m.set_shader_parameter("flow", flow)
	m.set_shader_parameter("flow_speed", speed)
	return w

## A fall from `top` down to y, pushed out along `dir`.
func fall(parent: Node, top: Vector3, y: float, dir: Vector3, width: float) -> MeshInstance3D:
	var path := PackedVector3Array()
	var h := top.y - y
	for i in range(11):
		var t := i / 10.0
		path.append(top + dir * (0.35 + 1.1 * sqrt(t) * minf(1.0, h * 0.06)) + Vector3(0, -h * t * t if i < 3 else -h * lerpf(0.04, 1.0, (t - 0.2) / 0.8), 0))
	return Court.fall(parent, path, width)

# ================================================================== things to use
## Hand lever; the arm swings each time. on_use(gm).
func lever(parent: Node, pos: Vector3, yaw: float, verb: String, title: String, on_use: Callable, opts := {}) -> Node3D:
	var h := Node3D.new()
	h.position = pos
	h.rotation_degrees.y = yaw
	parent.add_child(h)
	piece(h, "ae_lever", Vector3.ZERO, 0.0, {"solid": false, "vis": 90.0})
	k.collider(h, Vector3(0.6, 1.1, 0.7), Vector3(0, 0.55, 0))
	var arm := piece(h, "ae_lever_arm", Vector3(0, 0.95, 0), 0.0, {"solid": false, "vis": 90.0})
	arm.rotation_degrees.x = 35.0
	h.set_meta("arm", arm)
	var o := opts.duplicate()
	if not o.has("color"):
		o["color"] = Color("#ffd27a")
	r.interact(h, Vector3(0, 0, -0.8), verb, title, func(gm):
		swing(h)
		gm.play_chime(0.25)
		on_use.call(gm), o)
	return h

func swing(h: Node3D, down: Variant = null) -> void:
	var arm: Node3D = h.get_meta("arm")
	var to := -35.0 if (arm.rotation_degrees.x > 0.0 if down == null else bool(down)) else 35.0
	if h.is_inside_tree():
		h.create_tween().tween_property(arm, "rotation_degrees:x", to, 0.45).set_trans(Tween.TRANS_BACK)
	else:
		arm.rotation_degrees.x = to

func cache(parent: Node, pos: Vector3, yaw: float, id: String, items: Dictionary, xp := 0, title := "the instrument chest") -> void:
	var h := Node3D.new()
	h.position = pos
	h.rotation_degrees.y = yaw
	parent.add_child(h)
	var chest := Interior.piece(h, "ik_chest", Vector3.ZERO, 0.0, Vector3.ONE, "sanctuary", true)
	k.collider(h, Vector3(1.1, 0.8, 0.8), Vector3(0, 0.4, 0))
	var glint := light(h, Vector3(0, 1.0, -0.6), Color("#ffd28a"), 0.5, 3.0, 25.0)
	var flag := "cache.a_" + id + ".opened"
	var shut := func(): glint.visible = false
	if chest != null and GameState.has_flag(flag):
		shut.call()
	r.interact(h, Vector3(0, 0, -0.9), "Open", title, func(gm):
		for item in items:
			r.give(String(item), int(items[item]))
		if xp > 0 and gm.has_method("grant_xp"):
			gm.grant_xp(xp, "cache")
		GameState.set_flag(flag)
		shut.call()
		gm.play_chime(0.4), {"id": "cache:a_" + id, "one_shot": true, "consumed_flag": flag, "color": Color("#ffd8a0")})

## A lift Kael rides: the platform is any node whose origin is the floor he stands on.
## Works from either landing; it is always where he needs it, so it cannot strand him.
func lift(parent: Node3D, plat: Node3D, bottom: Vector3, top: Vector3, id: String, title: String, seconds: float, o := {}) -> void:
	var ride := func(gm, up: bool) -> void:
		var from := bottom if up else top
		var to := top if up else bottom
		plat.position = from
		gm.player.global_position = parent.to_global(from) + Vector3(0, 0.95, 0)
		gm.play_rumble()
		if o.has("start"):
			(o["start"] as Callable).call(gm, up)
		var out: Vector3 = o.get("exit_top" if up else "exit_bottom", Vector3.ZERO)
		gm.play_motion([parent.to_global(to) + Vector3(0, 0.95, 0)], seconds, func():
			if o.has("done"):
				(o["done"] as Callable).call(gm, up)
			if out != Vector3.ZERO:
				gm.play_motion([parent.to_global(to) + out + Vector3(0, 0.98, 0)], 0.7), [plat], Vector3.ZERO)
	for up in [true, false]:
		var opts := {"id": id + (":up" if up else ":down"), "radius": 3.0, "color": Color("#ffd27a")}
		for key in ["condition", "blocked"]:
			if o.has(key):
				opts[key] = o[key]
		var land: Vector3 = o.get("exit_bottom" if up else "exit_top", Vector3.ZERO)
		r.interact(parent, (bottom if up else top) + land * 0.8, "Ride", title + (" up" if up else " down"), func(gm): ride.call(gm, up), opts)

## Loose stones, urns and shards along a line of ruin.
func debris(parent: Node, c: Vector3, rad: float, n: int, sd: int, y := NAN) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	for i in range(n):
		var a := rng.randf() * TAU
		var d := rad * sqrt(rng.randf())
		var p := c + Vector3(cos(a) * d, 0, sin(a) * d)
		p.y = (r.terrain.height_at(p.x, p.z) if is_nan(y) else y) - 0.08
		piece(parent, ["ae_frag_a", "ae_frag_b", "ae_frag_c"][rng.randi() % 3], p, rng.randf() * 360.0, {"s": rng.randf_range(0.45, 1.1), "vis": 110.0, "tilt": Vector3(rng.randf_range(-9, 9), 0, rng.randf_range(-9, 9))})

func shards(parent: Node, c: Vector3, s := 1.0, big := false, yaw := 0.0) -> void:
	piece(parent, "ae_shard_b" if big else "ae_shard_a", c, yaw, {"s": s, "vis": 160.0})
	light(parent, c + Vector3(0, 1.6 * s, 0), Color("#7d4dff"), 0.7, 5.0 * s, 45.0)

## A shaft of light between two points.
static func beam(parent: Node3D, a: Vector3, b: Vector3, r0: float, r1: float, col := Color("#bcd4ff"), power := 0.35) -> MeshInstance3D:
	var cm := CylinderMesh.new()
	cm.top_radius = r1
	cm.bottom_radius = r0
	cm.height = a.distance_to(b)
	cm.cap_top = false
	cm.cap_bottom = false
	cm.radial_segments = 24
	var mi := MeshInstance3D.new()
	mi.mesh = cm
	var m := _surf("light_shaft", {"col": col, "power": power})
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	var y := (b - a).normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.y) > 0.9 else Vector3.UP).normalized()
	mi.transform = Transform3D(Basis(x, y, x.cross(y)), (a + b) * 0.5)
	parent.add_child(mi)
	return mi

## Painted vault seen from inside: a dome (len 0) or a barrel of length `len` along X.
func sky_vault(parent: Node, c: Vector3, rad: float, rise: float, len_ := 0.0, hole := 0.0) -> ShaderMaterial:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var na := 40
	var nb := 12 if len_ <= 0.0 else 24
	var pt := func(i: int, j: int) -> Vector3:
		if len_ > 0.0:
			var t := PI * j / nb
			return Vector3((float(i) / na - 0.5) * len_, sin(t) * rise, cos(t) * rad)
		var e := lerpf(0.0, acos(hole / rad), float(j) / nb)
		return Vector3(cos(TAU * i / na) * cos(e) * rad, sin(e) * rise, sin(TAU * i / na) * cos(e) * rad)
	for i in range(na):
		for j in range(nb):
			var a: Vector3 = pt.call(i, j)
			var b: Vector3 = pt.call(i + 1, j)
			var cc: Vector3 = pt.call(i + 1, j + 1)
			var d: Vector3 = pt.call(i, j + 1)
			for v: Vector3 in [a, b, cc, a, cc, d]:
				st.set_normal(-(Vector3(0, v.y / rise, v.z / rad) if len_ > 0.0 else Vector3(v.x / rad, v.y / rise, v.z / rad)).normalized())
				st.add_vertex(v)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := _surf("star_dome", {"radius": rad if len_ <= 0.0 else maxf(rad, len_ * 0.5) * 0.8})
	mi.material_override = m
	mi.position = c
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_grain", true)
	parent.add_child(mi)
	return m

static func star_floor(rad: float, p := {}) -> ShaderMaterial:
	var d := {"radius": rad}
	d.merge(p)
	return _worn(_surf("star_floor", d), "worn_alb", "worn_nrm", "aeth_rock_b")

func tween(node: Node3D, prop: String, to: Variant, secs: float) -> Tween:
	if not node.is_inside_tree():
		node.set_indexed(prop, to)
		return null
	var tw := node.create_tween()
	tw.tween_property(node, prop, to, secs).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return tw

## Spiral steps round a newel, y0 to y1, walkable.
func spiral(parent: Node, c: Vector3, rad: float, y1: float, turns: float, a0 := 0.0) -> void:
	var h := y1 - c.y
	block(parent, c, Vector3(0.7, h + 1.0, 0.7), "ae_ashlar", a0)
	var n := int(ceil(h / 0.24))
	for i in range(n):
		var t := (i + 0.5) / n
		var ang := deg_to_rad(a0) + TAU * turns * t
		var d := Vector3(cos(ang), 0, sin(ang))
		var w := TAU * turns / n * rad * 1.25
		slab(parent, c + d * (rad * 0.5 + 0.15) + Vector3(0, h * (i + 1.0) / n, 0), Vector3(rad, 0.24, w), "ae_pave", -rad_to_deg(ang), false)
	var m := int(ceil(turns * 12.0))
	var at := func(t: float) -> Vector3:
		var ang := deg_to_rad(a0) + TAU * turns * t
		return c + Vector3(cos(ang), 0, sin(ang)) * rad * 0.58 + Vector3(0, h * t, 0)
	for i in range(m):
		ramp(parent, at.call(float(i) / m), at.call((i + 1.0) / m), rad * 0.95, 0.3)
	for i in range(m):   # outer guard
		var t := (i + 0.5) / m
		if t < 0.04 or t > 0.93:
			continue
		var ang := deg_to_rad(a0) + TAU * turns * t
		k.collider(parent, Vector3(0.12, 1.5, TAU * turns / m * rad * 1.1), c + Vector3(cos(ang), 0, sin(ang)) * (rad + 0.2) + Vector3(0, h * t + 0.8, 0), Vector3(0, -rad_to_deg(ang), 0))
		var post := slab(parent, c + Vector3(cos(ang), 0, sin(ang)) * (rad + 0.12) + Vector3(0, h * t + 1.0, 0), Vector3(0.08, 1.0, 0.08), "ae_metal_plain", 0.0, false)
		post.visibility_range_end = 60.0

## Level or sloping gangway between two points: stone boards on bronze beams, rails, optional chains.
func gangway(parent: Node, p0: Vector3, p1: Vector3, width := 2.6, rails := true) -> void:
	var l := p0.distance_to(p1)
	var yaw := rad_to_deg(atan2(-(p1.z - p0.z), p1.x - p0.x))
	var n := maxi(1, int(round(l / 10.6)))
	for i in range(n):
		piece(parent, "ae_span", p0.lerp(p1, (i + 0.5) / n), yaw, {"s": Vector3(l / n / 10.6, 0.8, width / 4.4), "vis": 260.0, "tilt": Vector3(0, 0, rad_to_deg(asin((p1.y - p0.y) / l)))})
	ramp(parent, p0, p1, width, 0.4)
	if rails:
		var side := Vector3(p1.z - p0.z, 0, -(p1.x - p0.x)).normalized() * (width * 0.5 + 0.1)
		for s in [-1.0, 1.0]:
			ramp(parent, p0 + side * s + Vector3(0, 1.5, 0), p1 + side * s + Vector3(0, 1.5, 0), 0.2, 1.6)

## A cut-stone room: c is the middle of its floor. gaps: {side n/s/e/w, center (offset along the wall), width, height}.
func room(parent: Node, c: Vector3, size: Vector3, gaps := [], wall := "ae_ashlar", floor_ := "ae_floor", roof := true, thick := 0.8, shell := "") -> void:
	var bare := shell != "" and ResourceLoader.exists(DIR + shell + ".glb")      # sculpted chamber in place of the box; the box still stops Kael
	if bare:
		piece(parent, shell, c, 0.0, {"solid": false, "swap": {"ae_lime": "ae_lime_in", "ae_lapis": "ae_vault"}})
	slab(parent, c, Vector3(size.x + thick * 2.0, 0.6, size.z + thick * 2.0), floor_)
	if roof and bare:
		k.collider(parent, Vector3(size.x + thick * 2.0, 0.6, size.z + thick * 2.0), c + Vector3(0, size.y + 0.3, 0))
	elif roof:
		slab(parent, c + Vector3(0, size.y + 0.6, 0), Vector3(size.x + thick * 2.0, 0.6, size.z + thick * 2.0), wall)
	for side in ["n", "s", "e", "w"]:
		var ns: bool = side in ["n", "s"]
		var half := (size.x if ns else size.z) * 0.5
		var off := ((size.z if ns else size.x) * 0.5 + thick * 0.5) * (-1.0 if side in ["n", "w"] else 1.0)
		var put := func(u0: float, u1: float, y0: float, y1: float) -> void:
			if u1 - u0 < 0.05 or y1 - y0 < 0.05:
				return
			var m := (u0 + u1) * 0.5
			if bare:
				k.collider(parent, Vector3(u1 - u0, y1 - y0, thick) if ns else Vector3(thick, y1 - y0, u1 - u0), c + (Vector3(m, (y0 + y1) * 0.5, off) if ns else Vector3(off, (y0 + y1) * 0.5, m)))
				return
			block(parent, c + (Vector3(m, y0, off) if ns else Vector3(off, y0, m)), Vector3(u1 - u0, y1 - y0, thick) if ns else Vector3(thick, y1 - y0, u1 - u0), wall)
		var at := -half - (thick if ns else 0.0)
		var cuts := gaps.filter(func(q): return q["side"] == side)
		cuts.sort_custom(func(p, q): return p["center"] < q["center"])
		for q in cuts:
			var u0: float = q["center"] - q["width"] * 0.5
			var u1: float = q["center"] + q["width"] * 0.5
			put.call(at, u0, 0.0, size.y)
			put.call(u0, u1, float(q["height"]), size.y)
			at = u1
		put.call(at, half + (thick if ns else 0.0), 0.0, size.y)
