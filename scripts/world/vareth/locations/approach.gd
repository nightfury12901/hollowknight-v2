extends Node3D
## 2. The Verdant Approach: the first forest. Big broadleaf trunks, the falls stream, fallen giants,
## road fragments, the ruined watch post, and the Warden Ridge with the Rootbound Gate.
##
## PUZZLE 1 - The Rootbound Gate ("THE ROAD IS OPENED BY TWO HANDS"). Two mechanism housings each
## hold a counterweight; both must drop for the leaves to swing. North housing: its chain is gripped
## by roots; a copper growth valve on the pier feeds sap that makes the roots let go. South housing:
## its drive gear is missing; it lies on the watch post deck (an elevated optional climb). Each
## housing is then cranked; its gear turns and its counterweight drops. Teaches: read the relief,
## roots respond to growth valves, look up for routes.

var r
var k
var g
var v

const GATE := Vector3(-264.0, 0.0, -5.0)
const WATCH := Vector2(-229.0, -31.0)
const STAG_C := Vector2(-232.0, -47.0)

var gate_root: Node3D
var leaf_l: Node3D
var leaf_r: Node3D
var gear_a: Node3D
var gear_b: Node3D
var crate_gear: Node3D
var weight_a: Node3D
var weight_b: Node3D
var bind_roots: Node3D
var beacon_light: OmniLight3D
var beacon_flame: MeshInstance3D
var chain_pickup: Node3D

func shape_terrain(t) -> void:
	# A level apron in front of the gate and under the watch post.
	t.flatten(Vector2(GATE.x + 9.0, GATE.z), 7.0, t.height_at(GATE.x + 12.0, GATE.z), 4.0)
	t.flatten(WATCH, 5.0, t.height_at(WATCH.x, WATCH.y), 3.0)

func build() -> void:
	r.add_zone("The Verdant Approach", Vector3(-258, -20, -60), Vector3(-195, 60, 60), "zone.vareth.approach")
	_gate()
	_watch_post()
	_tree_platform()
	_road_ruins()
	_stag_clearing()
	v.clear(Vector2(GATE.x + 8.0, GATE.z), 10.0)
	v.clear(WATCH, 7.0)
	v.forest(Vector2(-255, -58), Vector2(-198, 58), 9.5, {"broadleaf_giant_a": 2, "broadleaf_giant_b": 1, "broadleaf_mid_a": 3, "broadleaf_mid_b": 2, "broadleaf_young": 2})
	v.cover(Vector2(-255, -58), Vector2(-198, 58), 9.0, {"lady_fern": 6, "icelandic_moss_clusters": 3, "nordic_forest_ground_patch_root": 3, "mossy_stump": 1, "lichen_rock": 2, "large_fallen_tree": 0.4, "mossy_rock_formation": 0.6})
	refresh()

