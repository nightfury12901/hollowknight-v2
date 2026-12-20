extends Control
## World map (M): a top-down chart of the Last Sanctuary and Vareth drawn from the regions' own data.
## Only zones Kael has entered are drawn (their zone flag); roads, the river and the stream show
## inside discovered country. Markers: Kael (arrow), waystones in discovered zones, opened caches,
## and the current stage of every active quest (stage "map" position in the quest data; the main
## quest in gold, side quests in pale green).

signal closed

const VarethTerrain := preload("res://scripts/world/vareth/vareth_terrain.gd")
const WORLD_MIN := Vector2(-480.0, -210.0)
const WORLD_MAX := Vector2(140.0, 210.0)

var game: Node
var active := false
var _chart := Rect2()

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false

func open_map() -> void:
	active = true
	visible = true
	queue_redraw()

func close() -> void:
	active = false
	visible = false
	closed.emit()

func handle_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_M, KEY_ESCAPE]:
		close()

func _to_chart(p: Vector2) -> Vector2:
	var t := (p - WORLD_MIN) / (WORLD_MAX - WORLD_MIN)
	return _chart.position + t * _chart.size

func _zone_known(z: Dictionary) -> bool:
	var f := String(z.get("flag", ""))
	return f.is_empty() or GameState.has_flag(f)

func _draw() -> void:
	if game == null:
		return
	var vs := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, vs), Color(0.02, 0.02, 0.03, 0.82))
	var aspect := (WORLD_MAX.x - WORLD_MIN.x) / (WORLD_MAX.y - WORLD_MIN.y)
	var h := minf(vs.y * 0.82, vs.x * 0.86 / aspect)
	var w := h * aspect
	_chart = Rect2((vs - Vector2(w, h)) * 0.5 + Vector2(0, 14), Vector2(w, h))
	draw_rect(_chart.grow(10), Color("#1b1814"))
	draw_rect(_chart, Color("#2a261f"))
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(_chart.position.x, _chart.position.y - 18), "MAP  -  THE LAST SANCTUARY AND VARETH", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("#e4d9e9"))
	draw_string(font, Vector2(_chart.end.x - 220, _chart.position.y - 18), "[M] close", HORIZONTAL_ALIGNMENT_RIGHT, 220, 14, Color("#a89cb0"))
	var regions: Array = []
	if game.get("region") != null:
		regions.append([game.region, Color("#5a6478")])
	if game.get("vareth") != null:
		regions.append([game.vareth, Color("#4f6a44")])
	var known_rects: Array = []
	# Zones (outer areas first, rooms over them).
	for rc in regions:
		var reg = rc[0]
		var zs: Array = reg.zones.duplicate()
		zs.sort_custom(func(a, b): return (a["aabb"] as AABB).get_volume() > (b["aabb"] as AABB).get_volume())
		for z in zs:
			if not _zone_known(z) or String(z["name"]).contains(" / "):
				continue
			var box: AABB = z["aabb"]
			var a := _to_chart(Vector2(box.position.x, box.position.z))
			var b := _to_chart(Vector2(box.end.x, box.end.z))
			var r := Rect2(a, b - a).abs()
			var col: Color = rc[1]
			var underground := box.end.y < 0.0
			draw_rect(r, Color(col.r, col.g, col.b, 0.28 if not underground else 0.18))
			draw_rect(r, Color(col.r, col.g, col.b, 0.8), false, 1.0)
			known_rects.append(Rect2(Vector2(box.position.x, box.position.z), Vector2(box.size.x, box.size.z)))
			if r.size.x > 40.0:
				draw_string(font, r.position + Vector2(4, 14), String(z["name"]), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 6, 11, Color("#d8d0c0") if not underground else Color("#b0a8c8"))
	# Roads, river and stream, only where the country is known.
	if game.get("vareth") != null:
		for road in VarethTerrain.ROADS:
			_poly(road, Color("#c8b48a"), 2.0, known_rects)
		_poly(VarethTerrain.RIVER, Color("#5aa0b8"), 4.0, known_rects)
		_poly(VarethTerrain.STREAM, Color("#5aa0b8"), 2.0, known_rects)
	# Waystones and caches.
	for n in get_tree().get_nodes_in_group("interactables"):
		var id := String(n.get("interact_id"))
		var p3: Vector3 = (n as Node3D).global_position
		var p2 := Vector2(p3.x, p3.z)
		if not _in_known(p2, known_rects):
			continue
		if id.begins_with("waystone:"):
			var c := _to_chart(p2)
			draw_rect(Rect2(c - Vector2(4, 4), Vector2(8, 8)), Color("#9fd0ff"))
			draw_string(font, c + Vector2(7, 4), id.substr(9), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("#9fd0ff"))
	# Quest markers.
	var row := 0
	for qid in Quests.active_quests():
		var def: Dictionary = ContentDB.quests.get(qid, {})
		var stages: Array = def.get("stages", [])
		var i := Quests.stage_index(qid)
		if i >= stages.size() or not (stages[i] as Dictionary).has("map"):
			continue
		var mp: Array = stages[i]["map"]
		var c2 := _to_chart(Vector2(float(mp[0]), float(mp[1])))
		var main := String(def.get("type", "")) == "main"
		var col2 := Color("#ffd27a") if main else Color("#b8e0a0")
		var d := 7.0 if main else 5.0
		draw_colored_polygon(PackedVector2Array([c2 + Vector2(0, -d), c2 + Vector2(d, 0), c2 + Vector2(0, d), c2 + Vector2(-d, 0)]), col2)
		draw_string(font, Vector2(_chart.position.x + 8, _chart.end.y - 10 - row * 16), ("◆ " if main else "◇ ") + String(def.get("title", qid)) + ": " + Quests.current_stage_text(qid), HORIZONTAL_ALIGNMENT_LEFT, _chart.size.x - 16, 12, col2)
		row += 1
	# Kael.
	if is_instance_valid(game.player):
		var pp: Vector3 = game.player.global_position
		var c3 := _to_chart(Vector2(pp.x, pp.z))
		var fwd3: Vector3 = -(game.player as Node3D).global_transform.basis.z
		var f := Vector2(fwd3.x, fwd3.z).normalized()
		if f == Vector2.ZERO:
			f = Vector2(0, -1)
		var side := Vector2(-f.y, f.x)
		draw_colored_polygon(PackedVector2Array([c3 + f * 10.0, c3 - f * 6.0 + side * 6.0, c3 - f * 3.0, c3 - f * 6.0 - side * 6.0]), Color("#e070ff"))
		draw_string(font, c3 + Vector2(10, -8), "Kael", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("#e070ff"))

func _in_known(p: Vector2, rects: Array) -> bool:
	for r in rects:
		if (r as Rect2).has_point(p):
			return true
	return false

func _poly(points: Array, col: Color, width: float, known: Array) -> void:
	for i in range(points.size() - 1):
		var a: Vector2 = points[i]
		var b: Vector2 = points[i + 1]
		if _in_known(a, known) or _in_known(b, known):
			draw_line(_to_chart(a), _to_chart(b), col, width)
