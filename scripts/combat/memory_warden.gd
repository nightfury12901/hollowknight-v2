extends "res://scripts/combat/boss_scene.gd"
## The Memory Warden, in the Chamber of Hours. It was put there to keep one night exactly as it was, and it will not have it touched.
##  I   The Guardian (to 66%): the glaive, long and exact. What it does stays done: a moment after each great blow the ice in the air
##      does the same blow again, in the same place (`_image`).
##  II  The Remembered Past (to 32%): the chamber becomes the places where Kael won, the one he died in most often first, and whoever stood
##      in them stands in them again for one blow. While it holds a room together nothing reaches it. Echo, at one of the four panes, asks
##      the room what it was before that; or he can look away from it, long enough, and it loses hold of the room by itself.
##  III The Forgotten: the plate comes off. It has nothing left but what Kael has done in front of it, and it does that. A thing it has not
##      seen him do goes straight through, and only such a thing ends it (after three refusals it is too tired to refuse).
## docs/FROSTBOUND_EXPANSE_BOSS.md

const Lent := preload("res://scripts/combat/lent_moves.gd")
const Cast := preload("res://scripts/world/sanctuary/character_model.gd")
const Actor := preload("res://scripts/story/actor.gd")
const ICE := Color(0.45, 0.80, 1.0)
const DX := ["DxIdle", "DxWalk", "DxBack", "DxRun", "DxS1", "DxS2", "DxCut", "DxRise", "DxChain", "DxLong", "DxLeap", "DxStep", "DxCast", "DxHitB", "DxReel"]
const FX := ["FxStab", "FxSlash", "FxSmash", "FxThrust"]
const OPEN := 11.0
## whom it remembers: the flag, the figure, its size, what the place was made of, its light, how it struck, its own words
const PAST := {
	"sentinel": {"flag": "boss.sentinel.defeated", "cast": "sentinel", "s": 1.5, "col": Color("#8fb4e8"), "how": "lane", "said": ["THE SENTINEL", "None pass. The watch is kept."], "set": ["column", "ruin_arch", "column", "wall_c"]},
	"monarch": {"flag": "boss.monarch.defeated", "file": "res://assets/characters/vareth/monarch_v3.glb", "s": 0.8, "col": Color("#a8c070"), "how": "circles", "said": ["THE MONARCH", "Stay. Everyone stays."], "set": ["tree", "tree", "ruin_arch", "tree"]},
	"warden": {"flag": "boss.warden.defeated", "cast": "sky_dragon", "s": 1.0, "col": Color("#b0a0f0"), "how": "circles", "said": ["VAELTHAR", "This, too, I have seen."], "set": ["ring", "column", "ring", "column"]},
	"gatebreaker": {"flag": "boss.gatebreaker.defeated", "cast": "gate_breaker", "s": 1.35, "col": Color("#d0a070"), "how": "charge", "said": ["THE GATE-BREAKER", "Not you again."], "set": ["wall_c", "wall_b", "wall_c", "ruin_arch"]},
	"oathbroken": {"flag": "boss.oathbroken.defeated", "cast": "oathbroken", "s": 1.15, "col": Color("#a090d8"), "how": "cross", "said": ["THE OATH-BROKEN", "No further. Please."], "set": ["hooded", "column", "hooded", "column"]},
	"ilyra": {"flag": "npc.ilyra.trial_passed", "cast": "ilyra", "s": 1.05, "col": Color("#f0e4c8"), "how": "ring", "said": ["ILYRA", "Turn round and go home."], "set": ["column", "hooded", "column", "ring"]},
	"tyrant": {"flag": "boss.tyrant.defeated", "cast": "sorn", "s": 1.2, "col": Color("#f08040"), "how": "circles", "said": ["SORN", "Then it goes from the outside in."], "set": ["brazier", "column", "wall_c", "brazier"]},
	"sovereign": {"flag": "boss.sovereign.defeated", "cast": "maris", "s": 1.15, "col": Color("#70e0d0"), "how": "lane", "said": ["MARIS", "Don't stop dancing. It's only the tide."], "set": ["ruin_arch", "column", "ruin_arch", "hooded"]}}

var pal                       # frost/palace.gd: its chamber
var schooled := false
var speared := false
var bare := false
var doomed := false
var ending := false
var again: Array = []         # its own blows, waiting to be done again: {"left", "p", "f", "s", "clip", "at"}
var images: Array = []        # [Node3D, AnimationPlayer] drawn in the air
var rooms: Array = []         # ids, in the order it will hold them
var room := -1
var past := {}                # who is standing in it: {"n", "ap", "t", ...}
var holds := false            # it is holding a room together
var parted := 0.0             # seconds it has no hold of anything
var away_t := 0.0             # how long he has been looking somewhere else
var away_cd := 0.0
var past_t := 3.0
var marks: Array = []         # blows of the room still to land: {"left", "kind", ...}
var did := {}                 # what Kael has done in front of it, and how often
var learned: Array = []
var mimic_t := 4.0
var mimics: Array = []
var refused := 0
var opened := 0
var lookaway := 0
var repeated := 0
var new_things := 0
var _last_kind := ""
var told := {}

