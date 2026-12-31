extends Node3D
## The Veiled District: Saltmarket on the west canal, where a few living people keep boats; the Lantern Mile down the middle, where it is
## always the same evening; the Cradle Streets in the east. High water lights it. Low water shows what it is.

const CharacterModel := preload("res://scripts/world/sanctuary/character_model.gd")
const Kept := preload("res://scripts/world/far/kept.gd")
const Folk := preload("res://scripts/world/folk.gd")
var r
var k
var g
var a
var folk
var lit: Node3D                  # what high water brings
var dead: Node3D                 # what low water leaves
var warm: Array = []
var pairs: Array = []            # {"n": holder, "c": centre, "r", "s", "models"}
var sluice: Node3D
var boat: Node3D
var lamp_house: OmniLight3D
var child: Node3D                # Linnet on the step
var ione: Node3D
var basket := 0.0

const Y := 11.7
const MILE := Rect2(-9, 116, 18, 76)
const HOUSE := Vector3(50, 11.7, 136)      # the house in the drawing: its step

func build() -> void:
	lit = a.holder(self, "Lit")
	dead = a.holder(self, "Dead")
	_houses()
	_canals()
	_mile()
	_salt()
	_cradle()
	_people()
	on_tide(r.low())

func _houses() -> void:
	# kind, x, z, yaw
	for e in [["house_a", -19, 122, 270], ["house_c", -19, 137, 270], ["house_b", -19, 167, 270], ["house_d", -19, 183, 270], ["house_b", 19, 122, 90], ["house_d", 19, 137, 90], ["house_a", 19, 167, 90], ["house_c", 19, 183, 90],
			["house_s", -52, 122, 270], ["house_b", -54, 138, 270], ["house_d", -54, 166, 270], ["house_d", 54, 121, 90], ["house_a", 54, 168, 90], ["house_c", 56, 184, 90]]:
		a.piece(self, e[0], r.at(e[1], Y - 0.15, e[2]), e[3], {"s": Vector3(1.0, 0.92, 1.0), "vis": 420.0})
	# shut to the sea on the far sides
	for s in [-1.0, 1.0]:
		for z in [118.0, 134.0, 172.0]:
			a.piece(self, "bay_arch", r.at(s * 65.0, Y - 0.5, z + 4.0), 90.0 if s > 0 else 270.0, {"s": Vector3(1.4, 0.9, 1.2)})
		a.piece(self, "tower", r.at(s * 13.0, Y - 0.5, 194.5), 0.0, {"s": 0.42, "vis": 700.0})
	# how high it came, cut in the wall and dated; the last mark has no date
	for i in 5:
		a.slab(self, r.at(-13.9, Y + 1.0 + i * 1.15, 121.0), Vector3(0.12, 0.07, 2.2 - i * 0.2), "ae_bronze", 0.0, false)
	r.record(self, r.at(-11.8, Y, 118.6), "d_marks", "stone", 60.0)

func _canals() -> void:
	for x in [-34.0, 34.0]:
		for z in [133.0, 178.0]:
			_footbridge(r.at(x - 6.4, Y, z), r.at(x + 6.4, Y, z))
		for z in [118.0, 142.0, 164.0, 192.0]:      # lamps along the quays
			a.piece(self, "column", r.at(x - signf(x) * 6.6, Y - 0.1, z), 0.0, {"s": Vector3(0.42, 0.42, 0.42)})
			_lantern(r.at(x - signf(x) * 6.6, Y + 3.7, z), 0.34)
		# steps down into the bed of it
		var sx: float = x - signf(x) * 3.0
		a.flight(self, r.at(sx, Y, 115.0), r.at(sx, 6.4, 123.0), 2.8, true)
		a.block(self, r.at(sx - signf(x) * 1.4, 6.0, 113.4), Vector3(6.4, Y - 5.96, 3.4), "ae_ashlar")
	for x in [-52.0, 0.0, 52.0]:
		var w := 8.0 if x == 0.0 else 4.0
		_footbridge(r.at(x, Y, 145.6), r.at(x, Y, 158.4), w)
	r.tide_bell(self, r.at(11.0, Y, 114.6), 200.0, "quay")
	r.waystone(self, r.at(8, Y, 119), 200.0, "The Lantern Quay")

