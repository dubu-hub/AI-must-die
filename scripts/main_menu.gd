extends Control

const UI := preload("res://scripts/menu_art.gd")
const TITLES := preload("res://assets/fonts/MaShanZheng-Regular.ttf")
const TOOLS := preload("res://assets/ui/lobby/tools.png")
const IdlePortrait := preload("res://scripts/idle_portrait.gd")
const TouchEditor := preload("res://scripts/touch_editor.gd")
const CHAPTERS := preload("res://assets/ui/lobby/chapters.png")
const GOLD := Color("#ffd485")
const PAPER := Color("#fff3df")
const MUTED := Color("#bfceda")

var lobby: Control
var landscape: TextureRect
var gate_notes: Array[Label] = []
var preview: IdlePortrait
var info_name: Label
var info_title: Label
var info_skill: Label
var info_desc: Label
var best_lb: Label
var coin_lb: Label
var head_btns: Dictionary = {}
var current_head: Button
var head_picker: Control
var picker_status: Label
var help_box: Control
var editor: TouchEditor
var clock: float = 0.0
var btn_chars: Button
var btn_summon: Button
var social_btn: Button
var follow_box: Control
var follow_status: Label
var follow_open: Button
var follow_verify: Button
var follow_retry: Button
var follow_close_btn: Button


func _ready() -> void:
    ScreenLayout.fit_page(self)
    Sound.play_track('lobby')
    lobby = Control.new()
    add_child(lobby)
    lobby.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    lobby.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _build_bg()
    _build_title()
    _build_preview()
    _build_info()
    _build_heads()
    _build_menu()
    _build_top()
    _build_help()
    _build_follow()
    if not Social.follow_checked.is_connected(_on_follow_checked):
        Social.follow_checked.connect(_on_follow_checked)
    _refresh()
    if not Game.followed:
        Social.auto_check()
    if OS.has_feature("web"):
        RenderingServer.frame_post_draw.connect(func():
            JavaScriptBridge.eval("window.parent.postMessage({type:'toy-lobby-visible'}, '*')", true)
        , CONNECT_ONE_SHOT)


func _process(delta: float) -> void:
    clock += delta
    var offset := (get_local_mouse_position() - size * 0.5) / (size * 0.5)
    landscape.position = -ScreenLayout.origin / ScreenLayout.factor + Vector2(-8, -5) - offset.clamp(Vector2(-1, -1), Vector2.ONE) * 3.0


func _unhandled_input(e: InputEvent) -> void:
    if is_instance_valid(editor): return
    if head_picker.visible:
        if e.is_action_pressed('ui_cancel'):
            _toggle_heads(false)
            get_viewport().set_input_as_handled()
        return
    if follow_box.visible:
        if e.is_action_pressed('ui_cancel'):
            _toggle_follow(false)
        return
    if help_box.visible:
        if e.is_action_pressed('ui_cancel'):
            _toggle_help(false)
        return
    if e.is_action_pressed('ui_accept'):
        _start()


func _start() -> void:
    Game.challenge_map = ''
    Game.chain_mode = false
    Game.goto('res://scenes/map_select.tscn')


func _open_chars() -> void:
    if not Game.followed:
        _toggle_follow(true)
        return
    Game.summon_focus = ''
    Game.goto('res://scenes/character_select.tscn')


func _open_summon() -> void:
    if not Game.followed:
        _toggle_follow(true)
        return
    Game.summon_focus = ''
    Game.goto('res://scenes/summon.tscn')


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


func _atlas(sheet: Texture2D, region: Rect2) -> AtlasTexture:
    var item := AtlasTexture.new()
    item.atlas = sheet
    item.region = region
    item.filter_clip = true
    return item


func _tool_icon(index: int) -> AtlasTexture:
    return _atlas(TOOLS, Rect2(index * 24, 0, 24, 24))


func _picture(parent: Control, texture: Texture2D, rect: Rect2) -> TextureRect:
    var picture := TextureRect.new()
    picture.texture = texture
    picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
    picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
    picture.position = rect.position
    picture.size = rect.size
    parent.add_child(picture)
    return picture


