extends Node
## The story, for the regions that are built (docs/story): what is said and where, the scenes, the sword's memories, the
## glimpses of the tall man, and the ledger. One chapter file for each region (chapter1.gd ..) says what; this says when.
##   talk()     lines for a quiet moment. They wait until there is one, and never speak over a fight.
##   scene()    a cutscene, once (cinematic.gd)
##   memory()   the sword remembers: the colour goes, shadows act, and the player walks among them
##   glimpse    he stands a way off, and when Kael comes near he does not
##   turn()     a boss's fight changes: its face, one line, and the fight again
##   died()     a line more in the ledger
## Off with --old-story, and off wherever cutscenes are off (the tests) unless --story asks for it.

const Subtitle := preload("res://scripts/ui/subtitle.gd")
const Actor := preload("res://scripts/story/actor.gd")
const VOICE := "VOICE"
const CHAPTERS := ["res://scripts/story/chapter1.gd", "res://scripts/story/chapter2.gd", "res://scripts/story/chapter3.gd", "res://scripts/story/chapter4.gd", "res://scripts/story/chapter5.gd", "res://scripts/story/chapter6.gd", "res://scripts/story/chapter7.gd", "res://scripts/story/chapter8.gd", "res://scripts/story/chapter9.gd"]

var g
var c                       # cinematic.gd
var chapters: Array = []
var _places: Array = []
var _glimpses: Array = []
var _talks: Array = []
var _wait := 0.0
var _tick := 0.0
var _fought := false
var _mem := {}
var _gl := {}
var _later: Array = []      # [seconds, Callable]
var _turn_t := 0.0
var props: Node3D

static func on(game) -> bool:
	var a := OS.get_cmdline_user_args()
	return not a.has("--old-story") and (a.has("--story") or game.cinematics_enabled())

func setup(game) -> void:
	g = game
	c = g.cinematic
	name = "Story"
	var s := Subtitle.new()
	s.name = "Subtitles"
	s.game = g
	g.add_child(s)
	g.subs = s
	props = Node3D.new()
	props.name = "StoryProps"
	g.world_root.add_child(props)
	for p in CHAPTERS:
		if ResourceLoader.exists(p):
			var ch = load(p).new()
			ch.s = self
			ch.g = g
			ch.c = c
			chapters.append(ch)
			_places.append_array(ch.places())
			_glimpses.append_array(ch.glimpses())
	GameState.flag_changed.connect(_on_flag)
	_furnish.call_deferred()

func _furnish() -> void:
	for ch in chapters:
		ch.furnish()

func _on_flag(id: String, value: Variant) -> void:
	if value is bool and not value:
		return
	for ch in chapters:
		ch.flag(id)

# --- What has happened ------------------------------------------------------------------------------
func did(id: String) -> bool: return GameState.has_flag("story." + id)
func mark(id: String) -> void: GameState.set_flag("story." + id)
func kael() -> Vector3: return g.player.global_position + Vector3.DOWN * 0.9
func ahead() -> Vector3: return -g.player.global_transform.basis.z

## The floor under a point (from a little above it), or the point itself.
func floor_(p: Vector3, up := 2.5, down := 14.0) -> Vector3:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * up, p + Vector3.DOWN * down, 1)
	q.exclude = [g.player.get_rid()]
	var h: Dictionary = g.player.get_world_3d().direct_space_state.intersect_ray(q)
	return h["position"] if not h.is_empty() else p

func quiet() -> bool:
	return not g.is_paused and not g.ui_open() and g.can_travel() and not c.active and _mem.is_empty() and not fighting()

func fighting() -> bool:
	return g.combat_dir != null and g.combat_dir.fighting(22.0) or not g.current_encounter.is_empty() and not g.enemy_dead

# --- Speech -------------------------------------------------------------------------------------------
## lines: [[who, words], ...]. `id` "" = may be said again. `now` = does not wait for quiet.
func talk(id: String, lines: Array, wait := 0.0, now := false) -> void:
	for ch in chapters:      # where the voice keeps quiet
		if ch.hushes(kael()):
			lines = lines.filter(func(l): return l[0] != VOICE)
	if lines.is_empty():
		return
	if id != "":
		if did(id):
			return
		mark(id)
	if now:
		for l in lines:
			g.subs.say(l[0], l[1], float(l[2]) if l.size() > 2 else 0.0)
		return
	_talks.append(lines)
	_wait = maxf(_wait, wait)

