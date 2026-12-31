extends "res://tools/combat/combat_suite.gd"
## Any boss, straight away, played by hand. Uses a save slot of its own: the player's game is never touched.
##   godot --path . res://tools/combat/practice.tscn [-- --boss=sentinel|gate|oath|ilyra|monarch|warden|tyrant|sovereign]
## 1 to 8 picks a boss, F9 comes back here at any time.

const LIST := [["sentinel", "The Sentinel"], ["gate", "The Gate-Breaker"], ["oath", "The Oath-Broken"], ["ilyra", "Guardian Ilyra"], ["monarch", "The Rootbound Monarch"], ["warden", "The Astral Warden"], ["tyrant", "The Ashen Tyrant"], ["sovereign", "The Drowned Sovereign"]]
static var again := ""         # the last one fought: Enter fights it again

var menu: CanvasLayer
var chosen := ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameState.use_save_slot("boss_practice")
	GameState.reset_progress()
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
	_line(box, "CHOOSE A FIGHT", 34, Color("#e8c07a"))
	for i in LIST.size():
		var b := Button.new()
		b.text = "%d    %s" % [i + 1, LIST[i][1]]
		b.flat = true
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 24)
		b.pressed.connect(_pick.bind(String(LIST[i][0])))
		box.add_child(b)
	_line(box, "F9 in a fight: back to this list" + ("        Enter: the same again" if again != "" else ""), 16, Color("#9a9288"))
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--boss=") and again == "":
			_pick(x.trim_prefix("--boss="))

func _line(to: Node, text: String, size: int, c: Color) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", c)
	to.add_child(l)

func _input(e: InputEvent) -> void:
	if not (e is InputEventKey and e.pressed and not e.echo):
		return
	if e.keycode == KEY_F9 and chosen != "" and game != null:
		get_viewport().set_input_as_handled()
		get_tree().paused = false
		Engine.time_scale = 1.0
		get_tree().reload_current_scene()
	elif chosen == "" and e.keycode >= KEY_1 and e.keycode < KEY_1 + LIST.size():
		_pick(String(LIST[e.keycode - KEY_1][0]))
	elif chosen == "" and again != "" and e.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		_pick(again)

func _pick(id: String) -> void:
	if chosen != "" or not LIST.any(func(l): return l[0] == id):
		return
	chosen = id
	again = id
	_line(menu.get_child(1), "Loading...", 20, Color("#e8c07a"))
	await get_tree().process_frame
	await get_tree().process_frame
	if id != "sentinel":
		GameState.set_flag("boss.sentinel.defeated")
	for s in load("res://scripts/combat/skills.gd").data()["skills"]:
		GameState.set_flag("tech." + String(s["id"]))
	GameState.set_flag("skills.tree")
	if id == "warden":
		for f in ["dragon.crown_met", "puzzle.a_crown.solved", "boss.monarch.defeated", "boss.monarch.choice_made"]:
			GameState.set_flag(f)
	game = (load(GAME_SCENE) as PackedScene).instantiate()
	add_child(game)
	move_child(game, 0)
	await _wait(1.2)
	GameState.add_item("consumable.ember_draught", 3)
	match id:
		"sentinel":
			place(Vector2(1.0, 6.0), 0.0)
			await _wait(0.3)
			if game.current_encounter != "sentinel":
				game.start_encounter("sentinel")
		"gate":
			place(Vector2(-40.5, -2), PI * 0.5)
		"oath":
			game._place_player(Vector3(-30.5, -20.9, 15.0), 0.7)
		"ilyra":
			game._place_player(Vector3(0, -22.8, 5.0), 0.0)
			await _wait(0.4)
			if game.current_encounter != "ilyra":
				game.start_encounter("ilyra")
		"monarch":
			game._place_player(Vector3(-440.0, -23.0, -21.0), 0.0)
		"tyrant", "sovereign":
			GameState.set_flag("ability.ember_edge")
			GameState.set_flag("varynth.forged")
			var at_ := Vector3(0, 37.0, 1160.0) if id == "tyrant" else Vector3(0, 14.6, 1920.0)
			game.open_far_at(at_)
			game._place_player(at_, PI)
			await _wait(0.6)
			if game.current_encounter == "" and not (game.story != null and game.story.before(id)):
				game.start_encounter(id)
		"warden":
			game._place_player(Vector3(552, 129.3, -10), -PI * 0.5)
			await _wait(0.8)
			var its := _find_it(game, "warden:call")
			if not its.is_empty():
				its[0].on_use.call(game)
	game.open_eyes(0.15)
	menu.queue_free()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	say("practice: %s, encounter '%s'" % [id, game.current_encounter])
	if OS.get_cmdline_user_args().has("--check"):
		for i in 240:
			if game.current_encounter == "":
				var to: Vector3 = {"gate": Vector3(-48, 0, -2), "oath": Vector3(-38, 0, 5), "monarch": Vector3(-440, 0, -40)}.get(id, kpos())
				move_dir(to - kpos())
			await get_tree().physics_frame
		release_all()
		say("practice CHECK %s: encounter '%s', slot %s" % [id, game.current_encounter, GameState.save_path()])
		get_tree().quit()
