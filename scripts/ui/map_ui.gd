extends Control
## World map (M): the whole known world, or one region at a time (Tab or 1 to 4). Only country Kael has
## entered is drawn. At a kindled waystone, another kindled stone can be chosen as a destination.

signal closed

const Style := preload("res://scripts/ui/ui_style.gd")
const Route := preload("res://scripts/ui/route.gd")
const VarethTerrain := preload("res://scripts/world/vareth/vareth_terrain.gd")
const VIEWS := [["THE KNOWN WORLD", "", Rect2(-480, -210, 1095, 420)], ["THE LAST SANCTUARY", "sanctuary", Rect2(-135, -140, 270, 232)],
	["VARETH", "vareth", Rect2(-480, -190, 352, 400)], ["AETHERION", "aetherion", Rect2(92, -190, 520, 342)],
	["ASHEN REACH", "ashen", Rect2(-186, 694, 372, 524)], ["THE DROWNED KINGDOM", "drowned", Rect2(-186, 1494, 372, 524)], ["THE FROSTBOUND EXPANSE", "frost", Rect2(-186, 2294, 372, 524)], ["THE HOLLOW DEPTHS", "depths", Rect2(-186, 3094, 372, 524)]]
const COLORS := {"sanctuary": Color("#75849c"), "vareth": Color("#7d9560"), "aetherion": Color("#c2a466"), "ashen": Color("#a5604a"), "drowned": Color("#5a949a"), "frost": Color("#8fb4d4"), "depths": Color("#8a7a62")}
const Far := preload("res://scripts/world/far/far_chart.gd")
const AETHERION_ROADS := [[Vector2(98, -4), Vector2(180, -4), Vector2(282, -4), Vector2(327, -8), Vector2(381, -8), Vector2(409, -10), Vector2(474, -10), Vector2(544, -10)],
	[Vector2(374, -8), Vector2(374, -60), Vector2(374, -132)], [Vector2(296, -4), Vector2(294, -46), Vector2(290, -96)], [Vector2(250, 84), Vector2(293, 86), Vector2(300, 40), Vector2(296, -4)],
	[Vector2(236, -4), Vector2(247, -84), Vector2(232, -104)], [Vector2(370, 31), Vector2(370, 52), Vector2(374, 71)], [Vector2(458, 8), Vector2(464, 30), Vector2(480, 54)]]
const SANCTUARY_ROADS := [[Vector2(1, -128), Vector2(0, -86), Vector2(0, -34), Vector2(0, 30)], [Vector2(-14, -62), Vector2(0, -56)], [Vector2(34, 0), Vector2(46, -20), Vector2(66, -14), Vector2(98, -4)],
	[Vector2(-34, 0), Vector2(-62, -6), Vector2(-100, -8), Vector2(-131, -8)], [Vector2(-20, 18), Vector2(-40, 28)]]
## Landmarks: kind, position, name, condition.
const MARKS := [["settlement", Vector2(-318, 5), "Hearthward", "zone.vareth.hearthward"], ["settlement", Vector2(372, -20), "Orison", "zone.aetherion.orison"],
	["dungeon", Vector2(0, 45), "The Sunken Archive", "zone.archive.entered"], ["dungeon", Vector2(-450, 14), "The Rootbound Sanctum", "zone.vareth.sanctum"], ["dungeon", Vector2(-272, -36), "The Hollow Roots", "zone.vareth.hollow_roots"], ["dungeon", Vector2(500, -10), "The Astral Sanctum", "zone.aetherion.sanctum"],
	["sight", Vector2(0, 0), "The Seven Blades", "zone.courtyard.visited"], ["sight", Vector2(-352, 110), "The Overgrown Aqueduct", "zone.vareth.aqueduct"], ["sight", Vector2(374, -132), "The Great Orrery", "zone.aetherion.observatory"], ["sight", Vector2(544, -10), "The Astral Crown", "zone.aetherion.crown"],
	["way", Vector2(-131, -8), "The Ancient Way", "zone.vareth_gorge.reached"], ["way", Vector2(98, -4), "The Silverspine Lift", "route.aetherion_lift.counterweight"],
	["short", Vector2(66, -10), "Ravine lift", "shortcut.ravine_lift.used"], ["short", Vector2(374, 71), "Ballast cage", "puzzle.a_counterweight.solved"], ["short", Vector2(383, -33), "Roof ladder", "lore.a_rooftop"], ["short", Vector2(390, 60), "The mended line", "shortcut.a_line.open"]]

