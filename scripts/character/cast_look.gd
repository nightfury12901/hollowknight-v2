extends RefCounted
## How the textured cast takes the game's light. Cloth and leather were painted under a studio lamp, so in the shade of
## a street they fell to black: they are lifted a little here and given a soft edge that parts them from the background.
## Hair loses its grey sheen. Each shared material is set once.
static var _done := {}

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
				m.metallic_specular = 0.3
				m.roughness = maxf(m.roughness, 0.62)
				m.albedo_color = Color(m.albedo_color.r * 1.4, m.albedo_color.g * 1.4, m.albedo_color.b * 1.4, m.albedo_color.a)
				continue
			var c := m.albedo_color
			var k := 1.0 if n.contains("skin") or n.contains("head") else 1.3
			m.albedo_color = Color(c.r * k, c.g * k, c.b * k, c.a)
			m.rim_enabled = true
			m.rim = 0.2
			m.rim_tint = 0.7
