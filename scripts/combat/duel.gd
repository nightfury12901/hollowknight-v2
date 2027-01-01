extends RefCounted
## Stance in the single-enemy fights (bosses, Ilyra, the older Vareth foes). Squad foes carry their
## own poise (foe.gd); this is the same idea for whatever sits in the game's one enemy slot.
##   Parries, blows, perfect dodges and stepping through a red attack wear a boss's stance down; it
##   comes back when Kael lets it breathe, slowly once the boss is badly hurt. Broken, it kneels for a
##   moment and [F] lands a finishing blow: a deep wound, never a skipped fight.
## A boss joins in by having break_stance(seconds) -> bool on its controller (false = not now).

const STANCE := {"sentinel": 150.0, "monarch": 150.0, "gatebreaker": 170.0, "warden": 330.0, "ilyra": 210.0, "oathbroken": 200.0, "tyrant": 230.0, "sovereign": 230.0, "memory_warden": 240.0, "hollow_king": 250.0, "first_kael": 260.0, "aera": 9999.0, "shade": 60.0,
	"root_husk": 95.0, "poacher": 60.0, "briar_stag": 100.0, "spore_moth": 0.0}
const PARRY := 26.0
const PARRY_HEAVY := 40.0
const DODGE := 7.0
const CROSS := 28.0
const BREAK_TIME := 3.0

var g
var c                       # kael_combat.gd
var worn := 0.0             # 0 .. most(); full = broken
var broken_t := 0.0
var exec_t := -1.0          # counts down to the finishing blow
var quiet := 9.0            # seconds since it was last worn down
var breaks := 0
var rest_t := 0.0           # just after a finishing blow nothing wears it down
var enc := ""

func setup(combat) -> void:
	c = combat
	g = combat.g

func kind() -> String:
	return String(g.encounters[g.current_encounter]["kind"]) if not g.current_encounter.is_empty() else ""

func most() -> float:
	return float(STANCE.get(kind(), 90.0))

func live() -> bool:
	return not g.enemy_dead and is_instance_valid(g.enemy) and not g.current_encounter.is_empty() and most() > 0.0

func controller():
	if g.boss_ctl != null:
		return g.boss_ctl
	if g.monarch != null:
		return g.monarch
	if g.current_encounter == "sentinel" and g.sentinel_boss != null:
		return g.sentinel_boss
	return g.vfoe

func add(amount: float) -> void:
	if not live() or broken_t > 0.0 or amount <= 0.0 or rest_t > 0.0:
		return
	quiet = 0.0
	worn = minf(most(), worn + amount)
	if worn >= most():
		_break()

func _break() -> void:
	var ctl = controller()
	if ctl != null and ctl.has_method("break_stance"):
		if not ctl.break_stance(open_for()):
			worn = most() * 0.92      # it cannot fall now (mid-leap, a cinematic): the next blow will do it
			return
	else:
		g.enemy_stun = maxf(g.enemy_stun, BREAK_TIME)
	worn = most()
	broken_t = open_for()
	breaks += 1
	var p: Vector3 = g.enemy.global_position
	if c.Feel.on(g):      # his body says it (sentinel_boss.gd break_stance)
		c.weigh("stagger")
		c.slow_motion(0.5, 0.35)
		return
	c.fx.star(p + Vector3.UP * 1.0, Color(1.0, 0.85, 0.5), 2.6, 0.5, g.enemy)
	c.fx.ring(p + Vector3.DOWN * 1.1, 3.2, Color(1.0, 0.8, 0.5, 0.8), 0.4)
	c.sfx("parry", p, 2.0, 0.55)
	c.slow_motion(0.5, 0.35)
	c.focus(p, Color(0.1, 0.06, 0.02), 0.7, 0.7)
	g._show_message("STANCE BROKEN")

func open_for() -> float: return c.Feel.STAGGER if c.Feel.on(g) else BREAK_TIME

func executable() -> bool:
	var ctl = controller()
	return broken_t > 0.1 and exec_t < 0.0 and not c.finisher.on() and not c.paired.on and not (ctl != null and ctl.has_method("finishing") and ctl.finishing())

func begin_execution(at: float) -> void:
	exec_t = at
	broken_t = maxf(broken_t, at + 0.7)

func tick(delta: float) -> void:
	if enc != g.current_encounter:
		enc = g.current_encounter
		worn = 0.0
		broken_t = 0.0
		exec_t = -1.0
	if not live():
		return
	quiet += delta
	rest_t = maxf(0.0, rest_t - delta)
	if exec_t >= 0.0:
		exec_t -= delta
		if exec_t <= 0.0:
			exec_t = -1.0
			_finishing_blow()
			return
	if broken_t > 0.0:
		broken_t -= delta
		if broken_t <= 0.0:
			worn = 0.0
	elif quiet > 2.5:
		worn = maxf(0.0, worn - delta * lerpf(3.0, 11.0, clampf(float(g.enemy_health) / maxf(1.0, float(g.enemy_max_health)), 0.0, 1.0)))

func _finishing_blow() -> void:
	var p: Vector3 = g.enemy.global_position
	var mx := float(g.enemy_max_health)
	var dmg := maxf(70.0, mx * (0.09 if mx > 400.0 else 0.45)) / maxf(1.0, float(g.damage_mult))
	var mat := String(c._legacy.material())
	if not c.finisher.bare:
		c.fx.slash_flare(p + Vector3.UP * 0.6, 70.0, 2.2, Color(1.0, 0.85, 0.55))
		c.fx.burst(mat, p + Vector3.UP * 0.6, Vector3.UP, 2.6)
		c.fx.ring(p + Vector3.DOWN * 1.1, 3.4, Color(1.0, 0.75, 0.45, 0.9), 0.45)
		c.fx.flash(p + Vector3.UP, Color("#ffd9a0"), 5.0, 8.0)
	if c.Feel.on(g):
		c.weigh("finisher")
	else:
		c.sfx("slam", p, 2.0, 0.8)
		c.cam_kick += Vector3.DOWN * 0.16
		c.hitstop(0.16)
	broken_t = 0.0        # one finishing blow for each stance broken
	worn = 0.0
	rest_t = 2.0
	g._damage_enemy(dmg, "FINISHING BLOW")
	if live() and g.boss_ctl != null and g.boss_ctl.has_method("thrown"):
		var away: Vector3 = (p - g.player.global_position) * Vector3(1, 0, 1)
		g.boss_ctl.thrown(away.normalized(), 1.0)
