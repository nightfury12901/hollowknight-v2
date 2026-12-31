extends Node
## The cuts a boss carries. Each stays where the blade landed (it rides the nearest bone), runs, darkens and drips; a deep
## one spurts with the heart for a moment. Red in what is flesh, sap in the Monarch, night in the Warden. Nothing at all when
## the player has turned blood off.

const Gore := preload("res://scripts/combat/gore.gd")
const MOST := 10
var g
var fx
var ctl                       # whose they are
var skel: Skeleton3D
var skins: Array = []
var cuts: Array = []          # {"b": bone, "p": place in it, "s": way in it, "r": size, "t": age}
var mat: ShaderMaterial
var drip_t := 0.0
var made := 0                 # for the tests

func _ready() -> void:
	process_priority = 90

func _whose() -> bool:
	var c = g.combat.duel.controller() if String(g.current_encounter) != "" else null
	if c == ctl and (c == null or is_instance_valid(skel)):
		return c != null
	if c == null:
		return ctl != null and is_instance_valid(skel)      # it is dead: they stay on it
	_forget()
	ctl = c
	var m = c.get("model")
	if not m is Node3D or not is_instance_valid(m):
		ctl = null
		return false
	var sk: Array = (m as Node3D).find_children("*", "Skeleton3D", true, false)
	if sk.is_empty():
		ctl = null
		return false
	skel = sk[0]
	for s in (m as Node3D).find_children("*", "MeshInstance3D", true, false):
		if (s as MeshInstance3D).skin != null:
			skins.append(s)
	mat = ShaderMaterial.new()
	mat.shader = preload("res://assets/shaders/fx_wounds.gdshader")
	mat.set_meta("wounds", true)
	return true

func _forget() -> void:
	cuts.clear()
	skins.clear()
	skel = null
	mat = null
	ctl = null

func _bone(i: int) -> Transform3D:
	var fb = ctl.get("fb") if ctl != null and is_instance_valid(ctl) else null
	return skel.global_transform * (fb.bone(i) if fb != null and fb.get("skel") == skel else skel.get_bone_global_pose(i))

func cut(pos: Vector3, dir: Vector3, k: float, kind: String) -> void:
	if not Gore.on() or k < 0.45 or not _whose() or not is_instance_valid(skel):
		return
	var best := -1
	var far := 99.0
	for i in skel.get_bone_count():
		var d := _bone(i).origin.distance_to(pos)
		if d < far:
			far = d
			best = i
	var big := 1.0 if kind == "flesh" else 2.5
	if best < 0 or far > 0.75 * big or far > pos.distance_to(g.player.global_position + Vector3.UP * 0.3):      # his own blood, not its
		return
	for c in cuts:      # the same place again: it opens wider
		if (_bone(c["b"]) * (c["p"] as Vector3)).distance_to(pos) < float(c["r"]) * 0.45:
			c["r"] = minf(float(c["r"]) * 1.12, 0.34 * big)
			c["t"] = minf(float(c["t"]), 1.2)
			_gush(c, k, kind)
			return
	if cuts.size() >= MOST:
		cuts.pop_front()
	var x := _bone(best).affine_inverse()
	var flat := Vector3(dir.x, 0.0, dir.z)
	var side := flat.cross(Vector3.UP).normalized() if flat.length() > 0.05 else Vector3.RIGHT
	var s := (side * randf_range(0.6, 1.0) + Vector3.UP * randf_range(-0.7, 0.7)).normalized()
	var c := {"b": best, "p": x * pos, "s": (x.basis * s).normalized(), "r": (0.13 + 0.055 * minf(k, 3.0)) * big, "t": 0.0}
	cuts.append(c)
	made += 1
	mat.set_shader_parameter("blood", Gore.RED if kind == "flesh" else Gore.SAP * 0.8 if kind == "sap" else Gore.SKY)
	mat.set_shader_parameter("deep", Color(0.36, 0.02, 0.015) if kind == "flesh" else Color(0.75, 0.30, 0.03) if kind == "sap" else Color(0.16, 0.38, 0.85))
	mat.set_shader_parameter("runs", 1.0 if kind in ["flesh", "sap"] else 0.16)
	mat.set_shader_parameter("glow", 0.05 if kind == "flesh" else 1.7)
	_gush(c, k, kind)

## A deep one gives in three beats.
func _gush(c: Dictionary, k: float, kind: String) -> void:
	if k < 1.35 or fx == null:
		return
	for i in 3:
		get_tree().create_timer(0.16 + 0.30 * i, false).timeout.connect(func():
			if is_instance_valid(self) and is_instance_valid(skel) and cuts.has(c):
				var x := _bone(c["b"])
				var p: Vector3 = x * (c["p"] as Vector3)
				var out := (p - x.origin) * Vector3(1, 0, 1)
				fx.spurt({"flesh": "blood"}.get(kind, kind), p, (out.normalized() if out.length() > 0.02 else Vector3.ZERO) + Vector3.UP * 0.55, 0.62 - 0.14 * i))

func _process(delta: float) -> void:
	if g == null or not is_instance_valid(g) or cuts.is_empty():
		return
	if not _whose() or not is_instance_valid(skel) or not Gore.on():
		_strip()
		_forget()
		return
	var a := PackedVector4Array()
	var w := PackedVector4Array()
	a.resize(MOST)
	w.resize(MOST)
	for i in cuts.size():
		var c: Dictionary = cuts[i]
		c["t"] = float(c["t"]) + delta
		var x := _bone(c["b"])
		var p: Vector3 = x * (c["p"] as Vector3)
		var s: Vector3 = (x.basis * (c["s"] as Vector3)).normalized()
		a[i] = Vector4(p.x, p.y, p.z, float(c["r"]))
		w[i] = Vector4(s.x, s.y, s.z, float(c["t"]))
	mat.set_shader_parameter("at", a)
	mat.set_shader_parameter("way", w)
	for m in skins:
		if not is_instance_valid(m):
			continue
		var o: Material = (m as MeshInstance3D).material_overlay
		if o == null:
			(m as MeshInstance3D).material_overlay = mat
			continue
		var n := 0
		while o != mat and o.next_pass != null and n < 4:
			o = o.next_pass
			n += 1
		if o != mat and o.next_pass == null:
			o.next_pass = mat
	# It leaves a trail of where it has been.
	drip_t -= delta
	if drip_t <= 0.0 and fx != null and fx.gore != null:
		drip_t = randf_range(0.5, 1.1) * (1.0 if cuts.size() > 4 else 2.0)
		var c: Dictionary = cuts[randi() % cuts.size()]
		if float(c["t"]) < 16.0:
			var at_: Vector3 = _bone(c["b"]) * (c["p"] as Vector3)
			fx.gore.drip(at_, float(c["r"]))

func _strip() -> void:
	for m in skins:
		if is_instance_valid(m) and (m as MeshInstance3D).material_overlay == mat:
			(m as MeshInstance3D).material_overlay = null
