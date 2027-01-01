extends RefCounted
## How much of an actor there is (1 = all): the same going-in-specks that kael_model.gd thin() does for the player's own body.
static func thin_any(who: Node3D, k: float) -> void:
	for x in who.find_children("*", "MeshInstance3D", true, false):
		var mi := x as MeshInstance3D
		if mi.mesh == null: continue
		for s in mi.mesh.get_surface_count():
			var m: Material = mi.get_surface_override_material(s)
			if m == null or not m.has_meta("thin"):
				m = mi.material_override if mi.material_override != null else m if m != null else mi.mesh.surface_get_material(s)
				if m == null: continue
				m = m.duplicate()
				m.set_meta("thin", true)
				mi.material_override = null
				mi.set_surface_override_material(s, m)
			if m is BaseMaterial3D:
				m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_DISABLED if k >= 0.99 else BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
				m.distance_fade_min_distance = -100.0 * k
				m.distance_fade_max_distance = 100.0 * (1.0 - k)
			elif m is ShaderMaterial:
				m.set_shader_parameter("whole", k)
