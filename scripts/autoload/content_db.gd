extends Node
## Read-only content tables for the Last Sanctuary, loaded from data/sanctuary/*.json.
## Keeping text and tuning in data means quests, items, records and dialogue can change without code.

const DATA_DIR := "res://data/sanctuary/"

var items: Dictionary = {}
var quests: Dictionary = {}
var lore: Dictionary = {}
var dialogue: Dictionary = {}
var errors: PackedStringArray = []

func _ready() -> void:
	reload()

func reload() -> void:
	errors.clear()
	items = _load("items.json")
	quests = _load("quests.json")
	lore = _load("lore.json")
	dialogue = _load("dialogue.json")
	# Further regions add their own files under data/<region>/ (merged; ids are unique per region).
	for extra in EXTRA_DIRS:
		for kind in ["items", "quests", "lore", "dialogue"]:
			var path: String = extra + kind + ".json"
			if not FileAccess.file_exists(path):
				continue
			var d := _load_path(path)
			var target: Dictionary = get(kind)
			for key in d:
				target[key] = d[key]

const EXTRA_DIRS := ["res://data/vareth/", "res://data/aetherion/", "res://data/ashen/", "res://data/drowned/", "res://data/frost/", "res://data/depths/"]

func _load(file_name: String) -> Dictionary:
	return _load_path(DATA_DIR + file_name)

func _load_path(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		errors.append("missing " + path)
		push_error("ContentDB: missing " + path)
		return {}
	var json := JSON.new()
	var err := json.parse(FileAccess.get_file_as_string(path))
	if err != OK:
		var msg := "%s line %d: %s" % [path, json.get_error_line(), json.get_error_message()]
		errors.append(msg)
		push_error("ContentDB: " + msg)
		return {}
	return json.data if json.data is Dictionary else {}

func item(id: String) -> Dictionary:
	return items.get(id, {"name": id, "category": "misc", "description": ""})

func item_name(id: String) -> String:
	return String(item(id).get("name", id))

func lore_entry(id: String) -> Dictionary:
	return lore.get(id, {"title": id, "text": ""})

## Evaluates a condition dictionary used by quests and dialogue.
## Supports: always, flag, not_flag, item, not_item, quest_stage [id, n] (stage >= n), quest_active,
## quest_done, corruption_gte, corruption_lt, all [...], any [...].
func check(cond: Variant) -> bool:
	if cond == null:
		return true
	if cond is Array:
		for c in cond:
			if not check(c):
				return false
		return true
	if not (cond is Dictionary):
		return bool(cond)
	var d: Dictionary = cond
	if d.is_empty():
		return true
	for key in d:
		var v: Variant = d[key]
		match String(key):
			"always":
				if not bool(v):
					return false
			"flag":
				if not GameState.has_flag(String(v)):
					return false
			"not_flag":
				if GameState.has_flag(String(v)):
					return false
			"item":
				if not GameState.has_item(String(v)):
					return false
			"item_count":
				if GameState.item_count(String(v[0])) < int(v[1]):
					return false
			"not_item":
				if GameState.has_item(String(v)):
					return false
			"quest_stage":
				var q: Dictionary = GameState.quests.get(String(v[0]), {})
				if q.is_empty() or (int(q.get("stage", 0)) < int(v[1]) and String(q.get("status", "")) != "complete"):
					return false
			"quest_active":
				if String(GameState.quests.get(String(v), {}).get("status", "")) != "active":
					return false
			"quest_done":
				if String(GameState.quests.get(String(v), {}).get("status", "")) != "complete":
					return false
			"corruption_gte":
				if GameState.corruption < float(v):
					return false
			"corruption_lt":
				if GameState.corruption >= float(v):
					return false
			"all":
				for c in v:
					if not check(c):
						return false
			"any":
				var ok := false
				for c in v:
					if check(c):
						ok = true
						break
				if not ok:
					return false
			_:
				push_warning("ContentDB.check: unknown condition " + String(key))
	return true
