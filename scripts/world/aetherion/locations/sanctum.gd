extends Node3D
## G. The Astral Sanctum. The suspended bridge (puzzle 4), the forecourt, the hall of bearers, the two
## regulators' chambers, the reliquary nobody drew, and the Crown Engine (puzzle 5).

var r
var k
var g
var a

const Water := preload("res://scripts/world/aetherion/locations/aqueduct.gd")
const FL := 84.3
const E := Vector3(544, 84.3, -10)
const TOP := 128.12
const BRIDGE := "puzzle.a_bridge.solved"
const CROWN := "puzzle.a_crown.solved"
const BEAM := "observatory.a_beam"
const LOAD := [2, 5, 3]
const RINGS := ["the low ring", "the middle ring", "the high ring"]
const SPANS := ["the far span", "the middle span", "the near span"]

var spans: Array[Node3D] = []
var hooks: Array[Node3D] = []
var brake: Node3D
var block_: StaticBody3D
var drum: Node3D
var leaves: Array[Node3D] = []
var door_body: StaticBody3D
var secret: Node3D
var studs := []
var rings: Array[Node3D] = []
var plat: Node3D
var cover: Node3D
var inflow: Array[Node3D] = []
var shaft: Node3D
var vaults: Array[ShaderMaterial] = []
var wheel: Node3D
var lens: Node3D
var _spin := 0.0
var _winding := false

func build() -> void:
	r.add_zone("The Sanctum Forecourt", Vector3(414, 60, -44), Vector3(474.5, 150, 30), "zone.aetherion.forecourt")
	r.add_zone("The Astral Sanctum", Vector3(474.5, 80, -46), Vector3(528, 112, 26), "zone.aetherion.sanctum")
	r.add_zone("The Crown Engine", Vector3(526, 80, -29), Vector3(562, 121, 9), "zone.aetherion.engine")
	_bridge()
	_forecourt()
	_hall()
	_north()
	_south()
	_engine()

# ------------------------------------------------------------------ puzzle 4: the suspended bridge
func _bridge() -> void:
	var y := 84.05
	for s in [-1.0, 1.0]:
		for x in [410.6, 438.4]:
			a.piece(self, "ae_pier", Vector3(x, 72.0, -10 + 4.6 * s), 0.0, {"s": Vector3(0.5, 1.0, 0.36)})
			a.piece(self, "ae_turret", Vector3(x, 84.0, -10 + 4.6 * s), 0.0, {"s": 1.3})
		a.chain(self, Vector3(411.0, 95.0, -10 + 4.2 * s), Vector3(438.0, 95.0, -10 + 4.2 * s), 5.0, 1.0)
		k.collider(self, Vector3(30.0, 3.0, 0.4), Vector3(424.5, y + 1.3, -10 + 2.45 * s))
	for i in range(3):          # 0 far, 1 middle, 2 near
		var h := Node3D.new()
		h.position = Vector3(434.4 - 9.9 * i, y, -10)
		add_child(h)
		a.piece(h, "ae_span", Vector3.ZERO, 0.0, {"s": Vector3(0.94, 0.9, 1.06), "solid": false})
		spans.append(h)
	block_ = k.collider(self, Vector3(0.5, 4.0, 8.0), Vector3(409.6, 86.0, -10))
	var deck: StaticBody3D = k.collider(self, Vector3(30.6, 0.6, 4.9), Vector3(424.5, y - 0.3, -10))
	deck.set_meta("deck", true)
	# The bridge-warden's station.
	var c := Vector3(405.4, 84.0, -17.4)
	a.piece(self, "ae_winch", c, 90.0, {"s": 1.2})
	drum = a.piece(self, "ae_winch_wheel", c + Vector3(-0.2, 1.3, 1.5), 90.0, {"solid": false})
	r.interact(self, c + Vector3(-1.9, 0, 0.4), "Wind", "the bridge drum", func(gm): _wind(gm), {"id": "bridge:wind", "radius": 1.7, "color": Color("#ffd27a"),
		"condition": func() -> bool: return not GameState.has_flag(BRIDGE), "blocked": "The brake is set. Leave it so."})
	brake = a.lever(self, c + Vector3(0.6, 0, -3.0), 90.0, "Throw", "the drum brake", func(gm): _brake(gm), {"id": "bridge:brake", "radius": 1.7,
		"condition": func() -> bool: return not GameState.has_flag(BRIDGE), "blocked": "The bridge is hanging on this brake."})
	for i in range(3):
		var p := Vector3(408.0, 84.0, -20.6 - 2.3 * i)
		a.block(self, p, Vector3(0.9, 1.2, 0.9), "ae_ashlar_dark")
		var hk := Node3D.new()
		hk.position = p + Vector3(0, 1.25, 0)
		add_child(hk)
		a.piece(hk, "ae_link", Vector3.ZERO, 0.0, {"s": 0.8, "solid": false})
		hooks.append(hk)
		for q in range(3 - i):        # notches: three for the far span, one for the near
			k.sphere(self, 0.07, p + Vector3(-0.47, 0.9 - 0.24 * q, 0), a.mat("ae_gold"))
		r.interact(self, p + Vector3(-0.9, 0, 0), "Couple the drum to", String(SPANS[i]), func(gm):
			GameState.set_flag("puzzle.a_bridge.hook", i)
			gm.play_chime(0.3)
			gm.show_toast("The drum chain is coupled to %s." % SPANS[i])
			refresh(), {"id": "bridge:hook%d" % i, "radius": 1.3, "condition": func() -> bool: return not GameState.has_flag(BRIDGE), "blocked": "The bridge is up."})
	r.record(self, Vector3(403.4, 84.0, -24.2), "a_bridge_rule", "lectern", 200.0)

