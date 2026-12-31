extends Node3D
## C. Orison: the fallen sky-city. Market terrace (78), plaza of the Great Armillary (84), upper terrace (93).

var r
var k
var g
var a

const PLAZA := Vector3(381, 84, -8)
const STAR_SOCKETS := [Vector2(-1.9, 1.0), Vector2(-1.3, -0.9), Vector2(-0.5, -1.7), Vector2(0.5, -1.8), Vector2(1.4, -1.2), Vector2(1.0, 1.1), Vector2(-0.4, 1.7)]
const STAR_WANT := 0b1000110      # first and second finger, heel of the hand
const SOLVED := "puzzle.a_constellation.solved"

var rings: Array[Node3D] = []
var canal: Array[Node3D] = []
var stars: Array[Node3D] = []
var archive_door: Node3D
var _t := 0.0

func build() -> void:
	r.add_zone("Orison", Vector3(324, 70, -96), Vector3(414, 200, 36), "zone.aetherion.orison")
	_market()
	_plaza()
	_terrace_wall()
	_upper()
	_charts()
	_workshop()
	_roofs()
	_canal()

func _h(x: float, z: float) -> float:
	return r.terrain.height_at(x, z)

# ------------------------------------------------------------------ the market terrace, y 78
func _market() -> void:
	a.flight(self, Vector3(311.2, 66.05, -8), Vector3(327.4, 78.05, -8), 8.4)
	a.piece(self, "ae_bay_arch", Vector3(329.4, 78, -8), 90.0, {"s": Vector3(1.55, 1.2, 1.2)})
	for z in [-14.4, -1.6]:
		a.piece(self, "ae_turret", Vector3(329.4, 77.6, z), 0.0, {"s": 1.35})
	a.bays(self, Vector3(329.4, 78, -16.4), Vector3(329.4, 78, -34.4), ["window", "blind", "window"], 7.0)
	a.bays(self, Vector3(329.4, 78, 0.4), Vector3(329.4, 78, 12.4), ["blind", "window"], 7.0)
	a.banner(self, Vector3(327.9, 87.4, -13.0), 90.0, 1.4, 5.4)
	a.banner(self, Vector3(327.9, 87.4, -3.0), 90.0, 1.4, 5.4, a.CRIMSON)
	a.piece(self, "ae_house_b", Vector3(338, 78, -30.6), 180.0)
	a.piece(self, "ae_house_a", Vector3(349.4, 78, -31.4), 180.0)
	a.piece(self, "ae_house_d", Vector3(341, 78, 11.0), 0.0)
	a.piece(self, "ae_fountain", Vector3(339.4, 78.0, -8), 22.5)
	# Stalls still set for a market day.
	for e in [[333.6, -19.0, 180.0], [345.4, -21.6, 180.0], [333.8, 2.0, 20.0], [346.4, 2.6, -10.0]]:
		a.piece(self, "ae_stall", Vector3(e[0], 78, e[1]), e[2], {"vis": 160.0})
		var b := Basis(Vector3.UP, deg_to_rad(e[2]))
		a.Interior.prop(k, self, "ik_crate", Vector3(e[0], 78, e[1]) + b * Vector3(-1.5, 0, 0.8), e[2] + 12.0, 0.8)
		a.Interior.prop(k, self, "ik_barrel", Vector3(e[0], 78, e[1]) + b * Vector3(1.4, 0, 0.9), 0.0, 0.8)
	a.piece(self, "ae_crane", Vector3(345.8, 78, -26.6), 90.0)
	a.piece(self, "ae_urn", Vector3(335.4, 78, 5.6))
	a.piece(self, "ae_urn", Vector3(336.8, 78, 5.4), 0.0, {"tilt": Vector3(0, 0, 84), "solid": false})
	a.piece(self, "ae_bench", Vector3(343.8, 78, -13.0), 0.0)
	for e in [[332.0, -11.6], [332.0, -4.4], [345.6, -13.4], [345.6, -2.6]]:
		a.lamp(self, Vector3(e[0], 78, e[1]), e[1] < -4.0, 1.3, 9.0)
	a.tree(self, Vector3(349.4, _h(349.4, 12.0) - 0.2, 12.0), 0.9, 0)
	a.tree(self, Vector3(332.4, 78.0, -25.4), 0.8, 1)
	r.record(self, Vector3(336.0, 78, -18.4), "a_market_slate", "note", 160.0)
	a.flight(self, Vector3(347.2, 78.02, -8), Vector3(356.6, 84.05, -8), 10.0)
	a.rail(self, Vector3(326.0, 78, -36.8), Vector3(354.0, 78, -36.8), 0.2)

