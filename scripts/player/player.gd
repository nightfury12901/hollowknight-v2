extends CharacterBody2D

@export var walk_speed: float = 185.0
@export var sprint_multiplier: float = 1.45

var _facing: Vector2 = Vector2.RIGHT
var _font: Font

func _ready() -> void:
    _font = ThemeDB.fallback_font
    queue_redraw()

func _physics_process(_delta: float) -> void:
    var direction := Vector2.ZERO
    if Input.is_physical_key_pressed(KEY_W):
        direction.y -= 1.0
    if Input.is_physical_key_pressed(KEY_S):
        direction.y += 1.0
    if Input.is_physical_key_pressed(KEY_A):
        direction.x -= 1.0
    if Input.is_physical_key_pressed(KEY_D):
        direction.x += 1.0

    if direction.length_squared() > 1.0:
        direction = direction.normalized()

    var speed := walk_speed
    if Input.is_key_pressed(KEY_SHIFT):
        speed *= sprint_multiplier

    velocity = direction * speed
    move_and_slide()

    var aim := get_global_mouse_position() - global_position
    if aim.length_squared() > 16.0:
        _facing = aim.normalized()
    queue_redraw()

func _draw() -> void:
    # Stylised temporary character mark; replace with animated character art later.
    draw_circle(Vector2(0, 3), 13.0, Color(0.02, 0.015, 0.035, 0.65))
    var cloak := PackedVector2Array([
        Vector2(-10, -7), Vector2(8, -8), Vector2(12, 10),
        Vector2(0, 15), Vector2(-12, 9)
    ])
    draw_colored_polygon(cloak, Color("292333"))
    draw_polyline(PackedVector2Array([
        Vector2(-10, -7), Vector2(8, -8), Vector2(12, 10),
        Vector2(0, 15), Vector2(-12, 9), Vector2(-10, -7)
    ]), Color("8d789b"), 1.2)
    draw_circle(Vector2(0, -5), 6.0, Color("d8cbdc"))
    draw_circle(Vector2(2, -6), 2.0, Color("9d5fc0"))

    var sword_start := _facing * 7.0
    var sword_end := _facing * 29.0
    draw_line(sword_start, sword_end, Color("d8d2e0"), 3.0, true)
    draw_line(sword_start - _facing.orthogonal() * 4.0,
        sword_start + _facing.orthogonal() * 4.0, Color("9c7cae"), 2.0, true)

    if _font:
        draw_string(_font, Vector2(-4, 29), "KAEL", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color("c5b5ce"))