# ------------------------------------------------------------------------------- Rootbound Gate --
func _gate() -> void:
	var gy: float = v.terrain.height_at(GATE.x, GATE.z)
	gate_root = Node3D.new()
	gate_root.name = "RootboundGate"
	gate_root.position = Vector3(GATE.x, gy - 0.2, GATE.z)
	gate_root.rotation_degrees.y = 90.0     # front (housings) faces east, toward the Approach
	add_child(gate_root)
	v.arch(gate_root, "rootbound_gate_frame", Vector3.ZERO, 0.0, 1.0, "mesh")
	# Roots over the frame: the forest holding the gate shut.
	v.root(gate_root, "wall", Vector3(-5.0, 0.0, -1.5), 0.0, 1.1)
	v.root(gate_root, "wall", Vector3(5.0, 0.0, -1.5), 180.0, 1.0)
	v.root(gate_root, "arch", Vector3(0.0, 9.0, -0.5), 0.0, 1.2)
	# Leaves: hinge pivots at the jambs.
	leaf_l = Node3D.new()
	leaf_l.position = Vector3(-3.0, 0.0, 0.0)
	gate_root.add_child(leaf_l)
	v.arch(leaf_l, "gate_leaf", Vector3.ZERO, 0.0, 1.0, "box")
	leaf_r = Node3D.new()
	leaf_r.position = Vector3(3.0, 0.0, 0.0)
	leaf_r.rotation_degrees.y = 180.0
	gate_root.add_child(leaf_r)
	v.arch(leaf_r, "gate_leaf", Vector3.ZERO, 0.0, 1.0, "box")
	# Gears in the housing ports (the south one missing until fitted) and the counterweights.
	gear_a = v.arch(gate_root, "gear_large", Vector3(-5.0, 5.0, 3.35), 0.0, 1.0, "")
	gear_b = v.arch(gate_root, "gear_large", Vector3(5.0, 5.0, 3.35), 0.0, 1.0, "")
	weight_a = v.arch(gate_root, "counterweight", Vector3(-7.4, 10.4, 0.0), 0.0, 1.0, "")
	weight_b = v.arch(gate_root, "counterweight", Vector3(7.4, 10.4, 0.0), 0.0, 1.0, "")
	# North housing (local -x, world north): roots grip the chain above it.
	bind_roots = Node3D.new()
	bind_roots.position = Vector3(-6.6, 7.0, 0.6)
	gate_root.add_child(bind_roots)
	v.root(bind_roots, "tangle", Vector3.ZERO, 30.0, 0.9)
	k.sphere(bind_roots, 0.4, Vector3(0.0, 1.2, 0.0), v.m("v_corrupt"))
	# The growth valve: a copper wheel on a sap pipe at the foot of the north pier.
	var valve_pos := Vector3(-6.6, 0.0, 3.4)
	k.cyl(gate_root, 0.18, 0.18, 6.6, valve_pos + Vector3(0.0, 3.6, -1.0), v.m("copper"), false, 8)
	var wheel := Node3D.new()
	wheel.position = valve_pos + Vector3(0.0, 1.1, 0.0)
	gate_root.add_child(wheel)
	var tm := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.32
	torus.outer_radius = 0.42
	tm.mesh = torus
	tm.material_override = v.m("v_cap")
	tm.rotation_degrees.x = 90.0
	wheel.add_child(tm)
	k.box(gate_root, Vector3(0.5, 1.1, 0.5), valve_pos + Vector3(0.0, 0.55, 0.0), v.m("slate"))
	r.interact(gate_root, valve_pos + Vector3(0.0, 0.0, 1.0), "Turn", "the growth valve", func(gm):
		v.tween_to(wheel, "rotation_degrees:z", wheel.rotation_degrees.z + 270.0, 1.2)
		GameState.set_flag("puzzle.v_gate.valve")
		gm.show_toast("Sap hisses up the copper pipe. Above the north housing the roots shudder and loosen their grip on the chain.", Color("#c8f0a0"), 5.0)
		gm.play_rumble()
		_refresh_roots(true), {"id": "v_gate:valve", "one_shot": true, "consumed_flag": "puzzle.v_gate.valve", "color": Color("#c8f0a0")})
	# Cranks at each housing.
	r.interact(gate_root, Vector3(-5.0, 0.0, 4.6), "Turn", "the north crank", func(gm):
		GameState.set_flag("puzzle.v_gate.a")
		_drop_weight(gear_a, weight_a)
		gm.show_toast("The chain runs. The north counterweight sinks into its shaft.", Color("#e8dcc8"))
		_check_gate(gm), {"id": "v_gate:crank_a", "consumed_flag": "puzzle.v_gate.a", "color": Color("#ffd8a0"),
			"condition": func() -> bool: return GameState.has_flag("puzzle.v_gate.valve"),
			"blocked": "The crank will not move. Roots have grown through the chain above the housing."})
	r.interact(gate_root, Vector3(5.0, 0.0, 4.6), "Fit", "the copper gear", func(gm):
		GameState.remove_item("key.v_gate_gear", 1)
		GameState.set_flag("puzzle.v_gate.gear")
		gear_b.visible = true
		gm.show_toast("The gear seats on its axle with a sound like a bell that has forgotten how to ring.", Color("#e8dcc8"))
		gm.play_chime(0.1), {"id": "v_gate:gear", "consumed_flag": "puzzle.v_gate.gear", "color": Color("#ffd8a0"),
			"condition": func() -> bool: return GameState.has_item("key.v_gate_gear"),
			"blocked": func() -> String:
				GameState.set_flag("puzzle.v_gate.gear_sought")
				return "The south housing is empty: the drive gear is missing. Its axle is worn bright. Someone took the gear away, and up."})
	r.interact(gate_root, Vector3(6.4, 0.0, 4.6), "Turn", "the south crank", func(gm):
		GameState.set_flag("puzzle.v_gate.b")
		_drop_weight(gear_b, weight_b)
		gm.show_toast("The south counterweight drops.", Color("#e8dcc8"))
		_check_gate(gm), {"id": "v_gate:crank_b", "consumed_flag": "puzzle.v_gate.b", "color": Color("#ffd8a0"),
			"condition": func() -> bool: return GameState.has_flag("puzzle.v_gate.gear"),
			"blocked": "Nothing for the crank to turn: the housing has no gear."})
	# The relief that explains it, on a fallen lintel block in front of the gate.
	var rp := Vector3(GATE.x + 7.5, v.terrain.height_at(GATE.x + 7.5, GATE.z + 6.5), GATE.z + 6.5)
	v.arch(self, "relief_panel", rp, -70.0, 0.7, "box")
	r.record(self, rp + Vector3(1.2, 0.0, -0.6), "v_gate_relief", "mural", 0.0, "Study")
	k.light(gate_root, Vector3(0.0, 5.0, 6.0), Color("#ffd8a0"), 0.5, 10.0)

