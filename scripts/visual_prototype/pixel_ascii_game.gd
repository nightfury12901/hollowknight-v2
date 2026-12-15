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

class FxLayer extends Control:
	# Draws pixel-art FX frames straight to the screen AFTER the ASCII pass so they keep their
	# authored look: nearest filtering, integer scale, additive glow. A second instance with linear
	# filtering, a larger scale and low alpha draws a soft bloom halo behind the sharp one.
	var items: Array = []
	var scale_mul := 1.0
	var alpha_mul := 1.0

	func _init(linear: bool = false) -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if linear else CanvasItem.TEXTURE_FILTER_NEAREST
		var add_material := CanvasItemMaterial.new()
		add_material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = add_material

	func _draw() -> void:
		for entry in items:
			var d: Dictionary = entry
			var tex: Texture2D = d["tex"]
			var pos: Vector2 = d["pos"]
			var anchor: Vector2 = d["anchor"]
			var frame_size: Vector2 = d["size"]
			var src: Rect2 = d["src"]
			var s: float = float(d["scale"]) * scale_mul
			var sx: float = -s if bool(d["flip"]) else s
			var sy: float = -s if bool(d.get("flipy", false)) else s
			draw_set_transform(pos, float(d["angle"]), Vector2(sx, sy))
			draw_texture_rect_region(tex, Rect2(-anchor, frame_size), src, Color(1.0, 1.0, 1.0, float(d["alpha"]) * alpha_mul))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

class FloaterLayer extends Control:
	# Floating damage / status numbers.
	var items: Array = []

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		for entry in items:
			var d: Dictionary = entry
			var text: String = d["text"]
			var font_size: int = d["size"]
			var color: Color = d["color"]
			var pos: Vector2 = d["pos"]
			var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
			var origin := (pos - Vector2(width * 0.5, 0.0)).round()
			draw_string_outline(font, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 5, Color(0.0, 0.0, 0.04, color.a))
			draw_string(font, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)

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

const RENDER_SIZE := Vector2i(960, 540)
const GLYPH_ASPECT := 0.667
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
const AIM_MAX_RANGE := 18.0
const AIM_ASSIST_FRACTION := 0.07 # of render height; the cursor must be almost on the sentinel to snap to it