func _wind(gm) -> void:
	if _winding:
		return
	if not GameState.has_flag("puzzle.a_bridge.released"):
		gm.show_toast("The drum will not turn. The brake is on.")
		return
	var i := int(GameState.get_flag("puzzle.a_bridge.hook", 2))
	var n := int(GameState.get_flag("puzzle.a_bridge.up", 0))
	if i < n:
		gm.show_toast("%s is already level." % String(SPANS[i]).capitalize())
		return
	gm.play_rumble()
	if is_inside_tree():
		drum.create_tween().tween_property(drum, "rotation:x", drum.rotation.x + TAU, 1.6)
	if i == n:
		GameState.set_flag("puzzle.a_bridge.up", n + 1)
		gm.show_toast(["The far span swings up and seats on the forecourt.", "The middle span locks into the far one.", "The near span meets the plaza. Now it only needs holding."][i])
		refresh()
	else:       # nothing beyond it to rest on
		_winding = true
		var h := spans[i]
		var home := h.position
		var tw := h.create_tween()
		tw.tween_property(h, "position:y", home.y + 3.4, 1.2)
		tw.tween_property(h, "position:y", home.y, 0.7).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		tw.tween_callback(func(): _winding = false)
		gm.show_toast("%s rises, finds nothing beyond it to rest on, and falls back." % String(SPANS[i]).capitalize())

func _brake(gm) -> void:
	var out := not GameState.has_flag("puzzle.a_bridge.released")
	if not out and int(GameState.get_flag("puzzle.a_bridge.up", 0)) == 3:
		GameState.set_flag(BRIDGE)
		GameState.set_flag("puzzle.a_bridge.released", false)
		gm.play_rumble()
		gm.show_toast("The brake bites. The bridge to the Sanctum holds.", Color("#ffe0a0"))
	else:
		GameState.set_flag("puzzle.a_bridge.released", out)
		gm.show_toast("The brake is off. The drum runs free." if out else "The brake is on.")
	refresh()

# ------------------------------------------------------------------ the forecourt
func _forecourt() -> void:
	a.piece(self, "ae_facade", Vector3(474.0, 84.0, -10), 90.0)
	# rock closed over the lintel
	a.block(self, Vector3(477.6, 95.4, -10), Vector3(5.6, 24.0, 13.0), "ae_rock", 0.0)
	a.piece(self, "ae_cliff_b", Vector3(477.0, 109.0, -10), 90.0, {"s": Vector3(1.2, 1.35, 0.8), "solid": false})
	a.piece(self, "ae_cliff_a", Vector3(476.4, 100.0, -31.0), 90.0, {"s": Vector3(0.9, 1.3, 0.7)})
	a.piece(self, "ae_cliff_a", Vector3(476.4, 100.0, 11.0), 90.0, {"s": Vector3(0.9, 1.3, 0.7)})
	for s in [-1.0, 1.0]:
		a.piece(self, "ae_plinth", Vector3(462, 84.0, -10 + 13.0 * s), 90.0, {"s": 0.85})
		a.piece(self, "ae_statue" if s < 0 else "ae_statue_b", Vector3(462, 88.2, -10 + 13.0 * s), 90.0, {"s": 0.95})
		a.banner(self, Vector3(469.0, 100.0, -10 + 8.2 * s), 90.0, 2.4, 9.0)
		a.lamp(self, Vector3(468.4, 84.0, -10 + 4.6 * s), s < 0.0, 1.8, 12.0)
		a.lamp(self, Vector3(447.0, 84.0, -10 + 6.6 * s), true, 1.4, 10.0)
	a.disc(self, Vector3(455, 84.1, -10), 5.4, 0.4, a.star_floor(5.4, {"stone_a": Color("#565d6c"), "gloss": 0.25, "worn_amt": 0.8}))
	a.rail(self, Vector3(440.6, 84, -28.6), Vector3(440.6, 84, -16.0), 0.25)
	a.rail(self, Vector3(440.6, 84, -4.0), Vector3(440.6, 84, 10.0), 0.25)
	a.debris(self, Vector3(462, 84, 6), 4.5, 8, 81)
	a.shards(self, Vector3(468.6, 84.0, -26.0), 1.1, true, 40.0)
	a.shards(self, Vector3(446.0, 84.0, -26.6), 0.8)
	r.waystone(self, Vector3(446.6, 84.0, 4.6), 130.0, "The Sanctum Forecourt")
	# A barricade, thrown up from the inside.
	a.Interior.bunch(k, self, [["ik_table_med", Vector3(470.0, 84.0, -14.4), 70.0], ["ik_cabinet", Vector3(469.4, 84.0, -6.2), 100.0], ["ik_crate", Vector3(467.6, 84.0, -13.0), 20.0]])
	r.record(self, Vector3(465.0, 84.0, -15.6), "a_barricade", "note", 60.0)
	k.inscription(self, Vector3(469.2, 86.4, -18.6), -90.0, "THE HEAVENS ARE NOT ABOVE YOU\nTHEY ARE HELD UP", Vector2(4.2, 1.2), 38, Color("#f0dcae"), a.mat("ae_metal_plain"))
	a.flight(self, Vector3(464, 78.05, 30), Vector3(458.6, 84.05, 9.0), 4.2)

