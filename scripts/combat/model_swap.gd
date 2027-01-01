extends RefCounted
## Puts a different model on a foe or boss without touching its combat. data/combat/models.json holds,
## for each type id (hollowed_knight, gate_breaker, ...):
##   "path"    res:// path of a GLB, FBX or scene
##   "scale"   default 1; "yaw" degrees to turn it so it faces the way it walks; "y" lift in metres
##   "clips"   what the game asks for -> what the file calls it, e.g. {"Attack1": "Sword_Swing_A"}
##   "strike"  clip -> fraction of it at which the first blow lands (default 0.4)
## Timing, damage and hitboxes come from enemy_data.gd / the boss script; the clip is sped up or slowed
## so its strike lands on time. A type with no entry keeps the model it has; `--old-cast` ignores the file.

const PATH := "res://data/combat/models.json"
static var _d: Dictionary = {}
static var _read := false

static func entry(id: String) -> Dictionary:
	if not _read:
		_read = true
		if FileAccess.file_exists(PATH) and not "--old-cast" in OS.get_cmdline_user_args():
			var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
			if v is Dictionary:
				_d = v
			else:
				push_warning("models.json is not valid JSON; the built-in models are used")
	var e: Variant = _d.get(id, {})
	return e if e is Dictionary else {}

static func path_for(id: String, built_in: String) -> String:
	var p := String(entry(id).get("path", ""))
	if p == "":
		return built_in
	var best: String = preload("res://scripts/character/cast_look.gd").newest(p)      # a packed game holds only the newest of each body
	if ResourceLoader.exists(best):
		return best
	push_warning("models.json: %s not found for %s; the built-in model is used" % [p, id])
	return built_in

## Some kinds have more than one body ("others"): which one it is depends on where it stands, so it is the same one every time.
static func another(id: String, path: String, at: Vector3) -> String:
	var more: Array = entry(id).get("others", [])
	if more.is_empty() or not path.ends_with("_v4.glb"):
		return path
	var k := absi(int(floor(at.x / 3.0)) + int(floor(at.z / 3.0))) % (more.size() + 1)
	return String(more[k - 1]) if k > 0 and ResourceLoader.exists(String(more[k - 1])) else path

## Size, facing and clip names. Returns the clips the game wants that the file does not have.
static func fit(id: String, model: Node3D, e: Dictionary = {}) -> Array:
	if e.is_empty():
		e = entry(id)
	if e.is_empty():
		return []
	if String(e.get("path", "")).contains("/cast/"):
		preload("res://scripts/character/cast_look.gd").apply(model)
	model.scale *= float(e.get("scale", 1.0))
	model.rotation_degrees.y += float(e.get("yaw", 0.0))
	model.position.y += float(e.get("y", 0.0))
	var missing: Array = []
	var ap: AnimationPlayer = null
	for n in model.find_children("*", "AnimationPlayer", true, false):
		ap = n
		break
	var clips: Dictionary = e.get("clips", {})
	if ap == null:
		return clips.keys()
	if not ap.has_animation_library(""):
		ap.add_animation_library("", AnimationLibrary.new())
	var lib := ap.get_animation_library("")
	# The imported library is shared by every copy of the model; work on our own.
	lib = lib.duplicate()
	var plan := {}
	for want in clips:
		if ap.has_animation(String(clips[want])):
			plan[want] = ap.get_animation(String(clips[want])).duplicate()
		else:
			missing.append(want)
	for want in plan:
		if lib.has_animation(want):
			lib.remove_animation(want)
		lib.add_animation(want, plan[want])
	ap.remove_animation_library("")
	ap.add_animation_library("", lib)
	if not missing.is_empty():
		push_warning("models.json: %s has no clip for %s" % [id, str(missing)])
	return missing

static func strike(id: String, clip: String, usual: float) -> float:
	return float((entry(id).get("strike", {}) as Dictionary).get(clip, usual))