# --- Pixel FX (Leira PixelFX sheets), drawn above the ASCII pass ------------------------------------
# w/h = frame size, n = frame count, mpp = metres per sprite pixel, anchor = the pixel that is pinned to
# the world point (the caster pivot for "dir" effects, the impact point for "static" ones). "track"
# effects move along the ground from origin to target following their baked flight path ("p" per frame).
const FX := {
	"slash": {"path": "res://assets/fx/fx_slash.png", "w": 136, "h": 104, "n": 24, "fps": 45, "mpp": 0.028, "anchor": Vector2(44, 92), "mode": "dir", "lift": 0.0, "light": Color("#000000"), "le": 0.0, "env": [26, 85, 99, 93, 85, 70, 49, 33, 18, 9, 6, 5, 4, 3, 2, 1, 1, 0, 0, 0, 0, 0, 0, 0]},
	"combo": {"path": "res://assets/fx/fx_combo.png", "w": 264, "h": 150, "n": 90, "fps": 45, "mpp": 0.036, "anchor": Vector2(120, 120), "mode": "static", "lift": 0.0, "light": Color("#ff9a50"), "le": 3.0, "env": [0, 53, 60, 59, 54, 45, 34, 22, 13, 7, 4, 2, 2, 1, 1, 1, 26, 30, 27, 24, 78, 74, 58, 47, 37, 27, 18, 12, 8, 6, 4, 3, 11, 11, 9, 13, 11, 9, 18, 22, 31, 45, 99, 85, 75, 70, 62, 61, 60, 56, 57, 54, 54, 53, 53, 50, 50, 50, 50, 49, 48, 47, 47, 46, 44, 42, 39, 36, 33, 31, 28, 26, 23, 20, 17, 13, 11, 9, 7, 5, 4, 3, 2, 1, 0, 0, 0, 0, 0, 0]},
	"whirl": {"path": "res://assets/fx/fx_whirl.png", "w": 264, "h": 110, "n": 48, "fps": 36, "mpp": 0.032, "anchor": Vector2(140, 88), "mode": "static", "lift": 0.0, "light": Color("#6fe8d8"), "le": 2.5, "env": [0, 8, 10, 21, 26, 29, 72, 54, 57, 44, 45, 42, 37, 99, 79, 69, 54, 47, 48, 42, 40, 87, 62, 51, 39, 29, 20, 13, 9, 7, 4, 3, 2, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]},
	"blink": {"path": "res://assets/fx/fx_blink.png", "w": 330, "h": 160, "n": 60, "fps": 60, "mpp": 0.032, "anchor": Vector2(214, 108), "mode": "dir", "lift": 0.0, "light": Color("#bfe0ff"), "le": 3.0, "env": [0, 9, 15, 20, 27, 19, 14, 8, 6, 4, 11, 17, 21, 27, 20, 14, 9, 6, 5, 13, 10, 23, 23, 30, 22, 15, 10, 7, 5, 3, 12, 9, 15, 10, 35, 99, 92, 79, 68, 55, 42, 30, 21, 15, 9, 6, 4, 2, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]},
	"boomerang": {"path": "res://assets/fx/fx_boomerang.png", "w": 300, "h": 140, "n": 58, "fps": 36, "mpp": 0.045, "anchor": Vector2(0, 0), "mode": "track", "lift": 1.0, "light": Color("#9fd0ff"), "le": 1.5, "env": [0, 24, 16, 19, 20, 18, 25, 22, 20, 99, 72, 53, 34, 30, 30, 26, 33, 28, 25, 23, 25, 29, 94, 74, 48, 36, 37, 32, 30, 26, 28, 34, 23, 15, 8, 4, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0], "cx": [91, 95, 103, 116, 128, 142, 154, 165, 175, 183, 190, 195, 202, 207, 212, 215, 216, 216, 213, 211, 206, 198, 191, 183, 175, 164, 153, 140, 129, 116, 104, 95, 92, 91, 89, 87, 85, 86, 86, 86, 86, 86, 86, 86, 86, 86, 86, 86, 86, 86, 86, 86, 86, 86, 86, 86, 86, 86], "cy": [86, 86, 87, 87, 88, 87, 88, 88, 88, 88, 87, 86, 85, 84, 84, 83, 82, 82, 82, 80, 79, 80, 81, 82, 81, 81, 81, 82, 84, 86, 87, 87, 88, 88, 88, 90, 91, 92, 92, 92, 92, 92, 92, 92, 92, 92, 92, 92, 92, 92, 92, 92, 92, 92, 92, 92, 92, 92], "p": [0.038, 0.068, 0.132, 0.228, 0.325, 0.427, 0.522, 0.606, 0.683, 0.743, 0.802, 0.838, 0.888, 0.932, 0.971, 0.995, 0.999, 0.996, 0.98, 0.958, 0.92, 0.863, 0.808, 0.746, 0.684, 0.599, 0.513, 0.419, 0.329, 0.228, 0.136, 0.072, 0.042, 0.042, 0.022, 0.008, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]},
	"wave": {"path": "res://assets/fx/fx_wave.png", "w": 320, "h": 136, "n": 57, "fps": 40, "mpp": 0.055, "anchor": Vector2(0, 0), "mode": "track", "lift": 0.9, "light": Color("#aee0ff"), "le": 3.0, "env": [0, 0, 1, 1, 2, 2, 3, 4, 5, 6, 7, 9, 9, 11, 12, 13, 13, 13, 13, 20, 15, 14, 14, 14, 14, 13, 26, 46, 48, 41, 32, 25, 20, 16, 14, 14, 14, 14, 99, 79, 61, 45, 34, 25, 18, 12, 9, 6, 4, 3, 2, 2, 2, 1, 1, 1, 0], "cx": [76, 75, 75, 72, 70, 67, 66, 66, 66, 66, 65, 65, 66, 66, 66, 66, 66, 66, 66, 65, 65, 58, 53, 46, 44, 54, 71, 88, 95, 98, 104, 114, 126, 140, 154, 166, 176, 191, 202, 210, 211, 212, 214, 216, 217, 219, 220, 222, 220, 217, 213, 211, 210, 209, 208, 208, 208], "cy": [65, 65, 67, 68, 69, 68, 67, 66, 66, 67, 67, 67, 67, 66, 66, 65, 64, 64, 65, 64, 65, 61, 59, 56, 55, 58, 67, 77, 84, 84, 84, 84, 84, 84, 83, 82, 82, 81, 79, 78, 78, 78, 78, 78, 79, 79, 78, 78, 78, 78, 79, 79, 80, 80, 80, 80, 80], "p": [0.072, 0.066, 0.064, 0.048, 0.031, 0.012, 0.007, 0.006, 0.006, 0.005, 0.003, 0.003, 0.004, 0.007, 0.007, 0.007, 0.005, 0.007, 0.005, 0.003, 0, 0, 0, 0, 0, 0, 0.037, 0.15, 0.199, 0.218, 0.258, 0.318, 0.4, 0.491, 0.581, 0.658, 0.729, 0.824, 0.898, 0.951, 0.956, 0.964, 0.973, 0.984, 0.995, 1, 1, 1, 1, 0.996, 0.97, 0.957, 0.945, 0.941, 0.937, 0.935, 0.935]},
	"gravity": {"path": "res://assets/fx/fx_gravity.png", "w": 330, "h": 200, "n": 90, "fps": 36, "mpp": 0.03, "anchor": Vector2(210, 148), "mode": "static", "lift": 0.0, "light": Color("#9a5cff"), "le": 4.0, "env": [0, 1, 2, 4, 5, 7, 8, 10, 11, 12, 12, 12, 13, 13, 13, 13, 13, 13, 13, 13, 13, 13, 13, 12, 12, 12, 13, 13, 12, 12, 12, 12, 12, 13, 13, 12, 12, 13, 12, 12, 9, 8, 5, 99, 81, 72, 65, 60, 56, 53, 49, 45, 41, 38, 35, 33, 30, 29, 27, 26, 25, 23, 21, 22, 22, 21, 21, 20, 18, 17, 15, 12, 9, 6, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]},
	"void": {"path": "res://assets/fx/fx_void.png", "w": 300, "h": 190, "n": 91, "fps": 36, "mpp": 0.032, "anchor": Vector2(0, 0), "mode": "track", "lift": 1.2, "light": Color("#7a4cff"), "le": 4.0, "env": [0, 3, 7, 11, 16, 20, 24, 29, 34, 37, 42, 45, 45, 44, 45, 45, 47, 50, 55, 61, 68, 63, 57, 54, 52, 52, 52, 51, 50, 50, 50, 50, 49, 49, 48, 48, 47, 59, 62, 62, 61, 58, 59, 59, 62, 57, 51, 47, 49, 56, 54, 51, 47, 46, 45, 45, 37, 29, 25, 23, 23, 18, 15, 15, 14, 14, 14, 14, 99, 88, 77, 64, 51, 40, 31, 22, 16, 12, 9, 7, 6, 4, 3, 0, 0, 0, 0, 0, 0, 0, 0], "cx": [78, 78, 79, 79, 79, 79, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 80, 81, 82, 85, 89, 95, 101, 108, 115, 123, 131, 140, 148, 157, 165, 172, 180, 186, 193, 198, 202, 204, 204, 204, 204, 205, 205, 205, 205, 205, 205, 205, 205, 205, 205, 205, 205, 205, 205, 205, 205, 205, 205, 205, 205, 206, 206, 206, 206, 206, 206, 206, 205, 205, 205, 205, 205, 205, 205, 205, 205, 206, 206, 205, 205, 205, 205, 205, 205, 205, 205, 205, 205], "cy": [83, 84, 85, 85, 86, 86, 86, 86, 86, 86, 86, 86, 86, 86, 86, 85, 85, 86, 86, 86, 85, 85, 84, 84, 84, 84, 84, 84, 85, 85, 85, 85, 85, 85, 86, 86, 87, 89, 91, 92, 92, 93, 94, 95, 96, 97, 97, 98, 99, 100, 100, 100, 100, 99, 99, 98, 98, 98, 98, 98, 99, 99, 99, 99, 99, 99, 100, 100, 100, 100, 100, 100, 100, 100, 100, 100, 100, 99, 100, 100, 100, 100, 99, 99, 99, 99, 99, 99, 99, 99, 99], "p": [0, 0.002, 0.006, 0.009, 0.01, 0.01, 0.012, 0.014, 0.017, 0.017, 0.017, 0.018, 0.019, 0.018, 0.018, 0.017, 0.019, 0.019, 0.02, 0.025, 0.035, 0.057, 0.089, 0.131, 0.181, 0.233, 0.291, 0.353, 0.42, 0.488, 0.555, 0.619, 0.682, 0.743, 0.8, 0.853, 0.905, 0.943, 0.975, 0.988, 0.995, 0.996, 0.996, 1, 1, 1, 1, 1, 0.998, 0.998, 0.997, 0.997, 0.998, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 0.998, 1, 1, 1, 1, 1, 1, 1, 0.997, 0.999, 0.999, 0.999, 0.999, 0.999, 0.999, 0.999, 0.999]},
	"arcane": {"path": "res://assets/fx/fx_arcane.png", "w": 240, "h": 116, "n": 54, "fps": 36, "mpp": 0.034, "anchor": Vector2(0, 0), "mode": "track", "lift": 1.0, "light": Color("#b070ff"), "le": 3.0, "env": [1, 2, 10, 8, 7, 17, 16, 15, 24, 22, 22, 31, 30, 29, 38, 38, 38, 38, 39, 40, 41, 42, 43, 44, 83, 69, 99, 79, 64, 93, 73, 60, 47, 83, 63, 49, 38, 66, 49, 36, 25, 17, 11, 7, 4, 3, 2, 1, 0, 0, 0, 0, 0, 0], "cx": [44, 44, 48, 51, 54, 55, 56, 57, 58, 59, 61, 63, 66, 68, 70, 72, 76, 81, 87, 92, 98, 105, 112, 127, 140, 153, 156, 158, 160, 162, 165, 164, 167, 170, 173, 173, 175, 177, 178, 178, 179, 179, 179, 178, 178, 179, 178, 180, 182, 185, 185, 185, 185, 185], "cy": [64, 63, 62, 60, 59, 59, 60, 60, 60, 60, 60, 61, 62, 62, 62, 62, 62, 61, 61, 61, 61, 61, 61, 61, 61, 61, 61, 61, 62, 62, 62, 62, 62, 61, 62, 62, 62, 62, 62, 61, 62, 62, 63, 63, 63, 63, 61, 56, 53, 50, 50, 50, 50, 50], "p": [0.002, 0.003, 0.032, 0.061, 0.085, 0.097, 0.103, 0.111, 0.123, 0.133, 0.149, 0.167, 0.187, 0.204, 0.22, 0.237, 0.278, 0.322, 0.368, 0.416, 0.468, 0.524, 0.584, 0.718, 0.824, 0.942, 0.963, 0.987, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1]},
	"hitflash": {"path": "res://assets/fx/fx_hitflash.png", "w": 80, "h": 64, "n": 16, "fps": 30, "mpp": 0.035, "anchor": Vector2(40, 54), "mode": "static", "lift": 0.0, "light": Color("#000000"), "le": 0.0, "env": [99, 83, 40, 31, 15, 22, 20, 18, 15, 15, 15, 0, 0, 0, 0, 0]},
	"levelup": {"path": "res://assets/fx/fx_levelup.png", "w": 176, "h": 138, "n": 97, "fps": 30, "mpp": 0.028, "anchor": Vector2(88, 114), "mode": "static", "lift": 0.0, "light": Color("#ffd060"), "le": 3.0, "env": [0, 4, 7, 11, 15, 16, 18, 17, 17, 99, 93, 87, 82, 78, 75, 71, 71, 68, 66, 66, 68, 65, 63, 60, 61, 59, 59, 58, 55, 54, 51, 47, 54, 50, 44, 38, 36, 34, 32, 32, 30, 29, 29, 29, 29, 28, 27, 28, 30, 31, 31, 31, 30, 28, 27, 26, 25, 25, 25, 26, 26, 26, 27, 27, 28, 27, 27, 26, 26, 25, 24, 25, 23, 19, 19, 15, 15, 14, 11, 8, 8, 5, 3, 2, 2, 2, 1, 1, 1, 1, 2, 1, 1, 1, 1, 1, 1]},
	"soul": {"path": "res://assets/fx/fx_soul.png", "w": 96, "h": 140, "n": 97, "fps": 30, "mpp": 0.034, "anchor": Vector2(48, 126), "mode": "static", "lift": 0.0, "light": Color("#9fd8ff"), "le": 2.0, "env": [2, 2, 4, 6, 8, 11, 13, 15, 18, 20, 20, 99, 92, 79, 77, 76, 70, 66, 61, 59, 55, 53, 50, 49, 48, 47, 44, 44, 44, 44, 44, 44, 44, 44, 43, 43, 43, 43, 43, 42, 42, 43, 42, 42, 42, 42, 42, 42, 41, 42, 41, 41, 41, 41, 41, 41, 40, 40, 39, 38, 37, 35, 35, 33, 30, 28, 26, 25, 22, 19, 18, 18, 19, 20, 21, 22, 22, 22, 21, 20, 19, 18, 17, 16, 14, 12, 10, 9, 6, 5, 3, 2, 1, 0, 0, 0, 0]},
	"storm": {"path": "res://assets/fx/sword_blade_storm.png", "w": 340, "h": 214, "n": 94, "fps": 30, "mpp": 0.028, "anchor": Vector2(219, 172), "mode": "static", "lift": 0.0, "light": Color("#9fd0ff"), "le": 6.0, "env": [0, 0, 2, 3, 5, 6, 7, 8, 9, 9, 9, 9, 9, 9, 9, 9, 10, 10, 12, 12, 12, 18, 17, 16, 17, 19, 18, 19, 22, 21, 23, 21, 21, 23, 22, 21, 23, 21, 23, 21, 20, 18, 17, 22, 22, 22, 22, 21, 40, 96, 89, 84, 80, 76, 73, 70, 67, 62, 97, 99, 92, 84, 73, 65, 55, 49, 43, 36, 31, 28, 24, 21, 18, 14, 9, 3, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]},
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
var ascii_material: ShaderMaterial
var ascii_preset_index := 0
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
var fx_textures: Dictionary = {}
var fx_instances: Array[Dictionary] = []
var fx_layer: FxLayer
var fx_glow_layer: FxLayer
var floater_layer: FloaterLayer
var floaters: Array[Dictionary] = []
var cd: Dictionary = {}
var crosshair_node: Crosshair
var aim_locked := false
var push_vel := Vector3.ZERO
var player_iframes := 0.0
var kael_visual: Node3D
var kael_leg_l: Node3D
var kael_leg_r: Node3D
var kael_cloak: Node3D
var kael_scarf: Node3D
var kael_flame: Node3D
var kael_time := 0.0
var walk_phase := 0.0
var enemy_visual: Node3D
var enemy_stone_mat: StandardMaterial3D
var enemy_state := ENEMY_CHASE
var enemy_state_t := 0.0
var enemy_strike_dir := Vector3(0.0, 0.0, 1.0)
var telegraph: MeshInstance3D
var telegraph_fill: MeshInstance3D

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
		if arg.begins_with("--preset="):
			apply_ascii_preset(int(arg.get_slice("=", 1)), false)
	_show_message("WASD MOVE | MOUSE LOOK/AIM | LMB SLASH x3 COMBO | HOLD LMB WHIRLWIND | SHIFT+LMB BLINK | RMB ARCANE | E STORM | Q BOOMERANG | R WAVE | X GRAVITY | Z VOID | SPACE DODGE | WHEEL ZOOM")
	set_process(true)
	set_physics_process(true)

const ASCII_PRESETS: Array[Dictionary] = [
	{"name": "SANCTUARY", "rows": 84, "contrast": 1.12, "brightness": 0.02, "gamma": 1.0, "color_intensity": 1.1, "cell_fill": 0.5, "edge_strength": 1.0, "effect_strength": 1.0},
	{"name": "COARSE", "rows": 52, "contrast": 1.3, "brightness": 0.04, "gamma": 0.9, "color_intensity": 1.15, "cell_fill": 0.45, "edge_strength": 1.2, "effect_strength": 1.0},
	{"name": "FINE", "rows": 120, "contrast": 1.1, "brightness": 0.02, "gamma": 1.0, "color_intensity": 1.1, "cell_fill": 0.6, "edge_strength": 0.8, "effect_strength": 1.0},
	{"name": "PIXEL ONLY", "rows": 84, "contrast": 1.0, "brightness": 0.0, "gamma": 1.0, "color_intensity": 1.0, "cell_fill": 0.5, "edge_strength": 1.0, "effect_strength": 0.0},
]
var ascii_rows := 84

func apply_ascii_preset(index: int, announce: bool = true) -> void:
	if ascii_material == null:
		return
	ascii_preset_index = posmod(index, ASCII_PRESETS.size())
	var preset: Dictionary = ASCII_PRESETS[ascii_preset_index]
	ascii_rows = int(preset["rows"])
	for key in ["contrast", "brightness", "gamma", "color_intensity", "cell_fill", "edge_strength", "effect_strength"]:
		ascii_material.set_shader_parameter(key, preset[key])
	_update_ascii_grid()
	if announce:
		_show_message("ASCII PRESET: " + String(preset["name"]) + "   (F1 to cycle)")

func _update_ascii_grid() -> void:
	# Glyph cells are a whole number of screen pixels so strokes never beat against the pixel grid.
	if ascii_material == null:
		return
	var display_size := get_viewport().get_visible_rect().size
	# Render at a fixed height but the window's aspect ratio, so nothing is stretched.
	var aspect := display_size.x / maxf(display_size.y, 1.0)
	var render_width := int(roundf(float(RENDER_SIZE.y) * aspect / 2.0)) * 2
	render_viewport.size = Vector2i(clampi(render_width, 640, 2400), RENDER_SIZE.y)
	var cell_h := maxf(6.0, roundf(display_size.y / float(ascii_rows)))
	var cell_w := maxf(4.0, roundf(cell_h * GLYPH_ASPECT))
	ascii_material.set_shader_parameter("display_size", display_size)
	ascii_material.set_shader_parameter("cell_px", Vector2(cell_w, cell_h))

func _build_render_pipeline() -> void:
	render_viewport = SubViewport.new()
	render_viewport.name = "LowResolution3D"
	render_viewport.process_mode = Node.PROCESS_MODE_PAUSABLE
	render_viewport.size = RENDER_SIZE
	render_viewport.own_world_3d = true
	render_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	render_viewport.msaa_3d = Viewport.MSAA_DISABLED
	render_viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	add_child(render_viewport)

	var display := TextureRect.new()
	display.name = "FullScreenGlyphDisplay"
	display.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	display.texture = render_viewport.get_texture()
	display.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	display.stretch_mode = TextureRect.STRETCH_SCALE
	display.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	display.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var ascii_shader := load("res://assets/shaders/full_ascii.gdshader") as Shader
	var glyph_texture := load("res://assets/ui/ascii_glyph_atlas.png") as Texture2D
	var shader_material := ShaderMaterial.new()
	shader_material.shader = ascii_shader
	shader_material.set_shader_parameter("source_texture", render_viewport.get_texture())
	shader_material.set_shader_parameter("glyph_atlas", glyph_texture)
	shader_material.set_shader_parameter("atlas_grid", Vector2(16.0, 5.0))
	shader_material.set_shader_parameter("glyph_count", 70.0)
	shader_material.set_shader_parameter("glyph_texels", Vector2(8.0, 12.0))
	display.material = shader_material
	ascii_material = shader_material
	add_child(display)
	get_viewport().size_changed.connect(_update_ascii_grid)
	_update_ascii_grid()

func _build_world() -> void:
	world_root = Node3D.new()
	world_root.name = "World"
	render_viewport.add_child(world_root)
	_build_lighting()
	_build_ground()
	_build_architecture()
	_build_vegetation()
	_build_path_dressing()
	_build_fireflies()
	_build_crystals()
	_build_player()
	_build_enemy()
	_build_camera()

func _build_lighting() -> void:
	var environment := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#0a1322")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#566a8e")
	env.ambient_light_energy = 0.62
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color("#0a1322")
	env.fog_density = 0.024
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_strength = 0.9
	env.glow_bloom = 0.08
	environment.environment = env
	world_root.add_child(environment)

	var moonlight := DirectionalLight3D.new()
	moonlight.name = "Moonlight"
	moonlight.rotation_degrees = Vector3(-46.0, -38.0, 0.0)
	moonlight.light_color = Color("#b7c6f0")
	moonlight.light_energy = 1.15
	moonlight.shadow_enabled = true
	moonlight.directional_shadow_max_distance = 38.0
	world_root.add_child(moonlight)

	# Warm amber fill near the combat area and cold cyan sanctuary glow.
	var amber := OmniLight3D.new()
	amber.name = "AmberBrazier"
	amber.light_color = Color("#ffb060")
	amber.light_energy = 1.0
	amber.omni_range = 8.0
	amber.position = Vector3(3.0, 2.5, -5.0)
	world_root.add_child(amber)
	var cyan := OmniLight3D.new()
	cyan.name = "SanctuaryGlow"
	cyan.light_color = Color("#5fd8ff")
	cyan.light_energy = 1.1
	cyan.omni_range = 9.0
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

func _build_ground() -> void:
	var ground := StaticBody3D.new()
	ground.name = "Ground"
	var ground_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(90.0, 90.0)
	ground_mesh.mesh = plane
	var ground_material := ShaderMaterial.new()
	ground_material.shader = load("res://assets/shaders/sanctuary_ground.gdshader") as Shader
	ground_mesh.material_override = ground_material
	ground.add_child(ground_mesh)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(90.0, 0.5, 90.0)
	collision.shape = shape
	collision.position.y = -0.25
	ground.add_child(collision)
	world_root.add_child(ground)

	# Stone path from the entrance to the hall steps, with moss-tinged slabs.
	var slab_a := _stone(Color("#363d4d"), 0.35)
	var slab_b := _stone(Color("#38483f"), 0.6)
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

func _build_lantern(position: Vector3, energy: float = 1.5) -> void:
	var stone := _stone(Color("#5e6678"), 0.3, 0.0, 3.0)
	var glow := _mat(Color("#ffb347"), 0.4, 0.0, Color("#ffa030"), 3.2)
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
	light.omni_range = 6.5
	light.position = position + Vector3(0.0, 1.5, 0.0)
	world_root.add_child(light)

func _build_gravestone(position: Vector3, yaw: float, height: float) -> void:
	var stone := _stone(Color("#4f586b"), 0.55, 0.0, 3.0)
	var moss := _mat(Color("#2c4a36"), 1.0)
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
	var wall := _stone(Color("#413f52"), 0.45, 0.62, 1.2)
	var wood := _mat(Color("#4a2e26"), 0.9)
	var slate := _roof_material(Color("#1c2540"), Color("#3a4a74"))
	var ridge := _mat(Color("#4a5a82"), 0.8)
	var window_glow := _mat(Color("#ffb04a"), 0.5, 0.0, Color("#ff9a2e"), 2.6)
	var hall_z := -18.0
	# Hall: raised plinth, steps, walls with lit windows, wooden pillars, tiered tile roofs.
	_add_box(world_root, Vector3(18.0, 0.5, 10.0), Vector3(0.0, 0.25, hall_z), _stone(Color("#4a5163"), 0.4, 0.25))
	_add_box(world_root, Vector3(5.5, 0.22, 1.4), Vector3(0.0, 0.11, -12.4), _stone(Color("#5d6578"), 0.25))
	_add_box(world_root, Vector3(5.0, 0.42, 1.0), Vector3(0.0, 0.21, -13.1), _stone(Color("#5d6578"), 0.25))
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
	hall_light.light_energy = 2.0
	hall_light.omni_range = 12.0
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
	var edge := _stone(Color("#323b50"), 0.55, 0.4, 1.0)
	_add_box(world_root, Vector3(50.0, 1.1, 0.8), Vector3(0.0, 0.55, 24.0), edge)
	_add_box(world_root, Vector3(0.8, 1.1, 50.0), Vector3(-25.0, 0.55, 0.0), edge)
	_add_box(world_root, Vector3(0.8, 1.1, 50.0), Vector3(25.0, 0.55, 0.0), edge)
	_add_box(world_root, Vector3(50.0, 1.1, 0.8), Vector3(0.0, 0.55, -25.0), edge)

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
	var bark := _mat(Color("#3a2d2a"), 0.95)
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
	var leaf_material := _mat(Color.WHITE, 0.8, 0.0, tint, 0.3)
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
	leaves.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world_root.add_child(leaves)

func _build_vegetation() -> void:
	# Grass lives in a few deliberate clusters (boundary, gravestones, tree roots, path edges),
	# so the ground shader and the stonework stay readable instead of being buried in blades.
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var patch_noise := FastNoiseLite.new()
	patch_noise.seed = 4
	patch_noise.frequency = 0.07
	var blade := PrismMesh.new()
	blade.size = Vector3(0.06, 1.0, 0.01)
	var grass_material := _mat(Color.WHITE, 1.0)
	grass_material.vertex_color_use_as_albedo = true
	grass_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var anchors: Array[Vector3] = [
		Vector3(-6.5, 0.0, 3.0), Vector3(8.6, 0.0, 5.2), Vector3(-8.3, 0.0, -9.8), Vector3(-10.5, 0.0, -5.0),
		Vector3(7.4, 0.0, -9.0), Vector3(-13.0, 0.0, 1.0), Vector3(12.5, 0.0, -2.0), Vector3(1.0, 0.0, 14.5),
	]
	var transforms: Array[Transform3D] = []
	var colors: Array[Color] = []
	var attempts := 0
	while transforms.size() < 2600 and attempts < 30000:
		attempts += 1
		var x := rng.randf_range(-23.0, 23.0)
		var z := rng.randf_range(-23.0, 23.0)
		if z > -12.5 and z < 15.0 and absf(x - _path_x(z)) < 2.0:
			continue
		if Vector2(x - 3.0, z + 5.0).length() < 6.2:
			continue
		if z < -12.0 and absf(x) < 10.0:
			continue
		var near_anchor := false
		for anchor in anchors:
			if Vector2(x - anchor.x, z - anchor.z).length() < 2.6:
				near_anchor = true
				break
		var at_edge := absf(x) > 19.0 or z > 18.0 or z < -21.0
		if not near_anchor and not at_edge:
			continue
		if patch_noise.get_noise_2d(x, z) < -0.2 and not near_anchor:
			continue
		var height := rng.randf_range(0.3, 0.62)
		if at_edge:
			height *= 1.2
		var tuft := rng.randi_range(3, 5)
		for blade_index in range(tuft):
			var bx := x + rng.randf_range(-0.14, 0.14)
			var bz := z + rng.randf_range(-0.14, 0.14)
			var h := height * rng.randf_range(0.7, 1.15)
			var basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)) * Basis(Vector3.RIGHT, rng.randf_range(-0.3, 0.3))
			basis = basis.scaled(Vector3(rng.randf_range(0.9, 1.3), h, 1.0))
			transforms.append(Transform3D(basis, Vector3(bx, h * 0.5, bz)))
			var tone := rng.randf_range(0.75, 1.1)
			if rng.randf() < 0.14:
				colors.append(Color(0.46 * tone, 0.55 * tone, 0.2 * tone))
			else:
				colors.append(Color(0.1 * tone, rng.randf_range(0.28, 0.4) * tone, 0.16 * tone))
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = blade
	multimesh.instance_count = transforms.size()
	for i in range(transforms.size()):
		multimesh.set_instance_transform(i, transforms[i])
		multimesh.set_instance_color(i, colors[i])
	var grass := MultiMeshInstance3D.new()
	grass.name = "InstancedGrass"
	grass.multimesh = multimesh
	grass.material_override = grass_material
	grass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world_root.add_child(grass)

	# Landmark teal tree beside the path, darker trees framing the edges.
	_build_tree(Vector3(-10.5, 0.0, -5.0), 3.6, Color("#3fb8a8"), 3)
	_build_tree(Vector3(-17.0, 0.0, 8.0), 3.0, Color("#1f5f66"), 5)
	_build_tree(Vector3(16.0, 0.0, 12.0), 3.2, Color("#1f5f66"), 9)
	_build_tree(Vector3(17.5, 0.0, -9.0), 3.0, Color("#256b66"), 11)