func model_path() -> String: return "res://assets/characters/cast/memory_warden_bare.glb" if bare else preload("res://scripts/character/cast_look.gd").fourth("res://assets/characters/cast/memory_warden.glb")      # `--cast3`: the one before
func model_scale() -> float: return 1.0
func radius() -> float: return 0.80
func voice() -> String: return "sentinel"
func heft() -> float: return 1.7
func butt() -> float: return 0.75
func star_size() -> float: return 0.9
func weapon_hand() -> String: return "hand_r"
func trail_color() -> Color: return Color(0.55, 0.86, 1.0, 0.55)
func throws_kael() -> bool: return true
func fling() -> float: return 4.0
func drops() -> bool: return false
func flesh() -> Array:
	return [["thigh.L", "shin.L", 0.24], ["thigh.R", "shin.R", 0.24], ["shin.L", "foot.L", 0.19], ["shin.R", "foot.R", 0.19], ["hips", "chest", 0.34], ["chest", "neck", 0.36], ["neck", "head", 0.20],
		["upper_arm.L", "forearm.L", 0.16], ["forearm.L", "hand.L", 0.13], ["upper_arm.R", "forearm.R", 0.16], ["forearm.R", "hand.R", 0.13]]
func loops() -> Array: return ["DxIdle", "DxWalk", "DxBack", "DxRun", "DxS1", "DxS2"]
func gaits() -> Dictionary:
	return {"idle": ["DxIdle", 0.0], "walk": ["DxWalk", 2.3], "back": ["DxBack", 1.8], "run": ["DxRun", 6.2], "left": ["DxS2", 1.7], "right": ["DxS1", 1.9]} if schooled else super.gaits()
func walk_speed() -> float: return [2.5, 2.4, 3.3][phase - 1]
func run_speed() -> float: return [5.6, 5.0, 6.8][phase - 1] if schooled else 0.0
func run_from() -> float: return 6.5
func near() -> float: return 3.6
func circles() -> bool: return schooled
func hold_chance() -> float: return [0.22, 0.26, 0.38][phase - 1]
func phase_at() -> Array: return [0.66, 0.32]
func death_clip() -> String: return "Death"
func flinch_clip(kind: String) -> String:
	if not schooled:
		return super.flinch_clip(kind)
	return "" if kind == "light" else "DxHitB" if kind == "heavy" else "DxReel"

func lend_moves() -> void:
	schooled = borrow("duelist.glb", DX)
	speared = schooled and borrow("folk.glb", FX) and has_clip("FxStab")
	for lib in ap.get_animation_library_list():
		var l: AnimationLibrary = ap.get_animation_library(lib)
		if l.has_animation("Cast") and not has_clip("Roar"):
			l.add_animation("Roar", (l.get_animation("Cast") as Animation).duplicate())

func events() -> Dictionary:
	if not schooled:
		return {"Attack1": [[0.45, "a_on"], [0.62, "a_off"]], "Attack2": [[0.80, "b_on"], [1.0, "b_off"]], "Leap": [[0.95, "o_on"], [1.10, "o_off"]], "Cast": [[0.9, "hours"]]}
	return {
		"FxStab": [[0.80, "l_on"], [0.98, "l_off"]], "FxSlash": [[0.64, "c_on"], [0.82, "c_off"]], "FxThrust": [[0.62, "r_on"], [0.80, "r_off"]], "FxSmash": [[0.90, "m_on"], [1.06, "m_off"]],
		"DxCut": [[0.52, "c_on"], [0.68, "c_off"]], "DxRise": [[0.74, "r_on"], [0.90, "r_off"]], "DxChain": [[0.58, "x_on"], [0.75, "x_off"], [1.14, "y_on"], [1.31, "y_off"], [2.36, "z_on"], [2.54, "z_off"]],
		"DxLong": [[0.68, "l_on"], [0.86, "l_off"]], "DxStep": [[0.48, "s_on"], [0.65, "s_off"]], "DxLeap": [[1.10, "o_on"], [1.26, "o_off"]], "DxCast": [[1.70, "hours"]]}

