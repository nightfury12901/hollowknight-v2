extends RefCounted
## Motion-captured moves for the squad enemies (Mixamo; converted by tools/blender/people/mixamo.py, kept out of the
## repo by its licence). They sit in an animation library called "mx" beside each model's own clips. When the files are
## missing, or with `--no-mixamo`, nothing is added and every enemy moves as it did before.
const Lent := preload("res://scripts/combat/lent_moves.gd")
const DIR := "res://assets/characters/mixamo/"
const PEOPLE := ["hollowed_knight", "frostbound_archer", "pale_wraith", "blightcaller", "hollow_acolyte", "oathbound_captain", "ash_soldier", "ash_bellows", "drowned_guard", "sea_dancer", "hollow_diver", "royal_guardian", "forgotten_knight", "frost_sentinel", "the_even", "the_undone"]
const GIANTS := ["thornbound", "oathbreaker_sentinel"]
const SEA := ["drowned_guard", "sea_dancer"]
static var _libs := {}        # type -> AnimationLibrary, shared by everyone of that type
static var _types := {}       # type -> its data with the new attacks

static func path(id: String) -> String:
	if "--no-mixamo" in OS.get_cmdline_user_args():
		return ""
	var p := DIR + ("people" if id in PEOPLE else id if id in GIANTS else "none") + ".glb"
	return p if ResourceLoader.exists(p) else ""

## Adds the library. True when this enemy now has the moves.
static func give(id: String, model: Node3D, ap: AnimationPlayer) -> bool:
	var p := path(id)
	if p == "" or ap == null or model == null:
		return false
	if not _libs.has(id):
		var names := {}
		for c in Lent.names(p):
			names[String(c).trim_prefix("Mx")] = c
		var lib: AnimationLibrary = Lent.fitted(model, ap, p, names, ["ball_l", "ball_r"])[0]
		if id in SEA and ResourceLoader.exists(DIR + "folk.glb"):
			var more: AnimationLibrary = Lent.fitted(model, ap, DIR + "folk.glb", {"Stab": "FxStab", "Slash": "FxSlash", "Smash": "FxSmash", "Thrust": "FxThrust", "Claw": "FxClaw"}, ["ball_l", "ball_r"], true)[0]
			for c in more.get_animation_list():
				lib.add_animation(c, more.get_animation(c))
		if lib.has_animation("Walk"):
			lib.get_animation("Walk").loop_mode = Animation.LOOP_LINEAR
		_libs[id] = lib
	if not ap.has_animation_library("mx"):
		ap.add_animation_library("mx", _libs[id])
	if id == "drowned_guard" and ap.has_animation("mx/Stab"):
		preload("res://scripts/combat/shaft.gd").fit(model, ap)
	return true

## One attack. `at`: seconds into the clip at which each blow lands; `tell`: when the first lands in the game.
static func _a(id: String, clip: String, at: Array, tell: float, blows: Array, more: Dictionary) -> Dictionary:
	var k: float = float(at[0]) / tell
	var hits: Array = []
	for i in at.size():
		var t := float(at[i]) / k
		hits.append([t, t + 0.12, float(blows[i][0]), float(blows[i][1]), float(blows[i][2])])
	var a := {"id": id, "clip": "mx/" + clip, "at": float(at[0]), "tell": tell, "hits": hits}
	a.merge(more, true)
	return a