func _build_path_dressing() -> void:
	# Kerb stones along the path and two broken pillars give the middle ground structure.
	var rng := RandomNumberGenerator.new()
	rng.seed = 33
	var kerb_material := _stone(Color("#4d5568"), 0.5, 0.0, 4.0)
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

	var pillar_material := _stone(Color("#555d70"), 0.5, 0.5, 1.5)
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
	var crystal_material := _mat(Color("#2a5a78"), 0.24, 0.18, Color("#40d0ff"), 2.2)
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
		light.light_color = Color("#50d8ff")
		light.light_energy = 0.8
		light.omni_range = 5.0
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

	# Pale spectral swordsman: ice-white robe, wide conical hat with a glowing halo, glowing sash, blue-flame blade.
	var robe := _mat(Color("#c4d4ee"), 0.9, 0.0, Color("#2a4a80"), 0.35)
	robe.cull_mode = BaseMaterial3D.CULL_DISABLED
	var robe_dark := _mat(Color("#6578a6"), 0.9, 0.0, Color("#1c3366"), 0.3)
	robe_dark.cull_mode = BaseMaterial3D.CULL_DISABLED
	var cloth := _mat(Color("#8fa3cc"), 0.92)
	var wrap := _mat(Color("#3a4a78"), 0.92)
	var plate := _mat(Color("#dbe6fa"), 0.3, 0.5)
	var void_face := _mat(Color("#070a14"), 0.9)
	var glow := _mat(Color("#7ee0ff"), 0.2, 0.0, Color("#4fd0ff"), 4.2)
	var glow_soft := StandardMaterial3D.new()
	glow_soft.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow_soft.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow_soft.albedo_color = Color(0.35, 0.8, 1.0, 0.55)

	kael_visual = Node3D.new()
	kael_visual.name = "KaelModel"
	player.add_child(kael_visual)
	var visual := kael_visual

	# Legs (wide hakama-style trousers, mostly hidden by the robe) on hip pivots so they swing when running.
	for side in [-1.0, 1.0]:
		var pivot := Node3D.new()
		pivot.position = Vector3(side * 0.12, -0.26, 0.0)
		visual.add_child(pivot)
		_limb(pivot, Vector3(0.0, 0.0, 0.0), Vector3(0.0, -0.3, -0.03), 0.11, 0.09, cloth, 6)
		_limb(pivot, Vector3(0.0, -0.3, -0.03), Vector3(0.0, -0.56, 0.02), 0.09, 0.065, wrap, 6)
		_box(pivot, Vector3(0.14, 0.1, 0.3), Vector3(0.0, -0.58, -0.06), wrap)
		_box(pivot, Vector3(0.15, 0.03, 0.32), Vector3(0.0, -0.64, -0.06), glow_soft)
		if side < 0.0:
			kael_leg_l = pivot
		else:
			kael_leg_r = pivot

	# Torso: kimono-style wrap with a V collar and a glowing sash ring at the waist.
	_box(visual, Vector3(0.34, 0.2, 0.22), Vector3(0.0, -0.02, 0.0), cloth)
	_box(visual, Vector3(0.4, 0.32, 0.24), Vector3(0.0, 0.2, 0.0), robe)
	_box(visual, Vector3(0.05, 0.3, 0.03), Vector3(-0.07, 0.24, -0.135), glow, Vector3(0.0, 0.0, -18.0))
	_box(visual, Vector3(0.05, 0.3, 0.03), Vector3(0.07, 0.24, -0.135), glow, Vector3(0.0, 0.0, 18.0))
	_box(visual, Vector3(0.52, 0.08, 0.28), Vector3(0.0, 0.38, 0.0), robe)
	_glow_ring(visual, 0.18, 0.225, Vector3(0.0, -0.1, 0.0), glow, Vector3(1.0, 0.7, 0.85))
	_box(visual, Vector3(0.07, 0.34, 0.025), Vector3(0.1, -0.28, -0.13), glow_soft, Vector3(0.0, 0.0, 5.0))

	# Soft shoulders and wide sleeves; the sword arm is bent forward.
	for side in [-1.0, 1.0]:
		var shoulder := _part(visual, SphereMesh.new(), robe, Vector3(side * 0.3, 0.38, 0.0))
		(shoulder.mesh as SphereMesh).radius = 0.14
		(shoulder.mesh as SphereMesh).height = 0.24
	_limb(visual, Vector3(-0.3, 0.34, 0.0), Vector3(-0.38, 0.0, -0.04), 0.07, 0.1, robe, 6)
	_box(visual, Vector3(0.09, 0.09, 0.09), Vector3(-0.38, -0.1, -0.08), plate)
	_limb(visual, Vector3(0.3, 0.34, 0.0), Vector3(0.4, 0.1, -0.12), 0.07, 0.08, robe, 6)
	_limb(visual, Vector3(0.4, 0.1, -0.12), Vector3(0.34, 0.02, -0.32), 0.08, 0.11, robe, 6)
	_box(visual, Vector3(0.09, 0.09, 0.09), Vector3(0.34, 0.0, -0.34), plate)

	# Head: a dark empty face with two cyan eyes under a wide conical hat; a glowing halo rings the brim.
	var head := _part(visual, SphereMesh.new(), void_face, Vector3(0.0, 0.6, -0.01))
	(head.mesh as SphereMesh).radius = 0.14
	(head.mesh as SphereMesh).height = 0.28
	for side in [-1.0, 1.0]:
		_box(visual, Vector3(0.05, 0.025, 0.02), Vector3(side * 0.05, 0.62, -0.14), glow)
	var hat := _part(visual, CylinderMesh.new(), robe_dark, Vector3(0.0, 0.86, 0.0))
	(hat.mesh as CylinderMesh).top_radius = 0.03
	(hat.mesh as CylinderMesh).bottom_radius = 0.46
	(hat.mesh as CylinderMesh).height = 0.22
	(hat.mesh as CylinderMesh).radial_segments = 14
	(hat.mesh as CylinderMesh).rings = 1
	var brim := _glow_ring(visual, 0.435, 0.475, Vector3(0.0, 0.75, 0.0), glow, Vector3(1.0, 0.6, 1.0))
	brim.name = "HatHalo"
	_part(visual, SphereMesh.new(), glow, Vector3(0.0, 0.98, 0.0)).scale = Vector3(0.05, 0.05, 0.05)
	_box(visual, Vector3(0.22, 0.12, 0.18), Vector3(0.0, 0.5, -0.02), wrap)

	# Ragged back robe and front skirt (same torn-hem mesh), plus a trailing glowing ribbon.
	kael_scarf = Node3D.new()
	kael_scarf.position = Vector3(0.1, 0.46, 0.12)
	visual.add_child(kael_scarf)
	_box(kael_scarf, Vector3(0.07, 0.55, 0.02), Vector3(0.0, -0.27, 0.02), glow)
	kael_cloak = Node3D.new()
	kael_cloak.position = Vector3(0.0, 0.44, 0.13)
	visual.add_child(kael_cloak)
	var back_robe := _part(kael_cloak, _cloak_mesh(0.27, 0.5, 1.26, 0.02, 0.26, 0.24), robe, Vector3.ZERO)
	back_robe.name = "BackRobe"
	_box(kael_cloak, Vector3(0.03, 0.55, 0.012), Vector3(0.0, -0.45, 0.17), glow, Vector3(-10.0, 0.0, 0.0))
	var skirt := _part(visual, _cloak_mesh(0.2, 0.36, 0.66, 0.1, 0.22, 0.14), robe_dark, Vector3(0.0, -0.1, 0.0))
	skirt.rotation.y = PI
	skirt.name = "FrontSkirt"

	# Varynth: a blue-flame blade. Emissive core, a flickering flame sheath and its own light.
	sword_pivot = Node3D.new()
	sword_pivot.name = "VarynthPivot"
	sword_pivot.position = Vector3(0.36, 0.0, -0.34)
	sword_pivot.rotation.x = -0.32
	player.add_child(sword_pivot)
	var steel := _mat(Color("#bfeeff"), 0.15, 0.0, Color("#4fd0ff"), 2.4)
	var gold := _mat(Color("#8fa6d8"), 0.3, 0.8)
	var grip := _part(sword_pivot, CylinderMesh.new(), wrap, Vector3(0.0, 0.0, 0.0))
	(grip.mesh as CylinderMesh).top_radius = 0.025
	(grip.mesh as CylinderMesh).bottom_radius = 0.025
	(grip.mesh as CylinderMesh).height = 0.26
	grip.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	var pommel := _part(sword_pivot, SphereMesh.new(), glow, Vector3(0.0, 0.0, 0.15))
	(pommel.mesh as SphereMesh).radius = 0.045
	(pommel.mesh as SphereMesh).height = 0.09
	var guard := _part(sword_pivot, CylinderMesh.new(), gold, Vector3(0.0, 0.0, -0.15))
	(guard.mesh as CylinderMesh).top_radius = 0.1
	(guard.mesh as CylinderMesh).bottom_radius = 0.1
	(guard.mesh as CylinderMesh).height = 0.025
	var blade := _part(sword_pivot, BoxMesh.new(), steel, Vector3(0.0, 0.0, -0.72))
	(blade.mesh as BoxMesh).size = Vector3(0.09, 0.03, 1.1)
	var tip := _part(sword_pivot, PrismMesh.new(), steel, Vector3(0.0, 0.0, -1.32))
	(tip.mesh as PrismMesh).size = Vector3(0.09, 0.18, 0.03)
	tip.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	kael_flame = Node3D.new()
	kael_flame.position = Vector3(0.0, 0.0, -0.74)
	sword_pivot.add_child(kael_flame)
	var flame_mat := StandardMaterial3D.new()
	flame_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flame_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flame_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	flame_mat.albedo_color = Color(0.25, 0.7, 1.0, 0.5)
	var flame_box := BoxMesh.new()
	flame_box.size = Vector3(0.2, 0.12, 1.25)
	_part(kael_flame, flame_box, flame_mat, Vector3.ZERO)
	for i in range(5):
		var tongue := _part(kael_flame, PrismMesh.new(), flame_mat, Vector3(0.0, 0.1, -0.5 + float(i) * 0.25))
		(tongue.mesh as PrismMesh).size = Vector3(0.1, 0.24 - float(i % 2) * 0.08, 0.1)
	var blade_light := OmniLight3D.new()
	blade_light.light_color = Color("#6fd0ff")
	blade_light.light_energy = 1.3
	blade_light.omni_range = 4.0
	blade_light.position = Vector3(0.0, 0.1, -0.7)
	sword_pivot.add_child(blade_light)

	# Glowing ring on the ground under Kael (stays level, does not bob with the body).
	var ground_ring := _glow_ring(player, 0.52, 0.58, Vector3(0.0, -0.86, 0.0), glow_soft, Vector3(1.0, 0.25, 1.0))
	ground_ring.name = "GroundRing"

	kael_light = OmniLight3D.new()
	kael_light.name = "KaelRimLight"
	kael_light.light_color = Color("#7fd8ff")
	kael_light.light_energy = 1.4
	kael_light.omni_range = 6.0
	kael_light.position = Vector3(0.0, 1.2, 0.6)
	player.add_child(kael_light)
	world_root.add_child(player)

