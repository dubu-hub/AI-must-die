extends Node2D

const GROUND_Y := 592.0

var kind: String = 'coin'
var size: Vector2 = Vector2(38, 38)
var breakable: bool = false
var dead: bool = false
var drift: float = 0.0
var t: float = 0.0


func setup(k: String, x: float, y_bottom: float) -> Node2D:
    kind = k
    match k:
        'spike':
            size = Vector2(96, 44)
        'crate':
            size = Vector2(72, 72)
            breakable = true
        'bar':
            size = Vector2(170, 150)
        'enemy':
            size = Vector2(60, 112)
            breakable = true
            drift = 150.0
        'crow':
            size = Vector2(76, 46)
            breakable = true
            drift = 90.0
        _:
            size = Vector2(38, 38)
    position = Vector2(x, y_bottom - size.y / 2.0)
    t = randf() * 6.0
    return self


func rect() -> Rect2:
    return Rect2(position - size / 2.0, size)


func hurts() -> bool:
    return kind != 'coin'


func _process(delta: float) -> void:
    if dead:
        return
    t += delta
    if drift != 0.0:
        position.x -= drift * delta
    if kind == 'coin' or kind == 'crow' or kind == 'enemy':
        queue_redraw()


func smash() -> void:
    if dead:
        return
    dead = true
    var tw := create_tween().set_parallel(true)
    tw.tween_property(self, 'modulate:a', 0.0, 0.25)
    tw.tween_property(self, 'scale', Vector2(1.5, 1.5), 0.25)
    tw.chain().tween_callback(queue_free)


func _draw() -> void:
    match kind:
        'spike':
            _draw_spike()
        'crate':
            _draw_crate()
        'bar':
            _draw_bar()
        'enemy':
            _draw_enemy()
        'crow':
            _draw_crow()
        _:
            _draw_coin()


func _draw_spike() -> void:
    var hw := size.x / 2.0
    var hh := size.y / 2.0
    var n := 3
    var w := size.x / n
    for i in n:
        var x0 := -hw + i * w
        var tri := PackedVector2Array([Vector2(x0, hh), Vector2(x0 + w / 2.0, -hh), Vector2(x0 + w, hh)])
        draw_colored_polygon(tri, Color(0.2, 0.27, 0.42))
        tri.append(tri[0])
        draw_polyline(tri, Color(0.78, 0.88, 1.0), 3.0)


func _draw_crate() -> void:
    var r := Rect2(-size / 2.0, size)
    var edge := Color(0.98, 0.62, 0.3)
    draw_rect(r, Color(0.42, 0.19, 0.13))
    draw_rect(r, edge, false, 4.0)
    draw_line(r.position, r.end, edge, 4.0)
    draw_line(Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.position.y), edge, 4.0)


func _draw_bar() -> void:
    var r := Rect2(-size / 2.0, size)
    var top := -position.y
    var rope := Color(0.55, 0.3, 0.2)
    draw_line(Vector2(-50, top), Vector2(-50, r.position.y), rope, 6.0)
    draw_line(Vector2(50, top), Vector2(50, r.position.y), rope, 6.0)
    draw_rect(r, Color(0.45, 0.1, 0.12))
    draw_rect(r, Color(0.95, 0.75, 0.3), false, 4.0)
    draw_circle(Vector2.ZERO, 30.0, Color(0.95, 0.75, 0.3))
    draw_circle(Vector2.ZERO, 22.0, Color(0.45, 0.1, 0.12))
    draw_circle(Vector2.ZERO, 9.0, Color(0.95, 0.75, 0.3))


func _draw_enemy() -> void:
    var hh := size.y / 2.0
    var bob := sin(t * 10.0) * 3.0
    var sw := sin(t * 10.0) * 10.0
    var dark := Color(0.05, 0.07, 0.16)
    var rim := Color(0.45, 0.6, 0.95)
    var red := Color(0.7, 0.12, 0.12)
    draw_line(Vector2(-9, hh - 30), Vector2(-9 + sw, hh), dark, 12.0)
    draw_line(Vector2(9, hh - 30), Vector2(9 - sw, hh), dark, 12.0)
    draw_rect(Rect2(-20, -hh + 38 + bob, 40, 46), dark)
    draw_rect(Rect2(-20, -hh + 38 + bob, 40, 46), rim, false, 2.0)
    draw_circle(Vector2(0, -hh + 22 + bob), 21.0, dark)
    draw_arc(Vector2(0, -hh + 22 + bob), 21.0, 0.0, TAU, 24, rim, 2.0)
    draw_rect(Rect2(-21, -hh + 18 + bob, 42, 8), red)
    draw_circle(Vector2(-9, -hh + 22 + bob), 3.0, Color(1, 0.9, 0.4))
    draw_colored_polygon(PackedVector2Array([Vector2(18, -hh + 20 + bob), Vector2(52, -hh + 8 + bob + sw), Vector2(46, -hh + 30 + bob)]), red)


func _draw_crow() -> void:
    var f := sin(t * 14.0) * 22.0
    var wing := Color(0.14, 0.18, 0.36)
    draw_colored_polygon(PackedVector2Array([Vector2(-8, -2), Vector2(18, -2), Vector2(4, -34 + f)]), wing)
    draw_colored_polygon(PackedVector2Array([Vector2(-8, 2), Vector2(18, 2), Vector2(4, 30 - f)]), wing)
    draw_circle(Vector2.ZERO, 17.0, Color(0.06, 0.08, 0.18))
    draw_arc(Vector2.ZERO, 17.0, 0.0, TAU, 20, Color(0.45, 0.6, 0.95), 2.0)
    draw_colored_polygon(PackedVector2Array([Vector2(-15, -4), Vector2(-34, 3), Vector2(-15, 9)]), Color(0.95, 0.6, 0.2))
    draw_circle(Vector2(-8, -5), 3.0, Color(1, 0.3, 0.25))


func _draw_coin() -> void:
    var w: float = abs(cos(t * 4.0)) * 0.7 + 0.3
    var pts := PackedVector2Array()
    for i in 20:
        var a := TAU * i / 20.0
        pts.append(Vector2(cos(a) * 17.0 * w, sin(a) * 17.0))
    draw_colored_polygon(pts, Color(1.0, 0.8, 0.25))
    pts.append(pts[0])
    draw_polyline(pts, Color(1.0, 0.95, 0.65), 2.5)
