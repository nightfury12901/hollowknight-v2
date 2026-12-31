extends Node3D
## 9-10. The Rootbound Sanctum (dungeon, 8 sections) and the Heartwood Basin (boss arena).
##  S1 Water-lock hall    - the door lifts on aqueduct water (Overgrown Aqueduct solved).
##  S2 Root-choked gallery - root husk ambush.
##  S3 Seal chamber        - PUZZLE 4, the Three Living Seals: three geared discs, each turn also
##                           turns the next (A->B, B->C, C->A); every pointer must face its living
##                           root, which pulses in the wall.
##  S4 Moth-hive descent   - stair down through spore moths.
##  S5 Forgotten Archives  - waterworks ledger; rest stone.
##  S6 Root-bridge chasm   - root spans sag and drop a moment after you step on them; keep moving.
##  S7 Heartwood shaft     - PUZZLE 6, Heartwood Alignment: three lens rings in a shaft of light;
##                           ring 1 also turns ring 2 back, ring 2 also turns ring 3; the beam
##                           reaches as far as the lenses line up. Whole light opens the living door.
##                           A rest stone by the living door keeps boss retries short.
##  S8 Heartwood Basin     - the Rootbound Monarch (monarch_boss.gd) among buttress roots, the great
##                           trunk it climbs in phase 2 and the root network to its growth node.

var r
var k
var g
var v

const Hero := preload("res://scripts/world/hero_set.gd")
const Furnish := preload("res://scripts/world/vareth/vareth_interiors.gd")
const CUT_END := -440.0
const S1 := Vector3(-450.0, -4.0, 30.0)
const S3 := Vector3(-452.0, -4.0, 0.0)
const S5 := Vector3(-422.0, -12.0, -3.0)
const S6 := Vector3(-408.0, -12.0, -3.0)
const S7 := Vector3(-406.0, -24.0, -34.0)
const BASIN := Vector3(-440.0, -24.0, -40.0)
const EXIT := Vector3(-414.4, -24.0, -35.5)
const TRUNK := Vector3(-440.0, -24.0, -61.0)
const NODE := Vector3(-438.5, -16.6, -57.2)

var lock_water: MeshInstance3D
var seal_discs: Array = []
var seal_steps := [0, 0, 0]
var seal_lines: Array = []             # per seal: the lit inlays shown while it faces its root
var regulator: Array = []              # the Growth regulator's turning wheels
const SEAL_START := [4, 2, 4]          # sixths; target 0 for all (solvable: A x2, B x2 -> see doc)
var seal_roots: Array = []
var rings: Array = []
var ring_steps := [0, 0, 0]
const RING_START := [1, 3, 2]          # quarters; target 0 for all
var beam: MeshInstance3D
var bridge_spans: Array = []           # [node, rest_y, state(0 ok,1 sagging,2 fallen), t]
var arena_exit_roots: Node3D
var _seal_pulse := 0.0
var _lock_started := false

func shape_terrain(t) -> void:
	# Extend the Sanctum cut to a cliff foot at x -440 (the water-lock face).
	for x in [-424.0, -428.0, -432.0, -436.0]:
		t.flatten(Vector2(x, 30.0), 4.2, -4.0, 3.0)
	# Open the basin wall at the Heartwood exit and the lift shaft at the rim.
	t.flatten(Vector2(EXIT.x - 1.0, EXIT.z - 0.4), 2.6, -24.0, 1.0)

func build() -> void:
	r.add_zone("The Rootbound Sanctum", Vector3(-460, -10, -12), Vector3(-440, 6, 40), "zone.vareth.sanctum")
	r.add_zone("The Forgotten Archives", Vector3(-430, -16, -10), Vector3(-398, -4, 4), "zone.vareth.archives")
	r.add_zone("The Heartwood Descent", Vector3(-414, -28, -42), Vector3(-398, -6, -6), "vareth.sanctum.descent")
	r.add_zone("The Heartwood Basin", Vector3(-466, -30, -66), Vector3(-414, 10, -14), "zone.vareth.basin")
	v.clear(Vector2(-428.0, 30.0), 12.0)
	# Keep forest buttress roots out of the shallow halls under the surface (S1, gallery, S3).
	for cp in [Vector2(S1.x, S1.z), Vector2(S3.x, S3.z), Vector2(S3.x, (S1.z + S3.z) * 0.5), Vector2(S1.x + 9.0, S1.z)]:
		v.clear(cp, 11.0)
	_water_lock()
	_gallery()
	_seal_chamber()
	_descent()
	_archives()
	_chasm()
	_heartwood()
	_arena()
	v.forest(Vector2(-470, -10), Vector2(-400, 90), 12.0, {"broadleaf_mid_a": 2, "dead_blackened": 2, "broadleaf_giant_b": 1})
	v.forest(Vector2(-470, -100), Vector2(-398, -70), 12.0, {"dead_blackened": 3, "broadleaf_mid_b": 1})
	refresh()
	GameState.flag_changed.connect(_on_flag)

func _ws() -> Material:
	return v.m("wet_stone")

