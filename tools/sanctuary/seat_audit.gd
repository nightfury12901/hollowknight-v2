extends Node
## Measures how every sculpted landmark (region_landmarks/rl_*) sits on the ground: how much of it
## is under the terrain and whether any corner hangs in the air.
##   Godot --headless --path . res://tools/sanctuary/seat_audit.tscn -- [--grid=x0,x1,z0,z1]
const GAME_SCENE := "res://scenes/visual_prototype/hollow_crown_pixel_ascii.tscn"
const HUNG := ["rl_hanging", "rl_crown", "rl_wheel", "rl_updeck", "rl_aqgate", "rl_sluice_up", "rl_sunburst", "rl_goldtree", "rl_wound"]

func _ready() -> void:
	GameState.use_save_slot("capture")
	GameState.reset_progress()
	var game := (load(GAME_SCENE) as PackedScene).instantiate()
	add_child(game)
	for i in range(10):
		await get_tree().process_frame
	var hf = game.hf
	if OS.get_cmdline_user_args().has("--vareth"):   # the region is hidden until Kael stands in it
		GameState.set_flag("door.vareth_far.open")
		game._place_player(Vector3(-226.0, hf.height_at(-226.0, -20.0) + 1.0, -20.0), 0.0)
		for i in range(30):
			await get_tree().physics_frame
	var bad := 0
	var n_all := 0
	for n in game.find_children("*", "Node3D", true, false):
		var f := String(n.scene_file_path).get_file().get_basename()
		if not String(n.scene_file_path).contains("region_landmarks") or f in HUNG or not (n as Node3D).is_visible_in_tree():
			continue
		var tot := 0
		var under := 0
		var deep := 0.0
		var o: Vector3 = (n as Node3D).global_position
		var gap := [INF, INF, INF, INF]
		var box := AABB(o, Vector3.ZERO)
		for m in n.find_children("*", "MeshInstance3D", true, false):
			var mi := m as MeshInstance3D
			box = box.merge(mi.global_transform * mi.get_aabb())
		var mid := box.get_center()
		for m in n.find_children("*", "MeshInstance3D", true, false):
			var mi := m as MeshInstance3D
			var vs: PackedVector3Array = mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			for i in range(0, vs.size(), 7):
				var p: Vector3 = mi.global_transform * vs[i]
				var h: float = hf.height_at(p.x, p.z)
				tot += 1
				if p.y < h - 0.25:
					under += 1
					deep = maxf(deep, h - p.y)
				var q := (1 if p.x > mid.x else 0) + (2 if p.z > mid.z else 0)
				gap[q] = minf(gap[q], p.y - h)
		if tot == 0:
			continue
		var frac := float(under) / tot
		if frac > 0.97 and box.end.y < float(hf.height_at(mid.x, mid.z)) - 0.5:
			continue   # a room under the ground
		n_all += 1
		var fly: float = gap.max()
		var note := ""
		if frac > (0.45 if f in ["rl_rootweb", "rl_canker", "rl_crag", "rl_hollow_log"] or f.begins_with("rl_crag") else 0.2):
			note += " BURIED"
		if fly > 0.3 and not f.begins_with("rl_crag"):
			note += " FLOATS"
		if note != "":
			bad += 1
			print("SEAT", note, " ", f, " at ", o.snapped(Vector3.ONE * 0.1), " under=", snappedf(frac, 0.01), " deep=", snappedf(deep, 0.1), " gap=", snappedf(fly, 0.1), " in ", n.get_parent().name)
	print("SEAT SUMMARY checked=", n_all, " flagged=", bad)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--grid="):
			var g := a.trim_prefix("--grid=").split_floats(",")
			var z := g[2]
			while z <= g[3]:
				var row := ""
				var x := g[0]
				while x <= g[1]:
					row += "%6.1f" % hf.height_at(x, z)
					x += 1.0
				print("GRID z=", z, " ", row)
				z += 1.0
			for n in game.find_children("*", "Node3D", true, false):
				var p: Vector3 = (n as Node3D).global_position
				if String(n.scene_file_path) != "" and p.x > g[0] and p.x < g[1] and p.z > g[2] and p.z < g[3]:
					print("NEAR ", String(n.scene_file_path).get_file(), " ", p.snapped(Vector3.ONE * 0.1), " ", n.get_parent().name)
	get_tree().quit()
