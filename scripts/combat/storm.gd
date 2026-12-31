extends RefCounted
## Lightning, called down. Every bolt is marked on the floor first (WARN seconds) and strikes only inside its mark:
## it cannot be guarded, only left. The clouds, the rain and the dark belong to scripts/visual/boss_mood.gd.

const COL := Color(1.0, 0.72, 0.26)      # the Warden's lightning is gold
const WARN := 0.95
const REACH := 2.0

var g
var boss
var due: Array = []           # {"p", "t", "dmg"} marked and on their way
var lit: Array = []           # {"n", "l", "t", "dur"} burning
var struck := 0
var hits := 0
static var _mat: ShaderMaterial

func setup(game, of) -> void:
	g = game
	boss = of

func mark(p: Vector3, wait := WARN, dmg := 21.0) -> void:
	if due.size() > 26:
		return
	if boss.feel:
		boss.lay(p, REACH * 2.1, REACH * 2.1, true, wait)
	else:
		g.combat.fx.danger_disc(p, REACH + 0.1, wait, true)
	due.append({"p": p, "t": wait, "dmg": dmg})

func tick(delta: float) -> void:
	for i in range(due.size() - 1, -1, -1):
		due[i]["t"] = float(due[i]["t"]) - delta
		if float(due[i]["t"]) <= 0.0:
			var d: Dictionary = due[i]
			due.remove_at(i)
			_strike(d["p"], float(d["dmg"]))
	for i in range(lit.size() - 1, -1, -1):
		var b: Dictionary = lit[i]
		b["t"] = float(b["t"]) + delta
		var k: float = float(b["t"]) / float(b["dur"])
		if k >= 1.0:
			(b["n"] as Node3D).queue_free()
			lit.remove_at(i)
			continue
		# it stutters twice, as lightning does, and is gone
		var e := (1.0 - k) * (0.35 if k > 0.28 and k < 0.42 else 1.0)
		(b["m"] as MeshInstance3D).set_instance_shader_parameter("power", e)
		if b["l"] != null:
			(b["l"] as OmniLight3D).light_energy = (9.0 if not boss.feel else 3.2) * e

func _strike(p: Vector3, dmg: float) -> void:
	struck += 1
	var top := p + Vector3(randf_range(-7, 7), 46.0, randf_range(-7, 7))
	bolt(top, p, 0.55, 0.40, true, 6)
	bolt(top + Vector3(1.5, 0, 1), p, 0.16, 0.26, false, 0, 0.05)
	boss._flash(1.0)
	var fx = g.combat.fx
	fx.crack(p, 2.2, COL)
	fx.burst("metal", p + Vector3.UP * 0.1, Vector3.UP, 1.1)
	fx.burst("stone", p + Vector3.UP * 0.1, Vector3.UP, 1.0)
	if not boss.feel:
		fx.ring(p, 3.4, Color(COL, 0.8), 0.25)
	g.combat.sfx("slam", p, 0.0, 1.5)
	g.combat.sfx("severance", p, -3.0, 1.9)
	var rel: Vector3 = g.player.global_position - p
	var far := Vector2(rel.x, rel.z).length()
	g.cam_shake = maxf(g.cam_shake, 0.45 * clampf(1.0 - far / 16.0, 0.0, 1.0))
	boss.on_lightning(p, far)
	if far < REACH and absf(rel.y - 0.9) < 2.4 and not g.player_dead:
		var res: String = g.boss_blow(dmg * boss.hit_scale, Vector3(rel.x, 0.0, rel.z), {"ranged": true, "unblockable": true})
		boss.event_log.append(["bolt:" + res, "strike", boss.state, boss.t])
		if res == "hit":
			hits += 1

