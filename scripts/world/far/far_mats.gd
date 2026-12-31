extends RefCounted
## The stone, metal, glass and cloth of the two far regions, by the names their kits use (tools/blender/build_far_kits.py):
## an aetherion name "ae_x" becomes "as_x" in Ashen Reach and "dk_x" in the Drowned Kingdom (far_art.gd).

const Art := preload("res://scripts/world/aetherion/aetherion_art.gd")
const Court := preload("res://scripts/world/sanctuary/courtyard_art.gd")

const FOUND := "res://assets/environments/found/surfaces/"
static func old() -> bool: return OS.get_cmdline_user_args().has("--old-far-look") or not ResourceLoader.exists(FOUND + "volcanic_rock_tiles_diff.jpg")

static func found(n: String, kind: String) -> Texture2D: return load(FOUND + n + "_" + kind + ".jpg") as Texture2D

## Scanned stone, laid. The region keeps the tide's height up to date in every one of them (stones).
static var stones: Array[ShaderMaterial] = []
static func laid(scan: String, tint: Color, other: Color, more := {}) -> ShaderMaterial:
	var m := Art._surf("far_stone", {"alb": found(scan, "diff"), "nrm": found(scan, "nor"), "arm": found(scan, "arm")})
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("other", other)
	for e in more:
		m.set_shader_parameter(e, more[e])
	stones.append(m)
	return m

static func window(o: Dictionary) -> ShaderMaterial: return Art._surf("leaded", o)

static func _found(id: String) -> Material:
	var sea := {"sea": 1.0, "level": 12.0}
	match id:
		"as_pave": return laid("volcanic_rock_tiles", Color(1.5, 1.42, 1.4), Color(1.15, 1.12, 1.18), {"tile": 2.6, "fire_y": 2.0})
		"as_floor": return laid("volcanic_herringbone_01", Color(1.15, 1.02, 0.94), Color(0.86, 0.82, 0.86), {"tile": 3.0, "gloss": 1.0, "bump": 0.8})
		"as_floor_dark": return laid("volcanic_rock_tiles", Color(0.95, 0.86, 0.84), Color(0.66, 0.64, 0.70), {"tile": 2.2, "gloss": 1.0, "bump": 0.8})
		"as_ashlar": return laid("volcanic_rock_tiles", Color(1.75, 1.60, 1.50), Color(1.3, 1.24, 1.26), {"tile": 2.8, "course": Vector2(2.2, 1.1), "soot": 0.5, "fire_y": 2.0})
		"as_ashlar_dark": return laid("volcanic_rock_tiles", Color(1.1, 1.0, 0.96), Color(0.78, 0.76, 0.82), {"tile": 2.8, "course": Vector2(2.2, 1.1), "soot": 0.7, "fire_y": 2.0})
		"as_glass": return window({"gain": 1.5, "lived": 0.72})
		"dk_ashlar": return laid("coral_stone_wall", Color(1.02, 1.02, 0.96), Color(0.72, 0.84, 0.82), sea.merged({"tile": 3.2, "course": Vector2(2.6, 1.3)}))
		"dk_ashlar_dark": return laid("coral_fort_wall_01", Color(0.42, 0.50, 0.50), Color(0.27, 0.36, 0.40), sea.merged({"tile": 3.6, "course": Vector2(2.6, 1.3)}))
		"dk_glass": return window({"warm": Color("#1c5a5e"), "pale": Color("#4f9c90"), "dark": Color("#04181c"), "gain": 0.55, "lived": 0.55})
		"dk_glass_lit": return window({"warm": Color("#ff9a4a"), "pale": Color("#ffd89a"), "gain": 1.5, "lived": 0.85})
	return null

