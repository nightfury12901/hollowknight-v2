extends Node3D
## Every character of the game on a turntable, loaded exactly as the game loads it.
##   godot --path . res://scenes/showcase/character_showcase.tscn
## Left / Right: character.  Up / Down: group.  1-6: front, three-quarter, side, back, face, material.
## Tab: next animation.  Space: turn on or off.  L: the whole group beside Kael.  H: hide the text.
## -- --shots=<dir> [--only=id,id] [--clips]   writes <id>.jpg (six views) and, with --clips, <id>_clips.jpg
## -- --shots=<dir> --lineup                   writes group_<name>.jpg, everybody at true scale beside Kael

const CharacterModel := preload("res://scripts/world/sanctuary/character_model.gd")
const EnemyMaterials := preload("res://scripts/combat/enemy_materials.gd")
const ModelSwap := preload("res://scripts/combat/model_swap.gd")
const EnemyData := preload("res://scripts/combat/enemy_data.gd")
const KaelModel := preload("res://scripts/character/kael_model.gd")
const SentinelBoss := preload("res://scripts/world/sanctuary/sentinel_boss.gd")
const AeArt := "res://assets/environments/aetherion/"

const CAST := [
	["Hero", ["kael"]],
	["Bosses", ["sentinel", "monarch_v3", "warden", "gate_breaker"]],
	["Sanctuary foes", ["hollowed_knight", "frostbound_archer", "oathbreaker_sentinel", "pale_wraith", "oathbroken", "shade"]],
	["Vareth foes", ["rootbound_stalker", "blightmaw", "thornbound", "blightcaller", "root_husk", "poacher", "briar_stag", "spore_moth"]],
	["Aetherion foes", ["hollow_acolyte", "oathbound_captain"]],
	["Named: Sanctuary and Vareth", ["ilyra", "joric", "nera", "hollis", "aune", "sefa", "dov", "ketter", "wren", "ama", "tobin"]],
	["Named: Aetherion", ["orin", "halden", "ione", "perrin", "cass"]],
	["Townspeople", ["vh_wood", "vh_wood_b", "vh_wood_c", "vh_weaver", "vh_weaver_b", "vh_weaver_c", "vh_sweep", "vh_sweep_b", "vh_child", "vh_child_b", "ae_scholar", "ae_scholar_b", "ae_scholar_c", "ae_keeper", "ae_keeper_b", "ae_crew", "ae_crew_b", "ae_crew_c"]],
	["Wildlife", ["deer"]],
]
const VIEWS := [0.0, 40.0, 90.0, 180.0, 22.0, 35.0]
const VIEW_NAMES := ["front", "three-quarter", "side", "back", "face", "material"]

class Stub:            # what the Sentinel's builder asks of the game
	var fx3d = self
	var kit = null
	var node: Node3D
	func make_telegraph(_a: float, _b: float) -> Node3D:
		var n := Node3D.new()
		node.add_child(n)
		return n

var group := 0
var index := 0
var view := 1
var clip := 0
var spin := false
var turn := 0.0
var stage: Node3D
var model: Node3D
var ap: AnimationPlayer
var box := AABB()
var cam: Camera3D
var text: Label
var sentinel

func _ready() -> void:
	_studio()
	var dir := ""
	var only := PackedStringArray()
	var flags := OS.get_cmdline_user_args()
	for a in flags:
		if a.begins_with("--shots="):
			dir = a.substr(8)
		elif a.begins_with("--only="):
			only = a.substr(7).split(",")
	if dir != "":
		text.visible = false
		DirAccess.make_dir_recursive_absolute(dir)
		if flags.has("--lineup"):
			for i in CAST.size():
				await _lineup(i, dir, only)
		else:
			await _shots(dir, only, flags.has("--clips"))
		get_tree().quit()
		return
	show_one()

