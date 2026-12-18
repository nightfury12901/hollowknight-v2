extends RefCounted
## Loads the Blender-built Sanctuary characters (tools/blender/build_sanctuary_characters.py) and
## drives their clips. Every caller keeps its primitive figure as a fallback when a GLB is missing.

const PATHS := {
	"ilyra": "res://assets/characters/sanctuary/ilyra.glb",
	"joric": "res://assets/characters/sanctuary/joric.glb",
	"oathbroken": "res://assets/characters/sanctuary/oathbroken.glb",
}
const LOOPING := ["Idle", "Talk", "Walk"]

## Instances the model under `parent`, starts Idle, and returns it (or null when unavailable).
static func spawn(parent: Node3D, kind: String, offset: Vector3 = Vector3.ZERO, model_scale: float = 1.0) -> Node3D:
	if not PATHS.has(kind) or not ResourceLoader.exists(PATHS[kind]):
		return null
	var packed := load(PATHS[kind]) as PackedScene
	if packed == null:
		return null
	var model := packed.instantiate() as Node3D
	model.name = "Model"
	model.position = offset
	model.scale = Vector3.ONE * model_scale
	parent.add_child(model)
	var ap := player_of(model)
	if ap != null:
		for clip_name in ap.get_animation_list():
			var a := ap.get_animation(clip_name)
			a.loop_mode = Animation.LOOP_LINEAR if String(clip_name) in LOOPING else Animation.LOOP_NONE
		play(model, "Idle")
	return model

static func player_of(model: Node) -> AnimationPlayer:
	if model == null:
		return null
	var found := model.find_children("*", "AnimationPlayer", true, false)
	return found[0] as AnimationPlayer if found.size() > 0 else null

## Plays a clip unless it is already playing; `restart` replays one-shots like Attack and Hurt.
static func play(model: Node, clip_name: String, restart: bool = false, blend: float = 0.15) -> void:
	var ap := player_of(model)
	if ap == null or not ap.has_animation(clip_name):
		return
	if ap.current_animation == clip_name and ap.is_playing() and not restart:
		return
	ap.play(clip_name, blend)
	if restart:
		ap.seek(0.0, true)

static func current(model: Node) -> String:
	var ap := player_of(model)
	return String(ap.current_animation) if ap != null and ap.is_playing() else ""
