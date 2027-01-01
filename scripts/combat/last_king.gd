extends "res://scripts/combat/boss_scene.gd"
## The Hollow King, in the room with the chair (docs/story/CHAPTER_7, Scene 5; docs/HOLLOW_DEPTHS_BOSS.md).
##  I   The King (to 62%): he has every kingdom on like somebody else's coat. In turn he calls up what each of them was given: roots, falling
##      stars, the furnace, the sea. Each can be lived through; each is also answered, at once, by what Kael won there (`ANSWER`), and an
##      answered gift leaves him wide open.
##  II  The Voice (to 14%): the coat comes off. The three things this player has done most in the whole game slide off him, and he says so. He
##      gives advice, and it is true, and it will get him killed. What he cannot read: anything seldom used; Echo, which is hers, and after
##      which he reads nothing at all for a while; and the people up the stair, who can be heard, once each.
##  III The Man: a plain sword he cannot lift properly. The music stops. The game waits. If Kael has found his name he can say it. One press.

const DX := ["DxIdle", "DxWalk", "DxBack", "DxRun", "DxS1", "DxS2", "DxCut", "DxRise", "DxChain", "DxLong", "DxLeap", "DxStep", "DxCast", "DxHitB", "DxReel"]
const Helped := preload("res://scripts/story/helped.gd")
const GOLD := Color(1.0, 0.72, 0.34)
const Lent := preload("res://scripts/combat/lent_moves.gd")
const GIFTS := ["roots", "stars", "fire", "tide"]
const ANSWER := {"roots": "grasp", "stars": "heavy", "fire": "ember", "tide": "undertow"}
const SAID := {"roots": "They wanted nothing to die. So.", "stars": "They wanted a clear sky.", "fire": "They wanted iron.", "tide": "She only wanted one more evening."}
const TINT := {"roots": Color("#8fae5a"), "stars": Color("#dfe6ff"), "fire": Color("#ff7a30"), "tide": Color("#5fd6c8")}
const KNOWN := {"light": ["You always go left.", "That one again. I like that one."], "heavy": ["You drop your shoulder first.", "Heavy. Yes. You would."], "grasp": ["That was mine. I lent it to you."],
	"ember": ["Hadric taught me that before you were born."], "undertow": ["I've seen that tide."], "shadow": ["I know. I showed you how."], "dodge": ["You step before you cut. Always."]}
const ADVICE := [["Now. He's open.", "long"], ["Stay close. It's safer in close.", "cut"], ["Heal while I'm talking. Go on.", "leap"], ["You could rest. Just there.", "hours"], ["Behind me. That's where I'm slow.", "rise"], ["Lower your guard. Your arm's shaking.", "chain"]]

var room                       # depths/throne.gd
var schooled := false
var shape := "king"            # king, voice, man
var gift := ""
var gift_i := 0
var gift_t := 5.0
var gift_left := 0.0
var gift_next := 0.0
var answered := 0
var outlived := 0
var marks: Array = []
var known: Array = []
var blind := 0.0               # seconds in which he can read nothing
var slid := 0
var landed := 0
var say_t := 8.0
var adv_i := 0
var up_t := 16.0
var up_i := 0
var above: Array = []
var man_t := 0.0
var named := false
var doomed := false
var ending := false
var last_kind := ""
var told := {}

func model_path() -> String:
	return preload("res://scripts/character/cast_look.gd").fourth("res://assets/characters/cast/" + {"king": "hollow_king", "voice": "hollow_king_robed", "man": "hollow_man"}[shape] + ".glb")      # `--cast3`: the one before
func model_scale() -> float: return 1.0
func radius() -> float: return 0.75 if shape != "man" else 0.45
func voice() -> String: return "oath"
func heft() -> float: return {"king": 1.7, "voice": 1.0, "man": 1.0}[shape]
func butt() -> float: return 0.2
func star_size() -> float: return 0.9
func weapon_hand() -> String: return "hand_r"
func trail_color() -> Color: return Color(1.0, 0.74, 0.36, 0.55) if shape != "man" else Color(0.8, 0.8, 0.8, 0.2)
func throws_kael() -> bool: return shape == "king"
func fling() -> float: return 4.0
func drops() -> bool: return false
func flesh() -> Array:
	return [["thigh.L", "shin.L", 0.21], ["thigh.R", "shin.R", 0.21], ["shin.L", "foot.L", 0.16], ["shin.R", "foot.R", 0.16], ["hips", "chest", 0.32], ["chest", "neck", 0.34], ["neck", "head", 0.20],
		["upper_arm.L", "forearm.L", 0.15], ["forearm.L", "hand.L", 0.12], ["upper_arm.R", "forearm.R", 0.15], ["forearm.R", "hand.R", 0.12]]
