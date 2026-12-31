extends Control

class Crosshair extends Control:
	# Crisp pixel-art reticle: integer-aligned rects with a dark outline so it reads on any background.
	# Fixed at screen centre. Turns red and closes into brackets when aim assist has a target.
	var locked := false:
		set(value):
			if value != locked:
				locked = value
				queue_redraw()

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var u := maxi(1, roundi(size.y / 720.0))
		var t := float(u + 1)
		var half := floorf(t * 0.5)
		var c := (size * 0.5).floor() # over-the-shoulder camera: the reticle is fixed at screen centre and is where every attack aims
		var gap := float((3 if locked else 5) * u)
		var arm := float(7 * u)
		var rects: Array[Rect2] = [
			Rect2(c.x - gap - arm, c.y - half, arm, t),
			Rect2(c.x + gap, c.y - half, arm, t),
			Rect2(c.x - half, c.y - gap - arm, t, arm),
			Rect2(c.x - half, c.y + gap, t, arm),
			Rect2(c.x - half, c.y - half, t, t),
		]
		if locked:
			var rad := float(13 * u)
			var l := float(5 * u)
			for sx in [-1.0, 1.0]:
				for sy in [-1.0, 1.0]:
					var cx: float = c.x + sx * rad
					var cy: float = c.y + sy * rad
					rects.append(Rect2(cx - l if sx > 0.0 else cx, cy - half, l, t))
					rects.append(Rect2(cx - half, cy - l if sy > 0.0 else cy, t, l))
		var fill := Color(1.0, 0.36, 0.3, 1.0) if locked else Color(0.92, 0.96, 1.0, 1.0)
		for r in rects:
			draw_rect(r.grow(float(u)), Color(0.0, 0.0, 0.03, 0.85))
		for r in rects:
			draw_rect(r, fill)

class FloaterLayer extends Control:
	# Floating damage / status numbers.
	var items: Array = []

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		# Readable on snow: larger with the window, a thick dark outline and a drop shadow.
		var ui := maxf(1.0, get_viewport_rect().size.y / 720.0) * 1.3
		for entry in items:
			var d: Dictionary = entry
			var text: String = d["text"]
			var font_size: int = int(float(d["size"]) * ui)
			var color: Color = d["color"]
			var pos: Vector2 = d["pos"]
			var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
			var origin := (pos - Vector2(width * 0.5, 0.0)).round()
			var a := clampf(color.a * 1.4, 0.0, 1.0)
			draw_string(font, origin + Vector2(2, 3), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(0, 0, 0, a * 0.6))
			draw_string_outline(font, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, int(8.0 * ui / 1.3), Color(0.03, 0.02, 0.06, a))
			draw_string(font, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(color.r, color.g, color.b, a))

class HudBar extends Control:
	var max_value := 100.0
	var value := 100.0:
		set(new_value):
			value = new_value
			queue_redraw()
	var fill_color := Color.WHITE
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("#0c0c14"))
		var ratio := clampf(value / maxf(max_value, 0.001), 0.0, 1.0)
		draw_rect(Rect2(Vector2.ZERO, Vector2(size.x * ratio, size.y)), fill_color)
		draw_rect(Rect2(Vector2.ZERO, size), Color("#51465a"), false, 1.0)

# --- Kael procedural animation tunables (all feed assets/shaders/kael_skin.gdshader) ---------------------
# Angles are radians. "Model units" are GLB units: the model is 1.0 tall (1.85 m in the world, see KAEL_GLB_SCALE).
@export_group("Kael Walk / Stride")
@export var kael_stride_base_speed := 6.2 ## stride phase speed (rad/s) when barely moving
@export var kael_stride_speed_per_run := 6.5 ## extra phase speed per unit of speed ratio (sprint = ~1.45)
@export var kael_leg_swing_walk := 0.6 ## hip swing amplitude, walking
@export var kael_leg_swing_run := 1.0 ## hip swing amplitude, sprinting (Shift / dodge)
@export var kael_arm_swing_walk := 0.5 ## arm swing amplitude, walking (opposite to the legs)
@export var kael_arm_swing_run := 0.85 ## arm swing amplitude, sprinting
@export var kael_foot_lift := 0.05 ## foot lift while stepping (model units)
@export var kael_sprint_lean := 0.16 ## forward lean at full sprint
@export var kael_walk_lean := 0.03 ## forward lean while walking
@export var kael_bob_height := 0.012 ## up/down bob amplitude (model units)
@export var kael_breath_amount := 0.014 ## idle breathing (chest scale)
@export_group("Kael Cloak")
@export var kael_cloak_trail := 0.10 ## how far the hem trails behind the motion (model units)
@export var kael_cloak_flutter := 0.012 ## hem flutter while moving
@export var kael_cloak_idle_flutter := 0.006 ## hem flutter at idle
@export var kael_cloak_walk_sway := 0.012 ## extra hem swish locked to the stride
@export_group("Kael Attack Arms")
@export var kael_sword_arm_windup := 0.75 ## sword arm pulls back this far at the start of a slash
@export var kael_sword_arm_swing := 1.35 ## sword arm swings forward this far during a slash
@export var kael_combo_arm_raise := 1.7 ## both arms raised overhead for the combo finisher
@export var kael_dodge_arm_pull := 0.8 ## both arms pulled back during a dodge
@export_group("Kael Easing")
@export var kael_ease_rate := 10.0 ## k in lerp(a, b, 1 - exp(-delta * k)) for stride / lean / bob
@export var kael_action_ease_rate := 22.0 ## same, for attack / dodge arm poses
@export var kael_trail_ease_rate := 5.0 ## same, for the cloak trail
@export_group("Kael Skin Pivots (mesh space, model is 1.0 tall, faces +Z)")
@export var kael_center_x := 0.01 ## body centre line, legs split here
@export var kael_hip_height := 0.33
@export var kael_hip_z := 0.10
@export var kael_shoulder_height := 0.74
@export var kael_shoulder_x := 0.17
@export var kael_shoulder_z := 0.09
@export var kael_arm_split_x := 0.15 ## |x - centre| beyond which vertices count as arm
@export var kael_cloak_top := 0.55 ## cloak weight fades to nothing at this height
@export_group("Kael Glow")
@export var kael_rim_light_energy := 0.35
@export var kael_rim_light_range := 3.2
@export var kael_blade_light_energy := 0.35
@export var kael_blade_light_range := 2.5
@export_group("Night Sanctuary Lighting")
@export var night_ambient_energy := 0.16
@export var moonlight_energy := 2.2
@export var moonlight_shadow_distance := 60.0
@export var lantern_energy := 0.9
@export var lantern_range := 4.5
@export var glow_intensity := 0.12
@export var glow_threshold := 1.5
@export var grass_blade_count := 50000
@export_group("")

const RENDER_SIZE := Vector2i(960, 540)
const SANCTUARY_ENVIRONMENT_SCRIPT := preload("res://scripts/world/sanctuary_environment.gd")
const PLAYER_SPEED := 6.0
const ENEMY_MAX_HEALTH := 150.0

# Camera and aiming: a high-angle action-RPG follow camera (see the reference clip). The OS cursor is hidden and the
# crosshair is drawn at the mouse. Every attack, cast and dash is aimed at the ground point under the cursor (a ray
# from the cursor against the ground plane), so the crosshair, the aim point and the effect always agree.
# Over-the-shoulder third-person camera (God of War / Spider-Man style): the mouse is captured and turns the camera,
# the camera sits behind Kael and offset to his right shoulder, and the crosshair is fixed at screen centre.
const CAMERA_PITCH := 0.16
const CAMERA_DISTANCE := 3.6
const CAMERA_FOV := 62.0
const CAMERA_MIN_DISTANCE := 2.0
const CAMERA_MAX_DISTANCE := 6.0
const CAMERA_SHOULDER := 0.9 # metres to the right of Kael
const CAMERA_LIFT := 0.25 # metres above the pivot
const CAMERA_PIVOT_HEIGHT := 1.55 # pivot is around Kael's head/shoulders
const CAMERA_PITCH_MIN := -0.55 # looking up
const CAMERA_PITCH_MAX := 1.05 # looking down
const GROUND_PLANE_Y := 0.0
const Fx3D := preload("res://scripts/visual_prototype/fx3d.gd")
const AIM_MAX_RANGE := 18.0
const AIM_ASSIST_FRACTION := 0.07 # of render height; the cursor must be almost on the sentinel to snap to it

# --- Pixel FX (Leira PixelFX sheets), drawn above the ASCII pass ------------------------------------
# w/h = frame size, n = frame count, mpp = metres per sprite pixel, anchor = the pixel that is pinned to
# the world point (the caster pivot for "dir" effects, the impact point for "static" ones). "track"
# effects move along the ground from origin to target following their baked flight path ("p" per frame).
# FX timing table. Every effect is now REAL 3D (see fx3d.gd): ribbons, particles, ground rings and lights that live in the
# 3D viewport so the ASCII pass processes them. This table only keeps the TIMELINE (frames @ fps), the light envelope
# (0-99 x le) and, for travelling skills, the progress curve p[] that the gameplay hit checks use.
const FX := {
	"slash": {"n": 24, "fps": 45, "mode": "dir", "le": 1.8, "env": [26, 85, 99, 93, 85, 70, 49, 33, 18, 9, 6, 5, 4, 3, 2, 1, 1, 0, 0, 0, 0, 0, 0, 0]},
	"combo": {"n": 90, "fps": 45, "mode": "static", "le": 3.0, "env": [0, 53, 60, 59, 54, 45, 34, 22, 13, 7, 4, 2, 2, 1, 1, 1, 26, 30, 27, 24, 78, 74, 58, 47, 37, 27, 18, 12, 8, 6, 4, 3, 11, 11, 9, 13, 11, 9, 18, 22, 31, 45, 99, 85, 75, 70, 62, 61, 60, 56, 57, 54, 54, 53, 53, 50, 50, 50, 50, 49, 48, 47, 47, 46, 44, 42, 39, 36, 33, 31, 28, 26, 23, 20, 17, 13, 11, 9, 7, 5, 4, 3, 2, 1, 0, 0, 0, 0, 0, 0]},
	"whirl": {"n": 48, "fps": 36, "mode": "static", "le": 2.5, "env": [0, 8, 10, 21, 26, 29, 72, 54, 57, 44, 45, 42, 37, 99, 79, 69, 54, 47, 48, 42, 40, 87, 62, 51, 39, 29, 20, 13, 9, 7, 4, 3, 2, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]},
	"blink": {"n": 60, "fps": 60, "mode": "dir", "le": 3.0, "env": [0, 9, 15, 20, 27, 19, 14, 8, 6, 4, 11, 17, 21, 27, 20, 14, 9, 6, 5, 13, 10, 23, 23, 30, 22, 15, 10, 7, 5, 3, 12, 9, 15, 10, 35, 99, 92, 79, 68, 55, 42, 30, 21, 15, 9, 6, 4, 2, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]},
	"boomerang": {"n": 58, "fps": 36, "mode": "track", "le": 1.5, "env": [0, 24, 16, 19, 20, 18, 25, 22, 20, 99, 72, 53, 34, 30, 30, 26, 33, 28, 25, 23, 25, 29, 94, 74, 48, 36, 37, 32, 30, 26, 28, 34, 23, 15, 8, 4, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0], "p": [0.038, 0.068, 0.132, 0.228, 0.325, 0.427, 0.522, 0.606, 0.683, 0.743, 0.802, 0.838, 0.888, 0.932, 0.971, 0.995, 0.999, 0.996, 0.98, 0.958, 0.92, 0.863, 0.808, 0.746, 0.684, 0.599, 0.513, 0.419, 0.329, 0.228, 0.136, 0.072, 0.042, 0.042, 0.022, 0.008, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]},
	"wave": {"n": 57, "fps": 40, "mode": "track", "le": 3.0, "env": [0, 0, 1, 1, 2, 2, 3, 4, 5, 6, 7, 9, 9, 11, 12, 13, 13, 13, 13, 20, 15, 14, 14, 14, 14, 13, 26, 46, 48, 41, 32, 25, 20, 16, 14, 14, 14, 14, 99, 79, 61, 45, 34, 25, 18, 12, 9, 6, 4, 3, 2, 2, 2, 1, 1, 1, 0], "p": [0.072, 0.066, 0.064, 0.048, 0.031, 0.012, 0.007, 0.006, 0.006, 0.005, 0.003, 0.003, 0.004, 0.007, 0.007, 0.007, 0.005, 0.007, 0.005, 0.003, 0, 0, 0, 0, 0, 0, 0.037, 0.15, 0.199, 0.218, 0.258, 0.318, 0.4, 0.491, 0.581, 0.658, 0.729, 0.824, 0.898, 0.951, 0.956, 0.964, 0.973, 0.984, 0.995, 1, 1, 1, 1, 0.996, 0.97, 0.957, 0.945, 0.941, 0.937, 0.935, 0.935]},
	"gravity": {"n": 90, "fps": 36, "mode": "static", "le": 4.0, "env": [0, 1, 2, 4, 5, 7, 8, 10, 11, 12, 12, 12, 13, 13, 13, 13, 13, 13, 13, 13, 13, 13, 13, 12, 12, 12, 13, 13, 12, 12, 12, 12, 12, 13, 13, 12, 12, 13, 12, 12, 9, 8, 5, 99, 81, 72, 65, 60, 56, 53, 49, 45, 41, 38, 35, 33, 30, 29, 27, 26, 25, 23, 21, 22, 22, 21, 21, 20, 18, 17, 15, 12, 9, 6, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]},
	"void": {"n": 91, "fps": 36, "mode": "track", "le": 4.0, "env": [0, 3, 7, 11, 16, 20, 24, 29, 34, 37, 42, 45, 45, 44, 45, 45, 47, 50, 55, 61, 68, 63, 57, 54, 52, 52, 52, 51, 50, 50, 50, 50, 49, 49, 48, 48, 47, 59, 62, 62, 61, 58, 59, 59, 62, 57, 51, 47, 49, 56, 54, 51, 47, 46, 45, 45, 37, 29, 25, 23, 23, 18, 15, 15, 14, 14, 14, 14, 99, 88, 77, 64, 51, 40, 31, 22, 16, 12, 9, 7, 6, 4, 3, 0, 0, 0, 0, 0, 0, 0, 0], "p": [0, 0.002, 0.006, 0.009, 0.01, 0.01, 0.012, 0.014, 0.017, 0.017, 0.017, 0.018, 0.019, 0.018, 0.018, 0.017, 0.019, 0.019, 0.02, 0.025, 0.035, 0.057, 0.089, 0.131, 0.181, 0.233, 0.291, 0.353, 0.42, 0.488, 0.555, 0.619, 0.682, 0.743, 0.8, 0.853, 0.905, 0.943, 0.975, 0.988, 0.995, 0.996, 0.996, 1, 1, 1, 1, 1, 0.998, 0.998, 0.997, 0.997, 0.998, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0.998, 1, 1, 1, 1, 1, 1, 1, 0.997, 0.999, 0.999, 0.999, 0.999, 0.999, 0.999, 0.999, 0.999]},
	"arcane": {"n": 54, "fps": 36, "mode": "track", "le": 3.0, "env": [1, 2, 10, 8, 7, 17, 16, 15, 24, 22, 22, 31, 30, 29, 38, 38, 38, 38, 39, 40, 41, 42, 43, 44, 83, 69, 99, 79, 64, 93, 73, 60, 47, 83, 63, 49, 38, 66, 49, 36, 25, 17, 11, 7, 4, 3, 2, 1, 0, 0, 0, 0, 0, 0], "p": [0.002, 0.003, 0.032, 0.061, 0.085, 0.097, 0.103, 0.111, 0.123, 0.133, 0.149, 0.167, 0.187, 0.204, 0.22, 0.237, 0.278, 0.322, 0.368, 0.416, 0.468, 0.524, 0.584, 0.718, 0.824, 0.942, 0.963, 0.987, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1]},
	"hitflash": {"n": 16, "fps": 30, "mode": "static", "le": 2.4, "env": [99, 83, 40, 31, 15, 22, 20, 18, 15, 15, 15, 0, 0, 0, 0, 0]},
	"levelup": {"n": 97, "fps": 30, "mode": "static", "le": 3.0, "env": [0, 4, 7, 11, 15, 16, 18, 17, 17, 99, 93, 87, 82, 78, 75, 71, 71, 68, 66, 66, 68, 65, 63, 60, 61, 59, 59, 58, 55, 54, 51, 47, 54, 50, 44, 38, 36, 34, 32, 32, 30, 29, 29, 29, 29, 28, 27, 28, 30, 31, 31, 31, 30, 28, 27, 26, 25, 25, 25, 26, 26, 26, 27, 27, 28, 27, 27, 26, 26, 25, 24, 25, 23, 19, 19, 15, 15, 14, 11, 8, 8, 5, 3, 2, 2, 2, 1, 1, 1, 1, 2, 1, 1, 1, 1, 1, 1]},
	"soul": {"n": 97, "fps": 30, "mode": "static", "le": 2.0, "env": [2, 2, 4, 6, 8, 11, 13, 15, 18, 20, 20, 99, 92, 79, 77, 76, 70, 66, 61, 59, 55, 53, 50, 49, 48, 47, 44, 44, 44, 44, 44, 44, 44, 44, 43, 43, 43, 43, 43, 42, 42, 43, 42, 42, 42, 42, 42, 42, 41, 42, 41, 41, 41, 41, 41, 41, 40, 40, 39, 38, 37, 35, 35, 33, 30, 28, 26, 25, 22, 19, 18, 18, 19, 20, 21, 22, 22, 22, 21, 20, 19, 18, 17, 16, 14, 12, 10, 9, 6, 5, 3, 2, 1, 0, 0, 0, 0]},
	"storm": {"n": 94, "fps": 30, "mode": "static", "le": 6.0, "env": [0, 0, 2, 3, 5, 6, 7, 8, 9, 9, 9, 9, 9, 9, 9, 9, 10, 10, 12, 12, 12, 18, 17, 16, 17, 19, 18, 19, 22, 21, 23, 21, 21, 23, 22, 21, 23, 21, 23, 21, 20, 18, 17, 22, 22, 22, 22, 21, 40, 96, 89, 84, 80, 76, 73, 70, 67, 62, 97, 99, 92, 84, 73, 65, 55, 49, 43, 36, 31, 28, 24, 21, 18, 14, 9, 3, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]},
	"slam": {"n": 24, "fps": 30, "mode": "static", "le": 4.0, "env": [99, 92, 74, 54, 38, 27, 19, 14, 10, 7, 5, 4, 3, 2, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0]},
}

