extends Node3D
## The Astral Warden in its true shape: the sky dragon (tools/blender/people/dragon.py, dragon_moves.py).
## Presence only: it flies, perches, watches and leaves. The fight is scripts/combat/astral_warden.gd.
## The body is now sky_dragon_v3 (tools/blender/refit/warden.py); `--cast2` keeps the earlier one.
## The model faces -Z. `size` 1.6 gives 22 m of wing to a side and a head 12 m over the ground.

const MODEL := "res://assets/characters/cast/sky_dragon.glb"
const MODEL3 := "res://assets/characters/cast/sky_dragon_v3.glb"
const NECK3 := ["neck_0", "neck_001", "neck_002", "neck_003", "neck_004"]
const NECK := ["neck2", "neck3", "neck4", "neck5", "neck6", "head"]
const LOOPS := ["Idle", "Rest", "Walk", "Fly", "Glide"]

signal done(what: String)

var size := 1.6
var ap: AnimationPlayer
var sk: Skeleton3D
var clip := ""
var watch = null                  # Node3D it keeps its eyes on, or null
var look := Vector2.ZERO          # yaw, pitch the neck has taken on
var bones: Array[int] = []
var meshes: Array = []
var plan: Array = []              # what comes next: [clip, seconds or -1 for the whole clip, blend]
var left := 0.0
var path: Curve3D
var path_t := 0.0
var path_len := 1.0
var pace := 20.0
var pace_now := 20.0
var bank := 0.0
var orbit := {}                   # {"c": centre, "r": radius, "a": angle}

static func ready_to_use() -> bool:
	return ResourceLoader.exists(MODEL) and not "--old-cast" in OS.get_cmdline_user_args() and not "--old-warden" in OS.get_cmdline_user_args()

static func newer() -> bool:
	return ResourceLoader.exists(MODEL3) and not "--cast2" in OS.get_cmdline_user_args() and not "--cast1" in OS.get_cmdline_user_args()

func _init(s := 1.6) -> void:
	size = s if not newer() else s * 0.8125      # the same 1.3 it fights at

func _ready() -> void:
	add_to_group("sky_dragon")
	var m := (load(MODEL3 if newer() else MODEL) as PackedScene).instantiate() as Node3D
	m.scale = Vector3.ONE * size
	add_child(m)
	ap = m.find_children("*", "AnimationPlayer", true, false)[0]
	ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	sk = m.find_children("*", "Skeleton3D", true, false)[0]
	if newer():
		for n in NECK3:
			for i in sk.get_bone_count():
				if sk.get_bone_name(i).contains(n):
					bones.append(i)
					break
	else:
		for n in NECK:
			bones.append(sk.find_bone(n))
	meshes = m.find_children("*", "MeshInstance3D", true, false)
	for x in meshes:
		(x as MeshInstance3D).extra_cull_margin = 14.0
	for n in ap.get_animation_list():
		if _plain(n) in LOOPS:
			ap.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	play("Idle", 0.0)

func _plain(n: String) -> String:
	return n.get_file().trim_suffix("_Loop")

func play(n: String, blend := 0.4) -> void:
	if clip == n:
		return
	clip = n
	ap.play(n, blend)
	left = ap.get_animation(n).length

## Plays these one after another: [["Land"], ["Fold"], ["Idle", 6.0]]. `done` is sent with the last clip's name.
func act(list: Array) -> void:
	plan = list.duplicate()
	_next()

func _next() -> void:
	if plan.is_empty():
		done.emit(clip)
		return
	var p: Array = plan.pop_front()
	play(p[0], float(p[2]) if p.size() > 2 else 0.35)
	if p.size() > 1 and float(p[1]) >= 0.0:
		left = float(p[1])

## Flies through these points; `speed` metres a second. Slows toward the end when it is going to land.
func fly(points: Array, speed := 20.0) -> void:
	path = Curve3D.new()
	for i in points.size():
		var a: Vector3 = points[maxi(i - 1, 0)]
		var b: Vector3 = points[mini(i + 1, points.size() - 1)]
		path.add_point(points[i], (a - b) / 6.0, (b - a) / 6.0)
	path_t = 0.0
	path_len = maxf(path.get_baked_length(), 0.1)
	pace = speed
	pace_now = speed
	orbit = {}
	plan.clear()
	play("Fly", 0.6)

func circle(c: Vector3, r: float, speed := 17.0) -> void:
	var d := global_position - c
	orbit = {"c": c, "r": r, "a": atan2(d.z, d.x)}
	path = null
	pace = speed
	plan.clear()
	play("Glide", 0.8)

