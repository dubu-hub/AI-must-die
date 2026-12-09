extends Node2D

const LIMIT := 16
var pieces: Array[Dictionary] = []
var ending := ''
var origin := Vector2.ZERO
var elapsed := 0.0
var accent := Color.WHITE

func farewell(at: Vector2, cid: String, tone: Color) -> void:
    ending = cid
    elapsed = 0.0
    origin = at
    accent = tone
    queue_redraw()

func burst(at: Vector2, tone: Color, material: String) -> void:
    var count := 5 if material == 'wood' else 4
    for i in count:
        if pieces.size() >= LIMIT:
            pieces.pop_front()
        var shape := PackedVector2Array([Vector2(-9,-3),Vector2(7,-4),Vector2(11,0),Vector2(-5,4)])
        if material == 'stone':
            shape = PackedVector2Array([Vector2(-8,-8),Vector2(9,-4),Vector2(7,6),Vector2(-5,9)])
        var velocity := Vector2(randf_range(65,290),randf_range(-245,-55))
        pieces.append({'p':at,'v':velocity,'spin':randf_range(-10,10),'r':randf()*TAU,'t':0.0,'c':tone.lightened(i*0.065),'shape':shape})
    queue_redraw()

func advance(dt: float, dx: float) -> void:
    if ending != '':
        elapsed += dt
        if elapsed >= 0.64:
            ending = ''
        queue_redraw()
    if pieces.is_empty():
        return
    for i in range(pieces.size()-1,-1,-1):
        var part := pieces[i]
        part.t += dt
        if part.t >= 0.32:
            pieces.remove_at(i)
            continue
        part.p += part.v*dt - Vector2(dx*0.45,0)
        part.v.y += 950*dt
        part.r += part.spin*dt
    queue_redraw()

func _draw() -> void:
    for p in pieces:
        draw_set_transform(p.p,p.r,Vector2.ONE)
        draw_colored_polygon(p.shape,Color(p.c,clampf((0.32-p.t)*9,0,1)))
    draw_set_transform(Vector2.ZERO,0,Vector2.ONE)
    if ending == '':
        return
    var t := minf(1, elapsed/0.64)
    var color := Color(accent.lightened(0.28), sin(t*PI))
    if ending == 'whale':
        draw_set_transform(origin, 0, Vector2(1,0.25))
        for i in 3:
            draw_arc(Vector2.ZERO, 10+t*65+i*13,0,TAU,36,color,3.0)
    elif ending == 'doubao':
        var ribbon := PackedVector2Array()
        for i in 12:
            ribbon.append(origin+Vector2(i*5-32-t*24,-sin(i*.45+t*5)*7-t*27))
        draw_polyline(ribbon,color,6.0,true)
    else:
        for i in 5:
            var pos := origin + Vector2((i-2)*t*25,-sin(t*PI)*(25+i*6))
            draw_set_transform(pos,(i-2)*t,Vector2.ONE)
            if ending == 'claude':
                draw_rect(Rect2(-5,-8,10,15),Color(Color('#ffe1a4'),color.a))
                draw_line(Vector2(-3,-3),Vector2(3,-3),color,1)
            else:
                draw_colored_polygon(PackedVector2Array([Vector2(0,-13),Vector2(4,-1),Vector2(1,11),Vector2(-3,4)]),color)
    draw_set_transform(Vector2.ZERO,0,Vector2.ONE)