func loops() -> Array: return ["DxIdle", "DxWalk", "DxBack", "DxRun", "DxS1", "DxS2", "FxKneel"]
func gaits() -> Dictionary:
	if shape == "man" or not schooled:
		return {"idle": ["Idle", 0.0], "walk": ["Walk", 1.3]}
	return {"idle": ["DxIdle", 0.0], "walk": ["DxWalk", 2.1], "back": ["DxBack", 1.7], "run": ["DxRun", 5.8], "left": ["DxS2", 1.6], "right": ["DxS1", 1.8]}
func walk_speed() -> float: return {"king": 2.4, "voice": 3.2, "man": 0.7}[shape]
func run_speed() -> float: return 0.0 if shape == "man" or not schooled else 5.4 if shape == "king" else 7.0
func run_from() -> float: return 6.5
func near() -> float: return 3.3 if shape != "man" else 1.8
func circles() -> bool: return schooled and shape != "man"
func hold_chance() -> float: return {"king": 0.2, "voice": 0.4, "man": 0.0}[shape]
func phase_at() -> Array: return [0.52, 0.12]
func death_clip() -> String: return "Death"
func flinch_clip(kind: String) -> String:
	if not schooled or shape == "man": return "Hurt" if kind != "light" else ""
	return "" if kind == "light" else "DxHitB" if kind == "heavy" else "DxReel"

func lend_moves() -> void:
	schooled = borrow("duelist.glb", DX)
	if shape == "man":      # down on his knees, and breathing there
		var mx := not OS.get_cmdline_user_args().has("--no-mixamo") and ResourceLoader.exists("res://assets/characters/mixamo/people.glb")
		if mx: Lent.lend(model, ap, "res://assets/characters/mixamo/people.glb", {"ToKnees": "MxDieKnees"})
		borrow("folk.glb", ["FxKneel"])
		if not has_clip("ToKnees") or not has_clip("FxKneel"): Lent.lend(model, ap, Lent.KAEL, {"OneKnee": "Fixing_Kneeling"})
	for lib in ap.get_animation_library_list():
		var l: AnimationLibrary = ap.get_animation_library(lib)
		if l.has_animation("Cast") and not has_clip("Roar"):
			l.add_animation("Roar", (l.get_animation("Cast") as Animation).duplicate())

func events() -> Dictionary:
	var own := {"Attack1": [[0.45, "a_on"], [0.62, "a_off"]], "Attack2": [[0.80, "b_on"], [1.0, "b_off"]]}
	if not schooled:
		return own.merged({"Leap": [[0.95, "o_on"], [1.10, "o_off"]], "Cast": [[0.9, "hours"]]})
	return own.merged({"DxCut": [[0.52, "c_on"], [0.68, "c_off"]], "DxRise": [[0.74, "r_on"], [0.90, "r_off"]], "DxChain": [[0.58, "x_on"], [0.75, "x_off"], [1.14, "y_on"], [1.31, "y_off"], [2.36, "z_on"], [2.54, "z_off"]],
		"DxLong": [[0.68, "l_on"], [0.86, "l_off"]], "DxStep": [[0.48, "s_on"], [0.65, "s_off"]], "DxLeap": [[1.10, "o_on"], [1.26, "o_off"]], "DxCast": [[1.70, "hours"]]})

