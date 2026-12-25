extends "res://scripts/visual_prototype/pixel_ascii_game.gd"
# Kael's rigged gameplay controller, built on the existing ASCII combat scene.
#
# What changed versus the failed prototype (see DIAGNOSIS.md for the evidence):
#  1. The guessed +/-3.0 rad shoulder offset is gone. It threw both hands above the head.
#  2. Every bone pose is built from MODEL-SPACE hinge axes converted through each bone's bind
#     orientation (_model_rot) and composed onto the bone's rest rotation (Godot 4 poses are absolute).
#  3. Arms are driven by the game's own eased controller values (kk_arm, kk_pitch_a/b, kk_splay_a/b,
#     kk_arm_scale_a/b, kael_action), so the existing animation controller stays the single source.
#  4. Varynth is held by the correct hand. Bone suffix ".L" sits at model -X, which is Kael's
#     anatomical RIGHT after the game rotates the GLB by PI. That is the sword hand (shader "side B").
#  5. The normal game camera, aiming, combat, and ASCII post-process remain owned by the base controller.

const KAEL_RIG_TEST_GLB := "res://assets/characters/kael_upper_body_rig_prototype.glb"
const TEST_ANIMATION := "Kael_UpperBody_Hand_Arm_Probe"

# Bone suffix convention of this GLB (model faces +Z): ".L" = model -X, ".R" = model +X.
const SWORD_SIDE := "L"
const OFF_SIDE := "R"
const MODEL_X := Vector3(1.0, 0.0, 0.0)
const MODEL_Y := Vector3(0.0, 1.0, 0.0)
const MODEL_Z := Vector3(0.0, 0.0, 1.0)

# Grip, in model/skeleton space at bind pose. The centre is the middle of the sword-hand mesh
# (measured from the hand/wrist-weighted vertices). The pitch is the blade angle below horizontal in
# the bind pose; with the idle guard pose below it ends up roughly 16 degrees below horizontal.
const GRIP_CENTER_MODEL := Vector3(-0.196, 0.527, 0.130)
const GRIP_BLADE_PITCH_BIND_DEG := 58.0

@export var rig_wrist_demo_amount := 0.35 ## off-hand wrist flex amplitude (rad) for the independent wrist demo
@export var combo_body_scale := 0.3 ## how much of the original body twist/lean/hop the heavy finisher keeps (the arms carry the rest)
@export var combo_off_hand_grip_z := 0.075 ## where the off hand holds the hilt, along the sword axis (0 = sword hand, +0.13 = pommel)

var rig_test_label: Label
var rig_test_started := false
var rig_skeleton: Skeleton3D
var rig_animation_player: AnimationPlayer
var rig_bone_idx: Dictionary = {}
var bind_basis_cache: Dictionary = {}
var spine_bone := -1
var chest_bone := -1
var torso_pitch := 0.0
var torso_pitch_velocity := 0.0
var torso_roll := 0.0
var torso_roll_velocity := 0.0
var torso_yaw := 0.0
var torso_yaw_velocity := 0.0
var previous_real_velocity := Vector3.ZERO
var previous_player_health := 100.0
var physics_pose_ready := false
var sword_hand_attachment: BoneAttachment3D
var sword_grip: Node3D
var sword_grip_local_basis := Basis.IDENTITY
var sword_grip_local_origin := Vector3.ZERO
var rig_bob := 0.0
var rig_frames := 0
var rig_pose_checked := false
var rig_capture_mode := false

func _ready() -> void:
	# Keep standard gameplay camera, lighting, enemy, HUD and player orientation.
	super._ready()
	set("kael_combo_body_scale", combo_body_scale) # no-op if the base script has no such variable
	rig_test_label = Label.new()
	call_deferred("_start_rig_test")

## The final model and its animation (scripts/character/kael_model.gd); null with --old-kael.
const KaelModel := preload("res://scripts/character/kael_model.gd")
var kael_model = null

func _load_kael_glb() -> Node3D:
	if KaelModel.wanted():
		kael_model = KaelModel.new()
		kael_model.name = "KaelModelDriver"
		add_child(kael_model)
		return kael_model.build()
	var bytes := FileAccess.get_file_as_bytes(KAEL_RIG_TEST_GLB)
	if bytes.is_empty():
		push_error("Kael rig test GLB is missing: " + KAEL_RIG_TEST_GLB)
		return null
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	var error := document.append_from_buffer(bytes, "", state)
	if error != OK:
		push_error("Could not parse the Kael rig test GLB: " + str(error))
		return null
	return document.generate_scene(state)

