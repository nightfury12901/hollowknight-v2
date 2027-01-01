extends Node3D
## The Buried Kingdom: a whole city that stood here before any of the seven did. The quay under its last landing, the east terraces, the
## long bridges over the drop with the round in the middle, and the west court with its own dead king's hall.

const Memory := preload("res://scripts/world/far/memory.gd")
const Bits := preload("res://scripts/world/depths/bits.gd")
var r
var k
var g
var a
var _bar: Node3D
var _doors: Array[Node3D] = []
var span

func build() -> void:
	quay()
	east()
	west()
	refresh()

func quay() -> void:
	r.waystone(self, r.on(50, 164), 300.0, "The Buried Quay")
	for e in [[33, 160, 240], [31, 176, 300]]:
		a.piece(self, "hooded", r.on(e[0], e[1]), e[2], {"s": 1.35})
	a.rail(self, r.at(30, 6.0, 157), r.at(27.6, 6.0, 178), 0.3)
	for i in 3:
		a.piece(self, "boat", r.on(35.0 + i * 4.6, 178.5 - i * 0.6, 0.0), 80.0 + i * 13.0, {"tilt": Vector3(0, 0, [8, -20, 150][i])})
	a.piece(self, "lamp", r.on(40, 160.5))
	a.light(self, r.on(40, 160.5, 4.2), Color("#ffb468"), 2.0, 14.0, 120.0)
	r.record(self, r.on(37, 163), "d_quay", "stone", 250.0)
	a.piece(self, "ruin_arch", r.on(44, 188, -0.6), 12.0, {"s": 1.1})

func _house(kind: String, x: float, z: float, yaw: float, s := 1.0, o := {}) -> void:
	a.piece(self, kind, r.on(x, z, -0.15), yaw, {"s": s, "vis": 500.0}.merged(o))

func east() -> void:
	# two streets of tall houses, a square between them, and the great hall at the back
	for e in [["house_a", 38, 204, 90], ["house_b", 38, 217, 90], ["house_c", 38, 236, 90], ["house_b", 88, 204, 270], ["house_a", 89, 218, 270], ["house_c", 88, 234, 270]]:
		_house(e[0], e[1], e[2], e[3])
	a.piece(self, "hall_a", r.on(62, 199, -0.2), 180.0, {"s": 0.72, "vis": 600.0})
	var c: Vector3 = r.at(62, 8.0, 228)
	for i in 4:
		a.disc(self, c + Vector3(0, 0.24 * (i + 1), 0), 7.6 - i * 1.2, 0.26, a.m("floor" if i % 2 else "ashlar"), 0.0, 32)
	a.piece(self, "hooded", c + Vector3(0, 0.96, 0), 180.0, {"s": 2.1})
	for i in 8:
		var t := TAU * (i + 0.5) / 8
		var p := c + Vector3(cos(t), 0, sin(t)) * 12.5
		a.piece(self, "column", p, 0.0, {"s": Vector3(1, [1.0, 0.5, 1.0, 1.0, 0.35, 1.0, 0.7, 1.0][i], 1)})
	for e in [[52, 220], [72, 220], [52, 238], [72, 238], [79, 250], [43, 249]]:
		a.piece(self, "brazier", r.on(e[0], e[1]))
		a.light(self, r.on(e[0], e[1], 2.4), Color("#ffa850"), 2.4, 13.0, 130.0)
	r.record(self, c + Vector3(-5.2, 0.24, -7.0), "d_plaza", "stone", 0.0)
	r.record(self, r.on(47, 206), "d_street", "lectern", 90.0)
	a.cache(self, r.on(86.0, 211.5), 90.0, "d_east", {"mat.deep_iron": 2, "mat.old_gold": 1}, 120, "a strongbox")
	a.debris(self, r.on(74, 206), 7.0, 18, 3)
	a.debris(self, r.on(48, 246), 5.0, 12, 5)
	# the lit door: barred, and the bar is on the other side
	_bar = a.holder(self, "Bar", r.at(79, 8.6, 264.6))
	for i in 7:
		a.slab(_bar, Vector3(-1.8 + 0.6 * i, 6.0, 0), Vector3(0.14, 6.6, 0.14), "ae_metal_plain", 0.0, false)
	a.slab(_bar, Vector3(0, 1.9, 0.2), Vector3(4.4, 0.4, 0.3), "ae_metal_plain", 0.0, false)
	k.collider(_bar, Vector3(5.0, 8.0, 0.7), Vector3(0, 3.0, 0))
	for s in [-1.0, 1.0]:
		k.collider(self, Vector3(11.0, 26.0, 6.6), r.at(79 + s * 7.6, 14.0, 264.0))
	r.interact(self, r.at(79, 9.0, 262.6), "Try", "the bars", func(gm): gm.show_toast("Barred from the other side. There is a light on in there.", Color("#ffd8a0"), 4.0), {"id": "city:bars", "radius": 2.6, "condition": func(): return not GameState.has_flag("depths.shortcut")})
	r.interact(self, r.at(79, 9.4, 267.6), "Lift", "the bar", func(gm):
		GameState.set_flag("depths.shortcut")
		gm.play_rumble()
		gm.save_now("")
		refresh(), {"id": "city:unbar", "radius": 2.8, "color": Color("#ffd27a"), "condition": func(): return not GameState.has_flag("depths.shortcut")})