func attacks() -> Array:
	if shape == "man":      # he cannot lift it properly
		return [{"id": "tired", "clip": "Attack2", "min": 0.0, "max": 2.8, "weight": 1.0, "cool": 3.4, "speed": 0.55, "step": 0.5, "turn": 1.0, "strikes": [{"on": "b_on", "off": "b_off", "zone": [-0.3, 2.4, 0.9], "dmg": 5.0}]}]
	if not schooled:
		return [{"id": "cut", "clip": "Attack1", "min": 0.0, "max": 5.0, "weight": 1.2, "cool": 0.6, "step": 1.8, "turn": 2.6, "strikes": [{"on": "a_on", "off": "a_off", "zone": [-0.3, 4.5, 2.4], "dmg": 18.0}]},
			{"id": "rise", "clip": "Attack2", "min": 0.0, "max": 5.2, "weight": 1.0, "cool": 0.8, "step": 1.8, "turn": 2.2, "strikes": [{"on": "b_on", "off": "b_off", "zone": [-0.3, 4.7, 1.5], "dmg": 26.0, "heavy": true}]},
			{"id": "leap", "clip": "Leap", "min": 3.0, "max": 10.0, "weight": 1.0, "cool": 0.8, "cd": 6.0, "turn": 2.0, "strikes": [{"on": "o_on", "off": "o_off", "zone": [-0.5, 4.2, 1.8], "dmg": 32.0, "heavy": true, "red": true}]}]
	var q := 1.0 if shape == "king" else 1.16
	return [
		{"id": "cut", "clip": "DxCut", "min": 0.0, "max": 4.6, "weight": 1.2, "cool": 0.35, "speed": 0.98 * q, "step": 1.8, "turn": 3.0, "strikes": [{"on": "c_on", "off": "c_off", "zone": [-0.3, 4.3, 2.5], "dmg": 17.0}]},
		{"id": "rise", "clip": "DxRise", "min": 0.0, "max": 4.8, "weight": 1.0, "cool": 0.45, "speed": 1.0 * q, "step": 1.8, "turn": 2.6, "strikes": [{"on": "r_on", "off": "r_off", "zone": [-0.3, 4.5, 1.8], "dmg": 23.0, "heavy": true}]},
		{"id": "chain", "clip": "DxChain", "min": 0.0, "max": 4.8, "weight": 1.1, "cool": 0.8, "cd": 6.0, "speed": 1.06 * q, "step": 2.0, "turn": 2.6,
			"strikes": [{"on": "x_on", "off": "x_off", "zone": [-0.3, 4.3, 2.5], "dmg": 12.0}, {"on": "y_on", "off": "y_off", "zone": [-0.3, 4.3, 2.5], "dmg": 13.0}, {"on": "z_on", "off": "z_off", "zone": [-0.3, 4.5, 2.5], "dmg": 25.0, "heavy": true}]},
		{"id": "long", "clip": "DxLong", "min": 2.8, "max": 7.4, "weight": 1.3, "cool": 0.5, "cd": 3.0, "speed": 1.02 * q, "step": 4.0, "turn": 2.2, "strikes": [{"on": "l_on", "off": "l_off", "zone": [-0.3, 5.0, 1.2], "dmg": 24.0}]},
		{"id": "step", "clip": "DxStep", "min": 0.0, "max": 4.4, "weight": 0.9, "cool": 0.3, "cd": 3.0, "speed": 1.05 * q, "step": 2.4, "turn": 3.2, "strikes": [{"on": "s_on", "off": "s_off", "zone": [-0.3, 4.2, 2.0], "dmg": 16.0}]},
		{"id": "leap", "clip": "DxLeap", "min": 3.4, "max": 11.0, "weight": 1.2, "cool": 0.8, "cd": 6.0, "turn": 2.0, "speed": 1.0 * q, "strikes": [{"on": "o_on", "off": "o_off", "zone": [-0.5, 4.2, 1.8], "dmg": 33.0, "heavy": true, "red": true}]},
		{"id": "hours", "clip": "DxCast", "min": 5.0, "max": 40.0, "weight": 0.9, "cool": 0.4, "cd": 10.0, "turn": 2.4, "speed": 1.5, "red": true, "strikes": []}]

func setup(game, visual: Node3D) -> bool:
	if not super.setup(game, visual) or ap == null:
		return false
	g.combat.giant.g = g
	if g.far != null: room = g.far.location("Throne")
	_cut_sword()
	if music == null:
		music = preload("res://scripts/combat/boss_music.gd").make(g, "sentinel")
		music.phase(1)
	known = _most_used()
	for h in Helped.names():
		above.append(h)
	face = Vector3(0, 0, -1) if _to_kael().length() < 0.5 else _to_kael().normalized()
	return true

func mid() -> Vector3: return room.r.at(0, 32.2, 456) if room != null else Vector3(0, 32.2, 3556)
func reach() -> float: return 20.0
func ground() -> float: return mid().y
func _say_(who: String, words: String, secs := 2.8) -> void:
	if g.get("subs") != null: g.subs.now(who, words, secs)
func _tell(id: String, who: String, words: String) -> void:
	if not told.has(id):
		told[id] = true
		_say_(who, words)

