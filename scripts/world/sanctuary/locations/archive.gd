extends Node3D
## The Sunken Archive, built beneath the southern valley (floor y = -22). Reached through the
## cliff door at the end of the south road (the Gatewarden's Sigil opens it).
##
## Route: Entrance Hall -> Flooded Gallery walkway -> Stacks (corruption seam, mezzanine) ->
## Counterweight Hall (mechanical puzzle) -> Bell Chamber (Seven-Bell Vigil) -> Hidden Records
## (the threshold record) -> the Oath-Broken's Rest (climax fight) -> Antechamber of Shadows
## (Shadow of the Oath) -> Guardian's Sanctum. Shortcuts: inner gate (Stacks -> Hall) and the
## drained-gallery culvert (-> aqueduct ravine).

const ToneSynth := preload("res://scripts/world/sanctuary/tone_synth.gd")
const F := -22.0
const HALL_ARRIVE := Vector3(0.0, -18.0 + 1.0, 74.2)
const DOOR_OUTSIDE := Vector3(0.0, 0.0, 96.5)

## Seven-Bell Vigil.
const BELL_SYMBOLS := ["FLAME", "CROWN", "STAR", "ROOT", "BLADE", "WAVE", "TOWER"]
const BELL_FREQ := [392.0, 523.3, 261.6, 196.0, 329.6, 440.0, 293.7]
const VIGIL_ORDER := ["STAR", "TOWER", "BLADE", "WAVE", "FLAME", "ROOT", "CROWN"]
## The Vigil, carved on the tablet at the chamber's entrance. One verse per bell, in VIGIL_ORDER.
const VIGIL_VERSES := [
	["I", "THE STAR ROSE FIRST"],
	["II", "THEN THEY RAISED THE TOWER"],
	["III", "THEY SWORE UPON THE BLADE"],
	["IV", "THE WAVE BROKE. THEY HELD."],
	["V", "THEY LIT THE FLAME"],
	["VI", "THE ROOT TOOK THE FALLEN"],
	["VII", "LAST, THE CROWN WAS HOLLOWED"],
]
const MURAL_LEFT_TO_RIGHT := ["CROWN", "ROOT", "FLAME", "WAVE", "BLADE", "TOWER", "STAR"]
const SYMBOL_COLORS := {"STAR": Color("#cfe6ff"), "TOWER": Color("#c8c0b0"), "BLADE": Color("#e8e8f0"), "WAVE": Color("#7cc8ff"), "FLAME": Color("#ffa050"), "ROOT": Color("#9ad08a"), "CROWN": Color("#e0b0ff")}

## Counterweight hall: weights 1..4; the gate wants six ("six stayed to hold the gate").
const WEIGHTS := [1, 2, 3, 4]
const CW_TARGET := 6

## Shadow of the Oath: 8 star rays, ray 0 (north) is the broken eighth.
const STAR_C := Vector3(0.0, F, 28.5)
const SHADOW_FIXED := [2, 4, 6]
const SHADOW_TURNABLE := {1: 3, 3: 6, 5: 0, 7: 2}   # ray -> starting facing (0..7)

const RegionScript := preload("res://scripts/world/sanctuary/sanctuary_region.gd")
const KitScript := preload("res://scripts/world/sanctuary/kit.gd")
const Monuments := preload("res://scripts/world/sanctuary/monuments.gd")
const RegionDress := preload("res://scripts/world/sanctuary/region_dress.gd")
const Interiors := preload("res://scripts/world/sanctuary/interiors.gd")
var platform_icons := {}   # symbol -> Node3D inlay on the ritual platform

var r: RegionScript
var k: KitScript
var g

var bell_nodes: Array = []
var vigil_candles: Array = []
var vigil_progress := 0
var cw_gate: StaticBody3D
var cw_weight_nodes: Dictionary = {}
var cw_needle: Node3D
var gallery_water: Node3D
var gallery_barrier: Node3D
var cw_wheels: Array = []             # [gear, ratio]: turn with the weight in the cage
var seam: MeshInstance3D
var seam_light: OmniLight3D
var seam_t := 0.0
var shadow_statues: Dictionary = {}   # ray -> Node3D
var shadow_sockets: Dictionary = {}   # ray -> MeshInstance3D

func build() -> void:
	r.add_zone("The Sunken Archive", Vector3(-60, -30, 10), Vector3(35, -10, 80), "zone.archive.entered")
	r.add_zone("The Entrance Hall", Vector3(-9, -30, 59), Vector3(9, -10, 77))
	r.add_zone("The Flooded Gallery", Vector3(9, -30, 59), Vector3(31, -10, 75))
	r.add_zone("The Stacks", Vector3(-17, -30, 39), Vector3(17, -10, 59))
	r.add_zone("The Counterweight Hall", Vector3(-33, -30, 43), Vector3(-17, -10, 57))
	r.add_zone("The Bell Chamber", Vector3(-45, -30, 19), Vector3(-23, -10, 43))
	r.add_zone("The Hidden Records", Vector3(-57, -30, 23), Vector3(-45, -10, 33))
	r.add_zone("The Oath-Broken's Rest", Vector3(-23, -30, 13), Vector3(-9, -10, 29))
	r.add_zone("The Oath-Broken's Rest", Vector3(-53, -30, -10), Vector3(-23, -6, 18.6))
	r.add_zone("The Antechamber of Shadows", Vector3(-9, -30, 21), Vector3(9, -10, 35))
	_build_exterior()
	# Region pass: every archive room gets Order pilasters (book niches at their feet) and ribs.
	if RegionDress.on():
		k.room_hook = func(parent, c, size, gaps): RegionDress.dress_room(parent, c, size, gaps)
		k.bookcase_hook = func(parent, x0, x1, z, fy, h, d): RegionDress.dress_case(parent, x0, x1, z, fy, h, d)
	_build_hall()
	_build_gallery()
	_build_stacks()
	_build_counterweight()
	_build_bells()
	_build_records()
	_build_arena()
	_build_antechamber()
	refresh()

# ================================================================================ EXTERIOR ====
	k.room_hook = Callable()
	k.bookcase_hook = Callable()
	_region_interiors()

## Region pass 3 (visual only, no colliders): the Bell Chamber gets a rose window over its south
## door, timber ringing galleries on corbels along both side walls and an iron candle crown; the
## Stacks get candle crowns over the aisles, reading lecterns and an inlaid floor rose.
func _region_interiors() -> void:
	if not RegionDress.on() or not Monuments.SR("sr_rose"):
		return
	var bc := Vector3(-34.0, F, 29.0)
	Monuments.place(self, "sr_rose", bc + Vector3(0.0, 10.4, 8.85), 0.0, 1.0)
	for zz in [-6.0, 0.0, 6.0]:
		Monuments.place(self, "sr_gallery", bc + Vector3(-9.95, 6.2, zz), -90.0, 1.0)
		Monuments.place(self, "sr_gallery", bc + Vector3(9.95, 6.2, zz), 90.0, 1.0)
	Monuments.place(self, "sr_chandelier", bc + Vector3(0.0, 9.6, 2.5), 0.0, 1.0)
	k.light(self, bc + Vector3(0.0, 9.4, 2.5), Color("#ffcf8a"), 1.2, 12.0)
	for x in [-9.5, 9.5]:
		Monuments.place(self, "sr_chandelier", Vector3(x, F + 4.6, 48.0), 0.0, 0.8)
		k.light(self, Vector3(x, F + 4.4, 48.0), Color("#ffcf8a"), 0.7, 8.0)
	Monuments.place(self, "sr_floor_rose", Vector3(0.0, F + 0.02, 55.5), 0.0, 1.0)
	Monuments.place(self, "sr_lectern", Vector3(12.6, F, 48.0), -90.0, 1.0)
	Monuments.place(self, "sr_lectern", Vector3(-15.4, F, 48.0), 90.0, 1.0)

