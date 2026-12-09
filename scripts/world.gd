extends Node2D
## 横版跑酷主场景。节点全部在代码中搭建，逻辑按分段组织。

const UI := preload("res://scripts/menu_art.gd")
const W := 1280.0
const GROUND_Y := 592.0
const PLAYER_X := 250.0
const GRAVITY := 2600.0
const JUMP_V := -980.0
const AIR_JUMP_V := -900.0
const DIVE_SPEED := 900.0
const RUN_PACE := 1.4
const ROPE_COMBO_TIME := 0.18
const STAND := Vector2(54, 150)
const SLIDE := Vector2(90, 70)
const MAX_HP := 3
const START_SPEED := 440.0
const MAX_SPEED := 900.0
const SPEED_HALF_GAIN_METERS := 2400.0
const MILESTONE_METERS := 1000
const PX_PER_METER := 60.0
const Thing := preload('res://scripts/thing.gd')
const MapData := preload('res://scripts/map_data.gd')
const Terrain := preload('res://scripts/terrain.gd')
const ActionButton := preload('res://scripts/action_button.gd')
const TouchLayout := preload('res://scripts/touch_layout.gd')
const TouchEditor := preload('res://scripts/touch_editor.gd')
const Encounter := preload('res://scripts/boss_encounter.gd')
var boss: Encounter
var next_boss_m := Game.BOSS_INTERVAL
var challenge := false
var challenge_won := false
var boss_queue := []
var boss_kills := 0
var weapon_cd := 0.0
var bolts: Array[Sprite2D] = []
var boss_strip: Panel
var boss_title: Label
var boss_fill: ColorRect
var warning: Panel
var map_caption: Label
var overlay_maps: Array[Label] = []

var cdata: Dictionary = {}
var over: bool = false
var speed: float = START_SPEED
var dist_px: float = 0.0
var dist_m: int = 0
var score: int = 0
var got_coins: int = 0
var kills: int = 0
var defeated_monsters := 0
var settled := false
var next_milestone := MILESTONE_METERS
var notice_time := 0.0
var milestone_lb: Label
var max_hp := MAX_HP
var rank := 0
var dash_breaks := 0
var evade_window := 0.0
var reach_window := 0.0
var attack_scale := 1.0
var empowered_swing := false
var extra_sweep := 0.0
var ward := false
var pages := 0
var ink_coins := 0
var stored_heal := false
var next_absorb := false
var absorb_delay := 0.0
var air_check := false
var air_evaded := false
var used_third := false
var wing_dive := false
var dodge_t := 0.0
var jump_buffer := 0.0
var coyote := 0.0
var death_time := 0.0
var shards := preload('res://scripts/fragments.gd').new()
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
var course_end := 0.0
var frame_travel := 0.0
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
const TJUMP_TIME := 0.54

var sprite: AnimatedSprite2D
var weapon := preload("res://scripts/held_weapon.gd").new()
var weapon_cast_t := 0.0
var fx_root: Node2D
var cur_anim: StringName = &'run'
var hurt_t: float = 0.0
var djump_t: float = 0.0
var tjump_t: float = 0.0
var jump_n: int = 0
var dive_land: bool = false
var ghost_t: float = 0.0
const CLOAK_HOLD_TIME := 0.16
const PARRY_WINDOW := 0.38
const RIPOSTE_TIME := 0.42
var cloak_budget := 0.0
var jump_held_time := 0.0
var cloak_open := false
var parry_t := 0.0
var belly_guard_t := 0.0
var riposte_t := 0.0
var layers: Array = []
var scenery: Node2D
var scenery_buildings: Array[Node2D] = []
var hud: Control
var hud_wash: TextureRect
var world_view := Rect2(Vector2.ZERO, Vector2(W, 720))
var score_lb: Label
var dist_lb: Label
var coin_lb: Label
var hp_lb: Label
var pause_box: Control
var pause_stats: Label
var over_box: Control
var over_lb: Label
var touch_down: Dictionary = {}
var map_id := ''
var map_data: Dictionary = {}
var terrain_root: Node2D
var support: Terrain
var hanging := false
const ROPE_FLIP_SECONDS := 0.18
var rope_depth := 0.0
var rope_target_below := false
var rope_clip := &'rope_down'
var air_jump_window := 0.0
var dive_combo_window := 0.0
var rope_land_on_top := false
var sprint_t := 0.0
var section_index := 0
var touch_buttons: Dictionary = {}
var editor: TouchEditor


func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    get_tree().paused = false
    cdata = Game.CHARS[Game.selected]
    if not Game.owns_map(Game.selected_map):
        Game.selected_map = MapData.DEFAULT
    challenge = Game.MapData.MAPS.has(Game.challenge_map)
    map_id = Game.challenge_map if challenge else Game.selected_map
    map_data = MapData.MAPS[map_id]
    rank = Game.rank_of(Game.selected)
    jumps_max = 3 if Game.selected == 'milkfrog' else 2
    jumps_left = jumps_max
    max_hp = 4 if Game.selected == 'whale' and rank >= 1 else MAX_HP
    hp = max_hp
    Sound.play_track('lobby' if map_id == 'moon' else map_id)
    speed = map_data['speed']
    randomize()
    _fit_screen()
    _build_world()
    _build_player()
    add_child(shards)
    _build_hud()
    _build_touch()
    _build_overlays()
    if challenge:
        if Game.chain_mode:
            boss_queue = MapData.ORDER.duplicate()
            boss_queue.erase(map_id)
            boss_queue.shuffle()
        _start_boss(false)
    _fit_screen()
    ScreenLayout.changed.connect(_fit_screen)
    _update_hud()


func _physics_process(delta: float) -> void:
    var motion_delta := delta * RUN_PACE
    if over:
        if death_time > 0:
            shards.advance(motion_delta,0)
            death_time -= motion_delta
            if death_time <= 0 or Input.is_action_just_pressed('jump'):
                _show_settlement()
        return
    if get_tree().paused:
        return
    clock += delta
    _update_world(motion_delta)
    _update_player(motion_delta, delta)
    if over:
        return
    _check_hits()
    if not over:
        _update_encounter(delta)
    _update_distance_notice(delta)
    _update_hud()


func _input(e: InputEvent) -> void:
    if is_instance_valid(editor): return
    if e.is_action_pressed('pause') and not over:
        _toggle_pause()
        get_viewport().set_input_as_handled()
        return
    if over and death_time > 0 and ((e is InputEventScreenTouch and e.pressed) or (e is InputEventMouseButton and e.pressed)):
        _show_settlement()
        get_viewport().set_input_as_handled()
        return
    if e is InputEventScreenTouch:
        _pointer(e.index, e.position, e.pressed)
    elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and e.device != InputEvent.DEVICE_ID_EMULATION:
        _pointer(-1, e.position, e.pressed)


func _pointer(index: int, at: Vector2, pressed: bool) -> void:
    if pressed:
        if over or get_tree().paused:
            return
        for action in touch_buttons:
            var button: ActionButton = touch_buttons[action]
            if not button.visible:
                continue
            var local := button.get_global_transform_with_canvas().affine_inverse() * at
            if local.distance_to(button.size * 0.5) <= button.size.x * 0.5 + 10.0:
                touch_down[index] = action
                Input.action_press(action)
                _touch_glow(action, true)
                get_viewport().set_input_as_handled()
                break
    elif touch_down.has(index):
        var action: String = touch_down[index]
        touch_down.erase(index)
        if not touch_down.values().has(action):
            Input.action_release(action)
            _touch_glow(action, false)


func _touch_glow(action: String, on: bool) -> void:
    if touch_buttons.has(action):
        touch_buttons[action].highlighted = on
        touch_buttons[action].queue_redraw()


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
    Sound.pause_music(on)
    jump_buffer = 0.0
    air_jump_window = 0.0
    if on:
        jump_held_time = 0.0
        _release_touch()
        pause_stats.text = "距离  %d 米\n%s\n击败敌人  %d" % [dist_m, coin_lb.text, defeated_monsters]


var shadow: Polygon2D


func _ellipse(rx: float, ry: float, n: int) -> PackedVector2Array:
    var pts := PackedVector2Array()
    for i in n:
        var a := TAU * i / n
        pts.append(Vector2(cos(a) * rx, sin(a) * ry))
    return pts


func _build_world() -> void:
    _build_backdrops()
    _build_course()


