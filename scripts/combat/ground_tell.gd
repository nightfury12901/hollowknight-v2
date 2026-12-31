extends MeshInstance3D
## A warning on the ground that lies on the ground (assets/shaders/fx_tell.gdshader): it takes the shape of the floor and lets a
## little dust go as it opens. Same handling as the old markers: put it in place, then show(ramp 0..1).

var g
var size := Vector2(3, 6)
var ring := false
var _m := ShaderMaterial.new()
var _at := Vector3.INF
var _yaw := 99.0
var _dust := 0.0
static var _n := 0

static func make(game, width: float, length: float, colour: Color, round_ := false) -> MeshInstance3D:
	var n = (load("res://scripts/combat/ground_tell.gd") as GDScript).new()
	n.g = game
	n.size = Vector2(width, length)
	n.ring = round_
	n.name = "GroundTell"
	n._m.shader = preload("res://assets/shaders/fx_tell.gdshader")
	n._m.set_shader_parameter("hot", colour)
	n._m.set_shader_parameter("size", n.size)
	n._m.set_shader_parameter("ring", 1.0 if round_ else 0.0)
	_n += 1
	n._m.set_shader_parameter("seed", float(_n % 40) * 3.7)
	n._m.render_priority = 1
	n.material_override = n._m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.visible = false
	game.world_root.add_child(n)
	return n

## It is thrown onto whatever ground is in the picture there (the shader reads the depth), so all it needs is the floor's height.
func _lay() -> void:
	if mesh == null:
		var bx := BoxMesh.new()
		bx.size = Vector3(size.x, 1.0, size.y)
		mesh = bx
	if _at.distance_to(global_position) < 0.02 and absf(wrapf(_yaw - rotation.y, -PI, PI)) < 0.06:
		return
	var sp: PhysicsDirectSpaceState3D = g._get_direct_space_state()
	if sp != null:
		var skip: Array[RID] = [g.player.get_rid()]
		if is_instance_valid(g.enemy):
			skip.append(g.enemy.get_rid())
		var h := sp.intersect_ray(PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 0.6, global_position + Vector3.DOWN * 2.6, 1, skip))
		if not h.is_empty():
			global_position.y = (h["position"] as Vector3).y + 0.05
	_at = global_position
	_yaw = rotation.y

func warn(colour: Color, ramp: float) -> void:
	visible = true
	_lay()
	_m.set_shader_parameter("hot", colour)
	_m.set_shader_parameter("ramp", clampf(ramp, 0.0, 1.0))
	_dust -= get_process_delta_time()
	if ramp > 0.25 and _dust <= 0.0:
		_dust = 0.11
		var p := global_transform * Vector3(randf_range(-0.42, 0.42) * size.x, 0.05, (0.5 - ramp * randf()) * size.y if not ring else randf_range(-0.45, 0.45) * size.y)
		g.combat.fx.burst("dust", p, Vector3.UP, 0.45)
