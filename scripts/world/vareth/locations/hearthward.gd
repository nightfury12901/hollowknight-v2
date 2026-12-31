extends Node3D
## 7. Hearthward: the living timber-and-stone refuge under the canopy monolith (canon). Platforms
## grown round trunks (lashed, never nailed), refuge cores in swallowed civic stone, warm lamps as
## the settlement's signal through the mist.
## People: Nera Vale (root-warden), Hollis Brack (timber-wright), Mother Aune (healer), Sefa Rook
## (gate guard), Dov Marren (displaced from the river villages), Old Ketter (optional: The Broken
## Watch), and later Wren Tallow and Ama Fennick. Each has a small activity loop.

var r
var k
var g
var v

const CharacterModel := preload("res://scripts/world/sanctuary/character_model.gd")

const C := Vector3(-320.0, 6.0, 10.0)
const GATE_E := Vector2(-291.0, 1.0)

var npcs := {}                # id -> {"node": Node3D, "path": [Vector3], "t": float, "speed": float, "clip": String}
var beacon_fire: Node3D
var beacon_light: OmniLight3D
var lens_on_bench: Node3D
var late_lights: Array = []
var folk_shelter: Node3D
var hearth_light: OmniLight3D
var _flicker_t := 0.0

func shape_terrain(t) -> void:
	t.flatten(Vector2(C.x, C.z), 26.0, C.y, 8.0)

func build() -> void:
	r.add_zone("Hearthward", Vector3(-360, -10, -40), Vector3(-280, 60, 50), "zone.vareth.hearthward")
	v.clear(Vector2(C.x, C.z), 34.0)
	_monolith()
	_houses()
	_palisade()
	_market_and_lamps()
	_watch()
	_people()
	_folk_shelter()
	_daily_life()
	_region_layout()
	_foundry_stone()
	v.forest(Vector2(-400, -100), Vector2(-270, -40), 10.5, {"broadleaf_giant_a": 2, "broadleaf_mid_a": 3, "broadleaf_young": 2})
	v.forest(Vector2(-395, -40), Vector2(-360, 80), 12.0, {"broadleaf_giant_b": 1, "broadleaf_mid_a": 3, "broadleaf_young": 2})
	v.forest(Vector2(-300, 40), Vector2(-272, 85), 12.0, {"broadleaf_mid_a": 3, "broadleaf_young": 2})
	v.cover(Vector2(-352, -24), Vector2(-288, 44), 3.0, {"lady_fern": 4, "icelandic_moss_clusters": 3, "nordic_forest_ground_patch_root": 2})
	refresh()

func _gy(x: float, z: float) -> float:
	return v.terrain.height_at(x, z)

func _face_center(p: Vector3) -> float:
	var d := Vector3(C.x - p.x, 0.0, C.z - p.z).normalized()
	return rad_to_deg(atan2(-d.x, -d.z))

