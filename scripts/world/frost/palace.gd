extends Node3D
## The Frostbound Palace (sheet panels 2 and 6): the stair, the court with its two fires, the great crystal door, the hall, and the round
## chamber under the open sky where the Memory Warden keeps everything as it was.

var r
var k
var g
var a
var leaves: Array = []
var fires: Array = []
var arena_gate: Node3D
var east: Node3D
var _open := 0.0
const Y := 72.0

func build() -> void:
	a.flight(self, r.at(0, 54, 375.0), r.at(0, Y, 400.0), 15.0)
	for s in [-1.0, 1.0]:
		a.rail(self, r.at(s * 8.2, 54.4, 376), r.at(s * 8.2, Y, 399), 0.1)
		plinth(r.at(s * 11.0, 60.0, 385), s * 90.0 if false else 0.0, 1.0, 8.0)
	r.waystone(self, r.at(20, Y, 404), 220.0, "The Palace Court")
	# --- the court
	for s in [-1.0, 1.0]:
		plinth(r.at(s * 14.0, Y, 402.5), 0.0, 1.45, 1.0)
		a.piece(self, "brazier", r.at(s * 8.6, Y, 415.5), 0.0, {"s": 1.05})
		fires.append(a.fire(self, r.at(s * 8.6, Y + 2.75, 415.5), 1.7, 4.0))
		a.rail(self, r.at(s * 9.0, Y, 398.6), r.at(s * 29.0, Y, 398.6), 0.12)
		a.piece(self, "tower_b", r.at(s * 27.5, Y - 1.0, 420.5), 0.0, {"s": Vector3(0.9, 1.0, 0.9), "vis": 1200.0, "swap": {"ae_pane_lit": "fb_glass"}})
		a.piece(self, "wall_a", r.at(s * 20.6, Y, 425.0), 0.0, {"s": Vector3(0.7, 1.6, 1.0), "vis": 900.0, "swap": {"ae_pane_lit": "fb_glass"}})
		a.piece(self, "tower_h", r.at(s * 23.0, Y, 409.0), 0.0, {"s": Vector3(0.6, 0.55, 0.6), "tilt": Vector3(0, 0, s * 6.0), "vis": 700.0, "swap": {"ae_pane_lit": "fb_glass"}})
		a.flag(self, r.at(s * 7.4, Y + 17.0, 421.0), 0.0, 2.2, 9.0)
	for i in 4:      # shallow steps up to the door
		a.slab(self, r.at(0, Y + 0.18 * (i + 1), 422.6 + i * 0.5), Vector3(15.0 - i * 1.0, 0.18, 6.0 - i), "ae_ashlar", 0.0, false)
	a.ramp(self, r.at(0, Y, 418.6), r.at(0, Y + 0.72, 422.0), 13.0)
	a.slab(self, r.at(0, Y + 0.72, 425.4), Vector3(8.6, 0.7, 7.4), "ae_floor_dark")
	a.ramp(self, r.at(0, Y + 0.72, 429.0), r.at(0, Y, 432.4), 9.0)
	a.piece(self, "portal", r.at(0, Y + 0.7, 427.0), 0.0, {"vis": 1600.0, "swap": {"ae_pane_lit": "fb_glass"}})
	a.piece(self, "crystal_2", r.at(0, Y + 24.2, 421.8), 0.0, {"s": 0.52, "solid": false, "vis": 900.0})
	a.light(self, r.at(0, Y + 25, 420.0), Color("#58b8ff"), 4.0, 14.0, 260.0)
	for s in [-1.0, 1.0]:
		var h: Node3D = a.holder(self, "Leaf", r.at(s * 3.5, Y + 0.72, 427.0), 0.0 if s < 0 else 180.0)
		a.piece(h, "door", Vector3.ZERO, 0.0, {"solid": false, "vis": 900.0})
		var b: StaticBody3D = k.collider(h, Vector3(3.5, 9.0, 0.6), Vector3(1.75, 4.5, 0))
		b.name = "Leaf"
		leaves.append(h)
	var gl: OmniLight3D = a.light(self, r.at(0, Y + 5.0, 422.6), Color("#58b8ff"), 3.0, 13.0, 160.0)
	gl.name = "DoorLight"
	r.interact(self, r.at(0, Y + 0.72, 424.2), "Open", "the crystal door", func(gm): _enter(gm), {"id": "palace:door", "radius": 3.4, "color": Color("#8fd0ff"), "condition": func(): return not GameState.has_flag("palace.open")})
	r.record(self, r.at(12.2, Y, 419.4), "f_palace", "stone", 0.0)
	hall()
	arena()
	refresh()

