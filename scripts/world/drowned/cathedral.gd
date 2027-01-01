extends Node3D
## The Sunken Cathedral. Its floor is ten metres under its door and the nave stands full. Each sluice lets it down one stage, each stage
## brings a bell out of the water, and a bell that is out of the water can be rung. Down is the way to the altar.
##   full 12.8  -> dive, north sluice            -> 8.4   the west gallery's bell is dry: it lifts the choir screen
##   8.4        -> dive, under the screen, sluice -> 4.4   the altar's bell is dry: it lifts the grille and drains the floor
##   dry        -> what was sleeping in the nave wakes; the crank lies on the altar. The door bell fills it again.

var r
var k
var g
var a
var screen: Node3D
var grille: Node3D
var crank: Node3D
var guard: Array = []
var rays: Array = []
var _up := 0.0
var _gr := 0.0

const F := 3.0
const D := 13.2
const CX := -130.0
const LEVELS := [12.8, 8.4, 4.4, 3.02]

func stage() -> int:
	if GameState.has_flag("nave.full"):
		return 0
	for i in [3, 2, 1]:
		if GameState.has_flag("nave.%d" % i):
			return i
	return 0

func build() -> void:
	r.water.put("nave", Rect2(CX - 13, 198, 26, 51), LEVELS[stage()], F, [], {"clear": 0.86})
	r.waystone(self, r.at(-98, D, 186), 90.0, "The Cathedral Steps")
	# the yard before it
	for e in [[-108, 182], [-116, 186], [-108, 194]]:
		a.piece(self, "column", r.at(e[0], D - 0.2, e[1]), 0.0, {"s": Vector3(0.6, 0.5, 0.6)})
	a.piece(self, "ringbearer", r.at(-104, D, 206), 60.0, {"s": 0.9})
	a.piece(self, "facade", r.at(CX, D - 0.6, 193.5), 0.0, {"s": Vector3(0.95, 0.86, 0.7), "solid": false, "vis": 900.0})
	for s in [-1.0, 1.0]:
		a.block(self, r.at(CX + s * 10.6, D, 194.6), Vector3(13.0, 14.0, 1.6), "ae_ashlar_dark")
		a.piece(self, "tower", r.at(CX + s * 18.5, D - 1.0, 196), 0.0, {"s": 0.62, "vis": 900.0})
	a.slab(self, r.at(CX, D, 196.8), Vector3(25.6, 0.8, 3.4), "ae_floor")
	# nave walls: masonry below, windows above
	for s in [-1.0, 1.0]:
		a.slab(self, r.at(CX + s * 13.6, D + 0.6, 223.5), Vector3(1.6, 11.6, 54), "ae_ashlar")
		a.bays(self, r.at(CX + s * 14.0, D - 0.4, 197), r.at(CX + s * 14.0, D - 0.4, 251), ["window", "blind", "window", "window", "blind", "window", "window", "blind", "window"], 13.0, s > 0)
		for i in 6:
			a.piece(self, "column", r.at(CX + s * 8.2, F, 203 + i * 8.2), 0.0, {"s": Vector3(1.15, 2.6, 1.15)})
			a.beam(self, r.at(CX + s * 13.0, D + 9.0, 203 + i * 8.2), r.at(CX - s * 4.0, F, 206 + i * 8.2), 0.5, 1.9, Color("#a8e0d4"), 0.10) if i % 2 == 0 and s > 0 else null
	for i in 6:      # ribs, and most of the roof gone
		a.slab(self, r.at(CX, D + 13.8, 203 + i * 8.2), Vector3(29, 1.1, 1.0), "ae_ashlar", 0.0, false)
	a.piece(self, "rose", r.at(CX, D + 1.6, 251.2), 180.0, {"s": 0.85, "vis": 700.0, "solid": false})
	a.block(self, r.at(CX, F - 1.0, 250.4), Vector3(29, 13.0, 2.0), "ae_ashlar_dark")
	a.block(self, r.at(CX, D + 1.0, 252.2), Vector3(29, 15.0, 1.2), "ae_ashlar_dark")
	a.light(self, r.at(CX, D + 8.0, 246), Color("#8fb8e8"), 2.0, 22.0, 120.0)
	for z in [205.0, 221.0, 238.0]:
		a.light(self, r.at(CX, F + 6.5, z), Color("#7fd8c8"), 1.3, 14.0, 90.0)
	# the stair down the east wall, for when it is dry
	a.flight(self, r.at(CX + 11.2, D, 199.0), r.at(CX + 11.2, F, 215.5), 3.0, true)
	a.slab(self, r.at(CX, F + 0.02, 223.5), Vector3(8.4, 0.2, 50), "ae_floor", 0.0, false)
	for i in 5:      # pews, where the water put them
		a.slab(self, r.at(CX + [-4.6, 4.4, -3.8, 4.9, -5.0][i], F + 0.55, 207 + i * 4.6), Vector3(4.0, 0.3, 0.7), "ae_wood", [8, -14, 30, 5, -22][i])
	# --- first sluice: on the floor, under the door
	_sluice("one", r.at(CX - 7.6, F, 200.4), 180.0, 0)
	# --- the west gallery and its bell
	a.slab(self, r.at(CX - 11.2, 9.0, 222), Vector3(3.4, 0.6, 14), "ae_pave")
	for z in [216.0, 222.0, 228.0]:
		a.block(self, r.at(CX - 12.4, F, z), Vector3(0.9, 5.4, 0.9), "ae_ashlar")
	_bell("west", r.at(CX - 11.6, 9.0, 226.0), 270.0, 1, "the bell of the middle water")
	a.flight(self, r.at(CX - 11.2, 9.0, 215.4), r.at(CX - 11.2, F, 205.2), 2.4, true)
	# --- the choir screen
	for s in [-1.0, 1.0]:
		a.block(self, r.at(CX + s * 9.4, F, 231.5), Vector3(7.6, 8.4, 1.0), "ae_ashlar_dark")
	a.slab(self, r.at(CX, F + 8.4, 231.5), Vector3(11.4, 1.0, 1.0), "ae_ashlar_dark")
	screen = _grid(r.at(CX, F, 231.5), 11.2, 7.4)
	# --- second sluice, behind the screen
	_sluice("two", r.at(CX + 8.8, F, 239.9), 90.0, 1)      # facing the nave, between two columns
	# --- altar, on its steps
	a.slab(self, r.at(CX, F + 0.7, 245), Vector3(15, 0.7, 8), "ae_pave")
	a.slab(self, r.at(CX, F + 1.5, 246), Vector3(11, 0.8, 5.4), "ae_pave")
	a.ramp(self, r.at(CX, F, 239.6), r.at(CX, F + 1.5, 243.4), 8.0, 0.4)
	a.block(self, r.at(CX, F + 1.5, 247.2), Vector3(3.4, 1.1, 1.3), "ae_ashlar")
	_bell("altar", r.at(CX - 6.2, F + 0.7, 243.6), 30.0, 2, "the bell of the low water")
	grille = _grid(r.at(CX, F + 1.5, 245.6), 5.4, 3.4)
	for s in [-1.0, 1.0]:
		var g_: Node3D = _grid(r.at(CX + s * 2.7, F + 1.5, 247.2), 3.2, 3.4)
		g_.rotation_degrees.y = 90.0
		a.piece(self, "ringbearer", r.at(CX + s * 8.8, F, 246.4), 0.0, {"s": 0.8})
	crank = a.holder(self, "Crank", r.at(CX, F + 2.75, 247.1))
	var rod: MeshInstance3D = a.slab(crank, Vector3(0, 0.06, 0), Vector3(1.0, 0.10, 0.10), "ae_bronze", 0.0, false)
	rod.name = "Rod"
	a.slab(crank, Vector3(0.45, 0.36, 0), Vector3(0.09, 0.34, 0.09), "ae_bronze", 0.0, false)
	a.light(crank, Vector3(0, 0.6, -0.4), Color("#ffd89a"), 1.0, 5.0)
	r.interact(crank, Vector3(0, -1.2, -1.3), "Take", "the wheelwright's crank", func(_gm): _take(), {"id": "nave:crank", "radius": 2.4, "color": Color("#ffd89a"),
		"condition": func(): return stage() == 3 and _gr > 2.5 and not GameState.has_flag("nave.crank")})
	r.record(self, r.at(CX + 5.2, F + 0.7, 243.6), "d_altar", "stone", 330.0)
	r.record(self, r.at(CX - 9.6, D, 197.4), "d_bell_rule", "stone", 60.0)
	# --- the door bell: the whole of it back again
	a.piece(self, "bell", r.at(CX + 10.4, D + 3.4, 197.0), 0.0, {"s": 0.7, "solid": false})
	r.interact(self, r.at(CX + 9.2, D, 196.8), "Ring", "the bell by the door", func(_gm):
		r.toll(r.at(CX + 10.4, D, 197.0), 0.6)
		GameState.set_flag("nave.full")
		_go(), {"id": "nave:door", "radius": 2.4, "color": Color("#a8e8dc"), "condition": func(): return stage() > 0 and not r.water.moving("nave")})
	# --- the high shelf over the door-end pillars: only a swimmer in a full nave can get up to it
	a.slab(self, r.at(CX - 11.4, 14.1, 243.5), Vector3(3.0, 0.6, 7.0), "ae_pave")
	a.cache(self, r.at(CX - 11.8, 14.1, 245.4), 0.0, "d_nave", {"mat.sea_pearl": 1, "consumable.ember_draught": 2}, 80, "the sacristan's chest")
	r.record(self, r.at(CX - 11.6, 14.1, 241.4), "d_sacristan", "note", 270.0)
	# --- Osk, who has rung the hours since he was a boy, and the bell that will not
	var fk = preload("res://scripts/world/folk.gd").new()
	add_child(fk)
	fk.setup(r, g)
	fk.add("joric" if false else "ash_elder", [[r.at(-101.5, D, 212), "Sit", 60, 60]], {"id": "osk", "title": "Osk the ringer", "dye": Color(0.7, 0.85, 0.95)})
	folk = fk
	a.piece(self, "bellframe", r.at(-100, D, 218), 90.0, {"s": 1.3})
	r.interact(self, r.at(-102.4, D, 218), "Hang", "the seventh bell's tongue", func(gm): gm.start_dialogue("last_bell"), {"id": "bell:last", "radius": 2.8, "color": Color("#ffd89a"),
		"condition": func(): return GameState.item_count("quest.d_tongue") > 0 and not GameState.has_flag("bell.done")})
	r.interact(self, r.at(CX + 6.6, F, 227.6), "Lift", "an iron tongue out of the silt", func(gm):
		r.give("quest.d_tongue", 1)
		GameState.set_flag("bell.tongue")
		gm.show_toast("The tongue of a great bell. It did not break. Somebody has filed through the pin.", Color("#a8dcd8"), 5.5)
		Quests.evaluate(), {"id": "bell:tongue", "radius": 2.2, "color": Color("#ffd89a"), "condition": func(): return GameState.has_flag("npc.osk.asked") and not GameState.has_flag("bell.tongue")})
	_up = 7.0 if GameState.has_flag("nave.screen") else 0.0
	_gr = 3.2 if stage() == 3 or GameState.has_flag("nave.crank") else 0.0
	refresh()

