extends Node3D
## THE ROOT'S BORROWED LIGHT - Canopy Deep. One shaft of afternoon falls on a copper mirror; a second
## mirror stands in the branches; a root window waits for the light. Turn the first until it lights the
## second, the second until it lights the window. The roots draw back from what they were keeping.

const SOLVED := "puzzle.v_light.solved"
const A := Vector2(-222.0, -136.0)
const B := Vector2(-234.0, -146.0)
const W := Vector2(-221.0, -158.0)
const START := [3, 6]

var r
var k
var g
var v
var mirrors: Array[Node3D] = []
var rays: Array[MeshInstance3D] = []
var curtain: Array[Node3D] = []
var window: MeshInstance3D
var glow: OmniLight3D
var _beam: Callable

func build() -> void:
	_beam = preload("res://scripts/world/aetherion/aetherion_art.gd").beam
	var a := _p(A, 1.7)
	_beam.call(self, a, a + Vector3(9.0, 34.0, 13.0), 0.5, 1.3, Color("#ffe6a0"), 0.2)
	for i in 2:
		_mirror(i)
	var f := _p(W, 0.0)
	var yaw := rad_to_deg(atan2(-(B.x - W.x), -(B.y - W.y)))
	var face := Vector3(B.x - W.x, 0, B.y - W.y).normalized()
	var side := Vector3(-face.z, 0, face.x)
	v.clear(W, 6.5)
	v.clear(A, 3.0)
	v.clear(B, 3.0)
	v.arch(self, "vr_warden_arch", f, yaw, 0.62)
	# The hollow behind it: root walls on three sides, so the arch is the only way in.
	for e in [[side * 3.0 - face * 2.6, 90.0], [side * -3.0 - face * 2.6, 90.0], [-face * 5.0, 0.0]]:
		var q: Vector3 = f + (e[0] as Vector3)
		v.root(self, "wall", Vector3(q.x, v.terrain.height_at(q.x, q.z) - 0.3, q.z), yaw + float(e[1]), 1.0)
		k.collider(self, Vector3(6.0, 6.0, 1.0), Vector3(q.x, f.y + 2.4, q.z), Vector3(0, yaw + float(e[1]), 0))
	for x in [-0.9, 0.9]:
		var c: Node3D = v.arch(self, "root_curtain", f + side * x + face * 0.1 + Vector3(0, -0.1, 0), yaw, 0.8, "")
		if c != null:
			curtain.append(c)
	window = k.sphere(self, 0.34, f + face * 0.7 + Vector3(0, 3.0, 0), k.flat(Color("#6a5a34"), 0.35, 0.6, Color("#ffd070"), 0.0), Vector3(1, 1, 0.35))
	window.rotation_degrees.y = yaw
	glow = k.light(self, f - face * 1.6 + Vector3(0, 1.8, 0), Color("#ffd890"), 0.0, 7.0)
	var back: Vector3 = f - face * 3.0
	back.y = v.terrain.height_at(back.x, back.z)
	var hold := Node3D.new()
	hold.name = "Hollow"
	add_child(hold)
	r.record(hold, back + side * 1.5, "v_borrowed_light", "stone", yaw + 180.0)
	v.cache(hold, back - side * 1.2, yaw, "v_borrowed_light", {"material.root_resin": 2, "consumable.ember_draught": 1}, 80, "the root-warden's box")
	v.gate_interactables(hold, SOLVED, "Roots, woven shut. They lean toward the light, a little.")
	refresh()

func _p(q: Vector2, up: float) -> Vector3:
	return Vector3(q.x, v.terrain.height_at(q.x, q.y) + up, q.y)

func _yaw(i: int, n: int) -> float:
	var from := A if i == 0 else B
	var to := B if i == 0 else W
	return atan2(-(to.x - from.x), -(to.y - from.y)) + TAU * n / 8.0

func _dir(i: int) -> int:
	return int(GameState.get_flag("puzzle.v_light.m%d" % i, START[i]))

