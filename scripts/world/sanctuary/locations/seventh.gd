extends Node3D
## Things the Sanctuary keeps to itself.
##   The signal lamp on the Northern Watchtower: unbar its shutters and the old roads can see the Sanctuary.
##   THE SEVENTH PLACE: who has read the roll with the missing name, and set the seventh sword back in its
##     hands, may stand in the empty place at the monument. The floor remembers. No fight, no treasure hoard.

const BEACON := "route.sanctuary.beacon"
const ROOM := Vector3(0.0, -70.0, 0.0)
const PLACE := Vector3(0.0, 0.0, 7.6)

var r
var k
var g
var lamp: OmniLight3D
var ray: MeshInstance3D

func build() -> void:
	r.add_zone("The Seventh Place", ROOM + Vector3(-8, -3, -8), ROOM + Vector3(8, 9, 8), "zone.seventh.entered")
	r.interact(self, k.seat(PLACE), "Stand in", "the empty place", func(gm): _down(gm), {"id": "seventh:down", "radius": 2.0, "color": Color("#c9d2e6"),
		"condition": func() -> bool: return GameState.has_flag("lore.archive_roll_of_the_seven") and GameState.has_flag("puzzle.seven_blades.solved"),
		"blocked": "Six founders and a gap. The stone in the gap is worn, as if someone stood here often, and was asked not to."})
	var K = k.InteriorArt
	k.room(self, ROOM, Vector3(11.0, 5.6, 11.0), k.m("granite_dark"), k.m("paving"), [])
	if K.on():
		K.bunch(k, self, [["ik_table_med", ROOM + Vector3(0.4, 0, -2.6), 8.0], ["ik_chair", ROOM + Vector3(0.2, 0, -1.3), 14.0], ["ik_rack", ROOM + Vector3(-4.6, 0, -2.4), 90.0], ["ik_cabinet", ROOM + Vector3(4.6, 0, -1.4), 270.0], ["ik_crate", ROOM + Vector3(4.2, 0, 3.6), 30.0], ["ik_sacks", ROOM + Vector3(-4.2, 0, 3.8), 120.0]])
	for i in 7:       # seven niches in a ring; six hold a blade and one holds nothing
		var t := TAU * (i + 0.5) / 7.0
		var p := ROOM + Vector3(sin(t) * 4.7, 0.0, cos(t) * 4.7)
		if i < 6 and absf(p.x - ROOM.x) < 4.3:
			k.sword_in_ground(self, p, rad_to_deg(t), 4.0)
	k.light(self, ROOM + Vector3(0.4, 2.2, -2.2), Color("#ffc27c"), 1.5, 9.0)
	k.light(self, ROOM + Vector3(0, 4.6, 2.4), Color("#8fb2e8"), 0.8, 9.0)
	k.inscription(self, ROOM + Vector3(0, 3.0, -5.3), 0.0, "ASK WHO IT IS FOR", Vector2(5.0, 0.8), 64)
	r.record(self, ROOM + Vector3(-1.9, 0, -4.0), "seventh_place", "stone", 0.0)
	r.record(self, ROOM + Vector3(3.0, 0, -3.6), "seventh_cup", "note", 0.0)
	r.interact(self, ROOM + Vector3(0.4, 0.0, -1.9), "Take", "a blank seal", func(gm):
		r.give("relic.blank_seal")
		gm.grant_xp(150, "The Seventh Place")
		gm.save_now(""), {"id": "seventh:seal", "consumed_flag": "seventh.seal_taken", "one_shot": true, "height": 1.3, "color": Color("#ffe0a0")})
	r.interact(self, ROOM + Vector3(0, 0, 3.4), "Stand on", "the worn stone", func(gm): _go(gm, k.seat(PLACE), PI), {"id": "seventh:up", "color": Color("#c9d2e6")})
	_lamp()

func _down(gm) -> void:
	if not GameState.has_flag("zone.seventh.entered"):
		gm.show_title_card("THE SEVENTH PLACE")
	_go(gm, ROOM + Vector3(0, 0, 3.0), 0.0)

func _go(gm, to: Vector3, yaw: float) -> void:
	gm.motion_lock = true
	gm.play_rumble()
	gm.fade_transition(func() -> void:
		gm._place_player(to + Vector3(0, 1.0, 0), yaw)
		gm.motion_lock = false
		gm._update_zone(1.0), 0.6)

func _lamp() -> void:
	var c: Vector3 = k.seat(Vector3(-14.0, 0.0, -62.0), -0.2) + Vector3(0.0, 13.0, 0.0)
	var p := c + Vector3(1.5, 0.0, -1.5)
	lamp = k.light(self, p + Vector3(0, 1.9, 0), Color("#ffd08a"), 0.0, 26.0)
	ray = preload("res://scripts/world/aetherion/aetherion_art.gd").beam(self, p + Vector3(0, 1.4, 0), p + Vector3(0, 70, 0), 0.4, 1.6, Color("#ffd9a0"), 0.5)
	r.interact(self, c + Vector3(0.4, 0.0, -0.2), "Unbar the shutters of", "the signal lamp", func(gm):
		GameState.set_flag(BEACON)
		gm.play_rumble()
		gm.show_title_card("THE ROAD CAN SEE US")
		gm.show_toast("The Sanctuary's light goes out along the old roads. Its waystones answer one another.", Color("#ffd9a0"), 6.0)
		gm.grant_xp(60, "The signal lamp")
		gm.save_now("")
		refresh(), {"id": "beacon:sanctuary", "consumed_flag": BEACON, "one_shot": true, "color": Color("#ffd27a")})
	refresh()

func refresh() -> void:
	var on := GameState.has_flag(BEACON)
	lamp.light_energy = 2.6 if on else 0.0
	ray.visible = on