func plinth(p: Vector3, yaw: float, s: float, deep: float) -> void:
	a.block(self, p - Vector3(0, deep, 0), Vector3(3.6 * s, deep + 2.2 * s, 3.6 * s), "ae_ashlar_dark", yaw)
	a.block(self, p + Vector3(0, 2.2 * s, 0), Vector3(4.1 * s, 0.4 * s, 4.1 * s), "ae_ashlar", yaw)
	a.piece(self, "hooded", p + Vector3(0, 2.6 * s, 0), yaw, {"s": s, "vis": 700.0})

func hall() -> void:
	a.slab(self, r.at(0, Y + 0.02, 446.0), Vector3(40, 0.5, 33.0), "ae_floor_dark")
	for s in [-1.0, 1.0]:
		for i in 2:
			a.piece(self, "wall_c", r.at(s * 20.6, Y, 437.5 + i * 17.0), 90.0, {"s": Vector3(0.75, 0.92, 1.0), "vis": 500.0, "swap": {"ae_pane_lit": "fb_pane_ice"}})
		for i in 4:
			var z := 434.5 + i * 7.6
			a.piece(self, "column", r.at(s * 9.5, Y, z), 0.0, {"s": Vector3(1.0, 1.25, 1.0), "vis": 400.0})
			# ribs that carried a roof
			_rib(r.at(s * 9.5, Y + 14.4, z), r.at(0, Y + 24.0, z), 0.55, i == 2 and s > 0)
			_rib(r.at(s * 9.5, Y + 14.4, z), r.at(s * 19.8, Y + 18.6, z), 0.42)
			if i < 3:
				_rib(r.at(s * 9.5, Y + 14.4, z), r.at(s * 9.5, Y + 14.4, z + 7.6), 0.42)
				pane(r.at(s * 17.0, Y, z + 3.8), -s * 90.0, i + (3 if s > 0 else 0))
		a.flag(self, r.at(s * 9.5, Y + 12.4, 433.2), 0.0, 1.7, 7.0)
	for i in 3:
		a.light(self, r.at(0, Y + 9, 437.0 + i * 9.0), Color("#6fb8f4"), 2.2, 20.0, 110.0)
	# the arch through to the round chamber
	for s in [-1.0, 1.0]:
		a.piece(self, "tower_e", r.at(s * 6.6, Y, 460.0), 0.0, {"s": Vector3(1.0, 1.0, 1.0), "swap": {"ae_pane_lit": "fb_glass"}})
		a.block(self, r.at(s * 14.0, Y, 460.4), Vector3(12.6, 15.0, 1.4), "ae_ashlar")
	arena_gate = a.holder(self, "ArenaIce", r.at(0, Y, 458.6))
	for i in 6:
		a.piece(arena_gate, "crystal_%d" % (i % 3), Vector3(-4.2 + i * 1.7, -0.5, 0), i * 47.0, {"s": 1.1, "solid": false})
	k.collider(arena_gate, Vector3(11, 9, 1.6), Vector3(0, 4.5, 0))

