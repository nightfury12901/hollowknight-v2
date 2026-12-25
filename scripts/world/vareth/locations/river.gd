extends Node3D
## 4. The River of Returning: terraces, the southern regulator, the old culvert under the Warden
## Ridge and the river folk's camp on the south bank.
##
## PUZZLE 3 - The River Remembers. The regulator channel on the north bank has three copper
## sluices. A relief beside it shows the river's old course: outer gates raised, middle gate shut.
## Each sluice toggles; the channel water between them shows the level each setting gives. Set
## like the relief, the waterwheel turns and a stone causeway rises out of the river. Teaches:
## read a diagram in the world and test it against what the water does.

var r
var k
var g
var v

const SLUICE_X := [-306.0, -299.0, -292.0]
const CHAN_Z := 105.0
const TARGET := [true, false, true]
const WHEEL := Vector3(-286.0, 0.0, 105.0)
const CAUSE_X := -278.0
const CAUSE_Z := [109.0, 112.6, 116.2, 119.8, 123.4, 127.0, 130.6, 134.2]
const CAMP := Vector2(-296.0, 146.0)   # south bank, west of the culvert (reached by the causeway)
const CULVERT_X := -264.0

var panels: Array = []
var seg_water: Array = []
var wheel: Node3D
var stones: Array = []
var chan_y := 0.0

func shape_terrain(t) -> void:
	t.flatten(Vector2(-299.0, CHAN_Z), 12.0, t.height_at(-299.0, CHAN_Z - 4.0), 5.0)
	t.flatten(CAMP, 7.0, t.height_at(CAMP.x, CAMP.y), 4.0)

func build() -> void:
	r.add_zone("The River of Returning", Vector3(-345, -20, 80), Vector3(-196, 40, 200), "zone.vareth.river")
	chan_y = v.terrain.height_at(-299.0, CHAN_Z) + 0.05
	_regulator()
	_causeway()
	_culvert()
	_camp()
	_terrace_ruins()
	v.forest(Vector2(-340, 152), Vector2(-200, 200), 10.5, {"broadleaf_mid_a": 3, "broadleaf_giant_a": 1, "broadleaf_young": 2})
	v.forest(Vector2(-340, 84), Vector2(-270, 98), 12.0, {"broadleaf_mid_a": 3, "broadleaf_young": 2})
	v.cover(Vector2(-345, 90), Vector2(-200, 196), 6.0, {"lichen_rock": 3, "mossy_rock_formation": 1, "lady_fern": 4, "icelandic_moss_clusters": 2})
	refresh()

