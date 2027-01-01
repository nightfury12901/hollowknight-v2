extends Node3D
## The Guardian's Sanctum (floor y = -24) beneath the courtyard: seven pillars, Guardian Ilyra,
## the trial (Varynth sheathed, seven pillars answered, corruption wisps), the optional
## non-lethal duel, the threshold mechanism that opens the Ancient Way and the Vareth Waygate,
## the lift to the courtyard, and the sealed stair to the Hollow Depths.

const FS := -24.0
const C := Vector3(0.0, FS, 4.0)
const PILLAR_NAMES := ["ARDEN", "TAMSIN", "HESK", "ORREL", "CORVANE", "LISS", "THE SEVENTH"]
const LIFT := Vector3(10.0, FS, 14.0)

const RegionScript := preload("res://scripts/world/sanctuary/sanctuary_region.gd")
const KitScript := preload("res://scripts/world/sanctuary/kit.gd")
const Monuments := preload("res://scripts/world/sanctuary/monuments.gd")
const ScanReskin := preload("res://scripts/world/sanctuary/scan_reskin.gd")
## The hall was rebuilt around the Guardian: 30 x 20 x 40 m, the colossus at the north end.
const HALL := Vector3(0.0, FS, -1.0)
const Hero := preload("res://scripts/world/hero_set.gd")
const Land := preload("res://scripts/world/region_landmarks.gd")
const P0 := Vector3(0.0, FS, 0.0)          # centre of the pillar ring and the floor seal
const COLOSSUS := Vector3(0.0, FS, -15.2)

var _locked := false
var r: RegionScript
var k: KitScript
var g

var ilyra: Node3D
var pillar_lights: Array = []
var wisps: Array = []
var wisp_t := 0.0

