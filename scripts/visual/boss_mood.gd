extends RefCounted
## The picture of a boss fight. When one begins the day goes out of the arena: the light drops and cools, the air
## thickens behind the fighters, colour drains from the ground, and each boss keeps one colour of its own.
## Two rim lights follow Kael and the boss. They reach only those two bodies (LAYER), never the floor, so the
## fighters stand clear of the background without the arena getting brighter.
## Everything is laid over the values the region has just set this frame, so nothing has to be put back.
## --no-boss-mood turns it off.

const GoldenLook := preload("res://scripts/visual/golden_look.gd")
const LAYER := 1 << 18

## exp: exposure, sat: colour, sun: [colour, energy], amb: [colour, how far, energy], fog: [colour, density], rim
const LOOK := {
	"gatebreaker": {"sky": 0.75, "exp": 1.06, "sat": 0.62, "sun": [Color("#ffb27a"), 0.62], "amb": [Color("#5d7391"), 0.7, 0.85], "fog": [Color("#6f7f92"), 3.2], "rim": Color("#ffa563"), "foe": Color("#ff8a4a")},
	"sentinel": {"sky": 0.6, "exp": 1.0, "sat": 0.72, "sun": [Color("#a9c0e6"), 0.65], "amb": [Color("#4f678c"), 0.6, 0.85], "fog": [Color("#51637e"), 2.2], "rim": Color("#9fc4ff"), "foe": Color("#78b4ff")},
	"oathbroken": {"exp": 0.84, "sat": 0.80, "sun": [Color("#a9b0e6"), 0.7], "amb": [Color("#4a4f78"), 0.65, 0.62], "fog": [Color("#3c3a5e"), 1.6], "rim": Color("#ffb877"), "foe": Color("#a98bff")},
	"ilyra": {"exp": 0.92, "sat": 0.82, "sun": [Color("#c8d6ff"), 0.75], "amb": [Color("#566a92"), 0.55, 0.75], "fog": [Color("#66789a"), 1.7], "rim": Color("#ffd9a0"), "foe": Color("#fff0c8")},
	"monarch": {"sky": 0.6, "exp": 1.24, "sat": 0.84, "k": 1.9, "sun": [Color("#ffc488"), 0.95], "amb": [Color("#5d7866"), 0.6, 1.1], "fog": [Color("#5f7563"), 1.7], "rim": Color("#9fd0ff"), "foe": Color("#ff9a4d")},
	# The Monarch's basin turns with the fight: a green dusk, then sick, then ember, then nearly dark round its heart.
	"monarch2": {"k": 1.9, "sky": 0.6, "exp": 1.22, "sat": 0.82, "sun": [Color("#a7b07a"), 0.55], "amb": [Color("#5f7a6c"), 0.7, 1.15], "fog": [Color("#4f6350"), 1.9], "rim": Color("#a9e0ff"), "foe": Color("#b46cff")},
	"monarch3": {"k": 1.9, "sky": 0.65, "exp": 1.2, "sat": 0.88, "sun": [Color("#ff9a5a"), 0.55], "amb": [Color("#80685c"), 0.7, 1.12], "fog": [Color("#7a5644"), 1.8], "rim": Color("#9fd0ff"), "foe": Color("#ff7a30")},
	"monarch4": {"k": 1.9, "sky": 0.75, "exp": 1.24, "sat": 0.95, "sun": [Color("#ff8040"), 0.42], "amb": [Color("#6c6284"), 0.75, 1.2], "fog": [Color("#6a4650"), 2.0], "rim": Color("#b8dcff"), "foe": Color("#ff8a30")},
	"warden": {"exp": 0.90, "sat": 0.90, "sun": [Color("#b9cbff"), 0.62], "amb": [Color("#4a62a0"), 0.6, 0.85], "fog": [Color("#4a5f94"), 2.0], "rim": Color("#a8d4ff"), "foe": Color("#6fb8ff")},
	# Their places already have their own dark: only a little is taken, and each keeps its colour on the edge of the armour.
	"tyrant": {"exp": 1.02, "sat": 0.92, "sun": [Color("#ffb080"), 0.85], "amb": [Color("#6a5a5c"), 0.35, 0.95], "fog": [Color("#5a4038"), 1.15], "rim": Color("#ffc48a"), "foe": Color("#ff7a30")},
	"sovereign": {"exp": 1.02, "sat": 0.96, "sun": [Color("#c8e0e6"), 0.9], "amb": [Color("#4f7a84"), 0.35, 0.95], "fog": [Color("#2f5f68"), 1.15], "rim": Color("#ffe0b0"), "foe": Color("#8ff0e4")},
	"hollow_king": {"exp": 1.04, "sat": 0.96, "sun": [Color("#ffdcae"), 0.9], "amb": [Color("#7a6e88"), 0.35, 0.95], "fog": [Color("#4a3e44"), 1.1], "rim": Color("#ffd9a0"), "foe": Color("#ffb45c")},
	"memory_warden": {"exp": 1.02, "sat": 0.95, "sun": [Color("#c8dcff"), 0.9], "amb": [Color("#5a7ab8"), 0.35, 0.95], "fog": [Color("#3a5c90"), 1.15], "rim": Color("#d8ecff"), "foe": Color("#6fc4ff")},
}

