class_name WorldDoor
extends Node3D
## A heavy door, gate, portcullis or seal whose open state is a persistent flag "door.<door_id>.open".
## Any system opens it by setting the flag (GameState.set_flag), so doors, puzzles, quests and
## dialogue never need references to each other. The panel is a StaticBody3D moved by a tween.

signal opened(door_id: String)

var door_id := ""
var size := Vector3(3.0, 4.0, 0.6)
var material: Material
var trim_material: Material
## "lift" (portcullis rises), "sink" (seal drops into the floor), "slide" (moves sideways), "swing".
var mode := "lift"
var open_time := 2.2
var is_open := false
var label_text := ""

var _panel: StaticBody3D
var _visual: Node3D

func flag_id() -> String:
	return "door." + door_id + ".open"

func _ready() -> void:
	_panel = StaticBody3D.new()
	_panel.name = "DoorPanel"
	add_child(_panel)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	cs.position = Vector3(0.0, size.y * 0.5, 0.0)
	_panel.add_child(cs)
	_visual = Node3D.new()
	_panel.add_child(_visual)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = material
	mi.position = Vector3(0.0, size.y * 0.5, 0.0)
	_visual.add_child(mi)
	if trim_material != null:
		# Vertical bars / bands so the door reads as a door, not a wall, through the glyph pass.
		var bars := maxi(2, int(size.x / 0.7))
		for i in range(bars):
			var x := -size.x * 0.5 + (float(i) + 0.5) * size.x / float(bars)
			var bar := MeshInstance3D.new()
			var b := BoxMesh.new()
			b.size = Vector3(0.12, size.y * 0.96, size.z + 0.08)
			bar.mesh = b
			bar.material_override = trim_material
			bar.position = Vector3(x, size.y * 0.5, 0.0)
			_visual.add_child(bar)
		for yb in [0.25, 0.75]:
			var band := MeshInstance3D.new()
			var bb := BoxMesh.new()
			bb.size = Vector3(size.x * 0.98, 0.16, size.z + 0.1)
			band.mesh = bb
			band.material_override = trim_material
			band.position = Vector3(0.0, size.y * yb, 0.0)
			_visual.add_child(band)
	add_to_group("world_doors")
	GameState.flag_changed.connect(_on_flag)
	if GameState.has_flag(flag_id()):
		_apply_open(true)

func _on_flag(id: String, value: Variant) -> void:
	if id == flag_id() and value and not is_open:
		_apply_open(false)

## A save is read after the world is built, so the doors have to be told what it says.
func sync_from_state() -> void:
	if GameState.has_flag(flag_id()):
		_apply_open(true)
	elif is_open:
		is_open = false
		_panel.transform = Transform3D.IDENTITY

func open_door() -> void:
	GameState.set_flag(flag_id())

func _target_transform() -> Transform3D:
	match mode:
		"sink":
			return Transform3D(Basis.IDENTITY, Vector3(0.0, -size.y - 0.2, 0.0))
		"slide":
			return Transform3D(Basis.IDENTITY, Vector3(size.x * 0.95, 0.0, 0.0))
		"swing":
			return Transform3D(Basis(Vector3.UP, deg_to_rad(-100.0)), Vector3.ZERO)
		_:
			return Transform3D(Basis.IDENTITY, Vector3(0.0, size.y - 0.35, 0.0))

func _apply_open(instant: bool) -> void:
	is_open = true
	var target := _target_transform()
	if instant or not is_inside_tree():
		_panel.transform = target
	else:
		var tween := create_tween()
		tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tween.tween_property(_panel, "transform", target, open_time)
		opened.emit(door_id) # only live openings announce themselves (no rumble on load)
