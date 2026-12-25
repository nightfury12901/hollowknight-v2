extends Node3D
## Things that hang between Aetherion's heights:
##   WEATHER WITHOUT A MASTER - three weather-glasses. Set a lens in each, then turn each until it looks at
##     what it was cut for: the gate at the road, the lookout at the Crown, the terrace at the water.
##   ONE NOTE - three winches on one line, taken up middle, far, near. The basket then runs lookout to plaza.
##   The Astral Warden, seen three times from a long way off. It is only passing.

const SIGHTS := {"the road up from the Sanctuary": Vector3(163, 52, -4), "the Observatory": Vector3(374, 120, -132), "the Astral Crown": Vector3(540, 128, -10),
	"the Aqueduct": Vector3(290, 80, -96), "the hanging streets": Vector3(374, 90, 80), "Orison": Vector3(381, 84, -8), "the bridge": Vector3(264, 60, -4)}
const GLASSES := [[Vector3(214.0, 66.0, 12.4), Vector3(163, 52, -4), 3, "the gate's weather-glass", "HOW THEY COME TO US"], [Vector3(378.0, 108.45, 117.4), Vector3(540, 128, -10), 5, "the lookout's weather-glass", "WHAT WE MADE ROOM FOR"],
	[Vector3(394.6, 110.02, -161.6), Vector3(290, 90, -96), 2, "the terrace's weather-glass", "WHAT THE MOUNTAIN GIVES"]]
const WINCHES := [["middle", Vector3(393.2, 92.06, 82.0), 270.0], ["far", Vector3(347.5, 98.06, 83.5), 190.0], ["near", Vector3(364.8, 84.06, 44.2), 215.0]]
const TOP := Vector3(384.5, 108.1, 110.6)
const FOOT := Vector3(388.0, 84.05, 26.0)
const TUNED := "weather.a_tuned"
const LINE := "puzzle.a_lines.solved"
const OPEN := "shortcut.a_line.open"
## Warden sightings: where Kael must be, the walk it takes, the flag before it.
## [where Kael is, how near, the walk: it stops at the second point and looks]. Height 0 = the ground there.
const SEEN := [
	[Vector3(368, 90, 82), 46.0, [Vector3(288, 0, 103), Vector3(302, 0, 92), Vector3(290, 0, 76)]],
	[Vector3(376, 111, -110), 16.0, [Vector3(328, 106.2, -88), Vector3(352, 106.2, -88), Vector3(330, 106.2, -88)]],
	[Vector3(452, 85, -8), 26.0, [Vector3(478, 0, 72), Vector3(472, 0, 44), Vector3(484, 0, 72)]]]
const UNSEEN_LIMIT := 45.0      # after this long nearby it comes whether or not Kael is looking
var _unseen := 0.0

var r
var k
var g
var a
var glasses: Array[Node3D] = []
var lenses: Array[Node3D] = []
var rays: Array[Node3D] = []
var its: Array = []
var drums: Array[Node3D] = []
var rope: Node3D
var basket: Node3D
var warden: Node3D
var legs: Array = []
var _walk := {}
var _busy := false

func build() -> void:
	for i in 3:
		_glass(i)
	for i in 3:
		_winch(i)
	_line()
	r.record(self, Vector3(351.6, 93.12, -58.6), "a_weather_book", "note", 180.0)
	r.record(self, Vector3(371.6, 84.05, 20.6), "a_warden_steps", "note", 200.0)
	refresh()

# ------------------------------------------------------------------ the weather-glasses
func _dir(i: int) -> int:
	return int(GameState.get_flag("weather.a_dir%d" % i, GLASSES[i][2]))

func _yaw(i: int, n: int) -> float:
	var d: Vector3 = (GLASSES[i][1] as Vector3) - (GLASSES[i][0] as Vector3)
	return atan2(-d.x, -d.z) + TAU * n / 8.0