func _build_bg() -> void:
    landscape = _picture(lobby, preload("res://assets/ui/lobby/moon_valley.png"), Rect2(-8, -5, 1296, 730))
    landscape.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
    ScreenLayout.bleed(landscape)
    var gradient := Gradient.new()
    gradient.offsets = PackedFloat32Array([0.0, 0.43, 1.0])
    gradient.colors = PackedColorArray([Color("#05111d00"), Color("#081826a0"), Color("#06131ef4")])
    var fade := GradientTexture2D.new()
    fade.gradient = gradient
    fade.fill_to = Vector2(0, 1)
    var shade := _picture(lobby, fade, Rect2(0, 519, 1280, 201))
    shade.stretch_mode = TextureRect.STRETCH_SCALE
    ScreenLayout.bleed(shade, true, false, true, true)


func _build_title() -> void:
    var logo := _picture(lobby, preload("res://assets/ui/title_logo.png"), Rect2(22, 12, 290, 131))
    logo.name = "TitleLogo"
    logo.accessibility_name = "AI必须死"
    ScreenLayout.pin_to_safe(logo, Vector2.ZERO)


func _build_preview() -> void:
    preview = IdlePortrait.new()
    preview.name = "HeroPortrait"
    preview.position = Vector2(302, 138)
    preview.size = Vector2(307, 444)
    lobby.add_child(preview)
    ScreenLayout.pin_to_safe(preview, Vector2(0.34, 0.5))
    preview.pivot_offset = preview.size * Vector2(0.5, 1)
    var fit_hero := func():
        var extra := ScreenLayout.safe.size / ScreenLayout.factor - ScreenLayout.DESIGN
        preview.scale = Vector2.ONE * (1 + clampf(extra.x / 3600 + extra.y / 2000, 0, 0.10))
    fit_hero.call()
    ScreenLayout.changed.connect(fit_hero)
    tree_exiting.connect(func(): ScreenLayout.changed.disconnect(fit_hero), CONNECT_ONE_SHOT)


func _build_info() -> void:
    info_title = Game.text_label('', 16, GOLD, Vector2(44, 551), lobby, 3)
    info_name = Game.text_label('', 49, PAPER, Vector2(40, 571), lobby, 5)
    info_name.add_theme_font_override('font', TITLES)
    info_skill = Game.text_label('', 19, PAPER, Vector2(44, 642), lobby, 2)
    info_desc = Game.text_label('', 15, MUTED, Vector2(44, 675), lobby, 2)
    for line in [info_name, info_title, info_skill, info_desc]:
        ScreenLayout.pin_to_safe(line, Vector2.DOWN)


func _volume(value: float, index: int) -> void:
    if index == 0:
        Game.music_volume = value
    else:
        Game.effects_volume = value
    Sound.apply_volume()
    Game.save_game()


func _build_heads() -> void:
    current_head = _avatar_button()
    current_head.name = 'ActiveCharacter'
    current_head.position = Vector2(420,625)
    current_head.size = Vector2(62,62)
    current_head.add_theme_stylebox_override('normal',Game.style_box(Color('#192b39'),GOLD,31,2))
    current_head.pressed.connect(_toggle_heads.bind(true))
    lobby.add_child(current_head)
    ScreenLayout.pin_to_safe(current_head,Vector2(0.34,1))

    head_picker = Control.new()
    add_child(head_picker)
    head_picker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var outside := UI.rule(head_picker,Rect2(0,0,1280,720),Color.TRANSPARENT)
    ScreenLayout.bleed(outside)
    outside.mouse_filter = Control.MOUSE_FILTER_STOP
    outside.gui_input.connect(func(event: InputEvent):
        if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
            outside.accept_event()
            _toggle_heads(false)
    )
    var columns := mini(4, Game.owned_count())
    var rows := ceili(float(Game.owned_count()) / columns)
    var panel_size := Vector2(columns*68+24, rows*68+60)
    var panel := Game.panel_box(head_picker,Vector2(420,614-panel_size.y),panel_size,UI.GOLD,Color('#102230fa'),7,2)
    ScreenLayout.pin_to_safe(panel,Vector2(0.34,1))
    panel.mouse_filter = Control.MOUSE_FILTER_STOP
    picker_status = UI.label(panel,'选择出战角色',19,Vector2(15,9),UI.PAPER)
    var grid := GridContainer.new()
    grid.position = Vector2(14,49)
    grid.columns = columns
    grid.add_theme_constant_override('h_separation',8)
    grid.add_theme_constant_override('v_separation',8)
    panel.add_child(grid)
    for id in Game.ORDER:
        if not Game.owns(id):
            continue
        var b := _avatar_button()
        b.name = 'Select_' + id
        b.custom_minimum_size = Vector2(60,60)
        b.icon = load(Game.head_path(id))
        b.accessibility_name = '选择出战：' + Game.CHARS[id]['name']
        b.tooltip_text = b.accessibility_name
        b.pressed.connect(_pick.bind(id))
        grid.add_child(b)
        head_btns[id] = b
    head_picker.hide()