func _drop_weight(gear: Node3D, weight: Node3D) -> void:
	if gear != null:
		v.tween_to(gear, "rotation_degrees:z", gear.rotation_degrees.z + 540.0, 2.4)
	if weight != null:
		v.tween_to(weight, "position:y", 2.0, 2.4)

func _refresh_roots(animate: bool) -> void:
	if bind_roots == null:
		return
	var open := GameState.has_flag("puzzle.v_gate.valve")
	var target := Vector3.ONE * (0.15 if open else 1.0)
	if animate:
		v.tween_to(bind_roots, "scale", target, 1.6)
	else:
		bind_roots.scale = target

func _check_gate(gm) -> void:
	if GameState.has_flag("puzzle.v_gate.a") and GameState.has_flag("puzzle.v_gate.b") and not GameState.has_flag("puzzle.v_gate.solved"):
		GameState.set_flag("puzzle.v_gate.solved")
		GameState.set_flag("door.v_rootbound.open")
		gm.play_rumble()
		gm.show_title_card("THE ROOTBOUND GATE OPENS")
		_open_leaves(true)
		if gm.has_method("grant_xp"):
			gm.grant_xp(60, "Rootbound Gate")
		gm.save_now("")

func _open_leaves(animate: bool) -> void:
	if leaf_l == null:
		return
	if animate:
		v.tween_to(leaf_l, "rotation_degrees:y", 92.0, 3.2)
		v.tween_to(leaf_r, "rotation_degrees:y", 88.0, 3.2)
	else:
		leaf_l.rotation_degrees.y = 92.0
		leaf_r.rotation_degrees.y = 88.0

