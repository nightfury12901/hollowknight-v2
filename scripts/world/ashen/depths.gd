extends Node3D
## The Furnace Depths: the caves under the citadel, reached by the chain-lift at the bridgehead once all three forges turn.
## Slabs that will not bear you twice, platforms on chains, a sluice that pours its own bridge, a door only heat will open, and a way up under the gate.

var r
var k
var g
var a

const Y := -38.0                # where one walks
const LAVA := -46.0
var slabs: Array = []            # {"n", "t", "y", "state"}
var swings: Array = []           # [body, a, b, period, phase]
var bridge: Array = []
var bridge_t := 0.0
var pour: MeshInstance3D
var door: Node3D
var door_t := 0.0
var door_pour: MeshInstance3D
var vents: Array = []
var crucible: Node3D
var crucible_t := 0.0
var clock := 0.0
var lift_up: Node3D
var stranded := 0.0
var lift_down: Node3D

func open() -> bool: return GameState.has_flag("forge.3")

func build() -> void:
	_heads()
	_shell()
	a.sheet(self, r.at(0, LAVA, 430), Vector2(150, 160), "lava", {"flow": Vector2(0.3, 0.12), "size": 0.12, "gain": 1.1})
	k.collider(self, Vector3(170, 1, 190), r.at(0, LAVA - 2.0, 430))      # something at the bottom, so that the fire decides where he wakes and not the fall
	# one: where the lift lands
	a.stack(self, r.at(0, Y, 372), 8.0, 16.0, 1)
	a.stack(self, r.at(-30, Y, 396), 7.0, 16.0, 2)
	a.stack(self, r.at(0, Y, 414), 9.0, 16.0, 3)
	a.stack(self, r.at(33, Y, 432), 7.5, 16.0, 4)
	a.stack(self, r.at(24, Y + 2.0, 462), 8.0, 18.0, 5)
	a.stack(self, r.at(-8, Y + 2.0, 482), 11.0, 18.0, 6)
	a.stack(self, r.at(-52, Y + 1.0, 412), 5.0, 16.0, 7)
	for e in [[0, 372, 1.6], [-30, 396, 1.4], [0, 414, 1.8], [33, 432, 1.4], [24, 462, 1.4], [-8, 482, 1.8]]:
		var y: float = Y + (2.0 if e[1] > 450 else 0.0)
		a.light(self, r.at(e[0], y + 5.5, e[1]), Color("#ff9a5a"), e[2], 17.0, 90.0)
	for e in [[-5, 368], [5, 368], [-34, 400], [6, 418], [37, 428], [29, 466], [-14, 488], [-2, 489]]:
		a.piece(self, "lamp", r.at(e[0], Y + (2.0 if e[1] > 450 else 0.0), e[1]))
	for e in [[-30, 372, 7, 11], [26, 398, 6, 5], [-22, 430, 6, 9], [54, 446, 7, 3], [4, 446, 5, 7], [-40, 462, 8, 2], [-60, 440, 6, 4], [52, 410, 6, 6]]:      # rock that goes on up into the dark
		a.crag(self, r.at(e[0], LAVA - 4.0, e[1]), e[3] * 40.0, Vector3(0.14, 0.5, 0.14) * e[2] * 0.5)
	_slabs()
	_swings()
	_pour()
	_door()
	_far()
	r.waystone(self, r.at(-5.5, Y, 374), 150.0, "The Furnace Depths")
	r.record(self, r.at(5.4, Y, 375), "s_depths", "stone", 210.0)

## The chain-lift in the bridgehead, and the one that comes up beneath the gate.
func _heads() -> void:
	var top: Vector3 = r.at(-9, 26.0, 250)
	a.piece(self, "gantry", top + Vector3(0, 0, 0), 90.0, {"s": 0.55, "solid": false})
	lift_down = a.holder(self, "LiftDown", top)
	a.disc(lift_down, Vector3(0, 0.14, 0), 2.6, 0.4, a.m("dark"))
	a.chain(self, top + Vector3(0, 8, 0), top + Vector3(0, 0.6, 0), 0.0, 0.3)
	r.interact(self, top + Vector3(3.0, 0.1, 0), "Ride", "the chain-lift down into the Furnace Depths", func(_gm): _ride(r.at(0, Y + 0.95, 376), PI, "The Furnace Depths"), {"id": "depths:down", "radius": 3.2, "color": Color("#ffb070"),
		"condition": func(): return open(), "blocked": func(): return "The chain hangs slack. It ran off the Black Anvil, when the Black Anvil ran." if not open() else ""})
	a.piece(self, "gantry", r.at(0, Y, 368.0), 0.0, {"s": 0.6, "solid": false})
	r.interact(self, r.at(0, Y, 371), "Ride", "the chain-lift up to the bridgehead", func(_gm): _ride(r.at(-5, 27.0, 250), -PI * 0.5, ""), {"id": "depths:back", "radius": 3.0, "color": Color("#ffb070")})