func _avatar_button() -> Button:
    var b := Button.new()
    b.expand_icon = true
    b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
    b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
    b.add_theme_stylebox_override('focus', _focus_ring())
    return b


func _toggle_heads(on: bool) -> void:
    head_picker.visible = on
    lobby.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED if on else Control.FOCUS_BEHAVIOR_INHERITED
    if on:
        picker_status.text = '选择出战角色'
        head_btns[Game.selected].grab_focus()
    else:
        current_head.grab_focus()


func _pick(id: String) -> void:
    if not Game.owns(id):
        return
    var previous := Game.selected
    Game.selected = id
    if id != previous and Game.save_game() != OK:
        Game.selected = previous
        picker_status.text = '保存失败，请重试'
        return
    _refresh()
    _toggle_heads(false)


func _refresh() -> void:
    var c: Dictionary = Game.CHARS[Game.selected]
    preview.show_character(Game.selected)
    preview.accessibility_name = c['name']
    info_name.text = c['name']
    info_title.text = '出战角色   /   ' + c['title']
    info_skill.text = '赤练回锋   ·   影画 %d / 6' % Game.rank_of('doubao') if Game.selected == 'doubao' else '%s   ·   冷却 %d 秒' % [c['skill'], int(c['cd'])]
    info_desc.text = c['desc']
    if Game.selected == 'hornet':
        info_desc.text = '二段跳结束后长按跳跃展篷，按技能架针弹反。'
    best_lb.text = str(Game.best)
    coin_lb.text = str(Game.coins)
    current_head.icon = load(Game.head_path(Game.selected))
    current_head.accessibility_name = '切换出战角色：' + c.name
    current_head.tooltip_text = current_head.accessibility_name
    for id in head_btns:
        var selected: bool = id == Game.selected
        var rim := GOLD if selected else Color("#768999")
        var normal := Game.style_box(Color("#192b39"), rim, 31, 3 if selected else 1)
        normal.set_content_margin_all(4)
        head_btns[id].add_theme_stylebox_override('normal', normal)
        var hover := normal.duplicate() as StyleBoxFlat
        hover.border_color = PAPER
        head_btns[id].add_theme_stylebox_override('hover', hover)
        head_btns[id].add_theme_stylebox_override('pressed', hover)
    _refresh_gate()
    if follow_box.visible:
        _refresh_follow_ui()


func _focus_ring() -> StyleBoxFlat:
    var focus := Game.style_box(Color.TRANSPARENT, GOLD, 4, 3)
    focus.draw_center = false
    return focus


