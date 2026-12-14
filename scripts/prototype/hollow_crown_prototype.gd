extends Node3D

const PLAYER_SPEED := 6.2
const RUN_MULTIPLIER := 1.55
const ATTACK_RANGE := 2.35
const MAX_HEALTH := 100.0

var player: CharacterBody3D
var enemy: CharacterBody3D
var camera: Camera3D
var sword_pivot: Node3D
var hud: Label
var status_label: Label
var player_health := 100.0
var enemy_health := 140.0
var attack_cooldown := 0.0
var magic_cooldown := 0.0
var dodge_timer := 0.0
var enemy_attack_timer := 0.0
var combo_step := 0
var combo_timer := 0.0
var enemy_dead := false
var projectiles: Array[Dictionary] = []
var effects: Array[Dictionary] = []
var world_environment: WorldEnvironment
var camera_target := Vector3.ZERO

func _ready() -> void:
	_build_environment()
	_build_player()
	_build_enemy()
	_build_camera()
	_build_hud()
	_set_message("THE LAST SANCTUARY  |  WASD move Ã‚Â· Shift run Ã‚Â· LMB sword Ã‚Â· RMB shadow bolt Ã‚Â· Q shadow burst Ã‚Â· Space dodge")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _process(delta: float) -> void:
	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	magic_cooldown = maxf(0.0, magic_cooldown - delta)
	combo_timer = maxf(0.0, combo_timer - delta)
	dodge_timer = maxf(0.0, dodge_timer - delta)
	_update_camera(delta)
	_update_projectiles(delta)
	_update_effects(delta)
	_update_hud()

func _physics_process(delta: float) -> void:
	if not is_instance_valid(player):
		return
	_move_player(delta)
	_update_enemy(delta)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_sword_attack()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_cast_shadow_bolt()
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_SPACE:
				_dodge()
			KEY_Q:
				_shadow_burst()
			KEY_ESCAPE:
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else Input.MOUSE_MODE_CAPTURED

func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#090b12")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#8792b5")
	env.ambient_light_energy = 0.48
	env.reflected_light_source = Environment.REFLECTION_SOURCE_BG
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_strength = 0.8
	env.fog_enabled = true
	env.fog_light_color = Color("#20283a")
	env.fog_density = 0.012
	world_environment = WorldEnvironment.new()
	world_environment.environment = env
	add_child(world_environment)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, -32.0, 0.0)
	sun.light_color = Color("#a7b5d6")
	sun.light_energy = 0.72
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 42.0
	add_child(sun)

	_make_ground()
	_make_grass()
	_make_ruins()
	_make_dead_trees()
	_make_crystals()
	_make_torches()

func _make_ground() -> void:
	var ground_body := StaticBody3D.new()
	ground_body.name = "Ground"
	var mesh_instance := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(100.0, 100.0)
	mesh_instance.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#252b2c")
	mat.roughness = 1.0
	mat.metallic = 0.08
	mat.uv1_scale = Vector3(18.0, 18.0, 1.0)
	mat.detail_enabled = true
	mat.detail_albedo = _make_noise_texture()
	mat.detail_uv_layer = BaseMaterial3D.DETAIL_UV_1
	mesh_instance.material_override = mat
	ground_body.add_child(mesh_instance)
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(100.0, 0.5, 100.0)
	collision.shape = box
	collision.position.y = -0.25
	ground_body.add_child(collision)
	add_child(ground_body)

	# Broken flagstone path: staggered, dark stone slabs.
	var stone_mat := _material("#444751", 0.92, 0.05)
	for i in range(13):
		var slab := _box(Vector3(2.7, 0.16, 1.8), Vector3(0.0, 0.03, -17.0 + float(i) * 2.8), stone_mat, true)
		slab.rotation.y = randf_range(-0.08, 0.08)