func build() -> void:
	r.add_zone("The Guardian's Sanctum", Vector3(-16, -30, -22), Vector3(16, -4, 20))
	k.room(self, HALL, Vector3(30.0, 20.0, 40.0), k.m("granite_dark"), k.m("paving"), [
		{"side": "s", "center": -5.0, "width": 3.0, "height": 6.0},
		{"side": "w", "center": 5.0, "width": 3.0, "height": 4.5},
	], true, 1.0, k.m("archive_dark"))
	# v3: the processional stair is the same worn limestone as the hall floor.
	var stair_mat: Material = k.m("paving")
	if V3():
		var sm := ScanReskin.monument_material("sv_lime_dark", Color("#8e8370"))
		if sm != null:
			stair_mat = sm
	k.stairs(self, Vector3(-5.0, FS, 12.6), Vector3(-5.0, FS + 2.0, 19.2), 3.0, stair_mat)
	k.box(self, Vector3(3.2, 2.0, 1.2), Vector3(-5.0, FS + 1.0, 19.4), stair_mat)
	_build_hall_architecture()
	# The entrance from the archive stair is framed by an Order portal facing the Guardian.
	if not V3() and Monuments.place(self, "portal", Vector3(-5.0, FS, 18.15), 0.0, 0.55) != null:
		for side in [-1.0, 1.0]:
			k.light(self, Vector3(-5.0 + side * 3.1, FS + 2.6, 16.6), Color("#3ad8c8"), 0.5, 5.0)
	if not V2() and Monuments.place(self, "relief", Vector3(14.45, FS, 1.0), 90.0, 0.8) != null:
		k.light(self, Vector3(12.4, FS + 0.8, 1.0), Color("#ffc890"), 0.6, 6.0)
	# The Guardian colossus: the Order's oath made stone, chained, a crown of seven blades.
	# The crowned, faceless woman now stands there; `--old-statue` brings the first one back.
	var queen := Monuments.available("queen") and not "--old-statue" in OS.get_cmdline_user_args()
	var colossus := Monuments.place(self, "queen" if queen else "colossus", COLOSSUS, 0.0 if queen else 180.0, 0.86)
	var colossus_base := k.cyl(self, 5.2, 5.6, 0.6, COLOSSUS + Vector3(0.0, 0.3, 0.0), k.m("granite_pale"), true, 16)
	# Stepped throne platform under the colossus (v2: the moulded dais with its frieze and braziers;
	# v4: the shrine, see _build_shrine_v4).
	if V4():
		colossus_base.visible = false
		_build_shrine_v4()
	elif V2():
		Monuments.place(self, "sv_dais", COLOSSUS, 180.0, 1.0)
		for sx in [-1.0, 1.0]:
			var bl := k.light(self, COLOSSUS + Vector3(sx * 4.6, 1.9, 3.6), Color("#ff9a48"), 2.4, 11.0, sx > 0.0)
			bl.name = "DaisBrazier"
	else:
		k.cyl(self, 6.6, 6.8, 0.25, COLOSSUS + Vector3(0.0, 0.125, 0.0), k.m("granite"), false, 20)
	if colossus != null:
		colossus.position.y += 0.75 if V4() else 0.6
	var oath := k.inscription(self, COLOSSUS + Vector3(0.0, 1.6, 5.45), 0.0, "WHAT WAS SWORN HERE IS KEPT HERE", Vector2(7.6, 0.8), 64)
	if V3():
		oath.shaded = true   # cut letters catch the brazier light instead of glowing
	if V4():
		oath.get_parent().visible = false   # v4 cuts the oath into the shrine's middle riser
		_carve_text(COLOSSUS + Vector3(0.0, 0.375, 5.43), 0.0, "WHAT WAS SWORN HERE IS KEPT HERE", 30, Color("#2e261d"))
	# Light from the oculus: a cold shaft on the colossus, a warm one on the Guardian's dais.
	_spot(COLOSSUS + Vector3(0.0, 19.0, 6.0), COLOSSUS + Vector3(0.0, 9.0, 0.0), Color("#cfe4ff"), 5.5, 32.0, 28.0)
	_spot(Vector3(0.0, FS + 19.0, -6.0), Vector3(0.0, FS, -9.5), Color("#ffd89a"), 3.5, 24.0, 18.0)
	if not V3():
		_shaft(COLOSSUS + Vector3(0.0, 10.0, 3.0), 4.2, 19.0, Color(0.75, 0.85, 1.0, 0.018))
		_shaft(Vector3(0.0, FS + 10.0, -8.0), 2.6, 19.0, Color(1.0, 0.85, 0.55, 0.022))
	k.cyl(self, 3.0, 3.0, 0.1, Vector3(0.0, FS + 19.9, -9.0), k.m("glow_cold"), false, 24)   # oculus
	# Seven pillars of the trial: Order columns with each founder's name carved at eye level.
	pillar_lights.clear()
	for i in range(7):
		# Three a side, the Seventh apart: the processional axis (south) and the dais (north) stay open.
		var a := deg_to_rad([-50.0, -5.0, 40.0, 220.0, 175.0, 130.0, 75.0][i])
		var p := P0 + Vector3(cos(a) * 10.5, 0.0, sin(a) * 10.5)
		var to_c := (P0 - p).normalized()
		var face := rad_to_deg(atan2(to_c.x, to_c.z))
		# Each pillar of the trial is now that founder's blade: a 13 m sword planted in a carved
		# plinth, each with its own guard and pommel; the Seventh's blade is broken.
		var reach := 1.02
		if V4():
			# v4: the plinth is an altar with an offering fire; the founder's blade is held by the
			# founder's statue on the pier behind it and inlaid in the floor beneath it.
			var plinth := Monuments.place(self, "sv4_plinth", p, face, 1.0)
			reach = 1.47
			if Hero.on():   # the plinth keeps its collider; the founder's own carved stone stands there
				Land.hide(plinth)
				Hero.founder_stone(k, self, i, p, face)
				_cut_name(p + to_c * 1.12 + Vector3(0.0, 0.3, 0.0), face, PILLAR_NAMES[i])
			else:
				_cut_name(p + to_c * reach + Vector3(0.0, 1.07, 0.0), face, PILLAR_NAMES[i])
			var al := k.light(self, p + Vector3(0.0, 3.0, 0.0) + to_c * 0.4, Color("#ffac5a"), 1.7, 5.5)
			al.light_volumetric_fog_energy = 0.0
		elif V3():
			# v3: a heptagonal plinth crowded with the founders' candles, the name cut into the
			# face that looks back to the seal, the founder's own sword planted in the socket.
			Monuments.place(self, "sv3_plinth", p, face, 1.0)
			_plant_sword(p + Vector3(0.0, 2.46, 0.0), face, i, 5.0)
			reach = 1.47
			_cut_name(p + to_c * reach + Vector3(0.0, 1.07, 0.0), face, PILLAR_NAMES[i])
			k.light(self, p + Vector3(0.0, 2.6, 0.0) + to_c * 0.6, Color("#ffac5a"), 1.5, 6.5)
		elif V2() and Monuments.available("sv_blade_plinth"):
			# v2: a moulded plinth with a name panel on each face, and the founder's own sword
			# (the same seven designs as the courtyard statues; the Seventh's is broken) planted
			# point-down in it.
			Monuments.place(self, "sv_blade_plinth", p, face, 1.0)
			_plant_sword(p + Vector3(0.0, 2.3, 0.0), face, i, 5.0)
			reach = 1.62
			k.inscription(self, p + to_c * reach + Vector3(0.0, 1.11, 0.0), face, PILLAR_NAMES[i], Vector2(1.9, 0.5), 70, Color("#e8dcc0"), k.m("granite_dark"), 0.05)
			k.light(self, p + to_c * 3.0 + Vector3(0.0, 0.5, 0.0), Color("#cfdcf0"), 0.55, 10.0)
		elif Monuments.place(self, "blade_" + str(i), p, face, 0.75) != null:
			reach = 2.08
			k.inscription(self, p + to_c * reach + Vector3(0.0, 1.0, 0.0), face, PILLAR_NAMES[i], Vector2(2.2, 0.55), 76, Color("#2c261e"), k.m("granite_pale"), 0.3)
			# A cold light grazing up the blade so the steel reads against the dark hall.
			k.light(self, p + to_c * 3.2 + Vector3(0.0, 0.6, 0.0), Color("#cfdcf0"), 0.7, 11.0)
		else:
			if Monuments.place(self, "column", p, 0.0, 1.0) == null:
				k.pillar(self, p, 11.0, 0.7, k.m("granite_pale"), false)
			k.inscription(self, p + to_c * reach + Vector3(0.0, 2.4, 0.0), face, PILLAR_NAMES[i], Vector2(1.5, 0.5), 60)
		var l := k.light(self, p + Vector3(0.0, 4.0, 0.0) + to_c * (reach + 0.6), Color("#ffd27a"), 0.0, 7.0)
		pillar_lights.append(l)
		var idx := i
		r.interact(self, p + to_c * (reach + 0.9), "Answer", "the pillar of " + PILLAR_NAMES[i].capitalize(), func(gm): gm.start_dialogue("pillar_" + str(idx + 1)), {
			"id": "pillar:" + str(i), "radius": 1.9, "height": 2.4,
			"condition": func() -> bool: return GameState.has_flag("trial.started") and not GameState.has_flag("trial.pillar." + str(idx + 1)) and not GameState.has_flag("npc.ilyra.trial_passed"),
			"blocked": "The pillar is silent."})
	# Threshold mechanism: the great seal in the floor (the Order stair to the Hollow Depths),
	# ringed by bronze processional circles.
	if V4():
		if Hero.on():
			Hero.sanctum_floor(k, self, P0)
		else:
			Monuments.place(self, "sv4_medallion", P0 + Vector3(0.0, 0.01, 0.0), 0.0, 1.0)
		Monuments.place(self, "sv4_inlays", P0, 0.0, 1.0)
	elif V2():
		Monuments.place(self, "sv_medallion", P0 + Vector3(0.0, 0.01, 0.0), 0.0, 1.0)
	else:
		for ring in [[7.0, 0.16], [5.0, 0.12]]:
			_ring(P0, ring[0], ring[1])
		k.cyl(self, 3.2, 3.2, 0.12, P0 + Vector3(0.0, 0.06, 0.0), k.m("bronze"), false, 24)
		k.cyl(self, 2.4, 2.4, 0.14, P0 + Vector3(0.0, 0.08, 0.0), k.m("granite_dark"), false, 7)
		for i in range(7):
			var a := TAU * float(i) / 7.0
			k.box(self, Vector3(0.2, 0.05, 2.6), P0 + Vector3(cos(a) * 1.4, 0.16, sin(a) * 1.4), k.m("bronze_lit"), false, Vector3(0.0, -rad_to_deg(a) + 90.0, 0.0))
	r.interact(self, P0 + Vector3(0.0, 0.0, 3.6), "Examine", "the great floor seal", func(gm): gm.show_record("depths_seal"), {"id": "route:depths", "radius": 2.4, "color": Color("#c9a0ff"),
		"condition": func() -> bool: return not GameState.has_flag("echo.hers")})      # after that it is a way down (story/chapter7.gd)
	# Processional runner from the stair to the dais.
	if not V3():
		k.box(self, Vector3(1.6, 0.03, 26.0), Vector3(0.0, FS + 0.02, 3.0), k.m("granite"), false)
	# Guardian Ilyra on her dais at the colossus' feet.
	var ilyra_dais := k.box(self, Vector3(6.0, 0.5, 4.0), Vector3(0.0, FS + 0.25, -9.5), k.m("granite_pale"))
	if V4():
		ilyra_dais.visible = false   # she stands on the shrine's middle tier (same height, 0.5 m)
	k.box(self, Vector3(4.6, 0.3, 1.0), Vector3(0.0, FS + 0.15, -7.0), k.m("granite_pale"))
	ilyra = r.npc_figure(self, Vector3(0.0, FS + 0.5, -9.5), 180.0, "ilyra")
	r.interact(self, Vector3(0.0, FS + 0.4, -7.6), "Speak with", "Guardian Ilyra", func(gm): gm.start_dialogue("ilyra"), {"id": "npc:ilyra", "radius": 2.8, "height": 3.2, "color": Color("#ffd27a"),
		"condition": func() -> bool: return ilyra.visible})
	if not V4():   # v4: the mood's ambient and the cold key do this; a 26 m fill cost ~0.3 ms
		k.light(self, P0 + Vector3(0.0, 12.0, 4.0), Color("#c8d4e8"), 0.45 if V3() else 1.0, 26.0)
	k.light(self, Vector3(0.0, FS + 3.0, -7.0), Color("#ffd27a"), 0.9, 9.0)
	# The Oath-Broken's Rest (archive) sits behind the south-west corner (x -22..-10, z 14..28,
	# floor 2 m above ours). Fill that corner with solid masonry so its walls never show inside.
	k.box(self, Vector3(6.6, 20.0, 6.0), Vector3(-12.0, FS + 10.0, 16.4), k.m("granite_dark"))
	k.box(self, Vector3(7.2, 0.6, 6.6), Vector3(-12.0, FS + 0.3, 16.1), k.m("granite_pale"))
	k.box(self, Vector3(7.2, 0.6, 6.6), Vector3(-12.0, FS + 14.0, 16.1), k.m("granite_pale"), false)
	if not V3():
		k.box(self, Vector3(2.4, 4.2, 0.4), Vector3(-12.0, FS + 3.0, 13.25), k.m("black"), false)   # empty niche
	r.waystone(self, Vector3(-7.6, FS, 11.0), 90.0, "The Guardian's Sanctum")
	# Corruption wisps (active only during the trial).
	for i in range(5):
		var w := k.sphere(self, 0.35, C, k.m("corrupt"))
		w.visible = false
		if OS.get_cmdline_user_args().has("--flat-wisps"):
			wisps.append(w)
			continue
		var card := QuadMesh.new()
		card.size = Vector2(1.15, 1.5)
		w.mesh = card
		var wm := ShaderMaterial.new()
		wm.shader = load("res://assets/shaders/wisp.gdshader")
		wm.set_shader_parameter("seed", float(i) * 1.7)
		w.material_override = wm
		wisps.append(w)
	# The Ancient Way door (west).
	r.door(self, "ancient_way", Vector3(-15.5, FS, 4.0), 90.0, Vector3(3.0, 4.5, 0.6), k.m("granite_pale"), k.m("bronze_lit"), "sink")
	_build_ancient_way_tunnel()
	k.inscription(self, Vector3(-14.35, FS + 5.6, 4.0), 90.0, "THE ANCIENT WAY", Vector2(4.0, 0.7), 60)
	r.interact(self, Vector3(-13.4, FS, 4.0), "Walk", "the Ancient Way to the gorge", func(gm):
		r.open_door("ancient_way_gorge")
		gm.fade_transition(func():
			gm._place_player(Vector3(-112.0, k.gy(-112.0, -10.6) + 1.2, -10.6), PI * 0.5)
			gm.play_story.call_deferred("ancient_way")), {
		"id": "ancient_way:sanctum",
		"condition": func() -> bool: return r.door_open("ancient_way"),
		"blocked": "A sealed door marked with the Guardian's sign."})
	# Lift up to the courtyard monument.
	k.box(self, Vector3(3.4, 0.3, 3.4), LIFT + Vector3(0.0, 0.15, 0.0), k.m("bronze"))
	for sx in [-1.6, 1.6]:
		k.box(self, Vector3(0.25, 12.0, 0.25), LIFT + Vector3(sx, 6.0, -1.6), k.m("iron"))
	r.interact(self, LIFT + Vector3(0.0, 0.3, 0.0), "Ride", "the lift to the courtyard", func(gm):
		gm.play_rumble()
		gm.fade_transition(func(): gm._place_player(Vector3(0.0, 1.4, 21.0), 0.0)), {
		"id": "lift:sanctum_bottom",
		"condition": func() -> bool: return GameState.has_flag("shortcut.courtyard_lift.open"),
		"blocked": "The lift's seal answers only to the Guardian."})
	refresh()

