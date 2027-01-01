extends "res://scripts/combat/boss_scene.gd"
## Hadric Sorn, called the Ashen Tyrant, in the Hall of Names. A smith who became a king because nobody else would hold the torch.
## Slow to begin and hard to stop; he never hurries a blow and never wastes one.
##  I   The Furnace (to 66%): his plate is hot from the forge and a sword skids off it. Four stone troughs stand in the floor
##      for quenching: bring him through one, and the iron goes black and cracks. That is when he can be hurt.
##  II  The Collapse (to 32%): he opens the vents. The floor goes in rings from the outside, and what is left spits fire.
##      Once, the fire runs at the names in the middle; he leaves the fight, puts himself in front of them and holds it off with his
##      own body. He does not defend himself while he does it.
##  III The Last Stand: the armour is spent and he takes it off. One island, his names, and his hands. After every great
##      blow he has to find his breath.
## He is not finished with the sword. He goes to his knees, and the rest is said (chapter4.gd).

const Lent := preload("res://scripts/combat/lent_moves.gd")
const FIRE := Color(1.0, 0.36, 0.08)
const PX := ["MxGreatCut", "MxGreatChain", "MxHighSpin", "MxGreatKick", "MxChop", "MxRising", "MxSlide", "MxGut", "MxReel", "MxDieKnees", "MxRoar"]
const DX := ["DxIdle", "DxWalk", "DxBack", "DxRun", "DxS1", "DxS2", "DxLeap", "DxHitB", "DxCast", "DxWard"]
const BURN := 9.0
const QUENCHED := 13.0          # seconds the iron stays black

var cit                        # citadel.gd: his floor
var heat := 1.0
var crack := 0.0
var cold_t := 0.0
var quenches := 0
var skids := 0
var told := {}
var pools: Array = []           # {"n", "m", "pos", "r", "left", "of", "lane": dir or null, "len"}
var waves: Array = []
var vents: Array = []           # {"pos", "left"}
var vent_t := 3.0
var guarded := false            # he has stood in front of the names
var held_blows := 0             # and how often Kael struck him while he did
var doomed := false
var ending := false
var rush_d := Vector3.ZERO
var rush_hit := false
var spent := 0                  # times he had to stop for breath
var bare := false
var fell := 0
var _plate: ShaderMaterial
var _hall: OmniLight3D

## In his plate he is the dragon's knight (tools/blender/refit, DRAGON NEMESIS); with it off, the man. `--cast3`: his own face from the first.
const PLATED := "res://assets/characters/cast/sorn_nemesis.glb"
static func plated() -> bool:
	for x in ["--cast1", "--cast2", "--cast3"]:
		if OS.get_cmdline_user_args().has(x): return false
	return ResourceLoader.exists(PLATED)
func model_path() -> String: return "res://assets/characters/cast/sorn_bare.glb" if bare else PLATED if plated() else "res://assets/characters/cast/sorn.glb"
func model_scale() -> float: return 1.09
func radius() -> float: return 0.72
func voice() -> String: return "breaker"
func heft() -> float: return 1.35
func butt() -> float: return 0.16
func star_size() -> float: return 0.8
func weapon_hand() -> String: return "hand_r"
func trail_color() -> Color: return Color(1.0, 0.62, 0.30, 0.55)
func throws_kael() -> bool: return false         # there is less floor each time
func fling() -> float: return 0.0 if state in ["hold", "knees", "rush"] else 3.0
func drops() -> bool: return false
func breaks_ground() -> bool: return true
func flesh() -> Array:
	return [["thigh.L", "shin.L", 0.15], ["thigh.R", "shin.R", 0.15], ["shin.L", "foot.L", 0.12], ["shin.R", "foot.R", 0.12], ["hips", "chest", 0.27], ["chest", "neck", 0.28], ["neck", "head", 0.16],
		["upper_arm.L", "forearm.L", 0.13], ["forearm.L", "hand.L", 0.11], ["upper_arm.R", "forearm.R", 0.13], ["forearm.R", "hand.R", 0.11]]

var schooled := false
func loops() -> Array: return ["DxIdle", "DxWalk", "DxBack", "DxRun", "DxS1", "DxS2", "DxWard"]
func gaits() -> Dictionary:
	return {"idle": ["DxIdle", 0.0], "walk": ["DxWalk", 1.46], "back": ["DxBack", 1.1], "run": ["DxRun", 3.97], "left": ["DxS2", 1.06], "right": ["DxS1", 1.19]} if schooled else super.gaits()
func walk_speed() -> float: return [1.9, 2.2, 2.5][phase - 1]
func run_speed() -> float: return 4.3 if schooled else 0.0
func run_from() -> float: return 6.0
func near() -> float: return 3.0
func circles() -> bool: return schooled
func hold_chance() -> float: return [0.22, 0.34, 0.42][phase - 1]
func phase_at() -> Array: return [0.66, 0.32]
func intro_clip() -> String: return "Roar"
func death_clip() -> String: return "MxDieKnees" if schooled else "Death"
func flinch_clip(kind: String) -> String:
	if not schooled:
		return super.flinch_clip(kind)
	return "" if kind == "light" else "MxGut" if kind == "heavy" else "MxReel"

