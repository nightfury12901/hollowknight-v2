extends Control
## In-engine cinematics: letterbox, a scripted camera over the real 3D world, memory-ghosts of
## the Seven re-enacting a moment, narrated subtitles. Skippable (F, Enter or Esc).
##
## play(id, shots, live, done): `shots` is an Array of Dictionaries:
##   dur    seconds on this shot
##   from   [camera position, look-at point];  to: [camera position, look-at point] (optional)
##   text   subtitle for the shot ("" for none); who: optional speaker line above it
##   start  Callable run when the shot begins (spawn and tween ghosts, effects)
## live = true keeps the world simulating (boss scenes); otherwise the world is held still.
## Story cinematics play once: the flag "cine.<id>.seen" is set when they finish or are skipped.

const GHOST_SHADER := preload("res://assets/shaders/ghost.gdshader")
const SCAN_FIGURE := "res://assets/megascans/sanctuary/roman_statue.glb"
const Monuments := preload("res://scripts/world/sanctuary/monuments.gd")
const RAISED := Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0))    # blade (-Z) up
const PLANTED := Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))   # blade (-Z) down

var game
var active := false
var live := false
var cine_id := ""
var shots: Array = []
var shot_i := -1
var shot_t := 0.0
var on_done: Callable
var bar_k := 0.0
var top_bar: ColorRect
var bottom_bar: ColorRect
var sub: Label
var who: Label
var hint: Label
var cam_xf := Transform3D.IDENTITY
var ghosts: Array = []
var hidden_ui: Array = []
var _figure: PackedScene

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	z_index = 50
	top_bar = _bar()
	bottom_bar = _bar()
	who = _label(18, Color("#ffd27a"))
	sub = _label(24, Color("#efe6d4"))
	hint = _label(13, Color(0.8, 0.78, 0.72, 0.6))
	hint.text = "F / ENTER  SKIP"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	visible = false

func _bar() -> ColorRect:
	var b := ColorRect.new()
	b.color = Color.BLACK
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(b)
	return b

func _label(size_px: int, col: Color) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size_px)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l

static func seen(id: String) -> bool:
	return GameState.has_flag("cine." + id + ".seen")

func play(id: String, shot_list: Array, live_world: bool = false, done: Callable = Callable()) -> void:
	if active:
		_finish(false)
	cine_id = id
	shots = shot_list
	live = live_world
	on_done = done
	shot_i = -1
	shot_t = 0.0
	active = true
	visible = true
	cam_xf = game.camera.global_transform
	game.motion_lock = true
	if is_instance_valid(game.player):
		game.player.velocity = Vector3.ZERO
	# Hide the HUD (everything except the world view and this overlay).
	hidden_ui.clear()
	for c in game.get_children():
		if c == self or not (c is CanvasItem) or not (c as CanvasItem).visible:
			continue
		if c is Control and (c as Node).is_ancestor_of(game.render_viewport):
			continue
		if c is SubViewportContainer or c is SubViewport or c is TextureRect:
			continue
		(c as CanvasItem).visible = false
		hidden_ui.append(c)
	_next_shot()

func skip() -> void:
	if active:
		_finish(true)

func _next_shot() -> void:
	shot_i += 1
	shot_t = 0.0
	if shot_i >= shots.size():
		_finish(false)
		return
	var s: Dictionary = shots[shot_i]
	sub.text = String(s.get("text", ""))
	who.text = String(s.get("who", ""))
	var cb: Callable = s.get("start", Callable())
	if cb.is_valid():
		cb.call()

func _finish(skipped: bool) -> void:
	active = false
	visible = false
	game.motion_lock = false
	for c in hidden_ui:
		if is_instance_valid(c):
			(c as CanvasItem).visible = true
	hidden_ui.clear()
	clear_ghosts()
	if not cine_id.is_empty():
		GameState.set_flag("cine." + cine_id + ".seen")
	var cb := on_done
	on_done = Callable()
	if cb.is_valid():
		cb.call(skipped)

func _process(delta: float) -> void:
	if not active:
		bar_k = 0.0
		return
	delta = minf(delta, 0.1)
	bar_k = minf(1.0, bar_k + delta * 2.5)
	var w := size.x
	var h := size.y
	var bh := h * 0.12 * _ease(bar_k)
	top_bar.position = Vector2.ZERO
	top_bar.size = Vector2(w, bh)
	bottom_bar.position = Vector2(0.0, h - bh)
	bottom_bar.size = Vector2(w, bh)
	sub.position = Vector2(w * 0.1, h - bh + 4.0)
	sub.size = Vector2(w * 0.8, bh - 8.0)
	who.position = Vector2(w * 0.1, h - bh - 34.0)
	who.size = Vector2(w * 0.8, 30.0)
	hint.position = Vector2(w - 260.0, bh * 0.5 - 10.0)
	hint.size = Vector2(240.0, 20.0)
	if shot_i < 0 or shot_i >= shots.size():
		return
	var s: Dictionary = shots[shot_i]
	var dur := maxf(float(s.get("dur", 3.0)), 0.1)
	shot_t += delta
	var k := _ease(clampf(shot_t / dur, 0.0, 1.0))
	var a := clampf(shot_t / 0.5, 0.0, 1.0) * clampf((dur - shot_t) / 0.5, 0.0, 1.0)
	sub.modulate.a = a
	who.modulate.a = a
	var fr: Array = s.get("from", [])
	if fr.size() == 2:
		var to: Array = s.get("to", fr)
		var pos: Vector3 = (fr[0] as Vector3).lerp(to[0], k)
		var look: Vector3 = (fr[1] as Vector3).lerp(to[1], k)
		if pos.distance_to(look) > 0.01:
			cam_xf = Transform3D(Basis.looking_at(look - pos, Vector3.UP), pos)
	if is_instance_valid(game.camera):
		game.camera.global_transform = cam_xf
	if shot_t >= dur:
		_next_shot()

