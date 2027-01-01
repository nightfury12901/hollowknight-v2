extends Node3D
## The Abyssal Palace. The terrace, the hall where the light has to be handed from ring to ring, and the Pearl Court, whose walls are the sea.

var r
var k
var g
var a
var front: Node3D
var hall_door: Node3D
var rings: Array = []            # {"n", "at", "to", "beam", "rot", "ok"}
var bells: Array = []            # the four court bells: {"at", "node", "t"}
var last_bell: Node3D            # the one that begins the night again
var ropes: Array = []
var wall: MeshInstance3D
var guests: Array = []
var gates := false
var _f := 0.0
var folk
var ring: Array = []
var tide

const Y := 14.4
const C := Vector3(0, 13.6, 432)

func build() -> void:
	r.water.put("court", Rect2(-31, 401.6, 62, 62), 13.62, 13.6, [], {"clear": 0.34, "glow": 0.10})
	_terrace()
	_hall()
	_court()
	refresh()

func _terrace() -> void:
	r.waystone(self, r.at(9, Y, 348), 200.0, "The Pearl Stair")
	for s in [-1.0, 1.0]:
		for i in 3:
			a.piece(self, "lamp" if false else "column", r.at(s * 3.6, 13.2 + i * 0.5, 300 + i * 7.0), 0.0, {"s": Vector3(0.42, 0.46, 0.42)})
		a.piece(self, "ringbearer", r.at(s * 14.0, Y, 324), 90.0 if s > 0 else 270.0, {"s": 1.25})
		a.piece(self, "ringbearer", r.at(s * 14.0, Y, 336), 90.0 if s > 0 else 270.0, {"s": 1.25})
		a.bays(self, r.at(s * 20.4, Y - 1.0, 316), r.at(s * 20.4, Y - 1.0, 344), ["blind", "arch", "blind"], 9.0, s > 0)
		a.block(self, r.at(s * 20.6, Y - 1.0, 330), Vector3(0.8, 6.4, 28.0), "ae_ashlar_dark")
		a.block(self, r.at(s * 12.6, Y - 1.0, 316), Vector3(16.6, 6.0, 0.8), "ae_ashlar_dark")
		a.light(self, r.at(s * 11.0, Y + 6.0, 330), Color("#ffd8a4"), 1.5, 12.0, 90.0)
		a.flag(self, r.at(s * 8.4, Y + 12.0, 343.2), 0.0, 2.0, 8.0)
	a.piece(self, "gate", r.at(0, Y - 0.5, 345), 0.0, {"s": 0.60, "vis": 900.0, "solid": false})
	for s in [-1.0, 1.0]:
		a.block(self, r.at(s * 20.6, Y - 1.0, 345), Vector3(33.0, 14.0, 2.4), "ae_ashlar_dark")
		a.face(self, s * 11.5, s * 37.0, Y - 1.0, r.Z0 + 343.6, ["window", "blind", "window", "blind"], 14.0)
		a.slab(self, r.at(s * 20.6, Y + 13.9, 345), Vector3(33.6, 0.9, 3.4), "ae_ashlar", 0.0, false)
	front = a.holder(self, "Front", r.at(0, Y, 345))
	for s in [-1.0, 1.0]:
		var leaf: Node3D = a.holder(front, "", Vector3(s * 4.0, 0, 0))
		a.slab(leaf, Vector3(-s * 2.0, 9.6, 0), Vector3(3.95, 9.6, 0.5), "ae_lapis")
		for q in [1.4, 4.6, 7.8]:
			a.slab(leaf, Vector3(-s * 2.0, q, -0.3), Vector3(3.6, 0.26, 0.2), "ae_bronze", 0.0, false)
	a.block(self, r.at(0, Y + 9.6, 345), Vector3(8.4, 4.4, 2.0), "ae_ashlar_dark")
	r.interact(self, r.at(0, Y, 342.8), "Open", "the palace doors", func(_gm): _swing(front, "palace.open"), {"id": "palace:front", "radius": 3.2, "color": Color("#ffd8a4"),
		"condition": func(): return GameState.has_flag("c5.bargain") and not GameState.has_flag("palace.open"),
		"blocked": func(): return "" if GameState.has_flag("palace.open") else "There is dancing behind it. Not yet. Ione is still out there on the canal with a drawing of a blue door."})