func lend_moves() -> void:
	var p := borrow("people.glb", PX)
	schooled = borrow("duelist.glb", DX) and p
	var miss: Array = Lent.lend(model, ap, Lent.CAPTAIN, {"Roar": "Special", "Cleave": "Attack2", "Cuts": "Attack1"})
	miss += Lent.lend(model, ap, Lent.KAEL, {"Shoulder": "Shield_Dash", "Brace": "Fixing_Kneeling", "Cuthand": "Fixing_Kneeling"})
	if not miss.is_empty():
		push_warning("tyrant: moves missing " + str(miss))

func events() -> Dictionary:
	if not schooled:      # his own few clips, for a copy of the game without the borrowed ones
		return {"Cuts": [[0.50, "a_on"], [0.66, "a_off"], [1.00, "b_on"], [1.14, "b_off"], [1.53, "c_on"], [1.68, "c_off"]], "Cleave": [[0.79, "g_on"], [0.93, "g_off"]], "Leap": [[0.97, "o_on"], [1.10, "o_off"]]}
	return {
		"MxGreatCut": [[0.78, "g_on"], [1.02, "g_off"]],
		"MxGreatChain": [[0.72, "a_on"], [0.88, "a_off"], [1.64, "b_on"], [1.80, "b_off"], [2.56, "c_on"], [2.74, "c_off"]],
		"MxHighSpin": [[0.76, "s_on"], [0.92, "s_off"], [1.02, "t_on"], [1.16, "t_off"]],
		"MxChop": [[0.55, "h_on"], [0.72, "h_off"]],
		"MxRising": [[0.76, "r_on"], [0.92, "r_off"]],
		"MxGreatKick": [[0.50, "k_on"], [0.64, "k_off"]],
		"DxLeap": [[1.10, "o_on"], [1.26, "o_off"]],
		"DxCast": [[1.70, "vent"]],
	}

func attacks() -> Array:
	if not schooled:
		return [{"id": "cuts", "clip": "Cuts", "min": 0.0, "max": 3.8, "weight": 1.2, "cool": 0.8, "step": 1.6, "turn": 2.6,
				"strikes": [{"on": "a_on", "off": "a_off", "zone": [-0.3, 3.5, 1.9], "dmg": 16.0}, {"on": "b_on", "off": "b_off", "zone": [-0.3, 3.5, 1.9], "dmg": 16.0}, {"on": "c_on", "off": "c_off", "zone": [-0.3, 3.7, 1.7], "dmg": 26.0, "heavy": true}]},
			{"id": "great", "clip": "Cleave", "min": 0.0, "max": 4.2, "weight": 1.0, "cool": 0.8, "step": 1.6, "turn": 2.4, "strikes": [{"on": "g_on", "off": "g_off", "zone": [-0.4, 3.9, 2.4], "dmg": 28.0, "heavy": true}]},
			{"id": "brand", "clip": "Leap", "min": 2.4, "max": 9.0, "weight": 1.2, "cool": 0.9, "cd": 5.0, "turn": 2.0, "strikes": [{"on": "o_on", "off": "o_off", "zone": [-0.4, 3.4, 1.6], "dmg": 32.0, "heavy": true, "red": true}]},
			{"id": "rush", "clip": "Shoulder", "min": 5.0, "max": 20.0, "weight": 1.6, "cool": 0.8, "cd": 6.0, "red": true, "strikes": []}]
	var out := [
		{"id": "chop", "clip": "MxChop", "min": 0.0, "max": 3.6, "weight": 1.3, "cool": 0.4, "speed": 0.95, "step": 1.5, "turn": 3.0,
			"strikes": [{"on": "h_on", "off": "h_off", "zone": [-0.3, 3.4, 1.7], "dmg": 18.0}]},
		{"id": "rising", "clip": "MxRising", "min": 0.0, "max": 3.8, "weight": 1.0, "cool": 0.45, "speed": 1.12, "step": 1.6, "turn": 2.8,
			"strikes": [{"on": "r_on", "off": "r_off", "zone": [-0.3, 3.6, 1.5], "dmg": 20.0}]},
		{"id": "great", "clip": "MxGreatCut", "min": 0.0, "max": 4.6, "weight": 1.3, "cool": 0.75, "speed": 1.0, "step": 2.6, "turn": 2.4,
			"strikes": [{"on": "g_on", "off": "g_off", "zone": [-0.4, 3.9, 2.4], "dmg": 29.0, "heavy": true}]},
		{"id": "chain", "clip": "MxGreatChain", "min": 0.0, "max": 4.2, "weight": 1.0, "cool": 1.0, "cd": 7.0, "speed": 1.12, "step": 1.9, "turn": 2.6,
			"strikes": [{"on": "a_on", "off": "a_off", "zone": [-0.3, 3.6, 2.0], "dmg": 17.0}, {"on": "b_on", "off": "b_off", "zone": [-0.3, 3.6, 2.0], "dmg": 19.0}, {"on": "c_on", "off": "c_off", "zone": [-0.3, 3.8, 2.2], "dmg": 30.0, "heavy": true}]},
		{"id": "boot", "clip": "MxGreatKick", "foot": true, "min": 0.0, "max": 2.6, "weight": 0.8, "cool": 0.25, "cd": 5.0, "speed": 1.05, "step": 1.6, "turn": 3.0,
			"strikes": [{"on": "k_on", "off": "k_off", "zone": [-0.2, 2.4, 0.9], "dmg": 12.0, "heavy": true}]},
		# he strikes the floor, and the floor remembers it
		{"id": "brand", "clip": "DxLeap", "min": 2.4, "max": 9.0, "weight": 1.4, "cool": 0.85, "cd": 5.5, "turn": 2.0, "speed": 1.05,
			"strikes": [{"on": "o_on", "off": "o_off", "zone": [-0.5, 3.3, 1.5], "dmg": 33.0, "heavy": true, "red": true}]},
		{"id": "wheel", "clip": "MxHighSpin", "min": 0.0, "max": 4.4, "weight": 0.9, "cool": 0.9, "cd": 8.0, "phase": 2, "turn": 2.0, "speed": 0.95, "step": 1.8,
			"strikes": [{"on": "s_on", "off": "s_off", "zone": [-0.4, 3.7, 2.4], "dmg": 19.0}, {"on": "t_on", "off": "t_off", "zone": [-0.4, 3.9, 2.6], "dmg": 27.0, "heavy": true}]},
	]
	if phase < 3:
		out.append({"id": "rush", "clip": "Shoulder", "min": 5.5, "max": 24.0, "weight": 1.9, "cool": 0.7, "cd": 6.5, "red": true, "strikes": []})
	if grasp != null and grasp.can():
		out.append({"id": "seize", "clip": "DxWalk", "min": 1.6, "max": 5.6, "weight": 1.5 if phase == 3 else 1.0, "cool": 0.6, "cd": 15.0, "red": true, "strikes": []})
	if phase == 2:
		out.append({"id": "vent", "clip": "DxCast", "min": 3.0, "max": 24.0, "weight": 1.2, "cool": 0.5, "cd": 10.0, "turn": 1.6, "speed": 1.6, "strikes": []})
	return out

