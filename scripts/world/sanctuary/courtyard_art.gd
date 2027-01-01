extends Node3D
## The Ruined Courtyard, stylised overhaul benchmark: composes the sculpted ivory-and-gold kit
## (tools/blender/build_courtyard_overhaul.py) with modelled foliage, water, cloth and fire.
## Gameplay pieces (monument, lift, records, waystone, oath statues, road gates) stay in
## courtyard.gd; this only dresses them and adds the terrace, arcades and aqueduct.

const GoldenLook := preload("res://scripts/visual/golden_look.gd")
const DIR := "res://assets/environments/courtyard_overhaul/"
const SURF := "res://assets/megascans/surfaces/"

const ARENA := Vector2(1.0, -3.0)
const TERRACE := Rect2(16.0, 4.0, 17.4, 19.0)   # x, z, width, depth
const TERRACE_Y := 2.1
const POOL := Vector3(-17.0, 0.0, 24.6)
const AQ_Z := 31.2

const Cut := preload("res://scripts/world/sanctuary/sanctuary_stone.gd")
static var _mats := {}
static var _scenes := {}
var k
var rng := RandomNumberGenerator.new()
var _keep: Array[Vector3] = []      # x, z, radius kept free of stones, grass and props

static func on() -> bool:
	return GoldenLook.on() and ResourceLoader.exists(DIR + "hc_statue.glb")

