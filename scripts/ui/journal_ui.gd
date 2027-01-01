extends Control
## Journal (J): quests, people, places, codex, puzzle clues, records and belongings.
## Also hosts the reading panel used by inscriptions and records.

signal closed

const Style := preload("res://scripts/ui/ui_style.gd")
const Codex := preload("res://scripts/ui/codex.gd")
const Settings := preload("res://scripts/ui/user_settings.gd")
const TAB_NAMES := ["QUESTS", "CLUES", "PEOPLE", "PLACES", "CODEX", "RECORDS", "BELONGINGS", "THE LEDGER"]
const REGIONS := {"zone.sanct": "The Last Sanctuary", "zone.vareth": "Vareth", "zone.aetherion": "Aetherion", "zone.ashen": "Ashen Reach", "zone.drowned": "The Drowned Kingdom", "zone.frost": "The Frostbound Expanse", "zone.depths": "The Hollow Depths"}

var tab := 0
var active := false
var reading := false
var game

var _root: PanelContainer
var _tabs: HBoxContainer
var _list: ItemList
var _body: RichTextLabel
var _entries: Array = []
var _read_panel: PanelContainer
var _read_title: Label
var _read_text: RichTextLabel
var _count: Label
var _act: Button

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	_root = _panel(Vector2(1080.0, 610.0))
	add_child(_root)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	_root.add_child(col)
	var head := HBoxContainer.new()
	col.add_child(head)
	head.add_child(Style.label("KAEL'S JOURNAL", 24))
	_count = Style.label("", 14, Style.MUTED)
	_count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	head.add_child(_count)
	_tabs = HBoxContainer.new()
	_tabs.add_theme_constant_override("separation", 2)
	col.add_child(_tabs)
	for i in TAB_NAMES.size():
		var b := Style.button(TAB_NAMES[i], func(): _go(i), 14)
		b.focus_mode = Control.FOCUS_NONE
		_tabs.add_child(b)
	col.add_child(Style.rule())
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 24)
	col.add_child(row)
	_list = ItemList.new()
	_list.custom_minimum_size = Vector2(340.0, 420.0)
	_list.focus_mode = Control.FOCUS_NONE
	_list.add_theme_font_override("font", Style.HudScript.font())
	_list.add_theme_font_size_override("font_size", 16)
	_list.add_theme_color_override("font_color", Color("#c9beaa"))
	_list.add_theme_color_override("font_selected_color", Color("#ffe6b0"))
	_list.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	var sel := StyleBoxFlat.new()
	sel.bg_color = Color(1, 0.85, 0.55, 0.09)
	sel.border_color = Style.GOLD
	sel.border_width_left = 2
	_list.add_theme_stylebox_override("selected", sel)
	_list.add_theme_stylebox_override("selected_focus", sel)
	_list.add_theme_constant_override("v_separation", 8)
	_list.item_selected.connect(_on_select)
	row.add_child(_list)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(right)
	_body = Style.rich(17)
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(_body)
	_act = Style.button("", _use, 15)
	_act.focus_mode = Control.FOCUS_NONE
	_act.visible = false
	right.add_child(_act)
	col.add_child(Style.label("Q / E  section        W / S  entry        M  map        J / F  close", 13, Style.DIM))

	_read_panel = _panel(Vector2(760.0, 460.0))
	_read_panel.visible = false
	add_child(_read_panel)
	var rc := VBoxContainer.new()
	rc.add_theme_constant_override("separation", 12)
	_read_panel.add_child(rc)
	_read_title = Style.label("", 24, Color("#ffd9a0"))
	rc.add_child(_read_title)
	rc.add_child(Style.rule())
	_read_text = Style.rich(18)
	_read_text.custom_minimum_size = Vector2(700.0, 320.0)
	_read_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rc.add_child(_read_text)
	rc.add_child(Style.label("F  close        kept in your journal under Records", 13, Style.DIM))