func _push_kael_skin(bob_now: float) -> void:
	# Keep the real skin shader and ASCII pass. Only the shader's arm/torso motion is switched off so
	# the skeleton owns those poses. The shader's bob still moves every vertex, so remember it and
	# apply the same offset to the sword grip.
	super._push_kael_skin(bob_now)
	rig_bob = bob_now
	for material in kael_skin_mats:
		material.set_shader_parameter("arm_swing", 0.0)
		material.set_shader_parameter("arm_walk_scale_a", 0.0)
		material.set_shader_parameter("arm_walk_scale_b", 0.0)
		material.set_shader_parameter("arm_pitch_a", 0.0)
		material.set_shader_parameter("arm_pitch_b", 0.0)
		material.set_shader_parameter("arm_splay_a", 0.0)
		material.set_shader_parameter("arm_splay_b", 0.0)
		material.set_shader_parameter("breath", 0.0)
		material.set_shader_parameter("lean", 0.0)

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if not physics_pose_ready or not is_instance_valid(player) or delta <= 0.0:
		return
	# Torso spring (unchanged from the previous prototype).
	var real_velocity := player.get_real_velocity()
	var local_velocity := player.global_basis.inverse() * real_velocity
	var local_acceleration := player.global_basis.inverse() * ((real_velocity - previous_real_velocity) / delta)
	previous_real_velocity = real_velocity
	var target_pitch := clampf(-local_velocity.z * 0.018 - local_acceleration.z * 0.004, -0.24, 0.24)
	var target_roll := clampf(-local_acceleration.x * 0.006, -0.20, 0.20)
	var target_yaw := clampf(-local_acceleration.x * 0.0025, -0.12, 0.12)
	if dodge_time > 0.0:
		target_pitch -= 0.10 * sin(clampf(dodge_time / 0.24, 0.0, 1.0) * PI)
	if push_vel.length_squared() > 0.01:
		var local_push := player.global_basis.inverse() * push_vel
		target_roll += clampf(local_push.x * 0.012, -0.16, 0.16)
	if player_health < previous_player_health:
		torso_pitch_velocity += 1.6
		torso_roll_velocity += signf(local_acceleration.x) * 0.7
	previous_player_health = player_health
	var spring := 82.0
	var damping := 17.0
	torso_pitch_velocity += (target_pitch - torso_pitch) * spring * delta
	torso_pitch_velocity *= exp(-damping * delta)
	torso_pitch += torso_pitch_velocity * delta
	torso_roll_velocity += (target_roll - torso_roll) * spring * delta
	torso_roll_velocity *= exp(-damping * delta)
	torso_roll += torso_roll_velocity * delta
	torso_yaw_velocity += (target_yaw - torso_yaw) * spring * delta
	torso_yaw_velocity *= exp(-damping * delta)
	torso_yaw += torso_yaw_velocity * delta
	var pitch_q := Quaternion(Vector3.RIGHT, torso_pitch)
	var roll_q := Quaternion(Vector3.BACK, torso_roll)
	var yaw_q := Quaternion(Vector3.UP, torso_yaw)
	rig_skeleton.set_bone_pose_rotation(spine_bone, pitch_q.slerp(Quaternion.IDENTITY, 0.55))
	rig_skeleton.set_bone_pose_rotation(chest_bone, pitch_q * roll_q * yaw_q)
	# Arms, wrists, hands and fingers.
	_drive_rig_arms()
	_update_sword_grip()
	rig_frames += 1
	if rig_frames == 45 and not rig_pose_checked:
		_run_pose_check()

func _update_rig_label() -> void:
	if not is_instance_valid(rig_test_label):
		return
	var sword_wrist_y := _bone_model_y("wrist." + SWORD_SIDE)
	var off_wrist_y := _bone_model_y("wrist." + OFF_SIDE)
	var shoulder_y := _bone_model_y("upper_arm." + SWORD_SIDE)
	rig_test_label.text = "RIG TEST | WASD move (S walks toward camera) · Shift sprint · Space dodge · LMB sword swing\nVarynth is held by the sword hand (hand.%s); off hand wrist moves independently\nLIVE | action %s · wrist height vs shoulder (model units): sword %.2f / off %.2f / shoulder %.2f" % [SWORD_SIDE, kael_action, sword_wrist_y, off_wrist_y, shoulder_y]

func _bone_model_y(bone_name: String) -> float:
	var idx := int(rig_bone_idx.get(bone_name, -1))
	if idx < 0:
		return 0.0
	return rig_skeleton.get_bone_global_pose(idx).origin.y

