extends Node
## Finds Aetherion props that hang in the air: casts down from under each standing piece to a real floor.
##   Godot --headless --path . res://tools/aetherion/seat_check.tscn
const STANDS := ["ae_lamp", "ae_urn", "ae_bench", "ae_column", "ae_plinth", "ae_lever", "ae_winch", "ae_sluice", "ae_stall", "ae_globe",
	"ae_quadrant", "ae_scope", "ae_star_table", "ae_fountain", "ae_house", "ae_tower", "ae_turret", "ae_rotunda", "ae_statue", "ae_crane", "ae_headframe", "ae_dial", "ae_anchor", "ae_bay",
	"ik_table", "ik_long_table", "ik_cabinet", "ik_rack", "ik_chair", "ik_barrel", "ik_crate", "ik_shelf", "hc_redtree"]
func _ready() -> void:
	GameState.use_save_slot("capture")
	GameState.reset_progress()
	var game: Control = load("res://scenes/visual_prototype/hollow_crown_pixel_ascii.tscn").instantiate()
	add_child(game)
	for i in 10: await get_tree().process_frame
	game._place_player(Vector3(366, 85, -8), 0.0)
	for i in 30: await get_tree().physics_frame
	var space: PhysicsDirectSpaceState3D = game.player.get_world_3d().direct_space_state
	var n_all := 0
	var bad := 0
	for n in game.aetherion.find_children("*", "Node3D", true, false):
		var f := String(n.name).rstrip("0123456789") if n.scene_file_path == "" else String(n.scene_file_path).get_file().get_basename()
		var stands := false
		for s in STANDS:
			stands = stands or f.begins_with(s)
		if not stands or n is MeshInstance3D: continue
		var o: Vector3 = (n as Node3D).global_position
		if absf((n as Node3D).global_transform.basis.y.normalized().y) < 0.95: continue
		n_all += 1
		var best := INF
		for off in [Vector3.ZERO, Vector3(0.35, 0, 0), Vector3(-0.35, 0, 0), Vector3(0, 0, 0.35), Vector3(0, 0, -0.35)]:
			var q := PhysicsRayQueryParameters3D.create(o + off + Vector3.UP * 0.35, o + off + Vector3.DOWN * 12.0, 0xFFFFFFFF, [game.player.get_rid()])
			var h := space.intersect_ray(q)
			if not h.is_empty(): best = minf(best, o.y - float(h.position.y))
		if best > 0.3:
			bad += 1
			print("SC FLOATS ", f, " at ", o.snapped(Vector3.ONE * 0.1), " gap ", snappedf(best, 0.1), " ground ", snappedf(game.hf.height_at(o.x, o.z) - o.y, 0.1), " in ", n.get_parent().name)
	print("SC SUMMARY checked=", n_all, " floating=", bad)
	get_tree().quit()