# ------------------------------------------------------------------ the hall of bearers
func _hall() -> void:
	var c := Vector3(502, FL, -10)
	a.slab(self, c + Vector3(-1.0, 0, 0), Vector3(54.0, 0.9, 30.0), "ae_floor_dark")
	a.ramp(self, Vector3(471.0, 84.0, -10), Vector3(475.6, FL + 0.02, -10), 8.0)
	a.slab(self, Vector3(473.8, FL - 0.02, -10), Vector3(4.6, 0.5, 8.6), "ae_floor_dark", 0.0, false)
	var inside := {"ae_lime": "ae_lime_in"}
	var kinds := func(gap: int) -> Array:
		var out := []
		for i in range(8):
			out.append("arch" if i == gap else ("blind" if i % 2 == 0 else "window"))
		return out
	a.bays(self, Vector3(478, FL, -24.4), Vector3(526, FL, -24.4), kinds.call(3), 9.0, false, inside)
	a.bays(self, Vector3(478, FL, 4.4), Vector3(526, FL, 4.4), kinds.call(3), 9.0, true, inside)
	for z in [-24.4, 4.4]:
		a.bays(self, Vector3(478, FL + 9.0, z), Vector3(526, FL + 9.0, z), ["blind", "blind", "blind", "blind", "blind", "blind", "blind", "blind"], 6.0, z > 0.0, inside)
		a.block(self, Vector3(502, FL + 9.0, z + (1.2 if z > 0.0 else -1.2)), Vector3(50.0, 7.0, 1.2), "ae_ashlar_dark")
	# end walls: west behind the facade, east with the engine doors
	for s in [-1.0, 1.0]:
		a.block(self, Vector3(477.6, FL - 0.5, -10 + 9.4 * s), Vector3(1.6, 26.0, 11.2), "ae_ashlar")
		a.block(self, Vector3(526.6, FL - 0.5, -10 + 9.4 * s), Vector3(1.6, 26.0, 11.8), "ae_ashlar")
	a.block(self, Vector3(526.6, FL + 11.0, -10), Vector3(1.6, 14.5, 8.0), "ae_ashlar")
	a.block(self, Vector3(477.6, FL + 11.0, -10), Vector3(1.6, 14.5, 8.0), "ae_ashlar")
	# both end walls carry the same two storeys as the long sides, with a star rose over each door
	for x in [478.7, 525.6]:
		for z in [[-24.0, -14.4], [-5.6, 4.0]]:
			a.bays(self, Vector3(x, FL, z[0]), Vector3(x, FL, z[1]), ["blind", "blind"] if x > 500.0 else ["window", "blind"], 9.0, x > 500.0, inside)
			a.bays(self, Vector3(x, FL + 9.0, z[0]), Vector3(x, FL + 9.0, z[1]), ["window", "blind"], 6.0, x > 500.0, inside)
		var rose := Node3D.new()
		rose.position = Vector3(x + (0.35 if x < 500.0 else -0.35), FL + 17.6, -10)
		rose.rotation_degrees.z = -90.0 if x < 500.0 else 90.0
		add_child(rose)
		a.disc(rose, Vector3.ZERO, 4.3, 0.4, a.star_floor(4.3, {"stone_a": Color("#1c2747"), "stone_b": Color("#3a4c78"), "gloss": 0.9, "worn_amt": 0.0, "live": 0.55, "rays": 16.0}))
		a.light(self, Vector3(x + (4.0 if x < 500.0 else -4.0), FL + 16.4, -10), Color("#9db8ff"), 1.6, 15.0, 110.0)
	for e in [[490.0, -7.0], [503.0, -13.0], [515.0, -6.5]]:       # starlight through the broken webs of the vault
		a.beam(self, Vector3(e[0], FL + 0.1, e[1]), Vector3(e[0] + 3.0, FL + 23.0, e[1] * 0.6 - 4.0), 2.6, 1.0, Color("#b9ccff"), 0.10)
	vaults.append(a.sky_vault(self, c + Vector3(0, 15.0, 0), 14.6, 9.6, 50.0))
	for i in range(6):
		for s in [-1.0, 1.0]:
			var x := 481.6 + 7.4 * i
			if absf(x - 499.0) < 3.0:
				x += -2.4 if x < 499.0 else 2.4
			a.piece(self, "ae_column", Vector3(x, FL, -10 + 9.0 * s), 0.0, {"s": Vector3(1.25, 1.75, 1.25), "swap": inside})
	for s in [-1.0, 1.0]:
		a.slab(self, Vector3(502, FL + 14.6, -10 + 9.0 * s), Vector3(49.0, 1.2, 1.5), "ae_ashlar")
		a.piece(self, "ae_plinth", Vector3(520.4, FL, -10 + 8.4 * s), 90.0, {"s": 0.8})
		a.piece(self, "ae_bearer", Vector3(520.4, FL + 3.95, -10 + 8.4 * s), 90.0, {"s": 1.05, "swap": inside})
		for i in range(3):
			a.banner(self, Vector3(485.0 + 14.8 * i, FL + 13.6, -10 + 8.0 * s), 0.0 if s < 0.0 else 180.0, 1.9, 7.4)
	# the star road down the middle, and a dead model of the heavens on it
	a.disc(self, Vector3(502, FL + 0.03, -10), 7.0, 0.2, a.star_floor(7.0, {"gloss": 0.9, "worn_amt": 0.25}))
	a.disc(self, Vector3(502, FL + 0.6, -10), 2.6, 0.6, a.mat("ae_floor"), 0.0, 32)
	a.piece(self, "ae_globe", Vector3(502, FL + 0.6, -10), 0.0, {"s": 1.7})
	for e in [[484.0, -10.0, 1.7], [495.0, -17.0, 1.5], [509.0, -3.0, 1.5], [521.0, -10.0, 2.0]]:
		a.light(self, Vector3(e[0], FL + 6.0, e[1]), Color("#ffc58a"), e[2], 15.0, 90.0)
	a.light(self, Vector3(502, FL + 12.0, -10), Color("#7f9dff"), 1.4, 18.0, 90.0)
	for x in [487.0, 517.0]:
		for z in [-15.4, -4.6]:
			a.lamp(self, Vector3(x, FL, z), true, 0.9, 7.0)
	k.inscription(self, Vector3(525.6, FL + 12.4, -10), -90.0, "NO HAND ALONE", Vector2(5.0, 1.0), 64, Color("#f0dcae"), a.mat("ae_metal_plain"))
	r.record(self, Vector3(506.0, FL, -14.6), "a_hall_of_bearers", "lectern", 40.0)
	a.shards(self, Vector3(480.6, FL, -21.6), 1.0, true, 80.0)
	a.shards(self, Vector3(523.6, FL, 1.6), 0.9)
	a.debris(self, Vector3(490, FL, 0), 3.4, 6, 82, FL)
	# doors to the engine: two leaves that answer two levers
	for s in [-1.0, 1.0]:
		var h := Node3D.new()
		h.position = Vector3(526.2, FL, -10 + 3.6 * s)
		add_child(h)
		a.piece(h, "ae_door", Vector3.ZERO, 90.0 if s > 0.0 else -90.0, {"solid": false, "s": Vector3(1.03, 1.0, 1.0)})
		leaves.append(h)
	door_body = k.collider(self, Vector3(0.9, 11.0, 7.4), Vector3(526.2, FL + 5.5, -10))
	r.interact(self, Vector3(523.6, FL, -10), "Push", "the engine doors", func(gm): gm.show_toast("The doors stand open."), {"id": "sanctum:doors", "one_shot": true, "consumed_flag": "sanctum.a_doors.open",
		"condition": func() -> bool: return false, "blocked": func() -> String:
			var n := int(GameState.has_flag("sanctum.a_north")) + int(GameState.has_flag("sanctum.a_south"))
			return "Two bolts, one in either wall. One has drawn." if n == 1 else "Two bolts hold it, one running into either wall."})