var game: Node
var active := false
var view := 0
var _chart := Rect2()
var _w := Rect2()
var _hits: Array = []           # [chart position, stone]
var _hover := -1
var _msg := ""
var _f: Font
var _taken: Array[Rect2] = []        # where writing already stands on the chart

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_f = Style.HudScript.font()

func open_map() -> void:
	active = true
	visible = true
	_hover = -1
	_msg = ""
	var r: String = Route.region_of(game.player.global_position) if game != null and is_instance_valid(game.player) else ""
	for i in range(1, VIEWS.size()):
		if VIEWS[i][1] == r:
			view = i
	queue_redraw()

func close() -> void:
	active = false
	visible = false
	closed.emit()

func _seen(i: int) -> bool:
	if i > 3:
		return i < VIEWS.size() and GameState.has_flag(Far.FIRST[VIEWS[i][1]])
	return i < 2 or (i == 2 and game.get("vareth") != null and GameState.has_flag("zone.vareth.gorge")) or (i == 3 and game.get("aetherion") != null and GameState.has_flag("zone.aetherion.approach"))

func _turn(d: int) -> void:
	for i in VIEWS.size():
		view = posmod(view + d, VIEWS.size())
		if _seen(view):
			break
	_hover = -1
	_msg = ""
	queue_redraw()

func handle_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_pick(get_local_mouse_position())
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_pick(get_local_mouse_position())
		_travel()
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_M, KEY_ESCAPE:
				close()
			KEY_TAB, KEY_E:
				_turn(1)
			KEY_Q:
				_turn(-1)
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6:
				if _seen(event.keycode - KEY_1):
					view = event.keycode - KEY_1
					_hover = -1
					queue_redraw()
			KEY_D, KEY_S, KEY_RIGHT, KEY_DOWN:
				_step(1)
			KEY_A, KEY_W, KEY_LEFT, KEY_UP:
				_step(-1)
			KEY_F, KEY_ENTER, KEY_SPACE:
				_travel()
			KEY_J:
				close()
				if game != null:
					game._open_journal()

func _pick(p: Vector2) -> void:
	var was := _hover
	for i in _hits.size():
		if (_hits[i][0] as Vector2).distance_to(p) < 16.0:
			_hover = i
	if _hover != was:
		_msg = ""
		queue_redraw()

func _step(d: int) -> void:
	if _hits.is_empty():
		return
	_hover = posmod(_hover + d, _hits.size()) if _hover >= 0 else 0
	_msg = ""
	queue_redraw()

func _here() -> Dictionary:
	return Route.near(get_tree(), game.player.global_position) if game != null and is_instance_valid(game.player) else {}

func _travel() -> void:
	if _hover < 0 or _hover >= _hits.size():
		return
	var to: Dictionary = _hits[_hover][1]
	var why: String = Route.why_not(_here(), to)
	if why == "" and not game.can_travel():
		why = "Not in the middle of a fight."
	if why != "":
		_msg = why
		queue_redraw()
		return
	close()
	game.travel_to(to)

func _to_chart(p: Vector2) -> Vector2:
	return _chart.position + (p - _w.position) / _w.size * _chart.size

func _zone_known(z: Dictionary) -> bool:
	return GameState.has_flag("visited." + String(z["name"])) or (String(z.get("flag", "")) != "" and GameState.has_flag(String(z["flag"])))

func _text(p: Vector2, s: String, size: int, col: Color, align := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0) -> void:
	draw_string_outline(_f, p, s, align, w, size, 5, Color(0.05, 0.045, 0.04, 0.85))
	draw_string(_f, p, s, align, w, size, col)

## A place name that keeps clear of the others: tries under, above and to the sides, then gives way.
func _name(c: Vector2, s: String, size: int, col: Color, must := false) -> void:
	var w := _f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	for o in [Vector2(-w * 0.5, size * 0.35), Vector2(12, 5), Vector2(-w - 12, 5), Vector2(-w * 0.5, 24), Vector2(-w * 0.5, -14), Vector2(12, 20), Vector2(-w - 12, 20), Vector2(-w * 0.5, 42), Vector2(-w * 0.5, -32)]:
		var p: Vector2 = c + o
		p.x = clampf(p.x, _chart.position.x + 4, _chart.end.x - w - 4)
		var box := Rect2(p + Vector2(-3, -size), Vector2(w + 6, size + 5))
		if not _taken.any(func(t): return t.intersects(box)):
			_taken.append(box)
			_text(p, s, size, col)
			return
	if must:
		_text(c + Vector2(12, 5), s, size, col)