func _build_exterior() -> void:
	var p := Vector3(0.0, k.gy(0.0, 100.0) - 0.2, 100.8)
	if r.CourtyardArt.on():
		r.CourtyardArt.archive_front(self, k, p)
	else:
		k.box(self, Vector3(16.0, 12.0, 3.0), p + Vector3(0.0, 6.0, 2.0), k.m("archive"))
		k.box(self, Vector3(18.0, 1.0, 3.6), p + Vector3(0.0, 12.4, 2.0), k.m("archive_dark"), false)
		k.arch(self, p + Vector3(0.0, 0.0, 0.2), 0.0, 4.4, 6.0, 1.4, k.m("granite_pale"), 1.2)
	k.box(self, Vector3(4.4, 6.0, 0.2), p + Vector3(0.0, 3.0, 0.6), k.m("black"), false)
	r.door(self, "archive_main", p + Vector3(0.0, 0.0, 0.1), 0.0, Vector3(4.4, 6.0, 0.5), k.m("archive_dark"), k.m("bronze"), "lift")
	k.sign_text(self, p + Vector3(0.0, 9.6, 0.4), 180.0, "THE SUNKEN ARCHIVE", 54, Color("#d8cdb4"))
	for s in [-1.0, 1.0]:
		if not r.CourtyardArt.on():
			k.statue(self, p + Vector3(s * 5.2, 0.0, -0.6), 180.0, "lowered", k.m("granite_pale"), 1.15, s > 0.0)
		k.brazier(self, p + Vector3(s * 3.2, 0.0, -2.6), true, false, 1.0)
	r.interact(self, p + Vector3(0.0, 0.0, -1.8), "Present", "the Gatewarden's Sigil", func(gm):
		r.open_door("archive_main")
		gm.show_toast("The sigil answers. The Archive door rises on chains no one has oiled in years.", Color("#ffd27a")), {
		"id": "archive:door", "radius": 3.0,
		"condition": func() -> bool: return GameState.has_item("sigil.gatewarden") and not r.door_open("archive_main"),
		"blocked": func() -> String: return "" if r.door_open("archive_main") else "Sealed with the Order's mark. The courtyard's Sentinel carries the gatewarden's sigil."})
	r.interact(self, p + Vector3(0.0, 0.0, -1.2), "Descend", "into the Sunken Archive", func(gm):
		gm.play_rumble()
		gm.fade_transition(func():
			gm._place_player(HALL_ARRIVE, 0.0)
			gm.set_checkpoint(HALL_ARRIVE, 0.0, "The Sunken Archive")), {
		"id": "archive:enter", "radius": 3.0,
		"condition": func() -> bool: return r.door_open("archive_main")})
	# The south road from the courtyard: lantern posts and a fallen marker.
	for z in [44.0, 58.0, 72.0, 86.0]:
		k.lantern_post(self, k.seat(Vector3(3.5 if int(z) % 28 == 16 else -3.5, 0.0, z)), 0.8)

# ================================================================================ HALL ========
func _build_hall() -> void:
	var new_art: bool = k.InteriorArt.on()
	var c := Vector3(0.0, F, 68.0)
	k.room(self, c, Vector3(16.0, 8.0, 16.0), k.m("archive"), k.m("paving"), [
		{"side": "n", "center": 0.0, "width": 3.0, "height": 4.0},
		{"side": "e", "center": 0.0, "width": 3.0, "height": 4.0},
	], true, 1.0, k.m("archive_dark"))
	# Landing at the south end where the surface stair arrives, and the stair down into the hall.
	k.box(self, Vector3(8.0, 4.0, 5.0), Vector3(0.0, F + 2.0, 73.5), k.m("archive_dark"))
	if new_art:
		Interiors.hall(k, self, F)
	k.stairs(self, Vector3(0.0, F, 64.6), Vector3(0.0, F + 4.0, 71.0), 4.0, k.m("paving"))
	for s in [-1.0, 1.0]:
		k.box(self, Vector3(0.4, 1.0, 5.0), Vector3(s * 4.0, F + 4.5, 73.5), k.m("archive"), true).visible = not new_art
	k.box(self, Vector3(4.0, 5.0, 0.4), Vector3(0.0, F + 6.5, 75.8), k.m("black"), false)
	r.interact(self, Vector3(0.0, F + 4.0, 75.0), "Climb", "back to the surface", func(gm):
		gm.fade_transition(func(): gm._place_player(Vector3(DOOR_OUTSIDE.x, k.gy(DOOR_OUTSIDE.x, DOOR_OUTSIDE.z) + 1.1, DOOR_OUTSIDE.z), 0.0)), {"id": "archive:exit"})
	r.waystone(self, Vector3(-5.0, F, 66.0), 90.0, "The Sunken Archive")
	r.record(self, Vector3(5.0, F, 63.0), "archive_founding", "lectern", -90.0)
	for s in [-1.0, 1.0]:
		k.statue(self, Vector3(s * 6.6, F, 62.0), -s * 90.0, "kneel", k.m("archive"), 1.0, false, true)
		k.banner(self, Vector3(s * 7.4, F + 6.6, 68.0), s * 90.0, 4.0, 1.6, k.m("cloth_violet") if not new_art else k.InteriorArt.mat("ik_cloth", "sanctuary"))
	k.light(self, Vector3(0.0, F + 6.5, 68.0), Color("#ffc890"), 1.1, 14.0)
	k.brazier(self, Vector3(-3.0, F, 61.5), true, false, 0.9)
	k.brazier(self, Vector3(3.0, F, 61.5), true, false, 0.9)
	# The inner shortcut gate (opened from the Stacks side).
	r.door(self, "archive_inner", Vector3(0.0, F, 59.0), 0.0, Vector3(3.0, 4.0, 0.5), k.m("iron"), k.m("iron"), "lift")
	r.interact(self, Vector3(0.0, F, 60.8), "Inspect", "the barred gate", func(gm): pass, {"id": "archive:inner_hall",
		"condition": func() -> bool: return r.door_open("archive_inner"),
		"blocked": "Barred from the other side. The Stacks lie beyond."})

# ================================================================================ GALLERY =====
func _build_gallery() -> void:
	var c := Vector3(20.0, F - 1.5, 67.0)
	k.room(self, c, Vector3(20.0, 8.5, 14.0), k.m("archive"), k.m("archive_dark"), [
		{"side": "w", "center": 1.0, "width": 3.0, "height": 5.5},
		{"side": "n", "center": -8.0, "width": 3.0, "height": 5.5},
	], true, 1.0, k.m("archive_dark"))
	# Dry walkway along the west side at hall level.
	k.box(self, Vector3(4.6, 1.5, 14.0), Vector3(12.3, F - 0.75, 67.0), k.m("paving"))
	# The doorways are cut down to the basin floor, 1.5 m below the hall: fill their thresholds to
	# walkway level, or each leaves a narrow trench Kael drops into and cannot climb out of.
	k.box(self, Vector3(2.4, 1.5, 3.4), Vector3(9.6, F - 0.75, 68.0), k.m("paving"))
	k.box(self, Vector3(3.4, 1.5, 2.4), Vector3(12.0, F - 0.75, 59.6), k.m("paving"))
	# The parapet, open where the steps go down.
	for run in [[60.0, 69.8], [72.2, 74.0]]:
		k.box(self, Vector3(0.3, 0.9, run[1] - run[0]), Vector3(14.75, F + 0.45, (run[0] + run[1]) * 0.5), k.m("archive"), true).visible = not k.InteriorArt.on()
	# Steps down into the basin (only reachable when drained).
	k.stairs(self, Vector3(17.6, F - 1.5, 71.0), Vector3(14.6, F, 71.0), 2.2, k.m("paving"))
	gallery_barrier = Node3D.new()
	add_child(gallery_barrier)
	k.collider(gallery_barrier, Vector3(0.4, 4.0, 14.0), Vector3(14.9, F + 2.0, 67.0))
	r.interact(self, Vector3(14.2, F, 66.0), "Look", "at the black water", func(gm): gm.show_toast("The water is black and bitter cold, deeper than you are tall. Wading in would stop your heart. Something upstream feeds it."), {
		"id": "archive:water", "radius": 2.0,
		"condition": func() -> bool: return not GameState.has_flag("archive.gallery.drained")})
	gallery_water = Node3D.new()
	add_child(gallery_water)
	if k.InteriorArt.on():
		Interiors.gallery(k, self, F, gallery_water)
	else:
		k.box(gallery_water, Vector3(15.0, 0.1, 13.6), Vector3(22.7, F - 0.15, 67.0), k.m("water_dark"), false)
	for i in range(4):
		k.box(self, Vector3(0.9, 5.0, 0.9), Vector3(18.0 + i * 3.5, F + 1.0, 63.0 + (i % 2) * 7.0), k.m("archive"), true)
	k.light(self, Vector3(20.0, F + 4.5, 67.0), Color("#7cc8ff"), 0.7, 14.0)
	k.light(self, Vector3(12.0, F + 3.0, 62.0), Color("#ffc890"), 0.6, 7.0)
	# The island alcove: Sister Maren's third note and a cache.
	k.box(self, Vector3(4.0, 1.0, 3.0), Vector3(27.0, F - 1.0, 71.5), k.m("paving"))
	r.record(self, Vector3(26.0, F - 0.5, 71.5), "maren_3", "note", 0.0)
	r.interact(self, Vector3(28.2, F - 0.5, 71.0), "Open", "the oilcloth bundle", func(gm): r.give("consumable.ember_draught", 2), {"id": "chest.archive_gallery", "one_shot": true, "consumed_flag": "chest.archive_gallery"})
	# Culvert grate and its lever on the east wall.
	k.box(self, Vector3(0.2, 2.8, 2.4), Vector3(29.9, F - 0.1, 63.0), k.m("black"), false)
	r.door(self, "archive_culvert_inner", Vector3(29.7, F - 1.5, 63.0), 90.0, Vector3(2.6, 3.0, 0.3), k.m("iron"), k.m("iron"), "lift")
	r.interact(self, Vector3(28.4, F - 1.5, 60.8), "Pull", "the culvert lever", func(gm):
		r.open_door("archive_culvert_inner")
		r.open_door("archive_culvert")
		gm.show_toast("Somewhere east a grate grinds up. The culvert runs out to the aqueduct ravine.", Color("#bcd8ec")), {
		"id": "archive:culvert_lever", "one_shot": true, "consumed_flag": "archive.culvert_lever"})
	r.interact(self, Vector3(28.4, F - 1.5, 63.0), "Follow", "the culvert to the ravine", func(gm):
		gm.fade_transition(func(): gm._place_player(Vector3(72.3, k.gy(72.3, -3.0) + 1.1, -3.0), -PI * 0.5)), {
		"id": "archive:culvert_in",
		"condition": func() -> bool: return r.door_open("archive_culvert")})