# ------------------------------------------------------------------------------- S1 water lock --
func _water_lock() -> void:
	var door_x := CUT_END - 3.0
	v.arch(self, "door_frame", Vector3(door_x, S1.y, S1.z), 90.0, 1.0, "mesh")
	# Mass over the doorway so the cliff face reads as built into.
	var mass: MeshInstance3D = k.box(self, Vector3(4.0, 14.0, 16.0), Vector3(door_x - 1.0, S1.y + 16.0, S1.z), _ws())
	if v.VarethArt.has("vk_temple"):
		mass.visible = false   # the Rootbound tower (landmarks.gd) stands over the door
	else:
		v.wall_run(self, mass, Vector3(door_x - 1.0, S1.y + 9.0, S1.z - 8.0), Vector3(door_x - 1.0, S1.y + 9.0, S1.z + 8.0), 14.0, Vector3(1, 0, 0))
	# The front itself: jambs, lintel and the wall above, filling the opening cut in the hill.
	var front: Material = load("res://scripts/world/interior_art.gd").mat("ik_stone", "vareth")
	for s: float in [-1.0, 1.0]:
		k.box(self, Vector3(2.8, 9.6, 2.4), Vector3(door_x + 1.7, S1.y + 4.3, S1.z + s * 3.35), front)
		k.box(self, Vector3(3.2, 0.7, 2.7), Vector3(door_x + 1.8, S1.y + 0.2, S1.z + s * 3.45), front)
		k.box(self, Vector3(3.1, 0.45, 2.6), Vector3(door_x + 1.8, S1.y + 6.2, S1.z + s * 3.4), front, false)
	k.box(self, Vector3(2.8, 3.1, 4.4), Vector3(door_x + 1.7, S1.y + 7.55, S1.z), front)
	k.box(self, Vector3(3.4, 0.6, 9.4), Vector3(door_x + 1.9, S1.y + 9.3, S1.z), front, false)
	k.box(self, Vector3(4.4, 13.0, 9.6), Vector3(door_x + 0.6, S1.y + 15.6, S1.z), front)
	r.door(self, "v_sanctum", Vector3(door_x, S1.y, S1.z), 90.0, Vector3(4.2, 6.0, 0.6), v.m("copper"), v.m("slate"), "lift")
	# The float channel in the sill: dry until the aqueduct runs.
	k.box(self, Vector3(3.0, 0.5, 6.0), Vector3(door_x + 2.5, S1.y - 0.2, S1.z), v.m("slate"))
	lock_water = v.water_plane(self, Vector3(door_x + 2.5, S1.y - 0.3, S1.z), Vector2(2.6, 5.6), Vector2(0, 1), 0.8)
	r.record(self, Vector3(door_x + 4.3, S1.y, S1.z + 3.5), "v_sanctum_hall", "plaque", -90.0, "Read")
	k.light(self, Vector3(door_x + 4.0, S1.y + 4.0, S1.z), Color("#a8e0ff"), 0.6, 10.0)
	# Hall.
	var g1 := [{"side": "e", "center": 0.0, "width": 4.2, "height": 6.0},
		{"side": "n", "center": S3.x - S1.x, "width": 3.6, "height": 4.0}]
	k.room(self, S1, Vector3(12.0, 7.0, 10.0), _ws(), v.m("paving"), g1, true, 1.0, _ws())
	_dress(S1, Vector3(12.0, 7.0, 10.0), g1, true, Color("#7fd8c0"), ["s"], [Vector2(-4.8, -3.8), Vector2(4.8, 3.8)])
	# The door sill: the hall slab stopped a metre short of it, over nothing.
	k.box(self, Vector3(1.6, 0.6, 6.0), Vector3(door_x + 0.6, S1.y - 0.3, S1.z), v.m("slate"))
	for p in [Vector2(3, -3), Vector2(-3, 3), Vector2(3, 3)]:      # the north-west bay is the way on
		if k.InteriorArt.on():
			k.InteriorArt.piece(self, "ik_column_v", S1 + Vector3(p.x, 0.0, p.y), p.x * 20.0, Vector3(1.0, 1.0, 1.0), "vareth", true)
			k.collider(self, Vector3(1.0, 6.0, 1.0), S1 + Vector3(p.x, 3.0, p.y))
		else:
			v.arch(self, "column_capital", S1 + Vector3(p.x, 0.0, p.y), 0.0, 1.0, "box")
	if k.InteriorArt.on():
		Furnish.lock_hall(k, self, S1)
	k.statue(self, S1 + Vector3(-4.6, 0.0, 0.0), 90.0, "crossed", load("res://scripts/world/interior_art.gd").mat("ik_stone", "vareth"), 1.1)
	k.light(self, S1 + Vector3(0, 5.0, 0), Color("#a8c8a0"), 0.9, 14.0)