func _mirror(i: int) -> void:
	var p := _p(A if i == 0 else B, 0.0)
	v.arch(self, "seal_plinth", p, 0.0, 0.8, "box")
	var h := Node3D.new()
	h.position = p + Vector3(0, 1.7, 0)
	add_child(h)
	k.cyl(h, 0.72, 0.72, 0.07, Vector3.ZERO, k.flat(Color("#d98f58"), 0.22, 0.9, Color("#ffb070"), 0.12), false, 32, Vector3(82, 0, 0))
	k.cyl(h, 0.8, 0.8, 0.05, Vector3(0, 0, 0.05), k.flat(Color("#7a4a2c"), 0.45, 0.8), false, 32, Vector3(82, 0, 0))
	for s in [-1.0, 1.0]:
		k.box(h, Vector3(0.07, 1.3, 0.09), Vector3(0.84 * s, -0.55, 0.02), k.flat(Color("#6a4028"), 0.5, 0.8), false)
	mirrors.append(h)
	rays.append(null)
	r.interact(self, p + Vector3(0.0, 0.0, 1.5), "Turn", "the copper mirror", func(gm): _turn(i, gm), {"id": "v_light:%d" % i, "radius": 2.6, "color": Color("#ffe0a0"), "consumed_flag": SOLVED})

func _turn(i: int, gm) -> void:
	GameState.set_flag("puzzle.v_light.seen")
	GameState.set_flag("puzzle.v_light.m%d" % i, (_dir(i) + 1) % 8)
	gm.play_chime(0.2 + 0.2 * float(_dir(i) == 0))
	if _dir(0) == 0 and _dir(1) == 0:
		GameState.set_flag(SOLVED)
		gm.show_title_card("BORROWED LIGHT")
		gm.show_toast("The window takes the light. All round it, roots let go of one another.", Color("#ffe6a0"), 6.0)
		gm.play_rumble()
		gm.grant_xp(120, "Borrowed Light")
		gm.save_now("")
	elif i == 0 and _dir(0) == 0:
		gm.show_toast("The light crosses the clearing and finds the second mirror.", Color("#ffe6a0"))
	elif i == 0:
		gm.show_toast("The light goes off among the trunks and is lost.", Color("#c9d2b4"))
	elif _dir(0) != 0:
		gm.show_toast("It turns easily, but no light has reached it yet.", Color("#c9d2b4"))
	else:
		gm.show_toast("The light lands on bark, and a shadow of branches with it. Not the living fork.", Color("#c9d2b4"))
	refresh()

func refresh() -> void:
	var done := GameState.has_flag(SOLVED)
	for i in 2:
		var yaw := _yaw(i, _dir(i))
		mirrors[i].rotation.y = yaw
		if rays[i] != null:
			rays[i].queue_free()
			rays[i] = null
		if i == 1 and _dir(0) != 0:
			continue
		var from := _p(A if i == 0 else B, 1.7)
		var to := _p(B, 1.7) if i == 0 and _dir(0) == 0 else (_p(W, 3.0) if i == 1 and _dir(1) == 0 else from + Vector3(-sin(yaw), 0.05, -cos(yaw)) * 13.0)
		rays[i] = _beam.call(self, from, to, 0.22, 0.26, Color("#ffe6a0"), 0.42)
	(window.material_override as StandardMaterial3D).emission_energy_multiplier = 3.0 if done else 0.0
	glow.light_energy = 1.4 if done else 0.0
	for i in curtain.size():
		var s := Vector3(0.12, 0.8, 0.6) if done else Vector3.ONE * 0.8
		if is_inside_tree() and done and curtain[i].scale.x > 0.5:
			curtain[i].create_tween().tween_property(curtain[i], "scale", s, 2.4).set_trans(Tween.TRANS_SINE)
			curtain[i].create_tween().tween_property(curtain[i], "position", curtain[i].position + curtain[i].basis.x.normalized() * (-1.1 if i == 0 else 1.1), 2.4)
		elif not done:
			curtain[i].scale = s
	if done:
		for c in get_children():
			if c.name == "Plug":
				c.queue_free()
	elif not has_node("Plug"):
		var f := _p(W, 0.0)
		var plug := Node3D.new()
		plug.name = "Plug"
		add_child(plug)
		k.collider(plug, Vector3(4.4, 5.0, 0.6), f + Vector3(0, 2.4, 0), Vector3(0, rad_to_deg(atan2(-(B.x - W.x), -(B.y - W.y))), 0))

func tick(_delta: float) -> void:
	if g != null and is_instance_valid(g.player) and not GameState.has_flag("puzzle.v_light.seen") and g.player.global_position.distance_to(_p(A, 1.0)) < 9.0:
		GameState.set_flag("puzzle.v_light.seen")
		g.show_toast("One shaft of sun, and a mirror set out to catch it.", Color("#ffe6a0"), 5.0)
