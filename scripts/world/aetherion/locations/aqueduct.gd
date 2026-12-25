extends Node3D
## F. The Crown Aqueduct: the main out of the mountain, the gate house that shares it out, the gallery
## beneath, and the high channel that strides over Orison to the Crown. Its three gates feed puzzle 5.

var r
var k
var g
var a

const TOP := 107.0                 # floor of the high channel
const SHELF := 74.0
const GATES := [
	{"flag": "aqueduct.a_spill.closed", "title": "the Spill gate", "sign": "THE SPILL", "shut": "The Spill gate drops. The basin goes quiet.", "open": "The Spill gate lifts. Water goes to waste over the edge."},
	{"flag": "aqueduct.a_orison.closed", "title": "the Orison gate", "sign": "ORISON", "shut": "The Orison gate drops. Below, the city's canals run dry.", "open": "The Orison gate lifts. The canals fill again."},
	{"flag": "aqueduct.a_crown.open", "title": "the Crown gate", "sign": "THE CROWN", "shut": "The Crown gate drops.", "open": "The Crown gate lifts."},
]

var spill: Array[Node3D] = []
var city: Array[Node3D] = []
var crown: Array[Node3D] = []
var leaves: Array[Node3D] = []
var levers: Array[Node3D] = []
var shortcut: Node3D
var wheel: Node3D

## The Crown gets a working head of water only when nothing upstream takes a share.
static func crown_fed() -> bool:
	return GameState.has_flag("aqueduct.a_spill.closed") and GameState.has_flag("aqueduct.a_orison.closed") and GameState.has_flag("aqueduct.a_crown.open")

func build() -> void:
	r.add_zone("The Crown Aqueduct", Vector3(272, 60, -136), Vector3(324, 160, -72), "zone.aetherion.aqueduct")
	r.add_zone("The Maintenance Gallery", Vector3(279, 63, -127), Vector3(306, 72.6, -108), "zone.aetherion.gallery")
	_main()
	_works()
	_gallery()
	_old_channel()

func _h(x: float, z: float) -> float:
	return r.terrain.height_at(x, z)

## A run of arches from p to q (channel floor level), each pier carried down to rock or into the cloud.
func _run(p: Vector3, q: Vector3, broken := []) -> void:
	var l := p.distance_to(q)
	var n := int(round(l / 14.0))
	var yaw := rad_to_deg(atan2(-(q.z - p.z), q.x - p.x))
	for i in range(n):
		a.piece(self, "ae_aq_b" if i in broken else "ae_aq", p.lerp(q, (i + 0.5) / n), yaw, {"s": Vector3(l / n / 14.0, 1, 1), "solid": false})
	for i in range(n + 1):
		var c := p.lerp(q, float(i) / n)
		var low := maxf(_h(c.x, c.z), 24.0)
		var y := p.y - 29.6
		k.collider(self, Vector3(4.6, 60.0, 5.0), c + Vector3(0, -32.5, 0), Vector3(0, yaw, 0))
		while y > low:
			y -= 12.0
			a.piece(self, "ae_pier", Vector3(c.x, y, c.z), yaw, {"s": Vector3(1.0, 1.0, 0.95), "solid": false})