## A moment kept behind ice. Somebody is in it.
func pane(p: Vector3, yaw: float, i: int) -> void:
	var h: Node3D = a.holder(self, "Pane", p, yaw)
	a.slab(h, Vector3(0, 5.6, 0.5), Vector3(4.6, 5.6, 0.14), "ae_pane_ice", 0.0, false)
	for s in [-1.0, 1.0]:
		a.block(h, Vector3(s * 2.5, 0, 0.4), Vector3(0.5, 6.4, 0.6), "ae_metal_plain")
	a.block(h, Vector3(0, 5.6, 0.4), Vector3(5.4, 0.5, 0.6), "ae_metal_plain")
	var who: Array = [["vh_weaver", "Idle"], ["ae_scholar_c", "Talk"], ["vh_child_b", "Idle"], ["halden", "Idle"], ["vh_wood", "Walk"], ["ae_crew", "Idle"]][i % 6]
	r.frozen(h, who[0], Vector3(0.2 * (i % 3 - 1), 0.05, -0.05), 0.0, who[1], 0.4, true)

func _rib(p: Vector3, q: Vector3, w: float, broken := false) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 7 if not broken else 4
	var side := (q - p).cross(Vector3.UP).normalized() * w * 0.5
	var at := func(i: int) -> Vector3:
		var t := i / 7.0
		return p.lerp(q, t) + Vector3.UP * sin(t * PI) * (q - p).length() * 0.20
	for i in n:
		var u: Vector3 = at.call(i)
		var v: Vector3 = at.call(i + 1)
		var d := Vector3.UP * w * 1.5
		for f in [[u - side, v - side, v - side + d, u - side + d], [v + side, u + side, u + side + d, v + side + d], [u + side, v + side, v - side, u - side], [u - side + d, v - side + d, v + side + d, u + side + d]]:
			for j in [0, 1, 2, 0, 2, 3]:
				st.set_smooth_group(-1)
				st.add_vertex(f[j])
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m: Material = a.m("ashlar")
	mi.material_override = m
	add_child(mi)

func arena() -> void:
	var c: Vector3 = r.at(0, Y, 484)
	a.disc(self, c + Vector3(0, 0.10, 0), 27.5, 0.5, a.m("floor_dark"), 0.0, 64)
	a.disc(self, c + Vector3(0, 0.14, 0), 9.0, 0.2, a.m("floor"), 0.0, 48)
	for i in 18:
		var t := TAU * i / 18
		var d := Vector3(sin(t), 0, cos(t))
		if i == 9:
			continue      # the way in
		if i in [5]:      # the way out, east
			continue
		a.piece(self, "wall_b" if i % 3 else "wall_a", c + d * 29.0, rad_to_deg(t), {"s": Vector3(0.66, 1.0 + 0.25 * (i % 2), 1.0), "vis": 500.0, "swap": {"ae_pane_lit": "fb_pane_ice"}})
	for i in 9:
		var t := TAU * (i + 0.5) / 9
		a.piece(self, ["tower_h", "tower_e", "tower_d"][i % 3], c + Vector3(sin(t), 0, cos(t)) * 31.0, rad_to_deg(t), {"s": Vector3(0.9, 1.1, 0.9), "vis": 700.0, "solid": false, "swap": {"ae_pane_lit": "fb_glass"}})
	a.piece(self, "throne", c + Vector3(0, 0.1, 23.0), 180.0, {"s": 1.25, "vis": 500.0})
	for s in [-1.0, 1.0]:
		a.piece(self, "crystal_2", c + Vector3(s * 9.0, -0.2, 24.0), 40.0 * s, {"s": 1.1, "vis": 400.0})
		a.piece(self, "crystal_1", c + Vector3(s * 19.0, -0.2, 17.5), 70.0 * s, {"s": 1.1, "vis": 400.0})
	for i in 5:
		var t := TAU * i / 5 + 0.5
		a.light(self, c + Vector3(sin(t), 0, cos(t)) * 20.0 + Vector3(0, 6, 0), Color("#6fb8f4"), 2.0, 19.0, 120.0)
	for i in 8:      # what he keeps, he keeps lit: warm at the wall, so the ice reads as ice and the two of them read against it
		var t := TAU * (i + 0.5) / 8
		var at := c + Vector3(sin(t), 0.0, cos(t)) * 23.6
		a.piece(self, "brazier", at, 0.0, {"s": 1.0})
		a.fire(self, at + Vector3(0, 2.6, 0), 1.2, 0.0)
		a.light(self, at + Vector3(0, 3.9, 0), Color("#ffae68"), 7.5, 19.0, 160.0)
	var t5 := TAU * 5 / 18
	east = a.holder(self, "EastIce", c + Vector3(sin(t5), 0, cos(t5)) * 28.6, rad_to_deg(t5))
	for i in 6:
		a.piece(east, "crystal_%d" % (i % 3), Vector3(-4.0 + i * 1.6, -0.5, 0), i * 47.0, {"s": 1.1, "solid": false})
	k.collider(east, Vector3(11, 9, 1.8), Vector3(0, 4.5, 0))