# --- Skill tuning ------------------------------------------------------------------------------------
# LMB slash (x2) -> 3rd consecutive click = combo finisher  |  hold LMB = whirlwind  |  Shift+LMB = blink strike
# RMB arcane missiles  |  E blade storm  |  Q boomerang  |  R energy wave  |  X gravity crush  |  Z void orb
# Set GATE_SKILLS_BY_LEVEL to true to lock skills behind the levels listed below (F2 = debug level up).
const GATE_SKILLS_BY_LEVEL := false
const SKILL_UNLOCK_LEVEL := {"combo": 1, "arcane": 1, "whirl": 2, "storm": 2, "blink": 2, "boomerang": 3, "gravity": 3, "wave": 4, "void": 5}
const SKILL_NAME := {"combo": "Combo Finisher", "arcane": "Arcane Missiles", "whirl": "Whirlwind", "storm": "Blade Storm", "blink": "Blink Strike", "boomerang": "Sword Boomerang", "gravity": "Gravity Crush", "wave": "Energy Wave", "void": "Void Orb"}
const SKILL_COOLDOWN := {"arcane": 1.1, "whirl": 5.0, "storm": 5.0, "blink": 3.0, "boomerang": 4.0, "gravity": 6.0, "wave": 6.0, "void": 9.0}
const IMPACT_FRAME := {"storm": 49, "gravity": 44, "arcane": 26, "void": 70}
const IMPACT_RADIUS := {"storm": 3.2, "gravity": 3.4, "arcane": 2.4, "void": 3.6}
const IMPACT_DAMAGE := {"storm": 65.0, "gravity": 55.0, "arcane": 40.0, "void": 62.0}
const IMPACT_NAME := {"storm": "BLADE STORM", "gravity": "GRAVITY CRUSH", "arcane": "ARCANE MISSILES", "void": "VOID ORB"}
const HOMING_RANGE := 1.8 # only homes when the aim point is already on the sentinel
const SLASH_REACH := 2.65
const SLASH_DAMAGE := 22.0
const COMBO_IMPACT_FRAME := 40
const COMBO_RADIUS := 3.3
const COMBO_DAMAGE := 55.0
const WHIRL_HOLD_TIME := 0.45
const WHIRL_TICKS := [6, 12, 18, 24, 30, 36]
const WHIRL_RADIUS := 3.1
const WHIRL_DAMAGE := 11.0
const BLINK_DISTANCE := 6.0
const BLINK_PATH_DAMAGE := 28.0
const BLINK_BURST_FRAME := 35
const BLINK_BURST_RADIUS := 3.0
const BLINK_BURST_DAMAGE := 24.0
const BOOMERANG_RANGE := 9.0
const BOOMERANG_PEAK := 16
const BOOMERANG_DAMAGE := 26.0
const WAVE_RANGE := 14.0
const WAVE_DAMAGE := 48.0
const ENEMY_ATTACK_DAMAGE := 15.0
# Sentinel melee is telegraphed: chase -> wind-up (red zone fills in) -> strike (one hit check) -> recover.
const ENEMY_CHASE := 0
const ENEMY_WINDUP := 1
const ENEMY_STRIKE := 2
const ENEMY_RECOVER := 3
const ENEMY_ATTACK_RANGE := 2.6
const ENEMY_WINDUP_TIME := 0.75
const ENEMY_RECOVER_TIME := 0.9
const ENEMY_ATTACK_COOLDOWN := 0.5
const ENEMY_STRIKE_START := -0.3 # zone starts slightly behind the sentinel's centre and runs forward
const ENEMY_STRIKE_LENGTH := 3.0
const ENEMY_STRIKE_WIDTH := 2.4
const PLAYER_IFRAMES := 0.7
const ENEMY_RESPAWN_TIME := 6.0
const DEATH_DURATION := 3.6

var render_viewport: SubViewport
var world_root: Node3D
var camera: Camera3D
var player: CharacterBody3D
var enemy: CharacterBody3D
var sword_pivot: Node3D
var hud_label: Label
var message_label: Label
var health_bar: HudBar
var enemy_health_bar: HudBar
var pause_layer: Control
var is_paused := false

var camera_yaw := 0.0
var camera_pitch := CAMERA_PITCH
var camera_distance := CAMERA_DISTANCE
var view_yaw := 0.0
var view_pitch := CAMERA_PITCH
var cam_focus := Vector3.ZERO
var cam_shake := 0.0
var cam_orbiting := false
const MOUSE_SENSITIVITY := 0.0032
var camera_dragging := false
var camera_focus_offset := Vector3.ZERO
var kael_light: OmniLight3D

var player_health := 100.0
var enemy_health := ENEMY_MAX_HEALTH
var enemy_dead := false
var attack_cooldown := 0.0
var magic_cooldown := 0.0
var combo_window := 0.0
var combo_index := 0
var dodge_time := 0.0
var dodge_cooldown := 0.0
var enemy_attack_cooldown := 0.0

var projectiles: Array[Dictionary] = []
var transient_effects: Array[Dictionary] = []
var fx_instances: Array[Dictionary] = []
var fx3d: Fx3D
var floater_layer: FloaterLayer
var floaters: Array[Dictionary] = []
var cd: Dictionary = {}
var crosshair_node: Crosshair
var aim_locked := false
var push_vel := Vector3.ZERO
var player_iframes := 0.0
const KAEL_GLB_PATH := "res://dark knight 3d model.glb"
var kael_visual: Node3D
var kael_body: Node3D
var kael_leg_l: Node3D
var kael_leg_r: Node3D
var kael_cloak: Node3D
var kael_scarf: Node3D
var kael_flame: Node3D
var kael_time := 0.0
var walk_phase := 0.0
var kael_action := ""
var kael_action_t := 0.0
var kael_action_dur := 0.0
var kael_swing_sign := 1.0
var kael_whirl_t := 0.0
# Data-driven attack poses (scripts/combat/kael_combat.gd): kael_action "atk" samples these.
var atk_arm_keys: Array = []
var atk_body_keys: Array = []
var atk_two_hand := false
var atk_gain := 1.0          # how far the body goes into the blow (kael_combat.gd sets it per move)
var atk_free := false        # a spin: the sword arm turns with the body
var atk_hand := false        # the off hand casts
const KAEL_SKIN_SHADER_PATH := "res://assets/shaders/kael_skin.gdshader"
const KAEL_GLB_SCALE := 1.85
const KAEL_SWORD_REST_POS := Vector3(0.32, 0.88, -0.24)
var kael_skin_mats: Array[ShaderMaterial] = []
# Eased skin pose values (see _animate_kael); the shader never sees raw targets.
var kk_leg := 0.0
var kk_arm := 0.0
var kk_lift := 0.0
var kk_bob_amp := 0.0
var kk_lean := 0.0
var kk_breath := 0.0
var kk_flutter := 0.0
var kk_sway := 0.0
var kk_arm_scale_a := 1.0
var kk_arm_scale_b := 1.0
var kk_pitch_a := 0.0
var kk_pitch_b := 0.0
var kk_splay_a := 0.0
var kk_splay_b := 0.0
var kk_trail := Vector2.ZERO
var enemy_visual: Node3D
var enemy_stone_mat: StandardMaterial3D
var enemy_state := ENEMY_CHASE
var enemy_state_t := 0.0
var enemy_strike_dir := Vector3(0.0, 0.0, 1.0)
var telegraph: Node3D

var player_max_health := 100.0
var level := 1
var xp := 0
var kills := 0
var damage_mult := 1.0
var cooldown_mult := 1.0
var enemy_max_health := ENEMY_MAX_HEALTH
var enemy_respawn_timer := 0.0
var enemy_stun := 0.0
var player_dead := false
var death_timer := 0.0
var hurt_flash := 0.0
var lmb_down := false
var lmb_hold := 0.0
var lmb_whirl_fired := false
var xp_bar: HudBar
var cooldown_label: Label
var death_fade: ColorRect
var hurt_overlay: ColorRect
var message_timer := 0.0

func _ready() -> void:
	randomize()
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_render_pipeline()
	_build_world()
	_build_hud()
	_build_pause_menu()
	_update_hud()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	for arg in OS.get_cmdline_user_args():
		if arg == "--selftest":
			_run_selftest()
	_show_message("WASD MOVE | MOUSE LOOK/AIM | LMB SLASH x3 COMBO | HOLD LMB WHIRLWIND | SHIFT+LMB BLINK | RMB ARCANE | E STORM | Q BOOMERANG | R WAVE | X GRAVITY | Z VOID | SPACE DODGE | WHEEL ZOOM")
	set_process(true)
	set_physics_process(true)

## The world renders into a full-resolution SubViewport shown full screen (the HUD and menus are
## Controls above it). render_viewport keeps its name: aiming, projection and tools read its size.
func _build_render_pipeline() -> void:
	render_viewport = SubViewport.new()
	render_viewport.name = "World3D"
	render_viewport.process_mode = Node.PROCESS_MODE_PAUSABLE
	render_viewport.size = RENDER_SIZE
	render_viewport.own_world_3d = true
	render_viewport.audio_listener_enable_3d = true      # a SubViewport is deaf until told otherwise: without this no 3D sound is ever heard
	render_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	render_viewport.msaa_3d = Viewport.MSAA_4X
	if RenderingServer.get_current_rendering_method() != "gl_compatibility":
		render_viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	add_child(render_viewport)

	var display := TextureRect.new()
	display.name = "WorldDisplay"
	display.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	display.texture = render_viewport.get_texture()
	display.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	display.stretch_mode = TextureRect.STRETCH_SCALE
	display.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	display.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(display)
	get_viewport().size_changed.connect(_resize_render)
	_resize_render()

func _resize_render() -> void:
	# The interface is laid out on a 1280 x 720 sheet and stretched to the window; the world must not be. It is drawn at
	# the window's own pixels (1440 lines at most), or full screen shows 720 lines blown up.
	var ds := get_viewport().get_visible_rect().size
	var win := Vector2(get_window().size)
	var k := maxf(0.25, minf(win.x / maxf(ds.x, 1.0), win.y / maxf(ds.y, 1.0)))
	if OS.get_cmdline_user_args().has("--old-res"):
		k = 1.0
	k = minf(k, maxf(1.0, 1440.0 / maxf(ds.y, 1.0)))
	render_viewport.size = Vector2i(maxi(roundi(ds.x * k), 320), maxi(roundi(ds.y * k), 180))

func _build_world() -> void:
	world_root = Node3D.new()
	world_root.name = "World"
	render_viewport.add_child(world_root)
	_build_lighting()
	_build_sanctuary_environment()
	_build_architecture()
	_build_courtyard_ground_dressing()
	_build_path_dressing()
	_build_fireflies()
	_build_crystals()
	_build_player()
	_build_enemy()
	_build_camera()
	_build_fx3d()

func _build_sanctuary_environment() -> void:
	var sanctuary := SANCTUARY_ENVIRONMENT_SCRIPT.new() as Node3D
	sanctuary.name = "LastSanctuaryEnvironment"
	world_root.add_child(sanctuary)

func _build_fx3d() -> void:
	fx3d = Fx3D.new()
	fx3d.name = "Fx3D"
	fx3d.camera = camera
	fx3d.space_provider = Callable(self, "_get_direct_space_state")
	fx3d.exclude_provider = Callable(self, "_fx_ray_exclude")
	world_root.add_child(fx3d)

func _fx_ray_exclude() -> Array[RID]:
	var out: Array[RID] = []
	if is_instance_valid(player):
		out.append(player.get_rid())
	if is_instance_valid(enemy):
		out.append(enemy.get_rid())
	return out

func _build_lighting() -> void:
	var environment := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#020306")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#2a3340")
	env.ambient_light_energy = night_ambient_energy
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color("#252c39")
	env.fog_density = 0.0075
	env.glow_enabled = true
	env.glow_intensity = glow_intensity
	env.glow_strength = 0.8
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = glow_threshold
	environment.environment = env
	world_root.add_child(environment)

	var moonlight := DirectionalLight3D.new()
	moonlight.name = "Moonlight"
	moonlight.rotation_degrees = Vector3(-34.0, -52.0, 0.0)
	moonlight.light_color = Color("#a9b8d8")
	moonlight.light_energy = moonlight_energy
	moonlight.shadow_enabled = true
	moonlight.directional_shadow_max_distance = moonlight_shadow_distance
	moonlight.shadow_blur = 0.15
	world_root.add_child(moonlight)

	# Warm amber fill near the combat area and cold cyan sanctuary glow.
	var amber := OmniLight3D.new()
	amber.name = "AmberBrazier"
	amber.light_color = Color("#ffb060")
	amber.light_energy = 0.9
	amber.omni_range = 4.5
	amber.position = Vector3(3.0, 2.5, -5.0)
	world_root.add_child(amber)
	var cyan := OmniLight3D.new()
	cyan.name = "SanctuaryGlow"
	cyan.light_color = Color("#8494b0")
	cyan.light_energy = 0.2
	cyan.omni_range = 6.0
	cyan.position = Vector3(-9.0, 3.5, -5.0)
	world_root.add_child(cyan)

