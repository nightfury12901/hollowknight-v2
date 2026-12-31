extends Node3D
## 5. The Hollow Roots: root-hollow undercrofts beneath the Warden Ridge (canon: stone vaults with
## roots as columns, wet stairs, standing copper-green water, light shafts through the root ceiling).
## Entered by a sinkhole on the Approach side; a root lift (shortcut, pinned from below) climbs to
## Hearthward. Main quest Beneath the Roots: find Wren and the waterworks map. Hidden: a cracked wall
## in the great vault hides a warden's alcove.

const Furnish := preload("res://scripts/world/vareth/vareth_interiors.gd")
const Interiors := preload("res://scripts/world/sanctuary/interiors.gd")
const Hero := preload("res://scripts/world/hero_set.gd")
const Interior := preload("res://scripts/world/interior_art.gd")
var r
var k
var g
var v

const PIT := Vector2(-247.0, -42.0)
const FL := -18.0
const VAULT := Vector3(-275.0, -18.0, -44.0)
const WREN_C := Vector3(-293.0, -18.0, -40.0)
const LIFT := Vector2(-293.0, -16.0)

var crack_wall: Node3D
var wren_node: Node3D
var map_pickup: Node3D
var lift_cage: Node3D
var lift_top_y := 0.0

func shape_terrain(t) -> void:
	# Sinkhole bowl, with a narrow shaft through its floor; the lift shaft beside Hearthward.
	t.flatten(PIT, 5.0, -3.0, 6.0)
	t.flatten(PIT, 1.4, FL - 3.0, 0.4)
	t.flatten(LIFT, 1.3, FL - 3.0, 0.4)

func build() -> void:
	r.add_zone("The Hollow Roots", Vector3(-306, -26, -60), Vector3(-240, -9, -10), "zone.vareth.hollow_roots")
	r.add_zone("The Hollow Roots / sinkhole", Vector3(-256, -10, -51), Vector3(-238, 8, -33), "vareth.hollow.sinkhole")
	v.clear(PIT, 10.0)
	_shaft()
	# Region pass 4: every room of the Hollow Roots gets root-split pilasters and round ribs.
	if v.has_region_piece("hall_pilaster"):
		k.room_hook = func(parent, c, size, gaps): v.dress_room(parent, c, size, gaps)
	_landing_and_corridor()
	_vault()
	_wren()
	_lift()
	k.room_hook = Callable()
	refresh()

func _slate() -> Material:
	return v.m("wet_stone")

func _shaft() -> void:
	var top_y := -3.0
	var c := Vector3(PIT.x, 0.0, PIT.y)
	# Stone lining of the shaft (hides the terrain cut), a lip of fallen paving round the top.
	for s in [[Vector3(0, 0, -2.0), Vector3(4.6, 0, 0.6)], [Vector3(0, 0, 2.0), Vector3(4.6, 0, 0.6)], [Vector3(-2.0, 0, 0), Vector3(0.6, 0, 4.6)], [Vector3(2.0, 0, 0), Vector3(0.6, 0, 4.6)]]:
		var off: Vector3 = s[0]
		var sz: Vector3 = s[1]
		# From the landing's ceiling up: carried down to its floor, the lining was a sealed tube.
		k.box(self, Vector3(sz.x, top_y - FL - 4.0, sz.z), c + off + Vector3(0, (top_y + FL) * 0.5 + 3.0, 0), _slate())
	for sx: float in [-1.0, 1.0]:      # paving over the edge of the opening cut in the ground
		k.box(self, Vector3(1.1, 0.9, 5.0), c + Vector3(sx * 2.8, top_y - 0.4, 0.0), v.m("civic"))
	for i in range(8):
		var a := TAU * float(i) / 8.0
		k.box(self, Vector3(1.6, 0.4, 1.0), c + Vector3(cos(a) * 3.4, top_y + 0.1, sin(a) * 3.4), v.m("civic"), true, Vector3(rand_from(i) * 10.0, -rad_to_deg(a), 0.0))
	v.root(self, "tangle", c + Vector3(-3.6, top_y, 0.8), 40.0, 1.3)
	v.root(self, "wall", c + Vector3(1.0, top_y - 1.0, -4.5), 0.0, 0.9)
	r.ladder(self, c + Vector3(0.0, FL, 1.3), c + Vector3(0.0, top_y, 1.3), Vector3(0, 0, -1), "the root ladder")
	_way_out()
	k.light(self, c + Vector3(0, FL + 3.0, 0), Color("#c8e0b0"), 0.8, 8.0)