func _chapter(title: String, note: String, index: int, rect: Rect2, angle: float, accent: Color, action: Callable) -> Button:
    var b := Button.new()
    b.name = ['StartRun', 'CharacterBook', 'Summon'][index]
    b.position = rect.position
    b.size = rect.size
    b.pivot_offset = b.size * 0.5
    b.rotation = deg_to_rad(angle)
    b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
    b.accessibility_name = title + '，' + note
    b.tooltip_text = title
    lobby.add_child(b)
    var plate := Game.style_box(Color("#07121b"), Color("#101a22"), 2, 2)
    plate.shadow_size = 4
    plate.shadow_offset = Vector2(2, 5)
    plate.shadow_color = Color("#030a13b0")
    for state in ['normal', 'hover', 'pressed']:
        b.add_theme_stylebox_override(state, plate)
    var focus := _focus_ring()
    focus.set_expand_margin_all(3)
    b.add_theme_stylebox_override('focus', focus)
    var img := _picture(b, _atlas(CHAPTERS, Rect2(0, index * 300, 960, 300)), Rect2(Vector2(3, 3), rect.size - Vector2(6, 6)))
    img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
    var heading := Game.text_label(title, 45 if index == 0 else 40, PAPER, Vector2(20, 25), b, 5)
    heading.add_theme_font_override('font', TITLES)
    var caption := Game.text_label(note, 17, accent, Vector2(23, 86), b, 3)
    if index > 0:
        gate_notes.append(caption)
    var arrow := _picture(b, _tool_icon(4), Rect2(rect.size.x - 40, rect.size.y - 36, 25, 25))
    var fit_card := func():
        var extra := ScreenLayout.safe.size / ScreenLayout.factor - ScreenLayout.DESIGN
        var wider := clampf(extra.x * 0.17, 0, 118)
        b.position = rect.position + Vector2(extra.x * 0.5 - wider, extra.y * (index - 1) * 0.30)
        b.size = rect.size + Vector2(wider, 0)
        b.pivot_offset = b.size * 0.5
        img.size = b.size - Vector2(6, 6)
        arrow.position.x = b.size.x - 40
    fit_card.call()
    ScreenLayout.changed.connect(fit_card)
    b.tree_exiting.connect(func(): ScreenLayout.changed.disconnect(fit_card), CONNECT_ONE_SHOT)
    b.mouse_entered.connect(func(): img.self_modulate = Color(1.12, 1.12, 1.12))
    b.mouse_exited.connect(func(): img.self_modulate = Color.WHITE)
    b.pressed.connect(action)
    return b


func _utility(title: String, icon: int, rect: Rect2, action: Callable) -> Button:
    var b := Button.new()
    b.text = title
    b.icon = _tool_icon(icon)
    b.tooltip_text = title
    b.accessibility_name = title
    b.add_theme_constant_override('icon_max_width', 19)
    b.add_theme_constant_override('h_separation', 7)
    b.add_theme_font_size_override('font_size', 16)
    b.add_theme_stylebox_override('normal', Game.style_box(Color("#0c1a28e8"), Color("#788994"), 3, 1))
    b.add_theme_stylebox_override('hover', Game.style_box(Color("#233646"), GOLD, 3, 1))
    b.add_theme_stylebox_override('pressed', Game.style_box(Color("#344957"), GOLD, 3, 1))
    b.add_theme_stylebox_override('focus', _focus_ring())
    b.position = rect.position
    b.size = rect.size
    b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
    b.pressed.connect(action)
    lobby.add_child(b)
    ScreenLayout.pin_to_safe(b, Vector2.ONE)
    return b


func _build_menu() -> void:
    _chapter('开始游戏', '选择地图  ·  ' + Game.MapData.MAPS[Game.selected_map]['name'], 0, Rect2(775, 115, 464, 145), -1.3, GOLD, _start)
    btn_chars = _chapter('角色图鉴', '', 1, Rect2(802, 281, 433, 135), 0.8, Color("#ffe7ad"), _open_chars)
    btn_summon = _chapter('召唤', '', 2, Rect2(785, 438, 450, 139), -0.8, Color("#e2cef9"), _open_summon)
    social_btn = _utility('关注解锁', 3, Rect2(782, 640, 168, 44), _toggle_follow.bind(true))
    _utility('操作说明', 1, Rect2(960, 640, 139, 44), _toggle_help.bind(true))
    _utility('退出游戏', 2, Rect2(1109, 640, 129, 44), get_tree().quit)
    ScreenLayout.pin_to_safe(Game.text_label('学家多酒团队', 14, MUTED, Vector2(43, 141), lobby, 2), Vector2.ZERO)


func _toggle_help(on: bool) -> void:
    help_box.visible = on
    lobby.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED if on else Control.FOCUS_BEHAVIOR_INHERITED
    if on:
        help_box.get_node('CloseHelp').grab_focus()


func _open_touch_editor() -> void:
    if is_instance_valid(editor): return
    editor = TouchEditor.new()
    editor.show_scenery = true
    help_box.hide()
    editor.closed.connect(func():
        editor = null
        _toggle_help(true)
    , CONNECT_ONE_SHOT)
    add_child(editor)


