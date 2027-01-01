extends SkeletonModifier3D
## The last thing that touches a boss's pose. A clip started again from its beginning has nothing to blend from, and a hand
## asked to turn its blade about may flip over in one picture. Such a jump is caught here: the joint goes on from where it
## was and gets to its new place within a tenth of a second. What was already moving fast is left alone, so a blow lands
## when it always did. `--old-settle` leaves it out.

const TIME := 0.11
const NAMES := ["hips", "spine", "chest", "neck", "head", "upper_arm.L", "forearm.L", "hand.L", "upper_arm.R", "forearm.R", "hand.R", "thigh.L", "shin.L", "foot.L", "thigh.R", "shin.R", "foot.R"]
var body               # boss_body.gd, whose record of the finished pose is kept true
var caught := 0
var _i: Array = []
var _in: Array = []    # what was asked of each joint last time
var _out: Array = []   # what it got
var _top: Array = []   # how fast it has lately been going, degrees a second
var _off: Array = []
var _left: Array = []

static func give(sk: Skeleton3D, body_ = null) -> SkeletonModifier3D:
	if sk == null or OS.get_cmdline_user_args().has("--old-settle"):
		return null
	var m: SkeletonModifier3D = load("res://scripts/combat/pose_settle.gd").new()
	m.name = "Settle"
	m.body = body_
	var find := preload("res://scripts/combat/boss_body.gd")
	for n in NAMES + ["clavicle_l", "clavicle_r", "spine_02"]:
		var i := find.find(sk, n)
		if i >= 0 and not m._i.has(i):
			m._i.append(i)
	sk.add_child(m)
	return m

func forget() -> void:
	_in.clear()

func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	if sk == null or _i.is_empty():
		return
	if not sk.is_visible_in_tree():      # out of sight it may be anywhere
		forget()
		return
	if _in.is_empty():
		for a in [_in, _out, _top, _off, _left]:
			(a as Array).resize(_i.size())
		for k in _i.size():
			var q := sk.get_bone_pose_rotation(_i[k])
			_in[k] = q
			_out[k] = q
			_top[k] = 0.0
			_off[k] = Quaternion.IDENTITY
			_left[k] = 0.0
		return
	for k in _i.size():
		var q := sk.get_bone_pose_rotation(_i[k])
		var jump := rad_to_deg(q.angle_to(_in[k]))
		var pace := jump / maxf(delta, 0.001)
		if jump > 20.0 and pace > minf(3.0 * float(_top[k]) + 900.0, 3300.0):      # no arm goes faster than that: it is a cut
			_off[k] = (q.inverse() * (_out[k] as Quaternion)).normalized()
			_left[k] = 1.0
			caught += 1
		elif delta > 0.0:      # worked out twice in one picture: nothing has moved, and it is still on its way
			_top[k] = maxf(pace, float(_top[k]) * exp(-delta * 9.0))
		_in[k] = q
		if float(_left[k]) > 0.0:
			_left[k] = maxf(0.0, float(_left[k]) - delta / TIME)
			var w: float = smoothstep(0.0, 1.0, float(_left[k]))
			q = (q * Quaternion.IDENTITY.slerp(_off[k], w)).normalized()
			sk.set_bone_pose_rotation(_i[k], q)
		_out[k] = q
	if body != null and body.get("seen") is Dictionary and not (body.seen as Dictionary).is_empty():
		for i in sk.get_bone_count():
			body.seen[i] = sk.get_bone_global_pose(i)
