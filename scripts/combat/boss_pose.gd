extends SkeletonModifier3D
## What a boss on boss_base.gd does on top of its clip in a fight that uses feel.gd: the turns and the giving at the knees
## that a blow leaves (boss_body.gd), its weight lowered, hands that take hold of things, a weapon held the way it is
## asked to be, and feet that keep the ground they stand on. The clips are not changed.
## The skeleton's own axes: x its right, y up, -z the way it faces.

const IK := preload("res://scripts/combat/limb_ik.gd")
const Body := preload("res://scripts/combat/boss_body.gd")
var own := Quaternion.IDENTITY # from its own axes (x its right, -z the way it faces) to the skeleton's
var body                       # boss_body.gd
var g
var hips := Vector3.ZERO       # metres its hips are moved, own axes
var lean := Vector3.ZERO       # degrees its hips are turned
var hips_now := Vector3.ZERO
var lean_now := Vector3.ZERO
var rate := 7.0                # how fast it gets there
var hold := {}                 # "hand.L" | "hand.R" | "foot.L" | "foot.R" -> [world point, wanted weight, weight now, how fast]
var palm := {}                 # "hand.L" -> the way its fingers point, world, while it holds something
var miss := {}                 # how far each hand fell short of what it was given (tests)
var blade := Vector3.ZERO      # the weapon's way, world; ZERO = the clip's
var blade_w := 0.0
var axis := Vector3.BACK       # the weapon in the hand's own space
var planted := false           # feet keep their place
var ankle := 0.19              # height of the ankle over the sole, metres
var mirror := 1.0              # -1: the bones called left are on its right
var stride := 0.34             # how far a foot may be left behind before it is picked up
var bend := 0.0                # a giant stoops for what is lower than its arm is long: this far at the waist at most (radians)
var tall := 0.0                # 0..1: stands up out of the clip's crouch, back and head straight, feet nearer together
var tall_now := 0.0
var both := 0.0                # 0..1: the left hand stays on the shaft the right one holds
var both_now := 0.0
var shaft := Vector2(-0.75, 0.75)   # how far along the shaft from the right hand it may hold, metres
var feet := {}                 # "foot.L" -> {"at", "from", "t"}
var slid := 0.0                # metres a standing foot has slid, for the tests
var old_bend := OS.get_cmdline_user_args().has("--old-settle")
var stood := 0.0               # seconds feet have stood

func grip(n: String, p: Vector3, w := 1.0, fast := 9.0) -> void:
	if hold.has(n):
		hold[n][0] = p
		hold[n][1] = w
		hold[n][3] = fast
	else:
		hold[n] = [p, w, 0.0, fast]
func let_go(n := "", fast := 7.0) -> void:
	for k in hold:
		if n == "" or n == k:
			hold[k][1] = 0.0
			hold[k][3] = fast

func _q(q: Quaternion) -> Quaternion: return own * q * own.inverse()

static func _spin(sk: Skeleton3D, i: int, q: Quaternion) -> void:
	if i < 0:
		return
	var p := sk.get_bone_global_pose(i)
	p.basis = Basis(q) * p.basis
	sk.set_bone_global_pose(i, p)