# ------------------------------------------------------------------------------- Watch post ------
func _watch_post() -> void:
	var gy: float = v.terrain.height_at(WATCH.x, WATCH.y)
	var base := Vector3(WATCH.x, gy, WATCH.y)
	# Ruined stone footing (an Order-era watch base), then the Hearthward timber platform on it.
	for i in range(4):
		var a := TAU * float(i) / 4.0 + 0.4
		k.box(self, Vector3(2.2, 1.8 - i * 0.3, 1.0), base + Vector3(cos(a) * 2.6, 0.8, sin(a) * 2.6), v.m("civic"), true, Vector3(0.0, -rad_to_deg(a), 0.0))
	v.arch(self, "watch_platform", base, 0.0, 1.0, "mesh")
	# Ladder (the platform's own ladder is on its Blender -Y side = world +z).
	r.ladder(self, base + Vector3(0.0, 0.0, 1.95), base + Vector3(0.0, 7.4, 1.4), Vector3(0, 0, -1), "the watch post ladder")
	# Fallen lamp cage and chain at the foot (The Broken Watch).
	chain_pickup = Node3D.new()
	chain_pickup.position = base + Vector3(3.0, 0.0, -2.0)
	add_child(chain_pickup)
	k.box(chain_pickup, Vector3(0.9, 0.9, 0.9), Vector3(0.0, 0.4, 0.0), v.m("copper"), false, Vector3(20.0, 30.0, 70.0))
	k.cyl(chain_pickup, 0.05, 0.05, 2.0, Vector3(0.8, 0.1, 0.4), v.m("copper"), false, 5, Vector3(0.0, 40.0, 90.0))
	r.interact(chain_pickup, Vector3(0.0, 0.0, -1.0), "Take", "the beacon chain", func(gm):
		r.give("quest.v_watch_chain")
		GameState.set_flag("vareth.watch.chain_taken")
		chain_pickup.visible = false, {"id": "v_watch:chain", "one_shot": true, "consumed_flag": "vareth.watch.chain_taken", "color": Color("#ffd8a0")})
	# On the deck: the gear (in a split crate), the beacon brazier, the log.
	var deck := base + Vector3(0.0, 7.4, 0.0)
	k.box(self, Vector3(0.9, 0.6, 0.6), deck + Vector3(-1.0, 0.3, -1.0), v.m("timber_dark"), false, Vector3(0.0, 15.0, 0.0))
	# The spare gear, visible in the split crate. It is only worth carrying once Kael has seen
	# the empty housing at the gate (before that it is just old Warden stores).
	crate_gear = v.arch(self, "gear_large", deck + Vector3(-1.0, 0.75, -1.0), 15.0, 0.32, "")
	if crate_gear != null:
		crate_gear.rotation_degrees.x = 70.0
	r.interact(self, deck + Vector3(-1.0, 0.0, -0.2), "Take", "the copper gear from the crate", func(gm):
		r.give("key.v_gate_gear")
		GameState.set_flag("vareth.watch.gear_taken")
		if crate_gear != null:
			crate_gear.visible = false, {"id": "v_watch:gear", "one_shot": true, "consumed_flag": "vareth.watch.gear_taken", "color": Color("#ffd8a0"),
			"condition": func() -> bool: return GameState.has_flag("puzzle.v_gate.gear_sought") or GameState.has_flag("puzzle.v_gate.gear"),
			"blocked": "Warden stores: a heavy copper gear packed in straw. Nothing you have a use for yet."})
	r.record(self, deck + Vector3(1.0, 0.0, -1.2), "v_watch_log", "note")
	beacon_flame = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.35
	sm.height = 0.7
	beacon_flame.mesh = sm
	beacon_flame.material_override = v.m("v_glow_teal")
	beacon_flame.position = deck + Vector3(0.9, 0.85, 0.9)
	add_child(beacon_flame)
	beacon_light = OmniLight3D.new()
	beacon_light.light_color = Color("#8affc0")
	beacon_light.light_energy = 2.4
	beacon_light.omni_range = 22.0
	beacon_light.position = deck + Vector3(0.9, 1.6, 0.9)
	add_child(beacon_light)
	r.interact(self, deck + Vector3(0.9, 0.0, 0.0), "Relight", "the beacon", func(gm):
		GameState.remove_item("quest.v_watch_lens", 1)
		GameState.remove_item("quest.v_watch_chain", 1)
		GameState.set_flag("vareth.watch.lit")
		gm.show_toast("You hang the cage on its chain, set the lens and light the wick. Green light spills through the trees toward Hearthward.", Color("#a8ffd0"), 6.0)
		gm.play_chime(0.6)
		refresh(), {"id": "v_watch:beacon", "consumed_flag": "vareth.watch.lit", "color": Color("#a8ffd0"),
			"condition": func() -> bool: return GameState.has_item("quest.v_watch_lens") and GameState.has_item("quest.v_watch_chain"),
			"blocked": func() -> String: return "The beacon is dark. Its lens and its lamp chain are both missing." if not GameState.has_flag("npc.ketter.asked") else ("Still missing: " + ("the lens. " if not GameState.has_item("quest.v_watch_lens") else "") + ("the chain." if not GameState.has_item("quest.v_watch_chain") else ""))})
	r.add_zone("The Verdant Approach / watch post", base + Vector3(-3, 6.5, -3), base + Vector3(3, 11, 3), "vareth.approach.watch_deck")

