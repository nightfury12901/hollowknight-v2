extends RefCounted
## A great body as the blade finds it and as a blow leaves it: what feel.gd asks of every boss, whatever it is made of.
## One of these belongs to each boss (sentinel_boss.gd, boss_base.gd). It knows where the flesh is, what gives when it is
## struck, what falls off it, which way its back is, and that two bodies do not share one place. The boss lays the result
## over whatever move it is in: the Sentinel in its own pose code (over()), the others through boss_pose.gd.
## Everything the two-body moves share (standing on the floor, going round and not through, easing along marks) is here too.

const Feel := preload("res://scripts/combat/feel.gd")
const KAEL_HALF := 0.9

var g
var skel: Skeleton3D
var flesh: Array = []          # [[bone, bone, thickness in metres], ...]
var voice := "sentinel"        # <voice>_pain, _effort, _stagger... (combat_audio.gd)
var foot_drop := 1.15          # from the middle of the hit target down to its feet
var add := {}                  # bone -> [turn now, turn wanted, how fast]: laid over whatever move it is in
var buck := [0.0, 0.0]         # knees giving under a blow, left and right, and their speed
var buck_v := [0.0, 0.0]
var fling := 0.0               # the weapon arm thrown wide
var fling_v := 0.0
var shove := Vector3.ZERO
var shove_t := 0.0
var pain_cd := 0.0
var press_cd := 0.0
var log := {"opened": 0, "shed": 0, "hits": 0, "beaten": 0}

func setup(game, sk: Skeleton3D, parts_: Array, voice_: String) -> void:
	g = game
	skel = sk
	flesh = parts_
	voice = voice_

## The people of the cast stand on another skeleton: the same bones by other names.
const ALIAS := {"hips": "pelvis", "spine": "spine_01", "chest": "spine_03", "neck": "neck_01", "head": "head",
	"upper_arm.L": "upperarm_l", "upper_arm.R": "upperarm_r", "forearm.L": "lowerarm_l", "forearm.R": "lowerarm_r", "hand.L": "hand_l", "hand.R": "hand_r",
	"thigh.L": "thigh_l", "thigh.R": "thigh_r", "shin.L": "calf_l", "shin.R": "calf_r", "foot.L": "foot_l", "foot.R": "foot_r"}
static func find(sk: Skeleton3D, n: String) -> int:
	var i := sk.find_bone(n)
	if i < 0 and ALIAS.has(n):
		i = sk.find_bone(ALIAS[n])
	if i < 0 and n.contains("."):      # and the Monarch's: forearm_l, shin_r
		i = sk.find_bone(n.to_lower().replace(".", "_").replace("upper_arm", "upperarm"))
	return i

## What is drawn is the clip and everything laid over it; the skeleton itself only gives back the clip. boss_pose.gd leaves
## the finished pose here.
var seen := {}
func bone(i: int) -> Transform3D: return seen[i] if seen.has(i) else skel.get_bone_global_pose(i)
func bi(n: String) -> int: return find(skel, n)
func at(n: String) -> Vector3:
	var i := find(skel, n)
	return skel.global_transform * bone(i).origin if i >= 0 else g.enemy.global_position

