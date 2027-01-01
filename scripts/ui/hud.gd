extends Control
## The game's on-screen display: vitals (bottom left), the current objective (top right), the
## interaction prompt, region titles and a short first-run control reminder. Drawn in one place, in one
## restrained style; combat_hud.gd draws what belongs to a fight. Everything fades when idle.
## The old prototype panel is still there for developers: project setting hollow_crown/debug/dev_hud,
## or the --dev-hud argument.

const IVORY := Color("#efe4cd")
const GOLD := Color("#dcb566")
const MUTED := Color("#bdb39f")
const INK := Color(0.035, 0.03, 0.04)

static var _serif: SystemFont

var game
var prompt := ""
var hints_t := 0.0
var lessons = preload("res://scripts/ui/lessons.gd").new()
var _hp_lag := 1.0
var _wake := 6.0           # vitals stay bright this long after something changed
var _xp_t := 0.0
var _rot_t := 0.0
var _last := {}
var _quest_id := ""
var _quest_tag := ""
var _quest_t := 10.0
var _side: Array = []      # [quest id, seconds left]
var _title := ""
var _title_t := -1.0
var _title_len := 4.2
var _prompt_a := 0.0
var _shown_prompt := ""

static func font() -> Font:
	if _serif == null:
		_serif = SystemFont.new()
		_serif.font_names = PackedStringArray(["Palatino Linotype", "Book Antiqua", "Georgia", "Times New Roman", "serif"])
		_serif.font_weight = 500
	return _serif

static func dev_allowed() -> bool:
	return OS.get_cmdline_user_args().has("--dev-hud") or bool(ProjectSettings.get_setting("hollow_crown/debug/dev_hud", false))

func _ready() -> void:
	name = "GameHUD"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func title(text: String, seconds: float = 4.2) -> void:
	if text == _title and _title_t >= 0.0:
		return
	_title = text
	_title_len = seconds
	_title_t = 0.0

## Quest news lives on the tracker itself instead of a second message in the corner.
func quest_news(qid: String, tag: String) -> void:
	var main := String((ContentDB.quests.get(qid, {}) as Dictionary).get("type", "")) == "main"
	if main:
		_quest_tag = tag
		_quest_t = 12.0
	else:
		for s in _side:
			if s[0] == qid:
				s[1] = 12.0
				return
		_side.append([qid, 12.0])

func in_fight() -> bool:
	if not String(game.current_encounter).is_empty() and not game.enemy_dead:
		return true
	if game.combat != null and game.combat.lock_target != null:
		return true
	return game.combat_dir != null and game.combat_dir.fighting()

func _watch(key: String, value: float) -> bool:
	var old: float = _last.get(key, value)
	_last[key] = value
	return absf(old - value) > 0.01

func _process(delta: float) -> void:
	if game == null or not is_instance_valid(game.player):
		return
	var k := clampf(game.player_health / maxf(1.0, game.player_max_health), 0.0, 1.0)
	_hp_lag = maxf(k, _hp_lag - delta * 0.3) if _hp_lag > k else k
	if _watch("hp", game.player_health) or in_fight() or k < 0.5:
		_wake = 6.0
	if _watch("xp", float(game.xp) + game.level * 10000.0):
		_xp_t = 5.0
		_wake = 6.0
	if _watch("rot", GameState.corruption):
		_rot_t = 6.0
		_wake = 6.0
	_wake = maxf(0.0, _wake - delta)
	_xp_t = maxf(0.0, _xp_t - delta)
	_rot_t = maxf(0.0, _rot_t - delta)
	_quest_t = maxf(0.0, _quest_t - delta)
	hints_t = maxf(0.0, hints_t - delta)
	if lessons.g == null:
		lessons.setup(game)
	lessons.tick(delta)
	for s in _side:
		s[1] -= delta
	_side = _side.filter(func(s) -> bool: return s[1] > 0.0 and Quests.active_quests().has(s[0]))
	if _title_t >= 0.0:
		_title_t += delta
		if _title_t > _title_len:
			_title_t = -1.0
	if not prompt.is_empty():
		_shown_prompt = prompt
	_prompt_a = move_toward(_prompt_a, 0.0 if prompt.is_empty() else 1.0, delta * 7.0)
	if is_instance_valid(game.crosshair_node):
		game.crosshair_node.modulate.a = move_toward(game.crosshair_node.modulate.a, 0.85 if in_fight() else 0.28, delta * 2.0)
	queue_redraw()