# ================================================================== materials
static func _stone(p: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/painted_stone.gdshader")
	for id in ["old_stone_wall"]:
		if ResourceLoader.exists(SURF + id + "/" + id + "_Normal.jpg"):
			m.set_shader_parameter("grain_nrm", load(SURF + id + "/" + id + "_Normal.jpg"))
			m.set_shader_parameter("grain_alb", load(SURF + id + "/" + id + "_BaseColor.jpg"))
	for key in p:
		m.set_shader_parameter(key, p[key])
	return m

## Living rock wears a photographed cliff (Megascans, tools/aetherion/make_rock_tiles.py) instead of wall grain and drawn beds.
## `--old-cliffs` goes back.
static func _rock(m: ShaderMaterial, tile: float, strata: float) -> ShaderMaterial:
	var p := SURF + "aeth_rock_a/aeth_rock_a"
	if OS.get_cmdline_user_args().has("--old-cliffs") or not ResourceLoader.exists(p + "_Normal.jpg"):
		return m
	m.set_shader_parameter("grain_alb", load(p + "_BaseColor.jpg"))
	m.set_shader_parameter("grain_nrm", load(p + "_Normal.jpg"))
	m.set_shader_parameter("grain_tile", tile)
	m.set_shader_parameter("grain_mix", 1.0)
	m.set_shader_parameter("grain", 1.7)
	if strata > 0.0:
		m.set_shader_parameter("strata", strata * 0.35)
	return m

const SCANS := "res://assets/textures/cc0/"
## A material's own scan (Poly Haven / ambientCG, CC0) in place of the stone grain: bark on bark, boards on wood.
## `--no-scans` goes back to stone grain everywhere.
static func skin(m: Material, id: String, tile: float, mix := 0.6, grain := 0.9) -> Material:
	var p := SCANS + id + "/" + id
	if not (m is ShaderMaterial) or OS.get_cmdline_user_args().has("--no-scans") or not ResourceLoader.exists(p + "_a.jpg"):
		return m
	m.set_shader_parameter("grain_alb", load(p + "_a.jpg"))
	if ResourceLoader.exists(p + "_n.jpg"):
		m.set_shader_parameter("grain_nrm", load(p + "_n.jpg"))
	m.set_shader_parameter("grain_tile", tile)
	m.set_shader_parameter("grain_mix", mix)
	m.set_shader_parameter("grain", grain)
	return m

const SKIN := {
	"hc_bark": ["pine_bark", 1.6, 0.8, 1.2], "vk_bark": ["pine_bark", 1.6, 0.8, 1.2], "ae_bark": ["pine_bark", 1.2, 0.8, 1.2],
	"vk_root": ["pine_bark", 1.8, 0.7, 1.1], "vk_root_pale": ["pine_bark", 1.8, 0.6, 1.0], "vc_root": ["pine_bark", 2.2, 0.7, 1.1],
	"vk_wood": ["weathered_planks", 1.7, 0.7, 0.9], "vc_timber": ["weathered_planks", 1.9, 0.75, 0.9], "ae_wood": ["weathered_planks", 1.7, 0.65, 0.9],
	"ik_wood": ["weathered_planks", 1.7, 0.7, 0.9],
	"vk_thatch": ["thatch_roof_angled", 1.8, 0.8, 1.2], "ik_thatch": ["thatch_roof_angled", 1.8, 0.8, 1.2], "vk_roof": ["thatch_roof_angled", 1.8, 0.6, 1.0],
	"ae_lime_in": ["Travertine009", 1.9, 0.6, 0.7],
	"ae_bronze": ["Metal048C", 1.4, 0.55, 0.6], "ae_metal_plain": ["Metal048C", 1.4, 0.55, 0.6],
}
static func skinned(id: String, m: Material) -> Material:
	return skin(m, SKIN[id][0], SKIN[id][1], SKIN[id][2], SKIN[id][3]) if SKIN.has(id) else m

static func _leaf(dark: String, mid: String, light: String, through: String, sway: float, up: float = 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/painted_leaf.gdshader")
	m.set_shader_parameter("dark", Color(dark))
	m.set_shader_parameter("mid", Color(mid))
	m.set_shader_parameter("light", Color(light))
	m.set_shader_parameter("through", Color(through))
	m.set_shader_parameter("sway", sway)
	m.set_shader_parameter("up_normal", up)
	return m

static func _metal(c: String, rough: float, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(c)
	m.roughness = rough
	m.metallic = metal
	return m

static func mat(id: String) -> Material:
	if _mats.has(id):
		return _mats[id]
	var m: Material
	match id:
		"hc_ivory": m = _stone({})
		"hc_paving": m = _stone({"base": Color("#c3b394"), "warm": Color("#d6bf93"), "cool": Color("#958c80"), "moss": 0.34, "grain": 0.6})
		"hc_plain": m = _stone({"base": Color("#c3b394"), "warm": Color("#d6bf93"), "cool": Color("#958c80"), "moss": 0.3, "plain": 1.0})
		"hc_bed": m = _stone({"base": Color("#7d6b4c"), "warm": Color("#8c7a50"), "cool": Color("#5f5a44"), "moss": 0.85, "plain": 1.0})
		"hc_plain_dark": m = _stone({"base": Color("#85775f"), "warm": Color("#96835f"), "cool": Color("#6b665e"), "moss": 0.25, "plain": 1.0})
		"hc_dark", "hc_slate": m = _stone({"base": Color("#6e6253"), "warm": Color("#806c50"), "cool": Color("#55504c"), "moss": 0.2})
		"hc_far": m = _stone({"moss": -0.6, "grain": 0.0, "base": Color("#d9c7a2"), "warm": Color("#ead2a0"), "cool": Color("#b3a796")})
		"hc_roof": m = _stone({"moss": -0.6, "grain": 0.0, "base": Color("#54708c"), "warm": Color("#6b87a0"), "cool": Color("#445a74"), "edge_col": Color("#9db4c4")})
		"hc_rock": m = _rock(_stone({"base": Color("#a99a80"), "warm": Color("#bfa983"), "cool": Color("#858078"), "moss": 0.62, "grain": 0.8, "grain_tile": 2.4}), 4.2, 0.0)
		"hc_bark": m = _stone({"base": Color("#6d5240"), "warm": Color("#856047"), "cool": Color("#4e4240"), "edge_col": Color("#a98463"), "deep_col": Color("#3a2a26"), "moss": 0.42, "grain": 0.7})
		"hc_gold": m = _metal("#e0a548", 0.36, 0.72)
		"hc_bronze": m = _metal("#a87b3e", 0.42, 0.7)
		"hc_steel": m = _metal("#c3c6c6", 0.36, 0.6)
		"hc_glow":
			var g := _metal("#ffd58a", 0.5, 0.0)
			g.emission_enabled = true
			g.emission = Color("#ffb860")
			g.emission_energy_multiplier = 1.7
			m = g
		"hc_leaf": m = _leaf("#4a0f12", "#b32a1a", "#f08a35", "#c03412", 0.07)
		"hc_cliff": m = _rock(_stone({"base": Color("#a39880"), "warm": Color("#b9a682"), "cool": Color("#777872"), "moss": 0.5, "grain": 1.1, "grain_tile": 3.6, "plain": 1.0, "strata": 1.0, "snow_z": -58.0}), 8.5, 0.62)
		"hc_bloom": m = _leaf("#5a2440", "#d0648c", "#f6bccb", "#c05078", 0.03)
		"hc_leaf_green": m = _leaf("#24401a", "#5a8a30", "#bcc658", "#80a02c", 0.07)
		"hc_leaf_pale": m = _leaf("#26382c", "#55704e", "#a3b48a", "#6f8a58", 0.07)
		"hc_leaf_dun": m = _leaf("#33402e", "#75804f", "#bcb888", "#8c8c52", 0.07)
		"hc_leaf_gold": m = _leaf("#5a3a12", "#cc8a26", "#f6d062", "#d08a22", 0.07)
		"hc_ivy": m = _leaf("#1d3316", "#477a2c", "#a3b949", "#5b8020", 0.03)
		"grass": m = _leaf("#2c4318", "#56802c", "#b9bd57", "#71902c", 0.13, 0.85)
		"petal_white": m = _leaf("#547038", "#f2ead2", "#fff8e6", "#c8bb8a", 0.09, 0.6)
		"petal_gold": m = _leaf("#547038", "#eeb23a", "#ffd96a", "#c88a20", 0.09, 0.6)
		"petal_blue": m = _leaf("#547038", "#6f8fd8", "#a9c0f0", "#5070b0", 0.09, 0.6)
		"petal_red": m = _leaf("#547038", "#cf3526", "#f26a3c", "#a02010", 0.09, 0.6)
		_: m = _metal("#ff00ff", 0.8, 0.0)
	_mats[id] = skinned(id, m)
	return m

## One kit piece, its hc_* materials bound. Pieces share mesh and material, so they batch.
static func piece(parent: Node, kind: String, pos: Vector3, yaw: float = 0.0, s: float = 1.0, far: bool = false) -> Node3D:
	if Cut.has(kind) and not far:
		return Cut.piece(parent, Cut.SWAP[kind], pos, yaw, s)
	if not _scenes.has(kind):
		_scenes[kind] = load(DIR + kind + ".glb") if ResourceLoader.exists(DIR + kind + ".glb") else null
	if _scenes[kind] == null:
		return null
	var inst := (_scenes[kind] as PackedScene).instantiate() as Node3D
	for n in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var sm := mi.mesh.surface_get_material(i)
			if sm != null and sm.resource_name.begins_with("hc_"):
				mi.set_surface_override_material(i, mat(sm.resource_name))
		if far:
			mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	inst.position = pos
	inst.rotation_degrees.y = yaw
	inst.scale = Vector3.ONE * s
	parent.add_child(inst)
	return inst

static func banner(parent: Node, top: Vector3, yaw: float, w: float, h: float, sd: float = 0.0) -> Node3D:
	var root := Node3D.new()
	root.position = top
	root.rotation_degrees.y = yaw
	parent.add_child(root)
	var pm := PlaneMesh.new()
	pm.orientation = PlaneMesh.FACE_Z
	pm.size = Vector2(w, h)
	pm.subdivide_width = 7
	pm.subdivide_depth = 22
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.position = Vector3(0.0, -h * 0.5 - 0.05, 0.0)
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/painted_cloth.gdshader")
	m.set_shader_parameter("aspect", h / w)
	m.set_shader_parameter("seed", sd)
	mi.material_override = m
	root.add_child(mi)
	var rod := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.055
	cm.bottom_radius = 0.055
	cm.height = w + 0.5
	rod.mesh = cm
	rod.material_override = mat("hc_bronze")
	rod.rotation_degrees.z = 90.0
	root.add_child(rod)
	for sx in [-1.0, 1.0]:
		var knob := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.11
		sm.height = 0.26
		knob.mesh = sm
		knob.material_override = mat("hc_gold")
		knob.position.x = sx * (w * 0.5 + 0.28)
		root.add_child(knob)
	return root

static var _flame_tex: GradientTexture2D

static func fire(kit, parent: Node, pos: Vector3, s: float = 1.0) -> void:
	flame(parent, pos, s)
	kit.light(parent, pos + Vector3(0.0, 0.7, 0.0), Color("#ffa24a"), 1.5, 7.5 * s)

static func flame(parent: Node, pos: Vector3, s: float = 1.0) -> void:
	if _flame_tex == null:
		var gr := Gradient.new()
		gr.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
		gr.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0)])
		_flame_tex = GradientTexture2D.new()
		_flame_tex.gradient = gr
		_flame_tex.fill = GradientTexture2D.FILL_RADIAL
		_flame_tex.fill_from = Vector2(0.5, 0.5)
		_flame_tex.fill_to = Vector2(1.0, 0.5)
		_flame_tex.width = 64
		_flame_tex.height = 64
	var p := CPUParticles3D.new()
	p.name = "Flame"
	p.amount = 26
	p.lifetime = 0.85
	p.preprocess = 1.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.34 * s
	p.direction = Vector3.UP
	p.spread = 9.0
	p.gravity = Vector3(0.0, 1.6, 0.0)
	p.initial_velocity_min = 0.7 * s
	p.initial_velocity_max = 1.5 * s
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 0.7))
	curve.add_point(Vector2(0.25, 1.0))
	curve.add_point(Vector2(1.0, 0.08))
	p.scale_amount_curve = curve
	p.scale_amount_min = 0.7 * s
	p.scale_amount_max = 1.2 * s
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.3, 0.7, 1.0])
	ramp.colors = PackedColorArray([Color(1.0, 0.86, 0.5, 0.9), Color(1.0, 0.55, 0.16, 0.75), Color(0.9, 0.2, 0.05, 0.4), Color(0.4, 0.05, 0.02, 0.0)])
	p.color_ramp = ramp
	var q := QuadMesh.new()
	q.size = Vector2(0.5, 0.72)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = _flame_tex
	q.material = m
	p.mesh = q
	p.position = pos
	parent.add_child(p)