# --- Contact -----------------------------------------------------------------------------------------
static func seg(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> Array:      # nearest points of two lines
	var p := Geometry3D.get_closest_points_between_segments(a, b, c, d)
	return [p[0], p[1], (p[0] as Vector3).distance_to(p[1])]

func touch(hilt: Vector3, tip: Vector3) -> Dictionary:
	var best := {"d": 99.0, "at": tip, "bone": "chest"}
	for f in flesh:
		var r := seg(hilt, tip, at(f[0]), at(f[1]))
		var d: float = float(r[2]) - float(f[2])
		if d < float(best["d"]):
			var q: Vector3 = r[1]
			best = {"d": maxf(d, 0.0), "at": q + ((r[0] as Vector3) - q).limit_length(float(f[2])), "bone": f[0]}
	return best

## Struck there, that way: the part that was hit gives first, then the rest of it. Returns the turn it puts on the trunk
## (radians/s, in the body's own space `own`).
func struck(n: Dictionary, strength: String, side: float, own: Basis) -> Vector3:
	log["hits"] += 1
	var heavy := strength == "heavy"
	var k := float(Feel.JOLT["heavy" if heavy else "light"])
	var away: Vector3 = ((g.enemy.global_position - g.player.global_position) * Vector3(1, 0, 1)).normalized()
	var d: Vector3 = own.orthonormalized().inverse() * away
	var b := String(n["bone"])
	var legs := b.begins_with("thigh") or b.begins_with("shin")
	if legs:
		buck_v[0 if b.ends_with("L") else 1] += 3.4 * k
	else:
		buck_v[0] += 0.7 * k
		buck_v[1] += 0.7 * k
	if b.begins_with("upper") or b.begins_with("fore"):
		fling_v += 5.0 * k
	shove = away * float(Feel.SHOVE["heavy" if heavy else "light"])
	shove_t = 0.12
	if heavy and pain_cd <= 0.0:
		pain_cd = 1.1
		g.combat.sfx(voice + "_pain", at("head"), 2.0)
	return Vector3.UP.cross(d) * (2.4 if legs else 4.8) * k + Vector3.UP * side * 3.4 * k

## Where the weapon (butt to point) and Kael's blade are nearest.
static func crossing(hilt: Vector3, tip: Vector3, butt: Vector3, point: Vector3) -> Vector3:
	var r := seg(hilt, tip, butt, point)
	return (r[0] as Vector3).lerp(r[1], 0.5) if float(r[2]) < 1.4 else hilt.lerp(tip, 0.6)

# --- What gives --------------------------------------------------------------------------------------
func turn(bone: String, deg: Vector3, rate := 9.0) -> void:
	var q := Quaternion.from_euler(deg * PI / 180.0)
	if add.has(bone):
		add[bone][1] = q
		add[bone][2] = rate
	else:
		add[bone] = [Quaternion.IDENTITY, q, rate]

func slack(rate := 6.0) -> void:
	for b in add:
		add[b][1] = Quaternion.IDENTITY
		add[b][2] = rate

func tick(dt: float, may_move := true) -> void:
	pain_cd -= dt
	press_cd -= dt
	for b in add:
		add[b][0] = (add[b][0] as Quaternion).slerp(add[b][1], 1.0 - exp(-dt * float(add[b][2]))).normalized()
	for i in 2:
		buck_v[i] += (-buck[i] * 130.0 - buck_v[i] * 12.0) * dt
		buck[i] = clampf(buck[i] + buck_v[i] * dt, -0.1, 0.55)
	fling_v += (-fling * 80.0 - fling_v * 9.0) * dt
	fling = clampf(fling + fling_v * dt, -0.3, 1.1)
	if shove_t > 0.0 and is_instance_valid(g.enemy) and may_move:
		shove_t -= dt
		(g.enemy as CharacterBody3D).move_and_collide(shove * dt / 0.12)

func over(nm: String, q: Quaternion) -> Quaternion:
	if add.has(nm):
		q = (add[nm][0] as Quaternion) * q
	if nm.begins_with("thigh") or nm.begins_with("shin"):
		var b: float = buck[0 if nm.ends_with("L") else 1]
		if absf(b) > 0.003:
			q = Quaternion(Vector3.RIGHT, b * (0.55 if nm.begins_with("thigh") else -0.75)) * q
	if nm == "upper_arm.R" and absf(fling) > 0.003:
		q = Quaternion(Vector3(0.0, -0.75, 0.66).normalized(), fling) * q
	return q

## Two bodies, one place: Kael is the one who gives. Nobody stands on anybody.
func apart(keep: float, tall: float, else_way: Vector3) -> void:
	var k: Vector3 = g.player.global_position
	var e: Vector3 = g.enemy.global_position
	var off := Vector3(k.x - e.x, 0.0, k.z - e.z)
	if off.length() >= keep or k.y - KAEL_HALF > e.y + tall or k.y + KAEL_HALF < e.y - foot_drop:
		return
	var way := off.normalized() if off.length() > 0.05 else else_way
	for turn_ in [0.0, 0.8, -0.8, 1.6, -1.6, PI]:
		var step_: Vector3 = way.rotated(Vector3.UP, turn_) * (keep + 0.1 - off.length() * maxf(0.0, cos(turn_)))
		if not g.player.test_move(Transform3D(g.player.global_basis, k + Vector3.UP * 0.15), step_):
			var to := k + step_
			var foot: float = on_floor(g, Vector3(to.x, e.y - foot_drop, to.z)).y + KAEL_HALF + 0.05
			if k.y > foot + 0.8:      # he was up on it: down again
				to.y = maxf(foot, k.y - 0.25)
			g.player.global_position = to
			return

# --- What comes off it --------------------------------------------------------------------------------
## `mi` leaves the bone it was on and falls. Cloth comes down flat and stays where it falls.
func shed(mi: MeshInstance3D, bone: String, dir: Vector3, cloth := false) -> void:
	log["shed"] += 1
	var i := bi(bone)
	var box := mi.get_aabb()
	var x := skel.global_transform * bone(i) * skel.get_bone_global_rest(i).affine_inverse()
	var body := RigidBody3D.new()
	body.mass = 14.0
	body.collision_layer = 0
	body.collision_mask = 1
	body.angular_damp = 0.8
	var lump := MeshInstance3D.new()
	lump.mesh = mi.mesh
	for q in mi.mesh.get_surface_count():
		lump.set_surface_override_material(q, mi.get_active_material(q))
	var sc := x.basis.get_scale()
	lump.transform = Transform3D(Basis.from_scale(sc), -box.get_center() * sc)
	body.add_child(lump)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = (box.size * sc).max(Vector3.ONE * 0.12)
	cs.shape = bs
	body.add_child(cs)
	g.world_root.add_child(body)
	body.global_transform = Transform3D(x.basis.orthonormalized(), x * box.get_center())
	mi.visible = false
	if cloth:
		body.freeze = true
		var way := (dir * Vector3(1, 0, 1)).normalized()
		var to := on_floor(g, body.global_position + way * 1.7) + Vector3.UP * 0.07
		var flat := Basis(way.cross(Vector3.UP), way, Vector3.UP).orthonormalized().get_rotation_quaternion()
		var fall := body.create_tween()
		fall.set_parallel(true)
		fall.tween_property(body, "global_position", to, 0.85).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		fall.tween_property(body, "quaternion", flat, 0.8).set_trans(Tween.TRANS_SINE)
		fall.chain().tween_interval(16.0)
		fall.chain().tween_property(lump, "scale", Vector3.ONE * 0.01, 0.6)
		fall.chain().tween_callback(body.queue_free)
		g.combat.sfx("swing_heavy", body.global_position, -2.0, 0.6)
		return
	body.linear_velocity = dir.normalized() * randf_range(2.6, 4.2) + Vector3.UP * randf_range(2.6, 4.0)
	body.angular_velocity = Vector3(randf_range(-7, 7), randf_range(-4, 4), randf_range(-7, 7))
	var p := body.global_position
	g.combat.fx.burst("plate", p, dir + Vector3.UP * 0.4, 1.8)
	g.combat.fx.burst("metal", p, dir + Vector3.UP * 0.2, 1.3)
	g.combat.sfx("plate_break", p, 3.0)
	var tw := body.create_tween()
	tw.tween_interval(0.62)
	tw.tween_callback(func(): g.combat.sfx("plate_fall", body.global_position, -3.0))
	tw.tween_interval(14.0)
	tw.tween_property(lump, "scale", Vector3.ONE * 0.01, 0.6)
	tw.tween_callback(body.queue_free)

# --- Marks for two bodies ------------------------------------------------------------------------------
func torso() -> Dictionary:
	var h := at("hips")
	var n := at("neck")
	var up := (n - h).normalized()
	var r := at("upper_arm.R") - at("upper_arm.L")      # its shoulders say which way its back is
	r = (r - up * r.dot(up)).normalized()
	return {"hips": h, "neck": n, "up": up, "back": r.cross(up).normalized(), "right": r}

static func on_floor(game, p: Vector3) -> Vector3:
	var enc: Dictionary = game.encounters.get(String(game.current_encounter), {})
	if bool(enc.get("underground", false)):      # the ground up there is not the floor down here
		return Vector3(p.x, (enc["spawn"] as Vector3).y, p.z)
	var y: float = game.kit.gy(p.x, p.z) if game.kit != null else p.y
	if absf(y - p.y) > 1.6:      # a gallery under the ground, a terrace over it: what is really there
		var sp: PhysicsDirectSpaceState3D = game._get_direct_space_state()
		if sp != null:
			var skip: Array[RID] = []
			for b in [game.player, game.enemy]:
				if b is CollisionObject3D and is_instance_valid(b):
					skip.append(b.get_rid())
			var h := sp.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.8, p + Vector3.DOWN * 9.0, 1, skip))
			if not h.is_empty():
				y = h["position"].y
			elif y > p.y + 1.6:
				y = p.y - 9.0
	return Vector3(p.x, y, p.z)

