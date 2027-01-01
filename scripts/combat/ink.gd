extends Node3D
## Kael's strikes as brush strokes (the look of the user's reference of 30 Dec 2026).
##   swing(id)      the great arcs a blow draws in the air, by attack: SWINGS
##   bite(...)      what happens where it lands: a line of light through the wound, ink thrown off it
##   ring(...)      the circle that closes behind him while he gathers a blow
##   king(...)      the shadow at his shoulder, striking with him on the great blows
##   the picture    colour leaves the world for a moment, ink closes in at the corners (ink_screen.gdshader)
## Only looks: when a blow hits and how hard stays in attack_data.gd. `--no-ink` turns it off.
## Gold is steel, red is the power in it. A foe's own warnings are on the foe and on the ground, never in the air.

const SHADER := preload("res://assets/shaders/fx_ink.gdshader")
const SCREEN := preload("res://assets/shaders/ink_screen.gdshader")
const UserSettings := preload("res://scripts/ui/user_settings.gd")
const GOLD := Color(1.0, 0.74, 0.20)
const RED := Color(1.0, 0.10, 0.14)
const POOL := 40
const LIGHT := 0.62      # how broad the brush is on a light blow: the sword and the man struck are to be seen through it

## id -> strokes: [roll, from, to, radius, width, heat, white, delay, squash, lift]
## roll 0 = flat round him, 90 = upright; the stroke starts on the side the blade starts. Angles in degrees, 90 = dead ahead.
const SWINGS := {
	"l1": [[24, -14, 196, 2.5, 1.38, 1.0, 0.50, 0.0, 0.85, 0.2], [38, 20, 214, 3.0, 0.60, 0.0, 0.40, 0.02, 0.8, 0.0]],
	"l2": [[-20, -14, 196, 2.6, 1.38, 1.0, 0.52, 0.0, 0.85, 0.2], [-42, 10, 230, 3.1, 0.56, 0.0, 0.62, 0.02, 0.8, 0.0]],
	"l3": [[8, -60, 250, 2.9, 1.59, 1.1, 0.50, 0.0, 0.95, 0.1], [30, -20, 200, 3.4, 0.70, 0.0, 0.36, 0.03, 0.8, 0.3], [-34, 0, 210, 2.4, 0.53, 0.0, 0.66, 0.04, 0.8, 0.0]],
	"l4": [[84, -70, 190, 3.3, 2.10, 1.5, 0.52, 0.0, 1.0, 0.0], [62, -30, 200, 3.9, 0.79, 0.0, 0.40, 0.02, 1.0, 0.0], [106, -60, 170, 2.8, 0.70, 0.5, 0.60, 0.03, 1.0, 0.0]],
	"h1": [[80, -80, 180, 3.3, 1.96, 1.4, 0.48, 0.0, 1.0, 0.0], [58, -40, 190, 3.8, 0.73, 0.0, 0.62, 0.02, 1.0, 0.0]],
	"h2": [[-6, -90, 270, 3.6, 1.96, 1.4, 0.48, 0.0, 1.0, 0.2], [16, -60, 240, 4.2, 0.79, 0.0, 0.40, 0.03, 0.9, 0.4]],
	"h3": [[-78, -60, 200, 3.4, 1.89, 1.4, 0.50, 0.0, 1.0, 0.0], [-56, -10, 210, 4.0, 0.70, 0.0, 0.40, 0.02, 1.0, 0.0]],
	"hf": [[4, -100, 262, 3.7, 2.10, 1.5, 0.48, 0.0, 1.0, 0.3], [-18, -60, 250, 4.3, 0.73, 0.0, 0.62, 0.05, 0.95, 0.5]],
	"hs": [[4, -100, 262, 3.4, 1.74, 1.3, 0.50, 0.0, 1.0, 0.2], [-16, -100, 262, 3.9, 1.38, 1.0, 0.42, 0.22, 1.0, 0.4], [14, -60, 250, 4.4, 0.70, 0.0, 0.62, 0.30, 1.0, 0.6]],
	"hc": [[86, -100, 196, 4.4, 2.83, 1.9, 0.50, 0.0, 1.0, 0.0], [64, -70, 200, 5.0, 0.96, 0.0, 0.38, 0.02, 1.0, 0.0], [110, -70, 180, 3.7, 0.88, 0.6, 0.62, 0.03, 1.0, 0.0]],
	"run": [[14, 0, 200, 3.2, 1.59, 1.2, 0.50, 0.0, 1.15, 0.2], [-30, 10, 190, 3.6, 0.60, 0.0, 0.40, 0.02, 1.1, 0.0]],
	"dodge": [[-4, -100, 262, 2.9, 1.52, 1.2, 0.50, 0.0, 1.0, 0.2], [24, -30, 220, 3.4, 0.60, 0.0, 0.62, 0.03, 0.9, 0.0]],
	"riposte": [[-30, -30, 210, 3.2, 1.74, 1.6, 0.52, 0.0, 0.95, 0.1], [40, -10, 200, 3.7, 0.70, 0.6, 0.40, 0.03, 0.9, 0.0]],
	"back": [[-24, -10, 200, 2.8, 1.38, 1.0, 0.50, 0.0, 0.9, 0.2]],
	"rheavy": [[88, -90, 200, 4.2, 2.61, 1.8, 0.50, 0.0, 1.0, 0.0], [66, -50, 205, 4.8, 0.88, 0.0, 0.40, 0.02, 1.0, 0.0]],
	"air": [[88, -80, 190, 3.6, 2.17, 1.6, 0.50, 0.0, 1.0, 0.0], [60, -40, 200, 4.2, 0.73, 0.0, 0.62, 0.02, 1.0, 0.0]],
	"ground": [[86, -90, 190, 3.5, 2.03, 1.4, 0.50, 0.0, 1.0, 0.0]],
	"void_slash": [[-20, -40, 220, 3.2, 1.89, 1.8, 0.30, 0.0, 0.95, 0.2], [10, -10, 200, 3.8, 0.79, 0.8, 0.30, 0.03, 0.9, 0.0]],
	"cast_rend": [[80, -80, 180, 3.4, 1.89, 1.7, 0.30, 0.0, 1.0, 0.0]],
	"cast_throw": [[18, -10, 200, 2.6, 1.16, 1.2, 0.35, 0.0, 0.9, 0.0]],
}
const RED_ONES := ["hc", "rheavy", "hf", "hs", "void_slash", "cast_rend", "cast_throw", "riposte", "ground", "air"]
const KING_ONES := ["hc", "rheavy", "hf", "void_slash", "l4"]      # l4 only when it was thrown in rhythm or the power is awake
const GREAT := ["hc", "rheavy", "hf", "hs", "air", "ground", "l4", "h1", "h2", "h3", "riposte"]