## A crooked line of light from a to b. forks: thinner ones that leave it and die out.
func bolt(a: Vector3, b: Vector3, width: float, dur: float, light := false, forks := 0, wild := 0.035) -> void:
	if boss != null and boss.feel:      # a thread of light, not a plank
		width = minf(width * 0.5, 0.26)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 32 if a.distance_to(b) > 9.0 else 16 if a.distance_to(b) > 3.0 else 8
	var cam: Camera3D = g.get_viewport().get_camera_3d()
	eye = cam.global_position if cam != null else a + Vector3.BACK
	var pts := _path(a, b, n, a.distance_to(b) * wild * 1.9)
	_ribbon(st, pts, a, width, 0.55)
	for f in forks:
		var at := randi_range(2, n - 3)
		var s: Vector3 = pts[at]
		var len_ := minf(randf_range(2.5, 8.0), a.distance_to(b) * 0.35)
		var e := s + ((b - a).normalized() * 0.9 + Vector3(randf_range(-1, 1), randf_range(-0.7, 0.5), randf_range(-1, 1))).normalized() * len_
		_ribbon(st, _path(s, e, 8, len_ * 0.16), a, width * 0.45, 0.1)
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = _material()
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.set_instance_shader_parameter("power", 1.0)
	var root := Node3D.new()
	g.world_root.add_child(root)
	root.global_position = a
	root.add_child(m)
	var l: OmniLight3D = null
	if light:
		l = OmniLight3D.new()
		l.light_color = COL
		l.light_energy = 9.0 if not boss.feel else 3.2
		l.omni_range = 20.0
		root.add_child(l)
		l.global_position = b + Vector3.UP * 2.5
	lit.append({"n": root, "m": m, "l": l, "t": 0.0, "dur": dur})

## Broken in the middle again and again, each time half as far: long leans with a fine shiver along them.
func _path(a: Vector3, b: Vector3, n: int, wild: float) -> PackedVector3Array:
	var pts := PackedVector3Array()
	pts.resize(n + 1)
	pts[0] = a
	pts[n] = b
	var step := n
	var w := wild
	while step > 1:
		var half := step >> 1
		for i in range(half, n, step):
			pts[i] = (pts[i - half] + pts[i + half]) * 0.5 + Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * w
		w *= 0.56
		step = half
	return pts

## A strip that faces the lens; it burns out long before the view has moved round it.
var eye := Vector3.ZERO
func _ribbon(st: SurfaceTool, pts: PackedVector3Array, origin: Vector3, w: float, tail: float) -> void:
	var last := pts.size() - 1
	var sides := PackedVector3Array()
	for i in last + 1:
		var d := pts[mini(i + 1, last)] - pts[maxi(i - 1, 0)]
		var s := d.cross(eye - pts[i])
		sides.append((s.normalized() if s.length_squared() > 0.000001 else Vector3.RIGHT) * w * lerpf(1.0, tail, float(i) / last))
	for i in last:
		var p0 := pts[i] - origin
		var p1 := pts[i + 1] - origin
		for v in [[p0 - sides[i], 0.0], [p0 + sides[i], 1.0], [p1 + sides[i + 1], 1.0], [p0 - sides[i], 0.0], [p1 + sides[i + 1], 1.0], [p1 - sides[i + 1], 0.0]]:
			st.set_uv(Vector2(v[1], 0.0))
			st.add_vertex(v[0])

static func _material() -> ShaderMaterial:
	if _mat == null:
		var sh := Shader.new()
		sh.code = """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
instance uniform float power = 1.0;
void fragment() {
	float x = clamp(abs(UV.x - 0.5) * 2.0, 0.0, 1.0);
	float core = 1.0 - smoothstep(0.0, 0.20, x);
	float halo = pow(1.0 - x, 2.5);
	ALBEDO = (vec3(1.0, 0.84, 0.46) * core * 2.0 + vec3(1.0, 0.46, 0.06) * halo * 0.75) * power;
}
"""
		_mat = ShaderMaterial.new()
		_mat.shader = sh
	return _mat

func free_fx() -> void:
	for b in lit:
		if is_instance_valid(b["n"]):
			b["n"].queue_free()
	lit.clear()
	due.clear()
