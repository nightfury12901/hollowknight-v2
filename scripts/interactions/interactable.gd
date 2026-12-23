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
var _marker_mat: StandardMaterial3D
var _focus := false
var _t := 0.0

func _ready() -> void:
	if not consumed_flag.is_empty() and GameState.has_flag(consumed_flag):
		enabled = false
	_marker = MeshInstance3D.new()
	var mesh := PrismMesh.new()
	mesh.size = Vector3(0.22, 0.3, 0.22)
	_marker.mesh = mesh
	_marker_mat = StandardMaterial3D.new()
	_marker_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_marker_mat.albedo_color = marker_color
	# Never a big blank shape in front of the lens: it dissolves close to the camera.
	_marker_mat.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
	_marker_mat.distance_fade_min_distance = 2.2
	_marker_mat.distance_fade_max_distance = 4.0
	_marker.material_override = _marker_mat
	_marker.rotation_degrees.z = 180.0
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
	_marker.visible = is_usable() and distance < 9.0
	_marker_mat.albedo_color = marker_color if focused else marker_color.darkened(0.45)
	_marker.scale = Vector3.ONE * (0.75 if focused else 0.5)

func _process(delta: float) -> void:
	if _marker != null and _marker.visible:
		_t += delta
		_marker.position.y = marker_height + sin(_t * 3.0) * 0.08
		_marker.rotation.y += delta * 1.6