func _glass(i: int) -> void:
	var p: Vector3 = GLASSES[i][0]
	if i != 1:
		a.disc(self, p + Vector3(0, 0.25, 0), 2.6, 0.6, a.mat("ae_pave"), 0.0, 20)
		p.y += 0.25
	var h := Node3D.new()
	h.position = p
	add_child(h)
	a.piece(h, "ae_scope", Vector3.ZERO, 0.0, {"s": 1.2, "solid": false})
	k.collider(self, Vector3(1.0, 2.2, 1.0), p + Vector3(0, 1.1, 0))
	var ln: Node3D = a.piece(h, "ae_core", Vector3(0, 2.3, -0.9), 0.0, {"s": 0.16, "solid": false})
	k.inscription(self, p + Vector3(0, 0.5, 0) + Vector3(sin(_yaw(i, 0)), 0, cos(_yaw(i, 0))) * 1.75, rad_to_deg(_yaw(i, 0)) + 180.0, GLASSES[i][4], Vector2(1.9, 0.42), 24, Color("#f0dcae"), a.mat("ae_metal_plain"))
	rays.append(a.beam(self, p + Vector3(0, 2.2, 0), p + Vector3(0, 60, 0), 0.25, 1.1, Color("#ffe0a0"), 0.5))
	glasses.append(h)
	lenses.append(ln)
	var q := p + (Vector3(sin(_yaw(i, 0)), 0, cos(_yaw(i, 0))) * 2.0 if i < 2 else Vector3(-1.2, 0, 1.7))
	its.append(r.interact(self, q, "Set a lens in", GLASSES[i][3], func(gm): _use(i, gm), {"id": "weather:%d" % i, "radius": 2.6, "color": Color("#ffe0a0"),
		"condition": func() -> bool: return GameState.has_flag("npc.orin.lenses"),
		"blocked": "An empty brass eye on a turning post. Someone took the glass out, neatly, and kept the screws."}))

func _use(i: int, gm) -> void:
	if not GameState.has_flag("weather.a_seat%d" % i):
		GameState.set_flag("weather.a_seat%d" % i)
		gm.play_chime(0.3)
		gm.show_toast("The lens seats with a click. The picture in it shakes.", Color("#ffe0a0"))
		refresh()
		return
	if GameState.has_flag(TUNED) or _dir(i) == 0:
		gm.show_toast("The picture is still. " + _sight(i, 0), Color("#ffe0a0"))
		return
	var n := (_dir(i) + 1) % 8
	GameState.set_flag("weather.a_dir%d" % i, n)
	gm.play_chime(0.15 + 0.3 * float(n == 0))
	if n == 0:
		gm.show_toast("The picture stops shaking. " + _sight(i, 0), Color("#ffe6b0"), 5.0)
	else:
		gm.show_toast(_sight(i, n) + " The picture shakes.", Color("#c9d2e4"))
	if range(3).all(func(q): return GameState.has_flag("weather.a_seat%d" % q) and _dir(q) == 0):
		GameState.set_flag(TUNED)
		gm.show_title_card("THREE EYES OPEN")
		gm.show_toast("Down in Orison a bronze ring is humming.", Color("#ffe0a0"), 6.0)
		gm.save_now("")
	refresh()

func _sight(i: int, n: int) -> String:
	var yaw := _yaw(i, n)
	var best := ""
	var near := deg_to_rad(20.0)
	for s in SIGHTS:
		var d: Vector3 = (SIGHTS[s] as Vector3) - (GLASSES[i][0] as Vector3)
		var off := absf(wrapf(atan2(-d.x, -d.z) - yaw, -PI, PI))
		if off < near and Vector2(d.x, d.z).length() > 25.0:
			near = off
			best = s
	return "It looks at %s." % best if best != "" else "Cloud, and rock, and more cloud."

