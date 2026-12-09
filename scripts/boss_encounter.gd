extends Node2D

signal struck_player(source: Vector2)
signal defeated
signal status_changed

const Data := preload('res://scripts/boss_data.gd')
const FLOOR := 592.0
const HOME := Vector2(946, 446)
const PATTERNS := {
    'lantern': ['lantern_drop','silk','moths'],
    'snow': ['charge','feathers','ice'],
    'ember': ['claws','charge','coal'],
    'moon': ['blades','return','tiles'],
    'ink': ['ink_line','seals','ravens'],
}
const LUNGE_TIME := 1.12
var id: String
var info: Dictionary
var max_health := 100
var health := 100
var phase := 'warning'
var remaining := 1.65
var move_index := -1
var actor := Sprite2D.new()
var effects: Array[Texture2D] = []
var projectiles: Array[Texture2D] = []
var hazards: Array[Dictionary] = []
var orbs: Array[Dictionary] = []
var orb_time := 2.7
var time := 0.0
var flash := 0.0
var hit_lunge := false
var melee_used := false
var hint := ''
var last_orb := Vector2.ZERO
var orb_flash := 0.0
var accent: Color


func setup(key: String, warning: bool) -> void:
    id = key
    info = Data.BOSSES[key]
    accent = Game.MapData.MAPS[key].accent
    actor.texture = load('res://assets/bosses/%s.webp' % key)
    actor.scale = Vector2.ONE * minf(365.0 / actor.texture.get_width(), 292.0 / actor.texture.get_height())
    actor.position = HOME + Vector2(480,0)
    add_child(actor)
    actor.visible = not warning
    if not warning:
        phase = 'entry'
        remaining = 0.70
    for n in 3:
        var fx: Texture2D = load('res://assets/bosses/%s_%d.webp' % [id,n])
        effects.append(fx)
        projectiles.append(_projectile_art(PATTERNS[id][n],fx))


func _projectile_art(pattern: String, fx: Texture2D) -> Texture2D:
    match pattern:
        'claws': return preload('res://assets/enemies/claw.png')
        'ravens': return preload('res://assets/enemies/ink_raven.png')
        'moths': return preload('res://assets/enemies/moth.png')
        'blades','return': return preload('res://assets/enemies/crescent.png')
    # The design sheets include timing arrows and multiple poses. Keep the full
    # sheet for the telegraph and use one pose for each moving hitbox.
    var region := Rect2(0,0,1,1)
    match pattern:
        'feathers': region = Rect2(0.01,0.25,0.15,0.41)
        'ice': region = Rect2(0,0.69,0.26,0.31)
        'tiles': region = Rect2(0,0.76,0.26,0.24)
        'seals': region = Rect2(0.005,0.37,0.27,0.24)
        'lantern_drop': region = Rect2(0,0,0.23,0.70)
        'coal': region = Rect2(0.44,0,0.14,0.24)
        _: return fx
    var tile := AtlasTexture.new()
    tile.atlas = fx
    tile.region = Rect2(region.position*fx.get_size(),region.size*fx.get_size())
    tile.filter_clip = true
    return tile


func can_hit() -> bool:
    return health > 0 and phase in ['rest','tell','attack','opening']


func damage(amount: int) -> void:
    if not can_hit():
        return
    health = maxi(0,health-amount)
    flash = 0.18
    status_changed.emit()
    if health == 0:
        phase = 'defeated'
        remaining = 0.78
        hazards.clear()
        orbs.clear()
        hint = '已击败'
        status_changed.emit()


func _transition() -> void:
    match phase:
        'warning':
            phase = 'entry'
            remaining = 0.7
            actor.show()
        'entry','opening':
            phase = 'rest'
            remaining = 1.15
            hint = ''
        'rest':
            move_index = (move_index + 1) % 3
            phase = 'tell'
            remaining = 1.1
            hint = info.moves[move_index][0]
        'tell':
            phase = 'attack'
            remaining = 3.25
            hit_lunge = false
            _release(PATTERNS[id][move_index])
        'attack':
            if move_index == 2:
                phase = 'opening'
                remaining = 2.5
                hint = '破绽  ·  近身反击'
            else:
                phase = 'rest'
                remaining = 0.86
                hint = ''
        'defeated':
            phase = 'done'
            defeated.emit()
    status_changed.emit()


func _shot(kind: String, at: Vector2, v: Vector2, extent: Vector2, delay := 0.0) -> void:
    hazards.append({'kind':kind, 'origin':at, 'pos':at, 'v':v, 'size':extent, 'age':-delay, 'spent':false})


func _release(pattern: String) -> void:
    match pattern:
        'charge':
            pass # The moving body supplies the hitbox.
        'silk','ink_line':
            _shot('line',Vector2(990,FLOOR-111),Vector2(-850,0),Vector2(182,34))
        'blades','feathers':
            for n in 3:
                _shot('feather' if pattern == 'feathers' else 'line',Vector2(940,FLOOR-115),Vector2(-880,0),Vector2(72,27), n*0.15)
        'moths','ravens':
            for n in 3:
                _shot('arc',Vector2(900,FLOOR-170),Vector2(-800,0),Vector2(58,44),n*0.16)
        'return':
            _shot('return',Vector2(980,FLOOR-190),Vector2(-950,0),Vector2(78,40))
        'coal':
            _shot('coal',Vector2(916,FLOOR-164),Vector2(-510,0),Vector2(80,54))
        'lantern_drop','seals':
            for n in 3:
                _shot('drop',Vector2(244+n*194,FLOOR-34),Vector2(-295,0),Vector2(65,78),0.0)
                hazards.back().age = -0.67
                hazards.back().fall_at = 0.12+n*0.64
        'ice','claws','tiles':
            var count := 2 if pattern == 'ice' else 3
            for n in count:
                var gap := 290 if pattern == 'ice' else 104
                _shot('ground',Vector2(758+n*gap,FLOOR-30),Vector2(-510,0),Vector2(70,61))


