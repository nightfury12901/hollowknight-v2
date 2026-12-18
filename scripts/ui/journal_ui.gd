extends Control
## Journal (J): quests with their stages and notes, carried items, and discovered records.
## Also hosts the reading panel used by inscriptions and records.

signal closed

var tab := 0
var active := false
var reading := false

var _root: PanelContainer
var _tabs_label: Label
var _list: ItemList
var _body: RichTextLabel
var _entries: Array = []
var _read_panel: PanelContainer
var _read_title: Label
var _read_text: RichTextLabel

const TAB_NAMES := ["QUESTS", "ITEMS", "RECORDS"]

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_root = _panel(Vector2(980.0, 560.0))
	add_child(_root)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	_root.add_child(col)
	var title := Label.new()
	title.text = "KAEL'S JOURNAL"
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", Color("#e4d9e9"))
	col.add_child(title)
	_tabs_label = Label.new()
	_tabs_label.add_theme_font_size_override("font_size", 13)
	col.add_child(_tabs_label)
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 14)
	col.add_child(row)
	_list = ItemList.new()
	_list.custom_minimum_size = Vector2(330.0, 420.0)
	_list.add_theme_font_size_override("font_size", 13)
	_list.item_selected.connect(_on_select)
	row.add_child(_list)
	_body = RichTextLabel.new()
	_body.bbcode_enabled = true
	_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body.add_theme_font_size_override("normal_font_size", 14)
	_body.add_theme_color_override("default_color", Color("#d8d0dc"))
	row.add_child(_body)
	var hint := Label.new()
	hint.text = "TAB / Q / E switch section   W / S or click select   J or ESC close"
	hint.add_theme_font_size_override("font_size", 11)
	hint.add_theme_color_override("font_color", Color("#8a7d96"))
	col.add_child(hint)

	_read_panel = _panel(Vector2(720.0, 420.0))
	_read_panel.visible = false
	add_child(_read_panel)
	var rc := VBoxContainer.new()
	rc.add_theme_constant_override("separation", 12)
	_read_panel.add_child(rc)
	_read_title = Label.new()
	_read_title.add_theme_font_size_override("font_size", 19)
	_read_title.add_theme_color_override("font_color", Color("#ffd9a0"))
	rc.add_child(_read_title)
	_read_text = RichTextLabel.new()
	_read_text.bbcode_enabled = true
	_read_text.custom_minimum_size = Vector2(680.0, 300.0)
	_read_text.add_theme_font_size_override("normal_font_size", 15)
	_read_text.add_theme_color_override("default_color", Color("#e2dacb"))
	rc.add_child(_read_text)
	var rh := Label.new()
	rh.text = "F / ESC close   (kept in your journal under RECORDS)"
	rh.add_theme_font_size_override("font_size", 11)
	rh.add_theme_color_override("font_color", Color("#8a7d96"))
	rc.add_child(rh)

func _panel(sz: Vector2) -> PanelContainer:
	var p := PanelContainer.new()
	p.anchor_left = 0.5
	p.anchor_right = 0.5
	p.anchor_top = 0.5
	p.anchor_bottom = 0.5
	p.offset_left = -sz.x * 0.5
	p.offset_right = sz.x * 0.5
	p.offset_top = -sz.y * 0.5
	p.offset_bottom = sz.y * 0.5
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.045, 0.035, 0.06, 0.95)
	style.border_color = Color("#735783")
	style.set_border_width_all(1)
	style.set_corner_radius_all(5)
	style.set_content_margin_all(22.0)
	p.add_theme_stylebox_override("panel", style)
	return p

# --- Journal ---------------------------------------------------------------------------------
func open_journal() -> void:
	active = true
	visible = true
	_root.visible = true
	_read_panel.visible = false
	_refresh()

func close() -> void:
	active = false
	reading = false
	visible = false
	closed.emit()