# ------------------------------------------------------------------ one line, three winches
func _winch(i: int) -> void:
	var e: Array = WINCHES[i]
	var w: Node3D = a.piece(self, "ae_winch", e[1], e[2], {"s": 0.85})
	drums.append(w)
	_mast((e[1] as Vector3) + Basis(Vector3.UP, deg_to_rad(e[2])) * Vector3(1.25, 0, 0), 4.6)
	r.interact(self, (e[1] as Vector3) + Basis(Vector3.UP, deg_to_rad(e[2])) * Vector3(0, 0, -1.3), "Take up", "the %s winch" % {"middle": "houses'", "far": "archive's", "near": "dock's"}[e[0]], func(gm): _wind(i, gm),
		{"id": "line:" + e[0], "radius": 2.2, "color": Color("#ffd27a"), "consumed_flag": LINE, "condition": func() -> bool: return GameState.has_flag("npc.cass.asked"),
		"blocked": "A slack winch on a slack line. Someone has hung a tag on it: ASK CASS."})

## A tapered timber mast in a stone shoe, bound with bronze.
func _mast(p: Vector3, h: float) -> void:
	k.cyl(self, 0.09, 0.15, h, p + Vector3(0, h * 0.5, 0), a.mat("ae_wood"), true, 12)
	k.cyl(self, 0.24, 0.32, 0.45, p + Vector3(0, 0.22, 0), a.mat("ae_lime"), false, 8)
	for q in [0.5, h * 0.55, h - 0.25]:
		k.cyl(self, 0.17 - 0.05 * q / h, 0.17 - 0.05 * q / h, 0.1, p + Vector3(0, q, 0), a.mat("ae_gold"), false, 12)
	k.sphere(self, 0.13, p + Vector3(0, h + 0.08, 0), a.mat("ae_gold"))

func _wind(i: int, gm) -> void:
	var n := int(GameState.get_flag("puzzle.a_lines.n", 0))
	gm.play_rumble()
	if i != n:
		GameState.set_flag("puzzle.a_lines.n", 0)
		gm.show_toast("The line screams and jumps its drums. All three go slack." if n > 0 or i != 0 else "", Color("#e8a890"), 5.0)
	else:
		GameState.set_flag("puzzle.a_lines.n", n + 1)
		gm.show_toast(["The middle takes the weight. The line lifts out of the cloud, dripping.", "The far end comes tight. Two notes, not quite the same.", "The near end closes, and the two notes become one."][n], Color("#ffe0a0"), 5.0)
		if n == 2:
			GameState.set_flag(LINE)
			gm.show_title_card("ONE NOTE")
			gm.save_now("")
	refresh()

func _line() -> void:
	rope = Node3D.new()
	add_child(rope)
	for e in [[TOP, Vector3(0, 0, 1.6)], [FOOT, Vector3(0, 0, -1.6)]]:
		_mast((e[0] as Vector3) + (e[1] as Vector3), 6.0)
		a.block(self, (e[0] as Vector3) + (e[1] as Vector3) * 0.4 + Vector3(0, 5.7, 0), Vector3(0.16, 0.2, 2.6), "ae_wood", 0.0, false)
		a.piece(self, "ae_sheave", (e[0] as Vector3) + (e[1] as Vector3) * 0.2 + Vector3(0, 5.4, 0), 90.0, {"s": 0.3, "solid": false})
	a.chain(rope, TOP + Vector3(0, 5.2, 0), FOOT + Vector3(0, 5.2, 0), 1.4, 0.6)
	basket = Node3D.new()
	add_child(basket)
	a.piece(basket, "ae_cage", Vector3(0, 0.02, 0), 0.0, {"s": 0.62, "solid": false})
	a.chain(basket, Vector3(0, 5.1, 0), Vector3(0, 3.2, 0), 0.0, 0.5)
	a.light(basket, Vector3(0, 2.1, 0), Color("#ffd49a"), 1.0, 6.0)
	for e in [[TOP, true], [FOOT, false]]:
		var top: bool = e[1]
		r.interact(self, (e[0] as Vector3) + Vector3(1.5, 0, 0), "Loose the brake" , "of the basket", func(gm): _ride(gm, top), {"id": "line:" + ("top" if top else "foot"), "radius": 2.4, "color": Color("#ffd27a"),
			"condition": func() -> bool: return GameState.has_flag(OPEN), "blocked": "A gallows post with no rope on it. The line it held goes off toward the hanging streets."})

