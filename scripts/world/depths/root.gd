extends Node3D
## The Root of the Crown: the well the light comes down. Three great rings hang round it and have stopped. Three wheels, on three heights,
## each reached another way: across the round, by a stair that has to be remembered, and on a lift that has to be let down first.

const Memory := preload("res://scripts/world/far/memory.gd")
const C := Vector3(0, 20.0, 330)
const EYE := Vector3(0, 34.0, 306)
var r
var k
var g
var a
var hoops: Array[Node3D] = []
var _bridge: Node3D
var _up: Node3D
var _plat: Node3D
var steps
var _turning := 0.0

func on_(i: int) -> bool: return GameState.has_flag("root.wheel_%d" % i)
func done() -> bool: return GameState.has_flag("root.open")

func build() -> void:
	var c: Vector3 = r.at(C.x, C.y, C.z)
	r.waystone(self, r.at(-22, 20.0, 338), 300.0, "The Root of the Crown")
	# the well: a kerb round the foot of the light, and roots of bronze running out from it under the floor
	var w: Vector3 = r.at(0, 20.0, 306)
	a.disc(self, w + Vector3(0, 0.9, 0), 9.6, 1.4, a.m("ashlar"), 7.4, 44)
	k.collider(self, Vector3(16, 5, 16), w + Vector3(0, 2.4, 0))
	for i in 9:
		var t := lerpf(-0.95, 0.95, i / 8.0)
		var d := Vector3(sin(t), 0, cos(t))
		a.slab(self, w + d * 19.0 + Vector3(0, 0.05, 0), Vector3(0.5, 0.12, 19.0), "ae_gold", rad_to_deg(t), false)
	for i in 3:      # the rings about the light
		var h: Node3D = a.holder(self, "Great%d" % i, r.at(EYE.x, EYE.y, EYE.z))
		a.piece(h, "ring", Vector3.ZERO, 0.0, {"s": [0.86, 0.70, 0.55][i], "solid": false, "vis": 700.0})
		hoops.append(h)
	# the round: piers like the trunks of trees, arches between, broken on the side of the light
	for i in 12:
		var t := PI * (i + 0.5) / 12.0
		var d := Vector3(cos(t), 0, sin(t))
		if absf(d.x) < 0.16 or absf(d.z) < 0.2: continue
		a.piece(self, "pillar", c + d * 27.5 - Vector3(0, 1.0, 0), -rad_to_deg(t), {"s": Vector3(1.0, 1.15, 1.0), "vis": 500.0})
	for e in [[-17, 342], [17, 342], [-19, 322], [19, 322], [-6, 352], [6, 352]]:
		a.piece(self, "brazier", r.at(e[0], 20.0, e[1]))
		a.light(self, r.at(e[0], 22.4, e[1]), Color("#ffa850"), 2.4, 13.0, 140.0)
	a.light(self, r.at(0, 26, 320), Color("#ffc078"), 7.0, 34.0, 300.0)
	r.record(self, r.at(-7.0, 20.0, 330), "d_root", "stone", 160.0)
	r.record(self, r.at(9.0, 20.0, 334), "d_wheels", "stone", 200.0)
	# one: across the round, where the ones who did not take are sitting
	_wheel(r.at(18.6, 20.0, 336.5), 250.0, 0, "the first wheel")
	# two: a stair that was here
	var l2: Vector3 = r.at(-23.0, 29.0, 348.0)
	a.disc(self, l2, 4.2, 1.2, a.m("ashlar"), 0.0, 20)
	a.piece(self, "keep_d", l2 + Vector3(0, -34.4, 0), 20.0, {"s": Vector3(0.7, 0.98, 0.7), "solid": false})
	k.collider(self, Vector3(6, 10, 6), l2 - Vector3(0, 6.2, 0))
	_wheel(l2 + Vector3(-1.4, 0, 1.4), 45.0, 1, "the second wheel")
	steps = Memory.put(self, r, "r_steps", r.at(-9.0, 20.8, 345.0), {"mode": "hold", "secs": 14.0, "reach": 8.0})
	var from: Vector3 = r.at(-9.5, 20.0, 344.0)
	var to: Vector3 = l2 + Vector3(3.6, 0.0, -0.8)
	for i in 18:
		a.slab(steps.then, from.lerp(to, (i + 0.5) / 18.0) + Vector3(0, 0.25, 0), Vector3(0.95, 0.4, 3.0), "ae_ashlar", rad_to_deg(atan2(-(to.z - from.z), to.x - from.x)), false)
	a.ramp(steps.then, from, to + Vector3(0, 0.05, 0), 3.0)
	steps.ready_()
	# three: a lift
	var l3: Vector3 = r.at(24.0, 32.0, 350.0)
	a.disc(self, l3 + Vector3(3.6, 0, 1.6), 3.8, 1.2, a.m("ashlar"), 0.0, 20)
	a.piece(self, "keep_d", l3 + Vector3(4.6, -34.4, 2.6), 0.0, {"s": Vector3(0.7, 0.98, 0.7), "solid": false})
	a.slab(self, r.at(23.6, 32.0, 349.4), Vector3(3.0, 0.3, 2.6), "ae_metal_plain")      # from the cage onto the landing
	_wheel(l3 + Vector3(5.0, 0, 2.2), 240.0, 2, "the third wheel")
	_plat = a.holder(self, "Plat", r.at(20.4, 32.0, 348.4))
	a.slab(_plat, Vector3.ZERO, Vector3(3.2, 0.3, 3.2), "ae_metal_plain")
	for q in [[-1.5, -1.5], [1.5, -1.5], [-1.5, 1.5], [1.5, 1.5]]:
		a.slab(_plat, Vector3(q[0], 3.0, q[1]), Vector3(0.12, 3.0, 0.12), "ae_metal_plain", 0.0, false)
	a.lift(self, _plat, r.at(20.4, 20.15, 348.4), r.at(20.4, 32.0, 348.4), "root:lift", "the cage", 5.0, {"exit_bottom": Vector3(-2.6, 0, -1.6), "exit_top": Vector3(5.0, 0, 1.9), "condition": func(): return GameState.has_flag("root.lift")})
	a.lever(self, r.at(12.6, 20.0, 350.6), 200.0, "Pull", "the counterweight", func(gm):
		GameState.set_flag("root.lift")
		a.tween(_plat, "position:y", 20.15, 4.0)
		gm.play_rumble(), {"id": "root:weight", "radius": 2.2, "condition": func(): return not GameState.has_flag("root.lift")})
	# what they open: a bridge to the broken pieces, and later the stair to the last hall
	_bridge = a.holder(self, "Bridge")
	a.causeway(_bridge, r.at(27.5, 20.0, 330), r.at(43.7, 23.98, 330), 6.0)
	_up = a.holder(self, "UpDoor", r.at(0, 20.0, 358.6))
	a.piece(_up, "door", Vector3.ZERO, 0.0, {"s": Vector3(1.05, 1.0, 1.0), "solid": false})
	k.collider(_up, Vector3(8.0, 8.0, 0.8), Vector3(0, 3.6, 0))
	for s in [-1.0, 1.0]:
		a.block(self, r.at(s * 6.4, 16.0, 358.6), Vector3(6.0, 14.0, 3.0), "ae_ashlar")
	a.block(self, r.at(0, 28.6, 358.6), Vector3(8.0, 2.4, 3.0), "ae_ashlar")
	a.flight(self, r.at(0, 20.0, 360.6), r.at(0, 32.0, 381.0), 7.0)
	refresh()

