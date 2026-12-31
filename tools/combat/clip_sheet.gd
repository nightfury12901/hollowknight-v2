extends Node3D
## Lays a body's moves out as strips: one row a clip, frames evenly across it, seen from the front quarter.
## -- --model=res://... --lib=res://... --clips=Cut,Heavy --n=10 --out=x.png [--sword] [--side]
func _arg(k: String, d := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + k + "="):
			return a.substr(k.length() + 3)
	return d

func _ready() -> void:
	var clips := _arg("clips").split(",")
	var n := int(_arg("n", "10"))
	var w := 1900
	var cell := w / n
	var ch := int(cell * 1.15)
	var model := (load(_arg("model")) as PackedScene).instantiate() as Node3D
	var sk: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
	var vp := SubViewport.new()
	vp.size = Vector2i(cell, ch)
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	vp.add_child(model)
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_COLOR
	e.environment.background_color = Color(0.32, 0.34, 0.38)
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color.WHITE
	e.environment.ambient_light_energy = 0.7
	vp.add_child(e)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-45, 150, 0)
	vp.add_child(l)
	var cam := Camera3D.new()
	vp.add_child(cam)
	cam.fov = 34
	var h := sk.get_bone_global_rest(sk.find_bone("head")).origin.y * sk.global_transform.basis.get_scale().y * 1.15
	var dir := Vector3(1.0, 0.18, 0.25) if OS.get_cmdline_user_args().has("--side") else Vector3(0.75, 0.25, 1.0) * (Vector3(-1, 1, -1) if OS.get_cmdline_user_args().has("--away") else Vector3.ONE)
	cam.look_at_from_position(Vector3.UP * h * 0.5 + dir.normalized() * h * 2.7, Vector3.UP * h * 0.5)
	var ground := MeshInstance3D.new()
	ground.mesh = PlaneMesh.new()
	(ground.mesh as PlaneMesh).size = Vector2(9, 9)
	vp.add_child(ground)
	var ap := AnimationPlayer.new()
	model.add_child(ap)
	ap.root_node = ap.get_path_to(model)
	var ask := {}
	for c in clips:
		ask[c] = c
	var got: Array = load("res://scripts/combat/lent_moves.gd").fitted(model, ap, _arg("lib"), ask)
	print("missing ", got[1])
	ap.add_animation_library("m", got[0])
	var stick: MeshInstance3D
	if OS.get_cmdline_user_args().has("--sword"):
		stick = MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(0.12, 0.03, 1.5) / sk.global_transform.basis.get_scale().x
		stick.mesh = b
		var m := StandardMaterial3D.new()
		m.albedo_color = Color.RED
		stick.material_override = m
		sk.add_child(stick)
	var sheet := Image.create(w, ch * clips.size(), false, Image.FORMAT_RGB8)
	for r in clips.size():
		if not ap.has_animation("m/" + clips[r]):
			continue
		var len := ap.get_animation("m/" + clips[r]).length
		var agree := 0.0
		for i in n:
			ap.play("m/" + clips[r])
			ap.seek(len * i / (n - 1.0), true)
			ap.pause()
			if stick != null:
				var hd := sk.find_bone("hand.R")
				var gp := sk.get_bone_global_pose(hd)
				var d := gp.basis.get_rotation_quaternion() * sk.get_bone_global_rest(hd).basis.get_rotation_quaternion().inverse()
				var gv := _arg("grip").split_floats(",")
				var rb := Vector3(gv[0], gv[1], gv[2]).normalized()
				var blade: Vector3 = d * rb
				stick.transform = Transform3D(Basis(d) * Basis.looking_at(rb, Vector3.UP), gp.origin + blade * 0.55 / sk.global_transform.basis.get_scale().x)
				var lh := sk.get_bone_global_pose(sk.find_bone("hand.L")).origin
				agree += (gp.origin - lh).normalized().dot(blade) / n
				if i == n / 2:
					print(clips[r], " hands apart ", (gp.origin - lh).length() * sk.global_transform.basis.get_scale().x)
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var im := vp.get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(im, Rect2i(0, 0, cell, ch), Vector2i(i * cell, r * ch))
		if stick != null:
			print(clips[r], " len ", len, " blade agrees with hands ", snappedf(agree, 0.01))
	sheet.save_jpg(_arg("out"))
	get_tree().quit()
