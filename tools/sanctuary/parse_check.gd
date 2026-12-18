extends Node
## Headless: loads every Sanctuary script so parse errors surface without running the game.
func _ready() -> void:
	var paths := [
		"res://scripts/autoload/game_state.gd", "res://scripts/autoload/content_db.gd", "res://scripts/quests/quest_system.gd",
		"res://scripts/dialogue/dialogue_ui.gd", "res://scripts/ui/journal_ui.gd",
		"res://scripts/interactions/interactable.gd", "res://scripts/interactions/world_door.gd",
		"res://scripts/world/sanctuary_environment.gd",
		"res://scripts/world/sanctuary/height_field.gd", "res://scripts/world/sanctuary/kit.gd", "res://scripts/world/sanctuary/tone_synth.gd",
		"res://scripts/world/sanctuary/sanctuary_region.gd", "res://scripts/world/sanctuary/sanctuary_game.gd", "res://scripts/world/sanctuary/character_model.gd", "res://scripts/world/sanctuary/monuments.gd",
		"res://scripts/world/sanctuary/locations/approach.gd", "res://scripts/world/sanctuary/locations/courtyard.gd",
		"res://scripts/world/sanctuary/locations/west.gd", "res://scripts/world/sanctuary/locations/east.gd",
		"res://scripts/world/sanctuary/locations/archive.gd", "res://scripts/world/sanctuary/locations/sanctum.gd",
	]
	var bad := 0
	for p in paths:
		var s = load(p)
		if s == null or not (s as GDScript).can_instantiate():
			print("PARSE_FAIL ", p)
			bad += 1
	for f in ["items", "quests", "lore", "dialogue"]:
		var j := JSON.new()
		if j.parse(FileAccess.get_file_as_string("res://data/sanctuary/" + f + ".json")) != OK:
			print("JSON_FAIL ", f, " line ", j.get_error_line(), " ", j.get_error_message())
			bad += 1
	print("PARSE_CHECK_DONE bad=", bad)
	get_tree().quit()