# --------------------------------------------------------------------------------- Monolith ------
func _monolith() -> void:
	# One stone civic tower wrapped and lifted by a single giant trunk.
	var base := Vector3(C.x, _gy(C.x, C.z) - 0.3, C.z)
	v.arch(self, "canopy_monolith", base, 18.0, 1.1, "mesh")
	var colossus: bool = v.VarethArt.has("vk_colossus")     # civilisation.gd raises the great tree here
	if not colossus:
		v.tree("elder_beech", C.x - 2.8, C.z + 3.2, 1.35, 2.6, 0.6)
	for i in range(0 if colossus else 4):
		var a := TAU * float(i) / 4.0 + 0.6
		v.root(self, "tangle", base + Vector3(cos(a) * 3.0, 0.0, sin(a) * 2.2), rad_to_deg(a), 1.2)
	v.root(self, "climb", base + Vector3(2.4, 0.0, -1.6), -30.0, 1.6)
	if colossus:   # the cleft between tower and trunk swallowed Kael and the camera
		k.collider(self, Vector3(2.6, 7.0, 3.4), base + Vector3(1.7, 3.5, 2.2))
	# The beacon (rest point) at the monolith foot; its fire is lifted high on the tower.
	var stone := base + Vector3(5.0, 0.3, -3.0)
	r.waystone(self, stone, -60.0, "Hearthward")
	beacon_fire = Node3D.new()
	beacon_fire.position = base + Vector3(0.0, 18.4, 0.0)
	add_child(beacon_fire)
	k.cyl(beacon_fire, 0.7, 0.5, 0.6, Vector3.ZERO, v.m("slate"), false, 10)
	k.sphere(beacon_fire, 0.5, Vector3(0.0, 0.6, 0.0), v.m("v_lamp"))
	beacon_light = OmniLight3D.new()
	beacon_light.light_color = Color("#ffb860")
	beacon_light.light_energy = 3.0
	beacon_light.omni_range = 34.0
	beacon_light.position = Vector3(0.0, 1.2, 0.0)
	beacon_fire.add_child(beacon_light)
	r.interact(self, stone + Vector3(-2.2, 0.0, 1.6), "Light", "the Hearthward beacon", func(gm):
		GameState.set_flag("beacon.hearthward.lit")
		gm.show_toast("A rope and pulley lift the coal pan up the tower. The beacon catches: a warm light over the canopy that the whole forest can see.", Color("#ffcf8a"), 6.0)
		gm.play_chime(0.3)
		refresh(), {"id": "v_hearth:beacon", "consumed_flag": "beacon.hearthward.lit", "color": Color("#ffcf8a"),
			"condition": func() -> bool: return GameState.has_flag("npc.nera.met"),
			"blocked": "The beacon's coal pan is cold. It is Hearthward's to light: ask Nera."})
	k.light(self, base + Vector3(4.0, 3.0, -4.0), Color("#ffb860"), 0.8, 12.0)

# --------------------------------------------------------------------------------- Houses --------
func _houses() -> void:
	var spots := [
		["herbalist_hut", Vector3(-305.0, 0.0, 23.0), "aune"],       # Mother Aune, the healer
		["workshop", Vector3(-336.0, 0.0, 25.0), "hollis"],          # Hollis Brack, timber-wright
		["house_long", Vector3(-340.0, 0.0, -6.0), "hall"],
		["house_two_storey", Vector3(-304.0, 0.0, -11.0), "dov"],
		["storehouse", Vector3(-324.0, 0.0, -20.0), "store"],        # the seed store (A Debt to Hearthward)
	]
	for s in spots:
		var p: Vector3 = s[1]
		p.y = _gy(p.x, p.z) - 0.1
		var yaw := _face_center(p)
		v.arch(self, String(s[0]), p, yaw, 1.0, "mesh")
		v.foot_dress(p, Vector2(4.6, 4.2), yaw, 6)
		# A porch lamp each (warm caps through the mist).
		var fwd := Vector3(-sin(deg_to_rad(yaw)), 0.0, -cos(deg_to_rad(yaw)))
		k.light(self, p + fwd * 4.6 + Vector3(0, 2.8, 0), Color("#ffb060"), 0.7, 7.0)
	preload("res://scripts/world/wild.gd").hearthward(k, self, spots, _face_center, _gy)
	# Hollis's workbench outside his shop: the mended beacon lens sits on it (The Broken Watch).
	var bench := Vector3(-331.0, _gy(-331.0, 19.0), 19.0)
	k.box(self, Vector3(2.2, 0.9, 0.9), bench + Vector3(0, 0.45, 0), v.m("timber_dark"), true, Vector3(0, 20, 0))
	k.box(self, Vector3(0.6, 0.3, 0.4), bench + Vector3(-0.6, 1.05, 0.1), v.m("timber"), false)
	lens_on_bench = Node3D.new()
	lens_on_bench.position = bench + Vector3(0.5, 0.98, 0.0)
	add_child(lens_on_bench)
	k.cyl(lens_on_bench, 0.28, 0.28, 0.08, Vector3.ZERO, v.m("v_glow_teal"), false, 12, Vector3(70.0, 0.0, 0.0))
	r.interact(self, bench + Vector3(0.6, 0.0, -1.0), "Take", "the mended beacon lens", func(gm):
		r.give("quest.v_watch_lens")
		GameState.set_flag("vareth.watch.lens_taken")
		lens_on_bench.visible = false, {"id": "v_hearth:lens", "one_shot": true, "consumed_flag": "vareth.watch.lens_taken", "color": Color("#a8ffd0"),
			"condition": func() -> bool: return GameState.has_flag("npc.ketter.asked"),
			"blocked": "A green lens in a copper rim, mended with resin. Hollis is keeping it for someone."})
	# The seed store (A Debt to Hearthward): returned sacks are handed in here.
	var store := Vector3(-324.0, _gy(-324.0, -14.5), -14.5)
	r.interact(self, store, "Return", "the seed sacks to the store", func(gm):
		GameState.remove_item("quest.v_seed_stores", 1)
		GameState.set_flag("vareth.debt.sacks_home")
		gm.show_toast("The sacks go back on the store shelf. Someone has already chalked a tally beside them.", Color("#e8dcc8")), {"id": "v_hearth:store", "consumed_flag": "vareth.debt.sacks_home",
			"condition": func() -> bool: return GameState.has_item("quest.v_seed_stores"), "blocked": "Hearthward's seed store. Three shelves are bare."})