## For a player who has understood it: where to stand so that the water is between them (tools/combat).
func lure(k: Vector3) -> Vector3:
	if not hot() or cit == null:
		return Vector3.INF
	var best := Vector3.INF
	var far_ := INF
	for q in cit.troughs:
		if not q["full"]:
			continue
		var at_: Vector3 = q["at"]
		var way := (at_ - _feet()) * Vector3(1, 0, 1)
		if way.length() < far_:
			far_ = way.length()
			best = at_ + way.normalized() * 4.4
	if best != Vector3.INF:
		best = mid() + ((best - mid()) * Vector3(1, 0, 1)).limit_length(28.0)
	return best

func hazards() -> Array:
	var out := []
	for q in vents:
		out.append({"pos": q["pos"], "r": 2.0, "left": q["left"]})
	for w in waves:
		var rel: Vector3 = (g.player.global_position - (w["o"] as Vector3)) * Vector3(1, 0, 1)
		var f := rel.dot(w["d"])
		if not w["hit"] and f > 0.0 and f < 13.0:
			out.append({"pos": (w["o"] as Vector3) + (w["d"] as Vector3) * f, "r": 1.2, "left": maxf(0.05, (f - float(w["x"])) / 14.0)})
	for p in pools:
		if p["lane"] == null:
			out.append({"pos": p["pos"], "r": p["r"], "left": 0.05})
	if grasp != null:
		out.append_array(grasp.hazard())
	if state == "rush":
		var rel2 := _to_kael()
		out.append({"pos": _feet() + rush_d * clampf(rel2.dot(rush_d), 0.0, 14.0), "r": 1.6, "left": maxf(0.05, rel2.length() / 9.5)})
	return out

func setup(game, visual: Node3D) -> bool:
	if not super.setup(game, visual) or ap == null:
		return false
	g.combat.giant.g = g
	cit = _floor()
	if cit != null:
		cit.reset()
	_plate_on()
	_cut_sword()
	_hot_sword()
	if music == null:
		music = preload("res://scripts/combat/boss_music.gd").make(g, "breaker")
		music.phase(1)
	grasp = preload("res://scripts/combat/grasp.gd").new(self, "fist")
	face = Vector3(0, 0, -1) if _to_kael().length() < 0.5 else _to_kael().normalized()
	return true

func _floor():
	if g.far == null:
		return null
	return g.far.get_node_or_null("Citadel") if g.far.get_node_or_null("Citadel") != null else g.far.find_child("Citadel", true, false)

func mid() -> Vector3: return cit.r.at(0, cit.C.y, cit.C.z) if cit != null else Vector3(0, 36, 1172)
## How far from the middle a man should stand: what has begun to go is already gone to him.
func safe_out() -> float:
	if cit == null:
		return 28.0
	for i in [3, 2, 1]:
		if not cit.rings[i]["gone"]:
			return float(cit.rings[i]["out"])
	return 9.0

# ------------------------------------------------------------------------------------------- the plate
## It glows by itself, so it needs no light and no new body: one more pass over what he wears.
func _plate_on() -> void:
	_plate = ShaderMaterial.new()
	_plate.shader = preload("res://assets/shaders/hot_armour.gdshader")
	var box := AABB()
	for m in _skins():
		box = box.merge(m.get_aabb()) if box.has_volume() else m.get_aabb()
	_plate.set_shader_parameter("collar", box.position.y + box.size.y * 0.815)
	if model_path() == PLATED:      # there is no face to spare
		_plate.set_shader_parameter("collar", 90.0)
	for m in _skins():
		for i in m.mesh.get_surface_count():
			var was: Material = m.get_active_material(i)
			if was == null or not (was.resource_name + (m.mesh as ArrayMesh).surface_get_name(i)).contains("outfit") and m.mesh.get_surface_count() > 1:
				continue
			if m.name in ["head", "hair", "beard", "brow", "eyes", "lash"]:
				continue
			if model_path() == PLATED and was is BaseMaterial3D:
				_plate.set_shader_parameter("drawn", (was as BaseMaterial3D).albedo_texture)
				_plate.set_shader_parameter("lines", 1.0)
			var mine := was.duplicate() as Material
			mine.next_pass = _plate
			m.set_surface_override_material(i, mine)