var c
var g
var screen: ShaderMaterial
var want := {"drain": 0.0, "corner": 0.0, "split": 0.0, "rush": 0.0}      # what a blow asks for; it runs out by itself
var hold := {}                   # what a scene or a memory asks for; it stays until it is taken away
var _shown := {}
var _live: Array = []
var _free: Array = []
var _strip: ArrayMesh
var _circle: Array = []
var shadow                       # hollow_king.gd
static var _off := -1

static func off() -> bool:
	if _off < 0:
		_off = 1 if OS.get_cmdline_user_args().has("--no-ink") else 0
	return _off == 1

func setup(combat) -> void:
	c = combat
	g = c.g
	name = "Ink"
	var d: TextureRect = g.get_node_or_null("WorldDisplay")
	if d != null:
		screen = ShaderMaterial.new()
		screen.shader = SCREEN
		d.material = screen
	shadow = preload("res://scripts/character/hollow_king.gd").new()
	add_child(shadow)
	shadow.setup(g)

func hue(id: String) -> Color:
	if GameState.has_flag("powers.back"): return Color("#ff5a44") if c.sev_t <= 0.0 else RED      # the red of the cape
	return RED if c.sev_t > 0.0 or id in RED_ONES or bool(c.atk_def.get("void", false)) else GOLD

