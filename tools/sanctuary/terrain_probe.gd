extends SceneTree
## Headless: lists the terrain GLB nodes and prints a coarse height table (Godot coords, north = -Z).
##   Godot --headless --path . -s res://tools/sanctuary/terrain_probe.gd

const HeightField := preload("res://scripts/world/sanctuary/height_field.gd")

func _init() -> void:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var err := doc.append_from_buffer(FileAccess.get_file_as_bytes("res://assets/environments/last_sanctuary/sanctuary_terrain.glb"), "", state)
	var root := doc.generate_scene(state)
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var aabb := mi.global_transform * mi.mesh.get_aabb() if mi.is_inside_tree() else mi.transform * mi.mesh.get_aabb()
		print("MESH ", mi.name, " parent=", mi.get_parent().name, " aabb=", aabb)
	for n in root.find_children("*", "Node3D", true, false):
		if n.name.begins_with("MARKER") or n.name.begins_with("ZONE"):
			print("MARK ", n.name, " ", (n as Node3D).position)
	var hf := HeightField.new()
	hf.build_from_scene(root)
	print("HF ok=", hf.ready, " min=", hf.min_h, " max=", hf.max_h)
	var line := "      "
	for x in range(-120, 121, 15):
		line += "%6d" % x
	print(line)
	for z in range(-125, 126, 10):
		line = "%5d " % z
		for x in range(-120, 121, 15):
			line += "%6.1f" % hf.height_at(float(x), float(z))
		print(line)
	for p in [Vector2(0, -122), Vector2(-14, -72), Vector2(0, -60), Vector2(-40, 10), Vector2(-88, -6), Vector2(-116, -11), Vector2(44, -22), Vector2(50, -6), Vector2(75, -12), Vector2(64, -10), Vector2(86, -12), Vector2(0, 94), Vector2(64, 72), Vector2(90, 100), Vector2(0, 120)]:
		print("H ", p, " = ", hf.height_at(p.x, p.y))
	root.free()
	quit()