func _draw() -> void:
	if game == null or not is_instance_valid(game.player):
		return
	var vs := size
	var ui := maxf(0.75, vs.y / 720.0)
	_draw_title(vs, ui)
	if game.ui_open() or game.player_dead:
		return
	_draw_vitals(vs, ui)
	_draw_quest(vs, ui)
	_draw_prompt(vs, ui)
	_draw_hints(vs, ui)
	lessons.draw(self, vs, ui)

func text(pos: Vector2, s: String, px: float, col: Color, align: int = 0, spacing: float = 0.0) -> float:
	var f := font()
	var n := int(round(px))
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, n).x + spacing * maxi(0, s.length() - 1)
	var p := pos
	if align == 1:
		p.x -= w * 0.5
	elif align == 2:
		p.x -= w
	p = p.round()
	var dark := Color(INK.r, INK.g, INK.b, 0.8 * col.a)
	if spacing <= 0.0:
		draw_string_outline(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, n, maxi(3, n / 4), dark)
		draw_string(f, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, n, col)
		return w
	for pass_i in range(2):
		var x := p.x
		for i in s.length():
			var ch := s.substr(i, 1)
			if pass_i == 0:
				draw_string_outline(f, Vector2(x, p.y), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, n, maxi(3, n / 4), dark)
			else:
				draw_string(f, Vector2(x, p.y), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, n, col)
			x += f.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, n).x + spacing
	return w

func _diamond(c: Vector2, r: float, col: Color, fill: bool = true) -> void:
	var pts := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)])
	if fill:
		draw_colored_polygon(pts, col)
	else:
		pts.append(pts[0])
		draw_polyline(pts, col, 1.5, true)

## A blade-shaped bar: square at the left, cut to a point at the right.
func _blade(p: Vector2, w: float, h: float, k: float, col: Color) -> void:
	if k <= 0.002:
		return
	var cut := h * 0.9
	var x := w * clampf(k, 0.0, 1.0)
	draw_colored_polygon(PackedVector2Array([p, p + Vector2(maxf(x - cut, 0.0), 0.0), p + Vector2(x, h), p + Vector2(0.0, h)]), col)