# ================================================================================ STACKS ======
func _build_stacks() -> void:
	var c := Vector3(0.0, F, 49.0)
	k.room(self, c, Vector3(32.0, 9.0, 18.0), k.m("archive"), k.m("paving"), [
		{"side": "s", "center": 0.0, "width": 3.0, "height": 4.0},
		{"side": "s", "center": 12.0, "width": 3.0, "height": 5.0},
		{"side": "w", "center": 1.0, "width": 3.0, "height": 4.5},
	], true, 1.0, k.m("archive_dark"))
	# Shelf rows east-west; the central aisle is the only way north past z = 52.
	# Real bookcases (frame, shelves, thousands of books) in place of the old solid blocks.
	var bseed := 11
	for z in [44.0, 52.0]:
		for xr in [[-16.0, -3.0], [3.0, 16.0]]:
			# The one beside the gallery stairs stops short of them.
			k.bookcase(self, float(xr[0]), 12.9 if z == 44.0 and xr[0] > 0.0 else float(xr[1]), z, F, 4.2, 1.0, bseed)
			bseed += 7
	for xr in [[-14.0, -3.0], [3.0, 10.0]]:
		k.bookcase(self, float(xr[0]), float(xr[1]), 48.0, F, 3.0, 1.0, bseed)
		bseed += 7
	# Mezzanine walkway along the north wall, with stairs up from the east.
	k.box(self, Vector3(30.0, 0.5, 3.0), Vector3(0.0, F + 3.75, 41.5), k.m("wood"))
	# The rail, open at its east end where the stairs come up.
	k.box(self, Vector3(28.2, 1.0, 0.25), Vector3(-0.9, F + 4.5, 43.1), k.m("wood"), true).visible = not k.InteriorArt.on()
	if k.InteriorArt.on():
		Interiors.stacks(k, self, F)
	k.stairs(self, Vector3(14.5, F, 49.0), Vector3(14.5, F + 4.0, 43.2), 2.0, k.m("wood"))
	r.record(self, Vector3(-10.0, F + 4.0, 41.5), "stacks_catalogue", "lectern", 180.0)
	r.interact(self, Vector3(-13.0, F + 4.0, 41.5), "Open", "the scribe's strongbox", func(gm): r.give("consumable.ember_draught"), {"id": "chest.archive_stacks", "one_shot": true, "consumed_flag": "chest.archive_stacks"})
	# The corruption seam across the central aisle: pulses on a rhythm. Jump it or time it.
	seam = k.box(self, Vector3(6.0, 0.08, 1.4), Vector3(0.0, F + 0.05, 52.0), k.m("corrupt_dim"), false)
	if k.InteriorArt.on():
		seam.mesh = Interiors.crack_mesh(6.0, 1.4)
	seam_light = k.light(self, Vector3(0.0, F + 0.8, 52.0), Color("#b04cff"), 0.4, 6.0)
	if not k.InteriorArt.on():
		k.sign_text(self, Vector3(0.0, F + 4.6, 52.4), 0.0, "THE SEAM BREATHES", 30, Color("#d0a0ff"))
	# Inner shortcut lever on this side of the gate.
	r.interact(self, Vector3(-2.4, F, 57.6), "Lift", "the bar on the gate", func(gm):
		r.open_door("archive_inner")
		gm.show_toast("You lift the bar. The gate to the Entrance Hall rises: a short way back."), {
		"id": "archive:inner_lever", "condition": func() -> bool: return not r.door_open("archive_inner")})
	k.light(self, Vector3(-8.0, F + 7.0, 49.0), Color("#ffc890"), 0.8, 12.0)
	k.light(self, Vector3(9.0, F + 7.0, 49.0), Color("#ffc890"), 0.8, 12.0)
	k.brazier(self, Vector3(-14.0, F, 56.5), true, false, 0.7)

func tick(delta: float) -> void:
	if seam == null:
		return
	seam_t += delta
	var phase := fmod(seam_t, 3.0)
	var active := phase > 1.6
	var warn := phase > 1.1 and not active
	seam.material_override = k.m("corrupt") if active else k.m("corrupt_dim")
	seam_light.light_energy = 2.4 if active else (0.9 if warn else 0.3)
	if active and is_instance_valid(g.player) and not g.player_dead:
		var p: Vector3 = g.player.global_position
		if absf(p.x) < 3.0 and absf(p.z - 52.0) < 0.95 and p.y < F + 1.6 and p.y > F - 1.0:
			g.hazard_damage(8.0, "THE CORRUPTION SEAM BURNS  -8 HP", 3.0)

