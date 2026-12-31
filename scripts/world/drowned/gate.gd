extends Node3D
## The Sunken Gate. A leaf of bronze that hangs on floats: high water lifts it, once the bolts are drawn, and the bolts can only be drawn
## where a man can stand, which is at low water. Then the only way through is under it.

var r
var k
var g
var a
var leaf: Node3D
var wheels: Array = []
var up := 0.0

const W := 3.5       # floor of the well

func build() -> void:
	# the end of the River Road
	a.piece(self, "bay_arch", r.at(0, 24.0, 5), 0.0, {"s": Vector3(1.5, 1.2, 2.0)})
	a.block(self, r.at(0, 23.0, 2), Vector3(26, 14, 3), "ae_ashlar_dark")
	k.box(self, Vector3(6.0, 8.0, 0.4), r.at(0, 28.0, 3.9), a.m("dark"), true)
	r.interact(self, r.at(0, 24.0, 7.2), "Take", "the River Road to Vareth", func(gm):
		gm.go_far("", Vector3(-440.0, gm.region.kit.gy(-440.0, 172.0) + 1.0, 172.0), 0.0), {"id": "route:vareth", "color": Color("#a8e8dc")})
	r.waystone(self, r.at(-7.0, 24.0, 18), 270.0, "The Sea Stair")
	for e in [[4.6, 20], [-4.8, 32], [4.8, 42]]:
		a.piece(self, "column", r.on(e[0], e[1], -0.3), e[1] * 9.0, {"s": Vector3(0.6, 0.42, 0.6), "tilt": Vector3(3, 0, e[0])})
	r.record(self, r.at(8.5, 24.0, 15), "d_road_sign", "stone", 60.0)
	r.record(self, r.at(-11, 24.0, 27), "d_lookout", "note", 200.0)
	a.piece(self, "bench" if false else "plinth", r.at(-14, 23.8, 25), 120.0, {"s": 0.5})
	# the quay in front of the gate
	for s in [-1.0, 1.0]:
		a.rail(self, r.on(s * 21, 50), r.on(s * 21, 63), 0.3)
		a.piece(self, "ringbearer", r.at(s * 14.0, 13.1, 52), 180.0, {"s": 1.1})
		a.light(self, r.at(s * 14.0, 21.5, 49), Color("#ffd9a0"), 1.2, 9.0)
	a.piece(self, "boat", r.at(17, 12.0, 67.5), 80.0, {"tilt": Vector3(0, 0, 8), "solid": false})
	r.tide_bell(self, r.at(8.6, 13.2, 58.5), 270.0, "gate")
	r.record(self, r.at(-7, 13.2, 60), "d_gate_rule", "stone", 160.0)
	# down into the well
	a.flight(self, r.at(0, 13.2, 62.5), r.at(0, W, 77.5), 12.0)
	for s in [-1.0, 1.0]:
		a.ramp(self, r.at(s * 6.3, 14.0, 62.5), r.at(s * 6.3, W + 0.8, 77.5), 0.8, 1.6)
		a.slab(self, r.at(s * 13.4, 13.2, 65.4), Vector3(13.6, 9.6, 1.4), "ae_ashlar")
		# those who did not get out of the way of it
		a.piece(self, "ringbearer", r.at(s * 14.6, W - 0.4, 78), 90.0 if s > 0 else 270.0, {"s": 1.0, "tilt": Vector3(0, 0, s * 6.0)})
	a.piece(self, "ringbearer", r.at(-8.6, W + 0.4, 72), 70.0, {"s": 0.9, "tilt": Vector3(78, 0, 10), "solid": false})
	a.debris(self, r.at(-8, W, 76), 6.0, 14, 5, W)
	a.debris(self, r.at(9, W, 98), 7.0, 14, 6, W)
	# the gate itself: opening 9 m wide
	a.piece(self, "gate", r.at(0, W - 0.5, 88), 0.0, {"s": Vector3(0.92, 0.80, 0.8), "vis": 900.0, "solid": false})
	for s in [-1.0, 1.0]:
		a.block(self, r.at(s * 13.4, W - 1.0, 88), Vector3(17.0, 19.0, 3.4), "ae_ashlar_dark")
		a.face(self, s * 6.4, s * 20.4, W + 5.4, r.Z0 + 86.1, ["blind", "window", "blind"], 11.6)
		a.piece(self, "turret", r.at(s * 21.6, W + 9.0, 88), 0.0, {"s": 1.5})
	a.block(self, r.at(0, 17.6, 88), Vector3(10.4, 5.0, 2.8), "ae_ashlar_dark")
	leaf = a.holder(self, "Leaf", r.at(0, W, 88))
	a.slab(leaf, Vector3(0, 15.0, 0), Vector3(9.6, 15.0, 0.8), "ae_dark")
	for i in 5:
		a.slab(leaf, Vector3(0, 1.0 + i * 3.2, -0.5), Vector3(9.4, 0.5, 0.3), "ae_bronze", 0.0, false)
	for x in [-3.6, -1.2, 1.2, 3.6]:
		a.slab(leaf, Vector3(x, 14.8, -0.45), Vector3(0.32, 14.6, 0.24), "ae_bronze", 0.0, false)
	for s in [-1.0, 1.0]:      # the floats: two great copper bladders, riding the water
		var f: MeshInstance3D = k.sphere(leaf, 1.2, Vector3(s * 3.0, 10.2, -1.7), a.m("lapis"))
		f.scale = Vector3(1, 1.25, 1)
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var h: Node3D = a.holder(self, "Bolt%d" % i, r.at(s * 8.2, W, 85.2))
		a.block(h, Vector3.ZERO, Vector3(1.0, 1.0, 1.0), "ae_ashlar_dark")
		var w := Node3D.new()
		w.position = Vector3(0, 1.5, -0.6)
		h.add_child(w)
		_wheel(w)
		var bar: MeshInstance3D = a.slab(self, r.at(s * 4.8, W + 1.7, 86.9), Vector3(3.4, 0.5, 0.5), "ae_bronze", 0.0, false)
		wheels.append([w, bar, s])
		var id := "ab"[i]
		r.interact(h, Vector3(0, 0, -1.4), "Turn", "the bolt-wheel", func(_gm): _bolt(i), {"id": "gate:bolt_" + id, "radius": 2.6, "color": Color("#a8e8dc"),
			"condition": func(): return not GameState.has_flag("gate.bolt_" + id) and r.low(),
			"blocked": func(): return "" if GameState.has_flag("gate.bolt_" + id) else "With the sea leaning on it, it will not turn for one man."})
	a.light(self, r.at(0, W + 5.0, 82), Color("#7fd8d0"), 1.0, 12.0)
	a.light(self, r.at(0, W + 5.0, 97), Color("#7fd8d0"), 1.0, 12.0)
	r.record(self, r.at(-10.6, W, 93), "d_gate_under", "stone", 0.0)
	a.cache(self, r.at(15.5, W, 101), 300.0, "d_well", {"mat.sea_pearl": 1, "consumable.ember_draught": 1}, 60, "a sunk strongbox")
	# up into the city
	a.flight(self, r.at(0, W, 100), r.at(0, 11.75, 112.6), 11.0)
	for s in [-1.0, 1.0]:
		a.slab(self, r.at(s * 13.0, 11.7, 110.4), Vector3(14.6, 8.2, 4.4), "ae_ashlar")
		a.piece(self, "column", r.at(s * 7.0, 11.7, 112), 0.0, {"s": Vector3(0.9, 1.0, 0.9)})
	_lay(true)