func tick(delta: float) -> void:
	_go_home(delta)
	if ilyra != null and ilyra.visible and g.current_encounter == "ilyra":      # she is not in two places, however the fight was begun
		ilyra.visible = false
	var p: Vector3 = g.player.global_position
	var inside := p.y < FS + 6.0 and p.y > FS - 3.0 and absf(p.x) < 15.5 and p.z > -21.0 and p.z < 19.0
	var trial: bool = GameState.has_flag("trial.started") and not GameState.has_flag("npc.ilyra.trial_passed") and g.current_encounter.is_empty()
	if (inside and trial) != _locked:      # only what this room locked does it unlock
		_locked = inside and trial
		g.combat_locked = _locked
	wisp_t += delta
	for i in range(wisps.size()):
		var w: MeshInstance3D = wisps[i]
		w.visible = trial
		if not trial:
			continue
		var a := wisp_t * (0.5 + i * 0.07) + TAU * float(i) / float(wisps.size())
		var rad := 5.5 + sin(wisp_t * 0.8 + i) * 2.0
		w.position = P0 + Vector3(cos(a) * rad, 1.0 + sin(wisp_t * 2.0 + i) * 0.3, sin(a) * rad)
		if inside and Vector2(p.x - w.position.x, p.z - w.position.z).length() < 0.9:
			g.hazard_damage(6.0, "A CORRUPTION WISP PASSES THROUGH YOU  -6 HP", 4.0)
	if trial and not GameState.has_flag("trial.pillars_answered"):
		var all_done := true
		for i in range(7):
			all_done = all_done and GameState.has_flag("trial.pillar." + str(i + 1))
		if all_done:
			GameState.set_flag("trial.pillars_answered")
			g.show_toast("Seven pillars answered. Return to the Guardian.", Color("#ffd27a"), 5.0)
	for i in range(pillar_lights.size()):
		(pillar_lights[i] as OmniLight3D).light_energy = 1.0 if GameState.has_flag("trial.pillar." + str(i + 1)) or GameState.has_flag("npc.ilyra.trial_passed") else 0.0
		# A dark light still costs per pixel in the clustered renderer: hide it until it is lit.
		(pillar_lights[i] as OmniLight3D).visible = (pillar_lights[i] as OmniLight3D).light_energy > 0.0