# --------------------------------------------------------------------------------- Palisade ------
func _palisade() -> void:
	# A partial ring: stakes where the forest is thin, gaps at the four roads.
	var n := 26
	for i in range(n):
		var a := TAU * float(i) / float(n)
		var p := Vector3(C.x + cos(a) * 33.0 * 1.12, 0.0, C.z + sin(a) * 31.0)
		var deg := fposmod(rad_to_deg(a), 360.0)
		# Road gaps: east (gate), south-east (aqueduct), north-west (grove), west (sanctum).
		if deg < 14.0 or deg > 346.0 or (deg > 48.0 and deg < 66.0) or (deg > 196.0 and deg < 214.0) or (deg > 166.0 and deg < 184.0) or (deg > 224.0 and deg < 236.0):
			continue
		p.y = _gy(p.x, p.z) - 0.2
		v.arch(self, "palisade_segment", p, -rad_to_deg(a) + 90.0, 1.0, "box")
	# East gate posts with lanterns (region kit: a roofed gatehouse on stone footings, a young
	# tree grown up through its north post; the posts stay as colliders).
	var gatehouse: bool = v.has_region_piece("vr_hearth_gate")
	for side in [-1.0, 1.0]:
		var gp := Vector3(GATE_E.x, 0.0, GATE_E.y + side * 3.2)
		gp.y = _gy(gp.x, gp.z)
		var post: MeshInstance3D = k.cyl(self, 0.3, 0.32, 6.0, gp + Vector3(0, 3.0, 0), v.m("timber_dark"), true, 8)
		var lamp: MeshInstance3D = k.box(self, Vector3(0.4, 0.5, 0.4), gp + Vector3(0, 5.6, 0), v.m("v_lamp"), false)
		k.light(self, gp + Vector3(0.6, 5.4, 0) if not gatehouse else gp + Vector3(0.95, 4.6, 0), Color("#ffb060"), 1.0, 9.0)
		if gatehouse:
			post.visible = false
			lamp.visible = false
	var beam: MeshInstance3D = k.box(self, Vector3(0.6, 0.5, 7.0), Vector3(GATE_E.x, _gy(GATE_E.x, GATE_E.y) + 6.2, GATE_E.y), v.m("timber_dark"), false)
	if gatehouse:
		beam.visible = false
		var gy0 := minf(_gy(GATE_E.x, GATE_E.y - 3.2), _gy(GATE_E.x, GATE_E.y + 3.2))
		v.arch(self, "vr_hearth_gate", Vector3(GATE_E.x, gy0, GATE_E.y), 90.0, 1.0, "")
	k.sign_text(self, Vector3(GATE_E.x + 0.4, _gy(GATE_E.x, GATE_E.y) + 6.2, GATE_E.y), 90.0, "HEARTHWARD", 56, Color("#f0d8a8"))