func _draw() -> void:
	if game == null:
		return
	_taken.clear()
	var written := {}
	var vs := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, vs), Color(0.02, 0.018, 0.016, 0.88))
	_w = VIEWS[view][2]
	if view == 0:       # the world is only as wide as what is known
		var u: Rect2 = VIEWS[1][2]
		for i in [2, 3]:
			if _seen(i):
				u = u.merge(VIEWS[i][2])
		_w = u.grow(12)
	var side := 300.0
	var room := Rect2(40, 78, vs.x - 80 - side, vs.y - 142)
	var s := minf(room.size.x / _w.size.x, room.size.y / _w.size.y)
	_chart = Rect2(room.position + (room.size - _w.size * s) * 0.5, _w.size * s)
	draw_rect(_chart.grow(9), Color("#1a1713"))
	draw_rect(_chart, Color("#2b2720"))
	for i in range(1, 12):     # faint survey lines
		var x := _chart.position.x + _chart.size.x * i / 12.0
		draw_line(Vector2(x, _chart.position.y), Vector2(x, _chart.end.y), Color(1, 0.9, 0.7, 0.025))
	draw_rect(_chart.grow(9), Style.LINE, false, 1.0)
	_text(Vector2(40, 48), VIEWS[view][0], 26, Style.IVORY)
	var tx := vs.x - 40 - side
	for i in VIEWS.size():
		if _seen(i):
			_text(Vector2(420 + i * 132, 46), "%d  %s" % [i + 1, ["World", "Sanctuary", "Vareth", "Aetherion", "Ashen Reach", "Drowned"][i]], 16, Style.GOLD if i == view else Style.MUTED)
	var known: Array = []
	var later: Array = []
	for e in [["sanctuary", game.get("region")], ["vareth", game.get("vareth")], ["aetherion", game.get("aetherion")]]:
		if e[1] == null or (view > 0 and VIEWS[view][1] != e[0]):
			continue
		var zs: Array = e[1].zones.duplicate()
		zs.sort_custom(func(a, b): return (a["aabb"] as AABB).get_volume() > (b["aabb"] as AABB).get_volume())
		var names: Array = []
		for z in zs:
			var nm := String(z["name"])
			if not _zone_known(z) or nm.contains(" / "):
				continue
			var box: AABB = z["aabb"]
			var r := Rect2(_to_chart(Vector2(box.position.x, box.position.z)), Vector2(box.size.x, box.size.z) * s).intersection(_chart)
			if not r.has_area():
				continue
			var col: Color = COLORS[e[0]]
			var under := box.end.y < 0.0
			_land(r, col, under)
			known.append(Rect2(Vector2(box.position.x, box.position.z), Vector2(box.size.x, box.size.z)))
			names.append([nm, r, under])
		for n in names:
			var r: Rect2 = n[1]
			var fs := 14
			if view > 0 and not written.has(n[0]):
				written[n[0]] = true
				later.append([r.get_center() - Vector2(0, r.size.y * 0.28), n[0], fs, Color("#e2d6bd") if not n[2] else Color("#b4a9c9")])
		if view == 0 and not names.is_empty():
			var u: Rect2 = VIEWS[["sanctuary", "vareth", "aetherion"].find(e[0]) + 1][2]
			_text(_to_chart(Vector2(u.position.x, u.position.y + (30 if e[0] != "aetherion" else 6))), Route.NAMES[e[0]], 17, (COLORS[e[0]] as Color).lightened(0.35), HORIZONTAL_ALIGNMENT_CENTER, u.size.x * s)
	if view > 3:
		var fid: String = VIEWS[view][1]
		var off := Vector2(0, Far.z0(fid))
		for z in Far.ZONES[fid]:
			if not GameState.has_flag("visited." + String(z[0])):
				continue
			var q := Rect2((z[1] as Rect2).position + off, (z[1] as Rect2).size)
			var r := Rect2(_to_chart(q.position), q.size * s)
			_land(r, COLORS[fid], z.size() > 2)
			known.append(q)
			later.append([r.get_center() - Vector2(0, r.size.y * 0.28), z[0], 14, Color("#e2d6bd")])
		for road in Far.ROADS[fid]:
			_poly(road.map(func(p): return p + off), Color("#c8b48a"), 2.0, known)
		for m in Far.MARKS[fid]:
			if GameState.has_flag(m[3]):
				var mc := _to_chart(m[1] + off)
				_taken.append(Rect2(mc - Vector2(8, 8), Vector2(16, 16)))
				_mark(m[0], mc, "")
				_name(mc, m[2], 14, Color("#e8d6ac"))
	if view in [0, 1]:
		for road in SANCTUARY_ROADS:
			_poly(road, Color("#c8b48a"), 2.0, known)
	if view in [0, 2] and game.get("vareth") != null:
		for road in VarethTerrain.ROADS:
			_poly(road, Color("#c8b48a"), 2.0, known)
		_poly(VarethTerrain.RIVER, Color("#5f97a8"), 4.0, known)
		_poly(VarethTerrain.STREAM, Color("#5f97a8"), 2.0, known)
	if view in [0, 3]:
		for road in AETHERION_ROADS:
			_poly(road, Color("#c8b48a"), 2.0, known)
	for m in MARKS:
		if GameState.has_flag(m[3]) and _w.has_point(m[1]):
			var mc := _to_chart(m[1])
			_taken.append(Rect2(mc - Vector2(8, 8), Vector2(16, 16)))
			_mark(m[0], mc, "")
			if not written.has(m[2]) and (view > 0 or m[0] == "settlement"):
				written[m[2]] = true
				_name(mc, m[2], 14, Color("#e8d6ac"))
	for r in Route.BEACONS:
		var b: Array = Route.BEACONS[r]
		if _in(b[2], known) and _w.has_point(b[2]):
			var c := _to_chart(b[2])
			var on := GameState.has_flag(b[0])
			for q in 3:
				draw_arc(c, 6.0 + q * 4.0, -2.2, -0.9, 8, Color("#ffcf7a", 1.0 - q * 0.25) if on else Style.DIM, 1.6)
			draw_circle(c, 2.6, Color("#ffcf7a") if on else Style.DIM)
	var here := _here()
	_hits.clear()
	for st in Route.stones(get_tree()):
		var p3: Vector3 = st["pos"]
		var p2 := Vector2(p3.x, p3.z)
		if not _w.has_point(p2) or not (Route.lit(st["label"]) or _in(p2, known)):
			continue
		var c := _to_chart(p2)
		var on := Route.lit(st["label"])
		var i := _hits.size()
		_hits.append([c, st])
		if i == _hover:
			draw_arc(c, 13.0, 0, TAU, 28, Style.GOLD, 2.0)
		draw_colored_polygon(PackedVector2Array([c + Vector2(-4, 6), c + Vector2(-3, -7), c + Vector2(0, -9), c + Vector2(3, -7), c + Vector2(4, 6)]), Color("#a9d8ff") if on else Color("#5d6a78"))
		if view > 0 or i == _hover:
			_taken.append(Rect2(c - Vector2(6, 10), Vector2(12, 18)))
			if (on and not written.has(st["label"])) or i == _hover:
				_name(c, st["label"], 13, Color("#bfe0ff") if on else Color("#7f8b98"), i == _hover)
	for n in later:
		_name(n[0], n[1], n[2], n[3])
	# Tasks, on the chart and listed beside it.
	var y := 100.0
	_text(Vector2(tx + 18, y), "THE ROAD AHEAD", 15, Style.GOLD)
	y += 24
	for qid in Quests.active_quests():
		var def: Dictionary = ContentDB.quests.get(qid, {})
		var stages: Array = def.get("stages", [])
		var i := Quests.stage_index(qid)
		if i >= stages.size():
			continue
		var main := String(def.get("type", "")) == "main"
		var col2 := Color("#ffd27a") if main else Color("#bcd3a2")
		if y < vs.y - 250:
			_text(Vector2(tx + 18, y), ("â—† " if main else "â—‡ ") + String(def.get("title", qid)), 15, col2)
			y += 4
			y += draw_wrap(Vector2(tx + 34, y), Quests.current_stage_text(qid), side - 40, 13, Style.MUTED) + 24
		if (stages[i] as Dictionary).has("map"):
			var mp: Array = stages[i]["map"]
			var wp := Vector2(float(mp[0]), float(mp[1]))
			if _w.has_point(wp):
				var c2 := _to_chart(wp)
				var d := 7.0 if main else 5.0
				draw_colored_polygon(PackedVector2Array([c2 + Vector2(0, -d), c2 + Vector2(d, 0), c2 + Vector2(0, d), c2 + Vector2(-d, 0)]), col2)
	y = vs.y - 226.0
	draw_line(Vector2(tx + 18, y - 18), Vector2(vs.x - 40, y - 18), Color(Style.LINE, 0.6))
	for e in [["stone", "Waystone (pale when kindled)"], ["settlement", "Settlement"], ["dungeon", "Deep place"], ["sight", "Landmark"], ["way", "Road between regions"], ["short", "Shortcut"], ["beacon", "Route beacon"]]:
		var c := Vector2(tx + 26, y - 4)
		if e[0] == "stone":
			draw_colored_polygon(PackedVector2Array([c + Vector2(-3, 5), c + Vector2(-2, -5), c + Vector2(0, -7), c + Vector2(2, -5), c + Vector2(3, 5)]), Color("#a9d8ff"))
		elif e[0] == "beacon":
			draw_arc(c, 6, -2.2, -0.9, 8, Color("#ffcf7a"), 1.6)
			draw_circle(c, 2.4, Color("#ffcf7a"))
		else:
			_mark(e[0], c, "")
		_text(Vector2(tx + 42, y), e[1], 13, Style.MUTED)
		y += 20
	if is_instance_valid(game.player):
		var pp: Vector3 = game.player.global_position
		if _w.has_point(Vector2(pp.x, pp.z)):
			var c3 := _to_chart(Vector2(pp.x, pp.z))
			var fwd: Vector3 = -(game.player as Node3D).global_basis.z
			var f := Vector2(fwd.x, fwd.z).normalized() if Vector2(fwd.x, fwd.z).length() > 0.01 else Vector2.UP
			var sd := Vector2(-f.y, f.x)
			draw_colored_polygon(PackedVector2Array([c3 + f * 12.0, c3 - f * 7.0 + sd * 7.0, c3 - f * 3.0, c3 - f * 7.0 - sd * 7.0]), Color("#d8453c"))
	var line := "Tab  region       M  close       J  journal"
	if _hover >= 0 and _hover < _hits.size():
		var to: Dictionary = _hits[_hover][1]
		var why: String = Route.why_not(here, to) if _msg == "" else _msg
		line = "%s.  %s" % [to["label"], "F  travel here" if why == "" else why]
	elif not here.is_empty():
		line = "You are at %s. Choose another waystone with the arrows or the mouse." % here["label"]
	_text(Vector2(40, vs.y - 26), line, 16, Style.IVORY)

