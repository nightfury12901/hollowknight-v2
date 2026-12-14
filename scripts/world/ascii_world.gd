extends Node2D

const TILE_SIZE := 32
const MAP_WIDTH := 64
const MAP_HEIGHT := 44

var _font: Font
var _obstacles: Array[Vector2i] = []

func _ready() -> void:
    _font = ThemeDB.fallback_font
    _build_obstacles()
    queue_redraw()

func _build_obstacles() -> void:
    # Perimeter walls.
    for x in range(MAP_WIDTH):
        _add_obstacle(Vector2i(x, 0))
        _add_obstacle(Vector2i(x, MAP_HEIGHT - 1))
    for y in range(1, MAP_HEIGHT - 1):
        _add_obstacle(Vector2i(0, y))
        _add_obstacle(Vector2i(MAP_WIDTH - 1, y))

    # Ruined pillars and broken walls. Keep the central courtyard open.
    var fixed_obstacles: Array[Vector2i] = [
        Vector2i(12, 9), Vector2i(12, 10), Vector2i(12, 11),
        Vector2i(13, 11), Vector2i(14, 11),
        Vector2i(27, 7), Vector2i(28, 7), Vector2i(29, 7),
        Vector2i(29, 8), Vector2i(29, 9),
        Vector2i(44, 12), Vector2i(45, 12), Vector2i(46, 12),
        Vector2i(46, 13), Vector2i(46, 14),
        Vector2i(19, 28), Vector2i(20, 28), Vector2i(21, 28),
        Vector2i(21, 29), Vector2i(21, 30),
        Vector2i(39, 31), Vector2i(40, 31), Vector2i(41, 31)
    ]
    for cell in fixed_obstacles:
        _add_obstacle(cell)

func _add_obstacle(cell: Vector2i) -> void:
    if _obstacles.has(cell):
        return
    _obstacles.append(cell)
    var body := StaticBody2D.new()
    body.collision_layer = 1
    body.collision_mask = 0
    body.position = Vector2((cell.x + 0.5) * TILE_SIZE, (cell.y + 0.5) * TILE_SIZE)
    var shape_node := CollisionShape2D.new()
    var shape := RectangleShape2D.new()
    shape.size = Vector2(TILE_SIZE, TILE_SIZE)
    shape_node.shape = shape
    body.add_child(shape_node)
    add_child(body)

func _draw() -> void:
    if _font == null:
        return
    draw_rect(Rect2(Vector2.ZERO, Vector2(MAP_WIDTH, MAP_HEIGHT) * TILE_SIZE), Color("11151a"))
    for y in range(MAP_HEIGHT):
        for x in range(MAP_WIDTH):
            var cell := Vector2i(x, y)
            var origin := Vector2(x * TILE_SIZE, y * TILE_SIZE)
            var is_wall := _obstacles.has(cell)
            if is_wall:
                draw_rect(Rect2(origin, Vector2(TILE_SIZE, TILE_SIZE)), Color("24202b"))
                var glyph := "#"
                var tint := Color("897b91")
                if (x + y) % 3 == 0:
                    glyph = "â–“"
                    tint = Color("655c70")
                draw_string(_font, origin + Vector2(8, 23), glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, tint)
            else:
                var selector := (x * 13 + y * 7) % 19
                var glyph := "."
                var tint := Color("41434a", 0.75)
                if selector == 0:
                    glyph = "Â·"
                    tint = Color("6f6876", 0.65)
                elif selector == 5:
                    glyph = "'"
                    tint = Color("68606d", 0.55)
                elif selector == 11:
                    glyph = "â–‘"
                    tint = Color("37333f", 0.8)
                draw_string(_font, origin + Vector2(9, 22), glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, tint)

    # Broken statue / sanctuary landmark.
    var landmark := Vector2(31 * TILE_SIZE, 19 * TILE_SIZE)
    draw_string(_font, landmark + Vector2(0, 0), "â•”â•â•â•â•â•â•â•—", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("8b718f"))
    draw_string(_font, landmark + Vector2(0, 23), "â•‘  â€    â•‘", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("b3a1b8"))
    draw_string(_font, landmark + Vector2(0, 46), "â•šâ•â•â•â•â•â•â•", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("8b718f"))