# ================================================================================ COUNTERWEIGHT
func _build_counterweight() -> void:
	var c := Vector3(-25.0, F, 50.0)
	k.room(self, c, Vector3(14.0, 8.0, 12.0), k.m("archive"), k.m("paving"), [
		{"side": "e", "center": 0.0, "width": 3.0, "height": 4.5},
		{"side": "n", "center": -3.0, "width": 3.0, "height": 4.2},
	], true, 1.0, k.m("archive_dark"))
	# Corridor north to the bell chamber (x -29.5..-26.5, z 39..43).
	for x in [-30.0, -26.0]:
		k.box(self, Vector3(1.0, 5.0, 4.4), Vector3(x, F + 2.5, 41.0), k.m("archive"))
	k.box(self, Vector3(5.0, 1.0, 4.4), Vector3(-28.0, F + 5.0, 41.0), k.m("archive_dark"))
	k.box(self, Vector3(3.2, 0.6, 4.4), Vector3(-28.0, F - 0.3, 41.0), k.m("paving"))
	# Portcullis (custom so it can rise partially with the weight).
	cw_gate = StaticBody3D.new()
	cw_gate.position = Vector3(-28.0, F, 43.5)
	add_child(cw_gate)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(3.0, 4.2, 0.4)
	cs.shape = shape
	cs.position = Vector3(0.0, 2.1, 0.0)
	cw_gate.add_child(cs)
	if k.InteriorArt.on():
		k.InteriorArt.piece(cw_gate, "ik_grate", Vector3.ZERO, 0.0, Vector3(1.0, 1.05, 1.4), "sanctuary", true)
	for i in range(0 if k.InteriorArt.on() else 5):
		k.box(cw_gate, Vector3(0.12, 4.2, 0.14), Vector3(-1.2 + i * 0.6, 2.1, 0.0), k.m("iron"), false)
	for y in ([] if k.InteriorArt.on() else [0.6, 2.1, 3.6]):
		k.box(cw_gate, Vector3(3.0, 0.14, 0.16), Vector3(0.0, y, 0.0), k.m("iron"), false)
	# Cage hanging from a chain over a pit; the gauge shows the weight the gate feels.
	var cage := Vector3(-24.0, F, 49.0)
	k.box(self, Vector3(2.6, 0.2, 2.6), cage + Vector3(0.0, 0.6, 0.0), k.m("iron"), true).visible = not k.InteriorArt.on()
	if k.InteriorArt.on():
		cw_wheels = Interiors.engine(k, self, F)
	for sx in ([] if k.InteriorArt.on() else [-1.2, 1.2]):
		for sz in [-1.2, 1.2]:
			k.box(self, Vector3(0.1, 2.4, 0.1), cage + Vector3(sx, 1.8, sz), k.m("iron"), false)
	if not k.InteriorArt.on():
		k.box(self, Vector3(0.12, 4.2, 0.12), cage + Vector3(0.0, 5.1, 0.0), k.m("iron"), false)
		k.box(self, Vector3(9.0, 0.3, 0.3), Vector3(-28.0, F + 7.2, 46.5), k.m("iron"), false, Vector3(0, 35, 0))
	var gauge := Vector3(-21.5, F, 45.2)
	k.box(self, Vector3(1.8, 2.4, 0.3), gauge + Vector3(0.0, 1.6, 0.0), k.m("bronze"), true)
	for n in range(9):
		var tick_mark := k.box(self, Vector3(0.05, 0.25 if n != CW_TARGET else 0.45, 0.05), gauge + Vector3(-0.72 + n * 0.18, 2.4, 0.17), k.m("glow_gold") if n == CW_TARGET else k.m("iron"), false)
		tick_mark.name = "GaugeTick" + str(n)
	cw_needle = Node3D.new()
	cw_needle.position = gauge + Vector3(-0.72, 1.6, 0.2)
	add_child(cw_needle)
	k.box(cw_needle, Vector3(0.06, 0.8, 0.04), Vector3(0.0, 0.4, 0.0), k.m("glow_red"), false)
	r.record(self, Vector3(-30.0, F, 46.0), "counterweight_plaque", "plaque", 90.0)
	# Weight pedestals along the south wall.
	for i in range(WEIGHTS.size()):
		var w: int = WEIGHTS[i]
		var pp := Vector3(-30.5 + i * 2.2, F, 54.6)
		k.box(self, Vector3(1.0, 0.8, 1.0), pp + Vector3(0.0, 0.4, 0.0), k.m("archive_dark"))
		var wn := Node3D.new()
		add_child(wn)
		var s := 0.35 + w * 0.12
		if k.InteriorArt.on():
			k.InteriorArt.piece(wn, "ik_weight", Vector3(0.0, -s * 0.5, 0.0), 0.0, Vector3.ONE * s, "sanctuary", true)
		else:
			k.box(wn, Vector3(s, s, s), Vector3.ZERO, k.m("granite_pale"), false)
		for nn in range(w):
			k.box(wn, Vector3(0.06, s * 0.6, 0.02), Vector3(-0.15 * (w - 1) * 0.5 + nn * 0.15, 0.0, -s * 0.5 - 0.01), k.m("glow_gold"), false)
		cw_weight_nodes[w] = {"node": wn, "home": pp + Vector3(0.0, 0.8 + s * 0.5, 0.0), "cage": cage + Vector3(-0.6 + (i % 2) * 1.2, 0.7 + s * 0.5, -0.6 + (i / 2) * 1.2)}
		var ww := w
		r.interact(self, pp + Vector3(0.0, 0.0, -1.2), "Move", "the " + _weight_name(w) + " weight", func(gm): _toggle_weight(ww), {"id": "archive:weight" + str(w), "radius": 1.2, "height": 1.8,
			"condition": func() -> bool: return not GameState.has_flag("puzzle.counterweight.solved"),
			"blocked": "The gate is held open. The weights are set."})
	k.light(self, Vector3(-25.0, F + 6.0, 50.0), Color("#ffc890"), 0.9, 12.0)

func _weight_name(w: int) -> String:
	return ["", "one-stone", "two-stone", "three-stone", "four-stone"][w]

func _cw_total() -> int:
	var t := 0
	for w in WEIGHTS:
		if GameState.has_flag("cw.in." + str(w)):
			t += w
	return t

func _toggle_weight(w: int) -> void:
	var key := "cw.in." + str(w)
	GameState.set_flag(key, not GameState.has_flag(key))
	g.play_rumble()
	var total := _cw_total()
	if total > CW_TARGET:
		g.show_toast("The cage plunges, the chain slips its ratchet, and the gate slams down. The weights spill back to their pedestals.", Color("#ff9a8a"), 5.0)
		g.cam_shake = maxf(g.cam_shake, 0.4)
		for ww in WEIGHTS:
			GameState.set_flag("cw.in." + str(ww), false)
		_update_counterweight(true)
		return
	if total == CW_TARGET:
		GameState.set_flag("puzzle.counterweight.solved")
		g.play_chime(0.5)
		g.show_toast("The cage settles with a deep click. Six measures: the gate rises and holds.", Color("#ffd27a"))
	elif total > 0:
		g.show_toast("The gate lifts a hand's breadth and hangs. It wants more weight.")
	_update_counterweight(true)

func _update_counterweight(live: bool) -> void:
	var total := _cw_total()
	for w in cw_weight_nodes:
		var d: Dictionary = cw_weight_nodes[w]
		var target: Vector3 = d["cage"] if GameState.has_flag("cw.in." + str(w)) else d["home"]
		var n: Node3D = d["node"]
		if live:
			create_tween().tween_property(n, "position", target, 0.5)
		else:
			n.position = target
	if cw_needle != null:
		cw_needle.position.x = -21.5 - 0.72 + minf(float(total), 8.0) * 0.18
	for wh in cw_wheels:
		var turn: float = TAU * 0.125 * float(total) * float(wh[1])
		if live:
			create_tween().tween_property(wh[0], "rotation:z", turn, 1.2).set_trans(Tween.TRANS_SINE)
		else:
			(wh[0] as Node3D).rotation.z = turn
	var solved := GameState.has_flag("puzzle.counterweight.solved")
	var lift := 3.9 if solved else minf(float(total), 5.0) * 0.28
	if cw_gate != null:
		if live:
			create_tween().tween_property(cw_gate, "position:y", F + lift, 1.2).set_trans(Tween.TRANS_SINE)
		else:
			cw_gate.position.y = F + lift