func after(secs: float, cb: Callable) -> void:
	_later.append([secs, cb])

## Lines the fights were built with that the story now tells another way. [] = say nothing.
const RECAST := {
	"THE SENTINEL:  \"None pass. The watch is kept.\"": [],
	"THE SENTINEL:  \"Draw, or turn back.\"": [],
	"Seven candles, for seven vows. He has kept none of them.": ["THE OATH-BROKEN: \"No further. Please.\""],
	"He has put the sword down. Let him go.  [F]": ["THE OATH-BROKEN: \"Let her rest.\"", "He has put the sword down.  [F]"],
	"He stops guarding himself. What he does now, he has done before.": [],
	"The Gate-Breaker lowers its head. It remembers what walls are for.": [],
	"The yard is coming down with it. Keep moving, and let the walls do the work.": ["Keep moving. Let the walls do the work."],
	"It cannot get up. End it.  [F]": ["THE GATE-BREAKER: \"Not you again.\"", "He cannot get up.  [F]"],
	"\"Seven carried it before you. Let them look at you.\"": [],
	"\"Now the last thing. The hardest.\"": [],
	"Ilyra lowers her staff. \"Enough. Steel was never the question.\"": ["ILYRA: \"Enough. It was never about the sword.\""],
	"\"This ground is mine. All of it.\"": ["THE MONARCH: \"You carry the same wound as the one who broke us.\""],
	"\"KNEEL.\"": ["THE MONARCH: \"Stay. Everyone stays.\""],
	"It has not been called in an age. It comes.": [],
	"The Warden lifts its head to the sky it was chained from.": [],
	"The Crown answers it. Every ring that ever measured the sky begins to turn.": []}

func recast(text: String) -> Array:
	return RECAST[text] if RECAST.has(text) else [text]

## The first time he reaches with the shadow (shadow_arts.gd).
func first_power() -> void:
	for ch in chapters:
		if ch.has_method("first_power"):
			ch.first_power()

## What a boss says goes under the picture with its name; what only explains stays a note at the side.
func quote(text: String) -> bool:
	var i := text.find("\"")
	if i < 0 or not text.contains("\"") or text.count("\"") < 2:
		return false
	var who := text.substr(0, i).replace(":", "").strip_edges()
	if who == "":
		who = {"ilyra": "ILYRA", "monarch": "THE MONARCH", "warden": "VAELTHAR"}.get(g.current_encounter, "")
	g.subs.now(who, text.substr(i + 1, text.rfind("\"") - i - 1))
	return true

# --- Scenes -------------------------------------------------------------------------------------------
func scene(id: String, after_: Callable = Callable(), live := false) -> bool:
	if c == null or c.active or preload("res://scripts/ui/cinematic.gd").seen(id):
		if after_.is_valid():
			after_.call()
		return false
	for ch in chapters:
		var shots: Array = ch.shots(id)
		if not shots.is_empty():
			g.subs.clear()
			_talks.clear()
			c.play(id, shots, live, func(_skipped: bool):
				if after_.is_valid():
					after_.call())
			return true
	if after_.is_valid():
		after_.call()
	return false

## Shots over a boss that is already there and does its own waking (sentinel_boss.gd).
func boss_scene(id: String, boss) -> Array:
	for ch in chapters:
		if ch.has_method("boss_scene"):
			var sh: Array = ch.boss_scene(id, boss)
			if not sh.is_empty():
				return sh
	return []

func has_scene(id: String) -> bool:
	return id in ["opening", "ilyra"]

## Asked before a boss's fight begins: true = there is a meeting first, and it will begin the fight itself.
func before(enc: String) -> bool:
	var id := "meet_" + enc
	if not c.active and not preload("res://scripts/ui/cinematic.gd").seen(id):
		for ch in chapters:
			if ch.meets().has(enc):
				return scene(id, func(): if g.current_encounter.is_empty(): g.start_encounter(enc))
	return c.active

