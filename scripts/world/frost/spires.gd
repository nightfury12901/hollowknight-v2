extends Node3D
## The Memory Spires (sheet panel 4). Three lenses once passed one light between them into the middle tower. Two are still here. The third
## is only there while somebody is looking at it.
##   lamp -> lens 0 -> lens 1 -> lens 2 (remembered) -> the tower

const Memory := preload("res://scripts/world/far/memory.gd")
var r
var k
var g
var a
const C := Vector3(128, 46, 268)
const LAMP := Vector2(22, 0)
const POST := [Vector2(-4, 19), Vector2(-19, -3), Vector2(3, -18)]      # from the middle
var turn := [0, 0, 0]                  # eighths of a circle
var heads := [null, null, null]
var rays: Array = []
var beam: MeshInstance3D
var beam2: MeshInstance3D
var glow: OmniLight3D
var third
var _held := 0.0

func build() -> void:
	var c: Vector3 = r.at(C.x, C.y, C.z)
	r.waystone(self, r.on(112, 248), 60.0, "The Spire Stair")
	# the tower the light goes up: four thin ones round an open middle, and what they carry
	for i in 4:
		var t := PI * 0.25 + PI * 0.5 * i
		a.piece(self, "tower_a", c + Vector3(cos(t) * 7.4, 0, sin(t) * 7.4), 0.0, {"s": Vector3(1.05, 1.25, 1.05), "vis": 1200.0})
		a.piece(self, "tower_e", c + Vector3(cos(t) * 11.4, 0, sin(t) * 11.4), 0.0, {"s": Vector3(1.0, 1.25, 1.0), "vis": 1200.0})
	for i in 4:
		var t := PI * 0.5 * i
		a.piece(self, "ruin_arch", c + Vector3(cos(t) * 5.6, 12.6, sin(t) * 5.6), 90.0 - rad_to_deg(t), {"s": Vector3(0.62, 1.0, 0.9), "solid": false, "vis": 900.0})
	a.disc(self, c + Vector3(0, 0.25, 0), 5.0, 0.4, a.m("floor_dark"))
	# the broken ones all round it
	for i in 13:
		var t := TAU * i / 13 + 0.12
		if i in [8, 9]: continue      # the way in
		var q := c + Vector3(cos(t), 0, sin(t)) * (29.5 + 2.0 * (i % 3))
		a.piece(self, ["tower_h", "tower_d", "tower_a", "tower_h", "tower_b"][i % 5], q - Vector3(0, 1.0, 0), -rad_to_deg(t), {"s": Vector3(0.95, [1.3, 1.0, 1.2, 1.7, 1.1][i % 5], 0.95), "tilt": Vector3(0, 0, [0, 3, 0, -4, 0][i % 5]), "vis": 1200.0})
		if i % 2:
			a.piece(self, "ruin_arch", c + Vector3(cos(t + 0.24), 0, sin(t + 0.24)) * 29.0, 90.0 - rad_to_deg(t + 0.24), {"s": Vector3(0.75, 1.5, 1.0), "vis": 900.0})
	for e in [[166, 246, 1.5], [150, 306, 1.3], [98, 296, 1.2], [92, 240, 1.0], [176, 280, 1.8], [160, 220, 1.4], [120, 316, 1.2]]:
		a.piece(self, "tower_h", r.on(e[0], e[1], -4.0), e[0] * 3.0, {"s": Vector3(e[2], e[2] * 1.5, e[2]), "solid": false, "vis": 1400.0, "tilt": Vector3(0, 0, fmod(e[0], 7.0) - 3.0)})
	for i in 6:      # the curved viaduct below
		var t := deg_to_rad(150.0 + i * 17.0)
		var t2 := deg_to_rad(158.5 + i * 17.0)
		a.piece(self, "viaduct" if i % 2 else "viaduct_b", c + Vector3(cos(t2) * 56.0, -8.0, sin(t2) * 56.0), 90.0 - rad_to_deg(t2), {"s": Vector3(0.66, 0.7, 0.8), "solid": false, "vis": 1200.0})
	# --- the light and its three lenses
	var l: Vector3 = c + Vector3(LAMP.x, 0, LAMP.y)
	a.piece(self, "brazier", l, 0.0, {"s": 0.8, "swap": {"ae_glow": "fb_pane_ice"}})
	a.piece(self, "crystal_0", l + Vector3(0, 1.9, 0), 0.0, {"s": 0.42, "solid": false})
	a.light(self, l + Vector3(0, 3.4, 0), Color("#66c0ff"), 2.2, 9.0, 90.0)
	for i in 2:
		heads[i] = _lens(self, i)
	third = Memory.put(self, r, "lens", c + Vector3(POST[2].x, 1.2, POST[2].y), {"mode": "look", "reach": 11.0, "need": func(): return not lit()})
	heads[2] = _lens(third.then, 2)
	third.ready_()
	r.record(self, c + Vector3(POST[2].x + 3.6, 0, POST[2].y - 1.0), "f_lens", "stone", 200.0)
	r.record(self, c + Vector3(-12, 0, 13), "f_spires", "stone", 130.0)
	for i in 4:
		rays.append(_ray())
	beam = _pillar(0.55, 1.0)
	beam2 = _pillar(1.7, 0.30)
	glow = a.light(self, c + Vector3(0, 6, 0), Color("#58b4ff"), 5.0, 26.0, 200.0)
	turn = [int(GameState.item_count("_")) * 0 + 3, 6, 1]
	a.cache(self, c + Vector3(20.5, 0, 15.5), 230.0, "f_spire", {"mat.rime_glass": 2, "consumable.ember_draught": 1}, 90, "the lamplighter's chest")
	refresh()