# ------------------------------------------------------------------ the plaza, y 84
func _plaza() -> void:
	r.waystone(self, Vector3(365.5, 84, -21.5), 215.0, "Orison")
	a.disc(self, PLAZA + Vector3(0, 0.1, 0), 13.5, 0.5, a.star_floor(13.5, {"stone_a": Color("#5d6470"), "gloss": 0.25, "rays": 16.0, "worn_amt": 0.8}))
	a.disc(self, PLAZA + Vector3(0, 0.75, 0), 5.0, 1.2, a.mat("ae_pave"))
	a.disc(self, PLAZA + Vector3(0, 1.3, 0), 3.6, 1.4, a.mat("ae_pave"))
	a.stoa(self, Vector3(360.0, 83.98, 2.0), 0.0)
	a.Interior.bunch(k, self, [["ik_sacks", Vector3(355.4, 84.28, 3.0), 20.0], ["ik_crate", Vector3(364.6, 84.28, 3.0), 80.0]])
	# The Great Armillary. Its axis leans to the Crown, not the pole.
	var hub := PLAZA + Vector3(0, 10.2, 0)
	a.piece(self, "ae_core", hub, 0.0)
	for i in range(3):
		var p := Node3D.new()
		p.position = hub
		p.rotation_degrees = [Vector3(74, 20, 0), Vector3(38, 110, 0), Vector3(12, 60, 0)][i]
		add_child(p)
		a.piece(p, "ae_ring_%d" % i, Vector3.ZERO, 0.0, {"s": 1.18, "solid": false})
		rings.append(p)
	k.inscription(self, PLAZA + Vector3(-5.2, 0.95, 0), -90.0, "WHAT TURNS HERE\nTURNS THE WORLD BELOW", Vector2(2.9, 1.0), 36, Color("#f0dcae"), a.mat("ae_metal_plain"))
	# The assembly hall, and houses round the square.
	a.piece(self, "ae_rotunda", Vector3(399.6, 84, 18.4), 0.0)
	a.piece(self, "ae_tower", Vector3(357.4, 84, 25.4), 15.0, {"s": 0.95})
	a.piece(self, "ae_house_c", Vector3(360.4, 84, 9.0), 270.0)
	a.piece(self, "ae_house_r", Vector3(361.2, 84, -34.2), 200.0)
	a.debris(self, Vector3(366, 84, -31), 5.0, 9, 41)
	a.piece(self, "ae_statue", Vector3(368.6, 84, 27.0), 180.0, {"s": 0.62})
	a.piece(self, "ae_statue_r", Vector3(376.2, 84, 27.0), 180.0, {"s": 0.62})
	for i in range(8):
		var t := TAU * (i + 0.5) / 8.0
		a.lamp(self, PLAZA + Vector3(cos(t), 0, sin(t)) * 15.6, i != 2 and i != 5, 1.5, 11.0)
	for e in [[388.0, 6.0, 1.15, 0], [366.0, 16.6, 1.0, 1], [408.4, -1.0, 0.9, 2], [371.0, 22.0, 0.8, 0], [385.6, -30.4, 1.1, 1]]:
		_bed(Vector3(e[0], 84, e[1]), e[2], e[3])
	for e in [[374.0, 5.6, 20.0], [389.4, -20.6, 140.0], [372.6, -21.0, 40.0]]:
		a.piece(self, "ae_bench", Vector3(e[0], 84.1, e[1]), e[2])
	a.rail(self, Vector3(377.0, 84, 31.2), Vector3(389.0, 84, 31.2), 0.2)
	a.rail(self, Vector3(362.0, 84, 31.2), Vector3(367.4, 84, 31.2), 0.2)
	a.rail(self, Vector3(409.4, 84, -30.0), Vector3(409.4, 84, -14.6), 0.2)
	# A lecture that stopped mid-line.
	a.piece(self, "ae_quadrant", Vector3(395.0, 84, -26.0), 215.0)
	a.piece(self, "ae_star_table", Vector3(390.6, 84.0, -27.4), 0.0, {"s": 0.8})
	for e in [[391.0, -23.4, 10.0], [393.0, -22.2, 24.0], [388.8, -22.8, -14.0]]:
		a.Interior.prop(k, self, "ik_chair", Vector3(e[0], 84, e[1]), e[2])
	a.Interior.piece(self, "ik_chair", Vector3(394.9, 84.25, -21.4), 70.0, Vector3.ONE, "sanctuary", true).rotation_degrees.x = 88.0
	r.record(self, Vector3(388.4, 84, -26.2), "a_last_lecture", "note", 30.0)

