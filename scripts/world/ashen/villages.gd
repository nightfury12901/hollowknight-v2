extends Node3D
## Three small places that were spared, or burned, too early or too late: Cairn on the east bank, High Step on the way to the forge, Low Harrow
## under the memorial. The people of Hearth went to them. After the third forge is lit, all three are quiet.

const CharacterModel := preload("res://scripts/world/sanctuary/character_model.gd")
const Kept := preload("res://scripts/world/far/kept.gd")
const Folk := preload("res://scripts/world/folk.gd")
var r
var k
var g
var a
var folk
var silent: Array = []           # {"node", "model", "sk", "head", "yaw", "place"}
var foes: Array = []
var state := ""                   # "", watch, fight
var turned := 0.0

func build() -> void:
	_cairn()
	_step()
	_harrow()
	Kept.put(self, r, a, "ember", r.on(79, 243.4), "slag_step", [0.0, {"mat.ember_glass": 1, "consumable.ember_draught": 1}, 70, "a chest the slag ran over"])
	Kept.put(self, r, a, "ember", r.on(-126, 217), "slag_harrow", [90.0, {"mat.ember_glass": 1, "consumable.ember_draught": 1}, 70, "a chest the slag ran over"])
	folk = Folk.new()
	add_child(folk)
	folk.setup(r, g, func(x, z): return r.terrain.height_at(x, z))
	# those who got out of Hearth, on High Step, until the voice finds them there
	var here := {"flag": "hearth.burned", "not_flag": "forge.3"}
	for e in [["runa", [[82, 236, "Idle", 20, 30]], {"id": "runa", "title": "Runa"}], ["vh_wood_b", [[90, 238, "Sit", 40, 260]], {"title": "the innkeeper", "says": ["There's no bed. First time in thirty years I've said it.", "Somebody carried my girl out. I didn't see his face. I saw his sword."]}],
			["vh_weaver_b", [[78, 246, "Work", 16, 120], [84, 248, "Talk", 8, 40]], {"title": "the healer", "says": ["Eleven burns, two backs, and six who only hum.", "I should have written it down. I should have written all of it down."]}],
			["vh_child", [[80, 233, "Idle", 6, 0], [86, 232, "Idle", 6, 90]], {"title": "Tam", "speed": 0.9, "says": ["He says you were very brave.", "I'm not cold. I'm never cold now."]}],
			["ash_elder", [[93, 231, "Sit", 60, 220]], {"id": "cards2", "title": "the old man with the cards", "flag": "hearth.saved.cards"}]]:
		var o: Dictionary = e[2]
		for q in here:
			if not o.has(q):
				o[q] = here[q]
		var st := []
		for s in e[1]:
			st.append([r.at(s[0], 0, s[1]), s[2], s[3], s[4]])
		folk.add(e[0], st, o)
	folk.add("bexa", [[r.at(107, 0, 266), "Work", 16, 200], [r.at(110, 0, 269), "Idle", 7, 60]], {"id": "bexa2", "title": "Bexa", "flag": "hearth.burned", "not_flag": "fallen.hearth"})
	folk.add("bexa", [[r.at(-120, 0, 300), "Idle", 12, 180], [r.at(-116, 0, 303), "Work", 14, 90]], {"id": "bexa2", "title": "Bexa", "flag": "fallen.hearth"})
	refresh()

func _camp(p: Vector3, yaw: float) -> void:
	var h: Node3D = a.holder(self, "", p, yaw)
	if not OS.get_cmdline_user_args().has("--old-far-look"):
		_tent(h)
		return
	for x in [-1.2, 1.2]:
		var c: MeshInstance3D = a.slab(h, Vector3(x * 0.62, 1.35, 0), Vector3(2.0, 0.05, 3.0), "ae_cloth", 0.0, false)
		c.rotation_degrees.z = -48.0 * signf(x)
	a.slab(h, Vector3(0, 2.2, 0), Vector3(0.1, 0.1, 3.3), "ae_wood", 0.0, false)
	a.slab(h, Vector3(0, 0.14, 0), Vector3(1.4, 0.14, 2.2), "ae_cloth", 6.0, false)