# --------------------------------------------------------------------------- the fight's own furniture (memory_warden.gd)
var on_pane := Callable()        # (where): Echo was asked at a pane
var panes: Array = []            # {"n", "at", "k", "up"}
var room_: Node3D
var room_lights: Array = []
var _rooms := {}                 # id -> Node3D, made once
var _pane_to := 0.0
var _pane_k := 0.0

func _panes_make() -> void:
	if not panes.is_empty():
		return
	for i in 4:
		var t := PI * 0.25 + PI * 0.5 * i
		var p: Vector3 = r.at(sin(t) * 18.5, Y + 0.14, 484 + cos(t) * 18.5)
		var h: Node3D = a.holder(self, "HourPane%d" % i, p, rad_to_deg(t))
		a.slab(h, Vector3(0, 4.9, 0), Vector3(3.4, 4.7, 0.16), "ae_pane_ice", 0.0, false)
		for s in [-1.0, 1.0]:
			a.block(h, Vector3(s * 1.85, 0, 0), Vector3(0.36, 5.3, 0.5), "ae_metal_plain", 0.0, false)
		a.block(h, Vector3(0, 4.9, 0), Vector3(4.1, 0.4, 0.5), "ae_metal_plain", 0.0, false)
		a.piece(h, "crystal_1", Vector3(0, 5.2, 0), 30.0 * i, {"s": 0.32, "solid": false})
		a.light(h, Vector3(0, 2.6, -0.9), Color("#6fc4ff"), 1.6, 7.0, 60.0)
		var ec := Node3D.new()
		ec.position = Vector3(0, 1.2, 0)
		h.add_child(ec)
		ec.set_script(preload("res://scripts/world/frost/hour_pane.gd"))
		ec.set_meta("reach", 7.5)
		var e := {"n": h, "at": p, "y": p.y}
		ec.set_meta("recall", func() -> bool:
			if _pane_to < 0.5 or not on_pane.is_valid():
				return false
			on_pane.call(p)
			return true)
		ec.live = func() -> bool: return _pane_to > 0.5
		ec.add_to_group("echo_things")
		h.position.y = p.y - 6.4
		h.visible = false
		panes.append(e)

func panes_at() -> Array: return panes.map(func(e): return e["at"])
func panes_up(on: bool) -> void:
	_panes_make()
	_pane_to = 1.0 if on else 0.0

func chamber_reset() -> void:
	panes_up(false)
	hold_room("", {})