func _swing(door: Node3D, flag := "") -> void:
	if flag != "":
		GameState.set_flag(flag)
		Quests.evaluate()
	g.play_rumble()
	for i in 2:
		create_tween().tween_property(door.get_child(i), "rotation_degrees:y", (-1.0 if i == 0 else 1.0) * 98.0, 2.6).set_trans(Tween.TRANS_SINE)

func _hall() -> void:
	for s in [-1.0, 1.0]:
		a.bays(self, r.at(s * 20.0, Y - 1.0, 347), r.at(s * 20.0, Y - 1.0, 401), ["window", "blind", "window", "window", "blind", "window", "window", "blind", "window"], 15.0, s > 0)
		a.block(self, r.at(s * 20.6, Y - 1.0, 374), Vector3(0.8, 15.0, 54), "ae_ashlar_dark")
		for i in 6:
			a.piece(self, "column", r.at(s * 14.4, Y, 351 + i * 9.4), 0.0, {"s": Vector3(1.15, 1.5, 1.15)})
			if i < 5:
				a.light(self, r.at(s * 16.0, Y + 5.0, 355.6 + i * 9.4), [Color("#ffd8a4"), Color("#8fd8e0")][i % 2], 1.3, 10.0, 80.0)
		a.piece(self, "table", r.at(s * 17.2, Y, 362), 90.0)
		a.piece(self, "table", r.at(s * 17.2, Y, 384), 90.0)
	for i in 4:
		a.slab(self, r.at(0, Y + 14.2, 354 + i * 14.0), Vector3(42, 1.3, 1.6), "ae_ashlar_dark", 0.0, false)
	a.slab(self, r.at(0, Y + 0.05, 374), Vector3(5.0, 0.1, 54), "ae_lapis", 0.0, false).material_override = a._surf("woven")
	r.record(self, r.at(-9, Y, 350), "d_invitation", "note", 150.0)
	r.record(self, r.at(15.6, Y, 392), "d_steward", "note", 270.0)
	# the light: down through the roof on to the first ring, then where he sends it
	var at := [Vector3(-9.5, Y, 358), Vector3(9.5, Y, 370), Vector3(-9.5, Y, 384)]
	var eye := Vector3(0, Y + 6.0, 400.6)
	var start := [3, 6, 2]
	for i in 3:
		var p: Vector3 = r.at(at[i].x, at[i].y, at[i].z)
		var goal: Vector3 = r.at(at[i + 1].x, Y + 5.6, at[i + 1].z) if i < 2 else r.at(eye.x, eye.y, eye.z)
		var n: Node3D = a.holder(self, "RingStatue%d" % i, p)
		a.disc(self, p + Vector3(0, 0.3, 0), 2.6, 0.3, a.m("bronze"))
		a.piece(n, "ringbearer", Vector3(0, 0.3, 0), 0.0, {"s": 0.72, "solid": false})
		k.collider(self, Vector3(3.0, 4, 3.0), p + Vector3(0, 2, 0))
		var from: Vector3 = p + Vector3(0, 5.6, 0)
		var d := goal - from
		var aim := rad_to_deg(atan2(-d.x, -d.z))
		var id := "palace.ring%d" % i
		if not GameState.has_flag(id):
			GameState.set_flag(id, start[i])
		var h: Node3D = a.holder(self, "Ray%d" % i, from)
		var ray: MeshInstance3D = a.beam(h, Vector3(0, 0, 0), Vector3(0, (goal.y - from.y), -Vector2(d.x, d.z).length()), 0.16, 0.22, Color("#ffe6b0"), 1.0)
		var stub: MeshInstance3D = a.beam(h, Vector3(0, 0, 0), Vector3(0, -1.6, -9.0), 0.14, 0.5, Color("#ffe6b0"), 0.45)
		rings.append({"n": n, "h": h, "ray": ray, "stub": stub, "aim": aim, "id": id, "rot": 0.0})
		r.interact(self, p + Vector3(-signf(at[i].x) * 2.9, 0, 0), "Turn", "the ring-bearer", func(_gm): _turn(i), {"id": "palace:ring%d" % i, "radius": 2.6, "color": Color("#ffe6b0"), "condition": func(): return not GameState.has_flag("palace.light")})
	a.beam(self, r.at(-14, Y + 15.0, 352), r.at(at[0].x, Y + 5.6, at[0].z), 0.5, 0.25, Color("#ffe6b0"), 0.9)
	# the inner door, and the eye over it
	for s in [-1.0, 1.0]:
		a.block(self, r.at(s * 12.4, Y, 401.4), Vector3(16.8, 14.0, 1.6), "ae_ashlar_dark")
	a.slab(self, r.at(0, Y + 14.0, 401.4), Vector3(8.4, 4.6, 1.6), "ae_ashlar_dark")
	# its outside: once the sea is gone the whole hall is seen from the court
	for s in [-1.0, 1.0]:
		a.bays(self, r.at(s * 21.3, Y - 1.0, 347), r.at(s * 21.3, Y - 1.0, 402), ["blind", "window", "window", "blind", "window", "window", "blind", "window", "blind"], 15.0, s < 0)
		a.bays(self, r.at(s * 12.6 - 8.4, Y - 1.0, 402.4), r.at(s * 12.6 + 8.4, Y - 1.0, 402.4), ["blind", "window", "blind"], 15.0, true)
		a.slab(self, r.at(s * 21.0, Y + 14.9, 374.6), Vector3(2.4, 0.9, 57.0), "ae_ashlar", 0.0, false)
		for z in [347.6, 402.0]:
			a.piece(self, "turret", r.at(s * 21.0, Y + 14.6, z), 0.0, {"s": 0.62, "solid": false, "vis": 500.0})
	a.slab(self, r.at(0, Y + 14.9, 402.2), Vector3(44.0, 0.9, 2.4), "ae_ashlar", 0.0, false)
	hall_door = a.holder(self, "HallDoor", r.at(0, Y, 401.4))
	for s in [-1.0, 1.0]:
		var leaf: Node3D = a.holder(hall_door, "", Vector3(s * 4.0, 0, 0))
		a.slab(leaf, Vector3(-s * 2.0, 9.4, 0), Vector3(3.95, 9.4, 0.5), "ae_lapis")
		for q in [1.4, 4.6, 7.8]:
			a.slab(leaf, Vector3(-s * 2.0, q, -0.3), Vector3(3.6, 0.26, 0.2), "ae_bronze", 0.0, false)
	k.sphere(self, 0.7, r.at(eye.x, eye.y + 3.6, eye.z + 0.1), a.m("glow"))
	r.interact(self, r.at(0, Y, 399.2), "Open", "the Pearl Court", func(_gm):
		gates = true
		_swing(hall_door), {"id": "palace:court", "radius": 3.2, "color": Color("#ffd8a4"), "condition": func(): return GameState.has_flag("palace.light") and not gates,
		"blocked": func(): return "" if gates else "There is a dark pearl over the lintel, as big as a head. It looks as if it wants light."})

