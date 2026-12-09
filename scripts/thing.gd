extends Node2D

const GROUND_Y := 592.0
const Data := preload('res://scripts/map_data.gd')
const Terrain := preload('res://scripts/terrain.gd')

var kind: String = 'coin'
var size: Vector2 = Vector2(38, 38)
var breakable: bool = false
var dead: bool = false
var passed_player := false
var drift: float = 0.0
var t: float = 0.0
var is_monster := false
var behavior := ''
var texture: Texture2D
var lane_y := GROUND_Y
var triggered := false
var age := 0.0
var rise := 0.0
var start_x := 0.0
var aim_y := 0.0
var tint := Color('#ffb879')
var surface: Terrain
var falling := false
var fall_velocity := 0.0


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
    lane_y = y_bottom
    if Data.ENEMIES.has(k):
        var data: Dictionary = Data.ENEMIES[k]
        is_monster = true
        size = data['size']
        behavior = data['behavior']
        breakable = true
        texture = load('res://assets/enemies/%s.png' % k)
        position = Vector2(x, lane_y - size.y / 2.0)
        if behavior == 'descend':
            position.y = -size.y
        elif behavior == 'arc':
            position.y = lane_y - 190.0
        elif behavior == 'straight':
            position.y = lane_y - 72.0
            drift = 180.0
    if k.begins_with('ink_'):
        tint = Color('#b94731')
    t = randf() * 6.0
    return self


func rect() -> Rect2:
    return Rect2(position - size / 2.0, size).grow(-4.0)


func hurts() -> bool:
    if behavior == 'emerge':
        return triggered and rise >= 0.8
    if behavior == 'descend':
        return triggered and age >= 0.65
    return kind != 'coin'


func step(delta: float, run_speed: float, target: Vector2) -> void:
    if dead:
        return
    t += delta
    if is_monster:
        _move_monster(delta, run_speed, target)
    if drift != 0.0:
        position.x -= drift * delta
    _follow_surface(delta, run_speed)
    if position.x < 1400 and (is_monster or kind == 'coin'):
        queue_redraw()


func _follow_surface(delta: float, run_speed: float) -> void:
    if falling:
        fall_velocity += 2600.0 * delta
        position.y += fall_velocity * delta
        lane_y = position.y + size.y * 0.5
        if position.y > 950.0:
            queue_free()
        return
    if not is_instance_valid(surface) or (behavior not in ['charge', 'emerge'] and kind not in ['spike', 'crate']):
        return
    if not surface.supports(position.x):
        var next: Terrain
        for candidate: Terrain in surface.get_parent().get_children():
            if (candidate.supports(position.x)
                    and absf(candidate.height_at(position.x) - lane_y) <= (run_speed + absf(drift)) * delta * 0.6 + 4.0):
                next = candidate
                break
        if next == null:
            falling = true
            return
        surface = next
    lane_y = surface.height_at(position.x)
    position.y = lane_y - size.y * 0.5


func _move_monster(delta: float, run_speed: float, target: Vector2) -> void:
    var distance := position.x - target.x
    if not triggered and distance <= run_speed * 1.6 + 240.0:
        triggered = true
        age = 0.0
        start_x = position.x
        # 飞行小怪只在起手时瞄准，并限制在当前跑道附近，保留上方跳跃空间。
        aim_y = clampf(target.y - 75.0, lane_y - 130.0, lane_y - 50.0)
    if not triggered:
        return
    age += delta
    match behavior:
        'emerge':
            rise = clampf((age - 0.65) / 0.18, 0.0, 1.0)
        'charge':
            if age >= (0.55 if kind == 'ink_crab' else 0.65):
                drift = 260.0
        'descend':
            var descent := smoothstep(0.5, 1.25, age)
            position.y = lerpf(-size.y, lane_y - size.y * 0.5, descent)
        'arc':
            if kind == 'ink_raven' and age < 0.45:
                return
            drift = 120.0
            var progress := clampf((start_x - position.x) / maxf(start_x - target.x, 1.0), 0, 1)
            position.y = lerpf(lane_y - 190.0, aim_y, progress) - sin(progress * PI) * 85.0


func smash(fragmented := false) -> void:
    if dead:
        return
    dead = true
    if fragmented:
        hide()
        queue_free()
        return
    var tw := create_tween().set_parallel(true)
    tw.tween_property(self, 'modulate:a', 0.0, 0.25)
    tw.tween_property(self, 'scale', Vector2(1.5, 1.5), 0.25)
    tw.chain().tween_callback(queue_free)


func _draw() -> void:
    if is_monster:
        _draw_monster()
        return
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


func _draw_monster() -> void:
    var bottom := lane_y - position.y
    if behavior == 'emerge':
        if not triggered:
            return
        draw_line(Vector2(-size.x * 0.5, bottom), Vector2(size.x * 0.5, bottom), tint, 3.0, true)
        if rise <= 0.0:
            draw_arc(Vector2(0, bottom - 3), 24 + sin(t * 18) * 3, PI, TAU, 16, tint, 2.0, true)
            return
        draw_texture_rect(texture, Rect2(-size.x * 0.5, bottom - size.y * rise, size.x, size.y * rise), false)
        return
    if behavior == 'descend':
        draw_line(Vector2(0, -position.y), Vector2(0, -size.y * 0.25), Color('#f0e4bdb3'), 1.5, true)
    if kind == 'ink_raven' and triggered and age < 0.45:
        draw_line(Vector2(-10,0), Vector2(-48,6), tint, 3.0)
    var bob := sin(t * 11.0) * 3.0 if behavior == 'arc' else 0.0
    var pulse := 1.0 + sin(t * 18.0) * 0.07 if behavior == 'charge' and triggered and age < 0.65 else 1.0
    var art_size := size * pulse
    draw_texture_rect(texture, Rect2(-art_size * 0.5 + Vector2(0, bob), art_size), false)
    if behavior == 'charge' and triggered and age < 0.65:
        draw_line(Vector2(-18, -size.y * 0.5 - 8), Vector2(18, -size.y * 0.5 - 8), tint, 4.0, true)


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