# ================================================================================ BELLS =======
func _build_bells() -> void:
	var c := Vector3(-34.0, F, 29.0)
	# A tall chamber (14 m) so the bells hang in real air above the floor.
	k.room(self, c, Vector3(20.0, 14.0, 18.0), k.m("archive"), k.m("paving"), [
		{"side": "s", "center": 6.0, "width": 3.0, "height": 4.5},
		{"side": "w", "center": -1.0, "width": 2.4, "height": 3.6},
		{"side": "e", "center": -3.0, "width": 3.0, "height": 4.5},
	], true, 1.0, k.m("archive_dark"))
	# Seven bays of an Order arcade along the north wall: pillars, arches springing between them,
	# and in each bay a distinct bronze bell on an iron chain, each at its own height. The bells
	# keep their left-to-right order (FLAME .. TOWER) and their interactables.
	var bay_w := 2.6
	var arc_s := 0.5
	for p_i in range(8):
		var px := -41.8 - bay_w * 0.5 + p_i * bay_w
		if k.InteriorArt.on():
			if p_i == 0:
				Interiors.bells(k, self, F)
		elif Monuments.place(self, "pillar_b", Vector3(px, F, 21.2), 0.0, arc_s) == null:
			k.box(self, Vector3(0.9, 7.0, 0.9), Vector3(px, F + 3.5, 21.2), k.m("archive"), false)
	for b_i in range(7):
		var ax := -41.8 + b_i * bay_w
		var arch := Monuments.place(self, "arch_span", Vector3(ax, F + 14.0 * arc_s - 0.15, 21.2), 0.0, arc_s)
		if arch != null:
			arch.scale = Vector3(bay_w / 8.0, 0.3, arc_s)   # keep the bay's arch in proportion to its width
	k.box(self, Vector3(20.0, 0.8, 1.4), Vector3(-34.0, F + 11.6, 21.2), k.m("archive_dark"), false)   # cornice the chains hang from
	bell_nodes.clear()
	var drops := [3.6, 2.4, 4.6, 3.0, 2.0, 4.2, 2.8]      # chain lengths: no two bells at one height
	var sizes := [1.75, 1.9, 1.6, 1.85, 2.05, 1.7, 1.95]
	for i in range(BELL_SYMBOLS.size()):
		var sym: String = BELL_SYMBOLS[i]
		var col: Color = SYMBOL_COLORS[sym]
		var bx := -41.8 + i * bay_w
		var pivot := Node3D.new()
		pivot.position = Vector3(bx, F + 11.2, 22.4)
		add_child(pivot)
		var drop: float = drops[i]
		_chain(pivot, drop)
		var bell := Monuments.place(pivot, "bell_" + sym.to_lower(), Vector3(0.0, -drop - 1.3 * float(sizes[i]), 0.0), 0.0, sizes[i])
		if bell == null:
			bell = Monuments.place(pivot, "bell", Vector3(0.0, -drop - 1.7, 0.0), 0.0, 1.7)
		if bell != null:
			for body in bell.find_children("MonumentCollision", "StaticBody3D", true, false):
				body.queue_free()   # a hanging bell must not block the walk beneath it
			for body in bell.find_children("MonumentCameraHull", "StaticBody3D", true, false):
				body.queue_free()
		else:
			k.cyl(pivot, 0.35, 0.85, 1.3, Vector3(0.0, -drop - 0.65, 0.0), k.m("bronze"), false, 12)
		# A low carved step before each bell carries its sign: the bell is the object, the step
		# is the caption (the tall plaques with coloured words read as a menu).
		var step := Vector3(bx, F, 23.9)
		k.box(self, Vector3(2.0, 0.22, 1.0), step + Vector3(0.0, 0.11, 0.0), k.m("granite_pale"), false)
		_symbol_icon(self, step + Vector3(0.0, 0.23, 0.0), sym, 0.7, k.flat(col.darkened(0.45), 0.7, 0.0, col, 0.25), 0.0)
		var word := k.sign_text(self, step + Vector3(0.0, 0.11, 0.51), 0.0, sym, 30, Color("#3a2e22"))
		word.outline_size = 0
		word.double_sided = false
		word.shaded = true
		var flash := k.light(self, Vector3(bx, F + 11.2 - drop - 1.0, 23.6), col, 0.0, 4.0)
		bell_nodes.append({"pivot": pivot, "glyph": word, "light": flash, "freq": BELL_FREQ[i], "sym": sym})
		var idx := i
		r.interact(self, Vector3(bx, F, 23.6), "Ring", "the bell of the " + sym.capitalize(), func(gm): _ring(idx), {"id": "bell:" + sym, "radius": 1.25, "height": 2.2, "color": col})
	_build_ritual_platform(Vector3(-34.0, F, 29.0))
	_build_frieze(Vector3(-35.0, F, 37.45))
	# The tablet stands clear of the south doorway (x -29.5..-26.5): 13 m wide, centred at x -37.
	_build_vigil_tablet(Vector3(-37.0, F, 37.45))
	r.interact(self, Vector3(-37.0, F, 35.6), "Study", "the Vigil tablet", func(gm):
		gm.show_record("vigil_mural"), {"id": "lore:vigil_mural", "radius": 3.0, "color": Color("#d8c8a8")})
	# A founder in the south-east corner, saluting the bells.
	if Monuments.place(self, "founder_salute", Vector3(-25.8, F, 35.6), -135.0, 0.62) == null:
		k.statue(self, Vector3(-25.4, F, 36.4), 90.0, "west", k.m("archive"), 0.85, false, true)
	# Seven candles before the tablet mark the vigil's progress.
	vigil_candles.clear()
	for i in range(7):
		var cp := Vector3(-41.0 + i * 2.0, F, 34.2)
		k.cyl(self, 0.12, 0.14, 0.6, cp + Vector3(0.0, 0.3, 0.0), k.m("bone"), false, 6)
		var flame := k.sphere(self, 0.12, cp + Vector3(0.0, 0.72, 0.0), k.m("glow_warm"), Vector3(1.0, 1.5, 1.0))
		flame.visible = false
		vigil_candles.append(flame)
	k.light(self, Vector3(-34.0, F + 11.0, 29.0), Color("#ffc890"), 1.0, 16.0)
	k.light(self, Vector3(-35.0, F + 4.0, 33.5), Color("#ffd0a0"), 1.1, 9.0)
	for x in [-42.8, -25.2]:
		k.brazier(self, Vector3(x, F, 33.0), true, false, 0.9)
	r.door(self, "archive_records", Vector3(-44.5, F, 28.0), 90.0, Vector3(2.4, 3.6, 1.0), k.m("archive"), null, "sink")
	r.door(self, "archive_arena_west", Vector3(-23.5, F, 26.0), 90.0, Vector3(3.0, 4.5, 0.8), k.m("iron"), k.m("bronze"), "lift")

## The Vigil tablet: a great carved slab on the south wall, read facing it (north side).
## Each verse carries the same carved symbol as its bell, in the bell's colour.
func _build_vigil_tablet(base: Vector3) -> void:
	var w := 13.0
	var h := 8.4
	var face_z := base.z - 0.2
	var art: bool = k.InteriorArt.on()
	if art:
		w = 11.0
		Interiors.tablet(k, self, base, w, h)
	k.box(self, Vector3(w, h, 0.4), Vector3(base.x, base.y + 1.0 + h * 0.5, base.z), k.m("archive_dark"), false)
	k.box(self, Vector3(w + 0.8, 0.5, 0.7), Vector3(base.x, base.y + 1.0 + h + 0.25, base.z - 0.1), k.m("granite_pale"), false)
	k.box(self, Vector3(w + 0.8, 1.0, 0.8), Vector3(base.x, base.y + 0.5, base.z - 0.1), k.m("granite_pale"), false)
	var head := k.sign_text(self, Vector3(base.x, base.y + 1.0 + h - 0.75, face_z - 0.02), 180.0, "THE VIGIL OF THE SEVEN", 88 if art else 120, Color("#f0dcae"))
	head.outline_size = 0
	head.double_sided = false
	for v in range(VIGIL_VERSES.size()):
		var sym: String = VIGIL_ORDER[v]
		var col: Color = SYMBOL_COLORS[sym]
		var y := base.y + 1.0 + h - 1.8 - float(v) * 0.98
		# Tablet faces north: +X on the tablet is the reader's left, so lines start at +X.
		_symbol_icon(self, Vector3(base.x + w * 0.5 - 0.9, y, face_z - 0.02), sym, 0.62 if art else 0.75, k.flat(col.darkened(0.2), 0.6, 0.0, col, 0.35 if art else 0.9), 180.0)
		var line := k.sign_text(self, Vector3(base.x + w * 0.5 - 1.6, y, face_z - 0.02), 180.0, String(VIGIL_VERSES[v][0]) + "   " + String(VIGIL_VERSES[v][1]), 78 if art else 112, col.lerp(Color("#efdcb4"), 0.72 if art else 0.45))
		line.outline_size = 0
		line.double_sided = false
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var foot := k.sign_text(self, Vector3(base.x, base.y + 1.12, face_z - 0.02), 180.0, "AS THEY KEPT IT, SO RING IT", 52 if art else 70, Color("#c8b890"))
	foot.outline_size = 0
	foot.double_sided = false

