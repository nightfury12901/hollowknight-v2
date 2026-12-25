extends Node
## Kael in the stylised overhaul: visible face, short dark hair, thrown-back cowl and a torn crimson
## cape with the Order's mark (assets/characters/kael_v2_parts.glb). The parts ride the chest bone,
## so the rig, the grip and every animation are untouched; the old hood is clipped in kael_skin.

const PARTS := "res://assets/characters/kael_v2_parts.glb"
const HOOD_CUT := 0.866
const COL := {
	"kael_face": ["#d39c78", "#7c4030", 0.62, 0.3, 0.12], "kael_eye": ["#efeae0", "#8a8078", 0.2, 0.5, 0.0], "kael_iris": ["#2f6484", "#16303f", 0.15, 0.6, 0.0],
	"kael_brow": ["#231813", "#100b09", 0.8, 0.1, 0.0], "kael_lip": ["#b06c58", "#6c3228", 0.5, 0.35, 0.1], "kael_hair": ["#38261f", "#120c0b", 0.48, 0.45, 0.0],
	"kael_cloth": ["#8f1a1c", "#3a0710", 0.92, 0.1, 0.1], "kael_gold": ["#e0a548", "#7c5220", 0.35, 0.8, 0.0]}
var game
var holder: Node3D
var cape: ShaderMaterial

func setup(g) -> void:
	game = g
	for i in range(60):
		if is_instance_valid(game.get("rig_skeleton")) and game.get("rig_test_started"):
			break
		await game.get_tree().process_frame
	var sk: Skeleton3D = game.get("rig_skeleton")
	if not is_instance_valid(sk) or not ResourceLoader.exists(PARTS):
		return
	var at := BoneAttachment3D.new()
	at.name = "KaelLook"
	sk.add_child(at)
	at.bone_name = "chest"
	holder = Node3D.new()
	at.add_child(holder)
	var rest := sk.get_bone_global_rest(sk.find_bone("chest")).affine_inverse()
	var inner := (load(PARTS) as PackedScene).instantiate() as Node3D
	inner.transform = rest * inner.transform
	holder.add_child(inner)
	for n in inner.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		for s in mi.mesh.get_surface_count():
			var id := mi.mesh.surface_get_material(s).resource_name
			if id == "kael_cape":
				cape = ShaderMaterial.new()
				cape.shader = load("res://assets/shaders/painted_cloth.gdshader")
				cape.set_shader_parameter("aspect", 1.45)
				cape.set_shader_parameter("mark_at", Vector2(0.5, 0.36))
				cape.set_shader_parameter("mark_r", 0.2)
				cape.set_shader_parameter("tear", 0.2)
				cape.set_shader_parameter("border", 0.028)
				cape.set_shader_parameter("wind", 0.035)
				mi.set_surface_override_material(s, cape)
				mi.extra_cull_margin = 1.0
			elif COL.has(id):
				var c: Array = COL[id]
				var m := ShaderMaterial.new()
				m.shader = load("res://assets/shaders/kael_parts.gdshader")
				m.set_shader_parameter("col", Color(c[0]))
				m.set_shader_parameter("shade", Color(c[1]))
				m.set_shader_parameter("rough", c[2])
				m.set_shader_parameter("spec", c[3])
				m.set_shader_parameter("through", c[4])
				mi.set_surface_override_material(s, m)
	for m in game.kael_skin_mats:
		m.set_shader_parameter("hood_cut", HOOD_CUT)
		m.set_shader_parameter("cloak_tint", Color("#8f1a1c"))
		m.set_shader_parameter("armor_tint", Color("#6d6660"))
		m.set_shader_parameter("scarf", 1.0)
		m.set_shader_parameter("glint_energy", 0.15)
		m.set_shader_parameter("head_glow", 0.0)
	var old := (game.kael_body as Node3D).get_node_or_null("KaelMessyHair") as Node3D
	if old != null:
		old.visible = false
	if is_instance_valid(game.kael_light):
		game.kael_light.light_color = Color("#ffe2c0")
		game.kael_light.light_energy *= 0.5
	for l in (game.player as Node).find_children("*", "OmniLight3D", true, false):
		if l != game.kael_light:
			(l as OmniLight3D).light_energy *= 0.35   # the blade's violet no longer dyes the cape
	print("KAEL_LOOK ready")

var _swing := Vector2.ZERO        # what the last turn of the body still does to the cloth
var _swing_v := Vector2.ZERO
var _last := Vector2.ZERO

func _process(_d: float) -> void:
	if not is_instance_valid(holder) or cape == null:
		return
	var up := (holder.get_parent() as Node3D).global_basis.orthonormalized().inverse()
	holder.position = up * (game.kael_body as Node3D).global_basis.y.normalized() * float(game.rig_bob)
	var b := game.kael_body as Node3D
	var turn := Vector2(b.rotation.y, b.rotation.x)
	var dt := clampf(_d, 0.004, 0.05)
	var rate := ((turn - _last) / dt).limit_length(16.0)
	_last = turn
	# Cloth lags: a spring dragged against the turn, overshooting once before it hangs again.
	_swing_v += (Vector2(rate.x * 0.045, -rate.y * 0.05) - _swing) * 190.0 * dt
	_swing_v *= exp(-11.0 * dt)
	_swing = (_swing + _swing_v * dt).limit_length(0.62)
	cape.set_shader_parameter("trail", (game.kk_trail as Vector2) * 1.3 + _swing)
	cape.set_shader_parameter("phase", game.walk_phase)
	cape.set_shader_parameter("stride", clampf((game.kk_trail as Vector2).length() * 0.12, 0.0, 0.02))