func _turn(i: int) -> void:
	GameState.set_flag(rings[i]["id"], (int(GameState.flags[rings[i]["id"]]) + 1) % 8)
	g.combat.sfx("stone_shift", (rings[i]["n"] as Node3D).global_position, -2.0, 1.2)
	_light()
	if _lit() == 3:
		GameState.set_flag("palace.light")
		g.play_chime(0.9)
		g.show_toast("The pearl over the door fills up with light, slowly, the way a glass does.", Color("#ffe6b0"), 5.0)
		Quests.evaluate()
		g.save_now("")

## How many rings, counted from the first, send it where it should go.
func _lit() -> int:
	for i in 3:
		if int(GameState.flags[rings[i]["id"]]) != 0:
			return i
	return 3

func _light() -> void:
	var n := _lit()
	for i in 3:
		(rings[i]["h"] as Node3D).visible = i <= n
		(rings[i]["ray"] as Node3D).visible = i < n
		(rings[i]["stub"] as Node3D).visible = i == n

# ------------------------------------------------------------------ the Pearl Court
func _court() -> void:
	a.disc(self, r.at(0, C.y + 0.01, C.z), 29.6, 0.6, a.m("floor"), 0.0, 72)
	for e in [[9.0, 9.35], [17.0, 17.3], [25.0, 25.5]]:
		a.disc(self, r.at(0, C.y + 0.03, C.z), e[1], 0.04, a.m("bronze"), e[0], 72)
	a.flight(self, r.at(0, Y, 401.6), r.at(0, C.y, 404.6), 8.0)
	var cm := CylinderMesh.new()
	cm.top_radius = 34.5
	cm.bottom_radius = 32.4
	cm.height = 28.0
	cm.radial_segments = 96
	cm.rings = 10
	cm.cap_top = false
	cm.cap_bottom = false
	wall = MeshInstance3D.new()
	wall.mesh = cm
	var wm := ShaderMaterial.new()
	wm.shader = load("res://assets/shaders/sea_wall.gdshader")
	wall.material_override = wm
	wall.position = r.at(0, C.y + 12.0, C.z)
	wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wall.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(wall)
	for i in 32:      # the walls stop a man as well as stone does
		var an := TAU * (i + 0.5) / 32.0
		if absf(sin(an)) < 0.16:      # the door, and the way to the beach (its own bar, below)
			continue
		k.collider(self, Vector3(6.4, 24, 1.2), r.at(sin(an) * 30.6, C.y + 11.0, C.z - cos(an) * 30.6), Vector3(0, -rad_to_deg(an), 0))
	bar = a.holder(self, "Bar", r.at(0, C.y, C.z + 30.4))
	k.collider(bar, Vector3(16, 24, 1.2), Vector3(0, 11, 0))
	for i in 12:
		var an := TAU * (i + 0.5) / 12.0
		if absf(sin(an)) < 0.3:
			continue
		var col: Node3D = a.piece(self, "column", r.at(sin(an) * 28.0, C.y, C.z - cos(an) * 28.0), 0.0, {"s": (Vector3(1.75, 2.5 if i % 3 else 1.15, 1.75) if not OS.get_cmdline_user_args().has("--old-far-look") else Vector3(1.1, 1.35 if i % 3 else 0.7, 1.1)), "vis": 400.0})
		if col != null:
			ring.append(col)
		a.light(self, r.at(sin(an) * 26.0, C.y + 5.0, C.z - cos(an) * 26.0), Color("#ffd8a4") if i % 2 else Color("#8fe0dc"), 1.4, 13.0, 90.0)
	tide = preload("res://scripts/world/drowned/tide_court.gd").new()
	tide.r = r
	tide.a = a
	add_child(tide)
	tide.build(ring, C.y)
	a.piece(self, "throne", r.at(0, C.y, C.z + 24.4), 0.0, {"s": 0.8})
	for i in 4:      # the court bells
		var an := deg_to_rad(45.0 + 90.0 * i)
		var p: Vector3 = r.at(sin(an) * 23.0, C.y, C.z - cos(an) * 23.0)
		a.piece(self, "bellframe", p, -rad_to_deg(an), {"s": 0.8})
		var l: OmniLight3D = a.light(self, p + Vector3(0, 3.2, 0), Color("#a8f0e4"), 0.8, 6.0, 70.0)
		bells.append({"at": p, "light": l, "t": 0.0})
	last_bell = a.holder(self, "LastBell", r.at(0, C.y + 11.0, C.z + 17.5))
	a.piece(last_bell, "bell", Vector3.ZERO, 0.0, {"s": 2.0, "solid": false, "vis": 400.0})
	for s in [-1.0, 1.0]:      # it hangs from two chains, made fast to the floor on each side of the throne
		var foot: Vector3 = r.at(s * 12.5, C.y, C.z + 17.5)
		a.piece(self, "plinth", foot, 0.0, {"s": 0.26})      # low and narrow: the chain has to be within a sword of him
		a.piece(self, "column", r.at(s * 7.4, C.y, C.z + 20.5), 0.0, {"s": Vector3(0.9, 1.9, 0.9), "vis": 400.0})
		var ch: Node3D = a.holder(self, "Rope%d" % int(s > 0))
		a.chain(ch, foot + Vector3(0, 0.8, 0), r.at(s * 7.4, C.y + 15.4, C.z + 18.4), 0.0, 0.4)
		a.chain(ch, r.at(s * 7.4, C.y + 15.4, C.z + 18.4), r.at(0, C.y + 14.0, C.z + 17.5), 0.6, 0.4)
		ropes.append({"at": foot, "node": ch, "cut": false})
	# five round daises, sunk in the floor until the water is deep enough to want them
	for i in 5:
		var an := TAU * i / 5.0 + 0.3
		var h: Node3D = a.holder(self, "Dais%d" % i, r.at(sin(an) * 12.5, C.y - 1.2, C.z - cos(an) * 12.5))
		var b := AnimatableBody3D.new()
		b.sync_to_physics = false
		b.set_meta("dais", i)
		var cs := CollisionShape3D.new()
		var cy := CylinderShape3D.new()
		cy.radius = DAIS
		cy.height = 1.1
		cs.shape = cy
		cs.position.y = -0.55
		b.add_child(cs)
		h.add_child(b)
		a.disc(h, Vector3.ZERO, DAIS, 1.1, a.m("pave"))
		a.disc(h, Vector3(0, 0.02, 0), DAIS * 0.7, 0.05, a.m("bronze"), DAIS * 0.62)
		daises.append({"n": h, "body": b, "at": r.at(sin(an) * 12.5, C.y, C.z - cos(an) * 12.5), "up": 0.0, "want": 0.0, "back": 0.0})
	# where the walls stand when they have come in
	inner = a.holder(self, "Inner")
	for i in 26:
		var an := TAU * i / 26.0
		k.collider(inner, Vector3(4.6, 24, 1.0), r.at(sin(an) * (NARROW + 0.9), C.y + 11.0, C.z + SHIFT - cos(an) * (NARROW + 0.9)), Vector3(0, -rad_to_deg(an), 0))
	a.gone(inner, true)