func _footbridge(p: Vector3, q: Vector3, w := 3.6) -> void:
	var c := (p + q) * 0.5 + Vector3(0, 0.7, 0)
	a.ramp(self, p, c, w, 0.45)
	a.ramp(self, c, q, w, 0.45)
	var d := (q - p).normalized()
	var side := d.cross(Vector3.UP) * (w * 0.5 - 0.15)
	for s in [-1.0, 1.0]:
		a.rail(self, p + side * s + Vector3(0, 0.1, 0), c + side * s, 0.1)
		a.rail(self, c + side * s, q + side * s + Vector3(0, 0.1, 0), 0.1)

var _bulbs: Array = []
func _lantern(p: Vector3, size := 0.3) -> void:
	_bulbs.append([p, size])

func _mile() -> void:
	# lanterns on lines across the street, three to a line and never level
	for i in 13:
		var z := 118.0 + i * 5.9
		if absf(z - 152.0) < 4.0:
			continue
		var y0 := Y + 6.6 + sin(i * 2.1) * 0.7
		var p: Vector3 = r.at(-13.6, y0 + 0.6, z)
		var q: Vector3 = r.at(13.6, y0 + 0.2 + cos(i * 1.7) * 0.6, z + sin(i * 3.0) * 2.0)
		a.chain(self, p, q, 1.5, 0.10)
		for j in 5:
			var t := (j + 0.5 + 0.2 * sin(i * 5.0 + j)) / 5.0
			_lantern(p.lerp(q, t) - Vector3(0, 6.0 * t * (1.0 - t) + 0.45, 0), 0.24 + 0.1 * fmod(i * 0.37 + j * 0.61, 1.0))
	for e in [[-6, 126], [6, 140], [-6, 164], [6, 178], [0, 188]]:
		warm.append(a.light(lit, r.at(e[0], Y + 4.6, e[1]), Color("#ffb868"), 2.6, 15.0, 90.0))
	a.piece(self, "fountain", r.at(0, Y - 0.1, 171), 0.0, {"s": 0.8})
	for e in [["stall", -10.4, 128, 270], ["stall", 10.4, 130, 90], ["stall", -10.4, 161, 270], ["stall", 10.4, 177, 90], ["table", 9.8, 160, 0], ["table", -9.6, 178, 90]]:
		a.piece(self, e[0], r.at(e[1], Y, e[2]), e[3])
	# lit: garlands and floating lights; dead: silt, bones, what the lanterns are when nobody is looking
	for i in 26:
		var x := fmod(i * 7.31, 15.0) - 7.5
		var z := 117.0 + fmod(i * 11.7, 72.0)
		k.sphere(lit, 0.10, r.at(x, 12.06, z), a.m("lamp"))
		if i % 2 == 0:
			var m: Node3D = a.piece(dead, "coral_%d" % (i % 3), r.at(x * 1.5, Y - 0.1, z), i * 50.0, {"s": 0.30 + 0.05 * (i % 4), "solid": false, "vis": 90.0, "swap": {"dk_coral_a": "dk_coral_bone", "dk_coral_b": "dk_coral_bone", "dk_coral_c": "dk_coral_bone"}})
			if m != null:
				m.rotation_degrees.x = 70.0 if i % 4 == 0 else 8.0
		else:
			k.sphere(dead, 0.17, r.at(x, Y + 0.12, z), a.m("wood"))
			for j in 3:
				a.slab(dead, r.at(x + 0.3 * j - 0.3, Y + 0.1, z + 0.35), Vector3(0.05, 0.05, 0.5), "ae_coral_bone", 40.0 * j + i * 9.0, false)
	for i in 6:
		k.mist_sheet(dead, r.at(-4 + (i % 2) * 8, Y + 0.9, 122 + i * 12), Vector2(20, 16), 0.12, Color("#5c6660"))
	for e in [[0, 126, 3.0, 0.5], [-3.6, 140, 2.0, -0.6], [3.4, 162, 2.2, 0.55], [0, 180, 3.4, -0.45], [-4, 186, 1.8, 0.6]]:
		var h: Node3D = a.holder(self, "", r.at(e[0], Y, e[1]))
		var models := []
		for s in [-1.0, 1.0]:
			var n: Node3D = a.holder(h, "", Vector3(s * 0.46, 0, 0), 90.0 if s > 0 else 270.0)
			var m := CharacterModel.spawn(n, ["sea_guest", "sea_dancer", "sea_guest_b"][(pairs.size() + int(s > 0)) % 3], Vector3.ZERO, 1.0)
			if m != null:
				_dances = CharacterModel.lend(m, ["FxRumba", "FxSalsa"])
				CharacterModel.play(m, _step_of(pairs.size()), false, 0.1, 0.62 if _dances else 0.55)
				var ap := CharacterModel.player_of(m)
				if ap != null:
					ap.seek(pairs.size() * 0.4 + s * 0.2, true)
				models.append(m)
		pairs.append({"n": h, "c": r.at(e[0], Y, e[1]), "r": e[2], "s": e[3], "models": models, "t": pairs.size() * 1.3})
	# the sluice at the south end: a gate that high water shuts
	for s in [-1.0, 1.0]:
		a.block(self, r.at(s * 7.2, Y - 2.0, 198), Vector3(7.6, 9.0, 2.4), "ae_ashlar_dark")
		a.block(self, r.at(s * 3.9, 6.0, 222), Vector3(0.7, 9.4, 46), "ae_ashlar_dark")      # the walls of the raised way
	sluice = a.holder(self, "Sluice", r.at(0, Y, 198))
	a.slab(sluice, Vector3(0, 6.6, 0), Vector3(6.9, 6.8, 0.7), "ae_dark")
	for i in 3:
		a.slab(sluice, Vector3(0, 1.4 + i * 2.2, -0.42), Vector3(6.8, 0.4, 0.2), "ae_bronze", 0.0, false)
	r.interact(self, r.at(0, Y, 195.6), "Try", "the sluice gate", func(gm): gm.show_toast("It has a float on the other side. High water holds it shut, and low water will let it down.", Color("#a8dcd8"), 5.0), {"id": "mile:sluice", "radius": 2.6, "condition": func(): return not r.low()})

