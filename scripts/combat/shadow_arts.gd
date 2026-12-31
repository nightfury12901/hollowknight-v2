extends RefCounted
## The fragment's powers: what they cost, what they do, and what they do to Kael.
##
## Umbra pays for them. It comes from fighting well (blows, parries, dodges), slowly by itself, never
## past 100. Corruption (0-100, the story's own number) changes them: at 25 the fragment starts to
## answer. The arts hit harder, and Kael may cast without enough Umbra, paying in blood and in more
## corruption. At 50 they grow and lose their colour. At 75 Hollow Release burns its owner.
## The arts never push corruption past 95: the possession at 100 belongs to the story.

const ARTS := {
	"void_slash": {"name": "Severing Wave", "keys": "Q + LMB", "cost": 30.0, "cd": 1.0, "taint": 0.4},
	"grasp": {"name": "Umbral Grasp", "keys": "Q + E", "cost": 20.0, "cd": 2.5, "taint": 0.3},
	"burst": {"name": "Shadow Burst", "keys": "Q + RMB", "cost": 40.0, "cd": 3.0, "taint": 0.6},
}
const START := 60.0
const REGEN := 2.2
const TAINT_CAP := 95.0
const GRASP_RANGE := 18.0

var c            # kael_combat.gd
var g
var umbra := START
var idle_t := 0.0
var _tendrils: Array = []
var _fields: Array = []
var _tendril_mat: ShaderMaterial
var casts := {}

func setup(combat) -> void:
	c = combat
	g = combat.g

static func tier() -> int:
	return 0 if GameState.corruption < 25.0 else 1 if GameState.corruption < 50.0 else 2 if GameState.corruption < 75.0 else 3

func power() -> float:
	return (1.0 + 0.12 * tier()) * (1.35 if c.sev_t > 0.0 else 1.0)

func color() -> Color:
	if c != null and c.ink != null and not c.Ink.off():      # in the ink the power is red; it pales as it takes him
		return [Color("#ff1c30"), Color("#f01028"), Color("#ffb0a8"), Color("#fff0ec")][tier()]
	return [Color("#a35cff"), Color("#8a3cf0"), Color("#d9ccf2"), Color("#f4eeff")][tier()]

func taint(amount: float) -> void:
	if GameState.corruption < TAINT_CAP:
		GameState.add_corruption(minf(amount, TAINT_CAP - GameState.corruption))

func gain(amount: float) -> void:
	umbra = minf(100.0, umbra + amount)

func cost(id: String) -> float:
	return float(ARTS[id]["cost"]) * (0.5 if c.sev_t > 0.0 and c.has_tech("release2") else 1.0)

## Returns why not, or "" when it was cast.
func cast(id: String) -> String:
	var a: Dictionary = ARTS[id]
	if not c.has_tech(id):
		g._show_message(String(a["name"]).to_upper() + " is not yet learned  [K]")
		return "unlearned"
	if c.atk != "" or c.stunned():
		return "busy"
	if float(c.cds[id]) > 0.0:
		return "cooldown"
	if g.get("story") != null:
		g.story.first_power()
	var need := cost(id)
	if umbra < need:
		if tier() < 1 or g.player_health < 20.0:
			g._show_message("Not enough Umbra. Strike, parry, endure.")
			return "umbra"
		# The fragment offers the rest, for a price.
		var bite := (need - umbra) * 0.4
		g.player_health = maxf(1.0, g.player_health - bite)
		g._add_floater(g.player.global_position + Vector3.UP * 2.1, "-" + str(roundi(bite)), Color("#c08cff"), 18)
		taint(1.5)
		umbra = 0.0
		if not GameState.has_flag("corruption.overdrew"):
			GameState.set_flag("corruption.overdrew")
			g.show_toast("There was not enough. The fragment gave you the rest, and took what it liked.", Color("#d8b4ff"), 5.0)
	else:
		umbra -= need
	c.cds[id] = float(a["cd"])
	casts[id] = int(casts.get(id, 0)) + 1
	taint(float(a["taint"]))
	c._start(id)
	return ""