## What this player has done most, in the whole game (kael_combat.gd keeps count). He never knows more than three, and one of the two kinds
## of cut always gets through, so that there is always something to do.
func _most_used() -> Array:
	var all := []
	for k in KNOWN:
		var n := int(GameState.get_flag("used." + k, 0))
		if n > 0: all.append([n, k])
	all.sort_custom(func(x, y): return x[0] > y[0])
	var out := []
	for e in all:
		if e[1] == "heavy" and out.has("light") or e[1] == "light" and out.has("heavy"): continue
		out.append(e[1])
		if out.size() == 3: break
	return out if not out.is_empty() else ["light"]

func _kind_of() -> String:
	var a_ := String(g.combat.atk)
	if a_ == "": return "shadow"
	if a_ in ["l1", "l2", "l3", "l4", "back"]: return "light"
	if a_ in ["h1", "h2", "h3", "hc"]: return "heavy"
	if a_ in ["step", "dash", "stepcut"]: return "dodge"
	return a_

func reads(kind: String) -> bool: return shape == "voice" and blind <= 0.0 and known.has(kind)

func damage_scale() -> float:
	if doomed or shape == "man" and state == "still": return 0.0
	if reads(last_kind) and state != "stagger": return 0.06
	if gift != "": return 0.45 * super.damage_scale()
	return super.damage_scale() * (1.0 if shape == "king" else 1.15)

func on_strike(info: Dictionary) -> void:
	last_kind = "echo" if info.has("echo") else _kind_of()
	if shape == "man":
		super.on_strike(info)
		return
	if gift != "" and _answers(info):
		_answered()
		return
	if last_kind == "echo" and shape == "voice" and blind <= 0.0:
		blind = 9.0
		_tell("echo", "VOICE", "What was that? That isn't one of mine.")
		g.combat.fx.ring(_feet() + Vector3.UP * 0.1, 5.0, Color(0.6, 0.85, 1.0, 0.9), 0.5)
		g.combat.duel.add(70.0)
	if reads(last_kind) and state != "stagger":      # he is not where it lands
		slid += 1
		g.combat.fx.burst("dust", info.get("pos", _pos()), _to_kael().normalized(), 0.8)
		g.combat.sfx("whoosh_heavy", _pos(), -2.0, 1.2)
		if hurt_cd <= 0.0:
			hurt_cd = 3.5
			var l: Array = KNOWN[last_kind]
			_say_("VOICE", l[slid % l.size()])
			if state in ["chase", "recover"]:
				var side := face.cross(Vector3.UP) * (1.0 if randf() < 0.5 else -1.0)
				_fly = side * 7.0
				_play("DxBack" if schooled else "Walk", true, 1.6, 0.08)
				cooldown = 0.25
		return
	landed += 1
	if shape == "voice" and landed % 4 == 1:
		g.combat.duel.add(34.0)
	super.on_strike(info)

var _fly := Vector3.ZERO

func break_stance(secs: float) -> bool:
	if shape == "man" or doomed: return false
	return super.break_stance(secs)
func finishable() -> bool: return false

func report() -> String:
	return "gifts answered %d, outlived %d; knew %s: %d slid off, %d landed; named %s" % [answered, outlived, known, slid, landed, named]

# ------------------------------------------------------------------------------------------- what each kingdom was given
func _raise_gift() -> void:
	gift = GIFTS[gift_i % GIFTS.size()]
	gift_i += 1
	gift_left = 11.0
	gift_next = 0.9
	_say_("HOLLOW KING", SAID[gift])
	g.combat.sfx("spirit", _pos(), 3.0, 0.6)
	g.combat.fx.flash(_pos() + Vector3.UP * 1.6, TINT[gift], 7.0, 16.0)
	g.combat.fx.ring(_feet() + Vector3.UP * 0.1, 7.0, Color(TINT[gift], 0.8), 0.8)
	_glow(TINT[gift])
	if not told.has("hint"):
		told["hint"] = true
		g.show_toast("What he borrowed, you won. Use it.", GOLD, 6.0)

func _answers(info: Dictionary) -> bool:
	if info.has("sever"): return true
	match ANSWER[gift]:
		"ember": return bool(info.get("ember", false)) or g.combat.powers.lit()
		"undertow": return last_kind == "undertow" or String(info.get("msg", "")) == "UNDERTOW"
		"grasp": return last_kind == "grasp" or info.has("pull")
		_: return last_kind == ANSWER[gift]