## Carved symbol: simple solid shapes, so the sign reads as a shape before it reads as a word.
func _symbol_icon(parent: Node, pos: Vector3, sym: String, sz: float, mat: Material, yaw: float = 0.0) -> void:
	var n := Node3D.new()
	n.position = pos
	n.rotation_degrees.y = yaw
	parent.add_child(n)
	var t := 0.12 * sz
	match sym:
		"STAR":
			k.box(n, Vector3(0.62 * sz, 0.62 * sz, t), Vector3.ZERO, mat, false, Vector3(0, 0, 45))
			k.box(n, Vector3(0.62 * sz, 0.62 * sz, t), Vector3.ZERO, mat, false)
		"TOWER":
			k.box(n, Vector3(0.36 * sz, 0.8 * sz, t), Vector3(0.0, -0.08 * sz, 0.0), mat, false)
			for x in [-0.14, 0.0, 0.14]:
				k.box(n, Vector3(0.09 * sz, 0.14 * sz, t), Vector3(x * sz, 0.38 * sz, 0.0), mat, false)
		"BLADE":
			k.box(n, Vector3(0.1 * sz, 0.72 * sz, t), Vector3(0.0, 0.08 * sz, 0.0), mat, false)
			k.box(n, Vector3(0.42 * sz, 0.08 * sz, t), Vector3(0.0, -0.26 * sz, 0.0), mat, false)
			k.box(n, Vector3(0.08 * sz, 0.16 * sz, t), Vector3(0.0, -0.38 * sz, 0.0), mat, false)
		"WAVE":
			for row in range(3):
				for seg in range(4):
					var up := seg % 2 == 0
					k.box(n, Vector3(0.22 * sz, 0.06 * sz, t), Vector3((-0.33 + seg * 0.22) * sz, (0.22 - row * 0.22) * sz, 0.0), mat, false, Vector3(0, 0, 25 if up else -25))
		"FLAME":
			k.box(n, Vector3(0.34 * sz, 0.34 * sz, t), Vector3(0.0, -0.16 * sz, 0.0), mat, false, Vector3(0, 0, 45))
			k.box(n, Vector3(0.12 * sz, 0.46 * sz, t), Vector3(0.0, 0.16 * sz, 0.0), mat, false)
		"ROOT":
			k.box(n, Vector3(0.1 * sz, 0.5 * sz, t), Vector3(0.0, 0.14 * sz, 0.0), mat, false)
			for a in [-35.0, 0.0, 35.0]:
				k.box(n, Vector3(0.07 * sz, 0.36 * sz, t), Vector3(sin(deg_to_rad(a)) * 0.16 * sz, -0.24 * sz, 0.0), mat, false, Vector3(0, 0, a))
		"CROWN":
			k.box(n, Vector3(0.62 * sz, 0.14 * sz, t), Vector3(0.0, -0.2 * sz, 0.0), mat, false)
			for x in [-0.24, 0.0, 0.24]:
				k.box(n, Vector3(0.1 * sz, 0.34 * sz, t), Vector3(x * sz, 0.04 * sz, 0.0), mat, false)

func _ring(i: int) -> void:
	var b: Dictionary = bell_nodes[i]
	var sym: String = b["sym"]
	g.play_tone(ToneSynth.bell(float(b["freq"])), -4.0)
	var pivot: Node3D = b["pivot"]
	var tw := create_tween()
	tw.tween_property(pivot, "rotation_degrees:x", 16.0, 0.18).set_trans(Tween.TRANS_SINE)
	tw.tween_property(pivot, "rotation_degrees:x", -10.0, 0.4).set_trans(Tween.TRANS_SINE)
	tw.tween_property(pivot, "rotation_degrees:x", 0.0, 0.6).set_trans(Tween.TRANS_SINE)
	var l: OmniLight3D = b["light"]
	l.light_energy = 1.3
	create_tween().tween_property(l, "light_energy", 0.0, 1.6)
	_strike_dust(pivot)
	if GameState.has_flag("puzzle.seven_bells.solved"):
		return
	if VIGIL_ORDER[vigil_progress] == sym:
		vigil_progress += 1
		_update_candles()
		if vigil_progress >= VIGIL_ORDER.size():
			GameState.set_flag("puzzle.seven_bells.solved")
			r.open_door("archive_records")
			g.play_chime(0.7)
			g.show_toast("The seventh note hangs in the air and does not fade. In the west wall, a seal sinks into the floor.", Color("#ffd27a"), 6.0)
	else:
		vigil_progress = 0
		_update_candles()
		get_tree().create_timer(0.35).timeout.connect(func(): g.play_tone(ToneSynth.clash(), -6.0))
		g.show_toast("The bells clash and the candles gutter out. The vigil must begin again.", Color("#ff9a8a"))

## Iron chain of alternating links from the cornice down to the bell's crown.
func _chain(pivot: Node3D, drop: float) -> void:
	var n := int(drop / 0.22)
	for c in range(n):
		var link := k.box(pivot, Vector3(0.1, 0.24, 0.035), Vector3(0.0, -0.11 - c * 0.22, 0.0), k.m("iron"), false)
		if c % 2 == 1:
			link.rotation_degrees.y = 90.0

## Restrained strike feedback: the bell swings, its colour glows briefly at the lip, and a little
## old dust sifts down from the arch above. No floating text.
func _strike_dust(pivot: Node3D) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = 18
	p.lifetime = 1.6
	p.explosiveness = 0.8
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(0.6, 0.05, 0.3)
	p.direction = Vector3(0, -1, 0)
	p.spread = 20.0
	p.gravity = Vector3(0, -1.2, 0)
	p.initial_velocity_min = 0.2
	p.initial_velocity_max = 0.6
	var qm := QuadMesh.new()
	qm.size = Vector2(0.06, 0.06)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.albedo_color = Color("#b8a888")
	qm.material = mat
	p.mesh = qm
	add_child(p)
	p.global_position = pivot.global_position + Vector3(0.0, -0.2, 0.0)
	p.emitting = true
	get_tree().create_timer(2.5).timeout.connect(p.queue_free)

## The ritual platform at the centre of the chamber: a low round dais with seven bronze inlays,
## one per bell, around a worn kneeling stone. From it the whole arcade is in view. "Look up"
## turns the view to the bells.
func _build_ritual_platform(c: Vector3) -> void:
	k.cyl(self, 3.0, 3.1, 0.12, c + Vector3(0.0, 0.06, 0.0), k.m("granite_pale"), false, 28)
	k.cyl(self, 2.4, 2.4, 0.04, c + Vector3(0.0, 0.13, 0.0), k.m("archive_dark"), false, 28)
	for i in range(BELL_SYMBOLS.size()):
		var a := PI + TAU * float(i) / 7.0
		var col: Color = SYMBOL_COLORS[BELL_SYMBOLS[i]]
		var ip := c + Vector3(cos(a) * 1.9, 0.16, sin(a) * 1.9)
		var icon := Node3D.new()
		icon.position = ip
		icon.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		add_child(icon)
		_symbol_icon(icon, Vector3.ZERO, BELL_SYMBOLS[i], 0.55, k.flat(col.darkened(0.5), 0.6, 0.0, col, 0.2))
		platform_icons[BELL_SYMBOLS[i]] = icon
	k.box(self, Vector3(0.9, 0.25, 0.6), c + Vector3(0.0, 0.25, 0.0), k.m("archive"), false)
	r.interact(self, c + Vector3(0.0, 0.0, 0.8), "Look up", "at the seven bells", func(gm):
		gm.camera_yaw = 0.0
		gm.camera_pitch = -0.32
		gm.show_toast("Seven bells of seven sizes hang in the arcade, each cast with its sign: flame, crown, star, root, blade, wave and tower."), {"id": "bells:inspect", "radius": 1.4, "color": Color("#d8c8a8")})

## The frieze over the Vigil tablet: seven weathered relief panels, each the sign of a verse in
## stone, the founders kneeling between them. The tablet keeps the poem itself.
func _build_frieze(base: Vector3) -> void:
	var y := base.y + 11.4
	var z := base.z - 0.15
	k.box(self, Vector3(17.0, 2.0, 0.5), Vector3(base.x, y, z + 0.1), k.m("archive_dark"), false)
	k.box(self, Vector3(17.6, 0.3, 0.8), Vector3(base.x, y + 1.15, z), k.m("granite_pale"), false)
	k.box(self, Vector3(17.6, 0.3, 0.8), Vector3(base.x, y - 1.15, z), k.m("granite_pale"), false)
	for v in range(VIGIL_ORDER.size()):
		var x := base.x + 7.2 - v * 2.4
		k.box(self, Vector3(1.6, 1.6, 0.12), Vector3(x, y, z - 0.18), k.m("archive"), false)
		_symbol_icon(self, Vector3(x, y, z - 0.26), VIGIL_ORDER[v], 0.95, k.m("granite_pale"), 180.0)
		if v < VIGIL_ORDER.size() - 1:
			# A kneeling figure between panels, carved low.
			var fx := x - 1.2
			k.box(self, Vector3(0.3, 0.5, 0.1), Vector3(fx, y - 0.35, z - 0.22), k.m("granite_pale"), false)
			k.sphere(self, 0.13, Vector3(fx, y + 0.02, z - 0.22), k.m("granite_pale"))
	# Weathering: a cracked-away corner and stains.
	k.box(self, Vector3(1.4, 0.9, 0.3), Vector3(base.x - 7.9, y - 0.7, z - 0.25), k.m("rubble"), false, Vector3(0, 0, 18))
	k.light(self, Vector3(base.x, y - 0.5, z - 3.0), Color("#ffd0a0"), 0.5, 7.0)

