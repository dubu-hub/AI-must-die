extends Node2D
## 横版跑酷主场景。节点全部在代码中搭建，逻辑按分段组织。

const W := 1280.0
const GROUND_Y := 592.0
const PLAYER_X := 250.0
const GRAVITY := 2600.0
const JUMP_V := -980.0
const AIR_JUMP_V := -900.0
const STAND := Vector2(54, 150)
const SLIDE := Vector2(90, 70)
const MAX_HP := 3
const Thing := preload('res://scripts/thing.gd')

var cdata: Dictionary = {}
var over: bool = false
var speed: float = 440.0
var dist_px: float = 0.0
var dist_m: int = 0
var score: int = 0
var got_coins: int = 0
var kills: int = 0
var hp: int = MAX_HP
var inv_t: float = 0.0
var py: float = GROUND_Y
var vy: float = 0.0
var jumps_left: int = 2
var jumps_max: int = 2
var sliding: bool = false
var slide_t: float = 0.0
var atk_t: float = 0.0
var atk_cd: float = 0.0
var skill_cd: float = 0.0
var dash_t: float = 0.0
var magnet_t: float = 0.0
var glide_t: float = 0.0
var coin_mult: int = 1
var spawn_gap: float = 600.0
var scroll: float = 0.0
var clock: float = 0.0

var things_root: Node2D
var player: Node2D
const Anim := preload('res://scripts/anim.gd')
const SPR_SC := 1.0
const FOOT_X := 132.0
const HURT_TIME := 0.5
const DJUMP_TIME := 0.7
const ATK_TIME := 0.35

var sprite: AnimatedSprite2D
var fx_root: Node2D
var cur_anim: StringName = &'run'
var hurt_t: float = 0.0
var djump_t: float = 0.0
var dive_land: bool = false
var ghost_t: float = 0.0
var glide_hold: bool = false
var ground: Sprite2D
var layers: Array = []
var hud: CanvasLayer
var score_lb: Label
var dist_lb: Label
var coin_lb: Label
var hp_lb: Label
var skill_lb: Label
var skill_fill: ColorRect
var pause_box: Control
var over_box: Control
var over_lb: Label
var touch_rects: Dictionary = {}
var touch_down: Dictionary = {}


func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    get_tree().paused = false
    cdata = Game.CHARS[Game.selected]
    randomize()
    _build_world()
    _build_player()
    _build_hud()
    _build_touch()
    _build_overlays()


func _process(delta: float) -> void:
    if Input.is_action_just_pressed('pause') and not over:
        _toggle_pause()
    if get_tree().paused or over:
        return
    clock += delta
    _update_player(delta)
    _update_world(delta)
    _check_hits()
    _update_hud()


func _input(e: InputEvent) -> void:
    if not (e is InputEventScreenTouch):
        return
    var te: InputEventScreenTouch = e
    if te.pressed:
        if over or get_tree().paused:
            return
        for a in touch_rects:
            var r: Rect2 = touch_rects[a]
            if r.has_point(te.position):
                touch_down[te.index] = a
                Input.action_press(a)
                _touch_glow(a, true)
                break
    elif touch_down.has(te.index):
        var act: String = touch_down[te.index]
        touch_down.erase(te.index)
        Input.action_release(act)
        _touch_glow(act, false)


func _touch_glow(action: String, on: bool) -> void:
    if touch_panels.has(action):
        touch_panels[action].modulate = Color(1.6, 1.6, 1.6) if on else Color(1, 1, 1)


func _release_touch() -> void:
    for idx in touch_down.keys():
        var act: String = touch_down[idx]
        Input.action_release(act)
        _touch_glow(act, false)
    touch_down.clear()


func _exit_tree() -> void:
    _release_touch()


func _toggle_pause() -> void:
    if over:
        return
    var on := not get_tree().paused
    get_tree().paused = on
    pause_box.visible = on
    if on:
        _release_touch()


var ground_tiles: Array = []
var shadow: Polygon2D


func _ellipse(rx: float, ry: float, n: int) -> PackedVector2Array:
    var pts := PackedVector2Array()
    for i in n:
        var a := TAU * i / n
        pts.append(Vector2(cos(a) * rx, sin(a) * ry))
    return pts