## A planting bed with an autumn tree.
func _bed(p: Vector3, s: float, i: int) -> void:
	a.disc(self, p + Vector3(0, 0.55, 0), 1.7 * s, 0.7, a.mat("ae_pave"), 1.35 * s, 12)
	a.disc(self, p + Vector3(0, 0.4, 0), 1.4 * s, 0.4, a.mat("ae_sod"), 0.0, 12)
	a.tree(self, p + Vector3(0, 0.35, 0), s, i)
	for q in range(2):
		a.heath(self, p + Vector3(cos(q * 2.6 + i) * 0.8, 0.38, sin(q * 2.6 + i) * 0.8) * Vector3(s, 1, s), 0.75, q + i)

func _terrace_wall() -> void:
	# The retaining arcade between plaza and upper terrace: nine metres, one storey of the city.
	a.block(self, Vector3(359.4, 82, -49.2), Vector3(18.4, 11.05, 6.4), "ae_ashlar")
	a.block(self, Vector3(394.6, 82, -49.2), Vector3(31.2, 11.05, 6.4), "ae_ashlar")
	a.bays(self, Vector3(350.4, 84, -45.7), Vector3(368.4, 84, -45.7), ["blind", "arch", "blind"], 9.0, true)
	a.bays(self, Vector3(379.4, 84, -45.7), Vector3(409.4, 84, -45.7), ["blind", "arch", "window", "arch", "blind"], 9.0, true)
	for x in [368.9, 379.1]:
		a.piece(self, "ae_turret", Vector3(x, 84.0, -44.6), 0.0, {"s": 1.25})
	a.flight(self, Vector3(374, 84.05, -44.0), Vector3(374, 93.08, -60.0), 9.2)
	a.rail(self, Vector3(351, 93.05, -46.4), Vector3(368, 93.05, -46.4), 0.15)
	a.rail(self, Vector3(380, 93.05, -46.4), Vector3(396.4, 93.05, -46.4), 0.15)
	a.rail(self, Vector3(400.6, 93.05, -46.4), Vector3(409.6, 93.05, -46.4), 0.15)
	for e in [[353.6, 1.3], [365.4, 1.0], [383.0, 1.2], [396.0, 1.4], [407.6, 1.1]]:
		a.ivy(self, Vector3(e[0], 92.6, -44.9), 180.0, e[1])
	a.banner(self, Vector3(388.4, 92.0, -44.7), 180.0, 2.2, 6.6)
	a.banner(self, Vector3(400.4, 92.0, -44.7), 180.0, 2.2, 6.6, a.CRIMSON)