static func brazier(kit, parent: Node, base: Vector3, s: float = 1.0) -> void:
	piece(parent, "hc_brazier", base, 0.0, s)
	kit.collider(parent, Vector3(0.9, 1.6, 0.9) * s, base + Vector3(0.0, 0.8 * s, 0.0))
	fire(kit, parent, base + Vector3(0.0, 1.6 * s, 0.0), s)

## A knight of the Order on a tiered base; colliders are two simple boxes.
static func knight(kit, parent: Node, base: Vector3, yaw: float, s: float, plinth: bool = true, collide: bool = true) -> Node3D:
	var root := Node3D.new()
	root.position = base
	root.rotation_degrees.y = yaw
	parent.add_child(root)
	var y := 0.0
	if plinth:
		piece(root, "hc_plinth", Vector3.ZERO, 0.0, s)
		y = 2.3 * s
	piece(root, "hc_statue", Vector3(0.0, y, 0.0), 0.0, s)
	if collide:
		if plinth:
			kit.collider(root, Vector3(4.4, 0.7, 4.4) * s, Vector3(0.0, 0.3 * s, 0.0))
			kit.collider(root, Vector3(3.4, 2.3, 3.4) * s, Vector3(0.0, 1.15 * s, 0.0))
		kit.collider(root, Vector3(2.0, 7.0, 1.8) * s, Vector3(0.0, y + 3.5 * s, 0.0))
	return root

# ================================================================== composition
func build(kit) -> void:
	k = kit
	name = "CourtyardArt"
	rng.seed = 20261224
	var t0 := Time.get_ticks_msec()
	_architecture()
	_terrace()
	_water()
	_trees()
	_floor()
	_props()
	_ivy()
	_meadow()
	_falling_leaves()
	print("COURTYARD_ART ms=", Time.get_ticks_msec() - t0, " nodes=", get_child_count())

func keep(x: float, z: float, r: float) -> void:
	_keep.append(Vector3(x, z, r))

func _bay(kind: String, x: float, y: float, z: float, yaw: float) -> void:
	piece(self, kind, Vector3(x, y, z), yaw)
	var off := Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(-3.0, 0.0, 0.0)
	k.collider(self, Vector3(1.5, 4.4, 1.5), Vector3(x, y + 2.2, z) + off)
	keep(x + off.x, z + off.z, 1.0)

func _pier(x: float, y: float, z: float) -> void:
	piece(self, "hc_pier", Vector3(x, y, z), 0.0)
	k.collider(self, Vector3(1.5, 4.6, 1.5), Vector3(x, y + 2.3, z))
	keep(x, z, 1.0)

func _architecture() -> void:
	# Arcades along the west and north-east walls (yaw 90: a bay's left pier is its south end).
	for z in [-27.0, -21.0, -9.5]:
		_bay("hc_arcade", -27.0, 0.0, z, 90.0)
	_bay("hc_arcade_broken", -27.0, 0.0, -15.0, 90.0)
	_pier(-27.0, 0.0, -30.0)
	for z in [21.0, 15.0]:
		_bay("hc_arcade", -27.5, 0.0, z, 90.0)
	_bay("hc_arcade_broken", -27.5, 0.0, 9.0, 90.0)
	_pier(-27.5, 0.0, 6.0)
	for z in [-15.0, -27.0]:
		_bay("hc_arcade", 28.0, 0.0, z, 90.0)
	_bay("hc_arcade_broken", 28.0, 0.0, -21.0, 90.0)
	_pier(28.0, 0.0, -30.0)
	# The aqueduct closes the south side; the archive road runs under its middle arch.
	for i in range(-3, 4):
		var x := i * 8.0
		var broken := i == -1 or i == 3
		piece(self, "hc_aqueduct_broken" if broken else "hc_aqueduct", Vector3(x, -0.35, AQ_Z), 180.0 if i == -1 else 0.0)
	for i in range(-4, 4):
		var x := i * 8.0 + 4.0
		k.collider(self, Vector3(2.3, 8.0, 2.7), Vector3(x, 3.6, AQ_Z))
		keep(x, AQ_Z, 1.8)
	# The broken gate of the Oathkeepers, its banner still flying.
	var ga := Vector3(-15.0, 0.0, -20.5)
	var gate := piece(self, "hc_ruin_arch", ga, 28.0)
	if gate != null:
		for sx in [-1.0, 1.0]:
			k.collider(gate, Vector3(2.0, 6.0, 2.0), Vector3(sx * 3.85, 3.0, 0.0))
			var w := gate.transform * Vector3(sx * 3.85, 0.0, 0.0)
			keep(w.x, w.z, 1.7)
		banner(gate, Vector3(2.0, 8.0, -1.25), 180.0, 1.7, 4.4, 3.0).get_child(0)
	for p in [[-4.0, 1.0], [4.0, 2.0], [-12.0, 5.0], [12.0, 6.0]]:
		banner(self, Vector3(float(p[0]), 8.1, AQ_Z - 1.75), 180.0, 1.7, 4.6, float(p[1]))
	# The avenue from the north gate: broken piers and two low knights watch it.
	for side in [-1.0, 1.0]:
		_pier(side * 7.6, 0.0, -25.0)
		banner(self, Vector3(side * 7.6, 3.95, -24.05), 0.0, 0.9, 2.6, side * 4.0 + 9.0)

