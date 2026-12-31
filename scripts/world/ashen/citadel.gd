extends Node3D
## Crownfire Citadel: the lift bridge over the lake, the court his soldiers hold, the royal halls, and the round hall where he cuts the names.
## The hall's floor is four rings about an island. The Tyrant's fight (scripts/combat/ashen_tyrant.gd) takes them away from the outside in.

var r
var k
var g
var a
var span: Node3D
var hall_door: Node3D
var rings: Array = []             # outermost last: {"node", "in", "out", "gone", "t"}
var troughs: Array = []           # {"at", "yaw", "full", "water", "steam"}
var names_m: ShaderMaterial
var lava_glow: OmniLight3D
var gates := false
var sorn_at := Vector3.INF       # where he went to his knees, and the way he was looking
var sorn_dir := Vector3(0, 0, -1)
var kneeling: Node3D              # him, afterwards
var ways: Array = []              # what his soldiers let down when it is over

const C := Vector3(0, 36.0, 472)
const LAKE := 30.2               # the fire under the hall

func build() -> void:
	_bridge()
	_court()
	_halls()
	_arena()
	refresh()

func _bridge() -> void:
	a.causeway(self, r.at(0, 26.0, 261), r.at(0, 27.2, 290), 8.0)
	a.causeway(self, r.at(0, 28.6, 316), r.at(0, 30.0, 345), 8.0)
	span = a.holder(self, "Span")
	a.causeway(span, r.at(0, 27.2, 290), r.at(0, 28.6, 316), 8.0)
	for z in [288.0, 318.0]:
		var y := 27.2 if z < 300.0 else 28.6
		a.piece(self, "gantry", r.at(0, y - 1.0, z), 0.0, {"s": Vector3(1.0, 1.9, 1.2), "vis": 700.0})
	for x in [-4.4, 4.4]:
		for z in [290.0, 316.0]:
			a.chain(span, r.at(x, 28.0, z), r.at(x, 52.0, z), 0.0, 0.5)
	for z in [266.0, 280.0, 326.0, 340.0]:
		for x in [-4.6, 4.6]:
			a.piece(self, "lamp", r.at(x, lerpf(26.0, 30.0, (z - 261.0) / 84.0), z))
	a.lever(self, r.at(5.4, 30.0, 349.0), 180.0, "Lower", "the span of the long bridge", func(_gm): _lower(), {"id": "citadel:span", "radius": 2.6, "condition": func(): return not GameState.has_flag("citadel.bridge")})
	r.waystone(self, r.at(-10, 30.0, 350), 160.0, "Crownfire Citadel")

func _lower() -> void:
	GameState.set_flag("citadel.bridge")
	g.play_rumble()
	var tw := create_tween()
	tw.tween_property(span, "position:y", 0.0, 6.0).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func():
		a.gone(span, false)
		g.cam_shake = 0.5
		g.combat.sfx("slam", r.at(0, 28, 316), 2.0, 0.5))
	g.show_toast("The span comes down on its chains. Ashen Reach is one road again.")
	Quests.evaluate()

func _court() -> void:
	var y := 30.0
	a.piece(self, "gate", r.at(0, y - 0.4, 345.5), 0.0, {"s": 0.62, "vis": 900.0})
	for s in [-1.0, 1.0]:
		a.bays(self, r.at(s * 34.0, y - 1.0, 346), r.at(s * 11.0, y - 1.0, 346), ["blind", "arch", "blind", "window"], 12.0, s > 0)
		a.bays(self, r.at(s * 34.6, y - 1.0, 346), r.at(s * 34.6, y - 1.0, 400), ["blind", "window", "blind", "arch", "blind", "arch", "blind", "window", "blind"], 13.0, s > 0)
		a.piece(self, "turret", r.at(s * 34.6, y - 1.0, 345.6), 0.0, {"s": 1.7})
		a.piece(self, "tower", r.at(s * 38.0, y - 2.0, 398), 0.0, {"s": 0.9, "vis": 900.0})
		for i in 3:
			a.piece(self, "guardian", r.at(s * 21.0, y, 358 + i * 13.0), 90.0 if s > 0 else 270.0, {"s": 1.15})
			a.piece(self, "brazier", r.at(s * 12.0, y, 356 + i * 13.0), 0.0, {"s": 1.0})
			a.fire(self, r.at(s * 12.0, y + 1.9, 356 + i * 13.0), 1.0, 1.5 if i != 1 else 0.0)
			a.flag(self, r.at(s * 33.6, y + 11.0, 356 + i * 14.0), 90.0, 2.2, 7.0)
		a.block(self, r.at(s * 6.5, y, 372), Vector3(4.2, 1.15, 0.9), "ae_dark")      # the watch's barricades
		a.block(self, r.at(s * 15.5, y, 378), Vector3(4.6, 1.15, 0.9), "ae_dark", s * 20.0)
	a.piece(self, "cart", r.at(-25, y, 352), 40.0)
	a.piece(self, "gantry", r.at(28, y, 380), 90.0, {"s": 0.8})
	r.record(self, r.at(9, y, 351), "s_citadel_order", "stone", 200.0)
	a.flight(self, r.at(0, y, 388), r.at(0, 36.0, 401), 22.0)
	for s in [-1.0, 1.0]:
		a.block(self, r.at(s * 23.0, y - 1.0, 400.6), Vector3(23.0, 7.2, 2.2), "ae_ashlar_dark")