func _draw_vitals(vs: Vector2, ui: float) -> void:
	var a := lerpf(0.5, 1.0, clampf(_wake / 1.5, 0.0, 1.0))
	var o := Vector2(34.0 * ui, vs.y - 52.0 * ui)
	var w := 230.0 * ui
	var h := 9.0 * ui
	var k := clampf(game.player_health / maxf(1.0, game.player_max_health), 0.0, 1.0)
	# Level, in a small lozenge.
	var c := o + Vector2(6.0 * ui, h * 0.5)
	_diamond(c, 15.0 * ui, Color(INK, 0.78 * a))
	_diamond(c, 15.0 * ui, Color(GOLD, 0.85 * a), false)
	text(c + Vector2(0.0, 4.6 * ui), str(game.level), 13.0 * ui, Color(IVORY, a), 1)
	var p := o + Vector2(25.0 * ui, 0.0)
	_blade(p - Vector2(2, 2) * ui, w + 6.0 * ui, h + 4.0 * ui, 1.0, Color(INK, 0.72 * a))
	_blade(p, w, h, _hp_lag, Color(0.93, 0.84, 0.70, 0.75 * a))
	var low := 0.0 if k > 0.3 else 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.006)
	_blade(p, w, h, k, Color(Color("#a5262b").lerp(Color("#e0564a"), low), a))
	_blade(p, w, h * 0.35, k, Color(1.0, 0.72, 0.62, 0.22 * a))
	text(p + Vector2(w + 13.0 * ui, h + 0.5 * ui), str(roundi(game.player_health)), 13.0 * ui, Color(IVORY, a * 0.9))
	# The fragment's hold on Kael: a thin violet line under his life, only once it has begun.
	var y := h + 5.0 * ui
	if GameState.corruption > 0.5:
		var rk := clampf(GameState.corruption / 100.0, 0.0, 1.0)
		draw_rect(Rect2(p + Vector2(0.0, y), Vector2(w * 0.8, 3.0 * ui)), Color(INK, 0.7 * a))
		draw_rect(Rect2(p + Vector2(0.0, y), Vector2(w * 0.8 * rk, 3.0 * ui)), Color(Color("#9a62c8"), a))
		if _rot_t > 0.0:
			text(p + Vector2(w * 0.8 + 8.0 * ui, y + 5.0 * ui), "Fragment " + str(roundi(GameState.corruption)) + "%", 11.0 * ui, Color(Color("#cbaee6"), minf(1.0, _rot_t) * a))
		y += 7.0 * ui
	if _xp_t > 0.0:
		var xa := minf(1.0, _xp_t)
		draw_rect(Rect2(p + Vector2(0.0, y), Vector2(w * 0.8, 2.0 * ui)), Color(INK, 0.6 * xa))
		draw_rect(Rect2(p + Vector2(0.0, y), Vector2(w * 0.8 * clampf(float(game.xp) / maxf(1.0, float(game._xp_needed())), 0.0, 1.0), 2.0 * ui)), Color(GOLD, xa))
	# Ember draughts: one small flask each, a number past four.
	var n: int = GameState.item_count("consumable.ember_draught")
	if n > 0:
		var fp := p + Vector2(2.0 * ui, -13.0 * ui)
		for i in range(mini(n, 4)):
			var q := fp + Vector2(i * 13.0 * ui, 0.0)
			draw_circle(q, 4.6 * ui, Color(INK, 0.8 * a))
			draw_circle(q, 3.4 * ui, Color(Color("#e08a3a"), a))
			draw_rect(Rect2(q + Vector2(-1.4, -7.0) * ui, Vector2(2.8, 3.4) * ui), Color(IVORY, 0.85 * a))
		var tail := ("x" + str(n) + "  " if n > 4 else "") + ("[H]" if k < 0.6 else "")
		if not tail.is_empty():
			text(fp + Vector2(mini(n, 4) * 13.0 * ui, 4.0 * ui), tail, 12.0 * ui, Color(MUTED, a))

func _wrap(s: String, px: float, w: float) -> PackedStringArray:
	var out := PackedStringArray()
	var line := ""
	for word in s.split(" ", false):
		var t := word if line.is_empty() else line + " " + word
		if font().get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(px)).x > w and not line.is_empty():
			out.append(line)
			line = word
		else:
			line = t
	if not line.is_empty():
		out.append(line)
	return out

func _draw_quest(vs: Vector2, ui: float) -> void:
	# One objective at a time: the furthest-along main quest, as the destination marker uses.
	var main := ""
	for qid in Quests.active_quests():
		if String((ContentDB.quests[qid] as Dictionary).get("type", "")) == "main":
			main = qid
	if main != _quest_id:
		_quest_id = main
		_quest_t = maxf(_quest_t, 10.0)
	var x := vs.x - 32.0 * ui
	var y := 40.0 * ui
	var wmax := 300.0 * ui
	if not main.is_empty():
		var a := lerpf(0.55, 1.0, clampf(_quest_t / 1.5, 0.0, 1.0))
		if _quest_t > 4.0 and not _quest_tag.is_empty():
			text(Vector2(x, y - 1.0 * ui), _quest_tag, 11.0 * ui, Color(MUTED, minf(1.0, _quest_t - 4.0)), 2)
			y += 17.0 * ui
		elif _quest_t <= 4.0:
			_quest_tag = ""
		var tw := text(Vector2(x, y), String(ContentDB.quests[main].get("title", "")), 17.0 * ui, Color(GOLD, a), 2)
		_diamond(Vector2(x - tw - 13.0 * ui, y - 6.0 * ui), 4.0 * ui, Color(GOLD, a))
		y += 19.0 * ui
		for line in _wrap(Quests.current_stage_text(main), 13.5 * ui, wmax):
			text(Vector2(x, y), line, 13.5 * ui, Color(IVORY, a * 0.95), 2)
			y += 17.0 * ui
		y += 10.0 * ui
	for s in _side.slice(0, 2):
		var a2 := minf(1.0, float(s[1]))
		text(Vector2(x, y), String(ContentDB.quests[s[0]].get("title", "")), 14.0 * ui, Color(Color("#a9c4d8"), a2), 2)
		y += 16.0 * ui
		for line in _wrap(Quests.current_stage_text(s[0]), 12.0 * ui, wmax):
			text(Vector2(x, y), line, 12.0 * ui, Color(MUTED, a2), 2)
			y += 15.0 * ui
		y += 8.0 * ui