func _counter(x: float, label: String, coin: bool) -> Label:
    var box := Game.panel_box(lobby, Vector2(x, 28), Vector2(210, 44), Color("#6d819377"), Color("#081420dd"), 3, 1)
    ScreenLayout.pin_to_safe(box, Vector2.RIGHT)
    if coin:
        var coin_icon := preload("res://scripts/coin_icon.gd").new()
        coin_icon.position = Vector2(12, 10)
        coin_icon.size = Vector2(24, 24)
        coin_icon.radius = 10
        box.add_child(coin_icon)
    else:
        _picture(box, _tool_icon(0), Rect2(14, 10, 23, 23)).self_modulate = GOLD
    var caption := Game.text_label(label, 16, MUTED, Vector2(44, 10), box, 0)
    var number := Game.text_label('', 22, PAPER, Vector2(99, 4), box, 0)
    number.size = Vector2(99, 36)
    if coin:
        UI.set_coin_font(caption)
        UI.set_coin_font(number)
        number.position.x = 82
        number.size.x = 116
    number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    number.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
    return number


func _build_top() -> void:
    ScreenLayout.pin_to_safe(UI.sound_switch(lobby, Rect2(625, 25, 164, 44)), Vector2.RIGHT)
    best_lb = _counter(804, '最高分', false)
    coin_lb = _counter(1028, '金币', true)


func _build_help() -> void:
    help_box = Control.new()
    help_box.visible = false
    add_child(help_box)
    help_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var dim := ColorRect.new()
    dim.color = Color(0.0, 0.02, 0.06, 0.82)
    help_box.add_child(dim)
    dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    ScreenLayout.bleed(dim)
    UI.dialog_panel(help_box)
    ScreenLayout.pin_to_safe(UI.label(help_box, '操作说明', 42, Vector2(92, 98), UI.GOLD, true), Vector2.ZERO)
    var body := _label('空格 / W / ↑　跳跃，空中再按可二段跳\nS / ↓ / Shift　地面冲刺，空中俯冲，绳上下翻\n绳下按跳跃上翻，回到绳上再按跳跃起跳\n空中按下翻落到绳下，同时或连按跳跃落到绳上\nJ / X　攻击小怪、木箱　　K / C　角色技能　　Esc / P　暂停\n触屏左下冲刺 / 下翻，右下跳跃 / 上翻\nL / V　释放专属武器，扇形显示剩余冷却\n每 600 米迎战首领，拾取金色道具球可造成伤害\n二段跳跨越断口，开裂闪烁后路段会坍塌\n悬空绳索需跳上通行，坠落则本局结束\n赤岩熔谷初始开放，其余每张 2000 金币\n拾取 1 金币入账 10，击败小怪奖励 10', 21, Color(0.9, 0.94, 1), Vector2(318, 132), help_box)
    body.size = Vector2(640, 420)
    body.position = Vector2(94, 176)
    ScreenLayout.span_safe(body, Vector2(0, 0.25), Vector2(0.57, 0.80))
    body.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
    body.add_theme_constant_override('line_spacing', 2)
    for index in 2:
        var x := 786
        var y := 184 + index * 80
        ScreenLayout.pin_to_safe(UI.label(help_box, '音乐' if index == 0 else '音效', 21, Vector2(x,y)), Vector2(1, 0.30))
        var slider := HSlider.new()
        slider.position = Vector2(x+70,y+2)
        slider.size = Vector2(315,32)
        slider.max_value = 1
        slider.step = 0.05
        slider.value = Game.music_volume if index == 0 else Game.effects_volume
        slider.accessibility_name = '音乐音量' if index == 0 else '音效音量'
        help_box.add_child(slider)
        ScreenLayout.pin_to_safe(slider, Vector2(1, 0.30))
        slider.value_changed.connect(_volume.bind(index))
    ScreenLayout.pin_to_safe(UI.sound_switch(help_box, Rect2(786, 377, 380, 54)), Vector2(1, 0.62))
    ScreenLayout.pin_to_safe(UI.button(help_box, '按键设置', Rect2(786, 453, 380, 54), _open_touch_editor), Vector2(1, 0.74))
    var btn_close := UI.button(help_box, '关闭', Rect2(786, 551, 380, 54), _toggle_help.bind(false), true)
    ScreenLayout.pin_to_safe(btn_close, Vector2.ONE)
    btn_close.name = 'CloseHelp'