# ------------------------------------------------------------------ the upper terrace, y 93
func _upper() -> void:
	a.piece(self, "ae_house_c", Vector3(351.6, 93, -79.4), 180.0)
	a.piece(self, "ae_house_s", Vector3(405.0, 93, -58.4), 90.0)
	a.piece(self, "ae_tower", Vector3(407.0, 92.4, -80.0), 0.0, {"s": 0.8})
	for e in [[365.0, -56.0, 1.0, 2], [383.0, -57.0, 0.9, 0], [366.4, -80.0, 1.2, 1]]:
		_bed(Vector3(e[0], 93, e[1]), e[2], e[3])
	for e in [[368.0, -62.6], [380.0, -62.6], [368.0, -76.0], [380.0, -76.0]]:
		a.lamp(self, Vector3(e[0], 93, e[1]), e[0] < 375.0, 1.4, 10.0)
	a.flight(self, Vector3(374, 93.05, -80.0), Vector3(374, 110.05, -106.4), 7.0)
	for s in [-1.0, 1.0]:
		a.piece(self, "ae_plinth", Vector3(374 + 6.6 * s, 93, -78.6), 180.0, {"s": 0.6})
		a.piece(self, "ae_statue" if s < 0.0 else "ae_statue_r", Vector3(374 + 6.6 * s, 95.9, -78.6), 180.0, {"s": 0.6})
	a.Interior.bunch(k, self, [["ik_crate", Vector3(357.6, 93, -76.0), 15.0], ["ik_barrel", Vector3(358.8, 93, -75.4)], ["ik_table_med", Vector3(401.6, 93, -53.0), 90.0], ["ik_chair", Vector3(400.2, 93, -53.0), 270.0]])
	r.record(self, Vector3(400.4, 93, -61.8), "a_house_letter", "note", 90.0)

