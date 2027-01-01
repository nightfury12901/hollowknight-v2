extends Control
## Title screen: dusk over the Sanctuary, the broken crown of light behind the giant's sword, the menu to the left.

const GAME_SCENE := "res://scenes/visual_prototype/hollow_crown_pixel_ascii.tscn"
const Style := preload("res://scripts/ui/ui_style.gd")
const Settings := preload("res://scripts/ui/user_settings.gd")

## The view: a picture taken in the game itself (tools/world/title_shot.tscn), its sky cut out and painted anew.
const VIEW := preload("res://assets/shaders/title_view.gdshader")
const PLATE := preload("res://assets/ui/title_plate.jpg")
const CUT := preload("res://assets/ui/title_cut.png")

var _view: ShaderMaterial
var _lean := Vector2.ZERO
var _menu: VBoxContainer
var _page: PanelContainer
var _confirm: PanelContainer

func _ready() -> void:
	Settings.ready_()
	GameState.use_save_slot("main")
	if preload("res://scripts/audio/score.gd").on(): preload("res://scripts/audio/score.gd").make(self, null, "virtutes_vocis")
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var m := ShaderMaterial.new()
	m.shader = VIEW
	m.set_shader_parameter("plate", PLATE)
	m.set_shader_parameter("cut", CUT)
	_view = m
	bg.material = m
	add_child(bg)
	_menu = VBoxContainer.new()
	_menu.position = Vector2(96, 150)
	_menu.custom_minimum_size.x = 420
	_menu.add_theme_constant_override("separation", 4)
	add_child(_menu)
	_menu.add_child(Style.label("THE HOLLOW", 58))
	_menu.add_child(Style.label("CROWN", 58))
	_menu.add_child(Style.label("Seven swore to hold it. One walked away.", 18, Style.MUTED))
	var gap := Control.new()
	gap.custom_minimum_size.y = 34
	_menu.add_child(gap)
	var saved := GameState.has_save()
	if saved:
		_add("Continue", _continue_game)
		_menu.add_child(Style.label("      " + _where(), 15, Style.MUTED))
	_add("New journey", _ask_new if saved else _start_game)
	_add("Settings", func(): _show(_page))
	_add("Quit", _quit_game)
	(_menu.get_children().filter(func(c): return c is Button)[0] as Button).grab_focus.call_deferred()
	_page = _side(Settings.page(Callable()))
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	box.add_child(Style.label("Begin again?", 24))
	var t := Style.rich(17)
	t.fit_content = true
	t.custom_minimum_size.x = 440
	t.text = "The journey you have saved stays until the new one is first saved. After that it is gone."
	box.add_child(t)
	box.add_child(Style.button("Begin a new journey", _start_game, 18))
	box.add_child(Style.button("Keep the one I have", func(): _show(null), 18))
	_confirm = _side(box)

## Near things move a little more than far ones when the mouse does.
func _process(delta: float) -> void:
	var sz := get_viewport_rect().size
	var to := (get_local_mouse_position() / sz - Vector2(0.5, 0.5)).clamp(Vector2(-0.5, -0.5), Vector2(0.5, 0.5))
	_lean = _lean.lerp(to if not Settings.get_("reduced_shake") else Vector2.ZERO, 1.0 - exp(-delta * 2.0))
	_view.set_shader_parameter("lean", _lean)
	_view.set_shader_parameter("aspect", sz.x / sz.y)

func _where() -> String:
	var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(GameState.save_path())) if FileAccess.file_exists(GameState.save_path()) else null
	if not j is Dictionary:
		return ""
	var s := int(j.get("play_time", 0))
	return "%s,  %d h %02d min" % [String((j.get("checkpoint", {}) as Dictionary).get("label", "The Broken Approach")), s / 3600, s / 60 % 60]

func _side(c: Control) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Style.panel(0.9, 28.0))
	p.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	p.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	p.grow_vertical = Control.GROW_DIRECTION_BOTH
	p.offset_right = -70
	p.offset_left = -70
	p.add_child(c)
	p.visible = false
	add_child(p)
	return p

func _show(p: Control) -> void:
	for q in [_page, _confirm]:
		q.visible = q == p and not q.visible

func _add(caption: String, cb: Callable) -> void:
	var b := Style.button(caption, cb, 23, 330)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_menu.add_child(b)

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		_show(null)

func _ask_new() -> void:
	_show(_confirm)

func _start_game() -> void:
	# A new journey starts from clean state; the previous save stays on disk (with its .bak)
	# until the first save of the new game overwrites it.
	GameState.reset_progress()
	GameState.continue_requested = false
	get_tree().change_scene_to_file(GAME_SCENE)

func _continue_game() -> void:
	GameState.continue_requested = true
	get_tree().change_scene_to_file(GAME_SCENE)

func _quit_game() -> void:
	get_tree().quit()
