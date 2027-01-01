extends Control
## Combat overlay drawn over the final image: the lock-on reticle, health and poise bars over
## engaged foes, the execute prompt over a staggered foe, the Severance meter and the Shadow
## ability cooldowns. Projection matches the floaters (render viewport -> display scale).

const Hud := preload("res://scripts/ui/hud.gd")

var g
var press = preload("res://scripts/combat/press_mark.gd").new()

func setup(game) -> void:
	g = game
	press.g = game
	game.set_meta("press", press)
	name = "CombatHUD"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)

func _process(delta: float) -> void:
	if g != null and g.combat != null and is_instance_valid(g.player):
		press.tick(delta)
	queue_redraw()

func _proj(world: Vector3) -> Vector2:
	var display_size := get_viewport().get_visible_rect().size
	var render_size := Vector2(g.render_viewport.size)
	return g.camera.unproject_position(world) * (display_size / render_size)

func _draw() -> void:
	if g == null or g.combat == null or not is_instance_valid(g.camera) or g.ui_open():
		return
	var c = g.combat
	_focus(c)
	if press.on():      # over his shoulder, where his foe is seen past him: always the same place
		var over: Vector3 = g.player.global_position + Vector3.UP * (1.25 if c.stun_t <= 0.3 else 0.8)
		if not g.camera.is_position_behind(over):
			var vs_ := get_viewport().get_visible_rect().size
			var u_ := maxf(1.0, vs_.y / 720.0)
			var pp := _proj(over) + Vector2(0.0, -34.0 * u_)
			press.draw(self, Hud.font(), pp.clamp(Vector2(80, 120) * u_, vs_ - Vector2(80, 110) * u_), u_)
	var font: Font = Hud.font()
	# Foes: bars once engaged; the locked target always.
	if g.combat_dir != null:
		for f in g.combat_dir.foes:
			if not f.alive() or f.state in ["dormant"]:
				continue
			var top: Vector3 = f.body.global_position + Vector3.UP * (f.height() + 0.35)
			var far: float = g.player.global_position.distance_to(top)
			if g.camera.is_position_behind(top) or far > 26.0 or far > 13.0 and f.last_hit_t > 4.0 and c.lock_target != f:
				continue
			var sp := _proj(top)
			var w := 70.0 if float(f.T["mass"]) < 2.0 else 110.0
			draw_rect(Rect2(sp + Vector2(-w * 0.5 - 1.0, -1.0), Vector2(w + 2.0, 7.0)), Color(0.02, 0.015, 0.02, 0.72))
			draw_rect(Rect2(sp + Vector2(-w * 0.5, 0.0), Vector2(w * clampf(f.hp_lag / f.max_hp, 0.0, 1.0), 5.0)), Color(0.95, 0.85, 0.7, 0.85))
			draw_rect(Rect2(sp + Vector2(-w * 0.5, 0.0), Vector2(w * clampf(f.hp / f.max_hp, 0.0, 1.0), 5.0)), Color("#c83a2a"))
			_stance(sp + Vector2(0.0, 8.5), w, 1.0 if f.state in ["stagger", "executed"] else 1.0 - f.poise / float(f.T["poise"]), 3.0, 1.0)
			if f.armor > 0.0:
				draw_rect(Rect2(sp + Vector2(-w * 0.5, -4.0), Vector2(w * clampf(f.armor / float(f.T["armor"]), 0.0, 1.0), 3.0)), Color("#b8c4d0"))
			if f.umbral_t > 0.0:
				draw_circle(sp + Vector2(-w * 0.5 - 7.0, 3.0), 4.0, Color("#a35cff"))
			if f.buff_t > 0.0:
				_text(font, sp + Vector2(w * 0.5 + 4.0, 7.0), "EMPOWERED", 14, Color("#ffb850"))
			if f.executable() and f.body.global_position.distance_to(g.player.global_position) < 4.0:
				_text(font, sp + Vector2(0.0, -12.0), "[F]  EXECUTE", 20, Color("#ffe08a"), true)
				_mark(f.body.global_position + Vector3.UP * minf(1.3, f.height() * 0.55))
	# Lock-on reticle.
	if c.lock_target != null and c.lock_target.alive():
		var b: Node3D = c.lock_target.node()
		var mid := b.global_position + Vector3.UP * minf(1.3, float(c.lock_target.height()) * 0.55)
		if not g.camera.is_position_behind(mid):
			var p := _proj(mid)
			var r := 13.0
			var col := Color(1.0, 0.92, 0.7, 0.9)
			for k in range(4):
				var a := PI * 0.25 + PI * 0.5 * float(k)
				var dir := Vector2(cos(a), sin(a))
				draw_line(p + dir * r, p + dir * (r + 7.0), col, 2.0)
			draw_circle(p, 2.5, col)
	# Bottom centre: Umbra and what it can pay for; the fragment's own gauge above it.
	var vs := get_viewport().get_visible_rect().size
	var ui := maxf(1.0, vs.y / 720.0)
	var base := Vector2(vs.x * 0.5, vs.y - 54.0 * ui)
	if not g.current_encounter.is_empty() and g.combat.huge > 0.4:      # the middle belongs to Kael's feet and the ground he reads
		base = Vector2(vs.x - 150.0 * ui, vs.y - 48.0 * ui)
	var mw := 200.0 * ui
	var near := false
	for t in c.targets():
		near = near or c.gap_to(t) < 20.0
	_show = move_toward(_show, 1.0 if near or c.guard or c.arts.umbra < 55.0 or c.sev_t > 0.0 else 0.0, get_process_delta_time() * 2.0)
	# Kael's own stance: grows out from the middle while it is under strain, gone when he is fresh.
	if c.posture > 1.0 or c.guard_break_t > 0.0:
		_stance(Vector2(vs.x * 0.5, vs.y - 24.0 * ui), 300.0 * ui, 1.0 if c.guard_break_t > 0.0 else c.posture / 100.0, 5.0 * ui, clampf(c.posture / 12.0, 0.0, 1.0) if c.guard_break_t <= 0.0 else 1.0)
	if _show > 0.02:
		var al := _show
		var col: Color = c.arts.color()
		var pr := Rect2(base + Vector2(-mw * 0.5, 0.0), Vector2(mw, 5.0 * ui))
		draw_rect(pr.grow(2.0), Color(0.035, 0.03, 0.04, 0.72 * al))
		draw_rect(Rect2(pr.position, Vector2(mw * c.arts.umbra / 100.0, pr.size.y)), Color(col.darkened(0.25), al))
		# A notch for each art he knows: lit once there is enough to throw it.
		for id in ["grasp", "void_slash", "burst"]:
			if c.has_tech(id):
				var need: float = c.arts.cost(id)
				var ok: bool = c.arts.umbra >= need and float(c.cds[id]) <= 0.0
				draw_rect(Rect2(pr.position + Vector2(mw * need / 100.0 - ui, -2.0 * ui), Vector2(2.0 * ui, pr.size.y + 4.0 * ui)), Color(0.97, 0.92, 1.0, al) if ok else Color(0.45, 0.4, 0.5, al))
		if c.sev_t > 0.0:
			draw_rect(Rect2(pr.position - Vector2(0, 7.0 * ui), Vector2(mw * clampf(c.sev_t / 12.0, 0.0, 1.0), 3.0 * ui)), Color(0.96, 0.9, 1.0, al))
			_text(font, base + Vector2(0.0, -12.0 * ui), "HOLLOW RELEASE", int(15 * ui), Color(0.91, 0.8, 1.0, al), true)
		elif c.severance > 1.0:
			draw_rect(Rect2(pr.position - Vector2(0, 7.0 * ui), Vector2(mw * c.severance / 100.0, 3.0 * ui)), Color(0.85, 0.72, 0.5, al))
			if c.severance >= 100.0:
				_text(font, base + Vector2(0.0, -12.0 * ui), "[V]  HOLLOW RELEASE", int(15 * ui), Color(1.0, 0.9, 0.7, al), true)
		# The arts, only when the hand is on the guard (that is when they can be thrown).
		var x: float = base.x - 128.0 * ui
		if base.x > vs.x * 0.6:
			if not c.guard:
				return _late(font, vs, ui, c)
			x -= 60.0 * ui
		for id in ["void_slash", "burst", "grasp"]:
			if c.has_tech(id):
				_art(font, Vector2(x, base.y + 24.0 * ui), id, c, ui, al * (1.0 if c.guard else 0.55))
			x += 128.0 * ui
		# what the kingdoms gave him, on a line above
		var given := ["ember", "undertow", "echo", "sever"].filter(func(q): return c.powers.has(q))
		var px: float = base.x - 64.0 * ui * (given.size() - 1)
		for id in given:
			if c.powers.has(id) and (c.guard or id == "ember" and c.powers.lit() or id == "echo" and c.powers.near_memory() != null or id == "sever" and c.powers.near_line() != null):
				var pd: Dictionary = c.powers.DEFS[id]
				var cd := float(c.powers.cds[id]) / float(pd["cd"])
				var hot: bool = id == "ember" and c.powers.lit()
				var pc := Color(1.0, 0.72, 0.42, al) if hot else Color(0.93, 0.9, 0.84, al) if cd <= 0.0 and c.arts.umbra >= c.powers.cost(id) else Color(0.6, 0.57, 0.6, al)
				var pa := Vector2(px, base.y - 40.0 * ui)
				_text(font, pa, String(pd["name"]), int(13 * ui), pc, true)
				if not hot:
					_text(font, pa + Vector2(0.0, 13.0 * ui), String(pd["keys"]), int(11 * ui), Color(pc, al * 0.8), true)
				var fill: float = c.powers.ember_t / c.powers.secs() if hot else 1.0 - cd
				if hot or cd > 0.0:
					draw_rect(Rect2(pa + Vector2(-32.0 * ui, 17.0 * ui), Vector2(64.0 * ui * fill, 2.0 * ui)), pc)
			px += 128.0 * ui
	_late(font, vs, ui, c)

