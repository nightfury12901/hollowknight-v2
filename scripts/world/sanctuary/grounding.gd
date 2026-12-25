extends RefCounted
## Grounding pass (run once the Sanctuary is built and its colliders are in the physics space).
## Props are seated by the terrain height at their centre, so on a slope the downhill side of a
## pier, plinth or stele hangs in the air. For each piece a location placed (a direct child of the
## location: a monument root or a kit block), it samples the ground under the piece's footprint;
## if the piece's underside clears the ground everywhere by more than 0.2 m, it adds a stone
## footing under it, from below the ground up into the piece. Hanging and spanning things are
## skipped by name or by height (bells, chains, arches, banners, signs, lights, roofs).

const SKIP := ["bell", "chain", "arch", "banner", "sign", "label", "flame", "light", "roof", "lintel", "span", "cornice", "rope", "cloth", "wisp", "door", "frieze", "window", "ladder", "beam", "tree"]

static func run(region: Node3D, kit, locations: Array) -> int:
	var space: PhysicsDirectSpaceState3D = region.get_world_3d().direct_space_state
	var added := 0
	for loc in locations:
		if not (loc is Node3D):
			continue
		for piece in (loc as Node3D).get_children():
			if not (piece is Node3D) or not (piece as Node3D).visible:
				continue
			var nm := String(piece.name).to_lower()
			var skip := false
			for s in SKIP:
				if s in nm:
					skip = true
					break
			if skip:
				continue
			var bb := _bounds(piece as Node3D)
			if bb.size == Vector3.ZERO or bb.size.y < 0.9 or bb.size.x < 0.4 or bb.size.z < 0.4:
				continue
			if bb.size.x > 16.0 or bb.size.z > 16.0 or bb.position.x < -131.0:
				continue
			# Tilted (toppled) pieces lie on the ground by design.
			var rot := (piece as Node3D).global_rotation_degrees
			if absf(rot.x) > 12.0 or absf(rot.z) > 12.0:
				continue
			var low := bb.position.y
			var own: Array[RID] = []
			for b in piece.find_children("*", "CollisionObject3D", true, false):
				own.append((b as CollisionObject3D).get_rid())
			if piece is CollisionObject3D:
				own.append((piece as CollisionObject3D).get_rid())
			var min_gap := INF
			var max_gap := 0.0
			var ground_low := INF
			for sx in [0.15, 0.5, 0.85]:
				for sz in [0.15, 0.5, 0.85]:
					var x: float = bb.position.x + bb.size.x * sx
					var z: float = bb.position.z + bb.size.z * sz
					var q := PhysicsRayQueryParameters3D.create(Vector3(x, low + 0.4, z), Vector3(x, low - 45.0, z))
					q.exclude = own
					var hit := space.intersect_ray(q)
					var gy: float = float(kit.gy(x, z)) if hit.is_empty() else (hit["position"] as Vector3).y
					var gap: float = low - gy
					min_gap = minf(min_gap, gap)
					max_gap = maxf(max_gap, gap)
					ground_low = minf(ground_low, gy)
			# Hovering everywhere (0.2..4 m up), or a tall piece (pier, pillar, tower) with a side
			# hanging over a slope or drop: footing down to the lowest ground under it (<= 42 m).
			# Outdoors only (the archive and sanctum floors are at y -22/-24, and their lintels span
			# doorways), and solid footprints only: a thin wall or lintel over an opening is left alone.
			if bb.position.y < -6.0 or minf(bb.size.x, bb.size.z) < 1.2:
				continue
			var hovering := min_gap > 0.2 and min_gap <= 1.5
			var overhang := bb.size.y >= 2.0 and max_gap > 0.35 and min_gap <= 0.2
			if not (hovering or overhang) or max_gap >= 42.0:
				continue
			var depth := low - ground_low + 0.6
			var foot := Vector3(bb.size.x * 0.92, depth + 0.3, bb.size.z * 0.92)
			var fm: MeshInstance3D = kit.box(loc, foot, Vector3(bb.get_center().x, ground_low - 0.6 + foot.y * 0.5, bb.get_center().z), kit.m("granite_dark"), true)
			fm.name = "Footing_" + String(piece.name)
			added += 1
	return added

static func _bounds(n: Node3D) -> AABB:
	var out := AABB()
	var first := true
	var meshes: Array = n.find_children("*", "MeshInstance3D", true, false)
	if n is MeshInstance3D:
		meshes.append(n)
	for m in meshes:
		var mi := m as MeshInstance3D
		if mi.mesh == null or not mi.visible:
			continue
		var b: AABB = mi.global_transform * mi.get_aabb()
		if first:
			out = b
			first = false
		else:
			out = out.merge(b)
	return out
