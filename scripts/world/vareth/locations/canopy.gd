extends Node3D
## 3. The Whispering Canopy: giant broadleaves north of the Approach and a route through their crowns.
##
## PUZZLE 2 - Canopy's Path. Timber decks are lashed round giant trunks and joined by plank spans.
## At three junctions two spans leave each deck; only the one the pollen light drifts along will
## hold. A span without the light tips away under Kael and drops him to the forest floor (no damage,
## the climb starts again). Canon: "pollen-light puzzles (shafts guide a climb route)". The last
## deck rings the Elder Beech, whose crown plate points west to the Sanctum.
## Side quest The Lost Gatherer: Ama Fennick is stranded on a ledge; a peg at the trunk foot drops
## the scarred root back so she can climb down.

var r
var k
var g
var v

const START := Vector2(-219.0, -66.0)
const BEECH := Vector2(-238.0, -118.0)
const AMA_TREE := Vector2(-247.0, -78.0)
## Decks: [x, z, rise above the first deck]. Index 3 is the Elder Beech crown.
const DECKS := [[-219.0, -72.0, 0.0], [-226.0, -88.0, 1.6], [-233.0, -101.0, 3.2], [-238.0, -118.0, 6.0]]
## Dead-end decks for the wrong spans: [x, z] off decks 0, 1, 2.
const FALSE_DECKS := [[-206.0, -84.0], [-243.0, -91.0], [-219.0, -106.0]]

var deck_y: Array = []
var false_spans: Array = []          # [holder, rest rotation, deck index]
var ama_figure: Node3D
var ama_root: Node3D
var _drop_t := 0.0
var _dropped: Node3D

func build() -> void:
	r.add_zone("The Whispering Canopy", Vector3(-262, -30, -175), Vector3(-196, 80, -58), "zone.vareth.canopy")
	var base_y: float = v.terrain.height_at(DECKS[0][0], DECKS[0][1]) + 10.0
	for i in range(DECKS.size()):
		var d: Array = DECKS[i]
		var gy: float = v.terrain.height_at(d[0], d[1])
		deck_y.append(maxf(base_y + float(d[2]), gy + 8.0))
	_trees_and_decks()
	_spans()
	_start_climb()
	_beech_crown()
	_ama()
	v.forest(Vector2(-258, -172), Vector2(-200, -60), 13.0, {"broadleaf_giant_a": 3, "broadleaf_giant_b": 3, "broadleaf_mid_a": 2, "broadleaf_young": 1})
	v.cover(Vector2(-258, -172), Vector2(-200, -60), 8.0, {"lady_fern": 7, "icelandic_moss_clusters": 3, "nordic_forest_ground_patch_root": 3, "large_fallen_tree": 0.5, "mossy_stump": 1})
	r.record(self, Vector3(START.x + 1.6, v.terrain.height_at(START.x + 1.6, START.y + 1.0), START.y + 1.0), "v_canopy_whisper", "note")
	refresh()

func _deck_pos(i: int) -> Vector3:
	return Vector3(DECKS[i][0], deck_y[i], DECKS[i][1])

func _trees_and_decks() -> void:
	for i in range(DECKS.size() - 1):
		var p := _deck_pos(i)
		v.tree("broadleaf_giant_b" if i % 2 else "broadleaf_giant_a", p.x, p.z, 1.15, float(i) * 1.3)
		v.clear(Vector2(p.x, p.z), 5.0)
		v.deck(self, p, 3.8, true, 2.3)
		k.light(self, p + Vector3(0.0, 1.8, 0.0), Color("#fff0c0"), 0.35, 7.0)
	for i in range(FALSE_DECKS.size()):
		var f: Array = FALSE_DECKS[i]
		var fp := Vector3(f[0], deck_y[i] + 0.6, f[1])
		v.tree("broadleaf_giant_a", fp.x, fp.z, 1.05, float(i) * 2.1 + 0.7)
		v.clear(Vector2(fp.x, fp.z), 5.0)
		v.deck(self, fp, 3.4, true, 2.2)