func _hand(id: String, gm) -> void:
	GameState.set_flag("sanctum.a_" + id)
	gm.play_rumble()
	if GameState.has_flag("sanctum.a_north") and GameState.has_flag("sanctum.a_south"):
		GameState.set_flag("sanctum.a_doors.open")
		gm.show_toast("The second bolt draws. The engine doors swing back.", Color("#ffe0a0"))
	else:
		gm.show_toast("A bolt draws in the wall of the great hall. One of two.")
	refresh()

func _north() -> void:       # the load room: what the Crown weighs
	var c := Vector3(499, FL, -33.4)
	a.room(self, c, Vector3(17.0, 7.4, 15.6), [{"side": "s", "center": 0.0, "width": 4.2, "height": 5.6}, {"side": "e", "center": -4.4, "width": 2.4, "height": 3.4}], "ae_ashlar", "ae_floor_dark", true, 0.8, "ae_room_north")
	a.disc(self, c + Vector3(0, 0.05, 0), 4.6, 0.2, a.star_floor(4.6, {"gloss": 0.7, "worn_amt": 0.4}))
	a.piece(self, "ae_quadrant", c + Vector3(-5.6, 0, -4.6), 40.0, {"s": 1.1})
	for x in [-6.8, 6.8]:
		a.piece(self, "ae_column", c + Vector3(x, 0, 6.2), 0.0, {"s": Vector3(0.8, 0.70, 0.8)})
	a.light(self, c + Vector3(0, 5.4, 0), Color("#ffc890"), 1.7, 12.0)
	a.lamp(self, c + Vector3(-6.6, 0, 2.4), true, 0.9, 7.0)
	k.inscription(self, c + Vector3(0, 2.7, -7.66), 0.0, "THE CROWN AT REST\n\nLOW RING     • •\nMIDDLE RING     • • • • •\nHIGH RING     • • •", Vector2(4.6, 2.6), 40, Color("#f0dcae"), a.mat("ae_metal_plain"))
	r.record(self, c + Vector3(3.4, 0, -5.8), "a_load_table", "lectern", 200.0)
	a.lever(self, c + Vector3(-7.4, 0, -0.6), 90.0, "Draw", "the north bolt", func(gm): _hand("north", gm), {"id": "sanctum:north", "one_shot": true, "consumed_flag": "sanctum.a_north"})
	a.Interior.bunch(k, self, [["ik_cabinet", c + Vector3(7.8, 0, 3.4), 90.0], ["ik_table_med", c + Vector3(4.6, 0, 3.4), 0.0], ["ik_rack", c + Vector3(-7.9, 0, -3.6), 270.0]])
	for e in [-7.35, -1.45]:      # stone behind the niches either side of the hidden door
		a.block(self, c + Vector3(8.92, 0.0, e), Vector3(0.24, 3.6, 3.1), "ae_ashlar")
	# The reliquary behind the east wall. One stone of it sits proud.
	secret = Node3D.new()
	secret.position = c + Vector3(8.9, 0, -4.4)
	add_child(secret)
	a.block(secret, Vector3(0, -0.05, 0), Vector3(0.7, 3.5, 2.5), "ae_ashlar")
	k.sphere(secret, 0.1, Vector3(-0.36, 1.5, 0.7), a.mat("ae_gold"))
	r.interact(self, c + Vector3(7.7, 0, -4.4), "Press", "the proud stone", func(gm):
		GameState.set_flag("sanctum.a_reliquary.open")
		gm.play_rumble()
		gm.show_toast("The stone gives. A slab of the wall sinks away.")
		refresh(), {"id": "sanctum:secret", "one_shot": true, "consumed_flag": "sanctum.a_reliquary.open", "radius": 1.5})
	var v := c + Vector3(13.6, 0, -4.4)
	a.room(self, v, Vector3(7.8, 4.4, 6.2), [{"side": "w", "center": 0.0, "width": 2.4, "height": 3.4}], "ae_ashlar_dark", "ae_floor_dark", true, 0.8, "ae_room_reliquary")
	a.light(self, v + Vector3(0, 3.0, 0), Color("#a98cff"), 1.4, 8.0)
	a.shards(self, v + Vector3(2.4, 0, 1.8), 0.9)
	a.disc(self, v + Vector3(0, 0.03, 0), 2.1, 0.1, a.star_floor(2.1, {"gloss": 0.7, "worn_amt": 0.3}))
	a.piece(self, "ae_plinth", v + Vector3(0, 0, 2.1), 180.0, {"s": 0.24})      # an early, smaller Crown, kept out of the drawings
	a.piece(self, "ae_ring_2", v + Vector3(0, 2.0, 2.1), 0.0, {"s": 0.16, "tilt": Vector3(72, 0, 12), "solid": false})
	a.piece(self, "ae_ring_1", v + Vector3(0, 2.0, 2.1), 0.0, {"s": 0.1, "tilt": Vector3(24, 0, -30), "solid": false})
	a.lamp(self, v + Vector3(-3.0, 0, 2.3), true, 1.0, 6.0)
	a.piece(self, "ae_urn", v + Vector3(-3.2, 0, -2.5), 20.0, {"s": 0.8})
	r.record(self, v + Vector3(0.4, 0, -2.2), "a_reliquary", "note", 180.0)
	a.cache(self, v + Vector3(2.8, 0, -1.2), 90.0, "reliquary", {"quest.a_brass_lens": 1, "consumable.ember_draught": 2}, 160, "the sealed reliquary")