static func stand(p: Vector3, way: Vector3, front: Vector3) -> Transform3D:
	way = way * Vector3(1, 0, 1)
	return Transform3D(Basis.looking_at(way.normalized() if way.length() > 0.05 else front, Vector3.UP), p)

## Points along a line of [time, value], eased through each.
static func path(k: Array, x: float) -> Vector3:
	if x <= float(k[0][0]):
		return k[0][1]
	for i in k.size() - 1:
		if x < float(k[i + 1][0]):
			var a: Vector3 = k[i][1]
			var b: Vector3 = k[i + 1][1]
			var pa: Vector3 = k[maxi(i - 1, 0)][1]
			var pb: Vector3 = k[mini(i + 2, k.size() - 1)][1]
			var u := (x - float(k[i][0])) / (float(k[i + 1][0]) - float(k[i][0]))
			return a.cubic_interpolate(b, a.lerp(pa, 0.5), b.lerp(pb, 0.5), smoothstep(0.0, 1.0, u) * 0.6 + 0.4 * u)
	return k[-1][1]

## Through all three, evenly: round it, never through it.
static func round_(a: Vector3, m: Vector3, b: Vector3, k: float) -> Vector3:
	var ctl := m * 2.0 - (a + b) * 0.5
	return a.lerp(ctl, k).lerp(ctl.lerp(b, k), k)

# --- Wind-ups -------------------------------------------------------------------------------------------
## Back, held, and through: how far through the move it is at this share of the wind-up.
static func cock(r: float) -> float:
	if r < Feel.COCK[0]:
		return Feel.COCK[1] * (1.0 - pow(1.0 - r / Feel.COCK[0], 2.2))
	if r < Feel.COCK[2]:
		return Feel.COCK[1] + 0.05 * (r - Feel.COCK[0]) / (Feel.COCK[2] - Feel.COCK[0])
	return lerpf(Feel.COCK[1] + 0.05, 1.0, pow((r - Feel.COCK[2]) / (1.0 - Feel.COCK[2]), 1.4))