func _start_rig_test() -> void:
	if kael_model != null:
		await get_tree().process_frame
		kael_model.setup(self)
		rig_skeleton = kael_model.sk
		rig_test_started = true
		return
	for _frame in range(3):
		await get_tree().process_frame
	if not is_instance_valid(player):
		rig_test_label.text = "KAEL RIG TEST FAILED | player did not initialize"
		push_error("Kael rig test player did not initialize")
		return
	var animation_players := player.find_children("*", "AnimationPlayer", true, false)
	var skeletons := player.find_children("*", "Skeleton3D", true, false)
	if skeletons.is_empty():
		push_error("Kael rig test could not find a Skeleton3D")
		rig_test_label.text = "KAEL RIG TEST FAILED | no Skeleton3D"
		return
	rig_skeleton = skeletons[0] as Skeleton3D
	spine_bone = rig_skeleton.find_bone("spine")
	chest_bone = rig_skeleton.find_bone("chest")
	for bone_index in range(rig_skeleton.get_bone_count()):
		rig_bone_idx[rig_skeleton.get_bone_name(bone_index)] = bone_index
		rig_skeleton.reset_bone_pose(bone_index)
	if spine_bone < 0 or chest_bone < 0:
		push_error("Kael rig test: spine/chest bones missing")
		return
	for candidate in animation_players:
		var animation_player := candidate as AnimationPlayer
		print("KAEL_RIG_ANIMATIONS ", animation_player.get_animation_list())
		# The imported probe clip is kept as a reference only. Poses come from the game controller.
		animation_player.stop()
		animation_player.seek(0.0, true)
		rig_animation_player = animation_player
	for bone_index in range(rig_skeleton.get_bone_count()):
		rig_skeleton.reset_bone_pose(bone_index)
	if not _verify_bind_pose():
		rig_test_label.text = "KAEL RIG TEST | BIND POSE CHECK FAILED (see log)"
		return
	_attach_sword_to_hand()
	rig_test_started = true
	physics_pose_ready = true
	print("KAEL_RIG_TEST_READY bones=", rig_skeleton.get_bone_count(), " mode=controller_driven_bone_pose")
	if rig_capture_mode:
		_run_rig_capture()

func _verify_bind_pose() -> bool:
	# In the bind pose both arms must hang below the shoulders. The old +/-3 rad offset hid a problem
	# that does not exist in the asset; this check makes sure it is not reintroduced.
	var ok := true
	for side in ["L", "R"]:
		var shoulder_idx := int(rig_bone_idx.get("upper_arm." + side, -1))
		var wrist_idx := int(rig_bone_idx.get("wrist." + side, -1))
		var hand_idx := int(rig_bone_idx.get("hand." + side, -1))
		if shoulder_idx < 0 or wrist_idx < 0 or hand_idx < 0:
			push_error("Kael rig test: arm bones missing for side " + side)
			ok = false
			continue
		var shoulder := rig_skeleton.get_bone_global_pose(shoulder_idx).origin
		var wrist := rig_skeleton.get_bone_global_pose(wrist_idx).origin
		var hand := rig_skeleton.get_bone_global_pose(hand_idx).origin
		print("KAEL_BIND_CHECK side=", side, " shoulder=", shoulder, " wrist=", wrist, " hand=", hand, " (expected wrist ~0.23 below shoulder, |x| ~0.21)")
		if wrist.y > shoulder.y - 0.10:
			push_error("Kael bind pose: wrist is not below the shoulder on side " + side)
			ok = false
	print("KAEL_BIND_CHECK ", "PASS" if ok else "FAIL")
	return ok

func _run_pose_check() -> void:
	# After the first second of idle, hands must sit below the shoulders and in front of the body line.
	rig_pose_checked = true
	var ok := true
	for side in ["L", "R"]:
		var shoulder_y := _bone_model_y("upper_arm." + side)
		var hand_y := _bone_model_y("hand." + side)
		print("KAEL_POSE_CHECK side=", side, " shoulder_y=", shoulder_y, " hand_y=", hand_y, " action=", kael_action)
		if kael_action == "" and hand_y > shoulder_y - 0.05:
			ok = false
	print("KAEL_POSE_CHECK ", "PASS" if ok else "FAIL")

# ---------------------------------------------------------------------------------------------
# Pose helpers
# ---------------------------------------------------------------------------------------------

func _bind_basis(bone_name: String) -> Basis:
	if bind_basis_cache.has(bone_name):
		return bind_basis_cache[bone_name]
	var idx := int(rig_bone_idx.get(bone_name, -1))
	var result := Basis.IDENTITY
	if idx >= 0:
		result = rig_skeleton.get_bone_global_rest(idx).basis.orthonormalized()
	bind_basis_cache[bone_name] = result
	return result

func _model_rot(bone_name: String, rotations: Array) -> Quaternion:
	# rotations: [[model_axis, angle], ...], applied in model space in the listed order. The result is
	# the bone-local pose rotation G^-1 * R * G, where G is the bone's bind orientation. This is why the
	# same call works for left and right bones whatever their local roll is.
	var r := Basis.IDENTITY
	for item in rotations:
		var axis: Vector3 = item[0]
		var angle: float = item[1]
		if absf(angle) > 0.00001:
			r = Basis(axis, angle) * r
	var g := _bind_basis(bone_name)
	return (g.inverse() * r * g).get_rotation_quaternion()

func _pose_bone(bone_name: String, rotations: Array) -> void:
	var idx := int(rig_bone_idx.get(bone_name, -1))
	if idx < 0:
		return
	# Godot 4 bone poses are ABSOLUTE local transforms (reset_bone_pose copies the rest pose), not offsets
	# from rest as in Godot 3. So the relative hinge rotation must be composed onto the bone's local rest
	# rotation: local = rest * relative. Setting the relative rotation alone drops the rest rotation, which
	# on these bones is 65-80 degrees, and throws the arms upward.
	var rest_q := rig_skeleton.get_bone_rest(idx).basis.orthonormalized().get_rotation_quaternion()
	rig_skeleton.set_bone_pose_rotation(idx, rest_q * _model_rot(bone_name, rotations))