func _build_world() -> void:
    var sky := Sprite2D.new()
    sky.texture = load('res://assets/bg/sky.png')
    sky.centered = false
    add_child(sky)
    for spec in [['far', 0.08], ['mid', 0.22], ['near', 0.5]]:
        var tex: Texture2D = load('res://assets/bg/' + str(spec[0]) + '.png')
        var pair: Array = []
        for i in 2:
            var s := Sprite2D.new()
            s.texture = tex
            s.centered = false
            add_child(s)
            pair.append(s)
        layers.append({'a': pair[0], 'b': pair[1], 'f': float(spec[1])})
    var gt: Texture2D = load('res://assets/bg/ground.png')
    for i in 6:
        var g := Sprite2D.new()
        g.texture = gt
        g.centered = false
        g.position = Vector2(i * 256.0, GROUND_Y)
        add_child(g)
        ground_tiles.append(g)
    shadow = Polygon2D.new()
    shadow.polygon = _ellipse(44.0, 8.0, 20)
    shadow.color = Color(0, 0, 0, 0.4)
    shadow.position = Vector2(PLAYER_X, GROUND_Y + 2.0)
    add_child(shadow)
    things_root = Node2D.new()
    things_root.process_mode = Node.PROCESS_MODE_PAUSABLE
    add_child(things_root)


var slash: Node2D


func _build_player() -> void:
    player = Node2D.new()
    player.position = Vector2(PLAYER_X, GROUND_Y)
    add_child(player)
    sprite = AnimatedSprite2D.new()
    sprite.sprite_frames = Anim.build(Game.selected)
    sprite.centered = false
    sprite.offset = Vector2(-FOOT_X, -Anim.BASE_Y)
    sprite.scale = Vector2(SPR_SC, SPR_SC)
    player.add_child(sprite)
    sprite.play(&'run')
    cur_anim = &'run'
    slash = Node2D.new()
    slash.position = Vector2(24, -86)
    slash.visible = false
    player.add_child(slash)
    var arc := Polygon2D.new()
    var pts := PackedVector2Array()
    for i in 13:
        var a := deg_to_rad(-70.0 + i * 140.0 / 12.0)
        pts.append(Vector2(cos(a), sin(a)) * 130.0)
    for i in 13:
        var b := deg_to_rad(70.0 - i * 140.0 / 12.0)
        pts.append(Vector2(cos(b) * 80.0, sin(b) * 130.0))
    arc.polygon = pts
    var sc2: Color = cdata['color']
    arc.color = Color(sc2.lightened(0.55), 0.85)
    slash.add_child(arc)


