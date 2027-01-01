extends RefCounted
## What the kingdoms gave Kael, as against what the fragment did: these cost Umbra and no corruption.
##
## EMBER EDGE (Q + R, after the Ashen Tyrant and the three forges). Varynth is lit along its join for a while.
##   In a fight: every cut sears (a wound that goes on burning, never the last of anybody), plate and shields give
##   twice as fast, and each heavy blow throws a short sheet of fire. In the world: whatever stands in the group
##   "ember_things" answers to a burning blade: roots burn, wax and iron give, cold forges take.
## UNDERTOW (Q + X, after the Drowned Sovereign). The last three seconds are pulled back out to sea. Everyone near is
##   dragged to where they stood then (or toward Kael, if they have not moved) and loses their footing; shots go home;
##   half of what Kael lost in those seconds comes back. In the world: "undertow_things" are pulled back too.
## ECHO (Q + Z, Frostbound). For a while the last thing Kael did is done again behind him, by something with the light of a memory
##   and none of the Hollow in it. In the world: "echo_things" (far/memory.gd) show what they were.

## SEVER (Q + V, the seventh, in the last hall). For a moment the lines that join everything to everything can be seen, and one can be cut:
##   whatever a foe has called up is taken from it, and its footing with it. In the world: "sever_things". It is what Varynth was made for.

const Flame := preload("res://scripts/world/far/flame.gd")
const DEFS := {
	"ember": {"name": "Ember Edge", "keys": "Q + R", "cost": 30.0, "cd": 16.0, "flag": "ability.ember_edge", "secs": 10.0},
	"undertow": {"name": "Undertow", "keys": "Q + X", "cost": 35.0, "cd": 9.0, "flag": "ability.undertow", "reach": 13.0},
	"echo": {"name": "Echo", "keys": "Q + Z", "cost": 15.0, "cd": 5.0, "flag": "ability.echo", "secs": 7.0},
	"sever": {"name": "Sever", "keys": "Q + V", "cost": 25.0, "cd": 20.0, "flag": "ability.sever", "reach": 11.0},
}
const HOT := Color("#ff7a26")
const TIDE := Color("#7fe0d8")
const BACK := 3.0

var c                       # kael_combat.gd
var g
var ember_t := 0.0
const MEMORY := Color("#7fc8ff")
var cds := {"ember": 0.0, "undertow": 0.0, "echo": 0.0, "sever": 0.0}
var echo_t := 0.0
var _again: Array = []      # blows to be struck a second time: [seconds, target, blow]
var used := {}
var told := 0.0
var _edge: MeshInstance3D
var _edge_mat: ShaderMaterial
var _light: OmniLight3D
var _glow := 0.0
var _burn := {}             # foe -> [seconds left, to the next bite]
var _was: Array = []        # [{"t", "hp", "foes": {foe: pos}}]
var _next := 0.0
var _tides: Array = []

func setup(combat) -> void:
	c = combat
	g = combat.g

func has(id: String) -> bool:
	if id == "echo":      # hers, not his: he has it again as soon as she has caught him up
		return GameState.has_flag("ability.echo") and (not GameState.has_flag("powers.taken") or GameState.has_flag("echo.hers"))
	return GameState.has_flag(DEFS[id]["flag"]) and not gone()

## Between the lake and the last hall the voice has everything back that it lent (Chapters 6 and 7).
static func gone() -> bool: return GameState.has_flag("powers.taken") and not GameState.has_flag("powers.back")

func lit() -> bool:
	return ember_t > 0.0

func secs() -> float:
	return float(DEFS["ember"]["secs"]) + (5.0 if GameState.has_flag("ember.tempered") else 0.0)

## Calling back a place costs nothing: nobody should be stuck at a gap for want of a fight.
func cost(id: String) -> float:
	return 0.0 if id == "echo" and near_memory() != null or id == "sever" and near_line() != null else float(DEFS[id]["cost"])

## "" when it was thrown, otherwise why not.
func cast(id: String) -> String:
	var d: Dictionary = DEFS[id]
	if not has(id):
		return "unlearned"
	if c.atk != "" or c.stunned() or g.player_dead:
		return "busy"
	if float(cds[id]) > 0.0 or id == "ember" and lit():
		return "cooldown"
	if c.arts.umbra < cost(id):
		g._show_message("Not enough Umbra. Strike, parry, endure.")
		return "umbra"
	c.arts.umbra -= cost(id)
	cds[id] = float(d["cd"])
	used[id] = int(used.get(id, 0)) + 1
	_cast = id
	c._start("undertow" if id in ["echo", "sever"] else id)      # the same reach of the hand
	return ""