func _panel(sz: Vector2) -> PanelContainer:
	var p := PanelContainer.new()
	p.set_anchors_preset(Control.PRESET_CENTER)
	p.offset_left = -sz.x * 0.5
	p.offset_right = sz.x * 0.5
	p.offset_top = -sz.y * 0.5
	p.offset_bottom = sz.y * 0.5
	p.add_theme_stylebox_override("panel", Style.panel(0.96, 26.0))
	return p

func open_journal(at := -1) -> void:
	if at >= 0:
		tab = at
	active = true
	reading = false
	visible = true
	_root.visible = true
	_read_panel.visible = false
	_refresh()

func close() -> void:
	active = false
	reading = false
	visible = false
	closed.emit()

func _go(i: int) -> void:
	tab = posmod(i, TAB_NAMES.size() if deaths() > 0 else LEDGER)
	_refresh()

## The ledger: a line for every time he has died, and the eleven that were there before. Nobody can read it yet.
const LEDGER := 7
const SMEAR := "shader_type canvas_item;
void fragment() {
	float a = 0.0;
	for (int i = -4; i <= 4; i++) for (int j = -1; j <= 1; j++) a += texture(TEXTURE, UV + vec2(float(i) * 1.5, float(j) * 1.3) * TEXTURE_PIXEL_SIZE).a;
	COLOR = vec4(COLOR.rgb, clamp(a / 27.0 * 1.15, 0.0, 1.0) * 0.8);
}"
var _smear: ShaderMaterial

static func deaths() -> int: return int(GameState.get_flag("story.deaths", 0))

func open_ledger() -> void:
	open_journal(LEDGER)

func _ledger_text() -> String:
	var f := FileAccess.open("res://data/story/ledger.json", FileAccess.READ)
	var d: Dictionary = JSON.parse_string(f.get_as_text()) if f != null else {}
	var all: Array = (d.get("before", []) as Array).duplicate()
	var each: Array = d.get("each", [])
	for i in deaths():
		all.append(each[i % each.size()] if not each.is_empty() else "")
	var out := ""
	var rng := RandomNumberGenerator.new()
	if GameState.has_flag("ledger.clear"):      # she has given it to him: it can be read now
		var k0 := maxi(0, all.size() - 16)
		for i in range(k0, all.size()):
			out += "%d.  %s\n\n" % [i + 1, all[i]]
		return out
	for l in all.slice(-16):      # written down, and past reading: the letters are there in the wrong places
		rng.seed = hash(l)
		for w in String(l).split(" "):
			for k in w.length():
				out += "aeounmrscitlhdy"[rng.randi() % 15]
			out += " "
		out += "\n\n"
	return out

func _add(id: String, label: String, dim := false) -> void:
	_entries.append(id)
	_list.add_item(label)
	if dim:
		_list.set_item_custom_fg_color(_list.item_count - 1, Style.DIM)

func _head(label: String) -> void:
	_entries.append("")
	var i := _list.add_item(label.to_upper(), null, false)
	_list.set_item_custom_fg_color(i, Style.GOLD)

## Entries grouped under small headings, in the order given by `order`.
func _grouped(ids: Array, group: Callable, label: Callable) -> void:
	var groups := {}
	for id in ids:
		var g: String = group.call(id)
		if not groups.has(g):
			groups[g] = []
		groups[g].append(id)
	for g in groups:
		_head(g)
		for id in groups[g]:
			_add(id, label.call(id))