func _hot_sword() -> void:
	var glow := ShaderMaterial.new()
	glow.shader = preload("res://assets/shaders/hot_armour.gdshader")
	glow.set_shader_parameter("heat", 0.85)
	glow.set_shader_parameter("collar", 90.0)
	for n in [sword, loose]:
		if n == null:
			continue
		for i in n.mesh.get_surface_count():
			var was: Material = n.get_active_material(i)
			if was != null:
				var mine := was.duplicate() as Material
				mine.next_pass = glow
				n.set_surface_override_material(i, mine)

func hot() -> bool: return phase == 1 and cold_t <= 0.0 and heat > 0.4
func staggered() -> bool: return super.staggered() or state == "hold"

func damage_scale() -> float:
	if doomed or state == "knees":
		return 0.0
	if hot():
		return 0.16
	if state == "hold":
		return 1.5
	return super.damage_scale() * (1.3 if state == "spent" else 1.12 if phase == 1 else 1.0)

func on_strike(info: Dictionary) -> void:
	if state == "hold":
		held_blows += 1
		g.combat.sfx(voice() + "_pain", fb.at("head") if fb != null else _pos(), 0.0, 1.2)
		return
	if hot():
		if bool(info.get("ember", false)) and heat > 0.0:      # (a new game may bring it here early) fire does not frighten iron
			info["dmg"] = float(info["dmg"]) * 0.7
		skids += 1
		g.combat.fx.burst("metal", info.get("pos", _pos()), -face + Vector3.UP * 0.3, 1.6)
		g.push_vel += face * 2.2
		if skids == 4 and not told.has("hot"):
			told["hot"] = true
			_line("VOICE", "Iron that hot won't cut. Look for the water, Kael.")
		return
	super.on_strike(info)

func break_stance(secs: float) -> bool:
	if state in ["hold", "knees", "rush"] or hot():
		return false
	return super.break_stance(secs)

func _quench(i: int) -> void:
	cit.drain(i)
	quenches += 1
	cold_t = QUENCHED
	crack = minf(1.0, crack + 0.5)
	_stop_attack()
	_unmark()
	state = "stagger"
	t = 0.0
	stagger_len = 3.4
	_play("MxReel" if schooled else "Stagger", true, 0.72, 0.1)
	var p := _feet()
	g.combat.sfx("monarch_roar", p, 4.0, 1.7)      # steam
	g.combat.sfx(voice() + "_stagger", fb.at("head"), 4.0)
	g.combat.sfx("hit_stone", p, 3.0, 0.6)
	g.combat.fx.burst("frost", p + Vector3.UP * 0.6, Vector3.UP, 3.0)
	for q in 5:
		g.combat.fx.burst("haze" if q % 2 else "dust", p + Vector3(randf_range(-1, 1), 0.4 + q * 0.35, randf_range(-1, 1)), Vector3.UP, 2.2)
	_steam(p)
	g.cam_shake = maxf(g.cam_shake, 0.5)
	g.combat.slow_motion(0.35, 0.35)
	g.combat.duel.add(60.0)
	var o := p
	var f := face
	g.combat.giant.shot(1.5, func(x: float): return o + f * lerpf(4.2, 3.4, x) + f.cross(Vector3.UP) * 1.6 + Vector3.UP * lerpf(1.0, 1.4, x), func(_x: float): return o + Vector3.UP * 1.5, {"fov": 50.0, "in": 0.12, "out": 0.4})
	if not told.has("cold"):
		told["cold"] = true
		_line("SORN", "...Clever. My master used to do that to me.")

func _steam(p: Vector3) -> void:
	var c := CPUParticles3D.new()
	c.amount = 30
	c.one_shot = true
	c.explosiveness = 0.72
	c.lifetime = 2.6
	c.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	c.emission_sphere_radius = 1.1
	c.direction = Vector3.UP
	c.spread = 40.0
	c.initial_velocity_min = 1.4
	c.initial_velocity_max = 4.2
	c.gravity = Vector3(0, 0.8, 0)
	c.damping_min = 1.2
	c.damping_max = 2.4
	var q := QuadMesh.new()
	q.size = Vector2(2.0, 2.0)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = _puff()
	q.material = m
	c.mesh = q
	var sc := Curve.new()
	sc.add_point(Vector2(0, 0.35))
	sc.add_point(Vector2(1, 1.7))
	c.scale_amount_curve = sc
	var gr := Gradient.new()
	gr.set_color(0, Color(0.86, 0.80, 0.76, 0.0))
	gr.set_color(1, Color(0.62, 0.56, 0.54, 0.0))
	gr.add_point(0.12, Color(0.66, 0.60, 0.57, 0.17))
	c.color_ramp = gr
	g.world_root.add_child(c)
	c.global_position = p + Vector3.UP * 0.8
	c.emitting = true
	c.create_tween().tween_callback(c.queue_free).set_delay(4.0)