func _answered() -> void:
	answered += 1
	var c: Color = TINT[gift]
	gift = ""
	gift_t = randf_range(4.5, 6.5)
	_clear_marks()
	_glow(Color.BLACK)
	g.combat.sfx("hit_metal_heavy", _pos(), 4.0, 0.7)
	g.combat.sfx("parry", _pos(), 3.0, 0.8)
	g.combat.fx.flash(_pos() + Vector3.UP, c, 9.0, 18.0)
	for i in 3: g.combat.fx.burst("plate" if i % 2 else "ember", _pos() + Vector3.UP * (0.4 * i), _to_kael().normalized() + Vector3.UP, 2.6)
	g.combat.hitstop(0.12)
	g.cam_shake = maxf(g.cam_shake, 0.5)
	_stop_attack()
	_unmark()
	super.break_stance(3.4)
	g.enemy_health = maxf(float(g.enemy_health) - float(g.enemy_max_health) * 0.035, 1.0)

var _aura: OmniLight3D
func _glow(c: Color) -> void:
	if _aura == null:
		_aura = OmniLight3D.new()
		_aura.omni_range = 9.0
		_aura.light_energy = 0.0
		body_root.add_child(_aura)
		_aura.position = Vector3(0, 1.4, 0)
	_aura.light_color = c if c != Color.BLACK else GOLD
	_aura.light_energy = 3.4 if c != Color.BLACK else 0.0

func _tick_gift(delta: float) -> void:
	if gift == "":
		gift_t -= delta
		if gift_t <= 0.0 and state in ["chase", "recover"]: _raise_gift()
		return
	gift_left -= delta
	var id := gift
	if g.combat.powers.lit() and id == "fire":      # he takes it on the blade
		_answered()
		return
	if gift_left <= 0.0:
		gift = ""
		outlived += 1
		gift_t = randf_range(4.0, 6.0)
		_glow(Color.BLACK)
		return
	gift_next -= delta
	if gift_next > 0.0: return
	var k: Vector3 = g.player.global_position * Vector3(1, 0, 1) + Vector3(0, ground(), 0)
	var v: Vector3 = (g.player.velocity * Vector3(1, 0, 1)).limit_length(5.0)
	var o := _feet() * Vector3(1, 0, 1) + Vector3(0, ground(), 0)
	var d := ((k - o) * Vector3(1, 0, 1)).normalized()
	match id:
		"roots":      # three rows along the floor, and a way between them
			for i in 3: _lane(o + d * 1.0, d.rotated(Vector3.UP, -0.42 + 0.42 * i), 17.0, 0.85, 1.05 + 0.1 * i, 14.0, "wood")
			gift_next = 2.3
		"stars":
			for i in 5: _disc(k + v * 0.25 * i + (Vector3.ZERO if i == 0 else Vector3(sin(i * 2.4), 0, cos(i * 2.4)) * (2.0 + i * 0.7)), 1.6, 0.95 + 0.16 * i, 15.0, "star")
			gift_next = 2.4
		"fire":      # out of his feet, ring after ring
			var a0 := randf() * TAU
			for i in 8:
				if i == 3: continue
				_lane(o, Vector3(sin(a0 + TAU * i / 8.0), 0, cos(a0 + TAU * i / 8.0)), 14.0, 0.75, 1.15, 15.0, "ember")
			gift_next = 2.6
		"tide":      # a wall of it, with one gap
			var gap := randi() % 4
			var sd := d.cross(Vector3.UP)
			for i in 5:
				if i == gap: continue
				_lane(k - d * 9.0 + sd * (i - 2) * 2.7, d, 18.0, 1.15, 1.35, 16.0, "frost")
			gift_next = 2.9

func _lane(p: Vector3, d: Vector3, l: float, w: float, secs: float, dmg: float, fx := "ember") -> void:
	lay(p + d * l * 0.5, w * 2.0, l, true, secs, false, atan2(d.x, d.z))
	marks.append({"kind": "lane", "p": p, "d": d, "l": l, "w": w, "left": secs, "dmg": dmg, "fx": fx})
func _disc(p: Vector3, r_: float, secs: float, dmg: float, fx := "ember") -> void:
	p = mid() + ((p - mid()) * Vector3(1, 0, 1)).limit_length(reach() - 1.0)
	lay(p, r_ * 2.0, r_ * 2.0, true, secs)
	marks.append({"kind": "disc", "p": p, "r": r_, "left": secs, "dmg": dmg, "fx": fx})
func _clear_marks() -> void: marks.clear()

