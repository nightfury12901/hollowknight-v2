extends Control
## In-engine cinematics: letterbox, a scripted camera over the real 3D world, memory-ghosts of
## the Seven re-enacting a moment, narrated subtitles. Skippable (F, Enter or Esc).
##
## play(id, shots, live, done): `shots` is an Array of Dictionaries:
##   dur    seconds on this shot
##   from   [camera position, look-at point];  to: [camera position, look-at point] (optional)
##   text   subtitle for the shot ("" for none); who: optional speaker line above it
##   start  Callable run when the shot begins (spawn and tween ghosts, effects)
## A shot may also say (every one is optional):
##   fov    degrees, or [from, to]              hand  how much the camera breathes (0 = on a stand, 1 = held)
##   roll   degrees                             ease  "smooth" (default) | "out" | "in" | "line"
##   blur   [what is sharp in metres, how soft] near things sharp, the rest not
##   look   func(t, k) -> [position, look-at]   a camera that follows something
##   tick   func(t, k, delta)                   run every frame of the shot
##   lines  [[at second, who, words, seconds], ...]   spoken (subtitle.gd)
##   cues   [[at second, Callable], ...]
##   fade   [seconds up out of black, seconds down into it]
##   ink    how the picture is treated while it lasts (ink.gd look())
##   bars   false = no black bars (the first moment, the last)
## Kael himself: kael(clip, loop, speed, from) moves him in a scene; kael("") gives him back.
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
var black: ColorRect
var actors: Array = []
var after: Array = []           # Callables: put right whatever a scene moved, however it ends
var title_l: Label
var _cues := {}
var _lens: CameraAttributesPractical
var _was_lens: CameraAttributes
var _was_fov := 60.0
var _film: VideoStreamPlayer      # a shot of somewhere else: {"film": path, "tint": Color, "light": where on the picture a light comes down}
var _glow: TextureRect
var _new := false               # a scene of the new kind: its own lens, breath and subtitles
var _clock := 0.0
var _key: OmniLight3D            # a soft light that comes up when the lens is close to him
var _near_on := false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	z_index = 50
	black = _bar()
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	black.modulate.a = 0.0
	top_bar = _bar()
	bottom_bar = _bar()
	who = _label(18, Color("#ffd27a"))
	sub = _label(24, Color("#efe6d4"))
	hint = _label(13, Color(0.8, 0.78, 0.72, 0.6))
	hint.text = "F / ENTER  SKIP"
	title_l = _label(64, Color("#efe6d4"))
	title_l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title_l.add_theme_font_override("font", preload("res://scripts/ui/hud.gd").font())
	title_l.modulate.a = 0.0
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
	Interactable.hush = true
	for it in get_tree().get_nodes_in_group("interactables"):
		if it.get("_marker") != null: it._marker.visible = false
	bar_k = 0.0
	black.modulate.a = 0.0
	title_l.modulate.a = 0.0
	_new = false
	_clock = 0.0
	_was_fov = game.camera.fov
	_was_lens = game.camera.attributes
	cam_xf = game.camera.global_transform
	game.motion_lock = true
	_near(true)
	if is_instance_valid(game.player):
		game.player.velocity = Vector3.ZERO
	# Hide the HUD (everything except the world view and this overlay).
	hidden_ui.clear()
	for c in game.get_children():
		if c == self or c == game.get("subs") or not (c is CanvasItem) or not (c as CanvasItem).visible:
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
	_cues.clear()
	_new = s.has("fov") or s.has("hand") or s.has("look") or s.has("lines") or s.has("cues") or s.has("fade") or s.has("blur")
	if s.has("ink") and game.combat != null:
		game.combat.ink.look(s["ink"])
	_show_film(s)
	var cb: Callable = s.get("start", Callable())
	if cb.is_valid():
		cb.call()

