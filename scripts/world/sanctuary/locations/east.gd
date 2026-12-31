extends Node3D
## East of the courtyard: the Eastern Hospice (Joric Fen, the supply cellar), the Frozen Aqueduct
## across the ravine (ice dam + three sluice gates + waterwheel + ravine lift), the locked Aetherion
## counterweight lift, and the heat-sealed Ashen road portal to the south-east.

const HOSPICE_C := Vector3(46.0, 0.0, -32.0)
const H_FLOOR := 2.2
const CELLAR_FLOOR := -6.0
const Land := preload("res://scripts/world/region_landmarks.gd")
const CourtArt := preload("res://scripts/world/sanctuary/courtyard_art.gd")
const DECK_Y := 3.6
const DECK_Z := -12.0
const LADDER_X := 76.0
const RAVINE_FLOOR := Vector3(73.5, -8.6, -8.0)

## Gate positions: index 0 = shut. The solution is A=2 (channel), B=2 (race), C=2 (full).
const GATES := {
	"a": {"name": "High Channel gate", "x": 87.0, "labels": ["SHUT", "ARCHIVE CONDUIT", "HIGH CHANNEL"], "start": 1},
	"b": {"name": "Eastern Spillway gate", "x": 80.0, "labels": ["SHUT", "SPILL TO RAVINE", "RACE TO THE WHEEL"], "start": 1},
	"c": {"name": "Wheel sluice", "x": 66.0, "labels": ["SHUT", "HALF", "FULL"], "start": 0},
}

const RegionScript := preload("res://scripts/world/sanctuary/sanctuary_region.gd")
const KitScript := preload("res://scripts/world/sanctuary/kit.gd")
const Monuments := preload("res://scripts/world/sanctuary/monuments.gd")

const Interiors := preload("res://scripts/world/sanctuary/interiors.gd")
var lift_tower: Node3D        # the working lift to Aetherion
var r: RegionScript
var k: KitScript
var g

var joric: Node3D
var water_nodes: Dictionary = {}   # segment -> Node3D
var gate_panels: Dictionary = {}   # gate id -> Node3D
var ice_dam: Node3D
var wheel: Node3D
var lift_platform: Node3D
var wheel_speed := 0.0

func build() -> void:
	r.add_zone("The Eastern Hospice", Vector3(34, -10, -44), Vector3(60, 30, -20))
	r.add_zone("The Frozen Aqueduct", Vector3(60, -14, -26), Vector3(96, 30, 2))
	r.add_zone("The Hospice Cellar", Vector3(38, CELLAR_FLOOR - 2, -40), Vector3(54, CELLAR_FLOOR + 5, -26))
	_build_hospice()
	call_deferred("_reskin_river_ice")
	_build_cellar()
	_build_aqueduct()
	_build_aetherion_lift()
	_build_ashen_portal()
	refresh()

# ================================================================================ HOSPICE =====
## Region pass 5: the imported terrain's frozen river used a flat cyan material; give it the kit's
## ice (cloudy, cracked, world-triplanar). Deferred so the terrain scene is in the tree.
func _reskin_river_ice() -> void:
	var river := ShaderMaterial.new()
	river.shader = load("res://assets/shaders/river_ice.gdshader")
	for n in get_tree().root.find_children("RiverIce*", "MeshInstance3D", true, false):
		preload("res://scripts/world/sanctuary/ice_shelf.gd").close(self, n, k.gy, river)
	if OS.get_cmdline_user_args().has("--no-region-kit"):
		return
	for n in get_tree().root.find_children("RiverIce*", "MeshInstance3D", true, false):
		(n as MeshInstance3D).material_override = river
	for part in ["FrozenWaterfall*", "FrozenSinkholeIce*"]:      # the same flat blue, on the falls and in the sinkhole
		for n in get_tree().root.find_children(part, "MeshInstance3D", true, false):
			(n as MeshInstance3D).material_override = k.m("ice")
	# The pond behind the bastion came from the same terrain and was still a flat blue sheet.
	# It lies in the green, so it is dark standing water now, carried out to its banks.
	var pond := ShaderMaterial.new()
	pond.shader = load("res://assets/shaders/indoor_water.gdshader")
	pond.set_shader_parameter("deep_col", Color(0.015, 0.035, 0.03))
	pond.set_shader_parameter("shallow_col", Color(0.1, 0.13, 0.08))
	for n in get_tree().root.find_children("FrozenPondIce*", "MeshInstance3D", true, false):
		preload("res://scripts/world/sanctuary/ice_shelf.gd").close(self, n, k.gy, pond)
		(n as MeshInstance3D).material_override = pond

