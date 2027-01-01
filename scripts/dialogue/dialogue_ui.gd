extends Control
## Conversation runner + panel. Dialogue data (data/sanctuary/dialogue.json):
##   "<npc_id>": {"speaker": "...", "entries": [{"if": cond, "node": "id"}, ...], "nodes": {
##       "id": {"lines": [["Speaker", "text"], ...], "actions": [...], "choices": [{"text": "...",
##              "next": "id", "if": cond, "actions": [...]}], "next": "id"}}}
## Conditions use ContentDB.check. Actions: set_flag, give_item [id, n], take_item [id, n],
## start_quest, corruption (float), xp (int), call (game method name, optional "args").
## Lines may contain {corruption} which is replaced with Kael's current Corruption.

signal finished(npc_id: String)

const Style := preload("res://scripts/ui/ui_style.gd")
const Settings := preload("res://scripts/ui/user_settings.gd")
const CharacterModel := preload("res://scripts/world/sanctuary/character_model.gd")
const SPEAKER_COLORS := {
	"Kael": Color("#a9c8ff"), "Guardian Ilyra": Color("#ffd27a"), "Ilyra": Color("#ffd27a"), "Joric Fen": Color("#e0b48a"), "Joric": Color("#e0b48a"),
	"Varynth": Color("#cfd8e8"), "The Fragment": Color("#c07cff"), "The Voice": Color("#b9b4c6"), "Nera Vale": Color("#b7d08a"), "Hollis Brack": Color("#dba873"), "Mother Aune": Color("#d9cda2"),
	"Sefa Rook": Color("#e69a84"), "Dov Marren": Color("#9cc3cf"), "Old Ketter": Color("#cfc6b4"), "Wren Tallow": Color("#e6b56c"), "Ama Fennick": Color("#e2c478"),
	"Orin Pell": Color("#e8b77a"), "Keeper Halden": Color("#d9d2bf"), "Ione Marr": Color("#a6bdf0"), "Perrin": Color("#b5d1c4"), "Cass Renn": Color("#f0a878"),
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

var _portrait: SubViewportContainer
var _pv: SubViewport
var _pcam: Camera3D
var _pmodel: Node3D
var _pwho := ""
var _log_panel: PanelContainer
var _log_text: RichTextLabel

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_panel = PanelContainer.new()
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_top = 1.0
	_panel.anchor_bottom = 1.0
	_panel.offset_left = -440.0
	_panel.offset_right = 440.0
	_panel.offset_top = -22.0
	_panel.offset_bottom = -22.0
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_panel.add_theme_stylebox_override("panel", Style.panel(0.88, 16.0))
	add_child(_panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	_panel.add_child(row)
	_portrait = SubViewportContainer.new()
	_portrait.custom_minimum_size = Vector2(124, 150)
	_portrait.size_flags_vertical = Control.SIZE_SHRINK_END
	_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_portrait.stretch = true
	row.add_child(_portrait)
	_pv = SubViewport.new()
	_pv.own_world_3d = true
	_pv.transparent_bg = true
	_pv.msaa_3d = Viewport.MSAA_4X
	_pv.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_portrait.add_child(_pv)
	_pcam = Camera3D.new()
	_pcam.fov = 24.0
	_pv.add_child(_pcam)
	for e in [[Vector3(-38, 145, 0), Color("#ffdcb0"), 1.7], [Vector3(-10, -60, 0), Color("#7f98c8"), 0.8]]:
		var l := DirectionalLight3D.new()
		l.rotation_degrees = e[0]
		l.light_color = e[1]
		l.light_energy = e[2]
		_pv.add_child(l)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.09, 0.08, 0.075, 0.0)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color("#8c8a94")
	we.environment.ambient_light_energy = 0.5
	_pv.add_child(we)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 5)
	row.add_child(col)
	_name = Style.label("", 18)
	col.add_child(_name)
	_text = Style.rich(18)
	_text.fit_content = true
	_text.scroll_active = false
	_text.custom_minimum_size = Vector2(560.0, 52.0)
	col.add_child(_text)
	_choices_box = VBoxContainer.new()
	_choices_box.add_theme_constant_override("separation", 0)
	col.add_child(_choices_box)
	_hint = Style.label("", 13, Style.DIM)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	col.add_child(_hint)
	_log_panel = PanelContainer.new()
	_log_panel.set_anchors_preset(Control.PRESET_CENTER)
	_log_panel.offset_left = -400.0
	_log_panel.offset_right = 400.0
	_log_panel.offset_top = -270.0
	_log_panel.offset_bottom = 270.0
	_log_panel.add_theme_stylebox_override("panel", Style.panel())
	_log_panel.visible = false
	add_child(_log_panel)
	var lc := VBoxContainer.new()
	_log_panel.add_child(lc)
	lc.add_child(Style.label("WHAT WAS SAID", 20, Style.GOLD))
	_log_text = Style.rich(16)
	_log_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_log_text.scroll_following = true
	lc.add_child(_log_text)
	lc.add_child(Style.label("L  back", 13, Style.DIM))