func _salt() -> void:
	for e in [["stall", -45, 124, 90], ["stall", -45, 129, 90], ["boat", -44.5, 143, 20], ["boat", -61, 160, 80]]:
		a.piece(self, e[0], r.at(e[1], Y, e[2]), e[3])
	for i in 9:      # nets, floats, creels
		k.sphere(self, 0.16, r.at(-44.6 + 0.5 * (i % 3), Y + 0.16 + 0.3 * int(i > 5), 131.0 + 0.4 * (i / 3)), a.m("lapis"))
	for e in [[-60, 116], [-47, 139], [-60, 176], [-43, 170]]:
		k.InteriorArt.prop(k, self, "ik_crate", r.at(e[0], Y, e[1]), e[0] * 31.0, 1.0, "sanctuary")
	a.piece(self, "brazier" if false else "plinth", r.at(-48, Y - 0.1, 134.5), 0.0, {"s": 0.36})
	a.fire(self, r.at(-48, Y + 1.3, 134.5), 0.7, 1.8)
	r.record(self, r.at(-58, Y, 129), "d_salt_board", "note", 100.0)
	# her boat, out in the west canal
	boat = a.holder(self, "Boat", r.at(-34, 12.0, 160), 14.0)
	a.piece(boat, "boat", Vector3.ZERO, 0.0, {"solid": false})
	for s in [-1.0, 1.0]:
		var o: MeshInstance3D = a.slab(boat, Vector3(s * 1.5, 0.75, 0.3), Vector3(2.4, 0.07, 0.1), "ae_wood", 0.0, false)
		o.rotation_degrees.z = -s * 14.0
	a.light(boat, Vector3(0, 1.7, -1.6), Color("#ffc88a"), 1.3, 7.0)
	k.sphere(boat, 0.13, Vector3(0, 1.3, -1.7), a.m("lamp"))
	r.interact(self, r.at(-28.4, Y, 160), "Call to", "the woman in the boat", func(gm): gm.start_dialogue("ione5"), {"id": "npc:ione5", "radius": 3.4, "color": Color("#ffcf8a"),
		"condition": func(): return not GameState.has_flag("c5.bargain")})
	# drowned things worth the dive
	a.cache(self, r.at(-34, 6.4, 186), 0.0, "d_canal_w", {"mat.sea_pearl": 1}, 60, "a net full of somebody's silver")