func _update_candles() -> void:
	var solved := GameState.has_flag("puzzle.seven_bells.solved")
	for i in range(vigil_candles.size()):
		(vigil_candles[i] as Node3D).visible = solved or i < vigil_progress
	# The ritual platform answers too: each bell's inlay burns in its colour once rung in order.
	for v in range(VIGIL_ORDER.size()):
		var sym: String = VIGIL_ORDER[v]
		var icon: Node3D = platform_icons.get(sym)
		if icon == null:
			continue
		var lit := solved or v < vigil_progress
		var col: Color = SYMBOL_COLORS[sym]
		var mat: Material = k.flat(col, 0.4, 0.0, col, 2.2) if lit else null
		for n in icon.find_children("*", "MeshInstance3D", true, false):
			(n as MeshInstance3D).material_override = mat

# ================================================================================ RECORDS =====
func _build_records() -> void:
	var c := Vector3(-51.0, F, 28.0)
	k.room(self, c, Vector3(10.0, 5.0, 8.0), k.m("archive_dark"), k.m("paving"), [{"side": "e", "center": 0.0, "width": 2.4, "height": 3.6}], true, 1.0)
	if k.InteriorArt.on():
		Interiors.records(k, self, F)
	for z in ([] if k.InteriorArt.on() else [24.6, 31.4]):
		k.box(self, Vector3(8.0, 3.6, 0.8), Vector3(-51.5, F + 1.8, z), k.m("shelf"))
	r.record(self, Vector3(-53.5, F, 28.0), "threshold_record", "lectern", 90.0)
	r.record(self, Vector3(-49.0, F, 25.8), "archive_roll_of_the_seven", "note", 0.0)
	r.interact(self, Vector3(-49.0, F, 30.4), "Open", "the record chest", func(gm): r.give("consumable.ember_draught"), {"id": "chest.archive_records", "one_shot": true, "consumed_flag": "chest.archive_records"})
	k.light(self, Vector3(-51.0, F + 3.8, 28.0), Color("#ffd27a"), 0.8, 8.0)

# ================================================================================ ARENA =======
func _build_arena() -> void:
	var c := Vector3(-16.0, F, 21.0)
	k.room(self, c, Vector3(12.0, 8.0, 14.0), k.m("archive_dark"), k.m("paving"), [
		{"side": "w", "center": 5.0, "width": 3.0, "height": 4.5},
		{"side": "w", "center": -5.3, "width": 3.0, "height": 5.0},
		{"side": "e", "center": 5.0, "width": 3.0, "height": 4.5},
	], true, 1.0)
	_build_rest_hall()
	if k.InteriorArt.on():
		Interiors.rest(k, self, F)
	for p in [Vector3(-11.5, F, 16.0)]:
		k.pillar(self, p, 7.0, 0.45, k.m("archive"), p.x < -16.0)
	for p in [Vector3(-18.0, F, 22.0), Vector3(-13.0, F, 19.0)]:
		var stain = k.box(self, Vector3(2.2, 0.04, 1.6), p + Vector3(0.0, 0.03, 0.0), k.m("corrupt_dim"), false, Vector3(0, 20, 0))
		if k.InteriorArt.on():
			stain.mesh = Interiors.crack_mesh(3.2, 1.8)
	if k.InteriorArt.on():      # the Sanctum's own corner stands in this room: carved like the rest of it, not left bare
		for i in 2:
			k.InteriorArt.piece(self, "ik_bay_b", Vector3(-16.02, F, 15.6 + 3.0 * i), k.InteriorArt.LONG["e"], Vector3(0.75, 1.36, 0.8), "sanctuary")
			k.InteriorArt.piece(self, "ik_bay_b", Vector3(-14.5 + 3.0 * i, F, 20.02), k.InteriorArt.LONG["n"], Vector3(0.75, 1.36, 0.8), "sanctuary")
	k.light(self, Vector3(-16.0, F + 6.0, 21.0), Color("#b07cff"), 0.9, 12.0)
	k.light(self, Vector3(-16.0, F + 2.0, 16.0), Color("#ff7a5a"), 0.5, 6.0)
	r.door(self, "archive_arena_east", Vector3(-9.5, F, 26.0), 90.0, Vector3(3.0, 4.5, 0.8), k.m("iron"), k.m("bronze"), "lift")

## Where he waits: the hall his brothers were buried in, cut into the rock north-west of the way in. The fight needs the
## floor (22 by 25 metres), so everything that stands, stands along the walls.
const REST := Vector3(-38.5, F, 5.0)
func _build_rest_hall() -> void:
	k.room(self, REST, Vector3(22.0, 13.0, 25.0), k.m("archive_dark"), k.m("paving"), [
		{"side": "e", "center": 10.7, "width": 3.0, "height": 5.0},
	], true, 1.0, k.m("archive_dark"))
	# The way through from the outer room.
	k.box(self, Vector3(3.6, 0.6, 4.6), Vector3(-24.75, F - 0.3, 15.7), k.m("paving"))
	k.box(self, Vector3(3.6, 0.8, 4.6), Vector3(-24.75, F + 5.4, 15.7), k.m("archive_dark"))
	for z in [13.9, 17.5]:
		k.box(self, Vector3(3.6, 5.0, 0.6), Vector3(-24.75, F + 2.5, z), k.m("archive"))
	# The one he swore to, three times a man's height, at the head of the hall; the candles stand at its feet.
	k.statue(self, REST + Vector3(0.0, 0.0, -11.2), 0.0, "crossed", k.m("archive"), 2.4, true)
	for s in [-1.0, 1.0]:
		for z in [-7.5, -1.5, 4.5]:
			k.pillar(self, REST + Vector3(s * 9.7, 0.0, z), 12.6, 0.7, k.m("archive"))
		k.light(self, REST + Vector3(s * 8.6, 3.2, 1.5), Color("#ffb060"), 1.5, 9.0)
		k.light(self, REST + Vector3(s * 8.6, 3.2, -8.0), Color("#ffb060"), 1.2, 8.0)
	if k.InteriorArt.on():
		for s in [-1.0, 1.0]:
			for z in [-4.5, 1.5, 7.6]:
				if s > 0.0 and z > 7.0:
					continue
				k.InteriorArt.prop(k, self, "ik_tomb", REST + Vector3(s * 9.6, 0.02, z), 90.0 * s, 0.95)
			k.InteriorArt.candles(k, self, REST + Vector3(s * 9.0, 0.02, 1.5 - 1.7), 0.9, 6.0)
			for x in [3.75, 6.6]:      # the founder's own dead lie either side of the altar: nothing can be thrown in behind it
				k.InteriorArt.prop(k, self, "ik_tomb", REST + Vector3(s * x, 0.02, -10.5), 90.0 * s, 0.95)
		k.InteriorArt.piece(self, "ik_medallion", REST + Vector3(0.0, 0.0, 0.5), 0.0, Vector3(1.5, 0.35, 1.5), "sanctuary")
		for i in 2:      # the plinth is carved, like everything else the Order stood a Founder on
			k.InteriorArt.piece(self, "ik_bay_b", REST + Vector3(-1.05 + 2.1 * i, 0.0, -9.25), k.InteriorArt.LONG["n"], Vector3(0.52, 0.42, 0.6), "sanctuary")
	if RegionDress.on() and Monuments.SR("sr_rose"):
		Monuments.place(self, "sr_rose", REST + Vector3(0.0, 9.6, -12.35), 180.0, 1.0)
		for z in [-4.0, 5.0]:
			Monuments.place(self, "sr_chandelier", REST + Vector3(0.0, 9.6, z), 0.0, 1.1)
			k.light(self, REST + Vector3(0.0, 8.2, z), Color("#ffd09a"), 1.5, 14.0)
	k.light(self, REST + Vector3(0.0, 8.5, -9.0), Color("#a9b4ff"), 1.6, 13.0)      # what comes through the glass

func on_encounter_defeated(id: String) -> void:
	if id == "oathbroken":
		r.open_door("archive_arena_east")
		g.show_toast("The Oath-Broken comes apart into ash and old cloth. The east gate rises.", Color("#d0a0ff"), 5.0)