func _show_film(s: Dictionary) -> void:
	if is_instance_valid(_film):
		_film.queue_free()
		_film = null
	if not s.has("film") or not ResourceLoader.exists(s["film"]):
		return
	_film = VideoStreamPlayer.new()
	_film.stream = load(s["film"])
	_film.expand = true
	_film.volume_db = -80.0
	_film.modulate = s.get("tint", Color.WHITE)
	_film.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_film.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_film)
	move_child(_film, 0)
	_film.play()
	if s.has("light"):      # [x, y of the picture, colour]
		var gr := Gradient.new()
		gr.set_color(0, Color(1, 1, 1, 1))
		gr.set_color(1, Color(1, 1, 1, 0))
		gr.add_point(0.12, Color(1, 1, 1, 0.55))
		gr.add_point(0.4, Color(1, 1, 1, 0.12))
		var gt := GradientTexture2D.new()
		gt.gradient = gr
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(1.0, 0.5)
		_glow = TextureRect.new()
		_glow.texture = gt
		_glow.modulate = Color(s["light"][2], 0.0)
		var add_ := CanvasItemMaterial.new()
		add_.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_glow.material = add_
		_glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_film.add_child(_glow)

func _light_home(s: Dictionary, u: float) -> void:      # it comes down out of the sky, and is let go of
	if not is_instance_valid(_film) or not is_instance_valid(_glow) or not s.has("light"): return
	var e: Array = s["light"]
	var x := clampf(u / 0.55, 0.0, 1.0)
	var y := lerpf(-0.15, float(e[1]), 1.0 - pow(1.0 - x, 2.2))
	var r := size.y * (0.16 + 1.7 * smoothstep(0.55, 0.9, u))
	_glow.size = Vector2(r, r)
	_glow.position = Vector2(size.x * lerpf(0.5, float(e[0]), x), size.y * y) - _glow.size * 0.5
	_glow.modulate = Color(e[2], 1.0 - smoothstep(0.6, 1.0, u))

