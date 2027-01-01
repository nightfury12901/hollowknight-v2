extends Node
## Loads the bodies, moves and sounds of whoever waits further on before Kael gets there, one file at a time and off the
## main thread. Without it the game stood still for about a second whenever a squad or a boss was made.
## What each of them needs is written down in data/world/ahead.json by tools/world/ahead_list.tscn.
## `--no-ahead`: everything is loaded at the moment it appears, as before.
const LIST := "res://data/world/ahead.json"
const NEAR := 130.0          # begin to load
const FAR := 190.0           # let go again
var g
var _need := {}              # "squad:id" or "boss:id" -> [paths]
var _held := {}              # path -> Resource
var _queue: Array = []
var _now := ""
var _t := 0.0

static func on() -> bool: return not "--no-ahead" in OS.get_cmdline_user_args() and FileAccess.file_exists(LIST)

func setup(game) -> void:
	g = game
	name = "Ahead"
	process_mode = Node.PROCESS_MODE_ALWAYS
	var v: Variant = JSON.parse_string(FileAccess.get_file_as_string(LIST))
	_need = v if v is Dictionary else {}
	_ask(_need.get("always", []))

func _ask(paths: Array) -> void:
	for p in paths:
		if not _held.has(p) and not p in _queue and p != _now and ResourceLoader.exists(p):
			_queue.append(p)

func _process(delta: float) -> void:
	if _now != "":
		var s := ResourceLoader.load_threaded_get_status(_now)
		if s == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return
		if s == ResourceLoader.THREAD_LOAD_LOADED:
			_held[_now] = ResourceLoader.load_threaded_get(_now)
		_now = ""
		return
	if not _queue.is_empty():
		_now = _queue.pop_front()
		if ResourceLoader.has_cached(_now):
			_held[_now] = load(_now)
			_now = ""
		elif ResourceLoader.load_threaded_request(_now) != OK:
			_now = ""
		return
	_t -= delta
	if _t > 0.0 or g.player == null or g.combat_dir == null:
		return
	_t = 0.7
	_look()

func _look() -> void:
	var p: Vector3 = g.player.global_position
	var near := []           # [distance, key]
	var keep := {}
	for a in _need.get("always", []): keep[a] = true
	var d: Object = g.combat_dir
	for id in (d._more if p.z > 600.0 else d.SQUADS):
		if not GameState.has_flag(d._flag(id)):
			near.append([_flat(p, d.squad(id)["center"]), "squad:" + id])
	for id in g.encounters:
		var e: Dictionary = g.encounters[id]
		if not GameState.has_flag(String(e.get("flag", ""))) or g.current_encounter == id:
			near.append([_flat(p, e["spawn"]), "boss:" + id])
	near.sort_custom(func(a, b): return a[0] < b[0])
	for n in near:
		if n[0] < FAR:
			for f in _need.get(n[1], []): keep[f] = true
		if n[0] < NEAR:
			_ask(_need.get(n[1], []))
	for f in _held.keys():
		if not keep.has(f):
			_held.erase(f)

static func _flat(a: Vector3, b: Vector3) -> float: return Vector2(a.x - b.x, a.z - b.z).length()

func busy() -> bool: return _now != "" or not _queue.is_empty()