func _tick_marks(delta: float) -> void:
	for i in range(marks.size() - 1, -1, -1):
		var m: Dictionary = marks[i]
		m["left"] = float(m["left"]) - delta
		if float(m["left"]) > 0.0: continue
		marks.remove_at(i)
		var fx: String = m["fx"] if m["fx"] != "star" else "spark"
		var k: Vector3 = g.player.global_position
		var rel: Vector3 = (k - (m["p"] as Vector3)) * Vector3(1, 0, 1)
		var in_: bool
		if m["kind"] == "disc":
			in_ = rel.length() < float(m["r"]) + 0.2
			g.combat.fx.burst(fx, (m["p"] as Vector3) + Vector3.UP * 0.3, Vector3.UP, 2.4)
			g.combat.fx.flash((m["p"] as Vector3) + Vector3.UP, TINT["stars"] if m["fx"] == "star" else GOLD, 3.0, 5.0)
			g.combat.sfx("slam", m["p"], -8.0, 1.5)
		else:
			var dn: Vector3 = m["d"]
			in_ = rel.dot(dn) > -0.2 and rel.dot(dn) < float(m["l"]) + 0.2 and absf(rel.dot(dn.cross(Vector3.UP))) < float(m["w"]) + 0.2
			for q in 6: g.combat.fx.burst(fx, (m["p"] as Vector3) + dn * float(m["l"]) * (q + 0.5) / 6.0 + Vector3.UP * 0.3, Vector3.UP, 1.5)
			g.combat.sfx("root_burst", (m["p"] as Vector3) + dn * float(m["l"]) * 0.5, -6.0, 1.1)
		if in_ and not g.player_dead and k.y - 0.9 - ground() < 1.4:
			var dir := rel.normalized() if rel.length() > 0.1 else -face
			event_log.append([gift + ":" + String(g.boss_blow(float(m["dmg"]) * hit_scale, dir, {"ranged": true, "unblockable": true})), "strike", state, t])

func hazards() -> Array:
	var out := []
	var k: Vector3 = g.player.global_position
	for m in marks:
		if m["kind"] == "disc":
			out.append({"pos": m["p"], "r": m["r"], "left": m["left"]})
		else:
			var rel: Vector3 = (k - (m["p"] as Vector3)) * Vector3(1, 0, 1)
			var sd := (m["d"] as Vector3).cross(Vector3.UP)
			if absf(rel.dot(sd)) < float(m["w"]) + 0.5 and rel.dot(m["d"]) > -0.5:
				out.append({"pos": k - sd * (1.0 if rel.dot(sd) >= 0.0 else -1.0) * 0.4, "r": float(m["w"]), "left": m["left"]})
	return out

## For a player who has understood it (tools/combat): the power that answers what he has raised.
var _lure_t := 0.0
func lure(k: Vector3) -> Vector3:
	if _lure_t > t0_(): return Vector3.INF
	if gift in ["fire", "tide", "roots"] and _to_kael().length() < 9.0: return k
	if shape == "voice" and blind <= 0.0 and float(g.combat.powers.cds["echo"]) <= 0.0: return k
	return Vector3.INF
func t0_() -> float: return Time.get_ticks_msec() * 0.001
func lure_act() -> bool:
	_lure_t = t0_() + 2.5
	match gift:
		"fire": g.combat.powers.cast("ember")
		"tide": g.combat.powers.cast("undertow")
		"roots": g.combat.arts.cast("grasp")
		"": g.combat.powers.cast("echo")
	return false

# ------------------------------------------------------------------------------------------- the shape of it
func on_phase(n: int) -> void:
	gift = ""
	_glow(Color.BLACK)
	_clear_marks()
	shape = "voice" if n == 2 else "man"
	speed_mul = 1.0
	if n == 2:
		if music != null: music.phase(2)
		if g.get("story") != null: g.story.turn(self, 2)
	else:
		_play("DxReel" if schooled else "Hurt", true, 0.7, 0.1)
		if music != null:
			music.leave()
			music = null

func on_event(ev: String) -> void:
	if ev == "hours":
		g.combat.sfx("spirit", _pos(), 3.0, 0.5)
		var k: Vector3 = g.player.global_position * Vector3(1, 0, 1) + Vector3(0, ground(), 0)
		var a0 := randf() * TAU
		for i in 9:
			_disc(k + Vector3(sin(a0 + TAU * i / 12.0), 0, cos(a0 + TAU * i / 12.0)) * 4.2, 1.25, 0.95 + 0.10 * i, 15.0)
		_disc(k, 1.9, 1.95, 20.0)
	elif ev == "o_on":
		var p := _feet() + face * 3.0
		g.combat.fx.ring(p + Vector3.UP * 0.06, 4.2, Color(GOLD, 0.8), 0.5)
		g.combat.fx.burst("ember", p + Vector3.UP * 0.4, Vector3.UP, 2.8)
		g.combat.sfx("slam", p, 2.0, 0.9)
		g.cam_shake = maxf(g.cam_shake, 0.35)