func _main() -> void:
	# Out of the mountain: a round-arched mouth, then three bays to the head tower.
	var mouth := Vector3(283, TOP + 1.0, -133)
	a.piece(self, "ae_bay_arch", mouth + Vector3(0, -2.6, -1.0), 180.0, {"s": Vector3(1.5, 1.2, 1.4), "solid": false})
	a.piece(self, "ae_cliff_b", mouth + Vector3(-8.0, -9.0, -3.0), 180.0, {"solid": false})
	a.piece(self, "ae_cliff_b", mouth + Vector3(8.0, -10.0, -3.0), 170.0, {"solid": false})
	_run(Vector3(283, TOP + 1.0, -133), Vector3(283, TOP + 1.0, -91))
	a.water(self, Vector3(283, TOP + 1.6, -112), Vector2(2.4, 42.0), Vector2(0, -1), 1.2)
	# The head tower, where the water is divided.
	a.piece(self, "ae_tower", Vector3(283, SHELF - 0.6, -88), 0.0, {"s": Vector3(0.95, 1.12, 0.95)})
	a.piece(self, "ae_turret", Vector3(283, TOP + 0.6, -88), 0.0, {"s": 0.9, "solid": false})
	a.banner(self, Vector3(283, TOP - 6.0, -83.2), 180.0, 2.4, 9.0)
	a.ivy(self, Vector3(278.6, 92, -88), 90.0, 1.4)
	# The Crown's own channel: ten bays over Orison, a turning pier, five more into the massif.
	_run(Vector3(283, TOP, -88), Vector3(423, TOP, -88), [6])
	_run(Vector3(423, TOP, -88), Vector3(480, TOP, -46))
	a.piece(self, "ae_tower_b", Vector3(423, TOP - 8.0, -88), 20.0, {"s": 0.9, "solid": false})
	a.piece(self, "ae_bay_arch", Vector3(479, TOP - 3.0, -46.6), 126.0, {"s": Vector3(1.5, 1.2, 1.4), "solid": false})
	a.piece(self, "ae_cliff_a", Vector3(481, TOP - 10.0, -40.0), 120.0, {"s": Vector3(0.7, 1.0, 0.8), "solid": false})
	a.piece(self, "ae_cliff_a", Vector3(484, TOP - 10.0, -53.0), 130.0, {"s": Vector3(0.6, 1.0, 0.8), "solid": false})
	city.append(a.water(self, Vector3(324, TOP + 0.55, -88), Vector2(74.0, 2.4), Vector2(-1, 0), 1.0))
	crown.append(a.water(self, Vector3(353, TOP + 0.56, -88), Vector2(139.0, 2.4), Vector2(-1, 0), 1.3))
	var leg: Node3D = a.water(self, Vector3(451.5, TOP + 0.56, -67), Vector2(70.0, 2.4), Vector2(-1, 0), 1.3)
	leg.rotation.y = atan2(-42.0, 57.0)
	crown.append(leg)
	# Orison's share leaves over the parapet, into a basin that drains beneath the terrace.
	var sx := 360.5
	a.slab(self, Vector3(sx, TOP + 0.3, -85.0), Vector3(3.2, 0.6, 1.6), "ae_pave", 0.0, false)
	city.append(a.fall(self, Vector3(sx, TOP + 0.6, -84.6), 93.4, Vector3(0, 0, 1), 2.6))
	a.disc(self, Vector3(sx, 93.7, -81.6), 3.0, 1.2, a.mat("ae_pave"), 2.4, 28)
	city.append(a.water(self, Vector3(sx, 93.45, -81.6), Vector2(4.8, 4.8), Vector2(0, 1), 0.6, true))
	a.disc(self, Vector3(sx, 93.12, -81.6), 2.4, 0.3, a.mat("ae_ashlar_dark"), 0.0, 28)

func _works() -> void:
	var c := Vector3(289.6, SHELF, -103.6)
	# The basin: whatever the city does not need falls here and leaves by the western lip.
	a.disc(self, c + Vector3(0, 0.75, 0), 4.2, 1.2, a.mat("ae_pave"), 3.4, 40)
	a.disc(self, c + Vector3(0, 0.1, 0), 3.5, 0.3, a.mat("ae_ashlar_dark"), 0.0, 32)
	a.slab(self, Vector3(286.4, TOP + 1.3, -103), Vector3(3.8, 0.6, 2.8), "ae_pave", 0.0, false)
	spill.append(a.fall(self, Vector3(287.4, TOP + 1.7, -103), SHELF + 0.6, Vector3(1, 0, 0), 2.4))
	spill.append(a.water(self, c + Vector3(0, 0.5, 0), Vector2(6.8, 6.8), Vector2(0, 1), 0.8, true))
	spill.append(a.water(self, Vector3(280.0, SHELF + 0.16, -103), Vector2(12.6, 2.2), Vector2(1, 0), 1.0))
	spill.append(a.fall(self, Vector3(273.4, SHELF + 0.2, -103), 30.0, Vector3(-1, 0, 0), 2.2))
	for s in [-1.0, 1.0]:
		a.slab(self, Vector3(279.8, SHELF + 0.24, -103 + 1.4 * s), Vector3(12.4, 0.5, 0.5), "ae_pave", 0.0, false)
	# The gate house: an open arcade with the three gates in it, and a hand lever before each.
	var y := SHELF + 0.05
	a.slab(self, Vector3(303.5, y + 0.05, -95.5), Vector3(17.5, 0.5, 10.0), "ae_floor")
	a.bays(self, Vector3(295.0, y, -99.8), Vector3(312.0, y, -99.8), ["window", "arch", "window"], 7.6, true)
	a.bays(self, Vector3(311.8, y, -100.0), Vector3(311.8, y, -91.0), ["window", "blind"], 7.6)
	a.slab(self, Vector3(303.5, y + 8.3, -95.5), Vector3(18.6, 0.7, 10.6), "ae_ashlar")
	for x in [295.4, 300.8, 306.2, 311.6]:
		a.piece(self, "ae_column", Vector3(x, y, -91.0), 0.0, {"s": Vector3(0.8, 0.96, 0.8)})
	for i in range(3):
		var e: Dictionary = GATES[i]
		var p := Vector3(298.2 + 5.0 * i, y + 0.9, -97.6)
		a.block(self, p + Vector3(0, -0.95, 0), Vector3(3.6, 0.9, 1.6), "ae_ashlar_dark")
		a.piece(self, "ae_sluice", p, 0.0, {"s": 0.62, "solid": false})
		leaves.append(a.piece(self, "ae_sluice_leaf", p, 0.0, {"s": 0.62, "solid": false}))
		a.chain(self, p + Vector3(0, 2.6, 0), p + Vector3(0, 7.4, 0), 0.0, 0.5)
		k.inscription(self, p + Vector3(0, -0.45, 0.88), 0.0, String(e["sign"]), Vector2(2.4, 0.5), 34, Color("#f0dcae"), a.mat("ae_metal_plain"), 0.1)
		levers.append(a.lever(self, Vector3(p.x, y, -95.2), 180.0, "Throw", String(e["title"]), func(gm): _throw(i, gm), {"id": "aqueduct:gate%d" % i, "radius": 1.9}))
	wheel = a.piece(self, "ae_sheave", Vector3(309.4, y + 5.6, -93.6), 0.0, {"s": 0.8, "solid": false})
	a.light(self, Vector3(303.0, y + 5.6, -94.6), Color("#ffcc90"), 1.6, 11.0)
	r.record(self, Vector3(296.6, y, -93.2), "a_water_rule", "lectern", 60.0)
	a.Interior.bunch(k, self, [["ik_table_med", Vector3(310.0, y, -96.6), 90.0], ["ik_crate", Vector3(309.6, y, -93.0), 24.0], ["ik_barrel", Vector3(296.4, y, -98.2)]])
	# The shelf itself
	for e in [[279.0, -114.0], [297.6, -115.6], [308.6, -100.0], [288.0, -80.4]]:
		a.lamp(self, Vector3(e[0], SHELF, e[1]), e[0] > 285.0, 1.4, 10.0)
	a.tree(self, Vector3(278.4, SHELF - 0.1, -96.0), 1.1, 0)
	a.tree(self, Vector3(309.0, SHELF - 0.1, -108.4), 0.9, 1)
	a.debris(self, Vector3(281, SHELF, -110), 4.0, 7, 61)
	a.piece(self, "ae_crane", Vector3(296.0, SHELF, -110.6), 90.0)
	a.rail(self, Vector3(275.2, SHELF, -118.0), Vector3(275.2, SHELF, -106.0), 0.3)
	a.rail(self, Vector3(275.2, SHELF, -100.0), Vector3(275.2, SHELF, -88.0), 0.3)
	r.waystone(self, Vector3(291.6, SHELF, -84.4), 180.0, "The Crown Aqueduct")

