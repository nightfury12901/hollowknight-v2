extends RefCounted
## Re-skins the Sanctuary blockout with scanned Megascans surfaces (assets/megascans/surfaces).
## Kit stone materials are shared ShaderMaterials, so swapping their shader in place re-skins
## every wall, floor, arch and pillar built from them at zero extra draw calls. Imported terrain,
## cliff and ruin materials are replaced by resource name, and the Blender monuments' palette
## materials are swapped in monuments.gd. Nothing is moved; collision is untouched.
##
## Each surface is gain-matched: albedo_mul = designed colour (linear) / measured scan average,
## so a wall keeps the colour identity it was designed with and gains the scan's detail.

const SHADER := preload("res://assets/shaders/scan_triplanar.gdshader")
const SURF := "res://assets/megascans/surfaces/"
const GoldenLook := preload("res://scripts/visual/golden_look.gd")

## Measured mean linear albedo of each scan (256 px downsample of the 2K BaseColor).
const AVG := {
	"granite_floor_tiles": Vector3(0.0762, 0.0478, 0.0341),
	"black_slate": Vector3(0.0175, 0.0187, 0.0236),
	"rocky_forest_floor": Vector3(0.1966, 0.1542, 0.1176),
	"nordic_moss": Vector3(0.0487, 0.0437, 0.0041),
	"flagstone_dark": Vector3(0.0888, 0.0791, 0.0663),
	"flagstone_mixed": Vector3(0.1753, 0.1512, 0.1134),
	"flagstone_wall": Vector3(0.2047, 0.1839, 0.1486),
	"old_stone_wall": Vector3(0.2495, 0.1817, 0.1222),
	"stone_wall": Vector3(0.1119, 0.1157, 0.1001),
	"fresh_snow": Vector3(0.6799, 0.6913, 0.7054),
	"trampled_snow": Vector3(0.4809, 0.4756, 0.4763),
}
const SNOW_COLOUR := Color("#dfe6ee")
const MOSS_COLOUR := Color("#56683e")

## kit material -> [surface, designed colour (sRGB), tile metres, top ("moss"/"snow"/""), top amount, normal strength]
const KIT := {
	"granite":      ["stone_wall",          Color("#7e7a72"), 2.5, "moss", 0.3, 1.0],
	"granite_pale": ["old_stone_wall",      Color("#c2b294"), 2.0, "moss", 0.2, 0.9, Vector2(2.2, 0.9)],
	"granite_dark": ["flagstone_wall",      Color("#57544e"), 2.0, "moss", 0.26, 1.0],
	"paving":       ["flagstone_dark",      Color("#6d6b66"), 2.0, "",     0.0, 1.0],
	"rubble":       ["rocky_forest_floor",  Color("#6b6964"), 1.6, "snow", 0.3, 1.1],
	"archive":      ["flagstone_wall",      Color("#6f665a"), 2.0, "moss", 0.08, 1.0],
	"archive_dark": ["flagstone_wall",      Color("#4e463e"), 2.0, "",     0.0, 1.0],
	"frost":        ["rocky_forest_floor",  Color("#9aa6b4"), 2.0, "snow", 0.6, 1.0],
	"snow":         ["fresh_snow",          SNOW_COLOUR,      2.0, "",     0.0, 0.9],
}

## imported environment material -> same layout
const ENV := {
	# Cliffs read as layered slate rock (not forest floor), with snow only on ledges: the 8th
	# field is top_sharp (1.2 = snow settles on flat-ish faces, steep faces stay bare rock).
	"MAT_Cliff_Rock":     ["black_slate",         Color("#6a707c"), 7.0, "snow", 0.34, 1.7, Vector2.ZERO, 1.2],
	"MAT_Terrain_Ground": ["rocky_forest_floor",  Color("#7c808c"), 3.5, "snow", 0.5, 1.0, Vector2.ZERO, 1.6],
	"MAT_Env_Stone":      ["rocky_forest_floor",  Color("#a49a88"), 2.4, "moss", 0.22, 1.1],
}

## Blender monument palette names that are stone (others are metal / bronze and keep flat PBR).
const MONUMENT_STONE := {
	"k2_stone": "old_stone_wall", "k2_bone": "old_stone_wall", "stone_arch": "flagstone_wall",
	"stone_column": "old_stone_wall", "stone_bone": "old_stone_wall", "stone_plate": "flagstone_wall",
	"stone_colossus": "old_stone_wall",
	"sv_lime": "old_stone_wall", "sv_lime_dark": "flagstone_wall", "sv_ashlar": "old_stone_wall", "sv_slate": "black_slate",
	"sv_floor": "old_stone_wall",
	"sr_lime": "old_stone_wall", "sr_lime_dark": "flagstone_wall", "sr_ashlar": "stone_wall", "sr_slate": "black_slate",
	"sr_snow": "fresh_snow",
	"k2_joint": "black_slate", "stone_joint": "black_slate", "k2_slate": "black_slate", "stone_shadow": "black_slate",
}

