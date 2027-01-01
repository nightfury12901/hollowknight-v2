extends Node3D
## The Fallen Giant: a colossus gone to stone along the south ridge, a sword as tall as a tower through his chest, cloud across
## him. It is what the valley opens on, from the first step to the courtyard. It stands where the far cathedral stood; `--old-castle`
## brings that back. Nothing here can be reached or touched. (Sculpted by tools/blender/build_giant.py.)
const Look := preload("res://scripts/visual/golden_look.gd")
const GLB := "res://assets/environments/giant/giant.glb"
const ROCK := "res://assets/megascans/sanctuary/massive_nordic_coastal_cliff_Massive_Nordic_Coastal_Cliff_vdssailfa_Mid_2K_"
const PLAIN := "res://assets/megascans/sanctuary/granite_cliff_Granite_Cliff_rivav_Mid_2K_"
const AT := Vector3(52.0, 136.0, 420.0)      # the wound
## across, up, nearer (+) or behind (-), wide, high, how thick
const BANKS := [[-230, 40, -150, 560, 220, 0.8], [240, 0, -140, 520, 200, 0.85], [-10, -50, -120, 640, 150, 0.6],
	[165, -84, 120, 380, 100, 0.85], [-205, -66, 110, 340, 100, 0.85], [-20, -96, 150, 560, 110, 0.95], [250, -128, 160, 460, 120, 0.9], [-120, 6, 95, 260, 60, 0.7], [95, -18, 100, 230, 50, 0.6]]
static var _on := -1
var _banks: Array = []
var _rock: Array = []
var _t := 0.0

static func on() -> bool:
	if _on < 0: _on = 0 if "--old-castle" in OS.get_cmdline_user_args() or not ResourceLoader.exists(GLB) else 1
	return _on == 1

func _ready() -> void:
	name = "FallenGiant"
	position = AT
	var noise := _noise()
	var body := (load(GLB) as PackedScene).instantiate()
	add_child(body)
	for x in body.find_children("*", "MeshInstance3D", true, false):
		var mi := x as MeshInstance3D
		var sword := String(mi.name).to_lower().contains("sword")
		var src := PLAIN if sword or not ResourceLoader.exists(ROCK + "albedo.jpg") else ROCK
		var m := ShaderMaterial.new()
		m.shader = load("res://assets/shaders/giant_rock.gdshader")
		m.set_shader_parameter("rock", load(src + "albedo.jpg"))
		m.set_shader_parameter("bump", load(src + "normal.jpg"))
		m.set_shader_parameter("cloud", noise)
		if sword:
			m.set_shader_parameter("metal", 0.85)
			m.set_shader_parameter("green", 0.45)
			m.set_shader_parameter("tint", Color(0.80, 0.86, 0.96))
		_rock.append(m)
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	for i in BANKS.size():
		if Look.level() == 0 and i % 2 == 1: continue
		var b: Array = BANKS[i]
		var q := QuadMesh.new()
		q.size = Vector2(b[3], b[4])
		var m := ShaderMaterial.new()
		m.shader = load("res://assets/shaders/giant_cloud.gdshader")
		m.set_shader_parameter("noise", noise)
		m.set_shader_parameter("size", q.size)
		m.set_shader_parameter("off", Vector2(i * 0.37, i * 0.61))
		m.set_shader_parameter("thick", b[5])
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.material_override = m
		mi.position = Vector3(-b[0], b[1], -b[2])
		mi.rotation.y = PI
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		add_child(mi)
		_banks.append(m)

func _noise() -> NoiseTexture2D:
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = 0.008
	n.fractal_octaves = 5
	n.fractal_gain = 0.52
	var t := NoiseTexture2D.new()
	t.width = 512
	t.height = 512
	t.seamless = true
	t.generate_mipmaps = true
	t.noise = n
	return t

## The weather and a boss's darkness reach him too: his haze and the cloud follow the scene's fog.
func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0 or get_world_3d() == null: return
	_t = 0.15
	var cam := get_viewport().get_camera_3d()
	if cam != null: visible = absf(cam.global_position.x) < 240.0 and cam.global_position.z < 300.0      # not from the other kingdoms
	var env := get_world_3d().environment
	if env == null: return
	var f := env.fog_light_color * env.fog_light_energy
	var dim := clampf(f.get_luminance() / 0.72, 0.12, 1.15)
	for m in _rock:
		m.set_shader_parameter("haze", f.lerp(Color(1.0, 0.88, 0.72) * dim, 0.6))
		m.set_shader_parameter("fill", dim)
	for m in _banks: m.set_shader_parameter("gain", dim)