func attacks() -> Array:
	if not schooled:
		return [{"id": "cut", "clip": "Attack1", "min": 0.0, "max": 5.0, "weight": 1.2, "cool": 0.6, "step": 1.8, "turn": 2.6, "strikes": [{"on": "a_on", "off": "a_off", "zone": [-0.3, 4.7, 2.4], "dmg": 18.0}]},
			{"id": "fall", "clip": "Attack2", "min": 0.0, "max": 5.2, "weight": 1.0, "cool": 0.8, "step": 1.8, "turn": 2.2, "strikes": [{"on": "b_on", "off": "b_off", "zone": [-0.3, 4.9, 1.5], "dmg": 26.0, "heavy": true}]},
			{"id": "plunge", "clip": "Leap", "min": 3.0, "max": 10.0, "weight": 1.0, "cool": 0.8, "cd": 6.0, "turn": 2.0, "strikes": [{"on": "o_on", "off": "o_off", "zone": [-0.5, 4.2, 1.8], "dmg": 32.0, "heavy": true, "red": true}]},
			{"id": "hours", "clip": "Cast", "min": 5.0, "max": 40.0, "weight": 1.0, "cool": 0.5, "cd": 9.0, "turn": 2.0, "red": true, "strikes": []}]
	var out := [
		{"id": "cut", "clip": "FxSlash" if speared else "DxCut", "min": 0.0, "max": 5.0, "weight": 1.2, "cool": 0.35, "speed": 0.98, "step": 1.8, "turn": 3.0, "strikes": [{"on": "c_on", "off": "c_off", "zone": [-0.3, 4.7, 2.6], "dmg": 17.0}]},
		{"id": "rise", "clip": "FxThrust" if speared else "DxRise", "min": 0.0, "max": 5.2, "weight": 1.0, "cool": 0.45, "speed": 1.0, "step": 1.8, "turn": 2.6, "strikes": [{"on": "r_on", "off": "r_off", "zone": [-0.3, 4.9, 1.8], "dmg": 23.0, "heavy": true}]},
		{"id": "figure", "clip": "DxChain", "min": 0.0, "max": 5.2, "weight": 1.1, "cool": 0.8, "cd": 6.5, "speed": 1.06, "step": 2.0, "turn": 2.6,
			"strikes": [{"on": "x_on", "off": "x_off", "zone": [-0.3, 4.7, 2.6], "dmg": 12.0}, {"on": "y_on", "off": "y_off", "zone": [-0.3, 4.7, 2.6], "dmg": 13.0}, {"on": "z_on", "off": "z_off", "zone": [-0.3, 4.9, 2.6], "dmg": 25.0, "heavy": true}]},
		{"id": "thrust", "clip": "FxStab" if speared else "DxLong", "min": 3.0, "max": 7.4, "weight": 1.3, "cool": 0.5, "cd": 3.0, "speed": 1.0, "step": 3.8, "turn": 2.2, "strikes": [{"on": "l_on", "off": "l_off", "zone": [-0.3, 5.6, 1.1], "dmg": 24.0}]},
		{"id": "step", "clip": "DxStep", "min": 0.0, "max": 4.4, "weight": 0.9, "cool": 0.3, "cd": 3.0, "speed": 1.05, "step": 2.2, "turn": 3.2, "strikes": [{"on": "s_on", "off": "s_off", "zone": [-0.3, 4.4, 2.0], "dmg": 16.0}]},
		{"id": "plunge", "clip": "DxLeap", "min": 3.4, "max": 11.0, "weight": 1.2, "cool": 0.8, "cd": 6.0, "turn": 2.0, "speed": 1.0, "strikes": [{"on": "o_on", "off": "o_off", "zone": [-0.5, 4.2, 1.8], "dmg": 33.0, "heavy": true, "red": true}]},
	]
	if speared:
		out.append({"id": "butt", "clip": "FxSmash", "min": 0.0, "max": 4.0, "weight": 0.8, "cool": 0.6, "cd": 5.0, "speed": 1.0, "step": 1.8, "turn": 2.4, "strikes": [{"on": "m_on", "off": "m_off", "zone": [-0.3, 4.0, 1.5], "dmg": 25.0, "heavy": true}]})
	if phase == 1:
		out.append({"id": "hours", "clip": "DxCast", "min": 4.5, "max": 40.0, "weight": 1.1, "cool": 0.4, "cd": 9.0, "turn": 2.4, "speed": 1.5, "red": true, "strikes": []})
	return out

func setup(game, visual: Node3D) -> bool:
	if not super.setup(game, visual) or ap == null:
		return false
	g.combat.giant.g = g
	if g.far != null:
		pal = g.far.location("Palace")
		if pal != null and not pal.has_method("hold_room"):
			pal = null
	if pal != null:
		pal.chamber_reset()
		pal.on_pane = _asked
	_cut_sword()
	if speared:
		preload("res://scripts/combat/shaft.gd").fit(model, ap)
	if music == null:
		music = preload("res://scripts/combat/boss_music.gd").make(g, "sentinel")
		music.phase(1)
	_choose_rooms()
	for i in 2:
		_make_image()
	face = Vector3(0, 0, -1) if _to_kael().length() < 0.5 else _to_kael().normalized()
	return true

func mid() -> Vector3: return pal.r.at(0, 72.14, 484) if pal != null else Vector3(0, 72.14, 2784)
func reach() -> float: return 25.5
func ground() -> float: return mid().y
func _say_(who: String, words: String) -> void:
	if g.get("subs") != null:
		g.subs.now(who, words, 3.2)
func _tell(id: String, who: String, words: String) -> void:
	if not told.has(id):
		told[id] = true
		_say_(who, words)

## The one he died in front of most often comes first.
func _choose_rooms() -> void:
	var out := []
	for id in PAST:
		if GameState.has_flag(PAST[id]["flag"]):
			out.append([int(GameState.get_flag("fell." + id, 0)), {"sentinel": 3, "monarch": 2, "warden": 1}.get(id, 0), id])
	out.sort_custom(func(x, y): return x[0] > y[0] if x[0] != y[0] else x[1] > y[1])
	rooms = out.map(func(e): return e[2]).slice(0, 3)
	for id in ["sentinel", "monarch", "warden"]:
		if rooms.size() < 3 and not rooms.has(id):
			rooms.append(id)

# ------------------------------------------------------------------------------------------- what can hurt it
func shielded() -> bool: return phase == 2 and holds and parted <= 0.0
func damage_scale() -> float:
	if doomed or state == "still":
		return 0.0
	if shielded():
		return 0.08
	return super.damage_scale() * (1.25 if phase == 2 else 1.10 if phase == 3 else 1.0)

## The name of what he just did, near enough for it to be a habit.
func _kind_of() -> String:
	var a_ := String(g.combat.atk)
	if a_ == "":
		return "shadow"
	if a_ in ["l1", "l2", "l3", "l4", "back"]:
		return "light"
	if a_ in ["h1", "h2", "h3", "hc"]:
		return "heavy"
	return a_