func _make_grass() -> void:
	# A single MultiMesh keeps thousands of grass blades inexpensive to render.
	var grass_mesh := QuadMesh.new()
	grass_mesh.size = Vector2(0.13, 0.72)

	var grass_material := StandardMaterial3D.new()
	grass_material.albedo_color = Color.WHITE
	grass_material.vertex_color_use_as_albedo = true
	grass_material.roughness = 1.0
	grass_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	grass_material.metallic = 0.0
	grass_mesh.material = grass_material

	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = grass_mesh

	var transforms: Array[Transform3D] = []
	var colors: Array[Color] = []
	var blade_count := 3600

	for i in range(blade_count):
		var x := randf_range(-23.0, 23.0)
		var z := randf_range(-23.0, 23.0)

		# Keep the central combat space and the main flagstone path readable.
		if absf(x) < 2.5 and z > -20.0 and z < 19.0:
			continue
		if absf(x) < 5.0 and absf(z) < 5.0:
			continue

		var height := randf_range(0.42, 1.05)
		var width := randf_range(0.72, 1.25)
		var yaw := randf_range(0.0, TAU)
		var basis := Basis(Vector3.UP, yaw).scaled(Vector3(width, height, 1.0))
		var position := Vector3(x, height * 0.48, z)
		transforms.append(Transform3D(basis, position))

		var green := randf_range(0.0, 1.0)
		var blade_color := Color(
			randf_range(0.12, 0.22),
			randf_range(0.22, 0.38) + green * 0.08,
			randf_range(0.13, 0.21),
			1.0
		)
		colors.append(blade_color)

	multimesh.instance_count = transforms.size()
	for i in range(transforms.size()):
		multimesh.set_instance_transform(i, transforms[i])
		multimesh.set_instance_color(i, colors[i])

	var grass_instance := MultiMeshInstance3D.new()
	grass_instance.name = "ProceduralGrass"
	grass_instance.multimesh = multimesh
	grass_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(grass_instance)

func _make_ruins() -> void:
	var stone := _material("#51515d", 0.94, 0.02)
	var dark_stone := _material("#30313d", 0.95, 0.02)
	# Framing walls and broken gothic buttresses.
	for side in [-1.0, 1.0]:
		_box(Vector3(1.0, 4.8, 26.0), Vector3(side * 12.0, 2.4, -4.0), dark_stone, true)
		for i in range(5):
			var z := -15.0 + float(i) * 5.5
			_cylinder(0.72, 5.8, Vector3(side * 10.8, 2.9, z), stone, true)
			_box(Vector3(2.0, 0.55, 2.0), Vector3(side * 10.8, 5.85, z), stone, true)
	# Rear sanctuary facade and central doorway.
	_box(Vector3(25.0, 7.0, 1.1), Vector3(0.0, 3.5, -22.0), dark_stone, true)
	_box(Vector3(7.0, 3.8, 1.3), Vector3(0.0, 1.9, -21.2), _material("#080a11"), true)
	_box(Vector3(2.0, 8.0, 2.0), Vector3(-4.6, 4.0, -21.0), stone, true)
	_box(Vector3(2.0, 8.0, 2.0), Vector3(4.6, 4.0, -21.0), stone, true)
	_box(Vector3(11.0, 1.0, 2.0), Vector3(0.0, 8.0, -21.0), stone, true)
	# Scattered collapsed masonry.
	for i in range(24):
		var x := randf_range(-18.0, 18.0)
		var z := randf_range(-19.0, 19.0)
		if absf(x) < 4.0 and z > -12.0 and z < 12.0:
			continue
		var size := Vector3(randf_range(0.7, 2.0), randf_range(0.25, 0.8), randf_range(0.7, 1.8))
		var block := _box(size, Vector3(x, size.y * 0.5, z), stone if i % 2 == 0 else dark_stone, true)
		block.rotation.y = randf_range(-0.8, 0.8)
		block.rotation.z = randf_range(-0.12, 0.12)

func _make_dead_trees() -> void:
	var bark := _material("#29252b", 1.0)
	var leaf := _material("#171f25", 1.0)
	for i in range(17):
		var x := randf_range(-23.0, 23.0)
		var z := randf_range(-22.0, 22.0)
		if absf(x) < 13.0 and absf(z) < 13.0:
			continue
		var trunk := _cylinder(0.22, randf_range(3.5, 6.0), Vector3(x, 2.0, z), bark, true)
		trunk.rotation.z = randf_range(-0.18, 0.18)
		for b in range(3):
			var branch := _cylinder(0.075, randf_range(1.2, 2.0), Vector3(x + randf_range(-0.8, 0.8), randf_range(2.5, 4.0), z), bark, false)
			branch.rotation.z = randf_range(-1.0, 1.0)
			branch.rotation.x = randf_range(-0.8, 0.8)
		_sphere(Vector3(x, 4.1, z), Vector3(1.4, 1.5, 1.4), leaf, false)