# --------------------------------------------------------------------------- Market and lamps ----
func _market_and_lamps() -> void:
	for mp in [[Vector3(-313.0, 0, -3.0), 30.0], [Vector3(-327.0, 0, -1.5), -20.0]]:
		var p: Vector3 = mp[0]
		p.y = _gy(p.x, p.z)
		v.arch(self, "market_stall", p, mp[1], 1.0, "box")
	for i in range(10):
		var a := TAU * float(i) / 10.0 + 0.2
		var p := Vector3(C.x + cos(a) * 19.0, 0.0, C.z + sin(a) * 17.0)
		p.y = _gy(p.x, p.z)
		v.arch(self, "lantern_post", p, rad_to_deg(a), 1.0, "")
		var l := OmniLight3D.new()
		l.light_color = Color("#ffb060")
		l.light_energy = 0.8
		l.omni_range = 7.0
		l.position = p + Vector3(0.7, 2.4, 0.0).rotated(Vector3.UP, -a)
		add_child(l)
	# Raised walkways between platforms round two trunks (canon: grown round, never nailed).
	var t1 := Vector2(-309.0, 34.0)
	var t2 := Vector2(-334.0, 38.0)
	v.tree("broadleaf_giant_a", t1.x, t1.y, 1.0, 0.3)
	v.tree("broadleaf_giant_b", t2.x, t2.y, 1.0, 2.0)
	var y1: float = _gy(t1.x, t1.y) + 4.0
	v.deck(self, Vector3(t1.x, y1, t1.y), 3.4, true, 2.0)
	v.deck(self, Vector3(t2.x, y1 + 0.6, t2.y), 3.4, true, 2.2)
	v.walk_span(self, Vector3(t1.x - 3.3, y1, t1.y + 0.6), Vector3(t2.x + 3.3, y1 + 0.6, t2.y - 0.4))
	r.ladder(self, Vector3(t1.x + 2.2, _gy(t1.x + 2.2, t1.y - 2.6), t1.y - 2.6), Vector3(t1.x + 1.6, y1, t1.y - 2.0), Vector3(-0.5, 0, 0.8).normalized(), "the platform ladder")
	v.cache(self, Vector3(t2.x, y1 + 0.6, t2.y - 2.6), 0.0, "v_hearth_platform", {"material.root_resin": 1}, 20, "a child's hoard of resin")

func _watch() -> void:
	var p := Vector3(-297.0, 0.0, 16.0)
	p.y = _gy(p.x, p.z)
	v.arch(self, "watch_platform", p, -90.0, 1.0, "mesh")
	k.light(self, p + Vector3(0, 8.4, 0), Color("#ffb060"), 1.2, 14.0)

# ------------------------------------------------------------------------------ Daily life -------
## The clutter of a working refuge: the communal hearth, the root-wardens' shrine, and props by the
## buildings that use them. Props carry no colliders so no NPC route or interaction is blocked.
const PROPS := [
	["communal_fire", Vector2(-320.0, 1.0), 0.0],
	["shrine", Vector2(-341.0, 10.0), -90.0],
	["firewood_stack", Vector2(-341.5, 20.5), 30.0], ["hand_cart", Vector2(-329.0, 27.5), 110.0],
	["sack_pile", Vector2(-320.0, -16.5), 20.0], ["crate_stack", Vector2(-328.5, -16.0), -15.0],
	["barrel", Vector2(-319.4, -18.9), 0.0], ["barrel", Vector2(-318.6, -19.9), 40.0],
	["basket_set", Vector2(-309.5, 27.0), 70.0], ["water_trough", Vector2(-300.5, 25.5), 100.0],
	["barrel", Vector2(-310.8, -4.6), 10.0], ["crate", Vector2(-329.6, -3.9), 25.0], ["basket_set", Vector2(-314.8, -5.2), 0.0],
	["bench_table", Vector2(-334.0, 0.5), 75.0],
	["weapon_rack", Vector2(-297.6, -7.2), 90.0],
	["drying_rack", Vector2(-312.0, 30.5), 15.0],
	["crate", Vector2(-299.8, -7.0), 5.0], ["barrel", Vector2(-299.6, -8.3), 0.0],
]