func _halls() -> void:
	var y := 36.0
	a.piece(self, "facade", r.at(0, y - 0.6, 402.5), 0.0, {"s": Vector3(1.15, 0.62, 0.8), "solid": false, "vis": 900.0})
	for s in [-1.0, 1.0]:
		a.bays(self, r.at(s * 20.0, y - 1.0, 402), r.at(s * 20.0, y - 1.0, 443), ["blind", "window", "blind", "window", "blind", "window", "blind"], 14.0, s > 0)
		a.block(self, r.at(s * 13.4, y, 402.4), Vector3(13.6, 9.0, 1.2), "ae_ashlar_dark")
		for i in 5:
			a.piece(self, "column", r.at(s * 9.5, y, 407 + i * 8.0), 0.0, {"s": Vector3(1.2, 1.55, 1.2)})
			if i < 4:
				a.flag(self, r.at(s * 18.8, y + 11.0, 411 + i * 8.0), 90.0, 1.8, 6.5)
		for i in 2:
			a.piece(self, "brazier", r.at(s * 13.6, y, 415 + i * 16.0), 0.0, {"s": 0.95})
			a.fire(self, r.at(s * 13.6, y + 1.8, 415 + i * 16.0), 0.95, 1.7)
	for i in 3:      # beams of the open roof
		a.slab(self, r.at(0, y + 13.6, 409 + i * 14.0), Vector3(42, 1.3, 1.6), "ae_dark", 0.0, false)
	a.slab(self, r.at(0, y + 0.08, 423), Vector3(6.0, 0.12, 40), "ae_cloth", 0.0, false)
	# his table: the maps, the slates, one bed that has not been slept in
	a.slab(self, r.at(-15, y + 0.95, 423), Vector3(2.6, 0.16, 5.0), "ae_wood")
	a.block(self, r.at(-15, y, 423), Vector3(1.4, 0.8, 4.0), "ae_dark")
	for i in 7:
		a.slab(self, r.at(-15.6 + 0.45 * (i % 3), y + 1.03 + 0.03 * (i % 2), 421.2 + i * 0.6), Vector3(0.34, 0.04, 0.5), "ae_lapis", i * 23.0, false)
	a.slab(self, r.at(15.4, y + 0.5, 436), Vector3(1.6, 0.5, 2.6), "ae_wood")
	a.slab(self, r.at(15.4, y + 0.56, 436), Vector3(1.4, 0.08, 2.4), "ae_cloth", 0.0, false)
	r.record(self, r.at(-12.6, y, 423), "s_sorn_table", "note", 270.0)
	r.record(self, r.at(13.4, y, 433.6), "s_sorn_bed", "note", 160.0)
	# the hall door
	for s in [-1.0, 1.0]:
		a.face(self, s * 5.0, s * 20.0, y - 0.4, r.Z0 + 442.3, ["blind", "window"] if s > 0 else ["window", "blind"], 13.0)
		a.block(self, r.at(s * 12.0, y, 443.4), Vector3(16.0, 14.0, 1.8), "ae_ashlar_dark")
	a.slab(self, r.at(0, y + 14.0, 443.4), Vector3(8.4, 5.0, 1.8), "ae_ashlar_dark")
	hall_door = a.holder(self, "HallDoor", r.at(0, y, 443.4))
	for s in [-1.0, 1.0]:
		var leaf: Node3D = a.holder(hall_door, "", Vector3(s * 4.0, 0, 0))
		a.leaf(leaf, -s * 4.0, 9.0)
		a.face(self, s * 4.6, s * 20.0, y - 0.4, r.Z0 + 444.6, ["window", "blind"], 13.4, false)      # and the same wall from inside the Hall of Names
		a.flag(self, r.at(s * 6.0, y + 12.6, 445.6), 180.0, 2.0, 7.0)
	r.interact(self, r.at(0, y, 441.4), "Open", "the Hall of Names", func(_gm): _enter(), {"id": "citadel:hall", "radius": 3.0, "color": Color("#ffb070"), "condition": func(): return not gates,
		"blocked": func(): return "" if GameState.has_flag("varynth.forged") else "The bronze is as thick as a hand. Whatever opens this was made on the Black Anvil."})

