extends Node3D
## 6. The Overgrown Aqueduct: eleven monumental bays carrying the old regulator channel from the
## southern spring house, over the River of Returning, to the junction by Hearthward. From there a
## ground conduit runs west to the Rootbound Sanctum's water lock.
##
## PUZZLE 5 - The Overgrown Aqueduct. Three faults stop the water, met walking south along the dry
## channel (an elevated route): the diverter at the junction points east to Hearthward's cisterns
## and must be turned west; a corrupted root plug chokes the channel; a bay has fallen and its
## replacement trough hangs from a crane, braked. Fix all three, in any order, and the channel runs.

var r
var k
var g
var v

const Land := preload("res://scripts/world/region_landmarks.gd")
const AX := -350.0
const Z0 := 44.0
const BAYS := 11
const BAY := 12.0
const DECK_BASE := 5.0            # bay origin height: channel floor at +16.68, rails to +17.65
const BROKEN := 5                 # bay index that fell (z 104..116)
const PLUG_Z := 78.0
const OATH_Z := 128.0
const LADDER_Z := 95.0
const CONDUIT := [Vector2(-350.0, 40.0), Vector2(-356.0, 26.0), Vector2(-368.0, 24.0), Vector2(-392.0, 30.0), Vector2(-419.0, 30.0)]

var floor_y := 0.0
var diverter: Node3D
var plug: Node3D
var trough: Node3D
var chan_water_n: MeshInstance3D
var chan_water_s: MeshInstance3D
var conduit_water: Array = []
var kick_ladder: Node3D

func build() -> void:
	r.add_zone("The Overgrown Aqueduct", Vector3(-372, -20, 34), Vector3(-332, 60, 190), "zone.vareth.aqueduct")
	floor_y = DECK_BASE + 16.68
	r.add_zone("The Overgrown Aqueduct / channel", Vector3(AX - 3, floor_y - 1.5, Z0 - 6), Vector3(AX + 3, floor_y + 4, Z0 + BAY * BAYS + 10), "vareth.aqueduct.top")
	v.clear(Vector2(AX, 110.0), 0.0)
	for i in range(BAYS + 1):
		v.clear(Vector2(AX, Z0 + float(i) * BAY), 7.0)
	_bays()
	_tower()
	_diverter()
	_plug()
	_crane()
	_oath()
	_spring_house()
	_ladder_shortcut()
	_conduit()
	_wreck()
	refresh()

## Region pass 3: the fallen bay's wreckage on the ground east of the break (visual only).
func _wreck() -> void:
	if not v.has_region_piece("vr_aq_wreck"):
		return
	var zb := _bay_z(BROKEN)
	# The stagnant south channel seeps over the broken lip; when the water runs, the junction
	# tower's outlet pours into the west conduit.
	var lip := Vector3(AX, floor_y + 0.28, zb + BAY * 0.5 + 0.1)
	v.waterfall(self, lip, v.terrain.height_at(AX, zb + BAY * 0.5 - 1.0), 1.4, 180.0)
	var gy_t: float = v.terrain.height_at(AX, Z0 - 4.0)
	var sc := maxf(1.0, (floor_y - gy_t) / 17.0)
	var outlet := Vector3(AX - 3.6, floor_y - 17.0 * sc + 12.4 * sc, Z0 - 4.0)
	var fall: Node3D = v.waterfall(self, outlet, v.terrain.height_at(AX - 4.5, Z0 - 4.0), 1.2, -90.0)
	conduit_water.append(fall)
	if v.has_region_piece("vr_castellum"):
		var cx := AX - 5.2
		v.arch(self, "vr_castellum", Vector3(cx, v.terrain.height_at(cx, Z0 - 4.0) - 0.1, Z0 - 4.0), 0.0, 1.0, "")
	for q in [[1.0, -1.5, -90.0], [-0.5, 3.0, 110.0]]:
		var x: float = AX + float(q[0])
		var z: float = zb + float(q[1])
		v.arch(self, "vr_aq_wreck", Vector3(x, v.terrain.height_at(x, z), z), float(q[2]), 1.0, "")

func _bay_z(i: int) -> float:
	return Z0 + BAY * 0.5 + float(i) * BAY