func _cradle() -> void:
	Kept.put(self, r, a, "undertow", r.at(41.0, Y, 124.0), "quay_e", [300.0, {"mat.sea_pearl": 1, "consumable.ember_draught": 1}, 80, "a dowry chest"], r.at(33.0, Y - 0.9, 124.0))
	# the house in the drawing: a blue door, a step, a lamp in the window
	a.piece(self, "house_s", r.at(HOUSE.x + 5.2, Y - 0.15, HOUSE.z), 90.0, {"s": Vector3(1.05, 0.95, 1.05)})
	a.slab(self, r.at(HOUSE.x - 0.4, Y + 0.42, HOUSE.z), Vector3(1.3, 0.6, 3.0), "ae_ashlar")
	a.slab(self, r.at(HOUSE.x + 0.35, Y + 3.0, HOUSE.z), Vector3(0.16, 2.6, 1.5), "ae_lapis", 0.0, false)
	for s in [-1.0, 1.0]:
		a.slab(self, r.at(HOUSE.x + 0.28, Y + 3.0, HOUSE.z + s * 0.88), Vector3(0.36, 2.6, 0.28), "ae_ashlar", 0.0, false)
	a.slab(self, r.at(HOUSE.x + 0.24, Y + 3.34, HOUSE.z), Vector3(0.46, 0.36, 2.3), "ae_ashlar", 0.0, false)
	k.sphere(self, 0.06, r.at(HOUSE.x + 0.2, Y + 1.7, HOUSE.z - 0.5), a.m("bronze"))
	lamp_house = a.light(self, r.at(HOUSE.x - 1.0, Y + 3.4, HOUSE.z), Color("#ffc27a"), 2.2, 11.0)
	_lantern(r.at(HOUSE.x - 0.5, Y + 3.6, HOUSE.z), 0.26)
	r.interact(self, r.at(HOUSE.x - 2.2, Y, HOUSE.z), "Go to", "the child on the step", func(gm): _step(gm), {"id": "cradle:step", "radius": 2.8, "color": Color("#ffcf8a"),
		"condition": func(): return GameState.has_flag("npc.ione5.met") and not GameState.has_flag("c5.bargain") and not r.low(),
		"blocked": func(): return "" if GameState.has_flag("c5.bargain") or not GameState.has_flag("npc.ione5.met") else "A stone step, and silt on it, and two small dents where somebody swings her feet. She will be here when the water is."})
	# the empty house: a table laid, and nobody has sat down to it
	var c: Vector3 = r.at(50, Y, 112.6 + 47.0)
	a.piece(self, "table", r.at(47.5, Y, 163), 0.0)
	for i in 4:
		var p: Vector3 = r.at(47.0 + (i % 2) * 1.0, Y + 0.86, 162.6 + (i / 2) * 0.8)
		var pl: MeshInstance3D = k.sphere(self, 0.15, p, a.m("bronze"))
		pl.scale = Vector3(1, 0.16, 1)
		a.slab(self, r.at(46.2 + (i % 2) * 2.6, Y + 0.5, 162.6 + (i / 2) * 0.8), Vector3(0.5, 0.5, 0.5), "ae_wood", i * 8.0)
	for e in [["empty:cup", 47.5, 165.4, "Look at", "the cups", "cups"], ["empty:shoes", 58.6, 160.8, "Look at", "a row of shoes", "shoes"], ["empty:toys", 45.0, 172.6, "Look at", "a wooden boat with a name on it", "boat"]]:
		var id: String = e[5]
		r.interact(self, r.at(e[1], Y, e[2]), e[3], e[4], func(gm): _empty(gm, id), {"id": e[0], "radius": 2.0, "color": Color("#c8e8e0"), "condition": func(): return not GameState.has_flag("empty." + id)})
	for i in 5:
		a.slab(self, r.at(58.0 + i * 0.32, Y + 0.12, 161.0), Vector3(0.12, 0.12, 0.30 - i * 0.03), "ae_wood", 0.0, false)
	a.slab(self, r.at(45.0, Y + 0.2, 173.4), Vector3(0.3, 0.16, 0.7), "ae_wood", 24.0, false)
	r.interact(self, r.at(47.5, Y, 161.0), "Sit down at", "the table", func(gm): gm.start_dialogue("table"), {"id": "empty:table", "radius": 2.2, "color": Color("#ffcf8a"),
		"condition": func(): return GameState.has_flag("empty.cups") and GameState.has_flag("empty.shoes") and GameState.has_flag("empty.boat") and not GameState.has_flag("empty.done")})
	r.record(self, r.at(43.0, Y, 126), "d_drawing", "note", 90.0)
	# what the water kept: a ring, on a hand, in the bed of the east canal
	r.interact(self, r.at(34.8, 6.4, 170), "Look at", "something bright in the silt", func(gm):
		GameState.set_flag("kept.ring")
		r.give("quest.d_ring", 1)
		gm.show_toast("A thin gold ring on a thin brown bone. Inside it: PERRIN TO JOSS. DON'T LOSE THIS ONE.", Color("#a8dcd8"), 6.0)
		Quests.evaluate(), {"id": "kept:ring", "radius": 2.2, "color": Color("#ffd890"), "condition": func(): return GameState.has_flag("npc.marda.asked") and not GameState.has_flag("kept.ring")})
	k.sphere(self, 0.05, r.at(34.8, 6.46, 170), a.m("lamp"))
	a.cache(self, r.at(34, 6.4, 116), 180.0, "d_canal_e", {"mat.sea_pearl": 1, "consumable.ember_draught": 1}, 60, "a doctor's bag")