func _terrace() -> void:
	var r := TERRACE
	var cz := r.position.y + r.size.y * 0.5
	var top := Vector3(r.position.x + r.size.x * 0.5, TERRACE_Y * 0.5, cz)
	k.collider(self, Vector3(r.size.x, TERRACE_Y, r.size.y), top)
	k.box(self, Vector3(r.size.x - 0.4, 0.2, r.size.y - 0.4), Vector3(top.x, TERRACE_Y - 0.08, cz), mat("hc_bed"), false)
	var stair_z := cz
	var x0 := r.position.x
	# West face: walls either side of the stair.
	for z in [6.0, 8.6, 18.4, 21.0]:
		piece(self, "hc_terrace", Vector3(x0 + 0.1 + (0.05 if z == 8.6 or z == 18.4 else 0.0), 0.0, z), 90.0)
	for x in [18.0, 22.0, 26.0, 30.0, 32.0]:
		piece(self, "hc_terrace", Vector3(x, 0.0 if x < 32.0 else 0.03, r.position.y + 0.1), 0.0)
		piece(self, "hc_terrace", Vector3(x, 0.0 if x < 32.0 else 0.03, r.end.y - 0.1), 180.0)
	piece(self, "hc_stairs", Vector3(x0 - 2.2, 0.0, stair_z), 90.0)
	# A ramp under the steps keeps the climb smooth.
	var run := 2.75
	var ang := atan2(TERRACE_Y, run)
	var ln := sqrt(run * run + TERRACE_Y * TERRACE_Y)
	k.collider(self, Vector3(ln, 0.4, 5.0), Vector3(x0 - run * 0.5, TERRACE_Y * 0.5, stair_z) + Vector3(sin(ang), -cos(ang), 0.0) * 0.2, Vector3(0.0, 0.0, rad_to_deg(ang)))
	for sz in [-1.0, 1.0]:
		k.collider(self, Vector3(3.0, 1.8, 0.6), Vector3(x0 - 1.4, 0.9, stair_z + sz * 2.85))
	keep(x0 - 1.5, stair_z, 3.4)
	# The Oathkeeper: the hero statue, looking out over the arena.
	knight(k, self, Vector3(24.0, TERRACE_Y, cz), 62.0, 1.3)
	keep(24.0, cz, 3.6)
	for z in [20.0, 14.0, 8.0]:
		_bay("hc_arcade" if z != 14.0 else "hc_arcade_broken", 31.8, TERRACE_Y - 0.05, z, 90.0)
	_pier(31.8, TERRACE_Y - 0.05, 5.0)
	for z in [cz - 4.6, cz + 4.6]:
		brazier(k, self, Vector3(x0 + 1.9, TERRACE_Y, z), 1.05)
		keep(x0 + 1.9, z, 0.9)
	var hero = load("res://scripts/world/hero_set.gd")
	if hero.on():
		hero.terrace(k, self, r, TERRACE_Y)
		keep(24.0, cz, 5.0)
	# A postern stair drops through the east breach to the outer bank.
	k.collider(self, Vector3(7.0, 0.4, 3.4), Vector3(36.4, 0.35, 15.5), Vector3(0.0, 0.0, -31.0))
	piece(self, "hc_stairs", Vector3(35.9, 0.0, 15.5), -90.0)

func _water() -> void:
	piece(self, "hc_basin", POOL)
	for i in range(12):
		var a := TAU * i / 12.0
		k.collider(self, Vector3(0.8, 0.9, 2.75), POOL + Vector3(cos(a) * 5.0, 0.45, sin(a) * 5.0), Vector3(0.0, -rad_to_deg(a), 0.0))
	keep(POOL.x, POOL.z, 5.8)
	var w := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 4.8
	cm.bottom_radius = 4.8
	cm.height = 0.02
	cm.radial_segments = 40
	w.mesh = cm
	var wm := ShaderMaterial.new()
	wm.shader = load("res://assets/shaders/vareth_water.gdshader")
	if not OS.get_cmdline_user_args().has("--old-water"):
		wm.set_shader_parameter("waves", load("res://assets/textures/water/waves.png"))
		wm.set_shader_parameter("waved", 1.0)
	wm.set_shader_parameter("shallow", Color("#6fe0d2"))
	wm.set_shader_parameter("deep", Color("#1f8f98"))
	wm.set_shader_parameter("sky", Color("#8fcfd6"))
	wm.set_shader_parameter("flow", Vector2(0.0, -1.0))
	wm.set_shader_parameter("flow_speed", 0.35)
	wm.set_shader_parameter("clarity", 0.45)
	wm.set_shader_parameter("foam_amount", 0.2)
	w.material_override = wm
	w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.position = POOL + Vector3(0.0, 0.62, 0.0)
	add_child(w)
	# The channel's last water pours from the aqueduct into the pool.
	var path := PackedVector3Array()
	for i in range(17):
		var t := i / 16.0
		path.append(Vector3(POOL.x, 13.75 - 13.1 * t * t, AQ_Z - 1.1 - 2.6 * t))
	_fall(path, 2.3)
	k.mist_sheet(self, POOL + Vector3(0.0, 0.75, 2.6), Vector2(5.0, 4.0), 0.22, Color("#f0f6f4"))
	# Falls down the southern cliffs.
	for spec in [[-24.0, 116.0, 5.0], [21.0, 116.0, 6.5]]:
		var fp := PackedVector3Array()
		for i in range(20):
			var z: float = lerpf(float(spec[1]), 91.0, i / 19.0)
			fp.append(Vector3(float(spec[0]) + sin(i * 0.7) * 0.5, k.gy(float(spec[0]), z) + 0.6, z - 0.6))
		_fall(fp, float(spec[2]))

func _fall(path: PackedVector3Array, width: float) -> void:
	fall(self, path, width)

## Falling water along a path (top to foot), as a ribbon across the direction it falls in.
static func fall(parent: Node, path: PackedVector3Array, width: float) -> MeshInstance3D:
	var flat := path[path.size() - 1] - path[0]
	flat.y = 0.0
	flat = flat.normalized() if flat.length() > 0.01 else Vector3.FORWARD
	var across := Vector3.UP.cross(flat).normalized()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var length := 0.0
	for i in range(1, path.size()):
		length += path[i].distance_to(path[i - 1])
	var n := 6
	var run := 0.0
	for i in range(path.size()):
		if i > 0:
			run += path[i].distance_to(path[i - 1])
		var d := (path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]).normalized()
		var nrm := across.cross(d).normalized()
		if nrm.dot(flat + Vector3.UP * 0.3) < 0.0:
			nrm = -nrm
		var v := run / length
		for j in range(n + 1):
			var u := float(j) / n
			st.set_uv(Vector2(u, v))
			st.set_normal(nrm)
			st.add_vertex(path[i] + across * (u - 0.5) * width * (1.0 + 0.25 * v) + nrm * 0.25 * sin(u * PI))
	for i in range(path.size() - 1):
		for j in range(n):
			var a := i * (n + 1) + j
			for q in [a, a + 1, a + n + 1, a + 1, a + n + 2, a + n + 1]:
				st.add_index(q)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/painted_fall.gdshader")
	m.set_shader_parameter("len", length)
	m.set_shader_parameter("wide", width)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	parent.add_child(mi)
	return mi

## A round pool surface.
static func pool(parent: Node, pos: Vector3, r: float, shallow: String = "#6fe0d2", deep: String = "#1f8f98", clarity: float = 0.45) -> MeshInstance3D:
	var w := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = 0.02
	cm.radial_segments = 40
	w.mesh = cm
	var wm := ShaderMaterial.new()
	wm.shader = load("res://assets/shaders/vareth_water.gdshader")
	if not OS.get_cmdline_user_args().has("--old-water"):
		wm.set_shader_parameter("waves", load("res://assets/textures/water/waves.png"))
		wm.set_shader_parameter("waved", 1.0)
	wm.set_shader_parameter("shallow", Color(shallow))
	wm.set_shader_parameter("deep", Color(deep))
	wm.set_shader_parameter("sky", Color("#8fcfd6"))
	wm.set_shader_parameter("flow", Vector2(0.0, -1.0))
	wm.set_shader_parameter("flow_speed", 0.35)
	wm.set_shader_parameter("clarity", clarity)
	wm.set_shader_parameter("foam_amount", 0.2)
	w.material_override = wm
	w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	w.position = pos
	parent.add_child(w)
	return w

