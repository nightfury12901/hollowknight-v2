extends Node
## Data-driven quests. Definitions live in data/sanctuary/quests.json; progress lives in
## GameState.quests so it saves with everything else. Quests start when their `start_when`
## condition holds and advance stage by stage when each stage's `complete_when` condition holds.
## Conditions are evaluated against world flags/items, so quests react to real interactions
## (doors opened, puzzles solved, items picked up) rather than to scripted popups.

signal quest_started(quest_id: String)
signal quest_advanced(quest_id: String, stage_index: int)
signal quest_completed(quest_id: String)
## The game listens to this to grant XP through its existing levelling code.
signal reward_xp(amount: int, source: String)

var _evaluating := false
var _dirty := false

func _ready() -> void:
	GameState.flag_changed.connect(func(_id, _v): _request())
	GameState.inventory_changed.connect(func(_id, _c): _request())
	GameState.state_loaded.connect(_request)

func _request() -> void:
	if _evaluating:
		_dirty = true
		return
	evaluate()

func status(quest_id: String) -> String:
	return String(GameState.quests.get(quest_id, {}).get("status", ""))

func stage_index(quest_id: String) -> int:
	return int(GameState.quests.get(quest_id, {}).get("stage", 0))

func current_stage_text(quest_id: String) -> String:
	var def: Dictionary = ContentDB.quests.get(quest_id, {})
	var stages: Array = def.get("stages", [])
	var i := stage_index(quest_id)
	if status(quest_id) == "complete" or i >= stages.size():
		return "Complete"
	return String(stages[i].get("text", ""))

func active_quests() -> Array:
	var out: Array = []
	for qid in ContentDB.quests:
		if status(qid) == "active":
			out.append(qid)
	return out

func start(quest_id: String) -> void:
	if not ContentDB.quests.has(quest_id) or GameState.quests.has(quest_id):
		return
	GameState.quests[quest_id] = {"stage": 0, "status": "active", "done": {}}
	var def: Dictionary = ContentDB.quests[quest_id]
	var stages: Array = def.get("stages", [])
	if stages.size() > 0 and stages[0].has("journal"):
		GameState.add_journal("quest:" + quest_id + ":0")
	quest_started.emit(quest_id)
	GameState.notify_quest_changed(quest_id)

## Re-checks every quest until nothing changes (one interaction can satisfy several stages).
func evaluate() -> void:
	_evaluating = true
	var guard := 0
	while guard < 32:
		guard += 1
		_dirty = false
		var changed := false
		for qid in ContentDB.quests:
			var def: Dictionary = ContentDB.quests[qid]
			if not GameState.quests.has(qid):
				if ContentDB.check(def.get("start_when", {"always": false})):
					start(qid)
					changed = true
				continue
			var q: Dictionary = GameState.quests[qid]
			if String(q.get("status", "")) != "active":
				continue
			var stages: Array = def.get("stages", [])
			var i := int(q.get("stage", 0))
			if i < stages.size() and ContentDB.check(stages[i].get("complete_when", {})):
				q["done"][String(stages[i].get("id", str(i)))] = true
				i += 1
				q["stage"] = i
				changed = true
				if i >= stages.size():
					_complete(qid, def)
				else:
					if stages[i].has("journal"):
						GameState.add_journal("quest:" + qid + ":" + str(i))
					quest_advanced.emit(qid, i)
					GameState.notify_quest_changed(qid)
		if not changed and not _dirty:
			break
	_evaluating = false

func _complete(quest_id: String, def: Dictionary) -> void:
	var q: Dictionary = GameState.quests[quest_id]
	q["status"] = "complete"
	var rewards: Dictionary = def.get("rewards", {})
	var item_rewards: Dictionary = rewards.get("items", {})
	for item_id in item_rewards:
		GameState.add_item(String(item_id), int(item_rewards[item_id]))
	for f in rewards.get("flags", []):
		GameState.set_flag(String(f))
	quest_completed.emit(quest_id)
	GameState.notify_quest_changed(quest_id)
	var xp := int(rewards.get("xp", 0))
	if xp > 0:
		reward_xp.emit(xp, String(def.get("title", quest_id)))