# --- The turn of a fight ------------------------------------------------------------------------------
const TURN := {
	"sentinel2": [], "sentinel3": [["", "It isn't guarding the gate. It's standing in front of it."]],
	"gatebreaker2": [["THE GATE-BREAKER", "That cape."]], "gatebreaker3": [["THE GATE-BREAKER", "Stay... down... this time."]],
	"oathbroken2": [["THE OATH-BROKEN", "I said please."]], "oathbroken3": [["THE OATH-BROKEN", "Quiet. She's sleeping."]],
	"ilyra2": [["ILYRA", "You never could keep that left side closed."]], "ilyra3": [["ILYRA", "Turn round. Just once. Turn round and go home."]],
	"monarch2": [], "tyrant2": [["SORN", "Then it goes from the outside in."]], "tyrant3": [["SORN", "No. No more iron."]],
	"sovereign2": [["MARIS", "Don't stop dancing. It's only the tide."]], "sovereign3": [["MARIS", "You've woken them. Do you know how long it took me?"]],
	"warden2": [["VAELTHAR", "This, too, I have seen."]], "warden3": [["VAELTHAR", "And this. You are tired here."]],
	"memory_warden2": [], "memory_warden3": [["KAEL", "It fights like me."]],
	"hollow_king2": [["VOICE", "You always go left."]], "hollow_king3": []}

## The long walk down (depths/osric.gd): he says what he has to say about a place; how long he stands there.
func walk_says(id: String) -> float:
	for ch in chapters:
		if ch.has_method("walk_says"): return ch.walk_says(id)
	return 3.0

func turn(b, phase: int) -> void:
	var enc := String(g.current_encounter)
	var key := enc + str(phase)
	if not TURN.has(key) or not is_instance_valid(g.enemy):
		return
	for l in TURN[key]:
		g.subs.now(l[0], l[1], 2.6)
	var o: Vector3 = g._feet(g.enemy)
	var gi = g.combat.giant
	var f: Vector3 = (g.player.global_position - o) * Vector3(1, 0, 1)
	f = f.normalized() if f.length() > 0.3 else Vector3.BACK
	var tall: float = clampf(gi.top_of(g.enemy).y - o.y, 1.7, 9.0) if enc != "" and not gi.prof.is_empty() else 2.4
	var side := f.cross(Vector3.UP) * (1.0 if randf() < 0.5 else -1.0)
	var stand := {"o": o, "h": tall, "tall": tall, "ms": Time.get_ticks_msec()}
	var follow := func() -> Vector3:      # it does not wait to be looked at: go where it goes
		var ms := Time.get_ticks_msec()
		if is_instance_valid(g.enemy):
			var k_ := 1.0 - exp(-0.001 * float(ms - int(stand["ms"])) * 11.0)
			stand["o"] = (stand["o"] as Vector3).lerp(g._feet(g.enemy), k_)
			if not gi.prof.is_empty():      # when it doubles over, look down with it
				stand["h"] = lerpf(stand["h"], clampf(gi.top_of(g.enemy).y - g._feet(g.enemy).y, tall * 0.35, 9.0), k_)
				stand["tall"] = maxf(stand["tall"], stand["h"])      # it was on its knees when this began: stand back as it rises
		stand["ms"] = ms
		return stand["o"]
	var lens := func(p: Vector3) -> Vector3:      # never through a wall
		var a: Vector3 = stand["o"] + Vector3.UP * float(stand["h"]) * 0.7
		var q := PhysicsRayQueryParameters3D.create(a, p, 1)
		var h: Dictionary = g.player.get_world_3d().direct_space_state.intersect_ray(q)
		return p if h.is_empty() else a.lerp(h["position"], 0.86)
	# Its face, from low and close; then the two of them, over his shoulder.
	gi.shot(2.7, func(x: float) -> Vector3:
			var at: Vector3 = follow.call()
			var big := clampf(float(stand["tall"]) / 2.4, 0.8, 3.4)
			if x < 0.52:
				var u := x / 0.52
				return lens.call(at + f * lerpf(2.7, 2.3, u) * big + side * lerpf(1.2, 0.85, u) * big + Vector3.UP * float(stand["h"]) * lerpf(0.52, 0.62, u))
			var v := (x - 0.52) / 0.48
			return lens.call(at + f * lerpf(5.4, 6.0, v) * sqrt(big) + side * -1.5 + Vector3.UP * lerpf(0.55, 1.0, v)),
		func(x: float) -> Vector3:
			return (stand["o"] as Vector3) + Vector3.UP * float(stand["h"]) * (0.88 if x < 0.52 else 0.62),
		{"fov": 40.0 if tall < 3.0 else 52.0, "in": 0.02, "out": 0.6})
	g.combat.ink.look({"drain": 0.78, "corner": 0.75, "keep": 1.0})
	g.combat.ink.ask({"split": 0.6, "rush": 0.35})
	_turn_t = 1.7

