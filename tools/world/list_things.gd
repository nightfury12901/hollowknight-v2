extends Node
## Prints every interactable of the world: id, verb, title, position, radius.
func _ready() -> void:
	GameState.use_save_slot("capture")
	GameState.reset_progress()
	var game = load("res://scenes/visual_prototype/hollow_crown_pixel_ascii.tscn").instantiate()
	add_child(game)
	for i in 90: await get_tree().process_frame
	var rows := []
	for n in get_tree().get_nodes_in_group("interactables"):
		var i := n as Interactable
		rows.append("IT %s|%s|%s|%s|%.1f|%s" % [i.interact_id, i.verb, i.title, i.global_position.snapped(Vector3.ONE * 0.1), i.radius, "shut" if i.is_blocked() else ""])
	rows.sort()
	print("\n".join(rows))
	if game.combat_dir != null:
		for p in game.combat_dir.get_property_list():
			if String(p.name) in ["squads", "defs", "SQUADS"]:
				print("SQ ", game.combat_dir.get(p.name))
	get_tree().quit()