func _studio() -> void:
	var we := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.30, 0.36, 0.46)
	sm.sky_horizon_color = Color(0.62, 0.60, 0.56)
	sm.ground_bottom_color = Color(0.16, 0.14, 0.12)
	sm.ground_horizon_color = Color(0.48, 0.44, 0.40)
	sky.sky_material = sm
	e.sky = sky
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.20, 0.205, 0.22)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.75
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = e
	add_child(we)
	for l in [[Vector3(-38, 32, 0), 1.7, Color(1.0, 0.93, 0.84), true], [Vector3(-20, -65, 0), 0.45, Color(0.75, 0.85, 1.0), false], [Vector3(-25, 190, 0), 0.9, Color(0.85, 0.92, 1.0), false]]:
		var s := DirectionalLight3D.new()
		s.rotation_degrees = l[0]
		s.light_energy = l[1]
		s.light_color = l[2]
		s.shadow_enabled = l[3]
		s.directional_shadow_max_distance = 40.0
		add_child(s)
	var ground := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 60.0
	pm.bottom_radius = 60.0
	pm.height = 0.1
	ground.mesh = pm
	ground.position.y = -0.05
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.21, 0.21, 0.22)
	gm.roughness = 0.95
	ground.material_override = gm
	add_child(ground)
	stage = Node3D.new()
	add_child(stage)
	cam = Camera3D.new()
	cam.fov = 28.0
	add_child(cam)
	var ui := CanvasLayer.new()
	add_child(ui)
	text = Label.new()
	text.position = Vector2(24, 18)
	text.add_theme_font_size_override("font_size", 20)
	ui.add_child(text)

## The model under `parent`, facing +Z (the camera), feet on the floor.
func build(id: String, parent: Node3D) -> Node3D:
	var hold := Node3D.new()
	hold.name = id
	parent.add_child(hold)
	var yaw := PI
	var m: Node3D
	match id:
		"kael":
			m = (load(KaelModel.path()) as PackedScene).instantiate() as Node3D
			hold.add_child(m)
			KaelModel.dress(m)
			yaw = 0.0
			var sk := m.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
			var at := BoneAttachment3D.new()
			sk.add_child(at)
			at.bone_name = "grip_r"
			if ResourceLoader.exists(KaelModel.sword_path()):
				var v := (load(KaelModel.sword_path()) as PackedScene).instantiate() as Node3D
				at.add_child(v)
				var r := sk.get_bone_global_rest(sk.find_bone("grip_r"))
				var z := -r.basis.y.normalized()
				var k := sk.get_bone_global_rest(sk.find_bone("middle_01_r")).origin - sk.get_bone_global_rest(sk.find_bone("hand_r")).origin
				var x := (k - z * k.dot(z)).normalized()
				v.basis = r.basis.orthonormalized().inverse() * Basis(x, z.cross(x), z)
		"sentinel":
			sentinel = SentinelBoss.new()
			var st := Stub.new()
			st.node = hold
			var up := Node3D.new()
			up.position.y = 1.15
			hold.add_child(up)
			sentinel.setup(st, up)
			if sentinel.model == null:
				return hold
			sentinel._set_pose_instant("guard")
			sentinel._apply()
			m = up
		"spore_moth":
			var foe = load("res://scripts/world/vareth/vareth_foe.gd").new()
			m = Node3D.new()
			hold.add_child(m)
			foe._build_swarm(m)
			for i in foe.moths.size():
				foe.moths[i].position = Vector3(cos(i * 0.7) * 0.8, 0.8 + sin(i * 1.7) * 0.35, sin(i * 0.7) * 0.8)
				foe.moths[i].rotation.y = i * 1.3
			if foe is Node:
				foe.queue_free()
		"warden":
			m = _warden(hold)
			m.position.y = 0.0 if load("res://scripts/world/aetherion/sky_dragon.gd").ready_to_use() else 4.75
		"monarch_v3":
			m = CharacterModel.spawn(hold, id, Vector3.ZERO, 1.25)
		_:
			if EnemyData.TYPES.has(id) or id == "gate_breaker":
				var p := ModelSwap.path_for(id, "res://assets/characters/enemies/%s.glb" % id)
				m = (load(p) as PackedScene).instantiate() as Node3D
				hold.add_child(m)
				EnemyMaterials.apply(m)
				ModelSwap.fit(id, m)
				if id == "gate_breaker":
					m.scale *= 1.2
			else:
				m = CharacterModel.spawn(hold, id)
	if m == null:
		push_warning("showcase: no model for " + id)
		return hold
	hold.rotation.y = yaw
	for x in m.find_children("*", "GeometryInstance3D", true, false):
		(x as GeometryInstance3D).visibility_range_end = 0.0
	return hold