func _animate_kael(delta: float, speed_ratio: float) -> void:
	if not is_instance_valid(kael_visual):
		return
	kael_time += delta
	if is_instance_valid(kael_flame):
		kael_flame.scale = Vector3(1.0 + 0.18 * sin(kael_time * 23.0), 1.0 + 0.2 * sin(kael_time * 31.0 + 1.0), 1.0 + 0.05 * sin(kael_time * 17.0))
	var run := clampf(speed_ratio, 0.0, 1.7)
	var moving := run > 0.08
	if moving:
		walk_phase += delta * (5.0 + run * 6.0)
	var swing := sin(walk_phase) * 0.75 * minf(run, 1.0) if moving else 0.0
	var ease_k := 1.0 - exp(-delta * 14.0)
	kael_leg_l.rotation.x = lerpf(kael_leg_l.rotation.x, swing, ease_k)
	kael_leg_r.rotation.x = lerpf(kael_leg_r.rotation.x, -swing, ease_k)
	var bob := absf(sin(walk_phase)) * 0.04 * minf(run, 1.0) if moving else sin(kael_time * 1.8) * 0.01
	kael_visual.position.y = lerpf(kael_visual.position.y, bob, ease_k)
	var cloak_target := -0.06 - minf(run, 1.2) * 0.3 + sin(kael_time * 1.7) * 0.035
	kael_cloak.rotation.x = lerpf(kael_cloak.rotation.x, cloak_target, 1.0 - exp(-delta * 7.0))
	kael_cloak.rotation.z = sin(kael_time * 1.3 + walk_phase * 0.5) * 0.03 * (0.4 + run)
	kael_scarf.rotation.x = lerpf(kael_scarf.rotation.x, -0.15 - minf(run, 1.2) * 0.9 + sin(kael_time * 3.1) * 0.08, 1.0 - exp(-delta * 9.0))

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
	glow.light_color = Color("#b050ff")
	glow.light_energy = 1.2
	glow.omni_range = 5.0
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
	panel.size = Vector2(370.0, 186.0)
	panel.color = Color(0.015, 0.02, 0.035, 0.82)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	hud_label = Label.new()
	hud_label.position = Vector2(25.0, 20.0)
	hud_label.size = Vector2(350.0, 60.0)
	hud_label.add_theme_color_override("font_color", Color("#d9d9e8"))
	hud_label.add_theme_font_size_override("font_size", 14)
	hud_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hud_label)
	health_bar = _make_hud_bar(Vector2(25.0, 96.0), Vector2(330.0, 10.0), Color("#a94760"))
	health_bar.max_value = 100.0
	health_bar.value = player_health
	add_child(health_bar)
	enemy_health_bar = _make_hud_bar(Vector2(25.0, 116.0), Vector2(330.0, 8.0), Color("#8b4aa4"))
	enemy_health_bar.max_value = ENEMY_MAX_HEALTH
	enemy_health_bar.value = enemy_health
	add_child(enemy_health_bar)
	xp_bar = _make_hud_bar(Vector2(25.0, 132.0), Vector2(330.0, 6.0), Color("#d9a441"))
	xp_bar.max_value = float(_xp_needed())
	xp_bar.value = float(xp)
	add_child(xp_bar)
	cooldown_label = Label.new()
	cooldown_label.position = Vector2(25.0, 142.0)
	cooldown_label.size = Vector2(350.0, 34.0)
	cooldown_label.add_theme_color_override("font_color", Color("#9aa3c4"))
	cooldown_label.add_theme_font_size_override("font_size", 11)
	cooldown_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cooldown_label)
	fx_glow_layer = FxLayer.new(true)
	fx_glow_layer.name = "FxGlowLayer"
	fx_glow_layer.scale_mul = 1.8
	fx_glow_layer.alpha_mul = 0.2
	fx_glow_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fx_glow_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fx_glow_layer)
	fx_layer = FxLayer.new(false)
	fx_layer.name = "FxPixelLayer"
	fx_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fx_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fx_layer)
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
	message_label.add_theme_font_size_override("font_size", 13)
	message_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(message_label)
	hurt_overlay = ColorRect.new()
	hurt_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hurt_overlay.color = Color(0.8, 0.05, 0.08, 0.0)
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
		hurt_overlay.color.a = clampf(hurt_flash / 0.25, 0.0, 1.0) * 0.28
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
		camera_yaw -= event.relative.x * MOUSE_SENSITIVITY
		camera_pitch = clampf(camera_pitch + event.relative.y * MOUSE_SENSITIVITY, CAMERA_PITCH_MIN, CAMERA_PITCH_MAX)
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
				_gain_xp(_xp_needed() - xp)
			KEY_F1:
				apply_ascii_preset(ascii_preset_index + 1)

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
		_show_message(str(SKILL_NAME[skill]) + " unlocks at level " + str(SKILL_UNLOCK_LEVEL[skill]) + "  (F2 = debug level up)")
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
	var tween := create_tween()
	tween.tween_property(sword_pivot, "rotation:y", swing, 0.10)
	tween.tween_property(sword_pivot, "rotation:y", -swing * 0.8, 0.12)
	tween.tween_property(sword_pivot, "rotation:y", 0.0, 0.16)
	var forward := -player.global_transform.basis.z
	var slash_origin := _feet(player) + forward * 0.5
	_fx_spawn("slash", slash_origin, slash_origin + forward * 3.0, {"dest": slash_origin, "flipy": combo_index % 2 == 0})
	push_vel += forward * 3.5 # short lunge toward the cursor
	if not enemy_dead and is_instance_valid(enemy):
		var to_enemy := enemy.global_position - player.global_position
		if to_enemy.length() <= SLASH_REACH and forward.dot(to_enemy.normalized()) > 0.05:
			_damage_enemy(SLASH_DAMAGE + float(combo_index - 1) * 4.0, "SWORD HIT")
		else:
			_show_message("The blade cuts through the air. Turn toward your target.")