var _cast := ""
func release(id: String) -> void:
	if id == "undertow" and _cast in ["echo", "sever"]:
		id = _cast
	if id == "ember":
		_light_up()
	elif id == "undertow":
		_undertow()
	elif id == "echo":
		_echo()
	elif id == "sever":
		_sever()

# ------------------------------------------------------------------------------------------- Sever
const CAPE := Color("#e8483c")
func near_line() -> Node3D:
	for n in g.get_tree().get_nodes_in_group("sever_things"):
		if (n as Node3D).global_position.distance_to(c._kpos()) < float(n.get_meta("reach", 12.0)) and n.can():
			return n
	return null

func _sever() -> void:
	var p: Vector3 = c._kpos()
	c.sfx("sword_draw", p, 2.0, 1.5)
	c.sfx("silence", p, 2.0, 0.7)
	c.slow_motion(0.35, 0.3)
	c._fov_kick = -5.0
	c.fx.flash(p + Vector3.UP * 0.6, CAPE, 5.0, 9.0)
	var l := near_line()
	if l != null:
		l.cut()
		return
	for t in c.targets():
		var n: Node3D = t.node()
		var rel: Vector3 = c._flat(n.global_position - p)
		if rel.length() > float(DEFS["sever"]["reach"]) + float(t.radius()): continue
		thread(p + Vector3.UP * 0.2, n.global_position + Vector3.UP * 0.5, 0.35)
		c.fx.burst("spark", n.global_position + Vector3.UP * 0.8, rel.normalized(), 2.0)
		t.hit({"dmg": 22.0, "poise": 70.0, "dir": rel.normalized(), "str": "heavy", "msg": "SEVER", "pos": n.global_position + Vector3.UP, "knock": 2.0, "break": true, "sever": true})

## A fine bright line between two places, for `secs` (0 = until it is freed).
func thread(a: Vector3, b: Vector3, secs := 0.0, col := Color("#ffe9c8"), wide := 0.012) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := CylinderMesh.new()
	m.top_radius = wide
	m.bottom_radius = wide
	m.height = 1.0
	m.radial_segments = 5
	m.rings = 1
	mi.mesh = m
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mt.albedo_color = col
	mi.material_override = mt
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_grain", true)
	g.world_root.add_child(mi)
	string(mi, a, b)
	if secs > 0.0:
		var tw := mi.create_tween()
		tw.tween_property(mt, "albedo_color:a", 0.0, secs)
		tw.tween_callback(mi.queue_free)
	return mi

static func string(mi: Node3D, a: Vector3, b: Vector3) -> void:
	var d := b - a
	if d.length() < 0.01: return
	var y := d.normalized()
	var x := y.cross(Vector3.UP if absf(y.y) < 0.98 else Vector3.RIGHT).normalized()
	mi.global_transform = Transform3D(Basis(x, d, x.cross(y)), (a + b) * 0.5)

# ------------------------------------------------------------------------------------------- Echo
func near_memory() -> Node3D:
	var best: Node3D = null
	var d := INF
	for n in g.get_tree().get_nodes_in_group("echo_things"):
		var l: float = (n as Node3D).global_position.distance_to(c._kpos())
		if l < float(n.get_meta("reach", 9.0)) and l < d and n.can():
			d = l
			best = n
	return best

func _echo() -> void:
	var p: Vector3 = c._kpos()
	var foot: Vector3 = c.feet()
	c.sfx("spirit", p, 0.0, 1.5)
	c.sfx("parry", p, -8.0, 1.7)
	c.fx.ring(foot + Vector3.UP * 0.08, 9.0, Color(MEMORY, 0.7), 0.9)
	c.fx.burst("frost", p, Vector3.UP, 1.2)
	c._fov_kick = -3.0
	var world := false
	for n in g.get_tree().get_nodes_in_group("echo_things"):
		if (n as Node3D).global_position.distance_to(p) < float(n.get_meta("reach", 9.0)) and n.has_meta("recall"):
			if bool((n.get_meta("recall") as Callable).call()):
				world = true
				c.fx.burst("frost", (n as Node3D).global_position + Vector3.UP, Vector3.UP, 1.6)
	if world:
		cds["echo"] = 1.2
	echo_t = float(DEFS["echo"]["secs"])