func _late(font: Font, vs: Vector2, ui: float, c) -> void:
	var base := Vector2(vs.x * 0.5, vs.y - 54.0 * ui)
	# A foe about to strike from outside the frame.
	if g.combat_dir != null:
		for f in g.combat_dir.foes:
			if f.alive() and f.state in ["tell", "charging"] and f.to_kael().length() < 16.0 and not g.combat_dir._on_screen(f):
				var l: Vector3 = g.camera.global_transform.basis.inverse() * (f.body.global_position - g.player.global_position)
				var dv := Vector2(l.x, l.z).normalized()
				var pc := vs * 0.5 + dv * vs.y * 0.33
				var red: bool = not f.atk.is_empty() and bool(f.atk.get("unblockable", false)) or f.state == "charging"
				var nrm := Vector2(-dv.y, dv.x)
				draw_colored_polygon(PackedVector2Array([pc + dv * 16.0 * ui, pc - dv * 5.0 * ui + nrm * 13.0 * ui, pc - dv * 5.0 * ui - nrm * 13.0 * ui]), Color("#ff5a3a") if red else Color("#ffd27a"))
	# The same for the one he came for.
	if g.current_encounter != "" and is_instance_valid(g.enemy) and not g.enemy_dead and not c.paired.on and not g.motion_lock and c.Feel.on(g):
		var at: Vector3 = g.enemy.global_position + Vector3.UP * 0.6
		var sp2 := _proj(at)
		if g.camera.is_position_behind(at) or not Rect2(Vector2.ZERO, vs).grow(-0.02 * vs.x).has_point(sp2):
			var lb: Vector3 = g.camera.global_transform.basis.inverse() * (at - g.player.global_position)
			var bd := Vector2(lb.x, lb.z).normalized()
			var bp := vs * 0.5 + bd * vs.y * 0.36
			var bn := Vector2(-bd.y, bd.x)
			draw_colored_polygon(PackedVector2Array([bp + bd * 16.0 * ui, bp - bd * 6.0 * ui + bn * 12.0 * ui, bp - bd * 2.0 * ui, bp - bd * 6.0 * ui - bn * 12.0 * ui]), Color(0.94, 0.86, 0.70, 0.8))
	if c.charging:
		var k := clampf((c.rmb_t - 0.35) / 0.85, 0.0, 1.0)
		draw_rect(Rect2(base + Vector2(-50.0 * ui, -30.0 * ui), Vector2(100.0 * ui, 6.0 * ui)), Color(0, 0, 0, 0.7))
		draw_rect(Rect2(base + Vector2(-50.0 * ui, -30.0 * ui), Vector2(100.0 * ui * k, 6.0 * ui)), Color("#ffd27a") if k < 1.0 else Color("#ffffff"))
	_boss_bar(font, vs, ui)