## The bowl is too steep to walk out of: a scarred root lies up its east side, for whoever slips in.
func _way_out() -> void:
	var lo := Vector3(PIT.x + 4.7, 0.0, PIT.y)
	var hi := Vector3(PIT.x + 9.5, 0.0, PIT.y)
	lo.y = v.terrain.height_at(lo.x, lo.z)
	hi.y = v.terrain.height_at(hi.x, hi.z)
	var rise := hi - lo
	var vis: Node3D = v.root(self, "climb", lo + Vector3(0.1, -0.2, 0.0), 0.0, rise.length() / 6.0)
	if vis != null:
		vis.rotation.z = -atan2(rise.x, rise.y)
	var up := Vector3(0.0, 0.95, 0.0)
	var land := Vector3(hi.x + 0.8, v.terrain.height_at(hi.x + 0.8, hi.z) + 1.05, hi.z)
	var mid := lo.lerp(hi, 0.5) + Vector3(-0.5, 1.5, 0.0)
	var secs := 1.2 + rise.y * 0.18
	r.interact(self, lo, "Climb", "the sinkhole's scarred root", func(gm):
		gm.play_motion([lo + up, mid, land], secs))
	r.interact(self, hi, "Climb down", "the sinkhole's scarred root", func(gm):
		gm.play_motion([mid, lo + up], secs))

func rand_from(i: int) -> float:
	return fposmod(sin(float(i) * 12.9898) * 43758.5453, 1.0) - 0.5

func _landing_and_corridor() -> void:
	var c := Vector3(PIT.x, FL, PIT.y)
	k.room(self, c, Vector3(8.0, 5.0, 8.0), _slate(), v.m("paving"), [{"side": "w", "center": 0.0, "width": 3.4, "height": 3.6}], false)
	# Ceiling with the shaft opening.
	k.box(self, Vector3(10.0, 0.8, 3.0), c + Vector3(0, 5.4, -3.5), _slate())
	k.box(self, Vector3(10.0, 0.8, 3.0), c + Vector3(0, 5.4, 3.5), _slate())
	k.box(self, Vector3(3.0, 0.8, 4.0), c + Vector3(-3.5, 5.4, 0), _slate())
	k.box(self, Vector3(3.0, 0.8, 4.0), c + Vector3(3.5, 5.4, 0), _slate())
	# Corridor west to the great vault.
	var x0 := PIT.x - 5.0
	var x1 := VAULT.x + 10.5
	var len := x0 - x1
	var mid := (x0 + x1) * 0.5
	k.box(self, Vector3(len, 0.6, 3.6), Vector3(mid, FL - 0.3, PIT.y), v.m("paving"))
	if k.InteriorArt.on():
		k.InteriorArt.corridor(k, self, Vector3(x0, FL, PIT.y), Vector3(x1, FL, PIT.y), 3.6, 3.6, "vareth")
	k.box(self, Vector3(len, 0.8, 5.6), Vector3(mid, FL + 4.0, PIT.y), _slate())
	for side in [-1.0, 1.0]:
		k.box(self, Vector3(len, 4.0, 1.0), Vector3(mid, FL + 2.0, PIT.y + side * 2.3), _slate())
	for i in range(3):
		v.root(self, "tangle", Vector3(x0 - 3.0 - i * 4.0, FL + 3.6, PIT.y + (1.0 if i % 2 else -1.0)), i * 70.0, 0.6)
	k.light(self, Vector3(mid, FL + 3.0, PIT.y), Color("#b8d0a0"), 0.5, 8.0)
	r.record(self, Vector3(x0 - 2.0, FL, PIT.y - 1.6), "v_undercroft", "plaque", 0.0, "Read")