func _refresh() -> void:
	for i in _tabs.get_child_count():
		(_tabs.get_child(i) as Button).add_theme_color_override("font_color", Style.GOLD if i == tab else Color("#9b907c"))
	_list.clear()
	_entries.clear()
	_count.text = ""
	(_tabs.get_child(LEDGER) as Button).visible = deaths() > 0
	_body.material = null
	_list.visible = tab != LEDGER
	if tab == LEDGER:
		if _smear == null:
			_smear = ShaderMaterial.new()
			_smear.shader = Shader.new()
			_smear.shader.code = SMEAR
		_act.visible = false
		_body.text = _ledger_text()
		_body.material = null if GameState.has_flag("ledger.clear") else _smear
		_count.text = "%d lines" % (11 + deaths())
		return
	match tab:
		0:
			var ids: Array = GameState.quests.keys().filter(func(q): return ContentDB.quests.has(q))
			ids.sort_custom(func(a, b): return _quest_sort(a) < _quest_sort(b))
			var last := ""
			for qid in ids:
				var def: Dictionary = ContentDB.quests[qid]
				var done: bool = Quests.status(qid) == "complete"
				var g := "Finished" if done else ("The road" if String(def.get("type", "")) == "main" else "Promises")
				if g != last:
					_head(g)
					last = g
				_add(qid, String(def.get("title", qid)), done)
			_count.text = "%d finished" % ids.filter(func(q): return Quests.status(q) == "complete").size()
		1:
			for id in Codex.known("clues"):
				_add(id, String(Codex.table("clues")[id]["title"]), ContentDB.check(Codex.table("clues")[id]["done"]))
		2, 3, 4:
			var kind: String = ["people", "places", "codex"][tab - 2]
			_grouped(Codex.known(kind), func(id): return String(Codex.table(kind)[id].get("group", "")), func(id): return String(Codex.table(kind)[id].get("title", id)))
		5:
			var lids: Array = []
			for entry_id in GameState.journal:
				if String(entry_id).begins_with("lore:") and ContentDB.lore.has(String(entry_id).substr(5)):
					lids.append(String(entry_id).substr(5))
			_grouped(lids, func(id): return String(ContentDB.lore_entry(id).get("place", "")), func(id): return String(ContentDB.lore_entry(id).get("title", id)))
			_count.text = "%d records" % lids.size()
		6:
			var names := {"relic": "Relics", "key": "Keys", "quest": "Carried for someone", "healing": "Supplies", "material": "Materials", "armor": "Worn", "varynth": "Varynth", "lore": "Papers"}
			var items: Array = GameState.inventory.keys()
			_grouped(items, func(id): return names.get(String(ContentDB.item(id).get("category", "")), "Other"), func(id): return ContentDB.item_name(id) + ("   ×%d" % GameState.item_count(id) if GameState.item_count(id) > 1 else ""))
	_act.visible = false
	_body.text = "[color=#8b8170][i]%s[/i][/color]" % ["Nothing asked of you yet.", "No puzzles found yet.", "You have met no one yet.", "The road is still ahead.", "Kael writes down what the world is made of here, as he learns it.", "No records yet.", "Your hands are empty.", ""][tab]
	for i in _entries.size():
		if _entries[i] != "":
			_list.select(i)
			_on_select(i)
			break

func _quest_sort(qid: String) -> String:
	var def: Dictionary = ContentDB.quests[qid]
	return ("1" if Quests.status(qid) == "complete" else "0") + ("0" if String(def.get("type", "")) == "main" else "1") + "%03d" % ContentDB.quests.keys().find(qid)

func _title(t: String, sub := "") -> String:
	return "[font_size=23][color=#f3e7cd]%s[/color][/font_size]\n[color=#a0957f]%s[/color]\n\n" % [t, sub]

func _on_select(index: int) -> void:
	if index < 0 or index >= _entries.size() or _entries[index] == "":
		return
	var id: String = _entries[index]
	_act.visible = false
	match tab:
		0:
			_body.text = _quest_text(id)
		1:
			_body.text = _clue_text(id)
		2, 3, 4:
			var kind: String = ["people", "places", "codex"][tab - 2]
			var c: Dictionary = Codex.table(kind)[id]
			_body.text = _title(String(c.get("title", id)), String(c.get("sub", c.get("group", "")))) + Codex.text(kind, id)
			if kind == "people" and GameState.npc_state.has(id):
				var log: Array = GameState.npc_state[id].get("log", [])
				if not log.is_empty():
					_body.text += "\n\n[color=#dcb566]What was said[/color]\n"
					for l in log.slice(-24):
						_body.text += "[color=#a0957f]%s[/color]  %s\n" % [l[0], l[1]]
		5:
			var e := ContentDB.lore_entry(id)
			_body.text = _title(String(e.get("title", id)), String(e.get("place", ""))) + String(e.get("text", ""))
		6:
			var it := ContentDB.item(id)
			_body.text = _title(String(it.get("name", id)), String(it.get("category", "")).capitalize()) + String(it.get("description", ""))
			if id == "consumable.ember_draught" and game != null:
				_act.text = "Drink one"
				_act.visible = true

