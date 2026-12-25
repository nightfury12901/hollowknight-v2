extends Node
## Starts the real game at the foot of the Ascendant Approach, in its own save slot
## ("aetherion_explore"), so the player's own save is never touched.
##   Godot --path . res://tools/aetherion/explore.tscn            (start or continue exploring)
##   Godot --path . res://tools/aetherion/explore.tscn -- --fresh (begin again)
const GAME_SCENE := "res://scenes/visual_prototype/hollow_crown_pixel_ascii.tscn"
const FLAGS := ["boss.sentinel.defeated", "region.sanctuary.complete", "boss.monarch.defeated",
	"boss.monarch.choice_made", "route.aetherion_lift.core", "route.aetherion_lift.counterweight"]

func _ready() -> void:
	GameState.use_save_slot("aetherion_explore")
	if OS.get_cmdline_user_args().has("--fresh") or not GameState.has_save():
		GameState.reset_progress()
		for f in FLAGS:
			GameState.set_flag(f)
		GameState.checkpoint = {"pos": [146.0, 53.4, -4.0], "yaw": deg_to_rad(270.0), "label": "The Ascendant Approach"}
		GameState.save_game()
	GameState.continue_requested = true
	get_tree().change_scene_to_file.call_deferred(GAME_SCENE)