# --- strokes ------------------------------------------------------------------------------------
func _mesh() -> ArrayMesh:
	if _strip != null:
		return _strip
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 56
	for i in n + 1:
		for j in 5:
			st.set_uv(Vector2(float(i) / n, j / 4.0))
			st.add_vertex(Vector3(float(i) / n, j / 4.0, 0))
	for i in n:
		for j in 4:
			var a := i * 5 + j
			for q in [a, a + 5, a + 6, a, a + 6, a + 1]:
				st.add_index(q)
	_strip = st.commit()
	return _strip

## o: any uniform of fx_ink.gdshader, plus dur (seconds it stays), draw (seconds it takes to be drawn), delay, follow.
func stroke(at: Transform3D, o: Dictionary) -> MeshInstance3D:
	if off():
		return null
	var mi: MeshInstance3D
	if not _free.is_empty():
		mi = _free.pop_back()
	elif _live.size() >= POOL:
		mi = _live.pop_front()["n"]
	else:
		mi = MeshInstance3D.new()
		mi.mesh = _mesh()
		mi.material_override = ShaderMaterial.new()
		(mi.material_override as ShaderMaterial).shader = SHADER
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	var m := mi.material_override as ShaderMaterial
	var base := {"a0": -0.6, "a1": 3.4, "radius": 2.6, "width": 0.8, "squash": 1.0, "lift": 0.0, "straight": 0.0, "heat": 0.0, "white": 0.5, "dense": 1.0, "hot": GOLD, "age": 0.0, "head": 0.0}
	for k in base:
		m.set_shader_parameter(k, o.get(k, base[k]))
	m.set_shader_parameter("seed", randf() * 60.0)
	var r: float = float(o.get("radius", 2.6)) + float(o.get("width", 0.8)) + 0.5
	mi.custom_aabb = AABB(Vector3(-r, -r, -r), Vector3(r, r, r) * 2.0)
	mi.global_transform = at
	mi.visible = false
	_live.append({"n": mi, "m": m, "t": -float(o.get("delay", 0.0)), "dur": float(o.get("dur", 0.42)), "draw": maxf(0.01, float(o.get("draw", 0.07))), "heat": float(o.get("heat", 0.0)), "cool": float(o.get("cool", 0.55)), "follow": o.get("follow")})
	return mi

func _frame(p: Vector3, f: Vector3, roll: float) -> Transform3D:
	# x = where the stroke begins, -z = the way he faces, y = up out of it; rolled about the way he faces.
	var b := Basis(Vector3(-f.z, 0, f.x), Vector3.UP, -f)
	return Transform3D(b * Basis(Vector3.BACK, deg_to_rad(roll)), p)

## The blow begins to fall: its strokes are drawn in three frames and stay in the air behind it.
func swing(id: String) -> void:
	if off() or not SWINGS.has(id):
		return
	var d: Dictionary = c.atk_def
	var sw: Array = d.get("sweep", [0, 0])
	var from_left := float(sw[0]) < float(sw[1])      # a0 of the strip is on his right
	var great := id in GREAT
	var col := hue(id)
	var p: Vector3 = c._kpos() + Vector3.UP * (0.25 if great else 0.15)
	var f: Vector3 = c._fwd()
	var draw := clampf(float(d["act"][1]) - float(d["act"][0]), 0.05, 0.12)
	for q in SWINGS[id]:
		var roll := float(q[0]) + randf_range(-5.0, 5.0)
		var a := deg_to_rad(float(q[1]))
		var b := deg_to_rad(float(q[2]))
		if absf(roll) > 50.0:      # upright: from behind and above, over, and down before him
			roll = absf(roll)
		elif from_left:
			a = PI - a
			b = PI - b
			roll = -roll
		var strength := float(q[5])
		stroke(_frame(p, f, roll), {"a0": a, "a1": b, "radius": float(q[3]) * randf_range(0.95, 1.06), "width": float(q[4]) * (1.0 if great else LIGHT), "heat": strength, "white": q[6], "delay": q[7],
			"squash": q[8], "lift": q[9], "hot": col, "draw": draw * (1.0 if strength > 0.0 else 1.5), "dur": 0.50 if great else 0.27, "cool": 0.5})
	if great:
		ask({"drain": 0.75, "corner": 0.35})
	else:
		ask({"drain": minf(0.40, 0.14 + 0.07 * float(c.chain))})
	if shadow != null and id in KING_ONES and (id != "l4" or bool(c.flow) or c.sev_t > 0.0 or c.arts.tier() > 0):
		shadow.strike_with(c, id, col)