func on_strike(info: Dictionary) -> void:
	var kind := "echo" if info.has("echo") else _kind_of()
	did[kind] = int(did.get(kind, 0)) + 1
	_last_kind = kind
	if shielded():
		g.combat.fx.burst("frost", info.get("pos", _pos()), Vector3.UP, 1.2)
		if hurt_cd <= 0.0:
			hurt_cd = 0.8
			g.combat.sfx("guard", _pos(), -2.0, 1.3)
		_tell("shut", "KAEL", "It's not here. It's *then*. The panes.")
		return
	if phase == 3 and not learned.has(kind) and state not in ["stagger", "roar"]:
		new_things += 1
		if new_things % 2 == 1:      # it had nothing ready for that
			g.combat.duel.add(60.0)
			g.combat.fx.ring(_feet() + Vector3.UP * 0.1, 3.0, Color(1.0, 0.9, 0.7, 0.8), 0.4)
	super.on_strike(info)

func break_stance(secs: float) -> bool:
	if state == "still" or shielded():
		return false
	return super.break_stance(secs)
func can_interrupt() -> bool: return not shielded() and super.can_interrupt()

## For a player who has understood it (tools/combat): where to go, and whether to swing there.
func lure(k: Vector3) -> Vector3:
	if pal == null or doomed or not shielded():
		return Vector3.INF
	var best := Vector3.INF
	for p in pal.panes_at():
		if best == Vector3.INF or p.distance_to(k) < best.distance_to(k):
			best = p
	return best + (mid() - best).normalized() * 2.4 if best != Vector3.INF else best
func lure_act() -> bool:
	if shielded() and g.combat.powers != null:
		g.combat.powers.cast("echo")
	return false

func report() -> String:
	return "rooms %s, opened by echo %d, by looking away %d, own blows repeated %d, new things %d, refused %d, learned %s" % [rooms, opened, lookaway, repeated, new_things, refused, learned]

func hazards() -> Array:
	var out := []
	for e in again:
		var s: Dictionary = e["s"]
		out.append({"pos": (e["p"] as Vector3) + (e["f"] as Vector3) * (float(s["zone"][1]) * 0.5), "r": maxf(float(s["zone"][2]), float(s["zone"][1]) * 0.5) + 0.4, "left": float(e["left"])})
	var k: Vector3 = g.player.global_position
	for m in marks:
		if m["kind"] == "disc":
			out.append({"pos": m["p"], "r": m["r"], "left": m["left"]})
		elif m["kind"] == "lane":
			var rel: Vector3 = (k - (m["p"] as Vector3)) * Vector3(1, 0, 1)
			var sd := (m["d"] as Vector3).cross(Vector3.UP)
			if absf(rel.dot(sd)) < float(m["w"]) + 0.5:
				out.append({"pos": k - sd * (1.0 if rel.dot(sd) >= 0.0 else -1.0) * 0.4, "r": float(m["w"]), "left": m["left"]})
	return out