func _build_backdrops() -> void:
    if map_id == 'ember':
        _add_backdrop(preload("res://assets/bg/ember/sky.webp"), 0.035)
        _add_backdrop(preload("res://assets/bg/ember/ridge.webp"), 0.12)
        _add_backdrop(preload("res://assets/bg/ember/pillars.webp"), 0.38)
        _add_backdrop(preload("res://assets/ui/scenery/layers/ember_ledge.webp"), 0.72)
        var gate_shadow := _add_backdrop(preload("res://assets/ui/scenery/layers/ember_gate_shadow.webp"), 0.72)
        gate_shadow.offset = Vector2(2, 3)
        var gate := _add_backdrop(preload("res://assets/ui/scenery/layers/ember_gate.webp"), 0.72)
        gate.name = "EmberGate"
    else:
        var scene: PackedScene = load('res://assets/ui/scenery/layers/%s.tscn' % map_id)
        scenery = scene.instantiate()
        scenery.z_index = -2
        scenery.modulate = Color("#d5cdd2")
        add_child(scenery)
        for building in scenery.get_children():
            if building.has_meta("parallax"):
                scenery_buildings.append(building)


func _build_course() -> void:
    shadow = Polygon2D.new()
    shadow.polygon = _ellipse(44.0, 8.0, 20)
    shadow.color = Color(0, 0, 0, 0.4)
    shadow.z_index = 1
    shadow.position = Vector2(PLAYER_X, GROUND_Y + 2.0)
    add_child(shadow)
    things_root = Node2D.new()
    things_root.process_mode = Node.PROCESS_MODE_PAUSABLE
    terrain_root = Node2D.new()
    add_child(terrain_root)
    add_child(things_root)
    fx_root = Node2D.new()
    add_child(fx_root)
    course_end = W + 400.0
    var ground_start := minf(-256.0, world_view.position.x)
    support = _surface('ground', ground_start, GROUND_Y, course_end - ground_start)
    if challenge:
        return
    _coin_row(850.0, GROUND_Y - 55.0, 7)
    if map_id == 'ink':
        _add('ink_crab', 1250, GROUND_Y, support)
    _ensure_course()


func _add_backdrop(texture: Texture2D, rate: float) -> Sprite2D:
    var backdrop := Sprite2D.new()
    backdrop.texture = texture
    backdrop.centered = false
    backdrop.region_enabled = true
    backdrop.texture_repeat = CanvasItem.TEXTURE_REPEAT_MIRROR
    backdrop.modulate = Color("#d5cdd2")
    add_child(backdrop)
    backdrop.z_index = -2
    layers.append({"sprite": backdrop, "rate": rate})
    return backdrop


func _fit_screen() -> void:
    scale = Vector2.ONE * ScreenLayout.factor
    position = Vector2(ScreenLayout.safe.position.x, ScreenLayout.origin.y)
    world_view = Rect2(-position / scale, ScreenLayout.viewport_size / scale)
    for layer in layers:
        var backdrop: Sprite2D = layer.sprite
        backdrop.scale = Vector2.ONE * world_view.size.y / backdrop.texture.get_height()
        backdrop.position = world_view.position
        backdrop.region_rect = Rect2(Vector2.ZERO, world_view.size / backdrop.scale)
    if scenery:
        var sky: Sprite2D = scenery.get_node("Sky")
        var fit := world_view.size / sky.texture.get_size()
        scenery.scale = Vector2.ONE * maxf(fit.x, fit.y)
        scenery.position = world_view.get_center() - sky.texture.get_size() * scenery.scale * 0.5
    _scroll_backdrops()
    if terrain_root:
        for surface: Terrain in terrain_root.get_children():
            surface.floor_bottom = maxf(760.0, world_view.end.y + 1.0)
            surface.queue_redraw()
        _ensure_course()
    if hud:
        hud.position = ScreenLayout.safe.position
        hud.scale = scale
        hud.size = ScreenLayout.safe.size / scale
        _place_touch_buttons()
        hud_wash.position = -hud.position / scale
        hud_wash.size = Vector2(ScreenLayout.viewport_size.x / scale.x, 118 - hud_wash.position.y)
        _release_touch()
    _frame_jump()


func _frame_jump() -> void:
    # Follow a high double/triple jump without shifting the HUD or changing collisions.
    var lift := maxf(0.0, ScreenLayout.safe.position.y + (Anim.BASE_Y + 18.0 - py) * scale.y - ScreenLayout.origin.y)
    position.y = ScreenLayout.origin.y + lift
    for layer in layers:
        var backdrop: Sprite2D = layer.sprite
        backdrop.position.y = -position.y / scale.y
    if scenery:
        var sky: Sprite2D = scenery.get_node("Sky")
        scenery.position.y = -position.y / scale.y + (world_view.size.y - sky.texture.get_height() * scenery.scale.y) * 0.5


func _scroll_backdrops() -> void:
    var pan := -sin(scroll * 0.00025)
    for building in scenery_buildings:
        var art: Sprite2D = building.get_node("Art")
        art.position.x = pan * float(building.get_meta("parallax"))
    for layer in layers:
        var backdrop: Sprite2D = layer.sprite
        var region := backdrop.region_rect
        region.position.x = fposmod((scroll * layer.rate + world_view.position.x) / backdrop.scale.x, 2.0 * backdrop.texture.get_width())
        backdrop.region_rect = region


func _build_player() -> void:
    player = Node2D.new()
    player.process_mode = Node.PROCESS_MODE_PAUSABLE
    player.position = Vector2(PLAYER_X, GROUND_Y)
    add_child(player)
    sprite = AnimatedSprite2D.new()
    sprite.speed_scale = RUN_PACE
    var active := Game.equipped_weapon(Game.selected)
    sprite.sprite_frames = Anim.build(Game.selected, active)
    sprite.centered = false
    sprite.offset = Vector2(-FOOT_X, -Anim.BASE_Y)
    sprite.scale = Vector2(SPR_SC, SPR_SC)
    player.add_child(sprite)
    var outline := ShaderMaterial.new()
    outline.shader = preload('res://scripts/evade.gdshader')
    sprite.material = outline
    sprite.play(&'run')
    weapon.bind(sprite, Game.selected, active)
    cur_anim = &'run'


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


func _pin(control: Control, anchor: Vector2) -> void:
    var design_pos := control.position
    control.set_anchor(SIDE_LEFT, anchor.x)
    control.set_anchor(SIDE_RIGHT, anchor.x)
    control.set_anchor(SIDE_TOP, anchor.y)
    control.set_anchor(SIDE_BOTTOM, anchor.y)
    control.position = design_pos + (hud.size - ScreenLayout.DESIGN) * anchor


func _build_hud() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)
    hud = Control.new()
    hud.size = ScreenLayout.DESIGN
    hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
    layer.add_child(hud)
    hud_wash = UI.wash(hud, Rect2(0, 0, W, 118), Color("#071520e8"), Color("#07152000"), true)
    UI.picture(hud, load(Game.head_path(Game.selected)), Rect2(25, 19, 65, 65))
    _hud_label(str(cdata['name']), 21, UI.PAPER, Vector2(105, 16))
    hp_lb = _hud_label('', 26, Color("#fb9b83"), Vector2(105, 46))
    score_lb = _hud_label('0', 34, UI.PAPER, Vector2(451, 11), Vector2(378, 51), HORIZONTAL_ALIGNMENT_CENTER)
    dist_lb = _hud_label('', 18, UI.MIST, Vector2(451, 57), Vector2(378, 32), HORIZONTAL_ALIGNMENT_CENTER)
    _pin(score_lb, Vector2(0.5, 0))
    _pin(dist_lb, Vector2(0.5, 0))
    coin_lb = _hud_label('', 23, UI.GOLD, Vector2(870, 18), Vector2(256, 34), HORIZONTAL_ALIGNMENT_RIGHT)
    UI.set_coin_font(coin_lb)
    _pin(coin_lb, Vector2.RIGHT)
    var coin_rates := _hud_label('拾取 ×%d  ·  击败 +%d' % [Game.COIN_RATE, Game.MONSTER_REWARD], 15, UI.MIST, Vector2(874, 55), Vector2(252, 28), HORIZONTAL_ALIGNMENT_RIGHT)
    UI.set_coin_font(coin_rates)
    _pin(coin_rates, Vector2.RIGHT)
    milestone_lb = _hud_label('', 37, UI.GOLD, Vector2(380, 107), Vector2(520, 66), HORIZONTAL_ALIGNMENT_CENTER)
    milestone_lb.hide()
    _pin(milestone_lb, Vector2(0.5, 0))
    _pin(UI.button(hud, '暂停', Rect2(1153, 22, 95, 44), _toggle_pause), Vector2.RIGHT)
    map_caption = _hud_label('%s  ·  %s' % [map_data['name'], map_data['difficulty']], 17, map_data['accent'], Vector2(27, 96))
    boss_strip = Game.panel_box(hud,Vector2(395,94),Vector2(490,58),UI.MIST.darkened(0.5),Color('#10202bea'),3,1)
    _pin(boss_strip,Vector2(0.5,0))
    boss_title = UI.label(boss_strip,'',17,Vector2(14,3),UI.PAPER)
    UI.rule(boss_strip,Rect2(15,39,460,8),Color('#58343c'))
    boss_fill = UI.rule(boss_strip,Rect2(15,39,460,8),Color('#e25a58'))
    boss_strip.hide()
    warning = Game.panel_box(hud,Vector2(310,269),Vector2(660,126),Color('#fff3ef'),Color('#a32131ed'),3,2)
    _pin(warning,Vector2(0.5,0.5))
    for y in [5,116]:
        UI.rule(warning,Rect2(9,y,642,4),Color('#fff3ef'))
    var warning_font := FontVariation.new()
    warning_font.base_font = UI.SANS_BOLD
    warning_font.spacing_glyph = 5
    var word := UI.label(warning,'WARNING',72,Vector2(0,-2),Color.WHITE)
    word.add_theme_font_override("font", warning_font)
    word.size.x = 660
    word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    var incoming := UI.label(warning,'首领接近',20,Vector2(0,83),Color.WHITE)
    incoming.add_theme_font_override("font", UI.SANS_BOLD)
    incoming.size.x = 660
    incoming.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    warning.hide()


