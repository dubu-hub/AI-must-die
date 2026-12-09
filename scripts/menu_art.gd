extends RefCounted

const PAPER := Color("#fff4dc")
const GOLD := Color("#f8cd83")
const MIST := Color("#c9d8dc")
const INK := Color("#0b1b26")
const BRUSH := preload("res://assets/fonts/MaShanZheng-Regular.ttf")
const SANS_BOLD := preload("res://assets/fonts/NotoSansSC-Bold-subset.otf")
const STRIPS := preload("res://assets/ui/lobby/roster_strips.webp")
const HEROES := preload("res://assets/ui/lobby/heroes.png")


static func slice(sheet: Texture2D, rect: Rect2) -> AtlasTexture:
    var part := AtlasTexture.new()
    part.atlas = sheet
    part.region = rect
    part.filter_clip = true
    return part


static func picture(parent: Node, image: Texture2D, rect: Rect2, cover := false) -> TextureRect:
    var art := TextureRect.new()
    art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    art.texture = image
    art.position = rect.position
    art.size = rect.size
    art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED if cover else TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
    art.mouse_filter = Control.MOUSE_FILTER_IGNORE
    parent.add_child(art)
    return art


static func wash(parent: Node, rect: Rect2, first: Color, last: Color, vertical := false) -> TextureRect:
    var stops := Gradient.new()
    stops.colors = PackedColorArray([first, last])
    var fade := GradientTexture2D.new()
    fade.gradient = stops
    fade.fill_to = Vector2.DOWN if vertical else Vector2.RIGHT
    var image := picture(parent, fade, rect)
    image.stretch_mode = TextureRect.STRETCH_SCALE
    return image


static func label(parent: Node, value: String, pt: int, pos: Vector2, col := PAPER, brush := false) -> Label:
    var lb := Game.text_label(value, pt, col, pos, parent, 2)
    if brush:
        lb.add_theme_font_override("font", BRUSH)
    return lb


static func set_coin_font(control: Control, shows_amount := true) -> void:
    if shows_amount:
        control.add_theme_font_override("font", SANS_BOLD)
    else:
        control.remove_theme_font_override("font")


static func foot_shadow(parent: Node, rect: Rect2) -> TextureRect:
    var gradient := Gradient.new()
    gradient.colors = PackedColorArray([Color("#06121ba8"), Color("#06121b00")])
    var shadow := GradientTexture2D.new()
    shadow.gradient = gradient
    shadow.fill = GradientTexture2D.FILL_RADIAL
    shadow.fill_from = Vector2(0.5, 0.5)
    shadow.fill_to = Vector2(1.0, 0.5)
    var image := picture(parent, shadow, rect)
    image.stretch_mode = TextureRect.STRETCH_SCALE
    return image


static func rule(parent: Node, rect: Rect2, tint: Color) -> ColorRect:
    var bar := ColorRect.new()
    bar.color = tint
    bar.position = rect.position
    bar.size = rect.size
    bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
    parent.add_child(bar)
    return bar


static func button(parent: Node, value: String, rect: Rect2, action: Callable, primary := false) -> Button:
    var b := Button.new()
    b.text = value
    b.position = rect.position
    b.size = rect.size
    b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
    var face := GOLD if primary else Color("#102431ef")
    var rim := Color("#ffe5ae") if primary else Color("#708389")
    var lettering := INK if primary else PAPER
    for state in ["normal", "hover", "pressed"]:
        var tint := face if state == "normal" else face.lightened(0.13) if state == "hover" else face.darkened(0.13)
        b.add_theme_stylebox_override(state, Game.style_box(tint, rim, 3, 1))
        b.add_theme_color_override("font_color" if state == "normal" else "font_" + state + "_color", lettering)
    b.add_theme_color_override("font_focus_color", lettering)
    b.add_theme_color_override("font_disabled_color", Color("#b3bcbf"))
    b.add_theme_stylebox_override("disabled", Game.style_box(Color("#23323aee"), Color("#627076"), 3, 1))
    var ring := Game.style_box(Color.TRANSPARENT, GOLD, 3, 2)
    ring.draw_center = false
    ring.set_expand_margin_all(2)
    b.add_theme_stylebox_override("focus", ring)
    b.add_theme_font_size_override("font_size", 20)
    parent.add_child(b)
    b.pressed.connect(action)
    return b