func _refresh() -> void:
	var t := ""
	for i in range(TAB_NAMES.size()):
		t += ("[ " + TAB_NAMES[i] + " ]" if i == tab else "  " + TAB_NAMES[i] + "  ") + "    "
	_tabs_label.text = t
	_list.clear()
	_entries.clear()
	match tab:
		0:
			var ids: Array = []
			for qid in ContentDB.quests:
				if GameState.quests.has(qid):
					ids.append(qid)
			ids.sort_custom(func(a, b): return _quest_sort(a) < _quest_sort(b))
			for qid in ids:
				var def: Dictionary = ContentDB.quests[qid]
				var done: bool = Quests.status(qid) == "complete"
				var mark := "✓ " if done else ("◆ " if String(def.get("type", "")) == "main" else "◇ ")
				_list.add_item(mark + String(def.get("title", qid)))
				_entries.append(qid)
		1:
			for item_id in GameState.inventory:
				_list.add_item(ContentDB.item_name(item_id) + ("  x" + str(GameState.item_count(item_id)) if GameState.item_count(item_id) > 1 else ""))
				_entries.append(item_id)
		2:
			for entry_id in GameState.journal:
				if String(entry_id).begins_with("lore:"):
					var lid := String(entry_id).substr(5)
					_list.add_item(String(ContentDB.lore_entry(lid).get("title", lid)))
					_entries.append(lid)
	_body.text = "[color=#8a7d96]Nothing here yet.[/color]" if _entries.is_empty() else ""
	if not _entries.is_empty():
		_list.select(0)
		_on_select(0)

func _quest_sort(qid: String) -> String:
	var def: Dictionary = ContentDB.quests[qid]
	var done := "1" if Quests.status(qid) == "complete" else "0"
	var main := "0" if String(def.get("type", "")) == "main" else "1"
	return done + main + qid

func _on_select(index: int) -> void:
	if index < 0 or index >= _entries.size():
		return
	var id: String = _entries[index]
	match tab:
		0:
			_body.text = _quest_text(id)
		1:
			var it := ContentDB.item(id)
			_body.text = "[b]" + String(it.get("name", id)) + "[/b]\n[color=#9a8faa]" + String(it.get("category", "")).to_upper() + "[/color]\n\n" + String(it.get("description", ""))
		2:
			var e := ContentDB.lore_entry(id)
			_body.text = "[b]" + String(e.get("title", id)) + "[/b]\n[color=#9a8faa]" + String(e.get("place", "")) + "[/color]\n\n" + String(e.get("text", ""))

func _quest_text(qid: String) -> String:
	var def: Dictionary = ContentDB.quests[qid]
	var stages: Array = def.get("stages", [])
	var cur := Quests.stage_index(qid)
	var done := Quests.status(qid) == "complete"
	var s := "[b]" + String(def.get("title", qid)) + "[/b]   [color=#9a8faa]" + ("MAIN" if String(def.get("type", "")) == "main" else "OPTIONAL") + "[/color]\n\n"
	s += String(def.get("summary", "")) + "\n\n"
	for i in range(stages.size()):
		if i > cur and not done:
			break
		var st: Dictionary = stages[i]
		var finished := done or i < cur
		s += ("[color=#7f8f7f]✓ " if finished else "[color=#ffd9a0]◆ ") + String(st.get("text", "")) + "[/color]\n"
		if st.has("journal") and (finished or i == cur):
			s += "   [color=#b8aec4][i]" + String(st["journal"]) + "[/i][/color]\n"
	if done:
		s += "\n[color=#9fd8a0]Completed.[/color]"
	return s

# --- Reading panel ---------------------------------------------------------------------------
func show_record(lore_id: String) -> void:
	var e := ContentDB.lore_entry(lore_id)
	_read_title.text = String(e.get("title", lore_id))
	var place := String(e.get("place", ""))
	_read_text.text = ("[color=#9a8faa]" + place + "[/color]\n\n" if not place.is_empty() else "") + String(e.get("text", ""))
	active = true
	reading = true
	visible = true
	_root.visible = false
	_read_panel.visible = true

func handle_input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if reading:
		if event.keycode in [KEY_F, KEY_ESCAPE, KEY_SPACE, KEY_ENTER]:
			close()
		return
	match event.keycode:
		KEY_J, KEY_ESCAPE:
			close()
		KEY_TAB, KEY_E:
			tab = (tab + 1) % TAB_NAMES.size()
			_refresh()
		KEY_Q:
			tab = posmod(tab - 1, TAB_NAMES.size())
			_refresh()
		KEY_S, KEY_DOWN:
			_move(1)
		KEY_W, KEY_UP:
			_move(-1)

func _move(d: int) -> void:
	if _entries.is_empty():
		return
	var sel := _list.get_selected_items()
	var i := (sel[0] if sel.size() > 0 else 0) + d
	i = clampi(i, 0, _entries.size() - 1)
	_list.select(i)
	_on_select(i)