func _make_overlay(title: String, accent: Color) -> Control:
    var box := Control.new()
    box.visible = false
    hud.get_parent().add_child(box)
    ScreenLayout.fit_page(box)
    var dim := ColorRect.new()
    dim.color = Color(0.0, 0.02, 0.06, 0.78)
    box.add_child(dim)
    dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    ScreenLayout.bleed(dim)
    var p := UI.dialog_panel(box)
    UI.rule(p, Rect2(0, 0, 96, 3), accent)
    ScreenLayout.pin_to_safe(UI.label(box, title, 54, Vector2(100, 104), UI.GOLD, true), Vector2.ZERO)
    var summary := UI.section(box, Vector2(0, 0.46))
    UI.picture(summary, load(Game.head_path(Game.selected)), Rect2(101, 205, 76, 76))
    UI.label(summary, cdata['name'], 28, Vector2(200, 201))
    overlay_maps.append(UI.label(summary, '%s  ·  %s' % [map_data['name'], map_data['difficulty']], 21, Vector2(201, 250), UI.MIST))
    return box


func _overlay_btn(box: Control, text: String, y: float, accent: Color, cb: Callable) -> void:
    ScreenLayout.pin_to_safe(UI.button(box, text, Rect2(768, y, 400, 61), cb, accent.r > 0.85), Vector2(1, 0.55))


func _settle_run() -> bool:
    if settled:
        return true
    if challenge:
        if Game.finish_challenge(challenge_won) != OK:
            return false
    else:
        Game.finish_run(score, dist_m, got_coins, defeated_monsters)
    settled = true
    return true


func _leave(path: String) -> void:
    if not _settle_run():
        over_lb.text = '奖励尚未保存，返回时将重新结算。'
        return
    if path == 'res://scenes/main_menu.tscn':
        Game.challenge_map = ''
        Game.chain_mode = false
    Game.goto(path)


func _build_overlays() -> void:
    var orange := Color(0.95, 0.55, 0.2)
    var blue := Color(0.4, 0.65, 1.0)
    var grey := Color(0.6, 0.6, 0.78)
    pause_box = _make_overlay('暂停', blue)
    pause_stats = UI.label(pause_box, '', 28, Vector2(104, 335))
    UI.set_coin_font(pause_stats)
    pause_stats.add_theme_constant_override('line_spacing', 14)
    ScreenLayout.pin_to_safe(pause_stats, Vector2(0, 0.46))
    ScreenLayout.pin_to_safe(UI.button(pause_box, '按键设置', Rect2(768, 509, 188, 57), _open_touch_editor), Vector2(1, 0.55))
    ScreenLayout.pin_to_safe(UI.sound_switch(pause_box, Rect2(972, 509, 196, 57)), Vector2(1, 0.55))
    _overlay_btn(pause_box, '继续', 220, orange, _toggle_pause)
    var restart_path := 'res://scenes/boss_select.tscn' if challenge else 'res://scenes/game.tscn'
    _overlay_btn(pause_box, '退出本次挑战' if challenge else '重新开始', 316, blue, _leave.bind(restart_path))
    _overlay_btn(pause_box, '返回主界面', 412, grey, _leave.bind('res://scenes/main_menu.tscn'))
    over_box = _make_overlay('本局结束', Color(1, 0.75, 0.3))
    over_lb = Label.new()
    UI.set_coin_font(over_lb)
    over_lb.position = Vector2(104, 324)
    over_lb.size = Vector2(540, 250)
    over_lb.add_theme_font_size_override('font_size', 26)
    over_lb.add_theme_color_override('font_color', Color(0.92, 0.95, 1))
    over_lb.add_theme_constant_override('line_spacing', 4)
    over_box.add_child(over_lb)
    ScreenLayout.pin_to_safe(over_lb, Vector2(0, 0.46))
    _overlay_btn(over_box, '再次挑战' if challenge else '再来一局', 286, orange, _leave.bind(restart_path))
    var back_path := 'res://scenes/map_select.tscn' if challenge else 'res://scenes/main_menu.tscn'
    _overlay_btn(over_box, '返回地图' if challenge else '返回主界面', 390, grey, _leave.bind(back_path))


func _open_touch_editor() -> void:
    if is_instance_valid(editor): return
    _release_touch()
    pause_box.hide()
    hud.hide()
    editor = TouchEditor.new()
    editor.closed.connect(func():
        editor = null
        _place_touch_buttons()
        hud.show()
        pause_box.show()
    , CONNECT_ONE_SHOT)
    add_child(editor)


func _build_touch() -> void:
    for action in TouchLayout.ACTIONS:
        touch_buttons[action] = TouchLayout.create_button(hud, action)


func _place_touch_buttons() -> void:
    var poses := TouchLayout.resolve(Game.touch_layout, hud.size)
    for action in touch_buttons:
        TouchLayout.apply(touch_buttons[action], poses[action])


func _player_rect() -> Rect2:
    var sz: Vector2 = SLIDE if sliding else STAND
    return Rect2(Vector2(PLAYER_X - sz.x / 2.0, py if hanging else py - sz.y), sz)


func _attack_rect() -> Rect2:
    return Rect2(PLAYER_X + 10.0, py - 10.0 if hanging else py - 160.0, 170.0 * attack_scale, 170.0)


func _detach_support() -> void:
    if is_instance_valid(support):
        dive_land = false
        dive_combo_window = 0.0
    if hanging:
        py += STAND.y
    support = null
    hanging = false
    rope_target_below = false
    rope_depth = 0.0


func _start_rope_flip(up: bool) -> void:
    if rope_target_below == (not up):
        return
    # Reverse the current clip mid-turn. Switching clips here would snap the pose.
    if rope_depth == 0.0 or rope_depth == 1.0:
        rope_clip = &'rope_up' if up else &'rope_down'
    rope_target_below = not up
    Sound.effect('flip')
    slide_t = 0.0


# 预测按下俯冲时最先接触的承托面，绳尾和绳地并行处也按实际行进方向判断。
func _dive_lands_on_rope() -> bool:
    var travel_speed := frame_travel * Engine.physics_ticks_per_second / RUN_PACE
    var fall_speed := maxf(vy, DIVE_SPEED) + 0.5 * GRAVITY / Engine.physics_ticks_per_second
    var first_time := INF
    var is_rope := false
    for surface: Terrain in terrain_root.get_children():
        if not surface.solid or surface.position.x + surface.width < PLAYER_X:
            continue
        var slope := (surface.end_height - surface.position.y) / surface.width
        var distance := surface.position.y + slope * (PLAYER_X - surface.position.x) - py
        if distance < -0.5:
            continue
        var relative_speed := fall_speed - slope * travel_speed
        var time := (sqrt(relative_speed * relative_speed + 2.0 * GRAVITY * maxf(distance, 0.0)) - relative_speed) / GRAVITY
        if time < first_time and surface.supports(PLAYER_X + travel_speed * time):
            first_time = time
            is_rope = surface.kind == 'rope'
    return is_rope


