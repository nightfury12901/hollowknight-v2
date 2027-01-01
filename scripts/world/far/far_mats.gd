extends RefCounted
## The stone, metal, glass and cloth of the two far regions, by the names their kits use (tools/blender/build_far_kits.py):
## an aetherion name "ae_x" becomes "as_x" in Ashen Reach and "dk_x" in the Drowned Kingdom (far_art.gd).

const Art := preload("res://scripts/world/aetherion/aetherion_art.gd")
const Court := preload("res://scripts/world/sanctuary/courtyard_art.gd")

const FOUND := "res://assets/environments/found/surfaces/"
static func old() -> bool: return OS.get_cmdline_user_args().has("--old-far-look") or not ResourceLoader.exists(FOUND + "volcanic_rock_tiles_diff.jpg")

## The second lot of surfaces: --old-rocks goes back to the first.
static func fresh() -> bool: return ResourceLoader.exists(FOUND + "dark_rock_02_diff.jpg") and not old() and not OS.get_cmdline_user_args().has("--old-rocks")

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

## Dressed stone of the last land: a scan of weathered rock face (no laid pattern of its own), cut into courses, with the shadow and the worn
## edges the kits carry.
static func dressed(tint: Color, other: Color, more := {}) -> ShaderMaterial:
	var alb := Art.scan("aeth_rock_b", "BaseColor")
	if alb == null:
		return laid("volcanic_rock_tiles", tint * 2.6, other * 2.6, more.merged({"calm": 0.6, "carve": 1.0}))
	var im := Image.create(4, 4, false, Image.FORMAT_RGB8)
	im.fill(Color(1.0, 0.84, 0.0))
	var m := Art._surf("far_stone", {"alb": alb, "nrm": Art.scan("aeth_rock_b", "Normal"), "arm": ImageTexture.create_from_image(im), "tint": tint, "other": other, "carve": 1.0, "worn_edge": Color(0.52, 0.52, 0.57), "beam": Vector4(0, 3406, 74, 4.6)})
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