static var _puff_t: GradientTexture2D
static func _puff() -> Texture2D:
	if _puff_t == null:
		var gr := Gradient.new()
		gr.set_color(0, Color.WHITE)
		gr.set_color(1, Color(1, 1, 1, 0))
		gr.add_point(0.45, Color(1, 1, 1, 0.45))
		_puff_t = GradientTexture2D.new()
		_puff_t.gradient = gr
		_puff_t.fill = GradientTexture2D.FILL_RADIAL
		_puff_t.fill_from = Vector2(0.5, 0.5)
		_puff_t.fill_to = Vector2(1.0, 0.5)
		_puff_t.width = 64
		_puff_t.height = 64
	return _puff_t

func _line(who: String, words: String) -> void:
	if g.get("subs") != null:
		g.subs.now(who, words, 3.2)

# ------------------------------------------------------------------------------------------- the floor
func _hot_floor(p: Vector3, r: float, secs: float, lane = null, long := 0.0) -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(r * 2.0, r * 2.0 if lane == null else long)
	mi.mesh = pm
	var m := ShaderMaterial.new()
	m.shader = preload("res://assets/shaders/hot_floor.gdshader")
	m.set_shader_parameter("size", pm.size)
	m.set_shader_parameter("seed", randf() * 40.0)
	m.set_shader_parameter("square", 0.0 if lane == null else 1.0)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.world_root.add_child(mi)
	mi.global_position = Vector3(p.x, _ground(), p.z) + Vector3.UP * (0.035 + 0.002 * (pools.size() % 6))
	if lane != null:
		mi.rotation.y = atan2(-(lane as Vector3).x, -(lane as Vector3).z)
	pools.append({"n": mi, "m": m, "pos": p, "r": r, "left": secs, "of": secs, "lane": lane, "len": long, "bite": 0.4})

func _ground() -> float: return mid().y

func _tick_floor(delta: float) -> void:
	var k: Vector3 = g.player.global_position
	var out := safe_out()
	for i in range(pools.size() - 1, -1, -1):
		var p: Dictionary = pools[i]
		p["left"] = float(p["left"]) - delta
		p["bite"] = float(p["bite"]) - delta
		var u := clampf(float(p["left"]) / float(p["of"]), 0.0, 1.0)
		p["m"].set_shader_parameter("k", smoothstep(0.0, 0.55, u))
		if p["left"] <= 0.0 or ((p["pos"] as Vector3) - mid()).length() > out + 2.0 and cit != null and cit.floor_out() < out + 1.0:
			(p["n"] as Node).queue_free()
			pools.remove_at(i)
			continue
		if u > 0.25 and p["bite"] <= 0.0 and k.y - 0.9 - _ground() < 0.35 and k.y - 0.9 - _ground() > -0.6:
			var rel: Vector3 = (k - p["pos"]) * Vector3(1, 0, 1)
			var on := rel.length() < float(p["r"]) * 0.8 if p["lane"] == null else absf(rel.dot(p["lane"])) < float(p["len"]) * 0.46 and absf(rel.dot((p["lane"] as Vector3).cross(Vector3.UP))) < float(p["r"]) * 0.7
			if on:
				p["bite"] = 0.8
				g.hazard_damage(BURN, "THE FLOOR BURNS")
	for i in range(waves.size() - 1, -1, -1):      # the split runs away from where he struck
		var w: Dictionary = waves[i]
		var was: float = w["x"]
		w["x"] = was + 14.0 * delta
		for s in range(int(was / 1.2) + 1, int(float(w["x"]) / 1.2) + 1):
			var p: Vector3 = (w["o"] as Vector3) + (w["d"] as Vector3) * s * 1.2
			if (p - mid()).length() > out - 0.5:
				continue
			g.combat.fx.burst("ember", p + Vector3.UP * 0.15, Vector3.UP, 1.5)
			g.combat.fx.burst("stone", p + Vector3.UP * 0.1, Vector3.UP + (w["d"] as Vector3) * 0.4, 0.7)
		var rel2: Vector3 = (k - (w["o"] as Vector3)) * Vector3(1, 0, 1)
		var f := rel2.dot(w["d"])
		if not w["hit"] and f > was - 0.5 and f < float(w["x"]) + 0.3 and absf(rel2.dot((w["d"] as Vector3).cross(Vector3.UP))) < 1.0 and k.y - 0.9 - _ground() < 0.7 and not g.player_dead:
			w["hit"] = true
			event_log.append(["split:" + String(g.boss_blow(20.0 * hit_scale, w["d"], {"ranged": true, "unblockable": true, "heavy": true})), "strike", state, t])
		if float(w["x"]) > 12.0:
			waves.remove_at(i)
	for i in range(vents.size() - 1, -1, -1):
		var v: Dictionary = vents[i]
		v["left"] = float(v["left"]) - delta
		if float(v["left"]) > 0.0:
			continue
		vents.remove_at(i)
		var p: Vector3 = v["pos"]
		_column(p)
		_hot_floor(p, 1.9, 3.0)
		g.combat.sfx("root_burst", p, 3.0, 0.8)
		g.cam_shake = maxf(g.cam_shake, 0.25)
		var rel: Vector3 = (k - p) * Vector3(1, 0, 1)
		if rel.length() < 2.0 and not g.player_dead:
			event_log.append(["vent:" + String(g.boss_blow(22.0 * hit_scale, rel if rel.length() > 0.1 else face, {"ranged": true, "unblockable": true, "heavy": true})), "strike", state, t])

func _vent_at(p: Vector3, secs: float) -> void:
	var o := (p - mid()) * Vector3(1, 0, 1)
	p = mid() + o.limit_length(safe_out() - 1.6)
	lay(p, 4.0, 4.0, true, secs)
	vents.append({"pos": p, "left": secs})