func _mat(color: Color, roughness: float = 0.92, metallic: float = 0.0, emission: Color = Color.BLACK, emission_energy: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	if emission != Color.BLACK:
		material.emission_enabled = true
		material.emission = emission
		material.emission_energy_multiplier = emission_energy
	return material

func _stone(color: Color, moss: float = 0.35, course: float = 0.0, scale: float = 1.6) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load("res://assets/shaders/weathered_stone.gdshader") as Shader
	material.set_shader_parameter("base_color", color)
	material.set_shader_parameter("moss_amount", moss)
	material.set_shader_parameter("course_height", course)
	material.set_shader_parameter("noise_scale", scale)
	return material

func _roof_material(base: Color, highlight: Color) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load("res://assets/shaders/roof_tiles.gdshader") as Shader
	material.set_shader_parameter("base_color", base)
	material.set_shader_parameter("highlight_color", highlight)
	return material

func _add_box(parent: Node3D, size: Vector3, position: Vector3, material: Material, collision: bool = true, yaw: float = 0.0) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	mesh_instance.material_override = material
	mesh_instance.position = position
	mesh_instance.rotation.y = yaw
	if collision:
		var body := StaticBody3D.new()
		body.position = position
		body.rotation.y = yaw
		mesh_instance.position = Vector3.ZERO
		mesh_instance.rotation = Vector3.ZERO
		body.add_child(mesh_instance)
		var shape_node := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		shape_node.shape = shape
		body.add_child(shape_node)
		parent.add_child(body)
	else:
		parent.add_child(mesh_instance)
	return mesh_instance

func _path_x(z: float) -> float:
	return sin(z * 0.22) * 0.9

func _build_courtyard_ground_dressing() -> void:
	# The generated terrain GLB owns the landscape mesh and collision. Keep only the
	# prototype's local paving so its existing entrance and combat layout still reads.
	var slab_a := _stone(Color("#262b37"), 0.35)
	var slab_b := _stone(Color("#252d2b"), 0.6)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var z := 14.0
	var i := 0
	while z > -12.5:
		var width := rng.randf_range(1.7, 2.3)
		var depth := rng.randf_range(1.0, 1.45)
		_add_box(world_root, Vector3(width, 0.1, depth), Vector3(_path_x(z) + rng.randf_range(-0.12, 0.12), 0.04, z), slab_a if i % 3 != 1 else slab_b, false, rng.randf_range(-0.07, 0.07))
		z -= depth + 0.12
		i += 1

	# The paved combat circle is drawn by the ground shader; a broken kerb ring marks its edge.
	for ring in range(10):
		var a := TAU * float(ring) / 10.0
		_add_box(world_root, Vector3(1.1, 0.12, 0.5), Vector3(3.0 + cos(a) * 4.6, 0.06, -5.0 + sin(a) * 4.6), slab_a, false, -a)

func _add_roof(center: Vector3, width_x: float, depth_z: float, rise: float, material: Material) -> void:
	# Ridge runs along X. PrismMesh cross-section is XY extruded along Z, so rotate 90 degrees.
	var roof := MeshInstance3D.new()
	var mesh := PrismMesh.new()
	mesh.size = Vector3(depth_z, rise, width_x)
	roof.mesh = mesh
	roof.material_override = material
	roof.position = center + Vector3.UP * rise * 0.5
	roof.rotation.y = PI * 0.5
	world_root.add_child(roof)

func _build_lantern(position: Vector3, energy: float = -1.0) -> void:
	if energy < 0.0:
		energy = lantern_energy
	var stone := _stone(Color("#3a404e"), 0.3, 0.0, 3.0)
	var glow := _mat(Color("#ffb060"), 0.4, 0.0, Color("#ff9a4a"), 0.8)
	_add_box(world_root, Vector3(0.55, 0.28, 0.55), position + Vector3(0.0, 0.14, 0.0), stone)
	_add_cylinder(world_root, 0.12, 0.85, position + Vector3(0.0, 0.7, 0.0), stone)
	_add_box(world_root, Vector3(0.5, 0.12, 0.5), position + Vector3(0.0, 1.18, 0.0), stone, false)
	_add_box(world_root, Vector3(0.36, 0.36, 0.36), position + Vector3(0.0, 1.42, 0.0), glow, false)
	var cap := MeshInstance3D.new()
	var cap_mesh := PrismMesh.new()
	cap_mesh.size = Vector3(0.72, 0.34, 0.72)
	cap.mesh = cap_mesh
	cap.material_override = stone
	cap.position = position + Vector3(0.0, 1.78, 0.0)
	world_root.add_child(cap)
	var light := OmniLight3D.new()
	light.light_color = Color("#ffae50")
	light.light_energy = energy
	light.omni_range = lantern_range
	light.position = position + Vector3(0.0, 1.5, 0.0)
	world_root.add_child(light)

func _build_gravestone(position: Vector3, yaw: float, height: float) -> void:
	var stone := _stone(Color("#343a49"), 0.55, 0.0, 3.0)
	var moss := _mat(Color("#1f2d27"), 1.0)
	_add_box(world_root, Vector3(0.6, height, 0.2), position + Vector3(0.0, height * 0.5, 0.0), stone, true, yaw)
	var cap := MeshInstance3D.new()
	var cap_mesh := PrismMesh.new()
	cap_mesh.size = Vector3(0.6, 0.22, 0.2)
	cap.mesh = cap_mesh
	cap.material_override = stone
	cap.position = position + Vector3(0.0, height + 0.11, 0.0)
	cap.rotation.y = yaw
	world_root.add_child(cap)
	var patch := _add_box(world_root, Vector3(0.62, 0.18, 0.22), position + Vector3(0.0, 0.1, 0.0), moss, false, yaw)
	patch.name = "Moss"

func _build_architecture() -> void:
	var wall := _stone(Color("#3a4250"), 0.42, 0.62, 1.2)
	var wood := _mat(Color("#333138"), 0.9)
	var slate := _roof_material(Color("#11171c"), Color("#273038"))
	var ridge := _mat(Color("#414a56"), 0.72)
	var window_glow := _mat(Color("#ffb060"), 0.5, 0.0, Color("#ff9a4a"), 0.8)
	var hall_z := -18.0
	# Hall: raised plinth, steps, walls with lit windows, wooden pillars, tiered tile roofs.
	_add_box(world_root, Vector3(18.0, 0.5, 10.0), Vector3(0.0, 0.25, hall_z), _stone(Color("#444d60"), 0.35, 0.25))
	_add_box(world_root, Vector3(5.5, 0.22, 1.4), Vector3(0.0, 0.11, -12.4), _stone(Color("#566078"), 0.25))
	_add_box(world_root, Vector3(5.0, 0.42, 1.0), Vector3(0.0, 0.21, -13.1), _stone(Color("#566078"), 0.25))
	_add_box(world_root, Vector3(16.0, 3.6, 0.6), Vector3(0.0, 2.3, hall_z - 4.4), wall)
	for side in [-1.0, 1.0]:
		_add_box(world_root, Vector3(0.6, 3.6, 8.8), Vector3(side * 7.8, 2.3, hall_z), wall)
		_add_box(world_root, Vector3(5.2, 3.6, 0.6), Vector3(side * 5.2, 2.3, hall_z + 4.4), wall)
		_add_box(world_root, Vector3(1.3, 1.5, 0.1), Vector3(side * 5.2, 2.6, hall_z + 4.72), window_glow, false)
		for pillar_x in [2.7, 7.9]:
			_add_cylinder(world_root, 0.3, 3.9, Vector3(side * pillar_x, 2.45, hall_z + 5.0), wood)
	for window_x in [-4.5, 0.0, 4.5]:
		_add_box(world_root, Vector3(1.4, 1.6, 0.1), Vector3(window_x, 2.6, hall_z - 4.05), window_glow, false)
	var hall_light := OmniLight3D.new()
	hall_light.light_color = Color("#ff9d45")
	hall_light.light_energy = 0.45
	hall_light.omni_range = 7.0
	hall_light.position = Vector3(0.0, 2.4, hall_z + 1.0)
	world_root.add_child(hall_light)
	_add_roof(Vector3(0.0, 3.9, hall_z), 20.0, 11.5, 2.3, slate)
	_add_roof(Vector3(0.0, 5.9, hall_z), 13.0, 7.5, 1.9, slate)
	_add_roof(Vector3(0.0, 3.1, hall_z + 5.6), 15.5, 3.2, 0.9, slate)
	_add_box(world_root, Vector3(13.0, 0.14, 0.16), Vector3(0.0, 7.85, hall_z), ridge, false)
	_add_box(world_root, Vector3(20.0, 0.14, 0.16), Vector3(0.0, 6.2, hall_z), ridge, false)

	# Lanterns light the path and the arena edge.
	for lantern in [Vector3(-2.6, 0.0, 4.0), Vector3(2.8, 0.0, 1.0), Vector3(-3.0, 0.0, -6.0), Vector3(7.4, 0.0, -5.8), Vector3(-3.4, 0.0, -11.0), Vector3(4.0, 0.0, -11.5)]:
		_build_lantern(lantern)

	# Burial ground west of the path, and a small cluster east.
	var graves: Array[Vector4] = [
		Vector4(-6.0, 4.0, 0.3, 1.0), Vector4(-7.6, 2.6, -0.2, 0.8), Vector4(-5.3, 1.4, 0.15, 1.15),
		Vector4(-8.4, 5.4, 0.4, 0.7), Vector4(8.0, 6.0, -0.3, 0.95), Vector4(9.4, 4.4, 0.2, 0.75),
		Vector4(-9.5, -9.5, 0.1, 1.0), Vector4(-7.2, -10.4, -0.25, 0.85),
	]
	for g in graves:
		_build_gravestone(Vector3(g.x, 0.0, g.y), g.z, g.w)

	# Low boundary wall keeps the courtyard enclosed and dark at its edges.
	var edge := _stone(Color("#232834"), 0.55, 0.4, 1.0)
	_add_box(world_root, Vector3(50.0, 1.1, 0.8), Vector3(0.0, 0.55, 24.0), edge)
	_add_box(world_root, Vector3(0.8, 1.1, 50.0), Vector3(-25.0, 0.55, 0.0), edge)
	_add_box(world_root, Vector3(0.8, 1.1, 50.0), Vector3(25.0, 0.55, 0.0), edge)
	_add_box(world_root, Vector3(50.0, 1.1, 0.8), Vector3(0.0, 0.55, -25.0), edge)

func _build_shadow_pools() -> void:
	# Soft, broad ground contact pools under the tree line and old stonework.
	var material := ShaderMaterial.new()
	material.shader = load("res://assets/shaders/shadow_pool.gdshader") as Shader
	for entry in [
		[Vector3(-10.5, 0.012, -5.0), Vector2(8.5, 7.0)],
		[Vector3(-17.0, 0.012, 8.0), Vector2(7.0, 6.0)],
		[Vector3(16.0, 0.012, 12.0), Vector2(7.5, 6.5)],
		[Vector3(17.5, 0.012, -9.0), Vector2(7.0, 6.0)],
		[Vector3(0.0, 0.012, -18.0), Vector2(22.0, 13.0)],
	]:
		var pool := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = entry[1]
		pool.mesh = quad
		pool.material_override = material
		pool.position = entry[0]
		pool.rotation_degrees.x = -90.0
		pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world_root.add_child(pool)

func _add_cylinder(parent: Node3D, radius: float, height: float, position: Vector3, material: Material) -> void:
	var body := StaticBody3D.new()
	body.position = position
	var mesh_instance := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius * 0.84
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 8
	mesh_instance.mesh = mesh
	mesh_instance.material_override = material
	body.add_child(mesh_instance)
	var collision := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	collision.shape = shape
	body.add_child(collision)
	parent.add_child(body)

func _build_tree(position: Vector3, canopy_radius: float, tint: Color, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var bark := _mat(Color("#26282e"), 0.95)
	var trunk := MeshInstance3D.new()
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.16
	trunk_mesh.bottom_radius = 0.34
	trunk_mesh.height = 3.6
	trunk.mesh = trunk_mesh
	trunk.material_override = bark
	trunk.position = position + Vector3(0.0, 1.8, 0.0)
	trunk.rotation.z = 0.12
	world_root.add_child(trunk)
	var trunk_body := StaticBody3D.new()
	trunk_body.position = position + Vector3(0.0, 1.2, 0.0)
	var trunk_shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.35
	cyl.height = 2.4
	trunk_shape.shape = cyl
	trunk_body.add_child(trunk_shape)
	world_root.add_child(trunk_body)
	for b in range(4):
		var branch := MeshInstance3D.new()
		var bm := CylinderMesh.new()
		bm.top_radius = 0.05
		bm.bottom_radius = 0.12
		bm.height = canopy_radius * 1.1
		branch.mesh = bm
		branch.material_override = bark
		var a := TAU * float(b) / 4.0 + rng.randf() * 0.5
		branch.position = position + Vector3(cos(a) * canopy_radius * 0.32, 3.5 + rng.randf() * 0.4, sin(a) * canopy_radius * 0.32)
		branch.rotation = Vector3(sin(a) * 1.0, 0.0, -cos(a) * 1.0)
		world_root.add_child(branch)
	# Hanging leaves: thin tapered blades in a loose canopy.
	var leaf_mesh := PrismMesh.new()
	leaf_mesh.size = Vector3(0.18, 0.85, 0.01)
	var leaf_material := _mat(Color.WHITE, 0.8, 0.0, tint, 0.05)
	leaf_material.vertex_color_use_as_albedo = true
	leaf_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = leaf_mesh
	multimesh.instance_count = 650
	for i in range(650):
		var dir := Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-0.25, 0.8), rng.randf_range(-1.0, 1.0)).normalized()
		var pos := position + Vector3(0.0, 3.7, 0.0) + dir * canopy_radius * rng.randf_range(0.35, 1.0) * Vector3(1.0, 0.65, 1.0)
		var basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)) * Basis(Vector3.RIGHT, rng.randf_range(-0.9, 0.9)) * Basis(Vector3.FORWARD, rng.randf_range(-0.6, 0.6))
		basis = basis.scaled(Vector3.ONE * rng.randf_range(0.8, 1.4))
		multimesh.set_instance_transform(i, Transform3D(basis, pos))
		var k := rng.randf_range(0.7, 1.15)
		multimesh.set_instance_color(i, Color(tint.r * k, tint.g * k, tint.b * k))
	var leaves := MultiMeshInstance3D.new()
	leaves.name = "TreeLeaves"
	leaves.multimesh = multimesh
	leaves.material_override = leaf_material
	leaves.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	world_root.add_child(leaves)

func _build_vegetation() -> void:
	# One muted MultiMesh carpet across the field, with open path, arena, and hall approach.
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var patch_noise := FastNoiseLite.new()
	patch_noise.seed = 4
	patch_noise.frequency = 0.08
	var blade := PrismMesh.new()
	blade.size = Vector3(0.06, 1.0, 0.012)
	# Wind-swaying blades: colour is passed per instance as MultiMesh custom data (see grass_sway.gdshader).
	var grass_material := ShaderMaterial.new()
	grass_material.shader = load("res://assets/shaders/grass_sway.gdshader") as Shader
	var transforms: Array[Transform3D] = []
	var colors: Array[Color] = []
	var attempts := 0
	while transforms.size() < grass_blade_count and attempts < 50000:
		attempts += 1
		var x := rng.randf_range(-23.0, 23.0)
		var z := rng.randf_range(-23.0, 23.0)
		if z > -12.5 and z < 15.0 and absf(x - _path_x(z)) < 1.55:
			continue
		if Vector2(x - 3.0, z + 5.0).length() < 4.8:
			continue
		if z < -12.0 and absf(x) < 9.5:
			continue
		var at_edge := absf(x) > 18.5 or z > 17.5 or z < -20.5
		# Broad coverage clumped by noise, with clear path, arena, and hall zones above.
		if patch_noise.get_noise_2d(x, z) < -0.38:
			continue
		var height := rng.randf_range(0.35, 0.7)
		if z > -12.5 and z < 15.0 and absf(x - _path_x(z)) < 2.6:
			height = rng.randf_range(0.35, 0.46)
		if at_edge:
			height = rng.randf_range(0.48, 0.7)
		var tuft := rng.randi_range(2, 4)
		for blade_index in range(tuft):
			var bx := x + rng.randf_range(-0.15, 0.15)
			var bz := z + rng.randf_range(-0.15, 0.15)
			var h := height * rng.randf_range(0.75, 1.15)
			var basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)) * Basis(Vector3.RIGHT, rng.randf_range(-0.5, 0.5))
			basis = basis.scaled(Vector3(rng.randf_range(0.9, 1.3), h, 1.0))
			transforms.append(Transform3D(basis, Vector3(bx, h * 0.5, bz)))
			var tone := rng.randf_range(0.85, 1.2)
			if rng.randf() < 0.22:
				colors.append(Color(0.24 * tone, 0.38 * tone, 0.17 * tone))
			else:
				colors.append(Color(0.15 * tone, rng.randf_range(0.27, 0.36) * tone, 0.13 * tone))
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = blade
	multimesh.instance_count = transforms.size()
	for i in range(transforms.size()):
		multimesh.set_instance_transform(i, transforms[i])
		multimesh.set_instance_custom_data(i, colors[i])
	var grass := MultiMeshInstance3D.new()
	grass.name = "InstancedGrass"
	grass.multimesh = multimesh
	grass.material_override = grass_material
	grass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world_root.add_child(grass)

	# Landmark teal tree beside the path, darker trees framing the edges.
	_build_tree(Vector3(-10.5, 0.0, -5.0), 3.6, Color("#1d2f26"), 3)
	_build_tree(Vector3(-17.0, 0.0, 8.0), 3.0, Color("#1d2f26"), 5)
	_build_tree(Vector3(16.0, 0.0, 12.0), 3.2, Color("#1d2f26"), 9)
	_build_tree(Vector3(17.5, 0.0, -9.0), 3.0, Color("#1d2f26"), 11)


func _build_path_dressing() -> void:
	# Kerb stones along the path and two broken pillars give the middle ground structure.
	var rng := RandomNumberGenerator.new()
	rng.seed = 33
	var kerb_material := _stone(Color("#333948"), 0.5, 0.0, 4.0)
	var kerb_mesh := BoxMesh.new()
	kerb_mesh.size = Vector3(0.34, 0.2, 0.34)
	var kerb_transforms: Array[Transform3D] = []
	var z := 13.0
	while z > -12.0:
		for side in [-1.0, 1.0]:
			if rng.randf() < 0.55:
				var basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU))
				basis = basis.scaled(Vector3(rng.randf_range(0.7, 1.5), rng.randf_range(0.7, 1.6), rng.randf_range(0.7, 1.4)))
				kerb_transforms.append(Transform3D(basis, Vector3(_path_x(z) + side * rng.randf_range(1.45, 1.85), 0.08, z + rng.randf_range(-0.3, 0.3))))
		z -= 0.85
	var kerb_multimesh := MultiMesh.new()
	kerb_multimesh.transform_format = MultiMesh.TRANSFORM_3D
	kerb_multimesh.mesh = kerb_mesh
	kerb_multimesh.instance_count = kerb_transforms.size()
	for i in range(kerb_transforms.size()):
		kerb_multimesh.set_instance_transform(i, kerb_transforms[i])
	var kerbs := MultiMeshInstance3D.new()
	kerbs.name = "PathKerbStones"
	kerbs.multimesh = kerb_multimesh
	kerbs.material_override = kerb_material
	world_root.add_child(kerbs)

	var pillar_material := _stone(Color("#373d4c"), 0.5, 0.5, 1.5)
	for pillar in [Vector4(-4.8, -8.4, 1.9, 0.0), Vector4(9.6, -1.4, 1.2, 0.5)]:
		var base := Vector3(pillar.x, 0.0, pillar.y)
		_add_cylinder(world_root, 0.46, pillar.z, base + Vector3(0.0, pillar.z * 0.5, 0.0), pillar_material)
		_add_box(world_root, Vector3(0.62, 0.22, 0.62), base + Vector3(0.0, 0.11, 0.0), pillar_material, false, pillar.w)
		_add_box(world_root, Vector3(0.5, 0.3, 0.4), base + Vector3(0.7, 0.15, 0.3), pillar_material, false, 0.6 + pillar.w)
		_add_box(world_root, Vector3(0.36, 0.22, 0.3), base + Vector3(-0.55, 0.11, 0.55), pillar_material, false, -0.4)

func _build_fireflies() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 55
	var mote := SphereMesh.new()
	mote.radius = 0.035
	mote.height = 0.07
	mote.radial_segments = 6
	mote.rings = 3
	var material := ShaderMaterial.new()
	material.shader = load("res://assets/shaders/firefly.gdshader") as Shader
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mote
	multimesh.instance_count = 46
	for i in range(46):
		var position := Vector3(rng.randf_range(-14.0, 14.0), rng.randf_range(0.5, 2.3), rng.randf_range(-12.0, 12.0))
		multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, position))
	var fireflies := MultiMeshInstance3D.new()
	fireflies.name = "Fireflies"
	fireflies.multimesh = multimesh
	fireflies.material_override = material
	fireflies.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world_root.add_child(fireflies)

func _build_crystals() -> void:
	var crystal_material := _mat(Color("#2a5a78"), 0.24, 0.18, Color("#40d0ff"), 1.0)
	for position in [Vector3(-8.2, 0.7, -3.6), Vector3(-9.0, 0.5, -7.0), Vector3(12.0, 0.6, -14.0)]:
		var crystal := MeshInstance3D.new()
		var mesh := PrismMesh.new()
		mesh.size = Vector3(0.55, 1.4, 0.55)
		crystal.mesh = mesh
		crystal.material_override = crystal_material
		crystal.position = position
		crystal.rotation = Vector3(0.0, randf_range(0.0, TAU), randf_range(-0.2, 0.2))
		world_root.add_child(crystal)
		var light := OmniLight3D.new()
		light.position = position
		light.light_color = Color("#69778f")
		light.light_energy = 0.12
		light.omni_range = 3.0
		world_root.add_child(light)

