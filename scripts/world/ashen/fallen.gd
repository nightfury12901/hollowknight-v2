extends Node3D
## Hearth of the Fallen: the place Sorn built for the names, before he started cutting them into his own floor.
## Quiet on purpose. Three lamps to light, three names to bring home, and room at the end of the wall.

var r
var k
var g
var a
var lamps: Array = []
var wall: ShaderMaterial

const Y := 40.0

func build() -> void:
	a.piece(self, "gate", r.at(-112, Y - 0.3, 270), 0.0, {"s": 0.36})
	a.flight(self, r.at(-112, Y, 312), r.at(-112, Y + 3.0, 319), 18.0)
	a.slab(self, r.at(-112, Y + 3.0, 329), Vector3(46, 3.4, 20), "ae_floor")
	for i in 4:      # the first dead, standing
		for s in [-1.0, 1.0]:
			a.piece(self, "guardian", r.at(-112 + s * 15.0, Y, 279 + i * 9.0), 90.0 if s > 0 else 270.0, {"s": 0.95})
			if i < 3:
				a.piece(self, "lamp", r.at(-112 + s * 9.0, Y, 283.5 + i * 9.0))
	# the wall of names, and the space at its end
	a.block(self, r.at(-112, Y + 3.0, 338.0), Vector3(38, 9.0, 2.0), "ae_obsidian")
	a.block(self, r.at(-112, Y + 11.8, 338.0), Vector3(40, 1.0, 2.8), "ae_ashlar")
	for x in [-20.0, -10.0, 0.0, 10.0, 20.0]:
		a.piece(self, "column", r.at(-112 + x, Y + 3.0, 336.6), 0.0, {"s": Vector3(0.8, 1.1, 0.8)})
	wall = ShaderMaterial.new()
	wall.shader = load("res://assets/shaders/cut_names.gdshader")
	wall.set_shader_parameter("cut", load("res://assets/environments/ashen/wall.png"))
	wall.set_shader_parameter("lip", Color("#e8c890"))
	wall.set_shader_parameter("ink", Color("#a8834e"))      # gilded once: they must be read from the steps
	for x in [-12.0, 0.0, 12.0]:
		a.light(self, r.at(-112 + x, Y + 6.4, 333.6), Color("#ffb878"), 1.5, 9.0, 60.0)
	for i in 4:
		var q := QuadMesh.new()
		q.size = Vector2(8.8, 4.4)
		for y in [0, 1]:
			if i == 3 and y == 0:
				continue
			var mi := MeshInstance3D.new()
			mi.mesh = q
			mi.material_override = wall
			mi.position = r.at(-97.0 - i * 10.0, Y + 5.4 + y * 4.5, 336.97)
			mi.rotation_degrees.y = 180.0
			add_child(mi)
	for i in 3:
		var p: Vector3 = r.at([-128, -96, -112][i], Y + ([0.0, 0.0, 3.0][i]), [306, 306, 324][i])
		a.piece(self, "brazier", p, 0.0, {"s": 1.2})
		var f: Node3D = a.fire(self, p + Vector3(0, 2.3, 0), 1.1, 2.0)
		f.visible = GameState.has_flag("fallen.lamp%d" % i)
		var id := i
		r.interact(self, p + Vector3(0, 0, -1.6), "Light", "the watch-fire", func(_gm): _light(id), {"id": "fallen:lamp%d" % i, "radius": 2.6, "color": Color("#ffcf8a"), "condition": func(): return not GameState.has_flag("fallen.lamp%d" % id)})
		lamps.append(f)
	for e in [[-122, 300], [-103, 292], [-119, 286], [-108, 303], [-126, 325], [-99, 326]]:
		for i in 3:
			k.sphere(self, 0.07, r.at(e[0] + i * 0.22, r.terrain.height_at(e[0], e[1] + r.Z0) + 0.07 if e[1] < 312 else Y + 3.07, e[1] + 0.1 * (i % 2)), a.m("bronze"))
		k.InteriorArt.prop(k, self, "ik_urn" if false else "ik_crate", r.at(e[0] - 0.7, Y if e[1] < 312 else Y + 3.0, e[1]), e[0] * 13.0, 0.4, "sanctuary")
	for s in [-1.0, 1.0]:
		a.flag(self, r.at(-112 + s * 21.0, Y + 11.0, 336.4), 0.0, 1.8, 6.0)
	r.waystone(self, r.at(-104, Y, 274), 200.0, "Hearth of the Fallen")
	r.record(self, r.at(-124, Y, 276), "s_fallen", "stone", 150.0)
	r.record(self, r.at(-93.5, Y + 3.0, 334.4), "s_first_name", "stone", 180.0)
	# the last space on the wall: names brought home by the third-town quest, and by Bexa at the very end
	r.interact(self, r.at(-127, Y + 3.0, 334.2), "Cut", "the three names into the wall", func(_gm): _names(), {"id": "fallen:names", "radius": 3.0, "color": Color("#ffcf8a"),
		"condition": func(): return GameState.item_count("quest.s_name") >= 3 and not GameState.has_flag("fallen.names")})
	r.interact(self, r.at(-127, Y + 3.0, 334.2), "Cut", "the names of Hearth", func(_gm): _hearth(), {"id": "fallen:hearth", "radius": 3.0, "color": Color("#ffcf8a"),
		"condition": func(): return GameState.has_flag("boss.tyrant.defeated") and not GameState.has_flag("fallen.hearth")})