# ================================================================================ ANTECHAMBER =
func _build_antechamber() -> void:
	var c := Vector3(0.0, F, 28.0)
	# A tall hall (14 m) so the oath-statues stand at monument scale under the vigil lamp.
	k.room(self, c, Vector3(16.0, 14.0, 12.0), k.m("archive"), k.m("archive_dark"), [
		{"side": "w", "center": -2.0, "width": 3.0, "height": 4.5},
		{"side": "n", "center": -5.0, "width": 3.0, "height": 4.2},
	], true, 1.0, k.m("archive_dark"))
	# Passage north to the Sanctum and the seal over it.
	k.box(self, Vector3(3.2, 0.6, 2.2), Vector3(-5.0, F - 0.3, 20.5), k.m("paving"))
	for x in [-7.1, -2.9]:
		k.box(self, Vector3(1.0, 4.6, 2.2), Vector3(x, F + 2.3, 20.5), k.m("archive"))
	k.box(self, Vector3(5.2, 1.0, 2.2), Vector3(-5.0, F + 4.7, 20.5), k.m("archive_dark"))
	r.door(self, "sanctum_seal", Vector3(-5.0, F, 21.5), 0.0, Vector3(3.0, 4.2, 0.6), k.m("granite_pale"), k.m("bronze_lit"), "sink")
	k.sign_text(self, Vector3(-5.0, F + 5.1, 22.4), 0.0, "THE GUARDIAN'S SANCTUM", 32, Color("#ffd27a"))
	# Seven-pointed star (eight rays, the northern one broken) with sockets under the blades.
	k.cyl(self, 0.7, 0.7, 0.05, STAR_C + Vector3(0.0, 0.03, 0.0), k.m("bronze"), false, 12)
	for ray in range(8):
		var dv := _dirvec(ray)
		var yaw := rad_to_deg(atan2(dv.x, dv.z))
		if ray == 0:
			k.box(self, Vector3(0.24, 0.04, 1.2), STAR_C + dv * 1.3 + Vector3(0.0, 0.03, 0.0), k.m("granite_dark"), false, Vector3(0.0, yaw + 12.0, 0.0))
			continue
		k.box(self, Vector3(0.24, 0.04, 2.4), STAR_C + dv * 1.6 + Vector3(0.0, 0.03, 0.0), k.m("bronze"), false, Vector3(0.0, yaw, 0.0))
		# The ray ends in a socket cut in the shape of a blade: the shadow it waits for.
		var sock := k.box(self, Vector3(0.26, 0.05, 1.5), STAR_C + dv * 2.95 + Vector3(0.0, 0.05, 0.0), k.m("granite_dark"), false, Vector3(0.0, yaw, 0.0))
		k.box(self, Vector3(0.7, 0.05, 0.14), STAR_C + dv * 2.15 + Vector3(0.0, 0.05, 0.0), k.m("granite_dark"), false, Vector3(0.0, yaw, 0.0))
		shadow_sockets[ray] = sock
		# Statue on the ray, holding its blade out level.
		var sp := STAR_C + dv * 4.3
		# A founder at monument scale (about 3.5 m on its plinth) holding its own sword out level.
		var root: Node3D = k.statue(self, sp, 0.0, "lowered", k.m("archive"), 1.2 if k.InteriorArt.on() else 1.5, false, true)
		var blade_arm := Node3D.new()
		root.add_child(blade_arm)
		var parts: Dictionary = Monuments._sword_parts(ray - 1)
		if parts.is_empty():
			k.box(blade_arm, Vector3(0.14, 0.06, 2.2), Vector3(0.0, 1.95, -1.3), k.m("iron"), false)
			k.box(blade_arm, Vector3(0.5, 0.1, 0.1), Vector3(0.0, 1.95, -0.2), k.m("iron"), false)
		else:
			var xf := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 1.6), Vector3(0.0, 1.95, -0.3))   # blade (-Z) held level, forward
			for part in ["Blade", "Hilt"]:
				var smi := MeshInstance3D.new()
				smi.name = part
				smi.mesh = parts[part]
				smi.transform = xf
				blade_arm.add_child(smi)
		# Fallback "shadow" decal straight under the blade, so the ASCII view always shows it.
		var shade := StandardMaterial3D.new()   # a soft shadow, not a black plank
		shade.albedo_color = Color(0.05, 0.03, 0.02, 0.55)
		shade.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		k.box(blade_arm, Vector3(0.2 if k.InteriorArt.on() else 0.32, 0.02, 2.2), Vector3(0.0, 0.05, -1.5), shade if k.InteriorArt.on() else k.m("black"), false)
		shadow_statues[ray] = root
		var rr := ray
		if ray in SHADOW_FIXED:
			continue
		k.box(self, Vector3(1.6, 0.06, 1.6), sp + Vector3(0.0, 0.03, 0.0), k.m("bronze"), false)
		r.interact(self, sp - dv * 1.1 + _dirvec((ray + 2) % 8) * 0.6, "Turn", "the oath-statue", func(gm): _turn_shadow(rr), {"id": "shadow:" + str(ray), "radius": 1.5, "height": 2.4,
			"condition": func() -> bool: return not GameState.has_flag("puzzle.shadow_oath.solved"),
			"blocked": "The statues are locked in place."})
	# The vigil lamp hangs high on a long chain; its light throws the blades' real shadows down
	# along the rays.
	var lamp := k.light(self, STAR_C + Vector3(0.0, 9.4, 0.0), Color("#ffe0a8"), 3.2, 18.0, true)
	lamp.name = "VigilLamp"
	k.sphere(self, 0.5, STAR_C + Vector3(0.0, 9.7, 0.0), k.m("glow_warm"))
	k.cyl(self, 0.7, 0.35, 0.5, STAR_C + Vector3(0.0, 10.25, 0.0), k.m("bronze"), false, 12)
	k.box(self, Vector3(0.06, 3.6, 0.06), STAR_C + Vector3(0.0, 12.3, 0.0), k.m("iron"), false)
	r.record(self, Vector3(6.4, F, 33.0), "antechamber_inscription", "plaque", 180.0)

func _dirvec(d: int) -> Vector3:
	var yaw := deg_to_rad(-45.0 * float(d))
	return Vector3(-sin(yaw), 0.0, -cos(yaw))

func _shadow_facing(ray: int) -> int:
	if ray in SHADOW_FIXED:
		return (ray + 4) % 8
	return int(GameState.get_flag("shadow.dir." + str(ray), SHADOW_TURNABLE[ray]))

func _turn_shadow(ray: int) -> void:
	var d := (_shadow_facing(ray) + 1) % 8
	GameState.set_flag("shadow.dir." + str(ray), d)
	var root: Node3D = shadow_statues[ray]
	create_tween().tween_property(root, "rotation_degrees:y", root.rotation_degrees.y - 45.0, 0.45).set_trans(Tween.TRANS_SINE)
	g.play_rumble()
	_update_shadow(true)

func _update_shadow(live: bool) -> void:
	var all_ok := true
	for ray in shadow_statues:
		var ok: bool = _shadow_facing(ray) == (int(ray) + 4) % 8
		(shadow_sockets[ray] as MeshInstance3D).material_override = k.m("glow_gold") if ok else k.m("granite_dark")
		all_ok = all_ok and ok
	if all_ok and not GameState.has_flag("puzzle.shadow_oath.solved"):
		GameState.set_flag("puzzle.shadow_oath.solved")
		r.open_door("sanctum_seal")
		if live:
			g.play_chime(0.8)
			g.show_toast("Seven shadows lie on seven rays. The eighth stays broken. The Sanctum seal sinks into the floor.", Color("#ffd27a"), 6.0)

func refresh() -> void:
	_update_counterweight(false)
	_update_candles()
	for ray in shadow_statues:
		(shadow_statues[ray] as Node3D).rotation_degrees.y = -45.0 * float(_shadow_facing(ray))
	_update_shadow(false)
	if GameState.has_flag("puzzle.counterweight.solved"):
		r.open_door("archive_counterweight")
	if GameState.has_flag("lore.threshold_record"):
		r.open_door("archive_arena_west")
	if GameState.has_flag("enc.oathbroken.defeated"):
		r.open_door("archive_arena_east")
	var drained := GameState.has_flag("archive.gallery.drained")
	if gallery_water != null:
		gallery_water.position.y = -1.25 if drained else 0.0
	if gallery_barrier != null and drained and gallery_barrier.get_child_count() > 0:
		for ch in gallery_barrier.get_children():
			ch.queue_free()
	if seam_light != null:
		pass

func _process(_delta: float) -> void:
	# Doors that depend on records/flags set elsewhere (reading the threshold record, draining).
	if not r.door_open("archive_arena_west") and GameState.has_flag("lore.threshold_record"):
		r.open_door("archive_arena_west")
		g.show_toast("As you finish the record, stone grinds in the bell chamber: its east gate is opening.", Color("#d8c8a8"))
	if gallery_barrier != null and gallery_barrier.get_child_count() > 0 and GameState.has_flag("archive.gallery.drained"):
		refresh()