func _box(parent: Node3D, size: Vector3, position: Vector3, material: Material, rotation_deg: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var instance := _part(parent, mesh, material, position)
	instance.rotation_degrees = rotation_deg
	return instance

func _limb(parent: Node3D, from: Vector3, to: Vector3, r_from: float, r_to: float, material: Material, sides: int = 6) -> MeshInstance3D:
	# A short faceted frustum stretched between two points: arms, legs and spikes without smooth tubes.
	var cyl := CylinderMesh.new()
	var d := to - from
	var length := maxf(d.length(), 0.001)
	cyl.height = length
	cyl.bottom_radius = r_from
	cyl.top_radius = r_to
	cyl.radial_segments = sides
	cyl.rings = 1
	var node := _part(parent, cyl, material, (from + to) * 0.5)
	var dir := d / length
	var axis := Vector3.UP.cross(dir)
	if axis.length() > 0.0001:
		node.basis = Basis(axis.normalized(), Vector3.UP.angle_to(dir))
	elif dir.y < 0.0:
		node.rotation.x = PI
	return node

func _cloak_mesh(top_half_width: float, hem_half_width: float, height: float, depth_top: float, depth_hem: float, ragged: float) -> ArrayMesh:
	# Draped mantle: a curved sheet that wraps forward at the edges and ends in a torn, uneven hem.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols := 10
	var rows := 6
	var grid: Array = []
	for r in range(rows + 1):
		var v := float(r) / float(rows)
		var row: Array = []
		for c in range(cols + 1):
			var u := float(c) / float(cols) * 2.0 - 1.0
			var x := u * lerpf(top_half_width, hem_half_width, v)
			var wrap := pow(absf(u), 2.2) * lerpf(0.2, 0.46, v)
			var z := lerpf(depth_top, depth_hem, v) - wrap
			var drop := height * v
			if r == rows:
				var tear := 0.5 + 0.5 * sin(float(c) * 2.4 + 0.8)
				drop -= ragged * tear * (1.0 if c % 2 == 0 else 0.4)
			row.append(Vector3(x, -drop, z))
		grid.append(row)
	for r in range(rows):
		for c in range(cols):
			var a: Vector3 = grid[r][c]
			var b: Vector3 = grid[r][c + 1]
			var d: Vector3 = grid[r + 1][c + 1]
			var e: Vector3 = grid[r + 1][c]
			st.add_vertex(a)
			st.add_vertex(b)
			st.add_vertex(d)
			st.add_vertex(a)
			st.add_vertex(d)
			st.add_vertex(e)
	st.generate_normals()
	return st.commit()

func _glow_ring(parent: Node3D, inner: float, outer: float, position: Vector3, material: Material, squash: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var torus := TorusMesh.new()
	torus.inner_radius = inner
	torus.outer_radius = outer
	torus.rings = 20
	torus.ring_segments = 8
	var ring := _part(parent, torus, material, position)
	ring.scale = squash
	return ring

func _load_kael_glb() -> Node3D:
	if ResourceLoader.exists(KAEL_GLB_PATH, "PackedScene"):
		var packed := load(KAEL_GLB_PATH) as PackedScene
		if packed != null:
			var inst := packed.instantiate() as Node3D
			if inst != null:
				return inst
	if not FileAccess.file_exists(KAEL_GLB_PATH):
		return null
	var bytes := FileAccess.get_file_as_bytes(KAEL_GLB_PATH)
	if bytes.is_empty():
		return null
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_buffer(bytes, "", state) != OK:
		return null
	return doc.generate_scene(state)

func _tune_kael_glb_materials(root: Node3D) -> void:
	# Keep the static GLB and its animation shader, but split its texture into dark armor, maroon cloth,
	# warm face and near-black hair regions so the ASCII pass preserves character identity.
	var skin_shader := load(KAEL_SKIN_SHADER_PATH) as Shader
	kael_skin_mats.clear()
	for child in root.find_children("*", "MeshInstance3D", true, false):
		var mi := child as MeshInstance3D
		if mi.mesh == null:
			continue
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		mi.extra_cull_margin = 0.5 # vertices move in the shader, so the static AABB is not exact
		for surf in mi.mesh.get_surface_count():
			var base_mat := mi.get_active_material(surf)
			if base_mat is StandardMaterial3D:
				var src := base_mat as StandardMaterial3D
				if skin_shader != null and src.albedo_texture != null:
					var sm := ShaderMaterial.new()
					sm.shader = skin_shader
					sm.set_shader_parameter("albedo_tex", src.albedo_texture)
					if src.normal_texture != null:
						sm.set_shader_parameter("normal_tex", src.normal_texture)
					mi.set_surface_override_material(surf, sm)
					kael_skin_mats.append(sm)
				else:
					# Fallback (shader or texture missing): retain a dark steel reading.
					var m := src.duplicate() as StandardMaterial3D
					m.metallic = 0.2
					m.roughness = 0.6
					m.albedo_color = Color("#29303d")
					m.emission_enabled = false
					mi.set_surface_override_material(surf, m)

func _build_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Kael"
	player.position = Vector3(0.0, 1.0, 5.0)
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.38
	capsule.height = 1.8
	collision.shape = capsule
	player.add_child(collision)

	var glow := _mat(Color("#7ee0ff"), 0.2, 0.0, Color("#4fd0ff"), 1.0)
	var wrap := _mat(Color("#3a4a78"), 0.92)

	# Feet-anchored visual pivot so walking lean, slash twists, and squash/stretch pivot from the floor.
	kael_visual = Node3D.new()
	kael_visual.name = "KaelModel"
	kael_visual.position = Vector3(0.0, -0.90, 0.0)
	player.add_child(kael_visual)

	# Soft contact shadow under the feet: without it a character on dark ground reads as hovering.
	var shadow_grad := Gradient.new()
	shadow_grad.set_color(0, Color(0.0, 0.0, 0.0, 0.75))
	shadow_grad.set_color(1, Color(0.0, 0.0, 0.0, 0.0))
	var shadow_tex := GradientTexture2D.new()
	shadow_tex.gradient = shadow_grad
	shadow_tex.fill = GradientTexture2D.FILL_RADIAL
	shadow_tex.fill_from = Vector2(0.5, 0.5)
	shadow_tex.fill_to = Vector2(0.5, 0.0)
	shadow_tex.width = 64
	shadow_tex.height = 64
	var shadow_mat := StandardMaterial3D.new()
	shadow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shadow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shadow_mat.albedo_texture = shadow_tex
	shadow_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var shadow_plane := PlaneMesh.new()
	shadow_plane.size = Vector2(1.5, 1.5)
	var kael_shadow := MeshInstance3D.new()
	kael_shadow.name = "KaelContactShadow"
	kael_shadow.mesh = shadow_plane
	kael_shadow.material_override = shadow_mat
	kael_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	kael_shadow.position = Vector3(0.0, -0.885, 0.0)
	player.add_child(kael_shadow)

	kael_body = Node3D.new()
	kael_body.name = "KaelBody"
	kael_visual.add_child(kael_body)

	var glb_scene := _load_kael_glb()
	if glb_scene != null:
		glb_scene.name = "DarkKnightMesh"
		glb_scene.scale = Vector3.ONE if get("kael_model") != null else Vector3(1.85, 1.85, 1.85)
		glb_scene.rotation.y = PI # GLB faces +Z; rotate PI so Kael faces -Z forward away from the camera.
		if get("kael_model") == null:
			_tune_kael_glb_materials(glb_scene)
		kael_body.add_child(glb_scene)
		if get("kael_model") == null:
			_add_kael_signature_details()
	else:
		# Fallback procedural mesh if the GLB file is missing.
		var robe := _mat(Color("#c4d4ee"), 0.9, 0.0, Color("#2a4a80"), 0.35)
		robe.cull_mode = BaseMaterial3D.CULL_DISABLED
		var robe_dark := _mat(Color("#6578a6"), 0.9, 0.0, Color("#1c3366"), 0.3)
		robe_dark.cull_mode = BaseMaterial3D.CULL_DISABLED
		var cloth := _mat(Color("#8fa3cc"), 0.92)
		var void_face := _mat(Color("#070a14"), 0.9)
		var visual := Node3D.new()
		visual.position = Vector3(0.0, 0.90, 0.0)
		kael_body.add_child(visual)
		for side in [-1.0, 1.0]:
			var pivot := Node3D.new()
			pivot.position = Vector3(side * 0.12, -0.26, 0.0)
			visual.add_child(pivot)
			_limb(pivot, Vector3(0.0, 0.0, 0.0), Vector3(0.0, -0.3, -0.03), 0.11, 0.09, cloth, 6)
			_limb(pivot, Vector3(0.0, -0.3, -0.03), Vector3(0.0, -0.56, 0.02), 0.09, 0.065, wrap, 6)
			_box(pivot, Vector3(0.14, 0.1, 0.3), Vector3(0.0, -0.58, -0.06), wrap)
			if side < 0.0:
				kael_leg_l = pivot
			else:
				kael_leg_r = pivot
		_box(visual, Vector3(0.4, 0.32, 0.24), Vector3(0.0, 0.2, 0.0), robe)
		var head := _part(visual, SphereMesh.new(), void_face, Vector3(0.0, 0.6, -0.01))
		(head.mesh as SphereMesh).radius = 0.14
		(head.mesh as SphereMesh).height = 0.28
		var hat := _part(visual, CylinderMesh.new(), robe_dark, Vector3(0.0, 0.86, 0.0))
		(hat.mesh as CylinderMesh).top_radius = 0.03
		(hat.mesh as CylinderMesh).bottom_radius = 0.46
		(hat.mesh as CylinderMesh).height = 0.22
		kael_scarf = Node3D.new()
		kael_scarf.position = Vector3(0.1, 0.46, 0.12)
		visual.add_child(kael_scarf)
		kael_cloak = Node3D.new()
		kael_cloak.position = Vector3(0.0, 0.44, 0.13)
		visual.add_child(kael_cloak)

	# Varynth: dark steel memory blade with a restrained violet edge and readable profile.
	sword_pivot = Node3D.new()
	sword_pivot.name = "VarynthPivot"
	sword_pivot.position = KAEL_SWORD_REST_POS
	sword_pivot.rotation = Vector3(-0.26, 0.14, 0.0)
	kael_body.add_child(sword_pivot)
	var steel := _mat(Color("#767489"), 0.3, 0.45, Color("#613b83"), 0.35)
	var gold := _mat(Color("#8d759a"), 0.35, 0.65)
	var grip := _part(sword_pivot, CylinderMesh.new(), wrap, Vector3(0.0, 0.0, 0.0))
	(grip.mesh as CylinderMesh).top_radius = 0.022
	(grip.mesh as CylinderMesh).bottom_radius = 0.022
	(grip.mesh as CylinderMesh).height = 0.22
	grip.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	var pommel := _part(sword_pivot, SphereMesh.new(), glow, Vector3(0.0, 0.0, 0.13))
	(pommel.mesh as SphereMesh).radius = 0.036
	(pommel.mesh as SphereMesh).height = 0.072
	var guard := _part(sword_pivot, CylinderMesh.new(), gold, Vector3(0.0, 0.0, -0.13))
	(guard.mesh as CylinderMesh).top_radius = 0.085
	(guard.mesh as CylinderMesh).bottom_radius = 0.085
	(guard.mesh as CylinderMesh).height = 0.022
	var blade := _part(sword_pivot, BoxMesh.new(), steel, Vector3(0.0, 0.0, -0.56))
	(blade.mesh as BoxMesh).size = Vector3(0.085, 0.034, 0.84)
	var tip := _part(sword_pivot, PrismMesh.new(), steel, Vector3(0.0, 0.0, -1.04))
	(tip.mesh as PrismMesh).size = Vector3(0.065, 0.15, 0.024)
	tip.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	kael_flame = Node3D.new()
	kael_flame.position = Vector3(0.0, 0.0, -0.58)
	sword_pivot.add_child(kael_flame)
	var flame_mat := StandardMaterial3D.new()
	flame_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flame_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flame_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	flame_mat.albedo_color = Color(0.58, 0.20, 0.86, 0.20)
	var flame_box := BoxMesh.new()
	flame_box.size = Vector3(0.025, 0.025, 0.88)
	_part(kael_flame, flame_box, flame_mat, Vector3.ZERO)
	for i in range(4):
		var tongue := _part(kael_flame, PrismMesh.new(), flame_mat, Vector3(0.0, 0.025, -0.36 + float(i) * 0.22))
		(tongue.mesh as PrismMesh).size = Vector3(0.03, 0.07 - float(i % 2) * 0.02, 0.04)
	var blade_light := OmniLight3D.new()
	blade_light.light_color = Color("#8c46c2")
	blade_light.light_energy = kael_blade_light_energy
	blade_light.omni_range = kael_blade_light_range
	blade_light.position = Vector3(0.0, 0.1, -0.7)
	sword_pivot.add_child(blade_light)

	kael_light = OmniLight3D.new()
	kael_light.name = "KaelRimLight"
	kael_light.light_color = Color("#b18ac9")
	kael_light.light_energy = kael_rim_light_energy
	kael_light.omni_range = kael_rim_light_range
	kael_light.position = Vector3(0.0, 1.35, 0.85)
	player.add_child(kael_light)
	world_root.add_child(player)

func _add_kael_signature_details() -> void:
	# Small, unlit silhouette spikes frame the head so dark hair survives the ASCII downsample.
	var hair_mat := _mat(Color("#17131e"), 0.82)
	var hair_root := Node3D.new()
	hair_root.name = "KaelMessyHair"
	hair_root.position = Vector3(0.0, 1.57, -0.02)
	kael_body.add_child(hair_root)
	for spec in [
		[Vector3(-0.075, 0.02, -0.012), Vector3(0.12, 0.19, 0.12), Vector3(-18.0, 0.0, -18.0)],
		[Vector3(-0.025, 0.045, 0.0), Vector3(0.13, 0.22, 0.13), Vector3(-12.0, 0.0, -5.0)],
		[Vector3(0.035, 0.025, -0.01), Vector3(0.12, 0.18, 0.12), Vector3(-20.0, 0.0, 10.0)],
		[Vector3(0.085, 0.005, -0.015), Vector3(0.11, 0.16, 0.11), Vector3(-8.0, 0.0, 22.0)],
		[Vector3(-0.12, -0.02, -0.005), Vector3(0.10, 0.13, 0.11), Vector3(-15.0, 0.0, -34.0)],
		[Vector3(0.12, -0.025, -0.01), Vector3(0.10, 0.14, 0.11), Vector3(-10.0, 0.0, 34.0)],
	]:
		var spike := MeshInstance3D.new()
		var mesh := PrismMesh.new()
		mesh.size = spec[1]
		spike.mesh = mesh
		spike.material_override = hair_mat
		spike.position = spec[0]
		spike.rotation_degrees = spec[2]
		hair_root.add_child(spike)
	# A restrained violet chest crystal: flat faces and a dark bezel give it shape without a bloom cloud.
	var bezel_mat := _mat(Color("#241a2b"), 0.42, 0.25)
	var bezel := MeshInstance3D.new()
	var bezel_mesh := BoxMesh.new()
	bezel_mesh.size = Vector3(0.20, 0.25, 0.055)
	bezel.mesh = bezel_mesh
	bezel.material_override = bezel_mat
	bezel.position = Vector3(0.0, 1.22, -0.21)
	kael_body.add_child(bezel)
	var crystal_mat := _mat(Color("#9d55ce"), 0.28, 0.1, Color("#762aa5"), 0.22)
	var crystal := MeshInstance3D.new()
	var crystal_mesh := PrismMesh.new()
	crystal_mesh.size = Vector3(0.105, 0.16, 0.07)
	crystal.mesh = crystal_mesh
	crystal.material_override = crystal_mat
	crystal.position = Vector3(0.0, 1.22, -0.25)
	crystal.rotation_degrees.z = 45.0
	kael_body.add_child(crystal)

## Samples a key track [[p, v1..vn, (ease)], ...] at progress p. ease (optional last value on
## arm keys): 0 smooth, 1 accelerate into the key (strikes), 2 decelerate into it.
func _atk_sample(keys: Array, p: float, n: int, eased: bool) -> Array:
	if keys.is_empty():
		return []
	for i in range(keys.size() - 1):
		var a: Array = keys[i]
		var b: Array = keys[i + 1]
		var p1 := float(b[0])
		if p <= p1:
			var p0 := float(a[0])
			var u := clampf((p - p0) / maxf(p1 - p0, 0.0001), 0.0, 1.0)
			var t := smoothstep(0.0, 1.0, u)
			if eased and b.size() > n + 1:
				match int(b[n + 1]):
					1:
						t = u * u
					2:
						t = 1.0 - (1.0 - u) * (1.0 - u)
			var out: Array = []
			for j in range(1, n + 1):
				out.append(lerpf(float(a[j]), float(b[j]), t))
			return out
	var last: Array = keys[keys.size() - 1]
	return last.slice(1, n + 1)

func _trigger_kael_action(action: String, dur: float, swing_sign: float = 1.0) -> void:
	kael_action = action
	kael_action_t = 0.0
	kael_action_dur = dur
	kael_swing_sign = swing_sign

func _animate_kael(delta: float, speed_ratio: float) -> void:
	if not is_instance_valid(kael_visual):
		return
	kael_time += delta
	if is_instance_valid(kael_flame):
		kael_flame.scale = Vector3(1.0 + 0.18 * sin(kael_time * 23.0), 1.0 + 0.2 * sin(kael_time * 31.0 + 1.0), 1.0 + 0.05 * sin(kael_time * 17.0))
	var run := clampf(speed_ratio, 0.0, 1.7)
	var moving := run > 0.08
	var sprint := clampf((run - 1.05) / 0.4, 0.0, 1.0) # 0 = walking .. 1 = Shift sprint / dodge
	var gait := minf(run, 1.0) # fades the stride out at very low speed
	if moving:
		walk_phase = fposmod(walk_phase + delta * (kael_stride_base_speed + run * kael_stride_speed_per_run), TAU)
	var ease_k := 1.0 - exp(-delta * 16.0) # action-driven body twist
	var pose_k := 1.0 - exp(-delta * kael_ease_rate) # stride / lean / bob
	var action_k := 1.0 - exp(-delta * kael_action_ease_rate) # arm poses
	var trail_k := 1.0 - exp(-delta * kael_trail_ease_rate)

	# Clean whole-body locomotion + subtle cloak-hem wind flutter (no aggressive mesh-slicing on unrigged GLB).
	var target_y := 0.0 # vertical bob now comes from the planted-foot bob in the skin shader (see bob_now below)
	var target_rx := -0.12 * minf(run, 1.25) if moving else 0.0
	var target_ry := cos(walk_phase) * 0.05 * gait if moving else 0.0
	var target_rz := sin(walk_phase) * 0.03 * gait if moving else sin(kael_time * 1.4) * 0.014
	var target_scale := Vector3.ONE
	var sw_rx := -0.26 + (sin(walk_phase) * 0.08 * gait if moving else sin(kael_time * 2.0) * 0.025)
	var sw_rz := 0.0

	# Real limb motion: the skin shader swings the legs from the hips and the arms from the shoulders.
	var leg_t := lerpf(kael_leg_swing_walk, kael_leg_swing_run, sprint) * gait if moving else 0.0
	var arm_t := lerpf(kael_arm_swing_walk, kael_arm_swing_run, sprint) * gait if moving else 0.0
	var lift_t := kael_foot_lift * (1.0 + 0.6 * sprint) * gait if moving else 0.0
	var bob_t := kael_bob_height * (1.0 + 0.6 * sprint) * gait if moving else 0.0
	var breath_t := 0.0 if moving else kael_breath_amount
	var flutter_t := 0.008 if moving else 0.004
	var sway_t := 0.008 * gait if moving else 0.0
	var scale_a_t := 1.0 # off-hand arm swings freely
	var scale_b_t := 0.25 # sword arm mostly stays with the sword (the sword is not skinned to the arm)
	var pitch_a_t := 0.0
	var pitch_b_t := 0.0
	var splay_a_t := 0.0
	var splay_b_t := 0.0

	# Procedural action overrides for hitting, combo slam, whirlwind, casting, dodge, and hurt
	if kael_whirl_t > 0.0:
		kael_whirl_t = maxf(0.0, kael_whirl_t - delta)
		target_rx = -0.20
		target_rz = 0.08
		target_scale = Vector3(1.06, 0.94, 1.06)
		sw_rx = 0.0
		sw_rz = 0.15
		scale_a_t = 0.0
		scale_b_t = 0.0
		pitch_a_t = 0.2
		pitch_b_t = 0.5
		splay_a_t = 0.9
		splay_b_t = 0.9
	elif kael_action != "":
		kael_action_t += delta
		var p := clampf(kael_action_t / maxf(kael_action_dur, 0.01), 0.0, 1.0)
		if p >= 1.0:
			kael_action = ""
		else:
			match kael_action:
				"slash":
					# Quick windup -> sharp twist & lunge -> settle. The sword arm pulls back, swings through, returns.
					scale_a_t = 0.3
					scale_b_t = 0.0
					if p < 0.25:
						var u := p / 0.25
						target_ry = lerpf(0.0, kael_swing_sign * 0.52, u)
						target_rx = lerpf(0.0, 0.10, u)
						target_scale = Vector3(1.03, 0.95, 1.03)
						pitch_b_t = lerpf(0.0, -kael_sword_arm_windup, u)
						pitch_a_t = lerpf(0.0, 0.3, u)
					elif p < 0.60:
						var u := (p - 0.25) / 0.35
						target_ry = lerpf(kael_swing_sign * 0.52, -kael_swing_sign * 0.58, u)
						target_rx = -0.24
						target_rz = -kael_swing_sign * 0.14
						target_y += sin(u * PI) * 0.07
						target_scale = Vector3(0.95, 1.05, 1.08)
						pitch_b_t = lerpf(-kael_sword_arm_windup, kael_sword_arm_swing, u)
						pitch_a_t = lerpf(0.3, -0.35, u)
						splay_b_t = 0.35 * sin(u * PI)
					else:
						var u := (p - 0.60) / 0.40
						target_ry = lerpf(-kael_swing_sign * 0.58, 0.0, u)
						target_rx = lerpf(-0.24, 0.0, u)
						target_rz = lerpf(-kael_swing_sign * 0.14, 0.0, u)
						pitch_b_t = lerpf(kael_sword_arm_swing, 0.0, u)
						pitch_a_t = lerpf(-0.35, 0.0, u)
				"combo":
					# Heavy coiled windup -> overhead slam at ~0.88s (COMBO_IMPACT_FRAME = 40 @ 45fps) -> follow-through
					scale_a_t = 0.0
					scale_b_t = 0.0
					if p < 0.55:
						var u := p / 0.55
						target_rx = lerpf(0.0, 0.24, u)
						target_ry = lerpf(0.0, 0.72, u)
						target_scale = Vector3(1.05, lerpf(1.0, 0.90, u), 1.05)
						sw_rx = lerpf(-0.32, 1.25, u)
						pitch_b_t = lerpf(0.0, kael_combo_arm_raise, u)
						pitch_a_t = lerpf(0.0, kael_combo_arm_raise * 0.85, u)
					elif p < 0.78:
						var u := (p - 0.55) / 0.23
						target_rx = lerpf(0.24, -0.34, u)
						target_ry = lerpf(0.72, -0.62, u)
						target_y += sin(u * PI) * 0.14
						target_scale = Vector3(1.08, 0.92, 1.08)
						sw_rx = lerpf(1.25, -0.65, u)
						pitch_b_t = lerpf(kael_combo_arm_raise, 0.35, u)
						pitch_a_t = lerpf(kael_combo_arm_raise * 0.85, 0.3, u)
					else:
						var u := (p - 0.78) / 0.22
						target_rx = lerpf(-0.34, 0.0, u)
						target_ry = lerpf(-0.62, 0.0, u)
						sw_rx = lerpf(-0.65, -0.32, u)
						pitch_b_t = lerpf(0.35, 0.0, u)
						pitch_a_t = lerpf(0.3, 0.0, u)
				"atk":
					var bk := _atk_sample(atk_body_keys, p, 5, false)
					if bk.size() == 5:
						target_rx = float(bk[0]) * atk_gain
						target_ry = float(bk[1]) * atk_gain
						target_rz = float(bk[2]) * atk_gain
						target_y += float(bk[3])
						var sq := float(bk[4])
						target_scale = Vector3(1.0 - sq * 0.5, 1.0 + sq, 1.0 - sq * 0.5)
					scale_a_t = 0.0
					scale_b_t = 0.0
					pitch_a_t = 0.0 if atk_two_hand else 0.35
					splay_a_t = 0.0 if atk_two_hand else 0.45
				"cast":
					var arc := sin(p * PI)
					target_rx = 0.16 * arc
					target_y += 0.08 * arc
					target_scale = Vector3(1.0 - 0.04 * arc, 1.0 + 0.05 * arc, 1.0 - 0.04 * arc)
					sw_rx = -0.32 + 0.85 * arc
					scale_a_t = 0.2
					scale_b_t = 0.0
					pitch_a_t = 1.1 * arc
					pitch_b_t = 1.1 * arc
					splay_a_t = 0.2 * arc
					splay_b_t = 0.2 * arc
				"dodge":
					var arc := sin(p * PI)
					target_rx = -0.32 * arc
					target_y += 0.05 * arc
					target_scale = Vector3(1.0 - 0.06 * arc, 1.0 - 0.10 * arc, 1.0 + 0.14 * arc)
					scale_a_t = 0.0
					scale_b_t = 0.0
					pitch_a_t = -kael_dodge_arm_pull * arc
					pitch_b_t = -kael_dodge_arm_pull * arc
					splay_a_t = 0.1 * arc
					splay_b_t = 0.1 * arc
				"hurt":
					var arc := sin(p * PI)
					target_rx = 0.28 * arc
					target_rz = 0.12 * sin(p * TAU)
					target_scale = Vector3(1.06 * arc + (1.0 - arc), 1.0 - 0.08 * arc, 1.06 * arc + (1.0 - arc))
					pitch_a_t = -0.3 * arc
					pitch_b_t = -0.3 * arc
					splay_a_t = 0.35 * arc
					splay_b_t = 0.35 * arc

	if kael_action == "atk":
		ease_k = 1.0 - exp(-delta * 36.0)   # a blow is quicker than a stride: the body must arrive with the blade
	if is_instance_valid(kael_body):
		kael_body.position.y = lerpf(kael_body.position.y, target_y, ease_k)
		kael_body.rotation.x = lerpf(kael_body.rotation.x, target_rx, ease_k)
		kael_body.rotation.y = lerpf(kael_body.rotation.y, target_ry, ease_k)
		kael_body.rotation.z = lerpf(kael_body.rotation.z, target_rz, ease_k)
		kael_body.scale = kael_body.scale.lerp(target_scale, ease_k)

	if is_instance_valid(sword_pivot) and attack_cooldown <= 0.05 and kael_action != "slash" and kael_action != "combo":
		sword_pivot.rotation.x = lerpf(sword_pivot.rotation.x, sw_rx, ease_k)
		sword_pivot.rotation.z = lerpf(sword_pivot.rotation.z, sw_rz, ease_k)
		if kael_whirl_t > 0.0:
			sword_pivot.rotation.y = lerpf(sword_pivot.rotation.y, -1.35, ease_k)
		else:
			sword_pivot.rotation.y = lerpf(sword_pivot.rotation.y, 0.14, ease_k)

	# --- Ease subtle hem motion and push to skin shader (no limb warping) ---
	kk_leg = lerpf(kk_leg, leg_t, pose_k)
	kk_arm = lerpf(kk_arm, arm_t, pose_k)
	kk_lift = lerpf(kk_lift, lift_t, pose_k)
	kk_bob_amp = lerpf(kk_bob_amp, bob_t, pose_k)
	kk_lean = 0.0 # lean is applied to kael_body (feet-pivoted) so the sword follows it
	kk_breath = lerpf(kk_breath, breath_t, pose_k)
	kk_flutter = lerpf(kk_flutter, flutter_t, trail_k)
	kk_sway = lerpf(kk_sway, sway_t, trail_k)
	kk_arm_scale_a = lerpf(kk_arm_scale_a, scale_a_t, action_k)
	kk_arm_scale_b = lerpf(kk_arm_scale_b, scale_b_t, action_k)
	kk_pitch_a = lerpf(kk_pitch_a, pitch_a_t, action_k)
	kk_pitch_b = lerpf(kk_pitch_b, pitch_b_t, action_k)
	kk_splay_a = lerpf(kk_splay_a, splay_a_t, action_k)
	kk_splay_b = lerpf(kk_splay_b, splay_b_t, action_k)
	var trail_t := Vector2.ZERO
	if is_instance_valid(player):
		var lv: Vector3 = player.global_transform.basis.inverse() * Vector3(player.velocity.x, 0.0, player.velocity.z)
		var mv := Vector2(-lv.x, -lv.z) / PLAYER_SPEED
		trail_t = -mv.limit_length(1.2) * (kael_cloak_trail * 0.45)
	kk_trail = kk_trail.lerp(trail_t, trail_k)
	# Planted-foot bob: when the legs spread the hips sink so the feet stay on the ground; a small bounce on top.
	var spread := kk_leg * absf(sin(walk_phase))
	var bob_now := -kael_hip_height * (1.0 - cos(spread)) * lerpf(0.2, 0.45, sprint) + kk_bob_amp * absf(cos(walk_phase))
	_push_kael_skin(bob_now)

	if is_instance_valid(sword_pivot):
		# The sword is not part of the skinned mesh, so it gets the same bob (model units -> world units).
		sword_pivot.position = KAEL_SWORD_REST_POS + Vector3(0.0, bob_now * KAEL_GLB_SCALE, 0.0)

	# Fallback limb/cloak animation if procedural fallback is active
	if is_instance_valid(kael_leg_l) and is_instance_valid(kael_leg_r):
		var swing := sin(walk_phase) * 0.75 * minf(run, 1.0) if moving else 0.0
		kael_leg_l.rotation.x = lerpf(kael_leg_l.rotation.x, swing, ease_k)
		kael_leg_r.rotation.x = lerpf(kael_leg_r.rotation.x, -swing, ease_k)
	if is_instance_valid(kael_cloak) and is_instance_valid(kael_scarf):
		var cloak_target := -0.06 - minf(run, 1.2) * 0.3 + sin(kael_time * 1.7) * 0.035
		kael_cloak.rotation.x = lerpf(kael_cloak.rotation.x, cloak_target, 1.0 - exp(-delta * 7.0))
		kael_cloak.rotation.z = sin(kael_time * 1.3 + walk_phase * 0.5) * 0.03 * (0.4 + run)
		kael_scarf.rotation.x = lerpf(kael_scarf.rotation.x, -0.15 - minf(run, 1.2) * 0.9 + sin(kael_time * 3.1) * 0.08, 1.0 - exp(-delta * 9.0))

func _push_kael_skin(bob_now: float) -> void:
	for m in kael_skin_mats:
		m.set_shader_parameter("time_s", kael_time)
		m.set_shader_parameter("walk_phase", walk_phase)
		m.set_shader_parameter("leg_swing", kk_leg)
		m.set_shader_parameter("arm_swing", kk_arm)
		m.set_shader_parameter("arm_walk_scale_a", kk_arm_scale_a)
		m.set_shader_parameter("arm_walk_scale_b", kk_arm_scale_b)
		m.set_shader_parameter("arm_pitch_a", kk_pitch_a)
		m.set_shader_parameter("arm_pitch_b", kk_pitch_b)
		m.set_shader_parameter("arm_splay_a", kk_splay_a)
		m.set_shader_parameter("arm_splay_b", kk_splay_b)
		m.set_shader_parameter("foot_lift", kk_lift)
		m.set_shader_parameter("bob", bob_now)
		m.set_shader_parameter("lean", kk_lean)
		m.set_shader_parameter("breath", kk_breath)
		m.set_shader_parameter("hem_trail", kk_trail)
		m.set_shader_parameter("hem_flutter", kk_flutter)
		m.set_shader_parameter("hem_walk_sway", kk_sway)
		m.set_shader_parameter("center_x", kael_center_x)
		m.set_shader_parameter("hip_y", kael_hip_height)
		m.set_shader_parameter("hip_z", kael_hip_z)
		m.set_shader_parameter("shoulder_y", kael_shoulder_height)
		m.set_shader_parameter("shoulder_x", kael_shoulder_x)
		m.set_shader_parameter("shoulder_z", kael_shoulder_z)
		m.set_shader_parameter("arm_split_x", kael_arm_split_x)
		m.set_shader_parameter("cloak_top_y", kael_cloak_top)

func _part(parent: Node3D, mesh: Mesh, material: Material, position: Vector3) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = position
	parent.add_child(instance)
	return instance

func _build_enemy() -> void:
	enemy = CharacterBody3D.new()
	enemy.name = "Corrupted Sentinel"
	enemy.position = Vector3(3.2, 1.0, -5.0)
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.55
	capsule.height = 2.3
	collision.shape = capsule
	enemy.add_child(collision)
	enemy_visual = Node3D.new()
	enemy_visual.name = "SentinelBody"
	enemy.add_child(enemy_visual)
	var stone := _mat(Color("#4a3a5c"), 0.6, 0.35, Color("#4a1668"), 0.35)
	enemy_stone_mat = stone
	var crack := _mat(Color("#c050ff"), 0.2, 0.0, Color("#c050ff"), 3.0)
	var bone := _mat(Color("#8f8aa0"), 0.7, 0.1)
	# Hulking, hunched silhouette: broad shoulders, long arms, antlered skull.
	var torso := _part(enemy_visual, CylinderMesh.new(), stone, Vector3(0.0, 0.25, 0.0))
	(torso.mesh as CylinderMesh).top_radius = 0.55
	(torso.mesh as CylinderMesh).bottom_radius = 0.3
	(torso.mesh as CylinderMesh).height = 0.95
	var core := _part(enemy_visual, SphereMesh.new(), crack, Vector3(0.0, 0.3, -0.3))
	(core.mesh as SphereMesh).radius = 0.12
	(core.mesh as SphereMesh).height = 0.24
	var skull := _part(enemy_visual, SphereMesh.new(), bone, Vector3(0.0, 0.98, -0.12))
	(skull.mesh as SphereMesh).radius = 0.26
	(skull.mesh as SphereMesh).height = 0.5
	for side in [-1.0, 1.0]:
		var shoulder := _part(enemy_visual, SphereMesh.new(), stone, Vector3(side * 0.62, 0.65, 0.0))
		(shoulder.mesh as SphereMesh).radius = 0.3
		(shoulder.mesh as SphereMesh).height = 0.5
		var arm := _part(enemy_visual, CylinderMesh.new(), stone, Vector3(side * 0.74, 0.05, -0.1))
		(arm.mesh as CylinderMesh).top_radius = 0.16
		(arm.mesh as CylinderMesh).bottom_radius = 0.2
		(arm.mesh as CylinderMesh).height = 1.0
		var fist := _part(enemy_visual, SphereMesh.new(), bone, Vector3(side * 0.74, -0.55, -0.1))
		(fist.mesh as SphereMesh).radius = 0.22
		(fist.mesh as SphereMesh).height = 0.4
		var horn := _part(enemy_visual, PrismMesh.new(), bone, Vector3(side * 0.24, 1.38, -0.1))
		(horn.mesh as PrismMesh).size = Vector3(0.12, 0.55, 0.12)
		horn.rotation_degrees = Vector3(0.0, 0.0, -side * 24.0)
		var eye := _part(enemy_visual, SphereMesh.new(), crack, Vector3(side * 0.1, 1.02, -0.36))
		(eye.mesh as SphereMesh).radius = 0.05
		(eye.mesh as SphereMesh).height = 0.1
	var glow := OmniLight3D.new()
	glow.light_color = Color("#755b88")
	glow.light_energy = 0.3
	glow.omni_range = 3.0
	glow.position = Vector3(0.0, 0.8, -0.5)
	enemy.add_child(glow)
	world_root.add_child(enemy)

func _build_camera() -> void:
	camera = Camera3D.new()
	camera.name = "DynamicIsometricCamera"
	camera.fov = CAMERA_FOV
	camera.current = true
	world_root.add_child(camera)
	_update_camera(1.0)

func _build_hud() -> void:
	var panel := ColorRect.new()
	panel.position = Vector2(14.0, 14.0)
	panel.size = Vector2(300.0, 116.0)
	panel.color = Color(0.015, 0.02, 0.035, 0.6)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	hud_label = Label.new()
	hud_label.position = Vector2(22.0, 20.0)
	hud_label.size = Vector2(280.0, 42.0)
	hud_label.add_theme_color_override("font_color", Color("#d9d9e8"))
	hud_label.add_theme_font_size_override("font_size", 12)
	hud_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hud_label)
	health_bar = _make_hud_bar(Vector2(22.0, 64.0), Vector2(276.0, 8.0), Color("#a94760"))
	health_bar.max_value = 100.0
	health_bar.value = player_health
	add_child(health_bar)
	enemy_health_bar = _make_hud_bar(Vector2(22.0, 78.0), Vector2(276.0, 6.0), Color("#8b4aa4"))
	enemy_health_bar.max_value = ENEMY_MAX_HEALTH
	enemy_health_bar.value = enemy_health
	add_child(enemy_health_bar)
	xp_bar = _make_hud_bar(Vector2(22.0, 90.0), Vector2(276.0, 4.0), Color("#d9a441"))
	xp_bar.max_value = float(_xp_needed())
	xp_bar.value = float(xp)
	add_child(xp_bar)
	cooldown_label = Label.new()
	cooldown_label.position = Vector2(22.0, 98.0)
	cooldown_label.size = Vector2(276.0, 16.0)
	cooldown_label.add_theme_color_override("font_color", Color("#9aa3c4"))
	cooldown_label.add_theme_font_size_override("font_size", 9)
	cooldown_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cooldown_label)
	floater_layer = FloaterLayer.new()
	floater_layer.name = "FloaterLayer"
	floater_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	floater_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(floater_layer)
	crosshair_node = Crosshair.new()
	crosshair_node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	crosshair_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(crosshair_node)
	message_label = Label.new()
	message_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	message_label.offset_left = 18.0
	message_label.offset_top = -38.0
	message_label.offset_right = -18.0
	message_label.offset_bottom = -10.0
	message_label.add_theme_color_override("font_color", Color("#c4b8d7"))
	message_label.add_theme_font_size_override("font_size", 11)
	message_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(message_label)
	hurt_overlay = ColorRect.new()
	hurt_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hurt_overlay.color = Color(0.62, 0.02, 0.04, 0.0)
	hurt_overlay.material = ShaderMaterial.new()
	(hurt_overlay.material as ShaderMaterial).shader = preload("res://assets/shaders/hurt_edge.gdshader")
	hurt_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hurt_overlay)
	death_fade = ColorRect.new()
	death_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	death_fade.color = Color(0.0, 0.0, 0.02, 0.0)
	death_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(death_fade)

