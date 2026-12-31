extends Control
## Destination guidance: a small diamond over the current main-quest stage's destination, with
## its name and distance. It marks only where to go (a place or a person), never the route and
## never a puzzle's answer. Off screen it sits on the edge, pointing the way. Stages give it in
## data as "goal": [x, y or null (ground), z, "label"], and optionally "goal_after":
## [flag, x, y, z, "label"] once that flag is set (e.g. past a door). Toggle with G.

const Hud := preload("res://scripts/ui/hud.gd")

var game
var enabled := true
var _cache_key := ""
var _pos := Vector3.ZERO
var _label := ""
var _has := false
var _side: Array = []      # [position, label] of side quests that give a place to go, when they are near enough to walk to
var _side_t := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(delta: float) -> void:
	_resolve()
	_side_t -= delta
	if _side_t <= 0.0:
		_side_t = 0.5
		_resolve_side()
	queue_redraw()

func _unhandled_key_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k != null and k.pressed and not k.echo and k.keycode == KEY_G:
		enabled = not enabled
		if game != null and game.has_method("show_toast"):
			game.show_toast("Destination marker " + ("on" if enabled else "off") + " (G)", Color("#ffd27a"), 2.0)

func _resolve() -> void:
	_has = false
	var stage := {}
	for qid in Quests.active_quests():
		var def: Dictionary = ContentDB.quests.get(qid, {})
		if String(def.get("type", "")) != "main":
			continue
		var stages: Array = def.get("stages", [])
		var i: int = Quests.stage_index(qid)
		if i < stages.size() and (stages[i] as Dictionary).has("goal"):
			stage = stages[i]
			# The furthest-along main quest wins (later regions list after earlier ones).
	if stage.is_empty():
		return
	var g: Array = stage["goal"]
	var after: Array = stage.get("goal_after", [])
	if not after.is_empty() and GameState.has_flag(String(after[0])):
		g = after.slice(1)
	var key := str(g)
	if key != _cache_key:
		_cache_key = key
		_label = String(g[3])
		_pos = Vector3(float(g[0]), 0.0, float(g[2]))
		if g[1] == null:
			_pos.y = _ground(_pos.x, _pos.z)
		else:
			_pos.y = float(g[1])
	_has = true

func _resolve_side() -> void:
	_side = []
	if game == null or not is_instance_valid(game.player):
		return
	for qid in Quests.active_quests():
		var def: Dictionary = ContentDB.quests.get(qid, {})
		var stages: Array = def.get("stages", [])
		var i: int = Quests.stage_index(qid)
		if String(def.get("type", "")) == "main" or i >= stages.size() or not (stages[i] as Dictionary).has("goal"):
			continue
		var g: Array = stages[i]["goal"]
		var p := Vector3(float(g[0]), float(g[1]), float(g[2]))
		var d: float = game.player.global_position.distance_to(p)
		if d < 150.0 and d > 6.0 and absf(game.player.global_position.y - p.y) < 16.0:
			_side.append([p, String(g[3])])

func _ground(x: float, z: float) -> float:
	if game == null or not is_instance_valid(game.player):
		return 0.0
	var space: PhysicsDirectSpaceState3D = game.player.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, 300.0, z), Vector3(x, -300.0, z))
	q.exclude = [game.player.get_rid()]
	var hit := space.intersect_ray(q)
	return float((hit.get("position", Vector3(x, 0.0, z)) as Vector3).y)

## The way onward can wait: a marker over a fight only hides the blows.
func _fighting() -> bool:
	if not String(game.current_encounter).is_empty() and not game.enemy_dead:
		return true
	var dir: Variant = game.get("combat_dir")
	return dir != null and dir.fighting()

func _draw() -> void:
	if not enabled or game == null or game.camera == null or not is_instance_valid(game.player):
		return
	if game.has_method("ui_open") and game.ui_open():
		return
	if _fighting():
		return
	for m in _side:
		_mark(m[0], m[1], Color("#a9cdf0", 0.7), 4.0)
	if _has:
		_mark(_pos, _label, Color("#e6c27a", 0.8), 5.5)

func _mark(at: Vector3, label: String, col: Color, r: float) -> void:
	var cam: Camera3D = game.camera
	var vp: SubViewport = game.render_viewport
	var scale := size / Vector2(vp.size)
	var target := at + Vector3(0.0, 2.2, 0.0)
	var dist: float = game.player.global_position.distance_to(at)
	var behind := cam.is_position_behind(target)
	var sp: Vector2 = cam.unproject_position(target) * scale
	var margin := 46.0
	var rect := Rect2(Vector2(margin, margin + 40.0), size - Vector2(margin * 2.0, margin * 2.0 + 60.0))
	var on_screen := not behind and rect.has_point(sp)
	var font: Font = Hud.font()
	if on_screen:
		_diamond(sp, r, col)
		var txt := label + "  " + str(roundi(dist)) + " m"
		var w := font.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
		draw_string_outline(font, sp + Vector2(-w * 0.5, -14.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 4, Color(0, 0, 0, 0.85))
		draw_string(font, sp + Vector2(-w * 0.5, -14.0), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, col)
		return
	# Off screen: an arrowhead on the edge, toward the destination.
	var c := size * 0.5
	var d := sp - c
	if behind:
		d = -d
	if d.length() < 1.0:
		d = Vector2(0, 1)
	d = d.normalized()
	var t := INF
	for axis in [0, 1]:
		var comp: float = d[axis]
		if absf(comp) > 0.0001:
			var lim: float = (rect.end[axis] if comp > 0.0 else rect.position[axis])
			t = minf(t, (lim - c[axis]) / comp)
	var p := c + d * t
	var n := Vector2(-d.y, d.x)
	draw_colored_polygon(PackedVector2Array([p + d * 10.0, p - d * 6.0 + n * 8.0, p - d * 6.0 - n * 8.0]), col)
	var txt2 := str(roundi(dist)) + " m"
	var w2 := font.get_string_size(txt2, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
	var lp := p - d * 26.0 + Vector2(-w2 * 0.5, 4.0)
	lp.x = clampf(lp.x, 8.0, size.x - w2 - 8.0)
	draw_string_outline(font, lp, txt2, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, 4, Color(0, 0, 0, 0.85))
	draw_string(font, lp, txt2, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, col)

func _diamond(p: Vector2, r: float, col: Color) -> void:
	draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r - 2), p + Vector2(r + 2, 0), p + Vector2(0, r + 2), p + Vector2(-r - 2, 0)]), Color(0, 0, 0, 0.7))
	draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r), p + Vector2(r, 0), p + Vector2(0, r), p + Vector2(-r, 0)]), col)