# ------------------------------------------------------------------------------------------- its own blows, again
func _make_image() -> void:
	var n := Node3D.new()
	n.name = "ImageOfIt"
	g.world_root.add_child(n)
	var m := (load(ModelSwap.path_for("memory_warden", model_path())) as PackedScene).instantiate() as Node3D
	n.add_child(m)
	m.rotation.y = model.rotation.y
	var p: AnimationPlayer = m.find_children("*", "AnimationPlayer", true, false)[0]
	for lib in ap.get_animation_library_list():
		if p.has_animation_library(lib):      # its own has fewer moves in it than the one that fights
			p.remove_animation_library(lib)
		p.add_animation_library(lib, ap.get_animation_library(lib))
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/recall_shape.gdshader")
	mat.set_shader_parameter("col", ICE)
	mat.set_shader_parameter("k", 1.4)
	for x in m.find_children("*", "GeometryInstance3D", true, false):
		(x as GeometryInstance3D).material_override = mat
		(x as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.visible = false
	images.append([n, p, mat])

func _repeat(s: Dictionary, clip: String, at: float) -> void:
	if doomed or phase == 3:
		return
	var o := _feet()
	o.y = ground()
	var z: Array = s["zone"]
	again.append({"left": 1.5, "p": o, "f": face, "s": s, "clip": clip, "at": at, "im": -1})
	lay(o + face * (float(z[1]) * 0.5), float(z[2]) * 2.0, float(z[1]) + 0.6, true, 1.5, false, atan2(face.x, face.z))
	_tell("twice", "KAEL", "It's doing it again. The same one.")

func _tick_again(delta: float) -> void:
	for i in range(again.size() - 1, -1, -1):
		var e: Dictionary = again[i]
		e["left"] = float(e["left"]) - delta
		var lead := minf(float(e["at"]), 0.75)
		if int(e["im"]) < 0 and float(e["left"]) <= lead:
			for j in images.size():
				if not (images[j][0] as Node3D).visible:
					e["im"] = j
					var n: Node3D = images[j][0]
					n.global_position = e["p"]
					n.rotation.y = atan2(-(e["f"] as Vector3).x, -(e["f"] as Vector3).z)
					n.visible = true
					(images[j][1] as AnimationPlayer).play(String(e["clip"]))
					(images[j][1] as AnimationPlayer).seek(maxf(0.0, float(e["at"]) - float(e["left"])), true)
					break
		if float(e["left"]) > 0.0:
			continue
		again.remove_at(i)
		repeated += 1
		var f: Vector3 = e["f"]
		var z: Array = e["s"]["zone"]
		var tip: Vector3 = (e["p"] as Vector3) + f * float(z[1]) * 0.75
		g.combat.fx.burst("frost", tip + Vector3.UP * 0.6, Vector3.UP, 2.2)
		g.combat.sfx("hit_metal", tip, -2.0, 1.4)
		var rel: Vector3 = (g.player.global_position - (e["p"] as Vector3)) * Vector3(1, 0, 1)
		if rel.dot(f) > float(z[0]) - 0.3 and rel.dot(f) < float(z[1]) + 0.35 and absf(rel.dot(f.cross(Vector3.UP))) < float(z[2]) + 0.35 and not g.player_dead and g.player.global_position.y - 0.9 - ground() < 1.6:
			event_log.append(["again:" + String(g.boss_blow(float(e["s"]["dmg"]) * 0.6 * hit_scale, f, {"ranged": true, "unblockable": true})), "strike", state, t])
		if int(e["im"]) >= 0:
			var im = images[int(e["im"])]
			g.get_tree().create_timer(0.35, false).timeout.connect(func(): if is_instance_valid(im[0]): (im[0] as Node3D).visible = false)

# ------------------------------------------------------------------------------------------- the rooms
func _hold(i: int) -> void:
	room = i % rooms.size()
	holds = true
	parted = 0.0
	away_t = 0.0
	past_t = 2.6
	var id: String = rooms[room]
	if pal != null:
		pal.hold_room(id, PAST[id])
	g.combat.sfx("spirit", mid(), 3.0, 0.6)
	g.combat.ink.ask({"split": 0.6, "rush": 0.3})
	_say_(PAST[id]["said"][0], PAST[id]["said"][1])
	_call_past(id)

func _call_past(id: String) -> void:
	_drop_past()
	var n := Node3D.new()
	g.world_root.add_child(n)
	var d: Dictionary = PAST[id]
	var m: Node3D = null
	if d.has("file"):
		if ResourceLoader.exists(d["file"]):
			m = (load(d["file"]) as PackedScene).instantiate()
			n.add_child(m)
	else:
		m = Cast.spawn(n, d["cast"], Vector3.ZERO, 1.0)
	if m == null:
		n.queue_free()
		return
	m.scale *= float(d["s"])
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/recall_shape.gdshader")
	mat.set_shader_parameter("col", (d["col"] as Color).lerp(ICE, 0.35))
	mat.set_shader_parameter("k", 0.0)
	for x in m.find_children("*", "GeometryInstance3D", true, false):
		(x as GeometryInstance3D).material_override = mat
		(x as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ps := m.find_children("*", "AnimationPlayer", true, false)
	n.visible = false
	past = {"n": n, "ap": ps[0] if not ps.is_empty() else null, "mat": mat, "t": 0.0, "k": 0.0, "want": 0.0, "id": id}

func _drop_past() -> void:
	if past.has("n") and is_instance_valid(past["n"]):
		(past["n"] as Node).queue_free()
	past = {}

func _clip(p: AnimationPlayer, names: Array) -> String:
	for n in names:
		for c in p.get_animation_list():
			if String(c).get_file().to_lower().begins_with(String(n).to_lower()):
				return c
	return ""

## Whoever that place belonged to does the one thing he remembers them for.
func _past_blow() -> void:
	if past.is_empty():
		return
	var k: Vector3 = g.player.global_position * Vector3(1, 0, 1) + Vector3(0, ground(), 0)
	var how: String = PAST[past["id"]]["how"]
	var an := randf() * TAU
	var from := k + Vector3(sin(an), 0, cos(an)) * (11.0 if how in ["lane", "charge"] else 8.0)
	from = mid() + ((from - mid()) * Vector3(1, 0, 1)).limit_length(reach() - 2.0)
	var d := ((k - from) * Vector3(1, 0, 1)).normalized() if from.distance_to(k) > 0.5 else Vector3.FORWARD
	var n: Node3D = past["n"]
	n.global_position = from
	n.rotation.y = atan2(-d.x, -d.z)
	n.visible = true
	past["want"] = 1.0
	past["gone"] = 2.6
	past["d"] = d
	past["run"] = how == "charge"
	past["wait"] = 1.15
	var p = past["ap"]
	if p != null:
		var c := _clip(p, ["Walk", "Run"] if how == "charge" else ["Attack2", "Attack1", "Slam", "Smash", "Attack", "Cast", "Roar"])
		if c != "":
			(p as AnimationPlayer).play(c, 0.0, clampf((p as AnimationPlayer).get_animation(c).length / 2.2, 0.5, 1.6))
	g.combat.sfx("tell_red", from + Vector3.UP * 2.0, -2.0, 0.8)
	match how:
		"lane", "charge":
			_lane(from, d, 17.0 if how == "lane" else 22.0, 1.7, 1.25, 22.0)
		"cross":
			for i in 3:
				var e := d.rotated(Vector3.UP, -0.6 + 0.6 * i)
				_lane(k - e * 8.0, e, 16.0, 1.0, 1.1 + 0.35 * i, 15.0)
		"ring":
			for i in 8:
				var q := k + Vector3(sin(TAU * i / 8.0), 0, cos(TAU * i / 8.0)) * 4.6
				_disc(q, 1.9, 1.35, 18.0)
		_:
			var v: Vector3 = (g.player.velocity * Vector3(1, 0, 1)).limit_length(5.0)
			for i in 4:
				_disc(k + v * 0.35 * i + (Vector3.ZERO if i == 0 else Vector3(sin(an + i * 2.1), 0, cos(an + i * 2.1)) * 3.6), 2.0, 1.1 + 0.28 * i, 19.0)

func _lane(p: Vector3, d: Vector3, l: float, w: float, secs: float, dmg: float) -> void:
	lay(p + d * l * 0.5, w * 2.0, l, true, secs, false, atan2(d.x, d.z))
	marks.append({"kind": "lane", "p": p, "d": d, "l": l, "w": w, "left": secs, "dmg": dmg})
func _disc(p: Vector3, r_: float, secs: float, dmg: float) -> void:
	p = mid() + ((p - mid()) * Vector3(1, 0, 1)).limit_length(reach() - 1.0)
	lay(p, r_ * 2.0, r_ * 2.0, true, secs)
	marks.append({"kind": "disc", "p": p, "r": r_, "left": secs, "dmg": dmg})

func _tick_marks(delta: float) -> void:
	for i in range(marks.size() - 1, -1, -1):
		var m: Dictionary = marks[i]
		m["left"] = float(m["left"]) - delta
		if float(m["left"]) > 0.0:
			continue
		marks.remove_at(i)
		var rel: Vector3 = (g.player.global_position - (m["p"] as Vector3)) * Vector3(1, 0, 1)
		var hit_ := false
		var d := face
		if m["kind"] == "disc":
			hit_ = rel.length() < float(m["r"])
			d = rel.normalized() if rel.length() > 0.1 else face
			g.combat.fx.burst("stone", (m["p"] as Vector3) + Vector3.UP * 0.3, Vector3.UP, 2.0)
			g.combat.fx.burst("frost", (m["p"] as Vector3) + Vector3.UP * 0.5, Vector3.UP, 2.4)
			g.combat.fx.ring((m["p"] as Vector3) + Vector3.UP * 0.05, float(m["r"]) * 1.5, Color(ICE, 0.8), 0.45)
		else:
			d = m["d"]
			var f := rel.dot(d)
			hit_ = f > -0.5 and f < float(m["l"]) and absf(rel.dot(d.cross(Vector3.UP))) < float(m["w"])
			for j in 5:
				g.combat.fx.burst("frost", (m["p"] as Vector3) + d * float(m["l"]) * (0.1 + 0.2 * j) + Vector3.UP * 0.3, Vector3.UP, 1.8)
		g.combat.sfx("slam", m["p"], 0.0, 1.0)
		g.cam_shake = maxf(g.cam_shake, 0.16)
		if hit_ and not g.player_dead and g.player.global_position.y - 0.9 - ground() < 1.8:
			event_log.append(["past:" + String(g.boss_blow(float(m["dmg"]) * hit_scale, d, {"ranged": true, "unblockable": true, "heavy": true})), "strike", state, t])

func _tick_past(delta: float) -> void:
	if past.is_empty() or not is_instance_valid(past["n"]):
		return
	past["k"] = move_toward(float(past["k"]), float(past["want"]), delta * 2.4)
	past["mat"].set_shader_parameter("k", float(past["k"]) * 1.5)
	if float(past.get("gone", 0.0)) > 0.0:
		past["gone"] = float(past["gone"]) - delta
		past["wait"] = float(past["wait"]) - delta
		if past["run"] and float(past["wait"]) < 0.1:
			(past["n"] as Node3D).global_position += (past["d"] as Vector3) * delta * 17.0
		if float(past["gone"]) <= 0.0:
			past["want"] = 0.0
	elif float(past["k"]) <= 0.0:
		(past["n"] as Node3D).visible = false

## Echo, at a pane (palace.gd calls this).
func _asked(p: Vector3) -> void:
	if phase != 2 or not shielded() or doomed:
		return
	opened += 1
	g.combat.fx.burst("frost", p + Vector3.UP * 2.0, (mid() - p).normalized(), 3.0)
	_lose_hold(OPEN)

func _lose_hold(secs: float) -> void:
	parted = secs
	holds = false
	marks.clear()
	past["want"] = 0.0
	if pal != null:
		pal.hold_room("", {})
	_stop_attack()
	_unmark()
	state = "stagger"
	t = 0.0
	stagger_len = 3.0
	_play("DxReel" if schooled else "Stagger", true, 0.75, 0.12)
	g.combat.sfx("sentinel_stagger", fb.at("head") if fb != null else _pos(), 4.0)
	g.combat.sfx("slam", mid(), 2.0, 1.5)
	g.combat.duel.add(45.0)
	g.play_rumble()

func _watching() -> bool:
	var cam: Camera3D = g.camera
	var to := _pos() + Vector3.UP - cam.global_position
	return (-cam.global_transform.basis.z).dot(to.normalized()) > 0.62

# ------------------------------------------------------------------------------------------- what it learned from him
func _mimic() -> void:
	var k: Vector3 = g.player.global_position * Vector3(1, 0, 1) + Vector3(0, ground(), 0)
	var side: Vector3 = (g.player.global_transform.basis.x * (1.0 if randf() < 0.5 else -1.0) + g.player.global_transform.basis.z * 0.5).normalized()
	var p := k + side * 6.0
	p = mid() + ((p - mid()) * Vector3(1, 0, 1)).limit_length(reach() - 1.5)
	var d := ((k - p) * Vector3(1, 0, 1)).normalized()
	var n = Actor.new()
	g.world_root.add_child(n)
	if not n.setup("kael"):
		n.queue_free()
		return
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/recall_shape.gdshader")
	mat.set_shader_parameter("col", ICE)
	mat.set_shader_parameter("k", 1.3)
	for x in n.find_children("*", "GeometryInstance3D", true, false):
		(x as GeometryInstance3D).material_override = mat
		(x as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.at(p, atan2(-d.x, -d.z))
	n.play("Sword_Idle", 0.0)
	var heavy: bool = not learned.is_empty() and learned[0] == "heavy"
	lay(p + d * 4.0, 1.8, 8.0, false, 0.85, false, atan2(d.x, d.z))
	g.combat.sfx("tell", p + Vector3.UP, -2.0, 1.2)
	mimics.append({"n": n, "t": 0.0, "p": p, "d": d, "hit": false, "heavy": heavy})
	_tell("me", "KAEL", "That's how *I* do it.")

func _tick_mimics(delta: float) -> void:
	for i in range(mimics.size() - 1, -1, -1):
		var m: Dictionary = mimics[i]
		var was: float = m["t"]
		m["t"] = was + delta
		var n = m["n"]
		if was < 0.45 and float(m["t"]) >= 0.45:
			n.play("Sword_Attack", 0.05, 1.5, false)
		var u := clampf((float(m["t"]) - 0.60) / 0.28, 0.0, 1.0)
		n.global_position = (m["p"] as Vector3) + (m["d"] as Vector3) * 6.4 * u
		if u > 0.5 and not m["hit"]:
			var rel: Vector3 = (g.player.global_position - n.global_position) * Vector3(1, 0, 1)
			if rel.length() < 1.9 and rel.dot(m["d"]) > -0.4 or u >= 1.0:
				m["hit"] = true
				if rel.length() < 2.1 and not g.player_dead:
					var res: String = g.boss_blow((20.0 if m["heavy"] else 14.0) * hit_scale, m["d"], {"heavy": m["heavy"], "ranged": true})
					event_log.append(["mine:" + res, "strike", state, t])
					if res == "parried":      # it cannot do anything new with that
						g.combat.duel.add(40.0)
		if float(m["t"]) > 1.35:
			g.combat.fx.burst("frost", n.global_position + Vector3.UP, Vector3.UP, 1.4)
			n.queue_free()
			mimics.remove_at(i)

# ------------------------------------------------------------------------------------------- the shape of it
func on_phase(n: int) -> void:
	again.clear()
	marks.clear()
	if n == 2:
		speed_mul = 1.05
		_hold(0)
		if pal != null:
			pal.panes_up(true)
	else:
		speed_mul = 1.14
		holds = false
		parted = 0.0
		_drop_past()
		if pal != null:
			pal.hold_room("", {})
			pal.panes_up(false)
		var by := did.keys()
		by.sort_custom(func(x, y): return int(did[x]) > int(did[y]))
		learned = by.slice(0, 2)
		mimic_t = 5.0
	if music != null:
		music.phase(n)
	if g.get("story") != null:
		g.story.turn(self, n)

func on_event(ev: String) -> void:
	if ev == "hours":      # a circle of hours round him: the twelve strike one after another, and there is always a way out of it
		g.combat.sfx("spirit", _pos(), 3.0, 0.5)
		var k: Vector3 = g.player.global_position * Vector3(1, 0, 1) + Vector3(0, ground(), 0)
		var a0 := randf() * TAU
		for i in 9:      # three of the twelve are missing
			var q := k + Vector3(sin(a0 + TAU * i / 12.0), 0, cos(a0 + TAU * i / 12.0)) * 4.2
			_disc(q, 1.25, 0.95 + 0.10 * i, 15.0)
		_disc(k, 1.9, 1.95, 20.0)
	elif ev == "o_on":
		var p := _feet() + face * 3.0
		g.combat.fx.ring(p + Vector3.UP * 0.06, 4.2, Color(ICE, 0.8), 0.5)
		g.combat.fx.burst("frost", p + Vector3.UP * 0.4, Vector3.UP, 2.8)
		g.combat.sfx("slam", p, 2.0, 0.9)
		g.cam_shake = maxf(g.cam_shake, 0.35)
	if ev in ["r_on", "l_on", "z_on", "m_on", "o_on", "b_on"] and state == "attack" and not a.is_empty():
		for s in a["strikes"]:
			if s["on"] == ev and phase < 3 and (phase == 1 or parted > 0.0):
				_repeat(s, String(a["clip"]), _event_time(String(a["clip"]), ev))

func _move(v: Vector3, delta: float) -> void:
	var o: Vector3 = (_feet() - mid()) * Vector3(1, 0, 1)
	if o.length() > reach() - 1.6:
		var inn := -o.normalized()
		v = v.slide(inn) if v.dot(inn) < 0.0 else v
		v += inn * 2.0
	super._move(v, delta)

func update(delta: float) -> void:
	if dead:
		return
	_tick_again(delta)
	_tick_marks(delta)
	_tick_past(delta)
	_tick_mimics(delta)
	if not doomed:
		var o: Vector3 = (g.player.global_position - mid()) * Vector3(1, 0, 1)
		if o.length() > reach() and not g.player_dead:
			g.push_vel -= o.normalized() * minf(60.0 * delta, 3.0)
	var busy := state in ["chase", "attack", "recover", "flinch"]
	if phase == 2 and not doomed and state != "roar":
		away_cd = maxf(0.0, away_cd - delta)
		if parted > 0.0:
			parted -= delta
			if opened + lookaway < 2 and float(g.enemy_health) < float(g.enemy_max_health) * 0.49:
				g.enemy_health = float(g.enemy_max_health) * 0.49      # the second of its rooms is not given up with the first
				parted = 0.0
			if parted <= 0.0:
				_hold(room + 1)
		elif holds:
			away_t = away_t + delta if not _watching() else 0.0
			if away_t > 1.4 and away_cd <= 0.0:      # nobody is keeping it but itself
				away_cd = 16.0
				lookaway += 1
				_lose_hold(OPEN * 0.6)
			past_t -= delta
			if past_t <= 0.0 and busy:
				past_t = randf_range(5.0, 6.5)
				_past_blow()
	if phase == 3 and busy and not doomed:
		mimic_t -= delta
		if mimic_t <= 0.0:
			mimic_t = randf_range(6.0, 8.0)
			_mimic()
	super.update(delta)

func tick_state(delta: float) -> bool:
	if state == "roar" and phase == 3 and not bare and t > 0.4:
		_undress()
		return false
	if state == "refuse":
		_move(Vector3.ZERO, delta)
		if t > 1.1:
			state = "chase"
			t = 0.0
			cooldown = 0.2
		return true
	if state == "still":
		_move(Vector3.ZERO, delta)
		if t > 2.6 and not ending:
			ending = true
			_over()
		return true
	return false

## The plate goes, and the crown stays on: it cannot remember how to take that off.
func _undress() -> void:
	bare = true
	var at := _feet()
	for i in 5:
		g.combat.fx.burst("plate" if i % 2 else "frost", at + Vector3(0, 0.7 + 0.45 * i, 0), face + Vector3.UP * 0.6, 2.8)
	g.combat.sfx("hit_metal_heavy", at, 4.0, 0.7)
	g.combat.sfx("slam", at, 2.0, 1.6)
	if not ResourceLoader.exists(model_path()):
		return
	_drop_trail()
	_unmark()
	if loose != null:
		loose.queue_free()
		loose = null
	sword = null
	var old := model
	model = (load(ModelSwap.path_for("memory_warden_bare", model_path())) as PackedScene).instantiate() as Node3D
	model.position.y = -HALF
	model.scale = Vector3.ONE * model_scale()
	body_root.add_child(model)
	EnemyMaterials.apply(model)
	old.visible = false
	old.queue_free()
	ap = model.find_children("*", "AnimationPlayer", true, false)[0]
	lend_moves()
	for c in ap.get_animation_list():
		ap.get_animation(c).loop_mode = Animation.LOOP_LINEAR if String(c) in ["Idle", "Walk", "Run", "Stagger"] + loops() else Animation.LOOP_NONE
	_skin_list = []
	rig = null
	_install_events()
	probing = Engine.get_physics_frames() + 3
	_install_rig()
	if feel:
		_install_feel()
	_cut_sword()
	if speared:
		preload("res://scripts/combat/shaft.gd").fit(model, ap)
	_play("Roar", true)
	ap.seek(minf(t, _clip_len("Roar") - 0.2), true)

func changed() -> bool: return bare
func last_stand(_message: String) -> bool:
	if not doomed and not_yet():
		return true
	if doomed:
		return true
	if refused < 3 and learned.has(_last_kind):      # it has seen that one, and it knows how it ends
		refused += 1
		g.enemy_health = float(g.enemy_max_health) * [0.14, 0.09, 0.05][refused - 1]
		_stop_attack()
		_unmark()
		state = "refuse"
		t = 0.0
		_play("FxSmash" if speared else "Cast", true, 1.2, 0.08)
		g.combat.sfx("parry", fb.at("hand.R") if fb != null else _pos(), 4.0, 0.7)
		g.combat.fx.ring(_feet() + Vector3.UP * 0.1, 4.0, Color(ICE, 0.9), 0.4)
		g.combat.fx.burst("frost", _pos() + Vector3.UP * 0.6, face, 2.4)
		g.push_vel += face * 9.0
		_say_("KAEL", ["It's seen that. It's seen all of that.", "Something I haven't done.", "Anything. Anything else."][refused - 1])
		return true
	doomed = true
	_stop_attack()
	_unmark()
	again.clear()
	marks.clear()
	for m in mimics:
		m["n"].queue_free()
	mimics.clear()
	g.combat.duel.broken_t = 0.0
	g.combat.lock_target = null
	g.combat.slow_motion(0.8, 0.3)
	g.combat.sfx("sentinel_death", fb.at("head") if fb != null else _pos(), 2.0, 0.8)
	if music != null:
		music.leave()
		music = null
	g.player_iframes = 6.0
	state = "still"
	t = 0.0
	_play("Death", true, 0.8, 0.25)
	var o := _feet()
	var f := face
	g.combat.giant.shot(3.4, func(x: float): return o + f * lerpf(5.0, 4.1, x) + f.cross(Vector3.UP) * lerpf(2.2, 1.6, x) + Vector3.UP * lerpf(2.0, 1.3, x), func(x: float): return o + Vector3.UP * lerpf(2.0, 1.0, x), {"fov": 50.0, "in": 0.2, "out": 0.6})
	return true

func finishable() -> bool: return false

func _over() -> void:
	g._show_message("IT LETS GO.")
	g.combat.fx.burst("frost", _feet() + Vector3.UP, Vector3.UP, 3.0)
	g.grant_xp(int(g.encounters[g.current_encounter].get("xp", 0)), "The Memory Warden")
	g._end_encounter(true)
	if pal != null and is_instance_valid(pal):
		pal.let_go()
	g._sync_stats_to_state()
	g.save_now("")

func free_fx() -> void:
	super.free_fx()
	for i in images:
		if is_instance_valid(i[0]):
			(i[0] as Node).queue_free()
	images.clear()
	for m in mimics:
		if is_instance_valid(m["n"]):
			m["n"].queue_free()
	mimics.clear()
	_drop_past()
	again.clear()
	marks.clear()
	for m in [loose, card, key]:
		if is_instance_valid(m):
			m.queue_free()
	if not doomed and pal != null and is_instance_valid(pal):
		pal.chamber_reset()