## Fire standing up out of a hole in the floor.
func _column(p: Vector3) -> void:
	for i in 4:
		var fl = preload("res://scripts/world/far/flame.gd").new()
		g.world_root.add_child(fl)
		fl.setup(2.0)
		fl.global_position = p + (Vector3(randf_range(-0.8, 0.8), 0, randf_range(-0.8, 0.8)) if i > 0 else Vector3.ZERO)
		fl.rotation.y = randf() * TAU
		var k := randf_range(0.45, 0.8) if i > 0 else 1.0
		fl.scale = Vector3(1.2, 0.1, 1.2) * k
		var tw: Tween = fl.create_tween()
		tw.tween_interval(0.05 * i)
		tw.tween_property(fl, "scale", Vector3(2.7, 3.3, 2.7) * k, 0.16)
		tw.tween_property(fl, "scale", Vector3(1.9, 2.4, 1.9) * k, 0.45)
		tw.tween_property(fl, "scale", Vector3(0.7, 0.05, 0.7) * k, 0.4)
		tw.tween_callback(fl.queue_free)
	g.combat.fx.burst("ember", p + Vector3.UP * 0.4, Vector3.UP, 3.0)
	g.combat.fx.flash(p + Vector3.UP * 1.5, FIRE, 5.0, 8.0)

## Nobody is left in the fire: it costs him, and puts him back on what there is.
func _catch_kael() -> void:
	if g.player_dead or g.player.global_position.y > _ground() - 3.2:
		return
	fell += 1
	var o: Vector3 = (g.player.global_position - mid()) * Vector3(1, 0, 1)
	if o.length() < 0.5:
		o = Vector3.BACK
	g.player_iframes = 0.0
	g.dodge_time = 0.0
	g.hazard_damage(24.0, "THE FIRE UNDER THE HALL")
	if g.player_dead:
		return
	g.combat.fx.burst("ember", g.player.global_position, Vector3.UP, 3.0)
	g._place_player(mid() + o.normalized() * minf(o.length(), safe_out() - 2.0) + Vector3.UP * 1.0, atan2(o.x, o.z))
	g.vertical_velocity = 0.0
	g.push_vel = Vector3.ZERO
	g.player_iframes = 1.6

func _move(v: Vector3, delta: float) -> void:
	var o: Vector3 = (_feet() - mid()) * Vector3(1, 0, 1)
	var edge_ := safe_out() - 1.1
	if o.length() > edge_:
		var over := clampf(o.length() - edge_, 0.0, 3.0)
		var inn := -o.normalized()
		v = v.slide(inn) if v.dot(inn) < 0.0 else v
		v += inn * (1.5 + 2.6 * over)
	super._move(v, delta)
	if g.enemy.global_position.y < _ground() - 1.0:
		g.enemy.global_position = mid() + o.normalized() * minf(o.length(), edge_ - 0.4) + Vector3.UP * (HALF + 0.05)

# ------------------------------------------------------------------------------------------- the shape of it
func on_phase(n: int) -> void:
	if n == 2:
		speed_mul = 1.07
		heat = 0.0
		cold_t = 0.0
		crack = 1.0
		vent_t = 2.6
		if cit != null:
			cit.drop(3, 2.6)
	else:
		speed_mul = 1.05
		if cit != null:
			cit.drop(2, 0.6)
			cit.drop(1, 2.8)
		vents.clear()
	if music != null:
		music.phase(n)
	if g.get("story") != null:
		g.story.turn(self, n)
	else:
		_line("SORN", "Then it goes from the outside in." if n == 2 else "No. No more iron.")

func on_event(ev: String) -> void:
	match ev:
		"o_on":
			var p := _feet() + face * 2.6
			g.combat.fx.crack(p, 1.6, FIRE)
			g.combat.sfx("slam", p, 3.0, 0.75)
			g.combat.sfx("hit_metal_heavy", p, 1.0, 0.6)
			g.cam_shake = maxf(g.cam_shake, 0.4)
			_hot_floor(p, 2.0 if phase < 3 else 1.5, 5.0)
			var d := face
			waves.append({"o": p, "d": d, "x": 0.0, "hit": false})
			if phase == 2:
				waves.append({"o": p, "d": d.rotated(Vector3.UP, 0.5), "x": 0.0, "hit": false})
				waves.append({"o": p, "d": d.rotated(Vector3.UP, -0.5), "x": 0.0, "hit": false})
			_hot_floor(p + d * 5.4, 0.9, 3.4, d, 9.0)
		"vent":
			var k: Vector3 = g.player.global_position
			var v: Vector3 = g.player.velocity * Vector3(1, 0, 1)
			_vent_at(k, 1.0)
			_vent_at(k + v.limit_length(5.0) * 0.9, 1.35)
			_vent_at(k + face.cross(Vector3.UP) * (3.4 if randf() < 0.5 else -3.4), 1.6)
			_vent_at(k - face * 3.8, 1.85)

func start(at: Dictionary) -> void:
	super.start(at)
	if String(at["id"]) == "seize":
		grasp.begin()
	if String(at["id"]) == "rush":
		_play("Shoulder" if has_clip("Shoulder") else "Run", true, 0.55, 0.12)
		state = "ready"
		t = 0.0
		mark_total = 0.7

