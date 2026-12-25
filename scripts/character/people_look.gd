extends RefCounted
## Materials for the sculpted people. The builder names each surface <kind>_<key>; the colour comes from
## the glTF, the kind decides weave, grain, sheen and how light passes through.

const KIND := {   # rough, metal, weave scale, weave depth, backlight, wear
	"skin": [0.58, 0.0, 0.0, 0.0, 0.16, 0.0], "hair": [0.5, 0.0, 420.0, 0.35, 0.04, 0.15], "cloth": [0.93, 0.0, 520.0, 0.5, 0.08, 0.3],
	"leather": [0.7, 0.0, 90.0, 0.35, 0.0, 0.5], "metal": [0.36, 0.85, 40.0, 0.12, 0.0, 0.6], "eye": [0.12, 0.0, 0.0, 0.0, 0.0, 0.0], "glow": [0.3, 0.0, 0.0, 0.0, 0.0, 0.0]}
static var cache := {}

static func apply(model: Node3D) -> void:
	for n in model.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		mi.visibility_range_end = 95.0
		mi.visibility_range_end_margin = 5.0
		for i in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(i) as StandardMaterial3D
			if src == null:
				continue
			var kind := src.resource_name.get_slice("_", 0)
			if not KIND.has(kind):
				continue
			var key := kind + src.albedo_color.to_html()
			if not cache.has(key):
				var k: Array = KIND[kind]
				var m := ShaderMaterial.new()
				m.shader = preload("res://assets/shaders/person.gdshader")
				m.set_shader_parameter("col", src.albedo_color)
				for q in [["rough", 0], ["metal", 1], ["weave", 2], ["depth", 3], ["through", 4], ["wear", 5]]:
					m.set_shader_parameter(q[0], k[q[1]])
				m.set_shader_parameter("glow", 2.2 if kind == "glow" else 0.0)
				cache[key] = m
			mi.set_surface_override_material(i, cache[key])