## Lines a room with the v2 dungeon kit: pilasters along every wall (clear of doorways), a carved
## frieze high on uninterrupted walls, transverse ribs under the vault, warden niches on the named
## walls, braziers at the given corners (their light gives each room its own colour), and roots
## pouring through a crack in the vault. Visual only: no colliders, so routes are unchanged.
func _dress(c: Vector3, size: Vector3, gaps: Array, ribs: bool, tint: Color, niches: Array, braziers: Array) -> void:
	if k.InteriorArt.on():   # kit.room() already lined the walls and vault
		for b in braziers:
			v.arch(self, "brazier", c + Vector3(b.x, 0.0, b.y), 0.0, 1.0, "")
			k.light(self, c + Vector3(b.x, 1.8, b.y), tint, 1.1, 8.0)
		return
	var hx := size.x * 0.5
	var hz := size.z * 0.5
	var walls := {"n": [hz, size.x, 180.0], "s": [hz, size.x, 0.0], "w": [hx, size.z, -90.0], "e": [hx, size.z, 90.0]}
	var ps := size.y / 8.0
	for side in walls:
		var info: Array = walls[side]
		var length: float = info[1]
		var n := maxi(2, int(length / 3.6) + 1)
		for i in range(n):
			var t := -length * 0.5 + 0.7 + (length - 1.4) * float(i) / float(n - 1)
			if _in_gap(gaps, side, t, 1.1, 0.0):
				continue
			v.arch(self, "hall_pilaster", c + _wall_point(side, t, info[0]), float(info[2]), ps, "")
		if size.y >= 6.5 and length >= 7.0 and not _in_gap(gaps, side, 0.0, 3.2, size.y - 1.6):
			v.arch(self, "frieze", c + _wall_point(side, 0.0, info[0]) + Vector3(0.0, size.y - 1.0, 0.0), float(info[2]), 1.0, "")
	if ribs:
		var along_x := size.x >= size.z
		var span := size.z if along_x else size.x
		var L := size.x if along_x else size.z
		var rs := span / 10.0
		var spring := size.y - 5.3 * rs
		if spring > 0.3:
			for t in [-L * 0.5 + 0.8, 0.0, L * 0.5 - 0.8]:
				var foot_sides := ["n", "s"] if along_x else ["w", "e"]
				if _in_gap(gaps, foot_sides[0], t, 0.8, spring) or _in_gap(gaps, foot_sides[1], t, 0.8, spring):
					continue
				var pos := c + (Vector3(t, spring, 0.0) if along_x else Vector3(0.0, spring, t))
				v.arch(self, "rib_arch", pos, 90.0 if along_x else 0.0, rs, "")
	for side in niches:
		v.arch(self, "wall_niche", c + _wall_point(String(side), 0.0, walls[side][0]), float(walls[side][2]), 1.0, "")
	for b in braziers:
		var bp: Vector2 = b
		v.arch(self, "brazier", c + Vector3(bp.x, 0.0, bp.y), 0.0, 1.0, "")
		k.light(self, c + Vector3(bp.x, 1.8, bp.y), tint, 0.9, 9.0)
	if ribs and size.y >= 7.0:
		v.arch(self, "root_curtain", c + Vector3(-hx * 0.45, size.y, hz * 0.35), 30.0, size.y / 8.0, "")

func _wall_point(side: String, t: float, half: float) -> Vector3:
	match side:
		"n": return Vector3(t, 0.0, -half)
		"s": return Vector3(t, 0.0, half)
		"w": return Vector3(-half, 0.0, t)
	return Vector3(half, 0.0, t)

## True when position t along a wall is within pad of a doorway that rises above min_h.
func _in_gap(gaps: Array, side: String, t: float, pad: float, min_h: float) -> bool:
	for gd in gaps:
		if String(gd["side"]) == side and absf(float(gd["center"]) - t) < float(gd["width"]) * 0.5 + pad and float(gd["height"]) > min_h:
			return true
	return false

func _corridor(a: Vector3, b: Vector3, w: float = 3.6, h: float = 4.0) -> void:
	# Straight corridor between two floor points (stairs when they differ in height).
	var d := b - a
	var flat := Vector3(d.x, 0.0, d.z)
	var length := flat.length()
	var yaw := rad_to_deg(atan2(-flat.z, flat.x))
	var mid := (a + b) * 0.5
	if absf(d.y) > 0.2:
		k.stairs(self, a, b, w, v.m("paving"))
	else:
		k.box(self, Vector3(length, 0.6, w), mid + Vector3(0, -0.3, 0), v.m("paving"), true, Vector3(0, yaw, 0))
	if k.InteriorArt.on():
		k.InteriorArt.corridor(k, self, a, b, w, h, "vareth")
	var top := maxf(a.y, b.y) + h
	k.box(self, Vector3(length + 1.0, 0.8, w + 2.0), Vector3(mid.x, top + 0.4, mid.z), _ws(), true, Vector3(0, yaw, 0))
	var right := Vector3(-flat.z, 0.0, flat.x).normalized()
	for side in [-1.0, 1.0]:
		var wall_h := top - minf(a.y, b.y) + 0.4
		k.box(self, Vector3(length + 1.0, wall_h, 1.0), Vector3(mid.x, minf(a.y, b.y) - 0.4 + wall_h * 0.5, mid.z) + right * (w * 0.5 + 0.5) * side, _ws(), true, Vector3(0, yaw, 0))

# ------------------------------------------------------------------------------- S2 gallery ------
func _gallery() -> void:
	var a := Vector3(S1.x - 2.0, S1.y, S1.z - 6.0)
	var b := Vector3(S3.x, S3.y, S3.z + 7.5)
	# From the hall's north arch straight down to the seals. (An older link ran out of a west door
	# into open air and left this gallery walled off from the hall.)
	_corridor(Vector3(S3.x, S1.y, S1.z - 6.0), b)
	for i in range(5):
		var z := S1.z - 5.0 - i * 4.0
		v.root(self, "tangle", Vector3(S3.x + (1.2 if i % 2 else -1.2), S1.y + 3.6, z), i * 60.0, 0.8)
		if not k.InteriorArt.on():
			v.root(self, "climb", Vector3(S3.x + (1.6 if i % 2 == 0 else -1.6), S1.y, z + 1.0), i * 40.0, 0.7)
	k.light(self, Vector3(S3.x, S1.y + 3.0, S1.z - 12.0), Color("#a8c8a0"), 0.5, 9.0)

