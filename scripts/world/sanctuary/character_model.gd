extends RefCounted
## Loads the Blender-built Sanctuary characters (tools/blender/build_sanctuary_characters.py) and
## drives their clips. Every caller keeps its primitive figure as a fallback when a GLB is missing.

const PATHS := {
	"ilyra": "res://assets/characters/sanctuary/ilyra.glb",
	"joric": "res://assets/characters/sanctuary/joric.glb",
	"oathbroken": "res://assets/characters/sanctuary/oathbroken.glb",
	"nera": "res://assets/characters/vareth/nera.glb",
	"hollis": "res://assets/characters/vareth/hollis.glb",
	"aune": "res://assets/characters/vareth/aune.glb",
	"sefa": "res://assets/characters/vareth/sefa.glb",
	"dov": "res://assets/characters/vareth/dov.glb",
	"ketter": "res://assets/characters/vareth/ketter.glb",
	"wren": "res://assets/characters/vareth/wren.glb",
	"ama": "res://assets/characters/vareth/ama.glb",
	"tobin": "res://assets/characters/vareth/tobin.glb",
	"root_husk": "res://assets/characters/vareth/root_husk.glb",
	"poacher": "res://assets/characters/vareth/poacher.glb",
	"briar_stag": "res://assets/characters/vareth/briar_stag.glb",
	"deer": "res://assets/characters/vareth/deer.glb",
	"monarch": "res://assets/characters/vareth/monarch.glb",
	"monarch_v3": "res://assets/characters/vareth/monarch_v3.glb",   # humanoid Monarch (golem base, CC-BY); see monarch_boss.gd
}
## The sculpted people (tools/blender/build_people.py). `--old-people` brings the first models back.
const PEOPLE := ["nera", "hollis", "aune", "sefa", "dov", "ketter", "wren", "ama", "tobin", "joric", "orin", "halden", "ione", "perrin", "cass",
	"vh_wood", "vh_weaver", "vh_sweep", "vh_child", "ae_scholar", "ae_keeper", "ae_crew"]
## The dressed, textured cast (tools/blender/people/cast.py and roster.py). `--old-cast` brings the models before it back.
const CAST_DIR := "res://assets/characters/cast/%s.glb"
const LOOPING := ["Idle", "Talk", "Walk", "Work", "Sweep", "Read", "Sit", "Charge", "Stuck", "Climb", "Stagger", "Cling"]

static func path_of(kind: String) -> String:
	if not "--old-cast" in OS.get_cmdline_user_args() and preload("res://scripts/character/cast_look.gd").here(CAST_DIR % kind):
		return preload("res://scripts/character/cast_look.gd").newest(CAST_DIR % kind)
	if kind in PEOPLE and not "--old-people" in OS.get_cmdline_user_args():
		var p := "res://assets/characters/people/%s.glb" % kind
		if ResourceLoader.exists(p):
			return p
	var old: String = PATHS.get(kind, "")
	return old if old != "" and ResourceLoader.exists(old) else ""

## Instances the model under `parent`, starts Idle, and returns it (or null when unavailable).
static func spawn(parent: Node3D, kind: String, offset: Vector3 = Vector3.ZERO, model_scale: float = 1.0) -> Node3D:
	var path := path_of(kind)
	if path == "":
		return null
	path = _another(path)
	var packed := load(path) as PackedScene
	if packed == null:
		return null
	var model := packed.instantiate() as Node3D
	model.name = "Model"
	model.position = offset
	model.scale = Vector3.ONE * model_scale
	parent.add_child(model)
	if path.contains("/cast/"):
		for g in model.find_children("*", "GeometryInstance3D", true, false):
			(g as GeometryInstance3D).visibility_range_end = 120.0
		preload("res://scripts/character/cast_look.gd").apply(model)
	if kind == "monarch_v3":
		_grow(model)
	if path.contains("/people/"):
		preload("res://scripts/character/people_look.gd").apply(model)
	var ap := player_of(model)
	if ap != null:
		for clip_name in ap.get_animation_list():
			var a := ap.get_animation(clip_name)
			a.loop_mode = Animation.LOOP_LINEAR if String(clip_name) in LOOPING else Animation.LOOP_NONE
		play(model, "Idle")
	preload("res://scripts/character/life.gd").give(model, kind)
	preload("res://scripts/character/hang.gd").give(model)
	return model

