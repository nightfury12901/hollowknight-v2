extends RefCounted
## Vareth construction kit, layered on the shared Kit (kit.gd):
##  - the Vareth palette for the shared kit material names (green-black slate, civic stone, copper)
##    plus Vareth-only materials (bark, leaves, timber, root scars, sap, corruption);
##  - instanced scattering: every repeated prop/tree is a MultiMesh in 32 m chunks with a
##    visibility range, trunks get simple cylinder colliders;
##  - forest and ground-cover requests are queued and resolved in finish(), after every location
##    has registered its clearings, so nothing grows through authored architecture or paths;
##  - water ribbons/planes and atmosphere (leaf fall, drizzle, motes).

const ScanReskin := preload("res://scripts/world/sanctuary/scan_reskin.gd")
const TREES := "res://assets/vareth/trees/"          # v1 (kept as fallback)
const TREES2 := "res://assets/environment/vareth/trees/"  # v2 forest (tools/blender/build_vareth_forest.py)
const TREETEX := "res://assets/environment/vareth/trees/textures/"
const MEGA := "res://assets/megascans/vareth/"
const MEGA_S := "res://assets/megascans/sanctuary/"
const SURF := "res://assets/megascans/surfaces/"
const CHUNK := 32.0

var region: Node3D
var kit
var terrain
var mats: Dictionary = {}
var instance_count := 0
var _batches: Dictionary = {}      # path -> {"xf": Array[Transform3D], "vis": float, "shadow": bool}
var _colliders: Array = []          # [Vector3 base, radius, height]
var _clear: Array = []              # Vector3(x, z, r)
var _forest_requests: Array = []
var _cover_requests: Array = []
var _scene_cache: Dictionary = {}
var _fx_root: Node3D
var rng := RandomNumberGenerator.new()
var _cluster := FastNoiseLite.new()     # forest density: groves, thickets and clearings
var _log_boxes: Array = []              # [Transform3D, Vector3 size] colliders for authored logs

const VarethArt := preload("res://scripts/world/vareth/vareth_art.gd")

func _init(region_node: Node3D, base_kit, vterrain) -> void:
	region = region_node
	kit = base_kit
	terrain = vterrain
	rng.seed = 4401
	_cluster.seed = 77
	_cluster.frequency = 0.022
	_cluster.fractal_octaves = 2
	_make_materials()

# ================================================================================ MATERIALS ====
func _scan(id: String, colour: Color, tile: float, top: String = "", amount: float = 0.0, nstr: float = 1.0, ashlar: Vector2 = Vector2.ZERO) -> ShaderMaterial:
	var row: Array = [id, colour, tile, top, amount, nstr]
	if ashlar != Vector2.ZERO:
		row.append(ashlar)
	return ScanReskin.make(row, "v_" + id)

func _make_materials() -> void:
	var have := ScanReskin.ready()
	if have:
		# Vareth palette on the shared names: green-black slate, mossy civic stone, copper patina.
		var table := {
			"granite": _scan("stone_wall", Color("#5a5850"), 2.5, "moss", 0.55, 1.1),
			"granite_pale": _scan("old_stone_wall", Color("#8f8a74"), 2.0, "moss", 0.45, 0.9, Vector2(1.8, 0.8)),
			"granite_dark": _scan("black_slate", Color("#3a3832"), 2.2, "moss", 0.4, 1.0, Vector2(1.4, 0.6)),
			"paving": _scan("flagstone_mixed", Color("#6b6a58"), 3.0, "moss", 0.3, 1.0),
			"rubble": _scan("rocky_forest_floor", Color("#5a5c4e"), 1.6, "moss", 0.5, 1.1),
			"archive": _scan("flagstone_wall", Color("#6e6250"), 2.0, "moss", 0.15, 1.0),
			"archive_dark": _scan("flagstone_wall", Color("#3e382e"), 2.0, "", 0.0, 1.0),
		}
		for key in table:
			kit.mats[key] = table[key]
		mats["copper"] = _scan("oxidized_copper_sheet", Color("#5a6c56"), 2.0, "", 0.0, 1.0)   # aged bronze under verdigris (was a flat neon teal)
		# The Rootbound halls: coursed old stone, damp and mossy, light enough to read in torchlight.
		mats["wet_stone"] = _scan("flagstone_wall", Color("#57544a"), 2.0, "moss", 0.32, 1.15, Vector2(1.5, 0.6))
		mats["civic"] = table["granite_pale"]
		mats["slate"] = table["granite_dark"]
	else:
		mats["copper"] = kit.flat(Color("#4f8a72"), 0.5, 0.6)
		mats["wet_stone"] = kit.m("granite_dark")
		mats["civic"] = kit.m("granite_pale")
		mats["slate"] = kit.m("granite_dark")
	kit.mats["bronze"] = kit.flat(Color("#8a6a3a"), 0.45, 0.85)
	kit.mats["verdigris"] = mats["copper"]
	var bark := ShaderMaterial.new()
	bark.shader = load("res://assets/shaders/vareth_bark.gdshader")
	mats["v_bark"] = bark
	var bark_dark: ShaderMaterial = bark.duplicate()
	bark_dark.set_shader_parameter("bark_a", Color("#1d1814"))
	bark_dark.set_shader_parameter("bark_b", Color("#0c0a09"))
	bark_dark.set_shader_parameter("moss_amount", 0.15)
	bark_dark.set_shader_parameter("corrupt", 0.6)
	mats["v_bark_dark"] = bark_dark
	var corrupt: ShaderMaterial = bark.duplicate()
	corrupt.set_shader_parameter("corrupt", 1.0)
	corrupt.set_shader_parameter("moss_amount", 0.0)
	mats["v_corrupt"] = corrupt
	var timber: ShaderMaterial = bark.duplicate()
	timber.set_shader_parameter("bark_a", Color("#6a5038"))
	timber.set_shader_parameter("bark_b", Color("#3e2c1e"))
	timber.set_shader_parameter("furrow_scale", 3.0)
	timber.set_shader_parameter("moss_amount", 0.2)
	mats["timber"] = timber
	var timber_dark: ShaderMaterial = timber.duplicate()
	timber_dark.set_shader_parameter("bark_a", Color("#3e2e22"))
	timber_dark.set_shader_parameter("bark_b", Color("#22180f"))
	mats["timber_dark"] = timber_dark
	var shingle: ShaderMaterial = timber.duplicate()
	shingle.set_shader_parameter("bark_a", Color("#4a4032"))
	shingle.set_shader_parameter("bark_b", Color("#2a241c"))
	shingle.set_shader_parameter("moss_amount", 0.6)
	shingle.set_shader_parameter("furrow_scale", 6.0)
	mats["shingle"] = shingle
	kit.mats["wood"] = timber
	kit.mats["wood_pale"] = timber
	var leaf := ShaderMaterial.new()
	leaf.shader = load("res://assets/shaders/vareth_leaf.gdshader")
	leaf.set_shader_parameter("leaf_tex", load("res://assets/vareth/textures/leaf_atlas.png"))
	leaf.set_shader_parameter("leaf_nrm", load("res://assets/vareth/textures/leaf_atlas_n.png"))
	mats["v_leaf"] = leaf
	var gold: ShaderMaterial = leaf.duplicate()
	gold.set_shader_parameter("tint", Color("#d8e08a"))
	gold.set_shader_parameter("tint_b", Color("#ffcf6a"))
	gold.set_shader_parameter("variation", 0.6)
	mats["v_leaf_gold"] = gold
	# v2 forest materials (scanned bark on constant-texel UVs; branchlet cards from Mobile Trees)
	var bark_tex: Texture2D = load(TREETEX + "bark_albedo.png") if ResourceLoader.exists(TREETEX + "bark_albedo.png") else null
	if bark_tex != null:
		var bu: ShaderMaterial = bark.duplicate()
		for m: ShaderMaterial in [bark, bark_dark, corrupt]:
			m.set_shader_parameter("grain_on", true)
			m.set_shader_parameter("grain_tex", bark_tex)
			m.set_shader_parameter("grain_nrm", load(TREETEX + "bark_normal.png"))
		bu.set_shader_parameter("use_tex", true)
		bu.set_shader_parameter("use_uv", true)
		bu.set_shader_parameter("bark_tex", bark_tex)
		bu.set_shader_parameter("bark_nrm", load(TREETEX + "bark_normal.png"))
		bu.set_shader_parameter("bark_a", Color("#5a4a3a"))
		bu.set_shader_parameter("bark_b", Color("#16110d"))
		bu.set_shader_parameter("moss", Color("#2c3e18"))
		bu.set_shader_parameter("moss_amount", 0.32)
		mats["v_bark_uv"] = bu
		var bud: ShaderMaterial = bu.duplicate()
		bud.set_shader_parameter("bark_a", Color("#2a221c"))
		bud.set_shader_parameter("bark_b", Color("#0a0807"))
		bud.set_shader_parameter("moss_amount", 0.12)
		bud.set_shader_parameter("corrupt", 0.35)
		mats["v_bark_uv_dark"] = bud
		var cu: ShaderMaterial = bu.duplicate()
		cu.set_shader_parameter("bark_a", Color("#14100f"))
		cu.set_shader_parameter("bark_b", Color("#040304"))
		cu.set_shader_parameter("moss_amount", 0.0)
		cu.set_shader_parameter("corrupt", 0.9)
		mats["v_corrupt_uv"] = cu
	else:
		mats["v_bark_uv"] = bark
		mats["v_bark_uv_dark"] = bark_dark
		mats["v_corrupt_uv"] = corrupt
	var br := ShaderMaterial.new()
	br.shader = leaf.shader
	br.set_shader_parameter("primary_uv", true)
	br.set_shader_parameter("leaf_tex", load(TREETEX + "branchlet_albedo.png") if ResourceLoader.exists(TREETEX + "branchlet_albedo.png") else null)
	br.set_shader_parameter("tint", Color("#557e44"))
	br.set_shader_parameter("tint_b", Color("#86a24e"))
	br.set_shader_parameter("variation", 0.45)
	br.set_shader_parameter("backlight", Color("#3a5a1c"))
	br.set_shader_parameter("alpha_cut", 0.4)
	mats["v_branchlet"] = br
	var brg: ShaderMaterial = br.duplicate()
	brg.set_shader_parameter("tint", Color("#c8c46a"))
	brg.set_shader_parameter("tint_b", Color("#f0c860"))
	brg.set_shader_parameter("variation", 0.6)
	brg.set_shader_parameter("backlight", Color("#6a5a1c"))
	mats["v_branchlet_gold"] = brg
	var brw: ShaderMaterial = br.duplicate()
	brw.set_shader_parameter("tint", Color("#5a4a30"))
	brw.set_shader_parameter("tint_b", Color("#7a5a3a"))
	brw.set_shader_parameter("variation", 0.5)
	brw.set_shader_parameter("backlight", Color("#2a1a10"))
	mats["v_branchlet_wither"] = brw
	mats["v_glow_amber"] = kit.flat(Color("#8a5a2a"), 0.3, 0.0, Color("#ff9a3a"), 1.2)
	mats["v_scar"] = kit.flat(Color("#a8946c"), 0.85, 0.0, Color("#4a3c24"), 0.04)   # fresh-cut wood (was glowing white in shade)
	mats["v_sap"] = kit.flat(Color("#f0e8c0"), 0.3, 0.0, Color("#ffe8a0"), 2.0)
	mats["v_cap"] = kit.flat(Color("#e8d6a8"), 0.6, 0.0, Color("#ffc878"), 0.6)   # warm cap on interactables
	mats["v_cloth"] = kit.flat(Color("#5a4630"), 0.95)
	mats["v_cloth_green"] = kit.flat(Color("#3a5034"), 0.95)
	mats["v_cloth_red"] = kit.flat(Color("#6a2e22"), 0.95)
	mats["v_bronze"] = kit.mats["bronze"]
	mats["v_iron"] = kit.flat(Color("#2a2826"), 0.55, 0.8)
	mats["v_herb"] = kit.flat(Color("#5a6a34"), 0.9)
	var thatch: ShaderMaterial = timber.duplicate()
	thatch.set_shader_parameter("bark_a", Color("#8a7448"))
	thatch.set_shader_parameter("bark_b", Color("#4a3a22"))
	thatch.set_shader_parameter("furrow_scale", 5.0)
	thatch.set_shader_parameter("moss_amount", 0.35)
	mats["thatch"] = thatch
	mats["v_pollen"] = kit.flat(Color("#e0f0a0"), 0.4, 0.0, Color("#c8f07a"), 1.6)
	mats["v_glow_teal"] = kit.m("rune_teal")
	mats["v_glow_violet"] = kit.flat(Color("#4a2a70"), 0.3, 0.0, Color("#8a4ae0"), 1.0)
	mats["v_lamp"] = kit.flat(Color("#ffc070"), 0.4, 0.0, Color("#ffa040"), 2.2)
	# Blender arch-kit names (tools/blender/build_vareth_arch.py)
	mats["v_civic"] = mats["civic"]
	mats["v_slate"] = mats["slate"]
	mats["v_copper"] = mats["copper"]
	if VarethArt.on():
		VarethArt.materials(self)