func _build_follow() -> void:
    follow_box = Control.new()
    follow_box.visible = false
    follow_box.mouse_filter = Control.MOUSE_FILTER_STOP
    add_child(follow_box)
    follow_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var dim := ColorRect.new()
    dim.color = Color(0.0, 0.02, 0.06, 0.86)
    follow_box.add_child(dim)
    dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    ScreenLayout.bleed(dim)
    UI.dialog_panel(follow_box)
    var author := UI.section(follow_box, Vector2(0, 0.40))
    var actions := UI.section(follow_box, Vector2(1, 0.55))
    ScreenLayout.pin_to_safe(UI.label(follow_box, '关注UP主解锁全部功能', 40, Vector2(92, 97), UI.GOLD, true), Vector2.ZERO)
    _label('关注「%s」的B站主页，解锁全部功能' % Social.UP_NAME, 21, UI.PAPER, Vector2(94, 212), author)
    Game.panel_box(author, Vector2(94, 270), Vector2(551, 112), UI.MIST.darkened(0.4), UI.INK, 3, 1)
    var avatar := Game.panel_box(author, Vector2(112, 290), Vector2(72, 72), Color(1, 0.6, 0.8), Color(1, 0.45, 0.7, 0.22), 36, 2)
    var av := _label('学', 34, Color(1, 0.92, 0.96), Vector2(0, 2), avatar)
    av.size = Vector2(72, 68)
    av.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _label(Social.UP_NAME, 30, UI.PAPER, Vector2(208, 276), author)
    _label('B站 UID ' + Social.UP_UID, 18, UI.MIST, Vector2(210, 319), author)
    _label(Social.SPACE_URL, 15, UI.MIST, Vector2(210, 346), author)
    var desc := _label('关注后解锁角色图鉴、角色召唤、十连召唤等全部功能。\n关注完成后回到游戏，点击「刷新并解锁」。', 20, UI.MIST, Vector2(94, 434), author)
    desc.size = Vector2(560, 100)
    desc.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
    follow_status = _label('准备检测关注状态…', 20, UI.MIST, Vector2(755, 192), actions)
    follow_status.size = Vector2(413, 108)
    follow_status.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
    follow_status.add_theme_constant_override('line_spacing', 2)
    follow_open = UI.button(actions, '打开B站主页', Rect2(755, 320, 413, 64), _open_up_space)
    follow_verify = UI.button(actions, '刷新并解锁', Rect2(755, 411, 413, 64), _verify_follow, true)
    follow_retry = UI.button(actions, '重新检测', Rect2(755, 522, 198, 54), _retry_follow)
    follow_retry.visible = OS.has_feature('web')
    follow_close_btn = UI.button(actions, '关闭', Rect2(970, 522, 198, 54), _toggle_follow.bind(false))


func _refresh_gate() -> void:
    gate_notes[0].text = '已获得  %d / %d' % [Game.owned.size(), Game.ORDER.size()] if Game.followed else '关注解锁'
    gate_notes[1].text = '单抽  %d 金币' % Game.PULL_COST if Game.followed else '关注解锁'
    UI.set_coin_font(gate_notes[1], Game.followed)
    btn_chars.accessibility_name = '角色图鉴，' + gate_notes[0].text
    btn_summon.accessibility_name = '角色与武器召唤，' + gate_notes[1].text
    social_btn.text = '已关注' if Game.followed else '关注解锁'
    social_btn.icon = _tool_icon(6 if Game.followed else 3)
    social_btn.tooltip_text = '关注学家多酒团队，解锁角色图鉴与召唤'
    social_btn.accessibility_name = social_btn.text