static func _tex(id: String, map: String) -> Texture2D:
	var p := SURF + id + "/" + id + "_" + map + ".jpg"
	return load(p) as Texture2D if ResourceLoader.exists(p) else null

static func _gain(id: String, colour: Color) -> Vector3:
	var avg: Vector3 = AVG.get(id, Vector3(0.18, 0.18, 0.18))
	var lin := colour.srgb_to_linear()
	return Vector3(lin.r / maxf(avg.x, 0.002), lin.g / maxf(avg.y, 0.002), lin.b / maxf(avg.z, 0.002))

static func configure(m: ShaderMaterial, row: Array) -> void:
	var id: String = row[0]
	m.shader = SHADER
	m.set_shader_parameter("albedo_tex", _tex(id, "BaseColor"))
	m.set_shader_parameter("normal_tex", _tex(id, "Normal"))
	m.set_shader_parameter("rough_tex", _tex(id, "Roughness"))
	m.set_shader_parameter("ao_tex", _tex(id, "AO"))
	m.set_shader_parameter("tint", Color.WHITE)
	m.set_shader_parameter("albedo_mul", _gain(id, row[1]))
	m.set_shader_parameter("tile_m", row[2])
	m.set_shader_parameter("normal_strength", row[5])
	m.set_shader_parameter("ashlar_size", row[6] if row.size() > 6 else Vector2.ZERO)
	if row.size() > 7:
		m.set_shader_parameter("top_sharp", row[7])
		m.set_shader_parameter("macro_variation", 0.45)
	var top: String = row[3]
	m.set_shader_parameter("top_amount", row[4] if top != "" else 0.0)
	m.set_shader_parameter("top_is_snow", top == "snow")
	if GoldenLook.on():
		var wall: bool = id.contains("wall") or id.contains("flagstone") or id.contains("granite")
		m.set_shader_parameter("ivory", 0.88 if wall else (0.45 if id == "black_slate" and float(row[2]) < 3.0 else 0.0))
	m.set_shader_parameter("is_snow", id == "fresh_snow")
	if top == "snow" and _tex("trampled_snow", "BaseColor") != null:
		# terrain gets the trampled scan (4 m tile), rocks and ruins the fresh one (2 m)
		var sid := "trampled_snow" if row[2] >= 3.0 else "fresh_snow"
		m.set_shader_parameter("top_snow_tex", true)
		m.set_shader_parameter("top_albedo", _tex(sid, "BaseColor"))
		m.set_shader_parameter("top_normal", _tex(sid, "Normal"))
		m.set_shader_parameter("top_tile_m", 4.0 if sid == "trampled_snow" else 2.0)
		m.set_shader_parameter("top_mul", _gain(sid, SNOW_COLOUR))
	if top == "moss":
		m.set_shader_parameter("top_albedo", _tex("nordic_moss", "BaseColor"))
		m.set_shader_parameter("top_normal", _tex("nordic_moss", "Normal"))
		m.set_shader_parameter("top_mul", _gain("nordic_moss", MOSS_COLOUR))

static func make(row: Array, name: String = "") -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.resource_name = name
	configure(m, row)
	return m

static func ready() -> bool:
	return _tex("flagstone_wall", "BaseColor") != null and _tex("old_stone_wall", "BaseColor") != null \
		and _tex("flagstone_dark", "BaseColor") != null and _tex("black_slate", "BaseColor") != null