# ------------------------------------------------------------------------------- S3 seals --------
func _seal_chamber() -> void:
	var g3 := [{"side": "s", "center": 0.0, "width": 3.6, "height": 4.0},
		{"side": "e", "center": -3.0, "width": 3.6, "height": 4.0}]
	k.room(self, S3, Vector3(16.0, 8.0, 14.0), _ws(), v.m("paving"), g3, true, 1.0, _ws())
	_dress(S3, Vector3(16.0, 8.0, 14.0), g3, true, Color("#d8e08a"), ["n"], [Vector2(-6.6, 5.6), Vector2(6.6, 5.6)])
	r.door(self, "v_seals", Vector3(S3.x + 8.5, S3.y, S3.z - 3.0), 90.0, Vector3(3.6, 4.0, 0.5), v.m("slate"), v.m("copper"), "sink")
	r.record(self, S3 + Vector3(0.0, 0.0, 5.6), "v_seals", "plaque", 180.0, "Read")
	var spots := [Vector3(-4.0, 0.0, -1.0), Vector3(0.0, 0.0, -3.4), Vector3(4.0, 0.0, -1.0)]
	# Living roots in the walls: each seal's root, at the angle its pointer must face.
	var root_dirs := [Vector3(-1, 0, -0.4), Vector3(0, 0, -1), Vector3(1, 0, 0.45)]
	for i in range(3):
		var sp: Vector3 = S3 + spots[i]
		v.arch(self, "seal_plinth", sp, 0.0, 1.0, "box")
		if Hero.on():
			Hero.seal_mount(k, self, i, sp)
		var disc = v.arch(self, "seal_disc", sp + Vector3(0, 1.62, 0), 0.0, 1.0, "")
		seal_discs.append(disc)
		var rd: Vector3 = (root_dirs[i] as Vector3).normalized()
		var wall_p := S3 + Vector3(rd.x * 7.4, 0.0, rd.z * 6.4)
		var rh := Node3D.new()
		rh.position = wall_p
		add_child(rh)
		var behind_dial: bool = i == 1 and k.InteriorArt.on()   # the regulator hangs there
		if not behind_dial:
			v.root(rh, "climb", Vector3.ZERO, rad_to_deg(atan2(rd.x, rd.z)), 1.3)
		var glow := MeshInstance3D.new()
		var cm := CapsuleMesh.new()
		cm.radius = 0.09 if k.InteriorArt.on() else 0.16
		glow.visible = not behind_dial
		cm.height = 6.0
		glow.mesh = cm
		glow.material_override = v.m("v_pollen").duplicate()
		glow.position = Vector3(0, 3.0, 0)
		rh.add_child(glow)
		seal_roots.append(glow)
		if k.InteriorArt.on():
			seal_lines.append(Furnish.seal_channel(k, self, sp, wall_p, S3 + Vector3(0.0, 0.0, -6.4)))
		var idx := i
		r.interact(self, sp + Vector3(0.0, 0.0, 2.0), "Turn", "the " + ["west", "middle", "east"][i] + " seal", func(gm):
			_turn_seal(idx, gm), {"id": "v_seal:" + str(i + 1), "color": Color("#ffd8a0"),
				"condition": func() -> bool: return not GameState.has_flag("puzzle.v_seals.solved"), "blocked": "The seals face their roots."})
	if k.InteriorArt.on():
		regulator = Furnish.regulator(k, self, S3)
		if Hero.on():
			Hero.seal_wall(k, self, S3)
	# The disc pointers start in their scrambled positions.
	for i in range(3):
		seal_steps[i] = SEAL_START[i]
	k.light(self, S3 + Vector3(0, 6.0, 0), Color("#c8e0a0"), 0.9, 16.0)

func _seal_target_yaw(i: int) -> float:
	var dirs := [Vector3(-1, 0, -0.4), Vector3(0, 0, -1), Vector3(1, 0, 0.45)]
	var d: Vector3 = dirs[i]
	# The disc pointer is local +Y in Blender = Godot -Z; yaw that turns -Z toward d.
	return rad_to_deg(atan2(-d.x, -d.z))

func _apply_seals(animate: bool) -> void:
	for i in range(3):
		var disc: Node3D = seal_discs[i]
		if disc == null:
			continue
		var yaw := _seal_target_yaw(i) + float(int(_seal_state(i))) * 60.0
		if i < seal_lines.size():   # a seal that faces its root feeds its channel
			for n in seal_lines[i]:
				(n as Node3D).visible = _seal_state(i) == 0
		if animate:
			v.tween_to(disc, "rotation_degrees:y", yaw, 0.7)
		else:
			disc.rotation_degrees.y = yaw

func _seal_state(i: int) -> int:
	return int(GameState.get_flag("puzzle.v_seals.d" + str(i + 1), SEAL_START[i]))

func _turn_seal(i: int, gm) -> void:
	var j := (i + 1) % 3
	GameState.set_flag("puzzle.v_seals.d" + str(i + 1), (_seal_state(i) + 1) % 6)
	GameState.set_flag("puzzle.v_seals.d" + str(j + 1), (_seal_state(j) + 1) % 6)
	_apply_seals(true)
	gm.play_rumble()
	if _seal_state(0) == 0 and _seal_state(1) == 0 and _seal_state(2) == 0:
		GameState.set_flag("puzzle.v_seals.solved")
		GameState.set_flag("door.v_seals.open")
		gm.show_title_card("THE THREE LIVING SEALS")
		gm.show_toast("All three pointers face their roots. The roots brighten together, and the east door sinks into the floor.", Color("#e8f0c8"), 5.0)
		if gm.has_method("grant_xp"):
			gm.grant_xp(100, "Three Living Seals")
		gm.save_now("")

