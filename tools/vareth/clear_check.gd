extends Node
## Vareth's roads, trails and everything Kael can use must stay clear of the stone city (city.gd).
var game: Node
func _ready() -> void:
	GameState.use_save_slot("capture")
	GameState.reset_progress()
	game = (load("res://scenes/visual_prototype/hollow_crown_pixel_ascii.tscn") as PackedScene).instantiate()
	add_child(game)
	for i in 30:
		await get_tree().physics_frame
	var city: Node3D = null
	for n in get_tree().root.find_children("City", "Node3D", true, false):
		if String((n.get_script() as Script).resource_path).ends_with("vareth/locations/city.gd"):
			city = n
	if city == null:
		print("CLEAR_CHECK no city"); get_tree().quit(1); return
	var T = city.v.terrain
	var space := city.get_world_3d().direct_space_state
	var lines: Array = T.ROADS.duplicate()
	lines.append(load("res://scripts/world/vareth/locations/hero.gd").WAY)
	lines.append([Vector2(-212, -5), Vector2(-223, 20), Vector2(-223.5, 38)])
	var sh := SphereShape3D.new()
	sh.radius = 0.6
	var count := [0, 0]
	var test := func(p: Vector3, what: String) -> void:
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = sh
		q.collision_mask = 0xffffffff
		q.transform.origin = p
		count[0] += 1
		for h in space.intersect_shape(q, 16):
			if city.is_ancestor_of(h.collider):
				count[1] += 1
				print("CLEAR BAD ", what, " ", p)
				return
	for l in lines:
		for i in range(l.size() - 1):
			var m := ceili((l[i] as Vector2).distance_to(l[i + 1]))
			for j in range(m):
				var p: Vector2 = (l[i] as Vector2).lerp(l[i + 1], float(j) / m)
				test.call(Vector3(p.x, T.height_at(p.x, p.y) + 1.2, p.y), "road")
	for n in get_tree().get_nodes_in_group("interactables"):
		if n is Node3D and (n as Node3D).global_position.x < -131.0:
			test.call((n as Node3D).global_position + Vector3(0, 1.0, 0), String(n.name))
	print("CLEAR_CHECK points=", count[0], " bad=", count[1])
	get_tree().quit()