func _drive_rig_arms() -> void:
	# Same sign conventions as the skin shader: forward is positive toward +Z, splay is positive away
	# from the body. Arm "B" (model -X, bones ".L") is the sword arm, arm "A" (+X, ".R") is the off hand.
	var gait := sin(walk_phase)
	var action_p := 0.0
	if kael_action != "":
		action_p = clampf(kael_action_t / maxf(kael_action_dur, 0.01), 0.0, 1.0)
	var fwd_sword := gait * kk_arm * kk_arm_scale_b + kk_pitch_b
	var fwd_off := -gait * kk_arm * kk_arm_scale_a + kk_pitch_a
	_drive_arm(SWORD_SIDE, true, fwd_sword, kk_splay_b, action_p)
	_drive_arm(OFF_SIDE, false, fwd_off, kk_splay_a, action_p)

func _drive_arm(side: String, is_sword: bool, fwd_c: float, out_c: float, action_p: float) -> void:
	var side_sign := -1.0 if side == "L" else 1.0 # +1 = model +X side
	if is_sword and kael_action == "slash":
		_pose_sword_arm_slash(side, side_sign, action_p)
		return
	if kael_action == "atk":
		if is_sword:
			var key := _atk_sample(atk_arm_keys, action_p, 5, true)
			if key.size() == 5:
				# Same counter-rotation as the slash: the blade follows the player-space arc that the
				# hit sweep uses, while the torso twist still drives the motion visually.
				key[0] = float(key[0]) - side_sign * kael_body.rotation.z
				if not atk_free:   # in a spin the blade goes round with the body
					key[1] = float(key[1]) - kael_body.rotation.y
				key[2] = float(key[2]) + kael_body.rotation.x
				_apply_sword_arm_key(side, side_sign, key)
				return
		elif atk_hand:
			# The off hand thrown out toward the target, then drawn in (Umbral Grasp).
			var o := smoothstep(0.05, 0.3, action_p) * (1.0 - smoothstep(0.75, 1.0, action_p))
			var pull := smoothstep(0.42, 0.6, action_p)
			_pose_bone("clavicle." + side, [[MODEL_X, -0.2 * o]])
			_pose_bone("upper_arm." + side, [[MODEL_X, -1.45 * o * (1.0 - 0.35 * pull)], [MODEL_Z, side_sign * 0.12]])
			_pose_bone("forearm." + side, [[MODEL_X, -0.15 - 1.3 * pull * o]])
			_pose_bone("wrist." + side, [[MODEL_X, 0.4 * o]])
			_pose_bone("hand." + side, [])
			for finger in ["index", "middle", "ring", "little"]:
				_pose_bone(finger + "_01." + side, [[MODEL_Z, -side_sign * lerpf(-0.15, 0.45, pull)]])
				_pose_bone(finger + "_02." + side, [[MODEL_Z, -side_sign * lerpf(-0.1, 0.4, pull)]])
			return
		elif atk_two_hand:
			# Off hand on the hilt: relaxed base pose, then two-bone IK to the real grip.
			_pose_bone("clavicle." + side, [])
			_drive_arm_relaxed(side, side_sign)
			var w := 1.0
			if kael_action_dur > 0.4:
				w = smoothstep(0.0, 0.18, action_p) * (1.0 - smoothstep(0.9, 1.0, action_p))
			_grip_hilt_weighted(side, side_sign, w)
			return
	if kael_action == "combo":
		if is_sword:
			_apply_sword_arm_key(side, side_sign, _combo_keyframe(action_p))
			return
		# Off hand: relaxed guard pose underneath, then _grip_hilt_with_off_hand() takes it to the hilt.
		fwd_c = 0.0
		out_c = 0.0
	# Relaxed guard pose that the controller values are added to (hands clear of torso and cloak).
	var guard_fwd := 0.12 if is_sword else 0.05
	var guard_out := 0.10 if is_sword else 0.08
	var elbow := 0.60 if is_sword else 0.30
	var curl := 0.30 if is_sword else 0.25
	var thumb := 0.15 if is_sword else 0.10
	var fwd := guard_fwd + fwd_c
	var out_a := guard_out + out_c
	# Elbow follows the shoulder: bends as the arm is pulled back or swung up, extends at full reach.
	if fwd_c < 0.0:
		elbow += 0.35 * -fwd_c
	else:
		elbow += 0.30 * fwd_c
	elbow = lerpf(elbow, 0.15, smoothstep(0.7, 1.3, fwd_c))
	# The hand trails the swing slightly.
	var wflex := 0.0 # toward the palm
	var wdev := -0.20 * fwd_c # hand tip forward (+) / back (-)
	var sweep := 0.0 # horizontal shoulder sweep about the model Y axis, + = across the body
	# Idle micro motion, faded out while the arm swings hard.
	if kael_action == "":
		var idle_k := 1.0 - clampf(absf(fwd_c) * 1.5, 0.0, 1.0)
		var phase := 0.0 if is_sword else 1.7
		wflex += idle_k * 0.06 * sin(kael_time * 1.3 + phase)
		wdev += idle_k * 0.04 * sin(kael_time * 1.7 + phase)
		if not is_sword:
			# Independent wrist demonstration: only the wrist/hand/fingers of the off hand move.
			wflex += idle_k * rig_wrist_demo_amount * sin(kael_time * TAU * 0.35)
			wdev += idle_k * rig_wrist_demo_amount * 0.4 * sin(kael_time * TAU * 0.35 + 1.2)
			curl += idle_k * 0.08 * sin(kael_time * TAU * 0.35 + 0.6)
	match kael_action:
		"slash":
			if is_sword:
				var u := 0.0
				if action_p < 0.25:
					u = action_p / 0.25
					sweep = lerpf(0.0, -0.35, u)
					wdev += 0.30 * u # wrist cocks during the anticipation
				elif action_p < 0.60:
					u = (action_p - 0.25) / 0.35
					sweep = lerpf(-0.35, 0.55, u)
					wdev += lerpf(0.30, -0.45, u) # wrist snaps through the strike
				else:
					u = (action_p - 0.60) / 0.40
					sweep = lerpf(0.55, 0.0, u)
					wdev += lerpf(-0.45, 0.0, u) # follow-through and recovery
				sweep *= kael_swing_sign
		"combo":
			if is_sword:
				wdev += 0.30 * sin(action_p * PI)
		"cast":
			var arc := sin(action_p * PI)
			if is_sword:
				wdev += 0.15 * arc
			else:
				wflex -= 0.45 * arc # palm presented toward the target
				curl -= 0.35 * arc # fingers open
				thumb -= 0.20 * arc
		"hurt":
			wflex += (0.3 if is_sword else -0.3) * sin(action_p * PI)
	curl = clampf(curl, -0.2, 0.45) # larger curls smear the fused fingertip shells of this mesh
	var clavicle_share := 0.15
	_pose_bone("clavicle." + side, [[MODEL_X, -fwd * clavicle_share], [MODEL_Z, side_sign * out_a * clavicle_share]])
	_pose_bone("upper_arm." + side, [[MODEL_X, -fwd * (1.0 - clavicle_share)], [MODEL_Z, side_sign * out_a * (1.0 - clavicle_share)], [MODEL_Y, sweep]])
	_pose_bone("forearm." + side, [[MODEL_X, -elbow]])
	_pose_bone("wrist." + side, [[MODEL_Z, -side_sign * wflex * 0.6], [MODEL_X, -wdev * 0.6]])
	_pose_bone("hand." + side, [[MODEL_Z, -side_sign * wflex * 0.4], [MODEL_X, -wdev * 0.4]])
	for finger in ["index", "middle", "ring", "little"]:
		_pose_bone(finger + "_01." + side, [[MODEL_Z, -side_sign * curl]])
		_pose_bone(finger + "_02." + side, [[MODEL_Z, -side_sign * curl * 0.8]])
	_pose_bone("thumb_01." + side, [[MODEL_Z, -side_sign * thumb]])
	_pose_bone("thumb_02." + side, [[MODEL_Z, -side_sign * thumb * 0.8]])
	if kael_action == "combo" and not is_sword:
		_grip_hilt_with_off_hand(side, side_sign, action_p)

