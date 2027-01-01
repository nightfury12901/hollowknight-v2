extends Node
## Every body the game can ask for and the file it gets, with its size in corners and pictures. Run from the project and from the pack: the two lists must be the same.
func _ready() -> void:
	var cm := preload("res://scripts/world/sanctuary/character_model.gd")
	var look := preload("res://scripts/character/cast_look.gd")
	var ask := {}
	for k in cm.PATHS: ask[k] = cm.path_of(k)
	for k in cm.PEOPLE: ask[k] = cm.path_of(k)
	for k in ["aera", "osric", "sunna", "ravenyth", "maris", "sorn", "ilyra", "hollow_king", "hollow_king_robed", "memory_warden", "first_kael", "hollow_man", "the_even", "moth_body", "moth_wing", "deer", "shade", "sefa", "sentinel", "monarch_v3"]: ask["look " + k] = cm.path_of(k)
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/combat/models.json"))
	for k in d:
		ask["foe " + k] = preload("res://scripts/combat/model_swap.gd").path_for(k, "built-in")
		for o in d[k].get("others", []): ask["foe %s or %s" % [k, String(o).get_file()]] = o if ResourceLoader.exists(o) else "MISSING"
	for k in ["ilyra", "oathbroken", "hollow_king", "hollow_king_robed", "memory_warden"]: ask["boss " + k] = look.fourth("res://assets/characters/cast/%s.glb" % k)
	var ks := ask.keys()
	ks.sort()
	for k in ks:
		var v := 0
		var pics := 0
		if ResourceLoader.exists(ask[k]):
			var n: Node = (load(ask[k]) as PackedScene).instantiate()
			for m in n.find_children("*", "MeshInstance3D", true, false):
				for i in m.mesh.get_surface_count():
					v += (m.mesh as ArrayMesh).surface_get_array_len(i)
					var mat = m.mesh.surface_get_material(i)
					if mat is BaseMaterial3D and mat.albedo_texture != null and mat.albedo_texture.get_width() > 0: pics += 1
			n.free()
		print("WHO %-34s %-70s %d %d" % [k, ask[k], v, pics])
	get_tree().quit()
