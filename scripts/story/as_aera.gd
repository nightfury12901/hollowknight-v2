extends Node
## Chapter 6, Scene 4: the opening again, and somebody else's breath. For these few minutes the player's keys move Aera. She follows her
## brother up the road and must not be seen by him; she writes in the book; and she finds the places where he fell, which are the places
## where this player's Kael really has died (story.gd died()).

const Actor := preload("res://scripts/story/actor.gd")
var g
var s                   # story.gd
var w                   # frost/wrong.gd
var done: Callable
var her
var him
var back := Vector3.ZERO
var back_yaw := 0.0
var leg := 0
var stand := 0.0
var part := 0            # 0 following, 1 the book, 2 the snow, 3 over
var seen := 0
var wrote := {}
var bodies: Array = []
var pts: Array = []
var _made: Array = []
var _was := Vector3.ZERO
var _gait := ""
var t := 0.0

func begin(story, where, done_: Callable) -> void:
	s = story
	g = s.g
	w = where
	done = done_
	name = "AsAera"
	back = g.player.global_position
	back_yaw = g.player.rotation.y
	g._place_player(w.r.on(w.START.x - 6.0, w.START.z + 1.0) + Vector3.UP * 1.0, PI)
	g.player.visible = false
	g.set_meta("as_aera", true)
	her = Actor.new()
	g.world_root.add_child(her)
	her.setup("aera")
	him = Actor.new()
	g.world_root.add_child(him)
	him.setup("kael")
	_red(him)
	pts = w.HIS.map(func(e): return w.r.on(e[0], e[1]))
	him.at(w.r.on(w.START.x, w.START.z), PI)
	him.play("LayToIdle", 0.0, 0.7, false)
	stand = 4.2
	_was = g.player.global_position
	_say("AERA", "Up you get.", 2.6)

func _say(who: String, words: String, secs := 3.0) -> void:
	if g.subs != null:
		g.subs.say(who, words, secs)

## A torn red cape on a body that has none of its own: hung from the shoulders, or lying where he lies.
static func _red(n) -> void:
	if n == null or n.sk == null:
		return
	var hook := BoneAttachment3D.new()
	hook.bone_name = "spine_03" if n.sk.find_bone("spine_03") >= 0 else "neck_01"
	n.sk.add_child(hook)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var at := func(i: int, j: int) -> Vector3:
		var v := i / 14.0
		var u := j / 12.0 - 0.5
		var tear := 0.10 * absf(sin(j * 2.3)) * (1.0 if i == 14 else 0.0)
		return Vector3(u * lerpf(0.42, 0.86, v), 0.16 - 1.18 * v + tear, 0.15 + 0.10 * v + 0.035 * sin(u * 19.0) * v)
	for i in 14:
		for j in 12:
			for q in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i, j + 1]]:
				st.set_smooth_group(0)
				st.add_vertex(at.call(q[0], q[1]))
	st.index()
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("#5c0f12")
	m.roughness = 0.92
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	hook.add_child(mi)
	var rest: Transform3D = n.sk.get_bone_global_rest(n.sk.find_bone(hook.bone_name))
	var turn_: Basis = (n.global_basis.orthonormalized().inverse() * n.sk.global_basis.orthonormalized()).inverse()
	mi.transform = rest.affine_inverse() * Transform3D(turn_, rest.origin)

func _process(delta: float) -> void:
	if part == 3 or g.is_paused or not is_instance_valid(her):
		return
	t += delta
	g.player_health = 100.0
	# she goes where the player's body goes
	var p: Vector3 = g.player.global_position + Vector3.DOWN * 0.95
	var v: Vector3 = (p - _was) / maxf(delta, 0.001)
	_was = p
	her.global_position = p
	var flat := Vector2(v.x, v.z).length()
	if flat > 0.4:
		her.global_rotation.y = lerp_angle(her.global_rotation.y, atan2(-v.x, -v.z), minf(1.0, delta * 9.0))
	var want := "Idle" if flat < 0.4 else "Walk_Loop" if flat < 3.4 else "Jog_Fwd_Loop"
	if want != _gait:
		_gait = want
		her.play(want, 0.25)
	if part == 0:
		_lead(delta, p)
	elif part == 1 and p.z - w.r.Z0 > w.STONE.y + 30.0:      # past it: it is not a thing she would walk by
		_say("AERA", "Book, Aera.", 2.0)
		g._place_player(w.r.on(w.STONE.x - 2.4, w.STONE.y - 3.0) + Vector3.UP, PI)
	# the road has two ends, and snow on either side of it
	var x := p.x
	if x < -178.0 or x > -142.0 or p.z - w.r.Z0 < 373.0 or p.z - w.r.Z0 > 498.0:
		g._place_player(w.r.on(clampf(x, -172.0, -148.0), clampf(p.z - w.r.Z0, 380.0, 490.0)) + Vector3.UP, g.player.rotation.y)