func _update_player(delta: float, real_delta: float) -> void:
    # 输入宽限、技能说明中的秒数以及受击保护按现实时间计算。
    coyote = maxf(0, coyote - real_delta)
    jump_buffer = maxf(0, jump_buffer - real_delta)
    air_jump_window = maxf(0, air_jump_window - real_delta)
    dive_combo_window = maxf(0, dive_combo_window - real_delta)
    var jump_pressed := Input.is_action_just_pressed('jump')
    var slide_pressed := Input.is_action_just_pressed('slide')
    if jump_pressed:
        jump_buffer = 0.10
    reach_window = maxf(0, reach_window - real_delta)
    evade_window = maxf(0, evade_window - real_delta)
    if dodge_t > 0:
        dodge_t = maxf(0, dodge_t - delta)
        sprite.material.set_shader_parameter('strength', minf(1, dodge_t / 0.12))
    if absorb_delay > 0:
        absorb_delay -= real_delta
        if absorb_delay <= 0:
            _collect_visible()
    if extra_sweep > 0:
        extra_sweep -= real_delta
        if extra_sweep <= 0:
            _sweep()
    if dash_t > 0 and dash_t <= real_delta:
        reach_window = 2.0 if rank >= 3 else 0.0
        evade_window = 1.0 if rank >= 4 else 0.0
        if rank >= 6 and dash_breaks >= 2:
            _sweep()
    inv_t = maxf(inv_t - real_delta, 0.0)
    atk_t = maxf(atk_t - delta, 0.0)
    atk_cd = maxf(atk_cd - delta, 0.0)
    skill_cd = maxf(skill_cd - real_delta, 0.0)
    weapon_cd = maxf(weapon_cd - real_delta, 0.0)
    dash_t = maxf(dash_t - real_delta, 0.0)
    magnet_t = maxf(magnet_t - real_delta, 0.0)
    glide_t = maxf(glide_t - real_delta, 0.0)
    parry_t = maxf(parry_t - real_delta, 0.0)
    belly_guard_t = maxf(belly_guard_t - real_delta, 0.0)
    riposte_t = maxf(riposte_t - real_delta, 0.0)
    slide_t = maxf(slide_t - delta, 0.0)
    hurt_t = maxf(hurt_t - delta, 0.0)
    djump_t = maxf(djump_t - delta, 0.0)
    tjump_t = maxf(tjump_t - delta, 0.0)
    atk_anim_t = maxf(atk_anim_t - delta, 0.0)
    weapon_cast_t = maxf(weapon_cast_t - delta, 0.0)
    sprint_t = maxf(sprint_t - delta, 0.0)
    if is_instance_valid(support) and not support.supports(PLAYER_X):
        var walked_off := support.solid and support.kind != 'rope'
        _detach_support()
        jumps_left = mini(jumps_left, jumps_max - 1)
        if Game.selected == 'milkfrog':
            jump_n = 1
            cloak_budget = _frog_glide_budget()
        # 相邻坡面在一帧内平滑交接，断口和失效桥面仍会失去支撑。
        if walked_off:
            coyote = 0.08
            for surface: Terrain in terrain_root.get_children():
                if (surface.kind != 'rope' and surface.supports(PLAYER_X)
                        and absf(surface.height_at(PLAYER_X) - py) <= frame_travel * 0.6 + 4.0):
                    support = surface
                    break
    if not is_instance_valid(support):
        _detach_support()
    if magnet_t <= 0.0:
        coin_mult = 1
    var cap := jumps_max + (1 if glide_t > 0.0 else 0)
    var on_ground := support != null
    var on_rope := on_ground and support.kind == 'rope'
    var air_dive_pressed := slide_pressed and not on_ground
    if support != null:
        py = support.height_at(PLAYER_X)
        vy = 0.0
    if on_ground:
        cloak_open = false
        cloak_budget = 0.0
        jump_held_time = 0.0
        air_jump_window = 0.0
        jumps_left = cap
        jump_n = 0
        if dive_land and not on_rope:
            dive_land = false
            slide_t = 0.55
    else:
        if jump_pressed:
            air_jump_window = ROPE_COMBO_TIME
        if air_dive_pressed:
            dive_land = true
            dive_combo_window = ROPE_COMBO_TIME
            rope_land_on_top = air_jump_window > 0.0
    # 先跳后下翻时，跳跃可能还在落地预输入窗口中。组合键只结算一次。
    var combo_jump := jump_pressed or (air_dive_pressed and rope_land_on_top and jump_buffer > 0.0)
    if combo_jump and dive_land and dive_combo_window > 0.0 and (on_rope or (not on_ground and _dive_lands_on_rope())):
        rope_land_on_top = true
        jump_buffer = 0.0
    elif on_rope and (hanging or rope_target_below or dive_land):
        jump_buffer = 0.0
        if jump_pressed and rope_target_below:
            _start_rope_flip(true)
    var buffer_landing := false
    if jump_buffer > 0 and not on_ground and vy > 0 and coyote <= 0:
        var buffer_motion_time := jump_buffer * RUN_PACE
        var fall_distance := vy * buffer_motion_time + 0.5 * GRAVITY * buffer_motion_time * buffer_motion_time
        for tile: Terrain in terrain_root.get_children():
            if tile.supports(PLAYER_X):
                var distance := tile.height_at(PLAYER_X) - py
                if distance >= 0 and distance < fall_distance:
                    # 绳下的地板也可能进入预测范围，按俯冲途中先碰到的表面处理。
                    buffer_landing = not (dive_land and jumps_left > 0 and _dive_lands_on_rope())
                    break
    if jump_buffer > 0 and not buffer_landing and (on_ground or coyote > 0 or jumps_left > 0):
        jump_buffer = 0.0
        Sound.effect('jump')
        if on_ground or coyote > 0:
            coyote = 0.0
            _detach_support()
            vy = JUMP_V
            jumps_left = cap - 1
            jump_n = 1
            if Game.selected == 'hornet':
                cloak_budget = 3.0 + 0.5 * rank
            elif Game.selected == 'milkfrog':
                cloak_budget = _frog_glide_budget()
            on_ground = false
            dive_land = false
            slide_t = 0.0
            djump_t = 0.0
            tjump_t = 0.0
            _play(&'jump', true)
        elif jumps_left > 0:
            dive_land = false
            wing_dive = false
            vy = AIR_JUMP_V
            jumps_left -= 1
            jump_n += 1
            if jump_n >= 3 and sprite.sprite_frames.has_animation(&'tjump'):
                used_third = true
                tjump_t = TJUMP_TIME
                djump_t = 0.0
                _play(&'tjump', true)
            else:
                djump_t = 0.36 if Game.selected == 'hornet' else DJUMP_TIME
                tjump_t = 0.0
                _play(&'djump', true)
    if air_dive_pressed:
        cloak_budget = 0.0
        Sound.effect('dive')
        wing_dive = glide_t > 0.0
        vy = maxf(vy, DIVE_SPEED)
        djump_t = 0.0
        tjump_t = 0.0
        dive_land = true
    elif slide_pressed and on_ground:
        if on_rope:
            if not jump_pressed:
                dive_land = false
                _start_rope_flip(rope_target_below)
        else:
            slide_t = 0.5
            sprint_t = 0.5
    sliding = on_ground and slide_t > 0.0 and (support == null or support.kind != 'rope')
    if Input.is_action_just_pressed('attack') and atk_cd <= 0.0 and parry_t <= 0.0 and riposte_t <= 0.0 and belly_guard_t <= 0:
        _start_swing()
        weapon_cast_t = 0.0
        weapon.start_swing(empowered_swing)
        Sound.effect('slash')
        atk_t = 0.25
        atk_cd = 0.35
        atk_anim_t = ATK_TIME
        _play(&'attack', true)
    if Input.is_action_just_pressed('skill'):
        _use_skill()
    if Input.is_action_just_pressed('weapon'):
        _cast_weapon()
    if Game.selected in ['hornet', 'milkfrog'] and not on_ground:
        jump_held_time = jump_held_time + real_delta if Input.is_action_pressed('jump') else 0.0
        var ready_to_glide := jump_n == 3 if Game.selected == 'milkfrog' else jump_n == 2 and djump_t <= 0
        cloak_open = (ready_to_glide and jump_held_time >= CLOAK_HOLD_TIME
                and cloak_budget > 0 and vy >= 0 and not dive_land and hurt_t <= 0
                and belly_guard_t <= 0 and parry_t <= 0 and riposte_t <= 0 and atk_anim_t <= 0 and weapon_cast_t <= 0)
        if cloak_open:
            cloak_budget = maxf(0.0, cloak_budget - real_delta)
    var previous_y := py
    if support == null:
        # 采样原物理步长下的跳跃曲线，提速后仍能跳到同样高度的绳索。
        var step_velocity := vy + 0.5 * GRAVITY * (delta + real_delta)
        vy += GRAVITY * delta
        if (glide_t > 0.0 or cloak_open) and not dive_land:
            vy = minf(vy, 170.0)
            step_velocity = minf(step_velocity, 170.0)
        py += step_velocity * delta
    if support == null and vy >= 0.0:
        var landing: Terrain
        for surface: Terrain in terrain_root.get_children():
            var top := surface.height_at(PLAYER_X)
            if surface.supports(PLAYER_X) and previous_y <= top + 0.5 and py >= top:
                if landing == null or top < landing.height_at(PLAYER_X):
                    landing = surface
        if landing != null:
            support = landing
            cloak_open = false
            cloak_budget = 0.0
            jump_held_time = 0.0
            if Game.selected == 'gpt':
                if wing_dive and rank >= 5:
                    reach_window = 1.0
                if used_third and air_evaded and rank >= 6:
                    skill_cd = maxf(0, skill_cd - 2)
                wing_dive = false
                used_third = false
                air_evaded = false
            py = landing.height_at(PLAYER_X)
            vy = 0.0
    # 临近绳面时两个键可能分属落地前后两帧。保留剩余连按时间，再决定是否向下翻。
    if dive_land and support != null and support.kind == 'rope':
        jump_buffer = 0.0
        if rope_land_on_top or dive_combo_window <= 0.0:
            dive_land = false
            if not rope_land_on_top:
                _start_rope_flip(false)
    if support != null and support.kind == 'rope':
        rope_depth = move_toward(rope_depth, 1.0 if rope_target_below else 0.0, real_delta / ROPE_FLIP_SECONDS)
        hanging = rope_depth >= 0.5
    player.position.y = py
    _frame_jump()
    if py > 980.0:
        _game_over()
        return
    var grounded := support != null
    _choose_anim(grounded)
    player.scale.y = -1.0 if hanging and not String(cur_anim).begins_with('rope_') else 1.0
    var blink := inv_t > 0.0 and dash_t <= 0.0 and int(clock * 20.0) % 2 == 0
    sprite.modulate = Color(1, 1, 1, 0.4) if blink else Color(1, 1, 1, 1)
    if dash_t > 0.0:
        var tint: Color = cdata['color']
        sprite.modulate = tint.lightened(0.5)
    weapon.set_skill_phase(1.0 - weapon_cast_t / ATK_TIME if weapon_cast_t > 0 else -1.0)
    shadow.hide()
    var shadow_y := INF
    for surface: Terrain in terrain_root.get_children():
        var top := surface.height_at(PLAYER_X)
        if surface.supports(PLAYER_X) and top >= py and top < shadow_y:
            shadow_y = top
    if shadow_y < INF:
        shadow.show()
        shadow.position.y = shadow_y + 2.0
        var h := clampf((shadow_y - py) / 420.0, 0.0, 1.0)
        shadow.scale = Vector2.ONE * (1.0 - 0.5 * h)