func _south() -> void:       # the ringers' room: where the shift changed and never changed back
	var c := Vector3(499, FL, 13.0)
	a.room(self, c, Vector3(17.0, 7.4, 14.6), [{"side": "n", "center": 0.0, "width": 4.2, "height": 5.6}], "ae_ashlar", "ae_floor_dark", true, 0.8, "ae_room_south")
	a.light(self, c + Vector3(0, 5.2, 1.0), Color("#ffb878"), 1.7, 12.0)
	for i in range(3):
		var p := c + Vector3(-5.4 + 3.0 * i, 0, 5.4)
		a.chain(self, p + Vector3(0, 7.2, 0), p + Vector3(0, 3.0, 0), 0.0, 0.7)
		a.piece(self, "ae_weight", p + Vector3(0, [1.2, 0.0, 1.8][i], 0), 10.0 * i, {"s": 1.5})
	a.piece(self, "ae_winch", c + Vector3(5.8, 0, 4.6), 200.0)
	a.Interior.bunch(k, self, [["ik_table_med", c + Vector3(3.4, 0, -1.4), 0.0], ["ik_chair", c + Vector3(2.4, 0, -2.8), 0.0], ["ik_chair", c + Vector3(4.4, 0, -2.6), 14.0], ["ik_rack", c + Vector3(-7.9, 0, -3.0), 270.0], ["ik_barrel", c + Vector3(7.2, 0, 0.8)]])
	r.record(self, c + Vector3(1.0, 0, 1.2), "a_ringers", "note", 170.0)
	a.lever(self, c + Vector3(-7.4, 0, 1.4), 90.0, "Draw", "the south bolt", func(gm): _hand("south", gm), {"id": "sanctum:south", "one_shot": true, "consumed_flag": "sanctum.a_south"})
	a.cache(self, c + Vector3(7.4, 0, -4.8), 90.0, "ringers", {"consumable.ember_draught": 1}, 60)
	a.lamp(self, c + Vector3(-6.6, 0, -5.4), true, 0.9, 7.0)