func _ride(gm, from_top: bool) -> void:
	if _busy:
		return
	if bool(GameState.get_flag("puzzle.a_lines.low", true)) == from_top:
		GameState.set_flag("puzzle.a_lines.low", not from_top)
		gm.show_toast("The basket comes swaying along the line to you.")
		refresh()
		return
	_busy = true
	var p := TOP if from_top else FOOT
	var q := FOOT if from_top else TOP
	gm.player.global_position = p + Vector3(0, 1.0, 0)
	basket.position = p
	GameState.set_flag("puzzle.a_lines.low", from_top)
	gm.play_rumble()
	gm.play_motion([p.lerp(q, 0.5) + Vector3(0, 0.2, 0), q + Vector3(0, 1.0, 0)], 8.0, func():
		_busy = false
		refresh(), [basket], (q - p).normalized())

# ------------------------------------------------------------------ the Warden, passing
const PARTS := "res://assets/characters/cast/%s.glb"
## One part of the Warden: the sculpted one, or the old kit piece with `--old-cast`.
static func warden_part(art, at: Node3D, part: String) -> void:
	var p := PARTS % ("warden_" + part)
	if ResourceLoader.exists(p) and not "--old-cast" in OS.get_cmdline_user_args():
		at.add_child((load(p) as PackedScene).instantiate())
	else:
		art.piece(at, "ae_warden_" + part, Vector3.ZERO, 0.0, {"solid": false, "vis": 400.0})

func _make_warden() -> void:
	warden = Node3D.new()
	add_child(warden)
	warden_part(a, warden, "body")
	for e in [[-1.62, 1.55], [1.62, 1.55], [-1.62, -1.45], [1.62, -1.45]]:
		var hip := Node3D.new()
		hip.position = Vector3(e[0], -0.15, e[1])
		warden.add_child(hip)
		warden_part(a, hip, "thigh")
		var knee := Node3D.new()
		knee.position = Vector3(0, -2.3, 0)
		hip.add_child(knee)
		warden_part(a, knee, "shin")
		legs.append([hip, knee])

func _floor_at(point: Vector3, at: Vector3) -> float:
	return point.y if point.y != 0.0 else float(r.terrain.height_at(at.x, at.z))

