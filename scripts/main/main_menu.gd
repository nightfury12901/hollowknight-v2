extends Control

const GAME_SCENE := "res://scenes/visual_prototype/hollow_crown_pixel_ascii.tscn"

var _settings_panel: PanelContainer
var _volume_slider: HSlider

func _ready() -> void:
	_build_interface()

func _build_interface() -> void:
	var background := ColorRect.new()
	background.color = Color("090910")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var glow := ColorRect.new()
	glow.color = Color(0.20, 0.08, 0.28, 0.16)
	glow.position = Vector2(0, 430)
	glow.size = Vector2(1280, 290)
	add_child(glow)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var column := VBoxContainer.new()
	column.custom_minimum_size = Vector2(430, 0)
	column.add_theme_constant_override("separation", 14)
	center.add_child(column)

	var eyebrow := Label.new()
	eyebrow.text = "THE LAST SWORDMASTER"
	eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	eyebrow.add_theme_font_size_override("font_size", 15)
	eyebrow.add_theme_color_override("font_color", Color("a78bb8"))
	column.add_child(eyebrow)

	var title := Label.new()
	title.text = "THE HOLLOW\nCROWN"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 54)
	title.add_theme_color_override("font_color", Color("e8e1eb"))
	column.add_child(title)

	var tagline := Label.new()
	tagline.text = "DARKNESS REMEMBERS. THE BLADE DECIDES."
	tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tagline.add_theme_font_size_override("font_size", 12)
	tagline.add_theme_color_override("font_color", Color("8f8498"))
	column.add_child(tagline)

	var spacer := Control.new()
	spacer.custom_minimum_size.y = 28
	column.add_child(spacer)

	GameState.use_save_slot("main")
	if GameState.has_save():
		_add_button(column, "CONTINUE", _continue_game)
	_add_button(column, "BEGIN YOUR JOURNEY" if not GameState.has_save() else "NEW GAME", _start_game)
	_add_button(column, "SETTINGS", _toggle_settings)
	_add_button(column, "QUIT", _quit_game)

	_settings_panel = PanelContainer.new()
	_settings_panel.visible = false
	_settings_panel.custom_minimum_size = Vector2(330, 120)
	_settings_panel.add_theme_stylebox_override("panel", _panel_style())
	column.add_child(_settings_panel)

	var settings_column := VBoxContainer.new()
	settings_column.add_theme_constant_override("separation", 8)
	_settings_panel.add_child(settings_column)

	var settings_title := Label.new()
	settings_title.text = "AUDIO SETTINGS"
	settings_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	settings_title.add_theme_color_override("font_color", Color("d8c9df"))
	settings_column.add_child(settings_title)

	var volume_label := Label.new()
	volume_label.text = "MASTER VOLUME"
	volume_label.add_theme_font_size_override("font_size", 12)
	settings_column.add_child(volume_label)

	_volume_slider = HSlider.new()
	_volume_slider.min_value = 0.0
	_volume_slider.max_value = 1.0
	_volume_slider.step = 0.01
	_volume_slider.value = 1.0
	_volume_slider.value_changed.connect(_on_volume_changed)
	settings_column.add_child(_volume_slider)

	var footer := Label.new()
	footer.text = "A WORLD FORGED IN SHADOW"
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.add_theme_font_size_override("font_size", 11)
	footer.add_theme_color_override("font_color", Color("625a68"))
	column.add_child(footer)

func _add_button(parent: VBoxContainer, caption: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(360, 48)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.add_theme_font_size_override("font_size", 15)
	button.add_theme_color_override("font_color", Color("e4dce8"))
	button.add_theme_stylebox_override("normal", _button_style(Color("17131e")))
	button.add_theme_stylebox_override("hover", _button_style(Color("302039")))
	button.add_theme_stylebox_override("pressed", _button_style(Color("432b50")))
	button.pressed.connect(callback)
	parent.add_child(button)

func _button_style(fill: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = Color("5c4568")
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	style.content_margin_left = 18
	style.content_margin_right = 18
	return style


func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color("15111b")
	style.border_color = Color("584365")
	style.set_border_width_all(1)
	style.set_corner_radius_all(5)

	style.set_content_margin(SIDE_LEFT, 14.0)
	style.set_content_margin(SIDE_RIGHT, 14.0)
	style.set_content_margin(SIDE_TOP, 14.0)
	style.set_content_margin(SIDE_BOTTOM, 14.0)

	return style


func _start_game() -> void:
	# A new journey starts from clean state; the previous save stays on disk (with its .bak)
	# until the first save of the new game overwrites it.
	GameState.reset_progress()
	GameState.continue_requested = false
	get_tree().change_scene_to_file(GAME_SCENE)

func _continue_game() -> void:
	GameState.continue_requested = true
	get_tree().change_scene_to_file(GAME_SCENE)

func _toggle_settings() -> void:
	_settings_panel.visible = not _settings_panel.visible

func _on_volume_changed(value: float) -> void:
	var bus_index := AudioServer.get_bus_index("Master")
	if bus_index >= 0:
		AudioServer.set_bus_volume_linear(bus_index, value)

func _quit_game() -> void:
	get_tree().quit()