func _trees() -> void:
	# kind, x, y, z, yaw, scale. They frame the walk in from the north and the statue's terrace.
	for t in [[2, -10.5, 0.0, -28.0, 20.0, 0.95], [0, -21.5, 0.0, -26.0, 140.0, 1.0], [1, -20.0, 0.0, -11.5, 60.0, 1.05], [0, 13.0, 0.0, -27.5, 250.0, 1.05],
			[2, 21.5, 0.0, -19.0, 100.0, 1.0], [1, 28.5, TERRACE_Y, 7.0, 10.0, 0.95], [0, 28.0, TERRACE_Y, 20.3, 190.0, 0.9], [1, -24.5, 0.0, 14.5, 300.0, 0.95],
			[0, 12.5, 0.0, 27.0, 30.0, 0.85], [2, -30.5, 0.0, 28.5, 0.0, 0.9], [2, -42.0, 0.0, -14.0, 0.0, 1.0], [0, 44.0, 0.0, -20.0, 0.0, 1.1], [2, 14.0, 0.0, -44.0, 0.0, 1.0], [1, -13.0, 0.0, -42.0, 0.0, 1.1]]:
		var p := Vector3(float(t[1]), float(t[2]), float(t[3]))
		if p.y == 0.0:
			p.y = k.gy(p.x, p.z) - 0.05
		var s: float = t[5]
		var tr := piece(self, "hc_redtree_%d" % int(t[0]), p, float(t[4]), s)
		# Winter-green pines' company: red is kept as an accent by the statue and the north walk.
		if tr != null and not (p.x > 27.0 and p.z > 15.0 or p.x < -20.0 and p.z < -20.0):
			for n in tr.find_children("*", "MeshInstance3D", true, false):
				var mi := n as MeshInstance3D
				for i in mi.mesh.get_surface_count():
					if mi.mesh.surface_get_material(i).resource_name == "hc_leaf":
						mi.set_surface_override_material(i, mat("hc_leaf_pale" if t[0] != 1 else "hc_leaf_dun"))
		k.collider(self, Vector3(0.9, 4.0, 0.9) * s, p + Vector3(0.0, 2.0, 0.0))
		keep(p.x, p.z, 0.9)

# ------------------------------------------------------------------ paving
func paved(x: float, z: float) -> bool:
	if absf(x) > 33.0 or absf(z) > 34.5:
		return absf(x) < 3.2 and absf(z) < 46.0
	if Vector2(x, z).distance_to(ARENA) < 12.2:
		return true
	if absf(x) < 3.4 and z < 7.5 or absf(x) < 2.6 and z > 20.0:
		return true
	if z > -5.6 and z < 0.4:
		return true
	var dm := Vector2(x, z - 14.0).length()
	return dm < 9.6

## Ground height, counting the Hall of Arrival's raised floor.
func _gy(x: float, z: float) -> float:
	return 0.5 if absf(x) < 8.8 and z > -22.9 and z < -13.1 else float(k.gy(x, z))

func _blocked(x: float, z: float) -> bool:
	if Vector2(x, z - 14.0).length() < 6.9:
		return true
	for c in _keep:
		if Vector2(x - c.x, z - c.y).length() < c.z:
			return true
	return false

func _stone_poly(st: SurfaceTool, pts: PackedVector2Array, y: float, h: float) -> void:
	var c := Vector2.ZERO
	for p in pts:
		c += p
	c /= pts.size()
	var tilt := Vector2(rng.randf_range(-0.02, 0.02), rng.randf_range(-0.02, 0.02))
	var wear := rng.randf()
	var top := PackedVector3Array()
	var rim := PackedVector3Array()
	var foot := PackedVector3Array()
	for p in pts:
		var d := p - c
		var q := c + d * (1.0 - 0.075 / maxf(d.length(), 0.2))
		var lift := h + tilt.dot(d)
		top.append(Vector3(q.x, y + lift, q.y))
		rim.append(Vector3(p.x, y + lift - 0.035, p.y))
		foot.append(Vector3(p.x, y - 0.12, p.y))
	var n := pts.size()
	var cc := Vector3(c.x, y + h - 0.012 * wear, c.y)
	for i in range(n):
		var j := (i + 1) % n
		_tri(st, cc, top[i], top[j], Color(0.95, 0.12 + 0.2 * wear, 0.0), Color(0.86, 0.3, 0.0))
		_quad(st, top[i], rim[i], rim[j], top[j], Color(0.9, 0.75, 0.0))
		_quad(st, rim[i], foot[i], foot[j], rim[j], Color(0.45, 0.1, 0.5))

func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color) -> void:
	st.set_color(ca)
	st.add_vertex(a)
	st.set_color(cb)
	st.add_vertex(b)
	st.add_vertex(c)

func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
	st.set_color(col)
	for v in [a, b, c, a, c, d]:
		st.add_vertex(v)

func _floor() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var count := 0
	# The arena: rings of wedge stones about the Order's mark.
	var r0 := 3.05
	while r0 < 12.0:
		var dr := rng.randf_range(0.95, 1.25)
		var n := int(round(TAU * (r0 + dr * 0.5) / rng.randf_range(1.35, 1.7)))
		var off := rng.randf()
		for i in range(n):
			if rng.randf() < lerpf(0.02, 0.24, (r0 - 3.0) / 9.0):
				continue
			var pts := PackedVector2Array()
			var g := 0.045
			for q in [[r0 + g, g], [r0 + dr - g, g], [r0 + dr - g, -g], [r0 + g, -g]]:
				var side := 0.0 if float(q[1]) > 0.0 else 1.0
				var rr: float = float(q[0]) + rng.randf_range(-0.03, 0.03)
				var a := TAU * (i + off + side) / n + float(q[1]) / rr + rng.randf_range(-0.012, 0.012)
				pts.append(ARENA + Vector2(cos(a), sin(a)) * rr)
			var c := (pts[0] + pts[2]) * 0.5
			if _blocked(c.x, c.y):
				continue
			_stone_poly(st, pts, k.gy(c.x, c.y), 0.05 + rng.randf() * 0.03)
			count += 1
		r0 += dr
	# Roads and the terrace: worn courses of uneven slabs.
	count += _slabs(st, Rect2(-33.0, -46.0, 66.0, 81.0), false)
	count += _slabs(st, TERRACE.grow(-0.5), true)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "Flagstones"
	mi.mesh = st.commit()
	mi.material_override = mat("hc_paving")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var disc := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(6.2, 6.2)
	disc.mesh = pm
	var im := ShaderMaterial.new()
	im.shader = load("res://assets/shaders/painted_inlay.gdshader")
	disc.material_override = im
	disc.position = Vector3(ARENA.x, k.gy(ARENA.x, ARENA.y) + 0.07, ARENA.y)
	disc.rotation_degrees.y = 180.0
	add_child(disc)
	print("COURTYARD_FLOOR stones=", count)