# ------------------------------------------------------------------ puzzle 3: the broken constellation
func _charts() -> void:
	var c := Vector3(392, 93.12, -68)
	a.slab(self, c, Vector3(17.6, 0.7, 11.6), "ae_floor_dark")
	a.bays(self, c + Vector3(-8.4, 0, 5.4), c + Vector3(8.4, 0, 5.4), ["window", "door", "window"], 7.4, true)
	a.bays(self, c + Vector3(-8.4, 0, 5.4), c + Vector3(-8.4, 0, -5.4), ["blind", "window"], 7.4)
	a.bays(self, c + Vector3(8.4, 0, 5.4), c + Vector3(8.4, 0, -5.4), ["blind", "blind"], 7.4)
	a.bays(self, c + Vector3(-8.4, 0, -5.4), c + Vector3(8.4, 0, -5.4), ["blind", "door", "blind"], 7.4)
	a.slab(self, c + Vector3(0, 8.1, 0), Vector3(18.6, 0.75, 12.6), "ae_ashlar")
	a.piece(self, "ae_vault_charts", c, 0.0, {"solid": false, "swap": {"ae_lime": "ae_lime_in", "ae_lapis": "ae_vault"}})
	a.piece(self, "ae_turret", c + Vector3(-7.4, 8.0, 4.6), 0.0, {"s": 0.8})
	a.piece(self, "ae_turret", c + Vector3(7.4, 8.0, 4.6), 0.0, {"s": 0.8})
	a.piece(self, "ae_scope", c + Vector3(1.0, 8.1, -1.0), 20.0)
	a.light(self, c + Vector3(0, 5.2, 0), Color("#ffce95"), 1.6, 11.0)
	k.inscription(self, c + Vector3(0, 5.5, 6.45), 0.0, "THE HOUSE OF CHARTS", Vector2(4.2, 0.8), 46, Color("#f0dcae"), a.mat("ae_metal_plain"))
	a.Interior.bunch(k, self, [["ik_cabinet", c + Vector3(-7.4, 0, -2.4), 270.0], ["ik_rack", c + Vector3(7.5, 0, -2.6), 90.0], ["ik_desk", c + Vector3(6.4, 0, 3.4), 90.0]])
	if a.Props.on():
		a.Props.shelf(k, self, c + Vector3(-7.6, 0, 1.5), 270.0, 1)
		a.Props.shelf(k, self, c + Vector3(-5.2, 0, -4.6), 180.0, 2)
		a.Props.shelf(k, self, c + Vector3(-3.7, 0, -4.6), 180.0, 3)
		a.Props.shelf(k, self, c + Vector3(5.0, 0, -4.6), 180.0, 4)
		a.Props.put(k, self, "armillary", c + Vector3(6.4, 0, 0.9), 30.0, {"s": 1.3})
		a.Props.put(k, self, "globe", c + Vector3(-5.9, 0, -2.9), 0.0, {"s": 1.05})
		a.Props.desk(k, self, c + Vector3(6.4, 0.93, 3.4), 90.0, 0)
		a.Props.put(k, self, "candleholders", c + Vector3(7.1, 0, 5.0), 0.0, {"v": 2, "s": 1.9, "solid": false})
		a.Props.light(k, self, c + Vector3(7.0, 1.9, 4.8), 1.0, 7.0)
	# The floor chart: seven sockets, three stars missing. The Open Hand.
	a.disc(self, c + Vector3(0, 0.08, 0), 3.4, 0.3, a.star_floor(3.4, {"gloss": 0.6, "worn_amt": 0.3}))
	for i in range(7):
		var p := c + Vector3(STAR_SOCKETS[i].x * 1.25, 0.08, STAR_SOCKETS[i].y * 1.25)
		a.disc(self, p + Vector3(0, 0.34, 0), 0.26, 0.34, a.mat("ae_metal_plain"), 0.0, 10)
		var s := _star(0.42)
		s.position = p + Vector3(0, 0.62, 0)
		add_child(s)
		stars.append(s)
		r.interact(self, p, "Set or lift", ["the thumb", "the first finger", "the second finger", "the third finger", "the last finger", "the edge of the hand", "the heel of the hand"][i], func(gm): _socket(i, gm),
			{"id": "constellation:%d" % i, "radius": 1.0, "height": 1.2, "color": Color("#a8c8ff"), "condition": func() -> bool: return not GameState.has_flag(SOLVED), "blocked": "The Open Hand is whole."})
	r.record(self, c + Vector3(-5.6, 0, 3.2), "a_open_hand", "lectern", 40.0)
	_star_piece(Vector3(398.4, 93.95, -64.4), 1)
	archive_door = Node3D.new()
	archive_door.position = c + Vector3(0, 0, -5.4)
	add_child(archive_door)
	a.block(archive_door, Vector3(0, -0.1, 0), Vector3(3.0, 5.2, 0.5), "ae_metal_plain")
	var seal := _star(0.9)
	seal.position = Vector3(0, 2.7, 0.35)
	seal.rotation_degrees.x = 0.0
	archive_door.add_child(seal)
	# The hidden archive.
	var v := Vector3(392, 93.12, -78.6)
	a.room(self, v, Vector3(12.0, 5.6, 8.6), [{"side": "s", "center": 0.0, "width": 3.2, "height": 5.0}], "ae_ashlar", "ae_floor_dark", true, 0.8, "ae_room_archive")
	a.slab(self, v + Vector3(0, 6.7, 0), Vector3(14.4, 0.5, 11.0), "ae_ashlar", 0.0, false)
	a.Interior.bunch(k, self, [["ik_cabinet", v + Vector3(-4.0, 0, -3.8), 180.0], ["ik_cabinet", v + Vector3(-1.4, 0, -3.8), 180.0], ["ik_cabinet", v + Vector3(5.6, 0, -1.0), 90.0], ["ik_table_med", v + Vector3(-3.4, 0, 1.0), 90.0]])
	a.piece(self, "ae_globe", v + Vector3(3.6, 0, -2.6), 40.0)
	a.light(self, v + Vector3(0, 3.6, 0), Color("#ffcf9a"), 1.3, 9.0)
	a.lamp(self, v + Vector3(4.4, 0, 2.8), true, 0.8, 6.0)
	if a.Props.on():
		a.Props.shelf(k, self, v + Vector3(-5.8, 0, -1.6), 270.0, 5)
		a.Props.shelf(k, self, v + Vector3(-5.8, 0, -0.1), 270.0, 6)
		a.Props.shelf(k, self, v + Vector3(5.8, 0, 0.9), 90.0, 7)
		a.Props.desk(k, self, v + Vector3(-3.4, 0.93, 1.0), 90.0, 1)
	r.record(self, v + Vector3(1.4, 0, -2.6), "a_sealed_minutes", "lectern", 180.0)
	a.cache(self, v + Vector3(-4.6, 0, 2.8), 270.0, "chart_archive", {"relic.a_fall_control": 1, "quest.a_brass_lens": 1}, 140, "the sealed case")