## Where it lands. `deg`: how the cut lies across the view.
func bite(pos: Vector3, dir: Vector3, deg: float, heavy: bool, last: bool, col: Color) -> void:
	if off():
		return
	var cam: Camera3D = g.camera
	var k := 1.0 if last else 0.75 if heavy else 0.42
	# The line lies in the plane of the picture, so it is never seen end on.
	var b := cam.global_basis.orthonormalized() * Basis(Vector3.BACK, deg_to_rad(deg))
	var n := 3 if last else 2 if heavy else 1
	for i in n:
		var bb := b * Basis(Vector3.BACK, deg_to_rad(0.0 if i == 0 else randf_range(-34.0, 34.0)))
		var long := (3.4 + 3.2 * k) * (1.0 if i == 0 else randf_range(0.4, 0.7))
		stroke(Transform3D(bb, pos), {"straight": 1.0, "radius": long * 0.5, "width": (0.22 + 0.55 * k) * (1.0 if i == 0 else 0.5), "heat": (1.0 + 0.9 * k) * (1.0 if i == 0 else 0.6), "white": 0.46, "hot": col,
			"draw": 0.035, "dur": 0.20 + 0.16 * k, "cool": 0.8, "delay": 0.015 * i, "dense": 0.85})
		if heavy or last:      # the black thread through the middle of the light
			stroke(Transform3D(bb, pos + bb.z * 0.02), {"straight": 1.0, "radius": long * 0.62, "width": 0.05, "heat": 0.0, "white": 0.0, "draw": 0.03, "dur": 0.34, "dense": 1.6})
	throw(pos, dir, 1.0 if heavy or last else 0.55)
	if heavy or last:
		ask({"drain": 0.95 if last else 0.8, "corner": 0.75 if last else 0.5, "split": 5.0 if last else 3.0, "rush": 0.6 if last else 0.25}, pos)
	else:
		ask({"drain": 0.24, "split": 1.0}, pos)

## One cut of light with nothing behind it: what everything else in the fights uses (impact_fx.gd slash_flare).
func line(pos: Vector3, deg: float, k: float, col: Color) -> void:
	var b: Basis = g.camera.global_basis.orthonormalized() * Basis(Vector3.BACK, deg_to_rad(deg + randf_range(-6.0, 6.0)))
	stroke(Transform3D(b, pos), {"straight": 1.0, "radius": 1.5 * k, "width": 0.34 * minf(k, 2.0), "heat": 1.5, "white": 0.42, "hot": col, "draw": 0.035, "dur": 0.30, "cool": 0.8})
	stroke(Transform3D(b, pos + b.z * 0.02), {"straight": 1.0, "radius": 1.8 * k, "width": 0.045, "white": 0.0, "draw": 0.03, "dur": 0.34, "dense": 1.6})
	throw(pos, b.x, minf(1.0, 0.5 * k))

## Ink off the edge of it: flecks that fly, and one or two rags that hang.
func throw(pos: Vector3, dir: Vector3, k: float) -> void:
	c.fx.burst("ink", pos, dir + Vector3.UP * 0.35, k * 1.2)
	c.fx.burst("chalk", pos, dir + Vector3.UP * 0.25, k)
	var cam: Camera3D = g.camera
	for i in (3 if k > 0.8 else 1):
		var b := cam.global_basis.orthonormalized() * Basis(Vector3.BACK, randf() * TAU)
		var r := randf_range(0.5, 1.1) * (0.7 + k)
		stroke(Transform3D(b * Basis(Vector3.RIGHT, PI * 0.5), pos), {"a0": 0.0, "a1": randf_range(1.6, 3.2), "radius": r, "width": 0.22 * r, "white": randf_range(0.1, 0.6), "draw": 0.05, "dur": 0.4, "delay": 0.02 + 0.02 * i})