func _build_hospice() -> void:
	var c := Vector3(HOSPICE_C.x, H_FLOOR, HOSPICE_C.z)
	k.box(self, Vector3(18.0, 4.0, 13.0), c + Vector3(0.0, -2.0, 0.0), k.m("granite_dark"))
	k.stairs(self, Vector3(c.x, k.gy(c.x, -22.0), -22.0), Vector3(c.x, H_FLOOR, -25.4), 4.0, k.m("paving"))
	# Ward: 16 x 11, door south toward the road, warm windows, pitched roof.
	k.room_opts = {"vault": false, "slab": "ik_planks"}
	k.room(self, c, Vector3(15.0, 4.6, 10.0), k.m("granite_pale"), k.m("wood"), [{"side": "s", "center": 0.0, "width": 2.4, "height": 3.2}], true, 0.8, k.m("wood"))
	var roof_from := get_child_count()
	k.roof_ridge(self, c + Vector3(0.0, 5.0, 0.0), 17.5, 12.5, 3.2, k.m("roof"))
	if Monuments.SR("sr_hospice_dress"):
		# Region pass: buttresses, a snow-laden slate roof, the bell-cote and a porch.
		for i in range(roof_from, get_child_count()):
			var rn := get_child(i)
			if rn is MeshInstance3D:
				(rn as MeshInstance3D).visible = false
		Monuments.place(self, "sr_hospice_dress", c, 0.0, 1.0)
		# Region pass 5: the blank gable-end walls get buttresses, a chimney breast and windows.
		if Monuments.SR("sr_hospice_end"):
			Monuments.place(self, "sr_hospice_end", c + Vector3(7.9, 0.0, 0.0), -90.0, 1.0)
			Monuments.place(self, "sr_hospice_end", c + Vector3(-7.9, 0.0, 0.0), 90.0, 1.0)
			# Region pass 6: the long north wall was blank too (seen from the aqueduct path).
			var rear := Monuments.place(self, "sr_hospice_end", c + Vector3(0.0, 0.0, -5.4), 0.0, 1.0)
			if rear != null:
				rear.scale = Vector3(1.5, 0.62, 1.0)
	for wx in [-5.0, -2.5, 2.5, 5.0]:
		k.box(self, Vector3(1.0, 1.3, 0.12), c + Vector3(wx, 2.4, 5.45), Land.Interior.mat("ik_window", "sanctuary") if Land.on() else k.m("glow_warm"), false)
		if Land.on():   # frame and glazing bars: a bare lit panel read as a placeholder up close
			var wood: Material = Land.Interior.mat("ik_wood", "sanctuary")
			for bar in [[-0.54, 0.0, 0.12, 1.5], [0.54, 0.0, 0.12, 1.5], [0.0, 0.7, 1.2, 0.12], [0.0, 0.0, 0.06, 1.3], [0.0, 0.22, 1.0, 0.06], [0.0, -0.22, 1.0, 0.06]]:
				k.box(self, Vector3(bar[2], bar[3], 0.1), c + Vector3(wx + bar[0], 2.4 + bar[1], 5.53), wood, false)
		k.box(self, Vector3(1.3, 0.14, 0.3), c + Vector3(wx, 1.68, 5.55), k.m("wood_pale"), false)   # sill
	# The hospice is the one warm place left: a lantern porch, herb beds, linen drying on a line.
	k.box(self, Vector3(4.2, 0.2, 2.2), c + Vector3(0.0, 3.5, 6.3), k.m("wood"), false)
	for px in [-1.8, 1.8]:
		k.box(self, Vector3(0.22, 3.5, 0.22), c + Vector3(px, 1.75, 7.3), k.m("wood"))
	k.lantern_post(self, c + Vector3(2.6, 0.0, 7.6))
	k.light(self, c + Vector3(0.0, 2.8, 7.0), Color("#ffb060"), 1.1, 9.0)
	for i in range(3):
		var hb := c + Vector3(-7.0 + i * 1.6, 0.0, 8.6)
		k.box(self, Vector3(1.3, 0.4, 0.9), hb + Vector3(0.0, 0.2, 0.0), k.m("wood"), false)
		if Land.on():
			k.box(self, Vector3(1.14, 0.1, 0.74), hb + Vector3(0.0, 0.38, 0.0), k.flat(Color("#3a2a1c"), 1.0), false)
			_herbs(hb + Vector3(0.0, 0.42, 0.0), i)
		else:
			k.box(self, Vector3(1.1, 0.3, 0.7), hb + Vector3(0.0, 0.5, 0.0), k.flat(Color("#4f7a3a"), 0.9), false)
	k.box(self, Vector3(0.08, 2.2, 0.08), c + Vector3(4.0, 1.1, 9.4), k.m("wood"), false)
	k.box(self, Vector3(0.08, 2.2, 0.08), c + Vector3(8.0, 1.1, 9.4), k.m("wood"), false)
	k.box(self, Vector3(4.0, 0.03, 0.03), c + Vector3(6.0, 2.1, 9.4), k.m("iron"), false)
	for j in range(3):
		_linen(c + Vector3(4.8 + j * 1.2, 2.1, 9.4), 0.95, 1.15 + 0.12 * float(j % 2), float(j))
	# Cots, hearth, shelves.
	var ward: bool = k.InteriorArt.on()
	if ward:
		Interiors.ward(k, self, c)
	for i in range(0 if ward else 5):
		var bp := c + Vector3(-6.0 + i * 2.8, 0.0, -3.2)
		k.box(self, Vector3(1.0, 0.5, 2.1), bp + Vector3(0.0, 0.25, 0.0), k.m("wood_pale"), true)
		k.box(self, Vector3(0.9, 0.12, 1.9), bp + Vector3(0.0, 0.56, 0.0), k.m("cloth_pale"), false)
	if not ward:
		k.box(self, Vector3(2.4, 2.4, 1.0), c + Vector3(6.2, 1.2, 0.5), k.m("granite_dark"))
		k.box(self, Vector3(1.2, 0.8, 0.3), c + Vector3(6.2, 0.6, 0.0), k.m("glow_warm"), false)
	k.light(self, c + Vector3(5.6, 1.2, 0.0), Color("#ff9a4a"), 1.4, 8.0, true)
	k.light(self, c + Vector3(-3.0, 3.6, 1.0), Color("#ffb060"), 0.7, 9.0)
	for i in range(0 if ward else 3):
		k.box(self, Vector3(2.0, 0.1, 0.5), c + Vector3(-6.6, 0.7 + i * 0.7, 4.6), k.m("shelf"), false)
		k.box(self, Vector3(1.6, 0.35, 0.3), c + Vector3(-6.6, 0.95 + i * 0.7, 4.6), k.m("parchment"), false)
	r.record(self, c + Vector3(-4.6, 0.0, 3.2), "maren_1", "lectern", 180.0)
	# Joric Fen, the last quartermaster, by the hearth.
	joric = r.npc_figure(self, c + Vector3(3.6, 0.0, 1.0), 90.0, "joric")
	r.interact(self, c + Vector3(2.4, 0.0, 1.0), "Talk to", "Joric Fen", func(gm): gm.start_dialogue("joric"), {"id": "npc:joric", "radius": 2.6, "height": 2.6, "color": Color("#ffcf8a")})
	# Cellar hatch.
	k.box(self, Vector3(1.6, 0.1, 1.6), c + Vector3(-1.0, 0.05, 1.8), k.m("wood"), false)
	r.interact(self, c + Vector3(-1.0, 0.0, 1.8), "Descend", "into the supply cellar", func(gm):
		gm.fade_transition(func(): gm._place_player(Vector3(46.0, CELLAR_FLOOR + 1.0, -30.0), PI)), {
		"id": "hospice:cellar", "height": 1.2,
		"condition": func() -> bool: return GameState.has_item("key.supply_cellar"),
		"blocked": "The cellar hatch is locked. Joric keeps the key."})
	r.waystone(self, k.seat(Vector3(38.0, 0.0, -20.0)), -90.0, "The Eastern Hospice")
	# Garden of small graves for the patients who did not recover.
	for i in range(6):
		var gp := k.seat(Vector3(54.0 + (i % 3) * 1.8, 0.0, -24.0 - (i / 3) * 2.4))
		k.box(self, Vector3(0.7, 0.9, 0.2), gp + Vector3(0.0, 0.4, 0.0), k.m("granite_pale"), true, Vector3(0, 0, float(i * 3 - 6)))
	k.lantern_post(self, k.seat(Vector3(42.0, 0.0, -22.5)), 0.8)