func _make_hud_bar(position: Vector2, bar_size: Vector2, fill_color: Color) -> HudBar:
	var bar := HudBar.new()
	bar.position = position
	bar.size = bar_size
	bar.fill_color = fill_color
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return bar

func _build_pause_menu() -> void:
	pause_layer = Control.new()
	pause_layer.name = "PauseMenu"
	pause_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_layer.visible = false
	pause_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(pause_layer)
	var dim := ColorRect.new()
	dim.color = Color(0.015, 0.01, 0.025, 0.82)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_layer.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_layer.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(380.0, 240.0)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("#15111c")
	panel_style.border_color = Color("#735783")
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(5)
	panel_style.set_content_margin(SIDE_LEFT, 24.0)
	panel_style.set_content_margin(SIDE_RIGHT, 24.0)
	panel_style.set_content_margin(SIDE_TOP, 22.0)
	panel_style.set_content_margin(SIDE_BOTTOM, 22.0)
	panel.add_theme_stylebox_override("panel", panel_style)
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	panel.add_child(column)
	var title := Label.new()
	title.text = "THE WORLD WAITS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color("#e4d9e9"))
	column.add_child(title)
	_add_pause_button(column, "RESUME", _resume_game)
	_add_pause_button(column, "RETURN TO TITLE", _return_to_title)