func _lead(delta: float, p: Vector3) -> void:
	var d: float = p.distance_to(him.global_position)
	if stand > 0.0:
		stand -= delta
		if stand <= 0.0 and leg < pts.size():
			him.play("Walk_Loop", 0.4)
	elif leg < pts.size():
		var to: Vector3 = pts[leg]
		var way: Vector3 = (to - him.global_position) * Vector3(1, 0, 1)
		if way.length() < 0.3:
			stand = float(w.HIS[leg][2])
			if stand > 0.0:
				him.play("Idle_Talking_Loop" if leg == 2 else "Interact" if leg == 4 else "Idle_Loop", 0.4, 1.0, leg != 4)
				if leg == 2:
					him.face(w.r.on(-169, 424))
					_say("", "He is talking to somebody. There is nobody there.", 4.2)
			leg += 1
		elif d < 26.0 or way.length() > 0.0 and leg < 4:
			him.face(to)
			var q: Vector3 = him.global_position + way.normalized() * minf(way.length(), 1.75 * delta)
			him.global_position = Vector3(q.x, w.r.terrain.height_at(q.x, q.z) + 0.05, q.z)
	if d < 6.0 and t > 5.0:      # he looks round
		seen += 1
		g.combat.sfx("wind", p, 0.0, 1.4)
		him.play("Idle_Loop", 0.2)
		him.face(p)
		stand = 1.6
		_say("AERA", ["Don't. He'll only stop.", "Too near. You always go too near.", "Aera."][mini(seen - 1, 2)], 2.4)
		var away: Vector3 = ((p - him.global_position) * Vector3(1, 0, 1)).normalized() * 13.0
		g.fade_rect.color.a = 1.0
		g.fade_rect.create_tween().tween_property(g.fade_rect, "color:a", 0.0, 0.8)
		g._place_player(him.global_position + away + Vector3.UP, atan2(away.x, away.z))
		_was = g.player.global_position + Vector3.DOWN * 0.95
	if leg >= 6 or leg == 5 and stand <= 0.0 and him.global_position.z - w.r.Z0 > w.STONE.y + 9.0:
		part = 1
		him.fade(0.0, 2.0)
		var n = w.r.interact(w, w.r.on(w.STONE.x - 0.4, w.STONE.y - 0.9), "Write in", "the book", func(_g): _write_first(), {"id": "wrong:book", "radius": 2.8, "color": Color("#ffce8a"), "condition": func(): return part == 1})
		_made.append(n)

func _write_first() -> void:
	part = -1
	her.hold("Fixing_Kneeling", 0.4, 0.3)
	_gait = "x"
	g.motion_lock = true
	_say("", "She writes:  *His laugh.*", 3.0)
	_say("", "She reads it again, slower.", 2.4)
	_say("AERA", "What laugh?", 2.6)
	s.after(8.4, func():
		g.motion_lock = false
		_snow())

func _land(z: float) -> String:
	for e in [[3050.0, "Under it all"], [2250.0, "In the snow"], [1450.0, "In the drowned streets"], [650.0, "In the ash"], [-9999.0, "On the old roads"]]:
		if z > float(e[0]):
			return e[1]
	return ""

func _snow() -> void:
	part = 2
	var f := FileAccess.open("res://data/story/ledger.json", FileAccess.READ)
	var each: Array = JSON.parse_string(f.get_as_text())["each"]
	var before: Array = JSON.parse_string(FileAccess.get_file_as_string("res://data/story/ledger.json"))["before"]
	var spots: Array = GameState.flags.get("story.fell_at", [])
	var n := clampi(spots.size(), 3, w.FELL.size())
	var total := int(GameState.get_flag("story.deaths", 0))
	_say("AERA", "Where did you get to?", 2.6)
	for i in n:
		var at: Vector3 = w.r.on(w.FELL[i][0], w.FELL[i][1], 0.04)
		var b = Actor.new()
		g.world_root.add_child(b)
		b.setup("kael")
		_red(b)
		b.at(at, 1.3 * i + 0.4)
		b.hold("Death01", 0.98)
		_made.append(b)
		var real := i < spots.size()
		var place := _land(float(spots[spots.size() - 1 - i][2])) if real else "Before"
		var line: String = each[(total - 1 - i) % each.size()] if real else before[(3 * i + 1) % before.size()]
		var it = w.r.interact(w, at + Vector3(0.5, 0, 0.6), "Write", "the line", func(_g): _write(i, n, place, line), {"id": "wrong:fell%d" % i, "radius": 2.6, "color": Color("#ffce8a"), "condition": func(): return part == 2 and not wrote.has(i)})
		_made.append(it)

func _write(i: int, n: int, place: String, line: String) -> void:
	wrote[i] = true
	her.hold("Fixing_Kneeling", 0.4, 0.3)
	_gait = "x"
	g.subs.clear()
	_say("", place + ".", 1.6)
	_say("", "*" + line + "*", 3.4)
	if wrote.size() == n:
		_say("AERA", "There. Come on. Up you get.", 3.0)
		part = 4
		s.after(8.0, finish)

func finish() -> void:
	if part == 3:
		return
	part = 3
	g.motion_lock = true
	g.fade_transition(func() -> void:
		for n in _made + [her, him]:
			if is_instance_valid(n):
				n.queue_free()
		g.player.visible = true
		g.remove_meta("as_aera")
		g._place_player(back, back_yaw)
		g.motion_lock = false
		s.after(0.4, func():
			done.call()
			queue_free()))