var folk

func _grid(p: Vector3, w: float, h: float) -> Node3D:
	var n: Node3D = a.holder(self, "", p)
	var i := -w * 0.5
	while i <= w * 0.5 + 0.01:
		a.slab(n, Vector3(i, h, 0), Vector3(0.16, h, 0.16), "ae_dark", 0.0, false)
		i += w / 9.0
	for y in [0.3, h * 0.5, h]:
		a.slab(n, Vector3(0, y, 0), Vector3(w, 0.2, 0.24), "ae_bronze", 0.0, false)
	var b := AnimatableBody3D.new()
	b.sync_to_physics = false
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(w, h, 0.4)
	cs.shape = bx
	cs.position.y = h * 0.5
	b.add_child(cs)
	n.add_child(b)
	return n

func _sluice(id: String, p: Vector3, yaw: float, need: int) -> void:
	var h: Node3D = a.holder(self, "Sluice_" + id, p, yaw)
	a.block(h, Vector3(0, 0, 0.4), Vector3(2.4, 2.6, 0.8), "ae_ashlar_dark")
	var w := Node3D.new()
	w.position = Vector3(0, 1.5, -0.15)
	h.add_child(w)
	r.location("Gate")._wheel(w)
	a.light(h, Vector3(0, 1.8, -1.2), Color("#8ff0e0"), 1.2, 6.0, 60.0)
	r.interact(h, Vector3(0, 0.2, -1.2), "Turn", "the sluice", func(_gm):
		create_tween().tween_property(w, "rotation:z", w.rotation.z + TAU * 1.5, 2.0).set_trans(Tween.TRANS_SINE)
		g.play_rumble()
		GameState.flags.erase("nave.full")
		GameState.set_flag("nave.%d" % (need + 1))
		_go()
		Quests.evaluate(), {"id": "nave:" + id, "radius": 2.8, "height": 1.2, "color": Color("#a8e8dc"), "condition": func(): return stage() == need and not r.water.moving("nave") and not GameState.has_flag("nave.crank")})

