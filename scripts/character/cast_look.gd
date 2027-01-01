extends RefCounted
## How the textured cast takes the game's light. Cloth and leather were painted under a studio lamp, so in the shade of
## a street they fell to black: they are lifted a little here and given a soft edge that parts them from the background.
## Hair loses its grey sheen. Each shared material is set once.
static var _done := {}
## Dark hides that vanished in the shade of the woods where they live.
const DARK := {"ilyra_v4": 0.92, "oathbroken_v4": 0.95, "gate_breaker_v2": 1.6, "briar_stag_v2": 2.0, "rootbound_stalker_v2": 1.8, "blightmaw_v2": 1.7, "shade_v2": 1.6, "monarch_growth": 1.3, "ravenyth": 0.80, "maris_v4": 0.86}

## A model rebuilt in the creature overhaul sits beside the one before it as <name>_v2.glb.
## `--cast1` goes back to the first set.
static func newest(path: String) -> String:
	var args := OS.get_cmdline_user_args()
	if path.contains("/cast/") and path.ends_with(".glb") and not path.ends_with("_v2.glb") and not path.ends_with("_v3.glb") and not path.ends_with("_v4.glb") and not "--cast1" in args:
		# Third set: downloaded bodies fitted to our own skeletons and moves (tools/blender/refit). `--cast2` goes back one.
		# Fourth set: the user's sculptures for Ilyra and the Oath-Broken. `--cast3` goes back one.
		var p := path.trim_suffix(".glb") + "_v4.glb"
		if not "--cast2" in args and not "--cast3" in args and ResourceLoader.exists(p):
			return p
		p = path.trim_suffix(".glb") + "_v3.glb"
		if not "--cast2" in args and ResourceLoader.exists(p):
			return p
		p = path.trim_suffix(".glb") + "_v2.glb"
		if ResourceLoader.exists(p):
			return p
	return path

## For a boss that names its own file: the fourth set if there is one, otherwise the very file it named.
static func fourth(path: String) -> String:
	var p := newest(path)
	return p if p.ends_with("_v4.glb") else path

## Whether there is any body at all under this name. A packed game holds only the newest of each.
static func here(path: String) -> bool:
	return ResourceLoader.exists(path) or ResourceLoader.exists(newest(path))

static func apply(model: Node3D) -> void:
	for x in model.find_children("*", "MeshInstance3D", true, false):
		var mi := x as MeshInstance3D
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i) as StandardMaterial3D
			if m == null:
				continue
			var n := m.resource_name
			var fine := n.contains("hair") or n.contains("brow") or n.contains("lash") or n.contains("beard") or n.contains("strands")
			if fine:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if mi.mesh.get_surface_count() == 1 else mi.cast_shadow
			if _done.has(m):
				continue
			_done[m] = true
			if n.contains("eye") and not fine:
				continue
			if fine:
				if n.begins_with("aera_v2") or n.begins_with("aera_armed_v2"):      # silver is not white; and her lashes are hairs, not ink
					m.metallic_specular = 0.35
					m.roughness = 0.5
					m.albedo_color = Color(0.80, 0.81, 0.84)
					if n.contains("brow") or n.contains("lash"):
						m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
						m.albedo_color = Color(1.5, 1.3, 1.2, 0.75) if n.contains("lash") else Color(1.1, 1.05, 1.0, 0.85)
						m.metallic_specular = 0.1
					continue
				m.metallic_specular = 0.3
				m.roughness = maxf(m.roughness, 0.62)
				m.albedo_color = Color(m.albedo_color.r * 1.4, m.albedo_color.g * 1.4, m.albedo_color.b * 1.4, m.albedo_color.a)
				continue
			var c := m.albedo_color
			var k := 1.0 if n.contains("skin") or n.contains("head") else 1.3
			for d in DARK:
				if n.begins_with(d):
					k = DARK[d]
			m.albedo_color = Color(c.r * k, c.g * k, c.b * k, c.a)
			m.rim_enabled = true
			m.rim = 0.2
			m.rim_tint = 0.7