# ------------------------------------------------------------------------------------------------
func release(id: String) -> void:
	match id:
		"void_slash":
			_wave()
		"burst":
			_burst()
		"grasp":
			_grasp()

func _wave() -> void:
	var f: Vector3 = c._fwd()
	var t = c.aim_foe(28.0)
	var aim := f
	if t != null:
		aim = (c.aim_point(t) - (c._kpos() + Vector3.UP * 0.3)).normalized()
	var many: bool = c.sev_t > 0.0 and c.has_tech("release2")
	for deg in ([-16.0, 0.0, 16.0] if many else [0.0]):
		c.spawn_wave(aim.rotated(Vector3.UP, deg_to_rad(deg)), 36.0 * power(), color(), 1.0 + 0.18 * tier(), t)

func _burst() -> void:
	var p: Vector3 = c._kpos()
	var r := 4.8 + 0.5 * tier()
	var foot: Vector3 = c.feet()
	# Torn sheets of shadow run out along the ground to the edge of the blow; rags of it follow.
	c.fx.shroud(foot, r * 1.12, 0.85, color())
	for i in range(4):
		var a := TAU * (i + randf() * 0.5) / 4.0
		c.fx.burst("shade", foot + Vector3(cos(a), 0.25, sin(a)) * r * 0.45, Vector3(cos(a), 0.3, sin(a)), 1.2)
	c.fx.burst("void", foot + Vector3.UP * 0.3, Vector3.UP, 0.8)
	c.fx.burst("ember", foot + Vector3.UP * 0.3, Vector3.UP, 1.6)
	c.fx.crack(foot, r * 0.55, color())
	c.fx.flash(p + Vector3.UP * 0.4, color(), 6.0, 8.0)
	if not c.Feel.on(g):
		c.focus(p, Color(0.16, 0.05, 0.3), 0.75, 0.35)
	c.sfx("slam", p, 0.0, 0.7)
	for tg in c.targets():
		var rel: Vector3 = c._flat(tg.node().global_position - p)
		if rel.length() - float(tg.radius()) <= r:
			var d := rel.normalized() if rel.length() > 0.05 else c._fwd() as Vector3
			tg.hit({"dmg": 30.0 * power(), "poise": 40.0, "dir": d, "str": "heavy", "msg": "SHADOW BURST", "pos": tg.node().global_position + Vector3.UP, "knock": 11.0, "down": true, "break": true})
			c.fx.burst("void", tg.node().global_position + Vector3.UP, d, 1.0)
	if c.Feel.on(g):
		c.weigh("last")
		c.sfx("hit_stone", p, 3.0, 0.7)
	else:
		c.hitstop(0.08)
	if c.has_tech("burst2"):
		_fields.append({"pos": foot, "r": r * 0.8, "t": 6.0, "tick": 0.0, "disc": c.fx.void_field(foot, r * 0.8, 6.0)})

func _grasp() -> void:
	var t = c.aim_foe(GRASP_RANGE)
	var hand: Vector3 = c.off_hand()
	if t == null:
		c.fx.burst("void", hand + c._fwd() * 1.5, c._fwd(), 0.8)
		_tendril(hand, hand + c._fwd() * 6.0, null)
		return
	var n: Node3D = t.node()
	var mid := n.global_position + Vector3.UP * minf(1.2, float(t.height()) * 0.5)
	var ex: Array = [g.player.get_rid()]
	if n is CollisionObject3D:
		ex.append((n as CollisionObject3D).get_rid())
	var wall: Dictionary = c._los(c._kpos() + Vector3.UP * 0.5, mid, ex)
	if not wall.is_empty() and not t.boss():
		_tendril(hand, wall["position"], null)
		c.fx.burst("void", wall["position"], wall["normal"], 1.0)
		return
	_tendril(hand, mid, t)
	var rel: Vector3 = c._flat(n.global_position - c._kpos())
	var d := rel.normalized()
	c.fx.burst("void", mid, -d, 1.6)
	var heavy: bool = t.boss() or float(t.mass()) >= 1.6
	var info := {"dmg": 10.0 * power(), "poise": 28.0, "dir": -d, "str": "light", "msg": "UMBRAL GRASP", "pos": mid, "knock": 0.0, "break": true}
	if heavy:
		# It will not come to Kael, so Kael goes to it.
		t.hit(info)
		c.zip_to(n, float(t.radius()) + 1.5)
	else:
		info["pull"] = c._kpos() + c._fwd() * 1.7
		t.hit(info)