func _finish(skipped: bool) -> void:
	_show_film({})
	print("CINEMATIC ", cine_id, " ends at shot ", shot_i + 1, " of ", shots.size(), " skipped" if skipped else "")
	active = false
	visible = false
	Interactable.hush = false
	game.motion_lock = false
	if is_instance_valid(game.camera):
		game.camera.fov = _was_fov
		game.camera.attributes = _was_lens
	if game.combat != null and game.combat.ink != null:
		game.combat.ink.look({})
	if skipped and game.get("subs") != null:
		game.subs.clear()
	if game.get("subs") != null:
		game.subs.lift = 0.0
	kael("")
	_near(false)
	for cb_ in after:
		(cb_ as Callable).call()
	after.clear()
	for a in actors:
		if is_instance_valid(a):
			(a as Node).queue_free()
	actors.clear()
	# Never a snap: whatever was on the screen, play comes up out of black.
	if (skipped or black.modulate.a > 0.3) and is_instance_valid(game.get("fade_rect")) and _clock > 0.2:
		var fr: ColorRect = game.fade_rect
		fr.color.a = 1.0
		fr.create_tween().tween_property(fr, "color:a", 0.0, 0.55)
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
	_clock += delta
	var now_: Dictionary = shots[shot_i] if shot_i >= 0 and shot_i < shots.size() else {}
	bar_k = move_toward(bar_k, 1.0 if bool(now_.get("bars", true)) else 0.0, delta * 2.5)
	if game.get("subs") != null:
		game.subs.lift = _ease(bar_k)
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
	var u := clampf(shot_t / dur, 0.0, 1.0)
	var k := _ease(u)
	match String(s.get("ease", "")):
		"out": k = 1.0 - pow(1.0 - u, 3.0)
		"in": k = u * u
		"line": k = u
	var a := clampf(shot_t / 0.5, 0.0, 1.0) * clampf((dur - shot_t) / 0.5, 0.0, 1.0)
	sub.modulate.a = a
	who.modulate.a = a
	for i in (s.get("cues", []) as Array).size():
		var q: Array = s["cues"][i]
		if shot_t >= float(q[0]) and not _cues.has("c%d" % i):
			_cues["c%d" % i] = true
			(q[1] as Callable).call()
			if not active or shots.is_empty() or shot_i >= shots.size() or shots[shot_i] != s:
				return
	for i in (s.get("lines", []) as Array).size():
		var q: Array = s["lines"][i]
		if shot_t >= float(q[0]) and not _cues.has("l%d" % i):
			_cues["l%d" % i] = true
			if game.get("subs") != null:
				game.subs.say(q[1], q[2], float(q[3]) if q.size() > 3 else 0.0)
	if not live and _new:      # the world stands still, but he does not
		_keep_kael(delta)
	_light_home(s, u)
	if s.has("tick"):
		(s["tick"] as Callable).call(shot_t, k, delta)
	var pos := cam_xf.origin
	var aim := pos - cam_xf.basis.z
	var moved := false
	if s.has("look"):
		var pl: Array = (s["look"] as Callable).call(shot_t, k)
		pos = pl[0]
		aim = pl[1]
		moved = true
	else:
		var fr: Array = s.get("from", [])
		if fr.size() == 2:
			var to: Array = s.get("to", fr)
			pos = (fr[0] as Vector3).lerp(to[0], k)
			aim = (fr[1] as Vector3).lerp(to[1], k)
			moved = true
	if moved and pos.distance_to(aim) > 0.01:
		var d := (aim - pos).normalized()
		cam_xf = Transform3D(Basis.looking_at(d, Vector3.UP if absf(d.y) < 0.995 else Vector3.FORWARD), pos)
	var out := cam_xf
	if _new:
		var br := float(s.get("hand", 0.5))
		var t := _clock
		var turn_ := Basis.from_euler(Vector3(sin(t * 1.13) + 0.5 * sin(t * 2.71 + 1.0), sin(t * 0.83 + 2.0) + 0.5 * sin(t * 2.17), 0.4 * sin(t * 0.61)) * 0.0042 * br)
		out = Transform3D(out.basis * turn_ * Basis(Vector3.BACK, deg_to_rad(float(s.get("roll", 0.0)))), out.origin + out.basis * Vector3(sin(t * 0.91), sin(t * 1.37 + 0.7), 0.0) * 0.008 * br)
	if is_instance_valid(game.camera):
		game.camera.global_transform = out
		if s.has("fov"):
			var f = s["fov"]
			game.camera.fov = lerpf(float(f[0]), float(f[1]), k) if f is Array else float(f)
		elif _new:
			game.camera.fov = 45.0
		_focus(s)
		_lamp(s, delta)
	if s.has("fade"):
		var fi: Array = s["fade"]
		var up_ := clampf(1.0 - shot_t / maxf(0.01, float(fi[0])), 0.0, 1.0) if float(fi[0]) > 0.0 else 0.0
		var dn := clampf(1.0 - (dur - shot_t) / maxf(0.01, float(fi[1])), 0.0, 1.0) if float(fi[1]) > 0.0 else 0.0
		black.modulate.a = maxf(up_, dn)
	else:
		black.modulate.a = 0.0
	if s.has("dark"):
		black.modulate.a = float(s["dark"])
	if shot_t >= dur:
		_next_shot()

## In play he dissolves when the camera is pushed into him; a scene wants his face whole.
func _near(on: bool) -> void:
	if on == _near_on:
		return
	_near_on = on
	var km = game.get("kael_model")
	if km != null and km.has_method("close_up") and is_instance_valid(km.get("root")):
		km.close_up(km.root, on)
	if not on and is_instance_valid(_key):
		_key.queue_free()

## The gaffer: a shot may say  key: strength (0 = none). Otherwise it is there only in close-ups of him.
func _lamp(s: Dictionary, delta: float) -> void:
	var km = game.get("kael_model")
	if not _new or km == null or not km.has_method("head_at"):
		return
	var head: Vector3 = km.head_at()
	var cam: Camera3D = game.camera
	var to := cam.global_position - head
	var want := float(s.get("key", 1.0)) * 0.55 * (1.0 - smoothstep(1.2, 2.6, to.length()))
	if not is_instance_valid(_key):
		if want < 0.01:
			return
		_key = OmniLight3D.new()
		_key.omni_range = 2.6
		_key.omni_attenuation = 1.2
		_key.light_color = Color("#ffe9d2")
		_key.light_specular = 0.12
		_key.light_size = 0.0
		_key.light_energy = 0.0
		game.world_root.add_child(_key)
	_key.global_position = head + to.normalized() * 0.75 + cam.global_basis.x * 0.55 + cam.global_basis.y * 0.45
	_key.light_energy = lerpf(_key.light_energy, want, 1.0 - exp(-delta * 6.0))

