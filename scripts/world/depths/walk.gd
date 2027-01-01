extends Node3D
## The Broken Kingdoms: a piece of each, hung in the dark at wrong angles, and a road through them that an old man knows. No fighting here.

const Bits := preload("res://scripts/world/depths/bits.gd")
const Aeth := preload("res://scripts/world/aetherion/aetherion_art.gd")
## where he walks: x, z, and which kingdom he is speaking of when he gets there (chapter7.gd has what he says)
const ROAD := [[44, 330, "wait"], [52, 339, "sanctuary"], [66, 348, "vareth"], [84, 344, "aetherion"], [95, 325, "ashen"], [86, 303, "drowned"], [66, 298, "frost"], [50, 312, "lied"], [42, 329, ""], [28, 330, ""], [8, 340, ""], [2.6, 353.6, "door"]]
var r
var k
var g
var a
var osric
var _hang: Array = []

func spot(i: int) -> Vector3:
	var x: float = ROAD[i][0]
	var z: float = ROAD[i][1]
	return r.at(x, 20.0 if x < 28.5 else 24.0, z)

func build() -> void:
	var ash = r.Art.new(r, k)
	ash.setup("ashen")
	var sea = r.Art.new(r, k)
	sea.setup("drowned")
	var ice = r.Art.new(r, k)
	ice.setup("frost")
	var sky = Aeth.new(r, k)
	r.waystone(self, r.on(41, 338), 250.0, "The Broken Kingdoms")
	a.piece(self, "rubble", r.on(46.8, 326.6), 40.0, {"s": 0.8})      # what he was sitting on
	for i in range(1, 7):
		var p: Vector3 = spot(i)
		a.disc(self, p + Vector3(0, 0.1, 0), 4.6, 0.3, a.m("floor"), 0.0, 32)
		a.light(self, p + Vector3(0, 6.0, 0), Color(["#d8e0f4", "#b8d08a", "#ffe0a8", "#ff9a58", "#7fc8c0", "#a8d0ff"][i - 1]), 2.6, 15.0, 160.0)
	# Sanctuary: a gate post, a sword stand, snow
	var q: Vector3 = r.on(47, 346)
	a.disc(self, q + Vector3(0, 0.14, 0), 4.4, 0.3, Bits.snow(), 0.0, 18)
	sky.piece(self, "ae_bay_arch", q + Vector3(0, 0, 2.6), 8.0, {"solid": false, "tilt": Vector3(0, 0, 7)})
	k.sword_in_ground(self, q + Vector3(0.6, 0.1, -0.6), 0.0, 8.0) if k.has_method("sword_in_ground") else null
	_up(func(h): sky.piece(h, "ae_tower", Vector3.ZERO, 0.0, {"s": 0.6, "solid": false}), r.on(40, 356, 11), Vector3(152, 20, 14))
	# Vareth: one house with a tree through its roof, and nobody angry about it
	q = r.on(67, 357)
	sky.piece(self, "ae_house_a", q, 180.0, {"s": 0.8, "swap": {"ae_lime": "ae_lime"}})
	for e in [[60, 354, 1.0, 1], [73, 354, 0.8, 0], [77, 351, 0.7, 2]]:
		sky.tree(self, r.on(e[0], e[1]), e[2], e[3])
	sky.sod(self, r.on(66, 352), 5.0, 90)
	_up(func(h): sky.tree(h, Vector3.ZERO, 1.4, 1), r.on(74, 362, 20), Vector3(188, 0, 12))
	# Aetherion: a stretch of colonnade, some of it the right way up
	for i in 4:
		sky.piece(self, "ae_column", r.on(87.0 + i * 3.2, 351.0 - i * 2.4), 0.0)
	_up(func(h):
		for i in 4: sky.piece(h, "ae_bay_arch", Vector3(-9 + i * 6, 0, 0), 0.0, {"solid": false}), r.on(97, 352, 15), Vector3(24, 60, 160))
	_up(func(h): sky.piece(h, "ae_rotunda", Vector3.ZERO, 0.0, {"s": 0.7, "solid": false}), r.on(112, 344, 18), Vector3(-34, 0, 50))
	# Ashen: the names in the floor
	q = spot(4)
	for i in 5:
		for j in 3:
			a.slab(self, q + Vector3(-2.6 + 1.3 * i, 0.27, -1.3 + 1.3 * j), Vector3(1.16, 0.05, 1.16), "ae_floor_dark", 0.0, false)
			var l := Bits.words(self, q + Vector3(-2.6 + 1.3 * i, 0.29, -1.3 + 1.3 * j), 0.0, ["ODA", "BRAM", "THE BOY", "HAL", "ESKE", "MARN", "TIL", "JORUN", "WIDOW KELL", "PIER", "ANN", "ANN", "DOV'S FATHER", "SMALL", "?"][i * 3 + j], 26, Color("#e8a870"))
			l.rotation_degrees = Vector3(-90, 90, 0)
	ash.piece(self, "anvil", r.on(101, 321), 60.0)
	ash.piece(self, "ae_house_a", r.on(103, 331), 270.0, {"s": 0.7})
	_up(func(h): ash.piece(h, "spire", Vector3.ZERO, 0.0, {"s": 0.6, "solid": false}), r.on(111, 318, 14), Vector3(130, 0, 30))
	# the Drowned Kingdom: water, standing up
	for e in [[93, 294, 20.0, 9.0, 11.0], [80, 291, -8.0, 8.0, 9.0]]:
		var pm := QuadMesh.new()
		pm.size = Vector2(e[3], e[4])
		var mi := MeshInstance3D.new()
		mi.mesh = pm
		mi.material_override = a._surf("recalled", {}) if false else Bits.plain(Color(0.10, 0.34, 0.36, 0.55), 0.05, 0.1)
		(mi.material_override as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		(mi.material_override as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
		mi.position = r.on(e[0], e[1], float(e[4]) * 0.5)
		mi.rotation_degrees.y = 180.0 + float(e[2])
		mi.set_meta("no_grain", true)
		add_child(mi)
	sea.piece(self, "ae_stoa", r.on(87, 288.5), 0.0, {"s": 0.7, "solid": false})
	sea.piece(self, "coral_1", r.on(94, 299), 0.0)
	sea.piece(self, "coral_0", r.on(78, 296), 70.0)
	_up(func(h): sea.piece(h, "ae_rotunda", Vector3.ZERO, 0.0, {"s": 0.7, "solid": false}), r.on(96, 282, 16), Vector3(160, 0, -20))
	# Frostbound: the lake, and her sword on the ice
	q = r.on(64, 292)
	a.disc(self, q + Vector3(0, 0.12, 0), 5.4, 0.3, Bits.plain(Color("#3c6a80"), 0.06, 0.1), 0.0, 26)
	ice.piece(self, "crystal_1", r.on(57, 288), 40.0, {"s": 0.8})
	ice.piece(self, "crystal_0", r.on(71, 287.5), 40.0, {"s": 0.7})
	var sw: Node3D = a.holder(self, "HerSword", q + Vector3(0.4, 0.2, 1.4), 30.0)
	a.slab(sw, Vector3(0, 0.03, 0), Vector3(0.05, 0.02, 0.95), "ae_metal_plain", 0.0, false)
	a.slab(sw, Vector3(0, 0.04, 0.50), Vector3(0.24, 0.03, 0.05), "ae_gold", 0.0, false)
	a.slab(sw, Vector3(0, 0.04, 0.62), Vector3(0.035, 0.03, 0.2), "ae_dark", 0.0, false)
	_up(func(h): ice.piece(h, "tower_e", Vector3.ZERO, 0.0, {"s": 0.8, "solid": false}), r.on(54, 280, 17), Vector3(170, 0, 24))
	# his own way in: the lit door at the bottom of the city
	a.piece(self, "ruin_arch", r.on(85, 311, -0.4), 160.0, {"s": 0.9, "solid": false})
	refresh()

func _up(make: Callable, p: Vector3, turn: Vector3) -> void:
	var h: Node3D = a.holder(self, "Hung%d" % _hang.size(), p)
	make.call(h)
	h.rotation_degrees = turn
	_hang.append([h, p, turn])

func refresh() -> void:
	var want: bool = GameState.has_flag("root.open") and not GameState.has_flag("boss.hollow_king.defeated") and not GameState.has_flag("depths.walked")
	if want and osric == null:
		osric = load("res://scripts/world/depths/osric.gd").new()
		add_child(osric)
		osric.begin(self)
	elif not want and osric != null and GameState.has_flag("depths.walked") and not osric.leaving:
		osric.leave()

func tick(delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	for i in _hang.size():
		var e: Array = _hang[i]
		(e[0] as Node3D).position = e[1] + Vector3(0, sin(t * 0.18 + i * 1.7) * 0.9, 0)
		(e[0] as Node3D).rotation_degrees.y = float(e[2].y) + t * (0.7 if i % 2 else -0.5)
	if osric != null and is_instance_valid(osric):
		osric.step(delta)