static func sound_switch(parent: Node, rect: Rect2) -> Button:
    var b := button(parent, '', rect, Sound.toggle_enabled)
    b.toggle_mode = true
    b.name = 'SoundSwitch'
    var refresh := func(enabled: bool):
        b.set_pressed_no_signal(enabled)
        b.text = '游戏声音 · 开' if enabled else '游戏声音 · 关'
        b.accessibility_name = b.text
    refresh.call(Game.sound_enabled)
    Sound.enabled_changed.connect(refresh)
    b.tree_exiting.connect(func(): Sound.enabled_changed.disconnect(refresh), CONNECT_ONE_SHOT)
    return b


static func header(parent: Node, title: String, back: Callable) -> Label:
    ScreenLayout.bleed(wash(parent, Rect2(0, 0, 1280, 113), Color("#06131df2"), Color("#08172300"), true), true, true, true, false)
    var back_btn := button(parent, "", Rect2(32, 23, 50, 46), back)
    ScreenLayout.pin_to_safe(back_btn, Vector2.ZERO)
    back_btn.name = "Back"
    back_btn.accessibility_name = "返回"
    back_btn.tooltip_text = "返回"
    var arrow := picture(back_btn, slice(preload("res://assets/ui/lobby/tools.png"), Rect2(96, 0, 24, 24)), Rect2(12, 10, 26, 26))
    arrow.flip_h = true
    ScreenLayout.pin_to_safe(label(parent, title, 45, Vector2(101, 15), PAPER, true), Vector2.ZERO)
    var box := Game.panel_box(parent, Vector2(1032, 24), Vector2(212, 44), Color("#73838b"), Color("#0a1a25ed"), 3, 1)
    ScreenLayout.pin_to_safe(box, Vector2.RIGHT)
    var icon := preload("res://scripts/coin_icon.gd").new()
    icon.position = Vector2(13, 11)
    icon.size = Vector2(23, 23)
    icon.radius = 10
    box.add_child(icon)
    set_coin_font(label(box, "金币", 16, Vector2(45, 10), MIST))
    var balance := label(box, "", 21, Vector2(82, 6))
    set_coin_font(balance)
    balance.size = Vector2(116, 32)
    balance.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    return balance


static func portrait(id: String, skin: String) -> Texture2D:
    if skin != 'default':
        return load('res://assets/characters/%s.png' % skin)
    var index := Game.ORDER.find(id)
    if index < 3:
        var cell := Vector2(HEROES.get_width() / 3.0, HEROES.get_height())
        return slice(HEROES, Rect2(Vector2(index * cell.x, 0), cell))
    return load(Game.CHARS[id].tex)


static func roster_button(parent: Node, id: String, rect: Rect2, action: Callable) -> Button:
    var b := button(parent, "", rect, action)
    b.accessibility_name = Game.CHARS[id]['name']
    b.tooltip_text = b.accessibility_name
    var part: Texture2D = load('res://assets/ui/lobby/%s_strip.webp' % Game.appearance(id)) if Game.ORDER.find(id) >= 3 else slice(STRIPS, Rect2(0, Game.ORDER.find(id) * 160, 600, 160))
    var image := picture(b, part, Rect2(Vector2(3, 3), rect.size - Vector2(6, 6)), true)
    ScreenLayout.anchor_in(image, rect.size, Vector2.ZERO, Vector2.ONE)
    return b


static func dialog_panel(parent: Control) -> Panel:
    var panel := Game.panel_box(parent, Vector2(54, 66), Vector2(1172, 588), GOLD, Color("#0d202df5"), 3, 1)
    ScreenLayout.span_safe(panel, Vector2.ZERO, Vector2.ONE)
    return panel


## Children use page design coordinates and follow their section as one unit.
static func section(parent: Control, alignment: Vector2) -> Control:
    var group := Control.new()
    group.mouse_filter = Control.MOUSE_FILTER_IGNORE
    group.size = ScreenLayout.DESIGN
    parent.add_child(group)
    ScreenLayout.pin_to_safe(group, alignment)
    return group


static func selected(b: Button, on: bool) -> void:
    var rim := GOLD if on else Color("#647781")
    b.add_theme_stylebox_override("normal", Game.style_box(INK, rim, 2, 3 if on else 1))
    b.modulate = Color.WHITE if on else Color("#c4cdd2")