# Follow the actual slash FX arc. In fx3d.gd, sign +1 reveals left-low -> right-high; sign -1 mirrors
# that path. The FX is delayed 0.038 s for anticipation, then its leading rim crosses over the next
# 0.11 s (action progress 0.10 -> 0.39). The hand keys use those same start, midpoint, and end times.
# Each key: [action progress, arm raise, horizontal sweep, blade pitch, elbow flexion, wrist deviation].
const SLASH_FOREHAND := [
	[0.00, 0.10, 0.0, 0.12, 0.60, 0.0],
	[0.10, 0.90, 1.8, 0.20, 0.50, -0.3], # wind-up at the low-left start of the white arc
	[0.245, 1.20, 0.7, 0.30, 0.60, -0.2], # pass through the forward midpoint
	[0.39, 1.00, -0.2, 1.50, 1.00, 0.4], # finish high-right with the FX leading rim
	[0.58, 0.90, -0.3, 1.60, 1.00, 0.4], # follow-through after the rim stops
	[1.00, 0.10, 0.0, 0.12, 0.60, 0.0],
]
const SLASH_BACKHAND := [
	[0.00, 0.10, 0.0, 0.12, 0.60, 0.0],
	[0.10, 1.00, -0.2, 1.80, 1.10, 0.4], # mirrored wind-up at high-right
	[0.245, 1.20, 0.9, 0.30, 0.60, -0.4], # pass through the forward midpoint
	[0.39, 0.90, 1.8, 0.20, 0.30, -0.4], # finish low-left with the mirrored FX rim
	[0.58, 0.80, 2.0, 0.10, 0.35, -0.4], # follow-through after the rim stops
	[1.00, 0.10, 0.0, 0.12, 0.60, 0.0],
]