# ------------------------------------------------------------- Elevated path: tree platform -------
func _tree_platform() -> void:
	# From the watch deck a rope walkway runs to a platform lashed round a giant broadleaf, and on
	# to a second deck with a scout's cache (optional, elevated path #1).
	var wy: float = v.terrain.height_at(WATCH.x, WATCH.y) + 7.4
	var t1 := Vector2(-241.0, -40.0)
	var t2 := Vector2(-248.0, -26.0)
	v.tree("broadleaf_giant_a", t1.x, t1.y, 1.05, 1.2)
	v.tree("broadleaf_giant_b", t2.x, t2.y, 0.95, 4.0)
	v.clear(t1, 4.0)
	v.clear(t2, 4.0)
	var d1 := Vector3(t1.x, wy + 1.0, t1.y)
	var d2 := Vector3(t2.x, wy + 2.4, t2.y)
	v.deck(self, d1, 3.4, true, 1.9)
	v.deck(self, d2, 3.2, true, 2.2)
	var from := Vector3(WATCH.x - 1.6, wy, WATCH.y - 1.4)
	var dir1 := d1 - from
	dir1.y = 0.0
	dir1 = dir1.normalized()
	v.walk_span(self, from, d1 - dir1 * 3.3)
	var dir2 := d2 - d1
	dir2.y = 0.0
	dir2 = dir2.normalized()
	v.walk_span(self, d1 + dir2 * 3.3, d2 - dir2 * 3.1)
	v.cache(self, d2 + Vector3(0.0, 0.0, 2.4), 180.0, "v_approach_canopy", {"material.root_resin": 2, "consumable.ember_draught": 1}, 40, "a scout's cache")
	k.light(self, d2 + Vector3(0.0, 2.0, 1.0), Color("#ffd8a0"), 0.5, 6.0)