func _warden(hold: Node3D) -> Node3D:
	var SkyDragon = load("res://scripts/world/aetherion/sky_dragon.gd")
	if SkyDragon.ready_to_use():
		var d := (load(SkyDragon.MODEL) as PackedScene).instantiate() as Node3D
		d.scale = Vector3.ONE * 1.6
		hold.add_child(d)
		return d
	if ResourceLoader.exists("res://assets/characters/bosses/astral_warden.glb"):
		var w := (load("res://assets/characters/bosses/astral_warden.glb") as PackedScene).instantiate() as Node3D
		hold.add_child(w)
		return w
	var art = load("res://scripts/world/aetherion/aetherion_art.gd").new(null, null)
	var root := Node3D.new()
	hold.add_child(root)
	load("res://scripts/world/aetherion/locations/weather.gd").warden_part(art, root, "body")
	for e in [[-1.62, 1.55], [1.62, 1.55], [-1.62, -1.45], [1.62, -1.45]]:
		var hip := Node3D.new()
		hip.position = Vector3(e[0], -0.15, e[1])
		root.add_child(hip)
		load("res://scripts/world/aetherion/locations/weather.gd").warden_part(art, hip, "thigh")
		var knee := Node3D.new()
		knee.position = Vector3(0, -2.3, 0)
		hip.add_child(knee)
		load("res://scripts/world/aetherion/locations/weather.gd").warden_part(art, knee, "shin")
	return root

func _player(n: Node) -> AnimationPlayer:
	var f := n.find_children("*", "AnimationPlayer", true, false)
	return f[0] as AnimationPlayer if f.size() > 0 else null

func _bounds(n: Node3D) -> AABB:
	var b := AABB()
	var first := true
	for x in n.find_children("*", "MeshInstance3D", true, false):
		var mi := x as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var t := mi.global_transform
		var q := t * mi.get_aabb()
		b = q if first else b.merge(q)
		first = false
	return b

func _idle(n: Node) -> AnimationPlayer:
	var p := _player(n)
	if p != null:
		for c in ["Idle", "Idle_Loop", "Sword_Idle"]:
			if p.has_animation(c):
				p.play(c)
				p.seek(0.3, true)
				break
	return p

func show_one() -> void:
	for c in stage.get_children():
		c.queue_free()
	sentinel = null
	var ids: Array = CAST[group][1]
	index = wrapi(index, 0, ids.size())
	model = build(ids[index], stage)
	ap = _idle(model)
	clip = 0
	turn = 0.0
	await get_tree().process_frame
	box = _bounds(model)
	_label()

func _label() -> void:
	var ids: Array = CAST[group][1]
	var tris := 0
	for x in model.find_children("*", "MeshInstance3D", true, false):
		var me := (x as MeshInstance3D).mesh
		if me is ArrayMesh:
			for s in me.get_surface_count():
				tris += (me as ArrayMesh).surface_get_array_index_len(s) / 3
	text.text = "%s  %d/%d\n%s   %.2f m   %d triangles\n%s\n%s\n\n← → character   ↑ ↓ group   1-6 view   Tab animation   Space turn   L line-up   H hide" % [CAST[group][0], index + 1, ids.size(), String(ids[index]).replace("_", " ").capitalize(), box.size.y, tris, VIEW_NAMES[view], ("animation: " + ap.current_animation) if ap != null else "moved in code"]

func _aim(v: int, extra := 0.0) -> void:
	var a := deg_to_rad(VIEWS[v]) + extra
	var h := box.size.y
	var c := Vector3(0, h * 0.5, 0)
	var asp := get_viewport().get_visible_rect().size.aspect()
	var wide := maxf(box.size.x, box.size.z) if v != 0 and v != 3 else box.size.x
	var d := maxf(h * 0.58, wide * 0.55 / asp) / tan(deg_to_rad(cam.fov * 0.5))
	if v == 4:
		var hd := _head()
		c = hd[0]
		d = hd[1]
	elif v == 5:
		c = Vector3(0, h * 0.68, 0)
		d = h * 0.95
	cam.position = c + Vector3(sin(a), 0.10, cos(a)) * d
	cam.look_at(c)

## Where the head is, and how far to stand from it.
func _head() -> Array:
	var h := box.size.y
	for x in model.find_children("*", "Skeleton3D", true, false):
		var sk := x as Skeleton3D
		for b in sk.get_bone_count():
			if sk.get_bone_name(b).to_lower() == "head":
				var p := (sk.global_transform * sk.get_bone_global_pose(b)).origin
				return [p + Vector3(0, h * 0.045, 0), h * 0.42]
	return [Vector3(0, h * 0.88, 0), h * 0.6]