var g
var amount := 0.0
var look: Dictionary = {}
var rim_k: SpotLight3D
var rim_f: SpotLight3D
var marked = null          # the boss whose meshes carry LAYER
var kael_marked := false
var mark_t := 0.0
var storm := 0.0           # how far the sky has shut; a boss asks for it with storm_want()
var flash := 0.0           # set to 1 by a bolt
var wet := false
var far_t := 2.0
var clock := 0.0
var rain: CPUParticles3D
static var _off := -1

static func off() -> bool:
	if _off < 0:
		_off = 1 if OS.get_cmdline_user_args().has("--no-boss-mood") else 0
	return _off == 1 or not GoldenLook.on()

static func _toward(a: Dictionary, b: Dictionary, k: float) -> Dictionary:
	var out := {}
	for key in b:
		var x = a.get(key, b[key])
		if b[key] is Array:
			var arr := []
			for i in (b[key] as Array).size():
				arr.append(lerp(x[i], b[key][i], k))
			out[key] = arr
		else:
			out[key] = lerp(x, b[key], k)
	return out

func _spot(range_: float, angle: float) -> SpotLight3D:
	var l := SpotLight3D.new()
	l.spot_range = range_
	l.spot_angle = angle
	l.spot_attenuation = 0.6
	l.shadow_enabled = false
	l.light_cull_mask = LAYER
	l.light_specular = 1.4
	l.light_volumetric_fog_energy = 0.0
	l.visible = false
	g.world_root.add_child(l)
	return l

func _mark(n: Node) -> void:
	for m in n.find_children("*", "GeometryInstance3D", true, false):
		(m as GeometryInstance3D).layers |= LAYER

func tick(delta: float) -> void:
	var id := String(g.current_encounter)
	var on: bool = LOOK.has(id) and not off()
	if on:
		var want: Dictionary = LOOK[id]
		if id == "monarch" and g.monarch != null and g.monarch.phase >= 2:
			want = LOOK["monarch%d" % g.monarch.phase]
		look = _toward(look, want, 1.0 - exp(-delta * 0.9)) if not look.is_empty() and amount > 0.05 else want
	amount = move_toward(amount, 1.0 if on else 0.0, delta * 0.5) if delta < 0.5 else (1.0 if on else 0.0)
	_weather(delta, on)
	if amount <= 0.001 or look.is_empty() or g.world_env == null or g.vareth == null:
		if rim_k != null:
			rim_k.visible = false
			rim_f.visible = false
		return
	var a := smoothstep(0.0, 1.0, amount)
	var env: Environment = g.world_env
	env.tonemap_exposure *= lerpf(1.0, float(look["exp"]), a)
	env.adjustment_saturation *= lerpf(1.0, float(look["sat"]), a)
	env.ambient_light_color = env.ambient_light_color.lerp(look["amb"][0], float(look["amb"][1]) * a)
	env.ambient_light_energy *= lerpf(1.0, float(look["amb"][2]), a)
	env.fog_light_color = env.fog_light_color.lerp(look["fog"][0], 0.75 * a)
	env.fog_density *= lerpf(1.0, float(look["fog"][1]), a)
	if g.moonlight != null:
		g.moonlight.light_color = g.moonlight.light_color.lerp(look["sun"][0], 0.6 * a)
		g.moonlight.light_energy *= lerpf(1.0, float(look["sun"][1]), a)
	if storm > 0.0:
		var s := storm * a
		env.tonemap_exposure *= lerpf(1.0, 0.90, s) + 0.35 * flash * s
		env.ambient_light_color = env.ambient_light_color.lerp(Color("#5b7298"), 0.6 * s)
		env.fog_density *= lerpf(1.0, 1.5, s)
		env.fog_light_color = env.fog_light_color.lerp(Color("#2c3748"), 0.75 * s)
		if g.moonlight != null:
			g.moonlight.light_energy *= lerpf(1.0, 0.34, s)
	_rims(delta, a, on)