func _bell(id: String, p: Vector3, yaw: float, need: int, title: String) -> void:
	a.piece(self, "bellframe", p, yaw, {"s": 0.62})
	a.light(self, p + Vector3(0, 2.6, 0), Color("#a8e8dc"), 0.7, 5.0, 50.0)
	r.interact(self, p + Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(0, 0, -1.2), "Ring", title, func(_gm):
		r.toll(p, 0.5 if id == "west" else 0.38)
		if id == "west":
			GameState.set_flag("nave.screen")
			g.show_toast("Under the water something heavy goes up on its chains. The choir screen.", Color("#a8dcd8"), 4.5)
		else:
			GameState.set_flag("nave.3")
			_go()
			_wake()
		Quests.evaluate(), {"id": "nave:bell_" + id, "radius": 2.4, "color": Color("#a8e8dc"),
		"condition": func(): return stage() >= need and not r.water.moving("nave") and not GameState.has_flag("nave.screen" if id == "west" else "nave.3") and not GameState.has_flag("nave.crank"),
		"blocked": func(): return "A bell full of water has nothing to say." if stage() < need else ""})

func _go() -> void:
	r.water.to("nave", LEVELS[stage()], 7.0)
	g.save_now("")

## They have been kneeling in the pews all this time.
func _wake() -> void:
	for e in [["drowned_guard", -4.5, 236.5, 150], ["drowned_guard", 4.5, 237.0, 210], ["hollow_diver", 0.0, 226.0, 180]]:
		var f = g.combat_dir.spawn_single(e[0], Vector2(CX + e[1], r.Z0 + e[2]), e[3], {})
		if f != null:
			f.body.global_position.y = F + 1.0
			f.home = f.body.global_position
			guard.append(f)
			get_tree().create_timer(2.0).timeout.connect(func(): if is_instance_valid(f.body): f.wake())

func _take() -> void:
	GameState.set_flag("nave.crank")
	r.give("quest.d_crank", 1)
	Quests.evaluate()
	refresh()
	var then := func():
		Quests.evaluate()
		g.save_now("")
	if g.story != null and g.story.scene("queens_mercy", then):
		return
	then.call()

func refresh() -> void:
	crank.visible = not GameState.has_flag("nave.crank")
	folk.refresh()

func tick(delta: float) -> void:
	folk.tick(delta)
	_up = move_toward(_up, 7.0 if GameState.has_flag("nave.screen") else 0.0, delta * 1.6)
	_gr = move_toward(_gr, 3.2 if (stage() == 3 and r.water.level("nave") < 3.4) or GameState.has_flag("nave.crank") else 0.0, delta * 1.0)
	screen.position.y = F + _up
	grille.position.y = F + 1.5 + _gr