func _bays() -> void:
	for i in range(BAYS):
		var z := _bay_z(i)
		v.arch(self, "aqueduct_broken" if i == BROKEN else "aqueduct_bay", Vector3(AX, DECK_BASE, z), 90.0, 1.0, "mesh")
		# Region pass 3: cutwaters on every pier, and carved spouts, keystones, vines and roots on
		# the standing bays (visual only; the channel and its colliders are unchanged).
		if v.has_region_piece("vr_aq_cutwater"):
			v.arch(self, "vr_aq_cutwater", Vector3(AX, DECK_BASE, z), 90.0, 1.0, "")
			if i == 0:
				v.arch(self, "vr_aq_cutwater", Vector3(AX, DECK_BASE, z), 270.0, 1.0, "")
			if i != BROKEN and v.has_region_piece("vr_aq_tier"):
				# Region pass 5: a second, lower arcade tier between the piers (visual only;
				# it springs above head height, so the ground under the bays stays open).
				v.arch(self, "vr_aq_tier", Vector3(AX, DECK_BASE, z), 90.0, 1.0, "")
			if i != BROKEN:
				v.arch(self, ["vr_aq_dress_a", "vr_aq_dress_b", "vr_aq_dress_c"][i % 3], Vector3(AX, DECK_BASE, z), 90.0 if i % 2 == 0 else 270.0, 1.0, "")
		# Pier footings down to the ground (over the river they stand in the water).
		for side in [-1.0, 1.0]:
			var pz: float = z + side * BAY * 0.5
			var gy: float = v.terrain.height_at(AX, pz)
			if gy < DECK_BASE:
				var h := DECK_BASE - gy + 0.6
				# Coursed footing with a stepped cap under the pier plinth; a plain core below it
				# where the ground falls further (the collider stays the simple box).
				var fh := 4.37
				if h > fh:
					k.box(self, Vector3(3.5, h - fh + 0.2, 2.5), Vector3(AX, gy + (h - fh + 0.2) * 0.5 - 0.6, pz), v.m("civic"), false)
				k.collider(self, Vector3(3.6, h, 2.6), Vector3(AX, gy + h * 0.5 - 0.6, pz))
				v.arch(self, "pier_footing", Vector3(AX, DECK_BASE - fh + 0.05, pz), 0.0, 1.0, "")
				v.foot_dress(Vector3(AX, gy, pz), Vector2(2.2, 3.4), 0.0, 7)
		# Ivy and roots climbing the piers; a few with trees growing out of the channel.
		if i % 3 == 1:
			v.root(self, "wall", Vector3(AX + 1.8, DECK_BASE, z - BAY * 0.5), 90.0, 1.1)
		if (i == 2 or i == 8) and not Land.on():   # crowns in the channel filled the camera
			v.add(v.TREES2 + "young.glb", v.xf_at(Vector3(AX - 0.6, floor_y - 0.2, z + 3.0), float(i), 0.7), 300.0)
	# Dry channel water (south of the break holds stagnant water; the rest fills when it runs).
	var zs := _bay_z(BROKEN) + BAY * 0.5
	var ze := _bay_z(BAYS - 1) + BAY * 0.5
	chan_water_s = v.water_plane(self, Vector3(AX, floor_y + 0.25, (zs + ze) * 0.5), Vector2(2.8, ze - zs), Vector2(0.0, -1.0), 0.0)
	var zn0 := Z0
	var zn1 := _bay_z(BROKEN) - BAY * 0.5
	chan_water_n = v.water_plane(self, Vector3(AX, floor_y + 0.3, (zn0 + zn1) * 0.5), Vector2(2.8, zn1 - zn0), Vector2(0.0, -1.0), 1.2)