func lit() -> bool: return GameState.has_flag("spires.lit")

func _lens(parent: Node, i: int) -> Node3D:
	var p: Vector3 = r.at(C.x + POST[i].x, C.y, C.z + POST[i].y)
	a.block(parent, p, Vector3(1.5, 1.2, 1.5), "ae_ashlar_dark")
	a.block(parent, p + Vector3(0, 1.2, 0), Vector3(1.8, 0.2, 1.8), "ae_metal_plain")
	var h: Node3D = a.holder(parent, "Lens%d" % i, p + Vector3(0, 2.5, 0))
	a.piece(h, "hoop", Vector3.ZERO, 0.0, {"s": 0.19, "solid": false})
	var d := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.84
	cm.bottom_radius = 0.84
	cm.height = 0.10
	d.mesh = cm
	d.rotation_degrees.x = 90.0
	d.material_override = a.m("pane_ice")
	h.add_child(d)
	r.interact(parent, p + Vector3(0, 0.2, 0) + Vector3(POST[i].x, 0, POST[i].y).normalized() * 1.5, "Turn", "the lens", func(_gm): _turn(i), {"id": "spires:lens%d" % i, "radius": 2.6, "color": Color("#8fd0ff"),
		"condition": func(): return not lit() and (i < 2 or third.there)})
	return h

func _turn(i: int) -> void:
	turn[i] = (turn[i] + 1) % 8
	if g.combat != null: g.combat.sfx("hit_metal", heads[i].global_position, -8.0, 1.6)

## Where lens i throws the light when it stands at `t` eighths: 0 is always its true aim; the rest go wide.
func aim(i: int) -> Vector2:
	var to: Vector2 = (POST[i + 1] if i < 2 else Vector2.ZERO) - POST[i]
	return to.normalized().rotated(TAU * turn[i] / 8.0)

func _ray() -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.05
	cm.bottom_radius = 0.05
	cm.height = 1.0
	cm.radial_segments = 8
	mi.mesh = cm
	mi.material_override = _light_mat(1.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi

func _light_mat(e: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.35 * e, 0.75 * e, 1.0 * e, 0.9)
	m.disable_fog = true
	return m

func _pillar(rad: float, e: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = rad
	cm.bottom_radius = rad
	cm.height = 220.0
	cm.radial_segments = 16
	cm.cap_top = false
	cm.cap_bottom = false
	mi.mesh = cm
	mi.material_override = a._surf("aurora" if false else "light_column", {"gain": e})
	mi.position = r.at(C.x, C.y + 110.0, C.z)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi

func _lay(m: MeshInstance3D, p: Vector3, q: Vector3) -> void:
	var d := q - p
	m.visible = true
	m.position = (p + q) * 0.5
	var y := d.normalized()
	var x := y.cross(Vector3.UP).normalized()
	m.basis = Basis(x, y * d.length(), x.cross(y))

func refresh() -> void:
	beam.visible = lit()
	beam2.visible = lit()
	glow.visible = lit()

func tick(delta: float) -> void:
	if g.player.global_position.distance_to(r.at(C.x, C.y, C.z)) > 90.0:
		return
	var eye := Vector3(0, 2.5, 0)
	var at := func(v: Vector2) -> Vector3: return r.at(C.x + v.x, C.y, C.z + v.y) + eye
	for i in 3:
		if heads[i] != null:
			var d := aim(i)
			heads[i].rotation.y = lerp_angle(heads[i].rotation.y, atan2(d.x, d.y), minf(1.0, delta * 6.0))
	if lit():
		turn = [0, 0, 0]
	_lay(rays[0], at.call(LAMP), at.call(POST[0]))
	var on := true
	for i in 3:
		var here: bool = on and (i < 2 or third.there or lit())
		rays[i + 1].visible = here
		if here:
			var right: bool = turn[i] == 0
			var from: Vector3 = at.call(POST[i])
			var to: Vector3 = at.call(POST[i + 1]) if right and i < 2 else at.call(Vector2.ZERO) if right else from + Vector3(aim(i).x, 0, aim(i).y) * 34.0
			_lay(rays[i + 1], from, to)
			on = right
		else:
			on = false
	if lit():
		return
	_held = _held + delta if on else 0.0
	if _held > 1.2:
		_held = 0.0
		_light_up()

func _light_up() -> void:
	GameState.set_flag("spires.lit")
	Quests.evaluate()
	g.play_rumble()
	if g.combat != null:
		g.combat.sfx("parry", r.at(C.x, C.y, C.z), 4.0, 0.5)
		g.combat.fx.flash(r.at(C.x, C.y + 3, C.z), Color("#8fd0ff"), 9.0, 30.0)
	refresh()
	for b in [beam, beam2]:
		b.scale = Vector3(0.02, 1, 0.02)
		create_tween().tween_property(b, "scale", Vector3.ONE, 2.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var after := func(): g.save_now("")
	if g.story != null:
		g.story.after(2.6, func():
			if not g.story.scene("night_one", after): after.call())
