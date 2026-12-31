extends RefCounted
## The Last Sanctuary's cut stone (tools/blender/build_sanctuary_city.py): each piece stands exactly where
## an older one stood, so colliders and puzzles never move. `--old-sanctuary` shows the earlier pieces.
const DIR := "res://assets/environment/sanctuary/stone/"
const SWAP := {
	"hc_pier": "sn_pier", "hc_terrace": "sn_terrace", "hc_ruin_arch": "sn_ruin_arch", "hc_arcade": "sn_arcade", "hc_arcade_broken": "sn_arcade_broken",
	"hc_aqueduct": "sn_aqueduct", "hc_aqueduct_broken": "sn_aqueduct_broken", "hc_colonnade": "sn_colonnade",
	"arch": "sn_arch", "portal": "sn_portal", "arch_span": "sn_span", "arch_span_broken": "sn_span_broken",
	"pillar_a": "sn_pillar_a", "pillar_b": "sn_pillar_a", "pillar_c": "sn_pillar_c",
	"sr_curtain": "sn_curtain", "sr_curtain_broken": "sn_curtain_broken", "sr_road_gate": "sn_road_gate",
	"sr_tower_5x8b": "sn_tower_5x8b", "sr_tower_5x8c": "sn_tower_5x8c", "sr_tower_5x10f": "sn_tower_5x10f",
	"rl_watchtower": "sn_watchtower", "rl_crown_gate": "sn_crown_gate",
	"sr_tower_4x14c": "sn_tower_4x14c", "sr_tower_6x12b": "sn_tower_6x12b",
}
static var _on := -1
static var _mats := {}
static var _scenes := {}

static func on() -> bool:
	if _on < 0:
		_on = 1 if ResourceLoader.exists(DIR + "sn_portal.glb") and not OS.get_cmdline_user_args().has("--old-sanctuary") and not OS.get_cmdline_user_args().has("--no-region-kit") else 0
	return _on == 1

static func has(kind: String) -> bool:
	return on() and SWAP.has(kind)

static func _paint(base: String, warm: String, cool: String, edge: String, deep: String, moss: float, grain: float, more := {}) -> ShaderMaterial:
	return load("res://scripts/world/aetherion/aetherion_art.gd")._paint(base, warm, cool, edge, deep, moss, grain, more)

static func mat(id: String) -> Material:
	if _mats.has(id):
		return _mats[id]
	var Court = load("res://scripts/world/sanctuary/courtyard_art.gd")
	var m: Material
	match id:
		"ae_lime": m = _paint("#a4977e", "#bba67c", "#7d7c7a", "#e2d5b6", "#2b2622", 0.34, 0.75, {"course": Vector3(1.1, 0.52, 0.5), "bed_mix": 0.36, "grain_mix": 0.34, "snow_z": -58.0})
		"wall": m = _paint("#a4977e", "#bba67c", "#7d7c7a", "#e2d5b6", "#2b2622", 0.2, 0.75, {"course": Vector3(1.1, 0.52, 0.55), "bed_mix": 0.36, "grain_mix": 0.34, "snow_z": -58.0, "plain": 1.0})
		"wall_dark": m = _paint("#7f7565", "#8f7f62", "#5f6062", "#c2b596", "#231f1c", 0.2, 0.75, {"course": Vector3(1.1, 0.52, 0.55), "bed_mix": 0.36, "grain_mix": 0.34, "snow_z": -58.0, "plain": 1.0})
		"ae_lapis": m = _paint("#565a5e", "#65625a", "#454b52", "#8e9290", "#181a1d", 0.3, 0.7, {"bed_mix": 0.2, "snow_z": -58.0})
		"ae_wood": m = _paint("#614831", "#775a3a", "#463b31", "#a98659", "#1e150e", 0.05, 0.8, {"bed_mix": 0.0, "lichen": 0.1})
		"ae_paper": m = _paint("#c3b48f", "#d2c196", "#978c78", "#e8dcb8", "#5a4a34", -0.6, 0.3, {"bed_mix": 0.0, "lichen": 0.0})
		"ae_gold": m = Court._metal("#a17a3c", 0.48, 0.75)
		"ae_steel": m = Court._metal("#8d9196", 0.42, 0.75)
		"ae_glass": m = load("res://scripts/world/aetherion/aetherion_art.gd")._glow("#ffb050", 2.2, 0.5)
		"ae_dark": m = Court._metal("#0d0c0b", 0.95, 0.0)
		"ae_leaf": m = Court.mat("hc_ivy")
		_: m = Court.mat("hc_ivory")
	_mats[id] = load("res://scripts/world/sanctuary/courtyard_art.gd").skinned(id, m)
	return m

## Plain blocks of the region kit take the same coursed stone, so nothing stands beside the new work in flat brick.
static func dress_kit(k) -> void:
	if on():
		k.mats["granite"] = mat("wall")
		k.mats["granite_pale"] = mat("wall")
		k.mats["granite_dark"] = mat("wall_dark")

static func piece(parent: Node, kind: String, pos: Vector3, yaw := 0.0, s := 1.0, vis := 0.0) -> Node3D:
	if not _scenes.has(kind):
		_scenes[kind] = load(DIR + kind + ".glb") if ResourceLoader.exists(DIR + kind + ".glb") else null
	if _scenes[kind] == null:
		push_warning("Sanctuary stone missing: " + kind)
		return null
	var inst := (_scenes[kind] as PackedScene).instantiate() as Node3D
	for n in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var sm := mi.mesh.surface_get_material(i)
			if sm != null:
				mi.set_surface_override_material(i, mat(sm.resource_name))
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		if vis > 0.0:
			mi.visibility_range_end = vis
			mi.visibility_range_end_margin = vis * 0.1
	inst.position = pos
	inst.rotation_degrees.y = yaw
	inst.scale = Vector3.ONE * s
	inst.set_meta("cut", true)
	parent.add_child(inst)
	return inst