func _tower() -> void:
	# Stair tower at the north junction: a stone stack with a ladder up the inner face.
	var gy: float = v.terrain.height_at(AX, Z0 - 4.0)
	var c := Vector3(AX, gy, Z0 - 4.0)
	var h := floor_y - gy
	var body: MeshInstance3D = k.box(self, Vector3(6.0, h, 6.0), c + Vector3(0, h * 0.5, 0), v.m("civic"))
	# Region pass 3: the carved tower body and the copper sluice pavilion over the diverter.
	# The box stays as the collider; the piece is sunk or stretched so its deck meets the channel.
	if v.has_region_piece("vr_junction_tower"):
		var tw: Node3D = v.arch(self, "vr_junction_tower", Vector3(AX, floor_y - 17.0 * maxf(1.0, h / 17.0), Z0 - 4.0), 0.0, 1.0, "")
		if tw != null:
			body.visible = false
			tw.scale = Vector3(1.0, maxf(1.0, h / 17.0), 1.0)
	k.box(self, Vector3(6.8, 0.6, 6.8), c + Vector3(0, h + 0.3, 0), v.m("slate"))
	# A sill over the gap between the tower's deck and the start of the channel, a step down.
	k.box(self, Vector3(3.0, 0.5, 1.3), Vector3(AX, floor_y + 0.02, Z0 - 0.15), v.m("slate"))
	r.ladder(self, c + Vector3(3.4, 0.0, 0.0), Vector3(AX + 2.6, floor_y + 0.6, Z0 - 4.0), Vector3(-1, 0, 0), "the junction tower")
	k.light(self, c + Vector3(0, h + 2.0, 0), Color("#ffd8a0"), 0.8, 10.0)
	# The way up must read from the Hearthward side: a lantern post at the ladder foot, a lit
	# lamp halfway up the face and a sign over it.
	var foot := Vector3(AX + 4.6, v.terrain.height_at(AX + 4.6, Z0 - 5.6), Z0 - 5.6)
	k.box(self, Vector3(0.22, 2.6, 0.22), foot + Vector3(0, 1.3, 0), v.m("timber_dark"))
	k.sphere(self, 0.22, foot + Vector3(0, 2.75, 0), k.m("glow_gold"))
	k.light(self, foot + Vector3(0, 2.8, 0), Color("#ffd8a0"), 1.4, 9.0)
	k.light(self, c + Vector3(3.6, h * 0.55, 0.0), Color("#ffd8a0"), 1.0, 8.0)
	k.sign_text(self, c + Vector3(3.4, 3.4, 0.0), 90.0, "JUNCTION TOWER  -  CHANNEL", 34, Color("#e8dcc8"))

func _diverter() -> void:
	# The junction: the channel splits east (to Hearthward's cisterns) and west (to the Sanctum).
	var p := Vector3(AX, floor_y + 0.6, Z0 - 4.0)
	diverter = Node3D.new()
	diverter.position = p
	add_child(diverter)
	k.box(diverter, Vector3(0.3, 1.0, 2.6), Vector3(0, 0, 0), v.m("copper"), false)
	k.cyl(diverter, 0.7, 0.7, 0.2, Vector3(0, 0.8, 0), v.m("copper"), false, 24)
	k.cyl(diverter, 0.2, 0.26, 0.16, Vector3(0, 0.96, 0), k.m("bronze"), false, 16)
	k.box(self, Vector3(3.0, 0.8, 0.5), p + Vector3(-3.0, -0.2, 0), v.m("slate"))
	k.box(self, Vector3(3.0, 0.8, 0.5), p + Vector3(3.0, -0.2, 0), v.m("slate"))
	k.sign_text(self, p + Vector3(-3.2, 0.6, 0.0), 0.0, "SANCTUM", 40, Color("#d8cdb4"))
	k.sign_text(self, p + Vector3(3.2, 0.6, 0.0), 0.0, "HEARTH", 40, Color("#d8cdb4"))
	r.interact(self, p + Vector3(0.0, -0.6, 1.4), "Turn", "the diverter", func(gm):
		var west := not GameState.has_flag("puzzle.v_aqueduct.diverter")
		GameState.set_flag("puzzle.v_aqueduct.diverter", west)
		v.tween_to(diverter, "rotation_degrees:y", -35.0 if west else 35.0, 0.8)
		gm.play_rumble()
		gm.show_toast("The diverter swings " + ("west, toward the Sanctum." if west else "east, toward Hearthward."), Color("#e8dcc8"))
		_check(gm), {"id": "v_aq:diverter", "color": Color("#ffd8a0"),
			"condition": func() -> bool: return not GameState.has_flag("puzzle.v_aqueduct.solved"), "blocked": "The water runs west to the Sanctum."})

func _plug() -> void:
	plug = Node3D.new()
	plug.position = Vector3(AX, floor_y, PLUG_Z)
	add_child(plug)
	v.root(plug, "tangle", Vector3.ZERO, 0.0, 1.4)
	v.root(plug, "wall", Vector3(0.0, 0.0, 1.0), 90.0, 0.6)
	k.sphere(plug, 0.6, Vector3(0.0, 1.0, 0.0), v.m("v_corrupt"))
	k.collider(plug, Vector3(3.0, 3.0, 2.0), Vector3(0, 1.5, 0))
	r.interact(self, Vector3(AX, floor_y, PLUG_Z - 2.2), "Cut", "the root plug", func(gm):
		GameState.set_flag("puzzle.v_aqueduct.roots_cut")
		gm.play_rumble()
		gm.show_toast("Varynth bites into black wood. The plug splits and slumps aside; the core inside it goes dark.", Color("#d8c8ff"))
		refresh()
		_check(gm), {"id": "v_aq:plug", "consumed_flag": "puzzle.v_aqueduct.roots_cut", "color": Color("#d8b0ff")})