func _keycap(p: Vector2, key: String, ui: float, a: float) -> float:
	var w := maxf(22.0 * ui, font().get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, int(14 * ui)).x + 12.0 * ui)
	var r := Rect2(p, Vector2(w, 22.0 * ui))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(INK, 0.82 * a)
	sb.border_color = Color(GOLD, 0.9 * a)
	sb.set_border_width_all(maxi(1, int(1.2 * ui)))
	sb.set_corner_radius_all(int(4 * ui))
	draw_style_box(sb, r)
	text(p + Vector2(w * 0.5, 16.0 * ui), key, 14.0 * ui, Color(IVORY, a), 1)
	return w

func _draw_prompt(vs: Vector2, ui: float) -> void:
	if _prompt_a <= 0.01 or _shown_prompt.is_empty():
		return
	var px := 17.0 * ui
	var w := font().get_string_size(_shown_prompt, HORIZONTAL_ALIGNMENT_LEFT, -1, int(px)).x
	var p := Vector2(vs.x * 0.5 - (w + 32.0 * ui) * 0.5, vs.y - 158.0 * ui)
	_keycap(p, "F", ui, _prompt_a)
	text(p + Vector2(32.0 * ui, 17.0 * ui), _shown_prompt, px, Color(IVORY, _prompt_a))

func _draw_title(vs: Vector2, ui: float) -> void:
	if _title_t < 0.0:
		return
	var a := clampf(_title_t / 0.7, 0.0, 1.0) * clampf((_title_len - _title_t) / 1.0, 0.0, 1.0)
	var y := 118.0 * ui
	var px := 30.0 * ui if _title.length() < 34 else 23.0 * ui
	var w := text(Vector2(vs.x * 0.5, y), _title, px, Color(IVORY, a), 1, 3.0 * ui)
	var half := minf(w * 0.5, 210.0 * ui) * lerpf(0.4, 1.0, clampf(_title_t / 1.1, 0.0, 1.0))
	var ly := y + 14.0 * ui
	for s: float in [-1.0, 1.0]:
		var p0 := Vector2(vs.x * 0.5 + s * 9.0 * ui, ly)
		draw_polyline_colors(PackedVector2Array([p0, p0 + Vector2(s * half, 0.0)]), PackedColorArray([Color(GOLD, 0.9 * a), Color(GOLD, 0.0)]), 1.5 * ui)
	_diamond(Vector2(vs.x * 0.5, ly), 3.5 * ui, Color(GOLD, a))

const HINTS := [["WASD", "Move"], ["Space", "Jump"], ["C", "Shadow Step"], ["LMB / RMB", "Strike"], ["Q", "Guard"], ["F", "Interact"], ["Esc", "All controls"]]

func _draw_hints(vs: Vector2, ui: float) -> void:
	if hints_t <= 0.0 or in_fight():
		return
	var a := minf(1.0, hints_t) * 0.85
	var total := 0.0
	var f := font()
	for h in HINTS:
		total += maxf(22.0 * ui, f.get_string_size(h[0], HORIZONTAL_ALIGNMENT_LEFT, -1, int(14 * ui)).x + 12.0 * ui) + f.get_string_size(h[1], HORIZONTAL_ALIGNMENT_LEFT, -1, int(13 * ui)).x + 24.0 * ui
	var p := Vector2(vs.x * 0.5 - total * 0.5, vs.y - 96.0 * ui)
	for h in HINTS:
		p.x += _keycap(p, h[0], ui, a) + 6.0 * ui
		p.x += text(p + Vector2(0.0, 16.0 * ui), h[1], 13.0 * ui, Color(IVORY, a)) + 18.0 * ui
