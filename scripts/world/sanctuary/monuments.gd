extends RefCounted
## Places the Blender-built monuments (tools/blender/build_sanctuary_monuments.py) with simple,
## deliberate colliders: statues are solid cylinders, arches are two piers, nothing is a trimesh
## the camera could snag on. Every placement returns the instance root (or null if the GLB is missing,
## in which case callers fall back to kit primitives).

const DIR := "res://assets/environments/sanctuary_monuments/"
const FILES := {
	"founder_planted": "founder_planted.glb",
	"founder_salute": "founder_raised.glb",
	"founder_kneel": "founder_kneel.glb",
	"pedestal": "founder_pedestal.glb",
	"colossus": "guardian_colossus.glb",
	"bell": "order_bell.glb",
	"arch": "gothic_arch.glb",
	"column": "order_column.glb",
	"buttress": "buttress.glb",
	# Kit 2 (tools/blender/build_sanctuary_kit2.py)
	"pillar_a": "order_pillar_a.glb",
	"pillar_b": "order_pillar_b.glb",
	"pillar_c": "order_pillar_c.glb",
	"capital_fallen": "capital_fallen.glb",
	"arch_span": "arch_span.glb",
	"arch_span_broken": "arch_span_broken.glb",
	"bell_flame": "bell_flame.glb",
	"bell_crown": "bell_crown.glb",
	"bell_star": "bell_star.glb",
	"bell_root": "bell_root.glb",
	"bell_blade": "bell_blade.glb",
	"bell_wave": "bell_wave.glb",
	"bell_tower": "bell_tower.glb",
	"blade_0": "blade_monument_0.glb",
	"blade_1": "blade_monument_1.glb",
	"blade_2": "blade_monument_2.glb",
	"blade_3": "blade_monument_3.glb",
	"blade_4": "blade_monument_4.glb",
	"blade_5": "blade_monument_5.glb",
	"blade_6": "blade_monument_6.glb",
	"seven_monument": "seven_blades_monument.glb",
	"citadel": "citadel_far.glb",
	"vault": "vault_bay.glb",
}
## Pieces the camera can never reach (distant silhouettes, high vaults) skip the camera hull.
const NO_CAMERA_HULL := ["citadel", "vault"]
static var _cache := {}

static func available(kind: String) -> bool:
	return FILES.has(kind) and ResourceLoader.exists(DIR + FILES[kind])

static func place(parent: Node, kind: String, pos: Vector3, yaw_deg: float = 0.0, s: float = 1.0) -> Node3D:
	if not available(kind):
		return null
	if not _cache.has(kind):
		_cache[kind] = load(DIR + FILES[kind])
	var inst := (_cache[kind] as PackedScene).instantiate() as Node3D
	inst.position = pos
	inst.rotation_degrees.y = yaw_deg
	inst.scale = Vector3.ONE * s
	parent.add_child(inst)
	_add_colliders(inst, kind, s)
	return inst

## The mesh named "Blade" inside a founder / colossus (for the puzzle's glow).
static func blade_of(inst: Node) -> MeshInstance3D:
	if inst == null:
		return null
	var found := inst.find_children("Blade*", "MeshInstance3D", true, false)
	return found[0] as MeshInstance3D if found.size() > 0 else null

static func _body(inst: Node3D) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.name = "MonumentCollision"
	inst.add_child(b)
	return b

static func _cyl(body: StaticBody3D, radius: float, height: float, pos: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = radius
	sh.height = height
	cs.shape = sh
	cs.position = pos
	body.add_child(cs)

static func _box(body: StaticBody3D, size: Vector3, pos: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	cs.position = pos
	body.add_child(cs)

# Collider dimensions are in the model's own units (the instance scale applies to the body too).
static func _add_colliders(inst: Node3D, kind: String, _s: float) -> void:
	if not NO_CAMERA_HULL.has(kind):
		_add_camera_hull(inst)
	var b := _body(inst)
	match kind:
		"founder_planted", "founder_salute":
			_cyl(b, 1.5, 9.0, Vector3(0, 4.5, 0))
		"founder_kneel":
			_cyl(b, 1.8, 6.0, Vector3(0, 3.0, 0))
		"pedestal":
			_cyl(b, 1.95, 1.95, Vector3(0, 0.975, 0))
		"colossus":
			_cyl(b, 3.3, 19.0, Vector3(0, 9.5, 0))
		"bell":
			_cyl(b, 0.5, 1.0, Vector3(0, 0.5, 0))
		"arch":
			for side in [-1.0, 1.0]:
				_box(b, Vector3(1.3, 5.5, 1.7), Vector3(side * 3.6, 2.75, 0))
		"column":
			_cyl(b, 0.95, 12.0, Vector3(0, 6.0, 0))
		"buttress":
			_box(b, Vector3(2.2, 9.0, 1.8), Vector3(0, 4.5, 0))
		"pillar_a", "pillar_b":
			_box(b, Vector3(3.2, 1.5, 3.2), Vector3(0, 0.75, 0))
			_cyl(b, 1.15, 12.5, Vector3(0, 7.5, 0))
		"pillar_c":
			_box(b, Vector3(3.2, 1.5, 3.2), Vector3(0, 0.75, 0))
			_cyl(b, 1.15, 6.5, Vector3(0, 4.7, 0))
		"capital_fallen":
			_box(b, Vector3(3.0, 1.6, 3.0), Vector3(0, 0.8, 0))
		"seven_monument":
			_cyl(b, 5.6, 1.2, Vector3(0, 0.6, 0))
			_cyl(b, 4.3, 2.9, Vector3(0, 1.45, 0))
			_box(b, Vector3(2.6, 7.0, 1.6), Vector3(0, 6.3, 0))
		"blade_0", "blade_1", "blade_2", "blade_3", "blade_4", "blade_5", "blade_6":
			_box(b, Vector3(5.4, 2.7, 5.4), Vector3(0, 1.35, 0))
			if kind != "blade_6":
				_box(b, Vector3(1.6, 12.0, 0.7), Vector3(0, 8.7, 0))

## Camera-only collision (layer 2) shaped exactly like the visible mesh. The gameplay colliders
## above are simple and smaller than the silhouette (robes flare, capitals overhang, arches have
## no collider over the opening); without this the camera sweep slid straight into the stone.
static func _add_camera_hull(inst: Node3D) -> void:
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		var shape := m.mesh.create_trimesh_shape()
		if shape == null:
			continue
		var body := StaticBody3D.new()
		body.name = "MonumentCameraHull"
		body.collision_layer = 2
		body.collision_mask = 0
		var cs := CollisionShape3D.new()
		cs.shape = shape
		body.add_child(cs)
		m.add_child(body)