## Kael as he was a moment ago: the same bones, drawn again out of the last half second.
const LATE := 0.42
var _late: Node3D
var _late_sk: Skeleton3D
var _late_blade: Node3D
var _late_m: ShaderMaterial
var _poses: Array = []      # [time, body, blade, [bone poses]]
var _late_k := 0.0

func _make_late() -> void:
	var sk: Skeleton3D = g.kael_model.sk
	_late = Node3D.new()
	_late.name = "EchoOfKael"
	_late.top_level = true
	g.world_root.add_child(_late)
	_late_m = ShaderMaterial.new()
	_late_m.shader = load("res://assets/shaders/recall_shape.gdshader")
	_late_m.set_shader_parameter("col", MEMORY)
	_late_sk = Skeleton3D.new()
	_late.add_child(_late_sk)
	for i in sk.get_bone_count():
		_late_sk.add_bone(sk.get_bone_name(i))
	for i in sk.get_bone_count():
		_late_sk.set_bone_parent(i, sk.get_bone_parent(i))
		_late_sk.set_bone_rest(i, sk.get_bone_rest(i))
	for n in sk.get_children():
		var mi := n as MeshInstance3D
		if mi != null and mi.skin != null and mi.visible:
			var q := MeshInstance3D.new()
			q.mesh = mi.mesh
			q.skin = mi.skin
			q.material_override = _late_m
			q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_late_sk.add_child(q)
			q.skeleton = NodePath("..")
	_late_blade = Node3D.new()
	_late.add_child(_late_blade)
	for n in (g.sword_grip as Node3D).find_children("*", "MeshInstance3D", true, false):
		if n == _edge or not (n as MeshInstance3D).visible:
			continue
		var q := MeshInstance3D.new()
		q.mesh = n.mesh
		q.material_override = _late_m
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_late_blade.add_child(q)
		q.transform = (g.sword_grip as Node3D).global_transform.affine_inverse() * (n as Node3D).global_transform

func _follow_late(delta: float) -> void:
	_late_k = move_toward(_late_k, 1.0 if echo_t > 0.0 else 0.0, delta * 2.0)
	if _late_k <= 0.0:
		if _late != null:
			_late.visible = false
			_poses.clear()
		return
	if g.kael_model == null or g.kael_model.get("sk") == null or g.sword_grip == null or not is_instance_valid(g.sword_grip):
		return
	if _late == null or not is_instance_valid(_late):
		_make_late()
	var sk: Skeleton3D = g.kael_model.sk
	var now := Time.get_ticks_msec() * 0.001
	var b := []
	for i in sk.get_bone_count():
		b.append(sk.get_bone_pose(i))
	_poses.append([now, sk.global_transform, (g.sword_grip as Node3D).global_transform, b])
	while _poses.size() > 1 and now - float(_poses[1][0]) > LATE:
		_poses.pop_front()
	var e: Array = _poses[0]
	_late.visible = (e[1] as Transform3D).origin.distance_to(sk.global_position) > 0.12 or c.atk != ""
	_late_m.set_shader_parameter("k", _late_k * 1.5)
	_late_sk.global_transform = e[1]
	_late_blade.global_transform = e[2]
	for i in b.size():
		_late_sk.set_bone_pose(i, e[3][i])

func _tick_echo(delta: float) -> void:
	if has("echo"):
		_follow_late(delta)
	echo_t = maxf(0.0, echo_t - delta)
	for i in range(_again.size() - 1, -1, -1):
		var e: Array = _again[i]
		e[0] -= delta
		if e[0] > 0.0:
			continue
		_again.remove_at(i)
		var t = e[1]
		if not t.alive() or not is_instance_valid(t.node()):
			continue
		var at: Vector3 = t.node().global_position + Vector3.UP
		c.fx.burst("frost", at, e[2]["dir"], 0.9)
		c.sfx("hit_flesh", at, -6.0, 1.5)
		t.hit(e[2])

