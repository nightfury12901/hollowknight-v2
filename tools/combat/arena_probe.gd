extends Node
## Finds open, flat ground for a boss arena: prints the clearest circles near Kael's route.
##   godot --headless --path . res://tools/combat/arena_probe.tscn -- --x0=-110 --x1=110 --z0=-130 --z1=110 [--r=11] [--at=x,y,z ...]
var look: Array = []
var game

func _process(_d: float) -> void:
	if not look.is_empty() and game != null:
		game.camera.global_position = look[0]
		game.camera.look_at(look[1])

func _ready() -> void:
	process_priority = 100
	var a := {"x0": -110.0, "x1": 110.0, "z0": -130.0, "z1": 110.0, "r": 11.0}
	var spots: Array = []
	for s in OS.get_cmdline_user_args():
		for k in a:
			if s.begins_with("--" + k + "="):
				a[k] = float(s.get_slice("=", 1))
		if s.begins_with("--at="):
			var v := s.substr(5).split(",")
			spots.append(Vector3(float(v[0]), float(v[1]), float(v[2])))
	GameState.use_save_slot("probe")
	GameState.reset_progress()
	game = load("res://scenes/visual_prototype/hollow_crown_pixel_ascii.tscn").instantiate()
	add_child(game)
	for i in 60:
		await get_tree().physics_frame
	var sp: PhysicsDirectSpaceState3D = game._get_direct_space_state()
	for s in OS.get_cmdline_user_args():
		if s.begins_with("--shots="):
			for i in range(spots.size()):
				var c: Vector3 = spots[i]
				game._place_player(c + Vector3(0, 1.0, 0), 0.0)
				for k in 40:
					await get_tree().physics_frame
				for v in [[Vector3(0, 30, 24), "top"], [Vector3(15, 6, 15), "a"], [Vector3(-15, 6, -15), "b"]]:
					look = [c + v[0], c + Vector3.UP]
					game.camera.set_physics_process(false)
					for k in 4:
						await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_png("%s_%d_%s.png" % [s.substr(8), i, v[1]])
	var out: Array = []
	if spots.is_empty():
		var x: float = a["x0"]
		while x <= a["x1"]:
			var z: float = a["z0"]
			while z <= a["z1"]:
				out.append(_score(game, sp, Vector3(x, game.hf.height_at(x, z), z), a["r"]))
				z += 4.0
			x += 4.0
	else:
		for p in spots:
			out.append(_score(game, sp, p, a["r"]))
	out.sort_custom(func(p, q): return p[0] < q[0])
	for i in mini(24, out.size()):
		print("ARENA ", out[i])
	GameState.use_save_slot("main")
	get_tree().quit()

func _score(game, sp, c: Vector3, r: float) -> Array:
	var lo := 1e9
	var hi := -1e9
	var blocked := 0
	var n := 0
	var sh := SphereShape3D.new()
	sh.radius = 0.7
	for i in range(8):
		for k in range(1, 5):
			var q := c + Vector3(cos(TAU * i / 8.0), 0, sin(TAU * i / 8.0)) * r * k / 4.0
			var ray := PhysicsRayQueryParameters3D.create(q + Vector3.UP * 5.0, q + Vector3.DOWN * 5.0, 1 | 2, [game.player.get_rid()])
			var hit: Dictionary = sp.intersect_ray(ray)
			n += 1
			if hit.is_empty():
				blocked += 1
				continue
			var y: float = hit["position"].y
			lo = minf(lo, y)
			hi = maxf(hi, y)
			var pq := PhysicsShapeQueryParameters3D.new()
			pq.shape = sh
			pq.transform.origin = Vector3(q.x, c.y + 1.6, q.z)
			pq.collision_mask = 1 | 2
			pq.exclude = [game.player.get_rid()]
			if not sp.intersect_shape(pq, 1).is_empty():
				blocked += 1
	return [snappedf(blocked * 1.0 + (hi - lo) * 1.5, 0.01), "blocked %d/%d" % [blocked, n], "rise %.2f" % (hi - lo), c.snapped(Vector3.ONE * 0.1)]