static func _more(id: String) -> Array:
	match id:
		"hollowed_knight", "ash_soldier":
			return [
				_a("chop", "Chop", [0.57], 0.6, [[14.0, 2.7, 70.0]], {"dur": 1.45, "w": 2.0, "cd": 1.6, "min": 0.0, "max": 3.0, "lunge": 2.8}),
				_a("rising", "Rising", [0.8], 0.7, [[13.0, 2.7, 140.0]], {"dur": 1.35, "w": 1.6, "cd": 2.0, "min": 0.0, "max": 2.8, "lunge": 2.4}),
				_a("kick", "Kick", [0.5], 0.5, [[8.0, 2.0, 70.0]], {"dur": 1.1, "w": 1.2, "cd": 4.0, "min": 0.0, "max": 2.1, "lunge": 1.6, "heavy": true, "knock": 9.0}),
				_a("chain", "Chain", [0.63, 1.2, 1.83, 2.43], 0.6, [[9.0, 2.6, 100.0], [9.0, 2.6, 100.0], [7.0, 2.4, 100.0], [14.0, 2.8, 80.0]], {"dur": 3.1, "w": 0.9, "cd": 8.0, "min": 0.0, "max": 2.8, "lunge": 2.4}),
			]
		"oathbound_captain", "royal_guardian":
			return [
				_a("great_cut", "GreatCut", [0.77], 0.7, [[18.0, 3.2, 140.0]], {"dur": 1.6, "w": 2.0, "cd": 1.8, "min": 0.0, "max": 3.4, "lunge": 3.0}),
				_a("spin", "HighSpin", [1.03], 0.9, [[24.0, 3.6, 220.0]], {"dur": 1.75, "w": 1.5, "cd": 4.5, "min": 0.0, "max": 4.2, "lunge": 4.0, "heavy": true}),
				_a("boot", "GreatKick", [0.53], 0.5, [[9.0, 2.2, 70.0]], {"dur": 1.3, "w": 1.2, "cd": 4.0, "min": 0.0, "max": 2.3, "lunge": 1.8, "heavy": true, "knock": 10.0}),
				_a("slide", "Slide", [0.9], 0.8, [[17.0, 3.0, 120.0]], {"dur": 1.9, "w": 1.4, "cd": 5.0, "min": 3.4, "max": 7.0, "lunge": 8.0}),
			]
		"drowned_guard":      # a shaft held in both hands
			if not ResourceLoader.exists(DIR + "folk.glb"):
				return []
			return [
				_a("stab", "Stab", [0.86], 0.72, [[18.0, 4.3, 34.0]], {"dur": 1.6, "w": 2.6, "cd": 1.8, "min": 1.6, "max": 4.8, "lunge": 4.6}),
				_a("hew", "Slash", [0.72], 0.66, [[15.0, 3.4, 140.0]], {"dur": 1.55, "w": 2.2, "cd": 1.6, "min": 0.0, "max": 3.4, "lunge": 2.6}),
				_a("butt", "Smash", [0.98], 0.85, [[20.0, 3.0, 70.0]], {"dur": 1.8, "w": 1.4, "cd": 4.0, "min": 0.0, "max": 3.0, "lunge": 2.2, "heavy": true, "knock": 8.0}),
			]
		"sea_dancer":
			if not ResourceLoader.exists(DIR + "folk.glb"):
				return []
			return [_a("clutch", "Claw", [1.0], 0.8, [[9.0, 2.2, 100.0]], {"dur": 1.7, "w": 1.6, "cd": 2.6, "min": 0.0, "max": 2.3, "lunge": 2.4, "holds": 0.8})]
		"hollow_acolyte":
			return [_a("reap", "GreatCut", [0.77], 0.72, [[15.0, 3.0, 160.0]], {"dur": 1.65, "w": 2.0, "cd": 2.2, "min": 0.0, "max": 3.2, "lunge": 3.0, "taint": 1.5, "drink": 8.0})]
		"thornbound", "oathbreaker_sentinel":
			return [
				_a("swipe", "Swipe", [1.1], 0.95, [[24.0, 4.6, 130.0]], {"dur": 1.95, "w": 2.2, "cd": 2.4, "min": 0.0, "max": 4.6, "lunge": 3.0, "heavy": true}),
				_a("jab", "Punch", [0.36], 0.55, [[15.0, 4.2, 44.0]], {"dur": 1.35, "w": 2.0, "cd": 1.8, "min": 0.0, "max": 4.2, "lunge": 3.0}),
				_a("smash", "Leap", [1.57], 1.25, [[30.0, 3.4, 200.0]], {"tell": 0.8, "dur": 2.5, "w": 1.6, "cd": 7.0, "min": 5.0, "max": 10.0, "leap": true, "unblockable": true, "heavy": true, "shock": 3.2}),
			]
	return []

static func data(id: String, base: Dictionary) -> Dictionary:
	if path(id) == "" or _more(id).is_empty():
		return base
	if not _types.has(id):
		var t := base.duplicate(true)
		(t["attacks"] as Array).append_array(_more(id))
		_types[id] = t
	return _types[id]