func m(id: String) -> Material:
	if mats.has(id):
		return mats[id]
	return kit.m(id)

func ground_material() -> ShaderMaterial:
	var g := ShaderMaterial.new()
	g.shader = load("res://assets/shaders/vareth_ground.gdshader")
	var tex := func(id: String, map: String) -> Texture2D:
		var p := SURF + id + "/" + id + "_" + map + ".jpg"
		return load(p) as Texture2D if ResourceLoader.exists(p) else null
	g.set_shader_parameter("ground_albedo", tex.call("mossy_forest_floor", "BaseColor"))
	g.set_shader_parameter("ground_normal", tex.call("mossy_forest_floor", "Normal"))
	# Rock faces: layered slate at cliff scale (forest-floor pebbles on a 20 m wall read as tiling).
	var rock_id := "black_slate" if not OS.get_cmdline_user_args().has("--no-region-kit") else "rocky_forest_floor"
	g.set_shader_parameter("rock_albedo", tex.call(rock_id, "BaseColor"))
	g.set_shader_parameter("rock_normal", tex.call(rock_id, "Normal"))
	# The slate scan is close to a plain black sheet; the painted cliffs take their relief from bedded stone.
	# Rock, not masonry, where the photographed cliff is there (`--old-cliffs` goes back).
	var bed := "aeth_rock_b" if tex.call("aeth_rock_b", "Normal") != null and not OS.get_cmdline_user_args().has("--old-cliffs") else "old_stone_wall"
	g.set_shader_parameter("cliff_albedo", tex.call(bed, "BaseColor"))
	g.set_shader_parameter("cliff_normal", tex.call(bed, "Normal"))
	g.set_shader_parameter("cliff_big", 1.0 if bed == "aeth_rock_b" else 0.0)
	if rock_id == "black_slate":
		g.set_shader_parameter("rock_tile", 7.5)
	g.set_shader_parameter("moss_albedo", tex.call("nordic_moss", "BaseColor"))
	g.set_shader_parameter("moss_normal", tex.call("nordic_moss", "Normal"))
	g.set_shader_parameter("path_albedo", tex.call("flagstone_mixed", "BaseColor"))
	g.set_shader_parameter("path_normal", tex.call("flagstone_mixed", "Normal"))
	# Region pass 6: the slate read as a black void in shade; lifted, a little cooler and greener.
	g.set_shader_parameter("rock_mul", Vector3(2.35, 2.45, 2.3) if rock_id == "black_slate" else Vector3(0.55, 0.6, 0.58))
	g.set_shader_parameter("moss_mul", Vector3(1.6, 1.7, 2.6))
	g.set_shader_parameter("path_mul", Vector3(0.75, 0.75, 0.7))
	if rock_id == "black_slate":
		g.set_shader_parameter("floor_detail", 1.0)
		g.set_shader_parameter("moss_amount", 0.38)
		# Emerald, not olive: the moss tint had drifted yellow-grey.
		g.set_shader_parameter("moss_mul", Vector3(1.3, 1.75, 1.45))
	const CC0 := "res://assets/textures/cc0/"
	if ResourceLoader.exists(CC0 + "forest_leaves_03/forest_leaves_03_a.jpg") and not OS.get_cmdline_user_args().has("--no-scans"):
		g.set_shader_parameter("scans", 1.0)
		for row in [["litter_albedo", "forest_leaves_03", "a"], ["mud_albedo", "brown_mud_leaves_01", "a"], ["mud_normal", "brown_mud_leaves_01", "n"],
				["sett_albedo", "mossy_cobblestone", "a"], ["sett_normal", "mossy_cobblestone", "n"]]:
			g.set_shader_parameter(row[0], load(CC0 + row[1] + "/" + row[1] + "_" + row[2] + ".jpg"))
	mats["ground"] = g
	return g

## Rebinds Blender material names (v_bark, v_leaf, ...) to Vareth materials on an instance.
func bind(node: Node) -> void:
	for n in node.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var sm := mi.mesh.surface_get_material(i)
			if sm == null:
				continue
			var key := String(sm.resource_name)
			if mats.has(key):
				mi.set_surface_override_material(i, mats[key])

