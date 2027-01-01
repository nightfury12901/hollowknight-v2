extends "res://scripts/combat/boss_scene.gd"
## Aera, on the lake (docs/story/CHAPTER_6, Scene 9). She has the school Kael has, and she has it better: she taught him. She turns what he
## does most, and she cannot be beaten and does not mean to win. It ends when he has lasted, or when he is nearly down, or, best, when he
## stops: he puts the sword away [F], or simply does not use it, and she stops too, at once. There is no way to lose this.
## The voice shouts advice all through it, and all of it is bad.

const Lent := preload("res://scripts/combat/lent_moves.gd")
const DX := ["DxIdle", "DxWalk", "DxBack", "DxRun", "DxS1", "DxS2", "DxCut", "DxRise", "DxChain", "DxLong", "DxStep", "DxLeap", "DxHitB", "DxReel", "DxTurnKick"]
const LASTS := 95.0
const ADVICE := ["Now. Her left side. Now!", "She's tired. Look at her. Finish it.", "Drop your guard, she'll come in close.", "She isn't who you think she is.", "Harder. She can't hold a heavy one.", "Leave the parry. Trust me. Just step in.", "One of you has to, Kael."]

var schooled := false
var clock := 0.0
var quiet_t := 0.0
var struck_him := 0
var struck_her := 0
var turned := 0
var did := {}
var over := false
var how := ""
var say_t := 9.0
var said := 0
var asked := false

func model_path() -> String: return "res://assets/characters/cast/aera_armed.glb"
func model_scale() -> float: return 1.0
func radius() -> float: return 0.45
func voice() -> String: return "oath"
func heft() -> float: return 0.85
func butt() -> float: return 0.12
func trail_color() -> Color: return Color(0.85, 0.92, 1.0, 0.45)
func weapon_hand() -> String: return "hand_r"
func flesh() -> Array:
	return [["thigh.L", "shin.L", 0.12], ["thigh.R", "shin.R", 0.12], ["shin.L", "foot.L", 0.09], ["shin.R", "foot.R", 0.09], ["hips", "chest", 0.19], ["chest", "neck", 0.20], ["neck", "head", 0.13],
		["upper_arm.L", "forearm.L", 0.08], ["forearm.L", "hand.L", 0.07], ["upper_arm.R", "forearm.R", 0.08], ["forearm.R", "hand.R", 0.07]]
func loops() -> Array: return ["DxIdle", "DxWalk", "DxBack", "DxRun", "DxS1", "DxS2"]
func gaits() -> Dictionary:
	return {"idle": ["DxIdle", 0.0], "walk": ["DxWalk", 1.46], "back": ["DxBack", 1.1], "run": ["DxRun", 3.97], "left": ["DxS2", 1.06], "right": ["DxS1", 1.19]} if schooled else super.gaits()
func walk_speed() -> float: return 2.4
func run_speed() -> float: return 5.2 if schooled else 0.0
func run_from() -> float: return 4.4
func near() -> float: return 2.6
func circles() -> bool: return schooled
func hold_chance() -> float: return 0.34
func phase_at() -> Array: return []
func death_clip() -> String: return "Death"
func throws_kael() -> bool: return false
func flinch_clip(kind: String) -> String:
	return super.flinch_clip(kind) if not schooled else "" if kind == "light" else "DxHitB" if kind == "heavy" else "DxReel"
func finishable() -> bool: return false

func lend_moves() -> void:
	schooled = borrow("duelist.glb", DX)
	for lib in ap.get_animation_library_list():
		var l: AnimationLibrary = ap.get_animation_library(lib)
		if l.has_animation("Block") and not has_clip("Roar"):
			l.add_animation("Roar", (l.get_animation("Block") as Animation).duplicate())

func events() -> Dictionary:
	if not schooled:
		return {"Attack1": [[0.45, "a_on"], [0.62, "a_off"]], "Attack2": [[0.80, "b_on"], [1.0, "b_off"]]}
	return {"DxCut": [[0.52, "k_on"], [0.68, "k_off"]], "DxRise": [[0.72, "e_on"], [0.88, "e_off"]],
		"DxChain": [[0.58, "c1_on"], [0.76, "c1_off"], [1.15, "c2_on"], [1.32, "c2_off"], [2.32, "c3_on"], [2.52, "c3_off"]],
		"DxStep": [[0.52, "p1_on"], [0.70, "p1_off"]], "DxLong": [[0.68, "l_on"], [0.86, "l_off"]]}