func _throw(i: int, gm) -> void:
	var e: Dictionary = GATES[i]
	var was := crown_fed()
	var on := not GameState.has_flag(e["flag"])
	GameState.set_flag(e["flag"], on)
	gm.play_rumble()
	var shut := on if i < 2 else not on
	if crown_fed() and not was:
		gm.show_toast("Every share is cut but one. The high channel fills, and runs for the Crown.", Color("#cfe0ff"))
	elif i == 2 and on:
		gm.show_toast("The Crown gate lifts, but the water is spent before it reaches the sill.")
	else:
		gm.show_toast(String(e["shut" if shut else "open"]))
	r.refresh_from_state()

func _gallery() -> void:
	var c := Vector3(292.6, 65.4, -121.2)
	var x := 302.0
	a.flight(self, Vector3(x, c.y + 0.02, -117.4), Vector3(x, SHELF + 0.05, -103.8), 3.6, true)
	for s in [-1.0, 1.0]:
		a.block(self, Vector3(x + 2.75 * s, c.y - 0.5, -110.2), Vector3(1.1, SHELF - c.y + 0.6, 14.0), "ae_ashlar_dark")
		a.slab(self, Vector3(x + 2.75 * s, SHELF + 0.95, -108.2), Vector3(0.8, 0.9, 9.2), "ae_ashlar")
	a.block(self, Vector3(x, 72.1, -114.4), Vector3(4.6, 1.75, 5.4), "ae_ashlar_dark")
	a.block(self, Vector3(x, 70.0, -117.3), Vector3(6.4, 2.4, 0.7), "ae_ashlar_dark")
	a.block(self, Vector3(x, c.y - 0.4, -103.2), Vector3(6.4, SHELF - c.y + 0.4, 0.7), "ae_ashlar_dark")
	a.room(self, c, Vector3(23.0, 4.5, 8.4), [{"side": "s", "center": x - c.x, "width": 3.9, "height": 4.4}], "ae_ashlar_dark", "ae_floor_dark", true, 0.8, "ae_room_gallery")
	# A running culvert down the middle, planked at each end.
	a.slab(self, c + Vector3(-2.0, 0.32, -1.6), Vector3(17.0, 0.34, 0.4), "ae_pave", 0.0, false)
	a.slab(self, c + Vector3(-2.0, 0.32, -3.9), Vector3(17.0, 0.34, 0.4), "ae_pave", 0.0, false)
	a.water(self, c + Vector3(-2.0, 0.2, -2.75), Vector2(17.0, 1.9), Vector2(1, 0), 1.0)
	for i in range(4):
		var px := -9.0 + 5.2 * i
		a.piece(self, "ae_column", c + Vector3(px, 0, 2.6), 0.0, {"s": Vector3(0.6, 0.56, 0.6)})
		a.piece(self, "ae_sheave", c + Vector3(px + 2.6, 2.6, -3.7), 90.0, {"s": 0.42, "solid": false})
	a.lamp(self, c + Vector3(6.4, 0, 2.8), true, 1.3, 9.0)
	a.lamp(self, c + Vector3(-6.4, 0, 2.8), true, 1.0, 8.0)
	a.light(self, c + Vector3(-2.0, 1.4, -2.6), Color("#7fc4e8"), 1.1, 7.0)
	a.Interior.bunch(k, self, [["ik_rack", c + Vector3(-10.9, 0, 1.4), 270.0], ["ik_table_med", c + Vector3(2.6, 0, 3.3), 0.0], ["ik_crate", c + Vector3(-9.4, 0, 3.4), 14.0], ["ik_pipe", c + Vector3(-10.6, 0, -1.0), 90.0]])
	r.record(self, c + Vector3(-7.4, 0, 1.0), "a_gallery_log", "note", 100.0)
	a.cache(self, c + Vector3(-10.4, 0, 0.2), 270.0, "gallery", {"consumable.ember_draught": 1, "quest.a_brass_lens": 1}, 80)