var atk_anim_t: float = 0.0


func _play(anim: StringName, force: bool = false) -> void:
    if cur_anim == anim and not force:
        return
    cur_anim = anim
    sprite.play(anim)
    if force:
        sprite.set_frame_and_progress(0, 0.0)


func _choose_anim(on_ground: bool) -> void:
    if on_ground:
        djump_t = 0.0
        tjump_t = 0.0
    if hurt_t > 0.0:
        _play(&'hurt')
    elif riposte_t > 0.0:
        _play(&'riposte')
    elif parry_t > 0.0:
        _play(&'parry')
    elif belly_guard_t > 0.0:
        _play(&'guard')
    elif rope_depth > 0.0 and rope_depth < 1.0:
        _play(rope_clip)
        sprite.pause()
        var progress := rope_depth if rope_clip == &'rope_down' else 1.0 - rope_depth
        var last_frame := sprite.sprite_frames.get_frame_count(rope_clip) - 1
        sprite.set_frame_and_progress(roundi(progress * last_frame), 0.0)
    elif dash_t > 0.0:
        _play(&'dive_loop')
    elif weapon_cast_t > 0.0 and Game.selected == "gpt" and not on_ground and vy > 0.0:
        _play(&'glide')
    elif weapon_cast_t > 0.0:
        var casting := _weapon_cast_animation()
        _play(casting)
        sprite.set_frame_and_progress(roundi((1.0 - weapon_cast_t / ATK_TIME) * (sprite.sprite_frames.get_frame_count(casting) - 1)), 0.0)
    elif atk_anim_t > 0.0:
        _play(&'attack')
    elif on_ground and hanging:
        _play(&'rope_hang')
    elif sliding:
        if cur_anim == &'dive_in':
            if not sprite.is_playing():
                _play(&'dive_loop')
        elif cur_anim != &'dive_loop':
            _play(&'dive_in', true)
    elif not on_ground:
        if dive_land and Game.selected in ['hornet', 'milkfrog']:
            _play(&'plunge')
        elif cloak_open:
            if cur_anim not in [&'glide_in', &'glide']:
                _play(&'glide_in', true)
            elif cur_anim == &'glide_in' and not sprite.is_playing():
                _play(&'glide')
        elif tjump_t > 0.0:
            _play(&'tjump')
        elif djump_t > 0.0:
            _play(&'djump')
        elif glide_t > 0.0 and vy > 0.0 and sprite.sprite_frames.has_animation(&'glide'):
            _play(&'glide')
        elif vy < 0.0:
            _play(&'jump')
        else:
            _play(&'fall')
    elif cur_anim == &'dive_in' or cur_anim == &'dive_loop':
        _play(&'dive_out')
    elif cur_anim == &'dive_out' and sprite.is_playing():
        pass
    else:
        var from_flip := cur_anim == &'rope_up' and Anim.ROPE_UP_RUN_FRAME.has(Game.selected)
        _play(&'run')
        if from_flip:
            sprite.set_frame_and_progress(Anim.ROPE_UP_RUN_FRAME[Game.selected], 0.0)
    sprite.position = Anim.shift(Game.selected, cur_anim, sprite.frame) * SPR_SC


func _spawn_ghost() -> void:
    var g := Sprite2D.new()
    g.texture = sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
    g.centered = false
    g.offset = sprite.offset
    g.scale = sprite.scale * player.scale
    g.position = player.position + sprite.position * player.scale
    g.modulate = Color(0.03, 0.05, 0.12, 0.55)
    g.set_meta('age', 0.0)
    weapon.copy_item_to(g)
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
        g.modulate.a = float(g.get_meta('opacity', 0.55)) * clampf(1.0 - age / 0.3, 0.0, 1.0)
        if age >= 0.3:
            g.queue_free()


func _use_skill() -> void:
    if skill_cd > 0.0 or over or Game.selected == 'doubao':
        return
    if Game.selected == 'hornet' and hurt_t > 0:
        return
    Sound.effect('skill')
    skill_cd = float(cdata['cd'])
    match Game.selected:
        'milkfrog':
            belly_guard_t = 1.2
            _play(&'guard', true)
        'hornet':
            parry_t = PARRY_WINDOW
            atk_t = 0.0
            atk_anim_t = 0.0
            _play(&'parry', true)
        'grok':
            var duration := 2.5 if rank >= 5 else 2.0 if rank >= 3 else 1.6 if rank >= 1 else 1.3
            inv_t = maxf(inv_t,duration)
            skill_cd -= floori(rank / 2.0)
        'whale':
            dash_breaks = 0
            dash_t = 1.4 if rank >= 2 else 1.2
            inv_t = maxf(inv_t, dash_t)
        'claude':
            magnet_t = 7.0 if rank >= 1 else 6.0
            coin_mult = 2
            ink_coins = 0
            absorb_delay = 1.0 if next_absorb else 0.0
            next_absorb = false
            _collect_visible()
        'gpt':
            glide_t = 3.0 if rank >= 1 else 2.5
            air_check = rank >= 3
            used_third = false
            air_evaded = false
            jumps_left += 1


func _update_world(delta: float) -> void:
    var boost := 2.4 if dash_t > 0.0 else 1.35 if sprint_t > 0.0 else 1.0
    var dx := speed * boost * delta
    if boss != null:
        frame_travel = 0.0
        scroll += dx * 0.38
        _scroll_backdrops()
        _update_fx(delta,0)
        shards.advance(delta,0)
        return
    frame_travel = dx
    dist_px += dx
    var distance_meters := dist_px / PX_PER_METER
    dist_m = floori(distance_meters)
    # 直接按未取整的里程提速，跑到 2400 米时获得一半速度增量。
    var speed_gain := distance_meters / (distance_meters + SPEED_HALF_GAIN_METERS)
    var base_speed: float = map_data['speed']
    speed = lerpf(base_speed, MAX_SPEED, speed_gain)
    scroll += dx
    _scroll_backdrops()
    course_end -= dx
    for surface: Terrain in terrain_root.get_children():
        surface.position.x -= dx
        surface.step(delta, speed * boost, PLAYER_X)
        if surface.position.x + surface.width < world_view.position.x - 100.0:
            surface.queue_free()
    for t: Thing in things_root.get_children():
        t.position.x -= dx
        if t.position.x > maxf(world_view.end.x + 100, PLAYER_X + speed * 1.6 + 280):
            continue
        t.step(delta, speed, Vector2(PLAYER_X, py))
        if t.position.x < world_view.position.x - 320.0:
            t.queue_free()
        elif magnet_t > 0.0 and t.kind == 'coin' and not t.dead:
            var pull: Vector2 = Vector2(PLAYER_X, py - 80.0) - t.position
            if pull.length() < 700.0:
                t.position += pull.normalized() * 900.0 * delta
    _ensure_course()
    _update_fx(delta, dx)
    shards.advance(delta, dx)


