extends RefCounted
## Textured PBR materials for the combat roster. The Blender builder names its materials en_*; the
## glTF carries flat colours only, so they are rebound here to scanned textures already in the
## project (bark / moss / stone from the Monarch set, the Megascans iron for worn plate when it is
## present locally) or to procedural normal detail (cloth weave, leather grain, hide, frost).
## Emissive en_glow_* materials keep their imported emission. One shared material per name.

const MT := "res://assets/characters/vareth/monarch_tex/"
const IRON := "res://assets/megascans/sanctuary/iron_gate_fence_Historic_Medieval_ChurchRuin_Gate_Metal_Fence_01_xjurfet_Mid_2K_"

# name: [albedo tint, albedo tex, normal tex ("noise:<kind>" for procedural), roughness, metallic, uv scale, normal strength, extra]
const DEFS := {
	"en_plate": [Color("#85888f"), "", IRON + "normal.jpg", 0.42, 0.85, 3.0, 0.8, ""],
	"en_plate_dark": [Color("#5b5f68"), "", IRON + "normal.jpg", 0.5, 0.8, 3.0, 0.8, ""],
	"en_mail": [Color("#66686d"), "", "noise:mail", 0.5, 0.75, 14.0, 1.0, ""],
	"en_bronze": [Color("#a07a42"), "", IRON + "normal.jpg", 0.36, 0.9, 2.0, 0.6, ""],
	"en_cloth_burgundy": [Color("#5a1e22"), "", "noise:weave", 0.95, 0.0, 10.0, 0.7, "cloth"],
	"en_cloth_scraped": [Color("#30141a"), "", "noise:grain", 1.0, 0.0, 6.0, 0.8, ""],
	"en_shield_paint": [Color("#6a282c"), "", IRON + "normal.jpg", 0.7, 0.25, 2.0, 0.7, ""],
	"en_leather": [Color("#56402e"), "", "noise:grain", 0.82, 0.0, 6.0, 0.6, ""],
	"en_cloth_frozen": [Color("#46525e"), "", "noise:weave", 0.88, 0.0, 9.0, 0.7, "cloth"],
	"en_frost": [Color("#d6eef8"), "", "noise:frost", 0.22, 0.0, 4.0, 1.0, "frost"],
	"en_frost_skin": [Color("#9aa6b2"), "", "noise:skin", 0.55, 0.0, 5.0, 0.5, ""],
	"en_wood_dark": [Color("#3a2a1c"), MT + "bark_albedo.png", MT + "bark_normal.png", 0.7, 0.0, 3.0, 0.6, ""],
	"en_string": [Color("#c8c0b0"), "", "", 0.6, 0.0, 1.0, 0.0, ""],
	"en_stone": [Color("#b0aa9c"), MT + "stone_albedo.png", MT + "stone_normal.png", 0.88, 0.0, 1.6, 1.0, ""],
	"en_stone_dark": [Color("#857f74"), MT + "stone_albedo_dark.png", MT + "stone_normal.png", 0.9, 0.0, 1.6, 1.0, ""],
	"en_wraith_skin": [Color("#c2c6ca"), "", "noise:skin", 0.6, 0.0, 4.0, 0.6, ""],
	"en_wraith_robe": [Color(0.82, 0.88, 0.94, 0.5), "", "noise:weave", 0.9, 0.0, 6.0, 0.5, "ghost"],
	"en_wraith_robe_dark": [Color(0.4, 0.45, 0.52, 0.72), "", "noise:weave", 0.95, 0.0, 6.0, 0.5, "ghost"],
	"en_bone": [Color("#d2c8b0"), "", "noise:skin", 0.55, 0.0, 3.0, 0.5, ""],
	"en_claw": [Color("#2e2620"), "", "", 0.4, 0.0, 1.0, 0.0, ""],
	"en_bark": [Color("#8a7458"), MT + "bark_albedo.png", MT + "bark_normal.png", 0.9, 0.0, 2.5, 1.2, ""],
	"en_bark_dark": [Color("#5e4c3a"), MT + "bark_albedo.png", MT + "bark_normal.png", 0.92, 0.0, 2.5, 1.2, ""],
	"en_moss": [Color("#7a9a58"), MT + "moss_albedo.png", MT + "moss_normal.png", 0.95, 0.0, 2.0, 0.9, ""],
	"en_hide": [Color("#5f4e3e"), "", "noise:hide", 0.82, 0.0, 4.0, 1.0, ""],
	"en_cloth_robe": [Color("#3c3e2a"), "", "noise:weave", 0.95, 0.0, 9.0, 0.7, "cloth"],
	"en_cloth_robe_light": [Color("#5c5a40"), "", "noise:weave", 0.95, 0.0, 9.0, 0.7, "cloth"],
	"en_mask_wood": [Color("#8a6a48"), MT + "bark_albedo.png", MT + "bark_normal.png", 0.6, 0.0, 1.5, 0.8, ""],
	# Combat overhaul (build_combat_overhaul.py)
	"en_ash_skin": [Color("#756e7c"), "", "noise:skin", 0.6, 0.0, 4.0, 0.6, ""],
	"en_cloth_ash": [Color("#a89f90"), "", "noise:weave", 0.95, 0.0, 9.0, 0.7, "cloth"],
	"en_cloth_night": [Color("#1e1a2a"), "", "noise:weave", 0.95, 0.0, 9.0, 0.7, "cloth"],
	"en_cloth_order": [Color("#26365e"), "", "noise:weave", 0.95, 0.0, 9.0, 0.7, "cloth"],
	"en_voidglass": [Color("#2c1e40"), "", "noise:frost", 0.12, 0.35, 3.0, 0.5, ""],
	"en_plate_pale": [Color("#b9b2a2"), "", IRON + "normal.jpg", 0.4, 0.55, 3.0, 0.5, ""],
	"en_plate_rust": [Color("#7c5c48"), "", IRON + "normal.jpg", 0.66, 0.6, 1.4, 1.2, ""],
	"en_gold": [Color("#c4953e"), "", IRON + "normal.jpg", 0.32, 0.8, 2.0, 0.5, ""],
	"en_brute_skin": [Color("#a5927f"), "", "noise:hide", 0.78, 0.0, 2.0, 1.0, ""],
	"en_rope": [Color("#8c7650"), "", "noise:mail", 0.95, 0.0, 5.0, 1.0, ""],
	"en_void": [Color("#040404"), "", "", 1.0, 0.0, 1.0, 0.0, ""],
}