func _bound_mesh(path: String) -> Array:
	# [mesh (materials rebound in a duplicate), local transform] for every MeshInstance in a GLB
	if _scene_cache.has(path):
		return _scene_cache[path]
	var out: Array = []
	if not ResourceLoader.exists(path):
		_scene_cache[path] = out
		return out
	var src := (load(path) as PackedScene).instantiate()
	for n in src.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var mesh: Mesh = mi.mesh.duplicate()
		for i in mesh.get_surface_count():
			var sm := mesh.surface_get_material(i)
			if sm != null and mats.has(String(sm.resource_name)):
				mesh.surface_set_material(i, mats[String(sm.resource_name)])
			elif sm is BaseMaterial3D and (sm as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				var c := (sm as BaseMaterial3D).duplicate() as BaseMaterial3D
				c.cull_mode = BaseMaterial3D.CULL_DISABLED
				c.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				c.alpha_scissor_threshold = 0.45
				mesh.surface_set_material(i, c)
		# Leaf cards are split off: they draw but cast no shadow; a low-poly blob proxy built from
		# their clusters casts the canopy's shadow instead (leaf cards cost ~35 ms in the shadow pass).
		var leaf_ids: Array = []
		for i in mesh.get_surface_count():
			var m := mesh.surface_get_material(i)
			if m is ShaderMaterial and (m as ShaderMaterial).shader != null and String((m as ShaderMaterial).shader.resource_path).contains("vareth_leaf"):
				leaf_ids.append(i)
		if leaf_ids.is_empty() or not (mesh is ArrayMesh):
			out.append([mesh, mi.transform, "all"])
			continue
		var solid := ArrayMesh.new()
		var leaf := ArrayMesh.new()
		var pts := PackedVector3Array()
		for i in mesh.get_surface_count():
			var arr: Array = mesh.surface_get_arrays(i)
			var target: ArrayMesh = leaf if i in leaf_ids else solid
			target.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			target.surface_set_material(target.get_surface_count() - 1, mesh.surface_get_material(i))
			if i in leaf_ids:
				pts.append_array(arr[Mesh.ARRAY_VERTEX] as PackedVector3Array)
		if solid.get_surface_count() > 0:
			out.append([solid, mi.transform, "all"])
		out.append([leaf, mi.transform, "no_shadow"])
		out.append([_leaf_shadow_proxy(pts), mi.transform, "shadow_only"])
	src.free()
	_scene_cache[path] = out
	return out

const PROXY_CELL := 2.2

## Shadow-only canopy: one low-poly ellipsoid per occupied 2.2 m cell of leaf vertices.
func _leaf_shadow_proxy(pts: PackedVector3Array) -> ArrayMesh:
	var cells := {}
	for p in pts:
		var key := Vector3i(floori(p.x / PROXY_CELL), floori(p.y / PROXY_CELL), floori(p.z / PROXY_CELL))
		if not cells.has(key):
			cells[key] = [Vector3.ZERO, 0]
		var c: Array = cells[key]
		c[0] = (c[0] as Vector3) + p
		c[1] = int(c[1]) + 1
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var seg := 6
	var rings := 4
	for key in cells:
		var c: Array = cells[key]
		if int(c[1]) < 12:
			continue
		var centre: Vector3 = (c[0] as Vector3) / float(c[1])
		var r := PROXY_CELL * clampf(0.45 + float(c[1]) / 220.0, 0.45, 0.8)
		for ri in range(rings):
			var a0 := PI * float(ri) / float(rings)
			var a1 := PI * float(ri + 1) / float(rings)
			for si in range(seg):
				var b0 := TAU * float(si) / float(seg)
				var b1 := TAU * float(si + 1) / float(seg)
				var q := [Vector3(sin(a0) * cos(b0), cos(a0) * 0.7, sin(a0) * sin(b0)), Vector3(sin(a1) * cos(b0), cos(a1) * 0.7, sin(a1) * sin(b0)),
					Vector3(sin(a1) * cos(b1), cos(a1) * 0.7, sin(a1) * sin(b1)), Vector3(sin(a0) * cos(b1), cos(a0) * 0.7, sin(a0) * sin(b1))]
				for idx in [0, 1, 2, 0, 2, 3]:
					st.add_vertex(centre + (q[idx] as Vector3) * r)
	var m := st.commit()
	if m.get_surface_count() > 0:
		var sm := StandardMaterial3D.new()
		sm.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.surface_set_material(0, sm)
	return m

# ================================================================================ SCATTER ======
func clear(center: Vector2, radius: float) -> void:
	_clear.append(Vector3(center.x, center.y, radius))

func is_clear(x: float, z: float, pad: float = 0.0) -> bool:
	for c in _clear:
		var cc: Vector3 = c
		if Vector2(x - cc.x, z - cc.y).length() < cc.z + pad:
			return false
	return true

## Adds one instance of a GLB to the batched MultiMesh set.
func add(path: String, xf: Transform3D, vis: float = 160.0, shadow: bool = true) -> void:
	if VarethArt.on() and path.contains("icelandic_moss"):
		return   # pale scan clumps read as litter; vareth_art.gd grows real undergrowth instead
	if VarethArt.on():
		var swap: Array = VarethArt.swap(path, xf)
		if swap.is_empty():
			return
		path = swap[0]
		xf = swap[1]
	if not _batches.has(path):
		_batches[path] = {"xf": [], "vis": vis, "shadow": shadow}
	(_batches[path]["xf"] as Array).append(xf)
	instance_count += 1

func xf_at(pos: Vector3, yaw: float, s: float, tilt: Vector3 = Vector3.ZERO) -> Transform3D:
	var b := Basis.from_euler(Vector3(tilt.x, yaw, tilt.z)).scaled(Vector3.ONE * s)
	return Transform3D(b, pos)

## v1 kind names (used by the locations) -> v2 families; each call picks one variant.
const TREE_FAMILY := {
	"broadleaf_giant_a": ["giant_a", "giant_c", "buttress_giant"],
	"broadleaf_giant_b": ["giant_b", "giant_a", "buttress_giant", "oak_wide"],
	"elder_beech": ["elder_beech"],
	"broadleaf_mid_a": ["mid_a", "tall_a", "twisted_a", "partdead_a", "oak_wide", "beech_lean", "column_ash", "coppice"],
	"broadleaf_mid_b": ["mid_b", "tall_b", "twisted_b", "beech_lean", "coppice", "snag_broken"],
	"broadleaf_young": ["young"],
	"dead_blackened": ["dead_blackened", "partdead_a", "snag_broken"],
}
## Trunk radius (m) at scale 1 for colliders.
const TREE_R := {"giant_a": 1.9, "giant_b": 2.3, "giant_c": 2.0, "elder_beech": 3.4, "tall_a": 0.55, "tall_b": 0.48,
	"twisted_a": 0.95, "twisted_b": 0.8, "mid_a": 0.75, "mid_b": 0.55, "young": 0.26, "partdead_a": 1.1,
	"dead_blackened": 0.8, "corrupt_a": 1.2, "corrupt_b": 0.9,
	"oak_wide": 1.3, "beech_lean": 0.9, "snag_broken": 1.15, "coppice": 0.5, "column_ash": 0.62, "buttress_giant": 2.8,
	"broadleaf_giant_a": 1.9, "broadleaf_giant_b": 2.3, "broadleaf_mid_a": 0.75, "broadleaf_mid_b": 0.55, "broadleaf_young": 0.28}

## How corrupted the ground is here (0..1), from the terrain's corruption centres.
func corruption_at(x: float, z: float) -> float:
	var c := 0.0
	for p in terrain.CORRUPT:
		var v: Vector3 = p
		var d := Vector2(x - v.x, z - v.y).length()
		c = maxf(c, 1.0 - smoothstep(v.z * 0.5, v.z * 1.6, d))
	return c

func _tree_path(kind: String, x: float, z: float) -> String:
	var name := kind
	if TREE_FAMILY.has(kind):
		var fam: Array = TREE_FAMILY[kind]
		name = fam[rng.randi() % fam.size()]
		if kind != "elder_beech" and rng.randf() < corruption_at(x, z) * 0.8:
			name = "corrupt_a" if TREE_R.get(name, 1.0) > 0.85 else "corrupt_b"
	if ResourceLoader.exists(TREES2 + name + ".glb"):
		return TREES2 + name + ".glb"
	return TREES + kind + ".glb"

## A tree on the ground (sunk slightly so buttress roots bite), with a trunk collider.
func tree(kind: String, x: float, z: float, s: float = 1.0, yaw: float = -1.0, sink: float = 0.4) -> void:
	var y: float = terrain.height_at(x, z) - sink * s
	if yaw < 0.0:
		yaw = rng.randf() * TAU
	var path := _tree_path(kind, x, z)
	add(path, xf_at(Vector3(x, y, z), yaw, s), TREE_VIS)
	var r: float = TREE_R.get(path.get_file().get_basename(), 0.6)
	_colliders.append([Vector3(x, y, z), r * s * 1.05, 14.0 * s])

## Queues a forest fill over a rectangle (resolved in finish()).
func forest(from: Vector2, to: Vector2, spacing: float, kinds: Dictionary, scale_range: Vector2 = Vector2(0.85, 1.2), avoid_road: float = 5.0) -> void:
	_forest_requests.append({"from": from, "to": to, "spacing": spacing, "kinds": kinds, "scale": scale_range, "road": avoid_road})

## Queues ground cover (ferns, moss, rocks, roots, logs) over a rectangle.
func cover(from: Vector2, to: Vector2, density: float, ids: Dictionary) -> void:
	_cover_requests.append({"from": from, "to": to, "density": density, "ids": ids})

func _pick(kinds: Dictionary) -> String:
	var total := 0.0
	for k in kinds:
		total += float(kinds[k])
	var r := rng.randf() * total
	for k in kinds:
		r -= float(kinds[k])
		if r <= 0.0:
			return k
	return kinds.keys()[0]

func _on_road(x: float, z: float, pad: float) -> bool:
	for road in terrain.ROADS:
		if terrain.poly(Vector2(x, z), road).x < pad:
			return true
	return false

func _in_water(x: float, z: float) -> bool:
	if z > 95.0 and terrain.poly(Vector2(x, z), terrain.RIVER).x < 12.0:
		return true
	if x < -165.0 and z > -35.0 and z < 132.0 and terrain.poly(Vector2(x, z), terrain.STREAM).x < 3.5:
		return true
	return false

var _under_rng := RandomNumberGenerator.new()

func _resolve_forests() -> void:
	_under_rng.seed = 7311
	for req in _forest_requests:
		var a: Vector2 = req["from"]
		var b: Vector2 = req["to"]
		var sp: float = req["spacing"]
		var x := minf(a.x, b.x)
		while x < maxf(a.x, b.x):
			var z := minf(a.y, b.y)
			while z < maxf(a.y, b.y):
				var px := x + rng.randf_range(-0.4, 0.4) * sp
				var pz := z + rng.randf_range(-0.4, 0.4) * sp
				z += sp
				if not terrain.contains(px, pz) or not is_clear(px, pz, 3.0) or _on_road(px, pz, float(req["road"])) or _in_water(px, pz):
					continue
				var hy: float = terrain.height_at(px, pz)
				var slope: float = absf(terrain.height_at(px + 2.0, pz) - hy) + absf(terrain.height_at(px, pz + 2.0) - hy)
				if slope > 3.2 or hy < -10.0:
					continue
				var sc: Vector2 = req["scale"]
				# Groves and clearings: low noise opens glades, high noise packs a thicket of
				# understory around the tree instead of a regular grid.
				var dens := _cluster.get_noise_2d(px, pz)
				if dens < -0.28:
					continue
				tree(_pick(req["kinds"]), px, pz, rng.randf_range(sc.x, sc.y))
				# Region pass 5: an understory at every trunk foot (ferns, moss, lichened stones). Own RNG,
				# so the main sequence (and every feature and collider placed from it) is unchanged.
				if not OS.get_cmdline_user_args().has("--no-region-kit"):
					for fi in range(2 + (1 if dens > 0.1 else 0)):
						var fa := _under_rng.randf() * TAU
						var fr := _under_rng.randf_range(1.4, 3.8)
						var fx := px + cos(fa) * fr
						var fz := pz + sin(fa) * fr
						if not terrain.contains(fx, fz) or not is_clear(fx, fz, 0.5) or _on_road(fx, fz, 2.5) or _in_water(fx, fz):
							continue
						var fid: String = ["lady_fern", "lady_fern", "icelandic_moss_clusters", "lichen_rock", "nordic_forest_cluster_rock_small"][_under_rng.randi() % 5]
						var finfo: Array = COVER[fid]
						add(String(finfo[0]) + fid + ".glb", xf_at(Vector3(fx, terrain.height_at(fx, fz) - 0.05, fz), _under_rng.randf() * TAU, _under_rng.randf_range(finfo[1], finfo[2])), finfo[3], false)
				if dens > 0.22 and rng.randf() < 0.7:
					var ua := rng.randf() * TAU
					var ux := px + cos(ua) * sp * 0.45
					var uz := pz + sin(ua) * sp * 0.45
					if terrain.contains(ux, uz) and is_clear(ux, uz, 3.0) and not _on_road(ux, uz, float(req["road"])) and not _in_water(ux, uz):
						tree("broadleaf_young" if rng.randf() < 0.6 else "broadleaf_mid_b", ux, uz, rng.randf_range(0.8, 1.15))
			x += sp

func _resolve_cover() -> void:
	for req in _cover_requests:
		var a: Vector2 = req["from"]
		var b: Vector2 = req["to"]
		var area := absf(b.x - a.x) * absf(b.y - a.y)
		var n := int(area * float(req["density"]) / 100.0)
		for i in range(n):
			var px := rng.randf_range(minf(a.x, b.x), maxf(a.x, b.x))
			var pz := rng.randf_range(minf(a.y, b.y), maxf(a.y, b.y))
			if not terrain.contains(px, pz) or not is_clear(px, pz, 0.5):
				continue
			var id := _pick(req["ids"])
			# The flat root-patch scan read as a floating brown slab wherever the ground is not
			# flat (slopes, tunnel roofs, archways): moss clusters take its place.
			if id == "nordic_forest_ground_patch_root":
				id = "icelandic_moss_clusters"
			if _in_water(px, pz) or (_on_road(px, pz, 2.5) and id != "nordic_forest_ground_patch_root"):
				continue
			var hy: float = terrain.height_at(px, pz)
			var info: Array = COVER.get(id, [MEGA, 0.8, 1.3, 70.0, false])
			add(String(info[0]) + id + ".glb", xf_at(Vector3(px, hy - 0.05, pz), rng.randf() * TAU, rng.randf_range(info[1], info[2])), info[3], info[4])

# --------------------------------------------------------------------------- forest features ---
## Authored-looking arrangements scattered through each cover area: logs resting on rocks,
## half-buried logs, log piles, broken snags with stumps, and fallen trunks bridging the stream.
func _log(id: String, pos: Vector3, yaw: float, s: float, tilt_z: float = 0.0, collide: bool = true) -> void:
	var dir := MEGA + id + ".glb"
	if not ResourceLoader.exists(dir):
		dir = MEGA_S + id + ".glb"
	var xf := xf_at(pos, yaw, s, Vector3(0.0, 0.0, tilt_z))
	add(dir, xf, 120.0, true)
	if collide:
		var half := {"large_fallen_tree": Vector3(3.0, 0.45, 0.6), "fallen_pine": Vector3(1.1, 0.15, 0.17)}.get(id, Vector3.ZERO) as Vector3
		if half != Vector3.ZERO:
			_log_boxes.append([xf.translated_local(Vector3(0.0, half.y, 0.0)), half * 2.0])

func _feature(px: float, pz: float) -> void:
	var hy: float = terrain.height_at(px, pz)
	var yaw := rng.randf() * TAU
	var kind := rng.randi() % 7
	match kind:
		0:  # a fallen trunk resting across a boulder, one end raised
			var dirv := Vector3(cos(yaw), 0.0, -sin(yaw))
			add(MEGA + "mossy_rock_formation.glb", xf_at(Vector3(px, hy - 0.2, pz), rng.randf() * TAU, rng.randf_range(1.3, 1.8)), 140.0, true)
			var c := Vector3(px, hy, pz) - dirv * 2.4
			_log("large_fallen_tree", Vector3(c.x, terrain.height_at(c.x, c.z) + 0.3, c.z), yaw, rng.randf_range(1.0, 1.25), deg_to_rad(10.0))
		1:  # half-buried old log with ferns along it
			_log("large_fallen_tree", Vector3(px, hy - 0.45, pz), yaw, rng.randf_range(1.1, 1.4))
			for i in 3:
				var o := Vector3(cos(yaw), 0.0, -sin(yaw)) * rng.randf_range(-3.0, 3.0) + Vector3(sin(yaw), 0.0, cos(yaw)) * rng.randf_range(1.0, 1.8)
				add(MEGA + "lady_fern.glb", xf_at(Vector3(px + o.x, terrain.height_at(px + o.x, pz + o.z) - 0.05, pz + o.z), rng.randf() * TAU, rng.randf_range(0.9, 1.4)), 55.0, false)
		2:  # a pile of three crossed logs
			for i in 3:
				_log("fallen_pine", Vector3(px + rng.randf_range(-0.6, 0.6), hy - 0.1 + i * 0.55, pz + rng.randf_range(-0.6, 0.6)), yaw + rng.randf_range(-0.5, 0.5) + (PI * 0.5 if i == 1 else 0.0), rng.randf_range(2.6, 3.2), 0.0, i == 0)
		3:  # broken snag with its fallen top and a stump
			add(MEGA_S + ("dead_tree.glb" if rng.randf() < 0.5 else "spruce_trunk.glb"), xf_at(Vector3(px, hy - 0.15, pz), rng.randf() * TAU, rng.randf_range(1.2, 1.7)), 160.0, true)
			_colliders.append([Vector3(px, hy, pz), 0.9, 6.0])
			var o2 := Vector3(cos(yaw), 0.0, -sin(yaw)) * 4.5
			_log("fallen_pine", Vector3(px + o2.x, terrain.height_at(px + o2.x, pz + o2.z) - 0.05, pz + o2.z), yaw, rng.randf_range(2.4, 3.0))
			add(MEGA_S + "pine_stump.glb", xf_at(Vector3(px - o2.x * 0.6, terrain.height_at(px - o2.x * 0.6, pz - o2.z * 0.6) - 0.05, pz - o2.z * 0.6), rng.randf() * TAU, rng.randf_range(1.2, 1.8)), 90.0, true)
		5:  # a root arch heaved out of the ground over a cluster of boulders, ferns in its shade
			add(TREES2 + "root_arch.glb", xf_at(Vector3(px, hy - 0.3, pz), yaw, rng.randf_range(0.8, 1.1)), 160.0, true)
			for i in 3:
				var a3 := yaw + rng.randf_range(-1.2, 1.2)
				var r3 := rng.randf_range(2.0, 4.0)
				add(MEGA + "mossy_rock_formation.glb", xf_at(Vector3(px + cos(a3) * r3, hy - 0.3, pz + sin(a3) * r3), rng.randf() * TAU, rng.randf_range(0.8, 1.6)), 140.0, true)
				add(MEGA + "lady_fern.glb", xf_at(Vector3(px + cos(a3 + 0.6) * r3 * 0.6, hy - 0.05, pz + sin(a3 + 0.6) * r3 * 0.6), rng.randf() * TAU, rng.randf_range(1.0, 1.5)), 55.0, false)
		6:  # an ancient giant that fell: its broken stump, the trunk lying away down the slope
			add(TREES2 + "snag_broken.glb", xf_at(Vector3(px, hy - 0.5, pz), rng.randf() * TAU, rng.randf_range(1.0, 1.3)), 200.0, true)
			_colliders.append([Vector3(px, hy, pz), 1.4, 10.0])
			var dv := Vector3(cos(yaw), 0.0, -sin(yaw))
			var c6 := Vector3(px, 0.0, pz) + dv * 6.5
			_log("large_fallen_tree", Vector3(c6.x, terrain.height_at(c6.x, c6.z) - 0.1, c6.z), yaw, rng.randf_range(1.8, 2.2), 0.0, false)
			add(MEGA + "mossy_rock_formation.glb", xf_at(Vector3(px - dv.x * 2.6, hy - 0.3, pz - dv.z * 2.6), rng.randf() * TAU, 1.4), 140.0, true)
		_:  # moss-swallowed beech trunk with root patches
			add(MEGA + "beech_tree_trunk.glb", xf_at(Vector3(px, hy - 0.1, pz), rng.randf() * TAU, rng.randf_range(1.3, 1.8)), 160.0, true)
			_colliders.append([Vector3(px, hy, pz), 1.0, 4.0])
			for i in 2:
				var a := rng.randf() * TAU
				add(MEGA_S + "icelandic_moss_clusters.glb", xf_at(Vector3(px + cos(a) * 1.8, hy - 0.05, pz + sin(a) * 1.8), a, rng.randf_range(0.8, 1.1)), 45.0, false)

func _resolve_features() -> void:
	for req in _cover_requests:
		var a: Vector2 = req["from"]
		var b: Vector2 = req["to"]
		var n := int(absf(b.x - a.x) * absf(b.y - a.y) / 1100.0 * clampf(float(req["density"]) / 6.0, 0.5, 1.5))
		var placed := 0
		var tries := 0
		while placed < n and tries < n * 8:
			tries += 1
			var px := rng.randf_range(minf(a.x, b.x), maxf(a.x, b.x))
			var pz := rng.randf_range(minf(a.y, b.y), maxf(a.y, b.y))
			if not terrain.contains(px, pz) or not is_clear(px, pz, 5.0) or _on_road(px, pz, 6.0) or _in_water(px, pz):
				continue
			var hy: float = terrain.height_at(px, pz)
			if absf(terrain.height_at(px + 3.0, pz) - hy) + absf(terrain.height_at(px, pz + 3.0) - hy) > 2.0:
				continue
			_feature(px, pz)
			placed += 1
	# Fallen trunks bridging the Verdant stream (visual crossings; the stream is wadeable).
	var st: Array = terrain.STREAM
	for i in range(1, st.size() - 1):
		var p0: Vector2 = st[i]
		var p1: Vector2 = st[i + 1]
		var seg := p1 - p0
		var steps := int(seg.length() / 24.0)
		for k in range(steps):
			var c := p0 + seg * ((float(k) + 0.5) / float(steps))
			if not is_clear(c.x, c.y, 4.0) or _on_road(c.x, c.y, 6.0):
				continue
			var perp := Vector2(-seg.y, seg.x).normalized()
			var e0 := c - perp * 3.2
			var e1 := c + perp * 3.2
			var y0: float = terrain.height_at(e0.x, e0.y)
			var y1: float = terrain.height_at(e1.x, e1.y)
			var yaw := atan2(-perp.y, perp.x)
			_log("large_fallen_tree", Vector3(c.x, (y0 + y1) * 0.5 - 0.15, c.y), yaw, 1.05, atan2(y1 - y0, 6.4))

## id -> [dir, scale min, scale max, visibility range, casts shadow]
const TREE_VIS := 240.0
const COVER := {
	"lady_fern": [MEGA, 0.8, 1.5, 55.0, false],
	"mossy_stump": [MEGA, 0.8, 1.3, 90.0, true],
	"mossy_rock_formation": [MEGA, 1.0, 2.4, 140.0, true],
	"large_fallen_tree": [MEGA, 0.9, 1.4, 120.0, true],
	"icelandic_moss_clusters": [MEGA_S, 0.6, 1.0, 40.0, false],
	"nordic_forest_ground_patch_root": [MEGA_S, 1.0, 1.6, 45.0, false],
	"lichen_rock": [MEGA_S, 0.8, 1.6, 70.0, true],
	"nordic_forest_cluster_rock_small": [MEGA_S, 0.8, 1.4, 60.0, false],
	"small_granite_rock": [MEGA_S, 0.6, 1.4, 60.0, false],
}

# ================================================================================ WATER ========
func water_material(flow: Vector2, speed: float, foam: float = 0.25, shallow: Color = Color("#2a8c84"), deep: Color = Color("#06242a")) -> ShaderMaterial:
	var w := ShaderMaterial.new()
	w.shader = load("res://assets/shaders/vareth_water.gdshader")
	if not OS.get_cmdline_user_args().has("--old-water"):
		w.set_shader_parameter("waves", load("res://assets/textures/water/waves.png"))
		w.set_shader_parameter("waved", 1.0)
	w.set_shader_parameter("flow", flow)
	w.set_shader_parameter("flow_speed", speed)
	w.set_shader_parameter("foam_amount", foam)
	w.set_shader_parameter("shallow", shallow)
	w.set_shader_parameter("deep", deep)
	return w

func build_water(t) -> void:
	var river_mat := water_material(Vector2(1.0, 0.1), 0.9, 0.2)
	mats["river"] = river_mat
	t.water_ribbon(t.RIVER, 19.0, t.RIVER_SURFACE, river_mat)
	var stream: Array = t.STREAM
	if load("res://scripts/world/region_landmarks.gd").on():
		stream = stream.slice(1)   # completion.gd pours the steep first drop as a proper fall
	t.water_ribbon(stream, 2.8, NAN, water_material(Vector2(0.3, 1.0), 1.4, 0.35, Color("#3aa090")), 0.45)

## Soft round particle sprite (radial alpha falloff) so foam and smoke never read as squares.
func soft_puff() -> GradientTexture2D:
	if mats.has("_puff"):
		return mats["_puff"]
	var puff := GradientTexture2D.new()
	puff.fill = GradientTexture2D.FILL_RADIAL
	puff.fill_from = Vector2(0.5, 0.5)
	puff.fill_to = Vector2(1.0, 0.5)
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 1, 1, 1))
	gr.set_color(1, Color(1, 1, 1, 0))
	puff.gradient = gr
	mats["_puff"] = puff
	return puff