## The speaker's own model, lit for a portrait. Kael and voices without a body leave the frame empty.
func _face(kind: String) -> void:
	if kind == _pwho:
		return
	_pwho = kind
	if _pmodel != null:
		_pmodel.queue_free()
		_pmodel = null
	_portrait.visible = false
	_pv.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if kind == "" or DisplayServer.get_name() == "headless" or CharacterModel.path_of(kind) == "":
		return
	_pmodel = Node3D.new()
	_pv.add_child(_pmodel)
	var m := CharacterModel.spawn(_pmodel, kind)
	for l in (m.find_children("Life", "", true, false) if m != null else []): l.portrait = true
	var top := 1.62
	for n in m.find_children("*", "Skeleton3D", true, false):
		var sk := n as Skeleton3D
		var b := sk.find_bone("head")
		if b >= 0:
			top = (sk.global_transform * sk.get_bone_global_rest(b).origin).y
	_pcam.position = Vector3(0.28, top + 0.12, -1.32)
	_pcam.look_at(Vector3(0.0, top + 0.05, -0.02))
	_portrait.visible = true
	_pv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	CharacterModel.play(m, "Talk")
	for i in 3:
		await get_tree().process_frame
	if kind != _pwho or not is_instance_valid(m):
		return
	for n in m.find_children("*", "Skeleton3D", true, false):      # where the head really is: some of them stoop
		var sk := n as Skeleton3D
		var b := maxi(sk.find_bone("head"), sk.find_bone("head_2"))
		if b >= 0:
			var at: Vector3 = sk.global_transform * sk.get_bone_global_pose(b).origin
			_pcam.position = at + Vector3(0.28, 0.12, -1.30)
			_pcam.look_at(at + Vector3(0.0, 0.05, 0.0))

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
	# "again": other things to say on later visits, so nobody repeats themselves word for word.
	if node.has("again"):
		var seen := GameState.npc(npc_id)
		var n := int(seen.get("n_" + node_id, 0))
		seen["n_" + node_id] = n + 1
		var all: Array = [lines] + (node["again"] as Array)
		lines = all[n if n < all.size() else 1 + (n - 1) % (all.size() - 1)]
	line_index = 0
	if lines.is_empty():
		_after_lines()
	else:
		_show_line()

func _show_line() -> void:
	_clear_choices()
	var l: Array = lines[line_index]
	var speaker := String(l[0])
	if speaker != "Kael":
		_face(npc_id if speaker == String(data.get("speaker", "")) else speaker.get_slice(" ", 0).to_lower())
	_name.text = speaker
	_name.add_theme_color_override("font_color", SPEAKER_COLORS.get(speaker, Color("#c4b8d7")))
	var t := String(l[1]).replace("{corruption}", str(roundi(GameState.corruption)))
	if speaker in ["The Fragment", "The Voice"]:
		t = "[i]" + t + "[/i]"
	_text.text = t
	_text.add_theme_font_size_override("normal_font_size", roundi(18 * float(Settings.get_("text_size"))))
	var log: Array = GameState.npc(npc_id).get("log", [])
	log.append([speaker, t])
	GameState.npc(npc_id)["log"] = log.slice(-40)
	_text.visible_ratio = 0.0
	visible_chars = 0.0
	_hint.text = "F  go on        L  what was said"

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
		var idx := i - 1
		var b := Style.button(str(i) + ".  " + String(c.get("text", "")), func(): _choose(idx), 17)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size.y = 32
		if GameState.has_flag("dlg." + npc_id + ".choice." + String(c.get("id", c.get("next", str(idx))))):
			b.add_theme_color_override("font_color", Style.DIM)
		_choices_box.add_child(b)
		i += 1
	_hint.text = "1-" + str(choices.size()) + "  choose"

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

func choosing() -> bool: return _choices_box.get_child_count() > 0

func handle_input(event: InputEvent) -> void:
	if not active:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_L or (_log_panel.visible and event.keycode == KEY_ESCAPE):
			_log_panel.visible = not _log_panel.visible
			_log_text.text = ""
			for l in GameState.npc(npc_id).get("log", []):
				_log_text.text += "[color=#%s]%s[/color]  %s\n" % [(SPEAKER_COLORS.get(l[0], Color("#c4b8a7")) as Color).to_html(false), l[0], l[1]]
			return
		if _log_panel.visible:
			return
		match event.keycode:
			KEY_F, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER:
				advance()
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6:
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
		visible_chars += delta * 55.0 * float(Settings.get_("text_speed"))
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
	choices = []
	active = false
	visible = false
	_log_panel.visible = false
	_face("")
	_clear_choices()
	finished.emit(npc_id)