func _empty(gm, id: String) -> void:
	GameState.set_flag("empty." + id)
	gm.show_toast({"cups": "Five places. Four cups have been drunk from. The fifth is the smallest and still full, and it is not sea water.",
		"shoes": "Four pairs, wet for a hundred years. Then a pair no longer than a hand, quite dry, with the laces still tied.",
		"boat": "It says FOR WHEN YOU COME in a man's careful letters. It has never been in the water."}[id], Color("#c8e8e0"), 7.0)
	gm.grant_xp(15, "empty")
	Quests.evaluate()

func _step(gm) -> void:
	if not GameState.has_flag("aqueduct.wheel"):
		gm.show_toast("“I'm not allowed to go with anybody,” she says. “Somebody's coming. You can wait too, if you like.”", Color("#ffe0b8"), 6.0)
		return
	if gm.story != null and gm.story.scene("bargain", func(): _after_bargain(gm)):
		return
	_after_bargain(gm)

func _after_bargain(gm) -> void:
	GameState.set_flag("c5.bargain")
	Quests.evaluate()
	_who()
	gm.save_now("")
	if gm.story != null:
		gm.story.after(3.0, func(): gm.story.talk("c5.quarrel", [["KAEL", "That was you. Not him. *You.*"], ["VOICE", "She was in pain, and I could help. When did you last ask me not to?"], ["KAEL", "What are you?"],
			["VOICE", "I'm the only one who's never left you."]], 0.8))

func _people() -> void:
	folk = Folk.new()
	add_child(folk)
	folk.setup(r, g, func(_x, _z): return Y)
	var at := func(x: float, z: float) -> Vector3: return r.at(x, Y, z)
	folk.add("vh_weaver_b", [[at.call(-46.2, 126.5), "Work", 18, 90], [at.call(-47, 131), "Idle", 7, 60]], {"id": "marda", "title": "Marda, who sells fish", "dye": Color(0.8, 0.95, 1.0)})
	folk.add("vh_wood_c", [[at.call(-46.4, 141.4), "Work", 20, 230], [at.call(-49, 137), "Idle", 8, 300]], {"title": "a man mending a boat", "dye": Color(0.8, 0.95, 1.0), "says": ["Seven of us. We keep to this side of the canal after dark. It isn't that they'd hurt you.", "The lady in the boat's been up and down here three nights with a bit of paper. She doesn't sleep. I don't think she can.", "You get so you like the music. That's when you want to go and stand by the fire."]})
	folk.add("ash_elder", [[at.call(-50, 132), "Sit", 60, 330]], {"title": "an old boatman", "dye": Color(0.75, 0.9, 1.0), "says": ["I was four. My mother had me on her shoulders. She let go to wave to somebody.", "She's the one with the green sleeves, third couple from the fountain. She hasn't aged a day. I have."]})
	folk.add("vh_child_b", [[at.call(-55, 130), "Idle", 4, 0], [at.call(-50, 128), "Idle", 5, 90], [at.call(-48, 140), "Idle", 4, 200]], {"title": "a boatman's boy", "speed": 2.2, "says": ["I'm not to go on the bridge when it's lit. I went once. A lady gave me a paper fish. It was just wet paper when I got home."]})
	# she comes and she sits
	child = a.holder(self, "Linnet", r.at(HOUSE.x - 1.07, Y + 0.18, HOUSE.z + 0.4), 90.0)
	var m := CharacterModel.spawn(child, "linnet", Vector3.ZERO, 1.0)
	if m != null:
		CharacterModel.play(m, "Sit")
	ione = a.holder(boat, "Ione", Vector3(0, 0.28, 0.5), 180.0)
	var im := CharacterModel.spawn(ione, "ione", Vector3.ZERO, 1.0)
	if im != null:
		CharacterModel.play(im, "Sit")
		r.npc_models["ione5"] = im
	_who()