static func _ease(x: float) -> float:
	return x * x * (3.0 - 2.0 * x)

## True for keys that skip. The game routes input here first while a cinematic plays.
func handle_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_F, KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE]:
			skip()

# --- Ghosts -------------------------------------------------------------------------------------
## A memory-ghost of one of the Seven at `pos` facing `yaw_deg`. sword: founder sword index (or
## -1); hold: "raised" (blade up), "planted" (point down before it), "out" (held level), "none".
func ghost(pos: Vector3, yaw_deg: float, height: float = 2.4, sword: int = -1, hold: String = "planted") -> Node3D:
	if _figure == null and ResourceLoader.exists(SCAN_FIGURE):
		_figure = load(SCAN_FIGURE)
	var root := Node3D.new()
	root.position = pos
	root.rotation_degrees.y = yaw_deg
	game.world_root.add_child(root)
	var mat := ShaderMaterial.new()
	mat.shader = GHOST_SHADER
	mat.set_shader_parameter("alpha", 0.0)
	root.set_meta("mat", mat)
	if _figure != null:
		var fig := _figure.instantiate() as Node3D
		for c in fig.find_children("*", "CollisionObject3D", true, false):
			c.queue_free()
		var top := 0.1
		for m in fig.find_children("*", "MeshInstance3D", true, false):
			top = maxf(top, (m as MeshInstance3D).get_aabb().end.y)
			(m as MeshInstance3D).material_override = mat
			(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		fig.scale = Vector3.ONE * (height / top)
		root.add_child(fig)
	else:
		var cap := MeshInstance3D.new()
		var cm := CapsuleMesh.new()
		cm.height = height
		cm.radius = height * 0.16
		cap.mesh = cm
		cap.material_override = mat
		cap.position.y = height * 0.5
		root.add_child(cap)
	if sword >= 0:
		var parts: Dictionary = Monuments._sword_parts(sword)
		if not parts.is_empty():
			var sw := Node3D.new()
			sw.name = "Sword"
			root.add_child(sw)
			var L := height * 0.52
			match hold:
				# Sword space: the blade runs along -Z.
				"raised":
					sw.transform = Transform3D(RAISED.scaled(Vector3.ONE * L), Vector3(0.18 * height, height * 0.62, -0.05 * height))
				"out":
					sw.transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * L), Vector3(0.16 * height, height * 0.58, -0.2 * height))
				_:
					sw.transform = Transform3D(PLANTED.scaled(Vector3.ONE * L), Vector3(0.0, height * 0.5, -0.3 * height))
			for part in ["Blade", "Hilt"]:
				var mi := MeshInstance3D.new()
				mi.mesh = parts[part]
				mi.material_override = mat
				sw.add_child(mi)
	ghosts.append(root)
	return root

func fade_ghost(gh: Node3D, to_alpha: float, seconds: float) -> void:
	if not is_instance_valid(gh):
		return
	var mat: ShaderMaterial = gh.get_meta("mat")
	var tw := create_tween()
	tw.tween_method(func(v: float): mat.set_shader_parameter("alpha", v), float(mat.get_shader_parameter("alpha")), to_alpha, seconds)

func move_ghost(gh: Node3D, to_pos: Vector3, seconds: float) -> void:
	if is_instance_valid(gh):
		create_tween().tween_property(gh, "position", to_pos, seconds).set_trans(Tween.TRANS_SINE)

func turn_ghost(gh: Node3D, to_yaw: float, seconds: float) -> void:
	if is_instance_valid(gh):
		create_tween().tween_property(gh, "rotation_degrees:y", to_yaw, seconds).set_trans(Tween.TRANS_SINE)

func raise_sword(gh: Node3D, seconds: float) -> void:
	if not is_instance_valid(gh):
		return
	var sw := gh.get_node_or_null("Sword") as Node3D
	if sw == null:
		return
	var h: float = sw.transform.basis.get_scale().x / 0.52
	var want := Transform3D(RAISED.scaled(Vector3.ONE * h * 0.52), Vector3(0.18 * h, h * 0.62, -0.05 * h))
	create_tween().tween_property(sw, "transform", want, seconds).set_trans(Tween.TRANS_SINE)

func clear_ghosts() -> void:
	for gh in ghosts:
		if is_instance_valid(gh):
			(gh as Node).queue_free()
	ghosts.clear()