const DAIS := 3.0
const RISE := 0.95                # how high a dais stands out of the floor
const WIDE := 29.4
const NARROW := 17.0
const SHIFT := 9.0
var daises: Array = []
var inner: Node3D
var closed := 0.0                 # 0 the walls stand back .. 1 they have come in
var _close_to := 0.0

func mid() -> Vector3: return r.at(0, C.y, C.z + SHIFT * closed)
func reach() -> float: return lerpf(WIDE, NARROW, closed)
func ground(p: Vector3) -> float:
	for d in daises:
		if Vector2(p.x - d["at"].x, p.z - d["at"].z).length() < DAIS + 0.2:
			return maxf(C.y, C.y - 1.2 + (RISE + 1.2) * float(d["up"]))
	return C.y
func dais_at(p: Vector3) -> int:
	for i in daises.size():
		if float(daises[i]["up"]) > 0.6 and Vector2(p.x - daises[i]["at"].x, p.z - daises[i]["at"].z).length() < DAIS:
			return i
	return -1

func court_reset() -> void:
	r.water.to("court", 13.9, 0.05)
	_close_to = 0.0
	closed = 0.0
	a.gone(inner, true)
	wall.visible = true
	tide.dry(false)
	last_bell.visible = true
	last_bell.position = r.at(0, C.y + 11.0, C.z + 17.5)
	last_bell.rotation = Vector3.ZERO
	for d in daises:
		d["want"] = 0.0
	for e in ropes:
		e["cut"] = false
		(e["node"] as Node3D).visible = true

