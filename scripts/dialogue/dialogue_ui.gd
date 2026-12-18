extends Control
## Conversation runner + panel. Dialogue data (data/sanctuary/dialogue.json):
##   "<npc_id>": {"speaker": "...", "entries": [{"if": cond, "node": "id"}, ...], "nodes": {
##       "id": {"lines": [["Speaker", "text"], ...], "actions": [...], "choices": [{"text": "...",
##              "next": "id", "if": cond, "actions": [...]}], "next": "id"}}}
## Conditions use ContentDB.check. Actions: set_flag, give_item [id, n], take_item [id, n],
## start_quest, corruption (float), xp (int), call (game method name, optional "args").
## Lines may contain {corruption} which is replaced with Kael's current Corruption.

signal finished(npc_id: String)

const SPEAKER_COLORS := {
	"Kael": Color("#a9c8ff"),
	"Guardian Ilyra": Color("#ffd27a"),
	"Ilyra": Color("#ffd27a"),
	"Joric Fen": Color("#e0b48a"),
	"Joric": Color("#e0b48a"),
	"Varynth": Color("#cfd8e8"),
	"The Fragment": Color("#c07cff"),
}

var game: Node
var npc_id := ""
var data: Dictionary = {}
var lines: Array = []
var line_index := 0
var node: Dictionary = {}
var choices: Array = []
var visible_chars := 0.0
var active := false

var _panel: PanelContainer
var _name: Label
var _text: RichTextLabel
var _choices_box: VBoxContainer
var _hint: Label

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_panel = PanelContainer.new()
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_top = 1.0
	_panel.anchor_bottom = 1.0
	# Compact subtitle-style box hugging the bottom edge; it grows upward to fit its text instead
	# of reserving a fixed 210 px slab over the scene.
	_panel.offset_left = -370.0
	_panel.offset_right = 370.0
	_panel.offset_top = -14.0
	_panel.offset_bottom = -14.0
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.035, 0.05, 0.78)
	style.border_color = Color("#735783")
	style.border_width_top = 1
	style.set_corner_radius_all(3)
	style.content_margin_left = 16.0
	style.content_margin_right = 16.0
	style.content_margin_top = 10.0
	style.content_margin_bottom = 8.0
	_panel.add_theme_stylebox_override("panel", style)
	add_child(_panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	_panel.add_child(col)
	_name = Label.new()
	_name.add_theme_font_size_override("font_size", 14)
	col.add_child(_name)
	_text = RichTextLabel.new()
	_text.bbcode_enabled = true
	_text.fit_content = true
	_text.scroll_active = false
	_text.custom_minimum_size = Vector2(700.0, 36.0)
	_text.add_theme_font_size_override("normal_font_size", 15)
	_text.add_theme_color_override("default_color", Color("#e4dce8"))
	col.add_child(_text)
	_choices_box = VBoxContainer.new()
	_choices_box.add_theme_constant_override("separation", 4)
	col.add_child(_choices_box)
	_hint = Label.new()
	_hint.add_theme_font_size_override("font_size", 11)
	_hint.add_theme_color_override("font_color", Color("#8a7d96"))
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	col.add_child(_hint)

func start(id: String) -> bool:
	data = ContentDB.dialogue.get(id, {})
	if data.is_empty():
		push_warning("No dialogue for " + id)
		return false
	npc_id = id
	var start_node := ""
	for entry in data.get("entries", []):
		if ContentDB.check(entry.get("if", {})):
			start_node = String(entry.get("node", ""))
			break
	if start_node.is_empty():
		return false
	active = true
	visible = true
	var st := GameState.npc(npc_id)
	st["talks"] = int(st.get("talks", 0)) + 1
	_enter(start_node)
	return true

func _enter(node_id: String) -> void:
	node = data.get("nodes", {}).get(node_id, {})
	if node.is_empty():
		_end()
		return
	GameState.set_flag("dlg." + npc_id + "." + node_id)
	_run_actions(node.get("actions", []))
	lines = node.get("lines", [])
	line_index = 0
	if lines.is_empty():
		_after_lines()
	else:
		_show_line()

func _show_line() -> void:
	_clear_choices()
	var l: Array = lines[line_index]
	var speaker := String(l[0])
	_name.text = speaker.to_upper()
	_name.add_theme_color_override("font_color", SPEAKER_COLORS.get(speaker, Color("#c4b8d7")))
	var t := String(l[1]).replace("{corruption}", str(roundi(GameState.corruption)))
	if speaker == "The Fragment":
		t = "[i]" + t + "[/i]"
	_text.text = t
	_text.visible_ratio = 0.0
	visible_chars = 0.0
	_hint.text = "F / SPACE  continue"

func _after_lines() -> void:
	choices = []
	for c in node.get("choices", []):
		if ContentDB.check(c.get("if", {})):
			choices.append(c)
	if choices.is_empty():
		var nxt: Variant = node.get("next", null)
		if nxt == null or String(nxt).is_empty():
			_end()
		else:
			_enter(String(nxt))
		return
	var i := 1
	for c in choices:
		var b := Button.new()
		b.text = str(i) + ".  " + String(c.get("text", ""))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 13)
		var idx := i - 1
		b.pressed.connect(func(): _choose(idx))
		_choices_box.add_child(b)
		i += 1
	_hint.text = "1-" + str(choices.size()) + " or click to choose"