# ------------------------------------------------------------------------- Road fragments --------
func _road_ruins() -> void:
	# A civic warden statue holding a shield, half-swallowed by bark (canon iconography).
	var sp := Vector3(-214.0, 0.0, 6.0)
	sp.y = v.terrain.height_at(sp.x, sp.z)
	k.box(self, Vector3(1.6, 0.8, 1.6), sp + Vector3(0, 0.3, 0), load("res://scripts/world/interior_art.gd").mat("ik_stone", "vareth"), true, Vector3(6.0, 20.0, 4.0))
	k.statue(self, sp + Vector3(0, 0.7, 0), 200.0, "crossed", load("res://scripts/world/interior_art.gd").mat("ik_stone", "vareth"), 1.0)
	k.cyl(self, 0.55, 0.55, 0.1, sp + Vector3(0.0, 2.2, -0.55), load("res://scripts/world/interior_art.gd").mat("ik_bronze", "vareth"), false, 14, Vector3(80.0, 20.0, 0.0))   # the warden's shield
	v.root(self, "tangle", sp + Vector3(0.4, 0.0, 0.3), 70.0, 0.8)
	v.root(self, "climb", sp + Vector3(-0.8, 0.0, -0.2), 20.0, 0.5)
	# A fallen column by the stream, and a broken civic arch over the road.
	var cp := Vector3(-207.0, 0.0, 22.0)
	cp.y = v.terrain.height_at(cp.x, cp.z)
	var col = v.arch(self, "column_capital", cp + Vector3(0.0, 0.7, 0.0), 30.0, 0.8, "box")
	if col != null:
		col.rotation_degrees.z = 88.0
	var ap := Vector3(-238.0, 0.0, -6.0)
	ap.y = v.terrain.height_at(ap.x, ap.z) - 0.4
	if not v.VarethArt.has("vk_colossus"):     # else civilisation.gd raises the civic arch
		v.arch(self, "door_frame", ap, 90.0, 0.85, "mesh")
		v.root(self, "arch", ap + Vector3(0.0, 4.0, 0.0), 90.0, 1.2)
	# Trail signs toward the canopy (north) and the river (south), pollen-glow arrow caps.
	for q in [[Vector3(-221, 0, -16), -20.0], [Vector3(-224, 0, 14), 160.0]]:
		var qp: Vector3 = q[0]
		qp.y = v.terrain.height_at(qp.x, qp.z)
		k.cyl(self, 0.09, 0.09, 1.8, qp + Vector3(0, 0.9, 0), v.m("timber_dark"), true, 6)
		k.box(self, Vector3(0.9, 0.22, 0.05), qp + Vector3(0.3, 1.6, 0), v.m("timber"), false, Vector3(0, q[1], 0))
		k.box(self, Vector3(0.1, 0.1, 0.06), qp + Vector3(0.7, 1.6, 0), v.m("v_pollen"), false, Vector3(0, q[1], 45))

# ------------------------------------------------------------------------- Stag clearing ---------
func _stag_clearing() -> void:
	# The Briar Stag's clearing: trunks it can hit (antlers catch on the tell), buttress roots.
	v.clear(STAG_C, 10.0)
	for i in range(5):
		var a := TAU * float(i) / 5.0 + 0.3
		v.tree("broadleaf_mid_a", STAG_C.x + cos(a) * 11.0, STAG_C.y + sin(a) * 11.0, 1.1, a)
	for i in range(3):
		var a := TAU * float(i) / 3.0
		var rp := Vector3(STAG_C.x + cos(a) * 6.0, 0.0, STAG_C.y + sin(a) * 6.0)
		rp.y = v.terrain.height_at(rp.x, rp.z)
		v.root(self, "bridge", rp, rad_to_deg(a) + 90.0, 0.8)
	v.cache(self, Vector3(STAG_C.x - 7.0, v.terrain.height_at(STAG_C.x - 7.0, STAG_C.y + 3.0), STAG_C.y + 3.0), 90.0, "v_stag", {"material.root_resin": 2}, 60, "a poacher's stash")

# ------------------------------------------------------------------------- State ----------------
func refresh() -> void:
	_refresh_roots(false)
	if gear_b != null:
		gear_b.visible = GameState.has_flag("puzzle.v_gate.gear")
	if GameState.has_flag("puzzle.v_gate.a") and weight_a != null:
		weight_a.position.y = 2.0
	if GameState.has_flag("puzzle.v_gate.b") and weight_b != null:
		weight_b.position.y = 2.0
	if GameState.has_flag("puzzle.v_gate.solved"):
		_open_leaves(false)
	var lit := GameState.has_flag("vareth.watch.lit")
	if beacon_light != null:
		beacon_light.visible = lit
		beacon_flame.visible = lit
	if chain_pickup != null:
		chain_pickup.visible = not GameState.has_flag("vareth.watch.chain_taken")
	if crate_gear != null:
		crate_gear.visible = not GameState.has_flag("vareth.watch.gear_taken")

func tick(_delta: float) -> void:
	pass