# ------------------------------------------------------------------------------- S4 descent ------
func _descent() -> void:
	var a := Vector3(S3.x + 9.0, S3.y, S3.z - 3.0)
	var b := Vector3(S5.x - 6.0, S5.y, S5.z)
	_corridor(a + Vector3(1.5, 0, 0), b, 4.0, 5.0)
	# Landing under the seal door, between the chamber's slab and the first stair.
	k.box(self, Vector3(2.4, 0.6, 6.0), a + Vector3(0.6, -0.3, 0.0), v.m("paving"))
	# Moth hive: pale sacs on the walls and ceiling.
	for i in range(6):
		var t := float(i) / 5.0
		var p := a.lerp(b, t) + Vector3(0, 3.2 + (a.y - b.y) * (1.0 - t) * 0.0, (1.4 if i % 2 else -1.4))
		var knot := MeshInstance3D.new()
		var card := QuadMesh.new()
		card.size = Vector2(1.7, 1.7)
		knot.mesh = card
		var pm := ShaderMaterial.new()
		pm.shader = load("res://assets/shaders/pollen.gdshader")
		pm.set_shader_parameter("seed", t * 7.0)
		knot.material_override = pm
		knot.position = p
		knot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(knot)
	k.light(self, (a + b) * 0.5 + Vector3(0, 2.5, 0), Color("#d8f0a0"), 0.6, 10.0)

# ------------------------------------------------------------------------------- S5 archives -----
func _archives() -> void:
	var g5 := [{"side": "w", "center": 0.0, "width": 4.0, "height": 4.2},
		{"side": "e", "center": 0.0, "width": 3.6, "height": 3.6}]
	k.room(self, S5, Vector3(10.0, 5.0, 10.0), _ws(), v.m("paving"), g5, true, 1.0, _ws())
	_dress(S5, Vector3(10.0, 5.0, 10.0), g5, false, Color("#ffc070"), [], [])
	var shelves := not OS.get_cmdline_user_args().has("--no-region-kit")
	for zz in [-3.6, 3.6]:
		var sb: MeshInstance3D = k.box(self, Vector3(7.0, 3.6, 0.8), S5 + Vector3(0, 1.8, zz), v.m("timber_dark"))
		if shelves:
			# Region pass 5: real shelving, framed and filled, in place of the solid block.
			sb.visible = false
			k.bookcase(self, S5.x - 3.5, S5.x + 3.5, S5.z + zz, S5.y, 3.6, 0.8, 31 + int(zz))
		for i in range(6):
			k.box(self, Vector3(0.9, 0.5, 0.5), S5 + Vector3(-2.8 + i * 1.1, 1.0 + (i % 3) * 1.0, zz - sign(zz) * 0.5), v.m("copper"), false).visible = not shelves
	if k.InteriorArt.on():
		Furnish.archives(k, self, S5)
	r.record(self, S5 + Vector3(-1.6, 0.0, 1.2), "v_archive", "lectern", 0.0, "Read")
	r.waystone(self, S5 + Vector3(2.4, 0.0, 1.6), 0.0, "The Forgotten Archives")
	v.cache(self, S5 + Vector3(3.2, 0.0, -2.0), 0.0, "v_archives", {"material.root_resin": 2, "consumable.ember_draught": 1}, 60, "the archivist's chest")
	k.light(self, S5 + Vector3(0, 4.0, 0), Color("#ffd8a0"), 0.9, 12.0)

# ------------------------------------------------------------------------------- S6 chasm --------
func _chasm() -> void:
	# Room with a pit across its middle; root spans bridge it and drop a moment after use.
	var c := S6
	var size := Vector3(14.0, 6.0, 8.0)
	k.room_opts = {"floor": false, "rise": 1.9}
	k.room(self, c + Vector3(0, -18.0, 0), Vector3(size.x, 24.0, size.z), _ws(), _ws(), [
		{"side": "w", "center": 0.0, "width": 3.6, "height": 21.6},
		{"side": "n", "center": 4.0, "width": 3.6, "height": 21.6}], true, 1.0, _ws())
	k.box(self, Vector3(1.6, 1.0, 3.6), Vector3(c.x - 7.5, c.y - 0.5, c.z), v.m("paving"))   # the sill from the archives
	# Landings at the two ends (the pit is between x -411 and -403).
	k.box(self, Vector3(3.0, 1.0, size.z), Vector3(c.x - 5.5, c.y - 0.5, c.z), v.m("paving"))
	k.box(self, Vector3(3.0, 1.0, size.z), Vector3(c.x + 5.5, c.y - 0.5, c.z), v.m("paving"))
	for i in range(4):
		var x := c.x - 3.0 + float(i) * 2.0
		var holder := Node3D.new()
		holder.position = Vector3(x, c.y, c.z + (0.6 if i % 2 else -0.6))
		add_child(holder)
		k.box(holder, Vector3(2.0, 0.5, 2.2), Vector3(0, -0.25, 0), v.m("v_bark"), true)
		v.root(holder, "tangle", Vector3(0, -0.6, 0), i * 50.0, 0.5)
		var area := Area3D.new()
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(1.8, 1.2, 2.0)
		cs.shape = bs
		cs.position = Vector3(0, 0.6, 0)
		area.add_child(cs)
		holder.add_child(area)
		var entry := [holder, holder.position.y, 0, 0.0]
		bridge_spans.append(entry)
		area.body_entered.connect(func(body): _on_span(body, entry))
	k.light(self, c + Vector3(0, 4.0, 0), Color("#c8e0a0"), 0.7, 12.0)
	k.light(self, c + Vector3(0, -14.0, 0), Color("#6a3aa0"), 0.8, 12.0)

func _on_span(body: Node, entry: Array) -> void:
	if g == null or body != g.player or int(entry[2]) != 0:
		return
	entry[2] = 1
	entry[3] = 0.9