## The Monarch's second skin (tools/blender/people/monarch_growth.py): face, crown, roots and heart, on the same skeleton.
## It takes the place of v3's plain ones; the stone body and every clip are v3's own. `--cast1` or `--old-cast` leaves v3 bare.
const GROWTH := "res://assets/characters/cast/monarch_growth.glb"
const PLAIN := ["monarch_bark", "monarch_blight", "monarch_bronze", "monarch_blight_violet", "monarch_blight_amber", "monarch_gem", "monarch_core"]
static func _grow(model: Node3D) -> void:
	var flags := OS.get_cmdline_user_args()
	if "--cast1" in flags or "--old-cast" in flags or not ResourceLoader.exists(GROWTH):
		return
	var sk := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var gone := ShaderMaterial.new()
	gone.shader = Shader.new()
	gone.shader.code = "shader_type spatial;\nrender_mode unshaded, shadows_disabled;\nvoid vertex() { POSITION = vec4(2.0, 2.0, 2.0, 1.0); }\n"
	for x in model.find_children("*", "MeshInstance3D", true, false):
		var mi := x as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i)
			if m != null and m.resource_name in PLAIN:
				mi.set_surface_override_material(i, gone)
	var more := (load(GROWTH) as PackedScene).instantiate() as Node3D
	preload("res://scripts/character/cast_look.gd").apply(more)
	for x in more.find_children("*", "MeshInstance3D", true, false):
		x.owner = null
		x.get_parent().remove_child(x)
		sk.add_child(x)
		(x as MeshInstance3D).skeleton = NodePath("..")
	more.free()

## Townspeople come in several faces and outfits (vh_wood, vh_wood_b, vh_wood_c): the next one each time,
## so no two neighbours are the same person.
static var _turn := {}
static func _another(path: String) -> String:
	if not path.contains("/cast/"):
		return path
	var kinds: Array[String] = [path]
	for s in ["_b", "_c"]:
		var p := path.replace(".glb", s + ".glb")
		if ResourceLoader.exists(p):
			kinds.append(p)
	var n := int(_turn.get(path, 0))
	_turn[path] = n + 1
	return kinds[n % kinds.size()]

static func player_of(model: Node) -> AnimationPlayer:
	if model == null:
		return null
	var found := model.find_children("*", "AnimationPlayer", true, false)
	return found[0] as AnimationPlayer if found.size() > 0 else null

## Plays a clip unless it is already playing; `restart` replays one-shots like Attack and Hurt.
static func play(model: Node, clip_name: String, restart: bool = false, blend: float = 0.15, speed: float = 1.0) -> void:
	var ap := player_of(model)
	if ap == null or not ap.has_animation(clip_name):
		return
	if ap.current_animation == clip_name and ap.is_playing() and not restart:
		return
	ap.play(clip_name, blend, speed)
	if restart:
		ap.seek(0.0, true)

## Motion-captured moves for ordinary people (local Mixamo files, never in the repo: tools/blender/people/mixamo.py, kind
## "folk") and Kael's own jog as "Run". False when they are not there: then keep to the model's own clips.
const FOLK := "res://assets/characters/mixamo/folk.glb"
static func lend(model: Node3D, clips: Array, run := false) -> bool:
	var ap := player_of(model) if model != null else null
	if ap == null or OS.get_cmdline_user_args().has("--no-mixamo"):
		return false
	var L := preload("res://scripts/combat/lent_moves.gd")
	if run:
		L.lend(model, ap, L.KAEL, {"Run": "Jog_Fwd"}, true)
		if not ap.has_animation("Run"):
			L.lend(model, ap, L.KAEL, {"Run": "Jog_Fwd_Loop"}, true)
		if ap.has_animation("Run"):
			ap.get_animation("Run").loop_mode = Animation.LOOP_LINEAR
	if not ResourceLoader.exists(FOLK):
		return false
	var ask := {}
	for c in clips:
		ask[c] = c
	if not L.lend(model, ap, FOLK, ask, true).is_empty():
		return false
	for c in clips:
		ap.get_animation(c).loop_mode = Animation.LOOP_LINEAR
	return true

static func has(model: Node, clip: String) -> bool:
	var ap := player_of(model) if model != null else null
	return ap != null and ap.has_animation(clip)

static func current(model: Node) -> String:
	var ap := player_of(model)
	return String(ap.current_animation) if ap != null and ap.is_playing() else ""
