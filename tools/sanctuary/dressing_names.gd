extends SceneTree
## Lists dressing mesh name prefixes with counts and typical size.
func _init() -> void:
	var root := (load("res://assets/environments/last_sanctuary/sanctuary_environment.glb") as PackedScene).instantiate()
	var stats := {}
	var stack: Array = [root]
	while stack.size():
		var n: Node = stack.pop_back()
		stack.append_array(n.get_children())
		if n is MeshInstance3D and (n as MeshInstance3D).mesh:
			var pre := String(n.name).rstrip("0123456789._-")
			var s: Vector3 = (n as MeshInstance3D).get_aabb().size * (n as Node3D).scale
			if not stats.has(pre):
				stats[pre] = [0, Vector3.ZERO]
			stats[pre][0] += 1
			stats[pre][1] = stats[pre][1].max(s)
	for k in stats:
		print("DN ", k, " n=", stats[k][0], " max=", stats[k][1])
	quit()