# ---------------------------------------------------------------------------- Regulator ---------
func _regulator() -> void:
	v.clear(Vector2(-299.0, CHAN_Z), 14.0)
	var x0 := -312.0
	var x1 := -284.0
	var len := x1 - x0
	# Stone trough: floor and two walls, open at the west end where the river feeds it.
	k.box(self, Vector3(len, 0.4, 5.6), Vector3((x0 + x1) * 0.5, chan_y - 0.2, CHAN_Z), v.m("slate"))
	for side in [-1.0, 1.0]:
		k.box(self, Vector3(len, 1.6, 0.8), Vector3((x0 + x1) * 0.5, chan_y + 0.8, CHAN_Z + side * 2.4), v.m("civic"))
	# The feed: a short channel west to the river.
	k.box(self, Vector3(4.0, 0.4, 13.0), Vector3(x0 - 2.3, chan_y - 0.6, CHAN_Z + 4.5), v.m("slate"))
	v.water_plane(self, Vector3(x0 - 2.3, chan_y + 0.1, CHAN_Z + 4.5), Vector2(3.6, 12.6), Vector2(0.0, -1.0), 0.6)
	# Kerbs hold the feed, and a headwall closes the trough: without them the water hung in the air.
	for side in [-1.0, 1.0]:
		k.box(self, Vector3(0.5, 1.2, 13.0), Vector3(x0 - 2.3 + side * 1.95, chan_y - 0.3, CHAN_Z + 4.5), v.m("civic"))
	k.box(self, Vector3(4.4, 1.2, 0.5), Vector3(x0 - 2.3, chan_y - 0.3, CHAN_Z - 2.0), v.m("civic"))
	k.box(self, Vector3(0.7, 2.0, 5.6), Vector3(x0 + 0.1, chan_y + 0.35, CHAN_Z), v.m("civic"))
	k.box(self, Vector3(0.9, 1.0, 4.0), Vector3(x0 + 0.9, chan_y + 0.2, CHAN_Z), v.m("slate"))   # a step to climb back out
	# Water in the four segments between the sluices (level shows each gate's effect).
	var bounds := [x0, SLUICE_X[0], SLUICE_X[1], SLUICE_X[2], x1]
	for i in range(4):
		var a: float = bounds[i]
		var b: float = bounds[i + 1]
		var w = v.water_plane(self, Vector3((a + b) * 0.5, chan_y + 0.9, CHAN_Z), Vector2(b - a - 0.6, 3.9), Vector2(1.0, 0.0), 0.5)
		seg_water.append(w)
	# Sluices.
	for i in range(3):
		var holder := Node3D.new()
		holder.position = Vector3(SLUICE_X[i], chan_y, CHAN_Z)
		holder.rotation_degrees.y = 90.0
		add_child(holder)
		v.arch(holder, "sluice_frame", Vector3.ZERO, 0.0, 1.0, "box")
		var panel = v.arch(holder, "sluice_panel", Vector3(0.0, 0.0, 0.0), 0.0, 1.0, "box")
		panels.append(panel)
		var idx := i
		r.interact(self, Vector3(SLUICE_X[i], chan_y, CHAN_Z - 3.7), "Work", "sluice " + ["one", "two", "three"][i], func(gm):
			_toggle(idx, gm), {"id": "v_river:sluice_" + str(i + 1), "color": Color("#ffd8a0"),
				"condition": func() -> bool: return not GameState.has_flag("puzzle.v_river.solved"),
				"blocked": "The sluices are set. The river remembers."})
	# The relief (river's memory) and the regulator plate.
	var rp := Vector3(x0 + 1.0, chan_y, CHAN_Z - 5.6)
	v.arch(self, "relief_panel", rp, 0.0, 0.8, "box")
	# Carve the sluice pattern into the relief: three gate marks (raised, shut, raised).
	for i in range(3):
		var up: bool = TARGET[i]
		k.box(self, Vector3(0.36, 0.5 if up else 0.18, 0.06), rp + Vector3(-0.7 + i * 0.7, 2.3 if up else 2.1, -0.45), v.m("v_cap"), false)
	r.record(self, rp + Vector3(2.4, 0.0, -0.5), "v_river_relief", "mural", 0.0, "Study")
	k.box(self, Vector3(1.2, 0.8, 0.12), Vector3(x0 + 5.0, chan_y + 1.2, CHAN_Z - 2.85), v.m("copper"), false)
	r.record(self, Vector3(x0 + 5.0, chan_y, CHAN_Z - 4.0), "v_river_regulator", "mural", 0.0, "Read")
	r.add_zone("The River of Returning / regulator", Vector3(x0 - 6, chan_y - 3, CHAN_Z - 12), Vector3(x1 + 4, chan_y + 8, CHAN_Z + 4), "vareth.river.regulator_found")
	# Waterwheel at the outflow, turned when the river runs right.
	wheel = Node3D.new()
	wheel.position = Vector3(WHEEL.x, chan_y + 2.4, WHEEL.z)
	wheel.rotation_degrees.y = 90.0
	add_child(wheel)
	v.arch(wheel, "waterwheel", Vector3.ZERO, 0.0, 0.75, "")
	for side in [-1.0, 1.0]:
		k.box(self, Vector3(0.8, 3.6, 0.8), Vector3(WHEEL.x, chan_y + 1.2, WHEEL.z + side * 1.6), v.m("slate"))
	k.light(self, Vector3(-299.0, chan_y + 3.0, CHAN_Z - 4.0), Color("#ffd8a0"), 0.5, 10.0)

func _state(i: int) -> bool:
	return GameState.has_flag("puzzle.v_river.s" + str(i + 1))

func _toggle(i: int, gm) -> void:
	var f := "puzzle.v_river.s" + str(i + 1)
	if GameState.has_flag(f):
		GameState.set_flag(f, false)
	else:
		GameState.set_flag(f)
	_apply_panels(true)
	gm.play_rumble()
	var ok := true
	for j in range(3):
		if _state(j) != TARGET[j]:
			ok = false
	if ok:
		GameState.set_flag("puzzle.v_river.solved")
		gm.show_title_card("THE RIVER REMEMBERS")
		gm.show_toast("The channel fills evenly and the waterwheel catches. Out in the river, stones rise.", Color("#a8e0ff"), 5.0)
		if gm.has_method("grant_xp"):
			gm.grant_xp(80, "The River Remembers")
		_raise_causeway(true)
		gm.save_now("")
	else:
		gm.show_toast("Sluice " + ["one", "two", "three"][i] + (" raised." if _state(i) else " shut."), Color("#e8dcc8"), 2.0)