func _span_ends(a: Vector3, b: Vector3, ra: float, rb: float) -> Array:
	var d := b - a
	d.y = 0.0
	d = d.normalized()
	return [a + d * ra, b - d * rb]

func _spans() -> void:
	for i in range(DECKS.size() - 1):
		var a := _deck_pos(i)
		var b := _deck_pos(i + 1)
		var rb := 3.6 if i + 1 < DECKS.size() - 1 else 6.4
		var ends := _span_ends(a, b, 3.7, rb)
		v.walk_span(self, ends[0], ends[1])
		v.pollen_trail(self, ends[0] + Vector3(0, 0.6, 0), ends[1] + Vector3(0, 0.6, 0), 28)
		# The wrong span: the same planks, no light. It tips away under Kael.
		var f: Array = FALSE_DECKS[i]
		var fp := Vector3(f[0], deck_y[i] + 0.6, f[1])
		var fe := _span_ends(a, fp, 3.7, 3.3)
		var span: Node3D = v.walk_span(self, fe[0], fe[1])
		false_spans.append([span, span.rotation, i])
		var area := Area3D.new()
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3((fe[1] - fe[0]).length() * 0.6, 1.6, 1.4)
		cs.shape = bs
		cs.position = Vector3(0.0, 0.8, 0.0)
		area.add_child(cs)
		span.add_child(area)
		area.body_entered.connect(func(body): _on_false_span(body, span))
	# Ama's tree ledge sits low off deck 0's north side, visible from the path.

func _on_false_span(body: Node, span: Node3D) -> void:
	if g == null or body != g.player or _dropped != null:
		return
	_dropped = span
	_drop_t = 4.0
	v.tween_to(span, "rotation:x", span.rotation.x + 1.25, 0.35)
	g.show_toast("The planks give. There was no light on that span.", Color("#d8ff80"), 3.5)
	g.play_rumble()

func _start_climb() -> void:
	# The scarred root up to the first deck (canon: climbable roots carry pale bark scars).
	var gy: float = v.terrain.height_at(START.x, START.y)
	var base := Vector3(START.x, gy, START.y)
	var top := _deck_pos(0)
	var face := Vector3(top.x - base.x, 0.0, top.z - base.z).normalized()
	v.climb_root(self, base + face * 0.6, top.y, face, "the scarred root")
	r.add_zone("The Whispering Canopy / path", Vector3(-250, deck_y[0] - 2.0, -125), Vector3(-200, deck_y[0] + 14.0, -62), "vareth.canopy.reached")
	k.light(self, base + Vector3(0.0, 2.5, 0.0), Color("#e8f8b0"), 0.4, 6.0)

func _beech_crown() -> void:
	var p := _deck_pos(DECKS.size() - 1)
	v.tree("elder_beech", BEECH.x, BEECH.y, 1.0, 0.4)
	v.clear(BEECH, 9.0)
	v.deck(self, p, 7.0, true, 3.9)
	k.light(self, p + Vector3(0.0, 2.5, 0.0), Color("#ffe8a0"), 0.9, 12.0)
	# The swallowed copper plate on the trunk, facing the path.
	var into := Vector3(DECKS[2][0] - BEECH.x, 0.0, DECKS[2][1] - BEECH.y).normalized()
	var plate := p + into * 3.95 + Vector3(0.0, 1.3, 0.0)
	k.box(self, Vector3(1.0, 0.7, 0.08), plate, v.m("copper"), false, Vector3(0.0, rad_to_deg(atan2(into.x, into.z)), 0.0))
	r.interact(self, p + into * 5.0, "Read", "the plate in the crown", func(gm):
		gm.show_record("v_elder_beech")
		if not GameState.has_flag("puzzle.v_canopy.solved"):
			GameState.set_flag("puzzle.v_canopy.solved")
			gm.show_title_card("THE CANOPY'S PATH")
			if gm.has_method("grant_xp"):
				gm.grant_xp(80, "Canopy's Path")
			gm.save_now("")
			refresh(), {"id": "v_canopy:plate", "color": Color("#ffe8a0"), "height": 2.2})
	# Once walked, a scarred root drops from the crown to the floor: the quick way down (shortcut).
	var down := p + Vector3(6.6, 0.0, 2.0)
	var gy: float = v.terrain.height_at(down.x, down.z)
	var root_holder := Node3D.new()
	root_holder.name = "BeechDescent"
	add_child(root_holder)
	v.climb_root(root_holder, Vector3(down.x + 0.8, gy, down.z), p.y, Vector3(-1.0, 0.0, 0.0), "the beech's scarred root")
	v.gate_interactables(root_holder, "puzzle.v_canopy.solved", "No root reaches the ground here yet.")
	# A view west: from here the dark of the basin shows on the horizon.
	v.cache(self, p + Vector3(-5.0, 0.0, -3.0), 40.0, "v_beech", {"material.root_resin": 2}, 50, "a gatherer's cache")