func _enter() -> void:
	gates = true
	g.play_rumble()
	for i in 2:
		var leaf := hall_door.get_child(i) as Node3D
		create_tween().tween_property(leaf, "rotation_degrees:y", (-1.0 if i == 0 else 1.0) * 96.0, 2.4).set_trans(Tween.TRANS_SINE)

# ------------------------------------------------------------------ the Hall of Names
func _arena() -> void:
	var lv: MeshInstance3D = a.sheet(self, r.at(0, LAKE, C.z), Vector2(62, 62), "lava", {"gain": 1.0, "size": 0.2})
	lv.name = "HallFire"
	lava_glow = a.light(self, r.at(0, LAKE + 2.6, C.z), Color("#ff5a1c"), 0.6, 44.0, 200.0)
	for e in [[0.0, 9.0], [9.0, 16.0], [16.0, 23.0], [23.0, 30.2]]:
		var h: Node3D = a.holder(self, "Ring%d" % rings.size(), r.at(0, C.y, C.z))
		a.disc(h, Vector3.ZERO, e[1], 1.4, a.m("floor") if rings.size() % 2 == 0 else a.m("floor_dark"), e[0], 64)
		if rings.size() == 0:      # what holds the island up
			a.stack(h, Vector3(0, -1.4, 0), 8.6, 14.0, 90)
		rings.append({"node": h, "in": e[0], "out": e[1], "gone": false, "t": 0.0})
	# every name, in rings, about the place where he sits
	names_m = ShaderMaterial.new()
	names_m.shader = load("res://assets/shaders/cut_names.gdshader")
	names_m.set_shader_parameter("cut", load("res://assets/environments/ashen/names.png"))
	for i in 2:
		var pm := PlaneMesh.new()
		pm.size = Vector2(32, 32)
		var mi := MeshInstance3D.new()
		mi.mesh = pm
		mi.position = Vector3(0, 0.012, 0)
		var mm := names_m.duplicate() as ShaderMaterial
		mm.set_shader_parameter("hole", 0.0 if i == 0 else 9.0 / 16.0)
		mi.material_override = mm
		mi.set_meta("ring", i)
		(rings[i]["node"] as Node3D).add_child(mi)
		if i == 0:      # the island keeps only its own part
			mm.set_shader_parameter("cut", _cropped(9.0 / 16.0))
			pm.size = Vector2(18, 18)
			names_m = mm
	for i in 28:      # the wall, open to the sky; the way in at the north
		var an := TAU * i / 28.0
		var d := Vector3(sin(an), 0, -cos(an))
		if i in [0, 1, 27]:
			continue
		var p: Vector3 = r.at(0, C.y - 1.0, C.z) + d * 31.2
		a.piece(self, "bay_arch" if i % 4 == 2 else ("bay_blind" if i % 2 else "bay_window"), p, -rad_to_deg(an) + 180.0, {"s": Vector3(1.18, 1.75, 1.1), "vis": 700.0})
		if i % 4 == 0:
			a.flag(self, p - d * 1.2 + Vector3(0, 14.0, 0), -rad_to_deg(an), 2.2, 8.0)
	for i in 28:      # what the rings stood on, seen when they are gone
		if i % 4 == 0:
			var d2 := Vector3(sin(TAU * i / 28.0), 0, -cos(TAU * i / 28.0))
			a.crag(self, r.at(0, LAKE - 3.0, C.z) + d2 * 29.0, i * 37.0, Vector3(0.12, 0.16, 0.12))
	a.piece(self, "throne", r.at(0, C.y, C.z + 27.4), 0.0, {"s": 0.85})
	a.slab(self, r.at(0, C.y - 0.0, C.z - 29.4), Vector3(9.0, 1.4, 4.0), "ae_floor")
	_ways()
	# the quench: four stone troughs let into the third ring, fed from the wall
	for i in 4:
		var an := deg_to_rad(45.0 + 90.0 * i)
		var d := Vector3(sin(an), 0, -cos(an))
		var ring: Node3D = rings[2]["node"]
		var h: Node3D = a.holder(ring, "Quench%d" % i, d * 19.4, -rad_to_deg(an))
		for s in [-1.0, 1.0]:
			a.slab(h, Vector3(s * 1.75, 0.26, 0), Vector3(0.4, 0.4, 5.6), "ae_ashlar_dark", 0.0, false)
			a.slab(h, Vector3(0, 0.26, s * 2.75), Vector3(3.9, 0.4, 0.4), "ae_ashlar_dark", 0.0, false)
		var w: MeshInstance3D = a.water(h, Vector3(0, 0.16, 0), Vector2(3.1, 5.1), Vector2(0, 0.2), 0.3)
		var fl: OmniLight3D = a.light(h, Vector3(0, 0.8, 0), Color("#7fc8ff"), 0.9, 4.0, 60.0)
		troughs.append({"at": r.at(0, C.y, C.z) + d * 19.4, "dir": d, "full": true, "t": 0.0, "water": w, "light": fl})