func _process(delta: float) -> void:
	if model == null or text == null or not text.visible and not spin:
		return
	if spin:
		turn += delta * 0.7
	_aim(view, turn)

func _unhandled_key_input(ev: InputEvent) -> void:
	var k := ev as InputEventKey
	if k == null or not k.pressed:
		return
	match k.keycode:
		KEY_RIGHT, KEY_LEFT:
			index += 1 if k.keycode == KEY_RIGHT else -1
			show_one()
		KEY_UP, KEY_DOWN:
			group = wrapi(group + (1 if k.keycode == KEY_DOWN else -1), 0, CAST.size())
			index = 0
			show_one()
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6:
			view = k.keycode - KEY_1
			turn = 0.0
			_label()
		KEY_SPACE:
			spin = not spin
		KEY_H:
			text.visible = not text.visible
		KEY_L:
			_stand_together(group)
		KEY_TAB:
			if ap != null:
				var l := ap.get_animation_list()
				clip = wrapi(clip + 1, 0, l.size())
				ap.play(l[clip], 0.15)
				ap.get_animation(l[clip]).loop_mode = Animation.LOOP_LINEAR
				_label()

func _stand_together(i: int, only := PackedStringArray()) -> void:
	for c in stage.get_children():
		c.queue_free()
	var ids: Array = [] if i == 0 else ["kael"]
	for q in CAST[i][1]:
		if only.is_empty() or q in only:
			ids.append(q)
	var row := Node3D.new()
	stage.add_child(row)
	var x := 0.0
	var tall := 0.0
	for id in ids:
		var n := build(id, row)
		_idle(n)
		var b := _bounds(n)
		var half := maxf(minf(b.size.x, 4.5) * 0.5, 0.45)
		x += half
		n.position.x = x
		x += half + 0.25
		tall = maxf(tall, b.size.y)
	row.position.x = -x * 0.5
	model = row
	ap = null
	box = AABB(Vector3(-x * 0.5, 0, -1), Vector3(x, tall, 2))
	view = 0

func _grab() -> Image:
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	return get_viewport().get_texture().get_image()

func _lineup(i: int, dir: String, only: PackedStringArray) -> void:
	_stand_together(i, only)
	if stage.get_child_count() == 0:
		return
	await get_tree().process_frame
	_aim(0)
	var im := await _grab()
	im.save_jpg(dir + "/group_%d.jpg" % i, 0.9)
	print("SHOT group ", i)

func _shots(dir: String, only: PackedStringArray, clips: bool) -> void:
	for g in CAST.size():
		for i in CAST[g][1].size():
			var id: String = CAST[g][1][i]
			if not only.is_empty() and not id in only:
				continue
			group = g
			index = i
			await show_one()
			await get_tree().process_frame
			await get_tree().process_frame
			var ims: Array[Image] = []
			for v in 6:
				_aim(v)
				ims.append(await _grab())
			_sheet(ims, 3, dir + "/%s.jpg" % id)
			print("SHOT ", text.text.split("\n")[1])
			if clips and ap != null:
				ims.clear()
				for c in ap.get_animation_list():
					var ln := ap.get_animation(c).length
					for f in [0.1, 0.25, 0.4, 0.55, 0.75, 0.95]:
						ap.play(c, 0.0)
						ap.seek(ln * f, true)
						ap.pause()
						_aim(1)
						var q := await _grab()
						q.resize(q.get_width() / 3, q.get_height() / 3)
						ims.append(q)
				_sheet(ims, 12, dir + "/%s_clips.jpg" % id)

func _sheet(ims: Array[Image], cols: int, path: String) -> void:
	var w := ims[0].get_width()
	var h := ims[0].get_height()
	var s := Image.create(w * cols, h * int(ceil(ims.size() / float(cols))), false, Image.FORMAT_RGB8)
	for i in ims.size():
		ims[i].convert(Image.FORMAT_RGB8)
		s.blit_rect(ims[i], Rect2i(0, 0, w, h), Vector2i((i % cols) * w, int(i / float(cols)) * h))
	s.save_jpg(path, 0.88)