func _make_crystals() -> void:
	var crystal_mat := _material("#273c63", 0.25, 0.25, "#397dff", 1.8)
	for pos in [Vector3(-8.0, 0.9, -8.0), Vector3(8.0, 1.0, -13.0), Vector3(-14.0, 0.8, 10.0), Vector3(15.0, 0.7, 8.0)]:
		var mesh := MeshInstance3D.new()
		var crystal := PrismMesh.new()
		crystal.size = Vector3(0.65, 1.8, 0.65)
		mesh.mesh = crystal
		mesh.material_override = crystal_mat
		mesh.position = pos
		mesh.rotation_degrees = Vector3(0.0, randf_range(0.0, 180.0), 8.0)
		add_child(mesh)
		var light := OmniLight3D.new()
		light.position = pos
		light.light_color = Color("#397dff")
		light.light_energy = 0.65
		light.omni_range = 5.5
		add_child(light)

func _make_torches() -> void:
	var iron := _material("#242832", 0.65, 0.55)
	var flame := _material("#ff7a38", 0.25, 0.0, "#ff4a18", 2.2)
	for x in [-9.5, 9.5]:
		_box(Vector3(0.22, 2.0, 0.22), Vector3(x, 1.0, -9.0), iron, false)
		_sphere(Vector3(x, 2.15, -9.0), Vector3(0.22, 0.36, 0.22), flame, false)
		var light := OmniLight3D.new()
		light.position = Vector3(x, 2.3, -9.0)
		light.light_color = Color("#ff713c")
		light.light_energy = 1.4
		light.omni_range = 9.0
		add_child(light)

func _make_noise_texture() -> Texture2D:
	var image := Image.create(64, 64, false, Image.FORMAT_RGB8)
	for y in range(64):
		for x in range(64):
			var n := randf_range(0.25, 0.65)
			image.set_pixel(x, y, Color(n, n, n))
	var texture := ImageTexture.create_from_image(image)
	return texture

func _material(color: String, roughness: float = 0.8, metallic: float = 0.0, emission_color: String = "", emission_energy: float = 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color)
	mat.roughness = roughness
	mat.metallic = metallic
	if emission_color != "":
		mat.emission_enabled = true
		mat.emission = Color(emission_color)
		mat.emission_energy_multiplier = emission_energy
	return mat

func _box(size: Vector3, pos: Vector3, mat: Material, solid: bool) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	mesh_instance.material_override = mat
	mesh_instance.position = pos
	if solid:
		var body := StaticBody3D.new()
		body.position = pos
		mesh_instance.position = Vector3.ZERO
		body.add_child(mesh_instance)
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		collision.shape = shape
		body.add_child(collision)
		add_child(body)
	else:
		add_child(mesh_instance)
	return mesh_instance

func _cylinder(radius: float, height: float, pos: Vector3, mat: Material, solid: bool) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius * 0.82
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 8
	mesh_instance.mesh = mesh
	mesh_instance.material_override = mat
	if solid:
		var body := StaticBody3D.new()
		body.position = pos
		body.add_child(mesh_instance)
		mesh_instance.position = Vector3.ZERO
		var collision := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = radius
		shape.height = height
		collision.shape = shape
		body.add_child(collision)
		add_child(body)
	else:
		mesh_instance.position = pos
		add_child(mesh_instance)
	return mesh_instance

func _sphere(pos: Vector3, scale_value: Vector3, mat: Material, solid: bool) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh_instance.mesh = mesh
	mesh_instance.scale = scale_value
	mesh_instance.position = pos
	mesh_instance.material_override = mat
	add_child(mesh_instance)
	return mesh_instance