func _to_chase(cool: float) -> void:
	var from := state
	var was := last
	super._to_chase(cool)
	if phase == 3 and from == "attack" and was in ["great", "chain", "wheel", "brand"]:
		# He is sixty, and it is a heavy sword.
		state = "spent"
		t = 0.0
		spent += 1
		_play("MxGut" if schooled else "Stagger", true, 0.55, 0.25)
		g.combat.sfx("oath_breath", fb.at("head"), 2.0, 0.8)

func can_interrupt() -> bool: return not hot() and super.can_interrupt()

func update(delta: float) -> void:
	if dead:
		return
	_tick_floor(delta)
	_catch_kael()
	if cold_t > 0.0 and phase == 1:
		cold_t -= delta
		if cold_t <= 0.0:
			g.combat.sfx("root_burst", _pos(), 0.0, 0.7)
	heat = move_toward(heat, 0.0 if cold_t > 0.0 or phase > 1 else 1.0, delta * (4.0 if cold_t > 0.0 else 0.5))
	if _plate != null:
		_plate.set_shader_parameter("heat", heat * (0.86 + 0.14 * sin(Time.get_ticks_msec() * 0.004)))
		_plate.set_shader_parameter("crack", crack)
	if phase == 1 and cold_t <= 0.0 and cit != null and state in ["chase", "attack", "rush", "recover", "flinch", "stagger"]:
		var i: int = cit.trough_at(_feet())
		if i >= 0:
			_quench(i)
	if phase == 2 and not guarded and _hp() < 0.47 and state in ["chase", "attack", "recover"]:
		guarded = true
		if cit != null:
			cit.drop(2, 2.2)
		_stop_attack()
		_unmark()
		state = "go"
		t = 0.0
	if phase == 2 and state in ["chase", "attack"]:
		vent_t -= delta
		if vent_t <= 0.0:
			vent_t = randf_range(4.2, 6.0)
			_vent_at(g.player.global_position + (g.player.velocity * Vector3(1, 0, 1)).limit_length(5.0) * 0.5, 1.15)
	super.update(delta)

func tick_state(delta: float) -> bool:
	if grasp != null and grasp.tick(delta):
		return true
	match state:
		"ready":      # the shoulder goes down, and there is a red road from him to Kael
			_turn(3.4, delta)
			_move(Vector3.ZERO, delta)
			if floor_mark == null:
				floor_mark = Tell.make(g, 2.4, 13.0, Feel.DODGE_COL, false)
				g.combat.sfx("tell_red", fb.at("chest"), -5.0)
			floor_mark.global_position = _feet() + face * 6.6 + Vector3.UP * 0.05
			floor_mark.rotation.y = atan2(-face.x, -face.z)
			floor_mark.warn(Feel.DODGE_COL, clampf(t / 0.75, 0.0, 1.0))
			if t > 0.78:
				_unmark()
				rush_d = face
				rush_hit = false
				state = "rush"
				t = 0.0
				_play("DxRun" if schooled else "Run", true, 2.1, 0.08)
				g.combat.sfx(voice() + "_effort", fb.at("head"), 3.0, 0.9)
			return true
		"rush":
			face = rush_d
			walking = true
			_move(rush_d * 9.8, delta)
			if fmod(t, 0.16) < delta:
				g.combat.fx.burst("dust" if not hot() else "ember", _feet(), -rush_d + Vector3.UP * 0.5, 1.3)
				g.combat.sfx("giant_step", _feet(), -4.0, 1.4)
			var rel := _to_kael()
			if not rush_hit and rel.length() < 1.9 and rel.dot(rush_d) > -0.4 and absf(g.player.global_position.y - 0.9 - _feet().y) < 1.6:
				rush_hit = true
				var res: String = g.boss_blow(26.0 * hit_scale, rush_d, {"heavy": true, "unblockable": true})
				event_log.append(["rush:" + res, "strike", state, t])
				if res == "hit":
					g.push_vel += rush_d * 9.0
			var o: Vector3 = (_feet() - mid()) * Vector3(1, 0, 1)
			if t > 1.45 or o.length() > safe_out() - 1.6 and o.dot(rush_d) > 0.0 or rush_hit and t > 0.45:
				state = "recover"
				t = -0.55
				_play("MxGut" if schooled else "Hurt", true, 0.7, 0.15)
			return true
		"go":      # the fire is running at the names
			var to: Vector3 = (mid() - _feet()) * Vector3(1, 0, 1)
			if not told.has("names"):
				told["names"] = true
				_line("SORN", "Not them.")
				g.combat.sfx("root_burst", mid(), 4.0, 0.5)
				for i in 10:
					var an := TAU * i / 10.0
					var p := mid() + Vector3(sin(an), 0, cos(an)) * 8.2
					g.get_tree().create_timer(0.12 * i, false).timeout.connect(func(): if g.boss_ctl == self: _column(p))
			if to.length() > 1.0 and t < 5.0:
				face = to.normalized()
				_walk_clip("run", 6.4)
				_move(face * 6.4, delta)
			else:
				state = "hold"
				t = 0.0
				face = (_to_kael().normalized() * -1.0) if _to_kael().length() > 0.3 else face
				_play("Brace" if has_clip("Brace") else "Stagger", true, 1.0, 0.2)
				var f := face
				var o2 := _feet()
				g.combat.giant.shot(2.2, func(x: float): return o2 - f * lerpf(5.0, 4.2, x) + f.cross(Vector3.UP) * 2.0 + Vector3.UP * lerpf(2.6, 1.8, x), func(_x: float): return o2 + Vector3.UP * 0.9, {"fov": 50.0, "in": 0.3, "out": 0.5})
			return true
		"hold":      # his back to Kael, his hands on the stone, and the fire round him
			_move(Vector3.ZERO, delta)
			if ap != null and ap.current_animation == "Brace" and ap.current_animation_position > _clip_len("Brace") * 0.45:
				ap.pause()
			if fmod(t, 0.5) < delta:
				var an := randf() * TAU
				g.combat.fx.burst("ember", mid() + Vector3(sin(an), 0.0, cos(an)) * 2.6, (Vector3(-sin(an), 0.6, -cos(an))), 1.8)
			if t > 6.0:
				if held_blows > 0:
					_line("SORN", "Yes. I'd have done the same.")
				else:
					_line("SORN", "...You waited. Nobody waits.")
					GameState.set_flag("sorn.waited")
				_play("Idle")
				_to_chase(0.7)
			return true
		"spent":
			_move(Vector3.ZERO, delta)
			if t > 1.25:
				state = "chase"
				t = 0.0
				cooldown = 0.35
			return true
		"roar":
			if phase == 3 and not bare and t > 0.4:
				_undress()
			return false
		"knees":
			_move(Vector3.ZERO, delta)
			if t > 1.9 and not ending:
				ending = true
				_over()
			return true
	return false