## A scanned replacement for a monument palette material, or null if that colour is not stone.
static func monument_material(palette_name: String, colour: Color) -> ShaderMaterial:
	if not MONUMENT_STONE.has(palette_name) or not ready():
		return null
	var id: String = MONUMENT_STONE[palette_name]
	var joint := palette_name.contains("joint") or palette_name.contains("slate") or palette_name.contains("shadow")
	if palette_name == "sr_snow":
		return make([id, colour, 2.0, "", 0.0, 0.8], palette_name + "_Scan")
	if palette_name.begins_with("sr_"):
		# Region kit, outdoors: the same weathered stone, with snow settling on true tops.
		var row2: Array = [id, colour, 1.8, "" if joint else "snow", 0.0 if joint else 0.22, 1.0]
		if palette_name == "sr_ashlar":
			row2.append(Vector2(1.3, 0.55))
		var sm2 := make(row2, palette_name + "_Scan")
		sm2.set_shader_parameter("vcol_weather", 1.0)
		sm2.set_shader_parameter("grime", 0.4)
		return sm2
	if palette_name.begins_with("sv_"):
		# Sanctum v2: coursed ashlar on the wall fields, light moss only on true tops, and the
		# baked weathering (occlusion, worn arrises, damp feet).
		var row: Array = [id, colour, 1.6, "" if (joint or palette_name == "sv_floor") else "moss", 0.0 if palette_name == "sv_floor" else 0.06, 1.0]
		if palette_name == "sv_ashlar":
			row.append(Vector2(1.25, 0.52))
		var sm := make(row, palette_name + "_Scan")
		sm.set_shader_parameter("vcol_weather", 1.0)
		sm.set_shader_parameter("grime", 0.45)
		if palette_name == "sv_floor":
			sm.set_shader_parameter("rough_mul", 0.72)   # worn smooth by feet: a faint sheen
		return sm
	return make([id, colour, 1.8, "" if joint else "moss", 0.14, 0.9], palette_name + "_Scan")

## Returns {"kit": n, "env_surfaces": n}.
static func apply(kit_mats: Dictionary, env_root: Node) -> Dictionary:
	var out := {"kit": 0, "env_surfaces": 0}
	if not ready():
		return out
	var painted: bool = load("res://scripts/world/interior_art.gd").on()
	for key in KIT:
		if painted and key in ["archive", "archive_dark", "paving"]:
			continue   # already painted by the interior kit
		var m = kit_mats.get(key)
		if m is ShaderMaterial:
			configure(m, KIT[key])
			out["kit"] += 1
	if env_root == null:
		return out
	var made := {}
	for key in ENV:
		made[key] = make(ENV[key], key + "_Scan")
	made["MAT_Terrain_Ground"].set_shader_parameter("melt_cover", 1.0)
	if GoldenLook.on() and not OS.get_cmdline_user_args().has("--old-cliffs") and _tex("aeth_rock_a", "Normal") != null:
		made["MAT_Terrain_Ground"].set_shader_parameter("cliff_alb", _tex("aeth_rock_a", "BaseColor"))
		made["MAT_Terrain_Ground"].set_shader_parameter("cliff_nrm", _tex("aeth_rock_a", "Normal"))
		made["MAT_Terrain_Ground"].set_shader_parameter("cliff_scan", 1.0)
	if GoldenLook.on():
		# Pale warm limestone cliffs with grass on their ledges, not blue slate.
		(made["MAT_Cliff_Rock"] as ShaderMaterial).set_shader_parameter("albedo_mul", _gain("black_slate", Color("#a99c8a")))
		(made["MAT_Cliff_Rock"] as ShaderMaterial).set_shader_parameter("melt_cover", 0.75)
		(made["MAT_Cliff_Rock"] as ShaderMaterial).set_shader_parameter("paint", 0.9)
		(made["MAT_Cliff_Rock"] as ShaderMaterial).set_shader_parameter("normal_strength", 1.1)
		# The cliffs are big plain blocks: painted bedding, seams and grassy ledges give them scale.
		made["MAT_Cliff_Rock"] = load("res://scripts/world/sanctuary/courtyard_art.gd").mat("hc_cliff")
		(made["MAT_Terrain_Ground"] as ShaderMaterial).set_shader_parameter("albedo_mul", _gain("rocky_forest_floor", Color("#9c8d76")))
	var seen := {}
	for gi in env_root.find_children("*", "GeometryInstance3D", true, false):
		var mesh: Mesh = null
		if gi is MeshInstance3D:
			mesh = (gi as MeshInstance3D).mesh
		elif gi is MultiMeshInstance3D and (gi as MultiMeshInstance3D).multimesh != null:
			mesh = (gi as MultiMeshInstance3D).multimesh.mesh
		if mesh == null:
			continue
		for i in mesh.get_surface_count():
			var cur: Material = mesh.surface_get_material(i)
			if gi is MeshInstance3D and (gi as MeshInstance3D).get_surface_override_material(i) != null:
				cur = (gi as MeshInstance3D).get_surface_override_material(i)
			if cur == null or not made.has(cur.resource_name):
				continue
			if gi is MeshInstance3D:
				(gi as MeshInstance3D).set_surface_override_material(i, made[cur.resource_name])
			elif not seen.has(mesh):
				mesh.surface_set_material(i, made[cur.resource_name])
			out["env_surfaces"] += 1
		seen[mesh] = true
	return out