## The chamber puts on another place. "" = its own again.
func hold_room(id: String, d: Dictionary) -> void:
	if room_ != null:
		room_.visible = false
		for s in room_.find_children("*", "CollisionShape3D", true, false):
			(s as CollisionShape3D).set_deferred("disabled", true)
	room_ = null
	var c: Vector3 = r.at(0, Y + 0.1, 484)
	if id != "":
		if not _rooms.has(id):
			var h := Node3D.new()
			h.name = "Room_" + id
			add_child(h)
			_rooms[id] = h
			for i in 16:
				var t := TAU * (i + 0.5) / 16.0
				if i in [4, 12]:
					continue
				var kind: String = d["set"][i % 4]
				var p := c + Vector3(sin(t), 0, cos(t)) * (24.4 + 1.0 * (i % 2))
				match kind:
					"tree":
						a.piece(h, "ruin_arch", p, rad_to_deg(t) + 90.0, {"s": 0.5, "solid": false}) if not _tree(h, p, t) else null
					"ring":
						a.piece(h, "hoop", p + Vector3.UP * 4.0, rad_to_deg(t), {"s": 0.6, "solid": false})
					"wall_c", "wall_b":
						a.piece(h, kind, p + Vector3(sin(t), 0, cos(t)) * 1.0, rad_to_deg(t), {"s": Vector3(0.5, 0.8, 0.8), "solid": false})
					"ruin_arch":
						a.piece(h, kind, p, rad_to_deg(t), {"s": 0.62, "solid": false})
					_:
						a.piece(h, kind, p, rad_to_deg(t) + 180.0, {"s": 1.0, "solid": false})
			for i in 6:
				var t := TAU * i / 6.0
				a.light(h, c + Vector3(sin(t) * 17.0, 4.0, cos(t) * 17.0), d["col"], 2.6, 15.0, 90.0)
			a.light(h, c + Vector3(0, 9, 0), d["col"], 2.2, 26.0, 120.0)
			var over := ShaderMaterial.new()
			over.shader = load("res://assets/shaders/recalled.gdshader")
			over.set_shader_parameter("k", 0.55)
			for n in h.find_children("*", "GeometryInstance3D", true, false):
				(n as GeometryInstance3D).material_overlay = over
		room_ = _rooms[id]
		room_.visible = true

func _tree(h: Node3D, p: Vector3, t: float) -> bool:
	var path := "res://assets/megascans/sanctuary/dead_tree.glb"
	if not ResourceLoader.exists(path):
		return false
	var n := (load(path) as PackedScene).instantiate() as Node3D
	h.add_child(n)
	n.position = p
	n.rotation.y = t * 3.0
	var hi := 1.0
	for m in n.find_children("*", "MeshInstance3D", true, false):
		hi = maxf(hi, (m as MeshInstance3D).get_aabb().size.y)
	n.scale = Vector3.ONE * (8.5 / hi)
	return true

## It is over: every pane in the place lets go of what was in it.
func let_go() -> void:
	chamber_reset()
	Quests.evaluate()
	refresh()
	if g.story != null and g.story.scene("night_three", func(): refresh()):
		return

func _tick_chamber(delta: float) -> void:
	if panes.is_empty() or _pane_k == _pane_to:
		return
	_pane_k = move_toward(_pane_k, _pane_to, delta * 0.8)
	for e in panes:
		(e["n"] as Node3D).visible = _pane_k > 0.01
		(e["n"] as Node3D).position.y = float(e["y"]) - 6.4 * (1.0 - smoothstep(0.0, 1.0, _pane_k))

var _met := false
func _meet() -> void:
	if _met:
		return
	_met = true
	var go := func():
		_met = false
		g.start_encounter("memory_warden")
	if g.story != null and g.story.scene("meet_memory_warden", go):
		return
	go.call()

func _enter(gm) -> void:
	GameState.set_flag("palace.open")
	Quests.evaluate()
	gm.play_rumble()
	if g.combat != null: g.combat.sfx("parry", r.at(0, Y + 5, 424), 2.0, 0.55)
	gm.save_now("")

func refresh() -> void:
	_open = 1.0 if GameState.has_flag("palace.open") else 0.0
	_swing()
	a.gone(arena_gate, true)
	a.gone(east, GameState.has_flag("boss.memory_warden.defeated"))

func _swing() -> void:
	for i in 2:
		leaves[i].rotation_degrees.y = (0.0 if i == 0 else 180.0) + (1.0 if i == 0 else -1.0) * -88.0 * smoothstep(0.0, 1.0, _open)

func tick(delta: float) -> void:
	if GameState.has_flag("palace.open") and _open < 1.0:
		_open = minf(1.0, _open + delta * 0.32)
		_swing()
	_tick_chamber(delta)
	var p: Vector3 = g.player.global_position
	var fighting: bool = g.current_encounter == "memory_warden"
	if arena_gate.visible != fighting:
		a.gone(arena_gate, not fighting)
	if not GameState.has_flag("boss.memory_warden.defeated") and g.current_encounter == "" and g.can_travel() and p.y > 70.0 and absf(p.x) < 24.0 and p.z - r.Z0 > 464.0 and p.z - r.Z0 < 508.0:
		_meet()