## The Frostbound Expanse (fb_): blue slate under snow, silver, cold glass. The Hollow Depths (hd_): near-black stone, bronze, a little gold.
static func _north(id: String) -> Material:
	var ice := {"snow": 1.0, "frost": 0.45, "bump": 0.9}
	match id:
		"fb_ashlar", "fb_cut", "fb_lime": return laid("volcanic_rock_tiles", Color(0.80, 1.00, 1.36), Color(0.56, 0.74, 1.08), ice.merged({"tile": 3.0, "course": Vector2(2.0, 1.0), "streak": 0.35}))
		"fb_ashlar_dark", "fb_lapis": return laid("volcanic_rock_tiles", Color(0.50, 0.62, 0.84), Color(0.38, 0.48, 0.68), ice.merged({"tile": 3.0, "course": Vector2(2.0, 1.0), "streak": 0.35}))
		"fb_in": return laid("volcanic_rock_tiles", Color(1.35, 1.55, 1.85), Color(1.0, 1.2, 1.55), {"tile": 3.0, "course": Vector2(2.0, 1.0), "streak": 0.3, "frost": 0.4})
		"fb_pave": return laid("volcanic_rock_tiles", Color(1.7, 1.95, 2.3), Color(1.3, 1.5, 1.9), {"tile": 2.6, "snow": 0.45})
		"fb_floor": return laid("volcanic_herringbone_01", Color(0.85, 1.02, 1.30), Color(0.60, 0.76, 1.05), {"tile": 3.0, "gloss": 1.0, "bump": 0.6})
		"fb_floor_dark": return laid("volcanic_rock_tiles", Color(0.62, 0.76, 1.02), Color(0.42, 0.54, 0.80), {"tile": 2.4, "gloss": 1.6, "bump": 0.35})
		"fb_dark": return Art._paint("#1c2430", "#232a34", "#161f2e", "#55657a", "#06080c", -0.8, 0.5, {"bed_mix": 0.3, "lichen": 0.0})
		"fb_metal_plain": return _metal(Color("#6f7a88"), 0.5)
		"hd_metal_plain": return _metal(Color("#7a5a34"), 0.45)
		"fb_board": return _plank(Color(0.62, 0.52, 0.46))
		"hd_board": return _plank(Color(0.46, 0.38, 0.32))
		"fb_rug": return _rug(Color("#27426e"))
		"hd_rug": return _rug(Color("#4a2f22"))
		"fb_gold": return Art._paint("#8f7a4e", "#a98e54", "#6c7480", "#e2cd92", "#1c1a16", -0.8, 0.3, {"grain_mix": 0.6, "bed_mix": 0.2, "lichen": 0.0})
		"fb_bronze": return Art._paint("#7c8794", "#939aa2", "#5c6d80", "#9aa6b2", "#14181e", -0.8, 0.3, {"grain_mix": 0.6, "bed_mix": 0.2, "lichen": 0.0})      # silver gone dull
		"fb_wood", "fb_char": return Art._paint("#4a3d33", "#5a4838", "#3a3a40", "#8c7862", "#120e0c", -0.6, 0.8, {"bed_mix": 0.1, "lichen": 0.0})
		"fb_cloth": return Art._paint("#1c3a6c", "#26487e", "#122850", "#8fa8cc", "#080f22", -0.8, 0.25, {"bed_mix": 0.0, "lichen": 0.0})
		"fb_glass", "fb_glass_out": return window({"warm": Color("#0e3a58"), "pale": Color("#3f86a8"), "dark": Color("#050d16"), "gain": 0.5, "lived": 0.4})
		"fb_pane_lit": return window({"warm": Color("#ff9a48"), "pale": Color("#ffd9a0"), "gain": 1.5, "lived": 0.55})
		"fb_pane_ice", "fb_live", "fb_lens", "fb_glass_lit": return Art._surf("ice", {"gain": 0.9, "pulse": 0.5, "snow": 0.0, "cell": 0.8})
		"fb_frozen": return Art._surf("ice", {"gain": 0.03, "snow": 1.0, "cell": 0.5, "deep": Color("#22384c"), "thin": Color("#6d8aa2"), "rim": Color("#c4d8e8")})
		"fb_ice": return Art._surf("ice", {"gain": 0.10, "snow": 0.8, "cell": 2.2})
		"fb_pane_fall": return Art._surf("ice", {"gain": 0.05, "snow": 0.9, "cell": 1.6, "deep": Color("#1d4a62"), "thin": Color("#86b2c6")})
		"fb_violet": return Art._surf("ice", {"gain": 0.85, "pulse": 0.6, "snow": 0.0, "cell": 0.8, "deep": Color("#1c1040"), "thin": Color("#7a62c8"), "rim": Color("#dccfff"), "heart": Color("#6a35ff")})
		"fb_glow", "fb_lamp", "fb_ember": return Art._glow("#ff9a48", 2.6)
		"hd_ashlar", "hd_cut", "hd_lime": return dressed(Color(0.50, 0.52, 0.60), Color(0.33, 0.36, 0.45), {"tile": 6.0, "course": Vector2(2.4, 1.2), "streak": 0.7})
		"hd_ashlar_dark" when fresh(): return laid("castle_wall_slates", Color(0.36, 0.44, 0.62), Color(0.24, 0.31, 0.46), {"tile": 3.2, "streak": 0.7, "carve": 1.0})
		"hd_ashlar_dark", "hd_lapis": return dressed(Color(0.33, 0.34, 0.40), Color(0.21, 0.23, 0.30), {"tile": 5.0, "course": Vector2(2.0, 1.0), "streak": 0.7})
		"hd_in": return dressed(Color(0.62, 0.60, 0.64), Color(0.46, 0.45, 0.52), {"tile": 5.0, "course": Vector2(2.4, 1.2), "streak": 0.4})
		"hd_pave": return dressed(Color(0.50, 0.50, 0.56), Color(0.36, 0.37, 0.45), {"tile": 4.0, "gloss": 0.8})
		"hd_floor" when fresh(): return laid("slate_floor_02", Color(0.42, 0.62, 0.80), Color(0.30, 0.46, 0.62), {"tile": 3.4, "gloss": 1.4, "bump": 0.9})
		"hd_floor": return laid("volcanic_herringbone_01", Color(1.2, 1.08, 1.02), Color(0.86, 0.8, 0.84), {"tile": 3.0, "gloss": 1.4, "bump": 0.5})
		"hd_floor_dark": return laid("volcanic_rock_tiles", Color(0.40, 0.37, 0.38), Color(0.27, 0.26, 0.30), {"tile": 2.4, "gloss": 1.6, "bump": 0.35})
		"hd_dark": return Art._paint("#1d1a1a", "#262120", "#17171b", "#5a5048", "#050404", -0.8, 0.5, {"bed_mix": 0.3, "lichen": 0.0})
		"hd_gold", "hd_bronze": return Art._paint("#6e5230", "#8a6a3a", "#463a2c", "#d6aa62", "#140e09", -0.8, 0.3, {"grain_mix": 0.6, "bed_mix": 0.2, "lichen": 0.0})
		"hd_wood", "hd_char": return Art._paint("#33271f", "#3f3026", "#26211f", "#6a543e", "#0c0806", -0.6, 0.8, {"bed_mix": 0.1, "lichen": 0.0})
		"hd_cloth": return Art._paint("#352a22", "#43332a", "#241f20", "#7a624c", "#0c0908", -0.8, 0.25, {"bed_mix": 0.0, "lichen": 0.0})
		"hd_ivory": return Art._paint("#a8a08c", "#b8aa8c", "#8a8880", "#e4dcc4", "#2a2620", -0.8, 0.4, {"bed_mix": 0.2, "lichen": 0.0})
		"hd_glass", "hd_glass_out": return window({"warm": Color("#4a2c14"), "pale": Color("#8a6034"), "dark": Color("#060506"), "gain": 0.5, "lived": 0.35})
		"hd_pane_lit", "hd_glass_lit": return window({"warm": Color("#ffa04c"), "pale": Color("#ffe0a8"), "gain": 1.9, "lived": 0.75})
		"hd_ring": return Art._glow("#d8944a", 0.55)
		"hd_glow", "hd_lamp", "hd_live", "hd_ember", "hd_lens": return Art._glow("#ffc070", 2.8)
		"fb_crag", "hd_crag":
			var m := land_ground("frost" if id.begins_with("fb") else "depths")
			m.set_shader_parameter("prop", 1.0)
			return m
	return null