## Region pass 4: the settlement grows past its palisade. Outlying cottages with kitchen gardens
## on the north and south roads, a roofed well by the hearth, and a rope bridge from the beacon
## tower's gallery to the watchtower and on to the gatehouse. Bridges are visual only (out of reach).
func _region_layout() -> void:
	if not v.has_region_piece("vr_cottage"):
		return
	for cs in [[Vector2(-341.0, -31.0), 0], [Vector2(-299.0, -32.5), 1], [Vector2(-326.0, 64.0), 2]]:      # the third clear of the junction tower, whose ladder is the way onto the aqueduct
		var q: Vector2 = cs[0]
		v.clear(q, 9.0)
		var p := Vector3(q.x, _gy(q.x, q.y) - 0.1, q.y)
		v.arch(self, "vr_cottage", p, _face_center(p), 1.0, "box")
		var fwd := Vector3(-sin(deg_to_rad(_face_center(p))), 0.0, -cos(deg_to_rad(_face_center(p))))
		k.light(self, p + fwd * 3.4 + Vector3(0, 2.6, 0), Color("#ffb060"), 0.6, 7.0)
	# Region pass 5: working yards. A smithy among the north cottages, a sawpit by the south road.
	if v.has_region_piece("vr_smithy"):
		for wk in [["vr_smithy", Vector2(-320.0, -34.5)], ["vr_sawpit", Vector2(-333.0, 46.0)]]:
			var wq: Vector2 = wk[1]
			v.clear(wq, 6.0)
			var wpos := Vector3(wq.x, _gy(wq.x, wq.y) - 0.05, wq.y)
			v.arch(self, String(wk[0]), wpos, _face_center(wpos), 1.0, "box")
		var forge := Vector3(-320.0, _gy(-320.0, -34.5), -34.5)
		k.light(self, forge + Vector3(0.0, 1.6, 0.0), Color("#ff9a40"), 1.6, 8.0)
	var wp := Vector3(-311.0, _gy(-311.0, 14.0), 14.0)
	v.arch(self, "vr_well", wp, 20.0, 1.0, "box")
	# Rope bridges: tower gallery (8.8 m) -> watchtower deck (6.7 m) -> gatehouse (6 m).
	var base := Vector3(C.x, _gy(C.x, C.z) - 0.3, C.z)
	var g0 := base + Vector3(3.4, 8.8, 0.0).rotated(Vector3.UP, deg_to_rad(18.0))
	var wt := Vector3(-297.0, _gy(-297.0, 16.0), 16.0)
	var w0 := wt + Vector3(-1.8, 6.7, -0.3)
	var w1 := wt + Vector3(0.2, 6.7, -1.8)
	var gh := Vector3(GATE_E.x - 0.4, _gy(GATE_E.x, GATE_E.y) + 6.0, GATE_E.y + 3.0)
	v.span_piece(self, "vr_rope_bridge", g0, w0, 10.0)
	v.span_piece(self, "vr_rope_bridge", w1, gh, 10.0)