## The first aqueduct, long dry: a level walk back to the overlook path, once its gate is up.
func _old_channel() -> void:
	var y := SHELF + 0.25
	_run(Vector3(275, y, -84), Vector3(247, y, -84), [1])
	k.collider(self, Vector3(29.5, 0.6, 3.2), Vector3(261, y - 0.3, -84))
	for s in [-1.0, 1.0]:
		k.collider(self, Vector3(28.0, 2.8, 0.6), Vector3(261, y + 1.2, -84 + 2.0 * s))
	a.ramp(self, Vector3(279.5, SHELF, -84), Vector3(275.0, y + 0.02, -84), 3.4)
	a.slab(self, Vector3(276.8, y, -84), Vector3(4.0, 0.7, 3.6), "ae_pave", 0.0, false)
	a.ramp(self, Vector3(243.6, _h(243.6, -84), -84), Vector3(247.2, y + 0.02, -84), 3.4)
	a.slab(self, Vector3(246.0, y, -84), Vector3(3.6, 2.0, 3.8), "ae_pave", 0.0, false)
	var gx := 273.6
	a.piece(self, "ae_sluice", Vector3(gx, y, -84), 90.0, {"s": 1.0})
	shortcut = Node3D.new()
	shortcut.position = Vector3(gx, y, -84)
	add_child(shortcut)
	a.piece(shortcut, "ae_sluice_leaf", Vector3.ZERO, 90.0, {"solid": false})
	k.collider(shortcut, Vector3(0.5, 2.8, 3.4), Vector3(0, 1.4, 0))
	a.lever(self, Vector3(277.6, SHELF + 0.15, -81.4), 200.0, "Raise", "the dry gate", func(gm):
		GameState.set_flag("aqueduct.a_dry.open")
		gm.play_rumble()
		gm.show_toast("The dry gate lifts. The old channel runs level to the overlook path.")
		refresh(), {"id": "aqueduct:dry", "one_shot": true, "consumed_flag": "aqueduct.a_dry.open"})
	r.interact(self, Vector3(gx - 2.0, y, -84), "Examine", "the dry gate", func(gm): gm.show_toast("A gate across a dry channel. Its lever is on the other side."),
		{"id": "aqueduct:dry_far", "consumed_flag": "aqueduct.a_dry.open", "one_shot": true})

func refresh() -> void:
	var fed := crown_fed()
	for n in spill:
		n.visible = not GameState.has_flag(GATES[0]["flag"])
	for n in city:
		n.visible = not GameState.has_flag(GATES[1]["flag"])
	for n in crown:
		n.visible = fed
	for i in range(leaves.size()):
		var lifted := GameState.has_flag(GATES[i]["flag"]) == (i == 2)
		a.tween(leaves[i], "position:y", SHELF + 0.95 + (1.5 if lifted else 0.0), 1.2)
		a.swing(levers[i], lifted)
	if shortcut != null:
		a.tween(shortcut, "position:y", SHELF + 0.25 + (3.0 if GameState.has_flag("aqueduct.a_dry.open") else 0.0), 1.8)

func tick(delta: float) -> void:
	if wheel != null:
		wheel.rotate_object_local(Vector3.RIGHT, delta * (0.9 if crown_fed() else 0.3))
