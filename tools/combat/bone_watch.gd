extends Node
## Looks for broken poses in a boss while a fight is played (`--bones` on combat_suite). It reads the finished pose of every
## drawn frame, after everything that is laid over the clip, and names the worst moment of every kind in every move:
##   knee    a knee that bends the wrong way            elbow   an elbow that bends the wrong way
##   wrist   a hand folded further than a hand folds    neck    a head turned or thrown too far from its chest
##   pop     a joint that jumps for one single frame    sink    a foot under the floor
##   slide   a planted foot that travels                cut     the weapon through its own body
## Numbers are leads for a person to look at, not verdicts: `at` is the picture number in a film made of the same run.

const Body := preload("res://scripts/combat/boss_body.gd")
const UP_AXIS := Vector3(0, 1, 0)
const NAMES := ["hips", "spine", "chest", "neck", "head", "upper_arm.L", "forearm.L", "hand.L", "upper_arm.R", "forearm.R", "hand.R", "thigh.L", "shin.L", "foot.L", "thigh.R", "shin.R", "foot.R"]
var g
var sk: Skeleton3D
var ids := {}
var hinge := {}
var rest := {}
var was := {}
var spin := {}
var feet_was := {}
var last := {}
var turns := {}
var low := {}
var worst := {}         # "kind|move" -> [value, frame, clip time, count]
var seen := 0
var trail: Array = []
var traces := 0
var frame0 := 0

func _process(_d: float) -> void:
	_look()      # the last pose of the frame before: a skeleton may be worked out more than once a frame
	var b = g.boss_ctl if is_instance_valid(g) else null
	if b == null or b.get("model") == null or not is_instance_valid(b.model):
		return
	if sk != null and is_instance_valid(sk) and b.model.is_ancestor_of(sk) and sk.is_inside_tree():
		return
	var all: Array = b.model.find_children("*", "Skeleton3D", true, false)
	if all.is_empty():
		return
	sk = all[0]
	ids.clear()
	was.clear()
	last.clear()
	spin.clear()
	feet_was.clear()
	low.clear()
	for n in NAMES:
		var i := Body.find(sk, n)
		if i >= 0:
			ids[n] = i
			rest[n] = sk.get_bone_global_rest(i)
	for s in [".L", ".R"]:
		for pair in [["upper_arm", "forearm", "hand"], ["thigh", "shin", "foot"]]:
			if ids.has(pair[0] + s) and ids.has(pair[1] + s) and ids.has(pair[2] + s):
				var a: Transform3D = rest[pair[0] + s]
				var u: Vector3 = ((rest[pair[1] + s] as Transform3D).origin - a.origin).normalized()
				var v: Vector3 = ((rest[pair[2] + s] as Transform3D).origin - (rest[pair[1] + s] as Transform3D).origin).normalized()
				hinge[pair[0] + s] = [(a.basis.orthonormalized().inverse() * u.cross(v)).normalized(), u.cross(v).length()]
	sk.skeleton_updated.connect(func():
		if is_instance_valid(sk):
			for n in ids:
				last[n] = sk.global_transform * sk.get_bone_global_pose(ids[n])
				turns[n] = sk.get_bone_pose_rotation(ids[n]))      # against its parent: a body turned about is not a joint that jumped
	print("BONES watching %s, %d of %d joints" % [b.model.scene_file_path, ids.size(), NAMES.size()])

func note(kind: String, v: float, limit: float) -> void:
	if v < limit:
		return
	var b = g.boss_ctl
	var clip: String = String(b.ap.current_animation) if b.get("ap") != null and b.ap != null else ""
	var move := "%s/%s/%s" % [b.state, String(b.a.get("id", "")) if b.get("a") is Dictionary else "", clip]
	var k := kind + "|" + move
	var at: float = b.ap.current_animation_position if clip != "" else 0.0
	if not worst.has(k):
		worst[k] = [v, Engine.get_frames_drawn(), at, 1]
	else:
		worst[k][3] += 1
		if v > float(worst[k][0]):
			worst[k] = [v, Engine.get_frames_drawn(), at, worst[k][3]]

