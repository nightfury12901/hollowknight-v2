extends Control
## The skill tree (K): three branches from data/combat/skills.json. Click a skill to read it, click
## Learn to take it.

signal closed

const Style := preload("res://scripts/ui/ui_style.gd")
const Skills := preload("res://scripts/combat/skills.gd")

var game
var active := false
var sel := "riposte"
var _root: PanelContainer
var _points: Label
var _title: Label
var _keys: Label
var _text: RichTextLabel
var _learn: Button
var _nodes := {}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.5)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var mid := CenterContainer.new()
	mid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(mid)
	_root = PanelContainer.new()
	_root.custom_minimum_size = Vector2(1080, 600)
	_root.add_theme_stylebox_override("panel", Style.panel())
	mid.add_child(_root)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	_root.add_child(col)
	var head := HBoxContainer.new()
	col.add_child(head)
	head.add_child(Style.label("WHAT KAEL HAS LEARNED", 24))
	_points = Style.label("", 16, Style.GOLD)
	_points.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_points.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	head.add_child(_points)
	col.add_child(Style.rule())
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 26)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(row)
	for b in Skills.data()["branches"]:
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 10)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(v)
		v.add_child(Style.label(String(b[1]), 18, Style.GOLD))
		v.add_child(Style.label(String(b[2]), 13, Style.MUTED))
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 10)
		grid.add_theme_constant_override("v_separation", 20)
		v.add_child(grid)
		var list: Array = Skills.data()["skills"].filter(func(s): return s["branch"] == b[0])
		list.sort_custom(func(p, q): return p["row"] * 10 + p["col"] < q["row"] * 10 + q["col"])
		for s in list:
			var btn := Button.new()
			btn.custom_minimum_size = Vector2(152, 62)
			btn.focus_mode = Control.FOCUS_NONE
			btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			btn.add_theme_font_override("font", Style.HudScript.font())
			btn.add_theme_font_size_override("font_size", 16)
			btn.pressed.connect(_pick.bind(String(s["id"])))
			grid.add_child(btn)
			_nodes[String(s["id"])] = btn
	col.add_child(Style.rule())
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 20)
	col.add_child(foot)
	var d := VBoxContainer.new()
	d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(d)
	var th := HBoxContainer.new()
	th.add_theme_constant_override("separation", 16)
	d.add_child(th)
	_title = Style.label("", 20)
	th.add_child(_title)
	_keys = Style.label("", 15, Style.GOLD)
	th.add_child(_keys)
	_text = Style.rich(16)
	_text.custom_minimum_size = Vector2(700, 62)
	d.add_child(_text)
	_learn = Style.button("Learn", _take, 18, 170.0)
	_learn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(_learn)
	foot.add_child(Style.button("Close  [K]", close, 16, 120.0))

func open_skills() -> void:
	active = true
	visible = true
	refresh()

func close() -> void:
	if active:
		active = false
		visible = false
		closed.emit()

func handle_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ESCAPE, KEY_K]:
		close()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_ENTER, KEY_F]:
		_take()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		# The game takes every event before the interface sees it, so the page finds its own buttons.
		for b in find_children("*", "Button", true, false):
			if b.is_visible_in_tree() and not b.disabled and b.get_global_rect().has_point(event.position):
				b.pressed.emit()
				return

func _pick(id: String) -> void:
	sel = id
	refresh()

func _take() -> void:
	if Skills.learn(sel, int(game.level)):
		game.show_toast("LEARNED: " + Skills.name_of(sel).to_upper(), Color("#ffd27a"), 3.5)
		game._sync_stats_to_state()
	refresh()

func refresh() -> void:
	var lv := int(game.level)
	_points.text = "Level %d      %d point%s to spend" % [lv, Skills.points(lv), "" if Skills.points(lv) == 1 else "s"]
	for id in _nodes:
		var b: Button = _nodes[id]
		var own := Skills.owned(id)
		var can := Skills.can_learn(id, lv)
		b.text = Skills.name_of(id)
		for st in ["normal", "hover", "pressed"]:
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(0.24, 0.17, 0.08, 0.95) if own else Color(0.09, 0.08, 0.075, 0.95)
			sb.border_color = Color("#ffe6b0") if id == sel else Style.GOLD if own else Color("#8f7848") if can else Color("#3a332a")
			sb.set_border_width_all(2 if id == sel or own else 1)
			sb.set_content_margin_all(8)
			if st == "hover":
				sb.bg_color = sb.bg_color.lightened(0.08)
			b.add_theme_stylebox_override(st, sb)
		b.add_theme_color_override("font_color", Color("#ffe6b0") if own else Style.IVORY if can else Color("#8b8070"))
	var s: Dictionary = Skills.skill(sel)
	_title.text = String(s["name"])
	_keys.text = String(s["input"])
	var need: Array = Skills.unmet(sel)
	_text.text = String(s["text"]) + ("\n[color=#a89d89]Needs " + ", ".join(need.map(func(n): return Skills.name_of(n))) + " first.[/color]" if not need.is_empty() and not Skills.owned(sel) else "")
	_learn.visible = not Skills.owned(sel)
	_learn.disabled = not Skills.can_learn(sel, lv)
	_learn.text = "Learn  (%d)" % int(s["cost"])