func raise(on: bool) -> void:
	for d in daises:
		d["want"] = 1.0 if on else 0.0
		d["back"] = 0.0

## She takes one away for a while.
func sink(i: int, secs := 9.0) -> void:
	daises[i]["want"] = 0.0
	daises[i]["back"] = secs

func close_in() -> void:
	_close_to = 1.0
	raise(false)

func toll_bell(i: int) -> void:
	bells[i]["t"] = 16.0
	r.toll(bells[i]["at"], 0.55 + 0.07 * i)

## One of the two chains. When both are gone, so is the bell.
func cut_rope(i: int) -> bool:
	ropes[i]["cut"] = true
	var at: Vector3 = ropes[i]["at"]
	(ropes[i]["node"] as Node3D).visible = false
	g.combat.sfx("chain_snap", at + Vector3.UP, 5.0, 0.8)
	g.combat.fx.burst("metal", at + Vector3.UP, Vector3.UP, 2.6)
	if ropes.all(func(e): return e["cut"]):
		var tw := create_tween()
		tw.tween_property(last_bell, "position:y", C.y - 0.3, 0.95).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(last_bell, "rotation:z", 0.45, 0.95)
		tw.tween_callback(func():
			r.toll(last_bell.global_position, 0.2)
			g.combat.sfx("gate_bang", last_bell.global_position, 6.0, 0.6)
			g.combat.sfx("slam", last_bell.global_position, 5.0, 0.5)
			g.combat.fx.crack(last_bell.global_position * Vector3(1, 0, 1) + Vector3(0, C.y, 0), 3.4, Color("#a8f0e4"))
			g.cam_shake = maxf(g.cam_shake, 1.0))
		return true
	last_bell.rotation.z = 0.3 if i == 0 else -0.3
	return false

