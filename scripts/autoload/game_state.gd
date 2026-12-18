extends Node
## Persistent runtime state and versioned save/load.
##
## Everything that must survive a save is keyed by a stable string ID (flags, items, quests, NPCs,
## puzzles, doors, shortcuts). Saves are JSON with a schema version and are written atomically
## (temp file + rename, previous save kept as .bak) to user://saves/<slot>.json. Newer schema
## versions are refused instead of being silently overwritten.

signal flag_changed(id: String, value: Variant)
signal inventory_changed(item_id: String, count: int)
signal quest_changed(quest_id: String)
signal journal_added(entry_id: String)
signal state_loaded

const SAVE_VERSION := 1
const SAVE_DIR := "user://saves"
const REGION_SANCTUARY := "last_sanctuary"

# --- Original fields, kept for compatibility -----------------------------------------------
var player_name: String = "Kael Varyn"
var current_region: String = "Vareth"
var corruption: float = 0.0
var experience: int = 0
var player_level: int = 1

# --- Progression added for the Last Sanctuary -----------------------------------------------
var player_max_health := 100.0
var player_health := 100.0
var damage_mult := 1.0
var cooldown_mult := 1.0
var kills := 0
var flags: Dictionary = {}          # id -> bool/int/String
var inventory: Dictionary = {}      # item_id -> count
var quests: Dictionary = {}         # quest_id -> {"stage": int, "status": String, "done": {objective_id: true}}
var journal: Array = []             # journal entry ids in discovery order
var npc_state: Dictionary = {}      # npc_id -> {"talks": int, ...}
var checkpoint: Dictionary = {}     # {"pos": [x,y,z], "yaw": float, "label": String}
var play_time := 0.0

var slot := "main"
var last_save_error := ""
## Set by the title screen: true = continue from the slot's save, false = new game.
var continue_requested := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func _process(delta: float) -> void:
	if not get_tree().paused:
		play_time += delta

# --- Slots -----------------------------------------------------------------------------------
func use_save_slot(slot_name: String) -> void:
	slot = slot_name.validate_filename()

func save_path(slot_name: String = "") -> String:
	return SAVE_DIR.path_join((slot if slot_name.is_empty() else slot_name) + ".json")

func has_save(slot_name: String = "") -> bool:
	var path := save_path(slot_name)
	return FileAccess.file_exists(path) or FileAccess.file_exists(path + ".bak")

func reset_progress() -> void:
	current_region = REGION_SANCTUARY
	corruption = 0.0
	experience = 0
	player_level = 1
	player_max_health = 100.0
	player_health = 100.0
	damage_mult = 1.0
	cooldown_mult = 1.0
	kills = 0
	flags = {}
	inventory = {}
	quests = {}
	journal = []
	npc_state = {}
	checkpoint = {}
	play_time = 0.0

# --- Flags -----------------------------------------------------------------------------------
func set_flag(id: String, value: Variant = true) -> void:
	if flags.has(id) and flags[id] == value:
		return
	flags[id] = value
	flag_changed.emit(id, value)

func get_flag(id: String, default: Variant = false) -> Variant:
	return flags.get(id, default)

func has_flag(id: String) -> bool:
	var value: Variant = flags.get(id, false)
	if value is bool:
		return value
	if value is int or value is float:
		return value != 0
	if value is String:
		return not (value as String).is_empty()
	return value != null

# --- Inventory -------------------------------------------------------------------------------
func add_item(item_id: String, count: int = 1) -> void:
	inventory[item_id] = int(inventory.get(item_id, 0)) + count
	inventory_changed.emit(item_id, int(inventory[item_id]))

func remove_item(item_id: String, count: int = 1) -> bool:
	var have := int(inventory.get(item_id, 0))
	if have < count:
		return false
	if have == count:
		inventory.erase(item_id)
	else:
		inventory[item_id] = have - count
	inventory_changed.emit(item_id, int(inventory.get(item_id, 0)))
	return true

func item_count(item_id: String) -> int:
	return int(inventory.get(item_id, 0))

func has_item(item_id: String) -> bool:
	return item_count(item_id) > 0

# --- Journal / NPCs --------------------------------------------------------------------------
func add_journal(entry_id: String) -> bool:
	if journal.has(entry_id):
		return false
	journal.append(entry_id)
	journal_added.emit(entry_id)
	return true

func npc(npc_id: String) -> Dictionary:
	if not npc_state.has(npc_id):
		npc_state[npc_id] = {"talks": 0}
	return npc_state[npc_id]

func notify_quest_changed(quest_id: String) -> void:
	quest_changed.emit(quest_id)

