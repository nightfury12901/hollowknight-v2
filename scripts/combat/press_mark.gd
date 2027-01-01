extends RefCounted
## The circle that says which key answers the blow that is coming, and when: gold with Q (parry), red with C (dodge).
## Whoever is about to strike asks for it each tick (ask); the nearest blow in time is the one that is shown. A ring closes
## on the circle and meets it when the key should go down. Settings: "Show the key for each blow". `--old-tells` leaves it out.

const Feel := preload("res://scripts/combat/feel.gd")
const AHEAD := 0.95            # seconds before the blow that it appears
const NOW := 0.27              # the key goes down from here on (the parry window is 0.28 s)
var g
var asks := {}                 # who -> [frame, seconds left, red, still]
var shown := ""
var left := 9.0
var red := false
var still := false
var seen := 0.0                # fades in and out
var pop := 1.0                 # 0..1: it was answered, the ring opens
var pop_col := Color.WHITE
var _parries := -1
var _dodges := -1
var log := {"parry": 0, "dodge": 0}      # how many were shown (tests)

static func on() -> bool:
	return bool(preload("res://scripts/ui/user_settings.gd").get_("press_marks")) and not OS.get_cmdline_user_args().has("--old-tells")

func ask(who: String, secs: float, is_red: bool, stand := false) -> void:
	if secs < AHEAD and secs > -0.12:
		asks[who] = [Engine.get_physics_frames(), secs, is_red, stand]

func tick(delta: float) -> void:
	var c = g.combat
	var f := Engine.get_physics_frames()
	var best := ""
	var b = g.boss_ctl
	if b != null and b.has_method("threats"):      # blades in the air, and a bell that only strikes whoever moves
		for q in b.threats():
			ask("boss_" + String(q["id"]), float(q["lead"]), bool(q.get("red", false)), bool(q.get("still", false)))
	for k in asks.keys():
		if f - int(asks[k][0]) > 2:
			asks.erase(k)
		elif best == "" or float(asks[k][1]) < float(asks[best][1]):
			best = k
	if g.motion_lock or g.player_dead or c.paired.on or g.ui_open() or c.atk.begins_with("exec") or g.has_meta("as_aera"):
		best = ""
	if best != "":
		if shown != best:
			log["dodge" if bool(asks[best][2]) else "parry"] += 1
		left = float(asks[best][1])
		red = bool(asks[best][2])
		still = bool(asks[best][3])
	shown = best
	seen = move_toward(seen, 1.0 if best != "" else 0.0, delta * (9.0 if best != "" else 6.0))
	pop = minf(1.0, pop + delta * 3.2)
	var p := int(c.stats["parries"])
	var d := int(c.stats["perfect_dodges"])
	if _parries >= 0 and p > _parries or _dodges >= 0 and d > _dodges:
		pop = 0.0
		pop_col = Feel.PARRY_COL if p > _parries else Color(0.72, 0.55, 1.0)
	_parries = p
	_dodges = d

func draw(ci: Control, font: Font, p: Vector2, ui: float) -> void:
	if pop < 1.0:
		var pr := lerpf(22.0, 62.0, 1.0 - pow(1.0 - pop, 3.0)) * ui
		ci.draw_arc(p, pr, 0.0, TAU, 48, Color(pop_col, 0.9 * (1.0 - pop)), lerpf(5.0, 1.0, pop) * ui, true)
	if seen <= 0.02:
		return
	var col := Color(0.62, 0.85, 1.0) if still else Color(1.0, 0.25, 0.13) if red else Color(1.0, 0.76, 0.28)
	var r := 22.0 * ui
	var now := shown != "" and left < NOW
	if now:
		r *= 1.12
	ci.draw_circle(p, r + 3.0 * ui, Color(0.02, 0.015, 0.02, 0.55 * seen))
	ci.draw_circle(p, r, Color(col, 0.95 * seen) if now else Color(0.05, 0.04, 0.05, 0.86 * seen))
	ci.draw_arc(p, r, 0.0, TAU, 48, Color(col, seen), 3.0 * ui, true)
	if not now and shown != "":
		var k := clampf((left - NOW) / (AHEAD - NOW), 0.0, 1.0)
		ci.draw_arc(p, r * lerpf(1.0, 2.5, k), 0.0, TAU, 56, Color(col, seen * lerpf(0.95, 0.25, k)), 2.4 * ui, true)
	var key := "II" if still else "C" if red else "Q"
	var n := int(26 * ui)
	var w := font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, n).x
	ci.draw_string(font, p + Vector2(-w * 0.5, 9.0 * ui), key, HORIZONTAL_ALIGNMENT_LEFT, -1, n, Color(0.06, 0.03, 0.02, seen) if now else Color(1.0, 0.96, 0.88, seen))
	var word := "STAND STILL" if still else "DODGE" if red else "PARRY"
	var wn := int(13 * ui)
	var ww := font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, wn).x
	var at := p + Vector2(-ww * 0.5, r + 17.0 * ui)
	ci.draw_string_outline(font, at, word, HORIZONTAL_ALIGNMENT_LEFT, -1, wn, maxi(4, wn / 3), Color(0.03, 0.02, 0.04, 0.9 * seen))
	ci.draw_string(font, at, word, HORIZONTAL_ALIGNMENT_LEFT, -1, wn, Color(col.lerp(Color.WHITE, 0.35), seen))
