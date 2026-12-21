extends SceneTree
## Builds a StandardMaterial3D (.tres) for every Megascans surface folder under
## res://assets/megascans/surfaces/<id>/ holding <id>_BaseColor/_Normal/_Roughness/_AO.jpg.
## Triplanar world mapping is on so the same material tiles on any kit mesh without UV work.
## Usage: godot --headless --path . --script res://tools/megascans/make_surface_materials.gd
func _initialize() -> void:
	var root := "res://assets/megascans/surfaces"
	var d := DirAccess.open(root)
	for id in d.get_directories():
		var base := root.path_join(id).path_join(id)
		var m := StandardMaterial3D.new()
		m.albedo_texture = load(base + "_BaseColor.jpg")
		m.normal_enabled = true
		m.normal_texture = load(base + "_Normal.jpg")
		m.roughness_texture = load(base + "_Roughness.jpg")
		m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		m.ao_enabled = true
		m.ao_texture = load(base + "_AO.jpg")
		m.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3(0.5, 0.5, 0.5)   # 1x1 m scan -> repeats every 2 m
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		var out := root.path_join(id) + ".tres"
		print("SURFACE_MAT ", out, " ", ResourceSaver.save(m, out))
	quit()
