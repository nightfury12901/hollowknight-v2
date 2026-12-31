extends Node3D
## What is kept from him until he comes back with the right power. "ember": a chest the slag ran over, that a burning blade opens.
## "undertow": something the water took out, that comes back when it is asked. One flag each; the chest itself is an ordinary cache.

const Interior := preload("res://scripts/world/interior_art.gd")
var g
var a
var id := ""
var loot: Array = []          # [yaw, items, xp, title]
var shell: Node3D

static func put(parent: Node3D, r, art, kind: String, pos: Vector3, id_: String, loot_: Array, from := Vector3.ZERO) -> void:
	var n = load("res://scripts/world/far/kept.gd").new()
	n.name = "Kept_" + id_
	parent.add_child(n)
	n.position = pos
	n.g = r.game
	n.a = art
	n.id = id_
	n.loot = loot_
	if GameState.has_flag("kept." + id_):
		n._chest()
	elif kind == "ember":
		n._slag()
	else:
		n._out(from - pos)

func _chest() -> void:
	a.cache(self, Vector3.ZERO, loot[0], id, loot[1], loot[2], loot[3])

func _slag() -> void:
	shell = Node3D.new()
	add_child(shell)
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.radial_segments = 28
	sm.rings = 14
	var arr := sm.get_mesh_arrays()
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n := FastNoiseLite.new()
	n.seed = hash(id)
	n.frequency = 0.9
	for i in v.size():
		v[i] = v[i] * Vector3(1.05, 0.95, 0.9) * (1.0 + 0.34 * n.get_noise_3dv(v[i]))
	arr[Mesh.ARRAY_VERTEX] = v
	var st := SurfaceTool.new()
	st.create_from_arrays(arr)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("#1d1917")
	m.roughness = 0.42
	m.metallic = 0.25
	var tex := NoiseTexture2D.new()
	tex.seamless = true
	tex.as_normal_map = true
	tex.noise = n.duplicate()
	(tex.noise as FastNoiseLite).frequency = 0.02
	m.normal_enabled = true
	m.normal_texture = tex
	m.normal_scale = 1.6
	mi.material_override = m
	shell.add_child(mi)
	mi.position.y = 0.45
	var box := Interior.piece(shell, "ik_chest", Vector3(0.45, 0.28, -0.5), 24.0, Vector3.ONE * 0.9, "sanctuary", true)      # a corner of it shows
	if box != null: box.rotation_degrees.x = -14.0
	var glow: OmniLight3D = a.light(shell, Vector3(0, 0.9, -1.1), Color("#ff8a3c"), 0.7, 3.4, 40.0)
	glow.shadow_enabled = false
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 1.0
	cs.shape = sh
	cs.position.y = 0.4
	body.add_child(cs)
	shell.add_child(body)
	set_meta("reach", 2.8)
	set_meta("burn", _burned)
	add_to_group("ember_things")

func _burned() -> void:
	GameState.set_flag("kept." + id)
	var tw := create_tween()
	tw.tween_property(shell, "position:y", -1.7, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(shell, "scale", Vector3(1.25, 0.5, 1.25), 0.9)
	tw.tween_callback(func():
		shell.queue_free()
		_chest())

func _out(off: Vector3) -> void:
	shell = Node3D.new()
	add_child(shell)
	shell.position = off
	var box := Interior.piece(shell, "ik_chest", Vector3.ZERO, loot[0], Vector3.ONE, "sanctuary", true)
	if box != null: box.rotation_degrees.z = 16.0
	var l: OmniLight3D = a.light(shell, Vector3(0, 1.1, 0), Color("#a8f0e4"), 1.2, 5.0, 70.0)
	l.shadow_enabled = false
	set_meta("reach", 13.0)
	set_meta("pull", _pulled)
	add_to_group("undertow_things")

func _pulled() -> void:
	remove_from_group("undertow_things")
	GameState.set_flag("kept." + id)
	var tw := create_tween()
	tw.tween_property(shell, "position", Vector3.ZERO, 2.0).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(shell, "rotation:y", 1.2, 2.0)
	tw.tween_callback(func():
		if g.combat != null: g.combat.fx.burst("frost", global_position + Vector3.UP * 0.4, Vector3.UP, 1.6)
		shell.queue_free()
		_chest())