# --- Memories -----------------------------------------------------------------------------------------
## o: secs, at (centre), actors: Callable -> Array of actors, lines [[t, who, words, secs]], cues [[t, Callable]],
##    until: Callable -> bool (ends it early), done: Callable, drain, dark
func memory(id: String, o: Dictionary) -> void:
	if did(id) or not _mem.is_empty():
		return
	mark(id)
	g.subs.clear()
	_talks.clear()
	_mem = o.duplicate()
	_mem["t"] = 0.0
	_mem["i"] = {}
	_mem["who"] = []
	g.combat.sfx("void", g.player.global_position, -2.0, 0.45)
	g.combat.ink.ask({"split": 0.9, "rush": 0.5})
	g.combat.ink.look({"drain": float(o.get("drain", 0.92)), "corner": 0.85, "keep": 0.6, "paper": float(o.get("paper", 0.25)), "dark": float(o.get("dark", 0.0))})
	Interactable.hush = true
	_mem["who"] = (o["actors"] as Callable).call()
	if o.has("face"):      # he looks round
		var to: Vector3 = (o["face"] as Vector3) - g.player.global_position
		_mem["yaw"] = atan2(-to.x, -to.z)

func shade(kind: String, p: Vector3, yaw: float, clip := "Idle", size := 1.0, rim := Color(0.86, 0.88, 0.92)):
	var n = Actor.new()
	g.world_root.add_child(n)
	if not n.setup(kind, "shade", size, rim):
		n.queue_free()
		return null
	n.at(p, yaw)
	n.play(clip, 0.0)
	return n

func _run_memory(delta: float) -> void:
	var t: float = float(_mem["t"]) + delta
	_mem["t"] = t
	var seen: Dictionary = _mem["i"]
	if _mem.has("yaw") and t < 1.2:
		g.camera_yaw = lerp_angle(g.camera_yaw, float(_mem["yaw"]), 1.0 - exp(-delta * 5.0))
	for k in ["lines", "cues"]:
		var all: Array = _mem.get(k, [])
		for i in all.size():
			if t >= float(all[i][0]) and not seen.has(k + str(i)):
				seen[k + str(i)] = true
				if k == "lines":
					g.subs.say(all[i][1], all[i][2], float(all[i][3]) if all[i].size() > 3 else 0.0)
				else:
					(all[i][1] as Callable).call()
	var over: bool = t >= float(_mem["secs"]) or _mem.has("until") and t > 1.0 and (_mem["until"] as Callable).call()
	if over or g.player_dead or fighting() and t > 0.5:
		var m := _mem
		_mem = {}
		Interactable.hush = false
		g.combat.ink.look({})
		g.combat.ink.ask({"split": 0.7})
		for a in m["who"]:
			if is_instance_valid(a):
				a.fade(0.0, 0.7)
				var tw: Tween = a.create_tween()
				tw.tween_interval(0.8)
				tw.tween_callback(a.queue_free)
		if m.has("done") and not g.player_dead:
			(m["done"] as Callable).call()

func remembering() -> bool: return not _mem.is_empty()

# --- The tall man -------------------------------------------------------------------------------------
func _watch_glimpses(p: Vector3) -> void:
	var h = g.combat.ink.shadow
	if h == null:
		return
	if not _gl.is_empty():
		var e: Dictionary = _gl
		var d: float = p.distance_to(e["here"])
		if d < float(e.get("to", 8.0)) or d > float(e.get("from", 34.0)) * 1.35 or fighting() or not h.here():
			h.go(float(e.get("fade", 0.9)))
			if d < float(e.get("to", 8.0)):
				mark(e["id"])
				if e.has("say"):
					talk("", e["say"], 0.8)
			_gl = {}
		return
	if h.visible or not _mem.is_empty():
		return
	for e in _glimpses:
		if did(e["id"]) or not _ready_for(e):
			continue
		var at: Vector3 = e["at"]
		var d := p.distance_to(at)
		if d < float(e.get("from", 34.0)) and d > float(e.get("to", 8.0)) + 2.0 and absf(p.y - at.y) < float(e.get("dy", 9.0)):
			var here := floor_(at)
			_gl = e.duplicate()
			_gl["here"] = here
			h.stand(here, deg_to_rad(float(e.get("yaw", 0.0))), String(e.get("clip", "Idle")), 1.6)
			return