func _apply_panels(animate: bool) -> void:
	for i in range(3):
		var p: Node3D = panels[i]
		if p == null:
			continue
		var y := 3.6 if _state(i) else 0.0
		if animate:
			v.tween_to(p, "position:y", y, 0.9)
		else:
			p.position.y = y
	# Segment levels: water passes a raised gate; a shut gate holds it back upstream.
	var level := 1.2
	for s in range(4):
		var w: Node3D = seg_water[s]
		var target := chan_y + level
		if animate:
			v.tween_to(w, "position:y", target, 1.0)
		else:
			w.position.y = target
		if s < 3:
			level = level - (0.15 if _state(s) else 0.75)
			level = maxf(level, 0.1)

func _causeway() -> void:
	for i in range(CAUSE_Z.size()):
		var z: float = CAUSE_Z[i]
		var holder := Node3D.new()
		holder.position = Vector3(CAUSE_X + sin(float(i) * 1.7) * 0.4, -4.2, z)
		add_child(holder)
		k.box(holder, Vector3(2.4, 3.0, 2.2), Vector3(0.0, 1.5, 0.0), v.m("slate"), true, Vector3(0.0, float(i) * 11.0, 0.0))
		k.box(holder, Vector3(2.0, 0.2, 1.8), Vector3(0.0, 3.05, 0.0), v.m("civic"), false, Vector3(0.0, float(i) * 11.0, 0.0))
		stones.append(holder)
	r.add_zone("The River of Returning / south bank", Vector3(CAUSE_X - 10, -6, 134), Vector3(CAUSE_X + 10, 12, 150), "vareth.river.crossed")

func _raise_causeway(animate: bool) -> void:
	for i in range(stones.size()):
		var s: Node3D = stones[i]
		var y: float = v.terrain.RIVER_SURFACE - 2.8 + 0.25
		var gy: float = v.terrain.height_at(s.position.x, s.position.z)
		y = maxf(y, gy - 2.95 + 0.1)
		if animate:
			var tw := s.create_tween()
			tw.tween_interval(float(i) * 0.25)
			tw.tween_property(s, "position:y", y, 1.6).set_trans(Tween.TRANS_SINE)
		else:
			s.position.y = y

# ---------------------------------------------------------------------------- Culvert -----------
func _culvert() -> void:
	# The waterworks wall across the river valley under the Warden Ridge: water passes through a
	# grated arch, people do not. (The ridge gate is the road west.)
	var zc := 120.5
	for seg in [[88.0, 113.0], [128.0, 156.0]]:
		var a: float = seg[0]
		var b: float = seg[1]
		var mid := (a + b) * 0.5
		var low: float = minf(v.terrain.height_at(CULVERT_X, a), v.terrain.height_at(CULVERT_X, b))
		low = minf(low, v.terrain.height_at(CULVERT_X, mid))
		var cw: MeshInstance3D = k.box(self, Vector3(4.0, 16.0, b - a), Vector3(CULVERT_X, low - 2.0 + 8.0, mid), v.m("civic"))
		v.wall_run(self, cw, Vector3(CULVERT_X, low - 2.0, a), Vector3(CULVERT_X, low - 2.0, b), 16.0, Vector3(1, 0, 0))
		k.box(self, Vector3(4.6, 0.8, b - a + 0.4), Vector3(CULVERT_X, low + 14.4, mid), v.m("slate"))
	var gate_y: float = v.terrain.RIVER_BED
	var gw: MeshInstance3D = k.box(self, Vector3(4.0, 5.0, 15.0), Vector3(CULVERT_X, gate_y + 14.0, zc), v.m("civic"))
	v.wall_run(self, gw, Vector3(CULVERT_X, gate_y + 11.5, zc - 7.5), Vector3(CULVERT_X, gate_y + 11.5, zc + 7.5), 5.0, Vector3(1, 0, 0))
	v.arch(self, "door_frame", Vector3(CULVERT_X - 2.2, gate_y, zc), 90.0, 1.5, "")
	# Grate bars across the water opening.
	for i in range(9):
		k.box(self, Vector3(0.18, 11.5, 0.18), Vector3(CULVERT_X, gate_y + 5.75, zc - 6.0 + i * 1.5), v.m("copper"), false)
	k.collider(self, Vector3(1.0, 12.0, 15.0), Vector3(CULVERT_X, gate_y + 6.0, zc))
	v.root(self, "wall", Vector3(CULVERT_X + 1.6, v.terrain.height_at(CULVERT_X + 2.0, 100.0), 100.0), 90.0, 1.4)
	v.root(self, "wall", Vector3(CULVERT_X + 1.6, v.terrain.height_at(CULVERT_X + 2.0, 142.0), 142.0), 90.0, 1.3)

