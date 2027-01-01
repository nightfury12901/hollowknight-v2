extends RefCounted
## Teaches what Kael can do, one small card at a time on the left of the picture: each comes the first time it can be used,
## and goes when it has been done (or after a while, to come back once more in a later fight). Drawn by hud.gd.
## Settings: "Teach abilities as they come". All of it is also listed in the pause menu, under Controls.

const Settings := preload("res://scripts/ui/user_settings.gd")
const GOLD := Color("#dcb566")
const IVORY := Color("#efe4cd")
const STAY := 11.0

var g
var on := {}                 # the lesson that is up
var t := 0.0
var done_t := -1.0
var gap := 3.0               # quiet between two cards
var fight_t := 0.0
var _down := {}
var _tries := {}
var _parries := 0
var _poll := 0.0
var list: Array = []

## [id, caps, name, what it does, keys that do it, when]
func setup(game) -> void:
	g = game
	var c := func(): return g.combat
	var foe := func(): return fight_t > 0.5
	var press := func(red: bool): return not g.has_meta("press") or not g.get_meta("press").on() and fight_t > 3.0 or g.get_meta("press").shown != "" and not g.get_meta("press").still and g.get_meta("press").red == red
	var art := func(id: String): return c.call().has_tech(id) and float(c.call().arts.umbra) >= float(c.call().Arts.ARTS[id]["cost"])
	var spell := func(id: String, after: float): return fight_t > after and g._skill_unlocked(id) and float(g.cd.get(id, 0.0)) <= 0.0
	var power := func(id: String): return c.call().powers.has(id) and float(c.call().arts.umbra) >= float(c.call().powers.cost(id))
	list = [
		["draught", ["H"], "Ember Draught", "Drink to get your health back.", [KEY_H], func(): return g.player_health < g.player_max_health * 0.45 and GameState.item_count("consumable.ember_draught") > 0],
		["parry", ["Q"], "Parry", "Gold circle: press Q as the ring closes. Time it well and the foe is thrown open: strike.", [KEY_Q], func(): return foe.call() and press.call(false)],
		["dodge", ["C"], "Shadow Step", "Red circle: it cannot be blocked. C takes you through the dark to your foe's back. With a direction, you run that way.", [KEY_C], func(): return foe.call() and press.call(true)],
		["release", ["V"], "Hollow Release", "The fragment is awake. For a while every blow is stronger.", [KEY_V], func(): return foe.call() and c.call().severance >= 100.0 and c.call().has_tech("severance")],
		["strike", ["LMB", "RMB"], "Strike", "Light blows chain. Heavy blows break a guard.", [-1, -2], foe],
		["lock", ["MMB"], "Lock on", "Keep one foe in view. The wheel changes which.", [-3], func(): return fight_t > 4.0 and c.call().lock_target == null],
		["ember", ["Q", "R"], "Ember Edge", "Sets Varynth alight. It burns foes, and roots and wax.", [KEY_Q, KEY_R], func(): return power.call("ember")],
		["undertow", ["Q", "X"], "Undertow", "Pulls back the last three seconds, and the foes in them.", [KEY_Q, KEY_X], func(): return foe.call() and power.call("undertow")],
		["echo", ["Q", "Z"], "Echo", "Your last blow is struck again. Old places remember what they were.", [KEY_Q, KEY_Z], func(): return power.call("echo")],
		["sever", ["Q", "V"], "Sever", "Cuts what a foe has called up, and its footing with it.", [KEY_Q, KEY_V], func(): return foe.call() and power.call("sever")],
		["void_slash", ["Q", "LMB"], "Severing Wave", "Hold Q and strike: a wave of shadow that passes through foes.", [KEY_Q, -1], func(): return foe.call() and art.call("void_slash")],
		["burst", ["Q", "RMB"], "Shadow Burst", "Hold Q and strike heavy: everything close is thrown back.", [KEY_Q, -2], func(): return foe.call() and art.call("burst")],
		["grasp", ["Q", "E"], "Umbral Grasp", "A hand of shadow drags a foe to you.", [KEY_Q, KEY_E], func(): return foe.call() and art.call("grasp")],
		["charged", ["RMB"], "Sundering Leap", "Hold the heavy blow, then let go.", [-4], func(): return foe.call() and c.call().has_tech("charged")],
		["arcane", ["T"], "Arcane Missiles", "Strikes from far off, and finds its foe.", [KEY_T], func(): return spell.call("arcane", 6.0)],
		["boomerang", ["G"], "Sword Boomerang", "Varynth is thrown, and comes back.", [KEY_G], func(): return spell.call("boomerang", 6.0)],
		["blink", ["B"], "Blink Strike", "Crosses the ground to a foe and cuts on the way.", [KEY_B], func(): return spell.call("blink", 6.0)],
		["whirl", ["Y"], "Whirlwind", "For when they are on every side.", [KEY_Y], func(): return spell.call("whirl", 6.0)],
		["wave", ["R"], "Energy Wave", "A wave along the ground.", [KEY_R], func(): return spell.call("wave", 6.0)],
		["storm", ["E"], "Blade Storm", "Blades fall where you are looking.", [KEY_E], func(): return spell.call("storm", 6.0)],
		["gravity", ["X"], "Gravity Crush", "Draws foes together and crushes them.", [KEY_X], func(): return spell.call("gravity", 6.0)],
		["void", ["Z"], "Void Orb", "A slow orb that eats what it touches.", [KEY_Z], func(): return spell.call("void", 6.0)],
		["taught", ["Esc"], "That is all of it", "Parry the gold, step from the red, strike when they stand open. Every key is listed under Esc, Controls. From here on, nobody slows down for you.", [KEY_ESCAPE], func(): return GameState.has_flag("boss.sentinel.defeated") and not GameState.has_flag("boss.gatebreaker.defeated") and not g.hud.in_fight()],
		["skills", ["K"], "Skills", "You have a point to spend. Skills give Kael new moves.", [KEY_K], func(): return not g.hud.in_fight() and preload("res://scripts/combat/skills.gd").points(g.level) > 0],
		["map", ["M"], "Map", "Where you are, and the waystones you can travel between.", [KEY_M], func(): return not g.hud.in_fight() and g.hud.hints_t <= 0.0 and not GameState.checkpoint.is_empty() and String(GameState.checkpoint.get("label", "")) != "The Broken Approach"],
		["journal", ["J"], "Journal", "What you are doing, whom you have met, and clues.", [KEY_J], func(): return GameState.has_flag("lesson.map") and not g.hud.in_fight()],
	]