func _use() -> void:
	if game != null:
		game.drink_draught()
		_refresh()

func _clue_text(id: String) -> String:
	var c: Dictionary = Codex.table("clues")[id]
	var s := _title(String(c["title"]), String(c.get("place", ""))) + String(c.get("text", ""))
	if ContentDB.check(c["done"]):
		return s + "\n\n[color=#a8c79a]%s[/color]" % String(c.get("after", "Solved."))
	for f in c.get("found", []):
		if ContentDB.check(f["if"]):
			s += "\n\n[color=#dcb566]Found[/color]  " + String(f["text"])
	if not bool(Settings.get_("hints")):
		return s
	var h: Array = Codex.hints(id)
	for i in h.size():
		s += "\n\n[color=#c9b48a]%s[/color]  %s" % [["A thought", "Thinking it through", "Plainly", "Exactly"][mini(i, 3)], h[i]]
	if h.size() < (c.get("hints", []) as Array).size():
		s += "\n\n[color=#8b8170][i]Kael will think of more if he stays with it.[/i][/color]"
	return s

func _quest_text(qid: String) -> String:
	var def: Dictionary = ContentDB.quests[qid]
	var stages: Array = def.get("stages", [])
	var cur := Quests.stage_index(qid)
	var done := Quests.status(qid) == "complete"
	var s := _title(String(def.get("title", qid)), {"main": "The road", "side": "A promise"}.get(String(def.get("type", "")), "A promise")) + String(def.get("summary", "")) + "\n\n"
	for i in range(stages.size()):
		if i > cur and not done:
			break
		var st: Dictionary = stages[i]
		var finished := done or i < cur
		s += ("[color=#8b8170]— " if finished else "[color=#ffd9a0]◆ ") + String(st.get("text", "")) + "[/color]\n"
		if st.has("journal"):
			s += "[indent][color=#b5aa96][i]" + String(st["journal"]) + "[/i][/color][/indent]\n"
	for o in def.get("outcomes", []):
		if ContentDB.check(o["if"]):
			s += "\n[color=#a8c79a]" + String(o["text"]) + "[/color]\n"
	if done and not def.has("outcomes"):
		s += "\n[color=#a8c79a]Done.[/color]"
	return s

# --- Reading panel ---------------------------------------------------------------------------
func show_record(lore_id: String) -> void:
	var e := ContentDB.lore_entry(lore_id)
	_read_title.text = String(e.get("title", lore_id))
	var place := String(e.get("place", ""))
	_read_text.add_theme_font_size_override("normal_font_size", roundi(18 * float(Settings.get_("text_size"))))
	_read_text.text = ("[color=#a0957f]" + place + "[/color]\n\n" if not place.is_empty() else "") + String(e.get("text", ""))
	active = true
	reading = true
	visible = true
	_root.visible = false
	_read_panel.visible = true

func handle_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if not (_read_panel if reading else _root).get_global_rect().has_point(event.position):
			close()      # a click beside the page puts it away
		return
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if reading:
		if event.keycode in [KEY_F, KEY_ESCAPE, KEY_SPACE, KEY_ENTER]:
			close()
		return
	match event.keycode:
		KEY_J, KEY_ESCAPE, KEY_F:
			close()
		KEY_M:
			close()
			if game != null:
				game.open_map()
		KEY_TAB, KEY_E, KEY_D, KEY_RIGHT:
			_go(tab + 1)
		KEY_Q, KEY_A, KEY_LEFT:
			_go(tab - 1)
		KEY_S, KEY_DOWN:
			_move(1)
		KEY_W, KEY_UP:
			_move(-1)

func _move(d: int) -> void:
	var sel := _list.get_selected_items()
	var i := (sel[0] if sel.size() > 0 else 0) + d
	while i >= 0 and i < _entries.size() and _entries[i] == "":
		i += d
	if i < 0 or i >= _entries.size():
		return
	_list.select(i)
	_list.ensure_current_is_visible()
	_on_select(i)