## Gathering a blow: rings close behind him, one after the other.
func gather(k: float, col: Color) -> void:
	if off():
		return
	var cam: Camera3D = g.camera
	var b := cam.global_basis.orthonormalized() * Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.UP, randf() * TAU)
	var p: Vector3 = c._kpos() + Vector3.UP * 0.35 - cam.global_basis.z * 0.5
	stroke(Transform3D(b, p), {"a0": 0.0, "a1": TAU * 0.96, "radius": lerpf(1.5, 1.05, k), "width": lerpf(0.18, 0.5, k), "white": lerpf(0.65, 0.35, k), "heat": k * 0.8, "hot": col, "draw": 0.22, "dur": 0.62, "cool": 0.9})
	ask({"drain": 0.35 + 0.4 * k, "corner": 0.5 * k})

## A parry: steel on steel, a cross of light and a ring flung open.
func turned(pos: Vector3, great: bool) -> void:
	if off():
		return
	bite(pos, -g.camera.global_basis.z, 38.0 if randf() < 0.5 else -38.0, true, great, GOLD)
	var b: Basis = g.camera.global_basis.orthonormalized() * Basis(Vector3.RIGHT, PI * 0.5)
	stroke(Transform3D(b, pos), {"a0": randf() * TAU, "a1": randf() * TAU + 5.0, "radius": 1.5 if great else 1.1, "width": 0.4, "heat": 1.0, "white": 0.6, "hot": GOLD, "draw": 0.08, "dur": 0.4})

# --- the picture --------------------------------------------------------------------------------
func ask(o: Dictionary, at = null) -> void:
	for k in o:
		want[k] = maxf(float(want.get(k, 0.0)), float(o[k]))
	if at != null and screen != null and not g.camera.is_position_behind(at):
		screen.set_shader_parameter("centre", (g.camera.unproject_position(at) / Vector2(g.render_viewport.size)).clamp(Vector2.ZERO, Vector2.ONE))

## A scene sets the picture and leaves it: look({"drain": 1.0, "paper": 1.0}); look({}) gives it back.
func look(o: Dictionary) -> void:
	hold = o

const FALL := {"drain": 1.5, "corner": 1.9, "split": 14.0, "rush": 4.0}

func _process(delta: float) -> void:
	for i in range(_live.size() - 1, -1, -1):
		var e: Dictionary = _live[i]
		var dt := delta
		e["t"] = float(e["t"]) + dt
		var t := float(e["t"])
		var mi: MeshInstance3D = e["n"]
		if t < 0.0:
			continue
		var dur := float(e["dur"])
		if t >= dur:
			mi.visible = false
			_live.remove_at(i)
			_free.append(mi)
			continue
		mi.visible = true
		var m: ShaderMaterial = e["m"]
		var u := t / dur
		m.set_shader_parameter("head", clampf(t / float(e["draw"]), 0.0, 1.0) * 1.05)
		m.set_shader_parameter("age", smoothstep(0.30, 1.0, u))
		m.set_shader_parameter("heat", float(e["heat"]) * (1.0 - smoothstep(0.12, float(e["cool"]) + 0.12, u)))
		if e["follow"] != null and is_instance_valid(e["follow"]):
			mi.global_position = (e["follow"] as Node3D).global_position
	if screen == null:
		return
	var soft := 0.55 if bool(UserSettings.get_("reduced_shake")) else 1.0
	for k in ["drain", "corner", "split", "rush", "paper", "dark", "keep"]:
		var v := float(want.get(k, 0.0)) * soft
		v = maxf(v, float(hold.get(k, 0.0)))
		if k == "keep":
			v = float(hold.get("keep", 1.0))
		var was := float(_shown.get(k, 1.0 if k == "keep" else 0.0))
		var now := move_toward(was, v, delta * (9.0 if k in ["drain", "corner"] and hold.is_empty() else 40.0 if k in ["split", "rush"] else 2.2))
		if now != was or not _shown.has(k):
			_shown[k] = now
			screen.set_shader_parameter(k, now)
		if want.has(k):
			want[k] = maxf(0.0, float(want[k]) - delta * float(FALL[k]))

func clear() -> void:
	for e in _live:
		(e["n"] as Node3D).visible = false
		_free.append(e["n"])
	_live.clear()
	for k in want:
		want[k] = 0.0