## The plate comes off him in pieces, and what is under it is a tired man.
func _undress() -> void:
	bare = true
	var at := _feet()
	for i in 4:
		g.combat.fx.burst("plate", at + Vector3(0, 0.7 + 0.35 * i, 0), face + Vector3.UP * 0.6, 2.4)
	g.combat.fx.burst("ember", at + Vector3.UP, Vector3.UP, 2.2)
	g.combat.sfx("hit_metal_heavy", at, 4.0, 0.6)
	_steam(at)
	if not ResourceLoader.exists(model_path()):
		return
	_drop_trail()
	_unmark()
	if loose != null:
		loose.queue_free()
		loose = null
	sword = null
	var old := model
	model = (load(ModelSwap.path_for("sorn_bare", model_path())) as PackedScene).instantiate() as Node3D
	model.position.y = -HALF
	model.scale = Vector3.ONE * model_scale()
	body_root.add_child(model)
	EnemyMaterials.apply(model)
	old.visible = false
	old.queue_free()
	ap = model.find_children("*", "AnimationPlayer", true, false)[0]
	lend_moves()
	for c in ap.get_animation_list():
		ap.get_animation(c).loop_mode = Animation.LOOP_LINEAR if String(c) in ["Idle", "Walk", "Run", "Stagger"] + loops() else Animation.LOOP_NONE
	_skin_list = []
	rig = null
	_install_events()
	probing = Engine.get_physics_frames() + 3
	_install_rig()
	if feel:
		_install_feel()
	_cut_sword()
	_hot_sword()
	_plate = null
	_play("Roar", true)
	ap.seek(minf(t, _clip_len("Roar") - 0.2), true)

func changed() -> bool: return bare
func last_stand(_message: String) -> bool:
	if not doomed and not_yet():
		return true
	if not doomed:
		doomed = true
		_stop_attack()
		_unmark()
		vents.clear()
		waves.clear()
		for p in pools:
			p["left"] = minf(float(p["left"]), 0.6)
		g.combat.duel.broken_t = 0.0
		g.combat.lock_target = null
		g.combat.slow_motion(0.7, 0.3)
		g.combat.sfx(voice() + "_death", fb.at("head"), 3.0)
		g.combat.fx.burst("metal", fb.at("hand.R"), Vector3.UP, 1.6)
		if music != null:
			music.leave()
			music = null
		g.player_iframes = 6.0
		state = "knees"
		t = 0.0
		_play("MxDieKnees" if schooled else "Death", true, 1.0, 0.2)
		var o := _feet()
		var f := face
		g.combat.giant.shot(3.4, func(x: float): return o + f * lerpf(3.6, 2.8, x) + f.cross(Vector3.UP) * lerpf(1.7, 1.2, x) + Vector3.UP * lerpf(1.7, 1.1, x), func(x: float): return o + Vector3.UP * lerpf(1.6, 1.0, x), {"fov": 46.0, "in": 0.25, "out": 0.4})
	return true

func finishable() -> bool: return false

# --- hands on ---------------------------------------------------------------------------------------------
var grasp
func holding() -> bool: return state == "has_him"
func let_go(won: bool) -> void: grasp.let_go(won)
func grab_move() -> Dictionary: return grasp.critical()

## He is on his knees. What is said next is not a fight.
func _over() -> void:
	var at := _feet()
	var f := face
	GameState.set_flag("sorn.beaten")
	g._show_message("HADRIC SORN GOES TO HIS KNEES.")
	g.grant_xp(int(g.encounters[g.current_encounter].get("xp", 0)), "Hadric Sorn")
	g._end_encounter(true)
	if cit != null and is_instance_valid(cit):
		cit.sorn_down(at, f)
	g._sync_stats_to_state()
	g.save_now("")

func free_fx() -> void:
	super.free_fx()
	for p in pools:
		if is_instance_valid(p["n"]):
			(p["n"] as Node).queue_free()
	pools.clear()
	for m in [loose, key, card]:
		if is_instance_valid(m):
			m.queue_free()
	vents.clear()
	waves.clear()
	if not doomed and cit != null and is_instance_valid(cit):
		cit.reset()
