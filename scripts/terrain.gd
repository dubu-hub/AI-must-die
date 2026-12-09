extends Node2D
## 地面、斜坡与绳索共用的单向承托面。

const GROUND_TEXTURE := preload('res://assets/bg/ground.png')
const COLLAPSE_DELAY := 0.82

var kind := 'rope'
var width := 1200.0
var tint := Color.WHITE
var map_id := 'ember'
var end_height := 0.0
var floor_bottom := 760.0
var solid := true
var broken_left := false
var broken_right := false
var triggered := false
var collapse_time := 0.0
var fall_time := 0.0


func setup(type: String, x: float, y: float, length: float, color: Color, location: String, to_y: float = NAN) -> void:
    kind = type
    position = Vector2(x, y)
    width = length
    tint = color
    map_id = location
    end_height = y if is_nan(to_y) else to_y
    solid = kind != 'gap'
    texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED


func height_at(x: float) -> float:
    return lerpf(position.y, end_height, clampf((x - position.x) / width, 0.0, 1.0))


func supports(x: float) -> bool:
    return solid and x >= position.x - 0.05 and x <= position.x + width + 0.05


func step(delta: float, run_speed: float, player_x: float) -> void:
    if kind != 'fragile':
        return
    if not triggered and position.x - player_x <= run_speed * 1.05:
        triggered = true
    if triggered and solid:
        collapse_time += delta
        if collapse_time >= COLLAPSE_DELAY:
            solid = false
    elif not solid:
        fall_time += delta
    if triggered:
        queue_redraw()


func _draw() -> void:
    if kind == 'rope':
        for x in [0.0, width]:
            draw_line(Vector2(x, -36), Vector2(x, 50), Color('#3b2c2b'), 12.0, true)
            draw_line(Vector2(x - 10, 0), Vector2(x + 10, 0), tint, 4.0, true)
        draw_line(Vector2.ZERO, Vector2(width, 0), Color('#352b31'), 10.0, true)
        draw_line(Vector2(0, -2), Vector2(width, -2), Color('#e8c38c'), 4.0, true)
        for x in range(12, int(width), 24):
            draw_line(Vector2(x, -4), Vector2(x + 7, 4), Color('#82654e'), 2.0, true)
    elif kind == 'gap':
        # 裂口中只保留渊底阴影，露出地图背景。
        draw_rect(Rect2(0, 125, width, 100), Color('#07101b70'))
    elif kind == 'fragile':
        _draw_fragile()
    elif kind == 'ground' or kind == 'slope':
        _draw_ground()
    else:
        var face := Color('#28343e') if map_id != 'lantern' else Color('#533b32')
        draw_rect(Rect2(0, 0, width, 42), face)
        draw_rect(Rect2(0, 0, width, 7), tint)
        for x in range(8, int(width), 46):
            draw_line(Vector2(x, 12), Vector2(x + 18, 33), tint.darkened(0.48), 3.0, true)
        if map_id == 'moon':
            for x in range(0, int(width), 24):
                draw_arc(Vector2(x + 12, 5), 12, 0, PI, 9, tint, 2.0, true)


func _draw_ground() -> void:
    var dy := end_height - position.y
    var points := PackedVector2Array([Vector2.ZERO, Vector2(width, dy), Vector2(width, floor_bottom - position.y), Vector2(0, floor_bottom - position.y)])
    var uv := PackedVector2Array()
    for point in points:
        uv.append(point / Vector2(256, 128))
    if map_id == 'ink':
        draw_colored_polygon(points, tint)
    else:
        draw_polygon(points, PackedColorArray([tint]), uv, GROUND_TEXTURE)
    var rim := Color('#d8f5ff') if map_id == 'snow' else tint.lightened(0.42)
    draw_line(Vector2.ZERO, Vector2(width, dy), Color('#101e2b'), 12.0, true)
    draw_line(Vector2(0, 2), Vector2(width, dy + 2), rim, 5.0, true)
    if map_id == 'moon':
        for x in range(0, int(width), 32):
            var y := dy * x / width
            draw_arc(Vector2(x + 16, y + 7), 16, 0, PI, 10, rim.darkened(0.3), 2.0, true)
    if broken_left:
        _draw_edge(0.0, 0.0, 1.0)
    if broken_right:
        _draw_edge(width, dy, -1.0)


func _draw_edge(x: float, y: float, direction: float) -> void:
    var crack := PackedVector2Array([Vector2(x, y), Vector2(x + direction * 17, y + 26), Vector2(x + direction * 6, y + 53), Vector2(x + direction * 24, y + 81), Vector2(x + direction * 14, y + 142)])
    draw_polyline(crack, Color('#080f19'), 5.0, true)
    draw_line(Vector2(x, y), Vector2(x, floor_bottom - position.y), tint.lightened(0.35), 3.0, true)


func _draw_fragile() -> void:
    var flash := triggered and int(collapse_time * 14.0) % 2 == 0
    var rim := Color('#ffd996') if flash else tint.lightened(0.45)
    for x in range(0, int(ceil(width)), 44):
        var block_width := minf(42, width - x)
        var drop := 0.0 if solid else fall_time * fall_time * 1050.0 + fall_time * (x % 5) * 35.0
        var shake := sin(collapse_time * 70.0 + x) * 2.0 if triggered and solid else 0.0
        var origin := Vector2(x, drop + shake)
        draw_rect(Rect2(origin, Vector2(block_width, 32)), tint.darkened(0.45))
        draw_line(origin, origin + Vector2(block_width, 0), rim, 5.0, true)
        draw_polyline(PackedVector2Array([origin + Vector2(23, 2), origin + Vector2(15, 12), origin + Vector2(26, 21), origin + Vector2(18, 31)]), Color('#101724'), 3.0, true)
    if solid:
        draw_line(Vector2(0, 34), Vector2(width, 34), tint.darkened(0.2), 3.0, true)