func _vault() -> void:
	var c := VAULT
	var gaps := [
		{"side": "e", "center": PIT.y - c.z, "width": 3.4, "height": 3.6},
		{"side": "w", "center": WREN_C.z - c.z, "width": 3.0, "height": 3.4},
		{"side": "s", "center": 4.0, "width": 2.4, "height": 3.0},
	]
	k.room(self, c, Vector3(20.0, 8.0, 16.0), _slate(), v.m("paving"), gaps, true, 1.0, _slate())
	# Roots as columns: the vault stands on them now.
	for p in [Vector2(-6, -4), Vector2(0, -4), Vector2(6, -4), Vector2(-6, 4), Vector2(0, 4), Vector2(6, 4)]:
		if Hero.on() and p == Vector2(0, -4):
			continue   # the heart root (hero.gd) carries the vault here
		var cp := c + Vector3(p.x, 0.0, p.y)
		var living: bool = k.InteriorArt.on()
		if living:
			k.InteriorArt.piece(self, "ik_column_v", cp, p.x * 31.0 + p.y * 9.0, Vector3(1.5, 5.35 / 6.0, 1.5), "vareth", true)
		else:
			v.root(self, "climb", cp, rand_from(int(p.x * 3.0 + p.y)) * 180.0, 1.35)
		k.cyl(self, 0.55, 0.85, 8.0, cp + Vector3(0, 4.0, 0), v.m("v_bark"), true, 8).visible = not living
		v.root(self, "tangle", cp + Vector3(0, 7.0, 0), 30.0, 1.0)
	if k.InteriorArt.on():
		Furnish.vault(k, self, c)
	# Standing copper-green water across the low half, broken stairs at the west end.
	if Hero.on():
		Interiors.water(self, c + Vector3(-2.0, 0.1, -5.2), Vector2(15.0, 5.0), Color("#0a2a20"), Color("#3f7d62"), 3.0)
		k.box(self, Vector3(15.6, 0.26, 0.5), c + Vector3(-2.0, 0.08, -2.55), Interior.mat("ik_dark", "vareth"), false)
	elif k.InteriorArt.on():
		Interiors.water(self, c + Vector3(-2.0, 0.12, -3.5), Vector2(15.0, 8.0), Color("#0a2a20"), Color("#4a9a78"), 3.0)
	else:
		v.water_plane(self, c + Vector3(-2.0, 0.12, -3.5), Vector2(15.0, 8.0), Vector2.ZERO, 0.0)
	# (Four of these once shared one spot and made a 1.2 m wall across the door to Wren.)
	k.box(self, Vector3(1.0, 0.24, 4.0), c + Vector3(-9.0, 0.1, 3.5), _slate())
	# Light shafts through the root ceiling (canon: navigate by light shafts).
	for lp in [Vector3(-4, 7.6, 2), Vector3(5, 7.6, -3)]:
		var sl := SpotLight3D.new()
		sl.position = c + lp
		sl.rotation_degrees.x = -90.0
		sl.light_color = Color("#e8f0c8")
		sl.light_energy = 3.0
		sl.spot_range = 12.0
		sl.spot_angle = 18.0
		sl.shadow_enabled = false
		add_child(sl)
		k.cyl(self, 0.9, 0.9, 0.2, c + lp + Vector3(0, 0.3, 0), v.m("v_pollen"), false, 10)
	k.light(self, c + Vector3(0, 5.0, 0), Color("#a8c8a0"), 0.7, 16.0)
	# Hidden alcove: the south doorway is bricked with cracked stones; pry them loose.
	var alc := c + Vector3(4.0, 0.0, 8.0 + 3.0)
	k.room(self, alc, Vector3(4.0, 3.4, 4.0), _slate(), v.m("paving"), [{"side": "n", "center": 0.0, "width": 2.4, "height": 3.0}], true)
	crack_wall = Node3D.new()
	add_child(crack_wall)
	for i in range(6):
		k.box(crack_wall, Vector3(0.78, 0.95, 0.9), c + Vector3(4.0 - 0.8 + float(i % 3) * 0.8, 0.5 + float(i / 3) * 1.0, 8.5), _slate(), true, Vector3(0, 0, rand_from(i) * 8.0))
	k.box(crack_wall, Vector3(2.4, 1.0, 0.9), c + Vector3(4.0, 2.5, 8.5), _slate())
	k.box(crack_wall, Vector3(0.06, 1.8, 0.94), c + Vector3(4.3, 1.2, 8.5), v.m("v_scar"), false, Vector3(0, 0, 18.0))
	r.interact(self, c + Vector3(4.0, 0.0, 7.0), "Pry loose", "the cracked stones", func(gm):
		GameState.set_flag("vareth.hollow.alcove_open")
		gm.play_rumble()
		gm.show_toast("The stones were only stacked. Behind them, a warden's alcove: copper plate on a peg, a sealed box.", Color("#e8dcc8"))
		refresh(), {"id": "v_hollow:crack", "consumed_flag": "vareth.hollow.alcove_open", "color": Color("#e8dcc8")})
	v.cache(self, alc + Vector3(0.0, 0.0, 0.8), 180.0, "v_hollow_alcove", {"material.root_resin": 3}, 70, "a warden's box")
	k.box(self, Vector3(0.7, 1.2, 0.1), alc + Vector3(-1.2, 1.4, 1.9), v.m("copper"), false)
	k.light(self, alc + Vector3(0, 2.4, 0), Color("#ffd8a0"), 0.5, 5.0)

