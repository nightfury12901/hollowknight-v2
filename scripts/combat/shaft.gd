extends SkeletonModifier3D
## A long shaft held in both hands: turns the right fist until the shaft runs through the left one. Only while one of
## CLIPS plays; everything else holds the weapon as it always did.

const CLIPS := ["FxStab", "FxSlash", "FxSmash", "mx/Stab", "mx/Slash", "mx/Smash"]
var ap: AnimationPlayer
var tip := Vector3.UP          # the shaft, in the hand's own frame
var _w := 0.0
var _r := -1
var _l := -1

static func fit(model: Node3D, player: AnimationPlayer) -> void:
	var sks := model.find_children("*", "Skeleton3D", true, false)
	if sks.is_empty() or player == null or (sks[0] as Node).has_node("Shaft"):
		return
	var sk: Skeleton3D = sks[0]
	var m = load("res://scripts/combat/shaft.gd").new()
	m.name = "Shaft"
	m.ap = player
	m._r = sk.find_bone("hand_r")
	m._l = sk.find_bone("hand_l")
	if m._r < 0 or m._l < 0:
		return
	m.tip = preload("res://scripts/combat/hit_rig.gd").tip_of(model, sk, "hand_r", "shaft:" + model.scene_file_path).normalized()
	if m.tip.length() < 0.5:
		return
	sk.add_child(m)

func _process_modification() -> void:
	var sk := get_skeleton()
	var on := ap != null and String(ap.current_animation) in CLIPS
	_w = move_toward(_w, 1.0 if on else 0.0, get_process_delta_time() * 7.0)
	if _w <= 0.0:
		return
	var r := sk.get_bone_global_pose(_r)
	var to := sk.get_bone_global_pose(_l).origin - r.origin
	if to.length() < 0.12:
		return
	var is_ := (r.basis.orthonormalized() * tip).normalized()
	var q := Quaternion(is_, to.normalized()) if is_.dot(to.normalized()) > -0.98 else Quaternion.IDENTITY
	r.basis = Basis(Quaternion.IDENTITY.slerp(q, _w)) * r.basis
	sk.set_bone_global_pose(_r, r)