func _ready_for(e: Dictionary) -> bool:
	for f in e.get("need", []):
		if not GameState.has_flag(f):
			return false
	for f in e.get("not", []):
		if GameState.has_flag(f):
			return false
	return true

# --- Places -------------------------------------------------------------------------------------------
func _watch_places(p: Vector3) -> void:
	for e in _places:
		if did(e["id"]) or not _ready_for(e):
			continue
		var at: Vector3 = e["at"]
		if absf(p.y - at.y) > float(e.get("dy", 5.0)) or Vector2(p.x - at.x, p.z - at.z).length() > float(e["r"]):
			continue
		if e.has("say"):
			talk(e["id"], e["say"], float(e.get("wait", 0.4)))
		else:
			mark(e["id"])
			(e["run"] as Callable).call()
		return

# --- The ledger ---------------------------------------------------------------------------------------
func died() -> void:
	var n := int(GameState.get_flag("story.deaths", 0)) + 1
	GameState.set_flag("story.deaths", n)
	if String(g.current_encounter) != "":      # who, and where: the Memory Warden and the Wrong Sanctuary will want to know
		GameState.set_flag("fell." + String(g.current_encounter), int(GameState.get_flag("fell." + String(g.current_encounter), 0)) + 1)
	var spots: Array = GameState.get_flag("story.fell_at", []) if GameState.get_flag("story.fell_at", []) is Array else []
	var here: Vector3 = g.player.global_position
	spots = spots.duplicate()
	spots.append([snappedf(here.x, 0.1), snappedf(here.y, 0.1), snappedf(here.z, 0.1)])
	GameState.flags["story.fell_at"] = spots.slice(-24)
	if n == 1:
		after(1.6, func():
			if not g.ui_open() and not g.is_paused:
				g.journal_ui.open_ledger()
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
				get_tree().paused = true
				g.subs.now(VOICE, "Leave that. It's only bookkeeping.", 4.0))
	else:
		var said := {2: "Up. I have you.", 3: "Slower, this time. It leans before it swings.", 5: "You don't have to be sorry to me.", 8: "I could make this easier. No? No. All right.", 12: "Again, then. I'm not going anywhere."}
		if said.has(n):
			talk("", [[VOICE, said[n]]], 1.8)
	var h = g.combat.ink.shadow      # he was sitting with him
	if h != null and n <= 3:
		var side: Vector3 = g.player.global_transform.basis.x
		var at := floor_(kael() + side * 2.0 + ahead() * 1.6)
		var to: Vector3 = kael() - at
		h.stand(at, atan2(-to.x, -to.z), "Crouch_Idle_Loop", 0.05)
		after(1.3, func(): h.go(1.2))

# --- Every frame --------------------------------------------------------------------------------------
func _process(delta: float) -> void:
	if g == null or not is_instance_valid(g.player) or g.is_paused or g.combat == null:
		return
	for ch in chapters:
		ch.frame(delta)
	for i in range(_later.size() - 1, -1, -1):
		_later[i][0] = float(_later[i][0]) - delta
		if float(_later[i][0]) <= 0.0:
			var cb: Callable = _later[i][1]
			_later.remove_at(i)
			cb.call()
	if _turn_t > 0.0:
		_turn_t -= delta
		if _turn_t <= 0.0 and not c.active:
			g.combat.ink.look({})
	if not _mem.is_empty():
		_run_memory(delta)
		return
	if c.active or g.ui_open():
		return
	var f := fighting()
	if f:
		_fought = true
	elif _fought:
		_fought = false
		for ch in chapters:
			ch.fight_over()
	_wait -= delta
	if not _talks.is_empty() and _wait <= 0.0 and quiet() and not g.subs.busy():
		for l in _talks.pop_front():
			g.subs.say(l[0], l[1], float(l[2]) if l.size() > 2 else 0.0)
		_wait = 0.8
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = 0.15
	var p := kael()
	_watch_glimpses(p)
	if quiet():
		_watch_places(p)
	for ch in chapters:
		ch.tick(p)

# --- For the chapters ---------------------------------------------------------------------------------
func interact(pos: Vector3, verb: String, title: String, use: Callable, o := {}):
	return g.region.interact(props, pos, verb, title, use, o)