func _build_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Kael"
	player.position = Vector3(0.0, 1.0, 5.0)
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.42
	capsule.height = 1.9
	collision.shape = capsule
	player.add_child(collision)

	var armor := _material("#252b38", 0.34, 0.72)
	var trim := _material("#8a8294", 0.38, 0.65)
	var cloth := _material("#10131e", 0.95)
	var body := MeshInstance3D.new()
	var body_mesh := CapsuleMesh.new()
	body_mesh.radius = 0.36
	body_mesh.height = 1.25
	body.mesh = body_mesh
	body.material_override = armor
	body.position.y = 0.0
	player.add_child(body)
	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.25
	head.mesh = head_mesh
	head.material_override = armor
	head.position = Vector3(0.0, 0.76, -0.02)
	player.add_child(head)
	var cape := MeshInstance3D.new()
	var cape_mesh := BoxMesh.new()
	cape_mesh.size = Vector3(0.62, 0.95, 0.13)
	cape.mesh = cape_mesh
	cape.material_override = cloth
	cape.position = Vector3(0.0, -0.1, 0.3)
	player.add_child(cape)
	# Shoulder plates and silver chest details.
	for side in [-1.0, 1.0]:
		var shoulder := MeshInstance3D.new()
		var shoulder_mesh := SphereMesh.new()
		shoulder_mesh.radius = 0.22
		shoulder.mesh = shoulder_mesh
		shoulder.material_override = trim
		shoulder.position = Vector3(side * 0.36, 0.34, 0.0)
		player.add_child(shoulder)
	sword_pivot = Node3D.new()
	sword_pivot.position = Vector3(0.42, 0.0, -0.05)
	player.add_child(sword_pivot)
	var blade := MeshInstance3D.new()
	var blade_mesh := BoxMesh.new()
	blade_mesh.size = Vector3(0.11, 0.09, 1.25)
	blade.mesh = blade_mesh
	blade.material_override = _material("#b9c7db", 0.2, 0.85)
	blade.position = Vector3(0.0, 0.0, -0.72)
	sword_pivot.add_child(blade)
	var grip := MeshInstance3D.new()
	var grip_mesh := BoxMesh.new()
	grip_mesh.size = Vector3(0.16, 0.13, 0.34)
	grip.mesh = grip_mesh
	grip.material_override = _material("#4a2e32", 0.7, 0.25)
	grip.position = Vector3(0.0, 0.0, -0.05)
	sword_pivot.add_child(grip)
	var crossguard := MeshInstance3D.new()
	var guard_mesh := BoxMesh.new()
	guard_mesh.size = Vector3(0.42, 0.11, 0.13)
	crossguard.mesh = guard_mesh
	crossguard.material_override = trim
	crossguard.position = Vector3(0.0, 0.0, -0.2)
	sword_pivot.add_child(crossguard)
	add_child(player)

func _build_enemy() -> void:
	enemy = CharacterBody3D.new()
	enemy.name = "Corrupted Knight"
	enemy.position = Vector3(2.8, 1.0, -5.0)
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.48
	capsule.height = 1.95
	collision.shape = capsule
	enemy.add_child(collision)
	var armor := _material("#351f32", 0.4, 0.55, "#541a65", 0.35)
	var body := MeshInstance3D.new()
	var body_mesh := CapsuleMesh.new()
	body_mesh.radius = 0.39
	body_mesh.height = 1.3
	body.mesh = body_mesh
	body.material_override = armor
	enemy.add_child(body)
	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.25
	head.mesh = head_mesh
	head.material_override = armor
	head.position.y = 0.76
	enemy.add_child(head)
	var eye_mat := _material("#6c1c91", 0.25, 0.0, "#a62cff", 2.8)
	for side in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		var eye_mesh := SphereMesh.new()
		eye_mesh.radius = 0.055
		eye.mesh = eye_mesh
		eye.material_override = eye_mat
		eye.position = Vector3(side * 0.105, 0.78, -0.21)
		enemy.add_child(eye)
	add_child(enemy)

func _build_camera() -> void:
	camera = Camera3D.new()
	camera.name = "CombatCamera"
	camera.fov = 48.0
	camera.position = Vector3(10.0, 15.0, 17.0)
	camera.current = true
	add_child(camera)
	camera.look_at(Vector3(0.0, 0.0, 0.0), Vector3.UP)