func _slabs(st: SurfaceTool, area: Rect2, terrace: bool) -> int:
	var made := 0
	var z := area.position.y
	while z < area.end.y:
		var dz := rng.randf_range(0.85, 1.25)
		var x := area.position.x + rng.randf_range(-0.8, 0.0)
		while x < area.end.x:
			var dx := rng.randf_range(0.95, 1.75)
			var c := Vector2(x + dx * 0.5, z + dz * 0.5)
			x += dx
			if c.x < area.position.x or c.x > area.end.x or c.y > area.end.y:
				continue
			var y := TERRACE_Y
			var gone := 0.1
			if not terrace:
				if TERRACE.grow(0.6).has_point(c) or c.distance_to(ARENA) < 12.55:
					continue
				var pv := paved(c.x, c.y)
				# Off the roads only strays survive in the grass, thinning outward.
				gone = 0.1 if pv else 0.93
				if pv and not (paved(c.x + 1.0, c.y) and paved(c.x - 1.0, c.y) and paved(c.x, c.y + 1.0) and paved(c.x, c.y - 1.0)):
					gone = 0.4
				if absf(c.y) > 34.5:
					gone = maxf(gone, 0.35)
				y = _gy(c.x, c.y)
				if y == 0.5:
					gone = 0.06
			if rng.randf() < gone or _blocked(c.x, c.y):
				continue
			var g := 0.05
			var hx := dx * 0.5 - g
			var hz := dz * 0.5 - g
			var pts := PackedVector2Array()
			for q in [Vector2(-hx, -hz), Vector2(hx, -hz), Vector2(hx, hz), Vector2(-hx, hz)]:
				pts.append(c + (q as Vector2) + Vector2(rng.randf_range(-0.05, 0.05), rng.randf_range(-0.05, 0.05)))
			if rng.randf() < 0.3:       # a corner broken off
				var i := rng.randi() % 4
				var p := pts[i]
				var after := p.lerp(pts[(i + 1) % 4], rng.randf_range(0.2, 0.45))
				pts[i] = p.lerp(pts[(i + 3) % 4], rng.randf_range(0.2, 0.45))
				pts.insert(i + 1, after)
			_stone_poly(st, pts, y, 0.04 + rng.randf() * 0.045)
			made += 1
		z += dz
	return made

# ------------------------------------------------------------------ props
func _props() -> void:
	for p in [[-12.8, -6.0], [14.2, -8.5], [-10.5, 12.0], [9.6, 21.8], [-5.2, -30.5], [5.2, -30.5]]:
		var b := Vector3(float(p[0]), k.gy(float(p[0]), float(p[1])), float(p[1]))
		brazier(k, self, b)
		keep(b.x, b.z, 0.8)
	# The old burial plot, west of the avenue and by the arena's edge.
	for g in [[-6.0, 5.2, 14.0, 1.0], [-7.9, 4.0, -10.0, 0.85], [-9.6, 5.6, 22.0, 1.1], [-8.4, 7.4, 5.0, 0.75], [9.4, 7.4, -14.0, 0.95], [11.0, 6.2, 12.0, 0.8], [-13.5, -10.5, 6.0, 1.0], [-15.6, -9.4, -14.0, 0.9]]:
		var p := Vector3(float(g[0]), 0.0, float(g[1]))
		p.y = k.gy(p.x, p.z)
		var n := piece(self, "hc_grave", p, float(g[2]) + 180.0, float(g[3]))
		if n != null:
			n.rotation_degrees.z = float(g[2]) * 0.35
			k.collider(self, Vector3(0.9, 1.2, 0.35) * float(g[3]), p + Vector3(0.0, 0.6, 0.0), Vector3(0.0, float(g[2]), 0.0))
		keep(p.x, p.z, 0.5)
	# Fallen carving, thickest under the breaks; the arena and the roads stay clear.
	var kinds := ["hc_frag_block", "hc_frag_drum", "hc_frag_cap", "hc_frag_arch"]
	for f in [[-22.5, -15.5], [-23.5, -13.0], [-21.8, -17.5], [-11.5, -22.6], [-10.2, -20.2], [-8.6, -23.0], [23.6, -21.8], [24.8, -23.5], [22.6, -24.0], [-23.2, 8.6], [-24.4, 10.4],
			[-10.4, 28.2], [-8.6, 27.4], [-6.9, 29.0], [21.6, 28.6], [23.4, 27.2], [25.0, 28.8], [14.3, 1.8], [-17.5, 8.8], [11.4, -20.5], [13.2, -18.6], [-14.2, 14.8]]:
		var x: float = f[0]
		var z: float = f[1]
		var s := rng.randf_range(0.75, 1.25)
		var n := piece(self, kinds[rng.randi() % 4], Vector3(x, k.gy(x, z) - 0.08, z), rng.randf() * 360.0, s)
		if n != null:
			n.rotation_degrees.x = rng.randf_range(-12.0, 12.0)
			n.rotation_degrees.z = rng.randf_range(-10.0, 10.0)
		k.collider(self, Vector3(1.3, 0.8, 1.0) * s, Vector3(x, k.gy(x, z) + 0.38 * s, z))
		keep(x, z, 0.8)
	for i in range(34):
		var a := rng.randf() * TAU
		var e := rng.randf_range(27.0, 31.0)
		var x := clampf(cos(a) * 44.0, -e, e)
		var z := clampf(sin(a) * 44.0, -e, e)
		if paved(x, z) or TERRACE.grow(2.0).has_point(Vector2(x, z)) or _blocked(x, z) or z > 28.0:
			continue
		var s := rng.randf_range(0.45, 1.25)
		piece(self, "hc_rock_%d" % (i % 4), Vector3(x, k.gy(x, z) - 0.25 * s, z), rng.randf() * 360.0, s)
		if s > 0.7:
			k.collider(self, Vector3(2.0, 1.6, 1.9) * s, Vector3(x, k.gy(x, z) + 0.6 * s, z))
		keep(x, z, 1.1 * s)
		for j in range(2):
			_shrub(x + rng.randf_range(-1.6, 1.6), z + rng.randf_range(-1.6, 1.6))
	for i in range(46):
		_shrub(rng.randf_range(-32.0, 32.0), rng.randf_range(-32.0, 30.0))
	for z in [5.6, 9.2, 18.0, 21.6]:
		_shrub(TERRACE.position.x - 0.9, z)
	for i in range(7):
		var x := rng.randf_range(18.0, 30.0)
		var z := rng.randf_range(5.0, 22.0)
		if not _blocked(x, z):
			piece(self, "hc_shrub_%d" % (i % 2), Vector3(x, TERRACE_Y - 0.1, z), rng.randf() * 360.0, rng.randf_range(0.7, 1.1))

func _shrub(x: float, z: float) -> void:
	if paved(x, z) or _blocked(x, z) or TERRACE.has_point(Vector2(x, z)):
		return
	piece(self, "hc_shrub_%d" % (0 if rng.randf() < 0.62 else 1), Vector3(x, k.gy(x, z) - 0.12, z), rng.randf() * 360.0, rng.randf_range(0.7, 1.35))