func _wren() -> void:
	var c := WREN_C
	k.room(self, c, Vector3(8.0, 5.0, 10.0), _slate(), v.m("paving"), [
		{"side": "e", "center": 0.0, "width": 3.0, "height": 3.4},
		{"side": "w", "center": 0.0, "width": 2.0, "height": 2.8},
		{"side": "s", "center": 0.0, "width": 3.0, "height": 3.4}], true, 1.0, _slate())
	# Short link between the vault's west door and this room.
	k.box(self, Vector3(4.0, 0.6, 3.4), Vector3(VAULT.x - 12.0, FL - 0.3, c.z), v.m("paving"))
	k.box(self, Vector3(4.0, 0.8, 5.0), Vector3(VAULT.x - 12.0, FL + 3.8, c.z), _slate())
	for side in [-1.0, 1.0]:
		k.box(self, Vector3(4.0, 3.4, 1.0), Vector3(VAULT.x - 12.0, FL + 1.7, c.z + side * 2.0), _slate())
	if k.InteriorArt.on():
		Furnish.wren(k, self, c)
	wren_node = r.npc_figure(self, c + Vector3(1.6, 0.0, -2.5), 120.0, "wren")
	r.interact(wren_node, Vector3(0.0, 0.0, -1.2), "Talk to", "Wren Tallow", func(gm): gm.start_dialogue("wren"), {"id": "npc:wren_hollow", "radius": 2.8, "height": 2.2, "color": Color("#ffcf8a")})
	k.light(self, c + Vector3(1.0, 2.6, -2.0), Color("#ffb060"), 0.6, 6.0)
	# The map vault, behind Wren.
	var mv := c + Vector3(-6.0, 0.0, 0.0)
	k.room(self, mv, Vector3(4.0, 3.2, 4.0), _slate(), v.m("paving"), [{"side": "e", "center": 0.0, "width": 2.0, "height": 2.8}], true)
	k.box(self, Vector3(0.5, 2.6, 3.0), mv + Vector3(-1.6, 1.3, 0), v.m("timber_dark")).visible = not k.InteriorArt.on()
	if k.InteriorArt.on():
		k.InteriorArt.piece(self, "ik_rack", mv + Vector3(-1.85, 0.02, 0.0), -90.0, Vector3(1.1, 1.1, 0.8), "vareth", true)
	map_pickup = Node3D.new()
	map_pickup.position = mv + Vector3(-1.2, 1.8, 0.0)
	add_child(map_pickup)
	k.box(map_pickup, Vector3(0.06, 0.5, 0.7), Vector3.ZERO, v.m("copper"), false, Vector3(0, 0, 12.0))
	r.interact(self, mv + Vector3(-0.2, 0.0, 0.0), "Take", "the waterworks map", func(gm):
		r.give("key.v_waterworks_map")
		GameState.set_flag("vareth.hollow.map_taken")
		map_pickup.visible = false
		r.record(self, mv + Vector3(0.6, 0.0, 1.2), "v_wren_note", "note"), {"id": "v_hollow:map", "one_shot": true, "consumed_flag": "vareth.hollow.map_taken", "color": Color("#ffd8a0"),
			"height": 2.2})
	r.record(self, c + Vector3(2.6, 0.0, 3.2), "v_wren_note", "note")