func _ama() -> void:
	var gy: float = v.terrain.height_at(AMA_TREE.x, AMA_TREE.y)
	v.tree("broadleaf_giant_b", AMA_TREE.x, AMA_TREE.y, 1.0, 2.2)
	v.clear(AMA_TREE, 5.0)
	var ledge := Vector3(AMA_TREE.x + 2.6, gy + 6.5, AMA_TREE.y)
	v.deck(self, Vector3(AMA_TREE.x, gy + 6.5, AMA_TREE.y), 3.4, false, 2.0)
	ama_figure = r.npc_figure(self, ledge, -90.0, "ama")
	k.light(self, ledge + Vector3(0.0, 1.4, 0.0), Color("#ffc070"), 0.7, 6.0)
	var foot := Vector3(AMA_TREE.x + 2.6, gy, AMA_TREE.y)
	r.interact(self, foot + Vector3(1.8, 0.0, 0.0), "Call up to", "Ama Fennick", func(gm): gm.start_dialogue("ama"), {"id": "npc:ama", "radius": 3.0, "height": 2.4, "color": Color("#ffcf8a"),
		"condition": func() -> bool: return not GameState.has_flag("vareth.ama.freed")})
	ama_root = Node3D.new()
	add_child(ama_root)
	v.climb_root(ama_root, foot + Vector3(0.4, 0.0, 0.0), ledge.y, Vector3(-1.0, 0.0, 0.0), "the scarred root to Ama's ledge")
	v.gate_interactables(ama_root, "vareth.ama.freed", "The scarred root has swung out of reach.")
	k.cyl(self, 0.09, 0.09, 0.6, foot + Vector3(0.3, 1.2, 0.9), v.m("v_cap"), false, 6, Vector3(0.0, 0.0, 90.0))
	r.interact(self, foot + Vector3(0.6, 0.0, 1.6), "Knock out", "the peg", func(gm):
		GameState.set_flag("vareth.ama.freed")
		gm.show_toast("The peg drops. The scarred root swings back against the ledge, and Ama climbs down it one-handed, muttering.", Color("#ffcf8a"), 5.0)
		gm.play_rumble()
		refresh(), {"id": "v_ama:peg", "consumed_flag": "vareth.ama.freed", "color": Color("#ffd8a0"),
			"condition": func() -> bool: return GameState.has_flag("npc.ama.found"),
			"blocked": "A wooden peg is driven into the trunk. Someone above might want it out."})

func refresh() -> void:
	var freed := GameState.has_flag("vareth.ama.freed")
	if ama_figure != null:
		ama_figure.visible = not freed
	if ama_root != null:
		ama_root.visible = freed
	var descent := get_node_or_null("BeechDescent")
	if descent != null:
		descent.visible = GameState.has_flag("puzzle.v_canopy.solved")

func tick(delta: float) -> void:
	if _dropped != null:
		_drop_t -= delta
		if _drop_t <= 0.0:
			for fs in false_spans:
				if fs[0] == _dropped:
					v.tween_to(_dropped, "rotation", fs[1], 0.8)
			_dropped = null
