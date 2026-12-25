extends RefCounted
## What the player chose: volume, mouse, reading. Saved in user://settings.cfg, apart from the save game.

const CFG := "user://settings.cfg"
const DEFAULTS := {"Master": 1.0, "mouse": 1.0, "invert_y": false, "reduced_shake": false, "text_speed": 1.0, "text_size": 1.0, "hints": true}
const Style := preload("res://scripts/ui/ui_style.gd")
const GoldenLook := preload("res://scripts/visual/golden_look.gd")

static var v := {}

static func ready_() -> void:
	if v.is_empty():
		v = DEFAULTS.duplicate()
		var c := ConfigFile.new()
		if c.load(CFG) == OK:
			for k in DEFAULTS:
				v[k] = c.get_value("settings", k, DEFAULTS[k])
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

## The settings page, used by the title screen and the pause menu.
static func page(on_quality: Callable) -> Control:
	ready_()
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 7)
	for sect in [["SOUND", [["Volume", "Master", 0.0, 1.0]]],
			["CAMERA", [["Mouse speed", "mouse", 0.3, 2.5], ["Invert up and down", "invert_y"], ["Reduced shake and impact zoom", "reduced_shake"]]],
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
				b.toggled.connect(func(on): set_(k, on))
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