# ------------------------------------------------------------------ puzzle 5: the Crown's elevation
func _engine() -> void:
	var inside := {"ae_lime": "ae_lime_in"}
	a.disc(self, E + Vector3(0, 0.02, 0), 18.0, 1.0, a.star_floor(18.0, {"gloss": 0.8, "rays": 32.0, "worn_amt": 0.3}), 4.7, 64)
	a.disc(self, E + Vector3(0, -2.4, 0), 5.2, 0.4, a.mat("ae_ashlar_dark"), 0.0, 32)
	var rad: float = a.ring(self, E, 18, func(i): return "" if i == 0 else ("arch" if i in [5, 13] else ("blind" if i % 2 == 0 else "window")), 9.0, 0.0, inside, 90.0)
	a.ring(self, E + Vector3(0, 9.0, 0), 18, func(i): return "blind" if i % 3 != 0 else "window", 9.0, rad, inside, 90.0)
	for i in range(18):       # solid behind every opening
		var d := Basis(Vector3.UP, TAU * i / 18.0 + PI * 0.5) * Vector3(0, 0, -1)
		if i != 0:
			a.block(self, E + d * (rad + (3.4 if i in [5, 13] else 1.4)), Vector3(7.4, 9.0, 0.8), "ae_ashlar_dark", 90.0 + 20.0 * i)
		if i in [5, 13]:
			a.shards(self, E + d * (rad + 1.7), 1.0, true, 20.0 * i)
		var q := Basis(Vector3.UP, TAU * (i + 0.5) / 18.0 + PI * 0.5) * Vector3(0, 0, -1)
		a.piece(self, "ae_column", E + q * (rad - 0.9), 0.0, {"s": Vector3(0.95, 1.14, 0.95), "swap": inside})
	# threshold between hall and engine
	a.slab(self, Vector3(527.0, FL + 0.01, -10), Vector3(3.0, 0.5, 7.2), "ae_floor_dark", 0.0, false)
	k.collider(self, Vector3(3.4, 0.6, 7.2), Vector3(527.0, FL - 0.3, -10))
	for s in [-1.0, 1.0]:
		a.block(self, Vector3(527.8, FL, -10 + 4.0 * s), Vector3(1.4, 11.0, 1.4), "ae_ashlar")
	vaults.append(a.sky_vault(self, E + Vector3(0, 17.8, 0), rad + 0.4, 14.0, 0.0, 5.1))
	# the shaft through the rock
	var tube := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 5.05
	cm.bottom_radius = 5.05
	cm.height = 13.0
	cm.cap_top = false
	cm.cap_bottom = false
	cm.radial_segments = 32
	cm.flip_faces = true
	tube.mesh = cm
	tube.material_override = a.mat("ae_ashlar")
	tube.position = E + Vector3(0, TOP - 0.4 - 6.5 - E.y, 0)
	tube.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(tube)
	for i in range(4):
		var t := TAU * (i + 0.5) / 4.0
		a.block(self, E + Vector3(cos(t) * 4.85, -2.0, sin(t) * 4.85), Vector3(0.34, TOP - E.y + 1.8, 0.34), "ae_metal_plain", rad_to_deg(-t))
	# the great rings that carry the load
	for i in range(3):
		var p := Node3D.new()
		p.position = E + Vector3(0, 8.4 + 3.2 * i, 0)
		p.rotation_degrees = [Vector3(5, 0, 0), Vector3(-6, 40, 0), Vector3(4, 100, 0)][i]
		add_child(p)
		a.piece(p, "ae_ring_%d" % i, Vector3.ZERO, 0.0, {"s": [1.9, 1.95, 2.0][i], "solid": false})
		rings.append(p)
		# its regulator: a post of five studs, lit from the foot
		var ang := deg_to_rad([210.0, 270.0, 330.0][i])
		var rp := E + Vector3(-cos(ang), 0, sin(ang)) * 9.6
		if i == 1:
			rp = E + Vector3(0, 0, -9.6)
		var yaw := rad_to_deg(atan2(-(E.x - rp.x), -(E.z - rp.z)))
		a.piece(self, "ae_regulator", rp, yaw, {"solid": false})
		k.collider(self, Vector3(1.1, 3.4, 0.9), rp + Vector3(0, 1.7, 0), Vector3(0, yaw, 0))
		var b := Basis(Vector3.UP, deg_to_rad(yaw))
		var row: Array[MeshInstance3D] = []
		for q in range(5):
			row.append(k.sphere(self, 0.15, rp + b * Vector3(0, 0.9 + 0.5 * q, -0.48), a.mat("ae_bronze")))
		studs.append(row)
		k.inscription(self, rp + b * Vector3(0, 0.45, -0.5), yaw + 180.0, ["LOW", "MIDDLE", "HIGH"][i], Vector2(0.9, 0.34), 26, Color("#f0dcae"), a.mat("ae_metal_plain"), 0.06)
		r.interact(self, rp + b * Vector3(0, 0, -1.3), "Load", String(RINGS[i]), func(gm): _regulate(i, gm), {"id": "crown:reg%d" % i, "radius": 1.8, "color": Color("#a8c8ff"),
			"condition": func() -> bool: return not GameState.has_flag(CROWN), "blocked": "Balanced. Best not touched."})
	# water in from the high channel, onto the wheel
	var w := E + Vector3(11.8, 0, 6.8)
	a.disc(self, w + Vector3(0, 0.7, 0), 3.0, 0.9, a.mat("ae_pave"), 2.4, 28)
	a.slab(self, w + Vector3(2.0, 12.4, 1.2), Vector3(4.4, 0.8, 3.0), "ae_ashlar", 30.0, false)
	inflow.append(a.fall(self, w + Vector3(0.9, 12.6, 0.5), FL + 0.7, Vector3(-0.86, 0, -0.5), 2.2))
	inflow.append(a.water(self, w + Vector3(0, 0.55, 0), Vector2(4.8, 4.8), Vector2(0, 1), 0.9, true))
	wheel = a.piece(self, "ae_sheave", w + Vector3(-1.5, 2.6, 2.6), 30.0, {"s": 1.3, "solid": false})
	# light in from the Observatory, onto the great lens
	var ls := E + Vector3(11.2, 0, -8.0)
	lens = a.piece(self, "ae_scope", ls, 55.0, {"s": 1.6})
	shaft = a.beam(self, ls + Vector3(0, 3.4, 0), E + Vector3(4.6, 30.0, -2.0), 0.5, 1.6, Color("#cfe0ff"), 0.6)
	r.record(self, E + Vector3(-9.6, 0, 9.2), "a_crown_engine", "lectern", 320.0)
	for e in [[-11.0, -8.0], [-11.0, 8.0], [10.0, 11.0], [10.0, -12.0]]:
		a.light(self, E + Vector3(e[0], 5.0, e[1]), Color("#ffc083"), 1.5, 12.0, 90.0)
	a.light(self, E + Vector3(0, 13.0, 0), Color("#86a4ff"), 2.0, 20.0, 90.0)
	a.lever(self, E + Vector3(-7.2, 0, 2.6), 90.0, "Throw", "the Crown lever", func(gm): _raise(gm), {"id": "crown:lever", "radius": 1.9, "color": Color("#ffe0a0"),
		"condition": func() -> bool: return not GameState.has_flag(CROWN), "blocked": "The Crown is raised. The platform answers to the hand now."})
	# the platform, and the iris that covers its mouth while it is down
	plat = Node3D.new()
	add_child(plat)
	a.disc(plat, Vector3.ZERO, 4.55, 0.5, a.star_floor(4.55, {"worn_amt": 0.1, "live": 0.2}), 0.0, 40)
	cover = Node3D.new()
	add_child(cover)
	a.disc(cover, Vector3(E.x, TOP - 0.02, E.z), 5.0, 0.4, a.star_floor(5.0, {"worn_amt": 0.5}), 0.0, 40)
	var low := E + Vector3(0, 0.05, 0)
	var top := Vector3(E.x, TOP, E.z)
	plat.position = low
	a.lift(self, plat, low, top, "crown:lift", "the Crown platform", 9.0, {"exit_top": Vector3(-6.4, 0, 0), "exit_bottom": Vector3(-6.4, 0, 0),
		"condition": func() -> bool: return GameState.has_flag(CROWN), "blocked": "Forty metres of shaft, and nothing yet to lift with.",
		"start": func(_gm, _up): _set_cover(false),
		"done": func(_gm, up): _set_cover(not up)})