func _cast_combo_finisher() -> void:
	attack_cooldown = 0.95
	combo_window = 0.0
	combo_index = 0
	var forward := -player.global_transform.basis.z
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

func _cast_boomerang() -> void:
	if not _skill_ready("boomerang"):
		return
	_start_cooldown("boomerang")
	_cast_pose()
	var from := _feet(player)
	_fx_spawn("boomerang", from, from + _aim_direction() * BOOMERANG_RANGE)
	_show_message("SWORD BOOMERANG")

func _cast_energy_wave() -> void:
	if not _skill_ready("wave"):
		return
	_start_cooldown("wave")
	_cast_pose()
	attack_cooldown = 0.5
	var from := _feet(player)
	_fx_spawn("wave", from, from + _aim_direction() * WAVE_RANGE)
	_show_message("ENERGY WAVE")

func _dodge() -> void:
	if dodge_time > 0.0 or dodge_cooldown > 0.0 or player_dead:
		return
	dodge_time = 0.24
	dodge_cooldown = 0.72
	var direction := Vector3(player.velocity.x, 0.0, player.velocity.z).normalized()
	if direction.length_squared() < 0.01:
		direction = -player.global_transform.basis.z
	player.velocity.x = direction.x * 15.0
	player.velocity.z = direction.z * 15.0
	_show_message("SHADOW STEP")