# ------------------------------------------------------------------------------- S7 heartwood ----
func _heartwood() -> void:
	# Stairs down from the chasm room's north door to the shaft room.
	_corridor(Vector3(S6.x + 4.0, S6.y, S6.z - 4.5), Vector3(S6.x + 4.0, S7.y, S7.z + 5.5), 3.6, 4.0)
	var g7 := [{"side": "s", "center": S6.x + 4.0 - S7.x, "width": 3.6, "height": 4.0},
		{"side": "w", "center": EXIT.z - S7.z, "width": 4.0, "height": 5.0}]
	k.room(self, S7, Vector3(10.0, 12.0, 10.0), _ws(), v.m("paving"), g7, false)
	_dress(S7, Vector3(10.0, 12.0, 10.0), g7, false, Color("#ffd27a"), [], [])
	# Light from far above: a sap-lit opening in the root ceiling.
	k.box(self, Vector3(12.0, 0.8, 4.0), S7 + Vector3(0, 12.4, -4.0), _ws())
	k.box(self, Vector3(12.0, 0.8, 4.0), S7 + Vector3(0, 12.4, 4.0), _ws())
	k.box(self, Vector3(4.0, 0.8, 4.0), S7 + Vector3(-4.0, 12.4, 0), _ws())
	k.box(self, Vector3(4.0, 0.8, 4.0), S7 + Vector3(4.0, 12.4, 0), _ws())
	var sl := SpotLight3D.new()
	sl.position = S7 + Vector3(0, 12.0, 0)
	sl.rotation_degrees.x = -90.0
	sl.light_color = Color("#fff0b0")
	sl.light_energy = 4.0
	sl.spot_range = 14.0
	sl.spot_angle = 14.0
	add_child(sl)
	# Three lens rings hanging in the shaft (rotate in quarters about the vertical axis).
	for i in range(3):
		var ring := Node3D.new()
		ring.position = S7 + Vector3(0, 9.0 - i * 2.6, 0)
		add_child(ring)
		var tm := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 1.3
		torus.outer_radius = 1.5
		tm.mesh = torus
		tm.material_override = v.m("copper")
		ring.add_child(tm)
		if k.InteriorArt.on():
			tm.visible = false
			k.InteriorArt.piece(ring, "ik_lens", Vector3.ZERO, 0.0, Vector3.ONE, "vareth", true)
		else:
			k.box(ring, Vector3(2.8, 0.08, 0.12), Vector3.ZERO, v.m("copper"), false)
		var lens := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = 0.42
		cy.bottom_radius = 0.42
		cy.height = 0.1
		lens.mesh = cy
		lens.material_override = v.m("v_sap")
		lens.position = Vector3(0.9, 0.0, 0.0)
		ring.add_child(lens)
		k.cyl(self, 0.03, 0.03, 12.0 - (9.0 - i * 2.6), ring.position + Vector3(1.4, (12.0 - (9.0 - i * 2.6)) * 0.5, 0), v.m("copper"), false, 4)
		rings.append(ring)
		var idx := i
		v.lever(self, S7 + Vector3(-3.6 + i * 3.6, 0.0, 3.6), 180.0, "Turn", "ring " + ["one", "two", "three"][i], func(gm):
			_turn_ring(idx, gm), {"id": "v_ring:" + str(i + 1),
				"condition": func() -> bool: return not GameState.has_flag("puzzle.v_heartwood.solved"), "blocked": "The light is whole."})
	beam = MeshInstance3D.new()
	var bc := CylinderMesh.new()
	bc.top_radius = 0.18
	bc.bottom_radius = 0.18
	bc.height = 1.0
	beam.mesh = bc
	var bm := StandardMaterial3D.new()
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.albedo_color = Color(1.0, 0.95, 0.7, 0.55)
	bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bm.emission_enabled = true
	bm.emission = Color("#ffe8a0")
	beam.material_override = bm
	add_child(beam)
	if k.InteriorArt.on():
		Furnish.shaft(k, self, S7)
	r.record(self, S7 + Vector3(3.8, 0.0, -3.0), "v_heartwood", "plaque", -90.0, "Read")
	# The living door to the basin.
	r.door(self, "v_heartwood", Vector3(S7.x - 5.5, S7.y, EXIT.z), 90.0, Vector3(4.0, 5.0, 0.8), v.m("v_bark"), v.m("v_scar"), "slide")
	_corridor(Vector3(S7.x - 6.0, S7.y, EXIT.z), Vector3(EXIT.x - 1.0, S7.y, EXIT.z), 4.0, 5.0)
	# Masonry over the passage mouth, filling the opening cut in the basin wall.
	var face: Material = load("res://scripts/world/interior_art.gd").mat("ik_stone", "vareth")
	k.box(self, Vector3(3.2, 14.4, 6.8), Vector3(-412.6, -11.2, -35.0), face)
	k.box(self, Vector3(4.6, 3.8, 6.8), Vector3(-411.9, -4.1, -35.0), face)
	k.box(self, Vector3(2.2, 6.6, 0.9), Vector3(-413.1, -21.1, -32.1), face)
	r.waystone(self, S7 + Vector3(3.0, 0.0, 2.4), -90.0, "The Heartwood Descent")
	k.light(self, S7 + Vector3(0, 3.0, 0), Color("#ffd8a0"), 0.6, 10.0)

func _ring_state(i: int) -> int:
	return int(GameState.get_flag("puzzle.v_heartwood.r" + str(i + 1), RING_START[i]))

