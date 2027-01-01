extends Node3D
## The fire standing in the Hollow King's crown (docs/briefs/ref_king_final.jpg): it stays upright when he bows and trails when he runs.
const Flame := preload("res://scripts/world/far/flame.gd")
const UP := 0.02                 # metres the fire starts above the band
var was := Vector3.INF
var lean := Vector3.ZERO
var lamp: OmniLight3D
var t := 0.0

## `band`: height of the crown's band over his feet, in the model's own metres.
static func on(model: Node3D, band: float) -> Node3D:
	var sks := model.find_children("*", "Skeleton3D", true, false)
	if sks.is_empty(): return null
	var sk: Skeleton3D = sks[0]
	var b := sk.find_bone("head")
	if b < 0: return null
	var at := BoneAttachment3D.new()
	at.name = "CrownFire"
	sk.add_child(at)
	at.bone_name = "head"
	var n := (load("res://scripts/combat/crown_fire.gd") as GDScript).new() as Node3D
	at.add_child(n)
	var to_sk := Transform3D.IDENTITY      # the skeleton's place in the model
	var p: Node = sk
	while p != model and p is Node3D:
		to_sk = (p as Node3D).transform * to_sk
		p = p.get_parent()
	var head := sk.get_bone_global_rest(b)
	var c := to_sk.affine_inverse() * Vector3(0, band + UP, 0)
	c = Vector3(head.origin.x, c.y, head.origin.z)
	n.position = head.affine_inverse() * c
	return n

func _ready() -> void:
	for e in [[0.0, 0.0, 0.34], [0.13, 0.5, 0.22], [0.13, 1.75, 0.20], [0.13, 3.0, 0.24], [0.13, 4.25, 0.20], [0.13, 5.5, 0.22]]:
		var f := Flame.new()
		add_child(f)
		f.setup(e[2])
		f.position = Vector3(sin(e[1]), 0, cos(e[1])) * float(e[0])
	lamp = OmniLight3D.new()
	lamp.light_color = Color("#ff8a3c")
	lamp.light_energy = 2.2
	lamp.omni_range = 5.0
	lamp.shadow_enabled = false
	lamp.position = Vector3(0, 0.45, 0)
	add_child(lamp)

func _process(delta: float) -> void:
	t += delta
	var p := global_position
	var v := (p - was) / maxf(delta, 0.001) if was != Vector3.INF else Vector3.ZERO
	was = p
	if v.length() > 25.0: v = Vector3.ZERO
	lean = lean.lerp(-v * 0.07, minf(1.0, delta * 7.0)).limit_length(0.9)
	var y := (Vector3.UP + lean).normalized()
	var x := y.cross(Vector3.BACK).normalized()
	global_basis = Basis(x, y, x.cross(y))
	lamp.light_energy = 2.2 + 0.35 * sin(t * 9.0) + 0.25 * sin(t * 23.0)