# --- Pixel FX runtime ------------------------------------------------------------------------------------

func _fx_texture(key: String) -> Texture2D:
	if fx_textures.has(key):
		return fx_textures[key]
	var path: String = FX[key]["path"]
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path) as Texture2D
	if tex == null:
		var image := Image.load_from_file(ProjectSettings.globalize_path(path))
		if image != null:
			tex = ImageTexture.create_from_image(image)
	if tex == null:
		push_warning("FX sheet missing: " + path)
	fx_textures[key] = tex
	return tex

func _fx_spawn(key: String, origin: Vector3, target: Vector3 = Vector3.INF, options: Dictionary = {}) -> Dictionary:
	if _fx_texture(key) == null or not is_instance_valid(world_root):
		return {}
	var def: Dictionary = FX[key]
	var inst := {
		"key": key, "kind": key, "t": 0.0, "origin": origin,
		"target": origin if target == Vector3.INF else target,
		"flip": false, "mpp": float(def["mpp"]), "follow": "", "hit": false, "homing": false, "tick": 0, "light": null,
	}
	for option_key in options.keys():
		inst[option_key] = options[option_key]
	if float(def["le"]) > 0.0:
		var light := OmniLight3D.new()
		light.light_color = def["light"]
		light.omni_range = 8.0
		light.light_energy = 0.0
		world_root.add_child(light)
		inst["light"] = light
	fx_instances.append(inst)
	return inst