func _add(kind: String, x: float, yb: float = GROUND_Y, surface: Terrain = null) -> Thing:
    var t: Thing = Thing.new()
    t.setup(kind, x, yb)
    t.surface = surface
    things_root.add_child(t)
    return t


func _coin_row(x: float, yb: float, n: int) -> void:
    for i in n:
        _add('coin', x + i * 50.0, yb)


func _spawn() -> void:
    section_index += 1
    var hard := clampf(dist_m / 2200.0, 0.0, 1.0)
    var recovery := lerpf(1.3, 1.12, hard)
    # 每八段包含三段纯绳索，另一段绳地并行。
    match (section_index - 1) % 8:
        0: _broken_section(false, recovery, hard)
        1, 3, 7: _rope_section(true, recovery)
        2: _hill_section(false, recovery)
        4: _broken_section(true, recovery, hard)
        5: _rope_section(false, recovery)
        6: _hill_section(true, recovery)


func _surface(kind: String, x: float, y: float, width: float, to_y: float = NAN) -> Terrain:
    var surface := Terrain.new()
    var color: Color = map_data['accent'] if kind == 'rope' else map_data['ground']
    surface.setup(kind, x, y, width, color, map_id, to_y)
    surface.floor_bottom = maxf(760.0, world_view.end.y + 1.0)
    terrain_root.add_child(surface)
    return surface


func _ensure_course() -> void:
    if boss != null or challenge:
        return
    while course_end < world_view.end.x + 2200.0:
        _spawn()


func _combat_strip(x: float, lane: float, recovery: float, surface: Terrain, waves: int = 2) -> float:
    var cursor := x
    var enemies: Array = map_data['enemies']
    for wave in waves:
        var enemy: String = enemies[(section_index + wave) % enemies.size()]
        cursor = _monster_wave(enemy, cursor, lane, recovery, surface) + speed * recovery
        # 陷阱作为追加内容，怪物波保留，落地后有独立的起跳窗口。
        if randf() < trap_chance():
            cursor = _trap_wave(cursor, lane, recovery, surface) + speed * recovery
    return cursor


func _broken_section(collapse: bool, recovery: float, hard: float) -> void:
    var lead := speed * 1.4
    var bank := _surface('ground', course_end, GROUND_Y, lead)
    bank.broken_right = true
    var edge := course_end + lead
    # 单跳同高滞空约 0.75 秒，二段跳约 1.3 秒。
    var gap_width := speed * lerpf(1.08, 1.16, hard)
    _surface('fragile' if collapse else 'gap', edge, GROUND_Y, gap_width)
    for i in 9:
        var progress := i / 8.0
        _add('coin', edge - 85.0 + progress * (gap_width + 170.0), GROUND_Y - 60.0 - sin(progress * PI) * 240.0)
    var landing_x := edge + gap_width
    var landing := _surface('ground', landing_x, GROUND_Y, 1.0)
    landing.broken_left = true
    var end_x := _combat_strip(landing_x + speed * 1.4, GROUND_Y, recovery, landing)
    landing.width = end_x - landing_x + speed * 1.4
    course_end = landing_x + landing.width


func _rope_section(only_rope: bool, recovery: float) -> void:
    var x := course_end
    var approach := speed * 1.2
    _surface('slope', x, GROUND_Y, approach, GROUND_Y - 72.0)
    x += approach
    var overlap := speed * 1.15
    var takeoff := _surface('ground', x, GROUND_Y - 72.0, overlap)
    takeoff.broken_right = only_rope
    var lane := 378.0 if section_index % 2 == 0 else 402.0
    var rope := _surface('rope', x, lane, 1.0)
    for i in 6:
        _add('coin', x - speed * 0.35 + i * speed * 0.17, lerpf(GROUND_Y - 112.0, lane - 42.0, i / 5.0))
    var core_x := x + overlap
    var end_x := _combat_strip(core_x + speed * 1.35, lane, recovery, rope)
    var core_end := end_x + speed * 1.3
    if only_rope:
        _surface('gap', core_x, GROUND_Y, core_end - core_x)
    else:
        _surface('slope', core_x, GROUND_Y - 72.0, speed * 1.2, GROUND_Y)
        _surface('ground', core_x + speed * 1.2, GROUND_Y, core_end - core_x - speed * 1.2)
        _coin_row(core_x + speed * 1.5, GROUND_Y - 50.0, 8)
    # 绳尾提前恢复地面，站跑与倒挂都可以落到安全区。
    var landing := _surface('ground', core_end, GROUND_Y, speed * 2.6)
    landing.broken_left = only_rope
    rope.width = core_end - x + speed * 0.7
    course_end = core_end + landing.width


func _hill_section(steps: bool, recovery: float) -> void:
    var x := course_end
    var high := GROUND_Y - (80.0 if steps else 112.0)
    var ramp := speed * 1.35
    _surface('slope', x, GROUND_Y, ramp, high)
    x += ramp
    var top := _surface('ground', x, high, 1.0)
    var end_x := _combat_strip(x + speed * 1.3, high, recovery, top, 1) + speed * 1.3
    top.width = end_x - x
    var next_height := GROUND_Y - 154.0 if steps else GROUND_Y + 38.0
    _surface('slope', end_x, high, ramp, next_height)
    x = end_x + ramp
    var bottom := _surface('ground', x, next_height, 1.0)
    end_x = _combat_strip(x + speed * 1.3, next_height, recovery, bottom, 1) + speed * 1.3
    bottom.width = end_x - x
    _surface('slope', end_x, next_height, ramp, GROUND_Y)
    course_end = end_x + ramp


func trap_chance() -> float:
    return minf(float(map_data['traps']) + clampf(dist_m / 2200.0, 0, 1) * 0.22, 0.62)


func _monster_wave(kind: String, x: float, lane: float, recovery: float, surface: Terrain = null) -> float:
    var data: Dictionary = MapData.ENEMIES[kind]
    var groups: Vector2i = data['groups']
    var count: Vector2i = data['count']
    var cursor := x
    var abundance := lerpf(0.6, 0.85, clampf(dist_m / 2200.0, 0, 1))
    var group_count := groups.y if randf() < abundance else groups.x
    for group in group_count:
        var amount := count.y if randf() < abundance else count.x
        for member in amount:
            _add(kind, cursor + member * float(data['spacing']), lane, surface)
        var span: float = (amount - 1) * float(data['spacing']) + data['size'].x
        _coin_row(cursor, lane - 235.0, 3)
        # 使用包含冲锋速度的间距，慢速地图也有足够的二段跳窗口。
        cursor += span + (speed + 260.0) * recovery
    return cursor - (speed + 260.0) * recovery + 100.0


func _trap_wave(x: float, lane: float, recovery: float, surface: Terrain = null) -> float:
    var hard := clampf(dist_m / 2200.0, 0, 1)
    var count := 1 + int(hard >= 0.35) + int(hard >= 0.75)
    var cursor := x
    for i in count:
        # 所有陷阱最多 96 宽、72 高，任何角色的二段跳均可越过。
        _add('spike' if randf() < 0.72 else 'crate', cursor, lane, surface)
        for j in 4:
            _add('coin', cursor - 75 + j * 52, lane - 155.0 - sin(j / 3.0 * PI) * 72.0)
        cursor += 96.0 + speed * recovery
    return cursor - speed * recovery + 100.0


func _start_swing() -> void:
    attack_scale = 1.0
    empowered_swing = false
    if Game.selected == 'gpt' and rank >= 2 and glide_t > 0 and support == null:
        attack_scale = 1.2
    if reach_window <= 0:
        return
    match Game.selected:
        'whale': attack_scale = 1.25
        'gpt': attack_scale = 1.35
        'doubao':
            attack_scale = 1.35 if rank >= 5 else 1.25 if rank >= 3 else 1.15
            empowered_swing = true
    if Game.selected != 'doubao' or rank < 4:
        reach_window = 0.0