func _cropped(part: float) -> ImageTexture:
	var img: Image = (load("res://assets/environments/ashen/names.png") as Texture2D).get_image()
	if img.is_compressed():
		img.decompress()
	var n := img.get_width()
	var q := int(n * part)
	var out := img.get_region(Rect2i((n - q) / 2, (n - q) / 2, q, q))
	out.generate_mipmaps()
	return ImageTexture.create_from_image(out)

## The nearest trough a body at p is standing in, or -1.
func trough_at(p: Vector3) -> int:
	for i in troughs.size():
		var q: Dictionary = troughs[i]
		if not q["full"] or rings[2]["gone"]:
			continue
		var d: Vector3 = p - q["at"]
		var along := absf(d.dot(q["dir"]))
		var side := absf(d.dot((q["dir"] as Vector3).cross(Vector3.UP)))
		if along < 3.6 and side < 2.7:
			return i
	return -1

func drain(i: int) -> void:
	var q: Dictionary = troughs[i]
	q["full"] = false
	q["t"] = 0.0
	(q["water"] as Node3D).visible = false
	(q["light"] as OmniLight3D).visible = false

## Ring i (3 = the outermost) cracks, leans and goes.
func drop(i: int, warn := 2.4) -> void:
	var q: Dictionary = rings[i]
	if q["gone"]:
		return
	q["gone"] = true
	q["t"] = -warn
	g.play_rumble()

func floor_out() -> float:      # how far from the middle there is still something to stand on
	for i in [3, 2, 1]:
		if not rings[i]["gone"] or float(rings[i]["t"]) < 0.0:
			return float(rings[i]["out"])
	return 9.0

func reset() -> void:
	for q in rings:
		q["gone"] = false
		q["t"] = 0.0
		var n: Node3D = q["node"]
		n.position.y = C.y
		n.rotation = Vector3.ZERO
		a.gone(n, false)
	for q in troughs:
		q["full"] = true
		(q["water"] as Node3D).visible = true
		(q["light"] as OmniLight3D).visible = true

