extends RefCounted
## Every upright figure in the game stands on the same skeleton (hand_r, spine_02, ...), so one may use another's
## moves. lend() copies clips from a GLB's AnimationPlayer onto a model's own, points the tracks at its skeleton
## and scales the hips to its height. Nothing in either file changes.

const KAEL := "res://assets/characters/kael_v5/kael_v5.glb"
const CAPTAIN := "res://assets/characters/cast/oathbound_captain_v3.glb"
const KNIGHT := "res://assets/characters/cast/hollowed_knight_v3.glb"
static var _src := {}      # path -> {"clips": {name: Animation}, "hips": height}

static func _source(path: String) -> Dictionary:
	if not _src.has(path):
		var out := {"clips": {}, "hips": 1.0}
		if ResourceLoader.exists(path):
			var n := (load(path) as PackedScene).instantiate()
			var sk: Skeleton3D = n.find_children("*", "Skeleton3D", true, false)[0]
			out["hips"] = _hips(sk)
			for p in n.find_children("*", "AnimationPlayer", true, false):
				for c in (p as AnimationPlayer).get_animation_list():
					out["clips"][String(c)] = (p as AnimationPlayer).get_animation(c)
			n.free()
		_src[path] = out
	return _src[path]

static func _hips(sk: Skeleton3D) -> float:
	var i := sk.find_bone("pelvis")
	return maxf(0.2, sk.get_bone_global_rest(i).origin.length()) if i >= 0 else 1.0

## `clips`: the name it will have here -> its name in the file. Returns the names that could not be found.
static func lend(model: Node3D, ap: AnimationPlayer, path: String, clips: Dictionary, second := false) -> Array:
	var got := fitted(model, ap, path, clips, [], second)
	var lib: AnimationLibrary = got[0]
	var missing: Array = got[1]
	var main: AnimationLibrary = ap.get_animation_library("") if ap.has_animation_library("") else null
	if main == null:
		main = AnimationLibrary.new()
		ap.add_animation_library("", main)
	elif not ap.has_meta("own"):
		main = main.duplicate() as AnimationLibrary      # the file's own library is shared by everyone who wears the model
		ap.remove_animation_library("")
		ap.add_animation_library("", main)
	ap.set_meta("own", true)
	for name in lib.get_animation_list():
		if main.has_animation(name):
			main.remove_animation(name)
		main.add_animation(name, lib.get_animation(name))
	return missing

static func names(path: String) -> Array:
	return (_source(path)["clips"] as Dictionary).keys()

## The same clips as a library of their own: [library, names not found]. `skip`: bones to leave alone.
static func fitted(model: Node3D, ap: AnimationPlayer, path: String, clips: Dictionary, skip: Array = [], second := false) -> Array:
	var missing: Array = []
	var from := _source(path)
	var sk: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
	var at := String(ap.get_node(ap.root_node).get_path_to(sk))
	var k := _hips(sk) / float(from["hips"])
	var lib := AnimationLibrary.new()
	for name in clips:
		var a0: Animation = (from["clips"] as Dictionary).get(String(clips[name]))
		if a0 == null:
			missing.append(clips[name])
			continue
		var a := a0.duplicate(true) as Animation
		for i in range(a.get_track_count() - 1, -1, -1):
			var tp := a.track_get_path(i)
			var bone := String(tp.get_concatenated_subnames())
			if second and sk.find_bone(bone) < 0 and sk.find_bone(bone + "_2") >= 0:      # some of the cast have a mesh called "head", so the bone is head_2
				bone += "_2"
			if bone == "" or sk.find_bone(bone) < 0 or bone in skip or a.track_get_type(i) == Animation.TYPE_METHOD \
					or a.track_get_type(i) == Animation.TYPE_SCALE_3D or (a.track_get_type(i) == Animation.TYPE_POSITION_3D and bone not in ["pelvis", "hips"]):
				a.remove_track(i)
				continue
			a.track_set_path(i, NodePath(at + ":" + bone))
			if a.track_get_type(i) == Animation.TYPE_POSITION_3D:
				for q in a.track_get_key_count(i):
					var v: Vector3 = a.track_get_key_value(i, q)
					a.track_set_key_value(i, q, Vector3(v.x * k, v.y * k, v.z * k))
		a.loop_mode = Animation.LOOP_NONE
		lib.add_animation(name, a)
	return [lib, missing]