# ---------------------------------------------------------------------------- River folk camp ---
func _camp() -> void:
	var gy: float = v.terrain.height_at(CAMP.x, CAMP.y)
	var c := Vector3(CAMP.x, gy, CAMP.y)
	v.clear(CAMP, 9.0)
	for i in range(3):
		var a := TAU * float(i) / 3.0 + 0.5
		var p := c + Vector3(cos(a) * 4.5, 0.0, sin(a) * 4.5)
		k.box(self, Vector3(2.6, 0.12, 2.2), p + Vector3(0, 1.5, 0), v.m("v_cloth"), false, Vector3(18.0, rad_to_deg(-a), 0.0))
		k.cyl(self, 0.06, 0.06, 2.0, p + Vector3(0.9, 1.0, 0.0), v.m("timber_dark"), false, 5)
		k.cyl(self, 0.06, 0.06, 2.0, p + Vector3(-0.9, 1.0, 0.0), v.m("timber_dark"), false, 5)
	k.cyl(self, 0.6, 0.7, 0.2, c + Vector3(0, 0.1, 0), v.m("slate"), false, 8)
	for i in range(3):
		k.box(self, Vector3(0.5, 0.6, 0.4), c + Vector3(2.0 + i * 0.5, 0.3, -1.5), v.m("v_cloth"), false, Vector3(0, i * 20.0, 0))
	r.npc_figure(self, c + Vector3(-1.2, 0.0, 1.4), 140.0, "tobin")
	r.interact(self, c + Vector3(-0.6, 0.0, 0.4), "Talk to", "Tobin Reed", func(gm): gm.start_dialogue("tobin"), {"id": "npc:tobin", "radius": 2.8, "height": 2.4, "color": Color("#ffcf8a")})
	r.record(self, c + Vector3(3.0, 0.0, 1.0), "v_poacher_camp", "note")
	r.add_zone("The River of Returning / camp", c + Vector3(-9, -3, -9), c + Vector3(9, 6, 9), "vareth.poachers.found")
	k.light(self, c + Vector3(0, 1.2, 0), Color("#ffa860"), 0.6, 7.0)

func _terrace_ruins() -> void:
	# Old terrace walls and a fallen waterworks column on the north bank.
	for i in range(5):
		var x := -330.0 + i * 11.0
		var z := 98.0 + sin(float(i)) * 2.0
		var gy: float = v.terrain.height_at(x, z)
		k.box(self, Vector3(6.0, 1.2, 0.9), Vector3(x, gy + 0.4, z), v.m("civic"), true, Vector3(0, i * 7.0, 0))
	var cp := Vector3(-318.0, 0.0, 110.0)
	cp.y = v.terrain.height_at(cp.x, cp.z)
	var col = v.arch(self, "column_capital", cp + Vector3(0.0, 0.6, 0.0), 70.0, 0.9, "box")
	if col != null:
		col.rotation_degrees.z = 86.0
	v.cache(self, Vector3(-324.0, v.terrain.height_at(-324.0, 101.0), 101.0), 30.0, "v_river_terrace", {"material.root_resin": 2}, 40, "a fisher's box")

func refresh() -> void:
	_apply_panels(false)
	_raise_causeway_state()

func _raise_causeway_state() -> void:
	if GameState.has_flag("puzzle.v_river.solved"):
		_raise_causeway(false)

func tick(delta: float) -> void:
	if wheel != null and GameState.has_flag("puzzle.v_river.solved"):
		wheel.rotation.x += delta * 0.6