## A flat water body (pool, channel, flooded floor): a box-top plane with its own material.
func water_plane(parent: Node, center: Vector3, size: Vector2, flow: Vector2 = Vector2.ZERO, speed: float = 0.0, yaw: float = 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = size
	pm.subdivide_width = int(size.x / 2.0)
	pm.subdivide_depth = int(size.y / 2.0)
	mi.mesh = pm
	mi.material_override = water_material(flow, speed, 0.3 if speed > 0.0 else 0.1)
	mi.position = center
	mi.rotation_degrees.y = yaw
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

## Falling water sheet with foam at its foot.
func waterfall(parent: Node, top: Vector3, bottom_y: float, width: float, yaw: float) -> Node3D:
	var holder := Node3D.new()
	holder.position = top
	holder.rotation_degrees.y = yaw
	parent.add_child(holder)
	var h := top.y - bottom_y
	var mi := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(width, h)
	qm.subdivide_depth = int(h)
	mi.mesh = qm
	var mat := water_material(Vector2(0.0, 1.0), 4.0, 0.9, Color("#8ad0c8"), Color("#2a6a6a"))
	mi.material_override = mat
	mi.position = Vector3(0.0, -h * 0.5, 0.0)
	mi.rotation_degrees.x = -4.0
	holder.add_child(mi)
	var foam := GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 50.0
	pm.initial_velocity_min = 1.0
	pm.initial_velocity_max = 2.5
	pm.gravity = Vector3(0, -2.0, 0)
	pm.scale_min = 0.6
	pm.scale_max = 1.6
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(width * 0.5, 0.2, 0.4)
	foam.process_material = pm
	var dm := QuadMesh.new()
	dm.size = Vector2(1.2, 1.2)
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.85, 0.92, 0.95, 0.35)
	fm.albedo_texture = soft_puff()
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	dm.material = fm
	foam.draw_pass_1 = dm
	foam.amount = 40
	foam.lifetime = 1.6
	foam.position = Vector3(0.0, -h + 0.2, 0.6)
	foam.visibility_range_end = 90.0
	holder.add_child(foam)
	return holder

