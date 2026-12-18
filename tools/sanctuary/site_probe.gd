extends SceneTree
## Headless: prints terrain cross-sections at the planned build sites.
const HeightField := preload("res://scripts/world/sanctuary/height_field.gd")

func _row(hf, label: String, xs: Array, z: float) -> void:
	var s := "%s z=%5.0f |" % [label, z]
	for x in xs:
		s += " %4.0f:%5.1f" % [x, hf.height_at(float(x), z)]
	print(s)

func _col(hf, label: String, x: float, zs: Array) -> void:
	var s := "%s x=%5.0f |" % [label, x]
	for z in zs:
		s += " %4.0f:%5.1f" % [z, hf.height_at(x, float(z))]
	print(s)

func _init() -> void:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	doc.append_from_buffer(FileAccess.get_file_as_bytes("res://assets/environments/last_sanctuary/sanctuary_terrain.glb"), "", state)
	var root := doc.generate_scene(state)
	var hf := HeightField.new()
	hf.build_from_scene(root)
	for z in [-128, -124, -120, -116, -112, -108, -104, -100, -96]:
		_row(hf, "APPROACH", [-20, -15, -10, -6, -3, 0, 3, 6, 10, 15, 20], z)
	for z in [-70, -66, -62, -58, -54]:
		_row(hf, "TOWER", [-24, -20, -16, -12, -8, -4, 0, 4, 8], z)
	for x in [-98, -102, -106, -112, -118, -122, -126, -129]:
		_col(hf, "GORGE", x, [-35, -30, -25, -20, -16, -12, -8, -4, 0, 4, 8, 12])
	for z in [-50, -45, -40, -35, -30, -25]:
		_row(hf, "WOODS", [-110, -105, -100, -96, -92, -88, -84, -80], z)
	for z in [10, 16, 20, 26, 32, 38, 44]:
		_row(hf, "BASTION", [-64, -60, -56, -52, -48, -44, -40, -36, -32], z)
	for z in [-42, -38, -34, -30, -26, -22, -18]:
		_row(hf, "HOSPICE", [32, 36, 40, 44, 48, 52, 56, 60], z)
	for z in [-24, -18, -14, -12, -10, -6, 0]:
		_row(hf, "AQUED", [54, 58, 62, 66, 70, 74, 78, 82, 86, 90, 94, 98, 102, 106], z)
	for x in [-6, 0, 6]:
		_col(hf, "ARCHDOOR", x, [80, 86, 90, 94, 96, 98, 100, 102, 104, 108, 112, 120, 128])
	for z in [84, 88, 92, 96, 100]:
		_row(hf, "ASHEN", [54, 58, 62, 66, 70, 74, 78], z)
	_row(hf, "MONUMENT", [-8, -4, 0, 4, 8], 14)
	_row(hf, "RING40", [-40, -36, -30, 0, 30, 36, 40], 0)
	_col(hf, "RING40", 0, [-40, -36, 30, 36, 40])
	for z in [20, 30, 40, 50, 60, 70, 80]:
		_row(hf, "ABOVEARCH", [-50, -40, -30, -20, -10, 0, 10, 20, 30], z)
	root.free()
	quit()