# ------------------------------------------------------------------------------------------- Ember Edge
func _light_up() -> void:
	ember_t = secs()
	var at: Vector3 = c._hilt()
	c.sfx("root_burst", at, 1.0, 1.35)
	c.sfx("hit_metal", at, 2.0, 0.7)
	c.fx.burst("ember", c._tip(), Vector3.UP, 2.4)
	c.fx.burst("ember", at, Vector3.UP, 1.6)
	c.fx.flash(at + Vector3.UP * 0.4, HOT, 7.0, 7.0)
	c.fx.ring(c.feet() + Vector3.UP * 0.06, 3.4, Color(HOT, 0.8), 0.5)
	c.hitstop(0.05)
	c._fov_kick = -4.0
	for t in c.targets():      # it is hot to stand next to
		var rel: Vector3 = c._flat(t.node().global_position - c._kpos())
		if rel.length() < 3.2 + float(t.radius()):
			t.hit({"dmg": 8.0, "poise": 26.0, "dir": rel.normalized(), "str": "heavy", "msg": "EMBER EDGE", "pos": t.node().global_position + Vector3.UP, "knock": 5.0, "break": true})
			sear(t)
	touch_world()

func sear(t) -> void:
	_burn[t] = [4.0, 0.5]

## Called by every blow Kael lands while the edge is lit. Returns the changed blow.
func strike(t, info: Dictionary) -> Dictionary:
	if echo_t > 0.0 and not info.has("echo"):
		var b := info.duplicate()
		b["dmg"] = float(info["dmg"]) * 0.45
		b["poise"] = float(info["poise"]) * 0.6
		b["msg"] = "ECHO"
		b["echo"] = true
		_again.append([0.42, t, b])
	if not lit():
		return info
	info["dmg"] = float(info["dmg"]) * 1.18
	info["poise"] = float(info["poise"]) * (1.9 if t.material() == "metal" or t.turns(info["dir"], "light") else 1.25)
	info["break"] = true
	info["ember"] = true
	sear(t)
	c.fx.burst("ember", info["pos"], (info["dir"] as Vector3) + Vector3.UP * 0.7, 1.5 if String(info["str"]) == "heavy" else 0.8)
	if String(info["str"]) == "heavy":
		for o in c.targets():
			if o != t and c._flat(o.node().global_position - t.node().global_position).length() < 2.6 + float(o.radius()):
				o.hit({"dmg": 12.0, "poise": 14.0, "dir": info["dir"], "str": "light", "msg": "EMBER EDGE", "pos": o.node().global_position + Vector3.UP, "knock": 2.5})
				sear(o)
	return info

## Things in the world that answer to it: nodes in "ember_things" with a Callable in the meta "burn" (and maybe "reach").
func touch_world() -> void:
	if not lit():
		return
	var p: Vector3 = c._kpos()
	var ahead: Vector3 = p + c._fwd() * 1.4
	for n in g.get_tree().get_nodes_in_group("ember_things"):
		var at: Vector3 = (n as Node3D).global_position
		if (at.distance_to(ahead) < float(n.get_meta("reach", 3.0)) or at.distance_to(p) < float(n.get_meta("reach", 3.0))) and n.has_meta("burn"):
			var f: Callable = n.get_meta("burn")
			n.remove_from_group("ember_things")
			c.fx.burst("ember", at + Vector3.UP, Vector3.UP, 2.6)
			c.sfx("root_burst", at, 1.0, 1.1)
			f.call()

func _blade(delta: float) -> void:
	_glow = move_toward(_glow, 1.0 if lit() else 0.0, delta * (4.0 if lit() else 1.6))
	if _glow <= 0.0:
		if _edge != null:
			_edge.visible = false
			_light.visible = false
		return
	var grip = g.get("sword_grip")
	if grip == null or not is_instance_valid(grip):
		return
	if _edge == null or not is_instance_valid(_edge):
		_make_edge()
	if _edge.get_parent() != grip:
		if _edge.get_parent() != null:
			_edge.get_parent().remove_child(_edge)
		grip.add_child(_edge)
	_edge.visible = true
	_light.visible = true
	_edge_mat.set_shader_parameter("k", _glow * (0.55 + 0.45 * clampf(ember_t / 1.5, 0.0, 1.0)))
	_edge_mat.set_shader_parameter("swing", 1.0 if c.atk != "" else 0.0)
	_light.global_position = (c._hilt() as Vector3).lerp(c._tip(), 0.6)
	_light.light_energy = _glow * (1.7 + 0.35 * sin(Time.get_ticks_msec() * 0.021) + 0.2 * sin(Time.get_ticks_msec() * 0.047))