# ================================================================================ PROPS ========
## A single prop instance (not batched): use for unique pieces that move or are puzzle parts.
func prop(parent: Node, path: String, pos: Vector3, yaw_deg: float = 0.0, s: float = 1.0, tilt: Vector3 = Vector3.ZERO) -> Node3D:
	if not ResourceLoader.exists(path):
		return null
	var inst := (load(path) as PackedScene).instantiate() as Node3D
	for c in inst.find_children("*", "CollisionObject3D", true, false):
		c.queue_free()
	inst.position = pos
	inst.rotation_degrees = Vector3(tilt.x, yaw_deg, tilt.z)
	inst.scale = Vector3.ONE * s
	parent.add_child(inst)
	bind(inst)
	return inst

func root(parent: Node, kind: String, pos: Vector3, yaw_deg: float = 0.0, s: float = 1.0) -> Node3D:
	var p := TREES2 + "root_" + kind + ".glb"
	if not ResourceLoader.exists(p):
		p = TREES + "root_" + kind + ".glb"
	return prop(parent, p, pos, yaw_deg, s)

func mega(parent: Node, id: String, pos: Vector3, yaw_deg: float = 0.0, s: float = 1.0, tilt: Vector3 = Vector3.ZERO) -> Node3D:
	var p := MEGA + id + ".glb"
	if not ResourceLoader.exists(p):
		p = MEGA_S + id + ".glb"
	return prop(parent, p, pos, yaw_deg, s, tilt)