func west() -> void:
	r.waystone(self, r.on(-68, 246), 45.0, "The Buried Plaza")
	for e in [["house_c", -64, 200, 0], ["house_a", -80, 199, 0], ["house_b", -108, 212, 90], ["house_a", -109, 228, 90], ["house_c", -108, 246, 90]]:
		_house(e[0], e[1], e[2], e[3])
	# the dead king's hall: three aisles, open to the drop
	var c: Vector3 = r.at(-86, 8.0, 230)
	a.disc(self, c + Vector3(0, 0.2, 0), 12.0, 0.3, a.m("floor"), 0.0, 40)
	for i in 6:
		for s in [-1.0, 1.0]:
			a.piece(self, "pillar" if i % 3 == 1 else "column", c + Vector3(s * 9.0, -0.1, -13.0 + i * 5.2), 0.0, {"s": Vector3(0.42, 0.55, 0.42) if i % 3 == 1 else Vector3(1.2, 1.25, 1.2)})
	for q in 3:
		a.block(self, c + Vector3(0, 0.0, -15.0 - q * 0.9), Vector3(9.0 - q * 1.6, 0.35 * (q + 1), 2.4), "ae_ashlar")
	a.piece(self, "hooded", c + Vector3(0, 1.0, -17.2), 180.0, {"s": 1.9})
	for s in [-1.0, 1.0]:
		a.piece(self, "brazier", c + Vector3(s * 4.4, 0.35, -13.4))
		a.light(self, c + Vector3(s * 4.4, 2.8, -13.4), Color("#ffa850"), 2.6, 14.0, 130.0)
	r.record(self, c + Vector3(5.6, 0.2, -11.6), "d_king", "stone", 20.0)
	for e in [[-66, 214], [-66, 232], [-98, 256]]:
		a.piece(self, "lamp", r.on(e[0], e[1]))
		a.light(self, r.on(e[0], e[1], 4.2), Color("#ffb468"), 2.0, 13.0, 120.0)
	a.debris(self, r.on(-72, 222), 7.0, 18, 8)
	# a chamber nobody was meant to find: its floor went, and it remembers having one
	var h: Vector3 = r.at(-124, 12.0, 232)
	a.stack(self, h, 6.0, 40.0, 3)
	k.collider(self, Vector3(9.0, 1.0, 9.0), h - Vector3(0, 0.5, 0))
	a.piece(self, "ruin_arch", h + Vector3(3.4, 0, 0), 90.0, {"s": 0.8, "solid": false})
	a.piece(self, "hooded", h + Vector3(-3.2, 0, 0), 270.0, {"s": 1.1})
	a.cache(self, h + Vector3(-0.6, 0, 2.4), 60.0, "d_hidden", {"mat.old_gold": 3, "consumable.ember_draught": 2}, 200, "a sealed coffer")
	r.record(self, h + Vector3(-0.4, 0, -2.6), "d_hidden", "stone", 180.0)
	span = Memory.put(self, r, "d_span", r.at(-111.0, 9.0, 236.0), {"mode": "hold", "secs": 16.0, "reach": 8.0})
	a.causeway(span.then, r.at(-111.5, 8.0, 236.4), h + Vector3(5.2, 0, 0.6), 3.4)
	span.ready_()
	a.piece(self, "ruin_arch", r.on(-104, 268, -0.3), 200.0, {"s": 1.0})

func refresh() -> void:
	if _bar != null: a.gone(_bar, GameState.has_flag("depths.shortcut"))