func _fx_free(inst: Dictionary) -> void:
	var light := inst.get("light") as OmniLight3D
	if light != null and is_instance_valid(light):
		light.queue_free()

func _update_fx(delta: float) -> void:
	if not is_instance_valid(fx_layer) or not is_instance_valid(camera):
		return
	var draws: Array = []
	var display_size := get_viewport().get_visible_rect().size
	var render_size := Vector2(render_viewport.size)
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
		var item := _fx_item(inst, frame, display_size, render_size)
		if not item.is_empty():
			draws.append(item)
	fx_layer.items = draws
	fx_layer.queue_redraw()
	fx_glow_layer.items = draws
	fx_glow_layer.queue_redraw()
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
	var light := inst.get("light") as OmniLight3D
	if light != null and is_instance_valid(light):
		var envelope: Array = FX[inst["key"]]["env"]
		light.global_position = _fx_world_point(inst, frame) + Vector3.UP * 1.2
		light.light_energy = float(envelope[frame]) / 99.0 * float(FX[inst["key"]]["le"])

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

func _fx_screen_angle(origin: Vector3, target: Vector3, lift: float) -> float:
	var dir := Vector3(target.x - origin.x, 0.0, target.z - origin.z)
	if dir.length_squared() < 0.01:
		return -PI * 0.5
	var from := origin + Vector3.UP * lift
	var delta := camera.unproject_position(from + dir.normalized() * 3.0) - camera.unproject_position(from)
	if delta.length() < 2.0:
		return -PI * 0.5
	return delta.angle()