## Batched static scan prop (no node of its own).
func scan_static(id: String, pos: Vector3, yaw_deg: float = 0.0, s: float = 1.0, vis: float = 160.0) -> void:
	var p := MEGA + id + ".glb"
	if not ResourceLoader.exists(p):
		p = MEGA_S + id + ".glb"
	add(p, xf_at(pos, deg_to_rad(yaw_deg), s), vis)

## A climbable root: pale bark scars mark the holds (the only roots that can be climbed).
## Interacting at the foot or the top carries Kael along it, like a ladder.
func climb_root(parent: Node, base: Vector3, top_y: float, face_dir: Vector3, label: String = "the scarred root") -> Node3D:
	var height := top_y - base.y
	var yaw := rad_to_deg(atan2(-face_dir.x, -face_dir.z))
	# The model is a root six metres high. Over a tall wall it is repeated, not blown up: at 42 m it was a trunk
	# eleven metres thick with Kael and the lens inside it.
	var each := height
	var n := 1
	if height > 10.0:
		n = int(ceil(height / 8.0))
		each = height / n
	var vis: Node3D = null
	for i in n:
		var piece := root(parent, "climb", base + face_dir * 0.15 + Vector3.UP * (each * 0.86 * i) + face_dir * (0.32 * each * i * 0.3), yaw + 180.0 + (7.0 if i % 2 == 1 else 0.0), each / 6.0)
		if vis == null:
			vis = piece
	var top := base + face_dir * 0.9 + Vector3(0.0, height, 0.0)
	var foot := base - face_dir * 0.4 + Vector3(0, 0.95, 0)
	if n > 1:      # as much of the climb as is worth watching, and then he is there
		var part := 5.5
		# The wall leans back: the rim is where the ground has come up to that height, not straight overhead.
		for i in 60:
			var q := base + face_dir * (0.9 + 0.5 * i)
			if terrain.height_at(q.x, q.z) >= top_y - 0.8:
				q += face_dir * 3.0
				top = Vector3(q.x, terrain.height_at(q.x, q.z) + 0.1, q.z)
				break
		region.interact(parent, base - face_dir * 0.5, "Climb", label, func(gm):
			gm.play_motion([foot + Vector3.UP * part], 2.8, func(): _climb_cut(gm, top + Vector3(0, 0.95, 0), [])), {"height": 1.5, "color": Color("#e8dcb8")})
		region.interact(parent, top, "Climb down", label, func(gm):
			_climb_cut(gm, foot + Vector3.UP * part, [foot]), {"height": 1.2, "color": Color("#e8dcb8")})
		return vis
	region.interact(parent, base - face_dir * 0.5, "Climb", label, func(gm):
		gm.play_motion([foot, base - face_dir * 0.3 + Vector3(0.0, height + 0.6, 0.0), top + Vector3(0, 0.95, 0)], 1.4 + height * 0.14, Callable(), [], face_dir), {"height": 1.5, "color": Color("#e8dcb8")})
	region.interact(parent, top, "Climb down", label, func(gm):
		gm.play_motion([base - face_dir * 0.3 + Vector3(0.0, height + 0.6, 0.0), base - face_dir * 0.6 + Vector3(0, 0.95, 0)], 1.2 + height * 0.12, Callable(), [], -face_dir), {"height": 1.2, "color": Color("#e8dcb8")})
	return vis

## Dark, and he is at `to`; from there he goes on along `then`.
func _climb_cut(gm, to: Vector3, then: Array) -> void:
	gm.motion_lock = true
	gm.fade_transition(func():
		gm.player.global_position = to
		gm.player.velocity = Vector3.ZERO
		gm.last_safe_pos = to if then.is_empty() else then.back()
		if then.is_empty():
			gm.motion_lock = false
		else:
			gm.play_motion(then, 2.4))

# ================================================================================ ARCHITECTURE =
const ARCH := "res://assets/vareth/arch/"
## v2 kits are looked up first (settlement, aqueduct, dungeon, boss), then the v1 arch kit.
const ARCH2 := ["res://assets/environment/vareth/region/", "res://assets/environment/vareth/settlement/", "res://assets/environment/vareth/aqueduct/", "res://assets/environment/vareth/dungeon/"]

## Region kit pieces (tools/blender/build_region_vareth.py): on unless --no-region-kit.
func has_region_piece(piece: String) -> bool:
	return ResourceLoader.exists("res://assets/environment/vareth/region/" + piece + ".glb") and not OS.get_cmdline_user_args().has("--no-region-kit")

## Region pass: a run of vr_wall modules (6 m, 10 m high at scale 1) over a primitive wall box,
## which is hidden but keeps its collider. `outward` points at the face that is seen.
func wall_run(parent: Node, box: MeshInstance3D, a: Vector3, b: Vector3, height: float, outward: Vector3) -> void:
	if not has_region_piece("vr_wall"):
		return
	box.visible = false
	var d := Vector3(b.x - a.x, 0.0, b.z - a.z)
	var length := d.length()
	var dir := d / length
	var n := maxi(1, int(round(length / 6.0)))
	var yaw := atan2(-dir.z, dir.x)
	# Module +Y (Blender) = Godot local -Z: point it outward.
	if Vector3(-sin(yaw), 0.0, -cos(yaw)).dot(outward) < 0.0:
		yaw += PI
	for i in range(n):
		var p := a + dir * (length * (float(i) + 0.5) / float(n))
		var inst := arch(parent, "vr_wall", p, rad_to_deg(yaw), 1.0, "")
		if inst != null:
			inst.scale = Vector3(length / (6.0 * float(n)), height / 10.0, 1.0)
			foot_dress(Vector3(p.x, terrain.height_at(p.x, p.z), p.z), Vector2(length / float(n) * 0.5, 1.2), rad_to_deg(yaw), 5)

## Region pass 4: a Vareth room's walls get root-split pilasters and its ceiling round ribs
## (visual only). Hooked into kit.room() by locations that build their halls from rooms.
func dress_room(parent: Node, c: Vector3, size: Vector3, gaps: Array) -> void:
	if not has_region_piece("hall_pilaster") or size.y < 3.0:
		return
	var hx := size.x * 0.5
	var hz := size.z * 0.5
	var walls := {"n": [hz, size.x, 180.0], "s": [hz, size.x, 0.0], "w": [hx, size.z, -90.0], "e": [hx, size.z, 90.0]}
	var along_x := size.x >= size.z
	var long_len := size.x if along_x else size.z
	var n := maxi(2, int(long_len / 4.5) + 1)
	var ts: Array = []
	for i in range(n):
		ts.append(-long_len * 0.5 + 0.9 + (long_len - 1.8) * float(i) / float(n - 1))
	var long_sides := ["n", "s"] if along_x else ["w", "e"]
	var ps := size.y / 7.9
	for side in walls:
		var info: Array = walls[side]
		var positions: Array = ts if side in long_sides else [0.0]
		for t in positions:
			var skip := false
			for gp in gaps:
				if String(gp.get("side", "")) == side and absf(float(t) - float(gp.get("center", 0.0))) < float(gp.get("width", 0.0)) * 0.5 + 1.0:
					skip = true
			if skip:
				continue
			var hh: float = info[0]
			var wp := Vector3(t, 0.0, -hh) if side == "n" else (Vector3(t, 0.0, hh) if side == "s" else (Vector3(-hh, 0.0, t) if side == "w" else Vector3(hh, 0.0, t)))
			var inst := arch(parent, "hall_pilaster", c + wp, float(info[2]), 1.0, "")
			if inst != null:
				inst.scale = Vector3(1.0, ps, 1.0)
	var span := size.z if along_x else size.x
	var rise := minf(span * 0.5, size.y * 0.35)
	for t in ts:
		var pos := c + (Vector3(t, size.y - rise - 0.1, 0.0) if along_x else Vector3(0.0, size.y - rise - 0.1, t))
		var rib := arch(parent, "rib_arch", pos, 90.0 if along_x else 0.0, 1.0, "")
		if rib != null:
			rib.scale = Vector3(span / 11.6, rise / 5.76, 1.0)