func _update_camera(delta: float) -> void:
	if not is_instance_valid(player) or not is_instance_valid(camera):
		return

	# Mouse position is converted to a normalized screen offset.
	# This gives the camera a stable look-ahead without a ray/projection feedback loop.
	var viewport_size := get_viewport().get_visible_rect().size
	var mouse := get_viewport().get_mouse_position()
	var normalized_mouse := Vector2.ZERO
	if viewport_size.x > 0.0 and viewport_size.y > 0.0:
		normalized_mouse.x = clampf((mouse.x / viewport_size.x - 0.5) * 2.0, -1.0, 1.0)
		normalized_mouse.y = clampf((mouse.y / viewport_size.y - 0.5) * 2.0, -1.0, 1.0)

	var camera_right := camera.global_transform.basis.x
	camera_right.y = 0.0
	camera_right = camera_right.normalized()
	var camera_forward := -camera.global_transform.basis.z
	camera_forward.y = 0.0
	camera_forward = camera_forward.normalized()

	var mouse_lead := camera_right * normalized_mouse.x * 4.0
	mouse_lead += camera_forward * normalized_mouse.y * 2.5

	var focus := player.global_position + Vector3(0.0, 0.35, 0.0) + mouse_lead
	var camera_offset := Vector3(9.0, 13.5, 15.0) + mouse_lead * 0.42
	var desired_position := player.global_position + camera_offset

	var follow_weight := 1.0 - exp(-delta * 4.0)
	camera.global_position = camera.global_position.lerp(desired_position, follow_weight)
	camera.look_at(focus, Vector3.UP)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var panel := ColorRect.new()
	panel.color = Color(0.025, 0.03, 0.055, 0.82)
	panel.position = Vector2(18.0, 18.0)
	panel.size = Vector2(530.0, 116.0)
	layer.add_child(panel)
	hud = Label.new()
	hud.position = Vector2(32.0, 26.0)
	hud.size = Vector2(510.0, 100.0)
	hud.add_theme_color_override("font_color", Color("#d7d9e8"))
	hud.add_theme_font_size_override("font_size", 15)
	layer.add_child(hud)
	status_label = Label.new()
	status_label.anchor_left = 0.0
	status_label.anchor_top = 1.0
	status_label.anchor_right = 1.0
	status_label.anchor_bottom = 1.0
	status_label.offset_left = 20.0
	status_label.offset_top = -48.0
	status_label.offset_right = -20.0
	status_label.offset_bottom = -12.0
	status_label.add_theme_color_override("font_color", Color("#aeb4c9"))
	status_label.add_theme_font_size_override("font_size", 13)
	layer.add_child(status_label)

func _set_message(value: String) -> void:
	if is_instance_valid(status_label):
		status_label.text = value

func _update_hud() -> void:
	if not is_instance_valid(hud):
		return
	var enemy_text := "DEFEATED" if enemy_dead else str(roundi(enemy_health)) + " / 140"
	hud.text = "THE HOLLOW CROWN  //  THE LAST SANCTUARY\n"
	hud.text += "KAEL  HP  " + str(roundi(player_health)) + " / 100\n"
	hud.text += "CORRUPTED KNIGHT  " + enemy_text + "\n"
	hud.text += "LMB  SWORD COMBO     RMB  SHADOW BOLT     Q  SHADOW BURST"

func _move_player(delta: float) -> void:
	var input_dir := Vector2.ZERO
	input_dir.x = Input.get_action_strength("ui_right") - Input.get_action_strength("ui_left")
	input_dir.y = Input.get_action_strength("ui_down") - Input.get_action_strength("ui_up")
	if Input.is_key_pressed(KEY_A): input_dir.x -= 1.0
	if Input.is_key_pressed(KEY_D): input_dir.x += 1.0
	if Input.is_key_pressed(KEY_W): input_dir.y -= 1.0
	if Input.is_key_pressed(KEY_S): input_dir.y += 1.0
	input_dir = input_dir.normalized()
	var direction := Vector3(input_dir.x, 0.0, input_dir.y)
	var speed := PLAYER_SPEED * (RUN_MULTIPLIER if Input.is_key_pressed(KEY_SHIFT) else 1.0)
	if dodge_timer > 0.0:
		speed *= 2.5
	player.velocity.x = move_toward(player.velocity.x, direction.x * speed, 26.0 * delta)
	player.velocity.z = move_toward(player.velocity.z, direction.z * speed, 26.0 * delta)
	player.velocity.y = -0.5
	player.move_and_slide()
	_aim_player()

