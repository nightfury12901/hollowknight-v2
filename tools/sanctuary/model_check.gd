extends Node
## Verifies the Blender characters in Godot: clips, skeleton, skinned mesh, and that clips
## actually move bones. Prints MC lines. Run as a scene (autoloads needed by nothing here).
const CharacterModel := preload("res://scripts/world/sanctuary/character_model.gd")

func _ready() -> void:
	var holder := Node3D.new()
	add_child(holder)
	for kind in ["ilyra", "joric", "oathbroken"]:
		var m := CharacterModel.spawn(holder, kind)
		if m == null:
			print("MC FAIL ", kind, " did not load")
			continue
		var ap := CharacterModel.player_of(m)
		var skel := m.find_children("*", "Skeleton3D", true, false)
		var meshes := m.find_children("*", "MeshInstance3D", true, false)
		var aabb := AABB()
		for mi in meshes:
			aabb = aabb.merge((mi as MeshInstance3D).get_aabb()) if aabb.size != Vector3.ZERO else (mi as MeshInstance3D).get_aabb()
		print("MC ", kind, " clips=", ap.get_animation_list() if ap else [], " bones=", (skel[0] as Skeleton3D).get_bone_count() if skel.size() else 0, " meshes=", meshes.size(), " skinned=", meshes.size() > 0 and (meshes[0] as MeshInstance3D).skin != null, " height=", snappedf(aabb.size.y, 0.01), " min_y=", snappedf(aabb.position.y, 0.01))
		if ap and skel.size():
			var sk := skel[0] as Skeleton3D
			for clip in ap.get_animation_list():
				ap.play(clip)
				ap.seek(0.0, true)
				var before := {}
				for b in sk.get_bone_count():
					before[b] = sk.get_bone_pose_rotation(b)
				ap.seek(ap.get_animation(clip).length * 0.4, true)
				var moved := 0
				for b in sk.get_bone_count():
					if sk.get_bone_pose_rotation(b).angle_to(before[b]) > 0.05 or false:
						moved += 1
				print("MC   clip ", clip, " len=", snappedf(ap.get_animation(clip).length, 0.01), " loop=", ap.get_animation(clip).loop_mode, " bones_moved=", moved)
		m.queue_free()
	get_tree().quit()