func _wheel(w: Node3D) -> void:
	var t := TorusMesh.new()
	t.inner_radius = 0.50
	t.outer_radius = 0.62
	var mi := MeshInstance3D.new()
	mi.mesh = t
	mi.rotation_degrees.x = 90.0
	mi.material_override = a.m("bronze")
	w.add_child(mi)
	for i in 3:
		var b: MeshInstance3D = a.slab(w, Vector3(0, 0.05, 0), Vector3(1.14, 0.09, 0.07), "ae_bronze", 0.0, false)
		b.position = Vector3.ZERO
		b.rotation_degrees.z = i * 60.0

func drawn() -> bool: return GameState.has_flag("gate.bolt_a") and GameState.has_flag("gate.bolt_b")

func _bolt(i: int) -> void:
	GameState.set_flag("gate.bolt_" + "ab"[i])
	g.play_rumble()
	create_tween().tween_property(wheels[i][0], "rotation:z", TAU * 1.5, 2.0).set_trans(Tween.TRANS_SINE)
	_lay()
	g.combat.sfx("hit_metal_heavy", r.at(0, W + 1.0, 88), 0.0, 0.6)
	if drawn():
		g.show_toast("Both bolts are home in the wall. The copper floats knock against the bronze, with nothing under them to ride on.", Color("#a8dcd8"), 5.0)
	Quests.evaluate()

func _lay(now := false) -> void:
	for i in 2:
		var out: float = float(wheels[i][2]) * (7.6 if GameState.has_flag("gate.bolt_" + "ab"[i]) else 4.4)
		if now:
			(wheels[i][1] as Node3D).position.x = out
		else:
			create_tween().tween_property(wheels[i][1], "position:x", out, 2.0)

func tick(delta: float) -> void:
	var want := 0.0
	if GameState.has_flag("zone.drowned.district"):
		want = 5.6
	elif drawn():
		want = clampf((r.water.level("sea") - 7.6) * 1.4, 0.0, 5.6)
	if absf(up - want) > 0.001:
		up = move_toward(up, want, delta * 1.6)
		leaf.position.y = W + up
		if want >= 5.6 and up >= 5.6 and not GameState.has_flag("gate.open"):
			GameState.set_flag("gate.open")
			g.combat.sfx("stone_shift", leaf.global_position, 0.0, 0.7)
			g.show_toast("The gate has come up off the floor. There is a man's height under it, and all of it is water.", Color("#a8dcd8"), 5.0)
			Quests.evaluate()