## Places a piece whose local +X runs from a to b (scaled along X by |b-a| / unit_len).
func span_piece(parent: Node, piece: String, a: Vector3, b: Vector3, unit_len: float) -> Node3D:
	var path := arch_path(piece)
	if not ResourceLoader.exists(path):
		return null
	var inst := (load(path) as PackedScene).instantiate() as Node3D
	var d := b - a
	var bx := d / unit_len
	var by := (Vector3.UP - Vector3.UP.project(d.normalized())).normalized()
	var bz := d.normalized().cross(by).normalized()
	inst.transform = Transform3D(Basis(bx, by, bz), a)
	parent.add_child(inst)
	bind(inst)
	return inst

## Region pass 6: ground contact. Moss, ferns and lichened stones banked around the foot of
## masonry that stands on the forest floor, so it sits in the ground rather than on it. Own RNG:
## the shared forest sequence (and every collider placed from it) is untouched. Visual only.
var _foot_rng := RandomNumberGenerator.new()
func foot_dress(center: Vector3, half: Vector2, yaw_deg: float, n: int) -> void:
	if OS.get_cmdline_user_args().has("--no-region-kit"):
		return
	if _foot_rng.seed == 0:
		_foot_rng.seed = 4421
	var ids := ["icelandic_moss_clusters", "icelandic_moss_clusters", "lady_fern", "lichen_rock", "nordic_forest_cluster_rock_small"]
	for i in range(n):
		# a point on the footprint's edge, pushed a little outward
		var t := _foot_rng.randf() * 4.0
		var e := Vector2.ZERO
		if t < 1.0:
			e = Vector2(lerpf(-half.x, half.x, t), -half.y)
		elif t < 2.0:
			e = Vector2(half.x, lerpf(-half.y, half.y, t - 1.0))
		elif t < 3.0:
			e = Vector2(lerpf(half.x, -half.x, t - 2.0), half.y)
		else:
			e = Vector2(-half.x, lerpf(half.y, -half.y, t - 3.0))
		e += e.normalized() * _foot_rng.randf_range(0.1, 0.7)
		var w := Vector3(e.x, 0.0, e.y).rotated(Vector3.UP, deg_to_rad(yaw_deg))
		var px := center.x + w.x
		var pz := center.z + w.z
		if not terrain.contains(px, pz) or _in_water(px, pz) or _on_road(px, pz, 1.5):
			continue
		var gy: float = terrain.height_at(px, pz)
		if absf(gy - center.y) > 2.5:
			continue
		var fid: String = ids[_foot_rng.randi() % ids.size()]
		var finfo: Array = COVER[fid]
		add(String(finfo[0]) + fid + ".glb", xf_at(Vector3(px, gy - 0.06, pz), _foot_rng.randf() * TAU, _foot_rng.randf_range(finfo[1], finfo[2]) * 1.1), finfo[3], false)

func arch_path(piece: String) -> String:
	for d in ARCH2:
		if ResourceLoader.exists(String(d) + piece + ".glb"):
			return String(d) + piece + ".glb"
	return ARCH + piece + ".glb"

## Places an arch-kit piece as its own node. collide: "mesh" (trimesh from the mesh, exact),
## "box" (one box from the AABB), "" (none). Returns the instance.
func arch(parent: Node, piece: String, pos: Vector3, yaw_deg: float = 0.0, s: float = 1.0, collide: String = "mesh") -> Node3D:
	var path := arch_path(piece)
	if not ResourceLoader.exists(path):
		push_warning("Vareth arch piece missing: " + piece)
		return null
	var inst := (load(path) as PackedScene).instantiate() as Node3D
	inst.position = pos
	inst.rotation_degrees.y = yaw_deg
	inst.scale = Vector3.ONE * s
	parent.add_child(inst)
	bind(inst)
	if VarethArt.cut() and VarethArt.CUT_ARCH.has(piece):      # new masonry over the old collider
		for n in inst.find_children("*", "MeshInstance3D", true, false):
			(n as MeshInstance3D).visible = false
		var e: Array = VarethArt.CUT_ARCH[piece]
		VarethArt.city(inst, e[0], Vector3.ZERO, 0.0, e[1], 170.0 if piece in ["palisade_segment", "market_stall"] else 0.0)
	if collide.is_empty():
		return inst
	var body := StaticBody3D.new()
	body.name = "Collision"
	inst.add_child(body)
	for n in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.owner != inst:
			continue
		var cs := CollisionShape3D.new()
		if collide == "mesh":
			cs.shape = _trimesh(mi.mesh)
		else:
			var bs := BoxShape3D.new()
			var bb := mi.mesh.get_aabb()
			bs.size = bb.size
			cs.shape = bs
			cs.position = bb.get_center()
		cs.transform = inst.global_transform.affine_inverse() * mi.global_transform * cs.transform if mi.is_inside_tree() else mi.transform * cs.transform
		body.add_child(cs)
	return inst

var _trimesh_cache := {}
func _trimesh(mesh: Mesh) -> Shape3D:
	if not _trimesh_cache.has(mesh):
		_trimesh_cache[mesh] = mesh.create_trimesh_shape()
	return _trimesh_cache[mesh]

## Timber deck around a trunk (or free-standing): octagon of planks with a collider, rope rail.
func deck(parent: Node, center: Vector3, radius: float, rail: bool = true, hole: float = 0.0) -> Node3D:
	var holder := Node3D.new()
	holder.position = center
	parent.add_child(holder)
	var n := 10
	for i in range(n):
		var a := TAU * float(i) / float(n)
		var mid := (radius + hole) * 0.5
		var w := 2.0 * radius * sin(PI / float(n)) + 0.2
		kit.box(holder, Vector3(w, 0.16, radius - hole), Vector3(cos(a) * mid, -0.08, sin(a) * mid), m("timber" if i % 2 else "timber_dark"), false, Vector3(0.0, -rad_to_deg(a) + 90.0, 0.0))
	var body := StaticBody3D.new()
	holder.add_child(body)
	var cs := CollisionShape3D.new()
	var cyl_s := CylinderShape3D.new()
	cyl_s.radius = radius
	cyl_s.height = 0.3
	cs.shape = cyl_s
	cs.position = Vector3(0.0, -0.15, 0.0)
	body.add_child(cs)
	# Lashing posts (never nailed: rope bands round the trunk), and a rail with a gap for exits.
	for i in range(0, n, 2):
		var a := TAU * float(i) / float(n)
		kit.cyl(holder, 0.07, 0.07, 1.1, Vector3(cos(a) * (radius - 0.15), 0.55, sin(a) * (radius - 0.15)), m("timber_dark"), false, 6)
		kit.cyl(holder, 0.09, 0.09, 2.6, Vector3(cos(a) * (radius - 0.15), -1.3, sin(a) * (radius - 0.15)), m("timber_dark"), false, 6, Vector3(rad_to_deg(sin(a)) * 0.3, 0.0, -rad_to_deg(cos(a)) * 0.3))
	return holder

## A plank walkway between two points (deck surface at the points' heights), with collider and
## rope rails. Returns the holder so callers can tilt or drop it (Canopy's Path).
func walk_span(parent: Node, a: Vector3, b: Vector3, width: float = 1.4, mat_id: String = "timber") -> Node3D:
	var holder := Node3D.new()
	holder.position = (a + b) * 0.5
	parent.add_child(holder)
	var d := b - a
	var flat := Vector2(d.x, d.z).length()
	var yaw := atan2(-d.z, d.x)
	var pitch := atan2(d.y, flat)
	holder.rotation = Vector3(0.0, yaw, pitch)
	var length := d.length()
	var planks := maxi(2, int(length / 0.42))
	for i in range(planks):
		var x := -length * 0.5 + (float(i) + 0.5) * length / float(planks)
		kit.box(holder, Vector3(length / float(planks) - 0.05, 0.08, width), Vector3(x, -0.04, 0.0), m(mat_id if i % 3 else "timber_dark"), false)
	for side in [-1.0, 1.0]:
		kit.box(holder, Vector3(length, 0.12, 0.12), Vector3(0.0, -0.14, side * width * 0.45), m("timber_dark"), false)
		kit.cyl(holder, 0.025, 0.025, length, Vector3(0.0, 0.95, side * width * 0.5), m("v_cloth"), false, 5, Vector3(0.0, 0.0, 90.0))
	var body := StaticBody3D.new()
	holder.add_child(body)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(length + 0.2, 0.2, width)
	cs.shape = bs
	cs.position = Vector3(0.0, -0.1, 0.0)
	body.add_child(cs)
	return holder