func _move(v: Vector3, delta: float) -> void:
	v += _fly
	_fly = _fly.move_toward(Vector3.ZERO, delta * 22.0)
	var o: Vector3 = (_feet() - mid()) * Vector3(1, 0, 1)
	if o.length() > reach() - 1.6:
		var inn := -o.normalized()
		v = v.slide(inn) if v.dot(inn) < 0.0 else v
		v += inn * 2.0
	super._move(v, delta)

func update(delta: float) -> void:
	if dead: return
	_tick_marks(delta)
	blind = maxf(0.0, blind - delta)
	if not doomed:
		var o: Vector3 = (g.player.global_position - mid()) * Vector3(1, 0, 1)
		if o.length() > reach() + 1.0 and not g.player_dead:
			g.push_vel -= o.normalized() * minf(60.0 * delta, 3.0)
	var busy := state in ["chase", "attack", "recover", "flinch"]
	if shape == "king" and phase == 1 and (gift != "" or busy): _tick_gift(delta)
	if shape == "voice" and busy:
		_tick_voice(delta)
	if shape == "man" and phase == 3 and state != "roar":
		_tick_man(delta)
	super.update(delta)

## True, all of it. And a moment after it is said there is a blade there.
func _tick_voice(delta: float) -> void:
	say_t -= delta
	if say_t <= 0.0 and state == "chase":
		say_t = randf_range(9.0, 12.0)
		var e: Array = ADVICE[adv_i % ADVICE.size()]
		adv_i += 1
		_say_("VOICE", e[0])
		for x in attacks():
			if x["id"] == e[1]:
				cooldown = 0.55
				_next = x
	if not _next.is_empty() and cooldown <= 0.05 and state == "chase":
		var x := _next
		_next = {}
		if _to_kael().length() < float(x["max"]) + 2.0: start(x)
	up_t -= delta
	if up_t <= 0.0 and up_i < above.size():      # through the stone, once each
		up_t = 11.0
		_say_(above[up_i][0], above[up_i][1], 2.6)
		up_i += 1
		g.player_health = minf(g.player_max_health, g.player_health + 14.0)
		g.combat.duel.add(45.0)
		g.combat.fx.burst("ember", g.player.global_position, Vector3.UP, 0.8)
		if up_i == 1: _tell("up", "VOICE", "Don't listen to that.")
var _next := {}

func _tick_man(delta: float) -> void:
	man_t += delta
	if doomed: return
	if man_t > 2.5 and GameState.has_flag("lore.d_name") and _to_kael().length() < 4.5:
		if not told.has("press"):
			told["press"] = true
			g.show_toast("[F]  Say his name", GOLD, 12.0)
		if Input.is_key_pressed(KEY_F):
			named = true
			GameState.set_flag("king.named")
			_say_("KAEL", "Osric.", 2.4)
			_sit()
	elif man_t > 24.0 and not told.has("wait"):
		told["wait"] = true
		_say_("HOLLOW KING", "I can wait. I'm good at it.")

func tick_state(delta: float) -> bool:
	if state == "roar" and phase == 2 and not told.has("coat") and t > 0.4:
		told["coat"] = true
		_change("HOLLOW KING", "")
	if state == "roar" and phase == 3 and not told.has("crown") and t > 0.7:
		told["crown"] = true
		_change("", "")
		g.combat.fx.burst("dust", _pos() + Vector3.UP, Vector3.UP, 2.0)
	if state == "still":
		_move(Vector3.ZERO, delta)
		_turn(1.2, delta)
		_kneel_scene()
		return true
	return false