func _star(s: float) -> Node3D:
	var n := Node3D.new()
	for i in range(4):
		var pm := PrismMesh.new()
		pm.size = Vector3(0.22, 1.0 if i % 2 == 0 else 0.62, 0.12) * s
		for q in [0.0, 180.0]:
			var mi := MeshInstance3D.new()
			mi.mesh = pm
			mi.material_override = a.mat("ae_gold")
			mi.basis = Basis(Vector3.BACK, deg_to_rad(45.0 * i + q))
			mi.position = mi.basis.y * pm.size.y * 0.5
			n.add_child(mi)
	return n

## Loose stars Kael finds: in the House of Charts, the workshop and the Observatory's upper deck.
func _star_piece(p: Vector3, i: int) -> void:
	var flag := "puzzle.a_constellation.piece%d" % i
	var h := Node3D.new()
	h.position = p
	add_child(h)
	var s := _star(0.5)
	s.rotation_degrees.x = -80.0
	h.add_child(s)
	h.visible = not GameState.has_flag(flag)
	h.set_meta("flag", flag)
	h.add_to_group("aeth_star_piece")
	r.interact(h, Vector3(0, -0.9, 0), "Take", "the loose star", func(gm):
		GameState.set_flag(flag)
		r.give("quest.a_star")
		h.visible = false
		gm.play_chime(0.5), {"id": "star:%d" % i, "one_shot": true, "consumed_flag": flag, "color": Color("#ffe2a0"), "radius": 2.0})

func _socket(i: int, gm) -> void:
	var m := int(GameState.get_flag("puzzle.a_constellation.set", 0))
	if m & (1 << i):
		m &= ~(1 << i)
		GameState.add_item("quest.a_star", 1)
		gm.show_toast("You lift the star back out.")
	elif GameState.item_count("quest.a_star") > 0:
		GameState.remove_item("quest.a_star")
		m |= 1 << i
		gm.play_chime(0.3 + 0.1 * i)
		gm.show_toast("The star seats with a click.")
	else:
		gm.show_toast("An empty socket, the shape of an eight-pointed star. You have none to set.")
		return
	GameState.set_flag("puzzle.a_constellation.set", m)
	if m == STAR_WANT:
		GameState.set_flag(SOLVED)
		gm.play_rumble()
		gm.show_toast("The Open Hand is whole. Behind the north wall, something lets go.", Color("#ffe0a0"))
	elif _count(m) == 3:
		gm.show_toast("Three stars set. The figure is wrong: this is no hand.")
	refresh()

func _count(m: int) -> int:
	var n := 0
	for i in range(7):
		n += (m >> i) & 1
	return n