func _slash_keyframe(action_p: float) -> Array:
	var keys: Array = SLASH_FOREHAND if kael_swing_sign >= 0.0 else SLASH_BACKHAND
	for i in range(keys.size() - 1):
		var key_a: Array = keys[i]
		var key_b: Array = keys[i + 1]
		var p_end: float = key_b[0]
		if action_p <= p_end:
			var p_start: float = key_a[0]
			var t := clampf((action_p - p_start) / maxf(p_end - p_start, 0.0001), 0.0, 1.0)
			# Move linearly while the FX head traverses its arc; ease anticipation and recovery only.
			if p_end <= 0.10 or p_start >= 0.39:
				t = smoothstep(0.0, 1.0, t)
			var values: Array = []
			for j in range(1, 6):
				values.append(lerpf(float(key_a[j]), float(key_b[j]), t))
			return values
	var last_key: Array = keys[keys.size() - 1]
	return last_key.slice(1, 6)

func _pose_sword_arm_slash(side: String, side_sign: float, action_p: float) -> void:
	var key := _slash_keyframe(action_p)
	# The old body-only swing twists Kael while the FX stays aligned to player forward. Counter that
	# body rotation on the sword arm so the weapon follows the same player-space arc as the white streak.
	key[0] = float(key[0]) - side_sign * kael_body.rotation.z
	key[1] = float(key[1]) - kael_body.rotation.y
	key[2] = float(key[2]) + kael_body.rotation.x
	_apply_sword_arm_key(side, side_sign, key)

func _apply_sword_arm_key(side: String, side_sign: float, key: Array) -> void:
	var raise: float = key[0]
	var sweep: float = key[1]
	var pitch_up: float = key[2]
	var elbow: float = key[3]
	var wrist_dev: float = key[4]
	var clavicle_share := 0.15
	var arm_share := 1.0 - clavicle_share
	_pose_bone("clavicle." + side, [[MODEL_Z, side_sign * raise * clavicle_share], [MODEL_Y, sweep * clavicle_share], [MODEL_X, -pitch_up * clavicle_share]])
	_pose_bone("upper_arm." + side, [[MODEL_Z, side_sign * raise * arm_share], [MODEL_Y, sweep * arm_share], [MODEL_X, -pitch_up * arm_share]])
	_pose_bone("forearm." + side, [[MODEL_X, -elbow]])
	_pose_bone("wrist." + side, [[MODEL_X, -wrist_dev * 0.6]])
	_pose_bone("hand." + side, [[MODEL_X, -wrist_dev * 0.4]])
	for finger in ["index", "middle", "ring", "little"]:
		_pose_bone(finger + "_01." + side, [[MODEL_Z, -side_sign * 0.30]])
		_pose_bone(finger + "_02." + side, [[MODEL_Z, -side_sign * 0.24]])
	_pose_bone("thumb_01." + side, [[MODEL_Z, -side_sign * 0.15]])
	_pose_bone("thumb_02." + side, [[MODEL_Z, -side_sign * 0.12]])

# ---------------------------------------------------------------------------------------------
# Heavy finisher (3rd click): two-handed wind-back, held coil, chop
# ---------------------------------------------------------------------------------------------
# Same key layout as the slash: [action progress, raise, sweep, pitch up, elbow, wrist deviation, ease].
# ease: 0 = smooth in/out, 1 = accelerates into the key (the chop: fastest at impact), 2 = decelerates into it.
# Impact lands at progress ~0.773 (COMBO_IMPACT_FRAME 40 @ 45 fps over the 1.15 s action), where the FX spawns.
const COMBO_SWORD_ARM := [
	[0.00, 0.10, 0.00, 0.12, 0.60, 0.0, 0],
	[0.14, 0.50, -0.25, 0.85, 0.95, 0.2, 0],
	[0.50, 0.85, -0.45, 1.35, 1.60, 0.4, 0],
	[0.62, 0.9, -0.50, 1.45, 1.65, 0.5, 0],
	[0.773, 0.20, 0.25, 0.70, 0.40, -0.5, 1],
	[0.88, 0.15, 0.30, 0.45, 0.30, -0.5, 2],
	[1.00, 0.10, 0.00, 0.12, 0.60, 0.0, 0],
]

func _combo_keyframe(action_p: float) -> Array:
	var keys: Array = COMBO_SWORD_ARM
	for i in range(keys.size() - 1):
		var key_a: Array = keys[i]
		var key_b: Array = keys[i + 1]
		var p_end: float = key_b[0]
		if action_p <= p_end:
			var p_start: float = key_a[0]
			var u := clampf((action_p - p_start) / maxf(p_end - p_start, 0.0001), 0.0, 1.0)
			var t := smoothstep(0.0, 1.0, u)
			match int(key_b[6]):
				1:
					t = u * u
				2:
					t = 1.0 - (1.0 - u) * (1.0 - u)
			var values: Array = []
			for j in range(1, 6):
				values.append(lerpf(float(key_a[j]), float(key_b[j]), t))
			return values
	var last_key: Array = keys[keys.size() - 1]
	return last_key.slice(1, 6)