func _set_cover(on: bool) -> void:
	cover.visible = on
	for c in cover.find_children("*", "CollisionShape3D", true, false):
		(c as CollisionShape3D).set_deferred("disabled", not on)

func _reg(i: int) -> int:
	return int(GameState.get_flag("puzzle.a_crown.r%d" % i, 0))

func _regulate(i: int, gm) -> void:
	var v := (_reg(i) + 1) % 6
	GameState.set_flag("puzzle.a_crown.r%d" % i, v)
	gm.play_chime(0.12 + 0.12 * v)
	gm.show_toast("%s: %s." % [String(RINGS[i]).trim_prefix("the ").capitalize(), ["no load", "one", "two", "three", "four", "five"][v]])
	refresh()

func _raise(gm) -> void:
	gm.play_rumble()
	var wet: bool = Water.crown_fed()
	var lit := GameState.has_flag(BEAM)
	var even := range(3).all(func(i): return _reg(i) == LOAD[i])
	if wet and lit and even:
		GameState.set_flag(CROWN)
		gm.show_toast("Water, light and load. The great rings turn, and the Crown opens.", Color("#ffe0a0"))
	elif not wet:
		gm.show_toast("The wheel hangs still. No water comes down from the high channel.")
	elif not lit:
		gm.show_toast("The wheel turns, but the lens above the engine is dark.")
	else:
		gm.show_toast("The rings lurch, uneven, and sink back. The load is wrong.")
	refresh()