var _show := 0.0

## Stance strain: a bar that grows from its middle, amber to ember, and burns when it is about to go.
func _stance(mid: Vector2, w: float, k: float, h: float, al: float) -> void:
	k = clampf(k, 0.0, 1.0)
	if k < 0.02:
		return
	var hot := smoothstep(0.55, 1.0, k)
	var col := Color(0.93, 0.72, 0.3).lerp(Color(1.0, 0.3, 0.12), hot)
	if k > 0.8:
		col = col.lerp(Color(1.0, 0.85, 0.6), 0.35 + 0.35 * sin(Time.get_ticks_msec() * 0.018))
	draw_rect(Rect2(mid - Vector2(w * 0.5, h * 0.5) - Vector2(1, 1), Vector2(w, h) + Vector2(2, 2)), Color(0.02, 0.015, 0.02, 0.55 * al))
	draw_rect(Rect2(mid - Vector2(w * 0.5 * k, h * 0.5), Vector2(w * k, h)), Color(col, al))
	draw_rect(Rect2(mid - Vector2(1.0, h * 0.5 + 1.0), Vector2(2.0, h + 2.0)), Color(1.0, 0.95, 0.85, al))

## The one key that is wanted now, and nothing else.
func _key(font: Font, p: Vector2, ui: float) -> void:
	var beat := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.009)
	draw_circle(p, 15.0 * ui, Color(0.04, 0.03, 0.04, 0.78))
	draw_arc(p, (15.0 + 3.0 * beat) * ui, 0.0, TAU, 40, Color(0.95, 0.82, 0.55, 0.9 - 0.4 * beat), 1.6 * ui, true)
	_text(font, p + Vector2(0.0, 6.0 * ui), "F", int(17 * ui), Color("#f4e8cf"), true)