func _process_modification_with_delta(delta: float) -> void:
	var sk := get_skeleton()
	if sk == null or body == null or not is_instance_valid(g):
		return
	delta = minf(delta, 0.05)
	var k := 1.0 - exp(-delta * rate)
	hips_now = hips_now.lerp(hips, k)
	lean_now = lean_now.lerp(lean, k)
	var sc: float = sk.global_basis.get_scale().y
	var h := Body.find(sk, "hips")
	tall_now = lerpf(tall_now, tall, 1.0 - exp(-delta * 6.0))
	both_now = lerpf(both_now, both, 1.0 - exp(-delta * 9.0))
	if tall_now > 0.01:
		_rise(sk, h)
	var hp := sk.get_bone_global_pose(h)
	hp.origin += own * (hips_now + Vector3.DOWN * 0.10 * maxf(0.0, body.buck[0] + body.buck[1])) / sc
	if lean_now.length() > 0.05:
		hp.basis = Basis(_q(Quaternion.from_euler(lean_now * PI / 180.0))) * hp.basis
	sk.set_bone_global_pose(h, hp)
	for n in ["spine", "chest", "neck", "head", "upper_arm.L", "upper_arm.R"]:
		if body.add.has(n):
			_spin(sk, Body.find(sk, n), _q(body.add[n][0]))
	if absf(body.fling) > 0.004:
		_spin(sk, Body.find(sk, "upper_arm.R"), _q(Quaternion(Vector3(0.0, -0.75, 0.66).normalized(), body.fling)))
	for i in 2:
		var b: float = body.buck[i]
		if absf(b) > 0.004:
			var s := ".L" if i == 0 else ".R"
			_spin(sk, Body.find(sk, "thigh" + s), _q(Quaternion(Vector3.RIGHT, b * 0.55)))
			_spin(sk, Body.find(sk, "shin" + s), _q(Quaternion(Vector3.RIGHT, -b * 1.1)))
	_stand(sk, delta)
	var inv := sk.global_transform.affine_inverse()
	if bend > 0.0:
		_stoop(sk, inv)
	for n in hold:
		var a: Array = hold[n]
		a[2] = move_toward(float(a[2]), float(a[1]), delta * float(a[3]))
		if float(a[2]) <= 0.001:
			continue
		var side := String(n).right(2)
		var here := sk.get_bone_global_pose(Body.find(sk, n)).origin
		var goal := here.lerp(inv * (a[0] as Vector3), smoothstep(0.0, 1.0, float(a[2])))
		if String(n).begins_with("hand"):
			IK.reach(sk, Body.find(sk, "upper_arm" + side), Body.find(sk, "forearm" + side), Body.find(sk, n), goal, own * Vector3((0.6 if side == ".R" else -0.6) * mirror, -0.8, 0.5), 0.0 if old_bend else 1.0 - 0.6 * smoothstep(0.0, 1.0, float(a[2])))
			if float(a[2]) > 0.97:
				miss[n] = (sk.global_transform * sk.get_bone_global_pose(Body.find(sk, n)).origin).distance_to(a[0])
			if palm.has(n):
				var hb := Body.find(sk, n)
				var fb_ := sk.find_bone("middle_01" + side.replace(".", "_").to_lower())
				if fb_ >= 0:
					var was := (sk.get_bone_global_pose(fb_).origin - sk.get_bone_global_pose(hb).origin).normalized()
					_spin(sk, hb, Quaternion.IDENTITY.slerp(Quaternion(was, (inv.basis * (palm[n] as Vector3)).normalized()), float(a[2])))
		else:
			IK.reach(sk, Body.find(sk, "thigh" + side), Body.find(sk, "shin" + side), Body.find(sk, n), goal, own * Vector3((0.12 if side == ".R" else -0.12) * mirror, 0.1, -1.0), 0.0 if old_bend else 1.0)
	if blade_w > 0.0 and blade != Vector3.ZERO:
		var hi := Body.find(sk, "hand.R")
		var now := (sk.get_bone_global_pose(hi).basis * axis).normalized()
		_spin(sk, hi, Quaternion.IDENTITY.slerp(Quaternion(now, (inv.basis * blade).normalized()), blade_w))
	if both_now > 0.01:
		_two_hands(sk)

	for i in sk.get_bone_count():
		body.seen[i] = sk.get_bone_global_pose(i)

## Clips lent by a swordsman crouch and stare at the floor. The back is set straight over the hips, the head is lifted, the
## hips come up, and the feet are set where the legs still reach them.
func _rise(sk: Skeleton3D, h: int) -> void:
	var up := Vector3.UP
	var was := {}
	for s in [".L", ".R"]:
		was[s] = sk.get_bone_global_pose(Body.find(sk, "foot" + s))
	var nk := Body.find(sk, "neck")
	var hp := sk.get_bone_global_pose(h)
	var u := (sk.get_bone_global_pose(nk).origin - hp.origin).normalized()
	var r := (sk.get_bone_global_rest(nk).origin - sk.get_bone_global_rest(h).origin).normalized()
	var ax := u.cross(r)
	var an := u.angle_to(r)
	if ax.length() > 0.001 and an < 1.5:
		an = maxf(0.0, an - 0.10) * 0.62 * tall_now
		for n in ["hips", "spine", "chest"]:
			_spin(sk, Body.find(sk, n), Quaternion(ax.normalized(), an / 3.0))
	var hd := Body.find(sk, "head")
	var ht := sk.get_bone_global_pose(hd).basis.orthonormalized() * (sk.get_bone_global_rest(hd).basis.orthonormalized().inverse() * up)
	var hx := ht.cross(up)
	if hx.length() > 0.001:
		_spin(sk, hd, Quaternion(hx.normalized(), minf(ht.angle_to(up), 1.0) * 0.75 * tall_now))
	hp = sk.get_bone_global_pose(h)
	var low := sk.get_bone_global_rest(h).origin.y - hp.origin.y
	if low <= 0.0:
		return
	hp.origin.y += low * 0.55 * tall_now
	sk.set_bone_global_pose(h, hp)
	for s in [".L", ".R"]:
		var f: Transform3D = was[s]
		var off := f.origin - hp.origin
		f.origin.x -= off.x * 0.24 * tall_now
		f.origin.z -= off.z * 0.24 * tall_now
		var i := Body.find(sk, "foot" + s)
		IK.reach(sk, Body.find(sk, "thigh" + s), Body.find(sk, "shin" + s), i, f.origin, own * Vector3((0.12 if s == ".R" else -0.12) * mirror, 0.1, -1.0), 0.0 if old_bend else 1.0)
		var now := sk.get_bone_global_pose(i)
		now.basis = f.basis
		sk.set_bone_global_pose(i, now)