func refresh() -> void:
	var solved := GameState.has_flag(BRIDGE)
	var up := 3 if solved else int(GameState.get_flag("puzzle.a_bridge.up", 0))
	for i in range(spans.size()):
		var y: float = 84.05 - (0.0 if i < up else 7.0 + 1.5 * i)
		var tilt: float = 0.0 if i < up else [-24.0, 15.0, 30.0][i]
		a.tween(spans[i], "position:y", y, 1.8)
		a.tween(spans[i], "rotation_degrees:z", tilt, 1.8)
	for i in range(hooks.size()):
		hooks[i].position.y = 85.25 + (0.35 if int(GameState.get_flag("puzzle.a_bridge.hook", 2)) == i else 0.0)
	if brake != null:
		a.swing(brake, not GameState.has_flag("puzzle.a_bridge.released"))
	_enable(block_, not solved)
	for n in get_children():
		if n.has_meta("deck"):
			_enable(n, solved)
	var open := GameState.has_flag("sanctum.a_doors.open")
	for i in range(leaves.size()):
		a.tween(leaves[i], "rotation_degrees:y", (100.0 if i == 0 else -100.0) if open else 0.0, 2.6)
	_enable(door_body, not open)
	a.tween(secret, "position:y", FL - (3.6 if GameState.has_flag("sanctum.a_reliquary.open") else 0.0), 2.2)
	for i in range(studs.size()):
		for q in range(5):
			(studs[i][q] as MeshInstance3D).material_override = a.mat("ae_live" if q < _reg(i) else "ae_bronze")
			(studs[i][q] as MeshInstance3D).scale = Vector3.ONE * (1.25 if q < _reg(i) else 0.8)
	var wet: bool = Water.crown_fed()
	for n in inflow:
		n.visible = wet
	var lit := GameState.has_flag(BEAM)
	shaft.visible = lit
	a.paint(lens, "ae_lens", "ae_live" if lit else "ae_glass")
	var raised := GameState.has_flag(CROWN)
	for m in vaults:
		m.set_shader_parameter("awake", 1.0 if raised else 0.0)
	# After a load the platform is wherever Kael is.
	if not g.motion_lock and is_instance_valid(g.player):
		var pp: Vector3 = g.player.global_position
		var high := pp.y > 120.0 and Vector2(pp.x - E.x, pp.z - E.z).length() < 60.0
		plat.position.y = TOP if high else E.y + 0.05
		_set_cover(not high)

func _enable(body: Node, on: bool) -> void:
	for c in body.find_children("*", "CollisionShape3D", true, false):
		(c as CollisionShape3D).set_deferred("disabled", not on)

func tick(delta: float) -> void:
	_spin = move_toward(_spin, 1.0 if GameState.has_flag(CROWN) else 0.0, delta * 0.2)
	if _spin > 0.0:
		for i in range(rings.size()):
			rings[i].rotate_y(delta * [0.22, -0.3, 0.4][i] * _spin)
	if inflow.size() > 0 and inflow[0].visible:
		wheel.rotate_object_local(Vector3.RIGHT, delta * 0.9)