func draw_wrap(p: Vector2, s: String, w: float, size: int, col: Color) -> float:
	draw_multiline_string(_f, p + Vector2(0, size + 2), s, HORIZONTAL_ALIGNMENT_LEFT, w, size, 4, col)
	return _f.get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, w, size).y

## Country as a hand would shade it: soft fill, uneven outline.
func _land(r: Rect2, col: Color, under: bool) -> void:
	var pts := PackedVector2Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(r.size)
	var h := r.size * 0.5
	for i in 44:              # a worn-cornered shape, shaken a little
		var t := TAU * i / 44.0
		var c := cos(t)
		var q := sin(t)
		var j := 1.0 + rng.randf_range(-0.035, 0.02)
		pts.append(r.get_center() + Vector2(signf(c) * pow(absf(c), 0.42) * h.x, signf(q) * pow(absf(q), 0.42) * h.y) * j)
	draw_colored_polygon(pts, Color(col, 0.13 if under else 0.24))
	pts.append(pts[0])
	draw_polyline(pts, Color(col, 0.45 if under else 0.85), 1.0 if under else 1.4)

func _mark(kind: String, c: Vector2, label: String) -> void:
	var col := Color("#e8d6ac")
	match kind:
		"settlement":
			for dx in [-6.0, 1.0]:
				draw_rect(Rect2(c + Vector2(dx, -2), Vector2(6, 6)), col)
				draw_colored_polygon(PackedVector2Array([c + Vector2(dx - 1, -2), c + Vector2(dx + 3, -7), c + Vector2(dx + 7, -2)]), col)
		"dungeon":
			draw_arc(c + Vector2(0, 1), 6.0, PI, TAU, 12, col, 2.0)
			draw_line(c + Vector2(-6, 1), c + Vector2(-6, 6), col, 2.0)
			draw_line(c + Vector2(6, 1), c + Vector2(6, 6), col, 2.0)
		"sight":
			for i in 4:
				var a := PI * i / 4.0
				draw_line(c - Vector2.from_angle(a) * 6.0, c + Vector2.from_angle(a) * 6.0, col, 1.4)
		"way":
			draw_arc(c, 6.0, 0, TAU, 20, col, 1.6)
			draw_circle(c, 2.0, col)
		"short":
			draw_dashed_line(c + Vector2(-7, 4), c + Vector2(7, -4), Color("#bcd3a2"), 2.0, 4.0)
	if label != "":
		_text(c + Vector2(11, -6), label, 13, col)

func _in(p: Vector2, rects: Array) -> bool:
	for r in rects:
		if (r as Rect2).has_point(p):
			return true
	return false

func _poly(points: Array, col: Color, width: float, known: Array) -> void:
	for i in range(points.size() - 1):
		if (_in(points[i], known) or _in(points[i + 1], known)) and _w.has_point(points[i]) and _w.has_point(points[i + 1]):
			draw_line(_to_chart(points[i]), _to_chart(points[i + 1]), Color(col, 0.75), width)