## After the trial she speaks where she stood up, and not from across the hall. When he has heard her she goes back.
var _her_place := Transform3D.IDENTITY
var _away := 0.0
func _speak_here(at: Transform3D) -> void:
	_her_place = ilyra.global_transform
	ilyra.global_transform = at
	_away = 0.01
func _go_home(delta: float) -> void:
	if _away <= 0.0:
		return
	if g.talking_npc != "" or g.dialogue_ui != null and g.dialogue_ui.active:
		_away = 1.0
		return
	_away += delta
	if _away < 1.9:
		return
	_away = 0.0
	for p in [ilyra.global_position, _her_place.origin]:
		for i in 3:
			g.combat.fx.burst("amber", p + Vector3.UP * (0.5 + 0.7 * i), Vector3.UP, 1.4)
	g.combat.sfx("glide", ilyra.global_position, 0.0)
	ilyra.global_transform = _her_place

func refresh() -> void:
	if ilyra != null:
		ilyra.visible = g.current_encounter != "ilyra"

func begin_trial() -> void:
	GameState.set_flag("trial.started")
	g.show_toast("Varynth is sheathed. Answer the seven pillars. Do not let the wisps touch you.", Color("#ffd27a"), 6.0)

## Behind the Ancient Way door the hall wall used to open onto nothing (Kael walked through the
## open doorway and fell out of the world). A short closed tunnel now runs west from the door
## (x -16..-24, z 3..7), lit cold at its end; walking to its end takes the Ancient Way to the
## gorge, the same as the door's [F] prompt.
var _way_busy := false

func _build_ancient_way_tunnel() -> void:
	var z0 := 4.0
	k.box(self, Vector3(9.0, 0.6, 4.6), Vector3(-20.5, FS - 0.3, z0), k.m("paving"))
	for zz in [z0 - 2.2, z0 + 2.2]:
		k.box(self, Vector3(9.0, 5.4, 1.0), Vector3(-20.5, FS + 2.7, zz), k.m("granite_dark"))
	k.box(self, Vector3(9.0, 1.0, 5.4), Vector3(-20.5, FS + 5.0, z0), k.m("granite_dark"))
	k.box(self, Vector3(1.0, 5.4, 5.4), Vector3(-25.5, FS + 2.7, z0), k.m("granite_dark"))
	k.light(self, Vector3(-23.6, FS + 2.4, z0), Color("#bcd2ff"), 1.4, 7.0)
	k.sphere(self, 0.25, Vector3(-24.9, FS + 2.6, z0), k.m("glow_gold"))
	var area := Area3D.new()
	area.position = Vector3(-23.0, FS + 1.2, z0)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.6, 2.6, 3.0)
	cs.shape = shape
	area.add_child(cs)
	add_child(area)
	area.body_entered.connect(func(body: Node):
		if body != g.player or _way_busy or not r.door_open("ancient_way"):
			return
		_way_busy = true
		r.open_door("ancient_way_gorge")
		g.fade_transition(func():
			g._place_player(Vector3(-112.0, k.gy(-112.0, -10.6) + 1.2, -10.6), PI * 0.5)
			_way_busy = false
			g.play_story.call_deferred("ancient_way")))