static func make(id: String) -> Material:
	if not old():
		var f := _found(id)
		if f != null:
			return f
	match id:
		# ---- Ashen Reach: basalt, obsidian, black iron, old bronze; the heat is only ever inside something
		"as_lime", "as_cut": return Art._paint("#4a4443", "#5d5049", "#35363c", "#8d7f74", "#0c0a0b", -0.7, 0.9, {"course": Vector3(1.3, 0.6, 0.65 if id == "as_cut" else 0.0), "lichen": 0.0, "grain_mix": 0.5, "bed_mix": 0.55})
		"as_lapis": return Art._paint("#26262b", "#33302f", "#1a1c22", "#6d6a68", "#060607", -0.8, 0.6, {"bed_mix": 0.3, "lichen": 0.0, "course": Vector3(0.5, 0.34, 0.5)})      # iron and slate roofs
		"as_dark": return Art._paint("#262427", "#2b2829", "#222126", "#5a524c", "#0a0909", -0.8, 0.5, {"bed_mix": 0.35, "lichen": 0.0})      # black iron
		"as_gold", "as_metal_plain", "as_bronze": return Art._paint("#7a5a34", "#94703c", "#4f4334", "#d0a060", "#1a120c", -0.8, 0.3, {"grain_mix": 0.6, "bed_mix": 0.25, "lichen": 0.0})
		"as_wood": return Art._paint("#4a3528", "#5c4130", "#332823", "#8a6a4c", "#130d0a", -0.6, 0.8, {"bed_mix": 0.1, "lichen": 0.0})
		"as_char": return Art._paint("#1c1816", "#28201b", "#15151a", "#4a4440", "#050404", -0.8, 1.0, {"bed_mix": 0.5, "lichen": 0.0})
		"as_cloth": return Art._paint("#3f1412", "#4e1a17", "#280e0e", "#6e3a2a", "#100404", -0.8, 0.25, {"bed_mix": 0.0, "lichen": 0.0})
		"as_obsidian":
			var o := Art._paint("#17151a", "#221c20", "#101218", "#5a5660", "#030304", -0.9, 0.35, {"bed_mix": 0.3, "lichen": 0.0, "plain": 1.0})
			return o
		"as_glass": return Art._glow("#ff9a48", 0.55, 0.4)       # a fire indoors
		"as_glass_out":
			var g := Court._metal("#0d0c0e", 0.12, 0.3)
			return g
		"as_glow", "as_live", "as_lens": return Art._glow("#ff6a1c", 3.0)
		"as_ember": return Art._glow("#ff4a10", 1.6)
		"as_pave", "as_floor", "as_floor_dark", "dk_pave", "dk_floor", "dk_floor_dark":
			var s := Art._surf("aeth_paving", {"grain_nrm": Art.scan("old_stone_wall", "Normal"), "grain_alb": Art.scan("old_stone_wall", "BaseColor")})
			Art._worn(s)
			var ash := id.begins_with("as_")
			s.set_shader_parameter("open_air", 0.0)
			s.set_shader_parameter("growth", 0.0 if ash else (0.30 if id == "dk_pave" else 0.12))
			s.set_shader_parameter("slab", Vector2(2.2, 1.5))
			var c := ["#3f3a39", "#4a403a", "#2c2d33", "#0f0d0e"] if ash else ["#667069", "#7c7866", "#47595e", "#1a2425"]
			if id.ends_with("floor_dark"):
				c = ["#242126", "#2f2625", "#1b1c22", "#070607"] if ash else ["#364a4f", "#4a5250", "#26383f", "#0c1417"]
			for i in 4:
				s.set_shader_parameter(["base", "warm", "cool", "deep_col"][i], Color(c[i]))
			if not ash:
				s.set_shader_parameter("moss", Color("#24483c"))
			if id.contains("floor"):
				s.set_shader_parameter("gloss", 0.6)
			return s
		"as_ashlar": return Art._paint("#403b3a", "#50463f", "#2f3036", "#7c7068", "#0b090a", -0.8, 0.8, {"plain": 1.0, "course": Vector3(1.35, 0.62, 0.7), "lichen": 0.0})
		"as_ashlar_dark": return Art._paint("#262325", "#302a28", "#1b1c21", "#5d5550", "#070607", -0.8, 0.6, {"plain": 1.0, "course": Vector3(1.35, 0.62, 0.7), "lichen": 0.0})
		"as_crag", "dk_crag":
			var m := ground(id.begins_with("dk_"))
			m.set_shader_parameter("prop", 1.0)
			return m
		# ---- the Drowned Kingdom: pale limestone the sea has had, green copper, gold rubbed thin
		"dk_lime", "dk_cut": return Art._paint("#8b938a", "#a59c80", "#5b7377", "#d3d2bd", "#16282b", 0.16, 0.9, {"course": Vector3(1.25, 0.56, 0.5 if id == "dk_cut" else 0.0), "moss_a": Color("#173c34"), "moss_b": Color("#4c7a62"), "lichen": 0.7})
		"dk_lapis": return Art._paint("#2f6460", "#3f7a6c", "#24485a", "#8fc4b0", "#0c2226", 0.0, 0.4, {"bed_mix": 0.25, "lichen": 0.2, "moss_a": Color("#123830"), "moss_b": Color("#2f5e4e")})
		"dk_dark": return Art._paint("#33454a", "#42504c", "#223842", "#7d918c", "#081316", 0.0, 0.6, {"moss_a": Color("#123830"), "moss_b": Color("#2f5e4e")})
		"dk_gold", "dk_metal_plain", "dk_bronze": return Art._paint("#a58a52", "#c4a05a", "#4f8478", "#ecd59a", "#1f2a24", -0.4, 0.3, {"grain_mix": 0.7, "bed_mix": 0.3, "lichen": 0.0})
		"dk_wood": return Art._paint("#5c5648", "#6f6450", "#40504e", "#a0957a", "#141a19", 0.1, 0.9, {"bed_mix": 0.1, "moss_a": Color("#173c34"), "moss_b": Color("#3f6a54")})
		"dk_cloth": return Art._paint("#2f6f74", "#3f8a86", "#1f4660", "#9fd0c4", "#0a2028", -0.6, 0.4, {"bed_mix": 0.0, "lichen": 0.0})
		"dk_glass":
			var g := Court._metal("#0e2a30", 0.10, 0.3)
			g.emission_enabled = true
			g.emission = Color("#2c6a70")
			g.emission_energy_multiplier = 0.18
			return g
		"dk_glass_lit": return Art._glow("#ffc27a", 1.2)
		"dk_glow", "dk_live": return Art._glow("#7fe8d6", 1.8)
		"dk_lamp": return Art._glow("#ffc27a", 2.4)
		"dk_pane_0": return Art._glow("#2f7f9a", 0.9, 0.15)
		"dk_pane_1": return Art._glow("#3f9f86", 0.8, 0.15)
		"dk_pane_2": return Art._glow("#8a63b8", 0.8, 0.15)
		"dk_ashlar": return Art._paint("#76807a", "#8d8770", "#4f676c", "#c3c5b2", "#142326", 0.1, 0.7, {"plain": 1.0, "course": Vector3(1.35, 0.62, 0.7), "moss_a": Color("#173c34"), "moss_b": Color("#4c7a62")})
		"dk_ashlar_dark": return Art._paint("#3a4d51", "#4a5753", "#283f48", "#8a9c95", "#0a1619", 0.0, 0.6, {"plain": 1.0, "course": Vector3(1.35, 0.62, 0.7), "moss_a": Color("#123830"), "moss_b": Color("#2f5e4e")})
		"dk_coral_a": return Art._paint("#a8506a", "#c97a62", "#6a4a8a", "#f0b8a8", "#2a1430", -0.8, 0.3, {"bed_mix": 0.1, "lichen": 0.0})
		"dk_coral_b": return Art._paint("#5a4a92", "#7a6ab8", "#2f5a8a", "#b8b0ec", "#161433", -0.8, 0.3, {"bed_mix": 0.1, "lichen": 0.0})
		"dk_coral_c": return Art._paint("#2f8a82", "#5ab09a", "#24607a", "#b0ead8", "#0c2a30", -0.8, 0.3, {"bed_mix": 0.1, "lichen": 0.0})
		"dk_coral_bone": return Art._paint("#b8b4a4", "#cfc4a4", "#8a9a98", "#f0ecd8", "#3a4442", -0.8, 0.3, {"bed_mix": 0.1, "lichen": 0.0})
		"dk_leaf": return Court._leaf("#0a1f1c", "#1f5a4a", "#6fb08a", "#2f7a5a", 0.10)
	return Court.mat(id)