## One of him steps out of another.
func _change(_who: String, _line: String) -> void:
	var at := _feet()
	for i in 6:
		g.combat.fx.burst("plate" if i % 2 and shape == "voice" else "dust", at + Vector3(0, 0.5 + 0.45 * i, 0), face + Vector3.UP * 0.6, 2.6)
	g.combat.sfx("hit_metal_heavy", at, 4.0, 0.6)
	if not ResourceLoader.exists(model_path()): return
	_drop_trail()
	_unmark()
	if loose != null:
		loose.queue_free()
		loose = null
	sword = null
	var old := model
	model = (load(ModelSwap.path_for(model_path().get_file().get_basename(), model_path())) as PackedScene).instantiate() as Node3D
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
	if feel: _install_feel()
	_cut_sword()
	if shape == "voice" and model_path().ends_with("_v4.glb"):
		preload("res://scripts/combat/crown_fire.gd").on(model, 3.06)
	_play("Roar" if shape != "man" else "Hurt", true)
	ap.seek(minf(t, _clip_len("Roar") - 0.2), true)

func changed() -> bool: return told.has("crown")
func last_stand(_message: String) -> bool:
	if not_yet(): return true      # he is not put down before he has taken it off
	if not doomed: _sit()
	return true

## He sits down on the floor. It is the player who has to do the last of it.
func _sit() -> void:
	g.drop_toast("[F]  Say his name")
	doomed = true
	_stop_attack()
	_unmark()
	_clear_marks()
	g.enemy_health = maxf(1.0, g.enemy_health)
	g.combat.duel.broken_t = 0.0
	g.combat.lock_target = null
	g.player_iframes = 9999.0
	state = "still"
	t = 0.0
	_play("ToKnees" if has_clip("ToKnees") and has_clip("FxKneel") else "OneKnee", true, 0.9, 0.3)
	var o := _feet()
	var f := face
	g.combat.giant.shot(4.6, func(x: float): return o + f * lerpf(3.4, 2.7, x) + f.cross(Vector3.UP) * lerpf(1.5, 1.1, x) + Vector3.UP * lerpf(1.5, 1.0, x), func(x: float): return o + Vector3.UP * lerpf(1.4, 0.7, x), {"fov": 42.0, "in": 0.5, "out": 0.6})

func _kneel_scene() -> void:
	if ap != null and ap.current_animation == "ToKnees" and ap.current_animation_position > _clip_len("ToKnees") * 0.50:
		_play("FxKneel", true, 0.7, 0.5)      # on his knees, not on his face
	elif ap != null and ap.current_animation == "OneKnee" and ap.current_animation_position > _clip_len("OneKnee") * 0.30:
		ap.pause()
	if named:
		if t > 2.4 and _once("n1"): _say_("HOLLOW KING", "...Yes. I think that's right.", 3.0)
		if t > 5.8 and _once("n2"): _say_("HOLLOW KING", "I was so tired of watching, you see.", 3.4)
	elif t > 2.4 and _once("n1"): _say_("HOLLOW KING", "Go on. I'd do it for you.", 3.0)
	var wait := 8.4 if named else 4.6
	if t > wait and _once("ask"): g.show_toast("[F]  End it", GOLD, 30.0)
	if t > wait and Input.is_key_pressed(KEY_F) and not ending:
		ending = true
		_last()

func _last() -> void:
	g.drop_toast("[F]  End it")
	var o := _feet()
	var f := face
	g.combat.sfx("hit_flesh", _pos(), 0.0, 0.7)
	g.combat.slow_motion(0.6, 0.25)
	if g.kael_model != null and g.kael_model.has_method("play_gesture"): g.kael_model.play_gesture("Interact")
	if named: _say_("", "He moves the point himself, to the right place. His hand is over yours.", 4.0)
	g.combat.giant.shot(3.6, func(x: float): return o + f * 1.9 + f.cross(Vector3.UP) * lerpf(1.3, 1.1, x) + Vector3.UP * lerpf(1.4, 1.25, x), func(_x: float): return o + Vector3.UP * 1.02 + f * 0.2, {"fov": 38.0, "in": 0.3, "out": 0.6})
	g.get_tree().create_timer(3.4).timeout.connect(_over)

func _over() -> void:
	if g.boss_ctl != self: return
	g.combat.fx.burst("ember", _pos(), Vector3.UP, 2.4)
	g.player_iframes = 2.0
	g.grant_xp(int(g.encounters[g.current_encounter].get("xp", 0)), "The Hollow King")
	g._end_encounter(true)
	if room != null and is_instance_valid(room): room.refresh()
	g._sync_stats_to_state()
	g.save_now("")

func free_fx() -> void:
	super.free_fx()
	marks.clear()
	g.player_iframes = minf(g.player_iframes, 2.0)
	for m in [loose, card, key]:
		if is_instance_valid(m): m.queue_free()
