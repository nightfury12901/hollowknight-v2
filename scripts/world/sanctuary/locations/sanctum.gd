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
## The hall was rebuilt around the Guardian: 30 x 20 x 40 m, the colossus at the north end.
const HALL := Vector3(0.0, FS, -1.0)
const P0 := Vector3(0.0, FS, 0.0)          # centre of the pillar ring and the floor seal
const COLOSSUS := Vector3(0.0, FS, -15.2)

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
	k.stairs(self, Vector3(-5.0, FS, 12.6), Vector3(-5.0, FS + 2.0, 19.2), 3.0, k.m("paving"))
	k.box(self, Vector3(3.2, 2.0, 1.2), Vector3(-5.0, FS + 1.0, 19.4), k.m("paving"))
	_build_hall_architecture()
	# The entrance from the archive stair is framed by an Order portal facing the Guardian.
	if Monuments.place(self, "portal", Vector3(-5.0, FS, 18.15), 0.0, 0.55) != null:
		for side in [-1.0, 1.0]:
			k.light(self, Vector3(-5.0 + side * 3.1, FS + 2.6, 16.6), Color("#3ad8c8"), 0.5, 5.0)
	if Monuments.place(self, "relief", Vector3(14.45, FS, 1.0), 90.0, 0.8) != null:
		k.light(self, Vector3(12.4, FS + 0.8, 1.0), Color("#ffc890"), 0.6, 6.0)
	# The Guardian colossus: the Order's oath made stone, chained, a crown of seven blades.
	var colossus := Monuments.place(self, "colossus", COLOSSUS, 180.0, 0.86)
	k.cyl(self, 5.2, 5.6, 0.6, COLOSSUS + Vector3(0.0, 0.3, 0.0), k.m("granite_pale"), true, 16)
	# Stepped throne platform under the colossus, wider than the old single disc.
	k.cyl(self, 6.6, 6.8, 0.25, COLOSSUS + Vector3(0.0, 0.125, 0.0), k.m("granite"), false, 20)
	if colossus != null:
		colossus.position.y += 0.6
	k.inscription(self, COLOSSUS + Vector3(0.0, 1.6, 5.45), 0.0, "WHAT WAS SWORN HERE IS KEPT HERE", Vector2(7.6, 0.8), 64)
	# Light from the oculus: a cold shaft on the colossus, a warm one on the Guardian's dais.
	_spot(COLOSSUS + Vector3(0.0, 19.0, 6.0), COLOSSUS + Vector3(0.0, 9.0, 0.0), Color("#cfe4ff"), 5.5, 32.0, 28.0)
	_spot(Vector3(0.0, FS + 19.0, -6.0), Vector3(0.0, FS, -9.5), Color("#ffd89a"), 3.5, 24.0, 18.0)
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
		if Monuments.place(self, "blade_" + str(i), p, face, 0.75) != null:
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
	for ring in [[7.0, 0.16], [5.0, 0.12]]:
		_ring(P0, ring[0], ring[1])
	k.cyl(self, 3.2, 3.2, 0.12, P0 + Vector3(0.0, 0.06, 0.0), k.m("bronze"), false, 24)
	k.cyl(self, 2.4, 2.4, 0.14, P0 + Vector3(0.0, 0.08, 0.0), k.m("granite_dark"), false, 7)
	for i in range(7):
		var a := TAU * float(i) / 7.0
		k.box(self, Vector3(0.2, 0.05, 2.6), P0 + Vector3(cos(a) * 1.4, 0.16, sin(a) * 1.4), k.m("bronze_lit"), false, Vector3(0.0, -rad_to_deg(a) + 90.0, 0.0))
	r.interact(self, P0 + Vector3(0.0, 0.0, 3.6), "Examine", "the great floor seal", func(gm): gm.show_record("depths_seal"), {"id": "route:depths", "radius": 2.4, "color": Color("#c9a0ff")})
	# Processional runner from the stair to the dais.
	k.box(self, Vector3(1.6, 0.03, 26.0), Vector3(0.0, FS + 0.02, 3.0), k.m("granite"), false)
	# Guardian Ilyra on her dais at the colossus' feet.
	k.box(self, Vector3(6.0, 0.5, 4.0), Vector3(0.0, FS + 0.25, -9.5), k.m("granite_pale"))
	k.box(self, Vector3(4.6, 0.3, 1.0), Vector3(0.0, FS + 0.15, -7.0), k.m("granite_pale"))
	ilyra = r.npc_figure(self, Vector3(0.0, FS + 0.5, -9.5), 180.0, "ilyra")
	r.interact(self, Vector3(0.0, FS + 0.4, -7.6), "Speak with", "Guardian Ilyra", func(gm): gm.start_dialogue("ilyra"), {"id": "npc:ilyra", "radius": 2.8, "height": 3.2, "color": Color("#ffd27a"),
		"condition": func() -> bool: return ilyra.visible})
	k.light(self, P0 + Vector3(0.0, 12.0, 4.0), Color("#c8d4e8"), 1.0, 26.0)
	k.light(self, Vector3(0.0, FS + 3.0, -7.0), Color("#ffd27a"), 0.9, 9.0)
	# The Oath-Broken's Rest (archive) sits behind the south-west corner (x -22..-10, z 14..28,
	# floor 2 m above ours). Fill that corner with solid masonry so its walls never show inside.
	k.box(self, Vector3(6.6, 20.0, 6.0), Vector3(-12.0, FS + 10.0, 16.4), k.m("granite_dark"))
	k.box(self, Vector3(7.2, 0.6, 6.6), Vector3(-12.0, FS + 0.3, 16.1), k.m("granite_pale"))
	k.box(self, Vector3(7.2, 0.6, 6.6), Vector3(-12.0, FS + 14.0, 16.1), k.m("granite_pale"), false)
	k.box(self, Vector3(2.4, 4.2, 0.4), Vector3(-12.0, FS + 3.0, 13.25), k.m("black"), false)   # empty niche
	r.waystone(self, Vector3(-7.6, FS, 11.0), 90.0, "The Guardian's Sanctum")
	# Corruption wisps (active only during the trial).
	for i in range(5):
		var w := k.sphere(self, 0.35, C, k.m("corrupt"))
		w.visible = false
		wisps.append(w)
	# The Ancient Way door (west).
	r.door(self, "ancient_way", Vector3(-15.5, FS, 4.0), 90.0, Vector3(3.0, 4.5, 0.6), k.m("granite_pale"), k.m("bronze_lit"), "sink")
	k.inscription(self, Vector3(-14.35, FS + 5.6, 4.0), 90.0, "THE ANCIENT WAY", Vector2(4.0, 0.7), 60)
	r.interact(self, Vector3(-13.4, FS, 4.0), "Walk", "the Ancient Way to the gorge", func(gm):
		r.open_door("ancient_way_gorge")
		gm.fade_transition(func(): gm._place_player(Vector3(-112.0, k.gy(-112.0, -10.6) + 1.2, -10.6), PI * 0.5)), {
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
	var p: Vector3 = g.player.global_position
	var inside := p.y < FS + 6.0 and p.y > FS - 3.0 and absf(p.x) < 15.5 and p.z > -21.0 and p.z < 19.0
	var trial: bool = GameState.has_flag("trial.started") and not GameState.has_flag("npc.ilyra.trial_passed") and g.current_encounter.is_empty()
	g.combat_locked = inside and trial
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

func refresh() -> void:
	if ilyra != null:
		ilyra.visible = g.current_encounter != "ilyra"

func begin_trial() -> void:
	GameState.set_flag("trial.started")
	g.show_toast("Varynth is sheathed. Answer the seven pillars. Do not let the wisps touch you.", Color("#ffd27a"), 6.0)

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
		g.show_toast("Ilyra lowers her staff. \"Enough. Steel was never the question.\"", Color("#ffd27a"), 5.0)
		g.call_deferred("start_dialogue", "ilyra")

# ------------------------------------------------------------------------------------------------
func _build_hall_architecture() -> void:
	# Blind arcades of pointed arches along both long walls, a buttress between each bay.
	for side in [-1.0, 1.0]:
		for z in [-15.0, -7.0, 9.0]:
			Monuments.place(self, "arch", Vector3(side * 14.3, FS, z), 90.0 * side, 1.0)
		for z in [-19.0, -11.0, -3.0, 13.0]:
			Monuments.place(self, "buttress", Vector3(side * 13.6, FS, z), -90.0 * side, 1.0)
	# A cornice band where wall meets vault, and a frieze of seven blades over the north wall.
	k.box(self, Vector3(30.0, 0.6, 1.0), Vector3(0.0, FS + 14.0, -20.4), k.m("granite_pale"), false)
	for i in range(7):
		var x := -9.0 + i * 3.0
		k.box(self, Vector3(0.35, 3.2, 0.2), Vector3(x, FS + 16.0, -20.4), k.m("bronze"), false)
		k.box(self, Vector3(1.2, 0.25, 0.25), Vector3(x, FS + 17.1, -20.35), k.m("bronze"), false)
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

func _spot(pos: Vector3, target: Vector3, color: Color, energy: float, rng: float, angle: float) -> void:
	var sl := SpotLight3D.new()
	sl.light_color = color
	sl.light_energy = energy
	sl.spot_range = rng
	sl.spot_angle = angle
	sl.shadow_enabled = false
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