func _daily_life() -> void:
	for e in PROPS:
		var q: Vector2 = e[1]
		var p := Vector3(q.x, _gy(q.x, q.y) - 0.03, q.y)
		v.arch(self, String(e[0]), p, float(e[2]), 1.0, "")
	# The hearth burns day and night: a low, warm light that flickers in tick().
	var hp := Vector3(-320.0, _gy(-320.0, 1.0), 1.0)
	hearth_light = OmniLight3D.new()
	hearth_light.light_color = Color("#ff9a48")
	hearth_light.light_energy = 1.4
	hearth_light.omni_range = 9.0
	hearth_light.position = hp + Vector3(0.0, 0.9, 0.0)
	add_child(hearth_light)
	var smoke := GPUParticles3D.new()
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0)
	pm.spread = 12.0
	pm.initial_velocity_min = 0.6
	pm.initial_velocity_max = 1.1
	pm.gravity = Vector3(0.15, 0.25, 0.0)
	pm.scale_min = 0.8
	pm.scale_max = 2.2
	smoke.process_material = pm
	var qm := QuadMesh.new()
	qm.size = Vector2(1.0, 1.0)
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.55, 0.52, 0.48, 0.22)
	var puff := GradientTexture2D.new()          # soft round puff, not a hard square
	puff.fill = GradientTexture2D.FILL_RADIAL
	puff.fill_from = Vector2(0.5, 0.5)
	puff.fill_to = Vector2(1.0, 0.5)
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 1, 1, 1))
	gr.set_color(1, Color(1, 1, 1, 0))
	puff.gradient = gr
	sm.albedo_texture = puff
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	qm.material = sm
	smoke.draw_pass_1 = qm
	smoke.amount = 18
	smoke.lifetime = 5.0
	smoke.position = hp + Vector3(0.0, 0.6, 0.0)
	smoke.visibility_range_end = 80.0
	add_child(smoke)

# --------------------------------------------------------------------------------- People -------
func _npc(id: String, title: String, pos: Vector3, yaw: float, path: Array = [], speed: float = 1.1, clip: String = "Idle") -> void:
	pos.y = _gy(pos.x, pos.z)
	var node = r.npc_figure(self, pos, yaw, id)
	var it = r.interact(node, Vector3(0.0, 0.0, -1.2), "Talk to", title, func(gm): gm.start_dialogue(id), {"id": "npc:" + id, "radius": 2.8, "height": 2.4, "color": Color("#ffcf8a")})
	var pts: Array = []
	for q in path:
		var qp: Vector3 = q
		qp.y = _gy(qp.x, qp.z)
		pts.append(qp)
	npcs[id] = {"node": node, "path": pts, "t": 0.0, "i": 0, "speed": speed, "clip": clip, "wait": 0.0}

func _people() -> void:
	_npc("nera", "Nera Vale", Vector3(-313.5, 0, 6.0), 60.0)
	_npc("hollis", "Hollis Brack", Vector3(-332.5, 0, 17.8), 20.0, [], 1.0, "Work")
	_npc("aune", "Mother Aune", Vector3(-306.5, 0, 18.4), 200.0, [], 1.0, "Work")
	_npc("sefa", "Sefa Rook", Vector3(-294.5, 0, -3.0), 90.0, [Vector3(-294.5, 0, -3.5), Vector3(-294.5, 0, 6.5), Vector3(-299.0, 0, 9.0), Vector3(-294.5, 0, 6.5)], 1.2)
	_npc("dov", "Dov Marren", Vector3(-312.0, 0, -6.5), 180.0, [Vector3(-312.0, 0, -6.5), Vector3(-306.0, 0, -6.0), Vector3(-312.0, 0, -6.5), Vector3(-325.0, 0, -4.5)], 0.9)
	_npc("ketter", "Old Ketter", Vector3(-300.5, 0, 20.2), 340.0, [], 1.0, "Sit")
	k.box(self, Vector3(1.6, 0.45, 0.5), Vector3(-300.5, _gy(-300.5, 20.2) + 0.22, 20.2), v.m("timber_dark"), true, Vector3(0, 70, 0))
	_npc("wren", "Wren Tallow", Vector3(-316.5, 0, 3.0), 20.0)
	_npc("ama", "Ama Fennick", Vector3(-303.5, 0, 17.0), 160.0)
	_folk()

const Folk := preload("res://scripts/world/folk.gd")
const AFTER := "boss.monarch.choice_made"
var folk