func _aim_player() -> void:
	var target_point := _mouse_ground_point()
	if target_point == Vector3.ZERO:
		return

	var flat_target := Vector3(target_point.x, player.global_position.y, target_point.z)
	var to_target := flat_target - player.global_position
	if to_target.length_squared() > 0.04:
		player.look_at(flat_target, Vector3.UP)

func _sword_attack() -> void:
	if attack_cooldown > 0.0 or not is_instance_valid(player):
		return
	attack_cooldown = 0.38
	combo_step = (combo_step % 3) + 1 if combo_timer > 0.0 else 1
	combo_timer = 0.9
	var target_rotation := -1.25 if combo_step == 2 else 1.25
	var tween := create_tween()
	tween.tween_property(sword_pivot, "rotation:y", target_rotation, 0.10)
	tween.tween_property(sword_pivot, "rotation:y", -target_rotation * 0.8, 0.12)
	tween.tween_property(sword_pivot, "rotation:y", 0.0, 0.16)
	_spawn_slash()
	if not enemy_dead and is_instance_valid(enemy):
		var to_enemy := enemy.global_position - player.global_position
		var distance := to_enemy.length()
		var facing := -player.global_transform.basis.z
		if distance <= ATTACK_RANGE and facing.dot(to_enemy.normalized()) > 0.12:
			var damage := 22.0 + float(combo_step - 1) * 7.0
			_damage_enemy(damage, "SWORD IMPACT")
		else:
			_set_message("Steel cuts through the air. Close the distance and face your target.")

func _spawn_slash() -> void:
	var slash := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.72
	torus.outer_radius = 0.82
	slash.mesh = torus
	var mat := _material("#b9d8ff", 0.25, 0.0, "#82baff", 2.0)
	slash.material_override = mat
	slash.scale = Vector3(1.0, 0.08, 0.65)
	slash.position = player.global_position + (-player.global_transform.basis.z * 1.0) + Vector3.UP * 0.9
	slash.rotation.x = PI / 2.0
	add_child(slash)
	var tween := create_tween()
	tween.tween_property(slash, "scale", Vector3(1.6, 0.04, 1.0), 0.22)
	tween.parallel().tween_property(slash, "transparency", 1.0, 0.22)
	tween.tween_callback(slash.queue_free)

func _cast_shadow_bolt() -> void:
	if magic_cooldown > 0.0:
		_set_message("Shadow energy is recovering.")
		return

	var target_point := _mouse_ground_point()
	if target_point == Vector3.ZERO:
		_set_message("Cannot acquire a target point.")
		return

	magic_cooldown = 0.85

	var bolt := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.22
	mesh.height = 0.44
	bolt.mesh = mesh
	bolt.material_override = _material("#4224a5", 0.18, 0.0, "#7a43ff", 3.2)

	# Spawn slightly forward and to Kael's weapon side, not at his feet.
	var forward := -player.global_transform.basis.z
	var right := player.global_transform.basis.x
	var spawn_position := player.global_position + Vector3.UP * 0.95 + forward * 0.55 + right * 0.32
	bolt.global_position = spawn_position
	add_child(bolt)

	# Aim from the actual projectile origin to the mouse's ground-plane point.
	# Keep travel horizontal so the bolt does not bury itself in the floor.
	var aim_vector := target_point - spawn_position
	aim_vector.y = 0.0
	if aim_vector.length_squared() < 0.001:
		aim_vector = forward
	var aim_direction := aim_vector.normalized()

	projectiles.append({
		"node": bolt,
		"direction": aim_direction,
		"life": 2.5,
		"damage": 34.0
	})
	_set_message("UMBRAL BOLT â€” aimed at cursor.")

