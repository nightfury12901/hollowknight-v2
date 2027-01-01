extends RefCounted
## What the player chose: volume, mouse, reading. Saved in user://settings.cfg, apart from the save game.

const CFG := "user://settings.cfg"
const DEFAULTS := {"Master": 1.0, "Score": 0.7, "mouse": 1.0, "invert_y": false, "reduced_shake": false, "lock_bosses": true, "boss_level": 1, "text_speed": 1.0, "text_size": 1.0, "hints": true, "blood": true, "damage_numbers": false, "press_marks": true, "lessons": true, "fullscreen": true}
const Style := preload("res://scripts/ui/ui_style.gd")
const GoldenLook := preload("res://scripts/visual/golden_look.gd")

static var v := {}

## How hard the bosses are. Hard is the fight as it was built; the others change only what a blow costs, on either side,
## and how long a boss waits between its strings. Nothing a boss does is taken away.
const BOSS_LEVELS := [{"name": "Story", "taken": 0.32, "dealt": 1.9, "pace": 0.45, "parry": 2.0}, {"name": "Balanced", "taken": 0.5, "dealt": 1.45, "pace": 0.6, "parry": 1.6}, {"name": "Hard", "taken": 1.0, "dealt": 1.0, "pace": 1.0, "parry": 0.0}]
static func boss(k: String) -> float:
	var i := int(get_("boss_level"))
	for a in OS.get_cmdline_user_args():      # tests: --boss-level=2
		if a.begins_with("--boss-level="):
			i = int(a.trim_prefix("--boss-level="))
	return float(BOSS_LEVELS[clampi(i, 0, 2)][k])

static func ready_() -> void:
	if v.is_empty():
		v = DEFAULTS.duplicate()
		var c := ConfigFile.new()
		if c.load(CFG) == OK:
			for k in DEFAULTS:
				v[k] = c.get_value("settings", k, DEFAULTS[k])
		if OS.has_feature("template") and bool(v["fullscreen"]):      # the finished game; from the editor it stays in its window
			screen(true)
	_levels()

static func get_(k: String) -> Variant:
	if v.is_empty():
		ready_()
	return v[k]

static func set_(k: String, x: Variant) -> void:
	v[k] = x
	var c := ConfigFile.new()
	for q in v:
		c.set_value("settings", q, v[q])
	c.save(CFG)
	_levels()

static func _levels() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(float(v["Master"]), 0.0001)))
	AudioServer.set_bus_mute(0, float(v["Master"]) <= 0.001)
	var m := AudioServer.get_bus_index("Score")      # made by scripts/audio/score.gd
	if m >= 0:
		AudioServer.set_bus_volume_db(m, linear_to_db(maxf(float(v["Score"]) * 0.55, 0.0001)))
		AudioServer.set_bus_mute(m, float(v["Score"]) <= 0.001)

static func screen(full: bool) -> void:
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if full else DisplayServer.WINDOW_MODE_WINDOWED)

static func levels() -> void: _levels()

## The settings page, used by the title screen and the pause menu.
static func page(on_quality: Callable) -> Control:
	ready_()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 7)
	for sect in [["SOUND", [["Volume", "Master", 0.0, 1.0], ["Music", "Score", 0.0, 1.0]]],
			["CAMERA", [["Mouse speed", "mouse", 0.3, 2.5], ["Invert up and down", "invert_y"], ["Reduced shake and impact zoom", "reduced_shake"], ["Lock onto bosses by itself", "lock_bosses"]]],
			["SCREEN", [["Full screen", "fullscreen"]]],
			["COMBAT", [["Show the key for each blow", "press_marks"], ["Teach abilities as they come", "lessons"], ["Blood", "blood"], ["Damage numbers", "damage_numbers"]]],
			["READING", [["Text speed", "text_speed", 0.5, 4.0], ["Text size", "text_size", 0.9, 1.4], ["Offer puzzle hints in the journal", "hints"]]]]:
		col.add_child(Style.label(sect[0], 14, Style.GOLD))
		for e in sect[1]:
			var row := HBoxContainer.new()
			var l := Style.label(e[0], 15)
			l.custom_minimum_size.x = 270
			row.add_child(l)
			var k: String = e[1]
			if e.size() == 2:
				var b := CheckButton.new()
				b.button_pressed = bool(v[k])
				b.toggled.connect(func(on):
					set_(k, on)
					if k == "fullscreen":
						screen(on))
				row.add_child(b)
			else:
				var s := HSlider.new()
				s.min_value = e[2]
				s.max_value = e[3]
				s.step = 0.05
				s.value = float(v[k])
				s.custom_minimum_size = Vector2(220, 24)
				s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				var n := Style.label("%d%%" % roundi(s.value * 100.0), 14, Style.MUTED)
				n.custom_minimum_size.x = 52
				n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
				s.value_changed.connect(func(x):
					set_(k, x)
					n.text = "%d%%" % roundi(x * 100.0))
				row.add_child(s)
				row.add_child(n)
			col.add_child(row)
	var said := func() -> String: return "Boss fights:  " + String(BOSS_LEVELS[clampi(int(get_("boss_level")), 0, 2)]["name"])
	var lv := Style.button(said.call(), func(): pass, 15)
	lv.name = "BossLevel"
	lv.alignment = HORIZONTAL_ALIGNMENT_LEFT
	lv.pressed.connect(func():
		set_("boss_level", (int(get_("boss_level")) + 1) % 3)
		lv.text = said.call())
	col.add_child(lv)
	col.add_child(Style.label("PICTURE", 14, Style.GOLD))
	var cap := func() -> String: return "Graphics:  " + String(GoldenLook.LEVELS[GoldenLook.level()])
	var g := Style.button(cap.call(), func(): pass, 15)
	g.name = "Graphics"
	g.alignment = HORIZONTAL_ALIGNMENT_LEFT
	g.pressed.connect(func():
		GoldenLook.set_level(GoldenLook.level() + 1)
		g.text = cap.call()
		if on_quality.is_valid():
			on_quality.call())
	col.add_child(g)
	return col