func _ride(to: Vector3, yaw: float, label: String) -> void:
	g.play_rumble()
	g.motion_lock = true
	g.fade_transition(func():
		g._place_player(to, yaw)
		g.last_safe_pos = to
		r._safe = to
		g.motion_lock = false
		if label != "":
			g.set_checkpoint(to, yaw, label), 0.9)

func _shell() -> void:      # the cave, seen from inside
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nz := FastNoiseLite.new()
	nz.seed = 19
	nz.frequency = 0.045
	var na := 56
	var nl := 40
	var at := func(i: int, j: int) -> Vector3:
		var t := j / float(nl)
		var e := pow(maxf(0.0, sin(PI * clampf(t, 0.0, 1.0))), 0.28)
		var an := TAU * (i % na) / na
		var c := cos(an)
		var s := sin(an)
		var sq := 1.0 / pow(pow(absf(c), 3.2) + pow(absf(s), 3.2), 1.0 / 3.2)
		var q := Vector3(c * sq * 68.0 * e, -33.0 + s * sq * 22.0 * e, lerpf(354.0, 506.0, t))
		var n := nz.get_noise_3d(q.x, q.y * 1.4, q.z) * 13.0 + nz.get_noise_3d(q.x * 3.7, q.y * 4.0, q.z * 3.7) * 3.4
		return q + Vector3(-c, -s, 0) * n
	for j in nl:
		for i in na:
			for v in [at.call(i, j), at.call(i + 1, j + 1), at.call(i, j + 1), at.call(i, j), at.call(i + 1, j), at.call(i + 1, j + 1)]:
				st.set_smooth_group(-1)
				st.add_vertex(v)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = a.m("crag")
	mi.position = r.at(0, 0, 0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(mi)
	for e in [[-58, 384, -20, 1, 0, 7], [60, 424, -18, -1, 0, 8], [-30, 498, -18, 0, -1, 7], [16, 360, -20, 0, 1, 5]]:
		a.lavafall(self, r.at(e[0], e[2], e[1]), LAVA, Vector3(e[3], 0, e[4]), e[5])
		a.light(self, r.at(e[0] + e[3] * 6.0, LAVA + 8.0, e[1] + e[4] * 6.0), Color("#ff6a28"), 3.2, 28.0, 120.0)

# ------------------------------------------------------------------ slabs that remember being stood on
func _slabs() -> void:
	var p0 := Vector2(-6.2, 377.2)
	var p1 := Vector2(-24.6, 391.4)
	for i in 5:
		var q := p0.lerp(p1, (i + 0.5) / 5.0) + Vector2(1.1, 1.4) * (1.0 if i % 2 else -1.0)
		var h: Node3D = a.holder(self, "Slab%d" % i, r.at(q.x, Y, q.y))
		a.stack(h, Vector3.ZERO, 2.3, 2.4, 20 + i)
		slabs.append({"n": h, "t": 0.0, "state": "still"})

func _tick_slabs(delta: float, p: Vector3) -> void:
	for s in slabs:
		var n: Node3D = s["n"]
		var on: bool = Vector2(p.x - n.position.x, p.z - n.position.z).length() < 2.5 and absf(p.y - 0.9 - n.position.y) < 0.5
		s["t"] += delta
		match s["state"]:
			"still":
				if on:
					s["state"] = "shake"
					s["t"] = 0.0
					g.combat.sfx("stone_shift", n.position, -3.0, 1.3)
			"shake":
				n.rotation.z = sin(s["t"] * 46.0) * 0.012
				if s["t"] > 1.4:
					s["state"] = "fall"
					s["t"] = 0.0
					a.gone(n.get_child(0), false)
			"fall":
				n.position.y = Y - 8.5 * pow(minf(s["t"] / 1.3, 1.0), 2.0)
				if s["t"] > 4.5:
					s["state"] = "rise"
					s["t"] = 0.0
			"rise":
				n.position.y = lerpf(Y - 8.5, Y, smoothstep(0.0, 1.0, s["t"] / 1.6))
				n.rotation.z = 0.0
				if s["t"] > 1.6:
					n.position.y = Y
					s["state"] = "still"

# ------------------------------------------------------------------ platforms on chains
func _swings() -> void:
	for e in [[Vector2(-20.5, 401.4), Vector2(-11.9, 406.7), 7.0, 0.0], [Vector2(-37, 402), Vector2(-46, 408.6), 7.4, 1.5]]:
		var b := AnimatableBody3D.new()
		b.sync_to_physics = true
		b.position = r.at(e[0].x, Y, e[0].y)
		add_child(b)
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = Vector3(4.4, 0.4, 4.4)
		cs.shape = bx
		cs.position.y = -0.2
		b.add_child(cs)
		a.slab(b, Vector3.ZERO, Vector3(4.4, 0.4, 4.4), "ae_wood", 0.0, false)
		for s in [-1.0, 1.0]:
			a.slab(b, Vector3(s * 2.1, 0.16, 0), Vector3(0.26, 0.5, 4.6), "ae_dark", 0.0, false)
			for z in [-1.9, 1.9]:
				a.chain(b, Vector3(s * 1.95, 0.1, z), Vector3(s * 0.7, 17.0, z * 0.3), 0.0, 0.24)
		swings.append([b, r.at(e[0].x, Y, e[0].y), r.at(e[1].x, Y, e[1].y), e[2], e[3]])
	# the second one goes nowhere useful, which is why there is something at the end of it
	a.cache(self, r.at(-53, Y + 1.0, 414), 100.0, "s_depths", {"mat.ember_glass": 2, "consumable.ember_draught": 1}, 90, "a paymaster's chest")
	r.record(self, r.at(-54.4, Y + 1.0, 409.6), "s_depths_hidden", "note", 60.0)

func _tick_swings() -> void:
	for s in swings:
		var t := 0.5 - 0.5 * cos(TAU * (clock + float(s[4])) / float(s[3]))
		(s[0] as AnimatableBody3D).position = (s[1] as Vector3).lerp(s[2], smoothstep(0.08, 0.92, t))

# ------------------------------------------------------------------ the bridge that has to be poured
func _pour() -> void:
	var from := Vector2(8.4, 417.4)
	var to := Vector2(26.4, 428.6)
	for i in 7:
		var q := from.lerp(to, (i + 0.5) / 7.0)
		var h: Node3D = a.holder(self, "Poured%d" % i, r.at(q.x, Y - 0.05, q.y))
		var m: MeshInstance3D = a.stack(h, Vector3.ZERO, 2.1, 1.6, 40 + i)
		m.material_override = a._surf("lava", {"cool": 1.0, "size": 0.35, "gain": 1.4}).duplicate()
		a.gone(h, true)
		bridge.append([h, m])
	pour = a.lavafall(self, r.at(16.5, Y + 15.0, 427.0), LAVA, Vector3(0.4, 0, -0.9).normalized(), 3.2)
	pour.visible = false
	a.block(self, r.at(-4.6, Y, 419.6), Vector3(0.5, 1.2, 0.5), "ae_dark")
	a.lever(self, r.at(4.4, Y, 419.8), 140.0, "Open", "the sluice over the gap", func(_gm): _open_pour(), {"id": "depths:pour", "radius": 2.6, "condition": func(): return bridge_t <= 0.0})
	a.chain(self, r.at(4.4, Y + 2.0, 419.8), r.at(14.0, Y + 14.0, 428.0), 1.0, 0.2)
	# above the middle rock hangs a crucible for whoever gathers under it
	crucible = a.holder(self, "Crucible", r.at(0, Y + 10.0, 411))
	a.piece(crucible, "crucible", Vector3(0, -3.0, 0), 90.0, {"solid": false, "s": 0.7})
	a.chain(crucible, Vector3(0, 1.4, 0), Vector3(0, 9, 0), 0.0, 0.4)
	a.lever(self, r.at(-6.2, Y, 417.6), 220.0, "Tip", "the crucible over the rock", func(_gm): _tip(), {"id": "depths:tip", "radius": 2.4, "condition": func(): return crucible_t <= 0.0})

func _open_pour() -> void:
	bridge_t = 20.0
	pour.visible = true
	g.play_rumble()

func _tick_pour(delta: float) -> void:
	if bridge_t <= 0.0:
		return
	var was := bridge_t
	bridge_t -= delta
	var t := 20.0 - bridge_t      # 0-2.2 pours, 2.2-3.4 sets, holds to 17, cracks to 20
	if was > 17.8 and bridge_t <= 17.8:
		pour.visible = false
	for i in bridge.size():
		var h: Node3D = bridge[i][0]
		var m := (bridge[i][1] as MeshInstance3D).material_override as ShaderMaterial
		var up := smoothstep(0.3 + i * 0.18, 1.6 + i * 0.18, t)
		h.visible = t < 20.0 and up > 0.02
		h.position.y = Y - 0.05 - 3.0 * (1.0 - up)
		m.set_shader_parameter("cool", smoothstep(2.0, 3.6, t) * (1.0 - 0.7 * smoothstep(15.0, 18.0, t)))
		if t > 17.6 + i * 0.22:
			h.position.y = Y - 0.05 - 12.0 * pow(minf(t - 17.6 - i * 0.22, 1.0), 2.0)
	if t > 3.2 and t - delta <= 3.2:
		for b in bridge:
			a.gone(b[0], false)
	if t > 14.8 and t - delta <= 14.8:
		g.show_toast("The new rock ticks as it cools. It will not last.")
		g.combat.sfx("stone_shift", bridge[3][0].global_position, 0.0, 1.4)
	if t > 17.6 and t - delta <= 17.6:
		for b in bridge:
			a.gone(b[0], true)
			(b[0] as Node3D).visible = true
	if bridge_t <= 0.0:
		for b in bridge:
			(b[0] as Node3D).visible = false

func _tip() -> void:
	crucible_t = 14.0
	var c: Vector3 = r.at(0, Y, 411)
	var tw := create_tween()
	tw.tween_property(crucible, "rotation_degrees:z", 74.0, 0.7).set_ease(Tween.EASE_IN)
	tw.tween_interval(1.6)
	tw.tween_property(crucible, "rotation_degrees:z", 0.0, 2.0)
	g.combat.fx.danger_disc(c + Vector3(0, 0.1, 0), 4.2, 0.9, true)
	get_tree().create_timer(0.9).timeout.connect(func():
		var f: MeshInstance3D = a.lavafall(self, c + Vector3(0, 9.0, 0.5), Y, Vector3(0, 0, -1), 2.4)
		var pool: MeshInstance3D = a.sheet(self, c + Vector3(0, 0.08, 0), Vector2(7.4, 7.4), "lava", {"gain": 1.4, "size": 0.4})
		g.cam_shake = maxf(g.cam_shake, 0.4)
		g.combat.sfx("slam", c, 1.0, 0.8)
		for q in g.combat_dir.foes:
			if is_instance_valid(q.body) and q.state != "dead" and Vector2(q.body.global_position.x - c.x, q.body.global_position.z - c.z).length() < 4.4 and absf(q.body.global_position.y - Y) < 3.0:
				q.hit({"dmg": 140.0, "poise": 120.0, "dir": Vector3.UP, "str": "heavy", "msg": "MOLTEN", "pos": q.body.global_position + Vector3.UP, "knock": 2.0})
		var p: Vector3 = g.player.global_position
		if Vector2(p.x - c.x, p.z - c.z).length() < 3.9 and absf(p.y - 0.9 - Y) < 1.0:
			g.hazard_damage(24.0, "UNDER THE CRUCIBLE")
		get_tree().create_timer(1.4).timeout.connect(func():
			f.queue_free()
			var t2 := create_tween()
			t2.tween_property(pool, "scale", Vector3(0.05, 1, 0.05), 1.6)
			t2.tween_callback(pool.queue_free)))

# ------------------------------------------------------------------ the door that wants warming
func _door() -> void:
	var c: Vector3 = r.at(30.6, Y, 441.0)
	# a rib of rock with a passage through it, from the fourth rock to the fifth
	a.causeway(self, r.at(31.4, Y, 438.6), r.at(26.2, Y + 2.0, 455.0), 5.0)
	a.piece(self, "gate", c + Vector3(-0.2, -0.4, 0.6), 17.0, {"s": Vector3(0.26, 0.30, 0.3), "solid": false})
	var b := Basis(Vector3.UP, deg_to_rad(17.0))
	for s in [-1.0, 1.0]:
		a.block(self, c + b * Vector3(s * 2.75, -0.4, 0.6), Vector3(2.0, 6.0, 1.6), "ae_ashlar_dark", 17.0)
	door = a.holder(self, "HeatDoor", c + Vector3(-0.2, 0, 0.6), 17.0)
	for s in [-1.0, 1.0]:
		a.slab(door, Vector3(s * 0.9, 4.2, 0), Vector3(1.78, 4.3, 0.4), "ae_bronze")
	door_pour = a.lavafall(self, c + Vector3(3.6, 12.0, 1.6), LAVA, Vector3(-0.3, 0, -1).normalized(), 2.0)
	door_pour.visible = false
	a.lever(self, r.at(37.0, Y, 436.4), 200.0, "Turn", "the fire onto the bronze door", func(_gm): _heat(), {"id": "depths:heat", "radius": 2.6, "condition": func(): return door_t <= 0.0})
	for i in 3:
		var q: Vector3 = r.at(31.4, Y, 438.6).lerp(r.at(26.2, Y + 2.0, 455.0), 0.42 + 0.19 * i)
		var j: MeshInstance3D = a.beam(self, q + b * Vector3(-2.6, 0.2, 0), q + b * Vector3(2.6, 0.9, 0), 0.7, 1.0, Color("#ffd8c0"), 0.9)
		j.visible = false
		vents.append([j, q, i * 0.9])

func _heat() -> void:
	door_t = 14.0
	door_pour.visible = true
	g.play_rumble()
	g.show_toast("Bronze swells before stone does. The leaves begin to grind apart.")

func _tick_door(delta: float, p: Vector3) -> void:
	if door_t > 0.0:
		door_t -= delta
		door_pour.visible = door_t > 9.0
	var o := smoothstep(14.0, 11.5, door_t) * smoothstep(0.0, 2.0, door_t) if door_t > 0.0 else 0.0
	var i := 0
	for c in door.get_children():
		if c is Node3D and not c is Interactable:
			var s := -1.0 if i % 4 < 2 else 1.0
			(c as Node3D).position.x = s * (0.9 + 1.5 * o)
			i += 1
	for v in vents:
		var on := fposmod(clock + float(v[2]), 2.9) < 0.95
		(v[0] as Node3D).visible = on
		if on and Vector2(p.x - v[1].x, p.z - v[1].z).length() < 1.5 and absf(p.y - 0.9 - v[1].y) < 1.4:
			g.hazard_damage(9.0, "STEAM")

# ------------------------------------------------------------------ the far rocks, and up
func _far() -> void:
	a.causeway(self, r.at(17.2, Y + 2.0, 465.4), r.at(2.0, Y + 2.0, 476.6), 4.4)
	a.piece(self, "gantry", r.at(-8, Y + 2.0, 488.5), 0.0, {"s": 0.6, "solid": false})
	lift_up = a.holder(self, "LiftUp", r.at(-8, Y + 2.0, 487))
	a.disc(lift_up, Vector3(0, 0.12, 0), 2.6, 0.4, a.m("dark"))
	r.interact(self, r.at(-8, Y + 2.0, 484.6), "Ride", "the prisoners' lift, up under the gate", func(_gm): _ride(r.at(25, 30.95, 352), PI * 0.5, "The citadel court"), {"id": "depths:up", "radius": 3.0, "color": Color("#ffb070")})
	r.interact(self, r.at(28, 30.0, 352), "Ride", "the prisoners' lift down", func(_gm): _ride(r.at(-8, Y + 2.95, 482), 0.0, ""), {"id": "depths:up2", "radius": 2.6, "color": Color("#ffb070"), "condition": func(): return open()})
	a.disc(self, r.at(28, 30.12, 352), 2.4, 0.3, a.m("dark"))
	a.piece(self, "crucible", r.at(-15, Y + 2.0, 478), 40.0, {"s": 0.6})
	a.piece(self, "anvil", r.at(-2, Y + 2.0, 487.5), 70.0, {"s": 0.5})

func tick(delta: float) -> void:
	var p: Vector3 = g.player.global_position
	if p.y > -15.0:
		return
	clock += delta
	# A ledge on the flank of a rock, above the fire but below every way out: he is stranded there.
	stranded = stranded + delta if p.y < Y - 1.8 and (g.player as CharacterBody3D).is_on_floor() and absf(g.player.get_real_velocity().y) < 0.6 else 0.0
	crucible_t = maxf(0.0, crucible_t - delta)
	_tick_slabs(delta, p)
	_tick_swings()
	_tick_pour(delta)
	_tick_door(delta, p)

func steady(p: Vector3) -> bool:
	if p.y < Y - 1.8:
		return false      # a flank of the rock is nowhere to wake up
	for s in slabs + bridge.map(func(b): return {"n": b[0]}) + swings.map(func(b): return {"n": b[0]}):
		if Vector2(p.x - s["n"].position.x, p.z - s["n"].position.z).length() < 3.2:
			return false
	return true