func _shadow_burst() -> void:
	if magic_cooldown > 0.0:
		_set_message("Shadow energy is recovering.")
		return
	magic_cooldown = 2.2
	var burst := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	burst.mesh = mesh
	burst.material_override = _material("#32165c", 0.25, 0.0, "#713cff", 2.4)
	burst.position = player.global_position + Vector3.UP * 0.8
	burst.scale = Vector3(0.2, 0.2, 0.2)
	add_child(burst)
	var tween := create_tween()
	tween.tween_property(burst, "scale", Vector3(3.5, 1.2, 3.5), 0.32)
	tween.parallel().tween_property(burst, "transparency", 1.0, 0.32)
	tween.tween_callback(burst.queue_free)
	if not enemy_dead and is_instance_valid(enemy) and player.global_position.distance_to(enemy.global_position) < 4.2:
		_damage_enemy(42.0, "SHADOW BURST")
	_set_message("ABYSSAL PULSE Ã¢â‚¬â€ the darkness answers.")

func _mouse_ground_point() -> Vector3:
	if not is_instance_valid(camera):
		return Vector3.ZERO

	var mouse_position := get_viewport().get_mouse_position()
	var ray_origin := camera.project_ray_origin(mouse_position)
	var ray_direction := camera.project_ray_normal(mouse_position)

	# Intersect the mouse ray with the horizontal ground plane (y = 0).
	if absf(ray_direction.y) < 0.0001:
		return Vector3.ZERO

	var distance := -ray_origin.y / ray_direction.y
	if distance <= 0.0:
		return Vector3.ZERO

	return ray_origin + ray_direction * distance

func _dodge() -> void:
	if dodge_timer > 0.0:
		return
	dodge_timer = 0.24
	var dir := Vector3(player.velocity.x, 0.0, player.velocity.z).normalized()
	if dir.length() < 0.1:
		dir = -player.global_transform.basis.z
	player.velocity.x = dir.x * 15.0
	player.velocity.z = dir.z * 15.0
	_set_message("SHADOW STEP")

func _damage_enemy(amount: float, label_text: String) -> void:
	if enemy_dead:
		return
	enemy_health = maxf(0.0, enemy_health - amount)
	var push := (enemy.global_position - player.global_position).normalized()
	enemy.global_position += push * 0.28
	_set_message(label_text + "  -" + str(roundi(amount)) + " DAMAGE")
	if enemy_health <= 0.0:
		enemy_dead = true
		enemy.queue_free()
		_set_message("THE CORRUPTED KNIGHT FALLS. THE SANCTUARY IS QUIET.")

func _update_projectiles(delta: float) -> void:
	for i in range(projectiles.size() - 1, -1, -1):
		var item: Dictionary = projectiles[i]
		var node: MeshInstance3D = item["node"]
		item["life"] = float(item["life"]) - delta
		node.position += item["direction"] * 17.0 * delta
		node.rotate_y(delta * 5.0)
		if not enemy_dead and is_instance_valid(enemy) and node.global_position.distance_to(enemy.global_position + Vector3.UP * 0.5) < 1.0:
			_damage_enemy(float(item["damage"]), "UMBRAL BOLT")
			node.queue_free()
			projectiles.remove_at(i)
		elif float(item["life"]) <= 0.0:
			node.queue_free()
			projectiles.remove_at(i)
		else:
			projectiles[i] = item

func _update_enemy(delta: float) -> void:
	if enemy_dead or not is_instance_valid(enemy):
		return
	var to_player := player.global_position - enemy.global_position
	var distance := to_player.length()
	enemy_attack_timer = maxf(0.0, enemy_attack_timer - delta)
	if distance < 13.0 and distance > 1.45:
		var direction := to_player.normalized()
		enemy.velocity.x = direction.x * 2.4
		enemy.velocity.z = direction.z * 2.4
		enemy.velocity.y = -0.5
		enemy.move_and_slide()
		enemy.look_at(Vector3(player.global_position.x, enemy.global_position.y, player.global_position.z), Vector3.UP)
	else:
		enemy.velocity = Vector3.ZERO
	if distance <= 1.65 and enemy_attack_timer <= 0.0:
		enemy_attack_timer = 1.35
		player_health = maxf(0.0, player_health - 12.0)
		_set_message("THE KNIGHT STRIKES YOU  -12 HP")
		if player_health <= 0.0:
			player_health = MAX_HEALTH
			player.global_position = Vector3(0.0, 1.0, 5.0)
			_set_message("YOU RETURN TO THE SHRINE. THE CROWN ENDURES.")

func _update_effects(_delta: float) -> void:
	pass