func _crane() -> void:
	# The replacement trough hangs braked from a timber crane on the north pier of the fallen bay.
	var zc := _bay_z(BROKEN)
	var cz := zc - BAY * 0.5 - 1.0
	k.box(self, Vector3(0.6, 8.0, 0.6), Vector3(AX + 2.8, floor_y + 4.0, cz), v.m("timber_dark"))
	k.box(self, Vector3(0.5, 0.5, BAY + 2.0), Vector3(AX + 2.8, floor_y + 8.0, zc - 0.5), v.m("timber_dark"))
	trough = Node3D.new()
	trough.position = Vector3(AX, floor_y + 6.0, zc)
	add_child(trough)
	k.box(trough, Vector3(3.4, 0.4, BAY + 0.4), Vector3(0, -0.2, 0), v.m("slate"))
	for side in [-1.0, 1.0]:
		k.box(trough, Vector3(0.4, 1.0, BAY + 0.4), Vector3(side * 1.7, 0.5, 0), v.m("civic"))
	k.box(trough, Vector3(0.3, 0.3, BAY), Vector3(0.0, 2.6, 0.0), v.m("timber_dark"), false)      # spreader beam and its chains
	for zz in [-5.0, 0.0, 5.0]:
		for sx in [-1.0, 1.0]:
			k.cyl(trough, 0.05, 0.05, 2.35, Vector3(sx * 0.85, 1.8, zz), v.m("copper"), false, 5, Vector3(0.0, 0.0, sx * 45.0))
	for zz in [-5.0, 5.0]:
		k.cyl(trough, 0.04, 0.04, 2.0, Vector3(2.8, 1.0, zz), v.m("copper"), false, 5)
	v.lever(self, Vector3(AX + 1.0, floor_y, cz - 1.6), 180.0, "Release", "the crane brake", func(gm):
		GameState.set_flag("puzzle.v_aqueduct.trough")
		v.tween_to(trough, "position:y", floor_y, 3.0)
		gm.play_rumble()
		gm.show_toast("The brake lets go. Chain pays out and the trough sinks into the gap, settling on the piers with a grinding thump.", Color("#e8dcc8"), 5.0)
		_check(gm), {"id": "v_aq:crane", "consumed_flag": "puzzle.v_aqueduct.trough"})

func _oath() -> void:
	# The long relief on the channel wall over the river (main quest: The Overgrown Oath).
	for i in range(3):
		v.arch(self, "relief_panel", Vector3(AX - 1.85, floor_y - 0.2, OATH_Z - 4.4 + i * 4.4), 90.0, 0.6, "")
	r.interact(self, Vector3(AX, floor_y, OATH_Z), "Read", "the oath along the channel", func(gm):
		gm.show_record("v_overgrown_oath")
		GameState.set_flag("vareth.oath.read"), {"id": "v_aq:oath", "color": Color("#d8c8a8")})
	k.light(self, Vector3(AX, floor_y + 2.0, OATH_Z), Color("#ffe0b0"), 0.6, 8.0)

func _spring_house() -> void:
	# The source at the south end: a vaulted spring house, reached only along the channel.
	var z := Z0 + BAY * float(BAYS) + 4.0
	var c := Vector3(AX, floor_y, z)
	k.room(self, c, Vector3(7.0, 4.0, 6.0), v.m("civic"), v.m("slate"), [{"side": "n", "center": 0.0, "width": 3.0, "height": 3.2}], true, 0.8, v.m("slate"))
	var gy: float = v.terrain.height_at(AX, z)
	if gy < floor_y:
		k.box(self, Vector3(8.6, floor_y - gy, 7.6), Vector3(AX, (floor_y + gy) * 0.5 - 0.3, z), v.m("civic"))
	v.water_plane(self, c + Vector3(0, 0.3, 1.2), Vector2(5.0, 3.0), Vector2.ZERO, 0.0)
	v.cache(self, c + Vector3(-2.2, 0.0, -1.6), 90.0, "v_spring_house", {"material.root_resin": 3, "consumable.ember_draught": 1}, 80, "the waterkeepers' box")
	v.arch(self, "crown_sigil", c + Vector3(0, 2.6, 2.6), 0.0, 0.7, "")
	k.light(self, c + Vector3(0, 3.0, 0), Color("#a8e0ff"), 0.7, 8.0)

