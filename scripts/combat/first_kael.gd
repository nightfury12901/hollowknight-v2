extends "res://scripts/combat/aera_duel.gd"
## The first Kael, on the island. Every move this Kael has, and ten more years of them. Nobody is going to die: whoever is nearly down, it stops.

const CHEER := ["Ha! There it is.", "Better. Again.", "That's mine. She gave you that one, too?", "Don't look at my hand, look at me.", "Oh, that was good. That was *good.*", "Slow. My boots are quicker than that.", "I've missed this."]
const RIM := 11.6
func model_path() -> String: return "res://assets/characters/cast/first_kael_armed.glb"
func trail_color() -> Color: return Color(1.0, 0.72, 0.62, 0.45)
func walk_speed() -> float: return 3.0
func run_speed() -> float: return 6.6 if schooled else 0.0
func hold_chance() -> float: return 0.42
func damage_scale() -> float: return 0.0 if over else 1.0
func break_stance(secs: float) -> bool:
	if over or state == "stagger": return false
	_stop_attack()
	_unmark()
	state = "stagger"
	stagger_len = minf(secs, 2.4)
	t = 0.0
	_play("Stagger" if has_clip("Stagger") else "Hurt", true)
	return true

func setup(game, visual: Node3D) -> bool:
	var ok := super.setup(game, visual)
	if ok: speed_mul = 1.12
	if g.get("subs") != null: g.subs.now("FIRST KAEL", "Come on, then.", 2.0)
	return ok

func rules(delta: float) -> void:
	clock += delta
	# A bout on a small island: neither of them is let step off the edge of it.
	var mid: Vector3 = g.encounters[g.current_encounter]["center"] if g.encounters.has(g.current_encounter) else g.player.global_position
	for b in [g.player, g.enemy]:
		if not is_instance_valid(b): continue
		var out: Vector3 = (b.global_position - mid) * Vector3(1, 0, 1)
		if out.length() > RIM and out.length() < RIM + 4.0: b.global_position -= out.normalized() * (out.length() - RIM)
	say_t -= delta
	speed_mul = 1.12 + 0.10 * (1.0 - _hp())
	if say_t <= 0.0:
		say_t = randf_range(8.0, 12.0)
		if g.get("subs") != null: g.subs.now("FIRST KAEL", CHEER[said % CHEER.size()], 2.2)
		said += 1
	if g.player_health < 14.0 and not g.player_dead:
		g.player_health = maxf(g.player_health, 40.0)
		finish_("falling")
	elif float(g.enemy_health) <= float(g.enemy_max_health) * 0.04:
		finish_("winning")

func last_stand(_m: String) -> bool:
	g.enemy_health = maxf(1.0, g.enemy_health)
	if not over: finish_("winning")
	return true

func finish_(what: String) -> void:
	over = true
	how = what
	_stop_attack()
	_unmark()
	g.combat.lock_target = null
	g.combat.duel.broken_t = 0.0
	g.player_iframes = 3.0
	print("FIRST KAEL ", report())
	GameState.set_flag("island.bout", false)
	if what == "winning":
		GameState.set_flag("island.won")
		g.grant_xp(600, "The First Kael")
	elif g.get("subs") != null:
		g.subs.now("FIRST KAEL", "Up you get. Sit down a minute. Then again, if you like.", 4.0)
	g._end_encounter(false)
	if g.far != null: g.far.refresh_from_state()
	g.save_now("")