func _turn_ring(i: int, gm) -> void:
	GameState.set_flag("puzzle.v_heartwood.r" + str(i + 1), (_ring_state(i) + 1) % 4)
	if i < 2:
		var j := i + 1
		var delta := 3 if i == 0 else 1          # ring 1 drags ring 2 back; ring 2 pushes ring 3 on
		GameState.set_flag("puzzle.v_heartwood.r" + str(j + 1), (_ring_state(j) + delta) % 4)
	_apply_rings(true)
	gm.play_chime(0.15 + i * 0.1)
	if _ring_state(0) == 0 and _ring_state(1) == 0 and _ring_state(2) == 0:
		GameState.set_flag("puzzle.v_heartwood.solved")
		GameState.set_flag("door.v_heartwood.open")
		gm.show_title_card("HEARTWOOD ALIGNMENT")
		gm.show_toast("The light falls whole through all three lenses onto the living door. It remembers it is a door, and opens.", Color("#ffe8a0"), 5.0)
		if gm.has_method("grant_xp"):
			gm.grant_xp(100, "Heartwood Alignment")
		gm.save_now("")

func _apply_rings(animate: bool) -> void:
	var reach := 0
	for i in range(3):
		var ring: Node3D = rings[i]
		var yaw := float(_ring_state(i)) * 90.0
		if animate:
			v.tween_to(ring, "rotation_degrees:y", yaw, 0.6)
		else:
			ring.rotation_degrees.y = yaw
	for i in range(3):
		if _ring_state(i) == 0:
			reach = i + 1
		else:
			break
	# The beam falls from the ceiling through each aligned lens and stops at the first that is not.
	var top_y := S7.y + 12.0
	var stop_y := S7.y + (9.0 - float(reach) * 2.6) if reach < 3 else S7.y
	if beam != null:
		var h := top_y - stop_y
		(beam.mesh as CylinderMesh).height = h
		beam.position = Vector3(S7.x + 0.9, (top_y + stop_y) * 0.5, S7.z)

# ------------------------------------------------------------------------------- S8 arena --------
func _arena() -> void:
	v.clear(Vector2(BASIN.x, BASIN.z), 26.0)
	# Buttress roots ring the clearing; corrupted mats where the Monarch drinks.
	for i in range(9):
		var a := TAU * float(i) / 9.0 + 0.2
		var p := BASIN + Vector3(cos(a) * 22.5, 0.0, sin(a) * 22.5)
		if p.distance_to(EXIT) < 6.0 or p.distance_to(TRUNK) < 6.0:
			continue
		v.root(self, "wall", p, -rad_to_deg(a) + 90.0, 1.4)
	# The great trunk the Monarch climbs in phase 2, and the root network to its growth node.
	v.tree("elder_beech", TRUNK.x, TRUNK.z, 1.5, 0.2, 0.8)
	# The spans run on one straight line (a bend in plan leaves a lip at the joint that Kael cannot
	# step over), climb at 26-33 degrees, and the last meets the deck's rim (radius 2.2) flush (the old last span ran
	# under the deck and ended at a 1.6 m step Kael could neither climb nor jump).
	var steps := [Vector3(-424.38, -24.0, -47.24), Vector3(-428.36, -21.6, -50.28), Vector3(-431.93, -19.2, -53.01), Vector3(-435.11, -16.6, -55.43)]
	for i in range(steps.size() - 1):
		var a: Vector3 = steps[i]
		var b: Vector3 = steps[i + 1]
		var span = v.walk_span(self, a + Vector3(0, 0.1, 0), b + Vector3(0, 0.1, 0), 1.8, "timber_dark")
		v.root(self, "bridge", (a + b) * 0.5 + Vector3(0, -0.6, 0), rad_to_deg(atan2(-(b.z - a.z), b.x - a.x)), 0.5)
	# The lowest span comes down to the floor. A shove could push Kael in under it, where he could not stand or get out.
	var lo_: Vector3 = steps[0]
	var hi_: Vector3 = steps[1]
	var out_ := (hi_ - lo_) * Vector3(1, 0, 1)
	var wide := out_.normalized().cross(Vector3.UP) * 0.88
	var pts := PackedVector3Array()
	for e: Vector3 in [lo_, hi_]:
		for s: float in [-1.0, 1.0]:
			pts.append(e + wide * s - Vector3(0, 0.08, 0))
			pts.append(Vector3(e.x, lo_.y - 0.6, e.z) + wide * s)
	var wedge := ConvexPolygonShape3D.new()
	wedge.points = pts
	(k.collider(self, Vector3.ONE, Vector3.ZERO).get_child(0) as CollisionShape3D).shape = wedge
	v.deck(self, NODE + Vector3(1.6, 0.0, 0.4), 2.2, false, 0.0)
	r.add_zone("The Heartwood Basin / roots", NODE + Vector3(-4, -3, -4), NODE + Vector3(6, 4, 6), "vareth.basin.node_reached")
	# Exit roots (rise after the Monarch is resolved): a climb out of the basin to the north rim.
	arena_exit_roots = Node3D.new()
	add_child(arena_exit_roots)
	var ex := BASIN + Vector3(-6.0, 0.0, 23.0)
	v.climb_root(arena_exit_roots, ex, v.terrain.height_at(ex.x, ex.z + 15.0) - 0.5, Vector3(0, 0, 1), "the risen roots")
	v.gate_interactables(arena_exit_roots, "boss.monarch.choice_made", "The basin wall is sheer here.")
	_arena_ruins()
	k.light(self, BASIN + Vector3(0, 10.0, 0), Color("#e8c890"), 1.6, 38.0)
	k.light(self, NODE + Vector3(4.0, 3.0, 4.0), Color("#fff0b0"), 1.2, 14.0)
	for a in [0.6, 2.4, 4.2]:
		k.light(self, BASIN + Vector3(cos(a) * 16.0, 4.0, sin(a) * 16.0), Color("#c8d8a0"), 0.9, 16.0)