# ------------------------------------------------------------------ the instrument workshop (kept for Orin Pell)
func _workshop() -> void:
	var c := Vector3(356, 93.1, -61.5)
	a.slab(self, c, Vector3(13.6, 0.6, 10.0), "ae_pave")
	a.bays(self, c + Vector3(6.2, 0, 4.4), c + Vector3(6.2, 0, -4.4), ["arch", "arch"], 6.4)
	a.bays(self, c + Vector3(-6.2, 0, 4.4), c + Vector3(6.2, 0, 4.4), ["window", "window"], 6.4)
	a.bays(self, c + Vector3(-6.2, 0, -4.4), c + Vector3(6.2, 0, -4.4), ["blind", "window"], 6.4)
	a.bays(self, c + Vector3(-6.2, 0, 4.4), c + Vector3(-6.2, 0, -4.4), ["blind", "window"], 6.4)
	a.slab(self, c + Vector3(0, 7.0, 0), Vector3(14.2, 0.7, 10.6), "ae_ashlar")
	a.piece(self, "ae_crane", c + Vector3(8.6, 0, -4.8), 0.0, {"s": 0.8})
	a.Interior.bunch(k, self, [["ik_table_med", c + Vector3(-4.8, 0, 0), 90.0, 1.1], ["ik_rack", c + Vector3(-2.6, 0, -3.8), 180.0], ["ik_cabinet", c + Vector3(1.0, 0, -3.8), 180.0], ["ik_desk", c + Vector3(-2.4, 0, 3.2), 180.0], ["ik_crate", c + Vector3(4.2, 0, -3.2), 18.0], ["ik_chair", c + Vector3(-2.4, 0, 2.2), 0.0]])
	for e in [["ik_gear", Vector3(-4.8, 0.98, 0.5), 0.0, 0.45], ["ik_lens", Vector3(-4.8, 0.98, -0.6), 30.0, 0.5], ["ik_gear", Vector3(3.2, 0.4, -3.6), 40.0, 0.8]]:
		a.Interior.piece(self, e[0], c + (e[1] as Vector3), e[2], Vector3.ONE * float(e[3]), "sanctuary", true)
	a.piece(self, "ae_ring_2", c + Vector3(1.6, 0.35, 0.6), 0.0, {"s": 0.42, "tilt": Vector3(6, 0, 4), "solid": false})
	a.piece(self, "ae_scope", c + Vector3(3.0, 0, 2.6), 250.0, {"s": 0.6})
	a.light(self, c + Vector3(0, 4.2, 0), Color("#ffc489"), 1.8, 10.0)
	if a.Props.on():
		a.Props.put(k, self, "globe", c + Vector3(-5.0, 0, 2.9), 120.0, {"s": 1.2})
		a.Props.put(k, self, "armillary", c + Vector3(-4.8, 0.95, 0.0), 40.0, {"s": 0.42, "solid": false})
		a.Props.put(k, self, "lantern_wood", c + Vector3(-2.4, 0.93, 3.2), 10.0)
		a.Props.put(k, self, "bucket", c + Vector3(4.9, 0, -2.4), 0.0)
		for i in range(3):
			a.Props.put(null, self, "scroll", c + Vector3(-3.0 + 0.3 * i, 0.96, 3.1), 30.0 * i)
	r.record(self, c + Vector3(4.4, 0, 1.0), "a_workshop", "note", 270.0)
	_star_piece(c + Vector3(-4.8, 1.05, -1.4), 2)