func _hilt_point_model(local_point: Vector3) -> Vector3:
	# A point on the sword, in skeleton (model) space, from the sword hand's CURRENT pose. The shader bob is
	# left out on purpose: the off-hand mesh gets the same bob, so both stay together.
	var hand_bone := int(rig_bone_idx.get("hand." + SWORD_SIDE, -1))
	var hand_pose := rig_skeleton.get_bone_global_pose(hand_bone)
	var scaled_basis := sword_grip_local_basis * Basis.from_scale(Vector3.ONE / KAEL_GLB_SCALE)
	var grip := Transform3D(hand_pose.basis.orthonormalized(), hand_pose.origin) * Transform3D(scaled_basis, sword_grip_local_origin)
	return grip * local_point

func _grip_hilt_with_off_hand(side: String, side_sign: float, action_p: float) -> void:
	# Two-bone IK: the off arm reaches the real hilt position instead of a guessed pose. It fades in while the
	# hands draw back and fades out after the follow-through.
	var w := smoothstep(0.0, 0.22, action_p) * (1.0 - smoothstep(0.88, 1.0, action_p))
	if w <= 0.001:
		return
	# The off shoulder protracts toward the hilt so the short arm can reach it.
	_pose_bone("clavicle." + side, [[MODEL_Y, -side_sign * 0.30 * w], [MODEL_X, -0.12 * w]])
	var target := _hilt_point_model(Vector3(0.0, 0.0, combo_off_hand_grip_z))
	var pole := Vector3(side_sign * 0.7, -1.0, -0.3)
	_ik_arm_to_point(side, target, pole, w)

func _drive_arm_relaxed(side: String, side_sign: float) -> void:
	_pose_bone("upper_arm." + side, [[MODEL_X, -0.05], [MODEL_Z, side_sign * 0.08]])
	_pose_bone("forearm." + side, [[MODEL_X, -0.3]])
	_pose_bone("wrist." + side, [])
	_pose_bone("hand." + side, [])

func _grip_hilt_weighted(side: String, side_sign: float, w: float) -> void:
	if w <= 0.001:
		return
	_pose_bone("clavicle." + side, [[MODEL_Y, -side_sign * 0.30 * w], [MODEL_X, -0.12 * w]])
	var target := _hilt_point_model(Vector3(0.0, 0.0, combo_off_hand_grip_z))
	var pole := Vector3(side_sign * 0.7, -1.0, -0.3)
	_ik_arm_to_point(side, target, pole, w)

func _ik_arm_to_point(side: String, target: Vector3, pole: Vector3, weight: float) -> void:
	var ua := int(rig_bone_idx.get("upper_arm." + side, -1))
	var fa := int(rig_bone_idx.get("forearm." + side, -1))
	var hd := int(rig_bone_idx.get("hand." + side, -1))
	if ua < 0 or fa < 0 or hd < 0:
		return
	var rest_ua := rig_skeleton.get_bone_global_rest(ua)
	var rest_fa := rig_skeleton.get_bone_global_rest(fa)
	var rest_hd := rig_skeleton.get_bone_global_rest(hd)
	var l1 := (rest_fa.origin - rest_ua.origin).length()
	var l2 := (rest_hd.origin - rest_fa.origin).length()
	var d1_local := rest_ua.basis.orthonormalized().inverse() * (rest_fa.origin - rest_ua.origin)
	var d2_local := rest_fa.basis.orthonormalized().inverse() * (rest_hd.origin - rest_fa.origin)
	# Shoulder and bone frame for "no relative rotation", under the already-posed clavicle.
	var ua_parent := rig_skeleton.get_bone_global_pose(rig_skeleton.get_bone_parent(ua))
	var ua_cur := ua_parent * rig_skeleton.get_bone_rest(ua)
	var shoulder := ua_cur.origin
	var to_target := target - shoulder
	var dist := clampf(to_target.length(), absf(l1 - l2) + 0.01, (l1 + l2) * 0.995)
	var dir := to_target.normalized()
	var a := (l1 * l1 - l2 * l2 + dist * dist) / (2.0 * dist)
	var h := sqrt(maxf(l1 * l1 - a * a, 0.0))
	var pole_dir := (pole - dir * pole.dot(dir)).normalized()
	var elbow := shoulder + dir * a + pole_dir * h
	var reach_point := shoulder + dir * dist
	# Upper arm: swing its bone direction onto shoulder -> elbow.
	var b1 := ua_cur.basis.orthonormalized()
	var v1 := (b1 * d1_local).normalized()
	var g1 := Basis(Quaternion(v1, (elbow - shoulder).normalized())) * b1
	var q_ik1 := (ua_parent.basis.orthonormalized().inverse() * g1).get_rotation_quaternion()
	var q_fk1 := rig_skeleton.get_bone_pose_rotation(ua)
	rig_skeleton.set_bone_pose_rotation(ua, q_fk1.slerp(q_ik1, weight))
	# Forearm: swing its bone direction onto elbow -> hand.
	var fa_parent := rig_skeleton.get_bone_global_pose(ua)
	var fa_cur := fa_parent * rig_skeleton.get_bone_rest(fa)
	var b2 := fa_cur.basis.orthonormalized()
	var v2 := (b2 * d2_local).normalized()
	var g2 := Basis(Quaternion(v2, (reach_point - fa_cur.origin).normalized())) * b2
	var q_ik2 := (fa_parent.basis.orthonormalized().inverse() * g2).get_rotation_quaternion()
	var q_fk2 := rig_skeleton.get_bone_pose_rotation(fa)
	rig_skeleton.set_bone_pose_rotation(fa, q_fk2.slerp(q_ik2, weight))

