extends Node
## Lists the meshes whose world AABB contains each probe point (finds stray geometry).
##   Godot --path . res://tools/sanctuary/point_probe.tscn -- x,y,z [x,y,z ...]
const GAME_SCENE := "res://scenes/visual_prototype/hollow_crown_pixel_ascii.tscn"

func _ready() -> void:
	GameState.use_save_slot("capture")
	GameState.reset_progress()
	var game := (load(GAME_SCENE) as PackedScene).instantiate()
	add_child(game)
	for i in range(8):
		await get_tree().process_frame
	if OS.get_cmdline_user_args().has("--vareth"):
		GameState.set_flag("door.vareth_far.open")
		game._place_player(Vector3(-226.0, game.hf.height_at(-226.0, -20.0) + 1.0, -20.0), 0.0)
		for i in range(30):
			await get_tree().physics_frame
	for arg in OS.get_cmdline_user_args():
		var c := arg.split(",")
		if c.size() != 3:
			continue
		var p := Vector3(float(c[0]), float(c[1]), float(c[2]))
		for n in game.find_children("*", "GeometryInstance3D", true, false):
			var gi := n as GeometryInstance3D
			if not gi.is_visible_in_tree():
				continue
			var box := gi.global_transform * gi.get_aabb()
			if gi is MultiMeshInstance3D and (gi as MultiMeshInstance3D).multimesh != null:      # name the instance nearest the point
				var mmi := (gi as MultiMeshInstance3D).multimesh
				for k in range(mmi.instance_count):
					var t := gi.global_transform * mmi.get_instance_transform(k)
					var b2 := t * mmi.mesh.get_aabb()
					if b2.has_point(p) and b2.size.length() > 2.0:
						print("PROBE ", p, " MM ", gi.get_path().get_concatenated_names().right(70), " #", k, " at ", t.origin.snapped(Vector3.ONE * 0.1), " size=", b2.size.snapped(Vector3.ONE * 0.1))
				continue
			if box.grow(0.05).has_point(p) and box.size.length() < 60.0:
				var mat := ""
				if gi is MeshInstance3D and (gi as MeshInstance3D).mesh != null:
					var mm := (gi as MeshInstance3D).get_active_material(0)
					mat = mm.resource_name if mm != null else ""
				print("PROBE ", p, " ", gi.get_path(), " ", gi.get_class(), " mat=", mat, " size=", box.size)
	print("PROBE_DONE")
	get_tree().quit()