func _court_tick(delta: float) -> void:
	for d in daises:
		if float(d["back"]) > 0.0:
			d["back"] = float(d["back"]) - delta
			if float(d["back"]) <= 0.0:
				d["want"] = 1.0
		if float(d["up"]) != float(d["want"]):
			d["up"] = move_toward(float(d["up"]), float(d["want"]), delta * 0.8)
			(d["n"] as Node3D).position.y = C.y - 1.2 + (RISE + 1.2) * float(d["up"])
	if closed != _close_to:
		closed = move_toward(closed, _close_to, delta / 2.6)
		if closed == 1.0:
			a.gone(inner, false)
	if wall.visible and not GameState.has_flag("boss.sovereign.defeated"):
		var k_ := lerpf(1.0, (NARROW + 0.7) / 32.4, smoothstep(0.0, 1.0, closed))
		wall.scale = Vector3(k_, 1, k_)
		wall.position = r.at(0, C.y + 12.0, C.z + SHIFT * smoothstep(0.0, 1.0, closed))
		(wall.material_override as ShaderMaterial).set_shader_parameter("near_", closed)

var bar: Node3D

func bell_near(p: Vector3, reach := 3.6) -> int:
	for i in bells.size():
		if Vector2(p.x - bells[i]["at"].x, p.z - bells[i]["at"].z).length() < reach:
			return i
	return -1

## The fight is over; what is left is said (chapter5.gd), and then the walls come down.
func party_over(at: Vector3, f: Vector3) -> void:
	GameState.set_flag("maris.at", [at.x, at.y, at.z, f.x, f.z])
	var then := func():
		let_go()
		r.refresh_from_state()
		Quests.evaluate()
		g.save_now("")
	if g.story != null and g.story.scene("maris_end", then):
		return
	then.call()

## The sea comes down where it stood. It is only the sea.
var _gone := false
func let_go(now := false) -> void:
	if _gone and not now:
		return
	_gone = true
	if now:
		wall.visible = false
		tide.dry(true)
		a.gone(bar, true)
		last_bell.visible = false
		for e in ropes:
			(e["node"] as Node3D).visible = false
		return
	a.gone(bar, true)
	a.gone(inner, true)
	var tw := create_tween()
	tw.tween_property(wall, "position:y", wall.position.y - 27.0, 9.0).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func():
		wall.visible = false
		tide.dry(true))
	r.water.to("court", 13.72, 6.0)

func refresh() -> void:
	_light()
	if GameState.has_flag("palace.open"):
		for i in 2:
			(front.get_child(i) as Node3D).rotation_degrees.y = (-1.0 if i == 0 else 1.0) * 98.0
	if GameState.has_flag("boss.sovereign.defeated"):
		let_go(true)
		gates = true
		for i in 2:
			(hall_door.get_child(i) as Node3D).rotation_degrees.y = (-1.0 if i == 0 else 1.0) * 98.0

func on_tide(_low: bool) -> void: pass

func tick(delta: float) -> void:
	_court_tick(delta)
	for i in 3:
		var want := deg_to_rad(float(rings[i]["aim"]) + 45.0 * int(GameState.flags[rings[i]["id"]]))
		var h: Node3D = rings[i]["h"]
		h.rotation.y = lerp_angle(h.rotation.y, want, 1.0 - exp(-delta * 7.0))
		(rings[i]["n"] as Node3D).rotation.y = h.rotation.y
	for b in bells:
		b["t"] = maxf(0.0, float(b["t"]) - delta)
		(b["light"] as OmniLight3D).light_energy = 0.3 if float(b["t"]) > 0.0 else 1.1 + 0.3 * sin(Time.get_ticks_msec() * 0.004)
	var p: Vector3 = g.player.global_position
	if gates and not GameState.has_flag("boss.sovereign.defeated") and g.current_encounter == "" and g.can_travel() and p.z - r.Z0 > 407.0 and p.z - r.Z0 < 458.0 and absf(p.x) < 28.0 and p.y > 12.0:
		_meet()

var _met := false
func _meet() -> void:
	if _met:
		return
	_met = true
	var go := func():
		_met = false
		g.start_encounter("sovereign")
	if g.story != null and g.story.scene("meet_maris", go):
		return
	go.call()
