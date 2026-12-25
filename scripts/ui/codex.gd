extends RefCounted
## People, places, codex pages and puzzle clues (data/codex/*.json). Nothing is listed before it is found:
## every entry has an "if", and longer entries grow by "more" paragraphs with their own conditions.

static var _d := {}

static func table(kind: String) -> Dictionary:
	if not _d.has(kind):
		var p := "res://data/codex/%s.json" % kind
		var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(p)) if FileAccess.file_exists(p) else {}
		_d[kind] = j if j is Dictionary else {}
		if not j is Dictionary:
			push_error("Codex: cannot read " + p)
	return _d[kind]

static func known(kind: String) -> Array:
	var out := []
	for id in table(kind):
		if ContentDB.check(table(kind)[id].get("if", {"always": false})):
			out.append(id)
	return out

static func text(kind: String, id: String) -> String:
	var e: Dictionary = table(kind)[id]
	var s := String(e.get("text", ""))
	for m in e.get("more", []):
		if ContentDB.check(m.get("if", {})):
			s += "\n\n" + String(m["text"])
	return s

# ----------------------------------------------------------------- clues
static func seconds(id: String) -> int:
	return int(GameState.flags.get("clue.%s.t" % id, 0))

## Hints for a puzzle that the player has earned by staying with it.
static func hints(id: String) -> Array:
	var out := []
	var e: Dictionary = table("clues")[id]
	var step := 0
	for h in e.get("hints", []):
		if seconds(id) < [0, 150, 360, 600][mini(step, 3)]:
			break
		out.append(h)
		step += 1
	return out

## Called once a second with Kael's position. Returns the title of a puzzle that just gained a hint.
static func tick(p: Vector3) -> String:
	for id in table("clues"):
		var e: Dictionary = table("clues")[id]
		var at: Array = e["at"]
		if Vector2(p.x - float(at[0]), p.z - float(at[1])).length() > float(at[2]) or not ContentDB.check(e.get("if", {})) or ContentDB.check(e["done"]):
			continue
		var before := hints(id).size()
		GameState.flags["clue.%s.t" % id] = seconds(id) + 1
		if hints(id).size() > before and before > 0:
			return String(e["title"])
	return ""