func _clear_choices() -> void:
	for c in _choices_box.get_children():
		_choices_box.remove_child(c)
		c.queue_free()

func _choose(index: int) -> void:
	if index < 0 or index >= choices.size():
		return
	var c: Dictionary = choices[index]
	GameState.set_flag("dlg." + npc_id + ".choice." + String(c.get("id", c.get("next", str(index)))))
	_run_actions(c.get("actions", []))
	choices = []
	_clear_choices()
	var nxt: Variant = c.get("next", null)
	if nxt == null or String(nxt).is_empty():
		_end()
	else:
		_enter(String(nxt))

func advance() -> void:
	if not active:
		return
	if _choices_box.get_child_count() > 0:
		return
	if _text.visible_ratio < 1.0:
		_text.visible_ratio = 1.0
		return
	line_index += 1
	if line_index < lines.size():
		_show_line()
	else:
		_after_lines()

func handle_input(event: InputEvent) -> void:
	if not active:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_F, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER:
				advance()
			KEY_1, KEY_2, KEY_3, KEY_4:
				_choose(int(event.keycode - KEY_1))
			KEY_ESCAPE:
				# Leaving mid-conversation is allowed only when no choice is pending.
				if _choices_box.get_child_count() == 0:
					_end()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if _choices_box.get_child_count() == 0:
			advance()

func _process(delta: float) -> void:
	if active and _text.visible_ratio < 1.0:
		var total := maxi(1, _text.get_total_character_count())
		visible_chars += delta * 55.0
		_text.visible_ratio = minf(1.0, visible_chars / float(total))

func _run_actions(actions: Array) -> void:
	for a in actions:
		if not (a is Dictionary):
			continue
		for key in a:
			var v: Variant = a[key]
			match String(key):
				"set_flag":
					GameState.set_flag(String(v))
				"give_item":
					GameState.add_item(String(v[0]), int(v[1]) if v.size() > 1 else 1)
					if game != null and game.has_method("announce_item"):
						game.announce_item(String(v[0]), int(v[1]) if v.size() > 1 else 1)
				"take_item":
					GameState.remove_item(String(v[0]), int(v[1]) if v.size() > 1 else 1)
				"start_quest":
					Quests.start(String(v))
				"corruption":
					GameState.add_corruption(float(v))
				"xp":
					if game != null and game.has_method("grant_xp"):
						game.grant_xp(int(v), npc_id)
				"call":
					if game != null and game.has_method(String(v)):
						game.call_deferred(String(v))
				"args":
					pass
				_:
					push_warning("Unknown dialogue action " + String(key))

func _end() -> void:
	active = false
	visible = false
	_clear_choices()
	finished.emit(npc_id)