func _two_hands(sk: Skeleton3D) -> void:
	if hold.has("hand.L") and float(hold["hand.L"][2]) > 0.05:
		return
	var sc: float = sk.global_basis.get_scale().y
	var rh := sk.get_bone_global_pose(Body.find(sk, "hand.R"))
	var d := (rh.basis * axis).normalized()
	var li := Body.find(sk, "hand.L")
	var l := sk.get_bone_global_pose(li).origin
	var k := clampf((l - rh.origin).dot(d), shaft.x / sc, shaft.y / sc)
	if absf(k) < 0.24 / sc:
		k = (0.24 if k >= 0.0 else -0.24) / sc
	var sh := sk.get_bone_global_pose(Body.find(sk, "upper_arm.L")).origin
	var el := sk.get_bone_global_pose(Body.find(sk, "forearm.L")).origin
	var arm := (sh.distance_to(el) + el.distance_to(l)) * 0.97
	var goal := rh.origin + d * k
	if goal.distance_to(sh) > arm:      # as near along the shaft as the arm is long
		var q := clampf((sh - rh.origin).dot(d), shaft.x / sc, shaft.y / sc)
		goal = goal.lerp(rh.origin + d * q, 0.7)
	var over := clampf((goal.distance_to(sh) - arm) / (0.25 / sc), 0.0, 1.0)
	IK.reach(sk, Body.find(sk, "upper_arm.L"), Body.find(sk, "forearm.L"), li, l.lerp(goal, both_now * (1.0 - over)), own * Vector3(-0.6 * mirror, -0.8, 0.5), 0.5)

func _stoop(sk: Skeleton3D, inv: Transform3D) -> void:
	for n in ["hand.L", "hand.R"]:
		if not hold.has(n) or float(hold[n][2]) <= 0.01:
			continue
		var side := String(n).right(2)
		var w := smoothstep(0.0, 1.0, float(hold[n][2]))
		var goal := inv * (hold[n][0] as Vector3)
		var sh := Body.find(sk, "upper_arm" + side)
		var el := Body.find(sk, "forearm" + side)
		var arm := sk.get_bone_global_pose(sh).origin.distance_to(sk.get_bone_global_pose(el).origin) + sk.get_bone_global_pose(el).origin.distance_to(sk.get_bone_global_pose(Body.find(sk, n)).origin)
		var left := bend
		for part in ["spine", "chest"]:
			var b := Body.find(sk, part)
			var o := sk.get_bone_global_pose(b).origin
			var s := sk.get_bone_global_pose(sh).origin
			var over := s.distance_to(goal) - arm * 0.96
			if over <= 0.0:
				break
			var axis_ := (s - o).cross(goal - s)
			if axis_.length() < 0.001:
				break
			var an := minf(over / maxf(0.2, s.distance_to(o)), left * 0.62) * w
			_spin(sk, b, Quaternion(axis_.normalized(), an))
			left -= an

## A foot that is down stays where it was put while he moves over it. When it is left too far behind it is picked up and
## set down under him: a step, never a slide.
func _stand(sk: Skeleton3D, delta: float) -> void:
	var inv := sk.global_transform.affine_inverse()
	var dts := maxf(delta, 0.001)
	for s in [".L", ".R"]:
		var n: String = "foot" + s
		var i := Body.find(sk, n)
		var p := sk.global_transform * sk.get_bone_global_pose(i).origin
		var ground: float = body.on_floor(g, p).y
		var low := p.y - ground < ankle + 0.16
		if not planted or not low or hold.has(n) and float(hold[n][2]) > 0.01:
			if feet.has(n):
				feet[n]["out"] = float(feet[n].get("out", 0.0)) + delta * 7.0      # let go of gently
				if float(feet[n]["out"]) >= 1.0:
					feet.erase(n)
			if not feet.has(n):
				continue
		elif not feet.has(n):
			feet[n] = {"at": p, "from": p, "t": 1.0, "out": 0.0, "was": p}
		else:
			feet[n]["out"] = 0.0
		var f: Dictionary = feet[n]
		var other: Dictionary = feet.get("foot" + (".R" if s == ".L" else ".L"), {})
		if float(f["t"]) >= 1.0 and ((f["at"] as Vector3) - p).length() > stride and (other.is_empty() or float(other["t"]) >= 1.0):
			f["from"] = f["at"]
			f["t"] = 0.0
		var at: Vector3 = f["at"]
		if float(f["t"]) < 1.0:
			f["t"] = float(f["t"]) + dts / 0.2
			var u := smoothstep(0.0, 1.0, minf(1.0, float(f["t"])))
			at = (f["from"] as Vector3).lerp(p, u) + Vector3.UP * sin(u * PI) * 0.16
			f["at"] = at
			if float(f["t"]) >= 1.0:
				f["at"] = Vector3(p.x, p.y, p.z)
		else:
			at.y = maxf(p.y, ground + ankle - 0.02)
			stood += delta
			slid += Vector2(at.x - (f["was"] as Vector3).x, at.z - (f["was"] as Vector3).z).length()
		f["was"] = at
		IK.reach(sk, Body.find(sk, "thigh" + s), Body.find(sk, "shin" + s), i, inv * at.lerp(p, clampf(float(f["out"]), 0.0, 1.0)), own * Vector3((0.12 if s == ".R" else -0.12) * mirror, 0.1, -1.0), 0.0 if old_bend else 1.0)