## What is near is sharp and the rest is not (Forward+ only; the other renderer shows it all sharp).
func _focus(s: Dictionary) -> void:
	if not s.has("blur"):
		if game.camera.attributes != _was_lens:
			game.camera.attributes = _was_lens
		return
	if _lens == null:
		_lens = CameraAttributesPractical.new()
	if _was_lens is CameraAttributesPractical:
		_lens.exposure_multiplier = _was_lens.exposure_multiplier
	var b: Array = s["blur"]
	_lens.dof_blur_far_enabled = true
	_lens.dof_blur_far_distance = float(b[0])
	_lens.dof_blur_far_transition = float(b[0]) * 0.8
	_lens.dof_blur_near_enabled = b.size() > 2
	if b.size() > 2:
		_lens.dof_blur_near_distance = float(b[2])
		_lens.dof_blur_near_transition = float(b[2]) * 0.6
	_lens.dof_blur_amount = float(b[1])
	game.camera.attributes = _lens

## Words across the whole picture, once: title("THE HOLLOW CROWN", 3.5)
func title(text: String, secs: float) -> void:
	title_l.text = text
	title_l.add_theme_font_size_override("font_size", 64 if text.length() < 24 else 50)
	var tw := title_l.create_tween()
	tw.tween_property(title_l, "modulate:a", 1.0, 1.2)
	tw.tween_interval(maxf(0.1, secs - 2.2))
	tw.tween_property(title_l, "modulate:a", 0.0, 1.0)

# --- Kael in a scene ------------------------------------------------------------------------------
## He does `clip` until told otherwise. "" gives him back to the game.
func kael(clip: String, loop := true, speed := 1.0, from := 0.0, fade_ := "gesture") -> void:
	var km = game.get("kael_model")
	if km != null and km.has_method("act"):
		km.act(clip, loop, speed, from, fade_)

func face(shapes: Dictionary) -> void:
	var km = game.get("kael_model")
	if km != null and "mask" in km:
		km.mask = shapes

## Where the player's own camera will be when the scene lets go.
func play_view() -> Transform3D:
	var was: Transform3D = game.camera.global_transform
	active = false
	game._update_camera(1.0)
	active = true
	var x: Transform3D = game.camera.global_transform
	game.camera.global_transform = was
	return x

func put_kael(p: Vector3, yaw: float) -> void:      # p: his feet
	game.player.global_position = p + Vector3.UP * 0.9
	game.player.rotation.y = yaw
	game.player.velocity = Vector3.ZERO
	if game.get("kael_model") != null and "cape_live" in game.kael_model:
		game.kael_model.cape_live = false      # it hangs where he now is, not where he was

## One frame of a walk in a scene: steps and kerbs are eased, so neither he nor the cape jumps.
func step_kael(feet: Vector3, delta: float) -> void:
	var y: float = lerpf(game.player.global_position.y, feet.y + 0.9, 1.0 - exp(-delta * 9.0))
	game.player.global_position = Vector3(feet.x, y, feet.z)

func _keep_kael(delta: float) -> void:
	if game.get("kael_model") != null and is_instance_valid(game.player):
		game.kael_model.pose(delta)

## A body for this scene; it goes when the scene does.
func actor(kind: String, p: Vector3, yaw: float, clip := "Idle", look := "", size := 1.0, rim := Color(0.86, 0.88, 0.92)):
	var n = preload("res://scripts/story/aera.gd").new() if kind == "aera" else preload("res://scripts/story/actor.gd").new()
	game.world_root.add_child(n)
	n.process_mode = Node.PROCESS_MODE_ALWAYS
	if not (n.wear() if kind == "aera" else n.setup(kind, look, size, rim)):
		n.queue_free()
		return null
	n.at(p, yaw)
	n.play(clip, 0.0)
	actors.append(n)
	return n

func sound(name_: String, at_: Vector3, db := 0.0, pitch := 1.0) -> void:
	if game.combat != null:
		game.combat.sfx(name_, at_, db, pitch)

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