func _ivy() -> void:
	# Position of the top edge, yaw (the curtain faces -Z at 0), scale.
	var put := func(kind: String, p: Vector3, yaw: float, s: float) -> void:
		piece(self, kind, p, yaw, s)
	for side in [-1.0, 1.0]:
		var x: float = -26.35 if side < 0.0 else 27.35
		var face := -90.0 if side < 0.0 else 90.0
		for z in ([-28.6, -25.8, -21.4, -19.0, -9.4, 13.6, 16.6, 20.8, 22.6] if side < 0.0 else [-28.4, -26.0, -16.6, -13.4]):
			put.call("hc_ivy_curtain" if rng.randf() < 0.65 else "hc_ivy_tress", Vector3(x - (0.5 if side < 0.0 and z > 0.0 else 0.0), rng.randf_range(8.3, 8.75), z), face, rng.randf_range(0.9, 1.35))
	for x in [-25.5, -22.0, -10.4, -3.0, 1.6, 6.4, 9.8, 14.6, 17.0, 24.6]:
		var high := rng.randf() < 0.45
		put.call("hc_ivy_curtain" if rng.randf() < 0.55 else "hc_ivy_tress", Vector3(x, 14.4 if high and absf(x + 8.0) > 5.0 and x < 19.0 else 8.7, AQ_Z - (1.25 if high else 1.45)), 0.0, rng.randf_range(1.2, 1.9))
	for x in [17.4, 20.6, 25.0, 29.4]:
		put.call("hc_ivy_curtain", Vector3(x, 2.1, TERRACE.position.y - 0.45), 0.0, 0.72)
	for z in [5.4, 7.6, 18.9, 22.0]:
		put.call("hc_ivy_curtain", Vector3(TERRACE.position.x - 0.45, 2.1, z), 90.0, 0.72)
	for z in [6.6, 12.4, 18.8, 21.6]:
		put.call("hc_ivy_curtain", Vector3(31.15, 10.5, z), 90.0, 1.25)
	# Curtain walls between the arcades and the towers.
	for i in range(16):
		var t := rng.randf_range(-31.0, 31.0)
		var w := i % 4
		if w == 0 and absf(t) > 8.5:
			put.call("hc_ivy_curtain", Vector3(t, rng.randf_range(4.0, 4.8), -33.1), 180.0, rng.randf_range(1.0, 1.5))
		elif w == 1 and absf(t + 1.5) > 8.0:
			put.call("hc_ivy_curtain", Vector3(-33.1, rng.randf_range(4.0, 4.8), t), -90.0, rng.randf_range(1.0, 1.5))
		elif w == 2 and t < -11.0:
			put.call("hc_ivy_curtain", Vector3(33.1, rng.randf_range(4.0, 4.8), t), 90.0, rng.randf_range(1.0, 1.5))
	var gate := get_node_or_null("hc_ruin_arch") as Node3D
	var gx := Transform3D(Basis(Vector3.UP, deg_to_rad(28.0)), Vector3(-15.0, 0.0, -20.5))
	for q in [Vector3(-3.6, 10.9, -1.0), Vector3(-1.4, 11.0, -1.05), Vector3(-4.3, 6.0, -0.9)]:
		put.call("hc_ivy_curtain", gx * (q as Vector3), 28.0, 1.35)
		put.call("hc_ivy_curtain", gx * Vector3(q.x, q.y, -q.z), 208.0, 1.35)

# ------------------------------------------------------------------ meadow
func _tuft_mesh(blades: int, h: float, spread: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(blades):
		var a := rng.randf() * TAU
		var b := Vector3(cos(a), 0.0, sin(a)) * rng.randf() * spread
		var lean := Vector3(cos(a), 0.0, sin(a)) * rng.randf_range(0.05, 0.4) * h
		var side := Vector3(-sin(a), 0.0, cos(a)).rotated(Vector3.UP, rng.randf_range(-0.8, 0.8)) * rng.randf_range(0.014, 0.024)
		var hh := h * rng.randf_range(0.55, 1.15)
		var hue := rng.randf()
		var v := [b - side, b + side, b + side * 0.75 + lean * 0.35 + Vector3.UP * hh * 0.55, b - side * 0.75 + lean * 0.35 + Vector3.UP * hh * 0.55, b + lean + Vector3.UP * hh]
		var c := [Color(0.3, hue, 0.0), Color(0.3, hue, 0.0), Color(0.72, hue, 0.4), Color(0.72, hue, 0.4), Color(1.0, hue, 1.0)]
		var n := Vector3(cos(a), 0.6, sin(a)).normalized()
		for q in [0, 1, 2, 0, 2, 3, 3, 2, 4]:
			st.set_normal(n)
			st.set_color(c[q])
			st.add_vertex(v[q])
	return st.commit()

func _flower_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for i in range(6):
		var a := rng.randf() * TAU
		var b := Vector3(cos(a), 0.0, sin(a)) * rng.randf() * 0.28
		var top := b + Vector3(rng.randf_range(-0.06, 0.06), rng.randf_range(0.2, 0.42), rng.randf_range(-0.06, 0.06))
		var hue := rng.randf()
		for v in [b - Vector3(0.008, 0, 0), b + Vector3(0.008, 0, 0), top]:
			st.set_color(Color(0.2, 0.0, 0.0 if v != top else 0.8))
			st.add_vertex(v)
		var tilt := Vector3(rng.randf_range(-0.4, 0.4), 1.0, rng.randf_range(-0.4, 0.4)).normalized()
		var ux := tilt.cross(Vector3.RIGHT).normalized()
		var uz := tilt.cross(ux)
		for p in range(5):
			var t0 := TAU * p / 5.0
			var d := ux * cos(t0) + uz * sin(t0)
			var s := (ux * -sin(t0) + uz * cos(t0)) * 0.026
			for v in [top, top + d * 0.045 + s + tilt * 0.012, top + d * 0.075, top, top + d * 0.075, top + d * 0.045 - s + tilt * 0.012]:
				st.set_color(Color(0.75 if v == top else 1.0, hue, 0.8))
				st.add_vertex(v)
	return st.commit()

func _scatter(label: String, meshes: Array, m: Material, tries: int, accept: Callable, smin: float, smax: float, vis: float) -> void:
	var cell := 11.0
	var buckets := {}
	var total := 0
	for i in range(tries):
		var x := rng.randf_range(-36.0, 36.0)
		var z := rng.randf_range(-58.0, 34.0)
		var y: float = accept.call(x, z)
		if is_nan(y):
			continue
		var key := Vector3i(floori(x / cell), floori(z / cell), rng.randi() % meshes.size())
		if not buckets.has(key):
			buckets[key] = []
		var s := rng.randf_range(smin, smax)
		buckets[key].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.8, 1.2), s)), Vector3(x, y - 0.02, z)))
		total += 1
	for key in buckets:
		var xf: Array = buckets[key]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = meshes[key.z]
		mm.instance_count = xf.size()
		for i in range(xf.size()):
			mm.set_instance_transform(i, xf[i])
		mm.visible_instance_count = int(xf.size() * GoldenLook.density())
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		mi.visibility_range_end = vis
		mi.visibility_range_end_margin = 6.0
		mi.add_to_group("density_scaled")
		add_child(mi)
	print("COURTYARD_SCATTER ", label, " ", total)