func start_duel() -> void:
	ilyra.visible = false
	g.start_encounter("ilyra")

func complete_trial() -> void:
	GameState.set_flag("npc.ilyra.trial_passed")
	if not GameState.has_item("record.ilyra_testimony"):
		r.give("record.ilyra_testimony")
	for id in ["ancient_way", "ancient_way_gorge", "vareth_waygate"]:
		r.open_door(id)
	GameState.set_flag("shortcut.courtyard_lift.open")
	GameState.set_flag("gate.vareth_waygate.unsealed")
	g.combat_locked = false
	g.play_chime(0.9)
	g.cam_shake = maxf(g.cam_shake, 0.35)
	g.show_toast("The threshold turns. The Ancient Way opens to the west, the lift's seal releases, and far off in the gorge the Waygate wakes.", Color("#ffd27a"), 7.0)
	g.set_checkpoint(Vector3(-6.0, FS + 1.0, 12.5), 0.0, "The Guardian's Sanctum")
	g.save_now("")

func on_encounter_defeated(id: String) -> void:
	if id == "ilyra":
		ilyra.visible = true
		if g.has_meta("ilyra_stands"):
			_speak_here(g.get_meta("ilyra_stands"))
			g.remove_meta("ilyra_stands")
		g.show_toast("Ilyra lowers her staff. \"Enough. Steel was never the question.\"", Color("#ffd27a"), 5.0)
		g.call_deferred("start_dialogue", "ilyra")

# ------------------------------------------------------------------------------------------------
## Sanctum v2 (the visual benchmark): the hall is dressed with the Blender-built bays, piers,
## ribbed vaults, dais and floor medallion (tools/blender/build_sanctum_v2.py). The old kit room
## stays behind it as collision and backing; --no-sanctum-v2 shows the old hall.
static func V2() -> bool:
	return Monuments.available("sv_bay") and not OS.get_cmdline_user_args().has("--no-sanctum-v2")

const BAY_IN := 0.8     # bay fronts stand this far in front of the kit walls

## Sanctum v3, the Sworn Architecture (docs/SANCTUM_ARCHITECTURE_CONCEPT.md): one building of
## blade arches, sheathed piers and a coffered vault (tools/blender/build_sanctum_v3.py).
## --no-sanctum-v3 falls back to v2.
static func V3() -> bool:
	return V2() and Monuments.available("sv3_pier") and not OS.get_cmdline_user_args().has("--no-sanctum-v3")

## Sanctum v4, the identity pass: founder piers, the shrine, the sevenfold floor, relief scenes,
## individually styled bays (tools/blender/build_sanctum_v4.py). --no-sanctum-v4 shows v3.
static func V4() -> bool:
	return V3() and Monuments.available("sv4_founder_0") and not OS.get_cmdline_user_args().has("--no-sanctum-v4")

## Founder piers: [position, yaw, founder index]. Each stands behind its own trial plinth.
const FOUNDER_PIERS := [
	[Vector3(13.6, -24.0, -11.0), 90.0, 0], [Vector3(13.6, -24.0, -1.0), 90.0, 1], [Vector3(13.6, -24.0, 9.0), 90.0, 2],
	[Vector3(-13.6, -24.0, -11.0), -90.0, 3], [Vector3(-13.6, -24.0, -1.0), -90.0, 4], [Vector3(-13.6, -24.0, 9.0), -90.0, 5],
	[Vector3(0.6, -24.0, 17.6), 0.0, 6],
]

func _build_shrine_v4() -> void:
	var sh := Monuments.place(self, "sv4_shrine", COLOSSUS, 180.0, 1.0)
	if sh == null:
		return
	# Lampstand fires and the offering candles at the colossus' feet.
	for sx in [-1.0, 1.0]:
		var bl := k.light(self, COLOSSUS + Vector3(sx * 5.6, 4.9, 3.0), Color("#ff9a48"), 2.6, 10.0)
		bl.name = "DaisBrazier"
	var cl := k.light(self, COLOSSUS + Vector3(0.0, 1.4, 4.7), Color("#ffb066"), 1.6, 7.0)
	cl.light_volumetric_fog_energy = 0.0

func _build_founders_v4() -> void:
	for f in FOUNDER_PIERS:
		var pos: Vector3 = f[0]
		var yaw: float = f[1]
		var idx: int = f[2]
		_v3("sv4_founder_" + str(idx), pos, yaw)
		var inward := Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(0.0, 0.0, -1.0)
		_carve_text(pos + inward * 1.19 + Vector3(0.0, 0.45, 0.0), yaw + 180.0, PILLAR_NAMES[idx], 40, Color("#2b241c"))

func _carve_text(pos: Vector3, yaw: float, text: String, size_px: int, color: Color) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size_px
	l.pixel_size = 0.006
	l.modulate = color
	l.outline_size = 0
	l.shaded = true
	l.double_sided = false
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.position = pos
	l.rotation_degrees.y = yaw
	add_child(l)
	return l

const WF := 13.6          # v3 wall fronts: x = +-13.6, north z = -19.6, south z = 17.6
const ZN := -19.6
const ZS := 17.6
const MEGA_DIRS := ["res://assets/megascans/sanctuary/", "res://assets/megascans/vareth/"]