# --- Corruption (0-100, never deletes progression) --------------------------------------------
func add_corruption(amount: float) -> void:
	corruption = clampf(corruption + amount, 0.0, 100.0)

# --- Serialisation ---------------------------------------------------------------------------
func to_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"game": "the_hollow_crown",
		"saved_unix": Time.get_unix_time_from_system(),
		"player": {
			"name": player_name,
			"level": player_level,
			"experience": experience,
			"corruption": corruption,
			"max_health": player_max_health,
			"health": player_health,
			"damage_mult": damage_mult,
			"cooldown_mult": cooldown_mult,
			"kills": kills,
		},
		"region": current_region,
		"checkpoint": checkpoint,
		"flags": flags,
		"inventory": inventory,
		"quests": quests,
		"journal": journal,
		"npcs": npc_state,
		"play_time": play_time,
	}

func from_dict(data: Dictionary) -> bool:
	var version := int(data.get("version", 0))
	if version > SAVE_VERSION:
		last_save_error = "Save was written by a newer version (%d)." % version
		return false
	data = _migrate(data, version)
	reset_progress()
	var p: Dictionary = data.get("player", {})
	player_name = String(p.get("name", player_name))
	player_level = int(p.get("level", 1))
	experience = int(p.get("experience", 0))
	corruption = float(p.get("corruption", 0.0))
	player_max_health = float(p.get("max_health", 100.0))
	player_health = float(p.get("health", player_max_health))
	damage_mult = float(p.get("damage_mult", 1.0))
	cooldown_mult = float(p.get("cooldown_mult", 1.0))
	kills = int(p.get("kills", 0))
	current_region = String(data.get("region", REGION_SANCTUARY))
	checkpoint = data.get("checkpoint", {})
	flags = data.get("flags", {})
	inventory = {}
	var inv: Dictionary = data.get("inventory", {})
	for key in inv:
		inventory[String(key)] = int(inv[key])
	quests = data.get("quests", {})
	for qid in quests:
		var q: Dictionary = quests[qid]
		q["stage"] = int(q.get("stage", 0))
	journal = data.get("journal", [])
	npc_state = data.get("npcs", {})
	for nid in npc_state:
		var n: Dictionary = npc_state[nid]
		n["talks"] = int(n.get("talks", 0))
	play_time = float(data.get("play_time", 0.0))
	state_loaded.emit()
	return true

func _migrate(data: Dictionary, from_version: int) -> Dictionary:
	# Version 0: the original in-memory GameState never wrote saves, so there is nothing to convert.
	# Future schema changes add one step per version here, e.g. `if from_version < 2: ...`.
	if from_version < 1:
		data["version"] = 1
	return data

func save_game(slot_name: String = "") -> bool:
	last_save_error = ""
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SAVE_DIR))
	var path := ProjectSettings.globalize_path(save_path(slot_name))
	var temp := path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		last_save_error = "Cannot write %s (%s)" % [temp, error_string(FileAccess.get_open_error())]
		push_error(last_save_error)
		return false
	file.store_string(JSON.stringify(to_dict(), "\t"))
	file.close()
	# Keep the previous save as a backup, then swap the new file in.
	if FileAccess.file_exists(path):
		DirAccess.copy_absolute(path, path + ".bak")
		DirAccess.remove_absolute(path)
	var err := DirAccess.rename_absolute(temp, path)
	if err != OK:
		last_save_error = "Rename failed: " + error_string(err)
		push_error(last_save_error)
		return false
	return true

func load_game(slot_name: String = "") -> bool:
	last_save_error = ""
	var path := save_path(slot_name)
	for candidate in [path, path + ".bak"]:
		if not FileAccess.file_exists(candidate):
			continue
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(candidate))
		if parsed is Dictionary and from_dict(parsed):
			return true
		push_warning("Save file unreadable, trying backup: " + candidate)
	if last_save_error.is_empty():
		last_save_error = "No readable save in slot " + (slot if slot_name.is_empty() else slot_name)
	return false

# --- Test / capture helpers ------------------------------------------------------------------
## Puts the world into a named state for automated captures and tests. Never used by normal play.
func apply_debug_setup(setup_name: String) -> void:
	match setup_name:
		"sentinel_defeated":
			set_flag("boss.sentinel.defeated")
		"archive_open":
			apply_debug_setup("sentinel_defeated")
			set_flag("door.archive_gate.open")
		"bells_solved":
			apply_debug_setup("archive_open")
			set_flag("puzzle.seven_bells.solved")
		"guardian_done":
			apply_debug_setup("bells_solved")
			set_flag("puzzle.shadow_oath.solved")
			set_flag("npc.ilyra.trial_passed")
		_:
			set_flag(setup_name)