func _lift() -> void:
	# The root lift: a cage of lashed timber on a copper chain, pinned at the bottom. Pull the pin
	# from below and it rides between the undercroft and the ground beside Hearthward (shortcut).
	var bottom := Vector3(LIFT.x, FL, LIFT.y)
	lift_top_y = v.terrain.height_at(LIFT.x + 2.6, LIFT.y)
	# Corridor from Wren's room north (+z) to the lift room.
	var z0 := WREN_C.z + 5.5
	var z1 := LIFT.y - 3.0
	var mid := (z0 + z1) * 0.5
	var len := z1 - z0
	k.box(self, Vector3(3.4, 0.6, len), Vector3(LIFT.x, FL - 0.3, mid), v.m("paving"))
	if k.InteriorArt.on():
		k.InteriorArt.corridor(k, self, Vector3(LIFT.x, FL, z0), Vector3(LIFT.x, FL, z1), 3.4, 3.4, "vareth")
	k.box(self, Vector3(5.4, 0.8, len), Vector3(LIFT.x, FL + 3.8, mid), _slate())
	for side in [-1.0, 1.0]:
		k.box(self, Vector3(1.0, 3.4, len), Vector3(LIFT.x + side * 2.2, FL + 1.7, mid), _slate())
	k.room(self, bottom, Vector3(6.0, 4.0, 6.0), _slate(), v.m("paving"), [{"side": "n", "center": 0.0, "width": 3.0, "height": 3.4}], false)
	# Shaft lining up to the surface.
	for s in [[Vector3(0, 0, -2.1), Vector3(4.8, 0, 0.6)], [Vector3(0, 0, 2.1), Vector3(4.8, 0, 0.6)], [Vector3(-2.1, 0, 0), Vector3(0.6, 0, 4.8)], [Vector3(2.1, 0, 0), Vector3(0.6, 0, 4.8)]]:
		var off: Vector3 = s[0]
		var sz: Vector3 = s[1]
		var h := lift_top_y - (FL + 4.0)
		k.box(self, Vector3(sz.x, h, sz.z), bottom + off + Vector3(0, 4.0 + h * 0.5, 0), _slate())
	for sx: float in [-1.0, 1.0]:      # paving over the edge of the opening cut in the ground
		k.box(self, Vector3(1.0, 1.0, 5.0), Vector3(LIFT.x + sx * 2.8, lift_top_y - 0.45, LIFT.y), v.m("civic"))
	# Head frame at the top.
	var top := Vector3(LIFT.x, lift_top_y, LIFT.y)
	for side in [-1.0, 1.0]:
		k.cyl(self, 0.18, 0.2, 4.0, top + Vector3(side * 2.4, 2.0, 0), v.m("timber_dark"), true, 6)
	k.box(self, Vector3(5.2, 0.4, 0.4), top + Vector3(0, 4.0, 0), v.m("timber_dark"))
	k.cyl(self, 0.5, 0.5, 0.4, top + Vector3(0, 4.0, 0), v.m("copper"), false, 12, Vector3(90, 0, 0))
	lift_cage = Node3D.new()
	add_child(lift_cage)
	k.box(lift_cage, Vector3(3.0, 0.2, 3.0), Vector3.ZERO, v.m("timber"), false)
	for cx in [-1.4, 1.4]:
		for cz in [-1.4, 1.4]:
			k.cyl(lift_cage, 0.06, 0.06, 2.4, Vector3(cx, 1.2, cz), v.m("timber_dark"), false, 5)
	k.box(lift_cage, Vector3(3.0, 0.12, 3.0), Vector3(0, 2.4, 0), v.m("timber_dark"), false)
	lift_cage.position = bottom
	r.interact(self, bottom + Vector3(2.2, 0.0, -1.4), "Pull", "the lift pin", func(gm):
		GameState.set_flag("vareth.lift.unlocked")
		gm.play_rumble()
		gm.show_toast("The pin slides out. Far above, a counterweight shifts; the cage is free to ride.", Color("#e8dcc8")), {"id": "v_hollow:lift_pin", "consumed_flag": "vareth.lift.unlocked", "color": Color("#ffd8a0")})
	r.interact(self, bottom + Vector3(0.0, 0.0, -1.6), "Ride up", "the root lift", func(gm):
		_ride(gm, true), {"id": "v_hollow:lift_up", "color": Color("#ffd8a0"),
			"condition": func() -> bool: return GameState.has_flag("vareth.lift.unlocked"), "blocked": "The cage is pinned to the floor. There is a pin by the wall."})
	r.interact(self, top + Vector3(0.0, 0.0, -2.8), "Ride down", "the root lift", func(gm):
		_ride(gm, false), {"id": "v_hollow:lift_down", "color": Color("#ffd8a0"),
			"condition": func() -> bool: return GameState.has_flag("vareth.lift.unlocked"), "blocked": "A lift shaft. The cage far below is pinned from underneath."})
	# A fence round the open shaft top so nobody walks in.
	for s in [[Vector3(0, 0, 2.6), 0.0], [Vector3(2.6, 0, 0), 90.0], [Vector3(-2.6, 0, 0), 90.0]]:
		var o: Vector3 = s[0]
		k.box(self, Vector3(5.2, 1.0, 0.2), top + o + Vector3(0, 0.5, 0), v.m("timber_dark"), true, Vector3(0, s[1], 0))
	k.collider(self, Vector3(4.6, 0.3, 4.6), top + Vector3(0, -0.15, 0))   # a grate over the shaft mouth