func _build_hall_v3() -> void:
	# Long walls: bays between the piers alternate candle niches and seven-light tracery.
	var east := [[-15.3, "sv3_bay_niche_86"], [-6.0, "sv3_bay_tracery_100"], [4.0, "sv3_bay_niche_100"], [13.3, "sv3_bay_tracery_86"]]
	var west := [[-15.3, "sv3_bay_tracery_86"], [-6.0, "sv3_bay_niche_100"], [4.0, "sv3_bay_door_100"], [11.2, "sv3_bay_tower_44"]]
	if V4():
		# Every bay its own: arch ratio, impost, voussoirs and the relief scene carved in it.
		east = [[-15.3, "sv4_bay_e1"], [-6.0, "sv4_bay_e2"], [4.0, "sv4_bay_e3"], [13.3, "sv4_bay_e4"]]
		west = [[-15.3, "sv4_bay_w1"], [-6.0, "sv4_bay_w2"], [4.0, "sv3_bay_door_100"], [11.2, "sv3_bay_tower_44"]]
	for b in east:
		_v3(b[1], Vector3(WF, FS, b[0]), 90.0)
	for b in west:
		_v3(b[1], Vector3(-WF, FS, b[0]), -90.0)
	for side in [-1.0, 1.0]:
		for z in [ZN, -11.0, -1.0, 9.0]:
			if V4() and z != ZN:
				continue   # the founders stand here
			_v3("sv3_pier", Vector3(side * WF, FS, z), 90.0 * side)
	if V4():
		_build_founders_v4()
	_v3("sv3_pier", Vector3(WF, FS, ZS), 90.0)
	# The archive corner (solid masonry, south-west) is dressed as a tower.
	_v3("sv3_bay_tower_49", Vector3(-11.15, FS, 13.4), 0.0)
	_v3("sv3_bay_tower_42", Vector3(-8.7, FS, 15.5), -90.0)
	_v3("sv3_pier", Vector3(-8.7, FS, 13.4), 0.0)
	# North: the Oath Screen behind the colossus. South: the Portal of Orders, a niche bay, the lunette.
	_v3("sv3_screen", Vector3(0.0, FS, ZN), 180.0)
	_v3("sv3_portal", Vector3(-5.0, FS, ZS), 0.0)
	_v3("sv4_bay_s1" if V4() else "sv3_bay_niche_124", Vector3(7.4, FS, ZS), 0.0)
	if not V4():
		_v3("sv3_pier", Vector3(0.6, FS, ZS), 0.0)
	_v3("sv3_lunette", Vector3(0.0, FS, ZS), 0.0)
	# The coffered vault: four bays, the oculus in the second, the third broken by the roots.
	var vaults := [[-16.0, "sv3_vault"], [-6.0, "sv3_vault_oculus"], [4.0, "sv3_vault_broken"], [14.0, "sv3_vault"]]
	if V4():
		vaults = [[-16.0, "sv4_vault_n"], [-6.0, "sv4_vault_oculus"], [4.0, "sv4_vault_broken"], [14.0, "sv4_vault_s"]]
	for v in vaults:
		var vi := _v3(v[1], Vector3(0.0, FS + 13.82, v[0]), 0.0)
		if vi != null:
			for mi in vi.find_children("*", "MeshInstance3D", true, false):
				(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_v3("sv3_floor", Vector3(0.0, FS, 0.0), 0.0)
	_build_root_breach()
	_light_hall_v3()

func _v3(kind: String, pos: Vector3, yaw: float) -> Node3D:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--sanctum-hide=") and kind.begins_with(arg.get_slice("=", 1)):
			return null   # profiling: leave out one family of pieces
	return Monuments.place(self, kind, pos, yaw, 1.0)

## The roots of the world above have broken the third vault bay and pour down the east wall.
func _build_root_breach() -> void:
	var roots := _v3("sv3_roots", Vector3(WF, FS, 3.5), 90.0)
	if roots != null:
		var bark := StandardMaterial3D.new()
		bark.resource_name = "sv_root_bark"
		var base := "res://assets/megascans/vareth/beech_tree_trunk_Beech_Tree_Trunk_vlrnfeyaw_Mid_2K_"
		if ResourceLoader.exists(base + "albedo.jpg"):
			bark.albedo_texture = load(base + "albedo.jpg")
			bark.normal_enabled = true
			bark.normal_texture = load(base + "normal.jpg")
		bark.albedo_color = Color("#b29a7c")
		bark.roughness = 0.92
		bark.uv1_triplanar = true
		bark.uv1_scale = Vector3(0.9, 0.9, 0.9)
		for n in roots.find_children("*", "MeshInstance3D", true, false):
			var mi := n as MeshInstance3D
			for i in mi.mesh.get_surface_count():
				var mat := mi.mesh.surface_get_material(i)
				if mat != null and mat.resource_name == "sv_root":
					mi.set_surface_override_material(i, bark)
	# Moss and creeping root mats on the fallen masonry (Megascans).
	_mega("icelandic_moss_clusters", Vector3(11.6, FS + 0.1, 4.6), 30.0, 1.1)
	_mega("icelandic_moss_clusters", Vector3(12.4, FS + 0.15, 2.2), 140.0, 0.9)
	_mega("ancient_temple_jungle_roots", Vector3(11.2, FS + 0.05, 3.2), 70.0, 1.6)
	_mega("ancient_temple_jungle_roots", Vector3(12.9, FS + 1.4, 5.6), 90.0, 1.3, Vector3(0.0, 0.0, 70.0))
	# A little cold light falls through the breach.
	var sl := SpotLight3D.new()
	sl.light_color = Color("#bcd2ec")
	sl.light_energy = 2.2
	sl.spot_range = 22.0
	sl.spot_angle = 18.0
	sl.light_volumetric_fog_energy = 2.5
	add_child(sl)
	sl.look_at_from_position(Vector3(10.5, FS + 19.5, 3.5), Vector3(12.0, FS, 3.5), Vector3.FORWARD)

func _hide_omni() -> void:
	for n in find_children("*", "OmniLight3D", true, false):
		(n as Light3D).visible = false

func _mega(id: String, pos: Vector3, yaw: float, s: float, tilt: Vector3 = Vector3.ZERO) -> Node3D:
	for d in MEGA_DIRS:
		var path: String = d + id + ".glb"
		if ResourceLoader.exists(path):
			var inst := (load(path) as PackedScene).instantiate() as Node3D
			inst.position = pos
			inst.rotation_degrees = tilt + Vector3(0.0, yaw, 0.0)
			inst.scale = Vector3.ONE * s
			add_child(inst)
			return inst
	return null

## Light: a cold key through the north window and the oculus (the brightest values, on the
## colossus and the seal); warm candle and brazier pools low down; darkness kept for the vault;
## haze for depth.
func _light_hall_v3() -> void:
	# Profiling switches: --sanctum-no-fogvol, --sanctum-no-keyshadow, --sanctum-no-fx-lights.
	var args := OS.get_cmdline_user_args()
	var key := SpotLight3D.new()
	key.light_color = Color("#c4d6f4")
	key.light_energy = 7.0
	key.spot_range = 34.0
	key.spot_angle = 30.0
	key.shadow_enabled = not args.has("--sanctum-no-keyshadow")
	key.light_volumetric_fog_energy = 3.0
	add_child(key)
	key.look_at_from_position(Vector3(0.0, FS + 7.0, -20.55), Vector3(0.0, FS, -2.0), Vector3.UP)
	for z in [-15.3, 4.0]:
		k.light(self, Vector3(WF - 1.0, FS + 1.7, z), Color("#ffa85a"), 1.4, 6.0)
	k.light(self, Vector3(-WF + 1.0, FS + 1.7, -6.0), Color("#ffa85a"), 1.4, 6.0)
	k.light(self, Vector3(7.4, FS + 1.7, ZS - 1.0), Color("#ffa85a"), 1.4, 6.0)
	for sx in [-1.0, 1.0]:
		k.light(self, Vector3(sx * 10.0, FS + 1.9, ZN + 0.9), Color("#ffa85a"), 1.0, 5.5)
		k.light(self, Vector3(-5.0 + sx * 4.25, FS + 4.4, ZS - 1.9), Color("#ff9a48"), 1.8, 8.0)
	if RenderingServer.get_current_rendering_method() == "gl_compatibility":
		return
	var fog := FogVolume.new()
	fog.size = Vector3(27.0, 20.0, 37.0)
	fog.position = Vector3(0.0, FS + 10.0, -1.0)
	var fm := FogMaterial.new()
	fm.density = 0.022
	fm.albedo = Color("#c9c2b6")
	fm.height_falloff = 0.06
	fog.material = fm
	if not args.has("--sanctum-no-fogvol"):
		add_child(fog)
	if args.has("--sanctum-no-omni"):
		call_deferred("_hide_omni")
	if args.has("--sanctum-no-fx-lights"):
		for n in find_children("*", "Light3D", true, false):
			(n as Light3D).light_volumetric_fog_energy = 0.0

## A founder's name cut into the plinth face: shaded letters that take the candlelight.
func _cut_name(pos: Vector3, yaw: float, name_text: String) -> void:
	var l := Label3D.new()
	l.text = name_text.replace(" ", "\n") if name_text.length() > 8 else name_text
	l.font_size = 46 if name_text.length() > 8 else 54
	l.pixel_size = 0.006
	l.modulate = Color("#3a2f24")
	l.outline_size = 0
	l.shaded = true
	l.double_sided = false
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.position = pos
	l.rotation_degrees.y = yaw
	add_child(l)

func _build_hall_v2() -> void:
	var wx := 15.0 - BAY_IN
	# Long walls (bays centred every 10 m; each bay's pier sits on its +z edge). The west bay at
	# z 4 frames the Ancient Way door; the south-west corner is solid masonry (no bay there).
	for side in [-1.0, 1.0]:
		var yaw := -90.0 if side < 0.0 else 90.0
		for z in [-16.0, -6.0, 4.0, 14.0]:
			if side < 0.0 and z == 14.0:
				continue
			var kind := "sv_bay_door" if (side < 0.0 and z == 4.0) else "sv_bay"
			Monuments.place(self, kind, Vector3(side * wx, FS, z), yaw, 1.0)
		Monuments.place(self, "sv_pier", Vector3(side * wx, FS, -21.0 + BAY_IN), yaw, 1.0)
	# North wall behind the colossus (piers on each bay's +x edge) and the south-east bay.
	for x in [-10.0, 0.0, 10.0]:
		Monuments.place(self, "sv_bay", Vector3(x, FS, -21.0 + BAY_IN), 180.0, 1.0)
	Monuments.place(self, "sv_pier", Vector3(-15.0 + BAY_IN, FS, -21.0 + BAY_IN), 180.0, 1.0)
	Monuments.place(self, "sv_bay", Vector3(10.0, FS, 19.0 - BAY_IN), 0.0, 1.0)
	Monuments.place(self, "sv_pier", Vector3(15.0 - BAY_IN, FS, 19.0 - BAY_IN), 0.0, 1.0)
	# Ribbed vaults; the two bays over the nave axis stay open to the oculus and the lantern.
	for vx in [-10.0, 0.0, 10.0]:
		for vz in [-16.0, -6.0, 4.0, 14.0]:
			if vx == 0.0 and vz < 0.0:
				continue
			var v := Monuments.place(self, "sv_vault", Vector3(vx, FS + 14.0, vz), 0.0, 1.0)
			if v != null:
				for mi in v.find_children("*", "MeshInstance3D", true, false):
					(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Warm low light in alternate recesses: the human scale under the cold oculus.
	for z in [-16.0, 4.0]:
		k.light(self, Vector3(14.6 - BAY_IN, FS + 2.6, z), Color("#ffb070"), 0.9, 7.0)
	k.light(self, Vector3(-14.6 + BAY_IN, FS + 2.6, -6.0), Color("#ffb070"), 0.9, 7.0)

func _build_hall_architecture() -> void:
	if V3():
		_build_hall_v3()
		return
	if V2():
		_build_hall_v2()
		_build_hall_frieze()
		return
	# Blind arcades of pointed arches along both long walls, a buttress between each bay.
	for side in [-1.0, 1.0]:
		for z in [-15.0, -7.0, 9.0]:
			Monuments.place(self, "arch", Vector3(side * 14.3, FS, z), 90.0 * side, 1.0)
		for z in [-19.0, -11.0, -3.0, 13.0]:
			Monuments.place(self, "buttress", Vector3(side * 13.6, FS, z), -90.0 * side, 1.0)
	# A cornice band where wall meets vault, and a frieze of seven blades over the north wall.
	k.box(self, Vector3(30.0, 0.6, 1.0), Vector3(0.0, FS + 14.0, -20.4), k.m("granite_pale"), false)
	_build_hall_frieze()

func _build_hall_frieze() -> void:
	for i in range(7):
		var x := -9.0 + i * 3.0
		k.box(self, Vector3(0.35, 3.2, 0.2), Vector3(x, FS + 16.0, -20.4), k.m("bronze"), false)
		k.box(self, Vector3(1.2, 0.25, 0.25), Vector3(x, FS + 17.1, -20.35), k.m("bronze"), false)
	if not V2():
		# Groin-vaulted ceiling bays; the two bays over the nave axis stay open to the high lantern
		# and the oculus, so the light shafts and the colossus' crown have room.
		for vx in [-10.0, 0.0, 10.0]:
			for vz in [-16.0, -6.0, 4.0, 14.0]:
				if vx == 0.0 and vz < 0.0:
					continue
				Monuments.place(self, "vault", Vector3(vx, FS + 14.6, vz), 0.0, 1.0)
		# Banners of the Order between the arches, alternating red and violet.
		var bi := 0
		for side in [-1.0, 1.0]:
			for z in [-11.0, -3.0, 13.0]:
				k.banner(self, Vector3(side * 13.2, FS + 12.5, z + 1.6), 90.0 * side, 6.5, 1.6, k.m("cloth_red") if bi % 2 == 0 else k.m("cloth_violet"))
				bi += 1
		# Floor relief: a seven-pointed star of pale inlay around the seal, under the processional rings.
		for i in range(7):
			var a := TAU * float(i) / 7.0 - PI * 0.5
			k.box(self, Vector3(0.35, 0.03, 9.0), P0 + Vector3(cos(a) * 4.5, 0.03, sin(a) * 4.5), k.m("granite_pale"), false, Vector3(0.0, -rad_to_deg(a) + 90.0, 0.0))
	# Fallen masonry: the Sanctum is old, not pristine.
	k.rubble(self, Vector3(11.5, FS, -17.0), 2.2, 6, k.m("rubble"), 91, false, false)
	k.rubble(self, Vector3(-12.0, FS, 16.0), 1.6, 5, k.m("rubble"), 92, false, false)

## A founder's sword (Monuments sword idx) planted point-down at `top`, blade `length` metres,
## a sixth of it sunk in the stone.
func _plant_sword(top: Vector3, yaw_deg: float, idx: int, length: float) -> void:
	var parts: Dictionary = Monuments._sword_parts(idx)
	if parts.is_empty():
		return
	var holder := Node3D.new()
	holder.position = top
	holder.rotation_degrees.y = yaw_deg
	add_child(holder)
	# Sword space: the blade runs along -Z; point it down (-Z -> -Y).
	var xf := Transform3D(Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)).scaled(Vector3.ONE * length), Vector3(0.0, length * 0.84, 0.0))
	for part in ["Blade", "Hilt"]:
		var mi := MeshInstance3D.new()
		mi.mesh = parts[part]
		mi.transform = xf
		holder.add_child(mi)
		if V3() and part == "Blade":
			# Old steel that holds the candlelight (the flat metal read black against the hall).
			var steel := StandardMaterial3D.new()
			steel.albedo_color = Color("#5c5f66")
			steel.metallic = 0.7
			steel.roughness = 0.5
			mi.material_override = steel