func _hud_label(text: String, fsize: int, col: Color, pos: Vector2, sz: Vector2 = Vector2.ZERO, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
    var l := Label.new()
    l.text = text
    l.position = pos
    if sz != Vector2.ZERO:
        l.size = sz
    l.horizontal_alignment = align
    l.add_theme_font_size_override('font_size', fsize)
    l.add_theme_color_override('font_color', col)
    l.add_theme_color_override('font_outline_color', Color(0.02, 0.04, 0.1))
    l.add_theme_constant_override('outline_size', 6)
    l.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hud.add_child(l)
    return l


func _hud_box(pos: Vector2, sz: Vector2, col: Color) -> ColorRect:
    var r := ColorRect.new()
    r.color = col
    r.position = pos
    r.size = sz
    r.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hud.add_child(r)
    return r


func _build_hud() -> void:
    hud = CanvasLayer.new()
    add_child(hud)
    var c: Color = cdata['color']
    var head := TextureRect.new()
    head.texture = load(cdata['head'])
    head.position = Vector2(22, 16)
    head.size = Vector2(84, 84)
    head.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    head.stretch_mode = TextureRect.STRETCH_SCALE
    head.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hud.add_child(head)
    var ring := Panel.new()
    ring.position = Vector2(20, 14)
    ring.size = Vector2(88, 88)
    ring.add_theme_stylebox_override('panel', Game.style_box(Color(0, 0, 0, 0), c, 44, 4))
    ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hud.add_child(ring)
    hp_lb = _hud_label('', 34, Color(1, 0.45, 0.45), Vector2(122, 18))
    _hud_label(str(cdata['name']), 22, Color(0.85, 0.92, 1), Vector2(124, 68))
    score_lb = _hud_label('0', 46, Color(1, 0.93, 0.8), Vector2(440, 8), Vector2(400, 56), HORIZONTAL_ALIGNMENT_CENTER)
    dist_lb = _hud_label('0 米', 24, Color(0.75, 0.85, 1), Vector2(440, 68), Vector2(400, 30), HORIZONTAL_ALIGNMENT_CENTER)
    coin_lb = _hud_label('', 32, Color(1, 0.85, 0.35), Vector2(870, 20), Vector2(270, 44), HORIZONTAL_ALIGNMENT_RIGHT)
    var pb := Game.make_button('暂停', Vector2(100, 52), Color(0.4, 0.65, 1.0))
    pb.position = Vector2(1156, 16)
    pb.size = Vector2(100, 52)
    pb.add_theme_font_size_override('font_size', 24)
    pb.pressed.connect(_toggle_pause)
    hud.add_child(pb)
    var sp := Panel.new()
    sp.position = Vector2(22, 628)
    sp.size = Vector2(330, 74)
    sp.add_theme_stylebox_override('panel', Game.style_box(Color(0.03, 0.07, 0.16, 0.85), c))
    sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hud.add_child(sp)
    skill_lb = _hud_label('', 22, Color(1, 0.95, 0.85), Vector2(38, 632))
    _hud_box(Vector2(38, 672), Vector2(298, 14), Color(0.1, 0.15, 0.3))
    skill_fill = _hud_box(Vector2(38, 672), Vector2(298, 14), c)


func _make_overlay(title: String, accent: Color) -> Control:
    var box := Control.new()
    box.visible = false
    hud.add_child(box)
    box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var dim := ColorRect.new()
    dim.color = Color(0.0, 0.02, 0.06, 0.78)
    box.add_child(dim)
    dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var p := Panel.new()
    p.position = Vector2(400, 90)
    p.size = Vector2(480, 540)
    p.add_theme_stylebox_override('panel', Game.style_box(Color(0.03, 0.07, 0.16, 0.95), accent))
    box.add_child(p)
    var t := Label.new()
    t.text = title
    t.position = Vector2(400, 108)
    t.size = Vector2(480, 70)
    t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    t.add_theme_font_size_override('font_size', 52)
    t.add_theme_color_override('font_color', Color(1, 0.93, 0.8))
    t.add_theme_color_override('font_outline_color', Color(0.02, 0.04, 0.1))
    t.add_theme_constant_override('outline_size', 8)
    box.add_child(t)
    return box


func _overlay_btn(box: Control, text: String, y: float, accent: Color, cb: Callable) -> void:
    var b := Game.make_button(text, Vector2(320, 70), accent)
    b.position = Vector2(480, y)
    b.size = Vector2(320, 70)
    b.pressed.connect(cb)
    box.add_child(b)


func _leave(path: String) -> void:
    if not over:
        Game.finish_run(score, dist_m, got_coins)
    Game.goto(path)


func _build_overlays() -> void:
    var orange := Color(0.95, 0.55, 0.2)
    var blue := Color(0.4, 0.65, 1.0)
    var grey := Color(0.6, 0.6, 0.78)
    pause_box = _make_overlay('暂停', blue)
    _overlay_btn(pause_box, '继续', 220, orange, _toggle_pause)
    _overlay_btn(pause_box, '重新开始', 316, blue, _leave.bind('res://scenes/game.tscn'))
    _overlay_btn(pause_box, '返回主界面', 412, grey, _leave.bind('res://scenes/main_menu.tscn'))
    over_box = _make_overlay('本局结束', Color(1, 0.75, 0.3))
    over_lb = Label.new()
    over_lb.position = Vector2(400, 190)
    over_lb.size = Vector2(480, 200)
    over_lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    over_lb.add_theme_font_size_override('font_size', 30)
    over_lb.add_theme_color_override('font_color', Color(0.92, 0.95, 1))
    over_lb.add_theme_constant_override('line_spacing', 10)
    over_box.add_child(over_lb)
    _overlay_btn(over_box, '再来一局', 410, orange, _leave.bind('res://scenes/game.tscn'))
    _overlay_btn(over_box, '返回主界面', 500, grey, _leave.bind('res://scenes/main_menu.tscn'))


var touch_panels: Dictionary = {}


func _touch_btn(action: String, text: String, center: Vector2, radius: float, accent: Color) -> void:
    var p := Panel.new()
    p.size = Vector2(radius * 2.0, radius * 2.0)
    p.position = center - Vector2(radius, radius)
    p.add_theme_stylebox_override('panel', Game.style_box(Color(0.03, 0.07, 0.16, 0.55), accent, int(radius), 4))
    p.mouse_filter = Control.MOUSE_FILTER_IGNORE
    hud.add_child(p)
    var l := Label.new()
    l.text = text
    l.size = p.size
    l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    l.add_theme_font_size_override('font_size', int(radius * 0.55))
    l.add_theme_color_override('font_color', Color(1, 0.96, 0.88))
    l.add_theme_color_override('font_outline_color', Color(0.02, 0.04, 0.1))
    l.add_theme_constant_override('outline_size', 6)
    l.mouse_filter = Control.MOUSE_FILTER_IGNORE
    p.add_child(l)
    touch_panels[action] = p
    touch_rects[action] = Rect2(p.position, p.size).grow(14.0)


func _build_touch() -> void:
    var c: Color = cdata['color']
    _touch_btn('jump', '跳', Vector2(1168, 588), 80.0, Color(0.95, 0.55, 0.2))
    _touch_btn('attack', '攻', Vector2(1000, 628), 60.0, Color(0.9, 0.3, 0.3))
    _touch_btn('skill', '技', Vector2(1000, 450), 56.0, c)
    _touch_btn('slide', '滑', Vector2(460, 628), 60.0, Color(0.4, 0.65, 1.0))


func _player_rect() -> Rect2:
    var sz: Vector2 = SLIDE if sliding else STAND
    return Rect2(Vector2(PLAYER_X - sz.x / 2.0, py - sz.y), sz)


func _attack_rect() -> Rect2:
    return Rect2(PLAYER_X + 10.0, py - 160.0, 170.0, 170.0)


func _update_player(delta: float) -> void:
    inv_t = maxf(inv_t - delta, 0.0)
    atk_t = maxf(atk_t - delta, 0.0)
    atk_cd = maxf(atk_cd - delta, 0.0)
    skill_cd = maxf(skill_cd - delta, 0.0)
    dash_t = maxf(dash_t - delta, 0.0)
    magnet_t = maxf(magnet_t - delta, 0.0)
    glide_t = maxf(glide_t - delta, 0.0)
    slide_t = maxf(slide_t - delta, 0.0)
    if magnet_t <= 0.0:
        coin_mult = 1
    var cap := jumps_max + (1 if glide_t > 0.0 else 0)
    var on_ground := py >= GROUND_Y - 0.5 and vy >= 0.0
    if on_ground:
        jumps_left = cap
    if Input.is_action_just_pressed('jump'):
        if on_ground:
            vy = JUMP_V
            jumps_left = cap - 1
            on_ground = false
        elif jumps_left > 0:
            vy = AIR_JUMP_V
            jumps_left -= 1
    if Input.is_action_just_pressed('slide'):
        if on_ground:
            slide_t = 0.55
        else:
            vy = maxf(vy, 900.0)
    sliding = on_ground and (Input.is_action_pressed('slide') or slide_t > 0.0)
    if Input.is_action_just_pressed('attack') and atk_cd <= 0.0:
        atk_t = 0.18
        atk_cd = 0.3
    if Input.is_action_just_pressed('skill'):
        _use_skill()
    vy += GRAVITY * delta
    if glide_t > 0.0 and vy > 170.0:
        vy = 170.0
    py += vy * delta
    if py >= GROUND_Y:
        py = GROUND_Y
        vy = 0.0
    player.position.y = py
    var target := Vector2(1.18, 0.5) if sliding else Vector2.ONE
    player.scale = player.scale.lerp(target, minf(delta * 18.0, 1.0))
    var blink := inv_t > 0.0 and dash_t <= 0.0 and int(clock * 20.0) % 2 == 0
    sprite.modulate = Color(1, 1, 1, 0.4) if blink else Color(1, 1, 1, 1)
    if dash_t > 0.0:
        var tint: Color = cdata['color']
        sprite.modulate = tint.lightened(0.5)
    slash.visible = atk_t > 0.0
    slash.modulate.a = clampf(atk_t / 0.18, 0.0, 1.0)
    var h := clampf((GROUND_Y - py) / 420.0, 0.0, 1.0)
    shadow.scale = Vector2.ONE * (1.0 - 0.5 * h)


var atk_anim_t: float = 0.0


func _play(anim: StringName, force: bool = false) -> void:
    if cur_anim == anim and not force:
        return
    cur_anim = anim
    sprite.play(anim)


func _choose_anim(on_ground: bool) -> void:
    if on_ground:
        djump_t = 0.0
    if hurt_t > 0.0:
        _play(&'hurt')
    elif dash_t > 0.0:
        _play(&'dive_loop')
    elif atk_anim_t > 0.0:
        _play(&'attack')
    elif sliding:
        if cur_anim == &'dive_in':
            if not sprite.is_playing():
                _play(&'dive_loop')
        elif cur_anim != &'dive_loop':
            _play(&'dive_in', true)
    elif not on_ground:
        if djump_t > 0.0:
            _play(&'djump')
        elif vy < 0.0:
            _play(&'jump')
        else:
            _play(&'fall')
    elif cur_anim == &'dive_in' or cur_anim == &'dive_loop':
        _play(&'dive_out')
    elif cur_anim == &'dive_out' and sprite.is_playing():
        pass
    else:
        _play(&'run')
    sprite.position = Anim.shift(Game.selected, cur_anim, sprite.frame) * SPR_SC


func _spawn_ghost() -> void:
    var g := Sprite2D.new()
    g.texture = sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
    g.centered = false
    g.offset = sprite.offset
    g.scale = sprite.scale
    g.position = player.position + sprite.position
    g.modulate = Color(0.03, 0.05, 0.12, 0.55)
    g.set_meta('age', 0.0)
    fx_root.add_child(g)


func _update_fx(delta: float, dx: float) -> void:
    var emit := cur_anim == &'dive_in' or cur_anim == &'dive_loop' or dash_t > 0.0
    ghost_t -= delta
    if emit and ghost_t <= 0.0:
        ghost_t = 0.05
        _spawn_ghost()
    for g: Sprite2D in fx_root.get_children():
        g.position.x -= dx
        var age: float = float(g.get_meta('age')) + delta
        g.set_meta('age', age)
        g.modulate.a = 0.55 * clampf(1.0 - age / 0.3, 0.0, 1.0)
        if age >= 0.3:
            g.queue_free()


func _use_skill() -> void:
    if skill_cd > 0.0 or over:
        return
    skill_cd = float(cdata['cd'])
    match Game.selected:
        'whale':
            dash_t = 1.2
            inv_t = maxf(inv_t, 1.2)
        'claude':
            magnet_t = 6.0
            coin_mult = 2
        'gpt':
            glide_t = 2.5
            jumps_left += 1


func _update_world(delta: float) -> void:
    var boost := 2.4 if dash_t > 0.0 else 1.0
    speed = minf(440.0 + dist_m * 0.35, 900.0)
    var dx := speed * boost * delta
    dist_px += dx
    dist_m = int(dist_px / 60.0)
    scroll += dx
    for l in layers:
        var off := fmod(scroll * float(l['f']), W)
        var sa: Sprite2D = l['a']
        var sb: Sprite2D = l['b']
        sa.position.x = -off
        sb.position.x = W - off
    for g: Sprite2D in ground_tiles:
        g.position.x -= dx
        if g.position.x <= -256.0:
            g.position.x += 256.0 * ground_tiles.size()
    spawn_gap -= dx
    if spawn_gap <= 0.0:
        _spawn()
    for t: Thing in things_root.get_children():
        t.position.x -= dx
        if t.position.x < -320.0:
            t.queue_free()
        elif magnet_t > 0.0 and t.kind == 'coin' and not t.dead:
            var pull: Vector2 = Vector2(PLAYER_X, py - 80.0) - t.position
            if pull.length() < 700.0:
                t.position += pull.normalized() * 900.0 * delta
    score = dist_m + got_coins * 10 + kills * 50


func _add(kind: String, x: float, yb: float = GROUND_Y) -> void:
    var t: Thing = Thing.new()
    t.setup(kind, x, yb)
    things_root.add_child(t)


func _coin_row(x: float, yb: float, n: int) -> void:
    for i in n:
        _add('coin', x + i * 50.0, yb)


func _coin_arc(x: float) -> void:
    for i in 7:
        _add('coin', x + i * 52.0, GROUND_Y - 40.0 - sin(PI * i / 6.0) * 170.0)


func _spawn() -> void:
    var x := W + 120.0
    var hard := clampf(dist_m / 2000.0, 0.0, 1.0)
    var r := randf()
    var extra := 200.0
    if r < 0.2:
        _coin_row(x, GROUND_Y - 50.0, 6)
        extra = 300.0
    elif r < 0.32:
        _coin_arc(x)
        extra = 360.0
    elif r < 0.5:
        _add('spike', x)
        _coin_row(x - 30.0, GROUND_Y - 190.0, 3)
        extra = 120.0
    elif r < 0.62:
        _add('crate', x)
        extra = 100.0
    elif r < 0.74:
        _add('bar', x, GROUND_Y - 80.0)
        _coin_row(x - 60.0, GROUND_Y - 30.0, 5)
        extra = 260.0
    elif r < 0.87:
        _add('enemy', x)
        extra = 160.0
    else:
        _add('crow', x, GROUND_Y - 100.0)
        extra = 140.0
    spawn_gap = extra + speed * randf_range(1.2 - 0.3 * hard, 1.6 - 0.4 * hard)


func _check_hits() -> void:
    var pr := _player_rect().grow(-8.0)
    var ar := _attack_rect()
    for t: Thing in things_root.get_children():
        if t.dead:
            continue
        var trect := t.rect()
        if t.kind == 'coin':
            if pr.grow(34.0).intersects(trect):
                t.smash()
                got_coins += coin_mult
            continue
        var by_dash := dash_t > 0.0 and pr.grow(40.0).intersects(trect)
        var by_atk := atk_t > 0.0 and t.breakable and ar.intersects(trect)
        if by_dash or by_atk:
            t.smash()
            kills += 1
            continue
        if inv_t <= 0.0 and pr.intersects(trect):
            t.smash()
            _hurt()
            if over:
                return


func _hurt() -> void:
    hp -= 1
    inv_t = 1.5
    vy = -420.0
    if hp <= 0:
        _game_over()


func _game_over() -> void:
    if over:
        return
    over = true
    things_root.process_mode = Node.PROCESS_MODE_DISABLED
    Game.finish_run(score, dist_m, got_coins)
    var tail: String = '\n新纪录！' if Game.last['new_best'] else '\n最高分  ' + str(Game.best)
    over_lb.text = '得分  %d\n距离  %d 米\n金币  %d\n击破  %d' % [score, dist_m, got_coins, kills] + tail
    over_box.visible = true


func _update_hud() -> void:
    score_lb.text = str(score)
    dist_lb.text = '%d 米' % dist_m
    var mult: String = ('  ×%d' % coin_mult) if coin_mult > 1 else ''
    coin_lb.text = '金币 %d%s' % [got_coins, mult]
    hp_lb.text = '♥'.repeat(maxi(hp, 0)) + '♡'.repeat(maxi(MAX_HP - hp, 0))
    var cd: float = float(cdata['cd'])
    var rdy: bool = skill_cd <= 0.0
    if rdy:
        skill_lb.text = '%s  [K] 就绪' % cdata['skill']
    else:
        skill_lb.text = '%s  %.1f 秒' % [cdata['skill'], skill_cd]
    skill_fill.size.x = 298.0 * (1.0 if rdy else 1.0 - skill_cd / cd)