## The floor it was fought on is gone. Two bridges come down on chains from the walls, one each way.
func _ways() -> void:
	for s in [-1.0, 1.0]:
		var h: Node3D = a.holder(self, "Way%d" % ways.size())
		a.causeway(h, r.at(0, C.y - 0.02, C.z + s * 8.2), r.at(0, C.y - 0.02, C.z + s * 24.5), 5.4)
		if s > 0.0:
			a.disc(h, r.at(0, C.y - 0.01, C.z + 27.0), 7.5, 1.4, a.m("floor_dark"))
		else:
			a.slab(h, r.at(0, C.y - 0.02, C.z - 27.0), Vector3(7.0, 1.2, 7.0), "ae_floor_dark")
		for x in [-2.9, 2.9]:
			a.chain(h, r.at(x, C.y + 0.4, C.z + s * 16.0), r.at(x, C.y + 26.0, C.z + s * 16.0), 0.0, 0.4)
		ways.append(h)
	# the mouth of the furnace under his throne, and what is cut over it
	for x in [-2.6, 2.6]:
		a.block(self, r.at(x, C.y, C.z + 23.8), Vector3(1.0, 2.5, 1.2), "ae_obsidian")
	a.slab(self, r.at(0, C.y + 3.3, C.z + 23.8), Vector3(6.4, 1.6, 1.3), "ae_obsidian")
	var t := Label3D.new()
	t.text = "THE WORLD CANNOT BE SAVED\nBY KEEPING IT FROM CHANGING"
	t.font_size = 64
	t.font = preload("res://scripts/ui/hud.gd").font()
	t.pixel_size = 0.0052
	t.modulate = Color("#d9b27c")
	t.outline_modulate = Color("#1a0d08")
	t.position = r.at(0, C.y + 2.5, C.z + 23.12)
	t.rotation_degrees.y = 180.0
	add_child(t)
	coals = a.fire(self, r.at(0, C.y + 0.1, C.z + 24.2), 1.5, 2.6)
	r.interact(self, r.at(0, C.y, C.z + 21.8), "Put Varynth into", "the quiet furnace", func(_gm): _edge(), {"id": "citadel:edge", "radius": 3.0, "color": Color("#ff9a50"),
		"condition": func(): return GameState.has_flag("boss.tyrant.choice_made") and not GameState.has_flag("ability.ember_edge")})

var coals: Node3D
func _edge() -> void:
	var done := func():
		if GameState.has_flag("ability.ember_edge"):
			return
		GameState.set_flag("ability.ember_edge")
		g.show_toast("EMBER EDGE.  Hold Q and press R: for ten seconds Varynth burns. It bites deeper, melts what is sealed, and sets fire to what grows.", Color("#ffb070"), 9.0)
		Quests.evaluate()
		r.refresh_from_state()
		g.save_now("")
	if g.story == null or not g.story.scene("ember_edge", done):
		done.call()

## The fight is over (ashen_tyrant.gd). He is on his knees at p.
func sorn_down(p: Vector3, f: Vector3) -> void:
	var o: Vector3 = (p - r.at(0, C.y, C.z)) * Vector3(1, 0, 1)
	sorn_at = r.at(0, C.y, C.z) + o.limit_length(5.6)
	sorn_dir = f
	refresh()
	if g.story != null:
		g.story.after(0.05, func(): g.story.scene("tyrant_end", Callable(), true))

func _kneel(kind: String, clip: String) -> void:
	if kneeling != null and is_instance_valid(kneeling):
		kneeling.queue_free()
	kneeling = preload("res://scripts/story/actor.gd").new()
	add_child(kneeling)
	if not kneeling.setup(kind):
		kneeling.queue_free()
		kneeling = null
		return
	kneeling.at(sorn_at, atan2(-sorn_dir.x, -sorn_dir.z))
	if clip == "":
		kneeling.kneel()
		kneeling.bow(0.35)
	else:
		kneeling.work()
	r.interact(kneeling, Vector3(-0.9, 0.1, -1.0), "Do", "what he asked", func(_gm): _choose(true), {"id": "sorn:give", "radius": 2.2, "color": Color("#ff6a4a"), "condition": func(): return not GameState.has_flag("boss.tyrant.choice_made")})
	r.interact(kneeling, Vector3(0.9, 0.1, -1.0), "Leave him", "to his names", func(_gm): _choose(false), {"id": "sorn:leave", "radius": 2.2, "color": Color("#ffe0b0"), "condition": func(): return not GameState.has_flag("boss.tyrant.choice_made")})
	r.interact(kneeling, Vector3(0, 0.1, -1.0), "Speak to", "Hadric Sorn", func(_gm): _speak(), {"id": "sorn:speak", "radius": 2.4, "color": Color("#ffe0b0"), "condition": func(): return GameState.has_flag("boss.tyrant.spared")})

var _said := 0
func _speak() -> void:
	if g.story == null:
		return
	var l: Array = [["SORN", "Have you asked anybody yet?"], ["SORN", "Mind the wet ones. The dust hasn't been blown out."], ["SORN", "My soldiers will let you by. I've told them what you are. They were very sorry."]]
	g.story.talk("", [l[_said % 3]], 0.0)
	_said += 1