func _ride(gm, up: bool) -> void:
	var bottom := Vector3(LIFT.x, FL, LIFT.y)
	var top := Vector3(LIFT.x, lift_top_y, LIFT.y)
	var a := bottom if up else top
	var b := top if up else bottom
	v.tween_to(lift_cage, "position", b + Vector3(0, -0.1 if up else 0.0, 0), 3.0)
	gm.play_motion([a + Vector3(0, 1.0, 0), b + Vector3(0, 1.2, 0), b + Vector3(0, 1.0, -2.8 if up else 0.0)], 3.4, Callable(), [], Vector3(0, 0, -1))
	gm.play_rumble()

func refresh() -> void:
	if crack_wall != null:
		var open := GameState.has_flag("vareth.hollow.alcove_open")
		crack_wall.visible = not open
		for c in crack_wall.find_children("*", "CollisionShape3D", true, false):
			(c as CollisionShape3D).disabled = open
	if map_pickup != null:
		map_pickup.visible = not GameState.has_flag("vareth.hollow.map_taken")
	if wren_node != null:
		wren_node.visible = not GameState.has_flag("npc.nera.map_delivered")
	if lift_cage != null and GameState.has_flag("vareth.lift.unlocked") and g != null and is_instance_valid(g.player):
		lift_cage.position = Vector3(LIFT.x, lift_top_y if g.player.global_position.y > FL + 8.0 else FL, LIFT.y)

func tick(_delta: float) -> void:
	pass