func fade(x: float) -> void:
	visible = x > 0.01
	for m in meshes:
		(m as GeometryInstance3D).transparency = 1.0 - x

func face(p: Vector3, amount: float) -> void:
	var d := p - global_position
	rotation.y = lerp_angle(rotation.y, atan2(-d.x, -d.z), amount)

func _process(delta: float) -> void:
	if not visible or delta <= 0.0:
		return
	left -= delta
	if path != null:
		_along(delta)
	elif not orbit.is_empty():
		_round(delta)
	elif left <= 0.0 and (not plan.is_empty() or clip not in LOOPS):
		if plan.is_empty():
			done.emit(clip)
			if left <= 0.0 and clip not in LOOPS and clip != "Death" and plan.is_empty() and path == null:
				play("Idle", 0.5)
		else:
			_next()
	ap.advance(delta)
	_look(delta)

func _along(delta: float) -> void:
	path_t += pace_now * delta
	var p := path.sample_baked(minf(path_t, path_len), true)
	var q := path.sample_baked(minf(path_t + 3.0, path_len), true)
	_head_for(p, q - p, delta)
	# It beats its wings to climb and lies on the air to come down.
	var climbing := (q - p).y > -0.25
	play("Fly" if climbing or path_len - path_t < 14.0 else "Glide", 0.7)
	if path_t >= path_len:
		path = null
		done.emit("path")

func _round(delta: float) -> void:
	var c: Vector3 = orbit["c"]
	orbit["a"] = float(orbit["a"]) + pace * delta / float(orbit["r"])
	var a: float = orbit["a"]
	var at := c + Vector3(cos(a), 0.0, sin(a)) * float(orbit["r"]) + Vector3.UP * 5.0 * sin(a * 2.0)
	var to := global_position.lerp(at, 1.0 - exp(-delta * 0.9))
	_head_for(to, Vector3(-sin(a), 0.05 * cos(a * 2.0), cos(a)), delta)
	play("Fly" if fposmod(a, 2.1) < 0.55 else "Glide", 0.9)

func _head_for(p: Vector3, dir: Vector3, delta: float) -> void:
	global_position = p
	if dir.length() < 0.01:
		return
	var yaw := atan2(-dir.x, -dir.z)
	var turn := wrapf(yaw - rotation.y, -PI, PI)
	rotation.y += turn * (1.0 - exp(-delta * 2.5))
	bank = lerpf(bank, clampf(turn * 1.6, -0.55, 0.55), 1.0 - exp(-delta * 1.5))
	rotation.z = bank
	rotation.x = lerpf(rotation.x, clampf(atan2(dir.y, Vector2(dir.x, dir.z).length()) * 0.7, -0.5, 0.6), 1.0 - exp(-delta * 2.0))

## Neck and head turn to what it watches, on top of whatever clip is playing.
func _look(delta: float) -> void:
	if path == null and orbit.is_empty():
		rotation.x = lerpf(rotation.x, 0.0, 1.0 - exp(-delta * 4.0))
		rotation.z = lerpf(rotation.z, 0.0, 1.0 - exp(-delta * 4.0))
	var want := Vector2.ZERO
	if watch != null and is_instance_valid(watch) and clip in ["Idle", "Walk", "Unfold", "Fold", "Glide", "Fly", "Roar", "Land"]:
		var d: Vector3 = global_transform.affine_inverse() * ((watch as Node3D).global_position + Vector3.UP * 1.2) - Vector3(0, 7.0 * size, -5.0 * size)
		want = Vector2(clampf(atan2(-d.x, -d.z), -1.5, 1.5), clampf(atan2(d.y, Vector2(d.x, d.z).length()), -1.0, 0.5))
		if absf(atan2(-d.x, -d.z)) > 2.4:      # behind it: it does not wring its own neck
			want = Vector2.ZERO
		if clip in ["Glide", "Fly"]:
			want *= 0.45
	look = look.lerp(want, 1.0 - exp(-delta * 1.8))
	if look.length() < 0.01:
		return
	for i in bones.size():
		var b := bones[i]
		var par := sk.get_bone_global_pose(sk.get_bone_parent(b)).basis.orthonormalized()
		var share := 1.0 / bones.size()
		var q := Quaternion(Vector3.UP, look.x * share) * Quaternion(Vector3.RIGHT, look.y * share)
		var pq := par.get_rotation_quaternion()
		sk.set_bone_pose_rotation(b, (pq.inverse() * q * pq * sk.get_bone_pose_rotation(b)).normalized())