func _fx_item(inst: Dictionary, frame: int, display_size: Vector2, render_size: Vector2) -> Dictionary:
	var key: String = inst["key"]
	var def: Dictionary = FX[key]
	var tex := _fx_texture(key)
	var mode: String = def["mode"]
	var lift: float = def["lift"]
	var anchor: Vector2 = def["anchor"]
	var angle := 0.0
	var flip := bool(inst["flip"])
	if mode == "track":
		anchor = Vector2(float((def["cx"] as Array)[frame]), float((def["cy"] as Array)[frame]))
	if mode != "static":
		angle = _fx_screen_angle(inst["origin"], inst["target"], lift)
		if cos(angle) < 0.0:
			flip = true
			angle += PI
	var world := _fx_world_point(inst, frame) + Vector3.UP * lift
	if camera.is_position_behind(world):
		return {}
	var depth := (world - camera.global_position).dot(-camera.global_transform.basis.z)
	if depth < 0.5:
		return {}
	var px_per_metre := display_size.y / (2.0 * depth * tan(deg_to_rad(camera.fov * 0.5)))
	var pixel_scale := maxf(1.0, snappedf(px_per_metre * float(inst["mpp"]), 0.5))
	var screen_pos := (camera.unproject_position(world) * (display_size / render_size)).round()
	var frame_w: int = def["w"]
	var frame_h: int = def["h"]
	var columns := maxi(1, int(tex.get_width()) / frame_w)
	var src := Rect2(float((frame % columns) * frame_w), float((frame / columns) * frame_h), float(frame_w), float(frame_h))
	return {"tex": tex, "pos": screen_pos, "anchor": anchor, "size": Vector2(frame_w, frame_h), "src": src, "scale": pixel_scale, "angle": angle, "flip": flip, "flipy": bool(inst.get("flipy", false)), "alpha": 1.0}

func _add_floater(world: Vector3, text: String, color: Color, font_size: int = 18) -> void:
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
	floater_layer.items = draws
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
	_fx_spawn("hitflash", _feet(enemy), _feet(enemy), {"follow": "enemy", "mpp": 0.043})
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
	cam_shake = maxf(cam_shake, 0.5)
	var knock := Vector3(from_direction.x, 0.0, from_direction.z)
	if knock.length() > 0.01:
		push_vel = knock.normalized() * 9.0
	_fx_spawn("hitflash", _feet(player), _feet(player), {"follow": "player", "mpp": 0.034})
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

func _level_up() -> void:
	level += 1
	player_max_health += 10.0
	player_health = player_max_health
	damage_mult += 0.10
	cooldown_mult = maxf(0.6, cooldown_mult * 0.97)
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
	if is_instance_valid(telegraph) or not is_instance_valid(world_root):
		return
	telegraph = MeshInstance3D.new()
	telegraph.name = "SentinelStrikeZone"
	var zone := BoxMesh.new()
	zone.size = Vector3(ENEMY_STRIKE_WIDTH, 0.03, ENEMY_STRIKE_LENGTH)
	telegraph.mesh = zone
	var outline := StandardMaterial3D.new()
	outline.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	outline.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	outline.albedo_color = Color(1.0, 0.3, 0.2, 0.22)
	telegraph.material_override = outline
	telegraph.visible = false
	world_root.add_child(telegraph)
	telegraph_fill = MeshInstance3D.new()
	telegraph_fill.mesh = zone
	var fill := StandardMaterial3D.new()
	fill.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fill.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fill.albedo_color = Color(1.0, 0.16, 0.1, 0.62)
	telegraph_fill.material_override = fill
	telegraph.add_child(telegraph_fill)

func _set_telegraph(active: bool, direction: Vector3 = Vector3.FORWARD, ramp: float = 0.0) -> void:
	if not is_instance_valid(telegraph):
		return
	telegraph.visible = active
	if not active or not is_instance_valid(enemy):
		return
	var centre := Vector3(enemy.global_position.x, 0.1, enemy.global_position.z) + direction * (ENEMY_STRIKE_START + ENEMY_STRIKE_LENGTH * 0.5)
	telegraph.global_position = centre
	telegraph.rotation = Vector3(0.0, atan2(-direction.x, -direction.z), 0.0)
	var r := clampf(ramp, 0.02, 1.0)
	telegraph_fill.scale = Vector3(1.0, 1.6, r)
	telegraph_fill.position = Vector3(0.0, 0.02, ENEMY_STRIKE_LENGTH * 0.5 * (1.0 - r))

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
			_fx_spawn("hitflash", slam, slam, {"mpp": 0.07})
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
	hud_label.text = "THE HOLLOW CROWN  //  THE LAST SANCTUARY\n"
	hud_label.text += "KAEL  LV " + str(level) + "   VITALITY  " + str(roundi(player_health)) + " / " + str(roundi(player_max_health)) + "\n"
	hud_label.text += "CORRUPTED SENTINEL   " + enemy_text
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
			var state := "ok" if left <= 0.0 else str(snappedf(left, 0.1))
			if not _skill_unlocked(skill):
				state = "L" + str(SKILL_UNLOCK_LEVEL[skill])
			text += str(part[0]) + " " + state + ("\n" if index == 3 else "   ")
			index += 1
		cooldown_label.text = text

func _show_message(value: String) -> void:
	if is_instance_valid(message_label):
		message_label.text = value

func _run_selftest() -> void:
	await get_tree().create_timer(0.6).timeout
	print("SELFTEST mouse_mode=", Input.mouse_mode, " pitch=", snapped(camera_pitch, 0.001), " distance=", camera_distance)
	print("SELFTEST aim_dir=", _aim_direction(), " aim_point=", _mouse_ground_point())
	var centre_ray := camera.project_ray_normal(Vector2(render_viewport.size) * 0.5)
	print("SELFTEST camera looks down y=", snapped(centre_ray.y, 0.001))