## For the plain boxes and rods code puts up: the painted materials need edges that only the modelled pieces carry.
static func _metal(c: Color, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = 0.85
	m.roughness = rough
	return m

static func _rug(c: Color) -> StandardMaterial3D:
	var m := _metal(c, 0.95)
	m.metallic = 0.0
	return m

static func _plank(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.85
	m.albedo_texture = load("res://assets/textures/cc0/weathered_planks/weathered_planks_a.jpg")
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * 0.7
	return m

static func land_ground(land: String) -> ShaderMaterial:
	if land == "ashen" or land == "drowned":
		return ground(land == "drowned")
	var m := Art._surf("far_ground", {"rock_a": Art.scan("aeth_rock_a", "BaseColor"), "rock_an": Art.scan("aeth_rock_a", "Normal"), "soil": found("low_tide_rocks", "diff"), "soil_n": found("low_tide_rocks", "nor"), "scan": 0.4, "sea": 0.0,
		"tiles": 1.0, "tile_a": found("volcanic_rock_tiles", "diff"), "tile_n": found("volcanic_rock_tiles", "nor")})
	if fresh():
		if land == "depths":
			m.set_shader_parameter("near_rock", 1.0)
			m.set_shader_parameter("near_a", found("dark_rock_02", "diff"))
			m.set_shader_parameter("near_n", found("dark_rock_02", "nor"))
		else:
			m.set_shader_parameter("drifted", 1.0)
			m.set_shader_parameter("near_n", found("snow_02", "nor"))
			m.set_shader_parameter("near_a", found("snow_02", "diff"))
	m.set_shader_parameter("winter" if land == "frost" else "cave", 1.0)
	for e in ([["dark", "#090e16"], ["mid", "#1c2736"], ["lit", "#3e4f66"], ["dust", "#36424f"]] if land == "frost" else [["dark", "#0b0c12"], ["mid", "#1c1d23"], ["lit", "#3b3b42"], ["dust", "#25262e"]]):
		m.set_shader_parameter(e[0], Color(e[1]))
	m.set_shader_parameter("pave", Vector3(1.5, 1.75, 2.1) if land == "frost" else Vector3(0.86, 0.86, 0.95))
	return m

static func make(id: String) -> Material:
	if id.begins_with("fb_") or id.begins_with("hd_"):
		var q := _north(id)
		return q if q != null else Court.mat(id)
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
		"as_wood": return Art._paint("#372a22", "#443226", "#2a2320", "#6e573f", "#100b09", -0.6, 0.8, {"bed_mix": 0.1, "lichen": 0.0})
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