func _add_pause_button(parent: VBoxContainer, caption: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size.y = 42.0
	button.add_theme_font_size_override("font_size", 14)
	button.pressed.connect(callback)
	parent.add_child(button)

func _toggle_pause() -> void:
	is_paused = not is_paused
	pause_layer.visible = is_paused
	get_tree().paused = is_paused
	if is_instance_valid(crosshair_node):
		crosshair_node.visible = not is_paused
	if is_paused:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _resume_game() -> void:
	_toggle_pause()

func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _return_to_title() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/main/main_menu.tscn")

func _process(delta: float) -> void:
	if is_paused:
		return
	if is_instance_valid(message_label) and message_timer > 0.0:
		message_timer = maxf(0.0, message_timer - delta)
		message_label.modulate.a = minf(1.0, message_timer / 0.6)
	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	magic_cooldown = maxf(0.0, magic_cooldown - delta)
	combo_window = maxf(0.0, combo_window - delta)
	dodge_time = maxf(0.0, dodge_time - delta)
	dodge_cooldown = maxf(0.0, dodge_cooldown - delta)
	enemy_attack_cooldown = maxf(0.0, enemy_attack_cooldown - delta)
	enemy_stun = maxf(0.0, enemy_stun - delta)
	hurt_flash = maxf(0.0, hurt_flash - delta)
	player_iframes = maxf(0.0, player_iframes - delta)
	for skill in cd.keys():
		cd[skill] = maxf(0.0, float(cd[skill]) - delta)
	# Holding LMB turns into a whirlwind. Re-checking the real button state avoids a stuck hold after pausing.
	if lmb_down and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		lmb_down = false
	if lmb_down and not lmb_whirl_fired and not player_dead:
		lmb_hold += delta
		if lmb_hold >= WHIRL_HOLD_TIME:
			lmb_whirl_fired = true
			_cast_whirlwind()
	_update_death_and_respawn(delta)
	_update_camera(delta)
	_update_projectiles(delta)
	_update_effects(delta)
	_update_fx(delta)
	aim_locked = _enemy_aim_assisted()
	if is_instance_valid(crosshair_node):
		crosshair_node.locked = aim_locked
	if is_instance_valid(hurt_overlay):
		# The edge of the frame bleeds on the side the blow came from; the middle stays clear to fight in.
		var low := clampf(1.0 - float(player_health) / maxf(1.0, float(player_max_health)) / 0.28, 0.0, 1.0)
		hurt_overlay.color.a = maxf(clampf(hurt_flash / 0.25, 0.0, 1.0) * 0.8, low * (0.3 + 0.08 * sin(Time.get_ticks_msec() * 0.004)) if player_health > 0.0 else 0.0)
		hurt_overlay.visible = hurt_overlay.color.a > 0.004
	_update_hud()

func _physics_process(delta: float) -> void:
	if is_paused:
		return
	_move_player(delta)
	_update_enemy(delta)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		_toggle_pause()
		return
	if is_paused:
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				lmb_down = true
				lmb_hold = 0.0
				lmb_whirl_fired = false
				if Input.is_key_pressed(KEY_SHIFT):
					lmb_whirl_fired = true # Shift+LMB is the blink strike, never a whirlwind
					_cast_blink()
				else:
					_sword_attack()
			else:
				lmb_down = false
		elif event.pressed:
			if event.button_index == MOUSE_BUTTON_RIGHT:
				_cast_arcane()
			elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
				camera_distance = maxf(CAMERA_MIN_DISTANCE, camera_distance - 0.4)
			elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				camera_distance = minf(CAMERA_MAX_DISTANCE, camera_distance + 0.4)
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var ms: float = MOUSE_SENSITIVITY * float(preload("res://scripts/ui/user_settings.gd").get_("mouse"))
		var inv := -1.0 if bool(preload("res://scripts/ui/user_settings.gd").get_("invert_y")) else 1.0
		camera_yaw -= event.relative.x * ms
		camera_pitch = clampf(camera_pitch + event.relative.y * ms * inv, CAMERA_PITCH_MIN, CAMERA_PITCH_MAX)
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_SPACE:
				_dodge()
			KEY_Q:
				_cast_boomerang()
			KEY_E:
				_cast_blade_storm()
			KEY_R:
				_cast_energy_wave()
			KEY_X:
				_cast_gravity_crush()
			KEY_Z:
				_cast_void_orb()
			KEY_F2:
				# Developer shortcut only: needs --debug-keys on the command line.
				if "--debug-keys" in OS.get_cmdline_user_args():
					_gain_xp(_xp_needed() - xp)

func _move_player(delta: float) -> void:
	if player_dead:
		player.velocity = Vector3.ZERO
		return
	var input_vector := Vector2.ZERO
	if Input.is_key_pressed(KEY_A):
		input_vector.x -= 1.0
	if Input.is_key_pressed(KEY_D):
		input_vector.x += 1.0
	if Input.is_key_pressed(KEY_W):
		input_vector.y -= 1.0
	if Input.is_key_pressed(KEY_S):
		input_vector.y += 1.0
	input_vector = input_vector.normalized()

	var camera_right := camera.global_transform.basis.x
	camera_right.y = 0.0
	camera_right = camera_right.normalized()
	var camera_forward := -camera.global_transform.basis.z
	camera_forward.y = 0.0
	camera_forward = camera_forward.normalized()
	var move_direction := (camera_right * input_vector.x) + (camera_forward * -input_vector.y)
	if move_direction.length_squared() > 1.0:
		move_direction = move_direction.normalized()

	var speed := PLAYER_SPEED
	if Input.is_key_pressed(KEY_SHIFT):
		speed *= 1.45
	if dodge_time > 0.0:
		speed *= 2.4
	player.velocity.x = move_toward(player.velocity.x, move_direction.x * speed, 25.0 * delta)
	player.velocity.z = move_toward(player.velocity.z, move_direction.z * speed, 25.0 * delta)
	player.velocity.y = -0.5
	# Knockback is added on top of walking for this step only, so it never feeds back into the walk speed.
	var walk_velocity := player.velocity
	player.velocity += push_vel
	player.move_and_slide()
	player.velocity = walk_velocity
	push_vel = push_vel.move_toward(Vector3.ZERO, 32.0 * delta)
	# Kael faces the cursor while attacking or standing still, and faces his running direction otherwise.
	var aiming := attack_cooldown > 0.0 or magic_cooldown > 0.55 or lmb_down
	if aiming or move_direction.length_squared() <= 0.01:
		_face_direction(_aim_direction(), delta)
	else:
		_face_direction(move_direction, delta)
	_animate_kael(delta, Vector2(walk_velocity.x, walk_velocity.z).length() / PLAYER_SPEED)

func _aim_direction() -> Vector3:
	# Direction from Kael to the cursor on the ground. This is what every attack, cast and dash follows.
	if is_instance_valid(player) and is_instance_valid(camera):
		var point := _mouse_ground_point()
		if point != Vector3.INF:
			var flat := Vector3(point.x - player.global_position.x, 0.0, point.z - player.global_position.z)
			if flat.length() > 0.3:
				return flat.normalized()
	var forward := -player.global_transform.basis.z
	forward.y = 0.0
	if forward.length_squared() < 0.0001:
		return Vector3(0.0, 0.0, -1.0)
	return forward.normalized()

func _face_direction(direction: Vector3, delta: float, snap: bool = false) -> void:
	if direction.length_squared() < 0.0001:
		return
	var target_yaw := atan2(-direction.x, -direction.z)
	if snap:
		player.rotation.y = target_yaw
	else:
		player.rotation.y = lerp_angle(player.rotation.y, target_yaw, 1.0 - exp(-delta * 14.0))

func _mouse_viewport_position() -> Vector2:
	# The mouse is captured, so the aim point is the crosshair: the centre of the render viewport.
	return Vector2(render_viewport.size) * 0.5

func _enemy_aim_assisted() -> bool:
	# Light magnetism: only when the cursor is practically on the sentinel, so it never overrides a deliberate aim.
	if enemy_dead or not is_instance_valid(enemy) or not is_instance_valid(camera) or not is_instance_valid(player):
		return false
	var chest := enemy.global_position + Vector3.UP * 0.5
	if camera.is_position_behind(chest):
		return false
	var flat := Vector2(enemy.global_position.x - player.global_position.x, enemy.global_position.z - player.global_position.z)
	if flat.length() > AIM_MAX_RANGE + 4.0:
		return false
	return camera.unproject_position(chest).distance_to(_mouse_viewport_position()) <= float(render_viewport.size.y) * AIM_ASSIST_FRACTION

func _mouse_ray_ground() -> Vector3:
	# Cursor ray against the flat ground plane. No physics ray: trees, lanterns and gravestones can't steal the aim.
	var mouse := _mouse_viewport_position()
	var origin := camera.project_ray_origin(mouse)
	var direction := camera.project_ray_normal(mouse)
	if direction.y > -0.001:
		return Vector3.INF
	var t := (GROUND_PLANE_Y - origin.y) / direction.y
	return origin + direction * t

func _mouse_ground_point() -> Vector3:
	if not is_instance_valid(camera) or not is_instance_valid(player):
		return Vector3.INF
	if _enemy_aim_assisted():
		return Vector3(enemy.global_position.x, 0.0, enemy.global_position.z)
	var point := _mouse_ray_ground()
	if point == Vector3.INF:
		# Looking at/above the horizon: aim far along the camera's facing direction.
		var forward := -camera.global_transform.basis.z
		forward.y = 0.0
		if forward.length_squared() < 0.0001:
			forward = -player.global_transform.basis.z
			forward.y = 0.0
		return player.global_position + forward.normalized() * AIM_MAX_RANGE
	var flat := Vector3(point.x - player.global_position.x, 0.0, point.z - player.global_position.z)
	if flat.length() > AIM_MAX_RANGE:
		point = player.global_position + flat.normalized() * AIM_MAX_RANGE
	point.y = 0.0
	return point

func _get_direct_space_state() -> PhysicsDirectSpaceState3D:
	if not is_instance_valid(render_viewport):
		return null
	var world: World3D = render_viewport.world_3d
	if world == null:
		return null
	return world.direct_space_state

func _update_camera(delta: float) -> void:
	# Over-the-shoulder camera: pivot at Kael's shoulders, camera behind and to his right, looking straight along
	# the mouse-look direction so the screen-centre crosshair is exactly where attacks land.
	if not is_instance_valid(player) or not is_instance_valid(camera):
		return
	view_yaw = camera_yaw
	view_pitch = camera_pitch
	var focus := player.global_position + Vector3.UP * CAMERA_PIVOT_HEIGHT
	if delta >= 0.5:
		cam_focus = focus
	else:
		cam_focus = cam_focus.lerp(focus, 1.0 - exp(-delta * 30.0))
	var cam_basis := Basis.from_euler(Vector3(-view_pitch, view_yaw, 0.0))
	var desired := cam_focus + cam_basis * Vector3(CAMERA_SHOULDER, CAMERA_LIFT, camera_distance)
	# Pull the camera in when a wall, tree or rock is between it and Kael, so it never clips into the scenery.
	var space := _get_direct_space_state()
	if space != null:
		var query := PhysicsRayQueryParameters3D.create(cam_focus, desired)
		var exclude: Array[RID] = []
		if player is CollisionObject3D:
			exclude.append(player.get_rid())
		if is_instance_valid(enemy) and enemy is CollisionObject3D:
			exclude.append(enemy.get_rid())
		query.exclude = exclude
		var hit := space.intersect_ray(query)
		if not hit.is_empty():
			var to_hit: Vector3 = hit["position"] - cam_focus
			desired = cam_focus + to_hit.normalized() * maxf(0.6, to_hit.length() - 0.25)
	desired.y = maxf(desired.y, 0.25) # never dip under the ground
	var shake_offset := Vector3.ZERO
	if cam_shake > 0.001:
		cam_shake = maxf(0.0, cam_shake - delta * 1.8)
		shake_offset = Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * cam_shake * 0.35
	camera.global_transform = Transform3D(cam_basis, desired + shake_offset)

func _feet(node: Node3D) -> Vector3:
	return Vector3(node.global_position.x, 0.05, node.global_position.z)

func _enemy_within(point: Vector3, radius: float) -> bool:
	if enemy_dead or not is_instance_valid(enemy):
		return false
	return Vector2(enemy.global_position.x - point.x, enemy.global_position.z - point.z).length() <= radius

func _skill_unlocked(skill: String) -> bool:
	return not GATE_SKILLS_BY_LEVEL or level >= int(SKILL_UNLOCK_LEVEL.get(skill, 1))

func _skill_ready(skill: String) -> bool:
	if player_dead:
		return false
	if not _skill_unlocked(skill):
		_show_message(str(SKILL_NAME[skill]) + " unlocks at level " + str(SKILL_UNLOCK_LEVEL[skill]))
		return false
	var left := float(cd.get(skill, 0.0))
	if left > 0.0:
		_show_message(str(SKILL_NAME[skill]) + ": " + str(snappedf(left, 0.1)) + "s")
		return false
	return true

func _start_cooldown(skill: String) -> void:
	cd[skill] = float(SKILL_COOLDOWN[skill]) * cooldown_mult

func _cast_pose() -> void:
	_face_direction(_aim_direction(), 0.0, true)
	magic_cooldown = 0.6
	_trigger_kael_action("cast", 0.42)

func _aim_target(min_range: float, max_range: float) -> Vector3:
	var point := _mouse_ground_point()
	if point == Vector3.INF:
		return point
	var flat := Vector3(point.x - player.global_position.x, 0.0, point.z - player.global_position.z)
	var dir := _aim_direction()
	if flat.length() > 0.001:
		dir = flat.normalized()
	var distance := clampf(flat.length(), min_range, max_range)
	return Vector3(player.global_position.x + dir.x * distance, 0.05, player.global_position.z + dir.z * distance)

func _aim_homing(point: Vector3) -> bool:
	if enemy_dead or not is_instance_valid(enemy):
		return false
	return aim_locked or Vector2(enemy.global_position.x - point.x, enemy.global_position.z - point.z).length() <= HOMING_RANGE

# --- Sword: slash, combo finisher, whirlwind, blink strike -------------------------------------------

func _sword_attack() -> void:
	if attack_cooldown > 0.0 or player_dead:
		return
	_face_direction(_aim_direction(), 0.0, true)
	combo_index = (combo_index % 3) + 1 if combo_window > 0.0 else 1
	combo_window = 0.9
	if combo_index == 3 and _skill_unlocked("combo"):
		_cast_combo_finisher()
		return
	attack_cooldown = 0.42
	var swing := 1.2 if combo_index % 2 == 1 else -1.2
	_trigger_kael_action("slash", 0.38, 1.0 if swing > 0.0 else -1.0)
	var tween := create_tween()
	tween.tween_property(sword_pivot, "rotation:y", swing, 0.10)
	tween.tween_property(sword_pivot, "rotation:y", -swing * 0.8, 0.12)
	tween.tween_property(sword_pivot, "rotation:y", 0.0, 0.16)
	var forward := -player.global_transform.basis.z
	_spawn_slash_fx_after_windup(forward, combo_index % 2 == 0)
	push_vel += forward * 3.5 # short lunge toward the cursor
	if not enemy_dead and is_instance_valid(enemy):
		var to_enemy := enemy.global_position - player.global_position
		if to_enemy.length() <= SLASH_REACH and forward.dot(to_enemy.normalized()) > 0.05:
			_damage_enemy(SLASH_DAMAGE + float(combo_index - 1) * 4.0, "SWORD HIT")
		else:
			_show_message("The blade cuts through the air. Turn toward your target.")

func _spawn_slash_fx_after_windup(forward: Vector3, mirrored: bool) -> void:
	# The rig spends the first 0.038 s pulling the sword to the FX arc's start point. Start the
	# 0.11 s streak sweep there too, so the white leading rim travels with the sword instead of ahead of it.
	await get_tree().create_timer(0.038).timeout
	if player_dead or not is_instance_valid(player):
		return
	var slash_origin := _feet(player) + forward * 0.5
	_fx_spawn("slash", slash_origin, slash_origin + forward * 3.0, {"dest": slash_origin, "flipy": mirrored})

func _cast_combo_finisher() -> void:
	attack_cooldown = 0.95
	combo_window = 0.0
	combo_index = 0
	var forward := -player.global_transform.basis.z
	_trigger_kael_action("combo", 1.15)
	var tween := create_tween()
	tween.tween_property(sword_pivot, "rotation:y", 2.4, 0.18)
	tween.tween_property(sword_pivot, "rotation:y", -1.4, 0.2)
	tween.tween_property(sword_pivot, "rotation:y", 0.0, 0.25)
	var target := _feet(player) + forward * 2.3
	_fx_spawn("combo", target, target, {"dir": forward})
	_show_message("COMBO FINISHER")

func _cast_whirlwind() -> void:
	if attack_cooldown > 0.2 or not _skill_ready("whirl"):
		return
	_start_cooldown("whirl")
	attack_cooldown = 0.6
	kael_whirl_t = 1.05
	var feet := _feet(player)
	_fx_spawn("whirl", feet, feet, {"tick": 0})
	_show_message("WHIRLWIND")

func _distance_to_segment(point: Vector3, a: Vector3, b: Vector3) -> float:
	var p := Vector2(point.x, point.z)
	var va := Vector2(a.x, a.z)
	var vb := Vector2(b.x, b.z)
	var ab := vb - va
	var length_sq := ab.length_squared()
	if length_sq < 0.0001:
		return p.distance_to(va)
	var t := clampf((p - va).dot(ab) / length_sq, 0.0, 1.0)
	return p.distance_to(va + ab * t)

func _cast_blink() -> void:
	if not _skill_ready("blink"):
		return
	_start_cooldown("blink")
	var dir := _aim_direction()
	var from := _feet(player)
	var distance := BLINK_DISTANCE
	var space_state := _get_direct_space_state()
	if space_state != null:
		var query := PhysicsRayQueryParameters3D.create(player.global_position, player.global_position + dir * (distance + 0.7))
		query.exclude = [player.get_rid()]
		var hit := space_state.intersect_ray(query)
		if not hit.is_empty():
			var hit_position: Vector3 = hit["position"]
			var margin := 1.5 if hit["collider"] == enemy else 0.7
			distance = clampf(Vector3(hit_position.x - from.x, 0.0, hit_position.z - from.z).length() - margin, 0.0, BLINK_DISTANCE)
	var dest := from + dir * distance
	_face_direction(dir, 0.0, true)
	if not enemy_dead and is_instance_valid(enemy):
		if _distance_to_segment(enemy.global_position, from, dest + dir * 1.4) <= 1.7:
			_damage_enemy(BLINK_PATH_DAMAGE, "BLINK STRIKE")
	player.global_position = Vector3(dest.x, player.global_position.y, dest.z)
	player.velocity = Vector3.ZERO
	dodge_time = 0.3
	attack_cooldown = 0.35
	_fx_spawn("blink", from, from + dir * BLINK_DISTANCE, {"dest": dest})
	_show_message("BLINK STRIKE")

# --- Shadow Arts / ranged skills -----------------------------------------------------------------------

func _cast_arcane() -> void:
	if not _skill_ready("arcane"):
		return
	var target := _aim_target(3.0, AIM_MAX_RANGE)
	if target == Vector3.INF:
		_show_message("No valid target.")
		return
	_start_cooldown("arcane")
	_cast_pose()
	_fx_spawn("arcane", _feet(player), target, {"homing": _aim_homing(target)})
	_show_message("ARCANE MISSILES")

func _cast_blade_storm() -> void:
	if not _skill_ready("storm"):
		return
	var target := _aim_target(2.0, AIM_MAX_RANGE)
	if target == Vector3.INF:
		_show_message("No valid target.")
		return
	_start_cooldown("storm")
	_cast_pose()
	_fx_spawn("storm", target, target, {"homing": _aim_homing(target)})
	_show_message("BLADE STORM")

func _cast_gravity_crush() -> void:
	if not _skill_ready("gravity"):
		return
	var target := _aim_target(2.5, AIM_MAX_RANGE)
	if target == Vector3.INF:
		_show_message("No valid target.")
		return
	_start_cooldown("gravity")
	_cast_pose()
	_fx_spawn("gravity", target, target, {"homing": _aim_homing(target)})
	_show_message("GRAVITY CRUSH")

func _cast_void_orb() -> void:
	if not _skill_ready("void"):
		return
	var target := _aim_target(4.0, 11.0)
	if target == Vector3.INF:
		_show_message("No valid target.")
		return
	_start_cooldown("void")
	_cast_pose()
	_fx_spawn("void", _feet(player), target)
	_show_message("VOID ORB")

# Travelling skills stop at walls and props instead of passing through them.
func _clip_projectile(from: Vector3, dir: Vector3, range_m: float) -> Dictionary:
	var flat := Vector3(dir.x, 0.0, dir.z).normalized()
	var end := from + flat * range_m
	var out := {"end": end, "normal": Vector3.ZERO, "point": end}
	if not is_instance_valid(fx3d):
		return out
	var a := from + Vector3(0.0, 1.0, 0.0)
	var hit: Dictionary = fx3d.ray_clip(a, a + flat * range_m)
	if bool(hit["hit"]):
		var hp: Vector3 = hit["point"]
		out["point"] = Vector3(hp.x, 0.5, hp.z)
		out["end"] = Vector3(hp.x, from.y, hp.z) - flat * 0.2
		out["normal"] = hit["normal"]
	return out

func _cast_boomerang() -> void:
	if not _skill_ready("boomerang"):
		return
	_start_cooldown("boomerang")
	_cast_pose()
	var from := _feet(player)
	var clip := _clip_projectile(from, _aim_direction(), BOOMERANG_RANGE)
	_fx_spawn("boomerang", from, clip["end"] as Vector3, {"wall_n": clip["normal"], "wall_pt": clip["point"]})
	_show_message("SWORD BOOMERANG")

func _cast_energy_wave() -> void:
	if not _skill_ready("wave"):
		return
	_start_cooldown("wave")
	_cast_pose()
	attack_cooldown = 0.5
	var from := _feet(player)
	var clip := _clip_projectile(from, _aim_direction(), WAVE_RANGE)
	_fx_spawn("wave", from, clip["end"] as Vector3, {"wall_n": clip["normal"], "wall_pt": clip["point"]})
	_show_message("ENERGY WAVE")

func _dodge() -> void:
	if dodge_time > 0.0 or dodge_cooldown > 0.0 or player_dead:
		return
	dodge_time = 0.24
	dodge_cooldown = 0.72
	_trigger_kael_action("dodge", 0.26)
	var direction := Vector3(player.velocity.x, 0.0, player.velocity.z).normalized()
	if direction.length_squared() < 0.01:
		direction = -player.global_transform.basis.z
	player.velocity.x = direction.x * 15.0
	player.velocity.z = direction.z * 15.0
	_show_message("SHADOW STEP")

# --- Pixel FX runtime ------------------------------------------------------------------------------------

func _fx_impact_time(key: String) -> float:
	var def: Dictionary = FX[key]
	var f := float(def["fps"])
	match key:
		"storm", "gravity", "arcane", "void":
			return float(IMPACT_FRAME[key]) / f
		"combo":
			return float(COMBO_IMPACT_FRAME) / f
		"blink":
			return float(BLINK_BURST_FRAME) / f
	return float(def["n"]) / f

func _fx_spawn(key: String, origin: Vector3, target: Vector3 = Vector3.INF, options: Dictionary = {}) -> Dictionary:
	if not FX.has(key) or not is_instance_valid(world_root) or not is_instance_valid(fx3d):
		return {}
	var def: Dictionary = FX[key]
	var tgt := origin if target == Vector3.INF else target
	var flat := tgt - origin
	flat.y = 0.0
	var inst := {
		"key": key, "kind": key, "t": 0.0, "origin": origin, "target": tgt,
		"follow": "", "hit": false, "homing": false, "tick": 0,
		"fps": float(def["fps"]), "le": float(def["le"]), "env": def["env"],
		"dir": flat.normalized() if flat.length() > 0.01 else Vector3(0.0, 0.0, -1.0),
		"impact": _fx_impact_time(key),
	}
	if def.has("p"):
		inst["p"] = def["p"]
	for option_key in options.keys():
		inst[option_key] = options[option_key]
	fx3d.spawn_rig(inst)
	fx_instances.append(inst)
	return inst

func _fx_free(inst: Dictionary) -> void:
	if is_instance_valid(fx3d):
		fx3d.free_rig(inst)

func _update_fx(delta: float) -> void:
	if not is_instance_valid(camera):
		return
	var display_size := get_viewport().get_visible_rect().size
	var render_size := Vector2(render_viewport.size)
	if is_instance_valid(fx3d):
		fx3d.tick(delta)
	for i in range(fx_instances.size() - 1, -1, -1):
		var inst: Dictionary = fx_instances[i]
		var key: String = inst["key"]
		var def: Dictionary = FX[key]
		inst["t"] = float(inst["t"]) + delta
		var frame := int(float(inst["t"]) * float(def["fps"]))
		if frame >= int(def["n"]):
			_fx_free(inst)
			fx_instances.remove_at(i)
			continue
		_fx_logic(inst, frame, delta)
		if is_instance_valid(fx3d):
			fx3d.update_rig(inst, frame, delta)
	_update_floaters(delta, display_size, render_size)

func _fx_world_point(inst: Dictionary, frame: int) -> Vector3:
	var def: Dictionary = FX[inst["key"]]
	var origin: Vector3 = inst["origin"]
	var target: Vector3 = inst["target"]
	if str(def["mode"]) == "track":
		var progress: Array = def["p"]
		return origin.lerp(target, float(progress[frame]))
	if str(def["mode"]) == "dir":
		return inst.get("dest", origin)
	return target

func _fx_logic(inst: Dictionary, frame: int, delta: float) -> void:
	var kind: String = inst["kind"]
	match kind:
		"hitflash", "levelup":
			var follow: String = inst["follow"]
			var subject: Node3D = null
			if follow == "player":
				subject = player
			elif follow == "enemy" and is_instance_valid(enemy):
				subject = enemy
			if subject != null:
				inst["origin"] = _feet(subject)
				inst["target"] = inst["origin"]
		"whirl":
			var feet := _feet(player)
			inst["origin"] = feet
			inst["target"] = feet
			if frame < 36 and not player_dead:
				player.rotation.y += delta * 15.0
			var tick: int = inst["tick"]
			if tick < WHIRL_TICKS.size() and frame >= int(WHIRL_TICKS[tick]):
				inst["tick"] = tick + 1
				if _enemy_within(feet, WHIRL_RADIUS):
					_damage_enemy(WHIRL_DAMAGE, "WHIRLWIND")
		"combo":
			if not bool(inst["hit"]):
				var dir: Vector3 = inst["dir"]
				var combo_target := _feet(player) + dir * 2.3
				inst["origin"] = combo_target
				inst["target"] = combo_target
				if frame >= COMBO_IMPACT_FRAME:
					inst["hit"] = true
					if _enemy_within(combo_target, COMBO_RADIUS):
						_damage_enemy(COMBO_DAMAGE, "COMBO FINISHER")
		"storm", "gravity", "arcane", "void":
			_fx_logic_impact(inst, kind, frame, delta)
		"boomerang", "wave":
			_fx_logic_projectile(inst, kind, frame)
		"blink":
			if frame >= BLINK_BURST_FRAME and not bool(inst["hit"]):
				inst["hit"] = true
				var dest: Vector3 = inst["dest"]
				if _enemy_within(dest, BLINK_BURST_RADIUS):
					_damage_enemy(BLINK_BURST_DAMAGE, "BLINK BURST")

func _fx_logic_impact(inst: Dictionary, kind: String, frame: int, delta: float) -> void:
	var impact: int = IMPACT_FRAME[kind]
	if bool(inst["hit"]):
		return
	var target: Vector3 = inst["target"]
	# The sentinel keeps walking during the wind-up, so aimed strikes home in on it until they land.
	if bool(inst["homing"]) and frame < impact and not enemy_dead and is_instance_valid(enemy):
		target = target.lerp(_feet(enemy), 1.0 - exp(-delta * 7.0))
		inst["target"] = target
		if kind == "storm" or kind == "gravity":
			inst["origin"] = target
	if kind == "void" and frame >= 42 and frame < 68 and not enemy_dead and is_instance_valid(enemy):
		var to_orb := Vector3(target.x - enemy.global_position.x, 0.0, target.z - enemy.global_position.z)
		if to_orb.length() > 0.7 and to_orb.length() < 8.0:
			enemy.global_position += to_orb.normalized() * 6.5 * delta
			enemy_stun = maxf(enemy_stun, 0.15)
	if frame >= impact:
		inst["hit"] = true
		if _enemy_within(target, float(IMPACT_RADIUS[kind])):
			_damage_enemy(float(IMPACT_DAMAGE[kind]), str(IMPACT_NAME[kind]))
			if kind == "gravity":
				enemy_stun = 1.6
		elif kind == "storm":
			_show_message("The blades strike empty ground.")

func _fx_logic_projectile(inst: Dictionary, kind: String, frame: int) -> void:
	var origin: Vector3 = inst["origin"]
	if kind == "boomerang":
		origin = _feet(player) # the blade flies back to wherever Kael is now
		inst["origin"] = origin
	var progress: Array = FX[kind]["p"]
	var p: float = progress[frame]
	var target: Vector3 = inst["target"]
	var point := origin.lerp(target, p)
	if kind == "wave":
		if not bool(inst["hit"]) and p > 0.3 and _enemy_within(point, 2.0):
			inst["hit"] = true
			_damage_enemy(WAVE_DAMAGE, "ENERGY WAVE")
	else:
		var phase := 0 if frame <= BOOMERANG_PEAK else 1
		var flag := "hit" + str(phase)
		if not bool(inst.get(flag, false)) and p > 0.12 and _enemy_within(point, 1.8):
			inst[flag] = true
			_damage_enemy(BOOMERANG_DAMAGE, "SWORD BOOMERANG")

## Subclasses may move a number aside (a boss fight keeps them off the bodies).
func _floater_spot(world: Vector3, _text: String) -> Array:
	return [world, 1.0]

func _add_floater(world: Vector3, text: String, color: Color, font_size: int = 18) -> void:
	if preload("res://scripts/combat/feel.gd").mute(self, text):
		return
	var spot := _floater_spot(world, text)
	world = spot[0]
	font_size = roundi(font_size * float(spot[1]))
	# A word already on screen is held there, not stacked on itself (numbers still stack).
	if not text.is_valid_int():
		for f in floaters:
			if f["text"] == text and (f["world"] as Vector3).distance_to(world) < 2.5:
				f["world"] = world
				f["t"] = minf(float(f["t"]), 0.2)
				return
	else:
		# Blows in one flurry on one body add up in a single number that grows, instead of a column of them.
		for f in floaters:
			if String(f["text"]).is_valid_int() and f["color"] == color and float(f["t"]) < 0.4 and float(f.get("age", 0.0)) < 1.4 and (f["world"] as Vector3).distance_to(world) < 3.5 and not text.begins_with("+") and (int(text) > 0) == (int(f["text"]) > 0):
				f["text"] = str(int(f["text"]) + int(text))
				f["world"] = world
				f["age"] = float(f.get("age", 0.0)) + float(f["t"])
				f["t"] = 0.0
				f["size"] = mini(font_size + 5, maxi(int(f["size"]), font_size) + 1)
				return
	floaters.append({"world": world, "text": text, "color": color, "size": font_size, "t": 0.0, "life": 1.1})

func _update_floaters(delta: float, display_size: Vector2, render_size: Vector2) -> void:
	var draws: Array = []
	for i in range(floaters.size() - 1, -1, -1):
		var f: Dictionary = floaters[i]
		f["t"] = float(f["t"]) + delta
		var life: float = f["life"]
		if float(f["t"]) >= life:
			floaters.remove_at(i)
			continue
		var world: Vector3 = f["world"]
		world.y += float(f["t"]) * 0.9
		if camera.is_position_behind(world):
			continue
		var fade := 1.0 - pow(float(f["t"]) / life, 3.0)
		var color: Color = f["color"]
		color.a = fade
		draws.append({"text": f["text"], "size": f["size"], "color": color, "pos": camera.unproject_position(world) * (display_size / render_size)})
	# Newest first; an older one that would sit under it is pushed up clear, and only so many are kept.
	var taken: Array[Rect2] = []
	var kept: Array = []
	for d in draws:
		var wide := float(String(d["text"]).length()) * float(d["size"]) * 0.62
		var box := Rect2((d["pos"] as Vector2) - Vector2(wide * 0.5, float(d["size"])), Vector2(wide, float(d["size"]) * 1.15))
		for tries in 6:
			var hit := false
			for r in taken:
				if r.intersects(box):
					box.position.y = r.position.y - box.size.y - 1.0
					hit = true
			if not hit:
				break
		taken.append(box)
		d["pos"] = box.position + Vector2(wide * 0.5, float(d["size"]))
		kept.append(d)
		if kept.size() >= 8:
			break
	floater_layer.items = kept
	floater_layer.queue_redraw()

func _damage_enemy(amount: float, message: String) -> void:
	if enemy_dead or not is_instance_valid(enemy):
		return
	var dealt := roundf(amount * damage_mult)
	enemy_health = maxf(0.0, enemy_health - dealt)
	if dealt >= 40.0:
		enemy_stun = maxf(enemy_stun, 0.45)
	var push := Vector3(enemy.global_position.x - player.global_position.x, 0.0, enemy.global_position.z - player.global_position.z)
	if push.length() > 0.01:
		enemy.move_and_collide(push.normalized() * 0.22)
	var hit_pal := "corrupt" if message.begins_with("ARCANE") or message.begins_with("GRAVITY") or message.begins_with("VOID") else "kael"
	_fx_spawn("hitflash", _feet(enemy), _feet(enemy), {"follow": "enemy", "size": 1.1, "pal": hit_pal})
	_add_floater(enemy.global_position + Vector3.UP * 1.9, str(roundi(dealt)), Color("#ffe9a8"), 22 if dealt >= 40.0 else 18)
	_show_message(message + "  -" + str(roundi(dealt)))
	if enemy_health <= 0.0:
		enemy_dead = true
		kills += 1
		enemy_respawn_timer = ENEMY_RESPAWN_TIME
		_set_telegraph(false)
		enemy.queue_free()
		_add_floater(player.global_position + Vector3.UP * 2.6, "+" + str(_kill_xp()) + " XP", Color("#e3b84f"), 18)
		_show_message("THE SENTINEL FALLS.  +" + str(_kill_xp()) + " XP")
		_gain_xp(_kill_xp())

func _damage_player(amount: float, from_direction: Vector3 = Vector3.ZERO) -> void:
	if player_dead or dodge_time > 0.0 or player_iframes > 0.0:
		return
	player_health = maxf(0.0, player_health - amount)
	hurt_flash = 0.25
	player_iframes = PLAYER_IFRAMES
	_trigger_kael_action("hurt", 0.28)
	cam_shake = maxf(cam_shake, 0.5)
	var knock := Vector3(from_direction.x, 0.0, from_direction.z)
	if knock.length() > 0.01:
		push_vel = knock.normalized() * 9.0
	_fx_spawn("hitflash", _feet(player), _feet(player), {"follow": "player", "size": 0.85})
	_add_floater(player.global_position + Vector3.UP * 2.1, "-" + str(roundi(amount)), Color("#ff7a7a"), 20)
	_show_message("THE SENTINEL STRIKES  -" + str(roundi(amount)) + " HP")
	if player_health <= 0.0:
		_begin_death()

func _kill_xp() -> int:
	return 40 + 5 * (level - 1)

func _xp_needed() -> int:
	return 60 + 40 * (level - 1)

func _gain_xp(amount: int) -> void:
	xp += amount
	while xp >= _xp_needed():
		xp -= _xp_needed()
		_level_up()

var quiet_level := false       # set while a killing is being watched
func _level_up() -> void:
	level += 1
	player_max_health += 10.0
	player_health = player_max_health
	damage_mult += 0.10
	cooldown_mult = maxf(0.6, cooldown_mult * 0.97)
	if not quiet_level:
		_fx_spawn("levelup", _feet(player), _feet(player), {"follow": "player"})
	var unlocked := ""
	for skill in SKILL_UNLOCK_LEVEL.keys():
		if int(SKILL_UNLOCK_LEVEL[skill]) == level:
			unlocked += "  NEW SKILL: " + str(SKILL_NAME[skill]).to_upper()
	_show_message("LEVEL " + str(level) + "!  +10% DAMAGE  +10 MAX HP" + (unlocked if GATE_SKILLS_BY_LEVEL else ""))

func _begin_death() -> void:
	player_dead = true
	death_timer = 0.0
	lmb_down = false
	player.velocity = Vector3.ZERO
	if not preload("res://scripts/combat/feel.gd").on(self):      # in those fights he only falls
		_fx_spawn("soul", _feet(player), _feet(player))
	_show_message("KAEL FALLS...")

func _update_death_and_respawn(delta: float) -> void:
	if player_dead:
		death_timer += delta
		if death_timer > 0.35 and player.visible:
			player.visible = false # the body gives way to the rising soul
		if is_instance_valid(death_fade):
			var fade_in := clampf((death_timer - 1.0) / 1.8, 0.0, 1.0)
			var fade_out := clampf((DEATH_DURATION - death_timer) / 0.5, 0.0, 1.0)
			death_fade.color.a = minf(fade_in, fade_out) * 0.92
		if death_timer >= DEATH_DURATION:
			player_dead = false
			player.visible = true
			player_health = player_max_health
			player.global_position = Vector3(0.0, 1.0, 5.0)
			player.velocity = Vector3.ZERO
			if is_instance_valid(death_fade):
				death_fade.color.a = 0.0
			_show_message("YOU RETURN TO THE SHRINE")
	elif is_instance_valid(death_fade) and death_fade.color.a > 0.0:
		death_fade.color.a = maxf(0.0, death_fade.color.a - delta * 2.0)
	if enemy_dead and not player_dead:
		enemy_respawn_timer -= delta
		if enemy_respawn_timer <= 0.0:
			_respawn_enemy()

func _pick_enemy_spawn() -> Vector3:
	var space_state := _get_direct_space_state()
	if space_state != null and is_instance_valid(player):
		for attempt in range(14):
			var angle := randf() * TAU
			var spot := player.global_position + Vector3(cos(angle), 0.0, sin(angle)) * randf_range(8.0, 12.0)
			var query := PhysicsRayQueryParameters3D.create(Vector3(spot.x, 8.0, spot.z), Vector3(spot.x, -2.0, spot.z))
			var hit := space_state.intersect_ray(query)
			if not hit.is_empty() and (hit["position"] as Vector3).y < 0.3:
				return Vector3(spot.x, 1.0, spot.z)
	return Vector3(3.2, 1.0, -5.0)

func _respawn_enemy() -> void:
	_build_enemy()
	enemy.position = _pick_enemy_spawn()
	enemy_max_health = ENEMY_MAX_HEALTH * (1.0 + 0.15 * float(kills))
	enemy_health = enemy_max_health
	enemy_dead = false
	enemy_stun = 0.0
	enemy_state = ENEMY_CHASE
	enemy_state_t = 0.0
	enemy_attack_cooldown = 1.0
	_set_telegraph(false)
	_show_message("ANOTHER SENTINEL STIRS IN THE DARK")

func _ensure_telegraph() -> void:
	if is_instance_valid(telegraph) or not is_instance_valid(fx3d):
		return
	telegraph = fx3d.make_telegraph(ENEMY_STRIKE_WIDTH, ENEMY_STRIKE_LENGTH)

func _set_telegraph(active: bool, direction: Vector3 = Vector3.FORWARD, ramp: float = 0.0) -> void:
	if not is_instance_valid(telegraph):
		return
	if not active or not is_instance_valid(enemy):
		telegraph.visible = false
		return
	var centre := Vector3(enemy.global_position.x, 0.0, enemy.global_position.z) + direction * (ENEMY_STRIKE_START + ENEMY_STRIKE_LENGTH * 0.5)
	telegraph.global_position = centre
	telegraph.rotation = Vector3(0.0, atan2(-direction.x, -direction.z), 0.0)
	fx3d.set_telegraph(telegraph, true, ramp)

func _player_in_strike_zone() -> bool:
	var rel := Vector3(player.global_position.x - enemy.global_position.x, 0.0, player.global_position.z - enemy.global_position.z)
	var right := enemy_strike_dir.cross(Vector3.UP)
	var forward_dist := rel.dot(enemy_strike_dir)
	var side_dist := rel.dot(right)
	var margin := 0.3 # Kael's body radius, so the zone you see is the zone that hurts
	return forward_dist >= ENEMY_STRIKE_START - margin and forward_dist <= ENEMY_STRIKE_START + ENEMY_STRIKE_LENGTH + margin and absf(side_dist) <= ENEMY_STRIKE_WIDTH * 0.5 + margin

func _enemy_glow(amount: float) -> void:
	if enemy_stone_mat != null:
		enemy_stone_mat.emission_energy_multiplier = lerpf(0.35, 3.0, clampf(amount, 0.0, 1.0))

func _enemy_cancel_attack() -> void:
	enemy_state = ENEMY_CHASE
	enemy_state_t = 0.0
	_set_telegraph(false)
	_enemy_glow(0.0)
	if is_instance_valid(enemy_visual):
		enemy_visual.rotation.x = 0.0

func _update_enemy(delta: float) -> void:
	if enemy_dead or not is_instance_valid(enemy):
		_set_telegraph(false)
		return
	if player_dead:
		enemy.velocity = Vector3.ZERO
		if enemy_state != ENEMY_CHASE:
			_enemy_cancel_attack()
		return
	if enemy_stun > 0.0:
		# A heavy hit staggers the sentinel and breaks its attack.
		enemy.velocity = Vector3.ZERO
		if enemy_state != ENEMY_CHASE:
			_enemy_cancel_attack()
			enemy_attack_cooldown = maxf(enemy_attack_cooldown, 0.8)
		return
	var to_player := player.global_position - enemy.global_position
	to_player.y = 0.0
	var distance := to_player.length()
	var to_dir := to_player.normalized() if distance > 0.01 else Vector3(0.0, 0.0, 1.0)
	enemy_state_t += delta
	match enemy_state:
		ENEMY_CHASE:
			if distance > ENEMY_ATTACK_RANGE * 0.8 and distance < 15.0:
				enemy.velocity.x = to_dir.x * 2.25
				enemy.velocity.z = to_dir.z * 2.25
				enemy.velocity.y = -0.5
				enemy.move_and_slide()
			else:
				enemy.velocity = Vector3.ZERO
			if distance > 0.5:
				enemy.look_at(Vector3(player.global_position.x, enemy.global_position.y, player.global_position.z), Vector3.UP)
			if distance <= ENEMY_ATTACK_RANGE and enemy_attack_cooldown <= 0.0 and player_iframes <= 0.0:
				enemy_state = ENEMY_WINDUP
				enemy_state_t = 0.0
				enemy_strike_dir = to_dir
				_ensure_telegraph()
		ENEMY_WINDUP:
			enemy.velocity = Vector3.ZERO
			var ramp := enemy_state_t / ENEMY_WINDUP_TIME
			# Tracks Kael for the first half of the wind-up, then the direction is locked so it can be dodged.
			if ramp < 0.5 and distance > 0.5:
				enemy_strike_dir = enemy_strike_dir.slerp(to_dir, 1.0 - exp(-delta * 8.0)).normalized()
			enemy.look_at(enemy.global_position + enemy_strike_dir, Vector3.UP)
			_set_telegraph(true, enemy_strike_dir, ramp)
			_enemy_glow(ramp)
			if is_instance_valid(enemy_visual):
				enemy_visual.rotation.x = lerpf(0.0, 0.42, clampf(ramp, 0.0, 1.0))
			if enemy_state_t >= ENEMY_WINDUP_TIME:
				enemy_state = ENEMY_STRIKE
				enemy_state_t = 0.0
		ENEMY_STRIKE:
			enemy.velocity = Vector3.ZERO
			_set_telegraph(false)
			var slam := _feet(enemy) + enemy_strike_dir * (ENEMY_STRIKE_START + ENEMY_STRIKE_LENGTH * 0.45)
			_fx_spawn("slam", slam, slam)
			cam_shake = maxf(cam_shake, 0.35)
			if _player_in_strike_zone():
				_damage_player(ENEMY_ATTACK_DAMAGE, enemy_strike_dir)
			if is_instance_valid(enemy_visual):
				enemy_visual.rotation.x = -0.35
			enemy_state = ENEMY_RECOVER
			enemy_state_t = 0.0
		ENEMY_RECOVER:
			enemy.velocity = Vector3.ZERO
			_enemy_glow(1.0 - clampf(enemy_state_t / 0.4, 0.0, 1.0))
			if is_instance_valid(enemy_visual):
				enemy_visual.rotation.x = lerpf(enemy_visual.rotation.x, 0.0, 1.0 - exp(-delta * 8.0))
			if enemy_state_t >= ENEMY_RECOVER_TIME:
				_enemy_cancel_attack()
				enemy_attack_cooldown = ENEMY_ATTACK_COOLDOWN

func _update_projectiles(delta: float) -> void:
	for i in range(projectiles.size() - 1, -1, -1):
		var projectile: Dictionary = projectiles[i]
		var node := projectile["node"] as Node3D
		projectile["life"] = float(projectile["life"]) - delta
		var previous_position := node.global_position
		var direction: Vector3 = projectile["direction"]
		var next_position: Vector3 = previous_position + direction * 17.0 * delta
		var space_state := _get_direct_space_state()
		var hit: Dictionary = {}
		if space_state != null:
			var query := PhysicsRayQueryParameters3D.create(previous_position, next_position)
			query.exclude = [player.get_rid()]
			hit = space_state.intersect_ray(query)
		node.global_position = next_position
		node.rotate_y(delta * 5.0)
		if not hit.is_empty() and hit["collider"] == enemy and not enemy_dead:
			_damage_enemy(float(projectile["damage"]), "UMBRAL BOLT HIT")
			node.queue_free()
			projectiles.remove_at(i)
		elif not hit.is_empty():
			node.queue_free()
			projectiles.remove_at(i)
		elif float(projectile["life"]) <= 0.0:
			node.queue_free()
			projectiles.remove_at(i)
		else:
			projectiles[i] = projectile

func _update_effects(delta: float) -> void:
	for i in range(transient_effects.size() - 1, -1, -1):
		var effect: Dictionary = transient_effects[i]
		var node := effect["node"] as Node3D
		effect["life"] = float(effect["life"]) - delta
		var life := float(effect["life"])
		if effect["kind"] == "burst":
			var progress := 1.0 - clampf(life / 0.38, 0.0, 1.0)
			node.scale = Vector3.ONE * lerpf(0.3, 3.4, progress)
		else:
			node.scale *= 1.0 + delta * 2.0
		if life <= 0.0:
			node.queue_free()
			transient_effects.remove_at(i)
		else:
			transient_effects[i] = effect

func _update_hud() -> void:
	if not is_instance_valid(hud_label):
		return
	var enemy_text := "DEFEATED" if enemy_dead else str(roundi(enemy_health)) + " / " + str(roundi(enemy_max_health))
	hud_label.text = "KAEL  LV " + str(level) + "   " + str(roundi(player_health)) + " / " + str(roundi(player_max_health)) + " HP\n"
	hud_label.text += "SENTINEL  " + enemy_text
	if is_instance_valid(health_bar):
		health_bar.max_value = player_max_health
		health_bar.value = player_health
	if is_instance_valid(enemy_health_bar):
		enemy_health_bar.max_value = enemy_max_health
		enemy_health_bar.value = enemy_health
	if is_instance_valid(xp_bar):
		xp_bar.max_value = float(_xp_needed())
		xp_bar.value = float(xp)
	if is_instance_valid(cooldown_label):
		var parts := [
			["RMB", "arcane"], ["E", "storm"], ["Q", "boomerang"], ["R", "wave"],
			["X", "gravity"], ["Z", "void"], ["SH+LMB", "blink"], ["HOLD", "whirl"],
		]
		var text := ""
		var index := 0
		for part in parts:
			var skill: String = part[1]
			var left := float(cd.get(skill, 0.0))
			if left > 0.0 and _skill_unlocked(skill):
				text += "◆" + str(part[0]) + " " + str(snappedf(left, 0.1)) + "s  "
			index += 1
		cooldown_label.text = text
		cooldown_label.visible = not text.is_empty()

func _show_message(value: String) -> void:
	if is_instance_valid(message_label):
		message_label.text = value
		message_label.modulate.a = 1.0
		message_timer = 2.0

func _run_selftest() -> void:
	await get_tree().create_timer(0.6).timeout
	print("SELFTEST mouse_mode=", Input.mouse_mode, " pitch=", snapped(camera_pitch, 0.001), " distance=", camera_distance)
	print("SELFTEST aim_dir=", _aim_direction(), " aim_point=", _mouse_ground_point())
	var centre_ray := camera.project_ray_normal(Vector2(render_viewport.size) * 0.5)
	print("SELFTEST camera looks down y=", snapped(centre_ray.y, 0.001))