func _collect_visible() -> void:
    for t: Thing in things_root.get_children():
        if t.kind == 'coin' and not t.dead and t.position.x >= world_view.position.x and t.position.x <= world_view.end.x:
            _collect(t)


func _collect(t: Thing) -> void:
    t.smash()
    got_coins += coin_mult
    Sound.effect('coin')
    if Game.selected != 'claude' or rank < 2 or magnet_t <= 0:
        return
    ink_coins += 1
    if ink_coins == 3 and not ward:
        ward = true
        pages += 1
        if rank >= 4:
            magnet_t += 1.0
        if rank >= 6 and pages == 2:
            if hp < max_hp:
                hp += 1
            else:
                stored_heal = true


func _sweep() -> void:
    var nearest: Thing
    var reach := _attack_rect()
    reach.size.x = 250
    for t: Thing in things_root.get_children():
        if t.breakable and not t.dead and reach.intersects(t.rect()):
            if nearest == null or t.position.x < nearest.position.x:
                nearest = t
    if nearest != null:
        _break_target(nearest)
    shards.burst(Vector2(PLAYER_X+140,py-75), cdata.color, 'feather')
    Sound.effect('slash')


func _break_target(t: Thing) -> void:
    t.smash(true)
    kills += 1
    var mat := 'wood' if t.kind == 'crate' else 'feather' if t.behavior in ['arc','straight'] else 'stone'
    var color := Color('#bd8153') if mat == 'wood' else map_data['ground'] as Color
    shards.burst(t.position,color,mat)
    Sound.effect(mat)
    if t.is_monster or t.kind in ['enemy','crow']:
        defeated_monsters += 1
        _show_monster_reward(t.position)


func _try_evade() -> bool:
    var chance := 0.0
    match Game.selected:
        'whale':
            if evade_window > 0:
                evade_window = 0
                chance = 0.20
        'claude':
            if ward:
                ward = false
                chance = 0.25 if rank >= 3 else 0.12
        'gpt':
            if glide_t > 0 and support == null and air_check:
                air_check = false
                chance = 0.18
    if chance <= 0 or randf() >= chance:
        return false
    if Game.selected == 'claude' and rank >= 5:
        next_absorb = true
    if Game.selected == 'gpt':
        air_evaded = true
        if rank >= 4:
            glide_t += 0.5
    dodge_t = 0.22
    sprite.material.set_shader_parameter('glow', cdata.color)
    sprite.material.set_shader_parameter('strength', 1.0)
    var note := UI.label(self,'闪避',32,Vector2(PLAYER_X-24,py-183),UI.PAPER)
    var tw := note.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_STOP)
    tw.tween_property(note,'position:y',note.position.y-14,0.15)
    tw.tween_property(note,'modulate:a',0.0,0.12)
    tw.tween_callback(note.queue_free)
    Sound.effect('evade')
    return true


func _frog_glide_budget() -> float:
    return 0.5 + 0.25 * rank if rank > 0 else 0.0


func _belly_blocks(source: Vector2) -> bool:
    var offset := source - _player_rect().get_center()
    if belly_guard_t <= 0 or offset.x <= 0 or absf(offset.y) > offset.x * 1.6:
        return false
    _weapon_flash(_player_rect().get_center() + Vector2(38, 0), preload('res://assets/weapons/milkfrog_hit.png'))
    Sound.effect('evade')
    return true


func _check_hits() -> void:
    var pr := _player_rect().grow(-8.0)
    var ar := _attack_rect()
    for t: Thing in things_root.get_children():
        if t.dead or absf(t.position.x-PLAYER_X) > 440:
            continue
        var trect := t.rect()
        if t.kind == 'coin':
            if pr.grow(34.0).intersects(trect):
                _collect(t)
            continue
        if not t.hurts():
            continue
        if parry_t > 0 and inv_t <= 0 and not t.passed_player and pr.intersects(trect):
            if t.is_monster or t.kind in ['enemy','crow']:
                _riposte(trect.get_center())
                _break_target(t)
                continue
        var by_dash := dash_t > 0.0 and pr.grow(40.0).intersects(trect)
        var by_atk := atk_t > 0.0 and t.breakable and ar.intersects(trect)
        if by_dash or by_atk:
            if weapon.equipped:
                weapon.connected_hit = true
                _weapon_flash(trect.get_center(),weapon.scatter if Game.selected == 'doubao' and not weapon.followup else weapon.impact)
            _break_target(t)
            if by_dash:
                dash_breaks += 1
                if rank >= 5 and dash_breaks == 1:
                    dash_t += 0.2
                    inv_t = maxf(inv_t, dash_t)
            elif Game.selected == 'doubao' and rank > 0:
                if empowered_swing and rank == 6:
                    extra_sweep = 0.10
                empowered_swing = false
                reach_window = 3.0 if rank >= 2 else 2.0
            continue
        if inv_t <= 0 and not t.passed_player and pr.intersects(trect):
            t.passed_player = true
            if (t.is_monster or t.kind in ['enemy','crow']) and _belly_blocks(trect.get_center()):
                continue
            if _try_evade():
                continue
            t.smash()
            _hurt()
            if over:
                return
    score = dist_m + got_coins * 10 + kills * 50


func _show_monster_reward(at: Vector2) -> void:
    var reward := UI.label(self, '金币 +%d' % Game.MONSTER_REWARD, 21, at + Vector2(-35, -68), UI.GOLD)
    UI.set_coin_font(reward)
    var tween := reward.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_STOP)
    tween.tween_property(reward, 'position:y', reward.position.y - 33.0, 0.53)
    tween.tween_property(reward, 'modulate:a', 0.0, 0.27)
    tween.tween_callback(reward.queue_free)


func _update_distance_notice(delta: float) -> void:
    if over:
        milestone_lb.hide()
        return
    notice_time = maxf(0.0, notice_time - delta)
    if notice_time == 0.0 and dist_m >= next_milestone:
        milestone_lb.text = '已跑过  %d 米' % next_milestone
        next_milestone += MILESTONE_METERS
        notice_time = 2.2
    milestone_lb.visible = notice_time > 0.0
    milestone_lb.modulate.a = clampf(notice_time / 0.4, 0.0, 1.0)


func _hurt() -> void:
    parry_t = 0.0
    riposte_t = 0.0
    cloak_open = false
    cloak_budget = 0.0
    _detach_support()
    air_jump_window = 0.0
    dive_combo_window = 0.0
    jump_buffer = 0.0
    hp -= 1
    Sound.effect('hurt')
    if stored_heal and hp > 0:
        hp += 1
        stored_heal = false
    inv_t = 1.5
    vy = -420.0
    hurt_t = HURT_TIME
    atk_anim_t = 0.0
    weapon_cast_t = 0.0
    atk_t = 0.0
    dive_land = false
    slide_t = 0.0
    djump_t = 0.0
    tjump_t = 0.0
    _play(&'hurt', true)
    if hp <= 0:
        _game_over()


func _game_over() -> void:
    if over:
        return
    over = true
    things_root.process_mode = Node.PROCESS_MODE_DISABLED
    score = dist_m + got_coins * 10 + kills * 50
    _settle_run()
    if challenge:
        over_lb.text = '挑战失败\n已击败首领  %d\n挑战奖励  0 金币' % boss_kills
    else:
        var tail: String = '\n新纪录！' if Game.last['new_best'] else '\n最高分  ' + str(Game.best)
        over_lb.text = '得分  %d    距离  %d 米\n拾取金币  %d × %d\n击败敌人  %d × %d\n仓库金币  +%d    击破  %d' % [score, dist_m, got_coins, Game.COIN_RATE, defeated_monsters, Game.MONSTER_REWARD, Game.last['added'], kills] + tail
    var falling := py > 980
    death_time = 0.35 if falling else 0.65
    Sound.pause_music(true)
    Sound.effect('death')
    _update_hud()
    var at := Vector2(PLAYER_X, minf(py,675)-20)
    shards.farewell(at,Game.selected,cdata.color)
    if not falling:
        var has_defeat := sprite.sprite_frames.has_animation(&'defeat')
        _play(&'defeat' if has_defeat else &'hurt', true)
        player.scale.y = 1.0
        var death := player.create_tween().set_parallel(true).set_speed_scale(RUN_PACE)
        if not has_defeat:
            death.tween_property(player,'rotation',-1.05,0.35)
            death.tween_property(player,'position',player.position+Vector2(-33,22),0.45)
        death.tween_property(player,'modulate:a',0.0,0.28).set_delay(0.27)


func _show_settlement() -> void:
    death_time = 0
    over_box.show()
    Sound.effect('result')