func _choose(give: bool) -> void:
	if GameState.has_flag("boss.tyrant.choice_made"):
		return
	var done := func():
		if GameState.has_flag("boss.tyrant.choice_made"):
			return
		GameState.set_flag("boss.tyrant.killed" if give else "boss.tyrant.spared")
		GameState.set_flag("boss.tyrant.choice_made")
		r.give("quest.s_chisel", 1)
		r.refresh_from_state()
		_lower_ways()
		Quests.evaluate()
		g.save_now("")
	if g.story == null or not g.story.scene("sorn_given" if give else "sorn_left", done):
		done.call()

func _lower_ways() -> void:
	g.play_rumble()
	for h in ways:
		a.gone(h, false)
		h.position.y = 18.0
		var tw := create_tween()
		tw.tween_property(h, "position:y", 0.0, 3.6).set_trans(Tween.TRANS_SINE)
	g.show_toast("On the walls, men with covered faces let down two bridges. None of them says anything.", Color("#ffd9b0"), 6.0)

func refresh() -> void:
	if GameState.has_flag("boss.tyrant.defeated"):
		var chosen := GameState.has_flag("boss.tyrant.choice_made")
		if sorn_at == Vector3.INF:
			sorn_at = r.at(0, C.y, C.z + 3.0)
		if GameState.has_flag("boss.tyrant.killed"):
			if is_instance_valid(kneeling):
				kneeling.queue_free()
			kneeling = null
		elif kneeling == null or chosen != bool(kneeling.get_meta("chosen", false)):
			_kneel("sorn_bare", "Fixing_Kneeling" if chosen else "")
			if kneeling != null:
				kneeling.set_meta("chosen", chosen)
		for i in [1, 2, 3]:
			rings[i]["gone"] = true
			rings[i]["t"] = 9.0
			a.gone(rings[i]["node"], true)
		for h in ways:
			a.gone(h, not chosen)
	else:
		for h in ways:
			a.gone(h, true)
	if coals != null:
		coals.visible = not GameState.has_flag("boss.tyrant.choice_made")
	var down := GameState.has_flag("citadel.bridge")
	span.position.y = 0.0 if down else 21.0
	a.gone(span, false)
	if not down:
		for c in span.find_children("*", "CollisionShape3D", true, false):
			(c as CollisionShape3D).set_deferred("disabled", true)
	if GameState.has_flag("boss.tyrant.defeated") and not gates:
		gates = true
		for i in 2:
			(hall_door.get_child(i) as Node3D).rotation_degrees.y = (-1.0 if i == 0 else 1.0) * 96.0

func tick(delta: float) -> void:
	for i in rings.size():
		var q: Dictionary = rings[i]
		if not q["gone"]:
			continue
		var was: float = q["t"]
		q["t"] = was + delta
		var n: Node3D = q["node"]
		if was < 0.0:
			n.position.y = C.y + sin(was * 60.0) * 0.02
			if q["t"] >= 0.0:
				for c in n.find_children("*", "CollisionShape3D", true, false):
					(c as CollisionShape3D).set_deferred("disabled", true)
				g.cam_shake = maxf(g.cam_shake, 0.7)
				g.combat.sfx("slam", n.global_position, 3.0, 0.5)
		elif was < 3.0:
			var t: float = q["t"]
			n.position.y = C.y - 14.0 * pow(minf(t / 1.9, 1.0), 2.0)
			n.rotation.x = 0.05 * t
			n.rotation.z = 0.035 * t * (1.0 if i % 2 else -1.0)
			if t > 2.0:
				n.visible = false
	lava_glow.light_energy = lerpf(lava_glow.light_energy, 0.6 + 1.5 * rings.filter(func(q): return q["gone"]).size(), delta)
	for q in troughs:
		if not q["full"]:
			q["t"] = float(q["t"]) + delta
			if q["t"] > 13.0:
				q["full"] = true
				(q["water"] as Node3D).visible = true
				(q["light"] as OmniLight3D).visible = true
	var p: Vector3 = g.player.global_position
	if gates and g.current_encounter.is_empty() and not GameState.has_flag("boss.tyrant.defeated") and p.y > 30.0 and Vector2(p.x, p.z - r.Z0 - C.z).length() < 21.0 and g.can_travel():
		if g.story != null and g.story.before("tyrant"):
			return
		g.start_encounter("tyrant")