# ------------------------------------------------------------------ the rooftops
func _roofs() -> void:
	# Two flat roofs stepped off the upper terrace; planks laid by people who stopped using the street.
	a.piece(self, "ae_house_b", Vector3(398.6, 84, -37.2), 180.0)
	a.piece(self, "ae_house_b", Vector3(383.6, 84, -37.6), 180.0)
	a.gangway(self, Vector3(398.6, 93.75, -46.0), Vector3(398.6, 93.75, -41.0), 2.0)
	a.ramp(self, Vector3(398.6, 93.05, -48.2), Vector3(398.6, 93.75, -46.0), 2.0)
	a.block(self, Vector3(398.6, 92.4, -39.6), Vector3(2.0, 0.7, 1.4), "ae_ashlar")
	a.gangway(self, Vector3(393.8, 93.6, -37.4), Vector3(388.4, 93.6, -37.4), 1.8)
	for x in [394.6, 387.4]:
		a.block(self, Vector3(x, 92.4, -37.4), Vector3(1.2, 0.6, 1.8), "ae_ashlar")
	a.piece(self, "ae_scope", Vector3(381.6, 92.45, -35.6), 260.0, {"s": 0.7})
	a.Interior.bunch(k, self, [["ik_crate", Vector3(400.8, 92.45, -35.2), 12.0], ["ik_barrel", Vector3(401.8, 92.45, -36.4)], ["ik_sacks", Vector3(380.4, 92.45, -39.4), 30.0]])
	a.cache(self, Vector3(384.4, 92.45, -40.0), 200.0, "rooftop", {"consumable.ember_draught": 2}, 60)
	r.record(self, Vector3(396.4, 92.45, -35.2), "a_rooftop", "note", 0.0)
	# From the second roof a ladder drops to the plaza.
	r.ladder(self, Vector3(383.6, 84.05, -32.7), Vector3(383.6, 93.5, -33.6), Vector3(0, 0, -1), "the roof ladder")

# ------------------------------------------------------------------ the canal (runs when the Orison sluice is open)
func _canal() -> void:
	var wet := func(n: Node3D) -> void: canal.append(n)
	for e in [[Vector3(361.4, 84.0, -41.6), Vector2(8.0, 4.6)], [Vector3(354.4, 84.0, -27.2), Vector2(2.2, 26.0)], [Vector3(354.4, 84.0, 8.6), Vector2(2.2, 22.0)], [Vector3(337.0, 78.0, 20.0), Vector2(27.0, 2.2)]]:
		var c: Vector3 = e[0]
		var s: Vector2 = e[1]
		wet.call(a.water(self, c + Vector3(0, 0.17, 0), s, Vector2(0, 1) if s.y > s.x else Vector2(-1, 0), 0.8))
		for q in [-1.0, 1.0]:      # kerbs; low enough to step over
			if s.y > s.x:
				a.slab(self, c + Vector3(q * (s.x * 0.5 + 0.2), 0.26, 0), Vector3(0.42, 0.5, s.y), "ae_pave", 0.0, false)
			else:
				a.slab(self, c + Vector3(0, 0.26, q * (s.y * 0.5 + 0.2)), Vector3(s.x + 0.8, 0.5, 0.42), "ae_pave", 0.0, false)
	for z in [-14.0, -2.2]:      # it runs under the stair: a stone lip where it goes in and comes out
		a.slab(self, Vector3(354.4, 84.5, z), Vector3(3.2, 0.9, 0.6))
	wet.call(a.fall(self, Vector3(361.4, 93.2, -45.2), 84.3, Vector3(0, 0, 1), 3.0))
	wet.call(a.fall(self, Vector3(353.6, 84.2, 20.0), 78.3, Vector3(-1, 0, 0), 2.2))

func refresh() -> void:
	var on := not GameState.has_flag("aqueduct.a_orison.closed")
	for n in canal:
		n.visible = on
	var m := int(GameState.get_flag("puzzle.a_constellation.set", 0))
	var ok := GameState.has_flag(SOLVED)
	for i in range(stars.size()):
		stars[i].visible = (m >> i) & 1 == 1
	for n in get_tree().get_nodes_in_group("aeth_star_piece") if is_inside_tree() else []:
		(n as Node3D).visible = not GameState.has_flag(String(n.get_meta("flag")))
	if archive_door != null:
		var y := 93.12 - (5.4 if ok else 0.0)
		if is_inside_tree() and absf(archive_door.position.y - y) > 0.1:
			a.tween(archive_door, "position:y", y, 2.6)

func tick(delta: float) -> void:
	_t += delta
	var sp := 1.0 if GameState.has_flag("puzzle.a_align.solved") else 0.25
	for i in range(rings.size()):
		rings[i].rotate_object_local(Vector3.UP, delta * [0.10, -0.14, 0.2][i] * sp)
		rings[i].rotate_y(delta * [0.03, 0.05, -0.06][i] * sp)