## A sheet hung over the line: folds deepen toward the hem, which sags a little.
func _linen(top: Vector3, w: float, h: float, sd: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := 14
	var ny := 8
	var at := func(i: int, q: int) -> Vector3:
		var u := float(i) / nx
		var v := float(q) / ny
		return Vector3((u - 0.5) * w * (1.0 - 0.06 * v), -v * h - 0.05 * sin(u * PI) * v, sin(u * 13.0 + sd * 2.1) * 0.055 * v + sin(u * 5.0 + sd) * 0.06 * v)
	for i in nx:
		for q in ny:
			for e in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				st.set_smooth_group(0)
				st.add_vertex(at.call(i + e[0], q + e[1]))
	st.index()
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.albedo_color = [Color("#c9bda2"), Color("#b9a98a"), Color("#a9a79c")][int(sd) % 3]
	m.roughness = 0.95
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.position = top
	add_child(mi)

## One planted herb bed as a single mesh: rows of leafy tufts.
func _herbs(at: Vector3, bed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 410 + bed
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ix in range(4):
		for iz in range(3):
			var o := Vector3(-0.42 + ix * 0.28 + rng.randf_range(-0.04, 0.04), 0.0, -0.24 + iz * 0.24 + rng.randf_range(-0.03, 0.03))
			var tall: float = rng.randf_range(0.24, 0.4) * [1.0, 1.35, 0.8][bed % 3]
			for l in range(8):
				var a := TAU * l / 8.0 + rng.randf_range(-0.3, 0.3)
				var d := Vector3(cos(a), 0.0, sin(a))
				var w := Vector3(-d.z, 0.0, d.x) * 0.035
				var mid := o + d * 0.07 + Vector3(0.0, tall * 0.6, 0.0)
				var tip := o + d * rng.randf_range(0.13, 0.2) + Vector3(0.0, tall * rng.randf_range(0.75, 1.0), 0.0)
				for tri in [[o - w * 0.4, o + w * 0.4, mid + w], [o - w * 0.4, mid + w, mid - w], [mid - w, mid + w, tip]]:
					for order in [[0, 1, 2], [0, 2, 1]]:
						for q in order:
							st.set_normal((d * 0.4 + Vector3.UP).normalized())
							st.add_vertex(tri[q])
	var mi := MeshInstance3D.new()
	mi.name = "HerbBed%d" % bed
	mi.mesh = st.commit()
	mi.material_override = Land.Interior.mat("ik_herb", "sanctuary")
	mi.position = at
	add_child(mi)

func _build_cellar() -> void:
	var c := Vector3(46.0, CELLAR_FLOOR, -33.0)
	k.room(self, c, Vector3(10.0, 3.6, 8.0), k.m("archive"), k.m("paving"), [], true, 1.0)
	k.light(self, c + Vector3(0.0, 3.0, 0.0), Color("#ffb060"), 1.0, 9.0)
	var stores: bool = k.InteriorArt.on()
	if stores:
		Interiors.cellar(k, self, c)
	for i in range(0 if stores else 4):
		k.box(self, Vector3(1.2, 0.9, 1.2), c + Vector3(-3.8 + i * 1.5, 0.45, -3.0), k.m("wood"), true)
	if not stores:
		k.box(self, Vector3(0.9, 1.6, 0.9), c + Vector3(3.6, 0.8, 2.6), k.m("wood"), true)
	r.record(self, c + Vector3(2.0, 0.0, -2.4), "hospice_cellar_ledger", "lectern", 0.0)
	r.interact(self, c + Vector3(-2.0, 0.0, 1.5), "Open", "the supply crate", func(gm): r.give("consumable.ember_draught", 3), {"id": "chest.hospice_cellar", "one_shot": true, "consumed_flag": "chest.hospice_cellar"})
	r.interact(self, c + Vector3(0.0, 0.0, 3.0), "Climb", "back up to the hospice", func(gm):
		gm.fade_transition(func(): gm._place_player(Vector3(45.0, H_FLOOR + 1.0, -30.2), PI)), {"id": "hospice:cellar_up"})

# ================================================================================ AQUEDUCT ====
func _build_aqueduct() -> void:
	var granite: Material = k.m("granite")
	var x0 := 60.0
	var x1 := 92.0
	# Piers down to the ravine floor and arches between them.
	for px in [64.0, 70.0, 76.0, 82.0, 88.0]:
		var base := minf(k.gy(px, DECK_Z - 1.5), k.gy(px, DECK_Z + 1.5)) - 0.6
		var pier: MeshInstance3D = k.box(self, Vector3(1.8, DECK_Y - base, 4.2), Vector3(px, (DECK_Y + base) * 0.5, DECK_Z), granite)
		pier.visible = not Land.on()
	for ax in [67.0, 73.0, 79.0, 85.0]:
		if not Land.on():
			k.box(self, Vector3(4.4, 1.2, 4.2), Vector3(ax, DECK_Y - 1.6, DECK_Z), k.m("granite_pale"), false)
	if Land.on():
		# The Order's arches, one leg on each old pier (the piers keep their colliders).
		for ax in [61.0, 67.0, 73.0, 79.0, 85.0, 91.0]:
			var bay: Node3D = CourtArt.piece(self, "hc_aqueduct", Vector3(ax, DECK_Y - 0.75 - 15.0 * 0.86, DECK_Z))
			if bay != null:
				bay.scale = Vector3(0.75, 0.86, 1.27)
	# Deck: walkway (south half) and the water channel (north half) behind a low parapet.
	k.box(self, Vector3(x1 - x0, 0.8, 4.4), Vector3((x0 + x1) * 0.5, DECK_Y - 0.4, DECK_Z), k.m("paving"))
	k.box(self, Vector3(x1 - x0, 0.6, 0.3), Vector3((x0 + x1) * 0.5, DECK_Y + 0.3, DECK_Z - 2.1), granite)
	k.box(self, Vector3(x1 - x0, 0.5, 0.25), Vector3((x0 + x1) * 0.5, DECK_Y + 0.25, DECK_Z - 0.4), granite, false)
	k.box(self, Vector3(x1 - x0, 1.0, 0.3), Vector3((x0 + x1) * 0.5, DECK_Y + 0.5, DECK_Z + 2.1), granite)
	k.collider(self, Vector3(x1 - x0, 1.2, 1.6), Vector3((x0 + x1) * 0.5, DECK_Y + 0.6, DECK_Z - 1.3))
	# Access stairs at both ends.
	k.stairs(self, Vector3(53.0, k.gy(53.0, DECK_Z + 1.0), DECK_Z + 1.0), Vector3(60.2, DECK_Y, DECK_Z + 1.0), 2.4, k.m("granite_pale"))
	k.stairs(self, Vector3(97.0, k.gy(97.0, DECK_Z + 1.0), DECK_Z + 1.0), Vector3(91.8, DECK_Y, DECK_Z + 1.0), 2.4, k.m("granite_pale"))
	k.sign_text(self, Vector3(60.4, DECK_Y + 2.4, DECK_Z + 2.4), -90.0, "THE FROZEN AQUEDUCT", 40, Color("#bcd8ec"))
	r.record(self, Vector3(57.0, k.gy(57.0, DECK_Z + 3.0), DECK_Z + 3.4), "aqueduct_plaque", "plaque", 180.0)
	# Water channel segments: source->A, A->B, B->C, C->wheel chute, plus spills.
	water_nodes["source"] = _water_strip(Vector3(90.0, DECK_Y + 0.12, DECK_Z - 1.3), 4.0)
	water_nodes["ab"] = _water_strip(Vector3(83.5, DECK_Y + 0.12, DECK_Z - 1.3), 7.0)
	water_nodes["bc"] = _water_strip(Vector3(73.0, DECK_Y + 0.12, DECK_Z - 1.3), 14.0)
	var conduit := Node3D.new()
	add_child(conduit)
	k.box(conduit, Vector3(0.9, 8.0, 0.9), Vector3(87.0, DECK_Y - 4.0, DECK_Z - 2.8), k.m("water"), false)
	water_nodes["conduit"] = conduit
	var spill := Node3D.new()
	add_child(spill)
	k.box(spill, Vector3(1.2, 11.0, 0.3), Vector3(80.0, DECK_Y - 5.5, DECK_Z - 2.6), k.m("water"), false, Vector3(8, 0, 0))
	water_nodes["spill"] = spill
	var chute := Node3D.new()
	add_child(chute)
	k.box(chute, Vector3(0.9, 0.2, 8.0), Vector3(66.0, DECK_Y - 4.0, DECK_Z - 5.0), k.m("water"), false, Vector3(-45, 0, 0))
	water_nodes["chute"] = chute
	# The ice dam at the source end: must be broken before anything flows.
	ice_dam = Node3D.new()
	add_child(ice_dam)
	k.box(ice_dam, Vector3(2.0, 1.6, 1.8), Vector3(91.0, DECK_Y + 0.8, DECK_Z - 1.3), k.m("ice"), true, Vector3(0, 10, 6))
	k.box(ice_dam, Vector3(1.4, 1.1, 1.4), Vector3(89.8, DECK_Y + 0.5, DECK_Z - 1.1), k.m("ice"), false, Vector3(12, -8, 0))
	r.interact(self, Vector3(89.6, DECK_Y, DECK_Z + 0.6), "Break", "the ice dam with Varynth", func(gm): _break_ice(), {"id": "aqueduct:ice", "radius": 2.6,
		"condition": func() -> bool: return not GameState.has_flag("aqueduct.ice_broken")})
	# Gates.
	for id in GATES:
		var def: Dictionary = GATES[id]
		var gx: float = def["x"]
		var frame := Vector3(gx, DECK_Y, DECK_Z - 1.3)
		for s in [-1.0, 1.0]:
			k.box(self, Vector3(0.3, 2.4, 0.3), frame + Vector3(0.0, 1.2, s * 0.85), k.m("iron"), false)
		k.box(self, Vector3(0.3, 0.3, 2.0), frame + Vector3(0.0, 2.4, 0.0), k.m("iron"), false)
		var panel := Node3D.new()
		panel.position = frame
		add_child(panel)
		k.box(panel, Vector3(0.2, 1.0, 1.5), Vector3(0.0, 0.5, 0.0), k.m("wood"), false)
		gate_panels[id] = panel
		var wheel_pos := Vector3(gx, DECK_Y, DECK_Z + 0.7)
		k.cyl(self, 0.5, 0.5, 0.12, wheel_pos + Vector3(0.0, 1.1, 0.0), k.m("bronze"), false, 10, Vector3(90, 0, 0))
		k.box(self, Vector3(0.12, 1.0, 0.12), wheel_pos + Vector3(0.0, 0.5, 0.0), k.m("iron"), false)
		var gid: String = id
		r.interact(self, wheel_pos, "Turn", def["name"], func(gm): _turn_gate(gid), {"id": "aqueduct:gate_" + gid, "radius": 1.6, "height": 1.9, "color": Color("#9fd0ff")})
	# Waterwheel and race on the ravine floor below the west end.
	var wp := Vector3(66.5, k.gy(66.5, DECK_Z - 6.0) + 3.4, DECK_Z - 6.0)
	wheel = Node3D.new()
	wheel.position = wp
	add_child(wheel)
	k.cyl(wheel, 0.5, 0.5, 1.4, Vector3.ZERO, k.m("iron"), false, 8, Vector3(90, 0, 0))
	for i in range(8):
		var spoke := Node3D.new()
		spoke.rotation_degrees.z = i * 22.5
		wheel.add_child(spoke)
		k.box(spoke, Vector3(6.4, 0.25, 0.25), Vector3.ZERO, k.m("wood"), false)
		k.box(spoke, Vector3(0.25, 0.9, 1.3), Vector3(3.1, 0.0, 0.0), k.m("wood_pale"), false)
	k.box(self, Vector3(0.6, 4.0, 3.0), wp + Vector3(0.0, -1.8, 1.0), k.m("granite"), true)
	# Ravine lift: a cage that rides between the deck and the ravine floor once the wheel turns.
	var lift_x := 72.0
	lift_platform = Node3D.new()
	lift_platform.position = Vector3(lift_x, DECK_Y, DECK_Z + 3.6)
	add_child(lift_platform)
	k.box(lift_platform, Vector3(2.6, 0.25, 2.6), Vector3.ZERO, k.m("wood"), true)
	for sx in [-1.2, 1.2]:
		k.box(lift_platform, Vector3(0.12, 2.2, 0.12), Vector3(sx, 1.1, 1.2), k.m("iron"), false)
	for sx in [-1.6, 1.6]:
		k.box(self, Vector3(0.4, DECK_Y - RAVINE_FLOOR.y + 4.0, 0.4), Vector3(lift_x + sx, (DECK_Y + RAVINE_FLOOR.y) * 0.5 + 2.0, DECK_Z + 4.9), k.m("iron"))
	k.box(self, Vector3(3.6, 0.4, 0.4), Vector3(lift_x, DECK_Y + 4.0, DECK_Z + 4.9), k.m("iron"), false)
	k.box(self, Vector3(3.0, 0.5, 1.4), Vector3(lift_x, DECK_Y - 0.25, DECK_Z + 2.4), k.m("paving"))
	var floor_y := k.gy(lift_x, DECK_Z + 3.6)
	# The maintenance ladder: anyone who drops into the ravine before the wheel runs can climb out.
	var lad := Vector3(LADDER_X, k.gy(LADDER_X, DECK_Z + 2.8) - 0.1, DECK_Z + 2.8)
	r.ladder(self, lad, Vector3(LADDER_X, DECK_Y, DECK_Z + 1.7), Vector3(0, 0, -1), "the aqueduct ladder")
	k.lantern_post(self, k.seat(Vector3(LADDER_X + 1.6, 0.0, DECK_Z + 4.0)), 0.9)
	r.interact(self, Vector3(lift_x, DECK_Y, DECK_Z + 2.6), "Ride", "the ravine lift down", func(gm): _ride_lift(true), {"id": "aqueduct:lift_down", "radius": 2.0,
		"condition": func() -> bool: return GameState.has_flag("puzzle.aqueduct.solved"),
		"blocked": "The lift cage is chained to the wheel. The wheel is still."})
	r.interact(self, Vector3(lift_x, floor_y, DECK_Z + 2.4), "Ride", "the ravine lift up", func(gm): _ride_lift(false), {"id": "aqueduct:lift_up", "radius": 2.4,
		"condition": func() -> bool: return GameState.has_flag("puzzle.aqueduct.solved"),
		"blocked": "The lift cage hangs above, chained to a still wheel."})
	# The drained culvert in the ravine wall: the back door into the Archive's lower gallery.
	# (It stood free in the stream, a slab with a grate on it. The wall is the west bank: its mouth looks east, the rest is in the hill.)
	var cp := Vector3(70.3, k.gy(70.3, DECK_Z + 9.0) - 0.1, DECK_Z + 9.0)
	k.box(self, Vector3(6.4, 4.2, 4.4), cp + Vector3(-3.0, 1.9, 0.0), k.m("granite"))
	k.box(self, Vector3(0.7, 0.5, 5.0), cp + Vector3(0.05, 4.1, 0.0), k.m("granite"), false)
	k.box(self, Vector3(0.2, 2.8, 2.4), cp + Vector3(0.14, 1.4, 0.0), k.m("black"), false)
	r.door(self, "archive_culvert", cp + Vector3(0.32, 0.0, 0.0), 90.0, Vector3(2.6, 3.0, 0.3), k.m("iron"), k.m("iron"), "lift")
	r.interact(self, cp + Vector3(1.4, 0.0, 0.0), "Enter", "the culvert", func(gm):
		gm.fade_transition(func(): gm._place_player(Vector3(27.0, -23.5 + 1.0, 63.5), -PI * 0.5)), {
		"id": "archive:culvert_out",
		"condition": func() -> bool: return r.door_open("archive_culvert"),
		"blocked": "A grate bars the culvert from the inside. Water once ran out of here from the Archive."})

func _water_strip(center: Vector3, length: float) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	k.box(n, Vector3(length, 0.15, 1.2), center, k.m("water"), false)
	return n

func _gate(id: String) -> int:
	return int(GameState.get_flag("aqueduct.gate." + id, GATES[id]["start"]))

func _turn_gate(id: String) -> void:
	var v := (_gate(id) + 1) % 3
	GameState.set_flag("aqueduct.gate." + id, v)
	g.play_rumble()
	var labels: Array = GATES[id]["labels"]
	g.show_toast(String(GATES[id]["name"]) + ": " + String(labels[v]), Color("#bcd8ec"))
	_update_flow(true)

func _break_ice() -> void:
	g._trigger_kael_action("slash", 0.32)
	g._fx_spawn("hitflash", Vector3(90.5, DECK_Y + 0.6, DECK_Z - 1.3), g._feet(g.player), {"size": 1.2})
	GameState.set_flag("aqueduct.ice_broken")
	g.show_toast("The ice dam cracks and slides into the channel. Meltwater begins to move.", Color("#bcd8ec"))
	_update_flow(true)

## Flow model: source (if the ice is broken) -> gate A. A=1 sends it down the archive conduit,
## A=2 into the high channel. At B, 1 spills it into the ravine, 2 sends it on to C.
## C=1 gives a trickle that cannot turn the wheel, C=2 turns it.
func _update_flow(live: bool) -> void:
	var src := GameState.has_flag("aqueduct.ice_broken")
	var a := _gate("a")
	var b := _gate("b")
	var c := _gate("c")
	var in_channel := src and a == 2
	var past_b := in_channel and b == 2
	var to_wheel := past_b and c >= 1
	(water_nodes["source"] as Node3D).visible = src
	(water_nodes["conduit"] as Node3D).visible = src and a == 1
	(water_nodes["ab"] as Node3D).visible = in_channel
	(water_nodes["spill"] as Node3D).visible = in_channel and b == 1
	(water_nodes["bc"] as Node3D).visible = past_b
	(water_nodes["chute"] as Node3D).visible = to_wheel
	(water_nodes["chute"] as Node3D).scale = Vector3(1.0, 1.0 if c == 2 else 0.4, 1.0)
	for id in gate_panels:
		var p: Node3D = gate_panels[id]
		p.position.y = DECK_Y + float(_gate(id)) * 0.45
	if ice_dam != null:
		ice_dam.visible = not src
		if src:
			for ch in ice_dam.get_children():
				if ch is StaticBody3D:
					ch.queue_free()
	var solved := src and a == 2 and b == 2 and c == 2
	wheel_speed = 1.2 if solved else (0.15 if to_wheel else 0.0)
	if solved and not GameState.has_flag("puzzle.aqueduct.solved"):
		GameState.set_flag("puzzle.aqueduct.solved")
		GameState.set_flag("archive.gallery.drained")
		if live:
			g.play_chime(0.6)
			g.show_toast("The wheel takes the full race and turns. Far below, something in the Archive drains with a long sigh.", Color("#bcd8ec"), 6.0)
	elif live and to_wheel and c == 1:
		g.show_toast("A thin race reaches the wheel. It creaks, but will not turn.")
	elif live and src and a == 1:
		g.show_toast("The water pours down the archive conduit, into the dark under the valley.")

func _ride_lift(down: bool) -> void:
	var top := Vector3(lift_platform.position.x, DECK_Y + 1.0, lift_platform.position.z)
	var bottom := Vector3(top.x, k.gy(top.x, top.z) + 1.0, top.z)
	if down:
		lift_platform.position.y = DECK_Y
		g.player.global_position = Vector3(top.x, DECK_Y + 1.1, top.z)
		g.play_motion([bottom], 3.0, func():
			GameState.set_flag("shortcut.ravine_lift.used")
			g.play_motion([bottom + Vector3(0.0, 0.0, -1.8)], 0.5), [lift_platform], Vector3(0, 0, -1))
	else:
		lift_platform.position.y = bottom.y - 1.0
		g.player.global_position = bottom + Vector3(0.0, 0.1, 0.0)
		g.play_motion([top], 3.0, func():
			GameState.set_flag("shortcut.ravine_lift.used")
			g.play_motion([top + Vector3(0.0, 0.0, -2.3)], 0.5), [lift_platform], Vector3(0, 0, -1))
	g.play_rumble()

func tick(delta: float) -> void:
	if wheel != null and wheel_speed > 0.0:
		wheel.rotation.z -= wheel_speed * delta

# ================================================================================ FUTURE ROUTES
func _build_aetherion_lift() -> void:
	if preload("res://scripts/world/aetherion/aetherion_region.gd").wanted():
		var tower: Node3D = load("res://scripts/world/aetherion/silverspine_lift.gd").new()
		tower.name = "SilverspineLift"
		tower.set("r", r)
		tower.set("k", k)
		tower.set("g", g)
		add_child(tower)
		tower.build()
		lift_tower = tower
		return
	var b := Vector3(98.0, k.gy(98.0, -4.0) - 0.1, -4.0)
	for sz in [-2.2, 2.2]:
		k.box(self, Vector3(0.8, 26.0, 0.8), b + Vector3(-1.5, 13.0, sz), k.m("iron"))
		k.box(self, Vector3(0.8, 26.0, 0.8), b + Vector3(1.5, 13.0, sz), k.m("iron"))
	k.box(self, Vector3(4.0, 0.8, 5.2), b + Vector3(0.0, 26.0, 0.0), k.m("iron"), false)
	k.cyl(self, 1.4, 1.4, 0.4, b + Vector3(0.0, 27.0, 0.0), k.m("bronze"), false, 12, Vector3(90, 0, 0))
	k.box(self, Vector3(3.0, 0.3, 4.0), b + Vector3(0.0, 0.15, 0.0), k.m("bronze"), true)
	k.box(self, Vector3(0.1, 22.0, 0.1), b + Vector3(0.0, 12.0, 1.0), k.m("iron"), false)
	k.box(self, Vector3(1.2, 1.2, 1.2), b + Vector3(-1.0, 3.0, -1.8), k.m("ice"), false, Vector3(20, 30, 0))
	k.sign_text(self, b + Vector3(-2.2, 3.6, 0.0), -90.0, "THE SILVERSPINE LIFT\nTO AETHERION", 36, Color("#bcd8ec"))
	r.interact(self, b + Vector3(-2.2, 0.0, 0.0), "Examine", "the Silverspine lift", func(gm): gm.show_record("aetherion_lift"), {"id": "route:aetherion", "color": Color("#9fd0ff")})

## The seal was the Warden's to keep: it goes with him.
func _vent_open() -> bool:
	return GameState.has_flag("boss.warden.defeated") and r.game.far_wanted("ashen")

func _build_ashen_portal() -> void:
	var p := Vector3(66.0, k.gy(66.0, 88.5) - 0.2, 88.5)
	k.box(self, Vector3(9.0, 9.0, 3.0), p + Vector3(0.0, 4.5, 2.0), k.m("granite_dark"))
	k.arch(self, p + Vector3(0.0, 0.0, 0.3), 0.0, 4.0, 5.0, 1.4, k.m("granite"), 1.2)
	k.box(self, Vector3(4.0, 5.0, 0.6), p + Vector3(0.0, 2.5, 0.4), k.flat(Color("#1a1210"), 0.9, 0.0, Color("#ff4a1a"), 0.25))
	for i in range(5):
		k.box(self, Vector3(0.08, 2.0 + i * 0.3, 0.05), p + Vector3(-1.4 + i * 0.7, 2.4, 0.05), k.m("glow_red"), false, Vector3(0, 0, float(i * 9 - 18)))
	k.light(self, p + Vector3(0.0, 2.0, -1.5), Color("#ff6a3a"), 1.0, 8.0)
	k.sign_text(self, p + Vector3(0.0, 6.4, -0.6), 180.0, "THE SOUTHERN VENT ROAD\nTO THE ASHEN REACH", 36, Color("#ffb08a"))
	r.interact(self, p + Vector3(0.0, 0.0, -1.6), "Examine", "the sealed vent road", func(gm): gm.show_record("ashen_door"), {"id": "route:ashen", "color": Color("#ff8a5a"), "condition": func(): return not _vent_open()})
	r.interact(self, p + Vector3(0.0, 0.0, -1.6), "Take", "the vent road to Ashen Reach", func(gm): gm.go_far("ashen"), {"id": "route:ashen_go", "radius": 3.0, "color": Color("#ff8a5a"), "condition": _vent_open})

func refresh() -> void:
	if lift_tower != null:
		lift_tower.refresh()
	_update_flow(false)
	if GameState.has_flag("aqueduct.ice_broken") and ice_dam != null:
		ice_dam.visible = false