func advance(dt: float, body: Rect2, swing: Rect2, attacking: bool) -> void:
    if phase == 'done':
        return
    time += dt
    remaining -= dt
    flash = maxf(0,flash-dt)
    orb_flash = maxf(0,orb_flash-dt)
    if remaining <= 0:
        _transition()
        if phase == 'done' or not is_inside_tree():
            return
    var goal := HOME + Vector2(0, sin(time*2.8)*6)
    if phase == 'entry':
        goal.x += 480 * pow(remaining/0.7,2)
    elif phase == 'opening':
        goal = Vector2(408,FLOOR-85)
    elif phase == 'attack' and PATTERNS[id][move_index] == 'charge':
        var t := clampf((3.25-remaining)/LUNGE_TIME,0,1)
        goal = Vector2(lerpf(HOME.x,-190,t),FLOOR-68)
        if t < 1:
            if not hit_lunge and Rect2(goal-Vector2(92,64),Vector2(184,118)).intersects(body):
                hit_lunge = true
                struck_player.emit(goal)
        else:
            goal = HOME + Vector2(460 * maxf(0,1-(3.25-remaining-LUNGE_TIME)*2),0)
        actor.position = goal
    elif phase == 'tell':
        goal.x += sin((1.1-remaining)*17)*5
        goal.y -= 12
    actor.position = actor.position.lerp(goal,1.0-exp(-dt*8))
    actor.rotation = 0.08*sin(time*4) if phase == 'tell' else 0.018*sin(time*2)
    actor.modulate = Color(1.7,1.4,1.4) if flash > 0 else Color.WHITE
    if phase == 'defeated':
        actor.modulate.a = remaining/0.78
    if not attacking:
        melee_used = false
    if phase == 'opening' and attacking and not melee_used and swing.intersects(Rect2(actor.position-Vector2(83,76),Vector2(166,152))):
        melee_used = true
        damage(6)
    if can_hit():
        _advance_hazards(dt,body)
        _advance_orbs(dt,body)
    queue_redraw()


func _advance_hazards(dt: float, body: Rect2) -> void:
    for h in hazards.duplicate():
        h.age += dt
        var t: float = h.age
        if t < 0:
            continue
        var pos: Vector2 = h.origin + h.v*t
        match h.kind:
            'arc': pos.y += 134 * sin(clampf(t/1.68,0,1)*PI)
            'feather': pos.y -= maxf(0,0.81-t)*156
            'return':
                if t > 1.1:
                    pos = Vector2(-65+(t-1.1)*790, FLOOR-38)
            'coal':
                pos.y = minf(FLOOR-28, h.origin.y - 275*t + 294*t*t)
            'drop':
                pos.x = h.origin.x - 295*(t-h.fall_at)
                pos.y -= clampf((h.fall_at-t)*750,0,360)
        h.pos = pos
        var extent: Vector2 = h.size
        if not h.spent and Rect2(pos-extent*0.5,extent).intersects(body):
            h.spent = true
            struck_player.emit(pos)
        if t > 3.2 or (pos.x < -130 and h.kind != 'return'):
            hazards.erase(h)


func _advance_orbs(dt: float, body: Rect2) -> void:
    orb_time -= dt
    if orb_time <= 0:
        orb_time = randf_range(2.9,4.6)
        orbs.append({'pos':Vector2(1190, FLOOR-randf_range(55,238)), 'phase':randf()*TAU})
    for orb in orbs.duplicate():
        orb.pos += Vector2(-397, 34*cos(time*3+orb.phase))*dt
        if body.grow(22).has_point(orb.pos):
            last_orb = orb.pos
            orb_flash = 0.23
            orbs.erase(orb)
            Sound.effect('skill')
            damage(15)
        elif orb.pos.x < -40:
            orbs.erase(orb)


func _draw() -> void:
    if phase == 'tell':
        var t := clampf(1.0 - remaining / 1.1,0.0,1.0)
        var opacity := 0.38 + 0.45*t
        var area := Rect2(422, FLOOR-174, 409,148)
        draw_texture_rect(effects[move_index],area,false,Color(1,1,1,opacity))
    for h in hazards:
        var extent: Vector2 = h.size
        var p: Vector2 = h.pos
        if h.kind in ['drop','ground','coal']:
            var mark: Vector2 = h.origin if h.age < 0 else p
            draw_line(Vector2(mark.x-30,FLOOR-4),Vector2(mark.x+30,FLOOR-4),Color('#ffc48a'),4)
        if h.age >= 0 and move_index >= 0:
            draw_texture_rect(projectiles[move_index],Rect2(p-extent*0.65,extent*1.3),false)
    for orb in orbs:
        var p: Vector2 = orb.pos
        draw_circle(p,18,Color('#203e51'))
        draw_circle(p,10,Color('#ffe09a'))
        draw_arc(p,17,0,TAU,30,Color('#fff0bc'),2,true)
        draw_line(p-Vector2(5,0),p+Vector2(5,0),Color.WHITE,2)
        draw_line(p-Vector2(0,5),p+Vector2(0,5),Color.WHITE,2)
    if orb_flash > 0:
        draw_line(last_orb,actor.position,Color(1,0.91,0.65,orb_flash/0.23),4,true)