func _refresh_follow_ui() -> void:
    if follow_status == null:
        return
    if Game.followed:
        follow_status.text = '已关注「%s」 · 全部功能已解锁！' % Social.UP_NAME
        follow_status.add_theme_color_override('font_color', Color(0.55, 0.95, 0.65))
        follow_verify.text = '已解锁，关闭'
        follow_verify.disabled = false
        follow_retry.visible = false
        return
    follow_retry.visible = OS.has_feature('web')
    follow_retry.disabled = Social.checking
    if Social.checking:
        follow_status.text = '正在检测关注状态…'
        follow_status.add_theme_color_override('font_color', Color(0.65, 0.82, 1))
        follow_verify.text = '正在检测…'
        follow_verify.disabled = true
        return
    follow_verify.disabled = false
    if not Social.checked_once:
        follow_status.text = '准备检测关注状态…'
        follow_status.add_theme_color_override('font_color', Color(0.78, 0.86, 1))
        follow_verify.text = '检测关注'
        return
    var msg := Social.last_message
    if not Social.last_available:
        follow_status.text = '当前运行环境没有 Toy SDK，无法自动检测关注。\n点「我已关注，解锁」即可解锁。'
        follow_status.add_theme_color_override('font_color', Color(0.85, 0.88, 0.96))
        follow_verify.text = '我已关注，解锁'
        return
    if msg == 'not_followed':
        follow_status.text = '未检测到关注。请先打开B站主页关注「%s」，\n再回来点「刷新关注状态」。' % Social.UP_NAME
        follow_status.add_theme_color_override('font_color', Color(1, 0.75, 0.4))
        follow_verify.text = '刷新关注状态'
    elif msg == 'timeout':
        follow_status.text = '关注检测超时。可以点「重新检测」，或手动解锁。'
        follow_status.add_theme_color_override('font_color', Color(1, 0.62, 0.55))
        follow_verify.text = '我已关注，解锁' if Social.can_manual_unlock() else '刷新关注状态'
    elif msg == 'no_api':
        follow_status.text = '当前B站客户端缺少关注检测接口，请更新B站；\n也可以先手动解锁。'
        follow_status.add_theme_color_override('font_color', Color(0.85, 0.88, 0.96))
        follow_verify.text = '我已关注，解锁'
    elif msg.begins_with('error:'):
        var err := msg.trim_prefix('error:')
        if err.length() > 36:
            err = err.substr(0, 36) + '…'
        if err == '':
            err = '未知错误'
        follow_status.text = '关注检测失败：%s\n可以点「重新检测」，或手动解锁。' % err
        follow_status.add_theme_color_override('font_color', Color(1, 0.62, 0.55))
        follow_verify.text = '我已关注，解锁' if Social.can_manual_unlock() else '刷新关注状态'
    elif msg == 'empty' or msg == 'bad_payload':
        follow_status.text = '关注检测返回异常。可以点「重新检测」，或手动解锁。'
        follow_status.add_theme_color_override('font_color', Color(1, 0.62, 0.55))
        follow_verify.text = '我已关注，解锁' if Social.can_manual_unlock() else '刷新关注状态'
    else:
        follow_status.text = '未检测到关注，请先关注UP主。'
        follow_status.add_theme_color_override('font_color', Color(1, 0.75, 0.4))
        follow_verify.text = '刷新关注状态'


func _toggle_follow(on: bool) -> void:
    follow_box.visible = on
    lobby.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED if on else Control.FOCUS_BEHAVIOR_INHERITED
    if on:
        follow_close_btn.grab_focus()
    if not on:
        return
    _refresh_follow_ui()
    if not Game.followed and not Social.checking:
        Social.check_follow()


func _on_follow_checked(available: bool, followed_now: bool, message: String) -> void:
    if followed_now and not Game.followed:
        Game.followed = true
        Game.save_game()
    _refresh_gate()
    if follow_box.visible:
        _refresh_follow_ui()


func _verify_follow() -> void:
    if Game.followed:
        _toggle_follow(false)
        return
    if Social.checking:
        return
    if Social.can_manual_unlock():
        Game.followed = true
        Game.save_game()
        _refresh_gate()
        _refresh_follow_ui()
        return
    Social.check_follow()


func _retry_follow() -> void:
    if Game.followed or Social.checking:
        return
    Social.check_follow()


func _open_up_space() -> void:
    var ok := Social.open_space()
    if not follow_box.visible:
        return
    if ok:
        follow_status.text = '已打开B站主页。关注「%s」后回到游戏，\n点「刷新关注状态」或「重新检测」。' % Social.UP_NAME
        follow_status.add_theme_color_override('font_color', Color(0.8, 0.88, 1))
    else:
        follow_status.text = '浏览器拦截了打开动作，请手动访问：\n' + Social.SPACE_URL
        follow_status.add_theme_color_override('font_color', Color(1, 0.75, 0.4))