func _update_hud() -> void:
    score_lb.text = str(score)
    dist_lb.text = '%d 米   ·   %d 速度' % [dist_m, roundi(speed * RUN_PACE)]
    coin_lb.text = '金币 %d' % (got_coins * Game.COIN_RATE + defeated_monsters * Game.MONSTER_REWARD)
    if hp_lb.get_meta('hp',-1) != hp:
        hp_lb.set_meta('hp',hp)
        hp_lb.text = '♥'.repeat(maxi(hp, 0)) + '♡'.repeat(maxi(max_hp - hp, 0))
    var caption := '技能'
    if Game.selected == 'doubao':
        caption = '已锁' if rank == 0 else '回锋' if reach_window > 0 else '被动'
    elif ward:
        caption = '护页'
    elif Game.selected == 'milkfrog':
        caption = '格挡'
    elif Game.selected == 'hornet':
        caption = '架针' if parry_t > 0 else '弹反'
    touch_buttons['skill'].refresh(caption, skill_cd, float(cdata['cd']))
    touch_buttons['weapon'].visible = weapon.equipped
    if weapon.equipped:
        touch_buttons['weapon'].refresh('武器',weapon_cd,Game.Arsenal.ITEMS[weapon.weapon_id][4])
    touch_buttons['attack'].refresh('攻击', atk_cd / RUN_PACE, 0.35 / RUN_PACE)
    var move_text := '俯冲'
    var jump_text := '跳跃'
    if support != null:
        move_text = ('上翻' if rope_target_below else '下翻') if support.kind == 'rope' else '冲刺'
        if hanging or rope_target_below:
            jump_text = '上翻'
        elif dive_land and support.kind == 'rope':
            jump_text = '落绳上'
    elif _dive_lands_on_rope():
        move_text = '下翻'
        if dive_land and dive_combo_window > 0.0:
            jump_text = '落绳上'
    if support == null and jump_n == 2 and cloak_budget > 0 and djump_t <= 0 and not dive_land:
        jump_text = '三段跳' if Game.selected == 'milkfrog' else '缓降' if cloak_open else '展篷'
    if Game.selected == 'milkfrog' and support == null and jump_n == 3 and cloak_budget > 0 and not dive_land:
        jump_text = '滑翔'
    touch_buttons['jump'].refresh(jump_text)
    touch_buttons['slide'].refresh(move_text)


func _start_boss(with_warning: bool) -> void:
    _detach_support()
    for root in [things_root, terrain_root]:
        for child in root.get_children():
            root.remove_child(child)
            child.queue_free()
    var left := minf(-256,world_view.position.x-128)
    course_end = maxf(W,world_view.end.x) + 500
    var floor_tile := _surface('ground',left,GROUND_Y,course_end-left)
    if py >= GROUND_Y:
        py = GROUND_Y
        vy = 0
        support = floor_tile
    boss = Encounter.new()
    add_child(boss)
    boss.setup(map_id,with_warning)
    boss.struck_player.connect(_boss_strike)
    boss.defeated.connect(_boss_cleared)
    boss.status_changed.connect(_boss_status)
    _boss_status()


func _boss_status() -> void:
    if boss == null: return
    warning.visible = boss.phase == 'warning'
    boss_strip.visible = not warning.visible
    boss_title.text = '%s    %d / %d     %s' % [boss.info.name,boss.health,boss.max_health,boss.hint]
    boss_fill.size.x = 460.0 * boss.health / boss.max_health


func _boss_strike(source: Vector2) -> void:
    if not over and _belly_blocks(source):
        return
    if not over and inv_t <= 0 and parry_t > 0:
        _riposte(_player_rect().get_center() + Vector2(35, 0))
        _weapon_flash(boss.actor.position, preload('res://assets/weapons/hornet_hit.png'))
        boss.damage(12)
        return
    if not over and inv_t <= 0 and not _try_evade():
        _hurt()


func _riposte(at: Vector2) -> void:
    parry_t = 0.0
    riposte_t = RIPOSTE_TIME
    inv_t = maxf(inv_t, RIPOSTE_TIME)
    _play(&'riposte', true)
    _weapon_flash(at, preload('res://assets/weapons/hornet_hit.png'))
    Sound.effect('evade')


func _boss_cleared() -> void:
    if over: return
    boss_kills += 1
    for bolt in bolts:
        bolt.queue_free()
    bolts.clear()
    boss.queue_free()
    boss = null
    boss_strip.hide()
    Sound.effect('result')
    if not challenge:
        milestone_lb.text = '已击败  ·  ' + Encounter.Data.BOSSES[map_id].name
        notice_time = 2
        _ensure_course()
        return
    if boss_queue.is_empty():
        over = true
        challenge_won = true
        _release_touch()
        var reward := Game.CHAIN_REWARD if Game.chain_mode else Game.SINGLE_REWARD
        over_lb.text = '挑战胜利\n已击败首领  %d\n挑战奖励  +%d 金币' % [boss_kills,reward]
        if not _settle_run():
            over_lb.text += '\n奖励尚未保存，返回时将重新结算。'
        _show_settlement()
        return
    map_id = boss_queue.pop_back()
    map_data = MapData.MAPS[map_id]
    for layer in layers:
        layer.sprite.queue_free()
    layers.clear()
    scenery_buildings.clear()
    if scenery:
        scenery.queue_free()
        scenery = null
    _build_backdrops()
    Sound.play_track('lobby' if map_id == 'moon' else map_id)
    map_caption.text = '%s  ·  连战 %d' % [map_data.name,boss_kills + 1]
    map_caption.add_theme_color_override('font_color',map_data.accent)
    for label in overlay_maps:
        label.text = map_caption.text
    _start_boss(false)
    _fit_screen()


func _weapon_cast_animation() -> StringName:
    if Game.selected == 'milkfrog':
        return &'voice'
    return &'throw' if sprite.sprite_frames.has_animation(&'throw') else &'attack'


func _cast_weapon() -> void:
    if not weapon.equipped or weapon_cd > 0 or parry_t > 0 or riposte_t > 0 or belly_guard_t > 0 or (boss != null and not boss.can_hit()):
        return
    weapon_cd = Game.Arsenal.ITEMS[weapon.weapon_id][4]
    weapon.start_swing(false)
    weapon_cast_t = ATK_TIME
    _play(_weapon_cast_animation(),true)
    Sound.effect('voice' if Game.selected == 'milkfrog' else 'slash')
    var bolt := Sprite2D.new()
    bolt.texture = weapon.cast
    bolt.position = _player_rect().get_center() + Vector2(55,0)
    if Game.selected == 'milkfrog':
        bolt.set_meta('lane_y', bolt.position.y)
        bolt.position.y += 96.0 if hanging else -96.0
    bolt.scale = Vector2.ONE * 112.0 / bolt.texture.get_width()
    add_child(bolt)
    bolts.append(bolt)


func _weapon_flash(at: Vector2, texture: Texture2D) -> void:
    var spark := Sprite2D.new()
    spark.texture = texture
    spark.scale = Vector2.ONE * 95.0 / texture.get_width()
    spark.position = at
    spark.set_meta('age',0.0)
    spark.set_meta('opacity',1.0)
    fx_root.add_child(spark)


func _update_encounter(dt: float) -> void:
    if not challenge and boss == null and dist_m >= next_boss_m:
        next_boss_m += Game.BOSS_INTERVAL
        _start_boss(true)
    if boss != null:
        warning.modulate.a = 0.80 + 0.20 * cos(clock*12)
        boss.advance(dt, _player_rect().grow(-8), _attack_rect(), atk_t > 0)
    for bolt in bolts.duplicate():
        var target := Vector2.RIGHT
        if boss != null and boss.can_hit():
            target = bolt.position.direction_to(boss.actor.position)
        elif bolt.has_meta('lane_y'):
            target = Vector2(165, float(bolt.get_meta('lane_y')) - bolt.position.y).normalized()
        bolt.rotation = target.angle()
        bolt.position += target * 1100.0 * dt
        var hit := false
        if boss != null and boss.can_hit() and bolt.position.distance_to(boss.actor.position) < 78:
            boss.damage(Game.Arsenal.damage(weapon.weapon_id,Game.stars_of(weapon.weapon_id)))
            hit = true
        elif boss == null:
            for enemy: Thing in things_root.get_children():
                if enemy.breakable and not enemy.dead and enemy.rect().grow(24).has_point(bolt.position):
                    _break_target(enemy)
                    hit = true
                    break
        if hit or bolt.position.x > world_view.end.x + 120:
            _weapon_flash(bolt.position,weapon.impact if hit else weapon.scatter)
            bolts.erase(bolt)
            bolt.queue_free()