func _spot(pos: Vector3, target: Vector3, color: Color, energy: float, rng: float, angle: float) -> void:
	var sl := SpotLight3D.new()
	sl.light_color = color
	sl.light_energy = energy
	sl.spot_range = rng
	sl.spot_angle = angle
	sl.shadow_enabled = false
	sl.light_volumetric_fog_energy = 2.5 if V3() else 1.0
	add_child(sl)
	sl.position = pos
	sl.look_at_from_position(pos, target, Vector3.FORWARD if absf((target - pos).normalized().y) > 0.99 else Vector3.UP)

## A faint additive shaft of light (reads as a column of dim glyphs through the ASCII pass).
func _shaft(centre: Vector3, radius: float, height: float, color: Color) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius * 0.55
	cm.bottom_radius = radius
	cm.height = height
	cm.radial_segments = 16
	cm.cap_top = false
	cm.cap_bottom = false
	mi.mesh = cm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = color
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = centre
	add_child(mi)

func _ring(centre: Vector3, radius: float, width: float) -> void:
	var n := 36
	for i in range(n):
		var a := TAU * (float(i) + 0.5) / float(n)
		var seg := TAU * radius / float(n)
		k.box(self, Vector3(width, 0.04, seg * 0.92), centre + Vector3(cos(a) * radius, 0.03, sin(a) * radius), k.m("bronze_lit"), false, Vector3(0.0, -rad_to_deg(a), 0.0))