func _look() -> void:
	if sk == null or not is_instance_valid(g) or g.boss_ctl == null or not is_instance_valid(sk):
		return
	if last.is_empty():
		return
	seen += 1
	var P := last.duplicate()
	last.clear()
	var dt := maxf(get_process_delta_time(), 0.001)
	var size: float = (P["head"].origin as Vector3).distance_to(P["hips"].origin) if P.has("head") and P.has("hips") else 1.0
	for s in [".L", ".R"]:
		for pair in [["upper_arm", "forearm", "hand", "elbow"], ["thigh", "shin", "foot", "knee"]]:
			if not hinge.has(pair[0] + s):
				continue
			var up: Transform3D = P[pair[0] + s]
			var u: Vector3 = (P[pair[1] + s].origin - up.origin).normalized()
			var v: Vector3 = (P[pair[2] + s].origin - P[pair[1] + s].origin).normalized()
			var c := u.cross(v)
			var ax: Vector3 = up.basis.orthonormalized() * (hinge[pair[0] + s][0] as Vector3)
			if pair[3] == "knee":
				var ball := sk.find_bone("ball" + s.replace(".", "_").to_lower())
				if ball >= 0:
					var fr := (P["foot" + s] as Transform3D).basis.orthonormalized() * ((rest["foot" + s] as Transform3D).basis.orthonormalized().inverse() * ((sk.get_bone_global_rest(ball).origin - (rest["foot" + s] as Transform3D).origin) * (Vector3.ONE - UP_AXIS))).normalized()
					var hip := up.origin
					var ank: Vector3 = P["foot" + s].origin
					var mid := hip.lerp(ank, 0.5)
					note("knee" + s, -(P[pair[1] + s].origin - mid).dot(fr) / maxf(0.01, hip.distance_to(P[pair[1] + s].origin)) * 100.0, 12.0)
				continue
			if float(hinge[pair[0] + s][1]) > 0.05 and c.dot(ax) < 0.0:
				note(pair[3] + s, rad_to_deg(asin(clampf(-c.dot(ax), 0.0, 1.0))), 14.0)
		if P.has("hand" + s) and P.has("forearm" + s):
			var a := (rest["forearm" + s] as Transform3D).basis.orthonormalized().inverse() * (rest["hand" + s] as Transform3D).basis.orthonormalized()
			var n := (P["forearm" + s] as Transform3D).basis.orthonormalized().inverse() * (P["hand" + s] as Transform3D).basis.orthonormalized()
			note("wrist" + s, rad_to_deg((a.inverse() * n).get_rotation_quaternion().get_angle()), 100.0)
	if P.has("head") and P.has("chest"):
		var a := (rest["chest"] as Transform3D).basis.orthonormalized().inverse() * (rest["head"] as Transform3D).basis.orthonormalized()
		var n := (P["chest"] as Transform3D).basis.orthonormalized().inverse() * (P["head"] as Transform3D).basis.orthonormalized()
		note("neck", rad_to_deg((a.inverse() * n).get_rotation_quaternion().get_angle()), 75.0)
	var bb = g.boss_ctl
	var rg = bb.get("rig")
	trail.append("%s/%s %s@%.2f x%.2f yaw%.0f vis%d ts%.2f" % [bb.state, bb.a.get("id", "") if bb.get("a") is Dictionary else "", bb.ap.current_animation if bb.get("ap") else "", bb.ap.current_animation_position if bb.get("ap") and bb.ap.current_animation != "" else 0.0, bb.ap.speed_scale if bb.get("ap") else 0.0, rad_to_deg(bb.body_root.global_rotation.y) if bb.get("body_root") else 0.0, int(bb.model.is_visible_in_tree()), Engine.time_scale])
	if trail.size() > 5:
		trail.pop_front()
	# one frame out of line with the frame before and the frame after
	for n in ids:
		var q: Quaternion = turns[n]
		if was.has(n):
			var v := rad_to_deg(q.angle_to(was[n]))
			var h: Array = spin.get(n, [0.0, 0.0])
			if h[1] > 30.0 and h[1] > 3.0 * maxf(h[0], 4.0) and h[1] > 3.0 * maxf(v, 4.0):
				note("pop " + n, h[1], 30.0)
				if h[1] > 60.0 and traces < 60 and n in ["hips", "chest", "hand.R", "hand.L", "foot.L", "foot.R", "neck"]:
					traces += 1
					print("BTRACE %s %.0f | %s" % [n, h[1], " ; ".join(PackedStringArray(trail))])
			spin[n] = [h[1], v]
		was[n] = q
	var floor_y: float = g.boss_ctl._feet().y if g.boss_ctl.has_method("_feet") else g.enemy.global_position.y - 1.15
	for s in [".L", ".R"]:
		if not P.has("foot" + s):
			continue
		var f: Vector3 = P["foot" + s].origin
		var h := f.y - floor_y
		var own: float = ((rest["foot" + s] as Transform3D).origin.y) * sk.global_basis.get_scale().y
		note("sink" + s, (minf(own, 0.35) * 0.4 - h) * 100.0, 3.0)
		if feet_was.has(s) and h < own + 0.05 * size:
			low[s] = float(low.get(s, 0.0)) + dt
			var go: Vector3 = f - feet_was[s]
			go.y = 0.0
			if float(low[s]) > 0.15:
				note("slide" + s, go.length() / dt, 2.2 * size)
		else:
			low[s] = 0.0
		feet_was[s] = f
	var tip = g.boss_ctl.get("_tip")
	if tip is Vector3 and tip.length() > 0.3 and P.has("hand.R") and P.has("chest") and P.has("hips"):
		var hand: Transform3D = P["hand.R"]
		var end: Vector3 = hand * (tip as Vector3)
		var from := hand.origin.lerp(end, 0.25)
		var near: float = Body.seg(from, end, P["hips"].origin, (P["neck"] if P.has("neck") else P["head"]).origin)[2]
		note("cut", (0.17 * size / 0.8 - near) * 100.0, 5.0)

func report() -> void:
	print("BONES read %d finished poses" % seen)
	var ks := worst.keys()
	ks.sort()
	for k in ks:
		var w: Array = worst[k]
		print("BONES %-14s %-46s worst %6.1f at %5d (clip %.2f) in %d frames" % [String(k).get_slice("|", 0), String(k).get_slice("|", 1), w[0], w[1], w[2], w[3]])