static func ground(sea: bool) -> ShaderMaterial:
	var soil := "granite_floor_tiles" if false else ("rocky_forest_floor" if not sea else "mossy_forest_floor")
	var m := Art._surf("far_ground", {"rock_a": Art.scan("aeth_rock_a" if sea else "aeth_rock_b", "BaseColor"), "rock_an": Art.scan("aeth_rock_a" if sea else "aeth_rock_b", "Normal"),
		"soil": Art.scan(soil, "BaseColor"), "soil_n": Art.scan(soil, "Normal"), "sea": 1.0 if sea else 0.0})
	if sea:
		for e in [["dark", "#1c2a2c"], ["mid", "#4f5f5c"], ["lit", "#9aa08e"], ["dust", "#6f7264"], ["pave", "#6d766e"]]:
			m.set_shader_parameter(e[0], Color(e[1]))
	else:
		for e in [["dark", "#17171b"], ["mid", "#343337"], ["lit", "#625d5b"], ["dust", "#55535a"], ["pave", "#444247"]]:
			m.set_shader_parameter(e[0], Color(e[1]))
	if old():
		return m
	if sea:
		m.set_shader_parameter("soil", found("coral_mud_01", "diff"))
		m.set_shader_parameter("soil_n", found("coral_mud_01", "nor"))
		m.set_shader_parameter("scan", 0.35)
	else:
		m.set_shader_parameter("soil", found("burned_ground_01", "diff"))
		m.set_shader_parameter("soil_n", found("burned_ground_01", "nor"))
		m.set_shader_parameter("scan", 0.5)
		m.set_shader_parameter("tiles", 1.0)
		m.set_shader_parameter("tile_a", found("volcanic_rock_tiles", "diff"))
		m.set_shader_parameter("tile_n", found("volcanic_rock_tiles", "nor"))
		m.set_shader_parameter("fire_y", 2.0)
		for e in [["dark", "#131215"], ["mid", "#252326"], ["lit", "#4c4442"], ["dust", "#242225"]]:
			m.set_shader_parameter(e[0], Color(e[1]))
		m.set_shader_parameter("pave", Vector3(1.25, 1.16, 1.12))
	return m