func _make_edge() -> void:
	# A narrow sheet laid along the blade twice, crossed: the join in the steel burning, and flame standing off the edge.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q in 2:
		var out := Vector3.RIGHT if q == 0 else Vector3.UP
		for v in [[0, -1], [1, -1], [1, 1], [0, -1], [1, 1], [0, 1]]:
			st.set_uv(Vector2(v[0], v[1] * 0.5 + 0.5))
			st.set_uv2(Vector2(q, 0))
			st.add_vertex(Vector3(0, 0, -0.16 - 1.12 * v[0]) + out * v[1] * (0.17 if q == 0 else 0.13))
	_edge = MeshInstance3D.new()
	_edge.mesh = st.commit()
	_edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_edge.custom_aabb = AABB(Vector3(-1, -1, -2), Vector3(2, 2, 3))
	var sh := Shader.new()
	sh.code = "shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, blend_add, depth_draw_never;
uniform float k = 0.0;
uniform float swing = 0.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
varying float side;
void vertex() { side = UV2.x; }
void fragment() {
	float along = UV.x, y = abs(UV.y - 0.5) * 2.0;
	float t = TIME;
	float n = vn(vec2(along * 7.0 - t * 5.0, UV.y * 3.0 + side * 9.0 - t * 1.4)) * 0.62 + vn(vec2(along * 17.0 - t * 9.0, UV.y * 7.0 + side * 3.0)) * 0.38;
	float taper = smoothstep(0.0, 0.10, along) * smoothstep(1.0, 0.72, along);
	float seam = (1.0 - smoothstep(0.015, 0.085, y)) * smoothstep(0.0, 0.05, along) * smoothstep(1.0, 0.94, along) * (0.7 + 0.3 * n);
	float body = smoothstep(0.30 + y * 0.9, 0.85 + y * 0.5, n + taper * 0.42) * taper;
	float a = clamp(max(seam, body * 0.85), 0.0, 1.0) * k;
	vec3 c = mix(vec3(0.85, 0.10, 0.012), vec3(1.0, 0.42, 0.07), smoothstep(0.1, 0.7, body));
	c = mix(c, vec3(1.0, 0.80, 0.42), max(seam, smoothstep(0.75, 1.0, body) * (1.0 - y)));
	ALBEDO = c * (1.5 + 0.5 * swing);
	ALPHA = a;
}"
	_edge_mat = ShaderMaterial.new()
	_edge_mat.shader = sh
	_edge.material_override = _edge_mat
	_light = OmniLight3D.new()
	_light.light_color = HOT
	_light.omni_range = 6.0
	_light.shadow_enabled = false
	g.world_root.add_child(_light)

# ------------------------------------------------------------------------------------------- Undertow
func _undertow() -> void:
	var p: Vector3 = c._kpos()
	var foot: Vector3 = c.feet()
	var then: Dictionary = _was[0] if not _was.is_empty() else {"foes": {}, "hp": g.player_health}
	c.sfx("spirit", p, 3.0, 0.55)
	c.sfx("slam", p, -1.0, 0.6)
	_ring(foot, float(DEFS["undertow"]["reach"]))
	c._fov_kick = 7.0
	c.slow_motion(0.22, 0.35)
	for t in c.targets():
		var n: Node3D = t.node()
		var rel: Vector3 = c._flat(n.global_position - p)
		if rel.length() > float(DEFS["undertow"]["reach"]) + float(t.radius()):
			continue
		var home: Vector3 = then["foes"].get(n.get_instance_id(), n.global_position)
		if c._flat(home - n.global_position).length() < 2.2:      # it has been standing there: it comes to him instead
			home = p + rel.normalized() * minf(rel.length(), 2.2)
		var big: bool = t.boss() or float(t.mass()) >= 1.6
		c.fx.burst("frost", n.global_position + Vector3.UP * 0.8, (home - n.global_position).normalized() + Vector3.UP * 0.3, 1.8)
		var info := {"dmg": 14.0, "poise": 46.0 if big else 60.0, "dir": c._flat(home - n.global_position).normalized() if home.distance_to(n.global_position) > 0.1 else -rel.normalized(), "str": "heavy", "msg": "UNDERTOW", "pos": n.global_position + Vector3.UP, "knock": 0.0, "break": true}
		if not big:
			info["pull"] = home
		t.hit(info)
	for q in g.combat_dir.projectiles if g.combat_dir != null and g.combat_dir.get("projectiles") != null else []:
		if not bool(q.get("reflected", false)) and not bool(q.get("unblockable", false)):
			q["reflected"] = true
			q["dir"] = -(q["dir"] as Vector3)
	var lost := float(then["hp"]) - float(g.player_health)
	if lost > 1.0:
		g.player_health = minf(g.player_max_health, g.player_health + lost * 0.5)
		c.fx.burst("frost", p, Vector3.UP, 1.0)
	for n in g.get_tree().get_nodes_in_group("undertow_things"):
		if (n as Node3D).global_position.distance_to(p) < float(n.get_meta("reach", 14.0)) and n.has_meta("pull"):
			(n.get_meta("pull") as Callable).call()