## Cloud, sheet lightning and rain. They come on slowly, and when the one who called them is gone the sky opens.
func _weather(delta: float, on: bool) -> void:
	var want := float(look.get("sky", 0.0)) if on else 0.0      # overcast; only a boss with storm_want() brings rain and lightning
	wet = false
	if on and g.boss_ctl != null and g.boss_ctl.has_method("storm_want"):
		want = g.boss_ctl.storm_want()
		wet = true
	var was := storm
	storm = move_toward(storm, want, minf(delta, 0.1) * 0.16)
	if storm <= 0.0 and was <= 0.0:
		return
	clock += minf(delta, 0.1)
	flash = maxf(0.0, flash - delta * 4.5)
	far_t -= delta
	if far_t <= 0.0 and wet:
		far_t = randf_range(1.4, 4.5) / maxf(storm, 0.3)
		flash = maxf(flash, randf_range(0.35, 0.6))
	var sky: ShaderMaterial = g._gold_sky
	if sky != null:
		sky.set_shader_parameter("storm", storm)
		sky.set_shader_parameter("storm_flash", flash * storm)
		sky.set_shader_parameter("storm_time", clock)
	if g.aetherion != null:
		for m in g.aetherion.clouds + g.aetherion.banks:
			(m as ShaderMaterial).set_shader_parameter("dusk", minf(1.0, storm * 1.15))
			(m as ShaderMaterial).set_shader_parameter("dusk_flash", flash * storm)
	_fall()

func _fall() -> void:
	if rain == null:
		rain = CPUParticles3D.new()
		rain.amount = 420
		rain.lifetime = 0.55
		rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		rain.emission_box_extents = Vector3(13, 1.0, 13)
		rain.direction = Vector3(0.18, -1.0, 0.05)
		rain.spread = 2.0
		rain.gravity = Vector3.ZERO
		rain.initial_velocity_min = 24.0
		rain.initial_velocity_max = 30.0
		rain.particle_flag_align_y = true
		rain.local_coords = false
		rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var q := QuadMesh.new()
		q.size = Vector2(0.012, 0.62)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(0.66, 0.76, 0.92, 0.26)
		m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		q.material = m
		rain.mesh = q
		rain.emitting = false
		g.world_root.add_child(rain)
	rain.emitting = storm > 0.45 and wet
	var cam: Camera3D = g.get_viewport().get_camera_3d()
	if cam != null:
		rain.global_position = cam.global_position + Vector3.UP * 8.0 - cam.global_basis.z * 6.0

func _rims(delta: float, a: float, on: bool) -> void:
	if rim_k == null:
		rim_k = _spot(9.0, 48.0)
		rim_f = _spot(20.0, 52.0)
	mark_t -= delta
	if on and mark_t <= 0.0:      # a boss may add to its body as it goes, and Kael may change what he carries
		mark_t = 1.0
		_mark(g.player)
		if is_instance_valid(g.enemy):
			_mark(g.enemy)
	var cam: Camera3D = g.get_viewport().get_camera_3d()
	if cam == null:
		return
	_place(rim_k, g.player.global_position + Vector3.UP * 0.4, cam, 2.6, 2.0, 2.6 * a * float(look.get("k", 1.0)), look["rim"])
	if is_instance_valid(g.enemy):
		var big := 1.0
		if g.boss_ctl != null and g.boss_ctl.has_method("model_scale") and g.boss_ctl.has_method("radius"):
			big = clampf(g.boss_ctl.radius() / 0.6, 1.0, 3.0)
		_place(rim_f, g.enemy.global_position + Vector3.UP * 0.5 * big, cam, 3.0 * big, 2.4 * big, 3.0 * a, look["foe"])
	else:
		rim_f.visible = false

## Behind the body as the lens sees it, above and a little to one side.
func _place(l: SpotLight3D, at: Vector3, cam: Camera3D, back: float, up: float, energy: float, col: Color) -> void:
	var d := at - cam.global_position
	d.y = 0.0
	if d.length() < 0.2:
		return
	d = d.normalized()
	var from := at + d * back + Vector3.UP * up + d.cross(Vector3.UP) * back * 0.5
	l.look_at_from_position(from, at, Vector3.UP)
	l.light_color = col
	l.light_energy = energy
	l.visible = true
