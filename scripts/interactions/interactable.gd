class_name Interactable
extends Node3D
## One thing Kael can use with the interact key (F). The game polls registered interactables each
## frame, picks the closest one in reach and in front of Kael, shows "[F] <verb> <title>" and calls
## use(). Behaviour is supplied as a Callable so doors, levers, inscriptions, pickups, NPCs and puzzle
## pieces all share one contract and one prompt/feedback path.

signal used(interactable: Interactable)

## Stable ID, unique in the region. Used for logs, tests and save keys of one-shot interactables.
var interact_id := ""
var verb := "Inspect"
var title := ""
var radius := 2.2
var enabled := true
## Optional: returns true when the interactable can currently be used.
var condition := Callable()
## Optional: returns a String shown instead of using (e.g. "Sealed. Needs the Gatewarden's Sigil").
var blocked_text := Callable()
## Called with (game) when used.
var on_use := Callable()
## One-shot interactables disable themselves after use and persist that via `consumed_flag`.
var one_shot := false
var consumed_flag := ""
## Height of the floating marker above the node origin.
var marker_height := 1.6
var marker_color := Color("#ffd27a")

var _marker: MeshInstance3D
var _marker_mat: ShaderMaterial
static var hush := false      # a scene or a memory is on: nothing asks to be used
static var _spark: Shader
## A held breath of light: a small four-pointed star in a soft glow. It thins out close to the lens.
const SPARK := "shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 tint : source_color = vec3(1.0, 0.82, 0.48);
uniform float power = 0.6;
varying float near_;
void vertex() {
	vec4 at = MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0);
	float s = length(MODEL_MATRIX[0].xyz);
	near_ = smoothstep(1.4, 3.0, distance(CAMERA_POSITION_WORLD, at.xyz));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2] * s, at);
}
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float d = length(p);
	float pulse = 0.85 + 0.15 * sin(TIME * 2.6);
	float star = 0.0022 / (abs(p.x) * abs(p.y) + 0.0022) * (1.0 - smoothstep(0.1, 0.75 * pulse, d));
	float core = 1.0 - smoothstep(0.0, 0.16, d);
	float halo = pow(max(0.0, 1.0 - d), 3.0) * 0.35;
	ALBEDO = mix(tint, vec3(1.0), core * 0.7) * 1.5;
	ALPHA = clamp(star * 0.8 + core + halo, 0.0, 1.0) * power * near_;
}"
var _focus := false
var _t := 0.0

func _ready() -> void:
	if not consumed_flag.is_empty() and GameState.has_flag(consumed_flag):
		enabled = false
	_marker = MeshInstance3D.new()
	var mesh := QuadMesh.new()
	mesh.size = Vector2(0.46, 0.46)
	_marker.mesh = mesh
	if _spark == null:
		_spark = Shader.new()
		_spark.code = SPARK
	_marker_mat = ShaderMaterial.new()
	_marker_mat.shader = _spark
	_marker_mat.set_shader_parameter("tint", marker_color)
	_marker.material_override = _marker_mat
	_marker.position = Vector3(0.0, marker_height, 0.0)
	_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_marker.visible = false
	add_child(_marker)
	add_to_group("interactables")

func is_usable() -> bool:
	if not enabled or not is_visible_in_tree():
		return false
	return true

func is_blocked() -> bool:
	return condition.is_valid() and not bool(condition.call())

## Nothing to do here now and nothing to say about it: it is not offered at all.
func is_mute() -> bool:
	return is_blocked() and (not blocked_text.is_valid() or String(blocked_text.call()).is_empty())

func prompt_text() -> String:
	if is_blocked() and blocked_text.is_valid():
		return String(blocked_text.call())
	var t := verb
	if not title.is_empty():
		t += " " + title
	return t

func use(game: Node) -> void:
	if not is_usable():
		return
	if is_blocked():
		if blocked_text.is_valid() and game.has_method("show_toast"):
			game.show_toast(String(blocked_text.call()))
		return
	if on_use.is_valid():
		on_use.call(game)
	used.emit(self)
	if one_shot:
		enabled = false
		if not consumed_flag.is_empty():
			GameState.set_flag(consumed_flag)

## Called by the game every frame with the distance to Kael (INF when far).
func set_proximity(distance: float, focused: bool) -> void:
	_focus = focused
	if _marker == null:
		return
	_marker.visible = is_usable() and distance < 9.0 and not hush
	_marker_mat.set_shader_parameter("power", 1.0 if focused else 0.5)
	_marker.scale = Vector3.ONE * (1.0 if focused else 0.62)

func _process(delta: float) -> void:
	if hush and _marker != null:
		_marker.visible = false
	if _marker != null and _marker.visible:
		_t += delta
		_marker.position.y = marker_height + sin(_t * 1.8) * 0.05