func _wheel(p: Vector3, yaw: float, i: int, title: String) -> void:
	a.block(self, p, Vector3(1.0, 1.1, 1.0), "ae_metal_plain", yaw)
	var h: Node3D = a.holder(self, "Wheel%d" % i, p + Vector3(0, 1.5, 0), yaw)
	a.piece(h, "hoop", Vector3.ZERO, 0.0, {"s": 0.17, "solid": false})
	a.light(self, p + Vector3(0, 2.6, 0), Color("#ffb468"), 1.4, 7.0, 90.0)
	var d := Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(0, 0, -1.3)
	r.interact(self, p + d, "Turn", title, func(gm):
		GameState.set_flag("root.wheel_%d" % i)
		a.tween(h, "rotation:z", h.rotation.z + TAU, 2.2)
		gm.play_rumble()
		_turning = 6.0
		var n := int(on_(0)) + int(on_(1)) + int(on_(2))
		gm.show_toast(["", "One of the rings has moved.", "Two of them. The light has changed its note.", "All three. Something has come up out of the dark to the east."][n], Color("#ffd8a0"), 5.0)
		if n == 3:
			GameState.set_flag("root.open")
		Quests.evaluate()
		gm.save_now("")
		refresh(), {"id": "root:wheel%d" % i, "radius": 2.2, "color": Color("#ffd27a"), "condition": func(): return not on_(i)})

func refresh() -> void:
	a.gone(_bridge, not done())
	a.gone(_up, GameState.has_flag("depths.walked"))
	if GameState.has_flag("root.lift") and not g.motion_lock and absf(_plat.position.y - 32.0) < 0.1 and not on_(2):
		_plat.position.y = 20.15

func tick(delta: float) -> void:
	_turning = maxf(0.0, _turning - delta)
	for i in 3:
		var want := Vector3([0.0, 0.0, 0.0][i], 0, 0) if on_(i) else Vector3([0.9, -0.6, 1.2][i], [0.5, 1.1, -0.4][i], 0)
		hoops[i].rotation.x = lerp_angle(hoops[i].rotation.x, want.x, minf(1.0, delta * 0.5))
		hoops[i].rotation.y = lerp_angle(hoops[i].rotation.y, want.y, minf(1.0, delta * 0.5))
		if on_(i): hoops[i].rotate_object_local(Vector3.BACK, delta * [0.05, -0.08, 0.12][i])