## Pollen light along a path: drifting motes that travel from a to b (the canopy "whispering").
func pollen_trail(parent: Node, a: Vector3, b: Vector3, amount: int = 24) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	var d := b - a
	p.position = a
	pm.direction = d.normalized()
	pm.spread = 6.0
	pm.initial_velocity_min = d.length() / 4.0
	pm.initial_velocity_max = d.length() / 3.2
	pm.gravity = Vector3.ZERO
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.4
	pm.scale_min = 0.6
	pm.scale_max = 1.2
	p.process_material = pm
	var qm := QuadMesh.new()
	qm.size = Vector2(0.12, 0.12)
	var fm := StandardMaterial3D.new()
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	fm.albedo_color = Color("#f4ffb0")
	fm.emission_enabled = true
	fm.emission = Color("#d8ff80")
	fm.emission_energy_multiplier = 3.0
	var g := Gradient.new()      # a soft round mote; it was a square
	g.set_color(0, Color.WHITE)
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.35, Color(1, 1, 1, 0.8))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = 32
	gt.height = 32
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	fm.albedo_texture = gt
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.proximity_fade_enabled = false
	fm.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	fm.distance_fade_min_distance = 0.3
	fm.distance_fade_max_distance = 1.6
	qm.material = fm
	p.draw_pass_1 = qm
	p.amount = amount
	p.lifetime = 3.6
	p.visibility_range_end = 70.0
	parent.add_child(p)
	return p

## Authored reward cache: a lashed timber chest with a warm cap. One-shot, remembered by flag.
func cache(parent: Node, pos: Vector3, yaw: float, id: String, items: Dictionary, xp: int = 0, note: String = "") -> Node3D:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation_degrees.y = yaw
	parent.add_child(holder)
	var flag := "cache." + id + ".opened"
	kit.box(holder, Vector3(1.1, 0.6, 0.7), Vector3(0.0, 0.3, 0.0), m("timber_dark"), true)
	var lid = kit.box(holder, Vector3(1.14, 0.16, 0.74), Vector3(0.0, 0.68, 0.0), m("timber"), false)
	kit.box(holder, Vector3(1.16, 0.08, 0.1), Vector3(0.0, 0.45, -0.36), m("copper"), false)
	kit.box(holder, Vector3(0.16, 0.12, 0.06), Vector3(0.0, 0.62, -0.39), m("v_cap"), false)
	if GameState.has_flag(flag):
		lid.rotation_degrees.x = -70.0
		lid.position = Vector3(0.0, 0.85, 0.3)
	region.interact(holder, Vector3(0.0, 0.0, -0.9), "Open", "a Hearthward cache" if note.is_empty() else note, func(gm):
		lid.rotation_degrees.x = -70.0
		lid.position = Vector3(0.0, 0.85, 0.3)
		for item in items:
			region.give(String(item), int(items[item]))
		if xp > 0 and gm.has_method("grant_xp"):
			gm.grant_xp(xp, "cache")
		GameState.set_flag(flag)
		gm.play_chime(0.4), {"id": "cache:" + id, "one_shot": true, "consumed_flag": flag, "color": Color("#ffd8a0")})
	return holder

## A lever / crank with a warm cap. on_use(gm) runs when pulled; blocked while condition fails.
func lever(parent: Node, pos: Vector3, yaw: float, verb: String, title: String, on_use: Callable, opts: Dictionary = {}) -> Node3D:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation_degrees.y = yaw
	parent.add_child(holder)
	kit.box(holder, Vector3(0.5, 1.0, 0.5), Vector3(0.0, 0.5, 0.0), m("slate"), true)
	var arm := Node3D.new()
	arm.position = Vector3(0.0, 1.0, 0.0)
	holder.add_child(arm)
	kit.box(arm, Vector3(0.1, 0.9, 0.1), Vector3(0.0, 0.45, 0.0), m("copper"), false)
	kit.sphere(arm, 0.10, Vector3(0.0, 0.92, 0.0), kit.m("bronze_lit"))
	arm.rotation_degrees.x = -35.0
	holder.set_meta("arm", arm)
	var o := opts.duplicate()
	if not o.has("color"):
		o["color"] = Color("#ffd8a0")
	region.interact(holder, Vector3(0.0, 0.0, -0.9), verb, title, func(gm):
		var tw := holder.create_tween()
		tw.tween_property(arm, "rotation_degrees:x", 35.0 if arm.rotation_degrees.x < 0.0 else -35.0, 0.4)
		gm.play_chime(0.25)
		on_use.call(gm), o)
	return holder

## Every interactable under `node` works only once `flag` is set (blocked text otherwise).
func gate_interactables(node: Node, flag: String, blocked: String) -> void:
	for c in node.find_children("*", "Interactable", true, false):
		var it := c as Interactable
		it.condition = func() -> bool: return GameState.has_flag(flag)
		it.blocked_text = func() -> String: return blocked

## Rotates or moves a node smoothly toward a target over time (puzzle feedback).
func tween_to(node: Node3D, prop: String, value: Variant, seconds: float) -> void:
	if node == null or not node.is_inside_tree():
		return
	var tw := node.create_tween()
	tw.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(node, prop, value, seconds)

# ================================================================================ FINISH =======
func finish() -> void:
	_resolve_forests()
	_resolve_cover()
	_resolve_features()
	if VarethArt.on():
		VarethArt.undergrowth(self, region)
		preload("res://scripts/world/wild.gd").vareth(self, region)
	var holder := Node3D.new()
	holder.name = "VarethInstances"
	region.add_child(holder)
	if not _log_boxes.is_empty():
		var lb := StaticBody3D.new()
		lb.name = "LogColliders"
		holder.add_child(lb)
		for e in _log_boxes:
			var cs := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			var t: Transform3D = e[0]
			bs.size = (e[1] as Vector3) * t.basis.get_scale().x   # shapes must not carry scale
			cs.shape = bs
			cs.transform = Transform3D(t.basis.orthonormalized(), t.origin)
			lb.add_child(cs)
	for path in _batches:
		var info: Dictionary = _batches[path]
		var parts := _bound_mesh(path)
		if parts.is_empty():
			continue
		var buckets := {}
		for t in info["xf"]:
			var xf: Transform3D = t
			var key := Vector2i(floori(xf.origin.x / CHUNK), floori(xf.origin.z / CHUNK))
			if not buckets.has(key):
				buckets[key] = []
			buckets[key].append(xf)
		for part in parts:
			for key in buckets:
				var list: Array = buckets[key]
				var mm := MultiMesh.new()
				mm.transform_format = MultiMesh.TRANSFORM_3D
				mm.mesh = part[0]
				mm.instance_count = list.size()
				for i in list.size():
					mm.set_instance_transform(i, (list[i] as Transform3D) * (part[1] as Transform3D))
				var mmi := MultiMeshInstance3D.new()
				mmi.name = "%s_%d_%d" % [path.get_file().get_basename(), key.x, key.y]
				mmi.multimesh = mm
				var vis: float = info["vis"]
				if vis > 0.0:
					mmi.visibility_range_end = vis
					mmi.visibility_range_end_margin = maxf(10.0, vis * 0.15)
					mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
				var mode: String = part[2] if (part as Array).size() > 2 else "all"
				if not info["shadow"] or mode == "no_shadow":
					mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				elif mode == "shadow_only":
					mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
					if not info["shadow"] or (part[0] as Mesh).get_surface_count() == 0:
						mmi.free()
						continue
					mmi.visibility_range_end = minf(vis, 90.0) if vis > 0.0 else 90.0
				holder.add_child(mmi)
	# Trunk colliders, grouped per chunk into one static body each.
	var bodies := {}
	for c in _colliders:
		var base: Vector3 = c[0]
		var key := Vector2i(floori(base.x / CHUNK), floori(base.z / CHUNK))
		if not bodies.has(key):
			var b := StaticBody3D.new()
			b.name = "Trunks_%d_%d" % [key.x, key.y]
			holder.add_child(b)
			bodies[key] = b
		var cs := CollisionShape3D.new()
		var sh := CylinderShape3D.new()
		sh.radius = float(c[1])
		sh.height = float(c[2])
		cs.shape = sh
		cs.position = base + Vector3(0.0, float(c[2]) * 0.5, 0.0)
		(bodies[key] as StaticBody3D).add_child(cs)
	_build_atmosphere()

func _build_atmosphere() -> void:
	_fx_root = Node3D.new()
	_fx_root.name = "VarethAtmosphere"
	region.add_child(_fx_root)

func tick(_delta: float) -> void:
	pass