static var _cache: Dictionary = {}
static var _noise: Dictionary = {}

static func _noise_normal(kind: String) -> Texture2D:
	if _noise.has(kind):
		return _noise[kind]
	var n := FastNoiseLite.new()
	var t := NoiseTexture2D.new()
	t.width = 256
	t.height = 256
	t.seamless = true
	t.as_normal_map = true
	match kind:
		"weave":
			n.noise_type = FastNoiseLite.TYPE_CELLULAR
			n.frequency = 0.09
			t.bump_strength = 3.0
		"mail":
			n.noise_type = FastNoiseLite.TYPE_CELLULAR
			n.frequency = 0.12
			n.cellular_return_type = FastNoiseLite.RETURN_DISTANCE
			t.bump_strength = 8.0
		"grain":
			n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
			n.frequency = 0.05
			n.fractal_octaves = 5
			t.bump_strength = 4.0
		"hide":
			n.noise_type = FastNoiseLite.TYPE_CELLULAR
			n.frequency = 0.035
			n.fractal_octaves = 3
			t.bump_strength = 10.0
		"frost":
			n.noise_type = FastNoiseLite.TYPE_CELLULAR
			n.frequency = 0.06
			t.bump_strength = 6.0
		_:
			n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
			n.frequency = 0.04
			n.fractal_octaves = 4
			t.bump_strength = 2.5
	t.noise = n
	_noise[kind] = t
	return t

## The material for an imported surface: the shared library material for an en_* name,
## otherwise null (keep the imported one: glows, anything unknown).
static func material_for(name: String) -> Material:
	var key := name.get_basename() if name.find(".") > 0 else name
	if not DEFS.has(key):
		return null
	if _cache.has(key):
		return _cache[key]
	var d: Array = DEFS[key]
	var m := StandardMaterial3D.new()
	m.resource_name = key
	m.albedo_color = d[0]
	var alb := String(d[1])
	if alb != "" and ResourceLoader.exists(alb):
		m.albedo_texture = load(alb)
	var nrm := String(d[2])
	if nrm.begins_with("noise:"):
		m.normal_enabled = true
		m.normal_texture = _noise_normal(nrm.substr(6))
		m.normal_scale = float(d[6])
	elif nrm != "" and ResourceLoader.exists(nrm):
		m.normal_enabled = true
		m.normal_texture = load(nrm)
		m.normal_scale = float(d[6])
	m.roughness = float(d[3])
	m.metallic = float(d[4])
	m.metallic_specular = 0.5
	var s := float(d[5])
	m.uv1_scale = Vector3(s, s, s)
	# A thin edge of sky on everything, so a dark foe still reads against dark trees.
	m.rim_enabled = true
	m.rim = 0.35
	m.rim_tint = 0.4
	m.metallic *= 0.75
	match String(d[7]):
		"cloth":
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.rim_enabled = true
			m.rim = 0.25
			m.rim_tint = 0.6
		"ghost":
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
			m.rim_enabled = true
			m.rim = 0.8
			m.rim_tint = 0.2
			m.emission_enabled = true
			m.emission = Color(0.55, 0.65, 0.75)
			m.emission_energy_multiplier = 0.35
		"frost":
			m.rim_enabled = true
			m.rim = 0.6
			m.emission_enabled = true
			m.emission = Color(0.6, 0.8, 0.95)
			m.emission_energy_multiplier = 0.25
	_cache[key] = m
	return m

## Rebinds every en_* surface under `root`.
static func apply(root: Node) -> void:
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m3 := mi as MeshInstance3D
		if m3.mesh == null:
			continue
		for si in range(m3.mesh.get_surface_count()):
			var src := m3.mesh.surface_get_material(si)
			if src == null:
				continue
			var lib := material_for(String(src.resource_name))
			if lib != null:
				m3.set_surface_override_material(si, lib)