func _tendril(_a: Vector3, b: Vector3, t, fixed = null) -> void:
	if _tendril_mat == null:
		_tendril_mat = ShaderMaterial.new()
		_tendril_mat.shader = load("res://assets/shaders/umbral.gdshader")
	var mi := MeshInstance3D.new()
	mi.mesh = ImmediateMesh.new()
	mi.material_override = _tendril_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.top_level = true
	g.world_root.add_child(mi)
	_tendrils.append({"n": mi, "b": b, "t": t, "from": fixed, "age": 0.0, "seed": randf() * 10.0})

func _draw_tendril(e: Dictionary) -> void:
	var im := (e["n"] as MeshInstance3D).mesh as ImmediateMesh
	im.clear_surfaces()
	var a: Vector3 = e["from"] if e["from"] != null else c.off_hand()
	var b: Vector3 = e["b"]
	if e["t"] != null and e["t"].alive():
		b = e["t"].node().global_position + Vector3.UP * minf(1.2, float(e["t"].height()) * 0.5)
	var age := float(e["age"])
	var grow := clampf(age / 0.08, 0.0, 1.0)
	var fade := clampf((0.55 - age) / 0.25, 0.0, 1.0)
	var ab := b - a
	if ab.length() < 0.2:
		return
	var side := ab.normalized().cross(Vector3.UP).normalized()
	var up := side.cross(ab.normalized())
	for strand in range(3):
		im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for i in range(19):
			var u := float(i) / 18.0
			var w := sin(u * PI)
			var ph := float(e["seed"]) + strand * 2.1 + u * 9.0 - age * 22.0
			var q := a + ab * u * grow + (side * sin(ph) + up * cos(ph * 0.9)) * w * 0.15
			var width := (0.012 + 0.035 * (1.0 - u) + 0.02 * w) * fade
			var view: Vector3 = (g.camera.global_position - q).cross(ab).normalized()
			for s in [-1.0, 1.0]:
				im.surface_set_uv(Vector2(u, s * 0.5 + 0.5))
				im.surface_set_color(Color(1, 1, 1, fade))
				im.surface_add_vertex(q + view * width * s)
		im.surface_end()

func tick(delta: float) -> void:
	idle_t += delta
	umbra = minf(100.0, umbra + REGEN * delta) if umbra < START or idle_t < 6.0 else umbra
	for i in range(_tendrils.size() - 1, -1, -1):
		var e: Dictionary = _tendrils[i]
		e["age"] = float(e["age"]) + delta
		if float(e["age"]) > 0.55:
			(e["n"] as Node).queue_free()
			_tendrils.remove_at(i)
		else:
			_draw_tendril(e)
	for i in range(_fields.size() - 1, -1, -1):
		var f: Dictionary = _fields[i]
		f["t"] = float(f["t"]) - delta
		f["tick"] = float(f["tick"]) - delta
		if float(f["tick"]) <= 0.0:
			f["tick"] = 0.5
			for tg in c.targets():
				if c._flat(tg.node().global_position - (f["pos"] as Vector3)).length() < float(f["r"]) + float(tg.radius()):
					tg.afflict("umbral", 1.2)
		if float(f["t"]) <= 0.0:
			_fields.remove_at(i)
	# At the last tier the fragment does not lend its strength. It burns it out of him.
	if c.sev_t > 0.0 and tier() >= 3 and g.player_health > 12.0:
		g.player_health -= 2.0 * delta

func clear() -> void:
	for e in _tendrils:
		if is_instance_valid(e["n"]):
			(e["n"] as Node).queue_free()
	_tendrils.clear()
	_fields.clear()
	umbra = START