## Region kit: the ancient warden's sanctuary the basin once was. Ruins stand at the clearing's
## rim between the buttress roots (visual only: nothing enters the fighting ground), the warden
## kneels facing the growth node, and carved ribs cradle the node itself.
func _arena_ruins() -> void:
	# Region pass 4: great roots rise behind the Growth Node and arch over it (visual only, high
	# overhead: no collider, nothing in the fight's footprint).
	if v.has_region_piece("vr_root_crown"):
		v.arch(self, "vr_root_crown", Vector3(NODE.x, v.terrain.height_at(NODE.x, NODE.z - 6.0), NODE.z), 180.0, 1.0, "")
	if not v.has_region_piece("vr_warden_arch"):
		return
	var pieces := [[2.55, "vr_warden_arch", 24.0], [3.25, "vr_warden_statue", 23.0], [3.95, "vr_warden_colonnade", 24.5], [1.25, "vr_warden_arch", 24.5], [5.35, "vr_warden_colonnade", 24.5]]
	for pc in pieces:
		var a: float = pc[0]
		var rr: float = pc[2]
		var p := BASIN + Vector3(cos(a) * rr, 0.0, sin(a) * rr)
		if p.distance_to(EXIT) < 7.0 or p.distance_to(TRUNK) < 7.0:
			continue
		p.y = minf(v.terrain.height_at(p.x, p.z), BASIN.y + 2.5) - 0.3
		v.arch(self, String(pc[1]), p, rad_to_deg(atan2(cos(a), sin(a))), 1.0, "")
	v.arch(self, "vr_growth_cradle", NODE + Vector3(1.6, 0.0, 0.4), -86.0, 1.0, "")
	# A warm key on the warden so the ruins read from the fight; the arena light is unchanged.
	var wa := 3.25
	k.light(self, BASIN + Vector3(cos(wa) * 18.0, 7.0, sin(wa) * 18.0), Color("#ffd8a0"), 0.9, 14.0)

func arena_center() -> Vector3:
	return BASIN

# ------------------------------------------------------------------------------- State ----------
func refresh() -> void:
	var solved := GameState.has_flag("puzzle.v_aqueduct.solved")
	if lock_water != null:
		lock_water.position.y = S1.y + (0.15 if solved else -0.35)
	if solved and not GameState.has_flag("door.v_sanctum.open"):
		GameState.set_flag("door.v_sanctum.open")
	_apply_seals(false)
	_apply_rings(false)
	if arena_exit_roots != null:
		arena_exit_roots.visible = GameState.has_flag("boss.monarch.choice_made")
	_apply_heal()

func _on_flag(id: String, _value) -> void:
	if id == "puzzle.v_aqueduct.solved":      # the water lifts the Sanctum door there and then, not after a reload
		refresh.call_deferred()
	if id in ["boss.monarch.offered", "boss.monarch.severed", "puzzle.v_gate.solved"]:
		_apply_heal()

func _apply_heal() -> void:
	# World state: the basin's corruption recedes after the Monarch is resolved (fully if the sap
	# core was offered back, partly if the bindings were severed); the gate's roots after the gate opens.
	var gm_mat: ShaderMaterial = v.terrain.ground_material
	if gm_mat != null:
		var basin_heal := 0.0
		if GameState.has_flag("boss.monarch.offered"):
			basin_heal = 1.0
		elif GameState.has_flag("boss.monarch.severed"):
			basin_heal = 0.6
		gm_mat.set_shader_parameter("heal_a", Vector4(BASIN.x, BASIN.z - 8.0, 30.0, basin_heal))
		gm_mat.set_shader_parameter("heal_b", Vector4(-262.0, -5.0, 16.0, 0.75 if GameState.has_flag("puzzle.v_gate.solved") else 0.0))

func tick(delta: float) -> void:
	# Seal roots pulse one after another (the hint: the seals face the living roots).
	_seal_pulse += delta
	for i in range(seal_roots.size()):
		var m: StandardMaterial3D = (seal_roots[i] as MeshInstance3D).material_override
		var ph := fposmod(_seal_pulse * 0.8 - float(i) * 0.6, 3.0)
		m.emission_energy_multiplier = 0.6 + 2.6 * maxf(0.0, 1.0 - absf(ph - 0.4) * 2.0)
	# Root spans: sag, fall, come back.
	for e in bridge_spans:
		var holder: Node3D = e[0]
		match int(e[2]):
			1:
				e[3] = float(e[3]) - delta
				holder.position.y = float(e[1]) - (0.9 - float(e[3])) * 0.25
				if float(e[3]) <= 0.0:
					e[2] = 2
					e[3] = 4.0
					v.tween_to(holder, "position:y", float(e[1]) - 22.0, 0.8)
			2:
				e[3] = float(e[3]) - delta
				if float(e[3]) <= 0.0:
					e[2] = 0
					v.tween_to(holder, "position:y", float(e[1]), 1.0)
	# Falling into the chasm: the roots catch Kael and haul him back to the west landing.
	if g != null and is_instance_valid(g.player):
		var p: Vector3 = g.player.global_position
		if p.y < S6.y - 9.0 and absf(p.x - S6.x) < 8.0 and absf(p.z - S6.z) < 5.0:
			g.hazard_damage(12.0, "The roots catch you and haul you back up.")
			g._place_player(Vector3(S6.x - 5.5, S6.y + 1.0, S6.z), PI * 0.5)