func _held(k: int) -> bool:
	match k:
		-1: return Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
		-2: return Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT)
		-3: return Input.is_mouse_button_pressed(MOUSE_BUTTON_MIDDLE)
		-4: return g.combat.charging
	return Input.is_key_pressed(k)

## Strike asks for either button; the others for all of their keys together.
func _did(l: Array) -> bool:
	if l[0] == "strike":
		return _held(-1) or _held(-2)
	if l[0] == "parry" and String(g.current_encounter) == "sentinel":      # here it has to be a parry, not only the key
		return int(g.combat.stats["parries"]) > _parries
	return (l[4] as Array).all(func(k): return _held(k))

func quiet() -> bool:
	return g.combat == null or g.combat_locked or g.motion_lock or g.player_dead or g.ui_open() or g.is_paused or g.combat.paired.on or g.has_meta("as_aera") or g.combat.atk.begins_with("exec")

func tick(delta: float) -> void:
	if g.combat == null or not bool(Settings.get_("lessons")):
		on = {}
		return
	if quiet():
		return
	fight_t = fight_t + delta if g.hud.in_fight() else 0.0
	if not on.is_empty():
		t += delta
		if done_t >= 0.0:
			done_t += delta
			if done_t > 1.1:
				_close(true)
		elif t > 0.5 and _did(on["l"]):
			done_t = 0.0
		elif t > STAY:
			_close(false)
		return
	gap -= delta
	_poll -= delta
	if gap > 0.0 or _poll > 0.0:
		return
	_poll = 0.1
	for l in list:
		if not GameState.has_flag("lesson." + String(l[0])) and (l[5] as Callable).call():
			on = {"l": l}
			_parries = int(g.combat.stats["parries"])
			t = 0.0
			done_t = -1.0
			return

func _close(was_done: bool) -> void:
	var id := String(on["l"][0])
	_tries[id] = int(_tries.get(id, 0)) + 1
	if was_done or int(_tries[id]) >= 2:
		GameState.set_flag("lesson." + id)
	on = {}
	gap = 5.0 if was_done else 12.0

func draw(h: Control, vs: Vector2, ui: float) -> void:
	if on.is_empty() or quiet():
		return
	var l: Array = on["l"]
	var a := clampf(t / 0.3, 0.0, 1.0) * (1.0 - clampf((done_t - 0.7) / 0.4, 0.0, 1.0) if done_t >= 0.0 else clampf((STAY - t) / 0.5, 0.0, 1.0))
	var f: Font = h.font()
	var body := int(14 * ui)
	var wide := 270.0 * ui
	var tall := f.get_multiline_string_size(l[3], HORIZONTAL_ALIGNMENT_LEFT, wide, body).y
	var p := Vector2(30.0 * ui - (1.0 - clampf(t / 0.3, 0.0, 1.0)) * 24.0 * ui, vs.y * 0.40)
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.035, 0.03, 0.04, 0.74 * a)
	box.border_color = Color(GOLD if done_t < 0.0 else Color("#9fe0a0"), 0.85 * a)
	box.border_width_left = maxi(2, int(3 * ui))
	box.set_corner_radius_all(int(3 * ui))
	h.draw_style_box(box, Rect2(p, Vector2(wide + 32.0 * ui, tall + 50.0 * ui)))
	var x := p + Vector2(16.0 * ui, 11.0 * ui)
	for i in (l[1] as Array).size():
		if i > 0 and l[0] != "strike":
			x.x += h.text(x + Vector2(1.0 * ui, 16.0 * ui), "+", 14.0 * ui, Color(IVORY, a)) + 5.0 * ui
		x.x += h._keycap(x, String(l[1][i]), ui, a) + 4.0 * ui
	h.text(x + Vector2(7.0 * ui, 17.0 * ui), String(l[2]), 17.0 * ui, Color(GOLD if done_t < 0.0 else Color("#bff0bf"), a))
	h.draw_multiline_string(f, p + Vector2(16.0 * ui, 38.0 * ui + f.get_ascent(body)), l[3], HORIZONTAL_ALIGNMENT_LEFT, wide, body, -1, Color(IVORY, 0.95 * a))