## The rest of Hearthward, at the work a settlement always has. Two families come back after the Monarch.
func _folk() -> void:
	folk = Folk.new()
	add_child(folk)
	folk.setup(r, g, _gy)
	var p := func(x: float, z: float) -> Vector3: return Vector3(x, 0, z)
	folk.add("vh_wood", [[p.call(-325.4, 7.4), "Work", 18.0, 120.0], [p.call(-321.4, 4.4), "Idle", 5.0, 60.0], [p.call(-327.6, 3.4), "Idle", 4.0, 200.0]], {"title": "a woodcutter", "says": ["Fallen wood only. You learn to listen for it.", "Hollis counts the nails. I count the axes. We've never compared.", "That one's been dead nine years. Still won't lie down."]})
	folk.add("vh_weaver", [[p.call(-309.6, -9.4), "Work", 26.0, 30.0], [p.call(-314.6, -2.0), "Idle", 7.0, 330.0]], {"title": "a weaver", "speed": 0.9, "says": ["Nettle. It only stings the first year.", "Red for the gate, green for the roof. Don't ask me why, ask my mother. She didn't know either."]})
	folk.add("vh_sweep", [[p.call(-316.4, 9.6), "Sweep", 14.0, 80.0], [p.call(-322.0, 9.8), "Sweep", 14.0, 20.0], [p.call(-324.4, -3.0), "Sweep", 12.0, 300.0]], {"title": "a sweeper", "speed": 0.8, "says": ["It's a forest. I know it's a forest. I'm still sweeping.", "Boots. Everyone has boots."]})
	folk.add("vh_child", [[p.call(-316.0, -1.6), "Idle", 1.5], [p.call(-324.6, 0.6), "Idle", 1.0], [p.call(-322.0, 7.0), "Idle", 2.5], [p.call(-314.4, 4.6), "Idle", 0.6]], {"title": "a child, running", "speed": 2.5, "says": ["I'm a deer.", "I'm not a deer any more. I'm the Monarch. You have to go round me.", "Is that sword heavy? Can I see it be heavy?"]})
	folk.add("vh_weaver", [[p.call(-299.4, 8.8), "Idle", 10.0, 90.0], [p.call(-303.0, 3.0), "Idle", 10.0, 250.0]], {"title": "someone new to the gate", "flag": AFTER, "dye": Color(0.75, 0.9, 1.3), "says": ["We came by the gorge. The road let us.", "They gave us a roof and didn't ask what we'd pay. I keep waiting for them to ask."]})
	folk.add("vh_wood", [[p.call(-318.6, -12.4), "Work", 20.0, 200.0], [p.call(-322.6, -10.6), "Idle", 6.0, 40.0]], {"title": "a new hand", "flag": AFTER, "dye": Color(1.3, 0.85, 0.7), "says": ["Three days. Already they've got me carrying.", "It's quieter than it was, isn't it? The forest. I thought it was me."]})
	folk.add("perrin", [[p.call(-307.6, 10.0), "Idle", 14.0, 60.0], [p.call(-309.8, 13.6), "Work", 14.0, 160.0]], {"id": "perrin", "title": "Perrin", "speed": 0.8, "flag": "npc.perrin.told"})

func _folk_shelter() -> void:
	# After A Debt to Hearthward is settled kindly, river folk sleep under the south platform.
	folk_shelter = Node3D.new()
	add_child(folk_shelter)
	var p := Vector3(-322.0, 0.0, 34.0)
	p.y = _gy(p.x, p.z)
	for i in range(3):
		k.box(folk_shelter, Vector3(2.2, 0.1, 1.8), p + Vector3(-3.0 + i * 3.0, 1.3, 0.0), v.m("v_cloth_green"), false, Vector3(15.0, 0, 0))
	k.cyl(folk_shelter, 0.5, 0.6, 0.2, p + Vector3(0, 0.1, 2.2), v.m("slate"), false, 8)
	var l := OmniLight3D.new()
	l.light_color = Color("#ffa860")
	l.light_energy = 0.8
	l.omni_range = 6.0
	l.position = p + Vector3(0, 1.0, 2.2)
	folk_shelter.add_child(l)
	r.npc_figure(folk_shelter, p + Vector3(1.5, 0.0, 1.0), 200.0, "tobin")