## Where the finishing blow goes in.
func _mark(world: Vector3) -> void:
	if g.camera.is_position_behind(world):
		return
	var p := _proj(world)
	var s := 1.0 + 0.18 * sin(Time.get_ticks_msec() * 0.012)
	draw_circle(p, 15.0 * s, Color(1.0, 0.12, 0.05, 0.28))
	draw_circle(p, 8.0 * s, Color(1.0, 0.2, 0.1, 0.9))
	draw_circle(p, 3.0 * s, Color(1.0, 0.9, 0.8, 1.0))
var _vig: GradientTexture2D

func _art(font: Font, at: Vector2, id: String, c, ui: float, al: float) -> void:
	var a: Dictionary = c.arts.ARTS[id]
	var cd := float(c.cds[id]) / float(a["cd"])
	var can: bool = cd <= 0.0 and c.arts.umbra >= c.arts.cost(id)
	var over: bool = cd <= 0.0 and not can and c.arts.tier() >= 1
	var col := Color(0.93, 0.88, 1.0, al) if can else Color(1.0, 0.6, 0.6, al) if over else Color(0.6, 0.57, 0.65, al)
	_text(font, at, String(a["name"]), int(13 * ui), col, true)
	_text(font, at + Vector2(0.0, 13.0 * ui), String(a["keys"]) + ("   costs blood" if over else ""), int(11 * ui), Color(col, al * 0.8), true)
	if cd > 0.0:
		draw_rect(Rect2(at + Vector2(-32.0 * ui, 17.0 * ui), Vector2(64.0 * ui * (1.0 - cd), 2.0 * ui)), Color(0.8, 0.7, 1.0, al))

## The world goes dark round the blow (kael_combat.focus). A drawn gradient, not a screen shader,
## so it costs the same and looks the same in every renderer.
func _focus(c) -> void:
	if c.focus_t <= 0.0:
		return
	if _vig == null:
		var gr := Gradient.new()
		gr.set_color(0, Color(1, 1, 1, 0.0))
		gr.set_color(1, Color(1, 1, 1, 1.0))
		gr.add_point(0.16, Color(1, 1, 1, 0.05))
		gr.add_point(0.42, Color(1, 1, 1, 0.75))
		_vig = GradientTexture2D.new()
		_vig.gradient = gr
		_vig.fill = GradientTexture2D.FILL_RADIAL
		_vig.fill_from = Vector2(0.5, 0.5)
		_vig.fill_to = Vector2(1.0, 0.5)
		_vig.width = 256
		_vig.height = 256
	var vs := get_viewport().get_visible_rect().size
	var u: float = 1.0 - c.focus_t / c.focus_dur
	var k: float = c.focus_k * clampf(u / 0.12, 0.0, 1.0) * clampf((1.0 - u) / 0.45, 0.0, 1.0) * (0.5 if c.calm() < 1.0 else 1.0)
	var p := vs * 0.5 if g.camera.is_position_behind(c.focus_p) else _proj(c.focus_p)
	var r := vs.length() * 1.1
	draw_texture_rect(_vig, Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(c.focus_c, k * 0.9))

## Text that reads on snow and on night: a thick dark outline and a drop shadow.
func _text(font: Font, pos: Vector2, s: String, size: int, col: Color, centred: bool = false) -> void:
	var p := pos
	if centred:
		p.x -= font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x * 0.5
	p = p.round()
	draw_string(font, p + Vector2(2, 2), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0, 0, 0, 0.55 * col.a))
	draw_string_outline(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, maxi(5, size / 3), Color(0.03, 0.02, 0.06, 0.92 * col.a))
	draw_string(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)