func _ladder_shortcut() -> void:
	# From the channel a maintenance ladder can be kicked down to the river terraces (shortcut).
	var gy: float = v.terrain.height_at(AX + 3.0, LADDER_Z)
	kick_ladder = Node3D.new()
	add_child(kick_ladder)
	r.ladder(kick_ladder, Vector3(AX + 2.4, gy, LADDER_Z), Vector3(AX + 1.9, floor_y + 0.6, LADDER_Z), Vector3(-1, 0, 0), "the maintenance ladder")
	v.gate_interactables(kick_ladder, "vareth.aqueduct.ladder", "A ladder bracket, empty. The ladder is folded up on the channel wall above.")
	r.interact(self, Vector3(AX + 0.6, floor_y, LADDER_Z), "Kick down", "the maintenance ladder", func(gm):
		GameState.set_flag("vareth.aqueduct.ladder")
		gm.show_toast("The ladder unfolds down the pier to the terraces. A quick way up from the river.", Color("#e8dcc8"))
		refresh(), {"id": "v_aq:ladder", "consumed_flag": "vareth.aqueduct.ladder", "color": Color("#ffd8a0")})

func _conduit() -> void:
	# Spillway down from the junction, then a ground conduit west to the Sanctum water lock.
	for i in range(CONDUIT.size() - 1):
		var a: Vector2 = CONDUIT[i]
		var b: Vector2 = CONDUIT[i + 1]
		var n := int(a.distance_to(b) / 4.0) + 1
		for j in range(n):
			var t := (float(j) + 0.5) / float(n)
			var p := a.lerp(b, t)
			var gy: float = v.terrain.height_at(p.x, p.y)
			var yaw := rad_to_deg(atan2(-(b.y - a.y), b.x - a.x))
			var seg_len := a.distance_to(b) / float(n) + 0.1
			k.box(self, Vector3(seg_len, 0.3, 1.6), Vector3(p.x, gy + 0.05, p.y), v.m("slate"), false, Vector3(0, yaw, 0))
			for side in [-1.0, 1.0]:
				var off: Vector2 = Vector2(-(b.y - a.y), b.x - a.x).normalized() * 0.85 * side
				k.box(self, Vector3(seg_len, 0.55, 0.3), Vector3(p.x + off.x, gy + 0.25, p.y + off.y), v.m("civic"), false, Vector3(0, yaw, 0))
			var w = v.water_plane(self, Vector3(p.x, gy + 0.32, p.y), Vector2(seg_len, 1.3), Vector2(1.0, 0.0), 1.0, yaw)
			conduit_water.append(w)

func _check(gm) -> void:
	if GameState.has_flag("puzzle.v_aqueduct.solved"):
		return
	if GameState.has_flag("puzzle.v_aqueduct.diverter") and GameState.has_flag("puzzle.v_aqueduct.roots_cut") and GameState.has_flag("puzzle.v_aqueduct.trough"):
		GameState.set_flag("puzzle.v_aqueduct.solved")
		gm.show_title_card("THE AQUEDUCT RUNS")
		gm.show_toast("Water comes down the channel from the south, over the trough, past the cut roots, and turns west at the junction. Far off, something heavy lifts.", Color("#a8e0ff"), 6.0)
		gm.play_rumble()
		if gm.has_method("grant_xp"):
			gm.grant_xp(100, "The Overgrown Aqueduct")
		refresh()
		gm.save_now("")

func refresh() -> void:
	var solved := GameState.has_flag("puzzle.v_aqueduct.solved")
	if plug != null:
		var cut := GameState.has_flag("puzzle.v_aqueduct.roots_cut")
		plug.visible = not cut
		for c in plug.find_children("*", "CollisionShape3D", true, false):
			(c as CollisionShape3D).disabled = cut
	if trough != null and GameState.has_flag("puzzle.v_aqueduct.trough"):
		trough.position.y = floor_y
	if diverter != null:
		diverter.rotation_degrees.y = -35.0 if GameState.has_flag("puzzle.v_aqueduct.diverter") else 35.0
	if chan_water_n != null:
		chan_water_n.visible = solved
	for w in conduit_water:
		(w as Node3D).visible = solved
	if kick_ladder != null:
		kick_ladder.visible = GameState.has_flag("vareth.aqueduct.ladder")

func tick(_delta: float) -> void:
	pass
