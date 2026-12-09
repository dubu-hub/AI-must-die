extends Control

const AMP := [4.0, 8.0, 14.0, 22.0]

var layers: Array = []
var preview: TextureRect
var info_name: Label
var info_title: Label
var info_skill: Label
var info_desc: Label
var best_lb: Label
var coin_lb: Label
var head_btns: Dictionary = {}
var help_box: Control
var clock: float = 0.0


func _ready() -> void:
    _build_bg()
    _build_title()
    _build_preview()
    _build_info()
    _build_heads()
    _build_menu()
    _build_top()
    _build_help()
    _refresh()


func _process(delta: float) -> void:
    clock += delta
    var m: Vector2 = (get_viewport().get_mouse_position() - Vector2(640, 360)) / 640.0
    for i in layers.size():
        layers[i].position = Vector2(-40, -22) - m * AMP[i]
    preview.position.y = 118.0 + sin(clock * 2.0) * 6.0


func _unhandled_input(e: InputEvent) -> void:
    if e.is_action_pressed('ui_accept') and not help_box.visible:
        _start()


func _start() -> void:
    Game.goto('res://scenes/game.tscn')


func _label(text: String, fsize: int, col: Color, pos: Vector2, parent: Node = null) -> Label:
    var l := Label.new()
    l.text = text
    l.position = pos
    l.add_theme_font_size_override('font_size', fsize)
    l.add_theme_color_override('font_color', col)
    l.add_theme_color_override('font_outline_color', Color(0.02, 0.04, 0.1))
    l.add_theme_constant_override('outline_size', 6)
    if parent == null:
        parent = self
    parent.add_child(l)
    return l


func _panel(pos: Vector2, sz: Vector2, accent: Color, parent: Node = null) -> Panel:
    var p := Panel.new()
    p.position = pos
    p.size = sz
    p.add_theme_stylebox_override('panel', Game.style_box(Color(0.03, 0.07, 0.16, 0.85), accent))
    if parent == null:
        parent = self
    parent.add_child(p)
    return p


func _build_bg() -> void:
    for n in ['sky', 'far', 'mid', 'near']:
        var r := TextureRect.new()
        r.texture = load('res://assets/bg/' + n + '.png')
        r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        r.stretch_mode = TextureRect.STRETCH_SCALE
        r.size = Vector2(1360, 765)
        r.mouse_filter = Control.MOUSE_FILTER_IGNORE
        add_child(r)
        layers.append(r)


func _build_title() -> void:
    var t1 := _label('AI必须死', 78, Color(1, 0.93, 0.8), Vector2(60, 20))
    t1.add_theme_color_override('font_outline_color', Color(0.55, 0.1, 0.08))
    t1.add_theme_constant_override('outline_size', 14)
    _label('月夜疾行 · 横版跑酷', 26, Color(0.75, 0.85, 1), Vector2(70, 112))


func _build_preview() -> void:
    var sh := Panel.new()
    sh.position = Vector2(120, 632)
    sh.size = Vector2(300, 26)
    sh.add_theme_stylebox_override('panel', Game.style_box(Color(0, 0, 0, 0.45), Color(0, 0, 0, 0), 13, 0))
    sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(sh)
    preview = TextureRect.new()
    preview.size = Vector2(380, 520)
    preview.position = Vector2(80, 118)
    preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(preview)


func _build_info() -> void:
    _panel(Vector2(490, 400), Vector2(360, 190), Color(0.95, 0.6, 0.2))
    info_name = _label('', 38, Color(1, 0.95, 0.85), Vector2(512, 406))
    info_title = _label('', 20, Color(0.7, 0.8, 1), Vector2(520, 458))
    info_skill = _label('', 26, Color(1, 0.75, 0.3), Vector2(512, 490))
    info_desc = _label('', 20, Color(0.9, 0.93, 1), Vector2(512, 530))
    info_desc.size = Vector2(318, 56)
    info_desc.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY


func _build_heads() -> void:
    for i in Game.ORDER.size():
        var id: String = Game.ORDER[i]
        var b := Button.new()
        b.position = Vector2(500 + i * 120, 608)
        b.size = Vector2(104, 104)
        b.icon = load(Game.CHARS[id]['head'])
        b.expand_icon = true
        b.focus_mode = Control.FOCUS_NONE
        b.pressed.connect(_pick.bind(id))
        add_child(b)
        head_btns[id] = b


func _pick(id: String) -> void:
    Game.selected = id
    Game.save_game()
    _refresh()


func _refresh() -> void:
    var c: Dictionary = Game.CHARS[Game.selected]
    preview.texture = load('res://assets/characters/' + Game.selected + '.png')
    info_name.text = c['name']
    info_title.text = c['title']
    info_skill.text = '技能 · ' + c['skill'] + '（冷却 ' + str(int(c['cd'])) + ' 秒）'
    info_desc.text = c['desc']
    best_lb.text = '最高分 ' + str(Game.best)
    coin_lb.text = '金币 ' + str(Game.coins)
    for id in head_btns:
        var on: bool = (id == Game.selected)
        var col := Color(1, 0.8, 0.3) if on else Color(0.3, 0.45, 0.7)
        var s := Game.style_box(Color(0.03, 0.07, 0.16, 0.9), col, 52, 5 if on else 2)
        for k in ['normal', 'hover', 'pressed', 'focus']:
            head_btns[id].add_theme_stylebox_override(k, s)


func _build_menu() -> void:
    var btn_start := Game.make_button('开始游戏', Vector2(320, 96), Color(0.95, 0.55, 0.2))
    btn_start.position = Vector2(910, 392)
    btn_start.size = Vector2(320, 96)
    btn_start.add_theme_font_size_override('font_size', 42)
    btn_start.pressed.connect(_start)
    add_child(btn_start)
    var btn_help := Game.make_button('操作说明', Vector2(320, 66), Color(0.4, 0.65, 1.0))
    btn_help.position = Vector2(910, 506)
    btn_help.size = Vector2(320, 66)
    btn_help.pressed.connect(_toggle_help.bind(true))
    add_child(btn_help)
    var btn_quit := Game.make_button('退出游戏', Vector2(320, 66), Color(0.6, 0.6, 0.78))
    btn_quit.position = Vector2(910, 586)
    btn_quit.size = Vector2(320, 66)
    btn_quit.pressed.connect(get_tree().quit)
    add_child(btn_quit)
    _label('按 Enter 或空格开始', 20, Color(0.75, 0.85, 1), Vector2(950, 668))


func _toggle_help(on: bool) -> void:
    help_box.visible = on


func _build_top() -> void:
    _panel(Vector2(900, 20), Vector2(340, 104), Color(0.3, 0.5, 0.85))
    best_lb = _label('', 30, Color(1, 0.9, 0.55), Vector2(922, 24))
    coin_lb = _label('', 30, Color(0.7, 0.95, 0.75), Vector2(922, 68))


func _build_help() -> void:
    help_box = Control.new()
    help_box.visible = false
    add_child(help_box)
    help_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var dim := ColorRect.new()
    dim.color = Color(0.0, 0.02, 0.06, 0.82)
    help_box.add_child(dim)
    dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _panel(Vector2(280, 80), Vector2(720, 560), Color(1, 0.75, 0.3), help_box)
    _label('操作说明', 46, Color(1, 0.93, 0.8), Vector2(548, 98), help_box)
    var body := _label('空格 / W / ↑　　跳跃（空中可二段跳）\nS / ↓ / Shift　　滑铲，钻过低矮障碍\nJ / X　　攻击，击碎木箱、飞鸟和敌人\nK / C　　释放角色技能\nEsc / P　　暂停\n\n触屏：右下角按钮操作\n金币、距离和击杀都会计入分数', 26, Color(0.9, 0.94, 1), Vector2(330, 178), help_box)
    body.add_theme_constant_override('line_spacing', 12)
    var btn_close := Game.make_button('关闭', Vector2(200, 64), Color(0.95, 0.55, 0.2))
    btn_close.position = Vector2(540, 552)
    btn_close.size = Vector2(200, 64)
    btn_close.pressed.connect(_toggle_help.bind(false))
    help_box.add_child(btn_close)