func attacks() -> Array:
	if not schooled:
		return [{"id": "cut", "clip": "Attack1", "min": 0.0, "max": 3.4, "weight": 1.2, "cool": 0.6, "step": 1.6, "turn": 3.0, "strikes": [{"on": "a_on", "off": "a_off", "zone": [-0.3, 2.8, 1.5], "dmg": 9.0}]},
			{"id": "long", "clip": "Attack2", "min": 0.0, "max": 3.8, "weight": 1.0, "cool": 0.8, "step": 1.8, "turn": 2.6, "strikes": [{"on": "b_on", "off": "b_off", "zone": [-0.3, 3.0, 1.3], "dmg": 13.0, "heavy": true}]}]
	return [
		{"id": "cut", "clip": "DxCut", "min": 0.0, "max": 3.1, "weight": 1.2, "cool": 0.35, "speed": 1.25, "step": 1.5, "turn": 3.8, "strikes": [{"on": "k_on", "off": "k_off", "zone": [-0.3, 2.7, 1.5], "dmg": 8.0}]},
		{"id": "rise", "clip": "DxRise", "min": 0.0, "max": 3.1, "weight": 1.0, "cool": 0.4, "speed": 1.35, "step": 1.5, "turn": 3.4, "strikes": [{"on": "e_on", "off": "e_off", "zone": [-0.3, 2.8, 1.3], "dmg": 9.0}]},
		{"id": "step", "clip": "DxStep", "min": 2.2, "max": 5.4, "weight": 1.5, "cool": 0.35, "speed": 1.2, "step": 5.2, "turn": 3.6, "strikes": [{"on": "p1_on", "off": "p1_off", "zone": [-0.3, 2.8, 1.4], "dmg": 9.0}]},
		{"id": "long", "clip": "DxLong", "min": 1.5, "max": 5.0, "weight": 1.0, "cool": 0.6, "cd": 2.5, "speed": 1.05, "step": 3.4, "turn": 2.8, "strikes": [{"on": "l_on", "off": "l_off", "zone": [-0.3, 3.1, 1.0], "dmg": 13.0, "heavy": true}]},
		{"id": "chain", "clip": "DxChain", "min": 0.0, "max": 3.4, "weight": 0.9, "cool": 0.9, "cd": 7.0, "speed": 1.28, "step": 1.6, "turn": 3.2,
			"strikes": [{"on": "c1_on", "off": "c1_off", "zone": [-0.3, 2.7, 1.6], "dmg": 7.0}, {"on": "c2_on", "off": "c2_off", "zone": [-0.3, 2.7, 1.6], "dmg": 7.0}, {"on": "c3_on", "off": "c3_off", "zone": [-0.3, 2.9, 1.3], "dmg": 12.0, "heavy": true}]},
	]

func setup(game, visual: Node3D) -> bool:
	if not super.setup(game, visual) or ap == null:
		return false
	g.combat.giant.g = g
	_cut_sword()
	face = Vector3(0, 0, -1) if _to_kael().length() < 0.5 else _to_kael().normalized()
	if g.get("subs") != null:
		g.subs.now("AERA", "You always hold it too tight.", 2.8)
	return true

func damage_scale() -> float: return 0.0 if over else 0.25
func break_stance(_secs: float) -> bool: return false

## She turns what he does most. The more of it he does, the surer.
func on_strike(info: Dictionary) -> void:
	quiet_t = 0.0
	struck_her += 1
	var kind := String(g.combat.atk).left(1)
	did[kind] = int(did.get(kind, 0)) + 1
	var most := 0
	for q in did: most = maxi(most, int(did[q]))
	if state in ["chase", "recover"] and int(did[kind]) == most and struck_her > 2 and randf() < 0.55:
		turned += 1
		g.combat.sfx("parry", _pos(), 0.0, 1.15)
		g.combat.fx.burst("spark", info.get("pos", _pos()), _to_kael().normalized(), 1.4)
		_play("Block", true, 1.6, 0.05)
		g.push_vel += _to_kael().normalized() * 4.0
		cooldown = 0.12
	super.on_strike(info)

func last_stand(_m: String) -> bool:
	g.enemy_health = maxf(g.enemy_health, float(g.enemy_max_health) * 0.3)
	return true

func report() -> String: return "ended by %s after %.0f s; turned %d of %d" % [how, clock, turned, struck_her]
func lure(_k: Vector3) -> Vector3: return Vector3.INF
func lure_act() -> bool: return false

func update(delta: float) -> void:
	if over:
		return
	rules(delta)
	if not over:
		super.update(delta)

func rules(delta: float) -> void:
	clock += delta
	var c = g.combat
	quiet_t = 0.0 if c.atk != "" or c.guard else quiet_t + delta
	if g.enemy_health < float(g.enemy_max_health) * 0.35:
		g.enemy_health = float(g.enemy_max_health) * 0.35
	say_t -= delta
	if say_t <= 0.0 and said < ADVICE.size():
		say_t = randf_range(8.5, 11.0)
		if g.get("subs") != null:
			g.subs.now("VOICE", ADVICE[said], 2.6)
		said += 1
	if clock > 12.0 and not asked:
		asked = true
		g.show_toast("[F]  Put the sword away", Color("#cfe4f4"), 7.0)
	if g.player_health < 28.0:
		g.player_health = maxf(g.player_health, 12.0)
		finish_("falling")
	elif clock > 5.0 and Input.is_key_pressed(KEY_F):
		finish_("putting it away")
	elif quiet_t > 6.5 and clock > 9.0:
		finish_("not fighting")
	elif clock > LASTS:
		finish_("lasting")

func finish_(what: String) -> void:
	over = true
	how = what
	_stop_attack()
	_unmark()
	g.combat.lock_target = null
	g.combat.duel.broken_t = 0.0
	g.player_iframes = 4.0
	_play("DxIdle" if schooled else "Idle", true, 1.0, 0.3)
	print("AERA ", report())
	GameState.set_flag("aera.duel_done")
	GameState.set_flag("aera.duel_" + ("spared" if what in ["putting it away", "not fighting"] else "fought"))
	g._end_encounter(true)
	if g.story != null:
		g.story.after(0.5, func(): g.story.scene("her_name", func(): _after()))
	else:
		_after()

func _after() -> void:
	GameState.set_flag("powers.taken")
	Quests.evaluate()
	g._sync_stats_to_state()
	g.save_now("")

func free_fx() -> void:
	super.free_fx()
	for m in [loose, card, key]:
		if is_instance_valid(m):
			m.queue_free()
