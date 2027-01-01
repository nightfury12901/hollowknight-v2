extends "res://tools/world/photos.gd"
## Writes down which files each squad and each boss brings into memory: makes them one by one and compares.
##   godot --headless --path . res://tools/world/ahead_list.tscn -- --land=<first|ashen|drowned|frost|depths> --out=<dir> --no-ahead --no-squads
const Lent := preload("res://scripts/combat/lent_moves.gd")
const Moves := preload("res://scripts/combat/foe_moves.gd")

class Ear extends ResourceFormatLoader:      # hears every file that is asked for and not in memory yet
	var heard := {}
	func _recognize_path(path: String, _type: StringName) -> bool:
		if path.begins_with("res://assets") or path.begins_with("res://scripts"): heard[path] = true
		return false
var ear := Ear.new()

func _run() -> void:
	land = arg("land", "first")
	var far_land := land != "first"
	var which := land
	if not far_land: land = "sanctuary"
	GameState.use_save_slot("ahead_" + which)
	await boot()
	var out := {}
	ResourceLoader.add_resource_format_loader(ear, true)
	var d = game.combat_dir
	var ids := []
	for id in (d._more if far_land else d.SQUADS): ids.append("squad:" + id)
	for id in game.encounters: ids.append("boss:" + id)
	if arg("only") != "": ids = ids.filter(func(k): return k in arg("only").split(","))
	for key in ids:
		var id := String(key).get_slice(":", 1)
		Lent._src.clear()
		Moves._libs.clear()
		ear.heard.clear()
		if String(key).begins_with("squad"):
			for e in d.squad(id)["foes"]:
				d.spawn_single(String(e[0]), e[1], 0.0, (e[3] as Dictionary).duplicate())
		else:
			game._place_player(game.encounters[id]["spawn"] + Vector3(0, 1.4, 9), 0.0)
			game.start_encounter(id)
		await _frames(40)
		var new := ear.heard.keys().filter(func(f): return ResourceLoader.exists(f))
		out[key] = new
		if game.current_encounter != "": game._end_encounter(false)
		d.clear_all()
		await _frames(12)
		print("AHEAD %s %d files" % [key, new.size()])
	FileAccess.open(arg("out") + "/ahead_" + which + arg("only").replace(":", "_").left(20) + ".json", FileAccess.WRITE).store_string(JSON.stringify(out, "\t"))
	print("AHEAD_DONE ", which, " ", out.size())