## Kael is looking toward the place and nothing stands between.
func _in_view(at: Vector3) -> bool:
	var cam: Camera3D = g.camera
	var p := Vector3(at.x, _floor_at(at, at) + 6.0, at.z)
	if cam == null or cam.global_position.distance_to(p) < 20.0 or not cam.is_position_in_frustum(p):
		return false
	var q := PhysicsRayQueryParameters3D.create(cam.global_position, p, 0xffffffff, [g.player.get_rid()])
	return g.player.get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func _warden_tick(delta: float) -> void:
	var kael: Vector3 = g.player.global_position
	if _walk.is_empty():
		for i in SEEN.size():
			if not GameState.has_flag("warden.seen.%d" % (i + 1)) and kael.distance_to(SEEN[i][0]) < float(SEEN[i][1]) and not GameState.has_flag("puzzle.a_crown.solved"):
				_unseen += delta
				if _unseen < UNSEEN_LIMIT and not _in_view(SEEN[i][2][1]):
					return
				_unseen = 0.0
				if warden == null:
					_make_warden()
				warden.position = SEEN[i][2][0]
				_walk = {"n": i, "to": 1, "t": 0.0, "wait": 0.0}
				_fade(0.0)
				return
		return
	var i: int = _walk["n"]
	var path: Array = SEEN[i][2]
	_walk["t"] += delta
	var at: int = _walk["to"]
	if at >= path.size():
		_walk["wait"] += delta
		_fade(clampf(1.0 - _walk["wait"] / 3.0, 0.0, 1.0))
		if _walk["wait"] > 3.0:
			warden.visible = false
			_walk = {}
		return
	_fade(minf(_walk["t"] / 2.5, 1.0))
	var to: Vector3 = path[at] - warden.position
	to.y = 0.0
	if to.length() < 0.3:
		_walk["to"] = at + 1
		if at == 1:
			_walk["wait"] = -5.0      # it stops halfway, and looks
		return
	if at == 2 and _walk["wait"] < 0.0:
		_walk["wait"] += delta
		var d := kael - warden.position
		warden.rotation.y = lerp_angle(warden.rotation.y, atan2(-d.x, -d.z), delta * 1.2)
		_stand(delta)
		if _walk["wait"] >= 0.0:
			_walk["wait"] = 0.0
			GameState.set_flag("warden.seen.%d" % (i + 1))
			g.show_toast(["Something on four legs has stopped among the far pillars. It has a ring where a head should be.", "It is on the high aqueduct now. It waits until you have seen it.", "Closer, this time. It steps round a thorn bush and goes on."][i], Color("#cfd6f0"), 6.0)
		return
	var v := 2.2
	warden.position += to.normalized() * v * delta
	var gy := _floor_at(path[at], warden.position)
	warden.position.y = lerpf(warden.position.y, gy + 4.75, minf(delta * 3.0, 1.0)) if _walk["t"] > 0.2 else gy + 4.75
	warden.rotation.y = lerp_angle(warden.rotation.y, atan2(-to.x, -to.z), delta * 2.0)
	for q in 4:
		var ph: float = _walk["t"] * 2.6 + [0.0, PI, PI * 1.5, PI * 0.5][q]
		legs[q][0].rotation.x = -0.35 + sin(ph) * 0.34
		legs[q][1].rotation.x = 0.62 + maxf(0.0, cos(ph)) * 0.5

func _stand(delta: float) -> void:
	for q in 4:
		legs[q][0].rotation.x = lerpf(legs[q][0].rotation.x, -0.3, delta * 3.0)
		legs[q][1].rotation.x = lerpf(legs[q][1].rotation.x, 0.6, delta * 3.0)

func _fade(x: float) -> void:
	warden.visible = x > 0.0
	for n in warden.find_children("*", "GeometryInstance3D", true, false):
		(n as GeometryInstance3D).transparency = 1.0 - x

# ------------------------------------------------------------------
func refresh() -> void:
	var lit := GameState.has_flag("npc.orin.done")
	for i in 3:
		var seat := GameState.has_flag("weather.a_seat%d" % i)
		lenses[i].visible = seat
		rays[i].visible = lit
		its[i].verb = "Turn" if seat else "Set a lens in"
		var yaw := _yaw(i, _dir(i) if seat else int(GLASSES[i][2]))
		if glasses[i].is_inside_tree():
			glasses[i].create_tween().tween_property(glasses[i], "rotation:y", glasses[i].rotation.y + wrapf(yaw - glasses[i].rotation.y, -PI, PI), 0.6).set_trans(Tween.TRANS_SINE)
		else:
			glasses[i].rotation.y = yaw
	var open := GameState.has_flag(OPEN)
	rope.visible = GameState.has_flag(LINE)
	basket.visible = open
	if not _busy:
		var p := FOOT if bool(GameState.get_flag("puzzle.a_lines.low", true)) else TOP
		if basket.is_inside_tree() and basket.position.y > 1.0 and basket.position.distance_to(p) > 1.0:
			a.tween(basket, "position", p, 3.0)
		else:
			basket.position = p

func tick(delta: float) -> void:
	if g != null and is_instance_valid(g.player):
		_warden_tick(delta)