## The last casting from Vareth's foundry, used as a boundary stone since. The Silverspine Lift in the
## Sanctuary's east needs its core; the Monarch's roots hold it until the Monarch is settled.
func _foundry_stone() -> void:
	if not preload("res://scripts/world/aetherion/aetherion_region.gd").wanted():
		return
	var art := preload("res://scripts/world/aetherion/aetherion_art.gd").new(r, k)
	var p := Vector3(-309.5, _gy(-309.5, -3.6) - 0.15, -3.6)
	art.piece(self, "ae_weight", p, 25.0, {"s": 1.5, "tilt": Vector3(4, 0, -6)})
	r.interact(self, p + Vector3(0, 0, 1.2), "Draw the core from", "the foundry stone", func(gm):
		GameState.set_flag("route.aetherion_lift.core")
		r.give("key.a_counterweight")
		gm.play_rumble(), {"id": "foundry:core", "one_shot": true, "consumed_flag": "route.aetherion_lift.core", "color": Color("#9fd0ff"),
		"condition": func() -> bool: return GameState.has_flag("boss.monarch.choice_made") or GameState.has_flag("boss.monarch.defeated"),
		"blocked": "A cast weight with Vareth's foundry mark. Roots run through the core of it, and they are holding on."})

func refresh() -> void:
	var lit := GameState.has_flag("beacon.hearthward.lit")
	if beacon_light != null:
		beacon_light.visible = lit
	if lens_on_bench != null:
		lens_on_bench.visible = not GameState.has_flag("vareth.watch.lens_taken")
	if npcs.has("wren"):
		_show_npc("wren", GameState.has_flag("npc.nera.map_delivered"))
	if npcs.has("ama"):
		_show_npc("ama", GameState.has_flag("vareth.ama.freed"))
	if folk_shelter != null:
		folk_shelter.visible = GameState.has_flag("vareth.river_folk.welcome")

func _show_npc(id: String, on: bool) -> void:
	var n: Node3D = npcs[id]["node"]
	n.visible = on
	for c in n.find_children("*", "Interactable", true, false):
		var it := c as Interactable
		it.condition = (func() -> bool: return true) if on else (func() -> bool: return false)
		it.blocked_text = func() -> String: return ""
		it.radius = 2.8 if on else 0.0

func tick(delta: float) -> void:
	if hearth_light != null:
		_flicker_t += delta
		hearth_light.light_energy = 1.3 + sin(_flicker_t * 7.3) * 0.12 + sin(_flicker_t * 13.1) * 0.08
	if folk != null:
		folk.tick(delta)
	# Activity loops: walkers follow their paths and pause at each point; workers play Talk loops.
	for id in npcs:
		var e: Dictionary = npcs[id]
		var node: Node3D = e["node"]
		if not node.visible or not node.is_inside_tree():
			continue
		var model: Node = node.get_node_or_null("Model")
		var path: Array = e["path"]
		if path.size() < 2:
			if model != null and String(e["clip"]) != "Idle" and g.get("talking_npc") != id:
				CharacterModel.play(model, String(e["clip"]))
			continue
		if g.get("talking_npc") == id:
			if model != null:
				CharacterModel.play(model, "Idle")
			continue
		if float(e["wait"]) > 0.0:
			e["wait"] = float(e["wait"]) - delta
			if model != null:
				CharacterModel.play(model, "Idle")
			continue
		var target: Vector3 = path[int(e["i"])]
		var to := target - node.position
		to.y = 0.0
		if to.length() < 0.2:
			e["i"] = (int(e["i"]) + 1) % path.size()
			e["wait"] = 2.5
			continue
		var step := to.normalized() * float(e["speed"]) * delta
		node.position += step if step.length() < to.length() else to
		node.position.y = _gy(node.position.x, node.position.z)
		node.rotation.y = atan2(-to.x, -to.z)
		if model != null:
			CharacterModel.play(model, "Walk")
