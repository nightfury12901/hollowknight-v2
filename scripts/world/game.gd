extends Node2D

const PLAYER_SCENE := preload("res://scenes/player/player.tscn")
const WORLD_SCRIPT := preload("res://scripts/world/ascii_world.gd")

var _player: CharacterBody2D
var _pause_layer: CanvasLayer
var _pause_panel: PanelContainer
var _hud_label: Label

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	var world := Node2D.new()
	world.set_script(WORLD_SCRIPT)
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	world.z_index = -10
	add_child(world)

	_player = PLAYER_SCENE.instantiate()
	_player.process_mode = Node.PROCESS_MODE_PAUSABLE
	_player.position = Vector2(7 * 32 + 16, 7 * 32 + 16)
	add_child(_player)

	_build_hud()
	_build_pause_menu()

func _process(_delta: float) -> void:
	if is_instance_valid(_player):
		_hud_label.text = "VARETH  /  THE LAST SANCTUARY\nWASD MOVE   SHIFT SPRINT   MOUSE AIM   ESC PAUSE\nPOSITION  %d, %d" % [int(_player.global_position.x / 32), int(_player.global_position.y / 32)]

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		_toggle_pause()

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	_hud_label = Label.new()
	_hud_label.position = Vector2(22, 18)
	_hud_label.add_theme_font_size_override("font_size", 14)
	_hud_label.add_theme_color_override("font_color", Color("d5c9db"))
	_hud_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	_hud_label.add_theme_constant_override("shadow_offset_x", 2)
	_hud_label.add_theme_constant_override("shadow_offset_y", 2)
	layer.add_child(_hud_label)

	var hint := Label.new()
	hint.text = "THE ORDER IS GONE. THE DARKNESS REMAINS."
	hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	hint.offset_left = 22
	hint.offset_bottom = -16
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", Color("817687"))
	layer.add_child(hint)

func _build_pause_menu() -> void:
	_pause_layer = CanvasLayer.new()
	_pause_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_pause_layer)

	var dim := ColorRect.new()
	dim.color = Color(0.015, 0.01, 0.025, 0.78)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause_layer.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_pause_layer.add_child(center)

	_pause_panel = PanelContainer.new()
	_pause_panel.custom_minimum_size = Vector2(360, 280)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("15111c")
	panel_style.border_color = Color("735783")
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(6)
	panel_style.set_content_margin(SIDE_LEFT, 24)
	panel_style.set_content_margin(SIDE_RIGHT, 24)
	panel_style.set_content_margin(SIDE_TOP, 24)
	panel_style.set_content_margin(SIDE_BOTTOM, 24)
	_pause_panel.add_theme_stylebox_override("panel", panel_style)
	center.add_child(_pause_panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 12)
	_pause_panel.add_child(column)

	var title := Label.new()
	title.text = "THE WORLD WAITS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color("e4d9e9"))
	column.add_child(title)

	_add_pause_button(column, "RESUME", _resume)
	_add_pause_button(column, "RETURN TO TITLE", _return_to_title)
	_add_pause_button(column, "QUIT GAME", _quit_game)

	center.visible = false
	dim.visible = false
	_pause_panel.set_meta("center_container", center)
	_pause_panel.set_meta("dim", dim)

func _add_pause_button(parent: VBoxContainer, caption: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size.y = 42
	button.add_theme_font_size_override("font_size", 14)
	button.pressed.connect(callback)
	parent.add_child(button)

func _toggle_pause() -> void:
	var center: Control = _pause_panel.get_meta("center_container")
	var dim: Control = _pause_panel.get_meta("dim")
	var should_pause := not center.visible
	center.visible = should_pause
	dim.visible = should_pause
	get_tree().paused = should_pause

func _resume() -> void:
	_toggle_pause()

func _return_to_title() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/main/main_menu.tscn")

func _quit_game() -> void:
	get_tree().paused = false
	get_tree().quit()