func _light(i: int) -> void:
	GameState.set_flag("fallen.lamp%d" % i)
	(lamps[i] as Node3D).visible = true
	g.play_chime(0.3 + 0.12 * i)
	if range(3).all(func(j): return GameState.has_flag("fallen.lamp%d" % j)) and not GameState.has_flag("fallen.lit"):
		GameState.set_flag("fallen.lit")
		var tw := create_tween()
		tw.tween_method(func(v): wall.set_shader_parameter("hot", v), 0.0, 0.8, 4.0)
		tw.tween_method(func(v): wall.set_shader_parameter("hot", v), 0.8, 0.22, 6.0)
		g.grant_xp(80, "fallen")
		r.give("consumable.ember_draught", 1)
		g.show_toast("The names warm, one row after another, as if somebody were reading them.", Color("#ffcf9a"), 6.0)

func _names() -> void:
	g.motion_lock = true
	if g.kael_model != null:
		g.kael_model.play_gesture("Fixing_Kneeling")
	for i in 5:
		get_tree().create_timer(0.5 + i * 0.55).timeout.connect(func(): g.combat.sfx("hit_stone", r.at(-127, Y + 4.2, 336.8), -4.0, 1.5))
	get_tree().create_timer(3.4).timeout.connect(func():
		g.motion_lock = false
		GameState.set_flag("fallen.names")
		GameState.remove_item("quest.s_name", 3)
		g.grant_xp(140, "names")
		g.show_toast("Dorr Collier, 7. Una Collier, 34. The third had no name on the slate. You cut: A SOLDIER, WHO WENT BACK IN.", Color("#ffcf9a"), 8.0)
		Quests.evaluate()
		g.save_now(""))

var _strokes := 0
func _hearth() -> void:
	if _strokes < 3:      # the strokes are the player's
		_strokes += 1
		if g.kael_model != null:
			g.kael_model.play_gesture("Interact")
		g.combat.sfx("hit_stone", r.at(-127, Y + 6.2, 336.8), -2.0, 1.5 + 0.06 * _strokes)
		g.combat.fx.burst("stone", r.at(-127 + 0.5 * _strokes, Y + 4.9, 336.7), Vector3.BACK * -1.0, 0.4)
		g.cam_shake = maxf(g.cam_shake, 0.08)
		g.show_toast(["", "RUNA.", "TAM, SON OF RUNA, 7.", "And the others, one at a time, as Bexa says them."][_strokes], Color("#ffcf9a"), 3.0)
		return
	var done := func():
		GameState.set_flag("fallen.hearth")
		Quests.evaluate()
		g.save_now("")
	if g.story == null or not g.story.scene("name_cutting", done):
		if not GameState.has_flag("fallen.hearth"):
			done.call()