# ---------------------------------------------------------------------------------------------
# Varynth grip
# ---------------------------------------------------------------------------------------------

func _attach_sword_to_hand() -> void:
	if not is_instance_valid(rig_skeleton) or not is_instance_valid(sword_pivot):
		return
	var hand_name := "hand." + SWORD_SIDE
	var hand_bone := int(rig_bone_idx.get(hand_name, -1))
	if hand_bone < 0:
		push_error("Could not attach Varynth: " + hand_name + " bone missing")
		return
	sword_hand_attachment = BoneAttachment3D.new()
	sword_hand_attachment.name = "VarynthHandAttachment"
	sword_hand_attachment.bone_name = hand_name
	rig_skeleton.add_child(sword_hand_attachment)
	sword_grip = Node3D.new()
	sword_grip.name = "VarynthGrip"
	sword_hand_attachment.add_child(sword_grip)
	# Move the sword's visuals under the grip. The base game keeps tweening sword_pivot (a fake blade
	# swing about its own axis); that now acts on an empty node, so the blade moves only with the hand.
	for child in sword_pivot.get_children():
		sword_pivot.remove_child(child)
		sword_grip.add_child(child)
	var pitch := deg_to_rad(GRIP_BLADE_PITCH_BIND_DEG)
	var blade_dir := Vector3(0.0, -sin(pitch), cos(pitch))
	var sword_bind_basis := Basis.looking_at(blade_dir, Vector3.UP) # sword -Z (blade) points along blade_dir
	sword_grip_local_basis = _bind_basis(hand_name).inverse() * sword_bind_basis
	sword_grip_local_origin = rig_skeleton.get_bone_global_rest(hand_bone).affine_inverse() * GRIP_CENTER_MODEL
	_update_sword_grip()
	print("KAEL_SWORD_GRIP_PASS bone=", hand_name, " local_origin=", sword_grip_local_origin)

func _update_sword_grip() -> void:
	if not is_instance_valid(sword_grip):
		return
	var hand_bone := int(rig_bone_idx.get("hand." + SWORD_SIDE, -1))
	if hand_bone < 0:
		return
	# The shader's planted-foot bob moves the skinned vertices; apply the same model-space offset here.
	var pose_basis := rig_skeleton.get_bone_global_pose(hand_bone).basis.orthonormalized()
	var bob_local := pose_basis.inverse() * Vector3(0.0, rig_bob, 0.0)
	# The sword is authored in world units; the GLB root is scaled by KAEL_GLB_SCALE, so undo that here.
	var scaled_basis := sword_grip_local_basis * Basis.from_scale(Vector3.ONE / KAEL_GLB_SCALE)
	sword_grip.transform = Transform3D(scaled_basis, sword_grip_local_origin + bob_local)

# ---------------------------------------------------------------------------------------------
# Optional screenshot run:  godot --path GodotTestProject -- --rig-capture
# Writes PNGs of the final ASCII output to user://rig_captures/ (path is printed in the log).
# ---------------------------------------------------------------------------------------------

func _capture_shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var path := ProjectSettings.globalize_path("user://rig_captures/" + shot_name + ".png")
	var error := image.save_png(path)
	print("KAEL_RIG_CAPTURE ", shot_name, " err=", error, " path=", path)

func _run_rig_capture() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://rig_captures"))
	await get_tree().create_timer(1.2).timeout
	await _capture_shot("01_idle_hands_relaxed")
	await get_tree().create_timer(1.4).timeout
	await _capture_shot("02_wrist_demo_a")
	await get_tree().create_timer(1.4).timeout
	await _capture_shot("03_wrist_demo_b")
	var saved_distance := camera_distance
	camera_distance = 1.5
	await get_tree().create_timer(0.8).timeout
	await _capture_shot("04_sword_grip_closeup")
	camera_distance = saved_distance
	await get_tree().create_timer(0.5).timeout
	attack_cooldown = 0.0
	_sword_attack()
	await get_tree().create_timer(0.08).timeout
	await _capture_shot("05_slash_anticipation")
	await get_tree().create_timer(0.12).timeout
	await _capture_shot("06_slash_strike")
	await get_tree().create_timer(0.14).timeout
	await _capture_shot("07_slash_follow_through")
	await get_tree().create_timer(1.0).timeout
	_trigger_kael_action("cast", 0.42)
	await get_tree().create_timer(0.2).timeout
	await _capture_shot("08_cast")
	await get_tree().create_timer(1.0).timeout
	_trigger_kael_action("dodge", 0.26)
	await get_tree().create_timer(0.12).timeout
	await _capture_shot("09_dodge")
	print("KAEL_RIG_CAPTURE_DONE")
	get_tree().quit()
