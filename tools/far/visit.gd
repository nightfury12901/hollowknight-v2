extends Node
## Starts a new kingdom from its first step, played by hand. Uses save slots of its own: the player's game is never touched.
##   godot --path . res://tools/far/visit.tscn [-- --land=ashen|drowned [--on]]      --on: carry on where you left it

const LIST := [["ashen", false, "Ashen Reach, from the beginning"], ["drowned", false, "The Drowned Kingdom, from the beginning"],
	["ashen", true, "Ashen Reach, carry on"], ["drowned", true, "The Drowned Kingdom, carry on"]]
var menu: CanvasLayer

func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	menu = CanvasLayer.new()
	menu.layer = 90
	add_child(menu)
	var back := ColorRect.new()
	back.color = Color("#0c0b0d")
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu.add_child(back)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.add_theme_constant_override("separation", 10)
	menu.add_child(box)
	for i in LIST.size():
		var b := Button.new()
		b.text = "%d    %s" % [i + 1, LIST[i][2]]
		b.flat = true
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 24)
		b.pressed.connect(func(): _go(LIST[i][0], LIST[i][1]))
		box.add_child(b)
	var args := OS.get_cmdline_user_args()
	for x in args:
		if x.begins_with("--land="):
			_go.call_deferred(x.trim_prefix("--land="), args.has("--on"))

func _input(e: InputEvent) -> void:
	if menu != null and e is InputEventKey and e.pressed and e.keycode >= KEY_1 and e.keycode < KEY_1 + LIST.size():
		_go(LIST[e.keycode - KEY_1][0], LIST[e.keycode - KEY_1][1])

func _go(land: String, on_: bool) -> void:
	if menu == null:
		return
	menu.queue_free()
	menu = null
	GameState.use_save_slot("visit_" + land)
	if not (on_ and GameState.load_game()):
		GameState.reset_progress()
		var done := ["boss.sentinel.defeated", "region.sanctuary.complete", "boss.monarch.defeated", "boss.monarch.choice_made", "boss.warden.defeated"]
		if land == "drowned":
			done += ["boss.tyrant.defeated", "boss.tyrant.choice_made", "forge.1", "forge.2", "forge.3", "varynth.forged", "ability.ember_edge"]
		for f in done:
			GameState.set_flag(f)
		GameState.checkpoint = {"pos": [0.0, 36.0, 712.0] if land == "ashen" else [0.0, 26.0, 1512.0], "yaw": PI, "label": "far"}
		GameState.save_game()
	GameState.continue_requested = true
	get_tree().change_scene_to_file("res://scenes/visual_prototype/hollow_crown_pixel_ascii.tscn")