func _who() -> void:
	var b := GameState.has_flag("c5.bargain")
	ione.visible = not b
	child.visible = not r.low() and not GameState.has_flag("boss.sovereign.defeated") and GameState.has_flag("lantern.seen")

func on_tide(low: bool) -> void:
	var over := GameState.has_flag("boss.sovereign.defeated")
	lit.visible = not low and not over
	dead.visible = low or over
	for p in pairs:
		(p["n"] as Node3D).visible = not over
		for m in p["models"]:
			for mi in (m as Node).find_children("*", "GeometryInstance3D", true, false):
				(mi as GeometryInstance3D).set_instance_shader_parameter("dye", Vector3(0.20, 0.23, 0.21) if low else Vector3(1.1, 1.0, 0.9))
			CharacterModel.play(m, _step_of(pairs.find(p)), false, 0.2, (0.62 if _dances else 0.55) * (0.5 if low else 1.0))
	if _bulb_m != null:
		(_bulb_m as StandardMaterial3D).emission_energy_multiplier = 0.0 if low or over else 2.6
		(_bulb_m as StandardMaterial3D).albedo_color = Color("#3a3c34") if low or over else Color("#ffcf8e")
	_who()

var _dances := false
func _step_of(i: int) -> String: return "Walk" if not _dances else "FxSalsa" if i % 3 == 2 else "FxRumba"

var _bulb_m: Material
func _ready() -> void:      # every lantern of the district in one draw
	var sm := SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.3
	sm.radial_segments = 12
	sm.rings = 7
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = sm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("#ffcf8e")
	m.emission_enabled = true
	m.emission = Color("#ff9f45")
	m.emission_energy_multiplier = 2.6
	_bulb_m = m
	var mi := MultiMeshInstance3D.new()
	mi.name = "Lanterns"
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.multimesh = mm
	add_child(mi)
	_fill.call_deferred(mm)

func _fill(mm: MultiMesh) -> void:
	mm.instance_count = _bulbs.size()
	for i in _bulbs.size():
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * float(_bulbs[i][1])), _bulbs[i][0]))
	on_tide(r.low())

func refresh() -> void:
	folk.refresh()
	on_tide(r.low())

func tick(delta: float) -> void:
	folk.tick(delta)
	var p: Vector3 = g.player.global_position
	var local := Vector2(p.x, p.z - r.Z0)
	boat.position.y = r.water.level("sea") + 0.02 * sin(Time.get_ticks_msec() * 0.0011) if r.water.level("sea") > 6.6 else 6.5
	boat.rotation_degrees.z = 1.6 * sin(Time.get_ticks_msec() * 0.0009)
	var want := 6.9 if not r.low() else 0.0
	sluice.position.y = move_toward(sluice.position.y, Y - (6.9 - want), delta * 2.0)
	if local.distance_to(Vector2(0, 152)) < 90.0:
		for e in pairs:
			e["t"] += delta * (0.55 if r.low() else 1.0)
			var n: Node3D = e["n"]
			var c: Vector3 = e["c"]
			var an: float = e["t"] * float(e["s"]) * 0.5
			n.position = c + Vector3(cos(an), 0, sin(an)) * float(e["r"])
			n.rotation.y = e["t"] * 0.8 * signf(float(e["s"]))
	if MILE.has_point(local) and g.can_travel() and g.story != null:
		if not r.low() and local.y > 124.0 and not GameState.has_flag("lantern.seen"):
			GameState.set_flag("lantern.seen")
			g.story.scene("lantern_night", func():
				_who()
				Quests.evaluate())
		elif r.low() and local.y > 128.0 and GameState.has_flag("lantern.seen") and not GameState.has_flag("lantern.low"):
			GameState.set_flag("lantern.low")
			g.story.scene("second_time", func(): Quests.evaluate())