func _meadow() -> void:
	var nz := FastNoiseLite.new()
	nz.seed = 5
	nz.frequency = 0.055
	var ground := func(x: float, z: float) -> float:
		if TERRACE.grow(0.4).has_point(Vector2(x, z)):
			return NAN
		if _blocked(x, z) or Vector2(x, z).distance_to(ARENA) < 3.2:
			return NAN
		var pv := paved(x, z)
		if pv and rng.randf() < (0.93 if Vector2(x, z).distance_to(ARENA) < 8.0 else 0.82):
			return NAN
		if not pv and nz.get_noise_2d(x, z) < -0.32 and rng.randf() < 0.75:
			return NAN
		if _gy(x, z) == 0.5:
			return NAN
		if z < -50.0 and rng.randf() < (-50.0 - z) / 8.0:
			return NAN
		return k.gy(x, z)
	_scatter("grass", [_tuft_mesh(11, 0.34, 0.2), _tuft_mesh(9, 0.24, 0.24), _tuft_mesh(13, 0.46, 0.17)], mat("grass"), 30000, ground, 0.7, 1.35, 52.0)
	var bare := func(x: float, z: float) -> float:
		return NAN if paved(x, z) or paved(x + 0.8, z) or paved(x - 0.8, z) or paved(x, z + 0.8) or paved(x, z - 0.8) or absf(x) < 3.2 else float(ground.call(x, z))
	preload("res://scripts/world/wild.gd").sanctuary(k, self, Rect2(-36, -56, 72, 88), 2600, bare, 61)
	var bloom := FastNoiseLite.new()
	bloom.frequency = 0.09
	var i := 0
	for id in ["petal_white", "petal_gold", "petal_blue", "petal_red"]:
		bloom.seed = 40 + i
		var th := 0.16
		var where := func(x: float, z: float) -> float:
			if bloom.get_noise_2d(x, z) < th or paved(x, z):
				return NAN
			return ground.call(x, z)
		_scatter(id, [_flower_mesh(), _flower_mesh()], mat(id), 2600, where, 0.8, 1.3, 38.0)
		i += 1

## One side of the Hall of Arrival: a standing arch and a snapped pier on the raised floor.
static func hall_side(kit, parent: Node, side: float, z: float) -> void:
	var x := side * 7.4
	piece(parent, "hc_arcade" if side < 0.0 else "hc_arcade_broken", Vector3(x, 0.5, z), 90.0)
	piece(parent, "hc_pier", Vector3(x, 0.5, z - 3.0))
	for dz in [3.0, -3.0]:
		kit.collider(parent, Vector3(1.5, 4.4, 1.5), Vector3(x, 2.7, z + dz))
	for dz in [2.6, 0.4, -1.8]:
		piece(parent, "hc_ivy_curtain", Vector3(x - side * 0.65, 9.0, z + dz), 90.0 * side, 1.0)

## Older monuments keep their shape but take the painted ivory stone and the gold.
static func repaint(root: Node) -> void:
	if root == null or root.has_meta("cut"):
		return
	if root == null or not on():
		return
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var sm := mi.mesh.surface_get_material(i)
			var id := String(sm.resource_name) if sm != null else ""
			if id.contains("joint") or id.contains("slate") or id.contains("shadow"):
				mi.set_surface_override_material(i, mat("hc_plain_dark"))
			elif id.contains("bronze"):
				mi.set_surface_override_material(i, mat("hc_gold"))
			elif id.contains("stone") or id.contains("bone") or id.contains("lime") or id.contains("ashlar"):
				mi.set_surface_override_material(i, mat("hc_plain"))

static func waystone(kit, holder: Node) -> void:
	piece(holder, "hc_plinth", Vector3.ZERO, 0.0, 0.42)
	piece(holder, "hc_grave", Vector3(0.0, 0.9, 0.0), 0.0, 1.25)
	kit.collider(holder, Vector3(1.7, 2.4, 1.5), Vector3(0.0, 1.2, 0.0))
	kit.box(holder, Vector3(0.24, 0.24, 0.05), Vector3(0.0, 2.55, -0.24), kit.m("glow_cold"), false, Vector3(0.0, 0.0, 45.0))

func _falling_leaves() -> void:
	var p := CPUParticles3D.new()
	p.amount = 90
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(28.0, 1.5, 28.0)
	p.direction = Vector3(0.6, -0.5, -0.3)
	p.spread = 25.0
	p.gravity = Vector3(0.05, -0.16, -0.03)
	p.initial_velocity_min = 0.4
	p.initial_velocity_max = 1.0
	p.angular_velocity_min = -140.0
	p.angular_velocity_max = 140.0
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.2
	var q := PrismMesh.new()
	q.size = Vector3(0.09, 0.13, 0.006)
	q.material = _metal("#d4502a", 0.9, 0.0)
	p.mesh = q
	p.position = Vector3(0.0, 8.0, -2.0)
	add_child(p)

## The Cathedral of the Seven on the south ridge (replaces citadel_far in the new look).
## The Sunken Archive's front: a gate of the Order in dressed stone, blind arcades, two knights.
static func archive_front(parent: Node, kit, p: Vector3) -> void:
	var wall := _stone({"base": Color("#c3b394"), "warm": Color("#d6bf93"), "cool": Color("#958c80"), "moss": 0.3, "plain": 1.0, "course": Vector3(1.3, 0.6, 0.4)})
	kit.box(parent, Vector3(30.0, 13.0, 3.0), p + Vector3(0.0, 5.5, 2.4), wall)
	kit.box(parent, Vector3(31.0, 0.7, 3.8), p + Vector3(0.0, 12.2, 2.2), mat("hc_plain"), false)
	piece(parent, "hc_ruin_arch", p + Vector3(0.0, -0.1, 0.35), 0.0, 1.0)
	for s in [-1.0, 1.0]:
		piece(parent, "hc_arcade", p + Vector3(s * 9.2 + 0.4, -0.1, 0.8), 0.0, 1.0)
		piece(parent, "hc_pier", p + Vector3(s * 12.4 + 0.3, -0.1, 0.6), 0.0, 1.0)
		knight(kit, parent, p + Vector3(s * 9.4, -0.1, -1.4), 0.0, 0.62)
		for i in range(3):
			piece(parent, "hc_ivy_curtain", p + Vector3(s * (6.0 + i * 3.4), 12.0 - i * 0.6, 0.55), 0.0, 1.5)

static func cathedral(parent: Node, ridge: float) -> void:
	piece(parent, "hc_cathedral", Vector3(0.0, ridge - 14.0, 172.0), 0.0, 1.12, true)
