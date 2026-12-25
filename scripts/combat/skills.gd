extends RefCounted
## What Kael has learned. The tree is data/combat/skills.json; owning a skill is the save flag
## tech.<id>, so nothing about the save format changes. One point per level, more from bosses.

const PATH := "res://data/combat/skills.json"
static var _d: Dictionary = {}

static func data() -> Dictionary:
	if _d.is_empty():
		var p: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		_d = p if p is Dictionary else {"skills": [], "branches": [], "level_grants": {}, "bonus_flags": {}}
	return _d

static func skill(id: String) -> Dictionary:
	for s in data()["skills"]:
		if String(s["id"]) == id:
			return s
	return {}

static func name_of(id: String) -> String:
	return String(skill(id).get("name", id.capitalize()))

static func owned(id: String) -> bool:
	return GameState.has_flag("tech." + id)

static func earned(level: int) -> int:
	var n := maxi(0, level - 1)
	for f in data()["bonus_flags"]:
		if GameState.has_flag(f):
			n += int(data()["bonus_flags"][f])
	return n

static func points(level: int) -> int:
	var spent := 0
	for s in data()["skills"]:
		if owned(String(s["id"])):
			spent += int(s["cost"])
	return maxi(0, earned(level) - spent)

static func unmet(id: String) -> Array:
	return (skill(id).get("needs", []) as Array).filter(func(n): return not owned(String(n)))

static func can_learn(id: String, level: int) -> bool:
	return not skill(id).is_empty() and not owned(id) and unmet(id).is_empty() and points(level) >= int(skill(id)["cost"])

static func learn(id: String, level: int) -> bool:
	if not can_learn(id, level):
		return false
	GameState.set_flag("tech." + id)
	return true

## Saves from before the tree learned a technique at each level: they keep every one they had.
static func adopt_old_save(level: int) -> void:
	if GameState.has_flag("skills.tree"):
		return
	GameState.set_flag("skills.tree")
	for id in data()["level_grants"]:
		if level >= int(data()["level_grants"][id]):
			GameState.set_flag("tech." + String(id))