## Water that runs in along the ground, not out.
func _ring(at: Vector3, r: float) -> void:
	for i in 3:
		var mi := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2.ONE * 2.0
		mi.mesh = pm
		var sh := ShaderMaterial.new()
		sh.shader = preload("res://assets/shaders/undertow.gdshader")
		sh.set_shader_parameter("seed", float(i) * 3.7)
		mi.material_override = sh
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.world_root.add_child(mi)
		mi.global_position = at + Vector3.UP * (0.07 + 0.04 * i)
		_tides.append({"n": mi, "m": sh, "t": -0.12 * i, "r": r})

func _tick_tides(delta: float) -> void:
	for i in range(_tides.size() - 1, -1, -1):
		var e: Dictionary = _tides[i]
		e["t"] = float(e["t"]) + delta
		var u := clampf(float(e["t"]) / 0.75, 0.0, 1.0)
		var s := lerpf(float(e["r"]), 1.0, ease(u, 0.55))
		(e["n"] as Node3D).scale = Vector3(s, 1, s)
		(e["n"] as Node3D).visible = float(e["t"]) >= 0.0
		e["m"].set_shader_parameter("k", sin(u * PI))
		if u >= 1.0:
			(e["n"] as Node).queue_free()
			_tides.remove_at(i)

# -------------------------------------------------------------------------------------------
func tick(delta: float) -> void:
	for id in cds:
		cds[id] = maxf(0.0, float(cds[id]) - delta)
	if lit():
		ember_t = maxf(0.0, ember_t - delta)
		if ember_t <= 0.0:
			c.sfx("silence", c._hilt(), -4.0, 1.4)
			c.fx.burst("dust", c._tip(), Vector3.UP, 0.6)
		elif c.atk != "" and String(c.atk_def.get("str", "")) != "special":
			touch_world()
	_blade(delta)
	_tick_echo(delta)
	for t in _burn.keys():
		if not t.alive():
			_burn.erase(t)
			continue
		var e: Array = _burn[t]
		e[0] -= delta
		e[1] -= delta
		if e[1] <= 0.0:
			e[1] = 0.5
			var n: Node3D = t.node()
			c.fx.burst("ember", n.global_position + Vector3.UP * float(t.height()) * 0.5, Vector3.UP, 0.5)
			if t.boss():
				if float(g.enemy_health) > 12.0:
					g.enemy_health = float(g.enemy_health) - 2.0
			elif t.get("hp") != null and float(t.hp) > 6.0:
				t.hp -= 3.0
		if e[0] <= 0.0:
			_burn.erase(t)
	_next -= delta
	if _next <= 0.0 and has("undertow"):
		_next = 0.15
		var foes := {}
		for t in c.targets():
			foes[t.node().get_instance_id()] = t.node().global_position
		_was.append({"foes": foes, "hp": g.player_health})
		while _was.size() > int(BACK / 0.15):
			_was.pop_front()
	_tick_tides(delta)

func clear() -> void:
	ember_t = 0.0
	echo_t = 0.0
	_again.clear()
	_burn.clear()
	_was.clear()