## Sailcloth over a rope: it sags between the pegs, and the front is tied back.
func _tent(h: Node3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nu := 10
	var nv := 8
	for s in [-1.0, 1.0]:
		var rows := []
		for v in nv + 1:
			var y := float(v) / nv
			var row := []
			for u in nu + 1:
				var x := float(u) / nu
				var sag := sin(x * PI) * sin(y * PI) * 0.20 + 0.13 * sin(x * PI) * (1.0 - y)
				var hem := 0.08 * absf(sin(x * PI * 3.0)) * y
				row.append(Vector3(s * (1.55 * y - sag * 0.5 + 0.03 * sin(x * 21.0) * y), 2.15 * (1.0 - y) - sag * 0.7 + hem, (x - 0.5) * (3.0 + 0.5 * y)))
			rows.append(row)
		for v in nv:
			for u in nu:
				var q := [rows[v][u], rows[v][u + 1], rows[v + 1][u + 1], rows[v][u], rows[v + 1][u + 1], rows[v + 1][u]]
				for w in q:
					st.set_uv(Vector2(w.z, w.y))
					st.add_vertex(w)
	st.index()
	st.generate_normals()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("#4a4036")
	m.roughness = 0.95
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.backlight_enabled = true
	m.backlight = Color("#2a1c10")
	var nt := NoiseTexture2D.new()
	nt.seamless = true
	var fn := FastNoiseLite.new()
	fn.frequency = 0.012
	nt.noise = fn
	var gr := Gradient.new()
	gr.colors = PackedColorArray([Color(0.35, 0.33, 0.32), Color(1, 1, 1)])
	nt.color_ramp = gr
	m.albedo_texture = nt
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * 0.4
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	mi.visibility_range_end = 150.0
	h.add_child(mi)
	for z in [-1.6, 1.6]:
		k.cyl(h, 0.05, 0.06, 2.35, Vector3(0, 1.17, z), a.m("wood"), false, 7)
	k.cyl(h, 0.035, 0.035, 3.3, Vector3(0, 2.17, 0), a.m("wood"), false, 6, Vector3(90, 0, 0))
	a.slab(h, Vector3(0.1, 0.12, 0), Vector3(1.1, 0.10, 2.1), "ae_cloth", 4.0, false)
	k.InteriorArt.prop(k, h, "ik_sacks", Vector3(-0.2, 0.05, 1.3), 30.0, 0.55, "sanctuary")

func _cairn() -> void:      # burned long ago; now somebody is camping in it
	for e in [["shell_a", 76, 164, 120], ["shell_b", 95, 172, 250], ["shell_a", 98, 192, 200]]:
		a.piece(self, e[0], r.on(e[1], e[2], 0.02), e[3])
	a.debris(self, r.on(88, 182), 14.0, 14, 71)
	for i in 6:      # the cairns
		var p: Vector3 = r.on(74 + i * 4.4, 200 + 1.2 * (i % 2))
		for j in 4:
			a.piece(self, ["ae_frag_a", "ae_frag_b", "ae_frag_c"][j % 3], p + Vector3(0, j * 0.42, 0), i * 50.0 + j * 70.0, {"s": 0.9 - j * 0.17, "solid": j == 0, "vis": 120.0})
	r.record(self, r.on(72, 184), "s_cairn", "stone", 90.0)
	r.interact(self, r.on(96.6, 173.2, 0.2), "Take", "a name-slate from the ash", func(_gm): _name("cairn"), {"id": "name:cairn", "radius": 2.4, "color": Color("#ffcf8a"), "condition": func(): return not GameState.has_flag("name.cairn")})
	_camp(r.on(84, 178), 30.0)

func _step() -> void:
	for e in [["hovel_c", 73, 240, 280], ["hovel_a", 97, 243, 70], ["hovel_b", 80, 252, 190]]:
		a.piece(self, e[0], r.on(e[1], e[2], 0.05), e[3])
	for e in [[76, 229], [94, 235]]:
		a.piece(self, "lamp", r.on(e[0], e[1]))
	a.piece(self, "brazier", r.on(86, 240))
	a.fire(self, r.on(86, 240, 1.9), 0.9, 1.6)
	_camp(r.on(91, 247), 200.0)
	_camp(r.on(76, 234.5), 100.0)
	a.piece(self, "cart", r.on(95, 228), 300.0)

func _harrow() -> void:
	for e in [["shell_a", -104, 203, 100], ["shell_b", -124, 206, 20], ["hovel_c", -128, 226, 300], ["shell_a", -100, 230, 200]]:
		a.piece(self, e[0], r.on(e[1], e[2], 0.05), e[3])
	# a table laid in the middle of the street
	a.slab(self, r.on(-114, 218, 0.95), Vector3(1.4, 0.14, 7.0), "ae_wood", 12.0)
	if not OS.get_cmdline_user_args().has("--old-far-look"):
		var t: Node3D = a.holder(self, "", r.on(-114, 218), 12.0)      # on three trestles, with a bench down each side
		for z in [-2.7, 0.0, 2.7]:
			for x in [-0.42, 0.42]:
				a.slab(t, Vector3(x, 0.82, z), Vector3(0.10, 1.2, 0.12), "ae_wood", 0.0, false)
			a.slab(t, Vector3(0, 0.80, z), Vector3(1.1, 0.10, 0.12), "ae_wood", 0.0, false)
		for x in [-1.25, 1.25]:
			a.slab(t, Vector3(x, 0.48, 0), Vector3(0.36, 0.08, 6.4), "ae_wood", 0.0, false)
			for z in [-2.6, 2.6]:
				a.slab(t, Vector3(x, 0.42, z), Vector3(0.30, 0.8, 0.10), "ae_wood", 0.0, false)
	for i in 6:
		k.cylinder(self, 0.14, 0.14, 0.03, r.on(-114 + (0.42 if i % 2 else -0.42) + 0.1, 215.4 + i * 1.0, 1.0), a.m("bronze")) if k.has_method("cylinder") else null
	a.piece(self, "lamp", r.on(-106, 214))
	r.record(self, r.on(-120, 213), "s_harrow", "note", 60.0)
	r.interact(self, r.on(-101, 228.6, 0.2), "Take", "a name-slate from the lintel", func(_gm): _name("harrow"), {"id": "name:harrow", "radius": 2.4, "color": Color("#ffcf8a"), "condition": func(): return not GameState.has_flag("name.harrow")})
	a.cache(self, r.on(-130, 215), 80.0, "s_harrow", {"mat.ember_glass": 1, "consumable.ember_draught": 1}, 50, "a bride-chest")

func _name(id: String) -> void:
	GameState.set_flag("name." + id)
	r.give("quest.s_name", 1)
	Quests.evaluate()

# ------------------------------------------------------------------ the quiet
const ROWS := {"step": [82, 244, 5, 3, 200.0], "cairn": [84, 190, 4, 2, 160.0], "harrow": [-112, 224, 4, 2, 180.0]}

func refresh() -> void:
	folk.refresh()
	var want := GameState.has_flag("forge.3")
	if want and silent.is_empty():
		for id in ROWS:
			if GameState.has_flag("silent." + id):
				continue
			var q: Array = ROWS[id]
			for i in int(q[2]):
				for j in int(q[3]):
					_stand(id, Vector2(q[0] + (i - (q[2] - 1) * 0.5) * 1.5, q[1] + j * 1.7), float(q[4]), i + j)
		if not GameState.has_flag("silent.step"):
			_stand("step", Vector2(82, 241.6), 200.0, 0, "vh_child")
			_stand("step", Vector2(80.4, 242.4), 200.0, 0, "runa")

func _stand(place: String, xz: Vector2, yaw: float, i: int, kind := "") -> void:
	var n: Node3D = a.holder(self, "", r.on(xz.x, xz.y), yaw + 180.0)
	var m := CharacterModel.spawn(n, kind if kind != "" else ("smiling_a" if (i * 7) % 3 != 1 else "smiling_b"), Vector3.ZERO, 0.96 + 0.05 * (i % 3))
	if m == null:
		return
	CharacterModel.play(m, "Idle")
	var ap := CharacterModel.player_of(m)
	if ap != null:
		ap.seek(0.4, true)
		ap.pause()
	var sk := m.find_children("*", "Skeleton3D", true, false)
	var s: Skeleton3D = sk[0] if sk.size() > 0 else null
	var hb := -1
	if s != null:
		for nm in ["head", "head_2", "Head"]:
			if hb < 0:
				hb = s.find_bone(nm)
	silent.append({"node": n, "model": m, "sk": s, "head": hb, "rest": s.get_bone_pose_rotation(hb) if hb >= 0 else Quaternion.IDENTITY, "place": place, "kind": kind})

func tick(delta: float) -> void:
	folk.tick(delta)
	if silent.is_empty() and foes.is_empty():
		return
	var p: Vector3 = g.player.global_position
	for id in ROWS:
		if GameState.has_flag("silent." + id) or state != "":
			continue
		var q: Array = ROWS[id]
		var d := Vector2(p.x - q[0], p.z - r.Z0 - q[1]).length()
		if d < 15.0 and absf(p.y - r.terrain.height_at(p.x, p.z)) < 3.0 and g.can_travel():
			_meet(id)
	if state == "watch":
		turned = move_toward(turned, 1.0, delta * 0.8)
	if state != "":
		for e in silent:
			if e["head"] >= 0 and e["place"] == get_meta("place", ""):
				var n: Node3D = e["node"]
				var to := n.to_local(p)
				var yaw := clampf(atan2(-to.x, -to.z), -1.5, 1.5) * turned
				(e["sk"] as Skeleton3D).set_bone_pose_rotation(e["head"], (e["rest"] as Quaternion) * Quaternion(Vector3.UP, yaw))
	if state == "fight":
		foes = foes.filter(func(f): return is_instance_valid(f.body) and f.state != "dead")
		if foes.is_empty():
			var id: String = get_meta("place")
			state = ""
			GameState.set_flag("silent." + id)
			Quests.evaluate()
			g.save_now("")
			if g.story != null and not GameState.has_flag("silent.asked"):
				GameState.set_flag("silent.asked")
				g.story.talk("smiling_after", [["KAEL", "Was that you?"], ["VOICE", "That was the Hollow King. He uses my voice. He uses whatever you'll listen to."], ["VOICE", "I'm so sorry. I didn't want you to know how much we sound alike."]], 1.4)

func _meet(id: String) -> void:
	set_meta("place", id)
	state = "watch"
	turned = 0.0
	var go := func(): _wake(id)
	if id == "step" and g.story != null:
		if g.story.scene("smiling", go, true):
			return
		if state != "watch":
			return
	g.combat.sfx("silence", g.player.global_position, 0.0)
	g.story.talk("", [["ALL OF THEM", "You were so brave."]], 1.2, true) if g.story != null else null
	get_tree().create_timer(3.0).timeout.connect(go)

func _wake(id: String) -> void:
	if state == "fight":
		return
	state = "fight"
	var left := []
	var n := 0
	for e in silent:
		if e["place"] != id:
			left.append(e)
			continue
		var p: Vector3 = (e["node"] as Node3D).global_position
		if e["kind"] == "":
			if n < 9:
				var f = g.combat_dir.spawn_single("smiling_a" if n % 3 != 1 else "smiling_b", Vector2(p.x, p.z), 180.0, {"leash": 50.0, "aggro": 40.0})
				f.wake()
				foes.append(f)
				n += 1
			(e["node"] as Node3D).queue_free()
		elif e["kind"] == "vh_child":      # the boy only sits down
			var sit: Node3D = e["model"]
			CharacterModel.play(sit, "Sit")
		else:
			CharacterModel.play(e["model"], "Sit")
	silent = left
