extends SceneTree
## Headless: terrain heights around the Root-Cut Gorge and the Vareth Waygate (x -140..-100).
const HeightField := preload("res://scripts/world/sanctuary/height_field.gd")
func _init() -> void:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	doc.append_from_buffer(FileAccess.get_file_as_bytes("res://assets/environments/last_sanctuary/sanctuary_terrain.glb"), "", state)
	var root := doc.generate_scene(state)
	var hf := HeightField.new()
	hf.build_from_scene(root)
	var line := "  z\\x "
	for x in range(-144, -97, 3):
		line += "%6d" % x
	print(line)
	for z in range(-26, 1, 2):
		line = "%5d " % z
		for x in range(-144, -97, 3):
			line += "%6.1f" % hf.height_at(float(x), float(z))
		print(line)
	quit()