var _lag := -1.0
var _lag_enc := ""

## Bosses and named foes (the single-enemy encounters): a wide bar at the top of the screen with the
## name, and a pale trail that drains after each hit.
func _boss_bar(font: Font, vs: Vector2, ui: float) -> void:
	if g.current_encounter.is_empty() or g.enemy_dead or not is_instance_valid(g.enemy):
		_lag = -1.0
		return
	if g.monarch != null and g.monarch.veiled:
		return
	var name_s := String(g.encounters[g.current_encounter]["name"])
	var mx: float = maxf(1.0, float(g.enemy_max_health))
	var k := clampf(float(g.enemy_health) / mx, 0.0, 1.0)
	if _lag < 0.0 or _lag_enc != g.current_encounter:
		_lag = k
		_lag_enc = g.current_encounter
	_lag = maxf(k, _lag - get_process_delta_time() * 0.35) if _lag > k else k
	var w := minf(vs.x * 0.44, 700.0 * ui)
	var h := 12.0 * ui
	# Top of the screen, over the region title: the foot of it belongs to Kael.
	var pos := Vector2(vs.x * 0.5 - w * 0.5, 44.0 * ui)
	_text(font, Vector2(vs.x * 0.5, pos.y - 8.0 * ui), name_s, int(18 * ui), Color("#f2e6d0"), true)
	draw_rect(Rect2(pos - Vector2(3, 3), Vector2(w + 6, h + 6)), Color(0, 0, 0, 0.78))
	draw_rect(Rect2(pos, Vector2(w * _lag, h)), Color(0.95, 0.85, 0.7, 0.85))
	draw_rect(Rect2(pos, Vector2(w * k, h)), Color("#b8242a"))
	draw_rect(Rect2(pos, Vector2(w * k, h * 0.35)), Color(1.0, 0.5, 0.45, 0.35))
	draw_rect(Rect2(pos - Vector2(3, 3), Vector2(w + 6, h + 6)), Color("#8a7a5a"), false, 1.5)
	var du = g.combat.duel
	if du.most() > 0.0:
		_stance(Vector2(vs.x * 0.5, pos.y + h + 10.0 * ui), w * 0.72, 1.0 if du.broken_t > 0.0 else du.worn / du.most(), 5.0 * ui, 1.0)
	var asks = g.boss_ctl if g.boss_ctl != null else g.monarch
	if asks != null and asks.has_method("use_prompt"):
		var say: String = asks.use_prompt()
		if say != "":
			_text(font, Vector2(vs.x * 0.5, vs.y * 0.7), say, int(21 * ui), Color("#a8dcff"), true)
	var cl = g.combat.clash
	if cl.on:
		var mid := Vector2(vs.x * 0.5, vs.y * 0.74)
		var bw := 340.0 * ui
		var hit: float = 0.5 + 0.5 * sin(cl.lock_t * 26.0)
		_text(font, mid - Vector2(0, 16.0 * ui), cl.label, int((21 + 2.0 * hit) * ui), Color("#ffe08a").lerp(Color.WHITE, hit * 0.5), true)
		draw_rect(Rect2(mid - Vector2(bw * 0.5 + 3, 3), Vector2(bw + 6, 10.0 * ui + 6)), Color(0, 0, 0, 0.72))
		draw_rect(Rect2(mid - Vector2(bw * 0.5, 0), Vector2(bw * cl.push, 10.0 * ui)), Color("#d8b46a").lerp(Color("#b8242a"), clampf(1.0 - cl.push * 2.0, 0.0, 1.0)))
		draw_rect(Rect2(mid + Vector2(bw * (cl.push - 0.5) - 1.5, -5), Vector2(3, 10.0 * ui + 10)), Color.WHITE)
	var who = du.controller()
	if who != null and who.has_method("asks_key") and who.asks_key():
		_key(font, _proj(who.prompt_at()), ui)
		return
	if du.executable():
		if g.combat.Feel.on(g):
			if g.combat.can_execute() != null:
				_key(font, _proj(du.controller().prompt_at() if du.controller().has_method("prompt_at") else g.enemy.global_position + Vector3.UP), ui)
			return
		_mark(g.enemy.global_position + Vector3.UP * 0.3)
		if g.combat.can_execute() != null:
			_text(font, _proj(g.enemy.global_position + Vector3.UP * 2.0), "[F]  FINISHING BLOW", int(20 * ui), Color("#ffe08a"), true)
