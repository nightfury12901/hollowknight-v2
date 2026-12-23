extends Control
## Combat overlay drawn over the final image: the lock-on reticle, health and poise bars over
## engaged foes, the execute prompt over a staggered foe, the Severance meter and the Shadow
## ability cooldowns. Projection matches the floaters (render viewport -> display scale).

const Hud := preload("res://scripts/ui/hud.gd")

var g

func setup(game) -> void:
	g = game
	name = "CombatHUD"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)

func _process(_delta: float) -> void:
	queue_redraw()

func _proj(world: Vector3) -> Vector2:
	var display_size := get_viewport().get_visible_rect().size
	var render_size := Vector2(g.render_viewport.size)
	return g.camera.unproject_position(world) * (display_size / render_size)

func _draw() -> void:
	if g == null or g.combat == null or not is_instance_valid(g.camera) or g.ui_open():
		return
	var c = g.combat
	var font: Font = Hud.font()
	# Foes: bars once engaged; the locked target always.
	if g.combat_dir != null:
		for f in g.combat_dir.foes:
			if not f.alive() or f.state in ["dormant"]:
				continue
			var top: Vector3 = f.body.global_position + Vector3.UP * (f.height() + 0.35)
			if g.camera.is_position_behind(top) or g.player.global_position.distance_to(top) > 26.0:
				continue
			var sp := _proj(top)
			var w := 70.0 if float(f.T["mass"]) < 2.0 else 110.0
			draw_rect(Rect2(sp + Vector2(-w * 0.5, 0.0), Vector2(w, 5.0)), Color(0, 0, 0, 0.6))
			draw_rect(Rect2(sp + Vector2(-w * 0.5, 0.0), Vector2(w * clampf(f.hp / f.max_hp, 0.0, 1.0), 5.0)), Color("#c83a2a"))
			var pk := clampf(f.poise / float(f.T["poise"]), 0.0, 1.0)
			draw_rect(Rect2(sp + Vector2(-w * 0.5, 6.0), Vector2(w * pk, 2.0)), Color("#e8d8a0") if f.state != "stagger" else Color("#ffd040"))
			if f.buff_t > 0.0:
				_text(font, sp + Vector2(w * 0.5 + 4.0, 7.0), "EMPOWERED", 14, Color("#ffb850"))
			if f.executable() and f.body.global_position.distance_to(g.player.global_position) < 4.0:
				_text(font, sp + Vector2(0.0, -12.0), "[F]  EXECUTE", 20, Color("#ffe08a"), true)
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
	# Severance meter and abilities, bottom centre.
	var vs := get_viewport().get_visible_rect().size
	var ui := maxf(1.0, vs.y / 720.0)
	var base := Vector2(vs.x * 0.5, vs.y - 54.0 * ui)
	var mw := 260.0 * ui
	mw = 200.0 * ui
	var show_sev: bool = c.sev_t > 0.0 or c.severance > 1.0
	if show_sev:
		draw_rect(Rect2(base + Vector2(-mw * 0.5 - 2.0, -2.0), Vector2(mw + 4.0, 5.0 * ui + 4.0)), Color(0.035, 0.03, 0.04, 0.72))
	if c.sev_t > 0.0:
		draw_rect(Rect2(base + Vector2(-mw * 0.5, 0.0), Vector2(mw * c.sev_t / 12.0, 5.0 * ui)), Color("#b060ff"))
		_text(font, base + Vector2(0.0, -8.0 * ui), "SEVERANCE", int(16 * ui), Color("#e8ccff"), true)
	elif show_sev:
		var full: bool = c.severance >= 100.0
		draw_rect(Rect2(base + Vector2(-mw * 0.5, 0.0), Vector2(mw * c.severance / 100.0, 5.0 * ui)), Color("#7a3ac0") if not full else Color("#c080ff"))
		if full:
			_text(font, base + Vector2(0.0, -8.0 * ui), "[V]  SEVERANCE READY", int(16 * ui), Color("#e8ccff"), true)
	var parts: Array = []
	for pair in [["void_slash", "Q+LMB  Void Slash"], ["burst", "Q+RMB  Shadow Burst"]]:
		if c.has_tech(String(pair[0])):
			var cd := float(c.cds[String(pair[0])])
			parts.append(String(pair[1]) + "  " + ("ready" if cd <= 0.0 else str(snappedf(cd, 0.1)) + "s"))
	if not parts.is_empty():
		_text(font, base + Vector2(0.0, 30.0 * ui), "      ".join(parts), int(14 * ui), Color(0.95, 0.95, 1.0, 0.95), true)
	if c.guard:
		_text(font, base + Vector2(mw * 0.5 + 14.0, 10.0 * ui), "GUARD", int(15 * ui), Color("#f0e4cc"))
	if c.charging:
		var k := clampf((c.rmb_t - 0.35) / 0.85, 0.0, 1.0)
		draw_rect(Rect2(base + Vector2(-50.0 * ui, -30.0 * ui), Vector2(100.0 * ui, 6.0 * ui)), Color(0, 0, 0, 0.7))
		draw_rect(Rect2(base + Vector2(-50.0 * ui, -30.0 * ui), Vector2(100.0 * ui * k, 6.0 * ui)), Color("#ffd27a") if k < 1.0 else Color("#ffffff"))
	_boss_bar(font, vs, ui)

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

## Bosses and named foes (the single-enemy encounters): a wide bar at the foot of the screen with the
## name, and a pale trail that drains after each hit.
func _boss_bar(font: Font, vs: Vector2, ui: float) -> void:
	if g.current_encounter.is_empty() or g.enemy_dead or not is_instance_valid(g.enemy):
		_lag = -1.0
		return
	var name_s := String(g.encounters[g.current_encounter]["name"])
	var mx: float = maxf(1.0, float(g.enemy_max_health))
	var k := clampf(float(g.enemy_health) / mx, 0.0, 1.0)
	if _lag < 0.0 or _lag_enc != g.current_encounter:
		_lag = k
		_lag_enc = g.current_encounter
	_lag = maxf(k, _lag - get_process_delta_time() * 0.35) if _lag > k else k
	var w := minf(vs.x * 0.5, 760.0 * ui)
	var h := 12.0 * ui
	# Bottom of the screen, above the Severance meter (the region title owns the top).
	var pos := Vector2(vs.x * 0.5 - w * 0.5, vs.y - 104.0 * ui)
	_text(font, Vector2(vs.x * 0.5, pos.y - 8.0 * ui), name_s, int(18 * ui), Color("#f2e6d0"), true)
	draw_rect(Rect2(pos - Vector2(3, 3), Vector2(w + 6, h + 6)), Color(0, 0, 0, 0.78))
	draw_rect(Rect2(pos, Vector2(w * _lag, h)), Color(0.95, 0.85, 0.7, 0.85))
	draw_rect(Rect2(pos, Vector2(w * k, h)), Color("#b8242a"))
	draw_rect(Rect2(pos, Vector2(w * k, h * 0.35)), Color(1.0, 0.5, 0.45, 0.35))
	draw_rect(Rect2(pos - Vector2(3, 3), Vector2(w + 6, h + 6)), Color("#8a7a5a"), false, 1.5)
